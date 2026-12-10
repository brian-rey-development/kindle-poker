-- The lessons of each module. A table is a page of text, with the scene it shows, and a string is the id
-- of an exercise asked in the middle of the lesson. Page texts live in i18n/*/lesson.lua.
local function cards(hero, board)
    return { scene = { hero = hero, board = board } }
end

local function hands(a, b, board)
    return { scene = { hands = { { id = "a", cards = a }, { id = "b", cards = b } }, board = board } }
end

local function seats(hero, board, actions, stacks)
    local spot = { hero = hero, blinds = { 5, 10 }, stack = 1000, stacks = stacks, actions = actions }
    return { scene = { table = spot, board = board } }
end

local FUNDAMENTALS = {
    id = "01",
    families = { "hand_recognition", "hand_compare", "best_five", "kickers", "rules", "positions" },
    lessons = {
        {
            {},
            cards("As Kh"),
            cards("As Kh", "Ad 7c 2s 9h Jc"),
            {},
            "hand_recognition.1.002",
        },
        {
            cards("Ah 9d", "Kc 7s 4d"),
            "hand_recognition.1.001",
            cards("Qs 8c", "Qd 5h 2c"),
            cards("Jh 7c", "Jd 7s 3h"),
            "hand_recognition.1.003",
            cards("9s 9d", "9h Kc 4s"),
            "hand_recognition.1.004",
        },
        {
            cards("8h 7c", "6d 5s 4h"),
            "hand_recognition.2.001",
            cards("Kh 9h", "7h 4h 2h"),
            "hand_recognition.2.002",
            cards("Ts Td", "Th 6c 6s"),
            "hand_recognition.2.003",
            cards("5s 5d", "5h 5c Ks"),
            cards("9s 8s", "7s 6s 5s"),
            "hand_recognition.2.005",
            {},
        },
        {
            cards("Ac Kd", "Ah 8s 6c 3d 2h"),
            "best_five.1.001",
            cards("Kc Kd", "9h 9s 4c 4d 2s"),
            "hand_recognition.5.002",
            "best_five.2.001",
            cards("4c 2d", "Ts Js Qh Kd Ac"),
            "best_five.5.002",
        },
        {
            hands("Ah Kd", "Qs Qc", "Ac 7d 4s 9h 2c"),
            "hand_compare.1.001",
            hands("Ah Kd", "As Tc", "Ad 8s 6c 3d 2h"),
            "kickers.1.001",
            hands("Ah 3d", "As 4c", "Ad Ks Qc Jd 9h"),
            "kickers.5.002",
            "hand_compare.3.001",
        },
        {
            seats("btn"),
            "positions.1.001",
            seats("sb"),
            "positions.1.002",
            "positions.1.003",
            seats("utg"),
            seats("btn"),
        },
        {
            seats("utg"),
            "positions.1.004",
            seats("sb", "Kd 7c 2s"),
            "positions.3.001",
            seats("sb", "Kd 7c 2s 9h"),
            seats("sb", "Kd 7c 2s 9h Jc"),
            "positions.4.001",
        },
        {
            seats("co", "Kd 7c 2s", { { "sb", "check" }, { "bb", "check" }, { "utg", "check" }, { "mp", "check" } }),
            "rules.1.002",
            seats("co", "Kd 7c 2s", { { "sb", "check" }, { "bb", "bet", 30 }, { "utg", "fold" }, { "mp", "fold" } }),
            "rules.1.003",
            "rules.2.001",
            seats("btn", nil, { { "utg", "raise", 30 }, { "mp", "fold" }, { "co", "fold" } }),
            "rules.3.001",
            seats("btn", nil, { { "utg", "raise", 30 }, { "mp", "fold" }, { "co", "all_in", 200 } }, { co = 200 }),
            {},
        },
    },
}

local function price(pot, bet, hero, board)
    return { scene = { pot = pot, bet = bet, hero = hero, board = board } }
end

local LIMPED_RAISE = { { "utg", "raise", 30 }, { "mp", "call" }, { "co", "fold" }, { "btn", "fold" }, { "sb", "fold" } }
local FOLDS_TO_CO = { { "utg", "fold" }, { "mp", "fold" } }

local PREFLOP = {
    id = "02",
    families = { "starting_hands", "opening", "stacks" },
    lessons = {
        { seats("utg"), "positions.4.002", seats("btn"), "positions.3.002", {} },
        {
            cards("As Ks"),
            cards("Ah Kd"),
            "starting_hands.1.002",
            cards("7s 7d"),
            "starting_hands.1.001",
            cards("Th 9c"),
            "starting_hands.1.003",
        },
        {
            cards("Ah Kc"),
            cards("Qs Qd"),
            cards("Ah 5h"),
            cards("9s 8s"),
            "starting_hands.1.004",
            "starting_hands.1.005",
        },
        {
            cards("As Ad"),
            "starting_hands.2.002",
            cards("Ks Qs"),
            "starting_hands.2.001",
            cards("Kd Qs"),
            "starting_hands.2.003",
        },
        {
            hands("As Ad", "Kh Kc"),
            "starting_hands.3.001",
            hands("Qs Qd", "Ah Kh"),
            "starting_hands.3.005",
            hands("As Kd", "Ah Qc"),
            "starting_hands.3.002",
            "starting_hands.4.001",
        },
        { seats("co", nil, FOLDS_TO_CO), seats("co", nil, FOLDS_TO_CO), "opening.1.001", {}, "opening.1.002" },
        { seats("utg"), cards("Ah Tc"), "opening.2.001", seats("mp", nil, { { "utg", "fold" } }), "opening.2.002" },
        {
            seats("co", nil, FOLDS_TO_CO),
            "opening.3.001",
            seats("btn", nil, { { "utg", "fold" }, { "mp", "fold" }, { "co", "fold" } }),
            "opening.4.001",
            {},
            "opening.3.002",
        },
        {
            seats("btn"),
            "stacks.1.001",
            seats("btn", nil, nil, { btn = 1000, bb = 250 }),
            "stacks.2.001",
            {},
            "stacks.4.001",
        },
        {
            seats("bb", nil, LIMPED_RAISE),
            "stacks.3.001",
            seats("bb", nil, LIMPED_RAISE),
            "stacks.5.001",
            {},
        },
    },
}

local PROBABILITY = {
    id = "03",
    families = { "outs", "chances", "pot_math" },
    lessons = {
        {
            cards("Ah 9h", "Kh 7h 2c"),
            "outs.1.001",
            cards("9s 8d", "7c 6h 2s"),
            "outs.1.002",
            cards("9s 8d", "6h 5c Ks"),
            "outs.1.003",
        },
        {
            cards("8s 8d", "Kh 7c 2s"),
            "outs.2.001",
            cards("As Kd", "9h 7c 2s"),
            "outs.2.002",
            cards("Jh Th", "9h 8h 2c"),
            "outs.3.001",
        },
        {
            cards("Ah 9h", "Kh 7h 2c 4s"),
            "chances.1.001",
            cards("Ah 9h", "Kh 7h 2c"),
            "chances.2.001",
            "chances.3.001",
        },
        {
            hands("Ah 9h", "Ks Kd", "Kh 7h 2c"),
            "outs.4.001",
            "outs.5.001",
            hands("Jh Th", "As Ad", "9h 8h 2c"),
            "chances.4.002",
        },
        { price(100, 50), "pot_math.1.001", price(100, 50), "pot_math.2.001", {} },
        {
            price(100, 50, "Ah 9h", "Kh 7h 2c 4s"),
            "pot_math.4.001",
            price(100, 20, "Ah 9h", "Kh 7h 2c 4s"),
            "pot_math.4.002",
            "pot_math.3.001",
            "pot_math.3.002",
        },
        { price(100, 50), price(100, 50), "pot_math.5.001", {}, "pot_math.5.002" },
        { hands("As Ad", "Kh Kc"), {}, "chances.5.001", {} },
    },
}

return { FUNDAMENTALS, PREFLOP, PROBABILITY }
