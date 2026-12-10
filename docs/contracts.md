# Contratos entre módulos

Cada línea de trabajo se construye contra estos contratos y no contra el código de otra línea. Si una línea necesita cambiar un contrato, el cambio se acuerda primero en este archivo y después se programa. Los tipos de este archivo se escriben en notación de LuaLS (`---@class`, `---@param`).

## Convenciones

- Todo módulo vive en `poker.koplugin/poker/` y se carga con el prefijo, por ejemplo `require("poker/core/cards")`. KOReader agrega la carpeta del plugin a `package.path`, y el prefijo evita choques con módulos de KOReader. En la Mac, `.busted` agrega `poker.koplugin/?.lua`.
- `Rng` también acepta llamadas con dos puntos, `r:next_int(n)`.
- Un módulo devuelve una tabla local y no define globales.
- Las funciones que pueden fallar por datos del usuario devuelven `nil, err`, donde `err` es una tabla `{ code = "...", detail = ... }`. Los errores de programación usan `error()`.
- Las cantidades de fichas son enteros. Nunca hay fracciones de ficha.
- Los asientos se numeran de 1 a 6. El jugador humano siempre ocupa el asiento 1.
- Las calles son `"preflop"`, `"flop"`, `"turn"`, `"river"` y `"showdown"`.
- Las tablas que devuelve el núcleo no se modifican. Los tests lo verifican con `spec/support/freeze.lua`.

## core/cards.lua

```lua
---@alias Card integer   -- 0..51, rank = math.floor(card / 4) (0 = 2 ... 12 = A), suit = card % 4 (0 = c, 1 = d, 2 = h, 3 = s)
-- LuaJIT es Lua 5.1, no existe el operador //

cards.parse(text)            --> Card | nil, err      "As", "Td", "7c"
cards.format(card)           --> string               "As"
cards.rank(card)             --> integer 0..12
cards.suit(card)             --> integer 0..3
cards.deck()                 --> Card[]               52 cartas ordenadas
cards.shuffle(deck, rng)     --> Card[]               copia mezclada, Fisher-Yates
cards.parse_list(text)       --> Card[] | nil, err    "As Kd 7c"
```

## core/rng.lua

```lua
---@class Rng
rng.new(seed)                --> Rng
rng.derive(seed, label)      --> Rng                  generador independiente por etiqueta
rng.next_int(r, n)           --> integer 1..n, uniforme sin sesgo; n va de 1 a 2^32 y fuera de ese rango lanza un error
rng.next_float(r)            --> number [0, 1)
rng.snapshot(r)              --> RngState             tabla serializable
rng.restore(snapshot)        --> Rng
```

El generador es xoshiro128** sobre la librería `bit`. Con la misma semilla produce la misma secuencia en la Mac y en el Kindle.

## core/evaluator.lua

```lua
evaluator.evaluate(cards)    --> integer              5, 6 o 7 cartas, mayor es mejor
evaluator.evaluate7(c1, c2, c3, c4, c5, c6, c7) --> integer   camino caliente, sin tablas
evaluator.category(value)    --> HandCategory
```

## core/hand_description.lua

```lua
hand_description.describe(cards)                  --> { category = HandCategory, best = Card[5], key = string, params }
hand_description.render(description, translate)   --> string
```

`HandCategory` es uno de `"high_card"`, `"pair"`, `"two_pair"`, `"trips"`, `"straight"`, `"flush"`, `"full_house"`, `"quads"` y `"straight_flush"`. `key` es una clave de traducción, por ejemplo `"hand.two_pair"`, con sus parámetros de rangos.

## core/equity.lua

