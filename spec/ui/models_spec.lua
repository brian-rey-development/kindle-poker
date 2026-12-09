local career_over = require("poker/ui/models/career_over")
local demo_career = require("support/demo/career")
local demo_gateway = require("support/demo/gateway")
local drill_model = require("poker/ui/models/drill")
local hand_model = require("poker/ui/models/hand")
local home = require("poker/ui/models/home")
local translator = require("support/demo/translator")
local library = require("poker/ui/models/library")
local replay = require("poker/ui/models/replay")
local session_end = require("poker/ui/models/session_end")
local settings = require("poker/ui/models/settings")
local stats = require("poker/ui/models/stats")
local venue_model = require("poker/ui/models/venue")

local t = translator.new("es")
local gateway = demo_gateway.new()

local function load(name, args)
    return gateway.load(name, args)
end

local function blocks_of(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

local function find(page, predicate)
    for _, block in ipairs(page.blocks) do
        if predicate(block) then return block end
    end
    return nil
end

describe("home", function()
    it("puts the bankroll first and lists unlocked venues before locked ones with their prices", function()
        local data = load("home")
        local page = home.page({}, data, t)
        assert.are.equal("USD 785,00", page.blocks[1].value)
        assert.are.equal("812 manos · pico USD 1.240,50 · 14 días", page.blocks[1].sub)
        local rows = blocks_of(page, "row")
        assert.are.equal("Bar El Farol", rows[1].title)
        assert.are.equal("USD 0,25/0,50", rows[1].trail)
        assert.are.equal("Buy-in USD 20,00 a USD 50,00", rows[1].detail)
        assert.are.same({ to = "venue", args = { venue_id = "bar" } }, rows[1].go)
        local locked = find(page, function(block) return block.locked end)
        assert.are.equal("Casino Cordillera", locked.title)
        assert.are.equal("USD 1.000,00", locked.trail)
        assert.is_nil(locked.go)
    end)

    it("offers the table in progress as a filled button and the six entries in the dock", function()
        local page = home.page({}, load("home"), t)
        local resume = blocks_of(page, "button")[1]
        assert.are.equal("Seguir en Club Social 9 de Julio", resume.label)
        assert.are.equal("Mano 24 · USD 98,40 en fichas", resume.detail)
        assert.are.equal(6, #page.dock.items)
        assert.are.equal("library", page.dock.items[1].go.to)
    end)

    it("says how much is missing for an unlocked venue the bankroll cannot afford", function()
        local data = load("home")
        data.career.bankroll = 1500
        local rows = blocks_of(home.page({}, data, t), "row")
        assert.are.equal("Te faltan USD 5,00 para el buy-in", rows[1].detail)
    end)

    it("drops the days when the career has no clock yet", function()
        local data = load("home")
        data.days, data.resume = nil, nil
        local page = home.page({}, data, t)
        assert.are.equal("812 manos · pico USD 1.240,50", page.blocks[1].sub)
        assert.are.equal(0, #blocks_of(page, "button"))
    end)
end)

describe("venue sheet", function()
    local function sheet(venue_id, bankroll)
        local data = load("venue", { venue_id = venue_id })
        data.career.bankroll = bankroll or data.career.bankroll
        return data, venue_model.initial({}, data)
    end

    it("starts at 100 big blinds clamped to the venue and the bankroll", function()
        local _, bar = sheet("bar", 100000)
        assert.are.equal(5000, bar.amount)
        local _, club = sheet("club", 10000)
        assert.are.equal(10000, club.amount)
    end)

    it("steps by ten big blinds, never below the minimum or above what the bankroll covers", function()
        local data, state = sheet("casino_1_2", 14000)
        assert.are.equal(14000, state.amount)
        local down = venue_model.press(state, data, "buyin_down")
        assert.are.equal(12000, down.amount)
        assert.are.equal(10000, venue_model.press(down, data, "buyin_down").amount)
        assert.are.equal(8000, venue_model.press({ amount = 8000 }, data, "buyin_down").amount)
        assert.are.equal(14000, venue_model.press({ amount = 13000 }, data, "buyin_up").amount)
    end)

    it("shows what stays in the bankroll and sits down with the chosen amount", function()
        local data, state = sheet("club", 78500)
        local page = venue_model.page(state, data, t)
        local stepper = blocks_of(page, "stepper")[1]
        assert.are.equal("USD 160,00", stepper.value)
        assert.are.equal("Te quedan USD 625,00 en la banca", stepper.sub)
        assert.are.equal("Sentarse con USD 160,00", page.footer[1].label)
        local _, outcome = venue_model.press(state, data, "sit")
        assert.are.same({ effect = "sit", venue_id = "club", amount = 16000 }, outcome)
    end)

    it("blocks sitting when the bankroll is under the minimum and says by how much", function()
        local data, state = sheet("club", 900)
        local page = venue_model.page(state, data, t)
        assert.is_nil(page.footer)
        assert.are.equal(0, #blocks_of(page, "stepper"))
        local warning = find(page, function(block) return block.text and block.text:find("Te faltan") end)
        assert.are.equal("Te faltan USD 71,00 para sentarte. Tu banca es de USD 9,00.", warning.text)
    end)

    it("has no stepper for a tournament with a fixed entry", function()
        local data, state = sheet("torneo_casino", 90000)
        local page = venue_model.page(state, data, t)
        assert.are.equal(0, #blocks_of(page, "stepper"))
        assert.are.equal("Sentarse con USD 275,00", page.footer[1].label)
    end)

    it("names a few regulars you met and counts the rest as unknown", function()
        local data, state = sheet("bar")
        local page = venue_model.page(state, data, t)
        local names = find(page, function(block) return block.text and block.text:find(" más$") end)
        assert.is_truthy(names)
        local rake_data = load("venue", { venue_id = "casino_1_2" })
        local rake = find(venue_model.page(venue_model.initial({}, rake_data), rake_data, t), function(block)
            return block.label == "Rake"
        end)
        assert.are.equal("10%, tope USD 4,00", rake.value)
    end)
end)

describe("session end", function()
    it("reports the net of the session against what was brought to the table", function()
        local data = load("session_end")
        assert.are.equal(2850, session_end.net(data))
        local hero = blocks_of(session_end.page({}, data, t), "hero")[1]
        assert.are.equal("+USD 28,50", hero.value)
        assert.are.equal("Llevaste USD 100,00 y volviste con USD 128,50", hero.sub)
        data.chips = 4000
        assert.are.equal("-USD 60,00", blocks_of(session_end.page({}, data, t), "hero")[1].value)
    end)
end)

describe("career over", function()
    it("summarises the career and names who busted you most, breaking ties by id", function()
        assert.are.same({ "ch_002", 4 }, { career_over.top_buster({ ch_002 = 4, ch_004 = 2 }) })
        assert.are.same({ "ch_001", 3 }, { career_over.top_buster({ ch_002 = 3, ch_001 = 3 }) })
        local page = career_over.page({}, load("career_over"), t)
        local facts = blocks_of(page, "fact")
        local values = {}
        for _, fact in ipairs(facts) do values[fact.label] = fact.value end
        assert.are.equal("USD 1.240,50", values["Banca máxima"])
        assert.are.equal("USD 312,00", values["Pozo más grande"])
        assert.are.equal("14 días", values["Días que aguantaste"])
        assert.are.equal("Marcelo Ibáñez, 4 veces", values["Quien más te fundió"])
        assert.are.equal("new_career", page.footer[2].go.effect)
    end)

    it("copes with a career nobody busted", function()
        local data = load("career_over")
        data.summary.busted_by = {}
        local facts = blocks_of(career_over.page({}, data, t), "fact")
        assert.are.equal("Nadie en particular", facts[#facts].value)
    end)
end)

describe("library", function()
    it("shows met characters first with their record and hides the rest behind ??? and the venue", function()
        local page = library.page({}, load("library"), t)
        local rows = blocks_of(page, "row")
        assert.are.equal(100, #rows)
        assert.are.equal("Conocés a 16 de 100", page.blocks[1].sub)
        assert.is_truthy(rows[1].go)
        assert.is_truthy(rows[1].trail:find("USD"))
        local locked = rows[#rows]
        assert.are.equal("???", locked.title)
        assert.is_nil(locked.go)
        assert.is_nil(locked.trail)
        assert.is_truthy(locked.detail:find("^Aparece en "))
        local last_met = rows[16]
        assert.is_truthy(last_met.go)
        assert.are.equal("???", rows[17].title)
        assert.is_truthy(rows[17].detail:find("^Aparece en Bar El Farol"))
    end)

    it("shows who the character is, your record and only what you saw of how they play", function()
        local data = load("character", { character_id = "ch_004" })
        local page = require("poker/ui/models/character").page({}, data, t)
        local values = {}
        for _, fact in ipairs(blocks_of(page, "fact")) do values[fact.label] = fact.value end
        assert.are.equal("19 años", values["Edad"])
        assert.are.equal("+USD 11,76", values["Resultado"])
        assert.are.equal("18", values["Manos vistas"])
        assert.are.equal("33%", values["Entra a jugar (VPIP)"])
        assert.are.equal("2,1", values["Agresión"])
        assert.is_nil(values["Dificultad"])
        local small = find(page, function(block) return block.text and block.text:find("^Pocas manos") end)
        assert.is_not_nil(small)
    end)

    it("says so when you have not seen this character play yet", function()
        local data = load("character", { character_id = "ch_004" })
        data.observed = { hands = 0 }
        local page = require("poker/ui/models/character").page({}, data, t)
        assert.is_not_nil(find(page, function(block) return block.text and block.text:find("^Todavía no jugaste") end))
        assert.is_nil(find(page, function(block) return block.label == "Entra a jugar (VPIP)" end))
    end)
end)

describe("training", function()
    local data = load("drill", { kind = "pot_odds" })

    it("answers with the correct number and the explanation, and keeps a tally across drills", function()
        local state = drill_model.initial({ done = 3, correct = 2 }, data)
        local question = drill_model.page(state, data, t)
        assert.are.equal(2, #blocks_of(question, "button"))
        local after = drill_model.press(state, data, "opt:call")
        assert.are.equal("feedback", after.phase)
        assert.are.equal(4, after.done)
        assert.are.equal(3, after.correct)
        local feedback = drill_model.page(after, data, t)
        local texts = {}
        for _, block in ipairs(blocks_of(feedback, "text")) do texts[#texts + 1] = block.text end
        assert.is_truthy(table.concat(texts, "|"):find("Correcto", 1, true))
        assert.is_truthy(table.concat(texts, "|"):find("La respuesta era pagar", 1, true))
        assert.is_truthy(table.concat(texts, "|"):find("21%", 1, true))
        local _, outcome = drill_model.press(after, data, "next")
        assert.are.same({ effect = "next_drill", kind = "pot_odds", done = 4, correct = 3 }, outcome)
    end)

    it("counts a wrong answer without raising the correct tally and ignores a second tap", function()
        local state = drill_model.initial({}, data)
        local wrong = drill_model.press(state, data, "opt:fold")
        assert.are.equal(1, wrong.done)
        assert.are.equal(0, wrong.correct)
        assert.are.equal(wrong, drill_model.press(wrong, data, "opt:call"))
    end)
end)

describe("stats", function()
    it("formats the metrics with one decimal for ratios and percent for rates, and a dash when missing", function()
        local data = load("stats")
        local page = stats.page({}, data, t)
        local values = {}
        for _, block in ipairs(blocks_of(page, "stat")) do values[block.label] = block.value end
        assert.are.same({ ["bb/100"] = "+4,8", VPIP = "26%", PFR = "19%", ["Agresión"] = "2,4", WTSD = "27%",
            ["Precisión"] = "71%" }, values)
        data.metrics = { hands = 0 }
        assert.are.equal("-", blocks_of(stats.page({}, data, t), "stat")[1].value)
    end)

    it("accumulates winnings and thins long series to a drawable size", function()
        assert.are.same({ 100, 50, 150 }, stats.cumulative({ 100, -50, 100 }))
        local long = stats.cumulative(demo_career.series())
        local thin = stats.thin(long)
        assert.are.equal(240, #thin)
        assert.are.equal(long[1], thin[1])
        assert.are.equal(long[#long], thin[#thin])
    end)
end)

describe("hand replay", function()
    local record = require("support/demo/records").hand_record()

    it("walks the hand street by street with the pot at the close of each one", function()
        local run = replay.build(record, 1)
        assert.are.equal(4, #run.streets)
        assert.are.same({ 350, 1550, 1550, 2450 }, {
            run.streets[1].pot, run.streets[2].pot, run.streets[3].pot, run.streets[4].pot })
        assert.are.equal(3, #run.streets[2].board)
        assert.are.equal(-750, run.net)
    end)

    it("attaches the coach verdict to the street where the decision happened", function()
        local data = { record = record }
        local flop = hand_model.page({ street = 2 }, data, t)
        local decision = find(flop, function(block) return block.text and block.text:find("^Elegiste") end)
        assert.are.equal("Elegiste pagar. Decisión dudosa.", decision.text)
        local last = hand_model.page({ street = 4 }, data, t)
        local final = find(last, function(block) return block.text and block.text:find("^Perdiste") end)
        assert.are.equal("Perdiste USD 7,50", final.text)
    end)

    it("never steps past the first or last street", function()
        local data = { record = record }
        assert.are.equal(1, hand_model.press({ street = 1 }, data, "street_prev").street)
        assert.are.equal(4, hand_model.press({ street = 4 }, data, "street_next").street)
        assert.are.equal(3, hand_model.press({ street = 2 }, data, "street_next").street)
    end)
end)

describe("settings", function()
    it("flips a preference through an effect and leaves the language read only", function()
        local data = load("settings")
        local page = settings.page({}, data, t)
        local rows = blocks_of(page, "row")
        assert.are.equal("Sí", rows[1].trail)
        assert.are.equal("Español", rows[3].trail)
        assert.is_nil(rows[3].id)
        local _, outcome = settings.press({}, data, "toggle:coach")
        assert.are.same({ effect = "set_preference", key = "coach", value = false }, outcome)
    end)
end)
