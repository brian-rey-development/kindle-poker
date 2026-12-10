# Poker Academy

Una academia dentro del plugin para alguien que nunca jugó. Enseña a decidir bien con información incompleta. Reemplaza al entrenamiento actual, que son cuatro ejercicios sueltos sin teoría y casi sin nada visual.

## Qué se pidió

**Programa.** Seis módulos y 60 lecciones de 5 a 12 minutos. Un módulo se desbloquea cuando demuestras que entendiste el anterior.

| Módulo | Lecciones | Temas |
|---|---|---|
| 01 Fundamentos | 8 | Cartas, manos, pozo, ciegas, rondas, acciones |
| 02 Preflop | 10 | Posición, manos iniciales, stacks |
| 03 Probabilidad | 8 | Outs, equity, pot odds, valor esperado, varianza |
| 04 Postflop | 12 | Textura de mesa, proyectos, valor y faroles |
| 05 Estrategia | 12 | Rangos, perfiles de rivales |
| 06 Avanzado | 10 | Bloqueadores, frecuencias, GTO, explotación |

**Cinco modos.** Lecciones (leer con ejemplos y preguntas en el medio), Puzzles (resolver una situación), Práctica (repetición espaciada de lo que fallas), Jugar y Análisis. Los dos últimos ya existen como carrera y revisión de manos.

**Seguimiento.** Dominio por habilidad, causa de cada error, cuaderno de errores, recomendación de qué practicar y exámenes con problemas nuevos.

**Extras para después.** Laboratorios (por ejemplo pot odds con botones + y −), glosario al tocar un término, ejercicios contrafactuales, entrenador que frena una partida.

**Nunca.** Dinero real, mecánicas de casino, premios al azar o puntaje por manos ganadas.

**Afuera por ahora.** Libros EPUB, simulador de miles de manos, anotaciones y solver.

## Cómo se estructura

La Mac genera un dataset, el plugin lo lee y lo hace interactivo. El plugin nunca calcula respuestas, solo compara con las del dataset. Más adelante algunas familias pueden generarse en el Kindle con el mismo formato.

```
tools/academy/  ──genera──►  poker/academy/data/  ──lee──►  poker/academy/  ──►  poker/ui/
   (Datos)                        (contrato)                          (Core)
```

El generador es Lua y corre en la Mac, así las respuestas salen del mismo evaluador que usa el juego (`core/evaluator.lua`). Usa semillas fijas, entonces correrlo dos veces da los mismos archivos.

## Dos conversaciones

| | Datos (rama `feat/academy-data`) | Core (rama `feat/poker-academy`) |
|---|---|---|
| Primero | Generador y 300 ejercicios | Lector del dataset y pantalla de puzzle |
| Después | Las 8 lecciones del módulo 01 | Progreso, rating, repaso de errores, lecciones |
| Archivos propios | `tools/academy/`, `poker/academy/data/`, `poker/i18n/{es,en}/ex.lua` y `lesson.lua`, la línea de `PREFIXES` en `i18n/init.lua`, `spec/academy/data_spec.lua` | `poker/academy/*.lua`, `poker/ui/`, `poker/i18n/{es,en}/ui.lua`, el resto de `spec/` |

Ninguna toca los archivos de la otra. Core prueba con unos pocos ejercicios de muestra en `spec/support/` hasta que llegue el dataset.

Core además agrega la capa `academy` a `spec/architecture_spec.lua`.

## Contrato del dataset

Un archivo por familia y nivel, con 100 ejercicios como máximo, en `poker/academy/data/<familia>_<nivel>.lua`.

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

```lua
-- data/index.lua
return {
    version = 1,
    families = {
        { id = "best_five", levels = { 10, 10, 10, 10, 10 } }, -- ejercicios por nivel
    },
    modules = {
        {
            id = "01",
            families = { "best_five" }, -- de aquí salen las preguntas del examen, niveles 2 y 3
            lessons = { { id = "lesson.01.01", title = { key = "lesson.01.01.title" } } },
        },
    },
}
```

Un módulo se abre al aprobar el examen del anterior. Uno con `optional = true` no bloquea al siguiente. La lección N de la lista vive en `data/lesson_01_NN.lua`.

**Escena.** Todo lo que la pregunta menciona tiene que estar acá, porque es lo único que se dibuja. Todos los campos son opcionales.

| Campo | Ejemplo |
|---|---|
| `hero` | `"Ks 7d"` |
| `board` | `"Kd 7c 2s"`, de 3 a 5 cartas |
| `hands` | `{ { id = "a", cards = "Th Jc" }, { id = "b", cards = "Kh Kc" } }`, dos como máximo |
| `pot`, `bet` | `340`, `120`, en fichas enteras |
| `table` | Mesa de seis asientos, ver abajo |

