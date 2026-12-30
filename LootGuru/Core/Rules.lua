--------------------------------------------------------------------------------
-- LootGuru -- loot decisions
--
-- The looter asks ns.Decide(item) for each item in the loot window. Modules
-- plug in two kinds of answer:
--
--   ns.RegisterRule{ id, kind, check = fn(item) -> reason|nil }
--       "leave this item": the ignore list (kind "list"), the quality, type and
--       cheap-grey filters (kind "filter"), quest starters of done quests
--       (kind "quest").
--   ns.RegisterExemption{ id, overrides = { filter = true }, check = fn(item) -> reason|nil, quiet? }
--       "loot it anyway", but only over the rule kinds it names. BoeGuard,
--       "always take valuable items" and an ignore-list keep cap override
--       filters only: a Bind on Equip green caught by "ignore greens" is kept,
--       while one the player put on the list by hand stays where they asked.
--       quiet = true: the looter doesn't announce it (a keep cap would otherwise
--       print a line on every loot).
--
-- An exempted match doesn't end the search: a later rule the exemption doesn't
-- override (a done quest's starter after a filter) can still leave the item.
--
-- item = { id, link, name, quality, classID, subclassID, bindType, sellPrice, loaded,
--          isQuestItem, startsQuest (quest id, where the client says), count (in the slot) }
-- Decide returns skip (bool), reason (text), and, when an exemption turned a
-- skip into a loot, its reason and the exemption itself.
--------------------------------------------------------------------------------

local _, ns = ...

local rules, exemptions = {}, {}

function ns.RegisterRule(def) rules[#rules + 1] = def end
function ns.RegisterExemption(def) exemptions[#exemptions + 1] = def end

local function Exempt(item, kind)
    for _, ex in ipairs(exemptions) do
        if ex.overrides and ex.overrides[kind] then
            local why = ex.check(item)
            if why then return why, ex end
        end
    end
end

function ns.Decide(item)
    local keptReason, keptWhy, keptBy
    for _, rule in ipairs(rules) do
        local reason = rule.check(item)
        if reason then
            local why, ex = Exempt(item, rule.kind)
            if not why then return true, reason end
            if not keptWhy then keptReason, keptWhy, keptBy = reason, why, ex end
        end
    end
    if keptWhy then return false, keptReason, keptWhy, keptBy end
    return false
end
