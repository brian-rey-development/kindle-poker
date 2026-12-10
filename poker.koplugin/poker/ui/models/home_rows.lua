local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local kinds = require("poker/core/engine/kinds")
local lines = require("poker/ui/models/lines")

local rows = {}

local function detail_of(t, entry)
    local venue = entry.venue
    if not kinds.is_tournament(venue) then
        return t("ui.home.row.cash", { stakes = common.stakes(venue), low = format.money(venue.buy_in.min) })
    end
    local amount = entry.free_entry and t("ui.venue.free_entry") or format.money(venue.buy_in.min)
    return t("ui.home.row.tournament", {
        weekday = format.capital(lines.weekday(t, venue.weekday)), players = format.chips(venue.field),
        amount = amount,
    })
end

local function blocker_text(t, entry)
    if not entry.blocker then
        return t("ui.home.row.need_bankroll", { need = format.money(entry.venue.unlock_bankroll) })
    end
    return common.requirement(t, "ui.home.row.need_", entry.blocker)
end

function rows.venue(t, entry)
    local venue = entry.venue
    local row = {
        kind = "chevron_row", title = venue.name, go = common.go("venue", { venue_id = venue.id }),
        subtitle = detail_of(t, entry),
    }
    if entry.locked then
        row.dim, row.locked, row.subtitle = true, true, blocker_text(t, entry)
    elseif entry.short_by then
        row.dim = true
        row.subtitle = t("ui.home.short", { amount = format.money(entry.short_by) })
    elseif entry.today then
        row.badge = t("ui.home.row.today")
    end
    return row
end

return rows
