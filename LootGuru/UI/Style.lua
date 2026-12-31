--------------------------------------------------------------------------------
-- LootGuru -- flat widget kit
--
-- The same look as NPC Sonar: every widget is a BackdropTemplate frame with a
-- 1px border painted from a plain white texture, so all colours are in one
-- palette below and nothing depends on Blizzard's panel art (which differs
-- between Retail and the Classic clients). Knows nothing about features.
--------------------------------------------------------------------------------

local _, ns = ...

local S = {}
ns.Style = S

local WHITE = "Interface\\Buttons\\WHITE8x8"

S.C = {
    bg          = { 0.055, 0.06, 0.075, 0.96 },
    header      = { 0.08, 0.085, 0.105, 1 },
    panel       = { 0.10, 0.105, 0.13, 1 },
    hover       = { 0.15, 0.16, 0.20, 1 },
    selected    = { 0.13, 0.25, 0.33, 1 },
    border      = { 0.20, 0.21, 0.26, 1 },
    accent      = { 0.25, 0.70, 0.95, 1 },
    accentHover = { 0.38, 0.79, 1.00, 1 },
    text        = { 0.93, 0.94, 0.96, 1 },
    muted       = { 0.55, 0.57, 0.63, 1 },
    good        = { 0.32, 0.85, 0.48, 1 },
    warn        = { 1.00, 0.72, 0.25, 1 },
}
local C = S.C

function S.Backdrop(f, bg, border)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or C.border))
end

function S.Font(parent, size, color, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH("LEFT")
    return fs
end

-- Small upper-case section caption.
function S.Caption(parent, text)
    local fs = S.Font(parent, 10, C.muted)
    fs:SetText(text:upper())
    return fs
end

-- Wrapping explanatory text, `width` wide.
function S.Note(parent, text, width)
    local fs = S.Font(parent, 11, C.muted)
    fs:SetWidth(width)
    fs:SetWordWrap(true)
    fs:SetText(text)
    return fs
end

--------------------------------------------------------------------------------
-- Buttons. kind = "primary" (accent fill) or "secondary" (panel fill).

local function PaintButton(b)
    local enabled = b:IsEnabled()
    local primary = b.kind == "primary"
    local bg
    if not enabled then
        bg = C.panel
    elseif primary then
        bg = b.hovered and C.accentHover or C.accent
    else
        bg = b.hovered and C.hover or C.panel
    end
    b:SetBackdropColor(unpack(bg))
    b:SetBackdropBorderColor(unpack((primary and enabled) and bg
        or ((b.hovered or b.selected) and enabled) and C.accent or C.border))
    if b.muted ~= nil and not b.selected and not b.hovered then
        b.label:SetTextColor(unpack(C.muted))  -- an unselected tab
    elseif not enabled then
        b.label:SetTextColor(unpack(C.muted))
    elseif primary then
        b.label:SetTextColor(0.03, 0.06, 0.09, 1)
    else
        b.label:SetTextColor(unpack(C.text))
    end
end

function S.Button(parent, text, width, height, kind)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height or 26)
    b.kind = kind or "secondary"
    S.Backdrop(b, C.panel)
    b.label = S.Font(b, 12, C.text)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:HookScript("OnEnter", function(self) self.hovered = true; PaintButton(self) end)
    b:HookScript("OnLeave", function(self) self.hovered = false; PaintButton(self) end)
    b:HookScript("OnEnable", PaintButton)
    b:HookScript("OnDisable", PaintButton)
    b.Paint = PaintButton
    function b:SetLabel(t) self.label:SetText(t) end
    -- The text is our label, not the Button's own font string: SetText on a
    -- styled button would otherwise change nothing on screen.
    b.SetText = b.SetLabel
    PaintButton(b)
    return b
end

--------------------------------------------------------------------------------
-- Toggle: a small box that fills with the accent colour, plus its label. The
-- whole row is the hit area. get() reads the setting, set(on) writes it.

function S.Toggle(parent, text, get, set, tooltip)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(18)

    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(16, 16)
    box:SetPoint("LEFT")
    S.Backdrop(box, C.panel)

    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)
    fill:SetColorTexture(unpack(C.accent))

    local label = S.Font(row, 12, C.text)
    label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    label:SetText(text)
    row:SetWidth(16 + 8 + label:GetStringWidth() + 4)
    row.label = label

    function row:Refresh()
        local on = get() and true or false
        fill:SetShown(on)
        box:SetBackdropBorderColor(unpack(on and C.accent or C.border))
    end
    row:SetScript("OnClick", function(self)
        set(not get())
        self:Refresh()
        ns.Refresh()
    end)
    row:SetScript("OnEnter", function() label:SetTextColor(1, 1, 1, 1) end)
    row:SetScript("OnLeave", function() label:SetTextColor(unpack(C.text)) end)
    if tooltip then S.Tooltip(row, tooltip) end
    row:Refresh()
    return row
end

--------------------------------------------------------------------------------
-- Text input with a placeholder and an accent border while focused.

function S.Input(parent, width, height, placeholder)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(width, height or 26)
    e:SetAutoFocus(false)
    e:SetFont(STANDARD_TEXT_FONT, 12, "")
    e:SetTextColor(unpack(C.text))
    e:SetTextInsets(8, 8, 0, 0)
    S.Backdrop(e, C.panel)

    local hint = S.Font(e, 12, C.muted)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText(placeholder or "")

    local function Update(self)
        hint:SetShown(self:GetText() == "" and not self:HasFocus())
    end
    e:HookScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(unpack(C.accent)); Update(self)
    end)
    e:HookScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(unpack(C.border)); Update(self)
    end)
    e:HookScript("OnTextChanged", Update)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    return e
