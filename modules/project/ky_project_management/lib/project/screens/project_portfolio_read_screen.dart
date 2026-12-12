import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project_portfolio_record.dart';
import '../states/project_portfolio_read_providers.dart';
import '../services/project_portfolio_read_session.dart';

/// Host-composed portfolio view backed only by the asynchronous read contract.
///
/// This screen intentionally has no dependency on the legacy demo repository,
/// Kaysir, local persistence, or the legacy synchronous portfolio providers.
/// The host must override the read port and trusted scope providers.
class ProjectPortfolioReadScreen extends ConsumerStatefulWidget {
  const ProjectPortfolioReadScreen({super.key});

  @override
  ConsumerState<ProjectPortfolioReadScreen> createState() =>
      _ProjectPortfolioReadScreenState();
}

class _ProjectPortfolioReadScreenState
    extends ConsumerState<ProjectPortfolioReadScreen> {
  final _searchController = TextEditingController();
  ProjectHealth? _healthFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(projectPortfolioRecordsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          IconButton(
            tooltip: 'Refresh portfolio',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: portfolio.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading project portfolio',
          ),
        ),
        error: (error, stackTrace) => _PortfolioReadError(
          message: 'Unable to load projects. Check your connection and retry.',
          onRetry: _refresh,
        ),
        data: (records) {
          final query = _searchController.text.trim().toLowerCase();
          final visible = records.where((record) {
            final matchesQuery = query.isEmpty ||
                record.name.toLowerCase().contains(query) ||
                record.client.toLowerCase().contains(query) ||
                record.owner.toLowerCase().contains(query);
            final matchesHealth =
                _healthFilter == null || record.health == _healthFilter;
            return matchesQuery && matchesHealth;
          }).toList(growable: false);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Search projects',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ProjectHealth?>(
                  initialValue: _healthFilter,
                  decoration: const InputDecoration(labelText: 'Delivery health'),
                  items: [
                    const DropdownMenuItem<ProjectHealth?>(
                      value: null,
                      child: Text('All health states'),
                    ),
                    ...ProjectHealth.values.map(
                      (health) => DropdownMenuItem<ProjectHealth?>(
                        value: health,
                        child: Text(_healthLabel(health)),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _healthFilter = value),
                ),
                const SizedBox(height: 12),
                Text(
                  'Showing ${visible.length} of ${records.length} projects',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (records.isEmpty)
                  const _PortfolioEmptyState(
                    title: 'No projects yet',
                    message: 'Projects will appear here when the host makes them available.',
                  )
                else if (visible.isEmpty)
                  const _PortfolioEmptyState(
                    title: 'No matching projects',
                    message: 'Try changing the search or delivery-health filter.',
                  )
                else
                  ...visible.map(
                    (record) => _ProjectPortfolioCard(record: record),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(projectPortfolioReadSessionProvider);
    ref.invalidate(projectPortfolioRecordsProvider);
    await ref.read(projectPortfolioRecordsProvider.future);
  }
}

class _ProjectPortfolioCard extends StatelessWidget {
  const _ProjectPortfolioCard({required this.record});

  final ProjectPortfolioRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = record.progress.clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    record.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(_healthLabel(record.health))),
              ],
            ),
            if (record.client.isNotEmpty)
              Text(record.client, style: theme.textTheme.bodyMedium),
            if (record.owner.isNotEmpty)
              Text('Owner: ${record.owner}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 4),
            Text('${(progress * 100).round()}% complete'),
            if (record.milestones.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${record.openMilestoneCount} open milestones'),
            ],
            if (record.risks.isNotEmpty)
              Text('${record.riskCount} active risks'),
          ],
        ),
      ),
    );
  }
}

class _PortfolioReadError extends StatelessWidget {
  const _PortfolioReadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}

class _PortfolioEmptyState extends StatelessWidget {
  const _PortfolioEmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        child: Column(
          children: [
            const Icon(Icons.folder_open_outlined, size: 40),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      );
}

String _healthLabel(ProjectHealth health) => switch (health) {
      ProjectHealth.onTrack => 'On track',
      ProjectHealth.atRisk => 'At risk',
      ProjectHealth.blocked => 'Blocked',
    };
