local state = require("poker/career/state")
local venues = require("poker/career/venues")

local store = {}

local CAREER, HALL, SETTINGS, BOOKMARKS = "career", "hall", "settings", "bookmarks"
local VERSIONS = { [CAREER] = state.VERSION, [HALL] = 1, [SETTINGS] = 1, [BOOKMARKS] = 1 }
local DAMAGED_NAME = "career_bad"
local STAKE_PHASES = { offered = true, active = true }
local DEFAULT_PREFERENCES = { coach = false, pause = true, amounts = "money", welcomed = false, language = "auto" }
local CHOICES = { amounts = { money = true, chips = true }, language = { auto = true, es = true, en = true } }
local LEGACY_LANGUAGE = "es"
local MAX_HALL = 50
local MAX_BOOKMARKS = 200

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

local function valid_stake(stake)
    if stake == nil then
        return true
    end
    return type(stake) == "table" and STAKE_PHASES[stake.phase] == true and venues.get(stake.venue_id) ~= nil
        and type(stake.backer) == "string" and is_count(stake.entry)
end

local function valid_progress(career)
    return is_count(career.day) and career.day >= 1 and is_count(career.reputation) and is_map(career.invitations)
        and is_map(career.news) and is_map(career.results) and valid_stake(career.stake)
        and (career.last_stake_day == nil or is_count(career.last_stake_day))
end

local function valid_career(career)
    return type(career) == "table" and is_count(career.bankroll) and is_count(career.peak_bankroll)
        and is_count(career.hands) and is_count(career.biggest_pot) and type(career.over) == "boolean"
        and is_map(career.unlocked_venues) and is_map(career.met) and is_map(career.trophies)
        and is_map(career.busted_by) and valid_seated(career.seated) and valid_progress(career)
end

local function valid_field(field)
    return field == nil or (type(field) == "table" and is_count(field.entrants) and is_count(field.remaining)
        and is_map(field.out))
end

local function valid_table(entry)
    if entry == nil then
        return true
    end
    return type(entry) == "table" and type(entry.snapshot) == "table" and venues.get(entry.venue_id) ~= nil
        and is_count(entry.run_id) and is_count(entry.hands) and is_count(entry.bought_in)
        and valid_field(entry.field)
end

local function valid_career_doc(doc)
    return valid_career(doc.career) and is_count(doc.runs) and valid_table(doc.table)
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
        out[key] = store.valid_preference(key, value) and value or default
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
    local out = { version = VERSIONS[name] }
    for key, value in pairs(doc) do
        out[key] = value
    end
    return out
end

local function write(self, name, doc)
    local ok, saved, err = pcall(self.backend.save, name, stamped(name, doc))
    if not ok then
        return nil, { code = "save_failed", detail = saved }
    end
    return saved, err
end

local function file_exists(backend, name)
    return backend.exists ~= nil and select(2, pcall(backend.exists, name)) == true
end

local function keep_copy(backend, doc)
    if backend.backup then
        pcall(backend.backup, CAREER, DAMAGED_NAME)
    elseif type(doc) == "table" then
        pcall(backend.save, DAMAGED_NAME, doc)
    end
end

-- A career that exists but cannot be read is kept as career_bad before the caller starts a new one over it.
function Store:load_career()
    local ok, doc = pcall(self.backend.load, CAREER)
    local clean = ok and parse(CAREER, doc) or nil
    if clean then
        return clean, false
    end
    local damaged = not ok or doc ~= nil or file_exists(self.backend, CAREER)
    if damaged then
        keep_copy(self.backend, ok and doc or nil)
    end
    return nil, damaged
end

function Store:save_career(doc)
    return write(self, CAREER, doc)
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
