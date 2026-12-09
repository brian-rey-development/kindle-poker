local actions = require("poker/core/engine/actions")
local analyze = require("poker/coach/analyze")
local career = require("poker/career/career")
local driver = require("poker/play/driver")
local hand_record = require("poker/stats/hand_record")
local reducer = require("poker/core/engine/reducer")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local venues = require("poker/career/venues")
local view = require("poker/core/engine/view")

local table_run = {}

local HERO = 1
local FOLD = { type = "fold" }
local MAX_PLAY_OUT_STEPS = 200
local DEFAULT_BUDGETS = { bot_ms = 25, advise_ms = 150, review_ms = 100 }

local Run = {}
Run.__index = Run

local function budgets_of(game)
    local out = {}
    for key, default in pairs(DEFAULT_BUDGETS) do
        out[key] = game.deps.budgets and game.deps.budgets[key] or default
    end
    return out
end

local function build(game, entry, current)
    return setmetatable({
        game = game,
        venue = venues.get(entry.venue_id),
        run_id = entry.run_id,
        seed = entry.seed,
        bought_in = entry.bought_in,
        hands = entry.hands,
        pending = entry.pending,
        result = entry.result,
        session = current,
        hand = session.current_hand(current),
        budgets = budgets_of(game),
        clock = game.deps.clock,
    }, Run)
end

function Run:entry()
    return {
        run_id = self.run_id,
        venue_id = self.venue.id,
        seed = self.seed,
        bought_in = self.bought_in,
        hands = self.hands,
        pending = self.pending,
        result = self.result,
        snapshot = session.snapshot(self.session),
    }
end

function Run:save(career_state)
    return self.game:commit(career_state, self:entry())
end

function Run:is_over()
    return self.session.over == true
end

function Run:hero_turn()
    return self.hand ~= nil and self.hand.to_act == HERO
end

function Run:hand_finished()
    return self.hand ~= nil and reducer.is_over(self.hand)
end

function Run:legal()
    return self:hero_turn() and actions.legal(self.hand) or nil
end

-- The coach reads the table like the player does, so its view has no roster and no hidden profile.
function Run:advice()
    if not self:hero_turn() then
        return nil
    end
    local label = "advice:" .. self.hand.hand_number .. ":" .. #self.hand.log
    return (analyze.advise(view.for_seat(self.hand, HERO), rng.derive(self.seed, label), self.clock,
        self.budgets.advise_ms))
end

function Run:describe()
    local roster = {}
    for _, entry in ipairs(self.session.seats) do
        if entry.info then
            roster[#roster + 1] = { seat = entry.seat, name = entry.info.name }
        end
    end
    local level = self.venue.kind == "tournament" and self.session.level or nil
    return { roster = roster, level = level }
end

local function roster_of(current)
    local roster = {}
    for _, entry in ipairs(current.seats) do
        if entry.info then
            roster[#roster + 1] = entry.info
        end
    end
    return roster
end

local function refill_seat(self, current, seat_event)
    local generator = rng.derive(self.seed + self.hand.hand_number, "seat" .. seat_event.seat)
    local info, stack = career.replace_busted(self.game:career(), current, self.venue.id, generator)
    if not info then
        return current
    end
    return (session.seat(current, info, stack))
end

local function refill(self, current, events)
    for _, event in ipairs(events) do
        if event.type == "seat_opened" then
            current = refill_seat(self, current, event)
        end
    end
    return current
end

local function game_over_of(events)
    for _, event in ipairs(events) do
        if event.type == "game_over" then
            return { placement = event.placement }
        end
    end
end

-- Money first: the bankroll and the table are written together, before anything slow runs.
function Run:settle()
    local roster = roster_of(self.session)
    local finished, events = session.finish_hand(self.session, self.hand)
    local record = hand_record.build(self.game:career().hands + 1, self.hand, self.venue.kind, roster)
    local updated = career.record_hand(self.game:career(), record, events)
    self.session = refill(self, finished, events)
    self.pending, self.hands = record, self.hands + 1
    self.result = game_over_of(events) or self.result
    return self:save(updated)
end

function Run:step(next_session, events)
    self.session = next_session
    self.hand = session.current_hand(next_session)
    if self:hand_finished() then
        self:settle()
    else
        self:save()
    end
    return events
end

function Run:human_act(action)
    local next_session, events = driver.human_act(self.session, action)
    if not next_session then
        return nil, events
    end
    return self:step(next_session, events)
end

function Run:advance()
    if not session.current_hand(self.session) then
        return {}
    end
    local next_session, events = driver.advance(self.session, { clock = self.clock, budget_ms = self.budgets.bot_ms })
    return self:step(next_session, events)
end

-- Review and history come after the money is safe, so a slow review never delays the table.
function Run:annotate(with_review)
    local record = self.pending
    if not record then
        return
    end
    local review
    if with_review then
        local generator = rng.derive(self.seed + record.hand_number, "review")
        local ok, result = pcall(analyze.review, record, HERO, generator, self.clock, self.budgets.review_ms)
        review = ok and result or nil
    end
    self.game:append_history(hand_record.with_review(record, review))
    self.pending = nil
    self:save()
end

function Run:next_hand()
    self:annotate(true)
    if self:is_over() then
        return nil, { code = "session_over" }
    end
    local started, hand, events = session.start_hand(self.session)
    if not started then
        return nil, hand
    end
    self.session, self.hand = started, hand
    self:save()
    return events
end

local function play_out(self)
    for _ = 1, MAX_PLAY_OUT_STEPS do
        if not self.hand or reducer.is_over(self.hand) then
            return
        end
        if self:hero_turn() then
            self:human_act(FOLD)
        else
            self:advance()
        end
    end
end

-- Leaving with a hand running folds it, so no chip is ever left in limbo.
function Run:close()
    if self.hand and not self:hand_finished() then
        play_out(self)
    end
    self:annotate(false)
    local entry = self.session.seats[HERO]
    return {
        chips = entry.status == "active" and entry.stack or 0,
        hands = self.hands,
        placement = self.result and self.result.placement,
        players = self.session.mode.seats,
    }
end

function table_run.start(game, args)
    local current, err = session.new(args.mode, args.roster, args.seed)
    if not current then
        return nil, err
    end
    local started, hand = session.start_hand(current)
    if not started then
        return nil, hand
    end
    local entry = {
        run_id = args.run_id, venue_id = args.venue.id, seed = args.seed, bought_in = args.bought_in, hands = 0,
        snapshot = session.snapshot(started),
    }
    local run = build(game, entry, started)
    run.hand = hand
    return run
end

function table_run.restore(game, entry, current)
    local run = build(game, entry, current)
    if run.hand and reducer.is_over(run.hand) then
        run:settle()
    end
    if not run.hand and not run:is_over() then
        run:next_hand()
    end
    return run
end

return table_run
