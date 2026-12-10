local overlay = {}

local MISSING_MODULE = "not found"

-- A translation file that is not there leaves the base data as it is. A file that is there but broken
-- still fails, so a typo cannot pass as a missing translation.
function overlay.optional(name)
    local ok, loaded = pcall(require, name)
    if ok and type(loaded) == "table" then return loaded end
    if ok or tostring(loaded):find(MISSING_MODULE, 1, true) then return nil end
    error(loaded, 0)
end

function overlay.apply(item, patches)
    local patch = item and patches and patches[item.id]
    if not patch then return item end
    local out = {}
    for key, value in pairs(item) do out[key] = value end
    for key, value in pairs(patch) do out[key] = value end
    return out
end

function overlay.apply_all(list, patches)
    if not patches then return list end
    local out = {}
    for index, item in ipairs(list) do out[index] = overlay.apply(item, patches) end
    return out
end

return overlay
