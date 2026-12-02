#!/usr/bin/env bash
# Fetches the recompiler at the pinned commit and builds its tools.
#
#   ./scripts/setup.sh              clone into vendor/ and build
#   PS2RECOMP_DIR=~/x ./scripts/setup.sh    use an existing clone instead
#
# Game data is never touched here. Nothing is downloaded except the recompiler
# sources and its wgpu-native release zip, which is checked against a pinned
# SHA-256 by the upstream script itself.

. "$(dirname "$0")/lib.sh"

need git "install git"
need cmake "install cmake"
need ninja "install ninja"
need python3 "install python3"
need pkg-config "install pkg-config"
command -v clang++ >/dev/null 2>&1 || die "missing clang++: install clang"
pkg-config --exists sdl2 || die "missing SDL2 development files: install sdl2"
command -v vulkaninfo >/dev/null 2>&1 || printf '%s\n' "warning: no vulkaninfo, install a Vulkan driver" >&2

if [ ! -d "$VENDOR/.git" ]; then
    printf '== cloning the recompiler into %s\n' "$VENDOR"
    mkdir -p "$(dirname "$VENDOR")"
    git clone --quiet "$UPSTREAM" "$VENDOR"
fi

git -C "$VENDOR" fetch --quiet origin "$PIN" 2>/dev/null || true
if ! git -C "$VENDOR" cat-file -e "$PIN^{commit}" 2>/dev/null; then
    die "commit $PIN is not in $VENDOR: delete it and run this script again"
fi
git -C "$VENDOR" checkout --quiet "$PIN"
printf '== recompiler at %s\n' "$(git -C "$VENDOR" rev-parse --short HEAD)"
printf '%s\n' "$VENDOR" > "$ROOT/.vendor"

# Local changes we carry on top of upstream, if any. Patches stay as text so
# the repository never contains translated game code.
shopt -s nullglob
for patch in "$ROOT"/patches/upstream/*.patch; do
    if git -C "$VENDOR" apply --check "$patch" 2>/dev/null; then
        git -C "$VENDOR" apply "$patch"
        printf '== applied %s\n' "$(basename "$patch")"
    else
        printf '== %s is already applied or does not fit, skipping\n' "$(basename "$patch")"
    fi
done
shopt -u nullglob

printf '== building the recompiler tools\n'
(cd "$VENDOR" && bash scripts/setup.sh --native-only)

if [ -d "$ROOT/.git" ] && [ -d "$ROOT/.githooks" ]; then
    git -C "$ROOT" config core.hooksPath .githooks
    printf '== git hooks installed\n'
fi

printf '\nready. next:\n  ./scripts/build.sh --iso "/path/to/Spy vs. Spy (Europe).iso"\n'
