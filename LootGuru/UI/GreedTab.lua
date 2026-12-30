--------------------------------------------------------------------------------
-- LootGuru -- the Auto greed tab
--
-- Left: the item kinds to greed on and how rolling behaves, drawn from the
-- toggle list Modules/AutoGreed.lua hands out (ns.GreedToggles), so this file
-- knows no setting by name. Right: the instances where everything is greeded,
-- with a button for the one you're in and a box for an instance id.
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
        local capItems = S.Caption(page, "Greed on these items")
        capItems:SetPoint("TOPLEFT", 0, -44)
        local y = Toggles(page, items, -62)
        local capRoll = S.Caption(page, "Rolling")
        capRoll:SetPoint("TOPLEFT", 0, y - 14)
        Toggles(page, rolling, y - 32)

        -- Right: instances -------------------------------------------------------
        local x = colW + 16
        local capInst = S.Caption(page, "Greed on everything in these instances")
        capInst:SetPoint("TOPLEFT", x, -44)
        local note = S.Note(page, "For a dungeon you have everything from: a weekly run, or helping a guildie.", colW)
        note:SetPoint("TOPLEFT", x, -60)

        view.here = S.Button(page, "Add the instance you're in", colW, 26, "primary")
        view.here:SetPoint("TOPLEFT", x, -92)
        view.here:SetScript("OnClick", function() ns.AddGreedInstance() end)
        view.hereNote = S.Note(page, "", colW)
        view.hereNote:SetPoint("TOPLEFT", x, -124)

        view.id = S.Input(page, colW - 68, 26, "Or an instance id")
        view.id:SetPoint("TOPLEFT", x, -144)
        view.id:SetScript("OnEnterPressed", AddTyped)
        local add = S.Button(page, "Add", 60, 26)
        add:SetPoint("LEFT", view.id, "RIGHT", 8, 0)
        add:SetScript("OnClick", AddTyped)

        view.list = S.ItemList(page, colW, 9, {
            emptyText = "No instances yet. Go into one and press the button above.",
            actionText = "x",
            onAction = function(entry) ns.RemoveGreedInstance(entry.id) end,
        })
        view.list:SetPoint("TOPLEFT", x, -180)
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
