return {
    ["coach.verdict.good"] = "Bien",
    ["coach.verdict.questionable"] = "Dudosa",
    ["coach.verdict.mistake"] = "Error",

    ["coach.advise.fold"] = "Necesitás ganar el {need}% para pagar y ganás el {equity}%. "
        .. "Pagar rinde {evCall} fichas, así que conviene retirarse.",
    ["coach.advise.call"] = "Necesitás ganar el {need}% para pagar y ganás el {equity}%. "
        .. "Pagar {toCall} rinde {evCall} fichas de promedio.",
    ["coach.advise.check"] = "Pasar es gratis y ganás el {equity}% de las veces. "
        .. "Pasar rinde {evCall} fichas y apostar no mejora eso.",
    ["coach.advise.bet"] = "Apostar {amount} rinde {evRaise} fichas contra {evCall} de pasar, "
        .. "porque el rival se retira el {foldPct}% de las veces.",
    ["coach.advise.raise"] = "Subir a {amount} rinde {evRaise} fichas contra {evCall} de pagar, "
        .. "porque el rival se retira el {foldPct}% de las veces.",

    ["coach.review.fold_good"] = "Retirarte estuvo bien. Necesitabas ganar el {need}% para pagar y ganabas el "
        .. "{equity}%, así que pagar rendía {evCall} fichas.",
    ["coach.review.fold_good_free"] = "Podías pasar gratis, pero con una equity del {equity}% pasar rendía solo "
        .. "{evCall} fichas, una diferencia mínima.",
    ["coach.review.fold_bad_call"] = "Te retiraste, pero pagar convenía. Necesitabas ganar el {need}% y ganabas "
        .. "el {equity}%, así que pagar rendía {evCall} fichas. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.fold_bad_check"] = "Podías pasar gratis y te retiraste. Ganabas el {equity}% de las veces, "
        .. "así que pasar rendía {evCall} fichas. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.fold_bad_aggressive"] = "Te retiraste, pero seguir convenía. Ganabas el {equity}% de las veces "
        .. "y subir rendía {evRaise} fichas contra 0. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.call_good"] = "Pagar estuvo bien. Necesitabas ganar el {need}% y ganabas el {equity}%, "
        .. "así que pagar rendía {evCall} fichas.",
    ["coach.review.call_bad_fold"] = "Pagar costó caro. Necesitabas ganar el {need}% y ganabas el {equity}%, "
        .. "así que pagar rendía {evCall} fichas contra 0 de retirarte. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.call_bad_aggressive"] = "Pagar dejó valor sobre la mesa. Ganabas el {equity}% de las veces y "
        .. "subir rendía {evRaise} fichas contra {evCall} de pagar. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.check_good"] = "Pasar estuvo bien. Ganabas el {equity}% de las veces y pasar rendía {evCall} "
        .. "fichas.",
    ["coach.review.check_bad_aggressive"] = "Pasar dejó valor sobre la mesa. Ganabas el {equity}% de las veces y "
        .. "apostar rendía {evRaise} fichas contra {evCall} de pasar. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.bet_good"] = "Apostar {amount} estuvo bien. Ganabas el {equity}% de las veces y el rival se "
        .. "retiraba el {foldPct}%, así que apostar rendía {evRaise} fichas contra {evCall} de pasar.",
    ["coach.review.bet_bad_check"] = "Apostar {amount} rendía {evRaise} fichas contra {evCall} de pasar, porque "
        .. "el rival se retira solo el {foldPct}%. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.raise_good"] = "Subir a {amount} estuvo bien. Ganabas el {equity}% de las veces y el rival se "
        .. "retiraba el {foldPct}%, así que subir rendía {evRaise} fichas contra {evCall} de no subir.",
    ["coach.review.raise_bad_fold"] = "Subir a {amount} costó caro. Necesitabas ganar el {need}% y ganabas el "
        .. "{equity}%, así que subir rendía {evRaise} fichas contra 0. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.raise_bad_call"] = "Subir a {amount} rendía {evRaise} fichas contra {evCall} de pagar, porque "
        .. "el rival se retira solo el {foldPct}%. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.raise_bad_check"] = "Subir a {amount} rendía {evRaise} fichas contra {evCall} de pasar, porque "
        .. "el rival se retira solo el {foldPct}%. Dejaste {lossBb} ciegas grandes.",
    ["coach.review.generic"] = "Tu jugada rindió {chosenEv} fichas y la mejor opción rendía {bestEv}.",

    ["coach.drill.kind.pot_odds"] = "Pot odds",
    ["coach.drill.kind.preflop_open"] = "Qué manos abrir",
    ["coach.drill.kind.best_hand"] = "Qué mano gana",
    ["coach.drill.kind.equity_guess"] = "Estimar la equity",
    ["coach.drill.correct"] = "Correcto.",
    ["coach.drill.wrong"] = "No era esa.",

    ["coach.drill.option.percent"] = "{value}%",
    ["coach.drill.option.open"] = "Abrir",
    ["coach.drill.option.fold"] = "Retirarse",
    ["coach.drill.option.hand_a"] = "Gana la mano A",
    ["coach.drill.option.hand_b"] = "Gana la mano B",

    ["coach.drill.pot_odds.prompt"] = "El pozo tiene {pot} y el rival apuesta {bet}. "
        .. "¿Qué porcentaje de las veces necesitás ganar para que pagar convenga?",
    ["coach.drill.pot_odds.explain"] = "El pozo final es {total}, entre el pozo, la apuesta y tu pago. "
        .. "Pagar {bet} exige ganar {bet} de cada {total}, o sea el {need}% de las veces.",
    ["coach.drill.preflop_open.prompt"] = "Estás en {position} en una mesa de 6 y nadie entró al pozo. Tenés "
        .. "{hand}. ¿Abrís?",
    ["coach.drill.preflop_open.explain_open"] = "{hand} tiene una equity del {equity}% contra {behind} manos al "
        .. "azar y está entre el {top}% mejor de las manos. Desde {position} se abre el {share}% de las manos, "
        .. "así que abrir es correcto.",
    ["coach.drill.preflop_open.explain_fold"] = "{hand} tiene una equity del {equity}% contra {behind} manos al "
        .. "azar y recién aparece en el {top}% de las manos. Desde {position} se abre solo el {share}%, "
        .. "así que conviene retirarse.",
    ["coach.drill.best_hand.prompt"] = "El board es {board}. La mano A es {handA} y la mano B es {handB}. ¿Cuál "
        .. "gana?",
    ["coach.drill.best_hand.explain"] = "Gana la mano {winner}. {winnerHand} le gana a {loserHand}.",
    ["coach.drill.equity_guess.prompt"] = "Tenés {hand} en un board de {board}. ¿Cuánta equity tenés contra una "
        .. "mano al azar?",
    ["coach.drill.equity_guess.explain"] = "Con {hand} ganás el {equity}% de las veces contra una mano al azar.",

    ["coach.drill.bucket.b1"] = "Menos del 25%",
    ["coach.drill.bucket.b2"] = "Entre el 25% y el 40%",
    ["coach.drill.bucket.b3"] = "Entre el 40% y el 55%",
    ["coach.drill.bucket.b4"] = "Entre el 55% y el 70%",
    ["coach.drill.bucket.b5"] = "Más del 70%",
}
