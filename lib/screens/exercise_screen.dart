import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../services/pushup_detector.dart';
import '../services/time_bank_manager.dart';
import '../services/native_monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design_system/neon_button.dart';
import '../widgets/design_system/glass_container.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  CameraController? _cameraController;
  final PushupDetector _detector = PushupDetector();

  bool _isProcessing = false;
  bool _isDisposed = false;
  int _currentCount = 0;
  String _currentStage = 'up';
  Pose? _currentPose;
  Size? _imageSize;
  int _earnedMinutes = 0;
  bool _isFormValid = false;
  bool _isTrackingStarted = false; // New flag for start screen

  @override
  void initState() {
    super.initState();
    // Hide native overlay when exercise screen opens (user is earning time)
    NativeMonitorService.hideOverlay();
    WakelockPlus.enable();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeCamera();
    });
    _listenToDetector();
    _updateEarnedMinutes();
  }

  // ... (rest of file)

  @override
  void dispose() {
    _isDisposed = true;
    // setExerciseScreenActive removed — native service handles state automatically
    WakelockPlus.disable();
    try {
      if (_cameraController != null &&
          _cameraController!.value.isStreamingImages) {
        _cameraController!.stopImageStream();
      }
    } catch (e) {
      // Ignore
    }
    _cameraController?.dispose();
    _detector.close();
    super.dispose();
  }

  void _updateEarnedMinutes() async {
    final minutes = await TimeBankManager.convertPushupsToMinutes(_currentCount);
    setState(() {
      _earnedMinutes = minutes;
    });
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      final previewSize = _cameraController!.value.previewSize;
      if (previewSize != null) {
        final bool isPortrait = previewSize.height > previewSize.width;
        _imageSize = isPortrait
            ? Size(previewSize.height, previewSize.width)
            : Size(previewSize.width, previewSize.height);
      }

      await _cameraController!.startImageStream((image) async {
        if (!_isTrackingStarted) return; // Skip processing if not started
        if (_isProcessing || _isDisposed) return;
        _isProcessing = true;
        try {
          if (_isDisposed) return;
          final input = _cameraImageToInputImage(image);
          if (input != null && !_isDisposed) {
            await _detector.processImage(input);
          }
        } catch (e) {
          if (!_isDisposed) {
            debugPrint('[ExerciseScreen] Error processing image: $e');
          }
        } finally {
          _isProcessing = false;
        }
      });

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[ExerciseScreen] Camera init error: $e');
    }
  }

  String _feedback = 'Get into position';

  // ... (existing vars)

  void _listenToDetector() {
    _detector.countStream.listen((count) {
      if (count > _currentCount) {
          HapticFeedback.heavyImpact();
          
          // Real-time saving: Add the delta (new pushups) immediately
          final delta = count - _currentCount;
          if (delta > 0) {
            TimeBankManager.addPushups(delta);
          }
      }
      setState(() {
        _currentCount = count;
      });
      _updateEarnedMinutes();
    });

    _detector.stateStream.listen((stage) {
      setState(() {
        _currentStage = stage;
      });
    });
    
    _detector.feedbackStream.listen((msg) {
        setState(() {
            _feedback = msg;
        });
    });

    _detector.poseStream.listen((pose) {
      if (!_isDisposed) {
        setState(() {
          _currentPose = pose;
        });
      }
    });

    _detector.formValidStream.listen((isValid) {
      if (!_isDisposed && _isFormValid != isValid) {
        setState(() {
          _isFormValid = isValid;
        });
      }
    });
  }

  InputImage? _cameraImageToInputImage(CameraImage image) {
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final rotationInt = _cameraController?.description.sensorOrientation ?? 0;
      final rotation = InputImageRotationValue.fromRawValue(rotationInt) ??
          InputImageRotation.rotation0deg;

      final size = Size(image.width.toDouble(), image.height.toDouble());

      final metadata = InputImageMetadata(
        size: size,
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      );

      switch (metadata.rotation) {
        case InputImageRotation.rotation90deg:
        case InputImageRotation.rotation270deg:
          _imageSize = Size(size.height, size.width);
          break;
        case InputImageRotation.rotation0deg:
        case InputImageRotation.rotation180deg:
          _imageSize = Size(size.width, size.height);
          break;
      }
      return InputImage.fromBytes(bytes: bytes, metadata: metadata);
    } catch (e) {
      debugPrint('[ExerciseScreen] InputImage conversion error: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReady =
        _cameraController != null && _cameraController!.value.isInitialized;

    if (!isReady) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview
          SizedBox.expand(
            child: Builder(builder: (context) {
              final orientation = MediaQuery.of(context).orientation;
              final pv = _cameraController!.value.previewSize!;
              final double previewW =
                  orientation == Orientation.portrait ? pv.height : pv.width;
              final double previewH =
                  orientation == Orientation.portrait ? pv.width : pv.height;

              return FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: previewW,
                  height: previewH,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(_cameraController!),
                      // Gradient overlay for better text visibility (active mode)
                      if (_isTrackingStarted)
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.6),
                                Colors.transparent,
                                Colors.black.withOpacity(0.8),
                              ],
                              stops: const [0.0, 0.4, 1.0],
                            ),
                          ),
                        ),
                      // Heavy overlay for start screen (inactive mode)
                      if (!_isTrackingStarted)
                         Container(color: Colors.black.withOpacity(0.7)),
                         
                      if (_isTrackingStarted)
                        CustomPaint(
                          painter: _PosePainter(
                            pose: _currentPose,
                            imageSize: _imageSize,
                            flipHorizontal: _cameraController!
                                    .description.lensDirection ==
                                CameraLensDirection.front,
                            isFormValid: _isFormValid,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),

          // Start Screen UI
          if (!_isTrackingStarted)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Back button at top left
                    Align(
                        alignment: Alignment.topLeft,
                        child: GlassContainer(
                            padding: const EdgeInsets.all(12),
                            borderRadius: BorderRadius.circular(50),
                            onTap: () => _handleExit(),
                            child: const Icon(Icons.close, color: Colors.white),
                        ),
                    ),
                    const Spacer(),
                    
                    const Icon(Icons.phone_android, size: 64, color: Colors.white),
                    const SizedBox(height: 24),
                    Text(
                      'Place Phone on Floor',
                      style: AppTheme.headlineMedium.copyWith(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Lean it against a wall or object.\nEnsure your full body is visible.',
                      style: AppTheme.bodyLarge.copyWith(color: AppTheme.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    
                    const Spacer(),
                    NeonButton(
                      text: 'Start Pushups',
                      icon: Icons.play_arrow,
                      onPressed: () {
                          setState(() {
                              _isTrackingStarted = true;
                          });
                      },
                      fullWidth: true,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),


          // Active Tracking UI
          if (_isTrackingStarted)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassContainer( // Exit button (Active mode)
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(50),
                          onTap: () => _handleExit(), // Standard exit
                          child: const Icon(Icons.close, color: Colors.white),
                        ),
                        GlassContainer(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          borderRadius: BorderRadius.circular(20),
                          child: Row(
                            children: [
                              const Icon(Icons.timer,
                                  color: AppTheme.primary, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                '$_earnedMinutes min earned',
                                style: AppTheme.labelLarge
                                    .copyWith(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    
                    // LIVE FEEDBACK
                    if (_feedback.isNotEmpty)
                      GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        borderRadius: BorderRadius.circular(16),
                        child: Text(
                            _feedback.toUpperCase(),
                            style: AppTheme.headlineMedium.copyWith(
                                color: _isFormValid ? AppTheme.accent : AppTheme.textSecondary,
                                fontSize: 20, // Slightly smaller
                                letterSpacing: 1.2,
                            ),
                            textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 24),
                    
                    // Counter
                    Column(
                      children: [
                        Text(
                          '$_currentCount',
                          style: AppTheme.displayLarge.copyWith(
                            fontSize: 120,
                            height: 1.0,
                            shadows: [
                              Shadow(
                                color: AppTheme.primary.withOpacity(0.5),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'PUSHUPS',
                          style: AppTheme.headlineMedium.copyWith(
                            color: AppTheme.textSecondary,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                    
                    const Spacer(),
                    
                    NeonButton(
                      text: 'Finish Workout',
                      onPressed: () => _handleExit(),
                      fullWidth: true,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleExit() async {
    if (_isDisposed) return;

    setState(() {
      _isDisposed = true;
    });

    // Real-time saving is now handled in listenToDetector.
    // We don't need to save here, as it's already done incrementally.

    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/dashboard',
        (route) => false,
      );
    }

    // Cleanup resources
    _cleanupResources();
  }

  Future<void> _cleanupResources() async {
    // ... cleanup ...

    try {
      if (_cameraController != null &&
          _cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
      }
    } catch (e) {
      debugPrint('[ExerciseScreen] Error stopping image stream: $e');
    }

    try {
      await _cameraController?.dispose();
      _cameraController = null;
    } catch (e) {
      debugPrint('[ExerciseScreen] Error disposing camera: $e');
    }

    try {
      _detector.close();
    } catch (e) {
      debugPrint('[ExerciseScreen] Error closing detector: $e');
    }
  }


}

class _PosePainter extends CustomPainter {
  _PosePainter({
    required this.pose,
    required this.imageSize,
    required this.flipHorizontal,
    required this.isFormValid,
  });

  final Pose? pose;
  final Size? imageSize;
  final bool flipHorizontal;
  final bool isFormValid;

  static const List<List<PoseLandmarkType>> _essentialConnections = [
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.nose, PoseLandmarkType.leftShoulder],
    [PoseLandmarkType.nose, PoseLandmarkType.rightShoulder],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (pose == null || imageSize == null) return;

    final double scaleX = size.width / imageSize!.width;
    final double scaleY = size.height / imageSize!.height;

    final linePaint = Paint()
      ..color = isFormValid ? AppTheme.success : AppTheme.primary
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final jointPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final double jointRadius = 6.0;

    Offset mapPoint(PoseLandmark lm) {
      double normalizedX, normalizedY;

      if (lm.x >= 0 && lm.x <= 1 && lm.y >= 0 && lm.y <= 1) {
        normalizedX = lm.x;
        normalizedY = lm.y;
      } else {
        normalizedX = lm.x / imageSize!.width;
        normalizedY = lm.y / imageSize!.height;
      }

      var x = normalizedX * size.width;
      var y = normalizedY * size.height;

      if (flipHorizontal) {
        x = size.width - x;
      }
      return Offset(x, y);
    }

    for (final pair in _essentialConnections) {
      final a = pose!.landmarks[pair.first];
      final b = pose!.landmarks[pair.last];
      if (a == null || b == null) continue;

      final pointA = mapPoint(a);
      final pointB = mapPoint(b);

      if (pointA.dx >= 0 &&
          pointA.dx <= size.width &&
          pointA.dy >= 0 &&
          pointA.dy <= size.height &&
          pointB.dx >= 0 &&
          pointB.dx <= size.width &&
          pointB.dy >= 0 &&
          pointB.dy <= size.height) {
        canvas.drawLine(pointA, pointB, linePaint);
        canvas.drawCircle(pointA, jointRadius, jointPaint);
        canvas.drawCircle(pointB, jointRadius, jointPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PosePainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.flipHorizontal != flipHorizontal ||
        oldDelegate.isFormValid != isFormValid;
  }
}
