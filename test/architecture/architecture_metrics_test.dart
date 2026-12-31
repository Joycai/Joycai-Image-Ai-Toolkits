import 'package:flutter_test/flutter_test.dart';

import '../../tool/architecture_metrics.dart' as metrics;

void main() {
  test('cycle reporting groups mutual dependencies but excludes one-way consumers', () {
    expect(
      metrics.cyclicComponents({
        'a': {'b'},
        'b': {'c'},
        'c': {'a'},
        'caller': {'b'},
        'self': {'self'},
      }),
      [
        ['a', 'b', 'c'],
        ['self'],
      ],
    );
  });

  test('method estimates include multiline signatures and skip arrow bodies', () {
    const source = '''
class Feature {
  int get value => 1;
  Future<void> execute({
    required bool enabled,
  }) async {
    if (enabled) {
      action();
    }
  }
}
void action() {
  final result = 1;
}
''';
    expect(metrics.estimatedMethods(source), [
      (name: 'execute', start: 3, lines: 7),
      (name: 'action', start: 11, lines: 3),
    ]);
  });

  final graph = metrics.scanArchitecture().imports;

  test('consent policy and workflow executors do not import their hosts', () {
    for (final entry in graph.entries) {
      if (entry.key.startsWith('lib/services/privacy/')) {
        expect(
          entry.value.where((path) => path.startsWith('lib/services/db/')),
          isEmpty,
          reason: 'Inject consent storage at bootstrap: ${entry.key}',
        );
      }
      if (entry.key.startsWith('lib/services/workflow/execution/')) {
        expect(
          entry.value.where((path) => path.startsWith('lib/services/tasks/')),
          isEmpty,
          reason: 'Inject workflow callbacks through WorkflowExecutionContext: ${entry.key}',
        );
      }
    }
  });

  test('the remaining database cycle cannot draw in unrelated features', () {
    final groups = metrics.cyclicComponents(graph);
    for (final group in groups) {
      expect(group.length, lessThanOrEqualTo(15), reason: group.join('\n'));
      for (final path in group) {
        expect(
          path,
          anyOf(startsWith('lib/services/db/'), startsWith('lib/services/llm/')),
          reason: group.join('\n'),
        );
      }
    }
    expect(groups.length, lessThanOrEqualTo(2), reason: groups.toString());
  });
}
