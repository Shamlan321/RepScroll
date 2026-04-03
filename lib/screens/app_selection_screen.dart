import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';
import '../widgets/app_selection_list.dart';

class AppSelectionScreen extends StatelessWidget {
  final VoidCallback? onComplete;

  const AppSelectionScreen({super.key, this.onComplete});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: _AnimatedAppsBackdrop(),
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                title: Text(
                  'Select Apps',
                  style: AppTheme.heading3.copyWith(fontSize: 20),
                ),
                centerTitle: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const Expanded(
                child: AppSelectionList(),
              ),
              if (onComplete != null)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onComplete,
                      style: AppTheme.primaryButtonStyleLarge.copyWith(
                        backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
                        foregroundColor: const MaterialStatePropertyAll(Colors.white),
                      ),
                      child: const Text('Continue'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedAppsBackdrop extends StatefulWidget {
  @override
  State<_AnimatedAppsBackdrop> createState() => _AnimatedAppsBackdropState();
}

class _AnimatedAppsBackdropState extends State<_AnimatedAppsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -100 + 50 * _controller.value,
              right: -50,
              child: _blurBlob(const Color(0xFF7C3AED), 250),
            ),
            Positioned(
              bottom: -100 + 50 * (1 - _controller.value),
              left: -50,
              child: _blurBlob(const Color(0xFF00B4D8), 250),
            ),
          ],
        );
      },
    );
  }

  Widget _blurBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
        child: const SizedBox.expand(),
      ),
    );
  }
}
