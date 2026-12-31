--------------------------------------------------------------------------------
-- LootGuru -- the Loot log tab
--
-- This session's totals, then the log newest first, narrowed by the buttons
-- above it. Each row shows the item, a short "what happened" and where from;
-- hovering adds the rest under the item's tooltip (source, item type, how it
-- was looted, roll, vendor and auction value). Draws only: the data comes from
-- ns.LootLogEntries / ns.LootLogSession (Core/Namespace.lua stubs), so the tab
-- opens, empty, without Modules/LootLog.lua.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local ROWS = 13
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local MUTED = { 0.62, 0.66, 0.72 }
local GOOD, BAD = { 0.45, 0.85, 0.45 }, { 0.9, 0.45, 0.4 }
local view
local show = "all"

local FILTERS = {
    { key = "all",   label = "Everything", match = function() return true end },
    { key = "loot",  label = "Looted",     match = function(e) return e.k == "loot" or (e.k == "roll" and e.won) end },
    { key = "left",  label = "Left behind", match = function(e) return e.k == "left" end },
    { key = "money", label = "Gold",       match = function(e) return e.k == "money" end },
    { key = "rolls", label = "Rolls",      match = function(e) return e.k == "roll" or e.k == "greed" end },
}

local HOW = {
    auto = "looted by LootGuru",
    game = "looted by the game (Shift or Auto Loot)",
    hand = "picked up by hand",
    quest = "quest reward",
}

local function From(e)
    if e.fk == "quest" then return "quest: " .. (e.from or "?") end
    if e.fk == "fishing" then return "fishing" end
    if e.from then return e.from end
    if e.fk == "item" then return "a container" end
    if e.fk == "object" then return "an object" end
end

local function RollText(e)
    local mine = (e.rs or "roll") .. (e.roll and (" " .. e.roll) or "")
    if e.won then return mine .. ", won" end
    if e.winner then return mine .. ", " .. e.winner .. " won" .. (e.wroll and (" (" .. e.wroll .. ")") or "") end
    return mine .. ", all passed"
end

