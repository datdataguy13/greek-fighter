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

No internet on the Pi? Download `greek-fighter-retropie.zip` from the
[Releases page](https://github.com/datdataguy13/greek-fighter/releases) on a
computer, copy it to the Pi's home folder (USB stick, or
`scp greek-fighter-retropie.zip pi@retropie.local:` from the computer), then
on the Pi: `unzip -o greek-fighter-retropie.zip -d greek-fighter && bash greek-fighter/install.sh`.

## Controls

The first gamepad is player 1, the second is player 2. The Pi build is laid
out for an 8-button arcade pad, two rows of four; the stick moves (up jumps):

|            | 1     | 2     | 3     | 4       |
| ---------- | ----- | ----- | ----- | ------- |
| Top row    | Punch | Punch | Heavy | Special |
| Bottom row | Kick  | Kick  | Heavy | Special |

- **Select** pauses a fight: both players' move lists, RESUME and QUIT TO MENU.
  On that menu, punch or Start picks, kick or Select resumes.
- **Select + Start** together quits straight back to EmulationStation.
  QUIT on the title screen does too.

On an ordinary gamepad (Xbox style) the rows land on Y, A, X, LT and
B, LB, RB, RT. If a button does nothing, add `export GF_PADLOG=1` as line 2 of
`~/RetroPie/roms/ports/greek-fighter/session`, press each button in the game,
quit with Select + Start, and `grep PAD ~/greek-fighter.log` shows what the
pad sent.

## What the installer does

It picks the 64-bit or 32-bit build to match your Pi's OS, adds Ports to
EmulationStation if it isn't there yet (it may ask for your password for
that), and the first time it runs installs a minimal X server (Godot games
need one).

The Pi build is tuned for the Pi: it switches the screen to 720p while it
runs (the size the game is drawn at), draws without edge smoothing, batches
its shapes, and repaints the stage and each fighter in turn. A Pi 4 runs
fights at about 55 fps. The menus and story screens work the same way: their
backgrounds are painted once and the fighters on them in turn. `~/greek-fighter.log` has the frame rate once a
second (`Project FPS: ...`) and, if the game ever crashes, what it printed.
