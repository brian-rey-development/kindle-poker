local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local logger = require("logger")

local guard = {}

-- Runs game logic from a KOReader callback. An error becomes a message and the saved state stays as it was,
-- because every save happens only after the logic that produced it finished.
function guard.call(t, step, ...)
    return guard.attempt(step, function(err) guard.report(t, err) end, ...)
end

function guard.attempt(step, on_error, ...)
    local ok, result = xpcall(step, debug.traceback, ...)
    if ok then return true, result end
    if on_error then on_error(result) end
    return false, result
end

function guard.report(t, err)
    logger.warn("Poker: step failed", err)
    UIManager:show(InfoMessage:new{ text = t("ui.app.error") })
end

function guard.say(t, key)
    UIManager:show(InfoMessage:new{ text = t(key) })
end

return guard
