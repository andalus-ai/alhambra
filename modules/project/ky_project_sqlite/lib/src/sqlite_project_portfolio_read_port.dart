import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_project_management/ky_project_management.dart';

const _table = 'alhambra_project_portfolio';

/// SQLite-backed Project portfolio query adapter.
///
/// The host owns the [Database] lifecycle and must authorize requests before
/// exposing this adapter. Every read includes tenant and workspace predicates
/// in SQL; returned scope identity is projected from persisted columns.
final class SqliteProjectPortfolioReadPort
    implements ProjectPortfolioReadPort, ProjectPortfolioPageReadPort {
  SqliteProjectPortfolioReadPort(
    this._database, {
    ProjectPortfolioCursorCodec? cursorCodec,
    DateTime Function()? clock,
    Duration cursorLifetime = const Duration(minutes: 15),
  }) : _cursorCodec = cursorCodec,
       _clock = clock ?? DateTime.now,
       _cursorLifetime = cursorLifetime {
    if (cursorLifetime <= Duration.zero) {
      throw ArgumentError.value(cursorLifetime, 'cursorLifetime', 'must be positive');
    }
  }

  final Database _database;
  final ProjectPortfolioCursorCodec? _cursorCodec;
  final DateTime Function() _clock;
  final Duration _cursorLifetime;

  /// Creates the adapter-owned table and indexes.
  ///
  /// Call only after the host opens the database and from its schema migration
  /// orchestration. This method does not open, close, encrypt or back up it.
  Future<void> initialize() async {
    await _database.transaction((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS $_table (
          tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
          workspace_id TEXT NOT NULL CHECK (length(trim(workspace_id)) > 0),
          project_id TEXT NOT NULL CHECK (length(trim(project_id)) > 0),
          payload_json TEXT NOT NULL,
          PRIMARY KEY (tenant_id, workspace_id, project_id)
        )
      ''');
      await tx.execute('''
        CREATE INDEX IF NOT EXISTS idx_alhambra_project_portfolio_order
        ON $_table (tenant_id, workspace_id, project_id)
      ''');
    });
  }

  /// Inserts or replaces a record within the explicitly supplied trusted scope.
  ///
  /// This is a persistence primitive, not an authorization decision or a
  /// Project command API. The host must authorize writes before calling it.
  Future<void> saveRecord({
    required ProjectStorageScope scope,
    required ProjectPortfolioRecord record,
  }) async {
    _requireScopeValue(scope.tenantId, 'tenantId');
    _requireScopeValue(scope.workspaceId, 'workspaceId');
    final projectId = record.id.trim();
    if (projectId.isEmpty) {
      throw ArgumentError.value(record.id, 'record.id', 'must not be empty');
    }
    if (record.tenantId?.trim() != scope.tenantId ||
        record.workspaceId?.trim() != scope.workspaceId) {
      throw ProjectPortfolioScopeRejected('save');
    }

    await _database.execute(
      '''
      INSERT INTO $_table (tenant_id, workspace_id, project_id, payload_json)
      VALUES (:tenant, :workspace, :project, :payload)
      ON CONFLICT (tenant_id, workspace_id, project_id)
      DO UPDATE SET payload_json = excluded.payload_json
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'workspace': scope.workspaceId,
        'project': projectId,
        'payload': jsonEncode(_encodeRecord(record)),
      },
    );
  }

  /// Deletes only the record addressed by the exact tenant/workspace scope.
  ///
  /// This is a persistence primitive. The host must authorize writes.
  Future<void> deleteProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async {
    final normalizedId = projectId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be empty');
    }
    await _database.execute(
      'DELETE FROM $_table WHERE tenant_id = :tenant AND workspace_id = :workspace AND project_id = :project',
      parameters: {
        'tenant': scope.tenantId,
        'workspace': scope.workspaceId,
        'project': normalizedId,
      },
    );
  }

  @override
  Future<ProjectPortfolioPage> readPortfolioPage(
    ProjectPortfolioPageQuery query,
  ) async {
    final codec = _cursorCodec;
    if (codec == null) {
      throw StateError('Paged reads require a host-authenticated cursor codec.');
    }
    final scope = query.scope;
    ProjectPortfolioCursorClaims? claims;
    if (query.cursor != null) {
      try {
        claims = codec.decode(query.cursor!);
      } on Object {
        throw const ProjectPortfolioCursorRejected('invalid token');
      }
      if (claims.version != 1 ||
          claims.tenantId != scope.tenantId ||
          claims.workspaceId != scope.workspaceId ||
          claims.search != query.search ||
          claims.sort != projectPortfolioSortV1 ||
          claims.lastProjectId.trim().isEmpty ||
          !claims.expiresAt.isAfter(_clock().toUtc())) {
        throw const ProjectPortfolioCursorRejected('claims do not match this request');
      }
    }

    final parameters = <String, Object?>{
      'tenant': scope.tenantId,
      'workspace': scope.workspaceId,
      'limit': query.pageSize + 1,
    };
    final filter = query.search.isEmpty
        ? ''
        : " AND (instr(lower(json_extract(payload_json, '$.name')), :search) > 0"
          " OR instr(lower(json_extract(payload_json, '$.summary')), :search) > 0)";
    if (query.search.isNotEmpty) parameters['search'] = query.search;

    final afterCursor = claims == null
        ? ''
        : ' AND (project_id COLLATE NOCASE > :last_id COLLATE NOCASE'
          ' OR (project_id COLLATE NOCASE = :last_id COLLATE NOCASE'
          ' AND project_id COLLATE BINARY > :last_id COLLATE BINARY))';
    if (claims != null) parameters['last_id'] = claims.lastProjectId;

    final rows = await _database.query(
      '''
      SELECT tenant_id, workspace_id, project_id, payload_json
      FROM $_table
      WHERE tenant_id = :tenant AND workspace_id = :workspace$filter$afterCursor
      ORDER BY project_id COLLATE NOCASE ASC, project_id COLLATE BINARY ASC
      LIMIT :limit
      ''',
      parameters: parameters,
    );
    final hasMore = rows.length > query.pageSize;
    final selected = hasMore ? rows.take(query.pageSize).toList() : rows;
    final records = selected.map(_decodeRow).toList(growable: false);
    final nextCursor = hasMore && records.isNotEmpty
        ? codec.encode(ProjectPortfolioCursorClaims(
            version: 1,
            tenantId: scope.tenantId,
            workspaceId: scope.workspaceId,
            search: query.search,
            sort: projectPortfolioSortV1,
            lastProjectId: records.last.id,
            expiresAt: _clock().toUtc().add(_cursorLifetime),
          ))
        : null;
    return ProjectPortfolioPage(records: records, nextCursor: nextCursor);
  }

  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  }) async {
    final rows = await _database.query(
      '''
      SELECT tenant_id, workspace_id, project_id, payload_json
      FROM $_table
      WHERE tenant_id = :tenant AND workspace_id = :workspace
      ORDER BY project_id COLLATE NOCASE ASC, project_id ASC
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'workspace': scope.workspaceId,
      },
    );
    return List<ProjectPortfolioRecord>.unmodifiable(
      rows.map(_decodeRow),
    );
  }

  @override
  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async {
    final normalizedId = projectId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be empty');
    }
    final rows = await _database.query(
      '''
      SELECT tenant_id, workspace_id, project_id, payload_json
      FROM $_table
      WHERE tenant_id = :tenant
        AND workspace_id = :workspace
        AND project_id = :project
      LIMIT 1
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'workspace': scope.workspaceId,
        'project': normalizedId,
      },
    );
    return rows.isEmpty ? null : _decodeRow(rows.single);
  }

  static ProjectPortfolioRecord _decodeRow(Map<String, Object?> row) {
    final tenantId = _requiredString(row, 'tenant_id');
    final workspaceId = _requiredString(row, 'workspace_id');
    final projectId = _requiredString(row, 'project_id');
    final payloadRaw = _requiredString(row, 'payload_json');
    final decoded = jsonDecode(payloadRaw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Project portfolio payload must be an object.');
    }
    final payload = decoded;
    return ProjectPortfolioRecord(
      id: projectId,
      tenantId: tenantId,
      workspaceId: workspaceId,
      name: _string(payload, 'name'),
      owner: _string(payload, 'owner'),
      client: _string(payload, 'client'),
      businessDomain: _string(payload, 'businessDomain'),
      summary: _string(payload, 'summary'),
      sponsor: _string(payload, 'sponsor'),
      startDate: DateTime.parse(_string(payload, 'startDate')),
      endDate: DateTime.parse(_string(payload, 'endDate')),
      progress: _number(payload, 'progress'),
      budgetUsed: _number(payload, 'budgetUsed'),
      health: ProjectHealth.values.byName(_string(payload, 'health')),
      milestones: _list(payload, 'milestones').map((value) {
        final item = _object(value, 'milestone');
        return ProjectMilestone(
          label: _string(item, 'label'),
          dueDate: DateTime.parse(_string(item, 'dueDate')),
          isComplete: _boolean(item, 'isComplete'),
        );
      }).toList(growable: false),
      risks: _list(payload, 'risks').map((value) {
        final item = _object(value, 'risk');
        return ProjectDeliveryRisk(
          title: _string(item, 'title'),
          detail: _string(item, 'detail'),
          severity: ProjectHealth.values.byName(_string(item, 'severity')),
        );
      }).toList(growable: false),
      team: _list(payload, 'team').map((value) {
        final item = _object(value, 'team member');
        return ProjectTeamMember(
          name: _string(item, 'name'),
          role: _string(item, 'role'),
          allocation: _number(item, 'allocation'),
        );
      }).toList(growable: false),
      timelineTaskIds: _list(payload, 'timelineTaskIds')
          .map((value) => value as String)
          .toList(growable: false),
      customAttributes: _list(payload, 'customAttributes').map((value) {
        final item = _object(value, 'custom attribute');
        return ProjectCustomAttribute(
          key: _string(item, 'key'),
          label: _string(item, 'label'),
          type: ProjectCustomAttributeType.values.byName(
            _string(item, 'type'),
          ),
          value: _string(item, 'value'),
          unit: _string(item, 'unit'),
          options: _list(item, 'options').map((option) => option as String).toList(growable: false),
          isPinned: _boolean(item, 'isPinned'),
        );
      }).toList(growable: false),
    );
  }

  static Map<String, Object?> _encodeRecord(ProjectPortfolioRecord record) => {
    'name': record.name,
    'owner': record.owner,
    'client': record.client,
    'businessDomain': record.businessDomain,
    'summary': record.summary,
    'sponsor': record.sponsor,
    'startDate': record.startDate.toIso8601String(),
    'endDate': record.endDate.toIso8601String(),
    'progress': record.progress,
    'budgetUsed': record.budgetUsed,
    'health': record.health.name,
    'milestones': record.milestones.map((item) => {
      'label': item.label,
      'dueDate': item.dueDate.toIso8601String(),
      'isComplete': item.isComplete,
    }).toList(growable: false),
    'risks': record.risks.map((item) => {
      'title': item.title,
      'detail': item.detail,
      'severity': item.severity.name,
    }).toList(growable: false),
    'team': record.team.map((item) => {
      'name': item.name,
      'role': item.role,
      'allocation': item.allocation,
    }).toList(growable: false),
    'timelineTaskIds': record.timelineTaskIds,
    'customAttributes': record.customAttributes.map((item) => {
      'key': item.key,
      'label': item.label,
      'type': item.type.name,
      'value': item.value,
      'unit': item.unit,
      'options': item.options,
      'isPinned': item.isPinned,
    }).toList(growable: false),
  };

  static String _requiredString(Map<String, Object?> row, String key) {
    final value = row[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Invalid Project portfolio column: $key.');
    }
    return value;
  }

  static String _string(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! String) throw FormatException('Invalid Project field: $key.');
    return result;
  }

  static double _number(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! num) throw FormatException('Invalid Project field: $key.');
    return result.toDouble();
  }

  static bool _boolean(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! bool) throw FormatException('Invalid Project field: $key.');
    return result;
  }

  static List<dynamic> _list(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! List) throw FormatException('Invalid Project field: $key.');
    return result;
  }

  static Map<String, dynamic> _object(Object? value, String field) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('Invalid Project $field payload.');
    }
    return value;
  }

  static void _requireScopeValue(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'must not be empty');
    }
  }
}
