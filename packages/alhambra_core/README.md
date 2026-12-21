# alhambra_core

The lightweight Dart foundation for Alhambra: reusable identifiers, result/error
contracts, resource metadata, lifecycle state, pagination, filtering, sorting,
commands, queries, domain events, metadata and versioning.

## Ownership

- Owns infrastructure-independent primitives and contracts shared by
  capabilities and adapters.
- Does not own Flutter presentation, application shells, plugin lifecycle,
  persistence engines, transport clients, tenant authorization or product
  workflows.
- Keep domain-specific models in the capability that owns their meaning.
  Promote a primitive here only when its semantics are stable and genuinely
  shared.

## Public API

Import package:alhambra_core/alhambra_core.dart. The public barrel exports
identifier, result/error, resource, lifecycle, pagination, filtering, sorting,
command/query, event, metadata and versioning contracts.

The manifest declares Dart SDK >=3.0.0 <4.0.0, version 0.1.0, and meta as its
only runtime dependency. It has no Flutter SDK dependency.

## Verification

The package has one focused test entrypoint: test/alhambra_core_test.dart.
It exercises identifiers, results, resource metadata, generic metadata,
pagination, filters, sorting, commands, queries, domain events and version
ordering.

Run from this directory:

    dart format --output=none --set-exit-if-changed .
    dart analyze
    dart test

Test-file presence documents intended coverage, not a test run or downstream
compatibility guarantee.

## Dependency rule

Keep this package at the bottom of the framework dependency graph. Do not add
Flutter, database, network, plugin-runtime or vertical capability dependencies
to solve a consumer-specific problem. Add a separate adapter or capability
package when infrastructure or domain ownership is required.
