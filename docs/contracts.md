# Module contracts

Each work lane builds against these contracts and never against the code of another lane. If a lane needs to change a contract, agree on the change in this file first and then write the code. The types in this file use LuaLS notation (`---@class`, `---@param`).

## Conventions

- Every module lives in `poker.koplugin/poker/` and loads with the prefix, for example `require("poker/core/cards")`. KOReader adds the plugin folder to `package.path`, and the prefix prevents clashes with KOReader modules. On the Mac, `.busted` adds `poker.koplugin/?.lua`.
- `Rng` also accepts colon calls, `r:next_int(n)`.
- A module returns a local table and defines no globals.
- Functions that can fail because of user data return `nil, err`, where `err` is a table `{ code = "...", detail = ... }`. Programming errors use `error()`.
- Chip amounts are integers. There are never fractions of a chip.
- Seats are numbered from 1 to 6. The human player always takes seat 1.
- The streets are `"preflop"`, `"flop"`, `"turn"`, `"river"` and `"showdown"`.
- Nobody modifies the tables that the core returns. The tests check this with `spec/support/freeze.lua`.

## core/cards.lua

```lua
---@alias Card integer   -- 0..51, rank = math.floor(card / 4) (0 = 2 ... 12 = A), suit = card % 4 (0 = c, 1 = d, 2 = h, 3 = s)
-- LuaJIT is Lua 5.1, so the // operator does not exist

cards.parse(text)            --> Card | nil, err      "As", "Td", "7c"
cards.format(card)           --> string               "As"
cards.rank(card)             --> integer 0..12
cards.suit(card)             --> integer 0..3
cards.deck()                 --> Card[]               52 cards in order
cards.shuffle(deck, rng)     --> Card[]               shuffled copy, Fisher-Yates
cards.parse_list(text)       --> Card[] | nil, err    "As Kd 7c"
```

## core/rng.lua

```lua
---@class Rng
rng.new(seed)                --> Rng
rng.derive(seed, label)      --> Rng                  independent generator for each label
rng.next_int(r, n)           --> integer 1..n, uniform with no bias; n goes from 1 to 2^32 and outside that range it throws an error
rng.next_float(r)            --> number [0, 1)
rng.snapshot(r)              --> RngState             serializable table
rng.restore(snapshot)        --> Rng
```

The generator is xoshiro128** on top of the `bit` library. The same seed produces the same sequence on the Mac and on the Kindle.

## core/evaluator.lua

```lua
evaluator.evaluate(cards)    --> integer              5, 6 or 7 cards, higher is better
evaluator.evaluate7(c1, c2, c3, c4, c5, c6, c7) --> integer   hot path, no tables
evaluator.category(value)    --> HandCategory
```

## core/hand_description.lua

```lua
hand_description.describe(cards)                  --> { category = HandCategory, best = Card[5], key = string, params }
hand_description.render(description, translate)   --> string
```

`HandCategory` is one of `"high_card"`, `"pair"`, `"two_pair"`, `"trips"`, `"straight"`, `"flush"`, `"full_house"`, `"quads"` and `"straight_flush"`. `key` is a translation key, for example `"hand.two_pair"`, with its rank parameters.

## core/equity.lua

```lua
---@class Range           -- { [hand_index] = weight }, hand_index 1..1326, see core/combos.lua
---@class EquityResult
---@field equity number    -- wins + split ties, 0..1
---@field win number
---@field tie number
---@field samples integer
---@field stderr number
---@field exact boolean

equity.estimate({
  hero = Card[2],
  board = Card[0..5],
  opponents = (Range | "random")[],
  dead = Card[]?,
  budget_ms = integer,
  rng = Rng,
  clock = Clock,
}) --> EquityResult
```

In production, `platform/clock.lua` provides the injected `Clock`. `core/clock.lua` provides the fake clocks for the tests, the tools and the equity drill. `clock.stepping(step_ms?)` advances on every read and `clock.frozen(at_ms?)` does not move. The core never reads the time on its own.

## core/engine

