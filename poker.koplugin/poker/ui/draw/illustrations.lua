local illustrations = {}

local PLUGIN_DIR = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("/ui/draw/illustrations%.lua$", "")
local ASSET_DIR = PLUGIN_DIR .. "/assets/venues/"
local ID_PATTERN = "^[a-z][a-z0-9_]*$"

local cache = {}
local present = {}

local function valid(id)
    return type(id) == "string" and id:match(ID_PATTERN) ~= nil
end

local function render(id, width, height)
    local ok, image = pcall(function()
        return require("ui/renderimage"):renderImageFile(ASSET_DIR .. id .. ".png", false, width, height)
    end)
    return ok and image or false
end

local function image_for(id, width, height)
    local key = id .. ":" .. width .. "x" .. height
    if cache[key] == nil then cache[key] = render(id, width, height) end
    return cache[key]
end

function illustrations.exists(id)
    if not valid(id) then return false end
    if present[id] == nil then
        local file = io.open(ASSET_DIR .. id .. ".png", "rb")
        present[id] = file ~= nil
        if file then file:close() end
    end
    return present[id]
end

function illustrations.blit(bb, id, box)
    if not valid(id) or box.w < 1 or box.h < 1 then return false end
    local image = image_for(id, box.w, box.h)
    if not image then return false end
    bb:blitFrom(image, box.x, box.y, 0, 0, image:getWidth(), image:getHeight())
    return true
end

function illustrations.clear()
    for _, image in pairs(cache) do
        if image then image:free() end
    end
    cache = {}
end

return illustrations
