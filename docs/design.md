# Kindle Poker, diseño

Un Texas Hold'em sin conexión para KOReader que sirve para jugar por diversión y para aprender a jugar bien. Hoy no existe ningún plugin de poker para KOReader, y los juegos de cartas que hay tienen interfaces de menú o rivales sin carácter. Este plugin quiere sentirse como una mesa real en una pantalla de tinta electrónica, con rivales que se notan distintos y un entrenador que explica cada decisión con números.

El dispositivo de referencia es un Kindle Basic 3 (KT4, 2019), con pantalla de 600 × 800 a 167 ppi, táctil, en escala de grises, 512 MB de RAM, firmware 5.18.1 y KOReader 2026.07 con ZenOS. Lo que anda fluido ahí anda fluido en cualquier lector más nuevo.

## Objetivos

- Jugar manos completas de No-Limit Hold'em contra 1 a 5 rivales, en mesas de hasta 6 jugadores.
- Ofrecer dos modos, una mesa de cash con recompra y un torneo con niveles de ciegas crecientes.
- Tener rivales con personalidad propia y nivel de dificultad configurable, que decidan rápido y puedan explicar sus decisiones.
- Incluir un entrenador que, antes de actuar, muestra pot odds y equity, y después de la mano califica cada decisión con su EV estimado.
- Guardar el historial de manos y las estadísticas del jugador, y retomar la partida exactamente donde quedó.
- Mantener un código de nivel senior, con un núcleo puro, probado y medido.

## No objetivos

- Juego online, dinero real o fichas compradas.
- Otras variantes como Omaha, Stud o Limit.
- Animaciones, sonido o color. Una pantalla en color se ve igual que una en gris.
- Un bot que juega con una estrategia resuelta por computadora (tipo CFR). Pesa demasiado, sirve casi solo para uno contra uno y no explica sus decisiones.

## Anti-objetivos

El plugin fracasa, aunque funcione, si pasa alguna de estas cosas.

- Una acción del jugador tarda más de medio segundo en verse en pantalla.
- La pantalla parpadea en cada jugada o queda llena de restos de imágenes anteriores.
- Los rivales se sienten iguales entre sí o hacen jugadas absurdas que un principiante detecta.
- El entrenador da consejos que contradicen la matemática.
- Una mano se pierde porque el Kindle se durmió.
- El plugin aparece en ZenOS como varias entradas o depende de carpetas compartidas con otros plugins.

## Enfoques considerados

| Enfoque | Ventaja | Costo |
|---|---|---|
| **A. Núcleo en Lua puro más interfaz dibujada a mano** | El núcleo se prueba en la Mac con miles de manos, y núcleo e interfaz se construyen en paralelo. La mesa se ve como una mesa. | Dibujar a mano lleva más trabajo que usar widgets. |
| B. Interfaz con widgets estándar de KOReader | Sale más rápido. | Se ve como un menú de configuración. |
| C. Programa en C para la equity | Es más rápido. | Hay que compilarlo para ARM y mantenerlo, y LuaJIT ya alcanza. |

El usuario eligió **A**. Ink Knight, el plugin de ajedrez instalado, usa el mismo modelo de dibujo directo con `ffi/blitbuffer` y control explícito del refresco.

## Restricciones

- KOReader ejecuta LuaJIT 2.1, con semántica de Lua 5.1. Para operaciones de bits se usa la librería `bit`, porque no existen los operadores de Lua 5.3.
- El plugin es autocontenido en `poker.koplugin/` y no comparte código con otros plugins.
- El núcleo no puede cargar módulos de KOReader. Un test lo verifica.
- La memoria total del plugin en uso queda por debajo de 20 MB. Por eso no se usan las tablas de evaluación de 130 MB que usan otros evaluadores.

## Arquitectura

