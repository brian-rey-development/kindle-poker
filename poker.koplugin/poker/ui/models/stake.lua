local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local staking = require("poker/career/staking")

local stake = {}

local SECTION_BEFORE = 20
local TITLE_TO_QUOTE = 12
local FACT_BEFORE = 4
local RULE_BEFORE = 16
local RULE_GAP = 8
local EXAMPLE_MULTIPLE = 10
local OWN_STAKE = 0

function stake.initial()
    return {}
end

local function small(text, before)
    return { kind = "text", size = "s", ink = "dark", text = text, before = before }
end

local function section(text, before)
    return { kind = "text", size = "s", bold = true, ink = "dark", text = text, before = before }
end

local function join(...)
    local out = {}
    for _, group in ipairs({ ... }) do
        for _, block in ipairs(group) do out[#out + 1] = block end
    end
    return out
end

local function header_blocks(t, venue, name)
    return {
        section(t("ui.stake.kicker"), 0),
        { kind = "heading", text = t("ui.stake.title", { name = name }) },
        small(t("ui.stake.quote", { venue = venue.name }), TITLE_TO_QUOTE),
    }
end

local function venue_blocks(t, venue)
    return {
        { kind = "text", size = "m", bold = true, before = SECTION_BEFORE, text = venue.name },
        small(t("ui.stake.field", {
            weekday = lines.weekday(t, venue.weekday), players = common.players(venue.field),
        }), FACT_BEFORE),
    }
end

local function fact(label, value)
    return { kind = "fact", label = label, value = value, before = FACT_BEFORE }
end

local function terms_blocks(t, offer, first_name)
    return {
        section(t("ui.stake.terms_title"), SECTION_BEFORE),
        fact(t("ui.stake.entry", { name = first_name }), common.money(offer.entry)),
        fact(t("ui.stake.own_stake"), common.money(OWN_STAKE)),
        fact(t("ui.stake.own_share"), common.percent(1 - staking.BACKER_SHARE)),
    }
end

local function example_blocks(t, offer, first_name)
    local prize = offer.entry * EXAMPLE_MULTIPLE
    local mine, backer = staking.split(prize)
    local text = t("ui.stake.example", {
        prize = common.money(prize), mine = common.money(mine), name = first_name, backer = common.money(backer),
    })
    return { { kind = "text", size = "m", before = SECTION_BEFORE, max_lines = 2, text = text } }
end

local function rule_blocks(t)
    return {
        small(t("ui.stake.no_prize"), RULE_BEFORE),
        small(t("ui.stake.decline_rule"), RULE_GAP),
    }
end

function stake.page(_, data, t)
    local offer, venue = data.stake, data.venue
    local name = lines.full_name(data.by_id, offer.backer)
    local first_name = format.first_name(name)
    return {
        id = "stake",
        blocks = join(
            header_blocks(t, venue, name),
            venue_blocks(t, venue),
            terms_blocks(t, offer, first_name),
            example_blocks(t, offer, first_name),
            rule_blocks(t)
        ),
        footer = {
            { label = t("ui.stake.decline"), style = "outline", weight = 1, go = { effect = "decline_stake" } },
            { label = t("ui.stake.accept"), style = "filled", weight = 1.3, go = { effect = "accept_stake" } },
        },
    }
end

return stake
