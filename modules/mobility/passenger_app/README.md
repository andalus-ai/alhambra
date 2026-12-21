# Passenger App — Full Spec: Modules 2.1 → 2.22

> **Extraction status:** This directory remains the runnable Passenger presentation/host. Ride lifecycle and cancellation contracts are owned by the pure-Dart `alhambra_mobility_ride` package; this app retains compatibility re-exports and its demo matching adapter. Wallet contracts now live in Finance; Passenger retains its local demo adapter and an opt-in, versioned migration. Saved payment-method contracts and the repository port are owned by Payment Core; Passenger uses the optional Payment UI composite components and provides only a local demo metadata adapter. The unfinished in-app Stripe stub has been retired; real provider processing is host-injected through optional adapters. See [Mobility extraction M0](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M0.md), [M1](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M1.md), [M2](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M2.md), [M4 wallet migration](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M4.md), [M6 Payment integration](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M6.md), and [M8 Payment UI composition](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M8.md).

Flutter + **flutter_riverpod** (hand-written providers; static UI localization uses Flutter `gen_l10n` with module-owned ARB catalogs).

## Screens included

| # | Module | File |
|---|--------|------|
| 2.1 | Account & Identity | `login_screen.dart`, `register_screen.dart`, `otp_verification_screen.dart`, `account_security_screen.dart` |
| 2.2 | Passenger Profile | `profile_screen.dart` |
| 2.3 | Address Book | `address_book_screen.dart` |
| 2.4 | Maps & Location | `maps_location_screen.dart` |
| 2.5 | Destination Planning | `destination_planning_screen.dart` |
| 2.6 | Ride Discovery | `ride_discovery_screen.dart` |
| 2.7 | Fare Estimation | integrated into `ride_discovery_screen.dart` + `widgets/ride/fare_breakdown_sheet.dart` |
| 2.8 | Booking Flow | `booking_flow_screen.dart` |
| 2.9 | Driver Matching Experience | `driver_matching_screen.dart` |
| 2.10 | Ride Monitoring | `ride_monitoring_screen.dart` |
| 2.11 | Communication | `chat_screen.dart` |
| 2.12 | Safety Features | `safety_center_screen.dart` |
| 2.13 | During Ride | `showDuringRideActionsSheet()` in `safety_center_screen.dart` |
| 2.14 | Ride Completion | `ride_completion_screen.dart` |
| 2.15 | Payments & Wallet | `wallet_screen.dart` |
| 2.16 | Promotions & Rewards | `promotions_screen.dart` |
| 2.17 | Ratings & Feedback | `rating_screen.dart` |
| 2.18 | Ride History | `ride_history_screen.dart` |
| 2.19 | Support | `support_screen.dart` |
| 2.20 | Notifications | `notifications_screen.dart` |
| 2.21 | Settings | `settings_screen.dart` |
| 2.22 | Offline & Connectivity | `widgets/common/connectivity_banner.dart` + `isOnlineProvider` (demo toggle in Settings → Connectivity) |

All paths above are under `lib/screens/` unless noted otherwise.

**Hub screen:** `lib/screens/account_menu_screen.dart` — reached via the hamburger icon on the
Maps screen, links out to Profile, Address Book, Account & Security, Wallet, Promotions,
Ride History, Notifications, Safety Center, and Support.

## Full app flow

```
App launch
  └─ AuthGate (main.dart)
       ├─ not authenticated → Login (2.1)
       │     ├─ Register (2.1) → OTP Verification (2.1)
       │     └─ OTP Verification (2.1)
       │           └─ Maps & Location (2.4)
       └─ authenticated → Maps & Location (2.4)

Maps & Location (2.4)
  ├─ hamburger icon → Account hub
  │     ├─ Profile (2.2)
  │     ├─ Address Book (2.3)
  │     ├─ Account & Security (2.1) → Login (on logout/delete)
  │     ├─ Wallet & Payments (2.15)
  │     ├─ Promotions & Rewards (2.16)
  │     ├─ Ride History (2.18)
  │     ├─ Notifications (2.20)
  │     ├─ Safety Center (2.12)
  │     ├─ Help & Support (2.19) → Chat (2.11, as "Support Agent")
  │     └─ Settings (2.21, incl. 2.22 connectivity demo toggle)
  └─ search / select place → Destination Planning (2.5)
        └─ Find rides → Ride Discovery + Fare Estimation (2.6 / 2.7)
              └─ Book → Booking Flow (2.8)
                    └─ Confirm → Driver Matching (2.9)
                          ├─ Chat (2.11)
                          └─ Start trip → Ride Monitoring (2.10)
                                ├─ Trip actions sheet (2.13)
                                ├─ Chat (2.11)
                                └─ Arrived → Ride Completion (2.14)
                                      └─ Rate trip → Rating & Feedback (2.17)
                                            └─ back to Maps & Location (2.4)
```

