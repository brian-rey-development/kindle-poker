package.path = "tools/?.lua;" .. package.path

local actions = require("poker/core/engine/actions")
local cards = require("poker/core/cards")
local hand_description = require("poker/core/hand_description")
local i18n = require("poker/i18n/init")
local reducer = require("poker/core/engine/reducer")
local state = require("poker/core/engine/state")
local reference = require("support/reference_evaluator")

local DATA = "poker.koplugin/poker/academy/data/"
local LANGUAGES = { "es", "en" }
local LIMITS = { ask = 120, label = 28, explain = 300, why = 300 }
local MISTAKES = { concept = true, math = true, reading = true, applying = true }
local MIN_OPTIONS, MAX_OPTIONS = 2, 5
local HAND_SIZE = 5
local MAX_HANDS = 2
local PAGE_LIMIT, TITLE_LIMIT = 350, 28
local MAX_LONG_OPTIONS, SHORT_LABEL = 3, 18
local SEAT_OF = { btn = 1, sb = 2, bb = 3, utg = 4, mp = 5, co = 6 }
local POSITION_OF = {}
for position, seat in pairs(SEAT_OF) do POSITION_OF[seat] = position end

local function load_data(name)
    return dofile(DATA .. name .. ".lua")
end

local index = load_data("index")

