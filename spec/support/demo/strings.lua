-- Texts that only the demo fixtures use, kept out of the shipped translations.
return {
    es = {
        ["ui.demo"] = "Demo",
        ["ui.demo.coach_call"] = "Necesitás ganar el {odds} de las veces para que pagar convenga, y ganás el {equity}.",
        ["ui.demo.coach_check"] = "Pasar es gratis. Con tu mano conviene apostar por valor.",
        ["ui.demo.drill.best_hand_explain"] = "La mano de arriba forma escalera de 7 a J y le gana al trío de reyes de la de abajo.",
        ["ui.demo.drill.best_hand_prompt"] = "El board es 9, 8, 7, 2, K. ¿Qué mano se lleva el pozo?",
        ["ui.demo.drill.call"] = "Pagar",
        ["ui.demo.drill.fold"] = "Retirarse",
        ["ui.demo.drill.hand_a"] = "La mano de arriba",
        ["ui.demo.drill.hand_b"] = "La mano de abajo",
        ["ui.demo.drill.pot_odds_explain"] = "Pagar {call} para ganar {pot} pide ganar el {needed} de las veces, y tu color llega el {equity} de las veces.",
        ["ui.demo.drill.pot_odds_prompt"] = "Tenés proyecto de color. El rival apuesta {bet} en un pozo de {pot}. ¿Pagás?",
        ["ui.demo.review.call"] = "Pagar la subida te dejaba con el 31% contra una mano que ya te ganaba. Era un pago ajustado.",
        ["ui.demo.review.fold"] = "Necesitabas el 27% para pagar y tenías el 12%. Retirarte fue lo correcto.",
        ["ui.demo.review.open"] = "Subir con un par de damas antes del flop es la jugada estándar.",
    },
    en = {
        ["ui.demo"] = "Demo",
        ["ui.demo.coach_call"] = "You need to win {odds} of the time for a call to pay off, and you win {equity}.",
        ["ui.demo.coach_check"] = "Checking is free. With your hand, a value bet is better.",
        ["ui.demo.drill.best_hand_explain"] = "The top hand makes a straight from 7 to J and beats the three kings "
            .. "in the bottom hand.",
        ["ui.demo.drill.best_hand_prompt"] = "The board is 9, 8, 7, 2, K. Which hand wins the pot?",
        ["ui.demo.drill.call"] = "Call",
        ["ui.demo.drill.fold"] = "Fold",
        ["ui.demo.drill.hand_a"] = "The top hand",
        ["ui.demo.drill.hand_b"] = "The bottom hand",
        ["ui.demo.drill.pot_odds_explain"] = "Calling {call} to win {pot} means winning {needed} of the time, "
            .. "and your flush arrives {equity} of the time.",
        ["ui.demo.drill.pot_odds_prompt"] = "You have a flush draw. The opponent bets {bet} into a pot of {pot}. "
            .. "Do you call?",
        ["ui.demo.review.call"] = "Calling the raise left you with 31% against a hand that was already ahead. "
            .. "It was a close call.",
        ["ui.demo.review.fold"] = "You needed 27% to call and had 12%. Folding was correct.",
        ["ui.demo.review.open"] = "Raising with a pair of queens before the flop is the standard play.",
    },
}
