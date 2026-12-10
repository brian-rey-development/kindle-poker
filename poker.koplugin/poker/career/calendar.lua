local calendar = {}

local WEEK = 7
local FIRST_DAY = 1

calendar.FIRST_DAY = FIRST_DAY

function calendar.weekday(day)
    return (day - FIRST_DAY) % WEEK + 1
end

function calendar.is_open(venue, day)
    return venue.weekday == nil or calendar.weekday(day) == venue.weekday
end

return calendar
