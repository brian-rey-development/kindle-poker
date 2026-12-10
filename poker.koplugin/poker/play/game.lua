local career = require("poker/career/career")
local hall = require("poker/play/hall")
local hand_history = require("poker/play/hand_history")
local kinds = require("poker/core/engine/kinds")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local settings = require("poker/play/settings")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local store_module = require("poker/play/store")
local table_run = require("poker/play/table_run")
local tables = require("poker/career/tables")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local game = {}

local SEED_MIX = 31
local RUN_STEP = 7919

local Game = {}
Game.__index = Game

-- Memory moves first and stays put when the file does not follow, so a play session can go on and warn.
local function write(self, changes, options)
    self.doc = util.update(self.doc, changes)
    local saved, err = self.store:save_career(self.doc, options)
    self.save_error = not saved and err or nil
    if not saved then
        return nil, err
    end
    return true
end

-- Memory moves only once the file has.
local function persist(self, changes)
    local previous = self.doc
    local saved, err = write(self, changes)
    if not saved then
        self.doc = previous
        return nil, err
    end
    return true
end

local function fresh_doc(self)
    local stamp, err = self.settings:next_career_stamp()
    if not stamp then
        return nil, err
    end
    return { career = state.new(self.deps.seed(), stamp), runs = 0 }
end

local function archive(self)
    self.hall:add(career.summary(self.doc.career))
end

-- Storage that cannot be written must not stop a first launch, so the player gets a career in memory and a warning.
local function startup_doc(self)
    local fresh, err = fresh_doc(self)
    if fresh then
        return fresh
    end
    self.save_error = err
    return { career = state.new(self.deps.seed(), self.settings:unsaved_career_stamp()), runs = 0 }
end

local function load_doc(self)
    local doc, damaged = self.store:load_career()
    return doc or startup_doc(self), damaged
end

function game.new(deps)
    assert(deps.clock, "game.new needs deps.clock")
    local store = store_module.new(deps.storage)
    local self = setmetatable({ deps = deps, store = store, settings = settings.new(store) }, Game)
    local doc, damaged = load_doc(self)
    self.doc, self.damaged = doc, damaged
    self.settings:settle_language(doc.career)
    self.history, self.hall = hand_history.new(store, deps.storage), hall.new(store)
    self:recover()
    return self
end

function Game:recovered_from_damage()
    return self.damaged
end

function Game:commit(career_state, entry, options)
    return write(self, { career = career_state or self.doc.career, table = entry }, options)
end

function Game:career()
    return self.doc.career
end

function Game:day()
    return self.doc.career.day
end

function Game:summary()
    return career.summary(self.doc.career)
end

local function persist_archiving(self, changes, over)
    local saved, err = persist(self, changes)
    if saved and over then
        archive(self)
    end
    return saved, err
end

local function settle_over(self, current, last_session)
    local checked, over = career.check_over(current)
    return persist_archiving(self, {
        career = checked, table = util.CLEAR, last_session = last_session or self.doc.last_session,
    }, over)
end

-- Chips that cannot go back to a table go back to the bankroll, so a damaged file never costs money.
function Game:refund()
    return settle_over(self, career.refund(self.doc.career))
end

local function session_result(run, result, left)
    local tournament = kinds.is_tournament(run.venue)
    return {
        venue_id = run.venue.id, run_id = run.run_id, bought_in = run.bought_in,
        hands = result.hands, placement = result.placement, players = result.players,
        backer_share = result.backer_share, backer = result.backer,
        chips = tournament and result.prize or result.chips,
        forfeited = tournament and result.placement == nil,
        reputation_gain = left.reputation - (run.reputation_at_sit or left.reputation),
    }
end

-- A table that was paid but never closed still owes the player the end of the career, the result of the
-- last hand and the history of that hand.
local function close_paid_table(self, entry)
    if entry.pending then
        self.history:append(entry.pending)
    end
    local last
    if entry.result then
        local ran = { venue = venues.get(entry.venue_id), run_id = entry.run_id, bought_in = entry.bought_in,
            reputation_at_sit = entry.reputation_at_sit }
        last = session_result(ran, {
            hands = entry.hands, placement = entry.result.placement, players = entry.field and entry.field.entrants,
            prize = entry.result.prize, backer_share = entry.result.backer_share, backer = entry.result.backer,
        }, self.doc.career)
    end
    return settle_over(self, (career.pass_day(self.doc.career)), last)
