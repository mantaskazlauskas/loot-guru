--------------------------------------------------------------------------------
-- LootGuru -- the Options tab
--
-- Lists the sections modules registered with ns.RegisterOptionsSection, in
-- their order, each under its caption. The tab knows no setting itself: a
-- removed module's section simply isn't there.
--
-- The sections can be taller than the window, so they sit in a plain
-- ScrollFrame moved by the mouse wheel (no scroll template: the Classic
-- clients' templates differ from Retail's).
--------------------------------------------------------------------------------

local _, ns = ...
local S = ns.Style

local blocks = {}

-- Every toggle in a frame and its children, to repaint after a change made
-- elsewhere (a command, another toggle's side effect).
local function RefreshToggles(frame)
    if frame.Refresh and frame.label then frame:Refresh() end
    for _, child in ipairs({ frame:GetChildren() }) do RefreshToggles(child) end
end

ns.RegisterTab({
    id = "options", title = "Options", order = 20,
    build = function(page, width, height)
        local scroll = CreateFrame("ScrollFrame", nil, page)
        scroll:SetAllPoints()
        local content = CreateFrame("Frame", nil, scroll)
        content:SetWidth(width - 10)
        scroll:SetScrollChild(content)

        local y = 0
        for _, sec in ipairs(ns.optionSections) do
            local cap = S.Caption(content, sec.title)
            cap:SetPoint("TOPLEFT", 0, y)
            local block = CreateFrame("Frame", nil, content)
            block:SetPoint("TOPLEFT", 0, y - 18)
            block:SetWidth(width - 10)
            local ok, h = pcall(sec.build, block, width - 10)
            if not ok then
                ns.Print("couldn't build the " .. sec.title .. " options: " .. tostring(h))
                h = 0
            end
            block:SetHeight(h or 0)
            blocks[#blocks + 1] = { sec = sec, frame = block }
            y = y - 18 - (h or 0) - 18
        end
        content:SetHeight(-y)

        local maxScroll = math.max(0, -y - height)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local v = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 40))
            self:SetVerticalScroll(v)
        end)
    end,
    refresh = function()
        for _, b in ipairs(blocks) do
            RefreshToggles(b.frame)
            if b.sec.refresh then pcall(b.sec.refresh, b.frame) end
        end
    end,
})