## Architecture

```
lib/
├── core/
│   ├── theme/app_theme.dart        # Material 3 theme, rounded/modern styling (light + dark)
│   ├── constants/app_colors.dart   # Centralized palette
│   └── storage/local_store.dart    # shared_preferences wrapper (session + settings persistence)
├── localization/
│   ├── arb/                         # Module-owned English and Indonesian ARB catalogs
│   ├── passenger_localizations.dart # Generated Flutter localization API
│   └── passenger_localizations.dart # Generated Flutter localization API
├── services/                       # Thin wrappers around real device/platform capabilities
│   ├── location_service.dart       # geolocator (real GPS)
│   └── phone_service.dart          # url_launcher (real tel: dialer)
├── repositories/                   # Backend-shaped interfaces + in-memory implementations
│   ├── auth_repository.dart
│   ├── ride_match_repository.dart
│   └── wallet_repository.dart
├── models/                         # Plain Dart data classes (no codegen)
├── providers/                      # Hand-written Riverpod providers (one file per domain)
├── widgets/                        # Reusable, presentation-only widgets, grouped by domain
│   ├── common/   (buttons, section headers, status pills, connectivity banner, empty state)
│   ├── auth/     (auth text field, social login button, OTP input)
│   ├── profile/  (avatar, profile field tile)
│   ├── address/  (address entry card)
│   ├── map/      (MapViewWidget, RealGoogleMapWidget, search field, place list tile)
│   ├── ride/     (ride option card, fare breakdown, driver info card)
│   ├── booking/  (trip stop field)
│   ├── communication/ (chat bubble, quick replies)
│   ├── safety/   (SOS button, safety toggle tile)
│   ├── wallet/   (balance card, transaction tile)
│   ├── promo/    (offer card, loyalty tier card)
│   ├── history/  (trip record card)
│   ├── support/  (FAQ tile, issue category card)
│   ├── notifications/ (notification tile)
│   └── settings/ (settings tile, settings section)
└── screens/                        # One screen per module, composed from the above
```

## Why no build_runner?

State management uses hand-written Riverpod providers — no `@riverpod` annotations or generated
`.g.dart` files. Localization is the deliberate exception: static UI messages use module-owned
ARB catalogs and Flutter `gen_l10n`. Run `flutter gen-l10n` after editing
`lib/localization/arb/*.arb`; do not hand-edit the generated localization API.

## Map implementation note

`MapViewWidget` (`lib/widgets/map/map_view_widget.dart`) is a **dependency-free stylized map**
(grid background + custom-painted route + positioned markers). This lets the whole app run
immediately without a Google Maps / Mapbox API key. To go to production, swap the body of that
one widget for a real `GoogleMap` (via `google_maps_flutter`) — every screen already consumes
`MapViewWidget`, so it's a single integration point.

## Newly completed in this pass (real implementation & enrichment)

### Repository / service layer (architecture)
The app now has a proper boundary between UI state and "backend" data, so swapping in a real
API is a matter of writing one new class per domain rather than touching providers or screens:

- `lib/repositories/auth_repository.dart` — `AuthRepository` interface + `InMemoryAuthRepository`.
  `AuthNotifier` only calls the interface; `authRepositoryProvider` is the single place a real
  implementation gets wired in.
- `lib/repositories/ride_match_repository.dart` — `RideMatchRepository` interface +
  `InMemoryRideMatchRepository`, exposing a `Stream<RideMatchState>` the same shape a real
  WebSocket/Firebase dispatch listener would use. `driver_matching_provider.dart` is now a thin
  subscriber.
- `lib/repositories/wallet_repository.dart` — `WalletRepository` interface +
  `InMemoryWalletRepository` for balance/transactions/payment methods.

Each repository provider (`authRepositoryProvider`, `rideMatchRepositoryProvider`,
`walletRepositoryProvider`) can be overridden in `ProviderScope(overrides: [...])` for tests or a
real backend — see `test/provider_test.dart` for the pattern.