**Mesa.** `hero` es tu posición, `blinds` son las dos ciegas y `stack` es lo que tiene cada uno al empezar la calle. `stacks` cambia el de algún asiento. `actions` son las jugadas de la calle actual en orden, y la calle sale de la cantidad de cartas en `board`. Las posiciones son `utg`, `mp`, `co`, `btn`, `sb` y `bb`. Las jugadas son `fold`, `check`, `call`, `bet`, `raise` y `all_in`, y el monto es el total al que se llega.

```lua
-- rules. La subida mínima se verifica con core/engine/actions.legal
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

**Pasos.** Un ejercicio tiene uno o más pasos sobre la misma escena. Así entra uno como "¿qué mano tienes? ¿con qué cartas te ganan?".

| `kind` | El jugador | Campos |
|---|---|---|
| `choice` | Elige una opción, de 2 a 5 | `options`, `answer` con el `id` correcto |
| `cards` | Toca `pick` cartas de la escena | `pick`, `accept` con todas las combinaciones válidas |
| `seat` | Toca un asiento de la mesa | `accept` con las posiciones válidas |

En `cards` el orden de las cartas no importa. Todos llevan `ask` y `explain`. Una opción es `{ id = "b", label = { key = "..." }, mistake = "reading", why = { key = "..." } }`. En las incorrectas, `mistake` dice la causa y vale `concept`, `math`, `reading` o `applying`. `why` es opcional y explica ese error en particular. Un paso `choice` puede llevar `mark = "Ks Kd"`, las cartas que se resaltan al responder.

**Texto.** El dataset no tiene frases, solo claves y sus parámetros. Las claves `ex.` van en `ex.lua` y las `lesson.` en `lesson.lua`, en los dos idiomas. Cada clave aparece escrita entera en el dataset, porque `unused_keys_spec` la busca así. Los nombres de parámetros llevan solo letras y números. Los parámetros aceptan texto, números y valores etiquetados. `{ chips = 120 }` y `{ pct = 0.25 }` ya funcionan, y Core agrega `{ hand = "..." }` (nombre de la mano), `{ cards = "..." }` y `{ rank = "K" }`. Una o dos cartas se escriben con su nombre completo, tres o más solo con su valor.

| Texto | Máximo en caracteres |
|---|---|
| `ask` | 120 |
| `label` de una opción | 28 |
| `explain` y `why` | 300 |
| Página de lección | 350 |

Cuando la escena tiene mesa, un paso `choice` admite hasta 3 opciones largas, o más si todas tienen 19 caracteres o menos. Un test recorre cada ejercicio y falla si alguna pantalla no entra en una página.

Las reglas de `spec/i18n/parity_spec.lua` y `copy_voice_spec.lua` valen para estos archivos. No se puede usar `!`, raya larga ni dos puntos seguidos de espacio, y hay palabras prohibidas como "dominar" o "desbloquear".

**IDs.** El progreso se guarda por `id`, así que un `id` publicado no cambia de contenido.

**Lecciones.** `data/lesson_<módulo>_<número>.lua`.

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

## Primera entrega de datos

300 ejercicios, 10 por nivel, en seis familias. Cada nivel cambia cómo hay que razonar, no solo las cartas.

| Familia | `id` | Total final |
|---|---|---|
| Reconocer manos | `hand_recognition` | 300 |
| Comparar manos | `hand_compare` | 300 |
| Elegir las cinco cartas | `best_five` | 200 |
| Desempates y kickers | `kickers` | 200 |
| Reglas y acciones legales | `rules` | 150 |
| Posiciones y orden | `positions` | 150 |

Las otras diez familias vienen después: outs (300), probabilidad (250), pot odds (300), equity (300), valor esperado (300), textura de mesa (250), combinatoria y rangos (300), preflop (300), postflop (400) y contrafactual (300). El total es 4.300. En preflop y postflop la respuesta depende de supuestos sobre el rival, y el ejercicio los tiene que decir.

Está listo cuando un test recorre todos los ejercicios y confirma cada respuesta contra el evaluador o el motor, toda carta nombrada está en la escena y cada clave existe en los dos idiomas.

## La capa interactiva (Core)

Funciona como los puzzles de chess.com. Ves la mesa, tocas tu respuesta y en el momento se marcan las cartas correctas y se explica el error. Puedes reintentar, ver la solución o pasar al siguiente. Cada habilidad tiene un rating que sube o baja según el nivel del ejercicio, y los que fallas vuelven unos días después. El progreso de los drills actuales no se pierde.

El plugin respeta los límites de `docs/design.md`. Es tinta electrónica de 600 × 800, cada toque responde en menos de medio segundo y se carga solo el archivo del nivel en uso.
