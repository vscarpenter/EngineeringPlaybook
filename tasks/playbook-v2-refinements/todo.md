Risk: high. Rewrites agent policy, extracts hook scripts, updates CI/install contracts, adds starter companions/examples, and deletes closed task folders.

# Todo: Engineering Playbook v2.1 refinements and layout optimization

Branch: `feat/playbook-v2-refinements`. Baseline: `00b08d7` (32 Python contracts passing, 63 Bash hook tests passing under `sh` and `bash`; untracked `docs/review-report.html` preserved outside commits).
Spec: `tasks/playbook-v2-refinements/spec.md`.

## Plan

### Phase 0: Spec approval
- [x] Create task branch `feat/playbook-v2-refinements`.
- [x] Write high-risk spec (`tasks/playbook-v2-refinements/spec.md`) and plan (`todo.md`).
- [x] Obtain user approval of `spec.md` before modifying shipped files.

### Phase 1: Critical bugs, dogfooding hygiene, and structural CI contracts
- [x] Write failing tests first (red run): `Stop` missing-`jq` test, missing-shell error test, and 8 new structural contracts in `tests/test_documents.py`.
- [x] Fix `tests/test_hooks.sh:16`, fix `Stop` missing-`jq` & stale citations in `.claude/settings.json`.
- [x] Create `.claude/rules/explainer.md`; prune `tasks/lessons.md` under 25 lines / 400 words.
- [x] Archive sanitized `tasks/policy-core/spec.md` to `docs/specs/2026-11-policy-core.md` and delete closed `tasks/policy-core/` and `tasks/unattended-and-pasted-text/`.
- [x] Fix `README.md` rows 16 & 21, `docs/explainer.html` theme toggle/links/spine, and `.gitignore` (`.blume/`).
- [x] Run green verification and commit Phase 1 (`fa3a12a`).

### Phase 2: Reference reachability, policy reconciliation, and modular hooks
- [x] Write failing tests first (red run) for extracted `.claude/hooks/*.sh`, bounded `Stop` diagnostics, `PreToolUse` quote/segment parsing & new guards, and updated core/router contracts.
- [x] Extract `.claude/hooks/{guard-bash,format-biome,audit-npm,session-start,stop-verify}.sh` and update `.claude/settings.json`.
- [x] Update `AGENTS.md` (< 1,050 words), `SKILL.md` (add 1.1/1.5/1.7/1.8), `engineering-playbook.md` (trim Part 2 basics, add 1.4/1.6 worktree/live-probe rules, modernize Part 7, extract Appendices A & B), and create `CHANGELOG.md`.
- [x] Run green verification + hook mutation checks and commit Phase 2 (`13726f3`).

### Phase 3: Turnkey companions, multi-stack examples, install/CI polish
- [x] Write failing tests first (red run) for companion subagent/skills, `examples/hooks/*.sh`, and `tests/test_install.py` contracts.
- [x] Create `.claude/agents/code-reviewer.md`, `.claude/skills/qspec/SKILL.md`, `.claude/skills/qcheck/SKILL.md`.
- [x] Create `examples/{project-section,spec,todo,adr}.md` and `examples/hooks/{python-verify,go-verify,rust-verify,pnpm-audit,secret-scan}.sh`.
- [x] Update `INSTALL.md`, `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `docs/explainer.html`, `.github/workflows/hook-tests.yml`, and create `.github/workflows/pages.yml`.
- [x] Run full verification suites + `git diff --check` and commit Phase 3 (`74397ad`).

### Phase 4: Independent review, fixes, and re-review
- [x] Run fresh-context read-only review (`research` subagent) against the user's request, `spec.md`, full diff (`main...HEAD`), and verification evidence.
- [x] Fix all 6 BLOCKING, 9 IMPORTANT, and 7 NIT findings with red/green regression tests and commit fix diff (`4e19474`).
- [x] Run scoped independent re-review of `4e19474`, pause per Playbook 1.4 rule 5 for user direction, fix all 5 BLOCKING, 4 IMPORTANT, and 4 NIT re-review findings, and commit with full green verification.

## Red and green evidence

### Phase 1
- Red (`bash tests/test_hooks.sh`): 63 passed, 2 failed (`should_exit_0_when_jq_is_missing_in_stop_hook` exited 2 instead of 0; `should_report_the_requested_missing_shell_name` printed `no such shell: sh`).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 41 tests, 6 failures (`dead data-theme CSS`, missing `Appendix B` in spine, stale `Security` and `handoff` hook citations, `tasks/lessons.md` 61 > 35 lines, README missing pasted text / verification steps).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 65 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 41 tests, OK. `tasks/lessons.md` pruned to 20 lines / 276 words; explainer JS passed `node --check`; `git diff --check` clean.

### Phase 2
- Red (`bash tests/test_hooks.sh`): 65 passed, 6 failed (modular hooks missing, Stop output dropped, false positives on benign phrases, missing guards on tag/clean/branch-force/worktree/no-verify/main-branch commits).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 46 tests, 7 failures (missing `CHANGELOG.md`, missing `AGENTS.md` pointers & reconciled rules, unrouted `1.5`/`1.7`/`1.8`, missing worktree/live-service/multi-harness content).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 71 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 46 tests, OK. `AGENTS.md` before `## Project` is 1,033 words (< 1,050); zero em/en dashes; `git diff --check` clean.
- Hook mutations tested on copies via `HOOKS_DIR=<copy>`: removing `jq` guard, dropping `tail` diagnostics, disabling `main`/`master` branch check, disabling `--no-verify`, disabling `tag -d`, and disabling `clean -f` all killed by `tests/test_hooks.sh`.

