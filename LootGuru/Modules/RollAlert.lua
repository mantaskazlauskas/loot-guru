--------------------------------------------------------------------------------
-- LootGuru -- on-screen alert for auto rolls
--
-- When auto roll Needs an item from the roll list, the item's icon and name pop
-- up beside the middle of the screen, fade away after a few seconds, and a
-- sound plays, so the player knows it dropped without watching the roll frames.
-- Optionally the same for Greed on items from the roll list.
--
-- AutoGreed tells us through ns.OnAutoRoll (stub in Core/Namespace.lua), so
-- either file can be removed without the other breaking.
--
-- Decisions (docs/auto-greed.md, "Roll alert"):
--   * Need only by default: it's the roll the player cares about winning. The
--     broad Greed rules (armor types, instances) never alert: they fire on
--     almost every drop and would turn the alert into noise.
--   * Off centre (to the right of and above the middle) so it doesn't cover the
--     character or the boss; the player can drag it anywhere ("Move").
--   * Click-through while showing: it must never eat a click meant for the
--     world or the roll frame. Only the "Move" preview takes the mouse.
--   * The fade is an OnUpdate alpha ramp, not an animation group: it works the
--     same on every client (Retail and the Classic/Forever builds) and in the
--     test harness.
--   * Sounds are sound kit ids that exist on every client, played on the
--     Master channel so they're heard with game sound effects turned down.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("rollAlert", { defaults = {
    enabled = true,
    onNeed = true,        -- a Need from the roll list
    onGreed = false,      -- a Greed from the roll list (never the broad rules)
    popup = true,
    sound = true,
    soundKit = 8959,      -- one of SOUNDS below
    duration = 5,         -- seconds fully shown before the fade
    x = 260, y = 140,     -- offset of the alert's centre from the screen centre
} })

