--------------------------------------------------------------------------------
-- LootGuru -- the Profiles tab and /lg profile
--
-- A view over Core's profile functions (Core/DB.lua): which profile this
-- character uses, the list of profiles with who uses each, and buttons to
-- switch, copy, delete, reset or make a new one. Deleting a profile and copying
-- over your own ask first (S.Confirm): both overwrite settings that can't be
-- got back.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local view

local function Users(name)
    local users = ns.ProfileUsers(name)
    if #users == 0 then return "no characters" end
    return table.concat(users, ", ")
end

local function Refresh()
    if not view then return end
    local current = ns.CurrentProfile()
    view.who:SetText(("%s uses |cff40b3f2%s|r"):format(ns.charKey or "This character", current))

    local rows = {}
    for _, name in ipairs(ns.ProfileNames()) do
        local n = #ns.ProfileUsers(name)
        rows[#rows + 1] = { key = name, text = name, icon = "Interface\\Icons\\INV_Misc_Note_01",
            detail = name == current and "this character" or (n == 1 and "1 character" or (n .. " characters")) }
    end
    view.list:SetData(rows)

    local sel = view.list:GetSelected()
    local other = sel and sel.key ~= current
    view.use:SetEnabled(other and true or false)
    view.copy:SetEnabled(other and true or false)
    view.delete:SetEnabled((other and not ns.IsDefaultProfile(sel.key)) and true or false)
    view.usedBy:SetText(sel and ("'" .. sel.key .. "' is used by: " .. Users(sel.key)) or "Pick a profile on the left.")
end

local function Selected()
    local sel = view.list:GetSelected()
    return sel and sel.key
end

local function NewProfile(copyCurrent)
    local name = strtrim(view.name:GetText() or "")
    if name == "" then return ns.Print("type a name for the new profile first") end
    if ns.NewProfile(name, copyCurrent) then
        view.name:SetText("")
        view.name:ClearFocus()
    end
end

ns.RegisterTab({
    id = "profiles", title = "Profiles", order = 40,
    build = function(page, width)
        view = {}
        local colW = math.floor((width - 16) / 2)

        local capChar = S.Caption(page, "This character")
        capChar:SetPoint("TOPLEFT")
        view.who = S.Font(page, 14, C.text)
        view.who:SetPoint("TOPLEFT", 0, -16)
        local about = S.Note(page, "A profile holds every LootGuru setting: the ignore list, the filters, the "
            .. "Bind on Equip guard and auto greed. Characters on the same profile share it, so a change made on "
            .. "one shows on all of them. New characters start on 'Default'. The window position is shared by all.", width)
        about:SetPoint("TOPLEFT", 0, -38)

        -- Left: the profiles --------------------------------------------------
        local capList = S.Caption(page, "Profiles")
        capList:SetPoint("TOPLEFT", 0, -92)
        view.list = S.ItemList(page, colW, 10, {
            selectable = true, emptyText = "",
            onClick = function() Refresh() end,
        })
        view.list:SetPoint("TOPLEFT", 0, -108)

        view.use = S.Button(page, "Use on this character", colW, 26, "primary")
        view.use:SetPoint("TOPLEFT", view.list, "BOTTOMLEFT", 0, -8)
        view.use:SetScript("OnClick", function() ns.SetProfile(Selected()) end)

        local half = math.floor((colW - 8) / 2)
        view.copy = S.Button(page, "Copy into mine", half, 26)
        view.copy:SetPoint("TOPLEFT", view.use, "BOTTOMLEFT", 0, -8)
        view.copy:SetScript("OnClick", function()
            local from = Selected()
            S.Confirm(("Replace every setting in your profile '%s' with a copy of '%s'?"):format(ns.CurrentProfile(), from),
                function() ns.CopyProfile(from) end)
        end)
        S.Tooltip(view.copy, "Overwrite your current profile with the selected one's settings and ignore list.")

        view.delete = S.Button(page, "Delete", half, 26)
        view.delete:SetPoint("LEFT", view.copy, "RIGHT", 8, 0)
        view.delete:SetScript("OnClick", function()
            local name = Selected()
            S.Confirm(("Delete the profile '%s'? Characters using it go back to 'Default'."):format(name),
                function() ns.DeleteProfile(name) end)
        end)

        -- Right: new profile, reset, who uses the selected one -------------------
        local x = colW + 16
        local capNew = S.Caption(page, "New profile")
        capNew:SetPoint("TOPLEFT", x, -92)
        view.name = S.Input(page, colW, 26, "Name, e.g. Endgame or Leveling")
        view.name:SetPoint("TOPLEFT", x, -108)
        view.name:SetScript("OnEnterPressed", function() NewProfile(true) end)

        local fresh = S.Button(page, "Start from defaults", half, 26)
        fresh:SetPoint("TOPLEFT", view.name, "BOTTOMLEFT", 0, -8)
        fresh:SetScript("OnClick", function() NewProfile(false) end)
        local copyOf = S.Button(page, "Copy of current", half, 26, "primary")
        copyOf:SetPoint("LEFT", fresh, "RIGHT", 8, 0)
        copyOf:SetScript("OnClick", function() NewProfile(true) end)
        S.Note(page, "Either way this character switches to the new profile.", colW)
            :SetPoint("TOPLEFT", fresh, "BOTTOMLEFT", 0, -6)

        local capReset = S.Caption(page, "Current profile")
        capReset:SetPoint("TOPLEFT", x, -208)
        local reset = S.Button(page, "Reset to defaults", colW, 26)
        reset:SetPoint("TOPLEFT", x, -224)
        reset:SetScript("OnClick", function()
            S.Confirm(("Reset the profile '%s' to the defaults? Its ignore list is emptied too, for every "
                .. "character using it."):format(ns.CurrentProfile()), ns.ResetProfile)
        end)

        local capUsed = S.Caption(page, "Used by")
        capUsed:SetPoint("TOPLEFT", x, -268)
        view.usedBy = S.Note(page, "", colW)
        view.usedBy:SetPoint("TOPLEFT", x, -284)
        ns.profilesView = view  -- read by the tests
    end,
    refresh = Refresh,
})

-- Switches only to a profile that exists: a typo would otherwise make an empty
-- one and drop this character's ignore list and greed settings from view.
ns.RegisterCommand("profile", { args = "[name]", help = "show your profile, or switch to another",
    fn = function(rest)
        local name = strtrim(rest or "")
        if name ~= "" then
            local found = ns.FindProfile(name)
            if found then return ns.SetProfile(found) end
            return ns.Print("no profile called '" .. name .. "': make new ones in the Profiles tab")
        end
        ns.Print("profile: " .. ns.CurrentProfile() .. " (all: " .. table.concat(ns.ProfileNames(), ", ") .. ")")
    end })
