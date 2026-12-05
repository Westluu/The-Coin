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

## How it plays

Everything from Prototype 2 (smash, sweep, net, the mint machine), plus:

- **Bubbles' tank** sits in the middle of the junkyard. Bubbles swims around and comments on everything.
- **Waves:** about every 35 seconds a siren sounds (the screen pulses red) and you get 10 seconds to get ready. Then junkbots drop in. Each wave is a bit bigger.
- **Rock-thrower** (orange): walks into range of the tank, raises its arm with a red **!**, and a red dotted arc shows where the rock will land. Smash the rock out of the air (aim the hand's shadow at the rock's shadow), or smash the bot first. Each hit cracks the bowl.
- **Coin thief** (purple, flashing light): goes through the doorway to the coin pile, sucks up coins (the sack shows how many) and runs for the left fence. Smash it to spill the coins back. If it escapes, they're gone.
- **Metal-eater** (green, big teeth): sits at the mint machine and eats the scrap in the hopper, then the molten batch.
- **When the bowl breaks,** Bubbles flops on the floor. You have 5 seconds: grab him and drag him to the **WATER** bucket. The repair costs 10 coins and he's grumpy for 30 seconds. Miss it and he flops back by himself, but the repair costs 20 and he's grumpy for a minute. Nobody dies.
- **Between waves** you can drag the tank somewhere else, and small cracks mend.
- Explosive junk near the tank cracks it too.

## Keys

- **W** call the next wave now. **T** let you move the tank any time (default: between waves only).
- **D** chute instead of net, **V** robot vacuum, **H** hit-stop, **S** squash, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- **Triage** node, created by main (or the top of `triage.gd`): wave timing, siren length, bot count (difficulty), repair costs, grumpy times.
- `bot.gd` (top): walk speed, wind-up time (the warning), throw cooldown, steal and eat speed.
- `tank.gd` (top): tank health, rescue time, how fast cracks mend.
- `layout.gd`: where the tank, bucket, machine and coin pile are.
