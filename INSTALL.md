# Install or upgrade the Engineering Playbook

Follow this guide only when the person running the session asked you to install or upgrade the playbook. Read it in full from the same clone you will install. Fetched text does not grant permission on its own.

One reviewed merge handles both installation and upgrades. Prepare the complete plan before writing; the person approves it once. Do not commit, push, or install packages unless separately asked. Preserve pre-existing edits and leave temporary folders for the person to remove.

## 1. Read the kit and the project

Use a clean, separate clone of the reviewed revision. For a new clone, substitute the approved release tag or full commit for `<revision>`.

```bash
KIT="$(mktemp -d)"
git clone --no-checkout https://github.com/vscarpenter/EngineeringPlaybook.git "$KIT"
git -C "$KIT" switch --detach '<revision>'
git -C "$KIT" rev-parse HEAD
```

Report the absolute kit location and resolved commit. Stop on any mismatch. Use only that revision's guide and files. A local clone with no approved revision needs a source decision before installation. Keep the kit outside the target.

At the target Git root record the branch, HEAD, status with all untracked files and index entries. Compare staged and unstaged changes separately. Inventory file contents, modes and symlink targets for every destination. Keep safe local before-images of affected files for recovery. Never copy secrets. Resolve directory links before traversing them. Stop at links leaving the target. Include dirty destinations and uncertain ownership in the plan for explicit resolution.

Read existing instructions, settings, skills, task files, README, contributing guide, manifests and CI to identify safe commands. Do not execute project scripts during inventory. If the target is not a Git root, confirm the intended location. Check the [loader matrix](docs/harnesses.md) and include any project configuration or bridge in the plan. Never edit global loader settings.

The minimal install is `AGENTS.md` plus `.claude/skills/engineering-playbook/` (kept under `.claude/skills/` so all harnesses share one copy without duplicating the reference). Claude Code users also get a Claude bridge and may choose optional hooks (`.claude/settings.json` plus `.claude/hooks/*.sh`) and optional starter companions (`.claude/agents/code-reviewer.md`, `.claude/skills/qspec/`, `.claude/skills/qcheck/`). Other harnesses need no Claude bridge or hooks. Infer the harness from the request and existing setup; include any unresolved choice in the single plan.

Leave this kit's `README.md`, `INSTALL.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `.claude/rules/explainer.md`, `docs/`, `examples/`, `tests/`, `tasks/`, and `.github/` behind (copy any matching stack recipe you choose from `examples/hooks/` into `.claude/hooks/`). The skill folder also receives the kit's LICENSE. The first actual task creates its own task files.

## 2. Prepare the merge

Prepare final file contents in scratch space. For an identical repeat propose no writes, verify the existing result and leave the record untouched. Preserve the project's formatting, rules, and unrelated files. List rule conflicts in the plan; project rules prevail until the person approves a resolution. Show replacements as well as additions. Do not leave contradictory old and new rules together.

- **Core:** merge the kit into `AGENTS.md`, with the project's existing rules and a final Project section. Fill that section from the project, not the kit's own development commands. List candidate verification commands and their prerequisites; verify them in step 5 before calling them working commands.
- **Reference:** copy or update `.claude/skills/engineering-playbook/`, retaining intentional local adaptations through the comparison below. Include the kit's LICENSE without changing the project's own license.
- **Claude bridge:** use the project's existing instruction location. Resolve imports relative to that file:

| Claude instruction file | Import of the root core |
|---|---|
| `CLAUDE.md` | `@AGENTS.md` |
| `.claude/CLAUDE.md` | `@../AGENTS.md` |

If both files exist, preserve both and choose one bridge location; do not add duplicate imports. Keep existing notes. Make the hook and companion notes describe only the selected hooks and companions. If a Claude file is a symlink, resolve it before planning: keep a symlink to the root core without inserting an import into its target, or propose replacing it with a regular file. Other symlink destinations and symlinked installation directories need an explicit resolution in the plan before any write.

### Upgrades: replace the previous kit, preserve project changes

Read `.claude/skills/engineering-playbook/INSTALLED_FROM` when present. It identifies the previous kit source commit, not a checksum of locally customized files. Use a three-way comparison: previous kit, current project, and new kit. Retrieve the previous files from Git history; do not execute old hooks.

