import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/ride_options_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import '../widgets/map/map_view_widget.dart';
import '../widgets/ride/fare_breakdown_sheet.dart';
import '../widgets/ride/ride_option_card.dart';
import 'booking_flow_screen.dart';

/// 2.6 Ride Discovery + 2.7 Fare Estimation
/// Lists all ride tiers with live ETA/fare, and lets the passenger drill
/// into a full fare breakdown for the selected option.
class RideDiscoveryScreen extends ConsumerWidget {
  const RideDiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final options = ref.watch(liveRideOptionsProvider);
    final selectedId = ref.watch(selectedRideOptionIdProvider);
    final selectedOption = ref.watch(selectedRideOptionProvider);
    final fare = ref.watch(fareBreakdownProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(strings.rideChooseTitle)),
      body: Column(
        children: [
          SizedBox(
            height: 160,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MapViewWidget(
                compact: true,
                showRoute: true,
                markers: const [
                  MapMarkerData(label: strings.ridePickupLabel, position: Alignment(-0.6, -0.4), type: MapMarkerType.pickup),
                  MapMarkerData(label: strings.rideDropoffLabel, position: Alignment(0.65, 0.5), type: MapMarkerType.destination),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              children: [
                SectionHeader(
                  title: strings.rideAvailable,
                  actionLabel: strings.rideFareDetails,
                  onAction: () => showFareBreakdownSheet(context, fare),
                ),
                for (final option in options) ...[
                  RideOptionCard(
                    option: option,
                    selected: option.id == selectedId,
                    onTap: () => ref.read(selectedRideOptionIdProvider.notifier).state = option.id,
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                _EstimateSummary(fareTotal: fare.total, optionName: selectedOption.name),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: AppPrimaryButton(
                label: strings.rideBookSelected(selectedOption.name),
                icon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const BookingFlowScreen())),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateSummary extends StatelessWidget {
  final double fareTotal;
  final String optionName;
  const _EstimateSummary({required this.fareTotal, required this.optionName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              PassengerLocalizations.of(context).rideFinalFareNote(optionName),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
