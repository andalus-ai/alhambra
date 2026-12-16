import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/driver_model.dart';
import '../../localization/passenger_localizations.dart';

/// Reusable driver + vehicle summary card, shown during matching (2.9)
/// and ride monitoring (2.10). Includes quick-action buttons.
class DriverInfoCard extends StatelessWidget {
  final DriverModel driver;
  final PassengerLocalizations strings;
  final VoidCallback? onChat;
  final VoidCallback? onCall;
  final VoidCallback? onShare;

  const DriverInfoCard({
    super.key,
    required this.driver,
    required this.strings,
    this.onChat,
    this.onCall,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Hero(
                tag: 'driver-avatar-${driver.id}',
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary,
                  child: Text(driver.photoInitials,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driver.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                        const SizedBox(width: 2),
                        Text('${driver.rating}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        const SizedBox(width: 6),
                        Text('· ${strings.rideDriverTrips(driver.totalTrips)}',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(strings.rideEtaMinutes(driver.etaMinutes),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                  Text(strings.rideEtaAway, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.directions_car_filled_rounded, size: 16),
                    const SizedBox(width: 6),
                    Text('${driver.vehicleColor} ${driver.vehicleModel}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(driver.plateNumber,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _ActionButton(icon: Icons.chat_bubble_rounded, label: strings.rideDriverChat, onTap: onChat)),
              const SizedBox(width: 10),
              Expanded(child: _ActionButton(icon: Icons.call_rounded, label: strings.rideDriverCall, onTap: onCall)),
              const SizedBox(width: 10),
              Expanded(child: _ActionButton(icon: Icons.share_location_rounded, label: strings.rideDriverShare, onTap: onShare)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Icon(icon, size: 19, color: AppColors.textPrimary),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
