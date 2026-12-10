local ROOT = "poker.koplugin/"
local PLUGIN = ROOT .. "poker/"
local MAIN = "main"

local ALLOWED = {
    core = { "core" },
    modes = { "core" },
    ai = { "core" },
    stats = { "core" },
    coach = { "core", "ai" },
    career = { "core", "modes", "ai", "stats" },
    play = { "core", "modes", "ai", "coach", "stats", "career" },
    i18n = { "i18n" },
    platform = { "i18n" },
    ui = { "core", "ai", "coach", "stats", "career", "play", "platform", "i18n" },
    [MAIN] = { "i18n", "platform", "ui" },
}
local PURE_EXTERNAL = { bit = true }
local KOREADER_LAYERS = { platform = true, ui = true, [MAIN] = true }
local AI_DATA_PATH = "^poker/ai/data/"

local function lua_files(dir)
    local out = {}
    local pipe = io.popen('find "' .. dir .. '" -name "*.lua" 2>/dev/null')
    for path in pipe:lines() do
        out[#out + 1] = path
    end
    pipe:close()
    return out
end

local function sources_of(layer)
    if layer == MAIN then
        return { ROOT .. "main.lua" }
    end
    return lua_files(PLUGIN .. layer)
end

local function requires_of(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    local out = {}
    for name in text:gmatch('require%s*%(?%s*["\']([^"\']+)["\']') do
        out[#out + 1] = name
    end
    return out
end

local function layer_allowed(layer, name)
    local target = name:match("^poker/([%w_]+)/")
    if not target then
        return PURE_EXTERNAL[name] == true or KOREADER_LAYERS[layer] == true
    end
    for _, allowed in ipairs(ALLOWED[layer]) do
        if allowed == target then
            return true
        end
    end
    return target == layer
end

describe("layer contracts", function()
    for layer in pairs(ALLOWED) do
        it(layer .. " only depends on the layers it may use", function()
            local sources = sources_of(layer)
            assert.is_true(#sources > 0, layer .. " has no sources to check")
            for _, path in ipairs(sources) do
                for _, name in ipairs(requires_of(path)) do
                    assert(layer_allowed(layer, name), path .. " requires " .. name)
                end
            end
        end)
    end

    it("reads the AI data through the ai modules and never from coach", function()
        for _, path in ipairs(lua_files(PLUGIN .. "coach")) do
            for _, name in ipairs(requires_of(path)) do
                assert(not name:find(AI_DATA_PATH), path .. " requires " .. name)
            end
        end
    end)
end)
