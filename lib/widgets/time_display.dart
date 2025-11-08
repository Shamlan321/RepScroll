import 'package:flutter/material.dart';

/// TimeDisplay - reusable widget to show a mm:ss time value with optional label.
///
/// Usage:
/// TimeDisplay(totalSeconds: 125) // renders "02:05"
///
/// You can customize typography and layout via properties.
class TimeDisplay extends StatelessWidget {
  const TimeDisplay({
    super.key,
    required this.totalSeconds,
    this.label,
    this.labelStyle,
    this.timeStyle,
    this.center = true,
    this.padWithZeros = true,
    this.leadingIcon,
    this.iconColor,
  });

  /// Total time in seconds to display.
  final int totalSeconds;

  /// Optional label shown above the time string.
  final String? label;

  /// Style for the label text.
  final TextStyle? labelStyle;

  /// Style for the formatted time text.
  final TextStyle? timeStyle;

  /// Whether to center contents; if false, uses start alignment.
  final bool center;

  /// If true, pads minutes and seconds with leading zeros (e.g., 02:05).
  final bool padWithZeros;

  /// Optional leading icon next to the time string (e.g., Icons.timer).
  final IconData? leadingIcon;

  /// Optional color for leading icon.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final formatted = _format(minutes, seconds, padWithZeros: padWithZeros);

    final theme = Theme.of(context);
    final alignment =
        center ? CrossAxisAlignment.center : CrossAxisAlignment.start;

    final defaultLabelStyle = theme.textTheme.titleMedium;
    final defaultTimeStyle =
        theme.textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: labelStyle ?? defaultLabelStyle,
          ),
          const SizedBox(height: 6),
        ],
        Row(
          mainAxisAlignment:
              center ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                color: iconColor ?? theme.colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              formatted,
              style: timeStyle ?? defaultTimeStyle,
            ),
          ],
        ),
      ],
    );
  }

  /// Format minutes/seconds as mm:ss, optionally padding with zeros.
  static String _format(int minutes, int seconds, {bool padWithZeros = true}) {
    final m = padWithZeros ? minutes.toString().padLeft(2, '0') : '$minutes';
    final s = seconds.toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Convenience to format an arbitrary number of seconds.
  static String formatSeconds(int totalSeconds, {bool padWithZeros = true}) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return _format(minutes, seconds, padWithZeros: padWithZeros);
  }
}