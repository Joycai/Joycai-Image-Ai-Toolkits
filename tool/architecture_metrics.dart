// Run from the package root with dart run tool/architecture_metrics.dart.
// Size budgets live in test/architecture/architecture_metrics_test.dart.
// Counts physical lines (comments included) and reports file-level cycles.
// A part contributes to library size but is not an import/export edge.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

class ArchitectureMetrics {
  final lines = <String, int>{};
  final imports = <String, Set<String>>{};
  final parts = <String, Set<String>>{};
  final methods = <String, int>{};

  Map<String, int> get libraryLinesWithParts => {
    for (final entry in parts.entries)
      entry.key: entry.value.fold(lines[entry.key]!, (sum, file) => sum + lines[file]!),
  };
}

ArchitectureMetrics scanArchitecture({bool includeMethods = false}) {
  final metrics = ArchitectureMetrics();
  final files =
      Directory('lib')
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .map((file) => p.posix.joinAll(p.split(file.path)))
          .where((path) => path.endsWith('.dart') && !path.startsWith('lib/l10n/app_localizations'))
          .toList()
        ..sort();
  final lines = metrics.lines;
  final imports = metrics.imports;
  final parts = metrics.parts;
  for (final file in files) {
    imports[file] = {};
  }
  final directive = RegExp(r'''^\s*(import|export|part)\s+['"]([^'"]+)['"]''', multiLine: true);
  const package = 'package:joycai_image_ai_toolkits/';

  for (final file in files) {
    final source = File(file).readAsStringSync();
    lines[file] =
        '\n'.allMatches(source).length + (source.isEmpty || source.endsWith('\n') ? 0 : 1);
    if (includeMethods) {
      for (final method in estimatedMethods(source)) {
        metrics.methods['$file:${method.start} ${method.name}'] = method.lines;
      }
    }
    for (final match in directive.allMatches(source)) {
      final uri = match[2]!;
      final target = uri.startsWith(package)
          ? 'lib/${uri.substring(package.length)}'
          : p.posix.normalize(p.posix.join(p.posix.dirname(file), uri));
      if (!imports.containsKey(target)) continue;
      if (match[1] == 'part') {
        (parts[file] ??= {}).add(target);
      } else {
        imports[file]!.add(target);
      }
    }
  }

  return metrics;
}

void main() {
  final metrics = scanArchitecture(includeMethods: true);
  final lines = metrics.lines;
  final imports = metrics.imports;
  stdout.writeln('${lines.length} files, ${lines.values.fold(0, (a, b) => a + b)} lines');
  for (final limit in [600, 800, 1000, 1200, 1500]) {
    stdout.writeln('>= $limit lines: ${lines.values.where((n) => n >= limit).length} files');
  }
  void largest(String label, Map<String, int> counts) {
    final ranked = counts.keys.toList()
      ..sort((a, b) => counts[b] != counts[a] ? counts[b]!.compareTo(counts[a]!) : a.compareTo(b));
    stdout.writeln(label);
    for (final file in ranked.take(10)) {
      stdout.writeln('${counts[file]}\t$file');
    }
  }

  largest('Largest files', lines);
  largest('Largest libraries with parts', metrics.libraryLinesWithParts);

  largest(
    'Estimated block-bodied methods (format-based, excludes arrows and constructors)',
    metrics.methods,
  );
  for (final limit in [150, 300]) {
    final count = metrics.methods.values.where((length) => length > limit).length;
    stdout.writeln('> $limit lines: $count estimated methods');
  }

  final groups = cyclicComponents(imports);
  stdout.writeln('${groups.length} cyclic import/export components');
  for (final group in groups) {
    stdout.writeln('${group.length}\t${group.join(', ')}');
  }
}

/// Tarjan's algorithm. Sort members for a stable diff, not traversal order.
List<List<String>> cyclicComponents(Map<String, Set<String>> edges) {
  final index = <String, int>{};
  final low = <String, int>{};
  final stack = <String>[];
  final active = <String>{};
  final groups = <List<String>>[];

  void visit(String file) {
    low[file] = index[file] = index.length;
    stack.add(file);
    active.add(file);
    for (final next in edges[file]!) {
      if (!index.containsKey(next)) {
        visit(next);
        if (low[next]! < low[file]!) low[file] = low[next]!;
      } else if (active.contains(next) && index[next]! < low[file]!) {
        low[file] = index[next]!;
      }
    }
    if (low[file] != index[file]) return;
    final group = <String>[];
    do {
      group.add(stack.removeLast());
      active.remove(group.last);
    } while (group.last != file);
    if (group.length > 1 || edges[file]!.contains(file)) groups.add(group..sort());
  }

  for (final file in edges.keys) {
    if (!index.containsKey(file)) visit(file);
  }
  return groups..sort(
    (a, b) => a.length == b.length ? a.first.compareTo(b.first) : b.length.compareTo(a.length),
  );
}

/// A format-based estimate for aggregate budgets on dart-formatted files.
/// Recognizes typed block-bodied declarations at top level and in classes.
/// Recognizes common record returns. Omits arrow bodies, constructors, nested
/// functions and some complex type syntax.
/// Lines inside a string literal that resemble declarations can skew estimates.
Iterable<({String name, int start, int lines})> estimatedMethods(String source) sync* {
  final lines = const LineSplitter().convert(source);
  final declaration = RegExp(
    r'^(  |)(?:static )?(?:[\w?.]+(?:<[^;=]+>)?|\([^;=]*\))\?? +'
    r'(\w+)(?:<[^;={]+>)?\(',
  );
  final block = RegExp(r'\)\s*(?:(?:async|sync)\*?\s*)?\{\s*(?://.*)?$');
  for (var i = 0; i < lines.length; i++) {
    final match = declaration.firstMatch(lines[i]);
    if (match == null || lines[i].contains('=>')) continue;
    final indent = match[1]!;
    final name = match[2]!;
    var body = i;
    if (!block.hasMatch(lines[i])) {
      if (!lines[i].endsWith('(') && !lines[i].endsWith('({')) continue;
      do {
        body++;
      } while (body < lines.length && (lines[body].isEmpty || lines[body].startsWith('$indent  ')));
      if (body >= lines.length || lines[body].contains('=>') || !block.hasMatch(lines[body])) {
        continue;
      }
    }
    for (var j = body + 1; j < lines.length; j++) {
      final line = lines[j];
      if (line == '$indent}') {
        yield (name: name, start: i + 1, lines: j - i + 1);
        i = j;
        break;
      }
      // A local declaration in a top-level function has the same indentation
      // as a class method. Only a sibling can end this search.
      if (declaration.firstMatch(line)?[1] == indent) break;
    }
  }
}
