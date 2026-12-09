#!/usr/bin/env bash
set -euo pipefail

# Sync unmodified upstream CoreDevice C protocol & host daemon files from
# rPlayAI/rPlayHub into cesium-engine.
#
# Usage:
#   ./scripts/sync_rplayhub.sh [<path-to-rPlayHub-repo>] [<git-ref>]
#
# Examples:
#   ./scripts/sync_rplayhub.sh                         # clones https://github.com/rPlayAI/rPlayHub.git (HEAD)
#   ./scripts/sync_rplayhub.sh /path/to/rPlayHub       # copies from local checkout at HEAD
#   ./scripts/sync_rplayhub.sh /path/to/rPlayHub fe6a7a9

UPSTREAM_URL="https://github.com/rPlayAI/rPlayHub.git"
SRC_REPO="${1:-}"
SRC_REF="${2:-HEAD}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENGINE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

TMP_CLONE=""
TMP_EXTRACT=""
cleanup() {
    if [ -n "$TMP_CLONE" ] && [ -d "$TMP_CLONE" ]; then
        rm -rf "$TMP_CLONE"
    fi
    if [ -n "$TMP_EXTRACT" ] && [ -d "$TMP_EXTRACT" ]; then
        rm -rf "$TMP_EXTRACT"
    fi
}
trap cleanup EXIT

if [ -z "$SRC_REPO" ]; then
    TMP_CLONE="$(mktemp -d)"
    echo "Cloning upstream $UPSTREAM_URL ..."
    if [ "$SRC_REF" = "HEAD" ]; then
        git clone --depth 1 "$UPSTREAM_URL" "$TMP_CLONE"
    else
        git clone "$UPSTREAM_URL" "$TMP_CLONE"
    fi
    SRC_REPO="$TMP_CLONE"
fi

if ! git -C "$SRC_REPO" rev-parse --git-dir >/dev/null 2>&1; then
    echo "Error: '$SRC_REPO' is not a git repository." >&2
    exit 1
fi

RESOLVED_SHA="$(git -C "$SRC_REPO" rev-parse "${SRC_REF}^{commit}")"
COMMIT_DATE="$(git -C "$SRC_REPO" show -s --format=%ci "$RESOLVED_SHA")"
COMMIT_SUBJECT="$(git -C "$SRC_REPO" show -s --format=%s "$RESOLVED_SHA")"

TMP_EXTRACT="$(mktemp -d)"
git -C "$SRC_REPO" archive "$RESOLVED_SHA" core host-c LICENSE | tar -x -C "$TMP_EXTRACT"

# Replace upstream-derived directories and files cleanly
rm -rf "$ENGINE_ROOT/core" "$ENGINE_ROOT/src"
mkdir -p "$ENGINE_ROOT/core" "$ENGINE_ROOT/src"

cp -a "$TMP_EXTRACT/core/." "$ENGINE_ROOT/core/"
cp -a "$TMP_EXTRACT/host-c/." "$ENGINE_ROOT/src/"
cp -f "$TMP_EXTRACT/host-c/Makefile" "$ENGINE_ROOT/Makefile"
cp -f "$TMP_EXTRACT/LICENSE" "$ENGINE_ROOT/LICENSE"

echo "Synced upstream rPlayHub files into $ENGINE_ROOT:"
echo "  Upstream URL     : $UPSTREAM_URL"
echo "  Upstream commit  : $RESOLVED_SHA"
echo "  Upstream date    : $COMMIT_DATE"
echo "  Upstream subject : $COMMIT_SUBJECT"
echo "  Mappings         : core/ -> core/, host-c/ -> src/, host-c/Makefile -> Makefile, LICENSE -> LICENSE"
