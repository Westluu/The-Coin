# Low-poly 3D prototype

The game in the chosen look: bright, chunky, flat-shaded low-poly 3D seen from a tilted camera (concept B in [docs/art-concepts](../../docs/art-concepts/)). It replaces the pixel art of the [art pass](../art-pass/), whose gameplay it is rebuilding step by step.

![Workshop](screenshots/1-workshop.png)

## Run it

Open the folder in Godot 4.7 (Forward+) and press F5, or run `godot` in this folder.

- **Move the mouse** to move the glove. The white ring is where the mallet lands.
- **Click** to swing the mallet. Everything in the ring is hit.
- **Sweep the glove over coins** to pick them up.
- **M** mutes the sound. When the bowl breaks, click to start again.

## What's in it so far (step 1)

- **The yard:** stone paving, fences, the mint machine with stacked coins, the mint room's wall with a conveyor running through the doorway, scrap heaps (an old car, tyres, plates, cogs), crates, barrels and cones.
- **Bubbles' bowl:** glass, water cut at a water line, gravel and weed, on a striped stand. Bubbles is built in code from simple shapes: a chunky orange goldfish with big eyes and a wagging tail, who swims faster when scared.
- **The glove:** a floating cartoon glove with a red and yellow mallet. A swing has a wind-up, a fast drop, a dust ring, dust puffs and a screen shake.
- **Bots:** three kinds (rusted, plain, tough) with one glowing eye, antenna, claws and wheels. They roll to the bowl and tap the glass: each tap costs half a heart and leaves a crack. A hit makes a bot flash white and knocks it back; its last hit bursts it into scrap that tumbles with real physics, and drops coins.
- **HUD:** hearts and a coin count.
- **Sound and music:** the art pass's sounds (`sfx.gd` and `sfx/`) and workshop music, reused unchanged.

Not ported yet: sweeping junk, the mint machine, upgrades, night, the aquarium goal and the boss fight.

## How it's made

- Most scenery is from free [Kenney](https://kenney.nl) model packs (CC0), in `models/<pack>/`: Factory Kit, Survival Kit, Platformer Kit, Car Kit and City Kit (Industrial). Each pack's licence is next to its models.
- Bubbles, the glove, the mallet and the bots are built in code from boxes, spheres and capsules. `flat.gdshader` gives them the same faceted look as the Kenney models.
- `ground.gdshader` draws the paving and the grass around it.

| File | What it does |
|---|---|
| `main.gd` | Camera, light, spawning bots, the mallet's hits, coins, game over, scripted runs |
| `yard.gd` | All the scenery |
| `bowl.gd` | The bowl and Bubbles, hearts and cracks |
| `hand.gd` | The glove and the mallet swing |
| `bot.gd` | The bots |
| `coin.gd`, `debris.gd` | Dropped coins, flying scrap |
| `hud.gd` | Hearts, coin count, messages |
| `kit.gd` | Helpers for placing Kenney models and making shapes |

## Scripted runs

For checks without a mouse. An auto-player smashes bots for the given number of seconds, then prints a summary and quits:

```sh
LP_PLAY=25 godot                                   # check it runs
LP_PLAY=25 LP_SHOT=/some/folder godot              # also save 4 screenshots
LP_PLAY=5 LP_SHOT=/some/folder LP_CAM="2,2.6,3.6,0,1.1,0.4" godot   # close-up camera
```

The window stays on top while it runs, because macOS stops drawing covered windows.
