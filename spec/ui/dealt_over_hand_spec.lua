local koreader_stub = require("support/koreader_stub")
local play_env = require("support/play_env")
local statuses = require("poker/core/engine/statuses")
local translator = require("support/demo/translator")
local venues = require("poker/career/venues")

local VENUE = venues.get("sunday_deepstack")
local HERO = 1
local BANKROLL = 5000000

local function play_out(run)
    run:advance()
    while not run:hand_finished() do
        assert(run:human_act(run:advice().recommended))
        run:advance()
    end
end

-- Heads-up against a rival who has one chip and posts the small blind, so the blinds alone finish the hand.
local function leave_one_rival_all_in(run)
    local rival
    for seat, entry in ipairs(run.session.seats) do
        if seat ~= HERO and entry.stack > 0 and not rival then
            entry.stack, rival = 1, seat
        elseif seat ~= HERO then
            entry.stack, entry.status = 0, statuses.OUT
        end
    end
    run.session.button = rival - 1
end

describe("a hand that is over as soon as it is dealt", function()
    local app, run, left

    before_each(function()
        local manager = koreader_stub.install().modules["ui/uimanager"]
        manager.setDirty = function() end
        manager.tickAfterNext = function() end
        manager.scheduleIn = function() end
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
        local game = play_env.new_game(play_env.backend(BANKROLL, true, VENUE.weekday))
        run = assert(game:sit(VENUE.id, VENUE.buy_in.min))
        play_out(run)
        left = false
        app = require("poker/ui/table_app").start({
            source = require("poker/ui/live_source").new(run, function() return false end),
            t = translator.new("es"), game = game, on_leave = function() left = true end,
        })
        leave_one_rival_all_in(run)
    end)

    it("is paid in at once", function()
        local played = run.hands
        app:next_hand()
        assert.is_nil(app.frame.state.to_act)
        assert.are.equal(played + 1, run.hands)
    end)

    it("lets the player go on to the next hand and keeps them in the tournament", function()
        app:next_hand()
        local dealt_over = app.frame.state.hand_number
        app:next_hand()
        assert.is_false(left)
        assert.is_true(app.frame.state.hand_number > dealt_over)
    end)

    it("reloads the table when a hand cannot be dealt, because leaving would forfeit the tournament", function()
        app.source.next_hand = function() return nil, { code = "unexpected" } end
        app:next_hand()
        assert.is_false(left)
    end)
end)