```lua
---@class TableConfig
---@field seats integer             -- 2..6
---@field small_blind integer
---@field big_blind integer
---@field ante integer

---@class Player
---@field seat integer
---@field stack integer
---@field hole Card[]?              -- nil for a player with no cards
---@field status "active"|"folded"|"all_in"|"out"
---@field committed integer         -- bet on this street
---@field total_committed integer   -- bet in the hand

---@class HandState
---@field config TableConfig
---@field hand_number integer
---@field button integer
---@field street Street
---@field board Card[]
---@field deck Card[]               -- remaining cards, in order
---@field players Player[]
---@field to_act integer?           -- nil when the hand is over
---@field current_bet integer
---@field min_raise integer
---@field pots Pot[]
---@field log Event[]

---@class Action
---@field type "fold"|"check"|"call"|"bet"|"raise"|"all_in"
---@field amount integer?           -- total bet on the street, for bet and raise

---@class SeatStack
---@field seat integer
---@field stack integer             -- absent seats are not listed

state.new_hand(config, seat_stacks, button, deck, hand_number) --> HandState, Event[]
actions.legal(state)         --> LegalActions
reducer.apply(state, seat, action) --> HandState, Event[] | nil, err
reducer.is_over(state)       --> boolean
pots.build(players)          --> Pot[]          { amount, eligible = integer[] }
```

`LegalActions` has this shape. Every amount is the total bet on the street, never the added chips.

```lua
---@class LegalActions
---@field fold boolean
---@field check boolean
---@field call integer?             -- total to call
---@field bet { min: integer, max: integer }?
---@field raise { min: integer, max: integer }?
---@field all_in integer?           -- total when going all in, present if the player can raise or their chips do not exceed the current bet
```

An all-in for less than a full minimum raise does not reopen the betting for players who already acted, as the standard TDA rule says. If `all_in` equals `bet.max` or `raise.max`, both forms are valid and produce the same state.

`Event` is a table with `type` and its data. These are the types.

| type | data |
|---|---|
| `hand_started` | `hand_number`, `button`, `stacks`, `config` |
| `blind_posted` | `seat`, `amount`, `kind` (`"small"`, `"big"`, `"ante"`) |
| `hole_dealt` | `seat`, `cards`. The log keeps all the cards, and `view.for_seat` filters out those of other players. |
| `acted` | `seat`, `action`, `to` (total on the street), `added` (chips put in now), `stack_after`, `reason` (optional, bots only) |
| `street_dealt` | `street`, `cards` |
| `shown` | `seat`, `cards`, `hand_value` |
| `uncalled_returned` | `seat`, `amount`. The part of a bet that nobody called goes back before the pot is paid out. |
| `rake_taken` | `amount` |
| `pot_awarded` | `pot_index`, `amount`, `winners`, `shares` |
| `hand_ended` | `stacks` |

Property tests check the engine guarantees. The total number of chips never changes. `reducer.apply` rejects every action that is not in `actions.legal`. Every hand ends after a finite number of actions. The sum of `pot_awarded` and `rake_taken` equals the sum of all bets, not counting what `uncalled_returned` gave back.

## core/engine/session.lua and modes/

```lua
---@class SeatInfo
---@field seat integer
---@field name string
---@field profile_id string?        -- nil for the human
---@field character_id string?      -- nil for the human
---@field difficulty "easy"|"normal"|"hard"?

---@class ModeConfig
---@field kind "cash"|"tournament"
---@field seats integer             -- 2..6
---@field starting_stack integer
---@field levels { small_blind, big_blind, ante, hands }[]   -- cash has a single level; the last level of a tournament has hands = 0
---@field rake { percent: number, cap: integer }?   -- casino cash only

session.new(mode_config, roster, seed) --> Session
session.start_hand(s)        --> Session, HandState, Event[]
session.finish_hand(s, state, opts?) --> Session, Event[]   opts.elsewhere = players still alive at other tables
session.seat(s, seat_info, stack) --> Session, Event[]   seats a player in a free seat
session.roster(s)            --> SeatInfo[]      the taken seats, in order
session.HUMAN_SEAT           --> 1
session.current_hand(s)      --> HandState?
session.with_hand(s, state)  --> Session          stores the hand in progress inside the session
session.mood(s, seat)        --> number           heat of the seat from 0 to 1, which the driver reads
session.snapshot(s)          --> table            includes the hand in progress, the roster, the generators and the moods
session.restore(t)           --> Session | nil, err

modes.cash.config(opts)      --> ModeConfig | nil, err   requires seats, small_blind, big_blind and starting_stack; ante defaults to 0
modes.tournament.config(opts) --> ModeConfig | nil, err  requires seats, starting_stack and levels
```

In a tournament with a field, `opts.elsewhere` counts the players still at other tables. Placements include that number, and the last player at the table does not win while `elsewhere` is greater than zero. The engine opens the seat of each eliminated opponent and `play/field_table.lua` fills it from the field.

