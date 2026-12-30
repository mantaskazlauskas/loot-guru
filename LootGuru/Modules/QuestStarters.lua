--------------------------------------------------------------------------------
-- LootGuru -- quest starters for quests you've already done
--
-- An item that starts a quest keeps dropping after the quest is done, and only
-- clutters the bags. The loot window says which quest an item starts (the
-- questID GetLootSlotInfo returns, Modules/Looter.lua puts it in
-- item.startsQuest); when that quest is flagged completed, the item is left.
--
-- Its own rule kind, "quest", so no exemption overrides it: the BoE guard and
-- the "always take valuable items" exemption only override filters, and a
-- starter for a finished quest has no use left. A client that doesn't report the
-- quest gives no startsQuest, and the rule then never fires (the ignore list
-- still works there).
--
-- A daily or weekly quest counts as done until it resets, so its starter is
-- left until then too, which is what you'd want for one you can't take again yet.
--------------------------------------------------------------------------------

local _, ns = ...

local M = ns.NewModule("questStarters", { defaults = { enabled = true } })

-- C_QuestLog on every client the .toc lists (both API exports have it); the old
-- global for anything older.
local IsDone = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted

ns.RegisterRule({
    id = "questStarters", kind = "quest",
    check = function(item)
        if not (M.db and M.db.enabled and IsDone and item.startsQuest) then return nil end
        if IsDone(item.startsQuest) then return "starts a quest you've done" end
    end,
})

ns.RegisterOptionsSection({
    id = "questStarters", title = "Quest starters", order = 15,
    build = function(parent, width)
        local S = ns.Style
        local r = S.Toggle(parent, "Leave items that start a quest you've already done",
            function() return M.db.enabled end, function(v) M.db.enabled = v end,
            "The item stays on the corpse once its quest is done. Dailies and weeklies count as done until they reset.")
        r:SetPoint("TOPLEFT")
        local note = S.Note(parent, "Works where the game says which quest an item starts. "
            .. "Elsewhere, put the item on the ignore list.", width)
        note:SetPoint("TOPLEFT", 0, -28)
        return 46
    end,
})
