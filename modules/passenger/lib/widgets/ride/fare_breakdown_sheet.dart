import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/ride_option_model.dart';

final _currencyFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Line-by-line fare breakdown, reusable both inline (ride discovery screen)
/// and inside a modal bottom sheet (2.7 Fare Estimation).
class FareBreakdownView extends StatelessWidget {
  final FareBreakdown fare;
  final bool showTitle;

  const FareBreakdownView({super.key, required this.fare, this.showTitle = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          const Text('Fare breakdown', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 14),
        ],
        _row('Base fare', fare.baseFare),
        _row('Distance charge', fare.distanceCharge),
        _row('Time charge', fare.timeCharge),
        if (fare.tollEstimate > 0) _row('Toll estimate', fare.tollEstimate),
        if (fare.waitingFee > 0) _row('Waiting fee', fare.waitingFee),
        if (fare.surgeMultiplier > 1.0)
          _row('Surge (${fare.surgeMultiplier.toStringAsFixed(2)}x)', null, valueText: 'applied'),
        if (fare.discount > 0) _row('Discount', -fare.discount, color: AppColors.success),
        _row('Tax', fare.tax),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total estimated fare', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(_currencyFmt.format(fare.total),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.primary)),
          ],
        ),
      ],
    );
  }

  Widget _row(String label, double? value, {Color? color, String? valueText}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
          Text(
            valueText ?? _currencyFmt.format(value ?? 0),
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
