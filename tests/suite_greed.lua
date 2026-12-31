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

-- The greed list: single items greeded wherever they drop.
Item(506, "Corruptor's Scourgestone", 2, 15, 0)
Item(507, "Necrotic Rune", 1, 15, 0, nil, false)  -- not cached yet
db().plate = false
instance, db().instances[36] = nil, nil  -- the tab test left us inside a listed one
StartRoll(20, { id = 506 })
check("an item not on the greed list: left to the player", rolledOn[20] == nil)
SlashCmdList.LOOTGURU("greed add Corruptor's Scourgestone")
check("/lg greed add by a known name stores its id", db().items["id:506"] ~= nil)
from = #chat + 1
StartRoll(21, { id = 506 })
check("a listed item is greeded", rolledOn[21] == 2)
check("and says why", ChatHas("greed on .*Scourgestone.*greed list", from))
StartRoll(22, { id = 506, canGreed = false })
check("still not without a Greed button", rolledOn[22] == nil)
db().enabled = false
StartRoll(23, { id = 506 })
check("nor with auto greed off", rolledOn[23] == nil)
db().enabled = true
Item(508, "Ashbringer", 5, 2, 8)
SlashCmdList.LOOTGURU("greed add 508")
StartRoll(24, { id = 508 })
check("a hand-picked legendary is greeded", rolledOn[24] == 2)

check("adding it again is refused", not ns.AddGreedItem("506"))
SlashCmdList.LOOTGURU("greed add 507")
SlashCmdList.LOOTGURU("greed add 507")  -- twice before the server answers
check("an uncached id waits for the server", db().items["id:507"] == nil)
LoadPending()
check("then goes on the list with its name", db().items["id:507"] and db().items["id:507"].name == "Necrotic Rune")
check("and says so once", select(2, table.concat(chat, "\n"):gsub("greeding on .-Necrotic Rune", "")) == 1)
SlashCmdList.LOOTGURU("greed add 99999")
check("an id that's no item is refused", db().items["id:99999"] == nil)

SlashCmdList.LOOTGURU("greed add Mystery Stone")
check("an unknown name is kept by name", db().items["name:mystery stone"] ~= nil)
Item(509, "Mystery Stone", 2, 15, 0)
StartRoll(25, { id = 509 })
check("and matches the roll's item name", rolledOn[25] == 2)

SlashCmdList.LOOTGURU("greed remove necrotic rune")
check("/lg greed remove by name takes an id entry off", db().items["id:507"] == nil)
db().instances[36] = "Deadmines"
SlashCmdList.LOOTGURU("greed remove 36")
check("a listed instance id still removes the instance", db().instances[36] == nil)
SlashCmdList.LOOTGURU("greed remove 508")
check("an item id removes the item", db().items["id:508"] == nil)

-- The tab's greed list.
ns.Refresh()
local row
for _, c in ipairs(v.items.children) do
    if c.text and c.text.text == "Corruptor's Scourgestone" and c.shown then row = c end
end
check("the tab lists greed items", row ~= nil)
local byName
for _, c in ipairs(v.items.children) do
    if c.text and c.text.text == "Mystery Stone" and c.shown then byName = c end
end
check("a name entry says so", byName ~= nil and byName.detail.text == "Greed, by name")
v.item:SetText(Link(504))
v.item.scripts.OnEnterPressed(v.item)
check("a link typed in the box adds it", db().items["id:504"] ~= nil and v.item:GetText() == "")
v.item:SetFocus()
hooks.ChatEdit_InsertLink(Link(503))
check("shift-click fills the box", v.item:GetText() == Link(503))
v.item:SetText("")
cursor = 502
v.item.scripts.OnReceiveDrag(v.item)
check("an item dropped on the box is added", db().items["id:502"] ~= nil and cursor == nil)
row.action:Click()
check("x takes an item off", db().items["id:506"] == nil)

