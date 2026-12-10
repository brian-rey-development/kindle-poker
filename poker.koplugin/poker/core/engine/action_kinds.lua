local action_kinds = {
    FOLD = "fold",
    CHECK = "check",
    CALL = "call",
    BET = "bet",
    RAISE = "raise",
    ALL_IN = "all_in",
}

-- The kinds that an acted event records for a move that raises the bet level.
action_kinds.AGGRESSIVE = { [action_kinds.BET] = true, [action_kinds.RAISE] = true }

return action_kinds
