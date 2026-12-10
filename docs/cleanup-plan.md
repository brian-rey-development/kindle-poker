# Cleanup and bilingual plan

Tasks for the `feat/bilingual-cleanup` branch, grouped by the lane that owns them. A task is done when `make check` is green and the commit is pushed.

## Definition of done

| Bar | Rule |
|---|---|
| Clean | Functions of 20 lines or fewer, named constants, early returns and no comment that restates the code |
| DRY and centralized | One module owns each concept and there is no second copy. `core/util` owns table helpers, `i18n/locale` number formats, `draw/metrics` layout constants and `career` money rules |
| YAGNI | No dead code, no spec-only exports and no option that the shipped game never uses |
| Proven | Every change has a test, bot decisions stay identical under `make simulate HANDS=2000` and `make check` is green with 0 warnings |
| Reviewed | Round 2 reviews the whole branch against this table, and every finding is fixed or listed here as open |

## Round 1

### Bilingual (English and Spanish, no mixed screens)

- [x] B1 Locale formats in `i18n/locale.lua`, one `format.set_language` (lane 1)
- [x] B2 Coach and drills emit tagged values, `i18n` formats them (lane 1)
- [x] B3 Hero shown by seat with `ui.hero.name`, not the stored "Vos" (lane 1)
- [x] B4 `language` preference auto, es or en, existing careers keep es (lane 1)
- [x] B5 Settings row and runtime switch that reopens the hub (lane 1)
- [x] B6 Overlay accessors for English character and venue data (lane 1)
- [x] B7 `i18n/en/*.lua` complete, parity spec (lane 2)
- [x] B8 `characters_en.lua` and `venues_en.lua`, data spec (lane 3)
- [x] B9 Guards. Pseudo-locale render of every screen, no accented text in English, fairness in both languages (after B1 to B8)
- [x] B10 No AI-sounding copy. A spec bans these hype words and their Spanish twins, and round 2 reads every string, bio and intro as a human would. `journey`, `unlock`, `master`, `elevate`, `thrill`, `seamless`, `legendary`, `iconic`, `nestled`

### Draw layer (lane A)

- [x] A1 One cached image loader for portraits, venues and suits
- [x] A2 `canvas:image` and `canvas:has_image` replace eight twin methods
- [x] A3 Delete dead block kinds (hand_row, hand_cards, dock, gap, rule, split_bar, badges)
- [x] A4 One row implementation behind `row` and `chevron_row`
- [x] A5 One bordered-box helper
- [x] A6 Merge overlapping kinds (bar and segments, amount and hero, pair and fact, button and button_row, tabs and tab_bar)
- [x] A7 `draw/metrics.lua` for duplicated constants
- [x] A8 Inline one-line wrappers and tone maps
- [x] A9 Named constants for draw magic numbers
- [x] A10 Shared PNG reader for specs

- Open. Venues locked by the career get `locked` on their home row but no lock is drawn. Decide whether home shows one, a design change that needs a look on the device.

### Models and data (lane B, after B1 to B6)

- [x] M1 `models/blocks.lua` with fact, section text and named gaps
- [x] M2 `common.append` replaces 14 copied loops
- [x] M3 Shared series module for charts in stats and session end
- [x] M4 Models use `format` directly, no aliases
- [x] M5 `format.join`, `format.capital`, `common.net_text`
- [x] M6 Venue picking, stage and replay move out of models into career and stats
- [x] M7 Gateway stops importing models, one history limit
- [x] M8 Dead code (next_tournament, card_text, suit_letter, training.KINDS)
- [x] M9 Shared spec helpers for pages and layouts

### Layout, screens and presenter (lane C, after B1 to B6)

- [x] C1 `layout.frame` and `layout.even`, `card_row` in `ui/table_layout.lua`, `boxes.overlaps` in `spec/support/boxes.lua`
- [x] C2 Presenter with one base seat model, one clamp, one HERO_SEAT, position labels in step
- [x] C3 Base mixin for page and table screens
- [x] C4 Split functions over 20 lines
- [x] C5 Navigator push and replace share one setter

- Done after lane C. `draw/blocks/tabs.lua` and `draw/blocks/input.lua` use `layout.even`. These specs use `spec/support/pages.lua`, and `data/venues_spec` needs no page helper because it only reads data.
  - `home_redesign`
  - `history_redesign`
  - `session_end_redesign`
  - `models`
  - `stats_training_redesign`
  - `venue_illustrations`

### Core, AI, coach, stats (lane K)

- [x] K1 `core/util.lua` (copy, merge, round, clamp, fail, memo) replaces about 14 copies
- [x] K2 One `session.HUMAN_SEAT` instead of seven
- [x] K3 Combo percentile ranking shared by ai/strength and coach/pressure
- [x] K4 One opponents-in-hand helper
- [x] K5 `ai/budget` for think time, seed space and range share
- [x] K6 `core/clock.stepping()` and `.frozen()` replace fake clocks
- [x] K7 Dead code (session.rebuy, unused rng stream, overwritten tournament structure, spec-only exports)
- [x] K8 Same name with different meaning renamed, one unknown-profile fallback, shared AGGRESSIVE table
- [x] K9 Reducer errors as `{code}`, named magic numbers, long functions split
- [x] K10 Architecture spec covers ui, platform and main