```lua
---@class Range           -- { [hand_index] = weight }, hand_index 1..1326, ver core/combos.lua
---@class EquityResult
---@field equity number    -- victorias + empates repartidos, 0..1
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

`Clock` se inyecta desde `platform/clock.lua` en producción. `core/clock.lua` da los relojes falsos de los tests, las herramientas y el drill de equity: `clock.stepping(step_ms?)` avanza en cada lectura y `clock.frozen(at_ms?)` no se mueve. El núcleo nunca lee la hora por su cuenta.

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
---@field hole Card[]?              -- nil para quien no tiene cartas
---@field status "active"|"folded"|"all_in"|"out"
---@field committed integer         -- apostado en esta calle
---@field total_committed integer   -- apostado en la mano

---@class HandState
---@field config TableConfig
---@field hand_number integer
---@field button integer
---@field street Street
---@field board Card[]
---@field deck Card[]               -- cartas que quedan, en orden
---@field players Player[]
---@field to_act integer?           -- nil cuando la mano terminó
---@field current_bet integer
---@field min_raise integer
---@field pots Pot[]
---@field log Event[]

---@class Action
---@field type "fold"|"check"|"call"|"bet"|"raise"|"all_in"
---@field amount integer?           -- total de la apuesta en la calle, para bet y raise

---@class SeatStack
---@field seat integer
---@field stack integer             -- los asientos ausentes no aparecen

state.new_hand(config, seat_stacks, button, deck, hand_number) --> HandState, Event[]
actions.legal(state)         --> LegalActions
reducer.apply(state, seat, action) --> HandState, Event[] | nil, err
reducer.is_over(state)       --> boolean
pots.build(players)          --> Pot[]          { amount, eligible = integer[] }
```

`LegalActions` tiene esta forma. Todos los montos son el total apostado en la calle, nunca el agregado.

```lua
---@class LegalActions
---@field fold boolean
---@field check boolean
---@field call integer?             -- total a igualar
---@field bet { min: integer, max: integer }?
---@field raise { min: integer, max: integer }?
---@field all_in integer?           -- total si va todo, presente si puede subir o si sus fichas no superan la apuesta actual
```

Ir all-in con menos que una subida mínima completa no reabre la apuesta para quienes ya actuaron, como dice la regla estándar de la TDA. Si `all_in` coincide con `bet.max` o `raise.max`, las dos formas son válidas y producen el mismo estado.

`Event` es una tabla con `type` y sus datos. Los tipos son estos.

| type | datos |
|---|---|
| `hand_started` | `hand_number`, `button`, `stacks`, `config` |
| `blind_posted` | `seat`, `amount`, `kind` (`"small"`, `"big"`, `"ante"`) |
| `hole_dealt` | `seat`, `cards`. El log guarda todas las cartas, y `view.for_seat` filtra las ajenas. |
| `acted` | `seat`, `action`, `to` (total en la calle), `added` (fichas puestas ahora), `stack_after`, `reason` (opcional, solo para bots) |
| `street_dealt` | `street`, `cards` |
| `shown` | `seat`, `cards`, `hand_value` |
| `uncalled_returned` | `seat`, `amount`. La parte de una apuesta que nadie igualó vuelve antes de repartir. |
| `rake_taken` | `amount` |
| `pot_awarded` | `pot_index`, `amount`, `winners` |
| `hand_ended` | `stacks` |

Las garantías del motor se verifican con tests de propiedades. Las fichas totales se conservan. `reducer.apply` rechaza toda acción que no está en `actions.legal`. Toda mano termina en una cantidad finita de acciones. La suma de `pot_awarded` y `rake_taken` es igual a la suma de lo apostado, sin contar lo devuelto en `uncalled_returned`.

## core/engine/session.lua y modes/

```lua
---@class SeatInfo
---@field seat integer
---@field name string
---@field profile_id string?        -- nil para el humano
---@field character_id string?      -- nil para el humano
---@field difficulty "easy"|"normal"|"hard"?

---@class ModeConfig
---@field kind "cash"|"tournament"
---@field seats integer             -- 2..6
---@field starting_stack integer
---@field levels { small_blind, big_blind, ante, hands }[]   -- cash tiene un solo nivel; el último nivel de un torneo tiene hands = 0
---@field rake { percent: number, cap: integer }?   -- solo en cash de casino

session.new(mode_config, roster, seed) --> Session
session.start_hand(s)        --> Session, HandState, Event[]
session.finish_hand(s, state, opts?) --> Session, Event[]   opts.elsewhere = jugadores vivos en otras mesas
session.seat(s, seat_info, stack) --> Session, Event[]   sienta un jugador en un asiento libre
session.roster(s)            --> SeatInfo[]      los asientos ocupados, en orden
session.HUMAN_SEAT           --> 1
session.current_hand(s)      --> HandState?
session.with_hand(s, state)  --> Session          guarda la mano en curso dentro de la sesión
session.mood(s, seat)        --> number           calentura del asiento de 0 a 1, la que lee el driver
session.snapshot(s)          --> table            incluye la mano en curso, el roster, los generadores y los ánimos
session.restore(t)           --> Session | nil, err

modes.cash.config(opts)      --> ModeConfig | nil, err   exige seats, small_blind, big_blind y starting_stack; ante vale 0 por defecto
modes.tournament.config(opts) --> ModeConfig | nil, err  exige seats, starting_stack y levels
```

