/// PostgreSQL persistence for plugin revocation execution, journal and outbox.
library alhambra_plugin_revocation_postgres;

export 'src/postgres_plugin_revocation_store.dart';

export 'src/postgres_plugin_revocation_access_audit_store.dart';
export 'src/postgres_plugin_revocation_access_audit_archive_restore_target.dart';
