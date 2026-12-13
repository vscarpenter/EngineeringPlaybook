# Spec: Engineering Playbook v2.1 refinements, modular hooks, and layout optimization

Status: approved by user on 2026-12-13.
Risk: high. Modifies agent policy (`AGENTS.md`, `CLAUDE.md`, `SKILL.md`, reference), hook architecture (`.claude/settings.json` + `.claude/hooks/*.sh`), CI workflows, `INSTALL.md`, tests, and deletes closed `tasks/` folders.
Branch: `feat/playbook-v2-refinements` (branched from `main @ 00b08d7`).
Pre-existing untracked files to preserve outside commits: `docs/review-report.html`.

## Goal

Fix verified hook and test defects, close reference reachability and dogfooding gaps, extract modular multi-stack hooks, ship turnkey starter companions (`code-reviewer`, `/qspec`, `/qcheck`), and optimize the single-source root layout so the Engineering Playbook is immediately effective across harnesses and stacks.

## Decisions Confirmed

1. **Layout:** Single-source root layout with readable `.claude/hooks/*.sh`, `examples/`, `CHANGELOG.md`, and a clear cross-harness reference path note (zero duplicate `AGENTS.md` files; preserves v1/v2 `INSTALL.md` upgrade compatibility).
2. **Hooks:** Extract `.claude/settings.json` inline one-liners into `.claude/hooks/*.sh` scripts; add bounded `Stop` failure diagnostics, per-segment `PreToolUse` parsing (fixing quote/cross-command false positives and blocking `--no-verify`, `git tag -d`, `git clean -f`, `git branch -f/-M`, `git checkout -- .`/`git restore .`, `rm -rf .`/`..`, and direct `git commit` on `main`/`master`), and add tested Python, Go, Rust, `pnpm` (with Yarn adaptation notes), and local secret-scan recipes in `examples/hooks/`.
3. **Companions:** Ship `.claude/agents/code-reviewer.md` (read-only, wired to Playbook 6.2) plus `.claude/skills/qspec/SKILL.md` and `.claude/skills/qcheck/SKILL.md`; reword remaining unshipped names in Part 7 as optional DIY examples.
4. **Branch & cleanup:** Execute all 3 phases as structured commits on `feat/playbook-v2-refinements`; archive sanitized `policy-core/spec.md` (removing personal repo reference `gsd-task-manager`) to `docs/specs/2026-11-policy-core.md`; delete closed folders `tasks/policy-core/` and `tasks/unattended-and-pasted-text/`; leave `docs/review-report.html` untracked outside commits.

## Inputs / Outputs

### Phase 1 — Bugs, Dogfooding Hygiene, and Structural CI Contracts
- **Modify `.claude/settings.json`:** Fix `Stop` hook missing-`jq` loop bug (guard `command -v jq` before `stop_hook_active`) and update stale `(AGENTS.md, Security)` / `(AGENTS.md, handoff)` stderr citations. (Later extracted to `.claude/hooks/*.sh` in Phase 2.)
- **Modify `tests/test_hooks.sh`:** Fix line 16 missing-shell reporting bug (`REQ_SH="${HOOK_SH:-sh}"`); add `should_exit_0_when_jq_is_missing_in_stop_hook` and shell-error regression checks.
- **Create `.claude/rules/explainer.md`:** Path-scoped rule (`paths: ["docs/explainer.html"]`) holding the 6 frontend lessons relocated from `tasks/lessons.md`.
- **Modify `tasks/lessons.md`:** Prune from 61 lines (1,157 words) to <= 25 lines (<= 400 words), removing rules already enforced by automated tests and relocated frontend rules.
- **Archive & Delete:** Move sanitized `tasks/policy-core/spec.md` to `docs/specs/2026-11-policy-core.md`; delete `tasks/policy-core/` and `tasks/unattended-and-pasted-text/`.
- **Modify `tests/test_documents.py`:** Add structural integrity tests for:
  1. Every `Playbook N.N` / `Playbook Part N` pointer in `AGENTS.md` resolving to a heading in `engineering-playbook.md`.
  2. Every `(N.N)` cross-reference in `engineering-playbook.md` resolving to a heading.
  3. Every `(AGENTS.md, <section>)` citation in hooks matching a real heading in `AGENTS.md`.
  4. Every `SKILL.md` route matching an existing reference section.
  5. `docs/explainer.html` spine segments matching the reference's top-level Parts/Appendices.
  6. Relative Markdown links in root docs resolving to existing files.
  7. HTML5 structural balance and unique IDs in `docs/explainer.html` via Python `html.parser`.
  8. `tasks/lessons.md` staying within its one-screen budget (<= 35 lines and <= 500 words).
- **Modify `README.md`, `docs/explainer.html`, `.gitignore`:** Fix `README.md` rows 16 & 21; fix `docs/explainer.html` broken local links, wire an accessible `Auto / Light / Dark` theme toggle to the existing `:root[data-theme]` tokens (eliminating dead CSS), and align spine with reference; remove unexplained `.blume/` from `.gitignore`.

