-- The loot window: what's taken, what's left, the game's Auto Loot, the BoE guard.
local ns = ...

Item(100, "Fiery Amulet", 2, 4, 0, 1)        -- quest starter the player is done with (BoP green)
Item(101, "Broken Tooth", 0, 15, 0, 0)       -- grey junk
Item(102, "Bloodied Note", 0, 12, 0, 0)      -- grey quest item
Item(103, "Ruffian Belt", 2, 4, 1, 2)        -- BoE green
Item(104, "Sharp Axe", 3, 2, 1, 1)           -- blue BoP
Item(105, "Tough Jerky", 1, 0, 5, 0)         -- food

Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

check("the game's Auto Loot is turned off", cvars.autoLootDefault == "0")
check("and remembered as on", LootGuruDB.global.looter.savedAutoLoot == true)
check("and the player is told how to take everything", ChatHas("Hold Shift"))

ns.AddIgnore(100)
local f = prof().filters
f.quality[0] = true            -- greys
f.quality[2] = true            -- greens
f.types.food = true

local function Window()
    OpenLoot({
        { type = 2 },                          -- 1 coins
        { type = 1, id = 100 },                -- 2 ignored by id
        { type = 1, id = 101 },                -- 3 grey: filtered
        { type = 1, id = 102, quest = true },  -- 4 grey quest item: never filtered
        { type = 1, id = 103 },                -- 5 BoE green: filter overruled
        { type = 1, id = 104 },                -- 6 blue: looted
        { type = 1, id = 105 },                -- 7 food: filtered
    })
end

Window()
local from = #chat + 1
Fire("LOOT_READY", false)
check("coins looted", Looted(1))
check("ignored item left", not Looted(2))
check("grey left by the quality filter", not Looted(3))
check("grey quest item looted", Looted(4))
check("BoE green looted despite the greens filter", Looted(5))
check("blue looted", Looted(6))
check("food left by the type filter", not Looted(7))
check("window not closed while looted slots are still clearing", not closed)
ClearLooted()
check("window closed once they have, with only left-behind items in it", closed)
check("chat names what was left and why", ChatHas("left .*Fiery Amulet.*ignore list", from)
    and ChatHas("Broken Tooth.*grey", from))
check("BoE kept is announced", ChatHas("kept .*Ruffian Belt.*Bind on Equip", from) and #notices == 1 and #sounds == 1)

local n = #looted
Fire("LOOT_OPENED", false)
check("LOOT_OPENED after LOOT_READY doesn't loot twice", #looted == n)
Fire("LOOT_CLOSED")

Window()
Fire("LOOT_READY", true)
check("with Shift (autoloot) LootGuru stays out", #looted == 0)
Fire("LOOT_CLOSED")

prof().boe.protect = false
Window()
Fire("LOOT_READY", false)
check("guard off: the BoE green is left too", not Looted(5))
Fire("LOOT_CLOSED")
prof().boe.protect = true

-- A slot being rolled for is left alone, and the window stays open for the roll.
OpenLoot({ { type = 1, id = 101 }, { type = 1, id = 104, locked = true } })
Fire("LOOT_READY", false)
check("locked slot not touched", not Looted(2))
check("window left open while a roll is on", not closed)
Fire("LOOT_CLOSED")

-- A Bind on Pickup prompt (in a group) keeps the window open for the player.
OpenLoot({ { type = 1, id = 101 }, { type = 1, id = 104 } })
Fire("LOOT_READY", false)
Fire("LOOT_BIND_CONFIRM", 2)
ClearLooted(2)
check("BoP confirmation: window left open", Looted(2) and not closed)
Fire("LOOT_CLOSED")

-- Full bags: a looted slot never clears, so the window stays for the player to see.
OpenLoot({ { type = 1, id = 101 }, { type = 1, id = 104 } })
Fire("LOOT_READY", false)
ClearLooted(2)
check("slot that couldn't be looted: window left open", not closed)
Fire("LOOT_CLOSED")

-- Retail's "Warbound until equipped" counts as BoE.
Item(107, "Warbound Cloak", 2, 4, 1, 9)
OpenLoot({ { type = 1, id = 107 } })
Fire("LOOT_READY", false)
check("Warbound-until-equipped green kept by the guard", Looted(1))
Fire("LOOT_CLOSED")

-- Nothing left behind: the game closes the window itself.
OpenLoot({ { type = 1, id = 104 } })
Fire("LOOT_READY", false)
check("nothing skipped: window not force-closed", Looted(1) and not closed)
Fire("LOOT_CLOSED")

SlashCmdList.LOOTGURU("off")
check("/lg off gives the game's Auto Loot back", cvars.autoLootDefault == "1" and LootGuruDB.global.looter.savedAutoLoot == false)
Window()
Fire("LOOT_READY", false)
check("off: nothing looted by LootGuru", #looted == 0)
Fire("LOOT_CLOSED")
SlashCmdList.LOOTGURU("on")
check("/lg on turns it off again", cvars.autoLootDefault == "0")

-- Before the account CVars arrive, the value read isn't the player's: leave it.
cvarsLoaded = false
SlashCmdList.LOOTGURU("off")
cvars.autoLootDefault = "1"
SlashCmdList.LOOTGURU("on")
check("CVars not loaded yet: nothing changed or saved", cvars.autoLootDefault == "1")
cvarsLoaded = true

-- The server turning it back on after login is caught on VARIABLES_LOADED and 5 s after login.
cvars.autoLootDefault = "1"
Fire("VARIABLES_LOADED")
check("re-synced on VARIABLES_LOADED", cvars.autoLootDefault == "0")
cvars.autoLootDefault = "1"
RunLater()
check("re-synced after login", cvars.autoLootDefault == "0")

-- An item whose data isn't loaded has no bind type: the guard keeps it.
Item(106, "Mystery Bracers", 2, 4, 1, 2, false)
OpenLoot({ { type = 1, id = 106 } })
Fire("LOOT_READY", false)
check("unloaded item caught by a filter is kept to be safe", Looted(1))
Fire("LOOT_CLOSED")
