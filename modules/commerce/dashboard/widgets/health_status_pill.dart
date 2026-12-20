import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

import '../models/health.dart';
import 'health_visuals.dart';

class HealthStatusPill extends StatelessWidget {
  const HealthStatusPill({required this.tone, super.key});

  final HealthTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = healthToneColors(theme.colorScheme, tone);

    return AlhambraStatusPill(
      icon: healthStatusIcon(tone),
      label: healthStatusLabel(tone),
      color: colors.foreground,
      backgroundColor: colors.background,
      borderColor: colors.border,
    );
  }
}
