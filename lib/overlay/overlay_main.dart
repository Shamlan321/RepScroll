import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart' as overlay;

/// Entry point for the overlay window spawned by flutter_overlay_window.
/// This runs in a separate Flutter engine isolated from the main app.
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OverlayBlockApp());
}

class OverlayBlockApp extends StatelessWidget {
  const OverlayBlockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const _OverlayBlockView(),
    );
  }
}

class _OverlayBlockView extends StatefulWidget {
  const _OverlayBlockView({super.key});

  @override
  State<_OverlayBlockView> createState() => _OverlayBlockViewState();
}

class _OverlayBlockViewState extends State<_OverlayBlockView> {
  String _message = "Your Instagram time has expired!";
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    // Listen for data shared from the main isolate
    overlay.FlutterOverlayWindow.overlayListener.listen((data) {
      try {
        if (data is Map) {
          setState(() {
            _message = (data['message'] ?? _message).toString();
            final rem = data['remaining_time'];
            if (rem is int) _remainingSeconds = rem;
            if (rem is String) _remainingSeconds = int.tryParse(rem) ?? _remainingSeconds;
          });
        }
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return Scaffold(
      backgroundColor: const Color(0xFF4A148C), // Dark purple background
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 48,
                    color: Color(0xFFFF5252),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Time's up",
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _message,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Remaining: $minutes:${seconds.toString().padLeft(2, '0')}',
                    style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // Launch exercise screen via method channel
                      try {
                        await overlay.FlutterOverlayWindow.sendDataToMain({
                          'action': 'open_exercise',
                        });
                        await overlay.FlutterOverlayWindow.closeOverlay();
                      } catch (e) {
                        // Fallback: just close overlay
                        await overlay.FlutterOverlayWindow.closeOverlay();
                      }
                    },
                    icon: const Icon(Icons.fitness_center),
                    label: const Text('Do PushUps'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B1FA2),
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      // Close the overlay window
                      await overlay.FlutterOverlayWindow.closeOverlay();
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Dismiss'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white38),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Earn time by doing pushups!',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.white60),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}