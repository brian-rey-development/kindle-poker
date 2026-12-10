local career = require("poker/career/career")
local staking = require("poker/career/staking")
local util = require("poker/core/util")

local lifecycle = {}

local Lifecycle = {}
Lifecycle.__index = Lifecycle

function lifecycle.new(ledger, hall, history)
    return setmetatable({ ledger = ledger, hall = hall, history = history }, Lifecycle)
end

function Lifecycle:summary()
    return career.summary(self.ledger:career())
end

function Lifecycle:day()
    return self.ledger:career().day
end

function Lifecycle:stake()
    return self.ledger:career().stake
end

function Lifecycle:is_over()
    return self.ledger:career().over
end

function Lifecycle:archive()
    self.hall:add(self:summary())
end

local function persist_archiving(self, changes, over)
    local saved, err = self.ledger:persist(changes)
    if saved and over then
        self:archive()
    end
    return saved, err
end

-- The career ends here when the bankroll no longer covers a table, and a career that ends enters the hall.
function Lifecycle:settle(current, last_session)
    local checked, over = career.check_over(current)
    return persist_archiving(self, {
        career = checked, table = util.CLEAR, last_session = last_session or self.ledger:last_session(),
    }, over)
end

-- Chips that cannot go back to a table go back to the bankroll, so a damaged file never costs money.
function Lifecycle:refund()
    return self:settle(career.refund(self.ledger:career()))
end

function Lifecycle:rest()
    return self.ledger:persist({ career = career.rest(self.ledger:career()) })
end

function Lifecycle:accept_stake()
    return self.ledger:persist({ career = staking.accept(self.ledger:career()) })
end

function Lifecycle:decline_stake()
    local ended, over = career.decline_stake(self.ledger:career())
    return persist_archiving(self, { career = ended }, over)
end

function Lifecycle:new_career()
    local restarted, err = self.ledger:restart()
    if not restarted then
        return nil, err
    end
    self.history:reset()
    return true
end

return lifecycle
