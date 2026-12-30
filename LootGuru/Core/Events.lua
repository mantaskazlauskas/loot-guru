--------------------------------------------------------------------------------
-- LootGuru -- event dispatcher
--
-- ns.RegisterEvent(event, fn) adds a handler; handlers for one event run in
-- registration order (= .toc order). Each runs under pcall, so one broken
-- module can't stop the others from seeing the event; a handler that fails
-- five times in a row is switched off with one chat line saying why, instead
-- of an error popup on every loot window.
--------------------------------------------------------------------------------

local _, ns = ...

local MAX_FAILURES = 5
local handlers = {}
local frame = CreateFrame("Frame")

frame:SetScript("OnEvent", function(_, event, ...)
    for _, h in ipairs(handlers[event] or {}) do
        if not h.off then
            local ok, err = pcall(h.fn, ...)
            if ok then
                h.failures = 0
            else
                h.failures = h.failures + 1
                if h.failures >= MAX_FAILURES then
                    h.off = true
                    ns.Print(("stopped handling %s after %d errors: %s"):format(event, MAX_FAILURES, tostring(err)))
                end
            end
        end
    end
end)

function ns.RegisterEvent(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        frame:RegisterEvent(event)
    end
    local list = handlers[event]
    list[#list + 1] = { fn = fn, failures = 0 }
end
