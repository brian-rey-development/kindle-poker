local common = require("poker/ui/models/common")

local home = {}

local MENU = {
    { key = "library", to = "library" },
    { key = "training", to = "training" },
    { key = "stats", to = "stats" },
    { key = "history", to = "history" },
    { key = "hall", to = "hall" },
    { key = "settings", to = "settings" },
}

local DOCK_WEIGHTS = { 1, 1.3, 1 }
local FIRST_ROW_GAP = 8

local function is_unlocked(career, venue)
    return career.unlocked_venues[venue.id] == true or venue.unlock_bankroll <= 0
end

local function ladder_order(career)
    return function(a, b)
        local a_open, b_open = is_unlocked(career, a), is_unlocked(career, b)
        if a_open ~= b_open then return a_open end
        return a.unlock_bankroll < b.unlock_bankroll
    end
end

local function stats_line(t, career, days)
    local params = {
        hands = common.count(t, "ui.count.hands", career.hands), peak = common.money(career.peak_bankroll),
    }
    if days == nil then return t("ui.home.stats_short", params) end
    params.days = common.count(t, "ui.count.days", days)
    return t("ui.home.stats", params)
end

local function playable_detail(t, venue, bankroll)
    local low = venue.buy_in.min
    if bankroll < low then
        return t("ui.home.short", { amount = common.money(low - bankroll) })
    end
    if common.is_tournament(venue) then
        return t("ui.home.tournament_entry", { amount = common.money(low) })
    end
    return t("ui.home.buy_in", { low = common.money(low), high = common.money(venue.buy_in.max) })
end

local function venue_row(t, career, venue)
    if not is_unlocked(career, venue) then
        return { kind = "row", title = venue.name, locked = true, dim = true, compact = true,
            trail = common.money(venue.unlock_bankroll) }
    end
    return {
        kind = "row", title = venue.name, trail = common.stakes(venue),
        detail = playable_detail(t, venue, career.bankroll),
        go = common.go("venue", { venue_id = venue.id }),
    }
end

local function resume_button(t, resume)
    return {
        kind = "button", style = "filled", label = t("ui.home.resume", { venue = resume.venue_name }),
        detail = t("ui.home.resume_detail", { hand = resume.hand_number, chips = common.money(resume.chips) }),
        go = { effect = "resume" },
    }
end

local function dock_items(t)
    local items = {}
    for index, entry in ipairs(MENU) do
        items[index] = { label = t("ui.home.menu." .. entry.key), go = common.go(entry.to) }
    end
    return items
end

function home.initial()
    return {}
end

function home.page(_, data, t)
    local career = data.career
    local blocks = {
        { kind = "hero", label = t("ui.home.bankroll"), value = common.money(career.bankroll),
            sub = stats_line(t, career, data.days) },
    }
    if data.resume then blocks[#blocks + 1] = resume_button(t, data.resume) end
    for index, venue in ipairs(common.sorted_copy(data.venues, ladder_order(career))) do
        local row = venue_row(t, career, venue)
        row.before = index == 1 and FIRST_ROW_GAP or nil
        blocks[#blocks + 1] = row
    end
    return { id = "home", blocks = blocks, dock = { kind = "dock", items = dock_items(t), weights = DOCK_WEIGHTS } }
end

return home