```
kindle-poker/                        repo
├── poker.koplugin/                  lo único que se copia al Kindle
│   ├── _meta.lua
│   ├── main.lua                     registra la entrada del menú y abre la app
│   ├── core/                        Lua puro
│   │   ├── cards.lua                carta = entero 0..51, mazo, notación "As", "Td"
│   │   ├── rng.lua                  generador con semilla (xoshiro128**)
│   │   ├── clock.lua                relojes falsos para tests y bots
│   │   ├── util.lua                 copy, merge, round, clamp, memo y el resto de los helpers
│   │   ├── evaluator.lua            mejor mano de 5 a 7 cartas → rango entero comparable
│   │   ├── equity.lua               Monte Carlo con presupuesto de tiempo y rangos rivales
│   │   └── engine/
│   │       ├── state.lua            estado de una mano
│   │       ├── actions.lua          acciones legales, raise mínimo, all-in
│   │       ├── pots.lua             pozo principal y pozos laterales
│   │       ├── reducer.lua          apply(state, action) → estado nuevo + eventos
│   │       └── session.lua          manos sucesivas, botón, ciegas, eliminados
│   ├── modes/                       cash.lua, tournament.lua
│   ├── ai/                          profiles.lua, ranges.lua, decide.lua
│   ├── coach/                       analyze.lua, feedback.lua
│   ├── stats/                       history.lua, metrics.lua
│   ├── career/                      reglas de la carrera: state, blinds, staking, tables
│   ├── play/                        driver.lua, game.lua y sus partes: settings, hand_history, hall, store
│   ├── ui/                          app.lua, screens/, draw/, refresh.lua
│   ├── platform/                    storage.lua, clock.lua, language.lua
│   └── i18n/                        init.lua, locale.lua, es/ y en/
├── spec/                            tests con busted
├── tools/                           simulador bot contra bot, benchmarks, deploy
└── docs/                            design.md, plan.md, decisions/
```

### Capas y dependencias

Las dependencias van en una sola dirección.

```
ui ──► play ──► career ──► modes, ai, stats ──► core
ui ──► platform ──► i18n
```

`core` no depende de nadie. `modes`, `ai` y `stats` dependen solo de `core`, y `coach` de `core` y `ai`. `career` guarda las reglas de dinero y usa `core`, `modes`, `ai` y `stats`. `play` une el motor con los rivales y la carrera, y es Lua puro. `i18n` no depende de nadie y `platform` solo de `i18n`. Solo `ui` y `platform` cargan módulos de KOReader. `spec/architecture_spec.lua` lee los `require` de cada archivo y falla si alguno rompe estas reglas.

### El motor como reducer

El estado de una mano es una tabla de datos que nadie modifica en su lugar. `reducer.apply(state, action)` valida la acción, devuelve un estado nuevo y una lista de eventos como `posted_blind`, `dealt`, `bet`, `folded`, `street_ended` y `pot_awarded`. Una acción ilegal devuelve un error y no cambia nada.

Esta forma da tres cosas sin costo extra. El historial de manos es la lista de eventos guardada. Una mano se puede repetir paso a paso, y el entrenador la recorre así. La interfaz recibe los eventos de todos los rivales que actúan entre dos turnos del jugador y los dibuja en un solo refresco.

Los tests congelan los estados con una metatabla que falla ante cualquier escritura, así que una mutación accidental rompe un test. En producción no hay metatabla y no hay costo.

### Rendimiento

El evaluador, la equity y las decisiones de los bots son el camino caliente. Ahí se permite mutar tablas locales reutilizadas y evitar crear tablas dentro de los bucles, porque la recolección de basura de LuaJIT en un procesador de 1 GHz es lo que más cuesta. Cada excepción a la inmutabilidad lleva un comentario con el motivo.

| Medida | Objetivo en la Mac | Objetivo en el Kindle |
|---|---|---|
| Evaluaciones de 7 cartas por segundo | ≥ 5 millones | ≥ 300 mil |
| Equity para el entrenador | 150 ms de presupuesto | 150 ms, unas 3 000 simulaciones, error de ±1% |
| Decisión de un bot | < 5 ms | < 60 ms |
| Acción del jugador hasta verla en pantalla | | < 300 ms |
| Memoria del plugin en uso | | < 20 MB |

`tools/bench.lua` mide las tres primeras filas y `make bench` las imprime. Las de pantalla se miden en el Kindle con un registro de tiempos que se activa en la configuración.

## Componentes

### Cartas, generador y evaluador

Una carta es un entero de 0 a 51, con el rango en la parte alta y el palo en la baja. El generador es xoshiro128** con semilla, así que una semilla reproduce todas las cartas de una sesión.

El evaluador recibe 5, 6 o 7 cartas y devuelve un entero, donde un número mayor es una mano mejor. Usa máscaras de bits de 13 rangos por palo para detectar color y escalera, y conteos por rango para pares, tríos y póker. Para nombrar la mano ("doble par, ases y ochos") hay una función aparte que no está en el camino caliente.

