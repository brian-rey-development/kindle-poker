local clock = {}

local time

function clock.now_ms()
    time = time or require("ui/time")
    return time.to_ms(time.monotonic())
end

return clock
