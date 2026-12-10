# Kindle Poker design

An offline Texas Hold'em for KOReader, made to play for fun and to learn to play well. It should feel like a real table on an e-ink screen, with opponents that feel different and a coach that explains each decision with numbers. KOReader has no poker plugin today, and its card games have menu interfaces or opponents with no character.

The reference device is the 2019 Kindle Basic 3, model KT4. It has a 600 × 800 grayscale touch screen at 167 ppi, 512 MB of RAM, firmware 5.18.1 and KOReader 2026.07 with ZenOS. What runs smoothly there runs smoothly on any newer reader.

## Goals

- Play full hands of No-Limit Hold'em against 1 to 5 opponents, at tables of up to 6 players.
- Offer a cash table with rebuys and a tournament with rising blinds.
- Give opponents their own personality and a configurable difficulty. They decide fast and can explain their decisions.
- Include a coach that shows pot odds and equity before you act, and grades each decision by its estimated EV after the hand.
- Save the hand history and the player's statistics, and resume the game exactly where it stopped.
- Keep senior-level code, with a core that is pure, tested and measured.

## Non-goals

- Online play, real money or purchased chips.
- Other variants such as Omaha, Stud or Limit.
- Animations, sound or color. A color screen looks the same as a gray one.
- A bot that plays a computer-solved strategy such as CFR. It is too heavy, works almost only heads-up and does not explain its decisions.

## Anti-goals

The plugin fails, even if it works, when any of these happens.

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

**A** wins because the core can be tested without a Kindle and the table looks like a table. Ink Knight, the installed chess plugin, also draws directly with `ffi/blitbuffer` and controls the screen refresh itself.

## Constraints

- KOReader runs LuaJIT 2.1, with Lua 5.1 semantics. Bit operations use the `bit` library because the Lua 5.3 operators do not exist.
- The plugin is self-contained in `poker.koplugin/` and shares no code with other plugins.
- The core cannot load KOReader modules, and a test checks this.
- The running plugin uses less than 20 MB of memory, so it cannot use the 130 MB lookup tables of other evaluators.

## Architecture

```text
kindle-poker/                        repo
├── poker.koplugin/                  the only thing copied to the Kindle
│   ├── _meta.lua
│   ├── main.lua                     registers the menu entry and opens the app
│   └── poker/
│       ├── core/                    pure Lua
│       │   ├── cards.lua            card = integer 0..51, deck, notation "As", "Td"
│       │   ├── rng.lua              seeded generator (xoshiro128**)
│       │   ├── clock.lua            fake clocks for tests and bots
│       │   ├── util.lua             copy, merge, round, clamp, memo and the rest of the helpers
│       │   ├── evaluator.lua        best hand out of 5 to 7 cards → comparable integer rank
│       │   ├── equity.lua           Monte Carlo with a time budget and opponent ranges
│       │   └── engine/
│       │       ├── state.lua        state of one hand
│       │       ├── actions.lua      legal actions, minimum raise, all-in
│       │       ├── pots.lua         main pot and side pots
│       │       ├── reducer.lua      apply(state, action) → new state + events
│       │       └── session.lua      successive hands, button, blinds, eliminated players
│       ├── modes/                   cash.lua, tournament.lua
│       ├── ai/                      profiles.lua, ranges.lua, decide.lua
│       ├── coach/                   analyze.lua, explain.lua, drills.lua
│       ├── academy/                 dataset.lua, grade.lua, progress.lua, data/
│       ├── stats/                   hand_record.lua, metrics.lua
│       ├── career/                  career rules: state, blinds, staking, tables
│       ├── play/                    driver.lua, game.lua and its parts: settings, hand_history, hall, store
│       ├── ui/                      app.lua, screens/, draw/, refresh.lua
│       ├── platform/                storage.lua, clock.lua, language.lua
│       └── i18n/                    init.lua, locale.lua, es/ and en/
├── spec/                            busted tests
├── tools/                           bot-versus-bot simulator, benchmarks, deploy
└── docs/                            design.md, contracts.md, specs/
```

