local clock = {}

-- A clock that moves one millisecond per read, so equity runs stop on their sample cap and stay reproducible.
function clock.stepping()
    local now = 0
    return {
        now_ms = function()
            now = now + 1
            return now
        end,
    }
end

return clock
