#!/usr/bin/env bash
# Runs the build that scripts/build.sh made.
#
#   ./scripts/play.sh
#   ./scripts/play.sh --ntsc --scale 2
#
# Options
#   --name NAME     folder name, default spyvsspy
#   --ntsc          force NTSC timing for this run (60 Hz); the PAL disc also
#                   has a 60 Hz switch in the game's Options menu
#   --scale N       internal resolution, 1 is 480p. 2 costs GPU time
#   --fullscreen
#   --dry-run       print the command instead of starting the game
#
# Input starts in the game window. If keys do nothing, click the window once:
# X11 sends the keyboard to whichever window has focus.

. "$(dirname "$0")/lib.sh"

NTSC=0
SCALE=""
FULL=0
DRY=0

while [ $# -gt 0 ]; do
    case "$1" in
        --name) NAME="${2:?--name needs a value}"; shift ;;
        --ntsc) NTSC=1 ;;
        --scale) SCALE="${2:?--scale needs a number}"; shift ;;
        --fullscreen) FULL=1 ;;
        --dry-run) DRY=1 ;;
        -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
        *) die "unknown option $1" ;;
    esac
    shift
done

RUN="$VENDOR/build/native-$NAME/ps2run"
GAME="$VENDOR/games/$NAME"
[ -x "$RUN" ] || die "no build for $NAME: run ./scripts/build.sh --iso \"...\" first"

if [ -f "$GAME/source.txt" ]; then
    ISO="$(cat "$GAME/source.txt")"
else
    ISO="$GAME/disc.iso"
fi
if [ ! -e "$ISO" ]; then
    die "the disc image is gone: it was at $ISO
Point source.txt at your copy again, or run build.sh with --iso."
fi

# Ship a preset key file once, never overwrite the one the game writes.
if [ ! -f "$GAME/keys.ini" ] && [ -f "$ROOT/config/keys.ini" ]; then
    cp "$ROOT/config/keys.ini" "$GAME/keys.ini"
fi

[ -n "$SCALE" ] && export PS2_SCALE="$SCALE"
export PS2_WINDOW_TITLE="Spy vs. Spy"

run=(--disc "$ISO" --window --game-dir "$GAME" --memcard "$GAME/$NAME.ps2" --no-record)
[ "$NTSC" = 1 ] && run+=(--ntsc)
[ "$FULL" = 1 ] && run+=(--fullscreen)

# A build made with --widescreen needs both flags at every start: one tells the
# game the TV is 16:9, the other puts the patch back in memory.
if [ -f "$GAME/widescreen" ]; then
    run+=(--widescreen)
    [ -f "$GAME/patches.txt" ] && run+=(--patches "$GAME/patches.txt")
fi

printf '== %s\n' "$(basename "$ISO")"
if [ "$DRY" = 1 ]; then
    printf '%q ' "$RUN" "${run[@]}"
    printf '\n'
    exit 0
fi

# A card the game has to format itself leaves the Spy Files screen waiting, so
# a missing card is made formatted here instead. An existing card is never
# touched.
CARD="$GAME/$NAME.ps2"
if [ ! -f "$CARD" ] && [ -f "$VENDOR/scripts/mcformat.py" ]; then
    printf '== making a formatted memory card\n'
    python3 "$VENDOR/scripts/mcformat.py" "$CARD" >/dev/null
fi

exec "$RUN" "${run[@]}"