El evaluador se valida enumerando las 2 598 960 manos de 5 cartas y comparando la cantidad de cada categoría con los valores conocidos, por ejemplo 40 escaleras de color, 624 pókers y 1 302 540 cartas altas.

### Equity

`equity.estimate(hero, board, opponents, budget_ms)` reparte al azar las cartas que faltan, evalúa y cuenta victorias y empates. Cada rival puede ser una mano al azar o un rango ponderado. Corta cuando se acaba el presupuesto y devuelve la equity, la cantidad de simulaciones y el error estándar. Cuando la cantidad de repartos posibles entra en el presupuesto según la velocidad medida del evaluador, enumera todo en lugar de simular, porque así el resultado es exacto. En el river siempre entra. En el turn contra una mano al azar son unas 91 000 evaluaciones, así que depende de la velocidad real del Kindle.

La equity antes del flop de las 169 manos iniciales contra 1 a 5 rivales al azar está precalculada en `ai/data/preflop_equity.lua`, generada por `tools/gen_preflop.lua`.

### Rivales

Una personalidad es un conjunto de datos y no código. Cada perfil tiene un rango de manos que juega, frecuencias de subida y de farol, un factor de agresión y una tendencia a pagar. Hay diez perfiles base, todos del mismo modelo de parámetros. Cada uno tiene un patrón que un jugador atento nota en 20 a 50 manos, y la interfaz nunca muestra el nombre del perfil en la mesa.

| Perfil | VPIP / PFR | Cómo se lee |
|---|---|---|
| Roca | 12 / 9 | Juega muy pocas manos y casi nunca farolea. |
| Tiburón (TAG) | 22 / 18 | Juega pocas manos y las juega fuerte. |
| Loco (LAG) | 34 / 26 | Juega muchas manos y presiona con subidas. |
| Calling station | 45 / 8 | Paga casi todo y casi nunca sube, y a veces solo iguala la ciega. |
| Maníaco | 60 / 40 | Sube con cualquier cosa. |
| Nit | 8 / 6 | Solo entra con premium y abandona ante cualquier presión salvo mano muy fuerte. |
| Ballena | 55 / 6 | Iguala la ciega con casi todo, paga de más y de tanto en tanto lanza una apuesta enorme con nada. |
| Trampero | 20 / 12 | Pasa las manos fuertes en flop y turn y después sube o apuesta grande en el river, así que su agresividad tardía es fuerza. |
| Tilter | 22 / 18 | Juega como un TAG hasta que pierde un pozo grande, y entonces se vuelve suelto y agresivo por unas 16 manos. |
| Pro | 24 / 20 | Siempre estima los rangos rivales, mezcla faroles y tamaños, sube más desde posición y ajusta a lo que ve en la mesa. |

El ánimo del tilter vive en la sesión, y el `tilt` de cada perfil dice cuánto se nota en él, así que también afecta un poco a los demás.

La dificultad es independiente del perfil y controla cuánto ruido hay en la lectura de la equity, si el bot estima el rango del rival o lo trata como mano al azar, y si ajusta el tamaño de sus apuestas al pozo. Un tiburón fácil comete errores de tiburón, y un tiburón difícil casi no comete errores.

`decide(view, profile, difficulty, rng)` recibe solo lo que el bot puede ver, nunca las cartas de los demás, y devuelve una acción con su motivo, por ejemplo `{ action = "raise", amount = 120, reason = { equity = 0.62, pot_odds = 0.25, line = "value" } }`. El motivo alimenta el botón "¿Por qué hizo eso?" del entrenador.

Los rivales tienen nombres y un apodo que muestra su estilo, para que se reconozcan en la mesa.

### Entrenador

El entrenador tiene dos momentos.

1. **En vivo**, que es opcional y se activa con un botón. Antes de que actúes muestra tu equity, las pot odds de pagar y la acción que recomienda con una frase corta.
2. **Revisión** al terminar la mano. Recorre tus decisiones y marca cada una como buena, dudosa o error, con el EV estimado de cada alternativa en fichas y en ciegas grandes.

El EV de pagar se calcula como `equity × (pozo + apuesta) − (1 − equity) × apuesta`. El EV de subir agrega la probabilidad de que el rival abandone, estimada con su perfil. Los textos explican la cuenta con los números de la mano, para que el jugador aprenda la idea y no solo el veredicto.