En un torneo con campo, `opts.elsewhere` cuenta a los jugadores que siguen en otras mesas. Los puestos suman esa cantidad, y el último jugador de la mesa no gana mientras `elsewhere` sea mayor que cero. El motor abre el asiento de cada rival eliminado y `play/field_table.lua` lo llena desde el campo.

Los asientos conservan su número toda la sesión. El asiento del humano eliminado queda con estado `"out"`. El de un rival queda en `"open"`, `finish_hand` emite `seat_opened` y quien maneja la mesa sienta a un personaje nuevo con `session.seat`. El motor no conoce la librería de personajes. En una mesa de menos de 6, los asientos van de 1 a `seats`.

Eventos de sesión, que `finish_hand` y `seat` devuelven.

| type | datos |
|---|---|
| `eliminated` | `seat`, `placement` (en torneo) |
| `seat_opened` | `seat` |
| `seated` | `seat`, `seat_info`, `stack` |
| `level_up` | `level`, `small_blind`, `big_blind`, `ante` |
| `game_over` | `placement` del humano, `winner_seat` |

### Ánimo de los asientos

`finish_hand` actualiza `s.moods`, una tabla `asiento -> calentura` de 0 a 1 que vive en el snapshot. La calentura salta a 1 cuando un asiento pierde 30 ciegas grandes o más en una mano, y a 0,75 cuando pierde en el showdown con escalera o mejor y le costó 10 ciegas grandes o más. Baja 0,0625 por cada mano que el asiento juega, y se borra cuando el asiento se libera. Un snapshot sin `moods` es inválido. El driver pasa la calentura de cada bot a `profiles.tilted`, que la escala con el `tilt` del perfil, así que `decide` no cambia.

### Generadores

La sesión tiene dos generadores independientes, derivados de la semilla con `rng.derive(seed, label)`. `"deal"` mezcla las cartas y `"bots"` alimenta a los rivales. Los dos se guardan en el snapshot. El entrenador no usa un generador de la sesión. `play/table_report.lua` deriva uno para el consejo y `play/hand_review.lua` otro para la revisión a partir de la semilla de la mesa y de la mano, así que activarlo no cambia las cartas que salen.

## play/driver.lua

El driver es Lua puro y está entre `ai` y `ui`. Hace avanzar la mano hasta que le toca al humano o la mano termina.

```lua
driver.human_act(session, action) --> Session, Event[] | nil, err
driver.advance(session, deps)  --> Session, Event[]   juega a los bots hasta el turno del humano o el fin de la mano
                                                     deps = { clock, budget_ms? }, el reloj es obligatorio y budget_ms vale ai/budget.THINK_MS por defecto
```

Lo construye la línea de rivales. La interfaz no llama al driver ni avanza el motor, porque usa los métodos de `Run` a través de `ui/live_source.lua`.

## ai/

