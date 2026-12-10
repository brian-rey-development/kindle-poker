local assets = {}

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

local function free_all(cache)
    for _, image in pairs(cache) do
        if image then image:free() end
    end
end

function assets.new(spec)
    local root = PLUGIN_DIR .. "/" .. spec.dir
    local cache, present = {}, {}
    local instance = {}

    local function path_of(id)
        local name = file_of(spec, id)
        return name and root .. name .. "." .. spec.ext
    end

    local function image_for(path, width, height)
        local key = path .. ":" .. width .. "x" .. height
        if cache[key] == nil then cache[key] = decode(spec, path, width, height) end
        return cache[key]
    end

    function instance.exists(id)
        local path = path_of(id)
        if not path then return false end
        if present[path] == nil then
            local file = io.open(path, "rb")
            present[path] = file ~= nil
            if file then file:close() end
        end
        return present[path]
    end

    function instance.blit(bb, id, box)
        local path = path_of(id)
        local width, height = box.w, box.h
        if spec.square then width, height = math.min(width, height), math.min(width, height) end
        if not path or width < 1 or height < 1 then return false end
        local image = image_for(path, width, height)
        if not image then return false end
        bb[spec.decoder.blit](bb, image, box.x, box.y, 0, 0, image:getWidth(), image:getHeight())
        return true
    end

    function instance.clear()
        free_all(cache)
        cache = {}
    end

    return instance
end

return assets
