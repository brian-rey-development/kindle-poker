local util = require("poker/core/util")

local dataset = {}

local Dataset = {}
Dataset.__index = Dataset

local DATA_PATH = "poker/academy/data/"

-- Each file is dropped from the module cache once read, so only the level in use stays in memory. Only a
-- file that does not exist reads as nil. A broken one raises, so nobody takes it for removed exercises.
local function load_file(name)
    local path = DATA_PATH .. name
    local found, value = pcall(require, path)
    package.loaded[path] = nil
    if found then return value end
    if tostring(value):find("module '" .. path .. "' not found", 1, true) then return nil end
    error(value, 0)
end

-- load(name) returns the table of a data file, or nil when there is none. It defaults to the shipped data.
function dataset.new(load)
    return setmetatable({ load = load or load_file }, Dataset)
end

function Dataset:index()
    self.cached_index = self.cached_index or self.load("index") or { families = {} }
    return self.cached_index
end

-- The families the data ships, as { id, levels = { count per level } }.
function Dataset:families()
    return self:index().families
end

-- The modules in order, as { id, families = { id }, lessons = { { id, title } } }. id is two digits.
function Dataset:modules()
    return self:index().modules or {}
end

local function by_id(list, id)
    for _, entry in ipairs(list) do
        if entry.id == id then return entry end
    end
    return nil
end

function Dataset:family(id)
    return by_id(self:families(), id)
end

function Dataset:module(id)
    return by_id(self:modules(), id)
end

function Dataset:level(family_id, level)
    local name = family_id .. "_" .. level
    if self.cached_name ~= name then
        local exercises = self.load(name)
        if not exercises then return {} end
        self.cached_name, self.cached = name, exercises
    end
    return self.cached
end

-- An id reads family.level.number. The place in the file is returned with the exercise.
function Dataset:find(id)
    local family_id, level = id:match("^([%w_]+)%.(%d+)%.%d+$")
    if not family_id then return util.fail("unknown_exercise", id) end
    for index, exercise in ipairs(self:level(family_id, tonumber(level))) do
        if exercise.id == id then
            return { exercise = exercise, family = family_id, level = tonumber(level), index = index }
        end
    end
    return util.fail("unknown_exercise", id)
end

function Dataset:lesson(module_id, number)
    return self.load(string.format("lesson_%s_%02d", module_id, number))
end

return dataset
