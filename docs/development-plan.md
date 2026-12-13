# Counterfeit Coin Workshop: Development Plan

Dec 5, 2026 · @West

Companion to the [Game Design Scope](game-design-scope.md).

## Where we are (Dec 12, 2026)

- **Prototypes 1 to 3 are built,** plus two extra builds: the [art pass](../prototypes/art-pass/) (upgrades, a goal and a boss fight, in pixel art) and the [low-poly 3D prototype](../prototypes/lowpoly-3d/), which settled the look.
- **Answered by a playtest:** Q3 (stamp timing isn't fun; stamping is automatic). Q12 was checked with a self-playing pacing run, not a person.
- **Built but not yet playtested by strangers:** Q1, Q2, Q4 to Q8. Their decisions are recorded in the [design scope](game-design-scope.md) and summed up in the [rewrite plan](rewrite-plan.md).
- **Not built:** Prototype 4 (casino, Q9 and Q10) and Prototype 5 (phone, Q11).
- **Next:** start the fresh project for the real game, as the code approach below always intended. See the [rewrite plan](rewrite-plan.md). Its milestones lead to the rough 10-minute slice (step 3 below), which is still the point where the whole loop gets playtested.

## The order of work

Find the fun with rough prototypes first, then make one piece look finished, then turn that piece into the demo. Each step is a playable build, not a task list.

1. **Questions:** turn the Game Design Scope doc into a short list of things to prove.
2. **Prototypes:** small, ugly tests that each answer one question in a few days.
3. **Rough 10-minute slice:** combine the prototypes that worked and watch strangers play.
4. **Vertical slice:** the first 30 minutes at final quality.
5. **Demo and Steam page:** the vertical slice becomes the demo, tested in small festivals before Next Fest.
6. **Production milestones:** content complete (everything in, rough) → beta (no new features) → release.

## Questions to prove

Fifteen questions, ordered by risk. The three riskiest are Q3 (stamp), Q9 (casino) and Q2 (sweeping): each is unproven by other games and sits in the core loop, so test them first. Q3 is answered: stamp timing wasn't fun, so stamping is automatic.

| # | Question | User story | Why we ask | Passes when | Test |
|---|---|---|---|---|---|
| Q1 | Is smashing satisfying on its own? | As a player, I want smashing junk to feel crunchy and powerful, so I enjoy the first minutes before any upgrades. | First thing anyone touches; at least seven smashing games already exist. | Testers keep smashing after there's nothing to gain. | Prototype 1 |
| Q2 | Does sweeping make players want the robot vacuum? | As a player, I want sweeping to be fine at first and then grow into a chore, so the robot vacuum feels like a relief when it arrives. | Sweeping exists to set up the first automation (pillar 2); too much chore too early and players quit before the vacuum. | Testers sweep without complaint at first, start wishing for help as piles grow, and feel relief when the vacuum takes over. | Prototype 1, with a test vacuum switched on around minute 5 |
| Q3 | Is stamp timing worth keeping as the signature skill? | As a player, I want stamping to take skill, so a Perfect coin feels earned. | It's what sets the game apart, and it's repeated hundreds of times. | **Answered no** (Prototype 2 playtest, Dec 5, 2026): the swinging-press timing wasn't fun. Stamping is now automatic, and mint machine upgrades take its place. | Prototype 2 |
| Q4 | Does the melt timer feel like juggling or waiting? | As a player, I want processing time to free me for other jobs, so I never stand around. | Timers only work if there's always something else to do. | Testers do other jobs while it melts, unprompted. | Prototype 2 |
| Q5 | Is the mint room plus net step worth it? | As a player, I want loading the machine to be quick and fun, so moving stuff never feels like busywork. | Open question; an extra hand-off a cursor doesn't make fun. | Testers prefer it over sweeping straight into the hopper. | Prototype 2 (side by side) |
| Q6 | Is protecting Bubbles fun or stressful? | As a player, I want to fend off every bot going for Bubbles' tank, so I feel like I'm barely holding the chaos together. | Chaos is pillar 1, but too much tips into overwhelm. | Testers make deliberate choices (which bot first, when to repair, when to order) and laugh when it goes wrong. | Prototype 3 |
| Q7 | Can players read bot warnings in time? | As a player, I want to see attacks coming, so getting hit feels like my fault. | Every fight-back move depends on a visible warning, which is hard on small screens. | Testers counter most moves after seeing them once or twice. | Prototype 3 |
| Q8 | Does the tank breaking feel like real stakes without being mean? | As a player, I want to care about protecting Bubbles without feeling punished. | The tank replaces a health bar; tone has to stay cute. | Testers react, laugh and want to try again right away. | Prototype 3 |
| Q9 | Does gambling feel like progress, not loss? | As a player, I want the casino to feel like cashing in, so I'm excited to go there. | It's the only way to get cash; the whole economy runs through it. | Testers come out ahead most of the time and still feel the swings. | Prototype 4 |
| Q10 | Do players have enough control in casino games? | As a player, I want skill to affect my winnings, so the casino isn't just luck. | RACCOIN's main complaint was too little player influence. | Testers can explain what they did to win more. | Prototype 4 |
| Q11 | Does the angled top-down view work on a phone? | As a phone player, I want to play with one finger, so the game feels made for my phone. | The camera was debated at length; settle it with evidence. | Prototypes 1 to 3 play comfortably on a phone. | Prototype 5 |
| Q12 | Can the economy hit the pacing targets? | As a player, I want something new every few minutes, so there are no dead stretches. | Incrementals live or die by pacing. | First upgrade within a minute, something new every 10 to 15 minutes in run 1. | Spreadsheet |
| Q13 | Does the whole loop make people want one more round? | As a player, I want to keep saying "one more batch". | Fun pieces don't guarantee a fun whole. | Testers ask to keep playing. | Rough slice |
| Q14 | Does a new tank feel exciting rather than like losing everything? | As a player, I want prestige to feel like a fresh start, not a loss. | Weak prestige was Can 'Em All's main complaint. | Testers want to start the next run right away. | After the slice |
| Q15 | Does the pitch grab strangers? | As a stranger scrolling social media, I want to stop and look. | A crowded market needs an instant hook. | A Bubbles and junkbot GIF gets shares and comments. | Before the Steam page |

## Prototype plan

Five throwaway prototypes, each a few days of greybox (boxes and placeholder shapes), each answering one question. Test the core actions alone first: if they aren't fun alone, they won't become fun once more systems are added.

| Prototype | Question it answers | Done when |
|---|---|---|
| 1. The toy: smash and sweep | Is smashing fun for 2 minutes with no upgrades and no goal, and does sweeping make you want the vacuum? | A tester keeps smashing after there's nothing to gain, and is glad when the test vacuum takes over sweeping |
| 2. The mint machine | Do netting and the melt timer feel like juggling, or just waiting? | Testers use the melt time to do something else without being told |
| 3. Triage | Is protecting Bubbles' tank from the junkbots in your junk orders fun or just stressful? | Testers make choices about which bot to stop, when to repair and when to order, and smile while doing it |
| 4. One casino game | Is the coin pusher fun with your own fake coins? | Testers want to drop "just one more" |
| 5. Camera | Does the angled top-down view read well on a phone? | All of the above plays comfortably with one finger |

- **The low-poly 3D prototype** (`prototypes/lowpoly-3d`, Dec 12, 2026) replaced the art pass's pixel art with the chosen look: bright low-poly 3D from free CC0 model packs. It has smashing bots, coins and the bowl so far.
- **The art pass** (`prototypes/art-pass`, Dec 7 to 8, 2026) is a sixth build outside this table. It began as Prototype 3 with pixel art, to settle the look, and now also has upgrades, a goal (buy the aquarium) and a boss fight where you steer Bubbles. It is the nearest thing to the rough slice so far, without the casino. Its pacing was checked with a self-playing run (Q12): first upgrade in the first minute, the robot vacuum at about 5 minutes. Nobody has playtested it yet.
- Placeholder art only. Nothing in a prototype is kept.
- Prototypes can be in any tool, but Godot makes sense since it's the planned engine.
- If a prototype fails, change the design, not the test. That's the point of doing it cheaply.

## Code approach

Prototype code is throwaway: prove the questions fast, then start a fresh project for the real game instead of refactoring the prototypes. What carries over is what you learned, not the code.

| Phase | Code approach |
|---|---|
| Prototypes | Fast and messy, in Godot, tuning numbers exposed, git, thrown away |
| Technical tests | Small separate experiments on the risky tech |
| Before the vertical slice | Design the architecture, start a fresh project (now: see the [rewrite plan](rewrite-plan.md); started before the rough slice, so the slice is built in the real project) |
| Vertical slice onward | Clean code, built to last |

Habits worth keeping even in prototypes:

- Use Godot. Feel and phone performance vary by engine, so test in the one you'll ship with.
- Expose tuning numbers with `@export` variables (hammer force, sweep radius, melt time) so you can tweak in the editor.
- Git from day one, even for throwaway code.
- One project per prototype, timeboxed to a few days.
- Test on a real phone early.

Technical tests to run alongside the prototypes:

- Thousands of physics coins on a phone, settling into a single pile shape
- Many junkbots plus physics scrap at once without slowdown
- Very large numbers: GDScript's floats top out around 10^308, so decide early whether you need a big-number approach
- Low-poly 3D on a phone: the Mobile renderer with shadows, glass and hundreds of scrap pieces

Architecture to design before the vertical slice:

- Scene layout (junkyard, mint room, casino)
- Data-driven definitions for junk, metals, bots and casino games (Godot Resources)
- Mouse and touch input handled separately
- Saves, economy numbers in data files, big-number handling
- Object pooling for coins, scrap and particles

## Economy spreadsheet

Model the numbers in a spreadsheet before coding them, alongside the prototypes. The standard reference is Anthony Pecorella's *The Math of Idle Games* (he produced AdVenture Capitalist), which shares its models as spreadsheets.

- **Costs grow exponentially, income grows more slowly.** His cost formula is base cost × growth rate^(number owned); AdVenture Capitalist's Lemonade Stand uses a rate of 1.07. Income starts ahead of costs, then costs overtake it, and balancing decides when.
- **Keep older upgrades relevant.** If the newest generator always dominates, earlier choices stop mattering; vary multipliers so priorities shift.
- **Prestige** lets each run get further along the cost curve before falling behind again. Model how much faster run 2 is than run 1.

What to model for this game:

- Junk order prices and what each tier yields
- Metal values (coin value comes from the metal tier)
- Mint machine upgrades and their costs: melt speed, batch size, coins per batch, hopper size
- Casino payout odds per game (players should come out ahead on average)
- Tank prices for each run, and how long each run takes to afford its tank
- Prestige perks (tank decorations) and how much they speed up the next run

## Rough 10-minute slice and playtesting

Combine the prototypes that worked into one ugly 10-minute build: order junk, smash, sweep, net, melt, one slot machine, one or two junkbots and Bubbles' tank. It answers one question: does the whole loop make people want to keep going?

Playtesting rules:

- **Watch, don't explain.** Hand it over and stay quiet; where people get stuck is the finding.
- **Note what they ignore.** Features players skip are the first candidates to cut.
- **Test with strangers**, not just friends, ideally people who play incrementals (Discord, Reddit, itch.io).
- **Ask afterwards:** what was fun, what was confusing, when did you want to stop?
- **Change one thing between tests** so you know what made the difference.

## Vertical slice: the first 30 minutes

Only after the rough slice proves the loop is fun: build the first 30 minutes at final quality. It proves the game can look and feel finished, and it becomes the demo and the trailer footage. Building it before the fun is proven is the classic mistake.

- **Content:** run 1 from the fishbowl, junk ordering, smashing, sweeping, the mint machine and its first upgrades, the first slot machine and the first junkbots.
- **Final quality:** real art style, sound for every smash, sweep, melt and stamp, screen shake and particles.
- **End on a hook:** the Compactor bursting out of the junkyard, or a teaser of it.
- **Bug-free and balanced**, since it will be the first thing players and streamers see.

## Scope rules

Sort every feature into must, should, could and won't. "Could" goes first when time runs short, and anything players ignore in playtests moves down a tier. A first pass at today's design:

| Tier | Features |
|---|---|
| Must | Smashing, sweeping, mint machine with upgrades, coins and cash, one casino game, junk orders, a few junkbot types, Bubbles' tank defence, run 1 with its boss, one prestige |
| Should | Five tank runs and their bosses, more casino games, metal tiers up to platinum, automation ladder, hammer types |
| Could | Bounty bosses, scrap-eater, taming bots into helpers, buying the casino, endless space tanks, local junk per city |
| Won't (for now) | Free conveyor building, alloys, third-person view, heat and raids |

- Keep a kill list: ideas you like but are willing to cut.
- Don't rebuild systems every time your skills or taste improve; finish first.

## Marketing alongside development

Marketing starts during development, not after it. Most of this comes from Chris Zukowski at howtomarketagame.com.

| When | What | Why |
|---|---|---|
| Core loop and genre decided, a rough art style, 3 distinct areas to show | Put up the Steam Coming Soon page | His three rules for when a page is ready; he says to have it up at least 6 months before release |
| Vertical slice done | Release the demo | It should be out well before Next Fest, not debut there |
| Before Next Fest | Enter several smaller festivals | To test and polish the demo |
| Last Next Fest before launch | Enter Steam Next Fest | Games arriving with 2,000+ wishlists did clearly better in his data |
| Launch | Release the game | He suggests aiming for about 7,000 wishlists so Steam is likely to feature it in Popular Upcoming |

- Keep the demo up after festivals; taking it down and putting it back makes it harder for streamers to feature you.
- Track wishlists per week: in his benchmarks, 0 to 40 a week is underperforming and 200+ is great.
- For this game, the three areas could be the junkyard, the mint room and the casino.

## Sources

- *The Math of Idle Games, Part I* — Anthony Pecorella, Game Developer
- *Frequently asked questions about marketing your game* — Chris Zukowski, How To Market A Game
- *Benchmarks: How many wishlists can I get from Steam Next Fest* (March 2025 archive) — Chris Zukowski, How To Market A Game
