local env = require("support/coach_env")
local drills = require("poker/coach/drills")
local i18n = require("poker/i18n/init")
local rng = require("poker/core/rng")

local PREFIXES = { "coach", "stats", "career" }
local LANGUAGES = { "es", "en" }
local PLUGIN = "poker.koplugin/poker/"
local SEED = 5

local function strings_of(lang, prefix)
    return require("poker/i18n/" .. lang .. "/" .. prefix)
end

local function placeholders(text)
    local names = {}
    for name in text:gmatch("{(%w+)}") do
        names[#names + 1] = name
    end
    table.sort(names)
    return table.concat(names, ",")
end

local function source_files(layer)
    local files = {}
    local pipe = io.popen('find "' .. PLUGIN .. layer .. '" -name "*.lua"')
    for path in pipe:lines() do
        files[#files + 1] = path
    end
    pipe:close()
    return files
end

local function key_literals(prefix)
    local keys = {}
    for _, path in ipairs(source_files(prefix)) do
        local file = assert(io.open(path))
        for key in file:read("*a"):gmatch('"(' .. prefix .. "%." .. '[%w_%.]+)"') do
            keys[key] = path
        end
        file:close()
    end
    return keys
end

describe("coach, stats and career translations", function()
    it("define the same keys in both languages with the same placeholders", function()
        for _, prefix in ipairs(PREFIXES) do
            local es, en = strings_of("es", prefix), strings_of("en", prefix)
            for key, text in pairs(es) do
                assert.is_string(en[key], "missing in en " .. key)
                assert.are.equal(placeholders(text), placeholders(en[key]), key)
            end
            for key in pairs(en) do
                assert.is_string(es[key], "missing in es " .. key)
            end
        end
    end)

    it("stay in their namespace and follow the copy rules", function()
        for _, prefix in ipairs(PREFIXES) do
            for _, lang in ipairs(LANGUAGES) do
                for key, text in pairs(strings_of(lang, prefix)) do
                    assert.is_truthy(key:find("^" .. prefix .. "%.[%w_.]+$"), key)
                    assert.is_nil(text:find("!", 1, true), key)
                    assert.is_nil(text:find(":", 1, true), key)
                    assert.is_nil(text:find("\226\128\148", 1, true), key)
                end
            end
        end
    end)

    it("cover every key the code can emit", function()
        for _, prefix in ipairs(PREFIXES) do
            local literals = key_literals(prefix)
            assert.is_truthy(next(literals) or prefix ~= "coach")
            for key, path in pairs(literals) do
                for _, lang in ipairs(LANGUAGES) do
                    assert.is_string(strings_of(lang, prefix)[key], key .. " in " .. path)
                end
            end
        end
    end)
end)

local function unresolved(text)
    return text:find("{", 1, true) ~= nil
end

describe("coach texts", function()
    local analyze = env.load_analyze()
    local explain = require("poker/coach/explain")

    local function full_params()
        local view = { blinds = { big = 50 }, to_call = 100, legal = { check = false } }
        local analysis = { equity = 0.4, pot_odds = 0.25, pot = 300, ev = { call = 20 },
            raise = { value = 55, total = 400, fold_prob = 0.3 } }
        local detail = { kind = "fold", best = "call", verdict = "mistake", chosen_ev = 0, best_ev = 20, loss = 20 }
        return explain.review(view, analysis, detail).params
    end

    it("use only parameters the coach provides, in both languages", function()
        local params = full_params()
        for _, lang in ipairs(LANGUAGES) do
            local t = i18n.new(lang)
            for key in pairs(strings_of(lang, "coach")) do
                if key:find("^coach%.advise%.") or key:find("^coach%.review%.") then
                    assert.is_false(unresolved(t(key, params)), key .. " " .. lang)
                end
            end
        end
    end)

    it("render the advice and review of a real hand without leftovers", function()
        local fixture = require("fixtures/hand_headsup")
        local reviews = assert(analyze.review(fixture.hand_record, 1, rng.new(SEED), env.fake_clock(1), 30))
        for _, lang in ipairs(LANGUAGES) do
            local t = i18n.new(lang)
            for _, review in ipairs(reviews) do
                assert.is_false(unresolved(t(review.explain.key, review.explain.params)), lang)
            end
        end
    end)

    it("render every kind of drill with its options and explanation", function()
        for _, lang in ipairs(LANGUAGES) do
            local t = i18n.new(lang)
            for _, kind in ipairs(drills.KINDS) do
                local drill = assert(drills.generate(kind, rng.new(SEED)))
                assert.is_false(unresolved(t(drill.prompt.key, drill.prompt.params)), kind)
                for _, option in ipairs(drill.options) do
                    assert.is_false(unresolved(t(option.label_key, option.params)), kind)
                end
                local verdict = assert(drills.check(drill, drill.answer, t))
                assert.is_false(unresolved(t(verdict.explain.key, verdict.explain.params)), kind)
            end
        end
    end)
end)
