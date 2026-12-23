#!/usr/bin/env bash
# Write release notes for a version without modifying any source files.
#
# Usage: release-notes.sh <version-without-v> <notes-output-file>
#
# Preference order:
# 1. An existing "## [<version>]" section in CHANGELOG.md (anticipated in the PR)
# 2. git-cliff output from commits since the last tag
#
# CHANGELOG.md is never written. Prefer anticipating the version under
# "## [<version>]" in the shipping PR (see .cursor/skills/changelog).
set -euo pipefail

VERSION="${1:?version required}"
NOTES_FILE="${2:?notes output file required}"
CHANGELOG="${CHANGELOG:-CHANGELOG.md}"

extract_section() {
  # $1 is a semver like "1.2.3" (matches optional " - date").
  local label="$1"
  awk -v label="$label" '
    index($0, "## [" label "]") == 1 { in_section = 1; next }
    in_section && /^## / { exit }
    in_section { print }
  ' "$CHANGELOG" | sed -e '/./,$!d'
}

if [ -f "$CHANGELOG" ] && grep -qE "^## \[${VERSION//./\\.}\]( |$)" "$CHANGELOG"; then
  echo "Using existing CHANGELOG section for $VERSION"
  extract_section "$VERSION" > "$NOTES_FILE"
else
  echo "Generating $VERSION notes with git-cliff"
  # Strip the "## [version]" heading; GitHub release title already has the tag.
  git cliff --unreleased --tag "v$VERSION" --strip all \
    | sed -e '1{/^## \[/d;}' -e '/./,$!d' > "$NOTES_FILE"
fi

if [ ! -s "$NOTES_FILE" ]; then
  echo "::error::Release notes for $VERSION are empty" >&2
  exit 1
fi
