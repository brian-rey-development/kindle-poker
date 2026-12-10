local util = require("poker/core/util")

local blocks = {}

blocks.BOARD_SLOTS = 5

blocks.GAP = {
    NONE = 0, HAIR = 2, TIGHT = 4, CLOSE = 6, STEP = 8, PAIR = 10, PARAGRAPH = 12, LEAD = 14, BLOCK = 16,
    GROUP = 18, SECTION = 20, CHAPTER = 22,
}

function blocks.fact(label, value, before)
    return { kind = "fact", label = label, value = value, before = before }
end

function blocks.text(text, before, extra)
    return util.merge({ kind = "text", text = text, before = before }, extra)
end

function blocks.small(text, before, extra)
    return util.merge(blocks.text(text, before, { size = "s", ink = "dark" }), extra)
end

function blocks.section(text, before)
    return { kind = "text", size = "s", bold = true, ink = "dark", text = text, before = before }
end

function blocks.subhead(text, before)
    return { kind = "text", size = "m", bold = true, text = text, before = before, keep_next = true }
end

-- entries is a list of { name, label, disabled }. The id of a tab is the prefix followed by its name.
function blocks.tabs(prefix, entries, selected)
    local items = {}
    for index, entry in ipairs(entries) do
        items[index] = { id = prefix .. entry.name, label = entry.label, selected = entry.name == selected,
            disabled = entry.disabled }
    end
    return { kind = "tabs", items = items }
end

return blocks
