import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project/ky_project.dart';

void main() {
  group('public Project API', () {
    test('exposes the canonical project identifier', () {
      final id = ProjectId(' project-42 ');

      expect(id.value, 'project-42');
    });

    test('exposes project lifecycle status independently of health', () {
      expect(ProjectStatus.values, contains(ProjectStatus.active));
    });

    test('exposes validated project date ranges', () {
      final range = ProjectDateRange(
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 31),
      );

      expect(range.contains(DateTime(2026, 1, 31)), isTrue);
    });
  });
}
