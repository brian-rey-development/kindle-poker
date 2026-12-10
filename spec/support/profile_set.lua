local profiles = require("poker/ai/profiles")

local profile_set = {}

function profile_set.list()
    local out = {}
    for i, id in ipairs(profiles.ids()) do
        out[i] = profiles.get(id)
    end
    return out
end

-- The fields are read off a profile, so a field added to the profiles is covered without listing it twice.
function profile_set.fields()
    local out = {}
    for field in pairs(profiles.get(profiles.ids()[1])) do
        if field ~= "id" then
            out[#out + 1] = field
        end
    end
    table.sort(out)
    return out
end

return profile_set
