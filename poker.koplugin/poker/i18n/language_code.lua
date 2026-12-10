local language_code = { SPANISH = "es", ENGLISH = "en" }

local SPANISH_PREFIX = "^" .. language_code.SPANISH .. "[^%a]"

function language_code.is_spanish(code)
    if type(code) ~= "string" then return false end
    local lowered = code:lower()
    return lowered == language_code.SPANISH or lowered:find(SPANISH_PREFIX) ~= nil
end

return language_code