Durante la mano, tocar a un rival muestra su motivo de la última acción. Esto solo se habilita en modo entrenamiento, para no regalar información en una partida normal.

### Modos

**Cash.** Se juega con ciegas fijas y 100 ciegas grandes de inicio. Si te quedás sin fichas podés recomprar, y los rivales eliminados se reemplazan por otros.

**Torneo.** Todos empiezan con las mismas fichas y las ciegas suben cada N manos según una estructura predefinida. El último en pie gana, y al final se muestra tu puesto.

### Historial y estadísticas

El historial guarda las últimas 500 manos como listas de eventos compactas, en un buffer circular. Cada mano se puede ver resumida o repetir paso a paso.

Las estadísticas se calculan a partir del historial e incluyen manos jugadas, VPIP, PFR, factor de agresión, porcentaje de manos que llegan al showdown, ganancia en ciegas grandes cada 100 manos y precisión según el entrenador.

### Guardado

`platform/storage.lua` usa `LuaSettings` de KOReader y escribe en `koreader/settings/poker/`, con un archivo para la configuración, otro para la sesión en curso y otro para el historial. La sesión se guarda después de cada acción, porque el Kindle se duerme sin avisar. El estado guardado incluye la semilla y la posición del generador, así que al volver la mano sigue exactamente igual. Cada archivo lleva un número de versión para poder migrar formatos.

## Carrera, personajes y academia

### Carrera

La carrera es el modo principal. Arrancás con una banca de USD 200 y elegís en qué mesa sentarte. Hay 14 mesas de cash y 6 torneos, desde la cocina de Marta con ciegas de USD 0,10/0,25 hasta salas privadas de miles de dólares. Cada lugar tiene un buy-in mínimo y máximo, y los casinos cobran rake como en la vida real.

La banca se guarda siempre. Cuando te levantás de una mesa, tus fichas vuelven a la banca. Si la banca no alcanza para el buy-in más barato, la carrera termina, salvo que alguien te ofrezca un stake. Ves un resumen con la banca máxima, las manos jugadas, el pozo más grande y los rivales que te fundieron, y empezás una carrera nueva. Las carreras terminadas quedan en un salón de la fama.

Seis escalones ordenan la carrera: Recreativo, Habitual local, Profesional, Internacional, Alto riesgo y Élite. El escalón sale de la banca máxima, y el hub dice qué banca pide el siguiente. Un lugar se abre con banca, y los de más arriba piden también reputación. Las partidas privadas se abren solo con la invitación de un habitual que juegue ahí y haya jugado al menos 150 manos con vos.

La reputación son puntos enteros. Salen de cobrar en un torneo (2 por escalón), llegar a su mesa final (4) o ganarlo (10), de terminar una sesión de cash en positivo y de ganar pozos de 50 ciegas grandes o más. Ganar un torneo da un trofeo.

Cada sesión de mesa avanza un día, y el hub tiene "Descansar un día". Los torneos corren un solo día de la semana, así que un torneo cerrado dice cuándo abre.

En un torneo jugás en una mesa de seis con el motor real. El resto del campo es un modelo estadístico barato. Cada mano, cada otra mesa pierde a lo sumo un jugador, con una chance que crece con las ciegas contra el stack promedio. Los asientos que se liberan se llenan con personajes del torneo y un stack cercano al promedio mientras queden jugadores esperando, y los últimos seis forman la mesa final. Las ciegas suben cada seis manos hasta dejar unas 15 ciegas grandes por jugador en la mesa final. Pagan floor(campo por 15%) puestos con una curva descendente que suma el pozo exacto, y el último puesto pago gana más que la entrada. Salir a mitad de un torneo pierde la entrada y pide confirmación.

Con la banca por debajo del buy-in más barato y reputación suficiente, un conocido con más de 30 manos juntos puede pagar la entrada de un torneo a cambio de la mitad del premio. Aceptás o rechazás. Rechazar o salir sin premio termina la carrera, y no hay otra oferta durante 14 días.

Todo el dinero se guarda en centavos enteros, y una ficha equivale a un centavo, así que el motor nunca maneja fracciones.

### Personajes

Hay 100 personajes, cada uno con nombre, apodo, edad, de dónde viene, una biografía de dos líneas y una forma de jugar. Su forma de jugar es un perfil base con ajustes propios, así que dos agresivos no juegan igual. Cada personaje frecuenta ciertos lugares según su banca, y te lo cruzás ahí. La primera vez que te sentás con uno queda desbloqueado en la librería, con tu récord contra él.