Seats keep their number for the whole session. The seat of an eliminated human stays with status `"out"`. The seat of an eliminated opponent becomes `"open"`, `finish_hand` emits `seat_opened` and the code that runs the table seats a new character with `session.seat`. The engine does not know the character library. At a table with fewer than 6 seats, seats go from 1 to `seats`.

These are the session events that `finish_hand` and `seat` return.

| type | data |
|---|---|
| `eliminated` | `seat`, `placement` (in a tournament) |
| `seat_opened` | `seat` |
| `seated` | `seat`, `seat_info`, `stack` |
| `level_up` | `level`, `small_blind`, `big_blind`, `ante` |
| `game_over` | `placement` of the human, `winner_seat` |

### Seat moods

`finish_hand` updates `s.moods`, an `seat -> heat` table that maps each seat to a heat from 0 to 1 and lives in the snapshot. Heat jumps to 1 when a seat loses 30 big blinds or more in one hand. It jumps to 0.75 when a seat loses at showdown with a straight or better and that cost 10 big blinds or more. It drops by 0.0625 for each hand the seat plays, and it is cleared when the seat is freed. A snapshot without `moods` is invalid. The driver passes the heat of each bot to `profiles.tilted`, which scales it by the `tilt` of the profile, so `decide` does not change.

### Generators

The session has two independent generators, derived from the seed with `rng.derive(seed, label)`. `"deal"` shuffles the cards and `"bots"` feeds the opponents. The snapshot stores both. The coach does not use a session generator. `play/table_report.lua` derives one for the advice and `play/hand_review.lua` derives another for the review, both from the table seed and the hand. So turning the coach on does not change the cards that come out.

## play/driver.lua

The driver is pure Lua and sits between `ai` and `ui`. It moves the hand forward until it is the human's turn or the hand ends.

```lua
driver.human_act(session, action) --> Session, Event[] | nil, err
driver.advance(session, deps)  --> Session, Event[]   plays the bots until the human's turn or the end of the hand
                                                     deps = { clock, budget_ms? }, the clock is required and budget_ms defaults to ai/budget.THINK_MS
```

The opponents lane builds it. The UI does not call the driver or advance the engine, because it uses the methods of `Run` through `ui/live_source.lua`.

## ai/

```lua
---@class PlayerView                -- what a player sees, never the cards of others
---@field seat integer
---@field hole Card[2]
---@field board Card[]
---@field street Street
---@field button integer
---@field blinds { small: integer, big: integer, ante: integer }
---@field pot integer               -- total of all pots plus the bets on the street
---@field to_call integer           -- chips needed to call
---@field legal LegalActions
---@field seats { seat, stack, committed, status, position, profile_id? }[]
---@field active_opponents integer
---@field history Event[]          -- events of the hand, filtered for this seat

`position` is `"sb"`, `"bb"`, `"utg"`, `"mp"`, `"co"` or `"btn"`, based on the number of players. The `profile_id` of each opponent appears only when `roster` is passed, as the driver does for the bots.

---@class Decision
---@field action Action
---@field reason { line: "value"|"bluff"|"draw"|"pot_odds"|"fold_weak"|"trap", equity: number, pot_odds: number, note_key: string }

view.for_seat(state, seat, roster?) --> PlayerView     (in core/engine/view.lua)
---@class Profile                  -- all values go from 0 to 1
---@field id string                 -- one of profiles.ids(), the only list of profiles
---@field vpip number               -- share of hands it plays
---@field pfr number                -- share of hands it raises preflop
---@field three_bet number
---@field aggression number         -- preference for betting or raising over calling
---@field bluff number
---@field cbet number               -- continuation bet on the flop
---@field call_down number          -- tendency to call to the end with medium hands
---@field fold_to_pressure number
---@field tilt number               -- how much it loosens up after losing a big pot
---@field limp number               -- of the hands it would raise in an unraised pot, how many it calls instead
---@field slowplay number           -- of the strong made hands on flop and turn, how many it holds back to get paid on the river
---@field splash number             -- of the weak hands, how many it fires as a big bet for no reason
---@field reads number              -- how much it narrows opponent ranges with ranges.estimate, whatever the difficulty
---@field balance number            -- how closely it follows balanced bluffs, sizes and re-raises adjusted to the table

profiles.get(id)             --> Profile?       pure data
ranges.estimate(view, seat)  --> Range          likely range of an opponent, based on their profile and their actions in the hand
profiles.for_seat(id)        --> Profile            the profile, or the population average for seats with no profile
profiles.ids()               --> string[]
profiles.apply(profile, tweaks) --> Profile
profiles.tilted(profile, heat)  --> Profile         the profile with the heat applied
decide.decide(view, profile, difficulty, rng, clock) --> Decision
```

