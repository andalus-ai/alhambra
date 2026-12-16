import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../core/routing/page_transitions.dart';
import '../models/driver_model.dart';
import '../providers/booking_provider.dart';
import '../providers/observability_provider.dart';
import '../providers/ride_options_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import 'driver_matching_screen.dart';

/// 2.8 Booking Flow
/// Request now / schedule / repeat / book for someone else / corporate /
/// shared, plus booking validation checklist before dispatch.
class BookingFlowScreen extends ConsumerWidget {
  const BookingFlowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final booking = ref.watch(bookingProvider);
    final notifier = ref.read(bookingProvider.notifier);
    final validations = ref.watch(bookingValidationProvider);
    final isValid = notifier.isValid; // recomputed each build since `booking` above is watched

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(strings.bookingConfirm)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SectionHeader(title: strings.bookingType),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: BookingMode.values.map((mode) {
              final selected = booking.mode == mode;
              return ChoiceChip(
                label: Text(_modeLabel(mode, strings)),
                selected: selected,
                onSelected: (_) {
                  if (mode == BookingMode.forSomeoneElse) {
                    _showRiderInfoSheet(context, ref);
                  } else if (mode == BookingMode.scheduled) {
                    _pickScheduleTime(context, ref);
                  } else if (mode == BookingMode.corporate) {
                    _showCorporateSheet(context, ref);
                  } else if (mode == BookingMode.rental) {
                    _showRentalSheet(context, ref);
                  } else if (mode == BookingMode.airport) {
                    _showAirportSheet(context, ref);
                  } else if (mode == BookingMode.intercity) {
                    _showIntercitySheet(context, ref);
                  } else {
                    notifier.setMode(mode);
                  }
                },
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          if (booking.mode == BookingMode.scheduled && booking.scheduledTime != null)
            _InfoBanner(
              icon: Icons.schedule_rounded,
              text:
                  'Scheduled for ${booking.scheduledTime!.hour.toString().padLeft(2, '0')}:${booking.scheduledTime!.minute.toString().padLeft(2, '0')}',
            ),
          if (booking.mode == BookingMode.forSomeoneElse && booking.riderName != null)
            _InfoBanner(icon: Icons.person_rounded, text: 'Riding for ${booking.riderName} · ${booking.riderPhone}'),
          if (booking.mode == BookingMode.corporate && booking.corporateProjectCode != null)
            _InfoBanner(icon: Icons.business_center_rounded, text: 'Billed to project ${booking.corporateProjectCode}'),
          if (booking.mode == BookingMode.rental && booking.rentalHours != null)
            _InfoBanner(icon: Icons.timelapse_rounded, text: 'Rental booked for ${booking.rentalHours} hour${booking.rentalHours == 1 ? '' : 's'}'),
          if (booking.mode == BookingMode.airport && booking.flightNumber != null)
            _InfoBanner(icon: Icons.flight_rounded, text: 'Tracking flight ${booking.flightNumber} for pickup timing'),
          if (booking.mode == BookingMode.intercity && booking.intercityDestinationCity != null)
            _InfoBanner(icon: Icons.alt_route_rounded, text: 'Intercity trip to ${booking.intercityDestinationCity}'),
          const SizedBox(height: 20),
          SectionHeader(title: strings.bookingPromoCode),
          _PromoField(
            currentCode: booking.promoCode,
            onApply: (code) {
              notifier.applyPromo(code);
              if (code.trim().isNotEmpty) ref.read(analyticsServiceProvider).logPromoApplied(code.trim());
            },
          ),
          const SizedBox(height: 20),
          SectionHeader(title: strings.bookingPaymentMethod),
          _PaymentMethodPicker(selectedId: booking.paymentMethodId, onSelect: notifier.setPaymentMethod),
          const SizedBox(height: 20),
          SectionHeader(title: strings.bookingChecks),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                for (final v in validations)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          v.passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          size: 18,
                          color: v.passed ? AppColors.success : AppColors.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(v.label, style: const TextStyle(fontSize: 13))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: AppPrimaryButton(
            label: booking.mode == BookingMode.scheduled ? strings.bookingScheduleRide : strings.bookingConfirmFindDriver,
            icon: Icons.check_rounded,
            onPressed: isValid
                ? () {
                    HapticFeedback.mediumImpact();
                    final option = ref.read(selectedRideOptionProvider);
                    ref.read(analyticsServiceProvider).logBookingConfirmed(option.name, option.estimatedFare);
                    Navigator.of(context).push(sharedAxisRoute(const DriverMatchingScreen()));
                  }
                : null,
          ),
        ),
      ),
    );
  }

  String _modeLabel(BookingMode mode, PassengerLocalizations strings) {
    switch (mode) {
      case BookingMode.now:
        return strings.bookingModeNow;
      case BookingMode.scheduled:
        return strings.bookingModeSchedule;
      case BookingMode.repeatPrevious:
        return strings.bookingModeRepeat;
      case BookingMode.forSomeoneElse:
        return strings.bookingModeSomeoneElse;
      case BookingMode.shared:
        return strings.bookingModeShared;
      case BookingMode.corporate:
        return strings.bookingModeCorporate;
      case BookingMode.rental:
        return strings.bookingModeRental;
      case BookingMode.airport:
        return strings.bookingModeAirport;
      case BookingMode.intercity:
        return strings.bookingModeIntercity;
    }
  }

  void _pickScheduleTime(BuildContext context, WidgetRef ref) async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time != null) {
      final now = DateTime.now();
      ref.read(bookingProvider.notifier).setScheduledTime(
            DateTime(now.year, now.month, now.day, time.hour, time.minute),
          );
    }
  }

  void _showRiderInfoSheet(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Who is this ride for?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 14),
            TextField(controller: nameController, decoration: const InputDecoration(hintText: 'Full name')),
            const SizedBox(height: 10),
            TextField(controller: phoneController, decoration: const InputDecoration(hintText: 'Phone number')),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Save rider',
              onPressed: () {
                ref.read(bookingProvider.notifier).setRiderInfo(
                      name: nameController.text.isEmpty ? 'Guest rider' : nameController.text,
                      phone: phoneController.text.isEmpty ? '-' : phoneController.text,
                    );
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCorporateSheet(BuildContext context, WidgetRef ref) {
    final codeController = TextEditingController();
    _showSingleFieldSheet(
      context,
      title: 'Corporate booking',
      hint: 'Project or cost center code',
      icon: Icons.business_center_rounded,
      controller: codeController,
      buttonLabel: 'Save & bill to corporate account',
      onSave: () => ref.read(bookingProvider.notifier).setCorporateDetails(codeController.text.trim()),
    );
  }

  void _showAirportSheet(BuildContext context, WidgetRef ref) {
    final flightController = TextEditingController();
    _showSingleFieldSheet(
      context,
      title: 'Airport pickup',
      hint: 'Flight number (e.g. GA402)',
      icon: Icons.flight_rounded,
      controller: flightController,
      buttonLabel: 'Save flight details',
      onSave: () => ref.read(bookingProvider.notifier).setAirportDetails(flightController.text.trim()),
    );
  }

  void _showIntercitySheet(BuildContext context, WidgetRef ref) {
    final cityController = TextEditingController();
    _showSingleFieldSheet(
      context,
      title: 'Intercity trip',
      hint: 'Destination city',
      icon: Icons.alt_route_rounded,
      controller: cityController,
      buttonLabel: 'Save destination city',
      onSave: () => ref.read(bookingProvider.notifier).setIntercityDetails(cityController.text.trim()),
    );
  }

  void _showRentalSheet(BuildContext context, WidgetRef ref) {
    int hours = 3;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rental booking', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('Keep the driver and vehicle for a set number of hours',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Duration', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text('$hours hour${hours == 1 ? '' : 's'}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
              Slider(
                value: hours.toDouble(),
                min: 1,
                max: 12,
                divisions: 11,
                activeColor: AppColors.primary,
                onChanged: (v) => setSheetState(() => hours = v.round()),
              ),
              const SizedBox(height: 12),
              AppPrimaryButton(
                label: 'Confirm rental duration',
                onPressed: () {
                  ref.read(bookingProvider.notifier).setRentalDetails(hours);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSingleFieldSheet(
    BuildContext context, {
    required String title,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required String buttonLabel,
    required VoidCallback onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 14),
            TextField(controller: controller, decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon))),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: buttonLabel,
              onPressed: () {
                onSave();
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoBanner({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _PromoField extends StatefulWidget {
  final String? currentCode;
  final ValueChanged<String> onApply;
  const _PromoField({required this.currentCode, required this.onApply});

  @override
  State<_PromoField> createState() => _PromoFieldState();
}

class _PromoFieldState extends State<_PromoField> {
  late final controller = TextEditingController(text: widget.currentCode);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'Enter promo code', prefixIcon: Icon(Icons.sell_rounded)),
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton(
          onPressed: () => widget.onApply(controller.text),
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18)),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _PaymentMethodPicker extends StatelessWidget {
  final String selectedId;
  final ValueChanged<String> onSelect;
  const _PaymentMethodPicker({required this.selectedId, required this.onSelect});

  static const _methods = [
    ('cash', 'Cash', Icons.payments_rounded),
    ('card', 'Credit / Debit card', Icons.credit_card_rounded),
    ('wallet', 'Wallet', Icons.account_balance_wallet_rounded),
    ('corporate', 'Corporate account', Icons.business_center_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          for (final m in _methods)
            RadioListTile<String>(
              value: m.$1,
              groupValue: selectedId,
              onChanged: (v) => onSelect(v!),
              activeColor: AppColors.primary,
              title: Text(m.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
              secondary: Icon(m.$3, color: AppColors.textPrimary),
            ),
        ],
      ),
    );
  }
}
