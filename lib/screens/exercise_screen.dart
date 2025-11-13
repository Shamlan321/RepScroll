import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../services/pushup_detector.dart';
import '../services/time_bank_manager.dart';
import '../services/stats_service.dart';
import '../theme/app_theme.dart';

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

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _listenToDetector();
    _updateEarnedMinutes();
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
        ResolutionPreset.high, // Changed from medium to high for better pose detection
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      // Use preview size for overlay mapping (more stable than raw frame dims)
      final previewSize = _cameraController!.value.previewSize;
      if (previewSize != null) {
        // The camera preview size is typically reported in landscape orientation
        // For most devices, we should swap for portrait mode
        final bool isPortrait = previewSize.height > previewSize.width;
        _imageSize = isPortrait
            ? Size(previewSize.height, previewSize.width)
            : Size(previewSize.width, previewSize.height);
        
        // Debug print
        print('[ExerciseScreen] Preview size: ${previewSize.width}x${previewSize.height}');
        print('[ExerciseScreen] Orientation: ${isPortrait ? "Portrait" : "Landscape"}');
        print('[ExerciseScreen] Image size set to: ${_imageSize!.width}x${_imageSize!.height}');
      }

      await _cameraController!.startImageStream((image) async {
        if (_isProcessing || _isDisposed) return;
        _isProcessing = true;
        try {
          if (_isDisposed) return; // Check again after setting flag
          final input = _cameraImageToInputImage(image);
          if (input != null && !_isDisposed) {
            await _detector.processImage(input);
          }
        } catch (e) {
          // Ignore errors during disposal
          if (!_isDisposed) {
            print('[ExerciseScreen] Error processing image: $e');
          }
        } finally {
          _isProcessing = false;
        }
      });

      if (mounted) setState(() {});
    } catch (e) {
      // ignore: avoid_print
      print('[ExerciseScreen] Camera init error: $e');
    }
  }

  void _listenToDetector() {
    _detector.countStream.listen((count) {
      setState(() {
        _currentCount = count;
      });
      _updateEarnedMinutes();
      HapticFeedback.selectionClick();
    });

    _detector.stageStream.listen((stage) {
      setState(() {
        _currentStage = stage;
      });
    });

    _detector.poseStream.listen((pose) {
      setState(() {
        _currentPose = pose;
      });
      print('[ExerciseScreen] Pose detected: ${pose != null ? 'Yes' : 'No'}, landmarks: ${pose?.landmarks.length ?? 0}');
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
      final rotation =
          InputImageRotationValue.fromRawValue(rotationInt) ?? InputImageRotation.rotation0deg;

      // Use actual raw image size as metadata to match the ByteBuffer size
      final size = Size(image.width.toDouble(), image.height.toDouble());

      final metadata = InputImageMetadata(
        size: size,
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      );

      // Update overlay imageSize to effective rotated dimensions used by ML Kit
      // This ensures the painter scales landmarks to the same aspect as the preview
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
      // Debug
      // ignore: avoid_print
      print('[ExerciseScreen] Effective imageSize for overlay: ${_imageSize!.width}x${_imageSize!.height} (raw ${size.width}x${size.height}, rot=${metadata.rotation})');

      return InputImage.fromBytes(bytes: bytes, metadata: metadata);
    } catch (e) {
      // ignore: avoid_print
      print('[ExerciseScreen] InputImage conversion error: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReady = _cameraController != null && _cameraController!.value.isInitialized;

    if (!isReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.secondaryBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview
          Center(
            child: Builder(builder: (context) {
              final orientation = MediaQuery.of(context).orientation;
              final pv = _cameraController!.value.previewSize!;
              final double previewW = orientation == Orientation.portrait ? pv.height : pv.width;
              final double previewH = orientation == Orientation.portrait ? pv.width : pv.height;

              return ClipRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: previewW,
                    height: previewH,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(_cameraController!),
                        // Gradient overlay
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
                              stops: const [0.0, 0.5, 1.0],
                            ),
                          ),
                        ),
                        CustomPaint(
                          painter: _PosePainter(
                            pose: _currentPose,
                            imageSize: _imageSize,
                            flipHorizontal: _cameraController!.description.lensDirection == CameraLensDirection.front,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          // Top Section
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacing6,
                vertical: AppTheme.spacing12,
              ),
              child: Column(
                children: [
                  // Close Button
                  Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      onPressed: () => _handleExit(),
                      icon: const Icon(Icons.close, color: AppTheme.textWhite),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withOpacity(0.3),
                        shape: const CircleBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacing8),
                  // Pushup Count Display
                  Column(
                    children: [
                      Text(
                        '$_currentCount',
                        style: AppTheme.heading1.copyWith(
                          fontSize: 120,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacing2),
                      Text(
                        'PUSHUPS',
                        style: AppTheme.bodyLarge.copyWith(
                          fontSize: 24,
                          color: AppTheme.textGray300,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacing4),
                      // Green Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacing6,
                          vertical: AppTheme.spacing2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen,
                          borderRadius: BorderRadius.circular(AppTheme.radius2xl),
                        ),
                        child: Text(
                          '$_currentCount reps = $_earnedMinutes minutes',
                          style: AppTheme.labelMedium.copyWith(
                            color: AppTheme.textBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Bottom Section
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing6,
                  vertical: AppTheme.spacing12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Position Indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing8,
                        vertical: AppTheme.spacing3,
                      ),
                      decoration: AppTheme.warningBadgeDecoration,
                      child: Text(
                        _currentStage.toUpperCase(),
                        style: AppTheme.bodyLarge.copyWith(
                          fontSize: 20,
                          color: AppTheme.textBlack,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing6),
                    // Done Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => _handleExit(savePushups: true),
                        style: AppTheme.primaryButtonStyleLarge,
                        child: Text(
                          'DONE',
                          style: AppTheme.labelLarge,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleExit({bool savePushups = false}) async {
    if (_isDisposed) return;
    
    setState(() {
      _isDisposed = true;
    });

    // Wait for any ongoing processing to complete
    while (_isProcessing) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    // Stop image stream first
    try {
      if (_cameraController != null && _cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
      }
    } catch (e) {
      print('[ExerciseScreen] Error stopping image stream: $e');
    }

    // Save pushups if requested
    if (savePushups && _currentCount > 0) {
      try {
        // Only add pushups if count is valid (prevent double-counting)
        final currentTotal = await StatsService.getTodayPushups();
        // Check if we're adding more than what's already recorded
        // This prevents accumulation issues
        if (_currentCount > 0) {
          await TimeBankManager.addPushups(_currentCount);
          print('[ExerciseScreen] Saved $_currentCount pushups (previous total: $currentTotal)');
        }
      } catch (e) {
        print('[ExerciseScreen] Error saving pushups: $e');
      }
    }

    // Dispose camera and detector
    try {
      await _cameraController?.dispose();
      _cameraController = null;
    } catch (e) {
      print('[ExerciseScreen] Error disposing camera: $e');
    }

    try {
      _detector.close();
    } catch (e) {
      print('[ExerciseScreen] Error closing detector: $e');
    }

    // Always navigate to dashboard/home screen
    // This ensures consistent behavior regardless of how the exercise screen was opened
    // (whether from overlay with pushReplacementNamed or from app with pushNamed)
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/dashboard',
        (route) => false, // Remove all previous routes to ensure clean navigation stack
      );
    }
  }

  @override
  void dispose() {
    // Mark as disposed to prevent any further processing
    _isDisposed = true;
    
    // Stop image stream synchronously if still running
    try {
      if (_cameraController != null && _cameraController!.value.isStreamingImages) {
        _cameraController!.stopImageStream();
      }
    } catch (e) {
      // Ignore errors during disposal
    }

    // Dispose resources
    _cameraController?.dispose();
    _detector.close();
    super.dispose();
  }
}

class _PosePainter extends CustomPainter {
  _PosePainter({required this.pose, required this.imageSize, required this.flipHorizontal});

  final Pose? pose;
  final Size? imageSize;
  final bool flipHorizontal;

  static const List<List<PoseLandmarkType>> _connections = [
    // Torso
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    // Left arm
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    // Right arm
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    // Left leg
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    // Right leg
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (pose == null || imageSize == null) {
      // Debug print when we don't have pose or imageSize
      if (pose == null) {
        print('[PosePainter] No pose data available');
      }
      if (imageSize == null) {
        print('[PosePainter] No imageSize available');
      }
      return;
    }

    print('[PosePainter] Canvas size: ${size.width}x${size.height}, Image size: ${imageSize!.width}x${imageSize!.height}');

    // Calculate proper scaling factors to map image coordinates to canvas coordinates
    final double scaleX = size.width / imageSize!.width;
    final double scaleY = size.height / imageSize!.height;
    
    print('[PosePainter] Scale factors - X: $scaleX, Y: $scaleY');
    
    final linePaint = Paint()
      ..color = const Color(0xFF00FF88) // Bright green color for visibility
      ..strokeWidth = 4.0 // Increased stroke width for better visibility
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    Offset mapPoint(PoseLandmark lm) {
      // ML Kit pose coordinates can be in different formats
      // Let's detect if they're normalized (0-1) or pixel coordinates
      double normalizedX, normalizedY;
      
      // Check if coordinates are already normalized (0-1 range)
      if (lm.x >= 0 && lm.x <= 1 && lm.y >= 0 && lm.y <= 1) {
        // Coordinates are normalized
        normalizedX = lm.x;
        normalizedY = lm.y;
      } else {
        // Coordinates are in pixel format, normalize them
        normalizedX = lm.x / imageSize!.width;
        normalizedY = lm.y / imageSize!.height;
      }
      
      // Scale to canvas coordinates
      var x = normalizedX * size.width;
      var y = normalizedY * size.height;
      
      print('[PosePainter] Raw coords: (${lm.x}, ${lm.y}), Normalized: ($normalizedX, $normalizedY), Canvas: ($x, $y)');
      
      // Flip horizontally for front camera
      if (flipHorizontal) {
        x = size.width - x;
      }
      return Offset(x, y);
    }

    // Draw the pose connections
    int drawnLines = 0;
    for (final pair in _connections) {
      final a = pose!.landmarks[pair.first];
      final b = pose!.landmarks[pair.last];
      if (a == null || b == null) continue;
      
      final pointA = mapPoint(a);
      final pointB = mapPoint(b);
      
      // Bounds check - only draw if points are within canvas bounds
      if (pointA.dx >= 0 && pointA.dx <= size.width && 
          pointA.dy >= 0 && pointA.dy <= size.height &&
          pointB.dx >= 0 && pointB.dx <= size.width && 
          pointB.dy >= 0 && pointB.dy <= size.height) {
        canvas.drawLine(pointA, pointB, linePaint);
        drawnLines++;
      } else {
        print('[PosePainter] Line skipped - out of bounds: A(${pointA.dx}, ${pointA.dy}), B(${pointB.dx}, ${pointB.dy})');
      }
    }
    
    print('[PosePainter] Drew $drawnLines lines');
    
    // Also draw circles at each landmark for better visibility
    final pointPaint = Paint()
      ..color = const Color(0xFF00FF88)
      ..style = PaintingStyle.fill;
    
    int drawnPoints = 0;
    for (final landmark in pose!.landmarks.values) {
      final point = mapPoint(landmark);
      
      // Only draw if point is within canvas bounds
      if (point.dx >= 0 && point.dx <= size.width && 
          point.dy >= 0 && point.dy <= size.height) {
        canvas.drawCircle(point, 6.0, pointPaint);
        drawnPoints++;
      } else {
        print('[PosePainter] Point skipped - out of bounds: (${point.dx}, ${point.dy})');
      }
    }
    
    print('[PosePainter] Drew $drawnPoints points out of ${pose!.landmarks.values.length}');
  }

  @override
  bool shouldRepaint(covariant _PosePainter oldDelegate) {
    return oldDelegate.pose != pose || oldDelegate.imageSize != imageSize || oldDelegate.flipHorizontal != flipHorizontal;
  }
}