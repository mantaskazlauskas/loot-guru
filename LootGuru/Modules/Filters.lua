--------------------------------------------------------------------------------
-- LootGuru -- filters by quality and item type
--
-- Leave whole groups of items behind: a quality (greys, whites, ...) or a type
-- (food and drink, potions, trade goods, ...). A "filter" rule (Core/Rules.lua),
-- so exemptions like the BoE guard can overrule it.
--
-- Quest items are never filtered: a quest item that's common quality or a
-- "consumable" would otherwise vanish with a broad filter and the quest would
-- stall. The ignore list still takes them (that's how the player drops a quest
-- starter for a quest they've done).
--
-- Types are class/subclass ids from the client's item data, the same on every
-- client; their names come from the client (GetItemSubClassInfo), so they're in
-- the game's language, with an English fallback.
--------------------------------------------------------------------------------

local _, ns = ...

local QUALITIES = {
    { q = 0, label = "Poor (grey)" },
    { q = 1, label = "Common (white)" },
    { q = 2, label = "Uncommon (green)" },
    { q = 3, label = "Rare (blue)" },
}

-- key -> class and subclass (nil = the whole class). Keys are what's saved.
local TYPES = {
    { key = "food",     class = 0,  sub = 5,  label = "Food & Drink" },
    { key = "potion",   class = 0,  sub = 1,  label = "Potions" },
    { key = "elixir",   class = 0,  sub = 2,  label = "Elixirs" },
    { key = "flask",    class = 0,  sub = 3,  label = "Flasks" },
    { key = "scroll",   class = 0,  sub = 4,  label = "Scrolls" },
    { key = "bandage",  class = 0,  sub = 7,  label = "Bandages" },
    { key = "tradegoods", class = 7,          label = "Trade Goods" },
    { key = "recipe",   class = 9,            label = "Recipes" },
    { key = "junk",     class = 15, sub = 0,  label = "Junk" },
    { key = "weapon",   class = 2,            label = "Weapons" },
    { key = "armor",    class = 4,            label = "Armor" },
    { key = "container", class = 1,           label = "Bags" },
}

local defaults = { quality = {}, types = {} }
for _, t in ipairs(QUALITIES) do defaults.quality[t.q] = false end
for _, t in ipairs(TYPES) do defaults.types[t.key] = false end

local M = ns.NewModule("filters", { defaults = defaults })

local function TypeLabel(t)
    local name = t.sub and ns.ItemSubClassName(t.class, t.sub) or ns.ItemClassName(t.class)
    return (type(name) == "string" and name ~= "") and name or t.label
end

local function Match(item)
    local db = M.db
    if not db or item.isQuestItem or item.classID == ns.CLASS_QUEST then return nil end
    if item.quality and db.quality[item.quality] then
        for _, t in ipairs(QUALITIES) do
            if t.q == item.quality then return t.label:match("%((.-)%)") .. " items" end
        end
    end
    if item.classID then
        for _, t in ipairs(TYPES) do
            if db.types[t.key] and item.classID == t.class and (t.sub == nil or item.subclassID == t.sub) then
                return TypeLabel(t)
            end
        end
    end
end

ns.RegisterRule({ id = "filters", kind = "filter", check = Match })

ns.RegisterOptionsSection({
    id = "filters", title = "Leave behind by quality", order = 20,
    build = function(parent, width)
        local S = ns.Style
        local col = math.floor(width / 2)
        for i, t in ipairs(QUALITIES) do
            local r = S.Toggle(parent, t.label, function() return M.db.quality[t.q] end,
                function(v) M.db.quality[t.q] = v end)
            r.label:SetTextColor(ns.QualityColor(t.q))
            r:SetScript("OnLeave", function() r.label:SetTextColor(ns.QualityColor(t.q)) end)
            r:SetPoint("TOPLEFT", ((i - 1) % 2) * col, -math.floor((i - 1) / 2) * 24)
        end
        return math.ceil(#QUALITIES / 2) * 24
    end,
})

ns.RegisterOptionsSection({
    id = "types", title = "Leave behind by type", order = 30,
    build = function(parent, width)
        local S = ns.Style
        local cols = 3
        local col = math.floor(width / cols)
        for i, t in ipairs(TYPES) do
            local r = S.Toggle(parent, TypeLabel(t), function() return M.db.types[t.key] end,
                function(v) M.db.types[t.key] = v end)
            r:SetPoint("TOPLEFT", ((i - 1) % cols) * col, -math.floor((i - 1) / cols) * 24)
        end
        local rows = math.ceil(#TYPES / cols)
        local note = S.Note(parent, "Quest items are never left behind by a filter; put one on the ignore list to leave it.", width)
        note:SetPoint("TOPLEFT", 0, -rows * 24 - 4)
        return rows * 24 + 22
    end,
})
