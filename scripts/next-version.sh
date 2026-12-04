#!/usr/bin/env bash
# Print the next package version.
#
#   scripts/next-version.sh <old-spec> <new-spec> <current-version> [auto|patch|minor|major]
#
# In auto mode the bump level comes from oasdiff (pinned Docker image):
#   breaking changes (oasdiff breaking)            -> major
#   any other API change (oasdiff changelog)       -> minor
#   no API change                                  -> patch
# The version is printed on stdout (plain 1.2.3, no "v" prefix). The bump level
# and the reason are written to stderr, and to $NEXT_VERSION_REASON_FILE if set
# (line 1: level, line 2: reason). If $NEXT_VERSION_CHANGELOG_FILE is set, the
# oasdiff changelog is written there as markdown (auto mode only).
set -euo pipefail

OASDIFF_IMAGE=${OASDIFF_IMAGE:-tufin/oasdiff:v1.41.0}

if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
  echo "usage: $0 <old-spec> <new-spec> <current-version> [auto|patch|minor|major]" >&2
  exit 2
fi
old=$1
new=$2
current=${3#v}
bump=${4:-auto}

if ! [[ "$current" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  echo "current version must look like 1.2.3: $3" >&2
  exit 2
fi
major=${BASH_REMATCH[1]}
minor=${BASH_REMATCH[2]}
patch=${BASH_REMATCH[3]}

reason=""
case "$bump" in
  patch | minor | major)
    reason="bump level set manually to ${bump}"
    ;;
  auto)
    # Copy both specs next to each other so any path (even outside the
    # repository) can be mounted into the container.
    workdir=$(mktemp -d)
    trap 'rm -rf "$workdir"' EXIT
    cp "$old" "$workdir/old.yaml"
    cp "$new" "$workdir/new.yaml"
    oasdiff() {
      docker run --rm -v "$workdir":/specs:ro -w /specs "$OASDIFF_IMAGE" "$@"
    }
    old=old.yaml
    new=new.yaml
    # Count findings in oasdiff's JSON output. A changed info.version label on
    # its own (id api-version-changed) is not an API change.
    count() {
      python3 -c '
import json, sys
findings = json.load(sys.stdin) or []
print(len([f for f in findings if f.get("id") != "api-version-changed"]))
'
    }
    breaking_count=$(oasdiff breaking "$old" "$new" -f json | count)
    changes_count=$(oasdiff changelog "$old" "$new" -f json | count)
    if [ -n "${NEXT_VERSION_CHANGELOG_FILE:-}" ]; then
      oasdiff changelog "$old" "$new" -f markdown > "$NEXT_VERSION_CHANGELOG_FILE"
    fi
    if [ "$breaking_count" -gt 0 ]; then
      bump=major
      reason="oasdiff breaking reports ${breaking_count} breaking change(s)"
    elif [ "$changes_count" -gt 0 ]; then
      bump=minor
      reason="oasdiff changelog reports ${changes_count} non-breaking API change(s)"
    else
      bump=patch
      reason="oasdiff reports no API changes"
    fi
    ;;
  *)
    echo "bump must be auto, patch, minor or major: $bump" >&2
    exit 2
    ;;
esac

case "$bump" in
  major) next="$((major + 1)).0.0" ;;
  minor) next="${major}.$((minor + 1)).0" ;;
  patch) next="${major}.${minor}.$((patch + 1))" ;;
esac

echo "bump=${bump}: ${reason}" >&2
if [ -n "${NEXT_VERSION_REASON_FILE:-}" ]; then
  printf '%s\n%s\n' "$bump" "$reason" > "$NEXT_VERSION_REASON_FILE"
fi
echo "$next"
