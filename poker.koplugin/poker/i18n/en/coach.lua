return {
    ["coach.verdict.good"] = "Good",
    ["coach.verdict.questionable"] = "Doubtful",
    ["coach.verdict.mistake"] = "Mistake",

    ["coach.advise.fold"] = "You need to win {need}% of the time for calling to pay off, and you win {equity}%. "
        .. "Calling is worth {evCall} chips on average, so folding is better.",
    ["coach.advise.call"] = "You need to win {need}% of the time for calling to pay off, and you win {equity}%. "
        .. "Calling {toCall} is worth {evCall} chips on average.",
    ["coach.advise.check"] = "Checking is free and you win {equity}% of the time. "
        .. "Checking is worth {evCall} chips and betting does not improve on that.",
    ["coach.advise.bet"] = "You win {equity}% of the time. Betting {amount} is worth {evRaise} chips against "
        .. "{evCall} "
        .. "for checking, because they are expected to fold {foldPct}% of the time.",
    ["coach.advise.raise"] = "You need to win {need}% of the time to call, and you win {equity}%. "
        .. "Raising to {amount} is worth {evRaise} chips against {evCall} for calling, "
        .. "because they are expected to fold {foldPct}% of the time.",

    ["coach.review.fold_good"] = "Folding was fine. You needed to win {need}% of the time to call and you won "
        .. "{equity}%, "
        .. "so calling was worth {evCall} chips.",
    ["coach.review.fold_good_free"] = "You could check for free, but with {equity}% equity checking was worth only "
        .. "{evCall} "
        .. "chips, a tiny difference.",
    ["coach.review.fold_bad_call"] = "You folded, but calling was better. You needed to win {need}% of the time and "
        .. "you won "
        .. "{equity}%, so calling was worth {evCall} chips and folding 0. You gave up {lossBb} big blinds of value.",
    ["coach.review.fold_bad_check"] = "You could check for free and you folded. You won {equity}% of the time, "
        .. "so checking was worth {evCall} chips. You gave up {lossBb} big blinds of value.",
    ["coach.review.fold_bad_aggressive"] = "You folded, but staying in was better. You won {equity}% of the time and "
        .. "raising "
        .. "was worth {evRaise} chips against 0 for folding. You gave up {lossBb} big blinds of value.",
    ["coach.review.call_good"] = "Calling was fine. You needed to win {need}% of the time and you won {equity}%, "
        .. "so calling was worth {evCall} chips.",
    ["coach.review.call_bad_fold"] = "Calling was expensive. You needed to win {need}% of the time and you won "
        .. "{equity}%, "
        .. "so calling was worth {evCall} chips and folding 0. You gave up {lossBb} big blinds of value.",
    ["coach.review.call_bad_aggressive"] = "Calling left value on the table. You won {equity}% of the time and "
        .. "raising was "
        .. "worth {evRaise} chips against {evCall} for calling. You gave up {lossBb} big blinds of value.",
    ["coach.review.check_good"] = "Checking was fine. You won {equity}% of the time and checking was worth {evCall} "
        .. "chips.",
    ["coach.review.check_bad_aggressive"] = "Checking left value on the table. You won {equity}% of the time and "
        .. "betting was "
        .. "worth {evRaise} chips against {evCall} for checking. You gave up {lossBb} big blinds of value.",
    ["coach.review.bet_good"] = "Betting {amount} was fine. You won {equity}% of the time and they were expected to "
        .. "fold "
        .. "{foldPct}%, so betting was worth {evRaise} chips against {evCall} for checking.",
    ["coach.review.bet_bad_check"] = "Betting {amount} was worth less than checking. You won {equity}% of the time "
        .. "and they "
        .. "were expected to fold {foldPct}%, so betting was worth {evRaise} chips against {evCall} for checking. "
        .. "You gave up {lossBb} big blinds of value.",
    ["coach.review.raise_good"] = "Raising to {amount} was fine. You won {equity}% of the time and they were "
        .. "expected to "
        .. "fold {foldPct}%, so raising was worth {evRaise} chips against {evCall} for not raising.",
    ["coach.review.raise_bad_fold"] = "Raising to {amount} was expensive. You needed to win {need}% of the time to "
        .. "call and "
        .. "you won {equity}%, so raising was worth {evRaise} chips and folding 0. "
        .. "You gave up {lossBb} big blinds of value.",
    ["coach.review.raise_bad_call"] = "Raising to {amount} was worth less than calling. You won {equity}% of the "
        .. "time and "
        .. "they were expected to fold {foldPct}%, so raising was worth {evRaise} chips against {evCall} for "
        .. "calling. "
        .. "You gave up {lossBb} big blinds of value.",
    ["coach.review.raise_bad_check"] = "Raising to {amount} was worth less than checking. You won {equity}% of the "
        .. "time and "
        .. "they were expected to fold {foldPct}%, so raising was worth {evRaise} chips against {evCall} for "
        .. "checking. "
        .. "You gave up {lossBb} big blinds of value.",
    ["coach.review.generic"] = "Your play was worth {chosenEv} chips and the best option was worth {bestEv}.",

    ["coach.drill.kind.pot_odds"] = "Pot odds",
    ["coach.drill.kind.preflop_open"] = "Which hands to open",
    ["coach.drill.kind.best_hand"] = "Which hand wins",
    ["coach.drill.kind.equity_guess"] = "Estimate the equity",
    ["coach.drill.correct"] = "Correct.",
    ["coach.drill.wrong"] = "Not that one.",

    ["coach.drill.option.percent"] = "{value}%",
    ["coach.drill.option.open"] = "Open",
    ["coach.drill.option.fold"] = "Fold",
    ["coach.drill.option.hand_a"] = "Hand A wins",
    ["coach.drill.option.hand_b"] = "Hand B wins",

    ["coach.drill.pot_odds.prompt"] = "The pot has {pot} and your opponent bets {bet}. "
        .. "How often do you need to win for calling to pay off?",
    ["coach.drill.pot_odds.explain"] = "Calling {bet} to win a final pot of {total}, which adds the pot, your "
        .. "opponent's bet "
        .. "and your call, means winning {bet} out of every {total}, which is {need}% of the time.",
    ["coach.drill.preflop_open.prompt"] = "You are {position} at a six-handed table and nobody has entered the pot. "
        .. "You hold {hand}. Do you open?",
    ["coach.drill.preflop_open.explain_open"] = "{hand} has {equity}% equity against {behind} random hands and ranks "
        .. "in the "
        .. "top {top}% of hands. From {position} you open {share}% of hands, so opening is right.",
    ["coach.drill.preflop_open.explain_fold"] = "{hand} has {equity}% equity against {behind} random hands and only "
        .. "shows up "
        .. "at {top}% of hands. From {position} you open just {share}%, so folding is right.",
    ["coach.drill.best_hand.prompt"] = "The board is {board}. Hand A is {handA} and hand B is {handB}. Which one "
        .. "wins?",
    ["coach.drill.best_hand.explain"] = "Hand {winner} wins. {winnerHand} beats {loserHand}.",
    ["coach.drill.equity_guess.prompt"] = "You hold {hand} on a board of {board}. "
        .. "How much equity do you have against a random hand?",
    ["coach.drill.equity_guess.explain"] = "With {hand} you win {equity}% of the time against a random hand.",

    ["coach.drill.bucket.b1"] = "Under 25%",
    ["coach.drill.bucket.b2"] = "Between 25% and 40%",
    ["coach.drill.bucket.b3"] = "Between 40% and 55%",
    ["coach.drill.bucket.b4"] = "Between 55% and 70%",
    ["coach.drill.bucket.b5"] = "Over 70%",
}
