--------------------------------------------------------------------------------
-- LootGuru -- namespace, chat output and cross-file stubs
--
-- Every function one file calls in another is declared here first with a safe
-- default, and the providing file replaces it. A caller can then call it
-- unconditionally, and removing the providing file from the .toc leaves the
-- caller running (with the default). Add a stub here whenever a new
-- cross-file entry point appears.
--------------------------------------------------------------------------------

local ADDON, ns = ...
ns.ADDON = ADDON
ns.TITLE = "LootGuru"
-- "## Version:" from the .toc, so the window can't show a stale number.
-- C_AddOns on current clients (both API exports), the old global elsewhere.
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = GetMeta and GetMeta(ADDON, "Version") or nil

local PREFIX = "|cff40b3f2LootGuru|r: "

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg))
end

local function noop() end

-- Window (UI/Window.lua)
ns.ToggleWindow = ns.ToggleWindow or noop
ns.ShowTab = ns.ShowTab or noop
ns.Refresh = ns.Refresh or noop
ns.RegisterTab = ns.RegisterTab or noop
ns.RegisterOptionsSection = ns.RegisterOptionsSection or noop

-- Ignore list (Modules/IgnoreList.lua). Entries: { key, id?, name, link?, icon? }
ns.IgnoreEntries = ns.IgnoreEntries or function() return {} end
ns.IsOnIgnoreList = ns.IsOnIgnoreList or function() return false end
ns.AddIgnore = ns.AddIgnore or function() return false end
ns.AddIgnoreText = ns.AddIgnoreText or function() return false end
ns.RemoveIgnore = ns.RemoveIgnore or function() return false end

-- Asked before an item goes on the ignore list; calls proceed() to go ahead.
-- BoeGuard replaces it with a confirmation for Bind on Equip items.
ns.ConfirmIgnore = ns.ConfirmIgnore or function(_, proceed) proceed() end

-- Auto greed (Modules/AutoGreed.lua), drawn by UI/GreedTab.lua.
ns.GreedToggles = ns.GreedToggles or function() return {}, {} end
ns.GetGreed = ns.GetGreed or noop
ns.SetGreed = ns.SetGreed or noop
ns.GreedInstances = ns.GreedInstances or function() return {} end
ns.AddGreedInstance = ns.AddGreedInstance or function() return false end
ns.RemoveGreedInstance = ns.RemoveGreedInstance or function() return false end
ns.GreedItems = ns.GreedItems or function() return {} end
ns.AddGreedItem = ns.AddGreedItem or function() return false end
ns.SetGreedItemRoll = ns.SetGreedItemRoll or function() return false end
ns.RollChoices = ns.RollChoices or function() return {} end
ns.RemoveGreedItem = ns.RemoveGreedItem or function() return false end
ns.CurrentInstance = ns.CurrentInstance or noop
-- After every roll auto roll made: { icon, name, link, quality, roll =
-- "need" | "greed" | "pass" (made), want = the roll list's roll, or nil for a
-- broad rule }. Modules/RollAlert.lua shows and sounds it.
ns.OnAutoRoll = ns.OnAutoRoll or noop

-- Called for each item an exemption kept: (item, filter reason, exemption
-- reason, exemption id). The looter has printed it; BoeGuard adds its alert.
ns.OnKept = ns.OnKept or noop

-- The loot log (Modules/LootLog.lua; entry fields are listed at its top and in
-- docs/saved-variables.md). LogLoot also takes src (a GUID, not stored).
ns.LogLoot = ns.LogLoot or noop
ns.LootLogEntries = ns.LootLogEntries or function() return {} end
ns.LootLogSession = ns.LootLogSession or function()
    return { copper = 0, looted = 0, left = 0, greeded = 0, won = 0, vendor = 0, ah = 0 }
end
ns.ClearLootLog = ns.ClearLootLog or noop
-- The open (or last) loot window's coin slot sources (Modules/Looter.lua).
ns.LootMoneySources = ns.LootMoneySources or function() return {} end

-- Auction prices (Modules/AuctionPrice.lua, from Auctionator when it's loaded):
-- copper for one of the item, or nil.
ns.AuctionPrice = ns.AuctionPrice or function() return nil end
ns.HasAuctionPrices = ns.HasAuctionPrices or function() return false end

-- A "keep up to N" cap on an ignore list entry (Modules/IgnoreList.lua);
-- n = nil takes the cap off, so the item is always left.
ns.SetIgnoreKeep = ns.SetIgnoreKeep or function() return false end
