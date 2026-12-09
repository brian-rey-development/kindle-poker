local cards = require("poker/core/cards")
local characters = require("poker/ai/data/characters")
local venues = require("poker/career/data/venues")

local demo_career = {}

local FIRST_MET_VENUES = { bar = true, club = true, casino_1_2 = true }
local MET_LIMIT = 16
local SERIES_HANDS = 320
local LCG_MUL, LCG_ADD, LCG_MOD = 1103515245, 12345, 2147483648
local BASE_PROFILES = {
    rock = { vpip = 0.14, aggression = 0.35, bluff = 0.05, call_down = 0.3, fold_to_pressure = 0.7, tilt = 0.1 },
    tag = { vpip = 0.22, aggression = 0.7, bluff = 0.15, call_down = 0.3, fold_to_pressure = 0.5, tilt = 0.2 },
    lag = { vpip = 0.38, aggression = 0.75, bluff = 0.3, call_down = 0.4, fold_to_pressure = 0.3, tilt = 0.3 },
    station = { vpip = 0.5, aggression = 0.2, bluff = 0.08, call_down = 0.8, fold_to_pressure = 0.2, tilt = 0.2 },
    maniac = { vpip = 0.65, aggression = 0.9, bluff = 0.4, call_down = 0.5, fold_to_pressure = 0.1, tilt = 0.5 },
}
local HAND_SAMPLES = {
    { "Qh Qc", "Kh 9c 2d 2s 7d" }, { "As Kd", "7c 8d 9h" }, { "9s 9d", "Ad Kc 2h" }, { "Jh Td", "Js 4c 4d Th" },
    { "Ac 5c", "Kc 8c 2c 9d" }, { "8h 7h", "" }, { "Kc Kd", "Qs 7d 3h" }, { "6s 6d", "Ah 9c 5d 5h Tc" },
}

local function parse(text)
    return text == "" and {} or assert(cards.parse_list(text))
end

function demo_career.venues()
    return venues
end

function demo_career.characters()
    return characters
end

function demo_career.character_map()
    local out = {}
    for _, character in ipairs(characters) do out[character.id] = character end
    return out
end

local function met_records()
    local met, count = {}, 0
    for index, character in ipairs(characters) do
        local first = character.venues[1]
        if FIRST_MET_VENUES[first] and count < MET_LIMIT then
            count = count + 1
            met[character.id] = { hands = 12 + (index * 37) % 240, net = ((index * 7919) % 9000) - 3500 }
        end
    end
    return met
end

function demo_career.career()
    return {
        version = 1, id = "demo", seed = 7, bankroll = 78500, peak_bankroll = 124050, hands = 812,
        biggest_pot = 31200, unlocked_venues = { bar = true, club = true, casino_1_2 = true, torneo_casino = true },
        met = met_records(), trophies = {}, busted_by = { ch_002 = 4, ch_004 = 2 }, over = false,
    }
end

function demo_career.resume()
    return { venue_id = "club", venue_name = "Club Social 9 de Julio", chips = 9840, hand_number = 24 }
end

function demo_career.profile_for(character)
    local profile = {}
    for key, value in pairs(BASE_PROFILES[character.profile_id]) do
        profile[key] = math.max(0, math.min(1, value + (character.tweaks[key] or 0)))
    end
    return profile
end

function demo_career.hall()
    return {
        { peak_bankroll = 312000, hands = 2210, days = 41, busted_by = { ch_011 = 6 } },
        { peak_bankroll = 87500, hands = 640, days = 9, busted_by = { ch_004 = 3 } },
        { peak_bankroll = 21000, hands = 95, days = 2, busted_by = { ch_002 = 2 } },
    }
end

function demo_career.over_summary()
    return { bankroll = 350, peak_bankroll = 124050, hands = 812, biggest_pot = 31200, days = 14,
        busted_by = { ch_002 = 4, ch_004 = 2 } }
end

function demo_career.metrics()
    return { hands = 812, vpip = 0.26, pfr = 0.19, af = 2.4, wtsd = 0.27, bb_per_100 = 4.8, coach_accuracy = 0.71 }
end

function demo_career.series()
    local nets, seed = {}, 11
    for index = 1, SERIES_HANDS do
        seed = (seed * LCG_MUL + LCG_ADD) % LCG_MOD
        nets[index] = math.floor(seed / 65536) % 1400 - 560
    end
    return nets
end

function demo_career.summaries()
    local out = {}
    for index = 1, 36 do
        local sample = HAND_SAMPLES[(index - 1) % #HAND_SAMPLES + 1]
        out[index] = {
            hand_number = 100 - index, net = ((index * 4271) % 5200) - 2100,
            hero = parse(sample[1]), board = parse(sample[2]),
        }
    end
    return out
end

return demo_career
