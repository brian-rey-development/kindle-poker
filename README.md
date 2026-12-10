# Kindle Poker

A single-player Texas Hold'em career simulator built for the Kindle.

Start with $200 at a chess club table. Build your bankroll, learn to read opponents, earn invitations to exclusive tournaments, and work your way through 20 poker rooms against 100 different players.

Designed for grayscale e-ink displays. Play entirely offline, at your own pace.

![Kindle Poker](docs/cover.png)

**100 opponents · 20 venues · 6 career stages · 29 poker lessons · 1,400 exercises · English and Spanish · Offline play**

## Screenshots

<table>
  <tr>
    <td><img src="docs/screenshots/home.png" alt="Career home"></td>
    <td><img src="docs/screenshots/table.png" alt="Poker table"></td>
    <td><img src="docs/screenshots/replay.png" alt="Hand replay"></td>
  </tr>
  <tr>
    <td align="center">Career</td>
    <td align="center">Table</td>
    <td align="center">Hand review</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/history.png" alt="Hand history"></td>
    <td><img src="docs/screenshots/player.png" alt="Opponent profile"></td>
    <td><img src="docs/screenshots/venue.png" alt="Poker venue"></td>
  </tr>
  <tr>
    <td align="center">History</td>
    <td align="center">Opponent profile</td>
    <td align="center">Venue</td>
  </tr>
</table>

## The game

### Build a poker career

Progress through six career stages, from small cash games to competitive tournaments. Manage your bankroll, build your reputation, receive invitations, and consider staking offers.

Your bankroll determines where you can play. If you can no longer afford the cheapest table, your career is over.

### Learn to read the table

Play against 100 fictional opponents, each with a name, portrait, biography, and playing tendencies derived from 10 distinct AI archetypes.

Playing styles are deliberately hidden. Recognizing patterns, identifying weaknesses, and adjusting your decisions are part of the game.

### Become a better player

An optional poker coach helps you understand the mathematics behind your decisions without playing the hand for you.

- **Equity:** estimate your chances of winning the hand.
- **Pot odds:** understand the price of calling a bet.
- **Expected value:** evaluate the potential profitability of a decision.
- **Hand review:** revisit your decisions after the outcome is known.

Every hand is recorded and can be replayed street by street. Filter your history by wins, significant losses, questionable decisions, or bookmarked hands.

## Poker Academy

Open the Poker Academy tab to learn Texas Hold’em from scratch on your Kindle. Short lessons show real cards and a table, with questions along the way. Tap a button, the cards that make your hand, or a seat to answer. The game marks the right answer and explains why. It all works offline.

<table>
  <tr>
    <td><img src="docs/screenshots/academy.png" alt="Academy modules"></td>
    <td><img src="docs/screenshots/lesson.png" alt="A lesson with cards"></td>
    <td><img src="docs/screenshots/puzzle.png" alt="A solved puzzle"></td>
  </tr>
  <tr>
    <td align="center">Modules</td>
    <td align="center">Lesson</td>
    <td align="center">Puzzle</td>
  </tr>
</table>

| Module | Lessons | Topics |
| --- | --- | --- |
| 00 From scratch (optional) | 3 | Cards, how to play and who wins |
| 01 The basics | 8 | Cards, hand ranks, rounds and actions |
| 02 Preflop | 10 | Position and starting hands |
| 03 Probability | 8 | Outs, pot odds and expected value |

Score 80% on a module exam to open the next module. Your rating in each skill sets the difficulty of the next puzzle. Missed puzzles return after 1 day, then 3, then 7.

The [academy design](docs/specs/2026-12-10-academy-design.md) describes the data format and the course plan.

## Designed for e-ink

Kindle Poker is built specifically for the limitations of an e-ink device rather than adapted from a conventional desktop or mobile game.

- Grayscale interface optimized for a 600 × 800 display.
- Partial screen updates to minimize unnecessary refreshes.
- Stable table layout across betting rounds.
- Entirely local game logic and opponent AI.
- Automatic saving after every player action.

Close KOReader halfway through a hand and resume exactly where you left off.

## Installation

### Requirements

- A jailbroken Kindle with KOReader installed.
- `poker.koplugin.zip` from the [latest release](https://github.com/brian-rey-development/kindle-poker/releases/latest), unzipped, or the `poker.koplugin` directory from this repository.

Developed for the Kindle Basic with a 600 × 800 display.

### Setup

1. Copy `poker.koplugin` into `koreader/plugins/`.
2. Restart KOReader.
3. Open **Poker** from the tools menu or your launcher.

Save files are stored in `koreader/settings/poker/`.

The game is in English and Spanish. It follows the KOReader language, and **Settings → Language** switches it at any time away from the table.

## Development

Kindle Poker is written in Lua and uses LuaJIT. The poker engine is independent of KOReader, allowing simulations, automated tests, and performance benchmarks to run without a Kindle.

### Requirements

- LuaJIT
- LuaRocks
- Busted
- Luacheck

### Commands

| Command | Description |
| --- | --- |
| `make check` | Run linting and the full test suite |
| `make simulate HANDS=3000` | Simulate hands between bots and compare playing styles |
| `make bench` | Benchmark hand evaluation and equity calculations |
| `make package` | Build the release zip in `dist/` |
| `luajit tools/academy/generate.lua` | Rebuild the academy exercises and lessons |
| `luajit tools/preview.lua --lang en out/` | Render every screen as SVG, in `en` or `es` |
| `make deploy-usb` | Deploy to a Kindle mounted at `/Volumes/Kindle` |
| `KINDLE_HOST=<ip> make deploy` | Deploy over KOReader's SSH server |

## Architecture

The game separates poker rules, opponent behavior, career progression, persistence, and presentation.

| Module | Responsibility |
| --- | --- |
| `core/` | Cards, hand evaluation, equity, and immutable betting engine |
| `ai/` | Opponent archetypes, hand ranges, and decision-making |
| `coach/` | Expected value, equity, and decision analysis |
| `academy/` | Lessons, exercises, grading, ratings, and review dates |
| `career/` | Progression, venues, reputation, staking, and payouts |
| `play/` | Table orchestration and persistence |
| `ui/` | Screen models, layout, and KOReader rendering |
| `i18n/` | English and Spanish text, number formats per language |

Architecture tests enforce module boundaries through `spec/architecture_spec.lua`, keeping the poker engine independent of the interface.

Beyond example tests, `spec/properties/` checks invariants over hundreds of seeded random cases: chips are never created or lost, the evaluator always picks the best five cards, and a save loads back exactly. A failure prints its seed, and `PROP_SEED=<n> busted <spec file>` replays it. `spec/i18n/` renders every screen in a marker language and fails if any text skips translation.

### Simulation and testing

The command-line simulator allows opponents to play thousands of hands against each other without rendering the interface.

```sh
make simulate HANDS=10000
```

This provides a way to observe bot behavior, compare playing styles, and investigate balance independently of the career mode.

## Extending the game

Game content is separated from its underlying mechanics.

| Content | Location |
| --- | --- |
| Opponents | `poker/ai/data/characters.lua` |
| Venues and tournaments | `poker/career/data/venues.lua` |
| Interface text | `poker/i18n/en/`, `poker/i18n/es/` |
| Academy lessons and exercises | `tools/academy/`, which writes `poker/academy/data/` |
| Opponent and venue text | `characters_es.lua`, `characters_en.lua`, `venues_es.lua`, `venues_en.lua`, next to their data |

Content definitions have corresponding validation tests. Run `make check` after making changes.

## License

[AGPL-3.0](LICENSE), the same license as KOReader.

---

Built for the quiet pleasure of playing poker on a Kindle.
