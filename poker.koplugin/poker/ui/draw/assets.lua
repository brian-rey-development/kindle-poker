local assets = {}

local MAX_IMAGES = 64
local PLUGIN_DIR = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("/ui/draw/assets%.lua$", "")

assets.BITMAP = {
    blit = "blitFrom",
    decode = function(renderer, path, width, height) return renderer:renderImageFile(path, false, width, height) end,
}
assets.SVG = {
    blit = "alphablitFrom",
    decode = function(renderer, path, width, height) return renderer:renderSVGImageFile(path, width, height) end,
}

local function file_of(spec, id)
    if spec.names then return spec.names[id] end
    if type(id) ~= "string" or not id:match(spec.id_pattern) then return nil end
    return id
end

local function decode(spec, path, width, height)
    local ok, image = pcall(function()
        return spec.decoder.decode(require("ui/renderimage"), path, width, height)
    end)
    return ok and image or false
end

local function path_of(source, id)
    local name = file_of(source.spec, id)
    return name and source.root .. name .. "." .. source.spec.ext
end

local function exists(source, id)
    local path = path_of(source, id)
    if not path then return false end
    if source.present[path] == nil then
        local file = io.open(path, "rb")
        source.present[path] = file ~= nil
        if file then file:close() end
    end
    return source.present[path]
end

local function forget(order, key)
    for index, other in ipairs(order) do
        if other == key then return table.remove(order, index) end
    end
end

local function renew(order, key)
    forget(order, key)
    order[#order + 1] = key
end

local function free_image(source, key)
    local image = source.images[key]
    source.images[key] = nil
    if image then image:free() end
end

-- The least recently blitted image goes first, so a screen that shows many portraits never holds them all.
local function image_for(source, path, width, height)
    local key = path .. ":" .. width .. "x" .. height
    if source.images[key] == nil then source.images[key] = decode(source.spec, path, width, height) end
    renew(source.order, key)
    if #source.order > MAX_IMAGES then free_image(source, table.remove(source.order, 1)) end
    return source.images[key]
end

local function blit(source, bb, id, box)
    local spec = source.spec
    local path = path_of(source, id)
    local width, height = box.w, box.h
    if spec.square then width, height = math.min(width, height), math.min(width, height) end
    if not path or width < 1 or height < 1 then return false end
    local image = image_for(source, path, width, height)
    if not image then return false end
    bb[spec.decoder.blit](bb, image, box.x, box.y, 0, 0, image:getWidth(), image:getHeight())
    return true
end

local function clear(source)
    for key in pairs(source.images) do free_image(source, key) end
    source.order = {}
end

function assets.new(spec)
    local source = { spec = spec, root = PLUGIN_DIR .. "/" .. spec.dir, images = {}, order = {}, present = {} }
    return {
        exists = function(id) return exists(source, id) end,
        blit = function(bb, id, box) return blit(source, bb, id, box) end,
        clear = function() clear(source) end,
    }
end

return assets
