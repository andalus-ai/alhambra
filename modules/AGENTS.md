

## Layout collaboration host selection (M53)

- Treat `modules/fnb/ky_restaurant` as the canonical Restaurant spatial-domain owner; do not assume it is the durable application host.
- Treat `modules/fnb/restaurant` as a legacy Kaysir route/preferences composition until a real spatial save path is demonstrated. Workspace preference persistence is not layout persistence.
- Before an adapter, trace the deployed host's trusted actor/tenant authorization, spatial save command, document/revision store, asset repository, transaction/migration owner, durable lease/idempotency records and event/outbox relay.
- Reuse `alhambra_data` SQLite/sqflite primitives only through a host-owned repository whose real concurrency and rollback guarantees are tested. Do not infer tenant enforcement from tenant-context types or reuse POS/plugin outbox records.
- If the host implementation is outside this repository, require its actual source/repository and integration evidence before claiming production readiness. Stop at an explicit audit decision rather than inventing a host or schema.
- See `modules/digit/docs/LAYOUT_COLLABORATION_HOST_SELECTION_M53.md` for the ownership trace and M54 acceptance gate.
