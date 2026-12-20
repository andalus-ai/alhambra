import 'package:alhambra_profile/alhambra_profile.dart';
import 'package:test/test.dart';

void main() {
  group('profile registry and resolver', () {
    test('standard registry exposes built-in profiles', () {
      final registry = AlhambraProfileRegistry.standard();
      expect(
        registry.profiles.map((profile) => profile.id),
        containsAll(['development', 'demo', 'staging', 'production']),
      );
    });

    test('supports normalized and custom profile identifiers', () {
      final registry = AlhambraProfileRegistry.standard(
        additionalProfiles: [
          AlhambraProfileDefinition(
            id: ' Preview ',
            kind: AlhambraProfileKind.custom,
            requiredCapabilities: const ['storage.local'],
          ),
        ],
      );
      expect(registry.resolve('PREVIEW').id, 'preview');
      expect(registry.resolve('preview').requiredCapabilities, contains('storage.local'));
    });

    test('rejects duplicate identifiers and overlapping rules', () {
      expect(
        () => AlhambraProfileRegistry([
          AlhambraProfileDefinition(id: 'preview', kind: AlhambraProfileKind.custom),
          AlhambraProfileDefinition(id: 'PREVIEW', kind: AlhambraProfileKind.custom),
        ]),
        throwsArgumentError,
      );
      expect(
        () => AlhambraProfileDefinition(
          id: 'invalid',
          kind: AlhambraProfileKind.custom,
          requiredCapabilities: const ['storage.persistent'],
          forbiddenCapabilities: const ['storage.persistent'],
        ),
        throwsArgumentError,
      );
    });

    test('explicit profile takes precedence over legacy mode', () {
      final resolver = AlhambraProfileResolver(
        registry: AlhambraProfileRegistry.standard(),
      );
      final result = resolver.resolve(
        explicitProfileId: 'demo',
        legacyMode: 'production',
      );
      expect(result.profile.id, 'demo');
      expect(result.source, AlhambraProfileResolutionSource.explicitProfile);
    });

    test('supports legacy dev/prod launcher values and defaults safely', () {
      final resolver = AlhambraProfileResolver(
        registry: AlhambraProfileRegistry.standard(),
      );
      expect(resolver.resolve(legacyMode: 'development').profile.id, 'development');
      expect(resolver.resolve(legacyMode: 'production').profile.id, 'production');
      expect(resolver.resolve().profile.id, 'development');
    });

    test('unknown and unsupported values fail closed', () {
      final resolver = AlhambraProfileResolver(
        registry: AlhambraProfileRegistry.standard(),
      );
      expect(
        () => resolver.resolve(explicitProfileId: 'typo'),
        throwsA(isA<UnknownAlhambraProfileException>()),
      );
      expect(
        () => resolver.resolve(legacyMode: 'demo-ish'),
        throwsFormatException,
      );
    });
  });

  group('profile validation and bootstrap context', () {
    final registry = AlhambraProfileRegistry.standard();
    const validator = AlhambraProfileValidator();

    test('production reports missing required capabilities', () {
      final result = validator.validate(
        profile: registry.resolve('production'),
        enabledCapabilities: const [],
      );
      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.capability),
        containsAll([
          AlhambraProfileCapabilities.persistentStorage,
          AlhambraProfileCapabilities.secureStorage,
          AlhambraProfileCapabilities.authenticatedIdentity,
          AlhambraProfileCapabilities.durableAudit,
          AlhambraProfileCapabilities.productionIntegrations,
        ]),
      );
    });

    test('production rejects demo, mock and debug capabilities', () {
      final result = validator.validate(
        profile: registry.resolve('production'),
        enabledCapabilities: const [
          AlhambraProfileCapabilities.sampleData,
          AlhambraProfileCapabilities.debugTools,
          AlhambraProfileCapabilities.mockIntegrations,
          AlhambraProfileCapabilities.demoDataReset,
        ],
      );
      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        everyElement('profile.forbidden_capability_enabled'),
      );
    });

    test('valid production capability set passes', () {
      final result = validator.validate(
        profile: registry.resolve('production'),
        enabledCapabilities: const [
          AlhambraProfileCapabilities.persistentStorage,
          AlhambraProfileCapabilities.secureStorage,
          AlhambraProfileCapabilities.authenticatedIdentity,
          AlhambraProfileCapabilities.durableAudit,
          AlhambraProfileCapabilities.productionIntegrations,
        ],
      );
      expect(result.isValid, isTrue);
    });

    test('demo requires sample data and rejects production credentials', () {
      final result = validator.validate(
        profile: registry.resolve('demo'),
        enabledCapabilities: const [
          AlhambraProfileCapabilities.productionCredentials,
        ],
      );
      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.capability),
        containsAll([
          AlhambraProfileCapabilities.sampleData,
          AlhambraProfileCapabilities.productionCredentials,
        ]),
      );
    });

    test('staging is production-like and rejects debug tools', () {
      final result = validator.validate(
        profile: registry.resolve('staging'),
        enabledCapabilities: const [
          AlhambraProfileCapabilities.persistentStorage,
          AlhambraProfileCapabilities.secureStorage,
          AlhambraProfileCapabilities.authenticatedIdentity,
          AlhambraProfileCapabilities.durableAudit,
          AlhambraProfileCapabilities.debugTools,
        ],
      );
      expect(registry.resolve('staging').isProductionLike, isTrue);
      expect(result.isValid, isFalse);
    });

    test('bootstrap context blocks invalid startup and accepts valid startup', () {
      final invalid = AlhambraProfileContext.resolve(
        registry: registry,
        explicitProfileId: 'production',
        enabledCapabilities: const [],
      );
      expect(invalid.isReady, isFalse);
      expect(
        invalid.requireValid,
        throwsA(isA<AlhambraProfileValidationException>()),
      );

      final valid = AlhambraProfileContext.resolve(
        registry: registry,
        explicitProfileId: 'production',
        enabledCapabilities: const [
          AlhambraProfileCapabilities.persistentStorage,
          AlhambraProfileCapabilities.secureStorage,
          AlhambraProfileCapabilities.authenticatedIdentity,
          AlhambraProfileCapabilities.durableAudit,
          AlhambraProfileCapabilities.productionIntegrations,
        ],
      );
      expect(valid.isReady, isTrue);
      expect(valid.requireValid, returnsNormally);
    });
  });
}
