import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_ui/alhambra_ui.dart';

void main() {
  group('AHSearchQuery', () {
    test('provides simple-search defaults', () {
      const query = AHSearchQuery();

      expect(query.text, isEmpty);
      expect(query.hasText, isFalse);
      expect(query.hasFilters, isFalse);
      expect(query.page, 1);
      expect(query.pageSize, 20);
      expect(query.sort, isEmpty);
    });

    test('identifies keyword text after trimming whitespace', () {
      expect(const AHSearchQuery(text: '  ').hasText, isFalse);
      expect(const AHSearchQuery(text: ' invoice ').hasText, isTrue);
    });

    test('copies a query without losing unspecified values', () {
      const query = AHSearchQuery(
        text: 'invoice',
        page: 2,
        pageSize: 50,
        sort: [AHSearchSort(field: 'createdAt')],
      );

      final updated = query.copyWith(page: 3);

      expect(updated.text, 'invoice');
      expect(updated.page, 3);
      expect(updated.pageSize, 50);
      expect(updated.sort.single.field, 'createdAt');
    });
  });

  group('AHSearchFilterGroup', () {
    test('supports nested AND/OR conditions', () {
      const filters = AHSearchFilterGroup(
        operator: AHSearchLogicalOperator.and,
        conditions: [
          AHSearchCondition(
            field: 'status',
            operator: AHSearchOperator.equals,
            value: 'open',
          ),
        ],
        groups: [
          AHSearchFilterGroup(
            operator: AHSearchLogicalOperator.or,
            conditions: [
              AHSearchCondition(
                field: 'total',
                operator: AHSearchOperator.greaterThan,
                value: 100,
              ),
              AHSearchCondition(
                field: 'priority',
                operator: AHSearchOperator.equals,
                value: 'high',
              ),
            ],
          ),
        ],
      );

      expect(filters.isEmpty, isFalse);
      expect(filters.operator, AHSearchLogicalOperator.and);
      expect(filters.groups.single.operator, AHSearchLogicalOperator.or);
      expect(filters.groups.single.conditions, hasLength(2));
    });

    test('recognizes an empty group', () {
      expect(const AHSearchFilterGroup().isEmpty, isTrue);
    });
  });

  test('supports explicit sort direction', () {
    const sort = AHSearchSort(
      field: 'createdAt',
      direction: AHSearchSortDirection.descending,
    );

    expect(sort.direction, AHSearchSortDirection.descending);
  });
}
