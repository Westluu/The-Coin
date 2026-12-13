# Art pass: pixel art look

A copy of [Prototype 3](../03-triage/) with its grey boxes replaced by pixel art, to answer one question from the [design scope](../../docs/game-design-scope.md): **what should the game look like?** It started with Prototype 3's rules and only the look changed; since then it has grown [upgrades](#upgrades) and [a goal with a boss fight](#the-goal-and-the-boss). Prototype 3 itself is untouched, for playtests.

It tries one direction:

- **2D pixel art, chunky and low-res.** The world is drawn at about 640x360 and scaled up, so every sprite sits on one pixel grid.
- **Rust and brass, with one blue thing.** The whole palette is warm (rust, brass, cream, dusty brown, steel). Bubbles' bowl is the only bright blue on screen, so the eye goes to the thing you protect. Its hearts are the same blue.
- **Cartoon faces.** Googly eyes on the bots, a white glove with a mallet for the hand, a smug fish.

![A round of play](screenshots/demo.gif)

| | |
|---|---|
| ![Opening](screenshots/1-opening.png) | ![A bot winding up to throw at the bowl](screenshots/2-bots-attack.png) |
| ![Sweeping](screenshots/3-sweeping.png) | ![Coins stamped](screenshots/4-coins.png) |

`screenshots/demo.mp4` is the same round, sharper and **with sound**. It is a scripted round, not a person playing: order, smash, sweep, net, mint, then buy an upgrade.

The sprites were matched to a mockup, `art_src/style_mockup.png`.

## Other looks to compare

- **Night, in the game.** Press **N**: the world turns deep violet, the bowl glows and the hand carries a light. It's a quick lighting pass over the same art (`night.gd`), there to see whether the mood is worth pursuing; scrap is harder to see in the dark.

  ![Night](screenshots/5-night.png)

- **Mockups only**, in `art_src/alternatives/`. None of these has art in the game:
  - `hand-drawn-cartoon.png`: inked cartoon, not pixel art.
  - `night.png`: the night mood the N key imitates.
  - `no-outlines-16-colours.png`: much lower resolution, no outlines, 16 colours.
  - `busier-pixel-art.png`: more detailed pixel art; rejected because clutter on the ground would hide scrap.

## Run it

```sh
godot --path prototypes/art-pass
```

Plays like Prototype 3 (see [its README](../03-triage/README.md) for how). **F1** shows the help and the debug line, which are hidden by default here. **N** switches the night look.

