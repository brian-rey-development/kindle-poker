local png = {}

local SIGNATURE = "\137PNG\r\n\26\n"
local SIGNATURE_END = 8
local WIDTH_FROM, WIDTH_TO = 17, 20
local HEIGHT_FROM, HEIGHT_TO = 21, 24
local DEPTH_AT, COLOR_AT = 25, 26
local BYTE_BASE = 256

function png.read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local data = file:read("*a")
    file:close()
    return data
end

local function big_endian(bytes)
    local value = 0
    for _, byte in ipairs(bytes) do value = value * BYTE_BASE + byte end
    return value
end

function png.header(data)
    return {
        signed = data:sub(1, SIGNATURE_END) == SIGNATURE,
        width = big_endian({ data:byte(WIDTH_FROM, WIDTH_TO) }),
        height = big_endian({ data:byte(HEIGHT_FROM, HEIGHT_TO) }),
        depth = data:byte(DEPTH_AT),
        color = data:byte(COLOR_AT),
    }
end

return png
