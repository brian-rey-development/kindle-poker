return {
    ["ex.category.high_card"] = "Carta alta",
    ["ex.category.pair"] = "Par",
    ["ex.category.two_pair"] = "Doble par",
    ["ex.category.trips"] = "Trío",
    ["ex.category.straight"] = "Escalera",
    ["ex.category.flush"] = "Color",
    ["ex.category.full_house"] = "Full",
    ["ex.category.quads"] = "Póker",
    ["ex.category.straight_flush"] = "Escalera de color",

    ["ex.hand_recognition.ask"] = "¿Qué mano tienes?",
    ["ex.hand_recognition.explain"] = "{made}. Las cinco cartas son {five}.",
    ["ex.hand_recognition.why.fourFlush"] = "Tienes cuatro cartas del mismo palo. Para hacer color necesitas cinco.",
    ["ex.hand_recognition.why.fourStraight"] =
        "Tienes {four} para la escalera. Te falta una carta.",
    ["ex.hand_recognition.why.splitStraightFlush"] =
        "Tu escalera es {straight} y tu color es {flush}. Cada mano usa un grupo distinto de cinco cartas. "
        .. "Para una escalera de color, las mismas cinco cartas tienen que formar escalera y color.",
    ["ex.hand_recognition.why.threePairs"] =
        "Para hacer full necesitas tres cartas del mismo valor. De tus tres pares, solo caben dos en cinco cartas.",
    ["ex.hand_recognition.why.twoTrips"] =
        "Tienes dos tríos. El trío más alto y dos cartas del otro forman un full.",

    ["ex.hand_compare.ask"] = "¿Quién gana el pozo?",
    ["ex.hand_compare.handA"] = "Mano A",
    ["ex.hand_compare.handB"] = "Mano B",
    ["ex.hand_compare.split"] = "Se reparte el pozo",
    ["ex.hand_compare.explainWin"] =
        "Gana la mano {winner}. {best} es la mano ganadora. {other} es un tipo de mano más débil.",
    ["ex.hand_compare.explainRank"] =
        "Las dos manos son del mismo tipo, así que ganan las cartas de mayor valor. Gana la mano {winner}. "
        .. "{best} para quien gana. {other} para el otro jugador.",
    ["ex.hand_compare.explainFull"] =
        "Las dos manos son full. Compara primero los tríos. Si empatan, compara los pares. "
        .. "Gana la mano {winner}. {best} para quien gana. {other} para el otro jugador.",
    ["ex.hand_compare.explainKicker"] =
        "{made} en las dos manos. Quien gana tiene {winnerFive}. El otro jugador tiene {loserFive}. "
        .. "Compara las cartas una por una en ese orden. "
        .. "La primera diferencia es {high} frente a {low}, así que gana la mano {winner}.",
    ["ex.hand_compare.explainSplit"] =
        "{made} en las dos manos. Las cinco cartas tienen los mismos valores, así que se reparten el pozo.",
    ["ex.hand_compare.why.split"] =
        "Las dos manos usan cinco cartas de los mismos valores. Las cartas que sobran no cuentan.",
    ["ex.hand_compare.why.kicker"] =
        "Si los dos tienen la misma mano, compara las cinco cartas una por una, desde la más importante. "
        .. "La primera diferencia decide quién gana.",

    ["ex.best_five.ask"] = "Toca las cinco cartas que forman tu mejor mano.",
    ["ex.best_five.explain"] = "{made}. Tus cinco mejores cartas son {five}.",
    ["ex.best_five.explainAny"] =
        "{made} es tu mejor mano. Puedes formarla con {five}. "
        .. "Si cambias una carta por otra del mismo valor, obtienes la misma mano.",
    ["ex.best_five.explainBoard"] = "{made} con las cinco cartas de la mesa. Tus dos cartas no mejoran esa mano.",
    ["ex.best_five.explainOne"] = "{made}. Usas solo una de tus dos cartas y cuatro de la mesa.",

    ["ex.kickers.ask"] =
        "Las dos manos son del mismo tipo. ¿Qué carta le da la victoria a una mano, o empatan?",
    ["ex.kickers.card"] = "{card}",
    ["ex.kickers.none"] = "Ninguna, hay empate",
    ["ex.kickers.explain"] =
        "{made} en las dos manos. La primera diferencia es {high} frente a {low}, así que gana la mano {winner}.",
    ["ex.kickers.explainTie"] =
        "{made} en las dos manos. Las cinco cartas tienen los mismos valores y las que sobran no cuentan.",
    ["ex.kickers.why.shared"] = "Esa carta cuenta en ambas manos, así que no rompe el empate.",
    ["ex.kickers.why.outside"] =
        "Esa carta no rompe el empate porque las cinco mejores cartas de cada mano tienen los mismos valores.",

    ["ex.action.check"] = "Pasar",
    ["ex.action.call"] = "Pagar",
    ["ex.action.bet"] = "Apostar",
    ["ex.action.raise"] = "Subir",

    ["ex.rules.valid.ask"] = "Es tu turno. ¿Cuál de estas jugadas puedes hacer?",
    ["ex.rules.valid.blind"] =
        "Antes del flop, la ciega grande cuenta como apuesta. "
        .. "Aún no la has igualado, así que no puedes pasar. Puedes pagar, subir o retirarte.",
    ["ex.rules.valid.facing"] =
        "Alguien apostó y aún no has igualado la apuesta, así que no puedes pasar. "
        .. "Tampoco puedes apostar porque ya hay una apuesta. Puedes pagar, subir o retirarte.",
    ["ex.rules.valid.open"] =
        "Nadie ha apostado en esta ronda, así que puedes pasar o apostar. No hay ninguna apuesta que pagar.",
    ["ex.rules.valid.paid"] =
        "Puedes pasar o subir porque nadie ha subido y tu ciega grande ya iguala la apuesta.",
    ["ex.rules.toCall.ask"] = "¿Cuántas fichas más necesitas para pagar?",
    ["ex.rules.toCall.explain"] = "La apuesta es de {bet} fichas y ya pusiste {paid}, así que te faltan {need}.",
    ["ex.rules.chips"] = "{amount} fichas",
    ["ex.rules.raiseTo"] = "Subir a {amount}",
    ["ex.rules.minRaise.ask"] = "¿A qué total mínimo puedes subir?",
    ["ex.rules.minRaise.explain"] =
        "La última apuesta o subida añadió {size} fichas. Debes añadir al menos eso. El mínimo es {min}.",
    ["ex.rules.reopen.ask"] = "Subiste y luego otro jugador hizo all-in. ¿Puedes volver a subir?",
    ["ex.rules.reopen.yes"] = "Sí",
    ["ex.rules.reopen.no"] = "No, solo pagar o retirarte",
    ["ex.rules.reopen.full"] =
        "Sí. El all-in supera tu total por {extra} fichas y alcanza la subida mínima de {size}. "
        .. "El jugador de la ciega grande sigue en la mano y tiene fichas para pagar una subida.",
    ["ex.rules.reopen.alone"] =
        "No. El all-in añade {extra} fichas a tu total y alcanza la subida mínima de {size}. "
        .. "Los demás se retiraron y tu único rival ya no tiene fichas. Solo puedes pagar o retirarte.",
    ["ex.rules.reopen.short"] =
        "El all-in supera tu total por {extra} fichas y una subida completa exige {size}. "
        .. "Solo puedes pagar o retirarte.",

    ["ex.positions.button.ask"] = "Toca el asiento que tiene el botón.",
    ["ex.positions.button.explain"] =
        "El botón marca el asiento del repartidor. "
        .. "Desde el flop, quien tiene el botón juega en último lugar si sigue en la mano.",
    ["ex.positions.smallBlind.ask"] = "Toca al jugador que pone la ciega pequeña.",
    ["ex.positions.smallBlind.explain"] = "La ciega pequeña va justo a la izquierda del botón.",
    ["ex.positions.bigBlind.ask"] = "Toca al jugador que pone la ciega grande.",
    ["ex.positions.bigBlind.explain"] = "La ciega grande va dos asientos a la izquierda del botón.",
    ["ex.positions.firstPreflop.ask"] = "¿Quién juega primero antes del flop?",
    ["ex.positions.firstPreflop.explain"] = "Empieza UTG porque está justo a la izquierda de la ciega grande.",
    ["ex.positions.after.ask"] = "Antes del flop, ¿quién juega justo después de ti?",
    ["ex.positions.after.explain"] = "El turno pasa hacia la izquierda, así que {seat} juega justo después de ti.",
    ["ex.positions.before.ask"] = "Antes del flop, ¿quién juega justo antes de ti?",
    ["ex.positions.before.explain"] = "El turno pasa hacia la izquierda, así que {seat} juega justo antes de ti.",
    ["ex.positions.toAct.ask"] = "¿A quién le toca jugar ahora?",
    ["ex.positions.toAct.flop"] =
        "Desde el flop, empieza el primer jugador que sigue en la mano a la izquierda del botón. "
        .. "El turno pasa hacia la izquierda y los jugadores antes de {seat} ya pasaron.",
    ["ex.positions.toAct.allIn"] =
        "{allIn} está all-in y ya no tiene que tomar decisiones. "
        .. "Salta ese asiento y los de quienes se retiraron. Ahora le toca a {seat}.",
    ["ex.positions.toAct.preflop"] =
        "Antes del flop, todos los que siguen en la mano deben responder a la subida. "
        .. "Sigue el orden y salta a quienes se retiraron hasta llegar a {seat}.",

    ["ex.starting_hands.kind.ask"] = "¿Qué tipo de mano inicial tienes?",
    ["ex.starting_hands.kind.pair"] = "Par",
    ["ex.starting_hands.kind.suitedConnector"] = "Seguidas del mismo palo",
    ["ex.starting_hands.kind.suited"] = "Separadas del mismo palo",
    ["ex.starting_hands.kind.connector"] = "Seguidas de distinto palo",
    ["ex.starting_hands.kind.offsuit"] = "Separadas de distinto palo",
    ["ex.starting_hands.explain.pair"] = "{hand} es un par porque las dos cartas tienen el mismo valor.",
    ["ex.starting_hands.explain.suited"] =
        "En {hand}, los valores están separados y la s indica que las dos cartas son del mismo palo.",
    ["ex.starting_hands.explain.offsuit"] =
        "En {hand}, los valores están separados y la o indica que las cartas son de distinto palo.",
    ["ex.starting_hands.explain.suitedConnector"] =
        "En {hand}, los valores seguidos te ayudan a hacer escalera. Al ser del mismo palo, también te "
        .. "ayudan a hacer color.",
    ["ex.starting_hands.explain.connector"] =
        "En {hand}, los valores seguidos te ayudan a hacer escalera. Como son de distinto palo, solo puedes "
        .. "usar una para hacer color.",
    ["ex.starting_hands.ways.ask"] = "Si cuentas los palos, ¿de cuántas formas te pueden repartir {hand}?",
    ["ex.starting_hands.ways.option"] = "{count} formas",
    ["ex.starting_hands.ways.pair"] =
        "Hay cuatro cartas de ese valor. Elige dos para formar {hand}. Así obtienes {count} pares distintos.",
    ["ex.starting_hands.ways.suited"] =
        "Las dos cartas de {hand} deben ser del mismo palo. Hay cuatro palos, así que tienes {count} formas.",
    ["ex.starting_hands.ways.offsuit"] =
        "Para {hand}, tienes cuatro palos para la primera carta y tres para la segunda. Son {count} formas.",
    ["ex.starting_hands.favorite.ask"] =
        "Aún no hay cartas en la mesa. Si las dos manos ven las cinco cartas, ¿cuál gana más seguido?",
    ["ex.starting_hands.favorite.pairs"] =
        "La mano {winner} tiene el par más alto, así que gana cerca del {share}% de las veces.",
    ["ex.starting_hands.favorite.dominated"] =
        "Las dos manos tienen la misma carta alta. La mano {winner} tiene la mejor segunda carta y gana "
        .. "cerca del {share}% de las veces.",
    ["ex.starting_hands.favorite.pairOver"] =
        "La mano {winner} tiene un par y gana cerca del {share}% de las veces. Las cartas bajas suelen "
        .. "necesitar doble par, escalera o color.",
    ["ex.starting_hands.favorite.bigCards"] =
        "La mano {winner} tiene dos cartas más altas y gana cerca del {share}% de las veces. Las cartas "
        .. "bajas aún pueden formar la mejor mano.",
    ["ex.starting_hands.favorite.race"] =
        "Un par contra dos cartas más altas está casi parejo. La mano {winner} tiene una ligera ventaja y "
        .. "gana cerca del {share}% de las veces.",
    ["ex.starting_hands.share.ask"] = "¿Aproximadamente qué porcentaje de las veces gana la mano A?",
    ["ex.starting_hands.share.option"] = "Cerca del {share}%",

    ["ex.opening.ask"] = "Nadie ha entrado al pozo antes que tú. Según la tabla, ¿subes o te retiras?",
    ["ex.opening.raise"] = "Subir",
    ["ex.opening.fold"] = "Retirarte",
    ["ex.opening.explain.raise"] =
        "Tu mano es lo bastante fuerte para subir. Solo {top} de cada 100 manos iniciales son tan buenas como "
        .. "la tuya o mejores. Desde {seat}, la tabla indica subir con las {share} mejores de cada 100. Sube.",
    ["ex.opening.explain.fold"] =
        "Tu mano es demasiado débil para subir. Hay {top} de cada 100 manos iniciales tan buenas como la tuya "
        .. "o mejores. Desde {seat}, la tabla indica subir solo con las {share} mejores de cada 100. Retírate.",

    ["ex.stacks.depth.ask"] = "¿A cuántas ciegas grandes equivalen tus fichas?",
    ["ex.stacks.depth.explain"] =
        "Divide tus {stack} fichas entre la ciega grande de {blind}. Son {count} ciegas grandes.",
    ["ex.stacks.blinds"] = "{amount} ciegas",
    ["ex.stacks.effective.ask"] =
        "Si tú y {seat} juegan esta mano, ¿cuánto puede perder como máximo cada uno frente al otro?",
    ["ex.stacks.effective.explain"] =
        "Contra este rival solo puedes ganar o perder {amount} fichas, la menor cantidad. El resto de las "
        .. "{other} fichas queda a salvo frente a él. Esa cantidad menor se llama stack efectivo.",
    ["ex.stacks.effectiveBlinds.ask"] = "¿Cuál es el stack efectivo entre tú y {seat}, en ciegas grandes?",
    ["ex.stacks.effectiveBlinds.explain"] =
        "La menor cantidad es de {amount} fichas. Divide entre la ciega grande de {blind} para obtener "
        .. "{count} ciegas grandes.",
    ["ex.stacks.pot.ask"] = "¿Cuántas fichas hay en el pozo ahora?",
    ["ex.stacks.pot.explain"] =
        "Las dos ciegas suman {blinds} fichas. Multiplica las {raise} fichas por jugador por {players} y "
        .. "suma ese aporte. El pozo tiene {pot} fichas.",
    ["ex.stacks.after.ask"] = "Si pagas, ¿cuántas fichas habrá en el pozo?",
    ["ex.stacks.after.explain"] =
        "El pozo tiene {pot} fichas. Tu ciega ya está dentro, así que solo añades {call} para llegar a "
        .. "{total}.",

    ["ex.outs.option"] = "{count} cartas",
    ["ex.outs.flush.ask"] = "¿Cuántas cartas te dan color en la próxima carta?",
    ["ex.outs.flush.explain"] = "Hay 13 cartas de cada palo y ves 4 del tuyo. Quedan {count} para completar tu color.",
    ["ex.outs.straight.ask"] = "¿Cuántas cartas pueden completar tu escalera en la próxima carta?",
    ["ex.outs.open.explain"] =
        "Puedes completar la escalera por cualquiera de los dos extremos. Cuenta cuatro cartas por extremo, "
        .. "para un total de {count}.",
    ["ex.outs.gutshot.explain"] = "Solo un valor llena el hueco de tu escalera y hay {count} cartas de ese valor.",
    ["ex.outs.set.ask"] = "¿Cuántas cartas te dan un trío en la próxima carta?",
    ["ex.outs.set.explain"] = "Tienes un par, así que las otras {count} cartas de ese valor te dan un trío.",
    ["ex.outs.overcards.ask"] = "¿Cuántas cartas pueden formar un par con una de tus cartas?",
    ["ex.outs.overcards.explain"] =
        "Quedan tres cartas de cada uno de tus dos valores. Así que {count} cartas pueden darte un par.",
    ["ex.outs.onePair.ask"] =
        "Tienes un par. ¿Cuántas cartas que aún no ves tienen el mismo valor que alguna de tus dos cartas?",
    ["ex.outs.onePair.explain"] =
        "Dos cartas del valor de tu par te dan un trío y tres del valor de tu otra carta te dan doble par. "
        .. "Son {count} en total.",
    ["ex.outs.twoPair.ask"] = "Tienes doble par. ¿Cuántas cartas te dan un full?",
    ["ex.outs.twoPair.explain"] =
        "Quedan dos cartas del valor de cada par. Cualquiera de esas {count} cartas convierte un par en trío "
        .. "y te da un full.",
    ["ex.outs.combo.ask"] = "¿Cuántas cartas te dan escalera o color en la próxima carta?",
    ["ex.outs.combo.explain"] =
        "Cuenta las cartas que dan color. Luego añade las que dan escalera y aún no contaste. Son {count} en "
        .. "total.",
    ["ex.outs.rival.ask"] = "La mano A va perdiendo. ¿Cuántas cartas la hacen ganar en el river?",
    ["ex.outs.rival.explain"] = "{mine} para A. {theirs} para B. De las cartas que quedan, {count} hacen ganar a A.",
    ["ex.outs.spoiled.ask"] = "A espera completar un color. ¿Cuántas cartas hacen ganar a A?",
    ["ex.outs.spoiled.explain"] =
        "De las {flush} cartas que completan el color de A, B sigue ganando en {bad} de ellas. Resta esa "
        .. "cantidad y quedan {count} para ganar.",

    ["ex.chances.turn.ask"] = "Tienes {count} outs y falta una carta. ¿Con qué frecuencia completas tu mano?",
    ["ex.chances.flop.ask"] = "Tienes {count} outs y faltan dos cartas. ¿Con qué frecuencia completas tu mano?",
    ["ex.chances.find.turn"] =
        "Te falta una carta para la escalera o el color. Solo sale una más. ¿Cada cuánto sale la que necesitas?",
    ["ex.chances.find.flop"] =
        "Te falta una carta para la escalera o el color. Salen dos más. ¿Cada cuánto sale la que necesitas?",
    ["ex.chances.explain.turn"] =
        "Con una carta por salir, usa la regla del 2. Multiplica tus {count} outs por 2 para obtener cerca "
        .. "del {share}%.",
    ["ex.chances.explain.flop"] =
        "Con dos cartas por salir, usa la regla del 4. Multiplica tus {count} outs por 4 para obtener cerca "
        .. "del {share}%.",
    ["ex.chances.ahead.ask"] = "Desde este flop, ¿qué mano gana más seguido?",
    ["ex.chances.ahead.clear"] = "La mano {winner} ya va ganando y termina por delante el {share}% de las veces.",
    ["ex.chances.ahead.trap"] =
        "La mano {winner} va perdiendo. Muchas cartas del turn o del river pueden darle la victoria, así que "
        .. "gana el {share}% de las veces.",
    ["ex.chances.share.explain"] =
        "Cuenta todas las combinaciones posibles de turn y river. La mano A gana el {share}% de las veces.",

    ["ex.pot_math.total.ask"] = "Si pagas, ¿cuántas fichas habrá en el pozo?",
    ["ex.pot_math.total.explain"] =
        "Suma las {pot} fichas del pozo, las {bet} de tu rival y las {bet} que pagas. El pozo tendrá {total} "
        .. "fichas.",
    ["ex.pot_math.percent"] = "{share}%",
    ["ex.pot_math.need.ask"] = "¿Con qué frecuencia debes ganar para quedar igual al pagar?",
    ["ex.pot_math.need.explain"] =
        "Divide las {bet} fichas que pagas entre las {total} del pozo final. Debes ganar el {share}% de las "
        .. "veces para quedar igual.",
    ["ex.pot_math.known.ask"] =
        "Ganas el {share}% de las veces. Si pagas, se acaban las apuestas. ¿Pagas o te retiras?",
    ["ex.pot_math.decide.call"] =
        "Tu probabilidad del {share}% supera el {need}% que necesitas, así que te conviene pagar.",
    ["ex.pot_math.decide.fold"] =
        "Tu probabilidad del {share}% queda por debajo del {need}% que necesitas, así que retírate.",
    ["ex.pot_math.draw.ask"] =
        "Falta una carta. Solo ganas si completas tu mano y ya no habrá más apuestas. ¿Pagas o te retiras?",
    ["ex.pot_math.draw.call"] =
        "Multiplica {count} outs por 2 para obtener cerca del {share}%. Superas el {need}% que necesitas, "
        .. "así que paga.",
    ["ex.pot_math.draw.fold"] =
        "Multiplica {count} outs por 2 para obtener cerca del {share}%. Quedas por debajo del {need}% que "
        .. "necesitas, así que retírate.",
    ["ex.pot_math.value.ask"] =
        "Ganas el {share}% de las veces y ya no habrá más apuestas. ¿Cuál es tu resultado promedio por pago?",
    ["ex.pot_math.value.win"] = "Ganar {amount}",
    ["ex.pot_math.value.lose"] = "Perder {amount}",
    ["ex.pot_math.value.even"] = "Quedar igual",
    ["ex.pot_math.value.gain"] =
        "Ganas {win} fichas el {share}% de las veces, un promedio de {won}. Pierdes {bet} fichas el otro "
        .. "{rest}%, un promedio de {lost}. Como {won} es mayor, ganas la diferencia al pagar.",
    ["ex.pot_math.value.loss"] =
        "Ganas {win} fichas el {share}% de las veces, un promedio de {won}. Pierdes {bet} fichas el otro "
        .. "{rest}%, un promedio de {lost}. Como {lost} es mayor, pierdes la diferencia al pagar.",

    ["ex.action.fold"] = "Retirarte",
}
