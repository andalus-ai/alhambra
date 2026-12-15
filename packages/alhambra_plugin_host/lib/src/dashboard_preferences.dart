import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Identifies one dashboard preference partition.
///
/// [tenantId] is mandatory even for user preferences: a user may belong to
/// multiple tenants, and a preference from one tenant must never leak into
/// another. [scopeId] is the user ID or workspace ID selected by [scope].
@immutable
final class DashboardPreferenceScope {
  DashboardPreferenceScope({
    required this.productId,
    required this.dashboardId,
    required this.tenantId,
    required this.scope,
    required this.scopeId,
  }) {
    for (final entry in <String, String>{
      'productId': productId,
      'dashboardId': dashboardId,
      'tenantId': tenantId,
      'scopeId': scopeId,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, entry.key, 'Must not be empty.');
      }
    }
  }

  final String productId;
  final String dashboardId;
  final String tenantId;
  final DashboardPreferenceScopeType scope;
  final String scopeId;

  @override
  bool operator ==(Object other) =>
      other is DashboardPreferenceScope &&
      other.productId == productId &&
      other.dashboardId == dashboardId &&
      other.tenantId == tenantId &&
      other.scope == scope &&
      other.scopeId == scopeId;

  @override
  int get hashCode =>
      Object.hash(productId, dashboardId, tenantId, scope, scopeId);
}

enum DashboardPreferenceScopeType { user, workspace }

/// User preferences are personal; workspace preferences are shared by members
/// of that workspace. The host decides which scope is active and authorized.
@immutable
final class DashboardLayoutPreference {
  DashboardLayoutPreference({required Iterable<String> sectionIds})
      : sectionIds = List<String>.unmodifiable(sectionIds) {
    if (this.sectionIds.any((id) => id.trim().isEmpty)) {
      throw ArgumentError.value(
        sectionIds,
        'sectionIds',
        'IDs must not be empty.',
      );
    }
    if (this.sectionIds.toSet().length != this.sectionIds.length) {
      throw ArgumentError.value(
        sectionIds,
        'sectionIds',
        'IDs must be unique.',
      );
    }
  }

  /// Ordered section IDs only. Widget state, query results and permissions
  /// are deliberately not part of a layout preference.
  final List<String> sectionIds;

  @override
  bool operator ==(Object other) =>
      other is DashboardLayoutPreference &&
      listEquals(other.sectionIds, sectionIds);

  @override
  int get hashCode => Object.hashAll(sectionIds);
}

/// A stored layout plus an opaque optimistic-concurrency revision.
@immutable
final class DashboardPreferenceSnapshot {
  const DashboardPreferenceSnapshot({
    required this.preference,
    required this.revision,
    required this.schemaVersion,
  });

  final DashboardLayoutPreference preference;
  final String revision;
  final int schemaVersion;
}

sealed class DashboardPreferenceWriteResult {
  const DashboardPreferenceWriteResult();
}

final class DashboardPreferenceWriteSuccess
    extends DashboardPreferenceWriteResult {
  const DashboardPreferenceWriteSuccess(this.snapshot);
  final DashboardPreferenceSnapshot snapshot;
}

final class DashboardPreferenceWriteConflict
    extends DashboardPreferenceWriteResult {
  const DashboardPreferenceWriteConflict(this.current);
  final DashboardPreferenceSnapshot? current;
}

/// Host persistence port. Implementations must atomically compare the current
/// revision and write the new value; a null expected revision means create-only.
abstract interface class DashboardPreferenceStore {
  Future<DashboardPreferenceSnapshot?> load(DashboardPreferenceScope scope);

  Future<DashboardPreferenceWriteResult> save(
    DashboardPreferenceScope scope, {
    required DashboardLayoutPreference preference,
    required String? expectedRevision,
  });
}

/// Pure JSON envelope codec with an explicit schema version and migration
/// chain. Storage adapters own durability and revision generation.
final class DashboardPreferenceCodec {
  DashboardPreferenceCodec({
    required Map<int, DashboardPreferenceMigration> migrations,
    this.currentSchemaVersion = 1,
  }) : _migrations = Map.unmodifiable(migrations) {
    if (currentSchemaVersion < 1) {
      throw ArgumentError.value(currentSchemaVersion, 'currentSchemaVersion');
    }
    for (final version in _migrations.keys) {
      if (version < 0 || version >= currentSchemaVersion) {
        throw ArgumentError.value(version, 'migrations',
            'Migration keys must be source schema versions.');
      }
    }
  }

  final int currentSchemaVersion;
  final Map<int, DashboardPreferenceMigration> _migrations;

  String encode(DashboardLayoutPreference preference) => jsonEncode({
        'schemaVersion': currentSchemaVersion,
        'sectionIds': preference.sectionIds,
      });

  DashboardLayoutPreference decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Dashboard preference must be a JSON object.',
      );
    }
    var envelope = Map<String, Object?>.from(decoded);
    final rawVersion = envelope['schemaVersion'];
    if (rawVersion is! int || rawVersion < 0) {
      throw const FormatException('Missing or invalid schemaVersion.');
    }
    if (rawVersion > currentSchemaVersion) {
      throw FormatException(
        'Unsupported future dashboard preference schema: $rawVersion.',
      );
    }

    var version = rawVersion;
    while (version < currentSchemaVersion) {
      final migration = _migrations[version];
      if (migration == null) {
        throw FormatException('No migration registered from schema $version.');
      }
      envelope = Map<String, Object?>.from(migration(envelope));
      final nextVersion = envelope['schemaVersion'];
      if (nextVersion is! int || nextVersion != version + 1) {
        throw FormatException(
          'Migration from schema $version must produce schema ${version + 1}.',
        );
      }
      version = nextVersion;
    }

    final ids = envelope['sectionIds'];
    if (ids is! List || ids.any((id) => id is! String)) {
      throw const FormatException('sectionIds must be a list of strings.');
    }
    try {
      return DashboardLayoutPreference(sectionIds: ids.cast<String>());
    } on ArgumentError catch (error) {
      throw FormatException('Invalid dashboard section IDs: $error');
    }
  }
}

/// Converts exactly one schema version to the next. Migrations must be pure,
/// deterministic and must not access storage or host identity.
typedef DashboardPreferenceMigration = Map<String, Object?> Function(
  Map<String, Object?> previous,
);

/// Reference implementation for tests and ephemeral hosts only.
///
/// A production adapter must provide durable atomic compare-and-set semantics;
/// this in-memory implementation is neither cross-process nor crash durable.
final class InMemoryDashboardPreferenceStore
    implements DashboardPreferenceStore {
  final Map<DashboardPreferenceScope, DashboardPreferenceSnapshot> _values = {};
  int _nextRevision = 0;

  @override
  Future<DashboardPreferenceSnapshot?> load(
    DashboardPreferenceScope scope,
  ) async =>
      _values[scope];

  @override
  Future<DashboardPreferenceWriteResult> save(
    DashboardPreferenceScope scope, {
    required DashboardLayoutPreference preference,
    required String? expectedRevision,
  }) async {
    final current = _values[scope];
    if (current?.revision != expectedRevision) {
      return DashboardPreferenceWriteConflict(current);
    }
    final snapshot = DashboardPreferenceSnapshot(
      preference: preference,
      revision: 'memory-${++_nextRevision}',
      schemaVersion: 1,
    );
    _values[scope] = snapshot;
    return DashboardPreferenceWriteSuccess(snapshot);
  }
}
