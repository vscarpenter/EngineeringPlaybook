---
name: qcheck
description: Review a committed PR, local edits, or both against the original request and evidence. Use for standalone review or the independent review gate during an authorized implementation (Playbook 1.4 and 6.2).
---

# Quick Check (`/qcheck`)

A standalone review is read-only for both caller and reviewer. A finding grants no new authority.

## Collect the requested changes

1. Identify the request in the user's own words, the scope, the applicable spec and the verification evidence. Use red/green results for changed behavior, before/after checks for refactors and link/example checks for documentation.
2. Resolve the base and head locally for a PR. For local work distinguish the index from the working tree. If scope is ambiguous and affects coverage, follow Playbook 1.2.
3. Provide the actual patch for each requested layer. State the resolved revisions, paths examined and omissions. Preserve distinct staged and unstaged hunks even when their net effect cancels.

| Scope | Material to inspect |
|---|---|
| Committed PR | `git diff <base>...HEAD` with the verified base substituted. Exclude local edits |
| Local only | `git status --short --untracked-files=all`, `git diff --cached` and `git diff`. Inspect relevant untracked files individually |
| Combined | Both sets, labeled by origin, including any overlapping paths |

Keep unrelated and sensitive material out of the packet. Flag missing base, binary content, unsafe paths or unavailable evidence. Never call incomplete coverage clean.

## Return findings

Give the original request, actual patches, spec and evidence directly to the read-only `code-reviewer` in a fresh context. Use a separate pass labeled self-review if unavailable. Apply the review prompt in Playbook 6.2. Report every finding with severity, location, impact, failure scenario and proposed remedy, or report no findings. State gaps either way.

**Standalone review. Stop here.** Make no repairs, notes, staging changes, commits, PR edits or other writes.

## Authorized implementation only

Only the implementing parent may address valid in-scope findings. Rerun affected checks and obtain one scoped re-review of blocking fixes. A remaining or new blocker pauses the affected work. Declining a blocker requires disproof and, when attended, human confirmation. When unattended place the finding and evidence first in the PR description.

Record dispositions in existing task notes and the PR description within the session's authority. PR writes need separate authorization unless already permitted by the task and mode. Otherwise return proposed text locally.

## Gotchas

- Use only Read, Grep and Glob for the reviewer. An instruction to avoid writes does not restrict an unrestricted shell.
- A file list cannot establish what changed. When a layer is unavailable, identify it explicitly.
