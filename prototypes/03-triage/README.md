# Prototype 3: Triage

Throwaway greybox prototype. It answers three questions from the [development plan](../../docs/development-plan.md):

- **Q6:** Is protecting Bubbles fun or stressful? Passes if testers make deliberate choices about which bot to stop first, and laugh when it goes wrong.
- **Q7:** Can players read bot warnings in time? Passes if testers counter most attacks after seeing them once or twice.
- **Q8:** Does the tank breaking feel like real stakes without being mean? Passes if testers react, want to try again right away, and laugh.

Starts as a copy of [Prototype 2](../02-mint-machine/), so smashing, sweeping, netting and the mint machine are all there. Coins pay for repairs.

Decisions so far:
- **The tank starts in the middle** of the screen.
- **It can be moved only between waves** (a key will switch to "any time", to compare).
- **Every bot goes for Bubbles' bowl,** each in its own way. The coin pile and the machine are not targets (changed after the first look: protecting three things was dropped).
- **The bowl takes 3 hits.** The third shatters it and you lose. There's no rescue (the water bucket was dropped: it didn't make sense).
- **Cracks don't mend on their own.** You pay to fix one. Coins stand in for cash until there's a casino.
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
- **Glass-biter** (red, helmet): runs up beside the bowl, leans back with a red **!** for about a second, then headbutts the glass. Smash it before the bonk.
- **Sponge-bot** (yellow, from wave 2): latches onto the bowl with a straw and drinks. The water drops and a meter fills; when it's full, that's a hit, and it starts again. Smash it to squeeze the water back.
- **The bowl takes 3 hits** (the dots above it). Each hit cracks it and Bubbles panics more. The third shatters it: Bubbles flops on the floor yelling, everything stops, and **R** starts again from wave 1. Nobody dies.
- **FIX CRACK:** once the bowl is cracked, a sign appears under the stand. Click it to pay 25 coins for one crack, any time, even mid-wave.
- **Between waves** you can drag the tank somewhere else.
- Explosive junk near the tank cracks it too.

## Keys

- **W** call the next wave now. **R** restart after losing. **T** let you move the tank any time (default: between waves only).
- **D** chute instead of net, **V** robot vacuum, **H** hit-stop, **S** squash, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- **Triage** node, created by main (or the top of `triage.gd`): wave timing, siren length, bot count (difficulty), repair cost.
- `bot.gd` (top): walk speed, thrower and biter wind-up times (the warning), cooldowns, sponge drink time.
- `tank.gd` (top): hits the bowl can take.
- `layout.gd`: where the tank, machine and coin pile are.
