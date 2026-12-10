local scene = {}

-- Clockwise around the table, starting with the first to act before the flop.
scene.POSITIONS = { "utg", "mp", "co", "btn", "sb", "bb" }

-- "Ks 7d" as { "Ks", "7d" }.
function scene.codes(text)
    local out = {}
    for code in (text or ""):gmatch("%S+") do out[#out + 1] = code end
    return out
end

local function append(out, text)
    for _, code in ipairs(scene.codes(text)) do out[#out + 1] = code end
end

-- Every card a scene shows, in the order the screen draws them.
function scene.cards(shown)
    local out = {}
    append(out, shown.board)
    for _, hand in ipairs(shown.hands or {}) do append(out, hand.cards) end
    append(out, shown.hero)
    return out
end

local function blind_of(table_spec, position, preflop)
    if not preflop then return nil end
    if position == "sb" then return table_spec.blinds[1] end
    if position == "bb" then return table_spec.blinds[2] end
    return nil
end

local function last_action(actions, position)
    for index = #(actions or {}), 1, -1 do
        local action = actions[index]
        if action[1] == position then return action[2], action[3] end
    end
    return nil
end

-- The six seats of a scene with a table, as { position, hero, stack, blind, action, amount }. A blind is only
-- posted before the flop, which is a scene with no board.
function scene.seats(shown)
    local spec, out = shown.table, {}
    for index, position in ipairs(scene.POSITIONS) do
        local action, amount = last_action(spec.actions, position)
        out[index] = {
            position = position, hero = spec.hero == position,
            stack = spec.stacks and spec.stacks[position] or spec.stack,
            blind = blind_of(spec, position, shown.board == nil), action = action, amount = amount,
        }
    end
    return out
end

return scene
