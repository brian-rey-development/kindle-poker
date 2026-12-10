local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local news = require("poker/career/news")
local stages = require("poker/career/stages")

local lines = {}

local FIRST_PLACE = 1

function lines.weekday(t, number)
    return t("ui.weekday." .. number)
end

function lines.weekday_of(t, day)
    return lines.weekday(t, calendar.weekday(day))
end

function lines.stage(t, career)
    return t("ui.home.stage_line", {
        stage = t("ui.stage." .. stages.of(career.peak_bankroll)), points = format.chips(career.reputation),
    })
end

function lines.next_stage(t, career)
    local following = stages.next(career.peak_bankroll)
    if not following then return t("ui.home.top_stage") end
    return t("ui.home.next_stage", { stage = t("ui.stage." .. following.id), amount = common.money(following.floor) })
end

function lines.first_name(characters, id)
    local character = characters[id]
    return character and format.first_name(character.name) or ""
end

local function venue_of(venues, id)
    for _, venue in ipairs(venues) do
        if venue.id == id then return venue end
    end
    return { id = id, name = id }
end

local function venue_name(venues, id)
    return venue_of(venues, id).name
end

local function result_text(t, event, venues)
    local params = {
        place = format.chips(event.placement), field = format.chips(event.field), prize = common.money(event.prize),
        venue = venue_name(venues, event.venue_id),
    }
    if event.placement == FIRST_PLACE then return t("ui.event.result_win", params) end
    return t(event.prize > 0 and "ui.event.result_cash" or "ui.event.result_none", params)
end

local function staked_suffix(t, event, characters)
    if not (event.backer_share and event.backer_share > 0) then return "" end
    return " " .. t("ui.event.staked_suffix",
        { name = lines.first_name(characters, event.backer), share = common.money(event.backer_share) })
end

local RENDERERS = {
    invited = function(t, event, data)
        return t("ui.event.invited", { name = lines.first_name(data.by_id, event.character_id),
            venue = venue_name(data.venues, event.venue_id) })
    end,
    venue_unlocked = function(t, event, data)
        return t("ui.event.venue_unlocked", { venue = venue_name(data.venues, event.venue_id) })
    end,
    stage_up = function(t, event)
        return t("ui.event.stage_up", { stage = t("ui.stage." .. event.stage) })
    end,
    tournament_result = function(t, event, data)
        return result_text(t, event, data.venues) .. staked_suffix(t, event, data.by_id)
    end,
}

function lines.events(t, data)
    local out = {}
    for _, event in ipairs(news.recent(data.career)) do
        local render = RENDERERS[event.type]
        if render then out[#out + 1] = render(t, event, data) end
    end
    return out
end

function lines.stake(t, data)
    local stake = data.career.stake
    if not (stake and stake.phase == "active") then return nil end
    local venue = venue_of(data.venues, stake.venue_id)
    return t("ui.home.stake_active", {
        name = lines.first_name(data.by_id, stake.backer), venue = venue.name,
        weekday = lines.weekday(t, venue.weekday or calendar.weekday(data.career.day)),
    })
end

return lines
