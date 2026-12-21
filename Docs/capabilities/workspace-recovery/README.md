# Workspace, persistence and recovery

**Owner:** generic workspace capability, persistence adapters and plugin host recovery.

Persistence and recovery guarantees must be stated per concrete adapter.
In-memory implementations are not crash-durable stores.

- [Identity, workspace and recovery ownership M6](../IDENTITY_WORKSPACE_RECOVERY_M6.md) — shared data contracts, concrete adapter boundaries, lifecycle diagnostics, revocation/install recovery, backup and restore ownership.
- [Data contracts package](../../packages/alhambra_data/README.md)
- [Composition persistence and recovery](../../COMPOSITION_PERSISTENCE_AND_RECOVERY.md)
- [Composition schema compatibility](../../COMPOSITION_SCHEMA_COMPATIBILITY.md)
- [Installation crash recovery](../../INSTALLATION_CRASH_RECOVERY_CONFORMANCE.md)
- [Backup and disaster recovery](../../INSTALLATION_BACKUP_VERIFICATION_AND_DISASTER_RECOVERY.md)
- [Secure storage configuration](../../SECURE_STORAGE_CONFIGURATION_POLICY_M10.md)
- [Secure storage recovery](../../SECURE_STORAGE_RECOVERY_M11.md)
- [Recovery archive packages](../../RECOVERY_ARCHIVE_PACKAGES.md)
- [Capability map](../README.md)
