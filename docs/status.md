# Status

Measured on 2026-12-02 on Linux (CachyOS, Ryzen 9 5900X, RX 6800 XT, Vulkan),
PAL disc `SLES-53078` v1.01, recompiler pin `157e178`.

## What works

| Area | Result |
| --- | --- |
| Boot to title | works |
| Publisher logos and intro films | play, IPU decode works |
| Key frame rate | 50.0 fps PAL, 60.0 fps with `--ntsc` |
| Spy Files memory card | card is detected, formatted, and written |
| Name entry screen | renders and takes input, L1 is backspace |
| Main menu and hideout hub | render correctly |
| Single player level | not loaded here yet |
| Split screen multiplayer | not tested |
| Gamepad | not tested here, SDL mapping is automatic |

The static pass found zero new entry points in its exploring run, so the
translated code covers what the game executes on the way to the front end.

## Measurements

| Run | Frame rate | CPU | RAM |
| --- | --- | --- | --- |
| PAL, 1x | 50.0 fps | 27 to 42% | 233 to 258 MB |
| `--ntsc`, 1x | 60.0 fps | 29 to 35% | 237 MB |
| PAL, `--scale 2` | 50.0 fps | 27 to 34% | 380 to 391 MB |

A 202 second session delivered 201.9 s of sound with 0 dropped samples and 0
buffer underruns, so audio is not a problem area.

`--ntsc` is worth using: it lifts the PAL cap from 50 to 60 with no visible
cost in the runs above. The game is also said to have its own 60 Hz switch in
its Options menu, but I could not reach that screen (see below), so treat the
runtime flag as the known-good route.

At 2x the frame rate did not move because the game is capped at 50; the cost is
memory, about 150 MB more. On a weaker GPU expect the frame rate to fall before
this machine does.

## Open issue: the empty Spy Files screen

With a formatted card that holds no spy file, the game opens the Spy Files
screen by itself. On that screen none of the buttons I tried did anything
visible: Cross, Circle, Triangle, Start, the d-pad and left and right mouse
clicks all left it unchanged. The character kept animating, so the game was
running, not hung.

The way through, seen in an earlier run on a fresh card, is to accept the
"create a new spy file" prompt, type a name and confirm the save. That path
reached the name entry screen normally. If the empty screen turns out to be a
real dead end, it is worth reproducing against PCSX2 and then reporting
upstream, because it would be a pad or menu state bug in the runtime, not in
this repository.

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
  time. The frame comes out 16:9 and the UI keeps its size; the HUD edges still
  want a human eye on a real level.
- `scripts/install-desktop.sh` adds one menu entry per build.
- `scripts/play.sh --ntsc` and `--scale N` for the two settings worth changing
  per session.

## What to improve next

### Controls

- Reproduce the empty Spy Files screen with a controller and with PCSX2, then
  decide whether it is a runtime bug worth reporting.
- Try `mouse_stick = right` in `games/<name>/keys.ini` as a camera. Unverified
  in a level; it locks the pointer and pushes the right stick.
- Fire is `F` (R1) today. Move it to the left mouse button once it is clear what
  Square does in a level, since Square owns that button now.

### Graphics

- Put the 16:9 build through a real level and check the HUD and subtitles at the
  edges.
- Compare a level frame against PCSX2 with `--frame-at` plus replay, and report
  drawing differences upstream rather than patching them here.
- `PS2_SHARP_2D` and the `F2` picture looks for the 2D art.

### Performance and memory

- `--ntsc` unless a level misbehaves at 60.
- `--scale 1` if a level drops frames; `2` costs about 150 MB of memory.
- VU programs are compiled and cached in `games/<name>/vu1`, so the second start
  is faster than the first.
