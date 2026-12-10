local guard = require("poker/ui/guard")
local list_screen = require("poker/ui/screens/list_screen")

local Menu = {}

function Menu:menu_action(step)
    return function() guard.call(self.t, step) end
end

function Menu:toggle(key)
    local current = self.preferences[key]
    if key == "amounts" then
        self.preferences.amounts = current == "money" and "chips" or "money"
    else
        self.preferences[key] = not current
    end
    self.game:set_preference(key, self.preferences[key])
    self.menu.set_items(self:menu_items())
end

function Menu:on_off(value)
    return self.t(value and "ui.menu.on" or "ui.menu.off")
end

function Menu:settings_items()
    local t = self.t
    local amounts = self.preferences.amounts == "money" and "ui.menu.amounts_money" or "ui.menu.amounts_chips"
    return {
        { text = t("ui.menu.coach"), mandatory = self:on_off(self.preferences.coach),
            callback = self:menu_action(function() self:toggle("coach") end) },
        { text = t("ui.menu.amounts"), mandatory = t(amounts),
            callback = self:menu_action(function() self:toggle("amounts") end) },
        { text = t("ui.menu.pause"), mandatory = self:on_off(self.preferences.pause),
            callback = self:menu_action(function() self:toggle("pause") end) },
        { text = t("ui.menu.resume"), callback = self:menu_action(function() self:close_menu() end) },
    }
end

-- Leaving a tournament that is still running forfeits the entry, so the menu asks twice.
function Menu:forfeits_on_leave()
    return self.frame.session.field ~= nil and not self.source:is_over()
end

function Menu:ask_to_leave()
    self.confirming_leave = true
    self.menu.set_items(self:menu_items())
end

function Menu:leave_confirmation_items()
    local t = self.t
    return {
        { text = t("ui.menu.leave_warning"), dim = true, select_enabled = false },
        { text = t("ui.menu.leave_confirm"), callback = function() self:leave() end },
        { text = t("ui.menu.resume"), callback = self:menu_action(function() self:close_menu() end) },
    }
end

function Menu:leave_callback()
    if self:forfeits_on_leave() then return self:menu_action(function() self:ask_to_leave() end) end
    return function() self:leave() end
end

function Menu:hands_closed()
    self.covered = false
    self:resume_timer()
    self:guarded(function() self.screen:show_model(self:model_of(self.frame), "full") end)
end

-- The rivals wait while the hands cover the table.
function Menu:show_hands()
    self:close_menu()
    self:suspend_timer()
    if not self.open_hands(function() self:hands_closed() end) then return self:resume_timer() end
    self.covered = true
end

function Menu:menu_items()
    if self.confirming_leave then return self:leave_confirmation_items() end
    local items = { { text = self.t("ui.menu.table_hands"),
        callback = self:menu_action(function() self:show_hands() end) } }
    for _, item in ipairs(self:settings_items()) do items[#items + 1] = item end
    items[#items + 1] = { text = self.t("ui.menu.leave"), callback = self:leave_callback() }
    return items
end

function Menu:menu_closed()
    self.menu, self.confirming_leave = nil, false
    self:guarded(function() self.screen:show_model(self:model_of(self.frame), "full") end)
end

function Menu:open_menu()
    if self.menu then return end
    guard.call(self.t, function()
        self.menu = list_screen.show({
            title = self.t("ui.menu.title"), items = self:menu_items(), on_close = function() self:menu_closed() end,
        })
    end)
end

function Menu:close_menu()
    if not self.menu then return end
    self.menu.close()
    self:menu_closed()
end

return Menu
