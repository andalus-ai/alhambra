# Alhambra Deployment Profiles

Framework-independent deployment profile contracts for Alhambra hosts.

## Responsibilities

- Define built-in development, demo, staging and production profiles.
- Allow applications to register additional named profiles.
- Resolve an explicit profile, legacy ALHAMBRA_MODE, or a safe development
  default.
- Validate the host's effective capabilities before infrastructure or plugin
  startup.
- Keep deployment profile selection separate from Flutter build mode and
  Community/Pro/Enterprise licensing editions.

This package is pure Dart. It does not read process environment variables,
load secrets, create adapters, configure infrastructure, or start plugins.
The host supplies configuration inputs and the effective capability set.

## Selection

Use ALHAMBRA_PROFILE as the canonical input. The resolver accepts the
existing ALHAMBRA_MODE=development|production values as a compatibility
bridge. An explicit profile always wins. Unknown values fail closed.

~~~dart
final registry = AlhambraProfileRegistry.standard();
final context = AlhambraProfileContext.resolve(
  registry: registry,
  explicitProfileId: compileTimeProfile,
  legacyMode: legacyMode,
  enabledCapabilities: hostCapabilities,
);

// Must run before opening resources or starting plugins.
context.requireValid();

// Continue with the existing host-owned infrastructure and plugin lifecycle.
~~~

## Built-in policy

| Profile | Required capabilities | Forbidden capabilities |
|---|---|---|
| development | None | Production credentials |
| demo | Sample data | Production credentials and production integrations |
| staging | Persistent and secure storage, authenticated identity, durable audit | Sample data, debug tools, production credentials |
| production | Persistent and secure storage, authenticated identity, durable audit, production integrations | Sample data, debug tools, mock integrations, demo reset |

Capability identifiers are stable strings. Hosts may add their own identifiers
and custom profile definitions. The validator checks only the identifiers
provided by the host; it does not prove that an adapter is secure or that a
backend enforces authorization.

## Host responsibilities

- Read configuration from the appropriate platform source and inject it.
- Keep secrets outside source control and client-visible configuration.
- Map selected adapters and host guarantees to capability identifiers.
- Call requireValid() before opening protected resources or starting plugins.
- Keep tenant authorization and privileged-operation policy in the trusted host
  and backend; a profile or enabled capability is not an authorization grant.
- Test concrete storage, identity, audit and integration adapters on each
  target platform.

The profile package is a policy/preflight contract, not a deployment manager,
secret manager, feature-license system, or plugin manager.
