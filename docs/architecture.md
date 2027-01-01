# Architecture

[← Docs](README.md)

Same shape as tank-tools and NPC Sonar: Core services, a widget kit, and feature modules that register with Core instead of being listed anywhere. Any one module can be deleted from the `.toc` and the rest keeps working.

## Layers and load order

`LootGuru/LootGuru.toc` is the dependency graph; its comments say why each file sits where it does.

| Layer | Files | Owns |
|---|---|---|
| Core | `Core/Namespace.lua` | `ns`, `ns.Print`, the stubs for every cross-file call |
| | `Core/DB.lua` | `LootGuruDB`, profiles (`ns.SetProfile`, `ns.NewProfile`, ...), `ns.NewModule`, `ns.RegisterMigration`; runs `OnInit` / `OnLogin` / `OnProfileChanged` |
| | `Core/Events.lua` | `ns.RegisterEvent`; handlers run under `pcall`, five failures in a row switch one off |
| | `Core/Commands.lua` | `/lg`, `/lootguru`, `ns.RegisterCommand`; `/lg help` is generated |
| | `Core/Items.lua` | every item, bag and item-cache call (`C_Item` / `C_Container` or the old globals) |
| | `Core/Rules.lua` | `ns.Decide(item)`: rules and exemptions |
| UI kit | `UI/Style.lua` | flat widgets: Button, Toggle, Input, Note, ItemList, Tooltip, Confirm |
| | `UI/Window.lua` | the window; `ns.RegisterTab`, `ns.RegisterOptionsSection`, `ns.Refresh` |
| Modules | `Modules/Looter.lua` | loots on `LOOT_READY`; manages the game's Auto Loot CVar |
| | `Modules/IgnoreList.lua` | the ignore list, its rule and commands |
| | `Modules/Filters.lua` | quality and type filters (rule + options) |
| | `Modules/BoeGuard.lua` | BoE exemption, alert, add confirmation |
| | `Modules/AutoGreed.lua` | Greed on group loot rolls; owns the roll API calls ([auto-greed.md](auto-greed.md)) |
| | `Modules/RollAlert.lua` | the icon, name and sound when auto roll Needs (or Greeds) a roll-list item; told through `ns.OnAutoRoll` |
| | `Modules/QuestStarters.lua` | leaves starters of quests already done (rule kind `quest`); owns the quest-completed call |
| | `Modules/ValueFilter.lua` | greys under a vendor price (filter rule) and "always take valuable items" (exemption) |
| | `Modules/AuctionPrice.lua` | `ns.AuctionPrice` from Auctionator's public API, when it's loaded |
| | `Modules/LootLog.lua` | the loot log: stores what others report through `ns.LogLoot`; names sources; tracks gold, quest rewards and roll results |
| Views | `UI/ManagerTab.lua` | the Ignore list tab (draws only, through `ns.*`) |
| | `UI/GreedTab.lua` | the Auto roll tab (draws only, through `ns.*`) |
| | `UI/LogTab.lua` | the Loot log tab: session totals, the log by kind, details on hover |
| | `UI/ProfilesTab.lua` | the Profiles tab and `/lg profile` |
| | `UI/OptionsTab.lua` | the Options tab, built from the registered sections |
| | `UI/Launchers.lua` | the addon compartment entry |
| | `UI/SettingsEntry.lua` | the page in the game's Options > AddOns list, with buttons that open the window |

## Registries

- `ns.NewModule(id, { defaults, global })` — `m.db` is the module's section of this character's profile, `m.global` its account-wide section; both filled from defaults (a saved value always wins). Read settings through `m.db` on each use: a profile switch replaces the table. `OnInit` after every section exists; `OnLogin` on `PLAYER_LOGIN`; `OnProfileChanged` after a switch, copy or reset.
- `ns.RegisterEvent(event, fn)`, `ns.RegisterCommand(word, { args, help, fn, hidden })`.
- `ns.RegisterRule{ id, kind, check }`, `ns.RegisterExemption{ id, overrides, check }` — see [looting.md](looting.md).
- `ns.RegisterTab{ id, title, order, build(page, width, height), refresh }`; pages are built on first show.
- `ns.RegisterOptionsSection{ id, title, order, build(parent, width) -> height, refresh(parent) }`; the Options tab lists them in order and repaints toggles on `ns.Refresh()`.

## Stubs

`Core/Namespace.lua` defines a default for each cross-file function: the window calls (`ns.ToggleWindow`, `ns.Refresh`, ...), the ignore list (`ns.IgnoreEntries`, `ns.AddIgnore`, ...), auto greed (`ns.GreedToggles`, `ns.GreedItems`, `ns.GreedInstances`, ...), `ns.OnAutoRoll` (after each roll auto roll made; does nothing without `RollAlert.lua`), `ns.SetIgnoreKeep` (the keep box in the manager tab), the loot log (`ns.LogLoot`, `ns.LootLogEntries`, ...), `ns.LootMoneySources` (the looter's coin slot sources), `ns.AuctionPrice`, `ns.ConfirmIgnore` (proceeds at once) and `ns.OnKept` (does nothing). The providing file replaces it. So the manager tab opens with an empty list without `IgnoreList.lua`, and the ignore list adds BoE items without asking when `BoeGuard.lua` is gone.

## Tests

`tests/harness.lua` stubs the client (frames, events, a loot window, the item cache with delayed loading, bags, CVars, the cursor, popups). `tests/run.py` loads the shipping files in `.toc` order and runs a suite per scenario. "without <file>" scenarios drop one module each and run `suite_removed.lua`: loads, `/lg help`, every tab, adding to the list, a loot window, a loot roll and a profile switch, all without errors. Add one for each new module.
