local academy_file = require("poker/play/academy_file")
local state = require("poker/career/state")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local documents = {}

local is_count = util.is_count

documents.CAREER, documents.HALL, documents.SETTINGS, documents.BOOKMARKS = "career", "hall", "settings", "bookmarks"
documents.ACADEMY = "academy"

local VERSIONS = {
    [documents.CAREER] = state.VERSION, [documents.HALL] = 1, [documents.SETTINGS] = 1, [documents.BOOKMARKS] = 1,
    [documents.ACADEMY] = 1,
}
local DEFAULT_PREFERENCES = { coach = false, pause = true, amounts = "money", welcomed = false, language = "auto" }
local CHOICES = { amounts = { money = true, chips = true }, language = { auto = true, es = true, en = true } }
local LEGACY_LANGUAGE = "es"

function documents.stamp(name, doc)
    return util.merge({ version = VERSIONS[name] }, doc)
end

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

function documents.valid_preference(key, value)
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
        if documents.valid_preference(key, value) then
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
        language_unset = not documents.valid_preference("language", saved.language),
    }
end

-- Settings saved before the language existed have no language, and a player who already has hands played
-- them in Spanish. Everyone else follows KOReader. Returns nil when nothing needs to change.
function documents.migrated_language(settings, career)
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
    [documents.CAREER] = function(doc)
        return valid_career_doc(doc) and doc or nil
    end,
    [documents.HALL] = function(doc)
        return type(doc.careers) == "table" and clean_hall(doc) or nil
    end,
    [documents.SETTINGS] = clean_settings,
    [documents.BOOKMARKS] = clean_bookmarks,
    [documents.ACADEMY] = academy_file.clean,
}

function documents.empty_settings()
    return clean_settings({})
end

-- The clean document, or nil when the version is wrong or the shape is damaged.
function documents.parse(name, doc)
    if type(doc) ~= "table" or doc.version ~= VERSIONS[name] then
        return nil
    end
    local valid, clean = pcall(READERS[name], doc)
    return valid and clean or nil
end

return documents
