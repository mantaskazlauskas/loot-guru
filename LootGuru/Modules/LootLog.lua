--------------------------------------------------------------------------------
-- LootGuru -- the loot log
--
-- What was looted, left behind, rolled for and greeded, and the gold picked up,
-- per character, with where it came from and what it's worth.
--
-- Sources of entries:
--   * the looter, through ns.LogLoot (a no-op stub without this file): items
--     looted from a loot window and items left behind, each with its slot's
--     source GUID (src). It owns the loot window API.
--   * AutoGreed, through ns.LogLoot: its greed rolls.
--   * this file: gold (PLAYER_MONEY), quest rewards (QUEST_TURNED_IN, then the
--     "You receive item" chat lines) and group roll results (C_LootHistory).
--
-- Entry fields (saved): t = time(), k = "loot" | "left" | "money" | "greed" | "roll",
--   link?, name?, n = count?, why = reason?, c = copper (money),
--   how = "auto" | "game" | "hand" | "quest" (loot), from = source name?,
--   fk = "npc" | "object" | "item" | "fishing" | "quest" | "player" (what from is),
--   giver = quest giver?, v = vendor value of the stack?, ah = auction value of
--   the stack when logged? (Auctionator), roll?, rs = roll type?, won?,
--   winner?, wroll?, rk = loot-history key (rolls, to log each once),
--   rt = "need" | "pass" (a "greed" entry, LootGuru's own roll, that wasn't Greed).
-- Kept in LootGuruDB.global.log.chars["Name - Realm"], oldest first, at most MAX:
-- a log is about the character, not the profile, so a profile switch keeps it.
--
-- Names: a GUID doesn't say its name. Units the player looks at (target,
-- mouseover, focus, soft-interact, nameplates) are remembered by GUID for the
-- session; a chest or other object, which isn't a unit, is named from the world
-- tooltip shown over it. A source never seen that way has no name, only a kind.
-- In Midnight a unit's GUID or name can be a secret value (instances, combat):
-- those are skipped, never stored.
--
-- Gold: a loot slot names its coins only as localized text ("12 Silver"), so a
-- rise in GetMoney() while a loot window is open, or just after it closed (the
-- money update can trail the window), counts as looted. Quest gold comes from
-- QUEST_TURNED_IN instead and is taken off a rise that would otherwise count.
--------------------------------------------------------------------------------

local _, ns = ...

local MAX = 500
local AFTER_CLOSE = 2   -- seconds after the window closes that a money rise still counts
local QUEST_WINDOW = 3  -- seconds after a turn-in that received items count as its rewards
local MAX_NAMES = 2000  -- remembered GUID names before the cache starts over

local M = ns.NewModule("log", { defaults = { enabled = true }, global = { chars = {} } })

local sessionStart = time()
local seenLeft = {}
local lootOpen, closedAt, lastMoney = false, nil, nil
local quest, questMoney = nil, 0

local function List()
    if not (M.global and ns.charKey) then return nil end
    local chars = M.global.chars
    chars[ns.charKey] = type(chars[ns.charKey]) == "table" and chars[ns.charKey] or {}
    return chars[ns.charKey]
end

local function IsSecret(v) return issecretvalue ~= nil and issecretvalue(v) end

--------------------------------------------------------------------------------
-- Source names

local names, nameCount = {}, 0

local function Remember(guid, name)
    if type(guid) ~= "string" or type(name) ~= "string" or IsSecret(guid) or IsSecret(name) then return end
    if not names[guid] then
        nameCount = nameCount + 1
        if nameCount > MAX_NAMES then wipe(names); nameCount = 1 end
    end
    names[guid] = name
end

local function RememberUnit(unit)
    if not (UnitGUID and UnitName) then return end
    local ok, guid, name = pcall(function() return UnitGUID(unit), (UnitName(unit)) end)
    if ok then Remember(guid, name) end
end

