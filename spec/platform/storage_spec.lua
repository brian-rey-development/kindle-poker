local SETTINGS_DIR = os.tmpname() .. "_poker"
local synced = {}

local function serialize(value)
    if type(value) ~= "table" then
        return type(value) == "string" and string.format("%q", value) or tostring(value)
    end
    local parts = {}
    for key, item in pairs(value) do
        local key_text = type(key) == "string" and string.format("[%q]", key) or "[" .. key .. "]"
        parts[#parts + 1] = key_text .. "=" .. serialize(item)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function stub_koreader()
    package.loaded["datastorage"] = { getSettingsDir = function() return SETTINGS_DIR end }
    package.loaded["dump"] = serialize
    package.loaded["libs/libkoreader-lfs"] = {
        attributes = function(path)
            local file = io.open(path, "r")
            if not file then return nil end
            file:close()
            return "file"
        end,
    }
    package.loaded["util"] = {
        makePath = function(path) return os.execute("mkdir -p '" .. path .. "'") end,
        -- Mirrors KOReader's util.writeToFile, which prefixes "return " when asked for a dofile-ready file.
        writeToFile = function(text, path, force_flush, dofile_ready)
            synced[#synced + 1] = force_flush == true
            local file = assert(io.open(path, "w"))
            file:write(dofile_ready and ("-- " .. path .. "\nreturn " .. text .. "\n") or text)
            file:close()
            return true
        end,
    }
    -- Mirrors KOReader's LuaSettings:open, which loads the file with dofile.
    package.loaded["luasettings"] = {
        open = function(_, path)
            local ok, data = pcall(dofile, path)
            return { data = ok and type(data) == "table" and data or {} }
        end,
    }
    package.loaded["poker/platform/storage"] = nil
    return require("poker/platform/storage")
end

describe("platform storage", function()
    it("writes files that KOReader's LuaSettings can read back", function()
        local storage = stub_koreader()
        local doc = { version = 2, career = { bankroll = 20000, venues = { "home_game" } } }
        assert.is_true(storage.save("career", doc))
        assert.are.same(doc, storage.load("career"))
    end)

    it("syncs every write to disk unless the caller says the file can be lost", function()
        local storage = stub_koreader()
        assert.is_true(storage.save("career", { version = 2 }))
        assert.is_true(storage.save("history_0", { version = 1 }, { sync = false }))
        assert.are.same({ true, false }, { synced[#synced - 1], synced[#synced] })
    end)

    it("copies a file it cannot read as it is, so a damaged career is kept", function()
        local storage = stub_koreader()
        assert.is_true(storage.save("career", { version = 2 }))
        local path = SETTINGS_DIR .. "/poker/career.lua"
        local file = assert(io.open(path, "w"))
        file:write("not lua {")
        file:close()
        assert.is_nil(storage.load("career"))
        assert.is_true(storage.exists("career"))
        assert.is_true(storage.backup("career", "career_bad"))
        local copy = assert(io.open(SETTINGS_DIR .. "/poker/career_bad.lua", "r"))
        assert.are.equal("not lua {", copy:read("*a"))
        copy:close()
    end)
end)
