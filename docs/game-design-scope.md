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

The loop: order junk → smash it → sweep it to the mint room → net it into the mint machine → it melts and stamps coins → haul them to the casino → gamble → cash → upgrade.

| Currency | Where it comes from | What it buys | Notes |
|---|---|---|---|
| Fake coins | The stamp press | Nothing, except play at the casino | Pile up in the workshop; junkbot thieves go after them |
| Cash | Casino winnings | Everything: junk orders, upgrades, repairs, Bubbles' tanks | Safe once banked |

The casino is the only bridge, so it is how you progress. Coin value comes from the metal tier; mint machine upgrades make more coins, faster.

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
- Bubbles grows with every tank and comments on everything.

## Camera and controls

One view for the whole game: an angled top-down look at the workshop, with your cursor or finger as a giant hand that acts anywhere instantly.

- No walking character to steer. The crook is visible, runs to where you work and acts out what your hand does, then moves up to a boss chair as bots take over.
- Zoom, not a different view, for the big hits: zoom in on the junkyard or the mint machine's press from the same angle, pull out to see everything.
- Fights happen on the same map, in the workshop or the junkyard out back. No separate arena.
- Edge alerts while zoomed in ("vacuum-bot heading for the pile"), one tap to jump there.
- Same controls everywhere: swipe or swing to smash, tap to grab, drag to fling, drag to sweep.

## Stations and flow

Two rooms and one machine: smash junk in the junkyard, sweep the scrap into the mint room, net it into the mint machine, which melts it and stamps the coins by itself. The furnace and stamp press are now one machine.

1. Order junk, from the free rusted heap up to premium crates.
2. Smash junk and junkbots in the junkyard.
3. Sweep the scrap into the mint room with big, generous swipes.
4. Net the scrap into the mint machine's hopper.
5. The machine melts it in a few seconds while you go smash the next batch.
6. Ding: the press stamps the batch into coins by itself, and they fly onto the coin pile.
7. Haul the coins to the casino and gamble them into cash.
8. Spend the cash on upgrades and automation.

| Job | By hand | Automated by |
|---|---|---|
| Ordering junk | Pick an order each time | Auto-ordering on a schedule |
| Sweeping | Drag to sweep | Robot vacuum |
| Loading the machine | Net scrap into the hopper | Conveyor belt into the machine |
| Coins to the casino | Drag a coin bag | Coin cart, then pneumatic tube |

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
| Rusted heap | Free, slow trickle | Mostly tin, harmless bots. A safety net so nobody gets stuck. |
| Used junk | Cheap | Copper, wandering bots |
| Working junk | Mid | Silver, thief bots |
| Premium crate | Pricey | Gold and platinum, bots that fight back |
| Mystery dumpster | Gamble | Anything, including a boss |

Quirky junk: shiny variants worth far more, exploding junk that chain-smashes its neighbours, magnetic junk that pulls loose coins. Each tank's city adds local junk (anchors and ship bells at the harbor, broken slot machines at the casino hotel, statues in the park, shipwrecks on the coast).

## Junkbots

Junk that wakes up. Smash it fast for 5 to 10 times the scrap; leave it and it causes trouble. Bots never hurt the player: fighting back costs time and loot, never health, and there is no game over.

Every fight-back move has a warning (at least half a second), a counter, and a small cost if missed: a hammer stun of 2 seconds at most, an escape, or lost coins.

| Tier | How it fights back |
|---|---|
| Rusted | Doesn't. A piñata. |
| Used | Hops away when your hammer hovers |
| Working | Runs for the door, blocks with an arm |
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
| Sponge-bot | Drinks the tank's water | Squeeze it out |
| Vacuum-bot | Sucks coins from the pile, heads for the door | Catch it before it escapes |

Mischief by room: knocks junk off the pile, eats molten metal in the mint machine, stamps its own face on coins (making them worthless), sneaks into the casino to gamble your coins.

