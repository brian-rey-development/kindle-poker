local search = {}

local MAX_ATTEMPTS = 100

-- Calls attempt() until it returns a drill, which every kind needs because random spots can be too close to call.
function search.first(kind, attempt)
    for _ = 1, MAX_ATTEMPTS do
        local drill = attempt()
        if drill then
            return drill
        end
    end
    error(kind .. ": no clear spot found in " .. MAX_ATTEMPTS .. " attempts")
end

return search
