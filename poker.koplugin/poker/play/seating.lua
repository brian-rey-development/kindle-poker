local career = require("poker/career/career")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local session_result = require("poker/play/session_result")
local table_run = require("poker/play/table_run")
local tables = require("poker/career/tables")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local seating = {}

local SEED_MIX = 31
local RUN_STEP = 7919

local Seating = {}
Seating.__index = Seating

function seating.new(game, ledger, lifecycle)
    return setmetatable({ game = game, ledger = ledger, lifecycle = lifecycle }, Seating)
end

local function start_run(self, sat, venue, run_id)
    local seed = sat.seed * SEED_MIX + run_id * RUN_STEP
    local mode, roster = tables.build(sat, venue.id, rng.derive(seed, "table"))
    if not mode then
        return nil, roster
    end
    return table_run.start(self.game, {
        venue = venue, mode = mode, roster = roster, seed = seed, run_id = run_id, bought_in = sat.seated.buy_in,
        reputation_at_sit = sat.reputation,
    })
end

local function open_table(self, venue, amount)
    local sat, err = career.sit(self.ledger:career(), venue.id, amount)
    if not sat then
        return nil, err
    end
    local run_id = self.ledger:next_run_id()
    local run, run_err = start_run(self, sat, venue, run_id)
    if not run then
        return nil, run_err
    end
    local saved, save_err = self.ledger:persist({ career = sat, runs = run_id, table = run:entry() })
    if not saved then
        return nil, save_err
    end
    return run
end

function Seating:sit(venue_id, amount)
    local venue = venues.get(venue_id)
    if self.ledger:table_entry() then
        return util.fail("table_open")
    end
    if not venue then
        return util.fail("unknown_venue", venue_id)
    end
    return open_table(self, venue, amount)
end

function Seating:resume_info()
    local entry = self.ledger:table_entry()
    if not entry then
        return nil
    end
    local venue, seated = venues.get(entry.venue_id), self.ledger:career().seated
    return {
        venue_id = venue.id, venue_name = venue.name, chips = seated and seated.chips or 0,
        hand_number = entry.snapshot.hand_number,
    }
end

local function restored_run(self, entry)
    local current = session.restore(entry.snapshot)
    return current and table_run.restore(self.game, entry, current)
end

function Seating:resume()
    local entry = self.ledger:table_entry()
    if not entry then
        return util.fail("no_table")
    end
    local ok, run = pcall(restored_run, self, entry)
    if not (ok and run) then
        self.lifecycle:refund()
        return util.fail("table_lost")
    end
    if run:is_over() then
        self:close_table(run)
        return util.fail("session_over")
    end
    return run
end

function Seating:close_table(run)
    local result = run:close()
    local left = career.leave(self.ledger:career(), run.venue.id, result.chips, result.hands)
    local last = session_result.of_run(run, result, left)
    local saved, err = self.lifecycle:settle((career.pass_day(left)), last)
    if not saved then
        return nil, err
    end
    return last
end

return seating
