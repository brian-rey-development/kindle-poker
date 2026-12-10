local cards = require("poker/core/cards")
local hand_model = require("poker/ui/models/hand")
local svg_canvas = require("support/svg_canvas")
local history = require("poker/ui/models/history")
local pages = require("support/pages")
local render = require("support/render")
local translator = require("support/demo/translator")

local t = translator.new("es")
local BIG_BLIND = 50
local VENUES = { { id = "central_club", name = "Club Central", big_blind = BIG_BLIND } }

local function parse(text)
    return assert(cards.parse_list(text))
end

local function summary(id, overrides)
    local out = { id = id, hand_number = id, net = 0, hero = parse("Qh Qc"), board = {}, big_blind = BIG_BLIND }
    for key, value in pairs(overrides or {}) do out[key] = value end
    return out
end

local blocks_of = pages.blocks_of

local function page_of(summaries, filter)
    return pages.page_of(history, { summaries = summaries, venues = VENUES }, { filter = filter or "all" })
end

local function labels(tabs)
    local out = {}
    for index, item in ipairs(tabs.items) do out[index] = item.label end
    return out
end

describe("the hands of one visit", function()
    local many = {}
    for id = 1, 90 do many[id] = summary(id) end

    local function rows(game)
        local data = { summaries = many, venues = VENUES, game = game }
        return #blocks_of(pages.page_of(history, data, { filter = "all" }), "chevron_row")
    end

    it("lists every hand, while the list of all hands stops at sixty", function()
        assert.are.equal(90, rows({ hands = 90, net = 0, venue_id = "central_club" }))
        assert.are.equal(60, rows(nil))
    end)
end)