- **Fling into the mint machine:** grab a bot and throw it in. It melts straight to metal at a lower yield than smashing.
- **Taming:** beaten bots are repaired into helpers. Rusted bots are always available for basic helpers; rarer bots make better ones. Feed helpers better scrap to upgrade them.
- **Hammer counters:** Thunder breaks shields, Sledgehammer cracks armor, Magnet pulls back runners, Net catches spring-bots.
- Early helpers can't handle fighting bots, so your hands stay needed after automation.
- **Scrap-eater (optional):** grows by eating junk; smash it early for a little or wait for a jackpot before it bursts.
- **Pacing:** first rusted bot about 8 minutes in, thieves once the coin pile exists, fighters from phase 3, bosses from phase 4.

## Defending Bubbles' tank

Bubbles' current tank sits on a stand on the map, and bots go after it. Together with the coin pile and the stations, it gives the player a constant triage choice: what do I protect first?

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

When it breaks, nobody dies. Bubbles flops on the floor and you have about 5 seconds to drag him into the nearest water. Afterwards he's grumpy, his abilities are off for a minute, and the repair (or clean-up, for later tanks) costs cash. Small cracks mend slowly between fights.

## Bosses

Bosses are junkbots with real stakes: your coins, your stations, and above all Bubbles' tank.

- **Story bosses** guard progress. Each city's boss arrives when the new tank is delivered; beat it to move on, or retry if it wins.
- **Bounty bosses** are optional gambles. Order a boss crate with a pot of coins: win and the pot comes back 3 times over, lose and it's gone.

Fight shape: a siren and about 10 seconds to prepare → phase 1 (learn its pattern) → phase 2 (it goes after your stuff) → phase 3 (it goes for the tank) → outcome. A win drops a pile of loot, rare metal and a unique boss part that becomes a special helper. A loss means it escapes with what it grabbed; get it back by paying or in a tougher rematch.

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

- Your arc: one sticky slot machine in a dive bar → the casino floor → the VIP room → you buy the casino.
- Automation: coin couriers, a pneumatic coin tube from the press, a crew of grannies feeding the slots, then owning the house edge.
- **Watch:** simulated gambling can affect age ratings, especially on phone stores.

## Cut from the original pitch

| Cut | Why | Replaced by |
|---|---|---|
| Police heat and raids | Cops can't see inside the workshop, so it made no sense | Junkbot thieves and bosses |
| Casino suspicion | A second risk meter for little value | Nothing; dropped |
| Dirty cash and laundering | Three currencies was too many | Coins only work at the casino |
| Selling to fences | Merged into the casino | Hauling coins to the casino |
| Third-person character | Walking dead time, hides the chaos, hard on phones | Hand cursor with a visible crook |
| Separate views for fights | Two games glued together | One angled top-down view with zoom |
| Bubbles' bowl following the cursor | Replaced by a better idea | Tank defended on the map |
| Separate furnace and stamp press, with a pour step | Too many hand-offs for a hand cursor | One mint machine that melts and stamps |
| Stamp timing (Bad, Passable or Perfect coins) | Not fun in the Prototype 2 playtest (Dec 5, 2026) | Automatic stamping, with mint machine upgrades (speed, batch size, coins per batch) |

## Open questions

- [ ] Can the tank be moved any time, or only between fights?
- [ ] Is the broken-tank penalty right (grumpy Bubbles, abilities off for a minute, repair cost)?
- [ ] Story bosses only, or bounty bosses too?
- [ ] Keep the scrap-eater?
- [ ] 2D or 3D art for the angled top-down view? Depends on team and skills.
- [ ] Look and era: 1930s cartoon, or something else?
- [ ] Age-rating impact of simulated gambling on phone stores.
- [ ] A real name (ideas: Something Fishy, Fishy Business; check Steam).
- [ ] Is the separate mint room plus net step worth it, or should scrap be swept straight into the hopper?
- [ ] Keep taming bots into helpers, or use bought machines only?
- [ ] How long should one batch take in the mint machine?
