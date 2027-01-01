-- A stub WoW client: just enough to load LootGuru in .toc order and drive a
-- loot window, the item cache, the bags and the CVars from the suites.
-- Frames answer any API-style method they don't define with a do-nothing.

FAILED = 0
function check(what, ok)
    if not ok then FAILED = FAILED + 1 end
    print((ok and "  ok    " or "  FAIL  ") .. what)
end

unpack = unpack or table.unpack
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
tinsert = table.insert
time = os.time
hooks = {}
-- Several files can hook the same function, as in the game: hooks[name] runs them all.
local hooked = {}
function hooksecurefunc(name, fn)
    if not hooked[name] then
        hooked[name] = {}
        hooks[name] = function(...) for _, h in ipairs(hooked[name]) do h(...) end end
    end
    table.insert(hooked[name], fn)
end
function ChatEdit_InsertLink() end

-- Frames ----------------------------------------------------------------------
local frames = {}
local methods = {}
local function noop() end
local meta = { __index = function(_, k)
    if methods[k] then return methods[k] end
    if type(k) == "string" and k:match("^%u") then return noop end
end }
local function New(parent, kind)
    local f = setmetatable({ events = {}, scripts = {}, shown = true, parent = parent, children = {},
        kind = kind, text = "", enabled = true }, meta)
    frames[#frames + 1] = f
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
end
function methods:CreateTexture() return New(nil) end
function methods:CreateFontString() return New(nil, "FontString") end
function methods:GetStringWidth() return 10 * #(self.text or "") / 2 end
function methods:GetWidth() return self.width or 10 end
function methods:SetWidth(w) self.width = w end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetHeight() return self.height or 10 end
function methods:SetAlpha(a) self.alpha = a end
function methods:GetAlpha() return self.alpha or 1 end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetFrameLevel(l) self.level = l end
function methods:SetText(t) self.text = t or ""; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, true) end end
function methods:GetText() return self.text end
function methods:SetFocus() self.focus = true end
function methods:ClearFocus() self.focus = false end
function methods:HasFocus() return self.focus == true end
function methods:IsEnabled() return self.enabled end
function methods:SetEnabled(v) self.enabled = v and true or false end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:GetParent() return self.parent end
function methods:GetChildren() return unpack(self.children) end
function methods:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown = false end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function methods:IsVisible()
    local f = self
    while f do if not f.shown then return false end f = f.parent end
    return true
end
function methods:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function methods:GetVerticalScroll() return self.vscroll or 0 end
function methods:SetVerticalScroll(v) self.vscroll = v end
function methods:RegisterEvent(e) self.events[e] = true end
function methods:UnregisterEvent(e) self.events[e] = nil end
function methods:SetScript(k, fn) self.scripts[k] = fn end
function methods:GetScript(k) return self.scripts[k] end
function methods:HookScript(k, fn)
    local old = self.scripts[k]
    self.scripts[k] = old and function(...) old(...); fn(...) end or fn
end
function methods:Click(button) if self.scripts.OnClick then self.scripts.OnClick(self, button or "LeftButton") end end
function CreateFrame(kind, name, parent)
    local f = New(parent, kind)
    if name then _G[name] = f end
    if kind == "Frame" and name == "LootGuruFrame" then f.shown = false end
    return f
end
UIParent, GameTooltip, RaidWarningFrame = New(), New(), New()
function GameTooltip_Hide() end
-- The game's options panel: registered categories are kept to check.
settingsCategories = {}
SettingsPanel = New()
SettingsPanel.shown = false
function HideUIPanel(f) f:Hide() end
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        return { frame = frame, name = name }
    end,
    RegisterAddOnCategory = function(cat) settingsCategories[#settingsCategories + 1] = cat end,
}

function Fire(event, ...)
    for i = 1, #frames do
        local f = frames[i]
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

-- The button or toggle whose label reads `text` (the kit keeps it as .label).
function Widget(text)
    for _, f in ipairs(frames) do
        if f.label and f.label.text == text then return f end
    end
end

