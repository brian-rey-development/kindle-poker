-- Loads the coach against stand-in ranges and profiles, so a spec can pin the opponent model
-- and test the coach math alone, whatever the AI lane ships.
local ai_fallbacks = require("support/ai_fallbacks")

ai_fallbacks.install()

local coach_env = {}

local COACH_PREFIX = "^poker/coach/"

local function forget_coach_modules()
    for name in pairs(package.loaded) do
        if name:find(COACH_PREFIX) then
            package.loaded[name] = nil
        end
    end
end

local function swap_in(overrides)
    local saved = {}
    for name, module in pairs(overrides) do
        local path = "poker/ai/" .. name
        saved[path] = { module = package.loaded[path] }
        package.loaded[path] = module
    end
    return saved
end

local function swap_back(saved)
    for path, entry in pairs(saved) do
        package.loaded[path] = entry.module
    end
end

-- overrides is { ranges = module, profiles = module }. Returns the analyze module.
function coach_env.load_analyze(overrides)
    forget_coach_modules()
    local saved = swap_in(overrides or {})
    local analyze = require("poker/coach/analyze")
    swap_back(saved)
    forget_coach_modules()
    return analyze
end

function coach_env.fixed_ranges(range_for_seat, seen_views)
    return {
        dead_cards = require("poker/ai/ranges").dead_cards,
        estimate = function(view, seat)
            if seen_views then
                seen_views[#seen_views + 1] = view
            end
            return range_for_seat[seat]
        end,
    }
end

function coach_env.profiles_with(fold_to_pressure)
    return {
        get = function(id)
            return { id = id, fold_to_pressure = fold_to_pressure }
        end,
    }
end

function coach_env.fake_clock(step)
    local clock = { time = 0 }
    function clock.now_ms()
        clock.time = clock.time + step
        return clock.time
    end
    return clock
end

return coach_env
