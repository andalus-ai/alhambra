import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/driver_model.dart';
import '../localization/passenger_localizations.dart';
import '../providers/driver_matching_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/map/map_view_widget.dart';
import '../widgets/ride/driver_info_card.dart';
import 'call_screen.dart';
import 'chat_screen.dart';
import 'ride_monitoring_screen.dart';

/// 2.9 Driver Matching Experience
/// Searching animation -> nearby drivers -> driver assigned -> profile,
/// vehicle, plate, rating, ETA, live movement + cancel/contact/share actions.
class DriverMatchingScreen extends ConsumerWidget {
  const DriverMatchingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final match = ref.watch(rideMatchProvider);
    final notifier = ref.read(rideMatchProvider.notifier);

    ref.listen(rideMatchProvider, (previous, next) {
      if (next.status == RideStatus.driverWaiting && previous?.status != RideStatus.driverWaiting) {
        // Driver has arrived — surface a snackbar as a lightweight notification.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.rideDriverArrivedPickup)),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapViewWidget(
              markers: [
                MapMarkerData(label: strings.rideMapPickup, position: Alignment(-0.3, 0.2), type: MapMarkerType.pickup),
                if (match.driver != null)
                  MapMarkerData(
                    label: match.driver!.name.split(' ').first,
                    position: Alignment.lerp(
                      const Alignment(0.8, -0.7),
                      const Alignment(-0.3, 0.2),
                      match.status == RideStatus.driverArriving ? match.driverArrivalProgress : 0,
                    )!,
                    type: MapMarkerType.driver,
                  ),
              ],
              showRoute: match.driver != null,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const Padding(
                        padding: EdgeInsets.all(11),
                        child: Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (match.status != RideStatus.searching)
                    StatusPill(label: _rideStatusLabel(match.status, strings), color: AppColors.primary, icon: Icons.info_rounded),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: _buildBottomPanel(context, ref, match, notifier, strings),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context, WidgetRef ref, RideMatchState match, RideMatchNotifier notifier, PassengerLocalizations strings) {
    switch (match.status) {
      case RideStatus.searching:
        return _SearchingPanel(progress: match.searchProgress, onCancel: notifier.cancelSearch, strings: strings);
      case RideStatus.cancelled:
        return _CancelledPanel(onRetry: notifier.restart, onExit: () => Navigator.of(context).pop(), strings: strings);
      case RideStatus.driverAssigned:
      case RideStatus.driverArriving:
      case RideStatus.driverWaiting:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DriverInfoCard(
              driver: match.driver!,
              strings: strings,
              onChat: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ChatScreen(driverName: match.driver!.name)),
              ),
              onCall: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CallScreen(calleeName: match.driver!.name, heroTag: 'driver-avatar-${match.driver!.id}')),
              ),
              onShare: () {},
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: notifier.cancelSearch,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    child: Text(strings.rideCancelRide),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: AppPrimaryButton(
                    label: match.status == RideStatus.driverWaiting ? strings.rideStartTrip : strings.rideWaitingPickup,
                    icon: Icons.play_arrow_rounded,
                    onPressed: match.status == RideStatus.driverWaiting
                        ? () {
                            notifier.confirmPickup();
                            Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const RideMonitoringScreen()));
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _SearchingPanel extends StatelessWidget {
  final double progress;
  final VoidCallback onCancel;
  final PassengerLocalizations strings;
  const _SearchingPanel({required this.progress, required this.onCancel, required this.strings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 18)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 4,
                  backgroundColor: AppColors.surfaceMuted,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
              const Icon(Icons.directions_car_filled_rounded, color: AppColors.primary, size: 26),
            ],
          ),
          const SizedBox(height: 14),
          Text(strings.rideStatusSearching, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            strings.rideMatchingDescription,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              child: Text(strings.rideCancel),
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelledPanel extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onExit;
  final PassengerLocalizations strings;
  const _CancelledPanel({required this.onRetry, required this.onExit, required this.strings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cancel_rounded, color: AppColors.danger, size: 36),
          const SizedBox(height: 10),
          Text(strings.rideStatusCancelled, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: onExit, child: Text(strings.rideExit))),
              const SizedBox(width: 12),
              Expanded(child: AppPrimaryButton(label: strings.rideSearchAgain, onPressed: onRetry)),
            ],
          ),
        ],
      ),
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
