local demo_gateway = require("support/demo/gateway")
local translator = require("support/demo/translator")

local pages = {}

local gateway = demo_gateway.new()

function pages.load(name, args, change)
    return gateway.load(name, args, change)
end

function pages.blocks_of(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

function pages.page_of(model, data, state)
    return model.page(state or model.initial({}, data), data, translator.new("es"))
end

return pages