-- The text of the world tooltip (owned by UIParent, not about a unit): what the
-- mouse is over, a chest or a herb. Kept with the time it showed.
-- Runs from a tooltip hook, outside the event dispatcher's pcall, and a unit's
-- name can be a secret value (Midnight): every check is on the unit token or
-- after IsSecret, and the whole read is pcalled so it can never raise.
local worldTip, worldTipAt
local function ReadTip()
    if not (GameTooltip and GameTooltip.IsShown and GameTooltip:IsShown()) then return end
    if GameTooltip:GetOwner() ~= UIParent then return end
    if GameTooltip.GetUnit and select(2, GameTooltip:GetUnit()) ~= nil then return end
    local line = _G.GameTooltipTextLeft1
    local text = line and line:GetText()
    if type(text) ~= "string" or IsSecret(text) or text == "" then return end
    worldTip, worldTipAt = text, GetTime()
end
local function ReadWorldTip() pcall(ReadTip) end

local KINDS = { Creature = "npc", Vehicle = "npc", Pet = "npc", GameObject = "object",
                Item = "item", Player = "player" }

-- name?, kind? for a loot source GUID.
local function Resolve(guid)
    if type(guid) ~= "string" or IsSecret(guid) then return nil end
    local kind = KINDS[guid:match("^(%a+)%-") or ""]
    if not names[guid] then
        for _, unit in ipairs({ "target", "mouseover", "focus", "softinteract" }) do RememberUnit(unit) end
    end
    if kind == "object" and not names[guid] then
        if IsFishingLoot and IsFishingLoot() then return "Fishing", "fishing" end
        ReadWorldTip()
        if worldTip and GetTime() - worldTipAt <= 10 then Remember(guid, worldTip) end
    end
    return names[guid], kind
end

--------------------------------------------------------------------------------
-- The log

local function AddValue(e)
    if not e.link then return end
    local n = e.n or 1
    local info = ns.ItemInfo(e.link)
    if info and info.sellPrice and info.sellPrice > 0 then e.v = info.sellPrice * n end
    local ah = ns.AuctionPrice(e.link)
    if ah then e.ah = ah * n end
end

