--------------------------------------------------------------------------------
-- LootGuru -- loot decisions
--
-- The looter asks ns.Decide(item) for each item in the loot window. Modules
-- plug in two kinds of answer:
--
--   ns.RegisterRule{ id, kind, check = fn(item) -> reason|nil }
--       "leave this item": the ignore list (kind "list") and the filters
--       (kind "filter"). The first rule that answers wins.
--   ns.RegisterExemption{ id, overrides = { filter = true }, check = fn(item) -> reason|nil }
--       "loot it anyway", but only over the rule kinds it names. BoeGuard
--       overrides filters and not the list: a Bind on Equip green caught by
--       "ignore greens" is kept, while one the player put on the list by hand
--       stays where they asked (they were warned when adding it).
--
-- item = { id, link, name, quality, classID, subclassID, bindType, isQuestItem }
-- Decide returns skip (bool), reason (text), and the exemption's reason when one
-- turned a skip into a loot.
--------------------------------------------------------------------------------

local _, ns = ...

local rules, exemptions = {}, {}

function ns.RegisterRule(def) rules[#rules + 1] = def end
function ns.RegisterExemption(def) exemptions[#exemptions + 1] = def end

function ns.Decide(item)
    for _, rule in ipairs(rules) do
        local reason = rule.check(item)
        if reason then
            for _, ex in ipairs(exemptions) do
                if ex.overrides and ex.overrides[rule.kind] then
                    local why = ex.check(item)
                    if why then return false, reason, why end
                end
            end
            return true, reason
        end
    end
    return false
end