-- The short text at the right of a row.
local function Detail(e)
    local parts = {}
    if e.n and e.n > 1 then parts[#parts + 1] = "x" .. e.n end
    if e.k == "left" then parts[#parts + 1] = "left: " .. (e.why or "?")
    elseif e.k == "greed" then parts[#parts + 1] = (e.rt or "greed") .. ": " .. (e.why or "?")
    elseif e.k == "roll" then parts[#parts + 1] = RollText(e) end
    local from = From(e)
    if from and e.k ~= "greed" then parts[#parts + 1] = from end
    parts[#parts + 1] = date("%H:%M", e.t)
    return table.concat(parts, "  ·  ")
end

-- The lines under the item's tooltip.
local function Lines(e, info)
    local out = {}
    local function Add(text, color) out[#out + 1] = { text, unpack(color or MUTED) } end
    if e.fk == "quest" then
        Add("Quest: " .. (e.from or "?") .. (e.giver and (" (" .. e.giver .. ")") or ""))
    elseif From(e) then
        Add("From: " .. From(e))
    end
    if info and info.typeText then
        Add("Type: " .. info.typeText .. ((info.subTypeText and info.subTypeText ~= info.typeText) and (", " .. info.subTypeText) or ""))
    end
    if e.k == "loot" and e.how and HOW[e.how] then Add("How: " .. HOW[e.how]) end
    if e.k == "left" then Add("Left behind: " .. (e.why or "?"), BAD) end
    if e.k == "loot" and e.why then Add("Why: " .. e.why) end
    if e.k == "greed" then
        local did = e.rt == "need" and "Needed" or e.rt == "pass" and "Passed" or "Greeded"
        Add(did .. " by LootGuru: " .. (e.why or "?"))
    end
    if e.k == "roll" then
        Add("Your roll: " .. (e.rs or "?") .. (e.roll and (" " .. e.roll) or ""))
        if e.won then Add("You won it", GOOD)
        elseif e.winner then Add("Won by " .. e.winner .. (e.wroll and (" (" .. e.wroll .. ")") or ""), BAD)
        else Add("Everyone passed") end
    end
    if e.v then
        local each = (e.n and e.n > 1) and (" (" .. ns.MoneyText(math.floor(e.v / e.n)) .. " each)") or ""
        Add("Vendor: " .. ns.MoneyText(e.v) .. each)
    end
    if e.ah then Add("Auction house: " .. ns.MoneyText(e.ah) .. " (Auctionator, when logged)") end
    Add(date("%Y-%m-%d %H:%M", e.t))
    return out
end

local function Row(e, i)
    local when = date("%H:%M", e.t)
    if e.k == "money" then
        local from = From(e)
        return { key = "e" .. i, icon = COIN_ICON, text = ns.MoneyText(e.c),
            detail = (from and (from .. "  ·  ") or "") .. when, lines = Lines(e) }
    end
    local info = (e.link and ns.ItemInfo(e.link)) or {}
    local r, g, b = ns.QualityColor(info.quality)
    return { key = "e" .. i, icon = info.icon, link = e.link, text = info.name or e.name or "?",
        r = r, g = g, b = b, detail = Detail(e), lines = Lines(e, info) }
end

local function Refresh()
    if not view then return end
    local s = ns.LootLogSession()
    view.summary:SetText(("Gold %s     Items looted %d     Left behind %d     Greeded %d     Rolls won %d"):format(
        ns.MoneyText(s.copper), s.looted, s.left, s.greeded, s.won))
    local worth = {}
    if s.vendor > 0 then worth[#worth + 1] = ns.MoneyText(s.vendor) .. " at a vendor" end
    if s.ah > 0 then worth[#worth + 1] = ns.MoneyText(s.ah) .. " on the auction house (Auctionator)" end
    view.worth:SetText(#worth > 0 and ("Looted items are worth " .. table.concat(worth, ", ")) or "")
    local match = FILTERS[1].match
    for _, f in ipairs(FILTERS) do if f.key == show then match = f.match end end
    local rows = {}
    for i, e in ipairs(ns.LootLogEntries()) do
        if match(e) then rows[#rows + 1] = Row(e, i) end
    end
    view.list:SetData(rows)
    for _, b in ipairs(view.filters) do
        b.selected = b.key == show
        b:Paint()
    end
end

ns.RegisterTab({
    id = "log", title = "Loot log", order = 17,
    build = function(page, width)
        view = { filters = {} }
        local cap = S.Caption(page, "This session")
        cap:SetPoint("TOPLEFT")
        view.summary = S.Font(page, 13, C.text)
        view.summary:SetPoint("TOPLEFT", 0, -18)
        view.worth = S.Font(page, 11, C.muted)
        view.worth:SetPoint("TOPLEFT", 0, -36)

        local x = 0
        for _, f in ipairs(FILTERS) do
            local b = S.Button(page, f.label, 96, 24)
            b:SetPoint("TOPLEFT", x, -56)
            b.key = f.key
            b:SetScript("OnClick", function() show = f.key; Refresh() end)
            view.filters[#view.filters + 1] = b
            x = x + 100
        end
        local clear = S.Button(page, "Clear log", 90, 24)
        clear:SetPoint("TOPRIGHT", 0, -56)
        clear:SetScript("OnClick", function()
            S.Confirm("Clear this character's loot log?", ns.ClearLootLog)
        end)
        view.clear = clear

        view.list = S.ItemList(page, width, ROWS, {
            emptyText = "Nothing logged yet. Loot something, or turn the log on in Options.",
        })
        -- 20 below the buttons: room for the list's "1-13 of N" label.
        view.list:SetPoint("TOPLEFT", 0, -100)
        local note = S.Note(page, "Hover an entry for where it came from, its type and value. The last 500 entries are kept for each character; /lg log prints this session's totals.", width)
        note:SetPoint("TOPLEFT", view.list, "BOTTOMLEFT", 0, -6)
        ns.logView = view  -- read by the tests
    end,
    refresh = Refresh,
})