-- Need and Pass on the roll list.
Item(510, "Tome of Insight", 3, 0, 0)
Item(511, "Pristine Hide", 2, 7, 0)
SlashCmdList.LOOTGURU("roll need Tome of Insight")
check("/lg roll need lists it as Need", db().items["id:510"].roll == "need")
from = #chat + 1
StartRoll(30, { id = 510 })
check("a Need entry rolls Need", rolledOn[30] == 1)
check("and says so", ChatHas("need on .*Tome of Insight.*need list", from))
check("logged as LootGuru's Need", ns.LootLogEntries()[1].rt == "need")
StartRoll(31, { id = 510, canNeed = false })
check("Need it can't make falls back to Greed", rolledOn[31] == 2)
StartRoll(32, { id = 510, canNeed = false, canGreed = false })
check("and with neither, it's left alone", rolledOn[32] == nil)

StartRoll(33, { id = 510, bop = true })
Fire("CONFIRM_LOOT_ROLL", 33, 1, "")
check("our Need on a BoP item is confirmed", confirmed[33] == 1)
StartRoll(34, { id = 510, bop = true })
Fire("CONFIRM_LOOT_ROLL", 34, 2, "")
check("but not a Greed the player clicked instead", confirmed[34] == nil)

SlashCmdList.LOOTGURU("roll pass 511")
StartRoll(35, { id = 511, canGreed = false })
check("a Pass entry passes, even without a Greed button", rolledOn[35] == 0)
SlashCmdList.LOOTGURU("roll greed 511")
check("listing it again with another roll changes the roll", db().items["id:511"].roll == nil)
from = #chat + 1
SlashCmdList.LOOTGURU("roll greed 511")
check("the same roll again is refused", ChatHas("already on the roll list", from))
from = #chat + 1
SlashCmdList.LOOTGURU("roll maybe 511")
check("an unknown roll shows usage", ChatHas("usage: /lg roll", from))

local s = ns.LootLogSession()
local greedsBefore = s.greeded
StartRoll(36, { id = 511 })
check("only Greeds count as greeded in the session", ns.LootLogSession().greeded == greedsBefore + 1)
db().items["id:511"].roll = "pass"
StartRoll(37, { id = 511 })
check("a Pass doesn't", ns.LootLogSession().greeded == greedsBefore + 1)

-- The tab: the roll button and clicking a row.
ns.Refresh()
check("the roll button starts on Greed", v.rollPick.label.text == "Greed")
v.rollPick:Click()
check("a click picks Need", v.rollPick.label.text == "Need")
v.item:SetText("504")
v.item.scripts.OnEnterPressed(v.item)
check("Add uses the picked roll", db().items["id:504"].roll == "need")
v.rollPick:Click(); v.rollPick:Click()
check("and it wraps round to Greed", v.rollPick.label.text == "Greed")
local tome
for _, c in ipairs(v.items.children) do
    if c.text and c.text.text == "Tome of Insight" and c.shown then tome = c end
end
check("the row shows its roll", tome ~= nil and tome.detail.text == "Need")
tome:Click()
check("clicking a row moves it to the next roll", db().items["id:510"].roll == "pass")
tome:Click("RightButton")
check("a right-click leaves the roll alone", db().items["id:510"].roll == "pass")

-- A name for an item already listed by id, while the game doesn't know the name.
items[510].cached = false
SlashCmdList.LOOTGURU("roll need Tome of Insight")
check("a name changes the id entry's roll", db().items["id:510"].roll == "need")
check("instead of adding a name entry", db().items["name:tome of insight"] == nil)
items[510].cached = true
-- And an id added for an item listed by name takes that entry's place.
items[509].cached = false  -- so the name stays a name entry
SlashCmdList.LOOTGURU("roll pass Mystery Stone")
items[509].cached = true
check("the name entry is there", db().items["name:mystery stone"] ~= nil)
SlashCmdList.LOOTGURU("roll pass 509")
check("adding its id replaces the name entry", db().items["id:509"] ~= nil and db().items["name:mystery stone"] == nil)