### Career, play and leftover copies (lane L)

- [x] L1 Save failures propagate from `Run:step`, `settle` and `append`
- [x] L2 One refund rule in career, `Game:refund` and `leave` share it
- [x] L3 Preferences, stamps and drills save before memory changes
- [x] L4 Copies of copy, merge and set_of in career and play use `core/util`
- [x] L5 Blind ladder is the single source for tournament structure
- [x] L6 `play/store` stops knowing the career schema
- [x] L7 Split `play/game.lua` into `settings`, `hand_history` and `hall`, with `game.lua` as the facade
- [x] L8 Delete the v1 history migration and pass-through wrappers

### Performance (lane P, then the FIXES session on fix/perf)

- [x] P1 Partial refresh at hand end and next hand, flash every 10 hands or on wake (E1)
- [x] P2 Refresh each changed zone, not one union box (E2)
- [x] P3 Paint before saving the hero action, still save before bots act (S1)
- [x] P4 Session end reads only the last session's shards (H1)
- [x] P5 Opening one hand reads one shard (H2)
- [x] P6 Review only when the coach is on (R1)
- [x] P7 Coach equity stops at stderr 0.01, preflop uses the table (C1)
- [x] P8 Inline the evaluator inner calls (Q2)
- [x] P9 No thinking paint when pause is off (E3). Bot moves are now saved on sleep, the career doc still uses fsync
- Later. A faster RNG for sampling (Q1, changes fixtures) and one append-only history log (H3)

### Property tests (lane T)

- [x] T1 Seeded generators with replayable failures (`PROP_SEED`)
- [x] T2 Evaluator. Best-of-21 equality, total order, suit and card-order invariance
- [x] T3 Engine. Chip conservation, side pots, immutable states, replay determinism
- [x] T4 Equity bounds and symmetry, career money never negative, staking splits exact
- [x] T5 Save and load round-trip, corrupted files fail cleanly
- [x] T6 Every i18n key renders without leftover placeholders in both languages

### Bugs found by the property tests (lane L)

- [x] X1 A saved `pause=false` loads back as true (`play/store.lua:97`, seed 10)
- [x] X2 An infinite bankroll loads as valid (`play/store.lua:19`, seed 2)
- [x] X3 Nested career data is not validated, a bad `met` entry crashes staking (`play/store.lua:49`, seed 108)
- [x] X4 A corrupt history index loops over billions of shards (`play/history_store.lua:38`, seed 1)
- [x] X5 A percent that rounds to zero prints "-0,0%" (`i18n/locale.lua`, seed 2)
- [x] X6 Chips of 1e14 and above print in exponent form (`i18n/locale.lua`, seed 1)
- [x] X7 `rng.next_int` loops forever above 2^32 (`core/rng.lua`)

- Open from lane L. `coach/raise_value.lua` and `play/driver.lua` keep their own unknown-profile fallbacks of 0.5 and `tag`, because `profiles.for_seat` returns the population average.

## Round 2

A second review of the whole branch after round 1, then fixes. Each reviewer gets the diff without our conclusions.

- [x] R1 Correctness review of the full diff (bugs that pass CI)
- [x] R2 Clean-code review against the definition of done (duplicates, dead code, long functions, magic values)
- [x] R3 Bilingual review, with every screen rendered in es and en and read like a native player, with no AI-sounding copy
- [x] R4 Device review, with refresh counts, saves per hand and history reads measured again
- [x] R5 Docs. README in both languages, and `docs/design.md` and `docs/contracts.md` match the code
- [ ] R6 Pull request description with before and after numbers and screenshots in both languages

### Device review results

Measured on the host with `luajit -joff`, `main` against the branch.

| Metric | main | branch |
|---|---|---|
| Full flashes per hand | 2.15 | 0.09 |
| Average partial refresh area | 86% | 57% |
| Session end load | 166 reads, 2003 KB, 20.1 ms | 9 reads, 84 KB, 0.84 ms |
| Review per hand, coach off | 67.5 ms | 0.1 ms |
| Coach advice per call | 38.8 ms, 6271 samples | 9.6 ms, 1648 samples |
| fsynced saves per hand | 5.71 | 4.71 |

### Correctness review (assigned to L2, top priority)

- [x] C1 Hero action could be undone after a kill, the save moved after the repaint. Save at once again, without fsync
- [x] C2 Tournament bust plus kill soft-locks the career, `Game:recover` skips `check_over` (pre-existing)
- [x] C3 First launch fails when the settings stamp cannot be saved
- [x] C4 `new_career` wipes the history before its save can fail
- [x] C5 Stale session end after a failed `close_table`
- Checked clean. Money across 90 kill-fuzzed runs, old saves, language migration and 60 random careers on 12 screens in both languages

### Open for the ui lane (L3)

