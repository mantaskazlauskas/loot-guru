--------------------------------------------------------------------------------
-- LootGuru -- the looter
--
-- The game's own Auto Loot takes everything the moment the loot window opens,
-- before an addon gets a say, so LootGuru can only leave items behind with it
-- off. While LootGuru is on it turns the game's Auto Loot off (the player's
-- value is saved and put back when LootGuru is switched off) and loots
-- itself: every slot ns.Decide doesn't tell it to leave.
--
-- With the game's Auto Loot off, holding the auto-loot key (Shift by default)
-- makes the client loot everything itself; LOOT_READY then says autoloot = true
-- and LootGuru stays out of the way. That is the "take it all this once" key.
--
-- Slots being rolled for (locked) are left to the roll, and the window is then
-- left open too. Bind on Pickup items still get the game's own confirmation in
-- a group; LootGuru never confirms for the player.
--
-- For the loot log (ns.LogLoot) the window's item slots are noted when it
-- opens, also when Shift or LootGuru being off leaves the looting to the game,
-- and an item is logged as looted when its slot clears (so an item that didn't
-- fit in the bags isn't). Left items are logged when LootGuru leaves them; one
-- the player then takes by hand is logged as looted with how = "hand", and the
-- earlier "left" entry stays (it records what LootGuru did). Each entry carries
-- the slot's source GUID; the log module turns it into a name. The snapshot lives
-- until the next window opens, not until LOOT_CLOSED: a slot can clear after
-- the window closed when the game empties a corpse at once.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("looter", { defaults = {
    enabled = true,
    manageAutoLoot = true,       -- turn the game's Auto Loot off while LootGuru is on
    closeWhenOnlySkipped = true, -- close the window when only left-behind items remain
    printSkipped = true,
}, global = {
    -- The game's Auto Loot was on before we turned it off. Account-wide, not in
    -- the profile: it records the game's state, which every profile shares, and
    -- a profile switch mustn't lose it.
    savedAutoLoot = false,
} })

-- Version 1 kept it with the settings (now the "Default" profile).
ns.RegisterMigration(function(db)
    local saved = false
    for _, p in pairs(db.profiles) do
        if type(p.looter) == "table" and p.looter.savedAutoLoot ~= nil then
            saved = saved or p.looter.savedAutoLoot == true
            p.looter.savedAutoLoot = nil
        end
    end
    if saved then
        db.global.looter = type(db.global.looter) == "table" and db.global.looter or {}
        db.global.looter.savedAutoLoot = true
    end
end)

local SLOT_ITEM = (LOOT_SLOT_ITEM or 1)
local SLOT_MONEY = (LOOT_SLOT_MONEY or 2)  -- Enum.LootSlotType.Money

local GetCVarValue = (C_CVar and C_CVar.GetCVar) or GetCVar
local SetCVarValue = (C_CVar and C_CVar.SetCVar) or SetCVar

local function GameAutoLootOn()
    return GetCVarValue("autoLootDefault") == "1"
end

-- Bring the game's Auto Loot in line with the settings: off while LootGuru is on
-- and manages it, back to the player's value otherwise.
function M:SyncAutoLoot(announce)
    local db = self.db
    -- Before the account CVars arrive the value read is the client default, not
    -- the player's: saving that would turn their Auto Loot on when LootGuru goes
    -- off. VARIABLES_LOADED and the 5 s check after login try again.
    if C_CVar and C_CVar.AreCVarsLoaded and not C_CVar.AreCVarsLoaded() then return end
    local global = self.global
    if db.enabled and db.manageAutoLoot then
        if GameAutoLootOn() then
            global.savedAutoLoot = true
            SetCVarValue("autoLootDefault", "0")
            if announce then
                ns.Print("turned the game's Auto Loot off so LootGuru can leave items behind. "
                    .. "Hold Shift while looting to take everything.")
            end
        end
    elseif global.savedAutoLoot then
        global.savedAutoLoot = false
        SetCVarValue("autoLootDefault", "1")
    end
end
ns.SyncAutoLoot = function(announce) M:SyncAutoLoot(announce) end
ns.GameAutoLootOn = GameAutoLootOn

local handled = false
-- Closing the window has to wait for the slots we looted: CloseLoot in the same
-- frame as LootSlot cancels the game's Bind on Pickup confirmation (the item
-- then silently stays), and a slot that can't be looted (full bags) never
-- clears, which leaves the window open for the player to see why.
local waiting, wantClose = {}, false

