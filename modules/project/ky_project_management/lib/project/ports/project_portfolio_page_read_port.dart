import '../models/project_portfolio_record.dart';
import 'project_snapshot_store.dart';

const projectPortfolioSortV1 = 'project-id-nocase-binary-v1';
const projectPortfolioMaximumPageSize = 100;

final class ProjectPortfolioPageQuery {
  ProjectPortfolioPageQuery({
    required this.scope,
    required this.pageSize,
    String? search,
    this.cursor,
  }) : search = (search ?? '').trim().toLowerCase() {
    if (pageSize < 1 || pageSize > projectPortfolioMaximumPageSize) {
      throw RangeError.range(pageSize, 1, projectPortfolioMaximumPageSize, 'pageSize');
    }
    if (cursor != null && cursor!.trim().isEmpty) {
      throw ArgumentError.value(cursor, 'cursor', 'must not be empty');
    }
  }

  final ProjectStorageScope scope;
  final int pageSize;
  final String search;
  final String? cursor;
}

final class ProjectPortfolioCursorClaims {
  const ProjectPortfolioCursorClaims({
    required this.version,
    required this.tenantId,
    required this.workspaceId,
    required this.search,
    required this.sort,
    required this.lastProjectId,
    required this.expiresAt,
  });

  final int version;
  final String tenantId;
  final String workspaceId;
  final String search;
  final String sort;
  final String lastProjectId;
  final DateTime expiresAt;
}

/// Host-owned authenticated codec. Base64/JSON encoding alone is not enough:
/// implementations must authenticate claims and reject tampered tokens.
abstract interface class ProjectPortfolioCursorCodec {
  String encode(ProjectPortfolioCursorClaims claims);
  ProjectPortfolioCursorClaims decode(String token);
}

abstract interface class ProjectPortfolioPageReadPort {
  Future<ProjectPortfolioPage> readPortfolioPage(ProjectPortfolioPageQuery query);
}

final class ProjectPortfolioPage {
  ProjectPortfolioPage({
    required List<ProjectPortfolioRecord> records,
    required this.nextCursor,
  }) : records = List<ProjectPortfolioRecord>.unmodifiable(records);

  final List<ProjectPortfolioRecord> records;
  final String? nextCursor;
  bool get hasMore => nextCursor != null;
}

final class ProjectPortfolioCursorRejected implements Exception {
  const ProjectPortfolioCursorRejected(this.reason);
  final String reason;

  @override
  String toString() => 'Project portfolio cursor rejected: $reason.';
}
