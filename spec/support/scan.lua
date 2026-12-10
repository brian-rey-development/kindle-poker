local scan = {}

-- A bio may say gas station or service station, which is a business. A calling station is a player style.
scan.BUSINESS_PHRASES = { "gas station", "service station" }

function scan.escaped(value)
    return (value:gsub("%W", "%%%0"))
end

function scan.without(value, phrases, filler)
    for _, phrase in ipairs(phrases) do value = value:gsub(scan.escaped(phrase), filler) end
    return value
end

local STRINGS_DIR = "poker.koplugin/poker/i18n/es"

function scan.prefixes()
    local names = {}
    local listing = io.popen('ls "' .. STRINGS_DIR .. '"')
    for file in listing:lines() do names[#names + 1] = file:match("^(.+)%.lua$") end
    listing:close()
    table.sort(names)
    return names
end

function scan.strings(lang, prefix)
    return require("poker/i18n/" .. lang .. "/" .. prefix)
end

return scan
