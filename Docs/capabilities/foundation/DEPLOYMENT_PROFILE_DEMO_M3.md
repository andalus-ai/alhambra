# Deployment profile demo implementation M3

**Status:** Implemented in the transitional Flutter host; review and CI evidence pending.  
**Owner:** Application host for bootstrap/storage; domain plugins own their fixtures and schemas.

## Scope

M3 adds a domain-neutral synthetic baseline to `alhambra_app`. It does not
create demo-only screens, replace canonical repositories or introduce another
plugin lifecycle. The baseline includes organization, users, products and an
order; these are generic demo records, not canonical Commerce, Finance or
Identity aggregates.

## Isolation and bootstrap

- Demo uses `alhambra/demo/<edition>`; development retains its existing path.
- Fixtures live in a dedicated `alhambra_demo_data` Hive box.
- Seeding completes before provider/plugin composition.
- The host attests `data.sample` and `data.demo_reset` only after seed and
  reset service setup succeed.
- Production credentials and production integrations remain forbidden.
- Preferences, sessions and chat history are also isolated in the demo
  profile's directory.

## Seed and reset

Stable fixture IDs and a versioned manifest make seeding deterministic.
Completed seeds are preserved across ordinary restarts. An interrupted
initial seed without a manifest is rebuilt on the next launch. A newer schema
fails closed instead of being downgraded.

Reset clears only the dedicated demo-data box and reseeds it. It does not
delete the Hive database, preferences, sessions, chat history, development
data or external backend data. The service is injected through
`demoDataServiceProvider` only in the demo profile.

Fixture identities and contact addresses are synthetic; `.invalid` addresses
are deliberately non-routable. No credentials or production integration
settings are included.

## Boundaries and verification

This baseline does not claim every vertical plugin has demo data or that a
complete end-to-end business scenario is available. Future plugin fixture
contributors must declare their own namespace, stable IDs, schema version and
reset semantics, and must never clear shared storage or contact production
endpoints.

Focused tests cover seed, restart idempotency, reset, interrupted-seed
recovery and forward-schema rejection. A green host CI run is required before
this milestone is considered validated.
