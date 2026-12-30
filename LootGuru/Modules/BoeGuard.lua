--------------------------------------------------------------------------------
-- LootGuru -- Bind on Equip guard
--
-- BoE items can be worth selling or using on another character, so they
-- shouldn't vanish by accident:
--   * an exemption (Core/Rules.lua) over filters: a BoE item a quality or type
--     filter would leave behind is looted anyway; the looter's chat line says
--     which filter it escaped, and this adds an on-screen alert and a sound;
--   * a confirmation before a BoE item goes on the ignore list by hand.
-- It doesn't overrule the ignore list itself: an item the player put there
-- after the warning stays ignored.
--
-- An item whose data the client hasn't loaded has no bind type yet. The guard
-- then keeps it (looting something unwanted is the cheaper mistake), and the
-- alert says the bind type wasn't known.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("boe", { defaults = {
    protect = true,      -- never leave BoE items behind because of a filter
    alert = true,        -- on-screen alert and sound when that happens
    confirmAdd = true,   -- ask before putting a BoE item on the ignore list
} })

local POPUP = "LOOTGURU_CONFIRM_BOE"

ns.RegisterExemption({
    id = "boe", overrides = { filter = true },
    check = function(item)
        if not (M.db and M.db.protect) then return nil end
        if ns.IsBindOnEquip(item.bindType) then return "Bind on Equip" end
        if item.bindType == nil and not item.loaded and not item.isQuestItem then
            return "bind type not known yet"
        end
    end,
})

-- The looter prints every kept item; the on-screen alert is only for ours.
function ns.OnKept(item, _, why, exemption)
    if exemption ~= "boe" or not (M.db and M.db.alert) then return end
    local screen = "LootGuru kept " .. (item.link or item.name or "an item") .. " (" .. why .. ")"
    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, screen, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.72, b = 0.25 })
    elseif UIErrorsFrame then
        UIErrorsFrame:AddMessage(screen, 1, 0.72, 0.25)
    end
    if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then PlaySound(SOUNDKIT.RAID_WARNING) end
end

function ns.ConfirmIgnore(info, proceed)
    if not (M.db and M.db.confirmAdd and ns.IsBindOnEquip(info.bindType) and StaticPopup_Show) then
        return proceed()
    end
    StaticPopupDialogs[POPUP] = StaticPopupDialogs[POPUP] or {
        text = "%s is Bind on Equip: it may be worth selling or using on another character.\n\nLeave it behind every time anyway?",
        button1 = YES or "Yes", button2 = NO or "No",
        OnAccept = function(_, data) data() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show(POPUP, info.link or info.name or "This item", nil, proceed)
end

ns.RegisterOptionsSection({
    id = "boe", title = "Bind on Equip guard", order = 40,
    build = function(parent)
        local S = ns.Style
        local rows = {
            S.Toggle(parent, "Never leave Bind on Equip items behind because of a filter",
                function() return M.db.protect end, function(v) M.db.protect = v end,
                "A quality or type filter won't leave a BoE item behind; LootGuru loots it and tells you. "
                .. "Items you put on the ignore list yourself stay ignored."),
            S.Toggle(parent, "Show an on-screen alert and play a sound when that happens",
                function() return M.db.alert end, function(v) M.db.alert = v end),
            S.Toggle(parent, "Ask before putting a Bind on Equip item on the ignore list",
                function() return M.db.confirmAdd end, function(v) M.db.confirmAdd = v end),
        }
        for i, r in ipairs(rows) do r:SetPoint("TOPLEFT", 0, -(i - 1) * 24) end
        return #rows * 24
    end,
})
