local svg_canvas = {}

local REGULAR_ADVANCE = 0.55
local BOLD_ADVANCE = 0.6
local ASSET_NAMES = { [0] = "club", [1] = "diamond", [2] = "heart", [3] = "spade" }
local ASSET_DIR = "poker.koplugin/poker/ui/assets/"
local PORTRAIT_DIR = "poker.koplugin/poker/assets/portraits/"
local VENUE_DIR = "poker.koplugin/poker/assets/venues/"

local SOURCE_PORTRAITS = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/]*$", "")
    .. "../../poker.koplugin/poker/assets/portraits/"
local SOURCE_VENUES = SOURCE_PORTRAITS:gsub("portraits/$", "venues/")

local ANCHORS = {
    left = { name = "start", share = 0 }, center = { name = "middle", share = 0.5 },
    right = { name = "end", share = 1 },
}

local Canvas = {}
Canvas.__index = Canvas

local function gray(ink)
    return string.format("#%02x%02x%02x", ink, ink, ink)
end

local function escape(text)
    return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function glyph_count(text)
    return #text:gsub("[\128-\191]", "")
end

function Canvas.measure(_, text, size, bold)
    return math.floor(glyph_count(text) * size * (bold and BOLD_ADVANCE or REGULAR_ADVANCE))
end

function Canvas:fill(box, ink)
    self.parts[#self.parts + 1] = string.format('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>',
        box.x, box.y, box.w, box.h, gray(ink))
end

function Canvas:round_fill(box, radius, ink)
    self.parts[#self.parts + 1] = string.format(
        '<rect x="%d" y="%d" width="%d" height="%d" rx="%d" fill="%s"/>', box.x, box.y, box.w, box.h, radius, gray(ink))
end

function Canvas:frame(box, thickness, radius, ink)
    self.parts[#self.parts + 1] = string.format(
        '<rect x="%g" y="%g" width="%g" height="%g" rx="%d" fill="none" stroke="%s" stroke-width="%d"/>',
        box.x + thickness / 2, box.y + thickness / 2, box.w - thickness, box.h - thickness, radius, gray(ink),
        thickness)
end

function Canvas:text(text, spec)
    local width = self:measure(text, spec.size, spec.bold)
    local x = spec.x
    if spec.align == "center" then x = spec.x + math.floor((spec.w - width) / 2) end
    if spec.align == "right" then x = spec.x + spec.w - width end
    self.texts[#self.texts + 1] = { text = text, x = x, width = width, baseline = spec.baseline, size = spec.size,
        limit = spec.w, box_x = spec.x, overflow = width > spec.w }
    local anchor = ANCHORS[spec.align or "left"]
    self.parts[#self.parts + 1] = string.format(
        '<text x="%g" y="%d" text-anchor="%s" font-family="Noto Sans, Arial" font-size="%d" font-weight="%s" '
        .. 'fill="%s">%s</text>', spec.x + spec.w * anchor.share, spec.baseline, anchor.name, spec.size,
        spec.bold and "700" or "400", gray(spec.ink), escape(text))
    return math.min(width, spec.w)
end

function Canvas:suit(suit, x, y, size)
    self.suits[#self.suits + 1] = { suit = suit, x = x, y = y, size = size }
    self.parts[#self.parts + 1] = string.format('<image x="%d" y="%d" width="%d" height="%d" xlink:href="%s%s.svg"/>',
        x, y, size, size, self.asset_dir, ASSET_NAMES[suit])
end

function Canvas.has_portrait(_, id)
    local file = io.open(SOURCE_PORTRAITS .. id .. ".png", "rb")
    if file then file:close() end
    return file ~= nil
end

function Canvas:portrait(id, box)
    self.portraits[#self.portraits + 1] = { id = id, box = box }
    self.parts[#self.parts + 1] = string.format('<image x="%d" y="%d" width="%d" height="%d" xlink:href="%s%s.png"/>',
        box.x, box.y, box.w, box.h, self.portrait_dir, id)
    return true
end

function Canvas.has_illustration(_, id)
    local file = io.open(SOURCE_VENUES .. id .. ".png", "rb")
    if file then file:close() end
    return file ~= nil
end

function Canvas:illustration(id, box)
    self.illustrations[#self.illustrations + 1] = { id = id, box = box }
    self.parts[#self.parts + 1] = string.format('<image x="%d" y="%d" width="%d" height="%d" xlink:href="%s%s.png"/>',
        box.x, box.y, box.w, box.h, self.venue_dir, id)
    return true
end

function Canvas:to_svg()
    return string.format('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        .. 'width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>', self.width, self.height, self.width, self.height,
        table.concat(self.parts))
end

function svg_canvas.new(width, height, project_root, asset_dir)
    return setmetatable({
        width = width, height = height, parts = {}, texts = {}, suits = {}, portraits = {}, illustrations = {},
        asset_dir = asset_dir or ((project_root or ".") .. "/" .. ASSET_DIR),
        portrait_dir = asset_dir and (asset_dir .. "portraits/") or ((project_root or ".") .. "/" .. PORTRAIT_DIR),
        venue_dir = asset_dir and (asset_dir .. "venues/") or ((project_root or ".") .. "/" .. VENUE_DIR),
    }, Canvas)
end

return svg_canvas
