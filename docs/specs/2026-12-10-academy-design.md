# Poker Academy

The academy is a course inside the plugin that teaches someone who has never played to decide well with incomplete information. It replaces the old training mode of four separate drills with almost no theory or visuals.

A script on the Mac generates a dataset, and the plugin reads it and makes it interactive. The plugin only compares your answer with the one in the dataset, except for [three families that it generates on the Kindle](#exercise-families).

In the data flow below, the dataset is the only thing the generator and the plugin share.

```mermaid
flowchart LR
    gen["Data in tools/academy/"] -->|generates| data["Contract in poker/academy/data/"]
    data -->|is read by| core["Core in poker/academy/"]
    core --> ui["poker/ui/"]
    classDef contract stroke-width:3px
    class data contract
```

The generator is written in Lua so the answers can come from the same code as the game, such as `core/evaluator.lua`. It uses fixed seeds, so two runs produce the same files. Run it from the repository root.

```sh
luajit tools/academy/generate.lua
```

The code in `poker/academy/` is pure Lua and depends only on `core` and `coach`, and `spec/architecture_spec.lua` enforces that.

## Course plan

The full course has six modules and 60 lessons of 5 to 12 minutes each.

| Module | Planned lessons | Topics |
|---|---|---|
| 01 The basics | 8 | Cards, hands, pot, blinds, betting rounds, actions |
| 02 Preflop | 10 | Position, starting hands, stacks |
| 03 Probability | 8 | Outs, equity, pot odds, expected value, variance |
| 04 Postflop | 12 | Board texture, draws, value bets and bluffs |
| 05 Strategy | 12 | Ranges, opponent profiles |
| 06 Advanced play | 10 | Blockers, frequencies, GTO, exploitation |

The dataset holds modules 01 to 03 with the planned number of lessons. It also holds module 00, an optional module of 3 lessons for someone who has never held a deck. Modules 04 to 06 have no data.

A module opens when you show that you understood the one before it.

- Lessons open in order, and the exam opens after you read all of them.
- The exam has up to 10 questions from levels 2 and 3 of the module's families, or from level 1 if those are empty.
- A score of 80% passes it and opens the next module.
- A module with `optional = true` never blocks the next one.
- A module with no exam only asks you to read its lessons.

## Modes and tracking

The design has five modes.

| Mode | What you do |
|---|---|
| Lessons | Read with examples and answer questions along the way |
| Puzzles | Solve one situation |
| Practice | Repeat what you miss, spaced over days |
| Play | Play the existing career mode |
| Analysis | Use the existing hand review |

In the plugin, the Practice screen lists every skill and a separate Review queue holds the spaced repetition.

The design tracks mastery of each skill and the cause of each mistake. It also asks for a mistake notebook, a recommendation of what to practice and exams with new problems.

These limits apply to the scope.

- **Later extras.** Labs such as pot odds with + and − buttons, a glossary that opens when you tap a term, counterfactual exercises and a coach that stops a game.
- **Never.** Real money, casino mechanics, random prizes or points for hands won.
- **Out of scope for now.** EPUB books, a simulator of thousands of hands, annotations and a solver.

## The puzzle screen

Puzzles work like the ones on chess.com. You see the table and tap your answer, and the screen marks the right cards and explains the mistake at once. After a wrong answer you can retry or see the solution, and when the exercise is over you move on to the next one. An exercise counts once, at your first wrong answer or when you solve it without one.

Each skill has an Elo-style rating that moves with the level of each exercise. It starts at 800, never drops below 400 and picks the level of your next exercise. A missed exercise from the dataset comes back after 1 day. Each time you solve it when it is due, it returns after 3 days and then 7 days before it leaves the queue.

Players who used the old training keep their counts for pot odds, preflop opening and equity, and each of those ratings starts at 800.

The plugin keeps the limits of the [design doc](../design.md) because it runs on a 600 × 800 e-ink screen. Each tap has to respond in under half a second, and only the file of the level in use stays in memory.

## Dataset contract

The dataset has one file for each family and level, named `poker/academy/data/<family>_<level>.lua`, with at most 100 exercises.

```lua
-- data/best_five_2.lua
return {
    {
        id = "best_five.2.017",
        scene = { hero = "Ks 7d", board = "Kd 7c 2s 9h Jc" },
        steps = {
            {
                kind = "cards", pick = 5,
                ask = { key = "ex.best_five.ask" },
                accept = { "Ks Kd 7d 7c Jc" },
                explain = {
                    key = "ex.best_five.explain",
                    params = { made = { hand = "Ks Kd 7d 7c Jc" } },
                },
            },
        },
    },
}
```

The index lists the families and the modules.

```lua
-- data/index.lua
return {
    version = 1,
    families = {
        { id = "best_five", levels = { 10, 10, 10, 10, 10 } }, -- exercises per level
    },
    modules = {
        {
            id = "01",
            families = { "best_five" }, -- the exam questions come from here, levels 2 and 3
            lessons = { { id = "lesson.01.01", title = { key = "lesson.01.01.title" } } },
        },
    },
}
```

Progress is saved by exercise `id`, so the content of a published `id` never changes.

### Scene

The screen draws only the scene, so everything the question mentions has to be in it. All fields are optional.

| Field | Example or meaning |
|---|---|
| `hero` | `"Ks 7d"` |
| `board` | `"Kd 7c 2s"`, 3 to 5 cards |
| `hands` | `{ { id = "a", cards = "Th Jc" }, { id = "b", cards = "Kh Kc" } }`, two at most |
| `pot`, `bet` | `340`, `120`, in whole chips |
| `table` | A table with six seats |

The `table` field has these parts, and the number of cards on the `board` tells which street it is.

| Part | Meaning |
|---|---|
| `hero` | Your position |
| `blinds` | The two blinds |
| `stack` | What each player has at the start of the street |
| `stacks` | A different stack for some seats |
| `actions` | The moves of the current street in order |

The positions are `utg`, `mp`, `co`, `btn`, `sb` and `bb`. The moves are `fold`, `check`, `call`, `bet`, `raise` and `all_in`, and the amount of a move is the total it reaches.

```lua
-- rules. The minimum raise is checked with core/engine/actions.legal
{
    id = "rules.2.001",
    scene = {
        table = {
            hero = "co", blinds = { 5, 10 }, stack = 1000, stacks = { btn = 400 },
            actions = { { "utg", "raise", 30 }, { "mp", "fold" } },
        },
    },
    steps = {
        {
            kind = "choice",
            ask = { key = "ex.rules.minRaise.ask" },
            options = {
                { id = "a", label = { key = "ex.rules.raiseTo", params = { amount = { chips = 50 } } } },
                { id = "b", label = { key = "ex.rules.raiseTo", params = { amount = { chips = 40 } } },
                    mistake = "concept" },
            },
            answer = "a",
            explain = { key = "ex.rules.minRaise.explain" },
        },
    },
}

-- positions
{
    id = "positions.1.001",
    scene = { table = { hero = "co", blinds = { 5, 10 }, stack = 1000 } },
    steps = {
        {
            kind = "seat",
            ask = { key = "ex.positions.firstPreflop.ask" },
            accept = { "utg" },
            explain = { key = "ex.positions.firstPreflop.explain" },
        },
    },
}
```

### Steps

An exercise has one or more steps on the same scene, so it can ask "what hand do you have?" and then "which cards beat you?".

| `kind` | The player | Fields |
|---|---|---|
| `choice` | Picks one option out of 2 to 5 | `options`, and `answer` with the correct `id` |
| `cards` | Taps `pick` cards of the scene, in any order | `pick`, and `accept` with every valid combination |
| `seat` | Taps a seat at the table | `accept` with the valid positions |

Every step has `ask` and `explain`. A `choice` step can also have `mark = "Ks Kd"` to highlight those cards after the answer.

An option looks like `{ id = "b", label = { key = "..." }, mistake = "reading", why = { key = "..." } }`. A wrong option names its cause in `mistake` as `concept`, `math`, `reading` or `applying`. The optional `why` explains that particular mistake.

### Text

The dataset holds only translation keys and their parameters, never sentences. Keys that start with `ex.` go in `ex.lua` and keys that start with `lesson.` go in `lesson.lua`, in both Spanish and English. Each key appears in full in the dataset because `unused_keys_spec` searches for it that way.

Parameter names use only letters and numbers. A parameter can be text, a number or one of these tagged values.

| Tagged value | Shows |
|---|---|
| `{ chips = 120 }` | A chip amount |
| `{ pct = 0.25 }` | A percentage |
| `{ hand = "..." }` | The name of the hand |
| `{ cards = "..." }` | One or two cards by full name, or three or more by rank only |
| `{ rank = "K" }` | The name of a rank |

Each text has a maximum length so it fits on the screen.

| Text | Maximum characters |
|---|---|
| `ask` | 120 |
| `label` of an option | 28 |
| `explain` and `why` | 300 |
| Lesson page | 350 |

When the scene has a table, a `choice` step takes up to 3 long options. It can take more only if every label has 18 characters or fewer. `spec/ui/academy_fit_spec.lua` goes through each exercise and fails if a screen does not fit on one page.

The rules of `spec/i18n/parity_spec.lua` and `copy_voice_spec.lua` apply to these files. They forbid `!`, em dashes, a colon followed by a space and words such as "dominar" or "desbloquear".

### Lessons

Lesson N of a module lives in `data/lesson_<module>_<number>.lua`, for example `data/lesson_01_01.lua`. A page is text with an optional scene, or an exercise.

```lua
return {
    id = "lesson.01.01",
    title = { key = "lesson.01.01.title" },
    pages = {
        { text = { key = "lesson.01.01.p1" } },
        { text = { key = "lesson.01.01.p2" }, scene = { hero = "As Kh", board = "Ad 7c 2s 9h Jc" } },
        { exercise = "hand_recognition.1.001" },
    },
}
```

## Exercise families

Each level of a family changes how you have to reason, in addition to changing the cards. The first data delivery was planned as 300 exercises in six families with 10 per level.

| Family | `id` | Final target | In the dataset |
|---|---|---|---|
| Recognize hands | `hand_recognition` | 300 | 120 |
| Compare hands | `hand_compare` | 300 | 140 |
| Choose the five cards | `best_five` | 200 | 120 |
| Ties and kickers | `kickers` | 200 | 120 |
| Rules and legal actions | `rules` | 150 | 95 |
| Positions and order | `positions` | 150 | 90 |

Ten more families were planned after those, for a final total of 4,300 exercises.

| Planned family | Target |
|---|---|
| Outs | 300 |
| Probability | 250 |
| Pot odds | 300 |
| Equity | 300 |
| Expected value | 300 |
| Board texture | 250 |
| Combinatorics and ranges | 300 |
| Preflop | 300 |
| Postflop | 400 |
| Counterfactual | 300 |

In preflop and postflop the answer depends on assumptions about the opponent, so the exercise has to state them.

With the families below, the dataset holds 1,398 exercises in total.

| `id` | In the dataset |
|---|---|
| `deck` | 50 |
| `ranking` | 48 |
| `first_hand` | 15 |
| `starting_hands` | 100 |
| `opening` | 100 |
| `stacks` | 100 |
| `outs` | 100 |
| `chances` | 100 |
| `pot_math` | 100 |

The `first_hand` family follows one hand street by street, so it appears only inside its lesson and never in practice.

The plugin also generates `pot_odds`, `preflop_open` and `equity_guess` on the Kindle, because `poker/academy/live.lua` turns those coach drills into exercises with the same shape as the dataset. They have no fixed `id`, so a missed one never enters the review queue.

The data is ready when tests confirm that every answer matches the evaluator or the engine, every card named is in the scene and every key exists in both languages. `spec/academy/data_spec.lua` and `data_numbers_spec.lua` recompute the answers of every dataset family except `deck`, `ranking` and `first_hand`.

## Work split

Two branches build the academy in parallel, and neither one edits the files of the other.

| | Data (branch `feat/academy-data`) | Core (branch `feat/poker-academy`) |
|---|---|---|
| First | Generator and 300 exercises | Dataset reader and puzzle screen |
| Then | The 8 lessons of module 01 | Progress, rating, mistake review, lessons |
| Own files | `tools/academy/`, `poker/academy/data/`, `poker/i18n/{es,en}/ex.lua` and `lesson.lua`, the `PREFIXES` line in `i18n/init.lua`, `spec/academy/data_spec.lua` | `poker/academy/*.lua`, `poker/ui/`, `poker/i18n/{es,en}/ui.lua`, the rest of `spec/` |

Core tests with a few sample exercises in `spec/support/` until the dataset arrives. Core also adds the `academy` layer to `spec/architecture_spec.lua`.
