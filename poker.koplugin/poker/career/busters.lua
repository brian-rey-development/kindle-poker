local busters = {}

-- The character who busted the player most often, with the count. Ties go to the lowest id.
function busters.top(busted_by)
    local best_id, best_count
    for id, count in pairs(busted_by or {}) do
        if not best_count or count > best_count or (count == best_count and id < best_id) then
            best_id, best_count = id, count
        end
    end
    return best_id, best_count
end

return busters
