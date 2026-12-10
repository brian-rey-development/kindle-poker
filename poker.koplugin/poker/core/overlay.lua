local util = require("poker/core/util")

local overlay = {}

local DEFAULT_TEXTS, FALLBACK_TEXTS = "es", "en"

function overlay.apply(item, patches)
    local patch = item and patches and patches[item.id]
    if not patch then return item end
    return util.merge(item, patch)
end

function overlay.apply_all(list, patches)
    if not patches then return list end
    local out = {}
    for index, item in ipairs(list) do out[index] = overlay.apply(item, patches) end
    return out
end

-- No language means the default one. A language with no texts reads in the fallback.
function overlay.pick(by_language, lang)
    return by_language[lang or DEFAULT_TEXTS] or by_language[FALLBACK_TEXTS]
end

return overlay
