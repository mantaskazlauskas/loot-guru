-- Quest starters for done quests, vendor-value rules and "keep up to N" caps.
local ns = ...

Item(200, "Dusty Letter", 1, 12, 0, 1)                -- quest starter
Item(201, "Cracked Pottery", 0, 15, 0, 0); items[201].price = 50     -- cheap grey
Item(202, "Jade Ring", 2, 4, 0, 1); items[202].price = 20000         -- green worth 2g
Item(203, "Gilded Idol", 2, 15, 0, 0); items[203].price = 50000      -- worth 5g, on the ignore list
Item(204, "Linen Cloth", 1, 7, 5, 0); items[204].price = 13
Item(205, "Mossy Bone", 0, 15, 0, 0, false); items[205].price = 1    -- not loaded yet
Item(206, "Iron Letter", 2, 12, 0, 2)                 -- BoE-flagged quest starter

Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

-- Money text -----------------------------------------------------------------------
check("plain number is silver", ns.ParseMoney("75") == 7500)
check("units add up", ns.ParseMoney("1g 20s 5c") == 12005 and ns.ParseMoney("50S") == 5000)
check("no money in it", ns.ParseMoney("abc") == nil and ns.ParseMoney("") == nil)
check("plain text back", ns.MoneyPlain(12005) == "1g 20s 5c" and ns.MoneyPlain(0) == "0c")
check("money text falls back to plain", ns.MoneyText(1000) == "10s")
check("decimals and junk are refused", ns.ParseMoney("1.5g") == nil and ns.ParseMoney("abc5s") == nil
    and ns.ParseMoney("1g50") == nil)

-- Quest starters --------------------------------------------------------------------
doneQuests[500] = true
OpenLoot({ { type = 1, id = 200, quest = true, startsQuest = 500 },
           { type = 1, id = 200, quest = true, startsQuest = 501 },
           { type = 1, id = 200, quest = true },
           { type = 1, id = 206, quest = true, startsQuest = 500 } })
local from = #chat + 1
Fire("LOOT_READY", false)
check("starter of a done quest left", not Looted(1))
check("starter of a quest not done looted", Looted(2))
check("quest item without a quest id looted", Looted(3))
check("the BoE guard doesn't take back a done quest's starter", not Looted(4))
check("chat says why", ChatHas("Dusty Letter.*starts a quest you've done", from))
Fire("LOOT_CLOSED")

-- A starter that isn't a quest-class item: a filter catches it, the BoE guard
-- exempts that, and the quest rule after it still leaves it.
Item(207, "Ornate Locket", 2, 4, 0, 2)
prof().filters.quality[2] = true
OpenLoot({ { type = 1, id = 207, startsQuest = 500 } })
Fire("LOOT_READY", false)
check("an exempted filter match doesn't skip the quest rule", not Looted(1))
prof().filters.quality[2] = false
Fire("LOOT_CLOSED")

prof().questStarters.enabled = false
OpenLoot({ { type = 1, id = 200, quest = true, startsQuest = 500 } })
Fire("LOOT_READY", false)
check("with the option off it's looted", Looted(1))
Fire("LOOT_CLOSED")
prof().questStarters.enabled = true

-- Cheap greys -----------------------------------------------------------------------
local v = prof().value
v.cheapGreys = true            -- under 10s by default
OpenLoot({ { type = 1, id = 201 }, { type = 1, id = 201, count = 30 }, { type = 1, id = 205 } })
from = #chat + 1
Fire("LOOT_READY", false)
check("a cheap grey is left", not Looted(1))
check("a stack worth more is looted", Looted(2))
check("a grey with no price yet is looted", Looted(3))
check("chat names the threshold", ChatHas("Cracked Pottery.*worth under 10s", from))
Fire("LOOT_CLOSED")
v.cheapGreys = false