end

--------------------------------------------------------------------------------
-- Hover tooltip for any widget. Hooked, so the widget's own OnEnter/OnLeave
-- scripts keep working.

function S.Tooltip(widget, text)
    widget:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", GameTooltip_Hide)
end

--------------------------------------------------------------------------------
-- Scrolling list of item rows: a panel with `rows` fixed rows that the mouse
-- wheel moves through. list:SetData(entries) shows them; each entry is
-- { icon, text, r, g, b, link?, detail?, lines? }. lines = { { text, r, g, b }, ... }
-- are added to the hover tooltip, under the item's own. onClick(entry, mouseButton) and an
-- optional per-row action button (actionText, onAction(entry)) are given at
-- creation. Fixed rows rather than a scroll frame: the Classic clients' scroll
-- templates differ, and a few hundred bag items page fine by wheel.

local ROW_H = 22

function S.ItemList(parent, width, rows, opts)
    opts = opts or {}
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width, rows * ROW_H + 8)
    S.Backdrop(box, C.panel)
    box:EnableMouseWheel(true)

    local data, offset, selected = {}, 0, nil
    local buttons = {}

    local empty = S.Font(box, 11, C.muted)
    empty:SetPoint("TOP", 0, -12)
    empty:SetJustifyH("CENTER")
    empty:SetWidth(width - 20)
    empty:SetText(opts.emptyText or "")

    local position = S.Font(box, 10, C.muted)
    position:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, 4)
    position:SetJustifyH("RIGHT")

    local function Paint()
        local maxOffset = math.max(0, #data - rows)
        if offset > maxOffset then offset = maxOffset end
        for i, b in ipairs(buttons) do
            local e = data[offset + i]
            b.entry = e
            if e then
                b.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                b.text:SetText(e.text)
                b.text:SetTextColor(e.r or C.text[1], e.g or C.text[2], e.b or C.text[3])
                b.detail:SetText(e.detail or "")
                -- A long detail is cut ("...") at 55% of the row, so the name keeps room.
                b.detail:SetWidth(0)
                local cap = math.floor(width * 0.55)
                if b.detail:GetStringWidth() > cap then b.detail:SetWidth(cap) end
                b:SetBackdropColor(unpack(e == selected and C.selected or C.panel))
                if b.action then b.action:Show() end
                b:Show()
            else
                b:Hide()
            end
        end
        empty:SetShown(#data == 0)
        position:SetText(#data > rows and ("%d-%d of %d"):format(offset + 1, math.min(offset + rows, #data), #data) or "")
    end

    for i = 1, rows do
        local b = CreateFrame("Button", nil, box, "BackdropTemplate")
        b:SetHeight(ROW_H)
        b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
        b:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * ROW_H)
        S.Backdrop(b, C.panel, C.panel)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(18, 18)
        b.icon:SetPoint("LEFT", 2, 0)
        b.text = S.Font(b, 12)
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
        b.detail = S.Font(b, 11, C.muted)
        b.detail:SetJustifyH("RIGHT")
        if b.detail.SetWordWrap then b.detail:SetWordWrap(false) end
        if opts.actionText then
            b.action = S.Button(b, opts.actionText, 22, 18)
            b.action:SetPoint("RIGHT", -2, 0)
            b.action:SetScript("OnClick", function() if b.entry then opts.onAction(b.entry) end end)
            b.detail:SetPoint("RIGHT", b.action, "LEFT", -6, 0)
        else
            b.detail:SetPoint("RIGHT", -6, 0)
        end
        b.text:SetPoint("RIGHT", b.detail, "LEFT", -6, 0)
        b:SetScript("OnEnter", function(self)
            if not self.entry then return end
            self:SetBackdropColor(unpack(C.hover))
            local e = self.entry
            if e.link or e.lines then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if e.link then GameTooltip:SetHyperlink(e.link) else GameTooltip:SetText(e.text or "", 1, 1, 1) end
                if e.lines then
                    if e.link then GameTooltip:AddLine(" ") end
                    for _, l in ipairs(e.lines) do GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
                end
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function(self)
            GameTooltip_Hide()
            if self.entry then self:SetBackdropColor(unpack(self.entry == selected and C.selected or C.panel)) end
        end)
        b:SetScript("OnClick", function(self, mouseButton)
            if not self.entry then return end
            if opts.selectable then selected = self.entry; Paint() end
            if opts.onClick then opts.onClick(self.entry, mouseButton) end
        end)
        buttons[i] = b
    end

    box:SetScript("OnMouseWheel", function(_, delta)
        offset = math.max(0, offset - delta * 3)
        Paint()
    end)

    function box:SetData(entries)
        data = entries or {}
        local still = false
        for _, e in ipairs(data) do if selected and e.key == selected.key then selected = e; still = true end end
        if not still then selected = nil end
        Paint()
    end
    function box:GetSelected() return selected end
    function box:ClearSelection() selected = nil; Paint() end
    function box:SetEmptyText(t) empty:SetText(t) end
    return box
end

--------------------------------------------------------------------------------
-- Yes/No question before something that can't be undone (deleting a profile,
-- overwriting settings). onYes runs only on Yes.

local CONFIRM = "LOOTGURU_CONFIRM"

function S.Confirm(text, onYes)
    if not (StaticPopup_Show and StaticPopupDialogs) then return onYes() end
    StaticPopupDialogs[CONFIRM] = StaticPopupDialogs[CONFIRM] or {
        text = "%s",
        button1 = YES or "Yes", button2 = NO or "No",
        OnAccept = function(_, data) data() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show(CONFIRM, text, nil, onYes)
end
