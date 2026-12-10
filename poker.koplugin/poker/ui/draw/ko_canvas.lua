local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local TextWidget = require("ui/widget/textwidget")

local illustrations = require("poker/ui/draw/illustrations")
local portraits = require("poker/ui/draw/portraits")
local suits = require("poker/ui/draw/suits")
local typeset = require("poker/ui/draw/typeset")

local ko_canvas = {}

local BOLD_FONT = "noto/NotoSans-Bold.ttf"
local REGULAR_FONT = "noto/NotoSans-Regular.ttf"
local SUIT_FALLBACK_LETTERS = { [0] = "C", [1] = "D", [2] = "H", [3] = "S" }
local SIZE_PROBE = 1000
local MAX_CACHED_WIDGETS = 400
local MAX_CACHED_WIDTHS = 4000
local MEASURE_INK = 0

local Canvas = {}
Canvas.__index = Canvas

local colors = {}
local widgets = {}
local widget_count = 0
local widths = { [true] = {}, [false] = {} }
local width_count = 0

local function color_of(ink)
    if not colors[ink] then colors[ink] = Blitbuffer.Color8(ink) end
    return colors[ink]
end

local function face_of(bold, size)
    local name = bold and BOLD_FONT or REGULAR_FONT
    return Font:getFace(name, size * SIZE_PROBE / Device.screen:scaleBySize(SIZE_PROBE))
end

local function free_widgets()
    for _, widget in pairs(widgets) do widget:free() end
    widgets, widget_count = {}, 0
end

function ko_canvas.clear_cache()
    free_widgets()
    portraits.clear()
    illustrations.clear()
    widths, width_count = { [true] = {}, [false] = {} }, 0
end

local function widget_of(text, size, bold, shade, max_width)
    local key = table.concat({ text, size, tostring(bold), shade, max_width or 0 }, "|")
    local cached = widgets[key]
    if cached then return cached end
    if widget_count >= MAX_CACHED_WIDGETS then free_widgets() end
    local widget = TextWidget:new{
        text = text, face = face_of(bold, size), fgcolor = color_of(shade), max_width = max_width, padding = 0,
    }
    widgets[key], widget_count = widget, widget_count + 1
    return widget
end

local function measured_width(text, size, bold)
    local widget = TextWidget:new{
        text = text, face = face_of(bold, size), fgcolor = color_of(MEASURE_INK), padding = 0,
    }
    local width = widget:getWidth()
    widget:free()
    return width
end

-- Text is measured far more often than it is drawn, so widths are kept as plain numbers and never keep a
-- widget alive. Paint widgets stay cached untouched when this cache is reset.
function Canvas.measure(_, text, size, bold)
    local style = bold and true or false
    local by_size = widths[style][size]
    if not by_size then
        by_size = {}
        widths[style][size] = by_size
    end
    local width = by_size[text]
    if width then return width end
    if width_count >= MAX_CACHED_WIDTHS then
        widths, width_count = { [true] = {}, [false] = {} }, 0
        return Canvas.measure(nil, text, size, bold)
    end
    width = measured_width(text, size, bold)
    by_size[text], width_count = width, width_count + 1
    return width
end

function Canvas:fill(box, ink)
    self.bb:paintRect(box.x, box.y, box.w, box.h, color_of(ink))
end

function Canvas:round_fill(box, radius, ink)
    self.bb:paintRoundedRect(box.x, box.y, box.w, box.h, color_of(ink), radius)
end

function Canvas:frame(box, thickness, radius, ink)
    self.bb:paintBorder(box.x, box.y, box.w, box.h, thickness, color_of(ink), radius)
end

local function aligned_x(spec, width)
    if spec.align == "center" then return spec.x + math.floor((spec.w - width) / 2) end
    if spec.align == "right" then return spec.x + spec.w - width end
    return spec.x
end

function Canvas:text(text, spec)
    if spec.w <= 0 then return 0 end
    local widget = widget_of(text, spec.size, spec.bold, spec.ink, spec.w)
    local width = widget:getWidth()
    widget:paintTo(self.bb, aligned_x(spec, width), spec.baseline - widget:getBaseline())
    return width
end

function Canvas:suit(suit, x, y, size)
    if suits.blit(self.bb, suit, x, y, size) then return end
    local box = { x = x, y = y, w = size, h = size }
    self:text(SUIT_FALLBACK_LETTERS[suit], { x = x, w = size, align = "center",
        baseline = typeset.baseline_in(box, size), size = size, bold = true, ink = 0 })
end

function Canvas.has_portrait(_, id)
    return portraits.exists(id)
end

function Canvas:portrait(id, box)
    return portraits.blit(self.bb, id, box.x, box.y, math.min(box.w, box.h))
end

function Canvas.has_illustration(_, id)
    return illustrations.exists(id)
end

function Canvas:illustration(id, box)
    return illustrations.blit(self.bb, id, box)
end

function ko_canvas.new(bb)
    return setmetatable({ bb = bb }, Canvas)
end

return ko_canvas
