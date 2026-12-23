#!/usr/bin/env bash
# Print the next collection version (vX.Y.Z) from Conventional Commits.
#
# Usage: next-version.sh [pending-commit-message ...]
#
# Considers commits since the latest vX.Y.Z tag plus any pending messages
# (uncommitted work you are about to land). Prints nothing and exits 0 when
# there is no releasable change (chore/ci/test/style/build alone).
#
# Bump rules match cliff.toml / publish.yml:
#   feat!: / BREAKING CHANGE: / #major  -> major
#   feat: / #minor                      -> minor
#   fix:, perf:, refactor:, docs:, other -> patch
#   chore:, ci:, test:, style:, build:  -> no release (alone)
set -euo pipefail

if command -v git-cliff >/dev/null 2>&1 && [ "$#" -eq 0 ]; then
  next=$(git-cliff --bumped-version 2>/dev/null || true)
  last=$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || echo "v0.0.0")
  if [ -n "$next" ] && [ "$next" != "$last" ]; then
    printf '%s\n' "$next"
    exit 0
  fi
  if [ -z "$next" ] || [ "$next" = "$last" ]; then
    # Fall through to local classifier when cliff reports no bump, so pending
    # messages passed as args still work; with no args, no release.
    if [ "$#" -eq 0 ]; then
      exit 0
    fi
  fi
fi

last=$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || echo "v0.0.0")
version="${last#v}"
IFS=. read -r major minor patch <<<"$version"

bump="" # major | minor | patch

classify() {
  local msg="$1" first
  first=$(printf '%s\n' "$msg" | head -n1)

  case "$first" in
    chore\(release\)*|Merge\ pull\ request*|Merge\ branch*) return 0 ;;
  esac

  # Legacy markers and Conventional Commit breaking syntax.
  if printf '%s\n' "$msg" | grep -qiE 'BREAKING CHANGE:|#major\b|^[a-z]+(\([^)]*\))?!:'; then
    bump="major"
    return 0
  fi
  if printf '%s\n' "$first" | grep -qE '#minor\b'; then
    [ "$bump" != "major" ] && bump="minor"
    return 0
  fi

  case "$first" in
    feat\(*|feat:*)
      [ "$bump" != "major" ] && bump="minor"
      ;;
    fix\(*|fix:*|perf\(*|perf:*|refactor\(*|refactor:*|docs\(*|docs:*|revert\(*|revert:*)
      [ -z "$bump" ] && bump="patch"
      ;;
    chore\(*|chore:*|ci\(*|ci:*|test\(*|test:*|style\(*|style:*|build\(*|build:*)
      ;;
    *)
      # Non-conventional commits still ship as patch (cliff.toml catch-all).
      if [ -n "$first" ]; then
        [ -z "$bump" ] && bump="patch"
      fi
      ;;
  esac
}

while IFS= read -r msg; do
  [ -n "$msg" ] || continue
  classify "$msg"
done < <(git log "${last}..HEAD" --pretty=%s 2>/dev/null || true)

for msg in "$@"; do
  classify "$msg"
done

case "$bump" in
  major) major=$((major + 1)); minor=0; patch=0 ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  patch) patch=$((patch + 1)) ;;
  *) exit 0 ;;
esac

printf 'v%s.%s.%s\n' "$major" "$minor" "$patch"
