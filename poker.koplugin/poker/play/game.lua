local academy_record = require("poker/play/academy_record")
local hall_module = require("poker/play/hall")
local hand_history = require("poker/play/hand_history")
local ledger_module = require("poker/play/ledger")
local lifecycle_module = require("poker/play/lifecycle")
local recovery = require("poker/play/recovery")
local seating_module = require("poker/play/seating")
local settings_module = require("poker/play/settings")
local store_module = require("poker/play/store")

local game = {}

-- The screens talk to one Game. Each call goes to the piece that owns it, as { game call = piece call }.
local FORWARDS = {
    ledger = {
        commit = "commit", pay_copy = "pay_copy", career = "career", last_session = "last_session",
        recovered_from_damage = "was_damaged",
    },
    lifecycle = {
        summary = "summary", stake = "stake", is_over = "is_over", rest = "rest", accept_stake = "accept_stake",
        decline_stake = "decline_stake", new_career = "new_career",
    },
    seating = { sit = "sit", resume = "resume", resume_info = "resume_info", close_table = "close_table" },
    history = {
        append_history = "append", records = "records", release_history = "release", session_records = "of_run",
        record = "find", observed = "observed", is_bookmarked = "is_bookmarked",
        toggle_bookmark = "toggle_bookmark",
    },
    hall = { hall_entries = "entries" },
    academy = { academy_progress = "progress", save_academy = "save" },
    settings = { preferences = "copy_preferences", set_preference = "set_preference" },
}

local Game = {}

-- The screens read save_error as a field to warn that the last save failed.
function Game:__index(key)
    if key == "save_error" then
        return self.ledger.save_error
    end
    return Game[key]
end

for piece, calls in pairs(FORWARDS) do
    for name, target in pairs(calls) do
        Game[name] = function(self, ...)
            local owner = self[piece]
            return owner[target](owner, ...)
        end
    end
end

function game.new(deps)
    assert(deps.clock, "game.new needs deps.clock")
    local store = store_module.new(deps.storage)
    local settings = settings_module.new(store)
    local ledger = ledger_module.new(store, settings, deps.seed)
    settings:settle_language(ledger:career())
    local history, hall = hand_history.new(store, deps.storage), hall_module.new(store)
    local lifecycle = lifecycle_module.new(ledger, hall, history)
    local self = setmetatable({
        deps = deps, settings = settings, ledger = ledger, history = history, hall = hall, lifecycle = lifecycle,
        academy = academy_record.new(store, settings),
    }, Game)
    self.seating = seating_module.new(self, ledger, lifecycle)
    recovery.run(ledger, lifecycle, history)
    return self
end

return game