```lua
---@class PlayerView                -- lo que ve un jugador, nunca cartas ajenas
---@field seat integer
---@field hole Card[2]
---@field board Card[]
---@field street Street
---@field button integer
---@field blinds { small: integer, big: integer, ante: integer }
---@field pot integer               -- total de todos los pozos más lo apostado en la calle
---@field to_call integer           -- fichas que faltan para igualar
---@field legal LegalActions
---@field seats { seat, stack, committed, status, position, profile_id? }[]
---@field active_opponents integer
---@field history Event[]          -- eventos de la mano, filtrados para este asiento

`position` es `"sb"`, `"bb"`, `"utg"`, `"mp"`, `"co"` o `"btn"`, calculada según la cantidad de jugadores. `profile_id` de cada rival aparece solo cuando se pasa `roster`, como hace el driver con los bots.

---@class Decision
---@field action Action
---@field reason { line: "value"|"bluff"|"draw"|"pot_odds"|"fold_weak"|"trap", equity: number, pot_odds: number, note_key: string }

view.for_seat(state, seat, roster?) --> PlayerView     (en core/engine/view.lua)
---@class Profile                  -- todos los valores van de 0 a 1
---@field id string                 -- uno de profiles.ids(), la única lista de perfiles
---@field vpip number               -- fracción de manos que juega
---@field pfr number                -- fracción de manos que sube antes del flop
---@field three_bet number
---@field aggression number         -- preferencia por apostar o subir frente a pagar
---@field bluff number
---@field cbet number               -- apuesta de continuación en el flop
---@field call_down number          -- tendencia a pagar hasta el final con manos medias
---@field fold_to_pressure number
---@field tilt number               -- cuánto se suelta después de perder un pozo grande
---@field limp number               -- de las manos con las que subiría en un pozo sin subida, cuántas paga en lugar de subir
---@field slowplay number           -- de las manos hechas fuertes en flop y turn, cuántas retiene para cobrar en el river
---@field splash number             -- de las manos flojas, cuántas lanza como apuesta grande sin motivo
---@field reads number              -- qué tanto estrecha los rangos rivales con ranges.estimate sea cual sea la dificultad
---@field balance number            -- qué tanto sigue faroles, tamaños y re-subidas equilibrados y ajustados a la mesa

profiles.get(id)             --> Profile?       datos puros
ranges.estimate(view, seat)  --> Range          rango probable de un rival según su perfil y sus acciones en la mano
profiles.for_seat(id)        --> Profile            el perfil, o el promedio de la población para asientos sin perfil
profiles.ids()               --> string[]
profiles.apply(profile, tweaks) --> Profile
profiles.tilted(profile, heat)  --> Profile         el perfil con la calentura puesta
decide.decide(view, profile, difficulty, rng, clock) --> Decision
```

`ranges.estimate` es el único estimador de rangos. Lo usan los bots y el entrenador, así que el consejo nunca compara tu mano contra una mano al azar cuando el rival ya mostró fuerza. Un bot en difícil lo usa contra todos sus rivales y uno en normal lo usa la mitad de las veces contra quien apostó o subió en la calle. En fácil solo lo usa un perfil con `reads` mayor que cero, y ese perfil lo usa contra todos.

`difficulty` es `"easy"`, `"normal"` o `"hard"`. `decide` siempre devuelve una acción legal y nunca tarda más de 60 ms en el Kindle.

## coach/

```lua
---@class DecisionReview
---@field street Street
---@field chosen Action
---@field verdict "good"|"questionable"|"mistake"
---@field ev table<string, number>   -- EV en fichas de fold, call y raise
---@field equity number
---@field pot_odds number
---@field explain { key: string, params: table }   -- el registro guardado conserva street, chosen, verdict, equity, pot_odds y explain, y descarta ev

analyze.advise(view, rng, clock, budget_ms) --> { equity, pot_odds, recommended: Action, ev, explain }   (en coach/analyze.lua)
analyze.review(hand_record, seat, rng, clock, budget_ms) --> DecisionReview[]
```

El entrenador estima la probabilidad de abandono de cada rival con `profiles.get(view.seats[i].profile_id)` cuando la vista trae el perfil, y con 0,5 cuando no. La mesa y la revisión arman la vista sin roster, así que `ranges.estimate` usa `profiles.for_seat(nil)`, el promedio de la población. Con el entrenador activado, la revisión corre una sola vez al terminar la mano y su resultado se guarda en el registro de la mano. Tiene un presupuesto de 100 ms por mano, repartido entre las decisiones con un mínimo de 10 ms cada una.

## stats/

