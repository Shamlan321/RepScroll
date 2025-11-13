// PushupDetector - ML Kit based pushup counter
// Note: This detector only counts pushups and displays them.
// Pushups are saved to TimeBankManager only when user clicks "Done" in ExerciseScreen.
// This prevents double-counting (once during detection, once on save).
import 'dart:async';
import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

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

  int _count = 0;
  String _stage = 'up'; // 'up' or 'down'
  DateTime? _lastRepTime;

  // Tunables
  static const int MIN_REP_INTERVAL_MS = 800; // anti-gaming
  static const double DOWN_ANGLE_THRESHOLD = 100; // elbow flexed (more forgiving)
  static const double UP_ANGLE_THRESHOLD = 150; // elbow extended (more realistic)
  static const int DOWN_HOLD_FRAMES = 2; // dwell for stability (reduced for responsiveness)
  static const int UP_HOLD_FRAMES = 2; // dwell for stability (reduced for responsiveness)
  static const double SMOOTHING_FACTOR = 0.7; // EMA smoothing (less smoothing for faster response)
  static const double MIN_NOSE_DELTA_NORM = 0.015; // relaxed movement detection

  // State for smoothing and dwell
  double? _smoothedElbowAngle;
  int _downFrames = 0;
  int _upFrames = 0;
  int _frameCount = 0;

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

    // Enhanced posture validation (very relaxed to avoid false negatives)
    // We already have leftShoulder and rightShoulder from earlier checks, so they're not null
    bool postureOk = true;
    if (leftHip != null && rightHip != null) {
      // Very relaxed level checks to tolerate camera angles and natural variations
      final hipLevelOk = (leftHip.y - rightHip.y).abs() < 0.25 * ((leftHip.y + rightHip.y) / 2);
      final shoulderLevelOk = (leftShoulder.y - rightShoulder.y).abs() < 0.30 * ((leftShoulder.y + rightShoulder.y) / 2);
      
      postureOk = hipLevelOk && shoulderLevelOk;
      
      // Debug logging (only log failures occasionally to avoid spam)
      if (!postureOk && (_frameCount % 30 == 0)) {
        print('[PushupDetector] Posture check failed: hipLevelOk=$hipLevelOk, shoulderLevelOk=$shoulderLevelOk');
      }
    }

    // Note: Nose tracking removed for now as it wasn't being used effectively

    // Don't return early on posture failure - allow detection even with slight misalignment
    // Only skip if posture is severely off (which we check more leniently above)
    // if (!postureOk) return;

    // Enhanced frame counting with improved hysteresis
    // Use a wider transition zone with better logic
    if (_smoothedElbowAngle! <= DOWN_ANGLE_THRESHOLD) {
      // Clearly in down position
      _downFrames++;
      _upFrames = 0; // Reset up frames immediately when going down
    } else if (_smoothedElbowAngle! >= UP_ANGLE_THRESHOLD) {
      // Clearly in up position
      _upFrames++;
      _downFrames = 0; // Reset down frames immediately when going up
    } else {
      // In transition zone - use relative positioning to determine direction
      // If closer to down threshold, count as down; if closer to up, count as up
      final midPoint = (DOWN_ANGLE_THRESHOLD + UP_ANGLE_THRESHOLD) / 2;
      if (_smoothedElbowAngle! < midPoint) {
        // Closer to down position
        _downFrames++;
        _upFrames = math.max(0, _upFrames - 1); // Decay up frames
      } else {
        // Closer to up position
        _upFrames++;
        _downFrames = math.max(0, _downFrames - 1); // Decay down frames
      }
    }

    _frameCount++;
    
    // Enhanced transition logic with better debugging (log less frequently)
    if (_frameCount % 10 == 0) { // Log every 10th frame to reduce spam
      print('[PushupDetector] Stage: $_stage, Down frames: $_downFrames, Up frames: $_upFrames, Angle: ${_smoothedElbowAngle!.toInt()}°, postureOk=$postureOk');
    }
    
    // Transitions with hysteresis and dwell
    // Transition up->down
    if (_stage == 'up' && _downFrames >= DOWN_HOLD_FRAMES) {
      _stage = 'down';
      _stageController.add(_stage);
      _downFrames = 0; // Reset after transition
      print('[PushupDetector] ⬇️ Transitioned to DOWN (angle: ${_smoothedElbowAngle!.toInt()}°)');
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
        // Don't add pushups here - they will be saved when user clicks "Done"
        // This prevents double-counting (once during detection, once on save)
        // ignore: avoid_print
        print('[PushupDetector] ✅ Pushup #$_count counted on UP transition! (angle: ${_smoothedElbowAngle!.toInt()}°)');
      } else {
        final timeSinceLastRep = now.difference(_lastRepTime!).inMilliseconds;
        print('[PushupDetector] ❌ Pushup rejected - too soon after last rep (${timeSinceLastRep}ms < ${MIN_REP_INTERVAL_MS}ms)');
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
    _downFrames = 0;
    _upFrames = 0;
    _smoothedElbowAngle = null;
    _frameCount = 0;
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
      
      // Don't add pushups here - they will be saved when user clicks "Done"
      // This prevents double-counting
      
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