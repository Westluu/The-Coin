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

## Controls (so far, from Prototype 1)

- **Click:** smash the junk under the hand's shadow.
- **Hold and swipe fast:** smash everything the hand passes over.
- **Hold and drag:** sweep scrap through the doorway on the right.

Toggles: **H** hit-stop, **S** squash and stretch, **F** flash and cracks, **C** screen shake, **M** sound, **V** test robot vacuum.
