local state = require("poker/career/state")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local is_count = util.is_count

local store = {}

local CAREER, HALL, SETTINGS, BOOKMARKS = "career", "hall", "settings", "bookmarks"
local VERSIONS = { [CAREER] = state.VERSION, [HALL] = 1, [SETTINGS] = 1, [BOOKMARKS] = 1 }
local DAMAGED_NAME = "career_bad"
local SYNCED_NAME = "career_synced"
local DEFAULT_PREFERENCES = { coach = false, pause = true, amounts = "money", welcomed = false, language = "auto" }
local CHOICES = { amounts = { money = true, chips = true }, language = { auto = true, es = true, en = true } }
local LEGACY_LANGUAGE = "es"
local MAX_HALL = 50
local MAX_BOOKMARKS = 200

local Store = {}
Store.__index = Store

local function valid_table(entry)
    if entry == nil then
        return true
    end
    return type(entry) == "table" and type(entry.snapshot) == "table" and venues.get(entry.venue_id) ~= nil
        and is_count(entry.run_id) and is_count(entry.hands) and is_count(entry.bought_in)
        and state.valid_field(entry.field)
end

local function valid_career_doc(doc)
    return state.valid(doc.career) and is_count(doc.runs) and valid_table(doc.table)
        and (doc.last_session == nil or type(doc.last_session) == "table")
end

local function clean_hall(doc)
    local careers = {}
    for _, entry in ipairs(doc.careers) do
        if type(entry) == "table" and is_count(entry.peak_bankroll) and is_count(entry.hands) then
            careers[#careers + 1] = entry
        end
    end
    return { careers = careers }
end

function store.valid_preference(key, value)
    local default = DEFAULT_PREFERENCES[key]
    if default == nil or type(value) ~= type(default) then
        return false
    end
    return CHOICES[key] == nil or CHOICES[key][value] == true
end

local function clean_preferences(saved)
    local out = {}
    for key, default in pairs(DEFAULT_PREFERENCES) do
        local value = saved and saved[key]
        if store.valid_preference(key, value) then
            out[key] = value
        else
            out[key] = default
        end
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
    local saved = type(doc.preferences) == "table" and doc.preferences or {}
    return {
        preferences = clean_preferences(saved), drills = clean_drills(doc.drills),
        careers_started = is_count(doc.careers_started) and doc.careers_started or 0,
        language_unset = not store.valid_preference("language", saved.language),
    }
end

-- Settings saved before the language existed have no language, and a player who already has hands played
-- them in Spanish. Everyone else follows KOReader. Returns nil when nothing needs to change.
function store.migrated_language(settings, career)
    if not settings.language_unset then
        return nil
    end
    return career.hands > 0 and LEGACY_LANGUAGE or DEFAULT_PREFERENCES.language
end

local function clean_bookmarks(doc)
    local ids = {}
    for _, id in ipairs(type(doc.ids) == "table" and doc.ids or {}) do
        if is_count(id) and id > 0 then
            ids[#ids + 1] = id
        end
    end
    return { ids = ids }
end

local READERS = {
    [CAREER] = function(doc)
        return valid_career_doc(doc) and doc or nil
    end,
    [HALL] = function(doc)
        return type(doc.careers) == "table" and clean_hall(doc) or nil
    end,
    [SETTINGS] = clean_settings,
    [BOOKMARKS] = clean_bookmarks,
}

function store.new(backend)
    return setmetatable({ backend = backend }, Store)
end

local function parse(name, doc)
    if type(doc) ~= "table" or doc.version ~= VERSIONS[name] then
        return nil
    end
    local valid, clean = pcall(READERS[name], doc)
    return valid and clean or nil
end

local function read(self, name)
    local ok, doc = pcall(self.backend.load, name)
    return ok and parse(name, doc) or nil
end

local function stamped(name, doc)
    return util.merge({ version = VERSIONS[name] }, doc)
end

-- A backend that throws counts as a failed save, so one broken disk call never takes the game down.
function store.guarded_save(backend, name, doc, options)
    local ok, saved, err = pcall(backend.save, name, doc, options)
    if not ok then
        return util.fail("save_failed", saved)
    end
    return saved, err
end

local function write(self, name, doc, options)
    return store.guarded_save(self.backend, name, stamped(name, doc), options)
end

local function file_exists(backend, name)
    local ok, exists = pcall(backend.exists, name)
    return ok and exists == true
end

local function read_synced(self)
    local ok, doc = pcall(self.backend.load, SYNCED_NAME)
    return ok and parse(CAREER, doc) or nil
end

-- A career that exists but cannot be read is kept as career_bad. Then the last fsynced copy takes its place,
-- so a power cut that tore the main file costs at most the actions written after that copy.
function Store:load_career()
    local ok, doc = pcall(self.backend.load, CAREER)
    local clean = ok and parse(CAREER, doc) or nil
    if clean then
        return clean, false
    end
    local damaged = not ok or doc ~= nil or file_exists(self.backend, CAREER)
    if damaged then
        pcall(self.backend.backup, CAREER, DAMAGED_NAME)
    end
    local restored = read_synced(self)
    if restored then
        return restored, false
    end
    return nil, damaged
end

-- Hero actions skip the fsync, so every fsynced save also leaves a copy that a torn main file cannot reach.
function Store:save_career(doc, options)
    local saved, err = write(self, CAREER, doc, options)
    if saved and not (options and options.sync == false) then
        pcall(self.backend.backup, CAREER, SYNCED_NAME)
    end
    return saved, err
end

function Store:load_hall()
    return (read(self, HALL) or { careers = {} }).careers
end

function Store:save_hall(careers)
    local kept = { unpack(careers, 1, MAX_HALL) }
    return write(self, HALL, { careers = kept })
end

-- Hand ids only grow, so when the list is full the oldest bookmarks go first.
function Store:load_bookmarks()
    return (read(self, BOOKMARKS) or { ids = {} }).ids
end

function Store:save_bookmarks(ids)
    local sorted = { unpack(ids) }
    table.sort(sorted)
    local first = math.max(#sorted - MAX_BOOKMARKS + 1, 1)
    return write(self, BOOKMARKS, { ids = { unpack(sorted, first) } })
end

function Store:load_settings()
    return read(self, SETTINGS) or clean_settings({})
end

function Store:save_settings(doc)
    return write(self, SETTINGS,
        { preferences = doc.preferences, drills = doc.drills, careers_started = doc.careers_started })
end

return store
