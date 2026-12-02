# Status

Verified on 2026-12-02 on Linux (CachyOS, Ryzen 9 5900X, RX 6800 XT), PAL disc
`SLES-53078` v1.01, recompiler pin `157e178`:

| Area | Result |
| --- | --- |
| Boot to title | works, 50 fps, about 250 MB RAM |
| Publisher logos and intro films | play, IPU decode works |
| Spy Files memory card screen | works, card is read and written |
| Main menu and the hideout hub | render correctly, keyboard input works |
| Single player level | not yet loaded by me; the tester's job |
| Split screen multiplayer | not tested |
| Gamepad | not tested here, SDL mapping is automatic |

The build went through the static pass with zero new entry points found in the
exploring run, which is a good sign that the translated code covers what the
game executes.

## Known limits inherited from the recompiler

- Slower than PCSX2 in most scenes. This is a native program, not a faster one.
- No memory protection or fault handling, so a game that relies on a crash
  behaves differently.
- Code patched into RAM at runtime does not affect translated code.
- No network adapter, multitap, light guns or camera.
- Drawing follows the Graphics Synthesizer as far as it is understood. Wrong
  pictures are possible.

## What to improve next

### Controls

- Test `mouse_stick = right` as a camera and make it the default if it feels
  right. It is the single biggest comfort change for a third person game.
- Decide whether fire belongs on the left mouse button rather than `F`, and
  whether Square needs its own key once the game's bindings are mapped.
- Map a controller layout explicitly in `gamecontrollerdb.txt` if the DualShock
  or Xbox pad comes up wrong.
- Analogue stick curves and deadzone for the keyboard are not a thing, but pad
  deadzone in keys.ini can still be tuned.

### Graphics

- Ship the 16:9 patch by default and check the HUD against a real 4:3 frame.
- `PS2_SCALE=2` plus the `F2` picture looks, and `PS2_SHARP_2D` for the 2D art.
- Compare frames against PCSX2 renders of the same scene to find drawing bugs
  worth reporting upstream. The runtime has `--frame-at` and a replay feature
  for exactly this.

### Performance and memory

- The game's own Options menu has a 60 Hz switch. Use it: it lifts the cap from
  50 to 60 fps without touching the recompiler.
- `PS2_SCALE=1` for speed, `2` for looks.
- VU programs are compiled and cached in `games/<name>/vu1`, so the second
  start is faster than the first.
- Upstream has a `Make it faster` option in the quick menu. Check what it
  changes before shipping a default.
- Memory sits around 250 MB; nothing here needs work unless a level load spikes.

### Packaging

- A single launcher per OS that finds the ISO, remembers widescreen and scale,
  and starts the program.
- A desktop entry on Linux, a shortcut on Windows.
- Bundle the built program next to its disc image so the folder can be moved
  to another PC, which the runtime already supports.
