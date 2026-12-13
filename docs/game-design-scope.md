# Counterfeit Coin Workshop: Game Design Scope

Dec 4, 2026 · @West

## Pitch and pillars

A chaotic, cute-crook incremental: order junk, smash it, sweep up the scrap, mint and stamp fake coins and gamble them into real cash at the casino, all to buy your goldfish Bubbles a bigger tank. Working title: Counterfeit Coin Workshop.

1. **Chaos first.** Lots going on at once, but only one or two simple decisions at a time. Strategy lives in the upgrades between bursts.
2. **Hands-on, then automated.** You do every job by hand at first, then tamed junkbots take over and your job moves up.
3. **Shaped like Can 'Em All.** Raw stuff in, processed, a product out, sold, reinvested.
4. **Two currencies:** fake coins and real cash, bridged only by the casino.
5. **Numbers go crazy**, and every unlock adds something you can see.
6. **Cute crook, not real crime.** Cartoonish, no gore, nobody ever dies (including Bubbles).
7. **PC first, phone too.** Every action works with one mouse or one finger.

## Core loop and currencies

The loop: order junk → smash it → sweep the scrap onto the conveyor → the mint machine melts it and stamps coins → walk into the casino room → gamble → cash → upgrade.

| Currency | Where it comes from | What it buys | Notes |
|---|---|---|---|
| Fake coins | The stamp press | Nothing, except play at the casino | Pile up in the workshop |
| Cash | Casino winnings | Everything: junk orders, upgrades, repairs, Bubbles' tanks | Safe once banked |

The casino is the only bridge, so it is how you progress. Coin value comes from the metal tier; mint machine upgrades make more coins, faster.

- **Until the casino is built** (decided Dec 13, 2026), a plain fence counter in the workshop turns coins into cash at a fixed rate. The game has both currencies from the first build, so prices and saves never change shape when the casino replaces the counter.
- **No offline progress** (decided Dec 13, 2026). Saving keeps the workshop as it was, and nothing runs while the game is closed.

## Goal and story

Bubbles, a smug talking goldfish, saved your life on your first job by knocking his bowl over and shorting out the lights. You owe him, and he wants a bigger tank. Each tank is one prestige run, ending in the ocean.

| Run | Tank | Where you set up | New twist |
|---|---|---|---|
| 1 | Fishbowl | Mom's basement | The basics |
| 2 | Aquarium | Harbor-town pet shop back room | Harbor junk, Crane-bot |
| 3 | Swimming pool | Casino hotel | Full casino floor, Slot-bot |
| 4 | City park lake | Under the bandstand | Smarter bots, Steamroller-bot |
| 5 | The ocean | The coast | The ending, The Big Scrap |

- **Why you out-print the Mint:** the ocean costs more money than exists, so you have to print it.
- **The ending:** a giant goldfish in the ocean wearing a tiny crown says "...fine. It'll do."
- After the ending, prestige keeps going and gets sillier: a moon crater, an ocean on Europa, a galaxy-sized fishbowl.
- Prestige perks are tank decorations (castle, treasure chest, diver, clam), each a permanent bonus you can see in the tank.
- **How you get decorations** (decided Dec 13, 2026): each beaten boss leaves a trophy part that becomes a decoration, and you can buy more with cash at the tank's signpost before moving on. Nothing else from the boss's loot carries into the next run.
- **Losing to a boss** (decided Dec 13, 2026) returns you to the workshop with the boss waiting. A Rematch button replaces the goal on the tank's signpost, so you can earn and upgrade before trying again.
- Bubbles grows with every tank and comments on everything.

## Camera and controls

One view for the whole game: an angled top-down look at the workshop, with your cursor or finger as a giant hand that acts anywhere instantly.

**The look (decided Dec 12, 2026):** bright, chunky low-poly 3D, seen from a tilted perspective camera. Scenery comes from free CC0 model packs (Kenney); Bubbles, the glove and the bots are built from simple shapes so they have character. Everything is flat-shaded with soft shadows and warm light. The hand is a floating cartoon glove with a mallet, with no arm, so it never hides the yard. See the [concepts](art-concepts/) and the [low-poly 3D prototype](../prototypes/lowpoly-3d/).

