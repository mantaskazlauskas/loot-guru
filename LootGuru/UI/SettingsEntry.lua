--------------------------------------------------------------------------------
-- LootGuru -- entry in the game's Options > AddOns list
--
-- The settings live in LootGuru's own window (custom UI, like the other
-- addons), so the game's panel only gets a small page: the logo, one line on
-- what LootGuru does, and buttons that close the game's options and open our
-- window on the right tab. Without this the addon is missing from that list,
-- which is where players look first.
--
-- Settings.RegisterCanvasLayoutCategory on clients with the 10.0 settings
-- panel (Retail, Forever 1.60 and the current Classic clients);
-- InterfaceOptions_AddCategory on older ones. Same split as ChattyLittleNpc.
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local M = ns.NewModule("settingsEntry")

local LOGO = "Interface\\AddOns\\LootGuru\\Media\\logo"

local function CloseGameOptions()
    local panel = SettingsPanel or InterfaceOptionsFrame
    if panel and panel:IsShown() then
        if HideUIPanel then HideUIPanel(panel) else panel:Hide() end
    end
end

local function Open(tab)
    CloseGameOptions()
    ns.ToggleWindow(tab)
end

local function BuildPanel()
    local panel = CreateFrame("Frame")
    panel.name = ns.TITLE  -- read by InterfaceOptions_AddCategory

    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetSize(64, 64)
    logo:SetPoint("TOPLEFT", 16, -16)
    logo:SetTexture(LOGO)

    local title = S.Font(panel, 20, C.text)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 14, -6)
    title:SetText("Loot|cff40b3f2Guru|r")

    local about = S.Font(panel, 12, C.muted)
    about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    about:SetWidth(460)
    about:SetWordWrap(true)
    about:SetText("Auto loot that leaves the items you don't want on the corpse. "
        .. "The ignore list and all settings are in LootGuru's own window (also /lg).")

    local list = S.Button(panel, "Open the ignore list", 180, 28, "primary")
    list:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -20)
    list:SetScript("OnClick", function() Open("ignore") end)

    local options = S.Button(panel, "Open the options", 160, 28)
    options:SetPoint("LEFT", list, "RIGHT", 10, 0)
    options:SetScript("OnClick", function() Open("options") end)
    return panel
end

function M:OnInit()
    local panel = BuildPanel()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end
