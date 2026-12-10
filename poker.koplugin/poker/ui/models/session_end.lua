local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local stats = require("poker/ui/models/stats")

local session_end = {}

local RESULT_GAP = 0
local FACTS_GAP = 0
local ACTION_GAP = 4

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
    if common.is_tournament(data.venue) then
        if data.forfeited or not data.placement then return t("ui.session.title_forfeit", { venue = venue }) end
        return t("ui.session.title_place", {
            place = data.placement, players = format.chips(data.players), venue = venue })
    end
    local net = session_end.net(data)
    if net == 0 then return t("ui.session.title_even", { venue = venue }) end
    return t(net > 0 and "ui.session.title_won" or "ui.session.title_lost",
        { amount = common.money(math.abs(net)), venue = venue })
end

local function sub_of(t, data)
    return common.is_tournament(data.venue) and data.forfeited and t("ui.session.forfeit") or nil
end

local function fact(label, value, before)
    return { kind = "fact", label = label, value = value, before = before }
end

local function pair_value(first, second)
    return first .. " / " .. second
end

local function tournament_facts(t, data)
    local entry = common.money(data.venue.buy_in.min)
    if data.forfeited then return { fact(t("ui.venue.entry"), entry) } end
    if not has_backer(data) then
        return { fact(t("ui.session.entry_and_prize"), pair_value(entry, common.money(data.chips))) }
    end
    local name = lines.full_name(data.by_id, data.backer)
    return { fact(t("ui.session.prize_total"), common.money(data.chips + data.backer_share)),
        fact(t("ui.session.backer_share", { name = name }), common.money(data.backer_share)) }
end

local function cash_facts(t, data)
    return { fact(t("ui.session.bought_and_out"), pair_value(common.money(data.bought_in), common.money(data.chips))) }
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
    if common.is_tournament(data.venue) or #hands == 0 then
        return fact(t("ui.session.hands"), common.count(t, "ui.count.hands", data.hands))
    end
    return fact(t("ui.session.hands"), t("ui.session.won_of", {
        hands = common.count(t, "ui.count.hands", data.hands), won = won_count(hands) }))
end

local function facts_of(t, data)
    local facts = common.is_tournament(data.venue) and tournament_facts(t, data) or cash_facts(t, data)
    if not has_backer(data) then facts[#facts + 1] = hands_fact(t, data) end
    facts[#facts + 1] = fact(t("ui.session.bankroll"), common.money(data.bankroll))
    facts[1].before = FACTS_GAP
    return facts
end

local function running_result(hands)
    local series, total = { 0 }, 0
    for index, hand in ipairs(hands) do
        total = total + hand.net
        series[index + 1] = total
    end
    return series
end

local function chart_block(t, hands)
    local series = running_result(hands)
    return {
        kind = "chart", series = stats.thin(series), caption = t("ui.session.chart"),
        last_text = common.signed_money(series[#series]), empty_text = "", before = RESULT_GAP,
        max_text = common.signed_money(math.max(unpack(series))),
        min_text = common.signed_money(math.min(unpack(series))),
    }
end

local function extreme(hands, better)
    local pick
    for _, hand in ipairs(hands) do
        if not pick or better(hand.net, pick.net) then pick = hand end
    end
    return pick
end

local function hand_subtitle(t, hand)
    local texts = {}
    for index, card in ipairs(hand.hero or {}) do texts[index] = format.card_text(card) end
    local cards = table.concat(texts, " ")
    if not hand.hero_hand then return cards ~= "" and cards or t("ui.history.hand", { n = hand.hand_number }) end
    return t("ui.session.hand_line", { cards = cards, name = t("ui.hand_name." .. hand.hero_hand) })
end

local function highlight(t, label_key, hand)
    return { kind = "chevron_row", title = t(label_key), subtitle = hand_subtitle(t, hand),
        value = common.signed_money(hand.net), go = common.go("hand", { id = hand.id }) }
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
    for _, block in ipairs(facts_of(t, data)) do blocks[#blocks + 1] = block end
    for _, block in ipairs(highlights_of(t, hands)) do blocks[#blocks + 1] = block end
    if #hands > 0 then
        blocks[#blocks + 1] = { kind = "button", label = t("ui.session.review"), style = "outline",
            go = common.go("history"), before = ACTION_GAP }
    end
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
