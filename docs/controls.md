# Controls

The program maps a DualShock 2 onto the keyboard and mouse. A real controller
is picked up automatically when it is connected.

## Keyboard

| Key | PlayStation 2 | In a level |
| --- | --- | --- |
| `W` `A` `S` `D` | left stick | walk; a tap sneaks |
| arrow keys | d-pad | menus |
| `I` `J` `K` `L` | right stick | camera |
| `Space`, `Enter` | Cross | jump |
| `E`, middle mouse | Circle | pick a weapon |
| `G` | Square | interact: doors, switches, pick up |
| right mouse button | Triangle | pick a mine or trap |
| `F`, left mouse button | R1 | attack, set a trap or mine |
| `Shift`, Mouse X2 | L1 | target lock |
| `R` | R2 | centre the camera |
| `Q` | L2 | |
| `X` | L3 | |
| `C` | R3 | |
| `Esc` | Start | pause |
| `Tab`, `Backspace` | Select | objective (story mode), map (classic) |

The mouse drives the camera by default (`mouse_stick = right`), and the left
button attacks. Interact moved from the left button to `G` so one click cannot
do both. A click has to last about one frame to register, which a real hand
always does; automation that taps for a few milliseconds may be missed.

Program keys, not game buttons: `F1` quick menu, `F2` picture look, `F5` quick
save, `F8` quick load, `F9` problem report, `F11` fullscreen.

## Changing them

`F1` then `Change keys`, or edit `games/<name>/keys.ini`, which is created on
the first start. The game reads the file again when you come back to the
window, so a change takes effect without a restart. `config/keys.ini` in this
repository is copied in once as a starting point.

Two settings worth knowing about:

- `mouse_stick = right` turns the mouse into the camera and locks the pointer
  in the window. `mouse_speed` and `mouse_deadzone` tune it. Speed 1 already
  reaches a full stick at normal hand speed, so higher mostly shortens the
  travel needed.
- `scale = 2` renders at twice the internal resolution. `PS2_SCALE` overrides
  it for one run.

## Video mode

The PAL disc runs at 50 Hz by default. `./scripts/play.sh --ntsc` measured 60.0
fps with no visible cost on the test machine, so it is the recommended way to
play this port. The game also has Options > Video Mode with `NTSC 60HZ` and
`PROGRESSIVE SCAN`. Both switch the display live, but in testing the choice was
not kept across a restart (the next boot came up PAL 50), and after keeping
Progressive Scan the pad stopped answering on that screen until the program was
restarted. `--ntsc` avoids both problems and gives the game 60 Hz timing from
the first frame.

## Differs from a console

- No analogue button pressure. The pad is digital on the keyboard side.
- No multitap, so three or four local players are out. Two controllers are
  supported.
- The network adapter is emulated, so the LAN screens appear and the game
  needs network settings. `scripts/play.sh --lan ADDRESS` writes them. Joining
  a hosted game does not work yet; see [Multiplayer](../README.md#multiplayer).
- No light gun and no camera.