### Academia

Enseña desde cero a alguien que nunca jugó. Cada ejercicio dibuja la situación completa, con las cartas y la mesa, y la respuesta se da tocando una opción, unas cartas o un asiento. Al responder se marcan las cartas correctas y se explica el error. Se puede reintentar o ver la solución, y el ejercicio cuenta una sola vez, en el primer intento.

Los ejercicios vienen generados desde la Mac en `poker/academy/data/`. Tres habilidades se generan en el Kindle con los drills del entrenador (pot odds, apertura preflop y equity). Cada habilidad tiene un rating que sube o baja según el nivel del ejercicio y decide el nivel del siguiente. Un ejercicio fallado vuelve al día siguiente, y cada vez que se resuelve tarda más en volver (3 y 7 días) hasta salir de la cola. Los módulos son lecciones en orden, y al leerlas todas se abre un examen de 10 ejercicios que se aprueba con el 80%.

El detalle del formato de datos está en `docs/specs/2026-12-10-academy-design.md`.

## Interfaz

### Pantalla de la mesa

La mesa usa el Kindle en vertical, con hasta 6 asientos.

```
┌──────────────────────────────┐
│ Mano 24 · Ciegas 10/20  ⏸ ☰ │
├──────────────────────────────┤
│   Rocío(Roca)  Tomás(Loco)    │
│    1.240  ✓     980  +60      │
│                               │
│ Lucas(TAG)           Ana(Call)│
│  2.100 fold          760  ··· │
│                               │
│     [A♠][K♦][7♣][  ][  ]      │
│         Pozo 340              │
│                               │
│         Mario(Maníaco)        │
│           1.500  BTN          │
├──────────────────────────────┤
│ Vos  [Q♥][Q♣]   1.180         │
│ Equity 68% · Pot odds 22%     │  solo con el entrenador
├──────────────────────────────┤
│  NO IR   PAGAR 60   SUBIR ▸   │
└──────────────────────────────┘
```

Las cartas se dibujan grandes, con el rango y el símbolo del palo. Para distinguir palos sin color, corazones y diamantes van con el símbolo en contorno, y picas y tréboles en relleno. "Subir" abre una barra con tamaños rápidos (½ pozo, ⅔, pozo, all-in) y un ajuste fino.

### Refresco de la pantalla

- Una acción del jugador y las de los rivales que siguen se dibujan en un solo refresco parcial rápido.
- Al terminar cada mano hay un refresco completo, que limpia los restos de imágenes anteriores.
- Los rivales "piensan" con una pausa de 300 a 600 ms, que no recalcula nada y solo da ritmo. Se puede desactivar.

### Pantallas

Hay cinco pantallas. Inicio, para elegir modo, rivales y dificultad, y para retomar la partida. Mesa. Revisión de la mano. Historial. Estadísticas.

### Idioma

La interfaz está en español rioplatense y en inglés. La preferencia `language` vale `auto`, `es` o `en`, y `auto` sigue el idioma de KOReader. Un jugador que ya tenía manos antes de que existiera la preferencia sigue en español. Cambiar el idioma desde Ajustes reabre el hub, y ninguna pantalla mezcla los dos. Los números se formatean en `i18n/locale.lua`, con punto de miles en español y coma en inglés. El entrenador y los drills no conocen el idioma, así que sus números salen como valores etiquetados, por ejemplo `{ chips = 1250 }` o `{ pct = 0.62 }`, y `i18n` los formatea al armar el texto. La terminología de poker se mantiene en su forma habitual cuando es la que usan los jugadores, como "flop", "river" o "all-in".

### Experiencia de usuario

La interfaz tiene que parecer diseñada para este Kindle y no generada en serie. Cada regla de esta lista se puede verificar mirando la pantalla.

