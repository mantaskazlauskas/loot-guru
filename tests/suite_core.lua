-- Saved variables, modules, commands and the event latch.
local ns = ...

LootGuruDB = { modules = { filters = { quality = { [0] = true } } } }
Fire("ADDON_LOADED", "LootGuru")
Fire("PLAYER_LOGIN")

check("ready after ADDON_LOADED", ns.ready)
check("a saved value wins over its default", prof().filters.quality[0] == true)
check("missing settings filled from defaults", prof().filters.quality[1] == false
    and prof().looter.enabled == true and type(prof().ignore.entries) == "table")

local from = #chat + 1
SlashCmdList.LOOTGURU("help")
check("help lists the registered commands", ChatHas("/lg add", from) and ChatHas("/lg remove", from)
    and ChatHas("/lg list", from) and ChatHas("/lg off", from))
from = #chat + 1
SlashCmdList.LOOTGURU("bogus")
check("an unknown command says so and shows help", ChatHas("unknown command 'bogus'", from) and ChatHas("/lg add", from))

-- A handler that keeps failing is switched off after five errors, with one line.
local calls = 0
ns.RegisterEvent("TEST_EVENT", function() calls = calls + 1; error("boom") end)
from = #chat + 1
for _ = 1, 7 do Fire("TEST_EVENT") end
check("a failing handler stops after five errors", calls == 5)
check("and says why once", ChatHas("stopped handling TEST_EVENT after 5 errors", from))

check("window opens from /lg", Try(SlashCmdList.LOOTGURU, "") and LootGuruFrame and LootGuruFrame:IsShown())
