import 'package:flutter/material.dart';

import 'package:alhambra_ui/alhambra_ui.dart';

/// Finance-owned compatibility adapter for compact checklist labels.
///
/// Status meaning and color selection stay with the Finance caller. The
/// shared AHStatusPill owns only the neutral visual rendering.
class FinancialCloseStatusPill extends StatelessWidget {
  const FinancialCloseStatusPill({
    required this.label,
    required this.color,
    required this.isDarkMode,
    super.key,
  });

  final String label;
  final Color color;
  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    return AHStatusPill(
      label: label,
      color: color,
      maxWidth: 320,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      backgroundOpacity: isDarkMode ? 0.14 : 0.1,
      borderOpacity: 0.25,
      borderRadius: 999,
    );
  }
}
