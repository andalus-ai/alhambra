import 'package:alhambra_profile/alhambra_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The immutable deployment profile context resolved by the application host.
///
/// The bootstrap must override this provider before application providers or
/// plugins are initialized. There is intentionally no implicit fallback here.
final deploymentProfileContextProvider = Provider<AlhambraProfileContext>(
  (ref) => throw StateError(
    'deploymentProfileContextProvider must be overridden by the host bootstrap.',
  ),
);
