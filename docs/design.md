# Kindle Poker design

An offline Texas Hold'em for KOReader, made to play for fun and to learn to play well. Today there is no poker plugin for KOReader, and the card games that exist have menu interfaces or opponents with no character. This plugin wants to feel like a real table on an e-ink screen, with opponents that feel different and a coach that explains each decision with numbers.

The reference device is the 2019 Kindle Basic 3, model KT4. It has a 600 × 800 grayscale touch screen at 167 ppi, 512 MB of RAM, firmware 5.18.1 and KOReader 2026.07 with ZenOS. What runs smoothly there runs smoothly on any newer reader.

## Goals

- Play full hands of No-Limit Hold'em against 1 to 5 opponents, at tables of up to 6 players.
- Offer two modes, a cash table with rebuys and a tournament with rising blind levels.
- Have opponents with their own personality and a configurable difficulty, that decide fast and can explain their decisions.
- Include a coach that shows pot odds and equity before you act, and grades each decision with its estimated EV after the hand.
- Save the hand history and the player's statistics, and resume the game exactly where it stopped.
- Keep senior-level code, with a core that is pure, tested and measured.

## Non-goals

- Online play, real money or purchased chips.
- Other variants such as Omaha, Stud or Limit.
- Animations, sound or color. A color screen looks the same as a gray one.
- A bot that plays a computer-solved strategy such as CFR. It is too heavy, it works almost only for heads-up play and it does not explain its decisions.

## Anti-goals

The plugin fails, even if it works, when any of these things happens.

- A player action takes more than half a second to show on the screen.
- The screen flashes on every move or fills up with ghosts of earlier images.
- The opponents all feel the same or make absurd plays that a beginner can spot.
- The coach gives advice that contradicts the math.
- A hand is lost because the Kindle went to sleep.
- The plugin shows up in ZenOS as several entries or depends on folders shared with other plugins.

## Approaches considered

| Approach | Benefit | Cost |
|---|---|---|
| **A. Pure Lua core plus a hand-drawn interface** | The core is tested on the Mac with thousands of hands, and core and interface are built in parallel. The table looks like a table. | Drawing by hand is more work than using widgets. |
| B. Interface with standard KOReader widgets | It is faster to build. | It looks like a settings menu. |
| C. A C program for equity | It runs faster. | It has to be compiled for ARM and maintained, and LuaJIT is already fast enough. |

The user chose **A**. Ink Knight, the installed chess plugin, uses the same model of direct drawing with `ffi/blitbuffer` and explicit control of the screen refresh.

## Constraints

- KOReader runs LuaJIT 2.1, with Lua 5.1 semantics. Bit operations use the `bit` library, because the Lua 5.3 operators do not exist.
- The plugin is self-contained in `poker.koplugin/` and shares no code with other plugins.
- The core cannot load KOReader modules. A test checks this.
- The total memory of the running plugin stays under 20 MB. So it does not use the 130 MB lookup tables that other evaluators use.

## Architecture

```
kindle-poker/                        repo
├── poker.koplugin/                  the only thing copied to the Kindle
│   ├── _meta.lua
│   ├── main.lua                     registers the menu entry and opens the app
│   ├── core/                        pure Lua
│   │   ├── cards.lua                card = integer 0..51, deck, notation "As", "Td"
│   │   ├── rng.lua                  seeded generator (xoshiro128**)
│   │   ├── clock.lua                fake clocks for tests and bots
│   │   ├── util.lua                 copy, merge, round, clamp, memo and the rest of the helpers
│   │   ├── evaluator.lua            best hand out of 5 to 7 cards → comparable integer rank
│   │   ├── equity.lua               Monte Carlo with a time budget and opponent ranges
│   │   └── engine/
│   │       ├── state.lua            state of one hand
│   │       ├── actions.lua          legal actions, minimum raise, all-in
│   │       ├── pots.lua             main pot and side pots
│   │       ├── reducer.lua          apply(state, action) → new state + events
│   │       └── session.lua          successive hands, button, blinds, eliminated players
│   ├── modes/                       cash.lua, tournament.lua
│   ├── ai/                          profiles.lua, ranges.lua, decide.lua
│   ├── coach/                       analyze.lua, explain.lua, drills.lua
│   ├── academy/                     dataset.lua, grade.lua, progress.lua, data/
│   ├── stats/                       history.lua, metrics.lua
│   ├── career/                      career rules: state, blinds, staking, tables
│   ├── play/                        driver.lua, game.lua and its parts: settings, hand_history, hall, store
│   ├── ui/                          app.lua, screens/, draw/, refresh.lua
│   ├── platform/                    storage.lua, clock.lua, language.lua
│   └── i18n/                        init.lua, locale.lua, es/ and en/
├── spec/                            busted tests
├── tools/                           bot-versus-bot simulator, benchmarks, deploy
└── docs/                            design.md, contracts.md, specs/
```

