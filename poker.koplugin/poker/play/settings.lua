local documents = require("poker/play/documents")
local util = require("poker/core/util")

local settings = {}

local Settings = {}
Settings.__index = Settings

function settings.new(store)
    local loaded = store:load_settings()
    return setmetatable({
        store = store, preferences = loaded.preferences, drills = loaded.drills,
        careers_started = loaded.careers_started, language_unset = loaded.language_unset,
    }, Settings)
end

-- The training screen keeps a reference to the drill progress, so that table is updated in place.
local function adopt(self, changed)
    for kind, progress in pairs(changed.drills) do
        self.drills[kind] = progress
    end
    self.preferences, self.careers_started = changed.preferences, changed.careers_started
end

-- The change is made on a copy, so memory only moves once the file has.
local function change(self, edit)
    local changed = {
        preferences = util.copy(self.preferences), drills = util.copy(self.drills),
        careers_started = self.careers_started,
    }
    edit(changed)
    local saved, err = self.store:save_settings(changed)
    if not saved then
        return nil, err
    end
    adopt(self, changed)
    return true
end

function Settings:copy_preferences()
    return util.copy(self.preferences)
end

function Settings:drill_progress()
    return self.drills
end

function Settings:set_preference(key, value)
    if not documents.valid_preference(key, value) then
        return util.fail("unknown_preference", key)
    end
    return change(self, function(changed) changed.preferences[key] = value end)
end

function Settings:note_drill(kind, correct)
    return change(self, function(changed)
        local progress = changed.drills[kind] or { done = 0, correct = 0 }
        changed.drills[kind] = { done = progress.done + 1, correct = progress.correct + (correct and 1 or 0) }
    end)
end

local function stamp_of(started)
    return os.time() .. "-" .. started
end

-- Seed, time and a saved counter keep two careers from ever sharing an id in the hall of fame.
function Settings:next_career_stamp()
    local started = self.careers_started + 1
    local saved, err = change(self, function(changed) changed.careers_started = started end)
    if not saved then
        return nil, err
    end
    return stamp_of(started)
end

-- The counter moves in memory only, for a first launch whose file cannot be written.
function Settings:unsaved_career_stamp()
    self.careers_started = self.careers_started + 1
    return stamp_of(self.careers_started)
end

function Settings:settle_language(current)
    local language = documents.migrated_language(self, current)
    if language then
        change(self, function(changed) changed.preferences.language = language end)
    end
end

return settings