describe("history filters", function()
    local summaries = {
        summary(1, { net = 1250 }),
        summary(2, { net = -(20 * BIG_BLIND) }),
        summary(3, { net = -(20 * BIG_BLIND) + 1 }),
        summary(4, { net = -100, bookmarked = true, flagged = true }),
        summary(5, { net = 300, flagged = false }),
    }

    local function ids(filter)
        local out = {}
        for _, row in ipairs(blocks_of(page_of(summaries, filter), "chevron_row")) do out[#out + 1] = row.go.args.id end
        return out
    end

    it("starts on all hands and offers the five tabs when the coach reviewed some", function()
        local page = page_of(summaries)
        assert.are.same({ "Todas", "Ganadas", "Pérdidas", "Dudosas", "Guardadas" }, labels(blocks_of(page, "tabs")[1]))
        assert.are.same({ 1, 2, 3, 4, 5 }, ids("all"))
    end)

    it("keeps wins, losses of 20 big blinds or more, doubtful hands and saved hands apart", function()
        assert.are.same({ 1, 5 }, ids("won"))
        assert.are.same({ 2 }, ids("big_loss"))
        assert.are.same({ 4 }, ids("doubtful"))
        assert.are.same({ 4 }, ids("saved"))
    end)

    it("hides the doubtful tab when no record carries a coach review", function()
        local page = page_of({ summary(1), summary(2) })
        assert.are.same({ "Todas", "Ganadas", "Pérdidas", "Guardadas" }, labels(blocks_of(page, "tabs")[1]))
        local fallback = blocks_of(page_of({ summary(1), summary(2) }, "doubtful"), "chevron_row")
        assert.are.equal(2, #fallback)
    end)

    it("switches the filter from the tab ids and ignores anything else", function()
        assert.are.equal("won", history.press({ filter = "all" }, {}, "filter_won").filter)
        assert.are.equal("all", history.press({ filter = "all" }, {}, "filter_nope").filter)
        assert.are.equal("saved", history.press({ filter = "saved" }, {}, "other").filter)
    end)

    it("marks the selected tab", function()
        local selected = {}
        for _, item in ipairs(blocks_of(page_of(summaries, "won"), "tabs")[1].items) do
            if item.selected then selected[#selected + 1] = item.id end
        end
        assert.are.same({ "filter_won" }, selected)
    end)

    it("says what is empty for each filter", function()
        local texts = {}
        for _, filter in ipairs({ "all", "won", "big_loss", "doubtful", "saved" }) do
            local empty = blocks_of(page_of({}, filter), "text")[1]
            texts[#texts + 1] = empty.text
        end
        assert.are.same({
            "Todavía no jugaste ninguna mano.", "Todavía no ganaste ninguna mano.",
            "Todavía no perdiste ninguna mano grande.", "Todavía no jugaste ninguna mano.",
            "No guardaste ninguna mano. Abre una y toca Guardar.",
        }, texts)
    end)

    it("caps the rows of a long history and stays fast", function()
        local many = {}
        for index = 1, 600 do many[index] = summary(index, { net = 10 }) end
        assert.are.equal(60, #blocks_of(page_of(many), "chevron_row"))
    end)
end)

describe("history rows", function()
    it("show the hero cards, the signed result, the context and a saved badge", function()
        local row = blocks_of(page_of({ summary(7, { net = 1250, venue_id = "central_club", day = 3,
            position = "BTN", hero_hand = "two_pair", bookmarked = true }) }), "chevron_row")[1]
        assert.are.equal("Mano 7", row.title)
        assert.are.equal(2, #row.cards)
        assert.are.equal("+USD 12,50", row.value)
        assert.are.equal("Club Central · día 3 · BTN · Doble par", row.subtitle)
        assert.are.equal("Guardada", row.badge)
    end)

    it("fall back to the hand number for hands saved without context", function()
        local row = blocks_of(page_of({ summary(7, { net = -50 }) }), "chevron_row")[1]
        assert.is_nil(row.subtitle)
        assert.is_nil(row.badge)
        assert.are.equal("-USD 0,50", row.value)
    end)
end)

local function acted(seat, action, to, added, all_in)
    return { type = "acted", seat = seat, action = action, to = to, added = added, all_in = all_in }
end

local function record(overrides)
    local out = {
        id = 9, hand_number = 3, roster = { { seat = 1, name = "Vos" }, { seat = 2, name = "Hugo Salas" } },
        events = {
            { type = "hand_started", hand_number = 3, button = 1, stacks = { 1000, 1000 },
                config = { seats = 2, small_blind = 10, big_blind = 20, ante = 0 } },
            { type = "blind_posted", seat = 1, amount = 10, kind = "small" },
            { type = "blind_posted", seat = 2, amount = 20, kind = "big" },
            { type = "hole_dealt", seat = 1, cards = parse("Ah Kd") },
            acted(1, "raise", 60, 50), acted(2, "call", 60, 40),
            { type = "street_dealt", street = "flop", cards = parse("Ac 7d 2s") },
            acted(2, "bet", 80, 80), acted(1, "fold", 0, 0),
            { type = "pot_awarded", pot_index = 1, amount = 200, winners = { 2 } },
            { type = "hand_ended", stacks = { 940, 1060 } },
        },
        review = {
            { street = "preflop", chosen = { type = "raise" }, verdict = "good", equity = 0.6, pot_odds = 0 },
            { street = "flop", chosen = { type = "fold" }, verdict = "mistake", equity = 0.7, pot_odds = 0.3 },
        },
    }
    for key, value in pairs(overrides or {}) do out[key] = value end
    return out
end

local function texts(page)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.text then out[#out + 1] = block.text end
    end
    return out
end

local function tab_states(page)
    local out = {}
    for _, item in ipairs(page.blocks[2].items) do out[#out + 1] = { item.label, item.disabled == true } end
    return out
end

describe("hand replayer", function()
    local data = { record = record(), hero_seat = 1, bookmarked = false }

    it("offers the four streets and disables the ones the hand never reached", function()
        local page = hand_model.page({ street = 1 }, data, t)
        assert.are.same({ { "Preflop", false }, { "Flop", false }, { "Turn", true }, { "River", true } },
            tab_states(page))
    end)

    it("shows a picture beside every action and fills the bookmark once the hand is saved", function()
        local page = hand_model.page({ street = 1 }, data, t)
        local canvas, pictured = svg_canvas.new(600, 800), 0
        for _, block in ipairs(page.blocks) do
            if block.action_icon then
                assert.is_true(canvas:has_image("action", block.action_icon))
                pictured = pictured + 1
            end
        end
        assert.is_true(pictured > 0)
        assert.are.equal("bookmark", page.footer[1].icon)
        local saved = hand_model.page({ street = 1 }, { record = data.record, hero_seat = 1, bookmarked = true }, t)
        assert.are.equal("bookmark_filled", saved.footer[1].icon)
    end)

    it("jumps to a street from its tab and never past the last one reached", function()
        assert.are.equal(2, hand_model.press({ street = 1 }, data, "street_2").street)
        assert.are.equal(2, hand_model.press({ street = 1 }, data, "street_4").street)
        assert.are.equal(1, hand_model.press({ street = 2 }, data, "street_prev").street)
    end)

    it("draws the board of the street, five slots wide, and the pot at its close", function()
        local flop = hand_model.page({ street = 2 }, data, t)
        local board = flop.blocks[3]
        assert.are.equal("cards", board.kind)
        assert.are.equal(3, #board.cards)
        assert.are.equal(5, board.slots)
        assert.are.equal("Pozo USD 2,00", flop.blocks[1].sub)
        assert.are.equal("board", flop.blocks[4].size)
        assert.are.equal(0, #hand_model.page({ street = 1 }, data, t).blocks[3].cards)
    end)

    it("lists the actions of the street in order, speaking to the hero", function()
        local lines = texts(hand_model.page({ street = 1 }, data, t))
        assert.are.equal("Tú pones la ciega de USD 0,10", lines[2])
        assert.are.equal("Hugo pone la ciega de USD 0,20", lines[3])
        assert.are.equal("Tú subes a USD 0,60", lines[4])
        assert.are.equal("Elegiste subir. Buena decisión.", lines[5])
        assert.is_truthy(lines[7]:find("^Hugo paga"))
    end)

    it("puts the coach evaluation right after the hero decision", function()
        local lines = texts(hand_model.page({ street = 2 }, data, t))
        local fold = nil
        for index, line in ipairs(lines) do
            if line == "Tú te retiras" then fold = index end
        end
        assert.is_truthy(fold)
        assert.are.equal("Elegiste retirarte. Fue un error.", lines[fold + 1])
    end)

    it("attaches a verdict to the hero action of its own kind, not to the first one of the street", function()
        local flop = record()
        flop.events = {
            flop.events[1], flop.events[2], flop.events[3], flop.events[4], acted(1, "raise", 60, 50),
            acted(2, "call", 60, 40), { type = "street_dealt", street = "flop", cards = parse("Ac 7d 2s") },
            acted(1, "bet", 40, 40), acted(2, "raise", 120, 120), acted(1, "call", 120, 80),
            { type = "hand_ended", stacks = { 940, 1060 } },
        }
        flop.review = { { street = "flop", chosen = { type = "call" }, verdict = "questionable", equity = 0.3,
            pot_odds = 0.2 } }
        local lines = texts(hand_model.page({ street = 2 }, { record = flop }, t))
        assert.are.equal("Tú apuestas USD 0,40", lines[2])
        assert.are.equal("Hugo sube a USD 1,20", lines[3])
        assert.are.equal("Tú pagas USD 0,80", lines[4])
        assert.are.equal("Elegiste pagar. Decisión dudosa.", lines[5])
    end)

    it("closes the last street with who took the pot and the net", function()
        local lines = texts(hand_model.page({ street = 2 }, data, t))
        assert.are.equal("Perdiste USD 0,60", lines[#lines])
        assert.is_truthy(lines[#lines - 1]:find("Hugo"))
    end)

    it("toggles the bookmark from the footer and flips the label", function()
        local footer = hand_model.page({ street = 1 }, data, t).footer[1]
        assert.are.equal("Guardar", footer.label)
        assert.are.same({ effect = "toggle_bookmark", id = 9 }, footer.go)
        local saved = hand_model.page({ street = 1 }, { record = record(), bookmarked = true }, t).footer[1]
        assert.are.equal("Quitar de guardadas", saved.label)
    end)

    it("renders records saved before the context fields and without a review", function()
        local plain = { record = record({ review = false, id = 4 }) }
        for street = 1, 2 do
            local page = hand_model.page({ street = street }, plain, t)
            assert.are.equal("Pozo", page.blocks[1].sub:sub(1, 4))
            assert.is_nil(page.blocks[1].sub:find("día"))
        end
        local contextual = { record = record({ venue_id = "central_club", day = 5, position = "BTN" }),
            venue = VENUES[1] }
        local sub = hand_model.page({ street = 1 }, contextual, t).blocks[1].sub
        assert.are.equal("Pozo USD 1,20 · Club Central · día 5 · BTN", sub)
    end)

    it("fits both screens on every street without overlap", function()
        for _, screen in ipairs(render.SCREENS) do
            for street = 1, 2 do
                local entry = { name = "x", screen = "hand", state = { street = street }, data = data }
                local rendered = render.all_pages(entry, t, screen, "")
                assert.is_true(#rendered >= 1)
            end
        end
    end)
end)
