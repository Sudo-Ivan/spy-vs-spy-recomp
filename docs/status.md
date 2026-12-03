# Status

Measured on 2026-12-02 and 2026-12-03 on Linux (CachyOS, Ryzen 9 5900X,
RX 6800 XT, Vulkan), PAL disc `SLES-53078` v1.01, recompiler pin `157e178`.

## What works

| Area | Result |
| --- | --- |
| Boot to title | works |
| Publisher logos and intro films | play, IPU decode works |
| Frame rate | 50.0 fps PAL, 60.0 fps with `--ntsc` |
| Spy Files memory card | card is written, and a save loads: `LOAD SUCCESSFUL` |
| Name entry screen | renders and takes input, L1 is backspace |
| Main menu and options | render and take input |
| Single player, story mode | reaches the hideout, tutorials play |
| Mouse camera | right stick follows the mouse, pointer is locked |
| Attack, interact, weapon wheel | R1, Square and Circle behave as the PS2 manual says |
| Widescreen build | 16:9 frame, HUD fully inside it |
| 2x resolution with sharp text | 60 fps in the hideout |
| Quick save and quick load | F5 and F8 write and restore a 44 MB state |
| Full playthrough | not tested beyond the first hideout |
| Local two-player split screen | untested |
| LAN and online multiplayer | not possible, see below |
| Gamepad | not tested here, SDL mapping is automatic |

The static pass found zero new entry points in its exploring run, so the
translated code covers what the game executes through the front end and the
first hideout.

## Measurements

| Run | Frame rate | CPU | GPU | RAM |
| --- | --- | --- | --- | --- |
| PAL, 1x | 50.0 fps | 27 to 42% | 0 to 1% | 233 to 258 MB |
| `--ntsc`, 1x | 60.0 fps | 29 to 39% | 0 to 1% | 234 to 250 MB |
| PAL, `--scale 2` | 50.0 fps | 27 to 34% | 0 to 1% | 380 to 391 MB |
| widescreen, `--ntsc`, `--scale 2`, sharp text | 60.0 fps | 42 to 63% | 1 to 2% | 255 to 264 MB |

Memory varies with the scene. The 380 MB figure came from a front end run; the
widescreen hideout run with the same 2x setting sat near 260 MB.

A 202 second session delivered 201.9 s of sound with 0 dropped samples and 0
buffer underruns, so audio is not a problem area.

## Video mode

`--ntsc` lifts the PAL cap from 50 to 60 and is the recommended route.

The game also has Options > Video Mode with `NTSC 60HZ` and `PROGRESSIVE SCAN`.
Both switch the display live and render correctly. Two problems showed up in
testing:

- The choice is not kept. After keeping either one, the next start came up PAL
  50 again, even with the same memory card and save.
- After keeping Progressive Scan, the pad stopped answering on that screen and
  only a restart brought it back. That may be a runtime bug or a quirk of the
  automation used here; it was not chased further because `--ntsc` works.

## Memory cards

The game only offers LOAD/CREATE/DELETE once the card is formatted. A blank
card makes the Spy Files screen sit there with no working button, which looked
like a hang on the first run. `play.sh` now makes a formatted card with
upstream's `mcformat.py` when the card file is missing; it never touches an
existing card. A created spy file saved and loaded back with `LOAD SUCCESSFUL`.

## Multiplayer and networking

The runtime opens two controller ports and has no multitap. Local split screen
with two controllers is the only multiplayer path, and it has not been tested.

The LAN option cannot work. In the game it reports that it cannot find a
network configuration on the memory card, but the missing file is not the
cause. The runtime has no network adapter (DEV9) emulation, so the game has no
interface to configure and nothing to send traffic through. Supplying the file
would only move the failure one step later. LAN, online and link modes are out
of scope until upstream implements DEV9.

Three or four local players are also out until upstream implements a multitap.

## Controls that were checked in the hideout

- The mouse turns the camera on the right stick, with the pointer locked.
- `F` and the left mouse button swing the equipped weapon.
- `G` is Square, interact. The game's own tutorial calls it "Interact".
- `E` or the middle mouse button opens the weapon wheel (Circle).
- `R` centres the camera, `Shift` and Mouse X2 are target lock.
- A mouse click has to last about one frame. A click synthesised for 10 ms can
  be missed, which matters for automation, not for a hand.

## Widescreen and picture

The 16:9 build was checked in the hideout: the frame is 16:9, the health,
money and weapon HUD stay inside the frame, and the tutorial panels fit. With
`--scale 2` and `PS2_SHARP_2D=1` the quick menu reports `2x (720p)` and
`Text and menus: sharp`, and the frame rate stayed at 60 in that room.

## Known limits inherited from the recompiler

- Slower than PCSX2 in most scenes. This is a native program, not a faster one.
- No memory protection or fault handling, so a game that relies on a crash
  behaves differently.
- Code patched into RAM at runtime does not affect translated code.
- No network adapter, multitap, light guns or camera.
- Drawing follows the Graphics Synthesizer as far as it is understood. Wrong
  pictures are possible.

## What was added to the port

- `scripts/build.sh --widescreen` builds with the PCSX2 16:9 patch and records a
  marker, so `play.sh` and the menu entry pass `--widescreen --patches` every
  time. The patch is downloaded at build time from a pinned PCSX2 commit and
  checked against a SHA-256; `--pnach` takes a local copy.
- `config/keys.ini` is now applied to a fresh game folder: mouse camera, left
  button attack, `G` interact. An existing key file is never overwritten.
- `scripts/play.sh` formats a missing memory card, and `--ntsc`, `--scale` and
  `--dry-run` cover the settings worth changing per session.
- `scripts/install-desktop.sh` adds one menu entry per build, both with
  `--ntsc`.

## What to improve next

### Coverage

- Play Story mode to the end, then Modern and Classic. Note crashes, missing
  graphics, broken saves and level transitions.
- Test local split screen with two controllers.
- Run setup and build from a fresh clone, and run the Windows scripts on a
  Windows machine.

### Controls

- Plug in a real controller and check the automatic SDL mapping, including the
  right stick and the two triggers.
- Try `mouse_speed` 2 or 3 if the camera feels slow; 1 already reaches a full
  stick at normal hand speed.

### Graphics

- Walk into the first real level and check the widescreen HUD there, plus
  subtitles and any 2D overlays at the edges.
- Compare a level frame against PCSX2 with `--frame-at` plus replay, and report
  drawing differences upstream rather than patching them here.

### Performance and memory

- `--ntsc` unless a level misbehaves at 60.
- `--scale 1` if a level drops frames; `2` costs GPU time and some memory.
- VU programs are compiled and cached in `games/<name>/vu1`, so the second start
  is faster than the first.
