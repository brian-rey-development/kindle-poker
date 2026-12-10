local portraits = {}

local PLUGIN_DIR = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("/ui/draw/portraits%.lua$", "")
local ASSET_DIR = PLUGIN_DIR .. "/assets/portraits/"
local ID_PATTERN = "^ch_%d+$"

local cache = {}
local present = {}

local function render(id, size)
    local path = ASSET_DIR .. id .. ".png"
    local ok, image = pcall(function()
        return require("ui/renderimage"):renderImageFile(path, false, size, size)
    end)
    return ok and image or false
end

local function image_for(id, size)
    local key = id .. ":" .. size
    if cache[key] == nil then cache[key] = render(id, size) end
    return cache[key]
end

function portraits.exists(id)
    if type(id) ~= "string" or not id:match(ID_PATTERN) then return false end
    if present[id] == nil then
        local file = io.open(ASSET_DIR .. id .. ".png", "rb")
        present[id] = file ~= nil
        if file then file:close() end
    end
    return present[id]
end

function portraits.blit(bb, id, x, y, size)
    if type(id) ~= "string" or not id:match(ID_PATTERN) or size < 1 then return false end
    local image = image_for(id, size)
    if not image then return false end
    bb:blitFrom(image, x, y, 0, 0, image:getWidth(), image:getHeight())
    return true
end

function portraits.clear()
    for _, image in pairs(cache) do
        if image then image:free() end
    end
    cache = {}
end

return portraits
