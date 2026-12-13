# Example: Filled `## Project` section for `AGENTS.md`

Replace the placeholder `## Project` section in your repository's `AGENTS.md` with concrete commands, checks, and gotchas. Keep it under 40 lines.

```markdown
## Project

- Test, lint, typecheck, and build commands (run from repo root):
  - Unit tests: `npm test` (affected file: `node_modules/.bin/vitest run <path>` or `node --test <path>`)
  - Typecheck: `node_modules/.bin/tsc --noEmit`
  - Format check: `node_modules/.bin/biome check .`
  - Build: `npm run build`
- Required PR checks, reviewers, and CI:
  - GitHub Actions workflow `.github/workflows/ci.yml` (`test`, `typecheck`, `audit`).
  - Required reviewer: `@acme/platform-team` via `CODEOWNERS`.
- Data-loss paths and recovery tools:
  - Postgres migrations in `db/migrations/` (run via `scripts/migrate-dry-run.sh` on a disposable copy first; snapshots in `s3://acme-db-backups/`).
- Repository-specific gotchas:
  - Never run `npm run seed:prod` locally; use `npm run seed:dev` against local Docker Postgres only.
  - Generated OpenAPI types live in `src/api/generated.ts`; regenerate with `npm run gen:api` instead of hand-editing.
```