- [x] U1 With pause off, `scheduleIn(0)` runs the bots before the repaint, so the hero move shows after the save and the bot compute. Use `tickAfterNext` (`ui/table_app.lua:78`)
- [x] U2 Cap refresh regions at 2 per partial with a fixed per-region cost (`ui/refresh.lua:8,50`)
- [x] U3 Clear the width cache only on language change and cap the image cache at 64 (`ui/screens/base.lua:80`, `ui/draw/ko_canvas.lua:46`, `ui/draw/assets.lua:43`)
- [x] U4 Measure only the visible page of a list (`ui/page_layout.lua:33`)
- [x] U5 Resolve English character data per id, not 100 merges per screen (`ui/gateway.lua:25`)
- [x] U6 Wire `History:release()` after the stats, history and character screens. The stats keep the whole ring, so the bounded reader does not fit them

### Round 2 cleanup (lane L2)

- [x] 1 `tables.default_buy_in(venue)` is the one 100-big-blind cash stack.
- [x] 2 Errors use `util.fail` in `play/game.lua`, `driver.lua`, `settings.lua`, `table_run.lua` and `store.lua`. `platform/storage.lua` keeps its own builder because platform may only require i18n.
- [x] 3 One guarded save in `play/store.lua` (`store.guarded_save`), and one `persist_archiving` helper for "saved and over, then archive".
- [x] 4 `Game` uses `util.update` and `util.CLEAR`.
- [x] 5 `util.copy`, `util.merge` and `util.sorted_copy` replace the copy loops in `career/progress.lua`, `career/regulars.lua` and `play/store.lua`.
- [x] 6 `kinds.is_tournament` is used in career, play and ui, and `ladder.is_tournament` is gone.
- [x] 7 The overlay helper is the existing `core/overlay.lua`, and `career/venues.lua` and `ai/library.lua` use it.
- [x] 8 `career/payouts.lua` caches through `util.memo(nil, true)`.
- [x] 9 One `payouts.FIRST_PLACE`. The Spanish language rule lives in `i18n/language_code.lua`. `_meta.lua` repeats it on purpose, because other tools load that file without the plugin on `package.path`.
- [x] 10 The optional-backend guards are gone and `memory_storage` has `exists` and `backup`. The `deps.clock or stepping()` default and the five spec-only exports are gone. The `replace_busted` mode option is gone too.
- [x] 11 The hero is stored as `"hero"`. A table saved under `"Vos"` still resumes and renders as the hero.
- [x] 12 `tools/gen_preflop.lua` calls the core clock `clocks`, and `driver_spec` uses `core/clock.stepping`.
- [x] 13 `spec/architecture_spec.lua` checks the ui sub-layers, `tools/` and `spec/support`. It also checks that every `poker/...` require exists and that the layers are acyclic, and it lets i18n require `core/util`. All of it passes on today's code.
- [x] 14 `ladder.tournaments()`, `ladder.cashes()`, `play_env.play_out` and `play_env.cautious` replace the copies. Still open, `spec/support/ui_env.lua` and `spec/properties/career_spec.lua` have their own loops.
- [x] 15 This note and the lane C notes are current.
- [ ] A The review reuses the advice of the hand. Skipped because the numbers cannot stay identical. Advice and review use different random streams and budgets, and the review values the raise size the player chose. It needs a decision in `coach/analyze.lua` first.
- [x] B Hero action, deal and bot-move saves skip the fsync, and only the settle save is fsynced. A spec shows the next hand is dealt again from the settled save. Fsynced writes fell from 2.3 to 1.35 per hand in the simulation.
- [x] C `History:release()` and `Game:release_history()` exist, and `ui/gateway.lua` releases the history after it loads the History, Stats and Character data. `Game:session_records(run_id)` reads the hands of one session.
- [x] D The menu entry reads the language setting once and builds one translator per language. `App:apply_language` calls `platform/language.use(preference)` when the setting changes.
- [x] U1 With the pause off the rivals move on `tickAfterNext`, so the hero's move paints first.
- [x] Z1 The hero action is written at once without fsync, so a kill cannot undo it (`Run:human_act`). `schedule_flush` is gone.
- [x] Z2 A tournament table that was paid but not closed ends the career on recovery.
- [x] Z3 A first launch no longer fails when the settings file cannot be written.
- [x] Z4 `Game:new_career` saves the career before it wipes the history.
- [x] Z5 When the save that closes a table fails, the app stays at the table with a warning and no old result.

## Final review

- [x] 1 A power cut cannot reset the career. Every fsynced career save also leaves `career_synced`, and `load_career` restores it when the main file is missing, empty or broken. Hero actions stay unsynced.
- [x] 2 A recovered paid tournament passes the day like a normal close, so the entry cannot be bought twice in one day.
- [x] 3 A failed settle save sets `unsaved`, so the next suspend flush writes it again.
- [x] 4 The rivals timer keeps the handle of `tickAfterNext`, unschedules both, and does nothing on a closed table or a second run.
- [x] 5 `game.new` fails fast with a clear error when `deps.clock` is missing.
- [x] 6 A failed save on leave shows the table again, so no button is dead.
- [x] 7 `spec/ui/table_refresh_spec.lua` checks that every changed zone lies inside a dirty region, over all zone subsets and random rectangles, and keeps the 2-region cap.