-- Always take valuable items -----------------------------------------------------------
prof().filters.quality[2] = true   -- leave greens
v.keepValuable = true              -- 1g and up by default
ns.AddIgnore(203)
local notes, snd = #notices, #sounds
OpenLoot({ { type = 1, id = 202 }, { type = 1, id = 203 } })
from = #chat + 1
Fire("LOOT_READY", false)
check("a valuable green beats the greens filter", Looted(1))
check("the ignore list still wins over value", not Looted(2))
check("chat says it was kept for its worth", ChatHas("kept .*Jade Ring.*worth 2g, though your green items", from))
check("no BoE alert or sound for it", #notices == notes and #sounds == snd)
Fire("LOOT_CLOSED")
v.valuableLimit = 30000
OpenLoot({ { type = 1, id = 202 } })
Fire("LOOT_READY", false)
check("below a raised limit the filter leaves it", not Looted(1))
Fire("LOOT_CLOSED")
prof().filters.quality[2] = false
v.keepValuable = false

-- Keep up to N ------------------------------------------------------------------------
ns.AddIgnore(204)
check("a new entry has no cap", prof().ignore.entries["id:204"].keep == nil)
check("a cap can be set", ns.SetIgnoreKeep("id:204", 200) and prof().ignore.entries["id:204"].keep == 200)
owned[204] = 150
OpenLoot({ { type = 1, id = 204, count = 20 } })
Fire("LOOT_READY", false)
check("under the cap it's looted", Looted(1))
check("the count includes the bank", countArgs[1] == true)
Fire("LOOT_CLOSED")
owned[204] = 200
OpenLoot({ { type = 1, id = 204 } })
from = #chat + 1
Fire("LOOT_READY", false)
check("at the cap it's left", not Looted(1) and ChatHas("Linen Cloth.*have 200, keeping 200", from))
Fire("LOOT_CLOSED")
ns.SetIgnoreKeep("id:204", nil)
check("the cap comes off", prof().ignore.entries["id:204"].keep == nil)

-- Under its cap a capped item beats a filter, quietly.
ns.SetIgnoreKeep("id:204", 300)
prof().filters.types.tradegoods = true
owned[204] = 10
OpenLoot({ { type = 1, id = 204 } })
from = #chat + 1
Fire("LOOT_READY", false)
check("under the cap a filter doesn't leave it", Looted(1))
check("and nothing is announced", not ChatHas("kept", from))
Fire("LOOT_CLOSED")
prof().filters.types.tradegoods = false
ns.SetIgnoreKeep("id:204", nil)

SlashCmdList.LOOTGURU("keep Linen Cloth 50")
check("/lg keep caps an entry on the list", prof().ignore.entries["id:204"].keep == 50)
SlashCmdList.LOOTGURU("keep Linen Cloth 0")
check("/lg keep 0 takes it off", prof().ignore.entries["id:204"].keep == nil)
SlashCmdList.LOOTGURU("keep 201 20")
check("/lg keep adds an item that isn't on the list", prof().ignore.entries["id:201"]
    and prof().ignore.entries["id:201"].keep == 20)
from = #chat + 1
SlashCmdList.LOOTGURU("keep Linen Cloth")
check("/lg keep without a count shows usage", ChatHas("usage: /lg keep", from))
SlashCmdList.LOOTGURU("list")
check("/lg list shows the cap", ChatHas("Cracked Pottery.*keep 20"))

-- The keep box in the window ----------------------------------------------------------------
ns.ToggleWindow("ignore")
local mv = ns.managerView
local function Select(key)
    for _, c in ipairs(mv.list.children) do
        if c.entry and c.entry.key == key then c:Click() return true end
    end
end
check("an entry can be picked", Select("id:204"))
check("the keep box is enabled for it", mv.keepSet:IsEnabled())
mv.keep:SetText("120")
mv.keepSet:Click()
check("Set caps the entry", prof().ignore.entries["id:204"].keep == 120)
mv.keep:SetText("0")
mv.keepSet:Click()
check("0 shows as an empty box", mv.keep:GetText() == "")
mv.keep:SetText("")
mv.keepSet:Click()
check("an empty box takes the cap off", prof().ignore.entries["id:204"].keep == nil)
