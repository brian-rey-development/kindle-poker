local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local lines = require("poker/ui/models/lines")
local opportunity = require("poker/ui/models/home_opportunity")
local staking = require("poker/career/staking")
local state = require("poker/career/state")

local rows = {}

local OPEN_RANK, WAITING_RANK, LOCKED_RANK = 1, 2, 3

local function capital(text)
    return (text:gsub("^%l", string.upper))
end

local function detail_of(t, career, venue)
    if not common.is_tournament(venue) then
        return t("ui.home.row.cash", { stakes = common.stakes(venue), low = common.money(venue.buy_in.min) })
    end
    local days = calendar.days_until(venue, career.day)
    local amount = staking.covers(career, venue) and t("ui.venue.free_entry") or common.money(venue.buy_in.min)
    return t("ui.home.row.tournament", {
        weekday = capital(lines.weekday_of(t, career.day + days)), players = common.players(venue.field),
        amount = amount,
    })
end

local function blocker_text(t, career, venue)
    local first = access.blockers(career, venue, state.worth(career))[1]
    if not first or first.kind == "bankroll" then
        return t("ui.home.row.need_bankroll", { amount = common.money(first and first.need or venue.unlock_bankroll) })
    end
    if first.kind == "reputation" then return t("ui.home.row.need_reputation", { points = first.need }) end
    return t("ui.home.row.need_invitation")
end

function rows.venue(t, career, venue)
    local row = {
        kind = "chevron_row", title = venue.name, go = common.go("venue", { venue_id = venue.id }),
        subtitle = detail_of(t, career, venue),
    }
    if not opportunity.is_unlocked(career, venue) then
        row.dim, row.locked, row.subtitle = true, true, blocker_text(t, career, venue)
    elseif career.bankroll < venue.buy_in.min and not staking.covers(career, venue) then
        row.dim = true
        row.subtitle = t("ui.home.short", { amount = common.money(venue.buy_in.min - career.bankroll) })
    elseif common.is_tournament(venue) and calendar.is_open(venue, career.day) then
        row.badge = t("ui.home.row.today")
    end
    return row
end

local function open_now(career, venue)
    if not common.is_tournament(venue) then return career.bankroll >= venue.buy_in.min end
    local affordable = staking.covers(career, venue) or career.bankroll >= venue.buy_in.min
    return calendar.is_open(venue, career.day) and affordable
end

local function standing(career, venue)
    if not opportunity.is_unlocked(career, venue) then return LOCKED_RANK end
    return open_now(career, venue) and OPEN_RANK or WAITING_RANK
end

function rows.ladder_order(career)
    return function(a, b)
        local a_rank, b_rank = standing(career, a), standing(career, b)
        if a_rank ~= b_rank then return a_rank < b_rank end
        if a_rank == LOCKED_RANK then return a.unlock_bankroll < b.unlock_bankroll end
        return a.unlock_bankroll > b.unlock_bankroll
    end
end

return rows
