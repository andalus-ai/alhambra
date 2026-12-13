import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/services/analytics_service.dart';
import 'package:passenger_app/services/crash_service.dart';

void main() {
  // None of these tests call `Firebase.initializeApp()`, mirroring exactly
  // what happens when a developer runs this project without having set up
  // a Firebase project yet. Every method here must complete without
  // throwing — that's the whole point of the `Firebase.apps.isEmpty` guard
  // in each service.
  group('AnalyticsService without Firebase configured', () {
    final analytics = AnalyticsService();

    test('logEvent completes without throwing', () async {
      await expectLater(analytics.logEvent('test_event', parameters: {'a': 1}), completes);
    });

    test('funnel convenience methods complete without throwing', () async {
      await expectLater(analytics.logSignUp('email'), completes);
      await expectLater(analytics.logLogin('otp'), completes);
      await expectLater(analytics.logBookingConfirmed('Economy', 32000), completes);
      await expectLater(analytics.logRideCompleted('Economy', 32000, 8.4), completes);
      await expectLater(analytics.logRatingSubmitted(5), completes);
      await expectLater(analytics.logWalletTopUp(100000, 'stripe_card'), completes);
      await expectLater(analytics.logPromoApplied('RIDE20'), completes);
    });
  });

  group('CrashService without Firebase configured', () {
    final crash = CrashService();

    test('recordError falls back to debugPrint without throwing', () async {
      await expectLater(crash.recordError(Exception('test error'), StackTrace.current), completes);
    });

    test('log/setUserId/setCustomKey complete without throwing', () async {
      await expectLater(crash.log('test log message'), completes);
      await expectLater(crash.setUserId('user_123'), completes);
      await expectLater(crash.setCustomKey('screen', 'wallet'), completes);
    });
  });
}
