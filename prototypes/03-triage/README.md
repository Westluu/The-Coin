# Prototype 3: Triage

Throwaway greybox prototype. It answers three questions from the [development plan](../../docs/development-plan.md):

- **Q6:** Is protecting things fun or stressful? Passes if testers make deliberate choices about what to save, and laugh when it goes wrong.
- **Q7:** Can players read bot warnings in time? Passes if testers counter most attacks after seeing them once or twice.
- **Q8:** Does the tank breaking feel like real stakes without being mean? Passes if testers react, rescue Bubbles and laugh.

Starts as a copy of [Prototype 2](../02-mint-machine/), so the three things to protect are all there: Bubbles' tank, the coin pile and the mint machine.

Decisions so far:
- **The tank starts in the middle** of the screen.
- **It can be moved only between waves** (a key will switch to "any time", to compare).
- **If Bubbles isn't rescued in 5 seconds,** he flops back into the broken bowl by himself, but stays grumpy twice as long and the repair costs more. Nobody dies.
- **Bots arrive in waves** with a siren and about 10 seconds to get ready.

## Run it

```sh
godot --path prototypes/03-triage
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
