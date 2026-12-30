--------------------------------------------------------------------------------
-- LootGuru -- saved variables, profiles and modules
--
-- LootGuruDB = {
--     version  = 2,
--     point    = { ... },                       -- window position (UI/Window.lua), shared
--     global   = { [id] = { ... } },            -- per-account values a module keeps out of profiles
--     profiles = { [name] = { [id] = { ... } } },-- every module's settings, per profile
--     chars    = { ["Name - Realm"] = name },   -- the profile each character uses
-- }
--
-- A module declares itself with ns.NewModule(id, { defaults = {...}, global = {...} })
-- at file scope. On ADDON_LOADED its section of this character's profile is
-- filled from its defaults (missing keys only: a saved value always wins) and
-- becomes m.db; m.global is its account-wide section. Then OnInit runs, in .toc
-- order. Nothing runs before that, so file order only matters for registration.
--
-- Switching profile rebinds every m.db to the new profile's sections and calls
-- m:OnProfileChanged(). Modules read their settings through m.db on each use
-- (never a copy kept from before), so nothing else has to follow the switch.
-- A new character starts on "Default", which is what everyone had before
-- profiles existed (version 1 kept one shared set of settings).
--------------------------------------------------------------------------------

local _, ns = ...

local DB_VERSION = 2
local DEFAULT = "Default"
local modules, migrations = {}, {}
ns.modules = modules
ns.ready = false

-- Fill t from defaults where t has no value, recursing into tables. A default
-- table is copied, never shared, so writes to one module's settings can't leak
-- into the defaults.
local function Fill(t, defaults)
    for k, v in pairs(defaults) do
        if t[k] == nil then
            if type(v) == "table" then
                t[k] = Fill({}, v)
            else
                t[k] = v
            end
        elseif type(v) == "table" then
            -- A saved value that should be a table but isn't (hand-edited or
            -- damaged file) would break every use: start it again from defaults.
            t[k] = type(t[k]) == "table" and Fill(t[k], v) or Fill({}, v)
        end
    end
    return t
end
ns.FillDefaults = Fill

local function Copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = Copy(v) end
    return c
end
ns.DeepCopy = Copy

