local analyze = require("poker/coach/analyze")
local hand_record = require("poker/stats/hand_record")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")

local hand_review = {}

local HERO = session.HUMAN_SEAT

local function review_of(run, record)
    local generator = rng.derive(run.seed + record.hand_number, "review")
    local ok, result = pcall(analyze.review, record, HERO, generator, run.clock, run.budgets.review_ms)
    return ok and result or nil
end

-- Writes the hand that the table has settled into the history, with the coach review when the player has
-- the coach on. Returns true once the history holds the hand.
function hand_review.file(run, with_review)
    local record = run.pending
    if not record then
        return false
    end
    local review = with_review and run.game:preferences().coach and review_of(run, record) or nil
    return run.game:append_history(hand_record.with_review(record, review)) and true or false
end

return hand_review
