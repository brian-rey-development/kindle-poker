local live_source = {}

local HERO_SEAT = 1

local LiveSource = {}
LiveSource.__index = LiveSource

function live_source.new(options)
    return setmetatable({
        session = options.session,
        api = options.api,
        driver = options.driver,
        legal = options.legal,
        advise = options.advise,
        describe = options.describe,
        driver_deps = { clock = options.clock, budget_ms = options.budget_ms },
    }, LiveSource)
end

function LiveSource:frame(events)
    local state = self.api.current_hand(self.session)
    local hero_turn = state.to_act == HERO_SEAT
    return {
        session = self.describe(self.session),
        state = state,
        turn = {
            legal = hero_turn and self.legal(state) or nil,
            advice = hero_turn and self.advise and self.advise(state) or nil,
            pending_events = events,
        },
    }
end

function LiveSource:open()
    return self:frame({})
end

function LiveSource:human_act(action)
    local session, events = self.driver.human_act(self.session, action)
    if not session then return nil, events end
    self.session = session
    return self:frame(events)
end

function LiveSource:advance()
    local session, events = self.driver.advance(self.session, self.driver_deps)
    self.session = session
    return self:frame(events)
end

function LiveSource:next_hand()
    local finished = self.api.finish_hand(self.session, self.api.current_hand(self.session))
    local session, _, events = self.api.start_hand(finished)
    self.session = session
    return self:frame(events)
end

function LiveSource.close() end

return live_source
