local bit = require("bit")

local band, bxor, rshift, lshift, rol, tobit = bit.band, bit.bxor, bit.rshift, bit.lshift, bit.rol, bit.tobit

local rng = {}
rng.__index = rng

rng.WORDS = 4

local TWO_32 = 4294967296
local HALF_WORD_BITS = 16
local HALF_WORD_MASK = 0xffff
local HALF_WORD_RANGE = lshift(1, HALF_WORD_BITS)
local GOLDEN = 0x9e3779b9
local FNV_OFFSET = 0x811c9dc5
local FNV_PRIME = 16777619
local FMIX_MULTIPLY_A, FMIX_SHIFT, FMIX_MULTIPLY_B = 0x85ebca6b, 13, 0xc2b2ae35
local SCRAMBLE_MULTIPLY_A, SCRAMBLE_ROTATE, SCRAMBLE_MULTIPLY_B = 5, 7, 9
local STATE_SHIFT, STATE_ROTATE = 9, 11

-- Exact 32-bit multiply: a plain a * b loses low bits once the product passes 2^53.
local function imul(a, b)
    local al, ah = band(a, HALF_WORD_MASK), rshift(a, HALF_WORD_BITS)
    local bl, bh = band(b, HALF_WORD_MASK), rshift(b, HALF_WORD_BITS)
    return tobit(al * bl + tobit((ah * bl + al * bh) * HALF_WORD_RANGE))
end

local function fmix(h)
    h = imul(bxor(h, rshift(h, HALF_WORD_BITS)), FMIX_MULTIPLY_A)
    h = imul(bxor(h, rshift(h, FMIX_SHIFT)), FMIX_MULTIPLY_B)
    return bxor(h, rshift(h, HALF_WORD_BITS))
end

local function unsigned(x)
    return x < 0 and x + TWO_32 or x
end

local function copy_state(words)
    return setmetatable({ unpack(words, 1, rng.WORDS) }, rng)
end

local function is_all_zero(words)
    for i = 1, rng.WORDS do
        if words[i] ~= 0 then return false end
    end
    return true
end

local function hash_label(label)
    local h = FNV_OFFSET
    for i = 1, #label do
        h = imul(bxor(h, label:byte(i)), FNV_PRIME)
    end
    return h
end

function rng.new(seed)
    local x = tobit(seed)
    local s = {}
    for i = 1, rng.WORDS do
        x = tobit(x + GOLDEN)
        s[i] = fmix(x)
    end
    if is_all_zero(s) then
        s[1] = 1
    end
    return copy_state(s)
end

function rng.derive(seed, label)
    return rng.new(bxor(fmix(tobit(seed)), hash_label(label)))
end

-- xoshiro128**. The state mutates in place because this runs inside the equity loop.
function rng.next_u32(r)
    local s0, s1, s2, s3 = r[1], r[2], r[3], r[4]
    local result = imul(rol(imul(s1, SCRAMBLE_MULTIPLY_A), SCRAMBLE_ROTATE), SCRAMBLE_MULTIPLY_B)
    local t = lshift(s1, STATE_SHIFT)
    s2 = bxor(s2, s0)
    s3 = bxor(s3, s1)
    s1 = bxor(s1, s2)
    s0 = bxor(s0, s3)
    r[1], r[2], r[3], r[4] = s0, s1, bxor(s2, t), rol(s3, STATE_ROTATE)
    return unsigned(result)
end

-- Draws from 1 to n without checking n, for hot loops whose caller has already proved 1 <= n <= 2^32.
function rng.draw_below(r, n)
    local limit = TWO_32 - TWO_32 % n
    local u = rng.next_u32(r)
    while u >= limit do
        u = rng.next_u32(r)
    end
    return u % n + 1
end

function rng.next_int(r, n)
    if not (n >= 1 and n <= TWO_32) then
        error("rng.next_int needs a range from 1 to 2^32, got " .. tostring(n), 2)
    end
    return rng.draw_below(r, n)
end

function rng.next_float(r)
    return rng.next_u32(r) / TWO_32
end

function rng.snapshot(r)
    return { unpack(r, 1, rng.WORDS) }
end

function rng.restore(snapshot)
    return copy_state(snapshot)
end

return rng
