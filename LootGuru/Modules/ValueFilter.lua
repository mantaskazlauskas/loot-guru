--------------------------------------------------------------------------------
-- LootGuru -- decisions by vendor value
--
-- Two settings, both off by default:
--   * "leave greys worth less than X": a filter rule. Grey items below the
--     threshold stay on the corpse; the ones worth carrying to a vendor are
--     looted. Unlike the plain "Poor (grey)" quality filter, which leaves all.
--   * "always take items worth at least Y": an exemption over filters, so a
--     valuable item a quality or type filter would leave is looted anyway (like
--     the BoE guard). It doesn't override the ignore list or the quest starter
--     rule: those are items the player said they don't want, whatever they're
--     worth.
--
-- Worth is the vendor price times the slot's stack size, so a stack of 20 cheap
-- greys can still be worth taking. An item whose data the client hasn't loaded
-- has no price yet; neither setting acts on it then (it's looted, the cheaper
-- mistake, unless another rule leaves it).
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("value", { defaults = {
    cheapGreys = false, cheapLimit = 1000,         -- copper: 10 silver
    keepValuable = false, valuableLimit = 10000,   -- 1 gold
} })

local function Worth(item)
    if not item.sellPrice then return nil end
    return item.sellPrice * (item.count or 1)
end

ns.RegisterRule({
    id = "cheapGreys", kind = "filter",
    check = function(item)
        local db = M.db
        if not (db and db.cheapGreys) or item.quality ~= 0 or item.isQuestItem then return nil end
        local worth = Worth(item)
        if worth and worth < db.cheapLimit then return "worth under " .. ns.MoneyText(db.cheapLimit) end
    end,
})

ns.RegisterExemption({
    id = "valuable", overrides = { filter = true },
    check = function(item)
        local db = M.db
        if not (db and db.keepValuable) then return nil end
        local worth = Worth(item)
        if worth and worth > 0 and worth >= db.valuableLimit then return "worth " .. ns.MoneyText(worth) end
    end,
})

-- A toggle with a money box after its label: the box saves on Enter or when it
-- loses focus, and shows the saved amount again if what was typed isn't money.
local function MoneyRow(parent, label, enabledKey, limitKey, tooltip)
    local S = ns.Style
    local row = S.Toggle(parent, label, function() return M.db[enabledKey] end,
        function(v) M.db[enabledKey] = v end, tooltip)
    local box = S.Input(parent, 90, 22, "")
    box:SetPoint("LEFT", row.label, "RIGHT", 8, 0)
    -- Above the toggle's row, so clicks reach the box and not the checkbox.
    box:SetFrameLevel(row:GetFrameLevel() + 2)
    local function Show() box:SetText(ns.MoneyPlain(M.db[limitKey])) end
    local function Save()
        local copper = ns.ParseMoney(box:GetText())
        if copper and copper > 0 then M.db[limitKey] = copper end
        Show()
        ns.Refresh()
    end
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- Escape cancels: put the saved amount back before focus goes (which saves).
    box:SetScript("OnEscapePressed", function(self) Show(); self:ClearFocus() end)
    box:HookScript("OnEditFocusLost", Save)
    S.Tooltip(box, "An amount such as 1g 50s, 20s or 75c. A plain number is silver.")
    Show()
    row.moneyBox, row.showMoney = box, Show
    return row
end

ns.RegisterOptionsSection({
    id = "value", title = "Vendor value", order = 35,
    build = function(parent, width)
        local S = ns.Style
        local rows = {
            MoneyRow(parent, "Leave grey items worth less than", "cheapGreys", "cheapLimit",
                "Greys below this vendor price (for the whole stack) stay on the corpse; the rest are looted."),
            MoneyRow(parent, "Always take items worth at least", "keepValuable", "valuableLimit",
                "Loots an item a quality or type filter would leave, when it sells for at least this much. "
                .. "The ignore list still wins."),
        }
        for i, r in ipairs(rows) do r:SetPoint("TOPLEFT", 0, -(i - 1) * 28) end
        parent.valueRows = rows
        local note = S.Note(parent, "Vendor prices come from the game; an item it hasn't loaded yet is looted.", width)
        note:SetPoint("TOPLEFT", 0, -#rows * 28 - 2)
        return #rows * 28 + 18
    end,
    refresh = function(parent)
        for _, r in ipairs(parent.valueRows or {}) do
            if not r.moneyBox:HasFocus() then r.showMoney() end
        end
    end,
})
