local history = require("poker/stats/history")
local venues = require("poker/career/venues")

local store = {}

local VERSION = 1
local CAREER, HISTORY, HALL, SETTINGS = "career", "history", "hall", "settings"
local DEFAULT_PREFERENCES = { coach = false, pause = true, amounts = "money" }
local AMOUNT_MODES = { money = true, chips = true }
local MAX_HALL = 50

local Store = {}
Store.__index = Store

local function is_count(value)
    return type(value) == "number" and value >= 0 and value == math.floor(value)
end

local function is_map(value)
    return type(value) == "table"
end

local function valid_seated(seated)
    if seated == nil then
        return true
    end
    return type(seated) == "table" and venues.get(seated.venue_id) ~= nil and is_count(seated.chips)
        and is_count(seated.buy_in)
end

local function valid_career(state)
    return type(state) == "table" and is_count(state.bankroll) and is_count(state.peak_bankroll)
        and is_count(state.hands) and is_count(state.biggest_pot) and type(state.over) == "boolean"
        and is_map(state.unlocked_venues) and is_map(state.met) and is_map(state.trophies)
        and is_map(state.busted_by) and valid_seated(state.seated)
end

local function valid_table(entry)
    if entry == nil then
        return true
    end
    return type(entry) == "table" and type(entry.snapshot) == "table" and venues.get(entry.venue_id) ~= nil
        and is_count(entry.run_id) and is_count(entry.hands) and is_count(entry.bought_in)
end

local function valid_career_doc(doc)
    return valid_career(doc.career) and is_count(doc.started_at) and is_count(doc.runs)
        and valid_table(doc.table) and (doc.last_session == nil or type(doc.last_session) == "table")
end

local function valid_record(record)
    return type(record) == "table" and is_count(record.id) and is_count(record.hand_number)
        and type(record.events) == "table" and type(record.roster) == "table"
end

local function clean_history(doc)
    local records = {}
    for _, record in ipairs(doc.records) do
        if valid_record(record) then
            records[#records + 1] = record
        end
    end
    return { version = VERSION, records = records }
end

local function clean_hall(doc)
    local careers = {}
    for _, entry in ipairs(doc.careers) do
        if type(entry) == "table" and is_count(entry.peak_bankroll) and is_count(entry.hands) then
            careers[#careers + 1] = entry
        end
    end
    return { version = VERSION, careers = careers }
end

local function clean_preferences(saved)
    local out = {}
    for key, default in pairs(DEFAULT_PREFERENCES) do
        local value = saved and saved[key]
        out[key] = type(value) == type(default) and value or default
    end
    if not AMOUNT_MODES[out.amounts] then
        out.amounts = DEFAULT_PREFERENCES.amounts
    end
    return out
end

local function clean_drills(saved)
    local out = {}
    for kind, progress in pairs(type(saved) == "table" and saved or {}) do
        if type(kind) == "string" and type(progress) == "table" and is_count(progress.done)
            and is_count(progress.correct) then
            out[kind] = { done = progress.done, correct = progress.correct }
        end
    end
    return out
end

local function clean_settings(doc)
    return { version = VERSION, preferences = clean_preferences(doc.preferences), drills = clean_drills(doc.drills) }
end

local READERS = {
    [CAREER] = function(doc)
        return valid_career_doc(doc) and doc or nil
    end,
    [HISTORY] = function(doc)
        return type(doc.records) == "table" and clean_history(doc) or nil
    end,
    [HALL] = function(doc)
        return type(doc.careers) == "table" and clean_hall(doc) or nil
    end,
    [SETTINGS] = clean_settings,
}

function store.new(backend)
    return setmetatable({ backend = backend }, Store)
end

local function read(self, name)
    local ok, doc = pcall(self.backend.load, name)
    if not ok or type(doc) ~= "table" or doc.version ~= VERSION then
        return nil
    end
    local valid, clean = pcall(READERS[name], doc)
    return valid and clean or nil
end

local function stamped(doc)
    local out = { version = VERSION }
    for key, value in pairs(doc) do
        out[key] = value
    end
    return out
end

local function write(self, name, doc)
    local ok, saved, err = pcall(self.backend.save, name, stamped(doc))
    if not ok then
        return nil, { code = "save_failed", detail = saved }
    end
    return saved, err
end

function Store:load_career()
    return read(self, CAREER)
end

function Store:save_career(doc)
    return write(self, CAREER, doc)
end

function Store:load_history()
    return read(self, HISTORY) or history.new()
end

function Store:save_history(doc)
    return write(self, HISTORY, doc)
end

function Store:load_hall()
    return (read(self, HALL) or { careers = {} }).careers
end

function Store:save_hall(careers)
    local kept = { unpack(careers, 1, MAX_HALL) }
    return write(self, HALL, { careers = kept })
end

function Store:load_settings()
    return read(self, SETTINGS) or clean_settings({})
end

function Store:save_settings(doc)
    return write(self, SETTINGS, { preferences = doc.preferences, drills = doc.drills })
end

return store
