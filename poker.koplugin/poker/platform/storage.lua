local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local dump = require("dump")
local lfs = require("libs/libkoreader-lfs")
local util = require("util")

local storage = {}

local DIRECTORY_NAME = "poker"
local FILE_EXTENSION = ".lua"
local TEMP_SUFFIX = ".tmp"
local FORCE_FLUSH, DOFILE_READY, ORDERED = true, true, false
local VALID_NAME = "^[%w_]+$"

local function directory()
    return DataStorage:getSettingsDir() .. "/" .. DIRECTORY_NAME
end

local function path_of(name)
    assert(type(name) == "string" and name:match(VALID_NAME), "invalid storage name")
    return directory() .. "/" .. name .. FILE_EXTENSION
end

function storage.load(name)
    local path = path_of(name)
    if lfs.attributes(path, "mode") ~= "file" then return nil end
    local ok, data = pcall(function() return LuaSettings:open(path).data end)
    if not ok or type(data) ~= "table" or next(data) == nil then return nil end
    return data
end

local function write_temp(path, data, sync)
    local temp = path .. TEMP_SUFFIX
    local ok, err = util.writeToFile(dump(data, nil, ORDERED), temp, sync, DOFILE_READY)
    if not ok then return nil, { code = "write_failed", detail = err } end
    return temp
end

function storage.exists(name)
    return lfs.attributes(path_of(name), "mode") == "file"
end

local function read_text(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("*a")
    file:close()
    return text
end

function storage.backup(name, copy_name)
    local text = read_text(path_of(name))
    if not text then return nil, { code = "read_failed", detail = name } end
    local target = path_of(copy_name)
    local ok, err = util.writeToFile(text, target .. TEMP_SUFFIX, FORCE_FLUSH)
    if not ok then return nil, { code = "write_failed", detail = err } end
    local renamed, rename_err = os.rename(target .. TEMP_SUFFIX, target)
    if not renamed then return nil, { code = "rename_failed", detail = rename_err } end
    return true
end

function storage.remove(name)
    os.remove(path_of(name))
    return true
end

-- `options.sync = false` skips the fsync, for files whose loss on a power cut costs little.
function storage.save(name, data, options)
    local path = path_of(name)
    if not util.makePath(directory()) then
        return nil, { code = "directory_failed", detail = directory() }
    end
    local temp, err = write_temp(path, data, not options or options.sync ~= false)
    if not temp then return nil, err end
    local renamed, rename_err = os.rename(temp, path)
    if not renamed then return nil, { code = "rename_failed", detail = rename_err } end
    return true
end

return storage
