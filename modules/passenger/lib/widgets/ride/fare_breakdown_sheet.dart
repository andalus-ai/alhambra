import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../localization/passenger_localizations.dart';
import '../../models/ride_option_model.dart';

/// Line-by-line fare breakdown, reusable both inline (ride discovery screen)
/// and inside a modal bottom sheet (2.7 Fare Estimation).
class FareBreakdownView extends StatelessWidget {
  final FareBreakdown fare;
  final bool showTitle;

  const FareBreakdownView({super.key, required this.fare, this.showTitle = true});

  @override
  Widget build(BuildContext context) {
    final strings = PassengerLocalizations.of(context);
    final currencyFormat = NumberFormat.currency(
      locale: Localizations.localeOf(context).toString(),
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(strings.fareBreakdownTitle, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 14),
        ],
        _row(strings.fareBase, fare.baseFare, currencyFormat: currencyFormat),
        _row(strings.fareDistance, fare.distanceCharge, currencyFormat: currencyFormat),
        _row(strings.fareTime, fare.timeCharge, currencyFormat: currencyFormat),
        if (fare.tollEstimate > 0) _row(strings.fareToll, fare.tollEstimate, currencyFormat: currencyFormat),
        if (fare.waitingFee > 0) _row(strings.fareWaiting, fare.waitingFee, currencyFormat: currencyFormat),
        if (fare.surgeMultiplier > 1.0)
          _row(strings.fareSurgeLabel(fare.surgeMultiplier.toStringAsFixed(2)), null, valueText: strings.fareSurgeApplied, currencyFormat: currencyFormat),
        if (fare.discount > 0) _row(strings.fareDiscount, -fare.discount, color: AppColors.success, currencyFormat: currencyFormat),
        _row(strings.fareTax, fare.tax, currencyFormat: currencyFormat),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(strings.fareTotalEstimated, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(currencyFormat.format(fare.total),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.primary)),
          ],
        ),
      ],
    );
  }

  Widget _row(String label, double? value, {required NumberFormat currencyFormat, Color? color, String? valueText}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
          Text(
            valueText ?? currencyFormat.format(value ?? 0),
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color ?? AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Convenience helper to present the fare breakdown as a modal bottom sheet.
Future<void> showFareBreakdownSheet(BuildContext context, FareBreakdown fare) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(4)),
          ),
          FareBreakdownView(fare: fare),
        ],
      ),
    ),
  );
}
