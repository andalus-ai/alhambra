import 'package:alhambra/core/deployment/alhambra_deployment_profile.dart';
import 'package:alhambra/providers/deployment_profile_provider.dart';
import 'package:alhambra_profile/alhambra_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlhambraDeploymentProfileBootstrap', () {
    test('defaults to development when no profile input is supplied', () {
      final context = AlhambraDeploymentProfileBootstrap.resolve(
        profileId: '',
        legacyMode: '',
      );

      expect(context.profile.id, 'development');
      expect(context.isReady, isTrue);
      expect(
        context.resolution.source,
        AlhambraProfileResolutionSource.defaultProfile,
      );
    });

    test('explicit profile takes precedence over legacy mode', () {
      final context = AlhambraDeploymentProfileBootstrap.resolve(
        profileId: 'demo',
        legacyMode: 'production',
        enabledCapabilities: const [
          AlhambraProfileCapabilities.sampleData,
          AlhambraProfileCapabilities.demoDataReset,
        ],
      );

      expect(context.profile.id, 'demo');
      expect(context.isReady, isTrue);
      expect(
        context.resolution.source,
        AlhambraProfileResolutionSource.explicitProfile,
      );
    });

    test('legacy production mode resolves but fails closed without evidence',
        () {
      final context = AlhambraDeploymentProfileBootstrap.resolve(
        profileId: '',
        legacyMode: 'production',
      );

      expect(context.profile.id, 'production');
      expect(context.isReady, isFalse);
      expect(
        () => context.requireValid(),
        throwsA(isA<AlhambraProfileValidationException>()),
      );
    });

    test('demo requires both seeded data and a reset service', () {
      final context = AlhambraDeploymentProfileBootstrap.resolve(
        profileId: 'demo',
      );

      expect(context.isReady, isFalse);
      expect(
        context.validation.issues.map((issue) => issue.capability),
        containsAll([
          AlhambraProfileCapabilities.sampleData,
          AlhambraProfileCapabilities.demoDataReset,
        ]),
      );
    });

    test('unknown profile identifiers fail closed', () {
      expect(
        () => AlhambraDeploymentProfileBootstrap.resolve(
          profileId: 'prodution',
        ),
        throwsA(isA<UnknownAlhambraProfileException>()),
      );
    });
  });

  test('host provider requires explicit bootstrap injection', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      () => container.read(deploymentProfileContextProvider),
      throwsStateError,
    );
  });
}
