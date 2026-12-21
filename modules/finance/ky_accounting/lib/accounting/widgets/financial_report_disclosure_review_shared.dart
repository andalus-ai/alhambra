import 'package:flutter/material.dart';
import 'package:alhambra_ui/alhambra_ui.dart';

import 'financial_report_panel_components.dart';
import 'financial_report_tinted_surface_components.dart';

/// Finance compatibility adapter around the domain-neutral status pill.
class FinancialReportDisclosureStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const FinancialReportDisclosureStatusBadge({
    required this.label,
    required this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return AHStatusPill(
      label: label,
      color: color,
      maxWidth: 220,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      backgroundOpacity: 0.1,
      borderOpacity: 0.24,
      borderRadius: 999,
    );
  }
}

class FinancialReportDisclosureIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const FinancialReportDisclosureIcon({
    required this.icon,
    required this.color,
    this.size = 42,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FinancialReportTintedSurface(
      color: color,
      width: size,
      minHeight: size,
      padding: EdgeInsets.zero,
      fillAlpha: 0.1,
      borderAlpha: 0.24,
      child: Center(child: Icon(icon, color: color, size: size * 0.52)),
    );
  }
}

class FinancialReportDisclosureSurface extends StatelessWidget {
  final Widget child;

  const FinancialReportDisclosureSurface({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FinancialReportPanelSurface(
      isDarkMode: theme.brightness == Brightness.dark,
      padding: const EdgeInsets.all(16),
      backgroundColor: colorScheme.surface,
      borderColor: colorScheme.outlineVariant,
      child: child,
    );
  }
}

class FinancialReportDisclosureSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const FinancialReportDisclosureSectionTitle({
    required this.icon,
    required this.title,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
