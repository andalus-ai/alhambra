# alhambra_identity

Pure-Dart identity and authorization domain contracts for Alhambra.

## Ownership

This package owns identity-domain models and ports for users, principals,
sessions, identity providers and delegated execution context; organizations,
teams, memberships and organization context; permissions, roles, resources,
scopes and authorization decisions; and policy/evaluation plus repository and
service contracts.

It does not authenticate credentials, establish trust in a client-supplied
principal, own tenant provisioning, provide a remote identity provider, or
select a persistence engine. The embedding host authenticates the actor and
constructs trusted principal/context values before calling authorization.

## Public API and dependencies

Import `package:alhambra_identity/alhambra_identity.dart`. The package
depends on `alhambra_core` and `meta`; its manifest has no Flutter SDK
dependency. Implementations belong in optional adapters.

The current SQLite adapter is
[`alhambra_identity_sqlite`](../alhambra_identity_sqlite/README.md). It
implements membership, role and authorization-audit persistence; it does not
implement user or organization repositories. Its host owns database lifecycle,
encryption, file permissions, migrations, backup and retention.

## Security contract

`DefaultAuthorizationService` is deny-by-default for the checks it owns:
tenant-bound resources require an explicit matching organization context;
user principals require active membership and resolved roles; agent/service
principals require host-configured permission allowlists; and system
principals require explicit host-configured grants and still cannot bypass
resource scope checks. Explicit deny policies veto an allow.

A principal is an in-process value, not authentication proof. Never accept a
principal type or tenant scope selected by an untrusted client. See
[Identity Authorization Security](../../Docs/IDENTITY_AUTHORIZATION_SECURITY.md).

## Verification

Package tests:
- `test/alhambra_identity_test.dart`
- `test/alhambra_identity_p11_test.dart`

Run `dart format --output=none --set-exit-if-changed .`,
`dart analyze` and `dart test` from this directory. Test presence is not a
claim that these commands were run or that a host's authentication boundary is
secure.