function ns.NewModule(id, def)
    local m = { id = id, defaults = def and def.defaults or {}, globalDefaults = def and def.global or {} }
    modules[#modules + 1] = m
    return m
end

-- fn(db) gets the raw LootGuruDB before defaults are filled, for saved values
-- that change shape between versions. Runs after Core's own move to profiles,
-- so it sees db.profiles.
function ns.RegisterMigration(fn)
    migrations[#migrations + 1] = fn
end

local function Table(t, k)
    if type(t[k]) ~= "table" then t[k] = {} end
    return t[k]
end

local function CharKey()
    local name = UnitName and UnitName("player") or "player"
    local realm = GetRealmName and GetRealmName() or ""
    return name .. " - " .. realm
end

-- Point every module at the current profile's sections.
local function Bind()
    local db = ns.db
    local profile = Table(db.profiles, db.chars[ns.charKey])
    for _, m in ipairs(modules) do
        m.db = Fill(Table(profile, m.id), m.defaults)
        m.global = Fill(Table(db.global, m.id), m.globalDefaults)
    end
end

local function Each(hook)
    for _, m in ipairs(modules) do
        if m[hook] then
            local ok, err = pcall(m[hook], m)
            if not ok then ns.Print("module " .. m.id .. ": " .. tostring(err)) end
        end
    end
end

local function Resolve()
    local db = type(LootGuruDB) == "table" and LootGuruDB or {}
    LootGuruDB = db
    -- Version 1 had one set of settings in db.modules: it becomes the
    -- "Default" profile, which every character starts on.
    if type(db.modules) == "table" then
        Table(db, "profiles")[DEFAULT] = Table(db, "profiles")[DEFAULT] or db.modules
        db.modules = nil
    end
    Table(db, "profiles"); Table(db, "global"); Table(db, "chars")
    for _, fn in ipairs(migrations) do fn(db) end
    db.version = DB_VERSION
    ns.db = db
    ns.charKey = CharKey()
    if type(db.chars[ns.charKey]) ~= "string" then db.chars[ns.charKey] = DEFAULT end
    Bind()
    ns.ready = true
    -- OnInit after every section exists: a module may read another's settings
    -- through a Core stub during its own init.
    for _, m in ipairs(modules) do
        if m.OnInit then
            local ok, err = pcall(m.OnInit, m)
            if not ok then ns.Print("module " .. m.id .. " failed to start: " .. tostring(err)) end
        end
    end
end

--------------------------------------------------------------------------------
-- Profiles

function ns.CurrentProfile()
    return ns.db and ns.db.chars[ns.charKey] or DEFAULT
end

-- Every profile name, sorted, with the current one always there.
function ns.ProfileNames()
    local names = {}
    if not ns.db then return names end
    ns.db.profiles[ns.CurrentProfile()] = ns.db.profiles[ns.CurrentProfile()] or {}
    for name in pairs(ns.db.profiles) do names[#names + 1] = name end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
end

-- The characters ("Name - Realm") using a profile, sorted.
-- The saved name of an existing profile, matched with case ignored.
function ns.FindProfile(name)
    name = strtrim(name or ""):lower()
    for p in pairs(ns.db and ns.db.profiles or {}) do
        if p:lower() == name then return p end
    end
end

function ns.IsDefaultProfile(name) return name == DEFAULT end

function ns.ProfileUsers(name)
    local users = {}
    for char, p in pairs(ns.db and ns.db.chars or {}) do
        if p == name then users[#users + 1] = char end
    end
    table.sort(users)
    return users
end

local function Switched(msg)
    Bind()
    Each("OnProfileChanged")
    if msg then ns.Print(msg) end
    ns.Refresh()
end

local function ValidName(name)
    name = strtrim(name or "")
    return name ~= "" and name or nil
end

-- Use a profile on this character; a name that doesn't exist yet starts from
-- the defaults.
function ns.SetProfile(name)
    name = ValidName(name)
    if not (ns.db and name) then return false end
    ns.db.profiles[name] = ns.db.profiles[name] or {}
    ns.db.chars[ns.charKey] = name
    Switched("now using profile '" .. name .. "'")
    return true
end

-- Make a profile (a copy of the current one when copyCurrent) and use it.
function ns.NewProfile(name, copyCurrent)
    name = ValidName(name)
    if not (ns.db and name) then return false end
    if ns.db.profiles[name] then
        ns.Print("there is already a profile called '" .. name .. "'")
        return false
    end
    ns.db.profiles[name] = copyCurrent and Copy(ns.db.profiles[ns.CurrentProfile()]) or {}
    return ns.SetProfile(name)
end

-- Replace the current profile's settings with a copy of another's.
function ns.CopyProfile(from)
    if not (ns.db and from and ns.db.profiles[from]) or from == ns.CurrentProfile() then return false end
    ns.db.profiles[ns.CurrentProfile()] = Copy(ns.db.profiles[from])
    Switched("copied '" .. from .. "' into '" .. ns.CurrentProfile() .. "'")
    return true
end

-- Delete a profile this character isn't using. Characters that were on it go
-- back to "Default", which itself can't be deleted: it's where everyone lands.
function ns.DeleteProfile(name)
    if not (ns.db and name and ns.db.profiles[name]) or name == ns.CurrentProfile() or name == DEFAULT then
        return false
    end
    ns.db.profiles[name] = nil
    for char, p in pairs(ns.db.chars) do
        if p == name then ns.db.chars[char] = DEFAULT end
    end
    ns.db.profiles[DEFAULT] = ns.db.profiles[DEFAULT] or {}
    ns.Print("deleted profile '" .. name .. "'")
    ns.Refresh()
    return true
end

-- Back to the defaults, ignore list included.
function ns.ResetProfile()
    if not ns.db then return false end
    ns.db.profiles[ns.CurrentProfile()] = {}
    Switched("profile '" .. ns.CurrentProfile() .. "' reset to the defaults")
    return true
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == ns.ADDON then
        self:UnregisterEvent("ADDON_LOADED")
        Resolve()
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        Each("OnLogin")
    end
end)