```lua
---@class HandRecord               -- lo que se guarda por mano
---@field version integer
---@field hand_number integer
---@field mode "cash"|"tournament"
---@field id integer              -- único en toda la carrera
---@field roster { seat, name, character_id? }[]   -- sin perfil ni dificultad de los rivales
---@field events Event[]           -- log completo con las cartas, sin los motivos de los bots
---@field review DecisionReview[]? -- del humano, calculada al terminar la mano

hand_record.build(id, hand, mode_kind, roster) --> HandRecord       copia, sin `reason` y sin números que un archivo no pueda guardar
hand_record.with_review(record, review) --> HandRecord
metrics.compute(hand_records, seat) --> { hands, vpip, pfr, af, wtsd, bb_per_100, coach_accuracy }
metrics.observed(hand_records, character_id) --> { hands, vpip, pfr, af, wtsd }
```

`coach_accuracy` se calcula con las revisiones guardadas y nunca vuelve a correr simulaciones. `metrics.observed` cuenta solo las manos en que ese personaje estuvo repartido y solo con lo que el jugador pudo ver, así que la pantalla de la librería nunca usa el perfil oculto.

## platform/

```lua
storage.load(name)           --> table | nil       name = [%w_]+, un archivo `poker/<name>.lua` en la carpeta de ajustes; un archivo dañado da nil
storage.save(name, data)     --> true | nil, err   escritura atómica, archivo temporal y rename
storage.remove(name)         --> true
clock.now_ms()               --> number
language.effective()         --> "es" | "en"       resuelve la preferencia guardada con el idioma de KOReader
```

## play/

`play/` es Lua puro, con el guardado, el reloj y la semilla inyectados, así que las specs ejercitan el mismo código que corre en el Kindle.

```lua
game.new({ storage, clock, seed, budgets? }) --> Game
game:sit(venue_id, amount) --> Run | nil, err      descuenta el buy-in y guarda
game:resume() --> Run | nil, err                    recupera la mesa; si está dañada devuelve las fichas a la banca
game:close_table(run) --> { venue_id, bought_in, chips, hands, placement?, players, forfeited, backer?, backer_share?, reputation_gain }
game:rest() / game:stake() / game:accept_stake() / game:decline_stake()
game:summary()               --> CareerSummary
game:records() / game:record(id) / game:observed(character_id) / game:toggle_bookmark(id)
game:preferences() / game:set_preference(key, value)  --> { coach = false, pause = true, amounts = "money", welcomed = false, language = "auto" }
game:hall_entries() / game:new_career()
game:academy_progress() / game:save_academy(progress)
run:advance() / run:human_act(action) / run:next_hand() / run:annotate(with_review) / run:advice()
```

`play/game.lua` es la fachada y reparte el trabajo: `play/settings.lua` guarda preferencias y drills, `play/hand_history.lua` el historial y las marcas, `play/hall.lua` el salón de la fama, `play/academy_record.lua` el progreso de la academia, `play/store.lua` lee y escribe los archivos y `play/documents.lua` los valida. La forma de la carrera la valida `career/state.valid`. Los métodos que guardan devuelven `true` o `nil, err`.

Archivos con `version = 1`, salvo `career` con `version = 2`. Una versión desconocida o un archivo dañado se ignora y el juego sigue con valores por defecto. Una carrera que no se puede leer se copia a `career_bad` y se reemplaza con `career_synced`, la copia del último guardado con fsync. Si esa copia tampoco sirve, empieza otra carrera.

| Archivo | Contenido |
|---|---|
| `career` | carrera, mesa en curso con su snapshot (se guarda al repartir, con cada acción del humano y al terminar la mano; las de los bots esperan a la siguiente acción del humano o a que el Kindle se duerma), última sesión y número de mesas |
| `history` y `history_<n>` | anillo de 500 manos en archivos de 3 manos, así que guardar una mano escribe 3 manos y nunca todo el anillo. Un índice que abarca más archivos que el anillo se descarta |
| `hall` | salón de la fama, hasta 20 carreras |
| `settings` | preferencias (entrenador, pausa, montos, bienvenida e idioma), progreso de los drills y carreras iniciadas |
| `bookmarks` | ids de las manos marcadas, hasta 200 |
| `academy` | rating por habilidad, lugar en cada nivel, cola de repaso, causas de error, lecciones leídas y exámenes. Se lee la primera vez que se abre la academia, y si no existe se arma con el progreso de los drills |

