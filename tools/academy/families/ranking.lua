-- Which kind of hand beats which, asked by name with no cards on screen.
local kit = require("academy/kit")

local family = { id = "ranking", counts = { 10, 10, 10, 10, 8 } }

local COUNT = #kit.CATEGORIES
local FAR = 3
local CHOICES = 4

local function label(category)
    return kit.text("ex.category." .. category)
end

local function built(rng, ask, right, others)
    local wrongs = {}
    for _, other in ipairs(others) do wrongs[#wrongs + 1] = { label = label(other), mistake = "concept" } end
    local options, answer = kit.options(rng, { label = label(right) }, wrongs)
    local step = kit.choice(kit.text(ask), options, answer, kit.text("ex.ranking.explain." .. right))
    return { scene = {}, steps = { step } }
end

local function duel(near)
    return function(rng)
        local first, second = rng:next_int(COUNT), rng:next_int(COUNT)
        local gap = math.abs(first - second)
        if gap == 0 or (gap < FAR) ~= near then return nil end
        local high, low = math.max(first, second), math.min(first, second)
        return built(rng, "ex.ranking.which.ask", kit.CATEGORIES[high], { kit.CATEGORIES[low] })
    end
end

local function pick_several(rng)
    local order = {}
    for i = 1, COUNT do order[i] = i end
    for i = 1, CHOICES do
        local other = i - 1 + rng:next_int(COUNT - i + 1)
        order[i], order[other] = order[other], order[i]
    end
    local chosen = { unpack(order, 1, CHOICES) }
    table.sort(chosen)
    return chosen
end

local function names(indices)
    local out = {}
    for i, index in ipairs(indices) do out[i] = kit.CATEGORIES[index] end
    return out
end

local function strongest(rng)
    local chosen = names(pick_several(rng))
    local right = table.remove(chosen)
    return built(rng, "ex.ranking.best.ask", right, chosen)
end

local function weakest(rng)
    local chosen = names(pick_several(rng))
    local right = table.remove(chosen, 1)
    return built(rng, "ex.ranking.worst.ask", right, chosen)
end

-- The n-th question asks for the hand right above the n-th one.
local function next_one_up(rng, n)
    local below, right = kit.CATEGORIES[n], kit.CATEGORIES[n + 1]
    local others = {}
    for _, index in ipairs(pick_several(rng)) do
        local name = kit.CATEGORIES[index]
        if name ~= below and name ~= right and #others < CHOICES - 1 then others[#others + 1] = name end
    end
    if #others < CHOICES - 2 then return nil end
    return built(rng, "ex.ranking.next." .. below, right, others)
end

local LEVELS = { duel(false), duel(true), strongest, weakest, next_one_up }

-- With no cards, a question is the same when it offers the same hands.
function family.signature(exercise)
    local keys = {}
    for i, option in ipairs(exercise.steps[1].options) do keys[i] = option.label.key end
    table.sort(keys)
    return exercise.steps[1].ask.key .. table.concat(keys, " ")
end

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
