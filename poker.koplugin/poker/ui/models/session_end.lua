local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")

local session_end = {}

local RESULT_GAP = 24
local FACTS_GAP = 16

function session_end.initial()
    return {}
end

function session_end.net(data)
    return data.chips - data.bought_in
end

local function has_backer(data)
    return data.backer_share ~= nil and data.backer_share > 0
end

local function result_sub(t, data)
    if data.forfeited then return t("ui.session.forfeit") end
    local key = common.is_tournament(data.venue) and "ui.session.entry_prize" or "ui.session.carried"
    if has_backer(data) then key = "ui.session.entry_share" end
    return t(key, { bought = common.money(data.bought_in), chips = common.money(data.chips) })
end

local function result_label(t, data)
    return t(common.is_tournament(data.venue) and "ui.session.result_tournament" or "ui.session.result")
end

local function title_of(t, data)
    local key = "ui.session.title"
    if common.is_tournament(data.venue) then
        key = data.forfeited and "ui.session.title_forfeit" or "ui.session.title_tournament"
    end
    return t(key, { venue = data.venue.name })
end

local function fact(label, value, before)
    return { kind = "fact", label = label, value = value, before = before }
end

local function tournament_facts(t, data)
    local out = {}
    if data.placement then
        out[#out + 1] = fact(t("ui.session.place"),
            t("ui.session.place_of", { place = data.placement, players = format.chips(data.players) }))
        local key = has_backer(data) and "ui.session.prize_total" or "ui.session.prize"
        out[#out + 1] = fact(t(key), common.money(data.chips + (data.backer_share or 0)))
    end
    if has_backer(data) then
        local name = lines.first_name(data.by_id, data.backer)
        out[#out + 1] = fact(t("ui.session.backer_share", { name = name }), common.money(data.backer_share))
    end
    return out
end

local function blocks_of(t, data)
    local blocks = {
        { kind = "text", bold = true, text = title_of(t, data) },
        { kind = "hero", label = result_label(t, data), value = common.signed_money(session_end.net(data)),
            sub = result_sub(t, data), before = RESULT_GAP },
    }
    local facts = tournament_facts(t, data)
    facts[#facts + 1] = fact(t("ui.session.hands"), common.count(t, "ui.count.hands", data.hands))
    if data.reputation_gain and data.reputation_gain > 0 then
        facts[#facts + 1] = fact(t("ui.session.reputation"), "+" .. data.reputation_gain)
    end
    facts[#facts + 1] = fact(t("ui.session.bankroll"), common.money(data.bankroll))
    facts[1].before = FACTS_GAP
    for _, block in ipairs(facts) do blocks[#blocks + 1] = block end
    return blocks
end

local function next_screen(data)
    if data.over then return "career_over" end
    return data.stake_offered and "stake" or "home"
end

function session_end.page(_, data, t)
    local see_offer = data.stake_offered and not data.over
    return {
        id = "session_end",
        blocks = blocks_of(t, data),
        footer = { { label = t(see_offer and "ui.session.see_offer" or "ui.session.continue"), style = "filled",
            go = { reset = next_screen(data) } } },
    }
end

return session_end
