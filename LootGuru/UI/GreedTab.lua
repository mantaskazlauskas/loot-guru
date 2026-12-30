--------------------------------------------------------------------------------
-- LootGuru -- the Auto greed tab
--
-- Left: the item kinds to greed on and how rolling behaves, drawn from the
-- toggle list Modules/AutoGreed.lua hands out (ns.GreedToggles), so this file
-- knows no setting by name. Right, on top: the greed list, single items greeded
-- wherever they drop (type a link, id or name, shift-click an item into the box,
-- or drop one on it). Below: the instances where everything is greeded, with a
-- button for the one you're in and a box for an instance id.
--
-- Draws only, through ns.* stubs: without AutoGreed.lua the tab opens empty.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local view

local function Refresh()
    if not view then return end
    for _, row in ipairs(view.toggles) do row:Refresh() end

    local hereID, hereName = ns.CurrentInstance()
    view.here:SetEnabled(hereID ~= nil)
    view.hereNote:SetText(hereID and ("You're in %s (id %d)."):format(hereName or "?", hereID)
        or "You're not in an instance now.")

    local rows = {}
    for _, i in ipairs(ns.GreedInstances()) do
        rows[#rows + 1] = { key = i.id, id = i.id, text = i.name, icon = "Interface\\Icons\\INV_Misc_Key_03",
            detail = (i.id == hereID and "you're here, " or "") .. "id " .. i.id }
    end
    view.list:SetData(rows)

    local items = {}
    for _, e in ipairs(ns.GreedItems()) do
        local r, g, b = ns.QualityColor(e.quality)
        items[#items + 1] = { key = e.key, id = e.id, link = e.link, icon = e.icon, text = e.name,
            r = r, g = g, b = b, detail = e.byName and "by name" or "" }
    end
    view.items:SetData(items)
end

local function AddItemTyped()
    if ns.AddGreedItem(view.item:GetText()) then
        view.item:SetText("")
        view.item:ClearFocus()
    end
end

local function DropCursorItem()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then
        ClearCursor()
        ns.AddGreedItem(tostring(id))
    end
end

local function AddTyped()
    local id = tonumber(strtrim(view.id:GetText() or ""))
    if not id then return ns.Print("type an instance id (a number)") end
    if ns.AddGreedInstance(id) then
        view.id:SetText("")
        view.id:ClearFocus()
    end
end

local function Toggles(parent, list, y)
    for _, t in ipairs(list) do
        local key = t[1]
        local row = S.Toggle(parent, t[2], function() return ns.GetGreed(key) end,
            function(v) ns.SetGreed(key, v) end, t[3])
        row:SetPoint("TOPLEFT", 0, y)
        view.toggles[#view.toggles + 1] = row
        y = y - 24
    end
    return y
end

ns.RegisterTab({
    id = "greed", title = "Auto greed", order = 15,
    build = function(page, width)
        view = { toggles = {} }
        local colW = math.floor((width - 16) / 2)
        local items, rolling = ns.GreedToggles()

        local about = S.Note(page, "When a group loot roll starts, LootGuru rolls Greed for you on what's chosen "
            .. "here. It never rolls Need or Pass for you: everything else waits for your own roll.", width)
        about:SetPoint("TOPLEFT")

        -- Left: what to greed on ----------------------------------------------
        local capItems = S.Caption(page, "Greed on these kinds of items")
        capItems:SetPoint("TOPLEFT", 0, -44)
        local y = Toggles(page, items, -62)
        local capRoll = S.Caption(page, "Rolling")
        capRoll:SetPoint("TOPLEFT", 0, y - 14)
        Toggles(page, rolling, y - 32)

        -- Right, top: the greed list ----------------------------------------------
        -- Rows are placed so each list's "1-5 of 7" label (drawn just above its
        -- top right corner) clears the box and button above it.
        local x = colW + 16
        local capList = S.Caption(page, "Greed list")
        capList:SetPoint("TOPLEFT", x, -44)
        view.item = S.Input(page, colW - 68, 26, "Item link, id or name")
        view.item:SetPoint("TOPLEFT", x, -62)
        view.item:SetScript("OnEnterPressed", AddItemTyped)
        view.item:SetScript("OnReceiveDrag", DropCursorItem)
        S.Tooltip(view.item, "Items to greed on wherever they drop, such as the ones the whole group gets a "
            .. "roll on. Shift-click an item into this box, or drag one onto it. A name the game doesn't "
            .. "know yet is kept by name.")
        local addItem = S.Button(page, "Add", 60, 26)
        addItem:SetPoint("LEFT", view.item, "RIGHT", 8, 0)
        addItem:SetScript("OnClick", AddItemTyped)
        view.items = S.ItemList(page, colW, 5, {
            emptyText = "No items yet. Type or shift-click one into the box above.",
            actionText = "x",
            onAction = function(entry) ns.RemoveGreedItem(entry.key) end,
        })
        view.items:SetPoint("TOPLEFT", x, -106)

        -- Right, bottom: instances ----------------------------------------------
        local capInst = S.Caption(page, "Greed on everything in these instances")
        capInst:SetPoint("TOPLEFT", x, -234)

        view.here = S.Button(page, "Add the instance you're in", colW, 26, "primary")
        view.here:SetPoint("TOPLEFT", x, -252)
        view.here:SetScript("OnClick", function() ns.AddGreedInstance() end)
        S.Tooltip(view.here, "For a dungeon you have everything from: a weekly run, or helping a guildie.")

        view.id = S.Input(page, colW - 68, 26, "Or an instance id")
        view.id:SetPoint("TOPLEFT", x, -286)
        view.id:SetScript("OnEnterPressed", AddTyped)
        local add = S.Button(page, "Add", 60, 26)
        add:SetPoint("LEFT", view.id, "RIGHT", 8, 0)
        add:SetScript("OnClick", AddTyped)
        view.hereNote = S.Note(page, "", colW - 70)
        view.hereNote:SetPoint("TOPLEFT", x, -318)

        view.list = S.ItemList(page, colW, 4, {
            emptyText = "No instances yet. Go into one and press the button above.",
            actionText = "x",
            onAction = function(entry) ns.RemoveGreedInstance(entry.id) end,
        })
        view.list:SetPoint("TOPLEFT", x, -348)
        ns.greedView = view  -- read by the tests
    end,
    refresh = Refresh,
})

-- The "you're in" line and the button follow the player between zones.
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    ns.RegisterEvent(event, function()
        if view and view.list:IsVisible() then Refresh() end
    end)
end

-- Shift-click on an item puts its link in the greed list box while it has
-- focus, as it would in the chat box.
if hooksecurefunc and ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
        if view and type(link) == "string" and view.item:HasFocus() then view.item:SetText(link) end
    end)
end
