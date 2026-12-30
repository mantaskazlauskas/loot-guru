-- Profiles: the move from version 1, switching, copying, deleting, resetting,
-- and the tab.
local ns = ...

-- A version 1 table: one set of settings, Auto Loot remembered with them.
LootGuruDB = { version = 1, point = { "TOP", "TOP", 0, -50 },
    modules = { ignore = { entries = { ["id:7"] = { id = 7, name = "Thing" } } },
                looter = { enabled = true, savedAutoLoot = true } } }
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

check("old settings become the Default profile", LootGuruDB.version == 2 and LootGuruDB.modules == nil
    and LootGuruDB.profiles.Default.ignore.entries["id:7"] ~= nil)
check("this character is on Default", ns.CurrentProfile() == "Default" and LootGuruDB.chars["Tester - Realm"] == "Default")
check("the remembered Auto Loot moved out of the profile", LootGuruDB.global.looter.savedAutoLoot == true
    and LootGuruDB.profiles.Default.looter.savedAutoLoot == nil)
check("the window position stays shared", LootGuruDB.point[1] == "TOP")

-- A new profile as a copy, then one from defaults.
ns.NewProfile("Endgame", true)
check("copy of current keeps the ignore list", ns.CurrentProfile() == "Endgame" and prof().ignore.entries["id:7"] ~= nil)
prof().filters.quality[0] = true
ns.NewProfile("Leveling", false)
check("from defaults starts empty", ns.CurrentProfile() == "Leveling" and next(prof().ignore.entries) == nil
    and prof().filters.quality[0] == false)
check("an existing name isn't made twice", not ns.NewProfile("Endgame"))

-- Modules follow a switch: the ignore list rule reads the new profile.
check("list follows the profile (empty here)", not ns.IsOnIgnoreList({ id = 7 }))
ns.SetProfile("Endgame")
check("and back on Endgame it's there", ns.IsOnIgnoreList({ id = 7 }) ~= false)

-- A switch to a profile with LootGuru off gives the game's Auto Loot back.
cvars.autoLootDefault = "0"
ns.SetProfile("Leveling")
prof().looter.enabled = false
ns.SetProfile("Endgame")
ns.SetProfile("Leveling")
check("profile with LootGuru off restores the game's Auto Loot", cvars.autoLootDefault == "1")
prof().looter.enabled = true
ns.SetProfile("Endgame")
check("and one with it on turns it off again", cvars.autoLootDefault == "0")

-- Copy another into the current one.
ns.SetProfile("Leveling")
ns.CopyProfile("Endgame")
check("copy brings the other's settings", prof().filters.quality[0] == true and prof().ignore.entries["id:7"] ~= nil)
prof().ignore.entries["id:8"] = { id = 8, name = "Other" }
check("and is a copy, not the same table", LootGuruDB.profiles.Endgame.ignore.entries["id:8"] == nil)

-- Delete: not the one in use; its characters go back to Default.
LootGuruDB.chars["Alt - Realm"] = "Endgame"
check("the profile in use can't be deleted", not ns.DeleteProfile("Leveling"))
ns.DeleteProfile("Endgame")
check("deleting moves its characters to Default", LootGuruDB.profiles.Endgame == nil
    and LootGuruDB.chars["Alt - Realm"] == "Default")

ns.ResetProfile()
check("reset empties the current profile", next(prof().ignore.entries) == nil and prof().filters.quality[0] == false)

-- /lg profile
local from = #chat + 1
SlashCmdList.LOOTGURU("profile")
check("/lg profile names the current one", ChatHas("profile: Leveling", from))
from = #chat + 1
SlashCmdList.LOOTGURU("profile Raid")
check("/lg profile <unknown> doesn't make one", ns.CurrentProfile() == "Leveling" and ChatHas("no profile called 'Raid'", from))
ns.NewProfile("Raid")
ns.SetProfile("Leveling")
SlashCmdList.LOOTGURU("profile raid")
check("/lg profile <name> switches, case ignored", ns.CurrentProfile() == "Raid")
check("Default can't be deleted", not ns.DeleteProfile("Default") and LootGuruDB.profiles.Default ~= nil)

-- A damaged saved value is replaced from the defaults instead of breaking.
LootGuruDB.profiles.Raid.greed.instances = "oops"
ns.SetProfile("Raid")
check("a non-table saved setting is rebuilt", type(prof().greed.instances) == "table")

-- The tab.
from = #chat + 1
ns.ToggleWindow("profiles")
local v = ns.profilesView
check("tab builds", v ~= nil and not ChatHas("couldn't build", from))
check("says which profile this character uses", v.who.text:find("Raid") ~= nil)
local function Row(text)
    for _, c in ipairs(v.list.children) do
        if c.text and c.text.text == text and c.shown then return c end
    end
end
check("lists every profile", Row("Default") and Row("Leveling") and Row("Raid"))
check("nothing to do with the current one selected", not v.use:IsEnabled())
Row("Leveling"):Click()
check("another selected: use, copy and delete on", v.use:IsEnabled() and v.copy:IsEnabled() and v.delete:IsEnabled())
v.use:Click()
check("use switches this character", ns.CurrentProfile() == "Leveling")
Row("Raid"):Click()
v.delete:Click()
check("delete asks first", LootGuruDB.profiles.Raid ~= nil and #popups > 0)
AcceptPopup()
check("and deletes on Yes", LootGuruDB.profiles.Raid == nil)
v.name:SetText("Alts")
v.name.scripts.OnEnterPressed(v.name)
check("typing a name and Enter makes a copy and switches", ns.CurrentProfile() == "Alts" and v.name.text == "")
