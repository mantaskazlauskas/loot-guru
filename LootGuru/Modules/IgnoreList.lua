--------------------------------------------------------------------------------
-- LootGuru -- the ignore list
--
-- Items the player never wants looted, kept per profile in
-- LootGuruDB.profiles[<profile>].ignore.entries:
--   ["id:<itemID>"]  = { id = 12345, name = "Item Name" }   -- the usual kind
--   ["name:<lower>"] = { name = "Item Name" }                -- by name only
-- A name entry is for an item the client knows nothing about yet (typed into
-- the search box): GetItemInfo only resolves names of cached items. It matches
-- the loot slot's name, case ignored. Once the item is seen it could be turned
-- into an id entry, but the name keeps working, so it's left as typed.
--
-- An entry can carry keep = N: "loot it until I have N, then leave it". The
-- count is what the character owns (bags, bank and reagent bank, ns.ItemCount),
-- checked when the loot window opens, so a stack that takes you past N is still
-- looted. Without keep the item is always left.
--
-- The list is a "list" rule (Core/Rules.lua): filters' exemptions such as the
-- BoE guard don't apply to it, because the player chose these items by hand.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("ignore", { defaults = { entries = {} } })

local function NameKey(name) return "name:" .. strtrim(name):lower() end
local function IDKey(id) return "id:" .. id end

function ns.IsOnIgnoreList(item)
    if not M.db or not item then return false end
    local e = M.db.entries
    if item.id and e[IDKey(item.id)] then return IDKey(item.id) end
    if item.name and e[NameKey(item.name)] then return NameKey(item.name) end
    return false
end

function ns.IgnoreEntries()
    local list = {}
    if not M.db then return list end
    for key, e in pairs(M.db.entries) do
        local info = e.id and ns.ItemInfo(e.id) or {}
        list[#list + 1] = {
            key = key, id = e.id, name = info.name or e.name or ("item:" .. tostring(e.id)),
            link = info.link, icon = info.icon, quality = info.quality, byName = e.id == nil, keep = e.keep,
        }
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

local function KeepText(n) return "keeping up to " .. n .. ", then leaving the rest" end

local function Store(info, keep)
    M.db.entries[IDKey(info.id)] = { id = info.id, name = info.name, keep = keep }
    ns.Print((keep and KeepText(keep) .. ": " or "ignoring ") .. (info.link or info.name or ("item " .. info.id)))
    ns.Refresh()
end

-- Put an item id on the list, with an optional keep cap. The item's data is
-- loaded first (so the BoE check and the list show its name), then
-- ns.ConfirmIgnore may ask the player.
function ns.AddIgnore(id, keep)
    id = tonumber(id)
    if not id or not M.db then return false end
    if M.db.entries[IDKey(id)] then
        ns.Print("already on the ignore list")
        return false
    end
    ns.LoadItem(id, function(info)
        if not info then
            ns.Print("no item with id " .. id)
            return
        end
        ns.ConfirmIgnore(info, function() Store(info, keep) end)
    end)
    return true
end

local function AddName(name, keep)
    local key = NameKey(name)
    if M.db.entries[key] then
        ns.Print("already on the ignore list")
        return false
    end
    M.db.entries[key] = { name = strtrim(name), keep = keep }
    ns.Print((keep and KeepText(keep) .. ": items named '" or "ignoring items named '") .. strtrim(name) .. "'")
    ns.Refresh()
    return true
end

-- What the player typed: an item link, an item id, or a name. A name the client
-- has cached becomes an id entry; any other name is kept as a name entry.
function ns.AddIgnoreText(text)
    text = strtrim(text or "")
    if text == "" or not M.db then return false end
    local id = ns.ItemIDFromText(text)
    if id then return ns.AddIgnore(id) end
    return AddName(text)
end

function ns.RemoveIgnore(key)
    if not M.db or not M.db.entries[key] then return false end
    local e = M.db.entries[key]
    M.db.entries[key] = nil
    ns.Print("no longer ignoring " .. (e.name or key))
    ns.Refresh()
    return true
