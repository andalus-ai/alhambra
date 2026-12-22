# Deployment profile host bootstrap integration M2

**Status:** Host integration implemented in the transitional Flutter application.
**Owner:** Application host; profile policy remains owned by
`packages/alhambra_profile`.

## Scope

This milestone connects the M1 pure-Dart profile contract to
`alhambra_app`, the current transitional Flutter composition root. It does
not move host configuration into the profile package and does not claim that
the demo or production deployment is ready.

## Configuration contract

The Flutter host accepts non-secret compile-time Dart defines:

- `ALHAMBRA_PROFILE`: canonical deployment profile identifier.
- `ALHAMBRA_MODE`: compatibility input accepting `development` or
  `production`.

Resolution order remains:

1. Explicit runtime argument supplied to `runAlhambraApp`.
2. `ALHAMBRA_PROFILE` compile-time define.
3. `ALHAMBRA_MODE` compatibility define.
4. The profile package's development default.

Unknown profile identifiers and unsupported legacy modes fail closed.

Dart defines are configuration, not secret storage. Never pass passwords,
tokens, private keys or other credentials through `--dart-define`, Flutter
assets or client-visible configuration. Mobile/web clients must obtain
sensitive material through the appropriate trusted platform or backend
boundary.

## Bootstrap order

The host now resolves and validates its profile before Flutter binding,
Hive storage initialization, plugin/provider composition or application
startup. A failed preflight therefore prevents the host from opening resources
under an incompatible profile.

The validated immutable context is injected through
`deploymentProfileContextProvider`. The provider deliberately throws when
read without host injection; it does not invent a second default.

The existing licensing edition (`AlhambraEdition`) remains independent from
the deployment profile. The existing plugin manager and plugin host lifecycle
remain the owners of plugin startup and shutdown.

## Capability attestation

The current transitional host supplies no production/demo capability
attestations yet. This is intentional:

- `development` can start with no additional requirements.
- `demo` is rejected until M3 supplies and verifies the sample-data
  bootstrap/reset boundary.
- `staging` and `production` are rejected until their required storage,
  secure-storage, authenticated-identity, durable-audit and integration
  guarantees are actually composed and verified.

A host must only pass capability identifiers after configuring the concrete
adapter and establishing the corresponding guarantee. Merely depending on a
package, displaying a feature or setting a flag is not evidence. Capability
attestation is not authorization; every protected operation remains subject
to trusted host/backend authorization.

## Launchers

The repository's `run-dev.sh` and `run-prod.sh` launch the current
`alhambra_app` Flutter project and pass profile identifiers explicitly using
Dart defines. The development launcher defaults to `development`; the
production launcher defaults to `production`. Production launch is expected
to fail preflight until M4 completes the required production capabilities.

For direct Flutter invocation:

```sh
cd alhambra_app
flutter run --dart-define=ALHAMBRA_PROFILE=development
```

A production build must explicitly select production:

```sh
cd alhambra_app
flutter build <platform> --release \
  --dart-define=ALHAMBRA_PROFILE=production
```

The `<platform>` placeholder must be replaced with a Flutter-supported
target. Build mode (`--release`) and deployment profile are separate axes.

## Validation

Host tests cover development default, explicit-over-legacy precedence,
legacy production resolution, demo sample-data preflight, unknown-profile
failure and mandatory provider injection.

Package-level M1 tests validate profile policy independently. These tests do
not prove native storage durability, secret provisioning, production identity,
durable audit, or production integration readiness.
