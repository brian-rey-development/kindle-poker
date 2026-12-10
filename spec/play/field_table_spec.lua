local field_table = require("poker/play/field_table")
local play_env = require("support/play_env")
local random_play = require("support/random_play")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local BIG = venues.get("world_championship")
local HANDS = 45

local function active_seats(run)
    local count = 0
    for _, entry in ipairs(run.session.seats) do
        if entry.status == "active" then count = count + 1 end
    end
    return count
end

local function sit_in(venue)
    local g = play_env.new_game(play_env.rich_backend(20 * venue.buy_in.min, venue.weekday))
    return assert(g:sit(venue.id, venue.buy_in.min)), g
end

describe("a tournament table with a field behind it", function()
    it("starts with the whole field and reports it to the screen", function()
        local run = sit_in(BIG)
        local status = run:describe().field
        assert.are.same({ entrants = 2000, remaining = 2000, paid = 300, in_the_money = false, final_table = false },
            status)
    end)

    it("keeps six players at the table while others wait, and the field only ever shrinks", function()
        local run = sit_in(BIG)
        local policy = play_env.policy(14, "mixed")
        local previous, busts = BIG.field, 0
        for _ = 1, HANDS do
            play_env.play_hand(run, policy)
            if run:is_over() or not run:next_hand() then break end
            local remaining = run.field.remaining
            assert.is_true(remaining <= previous)
            assert.is_true(remaining >= active_seats(run))
            assert.are.equal(BIG.seats, active_seats(run))
            busts = busts + previous - remaining
            previous = remaining
        end
        assert.is_true(busts > 0)
    end)

    it("seats new players with chips that come out of the pool of the field", function()
        local run = sit_in(BIG)
        local policy = play_env.policy(23, "mixed")
        for _ = 1, HANDS do
            play_env.play_hand(run, policy)
            if run:is_over() or not run:next_hand() then break end
        end
        local chips = 0
        for _, entry in ipairs(run.session.seats) do
            chips = chips + entry.stack
            assert.is_true(entry.status ~= "active" or entry.stack > 0)
        end
        assert.is_true(chips <= BIG.field * BIG.starting_stack)
    end)

    it("does not seat anyone when nobody is waiting, as at the final table", function()
        local run = sit_in(BIG)
        local final = { entrants = BIG.field, remaining = active_seats(run), out = {} }
        local after = field_table.refill({
            session = run.session, events = { { type = "seat_opened", seat = 2 } }, venue = BIG, field = final,
            seed = 1, hand_number = 1, career = run.game:career(),
        })
        assert.are.equal(run.session, after)
    end)

    it("ends with a placement among the whole field, and pays the prize for it", function()
        local run, g = sit_in(BIG)
        local policy = play_env.policy(5, "shove")
        while not run:is_over() do
            play_env.play_hand(run, policy)
            if not run:is_over() then assert(run:next_hand()) end
        end
        local last = g:close_table(run)
        assert.are.equal(BIG.field, last.players)
        assert.is_true(last.placement > BIG.seats and last.placement <= BIG.field)
    end)

    it("forfeits the entry when the player leaves before the end", function()
        local run, g = sit_in(BIG)
        local before = g:career().bankroll
        play_env.play_hand(run, play_env.policy(2, "mixed"))
        local last = g:close_table(run)
        assert.is_true(last.forfeited)
        assert.are.equal(0, last.chips)
        assert.are.equal(before, g:career().bankroll)
        assert.is_nil(g:career().seated)
    end)
end)
