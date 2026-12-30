--------------------------------------------------------------------------------
-- LootGuru -- the window, its tabs and the options-section registry
--
-- ns.RegisterTab{ id, title, order, build = fn(page, width, height), refresh = fn() }
--   adds a tab. The window is built on first open; each tab's page is built the
--   first time it's shown. refresh runs from ns.Refresh() (after any setting
--   change, and when the window opens) for pages already built.
-- ns.RegisterOptionsSection{ id, title, order, build = fn(parent, width) -> height, refresh = fn() }
--   adds a block to the Options tab (UI/OptionsTab.lua builds them in order).
--   Modules put their settings there without the tab listing them.
--
-- Fixed size: the ignore-list manager needs its height, and a window that
-- jumps between tabs is harder to aim at. Dragged by its header; the position
-- is saved in LootGuruDB.point. Escape closes it (UISpecialFrames).
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style
local C = S.C

local WIDTH, HEIGHT = 660, 560
local HEADER_H, TABS_H, PAD = 34, 30, 14

local tabs, sections = {}, {}
ns.optionSections = sections

local function byOrder(a, b) return (a.order or 100) < (b.order or 100) end

function ns.RegisterTab(def)
    tabs[#tabs + 1] = def
    table.sort(tabs, byOrder)
end

function ns.RegisterOptionsSection(def)
    sections[#sections + 1] = def
    table.sort(sections, byOrder)
end

local frame, current

local function SavePoint(f)
    local point, _, relPoint, x, y = f:GetPoint()
    ns.db.point = { point, relPoint, x, y }
end

local function Select(tab)
    current = tab
    for _, t in ipairs(tabs) do
        local on = t == tab
        if t.button then
            -- Kept on the button so hovering (Style's PaintButton) doesn't wipe it
            t.button.selected, t.button.muted = on, true
            t.button:Paint()
        end
        if t.page then t.page:SetShown(on) end
    end
    if not tab.page then
        tab.page = CreateFrame("Frame", nil, frame.body)
        tab.page:SetAllPoints()
        local ok, err = pcall(tab.build, tab.page, WIDTH - 2 * PAD, HEIGHT - HEADER_H - TABS_H - 2 * PAD)
        if not ok then ns.Print("couldn't build the " .. tab.title .. " tab: " .. tostring(err)) end
        tab.built = ok
    end
    tab.page:Show()
    if tab.built and tab.refresh then pcall(tab.refresh) end
end

local function Build()
    frame = CreateFrame("Frame", "LootGuruFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    S.Backdrop(frame, C.bg)
    local p = ns.db and ns.db.point
    if type(p) == "table" and p[1] then
        frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        frame:SetPoint("CENTER")
    end
    tinsert(UISpecialFrames, "LootGuruFrame")

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(HEADER_H)
    S.Backdrop(header, C.header)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); SavePoint(frame) end)

    local title = S.Font(header, 14, C.text)
    title:SetPoint("LEFT", PAD, 0)
    title:SetText("Loot|cff40b3f2Guru|r")
    if ns.VERSION then
        local version = S.Font(header, 11, { 0.45, 0.85, 0.45 })  -- smaller, green
        version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 6, 1)
        version:SetText("v" .. ns.VERSION)
        frame.version = version  -- read by the tests
    end

    local close = S.Button(header, "x", 24, 22)
    close:SetPoint("RIGHT", -6, 0)
    close:SetScript("OnClick", function() frame:Hide() end)

    local x = PAD
    for _, t in ipairs(tabs) do
        local b = S.Button(frame, t.title, 0, 24)
        b:SetWidth(b.label:GetStringWidth() + 28)
        b:SetPoint("TOPLEFT", x, -HEADER_H - 8)
        b:SetScript("OnClick", function() Select(t) end)
        x = x + b:GetWidth() + 6
        t.button = b
    end

    frame.body = CreateFrame("Frame", nil, frame)
    frame.body:SetPoint("TOPLEFT", PAD, -HEADER_H - TABS_H - PAD)
    frame.body:SetPoint("BOTTOMRIGHT", -PAD, PAD)

    frame:SetScript("OnShow", function() ns.Refresh() end)
end

function ns.ToggleWindow(tabID)
    if not ns.ready then return end
    if not frame then Build() end
    if frame:IsShown() and not tabID then
        frame:Hide()
        return
    end
    frame:Show()
    ns.ShowTab(tabID)
end

function ns.ShowTab(tabID)
    if not frame or #tabs == 0 then return end
    local want = current or tabs[1]
    for _, t in ipairs(tabs) do if t.id == tabID then want = t end end
    Select(want)
end

function ns.Refresh()
    if not frame or not frame:IsShown() then return end
    for _, t in ipairs(tabs) do
        if t.built and t.page:IsShown() and t.refresh then pcall(t.refresh) end
    end
end
