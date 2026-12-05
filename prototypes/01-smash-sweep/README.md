# Prototype 1: Smash and Sweep

Throwaway greybox prototype. It answers two questions from the [development plan](../../docs/development-plan.md):

- **Q1:** Is smashing satisfying on its own?
- **Q2:** Is sweeping fun or a chore?

Reference for the smash feel: the impact, juice and burst of *Bills Must Be Paid*. Not its look: we smash junk, not pigs.

## Run it

Open this folder in Godot 4.7 (Import → select `project.godot`), then press F5. Or from the terminal:

```sh
godot --path prototypes/01-smash-sweep
```

## Controls

- **Click:** smash the junk under the hand's shadow.
- **Hold and swipe fast:** smash everything the hand passes over.
- **Hold and drag:** sweep scrap. Push it through the doorway on the right into the mint room.

**V** switches on a test robot vacuum, for Q2: does sweeping by hand make you want it? Play a few minutes sweeping by hand first, then press V. It drives to the nearest scrap, sucks it up, and empties its bag at the doorway. It is slower than a good sweep by hand on purpose.

Toggles, to compare with and without each piece of juice: **H** hit-stop, **S** squash and stretch, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- **Main** node (Inspector): hit-stop, screen shake, burst sizes, junk arrivals, sweeping, explosions.
- **Hand** node: follow lag, hit radius, swipe speed.
- `junk.tscn` (open it, then the Inspector): how junk feels when hit, movement, burst.
- `main.gd`, `KINDS`: the junk sizes and how often each appears.
- `sfx.gd`: the generated placeholder sounds.
