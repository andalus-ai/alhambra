import 'package:flutter/material.dart';
import '../../localization/passenger_localizations.dart';
import '../../models/ride_cancellation_model.dart';

/// Collects a structured reason before confirming passenger cancellation.
Future<RideCancellationReason?> showRideCancellationSheet(BuildContext context) {
  return showModalBottomSheet<RideCancellationReason>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _RideCancellationSheet(),
  );
}

class _RideCancellationSheet extends StatefulWidget {
  const _RideCancellationSheet();

  @override
  State<_RideCancellationSheet> createState() => _RideCancellationSheetState();
}

class _RideCancellationSheetState extends State<_RideCancellationSheet> {
  RideCancellationReason? _selected;

  @override
  Widget build(BuildContext context) {
    final strings = PassengerLocalizations.of(context);
    final reasons = <(RideCancellationReason, String)>[
      (RideCancellationReason.changedPlans, strings.cancellationReasonChangedPlans),
      (RideCancellationReason.driverTakingTooLong, strings.cancellationReasonDriverDelayed),
      (RideCancellationReason.pickupLocationIncorrect, strings.cancellationReasonPickupIncorrect),
      (RideCancellationReason.fareTooHigh, strings.cancellationReasonFareHigh),
      (RideCancellationReason.bookedByMistake, strings.cancellationReasonBookedByMistake),
      (RideCancellationReason.other, strings.cancellationReasonOther),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          const SizedBox(height: 20),
          Text(strings.cancellationTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(strings.cancellationDescription),
          const SizedBox(height: 12),
          for (final item in reasons)
            RadioListTile<RideCancellationReason>(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: item.$1,
              groupValue: _selected,
              title: Text(item.$2),
              onChanged: (value) => setState(() => _selected = value),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _selected == null ? null : () => Navigator.of(context).pop(_selected),
              child: Text(strings.cancellationConfirm),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.commonKeepRide),
            ),
          ),
        ],
      ),
    );
  }
}
