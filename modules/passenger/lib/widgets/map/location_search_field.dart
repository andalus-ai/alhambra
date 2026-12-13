import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/place_model.dart';

/// Reusable search field for finding places, used on the map screen and
/// destination planning screen. Purely presentational + a callback.
class LocationSearchField extends StatelessWidget {
  final String hint;
  final IconData leadingIcon;
  final Color leadingColor;
  final ValueChanged<String> onChanged;
  final VoidCallback? onTap;
  final bool readOnly;

  const LocationSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.leadingIcon = Icons.search_rounded,
    this.leadingColor = AppColors.textSecondary,
    this.onTap,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500),
        prefixIcon: Icon(leadingIcon, color: leadingColor, size: 20),
      ),
    );
  }
}

/// A single row for a place result / saved address, reused in search
/// results, address book, and stop pickers.
class PlaceListTile extends StatelessWidget {
  final PlaceModel place;
  final VoidCallback onTap;

  const PlaceListTile({super.key, required this.place, required this.onTap});

  IconData get _icon {
    switch (place.label) {
      case PlaceLabel.home:
        return Icons.home_rounded;
      case PlaceLabel.work:
        return Icons.work_rounded;
      case PlaceLabel.favorite:
        return Icons.star_rounded;
      case PlaceLabel.current:
        return Icons.my_location_rounded;
      case PlaceLabel.searchResult:
        return Icons.location_on_rounded;
      case PlaceLabel.recent:
        return Icons.history_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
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
                  Text(place.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                  const SizedBox(height: 2),
                  Text(
                    place.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