-- The character and its profile's settings ------------------------------------
C_AddOns = { GetAddOnMetadata = function(addon, field) return addon == "LootGuru" and field == "Version" and "9.9.9" or nil end }
-- units[token] = { guid, name }: who the target, mouseover, quest giver... are
units = {}
function UnitName(u) return units[u] and units[u][2] or (u == "player" and "Tester" or nil) end
function UnitGUID(u) return units[u] and units[u][1] end
questTitles = {}
C_QuestLog = C_QuestLog or {}
C_QuestLog.GetTitleForQuestID = function(id) return questTitles[id] end
LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
-- drops[encounterID .. ":" .. key] = EncounterLootDropInfo
drops = {}
C_LootHistory = {
    GetSortedInfoForDrop = function(e, k) return drops[e .. ":" .. k] end,
    GetInfoForEncounter = function(e) return { encounterName = "Boss " .. e, encounterID = e } end,
}
Enum = Enum or {}
Enum.EncounterLootDropRollState = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, NoRoll = 4, Pass = 5 }
function GetRealmName() return "Realm" end
function prof() return LootGuruDB.profiles[LootGuruDB.chars["Tester - Realm"]] end

-- Chat ------------------------------------------------------------------------
chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
function ChatHas(pattern, from)
    for i = from or 1, #chat do if chat[i]:find(pattern) then return true end end
    return false
