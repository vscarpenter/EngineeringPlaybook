# Engineering Playbook

Operating rules for AI coding agents and the people who run them.

Coding agents fail in predictable ways. They guess at unclear requirements, build more than anyone asked for, and report success without proof. They also start every session with no memory of the last one.

The playbook treats each failure as a process problem and answers it with a mechanism. That can be a spec, a test written first, an independent review, a committed handoff note, or a hook that blocks the action.

It works with any agent that reads `AGENTS.md`. Claude Code gets optional modular hooks, starter review/spec companions, and the full reference as a skill.

## How it works

| How agents fail | The playbook's answer | Where it lives |
|---|---|---|
| Guesses at an unclear requirement | Attended and unattended modes, recorded assumptions, stop conditions | `AGENTS.md` |
| Builds the wrong thing, or too much | For high-risk work, a spec first, with scope, acceptance criteria, and verification steps | `tasks/<issue-or-task-id>/spec.md` |
| Says done with no proof | Verification defined before the code, then a reviewer that did not write it | `AGENTS.md`, the `Stop` hook |
| Writes a lot and runs none of it | Red, green, refactor, one behavior at a time | `AGENTS.md` |
| Forgets everything between sessions | A committed folder per task and a Resuming From Here block | `tasks/`, the `SessionStart` hook |
| Repeats a corrected mistake | Lessons the user confirmed for future tasks | `tasks/lessons.md` |
| Obeys text it found, or runs something destructive | Fetched and pasted text is data. Destructive commands need a person. | `AGENTS.md`, the `PreToolUse` hook |

Attention is the budget. The core file stays short because every agent loads it on every session. The full reference sits behind a routing table, so an agent opens one section at a time. Hook commands run outside the model; their output, such as lessons and diagnostics, still uses context.

The reference states the principle directly:

> If a rule can run as a hook or a CI check, it does not belong in prose.

An illustrated explainer lives at [`docs/explainer.html`](docs/explainer.html). View it via GitHub Pages when enabled, or clone the repository and open the file in a browser.

## What is in the kit

| Path | What it is |
|---|---|
| `AGENTS.md` | The core policy rules for every agent, with a blank Project section for your repository |
| `CLAUDE.md` | One import line, `@AGENTS.md`, plus notes for Claude Code |
| `.claude/settings.json` + `.claude/hooks/` | Modular POSIX hook scripts: command guard, Biome format, npm audit, session state, bounded Stop reminder |
| `.claude/skills/engineering-playbook/` | The full reference and routing table from a need to a section (shared path across harnesses) |
| `.claude/skills/qspec/`, `.claude/skills/qcheck/` | Starter skills for authoring high-risk specs (1.3) and running independent reviews (1.4 / 6.2) |
| `.claude/agents/code-reviewer.md` | Read-only skeptical reviewer subagent wired to the Playbook 6.2 review prompt |

