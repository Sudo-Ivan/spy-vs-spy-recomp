# Controls

The program maps a DualShock 2 onto the keyboard and mouse. A real controller
is picked up automatically when it is connected.

## Keyboard

| Key | PlayStation 2 |
| --- | --- |
| `W` `A` `S` `D` | left stick |
| arrow keys | d-pad |
| `I` `J` `K` `L` | right stick (camera) |
| `Space`, `Enter` | Cross |
| `E` | Circle |
| left mouse button | Square |
| right mouse button | Triangle |
| `F` | R1 (fire) |
| `Shift` | L1 |
| `R` | R2 |
| `Q` | L2 |
| `X` | L3 |
| `C` | R3 |
| `Esc` | Start |
| `Tab`, `Backspace` | Select |

Program keys, not game buttons: `F1` quick menu, `F2` picture look, `F5` quick
save, `F8` quick load, `F9` problem report, `F11` fullscreen.

## Changing them

`F1` then `Change keys`, or edit `games/<name>/keys.ini`, which is created on
the first start. The game reads the file again when you come back to the
window, so a change takes effect without a restart. `config/keys.ini` in this
repository is copied in once as a starting point.

Two settings worth knowing about:

- `mouse_stick = right` turns the mouse into the camera and locks the pointer
  in the window. `mouse_speed` and `mouse_deadzone` tune it.
- `scale = 2` renders at twice the internal resolution. `PS2_SCALE` overrides
  it for one run.

## Video mode

The PAL disc runs at 50 Hz by default. `./scripts/play.sh --ntsc` measured 60.0
fps with no visible cost on the test machine, so it is the recommended way to
play this port. The game may also have its own 60 Hz switch in its Options menu;
that screen has not been checked against this build.

## Differs from a console

- No analogue button pressure. The pad is digital on the keyboard side.
- No multitap, so four-player local play is out for now.
- No network adapter, so the online modes cannot work.
