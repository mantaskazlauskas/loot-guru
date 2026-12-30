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
            link = info.link, icon = info.icon, quality = info.quality, byName = e.id == nil,
        }
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

local function Store(info)
    M.db.entries[IDKey(info.id)] = { id = info.id, name = info.name }
    ns.Print("ignoring " .. (info.link or info.name or ("item " .. info.id)))
    ns.Refresh()
end

-- Put an item id on the list. The item's data is loaded first (so the BoE
-- check and the list show its name), then ns.ConfirmIgnore may ask the player.
function ns.AddIgnore(id)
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
        ns.ConfirmIgnore(info, function() Store(info) end)
    end)
    return true
end

local function AddName(name)
    local key = NameKey(name)
    if M.db.entries[key] then
        ns.Print("already on the ignore list")
        return false
    end
    M.db.entries[key] = { name = strtrim(name) }
    ns.Print("ignoring items named '" .. strtrim(name) .. "'")
    ns.Refresh()
    return true
end

-- What the player typed: an item link, an item id, or a name. A name the client
-- has cached becomes an id entry; any other name is kept as a name entry.
function ns.AddIgnoreText(text)
    text = strtrim(text or "")
    if text == "" or not M.db then return false end
    local id = ns.ItemIDFromLink(text) or tonumber(text) or ns.ItemIDByName(text)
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
    local id = ns.ItemIDFromLink(text) or tonumber(text) or ns.ItemIDByName(text)
    if id and M.db.entries[IDKey(id)] then return IDKey(id) end
    if M.db.entries[NameKey(text)] then return NameKey(text) end
    for key, e in pairs(M.db.entries) do
        if e.name and e.name:lower() == text:lower() then return key end
    end
end

ns.RegisterRule({
    id = "ignore", kind = "list",
    check = function(item) return ns.IsOnIgnoreList(item) and "ignore list" or nil end,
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
ns.RegisterCommand("list", { help = "print the ignore list", fn = function()
    local list = ns.IgnoreEntries()
    if #list == 0 then return ns.Print("the ignore list is empty") end
    ns.Print(#list .. " ignored:")
    for _, e in ipairs(list) do
        DEFAULT_CHAT_FRAME:AddMessage("  " .. (e.link or e.name) .. (e.byName and " (by name)" or ""))
    end
end })