local function exercises_of(family_id)
    local out = {}
    for _, family in ipairs(index.families) do
        if family.id == family_id then
            for level in ipairs(family.levels) do
                for _, exercise in ipairs(load_data(family_id .. "_" .. level)) do out[#out + 1] = exercise end
            end
        end
    end
    return out
end

local function all_exercises()
    local out = {}
    for _, family in ipairs(index.families) do
        for _, exercise in ipairs(exercises_of(family.id)) do out[#out + 1] = exercise end
    end
    return out
end

local function parse(text)
    return assert(cards.parse_list(text or ""))
end

local function join(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, card in ipairs(list) do out[#out + 1] = card end
    end
    return out
end

local function scene_cards(scene)
    local all = join(parse(scene.hero), parse(scene.board))
    for _, hand in ipairs(scene.hands or {}) do all = join(all, parse(hand.cards)) end
    return all
end

local function option_by_id(step, id)
    for _, option in ipairs(step.options) do
        if option.id == id then return option end
    end
end

-- Core renders the hand and cards tags in the app. This stands in for it to measure the text.
local function render(lang, message)
    local t = i18n.new(lang)
    local params = {}
    for name, value in pairs(message.params or {}) do
        if type(value) == "table" and value.hand then
            params[name] = hand_description.render(hand_description.describe(parse(value.hand)), t)
        elseif type(value) == "table" and value.cards then
            params[name] = value.cards
        else
            params[name] = value
        end
    end
    return t(message.key, params)
end

local function length(text)
    local _, count = text:gsub("[^\128-\191]", "")
    return count
end

local function messages_of(step)
    local out = { { kind = "ask", message = step.ask }, { kind = "explain", message = step.explain } }
    for _, option in ipairs(step.options or {}) do
        out[#out + 1] = { kind = "label", message = option.label }
        if option.why then out[#out + 1] = { kind = "why", message = option.why } end
    end
    return out
end

local function check_text(id, entry)
    for _, lang in ipairs(LANGUAGES) do
        local strings = require("poker/i18n/" .. lang .. "/ex")
        local key = entry.message.key
        assert(strings[key], id .. " has no " .. lang .. " text for " .. key)
        local text = render(lang, entry.message)
        assert(not text:find("{%w+}"), id .. " leaves a placeholder in " .. lang .. " " .. text)
        assert(length(text) <= LIMITS[entry.kind], id .. " is too long in " .. lang .. " " .. text)
    end
end

local function check_choice(id, step)
    assert(#step.options >= MIN_OPTIONS and #step.options <= MAX_OPTIONS, id .. " option count")
    assert(option_by_id(step, step.answer), id .. " answer is not an option")
    local ids = {}
    for _, option in ipairs(step.options) do
        assert(not ids[option.id], id .. " repeats an option id")
        ids[option.id] = true
        if option.id == step.answer then
            assert.is_nil(option.mistake, id)
        else
            assert(MISTAKES[option.mistake], id .. " wrong option needs a mistake")
        end
    end
    for _, lang in ipairs(LANGUAGES) do
        local seen = {}
        for _, option in ipairs(step.options) do
            local text = render(lang, option.label)
            assert(not seen[text], id .. " shows two options as " .. text)
            seen[text] = true
        end
    end
end

local function check_cards(id, exercise)
    local present = {}
    for _, card in ipairs(scene_cards(exercise.scene)) do
        assert(not present[card], id .. " deals a card twice")
        present[card] = true
    end
    local function named(text)
        for _, card in ipairs(parse(text)) do assert(present[card], id .. " names a card off the scene " .. text) end
    end
    for _, step in ipairs(exercise.steps) do
        if step.mark then named(step.mark) end
        for _, accepted in ipairs(step.kind == "cards" and step.accept or {}) do named(accepted) end
        for _, entry in ipairs(messages_of(step)) do
            for _, value in pairs(entry.message.params or {}) do
                if type(value) == "table" and (value.cards or value.hand) then named(value.cards or value.hand) end
            end
        end
    end
end

-- The table takes part of the screen, so more than three options only fit when they are all short.
local function check_layout(exercise)
    assert(#(exercise.scene.hands or {}) <= MAX_HANDS, exercise.id .. " shows too many hands")
    for _, step in ipairs(exercise.steps) do
        if exercise.scene.table and step.kind == "choice" and #step.options > MAX_LONG_OPTIONS then
            for _, lang in ipairs(LANGUAGES) do
                for _, option in ipairs(step.options) do
                    assert(length(render(lang, option.label)) <= SHORT_LABEL, exercise.id .. " label too long")
                end
            end
        end
    end
end

-- What a player can tell apart in a table question whose answer ignores chip sizes.
local function table_shape(exercise)
    local spot = exercise.scene.table
    local parts = { exercise.steps[1].ask.key, spot.hero, exercise.scene.board and "flop" or "preflop" }
    for _, move in ipairs(spot.actions or {}) do parts[#parts + 1] = move[1] .. " " .. move[2] end
    return table.concat(parts, ",")
end

local function ignores_chips(exercise)
    local key = exercise.steps[1].ask.key
    return key:find("^ex%.positions%.") ~= nil or key == "ex.rules.valid.ask"
end

local function value_of(...)
    return reference.evaluate(join(...))
end

local function every_five(seven, visit)
    for first = 1, #seven - 1 do
        for second = first + 1, #seven do
            local five = {}
            for i, card in ipairs(seven) do
                if i ~= first and i ~= second then five[#five + 1] = card end
            end
            visit(five)
        end
    end
end

local function best_sets(seven)
    local best, out = reference.evaluate(seven), {}
    every_five(seven, function(five)
        if reference.evaluate(five) == best then
            table.sort(five)
            out[#out + 1] = cards.text(five)
        end
    end)
    table.sort(out)
    return out
end

local function sorted_text(text)
    local list = parse(text)
    table.sort(list)
    return cards.text(list)
end

-- Ranks of the best five, groups first and then high to low, which is the order that breaks ties.
local function tiebreak_ranks(seven)
    local best = parse(best_sets(seven)[1])
    local count = {}
    for _, card in ipairs(best) do count[cards.rank(card)] = (count[cards.rank(card)] or 0) + 1 end
    local ranks = {}
    for i, card in ipairs(best) do ranks[i] = cards.rank(card) end
    table.sort(ranks, function(a, b)
        if count[a] ~= count[b] then return count[a] > count[b] end
        return a > b
    end)
    return ranks
end

local function deciding_rank(winner, loser)
    local mine, theirs = tiebreak_ranks(winner), tiebreak_ranks(loser)
    for i = 1, HAND_SIZE do
        if mine[i] ~= theirs[i] then return mine[i] end
    end
end

local function two_hands(scene)
    local board = parse(scene.board)
    return join(parse(scene.hands[1].cards), board), join(parse(scene.hands[2].cards), board)
end

local function in_a_best_hand(card, seven)
    for _, five in ipairs(best_sets(seven)) do
        for _, other in ipairs(parse(five)) do
            if other == card then return true end
        end
    end
    return false
end

local function check_shared_claims(exercise, step, a, b)
    for _, option in ipairs(step.options) do
        if option.why and option.why.key == "ex.kickers.why.shared" then
            local card = parse(option.label.params.card.cards)[1]
            assert(in_a_best_hand(card, a) and in_a_best_hand(card, b), exercise.id .. " card is not shared")
        end
    end
end

local function open_table(scene)
    local spot, flop = scene.table, scene.board ~= nil
    local seats = {}
    for position, seat in pairs(SEAT_OF) do
        local stack = spot.stacks and spot.stacks[position] or spot.stack
        seats[#seats + 1] = { seat = seat, stack = flop and stack + spot.blinds[2] or stack }
    end
    local config = { seats = 6, small_blind = spot.blinds[1], big_blind = spot.blinds[2], ante = 0 }
    local st = state.new_hand(config, seats, SEAT_OF.btn, cards.deck(), 1)
    if not flop then return st end
    for _ = 1, 5 do st = assert(reducer.apply(st, st.to_act, { type = "call" })) end
    return assert(reducer.apply(st, st.to_act, { type = "check" }))
end

local function replay(id, scene)
    local st = open_table(scene)
    for _, move in ipairs(scene.table.actions or {}) do
        assert.are.equal(POSITION_OF[st.to_act], move[1], id .. " moves out of turn")
        st = assert(reducer.apply(st, st.to_act, { type = move[2], amount = move[3] }))
    end
    return st
end

local function check_lesson_text(key, limit)
    for _, lang in ipairs(LANGUAGES) do
        local text = require("poker/i18n/" .. lang .. "/lesson")[key]
        assert(text, "no " .. lang .. " text for " .. key)
        assert(length(text) <= limit, key .. " is too long in " .. lang)
    end
end

local function check_page(id, page, known)
    if page.exercise then
        assert(known[page.exercise], id .. " asks an exercise that does not exist " .. page.exercise)
        return
    end
    check_lesson_text(page.text.key, PAGE_LIMIT)
    if not page.scene then return end
    local present = {}
    for _, card in ipairs(scene_cards(page.scene)) do
        assert(not present[card], page.text.key .. " deals a card twice")
        present[card] = true
    end
    if page.scene.table then replay(page.text.key, page.scene) end
end

local function check_lesson(entry, file, known)
    local lesson = load_data(file)
    assert.are.equal(entry.id, lesson.id)
    assert.are.same(entry.title, lesson.title)
    check_lesson_text(lesson.title.key, TITLE_LIMIT)
    for _, page in ipairs(lesson.pages) do check_page(lesson.id, page, known) end
end

local function move_of(option)
    return option.label.key:match("ex%.action%.(%a+)")
end

local RULES = {
    ["ex.rules.valid.ask"] = function(id, step, st)
        local legal = actions.legal(st)
        for _, option in ipairs(step.options) do
            assert.are.equal(option.id == step.answer, legal[move_of(option)] and true or false, id)
        end
    end,
    ["ex.rules.toCall.ask"] = function(id, step, st)
        local need = actions.legal(st).call - st.players[st.to_act].committed
        assert.are.equal(need, option_by_id(step, step.answer).label.params.amount.chips, id)
    end,
    ["ex.rules.minRaise.ask"] = function(id, step, st)
        local legal = actions.legal(st)
        assert.are.equal((legal.raise or legal.bet).min, option_by_id(step, step.answer).label.params.amount.chips, id)
    end,
    ["ex.rules.reopen.ask"] = function(id, step, st)
        assert.are.equal(actions.legal(st).raise and "yes" or "no", step.answer, id)
    end,
}

local function blind_position(st, kind)
    for _, event in ipairs(st.log) do
        if event.type == "blind_posted" and event.kind == kind then return POSITION_OF[event.seat] end
    end
end

local function play_until(st, position, kind)
    local previous
    while POSITION_OF[st.to_act] ~= position do
        previous = POSITION_OF[st.to_act]
        st = assert(reducer.apply(st, st.to_act, { type = kind }))
    end
    return st, previous
end

local POSITIONS = {
    ["ex.positions.button.ask"] = function(_, st) return POSITION_OF[st.button] end,
    ["ex.positions.smallBlind.ask"] = function(_, st) return blind_position(st, "small") end,
    ["ex.positions.bigBlind.ask"] = function(_, st) return blind_position(st, "big") end,
    ["ex.positions.firstPreflop.ask"] = function(_, st) return POSITION_OF[st.to_act] end,
    ["ex.positions.after.ask"] = function(scene, st)
        local at_hero = play_until(st, scene.table.hero, "fold")
        return POSITION_OF[assert(reducer.apply(at_hero, at_hero.to_act, { type = "call" })).to_act]
    end,
    ["ex.positions.before.ask"] = function(scene, st)
        local _, previous = play_until(st, scene.table.hero, "call")
        return previous
    end,
    ["ex.positions.toAct.ask"] = function(_, st) return POSITION_OF[st.to_act] end,
}

local ANSWERS = {
    hand_recognition = function(exercise, step)
        local all = join(parse(exercise.scene.hero), parse(exercise.scene.board))
        local expected = "ex.category." .. reference.category(reference.evaluate(all))
        assert.are.equal(expected, option_by_id(step, step.answer).label.key, exercise.id)
    end,
    hand_compare = function(exercise, step)
        local a, b = two_hands(exercise.scene)
        local va, vb = value_of(a), value_of(b)
        local expected = va == vb and "split" or (va > vb and "a" or "b")
        assert.are.equal(expected, step.answer, exercise.id)
    end,
    best_five = function(exercise, step)
        local accepted = {}
        for i, text in ipairs(step.accept) do accepted[i] = sorted_text(text) end
        table.sort(accepted)
        local seven = join(parse(exercise.scene.hero), parse(exercise.scene.board))
        assert.are.same(best_sets(seven), accepted, exercise.id)
        assert.are.equal(HAND_SIZE, step.pick, exercise.id)
    end,
    kickers = function(exercise, step)
        local a, b = two_hands(exercise.scene)
        check_shared_claims(exercise, step, a, b)
        local va, vb = value_of(a), value_of(b)
        local label = option_by_id(step, step.answer).label
        if va == vb then
            assert.are.equal("ex.kickers.none", label.key, exercise.id)
            return
        end
        local expected = deciding_rank(va > vb and a or b, va > vb and b or a)
        assert.are.equal(expected, cards.rank(parse(label.params.card.cards)[1]), exercise.id)
    end,
    rules = function(exercise, step)
        local st = replay(exercise.id, exercise.scene)
        assert.are.equal(exercise.scene.table.hero, POSITION_OF[st.to_act], exercise.id)
        assert(RULES[step.ask.key], exercise.id .. " has no check")(exercise.id, step, st)
    end,
    positions = function(exercise, step)
        local st = replay(exercise.id, exercise.scene)
        local solve = assert(POSITIONS[step.ask.key], exercise.id .. " has no check")
        assert.are.same({ solve(exercise.scene, st) }, step.accept, exercise.id)
    end,
}

describe("the academy data", function()
    it("matches what the generator writes, so nobody edits it by hand", function()
        for _, file in ipairs(require("academy/dataset").files()) do
            local handle = assert(io.open(DATA .. file.name .. ".lua"))
            assert.are.equal(file.content, handle:read("*a"), file.name)
            handle:close()
        end
    end)

    it("has the exercises the index promises, with unique ids", function()
        local ids = {}
        for _, family in ipairs(index.families) do
            for level, count in ipairs(family.levels) do
                local list = load_data(family.id .. "_" .. level)
                assert.are.equal(count, #list, family.id)
                for n, exercise in ipairs(list) do
                    assert.are.equal(string.format("%s.%d.%03d", family.id, level, n), exercise.id)
                    assert(not ids[exercise.id])
                    ids[exercise.id] = true
                end
            end
        end
    end)

    it("has lessons whose pages exist, fit the screen and show legal tables", function()
        local known, families = {}, {}
        for _, exercise in ipairs(all_exercises()) do known[exercise.id] = true end
        for _, family in ipairs(index.families) do families[family.id] = true end
        for _, module in ipairs(index.modules) do
            for _, id in ipairs(module.families) do assert(families[id], "module examines no family " .. id) end
            for n, entry in ipairs(module.lessons) do
                check_lesson(entry, string.format("lesson_%s_%02d", module.id, n), known)
            end
        end
    end)

    it("shows every card it talks about and deals none twice", function()
        for _, exercise in ipairs(all_exercises()) do check_cards(exercise.id, exercise) end
    end)

    it("never asks the same table question twice with other chip sizes", function()
        local seen = {}
        for _, exercise in ipairs(all_exercises()) do
            if ignores_chips(exercise) then
                local shape = table_shape(exercise)
                assert(not seen[shape], exercise.id .. " repeats " .. tostring(seen[shape]))
                seen[shape] = exercise.id
            end
        end
    end)

    it("cannot be solved in kickers by picking the biggest card on offer", function()
        local decided, biggest = 0, 0
        for _, exercise in ipairs(exercises_of("kickers")) do
            local step = exercise.steps[1]
            local answer = option_by_id(step, step.answer).label
            if answer.params then
                decided = decided + 1
                local top = -1
                for _, option in ipairs(step.options) do
                    if option.label.params then
                        top = math.max(top, cards.rank(parse(option.label.params.card.cards)[1]))
                    end
                end
                if cards.rank(parse(answer.params.card.cards)[1]) == top then biggest = biggest + 1 end
            end
        end
        assert.is_true(biggest * 2 < decided, biggest .. " of " .. decided)
    end)

    it("lays out within what the puzzle screen takes", function()
        for _, exercise in ipairs(all_exercises()) do check_layout(exercise) end
    end)

    it("has text in both languages that fits the screen", function()
        for _, exercise in ipairs(all_exercises()) do
            for _, step in ipairs(exercise.steps) do
                for _, entry in ipairs(messages_of(step)) do check_text(exercise.id, entry) end
            end
        end
    end)

    it("offers distinct options and tags every wrong one", function()
        for _, exercise in ipairs(all_exercises()) do
            for _, step in ipairs(exercise.steps) do
                if step.kind == "choice" then check_choice(exercise.id, step) end
            end
        end
    end)

    for family_id, check in pairs(ANSWERS) do
        it("marks the right answer in " .. family_id, function()
            local list = exercises_of(family_id)
            assert.is_true(#list > 0)
            for _, exercise in ipairs(list) do check(exercise, exercise.steps[1]) end
        end)
    end
end)
