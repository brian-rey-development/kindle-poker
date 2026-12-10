local action_kinds = require("poker/core/engine/action_kinds")
local cleanliness = require("support/cleanliness")
local lua_source = require("support/lua_source")

local PLUGIN = "poker.koplugin"
local ACTION_KINDS_FILE = PLUGIN .. "/poker/core/engine/action_kinds.lua"
local MODELS_DIR = PLUGIN .. "/poker/ui/models/"
local MAX_FUNCTION_LINES = 20
local MAX_FILE_LINES = 200
local DATA_FILE = "/poker/[%w_/]*data/"
local STRING_FILE = "/poker/i18n/%a%a/"

-- Functions that only build a table of data and so may pass the limit. Each entry is "path:first line".
local DATA_FUNCTIONS = {}

local function is_data(path)
    return path:find(DATA_FILE) ~= nil
end

local function is_string_file(path)
    return path:find(STRING_FILE) ~= nil
end

local function kind_set()
    local set = {}
    for _, value in pairs(action_kinds) do
        if type(value) == "string" then set[value] = true end
    end
    return set
end

local function sources()
    local out = {}
    for _, path in ipairs(lua_source.files_under(PLUGIN)) do out[path] = lua_source.read(path) end
    return out
end

local function each_source(visit)
    for path, text in pairs(sources()) do visit(path, text) end
end

local function describe_all(path, found, describe_one)
    local out = {}
    for _, item in ipairs(found) do out[#out + 1] = path .. ":" .. item.line .. " " .. describe_one(item) end
    return out
end

local function failures_of(check)
    local out = {}
    each_source(function(path, text)
        for _, failure in ipairs(check(path, text)) do out[#out + 1] = failure end
    end)
    table.sort(out)
    return out
end

local function constant_owners()
    local owners = {}
    each_source(function(path, text)
        for _, constant in ipairs(cleanliness.constants(text)) do
            local key = constant.name .. " = " .. constant.value
            owners[key] = owners[key] or {}
            owners[key][path] = constant.line
        end
    end)
    return owners
end

describe("the cleanliness bar", function()
    it("keeps the action kinds in one file, so no other code spells them", function()
        local kinds = kind_set()
        local spelled = failures_of(function(path, text)
            if path == ACTION_KINDS_FILE or is_data(path) or is_string_file(path) then return {} end
            return describe_all(path, cleanliness.raw_action_kinds(text, kinds), function(item) return item.value end)
        end)
        assert.are.same({}, spelled)
    end)

    it("keeps every function, nested ones too, within the line limit", function()
        local long = failures_of(function(path, text)
            local found = cleanliness.long_functions(text, MAX_FUNCTION_LINES)
            local kept = {}
            for _, fn in ipairs(found) do
                if not DATA_FUNCTIONS[path .. ":" .. fn.first] then
                    kept[#kept + 1] = { line = fn.first, lines = fn.lines }
                end
            end
            return describe_all(path, kept, function(item) return item.lines .. " lines" end)
        end)
        assert.are.same({}, long)
    end)

    it("keeps every file within the line limit, except data and the string files", function()
        local long = failures_of(function(path, text)
            local lines = lua_source.line_count(text)
            if lines <= MAX_FILE_LINES or is_data(path) or is_string_file(path) then return {} end
            return { path .. " has " .. lines .. " lines" }
        end)
        assert.are.same({}, long)
    end)

    it("defines a named constant in one file only", function()
        local repeated = {}
        for key, files in pairs(constant_owners()) do
            local paths = {}
            for path, line in pairs(files) do paths[#paths + 1] = path .. ":" .. line end
            if #paths > 1 then
                table.sort(paths)
                repeated[#repeated + 1] = key .. " in " .. table.concat(paths, ", ")
            end
        end
        table.sort(repeated)
        assert.are.same({}, repeated)
    end)

    it("keeps the career rules out of the ui models", function()
        local reaching = failures_of(function(path, text)
            if path:sub(1, #MODELS_DIR) ~= MODELS_DIR then return {} end
            return describe_all(path, cleanliness.career_requires(text), function(item) return item.value end)
        end)
        assert.are.same({}, reaching)
    end)
end)

describe("the cleanliness detectors", function()
    it("see a raw action kind and leave other strings alone", function()
        local text = 'local a = "fold"\nlocal b = "ui.action.fold"\nlocal c = [[call]]'
        local found = cleanliness.raw_action_kinds(text, kind_set())
        assert.are.same({ { line = 1, value = "fold" }, { line = 3, value = "call" } }, found)
    end)

    it("count a nested function and a long one", function()
        local body = ("    local x = 1\n"):rep(MAX_FUNCTION_LINES)
        local found = cleanliness.long_functions("local function outer()\n    local function inner()\n" .. body
            .. "    end\nend\n", MAX_FUNCTION_LINES)
        assert.are.equal(2, #found)
        assert.are.equal(0, #cleanliness.long_functions("local function ok()\n    return 1\nend\n", MAX_FUNCTION_LINES))
    end)

    it("read local and module constants, and skip computed values", function()
        local text = 'local LIMIT = 5\nlocal A, B = 1, "x"\nlocal COMPUTED = 2 * 3\nlocal lower = 4\nmod.GAP = -8\n'
        local found = {}
        for _, constant in ipairs(cleanliness.constants(text)) do
            found[#found + 1] = constant.name .. constant.value
        end
        assert.are.same({ "LIMITnumber:5", "Anumber:1", "Bstring:x", "GAP-number:8" }, found)
    end)

    it("see a career require from a model in both call styles", function()
        local text = 'local a = require("poker/career/ladder")\nlocal b = require "poker/career/staking"\n'
            .. 'local c = require("poker/core/util")\n'
        assert.are.equal(2, #cleanliness.career_requires(text))
    end)
end)
