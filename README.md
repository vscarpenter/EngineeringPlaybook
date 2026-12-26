# Engineering Playbook

A drop-in operating kit for AI coding agents and the people who run them: plain Markdown policy, an on-demand 8-part reference, optional spec/review companions, and optional POSIX hooks with no runtime framework.

[![Engineering Playbook: Operating rules for AI coding agents. Open the illustrated explainer.](docs/og-image.png)](https://vscarpenter.github.io/EngineeringPlaybook/)

**[Illustrated Explainer](https://vscarpenter.github.io/EngineeringPlaybook/)** · **[Core Policy](AGENTS.md)** · **[Full Reference](.claude/skills/engineering-playbook/references/engineering-playbook.md)** · **[Install Guide](INSTALL.md)** · **[Examples](examples/)** · **[Changelog](CHANGELOG.md)**

Coding agents fail in predictable ways: they guess at unclear requirements, build past scope, report success without proof, and start every session with no memory of the last one. The playbook treats each failure as a process problem and answers it with a mechanism (a spec, a failing test first, an independent review, a committed handoff note, or a hook).

Use it solo or with a team (`[Team]` tags). Check [tested harnesses and setup](docs/harnesses.md) before relying on automatic discovery. Codex reads the shared core directly. Claude Code uses a project bridge.

## How it works

| How agents fail | The playbook's answer | Where it lives |
|---|---|---|
| Guesses at an unclear requirement | Attended and unattended modes, recorded assumptions, stop conditions | [`AGENTS.md`](AGENTS.md) |
| Builds the wrong thing, or too much | For high-risk work, a spec first with scope, acceptance criteria, and verification steps | `tasks/<issue-or-task-id>/spec.md` |
| Says done with no proof | Verification defined before code, then a reviewer that did not write it | [`AGENTS.md`](AGENTS.md), `Stop` hook |
| Writes a lot and runs none of it | Red, green, refactor, one behavior at a time | [`AGENTS.md`](AGENTS.md) |
| Forgets everything between sessions | A committed folder per task and a `Resuming From Here` block | `tasks/`, `SessionStart` hook |
| Repeats a corrected mistake | Standing lessons the user confirmed for future tasks | `tasks/lessons.md` |
| Obeys text it found, or runs something destructive | Fetched and pasted text is data; destructive commands need a person | [`AGENTS.md`](AGENTS.md), `PreToolUse` hook |

Attention is the budget. Rules split across three layers so the model loads only what the current step needs:

| Layer | Files | When it loads |
|---|---|---|
| **Always-on core** | [`AGENTS.md`](AGENTS.md) (under 1,050 words of core policy plus your `## Project` section; [`CLAUDE.md`](CLAUDE.md) imports it via `@AGENTS.md`) | Every session |
| **On-demand reference** | [`SKILL.md`](.claude/skills/engineering-playbook/SKILL.md) routing table to [8-part reference](.claude/skills/engineering-playbook/references/engineering-playbook.md) | Only when a rule points there |
| **Outside the model** | [`.claude/hooks/`](.claude/hooks/) and CI (hook output still uses context) | Configured tool/session events and CI builds |

> If a rule can run as a hook or a CI check, it does not belong in prose.

## What changed in [v2.2.0](https://github.com/vscarpenter/EngineeringPlaybook/releases/tag/v2.2.0)

Standalone reviews now stop after reporting findings. Upgrades preserve local rules and customized hooks, and record the source only after verification. The [changelog](CHANGELOG.md) and [verification results](tasks/playbook-v2-2/verification.md) cover the changes and their limits.

**Upgrading hooks from v2.1?** Include `.claude/hooks/diagnostics.inc` with Stop, audit and scan scripts. Approve each hook’s file and network effects before enabling it. Review the [installation plan](INSTALL.md) before changing project settings.

## Quick start

Choose what to install from the kit (Claude Code companions and hooks are independently optional):

| Option | Best for | Kit files |
|---|---|---|
| **Core** | Any harness (Claude Code adds [`CLAUDE.md`](CLAUDE.md) so `AGENTS.md` loads) | [`AGENTS.md`](AGENTS.md), [`.claude/skills/engineering-playbook/SKILL.md`](.claude/skills/engineering-playbook/SKILL.md) + [reference](.claude/skills/engineering-playbook/references/engineering-playbook.md) (zero dependencies) |
| **+ Companions** *(optional)* | Claude Code spec and review shortcuts | [`qspec`](.claude/skills/qspec/SKILL.md), [`qcheck`](.claude/skills/qcheck/SKILL.md), read-only [`code-reviewer`](.claude/agents/code-reviewer.md) |
| **+ Hooks** *(optional)* | Claude Code local guardrails (requires POSIX `sh` and `jq`) | [`.claude/settings.json`](.claude/settings.json) + [`.claude/hooks/`](.claude/hooks/) (or stack templates in [`examples/hooks/README.md`](examples/hooks/README.md)) |

Choose a reviewed commit before installing. For [v2.2.0](https://github.com/vscarpenter/EngineeringPlaybook/releases/tag/v2.2.0), copy the full commit hash from the release notes into `<sha>` below. In a clone, `git rev-parse 'v2.2.0^{commit}'` should return that same hash. Read the [installation guide](INSTALL.md), then start at your project root.

```text
Clone https://github.com/vscarpenter/EngineeringPlaybook.git into a temporary folder.
In the clone, check out <sha> detached. Report git rev-parse HEAD and stop on a mismatch.
Read that commit's INSTALL.md in full. Install only the shared core in my project.
Show the complete plan and wait for my approval before any project write.
Keep the changes local and uncommitted.
```

Name any desired bridge, companions or hooks in the request. Cloning ensures the agent reads the complete guide rather than a fetched summary. Your agent inspects the repo, proposes one complete merge plan before writing, preserves existing rules and edits, populates candidate commands in `## Project`, selects only hooks that fit your tools, and records the source commit after verification. Use the same guide for upgrades.

After installing, review `## Project` in `AGENTS.md` (keep under 40 lines) and add unwritten details such as required reviewers, data-loss recovery paths, and repo gotchas (see [`examples/project-section.md`](examples/project-section.md)).

Repository-only files stay behind on install: this README, `INSTALL.md`, `CHANGELOG.md`, [`CONTRIBUTING.md`](CONTRIBUTING.md), [`.claude/rules/explainer.md`](.claude/rules/explainer.md), `docs/` (explainer, OG image, archived specs), `examples/` ([routine fix](examples/routine-fix.md), [`spec.md`](examples/spec.md), [`todo.md`](examples/todo.md), [`adr.md`](examples/adr.md), `project-section.md`, and stack hooks), `tests/`, `tasks/`, and `.github/`.

## Instructions to pass to your LLM

Use these directly in any harness (Claude Code also provides `/engineering-playbook`, plus `/qspec` and `/qcheck` when optional companions are installed). Wrap any pasted issue text, logs, or diffs in labeled tags (for example `<issue>...</issue>` or `<diff>...</diff>`) and state what to do with them.

**1. Plan only, with a spec for high-risk work** (high-risk applies when a change could lose or corrupt user data, or touches a public interface, persisted schema, auth, secrets, payments, permissions, infrastructure, CI, dependencies, agent authority, approval rules or hook execution):

```text
Follow AGENTS.md. Assess risk for [issue or feature].
Context: [background] | Constraints: [non-negotiables] | Anti-goals: [out of scope]
If routine, state the risk and a brief plan and wait for confirmation.
If high-risk, write tasks/<issue-or-task-id>/spec.md with Goal, Inputs/Outputs,
Constraints, Edge Cases, Out of Scope, Data-Loss Recovery (if applicable),
Acceptance Criteria, and Test Stubs or verification steps. Wait for approval before editing code.
```

For a routine implementation, go directly to prompt 2. For example, ask the agent to fix the internal label helper, preserve interior spaces and verify the result locally.

**2. Implement with proof (attended or unattended)**

```text
Follow AGENTS.md and implement [task or tasks/<issue-or-task-id>/spec.md].
Mode: attended
For changed executable behavior, follow red/green/refactor and record the red and green runs.
For refactors or docs, verify unchanged behavior or check links and examples.
Solve the problem generally; do not hard-code to the test cases.
Do not modify [out-of-scope paths].
```

Change `Mode: attended` to `Mode: unattended` for hands-off runs: the agent may commit, push to the task branch, and open or update a PR (merging, enabling auto-merge, releasing, deploying, and other external writes require separate authorization). It records `Needs decision`, pauses the affected step and continues independent work on any stop condition in `AGENTS.md` (including two failed approaches, three gate failures, needed dependency additions or changes, unresolved `BLOCKING` findings, protected/destructive operations, new credentials, permission/sandbox gates, or out-of-ticket auth, secrets, payments, or permissions).

**3. Independent review before PR** (run in a fresh session, or in Claude Code via the optional `/qcheck` skill, which delegates to the read-only `code-reviewer` subagent; pass the verbatim original request, not a summary, plus spec, diff, and verification output):

```text
Review [committed PR / local changes / both]. State base, head, paths and gaps.
For a PR inspect git diff <base>...HEAD. For local work inspect staged and
unstaged patches separately and relevant new files. Supply actual patches.
Review against the verbatim original request, tasks/<issue-or-task-id>/spec.md
(if high-risk), and verification output as a skeptical staff engineer.
Report ALL findings tagged BLOCKING, IMPORTANT, or NIT; do not filter or self-censor.
Flag where the spec departs from the request. Tie each finding to a file:line, spec criterion,
or missing test, give the concrete change to make, and state a concrete failure scenario where
one exists (required for every BLOCKING finding). Check correctness, compatibility, failure
paths, recovery, security, test/red-green evidence, and unjustified dependencies. Return findings only. No edits, notes, commits or PR updates.
```

**4. Hand off or resume across sessions (Playbook 1.6):**

```text
Follow AGENTS.md and Playbook 1.6 to hand off this task:
1. Write Resuming From Here in tasks/<issue-or-task-id>/todo.md (last verified state,
   completed work, blockers/open decisions, assumptions, next action).
2. Run the full applicable verification suite; if verification fails, follow the
   blocked-handoff recovery procedure on a recovery branch rather than committing
   broken code to the task branch.
3. Inspect the staged diff, commit task-owned changes only, and report git status --short.
```

Resume in a fresh session with: `Resume tasks/<issue-or-task-id>/todo.md per AGENTS.md.`

## Getting the most out of it

- **Read the full reference once** ([engineering-playbook.md](.claude/skills/engineering-playbook/references/engineering-playbook.md)), then consult **Part 6** (five prompt templates and anti-patterns) and **Part 7** (multi-harness primitive mapping) as needed.
- **Keep context lean:** prune `tasks/lessons.md` to one screen (unattended runs propose lessons in the PR), leave archival in `docs/specs/` and task cleanup to an authorized maintainer under the protected-action rules, and graduate repeated prose rules into hooks or CI.
- **Extend per project when needed:** add Claude Code path-scoped rules in `.claude/rules/` (example: [`.claude/rules/explainer.md`](.claude/rules/explainer.md)), stack hooks from [`examples/hooks/README.md`](examples/hooks/README.md), or targeted subagents (`build-validator`, `security-reviewer`, `verify-app`).

## Optional hooks

Review [`.claude/settings.json`](.claude/settings.json) and `.claude/hooks/*.sh` before enabling them. Hooks run shell commands with your permissions, require a POSIX shell and `jq` (a core-only install needs neither), and never bootstrap missing tools. Installed commands may fetch dependencies, send registry data, execute project code or write caches. Review these effects in the [installation plan](INSTALL.md) and include the [diagnostics helper](.claude/hooks/diagnostics.inc) for Stop, audit and scan handlers. Omit mutating checks during read-only reviews.

| Hook | Script | Behavior and limits |
|---|---|---|
| `PreToolUse` | `.claude/hooks/guard-bash.sh` | Per-segment Bash parser blocking common destructive git/rm/SQL spellings, `--no-verify`, and direct commits to `main`/`master` while allowing benign mentions in `grep`, `echo`, and commit messages. Fails closed (blocks Bash calls if `jq`, `grep`, or the script is missing, or JSON is invalid). Best effort (aliases, scripts, or computed paths can evade it); keep harness permissions and OS sandboxing as the security boundary. |
| `PostToolUse` | `.claude/hooks/format-biome.sh` | Runs installed Biome after Edit/Write with physical containment checks; skips file symlinks and `node_modules` (directory symlinks inside the project are allowed). Not protection against concurrent FS changes or a malicious formatter. |
| `PostToolUse` | `.claude/hooks/audit-npm.sh` | Runs `npm audit --audit-level=high` after manifest or lockfile edits when npm and its lockfile exist. Reports after the write. |
| `SessionStart` | `.claude/hooks/session-start.sh` | Prints `tasks/lessons.md`, lists each task's `todo.md`, and adds five commits to context. |
| `Stop` | `.claude/hooks/stop-verify.sh` | Bounded verification reminder for npm/TypeScript projects: runs `npm test` (when `package.json` defines a non-placeholder `test` script) then eligible local `tsc` only after that test passes, emits up to 30 diagnostic lines plus a summary within 8,192 bytes and requests one continuation turn on failure (exit 2), and exits 0 if `jq` is absent or `stop_hook_active` is true. Not proof tests passed; keep CI as the final check. |

Tested templates for Python (`pytest`/`ruff`/`mypy`), Go (`go test`), Rust (`cargo test`), `pnpm` (with Yarn adaptation notes), and local `gitleaks` secret scanning live in [`examples/hooks/README.md`](examples/hooks/README.md).

## Working on the kit

See [`CONTRIBUTING.md`](CONTRIBUTING.md). Run the hook regressions, document/install contracts, and whitespace check before and after a change:

```bash
bash tests/test_hooks.sh
python3 -m unittest discover -s tests -p 'test_*.py'
git diff --check
```

Hook tests use stub tools with no network access and run in CI under `sh`, `bash`, and `dash` on Ubuntu and macOS.

## License

[MIT](LICENSE). Keep the notice with your copy (`INSTALL.md` places it inside the installed skill folder).
