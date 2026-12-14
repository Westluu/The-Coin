# Plan: milestone 3, danger

Dec 13, 2026 · @West

The task list for milestone 3 of the real game in `game/`, built on milestones 1 and 2 ([plan-m1-m2.md](plan-m1-m2.md)) and designed in [architecture.md](architecture.md) sections 7.13 (Bots) and 7.14 (Tank). Milestone 3 ends when sleeping bots arrive in orders, wake up and go for Bubbles' tank. You smash them, asleep for a big scrap payout or awake to save the tank. A broken tank costs the coin pile and nothing else.

This plan follows the same rules as the milestone 1 and 2 plan:
- each step is one commit with unit, live and perf checks;
- a reviewer agent checks each step;
- self-play scenarios are the live checks.

The user handed the run over on Dec 13, 2026, so review-gated steps don't stop the build. What needs the user's eyes is collected in the last section.

## Steps

| Step | Name | Depends on |
|---|---|---|
| 3.1 | The tank's hearts and game over | M2 |
| 3.2 | Bots: the actor, its states and one kind | 3.1 |
| 3.3 | Bots in orders, smashing bots | 3.2 |
| 3.4 | The warning and the juice of danger | 3.3 |
| 3.5 | Bot parts: a second kind | 3.3 |
| 3.6 | The auto-player defends, and the loop with danger | 3.4, 3.5 |

Not in this milestone:
- paid repairs, Bubbles' water spit and bubble shield (those come with upgrades and the tank's signpost in milestone 4);
- the boss (milestone 5);
- the casino (milestone 6).

## Milestone 3: danger

### 3.1 The tank's hearts and game over

- [x] **Files:**
  - `features/tank/tank.gd`, now a system, keeping its look;
  - `run/run.gd`, which turns flow changes into calls;
  - `ui/hud.gd`, which shows hearts;
  - `data/stats.tres` (`TANK_HEARTS`);
  - `tests/unit/test_tank.gd`;
  - `tests/selfplay/scenarios/game_over.gd`.
- [x] **The change:**
  - The tank owns `RunState.tank.hearts` in half hearts, starting at `TANK_HEARTS × 2`.
  - `hit(half_hearts, from) -> bool` and `repair_free()`. Signal `broken`.
  - In Playing, `broken` sends Flow to TankBroken. `Run` then loses the coin pile, clears the yard (junk, scrap, bots, the belt's lots) and repairs the tank for free. After about 3 seconds, Flow returns to Playing.
  - Cash, upgrades, the hopper and the batch are kept (architecture section 5).
- [x] **What you see:** hearts top left. When the tank breaks, the workshop resets after 3 s. Bubbles' flop comes with the juice in 3.4.
- [x] **Unit:**
  - `hit` takes half hearts and breaks once at 0.
  - A broken tank takes no more hits.
  - `repair_free` fills it.
- [x] **Live:** `game_over` puts coins in the wallet, cash in hand, and junk and scrap in the yard, then breaks the tank with hits. It passes when:
  - Flow goes Playing → TankBroken → Playing;
  - coins are 0;
  - cash, the hopper and the batch are unchanged;
  - the yard, the field and the belt are empty;
  - hearts are full.
- [x] **Perf:** not applicable.
- **Done Dec 13, 2026.** Evidence:
  - Unit runner: `76 passed`. Four tank tests cover starting full (3 hearts = 6 half), hits and a single break, a broken tank taking no more hits, and a free repair filling it. A loaded tank keeps its hearts.
  - `game_over` passes. Flow goes `PLAYING → TANK_BROKEN → PLAYING`. Coins go 80 → 0. Cash ($20) and the hopper (10) are unchanged. The yard, the field and the belt are empty. The tank and the HUD read 6 of 6.
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - `Tank` (`features/tank/tank.gd`) keeps its look and gains the rules: `setup`, `hit`, `repair_free`, `target_point`, and signals `was_hit`, `repaired`, `broken`. It doesn't know what breaking means. `Run` does: in Playing it sends Flow to TankBroken, which loses the coin pile and clears the yard (`Run.clear_yard`: junk, scrap, the belt's lots). After 3 s the tank is repaired for free and Flow returns to Playing.
  - The HUD draws hearts top left (full, half or empty), from `tank_hit` and `tank_repaired`.
  - The error watcher caught the HUD asking the tank for hearts before the tank was set up. The tank is now set up right after the stats are built.
  - Bubbles' flop is presentation for 3.4.
  - **Reviewer agent's findings, fixed:**
    - The hearts strip (and the money box) kept Godot's default mouse filter, so clicks in the top-left corner, over the machine, were swallowed. Both now ignore the mouse.
    - `game_over` couldn't fail on an early repair, a missing delay, or a wiped batch or cooldown. It now checks that game over lasts 3 s with the tank at 0 throughout, and that a melting batch and the heap's cooldown are kept. With the delay removed, it fails.
    - Loaded hearts are capped at the most (`test_tank`).
  - Left as they are, and noted: a save with 0 hearts loads full, the right outcome for a save made during game over. A break outside Playing leaves the tank at 0 until the boss fight handles it in milestone 5. Coin pickups already in the air still land on the emptied pile, which only affects the look.

