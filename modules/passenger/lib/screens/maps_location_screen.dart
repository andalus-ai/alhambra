import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../providers/location_provider.dart';
import '../localization/passenger_localizations.dart';
import '../widgets/common/connectivity_banner.dart';
import '../widgets/map/map_view_widget.dart';
import '../widgets/map/location_search_field.dart';
import '../widgets/common/status_pill.dart';
import 'account_menu_screen.dart';
import 'destination_planning_screen.dart';

/// 2.4 Maps & Location
/// Detect current location, manual pin placement, search, nearby landmarks,
/// live GPS tracking, compass — presented as a full-bleed map with a
/// draggable search sheet on top (a very common "trendy" ride-hailing UX).
class MapsLocationScreen extends ConsumerWidget {
  const MapsLocationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = PassengerLocalizations.of(context)!;
    final current = ref.watch(currentLocationProvider);
    final isLive = ref.watch(isLiveTrackingProvider);
    final results = ref.watch(filteredPlacesProvider);
    final detectionStatus = ref.watch(locationDetectionStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapViewWidget(
              markers: [
                MapMarkerData(label: 'You', position: const Alignment(0, -0.1), type: MapMarkerType.current),
              ],
              overlayTopRight: isLive
                  ? StatusPill(label: l10n.mapsLiveGps, color: AppColors.success, icon: Icons.gps_fixed_rounded)
                  : StatusPill(label: l10n.mapsPaused, color: AppColors.textSecondary, icon: Icons.gps_off_rounded),
              isRecentering: detectionStatus.isLoading,
              onRecenter: () async {
                ref.read(isLiveTrackingProvider.notifier).state = true;
                await detectRealLocation(ref);
                final status = ref.read(locationDetectionStatusProvider);
                if (status.errorMessage != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${status.errorMessage} Using default location.')),
                  );
                }
              },
            ),
          ),
          const Align(alignment: Alignment.topCenter, child: SafeArea(bottom: false, child: ConnectivityBanner())),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _RoundIconButton(icon: Icons.menu_rounded, onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountMenuScreen()),
                  )),
                  const Spacer(),
                  _RoundIconButton(
                    icon: Icons.explore_rounded,
                    onTap: () {},
                    tooltip: 'Compass orientation',
                  ),
                ],
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.34,
            minChildSize: 0.34,
            maxChildSize: 0.85,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20)],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration:
                            BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.my_location_rounded, color: AppColors.primary, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            current.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                        ),
                        Switch.adaptive(
                          value: isLive,
                          activeColor: AppColors.primary,
                          onChanged: (v) => ref.read(isLiveTrackingProvider.notifier).state = v,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    LocationSearchField(
                      hint: l10n.mapsSearchHint,
                      onChanged: (v) => ref.read(locationSearchQueryProvider.notifier).state = v,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const DestinationPlanningScreen()),
                      ),
                      readOnly: true,
                    ),
                    const SizedBox(height: 18),
                    Text(l10n.mapsNearbySaved,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    for (final place in results)
                      PlaceListTile(
                        place: place,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DestinationPlanningScreen()),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  const _RoundIconButton({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Icon(icon, size: 20, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}