### Layers and dependencies

Dependencies go in one direction only.

```
ui ──► play ──► career ──► modes, ai, stats ──► core
ui ──► platform ──► i18n
```

`core` depends on nothing. `modes`, `ai` and `stats` depend only on `core`, and `coach` depends on `core` and `ai`. `academy` depends on `core` and `coach`. `career` holds the money rules and uses `core`, `modes`, `ai` and `stats`. `play` connects the engine with the opponents and the career, and it is pure Lua. `i18n` depends on nothing and `platform` depends only on `i18n`. Only `ui` and `platform` load KOReader modules. `spec/architecture_spec.lua` reads the `require` calls of each file and fails if any of them breaks these rules.

### The engine as a reducer

The state of a hand is a data table that nobody changes in place. `reducer.apply(state, action)` validates the action and returns a new state and a list of events such as `posted_blind`, `dealt`, `bet`, `folded`, `street_ended` and `pot_awarded`. An illegal action returns an error and changes nothing.

This shape gives three things at no extra cost. The hand history is the saved list of events. A hand can be replayed step by step, and the coach walks through it that way. The interface receives the events of all the opponents that act between two turns of the player and draws them in a single refresh.

The tests freeze the states with a metatable that fails on any write, so an accidental mutation breaks a test. In production there is no metatable and no cost.

### Performance

The evaluator, the equity and the bot decisions are the hot path. There the code may mutate reused local tables and avoid creating tables inside loops, because LuaJIT garbage collection on a 1 GHz processor is the biggest cost. Each exception to immutability has a comment with the reason.

| Measure | Target on the Mac | Target on the Kindle |
|---|---|---|
| 7-card evaluations per second | ≥ 5 million | ≥ 300,000 |
| Equity for the coach | 150 ms budget | 150 ms, about 3,000 simulations, ±1% error |
| One bot decision | < 5 ms | < 60 ms |
| Player action until it shows on the screen | | < 300 ms |
| Memory of the running plugin | | < 20 MB |

`tools/bench.lua` measures the first three rows and `make bench` prints them. The screen rows are measured on the Kindle with a timing log that you turn on in the settings.

## Components

### Cards, generator and evaluator

A card is an integer from 0 to 51, with the rank in the high part and the suit in the low part. The generator is a seeded xoshiro128**, so one seed reproduces all the cards of a session.

The evaluator takes 5, 6 or 7 cards and returns an integer, where a higher number is a better hand. It uses bit masks of 13 ranks per suit to detect flushes and straights, and counts per rank for pairs, three of a kind and four of a kind. A separate function outside the hot path names the hand ("Two pair, aces and eights").

The evaluator is validated by listing all 2,598,960 hands of 5 cards and comparing the count of each category with the known values, for example 40 straight flushes, 624 hands with four of a kind and 1,302,540 high card hands.

### Equity

`equity.estimate(hero, board, opponents, budget_ms)` deals the missing cards at random, evaluates and counts wins and ties. Each opponent can be a random hand or a weighted range. It stops when the budget runs out and returns the equity, the number of simulations and the standard error. Sometimes all the possible deals fit in the budget at the measured speed of the evaluator. Then it goes through all of them instead of simulating, because the result is exact. On the river they always fit. On the turn against a random hand there are about 91,000 evaluations, so it depends on the real speed of the Kindle.

The preflop equity of the 169 starting hands against 1 to 5 random opponents is precomputed in `ai/data/preflop_equity.lua`, generated by `tools/gen_preflop.lua`.

### Opponents

