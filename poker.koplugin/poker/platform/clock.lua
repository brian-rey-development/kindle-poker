local time = require("ui/time")

local clock = {}

function clock.now_ms()
    return time.to_ms(time.monotonic())
end

return clock
