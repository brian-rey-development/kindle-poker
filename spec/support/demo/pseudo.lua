local util = require("poker/core/util")

-- A pseudo-locale for the no-mixed-screens spec. Every string the game translates, and every translated field of a
-- character or a venue, comes back inside markers, so a text that skipped the translation stands out.
local pseudo = {}

pseudo.OPEN, pseudo.CLOSE = "\226\159\166", "\226\159\167"

local CHARACTER_FIELDS = { "origin", "bio" }
local VENUE_FIELDS = { "name", "intro" }

function pseudo.wrap(text)
    return pseudo.OPEN .. text .. pseudo.CLOSE
end

function pseudo.translator(translate)
    return function(key, params) return pseudo.wrap(translate(key, params)) end
end

local function wrapped(item, fields)
    if not item then return nil end
    local patch = {}
    for _, field in ipairs(fields) do
        if item[field] then patch[field] = pseudo.wrap(item[field]) end
    end
    return util.merge(item, patch)
end

local function wrapped_all(list, fields)
    local out = {}
    for index, item in ipairs(list) do out[index] = wrapped(item, fields) end
    return out
end

-- The language argument is ignored, because the base data is the one that gets wrapped.
function pseudo.library(real)
    return setmetatable({
        all = function() return wrapped_all(real.all(), CHARACTER_FIELDS) end,
        get = function(id) return wrapped(real.get(id), CHARACTER_FIELDS) end,
        for_venue = function(venue_id) return wrapped_all(real.for_venue(venue_id), CHARACTER_FIELDS) end,
    }, { __index = real })
end

function pseudo.venues(real)
    return setmetatable({
        all = function() return wrapped_all(real.all(), VENUE_FIELDS) end,
        get = function(id) return wrapped(real.get(id), VENUE_FIELDS) end,
    }, { __index = real })
end

return pseudo