A personality is a set of data, with no code of its own. Each profile has a range of hands it plays, raise and bluff frequencies, an aggression factor and a tendency to call. There are ten base profiles, all from the same parameter model. Each one has a pattern that an attentive player notices in 20 to 50 hands, and the interface never shows the profile name at the table.

| Profile | VPIP / PFR | How to read it |
|---|---|---|
| Rock | 12 / 9 | Plays very few hands and almost never bluffs. |
| Shark (TAG) | 22 / 18 | Plays few hands and plays them hard. |
| Wild (LAG) | 34 / 26 | Plays many hands and pushes with raises. |
| Calling station | 45 / 8 | Calls almost everything and almost never raises, and sometimes just calls the blind. |
| Maniac | 60 / 40 | Raises with anything. |
| Nit | 8 / 6 | Only enters with premium hands and folds to any pressure unless the hand is very strong. |
| Whale | 55 / 6 | Calls the blind with almost anything, calls too much and now and then fires a huge bet with nothing. |
| Trapper | 20 / 12 | Checks strong hands on the flop and turn and then raises or bets big on the river, so late aggression means strength. |
| Tilter | 22 / 18 | Plays like a TAG until losing a big pot, and then turns loose and aggressive for about 16 hands. |
| Pro | 24 / 20 | Always estimates the opponents' ranges, mixes bluffs and sizes, raises more from position and adjusts to what happens at the table. |

The tilter's mood lives in the session. The `tilt` value of each profile says how much the mood shows in it, so it also affects the other profiles a little.

Difficulty is separate from the profile. It controls how much noise there is in the equity reading, whether the bot estimates the opponent's range or treats it as a random hand, and whether it sizes its bets to the pot. An easy shark makes a shark's mistakes, and a hard shark makes almost none.

`decide(view, profile, difficulty, rng)` receives only what the bot can see, never the other players' cards, and returns an action with its reason, for example `{ action = "raise", amount = 120, reason = { equity = 0.62, pot_odds = 0.25, line = "value" } }`. The reason stays in the engine log.

The opponents have names and a nickname that shows their style, so you can recognize them at the table.

### Coach

The coach works at two moments.

1. **Live**, which is optional and turned on with a button. Before you act it shows your equity, the pot odds of calling and the action it recommends with a short sentence.
2. **Review** when the hand ends. It goes through your decisions and marks each one as good, doubtful or a mistake, with the estimated EV of each alternative in chips and in big blinds.

The EV of calling is computed as `equity × (pot + bet) − (1 − equity) × bet`. The EV of raising adds the chance that the opponent folds, estimated from their profile. The texts explain the math with the numbers of the hand, so the player learns the idea behind the verdict.

The interface does not show the reason behind an opponent's action.

### Modes

**Cash.** The blinds are fixed and you start with 100 big blinds. If you run out of chips you can rebuy, and eliminated opponents are replaced by others.

**Tournament.** Everyone starts with the same chips and the blinds go up every N hands following a preset structure. The last player standing wins, and at the end you see your finishing place.

### History and statistics

The history keeps the last 500 hands as compact event lists, in a ring buffer. You can see each hand as a summary or replay it step by step.

The statistics are computed from the history. They include hands played, VPIP, PFR, aggression factor, share of hands that reach showdown, winnings in big blinds per 100 hands and accuracy according to the coach.

### Saving

`platform/storage.lua` uses KOReader's `LuaSettings` and writes to `koreader/settings/poker/`, with one file for the settings, one for the current session and one for the history. The session is saved after each action, because the Kindle goes to sleep without warning. The saved state includes the seed and the position of the generator, so when you come back the hand continues exactly as before. Each file has a version number so formats can be migrated.

## Career, characters and academy

### Career

The career is the main mode. You start with a bankroll of USD 200 and choose which table to sit at. There are 14 cash tables and 6 tournaments, from a chess club with blinds of USD 0.10/0.25 to private rooms worth thousands of dollars. Each venue has a minimum and maximum buy-in, and casinos take a rake as in real life.

The bankroll is always saved. When you leave a table, your chips go back to the bankroll. If the bankroll does not cover the cheapest buy-in, the career ends, unless someone offers to back you. You see a summary with your peak bankroll, the hands played, the biggest pot and the opponents that busted you, and you start a new career. Finished careers go to a hall of fame.

