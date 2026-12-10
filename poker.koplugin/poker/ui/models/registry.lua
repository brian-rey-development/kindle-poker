local registry = {}

local NAMES = {
    "welcome", "home", "venue", "session_end", "stake", "career_over", "hall", "library", "character", "academy",
    "practice", "puzzle", "module", "lesson", "profile", "stats", "games", "history", "hand", "settings",
}

local function keep_state(state)
    return state
end

local function with_defaults(model)
    return {
        initial = model.initial,
        page = model.page,
        press = model.press or keep_state,
        refresh_on_return = model.refresh_on_return,
    }
end

function registry.screens()
    local out = {}
    for _, name in ipairs(NAMES) do
        out[name] = with_defaults(require("poker/ui/models/" .. name))
    end
    return out
end

return registry