function ns.LogLoot(e)
    if not (M.db and M.db.enabled) then return end
    if e.k == "left" and e.src then
        local key = e.src .. "|" .. (e.link or e.name or "")
        if seenLeft[key] then return end
        seenLeft[key] = true
    end
    local list = List()
    if not list then return end
    if e.src and not e.from then e.from, e.fk = Resolve(e.src) end
    e.src = nil  -- GUIDs aren't worth saving: they mean nothing after the session
    e.t = e.t or time()
    AddValue(e)
    list[#list + 1] = e
    while #list > MAX do table.remove(list, 1) end
    ns.Refresh()
end

-- Newest first.
function ns.LootLogEntries()
    local list, out = List() or {}, {}
    for i = #list, 1, -1 do out[#out + 1] = list[i] end
    return out
end

-- Totals since this login. Items are counted by stack size; looted includes rolls
-- won, and vendor / ah add up the looted items' values (ah only for those with a price).
function ns.LootLogSession()
    local s = { copper = 0, looted = 0, left = 0, greeded = 0, won = 0, vendor = 0, ah = 0 }
    -- A won roll whose item was also logged from a loot slot (corpse-based group
    -- loot can clear the slot for the winner) counts once.
    local slotLoot = {}
    for _, e in ipairs(List() or {}) do
        if e.k == "loot" and e.link then slotLoot[e.link] = e.t end
    end
    for _, e in ipairs(List() or {}) do
        if e.t >= sessionStart then
            local dup = e.k == "roll" and e.link and slotLoot[e.link] and math.abs(slotLoot[e.link] - e.t) <= 600
            local got = e.k == "loot" or (e.k == "roll" and e.won and not dup)
            if e.k == "money" then s.copper = s.copper + (e.c or 0)
            elseif e.k == "left" then s.left = s.left + (e.n or 1)
            elseif e.k == "greed" and not e.rt then s.greeded = s.greeded + 1 end  -- rt: a Need or Pass
            if e.k == "roll" and e.won then s.won = s.won + 1 end
            if got then
                s.looted = s.looted + (e.n or 1)
                s.vendor = s.vendor + (e.v or 0)
                s.ah = s.ah + (e.ah or 0)
            end
        end
    end
    return s
end

function ns.ClearLootLog()
    local list = List()
    if list then wipe(list) end
    wipe(seenLeft)
    ns.Refresh()
end

--------------------------------------------------------------------------------
-- Gold

local function MoneyChanged()
    local now = GetMoney()
    local delta = lastMoney and (now - lastMoney) or 0
    lastMoney = now
    if delta <= 0 then return end
    -- Unused quest gold expires with the turn-in's window: had its rise come
    -- first, it would otherwise eat looted coins much later.
    if questMoney > 0 and not (quest and GetTime() <= quest.untilTime) then questMoney = 0 end
    if questMoney > 0 then  -- already logged as the quest's reward
        local q = math.min(delta, questMoney)
        delta, questMoney = delta - q, questMoney - q
        if delta <= 0 then return end
    end
    if lootOpen or (closedAt and GetTime() - closedAt <= AFTER_CLOSE) then
        local from, fk, others
        for i, guid in ipairs(ns.LootMoneySources()) do
            if i == 1 then from, fk = Resolve(guid) else others = (others or 0) + 1 end
        end
        if from and others then from = ("%s and %d more"):format(from, others) end
        ns.LogLoot({ k = "money", c = delta, from = from, fk = fk })
    end
end

--------------------------------------------------------------------------------
-- Quest rewards. QUEST_TURNED_IN carries the gold; the items only show up as
-- "You receive item: [link]." chat lines just after, so those lines are read for
-- a few seconds, using the client's own (localized) format strings.

local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
    return "^" .. p .. "$"
end

-- Only the "pushed" lines ("You receive item"): "You receive loot" is also
-- printed for loot window items and won rolls, which are logged already.
local function ParseReceived(text)
    for _, fmt in ipairs({ _G.LOOT_ITEM_PUSHED_SELF_MULTIPLE }) do
        local p = Pattern(fmt)
        if p then
            local link, n = text:match(p)  -- not "p and text:match(p)": that keeps one value
            if link then return link, tonumber(n) end
        end
    end
    for _, fmt in ipairs({ _G.LOOT_ITEM_PUSHED_SELF }) do
        local p = Pattern(fmt)
        local link = p and text:match(p)
        if link then return link, 1 end
    end
end

local function SafeUnitName(unit)
    if not UnitName then return nil end
    local ok, name = pcall(UnitName, unit)
    if ok and type(name) == "string" and not IsSecret(name) then return name end
end

local function QuestTurnedIn(questID, _, money)
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    quest = { title = title or ("quest " .. tostring(questID)), giver = SafeUnitName("questnpc") or SafeUnitName("npc"),
              untilTime = GetTime() + QUEST_WINDOW }
    if type(money) == "number" and money > 0 then
        questMoney = money
        ns.LogLoot({ k = "money", c = money, from = quest.title, fk = "quest", giver = quest.giver })
    end
end

local function LootChat(text)
    if not quest or GetTime() > quest.untilTime then return end
    if type(text) ~= "string" or IsSecret(text) then return end
    local link, n = ParseReceived(text)
    if not link then return end
    local info = ns.ItemInfo(link) or {}
    ns.LogLoot({ k = "loot", link = link, name = info.name, n = n, how = "quest",
                 from = quest.title, fk = "quest", giver = quest.giver })
end

--------------------------------------------------------------------------------
-- Group roll results (Need / Greed / Pass), from the loot history: the player's
-- own roll and the winner's, once the drop is decided.

local function RollTypeNames()
    local out = {}
    local E = Enum and Enum.EncounterLootDropRollState
    if E then
        local labels = { NeedMainSpec = "Need", NeedOffSpec = "Need (off spec)", Transmog = "Transmog",
                         Greed = "Greed", NoRoll = "no roll", Pass = "Pass" }
        for key, value in pairs(E) do out[value] = labels[key] or key end
    end
    return out
end

local function Logged(key)
    for _, e in ipairs(List() or {}) do if e.rk == key then return true end end
    return false
end

local function DropUpdated(encounterID, lootListKey)
    local H = C_LootHistory
    if not (H and H.GetSortedInfoForDrop) then return end
    local info = H.GetSortedInfoForDrop(encounterID, lootListKey)
    if not info or not (info.winner or info.allPassed) then return end
    local mine
    for _, r in ipairs(info.rollInfos or {}) do if r.isSelf then mine = r end end
    if not mine then return end
    local key = tostring(encounterID) .. ":" .. tostring(lootListKey) .. ":" .. tostring(info.startTime)
    if Logged(key) then return end  -- the history is re-sent after a reload
    local enc = H.GetInfoForEncounter and H.GetInfoForEncounter(encounterID)
    local itemInfo = ns.ItemInfo(info.itemHyperlink) or {}
    ns.LogLoot({ k = "roll", link = info.itemHyperlink, name = itemInfo.name, rk = key,
                 roll = mine.roll, rs = RollTypeNames()[mine.state], won = mine.isWinner and true or nil,
                 winner = info.winner and info.winner.playerName, wroll = info.winner and info.winner.roll,
                 from = enc and enc.encounterName, fk = enc and "npc" or nil })
end

--------------------------------------------------------------------------------

-- Before login GetMoney() can still be 0; the first rise would then look looted.
function M:OnLogin() lastMoney = GetMoney() end

function M:OnInit()
    lastMoney = GetMoney()
    -- Remember who's targeted now: the target may change before a slot clears.
    local function Opened()
        lootOpen = true
        for _, unit in ipairs({ "target", "mouseover", "focus", "softinteract" }) do RememberUnit(unit) end
        ReadWorldTip()
    end
    ns.RegisterEvent("LOOT_READY", Opened)
    ns.RegisterEvent("LOOT_OPENED", Opened)
    ns.RegisterEvent("LOOT_CLOSED", function() lootOpen = false; closedAt = GetTime() end)
    ns.RegisterEvent("PLAYER_MONEY", MoneyChanged)
    ns.RegisterEvent("QUEST_TURNED_IN", QuestTurnedIn)
    ns.RegisterEvent("CHAT_MSG_LOOT", LootChat)
    ns.RegisterEvent("LOOT_HISTORY_UPDATE_DROP", DropUpdated)
    ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() RememberUnit("target") end)
    ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function() RememberUnit("mouseover") end)
    ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", RememberUnit)
    if GameTooltip and GameTooltip.HookScript then GameTooltip:HookScript("OnShow", ReadWorldTip) end

    ns.RegisterCommand("log", { help = "print what this session looted and left behind", fn = function()
        local s = ns.LootLogSession()
        local worth = s.vendor > 0 and (", worth " .. ns.MoneyText(s.vendor) .. " at a vendor") or ""
        ns.Print(("this session: %s gold, %d items looted%s, %d left behind, %d greeded, %d rolls won"):format(
            ns.MoneyText(s.copper), s.looted, worth, s.left, s.greeded, s.won))
    end })
end

ns.RegisterOptionsSection({
    id = "log", title = "Loot log", order = 50,
    build = function(parent)
        local S = ns.Style
        local r = S.Toggle(parent, "Keep a log of what you loot, leave behind and roll for",
            function() return M.db.enabled end, function(v) M.db.enabled = v end,
            "Shown in the Loot log tab. The last " .. MAX .. " entries are kept for each character.")
        r:SetPoint("TOPLEFT")
        return 24
    end,
})
