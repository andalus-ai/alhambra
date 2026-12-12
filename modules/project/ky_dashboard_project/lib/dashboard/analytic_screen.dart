import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';

import '../analytics/project_analytics_overview.dart';
import '../analytics/project_analytics_provider.dart';
import '../analytics/project_analytics_query.dart';

/// Builds a UTC query from the selected calendar range using host timezone rules.
typedef ProjectAnalyticsQueryFactory = ProjectAnalyticsQuery Function(
  DateTimeRange range,
  String timeZone,
);

/// Visitor analytics presentation backed only by host-authorized read models.
class AnalyticScreen extends StatefulWidget {
  const AnalyticScreen({
    this.catalog,
    this.analyticsProvider,
    this.timeZone = 'UTC',
    this.queryFactory,
    this.initialRange,
    super.key,
  }) : assert(
         timeZone == 'UTC' || queryFactory != null,
         'A queryFactory is required for non-UTC analytics timezones.',
       );

  final TenunChartCatalog? catalog;
  final ProjectAnalyticsProvider? analyticsProvider;
  final String timeZone;
  /// Required for non-UTC zones so the host can apply its IANA timezone database.
  final ProjectAnalyticsQueryFactory? queryFactory;
  final DateTimeRange? initialRange;

  @override
  State<AnalyticScreen> createState() => _AnalyticScreenState();
}

class _AnalyticScreenState extends State<AnalyticScreen> {
  late DateTimeRange _range;
  Future<ProjectAnalyticsOverview>? _overview;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = widget.initialRange ??
        DateTimeRange(
          start: DateTime(now.year, now.month, now.day).subtract(
            const Duration(days: 29),
          ),
          end: DateTime(now.year, now.month, now.day),
        );
    _load();
  }

  @override
  void didUpdateWidget(covariant AnalyticScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRange != widget.initialRange &&
        widget.initialRange != null) {
      _range = widget.initialRange!;
    }
    if (oldWidget.analyticsProvider != widget.analyticsProvider ||
        oldWidget.timeZone != widget.timeZone ||
        oldWidget.queryFactory != widget.queryFactory ||
        oldWidget.initialRange != widget.initialRange) {
      _load();
    }
  }

  ProjectAnalyticsQuery get _query {
    final factory = widget.queryFactory;
    if (factory != null) return factory(_range, widget.timeZone);
    if (widget.timeZone != 'UTC') {
      throw ArgumentError('A queryFactory is required for non-UTC analytics timezones.');
    }
    final start = DateTime.utc(_range.start.year, _range.start.month, _range.start.day);
    final end = DateTime.utc(_range.end.year, _range.end.month, _range.end.day)
        .add(const Duration(days: 1));
    return ProjectAnalyticsQuery(
      startUtc: start,
      endExclusiveUtc: end,
      timeZone: widget.timeZone,
    );
  }

  void _load() {
    final provider = widget.analyticsProvider;
    if (provider == null) {
      _overview = null;
      return;
    }
    try {
      _overview = provider.loadOverview(_query);
    } catch (error, stackTrace) {
      _overview = Future<ProjectAnalyticsOverview>.error(error, stackTrace);
    }
  }

  Future<void> _selectRange() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _range,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _range = selected;
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Visitor Analytics', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: widget.analyticsProvider == null ? null : _selectRange,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('${_date(_range.start)} – ${_date(_range.end)}'),
            ),
            const Spacer(),
            if (widget.analyticsProvider != null)
              IconButton(
                tooltip: 'Refresh analytics',
                onPressed: () => setState(_load),
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.analyticsProvider == null)
          const _InfoCard(
            message: 'Connect a host ProjectAnalyticsProvider to load visitor metrics.',
          )
        else
          FutureBuilder<ProjectAnalyticsOverview>(
            future: _overview,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return _InfoCard(
                  message: 'Analytics could not be loaded.',
                  action: TextButton.icon(
                    onPressed: () => setState(_load),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                );
              }
              final data = snapshot.data;
              if (data == null ||
                  (data.metrics.isEmpty &&
                      data.topPages.isEmpty &&
                      data.deviceBreakdown.isEmpty)) {
                return const _InfoCard(message: 'No analytics are available for this period.');
              }
              return _AnalyticsOverview(data: data);
            },
          ),
        if (widget.catalog != null) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 720,
            child: TenunDashboardView(
              catalog: widget.catalog!,
              limit: 12,
              chartHeight: 240,
            ),
          ),
        ],
      ],
    );
  }
}

class _AnalyticsOverview extends StatelessWidget {
  const _AnalyticsOverview({required this.data});

  final ProjectAnalyticsOverview data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.metrics.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 560
                      ? 2
                      : 1;
              final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final metric in data.metrics)
                    SizedBox(
                      width: width,
                      child: _MetricCard(metric: metric),
                    ),
                ],
              );
            },
          ),
        if (data.topPages.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Top pages', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Page')),
                  DataColumn(label: Text('Views'), numeric: true),
                  DataColumn(label: Text('Unique visitors'), numeric: true),
                ],
                rows: [
                  for (final page in data.topPages)
                    DataRow(cells: [
                      DataCell(Text(page.path)),
                      DataCell(Text(page.views.toString())),
                      DataCell(Text(page.uniqueVisitors.toString())),
                    ]),
                ],
              ),
            ),
          ),
        ],
        if (data.deviceBreakdown.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Devices', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final device in data.deviceBreakdown)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(device.device)),
                              Text('${(device.share * 100).toStringAsFixed(1)}%'),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(value: device.share),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            'Updated ${_date(data.generatedAtUtc.toLocal())}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});

  final ProjectAnalyticsMetric metric;

  @override
  Widget build(BuildContext context) {
    final comparison = metric.comparisonValue == null
        ? null
        : '${_format(metric.comparisonValue!, metric.format)} · ${metric.comparisonLabel}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(metric.label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              _format(metric.value, metric.format),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (comparison != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  if (metric.changeIsPositive != null)
                    Icon(
                      metric.changeIsPositive! ? Icons.trending_up : Icons.trending_down,
                      size: 16,
                      color: metric.changeIsPositive! ? Colors.green : Colors.red,
                    ),
                  if (metric.changeIsPositive != null) const SizedBox(width: 4),
                  Expanded(child: Text(comparison, style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (action != null) action!,
            ],
          ),
        ),
      );
}

String _format(double value, ProjectAnalyticsMetricFormat format) {
  switch (format) {
    case ProjectAnalyticsMetricFormat.count:
      return value.toInt().toString();
    case ProjectAnalyticsMetricFormat.decimal:
      return value.toStringAsFixed(2);
    case ProjectAnalyticsMetricFormat.percentage:
      return '${(value * 100).toStringAsFixed(1)}%';
    case ProjectAnalyticsMetricFormat.duration:
      final seconds = value.round();
      final minutes = seconds ~/ 60;
      return minutes == 0 ? '${seconds}s' : '${minutes}m ${seconds % 60}s';
  }
}

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
