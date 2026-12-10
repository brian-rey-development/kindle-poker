local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local kinds = require("poker/core/engine/kinds")
local staking = require("poker/career/staking")
local state = require("poker/career/state")

local ladder = {}

local LOCKED, SHORT, TODAY, WAITING, OPEN = "locked", "short", "today", "waiting", "open"
local OPEN_RANK, WAITING_RANK, LOCKED_RANK = 1, 2, 3
local RANK_OF = { [OPEN] = OPEN_RANK, [TODAY] = OPEN_RANK, [WAITING] = WAITING_RANK, [SHORT] = WAITING_RANK,
    [LOCKED] = LOCKED_RANK }

ladder.LOCKED, ladder.SHORT, ladder.TODAY = LOCKED, SHORT, TODAY

function ladder.is_tournament(venue)
    return venue.kind == kinds.TOURNAMENT
end

function ladder.is_unlocked(career, venue)
    return career.unlocked_venues[venue.id] == true or staking.covers(career, venue)
end

function ladder.blockers(career, venue)
    return access.blockers(career, venue, state.worth(career))
end

local function affordable(career, venue)
    return staking.covers(career, venue) or career.bankroll >= venue.buy_in.min
end

-- Where the player stands at a venue today: locked, short of money, a tournament today, a tournament on
-- another day, or a cash table that can be played now.
function ladder.status(career, venue)
    if not ladder.is_unlocked(career, venue) then return LOCKED end
    if not affordable(career, venue) then return SHORT end
    if not ladder.is_tournament(venue) then return OPEN end
    return calendar.is_open(venue, career.day) and TODAY or WAITING
end

-- Venues the player can play now come first, then the ones that wait, then the locked ones. Open and waiting
-- venues go from the highest unlock bankroll down, locked ones from the lowest up.
function ladder.order(career)
    return function(a, b)
        local a_rank, b_rank = RANK_OF[ladder.status(career, a)], RANK_OF[ladder.status(career, b)]
        if a_rank ~= b_rank then return a_rank < b_rank end
        if a_rank == LOCKED_RANK then return a.unlock_bankroll < b.unlock_bankroll end
        return a.unlock_bankroll > b.unlock_bankroll
    end
end

return ladder