- **Una mano se juega con el pulgar.** Todo botón de acción mide al menos 9 mm de alto, unos 60 píxeles en este Kindle. Los botones de la acción principal están abajo, donde llega el pulgar.
- **La jerarquía se lee de un vistazo.** Lo más grande es tu mano y el botón de la acción que te toca. Después vienen el pozo y las cartas comunitarias. Los rivales van en tamaño menor. No hay más de tres tamaños de letra en la mesa.
- **El blanco hace el trabajo.** No hay recuadros alrededor de todo, ni sombras, ni degradés, ni íconos decorativos. Las líneas aparecen solo para separar zonas que el ojo podría confundir.
- **Cada número tiene una sola forma.** Las fichas se muestran con separador de miles, "1.240", y nunca como "1.2k". Los porcentajes no llevan decimales, salvo en la revisión del entrenador.
- **El texto es corto y concreto.** Un botón dice lo que hace con la cifra, como "Pagar 60". Los mensajes del entrenador nombran la cuenta de la mano, por ejemplo "Necesitás ganar 22% de las veces para que pagar convenga, y ganás 68%". Ningún texto dice "¡Excelente jugada!" ni lleva signos de exclamación.
- **Lo que acaba de pasar siempre está a la vista.** La última acción de cada rival queda escrita junto a su asiento hasta la calle siguiente, así nadie se pierde una subida porque la pantalla cambió.
- **Nada se pierde por un toque.** Abandonar con la opción de pasar gratis pide confirmación, y ir all-in también. Ninguna otra acción la pide.
- **Las pantallas secundarias son tranquilas.** El historial y las estadísticas usan listas simples de KOReader con letra legible, sin gráficos que la tinta electrónica muestre mal. La única excepción es una línea de ganancias acumuladas en estadísticas.
- **Se prueba en el dispositivo.** Cada pantalla se revisa con capturas del Kindle real, que se guardan en `docs/screens/`, antes de darla por terminada.

## Calidad

- Los tests cubren lo que puede romperse en silencio y nada más. Eso es el evaluador contra la enumeración completa, el motor con tests de propiedades, los pozos laterales, la carrera y el guardado. No hay metas de cobertura ni tests que repiten la implementación.
- `make check` corre luacheck, el test de arquitectura y busted.
- Hay tests de propiedades sobre el motor, con miles de manos al azar. Las fichas totales se conservan, toda acción aplicada es legal, toda mano termina, y el pozo repartido es igual al pozo apostado.
- `tools/simulate.lua` juega 100 000 manos de bots contra bots sin interfaz. Sirve para detectar errores y para calibrar los perfiles, porque cada perfil tiene que mostrar un VPIP y un PFR dentro de su rango objetivo.
- El estilo del código sigue las reglas del usuario, adaptadas a Lua. Funciones de 20 líneas o menos, constantes con nombre, retornos tempranos, módulos que exportan una tabla local y ningún global. Los comentarios solo explican por qué algo es como es.
- `make deploy` copia `poker.koplugin/` al Kindle por el SSH de KOReader, con la misma clave que usa `kindle-tools`, y reinicia KOReader.

## Orden de construcción

Antes de la base hay una prueba corta en el Kindle real, que se descarta después. Mide la velocidad del evaluador con el LuaJIT de KOReader, dibuja la mesa estática, prueba un refresco rápido y uno completo, verifica los símbolos de los palos y el tamaño de los botones, y confirma que ZenOS muestra una sola entrada. Los objetivos de rendimiento de este documento se ajustan con esas mediciones.


Las firmas, las formas de los datos y las garantías de cada módulo están en `docs/contracts.md`. Cada línea la construye un subagente distinto, en su propio worktree, contra esos contratos y no contra el código de otra línea.

Primero se construye una base corta y compartida, con `cards`, `rng`, la forma del estado y la lista de eventos. Después cinco líneas avanzan en paralelo, cada una con sus tests.

1. Evaluador y equity.
2. Motor, pozos, sesión y modos.
3. Rivales, que trabajan contra el motor con datos de prueba hasta que el motor esté listo.
4. Entrenador, historial y estadísticas.
5. Interfaz, que dibuja la mesa con estados de ejemplo hasta conectarse al motor.

Cada línea se integra apenas pasa sus tests y el simulador de bots contra bots, sin esperar a las demás. Al final se calibran los perfiles con el simulador y se prueba en el Kindle. El detalle de tareas va en `docs/plan.md`.

## Decisiones del constructor

El diseño deja estas decisiones a quien construya, siempre que respete los objetivos de rendimiento y las reglas de capas.

- El algoritmo exacto del evaluador.
- Los números de cada perfil, que se calibran con el simulador.
- La estructura de ciegas del torneo.
- La tipografía y las medidas exactas de la mesa.
- Los nombres de los rivales.
