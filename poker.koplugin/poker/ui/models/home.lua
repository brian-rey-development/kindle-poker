local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local lines = require("poker/ui/models/lines")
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
local EVENT_GAP = 6
local SECTION_GAP = 18
local ACTION_GAP = 10
local LOCKED_CASH_SHOWN = 1
local LOCKED_TOURNAMENTS_SHOWN = 1

local function is_unlocked(career, venue)
    return career.unlocked_venues[venue.id] == true or staking.covers(career, venue)
end

local function ladder_order(career)
    return function(a, b)
        local a_open, b_open = is_unlocked(career, a), is_unlocked(career, b)
        if a_open ~= b_open then return a_open end
        return a.unlock_bankroll < b.unlock_bankroll
    end
end

local function capital(text)
    return (text:gsub("^%l", string.upper))
end

local function today_line(t, data)
    local career = data.career
    return t("ui.home.today", {
        weekday = capital(lines.weekday_of(t, career.day)), day = career.day,
        hands = common.count(t, "ui.count.hands", career.hands), peak = common.money(career.peak_bankroll),
    })
end

local function entry_detail(t, venue, career)
    if staking.covers(career, venue) then
        local free = t("ui.venue.free_entry")
        return t("ui.home.tournament_field", { amount = free, players = common.players(venue.field) })
    end
    local amount = common.money(venue.buy_in.min)
    if not calendar.is_open(venue, career.day) then
        local days = calendar.days_until(venue, career.day)
        return t("ui.home.tournament_next", { amount = amount, weekday = lines.weekday_of(t, career.day + days) })
    end
    return t("ui.home.tournament_field", { amount = amount, players = common.players(venue.field) })
end

local function playable_detail(t, venue, career)
    local low = venue.buy_in.min
    if common.is_tournament(venue) and (staking.covers(career, venue) or career.bankroll >= low) then
        return entry_detail(t, venue, career)
    end
    if career.bankroll < low then
        return t("ui.home.short", { amount = common.money(low - career.bankroll) })
    end
    return t("ui.home.buy_in", { low = common.money(low), high = common.money(venue.buy_in.max) })
end

local function locked_row(t, career, venue, go)
    local blockers = access.blockers(career, venue, state.worth(career))
    local first = blockers[1] or { kind = "bankroll", need = venue.unlock_bankroll }
    local row = { kind = "row", title = venue.name, locked = true, dim = true, compact = true, go = go }
    if first.kind == "bankroll" then
        row.trail = common.money(first.need)
    elseif first.kind == "reputation" then
        row.detail = t("ui.home.locked_reputation", { points = first.need })
    else
        row.detail = t("ui.home.locked_invitation")
    end
    return row
end

local function venue_row(t, career, venue)
    local go = common.go("venue", { venue_id = venue.id })
    if not is_unlocked(career, venue) then return locked_row(t, career, venue, go) end
    return {
        kind = "row", title = venue.name, trail = common.stakes(venue), detail = playable_detail(t, venue, career),
        go = go,
    }
end

local function resume_button(t, resume)
    return {
        kind = "button", style = "filled", label = t("ui.home.resume", { venue = resume.venue_name }),
        detail = t("ui.home.resume_detail", { hand = resume.hand_number, chips = common.money(resume.chips) }),
        go = { effect = "resume" },
    }
end

local function stake_button(t)
    return {
        kind = "button", style = "filled", label = t("ui.home.stake_offer"), detail = t("ui.home.stake_offer_detail"),
        go = common.go("stake"),
    }
end

local function rest_button(t, career, style)
    return {
        kind = "button", style = style, label = t("ui.home.rest"),
        detail = t("ui.home.rest_detail", { weekday = lines.weekday_of(t, career.day + 1) }),
        go = { effect = "rest" }, before = INFO_GAP,
    }
end

local function sit_button(t, venue)
    return {
        kind = "button", style = "filled", label = t("ui.home.sit", { venue = venue.name }),
        detail = t("ui.home.sit_detail", {
            stakes = common.stakes(venue), low = common.money(venue.buy_in.min), high = common.money(venue.buy_in.max),
        }),
        go = common.go("venue", { venue_id = venue.id }),
    }
end