end

function Game:recover()
    local seated, entry = self.doc.career.seated, self.doc.table
    if seated and (not entry or entry.venue_id ~= seated.venue_id) then
        self:refund()
    elseif entry and not seated then
        close_paid_table(self, entry)
    end
    if self.doc.career.over then
        archive(self)
    end
end

local function start_run(self, sat, venue, run_id)
    local seed = sat.seed * SEED_MIX + run_id * RUN_STEP
    local mode, roster = tables.build(sat, venue.id, rng.derive(seed, "table"))
    if not mode then
        return nil, roster
    end
    return table_run.start(self, {
        venue = venue, mode = mode, roster = roster, seed = seed, run_id = run_id, bought_in = sat.seated.buy_in,
        reputation_at_sit = sat.reputation,
    })
end

local function open_table(self, venue, amount)
    local sat, err = career.sit(self.doc.career, venue.id, amount)
    if not sat then
        return nil, err
    end
    local run_id = self.doc.runs + 1
    local run, run_err = start_run(self, sat, venue, run_id)
    if not run then
        return nil, run_err
    end
    local saved, save_err = persist(self, { career = sat, runs = run_id, table = run:entry() })
    if not saved then
        return nil, save_err
    end
    return run
end

function Game:sit(venue_id, amount)
    local venue = venues.get(venue_id)
    if self.doc.table then
        return util.fail("table_open")
    end
    if not venue then
        return util.fail("unknown_venue", venue_id)
    end
    return open_table(self, venue, amount)
end

function Game:resume_info()
    local entry = self.doc.table
    if not entry then
        return nil
    end
    local venue, seated = venues.get(entry.venue_id), self.doc.career.seated
    return {
        venue_id = venue.id, venue_name = venue.name, chips = seated and seated.chips or 0,
        hand_number = entry.snapshot.hand_number,
    }
end

local function restored_run(self, entry)
    local current = session.restore(entry.snapshot)
    return current and table_run.restore(self, entry, current)
end

function Game:resume()
    local entry = self.doc.table
    if not entry then
        return util.fail("no_table")
    end
    local ok, run = pcall(restored_run, self, entry)
    if not (ok and run) then
        self:refund()
        return util.fail("table_lost")
    end
    if run:is_over() then
        self:close_table(run)
        return util.fail("session_over")
    end
    return run
end

function Game:close_table(run)
    local result = run:close()
    local left = career.leave(self.doc.career, run.venue.id, result.chips, result.hands)
    local last = session_result(run, result, left)
    local saved, err = settle_over(self, (career.pass_day(left)), last)
    if not saved then
        return nil, err
    end
    return last
end

function Game:rest()
    return persist(self, { career = career.rest(self.doc.career) })
end

function Game:stake()
    return self.doc.career.stake
end

function Game:accept_stake()
    return persist(self, { career = staking.accept(self.doc.career) })
end

function Game:decline_stake()
    local ended, over = career.decline_stake(self.doc.career)
    return persist_archiving(self, { career = ended }, over)
end

function Game:last_session()
    return self.doc.last_session
end

function Game:is_over()
    return self.doc.career.over
end

function Game:new_career()
    local doc, err = fresh_doc(self)
    if not doc then
        return nil, err
    end
    local saved, save_err = self.store:save_career(doc)
    if not saved then
        return nil, save_err
    end
    self.history:reset()
    self.doc, self.damaged = doc, false
    return true
end

function Game:append_history(record)
    return self.history:append(record)
end

function Game:records()
    return self.history:records()
end

function Game:recent_records(limit)
    return self.history:recent(limit)
end

function Game:release_history()
    self.history:release()
end

function Game:session_records(run_id)
    return self.history:of_run(run_id)
end

function Game:record(id)
    return self.history:find(id)
end

function Game:observed(character_id)
    return self.history:observed(character_id)
end

function Game:is_bookmarked(id)
    return self.history:is_bookmarked(id)
end

function Game:toggle_bookmark(id)
    return self.history:toggle_bookmark(id)
end

function Game:hall_entries()
    return self.hall.entries
end

function Game:preferences()
    return self.settings:copy_preferences()
end

function Game:set_preference(key, value)
    return self.settings:set_preference(key, value)
end

function Game:drill_progress()
    return self.settings.drills
end

function Game:note_drill(kind, correct)
    return self.settings:note_drill(kind, correct)
end

return game