El dinero va primero. Al terminar una mano la función `settle_hand` de `play/table_run.lua` guarda la banca y la mesa juntas, y recién después corren la revisión del entrenador y el historial. El entrenador en vivo y la revisión leen la mano con `view.for_seat` sin roster, así que `ranges.estimate` usa `profiles.for_seat(nil)` y nunca el perfil oculto del rival.

## academy/

Lua puro, solo depende de `core` y `coach`. El formato de los datos está en `docs/specs/2026-12-10-academy-design.md`.

```lua
dataset.new(load?)                  --> Dataset   por defecto lee poker/academy/data/ y solo deja en memoria el nivel en uso
data:families() / data:level(family, n) / data:find(id)
data:modules() / data:module("01") / data:lesson("01", n)
grade.check(step, answer)           --> { correct, mistake?, why? }
grade.solution(step, picked)        --> { cards = set, seats = set }
progress.answer(state, result)      --> state nuevo, cambio de rating
progress.due(state, today)          --> ids para repasar
live.exercise(family, rng, t)       --> un ejercicio con la forma del dataset
schema.exercise(e, family, level)   --> lista de problemas, vacía si está bien
```

`schema` corre desde las specs sobre todos los datos, así que el plugin confía en lo que lee.

Un archivo de datos que no existe se lee como vacío. Uno roto lanza error, para que el repaso no lo tome por ejercicios borrados.

## ui/

La interfaz consume los contratos anteriores y no expone nada a otras capas. `ui/app.lua` conecta `play/game` con las pantallas de KOReader a través de `ui/gateway.lua` (datos del hub), `ui/live_source.lua` (la mesa) y `ui/table_app.lua` (el controlador de la mesa). Las pantallas reciben datos ya preparados (`TableModel`) y nunca llaman al motor directamente. Todo callback de KOReader que corre lógica de juego pasa por `ui/guard.lua`: un error muestra un mensaje y deja lo guardado como estaba.

Justicia. En la mesa un rival muestra solo su nombre. La librería muestra nombre, edad, origen, biografía, el récord del jugador y "Lo que viste", que sale de `metrics.observed`. El gateway entrega los personajes sin `nickname`, `profile_id`, `difficulty` ni `tweaks`, y `ui/live_source.lua` saca el `reason` de cada evento. `spec/ui/fairness_spec.lua` recorre los modelos de la mesa y de la librería buscando esos datos.

```lua
---@class TableModel               -- todo lo que la mesa necesita para dibujarse
---@field header { hand_number, blinds_text, text, field_text?, in_the_money }
---@field seats SeatModel[]        -- solo el nombre del rival, stack, apuesta, estado, cartas visibles, is_button
---@field board Card[]
---@field pot integer
---@field hero { cards, stack, coach? }
---@field actions ActionButton[]
---@field pending_events Event[]   -- eventos a mostrar en este refresco

presenter.table_model(session, state, settings, turn) --> TableModel   (ui/presenter.lua, Lua puro, con tests)
```

`ui/presenter.lua` es Lua puro y tiene tests, así que la lógica de qué se muestra queda probada aunque el dibujo no lo esté.

### Ritmo y refresco

La acción del humano se dibuja enseguida, en menos de 300 ms. Después, si hay rivales que actúan, la pantalla espera una sola pausa de 300 a 600 ms para todo el grupo y dibuja todas sus acciones en un refresco. `pending_events` trae ese grupo. La pausa se puede desactivar y no cuenta para el límite de 300 ms, porque es ritmo y no demora de cálculo.

## Piezas compartidas y sus dueños

