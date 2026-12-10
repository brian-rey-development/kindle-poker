local access = require("poker/career/access")
local common = require("poker/ui/models/common")
local home_rows = require("poker/ui/models/home_rows")
local home_venues = require("poker/ui/models/home_venues")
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
local ACTION_GAP = 4
local ALL_VIEW = "venues"

local function text_line(text, extra)
    local block = { kind = "text", size = "s", ink = "dark", text = text }
    for key, value in pairs(extra or {}) do block[key] = value end
    return block
end

local function gate_venue(venues, stage_id)
    local gate
    for _, venue in ipairs(venues) do
        if venue.stage == stage_id and (not gate or venue.unlock_bankroll < gate.unlock_bankroll) then gate = venue end
    end
    return gate
end

local function binding_blocker(career, venue)
    local binding
    for _, blocker in ipairs(access.blockers(career, venue, state.worth(career))) do
        local ratio = blocker.have and blocker.have / blocker.need
        if ratio and (not binding or ratio < binding.ratio) then
            binding = { kind = blocker.kind, need = blocker.need, have = blocker.have, ratio = ratio }
        end
    end
    return binding
end

local function gap_text(t, blocker, stage)
    if blocker.kind == "reputation" then
        return t("ui.home.gap_reputation", { points = blocker.need - blocker.have, stage = stage })
    end
    return t("ui.home.gap_bankroll", { amount = common.money(blocker.need - blocker.have), stage = stage })
end

local BAR_GAP = 6
local HERO_GAP = 14
local NEXT_GAP = 10

local function stage_bar(t, data)
    local career = data.career
    local following = stages.next(career.peak_bankroll)
    local gate = following and gate_venue(data.venues, following.id)
    local blocker = gate and binding_blocker(career, gate)
    if not blocker then return { kind = "bar", ratio = 1, note = t("ui.home.top_stage"), before = BAR_GAP } end
    return { kind = "bar", ratio = blocker.ratio, before = BAR_GAP,
        note = gap_text(t, blocker, t("ui.stage." .. following.id)) }
end

local function session_line(t, last)
    if not last or (last.backer_share or 0) > 0 or last.forfeited then return nil end
    local net = last.chips - last.bought_in
    if net == 0 then return nil end
    return t("ui.home.last_session", { amount = common.signed_money(net) })
end

local function career_blocks(t, data)
    local career = data.career
    local sub = t("ui.home.career_line", {
        day = career.day, weekday = lines.weekday_of(t, career.day), points = career.reputation,
    })
    return {
        text_line(t("ui.stage." .. stages.of(career.peak_bankroll)), { size = "m", bold = true, ink = "black" }),
        text_line(sub),
        stage_bar(t, data),
    }
end

local function bankroll_blocks(t, data)
    return { { kind = "hero", label = t("ui.home.bankroll"), value = common.money(data.career.bankroll),
        sub = session_line(t, data.last_session), before = HERO_GAP } }
end

local function rest_row(t, career)
    return { kind = "chevron_row", title = t("ui.home.rest"),
        value = t("ui.home.rest_detail", { weekday = lines.weekday_of(t, career.day + 1) }), go = { effect = "rest" } }
end

local function rest_card(t, career)
    return { kind = "button", style = "filled", label = t("ui.home.rest"),
        detail = t("ui.home.rest_detail", { weekday = lines.weekday_of(t, career.day + 1) }),
        go = { effect = "rest" }, before = ACTION_GAP }
end

local function stake_row(t)
    return { kind = "chevron_row", title = t("ui.home.stake_offer"), subtitle = t("ui.home.stake_offer_detail"),
        go = common.go("stake") }
end

local function is_card_venue(data, card, venue)
    if not card then return false end
    if card.go.effect == "resume" then return data.resume.venue_name == venue.name end
    return card.go.args ~= nil and card.go.args.venue_id == venue.id
end

local function distinct_row(t, data, venue, card)
    if not venue or is_card_venue(data, card, venue) then return nil end
    return home_rows.venue(t, data.career, venue)
end

local function play_row(t, data, card)
    local today = opportunity.todays_tournament(data)
    local candidates = { today, opportunity.best_table(data), opportunity.next_tournament(data) }
    for index = 1, #candidates do
        local row = distinct_row(t, data, candidates[index], card)
        if row then return row end
    end
    return nil
end

local function shortcuts(t, data, card, kind)
    local out, offered = {}, staking.is_offered(data.career)
    if offered and kind ~= "stake" then out[#out + 1] = stake_row(t) end
    out[#out + 1] = play_row(t, data, card)
    if card and not offered then out[#out + 1] = rest_row(t, data.career) end
    return out
end

local function next_blocks(t, data)
    local out = { text_line(t("ui.home.section.next"), { bold = true, before = NEXT_GAP }) }
    local card, kind = opportunity.pick(t, data)
    local resting = card == nil and not staking.is_offered(data.career)
    local main = card or (resting and rest_card(t, data.career))
    if main then
        main.before = ACTION_GAP
        out[#out + 1] = main
    end
    for _, row in ipairs(shortcuts(t, data, card, kind)) do out[#out + 1] = row end
    local all = { kind = "chevron_row", title = t("ui.home.all_tables"), go = common.go("home", { view = ALL_VIEW }) }
    out[#out + 1] = all
    return out
end

local function dock_items(t)
    local items = {}
    for index, entry in ipairs(MENU) do
        items[index] = { label = t("ui.home.menu." .. entry.key), go = common.go(entry.to) }
    end
    return items
end

local function append_all(blocks, extra)
    for _, block in ipairs(extra) do blocks[#blocks + 1] = block end
end

function home.initial(args)
    return { view = args and args.view }
end

function home.page(page_state, data, t)
    if page_state and page_state.view == ALL_VIEW then return home_venues.page(data, t) end
    local blocks = {}
    append_all(blocks, career_blocks(t, data))
    append_all(blocks, bankroll_blocks(t, data))
    append_all(blocks, next_blocks(t, data))
    local dock = { kind = "dock", items = dock_items(t), weights = DOCK_WEIGHTS }
    return { id = "home", back = t("ui.home.exit"), blocks = blocks, dock = dock }
end

return home
