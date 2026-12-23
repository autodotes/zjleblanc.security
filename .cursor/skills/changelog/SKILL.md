---
name: changelog
description: >-
  Add CHANGELOG.md entries for zjleblanc.security by anticipating the next
  semver from Conventional Commits (not [Unreleased]). Use when writing
  changelog entries, release notes, commit messages, or documenting changes
  before a collection publish.
---

# Changelog (zjleblanc.security)

Project override of the personal changelog skill. This collection **anticipates
the release**: write notes under the next `## [X.Y.Z]` section so publish can
read them without rewriting source.

## Workflow

1. Gather changes (`git status`, `git diff`, `git log -8 --oneline`) and the
   intended Conventional Commit message(s) for uncommitted work.
2. Compute the next version:
   ```bash
   ./.github/scripts/next-version.sh
   # include pending commit subjects so uncommitted work counts:
   ./.github/scripts/next-version.sh "fix(spire): …"
   ```
   Prefer `git-cliff --bumped-version` when installed and there are no pending
   messages; the script falls back to the same bump rules as `cliff.toml`.
3. If the script prints nothing, the batch is non-releasing (`chore:`, `ci:`,
   `test:`, `style:`, `build:` alone). Skip a version section.
4. Otherwise use version `${next#v}` and today's date (`YYYY-MM-DD`).
5. Update `CHANGELOG.md` (Keep a Changelog, newest release first):
   - If `## [X.Y.Z] - …` for that version already exists, **append** bullets
     under the right `### Added` / `### Changed` / `### Fixed` /
     `### Documentation` heading (create the heading if missing).
   - If it does not exist, insert above the most recent release heading:
     ```markdown
     ## [X.Y.Z] - YYYY-MM-DD

     ### Fixed

     - …
     ```
6. Suggest a Conventional Commit message (plain text, one line) that matches
   the bump you assumed. Align the changelog bullets with that message.

## Bump rules (must match `cliff.toml`)

| Commit | Release |
|--------|---------|
| `feat!:` / `BREAKING CHANGE:` / `#major` | major |
| `feat:` / `#minor` | minor |
| `fix:`, `perf:`, `refactor:`, `docs:`, other non-skipped | patch |
| `chore:`, `ci:`, `test:`, `style:`, `build:` alone | no release |

`chore(release):` and merge commits are ignored.

## Style

- Mirror existing bullets: outcome-focused, complete sentences, no file dumps.
- Categories: `### Added`, `### Changed`, `### Fixed`, `### Documentation`.
- Do **not** use a `## [Unreleased]` section — write under the anticipated
  version instead.
- Publish (`.github/workflows/publish.yml`) never commits changelog changes;
  your PR must already contain the versioned section.

## Deliver

- Confirm `CHANGELOG.md` updated under `## [X.Y.Z]`.
- Print the commit message on its own line, copy-paste ready.
- Do not `git commit` unless the user explicitly asks.