It opens maximised. Resize the window freely: the view stays about 360 art pixels tall at any size, with whole-number pixel sizes where one is close (a fractional size otherwise, in small windows such as the editor's Game panel). From the editor, **Run Project** (F5) works the same, though a game embedded in the editor's Game tab gets a smaller window than a maximised one.

**To try the boss straight away,** press **F2** in the game. **F3** during the fight leaves it one hit from beaten.

## Upgrades

Added on top of the art pass (Dec 8, 2026). Coins buy them, standing in for cash until there is a casino.

![The mint machine's upgrades](screenshots/6-upgrades.png)

**Anything you can upgrade has a signpost with a green arrow next to it.** Click the sign and its upgrades open in a panel beside it; click a row to buy. Click anywhere else, the sign again, or press **Esc** to close. A sign hops while something on it is affordable, and names itself (MINT, TOOLS, ROBOTS, BOWL) when the hand is near.

| Sign | Upgrade | What it does | First price | Levels |
|---|---|---|---|---|
| Mint machine | Melt speed | 15% less melt time per level (7.0s down to 1.9s) | 15 | 8 |
| | Batch size | +10 scrap melted at once (20 up to 100) | 20 | 8 |
| | Coin yield | +20% coins per scrap per level | 30 | 8 |
| | Hopper | +30 scrap the hopper holds (40 up to 220) | 12 | 6 |
| Tool crate (junkyard, top right) | Heavy mallet | +1 damage per hit (1 up to 4) | 45 | 3 |
| | Big mallet | Bigger hit area, and a bigger mallet | 20 | 4 |
| | Wide broom | +55 broom width | 15 | 4 |
| | Big net | +15 scrap per scoop, and a wider net | 15 | 4 |
| Doorway (robots) | Robot vacuum | Buys the vacuum; later levels are faster with a bigger bag | 60 | 5 |
| | Scrap chute | Scrap through the doorway slides straight into the hopper | 150 | 1 |
| | Auto order | Orders the free rusted heap by itself when the yard is nearly empty and no bot is awake. Click it again to switch it off | 40 | 1 |
| Bubbles' bowl | Extra heart | +1 heart (3 up to 5), and the new heart is full | 80 | 2 |
| | Bubble shield | A bubble round the bowl blocks one hit, then grows back (34s, down to 16s) | 70 | 4 |
| | Water spit | Bubbles spits at the nearest awake bot and stuns it for 3 seconds (every 14s, down to 6.5s) | 90 | 4 |
| | Aquarium | The goal. Buying it starts the boss fight (below) | 500 | 1 |

- **Prices** follow the usual idle-game curve: first price x growth ^ level. Buying everything costs about 10,500 coins.
- **Every number is in one table**, `UPGRADES` at the top of `upgrades.gd`.
- **New rule: the hopper has a limit.** It used to hold any amount; now scrap that doesn't fit spills back onto the floor ("HOPPER FULL"), so the hopper upgrade means something.
- The **V** and **D** keys still switch the vacuum and the chute on for free, for testing.

**Two small treats** came with the upgrades, to make smashing pay off more:

- **Shiny junk.** About 1 piece in 14 is gold and twinkles. It bursts straight into 12 coins.
- **Combos.** Break things within 1.6 seconds of each other and a combo counts up; from 3 in a row each break throws extra scrap. A barrel's chain reaction counts.

**Pacing check.** `ART_SHOT=/tmp/p ART_PLAY=8 ART_SIZE=640x360 godot --path prototypes/art-pass --fixed-fps 30` makes the game play itself for 8 minutes (bots first, then repairs, the cheapest upgrade it can afford, orders, smashing, sweeping, netting) and prints when each thing was bought. One run of the final build: first upgrade at 0:02 (you start with 20 coins), an upgrade about every 15 seconds after that, the robot vacuum at 4:33, 33 upgrades by minute 8, and 1,566 coins minted in all (about 200 a minute once it gets going). That meets "first upgrade within a minute" and "the vacuum arrives about 5 minutes in"; whether a buy every 15 seconds is too many is for a playtest. The self-player always buys the cheapest thing and never saves for the aquarium; a person who saved could afford it in about 4 to 5 minutes. It also never lets a bot land a hit, so it says nothing about danger.

## The goal and the boss

Added Dec 8, 2026. The run now has an end: **buy Bubbles his aquarium** (500 coins, the last row on the bowl's sign; the counter under the coins shows how close you are). Buying it brings **The Compactor**, and you fight it for the tank.

![The boss fight](screenshots/boss.gif)

| | |
|---|---|
| ![Dashing into the open mouth as a shockwave spreads](screenshots/7-boss.png) | ![The Compactor lining up a charge down its red lane](screenshots/8-boss-charge.png) |

The clip is the second half of a fight played by the self-playing test, not by a person. `screenshots/boss.mp4` is a whole fight with its music and sound (48 seconds), recorded before the lasers were added. `screenshots/9-aquarium.png` is the workshop afterwards.

**You steer Bubbles in the fight, not the hand.** His bowl hops off the stool and rolls.

- **Move:** **WASD** (or the arrow keys). The mouse doesn't steer.
- **Dash:** **Space** (or Shift, or a click). A short burst the way he is rolling, or last rolled. Nothing can hurt him while he dashes, so you dash through what you can't walk away from. Half a second between dashes.
- **Every attack lands on a beat of the music** and shows where it will land a few beats early, in red. A white ring closes in on Bubbles on every beat, so you can see the rhythm as well as hear it.
- **Hurting it:** the boss is armoured until its mouth hangs open ("DASH IN!"), which happens after it wears itself out or crashes. Dash into the mouth. Three dashes at most each time, then it snaps shut.
- **On the beat:** a dash started on a beat goes a little further and does double damage.
- **Hearts** are the bowl's hearts, so the bowl's upgrades count: extra hearts, the bubble shield blocks a hit, and the water spit chips at the boss.
- **Lose** and Bubbles is furious, but **R** mends the bowl and starts the fight again. The run is kept. **Each loss gives Bubbles one more heart for the next try** (up to 2 more, `help_hearts`), so a player who keeps losing still gets through. A strong player never sees it.
- **Win** and it bursts into 250 coins and a heap of scrap, Bubbles moves into the aquarium (one more heart, and a tiny crown), and play goes on.

| Attack | Warning | What to do |
|---|---|---|
| Slam: a crusher weight drops where Bubbles is | A red circle that fills for 3 beats | Roll out of it |
| Shockwave: it stomps and a ring spreads across the yard | It rears up a beat before | Dash through the ring |
| Junk rain: one piece of junk a beat | Smaller red circles | Keep moving |
| Charge: it crosses the whole yard | A red lane for 6 beats | Get out of the lane; it then crashes with its mouth open |
| Lasers: volleys of beams from the lamps, one every 2 beats, landing on beats 1 and 3 of a bar | Faint red stripes for 2 beats (a white dot where a cross will meet) | Stand between the stripes, or dash through; then it overheats with its mouth open |

It has 18 hits in three phases (the notches on its bar). Each phase is faster: more slams closer together, more rings, more laser volleys with less room between the beams, a shorter opening.

The lasers follow a reel the design was pointed at: the music-synced beams of rhythm bullet-hell games like *Just Shapes & Beats*. A volley is columns, rows, a cross aimed at Bubbles, a diamond lattice, or columns and rows at once (`VOLLEYS` in `boss_fight.gd`). The white core is exactly what hurts.

- **Music:** "Boss Fight" and "Stage 1" by Juhani Junkala, public domain (CC0), in `music/` with the licence. The workshop now has quiet music too; **M** mutes everything.
- **The lights go down** for the fight (the night look), and the warnings glow.
- **Test keys:** **F2** starts the fight at once. **F3** leaves the boss one hit from beaten.
- **Tune it** at the top of `boss_fight.gd`: Bubbles' speed and dash, the boss's hits, how long its mouth stays open, the warning time, the sizes. `MOVES` is the order of its attacks in each phase, `VOLLEYS` the laser patterns, and the Lasers group their warning, width and spacing.
- **A scripted fight:** `ART_SHOT=/tmp/b ART_BOSS=1 ART_SIZE=1280x720 godot --path prototypes/art-pass --fixed-fps 60` fights it with a simple player and saves screenshots (`ART_BOSS=2` adds the bowl's upgrades, `ART_BOSS=3` loses once first to try the retry). That player wins in about 50 seconds with 1 heart left of 3 (3 left of 5 with the bowl's upgrades); in other runs it lost once before winning. It takes every opening perfectly, so a person will take longer; how hard it is for a person is untested.
- The boss and its props were generated with Higgsfield like the rest of the art (no free pack matched the look); the music is from a free pack.

## Sound

The sound effects are recordings now, not generated beeps: metal hits, junk falling apart, glass, splashes, bangs, springs, a bell, 8-bit coin pickups and a monster roar for the boss. All come from free CC0 packs on OpenGameArt (`sfx/LICENCE.txt` lists which file came from where). Rumble, siren, whoosh, swish and zip are still generated, because the packs had nothing better.

- **Several takes per sound.** `hit_1.wav`, `hit_2.wav` ... are one sound; each play picks a different one, at a slightly different pitch.
- **Trimmed to the hit.** Every file starts within 3 ms of its attack, so a slam that lands on the beat sounds on the beat. They are mono and levelled to the same loudness.
- **Balance the mix** with `GAIN` at the top of `sfx.gd`. Turn `use_recordings` off on the `Sfx` node to hear the old generated sounds.
- **Picked by measuring, not by ear.** I chose them by name, length, attack and brightness. Some may be the wrong fit; swap a file for another from the packs and keep the name.

## What changed from Prototype 3

Only things the art needed:

- **The rooms are a little shorter** (775 instead of 828), to make room for the back fence and back wall, which now have a face you can see.
- **The camera rests with the junkyard against the left edge** of the screen instead of centred, so there is no empty strip beside the fence. It slides up to 560 toward the mint room (was 620), and a little sooner as the hand goes in.
- **The coin pile moved** to just inside the mint room (on a tray), so you can see coins land from the junkyard. It used to be off screen.
- **Sleeping bots have their eyes shut** rather than being tinted junk, so they are a bit easier to spot than in Prototype 3.
- **You aim a little above an object's feet**, because the pictures stand up from the floor.
- **Screen shake no longer tilts** the screen: a tilted screen smears the pixels.
- Bubbles' hearts are on his bowl only; the coin count is a counter at the top left.
- The bowl and the machine are a touch bigger, to fit their pictures (so is what you click on).
- **The hand holds a mallet,** as the design's talk of "your hammer" implies. It still hits the spot under its shadow.
- Small extras: a star pops where you hit, barrels go up in a fireball, the machine's chimney smokes while it melts, air bubbles rise in the bowl, Bubbles wags his tail, flaps his mouth when he talks and looks pleased after a repair, the stove flickers and flies circle the dustbin.

## How the art is made

1. **Generate.** Sprite sheets and background pieces were generated with Higgsfield (GPT Image 2.6, about 1 to 2 credits each), using the style mockup as a reference image so they match. The raw results are in `art_src/`.
2. **Convert.** `tools/make_art.py` cuts every sprite out of its sheet, snaps it to one shared 64-colour palette, shrinks it to its size in the game and gives it a clean 1-pixel outline. It also bakes the floor plan (floors, fence, wall, doorway, scenery) into `art/background.png`, and draws the tiniest sprites (coins, scrap, hearts) in code.
3. **Draw.** `art.gd` loads the results from `art/` and draws them.

To rebuild `art/` after changing a sheet or a size:

```sh
cd prototypes/art-pass
pip install -r tools/requirements.txt
python tools/make_art.py
```

- **Sizes:** the `SPRITES` table at the top of `tools/make_art.py`. One pixel of art is 2.5 world units.
- **Floor plan and scenery:** the top of `tools/make_background.py`. Its room sizes must match `layout.gd`.
- **Check a sprite:** `python tools/preview.py out.png 6 junk_can bowl` enlarges sprites; `python tools/grid.py out.png 8 machine` adds a grid, for reading off where the hopper or the gauge is.
- **Check the game without playing:** `ART_SHOT=/tmp/shot ART_SIZE=1280x720 godot --path prototypes/art-pass --fixed-fps 60` plays a scripted scene and saves 13 screenshots (`shot.gd`). Add `ART_UP=1` to open every upgrade panel and buy everything, `ART_BOSS=1` to fight the boss, `ART_CHECK=1` for the test keys, or `ART_PLAY=8` for the pacing run. All of them run silently, in a small window that stays on top in the corner of the screen. A window hidden behind a full-screen app is not drawn at all on macOS, so then the screenshots are skipped (the run says so) and recordings come out short.
- **Record a clip with sound:** `ART_SHOT=x ART_DEMO=1 ART_SOUND=1 ART_SIZE=1280x720 godot --path prototypes/art-pass --fixed-fps 60 --write-movie /tmp/demo.avi` (or `ART_BOSS=1` for the fight). Godot's movie mode saves picture and sound in step; `ART_SOUND` stops the scripted run muting itself. Shrink the AVI with ffmpeg. `ART_FRAMES=/tmp/frames/f` instead saves every frame as a PNG, which is how the GIFs are made.

The prompts are worth keeping in the same shape: name the style, ask for a grid of separate objects on a transparent background, the same 3/4 top-down view, no shadows and no text, then list what goes in each row.

## Where things are

- `art.gd`: loading and drawing sprites, pixel text, button styles.
- `main.tscn`: the world is a low-res view (`View/World`) scaled up; the interface (`UI`) is drawn over it at full resolution, so text stays sharp.
- `game.gd`: picks the pixel size for the window, so about 360 art pixels of height are in view.
- `flash.gdshader`: the white hit flash, and the machine's orange glow.
- `hud.gd`: the coin counter and the F1 help.
- `night.gd`: the night look.
- `upgrades.gd`, `upgrade_sign.gd`: the upgrades, their prices and the signs.
- `boss_fight.gd`, `boss.gd`: the boss fight (rules, attacks, timing) and the boss's picture.
- `music/`: the two music tracks and their licence.
- `sfx.gd`, `sfx/`: the sound effects and their licence.
- `fonts/`: Silkscreen, a free pixel font (licence in `fonts/OFL.txt`). Use it at 8 or 16 in the world, 16 or 32 in the interface.
- Everything else is Prototype 3's script with its drawing swapped for sprites.

## Known gaps

- **Nobody has played the upgrades or the boss by hand.** They were checked with scripted runs and a self-playing test. How they feel, how hard the boss is and whether dashing on the beat can be felt are for a playtest. If the beat feels late or early on your machine, that is sound delay; the fight reads the music's own clock, but it has not been tuned by ear.
- **Not tried on a phone.** A phone-shaped landscape window (2340x1080) looks right and shows more of the mint room, but touch and a real small screen are untested. A tall, narrow window is not handled. In the boss fight a finger would steer and tap to dash, also untested.
- **Very wide or odd-sized windows** show a little dark space past the walls.
- **Scenery is painted on the floor.** Scrap can slide under the props along the back wall.
- **The broom, the net and the chute are still drawn in code**, as is all the dust, sparks and rings. The upgrade signs are one picture; nothing on the machine changes when it is upgraded, apart from the mallet, broom and net getting bigger.
- **The sound effects were chosen without listening** (see Sound). The mix has not been balanced by ear either.
- **The hand hides behind the interface.** Over a button a glove is drawn instead, so you can see where you point.
- `art_src/` is about 60 MB of source images, `screenshots/` about 31 MB, `music/` 5 MB and `sfx/` 2 MB.
