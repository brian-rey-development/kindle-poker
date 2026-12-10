local clock = {}

local time

local DAYS_PER_YEAR = 365

function clock.now_ms()
    time = time or require("ui/time")
    return time.to_ms(time.monotonic())
end

local function leap_days_before(year)
    local last = year - 1
    return math.floor(last / 4) - math.floor(last / 100) + math.floor(last / 400)
end

-- A calendar date as a number that grows by one each day. It is counted from the date itself, because going
-- through seconds skips or repeats a day at a daylight saving change in some time zones.
function clock.day_number(date)
    return DAYS_PER_YEAR * date.year + leap_days_before(date.year) + date.yday
end

-- The local calendar day. now_ms restarts with the device, so it cannot count days.
function clock.today()
    return clock.day_number(os.date("*t"))
end

return clock
