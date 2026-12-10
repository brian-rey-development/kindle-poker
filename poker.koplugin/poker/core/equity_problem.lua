local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local util = require("poker/core/util")

local equity_problem = {}

local DECK_SIZE = cards.DECK_SIZE
local BOARD_SIZE, HAND_SIZE = cards.BOARD_SIZE, cards.HAND_SIZE
local CALLER_LEVEL = 3
local VALID_BOARD_SIZES = { [0] = true, [3] = true, [4] = true, [5] = true }

local function mark_known(known, list)
    for _, card in ipairs(list) do
        if known[card] then
            error("equity: repeated card " .. cards.format(card), CALLER_LEVEL)
        end
        known[card] = true
    end
end

local function live_cards(known)
    local live = {}
    for card = 0, DECK_SIZE - 1 do
        if not known[card] then
            live[#live + 1] = card
        end
    end
    return live
end

local function range_source(range, known)
    local source = { c1 = {}, c2 = {}, w = {}, cum = {}, n = 0, total = 0 }
    for index = 1, combos.COUNT do
        local weight = range[index]
        local c1, c2 = combos.cards(index)
        if weight and weight > 0 and not known[c1] and not known[c2] then
            source.n = source.n + 1
            source.total = source.total + weight
            source.c1[source.n], source.c2[source.n] = c1, c2
            source.w[source.n], source.cum[source.n] = weight, source.total
        end
    end
    return source
end

local function build_sources(opponents, known)
    local sources = {}
    for i, opponent in ipairs(opponents) do
        if opponent == "random" then
            sources[i] = { random = true }
        else
            sources[i] = range_source(opponent, known)
            if sources[i].n == 0 then
                return util.fail("empty_range", i)
            end
        end
    end
    return sources
end

local function index_sources(p)
    p.ranged, p.randoms = {}, {}
    for i, source in ipairs(p.sources) do
        local list = source.random and p.randoms or p.ranged
        list[#list + 1] = i
    end
end

local function check_input(opts)
    if #opts.hero ~= HAND_SIZE then
        error("equity: hero needs exactly two cards", CALLER_LEVEL)
    end
    if not VALID_BOARD_SIZES[#opts.board] then
        error("equity: board must have 0, 3, 4 or 5 cards", CALLER_LEVEL)
    end
    if #opts.opponents < 1 then
        error("equity: at least one opponent is required", CALLER_LEVEL)
    end
end

local function new_problem(opts, sources, live)
    local p = { hero1 = opts.hero[1], hero2 = opts.hero[2], live = live, live_size = #live,
        sources = sources, count = #sources, board_fixed = #opts.board, board = {},
        opp1 = {}, opp2 = {}, stamps = {}, stamp = 0 }
    for card = 0, DECK_SIZE - 1 do
        p.stamps[card] = 0
    end
    for i, card in ipairs(opts.board) do
        p.board[i] = card
    end
    index_sources(p)
    return p
end

function equity_problem.build(opts)
    check_input(opts)
    local known = {}
    mark_known(known, opts.hero)
    mark_known(known, opts.board)
    mark_known(known, opts.dead or {})
    local sources, err = build_sources(opts.opponents, known)
    if not sources then
        return nil, err
    end
    local live = live_cards(known)
    if #live < HAND_SIZE * #sources + BOARD_SIZE - #opts.board then
        error("equity: not enough cards left in the deck", CALLER_LEVEL)
    end
    return new_problem(opts, sources, live)
end

return equity_problem