### Layers and dependencies

Dependencies go one way, so every path in this simplified diagram ends at `core`.

```mermaid
flowchart TD
    ui --> play
    ui --> platform
    platform --> i18n
    i18n --> core
    play --> career
    play --> academy
    academy --> coach
    coach --> ai
    career --> ai
    career --> modes
    career --> stats
    ai --> core
    modes --> core
    stats --> core
```

The table has the exact rules. `spec/architecture_spec.lua` reads the `require` calls of each file and fails if one breaks them.

| Layer | May require | Role |
|---|---|---|
| `core` | nothing | Cards, evaluator, equity and engine |
| `modes`, `ai`, `stats` | `core` | Game modes, opponents and statistics |
| `coach` | `core`, `ai` | Advice and review |
| `academy` | `core`, `coach` | Course and exercises |
| `career` | `core`, `modes`, `ai`, `stats` | Money rules |
| `play` | `core`, `modes`, `ai`, `coach`, `stats`, `career`, `academy` | Connects the engine with the opponents and the career, in pure Lua |
| `i18n` | `core/util` only | Text and number formats |
| `platform` | `i18n` | Storage, clock and language on KOReader |
| `ui` | `academy`, `core`, `ai`, `coach`, `stats`, `career`, `play`, `platform`, `i18n` | Screens |

Inside the plugin, only `ui`, `platform` and `main.lua` load KOReader modules.

### The engine as a reducer

The state of a hand is a data table that nobody changes in place. `reducer.apply(state, action)` validates the action and returns a new state and a list of events such as `posted_blind`, `dealt`, `bet`, `folded`, `street_ended` and `pot_awarded`. An illegal action returns an error and changes nothing.

This gives three things for free.

- The hand history is the saved list of events.
- A hand can be replayed step by step, and the coach reviews it that way.
- The interface receives the events of all opponents that act between two of your turns and draws them in one refresh.

The tests freeze the states with a metatable that fails on any write, so an accidental mutation breaks a test. Production has no metatable and pays no cost.

### Performance

The evaluator, the equity and the bot decisions are the hot path. LuaJIT garbage collection on a 1 GHz processor is the biggest cost. So this code may mutate reused local tables and avoids creating tables inside loops. Each exception to immutability has a comment with the reason.

| Measure | Target on the Mac | Target on the Kindle |
|---|---|---|
| 7-card evaluations per second | ≥ 5 million | ≥ 300,000 |
| Equity for the coach | 150 ms budget | 150 ms, about 3,000 simulations, ±1% error |
| One bot decision | < 5 ms | < 60 ms |
| Player action until it shows on the screen | | < 300 ms |
| Memory of the running plugin | | < 20 MB |

`make bench` runs `tools/bench.lua` and prints the first three rows. The screen rows are measured on the Kindle with a timing log that you turn on in the settings.

## Components

### Cards, generator and evaluator

A card is an integer from 0 to 51, with the rank in the high part and the suit in the low part. The generator is a seeded xoshiro128**, so one seed reproduces all the cards of a session.

The evaluator takes 5, 6 or 7 cards and returns an integer, and a higher number is a better hand. It detects flushes and straights with a 13-bit mask of ranks per suit. It finds pairs, three of a kind and four of a kind by counting each rank. A separate function outside the hot path names the hand, for example "Two pair, aces and eights".

A test lists all 2,598,960 hands of 5 cards and compares the count of each category with the known values. For example, there are 40 straight flushes, 624 four of a kind hands and 1,302,540 high card hands.

### Equity

`equity.estimate(hero, board, opponents, budget_ms)` deals the missing cards at random, evaluates the hands and counts wins and ties. Each opponent can be a random hand or a weighted range. It stops when the budget runs out and returns the equity, the number of simulations and the standard error.

