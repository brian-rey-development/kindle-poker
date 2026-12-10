local scan = require("support/scan")

local PLUGIN = "poker.koplugin"
local TRANSLATIONS = "/poker/i18n/"
local PLURAL_SUFFIXES = { ".one", ".other" }

-- Keys built at run time as a literal prefix and a name. Each prefix must still be built somewhere in the code.
local DYNAMIC_FAMILIES = {
    "hand.", "ui.action.", "ui.hand.verb.", "ui.hand_name.", "ui.history.about.", "ui.history.empty.",
    "ui.history.tab.", "ui.home.caption.", "ui.home.menu.", "ui.home.required_", "ui.home.row.need_",
    "ui.home.tab.", "ui.last.", "ui.observed.", "ui.observed.about.", "ui.replay.act.", "ui.replay.you.",
    "ui.settings.", "ui.stage.", "ui.stats.about.", "ui.stats.label.", "ui.stats.usual.", "ui.street.",
    "ui.table.position.", "ui.academy.about.",
    "ui.academy.action.", "ui.academy.family.", "ui.academy.hand.", "ui.academy.mistake.", "ui.academy.module.",
    "ui.academy.module_about.", "ui.academy.suit.", "ui.venue.need_", "ui.verdict.", "ui.weekday.", "ui.welcome.",
}

local function read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

local function source_text()
    local pipe = io.popen('find "' .. PLUGIN .. '" -name "*.lua" -not -path "*' .. TRANSLATIONS .. '*"')
    local parts = {}
    for path in pipe:lines() do parts[#parts + 1] = read(path) end
    pipe:close()
    return table.concat(parts, "\n")
end

local function plural_base(key)
    for _, suffix in ipairs(PLURAL_SUFFIXES) do
        if key:sub(-#suffix) == suffix then return key:sub(1, -#suffix - 1) end
    end
    return key
end

local function mentioned(code, text)
    return code:find('"' .. text .. '"', 1, true) ~= nil
end

local function in_family(key)
    for _, family in ipairs(DYNAMIC_FAMILIES) do
        if key:sub(1, #family) == family then return true end
    end
    return false
end

describe("the translation keys", function()
    local code = source_text()

    it("are all used by the code, so no text is kept that no screen can show", function()
        local unused = {}
        for _, prefix in ipairs(scan.prefixes()) do
            for key in pairs(require("poker/i18n/es/" .. prefix)) do
                if not (mentioned(code, key) or mentioned(code, plural_base(key)) or in_family(key)) then
                    unused[#unused + 1] = key
                end
            end
        end
        table.sort(unused)
        assert.are.same({}, unused)
    end)

    it("have every dynamic family still built by the code", function()
        for _, family in ipairs(DYNAMIC_FAMILIES) do
            assert.is_true(mentioned(code, family), family)
        end
    end)
end)
