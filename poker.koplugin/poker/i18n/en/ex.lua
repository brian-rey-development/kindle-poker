return {
    ["ex.category.high_card"] = "High card",
    ["ex.category.pair"] = "Pair",
    ["ex.category.two_pair"] = "Two pair",
    ["ex.category.trips"] = "Three of a kind",
    ["ex.category.straight"] = "Straight",
    ["ex.category.flush"] = "Flush",
    ["ex.category.full_house"] = "Full house",
    ["ex.category.quads"] = "Four of a kind",
    ["ex.category.straight_flush"] = "Straight flush",

    ["ex.deck.higher.ask"] = "Which card is higher?",
    ["ex.deck.higher.explain"] = "{high} beats {low}. Ranks go from 2 to 10, then J, Q, K and A.",
    ["ex.deck.highest.ask"] = "Tap the highest card on the table.",
    ["ex.deck.highest.explain"] = "{cards} is the highest card on the table.",
    ["ex.deck.suit.clubs"] = "Tap the three clubs.",
    ["ex.deck.suit.diamonds"] = "Tap the three diamonds.",
    ["ex.deck.suit.hearts"] = "Tap the three hearts.",
    ["ex.deck.suit.spades"] = "Tap the three spades.",
    ["ex.deck.suit.explain"] = "All three cards show the same symbol, so they share a suit.",
    ["ex.deck.value.ask"] = "Tap the two cards with the same rank. Together they make a pair.",
    ["ex.deck.value.explain"] = "{cards} make a pair. The two cards have the same rank.",
    ["ex.deck.run.ask"] = "Tap the five cards with ranks in a row. They make a straight.",
    ["ex.deck.run.explain"] = "{cards} make a straight. An ace can go before the 2 or after the K.",

    ["ex.ranking.which.ask"] = "Which of these two hands wins?",
    ["ex.ranking.best.ask"] = "Which hand is the strongest?",
    ["ex.ranking.worst.ask"] = "Which hand is the weakest?",
    ["ex.ranking.next.high_card"] = "Which hand is just above high card?",
    ["ex.ranking.next.pair"] = "Which hand is just above a pair?",
    ["ex.ranking.next.two_pair"] = "Which hand is just above two pair?",
    ["ex.ranking.next.trips"] = "Which hand is just above three of a kind?",
    ["ex.ranking.next.straight"] = "Which hand is just above a straight?",
    ["ex.ranking.next.flush"] = "Which hand is just above a flush?",
    ["ex.ranking.next.full_house"] = "Which hand is just above a full house?",
    ["ex.ranking.next.quads"] = "Which hand is just above four of a kind?",
    ["ex.ranking.explain.high_card"] =
        "With high card, all five ranks differ, they do not run in order, and the cards are not all of "
        .. "the same suit. Here you have an ace, king, nine, six and three. Your highest card is an ace. "
        .. "High card is just below a pair.",
    ["ex.ranking.explain.pair"] =
        "A pair is two cards of the same rank, such as two sevens. It sits just above high card and just "
        .. "below two pair.",
    ["ex.ranking.explain.two_pair"] =
        "Two pair is two pairs of different ranks, such as two queens and two eights. It sits just above "
        .. "a pair and just below three of a kind.",
    ["ex.ranking.explain.trips"] =
        "Three of a kind is three cards of the same rank, such as three nines. It sits just above two "
        .. "pair and just below a straight.",
    ["ex.ranking.explain.straight"] =
        "A straight has five ranks in a row, like five through nine here. The cards are not all of the "
        .. "same suit. A straight sits just above three of a kind and just below a flush.",
    ["ex.ranking.explain.flush"] =
        "A flush has five cards of one suit, such as the ace, king, nine, six and three of hearts. It "
        .. "sits just above a straight and just below a full house.",
    ["ex.ranking.explain.full_house"] =
        "A full house has three cards of one rank and two of another, such as three tens and two sixes. "
        .. "It sits just above a flush and just below four of a kind.",
    ["ex.ranking.explain.quads"] =
        "Four of a kind is four cards of the same rank, such as four kings. It sits just above a full "
        .. "house and just below a straight flush.",
    ["ex.ranking.explain.straight_flush"] =
        "A straight flush has five ranks in a row, all in one suit. Five through nine of hearts is one "
        .. "example. It sits at the top, just above four of a kind.",

    ["ex.first_hand.preflop.ask"] = "Everyone before you folded. These are your two cards. What do you do?",
    ["ex.first_hand.preflop.explain.a"] =
        "You have two high cards. Either of your two cards can make a high pair with a card on the table. "
        .. "You raise to 30 and the big blind calls.",
    ["ex.first_hand.preflop.explain.b"] =
        "You already have a high pair, two queens. You raise to 30 and the big blind calls.",
    ["ex.first_hand.preflop.explain.c"] =
        "You have two high cards of the same suit. Either of your two cards can make a high pair with a "
        .. "card on the table. You raise to 30 and the big blind calls.",
    ["ex.first_hand.flop.ask"] =
        "The three flop cards are out. Your opponent checks, which means passing without betting. What do "
        .. "you do?",
    ["ex.first_hand.flop.explain.a"] =
        "Your ace and the ace on the table make a pair. You bet because a weaker pair can call. You could "
        .. "also check and stay in for free, so there is no reason to fold.",
    ["ex.first_hand.flop.explain.b"] =
        "You have a pair of queens. You bet because it beats any pair your opponent could make with one "
        .. "card from the table. You could also check and stay in for free, so there is no reason to fold.",
    ["ex.first_hand.flop.explain.c"] =
        "Your king and the king on the table make a pair. You bet because a weaker pair can call. You "
        .. "could also check and stay in for free, so there is no reason to fold.",
    ["ex.first_hand.turn.ask.a"] =
        "You bet and your opponent called. The fourth card is out and you both check. What happens next?",
    ["ex.first_hand.turn.ask.b"] = "Suppose you bet now and your opponent folds. What happens?",
    ["ex.first_hand.turn.ask.c"] = "Your opponent bets now. How many chips do you need to put in to call?",
    ["ex.first_hand.turn.river"] = "The last card is dealt",
    ["ex.first_hand.turn.win"] = "You win the pot now",
    ["ex.first_hand.turn.lose"] = "You lose the pot",
    ["ex.first_hand.turn.show"] = "You both show your cards",
    ["ex.first_hand.turn.explain.a"] =
        "Both players check, so the round ends. The last card, called the river, is dealt.",
    ["ex.first_hand.turn.explain.b"] =
        "You win the pot as soon as your opponent folds. Neither of you has to show your cards.",
    ["ex.first_hand.turn.explain.c"] = "You put in 50 chips to call. That matches your opponent's bet.",
    ["ex.first_hand.river.ask"] = "All five cards are out. What hand do you have?",
    ["ex.first_hand.river.explain.a"] = "You have a pair of aces. Your ace goes with the ace on the table.",
    ["ex.first_hand.river.explain.b"] =
        "You have two pair. Your two queens make one pair and the two fives on the table make the other.",
    ["ex.first_hand.river.explain.c"] = "You have a pair of kings. Your king goes with the king on the table.",
    ["ex.first_hand.showdown.ask"] =
        "You both show your cards. Hand A is yours and hand B is your opponent's. Who wins?",
    ["ex.first_hand.showdown.explain.a"] =
        "You win with a pair of aces. Your opponent also has a pair of aces, so compare the highest card "
        .. "outside each pair. Your king is higher than the queen.",
    ["ex.first_hand.showdown.explain.b"] =
        "You win with queens and fives. Your opponent has eights and fives. The higher pair decides, and "
        .. "your queens are higher than the eights.",
    ["ex.first_hand.showdown.explain.c"] =
        "Your opponent wins. You both have a pair of kings, so compare the highest card outside each "
        .. "pair. The ace is higher than your jack. You can lose with a good hand.",

    ["ex.hand_recognition.ask"] = "What hand do you have?",
    ["ex.hand_recognition.explain"] = "{made}. The five cards are {five}.",
    ["ex.hand_recognition.why.fourFlush"] = "You have four cards of the same suit. A flush takes five.",
    ["ex.hand_recognition.why.fourStraight"] =
        "You have {four} for a straight. You need one more card.",
    ["ex.hand_recognition.why.splitStraightFlush"] =
        "Your straight is {straight} and your flush is {flush}. They use different sets of five cards. "
        .. "A straight flush needs the same five cards to make both.",
    ["ex.hand_recognition.why.threePairs"] =
        "A full house needs three cards of one rank. Only two of your three pairs fit in a five-card hand.",
    ["ex.hand_recognition.why.twoTrips"] =
        "You have two sets of three. Use the higher set and two cards from the lower one for a full house.",

    ["ex.hand_compare.ask"] = "Who wins the pot?",
    ["ex.hand_compare.handA"] = "Hand A",
    ["ex.hand_compare.handB"] = "Hand B",
    ["ex.hand_compare.split"] = "Split the pot",
    ["ex.hand_compare.explainWin"] =
        "Hand {winner} wins. {best} is the winning hand. {other} is a weaker type of hand.",
    ["ex.hand_compare.explainRank"] =
        "Both hands are the same type, so the higher cards decide. Hand {winner} wins. {best} for the winner. "
        .. "{other} for the other player.",
    ["ex.hand_compare.explainFull"] =
        "Both hands are full houses. Compare the three matching cards first. "
        .. "Compare the pairs only if the groups of three tie. Hand {winner} wins. {best} for the winner. "
        .. "{other} for the other player.",
    ["ex.hand_compare.explainKicker"] =
        "{made} for both players. The winner has {winnerFive}. The other player has {loserFive}. "
        .. "Compare the cards one by one in that order. "
        .. "The first difference is {high} against {low}, so hand {winner} wins.",
    ["ex.hand_compare.explainSplit"] =
        "{made} for both players. Their five cards match in rank, so they split the pot.",
    ["ex.hand_compare.why.split"] =
        "Both players use five cards of the same ranks, so they split the pot. The extra cards don't count.",
    ["ex.hand_compare.why.kicker"] =
        "When both players have the same hand, compare their five cards one by one, most important first. "
        .. "The first difference decides who wins.",

    ["ex.best_five.ask"] = "Tap the five cards that make your best hand.",
    ["ex.best_five.explain"] = "{made}. Your best five cards are {five}.",
    ["ex.best_five.explainAny"] =
        "{made} is your best hand. You can make it with {five}. "
        .. "You can swap in another card of the same rank and get the same result.",
    ["ex.best_five.explainBoard"] =
        "{made} with the five cards on the board. Neither of your cards improves that hand.",
    ["ex.best_five.explainOne"] = "{made}. You use one of your two cards and four from the board.",

    ["ex.kickers.ask"] = "Both hands are the same kind. Which card in the winning hand decides it, or is it a tie?",
    ["ex.kickers.card"] = "{card}",
    ["ex.kickers.none"] = "None, it's a tie",
    ["ex.kickers.explain"] = "{made} for both players. The first difference is {high} against {low}, so {winner} wins.",
    ["ex.kickers.explainTie"] =
        "{made} for both players. Their five cards match in rank and the extra cards don't count.",
    ["ex.kickers.why.shared"] = "This card counts in both hands, so it can't break the tie.",
    ["ex.kickers.why.outside"] =
        "This card can't break the tie because the best five cards match in rank for both players.",

    ["ex.action.check"] = "Check",
    ["ex.action.call"] = "Call",
    ["ex.action.bet"] = "Bet",
    ["ex.action.raise"] = "Raise",

    ["ex.rules.valid.ask"] = "It's your turn. Which of these moves can you make?",
    ["ex.rules.valid.blind"] =
        "Before the flop, the big blind counts as a bet. You can't check because you haven't matched it. "
        .. "You can call, raise or fold.",
    ["ex.rules.valid.facing"] =
        "Someone has bet and you haven't matched it, so you can't check. "
        .. "You can't bet because there's already a bet. You can call, raise or fold.",
    ["ex.rules.valid.open"] = "Nobody has bet this round, so you can check or bet. There's nothing to call.",
    ["ex.rules.valid.paid"] =
        "You can check or raise because nobody raised and your big blind already matches the bet.",
    ["ex.rules.toCall.ask"] = "How many more chips do you need to call?",
    ["ex.rules.toCall.explain"] = "The bet is {bet} and you've put in {paid}, so you need {need} more chips.",
    ["ex.rules.chips"] = "{amount} chips",
    ["ex.rules.raiseTo"] = "Raise to {amount}",
    ["ex.rules.minRaise.ask"] = "What's the smallest total you can raise to?",
    ["ex.rules.minRaise.explain"] =
        "The last bet or raise added {size} chips. You have to add at least that much, so the smallest total is {min}.",
    ["ex.rules.reopen.ask"] = "You raised, then an opponent went all-in. Can you raise again?",
    ["ex.rules.reopen.yes"] = "Yes",
    ["ex.rules.reopen.no"] = "No, only call or fold",
    ["ex.rules.reopen.full"] =
        "Yes. The all-in adds {extra} to your total bet, enough for the minimum raise of {size}. "
        .. "The big blind is still in the hand and has chips left to call a raise.",
    ["ex.rules.reopen.alone"] =
        "No. The all-in adds {extra}, enough for the minimum raise of {size}. "
        .. "Everyone else folded and your only opponent has no chips left. You can only call or fold.",
    ["ex.rules.reopen.short"] =
        "You can only call or fold. The all-in is {extra} above your total. A full raise takes at least {size}.",

    ["ex.positions.button.ask"] = "Tap the seat with the button.",
    ["ex.positions.button.explain"] =
        "The button marks the dealer's seat. "
        .. "From the flop on, the player on the button goes last if still in the hand.",
    ["ex.positions.smallBlind.ask"] = "Tap the player who posts the small blind.",
    ["ex.positions.smallBlind.explain"] = "The player just to the left of the button posts the small blind.",
    ["ex.positions.bigBlind.ask"] = "Tap the player who posts the big blind.",
    ["ex.positions.bigBlind.explain"] = "The player two seats to the left of the button posts the big blind.",
    ["ex.positions.firstPreflop.ask"] = "Who acts first before the flop?",
    ["ex.positions.firstPreflop.explain"] = "UTG goes first before the flop because it's just left of the big blind.",
    ["ex.positions.after.ask"] = "Who acts right after you before the flop?",
    ["ex.positions.after.explain"] = "Turns go to the left, so {seat} goes right after you.",
    ["ex.positions.before.ask"] = "Before the flop, who acts just before you?",
    ["ex.positions.before.explain"] = "Turns go to the left, so {seat} goes right before you.",
    ["ex.positions.toAct.ask"] = "Whose turn is it now?",
    ["ex.positions.toAct.flop"] =
        "From the flop on, start with the first player still in the hand to the left of the button. "
        .. "Play moves left and the players before {seat} have checked.",
    ["ex.positions.toAct.allIn"] =
        "{allIn} is all-in and has no more decisions to make. Skip that seat and anyone who folded. "
        .. "It's {seat}'s turn.",
    ["ex.positions.toAct.preflop"] =
        "Before the flop, a raise goes back around to everyone still in. Skip anyone who folded to reach {seat}.",

    ["ex.starting_hands.kind.ask"] = "What kind of starting hand is this?",
    ["ex.starting_hands.kind.pair"] = "Pair",
    ["ex.starting_hands.kind.suitedConnector"] = "Suited and consecutive",
    ["ex.starting_hands.kind.suited"] = "Suited with a gap",
    ["ex.starting_hands.kind.connector"] = "Offsuit and consecutive",
    ["ex.starting_hands.kind.offsuit"] = "Offsuit with a gap",
    ["ex.starting_hands.explain.pair"] = "{hand} is a pair because both cards have the same rank.",
    ["ex.starting_hands.explain.suited"] = "In {hand}, the ranks have a gap and the s means both cards share a suit.",
    ["ex.starting_hands.explain.offsuit"] =
        "In {hand}, the ranks have a gap and the o means the cards have different suits.",
    ["ex.starting_hands.explain.suitedConnector"] =
        "In {hand}, the ranks are consecutive, which helps you make straights. The shared suit helps you "
        .. "make flushes.",
    ["ex.starting_hands.explain.connector"] =
        "In {hand}, the ranks are consecutive, which helps you make straights. With two suits, you can use "
        .. "only one card for a flush.",
    ["ex.starting_hands.ways.ask"] = "Counting suits, how many ways can you be dealt {hand}?",
    ["ex.starting_hands.ways.option"] = "{count} ways",
    ["ex.starting_hands.ways.pair"] =
        "There are four cards of that rank. Pick any two to make {hand}. That gives you {count} different "
        .. "pairs.",
    ["ex.starting_hands.ways.suited"] =
        "Both cards in {hand} must share a suit. There are four suits, so there are {count} ways.",
    ["ex.starting_hands.ways.offsuit"] =
        "For {hand}, pick one of four suits for the first card and one of three for the second. That's "
        .. "{count} ways.",
    ["ex.starting_hands.favorite.ask"] =
        "With no cards on the board yet, which hand wins more often if both see all five cards?",
    ["ex.starting_hands.favorite.pairs"] = "Hand {winner} has the higher pair, so it wins about {share}% of the time.",
    ["ex.starting_hands.favorite.dominated"] =
        "Both hands share their high card. Hand {winner} has the better second card and wins about {share}% "
        .. "of the time.",
    ["ex.starting_hands.favorite.pairOver"] =
        "Hand {winner} has a pair and wins about {share}% of the time. The lower cards usually need two "
        .. "pair, a straight or a flush.",
    ["ex.starting_hands.favorite.bigCards"] =
        "Hand {winner} has two higher cards and wins about {share}% of the time. The lower cards can still "
        .. "win by making the better hand.",
    ["ex.starting_hands.favorite.race"] =
        "A pair against two higher cards is close to a coin flip. Hand {winner} has a slight edge and wins "
        .. "about {share}% of the time.",
    ["ex.starting_hands.share.ask"] = "About how often does hand A win?",
    ["ex.starting_hands.share.option"] = "About {share}%",

    ["ex.opening.ask"] = "Nobody has entered the pot before you. By the chart, raise or fold?",
    ["ex.opening.raise"] = "Raise",
    ["ex.opening.fold"] = "Fold",
    ["ex.opening.explain.raise"] =
        "Your hand is good enough to raise. Only {top} out of 100 starting hands are as good as yours or "
        .. "better. From {seat}, the chart says to raise with the best {share} out of 100. So raise.",
    ["ex.opening.explain.fold"] =
        "Your hand is too weak to raise. As many as {top} out of 100 starting hands are as good as yours or "
        .. "better. From {seat}, the chart says to raise only with the best {share} out of 100. So fold.",

    ["ex.stacks.depth.ask"] = "How many big blinds are in your stack?",
    ["ex.stacks.depth.explain"] = "Divide your {stack} chips by the big blind of {blind}. That's {count} big blinds.",
    ["ex.stacks.blinds"] = "{amount} big blinds",
    ["ex.stacks.effective.ask"] =
        "If you and {seat} play this hand, what's the most either of you can lose to the other?",
    ["ex.stacks.effective.explain"] =
        "Against this player, you can win or lose only {amount} chips, the shorter stack. The rest of the "
        .. "{other} chips are safe against this player. That smaller amount is called the effective stack.",
    ["ex.stacks.effectiveBlinds.ask"] = "What's the effective stack between you and {seat}, in big blinds?",
    ["ex.stacks.effectiveBlinds.explain"] =
        "The shorter stack has {amount} chips. Divide by the big blind of {blind} to get {count} big blinds.",
    ["ex.stacks.pot.ask"] = "How many chips are in the pot right now?",
    ["ex.stacks.pot.explain"] =
        "The two blinds put in {blinds} chips. Multiply {raise} chips per player by {players} and add that "
        .. "to the blinds. The pot has {pot} chips.",
    ["ex.stacks.after.ask"] = "If you call, how many chips will be in the pot?",
    ["ex.stacks.after.explain"] =
        "The pot has {pot} chips. Your blind is already in, so add just {call} to get {total}.",

    ["ex.outs.option"] = "{count} cards",
    ["ex.outs.flush.ask"] = "How many cards give you a flush on the next card?",
    ["ex.outs.flush.explain"] =
        "There are 13 cards of each suit and you can see 4 of yours. That leaves {count} to make your flush.",
    ["ex.outs.straight.ask"] = "How many cards can complete your straight on the next card?",
    ["ex.outs.open.explain"] =
        "You can finish your straight at either end. Count four cards for each end, for a total of {count}.",
    ["ex.outs.gutshot.explain"] =
        "Only one rank fills the gap in your straight, and there are {count} cards of that rank.",
    ["ex.outs.set.ask"] = "How many cards give you three of a kind on the next card?",
    ["ex.outs.set.explain"] = "You hold a pair, so the other {count} cards of that rank give you three of a kind.",
    ["ex.outs.overcards.ask"] = "How many cards can pair one of your cards on the next draw?",
    ["ex.outs.overcards.explain"] =
        "Three cards remain for each of your two ranks, so {count} cards can pair one of yours.",
    ["ex.outs.onePair.ask"] =
        "You have a pair. How many unseen cards have the same rank as one of your two cards?",
    ["ex.outs.onePair.explain"] =
        "Two cards of your paired rank give you three of a kind, and three of your other rank give you two "
        .. "pair. That makes {count} in all.",
    ["ex.outs.twoPair.ask"] = "You have two pair. How many cards give you a full house?",
    ["ex.outs.twoPair.explain"] =
        "Two cards of each paired rank are left. Any of those {count} cards turns one pair into three of a "
        .. "kind for a full house.",
    ["ex.outs.combo.ask"] = "How many cards give you a straight or a flush on the next card?",
    ["ex.outs.combo.explain"] =
        "Count the cards that make a flush. Then add the cards you still haven't counted that make a "
        .. "straight. That's {count} in all.",
    ["ex.outs.rival.ask"] = "Hand A is behind. How many cards put it ahead on the river?",
    ["ex.outs.rival.explain"] = "{mine} for A and {theirs} for B. Of the cards left, {count} put A ahead.",
    ["ex.outs.spoiled.ask"] = "A is drawing to a flush. How many cards make A win?",
    ["ex.outs.spoiled.explain"] =
        "Of the {flush} cards that complete A's flush, B still wins in {bad} cases. Subtract those to get "
        .. "{count} winning cards.",

    ["ex.chances.turn.ask"] = "You have {count} outs and one card to come. About how often do you hit?",
    ["ex.chances.flop.ask"] = "You have {count} outs and two cards to come. About how often do you hit?",
    ["ex.chances.find.turn"] =
        "You're one card short of a straight or flush. With one card left, about how often do you make it?",
    ["ex.chances.find.flop"] =
        "You're one card short of a straight or flush. With two cards left, about how often do you make it?",
    ["ex.chances.explain.turn"] =
        "Use the rule of 2 with one card to come. Multiply your {count} outs by 2 to get about {share}%.",
    ["ex.chances.explain.flop"] =
        "Use the rule of 4 with two cards to come. Multiply your {count} outs by 4 to get about {share}%.",
    ["ex.chances.ahead.ask"] = "From this flop, which hand wins more often?",
    ["ex.chances.ahead.clear"] = "Hand {winner} already has the better hand and wins {share}% of the time.",
    ["ex.chances.ahead.trap"] =
        "Hand {winner} is behind now. Many cards can put it ahead on the turn or river, so it wins {share}% "
        .. "of the time.",
    ["ex.chances.share.explain"] = "Count every possible turn and river. Hand A wins {share}% of the time.",

    ["ex.pot_math.total.ask"] = "If you call, how many chips will be in the pot?",
    ["ex.pot_math.total.explain"] =
        "Add {pot} from the middle, {bet} from your opponent and {bet} from you. The pot will have {total} "
        .. "chips.",
    ["ex.pot_math.percent"] = "{share}%",
    ["ex.pot_math.need.ask"] = "How often do you need to win to break even when you call?",
    ["ex.pot_math.need.explain"] =
        "Divide the {bet} you pay by the final pot of {total}. You need to win {share}% of the time to break "
        .. "even.",
    ["ex.pot_math.known.ask"] = "You win {share}% of the time. Betting ends if you call. Call or fold?",
    ["ex.pot_math.decide.call"] = "Your {share}% chance is above the {need}% you need, so calling pays.",
    ["ex.pot_math.decide.fold"] = "Your {share}% chance is below the {need}% you need, so fold.",
    ["ex.pot_math.draw.ask"] =
        "One card left. You win only if you hit your draw, and there's no more betting. Call or fold?",
    ["ex.pot_math.draw.call"] =
        "Multiply {count} outs by 2 to get about {share}%. That's above the {need}% you need, so call.",
    ["ex.pot_math.draw.fold"] =
        "Multiply {count} outs by 2 to get about {share}%. That's below the {need}% you need, so fold.",
    ["ex.pot_math.value.ask"] =
        "You win {share}% of the time and there's no more betting. What's your average result per call?",
    ["ex.pot_math.value.win"] = "Win {amount}",
    ["ex.pot_math.value.lose"] = "Lose {amount}",
    ["ex.pot_math.value.even"] = "Break even",
    ["ex.pot_math.value.gain"] =
        "You win {win} chips {share}% of the time, for an average gain of {won}. You lose {bet} chips the "
        .. "other {rest}%, for an average loss of {lost}. Since {won} is bigger, you earn the difference by "
        .. "calling.",
    ["ex.pot_math.value.loss"] =
        "You win {win} chips {share}% of the time, for an average gain of {won}. You lose {bet} chips the "
        .. "other {rest}%, for an average loss of {lost}. Since {lost} is bigger, you lose the difference by "
        .. "calling.",

    ["ex.action.fold"] = "Fold",
}
