import 'package:flutter/material.dart';

import '../models/financial_report_pack.dart';
import '../models/financial_report_release_control.dart';
import 'financial_report_compliance_panel.dart';
import 'financial_report_release_control_summary_panel.dart';

/// Composes report-pack compliance and release governance without merging
/// their independent readiness or lifecycle semantics.
class FinancialReportGovernanceSummary extends StatelessWidget {
  const FinancialReportGovernanceSummary({
    required this.pack,
    required this.isDarkMode,
    this.releaseControlSummary,
    super.key,
  });

  final FinancialReportPack pack;
  final bool isDarkMode;
  final FinancialReportReleaseControlSummary? releaseControlSummary;

  @override
  Widget build(BuildContext context) {
    final releaseSummary = releaseControlSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinancialReportCompliancePanel(pack: pack, isDarkMode: isDarkMode),
        if (releaseSummary != null) ...[
          const SizedBox(height: 16),
          FinancialReportReleaseControlSummaryPanel(summary: releaseSummary),
        ],
      ],
    );
  }
}
