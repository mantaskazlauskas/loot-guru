-- The loot log: looted, left behind, kept, greeded and gold, and its tab.
local ns = ...

Item(300, "Broken Tooth", 0, 15, 0, 0)
Item(301, "Linen Cloth", 1, 7, 5, 0)
Item(302, "Ruffian Belt", 2, 4, 1, 2)     -- BoE green
Item(303, "Sharp Axe", 2, 2, 1, 1)
items[303].equipLoc = "INVTYPE_WEAPON"

Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

local function log() return LootGuruDB.global.log.chars["Tester - Realm"] end
local function last() local l = log(); return l[#l] end

prof().filters.quality[0] = true
prof().filters.quality[2] = true

sources = { [2] = "Creature-1", [3] = "Creature-1", [4] = "Creature-1" }
OpenLoot({ { type = 2 }, { type = 1, id = 301, count = 3 }, { type = 1, id = 300 }, { type = 1, id = 302 } })
Fire("LOOT_READY", false)
check("a left item is logged with its reason", log()[1] and log()[1].k == "left"
    and log()[1].name == "Broken Tooth" and log()[1].why == "grey items")
check("nothing is logged as looted before its slot clears", #log() == 1)
GainMoney(1234)
check("gold rising while the window is open is logged", last().k == "money" and last().c == 1234)
ClearLooted()
local byName = {}
for _, e in ipairs(log()) do if e.k == "loot" then byName[e.name] = e end end
check("a looted item is logged with its stack size", byName["Linen Cloth"] and byName["Linen Cloth"].n == 3)
check("a kept item says why", byName["Ruffian Belt"] and byName["Ruffian Belt"].why == "kept: Bind on Equip")
check("the GUID isn't saved", log()[1].src == nil)
Fire("LOOT_CLOSED")

clock = clock + 1
GainMoney(100)
check("gold just after the window closed still counts", last().k == "money" and last().c == 100)
clock = clock + 10
local n = #log()
GainMoney(5000)
check("gold later (a vendor, a quest) doesn't", #log() == n)

-- A slot that clears after the window closed is still logged.
OpenLoot({ { type = 1, id = 301 } })
sources = {}
Fire("LOOT_READY", true)
Fire("LOOT_CLOSED")
Fire("LOOT_SLOT_CLEARED", 1)
check("a slot clearing after the close is logged", last().k == "loot" and last().name == "Linen Cloth")
n = #log()

-- A left item taken by hand afterwards.
OpenLoot({ { type = 1, id = 300 } })
sources = { [1] = "Creature-9" }
Fire("LOOT_READY", false)
check("left first", last().k == "left")
Fire("LOOT_SLOT_CLEARED", 1)
check("then looted, by hand", last().k == "loot" and last().how == "hand")
Fire("LOOT_CLOSED")
n = #log()

-- The same corpse again: its left item isn't logged twice.
OpenLoot({ { type = 1, id = 300 } })
sources = { [1] = "Creature-1" }
Fire("LOOT_READY", false)
check("a corpse opened again doesn't log its left item twice", #log() == n)
Fire("LOOT_CLOSED")

-- Shift-loot: LootGuru stays out, but what the game loots is still logged.
OpenLoot({ { type = 1, id = 300 } })
sources = {}
Fire("LOOT_READY", true)
Fire("LOOT_SLOT_CLEARED", 1)
check("an item the game looted (Shift) is logged", last().k == "loot" and last().name == "Broken Tooth")
Fire("LOOT_CLOSED")

-- A greed roll.
prof().greed.weapons = true
StartRoll(7, { id = 303 })
check("a greed roll is logged", last().k == "greed" and last().name == "Sharp Axe")



-- Where it came from, how, and what it's worth.
items[301].price = 10
items[301].typeText, items[301].subTypeText = "Trade Goods", "Cloth"
Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function(caller, link)
    assert(caller == "LootGuru"); return link:find("item:301") and 25 or nil end } } }
units.target = { "Creature-0-1-2-3-99-0001", "Kobold Miner" }
OpenLoot({ { type = 2 }, { type = 1, id = 301, count = 4 } })
sources = { [1] = "Creature-0-1-2-3-99-0001", [2] = "Creature-0-1-2-3-99-0001" }
Fire("LOOT_READY", false)
units.target = nil  -- the name was remembered when the window opened
GainMoney(55)
ClearLooted()
local cloth = last()
check("the source is named", cloth.from == "Kobold Miner" and cloth.fk == "npc")
check("how it was looted", cloth.how == "auto")
check("vendor value of the stack", cloth.v == 40)
check("Auctionator value of the stack", cloth.ah == 100)
check("the GUID isn't saved", cloth.src == nil)
local coins
for _, e in ipairs(log()) do if e.k == "money" and e.c == 55 then coins = e end end
check("gold names its corpse", coins and coins.from == "Kobold Miner")
Fire("LOOT_CLOSED")
Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function() error("bad") end } } }
check("an Auctionator error gives no price", ns.AuctionPrice("|Hitem:301|h") == nil)
Auctionator = nil

