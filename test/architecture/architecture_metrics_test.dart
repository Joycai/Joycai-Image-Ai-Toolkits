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
    const expected = [(name: 'execute', start: 3, lines: 7), (name: 'action', start: 11, lines: 3)];
    expect(metrics.estimatedMethods(source), expected);
    expect(metrics.estimatedMethods(source.replaceAll('\n', '\r\n')), expected);
  });

  test('record results, spaced parameters and local helpers keep the enclosing span', () {
    const source = '''
Future<({String name, bool ok})> load({
  required String name,

  bool enabled = true,
}) async {
  bool active() {
    return enabled;
  }

  return (name: name, ok: active());
}
(int, int) pair() {
  return (1, 2);
}
''';
    expect(metrics.estimatedMethods(source), [
      (name: 'load', start: 1, lines: 11),
      (name: 'pair', start: 12, lines: 3),
    ]);
  });

  test('an arrow switch cannot absorb the next class closing brace', () {
    const source = '''
String label(int n) => switch (n) {
  _ => 'other',
};
class Feature {
  void run() {
    print('ready');
  }
}
''';
    expect(metrics.estimatedMethods(source), [(name: 'run', start: 5, lines: 3)]);
  });

  test('library sizes count the entry point and each part once, excluding imports', () {
    final sample = metrics.ArchitectureMetrics()
      ..lines.addAll({'app': 100, 'a': 40, 'b': 30, 'imported': 500})
      ..imports['app'] = {'imported'}
      ..parts['app'] = {'a', 'b'};
    expect(sample.libraryLinesWithParts, {'app': 170});
  });

  final scan = metrics.scanArchitecture(includeMethods: true);
  final graph = scan.imports;

  // Round 5 ceilings. Tighten after a sustained reduction. A renamed or moved
  // declaration does not need an exception, and small new files cost nothing.
  test('handwritten files and multipart libraries stay within size budgets', () {
    expect(scan.lines, isNotEmpty);
    for (final (minimum, allowed) in [(800, 21), (1000, 6), (1200, 1), (1500, 0)]) {
      _checkBudget('files', scan.lines, minimum, allowed);
    }
    _checkBudget('libraries including parts', scan.libraryLinesWithParts, 2401, 0);
  });

  test('estimated long method counts stay within the reviewed bands', () {
    expect(scan.methods, isNotEmpty);
    // With record results and enclosing functions counted consistently, main
    // (c3646d5) had 99 methods over 150 lines and 5 over 300. Round 5 has 92
    // and 2 respectively. Use the CLI's strictly-greater-than thresholds.
    _checkBudget('estimated methods', scan.methods, 151, 92);
    _checkBudget('estimated methods', scan.methods, 301, 2);
  });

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

  test('repositories never import the database facade', () {
    for (final entry in graph.entries) {
      if (!entry.key.startsWith('lib/services/db/repositories/')) continue;
      expect(
        entry.value,
        isNot(contains('lib/services/db/database_service.dart')),
        reason: 'Inject a RepositoryContext in ${entry.key}',
      );
    }
  });

  test('library import and export graph is acyclic', () {
    final groups = metrics.cyclicComponents(graph);
    expect(groups, isEmpty, reason: groups.map((group) => group.join('\n')).join('\n\n'));
  });
}

void _checkBudget(String label, Map<String, int> sizes, int minimum, int allowed) {
  final matches = sizes.entries.where((entry) => entry.value >= minimum).toList();
  if (matches.length <= allowed) return;
  matches.sort((a, b) => b.value.compareTo(a.value));
  fail(
    '${matches.length} $label at or above $minimum lines (budget $allowed). '
    'Run dart run tool/architecture_metrics.dart and inspect the changed declarations. '
    'Split by responsibility or document a reviewed exception for a false estimate.\n'
    '${matches.map((entry) => '${entry.value}\t${entry.key}').join('\n')}',
  );
}
