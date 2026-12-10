# Kindle Poker

A single-player Texas Hold'em career game for the Kindle. It runs offline on a grayscale e-ink screen, and you play at your own pace.

You start with $200 at a chess club table. From there you work your way through 20 poker rooms against 100 different players.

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
    <td><img src="docs/screenshots/history.png" alt="History by game"></td>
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

### Career

You move through six career stages, from small cash games to tournaments. Along the way you manage your bankroll, build a reputation and get invitations and staking offers.

Your bankroll decides where you can play. Your career ends when you can no longer afford the cheapest table.

### Opponents

Each of the 100 fictional opponents has a name, a portrait, a biography and playing tendencies based on one of 10 AI archetypes. Their styles are hidden on purpose, so you have to spot their patterns and weaknesses and adjust.

### Coach

An optional coach explains the math behind your decisions without playing the hand for you.

| Tool | What it tells you |
| --- | --- |
| Equity | Your chances of winning the hand |
| Pot odds | The price of calling a bet |
| Expected value | Whether a decision is likely to make money |
| Hand review | How good your decisions were, after the hand ends |

Every hand is recorded and you can replay it street by street. The History screen groups your hands by game and shows the money you won or lost in each cash game. You can filter your history by wins, big losses, questionable decisions or bookmarked hands.

While you play, the table menu lists the hands of your current table, so you can review one without leaving your seat.

## Poker Academy

The Poker Academy tab teaches Texas Hold'em from zero, offline. Short lessons show real cards and a table and ask questions along the way. You answer by tapping a button, the cards that make your hand or a seat, and the game explains the right answer.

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

You need 80% on a module exam to open the next module. Your rating in each skill sets the difficulty of the next puzzle, and a missed puzzle returns after 1, 3 and 7 days.

The [academy design](docs/specs/2026-12-10-academy-design.md) describes the data format and the course plan.

## E-ink design

- Grayscale interface made for a 600 × 800 display.
- Partial screen updates, so the screen refreshes only when it has to.
- A table layout that stays put across betting rounds.
- Game logic and opponent AI that run entirely on the device.
- Automatic saving after every player action, so you can close KOReader mid-hand and resume where you left off.

## Installation

You need a jailbroken Kindle with KOReader. The game is developed for the Kindle Basic with a 600 × 800 display.

1. Download and unzip `poker.koplugin.zip` from the [latest release](https://github.com/brian-rey-development/kindle-poker/releases/latest), or take the `poker.koplugin` directory from this repository.
2. Copy `poker.koplugin` into `koreader/plugins/`.
3. Restart KOReader.
4. Open **Poker** from the tools menu or your launcher.

Save files live in `koreader/settings/poker/`. The game follows the KOReader language, English or Spanish, and you can switch it in **Settings → Language** when you are away from the table.

## Development

The game is written in Lua and runs on LuaJIT. The poker engine does not depend on KOReader, so tests, simulations and benchmarks run without a Kindle.

You need LuaJIT, LuaRocks, Busted and Luacheck.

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

The simulator plays thousands of hands between bots without drawing the interface, so you can study and balance their behavior outside the career mode.

```sh
make simulate HANDS=10000
```

## Architecture

| Module | Responsibility |
| --- | --- |
| `core/` | Cards, hand evaluation, equity and the immutable betting engine |
| `ai/` | Opponent archetypes, hand ranges and decisions |
| `coach/` | Expected value, equity and decision analysis |
| `academy/` | Lessons, exercises, grading, ratings and review dates |
| `career/` | Progression, venues, reputation, staking and payouts |
| `play/` | Table orchestration and saving |
| `ui/` | Screen models, layout and KOReader rendering |
| `i18n/` | English and Spanish text and number formats |

`spec/architecture_spec.lua` enforces the module boundaries and keeps the poker engine independent of the interface. See the [design](docs/design.md) for the reasons and the [module contracts](docs/contracts.md) for signatures and data shapes.

## Tests

`make check` runs all the tests, and two groups of them go beyond fixed examples.

- `spec/properties/` checks rules over hundreds of seeded random cases. Chips are never created or lost, the evaluator always picks the best five cards and a save loads back exactly. A failure prints its seed, and `PROP_SEED=<n> busted <spec file>` replays it.
- `spec/i18n/` renders every screen in a marker language and fails if any text skips translation.

## Game content

Content lives apart from the game mechanics and has its own validation tests, so run `make check` after you change it.

| Content | Location |
| --- | --- |
| Opponents | `poker/ai/data/characters.lua` |
| Venues and tournaments | `poker/career/data/venues.lua` |
| Interface text | `poker/i18n/en/`, `poker/i18n/es/` |
| Academy lessons and exercises | `tools/academy/`, which writes `poker/academy/data/` |
| Opponent and venue text | `characters_es.lua`, `characters_en.lua`, `venues_es.lua`, `venues_en.lua`, next to their data |

## License

[AGPL-3.0](LICENSE), the same license as KOReader.
