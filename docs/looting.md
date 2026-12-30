# Looting

[← Docs](README.md)

## What happens when a loot window opens

On `LOOT_READY` (or `LOOT_OPENED`, for a client without the first; a window is handled once, until `LOOT_CLOSED`), `Modules/Looter.lua` goes through the slots:

- money and currencies: always looted;
- a slot being rolled for (`locked`): left to the roll;
- an item: `ns.Decide(item)` says leave or loot.

If anything was left: one chat line names each item and why ("ignore list", "grey items", "Food & Drink"), and the window is closed once every slot LootGuru looted has cleared (`LOOT_SLOT_CLEARED`). It stays open when a roll is on, when the game asks to confirm a Bind on Pickup item (`LOOT_BIND_CONFIRM`), when a slot never clears (bags full), or when the option is off. With nothing left the game closes the window itself.

## Rules and exemptions (`Core/Rules.lua`)

The first **rule** that matches leaves the item. Rules have a kind:

- `list` — the ignore list (`Modules/IgnoreList.lua`), by item id or by name.
- `filter` — quality and type filters (`Modules/Filters.lua`).

An **exemption** turns a match back into a loot, but only for the kinds it names. The Bind on Equip guard (`Modules/BoeGuard.lua`) overrides `filter` only.

## Decisions

- **The game's Auto Loot must be off.** It loots everything when the window opens, before any addon event. While LootGuru is on (and "Turn the game's Auto Loot off" is ticked) it sets `autoLootDefault` to 0, remembers the player had it on (`savedAutoLoot`), and puts it back when LootGuru or that option is switched off. It's set again on `VARIABLES_LOADED` and 5 s after login, because the server can resend account CVars after the addon loaded. If the CVar is on anyway, LootGuru does nothing (the game took everything).
- **Shift loots everything.** With the game's Auto Loot off, the auto-loot modifier makes the client loot all; `LOOT_READY` then reports `autoloot = true` and LootGuru stays out. No extra key or setting is needed.
- **Filters never take quest items.** A broad filter (whites, consumables) would otherwise eat quest drops and stall quests. The ignore list does take them: that's the way to drop a quest starter for a finished quest.
- **The BoE guard overrides filters, not the list.** A BoE item caught by a filter is looted, with a chat line, an on-screen alert and a sound. An item the player put on the list by hand stays ignored; they were asked first ("Ask before putting a Bind on Equip item on the ignore list").
- **An item without loaded data counts as possibly BoE.** Its bind type is unknown; the guard keeps it rather than risk leaving a valuable item. In practice loot-window items are almost always cached.
- **Name entries stay names.** A typed name the client hasn't cached can't be turned into an id (GetItemInfo only resolves cached names), so it's saved by name and matched against the loot slot's name, case ignored.
- **Bind on Pickup confirmations are the game's.** LootGuru never confirms a BoP or roll prompt for the player, and doesn't close the window under one: `CloseLoot` in the same frame as `LootSlot` cancels the prompt and the item silently stays (found in code review).
- **"Warbound until equipped" counts as BoE.** Retail's bind type 9 (`Enum.ItemBind.ToBnetAccountUntilEquipped`) is tradeable until worn, so the guard and the add confirmation treat it like bind type 2 (`ns.IsBindOnEquip`). Forever's enum has no such value.
- **The CVar is left alone until the account CVars are in.** Before `C_CVar.AreCVarsLoaded()` the value read is the client default; saving it could turn the player's Auto Loot on later. The `VARIABLES_LOADED` and after-login checks do it instead.
