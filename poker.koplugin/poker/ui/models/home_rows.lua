local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local kinds = require("poker/core/engine/kinds")
local ladder = require("poker/career/ladder")
local lines = require("poker/ui/models/lines")
local staking = require("poker/career/staking")

local rows = {}

local function detail_of(t, career, venue)
    if not kinds.is_tournament(venue) then
        return t("ui.home.row.cash", { stakes = common.stakes(venue), low = format.money(venue.buy_in.min) })
    end
    local days = calendar.days_until(venue, career.day)
    local amount = staking.covers(career, venue) and t("ui.venue.free_entry") or format.money(venue.buy_in.min)
    return t("ui.home.row.tournament", {
        weekday = format.capital(lines.weekday_of(t, career.day + days)), players = format.chips(venue.field),
        amount = amount,
    })
end

local function blocker_text(t, career, venue)
    local first = ladder.blockers(career, venue)[1]
    if not first or first.kind == "bankroll" then
        return t("ui.home.row.need_bankroll", { amount = format.money(first and first.need or venue.unlock_bankroll) })
    end
    if first.kind == "reputation" then
        return t("ui.home.row.need_reputation", { points = format.chips(first.need) })
    end
    return t("ui.home.row.need_invitation")
end

function rows.venue(t, career, venue)
    local row = {
        kind = "chevron_row", title = venue.name, go = common.go("venue", { venue_id = venue.id }),
        subtitle = detail_of(t, career, venue),
    }
    local status = ladder.status(career, venue)
    if status == ladder.LOCKED then
        row.dim, row.locked, row.subtitle = true, true, blocker_text(t, career, venue)
    elseif status == ladder.SHORT then
        row.dim = true
        row.subtitle = t("ui.home.short", { amount = format.money(venue.buy_in.min - career.bankroll) })
    elseif status == ladder.TODAY then
        row.badge = t("ui.home.row.today")
    end
    return row
end

return rows
