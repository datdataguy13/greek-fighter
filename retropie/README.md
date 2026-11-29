# Greek Fighter on RetroPie

Needs a **Raspberry Pi 4 or 5** (the Pi 3's GPU doesn't support OpenGL ES 3)
running a **64-bit** Raspberry Pi OS with RetroPie installed on top. The old
32-bit RetroPie images (Raspbian Buster) have graphics drivers too old for
Godot 4, and the game crashes there.

1. Download `greek-fighter-retropie.zip` from the project's Releases page.
2. Copy it to the Pi (USB stick, or `scp greek-fighter-retropie.zip pi@retropie.local:`).
3. On the Pi (press F4 in EmulationStation for a terminal, or SSH in):

       unzip greek-fighter-retropie.zip -d greek-fighter
       bash greek-fighter/install.sh

4. Restart EmulationStation. Greek Fighter is under **Ports**.

Controllers: the first gamepad is player 1, the second is player 2.
D-pad / left stick moves (up jumps); X = punch, A = kick, B = heavy,
Y or RB = special. In a fight, any other button (Start, Select, LB, the
triggers, a stick click) pauses and shows both move lists. **Select + Start
together** quits straight back to EmulationStation; QUIT on the title screen
does too.

If a button does nothing, add `export GF_PADLOG=1` as line 2 of
`~/RetroPie/roms/ports/greek-fighter/session`, press each button in the game,
then `grep PAD ~/greek-fighter.log` shows what the pad sent.

The installer picks the 64-bit or 32-bit build to match your Pi's OS, adds
Ports to EmulationStation if it isn't there yet (it may ask for your
password for that), and the first time it runs installs a minimal X server
(Godot games need one).

The Pi build is tuned for the Pi's GPU: it switches the screen to 720p
while it runs (the size the game is drawn at) and draws edges without
smoothing, which cuts the shapes drawn each frame by about two-thirds.
`~/greek-fighter.log` has the frame rate once a second (`Project FPS: ...`)
and, if the game ever crashes, what it printed.
