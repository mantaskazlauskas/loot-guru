-- The window: both tabs build, the manager's lists, search and buttons, and
-- the options toggles.
local ns = ...

Item(300, "Rough Stone", 1, 7, 7, 0)
Item(301, "Tattered Cloth", 0, 15, 0, 0)
Item(302, "Gold Ring", 2, 4, 0, 2)
Item(303, "Far Away Thing", 3, 15, 0, 0, false)
bags[0] = { { id = 300, count = 5 }, { id = 301, count = 1 }, { id = 300, count = 3 } }
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

local from = #chat + 1
ns.ToggleWindow("ignore")
check("the header shows the .toc version", LootGuruFrame.version and LootGuruFrame.version:GetText() == "v9.9.9")
check("window and manager tab build", LootGuruFrame:IsShown() and ns.managerView ~= nil
    and not ChatHas("couldn't build", from))
local v = ns.managerView

ns.ShowTab("ignore")
check("ignore-selected disabled with nothing picked", not v.ignoreSelected:IsEnabled())

-- Pick Rough Stone by clicking its row, then Ignore selected.
local function Row(list, text)
    for _, c in ipairs(list.children) do
        if c.text and c.text.text == text and c.shown then return c end
    end
end
local row = Row(v.bags, "Rough Stone")
check("bag item listed once with its total", row and row.detail.text == "x8")
row:Click()
check("selecting enables the button", v.ignoreSelected:IsEnabled())
v.ignoreSelected:Click()
check("ignore selected adds it", prof().ignore.entries["id:300"] ~= nil)
check("the bag row now says ignored", Row(v.bags, "Rough Stone").detail.text == "ignored")
check("and it's on the right-hand list", Row(v.list, "Rough Stone") ~= nil)

-- Search narrows both lists.
v.search:SetText("tatt")
check("search narrows the bag list", Row(v.bags, "Tattered Cloth") and not Row(v.bags, "Rough Stone"))
v.search:SetText("")

-- The lookup bar asks the server for any id.
local function Found() local r = v.found.children[1]; return r and r.shown and r.text.text end
v.lookup:SetText("303")
v.lookup.scripts.OnEnterPressed(v.lookup)
check("an id not cached is asked for", Found() == "asking the server for item 303..." and not v.ignoreFound:IsEnabled())
LoadPending()
check("and shows once the server answers", Found() == "Far Away Thing" and v.ignoreFound:IsEnabled())
check("the bag search isn't affected", Row(v.bags, "Far Away Thing") == nil)
v.ignoreFound:Click()
check("'Ignore it' adds it", prof().ignore.entries["id:303"] ~= nil)
v.lookup:SetText("99999")
v.lookup.scripts.OnEnterPressed(v.lookup)
LoadPending()
check("an id that's no item says so", Found() == "no item with id 99999" and not v.ignoreFound:IsEnabled())
v.lookup:SetText("Glowing Shard")
v.lookup.scripts.OnEnterPressed(v.lookup)
check("a name the game doesn't know is offered by name", Found() == "Glowing Shard" and v.foundNote.shown)
v.ignoreFound:Click()
check("and goes on the list by name", prof().ignore.entries["name:glowing shard"] ~= nil)
v.lookup:SetText("Tattered Cloth")
v.lookup.scripts.OnEnterPressed(v.lookup)
check("a name the game knows finds the item", Found() == "Tattered Cloth")
v.lookup:SetFocus()
hooks.ChatEdit_InsertLink(Link(302))
check("a shift-clicked link in the lookup box is looked up", Found() == "Gold Ring")
v.lookup:ClearFocus()

-- Typed name + Enter adds by name.
v.search:SetText("Moonberry Juice")
v.search.scripts.OnEnterPressed(v.search)
check("Enter adds a typed name", prof().ignore.entries["name:moonberry juice"] ~= nil and v.search.text == "")

-- Remove with the row's x.
Row(v.list, "Moonberry Juice").action:Click()
check("x takes an entry off", prof().ignore.entries["name:moonberry juice"] == nil)

-- Drop an item on the drop box.
cursor = 301
for _, c in ipairs(ns.managerView.search.parent.children) do
    if c.scripts.OnReceiveDrag then c.scripts.OnReceiveDrag(c) end
end
check("dropping an item ignores it and clears the cursor", prof().ignore.entries["id:301"] ~= nil and cursor == nil)

-- Shift-click link while the box has focus.
v.search:SetFocus()
hooks.ChatEdit_InsertLink(Link(302))
check("shift-clicked link lands in the search box", v.search.text == Link(302))
v.search:ClearFocus()
v.search:SetText("")

-- Options tab: toggles write their settings.
from = #chat + 1
ns.ShowTab("options")
check("options tab builds", not ChatHas("couldn't build", from))
local greys = Widget("Poor (grey)")
check("quality toggle exists", greys ~= nil)
greys:Click()
check("clicking it saves the filter", prof().filters.quality[0] == true)
local guard = Widget("Never leave Bind on Equip items behind because of a filter")
guard:Click()
check("BoE guard toggle saves", prof().boe.protect == false)
local enabled = Widget("Loot with LootGuru")
enabled:Click()
check("turning LootGuru off from the options gives Auto Loot back", prof().looter.enabled == false
    and cvars.autoLootDefault == "1")
enabled:Click()
check("and on again takes it", cvars.autoLootDefault == "0")
check("Escape closes the window", UISpecialFrames[1] == "LootGuruFrame")

-- Options > AddOns entry: listed, and its buttons close the game's options and open ours.
check("listed in the game's Options > AddOns", #settingsCategories == 1 and settingsCategories[1].name == "LootGuru")
LootGuruFrame:Hide()
SettingsPanel.shown = true
local open = Widget("Open the options")
open:Click()
check("its button closes the game's options and opens the window on Options",
    not SettingsPanel.shown and LootGuruFrame:IsShown())