-- Sound kit ids present on Retail and the Classic/Forever clients (the
-- SOUNDKIT table's names differ between them, so the ids are used directly).
local SOUNDS = {
    { 8959, "Raid warning" },
    { 8960, "Ready check" },
    { 12889, "Alarm clock" },
    { 888, "Level up" },
}
local DURATIONS = { 3, 5, 8, 12 }
local MAX_SHOWN = 4      -- more at once push the oldest out
local FADE_IN, FADE_OUT = 0.2, 1.0
local W, H, GAP = 260, 48, 6
local WORD = { need = "Auto Need", greed = "Auto Greed", pass = "Auto Pass" }

local active = {}        -- alert frames on screen, newest first
local pool = {}          -- hidden ones to reuse
local mover              -- the draggable preview while moving
ns.rollAlerts = active   -- for the tests
function ns.RollAlertPreview() return mover end   -- for the tests

local function SoundName(id)
    for _, s in ipairs(SOUNDS) do if s[1] == id then return s[2] end end
    return "sound " .. tostring(id)
end

local function PlayAlertSound(id)
    if PlaySound then PlaySound(id or M.db.soundKit, "Master") end
end

-- Newest at the saved position, older ones stacked below it.
local function Layout()
    for i, f in ipairs(active) do
        f:ClearAllPoints()
        f:SetPoint("CENTER", UIParent, "CENTER", M.db.x, M.db.y - (i - 1) * (H + GAP))
    end
end

local function Release(f)
    f:Hide()
    f:SetScript("OnUpdate", nil)
    for i, a in ipairs(active) do
        if a == f then table.remove(active, i) break end
    end
    pool[#pool + 1] = f
    Layout()
end

-- Alpha over the alert's life: fade in, hold, fade out, then gone.
local function OnUpdate(f, elapsed)
    f.age = f.age + elapsed
    local hold = f.hold
    if f.age < FADE_IN then
        f:SetAlpha(f.age / FADE_IN)
    elseif f.age < FADE_IN + hold then
        f:SetAlpha(1)
    elseif f.age < FADE_IN + hold + FADE_OUT then
        f:SetAlpha(1 - (f.age - FADE_IN - hold) / FADE_OUT)
    else
        Release(f)
    end
end

local function NewFrame()
    local S = ns.Style
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetSize(W, H)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    S.Backdrop(f, S.C.bg)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(H - 8, H - 8)
    f.icon:SetPoint("LEFT", 4, 0)
    f.title = S.Font(f, 11, S.C.accent)
    f.title:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -3)
    f.name = S.Font(f, 13, S.C.text)
    f.name:SetPoint("BOTTOMLEFT", f.icon, "BOTTOMRIGHT", 8, 3)
    f.name:SetPoint("RIGHT", -8, 0)
    if f.name.SetWordWrap then f.name:SetWordWrap(false) end
    return f
end

local function Fill(f, info)
    f.icon:SetTexture(info.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    -- A Need entry the game wouldn't let us Need was greeded: say so.
    f.title:SetText(info.want == "need" and info.roll == "greed" and "Auto Greed (can't Need)"
        or WORD[info.roll] or "LootGuru")
    f.name:SetText(info.name or info.link or "an item")
    if info.quality then
        local r, g, b = ns.QualityColor(info.quality)
        f.name:SetTextColor(r, g, b)
        f:SetBackdropBorderColor(r, g, b, 1)
    else
        f.name:SetTextColor(unpack(ns.Style.C.text))
        f:SetBackdropBorderColor(unpack(ns.Style.C.border))
    end
end

-- Put one alert on screen. info = { icon, name, link, quality, roll }
local function ShowAlert(info)
    local f = table.remove(pool) or NewFrame()
    Fill(f, info)
    f.age, f.hold = 0, M.db.duration
    f:SetAlpha(0)
    table.insert(active, 1, f)
    while #active > MAX_SHOWN do Release(active[#active]) end
    Layout()
    f:SetScript("OnUpdate", OnUpdate)
    f:Show()
end

local function Alert(info)
    local db = M.db
    if not db then return end
    if db.popup then ShowAlert(info) end
    if db.sound then PlayAlertSound() end
end

-- AutoGreed calls this after every roll it made.
-- info = { icon, name, link, quality, roll = the roll made, want = the roll
-- list's roll or nil }. Goes by want: a Need entry that had to be greeded
-- is still the item the player wanted to hear about.
function ns.OnAutoRoll(info)
    local db = M.db
    if not (db and db.enabled and info and info.want) then return end
    if (info.want == "need" and db.onNeed) or (info.want == "greed" and db.onGreed) then Alert(info) end
end

-- What Test and the Move preview show: a Need item from the roll list, so the
-- player sees the real look, else a stand-in epic. One the client has loaded
-- (it has an icon) wins over one kept by name or not cached yet.
local EXAMPLE = { icon = "Interface\\Icons\\INV_Misc_Rune_01", name = "Example item", quality = 4 }
local function Sample()
    local pick
    for _, e in ipairs(ns.GreedItems()) do
        if e.roll == "need" and (e.icon or not pick) then
            pick = e
            if e.icon then break end
        end
    end
    pick = pick or EXAMPLE
    return { icon = pick.icon or EXAMPLE.icon, name = pick.name, link = pick.link,
        quality = pick.quality or EXAMPLE.quality, roll = "need", want = "need" }
end

local function Test() Alert(Sample()) end

--------------------------------------------------------------------------------
-- Moving: a draggable preview at the saved spot; where it's dropped becomes
-- the new position (as an offset from the screen centre, so it survives a UI
-- scale or resolution change).

local function StopMoving()
    if not mover then return end
    mover:Hide()
    ns.Print("roll alert position saved")
end

local function StartMoving()
    if not mover then
        local S = ns.Style
        mover = NewFrame()
        mover:EnableMouse(true)
        mover:SetMovable(true)
        mover:SetClampedToScreen(true)   -- a spot off screen would hide every alert
        mover:RegisterForDrag("LeftButton")
        mover:SetScript("OnDragStart", mover.StartMoving)
        mover:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local cx, cy = self:GetCenter()
            local ux, uy = UIParent:GetCenter()
            if cx and ux then
                M.db.x, M.db.y = math.floor(cx - ux + 0.5), math.floor(cy - uy + 0.5)
                Layout()   -- alerts already showing follow
            end
        end)
        mover:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then StopMoving() end end)
        mover.hint = S.Font(mover, 10, S.C.muted)
        mover.hint:SetPoint("TOP", mover, "BOTTOM", 0, -4)
        mover.hint:SetText("Drag to move. Right-click (or Move again) when done.")
    end
    Fill(mover, Sample())
    mover:SetAlpha(1)
    mover:ClearAllPoints()
    mover:SetPoint("CENTER", UIParent, "CENTER", M.db.x, M.db.y)
    mover:Show()
end

local function ResetPosition()
    M.db.x, M.db.y = M.defaults.x, M.defaults.y
    if mover and mover:IsShown() then StartMoving() end
    Layout()
    ns.Print("roll alert back at its default position")
end

-- The next value after `current` in a list, wrapping round.
local function NextOf(list, current, key)
    for i, v in ipairs(list) do
        if (key and v[key] or v) == current then
            local n = list[i % #list + 1]
            return key and n[key] or n
        end
    end
    return key and list[1][key] or list[1]
end

--------------------------------------------------------------------------------

ns.RegisterOptionsSection({
    id = "rollAlert", title = "Roll alert", order = 35,
    build = function(parent)
        local S = ns.Style
        local db = function() return M.db end
        local toggles = {
            S.Toggle(parent, "Alert when auto roll makes a roll from your roll list",
                function() return db().enabled end, function(v) db().enabled = v end,
                "The item's icon and name pop up beside the middle of the screen and fade away, with a sound."),
            S.Toggle(parent, "On Need", function() return db().onNeed end, function(v) db().onNeed = v end),
            S.Toggle(parent, "On Greed (roll list items only)", function() return db().onGreed end,
                function(v) db().onGreed = v end,
                "Only items you put on the roll list as Greed; the armor, weapon and instance rules never alert."),
            S.Toggle(parent, "Show the icon on screen", function() return db().popup end,
                function(v) db().popup = v end),
            S.Toggle(parent, "Play a sound", function() return db().sound end, function(v) db().sound = v end),
        }
        local y = 0
        for _, t in ipairs(toggles) do
            t:SetPoint("TOPLEFT", 0, y)
            y = y - 24
        end

        local sound = S.Button(parent, "", 170, 22)
        local function SoundLabel() sound:SetLabel("Sound: " .. SoundName(db().soundKit)) end
        sound:SetScript("OnClick", function()
            db().soundKit = NextOf(SOUNDS, db().soundKit, 1)
            SoundLabel()
            PlayAlertSound()
        end)
        S.Tooltip(sound, "Click for the next sound; it plays so you can hear it.")
        local duration = S.Button(parent, "", 120, 22)
        local function DurationLabel() duration:SetLabel(("Shown: %d s"):format(db().duration)) end
        duration:SetScript("OnClick", function()
            db().duration = NextOf(DURATIONS, db().duration)
            DurationLabel()
        end)
        sound:SetPoint("TOPLEFT", 0, y - 4)
        duration:SetPoint("LEFT", sound, "RIGHT", 8, 0)

        local test = S.Button(parent, "Test", 70, 22)
        test:SetScript("OnClick", Test)
        local move = S.Button(parent, "Move", 70, 22)
        move:SetScript("OnClick", function()
            if mover and mover:IsShown() then StopMoving() else StartMoving() end
        end)
        local reset = S.Button(parent, "Reset position", 120, 22)
        reset:SetScript("OnClick", ResetPosition)
        test:SetPoint("TOPLEFT", 0, y - 32)
        move:SetPoint("LEFT", test, "RIGHT", 8, 0)
        reset:SetPoint("LEFT", move, "RIGHT", 8, 0)

        parent.rollAlertLabels = function() SoundLabel(); DurationLabel() end
        parent.rollAlertLabels()
        return -(y - 32 - 22)
    end,
    -- A profile switch changes the sound and duration under the buttons.
    refresh = function(parent) if parent.rollAlertLabels then parent.rollAlertLabels() end end,
})

ns.RegisterCommand("alert", { args = "[test | move | reset]",
    help = "roll alert: show a test alert, drag it somewhere else, or put it back",
    fn = function(rest)
        local word = strtrim(rest or ""):lower()
        if word == "test" then return Test() end
        if word == "move" then return StartMoving() end
        if word == "reset" then return ResetPosition() end
        local db = M.db
        ns.Print(("roll alert is %s: Need %s, Greed %s, icon %s, sound %s (%s), %d s"):format(
            db.enabled and "on" or "off", db.onNeed and "on" or "off", db.onGreed and "on" or "off",
            db.popup and "on" or "off", db.sound and "on" or "off", SoundName(db.soundKit), db.duration))
    end })
