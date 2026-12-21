import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:passenger_app/main.dart';
import 'package:passenger_app/models/auth_model.dart';
import 'package:passenger_app/providers/auth_provider.dart';
import 'package:passenger_app/repositories/auth_repository.dart';
import 'package:passenger_app/screens/login_screen.dart';
import 'package:passenger_app/screens/maps_location_screen.dart';

/// A repository double that reports an already-active session, so tests can
/// exercise the "signed in" path without racing the real async session
/// restore in [AuthNotifier] (overriding `authRepositoryProvider` — rather
/// than hand-constructing an `AuthNotifier` — lets the notifier's normal
/// startup flow run to completion deterministically).
class _SignedInAuthRepository extends InMemoryAuthRepository {
  @override
  Future<bool> hasActiveSession() async => true;
}

void main() {
  setUp(() {
    // AuthNotifier/SettingsNotifier/etc. read shared_preferences on startup;
    // without mock values, plugin calls throw in the test environment.
    // `has_seen_onboarding: true` skips the first-run onboarding redirect
    // (see app_router.dart) so these tests land on Login/Maps as expected.
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
  });

  testWidgets('shows Login screen when signed out', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PassengerApp()));
    // Session restore starts as loading; let it resolve.
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('shows Maps screen once authenticated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWith((ref) => _SignedInAuthRepository()),
        ],
        child: const PassengerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MapsLocationScreen), findsOneWidget);
  });

  testWidgets('login continue button is disabled until identifier entered', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PassengerApp()));
    await tester.pumpAndSettle();

    final continueButtonFinder = find.widgetWithText(ElevatedButton, 'Continue');
    expect(continueButtonFinder, findsOneWidget);
    ElevatedButton button = tester.widget(continueButtonFinder);
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'jasmine@example.com');
    await tester.pump();

    button = tester.widget(continueButtonFinder);
    expect(button.onPressed, isNotNull);
  });
}