The career has six categories in order, Recreational, Local regular, Professional, International, High stakes and Elite. Your category comes from your peak bankroll, and the home screen says what bankroll the next one needs. A venue opens with bankroll, and the higher ones also ask for reputation. Private games open only with an invitation from a regular who plays there and has played at least 150 hands with you.

Reputation is counted in whole points. You earn them when you cash in a tournament (2 per category), reach its final table (4) or win it (10), when you finish a cash session ahead and when you win pots of 50 big blinds or more. Winning a tournament gives a trophy.

Each table session moves the calendar one day, and the home screen has "Rest a day". Each tournament runs on only one day of the week, so a closed tournament says when it opens.

In a tournament you play at a table of six with the real engine. The rest of the field is a cheap statistical model. On each hand, each other table loses at most one player, with a chance that grows with the size of the blinds relative to the average stack. While players are still waiting, free seats are filled with tournament characters that have a stack close to the average, and the last six form the final table. The blinds go up every six hands until the final table has about 15 big blinds per player. The tournament pays floor(15% of the field) places with a descending curve that adds up to the exact prize pool, and the last paid place wins more than the entry. Leaving in the middle of a tournament loses the entry and asks for confirmation.

When your bankroll is below the cheapest buy-in and your reputation is high enough, an acquaintance with more than 30 hands with you can pay a tournament entry in exchange for half of the prize. You accept or decline. Declining, or finishing without a prize, ends the career, and there is no other offer for 14 days.

All money is stored in whole cents, and one chip equals one cent, so the engine never handles fractions.

### Characters

There are 100 characters, each with a name, a nickname, an age, a place of origin, a two-line biography and a way of playing. That way of playing is a base profile with its own adjustments, so two aggressive characters do not play the same. Each character visits certain venues according to their bankroll, and you run into them there. The first time you sit with one, they are unlocked in the Players screen, with your record against them.

### Academy

It teaches someone who has never played, starting from zero. Each exercise draws the whole situation, with the cards and the table, and you answer by tapping an option, some cards or a seat. When you answer, the right cards are marked and the mistake is explained. You can try again or see the solution, and the exercise counts only once, on the first attempt.

The exercises are generated on the Mac and stored in `poker/academy/data/`. Three skills are generated on the Kindle with the coach drills (pot odds, preflop opening and equity). Each skill has a rating that goes up or down with the level of the exercise and picks the level of the next one. A missed exercise from the stored set comes back the next day, and each time you solve it, it takes longer to come back (3 and 7 days) until it leaves the queue. The modules are lessons in order, and when you have read all of them a 10-exercise exam opens that you pass with 80%.

The details of the data format are in `docs/specs/2026-12-10-academy-design.md`.

## Interface

### Table screen

The table uses the Kindle in portrait, with up to 6 seats.

```
┌──────────────────────────────┐
│ Hand 24 · Blinds 10/20  ⏸ ☰ │
├──────────────────────────────┤
│   Rocío(Rock)  Tomás(Wild)    │
│    1,240  ✓     980  +60      │
│                               │
│ Lucas(TAG)           Ana(Call)│
│  2,100 fold          760  ··· │
│                               │
│     [A♠][K♦][7♣][  ][  ]      │
│         Pot 340               │
│                               │
│         Mario(Maniac)         │
│           1,500  BTN          │
├──────────────────────────────┤
│ You  [Q♥][Q♣]   1,180         │
│ Equity 68% · Pot odds 22%     │  only with the coach
├──────────────────────────────┤
│  FOLD    CALL 60    RAISE ▸   │
└──────────────────────────────┘
```

The cards are drawn large, with the rank and the suit symbol. To tell suits apart without color, hearts and diamonds use an outlined symbol, and spades and clubs a filled one. "Raise" opens a bar with quick sizes (1/2 pot, 2/3 pot, pot, all-in) and a fine adjustment.

### Screen refresh

- A player action and the opponent actions that follow it are drawn in a single fast partial refresh.
- At the end of each hand there is a full refresh, which clears the ghosts of earlier images.
- The opponents "think" with a pause of 300 to 600 ms, which computes nothing and only sets the pace. You can turn it off.

### Screens

The main screens are home, the table, the hand review, the history, the statistics and the academy.

### Language