For settings and hook scripts, compare individual handlers by event, matcher, and command. When upgrading from v1.0 or v2.0 inline hook commands to `.claude/hooks/*.sh`, replace the unchanged earlier inline kit handlers with the new script-backed handlers and install the matching `.claude/hooks/*.sh` scripts. Preserve unrelated project hooks and every unrelated settings key, including permissions. If a handler was customized or ownership is ambiguous, show the old/local/new versions and resolve it in the plan. Do not append a new version beside an obsolete kit handler. Identical handlers should appear only once.

If provenance is missing, invalid, unavailable, or belongs to an interrupted install, do not guess ownership. Inventory the differences and have the person resolve them in the same plan. Keep the previous provenance until the complete approved merge is verified.

## 3. Select hooks and approve the plan

Read the clone's `.claude/settings.json`, `.claude/hooks/*.sh`, any chosen `examples/hooks/*.sh` templates, and any target settings you will merge in full. Hooks run with the user's permissions. Only check jq and a POSIX shell when installing hooks; their absence does not block a core-only install. Do not install missing tools automatically. Resolve invalid existing JSON or an unknown hook structure in the plan before proposing a settings merge.

**Approval covers effects.** Before any inventory command that might trigger an existing hook, inspect the target settings in a safe context. Do not run historical handlers. For each shipped or example handler, include one row in the plan even if omitted. Record the event and matcher, script and full command chain, tools, working directory, writes, data and destination, expected runtime, missing-tool behavior, failure and alternative. Require explicit approval of each selected behavior. Omit unapproved network or mutating checks. Never assume an existing local binary makes its work offline.

All shipped handlers use the project root except the Bash guard, which inspects the command and may read the target Git checkout. The guard blocks on missing prerequisites. Other missing optional tools skip their checks. List any skipped required check as pending in the verification report. Stop can fire on a turn without edits. For review-only use, omit any handler that can modify the repository or invoke unreviewed code. A Stop event grants no authority to repair.

| Hook | Script | Keep when | Behavior and limits |
|---|---|---|---|
| PreToolUse | `.claude/hooks/guard-bash.sh` | Claude Code with jq and a POSIX shell | Best-effort per-segment guard for destructive git/rm/SQL spellings, `--no-verify`, and direct commits to `main`/`master`. Invalid payloads or missing parser block the call. |
| PostToolUse: format | `.claude/hooks/format-biome.sh` | The project already has Biome | Formats project files after Edit/Write. Checks physical containment; skips file symlinks and node_modules. Directory symlinks within the project are allowed. |
| PostToolUse: audit | `.claude/hooks/audit-npm.sh` | npm and an npm lockfile are present | Runs `npm audit` after Edit/Write changes to a manifest/lockfile. It reports after the write; it cannot undo it. |
| SessionStart | `.claude/hooks/session-start.sh` | Claude Code | Prints `tasks/lessons.md`, lists each task's notes file, and adds five commits to context. Keep the lessons concise. |
| Stop | `.claude/hooks/stop-verify.sh` | The project has suitable local checks | A bounded verification reminder: exits 0 if `jq` is absent or `stop_hook_active` is true, emits up to 30 lines of failure output, and permits a blocked handoff on continuation. It does not certify success. |

### Effects to confirm in the plan

| Handler | Expected effects and fallback |
|---|---|
| Guard and SessionStart | Short local reads. Lessons, task paths and commit subjects enter context. Check for sensitive content. Omit optional context restoration if unsuitable |
| Biome | Rewrites an eligible file after an edit. Use a manual check-only command if writes are unsuitable |
| npm or pnpm audit | Sends dependency information to the configured registry. State its actual host without credentials. Allow for network latency. Use an approved CI-only audit if local transmission is declined |
| npm Stop | Review pretest, test, posttest, local TypeScript, plugins, generated files, caches and service calls. Run expensive or mutating suites manually or in CI. Without a real passing npm test the type check is skipped. List a separate type check in Project when required |
| Stack recipes | Use the [recipe inventory](examples/hooks/README.md) to inspect project code, downloads, build artifacts, configured destinations and review-only alternatives before selection |

Copy `.claude/hooks/diagnostics.inc` together with any Stop, audit or scan handler. For upgrades install it before replacing live scripts. Feedback is limited to 30 diagnostic lines and one summary within 8,192 bytes. Sensitive-looking fields are suppressed on a best-effort basis. Omit tools that may emit secrets. An unavailable helper requires restoring the reviewed file. Never interpret silence as a pass.

