# 项目技能安装指南 · Project skills

以下 31 个技能供 Codex 协作开发使用。构建、运行和测试 Flutter 应用无需安装技能。
在仓库根目录按需执行下列命令，安装后在本项目中新建 Codex 会话。
Git 会忽略本地的 `.agents/skills/`、`.agents/skills-packaged/` 和 `skills-lock.json`。

These skills are optional. Run the commands from the repository root, then start a new Codex chat.
The Joycai workflows require Git. The Dart and Flutter commands also require Node.js and `npx`.

## Joycai 项目工作流（6）

从[本仓库的固定版本](https://github.com/Joycai/Joycai-Image-Ai-Toolkits/tree/59ae5970c1c0ba58e7d4a9d954411590b8377df6/.agents/skills)安装。
以下命令只写入工作区，不暂存文件。如已修改过同名技能，请先备份，命令会覆盖这六个文件。

```sh
git restore --source=59ae5970c1c0ba58e7d4a9d954411590b8377df6 --worktree --overlay -- .agents/skills/
```

浅克隆若提示找不到该提交，先执行下列命令，再重新运行上面的安装命令。

```sh
git fetch --depth=1 https://github.com/Joycai/Joycai-Image-Ai-Toolkits.git 59ae5970c1c0ba58e7d4a9d954411590b8377df6
```

| 技能 | 用途 |
| --- | --- |
| `joycai-ui-design` | 界面设计和渲染检查 |
| `joycai-l10n` | 四语言本地化 |
| `joycai-add-task-type` | 新增任务类型 |
| `joycai-add-llm-provider` | 接入模型供应商 |
| `bump-version` | 更新版本号 |
| `update-build-count` | 更新构建号 |

## Dart（15）与 Flutter（10）

下面的命令按名称从上游安装当前版本。可删去不需要的名称，或只保留一个。
每条命令独占一行，可直接在 Bash、Zsh 或 PowerShell 中运行。

### [dart-lang/skills](https://github.com/dart-lang/skills)

```sh
npx skills add dart-lang/skills -a codex --skill dart-add-unit-test dart-build-cli-app dart-collect-coverage dart-fix-runtime-errors dart-generate-test-mocks
npx skills add dart-lang/skills -a codex --skill dart-migrate-to-checks-package dart-resolve-package-conflicts dart-run-static-analysis dart-setup-ffi-assets dart-use-doc-examples
npx skills add dart-lang/skills -a codex --skill dart-use-ffigen dart-use-path-package dart-use-pattern-matching dart-use-primary-constructors dart-write-documentation
```

### [flutter/agent-plugins](https://github.com/flutter/agent-plugins)

```sh
npx skills add flutter/agent-plugins -a codex --skill flutter-add-integration-test flutter-add-widget-preview flutter-add-widget-test flutter-apply-architecture-best-practices flutter-build-responsive-layout
npx skills add flutter/agent-plugins -a codex --skill flutter-fix-layout-issues flutter-implement-json-serialization flutter-setup-declarative-routing flutter-setup-localization flutter-use-http-package
```

## 验证安装

检查所选技能目录下是否有 `SKILL.md`，例如 `.agents/skills/joycai-ui-design/SKILL.md`。
运行 `git status --short` 时，新安装的技能和锁文件应保持隐藏。
