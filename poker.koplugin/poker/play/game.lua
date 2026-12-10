local career = require("poker/career/career")
local history_store = require("poker/play/history_store")
local stats_summary = require("poker/stats/summary")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local store_module = require("poker/play/store")
local table_run = require("poker/play/table_run")
local venues = require("poker/career/venues")

local game = {}

local SEED_MIX = 31
local RUN_STEP = 7919
local CLEAR = {}

local Game = {}
Game.__index = Game

local function copy_map(map)
    local out = {}
    for key, value in pairs(map) do
        out[key] = value
    end
    return out
end

local function set_of(list)
    local out = {}
    for _, item in ipairs(list) do
        out[item] = true
    end
    return out
end

local function list_of(set)
    local out = {}
    for item in pairs(set) do
        out[#out + 1] = item
    end
    return out
end

-- The change is made on a copy, so memory only moves once the file has.
local function with_settings(self, change)
    local next_settings = {
        preferences = copy_map(self.settings.preferences), drills = copy_map(self.settings.drills),
        careers_started = self.settings.careers_started,
    }
    change(next_settings)
    local saved, err = self.store:save_settings(next_settings)
    if not saved then
        return nil, err
    end
    -- The training screen keeps a reference to the drill progress, so that table is updated in place.
    local drills = self.settings.drills
    for kind, progress in pairs(next_settings.drills) do
        drills[kind] = progress
    end
    next_settings.drills = drills
    self.settings = next_settings
    return true
end

-- Seed, time and a saved counter keep two careers from ever sharing an id in the hall of fame.
local function career_stamp(self)
    local started = self.settings.careers_started + 1
    local saved, err = with_settings(self, function(settings) settings.careers_started = started end)
    if not saved then
        return nil, err
    end
    return os.time() .. "-" .. started
end

local function fresh_doc(self)
    local stamp, err = career_stamp(self)
    if not stamp then
        return nil, err
    end
    return { career = career.new(self.deps.seed(), stamp), runs = 0 }
end

function game.new(deps)
    local self = setmetatable({ deps = deps, store = store_module.new(deps.storage) }, Game)
    self.settings = self.store:load_settings()
    local doc, damaged = self.store:load_career()
    if not doc then
        local err
        doc, err = fresh_doc(self)
        if not doc then
            return nil, err
        end
    end
    self.doc, self.damaged = doc, damaged
    self:settle_language()
    self.history = history_store.new(deps.storage)
    self.hall = self.store:load_hall()
    self.bookmarks = set_of(self.store:load_bookmarks())
    self:recover()
    return self
end

function Game:settle_language()
    local language = store_module.migrated_language(self.settings, self.doc.career)
    if not language then
        return
    end
    with_settings(self, function(settings) settings.preferences.language = language end)
end

function Game:recovered_from_damage()
    return self.damaged
end

function Game:update(changes)
    local doc = copy_map(self.doc)
    for key, value in pairs(changes) do
        if value == CLEAR then
            doc[key] = nil
        else
            doc[key] = value
        end
    end
    self.doc = doc
    local ok, err = self.store:save_career(doc)
    self.save_error = not ok and err or nil
    return ok, err
end

function Game:persist(changes)
    local previous = self.doc
    local ok, err = self:update(changes)
    if not ok then
        self.doc = previous
        return nil, err
    end
    return true
end

function Game:commit(career_state, entry)
    return self:update({ career = career_state or self.doc.career, table = entry })
end

function Game:career()
    return self.doc.career
end

function Game:day()
    return self.doc.career.day
end

function Game:summary()
    local current = self.doc.career
    local out = career.summary(current)
    out.busted_by, out.days = copy_map(current.busted_by), current.day
    return out
end

function Game:archive()
    local summary = self:summary()
    for _, entry in ipairs(self.hall) do
        if entry.id == summary.id then
            return
        end
    end
    self.hall = career.hall_add(self.hall, summary)
    self.store:save_hall(self.hall)
end

local function settle_over(self, current, last_session)
    local checked, over = career.check_over(current)
    local ok, err = self:persist({
        career = checked, table = CLEAR, last_session = last_session or self.doc.last_session,
    })
    if ok and over then
        self:archive()
    end
    return ok, err
end

-- Chips that cannot go back to a table go back to the bankroll, so a damaged file never costs money.
function Game:refund()
    return settle_over(self, career.refund(self.doc.career))
end

function Game:recover()
    local seated, entry = self.doc.career.seated, self.doc.table
    if seated and (not entry or entry.venue_id ~= seated.venue_id) then
        self:refund()
    elseif entry and not seated then
        self:update({ table = CLEAR })
    end
    if self.doc.career.over then
        self:archive()
    end
end

local function table_seed(career_state, run_id)
    return career_state.seed * SEED_MIX + run_id * RUN_STEP
end

function Game:open_table(venue, amount)
    local sat, err = career.sit(self.doc.career, venue.id, amount)
    if not sat then
        return nil, err
    end
    local run_id = self.doc.runs + 1
    local seed = table_seed(sat, run_id)
    local mode, roster = career.build_table(sat, venue.id, rng.derive(seed, "table"))
    if not mode then
        return nil, roster
    end
    local run, run_err = table_run.start(self, {
        venue = venue, mode = mode, roster = roster, seed = seed, run_id = run_id, bought_in = sat.seated.buy_in,
        reputation_at_sit = sat.reputation,
    })
    if not run then
        return nil, run_err
    end
    local saved, save_err = self:persist({ career = sat, runs = run_id, table = run:entry() })
    if not saved then
        return nil, save_err
    end
    return run
end

function Game:sit(venue_id, amount)
    local venue = venues.get(venue_id)
    if self.doc.table then
        return nil, { code = "table_open" }
    end
    if not venue then
        return nil, { code = "unknown_venue", detail = venue_id }
    end
    return self:open_table(venue, amount)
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
        return nil, { code = "no_table" }
    end
    local ok, run = pcall(restored_run, self, entry)
    if not (ok and run) then
        self:refund()
        return nil, { code = "table_lost" }
    end
    if run:is_over() then
        self:close_table(run)
        return nil, { code = "session_over" }
    end
    return run
end

function Game:close_table(run)
    local result = run:close()
    local left = career.leave(self.doc.career, run.venue.id, result.chips, result.hands)
    local last = {
        venue_id = run.venue.id, run_id = run.run_id, bought_in = run.bought_in,
        hands = result.hands, placement = result.placement, players = result.players,
        backer_share = result.backer_share, backer = result.backer,
        chips = run.venue.kind == "tournament" and result.prize or result.chips,
        forfeited = run.venue.kind == "tournament" and result.placement == nil,
        reputation_gain = left.reputation - (run.reputation_at_sit or left.reputation),
    }
    local ok, err = settle_over(self, (career.pass_day(left)), last)
    if not ok then
        return nil, err
    end
    return last
end

function Game:rest()
    return self:persist({ career = career.rest(self.doc.career) })
end

function Game:stake()
    return self.doc.career.stake
end

function Game:accept_stake()
    return self:persist({ career = career.accept_stake(self.doc.career) })
end

function Game:decline_stake()
    local ended, over = career.decline_stake(self.doc.career)
    local ok, err = self:persist({ career = ended })
    if ok and over then
        self:archive()
    end
    return ok, err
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
    self.history:reset()
    self.bookmarks = {}
    self.store:save_bookmarks({})
    self.doc, self.damaged = doc, false
    return self.store:save_career(self.doc)
end

function Game:append_history(record)
    return self.history:append(record)
end

function Game:records()
    local out, records = {}, self.history:records()
    for index = #records, 1, -1 do
        out[#out + 1] = records[index]
    end
    return out
end

-- Newest first, like `records`.
function Game:session_records(run_id)
    return self.history:recent(run_id)
end

function Game:record(id)
    return self.history:find(id)
end

function Game:is_bookmarked(id)
    return self.bookmarks[id] == true
end

-- A failed save leaves the bookmarks as they were.
function Game:toggle_bookmark(id)
    local next_set = set_of(list_of(self.bookmarks))
    next_set[id] = (not next_set[id]) or nil
    local saved, err = self.store:save_bookmarks(list_of(next_set))
    if not saved then
        return nil, err
    end
    self.bookmarks = next_set
    return next_set[id] == true
end

function Game:observed(character_id)
    return stats_summary.observed(self.history:records(), character_id)
end

function Game:hall_entries()
    return self.hall
end

function Game:preferences()
    return copy_map(self.settings.preferences)
end

function Game:set_preference(key, value)
    if not store_module.valid_preference(key, value) then
        return nil, { code = "unknown_preference", detail = key }
    end
    return with_settings(self, function(settings) settings.preferences[key] = value end)
end

function Game:drill_progress()
    return self.settings.drills
end

function Game:note_drill(kind, correct)
    return with_settings(self, function(settings)
        local progress = settings.drills[kind] or { done = 0, correct = 0 }
        settings.drills[kind] = { done = progress.done + 1, correct = progress.correct + (correct and 1 or 0) }
    end)
end

return game