end

-- The entry a typed link, id or name refers to.
local function KeyFor(text)
    text = strtrim(text or "")
    local id = ns.ItemIDFromText(text)
    if id and M.db.entries[IDKey(id)] then return IDKey(id) end
    if M.db.entries[NameKey(text)] then return NameKey(text) end
    for key, e in pairs(M.db.entries) do
        if e.name and e.name:lower() == text:lower() then return key end
    end
end

-- Set or clear (n = nil) an entry's keep cap.
function ns.SetIgnoreKeep(key, n)
    local e = M.db and M.db.entries[key]
    if not e then return false end
    n = tonumber(n)
    e.keep = (n and n >= 1) and math.floor(n) or nil
    ns.Print((e.keep and KeepText(e.keep) .. ": " or "always leaving ") .. (e.name or key))
    ns.Refresh()
    return true
end

ns.RegisterRule({
    id = "ignore", kind = "list",
    check = function(item)
        local key = ns.IsOnIgnoreList(item)
        if not key then return nil end
        local keep = M.db.entries[key].keep
        if not keep then return "ignore list" end
        -- A name entry for an item the slot can't name an id for can't be counted:
        -- loot it, the cheaper mistake.
        local have = item.id and ns.ItemCount(item.id) or 0
        if have >= keep then return ("have %d, keeping %d"):format(have, keep) end
    end,
})

-- Under its cap, a capped item is wanted: a filter (Trade Goods, whites) mustn't
-- leave it either. Quiet, or every loot of it would print a "kept" line.
ns.RegisterExemption({
    id = "keepCap", overrides = { filter = true }, quiet = true,
    check = function(item)
        local key = ns.IsOnIgnoreList(item)
        local keep = key and M.db.entries[key].keep
        if keep and item.id and ns.ItemCount(item.id) < keep then return "under its keep cap" end
    end,
})

ns.RegisterCommand("add", { args = "<item link, id or name>", help = "put an item on the ignore list",
    fn = function(rest)
        if not ns.AddIgnoreText(rest) and strtrim(rest) == "" then ns.Print("usage: /lg add <item link, id or name>") end
    end })
ns.RegisterCommand("remove", { args = "<item link, id or name>", help = "take an item off the ignore list",
    fn = function(rest)
        local key = KeyFor(rest)
        if not (key and ns.RemoveIgnore(key)) then ns.Print("'" .. strtrim(rest) .. "' isn't on the ignore list") end
    end })
-- "/lg keep Linen Cloth 200": the count is the last word; 0 or none takes the cap off.
ns.RegisterCommand("keep", { args = "<item link, id or name> <count>",
    help = "loot an item until you have <count>, then leave it (0 takes the cap off)",
    fn = function(rest)
        local text, n = strtrim(rest or ""):match("^(.-)%s+(%d+)$")
        if not text or text == "" then return ns.Print("usage: /lg keep <item link, id or name> <count>") end
        n = tonumber(n)
        local key = KeyFor(text)
        if key then return ns.SetIgnoreKeep(key, n > 0 and n or nil) end
        if n == 0 then return ns.Print("'" .. text .. "' isn't on the ignore list") end
        local id = ns.ItemIDFromText(text)
        if id then return ns.AddIgnore(id, n) end
        -- A name the game doesn't know: a name entry with the cap.
        AddName(text, n)
    end })

ns.RegisterCommand("list", { help = "print the ignore list", fn = function()
    local list = ns.IgnoreEntries()
    if #list == 0 then return ns.Print("the ignore list is empty") end
    ns.Print(#list .. " ignored:")
    for _, e in ipairs(list) do
        DEFAULT_CHAT_FRAME:AddMessage("  " .. (e.link or e.name) .. (e.byName and " (by name)" or "")
            .. (e.keep and (" (keep " .. e.keep .. ")") or ""))
    end
end })