At the measured speed of the evaluator, all possible deals sometimes fit in the budget. Then it goes through all of them because the result is exact. On the river they always fit. The turn against a random hand takes about 91,000 evaluations, so there it depends on the real speed of the Kindle.

The preflop equity of the 169 starting hands against 1 to 5 random opponents is precomputed in `ai/data/preflop_equity.lua` by `tools/gen_preflop.lua`.

### Opponents

A personality is only data. Each profile has a range of hands it plays, raise and bluff frequencies, an aggression factor and a tendency to call. All ten base profiles use the same parameters. Each has a pattern that an attentive player notices in 20 to 50 hands, and the table never shows the profile name.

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

The tilter's mood lives in the session. The `tilt` value of each profile sets how much the mood shows, so it also affects the other profiles a little.

Difficulty is separate from the profile. It controls the noise in the bot's equity reading and whether the bot sizes bets to the pot. It also controls whether the bot estimates the opponent's range or assumes a random hand. An easy shark makes a shark's mistakes and a hard shark makes almost none.

`decide(view, profile, difficulty, rng)` receives only what the bot can see, never the other players' cards. It returns an action with its reason, for example `{ action = "raise", amount = 120, reason = { equity = 0.62, pot_odds = 0.25, line = "value" } }`. The reason stays in the engine log.

Each opponent has a name and a nickname that shows their style, so you can recognize them at the table.

### Coach

The coach works at two moments.

1. **Live**, if you turn it on with a button. Before you act it shows your equity, the pot odds of calling and a recommended action with a short sentence.
2. **Review**, when the hand ends. It marks each of your decisions as good, doubtful or a mistake, with the estimated EV of each alternative in chips and in big blinds.

The EV of calling is `equity × (pot + bet) − (1 − equity) × bet`. The EV of raising adds the chance that the opponent folds, estimated from their profile. The texts show the math with the numbers of the hand, so you learn the idea behind the verdict. The interface never shows why an opponent acted.

### Modes

| Mode | Rules |
|---|---|
| Cash | Fixed blinds and a starting stack of 100 big blinds. You can rebuy when you run out of chips, and new opponents replace the eliminated ones. |
| Tournament | Everyone starts with the same chips and the blinds go up every N hands on a preset structure. The last player standing wins, and you see your finishing place. |

### History and statistics

The history is a ring buffer with the last 500 hands as compact event lists. You can see each hand as a summary or replay it step by step.

The History screen groups the hands by game, so you can see how each visit to a table went without adding up single hands. It lists the latest 40 games with their venue, day, number of hands and money won or lost. A tournament shows the word "Tournament" instead of an amount, because its hands win chips and their sum is not what you take home.

`ui/gateway/summaries.lua` builds the games from the saved hand rows, so nothing extra is stored. Consecutive hands with the same `run_id` and venue form one game, and older hands without a `run_id` also split by day.

| Entry point | Hands listed |
|---|---|
| A game on the History screen | All the hands of that game, so they match its total |
| "All recorded hands" on the History screen | The newest 60 that pass the selected filter |
| "Hands at this table" in the table menu | All the hands of the current game |

The table menu opens the list over the table and the opponents wait until you close it, so you miss no action. Before the first hand ends, the list says that no hands have finished yet.

The statistics come from the history.

- Hands played.
- VPIP, PFR and aggression factor.
- Share of hands that reach showdown.
- Winnings in big blinds per 100 hands.
- Accuracy according to the coach.

### Saving

`platform/storage.lua` uses KOReader's `LuaSettings` and writes to `koreader/settings/poker/`, with separate files for the settings, the current session and the history. The session is saved after each action because the Kindle goes to sleep without warning. The save includes the seed and the position of the generator, so the hand continues exactly as before. Each file has a version number so formats can be migrated.

## Career, characters and academy

### Career

The career is the main mode. You start with a bankroll of USD 200 and choose a table. There are 14 cash tables and 6 tournaments, from a chess club with blinds of USD 0.10/0.25 to private rooms worth thousands of dollars. Each venue has a minimum and maximum buy-in, and casinos take a rake as in real life.

