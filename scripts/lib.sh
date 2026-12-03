# Shared settings for the shell scripts. Source it, do not run it.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The recompiler, pinned to the commit this port was built and tested against.
UPSTREAM="https://github.com/exoteric33/ps2-native-recomp.git"
PIN="157e1781de61c1b338986a8f6350024838c048f1"

# Set PS2RECOMP_DIR to reuse a clone you already have (for example one that is
# already built). Otherwise the path build.sh last used is read from .vendor,
# and failing that a fresh clone goes in vendor/. Everything lives there:
# tools, generated code, builds, games.
VENDOR="${PS2RECOMP_DIR:-}"
if [ -z "$VENDOR" ] && [ -f "$ROOT/.vendor" ]; then
    VENDOR="$(cat "$ROOT/.vendor")"
fi
[ -n "$VENDOR" ] || VENDOR="$ROOT/vendor/ps2-native-recomp"

# The name port.sh uses for its folders: games/<name>, build/native-<name>.
NAME="spyvsspy"

# The only disc this port accepts: PAL Spy vs. Spy for PlayStation 2.
SERIAL="SLES_530.78"

# PCSX2 community widescreen patch for this exact build. The patch repository
# states no license for individual patch files, so the file is not committed
# here: build.sh downloads it from a pinned commit and checks its SHA-256, or
# takes a copy you already have with --pnach.
PNACH_NAME="SLES-53078_6A31FB5C.pnach"
PNACH_URL="https://raw.githubusercontent.com/PCSX2/pcsx2_patches/9390265b07318fa491c91209b86cca17ccf78820/patches/$PNACH_NAME"
PNACH_SHA256="a573eff94a3f7dc3b3648d3983e62f4e83e08252412b04776287b587c506e3c5"
PNACH_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/spyvsspy-native/$PNACH_NAME"

sha256_of() { sha256sum "$1" | awk '{print $1}'; }

# fetch_pnach DEST: download the patch to DEST unless a file with the pinned
# hash is already there. A partial or wrong download is never used.
fetch_pnach() {
    local dest="$1"
    if [ -f "$dest" ] && [ "$(sha256_of "$dest")" = "$PNACH_SHA256" ]; then
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    printf '== downloading the widescreen patch\n' >&2
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$PNACH_URL" -o "$dest.part" || { rm -f "$dest.part"; die "cannot download $PNACH_URL"; }
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest.part" "$PNACH_URL" || { rm -f "$dest.part"; die "cannot download $PNACH_URL"; }
    else
        die "curl or wget is needed for --widescreen; or pass --pnach FILE"
    fi
    if [ "$(sha256_of "$dest.part")" != "$PNACH_SHA256" ]; then
        rm -f "$dest.part"
        die "the widescreen patch did not match the pinned SHA-256"
    fi
    mv "$dest.part" "$dest"
}

die() { printf '%s\n' "$*" >&2; exit 1; }

need() {
    command -v "$1" >/dev/null 2>&1 || die "missing $1: $2"
}
