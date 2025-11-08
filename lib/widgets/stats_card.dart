import 'package:flutter/material.dart';

/// StatsCard - a reusable card for dashboard metrics and summaries.
/// Provides a title, optional subtitle, optional leading icon,
/// and an optional body child for custom content.
///
/// Example:
/// StatsCard(
///   icon: Icons.timer,
///   title: 'Time Remaining',
///   subtitle: 'Today',
///   child: TimeDisplay(totalSeconds: 123),
/// )
class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.child,
    this.onTap,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 2,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 12,
    this.dense = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget? child;
  final VoidCallback? onTap;

  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = backgroundColor ?? Colors.white;
    final fg = foregroundColor ?? Colors.black87;

    final titleStyle = dense
        ? theme.textTheme.titleMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
          )
        : theme.textTheme.titleLarge?.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
          );

    final subtitleStyle = theme.textTheme.bodyMedium?.copyWith(
      color: fg.withOpacity(0.65),
    );

    return Material(
      color: bg,
      elevation: elevation,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (icon != null)
                    Container(
                      width: dense ? 32 : 40,
                      height: dense ? 32 : 40,
                      decoration: BoxDecoration(
                        color: fg.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        color: fg,
                        size: dense ? 18 : 22,
                      ),
                    ),
                  if (icon != null) const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: titleStyle),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: subtitleStyle),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              if (child != null) ...[
                const SizedBox(height: 12),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}