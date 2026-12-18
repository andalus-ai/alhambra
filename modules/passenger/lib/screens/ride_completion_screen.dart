import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/history_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/map/map_view_widget.dart';
import 'rating_screen.dart';

final _currencyFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// 2.14 Ride Completion
/// Trip summary, route replay, distance/duration, fare breakdown, payment
/// confirmation, digital receipt / invoice download.
///
/// Normally reached at the end of an active ride (shows the most recent
/// trip, no back button, leads into rating). [tripId] lets it double as a
/// **receipt viewer** for a past trip — e.g. opened via a
/// `passengerapp://trip/:id` deep link (see `lib/core/routing/app_router.dart`)
/// from a notification or shared link — in which case it shows a normal
/// back button and skips the "rate your trip" prompt.
class RideCompletionScreen extends ConsumerWidget {
  final String? tripId;
  const RideCompletionScreen({super.key, this.tripId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final history = ref.watch(rideHistoryProvider);
    final isViewingPastReceipt = tripId != null;
    final trip = isViewingPastReceipt
        ? history.firstWhere((t) => t.id == tripId, orElse: () => history.first)
        : history.first;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isViewingPastReceipt ? strings.completionReceiptTitle : strings.completionTitle),
        automaticallyImplyLeading: isViewingPastReceipt,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 34),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(isViewingPastReceipt ? strings.completionPastTitle : strings.completionArrivedTitle,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(strings.completionThanks(trip.rideOptionName),
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 150,
              child: MapViewWidget(
                showRoute: true,
                markers: [
                  MapMarkerData(label: strings.completionPickup, position: Alignment(-0.6, -0.5), type: MapMarkerType.pickup),
                  MapMarkerData(label: strings.completionDropoff, position: Alignment(0.6, 0.55), type: MapMarkerType.destination),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                _statRow(Icons.route_rounded, strings.completionDistance, strings.completionDistanceValue(trip.distanceKm.toStringAsFixed(1))),
                const Divider(height: 22),
                _statRow(Icons.timer_rounded, strings.completionDuration, strings.completionDurationValue(trip.durationMinutes)),
                const Divider(height: 22),
                _statRow(Icons.payments_rounded, strings.completionPaidWith, trip.paymentMethodLabel),
                const Divider(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(strings.completionTotalFare, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text(_currencyFmt.format(trip.fareTotal),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(strings.completionReceiptDownloaded)));
                  },
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(strings.completionReceipt),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.receipt_long_rounded, size: 16),
                  label: Text(strings.completionInvoice),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!isViewingPastReceipt)
            AppPrimaryButton(
              label: strings.completionRateTrip,
              icon: Icons.star_rounded,
              onPressed: () => Navigator.of(context)
                  .pushReplacement(MaterialPageRoute(builder: (_) => const RatingScreen())),
            ),
        ],
      ),
    );
  }

  Widget _statRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    );
  }
}