`ranges.estimate` is the only range estimator. The bots and the coach use it, so the advice never compares your hand against a random hand after the opponent has shown strength. A bot on hard uses it against all its opponents. A bot on normal uses it half of the time against a player who bet or raised on the street. On easy, only a profile with `reads` greater than zero uses it, and that profile uses it against everyone.

`difficulty` is `"easy"`, `"normal"` or `"hard"`. `decide` always returns a legal action and never takes more than 60 ms on the Kindle.

## coach/

```lua
---@class DecisionReview
---@field street Street
---@field chosen Action
---@field verdict "good"|"questionable"|"mistake"
---@field ev table<string, number>   -- EV in chips of fold, call and raise
---@field equity number
---@field pot_odds number
---@field explain { key: string, params: table }   -- the saved record keeps street, chosen, verdict, equity, pot_odds and explain, and drops ev

analyze.advise(view, rng, clock, budget_ms) --> { equity, pot_odds, recommended: Action, ev, explain }   (in coach/analyze.lua)
analyze.review(hand_record, seat, rng, clock, budget_ms) --> DecisionReview[]
```

The coach estimates the fold probability of each opponent with `profiles.get(view.seats[i].profile_id)` when the view includes the profile, and uses 0.5 when it does not. The table and the review build the view without a roster, so `ranges.estimate` uses `profiles.for_seat(nil)`, the population average. With the coach on, the review runs once when the hand ends and its result is saved in the hand record. It has a budget of 100 ms per hand, split between the decisions with a minimum of 10 ms each.

## stats/

```lua
---@class HandRecord               -- what is saved for each hand
---@field version integer
---@field hand_number integer
---@field mode "cash"|"tournament"
---@field id integer              -- unique across the whole career
---@field roster { seat, name, character_id? }[]   -- without the profile or difficulty of the opponents
---@field events Event[]           -- full log with the cards, without the reasons of the bots
---@field review DecisionReview[]? -- of the human, computed when the hand ends

hand_record.build(id, hand, mode_kind, roster) --> HandRecord       copy, without `reason` and without numbers that a file cannot store
hand_record.with_review(record, review) --> HandRecord
hand_row.row_of(record) --> { version, summary, hero, rivals }   ids and numbers only, what the screens read about many hands
metrics.compute(rows) --> { hands, vpip, pfr, af, wtsd, bb_per_100, coach_accuracy }      the hero
metrics.observed(rows, character_id) --> { hands, vpip, pfr, af, wtsd }
```

`coach_accuracy` is computed from the saved reviews and never runs simulations again. `metrics.observed` counts only the hands where that character was dealt in, and uses only what the player could see. So the library screen never uses the hidden profile.

## platform/

```lua
storage.load(name)           --> table | nil       name = [%w_]+, a file `poker/<name>.lua` in the settings folder; a damaged file gives nil
storage.save(name, data)     --> true | nil, err   atomic write, temporary file and rename
storage.remove(name)         --> true
clock.now_ms()               --> number
language.effective()         --> "es" | "en"       resolves the saved preference with the KOReader language
```

## play/

`play/` is pure Lua, with storage, clock and seed injected, so the specs exercise the same code that runs on the Kindle.

```lua
game.new({ storage, clock, seed, budgets? }) --> Game
game:sit(venue_id, amount) --> Run | nil, err      takes the buy-in and saves
game:resume() --> Run | nil, err                    recovers the table; if it is damaged, returns the chips to the bankroll
game:close_table(run) --> { venue_id, bought_in, chips, hands, placement?, players, forfeited, backer?, backer_share?, reputation_gain }
game:rest() / game:stake() / game:accept_stake() / game:decline_stake()
game:summary()               --> CareerSummary
game:records() / game:record(id) / game:observed(character_id) / game:toggle_bookmark(id)
game:rows() / game:session_rows(run_id)             one row per hand, newest first, without loading the hands
game:preferences() / game:set_preference(key, value)  --> { coach = false, pause = true, amounts = "money", welcomed = false, language = "auto" }
game:hall_entries() / game:new_career()
game:academy_progress() / game:save_academy(progress)
run:advance() / run:human_act(action) / run:next_hand() / run:annotate(with_review) / run:advice()
```

