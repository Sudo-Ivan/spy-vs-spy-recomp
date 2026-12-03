#!/usr/bin/env bash
# Turns your own disc image into a native program.
#
#   ./scripts/build.sh --iso "/path/to/Spy vs. Spy (Europe).iso"
#   ./scripts/build.sh --iso game.zip --widescreen
#
# Options
#   --iso PATH       your disc image: .iso, .zip or .7z (required)
#   --name NAME      folder name, default spyvsspy
#   --widescreen     build with the PCSX2 16:9 patch and tell the game the TV is 16:9
#   --pnach PATH     use this widescreen patch instead of downloading it
#   --frames N       frames per exploring run, upstream default 3600
#   --dry-run        check the disc and print the build command, then stop
#
# The build takes roughly 10 to 30 minutes on a desktop. It writes only inside
# the vendored recompiler folder; this repository stays free of game data.

. "$(dirname "$0")/lib.sh"

ISO=""
WIDE=0
FRAMES=""
PNACH_PATH=""
DRY=0

while [ $# -gt 0 ]; do
    case "$1" in
        --iso) ISO="${2:?--iso needs a path}"; shift ;;
        --name) NAME="${2:?--name needs a value}"; shift ;;
        --widescreen) WIDE=1 ;;
        --pnach) PNACH_PATH="${2:?--pnach needs a path}"; shift ;;
        --frames) FRAMES="${2:?--frames needs a number}"; shift ;;
        --dry-run) DRY=1 ;;
        -h|--help) sed -n '2,/^$/p' "$0"; exit 0 ;;
        *) die "unknown option $1" ;;
    esac
    shift
done

[ -n "$ISO" ] || die "no disc image: run with --iso \"/path/to/your copy.iso\".
This project ships no game files. Rip your own PAL disc (SLES_53078) first."
[ -f "$ISO" ] || die "$ISO: no such file"
ISO="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"

need python3 "install python3"

printf '== checking the disc\n'
python3 "$ROOT/scripts/verify-disc.py" "$ISO" || die "the disc check failed, nothing was built"

[ -d "$VENDOR/.git" ] || "$ROOT/scripts/setup.sh"
[ -x "$VENDOR/build/tools/eerecomp" ] || (cd "$VENDOR" && bash scripts/setup.sh --native-only)

if [ -n "$PNACH_PATH" ] && [ "$WIDE" != 1 ]; then
    die "--pnach only applies with --widescreen"
fi

if [ "$WIDE" = 1 ]; then
    if [ -n "$PNACH_PATH" ]; then
        [ -f "$PNACH_PATH" ] || die "$PNACH_PATH: no such file"
        PNACH="$PNACH_PATH"
    else
        fetch_pnach "$PNACH_CACHE"
        PNACH="$PNACH_CACHE"
    fi
fi

args=("$NAME" "$ISO" --native-only)
[ "$WIDE" = 1 ] && args+=(--widescreen --pnach "$PNACH")
[ -n "$FRAMES" ] && args=(--frames "$FRAMES" "${args[@]}")

if [ "$DRY" = 1 ]; then
    printf 'would run in %s:\n  bash scripts/port.sh' "$VENDOR"
    printf ' %q' "${args[@]}"
    printf '\n'
    exit 0
fi

# A game folder with no key file has never been played, so the preset may go
# in after the exploring run without overwriting anyone's bindings.
FRESH=0
[ -f "$VENDOR/games/$NAME/keys.ini" ] || FRESH=1

printf '== recompiling and building %s\n' "$NAME"
(cd "$VENDOR" && bash scripts/port.sh "${args[@]}")

if [ "$FRESH" = 1 ] && [ -f "$ROOT/config/keys.ini" ]; then
    cp "$ROOT/config/keys.ini" "$VENDOR/games/$NAME/keys.ini"
    printf '== key preset in games/%s/keys.ini\n' "$NAME"
fi

printf '%s\n' "$ISO" > "$VENDOR/games/$NAME/source.txt"
printf '%s\n' "$VENDOR" > "$ROOT/.vendor"
if [ "$WIDE" = 1 ]; then
    : > "$VENDOR/games/$NAME/widescreen"
fi

printf '\ndone. play it with:\n  ./scripts/play.sh%s\n' "$([ "$WIDE" = 1 ] && printf ' --widescreen' || true)"