local function CloseIfDone()
    if wantClose and next(waiting) == nil then
        wantClose = false
        CloseLoot()
    end
end

-- GetLootSlotInfo's returns aren't in the API export (it's only listed as a
-- global); the order is the one Blizzard's own loot frame reads: texture, name,
-- quantity, currencyID, quality, locked, isQuestItem, questID, isActive.
-- questID is the quest the item starts; a client without it gives nil.
local function SlotItem(slot)
    local link = GetLootSlotLink(slot)
    local _, name, quantity, _, quality, locked, isQuestItem, questID = GetLootSlotInfo(slot)
    local item = ns.ItemInfo(link) or {}
    item.link = item.link or link
    item.name = item.name or name
    item.quality = item.quality or quality
    item.count = tonumber(quantity) or 1
    item.isQuestItem = isQuestItem and true or false
    if type(questID) == "number" and questID > 0 then item.startsQuest = questID end
    return item, locked
end

-- The corpse or object a slot came from (first GUID), to log a left item once.
-- Like GetLootSlotInfo, only listed as a global in the API export.
local function SlotSource(slot)
    if GetLootSourceInfo then return (GetLootSourceInfo(slot)) end
end

-- slot -> { link, name, count, why, how, src } for the item slots of the open
-- window. how: "auto" (LootGuru looted it), "game" (Shift or the game's Auto
-- Loot), "hand" (clicked in the window).
local snapshot, snapped = {}, false
-- Source GUIDs of the window's coin slots, for the log to name where gold came
-- from (the gold itself arrives later, as PLAYER_MONEY).
local moneySources = {}
function ns.LootMoneySources() return moneySources end

