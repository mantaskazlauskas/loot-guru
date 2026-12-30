--------------------------------------------------------------------------------
-- LootGuru -- item and bag API wrappers
--
-- The only file that calls the client's item and container functions. Modern
-- clients (Retail, Forever 1.60, the Classic clients) have C_Item / C_Container;
-- older builds have the global functions. Each wrapper takes whichever exists,
-- so the rest of the addon is the same on every client the .toc lists.
--
-- Item data the client hasn't cached comes back empty from GetItemInfo.
-- ns.LoadItem(id, fn) asks for it and calls fn once GET_ITEM_INFO_RECEIVED
-- says it's there (or at once when it already is).
--------------------------------------------------------------------------------

local _, ns = ...

local C_Item, C_Container = C_Item, C_Container

local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GetInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local GetClassInfo = (C_Item and C_Item.GetItemClassInfo) or GetItemClassInfo
local GetSubClassInfo = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
local RequestLoad = C_Item and C_Item.RequestLoadItemDataByID

-- Bind types as GetItemInfo returns them (Enum.ItemBind).
ns.BIND_ON_PICKUP, ns.BIND_ON_EQUIP = 1, 2
-- Retail's "Warbound until equipped" (ToBnetAccountUntilEquipped) is free to
-- trade until worn, like BoE; Forever's enum stops before it.
local BIND_WARBOUND_UNTIL_EQUIPPED = 9

-- Unbound until equipped: the items the BoE guard looks after.
function ns.IsBindOnEquip(bindType)
    return bindType == ns.BIND_ON_EQUIP or bindType == BIND_WARBOUND_UNTIL_EQUIPPED
end
-- Item class IDs (Enum.ItemClass); stable across every client.
ns.CLASS_QUEST = 12

function ns.ItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)"))
end

-- What's known about an item now: { id, name, link, quality, icon, classID,
-- subclassID, equipLoc, bindType, sellPrice, loaded }. sellPrice is the vendor
-- price of one, in copper (0 for items vendors won't buy). classID/subclassID/icon come from the instant
-- lookup and are there even for an uncached item; loaded says whether the
-- rest (name, quality, bind type) is.
function ns.ItemInfo(item)
    local id = type(item) == "number" and item or ns.ItemIDFromLink(item)
    if not id then return nil end
    local info = { id = id }
    if GetInstant then
        local _, _, _, equipLoc, icon, classID, subclassID = GetInstant(id)
        info.icon, info.classID, info.subclassID, info.equipLoc = icon, classID, subclassID, equipLoc
    end
    local name, link, quality, _, _, typeText, subTypeText, _, _, icon, sellPrice, classID, subclassID, bindType = GetInfo(id)
    if name then
        info.name, info.link, info.quality, info.bindType, info.loaded = name, link, quality, bindType, true
        info.typeText, info.subTypeText = typeText, subTypeText  -- localized, e.g. "Armor", "Plate"
        info.sellPrice = sellPrice
        info.icon = info.icon or icon
        info.classID = info.classID or classID
        info.subclassID = info.subclassID or subclassID
    end
    if type(item) == "string" and item:find("|H") then info.link = item end
    return info
end

-- The item id for a name, if the client has that item cached (GetItemInfo
-- takes names only for cached items).
function ns.ItemIDByName(name)
    local _, link = GetInfo(name)
    return ns.ItemIDFromLink(link)
end

-- The item a player typed into a box or command: a link, an id, or the name of
-- a cached item. nil for a name the client doesn't know yet.
function ns.ItemIDFromText(text)
    text = strtrim(text or "")
    return ns.ItemIDFromLink(text) or tonumber(text) or ns.ItemIDByName(text)
end

local waiting = {}
function ns.LoadItem(id, fn)
    local info = ns.ItemInfo(id)
    if info and info.loaded then return fn(info) end
    -- Not even in the client's item database (the instant lookup knows every
    -- real item): no item, and no server answer to wait for.
    if GetInstant and not GetInstant(id) then return fn(nil) end
    waiting[id] = waiting[id] or {}
    table.insert(waiting[id], fn)
    if RequestLoad then RequestLoad(id) end
