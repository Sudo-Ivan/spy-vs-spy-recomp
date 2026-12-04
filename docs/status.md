# Status

Measured on 2026-12-02 and 2026-12-03 on Linux (CachyOS, Ryzen 9 5900X,
RX 6800 XT, Vulkan), PAL disc `SLES-53078` v1.01, recompiler pin `157e178`.

## What works

| Area | Result |
| --- | --- |
| Boot to title | works; Start skips the films (about 4 000 frames instead of 16 000) |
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
| LAN and online multiplayer | adapter and lobby work; the session list stays empty |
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

The runtime emulates the network adapter, so the game's own IOP drivers work.
DEV9 answers the interface probes, a 93C46 EEPROM behind the SPEED chip holds
the MAC address and its checksum, the PHY brings the link up a second after a
reset, and the SMAP Ethernet part has a register file, TX and RX FIFOs and
buffer descriptor rings. `DEV9.IRX`, `ENT_DEVM.IRX`, `ENT_SMAP.IRX`,
`EENETCTL.IRX` and `EZNETCTL.IRX` load unmodified and bring up the game's own
IP stack.

The adapter's own `DEV9.IRX` runs a loopback self test before it hands the SMAP
over to `ENT_SMAP`. That test sets `SMAP_R_BD_MODE` to byte-swapped descriptors,
writes a 1514-byte counter pattern through the TX FIFO and waits for `RXEND`,
`TXEND` and `TXDNV`. The emulation used to read descriptors little-endian only,
misread the test's length as 59909 bytes, never looped the frame back and failed
with `dev9: smap initialization failed, 6`; the game then continued without an
adapter. Following `BD_MODE` fixed that, so a cold boot now initialises the
adapter, reads `PS2_MAC` from the EEPROM and transmits with it. The earlier work
that only worked from a save state was working around this.

Receive took a second bug. Frames were written into the RX buffer descriptors
and `RXEND` was raised, but the driver never looked at them: it only walks its
ring while `SMAP_R_RXFIFO_FRAME_CNT` (0xF3C) is above zero, and the emulation
never counted a frame. The ring was also filled at the first free descriptor
instead of in order, while the driver reads one descriptor per frame and stops
at the first one it has not been given; after the first frame it would wait for
an entry that never came. With the count kept and the ring walked in order, the
driver now consumes what arrives: a trace of 15 injected ARP requests shows 15
`SMAP_R_RXFIFO_FRAME_DEC` writes.

Frames do not go to a wire. A small UDP relay (port 36543 by default) carries
them between copies. Each copy sends every frame once to its peer list
(`255.255.255.255` by default) and accepts frames from other copies; its own
are recognised by an 8-byte instance id and dropped. The older default sent to
both `255.255.255.255` and `127.255.255.255`, which delivered every frame twice
on one machine. Across machines the copies share the port or name each other
with `PS2_NET_PEERS`.

What was checked:

- Settings: with `PS2_NETCNF_DIR` set, `mc0:/BWNETCNF/...` is served from a
  host folder, and the game enters the LAN flow instead of reporting that it
  cannot find a network configuration.
- Adapter: a cold boot (no save state) initialises SMAP, and `ent_smap` reports
  `PHY chip: DP83846A1` and `100BaseTX Full Duplex Mode without Flow Control`.
- MAC: with `PS2_MAC=02:00:00:00:00:51` the driver caches that address and the
  game transmits frames whose source is `02:00:00:00:00:51`.
- Traffic: on `CURRENT GAMES` each copy broadcasts an 18-byte UDP packet to
  `192.168.80.255:1001` every two seconds, and two copies with different
  addresses both send and both receive.
- Receive: the IOP driver takes frames out of the RX ring (the defect above),
  including ARP requests sent from the host with a small packet injector.
- Lobby: both copies reach `CURRENT GAMES`, and a host reaches CREATE LAN GAME
  and the PLAYERS countdown.

**Joining is not solved.** Two copies exchange the two-second probe, but a
hosted session never appears in the other copy's `CURRENT GAMES` list, and the
host transmits nothing at all once it leaves `CURRENT GAMES` for the PLAYERS
screen. The probe payload is the same on both copies and carries no session
information, so the list must come from a message the host never sends.

The frames do reach the driver, and stop there. An ARP request for the
console's own address gets no reply, and a run with `--trace-iop` shows the EE
never calls the EENET modules' RPC servers (`ENT_SMAP`'s two servers are
registered and never called) and no SIF DMA to the EE happens while frames
arrive. So the missing piece is between the IOP driver and the game's EE-side
network stack; the adapter side is no longer the suspect. LAN play stops at the
lobby until that handover is understood.

Limits: each copy needs its own address and MAC (`PS2_MAC`, or the last octet
of `--lan`). A save state carries the MAC of the console it was made on. The
relay is a hub with no switching, NAT or IPv6, and it only carries frames the
game itself sends.

The ONLINE menu needed Take-Two's matchmaking service and cannot work.

Three or four local players also need a multitap, which the runtime does not
emulate.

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
- No multitap, light guns or camera. The network adapter is emulated (see above).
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