local function Snapshot(autoloot)
    if snapped then return end
    snapped = true
    wipe(snapshot)
    wipe(moneySources)
    for slot = 1, GetNumLootItems() do
        local slotType = GetLootSlotType(slot)
        if slotType == SLOT_MONEY then
            local src = SlotSource(slot)
            if src then moneySources[#moneySources + 1] = src end
        elseif slotType == SLOT_ITEM then
            local item, locked = SlotItem(slot)
            if not locked then
                snapshot[slot] = { link = item.link, name = item.name, count = item.count,
                                   how = autoloot and "game" or "hand", src = SlotSource(slot) }
            end
        end
    end
end

function M:Loot(autoloot)
    Snapshot(autoloot or GameAutoLootOn())
    local db = self.db
    if handled or not db.enabled or autoloot or GameAutoLootOn() then return end
    handled = true
    wipe(waiting)
    local skipped, kept, anyLocked = {}, {}, false
    for slot = 1, GetNumLootItems() do
        local slotType = GetLootSlotType(slot)
        if slotType and slotType ~= 0 then
            if slotType == SLOT_ITEM then
                local item, locked = SlotItem(slot)
                if locked then
                    anyLocked = true
                    snapshot[slot] = nil  -- the roll decides it; the log gets the roll result
                else
                    local skip, reason, why, exemption = ns.Decide(item)
                    if skip then
                        skipped[#skipped + 1] = { item = item, reason = reason }
                        ns.LogLoot({ k = "left", link = item.link, name = item.name, n = item.count,
                                     why = reason, src = SlotSource(slot) })
                    else
                        waiting[slot] = true
                        if snapshot[slot] then snapshot[slot].how = "auto" end
                        LootSlot(slot)
                        if why then
                            kept[#kept + 1] = { item = item, reason = reason, why = why, by = exemption }
                            if snapshot[slot] and not exemption.quiet then snapshot[slot].why = "kept: " .. why end
                        end
                    end
                end
            else
                waiting[slot] = true
                LootSlot(slot)  -- money and currencies always
            end
        end
    end
    if #skipped > 0 and db.printSkipped then
        local parts = {}
        for _, s in ipairs(skipped) do
            parts[#parts + 1] = (s.item.link or s.item.name or "?") .. " (" .. s.reason .. ")"
        end
        ns.Print("left " .. table.concat(parts, ", "))
    end
    for _, k in ipairs(kept) do
        if not k.by.quiet then
            ns.Print(("kept %s: %s, though your %s filter would leave it"):format(k.item.link or k.item.name or "?", k.why, k.reason))
        end
        ns.OnKept(k.item, k.reason, k.why, k.by.id)
    end
    wantClose = #skipped > 0 and db.closeWhenOnlySkipped and not anyLocked
    CloseIfDone()
end

function M:OnInit()
    ns.RegisterEvent("LOOT_READY", function(autoloot) M:Loot(autoloot) end)
    -- Fallback for a client that opens the window without LOOT_READY first.
    ns.RegisterEvent("LOOT_OPENED", function(autoloot) M:Loot(autoloot) end)
    ns.RegisterEvent("LOOT_SLOT_CLEARED", function(slot)
        local s = snapshot[slot]
        if s then
            snapshot[slot] = nil
            ns.LogLoot({ k = "loot", link = s.link, name = s.name, n = s.count, why = s.why, how = s.how, src = s.src })
        end
        waiting[slot] = nil
        CloseIfDone()
    end)
    -- A Bind on Pickup prompt is the player's to answer: leave the window to them.
    ns.RegisterEvent("LOOT_BIND_CONFIRM", function() wantClose = false end)
    ns.RegisterEvent("LOOT_CLOSED", function()
        -- snapshot is kept: a slot can still clear after the close (see top).
        handled, wantClose, snapped = false, false, false
        wipe(waiting)
    end)
    -- The server sends account-wide CVars around login and can turn the game's
    -- Auto Loot back on after we set it; check again once they've arrived.
    ns.RegisterEvent("VARIABLES_LOADED", function() M:SyncAutoLoot(true) end)
    M:SyncAutoLoot(true)

    ns.RegisterCommand("on", { help = "turn LootGuru on", fn = function()
        M.db.enabled = true; M:SyncAutoLoot(true); ns.Print("on"); ns.Refresh()
    end })
    ns.RegisterCommand("off", { help = "turn LootGuru off (the game's Auto Loot comes back)", fn = function()
        M.db.enabled = false; M:SyncAutoLoot(); ns.Print("off"); ns.Refresh()
    end })
end

-- Another profile may have LootGuru (or its Auto Loot handling) off.
function M:OnProfileChanged()
    M:SyncAutoLoot(true)
end

function M:OnLogin()
    if C_Timer then C_Timer.After(5, function() M:SyncAutoLoot(true) end) end
end

ns.RegisterOptionsSection({
    id = "looting", title = "Looting", order = 10,
    build = function(parent, width)
        local S = ns.Style
        local db = function() return M.db end
        local function Set(key) return function(v) M.db[key] = v; M:SyncAutoLoot(true) end end
        local y = 0
        local rows = {
            S.Toggle(parent, "Loot with LootGuru", function() return db().enabled end, Set("enabled"),
                "Loot everything except the items your ignore list and filters leave behind."),
            S.Toggle(parent, "Turn the game's Auto Loot off while LootGuru is on",
                function() return db().manageAutoLoot end, Set("manageAutoLoot"),
                "The game's Auto Loot takes everything before LootGuru can choose, so it has to be off. "
                .. "Your setting comes back when you turn LootGuru off."),
            S.Toggle(parent, "Close the loot window when only left-behind items remain",
                function() return db().closeWhenOnlySkipped end, function(v) M.db.closeWhenOnlySkipped = v end),
            S.Toggle(parent, "Say in chat which items were left behind",
                function() return db().printSkipped end, function(v) M.db.printSkipped = v end),
        }
        for _, r in ipairs(rows) do
            r:SetPoint("TOPLEFT", 0, y)
            y = y - 24
        end
        local status = S.Note(parent, "", width)
        status:SetPoint("TOPLEFT", 0, y - 4)
        parent.lootStatus = status
        return -y + 36
    end,
    refresh = function(parent)
        if not parent.lootStatus then return end
        local text
        if not M.db.enabled then
            text = "LootGuru is off: the game loots as usual."
        elseif GameAutoLootOn() then
            text = "|cffffb840The game's Auto Loot is on, so it takes everything and nothing is left behind.|r"
        else
            text = "Hold Shift while looting to take everything this once."
        end
        parent.lootStatus:SetText(text)
    end,
})
