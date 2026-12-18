import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('legacy task-state APIs are confined to compatibility libraries', () {
    final lib = Directory('lib');
    expect(lib.existsSync(), isTrue, reason: 'Expected package lib directory');

    final files = lib
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    expect(files, isNotEmpty, reason: 'The audit must inspect package source');

    const compatibilityFiles = <String>{
      'lib/gantt/gantt_dashboard.dart',
      'lib/gantt/gantt_main.dart',
      'lib/gantt/states/gantt_timeline_state.dart',
      'lib/gantt/states/gantt_legacy_task_store.dart',
      'lib/gantt/states/gantt_legacy_task_state_adapter.dart',
    };
    const legacyLibraries = <String>[
      'gantt_main.dart',
      'gantt_dashboard.dart',
      'gantt_timeline_state.dart',
      'gantt_legacy_task_store.dart',
      'gantt_legacy_task_state_adapter.dart',
    ];
    const legacySymbols = <String>[
      'TasksNotifier',
      'tasksProvider',
      'filteredTasksProvider',
      'recentTaskEditsProvider',
      'operationalGanttTasksProvider',
      'selectedOperationalGanttTaskProvider',
      'ganttTaskTitlesByIdProvider',
      'ganttVisibleBranchTaskIdsProvider',
    ];

    final violations = <String>[];
    for (final file in files) {
      final relativePath = file.path.replaceAll('\\', '/');
      final source = file.readAsStringSync();
      final isCompatibilityFile = compatibilityFiles.contains(relativePath);

      final directives = RegExp(
        r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""",
        multiLine: true,
      );
      for (final match in directives.allMatches(source)) {
        final uri = match.group(1)!;
        for (final legacyLibrary in legacyLibraries) {
          if (uri.endsWith('/$legacyLibrary') || uri == legacyLibrary) {
            final isAllowed =
                (relativePath == 'lib/gantt/gantt_main.dart' &&
                    legacyLibrary == 'gantt_dashboard.dart') ||
                (relativePath == 'lib/gantt/gantt_dashboard.dart' &&
                    (legacyLibrary == 'gantt_timeline_state.dart' ||
                        legacyLibrary ==
                            'gantt_legacy_task_state_adapter.dart')) ||
                (relativePath ==
                        'lib/gantt/states/gantt_legacy_task_state_adapter.dart' &&
                    legacyLibrary == 'gantt_legacy_task_store.dart') ||
                (relativePath ==
                        'lib/gantt/states/gantt_timeline_state.dart' &&
                    legacyLibrary == 'gantt_legacy_task_store.dart');
            if (!isAllowed) {
              violations.add(
                '$relativePath: legacy library dependency $uri',
              );
            }
          }
        }
      }

      if (!isCompatibilityFile) {
        for (final symbol in legacySymbols) {
          if (RegExp(r'\b' + RegExp.escape(symbol) + r'\b')
              .hasMatch(source)) {
            violations.add('$relativePath: legacy symbol $symbol');
          }
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
