# Greek Fighter on RetroPie

Needs a **Raspberry Pi 4 or 5** (the Pi 3's GPU doesn't support OpenGL ES 3)
running a **64-bit** Raspberry Pi OS with RetroPie installed on top. The old
32-bit RetroPie images (Raspbian Buster) have graphics drivers too old for
Godot 4, and the game crashes there.

## Install or update

On the Pi (press F4 in EmulationStation for a terminal, or SSH in), run this
one line. It downloads the latest release and installs it:

    cd ~ && wget -O greek-fighter-retropie.zip https://github.com/datdataguy13/greek-fighter/releases/latest/download/greek-fighter-retropie.zip && unzip -o greek-fighter-retropie.zip -d greek-fighter && bash greek-fighter/install.sh

Then restart EmulationStation. Greek Fighter is under **Ports**. Run the same
line again to update to a newer release (quit the game first).

### Automatic updates

To have the Pi keep itself up to date, install with `--auto-update`:

    bash ~/greek-fighter/install.sh --auto-update

Every 15 minutes it checks for a new build and installs it, but never while
the game is running. These are the newest builds from `main`, which can be
ahead of the numbered releases. `~/greek-fighter-update.log` lists what it
installed. Turn it off with `--no-auto-update`.

No internet on the Pi? Download `greek-fighter-retropie.zip` from the
[Releases page](https://github.com/datdataguy13/greek-fighter/releases) on a
computer, copy it to the Pi's home folder (USB stick, or
`scp greek-fighter-retropie.zip pi@retropie.local:` from the computer), then
on the Pi: `unzip -o greek-fighter-retropie.zip -d greek-fighter && bash greek-fighter/install.sh`.

## Controls

The first gamepad is player 1, the second is player 2. The game works out
what kind of controller each one is from its name and sets up its buttons to
match. **CONTROLS → GAMEPADS** on the title menu (or the pause menu) shows a
drawing of it with every button's job, lights buttons up as you press them,
and lets you pick a different kind if it guessed wrong. On its BUTTONS row,
press any button and then left / right to change what it does; RESET BUTTONS
undoes that. Both are remembered for that controller. The stick or D-pad moves (up jumps).

An 8-button arcade pad (a "USB Gamepad" encoder, two rows of four):

|            | 1     | 2     | 3     | 4       |
| ---------- | ----- | ----- | ----- | ------- |
| Top row    | Punch | Punch | Heavy | Special |
| Bottom row | Kick  | Kick  | Heavy | Special |

A GameCube-style pad: **A** punch, **B** kick, **X** heavy, **Y** or **Z**
special. Xbox, PlayStation, Switch and SNES-style pads: left face button
punch, bottom kick, right heavy, top or right shoulder special.

In menus the bottom face button picks and the right one goes back:
Xbox **A** / **B**, PlayStation **cross** / **circle**, Switch and SNES-style
**B** / **A** (the bottom button picks), GameCube **A** / **B**. On an arcade pad,
punch, heavy or special picks and kick goes back. Start also picks.

- **Select** pauses a fight: both players' move lists, RESUME and QUIT TO MENU.
  On that menu, the pick button or Start picks; the back button or Select resumes.
- **Select + Start** together quits straight back to EmulationStation.
  QUIT on the title screen does too.

If a button does nothing, add `export GF_PADLOG=1` as line 2 of
`~/RetroPie/roms/ports/greek-fighter/session`, press each button in the game,
quit with Select + Start, and `grep PAD ~/greek-fighter.log` shows what the
pad sent and what kind of controller the game took it for.

## What the installer does

It picks the 64-bit or 32-bit build to match your Pi's OS, adds Ports to
EmulationStation if it isn't there yet (it may ask for your password for
that), and the first time it runs installs a minimal X server (Godot games
need one).

The Pi build is tuned for the Pi: it switches the screen to 720p while it
runs (the size the game is drawn at), draws without edge smoothing, batches
its shapes, and repaints the stage and each fighter in turn. A Pi 4 runs
fights at about 55 fps. The menus and story screens work the same way: their
backgrounds are painted once and the fighters on them in turn.

## Crash logs

Every run gets its own log in `~/greek-fighter-logs` (the last 15 are kept),
and `~/greek-fighter.log` points at the newest. It has:

- the frame rate once a second (`Project FPS: ...`)
- a `[game]` line, with the time, each time the screen changes (which
  fighters, costumes and arena)
- a `[mon]` line every 5 seconds: temperature, throttling flags, CPU and GPU
  clocks, core voltage, load and memory
- any new kernel messages, as `[kernel]` lines

The monitor flushes everything to the SD card every 5 seconds, so even if the
whole Pi freezes or loses power, the log shows what happened up to the last
few seconds. A `throttled=` value other than `0x0` means under-voltage or
overheating (see the Raspberry Pi docs for `vcgencmd get_throttled`).

If the screen ever goes black after about 10 minutes and the log shows
`Project FPS: 1`, that is X's screen blanking (a gamepad doesn't count as
activity to X). The launcher turns it off; `DISPLAY=:0 xset q` over ssh
shows `Monitor is Off` while it is happening.
