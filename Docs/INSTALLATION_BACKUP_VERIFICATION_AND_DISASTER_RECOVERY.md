# Installation Backup Verification and Disaster Recovery

This document defines the backup evidence and recovery-drill contracts for
transactional plugin installation. It extends the installation crash-recovery
conformance and audit operations/maintenance guidance.

## Ownership boundaries

Alhambra defines the backup inventory, consistency checks, artifact-verification
orchestration and isolated-restore result contracts. The host owns:

- creation and scheduling of backups;
- database online-backup/checkpoint coordination;
- filesystem snapshots and installed-plugin record exports;
- archive object retrieval, encryption, signatures, digest implementation and
  key management;
- isolated restore infrastructure and environment cleanup;
- RPO/RTO policy, alerting, evidence retention and production cutover.

The framework does not claim that a manifest alone is a backup, nor does it
provide a universal cross-database/filesystem transaction.

## Required backup components

A complete plugin-installation recovery point inventories three coordinated
stateful components:

1. **Journal database** — current operation projections, append-only audit
   events, approval/fencing metadata and archive catalog/restore ledger.
2. **Installed-plugin records** — installed versions, content identities,
   installation paths and operation ownership.
3. **Plugin filesystem** — promoted plugin trees and any filesystem ownership
   evidence needed by the host's recovery process.

The manifest also permits audit archive objects and host configuration to be
listed. Those components may have independent lifecycles and are not
automatically treated as part of the same mutable snapshot.

Each required stateful component must carry the same non-empty
consistencyGroupId. The group is the host's assertion that all three
components were captured as one coordinated recovery point. Alhambra detects
missing required component kinds and mismatched groups; it cannot independently
prove that a host's snapshot procedure was atomic.

A manifest records component identity, opaque object reference, capture time,
byte length, digest algorithm, digest and whether the component is required.
Do not put credentials, signing keys or raw filesystem paths in the manifest.
Use immutable object references or version IDs so later writes cannot silently
change the bytes represented by a backup.

## Verification

PluginInstallBackupVerificationService performs deterministic orchestration
over the host's PluginInstallBackupArtifactVerifier:

- validate the manifest's required component inventory and consistency group;
- ask the host verifier to inspect every listed component;
- require positive readability and digest-match evidence for a passed check;
- reject mismatched component IDs returned by an adapter;
- preserve failed, unavailable and skipped results rather than converting
  missing evidence into success.

The resulting status has these meanings:

| Status | Meaning |
| --- | --- |
| verified | All required stateful components are present and every listed component check passed. |
| incomplete | Required evidence is unavailable, optional components have a problem, or the manifest's consistency group is invalid. |
| failed | A required component check failed, including a digest/readability mismatch. |
| unsupported | Reserved for host-level workflows that cannot perform verification at all. |

A host verifier must calculate the digest over the exact immutable object
version referenced by the manifest, using the declared algorithm and encoding.
It must verify signatures/authenticity separately where required; a matching
digest alone does not establish publisher identity or trusted provenance.
Never report passed unless the object is readable and the digest comparison
was actually performed.

## Isolated restore drills

A restore drill must use a target explicitly marked as isolated. The target
must not share writable production database files, plugin directories, live
registrations, mutable credentials or external side-effect channels with
production.

PluginInstallBackupRestoreProbe implementations must:

1. reject targets that are not isolated;
2. retrieve the exact component versions referenced by the manifest;
3. verify artifact readability and digests before applying them;
4. restore the journal, installed-plugin records and filesystem into the
   isolated target;
5. run schema, audit, fencing, installed-record and filesystem consistency
   checks;
6. report whether production state was modified (the expected value is
   false);
7. clean up the isolated target according to host policy and retain evidence.

The restore report records the backup ID, target ID, outcome, start/completion
times and findings. Restore duration is derived from those timestamps. A
successful archive-audit restoration alone is not a successful environment
restore: the current operational projections, installed-plugin records,
filesystem and fencing state must also be mutually consistent.

A failed or partially completed drill must not be reported as
restoredAndVerified. If production state was modified, the drill is a
critical isolation failure regardless of whether the isolated restore itself
appeared successful.

## Recovery objectives

RPO and RTO are host-defined objectives, not framework guarantees:

- **RPO** is the maximum acceptable age of the newest verified recovery point
  at the time of failure.
- **RTO** is the maximum acceptable elapsed time from restore start until the
  isolated environment passes its required consistency checks.

PluginInstallRecoveryObjectives holds optional policy values.
PluginInstallRecoveryObjectiveAssessment holds observed recovery-point age,
observed restore duration and explicit objective outcomes. Null measurements
or null objective outcomes mean unknown/not assessed, never success.

Hosts should alert when no recent verified backup exists, a verification
fails, an isolated restore drill exceeds RTO, the newest recovery point exceeds
RPO, or the most recent drill is older than the organization's required test
cadence.

## Operational evidence and security

Retain, at minimum:

- backup ID and immutable manifest version;
- consistency-group ID and capture timestamps;
- component IDs, byte lengths, digest algorithm and verification outcomes;
- verifier identity/version and verification timestamps;
- restore target identity, isolation assertion and restore outcome;
- observed RPO/RTO measurements and objective assessment;
- operator approval and incident/change references where required.

Keep high-cardinality IDs in structured logs/traces rather than metric labels.
Do not log credentials, private keys, archive payloads, package contents or
sensitive filesystem paths. Restrict manifest and restore evidence access
according to the host's operational security policy.

## Conformance tests

The API package tests cover manifest validation, required component inventory,
consistency-group mismatches, positive digest/readability evidence, failed and
unavailable artifact outcomes, and restore-duration/objective validation.

Host adapters should additionally test:

- interrupted and partially uploaded backup sets;
- stale or mutable object references;
- digest mismatch, signature failure and unreadable objects;
- mixed snapshots across journal, installed records and filesystem;
- restore into a clean isolated target;
- interrupted restore and safe retry/cleanup;
- production-write isolation and forbidden external side effects;
- restored fencing behavior and stale-worker rejection;
- RPO/RTO reporting when measurements or objectives are absent.
