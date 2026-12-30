--------------------------------------------------------------------------------
-- LootGuru -- auto greed on group loot rolls
--
-- When a group loot roll starts (START_LOOT_ROLL), rolls Greed for the player
-- if the item is one they said they never want to Need:
--   * armor of a type they ticked (cloth, leather, mail, plate, shields),
--   * weapons, if ticked,
--   * anything the game won't let them Need anyway, if ticked,
--   * anything at all inside an instance on their list (a dungeon they have
--     everything from, run for a weekly or to help a guildie).
-- Everything else is left to the player's own roll frame.
--
-- Decisions (docs/auto-greed.md):
--   * Never Need, never Pass. Greed still lets you win the item (to sell or
--     disenchant), and passing for someone is a choice we don't make for them.
--   * Cloaks are cloth armor to the game (class 4, subclass 1), but every class
--     wears them: the cloth toggle skips the cloak slot.
--   * Legendary and better (quality >= 5) are never rolled for automatically.
--   * Greeding a Bind on Pickup item asks the game's "this will bind" question
--     (CONFIRM_LOOT_ROLL). For a roll LootGuru made, it answers Yes when
--     "confirm" is ticked; otherwise the player gets the question as usual.
--     Rolls the player made are never confirmed for them.
-- Settings are per profile (ns.NewModule), so an endgame alt can greed on
-- different things from a levelling one.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("greed", { defaults = {
    enabled = true,
    cloth = false, leather = false, mail = false, plate = false, shields = false,
    weapons = false,
    cantNeed = false,      -- anything the game won't let you Need
    confirmBind = true,    -- answer the Bind on Pickup question for our own greeds
    announce = true,       -- one chat line per greed
    instances = {},        -- [instanceID] = instance name
} })

local GREED = 2  -- Enum.LootRollType.Greed (Pass 0, Need 1, Greed 2, Disenchant 3, Transmog 4)
local CLASS_WEAPON, CLASS_ARMOR = 2, 4
local LEGENDARY = 5
-- Armor subclasses with a toggle (Enum.ItemArmorSubclass): 0 is misc (rings,
-- necks, trinkets), 5 is old cosmetic, 7+ are relic slots.
local ARMOR = { [1] = "cloth", [2] = "leather", [3] = "mail", [4] = "plate", [6] = "shields" }
local LABEL = { cloth = "cloth", leather = "leather", mail = "mail", plate = "plate", shields = "shield",
    weapons = "weapon" }

-- The toggles the tab draws, in order: { key, label, tooltip }. The view knows
-- no setting itself, so a new one only goes here.
local TOGGLES = {
    { "cloth", "Cloth armor", "Every cloth armor piece except cloaks, which every class wears." },
    { "leather", "Leather armor" },
    { "mail", "Mail armor" },
    { "plate", "Plate armor" },
    { "shields", "Shields" },
    { "weapons", "Weapons", "Every weapon, of any type." },
    { "cantNeed", "Anything you can't Need", "Items the game greys the Need button out for: wrong armor type, "
        .. "a weapon your class can't use, and so on." },
}
local ROLL_TOGGLES = {
    { "enabled", "Auto greed", "Roll Greed for you on the items and instances chosen here." },
    { "confirmBind", "Confirm Bind on Pickup for these rolls",
        "Greeding a Bind on Pickup item asks whether you're sure. Ticked, LootGuru says yes for the rolls it made; "
        .. "your own rolls always ask." },
    { "announce", "Say in chat what was greeded" },
}

local rolled = {}  -- [rollID] = true for rolls LootGuru made, until they end

local function CurrentInstance()
    if not (IsInInstance and IsInInstance()) then return nil end
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    return instanceID, name
end

-- Why to greed this roll, or nil to leave it to the player.
-- roll = { name, quality, canNeed, canGreed, classID, subclassID, equipLoc }
function M.Reason(roll, instanceID)
    local db = M.db
    if not (db and db.enabled) or not roll.canGreed then return nil end
    if (roll.quality or 0) >= LEGENDARY then return nil end
    if instanceID and db.instances[instanceID] then return "in " .. db.instances[instanceID] end
    if roll.classID == CLASS_ARMOR then
        local key = ARMOR[roll.subclassID]
        if key and db[key] and not (key == "cloth" and roll.equipLoc == "INVTYPE_CLOAK") then
            return LABEL[key]
        end
    elseif roll.classID == CLASS_WEAPON and db.weapons then
        return LABEL.weapons
    end
    if db.cantNeed and not roll.canNeed then return "you can't Need it" end