The interface is in neutral Spanish and in English. The `language` preference is `auto`, `es` or `en`, and `auto` follows the KOReader language. A player who already had hands before the preference existed stays in Spanish. Changing the language in Settings reopens the home screen, and no screen mixes the two. Numbers are formatted in `i18n/locale.lua`, with a period for thousands in Spanish and a comma in English. The coach and its drills do not format numbers. They return them as tagged values, for example `{ chips = 1250 }` or `{ pct = 0.62 }`, and `i18n` formats them when it builds the text. Poker terms keep their usual form when players use it, such as "flop", "river" or "all-in".

### User experience

The interface has to look designed for this Kindle, never mass-produced. You can check each rule in this list by looking at the screen.

- **You play a hand with your thumb.** Every action button is at least 9 mm tall, about 60 pixels on this Kindle. The main action buttons are at the bottom, where the thumb reaches.
- **The hierarchy reads at a glance.** The biggest things are your hand and the button for the action you face. Then come the pot and the community cards. The opponents are smaller. The table uses no more than three font sizes.
- **White space does the work.** There are no boxes around everything, no shadows, no gradients and no decorative icons. Lines appear only to separate areas that the eye could confuse.
- **Each number has a single form.** Chips are shown with a thousands separator, "1,240", and never as "1.2k". Percentages have no decimals, except in the coach review.
- **The text is short and concrete.** A button says what it does with the figure, such as "Call 60". The coach messages spell out the math of the hand, for example "You need to win 22% to call and you win 68%". No text says "Excellent play!" or uses exclamation marks.
- **What just happened is always in view.** The last action of each opponent stays written next to their seat until the next street, so nobody misses a raise because the screen changed.
- **Nothing is lost to one tap.** Folding when you can check for free asks for confirmation, and so does going all-in. No other action asks for it.
- **The secondary screens are calm.** The history and the statistics use plain KOReader lists with readable text, without charts that e-ink shows badly. The only exception is a line of cumulative winnings in the statistics.
- **It is tested on the device.** The goal is to review each screen on a real Kindle before it counts as done. The academy screens have only been checked in SVG previews and specs so far.

## Quality

- The tests cover what can break silently and nothing else. That is the evaluator against the full enumeration, the engine with property tests, the side pots, the career and saving. There are no coverage targets and no tests that repeat the implementation.
- `make check` runs luacheck, the architecture test and busted.
- There are property tests on the engine, with thousands of random hands. The total chips are conserved, every applied action is legal, every hand ends, and the pot paid out equals the pot bet.
- `tools/simulate.lua` plays 100,000 hands of bots against bots without an interface. It serves to find bugs and to calibrate the profiles, because each profile has to show a VPIP and a PFR inside its target range.
- The code style follows the user's rules, adapted to Lua. Functions of 20 lines or less, named constants, early returns, modules that export a local table and no globals. Comments only explain why something is the way it is.
- `make deploy` copies `poker.koplugin/` to the Kindle over KOReader's SSH, with the same key that `kindle-tools` uses, and restarts KOReader.

## Build order

Before the foundation there is a short trial on the real Kindle, which is thrown away afterwards. It measures the speed of the evaluator with KOReader's LuaJIT, draws a static table, tries a fast refresh and a full one, checks the suit symbols and the button size, and confirms that ZenOS shows a single entry. The performance targets in this document are adjusted with those measurements.


The signatures, data shapes and guarantees of each module are in `docs/contracts.md`. A different subagent builds each track, in its own worktree. It builds against those contracts and never against the code of another track.

First comes a short shared foundation, with `cards`, `rng`, the shape of the state and the list of events. Then five tracks move in parallel, each with its own tests.

1. Evaluator and equity.
2. Engine, pots, session and modes.
3. Opponents, which work against the engine with test data until the engine is ready.
4. Coach, history and statistics.
5. Interface, which draws the table with sample states until it connects to the engine.

Each track is merged as soon as it passes its tests and the bot-versus-bot simulator, without waiting for the others. At the end the profiles are calibrated with the simulator and the plugin is tested on the Kindle.

## Builder decisions

The design leaves these decisions to whoever builds it, as long as they respect the performance targets and the layer rules.

- The exact algorithm of the evaluator.
- The numbers of each profile, which are calibrated with the simulator.
- The blind structure of the tournament.
- The typography and exact measurements of the table.
- The names of the opponents.
