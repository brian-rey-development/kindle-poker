local ROOT = "poker.koplugin/"
local TOOLS_DIR, SUPPORT_DIR = "tools", "spec/support"
local TOOLS, SUPPORT = "tools", "support"
local PLUGIN = ROOT .. "poker/"
local MAIN = "main"

local ALLOWED = {
    core = { "core" },
    modes = { "core" },
    ai = { "core" },
    stats = { "core" },
    coach = { "core", "ai" },
    academy = { "core", "coach" },
    career = { "core", "modes", "ai", "stats" },
    play = { "core", "modes", "ai", "coach", "stats", "career", "academy" },
    i18n = { "i18n" },
    platform = { "i18n" },
    ui = { "academy", "core", "ai", "coach", "stats", "career", "play", "platform", "i18n" },
    [MAIN] = { "i18n", "platform", "ui" },
    [TOOLS] = { "academy", "core", "modes", "ai", "coach", "stats", "career", "play", "i18n", "ui" },
    [SUPPORT] = { "academy", "core", "modes", "ai", "coach", "stats", "career", "play", "i18n", "ui" },
}
local MODULE_EXCEPTIONS = { i18n = { ["poker/core/util"] = true } }
local UI_SUBLAYERS = {
    draw = { "models", "screens", "gateway" },
    models = { "draw" },
}
local PURE_EXTERNAL = { bit = true }
local KOREADER_LAYERS = { platform = true, ui = true, [MAIN] = true, [TOOLS] = true, [SUPPORT] = true }
local AI_DATA_PATH = "^poker/ai/data/"
local UI_MODELS_DIR = "ui/models"
local CAREER_PATH = "^poker/career/"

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
    if layer == TOOLS then
        return lua_files(TOOLS_DIR)
    end
    if layer == SUPPORT then
        return lua_files(SUPPORT_DIR)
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
    if MODULE_EXCEPTIONS[layer] and MODULE_EXCEPTIONS[layer][name] then
        return true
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

    it("keeps the layers one way, so no layer can reach itself through the others", function()
        local state = {}
        local function visit(layer, path)
            assert.are_not.equal("visiting", state[layer], "cycle: " .. path .. " > " .. layer)
            if state[layer] then return end
            state[layer] = "visiting"
            local reached = { unpack(ALLOWED[layer] or {}) }
            for name in pairs(MODULE_EXCEPTIONS[layer] or {}) do
                reached[#reached + 1] = name:match("^poker/([%w_]+)/")
            end
            for _, allowed in ipairs(reached) do
                if allowed ~= layer then visit(allowed, path .. " > " .. layer) end
            end
            state[layer] = "done"
        end
        for layer in pairs(ALLOWED) do visit(layer, "") end
    end)

    it("keeps the ui sub-layers apart", function()
        for sub, forbidden in pairs(UI_SUBLAYERS) do
            for _, path in ipairs(lua_files(PLUGIN .. "ui/" .. sub)) do
                for _, name in ipairs(requires_of(path)) do
                    for _, other in ipairs(forbidden) do
                        assert(not name:find("^poker/ui/" .. other .. "/") and name ~= "poker/ui/" .. other,
                            path .. " requires " .. name)
                    end
                end
            end
        end
    end)

    it("keeps the ui models off the career rules, so the gateway is the only ui file that reads them", function()
        for _, path in ipairs(lua_files(PLUGIN .. UI_MODELS_DIR)) do
            for _, name in ipairs(requires_of(path)) do
                assert(not name:find(CAREER_PATH), path .. " requires " .. name)
            end
        end
    end)

    it("only requires plugin modules that exist", function()
        for layer in pairs(ALLOWED) do
            for _, path in ipairs(sources_of(layer)) do
                for _, name in ipairs(requires_of(path)) do
                    if name:find("^poker/") and not name:find("/$") then
                        local known = io.open(ROOT .. name .. ".lua") or io.open(ROOT .. name .. "/init.lua")
                        assert(known, path .. " requires " .. name .. " which does not exist")
                        known:close()
                    end
                end
            end
        end
    end)
end)
