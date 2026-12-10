local academy_file = require("poker/play/academy_file")
local documents = require("poker/play/documents")
local util = require("poker/core/util")

local store = {}

local DAMAGED_NAME = "career_bad"
local SYNCED_NAME = "career_synced"
local DAMAGED_ACADEMY = "academy_bad"
local MAX_BOOKMARKS = 200

store.UNSYNCED = { sync = false }
-- For the save the player is waiting on: the copy and its fsync follow once the screen is painted.
store.COPY_LATER = { copy_later = true }

local Store = {}
Store.__index = Store

-- A backend that throws counts as a failed save, so one broken disk call never takes the game down.
function store.guarded_save(backend, name, doc, options)
    local ok, saved, err = pcall(backend.save, name, doc, options)
    if not ok then
        return util.fail("save_failed", saved)
    end
    return saved, err
end

function store.new(backend)
    return setmetatable({ backend = backend }, Store)
end

local function read(self, name, kind)
    local ok, doc = pcall(self.backend.load, name)
    return ok and documents.parse(kind or name, doc) or nil
end

local function write(self, name, doc, options)
    return store.guarded_save(self.backend, name, documents.stamp(name, doc), options)
end

local function file_exists(backend, name)
    local ok, exists = pcall(backend.exists, name)
    return ok and exists == true
end

-- A career that exists but cannot be read is kept as career_bad. Then the last fsynced copy takes its place,
-- so a power cut that tore the main file costs at most the actions written after that copy.
function Store:load_career()
    local ok, doc = pcall(self.backend.load, documents.CAREER)
    local clean = ok and documents.parse(documents.CAREER, doc) or nil
    if clean then
        -- The app may have been killed before it made the copy.
        self.owes_copy = true
        return clean, false
    end
    local damaged = not ok or doc ~= nil or file_exists(self.backend, documents.CAREER)
    if damaged then
        pcall(self.backend.backup, documents.CAREER, DAMAGED_NAME)
    end
    local restored = read(self, SYNCED_NAME, documents.CAREER)
    return restored, restored == nil and damaged
end

function Store:pay_copy()
    if not self.owes_copy then
        return
    end
    local ok, copied = pcall(self.backend.backup, documents.CAREER, SYNCED_NAME)
    self.owes_copy = not (ok and copied)
end

-- Hero actions skip the fsync, so every fsynced save also leaves a copy that a torn main file cannot reach.
-- An owed copy is made before an unsynced save can replace the file it has to copy.
function Store:save_career(doc, options)
    local synced = not (options and options.sync == false)
    if not synced then
        self:pay_copy()
    end
    local saved, err = write(self, documents.CAREER, doc, options)
    if saved and synced then
        self.owes_copy = true
        if not (options and options.copy_later) then
            self:pay_copy()
        end
    end
    return saved, err
end

function Store:load_hall()
    return (read(self, documents.HALL) or { careers = {} }).careers
end

function Store:save_hall(careers)
    return write(self, documents.HALL, { careers = careers })
end

function Store:load_bookmarks()
    return (read(self, documents.BOOKMARKS) or { ids = {} }).ids
end

-- Hand ids only grow, so when the list is full the oldest bookmarks go first.
function Store:save_bookmarks(ids)
    local sorted = { unpack(ids) }
    table.sort(sorted)
    local first = math.max(#sorted - MAX_BOOKMARKS + 1, 1)
    return write(self, documents.BOOKMARKS, { ids = { unpack(sorted, first) } })
end

-- A file that cannot be read, or that a newer version wrote, is kept aside before the next save replaces it.
function Store:load_academy(drills)
    local saved = read(self, documents.ACADEMY)
    if saved then return saved end
    if file_exists(self.backend, documents.ACADEMY) then
        pcall(self.backend.backup, documents.ACADEMY, DAMAGED_ACADEMY)
    end
    return academy_file.from_drills(drills)
end

function Store:save_academy(progress)
    return write(self, documents.ACADEMY, progress)
end

function Store:load_settings()
    return read(self, documents.SETTINGS) or documents.empty_settings()
end

function Store:save_settings(doc)
    return write(self, documents.SETTINGS,
        { preferences = doc.preferences, drills = doc.drills, careers_started = doc.careers_started })
end

return store
