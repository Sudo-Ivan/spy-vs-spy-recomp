#!/usr/bin/env bash
# Developer tool: turn the changes in vendor/ into patches the setup script can
# apply. The repository never holds translated game code, so upstream changes
# travel as text.
#
#   ./scripts/export-patches.sh            write patches/upstream/0001-*.patch
#   ./scripts/export-patches.sh --check    only report what would change
#
# The vendor clone must be at the pinned commit with the port's changes on top,
# which is how a working tree looks after a build and some editing.

. "$(dirname "$0")/lib.sh"

need git "install git"

[ -d "$VENDOR/.git" ] || die "no vendor clone in $VENDOR: run scripts/setup.sh first"
PINNED="$(git -C "$VENDOR" rev-parse "$PIN" 2>/dev/null || true)"
[ -n "$PINNED" ] || die "the pinned commit $PIN is not in $VENDOR"
HEAD_NOW="$(git -C "$VENDOR" rev-parse HEAD)"
[ "$HEAD_NOW" = "$PINNED" ] || printf 'warning: vendor is at %s, not the pin %s\n' \
    "$(git -C "$VENDOR" rev-parse --short HEAD)" "$(git -C "$VENDOR" rev-parse --short "$PIN")" >&2

changed="$(git -C "$VENDOR" status --porcelain | sed 's/^...//')"
[ -n "$changed" ] || die "nothing to export: vendor matches the pin"

printf '== changed files\n'
printf '%s\n' "$changed" | sed 's/^/   /'

[ "${1:-}" = "--check" ] && exit 0

mkdir -p "$ROOT/patches/upstream"
out="$ROOT/patches/upstream/0001-network-adapter.patch"
# Intent-to-add makes the new files (dev9, net) appear in the diff as
# additions. The index is put back afterwards so the clone stays as it was.
mapfile -t adds < <(git -C "$VENDOR" status --porcelain | awk '$1=="??"{print $2}')
if [ "${#adds[@]}" -gt 0 ]; then
    git -C "$VENDOR" add -N -- "${adds[@]}"
fi
git -C "$VENDOR" diff --binary --no-color > "$out"
if [ "${#adds[@]}" -gt 0 ]; then
    git -C "$VENDOR" reset --quiet -- "${adds[@]}"
fi

printf '== wrote %s (%s)\n' "${out#"$ROOT"/}" "$(wc -l < "$out") lines"
printf '   check it applies with: git -C %s apply --check %s\n' "$VENDOR" "$out"
