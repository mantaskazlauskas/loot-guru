-- Auto greed: which rolls are greeded, the Bind on Pickup question, the
-- instance list, and the tab.
local ns = ...

Item(500, "Silk Robe", 2, 4, 1)            -- cloth
Item(501, "Silk Cloak", 2, 4, 1); items[501].equipLoc = "INVTYPE_CLOAK"
Item(502, "Iron Helm", 2, 4, 4)            -- plate
Item(503, "Short Sword", 2, 2, 7)
Item(504, "Gold Ring", 3, 4, 0)            -- misc armor: no toggle
Item(505, "Thunderfury", 5, 2, 7)          -- legendary
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")
local db = function() return prof().greed end

StartRoll(1, { id = 500 })
check("nothing chosen: no roll made", rolledOn[1] == nil)

db().cloth = true
db().weapons = true
local from = #chat + 1
StartRoll(2, { id = 500 })
check("cloth ticked: greed on a cloth robe", rolledOn[2] == 2)
check("and says so", ChatHas("greed on .*Silk Robe.*cloth", from))
StartRoll(3, { id = 501 })
check("cloaks aren't cloth armor here", rolledOn[3] == nil)
StartRoll(4, { id = 502 })
check("plate not ticked: left to the player", rolledOn[4] == nil)
StartRoll(5, { id = 503 })
check("weapons ticked: greed", rolledOn[5] == 2)
StartRoll(6, { id = 505 })
check("never on a legendary", rolledOn[6] == nil)
StartRoll(7, { id = 500, canGreed = false })
check("no Greed button: left alone", rolledOn[7] == nil)

db().cantNeed = true
StartRoll(8, { id = 504, canNeed = false })
check("can't-Need ticked: greed on what can't be Needed", rolledOn[8] == 2)
StartRoll(9, { id = 504, canNeed = true })
check("but not on what can", rolledOn[9] == nil)

-- The Bind on Pickup question: answered for our rolls only.
StartRoll(10, { id = 500, bop = true })
Fire("CONFIRM_LOOT_ROLL", 10, 2, "")
check("our greed on a BoP item is confirmed", confirmed[10] == 2)
RunLater()
check("and the game's question closed", hidden[#hidden] == "CONFIRM_LOOT_ROLL")
Fire("CONFIRM_LOOT_ROLL", 4, 1, "")
check("a roll the player made isn't confirmed for them", confirmed[4] == nil)
db().confirmBind = false
StartRoll(11, { id = 500, bop = true })
Fire("CONFIRM_LOOT_ROLL", 11, 2, "")
check("confirm off: the player answers", confirmed[11] == nil)
db().confirmBind = true

-- Instances: everything greeded inside a listed one.
db().cloth, db().weapons, db().cantNeed = false, false, false
check("adding 'here' outside an instance says so", not ns.AddGreedInstance())
instance = { id = 36, name = "Deadmines" }
SlashCmdList.LOOTGURU("greed here")
check("/lg greed here adds the instance", db().instances[36] == "Deadmines")
StartRoll(12, { id = 502 })
check("everything greeded in a listed instance", rolledOn[12] == 2)
instance = nil
StartRoll(13, { id = 502 })
check("not outside it", rolledOn[13] == nil)
SlashCmdList.LOOTGURU("greed remove 36")
check("/lg greed remove takes it off", db().instances[36] == nil)

db().enabled = false
instance = { id = 36, name = "Deadmines" }
db().instances[36] = "Deadmines"
StartRoll(14, { id = 502 })
check("auto greed off: nothing rolled", rolledOn[14] == nil)
db().enabled = true

-- The tab.
from = #chat + 1
ns.ToggleWindow("greed")
local v = ns.greedView
check("tab builds", v ~= nil and not ChatHas("couldn't build", from))
Widget("Plate armor"):Click()
check("a toggle saves its setting", db().plate == true)
check("the instance button is on inside one", v.here:IsEnabled())
db().instances[36] = nil
v.here:Click()
check("and adds it", db().instances[36] == "Deadmines")
v.id:SetText("229")
v.id.scripts.OnEnterPressed(v.id)
check("an id typed adds that instance", db().instances[229] == "instance 229")
local found
for _, c in ipairs(v.list.children) do
    if c.text and c.text.text == "instance 229" and c.shown then found = c end
end
check("listed", found ~= nil)
found.action:Click()
check("x takes it off", db().instances[229] == nil)
