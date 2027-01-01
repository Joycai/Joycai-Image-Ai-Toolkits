"""Offline checks for the repository's Markdown conventions. Run from the root."""

import posixpath
import re
import subprocess
import sys
import unicodedata
from pathlib import Path, PurePosixPath
from urllib.parse import unquote, urlsplit


def prose(text):
    """Skip code fences while keeping line numbers."""
    fence = None
    for number, line in enumerate(text.splitlines(), 1):
        marker = re.match(r"^\s*(`{3,}|~{3,})", line)
        if fence:
            if line.strip().startswith(fence) and not line.strip().strip(fence[0]):
                fence = None
        elif marker:
            fence = marker[1]
        else:
            yield number, line


def anchors(lines):
    # GitHub retains letters, combining marks, dashes and underscores.
    result = set()
    for _, line in lines:
        heading = re.match(r"^#{1,6}\s+(.+)", line)
        if heading:
            title = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", heading[1].strip())
            base = "".join(
                c for c in title.lower()
                if c in " -_" or unicodedata.category(c)[0] in "LM" or c.isdecimal()
            ).replace(" ", "-")
            slug, index = base, 0
            while slug in result:
                index += 1
                slug = f"{base}-{index}"
            result.add(slug)
    return result


def check_links(files, docs):
    headings = {f: anchors(prose(body)) for f, body in docs.items()}
    directories = {str(p) for f in files for p in PurePosixPath(f).parents}
    links = {f: set() for f in docs}
    for source, body in sorted(docs.items()):
        # Historical plans and release notes can legitimately name removed files.
        current = "/" not in source or source.startswith("docs/architecture/") or source in {
            "docs/README.md", "docs/ui-screenshot-harness.md"
        }
        for number, line in prose(body):
            if current:
                for path in re.findall(r"`((?:lib|test|tool)/[\w/.-]+\.dart)`", line):
                    if path not in files:
                        yield f"{source}:{number}: missing Dart file {path}"
            line = re.sub(r"`[^`]*`", "", line)
            for dest in re.findall(r"\]\(([^\s)]+)", line):
                url = urlsplit(dest)
                if url.scheme or url.netloc:
                    continue
                target = source
                if url.path:
                    path = posixpath.join(posixpath.dirname(source), unquote(url.path))
                    target = posixpath.normpath(path)
                links[source].add(target)
                if target not in files and target not in directories:
                    yield f"{source}:{number}: missing target {dest}"
                elif url.fragment and target in headings and unquote(url.fragment) not in headings[target]:
                    yield f"{source}:{number}: missing heading {dest}"

    for section in ("architecture", "api", "testing", "plans"):
        index = "docs/README.md" if section == "architecture" else f"docs/{section}/README.md"
        entries = {f for f in docs if posixpath.dirname(f) == f"docs/{section}"}
        for file in sorted(entries - {index} - links.get(index, set())):
            yield f"{index}: missing entry for {file}"


def check_metadata(docs):
    pubspec = Path('pubspec.yaml').read_text(encoding='utf-8')
    version = re.search(r'^version:\s*([^+\s]+)', pubspec, re.M)[1]
    sdk = re.search(r'^  sdk:\s*(\S+)', pubspec, re.M)[1]
    ci = Path('.github/workflows/flutter-ci.yml').read_text(encoding='utf-8')
    flutter = re.search(r"flutter-version: '([^']+)'", ci)[1]
    model = Path('lib/models/task_item.dart').read_text(encoding='utf-8')
    enum = re.search(r'enum\s+TaskType\s*\{([^};]+)', model)[1]
    tasks = [name.strip() for name in re.sub(r'//.*', '', enum).split(',') if name.strip()]
    for file, label, queue in [
        ('README.md', '**App Version**: ', '**Persistent Task Queue**'),
        ('README_CN.md', '**应用版本**：', '**持久化任务队列**'),
    ]:
        for token in (
            f'version-{version}-', label + version + '\n',
            f'Flutter-{flutter}-', f'Flutter SDK {flutter}', f'`{sdk}`',
        ):
            if token not in docs[file]:
                yield f"{file}: expected {token.strip()}"
        row = next((line for line in docs[file].splitlines() if queue in line), "")
        listed = re.findall(r"`(\w+)`", row)
        if sorted(listed) != sorted(tasks):
            yield f"{file}: expected queue tasks {tasks}, found {listed}"
    for token in (f'**Version:** {version} ', f'**Dart SDK:** {sdk} ', f'**Tested on Flutter:** {flutter} '):
        if token not in docs['AGENTS.md']:
            yield f"AGENTS.md: expected {token}"


def check(files):
    docs = {f: Path(f).read_text(encoding="utf-8") for f in files if f.endswith(".md")}
    yield from check_links(files, docs)
    yield from check_metadata(docs)


if __name__ == '__main__':
    tracked = subprocess.check_output(['git', 'ls-files', '-z'], text=True)
    files = {f for f in tracked.split('\0') if f and Path(f).is_file()}
    errors = list(check(files))
    if errors:
        sys.exit('\n'.join(errors))
    print(f"Documentation checks passed for {sum(f.endswith('.md') for f in files)} Markdown files.")