end

function M:OnRoll(rollID)
    if not (M.db and M.db.enabled and GetLootRollItemInfo) then return end
    local _, name, _, quality, _, canNeed, canGreed = GetLootRollItemInfo(rollID)
    if not name then return end
    local link = GetLootRollItemLink and GetLootRollItemLink(rollID)
    local roll = { name = name, quality = quality, canNeed = canNeed, canGreed = canGreed }
    local item = ns.ItemInfo(link)
    if item then roll.classID, roll.subclassID, roll.equipLoc = item.classID, item.subclassID, item.equipLoc end
    local why = M.Reason(roll, CurrentInstance())
    if not why then return end
    rolled[rollID] = true
    RollOnLoot(rollID, GREED)
    if M.db.announce then ns.Print(("greed on %s (%s)"):format(link or name, why)) end
end

function M:OnConfirm(rollID, rollType)
    if not (rolled[rollID] and rollType == GREED and M.db.confirmBind and ConfirmLootRoll) then return end
    ConfirmLootRoll(rollID, rollType)
    -- The game shows its question from the same event; close it once it's up.
    if C_Timer and StaticPopup_Hide then
        C_Timer.After(0, function() StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID) end)
    end
end

--------------------------------------------------------------------------------
-- What the tab and commands use (stubs in Core/Namespace.lua).

function ns.GreedToggles() return TOGGLES, ROLL_TOGGLES end
function ns.GetGreed(key) return M.db and M.db[key] end
function ns.SetGreed(key, value)
    if M.db then M.db[key] = value end
end
ns.CurrentInstance = CurrentInstance

function ns.GreedInstances()
    local list = {}
    for id, name in pairs(M.db and M.db.instances or {}) do list[#list + 1] = { id = id, name = name } end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

-- Add an instance by id, or the one the player is in when id is nil.
function ns.AddGreedInstance(id)
    if not M.db then return false end
    local name
    if id then
        id = tonumber(id)
        if not id then return false end
        local hereID, hereName = CurrentInstance()
        name = (hereID == id and hereName)
            or (GetRealZoneText and GetRealZoneText(id) ~= "" and GetRealZoneText(id))
            or ("instance " .. id)
    else
        id, name = CurrentInstance()
        if not id then
            ns.Print("you're not in an instance")
            return false
        end
    end
    M.db.instances[id] = name
    ns.Print("greeding on everything in " .. name)
    ns.Refresh()
    return true
end

function ns.RemoveGreedInstance(id)
    if not (M.db and M.db.instances[id]) then return false end
    local name = M.db.instances[id]
    M.db.instances[id] = nil
    ns.Print("no longer greeding on everything in " .. name)
    ns.Refresh()
    return true
end

function M:OnInit()
    ns.RegisterEvent("START_LOOT_ROLL", function(rollID) M:OnRoll(rollID) end)
    ns.RegisterEvent("CONFIRM_LOOT_ROLL", function(rollID, rollType) M:OnConfirm(rollID, rollType) end)
    ns.RegisterEvent("CANCEL_LOOT_ROLL", function(rollID) rolled[rollID] = nil end)
    ns.RegisterEvent("CANCEL_ALL_LOOT_ROLLS", function() wipe(rolled) end)
end

ns.RegisterCommand("greed", { args = "[here | remove <instance id>]",
    help = "auto greed: show what's on, add the instance you're in, or take one off",
    fn = function(rest)
        local word, arg = strtrim(rest or ""):match("^(%S*)%s*(.-)$")
        if word == "here" then return ns.AddGreedInstance() end
        if word == "remove" then
            if not ns.RemoveGreedInstance(tonumber(arg)) then ns.Print("no instance " .. arg .. " on the list") end
            return
        end
        local on = {}
        for _, t in ipairs(TOGGLES) do if M.db[t[1]] then on[#on + 1] = t[2]:lower() end end
        for _, i in ipairs(ns.GreedInstances()) do on[#on + 1] = "everything in " .. i.name end
        ns.Print("auto greed is " .. (M.db.enabled and "on" or "off") .. ": "
            .. (#on > 0 and table.concat(on, ", ") or "nothing chosen yet"))
    end })
