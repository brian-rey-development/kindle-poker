-- Texts that only the demo fixtures use, kept out of the shipped translations.
return {
    es = {
        ["ui.demo"] = "Demo",
        ["ex.sample.long_ask"] = "El board muestra una escalera posible y un color posible. Mirando tus dos cartas, toca "
            .. "las cinco que forman tu jugada ya",
        ["ex.sample.long_label"] = "Escalera de color hasta el J",
        ["ex.sample.short_label"] = "Trío de ases",
        ["ex.sample.long_explain"] = "Tu mejor jugada usa cinco cartas de las siete que ves. Aquí se juntan dos pares, reyes y "
            .. "sietes, y la quinta carta es la jota porque es la más alta que sobra. El nueve y el dos "
            .. "no cuentan. Si el rival tuviera los mismos dos pares, la jota decidiría quién se queda el "
            .. "pozo, así que conviene mirarla sie",
        ["ex.sample.made"] = "Formas {made}. Quedan fuera {spare}.",
        ["ex.sample.lesson_title"] = "Las cinco cartas que juegan",
        ["ex.sample.page"] = "En este póker recibes dos cartas que solo tú ves y la mesa pone cinco que usan todos. "
            .. "Tu jugada son las cinco mejores entre esas siete. Puedes usar tus dos cartas, una sola o "
            .. "ninguna. La carta que acompaña a un par o a un trío se llama kicker, y muchas veces "
            .. "decide la mano cuando dos jugadores tienen la misma combinación sobre la mesa. y más y m",
        ["ui.demo.coach_call"] = "Necesitas ganar el {odds} de las veces para que pagar convenga, y ganas el {equity}.",
        ["ui.demo.coach_check"] = "Pasar es gratis. Con tu mano conviene apostar por valor.",
        ["ui.demo.review.call"] = "Pagar la subida te dejaba con el 31% contra una mano que ya te ganaba. Era un pago ajustado.",
        ["ui.demo.review.fold"] = "Necesitabas el 27% para pagar y tenías el 12%. Retirarte fue lo correcto.",
        ["ui.demo.review.open"] = "Subir con un par de damas antes del flop es la jugada estándar.",
    },
    en = {
        ["ui.demo"] = "Demo",
        ["ex.sample.long_ask"] = "The board allows a straight and also a flush. Looking at your two cards, tap the five "
            .. "cards that make your best hand now",
        ["ex.sample.long_label"] = "Straight flush up to the J's",
        ["ex.sample.short_label"] = "Three aces",
        ["ex.sample.long_explain"] = "Your best hand uses five of the seven cards you can see. Here you have two pair, kings "
            .. "and sevens, and the fifth card is the jack because it is the highest one left. The nine "
            .. "and the two do not count. If your opponent had the same two pair, the jack would decide "
            .. "who takes the pot, so always check it",
        ["ex.sample.made"] = "You make {made}. {spare} stay out.",
        ["ex.sample.lesson_title"] = "The five cards that play",
        ["ex.sample.page"] = "In this poker game you get two cards only you can see, and the table gets five that "
            .. "everyone uses. Your hand is the best five out of those seven. You may use both of your "
            .. "cards, just one, or none. The card that goes along with a pair or three of a kind is "
            .. "called a kicker, and it often decides the hand when two players hold the same combination.",
        ["ui.demo.coach_call"] = "You need to win {odds} of the time for a call to pay off, and you win {equity}.",
        ["ui.demo.coach_check"] = "Checking is free. With your hand, a value bet is better.",
        ["ui.demo.review.call"] = "Calling the raise left you with 31% against a hand that was already ahead. "
            .. "It was a close call.",
        ["ui.demo.review.fold"] = "You needed 27% to call and had 12%. Folding was correct.",
        ["ui.demo.review.open"] = "Raising with a pair of queens before the flop is the standard play.",
    },
}
