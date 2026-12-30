-- With one module's line taken out of the .toc, the addon still loads, its
-- commands and window work, and a loot window doesn't error.
local ns = ...

Item(400, "Linen Cloth", 1, 7, 5, 0)
Item(401, "Broken Tooth", 0, 15, 0, 0)
bags[0] = { { id = 400, count = 1 } }
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")
check("loads", ns.ready)

local from = #chat + 1
check("/lg help runs", Try(SlashCmdList.LOOTGURU, "help"))
check("window opens", Try(ns.ToggleWindow, "ignore"))
check("options tab opens", Try(ns.ShowTab, "options"))
check("auto greed tab opens", Try(ns.ShowTab, "greed"))
check("profiles tab opens", Try(ns.ShowTab, "profiles"))
check("loot log tab opens", Try(ns.ShowTab, "log"))
-- The window pcalls a tab's build; its refresh must work against the stubs too.
check("loot log tab refreshes", Try(ns.Refresh))
check("a loot roll doesn't error", Try(StartRoll, 1, { id = 400 }))
check("a profile switch doesn't error", Try(ns.SetProfile, "Other"))
check("nothing failed to build", not ChatHas("couldn't build", from) and not ChatHas("failed to start", from))

check("adding to the list doesn't error", Try(ns.AddIgnoreText, "Linen Cloth"))
OpenLoot({ { type = 2 }, { type = 1, id = 400 }, { type = 1, id = 401 } })
check("a loot window doesn't error", Try(Fire, "LOOT_READY", false))
local hasLooter, hasList = not SKIPPED["Modules\\Looter.lua"], not SKIPPED["Modules\\IgnoreList.lua"]
check("coins looted when the looter is there", Looted(1) == hasLooter)
check("the ignored item left only with both looter and list", Looted(2) == (hasLooter and not hasList))
