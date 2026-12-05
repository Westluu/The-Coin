# Prototype 2: Mint Machine

Throwaway greybox prototype. It answers three questions from the [development plan](../../docs/development-plan.md):

- **Q3:** Is stamp timing worth keeping as the signature skill? **Answered: no.** In the first playtest (Dec 5, 2026) the swinging-press timing wasn't fun, so stamping is now automatic.
- **Q4:** Does the melt timer feel like juggling or waiting? Passes if testers do other jobs while it melts, without being told.
- **Q5:** Is the mint room plus the net step worth it? Passes if testers prefer it over sweeping straight into the hopper.

Starts as a copy of [Prototype 1](../01-smash-sweep/), so smashing and sweeping are the "other job" to do while the machine melts.

Decisions so far:
- **Stamping is automatic.** The first version had a swinging press you timed by hand for Bad, Passable or Perfect coins (commit 8e761df); it was cut after playtesting.
- **One stamp per batch:** each batch is stamped as one sheet of coins.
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
- When the melt is done, the press stamps by itself and the coins fly onto the pile.

Toggles:
- **D** chute: scrap goes straight from the doorway into the hopper, no net. For Q5, which do you prefer?
- **V** robot vacuum, **H** hit-stop, **S** squash, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- `machine.gd` (top of the file): batch size, scrap per coin, melt time.
- **Main** node (Inspector): coin worth, hopper drop distance, plus everything from Prototype 1.
- **Hand** node: net size and capacity.
- `layout.gd`: room sizes, where the machine and coin pile are.
