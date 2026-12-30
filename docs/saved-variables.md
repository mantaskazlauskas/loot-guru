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
    },
    profiles = {
        Default = {
            looter = { enabled = true, manageAutoLoot = true, closeWhenOnlySkipped = true, printSkipped = true },
            ignore = {
                entries = {
                    ["id:12345"] = { id = 12345, name = "Item Name" },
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
            greed = {
                enabled = true, cloth = false, leather = false, mail = false, plate = false, shields = false,
                weapons = false, cantNeed = false, confirmBind = true, announce = true,
                instances = { [36] = "Deadmines" },   -- [instanceID] = name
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
- **The window position and `savedAutoLoot` are not.** One is about the screen, the other records the game's own Auto Loot setting, which is the same for every profile; a profile switch must not lose it.
- **Deleting and copying over your own profile ask first** (`S.Confirm`): neither can be undone.
- **`Default` can't be deleted.** It's where characters land when their profile is deleted, and where new characters start.
- **`/lg profile <name>` only switches to a profile that exists** (case ignored). A typo used to make an empty profile, which hides the character's ignore list and greed settings; new profiles are made in the Profiles tab.
- **A saved value of the wrong type is rebuilt from its defaults** when the default is a table (a hand-edited or damaged file), instead of breaking every roll or loot.

## Version 1 → 2

Version 1 had one shared set of settings in `LootGuruDB.modules`. On load, Core moves it to `profiles.Default` (every character then starts on it, so nothing changes for the player), and the looter's migration moves `savedAutoLoot` from the profile to `global.looter`. Migrations (`ns.RegisterMigration(fn)`) run on the raw table after that move and before defaults are filled.
