# Prototype 2: Mint Machine

Throwaway greybox prototype. It answers three questions from the [development plan](../../docs/development-plan.md):

- **Q3:** Is stamp timing worth keeping as the signature skill? Passes if testers keep stamping by hand even with an auto-stamper.
- **Q4:** Does the melt timer feel like juggling or waiting? Passes if testers do other jobs while it melts, without being told.
- **Q5:** Is the mint room plus the net step worth it? Passes if testers prefer it over sweeping straight into the hopper.

Starts as a copy of [Prototype 1](../01-smash-sweep/), so smashing and sweeping are the "other job" to do while the machine melts.

Decisions so far:
- **Stamp timing:** the press swings up and down; tap so it comes down at the bottom of its swing.
- **One stamp per batch:** each batch is stamped as one sheet of coins, so stamping stays a highlight, not a grind.
- **One metal (tin)** for now: we're testing fun, not the economy.

## Run it

```sh
godot --path prototypes/02-mint-machine
```

## Controls

**Junkyard** (left): click to smash, swipe fast to smash a path, hold and drag to sweep scrap through the doorway.

**Mint room** (right): the hand becomes a net.
- **Hold** to scoop scrap off the floor (up to 25). **Let go over the hopper** to drop it in. Let go anywhere else and it spills.
- A full hopper (20) starts melting by itself. Tap the machine to melt a smaller batch early.
- When it dings, the press swings up and down. **Tap the machine** when the press is at the bottom. Perfect coins are worth 3, Passable 1, Bad 0.25.

Toggles:
- **A** auto-stamper (always Passable): for Q3, do you still stamp by hand?
- **D** chute: scrap goes straight from the doorway into the hopper, no net. For Q5, which do you prefer?
- **G** stamp hint: the die glows green near the bottom of the swing, white in the Perfect zone.
- **V** robot vacuum, **H** hit-stop, **S** squash, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- `machine.gd` (top of the file): batch size, melt time, swing speed, Perfect and Passable windows.
- **Main** node (Inspector): coin values per grade, hopper drop distance, plus everything from Prototype 1.
- **Hand** node: net size and capacity.
- `layout.gd`: room sizes, where the machine and coin pile are.
