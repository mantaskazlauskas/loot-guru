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
ns.CurrentInstance = ns.CurrentInstance or noop

-- Called after the looter left items behind or kept an exempted one
-- (BoeGuard alerts on the latter).
ns.OnKept = ns.OnKept or noop