**Bankroll.** It is always saved, and your chips go back to it when you leave a table. All money is stored in whole cents and one chip is one cent, so the engine never handles fractions.

**Stages.** The six career stages are Recreational, Local regular, Professional, International, High stakes and Elite. Your peak bankroll sets your stage and the home screen shows the bankroll the next one needs.

**Access.** A venue opens with bankroll, and the higher ones also ask for reputation. A private game opens only when one of its regulars with at least 150 hands against you invites you.

**Reputation.** You earn whole points in these ways, and winning a tournament also gives a trophy. In the table, `stage` is the number of the venue's stage, from 1 for Recreational to 6 for Elite.

| Achievement | Points |
|---|---|
| Win a tournament | 10 × `stage` |
| Reach a tournament's final table | 4 × `stage` |
| Get paid in a tournament | 2 × `stage` |
| Finish a cash session of 10 hands or more ahead | 1 × `stage` |
| Win 50 big blinds or more in one pot | 1 |

**Calendar.** Each table session moves the calendar one day, and the home screen has "Rest a day". Each tournament runs on one day of the week, and a closed tournament says when it opens.

**Tournaments.** You play at a table of six with the real engine, and a cheap statistical model runs the rest of the field.

- On each hand, every other table loses at most one player. The chance grows with the blinds relative to the average stack.
- While players are waiting, tournament characters with a near-average stack fill the free seats. The last six form the final table.
- The blinds go up every six hands until the final table has about 15 big blinds per player.
- It pays floor(15% of the field) places on a descending curve that adds up to the exact prize pool. The last paid place wins more than the entry.
- Leaving in the middle loses the entry, so the game asks you to confirm.

**Career end.** The career ends when the bankroll does not cover the cheapest buy-in and nobody offers to back you. A summary shows your peak bankroll, hands played, biggest pot and the opponents that busted you. Then you start a new career and the finished one goes to a hall of fame.

**Staking.** If you go broke with enough reputation, an acquaintance with more than 30 hands against you can offer to back you. They pay a tournament entry for half of the prize. You accept or decline. Declining or finishing without a prize ends the career. There is no other offer for 14 days.

### Characters

Each of the 100 characters has a name, a nickname, an age, a place of origin, a two-line biography and a way of playing. The way of playing is a base profile with its own adjustments, so two aggressive characters play differently. Each character visits the venues that fit their bankroll. The first time you sit with one, the Players screen unlocks them and shows your record against them.

### Academy

The academy teaches someone who has never played. Each exercise draws the cards and the table, and you answer by tapping an option, some cards or a seat. The screen then marks the right cards and explains the mistake. You can try again or see the solution, and only the first attempt counts.

The exercises are generated on the Mac and stored in `poker/academy/data/`, except for pot odds, preflop opening and equity. The Kindle generates those three with the coach drills. Each skill has a rating that moves with the level of the exercise and picks the level of the next one. A missed stored exercise comes back the next day, then after 3 and 7 days each time you solve it, and then leaves the queue. Each module is a series of lessons. After you read them all, a 10-exercise exam opens and you pass it with 80%.

The [academy design](specs/2026-12-10-academy-design.md) has the data format.

## Interface

### Table screen

The table is in portrait with up to 6 seats.

