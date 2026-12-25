import 'package:flutter/foundation.dart';

/// Logical operator used to combine conditions in an advanced search group.
enum AHSearchLogicalOperator { and, or }

/// Comparison supported by a search condition.
///
/// Backends may support only a subset. Consumers are responsible for validating
/// and translating these operators into their search provider's query language.
enum AHSearchOperator {
  equals,
  notEquals,
  contains,
  startsWith,
  endsWith,
  greaterThan,
  greaterThanOrEqual,
  lessThan,
  lessThanOrEqual,
  inList,
  notInList,
  isEmpty,
  isNotEmpty,
  between,
}

/// One field comparison in an advanced search expression.
@immutable
class AHSearchCondition {
  const AHSearchCondition({
    required this.field,
    required this.operator,
    this.value,
    this.secondValue,
  }) : assert(field != '');

  /// Stable field key understood by the consuming capability.
  final String field;

  final AHSearchOperator operator;

  /// Value is intentionally backend-neutral; the host validates its type.
  final Object? value;

  /// Optional upper bound for [AHSearchOperator.between].
  final Object? secondValue;
}

/// A recursively composable group of search conditions.
@immutable
class AHSearchFilterGroup {
  const AHSearchFilterGroup({
    this.operator = AHSearchLogicalOperator.and,
    this.conditions = const [],
    this.groups = const [],
  });

  final AHSearchLogicalOperator operator;
  final List<AHSearchCondition> conditions;
  final List<AHSearchFilterGroup> groups;

  bool get isEmpty => conditions.isEmpty && groups.isEmpty;
}

/// Sort direction for a search result set.
enum AHSearchSortDirection { ascending, descending }

/// A sort instruction using a capability-owned field key.
@immutable
class AHSearchSort {
  const AHSearchSort({
    required this.field,
    this.direction = AHSearchSortDirection.ascending,
  }) : assert(field != '');

  final String field;
  final AHSearchSortDirection direction;
}

/// Immutable, backend-neutral description of a search request.
///
/// This is a presentation/application boundary value, not a query language.
/// The consuming application validates fields and translates this value into
/// its own backend request. Pagination is one-based.
@immutable
class AHSearchQuery {
  const AHSearchQuery({
    this.text = '',
    this.filters = const AHSearchFilterGroup(),
    this.sort = const [],
    this.page = 1,
    this.pageSize = 20,
  }) : assert(page >= 1),
       assert(pageSize >= 1);

  final String text;
  final AHSearchFilterGroup filters;
  final List<AHSearchSort> sort;
  final int page;
  final int pageSize;

  bool get hasText => text.trim().isNotEmpty;
  bool get hasFilters => !filters.isEmpty;

  AHSearchQuery copyWith({
    String? text,
    AHSearchFilterGroup? filters,
    List<AHSearchSort>? sort,
    int? page,
    int? pageSize,
  }) {
    return AHSearchQuery(
      text: text ?? this.text,
      filters: filters ?? this.filters,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }
}
