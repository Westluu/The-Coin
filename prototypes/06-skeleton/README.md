# Milestone 0 skeleton (reference only)

The first start on the real game, Dec 12, 2026. On Dec 13 the game was redesigned in [docs/architecture.md](../../docs/architecture.md) and rebuilt fresh in `game/`, following [docs/plan-m1-m2.md](../../docs/plan-m1-m2.md). This copy is kept to look at, not to build on. Its paths below say `game`; run it with `godot --path prototypes/06-skeleton`.

The real game's project, started fresh on Dec 12, 2026 after the prototypes in `../prototypes/`. Why it's laid out this way, what carried over and the milestones are in [docs/rewrite-plan.md](../docs/rewrite-plan.md).

**Status: milestone 0 (skeleton).** The workshop in the low-poly look: the yard with the mint machine and its conveyor, Bubbles in his bowl, and the glove with its mallet. The glove follows the mouse and a click swings the mallet. Nothing to smash yet.

## Run it

Open `project.godot` in Godot 4.7 and press F5, or `godot --path game`.

- **Mouse:** aim. **Left click:** swing the mallet.
- **F1:** debug menu (frame rate, switch each piece of juice off to compare). **M:** mute.

## Where things are

| Folder | What's in it |
|---|---|
| `autoload/` | Global services: `Events` (signal bus), `Economy` (all money), `Controls` (mouse and touch as one set of actions), `Sfx`, `Music`, `Debug` |
| `data/` | Numbers as Resources (`.tres`), edited in the inspector. Their classes are in `data/types/` |
| `world/` | The workshop scene's scripts, and `yard.tscn`: all the scenery. Move props in the editor |
| `actors/` | Things with behaviour: the bowl, Bubbles, the glove |
| `systems/` | Rules that coordinate actors (orders, smashing, the mint machine): from milestone 1 |
| `ui/` | The HUD |
| `art/` | Kenney models actually used (`models/<pack>/`, with licences), shaders, the environment, and helpers `Models` and `Shapes` |
| `audio/` | Sound effects and music, with licences |
| `tests/` | Self-play scenarios and headless unit tests |
| `tools/` | One-off scripts (`build_yard.gd` made `world/yard.tscn`; running it again overwrites edits) |

How the code is organised:

- **Signals up, calls down.** Things far apart talk through `Events`, so the HUD, sound and camera listen without being wired to every actor.
- **Money only changes in `Economy`.**
- **Input goes through `Controls`.** Actors ask it for the aim point and use its actions (`smash`, `sweep`, `move_*`, `dash`), never the mouse directly.
- **Bubbles, the glove and the bots are built in code** from simple shapes (`Shapes`), flat-shaded like the Kenney models. Scenery is Kenney models placed in `yard.tscn`.
- Static types everywhere.

## Tests

```sh
# Headless logic tests
godot --headless --path game -s tests/unit/run_tests.gd

# Self-play: a scripted scenario plays, then prints SELFPLAY PASS or FAIL and exits 0 or 1
godot --path game -- --selfplay=look
godot --path game -- --selfplay=look --shots=/some/folder            # also save screenshots
godot --path game -- --selfplay=look --cam=-3.5,4.5,3,-6.4,0.3,-1.2  # close-up camera
```

Scenarios are in `tests/selfplay/scenarios/`; each sets its length, its screenshot times and what counts as a pass. The window stays on top while it runs, because macOS stops drawing covered windows; if it's hidden anyway, screenshots are skipped and the run says so.

## Credits

- 3D models: [Kenney](https://kenney.nl) (CC0): Factory Kit, Survival Kit, Platformer Kit, Car Kit.
- Sound effects: CC0 packs from OpenGameArt, listed in `audio/sfx/LICENCE.txt`.
- Music: Juhani Junkala (CC0), see `audio/music/LICENCE.txt`.
