local util = require("poker/ui/draw/blocks/util")

local values = {}

local SUB_LINES = 2
local HERO_LABEL_GAP = 4
local HERO_VALUE_GAP = 4
local HERO_BOTTOM = 20
local AMOUNT_LABEL_GAP = 6
local AMOUNT_BOTTOM = 6
local PAIR_PAD = 8
local FACT_HEIGHT = 44
local FACT_GAP = 12

local function fitted_size(canvas, l, value, width)
    local natural = canvas:measure(value, l.text.xl, true)
    if natural <= width then return l.text.xl end
    return math.max(l.text.l, math.floor(l.text.xl * width / natural))
end

local HEADLINES = {
    hero = {
        align = "center", label_bold = false, label_ink = "dark", label_gap = HERO_LABEL_GAP,
        value_gap = HERO_VALUE_GAP, bottom = HERO_BOTTOM,
        value_h = function(l) return util.line_height(l.text.xl) end,
    },
    amount = {
        align = "left", label_bold = true, label_ink = "black", label_gap = AMOUNT_LABEL_GAP, value_gap = 0,
        bottom = AMOUNT_BOTTOM,
        value_h = function(l) return l.text.xl end,
    },
}

local function headline_measure(canvas, l, block, width, variant)
    local sub_h = util.line_height(l.text.m)
    local lines = block.sub and util.wrap(canvas, block.sub, l.text.m, false, width, SUB_LINES) or {}
    local head = util.line_height(l.text.s) + l.px(variant.label_gap) + variant.value_h(l) + l.px(variant.value_gap)
    return head + #lines * sub_h + l.px(variant.bottom),
        { size = fitted_size(canvas, l, block.value, width), lines = lines, sub_h = sub_h }
end

local function headline_paint(canvas, l, block, rect, prep, variant)
    local label_h, value_h = util.line_height(l.text.s), variant.value_h(l)
    local y = rect.y
    util.put(canvas, block.label, { x = rect.x, w = rect.w, align = variant.align, size = l.text.s,
        bold = variant.label_bold, ink = variant.label_ink, baseline = util.baseline(y, label_h, l.text.s) })
    y = y + label_h + l.px(variant.label_gap)
    util.put(canvas, block.value, { x = rect.x, w = rect.w, align = variant.align, size = prep.size, bold = true,
        baseline = util.baseline(y, value_h, prep.size) })
    y = y + value_h + l.px(variant.value_gap)
    util.paint_lines(canvas, prep.lines, { x = rect.x, y = y, w = rect.w },
        { line_h = prep.sub_h, size = l.text.m, ink = "dark", align = variant.align })
end

local function headline(variant)
    return {
        measure = function(canvas, l, block, width) return headline_measure(canvas, l, block, width, variant) end,
        paint = function(canvas, l, block, rect, prep) headline_paint(canvas, l, block, rect, prep, variant) end,
    }
end

local function pair_size(l, block)
    return l.text[block.size or "m"]
end

local function pair_look(l, block, rect)
    local size = pair_size(l, block)
    return {
        left = { size = size, bold = block.bold }, right = { size = size },
        baseline = util.baseline(rect.y, util.line_height(size), size),
    }
end

local function fact_look(l, _, rect)
    return {
        left = { size = l.text.s, ink = "dark" }, right = { size = l.text.m, bold = true },
        baseline = util.baseline(rect.y, rect.h, l.text.m), fits_left = true,
    }
end

local CAPTIONS = {
    pair = { left = "left", right = "right", look = pair_look,
        height = function(l, block) return util.line_height(pair_size(l, block)) + l.px(PAIR_PAD) end },
    fact = { left = "label", right = "value", look = fact_look, height = function(l) return l.px(FACT_HEIGHT) end },
}

local function caption_paint(canvas, l, block, rect, variant)
    local look = variant.look(l, block, rect)
    local left, right = block[variant.left], block[variant.right]
    local left_w, room = rect.w, rect.w
    if look.fits_left then
        left_w = canvas:measure(left, look.left.size, look.left.bold)
        room = rect.w - left_w - l.px(FACT_GAP)
    end
    util.put(canvas, left, { x = rect.x, w = left_w, size = look.left.size, bold = look.left.bold,
        ink = look.left.ink, baseline = look.baseline })
    util.put(canvas, right, { x = rect.x + rect.w - room, w = room, align = "right", size = look.right.size,
        bold = look.right.bold, ink = look.right.ink, baseline = look.baseline })
end

local function caption(variant)
    return {
        measure = function(_, l, block) return variant.height(l, block) end,
        paint = function(canvas, l, block, rect) caption_paint(canvas, l, block, rect, variant) end,
    }
end

values.hero = headline(HEADLINES.hero)
values.amount = headline(HEADLINES.amount)
values.pair = caption(CAPTIONS.pair)
values.fact = caption(CAPTIONS.fact)

return values
