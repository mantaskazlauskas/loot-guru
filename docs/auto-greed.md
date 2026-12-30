# Auto greed

[← Docs](README.md)

`Modules/AutoGreed.lua` rolls Greed for the player on group loot rolls they've said they don't want to Need. `UI/GreedTab.lua` draws the **Auto greed** tab from what the module hands out (`ns.GreedToggles`, `ns.GreedItems`, `ns.GreedInstances`, ...), so the tab knows no setting by name.

## When it greeds

On `START_LOOT_ROLL` it reads the roll (`GetLootRollItemInfo`, `GetLootRollItemLink`) and the item's class from `ns.ItemInfo` (instant lookup, works for uncached items), then greeds (`RollOnLoot(rollID, 2)`) when the first of these matches:

1. the item is on the greed list: its id (from the roll's link), or its name for an entry kept by name;
1. the player is in an instance on the list (`GetInstanceInfo()` 8th return, only while `IsInInstance()`);
2. armor of a ticked type: cloth, leather, mail, plate (item class 4, subclasses 1–4) or shields (subclass 6);
3. a weapon (class 2), if ticked;
4. the game won't let them Need it (`canNeed` false), if ticked.

It doesn't roll when auto greed is off, when the roll has no Greed option, or for legendary and better items that aren't on the greed list. Everything else waits for the player's own roll.

`/lg greed` says what's on; `/lg greed here` adds the current instance; `/lg greed add <link|id|name>` puts an item on the greed list; `/lg greed remove <item or instance id>` takes either off.

## The greed list

Single items to greed on wherever they drop: the ones everyone in the group gets a roll on and nobody needs, such as Corruptor's Scourgestone. On the tab, type a link, id or name into the box (shift-click an item into it, or drag one onto it) and press **Add**; each row has an x. An id is loaded from the server first (`ns.LoadItem`) so the list shows its name; a name the client has cached becomes an id entry; any other name is kept as a name entry and matched against the roll's item name, case ignored, the same scheme as the ignore list.

## Decisions

- **Never Need, never Pass.** Greed still lets the player win the item to sell or disenchant; passing for them, or Needing, is a choice LootGuru doesn't make. (Settled when the feature was asked for: "auto greed on mail, leather, cloth because I'm a prot paladin and don't care about these".)
- **Cloaks don't count as cloth.** The game files cloaks under cloth armor (class 4, subclass 1), but every class wears them, so the cloth toggle skips the `INVTYPE_CLOAK` slot.
- **Misc armor (rings, necks, trinkets) has no toggle.** Subclass 0 is wanted by every class; "Anything you can't Need" covers the cases where it really is useless.
- **Legendary and better are never auto-rolled** by a broad tick or an instance: too rare to risk. An item on the greed list is the exception, since the player picked that exact item.
- **The greed list is checked first** and still needs the Greed button and auto greed on. `/lg greed remove <number>` takes off the instance with that id if one is listed, otherwise the item with that id: instance ids and item ids can collide, and the instance list is the older meaning of the command.
- **The Bind on Pickup question.** Greeding a BoP item makes the game ask "this will bind" (`CONFIRM_LOOT_ROLL`). For a roll LootGuru made, it answers with `ConfirmLootRoll` when "Answer the Bind on Pickup question" is ticked (on by default: a greed that stops to ask on every BoP drop isn't automatic), then closes the game's popup on the next frame (`StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID)`) because the game shows it from the same event. A roll the player made is never confirmed for them.
- **Instance ids, not names.** Names differ by client language; `GetInstanceInfo`'s instance id doesn't. A typed id gets its name from `GetRealZoneText(id)` where the client gives one, else "instance <id>"; the name updates when the player is there and adds it with the button.
- **Per profile.** Settings live in the profile, so an endgame alt can greed on different things from a levelling one.

## Not verified in game

The harness drives the events; a real group roll hasn't been tried yet. To check: that the game's roll frame closes after LootGuru's `RollOnLoot` (it should, as for any addon that rolls), and that the BoP popup closes after the confirm.