- No walking character to steer, and no crook on screen: the giant hand is you. (A visible crook who mimed the hand was tried in the art pass and removed, Dec 8, 2026.)
- Zoom, not a different view, for the big hits: zoom in on the junkyard or the mint machine's press from the same angle, pull out to see everything.
- Fights happen on the same map, in the workshop or the junkyard out back. No separate arena.
- Edge alerts while zoomed in ("vacuum-bot heading for the pile"), one tap to jump there.
- Same controls everywhere: swipe or swing to smash, tap to grab, drag to fling, drag to sweep.

## Stations and flow

One yard and one machine: smash junk in the junkyard and sweep the scrap onto the conveyor, which carries it into the mint machine; the machine melts it and stamps the coins by itself. The furnace and stamp press are one machine. (Until Dec 12, 2026 this was two rooms with a net step; see the open questions.)

**One workshop, one camera.** The yard, Bubbles and the mint machine share one view, with no separate screens. The machine stands at the edge of the yard with its conveyor reaching in, so feeding it still pulls your hand away from Bubbles, which is what makes you want automation. Automation is visible from the same view: the robot vacuum delivers to the conveyor.

1. Order junk at the signpost by the yard gate, from the free rusted heap up to premium crates. The order list opens beside the signpost, like the upgrade signposts (decided Dec 13, 2026).
2. Smash junk and junkbots in the junkyard.
3. Sweep the scrap onto the conveyor with big, generous swipes (hold the right mouse button for the broom; the left button only smashes).
4. The conveyor carries it into the mint machine's hopper.
5. The machine melts it in a few seconds while you go smash the next batch.
6. Ding: the press stamps the batch into coins by itself, and they fly onto the coin pile.
7. Walk into the casino room and gamble the coin pile into cash. Coins don't need carrying: the pile can be bet as soon as you are there (decided Dec 13, 2026).
8. Spend the cash on upgrades and automation.

| Job | By hand | Automated by |
|---|---|---|
| Ordering junk | Pick an order each time | Auto-ordering on a schedule |
| Sweeping | Drag to sweep | Robot vacuum |
| Loading the machine | Sweep scrap onto the conveyor | Robot vacuum, then a scrap chute |
| Gambling | Play the casino games | A crew of grannies feeding the slots |

- Processing time stays short: 5 to 10 seconds per batch early on, faster with upgrades, and there is always something else to do meanwhile. Never idle waiting.
- The machine visibly works: glowing, shaking, a progress gauge and a ding when done.
- Sweeping is fine at first and grows into a chore on purpose: big swipes clear small early piles, but as junk arrives faster the piles outgrow your hand. The point is to make you want the robot vacuum, the first automation, which arrives about 5 minutes in, right when sweeping starts to drag.
- Backlogs pile up where you can see them, and your hands can always step in.
- Stamping is automatic. The mint machine grows through upgrades instead: faster melting, bigger batches, more coins per batch and a bigger hopper.
- Your hands still beat automation where it counts: smashing bots fast for 5 to 10 times the scrap, shiny junk, fighting bots and the casino games.
- Metal still matters: what goes into the machine decides the coin.

## Junk and metals

The junk decides the metal, and the metal decides the coin. Each new metal is a new coin that looks and sounds different.

| Metal | Comes from junk like | Coin |
|---|---|---|
| Tin | Tin cans, bottle caps, bent forks | Tin tokens |
| Copper | Old pipes, wire, kettles | Coppers |
| Nickel | Toasters, bike frames, shopping carts | Nickels |
| Silver | Trophies, candlesticks, Grandma's cutlery | Silver dollars |
| Gold | Jewellery boxes, gold teeth, award statues | Gold coins |
| Platinum | Fancy watches, old engine parts | Platinum coins |
| Space metal | Fallen satellites, meteorites | Ridiculous coins |

Ordering junk (cash):

| Order | Price | Contents |
|---|---|---|
| Rusted heap | Free, slow trickle | Mostly tin, and rusted bots: slow, weak, half-heart taps. A safety net so nobody gets stuck. |
| Used junk | Cheap | Copper, wandering bots |
| Working junk | Mid | Silver, bots that rush the tank |
| Premium crate | Pricey | Gold and platinum, bots that fight back |
| Mystery dumpster | Gamble | Anything, including a boss |

Quirky junk: shiny variants worth far more, exploding junk that chain-smashes its neighbours, magnetic junk that pulls nearby scrap into a clump (changed Dec 13, 2026: coins never lie loose on the floor). Each tank's city adds local junk (anchors and ship bells at the harbor, broken slot machines at the casino hotel, statues in the park, shipwrecks on the coast).