Everything else belongs to this repository: this README, `INSTALL.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `.claude/rules/explainer.md`, `docs/`, `examples/` (worked spec/todo/ADR/Project templates plus tested Python, Go, Rust, pnpm, and `gitleaks` hook scripts), `tests/`, `tasks/`, and `.github/`.

### Optional project-specific extensions

Add these per project when your stack needs them:

- Path-scoped rules in `.claude/rules/` (see `.claude/rules/explainer.md` for a live example)
- Stack-specific verification or secret-scanning hooks (adapt from `examples/hooks/`)
- Specialized skills or subagents such as `/tdd`, `build-validator`, `code-simplifier`, `security-reviewer`, `tdd-enforcer`, or `verify-app`

## Quick start

Read [`INSTALL.md`](INSTALL.md) first. It is the text your agent will follow. Then paste this into your coding agent, from the root of your repository:

```text
Clone https://github.com/vscarpenter/EngineeringPlaybook.git into a temporary folder.
Read INSTALL.md from the clone, in full, and follow it to install the
Engineering Playbook in this repository.
Show me your plan before you change anything.
```

The prompt says to clone because an agent that fetches a URL often receives a summary of the page. Read from the clone, the rules arrive whole.

Your agent reads the project, prepares one complete merge plan, and waits for approval before writing. It preserves your rules and existing edits, selects only hooks that fit your tools, and verifies the result before recording the source commit. Use the same guide for upgrades: it replaces earlier kit hooks while preserving your own.

For the smallest setup, install `AGENTS.md` and the reference skill folder (kept at `.claude/skills/engineering-playbook/` so Claude Code and other harnesses share one path). Claude Code users can add the import bridge, optional hooks, and starter companions. Other harnesses need no Claude bridge or hooks. Tell your agent a commit or tag if you want a pinned version (see [`CHANGELOG.md`](CHANGELOG.md)).

## Optional hooks

Read [`.claude/settings.json`](.claude/settings.json) and `.claude/hooks/*.sh` before enabling them. Hooks run shell commands with your permissions. They need a POSIX shell and `jq`; a core-only install needs neither.

- **Command guard (`.claude/hooks/guard-bash.sh`):** per-segment Bash parser that blocks common destructive git/rm/SQL spellings, `--no-verify` bypasses, and direct commits to `main`/`master`, while allowing benign mentions in `grep`, `echo`, and commit messages. Still best effort: aliases, scripts, computed paths, or other shell syntax can evade it. Use harness permissions and OS sandboxing as the security boundary.
- **Formatting (`.claude/hooks/format-biome.sh`):** uses the project's installed Biome after Edit/Write, checks physical project containment, and skips file symlinks and node_modules. Directory symlinks within the project are allowed. It is not protection against concurrent filesystem changes or a malicious formatter.
- **Dependency audit (`.claude/hooks/audit-npm.sh`):** runs `npm audit` after Edit/Write changes to a manifest or npm lockfile, only when npm and its lockfile are present. It reports after the write. Adapt from `examples/hooks/pnpm-audit.sh` or omit for other package managers.
- **Session state (`.claude/hooks/session-start.sh`):** prints `tasks/lessons.md`, lists each task's notes file, and adds five commits to context. Keep the lessons concise.
- **Stop reminder (`.claude/hooks/stop-verify.sh`):** runs local tests and available TypeScript checks, emits up to 30 lines of failure output, and requests another turn on failure. Exits 0 if `jq` is absent or `stop_hook_active` is true; a successful Stop is not proof that tests passed. Keep CI as the final check.

The hooks never download a missing tool. Tested templates for Python (`pytest`/`ruff`/`mypy`), Go (`go test`), Rust (`cargo test`), `pnpm`, and local `gitleaks` secret scanning live in [`examples/hooks/README.md`](examples/hooks/README.md). The [installation guide](INSTALL.md) covers setup and upgrades; there is no separate copy recipe to keep in sync.

## Day to day

- Agents load `AGENTS.md` on every session. They open the reference only when a rule points there. In Claude Code, `/engineering-playbook` loads the routing table.
- High-risk work starts with `tasks/<issue-or-task-id>/spec.md`. A change is high-risk when it could lose data or touches an interface, schema, auth, secrets, payments, permissions, infrastructure, CI, or dependencies. Routine changes skip the spec.
- A task that needs a handoff ends with a Resuming From Here block in its `todo.md`, so the next session needs no briefing.
- The agent adds a line to `tasks/lessons.md` once you confirm the lesson applies to future tasks. Unattended runs propose lessons in the PR.
- Parts 6 and 7 of the reference are written for you, not the agent. They cover prompt patterns and how to build skills, rules, subagents, and hooks.

## Working on the kit

Run the hook regressions and document/install contracts before and after a change:

```bash
bash tests/test_hooks.sh
python3 -m unittest discover -s tests -p 'test_*.py'
```

The hook tests use stub tools that record how they were called. Nothing real runs, and nothing touches the network. CI runs the hooks under `sh`, `bash`, and `dash` on Ubuntu and macOS, plus the document/install checks with Python 3. These development checks add no runtime dependency for adopters.

## License

[MIT](LICENSE). Keep the notice with your copy. `INSTALL.md` places it inside the copied skill folder.
