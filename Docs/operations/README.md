# Operations documentation

This directory contains executable operational procedures and support/release runbooks. Repository-wide agent policy for CI and platform evidence lives in [agent guidance](../agent-guidance/operations.md); this directory is for concrete procedures and operational contracts.

## Topics

- CI workflows and architecture gates: see [package architecture guardrails](../PACKAGE_ARCHITECTURE_GUARDRAILS.md) and the workflows under `.github/workflows/`.
- Dart/Flutter SDK support: [Flutter UI SDK compatibility](../FLUTTER_UI_SDK_COMPATIBILITY.md) and [minimum Dart SDK compatibility](../MINIMUM_DART_SDK_COMPATIBILITY.md).
- Secure storage setup and recovery: [configuration policy](../SECURE_STORAGE_CONFIGURATION_POLICY_M10.md) and [recovery policy](../SECURE_STORAGE_RECOVERY_M11.md).
- Plugin installation, backup and recovery: [installation operations](../INSTALLATION_AUDIT_OPERATIONS_AND_MAINTENANCE.md) and [backup verification/disaster recovery](../INSTALLATION_BACKUP_VERIFICATION_AND_DISASTER_RECOVERY.md).

Add a document here when it describes repeatable operational steps, support procedures, release/rollout controls or environment-specific verification. Keep durable architecture contracts in `Docs/architecture/` or `Docs/capabilities/`, and historical implementation evidence in `Docs/migrations/`.