local function cheapest_open_table(career, venues)
    local best
    for _, venue in ipairs(venues) do
        local affordable = career.bankroll >= venue.buy_in.min
        if not common.is_tournament(venue) and is_unlocked(career, venue) and affordable
            and (not best or venue.buy_in.min < best.buy_in.min) then
            best = venue
        end
    end
    return best
end

local function dock_items(t)
    local items = {}
    for index, entry in ipairs(MENU) do
        items[index] = { label = t("ui.home.menu." .. entry.key), go = common.go(entry.to) }
    end
    return items
end

local function text_line(text, extra)
    local block = { kind = "text", size = "s", ink = "dark", text = text }
    for key, value in pairs(extra or {}) do block[key] = value end
    return block
end

local function section(t, key)
    return text_line(t("ui.home.section." .. key), { bold = true, before = SECTION_GAP, keep_next = true })
end

local function info_blocks(t, data)
    local out = { text_line(lines.next_stage(t, data.career), { align = "center" }) }
    for _, text in ipairs(lines.events(t, data)) do
        out[#out + 1] = text_line(text, { ink = "black", bold = true, max_lines = 2, before = EVENT_GAP })
    end
    local staked = lines.stake(t, data)
    if staked then out[#out + 1] = text_line(staked, { ink = "black", max_lines = 2, before = EVENT_GAP }) end
    return out
end

local function primary_blocks(t, data)
    local offered = staking.is_offered(data.career)
    local out = {}
    if offered then out[#out + 1] = stake_button(t) end
    if data.resume then
        out[#out + 1] = resume_button(t, data.resume)
    elseif not offered then
        local venue = cheapest_open_table(data.career, data.venues)
        if venue then out[#out + 1] = sit_button(t, venue) end
    end
    if out[1] then out[1].before = ACTION_GAP end
    return out
end

local function career_blocks(t, data)
    local out = { section(t, "career") }
    out[#out + 1] = text_line(today_line(t, data), { before = INFO_GAP })
    if staking.is_offered(data.career) then return out end
    local only_move = #primary_blocks(t, data) == 0
    out[#out + 1] = rest_button(t, data.career, only_move and "filled" or "outline")
    return out
end

function home.initial()
    return {}
end

local function append_all(blocks, extra)
    for _, block in ipairs(extra) do blocks[#blocks + 1] = block end
end

local function visible_venues(career, venues, is_wanted, locked_limit)
    local out, locked = {}, 0
    for _, venue in ipairs(common.sorted_copy(venues, ladder_order(career))) do
        if is_wanted(venue) and is_unlocked(career, venue) then
            out[#out + 1] = venue
        elseif is_wanted(venue) and locked < locked_limit then
            locked = locked + 1
            out[#out + 1] = venue
        end
    end
    return out
end

local function is_cash(venue)
    return not common.is_tournament(venue)
end

local function venue_blocks(t, data, key, is_wanted, locked_limit)
    local shown = visible_venues(data.career, data.venues, is_wanted, locked_limit)
    if #shown == 0 then return {} end
    local out = { section(t, key) }
    for _, venue in ipairs(shown) do out[#out + 1] = venue_row(t, data.career, venue) end
    return out
end

local function hidden_note(t, data, shown)
    if shown >= #data.venues then return nil end
    return text_line(t("ui.home.more_locked", { n = #data.venues - shown }), { before = EVENT_GAP, ink = "mid" })
end

local function count_rows(blocks)
    local n = 0
    for _, block in ipairs(blocks) do
        if block.kind == "row" then n = n + 1 end
    end
    return n
end

function home.page(_, data, t)
    local career = data.career
    local blocks = { { kind = "hero", label = t("ui.home.bankroll"), value = common.money(career.bankroll),
        sub = lines.stage(t, career) } }
    append_all(blocks, info_blocks(t, data))
    append_all(blocks, primary_blocks(t, data))
    append_all(blocks, venue_blocks(t, data, "tables", is_cash, LOCKED_CASH_SHOWN))
    append_all(blocks, venue_blocks(t, data, "tournaments", common.is_tournament, LOCKED_TOURNAMENTS_SHOWN))
    blocks[#blocks + 1] = hidden_note(t, data, count_rows(blocks))
    append_all(blocks, career_blocks(t, data))
    local dock = { kind = "dock", items = dock_items(t), weights = DOCK_WEIGHTS }
    return { id = "home", back = t("ui.home.exit"), blocks = blocks, dock = dock }
end

return home
