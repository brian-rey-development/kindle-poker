local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local pots = {}

local function is_contender(player)
    return player.status ~= statuses.FOLDED and player.status ~= statuses.OUT
end

local function contender_levels(players)
    local seen, levels = {}, {}
    for _, p in ipairs(players) do
        local total = p.total_committed
        if is_contender(p) and total > 0 and not seen[total] then
            seen[total] = true
            levels[#levels + 1] = total
        end
    end
    table.sort(levels)
    return levels
end

local function layer(players, low, high, cap)
    local amount, eligible = 0, {}
    for _, p in ipairs(players) do
        amount = amount + math.max(0, math.min(p.total_committed, cap) - low)
        if is_contender(p) and p.total_committed >= high then
            eligible[#eligible + 1] = p.seat
        end
    end
    return { amount = amount, eligible = eligible }
end

-- The top layer is uncapped so chips from folded players never fall out of every pot.
function pots.build(players)
    local levels, built, low = contender_levels(players), {}, 0
    for i, level in ipairs(levels) do
        local cap = i == #levels and math.huge or level
        built[i] = layer(players, low, level, cap)
        low = level
    end
    return built
end

local function total_of(pot_list)
    local sum = 0
    for _, pot in ipairs(pot_list) do
        sum = sum + pot.amount
    end
    return sum
end

function pots.take_rake(pot_list, rake)
    local owed = math.min(rake.cap, math.floor(total_of(pot_list) * rake.percent / util.PER_HUNDRED))
    local remaining, net = owed, {}
    for i, pot in ipairs(pot_list) do
        local cut = math.min(pot.amount, remaining)
        remaining = remaining - cut
        net[i] = { amount = pot.amount - cut, eligible = pot.eligible }
    end
    return net, owed
end

local function best_seats(pot, values, seat_order)
    local eligible = {}
    for _, seat in ipairs(pot.eligible) do
        eligible[seat] = true
    end
    local best, winners = nil, {}
    for _, seat in ipairs(seat_order) do
        local value = eligible[seat] and values[seat]
        if value and (best == nil or value > best) then
            best, winners = value, { seat }
        elseif value and value == best then
            winners[#winners + 1] = seat
        end
    end
    return winners
end

local function split(amount, count)
    local base, extra = math.floor(amount / count), amount % count
    local shares = {}
    for i = 1, count do
        shares[i] = base + (i <= extra and 1 or 0)
    end
    return shares
end

-- seat_order starts left of the button, so odd chips go to the earliest winner in that order.
function pots.award(pot_list, values, seat_order)
    local awards = {}
    for index, pot in ipairs(pot_list) do
        if pot.amount > 0 then
            local winners = best_seats(pot, values, seat_order)
            awards[#awards + 1] = {
                pot_index = index,
                amount = pot.amount,
                winners = winners,
                shares = split(pot.amount, #winners),
            }
        end
    end
    return awards
end

return pots