### Finance Wallet migration boundary (M4)\n- `lib/repositories/wallet_storage_migration.dart` provides an opt-in migration to exact IDR Money JSON and copies payment methods to a separate versioned key.\n- The legacy `wallet_state` and `wallet_payment_methods` keys remain untouched for rollback and old-app compatibility.\n- Migration is not automatically activated on startup; enable it only after device-level persistence and rollback tests pass. See [M4 architecture](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M4.md).\n\n## Real Google Maps integration path (2.4)
- `lib/widgets/map/real_google_map_widget.dart` is a genuine `google_maps_flutter`-backed map
  (real markers, polylines, `myLocationEnabled`), built to the same constructor shape as the
  stylized `MapViewWidget` so screens can switch with a one-line change.
- **Setup required** (documented in full in that file's doc comment): a Google Maps API key,
  `AndroidManifest.xml` meta-data + location permissions, and iOS `AppDelegate.swift` /
  `Info.plist` entries. The stylized `MapViewWidget` remains the default so the app runs with zero
  configuration; `RealGoogleMapWidget` is the documented, code-complete "flip the switch when
  you have a key" path.
- `lib/services/location_service.dart` wraps `geolocator` for **real device GPS** — this one
  actually works today on a real device/emulator with location permission granted, no API key
  needed. Wired into the Maps screen's recenter button via `detectRealLocation()`, with a loading
  spinner and graceful fallback (keeps the demo coordinates) if permission is denied or GPS is
  unavailable.

### Real telephony (2.11)
- `lib/services/phone_service.dart` wraps `url_launcher` to open the device's **native dialer**
  via a real `tel:` URI — an actual phone call, not a simulation.
- Support's "Call support" now asks the passenger to choose between the in-app masked call
  (`CallScreen`, simulated, free) and calling via the phone app (real `tel:` launch) — mirroring
  how real ride-hailing apps keep driver-passenger calls masked/in-app while support lines often
  go through the native dialer.

### Federated localization (2.21 Language)
- `lib/localization/arb/passenger_en.arb` and `passenger_id.arb` are the Passenger-owned source
  catalogs. Keys, descriptions and future ICU placeholders belong to this module.
- `l10n.yaml` generates the module-scoped `PassengerLocalizations` API. The Passenger host
  composes its delegate and supported locales; another product can include this catalog only when
  it composes Passenger.
- All Passenger UI reads translations through `PassengerLocalizations.of(context)` and generated getters.
- The settings record stores normalized locale codes (`en`, `id`); legacy `Bahasa Indonesia` values are normalized during restore.
- The host derives `MaterialApp.locale` directly from the persisted settings value. No parallel locale provider or translation facade is used.

### Deeper tests
- `test/provider_test.dart` adds unit tests for: every `BookingMode` validation rule (scheduled,
  for-someone-else, corporate, rental, airport, intercity), fare calculation (surge multiplier,
  ride-tier differences), `WalletNotifier.topUp`, and the localization fallback behavior.
- `test/widget_test.dart` (from the previous pass) covers the auth gate and login form state.

## Newest pass: deeper persistence + real backend plumbing, UX polish

### Persistence now covers the domains that matter most
Previously only the auth session and `AppSettings` survived a restart. Now:

- **Profile** (`lib/providers/profile_provider.dart`) — name, contact info, DOB, gender,
  emergency contact, accessibility requirements, and ride preferences all persist via
  `LocalStore`, with `PassengerProfile.toJson/fromJson` added to the model.
- **Address Book** (`lib/providers/address_book_provider.dart`) — added/edited/deleted saved
  addresses persist the same way, via new `AddressEntry`/`PlaceModel` serialization.
- **Wallet** (`lib/repositories/wallet_repository.dart`) — balance, transactions, and payment
  methods now persist inside `InMemoryWalletRepository` itself (lazy-loaded on first use), so the
  repository is the single source of truth regardless of which notifier reads it.

Every one of these follows the same shape: an "instant seed for first paint" default, then a
quiet reconciliation once the persisted value loads — no loading spinners needed for data that's
usually already on the device.

### Real offline sync queue (2.22 Offline & Connectivity)
This used to be a `StateProvider<int>` that faked a count going up then resetting itself. Now:

- `lib/models/sync_models.dart` — `PendingAction` (a type + JSON payload + timestamp).
- `lib/repositories/sync_queue_repository.dart` — persists the queue via `LocalStore`.
- `lib/providers/sync_queue_provider.dart` — `syncQueueProvider` holds the real queue;
  `pendingSyncCountProvider` is now genuinely derived from it; `syncCoordinatorProvider` is a
  standing listener (kept alive from `main.dart`) that automatically replays every queued action
  once `isOnlineProvider` flips from false to true.
- **Wired end-to-end in the Wallet screen**: top up while "offline" (toggle it in Settings →
  Connectivity) and the action is queued with a clear message instead of silently failing or
  pretending to succeed; flip back online and watch the queued top-up actually apply and the
  `ConnectivityBanner`'s "syncing N pending updates" message reflect a real number.

### Onboarding (UX polish)
`lib/screens/onboarding_screen.dart` — a 3-page carousel shown once on first launch (gated by a
persisted `has_seen_onboarding` flag), covering route planning, ride selection, and safety
features. Skippable, with a page-dot indicator.

### Real top-level routing + deep links (`go_router`)
`lib/core/routing/app_router.dart` replaces the old ad-hoc `AuthGate` widget with a proper
`GoRouter` that handles:

- **Auth gating** — redirects to `/onboarding` (first run), `/login` (signed out), or `/` (signed
  in) reactively, via a small `ChangeNotifier` bridge (`_AuthRouterRefresh`) that listens to
  `authProvider` and tells GoRouter to re-evaluate.
- **Real deep links**: `passengerapp://promo/:code` (opens Promotions with the code surfaced),
  `passengerapp://support` (opens Help & Support), `passengerapp://trip/:id` (opens that trip as
  a read-only receipt via `RideCompletionScreen(tripId: ...)`, reusing the same screen the live
  post-ride flow uses).
- **Preserves the original destination through login** — a deep link opened while signed out gets
  remembered via a `?from=` query param and honored once login succeeds.

Everything *inside* a module (booking flow, driver matching, etc.) still uses plain
`Navigator.push` — GoRouter only owns the auth gate and the handful of deep-link entry points
above. The three places where imperative navigation meets the auth boundary (OTP success, logout,
delete account) were updated to clear the imperative stack (`popUntil isFirst`) and let GoRouter's
reactive redirect take it from there, rather than fighting over who owns navigation.

**Try it without a real deep link**: Settings → "Deep links" section has three buttons that call
`context.push(...)` on the same routes an OS-level link would hit. To wire up real OS deep
linking, see the setup notes in `lib/core/routing/app_router.dart`'s doc comment (Android
intent-filter / iOS `CFBundleURLTypes` for a `passengerapp://` scheme).

