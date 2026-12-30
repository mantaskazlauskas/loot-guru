--------------------------------------------------------------------------------
-- LootGuru -- launchers
--
-- The addon compartment entry (the AddOns button by the minimap, on clients
-- that have one) and /lg. Registered from code rather than the .toc's
-- AddonCompartmentFunc line: only Retail reads that line, while the Classic
-- clients with a compartment still accept RegisterAddon, and doing both lists
-- the addon twice on Retail (same choice as NPC Sonar).
--------------------------------------------------------------------------------

local _, ns = ...

local ICON = "Interface\\AddOns\\LootGuru\\Media\\logo"  -- made by assets/make_logo.py

local M = ns.NewModule("launchers")

function M:OnInit()
    if not (AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon) then return end
    AddonCompartmentFrame:RegisterAddon({
        text = ns.TITLE,
        icon = ICON,
        notCheckable = true,
        func = function() ns.ToggleWindow() end,
        funcOnEnter = function(button)
            GameTooltip:SetOwner(button, "ANCHOR_LEFT")
            GameTooltip:SetText(ns.TITLE)
            GameTooltip:AddLine("Click: open the ignore list and options", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end,
        funcOnLeave = function() GameTooltip:Hide() end,
    })
end
