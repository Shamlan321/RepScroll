import 'dart:async';
import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';

enum PushupState {
  idle,       // User not in position
  ready,      // Plank position, arms extended
  descending, // Going down
  bottom,     // At the bottom (arms bent)
  ascending,  // Coming up
  completed   // Rep finished
}

class PushupDetector {
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      // Using 'stream' mode for faster inference
      mode: PoseDetectionMode.stream, 
      model: PoseDetectionModel.accurate,
    ),
  );

  // Constants
  static const double ANGLE_EXTENDED = 160.0;
  static const double ANGLE_BENT = 90.0; // Strict standard
  static const double VERTICAL_TRAVEL_THRESHOLD = 0.15; // 15% of screen height
  
  // State
  PushupState _state = PushupState.idle;
  int _count = 0;
  bool _isFormValid = false;
  String _feedback = 'Get into position';
  
  // Tracking
  double? _startY; // Nose Y at 'ready' state
  double? _lowestY; // Nose Y at 'bottom' state
  DateTime? _lastRepTime;

  // Streams
  final _countController = StreamController<int>.broadcast();
  final _stateController = StreamController<String>.broadcast();
  final _feedbackController = StreamController<String>.broadcast();
  final _poseController = StreamController<Pose?>.broadcast();
  final _validityController = StreamController<bool>.broadcast();

  // Getters
  Stream<int> get countStream => _countController.stream;
  Stream<String> get stateStream => _stateController.stream;
  Stream<String> get feedbackStream => _feedbackController.stream;
  Stream<Pose?> get poseStream => _poseController.stream;
  Stream<bool> get formValidStream => _validityController.stream;
  
  PushupState get currentState => _state;
  int get currentCount => _count;

  Future<void> processImage(InputImage inputImage) async {
    try {
      final poses = await _poseDetector.processImage(inputImage);
      
      if (poses.isEmpty) {
        _handleNoPose();
        return;
      }
      
      final pose = poses.first;
      _poseController.add(pose);
      _analyzePose(pose);
      
    } catch (e) {
      debugPrint('[PushupDetector] Error: $e');
    }
  }
  
  void _handleNoPose() {
    if (_state != PushupState.idle) {
      _enterState(PushupState.idle);
      _updateFeedback('Body not visible');
      _poseController.add(null);
      _validityController.add(false);
    }
  }

  void _analyzePose(Pose pose) {
    // 1. Check visibility of critical landmarks
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final nose = pose.landmarks[PoseLandmarkType.nose];

    if (leftShoulder == null || rightShoulder == null ||
        leftElbow == null || rightElbow == null ||
        leftWrist == null || rightWrist == null || nose == null) {
      // Allow momentarily missing one or two, but generally we need these
      // For now, strict check:
      _updateFeedback('Make sure full upper body is visible');
      _updateFormValid(false);
      return; // Can't track without these
    }

    // 2. Calculate average elbow angle
    final leftAngle = _getAngle(leftShoulder, leftElbow, leftWrist);
    final rightAngle = _getAngle(rightShoulder, rightElbow, rightWrist);
    final avgAngle = (leftAngle + rightAngle) / 2;
    
    // 3. Check Form Solidity (Shoulder alignment)
    final shoulderSlope = (leftShoulder.y - rightShoulder.y).abs();
    // Assuming landscape or portrait, just check local slope relative to width
    final shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    bool shouldersLevel = true;
    if (shoulderWidth > 0) {
        // If vertical difference is > 30% of width, probably not flat
        shouldersLevel = (shoulderSlope / shoulderWidth) < 0.3;
    }

    if (!shouldersLevel) {
        _updateFeedback('Keep shoulders level');
        // We warn but don't hard fail unless extreme?
        // Let's soft fail form validity
    }
    _updateFormValid(shouldersLevel);

    // 4. State Machine Update
    _updateState(avgAngle, nose.y);
  }

  void _updateState(double angle, double noseY) {
    switch (_state) {
      case PushupState.idle:
        // Transition to READY if arms extended
        if (angle > ANGLE_EXTENDED) {
          _enterState(PushupState.ready);
          _startY = noseY; // Capture baseline Y
        } else {
            _updateFeedback('Straighten your arms to start');
        }
        break;

      case PushupState.ready:
        // Transition to DESCENDING if:
        // - Angle decreasing
        // - Nose moving down (Y increasing) relative to start
        if (angle < ANGLE_EXTENDED - 10) {
            // Check if actually moving down
            if (_startY != null && noseY > _startY! + 0.05) { // Moved down 5%
                _enterState(PushupState.descending);
            } else if (angle < 140) {
                 // Or just bent significantly
                 _enterState(PushupState.descending);
            }
        }
        // Update baseline if still holding top position (drift correction)
        if (angle > ANGLE_EXTENDED) {
            _startY = noseY;
        }
        break;

      case PushupState.descending:
         // Transition to BOTTOM if angle < 90
         if (angle < ANGLE_BENT) {
             _enterState(PushupState.bottom);
             _lowestY = noseY;
         } else if (angle > ANGLE_EXTENDED - 10) {
             // Aborted rep, went back up
             _enterState(PushupState.ready);
             _updateFeedback('Go all the way down!');
         } else {
             _updateFeedback('Go Lower...');
         }
         break;

      case PushupState.bottom:
        // Update lowest point
        if (_lowestY == null || noseY > _lowestY!) {
            _lowestY = noseY;
        }

        // Transition to ASCENDING if angle increases
        if (angle > ANGLE_BENT + 10) {
            _enterState(PushupState.ascending);
        }
        break;

      case PushupState.ascending:
         // Transition to COMPLETED (READY) if extended
         if (angle > ANGLE_EXTENDED) {
            // Verify vertical travel
             bool significantTravel = true;
             if (_startY != null && _lowestY != null) {
                 final travel = _lowestY! - _startY!;
                 if (travel < VERTICAL_TRAVEL_THRESHOLD) {
                     significantTravel = false;
                     _updateFeedback('Too shallow - Go deeper next time');
                 }
             }

             if (significantTravel) {
                 _incrementCount();
                 _enterState(PushupState.completed); // Flash state
                 // Immediately go to ready
                 Future.delayed(const Duration(milliseconds: 200), () {
                     _enterState(PushupState.ready);
                 });
             } else {
                 // Form bad, reset to ready without count
                 _enterState(PushupState.ready);
             }
         } else if (angle < ANGLE_BENT) {
             // Went back down?
             _enterState(PushupState.bottom);
         }
         break;
         
      case PushupState.completed:
         // Transitional state
         break;
    }
  }
  
  void _enterState(PushupState newState) {
      if (_state == newState) return;
      _state = newState;
      
      String stateName;
      switch(newState) {
          case PushupState.idle: stateName = 'IDLE'; break;
          case PushupState.ready: 
            stateName = 'READY'; 
            _updateFeedback('Ready! Go down.');
            break;
          case PushupState.descending: 
            stateName = 'DOWN'; 
            break;
          case PushupState.bottom: 
            stateName = 'HOLD'; 
            _updateFeedback('Push Up!');
            break;
          case PushupState.ascending: 
            stateName = 'UP'; 
            break;
          case PushupState.completed: 
            stateName = 'GOOD!'; 
            _updateFeedback('Good Job!');
            break;
      }
      _stateController.add(stateName);
      debugPrint('[PushupDetector] State: $stateName');
  }

  void _incrementCount() {
    _count++;
    _countController.add(_count);
    _lastRepTime = DateTime.now();
  }
  
  void _updateFeedback(String msg) {
      if (_feedback != msg) {
          _feedback = msg;
          _feedbackController.add(msg);
      }
  }

  void _updateFormValid(bool valid) {
    if (_isFormValid != valid) {
      _isFormValid = valid;
      _validityController.add(valid);
    }
  }

  double _getAngle(PoseLandmark first, PoseLandmark mid, PoseLandmark last) {
    return _calculateAngle(first.x, first.y, mid.x, mid.y, last.x, last.y);
  }

  double _calculateAngle(double x1, double y1, double x2, double y2, double x3, double y3) {
    final radians = math.atan2(y3 - y2, x3 - x2) - math.atan2(y1 - y2, x1 - x2);
    var angle = radians.abs() * 180 / math.pi;
    if (angle > 180) angle = 360 - angle;
    return angle;
  }
  
  void reset() {
      _count = 0;
      _state = PushupState.idle;
      _countController.add(0);
      _stateController.add('IDLE');
      _feedbackController.add('Get into position');
  }

  Future<void> close() async {
    await _poseDetector.close();
    await _countController.close();
    await _stateController.close();
    await _feedbackController.close();
    await _poseController.close();
    await _validityController.close();
  }
}