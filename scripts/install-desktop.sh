#!/usr/bin/env bash
# Adds Spy vs. Spy to the desktop application menu.
#
#   ./scripts/install-desktop.sh
#   ./scripts/install-desktop.sh --remove
#
# One entry per build that exists: the plain one, and the widescreen one when
# it has been built. Nothing is installed system wide; the files go in
# ~/.local/share/applications.

. "$(dirname "$0")/lib.sh"

APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

entry() {
    local file="$1" title="$2" args="$3"
    cat > "$APPS/$file" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=$title
Comment=Native PC port of Spy vs. Spy (PS2), bring your own disc
Exec="$ROOT/scripts/play.sh"$args
Path=$ROOT
Icon=applications-games
Terminal=false
Categories=Game;
StartupNotify=false
EOF
    printf 'installed %s\n' "$APPS/$file"
}

if [ "${1:-}" = "--remove" ]; then
    rm -f "$APPS/spyvsspy-native.desktop" "$APPS/spyvsspy-native-wide.desktop"
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" >/dev/null 2>&1 || true
    printf 'removed the menu entries\n'
    exit 0
fi

mkdir -p "$APPS"
entry spyvsspy-native.desktop "Spy vs. Spy" " --ntsc"

if [ -d "$VENDOR/build/native-spyvsspy-wide" ]; then
    entry spyvsspy-native-wide.desktop "Spy vs. Spy (widescreen)" " --name spyvsspy-wide --ntsc"
fi

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" >/dev/null 2>&1 || true
printf 'the entry runs: %s/scripts/play.sh\n' "$ROOT"