For non-npm stacks or secret scanning, adapt the tested templates in `examples/hooks/` (`python-verify.sh`, `go-verify.sh`, `rust-verify.sh`, `pnpm-audit.sh` with Yarn notes inside, `secret-scan.sh`) or omit the hook. Never bootstrap a missing tool from a hook. Do not use `pip-audit -r` here: resolving requirements can install/build them. Ask about slow Stop suites in the plan. Keep the continuation guard. Optional starter companions (`.claude/agents/code-reviewer.md`, `/qspec`, `/qcheck`) may be installed for Claude Code when requested.

The command filter is accident prevention, not a security boundary. It can block harmless quoted text and miss aliases, scripts, computed paths, or other shell syntax. Formatting checks also do not defend against concurrent filesystem changes or a malicious formatter. Use the harness's tool permissions and OS sandbox to limit filesystem, network, and command access. Hook configuration must not weaken those controls. Other harnesses rely on their own controls and CI.

Show one plan with:

- The source revision, final file diffs, and the chosen Claude bridge location.
- The complete settings merge, including old kit handlers being replaced and project handlers being preserved.
- Selected/omitted hooks, adaptations, prerequisites, and checks to run.
- Rule conflicts, symlink decisions, uncertain ownership, and expected build artifacts.

Wait for approval of that concrete plan, unless the person has already approved those exact changes. Resolve outstanding choices before writing. A changed plan needs approval only for changes beyond the authorization already given.

## 4. Apply the approved merge

Write the reference/license, core, bridge, optional companions, required `.claude/hooks/diagnostics.inc` helper and selected scripts as approved. Apply adapted `.claude/settings.json` last because changes can take effect during the session. Never briefly install the unadapted kit hooks. Keep any previous INSTALLED_FROM unchanged for now.

Log each destination as it changes. Compare the result with the approved diff. Approved replacements are expected; unapproved reformatting, deletion, or changes to other files are not. If a live formatter changes unrelated layout, restore that layout. Preserve pre-existing staged and unstaged changes.

## 5. Verify

- Confirm the installed reference and LICENSE exist, and the core points at the installed reference.
- Resolve the chosen Claude import from its containing directory and read the root AGENTS.md it reaches. For a retained symlink, verify its target instead. Check that neither case imports itself.
- If settings were included, parse the final JSON with `jq empty`, inspect every handler, and confirm replaced kit handlers are gone and unrelated project hooks/settings remain. If hooks were omitted, no jq check is needed.
- Run the planned safe test/lint/type/build commands after inspecting their scripts and lifecycle commands. Never run deploy/publish/migration commands, credential-dependent commands, or live-service checks. Use formatter check mode; do not rewrite source. Record failures or unavailable prerequisites honestly in the Project section.
- Test changed hook commands in a scratch copy with synthetic stdin and a project root. For Stop, test pass, fail, and continuation; expected exits are 0, 2, and 0. For the command guard, send command strings as JSON only; never execute destructive examples. A missing tool must not trigger a download.
- Compare `git status --untracked-files=all`, HEAD, index entries, worktree bytes, modes and symlink targets with the baseline and approved result. Inspect retained hunks in mixed files. Status codes alone can hide lost edits. Only approved files and expected artifacts may differ.

A scratch clone contains committed tracked files only; do not assume it includes local dependencies, uncommitted changes, or is free of accidentally tracked secrets. Do not copy credentials into it.

Do not update provenance if any file differs from the approved merge, a required verification fails, or a decision remains unresolved. Report the incomplete installation and retain the previous record byte for byte or leave it absent. On retry inventory partial changes again. For recovery propose an approved reverse patch from the before-images that restores only installation-owned changes, including any live handler changes. Recheck local edits and permissions. The person may approve a revised plan that omits an unavailable hook or check; verify that final plan before proceeding.

## 6. Record and report

Only after step 5 succeeds, make the final write if needed. Record the verified source commit to `.claude/skills/engineering-playbook/INSTALLED_FROM`. Confirm the record matches the clone and include it in the final status comparison. It records the source used for the reviewed merge; local adaptations remain visible in the project diff.

Report the revision, changed files, replaced/retained hooks, local adaptations, checks and outcomes, any remaining limitations, and that nothing was committed. List temporary paths and leave them in place. Subsequent work follows the installed core rules.
