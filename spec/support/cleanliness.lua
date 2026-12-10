local lua_source = require("support/lua_source")

local cleanliness = {}

local CONSTANT_NAME = "^[A-Z][A-Z0-9_]*$"
local CAREER_PREFIX = "^poker/career/"
local LITERAL_KINDS = { number = true, string = true }
local LITERAL_WORDS = { ["true"] = true, ["false"] = true }

function cleanliness.raw_action_kinds(text, kinds)
    local found = {}
    for _, token in ipairs(lua_source.tokens(text)) do
        if token.kind == "string" and kinds[token.value] then
            found[#found + 1] = { line = token.line, value = token.value }
        end
    end
    return found
end

function cleanliness.long_functions(text, limit)
    local found = {}
    for _, fn in ipairs(lua_source.functions(text)) do
        if fn.lines > limit then found[#found + 1] = fn end
    end
    return found
end

function cleanliness.career_requires(text)
    local found, tokens = {}, lua_source.tokens(text)
    for index, token in ipairs(tokens) do
        local argument = tokens[index + 1] and tokens[index + 1].value == "(" and tokens[index + 2] or tokens[index + 1]
        if token.value == "require" and token.kind == "name" and argument and argument.kind == "string"
            and argument.value:find(CAREER_PREFIX) then
            found[#found + 1] = { line = token.line, value = argument.value }
        end
    end
    return found
end

local function is_literal(token)
    return token ~= nil and (LITERAL_KINDS[token.kind] or (token.kind == "name" and LITERAL_WORDS[token.value]))
end

local function starts_line(tokens, index)
    return index == 1 or tokens[index - 1].line < tokens[index].line
end

-- Reads "a, b = 1, -2" from the token after the names. Returns the values, or nil when anything else is on the line.
local function literal_values(tokens, from, count)
    local values, index = {}, from
    for position = 1, count do
        local sign = tokens[index] and tokens[index].value == "-" and "-" or ""
        index = index + #sign
        local token = tokens[index]
        if not is_literal(token) then return nil end
        values[position] = sign .. token.kind .. ":" .. token.value
        local after = tokens[index + 1]
        local last = position == count
        if last and after and after.line == token.line then return nil end
        if not last and not (after and after.value == ",") then return nil end
        index = index + (last and 1 or 2)
    end
    return values
end

local function local_names(tokens, from)
    local names, index = {}, from
    while tokens[index] and (tokens[index].kind == "name" or tokens[index].value == ",") do
        if tokens[index].kind == "name" then names[#names + 1] = tokens[index].value end
        index = index + 1
    end
    return names, index
end

local function field_name(tokens, index)
    local token = tokens[index]
    if token.kind ~= "name" or not tokens[index + 1] or tokens[index + 1].value ~= "." then return nil end
    local name, equals = tokens[index + 2], tokens[index + 3]
    return name and name.kind == "name" and equals and equals.value == "=" and name.value or nil
end

local function names_and_start(tokens, index)
    if tokens[index].value ~= "local" then return { field_name(tokens, index) }, index + 4 end
    local names, after = local_names(tokens, index + 1)
    if tokens[after] and tokens[after].value == "=" then return names, after + 1 end
    return {}, after
end

local function constants_at(tokens, index)
    local names, from = names_and_start(tokens, index)
    local values = #names > 0 and literal_values(tokens, from, #names)
    local out = {}
    for position, name in ipairs(names) do
        if values and name:find(CONSTANT_NAME) then out[#out + 1] = { name = name, value = values[position] } end
    end
    return out
end

-- Every named constant of a source: a top-level "local NAME = literal" or "module.NAME = literal".
function cleanliness.constants(text)
    local tokens, out = lua_source.tokens(text), {}
    for index, token in ipairs(tokens) do
        if starts_line(tokens, index) and (token.value == "local" or field_name(tokens, index)) then
            for _, constant in ipairs(constants_at(tokens, index)) do
                constant.line = token.line
                out[#out + 1] = constant
            end
        end
    end
    return out
end

return cleanliness
