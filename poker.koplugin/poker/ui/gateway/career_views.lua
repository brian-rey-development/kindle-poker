local busters = require("poker/career/busters")
local calendar = require("poker/career/calendar")
local kinds = require("poker/core/engine/kinds")
local ladder = require("poker/career/ladder")
local opportunity = require("poker/career/opportunity")
local payouts = require("poker/career/payouts")
local regulars = require("poker/career/regulars")
local stage_goal = require("poker/career/stage_goal")
local stages = require("poker/career/stages")
local staking = require("poker/career/staking")
local tables = require("poker/career/tables")
local util = require("poker/core/util")

local career_views = {}

local EXAMPLE_MULTIPLE = 10

local function row_of(career, venue)
    local row = { venue = venue, free_entry = staking.covers(career, venue) }
    local status = ladder.status(career, venue)
    if status == ladder.LOCKED then
        row.locked, row.blocker = true, ladder.blockers(career, venue)[1]
    elseif status == ladder.SHORT then
        row.short_by = venue.buy_in.min - career.bankroll
    elseif status == ladder.TODAY then
        row.today = true
    end
    return row
end

local function venue_rows(career, venues)
    local rows = {}
    for index, venue in ipairs(util.sorted_copy(venues, ladder.order(career))) do
        rows[index] = row_of(career, venue)
    end
    return rows
end

local function invitation_of(career, venues)
    local event, venue = opportunity.invitation(career, venues)
    return venue and { venue = venue, host = event.character_id } or nil
end

local function tournament_of(career, venues)
    local venue = opportunity.todays_tournament(career, venues)
    return venue and { venue = venue, free_entry = staking.covers(career, venue) } or nil
end

-- Everything the home screens read is worked out here, so the models only shape what they are given.
function career_views.home(base)
    local career, venues = base.career, base.venues
    return {
        career = career, resume = base.resume, by_id = base.by_id,
        weekday = calendar.weekday(career.day), next_weekday = calendar.weekday(career.day + 1),
        stage_id = stages.of(career.peak_bankroll), stake_offered = staking.is_offered(career),
        goal = stage_goal.of(career, venues), rows = venue_rows(career, venues),
        invitation = invitation_of(career, venues), tournament = tournament_of(career, venues),
        best_table = opportunity.best_table(career, venues),
    }
end

local function payout_of(venue)
    if not kinds.is_tournament(venue) then return nil end
    return { places = payouts.places(venue), first_prize = payouts.prize(venue, payouts.FIRST_PLACE) }
end

function career_views.venue(base)
    local career, venue = base.career, base.venue
    return util.merge(base, {
        staked = staking.covers(career, venue), locked = not ladder.is_unlocked(career, venue),
        closed = not calendar.is_open(venue, career.day), blockers = ladder.blockers(career, venue),
        default_buy_in = tables.default_buy_in(venue), payout = payout_of(venue),
    })
end

function career_views.stake(base)
    local prize = base.stake.entry * EXAMPLE_MULTIPLE
    local mine, backer = staking.split(prize)
    return util.merge(base, {
        own_share = 1 - staking.BACKER_SHARE, example = { prize = prize, mine = mine, backer = backer },
    })
end

local function entry_of(book, met, character)
    local record = met[character.id]
    return { character = character, record = record, places = not record and book.places(character) or nil }
end

function career_views.library(base)
    local book, entries = regulars.book(base.venues), {}
    for index, character in ipairs(book.order(base.characters, base.met)) do
        entries[index] = entry_of(book, base.met, character)
    end
    return { entries = entries }
end

local function with_buster(summary)
    local id, count = busters.top(summary.busted_by)
    return util.merge(summary, { buster_id = id, buster_count = count })
end

function career_views.career_over(base)
    return util.merge(base, { summary = with_buster(base.summary) })
end

function career_views.hall(base)
    local careers = {}
    for index, summary in ipairs(base.careers) do careers[index] = with_buster(summary) end
    return util.merge(base, { careers = careers })
end

return career_views
