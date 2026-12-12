import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_core/ky_project_core.dart';

void main() {
  group('ProjectId', () {
    test('normalizes surrounding whitespace and compares by value', () {
      expect(ProjectId(' project-1 '), ProjectId('project-1'));
      expect(ProjectId('project-1').hashCode, ProjectId('project-1').hashCode);
    });
    test('rejects empty identifiers', () {
      expect(() => ProjectId('  '), throwsArgumentError);
    });
  });
  group('ProjectReference', () {
    test('retains stable identifier and display hint', () {
      final reference = ProjectReference(id: ProjectId('project-1'), displayName: 'Bridge renewal');
      expect(reference.id.value, 'project-1');
      expect(reference.displayName, 'Bridge renewal');
    });
  });
  group('ProjectDateRange', () {
    final start = DateTime.utc(2026, 1, 10);
    final end = DateTime.utc(2026, 1, 15);
    test('accepts same-day and forward ranges', () {
      expect(ProjectDateRange(start: start, end: start).elapsedDays, 0);
      expect(ProjectDateRange(start: start, end: end).elapsedDays, 5);
    });
    test('uses calendar dates and ignores time-of-day', () {
      final range = ProjectDateRange(
        start: DateTime(2026, 1, 10, 23, 59),
        end: DateTime(2026, 1, 15, 0, 1),
      );
      expect(range.elapsedDays, 5);
      expect(range.contains(DateTime(2026, 1, 15, 23, 59)), isTrue);
    });
    test('rejects an end before the start date', () {
      expect(() => ProjectDateRange(start: end, end: start), throwsArgumentError);
    });
    test('contains both endpoints', () {
      final range = ProjectDateRange(start: start, end: end);
      expect(range.contains(start), isTrue);
      expect(range.contains(end), isTrue);
      expect(range.contains(DateTime.utc(2026, 1, 16)), isFalse);
    });
  });
  group('ProjectMemberReference', () {
    test('normalizes principal identifiers and compares by value', () {
      final first = ProjectMemberReference(
        principalId: ' principal-42 ',
        role: 'Project Manager',
        allocationPercent: 75,
      );
      final second = ProjectMemberReference(
        principalId: 'principal-42',
        role: 'Project Manager',
        allocationPercent: 75,
      );
      expect(first.principalId, 'principal-42');
      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
    test('distinguishes different project participation metadata', () {
      expect(
        ProjectMemberReference(principalId: 'principal-42', role: 'Lead'),
        isNot(ProjectMemberReference(principalId: 'principal-42', role: 'Reviewer')),
      );
    });
    test('rejects invalid principal identifiers and allocations', () {
      expect(() => ProjectMemberReference(principalId: ' '), throwsArgumentError);
      expect(() => ProjectMemberReference(principalId: 'principal-1', allocationPercent: 101), throwsArgumentError);
      expect(() => ProjectMemberReference(principalId: 'principal-1', allocationPercent: double.nan), throwsArgumentError);
    });
  });
  group('ProjectStatus', () {
    test('keeps lifecycle separate from delivery health', () {
      expect(ProjectStatus.values, contains(ProjectStatus.active));
      expect(ProjectStatus.values.map((status) => status.name), isNot(contains('atRisk')));
    });
  });
}
