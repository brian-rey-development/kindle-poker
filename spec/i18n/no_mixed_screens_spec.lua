local demo_frames = require("support/demo/frames")
local library = require("poker/ai/library")
local format = require("poker/ui/format")
local pseudo = require("support/demo/pseudo")
local random_play = require("support/random_play")
local screens = require("support/demo/screens")
local ui_env = require("support/ui_env")

random_play.install_evaluator()

local POSITIONS = { "BTN", "SB", "BB", "UTG", "HJ", "CO", "MP" }
local CURRENCY = "USD"
local RANKS, SUITS = "23456789TJQKA", "shdc"
local LETTER = "[%a\195][\128-\191]*"
local MULTIPLY, DIVIDE = "\195\151", "\195\183"
local SHOWN = 80

local function escaped(text)
    return (text:gsub("%W", "%%%0"))
end

local function names()
    local out = {}
    local people = { unpack(library.all()) }
    for _, seat in ipairs(demo_frames.frames()[1].session.roster) do people[#people + 1] = seat end
    for _, person in ipairs(people) do
        for word in (person.name .. " " .. format.first_name(person.name)):gmatch("%S+") do out[word] = true end
    end
    local list = {}
    for word in pairs(out) do list[#list + 1] = word end
    table.sort(list, function(a, b) return #a > #b end)
    return list
end

local NAMES = names()

local function outside_markers(text)
    local out, depth, position = {}, 0, 1
    while position <= #text do
        local mark = text:sub(position, position + 2)
        if mark == pseudo.OPEN then
            depth, position = depth + 1, position + 3
        elseif mark == pseudo.CLOSE then
            depth, position = math.max(depth - 1, 0), position + 3
        else
            if depth == 0 then out[#out + 1] = text:sub(position, position) end
            position = position + 1
        end
    end
    return table.concat(out)
end

local function without_allowed(text)
    for _, name in ipairs(NAMES) do text = text:gsub(escaped(name), " ") end
    for _, label in ipairs(POSITIONS) do text = text:gsub("%f[%a]" .. label .. "%f[%A]", " ") end
    text = text:gsub("%f[%a]" .. CURRENCY .. "%f[%A]", " ")
    text = text:gsub("%f[%w][" .. RANKS .. "][" .. SUITS .. "]%f[%W]", " ")
    return text
end

local function stray_letters(text)
    local rest = without_allowed(outside_markers(text)):gsub(MULTIPLY, " "):gsub(DIVIDE, " ")
    return rest:match(LETTER) and rest or nil
end

describe("the pseudo-locale render", function()
    local env

    setup(function() env = ui_env.for_language(ui_env.PSEUDO) end)
    teardown(ui_env.reset)

    it("puts every translated text of every screen inside markers", function()
        local pages = screens.collect(env)
        assert.is_true(#pages > 100)
        local found = {}
        for _, page in ipairs(pages) do
            for index, text in ipairs(page.texts) do
                if stray_letters(text) then
                    found[#found + 1] = page.name .. " [" .. page.keys[index] .. "]: " .. text:sub(1, SHOWN)
                end
            end
        end
        assert.are.same({}, found)
    end)

    it("catches a text that skipped the translation", function()
        assert.is_nil(stray_letters(pseudo.wrap("Pagar") .. " " .. pseudo.wrap("USD 1,20")))
        assert.is_truthy(stray_letters(pseudo.wrap("Pagar") .. " Fold"))
        assert.is_truthy(stray_letters("Fold"))
        assert.is_nil(stray_letters(pseudo.wrap("Una frase larga") .. " BTN Hugo Qh"))
        assert.is_nil(stray_letters("Hugo Pereyra"))
    end)
end)
