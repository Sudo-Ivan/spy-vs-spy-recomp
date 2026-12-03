# Spy vs. Spy (PS2) native port

A native port of the PAL PlayStation 2 release of Spy vs. Spy (`SLES-53078`)
for 64-bit Linux and Windows. The game's Emotion Engine code is translated to
C++ at build time and compiled into an ordinary executable. The console
hardware is reimplemented in a small runtime, so no emulator and no BIOS are
involved.

The recompiler is [ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp),
which grew out of [ps2-web-recomp](https://github.com/snuri00/ps2-web-recomp)
by Samir Nuri.

**This repository contains no game data.** There is no disc image, no extracted
executable, no translated game code, no memory card and no save state. You need
your own disc, as a raw `.iso` or inside a `.zip` or `.7z`.

## Status

| Area | State |
| --- | --- |
| Boot, publisher logos, intro films | Works |
| Front end, Spy Files, options | Works |
| Story mode, first hideout | Works |
| Full playthrough | Not tested |
| Keyboard and mouse | Works |
| Controller | Automatic SDL mapping, untested here |
| Save and load | Works |
| Widescreen and 2x resolution | Works |
| Local multiplayer | Two players only, untested |
| LAN and online multiplayer | Not possible, see below |

The port is slower than PCSX2 in most scenes. Measured frame rates, memory use
and known limits are in [docs/status.md](docs/status.md).

## Requirements

**Linux:** git, clang, CMake, Ninja, Python 3, pkg-config, SDL2 development
files and a Vulkan driver. On Arch or CachyOS:

```sh
sudo pacman -S --needed git clang cmake ninja python pkgconf sdl2 vulkan-radeon
```

**Windows 10 or 11, x64:** Git for Windows. The setup script installs clang,
CMake, Ninja, Python and 7-Zip with winget.

Either way, allow about 6 GB of disk space and 10 to 30 minutes for the first
build.

## Build and play

### Linux

```sh
./scripts/setup.sh
./scripts/build.sh --iso "/path/to/Spy vs. Spy (Europe).iso"
./scripts/play.sh --ntsc
```

`--ntsc` runs the PAL game at 60 Hz instead of 50. For the 16:9 build:

```sh
./scripts/build.sh --iso "/path/to/game.iso" --widescreen
./scripts/play.sh --name spyvsspy-wide --ntsc
```

The widescreen patch comes from the PCSX2 patch repository. It is downloaded at
build time from a pinned commit and checked against a SHA-256. Pass
`--pnach FILE` to use a local copy instead.

Add the game to the application menu, one entry per build that exists:

```sh
./scripts/install-desktop.sh
./scripts/install-desktop.sh --remove
```

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\setup.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\build.ps1 -Iso "D:\Games\Spy vs. Spy.iso"
powershell -ExecutionPolicy Bypass -File scripts\windows\play.ps1 -Ntsc
```

Use `-Widescreen` when building and `-Pnach FILE` for a local patch. The
PowerShell scripts have not been run on Windows yet.

## Controls

The mouse drives the camera and the left button attacks. Interact, the game's
Square, is `G`.

| Input | PlayStation 2 |
| --- | --- |
| `W` `A` `S` `D` | Left stick |
| Mouse | Right stick (camera) |
| `Space`, `Enter` | Cross, jump |
| Left mouse, `F` | R1, attack or set a trap |
| `G` | Square, interact |
| `E`, middle mouse | Circle, choose a weapon |
| Right mouse | Triangle, choose a mine or trap |
| `Shift`, Mouse X2 | L1, target lock |
| `R` | R2, centre the camera |
| `Esc` | Start, pause |
| `Tab`, `Backspace` | Select, objective or map |

`F1` opens the quick menu, `F2` changes the picture, `F5` and `F8` quick save
and load, `F11` toggles fullscreen. The full layout and remapping instructions
are in [docs/controls.md](docs/controls.md).

## Multiplayer

The runtime opens two controller ports and no multitap. Local split screen with
two controllers is therefore the only multiplayer path, and it is untested.

LAN and online modes cannot work. The runtime has no network adapter (DEV9)
emulation, so the game cannot find a usable network configuration and has
nothing to send traffic through. Creating a configuration file on the memory
card would not change that. Three or four local players need a multitap, which
is also not emulated.

## Why the disc check

`scripts/build.sh` reads `SYSTEM.CNF` from the image and stops unless the boot
program is `cdrom0:\SLES_530.78`. A wrong region, the Xbox disc or a random ISO
fails before anything is built.

A pre-commit hook refuses disc images, memory cards, save states, translated
code and build output, so none of it can enter a commit by accident.

## How it works

`scripts/setup.sh` clones the recompiler at a pinned commit into `vendor/` and
builds its tools. `scripts/build.sh` runs that tool's `port.sh` against your
image. The first build records the clone path in `.vendor`, so `play.sh` and the
menu entry use the same build.

Changes to the recompiler itself belong upstream. If one has to be carried here
before it lands, it goes in `patches/upstream/` as a text patch and is applied
on top of the pin.

## Troubleshooting

- **Keys do nothing.** Click the game window once. X11 sends the keyboard to the
  focused window, and the game starts unfocused on some desktops.
- **The Spy Files screen has no working button.** The card is unformatted. Delete
  the card file in the game folder, which is
  `games/<name>/<name>.ps2` inside the clone named in `.vendor`, then start
  again. `play.sh` makes a formatted card when the file is missing.
- **The picture is 50 Hz.** Pass `--ntsc`. The switch in the game's options does
  not survive a restart in this build.
- **No build for the name.** Run `build.sh` first, and check `--name` matches.

## Legal

This project is not affiliated with, sponsored by or endorsed by Sony, DC
Comics, MAD Magazine, E.C. Publications, Warner Bros. Discovery, Global Star
Software or Vicious Cycle Software. PlayStation and PS2 are trademarks of Sony
Interactive Entertainment. Spy vs. Spy and related marks belong to their
respective owners.

You must own a legitimate copy of the game to build and play this port. No game
code, assets or disc images are distributed here. Reverse engineering and
recompilation are restricted in some jurisdictions; you are responsible for
complying with the law where you live.

The software is provided as-is, without warranty of any kind. The port makes no
network connections at runtime. The build scripts contact GitHub to fetch the
recompiler, its dependencies and the PCSX2 patch, and verify the patch against a
pinned hash.

Do not redistribute build output, the generated game folder or memory cards.
They contain translated game code or game data.

## Credits

- [ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp) and
  [ps2-web-recomp](https://github.com/snuri00/ps2-web-recomp), MIT, by Samir
  Nuri and contributors.
- The widescreen patch is maintained by the PCSX2 community.
- Spy vs. Spy was developed by Vicious Cycle Software and published by Global
  Star Software.

Third-party notices are in [NOTICE](NOTICE).

## License

Original scripts and documentation in this repository are MIT licensed. See
[LICENSE](LICENSE). The game is not covered by that license, and neither are the
third-party components listed in [NOTICE](NOTICE).
