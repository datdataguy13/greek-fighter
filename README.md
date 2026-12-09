# Greek Fighter

A two-player fighting game in the spirit of Street Fighter, starring the gods,
heroes and heroines of Greek myth. Built with Godot 4 (GDScript). All art,
sound and music is generated in code, so the project has no image or audio files.

## Play it

- **In a browser (nothing to install):** https://datdataguy13.github.io/greek-fighter/
  Works in Chrome, Edge, Firefox and Safari on a computer, and gamepads work too.
  It counts visits and fights started, without cookies or anything personal
  (see [Visit counts](#visit-counts)).
- **Download for Mac, Linux or Raspberry Pi:** get the zip for your machine from
  the [Releases page](https://github.com/datdataguy13/greek-fighter/releases).
  - **Mac:** unzip and open *Greek Fighter.app*. It isn't from the App Store,
    so the first time macOS will refuse to open it. Go to *System Settings >
    Privacy & Security* and click **Open Anyway** next to Greek Fighter (you
    only need to do this once).
  - **Linux:** unzip and run `./greek-fighter.x86_64`.
  - **Raspberry Pi / RetroPie** (Pi 4 or 5, 64-bit): on the Pi, run
    `cd ~ && wget -O greek-fighter-retropie.zip https://github.com/datdataguy13/greek-fighter/releases/latest/download/greek-fighter-retropie.zip && unzip -o greek-fighter-retropie.zip -d greek-fighter && bash greek-fighter/install.sh`,
    then restart EmulationStation; it's under Ports. Controls and details:
    [retropie/README.md](retropie/README.md).
- **From the source code:** install [Godot 4.7](https://godotengine.org/download)
  (on a Mac: `brew install --cask godot`), download this repo, open
  `project.godot` in Godot and press F5. Or from a terminal:

      /Applications/Godot.app/Contents/MacOS/Godot --path .

## Controls

|            | Player 1 | Player 2 | Gamepad (Xbox letters) |
|------------|----------|----------|---------|
| Move       | W A S D  | Arrows   | D-pad / left stick |
| Punch      | F        | K        | X |
| Kick       | G        | L        | A |
| Heavy      | H        | ;        | B |
| Special    | T        | O        | Y or RB |

Esc or P pauses and shows both fighters' move lists. Gamepad 1 is player 1,
gamepad 2 is player 2. In menus, Punch (or Enter) selects and Kick goes back
on the keyboard; on a gamepad the bottom face button picks and the right one
goes back (Xbox A / B, PlayStation cross / circle, Switch B / A).

**Changing keys:** pick **CONTROLS** on the title menu, or in the pause menu
during a fight. Choose an action, press Punch or Enter, then press the new key.
A key that's already in use swaps over, so no key ever does two things. The
**LAYOUT** row has ready-made sets: Classic (above), Spread Out (more room
between two players' hands), One Player (arrows to move, A S D F to fight) and
Number Pad (player 2 on a full-size keyboard's number pad). Keys are saved
right away and remembered next time, in the browser too. Esc, P and Enter stay
fixed for the menus.

**Gamepads:** the game recognises Xbox, PlayStation, Switch, GameCube-style,
SNES-style USB and arcade-stick controllers and sets their buttons up to
match. **CONTROLS → GAMEPADS** shows a drawing of each player's controller
with what every button does; buttons light up as you press them. If it
guessed the wrong kind, pick the right one there. To change what a button
does, go to the BUTTONS row, press the button, then left / right to make it
Punch, Kick, Heavy, Special or nothing (an action can have more than one
button). Both are remembered for that controller; RESET BUTTONS puts its
starting layout back. Start, Select and Home always pause and can't be
changed. With no controller plugged in you can still look through them.

**Throws:** stand close, hold toward or away from the opponent and press
Heavy.

The pause screen's move list shows each player's own button or key next to
every move, e.g. "D, DF, F + PUNCH (SQUARE)", following any changes you made.

- Hold **back** to block. Crouch-block low attacks; stand to block jump attacks.
- **Punch > Kick > Heavy** chains into a combo, and normals cancel into specials.
- **Forward or back + Heavy** up close throws (throws beat blocking).
- Double-tap forward or back to dash.
- Specials: **Special**, **forward/back + Special**, **down + Special**
  (or the classic motions: quarter-circle forward + Punch, forward-down-down/forward
  + Punch, quarter-circle back + Kick). Some fighters have an air Special.
- Super: when the meter is full, each fighter has their **own** three-part
  command: two directions, then a button. The pause menu shows it.

| Fighter   | Super command          | Fighter   | Super command           |
|-----------|------------------------|-----------|-------------------------|
| Zeus      | down, down + Special   | Odysseus  | fwd, back + Heavy       |
| Poseidon  | back, fwd + Heavy      | Jason     | down, fwd + Special     |
| Hades     | down, back + Special   | Atalanta  | down, down + Kick       |
| Athena    | back, fwd + Special    | Heracles  | fwd, down + Heavy       |
| Ares      | down, fwd + Heavy      | Hippolyta | down, back + Heavy      |
| Artemis   | fwd, back + Special    | Medusa    | back, down + Special    |
| Hermes    | down, fwd + Kick       | Medea     | fwd, down + Special     |
| Achilles  | down, down + Heavy     |           |                         |

Enter the two directions quickly (within about a third of a second); "down,
down" needs the stick back to neutral in between.

## Modes

- **Story mode:** pick a fighter and win ten fights across the arenas. Fights
  1-8 are drawn at random, fight 9 is your fighter's rival and fight 10 is their
  final battle. Before each fight a versus screen shows the arena, what the
  opponent has to say and a tip for beating them; before the rival and the
  final battle the two fighters have a few words first, and the beaten final
  opponent gets the last word. Lose and you can continue
  (the CPU eases off a little each time); win all ten for your fighter's ending.
  The CPU LEVEL setting on the title screen sets how hard the journey is.
- **2 player versus**, **1 player vs CPU** and **watch CPU vs CPU**.
  The fighter and arena select screens each end with a **RANDOM** tile.
  Before the first round the two fighters trade a few words (fighters with
  history in the myths have their own exchanges); press Punch or Enter to
  skip ahead. Mid-fight they shout when a super starts and after a perfect
  or comeback round, and some win quotes are aimed at a particular opponent.
- **Costumes:** every fighter has three looks: their classic one and two
  alternates. After choosing a fighter, press left/right to pick an outfit,
  then Punch to lock it in. Costumes change only the look, never the moves.
  In a mirror match the second player always gets a different outfit.
  Story-mode opponents sometimes turn up in an alternate costume.

The title screen also has a MUSIC on/off switch (remembered between runs).

## Fighters

Zeus, Poseidon, Hades, Athena, Ares, Artemis, Hermes, Achilles, Odysseus,
Jason, Atalanta, Heracles, Hippolyta, Medusa, Medea.

## Arenas

Mount Olympus, Walls of Troy, River Styx, the Labyrinth, Deck of the Argo,
the Acropolis, Oracle of Delphi, Cyclops' Cave, Olympia Stadium, the Forge of
Hephaestus and the Garden of the Hesperides. Each has its own song.

## How the code is laid out

    scripts/sim/     the rules: fighters, moves, hits, rounds, CPU (no drawing, no engine input)
    scripts/data/    roster.gd (stats and moves; voice, element and victory pose), looks.gd (what each
                     fighter looks like, and their costumes), story.gd (story mode: rivals, taunts,
                     tips, intros and endings), banter.gd (face-offs, shouts and win quotes outside story mode)
    scripts/art/     rig.gd + poses.gd (cartoon fighters), stage_art.gd, fx.gd
    scripts/ui/      title, fighter select, arena select, versus and story pages, fight screen and HUD
    scripts/audio/   sfx.gd (sound effects and voices), songs.gd (the soundtrack as note data),
                     music.gd (the chiptune synth that plays it)
    tests/           rules tests
    tools/           balance run, screenshot and art-check helpers

- **Add a fighter:** add a look to `scripts/data/looks.gd` (and its id to `ORDER`)
  and an entry to `scripts/data/roster.gd`, with a `super_cmd` no one else
  uses (the tests check).
  Add their voice, element and victory pose to `Roster.FLAVOR`, their lines
  to `scripts/data/banter.gd`, and a story in `scripts/data/story.gd` and two costumes in
  `Looks.COSTUMES` too (`GALLERY=costumes:<page>` with tools/gallery.gd draws
  them all side by side).
- **Change the sound effects:** every sound is a recipe in `Sfx.recipes()`
  (`scripts/audio/sfx.gd`); which one plays for each element and projectile
  is in the tables at the top of `scripts/ui/fight.gd`. `tools/sfx_check.gd`
  measures them all and, with `SFX_OUT=<folder>`, saves each as a `.wav`.
  Like the music, exported builds don't synthesise them while running:
  `tools/export.sh` runs `tools/bake_sfx.gd`, which saves every sound to
  `assets/sfx/` (build output, not in git), and the game loads those.
  Fighters' grunts are one set of voices played at each fighter's own pitch.
- **Add an arena:** add an entry to `LIST` in `scripts/art/stage_art.gd` and a
  matching draw function, and a song with the same id in `scripts/audio/songs.gd`.
- **Change the music:** every tune is a few lines of text in
  `scripts/audio/songs.gd` (the format is explained at the top of the file).
  `tools/music_check.gd` checks the songs and, with `MUSIC_OUT=<folder>`, saves
  each one as a `.wav` to listen to.
  Exported builds don't synthesise the music while running: `tools/export.sh`
  first runs `tools/bake_music.gd`, which renders every song to
  `assets/music/` (build output, not in git), and the game loads those. When
  running from the editor without them, the game synthesises the songs itself.

## Tests and balance

    G=/Applications/Godot.app/Contents/MacOS/Godot
    $G --headless --path . -s res://tests/test_sim.gd      # fight rules
    $G --headless --path . -s res://tests/test_combat.gd   # input helpers
    $G --headless --path . -s res://tests/test_story.gd    # story mode, songs, elbows and knees
    $G --headless --path . -s res://tools/music_check.gd   # render and measure every song
    $G --headless --path . -s res://tools/sfx_check.gd     # make and measure every sound effect
    $G --headless --path . -s res://tools/balance.gd       # CPU vs CPU, every matchup

The balance tool prints each fighter's win rate when the CPU plays both sides.
Set `BALANCE_N` (games per matchup) and `BALANCE_DETAIL=1` (damage by move).
After adding a script with a new `class_name`, run `tools/import.sh` once.

## Building and releasing

Every push to `main` runs the tests on GitHub, builds every version and
updates the browser version on GitHub Pages
(see [.github/workflows/build.yml](.github/workflows/build.yml)).
To publish downloads, tag a version:

    git tag v1.0 && git push origin v1.0

and the Mac, Linux, web and RetroPie zips appear on the Releases page.

To build on your own machine instead, install Godot's export templates once
(in Godot: Editor > Manage Export Templates > Download) and run
`tools/export.sh`; the zips land in `build/dist/`.

The project uses the Compatibility (OpenGL) renderer and scales to any
screen, which is what the web and the Raspberry Pi need.

## Visit counts

The browser version uses [GoatCounter](https://www.goatcounter.com), a free,
open-source and privacy-friendly counter, to show roughly how many people
play it. It sets no cookies, stores nothing on your device and doesn't track
you across sites, so there's no cookie banner.

What it records:

- **A visit** when the page opens: the page address, the site that linked to
  it (if any), browser and operating system, screen size and country (worked
  out from your IP address, which isn't stored).
- **An event** when something happens in the game: `fight-story`, `fight-2p`,
  `fight-cpu` or `fight-watch` when a fight starts (by mode), and
  `story-complete` when someone reaches a story ending. Nothing about who you
  are, which fighters you pick or how you play.

What doesn't count:

- The Mac, Linux and Raspberry Pi downloads send nothing at all. Only
  GitHub's download counts on the Releases page say how often they're
  downloaded.
- Running the web build on your own computer (localhost), bots, and browsers
  with an ad or tracker blocker aren't counted.

How it's wired up, for anyone changing it:

- `export_presets.cfg`: the Web preset's `html/head_include` adds GoatCounter's
  script to the page, with the site address
  (`https://greekfighter.goatcounter.com/count`). Point it at your own
  GoatCounter site if you publish a copy of the game, or remove the line to
  turn counting off.
- `scripts/analytics.gd`: `Analytics.event(name)` sends an event. It only does
  anything in the browser version, and does nothing if the script was blocked.
  `scripts/game.gd` calls it when a fight or an ending screen starts.

## License

The code is MIT licensed (see [LICENSE](LICENSE)). The Bangers font is by
Vernon Adams under the SIL Open Font License.
