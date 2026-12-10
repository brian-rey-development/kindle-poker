local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local staking = require("poker/career/staking")

local stake = {}

local GAP = build.GAP
local EXAMPLE_MULTIPLE = 10
local ACCEPT_WEIGHT = 1.3
local OWN_STAKE = 0

function stake.initial()
    return {}
end

local function header_blocks(t, venue, name)
    return {
        build.section(t("ui.stake.kicker"), GAP.NONE),
        { kind = "heading", text = t("ui.stake.title", { name = name }) },
        build.small(t("ui.stake.quote", { venue = venue.name }), GAP.PARAGRAPH),
    }
end

local function venue_blocks(t, venue)
    return {
        build.text(venue.name, GAP.SECTION, { size = "m", bold = true }),
        build.small(t("ui.stake.field", {
            weekday = lines.weekday(t, venue.weekday), players = format.chips(venue.field),
        }), GAP.TIGHT),
    }
end

local function terms_blocks(t, offer, first_name)
    return {
        build.section(t("ui.stake.terms_title"), GAP.SECTION),
        build.fact(t("ui.stake.entry", { name = first_name }), format.money(offer.entry), GAP.TIGHT),
        build.fact(t("ui.stake.own_stake"), format.money(OWN_STAKE), GAP.TIGHT),
        build.fact(t("ui.stake.own_share"), format.percent(1 - staking.BACKER_SHARE), GAP.TIGHT),
    }
end

local function example_blocks(t, offer, first_name)
    local prize = offer.entry * EXAMPLE_MULTIPLE
    local mine, backer = staking.split(prize)
    local text = t("ui.stake.example", {
        prize = format.money(prize), mine = format.money(mine), name = first_name, backer = format.money(backer),
    })
    return { build.text(text, GAP.SECTION, { size = "m", max_lines = 2 }) }
end

local function rule_blocks(t)
    return {
        build.small(t("ui.stake.no_prize"), GAP.BLOCK),
        build.small(t("ui.stake.decline_rule"), GAP.STEP),
    }
end

function stake.page(_, data, t)
    local offer, venue = data.stake, data.venue
    local name = lines.full_name(data.by_id, offer.backer)
    local first_name = format.first_name(name)
    return {
        id = "stake",
        blocks = common.append({},
            header_blocks(t, venue, name),
            venue_blocks(t, venue),
            terms_blocks(t, offer, first_name),
            example_blocks(t, offer, first_name),
            rule_blocks(t)
        ),
        footer = {
            { label = t("ui.stake.decline"), style = "outline", weight = 1, go = { effect = "decline_stake" } },
            { label = t("ui.stake.accept"), style = "filled", weight = ACCEPT_WEIGHT,
                go = { effect = "accept_stake" } },
        },
    }
end

return stake
