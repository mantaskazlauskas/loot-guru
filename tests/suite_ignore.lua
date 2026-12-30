-- Adding and removing ignore-list entries every way the player can.
local ns = ...

Item(200, "Linen Cloth", 1, 7, 5, 0)
Item(201, "Old Boot", 0, 15, 0, 0, false)         -- not cached
Item(202, "Wolf Fang", 0, 15, 0, 0)
Item(203, "Silver Ring", 2, 4, 0, 2)              -- BoE
Fire("ADDON_LOADED", "LootGuru")
local entries = function() return prof().ignore.entries end

ns.AddIgnore(200)
check("cached id added at once", entries()["id:200"] and entries()["id:200"].name == "Linen Cloth")

ns.AddIgnore(201)
check("uncached id waits for its data", entries()["id:201"] == nil and #pending == 1)
LoadPending()
check("and is added when it arrives", entries()["id:201"] and entries()["id:201"].name == "Old Boot")

ns.AddIgnoreText(Link(202))
check("added by link", entries()["id:202"] ~= nil)

ns.RemoveIgnore("id:202")
ns.AddIgnoreText("wolf fang")
check("a cached name becomes an id entry", entries()["id:202"] ~= nil and entries()["name:wolf fang"] == nil)

ns.AddIgnoreText("Glowing Shard")
check("an unknown name is kept by name", entries()["name:glowing shard"] and entries()["name:glowing shard"].name == "Glowing Shard")
check("and matches a loot slot by name", ns.IsOnIgnoreList({ name = "GLOWING SHARD" }) == "name:glowing shard")

ns.AddIgnoreText("12345")
LoadPending()
check("an id that's no item says so", ChatHas("no item with id 12345") and entries()["id:12345"] == nil)

-- BoE: asked first.
ns.AddIgnore(203)
check("a BoE item asks first", #popups == 1 and entries()["id:203"] == nil)
AcceptPopup()
check("and is added on Yes", entries()["id:203"] ~= nil)
check("a BoE on the list stays ignored (the guard only overrules filters)",
    ns.Decide({ id = 203, bindType = 2, loaded = true }) == true)

local from = #chat + 1
SlashCmdList.LOOTGURU("remove linen cloth")
check("/lg remove by name", entries()["id:200"] == nil and ChatHas("no longer ignoring Linen Cloth", from))
SlashCmdList.LOOTGURU("remove Glowing Shard")
check("/lg remove a name entry", entries()["name:glowing shard"] == nil)
from = #chat + 1
SlashCmdList.LOOTGURU("remove nothing here")
check("/lg remove of something not listed says so", ChatHas("isn't on the ignore list", from))
SlashCmdList.LOOTGURU("add 200")
check("/lg add by id", entries()["id:200"] ~= nil)
from = #chat + 1
SlashCmdList.LOOTGURU("list")
check("/lg list prints the entries", ChatHas("ignored:", from) and ChatHas("Linen Cloth", from))
