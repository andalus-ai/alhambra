import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/driver_model.dart';
import '../localization/passenger_localizations.dart';
import '../providers/driver_matching_provider.dart';
import '../providers/observability_provider.dart';
import '../providers/ride_options_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/map/map_view_widget.dart';
import '../widgets/ride/ride_cancellation_sheet.dart';
import 'call_screen.dart';
import 'chat_screen.dart';
import 'ride_completion_screen.dart';
import 'safety_center_screen.dart';

/// 2.10 Ride Monitoring
/// Real-time trip updates (picked up, en route, traffic, ETA, arrival) with
/// a live map showing passenger + driver + destination + route.
class RideMonitoringScreen extends ConsumerWidget {
  const RideMonitoringScreen({super.key});

  static final _steps = [
    (RideStatus.pickedUp, Icons.person_pin_circle_rounded, 'rideMonitoringStepPickedUp'),
    (RideStatus.enRoute, Icons.alt_route_rounded, 'rideMonitoringStepEnRoute'),
    (RideStatus.arrived, Icons.flag_rounded, 'rideMonitoringStepArrived'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final match = ref.watch(rideMatchProvider);
    final driver = match.driver;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapViewWidget(
              showRoute: true,
              markers: [
                MapMarkerData(
                  label: driver?.name.split(' ').first ?? strings.rideMapDriver,
                  position: Alignment.lerp(
                    const Alignment(-0.6, -0.4),
                    const Alignment(0.7, 0.6),
                    match.tripProgress,
                  )!,
                  type: MapMarkerType.driver,
                ),
                MapMarkerData(label: strings.rideMapDestination, position: Alignment(0.7, 0.6), type: MapMarkerType.destination),
              ],
              overlayTopRight: Row(
                children: [
                  const LiveDot(),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Text(strings.rideMonitoringLive, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Padding(
                    padding: EdgeInsets.all(11),
                    child: Icon(Icons.close_rounded, size: 20),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 18)],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(_rideStatusLabel(match.status, strings),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ),
                          StatusPill(
                            label: match.status == RideStatus.arrived
                                ? strings.rideMonitoringComplete
                                : match.status == RideStatus.cancelled
                                    ? strings.cancellationStatus
                                    : strings.rideMonitoringInProgress,
                            color: match.status == RideStatus.arrived
                                ? AppColors.success
                                : match.status == RideStatus.cancelled
                                    ? AppColors.textSecondary
                                    : AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _TripProgressBar(status: match.status, progress: match.tripProgress),
                      const SizedBox(height: 16),
                      if (driver != null) _DriverStrip(driver: driver),
                      const SizedBox(height: 14),
                      if (match.status != RideStatus.arrived && match.status != RideStatus.cancelled)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => showDuringRideActionsSheet(
                                  context,
                                  onSelect: (action) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text(strings.rideMonitoringActionSelected(action.label))));
                                  },
                                ),
                                icon: const Icon(Icons.tune_rounded, size: 16),
                                label: Text(strings.rideMonitoringTripActions),
                              ),
                            ),
                          ],
                        ),
                      if (match.status != RideStatus.arrived && match.status != RideStatus.cancelled) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () async {
                              final reason = await showRideCancellationSheet(context);
                              if (reason == null || !context.mounted) return;
                              ref.read(rideMatchProvider.notifier).cancelRide(reason);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(strings.cancellationSubmitted)),
                              );
                            },
                            icon: const Icon(Icons.close_rounded, size: 16),
                            label: Text(strings.cancellationCancelRide),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            const Icon(Icons.traffic_rounded, size: 18, color: AppColors.warning),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                match.status == RideStatus.arrived
                                    ? strings.rideMonitoringArrivedMessage
                                    : match.status == RideStatus.cancelled
                                        ? strings.cancellationStatusBody
                                        : strings.rideMonitoringTrafficMessage,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (match.status == RideStatus.arrived) ...[
                        const SizedBox(height: 14),
                        AppPrimaryButton(
                          label: strings.rideMonitoringViewSummary,
                          icon: Icons.receipt_long_rounded,
                          onPressed: () {
                            final option = ref.read(selectedRideOptionProvider);
                            final fare = ref.read(fareBreakdownProvider);
                            ref.read(analyticsServiceProvider).logRideCompleted(option.name, fare.total, 8.4);
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const RideCompletionScreen()),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripProgressBar extends StatelessWidget {
  final RideStatus status;
  final double progress;
  const _TripProgressBar({required this.status, required this.progress});

  @override
  Widget build(BuildContext context) {
    final activeIndex = status == RideStatus.pickedUp
        ? 0
        : status == RideStatus.enRoute
            ? 1
            : status == RideStatus.arrived
                ? 2
                : -1;

    return Row(
      children: [
        for (var i = 0; i < RideMonitoringScreen._steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: i <= activeIndex ? AppColors.primary : AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    RideMonitoringScreen._steps[i].$2,
                    size: 16,
                    color: i <= activeIndex ? Colors.white : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  switch (RideMonitoringScreen._steps[i].$3) {
                    'rideMonitoringStepPickedUp' => PassengerLocalizations.of(context).rideMonitoringStepPickedUp,
                    'rideMonitoringStepEnRoute' => PassengerLocalizations.of(context).rideMonitoringStepEnRoute,
                    _ => PassengerLocalizations.of(context).rideMonitoringStepArrived,
                  },
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: i <= activeIndex ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (i != RideMonitoringScreen._steps.length - 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Container(
                width: 24,
                height: 2,
                color: i < activeIndex ? AppColors.primary : AppColors.surfaceMuted,
              ),
            ),
        ],
      ],
    );
  }
}

class _DriverStrip extends StatelessWidget {
  final DriverModel driver;
  const _DriverStrip({required this.driver});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Hero(
          tag: 'driver-avatar-${driver.id}',
          child: CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary,
            child: Text(driver.photoInitials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(driver.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              Text('${driver.vehicleColor} ${driver.vehicleModel} · ${driver.plateNumber}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ChatScreen(driverName: driver.name)),
          ),
          style: IconButton.styleFrom(backgroundColor: AppColors.surfaceMuted),
          icon: const Icon(Icons.chat_bubble_rounded, size: 18),
        ),
        const SizedBox(width: 6),
        IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => CallScreen(calleeName: driver.name, heroTag: 'driver-avatar-${driver.id}')),
          ),
          style: IconButton.styleFrom(backgroundColor: AppColors.surfaceMuted),
          icon: const Icon(Icons.call_rounded, size: 18),
        ),
      ],
    );
  }
}

String _rideStatusLabel(RideStatus status, PassengerLocalizations strings) => switch (status) {
  RideStatus.searching => strings.rideStatusSearching,
  RideStatus.driverAssigned => strings.rideStatusDriverAssigned,
  RideStatus.driverArriving => strings.rideStatusDriverArriving,
  RideStatus.driverWaiting => strings.rideStatusDriverWaiting,
  RideStatus.pickedUp => strings.rideStatusPickedUp,
  RideStatus.enRoute => strings.rideStatusEnRoute,
  RideStatus.arrived => strings.rideStatusArrived,
  RideStatus.cancelled => strings.rideStatusCancelled,
};
