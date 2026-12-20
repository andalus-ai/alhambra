# Deployment profile foundation M1

**Status:** Implemented as a framework-independent contract package; host wiring is
incremental and is not claimed by this milestone.

**Owner:** Alhambra foundation.

## Goal

Give Alhambra hosts one deterministic deployment-profile contract for
development, demo, staging and production while preserving independent module
composition.

The profile selects operational policy. It does not select a universal product
bundle, own business behavior, grant authorization, or replace infrastructure
and plugin lifecycle packages.

## Existing boundaries preserved

- AlhambraEdition (Community, Pro, Enterprise) is a licensing/edition
  dimension, not a deployment profile.
- Flutter debug/profile/release is a build-mode dimension, not a deployment
  profile.
- alhambra_plugin_api, alhambra_plugin_runtime and alhambra_plugin_host remain
  the plugin contracts and lifecycle owners.
- Existing host launchers and ALHAMBRA_MODE configuration are compatibility
  inputs only; this package does not take over their environment loading.

## Package

packages/alhambra_profile is pure Dart and has no Flutter, storage, network,
identity, or plugin-runtime dependency.

It provides immutable profile definitions, a standard registry, built-in
development/demo/staging/production profiles, custom profiles, selection
precedence, legacy mode resolution, deterministic capability validation, and
an immutable profile context with a startup preflight guard.

## Selection contract

1. ALHAMBRA_PROFILE (or an equivalent explicit host input) takes precedence.
2. If absent, legacy ALHAMBRA_MODE accepts only development and production.
3. If both are absent, the resolver defaults to development.
4. Unknown explicit profiles and unsupported legacy values fail closed.

The package deliberately does not read Platform.environment,
String.fromEnvironment, dotenv files, or remote configuration. A host adapts
those sources and injects the values so the contract works consistently on
mobile, desktop, web and server-side Dart.

## Capability policy

| Profile | Required | Forbidden |
|---|---|---|
| development | None | Production credentials |
| demo | Sample data | Production credentials; production integrations |
| staging | Persistent storage; secure storage; authenticated identity; durable audit | Sample data; debug tools; production credentials |
| production | Persistent storage; secure storage; authenticated identity; durable audit; production integrations | Sample data; debug tools; mock integrations; demo reset |

Hosts map their effective adapter and infrastructure choices to stable
capability identifiers. Custom profiles and additional capability identifiers
remain supported.

## Bootstrap integration

Resolve and validate the profile before opening protected resources or starting
plugins:

~~~dart
final profileContext = AlhambraProfileContext.resolve(
  registry: AlhambraProfileRegistry.standard(),
  explicitProfileId: profileFromHostConfiguration,
  legacyMode: legacyModeFromHostConfiguration,
  enabledCapabilities: hostCapabilities,
);

profileContext.requireValid();

// Construct infrastructure and continue through the existing
// PluginHostLifecycle / plugin runtime startup sequence.
~~~

The profile package performs no startup side effects. It does not replace
PluginHostLifecycle, open storage, initialize identity, or activate plugins.
The host remains responsible for ordering, rollback, readiness and shutdown.

## Security invariants

- A profile is not an authorization principal or permission grant.
- UI visibility and capability declarations are not authorization.
- Production startup must fail when required capabilities are absent or
  forbidden capabilities are enabled.
- Demo, development and staging must not receive production credentials.
- Secrets must be injected by a trusted host-side secret provider and must not
  be embedded in Flutter assets or compile-time defines.
- A passing capability check is not proof of adapter security or backend
  enforcement; concrete adapters require their own conformance tests.
- Profile selection must not implicitly enable or disable business modules.

## Validation

Package tests cover registry uniqueness, custom profiles, selection precedence,
legacy compatibility, fail-closed unknown values, required/forbidden
capabilities, and startup preflight behavior.

Host integration, concrete adapter verification, launcher migration and CI
release gates remain subsequent milestones.