### Test updates
- `test/widget_test.dart` now mocks `shared_preferences` (`SharedPreferences.setMockInitialValues`)
  since several notifiers touch it on startup, and marks onboarding as already-seen so tests reach
  Login/Maps directly. The "signed in" test overrides `authRepositoryProvider` with a repository
  double rather than hand-constructing `AuthNotifier` (which now requires a repository and would
  otherwise race its own async session restore against a manually-set state).
- `test/provider_test.dart` gained the same `shared_preferences` mock setup since `WalletNotifier`
  now touches persistence via its repository.

## Latest pass: real backend client, biometrics, modern motion, payments, observability

This pass covers all five areas requested together — real backend plumbing, security, modern
UI polish, payments, and production observability + CI.

### 1. Real backend client + push notifications
- `lib/core/network/api_client.dart` — a genuine `Dio`-based HTTP client: auth-header injection
  from `SecureStore`, automatic token refresh on 401 (one retry, then falls through), and retry
  on transient network errors for idempotent GETs. Point `baseUrl` at a real backend and swap
  `authRepositoryProvider` to an `HttpAuthRepository` implementation using it — no other file
  needs to change, since the app only ever depends on the `AuthRepository` interface.
- `lib/services/push_notification_service.dart` — real `firebase_messaging` usage: permission
  requests, token retrieval, foreground/background message streams, and a top-level background
  handler (a real FCM requirement). Tapping a notification deep-links straight into the app via
  `go_router` (see `main.dart`'s `_handleNotificationTap`), reusing the same `/trip/:id`,
  `/promo/:code`, `/support` routes the OS-level deep links use.
- **Requires your own Firebase project** to actually deliver anything — every method checks
  `Firebase.apps.isEmpty` first and no-ops safely otherwise, so the app runs fine without it
  configured. Full setup steps are in that file's doc comment.

### 2. Biometric login + secure storage
- `lib/core/storage/secure_store.dart` — real `flutter_secure_storage` usage (Android encrypted
  SharedPreferences / iOS Keychain) for tokens and the biometric-enabled flag — deliberately
  separate from `LocalStore` (`shared_preferences`), which stays for non-sensitive flags.
- `lib/services/biometric_service.dart` — real `local_auth` Face ID/fingerprint prompts.
- Wired into **Login** (an "Unlock with Face ID / Fingerprint" button, shown only when the device
  supports it and the passenger has opted in) and **Account & Security** (the toggle to opt in,
  itself gated behind a biometric confirmation).

### 3. Modern animations & real loading states
- `lib/widgets/common/skeleton_loader.dart` — a hand-rolled shimmer effect (single
  `AnimationController` + `ShaderMask` sweep, no `shimmer` package needed), used for the device
  sessions list in Account & Security while it loads.
- **Hero transitions** — the driver's avatar (in `DriverInfoCard` and the ride-monitoring driver
  strip) animates smoothly into `CallScreen`'s avatar via matching `Hero` tags.