| Pieza | Dueño | Notas |
|---|---|---|
| `core/combos.lua` | Línea 1 | Las 1326 combinaciones en orden canónico, `cards(index)` devuelve las dos cartas con `c1 < c2`, y las 169 clases de mano. Orden de clases: pares de AA a 22, después suited y después offsuit, cada grupo de mayor a menor. |
| `ai/data/preflop_equity.lua` y `tools/gen_preflop.lua` | Línea 1 | `[class_index][opponents] = equity`, con opponents de 1 a 5. |
| `i18n/es/<prefijo>.lua` y `i18n/en/<prefijo>.lua` | Cada línea, su prefijo | Prefijos `hand.`, `coach.` y `ui.`, con las mismas claves en los dos idiomas (`spec/i18n/parity_spec.lua`). `i18n/init.lua` los une. Los parámetros son tablas con nombre, por ejemplo `{ high = "A", low = "8" }`. |
| `i18n/locale.lua` | Línea 5 | Los formatos de número de cada idioma: `chips`, `money`, `percent`, `decimal` y `ordinal`. Un valor que se redondea a cero no lleva signo. |
| `platform/`, `main.lua`, `tools/deploy.sh` | Línea 5 | `main.lua` registra un solo ítem en el menú, con la clave `poker`, un `callback` directo y sin submenú. Así el launcher de ZenOS lo toma como una sola entrada, igual que a Ink Knight. |
| `play/driver.lua` | Línea 3 | |
| `Makefile`, `.luacheckrc`, `spec/architecture_spec.lua`, `spec/support/freeze.lua` | Base | Se hacen antes de abrir las líneas, y `make check` pasa en la Mac antes de que se abra ninguna línea. |
| `spec/fixtures/` | Base | Un `HandState`, su lista de `Event` y un `HandRecord` reales, escritos a mano y validados. Las líneas de interfaz, entrenador y estadísticas programan contra estos ejemplos hasta que el motor esté listo. |

## Dinero

Todo el dinero es un entero en centavos de dólar. Una ficha es un centavo, así que las apuestas del motor ya son dinero. `ui/format.lua` muestra `1250` como `USD 12,50` en español y `USD 12.50` en inglés.

## ai/library.lua

```lua
---@class Character
---@field id string                 -- "ch_001" .. "ch_100", estable para siempre
---@field name string
---@field nickname string
---@field age integer
---@field origin string
---@field bio string                -- dos líneas, en español o en inglés según el idioma pedido
---@field profile_id string         -- perfil base de ai/profiles.lua
---@field tweaks table<string, number>  -- ajustes sobre el perfil base, mismas claves que Profile
---@field difficulty "easy"|"normal"|"hard"
---@field venues string[]           -- ids de lugares donde aparece

library.all()                --> Character[]       100 personajes, datos y textos en español en ai/data/characters.lua, textos en inglés en characters_en.lua
library.get(id)              --> Character?
library.for_venue(venue_id)  --> Character[]
library.profile_for(character) --> Profile         perfil base con los ajustes aplicados
```

`SeatInfo` de un bot incluye `character_id`, y `profile_id` sigue siendo el perfil base.

## career/

