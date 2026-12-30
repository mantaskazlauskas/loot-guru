--------------------------------------------------------------------------------
-- LootGuru -- the Ignore list tab (loot manager)
--
-- Two search bars, each under a header saying what it does:
--   "Look up any item": asks the server for an item by id or link, so it finds
--     items you have never had. A name only resolves if the game already knows
--     the item (GetItemInfo takes names for cached items only; the client has no
--     search-by-name for the server), so an unknown name is offered as a
--     name entry instead.
--   "Search your bags and the ignore list": narrows the two lists below as you
--     type; Enter or "Ignore" puts a typed name on the list.
-- Below: the items in your bags (pick one, "Ignore selected") and the ignore
-- list, each entry with an x; pick an entry to give it a "keep up to N" cap. Shift-click an item anywhere while either box has
-- focus to put its link there, or drop an item on the "Drop item here" box.
--
-- Draws only: everything goes through ns.* (Core/Namespace.lua stubs), so the
-- tab still opens, with an empty list, if IgnoreList.lua is removed.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local ROWS = 10
local view  -- the built page's widgets
-- What the lookup bar found: { id, info } once loaded, { id, missing = true }
-- for an id that's no item, { id, loading = true }, or { name } for a name
-- the game doesn't know.
local found

local function Muted(e)
    e.r, e.g, e.b = C.muted[1], C.muted[2], C.muted[3]
    return e
end

