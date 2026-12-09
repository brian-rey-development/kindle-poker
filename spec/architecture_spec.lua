local PLUGIN = "poker.koplugin/poker/"

local ALLOWED = {
    core = { "core" },
    modes = { "core" },
    ai = { "core" },
    stats = { "core" },
    coach = { "core", "ai" },
    career = { "core", "modes", "ai", "stats" },
    play = { "core", "modes", "ai", "coach", "stats", "career" },
    i18n = { "i18n" },
}
local PURE_EXTERNAL = { bit = true }

local function lua_files(dir)
    local out = {}
    local pipe = io.popen('find "' .. dir .. '" -name "*.lua" 2>/dev/null')
    for path in pipe:lines() do
        out[#out + 1] = path
    end
    pipe:close()
    return out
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
        return PURE_EXTERNAL[name] == true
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
        it(layer .. " only depends on lower layers and never on KOReader", function()
            for _, path in ipairs(lua_files(PLUGIN .. layer)) do
                for _, name in ipairs(requires_of(path)) do
                    assert(layer_allowed(layer, name), path .. " requires " .. name)
                end
            end
        end)
    end
end)
