--------------------------------------------------------------------------------
-- LootGuru -- slash commands
--
-- /lootguru and /lg. Modules register their words with
-- ns.RegisterCommand(word, { args = "<item>", help = "...", fn = fn(rest) }),
-- and /lg help is generated from that list, so a command that exists is a
-- command that is listed. Plain /lg opens the window.
--------------------------------------------------------------------------------

local _, ns = ...

local commands, order = {}, {}

function ns.RegisterCommand(word, def)
    word = word:lower()
    if not commands[word] then order[#order + 1] = word end
    commands[word] = def
end

local function Help()
    ns.Print("commands (/lg or /lootguru):")
    DEFAULT_CHAT_FRAME:AddMessage("  /lg  - open or close the window")
    for _, word in ipairs(order) do
        local c = commands[word]
        if not c.hidden then
            DEFAULT_CHAT_FRAME:AddMessage(("  /lg %s%s  - %s"):format(word, c.args and (" " .. c.args) or "", c.help or ""))
        end
    end
end
ns.RegisterCommand("help", { help = "this list", fn = Help })

SLASH_LOOTGURU1, SLASH_LOOTGURU2 = "/lootguru", "/lg"
SlashCmdList.LOOTGURU = function(msg)
    msg = strtrim(msg or "")
    if msg == "" then return ns.ToggleWindow() end
    local word, rest = msg:match("^(%S+)%s*(.-)$")
    local c = commands[word:lower()]
    if not c then
        ns.Print("unknown command '" .. word .. "'")
        return Help()
    end
    c.fn(rest)
end