end
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(id, success)
    local fns = waiting[id]
    if not fns then return end
    waiting[id] = nil
    local info = ns.ItemInfo(id)
    -- Only a loaded item counts: a nil success with nothing loaded would
    -- otherwise hand out an item with no name.
    local ok = success ~= false and info and info.loaded
    for _, fn in ipairs(fns) do fn(ok and info or nil) end
end)

function ns.ItemClassName(classID)
    return GetClassInfo and GetClassInfo(classID)
end
function ns.ItemSubClassName(classID, subclassID)
    return GetSubClassInfo and GetSubClassInfo(classID, subclassID)
end

-- Backpack plus the four bag slots; the reagent bag (5) where the client has one.
local LAST_BAG = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)

local function NumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) end
    return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end
local function SlotLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then return C_Container.GetContainerItemLink(bag, slot) end
    return GetContainerItemLink and GetContainerItemLink(bag, slot)
end
local function SlotCount(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local i = C_Container.GetContainerItemInfo(bag, slot)
        return i and i.stackCount or 1
    end
    if GetContainerItemInfo then
        local _, count = GetContainerItemInfo(bag, slot)
        return count or 1
    end
    return 1
end

-- The distinct items in the bags, one entry per item id with its total count,
-- sorted by name: { id, link, name, quality, icon, count }.
function ns.BagItems()
    local byID, list = {}, {}
    for bag = 0, LAST_BAG do
        for slot = 1, NumSlots(bag) or 0 do
            local link = SlotLink(bag, slot)
            local id = ns.ItemIDFromLink(link)
            if id then
                local e = byID[id]
                if not e then
                    local info = ns.ItemInfo(link) or {}
                    e = { id = id, link = link, count = 0, icon = info.icon, quality = info.quality,
                          name = info.name or (link and link:match("%[(.-)%]")) or ("item:" .. id) }
                    byID[id] = e
                    list[#list + 1] = e
                end
                e.count = e.count + SlotCount(bag, slot)
            end
        end
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

local GetCount = (C_Item and C_Item.GetItemCount) or GetItemCount

-- How many of an item the character owns: bags plus bank and reagent bank. The
-- client remembers the bank's contents, so this works away from the bank too.
-- The account (warband) bank isn't counted: it's shared, and a cap is per character.
function ns.ItemCount(id)
    if not (id and GetCount) then return 0 end
    return GetCount(id, true, false, true) or 0
end

local CoinText = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString

-- Copper as plain text, "1g 20s": what a player can type back into a box.
function ns.MoneyPlain(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

-- What a player typed as money -> copper: "1g 20s 5c", "50s", or a plain
-- number, read as silver (the usual size of a loot threshold). nil when
-- nothing in it is money.
function ns.ParseMoney(text)
    text = strtrim(text or ""):lower()
    if text == "" then return nil end
    if text:match("^%d+$") then return tonumber(text) * 100 end
    -- Every character must belong to an amount: "1.5g" or "abc5s" is refused
    -- rather than read as 5g, so the box puts the old value back.
    if text:gsub("%d+%s*[gsc]", ""):gsub("%s", "") ~= "" then return nil end
    local copper = 0
    for n, unit in text:gmatch("(%d+)%s*([gsc])") do
        copper = copper + tonumber(n) * (unit == "g" and 10000 or unit == "s" and 100 or 1)
    end
    return copper
end

-- Copper as the game shows money (gold, silver and copper icons), plain text
-- on a client without the helper.
function ns.MoneyText(copper)
    copper = math.floor(tonumber(copper) or 0)
    if CoinText then return CoinText(copper) end
    return ns.MoneyPlain(copper)
end

-- r, g, b for an item quality, from the client's own colours.
function ns.QualityColor(quality)
    local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c then return c.r, c.g, c.b end
    return 0.93, 0.94, 0.96
end
