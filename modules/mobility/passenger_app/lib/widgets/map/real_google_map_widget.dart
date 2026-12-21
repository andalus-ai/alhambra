import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';
import 'map_view_widget.dart' show MapMarkerData, MapMarkerType;

/// Production map surface backed by the real Google Maps SDK. Mirrors
/// [MapViewWidget]'s constructor shape (same `markers`/`showRoute` inputs)
/// so a screen can switch between the stylized demo map and this one by
/// changing a single widget, not its surrounding layout code.
///
/// ## Setup required before this renders anything
/// 1. Get a Google Maps API key (Google Cloud Console → Maps SDK for
///    Android / iOS).
/// 2. Android: add to `android/app/src/main/AndroidManifest.xml` inside
///    `<application>`:
///    ```xml
///    <meta-data android:name="com.google.android.geo.API_KEY" android:value="YOUR_KEY"/>
///    ```
///    and in the same file, inside `<manifest>`, ensure these permissions exist:
///    ```xml
///    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
///    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
///    ```
/// 3. iOS: add to `ios/Runner/AppDelegate.swift`:
///    ```swift
///    GMSServices.provideAPIKey("YOUR_KEY")
///    ```
///    and to `ios/Runner/Info.plist`:
///    ```xml
///    <key>NSLocationWhenInUseUsageDescription</key>
///    <string>This app needs your location to show nearby rides.</string>
///    ```
/// 4. Swap `MapViewWidget(...)` for `RealGoogleMapWidget(...)` at any call
///    site once the above is done.
class RealGoogleMapWidget extends StatefulWidget {
  final List<MapMarkerData> markers;
  final bool showRoute;
  final LatLng initialCenter;
  final double initialZoom;
  final ValueChanged<LatLng>? onTapLocation;

  const RealGoogleMapWidget({
    super.key,
    this.markers = const [],
    this.showRoute = false,
    this.initialCenter = const LatLng(-6.9147, 107.6098), // Bandung, matches the demo data
    this.initialZoom = 14,
    this.onTapLocation,
  });

  @override
  State<RealGoogleMapWidget> createState() => _RealGoogleMapWidgetState();
}

class _RealGoogleMapWidgetState extends State<RealGoogleMapWidget> {
  GoogleMapController? _controller;

  Set<Marker> get _markers {
    return widget.markers.asMap().entries.map((entry) {
      final i = entry.key;
      final m = entry.value;
      // MapMarkerData uses relative Alignment(-1..1) for the stylized map;
      // real usage should carry actual lat/lng. This adapter nudges around
      // the initial center as a reasonable default when only relative
      // positions are available (e.g. during incremental migration).
      final lat = widget.initialCenter.latitude + (m.position.y * -0.01);
      final lng = widget.initialCenter.longitude + (m.position.x * 0.01);
      return Marker(
        markerId: MarkerId('marker_$i'),
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(title: m.label),
        icon: BitmapDescriptor.defaultMarkerWithHue(_hueFor(m.type)),
      );
    }).toSet();
  }

  double _hueFor(MapMarkerType type) {
    switch (type) {
      case MapMarkerType.current:
        return BitmapDescriptor.hueViolet;
      case MapMarkerType.pickup:
        return BitmapDescriptor.hueGreen;
      case MapMarkerType.destination:
        return BitmapDescriptor.hueRed;
      case MapMarkerType.driver:
        return BitmapDescriptor.hueOrange;
      case MapMarkerType.waypoint:
        return BitmapDescriptor.hueYellow;
    }
  }

  Set<Polyline> get _polylines {
    if (!widget.showRoute || _markers.length < 2) return {};
    final points = _markers.map((m) => m.position).toList();
    return {
      Polyline(polylineId: const PolylineId('route'), points: points, width: 4, color: const Color(0xFF6C5CE7)),
    };
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: widget.initialCenter, zoom: widget.initialZoom),
      onMapCreated: (controller) => _controller = controller,
      markers: _markers,
      polylines: _polylines,
      myLocationEnabled: true,
      myLocationButtonEnabled: false, // use MapViewWidget's/your own recenter button for a consistent UI
      zoomControlsEnabled: false,
      onTap: widget.onTapLocation == null ? null : (latLng) => widget.onTapLocation!(latLng),
    );
  }

  /// Animates the camera to a given point — call this from a "recenter"
  /// button the same way [MapViewWidget]'s `onRecenter` is wired elsewhere.
  Future<void> animateTo(LatLng target, {double zoom = 15}) async {
    await _controller?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(target: target, zoom: zoom)));
  }
}
