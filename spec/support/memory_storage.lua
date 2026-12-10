-- A storage backend that keeps files as Lua text, like the device does, so a spec sees what a save
-- really keeps: functions, cycles and numbers a file cannot hold fail here and not only on the Kindle.
local memory_storage = {}

local function key_text(key)
    if type(key) == "string" then
        return string.format("[%q]", key)
    end
    assert(type(key) == "number" and key == key and math.abs(key) ~= math.huge, "unsupported key")
    return "[" .. tostring(key) .. "]"
end

local function serialize(value, depth)
    assert(depth < 40, "table is too deep or has a cycle")
    local kind = type(value)
    if kind == "string" then
        return string.format("%q", value)
    end
    if kind == "number" then
        assert(value == value and math.abs(value) ~= math.huge, "number a file cannot hold")
        return string.format("%.17g", value)
    end
    if kind == "boolean" then
        return tostring(value)
    end
    assert(kind == "table", "cannot save a " .. kind)
    local parts = {}
    for key, item in pairs(value) do
        parts[#parts + 1] = key_text(key) .. "=" .. serialize(item, depth + 1)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function parse(text)
    local chunk = loadstring("return " .. text)
    if not chunk then
        return nil
    end
    setfenv(chunk, {})
    local ok, data = pcall(chunk)
    return ok and type(data) == "table" and data or nil
end

function memory_storage.new(files)
    local backend = { files = files or {}, saves = 0, synced = 0 }
    function backend.load(name)
        local text = backend.files[name]
        return text and parse(text) or nil
    end
    function backend.save(name, data, options)
        if backend.failing then
            return nil, { code = "write_failed" }
        end
        backend.files[name] = serialize(data, 0)
        backend.saves = backend.saves + 1
        if not options or options.sync ~= false then
            backend.synced = backend.synced + 1
        end
        return true
    end
    function backend.exists(name)
        return backend.files[name] ~= nil
    end
    function backend.backup(name, copy_name)
        backend.files[copy_name] = backend.files[name]
        return true
    end
    function backend.remove(name)
        backend.files[name] = nil
        return true
    end
    return backend
end

function memory_storage.copy_of(backend)
    local files = {}
    for name, text in pairs(backend.files) do
        files[name] = text
    end
    return memory_storage.new(files)
end

return memory_storage
