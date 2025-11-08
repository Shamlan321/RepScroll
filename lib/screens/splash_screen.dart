import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../services/instagram_monitor.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _status = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _status = 'Checking permissions...';
    });

    final granted = await PermissionService.ensureAllRequired();

    if (!mounted) return;

    if (granted) {
      setState(() {
        _status = 'Ready';
      });
      // Start Instagram monitoring now that permissions are granted.
      InstagramMonitor.start();
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } else {
      setState(() {
        _status = 'Setup required';
      });
      // Navigate to onboarding/welcome route
      Navigator.of(context).pushReplacementNamed('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                height: 64,
                width: 64,
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 16),
              Text(
                _status,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'FitScroll is preparing your experience',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}