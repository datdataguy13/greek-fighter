# Greek Fighter

A two-player fighting game in the spirit of Street Fighter, starring the gods,
heroes and heroines of Greek myth. Built with Godot 4 (GDScript). All art,
sound and music is generated in code, so the project has no image or audio files.

## Play it

- **In a browser (official page, nothing to install):** https://datdataguy13.github.io/greek-fighter/
  Also at https://playgreekfighter.com. Progress is saved separately on each.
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

**On a phone or tablet:** open the browser page. A thumb pad and four attack
buttons appear on the screen, menus can be tapped, and II pauses. It works
sideways (the buttons sit at the sides) or upright (below the picture). On an
iPhone, Share > Add to Home Screen plays it full screen; on Android, tap FULL.
Pressing a key or a gamepad button puts the on-screen controls away. They
control player 1 only, so 2 player versus needs gamepads.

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
| Achilles  | down, down + Heavy     | Perseus   | back, down + Kick       |
| Hera      | down, back + Punch     |           |                         |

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

- **Labours of Heracles:** twelve trials with their own rules, opened one at a
  time: Artemis, furious that you caught her golden hind (45 seconds to beat
  her), Hermes and a flock of diving Stymphalian crows, a flooded stable, arrows from
  the sky, a fight with no jumping and more. Seven are
  boss fights against the monsters themselves: the Nemean Lion (specials barely
  scratch it), the Lernaean Hydra (it heals, and grows more heads each round),
  the Erymanthian Boar, the Cretan Bull, three-bodied Geryon (shield, spear and
  axe: fell each warrior in turn while his two-headed dog runs at you) and
  three-headed Cerberus. The giant king Diomedes brings his four man-eating
  mares: trick each into biting him and she is tamed. Finish all
  twelve and a thirteenth appears: Kronos himself.