```lua
---@class Venue
---@field id string
---@field name string
---@field intro string
---@field kind "cash"|"tournament"
---@field stage string              -- recreational, local_regular, professional, international, high_stakes, elite
---@field small_blind integer       -- centavos
---@field big_blind integer
---@field buy_in { min: integer, max: integer }
---@field rake { percent: number, cap: integer }?
---@field unlock_bankroll integer   -- banca necesaria para desbloquearlo
---@field reputation integer?       -- puntos de reputación necesarios además de la banca
---@field invitation boolean?       -- solo se abre con la invitación de un habitual
---@field seats integer
---@field fee integer?              -- torneo: parte de la entrada que se queda la casa
---@field field integer?            -- torneo: jugadores inscriptos
---@field starting_stack integer?   -- torneo: fichas iniciales, que no son dinero
---@field paid_fraction number?     -- torneo: parte del campo que cobra
---@field weekday integer?          -- torneo: único día de la semana en que se juega, 1 es lunes

---@class CareerState
---@field version integer           -- 2
---@field id string
---@field seed integer
---@field bankroll integer          -- centavos
---@field peak_bankroll integer     -- el escalón se deriva de este valor
---@field hands integer
---@field biggest_pot integer
---@field unlocked_venues table<string, boolean>
---@field met table<string, { hands: integer, net: integer }>   -- récord por personaje
---@field trophies { venue_id: string, hand_number: integer }[]
---@field busted_by table<string, integer>
---@field over boolean
---@field day integer               -- cada sesión de mesa y cada descanso suma uno
---@field reputation integer
---@field invitations table<string, string>   -- venue_id -> character_id que invitó
---@field news table[]              -- hasta 8 invitaciones con su día, se muestran las 2 más nuevas de los últimos 3 días
---@field results table[]           -- hasta 10 resultados de torneo
---@field stake table?              -- { phase = "offered"|"active", backer, venue_id, entry }
---@field last_stake_day integer?

venues.all()                 --> Venue[]           números y textos en español en career/data/venues.lua, textos en inglés en venues_en.lua
venues.prize_pool(venue)     --> integer           field * (entrada - fee)
payouts.places(venue)        --> integer           floor(field * paid_fraction)
payouts.prize(venue, place)  --> integer           curva descendente que suma el pozo exacto, 0 fuera de premios
state.new(seed, stamp?)      --> CareerState       banca inicial 20000
state.valid(career)          --> boolean           la forma que `play/documents` exige al leer un archivo
career.sit(state, venue_id, amount) --> CareerState | nil, err   descuenta el buy-in; con un stake activo la entrada es 0
career.leave(state, venue_id, chips, hands) --> CareerState      devuelve las fichas a la banca y suma reputación de sesión
career.pass_day(state) / career.rest(state) --> CareerState, Event[]
record.apply(state, hand_record, session_events?) --> CareerState, Event[]  récords, reputación, premios, desbloqueos y trofeos
career.check_over(state)     --> CareerState, boolean   ofrece un stake antes de terminar si hay reputación y un conocido
staking.accept(state) / career.decline_stake(state)
career.summary(state)        --> CareerSummary                   para la pantalla de fin y el salón de la fama: id, banca, pico, manos, pozo mayor, trofeos, lugares abiertos, personajes conocidos, `busted_by` (personaje -> veces), reputación y `days`
tables.build(state, venue_id, rng) --> ModeConfig, SeatInfo[]   elige personajes de library.for_venue y pide la escalera de `blinds`
tables.replace_busted(state, session, venue_id, rng, extra?) --> SeatInfo, stack   un personaje nuevo para un asiento libre
```

Módulos puros de `career/`.

| Módulo | Qué decide |
|---|---|
| `stages` | el escalón según la banca máxima, y qué banca pide el siguiente |
| `access` | qué bloquea un lugar: banca, reputación o invitación |
| `reputation` | puntos por torneo (10, 4 o 2 por escalón según gane, llegue a la mesa final o cobre), por sesión ganada y por pozos grandes |
| `invitations` | un habitual del lugar con 150 manos juntos invita cuando alcanza la reputación |
| `calendar` | día de la semana y si un torneo corre hoy |
| `payouts` | puestos pagos y premio de cada puesto |
| `blinds` | única fuente de la escalera de ciegas de un torneo, que deja unas 15 ciegas grandes por jugador en la mesa final |
| `field` | el campo del torneo: cuántos quedan, caídas por mano en otras mesas y fichas de los reingresos |
| `staking` | oferta, aceptación y reparto del premio a medias, con 14 días de espera entre ofertas |
| `news` | las invitaciones que el hub cuenta |
| `progress` | recalcula pico, invitaciones y desbloqueos después de cada cambio |
| `state` | la carrera inicial y la validación de su forma |
| `record` | aplica una mano a la carrera |
| `tables` | arma la mesa y los reemplazos |

Eventos de carrera.

| type | datos |
|---|---|
| `invited` | `venue_id`, `character_id` |
| `tournament_result` | `venue_id`, `placement`, `field`, `prize`, `backer_share`, `backer` |

El rake se descuenta del pozo en `pot_awarded` cuando el `ModeConfig` lo trae, con `rake = { percent, cap }` y la regla de "sin flop no hay rake". Lo implementa la línea 2.

## coach/drills.lua

```lua
---@class Drill
---@field kind "pot_odds"|"preflop_open"|"best_hand"|"equity_guess"
---@field prompt { key: string, params: table }
---@field spot table                -- cartas, pozo, apuesta, posición, según el tipo
---@field options { id: string, label_key: string }[]
---@field answer string             -- id de la opción correcta

drills.generate(kind, rng)   --> Drill
drills.check(drill, option_id) --> { correct: boolean, explain: { key: string, params: table } }
```