```text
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

Cards are drawn large, with the rank and the suit symbol. To tell suits apart without color, hearts and diamonds are outlined and spades and clubs are filled. "Raise" opens a bar with a fine adjustment and the quick sizes 1/2 pot, 2/3 pot, pot and all-in.

### Screen refresh

- Your action and the opponent actions after it are drawn in one fast partial refresh.
- A full refresh at the end of each hand clears the ghosts of earlier images.
- The opponents "think" for 300 to 600 ms. The pause computes nothing, only sets the pace and can be turned off.

### Screens

The main screens are home, the table, the hand review, the history, the statistics and the academy.

### Language

The interface is in neutral Spanish and in English.

- The `language` preference is `auto`, `es` or `en`, and `auto` follows the KOReader language.
- A player who already had hands before the preference existed stays in Spanish.
- Changing the language in Settings reopens the home screen. No screen mixes the two languages.
- `i18n/locale.lua` formats numbers, with a period for thousands in Spanish and a comma in English.
- The coach and its drills return tagged values such as `{ chips = 1250 }` or `{ pct = 0.62 }`, and `i18n` formats them when it builds the text.
- Poker terms such as "flop", "river" or "all-in" stay as players say them.

### User experience

The interface has to look designed for this Kindle, never mass-produced. You can check each rule by looking at the screen.

- **You play a hand with your thumb.** Every action button is at least 9 mm tall, about 60 pixels on this Kindle. The main buttons are at the bottom, where the thumb reaches.
- **The hierarchy reads at a glance.** Your hand and the button for the action you face are the biggest. Then come the pot and the community cards, and the opponents are smaller. The table uses at most three font sizes.
- **White space does the work.** There are no boxes around everything, shadows, gradients or decorative icons. Lines only separate areas that the eye could confuse.
- **Each number has a single form.** Chips read "1,240" with a thousands separator and never "1.2k". Only the coach review shows percentages with decimals.
- **The text is short and concrete.** A button says what it does with the figure, such as "Call 60". Coach messages spell out the math, for example "You need to win 22% to call and you win 68%". No text says "Excellent play!" or uses exclamation marks.
- **What just happened stays in view.** Each opponent's last action stays next to their seat until the next street, so nobody misses a raise.
- **Nothing is lost to one tap.** Only going all-in and folding when you can check for free ask for confirmation.
- **The secondary screens are calm.** History and statistics are plain KOReader lists without charts, because e-ink shows them badly. The only exception is a line of cumulative winnings in the statistics.
- **It is tested on the device.** Each screen should be reviewed on a real Kindle before it counts as done. The academy screens have only been checked in SVG previews and specs so far.

## Quality

- Tests cover only what can break silently. That means the evaluator against the full enumeration, the engine, the side pots, the career and saving. There are no coverage targets and no tests that repeat the implementation.
- `make check` runs luacheck, the architecture test and busted.
- Property tests run thousands of random hands through the engine. Chips are conserved, every applied action is legal, every hand ends and the pot paid out equals the pot bet.
- `tools/simulate.lua` plays 100,000 hands between bots without an interface. It finds bugs and calibrates the profiles, because each profile has to show a VPIP and a PFR inside its target range.
- The code follows the user's style rules, adapted to Lua. Functions have 20 lines or fewer, constants are named, returns are early and modules export a local table with no globals. Comments only explain why.
- `make deploy` copies `poker.koplugin/` to the Kindle over KOReader's SSH, with the same key that `kindle-tools` uses, and restarts KOReader.

## Build order

1. **Trial.** A short throwaway test on the real Kindle measures the evaluator speed with KOReader's LuaJIT. It also draws a static table and tries a fast and a full refresh. It checks the suit symbols and the button size, and it confirms that ZenOS shows a single entry. The performance targets here are adjusted with those measurements.
2. **Foundation.** `cards`, `rng`, the shape of the state and the list of events.
3. **Five parallel tracks**, each with its own tests.
    1. Evaluator and equity.
    2. Engine, pots, session and modes.
    3. Opponents, using test data until the engine is ready.
    4. Coach, history and statistics.
    5. Interface, drawing sample states until it connects to the engine.

A different subagent builds each track in its own worktree, against the [module contracts](contracts.md) and never against another track's code. Each track merges as soon as it passes its tests and the bot-versus-bot simulator. At the end the simulator calibrates the profiles and the plugin is tested on the Kindle.

## Builder decisions

The builder decides these, within the performance targets and the layer rules.

- The exact algorithm of the evaluator.
- The numbers of each profile, calibrated with the simulator.
- The blind structure of the tournament.
- The typography and exact measurements of the table.
- The names of the opponents.
