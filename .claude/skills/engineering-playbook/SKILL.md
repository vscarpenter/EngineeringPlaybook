---
name: engineering-playbook
description: Full Engineering Playbook reference (orientation, spec workflow, verification, incremental cycles, TDD, code standards, git and PR rules, ADRs, Definition of Done, unattended-mode stop conditions, agent primitives). Use when AGENTS.md points to a playbook section, when planning high-risk work, when writing a spec or ADR, when checking a PR against the Definition of Done, or when unsure how a core rule applies to an edge case.
---

# Engineering Playbook

The always-on rules are already in context from `AGENTS.md`. Do not re-read them. Open `references/engineering-playbook.md` and read only the section you need:

| Need | Section |
|---|---|
| First-write repo orientation, resume sequence, style precedence | 1.1 Orientation |
| Deciding attended vs unattended, stop conditions | 1.2 Operating modes |
| Deciding whether work is high-risk, writing or updating a spec | 1.3 Spec-driven development |
| Choosing a verification method, live-service safety, elegance check, independent review | 1.4 Verification first |
| Small increments, cadence of affected checks vs full suite | 1.5 Working in increments |
| `tasks/` file lifecycle, worktree coordination, handoff block, context budget | 1.6 Context, commits, and handoff |
| Adding or confirming standing rules in `tasks/lessons.md` | 1.7 Learning from corrections |
| Parallel tool calls, search, bulk edits, timeouts, subagent threshold | 1.8 Tool efficiency |
| Untrusted content, secrets, dependencies, MCP vetting, destructive operations | 1.9 Agent security |
| Naming, types, structure, dependencies, error handling, app security | Part 2 Code Standards |
| Red/green/refactor details, test quality, flaky tests | Part 3 Testing |
| Commit format, branch naming, PR checklist, ADR template | Part 4 Git, Reviews, and Decisions |
| Final checklist before calling work done | Part 5 Definition of Done |
| Prompt templates (spec, implementation, review, debug, architecture) | Part 6 (human-facing) |
| Skills, rules, memory files, subagents, hooks, harness mapping | Part 7 (human-facing) |
| Fast scan for smells | Part 8 Red Flags |

## Gotchas

- Parts 6 and 7 are for the human running the harness. Agents may read an explicitly referenced prompt or section (such as the review prompt in 6.2), or use them when asked to build a skill, hook, or prompt.
- The Project section of `AGENTS.md`, not this playbook, lists the verification tools available in this repository.
- When the playbook and the existing codebase disagree on style, the codebase wins (1.1).
