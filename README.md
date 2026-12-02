# Spy vs. Spy (PS2) as a native PC program

A static recompilation of the PAL PlayStation 2 release, `SLES-53078`, built on
[ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp), which in
turn builds on [ps2-web-recomp](https://github.com/snuri00/ps2-web-recomp) by
Samir Nuri.

The Emotion Engine code is translated to C++ ahead of time and compiled like a
normal program. The graphics chip, both vector units, the sound chip, the I/O
processor, the disc and the memory card are reimplemented in a runtime, so no
emulator and no BIOS are involved.

**This repository contains no game data.** No disc image, no extracted
executable, no translated game code, no memory card. You bring your own copy.

## What you need

- Your own PAL PS2 disc of Spy vs. Spy (`SLES-53078`), ripped to an ISO. The
  Xbox disc and any NTSC disc are refused by the build.
- Linux: git, clang, CMake, Ninja, Python 3, the SDL2 development files and a
  Vulkan driver. On CachyOS or Arch:
  `sudo pacman -S --needed git clang cmake ninja python pkgconf sdl2 vulkan-radeon`
- Windows 10 or 11, x64: Git for Windows. `scripts\windows\setup.ps1` installs
  clang, CMake, Ninja, Python and 7-Zip with winget.
- About 6 GB free, and 10 to 30 minutes for the first build.

## Build and play on Linux

```sh
./scripts/setup.sh
./scripts/build.sh --iso "/path/to/Spy vs. Spy (Europe).iso"
./scripts/play.sh --ntsc
```

`--ntsc` lifts the PAL cap from 50 to 60 fps. The mouse drives the camera and
the left button attacks; interact is `G`. Measured numbers, the video mode
findings and the rest are in [docs/status.md](docs/status.md).

With the 16:9 patch from the PCSX2 community:

```sh
./scripts/build.sh --iso "/path/to/game.iso" --widescreen
```

Add it to the application menu, which makes one entry per build that exists
(both start with `--ntsc`):

```sh
./scripts/install-desktop.sh
./scripts/install-desktop.sh --remove
```

The first build records which recompiler clone it used in `.vendor`, so
`play.sh` and the menu entry find the same build even if you keep the clone
somewhere else.

## Build and play on Windows

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\setup.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\build.ps1 -Iso "D:\Games\Spy vs. Spy.iso"
powershell -ExecutionPolicy Bypass -File scripts\windows\play.ps1
```

## Why there is a disc check

`scripts/build.sh` reads `SYSTEM.CNF` out of your image and stops unless the
boot program is `cdrom0:\SLES_530.78`. That is the honest version of "bring your
own game": the repo cannot be used without a disc, and a wrong region or the
Xbox version fails immediately instead of producing a broken build.

A pre-commit hook refuses disc images, memory cards, save states, translated
code and build output, so none of it can slip into a commit by accident.

## Status and controls

- [docs/status.md](docs/status.md): what has been checked, what is rough, what
  is next.
- [docs/controls.md](docs/controls.md): keyboard and controller layout, and how
  to remap.

## How this is put together

`scripts/setup.sh` clones the recompiler at a pinned commit
(`157e178`) into `vendor/` and builds its tools. `scripts/build.sh` runs that
tool's `port.sh` against your image. Anything this project changes in the
recompiler lives in `patches/upstream/` as a patch, applied on top of the pin.

That keeps the repository small, reviewable, and free of someone else's source
tree and of the game.

## Credits and licence

The recompiler and runtime are MIT, copyright Samir Nuri and the
ps2-native-recomp authors. The widescreen patch in `gamepatches/` comes from the
PCSX2 community patch repository. Spy vs. Spy is a trademark of DC Comics,
developed by Vicious Cycle Software and published by Global Star Software. No
game code or assets are distributed here.
