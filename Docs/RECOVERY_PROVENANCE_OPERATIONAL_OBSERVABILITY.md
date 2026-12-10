# Recovery Provenance Operational Observability

## Read-only timeline queries

`PluginRecoveryProvenanceQueryService` filters the append-only provenance
stream by package, deployment, actor, signer key, action, time range, and
exclusive sequence cursor. Results are ordered newest-first and use a
sequence-based continuation cursor. The service is read-only; a host adapter
may implement equivalent database-native filtering and keyset pagination for
large histories.

The query contract supports an optional database-native page capability.
Persistent adapters can apply filters, exclusive sequence cursors, and a
snapshot watermark in storage, returning at most page-size plus one rows.
The first page captures the current head sequence; callers pass the returned
watermark with every continuation query so later appends cannot enter an
existing traversal. The in-memory/reference fallback preserves the same
watermark semantics but still reads and filters the full event list.

A continuation cursor is the exclusive sequence immediately below the last
returned event. It is not an authorization token: hosts must bind externally
exposed cursors and snapshot watermarks to the authenticated tenant and query
scope. Adapters should index common filter combinations where justified by
their workload; Alhambra does not prescribe a database or index layout.

## Audit snapshots and incident classification

`PluginRecoveryProvenanceAuditReporter` combines:
- full provenance-chain verification;
- external anchor verification and current/stale status;
- historical signing-key assessment for each signed event;
- event/signature counts and latest chain position;
- classified warning and critical incidents.

A stale but valid anchor is a warning, not a chain-integrity failure.
Missing anchors are reported separately from invalid anchors. Key revocation
after signing is distinguished from a key that was already revoked at signing
time. Incident severity is a neutral default classification, not a host
security policy or authorization decision.

The report is a point-in-time collection, not an atomic multi-store snapshot.
Its provenance events, anchor history, and signing-key history can advance
independently while a report is generated. The page-query watermark stabilizes
only a timeline traversal; it must not be interpreted as a cross-store
consistency guarantee. Hosts requiring a coherent audit cut must coordinate
store-specific watermarks or use a host-owned transaction/snapshot provider
that captures the three histories under a documented consistency boundary.

## Portable audit export

`PluginRecoveryProvenanceAuditReportCodec` exports a versioned JSON snapshot
containing verification summaries, key assessments, and incident records. It
does not export private keys, signatures' secret material, or raw package
contents. The report is not itself signed. Hosts should sign or externally
anchor exported reports when authenticity and tamper evidence are required.

## Security boundaries

- Query APIs do not provide authorization, tenant scoping, or access control.
- Audit generation is read-only and does not repair, append, revoke, or delete.
- Hosts supply durable stores, cryptographic providers, trust policy, and
  cross-store consistency guarantees.
- Incident classification is advisory; host policy determines response.
- The report codec is an interchange representation, not a canonical
  cryptographic format.
