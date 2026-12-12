import 'package:flutter/material.dart';

/// Consistent section heading and content grouping for dashboard surfaces.
class DashboardSection extends StatelessWidget {
  const DashboardSection({
    required this.title,
    required this.child,
    this.description,
    this.actions,
    this.spacing = 12,
    super.key,
  }) : assert(spacing >= 0);

  final String title;
  final String? description;
  final Widget child;
  final List<Widget>? actions;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  if (description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      description!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: actions!),
          ],
        ),
        SizedBox(height: spacing),
        child,
      ],
    );
  }
}