`play/game.lua` is the facade and splits the work between these modules. `play/settings.lua` saves preferences and drills, `play/hand_history.lua` the history and the bookmarks, `play/hall.lua` the hall of fame and `play/academy_record.lua` the academy progress. `play/store.lua` reads and writes the files and `play/documents.lua` validates them. `career/state.valid` validates the shape of the career. Methods that save return `true` or `nil, err`.

Files have `version = 1`, except `career` with `version = 2`. The game ignores an unknown version or a damaged file and continues with default values. A career that cannot be read is copied to `career_bad` and replaced with `career_synced`, the copy from the last save with fsync. The save that ends a hand makes that copy after the result is on the screen (`game:pay_copy()`), and always before a save without fsync replaces the file. If that copy does not work either, a new career starts.

| File | Contents |
|---|---|
| `career` | career, table in progress with its snapshot (saved on the deal, on every human action and when the hand ends; bot actions wait for the next human action or for the Kindle to go to sleep), last session and number of tables |
| `history` and `history_<n>` | ring of 500 hands in files of 3 hands, so saving a hand writes 3 hands and never the whole ring. An index that spans more files than the ring is discarded |
| `history_rows_<n>` | cache of the rows of 15 hands, written once when the ring moves past them, without fsync. A missing, damaged or old file is built again from the hands |
| `hall` | hall of fame, up to 20 careers |
| `settings` | preferences (coach, pause, amounts, welcome and language), drill progress and careers started |
| `bookmarks` | ids of the bookmarked hands, up to 200 |
| `academy` | rating per skill, position in each level, retry queue, causes of mistakes, lessons read and exams. It is read the first time the academy opens, and if it does not exist it is built from the drill progress |

Money goes first. When a hand ends, the `settle_hand` function of `play/table_run.lua` saves the bankroll and the table together, and only then do the coach review and the history run. The live coach and the review read the hand with `view.for_seat` without a roster, so `ranges.estimate` uses `profiles.for_seat(nil)` and never the hidden profile of the opponent.

## academy/

Pure Lua that depends only on `core` and `coach`. The data format is in `docs/specs/2026-12-10-academy-design.md`.

```lua
dataset.new(load?)                  --> Dataset   by default reads poker/academy/data/ and keeps only the level in use in memory
data:families() / data:level(family, n) / data:find(id)
data:modules() / data:module("01") / data:lesson("01", n)
grade.check(step, answer)           --> { correct, mistake?, why? }
grade.solution(step, picked)        --> { cards = set, seats = set }
progress.answer(state, result)      --> new state, rating change
progress.due(state, today)          --> ids due for a retry
live.exercise(family, rng, t)       --> an exercise with the shape of the dataset
schema.exercise(e, family, level)   --> list of problems, empty if it is fine
```

The specs run `schema` over all the data, so the plugin trusts what it reads.

A data file that does not exist reads as empty. A broken one throws an error, so the retry queue does not mistake its exercises for deleted ones.

## ui/

The UI consumes the contracts above and exposes nothing to other layers. `ui/app.lua` connects `play/game` to the KOReader screens through `ui/gateway.lua` (hub data), `ui/live_source.lua` (the table) and `ui/table_app.lua` (the table controller). Screens receive prepared data (`TableModel`) and never call the engine directly. Every KOReader callback that runs game logic goes through `ui/guard.lua`. An error shows a message and leaves the saved data as it was.

Fairness. At the table, an opponent shows only their name. The library shows name, age, origin, bio, the player's record and "What you saw", which comes from `metrics.observed`. The gateway delivers the characters without `nickname`, `profile_id`, `difficulty` or `tweaks`, and `ui/live_source.lua` removes the `reason` from every event. `spec/ui/fairness_spec.lua` walks the table and library models looking for that data.

```lua
---@class TableModel               -- everything the table needs to draw itself
---@field header { hand_number, blinds_text, text, field_text?, in_the_money }
---@field seats SeatModel[]        -- only the opponent's name, stack, bet, status, visible cards, is_button
---@field board Card[]
---@field pot integer
---@field hero { cards, stack, coach? }
---@field actions ActionButton[]
---@field pending_events Event[]   -- events to show in this refresh

presenter.table_model(session, state, settings, turn) --> TableModel   (ui/presenter.lua, pure Lua, with tests)
```

