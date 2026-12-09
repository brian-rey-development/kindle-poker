local demo = require("poker/ui/demo")

local demo_source = {}

local AFTER_HUMAN = { [1] = 2, [3] = 4 }
local AFTER_ADVANCE = { [2] = 3 }
local AFTER_NEXT_HAND = { [4] = 1 }

function demo_source.new()
    local frames = demo.frames()
    local index = 1
    local function move(table_of_moves)
        local target = table_of_moves[index]
        if not target then return nil, { code = "demo_step", detail = index } end
        index = target
        return frames[index]
    end
    return {
        open = function()
            index = 1
            return frames[index]
        end,
        human_act = function() return move(AFTER_HUMAN) end,
        advance = function() return move(AFTER_ADVANCE) end,
        next_hand = function() return move(AFTER_NEXT_HAND) end,
        close = function() end,
    }
end

return demo_source
