-- A tiny dataset with the worst case of every limit of the contract: the longest question, labels and
-- explanation, the most options, and the tallest scenes.
local academy_sample = {}

local function say(name, params)
    return { key = "ex.sample." .. name, params = params }
end

local function options(count, long)
    local out = {}
    for index = 1, count do
        local id = string.char(string.byte("a") + index - 1)
        out[index] = { id = id, label = say(long and "long_label" or "short_label"), mistake = "concept" }
    end
    out[1].mistake = nil
    return out
end

local BEST_FIVE = {
    {
        id = "best_five.1.001",
        scene = { hero = "Ks 7d", board = "Kd 7c 2s 9h Jc" },
        steps = { {
            kind = "cards", pick = 5, ask = say("long_ask"), accept = { "Ks Kd 7d 7c Jc" },
            explain = say("made", { made = { hand = "Ks Kd 7d 7c Jc" }, spare = { cards = "9h 2s" } }),
        } },
    },
    {
        id = "best_five.1.002",
        scene = { hero = "As Ah", board = "Ad 7c 2s" },
        steps = {
            { kind = "choice", ask = say("long_ask"), options = options(4), answer = "a", mark = "As Ah Ad",
                explain = say("long_explain") },
            { kind = "cards", pick = 1, ask = say("long_ask"), accept = { "7c", "2s" }, explain = say("long_explain") },
        },
    },
}

local HAND_COMPARE = {
    {
        id = "hand_compare.1.001",
        scene = {
            board = "9h 8d 7c 2s Kd",
            hands = { { id = "a", cards = "Th Jc" }, { id = "b", cards = "Kh Kc" } },
        },
        steps = { {
            kind = "choice", ask = say("long_ask"), options = options(2), answer = "a", mark = "Th Jc 9h 8d 7c",
            explain = say("long_explain"),
        } },
    },
}

local RULES = {
    {
        id = "rules.1.001",
        scene = {
            hero = "Qh Qc",
            table = {
                hero = "co", blinds = { 5, 10 }, stack = 1000, stacks = { btn = 400 },
                actions = { { "utg", "raise", 30 }, { "mp", "fold" } },
            },
        },
        steps = { {
            kind = "choice", ask = say("long_ask"), options = options(3, true), answer = "a",
            explain = say("long_explain"),
        } },
    },
}

local POSITIONS = {
    {
        id = "positions.1.001",
        scene = {
            board = "Ad 7c 2s", pot = 1250, bet = 600,
            table = { hero = "bb", blinds = { 5, 10 }, stack = 100000, actions = { { "sb", "check" } } },
        },
        steps = { { kind = "seat", ask = say("long_ask"), accept = { "bb" }, explain = say("long_explain") } },
    },
}

local LESSON = {
    id = "lesson.01.01",
    title = say("lesson_title"),
    pages = {
        { text = say("page") },
        { text = say("page"), scene = { hero = "As Kh", board = "Ad 7c 2s 9h Jc" } },
        { exercise = "best_five.1.001" },
    },
}

local function entry(id)
    return { id = id, title = say("lesson_title") }
end

local function short_lesson(id)
    return { id = id, title = say("lesson_title"), pages = { { text = say("page") } } }
end

local INDEX = {
    version = 1,
    families = {
        { id = "best_five", levels = { 2 } }, { id = "hand_compare", levels = { 1 } },
        { id = "rules", levels = { 1 } }, { id = "positions", levels = { 1 } },
    },
    modules = {
        {
            id = "01", families = { "best_five", "hand_compare", "rules", "positions" },
            lessons = { entry("lesson.01.01"), entry("lesson.01.02") },
        },
        { id = "02", families = { "rules" }, lessons = { entry("lesson.02.01") } },
    },
}

local FILES = {
    index = INDEX,
    best_five_1 = BEST_FIVE,
    hand_compare_1 = HAND_COMPARE,
    rules_1 = RULES,
    positions_1 = POSITIONS,
    lesson_01_01 = LESSON,
    lesson_01_02 = short_lesson("lesson.01.02"),
    lesson_02_01 = short_lesson("lesson.02.01"),
}

function academy_sample.load(name)
    return FILES[name]
end

return academy_sample
