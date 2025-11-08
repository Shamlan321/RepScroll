// PushupDetector - ML Kit based pushup counter
import 'dart:async';
import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'time_bank_manager.dart';

class PushupDetector {
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.accurate,
    ),
  );

  CameraController? _controller;
  bool _isDetecting = false;
  int _pushupCount = 0;
  Function(int)? onPushupCountChanged;
  static int _frameCount = 0;

  int _count = 0;
  String _stage = 'up'; // 'up' or 'down'
  DateTime? _lastRepTime;

  // Tunables
  static const int MIN_REP_INTERVAL_MS = 800; // anti-gaming
  static const double DOWN_ANGLE_THRESHOLD = 85; // elbow flexed
  static const double UP_ANGLE_THRESHOLD = 165; // elbow extended
  static const int DOWN_HOLD_FRAMES = 3; // dwell for stability
  static const int UP_HOLD_FRAMES = 3;
  static const double SMOOTHING_FACTOR = 0.8; // EMA smoothing
  static const double MIN_NOSE_DELTA_NORM = 0.015; // relaxed movement detection

  // State for smoothing and dwell
  double? _smoothedElbowAngle;
  int _downFrames = 0;
  int _upFrames = 0;
  double? _lastNoseY;

  final StreamController<int> _countController =
      StreamController<int>.broadcast();
  final StreamController<String> _stageController =
      StreamController<String>.broadcast();
  final StreamController<Pose?> _poseController =
      StreamController<Pose?>.broadcast();

  Stream<int> get countStream => _countController.stream;
  Stream<String> get stageStream => _stageController.stream;
  Stream<Pose?> get poseStream => _poseController.stream;

  int get currentCount => _count;
  String get currentStage => _stage;

  // Process a camera frame converted to InputImage
  Future<void> processImage(InputImage inputImage) async {
    try {
      final poses = await _poseDetector.processImage(inputImage);
      if (poses.isEmpty) return;
      final pose = poses.first;
      _poseController.add(pose);
      _analyzePushup(pose);
    } catch (e) {
      // ignore: avoid_print
      print('[PushupDetector] Error processing image: $e');
    }
  }

  void _analyzePushup(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final nose = pose.landmarks[PoseLandmarkType.nose];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];

    if (leftElbow == null || leftShoulder == null || leftWrist == null ||
        rightElbow == null || rightShoulder == null || rightWrist == null) {
      return;
    }

    final leftAngle = _calculateAngle(
      leftShoulder.x, leftShoulder.y,
      leftElbow.x, leftElbow.y,
      leftWrist.x, leftWrist.y,
    );
    final rightAngle = _calculateAngle(
      rightShoulder.x, rightShoulder.y,
      rightElbow.x, rightElbow.y,
      rightWrist.x, rightWrist.y,
    );
    
    // Use the average of both arms for more reliable detection
    final elbowAngle = (leftAngle + rightAngle) / 2;

    // Smooth the elbow angle to reduce jitter
    _smoothedElbowAngle = _smoothedElbowAngle == null
        ? elbowAngle
        : (SMOOTHING_FACTOR * _smoothedElbowAngle! + (1 - SMOOTHING_FACTOR) * elbowAngle);

    // Enhanced posture validation (relaxed)
    bool postureOk = true;
    if (leftHip != null && rightHip != null && leftShoulder != null && rightShoulder != null) {
      // Relaxed level checks to tolerate camera angles
      final hipLevelOk = (leftHip.y - rightHip.y).abs() < 0.15 * ((leftHip.y + rightHip.y) / 2);
      final shoulderLevelOk = (leftShoulder.y - rightShoulder.y).abs() < 0.20 * ((leftShoulder.y + rightShoulder.y) / 2);
      
      postureOk = hipLevelOk && shoulderLevelOk;
      
      // Debug logging
      if (!postureOk) {
        print('[PushupDetector] Posture check failed: hipLevelOk=$hipLevelOk, shoulderLevelOk=$shoulderLevelOk');
      }
    }

    // Nose vertical movement (normalized) - keep for debug, don't gate detection strictly
    double noseDy = 0.0;
    if (nose != null) {
      if (_lastNoseY != null) {
        noseDy = (_lastNoseY! - nose.y).abs();
      }
      _lastNoseY = nose.y;
    }

    if (!postureOk) return;

    // Enhanced frame counting with hysteresis
    if (_smoothedElbowAngle! < DOWN_ANGLE_THRESHOLD /* && noseDy > MIN_NOSE_DELTA_NORM */) {
      _downFrames++;
      _upFrames = 0; // Reset up frames immediately when going down
    } else if (_smoothedElbowAngle! > UP_ANGLE_THRESHOLD) {
      _upFrames++;
      _downFrames = 0; // Reset down frames immediately when going up
    } else {
      // In transition zone - gradually decay frame counts to prevent rapid switching
      _downFrames = math.max(0, _downFrames - 1);
      _upFrames = math.max(0, _upFrames - 1);
    }

    // Enhanced transition logic with better debugging
    print('[PushupDetector] Stage: $_stage, Down frames: $_downFrames, Up frames: $_upFrames, Angle: ${_smoothedElbowAngle!.toInt()}°, noseDy=${noseDy.toStringAsFixed(3)}');
    
    // Transitions with hysteresis and dwell
    // Transition up->down
    if (_stage == 'up' && _downFrames >= DOWN_HOLD_FRAMES) {
      _stage = 'down';
      _stageController.add(_stage);
      _downFrames = 0; // Reset after transition
    }
    // Transition down->up and COUNT here
    else if (_stage == 'down' && _upFrames >= UP_HOLD_FRAMES) {
      _stage = 'up';
      _stageController.add(_stage);
      _upFrames = 0; // Reset after transition
      
      final now = DateTime.now();
      if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds >= MIN_REP_INTERVAL_MS) {
        _lastRepTime = now;
        _count++;
        _countController.add(_count);
        TimeBankManager.addPushups(1);
        // ignore: avoid_print
        print('[PushupDetector] ✅ Pushup #$_count counted on UP transition! (angle: ${_smoothedElbowAngle!.toInt()}°)');
      } else {
        print('[PushupDetector] ❌ Pushup rejected - too soon after last rep');
      }
    }
  }

  double _calculateAngle(
    double x1, double y1,
    double x2, double y2,
    double x3, double y3,
  ) {
    final radians =
        math.atan2(y3 - y2, x3 - x2) - math.atan2(y1 - y2, x1 - x2);
    var angle = radians.abs() * 180 / math.pi;
    if (angle > 180) angle = 360 - angle;
    return angle;
  }

  void reset() {
    _count = 0;
    _stage = 'up';
    _lastRepTime = null;
    _countController.add(_count);
    _stageController.add(_stage);
  }

  Future<void> close() async {
    await _poseDetector.close();
    await _countController.close();
    await _stageController.close();
    await _poseController.close();
  }

  Future<void> initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw Exception('No cameras available');
    }

    _controller = CameraController(
      cameras.first,
      ResolutionPreset.medium,
    );

    await _controller!.initialize();
  }

  Future<void> startDetection({Function(int)? onCountChanged}) async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('Camera not initialized');
    }

    _isDetecting = true;
    _pushupCount = 0;
    onPushupCountChanged = onCountChanged;

    // Simple motion detection - in a real app you'd use ML
    _controller!.startImageStream((CameraImage image) {
      if (_isDetecting) {
        _detectPushup(image);
      }
    });
  }

  void _detectPushup(CameraImage image) {
    // Simplified detection - just count based on image changes
    // In a real app, you'd use pose detection or ML
    
    // For now, we'll simulate detection based on image properties
    // This is a placeholder - replace with actual detection logic
    
    // Simulate a pushup every few frames (for testing)
    _frameCount++;
    
    if (_frameCount % 60 == 0) { // Roughly every 2 seconds at 30fps
      _pushupCount++;
      onPushupCountChanged?.call(_pushupCount);
      
      // Add time using dynamic conversion rate
      TimeBankManager.addPushups(1);
      
      if (kDebugMode) {
        print('[PushupDetector] Count: $_pushupCount');
      }
    }
  }

  Future<void> stopDetection() async {
    _isDetecting = false;
    if (_controller != null && _controller!.value.isStreamingImages) {
      await _controller!.stopImageStream();
    }
  }

  Future<void> dispose() async {
    await stopDetection();
    await _controller?.dispose();
    _controller = null;
  }

  int get pushupCount => _pushupCount;
}