local cards = require("poker/core/cards")
local fixture = require("fixtures/hand_headsup")
local i18n = require("poker/i18n/init")
local presenter = require("poker/ui/presenter")

local t = i18n.new("es")
local SESSION = { roster = fixture.hand_record.roster }
local SETTINGS = { t = t, coach = false }
local FLOP = cards.parse_list("Kh 9c 2d")
local ALL_EVENTS = 14
local FLOP_EVENTS = 9

local function model_of(state, turn, settings)
    return presenter.table_model(SESSION, state, settings or SETTINGS, turn)
end

local function preflop_model(overrides)
    local turn = { legal = fixture.legal_preflop_hero }
    for key, value in pairs(overrides or {}) do turn[key] = value end
    return model_of(fixture.preflop_hero_to_act, turn)
end

local function slice(list, count)
    local out = {}
    for index = 1, count do out[index] = list[index] end
    return out
end

local function flop_state(overrides)
    local base = fixture.preflop_hero_to_act
    local hero, bot = base.players[1].hole, base.players[2].hole
    local state = {
        config = base.config, hand_number = 1, button = 1, street = "flop", board = FLOP, deck = {},
        players = {
            { seat = 1, stack = 9850, hole = hero, status = "active", committed = 0, total_committed = 150 },
            { seat = 2, stack = 9850, hole = bot, status = "active", committed = 0, total_committed = 150 },
        },
        to_act = 1, current_bet = 0, min_raise = 50, pots = { { amount = 300, eligible = { 1, 2 } } },
        log = slice(fixture.events, FLOP_EVENTS),
    }
    for key, value in pairs(overrides or {}) do state[key] = value end
    return state
end

local FLOP_LEGAL = { fold = true, check = true, bet = { min = 50, max = 9850 }, all_in = 9850 }

local function ids_of(buttons)
    local out = {}
    for index, button in ipairs(buttons) do out[index] = button.id end
    return out
end

