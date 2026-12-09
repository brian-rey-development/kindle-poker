return {
    ["coach.verdict.good"] = "Bien",
    ["coach.verdict.questionable"] = "Dudosa",
    ["coach.verdict.mistake"] = "Error",

    ["coach.advise.fold"] = "Necesitás ganar {need}% de las veces para que pagar convenga, y ganás {equity}%. "
        .. "Pagar rinde {evCall} fichas de promedio, así que conviene abandonar.",
    ["coach.advise.call"] = "Necesitás ganar {need}% de las veces para que pagar convenga, y ganás {equity}%. "
        .. "Pagar {toCall} rinde {evCall} fichas de promedio.",
    ["coach.advise.check"] = "Pasar es gratis y ganás {equity}% de las veces. "
        .. "Pasar rinde {evCall} fichas y apostar no mejora eso.",
    ["coach.advise.bet"] = "Ganás {equity}% de las veces. Apostar {amount} rinde {evRaise} fichas contra {evCall} "
        .. "de pasar, "
        .. "porque se espera que abandonen {foldPct}% de las veces.",
    ["coach.advise.raise"] = "Necesitás ganar {need}% de las veces para pagar, y ganás {equity}%. "
        .. "Subir a {amount} rinde {evRaise} fichas contra {evCall} de pagar, "
        .. "porque se espera que abandonen {foldPct}% de las veces.",

    ["coach.review.fold_good"] = "Abandonar estuvo bien. Necesitabas ganar {need}% de las veces para pagar y ganabas "
        .. "{equity}%, "
        .. "así que pagar rendía {evCall} fichas.",
    ["coach.review.fold_good_free"] = "Podías pasar gratis, pero con {equity}% de equity pasar rendía solo "
        .. "{evCall} fichas, "
        .. "una diferencia mínima.",
    ["coach.review.fold_bad_call"] = "Abandonaste, pero pagar convenía. Necesitabas ganar {need}% de las veces y "
        .. "ganabas {equity}%, "
        .. "así que pagar rendía {evCall} fichas y abandonar 0. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.fold_bad_check"] = "Podías pasar gratis y abandonaste. Ganabas {equity}% de las veces, "
        .. "así que pasar rendía {evCall} fichas. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.fold_bad_aggressive"] = "Abandonaste, pero seguir convenía. Ganabas {equity}% de las veces y "
        .. "subir rendía "
        .. "{evRaise} fichas contra 0 de abandonar. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.call_good"] = "Pagar estuvo bien. Necesitabas ganar {need}% de las veces y ganabas {equity}%, "
        .. "así que pagar rendía {evCall} fichas.",
    ["coach.review.call_bad_fold"] = "Pagar costó caro. Necesitabas ganar {need}% de las veces y ganabas {equity}%, "
        .. "así que pagar rendía {evCall} fichas y abandonar 0. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.call_bad_aggressive"] = "Pagar dejó valor sobre la mesa. Ganabas {equity}% de las veces y subir "
        .. "rendía "
        .. "{evRaise} fichas contra {evCall} de pagar. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.check_good"] = "Pasar estuvo bien. Ganabas {equity}% de las veces y pasar rendía {evCall} "
        .. "fichas.",
    ["coach.review.check_bad_aggressive"] = "Pasar dejó valor sobre la mesa. Ganabas {equity}% de las veces y "
        .. "apostar rendía "
        .. "{evRaise} fichas contra {evCall} de pasar. Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.bet_good"] = "Apostar {amount} estuvo bien. Ganabas {equity}% de las veces y se esperaba que "
        .. "abandonaran "
        .. "{foldPct}%, así que apostar rendía {evRaise} fichas contra {evCall} de pasar.",
    ["coach.review.bet_bad_check"] = "Apostar {amount} rendía menos que pasar. Ganabas {equity}% de las veces y se "
        .. "esperaba "
        .. "que abandonaran {foldPct}%, así que apostar rendía {evRaise} fichas contra {evCall} de pasar. "
        .. "Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.raise_good"] = "Subir a {amount} estuvo bien. Ganabas {equity}% de las veces y se esperaba que "
        .. "abandonaran "
        .. "{foldPct}%, así que subir rendía {evRaise} fichas contra {evCall} de no subir.",
    ["coach.review.raise_bad_fold"] = "Subir a {amount} costó caro. Necesitabas ganar {need}% de las veces para "
        .. "pagar y ganabas "
        .. "{equity}%, así que subir rendía {evRaise} fichas y abandonar 0. Dejaste {lossBb} ciegas grandes de "
        .. "valor.",
    ["coach.review.raise_bad_call"] = "Subir a {amount} rendía menos que pagar. Ganabas {equity}% de las veces y se "
        .. "esperaba "
        .. "que abandonaran {foldPct}%, así que subir rendía {evRaise} fichas contra {evCall} de pagar. "
        .. "Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.raise_bad_check"] = "Subir a {amount} rendía menos que pasar. Ganabas {equity}% de las veces y "
        .. "se esperaba "
        .. "que abandonaran {foldPct}%, así que subir rendía {evRaise} fichas contra {evCall} de pasar. "
        .. "Dejaste {lossBb} ciegas grandes de valor.",
    ["coach.review.generic"] = "Tu jugada rindió {chosenEv} fichas y la mejor opción rendía {bestEv}.",

    ["coach.drill.kind.pot_odds"] = "Pot odds",
    ["coach.drill.kind.preflop_open"] = "Qué manos abrir",
    ["coach.drill.kind.best_hand"] = "Qué mano gana",
    ["coach.drill.kind.equity_guess"] = "Estimar la equity",
    ["coach.drill.correct"] = "Correcto.",
    ["coach.drill.wrong"] = "No era esa.",

    ["coach.drill.option.percent"] = "{value}%",
    ["coach.drill.option.open"] = "Abrir",
    ["coach.drill.option.fold"] = "No ir",
    ["coach.drill.option.hand_a"] = "Gana la mano A",
    ["coach.drill.option.hand_b"] = "Gana la mano B",

    ["coach.drill.pot_odds.prompt"] = "El pozo tiene {pot} y el rival apuesta {bet}. "
        .. "¿Qué porcentaje de las veces necesitás ganar para que pagar convenga?",
    ["coach.drill.pot_odds.explain"] = "Pagar {bet} para llevarte un pozo final de {total}, que suma el pozo, la "
        .. "apuesta "
        .. "del rival y tu pago, exige ganar {bet} de cada {total}, es decir {need}% de las veces.",
    ["coach.drill.preflop_open.prompt"] = "Estás en {position} en una mesa de 6 y nadie entró al pozo. Tenés "
        .. "{hand}. ¿Abrís?",
    ["coach.drill.preflop_open.explain_open"] = "{hand} tiene {equity}% de equity contra {behind} manos al azar y "
        .. "está entre "
        .. "el {top}% mejor de las manos. Desde {position} se abre el {share}% de las manos, así que abrir es "
        .. "correcto.",
    ["coach.drill.preflop_open.explain_fold"] = "{hand} tiene {equity}% de equity contra {behind} manos al azar y "
        .. "recién "
        .. "aparece en el {top}% de las manos. Desde {position} se abre solo el {share}%, así que conviene no ir.",
    ["coach.drill.best_hand.prompt"] = "El board es {board}. La mano A es {handA} y la mano B es {handB}. ¿Cuál "
        .. "gana?",
    ["coach.drill.best_hand.explain"] = "Gana la mano {winner}. {winnerHand} le gana a {loserHand}.",
    ["coach.drill.equity_guess.prompt"] = "Tenés {hand} en un board de {board}. ¿Cuánta equity tenés contra una "
        .. "mano al azar?",
    ["coach.drill.equity_guess.explain"] = "Con {hand} ganás {equity}% de las veces contra una mano al azar.",

    ["coach.drill.bucket.b1"] = "Menos de 25%",
    ["coach.drill.bucket.b2"] = "Entre 25% y 40%",
    ["coach.drill.bucket.b3"] = "Entre 40% y 55%",
    ["coach.drill.bucket.b4"] = "Entre 55% y 70%",
    ["coach.drill.bucket.b5"] = "Más de 70%",
}
