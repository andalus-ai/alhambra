/// Compatibility facade for the former timeline-state library.
///
/// New code should import focused workspace state or the stable package API.
/// Local task mutation APIs re-exported here are in-memory compatibility only;
/// they are not a source of truth and do not persist host schedule changes.
export 'gantt_workspace_state.dart';
export 'gantt_legacy_task_store.dart';
