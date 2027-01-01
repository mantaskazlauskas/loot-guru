-- Roll alert: which auto rolls pop up and sound, the fade, the stack, moving,
-- the options section and /lg alert.
local ns = ...

Item(600, "Tome of Power", 4, 15, 0)
Item(601, "Corruptor's Scourgestone", 2, 15, 0)
Item(602, "Silk Robe", 2, 4, 1)
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")
local greed = function() return prof().greed end
local db = function() return prof().rollAlert end
local alerts = ns.rollAlerts

ns.AddGreedItem("600", "need")
ns.AddGreedItem("601", "greed")
greed().cloth = true

local s0 = #sounds
StartRoll(1, { id = 600 })
check("a Need from the roll list pops up", #alerts == 1 and alerts[1].name.text == "Tome of Power")
check("titled as a Need", alerts[1].title.text == "Auto Need")
check("with the roll's icon", alerts[1].icon and true)
check("and plays the chosen sound", sounds[#sounds] == 8959 and #sounds == s0 + 1)

StartRoll(2, { id = 601 })
check("a Greed from the list doesn't by default", #alerts == 1)
StartRoll(3, { id = 602 })
check("a broad-rule Greed never does", #alerts == 1)
db().onGreed = true
StartRoll(4, { id = 601 })
check("Greed alerts once ticked", #alerts == 2 and alerts[1].title.text == "Auto Greed")
StartRoll(5, { id = 602 })
check("still not for the broad rules", #alerts == 2)
db().onGreed = false

-- A Need entry the game won't let us Need is greeded, and still alerts.
StartRoll(6, { id = 600, canNeed = false })
check("a Need entry greeded because it can't be Needed still alerts",
    #alerts == 3 and alerts[1].title.text == "Auto Greed (can't Need)")
table.remove(alerts, 1):Hide()

-- The fade: in, hold for the duration, out, then gone.
local f = alerts[2]
local tick = f.scripts.OnUpdate
check("starts invisible", f.alpha == 0)
tick(f, 0.1)
check("fades in", f.alpha > 0 and f.alpha < 1)
tick(f, 1)
check("fully shown during the hold", alerts[2] == f and f.alpha == 1)
tick(f, db().duration - 1 + 0.5)
check("fading out after the hold", alerts[2] == f and f.alpha < 1 and f.alpha > 0)
tick(f, 1)
check("gone after the hold and the fade", alerts[2] == nil and #alerts == 1)

-- A burst of drops keeps at most four on screen, newest first.
for i = 10, 15 do StartRoll(i, { id = 600 }) end
check("at most four at once", #alerts == 4)

-- Switches.
for i = #alerts, 1, -1 do alerts[i].scripts.OnUpdate(alerts[i], 100) end
check("all gone after their time", #alerts == 0)
db().popup = false
s0 = #sounds
StartRoll(20, { id = 600 })
check("icon off: nothing on screen", #alerts == 0)
check("but the sound still plays", #sounds == s0 + 1)
db().popup, db().sound = true, false
s0 = #sounds
StartRoll(21, { id = 600 })
check("sound off: shown silently", #alerts == 1 and #sounds == s0)
db().sound = true
db().enabled = false
StartRoll(22, { id = 600 })
check("alert off: nothing", #alerts == 1)
db().enabled = true
db().onNeed = false
StartRoll(23, { id = 600 })
check("Need unticked: nothing", #alerts == 1)
db().onNeed = true

-- Commands.
local from = #chat + 1
SlashCmdList.LOOTGURU("alert")
check("/lg alert says what's on", ChatHas("roll alert is on", from))
local n = #alerts
SlashCmdList.LOOTGURU("alert test")
check("/lg alert test shows one from the need list", #alerts == n + 1 and alerts[1].name.text == "Tome of Power")
db().x, db().y = 5, 5
SlashCmdList.LOOTGURU("alert reset")
check("/lg alert reset puts it back", db().x == 260 and db().y == 140)
SlashCmdList.LOOTGURU("alert move")
local preview = ns.RollAlertPreview()
check("/lg alert move shows the Need item as the preview", preview and preview.shown and preview.name.text == "Tome of Power")
ns.RemoveGreedItem("id:600")
n = #alerts
SlashCmdList.LOOTGURU("alert test")
check("no Need item listed: the test shows an example", #alerts == n + 1 and alerts[1].name.text == "Example item")
ns.AddGreedItem("600", "need")

-- The options section: sound and duration buttons cycle.
from = #chat + 1
ns.ToggleWindow("options")
check("options build", not ChatHas("couldn't build", from))
local sound = Widget("Sound: Raid warning")
check("sound button shows the sound", sound ~= nil)
s0 = #sounds
sound:Click()
check("clicking picks the next sound", db().soundKit == 8960 and sound.label.text == "Sound: Ready check")
check("and plays it", sounds[#sounds] == 8960 and #sounds == s0 + 1)
local shown = Widget("Shown: 5 s")
shown:Click()
check("duration cycles", db().duration == 8 and shown.label.text == "Shown: 8 s")

-- Per profile.
ns.NewProfile("Alt")
check("a new profile starts with the defaults", db().soundKit == 8959 and db().duration == 5)
