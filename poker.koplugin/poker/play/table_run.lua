local actions = require("poker/core/engine/actions")
local budgets = require("poker/play/budgets")
local driver = require("poker/play/driver")
local field = require("poker/career/field")
local hand_review = require("poker/play/hand_review")
local kinds = require("poker/core/engine/kinds")
local reducer = require("poker/core/engine/reducer")
local session = require("poker/core/engine/session")
local settle = require("poker/play/settle")
local store = require("poker/play/store")
local table_close = require("poker/play/table_close")
local table_report = require("poker/play/table_report")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local table_run = {}

local HERO = session.HUMAN_SEAT
-- What a saved table keeps of a run, besides the venue and the session snapshot.
local PERSISTED = { "run_id", "seed", "bought_in", "reputation_at_sit", "hands", "pending", "result", "field" }

local Run = {}
Run.__index = Run

local function build(game, entry, current)
    local run = {
        game = game, venue = venues.get(entry.venue_id), session = current, hand = session.current_hand(current),
        budgets = budgets.of(game.deps), clock = game.deps.clock,
    }
    for _, key in ipairs(PERSISTED) do
        run[key] = entry[key]
    end
    return setmetatable(run, Run)
end

function Run:entry()
    local entry = { venue_id = self.venue.id, snapshot = session.snapshot(self.session) }
    for _, key in ipairs(PERSISTED) do
        entry[key] = self[key]
    end
    return entry
end

local function save(self, career_state, options)
    local ok, err = self.game:commit(career_state, self:entry(), options)
    self.unsaved = not ok
    return ok, err
end

function Run:flush(options)
    if not self.unsaved then
        return true
    end
    return save(self, nil, options)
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

function Run:advice()
    return table_report.advice(self)
end

function Run:describe()
    return table_report.describe(self)
end

-- Money first: the bankroll and the table are written together, before anything slow runs.
local function settle_hand(self)
    local outcome = settle.hand(self, self.game:career())
    self.session, self.field = outcome.session, outcome.field
    self.pending, self.hands = outcome.record, self.hands + 1
    self.result = outcome.result or self.result
    return save(self, outcome.career)
end

-- A bot move is only marked here and waits for the next hero action or for the Kindle to sleep, because the
-- time budget of a bot means a replay can differ from what the player saw.
-- A failed save returns nil and the error, with the events third because the table has already moved.
local function step(self, next_session, events)
    self.session = next_session
    self.hand = session.current_hand(next_session)
    if self:hand_finished() then
        local saved, err = settle_hand(self)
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
    local stepped, err = step(self, next_session, events)
    if not stepped then
        return nil, err, events
    end
    local saved, save_err = self:flush(store.UNSYNCED)
    if not saved then
        return nil, save_err, events
    end
    return stepped
end

function Run:advance()
    if not session.current_hand(self.session) then
        return {}
    end
    local flushed, flush_err = self:flush(store.UNSYNCED)
    local next_session, events = driver.advance(self.session, { clock = self.clock, budget_ms = self.budgets.bot_ms })
    local stepped, err = step(self, next_session, events)
    if not (flushed and stepped) then
        return nil, flush_err or err, events
    end
    return events
end

-- Review and history come after the money is safe, so a slow review never delays the table.
function Run:annotate(with_review)
    if hand_review.file(self, with_review) then
        self.pending = nil
    end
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
    -- Blinds can put a player all in, so a hand may be over as soon as it is dealt.
    if self:hand_finished() then
        settle_hand(self)
    else
        save(self, nil, store.UNSYNCED)
    end
    return events
end

function Run:close()
    return table_close.run(self)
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
    local run = build(game, {
        run_id = args.run_id, venue_id = args.venue.id, seed = args.seed, bought_in = args.bought_in, hands = 0,
        reputation_at_sit = args.reputation_at_sit,
        field = kinds.is_tournament(args.venue) and field.new(args.venue) or nil,
    }, started)
    run.hand = hand
    return run
end

function table_run.restore(game, entry, current)
    local run = build(game, entry, current)
    if run.hand and reducer.is_over(run.hand) then
        settle_hand(run)
    end
    if not run.hand and not run:is_over() then
        run:next_hand()
    end
    return run
end

return table_run
