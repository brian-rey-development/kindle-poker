local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local home_more = require("poker/ui/models/home_more")
local home_stage = require("poker/ui/models/home_stage")
local lines = require("poker/ui/models/lines")
local opportunity = require("poker/ui/models/home_opportunity")
local rows = require("poker/ui/models/home_rows")

local home = {}

local VENUES_VIEW, MORE_VIEW = "venues", "more"
local GAP = build.GAP

local function status_blocks(t, data)
    local career = data.career
    return {
        { kind = "pair", left = t("ui.home.day_label", { day = career.day }),
            right = format.capital(lines.weekday(t, data.weekday)) },
        { kind = "amount", label = t("ui.home.total_label"), value = format.money(career.bankroll) },
        { kind = "line", before = GAP.NONE },
        { kind = "columns", before = GAP.HAIR,
            left = { label = t("ui.home.category_label"), value = t("ui.stage." .. data.stage_id) },
            right = { label = t("ui.home.reputation_label"), value = format.chips(career.reputation) } },
        { kind = "line", thick = 1 },
    }
end

local function rest_card(t)
    return { kind = "session", caption = "next", title = t("ui.home.rest"), left = t("ui.home.card.rest"),
        action = t("ui.home.act.rest"), go = { effect = "rest" } }
end

local function caption_block(t, card)
    return { kind = "text", size = "s", ink = "black", bold = true, before = GAP.CLOSE, keep_next = true,
        text = t("ui.home.caption." .. card.caption) }
end

local function action_pair(t, data)
    local weekday = lines.weekday(t, data.next_weekday)
    return { kind = "button_row", before = GAP.PAIR, buttons = {
        { label = t("ui.home.explore"), go = common.go("home", { view = VENUES_VIEW }) },
        { label = t("ui.home.rest_short"), detail = t("ui.home.rest_sub", { weekday = weekday }),
            go = { effect = "rest" }, disabled = data.stake_offered },
    } }
end

local function next_blocks(t, data)
    local card = opportunity.pick(t, data) or rest_card(t)
    card.before = GAP.CLOSE
    return { caption_block(t, card), card, action_pair(t, data) }
end

function home.initial(args)
    return { view = args and args.view }
end

local function dashboard(t, data)
    local bar = home_stage.bar(t, data)
    bar.before = GAP.TIGHT
    local blocks = common.append({}, status_blocks(t, data), { bar }, next_blocks(t, data))
    return { id = "home", back = t("ui.home.exit"), header = { title = t("ui.home.title") }, blocks = blocks,
        dock = home_more.tabs(t, "career") }
end

local function venue_list(t, data)
    local blocks = { { kind = "heading", text = t("ui.home.all_tables") } }
    for _, entry in ipairs(data.rows) do
        blocks[#blocks + 1] = rows.venue(t, entry)
    end
    return { id = "venues", back = true, blocks = blocks }
end

function home.page(page_state, data, t)
    local view = page_state and page_state.view
    if view == VENUES_VIEW then return venue_list(t, data) end
    if view == MORE_VIEW then return home_more.page(t) end
    return dashboard(t, data)
end

return home