describe("presenter on the preflop fixture", function()
    local model = preflop_model()

    it("writes the header with the hand number and the blinds in money", function()
        assert.are.equal("Mano 1 · Ciegas USD 0,25/0,50", model.header.text)
    end)

    it("totals the pot as pots plus the chips committed this street", function()
        assert.are.equal(75, model.pot)
        assert.are.equal("USD 0,75", model.pot_text)
    end)

    it("shows the hero cards and stack", function()
        assert.are.same({ cards.parse("As"), cards.parse("Kd") }, model.hero.cards)
        assert.are.equal("USD 99,75", model.hero.stack_text)
        assert.are.equal("Apostado USD 0,25", model.hero.committed_text)
        assert.is_true(model.hero.is_button)
        assert.is_true(model.hero.to_act)
    end)

    it("lists the opponent by first name with style and the blind as last action", function()
        assert.are.equal(1, #model.seats)
        local seat = model.seats[1]
        assert.are.equal("Rocío", seat.name)
        assert.are.equal("Roca", seat.style)
        assert.are.equal("USD 99,50", seat.stack_text)
        assert.are.equal("Ciega USD 0,50", seat.last_action.text)
        assert.is_false(seat.is_button)
    end)

    it("never exposes the hole cards of an opponent that did not show", function()
        assert.is_nil(model.seats[1].cards)
    end)

    it("offers fold, call with the chips still to add, and raise", function()
        assert.are.same({ "fold", "call", "raise" }, ids_of(model.actions))
        assert.are.equal("USD 0,25", model.actions[2].detail)
        assert.are.equal("Pagar", model.actions[2].label)
        assert.is_nil(model.actions[1].confirm)
    end)

    it("converts pot fractions to street totals snapped to the small blind and clamped", function()
        local totals = {}
        for _, option in ipairs(model.sizing.options) do totals[option.id] = option.total end
        assert.are.same({ half = 100, two_thirds = 125, pot = 150, all_in = 10000 }, totals)
        assert.are.equal(125, model.sizing.default)
        assert.are.equal(50, model.sizing.step)
    end)

    it("describes a chosen total as an action with its label", function()
        local chosen = model.sizing.describe(300)
        assert.are.same({ type = "raise", amount = 300 }, chosen.action)
        assert.are.equal("Subir a", chosen.label)
        assert.are.equal("USD 3,00", chosen.detail)
        assert.are.same({ type = "all_in" }, model.sizing.describe(10000).action)
        assert.are.equal(100, model.sizing.describe(1).total)
    end)

    it("shows the thinking status while a bot has the turn and offers no buttons", function()
        local state = {}
        for key, value in pairs(fixture.preflop_hero_to_act) do state[key] = value end
        state.to_act = 2
        local waiting = model_of(state, {})
        assert.are.equal("Rocío piensa", waiting.status.text)
        assert.are.same({}, waiting.actions)
    end)
end)

describe("presenter on the flop", function()
    local model = model_of(flop_state(), { legal = FLOP_LEGAL })

    it("asks for confirmation only when folding while checking is free", function()
        assert.are.same({ "fold", "check", "bet" }, ids_of(model.actions))
        assert.are.equal("free_fold", model.actions[1].confirm.kind)
        assert.is_nil(model.actions[2].confirm)
    end)

    it("sizes a bet from the pot", function()
        local totals = {}
        for _, option in ipairs(model.sizing.options) do totals[#totals + 1] = option.total end
        assert.are.same({ 150, 200, 300, 9850 }, totals)
        assert.are.equal("bet", model.sizing.kind)
    end)

    it("shows the last action of the bot this street and marks fresh ones", function()
        assert.are.equal("Pasa", model.seats[1].last_action.text)
        assert.is_false(model.seats[1].last_action.fresh)
        local fresh = model_of(flop_state(), { legal = FLOP_LEGAL, pending_events = { fixture.events[9] } })
        assert.is_true(fresh.seats[1].last_action.fresh)
    end)

    it("forgets actions from earlier streets", function()
        local preflop_only = flop_state({ log = slice(fixture.events, 7) })
        assert.are.equal("Paga USD 1,00", model_of(preflop_only, { legal = FLOP_LEGAL }).seats[1].last_action.text)
    end)

    it("reveals opponent cards only after a shown event", function()
        local bot = fixture.preflop_hero_to_act.players[2].hole
        local log = slice(fixture.events, FLOP_EVENTS)
        log[#log + 1] = { type = "shown", seat = 2, cards = bot, hand_value = 1 }
        local shown = model_of(flop_state({ log = log }), { legal = FLOP_LEGAL })
        assert.are.same(bot, shown.seats[1].cards)
    end)
end)

describe("presenter confirmations", function()
    it("asks before an all-in button and before a call that leaves no chips", function()
        local state = flop_state()
        state.players[1].stack = 40
        local short = model_of(state, { legal = { fold = true, call = 90, all_in = 40 } })
        assert.are.same({ "fold", "call" }, ids_of(short.actions))
        assert.are.equal("all_in", short.actions[2].confirm.kind)
        local jam = model_of(flop_state(), { legal = { fold = true, all_in = 9850 } })
        assert.are.same({ "fold", "all_in" }, ids_of(jam.actions))
        assert.are.equal("all_in", jam.actions[2].confirm.kind)
    end)
end)

describe("presenter at the end of the hand", function()
    local log = slice(fixture.events, ALL_EVENTS)
    local over = flop_state({ log = log, pots = {}, board = FLOP })
    over.to_act = nil
    over.players[1].stack, over.players[2].stack = 10150, 9850
    local model = model_of(over, {})

    it("reports the net result of the hero and the pot that was won", function()
        assert.are.equal("Ganaste USD 1,50", model.status.text)
        assert.are.equal("USD 3,00", model.pot_text)
        assert.is_true(model.hand_over)
    end)

    it("replaces the actions with the next hand button", function()
        assert.are.same({ "next" }, ids_of(model.actions))
        assert.is_nil(model.sizing)
    end)
end)

describe("presenter settings", function()
    it("can show chips instead of money", function()
        local chips = presenter.table_model(SESSION, fixture.preflop_hero_to_act,
            { t = t, amounts = "chips" }, { legal = fixture.legal_preflop_hero })
        assert.are.equal("Mano 1 · Ciegas 25/50", chips.header.text)
        assert.are.equal("9.975", chips.hero.stack_text)
    end)

    it("includes the coach only when enabled and advice is given", function()
        local advice = { equity = 0.68, pot_odds = 0.22, explain = { key = "ui.pot", params = {} } }
        local off = preflop_model({ advice = advice })
        assert.is_nil(off.hero.coach)
        local on = presenter.table_model(SESSION, fixture.preflop_hero_to_act, { t = t, coach = true },
            { legal = fixture.legal_preflop_hero, advice = advice })
        assert.are.equal("Equity 68% · Pot odds 22%", on.hero.coach.numbers)
    end)

    it("shows a level in tournaments", function()
        local tournament = presenter.table_model({ roster = SESSION.roster, level = 3 }, fixture.preflop_hero_to_act,
            SETTINGS, { legal = fixture.legal_preflop_hero })
        assert.are.equal("Nivel 3 · Ciegas USD 0,25/0,50", tournament.header.text)
    end)
end)

describe("ui translations", function()
    local function keys_of(lang)
        local strings = require("poker/i18n/" .. lang .. "/ui")
        local out = {}
        for key, text in pairs(strings) do
            local names = {}
            for name in text:gmatch("{(%w+)}") do names[#names + 1] = name end
            table.sort(names)
            out[key] = table.concat(names, ",")
        end
        return out
    end

    it("has the same keys and placeholders in Spanish and English", function()
        assert.are.same(keys_of("es"), keys_of("en"))
    end)

    it("never uses exclamation marks or em dashes", function()
        for _, lang in ipairs({ "es", "en" }) do
            for key, text in pairs(require("poker/i18n/" .. lang .. "/ui")) do
                for _, banned in ipairs({ "!", "\xC2\xA1", "\xE2\x80\x94" }) do
                    assert.is_nil(text:find(banned, 1, true), key)
                end
            end
        end
    end)
end)
