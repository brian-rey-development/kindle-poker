local lua_source = {}

local OPENERS = { ["function"] = true, ["if"] = true, ["do"] = true, ["repeat"] = true }
local CLOSERS = { ["end"] = true, ["until"] = true }
local LONG_OPEN = "^%[(=*)%["
local ESCAPE = "\\"
local LINE_BREAK = "\n"

local function skip_long(text, pos, level)
    local _, close = text:find("]" .. level .. "]", pos, true)
    return (close or #text) + 1
end

local function long_level(text, pos)
    local level = text:match(LONG_OPEN, pos)
    return level
end

local function skip_quoted(text, pos, quote)
    local cursor = pos + 1
    while cursor <= #text do
        local char = text:sub(cursor, cursor)
        if char == ESCAPE then
            cursor = cursor + 1
        elseif char == quote or char == LINE_BREAK then
            return cursor + 1
        end
        cursor = cursor + 1
    end
    return cursor
end

local function count_lines(text, from, to)
    local _, breaks = text:sub(from, to - 1):gsub(LINE_BREAK, "")
    return breaks
end

local function skip_comment(text, pos)
    local level = long_level(text, pos + 2)
    if level then
        return skip_long(text, pos + 2 + #level + 2, level)
    end
    return (text:find(LINE_BREAK, pos, true) or #text) + 1
end

local function read_string(text, pos)
    local quote = text:sub(pos, pos)
    if quote == "[" then
        local level = long_level(text, pos)
        local stop = skip_long(text, pos + #level + 2, level)
        return text:sub(pos + #level + 2, stop - #level - 3), stop
    end
    local stop = skip_quoted(text, pos, quote)
    return text:sub(pos + 1, stop - 2), stop
end

local function next_token(text, pos)
    local word = text:match("^[%a_][%w_]*", pos)
    if word then return { kind = "name", value = word }, pos + #word end
    local number = text:match("^%d[%w%.]*", pos)
    if number then return { kind = "number", value = number }, pos + #number end
    local char = text:sub(pos, pos)
    if char == '"' or char == "'" or (char == "[" and long_level(text, pos)) then
        local value, stop = read_string(text, pos)
        return { kind = "string", value = value }, stop
    end
    return { kind = "symbol", value = char }, pos + 1
end

local function skipped(text, pos)
    if text:sub(pos, pos + 1) == "--" then return skip_comment(text, pos) end
    return pos + 1
end

-- Every token of a Lua source with its line, comments and blanks left out.
function lua_source.tokens(text)
    local out, pos, line = {}, 1, 1
    while pos <= #text do
        local char = text:sub(pos, pos)
        local stop = skipped(text, pos)
        if char == LINE_BREAK then
            line = line + 1
        elseif stop > pos + 1 then
            line = line + count_lines(text, pos, stop)
        elseif not char:find("%s") then
            local token
            token, stop = next_token(text, pos)
            token.line = line
            out[#out + 1] = token
            line = line + count_lines(text, pos, stop)
        end
        pos = stop
    end
    return out
end

local function function_name(tokens, index)
    local before = tokens[index - 1]
    if before and before.value == "=" then return tokens[index - 2] and tokens[index - 2].value end
    local after = tokens[index + 1]
    return after and after.kind == "name" and after.value or nil
end

-- Every function of a source, nested and anonymous ones included, as { name, first, last, lines }.
function lua_source.functions(text)
    local tokens, open, out = lua_source.tokens(text), {}, {}
    for index, token in ipairs(tokens) do
        if token.kind == "name" and OPENERS[token.value] then
            open[#open + 1] = { is_function = token.value == "function", index = index, line = token.line }
        elseif token.kind == "name" and CLOSERS[token.value] then
            local block = table.remove(open)
            if block and block.is_function then
                out[#out + 1] = { name = function_name(tokens, block.index), first = block.line, last = token.line,
                    lines = token.line - block.line + 1 }
            end
        end
    end
    return out
end

function lua_source.read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

function lua_source.line_count(text)
    local _, breaks = text:gsub(LINE_BREAK, "")
    return breaks + (text:sub(-1) == LINE_BREAK and 0 or 1)
end

function lua_source.files_under(dir)
    local out = {}
    local pipe = io.popen('find "' .. dir .. '" -name "*.lua" | sort')
    for path in pipe:lines() do out[#out + 1] = path end
    pipe:close()
    return out
end

return lua_source
