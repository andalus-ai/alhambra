import 'package:url_launcher/url_launcher.dart';

/// Launches the device's native phone dialer via a `tel:` URI — a real
/// action, unlike [CallScreen] which simulates an in-app masked call.
/// Real ride-hailing apps typically use in-app masked calling for
/// driver-passenger contact (keeps phone numbers private) but fall back to
/// the native dialer for things like calling Support directly.
class PhoneService {
  Future<bool> canCall(String phoneNumber) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    return canLaunchUrl(uri);
  }

  /// Returns true if the dialer was launched. Callers should show their own
  /// error messaging if this returns false — most commonly because there's
  /// no telephony capability (web, desktop, some emulators).
  Future<bool> call(String phoneNumber) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri);
  }
}
