local rng = require("poker/core/rng")
local util = require("poker/core/util")

local session_rngs = {}

local LABELS = { "deal", "bots" }

function session_rngs.store(rngs, label, generator)
    local out = util.copy(rngs)
    out[label] = generator:snapshot()
    return out
end

function session_rngs.seeded(seed)
    local rngs = {}
    for _, label in ipairs(LABELS) do
        rngs[label] = rng.derive(seed, label):snapshot()
    end
    return rngs
end

function session_rngs.valid(rngs)
    if type(rngs) ~= "table" then
        return false
    end
    for _, label in ipairs(LABELS) do
        if type(rngs[label]) ~= "table" or #rngs[label] ~= rng.WORDS then
            return false
        end
    end
    return true
end

return session_rngs
