# Auto roll (auto greed)

[← Docs](README.md)

`Modules/AutoGreed.lua` rolls for the player on group loot rolls: the roll they picked (Need, Greed or Pass) for items on their roll list, and Greed on the kinds of items and the instances they've said they don't want to Need. `UI/GreedTab.lua` draws the **Auto roll** tab from what the module hands out (`ns.GreedToggles`, `ns.GreedItems`, `ns.GreedInstances`, ...), so the tab knows no setting by name.

## When it rolls

On `START_LOOT_ROLL` it reads the roll (`GetLootRollItemInfo`, `GetLootRollItemLink`) and the item's class from `ns.ItemInfo` (instant lookup, works for uncached items). If the item is on the roll list (its id from the roll's link, or its name for an entry kept by name), it makes that entry's roll with `RollOnLoot(rollID, type)` (`Enum.LootRollType`, the same on Retail and Forever: Pass 0, Need 1, Greed 2):

- **Need** when the game allows it (`canNeed`), else Greed, else nothing;
- **Greed** when there's a Greed button;
- **Pass** always.

Otherwise it greeds (`RollOnLoot(rollID, 2)`) when the first of these matches:

1. the player is in an instance on the list (`GetInstanceInfo()` 8th return, only while `IsInInstance()`);
2. armor of a ticked type: cloth, leather, mail, plate (item class 4, subclasses 1–4) or shields (subclass 6);
3. a weapon (class 2), if ticked;
4. the game won't let them Need it (`canNeed` false), if ticked.

It doesn't roll when auto roll is off, when the roll has no Greed option (for these rules), or for legendary and better items that aren't on the roll list. Everything else waits for the player's own roll. Each roll is logged as a `greed` entry, with `rt = "need"` or `"pass"` when it wasn't Greed (only Greeds count toward the session's "greeded" total).

`/lg greed` says what's on; `/lg greed here` adds the current instance; `/lg greed add <link|id|name>` puts an item on the roll list as Greed; `/lg roll <need|greed|pass> <link|id|name>` with any roll (an item already listed gets the new roll); `/lg greed remove <item or instance id>` takes either off.

## The roll list

Single items to roll on wherever they drop: Greed on the ones everyone in the group gets a roll on and nobody needs (Corruptor's Scourgestone), Need on an item the player always wants, Pass on one they never want to win. On the tab, type a link, id or name into the box (shift-click an item into it, or drag one onto it), pick the roll with the button beside it (it cycles Greed, Need, Pass) and press **Add**. Each row shows its roll; clicking a row moves it to the next roll, and the x takes it off. An id is loaded from the server first (`ns.LoadItem`) so the list shows its name; a name the client has cached becomes an id entry; any other name is kept as a name entry and matched against the roll's item name, case ignored, the same scheme as the ignore list.

## Decisions

- **The broad rules only Greed.** Armor types, weapons, "can't Need" and instances never Need or Pass: Greed still lets the player win the item to sell or disenchant, and Needing or passing on a whole category is a choice LootGuru doesn't make. (Settled when the feature was asked for: "auto greed on mail, leather, cloth because I'm a prot paladin and don't care about these".)
- **Need and Pass only from the roll list.** Asked for after the greed list shipped in 1.1.0 ("having a need and pass list would also make sense"): the player names the exact item, so the roll is theirs. One list with a roll per entry rather than three lists, so an item can't be on two at once. Entries from 1.1.0 have no `roll` field and stay Greed.
- **Need falls back to Greed.** When the game won't let the player Need a listed item (wrong class, a unique item they have), LootGuru greeds rather than leaving it to the roll timer, and says so in the reason.
- **Pass needs no Greed button**, since passing is always possible.
- **Cloaks don't count as cloth.** The game files cloaks under cloth armor (class 4, subclass 1), but every class wears them, so the cloth toggle skips the `INVTYPE_CLOAK` slot.
- **Misc armor (rings, necks, trinkets) has no toggle.** Subclass 0 is wanted by every class; "Anything you can't Need" covers the cases where it really is useless.
- **Legendary and better are never auto-rolled** by a broad tick or an instance: too rare to risk. An item on the roll list is the exception, since the player picked that exact item.
- **The roll list is checked first** and still needs auto roll on. `/lg greed remove <number>` takes off the instance with that id if one is listed, otherwise the item with that id: instance ids and item ids can collide, and the instance list is the older meaning of the command.
- **The Bind on Pickup question.** Greeding a BoP item makes the game ask "this will bind" (`CONFIRM_LOOT_ROLL`). The same question comes for a Need. For a roll LootGuru made, and only when the question is for the roll type it made (a player who clicked another button answers for that one), it answers with `ConfirmLootRoll` when "Answer the Bind on Pickup question" is ticked (on by default: a greed that stops to ask on every BoP drop isn't automatic), then closes the game's popup on the next frame (`StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID)`) because the game shows it from the same event. A roll the player made is never confirmed for them.
- **Instance ids, not names.** Names differ by client language; `GetInstanceInfo`'s instance id doesn't. A typed id gets its name from `GetRealZoneText(id)` where the client gives one, else "instance <id>"; the name updates when the player is there and adds it with the button.
- **Per profile.** Settings live in the profile, so an endgame alt can greed on different things from a levelling one.

## Not verified in game

The harness drives the events; a real group roll hasn't been tried yet. To check: that the game's roll frame closes after LootGuru's `RollOnLoot` (it should, as for any addon that rolls), and that the BoP popup closes after the confirm.
