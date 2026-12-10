local drill_model = require("poker/ui/models/drill")
local drills = require("poker/coach/drills")
local rng = require("poker/core/rng")
local translator = require("support/demo/translator")

local CARD_FIELDS = { "a", "b", "hole", "board" }
local SEED = 7

local function drawn_cards(page)
    local drawn = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == "cards" then
            for _, card in ipairs(block.cards) do drawn[card] = true end
        end
    end
    return drawn
end

-- Built with the real generators, so a screen that reads a field no generator writes fails here.
describe("the cards of a drill", function()
    local t = translator.new("es")

    for _, kind in ipairs(drills.KINDS) do
        it("are all drawn for " .. kind, function()
            local drill = assert(drills.generate(kind, rng.new(SEED)))
            local drawn = drawn_cards(drill_model.page(drill_model.initial({}), { drill = drill }, t))
            for _, field in ipairs(CARD_FIELDS) do
                for _, card in ipairs(drill.spot[field] or {}) do
                    assert.is_true(drawn[card], field .. " card is missing")
                end
            end
        end)
    end
end)