## Junkbots

Junk that wakes up. Bots arrive asleep inside the junk you order, so you choose when the danger comes: the pricier the order, the more and tougher the bots. Smash one before it wakes for 5 to 10 times the scrap; leave it and it wakes up and goes for Bubbles' tank. Every bot goes for the tank, each in its own way. Bots never hurt the player directly, but if they break the tank, the game is over (see [Defending Bubbles' tank](#defending-bubbles-tank)).

Every fight-back move has a warning (at least half a second), a counter, and a cost if missed: a hammer stun of 2 seconds at most, or a hit on the tank.

| Tier | How it fights back |
|---|---|
| Rusted | Barely: slow, breaks in one hit, taps the tank for half a heart |
| Used | Hops away when your hammer hovers |
| Working | Rushes the tank, blocks with an arm |
| Premium | Shields, armor, zaps, hazards |
| Boss | Phases, weak spots, goes for Bubbles' tank |

| Bot | What it does | Counter |
|---|---|---|
| Spring-bot | Bounces away | Hit it as it lands |
| Trash-can-bot | Raises its lid as a shield | Hit when the lid is down |
| Zapper-bot | Glows blue; hitting it stuns your hammer | Wait for red, then smash |
| Safe-bot | Armor plates | Crack the plates, then the core |
| Welder-bot | Leaves spark trails that stun your hammer | Stay out of the sparks |
| Bomb-bot | Lobs junk grenades | Smash them back |
| Repair-bot | Fixes nearby bots | Take it out first |
| Rock-thrower | Lobs junk at Bubbles' tank | Knock the rocks away |
| Sponge-bot | Drinks the tank's water; a full drink is a hit | Smash it to squeeze the water back |
| Glass-biter | Winds up and headbutts the tank | Smash it before the bonk |

No bot goes after the coin pile, the mint machine or the casino: Bubbles' tank is the one thing to protect.

- **Fling into the mint machine:** grab a bot and throw it in. It melts straight to metal at a lower yield than smashing.
- **Taming:** beaten bots are repaired into helpers. Rusted bots are always available for basic helpers; rarer bots make better ones. Feed helpers better scrap to upgrade them.
- **Hammer counters:** Thunder breaks shields, Sledgehammer cracks armor, Magnet pulls back runners, Net catches spring-bots.
- Early helpers can't handle fighting bots, so your hands stay needed after automation.
- **Scrap-eater (optional):** grows by eating junk; smash it early for a little or wait for a jackpot before it bursts.
- **Pacing:** first rusted bot about 8 minutes in, tank attackers in used junk orders, fighters from phase 3, bosses from phase 4.

## Defending Bubbles' tank

Bubbles' current tank sits on a stand on the map, and every bot goes after it. It is the one thing to protect. The choices are which bot to stop first, when to pay for repairs, and when it's safe to order more junk.

- **Placement:** drag the tank to a new spot between fights. Near the action, his abilities and pep talk reach further but bots arrive sooner; in a corner it's safer but he helps less.
- **Bubbles' abilities:** water spit (stuns bots in range), bubble shield (blocks one hit), fish-eye (spots shiny and waking bots), pep talk (nearby helpers work faster).
- **Defences:** a bumper fence, a moat, a spring-loaded boxing glove, tamed helpers on guard duty.

| Tank | What bots try to do |
|---|---|
| Fishbowl | Break it |
| Aquarium | Crack the glass |
| Swimming pool | Dump junk in and pollute it |
| City park lake | Pollute it and try to drain it |
| The ocean | The Big Scrap tries to dam it off |

The tank has 3 hearts. Most attacks cost a heart; a rusted bot's tap costs half a heart. Every hit cracks it, and Bubbles panics a little more. Cracks don't mend on their own: fixing a heart costs cash. At 0 hearts the tank breaks and the game is over. Nobody dies: Bubbles flops on the floor, furious with you.

**What game over costs** (decided Dec 13, 2026): the coin pile. Coins not yet taken to the casino scatter and are lost. Cash, upgrades and automation stay, the yard is cleared, and the tank is repaired for free. This follows the rule that cash is safe once banked.

## Upgrades

Tried in the [art pass](../prototypes/art-pass/) (Dec 8, 2026), with coins standing in for cash.

- **Where you buy:** anything you can upgrade has a signpost with a green arrow next to it. Click the sign and its upgrades open beside it. No shop screen.
- **Four places:** the mint machine (melt speed, batch size, coin yield, hopper), the tool crate (heavier mallet, bigger mallet, wider broom, bigger net), the doorway for robots (robot vacuum, scrap chute, auto order) and Bubbles' bowl (extra heart, bubble shield, water spit).
- **Prices:** first price x growth ^ level, as in the [economy notes](development-plan.md#economy-spreadsheet). The full table is in the art pass README.
- **The goal is on the bowl's sign:** the next tank. Buying it brings the boss.
- **New rule:** the hopper has a limit, so its upgrade means something.

## Bosses

Bosses are junkbots with real stakes: your coins, your stations, and above all Bubbles' tank.

- **Story bosses** guard progress. Each city's boss arrives when the new tank is delivered; beat it to move on, or retry if it wins.
- **Bounty bosses** are optional gambles. Order a boss crate with a pot of coins: win and the pot comes back 3 times over, lose and it's gone.

Fight shape: a siren and about 10 seconds to prepare → phase 1 (learn its pattern) → phase 2 (it goes after your stuff) → phase 3 (it goes for the tank) → outcome. A win drops a pile of loot, rare metal and a unique boss part that becomes a special helper. A loss means it escapes with what it grabbed; get it back by paying or in a tougher rematch.

### Boss fights: you steer Bubbles

Tried in the [art pass](../prototypes/art-pass/) (Dec 8, 2026) with The Compactor.

- **In a boss fight you control Bubbles, not the hand.** His bowl hops off the stand and you roll it with **WASD** (Dec 9, 2026: keys only, the mouse no longer steers). One action: a dash (Space), during which nothing can hurt him.
- **Dodge, then punish.** Every attack shows where it will land a few beats early. The boss is armoured until it wears itself out or crashes, then its mouth hangs open: dash in.
- **In time with the music.** Every attack lands on a beat. A dash started on the beat does double damage.
- **Laser volleys** in the style of rhythm bullet-hell games (*Just Shapes & Beats* is the reference): beams from the yard's lamps warn as faint stripes, then fire as a white flash on the first and third beat of each bar, in columns, rows, a cross aimed at Bubbles and a diamond lattice. Afterwards the boss has overheated and its mouth opens.
- **The bowl's hearts and upgrades carry into the fight**, so preparing in the workshop matters.
- **Losing costs nothing but the attempt:** the fight starts again.
- Before this, boss fights were to be played with the hammer hand. Which is better is an open question; the fight is still on the same map, in the junkyard.

### Example: The Compactor (Hometown)

| Phase | What it does | Warning | Counter |
|---|---|---|---|
| 1. Hungry | Eats the junk pile, grows armor | Jaws open, steam hisses | Hit inside the open mouth |
| 2. Rampage | Charges your stations | Reverse beeping, glowing lane | Fling exploding junk into its path |
| 3. Getaway | Goes for Bubbles' tank | Bubbles screaming | Smash its wheels before it gets there |

| City | Boss | What it goes after |
|---|---|---|
| 1. Hometown | The Compactor | Bubbles' tank |
| 2. Harbor | Crane-bot | Lifts your stations onto a ship |
| 3. Casino hotel | Slot-bot | Gambles your coins; stop its reels to win them back |
| 4. City park | Steamroller-bot | Flattens coins into worthless discs |
| 5. Ocean coast | The Big Scrap | A giant made of all the junk you ever smashed |

## The casino

The only place that takes fake coins. Every game is coin-operated and gives your hands something to do; on average you come out ahead, and upgrades improve the odds.

| Game | Hands-on bit | Risk | Unlocks |
|---|---|---|---|
| Slot machine | Stop each reel with timing | Low, steady | First |
| Coin pusher | Drop coins to tip the ledge | Medium | Early |
| Pachinko | Aim and launch | Medium | Mid |
| Roulette | Flick the ball, place bets | High | Mid |
| High-stakes table | Hit or stand | Win or lose huge | Late |

- **Where it is** (decided Dec 13, 2026): a separate room. The camera moves there and the workshop keeps running, so bots still go for Bubbles' tank while you gamble. Going to the casino is a risk you time, like ordering junk.
- Your arc: one sticky slot machine in a dive bar → the casino floor → the VIP room → you buy the casino.
- Automation: a crew of grannies feeding the slots, then owning the house edge. (Coin couriers and the coin tube were cut on Dec 13, 2026: coins never need carrying.)
- **Watch:** simulated gambling can affect age ratings, especially on phone stores.

## Cut from the original pitch

| Cut | Why | Replaced by |
|---|---|---|
| Police heat and raids | Cops can't see inside the workshop, so it made no sense | Junkbots and bosses |
| Casino suspicion | A second risk meter for little value | Nothing; dropped |
| Dirty cash and laundering | Three currencies was too many | Coins only work at the casino |
| Selling to fences | Merged into the casino | Gambling coins at the casino |
| Hauling coins to the casino, the coin cart and the coin tube | Coins are one number the casino room spends directly (Dec 13, 2026) | Walking into the casino room |
| Third-person character | Walking dead time, hides the chaos, hard on phones | Hand cursor |
| A visible crook who runs to where you work and mimes the hand | Tried in the art pass and removed (Dec 8, 2026) | The hand alone |
| Separate views for fights | Two games glued together | One angled top-down view with zoom |
| Bubbles' bowl following the cursor | Replaced by a better idea | Tank defended on the map |
| Separate furnace and stamp press, with a pour step | Too many hand-offs for a hand cursor | One mint machine that melts and stamps |
| Stamp timing (Bad, Passable or Perfect coins) | Not fun in the Prototype 2 playtest (Dec 5, 2026) | Automatic stamping, with mint machine upgrades (speed, batch size, coins per batch) |
| Coin thieves and machine raiders | Prototype 3 (Dec 5, 2026): one thing to protect is clearer | Every bot goes for Bubbles' tank |
| Dragging Bubbles into nearby water when the tank breaks | Didn't make sense (Prototype 3, Dec 5, 2026) | 3 hearts, then game over; repairs cost cash |

## Open questions

- [ ] Can the tank be moved any time, or only between fights?
- [x] What does game over cost? **The coin pile.** Cash, upgrades and automation stay (decided Dec 13, 2026).
- [x] Where is the casino? **A separate room; the workshop keeps running** (decided Dec 13, 2026).
- [x] Two currencies before the casino exists? **Yes, with a fence counter that turns coins into cash at a fixed rate** (decided Dec 13, 2026).
- [x] Offline progress? **None** (decided Dec 13, 2026).
- [ ] Bosses still go after coins and stations in phase 2; should they go for the tank only, like every other bot? (In the art pass's boss fight The Compactor only goes for Bubbles.)
- [x] Boss fights: steering Bubbles with a dash, in time with the music (built in the art pass), or the hammer hand as before? **Steer Bubbles with WASD** (decided Dec 12, 2026). Still needs a playtest.
- [ ] WASD steering breaks pillar 7 (one mouse or one finger) for boss fights. On a phone it would need a virtual stick, or steering by dragging.
- [ ] Story bosses only, or bounty bosses too?
- [ ] Keep the scrap-eater?
- [x] 2D or 3D art for the angled top-down view? **Low-poly 3D** with free CC0 model packs (decided Dec 12, 2026, after four [concept mockups](art-concepts/); this replaces the Dec 7 choice of 2D). Being built in the [low-poly 3D prototype](../prototypes/lowpoly-3d/).
- [x] Look: bright, chunky low-poly 3D (concept B in [art-concepts](art-concepts/)): flat-shaded toy-like models, soft shadows, a tilted camera, cartoon glove and googly-eyed bots. The pixel-art look in the [art pass](../prototypes/art-pass/) was dropped (Dec 12, 2026): the art and characters didn't appeal.
- [ ] Age-rating impact of simulated gambling on phone stores.
- [ ] A real name (ideas: Something Fishy, Fishy Business; check Steam).
- [x] Is the separate mint room plus net step worth it, or should scrap be swept straight into the hopper? **A conveyor:** scrap is swept onto a conveyor that runs into the mint machine; no separate mint-room screen and no net (decided Dec 12, 2026, for the [rewrite](rewrite-plan.md); both rooms fit one view in low-poly 3D).
- [ ] Keep taming bots into helpers, or use bought machines only?
- [ ] How long should one batch take in the mint machine?