end
SlashCmdList, UISpecialFrames, StaticPopupDialogs = {}, {}, {}
STANDARD_TEXT_FONT = "font"
SOUNDKIT = { RAID_WARNING = 8959 }
sounds = {}
function PlaySound(id) sounds[#sounds + 1] = id end
notices = {}
function RaidNotice_AddMessage(_, text) notices[#notices + 1] = text end
ChatTypeInfo = { RAID_WARNING = { r = 1, g = 0.5, b = 0 } }
ITEM_QUALITY_COLORS = { [0] = { r = .6, g = .6, b = .6 }, [1] = { r = 1, g = 1, b = 1 },
    [2] = { r = .1, g = 1, b = 0 }, [3] = { r = 0, g = .4, b = 1 }, [4] = { r = .6, g = .2, b = 1 } }
popups = {}
function StaticPopup_Show(which, text1, _, data)
    popups[#popups + 1] = { which = which, text = text1, data = data }
end
function AcceptPopup()
    local p = table.remove(popups)
    StaticPopupDialogs[p.which].OnAccept(nil, p.data)
end
YES, NO = "Yes", "No"

later = {}
C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
function RunLater() local fns = later; later = {}; for _, fn in ipairs(fns) do fn() end end

cvars = { autoLootDefault = "1" }
cvarsLoaded = true
C_CVar = {
    AreCVarsLoaded = function() return cvarsLoaded end,
    GetCVar = function(n) return cvars[n] end,
    SetCVar = function(n, v) cvars[n] = tostring(v); return true end,
}

-- Items -----------------------------------------------------------------------
-- items[id] = { name, quality, classID, subclassID, bindType, cached, price }
items = {}
function Item(id, name, quality, classID, subclassID, bindType, cached)
    items[id] = { name = name, quality = quality, classID = classID, subclassID = subclassID,
        bindType = bindType, cached = cached ~= false }
    return Link(id)
end
function Link(id)
    local it = items[id]
    return ("|cffffffff|Hitem:%d::::::::|h[%s]|h|r"):format(id, it and it.name or "?")
end
local function Resolve(x)
    if type(x) == "number" then return x end
    if type(x) == "string" then
        local id = tonumber(x:match("item:(%d+)"))
        if id then return id end
        for i, it in pairs(items) do if it.name:lower() == x:lower() then return i end end
    end
end
pending = {}
C_Item = {
    GetItemInfo = function(x)
        local id = Resolve(x)
        local it = id and items[id]
        if not (it and it.cached) then
            -- by name the client only knows cached items; by id it starts loading
            return nil
        end
        return it.name, Link(id), it.quality, 1, 1, it.typeText or "", it.subTypeText or "", 1, "", "icon" .. id, it.price or 0, it.classID, it.subclassID, it.bindType
    end,
    GetItemInfoInstant = function(x)
        local id = Resolve(x)
        local it = id and items[id]
        if not it then return nil end
        return id, "", "", it.equipLoc or "", "icon" .. id, it.classID, it.subclassID
    end,
    GetItemClassInfo = function(c) return "Class" .. c end,
    GetItemSubClassInfo = function(c, s) return "Sub" .. c .. "." .. s end,
    RequestLoadItemDataByID = function(id) pending[#pending + 1] = id end,
    -- owned[id]: what GetItemCount reports (bags and bank); countArgs keeps the last call's flags
    GetItemCount = function(id, ...) countArgs = { ... }; return owned[id] or 0 end,
}
owned = {}

-- Quests the character has done: doneQuests[questID] = true
doneQuests = {}
C_QuestLog.IsQuestFlaggedCompleted = function(q) return doneQuests[q] == true end
function LoadPending()
    local ids = pending; pending = {}
    for _, id in ipairs(ids) do
        if items[id] then items[id].cached = true end
        Fire("GET_ITEM_INFO_RECEIVED", id, items[id] ~= nil)
    end
end

-- Bags: bags[bag] = { { id, count }, ... }
bags = { [0] = {} }
C_Container = {
    GetContainerNumSlots = function(b) return bags[b] and #bags[b] or 0 end,
    GetContainerItemLink = function(b, s) local e = bags[b] and bags[b][s]; return e and Link(e.id) end,
    GetContainerItemInfo = function(b, s) local e = bags[b] and bags[b][s]; return e and { stackCount = e.count } end,
}

cursor = nil
function GetCursorInfo() if cursor then return "item", cursor end end
function ClearCursor() cursor = nil end

-- The loot window ---------------------------------------------------------------
-- loot = { { type = 1|2, id = itemID, locked = bool, quest = bool, count = n, startsQuest = questID }, ... }
loot, looted, closed = {}, {}, false
function OpenLoot(slots)
    loot, looted, closed = slots, {}, false
end
function GetNumLootItems() return #loot end
function GetLootSlotType(i) return loot[i] and loot[i].type or 0 end
function GetLootSlotLink(i) local s = loot[i]; return s and s.id and Link(s.id) end
function GetLootSlotInfo(i)
    local s = loot[i]
    local it = s and s.id and items[s.id]
    return "icon", it and it.name or "Coins", s and s.count or 1, nil, it and it.quality or 0, s and s.locked or false,
        s and s.quest or false, s and s.startsQuest, false
end
function LootSlot(i) looted[#looted + 1] = i end
-- sources[slot] = corpse GUID the slot came from
sources = {}
function GetLootSourceInfo(i) return sources[i], 1 end
money, clock = 0, 100
function GetMoney() return money end
function GetTime() return clock end
function GainMoney(n) money = money + n; Fire("PLAYER_MONEY") end
date = os.date
-- The client clears looted slots a moment later; full bags leave one uncleared.
function ClearLooted(except)
    for _, i in ipairs(looted) do if i ~= except then Fire("LOOT_SLOT_CLEARED", i) end end
end
function CloseLoot() closed = true end

-- Group loot rolls: rolls[rollID] = { id, canNeed, canGreed, bop } ----------------
rolls, rolledOn, confirmed, hidden = {}, {}, {}, {}
function StartRoll(rollID, r)
    rolls[rollID] = r
    Fire("START_LOOT_ROLL", rollID, 60)
end
function GetLootRollItemInfo(rollID)
    local r = rolls[rollID]
    local it = r and items[r.id]
    if not it then return nil end
    return "icon", it.name, 1, it.quality, r.bop or false, r.canNeed ~= false, r.canGreed ~= false
end
function GetLootRollItemLink(rollID) local r = rolls[rollID]; return r and Link(r.id) end
function RollOnLoot(rollID, rollType) rolledOn[rollID] = rollType end
function ConfirmLootRoll(rollID, rollType) confirmed[rollID] = rollType end
function StaticPopup_Hide(which) hidden[#hidden + 1] = which end

-- Where the player is: instance = { id, name } or nil
instance = nil
function IsInInstance() return instance ~= nil, instance and "party" or "none" end
function GetInstanceInfo()
    if instance then return instance.name, "party", 1, "Normal", 5, 0, false, instance.id end
    return "Elwynn Forest", "none", 0, "", 5, 0, false, 0
end
function GetRealZoneText(id) return id == 36 and "Deadmines" or "" end
LOOT_SLOT_ITEM = 1

function Looted(i) for _, x in ipairs(looted) do if x == i then return true end end return false end

function Try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print("  " .. tostring(err)) end
    return ok
end
