local kinds = { CASH = "cash", TOURNAMENT = "tournament" }

function kinds.is_tournament(holder)
    return holder.kind == kinds.TOURNAMENT
end

return kinds
