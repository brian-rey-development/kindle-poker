local common = require("poker/ui/models/common")
local home_more = require("poker/ui/models/home_more")
local home_stage = require("poker/ui/models/home_stage")
local home_venues = require("poker/ui/models/home_venues")
local lines = require("poker/ui/models/lines")
local opportunity = require("poker/ui/models/home_opportunity")
local stages = require("poker/career/stages")
local staking = require("poker/career/staking")

local home = {}

local VENUES_VIEW, MORE_VIEW = "venues", "more"
local COLUMNS_GAP = 2
local BAR_GAP = 4
local CAPTION_GAP = 6
local ACTIONS_GAP = 10

local function capital(text)
    return (text:gsub("^%l", string.upper))
end

local function status_blocks(t, data)
    local career = data.career
    return {
        { kind = "pair", left = t("ui.home.day_label", { day = career.day }),
            right = capital(lines.weekday_of(t, career.day)) },
        { kind = "amount", label = t("ui.home.total_label"), value = common.money(career.bankroll) },
        { kind = "line", before = 0 },
        { kind = "columns", before = COLUMNS_GAP,
            left = { label = t("ui.home.category_label"), value = t("ui.stage." .. stages.of(career.peak_bankroll)) },
            right = { label = t("ui.home.reputation_label"), value = tostring(career.reputation) } },
        { kind = "line", thick = 1 },
    }
end

local function rest_card(t)
    return { kind = "session", caption = "next", title = t("ui.home.rest"), left = t("ui.home.card.rest"),
        action = t("ui.home.act.rest"), go = { effect = "rest" } }
end

local function caption_block(t, card)
    return { kind = "text", size = "s", ink = "black", bold = true, before = CAPTION_GAP, keep_next = true,
        text = t("ui.home.caption." .. card.caption) }
end

local function action_pair(t, data)
    local offered = staking.is_offered(data.career)
    local weekday = lines.weekday_of(t, data.career.day + 1)
    return { kind = "button_row", before = ACTIONS_GAP, buttons = {
        { label = t("ui.home.explore"), go = common.go("home", { view = VENUES_VIEW }) },
        { label = t("ui.home.rest_short"), detail = t("ui.home.rest_sub", { weekday = weekday }),
            go = { effect = "rest" }, disabled = offered },
    } }
end

local function next_blocks(t, data)
    local card = opportunity.pick(t, data) or rest_card(t)
    card.before = CAPTION_GAP
    return { caption_block(t, card), card, action_pair(t, data) }
end

local function append_all(blocks, extra)
    for _, block in ipairs(extra) do blocks[#blocks + 1] = block end
end

function home.initial(args)
    return { view = args and args.view }
end

local function dashboard(t, data)
    local blocks = {}
    append_all(blocks, status_blocks(t, data))
    local bar = home_stage.bar(t, data)
    bar.before = BAR_GAP
    blocks[#blocks + 1] = bar
    append_all(blocks, next_blocks(t, data))
    return { id = "home", back = t("ui.home.exit"), header = { title = t("ui.home.title") }, blocks = blocks,
        dock = home_more.tabs(t, "career") }
end

function home.page(page_state, data, t)
    local view = page_state and page_state.view
    if view == VENUES_VIEW then return home_venues.page(data, t) end
    if view == MORE_VIEW then return home_more.page(t) end
    return dashboard(t, data)
end

return home
