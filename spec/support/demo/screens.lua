local controls = require("poker/ui/controls")
local demo_frames = require("support/demo/frames")
local gallery = require("support/gallery")
local interaction = require("poker/ui/interaction")
local live = require("poker/academy/live")
local table_layout = require("poker/ui/table_layout")
local play_env = require("support/play_env")
local presenter = require("poker/ui/presenter")
local render = require("support/render")
local ui_env = require("support/ui_env")

-- Every screen the game can show, in one language, as the values a reader sees: page models, arranged pages and
-- table models. The language specs scan the texts in them.
local screens = {}

local HUB_PAGES = {
    "home", "session_end", "career_over", "hall", "academy", "practice", "profile", "stats", "games", "history",
    "settings", "library",
}
local LIVE_HANDS = 6
local STREETS = 4
local KINDLE = render.SCREENS[1]
local ASSET_REF = "assets/"
local PRIMITIVES = "primitives"
local STAKE_BACKER = "ch_001"
-- Keys whose strings are ids, styles and targets. Every other string a screen carries is a text to read.
local NON_TEXT = {
    id = true, kind = true, style = true, align = true, size = true, ink = true, icon = true, action_icon = true,
    illustration = true,
    portrait = true, character_id = true, venue_id = true, to = true, reset = true, effect = true, view = true,
    key = true, label_key = true, glyph = true, type = true, state = true, status = true, mode = true,
    family = true, module = true, mark = true, stage = true,
}
-- A block's own id fields and the engine events a table model carries along.
local NON_TEXT_OF_KIND = { session = { caption = true } }
local SKIPPED = { pending_events = true }

local function is_array_of_strings(value)
    if #value == 0 then return false end
    for _, item in ipairs(value) do
        if type(item) ~= "string" then return false end
    end
    return true
end

local function keep(out, text, key, kind)
    if NON_TEXT[key] or (NON_TEXT_OF_KIND[kind] or {})[key] then return end
    local index = #out.texts + 1
    out.texts[index], out.keys[index] = text, key
end

-- Wrapped lines of one paragraph read as one text, so a marker may open on a line and close on another.
local function scan(value, out, key, kind)
    if type(value) == "string" then
        keep(out, value, key, kind)
    elseif type(value) == "table" and is_array_of_strings(value) then
        keep(out, table.concat(value, " "), key, kind)
    elseif type(value) == "table" then
        local own_kind = type(value.kind) == "string" and value.kind or kind
        for child_key, child in pairs(value) do
            if not SKIPPED[child_key] then
                scan(child, out, type(child_key) == "string" and child_key or key, own_kind)
            end
        end
    end
    return out
end

local function add(out, name, value)
    out[#out + 1] = scan(value, { name = name, texts = {}, keys = {} })
end

local function hub_pages(env, game, out)
    local api = env.gateway(game)
    for _, name in ipairs(HUB_PAGES) do add(out, name, env.page(api, name)) end
    for _, character in ipairs(env.library.all(env.language)) do
        add(out, "character " .. character.id, env.page(api, "character", { character_id = character.id }))
    end
    for _, venue in ipairs(env.venues.all(env.language)) do
        add(out, "venue " .. venue.id, env.page(api, "venue", { venue_id = venue.id }))
    end
    return api
end

local function replay_pages(env, api, game, out)
    local record = game:records()[2]
    local nav = env.navigator(api, "hand", { id = record.id })
    for street = 1, STREETS do
        add(out, "replay street " .. street, nav:page())
        nav:press({ id = "street_next" })
    end
end

local function live_pages(env, api, out)
    for _, family in ipairs(live.FAMILIES) do
        local args = { mode = "skill", family = family }
        local nav = env.navigator(api, "puzzle", args)
        add(out, family, nav:page())
        for _, option in ipairs(nav:frame().data.exercise.steps[1].options) do
            local answered = env.navigator(api, "puzzle", { mode = "skill", family = family })
            answered:press({ id = "opt:" .. option.id })
            add(out, family .. " answered " .. option.id, answered:page())
            answered:press({ id = "solve" })
            add(out, family .. " solved " .. option.id, answered:page())
        end
    end
end

local function gallery_pages(env, out)
    for _, entry in ipairs(gallery.scenes(env.source)) do
        if entry.name ~= PRIMITIVES then
            add(out, "scene " .. entry.name, gallery.page_of(entry, env.t))
            for _, rendered in ipairs(render.all_pages(entry, env.t, KINDLE, ASSET_REF)) do
                add(out, "layout " .. entry.name .. " p" .. rendered.index, rendered.arranged)
            end
        end
    end
end

local function table_screen(model)
    local l = table_layout.compute({ width = KINDLE.width, height = KINDLE.height, dpi = KINDLE.dpi,
        opponents = #model.seats })
    local state = interaction.new()
    return { model = model, controls = controls.build(l, model, state) }
end

local function table_pages(env, out)
    local frames = { demo_frames.frames(), demo_frames.tournament_frames() }
    local count = 0
    for _, group in ipairs(frames) do
        for _, frame in ipairs(group) do
            count = count + 1
            local model = presenter.table_model(frame.session, frame.state,
                { t = env.t, coach = true, amounts = "money" }, frame.turn)
            add(out, "table frame " .. count, table_screen(model))
        end
    end
    for index, model in ipairs(ui_env.table_models(env, LIVE_HANDS)) do
        add(out, "live table " .. index, table_screen(model))
    end
end

-- The list of { name, texts, keys }, where keys[i] is the field that holds texts[i].
-- The caller picks the language with ui_env.for_language first.
function screens.collect(env)
    local out = {}
    local game = ui_env.played_game(LIVE_HANDS)
    local api = hub_pages(env, game, out)
    replay_pages(env, api, game, out)
    live_pages(env, api, out)
    add(out, "stake", env.page(env.gateway(play_env.new_game(play_env.offered_backend(STAKE_BACKER))), "stake"))
    gallery_pages(env, out)
    table_pages(env, out)
    return out
end

return screens