-- A chest: named from the world tooltip.
GameTooltip.shown = true
GameTooltip.GetOwner = function() return UIParent end
GameTooltipTextLeft1 = { GetText = function() return "Battered Chest" end }
OpenLoot({ { type = 1, id = 301 } })
sources = { [1] = "GameObject-0-1-2-3-77-0002" }
Fire("LOOT_READY", false)
ClearLooted()
check("an object is named from the tooltip", last().from == "Battered Chest" and last().fk == "object")
Fire("LOOT_CLOSED")
GameTooltip.shown, GameTooltip.GetOwner, GameTooltipTextLeft1 = false, nil, nil

-- A quest turn-in: its gold and its item, with the giver.
questTitles[42] = "Kobold Camp Cleanup"
units.questnpc = { "Creature-0-1-2-3-5-0003", "Marshal Dughan" }
local before = #log()
Fire("QUEST_TURNED_IN", 42, 100, 250)
GainMoney(250)
Fire("CHAT_MSG_LOOT", "You receive item: |cffffffff|Hitem:301::|h[Linen Cloth]|h|rx2.")
check("quest gold is logged once", log()[before + 1].k == "money" and log()[before + 1].c == 250
    and log()[before + 1].fk == "quest" and #log() == before + 2)
check("the quest reward item", last().how == "quest" and last().from == "Kobold Camp Cleanup"
    and last().giver == "Marshal Dughan" and last().n == 2)
clock = clock + 10
Fire("CHAT_MSG_LOOT", "You receive item: |cffffffff|Hitem:301::|h[Linen Cloth]|h|r.")
check("later items aren't quest rewards", #log() == before + 2)
Fire("QUEST_TURNED_IN", 43, 0, 0)
Fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:301::|h[Linen Cloth]|h|r.")
check("'You receive loot' isn't a quest reward", #log() == before + 2)
-- Quest gold whose rise never came doesn't eat later looted coins.
Fire("QUEST_TURNED_IN", 44, 0, 500)
clock = clock + 10
OpenLoot({ { type = 2 } })
sources = {}
Fire("LOOT_READY", false)
GainMoney(300)
check("unused quest gold expires", last().k == "money" and last().c == 300)
Fire("LOOT_CLOSED")
clock = clock + 10
before = #log()
units.questnpc = nil

-- A group roll: the player's roll and the winner's, logged once.
drops["7:3"] = { itemHyperlink = "|cff1eff00|Hitem:303::|h[Sharp Axe]|h|r", startTime = 1,
    winner = { playerName = "Bob", roll = 91, isSelf = false },
    rollInfos = { { playerName = "Bob", roll = 91, state = 3, isWinner = true },
                  { playerName = "Tester", isSelf = true, roll = 54, state = 3 } } }
Fire("LOOT_HISTORY_UPDATE_DROP", 7, 3)
check("a roll result is logged", last().k == "roll" and last().roll == 54 and last().rs == "Greed"
    and last().winner == "Bob" and last().wroll == 91 and not last().won and last().from == "Boss 7")
local n2 = #log()
Fire("LOOT_HISTORY_UPDATE_DROP", 7, 3)
check("and only once", #log() == n2)
drops["7:4"] = { itemHyperlink = "|cff1eff00|Hitem:302::|h[Ruffian Belt]|h|r", startTime = 2,
    winner = { playerName = "Tester", roll = 77, isSelf = true },
    rollInfos = { { playerName = "Tester", isSelf = true, roll = 77, state = 0, isWinner = true } } }
Fire("LOOT_HISTORY_UPDATE_DROP", 7, 4)
check("a won roll", last().won and last().rs == "Need")
drops["7:5"] = { itemHyperlink = "x", startTime = 3, rollInfos = {} }
Fire("LOOT_HISTORY_UPDATE_DROP", 7, 5)
check("an undecided drop isn't logged", #log() == n2 + 1)

local s = ns.LootLogSession()
check("session totals add up", s.copper == 1334 + 55 + 250 + 500 + 300 and s.looted == 7 + 4 + 1 + 2 + 1
    and s.left == 2 and s.greeded == 1 and s.won == 1)
check("looted items' values add up", s.vendor == 40 + 10 + 20 and s.ah == 100)
local from = #chat + 1
SlashCmdList.LOOTGURU("log")
check("/lg log prints them", ChatHas("15 items looted, worth 70c at a vendor, 2 left behind, 1 greeded, 1 rolls won", from))

-- The tab.
ns.ToggleWindow("log")
local v = ns.logView
check("the log tab builds", v ~= nil)
local shown = 0
for _, c in ipairs(v.list.children) do if c.entry then shown = shown + 1 end end
check("it lists the entries", shown == math.min(#log(), 13))
for _, b in ipairs(v.filters) do if b.key == "money" then b:Click() end end
local onlyMoney = true
for _, c in ipairs(v.list.children) do if c.entry and c.entry.icon ~= "Interface\\Icons\\INV_Misc_Coin_01" then onlyMoney = false end end
check("the Gold button shows only gold", onlyMoney)

-- Off: nothing more is logged.
prof().log.enabled = false
n = #log()
GainMoney(1)
OpenLoot({ { type = 1, id = 301 } })
Fire("LOOT_READY", false)
ClearLooted()
check("with the log off nothing is added", #log() == n)
Fire("LOOT_CLOSED")
prof().log.enabled = true

-- The cap.
for i = 1, 520 do ns.LogLoot({ k = "money", c = i }) end
check("the log keeps the last 500", #log() == 500 and log()[500].c == 520)

v.clear:Click()
AcceptPopup()
check("Clear empties it", #log() == 0)
