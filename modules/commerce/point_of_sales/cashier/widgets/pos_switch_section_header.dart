import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

class POSSwitchSectionHeader extends StatelessWidget {
  final String title;
  final String countLabel;
  final BoxConstraints constraints;

  const POSSwitchSectionHeader({
    super.key,
    required this.title,
    required this.countLabel,
    this.constraints = const BoxConstraints(),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ConstrainedBox(
      constraints: constraints,
      child: AHSectionHeader(
        title: title,
        titleStyle: theme.textTheme.labelMedium?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w900,
        ),
        trailing: Text(countLabel),
        trailingStyle: theme.textTheme.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