`ui/presenter.lua` is pure Lua and has tests, so the logic of what is shown is tested even though the drawing is not.

### Pacing and refresh

The human action is drawn right away, in less than 300 ms. Then, if any opponents act, the screen waits a single pause of 300 to 600 ms for the whole group and draws all their actions in one refresh. `pending_events` carries that group. The pause can be turned off and does not count toward the 300 ms limit, because it is pacing and has nothing to do with compute time.

## Shared pieces and their owners

| Piece | Owner | Notes |
|---|---|---|
| `core/combos.lua` | Lane 1 | The 1326 combos in canonical order, `cards(index)` returns the two cards with `c1 < c2`, and the 169 hand classes. Classes go pairs from AA to 22, then suited and then offsuit, each group from high to low. |
| `ai/data/preflop_equity.lua` and `tools/gen_preflop.lua` | Lane 1 | `[class_index][opponents] = equity`, with opponents from 1 to 5. |
| `i18n/es/<prefix>.lua` and `i18n/en/<prefix>.lua` | Each lane, its own prefix | Prefixes `hand.`, `coach.`, `ui.`, `ex.` and `lesson.`, with the same keys in both languages (`spec/i18n/parity_spec.lua`). `i18n/init.lua` merges them. Parameters are named tables, for example `{ high = "A", low = "8" }`. |
| `i18n/locale.lua` | Lane 5 | The number formats of each language, `chips`, `money`, `percent`, `decimal` and `ordinal`. A value that rounds to zero has no sign. |
| `platform/`, `main.lua`, `tools/deploy.sh` | Lane 5 | `main.lua` registers a single menu item, with the key `poker`, a direct `callback` and no submenu. That way the ZenOS launcher takes it as a single entry, the same as Ink Knight. |
| `play/driver.lua` | Lane 3 | |
| `Makefile`, `.luacheckrc`, `spec/architecture_spec.lua`, `spec/support/freeze.lua` | Base | These are done before the lanes open, and `make check` passes on the Mac before any lane opens. |
| `spec/fixtures/` | Base | A real `HandState`, its list of `Event` and a real `HandRecord`, written by hand and validated. The UI, coach and stats lanes code against these examples until the engine is ready. |

## Money

All money is an integer number of US dollar cents. One chip is one cent, so the engine bets are already money. `ui/format.lua` shows `1250` as `USD 12,50` in Spanish and `USD 12.50` in English.

## ai/library.lua

```lua
---@class Character
---@field id string                 -- "ch_001" .. "ch_100", stable forever
---@field name string
---@field nickname string
---@field age integer
---@field origin string
---@field bio string                -- two lines, in Spanish or English depending on the requested language
---@field profile_id string         -- base profile from ai/profiles.lua
---@field tweaks table<string, number>  -- adjustments to the base profile, same keys as Profile
---@field difficulty "easy"|"normal"|"hard"
---@field venues string[]           -- ids of the venues where they show up

library.all(lang)            --> Character[]       100 characters, data in ai/data/characters.lua, Spanish text in characters_es.lua, English text in characters_en.lua
library.get(id, lang)        --> Character?
library.for_venue(venue_id, lang) --> Character[]
library.profile_for(character) --> Profile         base profile with the tweaks applied
```

The `SeatInfo` of a bot includes `character_id`, and `profile_id` is still the base profile.

## career/