### Phase 3
- Red (`bash tests/test_hooks.sh`): 71 passed, 5 failed (all 5 missing `examples/hooks/*.sh`).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 53 tests, 9 failures (missing `code-reviewer.md`, `qspec`, `qcheck`, 4 `examples/*.md`, `pages.yml`, and `INSTALL.md` modular-hooks/companions coverage).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 76 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 53 tests, OK. `jq empty .claude/settings.json` exit 0; zero em/en dashes; `git diff --check` clean.

### Phase 4 (Review Fixes)
- Red (`bash tests/test_hooks.sh`): 71 passed, 10 failed (apostrophe comments, empty quoted args, piped SQL / shell keywords / wrapped commands, attached Git option values, `core.hooksPath` / multi-slash `rm` / pathspec wipes, Stop citations, `python-verify.sh` `mypy` gating + `.venv/bin/`, `secret-scan.sh` `--redact`).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 54 tests, 7 failures (CI no-op `git diff --check`, Stop hook citations, explainer `#theme-toggle` static `aria-label` / `hidden`, `INSTALL.md` / `CLAUDE.md` leave-behind & generic rule example).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 81 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 54 tests, OK. Both `<script>` blocks in `docs/explainer.html` pass `node --check`; `git diff --check main...HEAD` clean.

### Phase 4b (Scoped Re-Review Fixes)
- Red (`bash tests/test_hooks.sh`): 80 passed, 7 failed (quoted Git options, optional-arg/boolean `commit`/`branch` flags, redirection `&`, `\<newline>` continuations, missing-`awk` PATH, `--config-env`/brace/subshell/long-wrapper/ANSI-C `$'...'`/force-tag/checkout `-B`/multi-slash pathspecs, and `[mypy]` in `setup.cfg`).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 87 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 54 tests, OK. `sh -n` clean on all 10 hook scripts; `jq empty` exit 0; `git diff --check main...HEAD` clean.

## Review

### First independent review (`648b4e9f`, fresh read-only context on `main...74397ad`)
Found 6 BLOCKING, 9 IMPORTANT, 7 NIT. All 22 findings fixed:
- **B1** (apostrophe `#` comment bypassing `guard-bash.sh`): added `.cmt` state + `__OK__` sentinel in `jq` tokenizer; added regression tests.
- **B2** (`IFS` tab collapsing & `-m""` bypassing `--no-verify`/`git -C`): replaced `@tsv` with `\u001f` Unit Separator + `Q`/`U` quote-presence token prefix so empty quoted args never collapse and attached empty quotes don't consume the next arg.
- **B3** (piped SQL `echo|printf | psql`, shell keywords `if/then`, wrapper flags `sudo -u`/`env -i`/`nohup`/`time`/`xargs`): tracked single-`|` vs `||` piping per segment and stripped shell keywords and wrappers with flags.
- **B4** (attached Git short-option false positives & case-insensitive flags): added case-sensitive `guard_scan_short_cluster` stopping at `--` and arg-taking flags (`-m"rename"`, `-uno`, `tag -m "-d"`, `push -ofoo`, `branch -mdev`).
- **B5** (`secret-scan.sh` leaking raw secrets into stderr): switched to `gitleaks git --pre-commit --staged --redact --no-banner`.
- **B6** (CI bare `git diff --check` no-op): updated `.github/workflows/hook-tests.yml` to `fetch-depth: 0` and diff against PR `base.sha...HEAD` or Git empty tree.
- **I1–I9 & N1–N7**: updated all Stop hooks to cite `(AGENTS.md, Verification and review)` and verified in `test_documents.py`; replaced tautological `test_install.py` tests with real settings/script/INSTALL contracts; fixed `#theme-toggle` accessibility (`hidden` + dynamic visible label + FOUC `<head>` script) and explainer `.claude/hooks/` mentions; removed repo-only `explainer.md` from `CLAUDE.md` and added `.claude/rules/explainer.md` + `CONTRIBUTING.md` to `INSTALL.md`'s leave-behind list; restored sanitized contract table in `docs/specs/2026-11-policy-core.md`; gated `mypy` and preferred `.venv/bin/` in `python-verify.sh`; expanded example-hook and `tsc` bounded-output (`<= 35` lines) tests; added Yarn adaptation notes in `pnpm-audit.sh` & `INSTALL.md`; added `core.hooksPath` check, relative `git -C` composition, multi-slash `rm`, `checkout`/`restore` pathspecs, `CDPATH= cd --`, `node_modules/.bin/vitest`, and `.claude/hooks/` scope note.

