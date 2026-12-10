local Menu = require("ui/widget/menu")
local UIManager = require("ui/uimanager")

local list_screen = {}

local ITEMS_PER_PAGE = 8

local function empty_item(text)
    return { text = text or "", dim = true, select_enabled = false }
end

local function rows_of(items, empty_text)
    if #items == 0 then return { empty_item(empty_text) } end
    return items
end

local function select_item(_, item)
    if item.callback then item.callback(item) end
    return true
end

local function build_menu(options)
    return Menu:new{
        title = options.title,
        item_table = rows_of(options.items, options.empty_text),
        covers_fullscreen = true,
        is_borderless = true,
        is_popout = false,
        title_bar_fm_style = true,
        items_per_page = ITEMS_PER_PAGE,
        onMenuSelect = select_item,
        close_callback = options.on_close,
    }
end

function list_screen.show(options)
    local menu = build_menu(options)
    UIManager:show(menu)
    return {
        set_items = function(items)
            menu:switchItemTable(nil, rows_of(items, options.empty_text))
        end,
        close = function()
            UIManager:close(menu)
        end,
    }
end

return list_screen