```lua
---@class Venue
---@field id string
---@field name string
---@field intro string
---@field kind "cash"|"tournament"
---@field stage string              -- recreational, local_regular, professional, international, high_stakes, elite
---@field small_blind integer       -- cents
---@field big_blind integer
---@field buy_in { min: integer, max: integer }
---@field rake { percent: number, cap: integer }?
---@field unlock_bankroll integer   -- bankroll needed to unlock it
---@field reputation integer?       -- reputation points needed on top of the bankroll
---@field invitation boolean?       -- opens only with an invitation from a regular
---@field seats integer
---@field fee integer?              -- tournament only, part of the buy-in that the house keeps
---@field field integer?            -- tournament only, number of players entered
---@field starting_stack integer?   -- tournament only, starting chips, which are not money
---@field paid_fraction number?     -- tournament only, share of the field that gets paid
---@field weekday integer?          -- tournament only, the one day of the week it runs, 1 is Monday

---@class CareerState
---@field version integer           -- 2
---@field id string
---@field seed integer
---@field bankroll integer          -- cents
---@field peak_bankroll integer     -- the stage is derived from this value
---@field hands integer
---@field biggest_pot integer
---@field unlocked_venues table<string, boolean>
---@field met table<string, { hands: integer, net: integer }>   -- record per character
---@field trophies { venue_id: string, hand_number: integer }[]
---@field busted_by table<string, integer>
---@field over boolean
---@field day integer               -- each table session and each rest adds one
---@field reputation integer
---@field invitations table<string, string>   -- venue_id -> character_id who sent the invitation
---@field news table[]              -- up to 8 invitations with their day, shows the 2 newest from the last 3 days
---@field results table[]           -- up to 10 tournament results
---@field stake table?              -- { phase = "offered"|"active", backer, venue_id, entry }
---@field last_stake_day integer?

venues.all(lang)             --> Venue[]           numbers in career/data/venues.lua, Spanish text in venues_es.lua, English text in venues_en.lua
venues.prize_pool(venue)     --> integer           field * (buy-in - fee)
payouts.places(venue)        --> integer           floor(field * paid_fraction)
payouts.prize(venue, place)  --> integer           descending curve that adds up to the exact prize pool, 0 outside the paid places
state.new(seed, stamp?)      --> CareerState       starting bankroll 20000
state.valid(career)          --> boolean           the shape that `play/documents` requires when it reads a file
career.sit(state, venue_id, amount) --> CareerState | nil, err   takes the buy-in; with an active stake the entry costs 0
career.leave(state, venue_id, chips, hands) --> CareerState      returns the chips to the bankroll and adds session reputation
career.pass_day(state) / career.rest(state) --> CareerState, Event[]
record.apply(state, hand_record, session_events?) --> CareerState, Event[]  records, reputation, prizes, unlocks and trophies
career.check_over(state)     --> CareerState, boolean   offers a stake before ending if there is reputation and an acquaintance
staking.accept(state) / career.decline_stake(state)
career.summary(state)        --> CareerSummary                   for the end screen and the hall of fame, with id, bankroll, peak, hands, biggest pot, trophies, open venues, characters met, `busted_by` (character -> times), reputation and `days`
tables.build(state, venue_id, rng) --> ModeConfig, SeatInfo[]   picks characters from library.for_venue and asks `blinds` for the ladder
tables.replace_busted(state, session, venue_id, rng, extra?) --> SeatInfo, stack   a new character for a free seat
```

These are the pure modules of `career/`.

| Module | What it decides |
|---|---|
| `stages` | the stage based on the peak bankroll, and the bankroll the next one needs |
| `access` | what blocks a venue, whether bankroll, reputation or invitation |
| `reputation` | points per tournament (10, 4 or 2 per stage for a win, a final table or a paid place), per winning session and per big pot |
| `invitations` | a regular of the venue with 150 hands played together invites you when you reach the reputation |
| `calendar` | day of the week and whether a tournament runs today |
| `payouts` | paid places and the prize for each place |
| `blinds` | the only source of a tournament's blind ladder, which leaves about 15 big blinds per player at the final table |
| `field` | the tournament field, meaning how many are left, bustouts per hand at other tables and chips of re-entries |
| `staking` | offer, acceptance and the half-and-half prize split, with 14 days between offers |
| `news` | the invitations that the hub reports |
| `progress` | recalculates peak, invitations and unlocks after every change |
| `state` | the initial career and the validation of its shape |
| `record` | applies a hand to the career |
| `tables` | builds the table and the replacements |

Career events.

| type | data |
|---|---|
| `invited` | `venue_id`, `character_id` |
| `tournament_result` | `venue_id`, `placement`, `field`, `prize`, `backer_share`, `backer` |

The rake comes out of the pot in `pot_awarded` when the `ModeConfig` includes it, with `rake = { percent, cap }` and the "no flop, no rake" rule. Lane 2 implements it.

## coach/drills.lua

```lua
---@class Drill
---@field kind "pot_odds"|"preflop_open"|"best_hand"|"equity_guess"
---@field prompt { key: string, params: table }
---@field spot table                -- cards, pot, bet, position, depending on the kind
---@field options { id: string, label_key: string }[]
---@field answer string             -- id of the correct option

drills.generate(kind, rng)   --> Drill
drills.check(drill, option_id) --> { correct: boolean, explain: { key: string, params: table } }
```
