local actions = require("poker/core/engine/actions")
local ai_budget = require("poker/ai/budget")
local analyze = require("poker/coach/analyze")
local career_record = require("poker/career/record")
local driver = require("poker/play/driver")
local field = require("poker/career/field")
local field_table = require("poker/play/field_table")
local hand_record = require("poker/stats/hand_record")
local kinds = require("poker/core/engine/kinds")
local reducer = require("poker/core/engine/reducer")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local tables = require("poker/career/tables")
local util = require("poker/core/util")
local venues = require("poker/career/venues")
local view = require("poker/core/engine/view")

local table_run = {}

local HERO = session.HUMAN_SEAT
local FOLD = { type = "fold" }
local UNSYNCED = { sync = false }
local MAX_PLAY_OUT_STEPS = 200
local DEFAULT_BUDGETS = { bot_ms = ai_budget.THINK_MS, advise_ms = 150, review_ms = 100 }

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
        reputation_at_sit = entry.reputation_at_sit,
        hands = entry.hands,
        pending = entry.pending,
        result = entry.result,
        field = entry.field,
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
        reputation_at_sit = self.reputation_at_sit,
        hands = self.hands,
        pending = self.pending,
        result = self.result,
        field = self.field,
        snapshot = session.snapshot(self.session),
    }
end

function Run:save(career_state, options)
    local ok, err = self.game:commit(career_state, self:entry(), options)
    if ok then self.unsaved = false end
    return ok, err
end

function Run:flush(options)
    if not self.unsaved then
        return true
    end
    return self:save(nil, options)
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
    local level = kinds.is_tournament(self.venue) and self.session.level or nil
    return { roster = roster, level = level, field = self.field and field.status(self.field, self.venue) }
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
    local info, stack = tables.replace_busted(self.game:career(), current, self.venue.id, generator)
    if not info then
        return current
    end
    return (session.seat(current, info, stack))
end

local function refill_cash(self, current, events)
    for _, event in ipairs(events) do
        if event.type == "seat_opened" then
            current = refill_seat(self, current, event)
        end
    end
    return current
end

local function finish_hand(self)
    if not self.field then
        return session.finish_hand(self.session, self.hand)
    end
    local finished, events, next_field = field_table.finish({
        session = self.session, hand = self.hand, venue = self.venue, field = self.field, seed = self.seed,
    })
    self.field = next_field
    return finished, events
end

local function refill(self, current, events)
    if not self.field then
        return refill_cash(self, current, events)
    end
    return field_table.refill({
        session = current, events = events, venue = self.venue, field = self.field, seed = self.seed,
        hand_number = self.hand.hand_number, career = self.game:career(),
    })
end

local function event_of(events, kind)
    for _, event in ipairs(events) do
        if event.type == kind then
            return event
        end
    end
end

local function result_of(session_events, career_events)
    local over, paid = event_of(session_events, "game_over"), event_of(career_events, "tournament_result")
    if not over then
        return nil
    end
    return {
        placement = over.placement, prize = paid and paid.prize or 0, backer_share = paid and paid.backer_share,
        backer = paid and paid.backer,
    }
end

-- Money first: the bankroll and the table are written together, before anything slow runs.
function Run:settle()
    local roster = roster_of(self.session)
    local finished, events = finish_hand(self)
    local record = hand_record.build(self.game:career().hands + 1, self.hand, self.venue.kind, roster, {
        venue_id = self.venue.id, day = self.game:career().day, run_id = self.run_id, hero_seat = HERO,
    })
    local updated, career_events = career_record.apply(self.game:career(), record, events)
    self.session = refill(self, finished, events)
    self.pending, self.hands = record, self.hands + 1
    self.result = result_of(events, career_events) or self.result
    return self:save(updated)
end

-- A bot move is only marked here and waits for the next hero action or for the Kindle to sleep, because the
-- time budget of a bot means a replay can differ from what the player saw.
-- A failed save returns nil and the error, with the events third because the table has already moved.
function Run:step(next_session, events)
    self.session = next_session
    self.hand = session.current_hand(next_session)
    if self:hand_finished() then
        local saved, err = self:settle()
        if not saved then
            return nil, err, events
        end
    elseif #events > 0 then
        self.unsaved = true
    end
    return events
end

-- The hero action is written at once, before the screen shows what follows, so a kill cannot let the player
-- decide again. It skips the fsync: a killed process keeps the write and only a power cut can lose it.
function Run:human_act(action)
    local next_session, events = driver.human_act(self.session, action)
    if not next_session then
        return nil, events
    end
    local stepped, err = self:step(next_session, events)
    if not stepped then
        return nil, err, events
    end
    local saved, save_err = self:flush(UNSYNCED)
    if not saved then
        return nil, save_err, events
    end
    return stepped
end

function Run:advance()
    if not session.current_hand(self.session) then
        return {}
    end
    local flushed, flush_err = self:flush(UNSYNCED)
    local next_session, events = driver.advance(self.session, { clock = self.clock, budget_ms = self.budgets.bot_ms })
    local stepped, err = self:step(next_session, events)
    if not (flushed and stepped) then
        return nil, flush_err or err, events
    end
    return events
end

-- Review and history come after the money is safe, so a slow review never delays the table.
function Run:annotate(with_review)
    local record = self.pending
    if not record then
        return
    end
    local review
    if with_review and self.game:preferences().coach then
        local generator = rng.derive(self.seed + record.hand_number, "review")
        local ok, result = pcall(analyze.review, record, HERO, generator, self.clock, self.budgets.review_ms)
        review = ok and result or nil
    end
    if not self.game:append_history(hand_record.with_review(record, review)) then
        return
    end
    self.pending = nil
end

function Run:next_hand()
    self:annotate(true)
    if self:is_over() then
        return util.fail("session_over")
    end
    local started, hand, events = session.start_hand(self.session)
    if not started then
        return nil, hand
    end
    self.session, self.hand = started, hand
    self:save(nil, UNSYNCED)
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
        prize = self.result and self.result.prize or 0,
        backer_share = self.result and self.result.backer_share,
        backer = self.result and self.result.backer,
        players = self.field and self.field.entrants or self.session.mode.seats,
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
        reputation_at_sit = args.reputation_at_sit,
        snapshot = session.snapshot(started),
        field = kinds.is_tournament(args.venue) and field.new(args.venue) or nil,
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
