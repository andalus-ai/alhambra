import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/place_model.dart';
import '../models/trip_stop_model.dart';
import '../providers/destination_provider.dart';
import '../providers/location_provider.dart';
import '../widgets/booking/trip_stop_field.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import '../widgets/map/location_search_field.dart';
import '../widgets/map/map_view_widget.dart';
import 'pin_location_picker_screen.dart';
import 'ride_discovery_screen.dart';

/// 2.5 Destination Planning
/// Single/multi-stop trip building, round trip, schedule, route preview,
/// alternative routes, ETA/distance, toll/highway preferences.
class DestinationPlanningScreen extends ConsumerWidget {
  const DestinationPlanningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(destinationPlanProvider);
    final notifier = ref.read(destinationPlanProvider.notifier);
    final savedPlaces = ref.watch(savedPlacesProvider);

    final markers = <MapMarkerData>[];
    final positions = [
      const Alignment(-0.7, -0.5),
      const Alignment(0.1, 0.1),
      const Alignment(0.7, 0.6),
    ];
    for (var i = 0; i < plan.stops.length && i < positions.length; i++) {
      final stop = plan.stops[i];
      if (stop.place == null) continue;
      markers.add(MapMarkerData(
        label: stop.place!.title,
        position: positions[i],
        type: stop.type == TripStopType.pickup
            ? MapMarkerType.pickup
            : stop.type == TripStopType.destination
                ? MapMarkerType.destination
                : MapMarkerType.waypoint,
      ));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Plan your trip')),
      body: Column(
        children: [
          SizedBox(
            height: 190,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MapViewWidget(markers: markers, showRoute: markers.length > 1, compact: true),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 4)),
                  ]),
                  child: Column(
                    children: [
                      for (final stop in plan.stops)
                        TripStopField(
                          stop: stop,
                          onTap: () => _pickPlace(context, ref, stop, savedPlaces),
                          onRemove: () => notifier.removeStop(stop.id),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: notifier.addWaypoint,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add stop'),
                          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(title: 'Schedule'),
                _ScheduleToggle(plan: plan, notifier: notifier),
                const SizedBox(height: 20),
                SectionHeader(title: 'Route options'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: RouteOption.values.map((option) {
                    final selected = plan.selectedRoute == option;
                    return ChoiceChip(
                      label: Text('${option.label} · ${option.etaMinutes} min'),
                      selected: selected,
                      onSelected: (_) => notifier.selectRoute(option),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PreferenceSwitch(
                        label: 'Avoid tolls',
                        value: plan.avoidTolls,
                        onChanged: notifier.toggleAvoidTolls,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PreferenceSwitch(
                        label: 'Avoid highways',
                        value: plan.avoidHighways,
                        onChanged: notifier.toggleAvoidHighways,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _RouteSummaryCard(route: plan.selectedRoute),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: AppPrimaryButton(
                label: 'Find rides',
                icon: Icons.arrow_forward_rounded,
                onPressed: notifier.isReadyToSearch
                    ? () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const RideDiscoveryScreen()))
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pickPlace(BuildContext context, WidgetRef ref, TripStop stop, List<PlaceModel> places) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose location', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              LocationSearchField(hint: 'Search address', onChanged: (_) {}),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await Navigator.of(context).push<PlaceModel>(
                    MaterialPageRoute(builder: (_) => const PinLocationPickerScreen()),
                  );
                  if (picked != null) {
                    ref.read(destinationPlanProvider.notifier).setStopPlace(stop.id, picked);
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  }
                },
                icon: const Icon(Icons.pin_drop_rounded, size: 16),
                label: const Text('Set exact location on map'),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final p in places)
                      PlaceListTile(
                        place: p,
                        onTap: () {
                          ref.read(destinationPlanProvider.notifier).setStopPlace(stop.id, p);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScheduleToggle extends StatelessWidget {
  final DestinationPlan plan;
  final DestinationNotifier notifier;
  const _ScheduleToggle({required this.plan, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: plan.isScheduled,
            activeColor: AppColors.primary,
            title: const Text('Schedule for later', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            subtitle: Text(
              plan.isScheduled && plan.scheduledAt != null
                  ? 'Pickup at ${plan.scheduledAt!.hour.toString().padLeft(2, '0')}:${plan.scheduledAt!.minute.toString().padLeft(2, '0')}'
                  : 'Ride now by default',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            onChanged: (v) async {
              if (v) {
                final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                if (time != null) {
                  final now = DateTime.now();
                  notifier.toggleScheduled(true,
                      time: DateTime(now.year, now.month, now.day, time.hour, time.minute));
                }
              } else {
                notifier.toggleScheduled(false);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _PreferenceSwitch extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _PreferenceSwitch({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
          Switch.adaptive(value: value, activeColor: AppColors.primary, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _RouteSummaryCard extends StatelessWidget {
  final RouteOption route;
  const _RouteSummaryCard({required this.route});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.heroGradient),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.route_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${route.label} route selected',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5)),
                const SizedBox(height: 3),
                Text('${route.distanceKm} km · ~${route.etaMinutes} min',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
