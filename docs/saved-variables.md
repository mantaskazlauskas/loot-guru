# Saved variables

[← Docs](README.md)

One account-wide table, `LootGuruDB` (`## SavedVariables` in the `.toc`). Version 2:

```lua
LootGuruDB = {
    version = 2,
    point = { "CENTER", "CENTER", 0, 0 },   -- window position (point, relativePoint, x, y): shared by every character
    chars = { ["Name - Realm"] = "Default" },  -- the profile each character uses
    global = {                              -- per-account values a module keeps out of profiles
        looter = { savedAutoLoot = false }, -- the game's Auto Loot was on before LootGuru turned it off
        log = { chars = { ["Name - Realm"] = {   -- the loot log, oldest first, at most 500
            { t = 1767100000, k = "loot", link = "|cff...|h[Linen Cloth]|h|r", name = "Linen Cloth", n = 3,
              how = "auto",            -- auto (LootGuru) | game (Shift/Auto Loot) | hand | quest
              from = "Kobold Miner", fk = "npc",  -- fk: npc | object | item | fishing | quest | player
              v = 30, ah = 120 },      -- vendor value and Auctionator value of the stack, copper, when logged
            { t = 1767100000, k = "left", name = "Broken Tooth", n = 1, why = "grey items", from = "Kobold Miner", fk = "npc" },
            { t = 1767100000, k = "money", c = 1234, from = "Kobold Miner", fk = "npc" },  -- copper
            { t = 1767100000, k = "money", c = 250, from = "Kobold Camp Cleanup", fk = "quest", giver = "Marshal Dughan" },
            { t = 1767100000, k = "greed", name = "Sharp Axe", why = "weapons" },
            { t = 1767100000, k = "roll", link = "...", roll = 54, rs = "Greed", winner = "Bob", wroll = 91,
              won = nil, from = "Hogger", fk = "npc", rk = "7:3:1712345678" },  -- rk: loot-history drop, logged once
        } } },
    },
    profiles = {
        Default = {
            looter = { enabled = true, manageAutoLoot = true, closeWhenOnlySkipped = true, printSkipped = true },
            ignore = {
                entries = {
                    ["id:12345"] = { id = 12345, name = "Item Name" },
                    ["id:2589"] = { id = 2589, name = "Linen Cloth", keep = 200 },  -- loot until 200 owned, then leave
                    ["name:glowing shard"] = { name = "Glowing Shard" },   -- by name, case ignored
                },
            },
            filters = {
                quality = { [0] = false, [1] = false, [2] = false, [3] = false },
                types = { food = false, potion = false, elixir = false, flask = false, scroll = false,
                          bandage = false, tradegoods = false, recipe = false, junk = false,
                          weapon = false, armor = false, container = false },
            },
            boe = { protect = true, alert = true, confirmAdd = true },
            log = { enabled = true },                           -- keep the loot log
            questStarters = { enabled = true },                 -- leave starters of quests already done
            value = { cheapGreys = false, cheapLimit = 1000,    -- copper (10s)
                      keepValuable = false, valuableLimit = 10000 },  -- copper (1g)
            greed = {
                enabled = true, cloth = false, leather = false, mail = false, plate = false, shields = false,
                weapons = false, cantNeed = false, confirmBind = true, announce = true,
                instances = { [36] = "Deadmines" },   -- [instanceID] = name
                items = {                              -- the roll list, keyed like the ignore list
                    ["id:12843"] = { id = 12843, name = "Corruptor's Scourgestone" },   -- no roll: Greed
                    ["id:12345"] = { id = 12345, name = "Some Tome", roll = "need" },  -- or "pass"
                    ["name:mystery stone"] = { name = "Mystery Stone" },  -- a name the game didn't know
                },
            },
            rollAlert = {                             -- on-screen alert for auto rolls (docs/auto-greed.md)
                enabled = true, onNeed = true, onGreed = false, popup = true, sound = true,
                soundKit = 8959,                      -- sound kit id: 8959, 8960, 12889 or 888
                duration = 5,                         -- seconds fully shown: 3, 5, 8 or 12
                x = 260, y = 140,                     -- alert centre's offset from the screen centre
            },
        },
        -- ["Endgame"] = { ... }, one per profile, same shape
    },
}
```

Each module's section of the current profile is filled from its defaults on load and on every profile switch; a saved value always wins. A profile only holds sections that were filled, so an empty `{}` profile is "all defaults".

## Profiles

- A character is keyed `UnitName("player") .. " - " .. GetRealmName()`. A new one starts on `Default`.
- `ns.SetProfile(name)` (a new name starts from the defaults), `ns.NewProfile(name, copyCurrent)`, `ns.CopyProfile(from)` (overwrites the current one), `ns.DeleteProfile(name)` (not the one in use; its characters go back to `Default`), `ns.ResetProfile()`.
- After any of them every module's `m.db` points at the new tables and `OnProfileChanged` runs (the looter re-checks the game's Auto Loot, since the new profile may have LootGuru off).

### Decisions

- **Everything a player would set is in the profile, the ignore list included.** An endgame alt and a levelling one want different lists as much as different filters.
- **The loot log isn't either** (2026-12-30): it records what a character did, so it's kept per character in `global`, and a profile switch keeps it. Only its on/off switch is in the profile. Every field but `t` and `k` is optional: entries from before a field existed simply lack it. Values are stored when logged (the Auctionator price then), not looked up again; GUIDs aren't stored.
- **The window position and `savedAutoLoot` are not.** One is about the screen, the other records the game's own Auto Loot setting, which is the same for every profile; a profile switch must not lose it.
- **Deleting and copying over your own profile ask first** (`S.Confirm`): neither can be undone.
- **`Default` can't be deleted.** It's where characters land when their profile is deleted, and where new characters start.
- **`/lg profile <name>` only switches to a profile that exists** (case ignored). A typo used to make an empty profile, which hides the character's ignore list and greed settings; new profiles are made in the Profiles tab.
- **A saved value of the wrong type is rebuilt from its defaults** when the default is a table (a hand-edited or damaged file), instead of breaking every roll or loot.

## Version 1 → 2

Version 1 had one shared set of settings in `LootGuruDB.modules`. On load, Core moves it to `profiles.Default` (every character then starts on it, so nothing changes for the player), and the looter's migration moves `savedAutoLoot` from the profile to `global.looter`. Migrations (`ns.RegisterMigration(fn)`) run on the raw table after that move and before defaults are filled.
