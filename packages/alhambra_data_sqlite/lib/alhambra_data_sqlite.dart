/// alhambra_data_sqlite
///
/// SQLite (sqlite3) implementation of alhambra_data storage contracts.
/// Pure Dart — no Flutter, no code generation.
///
/// Provides:
/// - [Sqlite3Database] — implements [Database] and [DatabaseTransaction]
/// - [Sqlite3OfflineQueue] — implements [OfflineQueue]
/// - [Sqlite3LocalStore] — implements [LocalStore]
/// - [Sqlite3LocalRecordStore] — local record persistence
/// - [Sqlite3Cache] — durable [PartitionedCache] implementation
library alhambra_data_sqlite;

export 'src/sqlite3_cache.dart';
export 'src/sqlite3_database.dart';
export 'src/sqlite3_local_record_store.dart';
export 'src/sqlite3_local_store.dart';
export 'src/sqlite3_offline_queue.dart';
