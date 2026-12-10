local geometry = require("poker/ui/draw/geometry")
local util = require("poker/core/util")

local typeset = {}

local CAP_HEIGHT_RATIO = 0.714
local ELLIPSIS = "..."
local ROUNDING_SLACK_PX = 2

function typeset.cap(size)
    return util.round(size * CAP_HEIGHT_RATIO)
end

function typeset.baseline_in(box, size)
    return box.y + geometry.half(box.h + typeset.cap(size))
end

local function words_of(text)
    local words = {}
    for word in text:gmatch("%S+") do words[#words + 1] = word end
    return words
end

local UTF8_LAST_CHAR = "[%z\1-\127\194-\244][\128-\191]*$"

local function with_ellipsis(canvas, line, size, bold, max_width)
    local text = line
    local room = max_width - canvas:measure(ELLIPSIS, size, bold)
    while #text > 1 and canvas:measure(text, size, bold) > room do
        text = text:gsub(UTF8_LAST_CHAR, "")
    end
    return text .. ELLIPSIS
end

-- Widths are measured per word and added up, because joined text rounds a little differently. A line that
-- lands within that rounding of the limit is measured whole, so the break falls where it always did.
local function overflows(canvas, line, word, estimate, spec)
    local margin = ROUNDING_SLACK_PX * (2 * line.words + 1)
    if estimate + margin <= spec.max_width then return false end
    if estimate - margin > spec.max_width then return true end
    return canvas:measure(line.text .. " " .. word, spec.size, spec.bold) > spec.max_width
end

local function fold_lines(canvas, text, spec)
    local lines, line = {}, { text = "", width = 0, words = 0 }
    local space = canvas:measure(" ", spec.size, spec.bold)
    for _, word in ipairs(words_of(text)) do
        local width = canvas:measure(word, spec.size, spec.bold)
        if line.words > 0 and overflows(canvas, line, word, line.width + space + width, spec) then
            lines[#lines + 1] = line.text
            line = { text = word, width = width, words = 1 }
        else
            line.text = line.words == 0 and word or line.text .. " " .. word
            line.width = line.words == 0 and width or line.width + space + width
            line.words = line.words + 1
        end
    end
    if line.words > 0 then lines[#lines + 1] = line.text end
    return lines
end

function typeset.wrap(canvas, text, size, bold, max_width, max_lines)
    local lines = fold_lines(canvas, text, { size = size, bold = bold, max_width = max_width })
    if #lines > max_lines then
        lines = { unpack(lines, 1, max_lines) }
        lines[max_lines] = with_ellipsis(canvas, lines[max_lines], size, bold, max_width)
    end
    return lines
end

return typeset
