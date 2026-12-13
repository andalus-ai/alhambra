import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

/// Real Firebase Analytics — genuine `logEvent`/`logScreenView` calls, not
/// simulated. No-ops safely if Firebase hasn't been configured (see the
/// setup notes in `push_notification_service.dart`, which apply here too),
/// so screens can call this unconditionally without checking first.
class AnalyticsService {
  FirebaseAnalytics? get _analytics => Firebase.apps.isEmpty ? null : FirebaseAnalytics.instance;

  Future<void> logEvent(String name, {Map<String, Object?>? parameters}) async {
    await _analytics?.logEvent(name: name, parameters: parameters);
  }

  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    await _analytics?.logScreenView(screenName: screenName, screenClass: screenClass);
  }

  Future<void> setUserId(String? id) async => _analytics?.setUserId(id: id);

  // Convenience wrappers for the funnel events that matter most in a
  // ride-hailing app — call these from the relevant screens/providers.
  Future<void> logSignUp(String method) => logEvent('sign_up', parameters: {'method': method});
  Future<void> logLogin(String method) => logEvent('login', parameters: {'method': method});
  Future<void> logBookingConfirmed(String rideOption, double fare) =>
      logEvent('booking_confirmed', parameters: {'ride_option': rideOption, 'fare': fare});
  Future<void> logRideCompleted(String rideOption, double fare, double distanceKm) => logEvent(
        'ride_completed',
        parameters: {'ride_option': rideOption, 'fare': fare, 'distance_km': distanceKm},
      );
  Future<void> logRatingSubmitted(double stars) => logEvent('rating_submitted', parameters: {'stars': stars});
  Future<void> logWalletTopUp(double amount, String method) =>
      logEvent('wallet_top_up', parameters: {'amount': amount, 'method': method});
  Future<void> logPromoApplied(String code) => logEvent('promo_applied', parameters: {'code': code});
}