local function StripLink(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|H.-|h%[(.-)%]|h|r?", "%1"))
end

local function Matches(entry, query, qid)
    if query == "" then return true end
    if qid and entry.id == qid then return true end
    return entry.name and entry.name:lower():find(query, 1, true) ~= nil
end

local function Query()
    local text = strtrim(view.search:GetText() or "")
    return StripLink(text):lower(), ns.ItemIDFromLink(text) or tonumber(text)
end

local function PaintFound()
    local rows = {}
    if found and found.info then
        local i = found.info
        local r, g, b = ns.QualityColor(i.quality)
        rows[1] = { key = "found", id = found.id, link = i.link, icon = i.icon, text = i.name, r = r, g = g, b = b,
            detail = ns.IsOnIgnoreList(i) and "ignored" or ("id " .. found.id) }
    elseif found and found.loading then
        rows[1] = Muted({ key = "found", text = "asking the server for item " .. found.id .. "..." })
    elseif found and found.missing then
        rows[1] = Muted({ key = "found", text = "no item with id " .. found.id })
    elseif found and found.name then
        rows[1] = Muted({ key = "found", text = found.name, detail = "by name" })
    end
    view.found:SetData(rows)
    view.ignoreFound:SetEnabled((found and (found.info or found.name)) and true or false)
    view.foundNote:SetShown(found ~= nil and found.name ~= nil)
end

local function Refresh()
    if not view then return end
    local query, qid = Query()

    local bags = {}
    for _, it in ipairs(ns.BagItems()) do
        if Matches(it, query, qid) then
            local r, g, b = ns.QualityColor(it.quality)
            local ignored = ns.IsOnIgnoreList(it)
            bags[#bags + 1] = { key = "bag:" .. it.id, id = it.id, link = it.link, icon = it.icon,
                text = it.name, r = r, g = g, b = b,
                detail = ignored and "ignored" or (it.count > 1 and ("x" .. it.count) or "") }
        end
    end
    view.bags:SetData(bags)

    local list = {}
    for _, e in ipairs(ns.IgnoreEntries()) do
        if Matches(e, query, qid) then
            local r, g, b = ns.QualityColor(e.quality)
            local detail = e.keep and ("keep " .. e.keep) or ""
            if e.byName then detail = detail == "" and "by name" or (detail .. ", by name") end
            list[#list + 1] = { key = e.key, link = e.link, icon = e.icon, text = e.name,
                r = r, g = g, b = b, detail = detail, keep = e.keep }
        end
    end
    view.list:SetData(list)
    view.ignoreSelected:SetEnabled(view.bags:GetSelected() ~= nil)
    local entry = view.list:GetSelected()
    view.keepSet:SetEnabled(entry ~= nil)
    view.keep:SetEnabled(entry ~= nil)
    if (entry and entry.key) ~= view.keepFor then  -- a new pick shows its cap; typing isn't overwritten otherwise
        view.keepFor = entry and entry.key or nil
        view.keep:SetText(entry and entry.keep and tostring(entry.keep) or "")
    end
    PaintFound()
end

-- Look up what's in the lookup box: by link or id from the server, by name
-- from the game's cache.
local function LookUp()
    local text = strtrim(view.lookup:GetText() or "")
    if text == "" then found = nil; return Refresh() end
    local id = ns.ItemIDFromLink(text) or tonumber(text) or ns.ItemIDByName(StripLink(text))
    if not id then
        found = { name = StripLink(text) }
        return Refresh()
    end
    local mine = { id = id, loading = true }
    found = mine
    ns.LoadItem(id, function(info)
        if found ~= mine then return end  -- another lookup since
        found = info and { id = id, info = info } or { id = id, missing = true }
        Refresh()
    end)
    Refresh()
end

local function IgnoreFound()
    if not found then return end
    if found.info then
        ns.AddIgnore(found.id)
    elseif found.name then
        ns.AddIgnoreText(found.name)
    end
end

local function IgnoreSelected()
    local sel = view.bags:GetSelected()
    if sel and sel.id then ns.AddIgnore(sel.id) end
end

local function IgnoreTyped()
    local text = strtrim(view.search:GetText() or "")
    if text == "" then return IgnoreSelected() end
    if ns.AddIgnoreText(text) then
        view.search:SetText("")
        view.search:ClearFocus()
    end
end

-- The keep box: a number caps the selected entry, empty takes the cap off.
local function SetKeep()
    local entry = view.list:GetSelected()
    if not entry then return end
    local n = tonumber(strtrim(view.keep:GetText() or ""))
    ns.SetIgnoreKeep(entry.key, n)
    -- Show what was stored: 0 or a blank both mean "no cap", shown as empty.
    view.keep:SetText((n and n >= 1) and tostring(math.floor(n)) or "")
    view.keep:ClearFocus()
end

local function DropCursorItem()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then
        ClearCursor()
        ns.AddIgnore(id)
    end
end

ns.RegisterTab({
    id = "ignore", title = "Ignore list", order = 10,
    build = function(page, width)
        view = {}
        local colW = math.floor((width - 16) / 2)

        -- Look up any item -----------------------------------------------------
        local capLookup = S.Caption(page, "Look up any item")
        capLookup:SetPoint("TOPLEFT")
        local noteLookup = S.Note(page, "Asks the server by item id or shift-clicked link: finds any item, even one "
            .. "you've never had. A name only works for items the game has already seen.", width)
        noteLookup:SetPoint("TOPLEFT", 0, -16)

        local lookup = S.Input(page, 200, 26, "Item id, link or name")
        lookup:SetPoint("TOPLEFT", 0, -46)
        lookup:SetScript("OnEnterPressed", LookUp)
        view.lookup = lookup
        local find = S.Button(page, "Find", 56, 26)
        find:SetPoint("LEFT", lookup, "RIGHT", 8, 0)
        find:SetScript("OnClick", LookUp)

        view.ignoreFound = S.Button(page, "Ignore it", 80, 26, "primary")
        view.ignoreFound:SetPoint("TOPRIGHT", 0, -46)
        view.ignoreFound:SetScript("OnClick", IgnoreFound)
        view.found = S.ItemList(page, width - 200 - 56 - 80 - 24, 1, { emptyText = "" })
        view.found:SetPoint("TOPLEFT", find, "TOPRIGHT", 8, 2)
        view.foundNote = S.Note(page, "The game doesn't know this name yet: it goes on the list by name, "
            .. "and matches any item called that.", width)
        view.foundNote:SetPoint("TOPLEFT", 0, -78)
        view.foundNote:Hide()

        -- Search your bags and the ignore list ---------------------------------
        local capSearch = S.Caption(page, "Search your bags and the ignore list")
        capSearch:SetPoint("TOPLEFT", 0, -100)

        local drop = CreateFrame("Button", nil, page, "BackdropTemplate")
        drop:SetSize(110, 26)
        drop:SetPoint("TOPRIGHT", 0, -118)
        S.Backdrop(drop, C.panel)
        local dropText = S.Font(drop, 11, C.muted)
        dropText:SetPoint("CENTER")
        dropText:SetJustifyH("CENTER")
        dropText:SetText("Drop item here")
        drop:SetScript("OnReceiveDrag", DropCursorItem)
        drop:SetScript("OnClick", DropCursorItem)
        S.Tooltip(drop, "Drag an item from your bags onto this box to ignore it.")

        local add = S.Button(page, "Ignore", 80, 26, "primary")
        add:SetPoint("RIGHT", drop, "LEFT", -8, 0)
        add:SetScript("OnClick", IgnoreTyped)
        S.Tooltip(add, "Put what you typed on the ignore list (a name the game doesn't know is kept by name), "
            .. "or the selected bag item if the box is empty.")

        local search = S.Input(page, 0, 26, "Narrow both lists by name or id")
        search:SetPoint("TOPLEFT", 0, -118)
        search:SetPoint("RIGHT", add, "LEFT", -8, 0)
        search:HookScript("OnTextChanged", Refresh)
        search:SetScript("OnEnterPressed", IgnoreTyped)
        view.search = search

        local capBags = S.Caption(page, "In your bags")
        capBags:SetPoint("TOPLEFT", 0, -156)
        view.bags = S.ItemList(page, colW, ROWS, {
            selectable = true,
            emptyText = "Nothing in your bags matches.",
            onClick = function() Refresh() end,
        })
        view.bags:SetPoint("TOPLEFT", 0, -172)

        view.ignoreSelected = S.Button(page, "Ignore selected", colW, 26, "primary")
        view.ignoreSelected:SetPoint("TOPLEFT", view.bags, "BOTTOMLEFT", 0, -8)
        view.ignoreSelected:SetScript("OnClick", IgnoreSelected)

        local capList = S.Caption(page, "Ignore list")
        capList:SetPoint("TOPLEFT", colW + 16, -156)
        view.list = S.ItemList(page, colW, ROWS, {
            selectable = true,
            emptyText = "Nothing ignored yet. Pick an item on the left, or look one up above.",
            actionText = "x",
            onAction = function(entry) ns.RemoveIgnore(entry.key) end,
            onClick = function() Refresh() end,
        })
        view.list:SetPoint("TOPLEFT", colW + 16, -172)

        -- Keep up to [  ] [Set]: under the list, level with "Ignore selected".
        local keepLabel = S.Font(page, 12, C.text)
        keepLabel:SetPoint("TOPLEFT", view.list, "BOTTOMLEFT", 0, -14)
        keepLabel:SetText("Keep up to")
        view.keep = S.Input(page, 64, 26, "all")
        view.keep:SetPoint("TOPLEFT", view.list, "BOTTOMLEFT", 74, -8)
        view.keep:SetNumeric(true)
        view.keep:SetScript("OnEnterPressed", SetKeep)
        S.Tooltip(view.keep, "Loot the selected item until you have this many (bags and bank), then leave the rest. "
            .. "Empty: always leave it.")
        view.keepSet = S.Button(page, "Set", 56, 26)
        view.keepSet:SetPoint("LEFT", view.keep, "RIGHT", 8, 0)
        view.keepSet:SetScript("OnClick", SetKeep)

        local hint = S.Note(page, "Ignored items stay on the corpse. Hold Shift while looting to take everything once.", colW)
        hint:SetPoint("TOPLEFT", view.list, "BOTTOMLEFT", 0, -40)
        ns.managerView = view  -- read by the tests
    end,
    refresh = Refresh,
})

-- Keep the bag column current while the tab is open.
ns.RegisterEvent("BAG_UPDATE_DELAYED", function()
    if view and view.bags:IsVisible() then Refresh() end
end)

-- Shift-click on an item puts its link in whichever of our boxes has focus, as
-- it would in the chat box; in the lookup box it's looked up straight away.
if hooksecurefunc and ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
        if not view or type(link) ~= "string" then return end
        if view.search:HasFocus() then
            view.search:SetText(link)
        elseif view.lookup:HasFocus() then
            view.lookup:SetText(link)
            LookUp()
        end
    end)
end