- `lib/core/routing/page_transitions.dart` — a hand-rolled shared-axis-style transition (slide +
  fade, matching Material 3 motion guidance), used for the booking-confirmed → driver-matching
  navigation — the app's single biggest "moment" worth a custom transition.
- **Haptic feedback** — heavy impact on the SOS button, medium impact on booking confirmation,
  selection clicks on star ratings.

### 4. Payments (Stripe)
- `lib/repositories/payment_gateway_repository.dart` — real `flutter_stripe` usage
  (`initPaymentSheet` + `presentPaymentSheet`), returning a `PaymentResult` that distinguishes
  success / user-cancelled / failed. Wired into the Wallet top-up sheet as "Pay with card
  (Stripe)" alongside the existing instant demo top-up.
- **Requires a real backend endpoint** to create the Stripe PaymentIntent server-side (Stripe
  deliberately never lets a client create one directly — that needs your secret key). Without it,
  `payWithCard` fails gracefully with a clear message pointing at the one method that needs a real
  server (`_fetchClientSecretFromYourBackend`) rather than crashing — see the test for this in
  `test/provider_test.dart`.

### 5. Analytics, crash reporting, and CI
- `lib/services/analytics_service.dart` / `lib/services/crash_service.dart` — real Firebase
  Analytics/Crashlytics calls, with the same `Firebase.apps.isEmpty` safe-no-op guard as push
  notifications. `main.dart` wires global `FlutterError.onError` and
  `PlatformDispatcher.instance.onError` handlers straight to Crashlytics.
- Funnel events are logged at the moments that matter: sign-up intent, login (by method —
  email/OTP, Google, Apple, biometric), booking confirmed, ride completed, rating submitted,
  wallet top-up (by method, including the offline-queued path), promo code applied.
- `test/observability_test.dart` verifies every analytics/crash call completes without throwing
  when Firebase isn't configured — the exact situation this project ships in by default.
- `.github/workflows/flutter_ci.yml` — a real GitHub Actions pipeline: `flutter analyze`,
  `flutter test` with coverage upload, and a debug APK build to catch compile-time breakage on
  every push/PR.
