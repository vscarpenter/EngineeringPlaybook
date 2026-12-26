# Changelog

All notable changes to the Engineering Playbook are recorded here. Git history carries commit-level detail.

## 2.2 (December 2026)

[v2.2.0](https://github.com/vscarpenter/EngineeringPlaybook/releases/tag/v2.2.0) · [Changes since v2.1.0](https://github.com/vscarpenter/EngineeringPlaybook/compare/v2.1.0...v2.2.0) · [Verification results](tasks/playbook-v2-2/verification.md)

- Standalone reviews, including `/qcheck`, end with findings. Supply the actual committed, staged, unstaged and relevant new files for the requested scope. Only an authorized implementation can apply the fixes.
- Treat approval rules, agent authority and hook execution as high-risk. See the [routine fix](examples/routine-fix.md) and [payment recovery example](examples/spec.md).
- Follow the [upgrade guide](INSTALL.md) from one reviewed revision. Compare the previous kit, local edits and proposed files. Preserve customized handlers and record the source last. Check [loader configuration and evidence](docs/harnesses.md) before relying on automatic discovery.
- Review each hook’s writes, lifecycle scripts and network effects. Install `.claude/hooks/diagnostics.inc` before updating Stop, audit or scan scripts. Failure feedback is limited to 8,192 bytes including the summary. Redaction is best effort. Omit handlers that may expose unsafe output. The [Go and Rust recipes](examples/hooks/README.md) support restricted dependency resolution with `PLAYBOOK_OFFLINE=1`. Tests and build scripts still need independent network controls. The npm Stop hook rejects invalid manifests and checks TypeScript only after a passing test with both local prerequisites. Run skipped required checks separately.
- The explainer links to individual failure panels and distinguishes routine reports from high-risk completion. Maintainers can [replay the evaluation](docs/evaluation.md) and verify event routing and workflow references.

## 2.1 (December 2026)

- **Modular hook scripts.** Extracted inline commands from `.claude/settings.json` into readable POSIX scripts under `.claude/hooks/` (`guard-bash.sh`, `format-biome.sh`, `audit-npm.sh`, `session-start.sh`, `stop-verify.sh`), with copy-paste wiring snippets for multi-stack templates in `examples/hooks/README.md`.
- **Hook fixes and hardening.** Fixed `Stop` continuation loop when `jq` is absent, added bounded failure diagnostics (last 30 lines), fixed `PreToolUse` quote, comment, redirection, continuation, and cross-command edge cases (removing the `awk` dependency), added guards for `git tag -d/-f`, `git branch -f/-M/-C`, `git clean -f`, `git checkout -f/-B/.`, `git restore .`, `--no-verify`, `core.hooksPath`, `rm -rf .`/`..`, and direct commits to `main`/`master`, and tightened `examples/hooks/secret-scan.sh` with `--redact` and real `git commit` command detection.
- **Reference reachability and reconciled policy.** Restored `Playbook Part 4`, `3.2`, and `1.7` pointers plus stranded v2.0 policy clauses in `AGENTS.md` (staying under 1,050 words); added missing Part 1 routes (`1.1`, `1.5`, `1.7`, `1.8`) to `SKILL.md`.
- **Turnkey companions and multi-stack examples.** Shipped read-only `.claude/agents/code-reviewer.md`, `/qspec`, `/qcheck`, `.claude/rules/explainer.md`, worked `examples/` artifacts, and tested Python/Go/Rust/pnpm/secret-scan hook templates under `examples/hooks/`.
- **Cleaner reference and docs.** Moved historical Appendices A and B here, trimmed generic textbook rules from Part 2, modernized Part 7 with a multi-harness mapping table, added worktree and live-service verification guardrails, wired the explainer theme toggle, and added structural CI contract tests.

## 2.0 (November 2026)

- **The always-on core is policy only.** `AGENTS.md` dropped code-craft, test-style, and size rules that current models follow by default or that hooks and linters enforce. Parts 2 and 3 keep them as on-demand reference.
- **Process scales with risk, not size.** The five-condition trivial test is gone. A change is high-risk when it can lose data or touches an interface, schema, auth, secrets, payments, permissions, infrastructure, CI, or dependencies (1.3). Specs, independent review, and the Definition of Done apply to high-risk work.
- **Unattended authority is explicit.** An unattended run may commit, push to the task branch, and open a PR. Merging, auto-merge, releases, and deploys need separate authorization (1.2).
- **Stop conditions pause a step.** The trigger is two unsuccessful approaches to one blocker or three failures of one gate. Independent work continues (1.2).
- **Task files live in per-task folders.** `tasks/<issue-or-task-id>/spec.md` and `todo.md` replace the root files, so parallel sessions do not overwrite each other. `tasks/lessons.md` stays at the root (1.6).
- **Lessons need the user's confirmation.** Unattended runs propose them in the PR (1.7).
- **Dependencies need explicit approval** (1.9), and data-loss changes need a confirmed recovery plan (1.3).
- **Test-first is unchanged.** Every change to executable behavior still gets a red and a green run (3.1).
- **Upgrading from 1.0.** Move any root-level `tasks/spec.md` or `tasks/todo.md` into its task's folder. The `SessionStart` hook prints `tasks/lessons.md` and lists per-task notes; it no longer prints root-level task files.

## 1.0 (from Code Standards & Agentic Guidance v14.0)

- **Renamed** to Engineering Playbook and reset to v1.0 to reflect end-to-end specification, build, verification, and handoff discipline.
- **Split by audience.** Parts 1 through 5 and 8 address agents. Parts 6 and 7 address humans; agents open only needed or explicitly referenced sections.
- **New always-on core.** `AGENTS.md` carries distilled rules for any harness; `CLAUDE.md` imports it with `@AGENTS.md` and adds Claude-only notes.
- **Unattended mode** (1.2) with explicit stop conditions.
- **Agent security** (1.9): untrusted content, secrets in context, MCP and plugin vetting, destructive operations, scope of instruction files.
- **Stale technical items corrected.** `$CLAUDE_FILE_PATH` replaced with stdin JSON and `jq`; `.claude/commands/` marked legacy in favor of skills; `.claude/rules/` added; hook exit codes documented; `SessionStart` with `compact` matcher added; `model` frontmatter updated.
- **Model-specific guidance removed.** Replaced by a standing rule to keep model quirks out of permanent documents.
- **Environment-specific tooling moved** to the Project section of `AGENTS.md`.
- **De-duplicated** and added flaky-test rules, independent review before PR, `tasks/` lifecycle, and `[Team]` tags.
