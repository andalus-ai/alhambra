# alhambra_identity_oauth

Pure-Dart OAuth2/token integration adapter for Alhambra networking.

## Ownership

Implements the `AuthTokenProvider` contract from `alhambra_network`, stores
access/refresh credentials through the shared `alhambra_data.SecureStore`
contract, refreshes tokens through a host-supplied network callback, and
broadcasts auth-state changes.

This package is not the identity-domain package:
- it does not own users, organizations, memberships, roles or permissions;
- it does not authenticate an end user by itself or establish tenant scope;
- it does not make authorization decisions;
- it does not select or configure a concrete secure-storage adapter.

The host owns OAuth client registration, redirect/callback handling, token
endpoint trust, scopes/audience, credential lifecycle, logout/tenant-switch
policy and secure-store adapter configuration. Do not log tokens or raw
credential payloads.

## Public API and dependencies

Import `package:alhambra_identity_oauth/alhambra_identity_oauth.dart`.
The package depends on `alhambra_network`, `alhambra_data` and `meta`;
its manifest declares no Flutter SDK dependency. The secure-store contract is
provided by `alhambra_data`; a Flutter host may select
[`alhambra_data_secure`](../alhambra_data_secure/README.md).

## Verification

Run `dart analyze` and `dart test` from this directory. These tests do not
prove provider registration, redirect handling, production IdP configuration
or a host's authorization boundary.
