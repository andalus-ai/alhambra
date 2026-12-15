import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../models/trip_record_model.dart';
import '../providers/history_provider.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/history/trip_record_card.dart';
import '../widgets/map/location_search_field.dart';

/// 2.18 Ride History
/// Past rides, upcoming rides, cancelled rides, favorite routes, repeat
/// booking, expense export, search and filter.
class RideHistoryScreen extends ConsumerStatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  ConsumerState<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends ConsumerState<RideHistoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = PassengerLocalizations.of(context);
    final trips = ref.watch(filteredHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(strings.historyTitle),
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text(strings.historyExportSuccess))),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [Tab(text: strings.historyAll), Tab(text: strings.historyUpcoming), Tab(text: strings.historyCancelled)],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: LocationSearchField(
              hint: strings.historySearchHint,
              onChanged: (v) => ref.read(searchQueryHistoryProvider.notifier).state = v,
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _TripList(trips: trips),
                _TripList(trips: trips.where((t) => t.status == TripRecordStatus.upcoming).toList()),
                _TripList(trips: trips.where((t) => t.status == TripRecordStatus.cancelled).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripList extends StatelessWidget {
  final List<TripRecord> trips;
  const _TripList({required this.trips});

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return const EmptyState(
        icon: Icons.receipt_long_rounded,
        title: PassengerLocalizations.of(context).historyEmptyTitle,
        subtitle: PassengerLocalizations.of(context).historyEmptySubtitle,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: trips.length,
      itemBuilder: (context, i) {
        final trip = trips[i];
        return TripRecordCard(
          trip: trip,
          onTap: () {},
          trailing: trip.status == TripRecordStatus.completed
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.replay_rounded, size: 14),
                        label: Text(PassengerLocalizations.of(context).historyRepeat, style: const TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: Icon(
                          trip.passengerRating != null ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        label: Text(
                          trip.passengerRating?.toStringAsFixed(1) ?? PassengerLocalizations.of(context).historyRate,
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                      ),
                    ),
                  ],
                )
              : null,
        );
      },
    );
  }
}
