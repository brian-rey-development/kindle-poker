local demo_gateway = require("support/demo/gateway")

local pages = {}

local gateway = demo_gateway.new()

function pages.load(name, args)
    return gateway.load(name, args)
end

function pages.blocks_of(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

return pages
