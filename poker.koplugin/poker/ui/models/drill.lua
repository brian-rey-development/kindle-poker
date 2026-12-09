local common = require("poker/ui/models/common")

local drill_model = {}

local BOARD_SLOTS = 5
local MAX_FULL_STRIPS = 2
local PROMPT_LINES = 4
local EXPLAIN_LINES = 7
local OPTION_PREFIX = "opt:"

function drill_model.initial(args)
    return { phase = "question", done = args.done or 0, correct = args.correct or 0 }
end

function drill_model.press(state, data, id)
    if id == "next" then
        return state, { effect = "next_drill", kind = data.drill.kind, done = state.done, correct = state.correct }
    end
    local option_id = id and id:match("^" .. OPTION_PREFIX .. "(.+)$")
    if not option_id or state.phase ~= "question" then return state end
    local result = data.check(option_id)
    return {
        phase = "feedback", picked = option_id, result = result, done = state.done + 1,
        correct = state.correct + (result.correct and 1 or 0),
    }
end

local function option_label(t, option)
    return option.label or t(option.label_key, option.params)
end

local function sentence_case(label)
    if label:match("^%u%l") then return label:sub(1, 1):lower() .. label:sub(2) end
    return label
end

local function find_option(drill, id)
    for _, option in ipairs(drill.options) do
        if option.id == id then return option end
    end
    return nil
end

local function strips_of(spot)
    local out = {}
    for _, hand in ipairs(spot.hands or {}) do out[#out + 1] = { cards = hand } end
    if spot.hole then out[#out + 1] = { cards = spot.hole } end
    if spot.board and #spot.board > 0 then out[#out + 1] = { cards = spot.board, slots = BOARD_SLOTS } end
    return out
end

local function card_blocks(spot)
    local strips = strips_of(spot)
    local size = #strips > MAX_FULL_STRIPS and "mini" or "board"
    local blocks = {}
    for index, strip in ipairs(strips) do
        blocks[index] = { kind = "cards", cards = strip.cards, slots = strip.slots, size = size, align = "left",
            before = index == 1 and 8 or 0 }
    end
    return blocks
end

local function spot_line(t, spot)
    local parts = {}
    if spot.pot then parts[#parts + 1] = t("ui.drill.pot", { amount = common.money(spot.pot) }) end
    if spot.bet then parts[#parts + 1] = t("ui.drill.bet", { amount = common.money(spot.bet) }) end
    if spot.position then parts[#parts + 1] = t("ui.drill.position", { name = spot.position:upper() }) end
    if #parts == 0 then return nil end
    return { kind = "text", size = "s", ink = "dark", text = table.concat(parts, " · "), before = 6 }
end

local function lead_blocks(t, state, data)
    local drill = data.drill
    local blocks = {
        { kind = "text", size = "s", ink = "dark", text = t("ui.drill.counter", {
            kind = t("ui.train.kind." .. drill.kind), n = state.done + (state.phase == "question" and 1 or 0) }) },
    }
    if state.phase == "question" then
        blocks[#blocks + 1] = { kind = "text", bold = true, max_lines = PROMPT_LINES, before = 6,
            text = t(drill.prompt.key, drill.prompt.params) }
    end
    for _, block in ipairs(card_blocks(drill.spot)) do blocks[#blocks + 1] = block end
    blocks[#blocks + 1] = spot_line(t, drill.spot)
    return blocks
end

local function option_blocks(t, drill)
    local out = {}
    for index, option in ipairs(drill.options) do
        out[index] = { kind = "button", label = option_label(t, option), size = "l", id = OPTION_PREFIX .. option.id,
            bottom = true, before = index == 1 and 14 or 10 }
    end
    return out
end

local function feedback_blocks(t, state, data)
    local drill, result = data.drill, state.result
    local right = find_option(drill, drill.answer)
    return {
        { kind = "text", size = "l", bold = true, before = 14, text = t(result.correct and "ui.drill.correct"
            or "ui.drill.wrong") },
        { kind = "text", bold = true, before = 6,
            text = t("ui.drill.answer_was", { answer = sentence_case(option_label(t, right)) }) },
        { kind = "text", ink = "dark", max_lines = EXPLAIN_LINES, before = 8,
            text = t(result.explain.key, result.explain.params) },
    }
end

local function footer_of(t)
    return {
        { label = t("ui.drill.leave"), style = "outline", weight = 1, go = { back = true } },
        { label = t("ui.drill.next"), style = "filled", weight = 1.4, id = "next" },
    }
end

function drill_model.page(state, data, t)
    local blocks = lead_blocks(t, state, data)
    if state.phase == "question" then
        for _, block in ipairs(option_blocks(t, data.drill)) do blocks[#blocks + 1] = block end
        return { id = "drill", back = true, blocks = blocks }
    end
    for _, block in ipairs(feedback_blocks(t, state, data)) do blocks[#blocks + 1] = block end
    return { id = "drill", back = true, blocks = blocks, footer = footer_of(t) }
end

return drill_model
