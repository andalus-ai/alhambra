import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// A stylized, dependency-free "map" surface used across the app so the
/// project runs without requiring Google/Apple Maps API keys. Swap the body
/// of `build` for a real `GoogleMap`/`Mapbox` widget when API keys are wired
/// up — every screen consumes this same widget, so it stays a single
/// integration point.
class MapViewWidget extends StatelessWidget {
  final List<MapMarkerData> markers;
  final bool showRoute;
  final bool compact;
  final Widget? overlayTopRight;
  final VoidCallback? onRecenter;
  final bool isRecentering;

  const MapViewWidget({
    super.key,
    this.markers = const [],
    this.showRoute = false,
    this.compact = false,
    this.overlayTopRight,
    this.onRecenter,
    this.isRecentering = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 20 : 0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Base "map" texture
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE9EAF5), Color(0xFFDCE0F2)],
              ),
            ),
          ),
          CustomPaint(painter: _MapGridPainter(), size: Size.infinite),
          if (showRoute) CustomPaint(painter: _RoutePainter(markers: markers), size: Size.infinite),
          for (final marker in markers) _PositionedMarker(marker: marker),
          if (onRecenter != null)
            Positioned(
              right: 14,
              bottom: 14,
              child: _RecenterButton(onTap: onRecenter!, isLoading: isRecentering),
            ),
          if (overlayTopRight != null)
            Positioned(top: 14, right: 14, child: overlayTopRight!),
        ],
      ),
    );
  }
}

class MapMarkerData {
  final String label;
  final Alignment position; // -1..1 within the map bounds
  final MapMarkerType type;

  const MapMarkerData({required this.label, required this.position, required this.type});
}

enum MapMarkerType { current, pickup, destination, driver, waypoint }

class _PositionedMarker extends StatelessWidget {
  final MapMarkerData marker;
  const _PositionedMarker({required this.marker});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    switch (marker.type) {
      case MapMarkerType.current:
        color = AppColors.primary;
        icon = Icons.my_location_rounded;
        break;
      case MapMarkerType.pickup:
        color = AppColors.pickupMarker;
        icon = Icons.circle;
        break;
      case MapMarkerType.destination:
        color = AppColors.dropoffMarker;
        icon = Icons.location_on_rounded;
        break;
      case MapMarkerType.driver:
        color = AppColors.driverMarker;
        icon = Icons.directions_car_filled_rounded;
        break;
      case MapMarkerType.waypoint:
        color = AppColors.warning;
        icon = Icons.circle;
        break;
    }

    return Align(
      alignment: marker.position,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8, spreadRadius: 1)],
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(icon, size: 14, color: Colors.white),
          ),
          const SizedBox(height: 3),
          if (marker.label.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3)],
              ),
              child: Text(marker.label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

class _RecenterButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;
  const _RecenterButton({required this.onTap, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary),
                )
              : const Icon(Icons.my_location_rounded, size: 20, color: AppColors.primary),
        ),
      ),
    );
  }
}


/// Faint grid to sell the "map" illusion without any tiles/imagery.
class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Draws a simple dashed route line connecting markers in order.
class _RoutePainter extends CustomPainter {
  final List<MapMarkerData> markers;
  const _RoutePainter({required this.markers});

  @override
  void paint(Canvas canvas, Size size) {
    if (markers.length < 2) return;
    final paint = Paint()
      ..color = AppColors.routeLine
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    Offset toOffset(Alignment a) => Offset(
          (a.x + 1) / 2 * size.width,
          (a.y + 1) / 2 * size.height,
        );

    final path = Path();
    final points = markers.map((m) => toOffset(m.position)).toList();
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final mid = Offset((prev.dx + curr.dx) / 2, (prev.dy + curr.dy) / 2 - 24);
      path.quadraticBezierTo(mid.dx, mid.dy, curr.dx, curr.dy);
    }

    final dashed = _dashPath(path, dashLength: 8, gapLength: 6);
    canvas.drawPath(dashed, paint);
  }

  Path _dashPath(Path source, {required double dashLength, required double gapLength}) {
    final dest = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0;
      bool draw = true;
      while (distance < metric.length) {
        final len = draw ? dashLength : gapLength;
        final next = (distance + len).clamp(0, metric.length);
        if (draw) dest.addPath(metric.extractPath(distance, next.toDouble()), Offset.zero);
        distance = next.toDouble();
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) => oldDelegate.markers != markers;
}
