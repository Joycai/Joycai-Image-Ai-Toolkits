import unittest
from unittest.mock import patch

from check_docs import check


class DocumentationChecks(unittest.TestCase):
    def setUp(self):
        self.files = {
            'pubspec.yaml': 'version: 1.0.0+2\nenvironment:\n  sdk: ^3.0.0\n',
            '.github/workflows/flutter-ci.yml': "flutter-version: '3.1.0'",
            'lib/models/task_item.dart': 'enum TaskType { first, second, }',
            'AGENTS.md': '**Version:** 1.0.0 · **Dart SDK:** ^3.0.0 · **Tested on Flutter:** 3.1.0 (CI)',
            'docs/README.md': '[Example](architecture/example.md#hello-世界-1)',
            'docs/architecture/example.md': '# Hello 世界!\n## Hello 世界!\n',
        }
        for name, label, queue in [
            ('README.md', '**App Version**: ', '**Persistent Task Queue**'),
            ('README_CN.md', '**应用版本**：', '**持久化任务队列**'),
        ]:
            self.files[name] = (
                f'{label}1.0.0\nversion-1.0.0-blue Flutter-3.1.0- Flutter SDK 3.1.0 '
                f'`^3.0.0`\n{queue} `first` `second`\n'
            )

    def errors(self):
        with patch('pathlib.Path.read_text', lambda path, **kwargs: self.files[path.as_posix()]):
            return list(check(set(self.files)))

    def test_ignores_examples_and_external_urls(self):
        self.files['README.md'] += (
            '`[inline](absent.md)`\n~~~md\n[example](absent.md)\n~~~\n'
            '[remote](https://example.com)\n[docs](docs/)'
        )
        self.assertEqual(self.errors(), [])

    def test_missing_targets_fragments_and_index_entries(self):
        self.files['docs/README.md'] = '[a](architecture/example.md#missing)\n[b](gone.md)'
        self.files['docs/architecture/new.md'] = '# New'
        self.assertEqual(self.errors(), [
            'docs/README.md:1: missing heading architecture/example.md#missing',
            'docs/README.md:2: missing target gone.md',
            'docs/README.md: missing entry for docs/architecture/new.md',
        ])

    def test_source_paths_in_current_docs_only(self):
        self.files['docs/architecture/example.md'] += '`lib/missing.dart`'
        self.files['docs/release_notes/old.md'] = '`lib/retired.dart`'
        self.assertEqual(self.errors(), [
            'docs/architecture/example.md:3: missing Dart file lib/missing.dart',
        ])

    def test_release_and_task_drift(self):
        self.files['README_CN.md'] = self.files['README_CN.md'].replace('1.0.0', '0.9.0').replace('second', 'old')
        self.assertEqual(self.errors(), [
            'README_CN.md: expected version-1.0.0-',
            'README_CN.md: expected **应用版本**：1.0.0',
            "README_CN.md: expected queue tasks ['first', 'second'], found ['first', 'old']",
        ])
