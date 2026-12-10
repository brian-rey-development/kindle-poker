local ladder = require("support/ladder")
local live_source = require("poker/ui/live_source")
local play_env = require("support/play_env")
local random_play = require("support/random_play")

random_play.install_evaluator()

local BUY_IN = ladder.HOME_BUY_IN

local function sat_down(coach, options)
    local game = play_env.new_game(play_env.backend(20000))
    local run = assert(game:sit(ladder.HOME, BUY_IN))
    return live_source.new(run, function() return coach end, options), run
end

local function until_hero_or_over(source, frame)
    local guard = 60
    while frame.state.to_act ~= nil and not frame.turn.legal and guard > 0 do
        guard = guard - 1
        frame = source:advance()
    end
    return frame
end

describe("the live source", function()
    it("opens with the names at the table and no hidden profile on the roster", function()
        local source = sat_down(false)
        local frame = source:open()
        assert.are.equal(6, #frame.session.roster)
        for _, entry in ipairs(frame.session.roster) do
            assert.is_string(entry.name)
            assert.is_nil(entry.profile_id)
            assert.is_nil(entry.character_id)
        end
    end)

    it("hands the legal actions to the hero only on the hero's turn", function()
        local source = sat_down(false)
        local frame = until_hero_or_over(source, source:open())
        assert.is_table(frame.turn.legal)
        assert.is_nil(frame.turn.advice)
    end)

    it("advises only while the coach is on", function()
        local source = sat_down(true)
        local frame = until_hero_or_over(source, source:open())
        assert.is_table(frame.turn.advice)
    end)

    it("can hand over the turn first and the advice afterwards", function()
        local source = sat_down(true, { defer_advice = true })
        local frame = until_hero_or_over(source, source:open())
        assert.is_table(frame.turn.legal)
        assert.is_nil(frame.turn.advice)
        assert.is_true(frame.turn.advice_pending)
        local advised = source:advise(frame)
        assert.is_table(advised.turn.advice)
        assert.is_nil(advised.turn.advice_pending)
        assert.are.same(frame.turn.legal, advised.turn.legal)
        assert.is_true(frame.turn.advice_pending)
    end)

    it("defers nothing while the coach is off", function()
        local source = sat_down(false, { defer_advice = true })
        local frame = until_hero_or_over(source, source:open())
        assert.is_nil(frame.turn.advice_pending)
    end)

    it("plays a hand through to the end and starts the next one", function()
        local source, run = sat_down(false)
        local frame = until_hero_or_over(source, source:open())
        while frame.state.to_act ~= nil do
            frame = source:human_act({ type = frame.turn.legal.check and "check" or "fold" })
            frame = until_hero_or_over(source, frame)
        end
        assert.are.equal(1, run.hands)
        local next_frame = source:next_hand()
        assert.are.equal(2, next_frame.state.hand_number)
        assert.is_not_nil(run.game:records()[1])
    end)

    it("refuses an action that is not legal and leaves the table as it was", function()
        local source = sat_down(false)
        local frame = until_hero_or_over(source, source:open())
        local rejected, err = source:human_act({ type = "raise", amount = 1 })
        assert.is_nil(rejected)
        assert.is_not_nil(err)
        assert.is_table(source:open().turn.legal)
        assert.is_table(frame.turn.legal)
    end)

    it("leaves with the chips back in the bankroll", function()
        local source, run = sat_down(false)
        local last = source:leave()
        assert.are.equal(BUY_IN, last.bought_in)
        assert.is_nil(run.game:career().seated)
    end)
end)
