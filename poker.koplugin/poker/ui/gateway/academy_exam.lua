local puzzles = require("poker/ui/gateway/academy_puzzles")
local util = require("poker/core/util")

-- A module exam is a fixed list of exercises of its families, answered once each.
local exam = {}

local SIZE = 10
local LEVELS = { 2, 3 }
local FALLBACK_LEVEL = 1

local function add_places(out, family, level)
    for index = 1, family.levels[level] or 0 do
        out[#out + 1] = { family = family.id, level = level, index = index }
    end
end

-- Every exercise of a family the exam may ask. It comes from the counts of the index, so no file is read.
local function pool(family)
    local out = {}
    for _, level in ipairs(LEVELS) do add_places(out, family, level) end
    if #out == 0 then add_places(out, family, FALLBACK_LEVEL) end
    return out
end

local function pools_of(deps, module_id)
    local module = deps.academy:module(module_id)
    local out = {}
    for _, id in ipairs(module and module.families or {}) do
        local family = deps.academy:family(id)
        if family then out[#out + 1] = pool(family) end
    end
    return out
end

-- How many questions the exam of a module has. Zero means the module has no exam.
function exam.size(deps, module_id)
    local total = 0
    for _, places in ipairs(pools_of(deps, module_id)) do total = total + #places end
    return math.min(total, SIZE)
end

local function draw(rng, list)
    local at = rng:next_int(#list)
    local item = list[at]
    list[at] = list[#list]
    list[#list] = nil
    return item
end

-- Takes the families in turn, in a random order, so the exam covers as many as it can.
local function pick(deps, module_id)
    local rng, unordered, pools = deps.new_rng(), pools_of(deps, module_id), {}
    while #unordered > 0 do pools[#pools + 1] = draw(rng, unordered) end
    local size, picks, turn = exam.size(deps, module_id), {}, 0
    while #picks < size do
        turn = turn % #pools + 1
        if #pools[turn] > 0 then picks[#picks + 1] = draw(rng, pools[turn]) end
    end
    return picks
end

function exam.start(deps, module_id)
    local picks = pick(deps, module_id)
    if #picks == 0 then return nil end
    return { to = "puzzle", args = { mode = "exam", module = module_id, picks = picks, at = 1, score = 0 } }
end

local function finish(args, score, nav)
    nav:pop()
    return { replace = "module", args = { module = args.module, score = score, total = #args.picks } }
end

local NEXT = {
    skill = function(_, args)
        return { replace = "puzzle", args = { mode = "skill", family = args.family } }
    end,
    review = function(deps)
        if not puzzles.next_review(deps) then return { back = true } end
        return { replace = "puzzle", args = { mode = "review" } }
    end,
    exam = function(_, args, outcome, nav)
        local score = args.score + (outcome.correct and 1 or 0)
        if args.at == #args.picks then return finish(args, score, nav) end
        return { replace = "puzzle", args = util.merge(args, { at = args.at + 1, score = score }) }
    end,
}

function exam.next(deps, outcome, nav)
    return NEXT[outcome.args.mode](deps, outcome.args, outcome, nav)
end

return exam
