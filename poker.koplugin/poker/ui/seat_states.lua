local statuses = require("poker/core/engine/statuses")

return {
    OUT = statuses.OUT,
    FOLDED = statuses.FOLDED,
    ALL_IN = statuses.ALL_IN,
    ACTIVE = statuses.ACTIVE,
    TO_ACT = "to_act",
}
