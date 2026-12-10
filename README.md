# Kindle Poker

![Kindle Poker: the table on a Kindle, with six of the 100 opponents](docs/cover.png)

An offline Texas Hold'em career for KOReader, built for a jailbroken Kindle Basic (600x800, grayscale e-ink). You start at a kitchen table with USD 200 and work up through 20 cash rooms and tournaments against 100 opponents. The game text is in Spanish.

<p>
  <img src="docs/screenshots/home.png" width="200" alt="Career home">
  <img src="docs/screenshots/table.png" width="200" alt="Table">
  <img src="docs/screenshots/replay.png" width="200" alt="Hand replay">
</p>
<p>
  <img src="docs/screenshots/history.png" width="200" alt="Hand history">
  <img src="docs/screenshots/player.png" width="200" alt="Player card">
  <img src="docs/screenshots/venue.png" width="200" alt="Venue">
</p>

## What is in it

- **Career.** Six stages, reputation, a weekly tournament calendar, invitations and staking offers. If your bankroll cannot cover the cheapest table, the career ends.
- **Opponents.** 100 characters with portraits and short bios, played by 10 bot styles. The game never shows a bot's style, so you read players from their hands.
- **Coach.** An optional coach shows equity, pot odds and expected value at your turn, and reviews your decisions after the hand.
- **History.** You can filter hands by won, big losses, doubtful decisions and saved, and replay each one street by street.
- **Training.** Short drills for pot odds, preflop opening, best hand and equity guessing.
- **E-ink first.** The screens repaint only the parts that change, the layout stays fixed between streets, and all work runs offline.

## Install

1. Copy `poker.koplugin` to `koreader/plugins/` on the Kindle.
2. Restart KOReader and open **Poker** from the tools menu or your launcher.

Saves go to `koreader/settings/poker/`. They are written at each of your actions, so closing KOReader mid-hand loses nothing.

## Develop

You need LuaJIT and, from LuaRocks, `busted` and `luacheck`.

| Command | What it does |
|---|---|
| `make check` | Lint and the full test suite |
| `make simulate HANDS=3000` | Bots play each other and the command prints stats per style |
| `make bench` | Evaluator and equity speed |
| `luajit tools/preview.lua out/` | Renders every screen to SVG at Kindle size |
| `make deploy-usb` | Copies the plugin to a Kindle mounted at `/Volumes/Kindle` |
| `KINDLE_HOST=<ip> make deploy` | Copies the plugin over KOReader's SSH server |

## Layout

| Folder | Contents |
|---|---|
| `core/` | Cards, hand evaluator, equity and the immutable betting engine |
| `ai/` | Bot styles, ranges and decisions |
| `coach/` | Equity, EV and decision review |
| `career/` | Stages, venues, reputation, staking and payouts |
| `play/` | Running a table and saving the game |
| `ui/` | Screen models, layout and drawing for KOReader |
| `i18n/es/` | Every string the player sees |

`spec/architecture_spec.lua` enforces these layers, so `core` never depends on `ui`.

## Editing content

- Characters are in `poker/ai/data/characters.lua`.
- Venues and tournaments are in `poker/career/data/venues.lua`.
- Text is in `poker/i18n/es/`.

Each file has a spec that checks it, so `make check` catches a broken entry.