### 3.2 Bots: the actor, its states and one kind

- [x] **Files:**
  - `features/bots/{bots.gd,bot.gd,bot_def.gd}`;
  - `features/bots/parts/{move_part.gd,attack_part.gd,defend_part.gd,roll.gd,tap.gd,no_defence.gd}`;
  - `data/bots/rusted_bot.tres`;
  - the bot model (Blender, `art_src/bots/`);
  - `tools/validate_data.gd` (every wind-up at least 0.5 s);
  - `tests/unit/test_bots.gd`;
  - `tests/selfplay/scenarios/bot_attack.gd`.
- [x] **The change:**
  - A `Bot` runs one state machine: asleep, waking, moving, winding up, attacking, recovering, broken.
  - A kind is a `BotDef` built from a move part, an attack part and a defend part. Parts hold no state.
  - The rusted bot rolls slowly to the tank and taps for half a heart after a 1-second wind-up.
  - `Bots` spawns, finds (`in_circle`) and clears bots, and ticks them from `Run`.
- [x] **What you see:** a boxy rusted bot sleeps, wakes, rolls to the tank and taps it.
- [x] **Unit:**
  - a bot sleeps for its rolled wake time;
  - it reaches the tank and winds up for at least 0.5 s before each hit;
  - the validator fails a fixture with a 0.3 s wind-up.
- [x] **Live:** `bot_attack` spawns one rusted bot. It passes when the tank loses exactly one half heart per attack, each attack after a wind-up of at least 0.5 s, and the first lands within wake time + travel + wind-up + 1 s.
- [x] **Perf:** 30 awake bots, with frame cost p95 under the baseline plus 2 ms.
- **Built Dec 13, 2026.** Evidence:
  - Unit runner: `80 passed`. Four bot tests cover the rolled sleep, reaching the tank and warning at least 0.5 s before every hit, and breaking after its hits. A fourth checks that the validator refuses a 0.3 s wind-up (fixture `short_windup`).
  - `bot_attack` passes: 5 hits of one half heart each, every one after its warning. The first lands 15.68 s after spawning (allowed 16.82 s).
  - `bot_load`: 30 awake bots, frame cost p95 2.50 ms (limit 4.0 ms).
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - The rusted bot is a Blender model (`art_src/bots/build_rusted_bot.py`) after the concept art: a rusty box body, one yellow eye, an antenna, wheels and wrench arms. It is drawn at 1.5×, so it reads next to the tank.
  - `Bot` holds all its state. The parts (`Roll`, `Tap`, `NoDefence`) are shared resources with no state.
  - The rusted bot rolls at 0.8 m/s, stops 0.6 m from the tank's edge, winds up for 1.0 s, taps for half a heart and recovers for 1.4 s. It takes 2 hits.
  - `Bots` ticks inside `Run.tick` after the yard. Game over clears the bots.
  - Events: `bot_woke`, `bot_warning`, `bot_attacked`, `bot_broken(kind, at, was_asleep)`.
  - The bot tests put the tank and bots in the scene tree, because bots read the tank's world position and turn to face it.
  - **Reviewer agent: ready, with small fixes. These are in the 3.4 commit:**
    - From the camera you mostly see a bot's back, a plain box. The model now has a grille and a glowing rear lamp.
    - `Bots.clear` (and `Yard.clear`) only queued frees, so bots cleared mid-tick still attacked. They are now taken out of the tree at once. `game_over` spawns a bot and checks it is cleared.
    - New tests cover the wake time coming from the run's rng and the recovery between hits.
    - Bots delivered together stacked into one. `Bots` now pushes bots apart (`PERSONAL_SPACE` 0.7 m).
    - There is no separate "attacking" state: the strike happens the moment the wind-up ends.