- Added a proper `.gitignore`, including entries for the Firebase/Stripe config files these
  features need (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`,
  keystores) so real secrets never accidentally get committed.

## Previously completed (earlier passes, for reference)

- **Dark mode** — full `AppTheme.dark`, wired via `MaterialApp.themeMode` from the Settings toggle.
- **Accessibility settings** — text size (applied app-wide via `MediaQuery`), high contrast,
  reduce motion, screen-reader hints.
- **Manual pin placement** (2.4), **simulated + real voice calls** (2.11), **corporate / rental /
  airport / intercity booking** (2.8), **add payment method** (2.15), **add trusted contact**
  (2.12), **Settings pickers** for vehicle type & default payment method, and a reusable
  `EmptyState` widget.
- **Repository/service layer** for auth, ride matching, and wallet; **real Google Maps path**
  (`RealGoogleMapWidget`), **real device GPS** (`LocationService`), **real phone dialer**
  (`PhoneService`); **generated module-owned localization** (English/Indonesian ARB via Flutter `gen_l10n`).

## Still simplified (by design, for a demo/reference app)

- **No real backend** — repositories simulate a backend in-memory; profile, address book, wallet,
  auth session, and settings are persisted to disk, but there's no actual server behind any of it.
  The `Dio`-based `ApiClient` is real and ready, but needs a real `baseUrl` and an
  `HttpAuthRepository`/etc. implementation to replace the `InMemory...` ones.
- **Firebase (push/analytics/crashlytics) and Stripe both need your own project/keys** to do
  anything beyond no-op safely — every integration point is real, complete code, just
  unconfigured by default so the app runs with zero required setup. Setup steps are documented in
  each relevant service's doc comment and summarized below.
- **Ride history isn't persisted** locally — treated as server-fetched historical data.
- **Google Maps requires your own API key** to actually render tiles.
- **Localization covers a representative sample of screens**, not literally every string.
- **Deep linking covers three representative routes**; the pattern extends the same way to more.
- **Mixed navigation**: GoRouter owns the auth gate + deep-link entry points; everything else is
  still imperative `Navigator.push` — a deliberate scope boundary, not an oversight.
- **The Stripe payment path is real Stripe SDK code with no real backend behind it** — it fails
  gracefully with a message pointing at the one server endpoint you'd need to add.
- **CI builds a debug APK only** — a real release pipeline additionally needs signing
  config (keystore + `key.properties`) and store-specific steps (Play Console / App Store
  Connect / Fastlane), intentionally out of scope for a CI smoke-test workflow.

## Setup summary for the "real but unconfigured" integrations

| Feature | What's real | What you need to add |
|---|---|---|
| Google Maps | `RealGoogleMapWidget` (full SDK usage) | API key + `AndroidManifest`/`Info.plist` entries — see `lib/widgets/map/real_google_map_widget.dart` |
| Device GPS | `LocationService` (`geolocator`) | Just location permission entries — works immediately otherwise |
| Phone dialer | `PhoneService` (`url_launcher`) | Nothing — works immediately on a real device |
| Push / Analytics / Crashlytics | `PushNotificationService`, `AnalyticsService`, `CrashService` | A Firebase project + `flutterfire configure` — see `lib/services/push_notification_service.dart` |
| Payments | `StripePaymentGatewayRepository` (`flutter_stripe`) | A Stripe account + one backend endpoint to create PaymentIntents — see `lib/repositories/payment_gateway_repository.dart` |
| Biometric login | `BiometricService` (`local_auth`) | Nothing — works immediately on a device with biometrics enrolled |
| Secure storage | `SecureStore` (`flutter_secure_storage`) | Nothing — works immediately |
| Real HTTP backend | `ApiClient` (`Dio`, interceptors) | A real `baseUrl` + server implementing the expected endpoints |
| Deep links | `go_router` routes | `AndroidManifest`/`Info.plist` intent-filter — see `lib/core/routing/app_router.dart` |

## Running

```bash
flutter pub get
flutter run
```

### Platform minimums (required by the new plugins in this pass)
- **Android**: `minSdkVersion 23` in `android/app/build.gradle` (required by `flutter_stripe` and
  `local_auth`'s biometric prompt; Firebase plugins are fine from 21 but Stripe needs 23+).
- **iOS**: deployment target `13.0` in `ios/Podfile` / Xcode (required by `flutter_stripe` and
  `firebase_messaging`).
- **Biometric permission strings** — iOS `Info.plist`:
  ```xml
  <key>NSFaceIDUsageDescription</key>
  <string>Use Face ID to sign in faster.</string>
  ```

### Platform permissions for real GPS (`geolocator`)
`detectRealLocation()` (2.4 Maps & Location) needs location permission declared on each platform:

- **Android** (`android/app/src/main/AndroidManifest.xml`, inside `<manifest>`):
  ```xml
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
  ```
- **iOS** (`ios/Runner/Info.plist`):
  ```xml
  <key>NSLocationWhenInUseUsageDescription</key>
  <string>This app needs your location to show nearby rides.</string>
  ```

Without these, `detectRealLocation()` fails gracefully and the app falls back to the demo
Bandung coordinates already used throughout — it won't crash either way.

### Platform setup for real deep links (`passengerapp://`)
See the full snippets in `lib/core/routing/app_router.dart`'s doc comment — briefly, an
intent-filter in `AndroidManifest.xml` and a `CFBundleURLTypes` entry in `Info.plist`. Without
this setup, the in-app "Deep links" demo in Settings still works (it uses `context.push`
directly), but tapping an actual `passengerapp://...` link outside the app won't open it.

For the real Google Maps widget (`RealGoogleMapWidget`) and native phone dialer (`PhoneService`),
see the setup notes in `lib/widgets/map/real_google_map_widget.dart` and the "Real Google Maps
integration path" / "Real telephony" sections above.


