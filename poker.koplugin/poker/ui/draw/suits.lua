local suits = {}

local SUIT_FILES = { [0] = "club", [1] = "diamond", [2] = "heart", [3] = "spade" }
local PLUGIN_UI_DIR = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("/draw/suits%.lua$", "")
local ASSET_DIR = PLUGIN_UI_DIR .. "/assets/"

local cache = {}

local function render(suit, size)
    local RenderImage = require("ui/renderimage")
    local path = ASSET_DIR .. SUIT_FILES[suit] .. ".svg"
    local ok, image = pcall(RenderImage.renderSVGImageFile, RenderImage, path, size, size)
    return ok and image or false
end

local function image_for(suit, size)
    local key = suit .. ":" .. size
    if cache[key] == nil then
        cache[key] = render(suit, size)
    end
    return cache[key]
end

function suits.blit(bb, suit, x, y, size)
    local image = image_for(suit, size)
    if not image then return false end
    bb:alphablitFrom(image, x, y, 0, 0, image:getWidth(), image:getHeight())
    return true
end

function suits.clear()
    for _, image in pairs(cache) do
        if image then image:free() end
    end
    cache = {}
end

return suits
