local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local lines = require("poker/ui/models/lines")
local opportunity = require("poker/ui/models/home_opportunity")
local stages = require("poker/career/stages")
local staking = require("poker/career/staking")
local state = require("poker/career/state")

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
local INFO_GAP = 6
local SECTION_GAP = 8
local ACTION_GAP = 4
local OPEN_RANK, WAITING_RANK, LOCKED_RANK = 1, 2, 3
local LOCKED_CASH_SHOWN = 1
local LOCKED_TOURNAMENTS_SHOWN = 1

local function capital(text)
    return (text:gsub("^%l", string.upper))
end

local function status_blocks(t, data)
    local career = data.career
    local note = t("ui.home.status_note", {
        day = career.day, weekday = capital(lines.weekday_of(t, career.day)),
        stage = t("ui.stage." .. stages.of(career.peak_bankroll)), points = career.reputation,
    })
    return { kind = "stat", label = t("ui.home.bankroll"), value = common.money(career.bankroll), note = note }
end

local function stage_bar(t, career)
    local following = stages.next(career.peak_bankroll)
    if not following then
        return { kind = "bar", label = t("ui.home.top_stage"), value_text = common.percent(1), ratio = 1 }
    end
    local ratio = math.min(career.peak_bankroll / following.floor, 1)
    return {
        kind = "bar", label = t("ui.home.next_stage_label", { stage = t("ui.stage." .. following.id) }),
        value_text = common.percent(ratio), ratio = ratio,
        note = t("ui.home.stage_missing", { amount = common.money(following.floor - career.peak_bankroll) }),
    }
end

local function row_detail(t, career, venue)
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

local function venue_row(t, career, venue)
    local row = {
        kind = "chevron_row", title = venue.name, go = common.go("venue", { venue_id = venue.id }),
        subtitle = row_detail(t, career, venue),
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
    if common.is_tournament(venue) then
        local affordable = staking.covers(career, venue) or career.bankroll >= venue.buy_in.min
        return calendar.is_open(venue, career.day) and affordable
    end
    return career.bankroll >= venue.buy_in.min
end

local function standing(career, venue)
    if not opportunity.is_unlocked(career, venue) then return LOCKED_RANK end
    return open_now(career, venue) and OPEN_RANK or WAITING_RANK
end

local function ladder_order(career)
    return function(a, b)
        local a_rank, b_rank = standing(career, a), standing(career, b)
        if a_rank ~= b_rank then return a_rank < b_rank end
        if a_rank == LOCKED_RANK then return a.unlock_bankroll < b.unlock_bankroll end
        return a.unlock_bankroll > b.unlock_bankroll
    end
end

local function shown_venues(data)
    local out, locked = {}, { cash = 0, tournament = 0 }
    local limit = { cash = LOCKED_CASH_SHOWN, tournament = LOCKED_TOURNAMENTS_SHOWN }
    for _, venue in ipairs(common.sorted_copy(data.venues, ladder_order(data.career))) do
        local kind = common.is_tournament(venue) and "tournament" or "cash"
        if opportunity.is_unlocked(data.career, venue) then
            out[#out + 1] = venue
        elseif locked[kind] < limit[kind] then
            locked[kind] = locked[kind] + 1
            out[#out + 1] = venue
        end
    end
    return out
end

local function text_line(text, extra)
    local block = { kind = "text", size = "s", ink = "dark", text = text }
    for key, value in pairs(extra or {}) do block[key] = value end
    return block
end

local function section(t, key)
    return text_line(t("ui.home.section." .. key), { bold = true, before = SECTION_GAP, keep_next = true })
end

local function rest_block(t, career, only_move)
    local detail = t("ui.home.rest_detail", { weekday = lines.weekday_of(t, career.day + 1) })
    if only_move then
        return { kind = "button", style = "filled", label = t("ui.home.rest"), detail = detail,
            go = { effect = "rest" }, before = ACTION_GAP }
    end
    return { kind = "chevron_row", title = t("ui.home.rest"), value = detail, go = { effect = "rest" } }
end

local function stake_row(t)
    return { kind = "chevron_row", title = t("ui.home.stake_offer"), subtitle = t("ui.home.stake_offer_detail"),
        go = common.go("stake") }
end

local function next_blocks(t, data)
    local out = { section(t, "next") }
    local card, kind = opportunity.pick(t, data)
    if card then card.before = ACTION_GAP end
    out[#out + 1] = card
    if not staking.is_offered(data.career) then
        out[#out + 1] = rest_block(t, data.career, card == nil)
    elseif kind ~= "stake" then
        out[#out + 1] = stake_row(t)
    end
    return out
end

local function append_all(blocks, extra)
    for _, block in ipairs(extra) do blocks[#blocks + 1] = block end
end

local function table_blocks(t, data)
    local shown = shown_venues(data)
    local out = { section(t, "tables") }
    for _, venue in ipairs(shown) do out[#out + 1] = venue_row(t, data.career, venue) end
    if #shown < #data.venues then
        out[#out + 1] = text_line(t("ui.home.more_locked", { n = #data.venues - #shown }),
            { before = INFO_GAP, ink = "mid" })
    end
    return out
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
    local blocks = { status_blocks(t, data), stage_bar(t, data.career) }
    local staked = lines.stake(t, data)
    append_all(blocks, next_blocks(t, data))
    if staked then blocks[#blocks + 1] = text_line(staked, { max_lines = 2, before = INFO_GAP }) end
    append_all(blocks, table_blocks(t, data))
    local dock = { kind = "dock", items = dock_items(t), weights = DOCK_WEIGHTS }
    return { id = "home", back = t("ui.home.exit"), blocks = blocks, dock = dock }
end

return home
