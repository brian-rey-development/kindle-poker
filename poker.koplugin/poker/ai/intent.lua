local intent = {}

-- The only place a wish becomes an action, so every decision ends in something the engine accepts.

function intent.safe(legal)
    if legal.check then
        return { type = "check" }
    end
    return { type = "fold" }
end

function intent.call(legal)
    if legal.call then
        return { type = "call" }
    end
    return intent.safe(legal)
end

function intent.shove(legal)
    if legal.all_in and legal.all_in > (legal.call or 0) then
        return { type = "all_in" }
    end
end

-- Returns nil when no aggressive move exists, and the caller falls back to calling or checking.
function intent.aggress(legal, total)
    local range = legal.bet or legal.raise
    if not range then
        return intent.shove(legal)
    end
    local amount = math.min(range.max, math.max(range.min, math.floor(total + 0.5)))
    if amount >= range.max then
        return { type = "all_in" }
    end
    return { type = legal.bet and "bet" or "raise", amount = amount }
end

function intent.can_aggress(legal)
    return legal.bet ~= nil or legal.raise ~= nil or intent.shove(legal) ~= nil
end

return intent
