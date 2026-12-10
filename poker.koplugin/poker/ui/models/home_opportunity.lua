local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local opportunity = require("poker/career/opportunity")
local staking = require("poker/career/staking")

local home_opportunity = {}

local function card(caption, title, left, right, action, go)
    return { kind = "session", caption = caption, title = title, left = left, right = right, action = action, go = go }
end

local function venue_go(venue)
    return common.go("venue", { venue_id = venue.id })
end

local function resume_card(t, data)
    local resume = data.resume
    if not resume then return nil end
    return card("current", resume.venue_name, t("ui.home.hand_line", { hand = resume.hand_number }),
        t("ui.home.chips_line", { chips = format.money(resume.chips) }), t("ui.home.act.continue"),
        { effect = "resume" })
end

local function stake_card(t, data)
    if not staking.is_offered(data.career) then return nil end
    return card("next", t("ui.home.stake_offer"), t("ui.home.stake_offer_detail"), nil, t("ui.home.act.stake"),
        common.go("stake"))
end

local function invited_card(t, data)
    local event, venue = opportunity.invitation(data.career, data.venues)
    if not venue then return nil end
    local name = lines.full_name(data.by_id, event.character_id)
    return card("next", venue.name, t("ui.home.card.invited_by", { name = name }),
        t("ui.home.card.stakes", { stakes = common.stakes(venue) }), t("ui.home.act.accept"), venue_go(venue))
end

local function entry_amount(t, career, venue)
    if staking.covers(career, venue) then return t("ui.venue.free_entry") end
    return format.money(venue.buy_in.min)
end

local function tournament_card(t, data)
    local venue = opportunity.todays_tournament(data.career, data.venues)
    if not venue then return nil end
    return card("next", venue.name, t("ui.home.card.today", { players = format.chips(venue.field) }),
        t("ui.home.card.entry", { amount = entry_amount(t, data.career, venue) }), t("ui.home.act.enter"),
        venue_go(venue))
end

local function table_card(t, data)
    local venue = opportunity.best_table(data.career, data.venues)
    if not venue then return nil end
    return card("next", venue.name, t("ui.home.card.stakes", { stakes = common.stakes(venue) }),
        t("ui.home.card.buy_in", { low = format.money(venue.buy_in.min) }), t("ui.home.act.play"), venue_go(venue))
end

local PICKERS = { resume_card, stake_card, invited_card, tournament_card, table_card }

function home_opportunity.pick(t, data)
    for _, build_card in ipairs(PICKERS) do
        local block = build_card(t, data)
        if block then return block end
    end
    return nil
end

return home_opportunity