- **Tournament:** up to 4 players join by pressing OK on their own controller
  (or side of the keyboard) and choose fighters and outfits all at once on the
  fighter grid; Special sets the CPU level. That controller stays theirs:
  controller 3 is PLAYER 3 from the grid to the final. The next screen adds the
  CPU entrants and can still change everything. 3 to 8 entrants of your own, any mix of players and CPU,
  in a seeded knockout bracket with byes. SIZE 16 fills the rest of a
  16-place bracket with CPU fighters nobody picked (numbered, "Zeus II", only
  if there aren't enough to go round), drawn from both sides towards the
  final. BEASTS ON lets the Nemean Lion, Hydra, Erymanthian Boar, Cretan Bull,
  Cerberus, Geryon and Diomedes enter as CPU fighters. Players are the top seeds, so they're
  spread across the bracket. Players' matches are fought; CPU-only matches
  are watched or decided quickly in the background, and SIMULATE ALL runs
  them all until a player's match is next. Setup also picks each entrant's
  fighter and outfit (Special changes it) and the CPU level. Up to 4 players each keep their own controller: player 1 always
  fights on the left, player 2 on the right, players 3 and 4 on gamepads 3
  and 4 (a missing one falls back to the side's controller). With more than
  4 players, controllers 1 and 2 are passed around; the bracket says who
  uses which before each fight, and Special there tells you which player you are.
- **Training:** your moves stay on screen while you fight a dummy that stands, crouches, jumps, blocks or plays as
  the CPU. Health and meter refill, and the screen shows hitboxes, your recent
  inputs and the frame advantage of each move. Pause for the dummy settings.
- **Hall of Heroes:** what you've unlocked and how to unlock the rest, story
  endings to watch again, chronicles you've earned, and your records.
- **Chronicles:** finishing a story, all twelve labours, the Titan or a
  tournament writes a short epic poem about your run, kept in the Hall.

**Divine meddling and stage hazards** (both can be turned off in OPTIONS):
now and then a god steps in. Zeus throws bolts, Poseidon floods the floor,
Hermes speeds everyone up, Ares doubles the damage, Athena heals whoever is
behind, Apollo fills the super meters and Hades' hands reach up from below.
Every arena also has a hazard of its own (the Minotaur in the Labyrinth,
arrows at Troy, a wave on the Argo, a loose bull and slippery piles in the
Augean Stables, where the cow at each end kicks, and so on), always announced a moment
before it hits, so you can jump, crouch or block. A fighter knocked hard into
the edge of the screen **wall splats** and takes extra damage.

**Unlocks** are saved between runs: Persephone joins after you finish any
story, Kronos after you beat him in the thirteenth labour, Perseus after
you finish Medusa's story and beat him when he storms in, and Hera after you
beat Zeus in 1 player vs CPU and then Hera herself, who storms in to avenge him. Finishing a
story with a fighter earns their Olympian Gold costume; winning a tournament
with them earns their Marble Statue.

**Controllers:** a banner shows each pad connecting or disconnecting and which
player it belongs to. If a player's pad drops mid-fight the game pauses. On the
Pi, the pause menu has EXIT TO EMULATIONSTATION.

**Draws:** a drawn round (time out on even health, or a double K.O.) counts
for both fighters, unless that would decide the match. A draw never decides a
match: nobody scores and they fight an extra round instead (READY AGAIN?).
After nine rounds a deciding draw stands and the match is a draw.

The title screen groups the modes: ARCADE (story mode and the labours) and
VERSUS (1 player vs CPU, 2 player versus, tournament), then training, watch,
the Hall of Heroes and options (also in both sub-menus). Kick backs out of a
sub-menu. The fighter select screen shows the CPU's difficulty in the top
corner whenever a CPU is fighting; Special changes it.

OPTIONS on the title screen has the CPU level, music, divine meddling, stage
hazards and the controls page (all remembered between runs).

## Fighters

Zeus, Poseidon, Hades, Athena, Ares, Artemis, Hermes, Achilles, Odysseus,
Jason, Atalanta, Heracles, Hippolyta, Medusa, Medea, and four to unlock:
Persephone, Kronos, Perseus and Hera.

## Arenas

Mount Olympus, Walls of Troy, River Styx, the Labyrinth, Deck of the Argo,
the Acropolis, Oracle of Delphi, Cyclops' Cave, Olympia Stadium, the Forge of
Hephaestus, the Garden of the Hesperides and the Augean Stables. Each has its own song.

## How the code is laid out

    scripts/sim/     the rules: fighters, moves, hits, rounds, CPU, arena.gd (gods and hazards)
                     (no drawing, no engine input)
    scripts/data/    progress.gd (saved unlocks and records), labours.gd, beasts.gd, tournament.gd, chronicle.gd,
                     roster.gd (stats and moves; voice, element and victory pose), looks.gd (what each
                     fighter looks like, and their costumes), story.gd (story mode: rivals, taunts,
                     tips, intros and endings), banter.gd (face-offs, shouts and win quotes outside story mode)
    scripts/art/     rig.gd + poses.gd (cartoon fighters), beast_art.gd (the labour monsters), stage_art.gd, fx.gd
    scripts/ui/      touch.gd (on-screen controls for phones), title, fighter select, arena select, versus and story pages, fight screen and HUD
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
Set `BALANCE_N` (games per matchup), `BALANCE_DETAIL=1` (damage by move) and
`BALANCE_ONLY=<id,id>` (only matchups involving those fighters).
After adding a script with a new `class_name`, run `tools/import.sh` once.

Set `GF_UNLOCK_ALL=1` to play with everything unlocked (nothing is saved). For
screenshots, `tools/game_shot.gd` also takes `GF_SCREEN=labours GF_MODE=labours
GF_LABOUR=<0-12>`, `GF_SCREEN=chronicle`, `GF_HAZARD_AT=<frame>` and
`GF_GOD_AT=<frame>:<god>`, `GF_DRAW_AT=<frame>`, `GF_MENU=arcade|versus` and
`GF_SCREEN=tournament GF_TOUR=setup|bracket|champion GF_TOUR_N=<3-8>
GF_TOUR_SIZE=16 GF_TOUR_BEASTS=1`.
`GF_BODY_AT=<frame>` fells one of Geryon's bodies.
`GALLERY=beasts:<id>` with tools/gallery.gd draws a beast in every state
(`beasts:geryon:<0-2>` for each of his bodies), and
naming a beast in `BALANCE_ONLY` runs it against the roster.

## Building and releasing

Every push to `main` runs the tests on GitHub, builds every version and
updates the browser version on GitHub Pages, its copy at
https://playgreekfighter.com (through the
[playgreekfighter](https://github.com/datdataguy13/playgreekfighter) repo) and
the build that Raspberry Pis with
[auto-updates](retropie/README.md#automatic-updates) install by themselves.
The run fails if any of the three didn't get the new build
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
