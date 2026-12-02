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

# PCSX2 community widescreen patch for this exact build (3 lines, no game data).
PNACH="$ROOT/gamepatches/SLES-53078_6A31FB5C.pnach"

die() { printf '%s\n' "$*" >&2; exit 1; }

need() {
    command -v "$1" >/dev/null 2>&1 || die "missing $1: $2"
}
