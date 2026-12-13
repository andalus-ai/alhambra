import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('active Gantt screens do not depend on legacy schedule state', () {
    final screens = Directory('lib/gantt/screens');
    expect(screens.existsSync(), isTrue, reason: 'Expected Gantt screen source directory');

    final files = screens
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    expect(files, isNotEmpty, reason: 'The architecture guard must inspect screen sources');

    const forbiddenImports = <String>[
      "gantt_dashboard.dart",
      "gantt_timeline_state.dart",
      "gantt_legacy_task_state_adapter.dart",
    ];
    const forbiddenProviders = <String>[
      'tasksProvider',
      'operationalGanttTasksProvider',
      'selectedOperationalGanttTaskProvider',
      'ganttTaskTitlesByIdProvider',
      'ganttVisibleBranchTaskIdsProvider',
      'recentTaskEditsProvider',
    ];

    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final import in forbiddenImports) {
        if (source.contains(import)) {
          violations.add('${file.path}: imports/mentions $import');
        }
      }
      for (final provider in forbiddenProviders) {
        if (RegExp(r'\\b' + RegExp.escape(provider) + r'\\b').hasMatch(source)) {
          violations.add('${file.path}: references $provider');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\\n'));
  });
}
