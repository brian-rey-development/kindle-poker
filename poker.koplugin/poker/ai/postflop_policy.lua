local postflop_facing = require("poker/ai/postflop_facing")
local postflop_open = require("poker/ai/postflop_open")
local postflop_spot = require("poker/ai/postflop_spot")

local postflop = {}

function postflop.decide(ctx)
    local spot = postflop_spot.of(ctx)
    if ctx.to_call > 0 then
        return postflop_facing.decide(ctx, spot)
    end
    return postflop_open.decide(ctx, spot)
end

return postflop
