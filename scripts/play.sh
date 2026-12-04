#!/usr/bin/env bash
# Runs the build that scripts/build.sh made.
#
#   ./scripts/play.sh
#   ./scripts/play.sh --ntsc --scale 2
#
# Options
#   --name NAME     folder name, default spyvsspy
#   --ntsc          force NTSC timing for this run (60 Hz); the in-game switch
#                   did not survive a restart in testing
#   --scale N       internal resolution, 1 is 480p. 2 costs GPU time
#   --fullscreen
#   --lan ADDRESS   play over the network: this copy's IP address. The settings
#                   folder is written under games/<name>/netcnf/<address>
#   --lan-port PORT relay port, default 36543. Copies on one machine share it
#   --lan-peers LIST  comma separated host:port to send frames to, instead of
#                   the local broadcast
#   --mac ADDRESS   adapter MAC, default 02:00:00:00:00:01. Give each copy its
#                   own, so two copies on one machine look like two consoles
#   --dhcp          let the network ask for an address instead of using --lan
#   --card FILE     memory card file, default <name>.ps2. With --lan the default
#                   gets the address appended, so two copies do not share one
#   --no-skip-intro play the intro films; by default a few Start presses skip
#                   them, which is what turns a four minute wait into one
#   --dry-run       print the command instead of starting the game
#
# Input starts in the game window. If keys do nothing, click the window once:
# X11 sends the keyboard to whichever window has focus.

. "$(dirname "$0")/lib.sh"

NTSC=0
SCALE=""
FULL=0
DRY=0
LAN=""
LAN_PORT=""
LAN_PEERS=""
MAC=""
CARD=""
DHCP=0
SKIP_INTRO=1

while [ $# -gt 0 ]; do
    case "$1" in
        --name) NAME="${2:?--name needs a value}"; shift ;;
        --ntsc) NTSC=1 ;;
        --scale) SCALE="${2:?--scale needs a number}"; shift ;;
        --fullscreen) FULL=1 ;;
        --lan) LAN="${2:?--lan needs an address}"; shift ;;
        --lan-port) LAN_PORT="${2:?--lan-port needs a number}"; shift ;;
        --lan-peers) LAN_PEERS="${2:?--lan-peers needs a list}"; shift ;;
        --mac) MAC="${2:?--mac needs an address}"; shift ;;
        --card) CARD="${2:?--card needs a file}"; shift ;;
        --dhcp) DHCP=1 ;;
        --no-skip-intro) SKIP_INTRO=0 ;;
        --dry-run) DRY=1 ;;
        -h|--help) sed -n '2,/^$/p' "$0"; exit 0 ;;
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

# The network adapter reads its settings from a folder on the host, and relays
# frames over UDP. A copy started with --lan writes (or refreshes) its settings
# folder, so the same address does not have to be typed twice.
if [ -n "$LAN" ] || [ "$DHCP" = 1 ]; then
    address="${LAN:-dhcp}"
    confdir="$GAME/netcnf/$address"
    if [ "$DRY" = 0 ]; then
        nc=(--dir "$confdir")
        if [ -n "$LAN" ]; then nc+=(--ip "$LAN"); fi
        if [ "$DHCP" = 1 ]; then nc+=(--dhcp); fi
        python3 "$ROOT/scripts/netcnf.py" "${nc[@]}" >/dev/null || die "cannot write the network settings"
    fi
    export PS2_NETCNF_DIR="$confdir"
fi
[ -n "$LAN_PORT" ] && export PS2_NET_PORT="$LAN_PORT"
[ -n "$LAN_PEERS" ] && export PS2_NET_PEERS="$LAN_PEERS"
# One adapter per address: an explicit --mac wins, otherwise the last octet of
# --lan makes the two copies on one machine two different consoles.
if [ -z "$MAC" ] && [ -n "$LAN" ]; then
    last="${LAN##*.}"
    case "$last" in
        ''|*[!0-9]*) ;;
        *) MAC="$(printf '02:00:00:00:00:%02X' "$last")" ;;
    esac
fi
[ -n "$MAC" ] && export PS2_MAC="$MAC"

# Two copies on one machine must not write the same card file at the same
# time, so a LAN copy gets a card of its own unless --card names one.
if [ -z "$CARD" ]; then
    if [ -n "$LAN" ]; then CARD="$GAME/$NAME-$LAN.ps2"; else CARD="$GAME/$NAME.ps2"; fi
fi

run=(--disc "$ISO" --window --game-dir "$GAME" --memcard "$CARD" --no-record)
[ "$NTSC" = 1 ] && run+=(--ntsc)
[ "$FULL" = 1 ] && run+=(--fullscreen)

# The intro films run for about thirteen thousand frames, over three minutes.
# Start skips them: pressed during the logo and film sequence the game jumps
# straight to the Spy Files screen, and the same frames work at 50 and 60 Hz.
# Eight presses cover the window; later ones land on Spy Files and do nothing.
if [ "$SKIP_INTRO" = 1 ]; then
    for frame in 2500 3000 3500 4000 4500 5000 5500 6000; do
        run+=(--press "$frame:start:2")
    done
fi

# A build made with --widescreen needs both flags at every start: one tells the
# game the TV is 16:9, the other puts the patch back in memory.
if [ -f "$GAME/widescreen" ]; then
    run+=(--widescreen)
    [ -f "$GAME/patches.txt" ] && run+=(--patches "$GAME/patches.txt")
fi

printf '== %s\n' "$(basename "$ISO")"
if [ "$DRY" = 1 ]; then
    # Show the settings a real run would export, so --lan can be checked
    # without starting the game.
    for name in PS2_NETCNF_DIR PS2_NET_PORT PS2_NET_PEERS PS2_MAC PS2_SCALE; do
        if [ -n "${!name:-}" ]; then printf '%s=%s\n' "$name" "${!name}"; fi
    done
    printf '%q ' "$RUN" "${run[@]}"
    printf '\n'
    exit 0
fi

# A card the game has to format itself leaves the Spy Files screen waiting, so
# a missing card is made formatted here instead. An existing card is never
# touched. Two copies on one machine each get their own card: the same save
# written by both at once would corrupt it.
if [ ! -f "$CARD" ] && [ -f "$VENDOR/scripts/mcformat.py" ]; then
    printf '== making a formatted memory card\n'
    python3 "$VENDOR/scripts/mcformat.py" "$CARD" >/dev/null
fi

exec "$RUN" "${run[@]}"
