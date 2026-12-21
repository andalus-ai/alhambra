import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/address_entry_model.dart';
import '../../models/place_model.dart';

/// Card for a single saved address with its custom label, building/gate
/// details, and quick edit/delete actions (2.3 Address Book).
class AddressEntryCard extends StatelessWidget {
  final AddressEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const AddressEntryCard({super.key, required this.entry, required this.onEdit, required this.onDelete});

  IconData get _icon {
    switch (entry.place.label) {
      case PlaceLabel.home:
        return Icons.home_rounded;
      case PlaceLabel.work:
        return Icons.work_rounded;
      case PlaceLabel.favorite:
        return Icons.star_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
                child: Icon(_icon, size: 19, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.customLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(entry.place.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.textSecondary)),
              IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger)),
            ],
          ),
          if (entry.buildingDetails != null || entry.gateInstructions != null || entry.deliveryNotes != null) ...[
            const Divider(height: 20),
            if (entry.buildingDetails != null) _detailRow(Icons.apartment_rounded, entry.buildingDetails!),
            if (entry.gateInstructions != null) _detailRow(Icons.door_front_door_rounded, entry.gateInstructions!),
            if (entry.deliveryNotes != null) _detailRow(Icons.local_shipping_rounded, entry.deliveryNotes!),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
        ],
      ),
    );
  }
}
