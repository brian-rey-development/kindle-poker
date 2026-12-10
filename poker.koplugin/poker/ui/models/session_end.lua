local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local ladder = require("poker/career/ladder")
local lines = require("poker/ui/models/lines")
local series = require("poker/ui/models/series")

local session_end = {}

local GAP = build.GAP
local REVIEW_WEIGHT = 1.5

function session_end.initial()
    return {}
end

function session_end.net(data)
    return data.chips - data.bought_in
end

local function has_backer(data)
    return data.backer_share ~= nil and data.backer_share > 0
end

local function hands_of(data)
    return data.session_hands or {}
end

local function title_of(t, data)
    local venue = data.venue.name
    if ladder.is_tournament(data.venue) then
        if data.forfeited or not data.placement then return t("ui.session.title_forfeit", { venue = venue }) end
        return t("ui.session.title_place", {
            place = format.ordinal(data.placement), players = format.chips(data.players), venue = venue })
    end
    local net = session_end.net(data)
    if net == 0 then return t("ui.session.title_even", { venue = venue }) end
    return t(net > 0 and "ui.session.title_won" or "ui.session.title_lost",
        { amount = format.money(math.abs(net)), venue = venue })
end

local function sub_of(t, data)
    return ladder.is_tournament(data.venue) and data.forfeited and t("ui.session.forfeit") or nil
end

local function pair_value(first, second)
    return first .. " / " .. second
end

local function tournament_facts(t, data)
    local entry = format.money(data.venue.buy_in.min)
    if data.forfeited then return { build.fact(t("ui.venue.entry"), entry) } end
    if not has_backer(data) then
        return { build.fact(t("ui.session.entry_and_prize"), pair_value(entry, format.money(data.chips))) }
    end
    local name = lines.full_name(data.by_id, data.backer)
    return { build.fact(t("ui.session.prize_total"), format.money(data.chips + data.backer_share)),
        build.fact(t("ui.session.backer_share", { name = name }), format.money(data.backer_share)),
        build.fact(t("ui.session.own_share"), format.money(data.chips)) }
end

local function cash_facts(t, data)
    local bought, out = format.money(data.bought_in), format.money(data.chips)
    return { build.fact(t("ui.session.bought_and_out"), pair_value(bought, out)) }
end

local function won_count(hands)
    local won = 0
    for _, hand in ipairs(hands) do
        if hand.net > 0 then won = won + 1 end
    end
    return won
end

local function hands_fact(t, data)
    local hands = hands_of(data)
    if ladder.is_tournament(data.venue) or #hands == 0 then
        return build.fact(t("ui.session.hands"), common.count(t, "ui.count.hands", data.hands))
    end
    return build.fact(t("ui.session.hands"), t("ui.session.won_of", {
        hands = common.count(t, "ui.count.hands", data.hands), won = won_count(hands) }))
end

local function facts_of(t, data)
    local facts = ladder.is_tournament(data.venue) and tournament_facts(t, data) or cash_facts(t, data)
    if not has_backer(data) then facts[#facts + 1] = hands_fact(t, data) end
    if data.reputation_gain and data.reputation_gain > 0 then
        facts[#facts + 1] = build.fact(t("ui.session.reputation"), "+" .. format.chips(data.reputation_gain))
    end
    facts[#facts + 1] = build.fact(t("ui.session.bankroll"), format.money(data.bankroll))
    facts[1].before = GAP.NONE
    return facts
end

local function chart_block(t, hands)
    local nets = {}
    for index, hand in ipairs(hands) do nets[index] = hand.net end
    return series.chart(t, series.running(nets, 0), { caption = "ui.session.chart", before = GAP.NONE })
end

local function extreme(hands, better)
    local pick
    for _, hand in ipairs(hands) do
        if not pick or better(hand.net, pick.net) then pick = hand end
    end
    return pick
end

local function highlight(t, label_key, hand)
    local name = hand.hero_hand and t("ui.hand_name." .. hand.hero_hand)
    return { kind = "chevron_row", title = t(label_key), cards = hand.hero,
        subtitle = name or t("ui.history.hand", { n = hand.hand_number }),
        value = format.signed_money(hand.net), go = common.go("hand", { id = hand.id }) }
end

local function highlights_of(t, hands)
    local out = {}
    local best = extreme(hands, function(a, b) return a > b end)
    local worst = extreme(hands, function(a, b) return a < b end)
    if best and best.net > 0 then out[#out + 1] = highlight(t, "ui.session.best_hand", best) end
    if worst and worst.net < 0 then out[#out + 1] = highlight(t, "ui.session.worst_hand", worst) end
    return out
end

local function blocks_of(t, data)
    local hands = hands_of(data)
    local blocks = { { kind = "heading", text = title_of(t, data), sub = sub_of(t, data) } }
    if #hands > 0 then blocks[#blocks + 1] = chart_block(t, hands) end
    return common.append(blocks, facts_of(t, data), highlights_of(t, hands))
end

local function next_screen(data)
    if data.over then return "career_over" end
    return data.stake_offered and "stake" or "home"
end

local function footer_of(t, data)
    local see_offer = data.stake_offered and not data.over
    local main = { label = t(see_offer and "ui.session.see_offer" or "ui.session.continue"), style = "filled",
        go = { reset = next_screen(data) } }
    if #hands_of(data) == 0 then return { main } end
    return { { label = t("ui.session.review"), style = "outline", weight = REVIEW_WEIGHT,
        go = common.go("history") }, main }
end

function session_end.page(_, data, t)
    return { id = "session_end", blocks = blocks_of(t, data), footer = footer_of(t, data) }
end

return session_end
