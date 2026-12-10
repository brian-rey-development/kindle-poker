local refresh = {}

local FULL_MODE = "full"
local DEFAULT_BATCH_MODE = "ui"
local DEFAULT_LIMIT = 8
local SETTLE_SECONDS = 2
local HANDS_PER_FLASH = 10
local MAX_REGIONS = 2
-- Every region costs the panel one update cycle, in pixels of area the update could have covered instead.
local REGION_COST = 20000
local FLASH_MODES = { full = true, flashui = true, flashpartial = true }

local Policy = {}
Policy.__index = Policy

function refresh.new(options)
    options = options or {}
    return setmetatable({
        limit = options.limit or DEFAULT_LIMIT,
        batch_mode = options.batch_mode or DEFAULT_BATCH_MODE,
        count = 0,
        hands = 0,
    }, Policy)
end

function Policy:reset()
    self.count, self.hands = 0, 0
end

function Policy:flash()
    self:reset()
    return FULL_MODE, nil
end

function Policy:hand_due()
    self.hands = self.hands + 1
    return self.hands >= HANDS_PER_FLASH
end

function Policy:plan(kind, rects)
    if kind == "full" or (kind == "hand_start" and self:hand_due()) then return self:flash() end
    if #rects == 0 then return nil, nil end
    self.count = self.count + 1
    if self.count > self.limit then return self:flash() end
    return self.batch_mode, refresh.regions(rects)
end

local function area(box)
    return box.w * box.h
end

local function union(first, second)
    local left, top = math.min(first.x, second.x), math.min(first.y, second.y)
    local right = math.max(first.x + first.w, second.x + second.w)
    local bottom = math.max(first.y + first.h, second.y + second.h)
    return { x = left, y = top, w = right - left, h = bottom - top }
end

local function merge_gain(first, second)
    return area(first) + area(second) + REGION_COST - area(union(first, second))
end

local function best_pair(regions)
    local best, best_gain = nil, -math.huge
    for first = 1, #regions - 1 do
        for second = first + 1, #regions do
            local gain = merge_gain(regions[first], regions[second])
            if gain > best_gain then best, best_gain = { first, second }, gain end
        end
    end
    return best, best_gain
end

-- Merges the pair that wastes the least until merging no longer pays and at most MAX_REGIONS are left.
function refresh.regions(rects)
    local regions = { unpack(rects) }
    while #regions > 1 do
        local pair, gain = best_pair(regions)
        if gain < 0 and #regions <= MAX_REGIONS then break end
        regions[pair[1]] = union(regions[pair[1]], regions[pair[2]])
        table.remove(regions, pair[2])
    end
    return regions
end

local function signature(value)
    local kind = type(value)
    if kind == "function" then return "f" end
    if kind ~= "table" then return tostring(value) end
    local keys = {}
    for key in pairs(value) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, key in ipairs(keys) do parts[#parts + 1] = tostring(key) .. "=" .. signature(value[key]) end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function hero_signature(hero)
    local copy = {}
    for key, value in pairs(hero) do
        if key ~= "coach" then copy[key] = value end
    end
    return signature(copy)
end

function refresh.zone_signatures(model)
    local zones = {
        header = signature(model.header) .. signature(model.labels),
        board = signature(model.board),
        pot = model.pot_text,
        hero = hero_signature(model.hero),
        bottom = signature(model.actions) .. signature(model.status) .. signature(model.hero.coach)
            .. tostring(model.hand_over),
    }
    for index, seat in ipairs(model.seats) do zones["seat:" .. index] = signature(seat) end
    return zones
end

function refresh.diff(before, after)
    local changed = {}
    for zone, value in pairs(after) do
        if before[zone] ~= value then changed[#changed + 1] = zone end
    end
    table.sort(changed)
    return changed
end

local flashed_at

function refresh.settle(mode)
    local ok, time = pcall(require, "ui/time")
    if not ok then return mode end
    local now = time.now()
    if FLASH_MODES[mode] then
        flashed_at = now
    elseif flashed_at then
        if now - flashed_at < time.s(SETTLE_SECONDS) then
            require("device").screen:refreshWaitForLast()
        end
        flashed_at = nil
    end
    return mode
end

return refresh
