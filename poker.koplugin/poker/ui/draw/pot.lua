local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local typeset = require("poker/ui/draw/typeset")

local pot = {}


function pot.draw(canvas, l, model)
    local label_w = canvas:measure(model.labels.pot, l.text.s, false)
    local amount_w = canvas:measure(model.pot_text, l.text.l, true)
    local gap = l.px(metrics.LABEL_GAP)
    local start = l.pot.x + geometry.centered(l.pot.w, (label_w + gap + amount_w))
    local baseline = typeset.baseline_in(l.pot, l.text.l)
    canvas:text(model.labels.pot, { x = start, w = label_w, align = "left", baseline = baseline, size = l.text.s,
        bold = false, ink = ink.DARK })
    canvas:text(model.pot_text, { x = start + label_w + gap, w = amount_w, align = "left", baseline = baseline,
        size = l.text.l, bold = true, ink = ink.BLACK })
end

return pot