### Scoped re-review of `4e19474` (`38ef59f2`, fresh read-only context on `74397ad..4e19474`)
Confirmed B1, B5, and B6 resolved; reported 5 BLOCKING, 4 IMPORTANT, and 4 NIT findings (paused per Playbook 1.4 rule 5; user approved fixing all 13 findings):
- **BLOCKING #1** (`Q`/`U` gating broke quoted Git options like `git "-C" . push --force` and `git commit "-m" "-n"`): replaced `Q`/`U` with constant `T` token prefix + `\u001f` delimiter so empty args stay preserved without breaking quoted options.
- **BLOCKING #2** (`commit -S`/`-u`/`--untracked-files` and `branch -m`/`-c`/`-C` flag misclassifications): separated mandatory-arg short options (`mFCct`, `u`) from optional-attached short options (`uS`), removed `--untracked-files` from shift list, updated `branch` danger chars to `dDfMC`, and replaced invalid `git branch -mdev` test.
- **BLOCKING #3** (unquoted `&` in `2>&1`/`&>`/`<&` splitting segments mid-command): tokenizer keeps `&` inside redirections when preceded by `>`/`<` or followed by `>`, and skips redirection tokens in `git`/`rm` parsers.
- **BLOCKING #4** (`\<newline>` line continuation emitting `"U "`): elided `\<newline>` completely per POSIX shell semantics.
- **BLOCKING #5** (unguarded `awk` in `guard_scan_short_cluster`): replaced with pure POSIX `${gsc_rest%"${gsc_rest#?}"}` (zero `awk` dependency, zero forks, no `dash` UTF-8 mismatch).
- **IMPORTANT #1–#4**: added `--config-env` `core.hooksPath` check, brace-group `{`/`}` and subshell `(` / `)` handling, long wrapper flags (`--user`, `--unset`, `--max-args`, `-a`), ANSI-C `$'...'` quote escaping, multi-slash `checkout`/`restore` pathspecs, `checkout -B`, and `tag -f`.
- **NIT #1–#4**: added `[mypy]` in `setup.cfg` check to `python-verify.sh`, passed `BASE_SHA` via `env:` in `.github/workflows/hook-tests.yml`, checked all `<script>` blocks in `test_documents.py`, and tightened `python-verify` and `pnpm-audit` test assertions.

## Remaining verification gaps

- **`dash` and macOS BSD tools:** `dash` is not installed on this Linux host (`/usr/bin/sh` symlinks to `bash`); `dash` and macOS (`bash 3.2` + BSD `awk`/`grep`/`tail`) will be exercised by GitHub Actions CI once pushed.
- **`INSTALL.md` fresh-agent dry runs:** per `CONTRIBUTING.md:15`, fresh-agent dry runs against clean and previously configured fixture repos should be run before merging.
- **Browser check of `docs/explainer.html`:** HTML5 parser balance and `node --check` passed locally, but live desktop/mobile visual & keyboard rendering (including the new `#theme-toggle`) has not been checked in a browser yet.

## Resuming From Here

- Last verified state: all 87 hook tests (`sh` and `bash`) and 54 Python document/install contracts pass; `sh -n` clean on all 10 hook scripts; `git diff --check main...HEAD` clean; all findings from both independent review passes resolved; `docs/review-report.html` preserved untracked outside commits.
- Open decisions: confirm whether to run optional `INSTALL.md` dry runs / browser visual check or push `feat/playbook-v2-refinements` and open a PR (where CI will also exercise `dash` and macOS BSD tools).
- Next action: await user go-ahead to push `feat/playbook-v2-refinements` and open a PR (or run additional checks).
