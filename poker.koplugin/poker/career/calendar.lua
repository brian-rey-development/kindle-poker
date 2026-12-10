local calendar = {}

local WEEK = 7
local FIRST_DAY = 1

calendar.WEEK = WEEK
calendar.FIRST_DAY = FIRST_DAY

function calendar.weekday(day)
    return (day - FIRST_DAY) % WEEK + 1
end

function calendar.is_open(venue, day)
    return venue.weekday == nil or calendar.weekday(day) == venue.weekday
end

function calendar.days_until(venue, day)
    if venue.weekday == nil then
        return 0
    end
    return (venue.weekday - calendar.weekday(day)) % WEEK
end

return calendar
