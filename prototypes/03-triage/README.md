# Prototype 3: Triage

Throwaway greybox prototype. It answers three questions from the [development plan](../../docs/development-plan.md):

- **Q6:** Is protecting Bubbles fun or stressful? Passes if testers make deliberate choices (which bot to stop first, when to repair, when to order) and laugh when it goes wrong.
- **Q7:** Can players read bot warnings in time? Passes if testers counter most attacks after seeing them once or twice.
- **Q8:** Does the tank breaking feel like real stakes without being mean? Passes if testers react, want to try again right away, and laugh.

Starts as a copy of [Prototype 2](../02-mint-machine/), so smashing, sweeping, netting and the mint machine are all there. Coins pay for repairs.

Decisions so far:
- **The tank starts in the middle** of the screen.
- **It can be moved only while no bot is awake** (T switches to "any time", to compare).
- **Every bot goes for Bubbles' bowl,** each in its own way. The coin pile and the machine are not targets (changed after the first look: protecting three things was dropped).
- **The bowl has 3 hearts.** Most attacks cost a heart; a rusted bot's tap costs half. At 0 it shatters and the game is over. There's no rescue (the water bucket was dropped: it didn't make sense).
- **Cracks don't mend on their own.** You pay to fix one. Coins stand in for cash until there's a casino.
- **Bots come in the junk you order,** not in timed waves. They arrive asleep, so you choose when the danger comes.

## Run it

```sh
godot --path prototypes/03-triage
```

## How it plays

Everything from Prototype 2 (smash, sweep, net, the mint machine), plus:

- **Two screens:** the junkyard and the mint room are each a full screen. **Tab** or the arrow button at the bottom edge slides the camera across. The room you're not in is covered, and your hand stays in the room you're looking at. Scrap you sweep through the doorway waits for you on the mint side.
- **Away from Bubbles:** in the mint room, a red alert on the left edge says when bots are after him (or one is about to wake), with his hearts once the bowl is cracked.
- **You order from the junkyard:** the order buttons only show there.
- **K knocks down the wall:** a test of the mid-game upgrade that merges the rooms. The camera pulls back to show the whole workshop on one screen. Press K again to go back. (The fence is still drawn; only the view changes.)

- **Bubbles' tank** sits in the middle of the junkyard. Bubbles swims around and comments on everything.
- **Nothing arrives unless you order it** (the endless junk from Prototypes 1 and 2 is off: `auto_trickle` in main). You start with a small pile of plain junk.
- **Rusted heap** (free, recharges every 20 seconds, key **1**): 4 junk with 1 or 2 **rusted bots**: brown with rust spots, slow, break in one hit, and tap the bowl for half a heart. Nothing is truly harmless.
- **Paid orders** (buttons at the top, or keys **2** and **3**): **Used junk** (10 coins) drops 5 junk with 1 or 2 bots hidden in it (throwers and biters). **Premium crate** (30 coins) drops 7 junk with 3 or 4 bots, one of each kind. You start with 20 coins.
- **Sleeping bots** look like junk with a slight tint and twitch now and then. 4 to 9 seconds after landing they shake hard under a red **!** for about a second, then wake and go for Bubbles. Smash one while it's asleep for double scrap ("CAUGHT NAPPING!").
- **Rock-thrower** (orange): walks into range of the tank, raises its arm with a red **!**, and a red dotted arc shows where the rock will land. Smash the rock out of the air (aim the hand's shadow at the rock's shadow), or smash the bot first. Each hit cracks the bowl.
- **Glass-biter** (red, helmet): runs up beside the bowl, leans back with a red **!** for about a second, then headbutts the glass. Smash it before the bonk.
- **Sponge-bot** (yellow, premium crates only): latches onto the bowl with a straw and drinks. The water drops and a meter fills; when it's full, that's a hit, and it starts again. Smash it to squeeze the water back.
- **The bowl has 3 hearts** (the dots above it; a half heart is half a dot). Each hit cracks it and Bubbles panics more. At 0 it shatters: Bubbles flops on the floor yelling, everything stops, GAME OVER, and **R** starts again. Nobody dies.
- **FIX CRACK:** once the bowl is cracked, a sign appears under the stand. Click it to pay 25 coins to fix a whole heart, any time, even mid-fight.
- **While no bot is awake** you can drag the tank somewhere else.
- Explosive junk near the tank cracks it too.

## Keys

- **Tab** switch between the junkyard and the mint room. **K** knock down the wall (one screen for both rooms; again to undo). **1** rusted heap, **2** used junk, **3** premium crate. **R** restart after losing. **T** let you move the tank any time (default: only while no bot is awake).
- **D** chute instead of net, **V** robot vacuum, **H** hit-stop, **S** squash, **F** flash and cracks, **C** screen shake, **M** sound.

## Where to tune

- **Triage** node, created by main (or the top of `triage.gd`): starting coins, order prices, the rusted heap's recharge, how long sleeping bots take to wake, repair cost. What's in each order is the `ORDERS` table.
- `bot.gd` (top): walk speed, thrower and biter wind-up times (the warning), cooldowns, sponge drink time, the twitch warning before waking.
- `tank.gd` (top): the bowl's health, in half-hearts.
- `layout.gd`: room sizes, and where the tank, machine and coin pile are.
- `views.gd` (top): how fast the camera slides, and the zoom.
