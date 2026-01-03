import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/installed_apps_service.dart';

class AppIcon extends StatefulWidget {
  final String packageName;
  final Uint8List? initialIconBytes;
  final double size;

  const AppIcon({
    super.key,
    required this.packageName,
    this.initialIconBytes,
    this.size = 48,
  });

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  Uint8List? _iconBytes;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  @override
  void didUpdateWidget(AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.packageName != widget.packageName) {
      _loadIcon();
    }
  }

  Future<void> _loadIcon() async {
    // 1. If provided initially
    if (widget.initialIconBytes != null) {
      if (mounted) {
        setState(() {
          _iconBytes = widget.initialIconBytes;
          _loaded = true;
        });
      }
      return;
    }

    // 2. Fetch from service (which checks cache)
    try {
      final bytes = await InstalledAppsService.getAppIcon(widget.packageName);
      
      if (mounted) {
        setState(() {
          _iconBytes = bytes;
          _loaded = true;
        });
      }
    } catch (e) {
      debugPrint('[AppIcon] Error loading icon for ${widget.packageName}: $e');
      if (mounted) {
        setState(() {
          _loaded = true; // Mark as loaded even on error to stop loading indicator
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(12),
        image: _iconBytes != null
            ? DecorationImage(
                image: MemoryImage(_iconBytes!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: _iconBytes == null
          ? Center(
              child: _loaded
                  ? const Icon(Icons.android, color: Colors.white54, size: 24)
                  : const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white54),
                      ),
                    ),
            )
          : null,
    );
  }
}
