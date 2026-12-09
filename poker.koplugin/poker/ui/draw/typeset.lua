local typeset = {}

local CAP_HEIGHT_RATIO = 0.714
local ELLIPSIS = "..."

function typeset.cap(size)
    return math.floor(size * CAP_HEIGHT_RATIO + 0.5)
end

function typeset.baseline_in(box, size)
    return box.y + math.floor((box.h + typeset.cap(size)) / 2)
end

local function words_of(text)
    local words = {}
    for word in text:gmatch("%S+") do words[#words + 1] = word end
    return words
end

local UTF8_LAST_CHAR = "[%z\1-\127\194-\244][\128-\191]*$"

local function with_ellipsis(canvas, line, size, bold, max_width)
    local text = line
    while #text > 1 and canvas:measure(text .. ELLIPSIS, size, bold) > max_width do
        text = text:gsub(UTF8_LAST_CHAR, "")
    end
    return text .. ELLIPSIS
end

function typeset.wrap(canvas, text, size, bold, max_width, max_lines)
    local lines, current = {}, ""
    for _, word in ipairs(words_of(text)) do
        local candidate = current == "" and word or current .. " " .. word
        if current ~= "" and canvas:measure(candidate, size, bold) > max_width then
            lines[#lines + 1] = current
            current = word
        else
            current = candidate
        end
    end
    if current ~= "" then lines[#lines + 1] = current end
    if #lines > max_lines then
        lines = { unpack(lines, 1, max_lines) }
        lines[max_lines] = with_ellipsis(canvas, lines[max_lines], size, bold, max_width)
    end
    return lines
end

return typeset
