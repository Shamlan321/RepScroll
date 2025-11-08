import 'package:flutter/material.dart';

/// PermissionItem - reusable UI for showing and requesting a permission.
///
/// Example:
/// PermissionItem(
///   icon: Icons.camera_alt,
///   title: 'Camera Access',
///   description: 'Required to detect and count your pushups.',
///   granted: cameraGranted,
///   actionLabel: cameraGranted ? 'Granted' : 'Request',
///   onAction: cameraGranted ? null : requestCamera,
///   onOpenSettings: openSystemSettings, // optional
/// )
class PermissionItem extends StatelessWidget {
  const PermissionItem({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.actionLabel,
    required this.onAction,
    this.onOpenSettings,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
    this.elevation = 2,
    this.borderRadius = 12,
    this.dense = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onOpenSettings;

  final EdgeInsetsGeometry margin;
  final double elevation;
  final double borderRadius;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final okColor = const Color(0xFF4CAF50);
    final okBg = const Color(0x334CAF50);
    final errColor = const Color(0xFFF44336);
    final errBg = const Color(0x33F44336);

    final chipColor = granted ? okBg : errBg;
    final chipText = granted ? 'Granted' : 'Denied';
    final chipTextColor = granted ? const Color(0xFF2E7D32) : const Color(0xFFB71C1C);

    return Card(
      elevation: elevation,
      margin: margin,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(borderRadius)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: granted ? okColor : errColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: dense ? theme.textTheme.titleSmall : theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: chipColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          chipText,
                          style: TextStyle(
                            color: chipTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (onOpenSettings != null)
                        TextButton(
                          onPressed: onOpenSettings,
                          child: const Text('Open Settings'),
                        ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: onAction,
                        child: Text(actionLabel),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}