### Phase 2 — Reference Reachability, Policy Reconciliation, and Modular Hooks
- **Modify `AGENTS.md`:** Keep strictly `< 1,050` words before `## Project`.
  - Add pointers for `Playbook Part 4` (commits, branches, PRs, ADRs), `Playbook 3.2` (test quality/flaky tests), and `Playbook 1.7` (lessons), plus a concise fallback rule allowing agents to consult `SKILL.md` or the reference TOC for code standards, PR/ADR rules, or edge cases.
  - Restore compact policy clauses for the 4 highest-leverage stranded rules: (a) stop on out-of-ticket auth/secrets/payments/permissions, (b) never widen scope to unblock, (c) vet MCP servers/plugins like dependencies, and (d) declining a `BLOCKING` finding requires evidence.
  - Clarify harness-neutral reference path note (explaining why `.claude/skills/engineering-playbook/` is kept for cross-harness compatibility and noting `CONTRIBUTING.md` holds this repository's own verification commands while adopters fill in `## Project`).
- **Modify `.claude/skills/engineering-playbook/SKILL.md`:** Add routes for `1.1 Orientation`, `1.5 Working in increments`, `1.7 Learning from corrections`, and `1.8 Tool efficiency`.
- **Extract `.claude/hooks/*.sh`:**
  - `.claude/hooks/guard-bash.sh` (PreToolUse): Fail-closed JSON/tool checks; per-segment shell command parsing that prevents quote/grep/commit-message/cross-command-`rm` false positives while blocking force pushes, branch deletion/force-move (`-f`/`-M`), tag deletion (`git tag -d`/`--delete`), hard reset, `git clean -f`, `git checkout -- .` / `git restore .`, `--no-verify`, direct `git commit` on `main`/`master`, `rm -r` on `/`, `~`, `$HOME`, `.`, `..`, and SQL `DROP TABLE`/`DATABASE` outside read-only search/echo/git-commit commands.
  - `.claude/hooks/format-biome.sh` (PostToolUse): Physical-path containment + local `node_modules/.bin/biome`.
  - `.claude/hooks/audit-npm.sh` (PostToolUse): Physical-path containment + root lockfile + `npm audit --audit-level=high`.
  - `.claude/hooks/session-start.sh` (SessionStart): Prints `tasks/lessons.md`, lists `tasks/*/todo.md`, prints last 5 commits.
  - `.claude/hooks/stop-verify.sh` (Stop): Checks `command -v jq` first, honors `stop_hook_active`, runs `npm test` and local `tsc --noEmit`, and emits the last 30 lines of failure output on stderr when exiting 2.
- **Modify `.claude/settings.json`:** Replace inline 1.5 KB commands with clean POSIX dot-source invocations of `"$CLAUDE_PROJECT_DIR/.claude/hooks/<script>.sh"` (PreToolUse fails closed with exit 2 if missing; others exit 0 cleanly if `$CLAUDE_PROJECT_DIR` is unset).
- **Modify `tests/test_hooks.sh`:** Copy `.claude/hooks` into test sandboxes; support `HOOKS_DIR` override; check `.claude/settings.json`, `.claude/hooks/*.sh`, and `examples/hooks/*.sh` for zero `npx`/`pip-audit`; add full unit tests for all new `PreToolUse` and `Stop` behaviors + mutation checks.
- **Create `CHANGELOG.md` and modify `engineering-playbook.md`:** Extract Appendices A & B into `CHANGELOG.md`; link `CHANGELOG.md` from front matter; trim generic model-default textbook basics from Part 2 while preserving concrete thresholds; add concise parallel-worktree & live-service verification guardrails in 1.4/1.6; modernize Part 7 with a multi-harness mapping table and refreshed verification note.

### Phase 3 — Turnkey Companions, Multi-Stack Examples, Install/CI Upgrades, and Pages
- **Create `.claude/agents/code-reviewer.md`:** Read-only subagent (`tools: Read, Grep, Glob`) wired to the Playbook 6.2 review prompt.
- **Create `.claude/skills/qspec/SKILL.md` and `.claude/skills/qcheck/SKILL.md`:** Concise, actionable starter skills for writing high-risk specs (1.3) and running skeptical reviews (1.4 / 6.2).
- **Create `examples/`:**
  - `examples/project-section.md`, `examples/spec.md`, `examples/todo.md`, `examples/adr.md`
  - `examples/hooks/python-verify.sh`, `examples/hooks/go-verify.sh`, `examples/hooks/rust-verify.sh`, `examples/hooks/pnpm-audit.sh`, `examples/hooks/secret-scan.sh` (all zero-download, POSIX-tested in `tests/test_hooks.sh`!).
- **Modify `INSTALL.md`, `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `docs/explainer.html`:** Document `.claude/hooks/` installation & three-way upgrades from v1.0/v2.0 inline hooks, optional companions (`code-reviewer`, `/qspec`, `/qcheck`), `.claude/rules/`, `examples/hooks/`, and GitHub Pages.
- **Create `.github/workflows/pages.yml` and update `.github/workflows/hook-tests.yml`:** Add GitHub Pages deployment for `docs/explainer.html` (opt-in/standard Pages workflow) and run `git diff --check` + hook/doc/install tests.
- **Modify `tests/test_install.py`:** Add fixture-based tests covering symlink resolution, settings JSON upgrade/merging, `.claude/hooks/` layout contracts, and provenance ordering.

## Constraints

- Zero runtime dependencies added for core-only adopters; hooks require only POSIX `sh` (`sh`/`bash`/`dash`), `jq`, `grep`, and `awk` (standard POSIX utilities).
- Zero `npx` or `pip-audit -r` calls anywhere in `.claude/settings.json`, `.claude/hooks/*.sh`, or `examples/hooks/*.sh`.
- Every existing document, install, and hook contract continues to pass (updating only contracts whose underlying design explicitly evolved, such as inline-vs-script hook lookup and Appendices moved to `CHANGELOG.md`).
- `AGENTS.md` stays strictly `< 1,050` words before `## Project`.
- No em dashes (`—`) or en dashes (`–`) introduced into `AGENTS.md`, `CLAUDE.md`, `engineering-playbook.md`, `README.md`, or `INSTALL.md` (matching existing repository style).
- Preserve untracked `docs/review-report.html`; never stage or commit it; never commit to `main` or push without separate confirmation.

## Edge Cases

- `CLAUDE_PROJECT_DIR` unset or pointing to a nonexistent directory: `PreToolUse` fails closed (exit 2); `PostToolUse`, `SessionStart`, and `Stop` exit 0 with zero tool calls.
- `jq` missing from `PATH`: `PreToolUse` fails closed (exit 2); `Stop` exits 0 without looping even when `stop_hook_active` is `true` or `false`.
- Paths with spaces, quotes, globs (`[p]`), backslashes, trailing slashes, embedded newlines, file symlinks, external parent symlinks, and `..` traversal continue passing all 63+ hook tests.
- `PreToolUse` receives multi-line SQL (`psql -c "drop\ntable users;"`), quoted `git -C "dir with spaces" push -f`, benign `grep -n "drop table"`, benign `git commit -m "block git push --force"`, and chained `rm -rf ./build && rm -f ~`.
- Adopter upgrading from v2.0 (inline hooks in `.claude/settings.json`) to v2.1 (`.claude/hooks/*.sh`): `INSTALL.md` explicitly instructs replacing old inline kit handlers with the new script-backed handlers while preserving custom project hooks.

## Out of Scope

- Publishing Git tags or pushing to `origin` / opening a PR (requires separate human confirmation in attended mode).
- Installing `dash` on the host machine (if `dash` is absent locally, note the local gap; CI runs `sh`, `bash`, and `dash` on Ubuntu and macOS).
- Removing or modifying untracked `docs/review-report.html`.

## Acceptance Criteria & Verification Steps

| # | Acceptance Criterion | Verification |
|---|---|---|
| AC1 | `Stop` hook exits 0 when `jq` is missing (including `stop_hook_active: true`) and returns bounded failure diagnostics (<= 35 lines) on test/typecheck failure. | Red/green unit tests in `tests/test_hooks.sh`. |
| AC2 | `PreToolUse` eliminates tested false positives (`grep`, `git commit -m`, cross-command `rm`) and blocks `--no-verify`, `git tag -d`, `git clean -f`, `git branch -f/-M`, `git checkout -- .`/`git restore .`, `rm -rf .`/`..`, and direct `git commit` on `main`/`master`. | Red/green unit tests in `tests/test_hooks.sh` + mutation checks. |
| AC3 | `tests/test_hooks.sh:16` reports the actual missing shell name when invoked with a nonexistent `HOOK_SH`. | Verified directly by invoking `HOOK_SH=nonexistent-shell-xyz bash tests/test_hooks.sh`. |
| AC4 | All shipped hooks (`.claude/hooks/*.sh`) and example multi-stack hooks (`examples/hooks/*.sh`) pass under `sh` and `bash` with zero `npx`/`pip-audit` calls. | `bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`. |
| AC5 | All structural doc/install contracts pass (pointer resolution, hook heading citations, `SKILL.md` routes, explainer spine parity, markdown links, HTML5 parser validation, `tasks/lessons.md` <= 35 lines / <= 500 words, `AGENTS.md` < 1,050 words). | `python3 -m unittest discover -s tests -p 'test_*.py' -v`. |
| AC6 | Closed task folders `tasks/policy-core/` and `tasks/unattended-and-pasted-text/` are deleted; sanitized spec is archived at `docs/specs/2026-11-policy-core.md`; `docs/review-report.html` remains untouched and unstaged. | `git status --short` and `ls tasks/ docs/specs/`. |
| AC7 | Fresh-context independent review checks the full branch diff against the user's request, this spec, and verification evidence. | Dispatched read-only `research` subagent review recorded in `tasks/playbook-v2-refinements/todo.md`. |
