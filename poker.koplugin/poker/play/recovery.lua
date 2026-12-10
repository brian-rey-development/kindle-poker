local career = require("poker/career/career")
local session_result = require("poker/play/session_result")

local recovery = {}

-- A table that was paid but never closed still owes the player the end of the career, the result of the
-- last hand and the history of that hand.
local function close_paid_table(ledger, lifecycle, history, entry)
    if entry.pending then
        history:append(entry.pending)
    end
    local current = ledger:career()
    return lifecycle:settle((career.pass_day(current)), session_result.of_entry(entry, current))
end

-- Puts the ledger right after a launch that found chips with no table, or a table with no chips.
function recovery.run(ledger, lifecycle, history)
    local seated, entry = ledger:career().seated, ledger:table_entry()
    if seated and (not entry or entry.venue_id ~= seated.venue_id) then
        lifecycle:refund()
    elseif entry and not seated then
        close_paid_table(ledger, lifecycle, history, entry)
    end
    if lifecycle:is_over() then
        lifecycle:archive()
    end
end

return recovery
