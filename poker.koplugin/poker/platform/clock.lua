local clock = {}

local DEFAULT_STEP_MS = 1
local time

function clock.now_ms()
    time = time or require("ui/time")
    return time.to_ms(time.monotonic())
end

-- Moves step_ms on every read, so a run that ends on a deadline ends after the same number of reads.
function clock.stepping(step_ms)
    local now, step = 0, step_ms or DEFAULT_STEP_MS
    return {
        now_ms = function()
            now = now + step
            return now
        end,
    }
end

-- Never moves, so a run that has no other limit is bounded by its sample cap alone.
function clock.frozen(at_ms)
    local at = at_ms or 0
    return {
        now_ms = function()
            return at
        end,
    }
end

return clock