### 3.3 Bots in orders, smashing bots

- [x] **Files:** `features/orders/order_def.gd` (bot table and chance), `data/orders/*.tres`, `features/junk/smash.gd` (bots in the swing), `tests/selfplay/scenarios/bot_smash.gd`.
- [x] **The change:**
  - Orders roll bots with the run's rng. Rusted heaps bring rusted bots.
  - A swing hits bots in reach as well as junk.
  - A bot broken while still asleep bursts 5 to 10 times a junk item's scrap. One broken awake bursts its plain scrap.
- [x] **What you see:** some deliveries hold a sleeping bot. Smashing it early pays well.
- [x] **Unit:** the same seed gives the same bots in a delivery, and the sleeping-bot payout multiplies the scrap.
- [x] **Live:** `bot_smash` smashes one sleeping and one awake rusted bot. It passes when their scrap units match the expected payouts.
- [x] **Perf:** not applicable.
- **Built Dec 13, 2026.** Evidence:
  - Unit runner: `84 passed`. New tests:
    - the same seed brings the same bot (kind, spot and wake time);
    - a bot table at chance 0 leaves the junk roll unchanged;
    - a sleeping bot pays `scrap_units × asleep_bonus` and an awake one pays plain scrap.
  - `bot_smash` passes at speed 1 and speed 8. The bursts are `[60, 10]` (10 × 6 for the sleeping bot, 10 for the awake one), and both bots are gone.
  - `run_all.sh 1`: ALL PASS. The loop now runs with bots arriving in orders.

  Notes:
  - `OrderDef` gains `bots: Array[WeightedBot]` and `bot_chance`. The bot roll always happens after the junk, so a seed gives the same delivery. The rusted heap brings a rusted bot 35% of the time, and used junk 50% of the time, until 3.5's wandering bot.
  - A swing hits bots in reach as well as junk, and a blast hits both.
  - `BotDef.asleep_bonus` is 6 for the rusted bot (the design's 5 to 10).
  - The auto-player smashes an awake bot first, then a sleeping one, then junk, and doesn't order while a bot is in the yard. This is the simple version of 3.6, added now so the loop stays honest with bots arriving.

### 3.4 The warning and the juice of danger

- [x] **Files:** `features/bots/bot.gd` (the look), `presentation/fx.gd`, `features/tank/bubbles.gd` (panic), `ui/hud.gd` (hearts pulse), Sfx.
- [x] **The change:**
  - A bot winding up shows a red warning: a flash, a lift and a sound.
  - The tank shakes and cracks on a hit, and Bubbles panics.
  - The hearts pulse.
  - Every effect is driven by `bot_woke`, `bot_warning`, `bot_attacked`, `bot_broken`, `tank_hit` and `tank_broken`, and can be switched off in the F1 menu.
- [x] **What you see:** you can read every attack before it lands.
- [x] **Live:** `bot_attack` passes with juice on and with `--juice=off`, with the same hearts lost.
- [x] **Perf:** the frame cost while 10 bots wind up stays under the baseline plus 3 ms.
- **Built Dec 13, 2026.** Evidence:
  - `bot_attack` passes with juice on and with `--juice=off`, with the same 5 hits at the same times.
  - Screenshots show the bot bright red while it winds up. Afterwards it is rust brown again with its rear lamp in view, the glass is cracked, and the hearts read 2.5.
  - `bot_load` (30 bots, many winding up) is under the stricter +2 ms budget.
  - Unit runner: `87 passed`.
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - **The warning:** a bot winding up leans back, lifts, trembles and flashes red, faster as the hit nears.
  - **The tank on a hit:** the glass shakes and gets a crack (an effect, cleared by the repair), and Bubbles panics and swims faster. At game over Bubbles lies flopped on the gravel until the repair.
  - **Sounds:** wake boing, warning zap, attack clang, break sound plus sparks (a sparkle if it was asleep), tank crack, tank shatter.
  - **Shake:** on breaks, tank hits and game over.
  - **Hearts:** they pulse when they change.
  - **Switches:** the warning flash and cracks follow the flash switch, shakes follow shake, sounds follow sound, sparks follow dust. The bot's lean, lift and tremble and the hearts pulse follow squash. Bubbles' panic and flop always show, because they report the tank's state.
  - **Still owed:** the tank and Bubbles are built from shapes in code, carried over from the skeleton. That breaks the models-as-assets rule, and the next commit rebuilds them in Blender.
  - **Reviewer agent: ready, with small fixes, all done:**
    - The 3.2 clearing fix had no test that could fail. `test_a_bot_cleared_mid_tick_does_no_more` winds up two bots with half a heart left and checks one strike, one attack, and no bots after the same tick. Removing `remove_child` or the parent check now fails it.
    - A blast hitting bots had no test. `test_a_blast_hits_bots_too` adds one.
    - The junk-roll test couldn't catch a roll that shifts the next delivery. `test_a_bot_table_doesnt_shift_the_next_delivery` orders twice.
    - The lean, tremble and hearts pulse now have a switch (squash).
    - Breaking a bot gets the long hit-stop.

### 3.5 Bot parts: a second kind

- [x] **Files:** `features/bots/parts/{hop.gd,headbutt.gd,lid.gd}`, `data/bots/wander_bot.tres`, `data/orders/used_junk.tres`.
- [x] **The change:**
  - A wandering bot hops and headbutts for a whole heart.
  - A lid makes its first hit only knock the lid off.
  - Used junk brings it.
  - It is a new combination of parts with no new code in `Bot`.
- [x] **Unit:**
  - The lid blocks exactly one hit.
  - Hop movement arrives within its expected time.
- [x] **Live:** `bot_attack` runs with each kind.
- [x] **Perf:** not applicable.
- **Built Dec 13, 2026.** Evidence:
  - Unit runner: `92 passed`. New tests check that the lid blocks exactly one hit (it takes none of it), and that the hop reaches the tank within a hop cycle of its average-speed estimate.
  - `bot_attack --bot=wander_bot` passes: 3 headbutts of a whole heart each, every one after its 1.2 s warning. The first lands 15.0 s after spawning (allowed 16.29 s).
  - `run_all.sh 1`: ALL PASS. It runs both bot kinds.

  Notes:
  - The wandering bot is a Blender model (`art_src/bots/build_wander_bot.py`): mossy green, with spring legs and a separate `Lid` that disappears when knocked off.
  - It is a new combination of parts with no new code in `Bot`:
    - `Hop` jumps 0.9 m in 0.35 s and rests 0.3 s;
    - `Headbutt` does 2 half hearts after a 1.2 s wind-up;
    - `Lid` makes the first hit only knock the lid off.
  - What the parts remember (the lid, where it is in a hop) lives in `Bot.part_state`. `MovePart.average_speed()` serves timing checks.
  - Used junk now brings a wandering bot or a rusted one, 2:1, at 50%.
  - Three headbutts break a 3-heart tank. `bot_attack` spawns one bot only, because game over clears it.
  - **Reviewer agent: ready, with small fixes, all done:**
    - `Bot` knew Hop's and Lid's keys, against "no new code in `Bot`". The looks now live in the parts: `MovePart.lift(bot)` gives the drawn height and `DefendPart.dress(bot, model, delta)` shows the defence. `MovePart.begin(bot)` runs when a bot starts moving, so a hop lands instead of popping mid-air after a recovery. `Bot` holds no part's keys.
    - The knocked-off lid barely showed. The model's dark seam is gone, so the top is dark and open without its pale tin lid, and the lid flies off spinning (screenshots checked).
    - New tests: the headbutt takes a whole heart, used junk brings both kinds, and each bot keeps its own lid.
    - A committed `__pycache__` is removed and ignored. The copied comments and a dead line in a test are fixed.

### 3.6 The auto-player defends, and the loop with danger

- [x] **Files:** `tests/selfplay/autoplayer.gd`, `tests/selfplay/scenarios/{loop,pacing}.gd`, `data/pacing_targets.tres`.
- [x] **The change:**
  - The auto-player smashes an awake bot near the tank before anything else, then sleeping bots, then junk.
  - The loop runs with danger.
  - The pacing report adds the first game over, if any.
- [x] **Live:** `loop --seed=5 --speed=4` runs 5 game minutes with bots in orders. It passes when:
  - the auto-player keeps the tank from breaking while it plays sensibly;
  - a used-junk order is still paid from fence cash;
  - the frame cost stays in budget.

  A separate `neglect` scenario lets bots wake without defending. It passes when the tank breaks, and game over takes only the coin pile.
- [x] **Perf:** the frame cost over the loop run stays under the baseline plus 4 ms.
- **Built Dec 13, 2026.** Evidence:
  - `loop --seed=5 --speed=4` over 5 game minutes: 6 bots broken, 0 woke, no tank hits and no game over. 9 used-junk orders, 8 paid by the fence. No jams, frame p95 3.40 ms. Seed 1 is alike: 5 bots, 8 of 9 orders paid by the fence.
  - `loop --busy` (the auto-player ignores sleeping bots and only defends once they wake): 6 bots woke and all 6 were smashed before any hit landed. No game over, 8 of 9 orders paid by the fence.
  - `neglect`: two bots left alone break the tank in 9.3 s. Game over takes the 50 coins and keeps the $20 cash, and play resumes with a full tank.
  - `run_all.sh 1`: ALL PASS, with both loops, `neglect` and every earlier scenario.

  Notes:
  - **A finding for the playtest.** A careful player never feels danger. Bots sleep 8 to 14 s, and smashing them asleep pays 6 to 7 times the scrap, so the auto-player breaks every bot before it wakes. Danger only arrives when the player is busy elsewhere, which `--busy` simulates. Whether that is the intended feel is the user's call. Shorter wake times, or deliveries with more bots than one swing can reach, would raise it.
  - The loop's stall check now fails only on a *jam*: the belt stalled while the machine isn't melting. A stall behind a busy machine is a backlog, which the design wants visible. Sleeping-bot payouts (60 to 84 units at once) back the belt up for up to 20 s at the machine's base speed (20 units per 7 s). That is reported as the longest backlog, a pacing number for upgrades.
  - `pacing` records the first game over when there is one.
  - `run_all` options are comma-separated (`loop:--speed=4,--busy`).

**Milestone 3 done when:** `run_all.sh` passes every scenario from milestones 1 to 3, and a reviewer agent has checked the milestone.

## For the user when they return

- The milestone 2 playtest: 10 minutes from a fresh start, noting where it drags.
- How each bot looks and how the danger feels (the review gates of 3.2 and 3.4).
- Whether the pacing targets and the fence rate (0.5) feel right.
- The phone check the rewrite plan places after milestone 3. It needs a device.
