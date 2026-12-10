local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local lines = require("poker/ui/models/lines")
local news = require("poker/career/news")
local staking = require("poker/career/staking")

local opportunity = {}

local SAFE_BUY_INS = 5
local TOURNAMENT_SHARE = 5

function opportunity.is_unlocked(career, venue)
    return career.unlocked_venues[venue.id] == true or staking.covers(career, venue)
end

local function can_enter(career, venue)
    if staking.covers(career, venue) then return true end
    return career.bankroll >= venue.buy_in.min * TOURNAMENT_SHARE
end

local function resume_button(t, data)
    local resume = data.resume
    if not resume then return nil end
    return {
        kind = "button", style = "filled", label = t("ui.home.resume", { venue = resume.venue_name }),
        detail = t("ui.home.resume_detail", { hand = resume.hand_number, chips = common.money(resume.chips) }),
        go = { effect = "resume" },
    }
end

local function stake_button(t, data)
    if not staking.is_offered(data.career) then return nil end
    return {
        kind = "button", style = "filled", label = t("ui.home.stake_offer"), detail = t("ui.home.stake_offer_detail"),
        go = common.go("stake"),
    }
end

local function invited_button(t, data)
    local by_venue = common.index_by(data.venues, "id")
    for _, event in ipairs(news.recent(data.career)) do
        local venue = event.type == "invited" and by_venue[event.venue_id]
        if venue and opportunity.is_unlocked(data.career, venue) and data.career.bankroll >= venue.buy_in.min then
            return {
                kind = "button", style = "filled", label = t("ui.home.opp.invited", { venue = venue.name }),
                detail = t("ui.home.opp.invited_detail", {
                    name = lines.full_name(data.by_id, event.character_id), stakes = common.stakes(venue),
                    low = common.money(venue.buy_in.min),
                }),
                go = common.go("venue", { venue_id = venue.id }),
            }
        end
    end
    return nil
end

local function entry_amount(t, career, venue)
    if staking.covers(career, venue) then return t("ui.venue.free_entry") end
    return common.money(venue.buy_in.min)
end

local function better_tournament(career, candidate, best)
    if not best then return true end
    if staking.covers(career, candidate) ~= staking.covers(career, best) then
        return staking.covers(career, candidate)
    end
    return candidate.buy_in.min > best.buy_in.min
end

function opportunity.todays_tournament(data)
    local best
    for _, venue in ipairs(data.venues) do
        local playable = common.is_tournament(venue) and opportunity.is_unlocked(data.career, venue)
            and calendar.is_open(venue, data.career.day) and can_enter(data.career, venue)
        if playable and better_tournament(data.career, venue, best) then best = venue end
    end
    return best
end

local function tournament_button(t, data)
    local venue = opportunity.todays_tournament(data)
    if not venue then return nil end
    return {
        kind = "button", style = "filled", label = t("ui.home.opp.enter", { venue = venue.name }),
        detail = t("ui.home.tournament_field", {
            amount = entry_amount(t, data.career, venue), players = common.players(venue.field),
        }),
        go = common.go("venue", { venue_id = venue.id }),
    }
end

local function better_table(career, candidate, best)
    if not best then return true end
    local safe = career.bankroll >= candidate.buy_in.max * SAFE_BUY_INS
    local best_safe = career.bankroll >= best.buy_in.max * SAFE_BUY_INS
    if safe ~= best_safe then return safe end
    return candidate.big_blind > best.big_blind
end

function opportunity.best_table(data)
    local best
    for _, venue in ipairs(data.venues) do
        local playable = not common.is_tournament(venue) and opportunity.is_unlocked(data.career, venue)
            and data.career.bankroll >= venue.buy_in.min
        if playable and better_table(data.career, venue, best) then best = venue end
    end
    return best
end

local function sooner(career, candidate, best)
    if not best then return true end
    local days, best_days = calendar.days_until(candidate, career.day), calendar.days_until(best, career.day)
    if days ~= best_days then return days < best_days end
    return candidate.buy_in.min > best.buy_in.min
end

function opportunity.next_tournament(data)
    local today = opportunity.todays_tournament(data)
    if today then return today end
    local best
    for _, venue in ipairs(data.venues) do
        local open = common.is_tournament(venue) and opportunity.is_unlocked(data.career, venue)
        if open and sooner(data.career, venue, best) then best = venue end
    end
    return best
end

local function table_button(t, data)
    local venue = opportunity.best_table(data)
    if not venue then return nil end
    return {
        kind = "button", style = "filled", label = t("ui.home.sit", { venue = venue.name }),
        detail = t("ui.home.sit_detail", {
            stakes = common.stakes(venue), low = common.money(venue.buy_in.min), high = common.money(venue.buy_in.max),
        }),
        go = common.go("venue", { venue_id = venue.id }),
    }
end

local PICKERS = {
    { id = "resume", build = resume_button },
    { id = "stake", build = stake_button },
    { id = "invited", build = invited_button },
    { id = "tournament", build = tournament_button },
    { id = "table", build = table_button },
}

function opportunity.pick(t, data)
    for _, picker in ipairs(PICKERS) do
        local block = picker.build(t, data)
        if block then return block, picker.id end
    end
    return nil, nil
end

return opportunity
