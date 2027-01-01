# LootGuru

**Auto loot that knows what you don't want.** The quest starter for a quest you finished years ago, the grey junk you'd only delete, the food you'll never eat: LootGuru leaves them on the corpse and loots everything else, money included, as usual.

## What it does

- **An ignore list.** Put any item on it and LootGuru never picks it up again. Add items straight from your bags, drag one onto the window, shift-click a link, or type an item id or name.
- **Look up any item.** The lookup bar asks the server by item id or link, so you can ignore items you've never had, such as the quest starter you're tired of seeing. A name works for items the game has already seen; an unknown name can still go on the list by name.
- **Quest starters for quests you've done.** The item that starts a quest you've already finished stays on the corpse, without adding it to any list. On by default, where the game says which quest an item starts.
- **Keep up to a number.** Give an ignore-list item a cap, such as 200 Linen Cloth: LootGuru loots it until you own that many (bags and bank), then leaves the rest.
- **Vendor value.** Leave grey items worth less than an amount you choose (the whole stack counts), and always take items worth at least another amount, even when a quality or type filter would leave them.
- **Leave whole groups behind.** Tick a quality (grey, white, green, blue) or a type, and LootGuru leaves every such item behind: Food & Drink, Potions, Elixirs, Flasks, Scrolls, Bandages, Trade Goods, Recipes, Junk, Weapons, Armor and Bags. Quest items are never left behind by a filter; put one on the ignore list to leave it.
- **Bind on Equip guard.** A filter never leaves a Bind on Equip item behind, so a valuable green doesn't rot on a corpse because you ignore greens. It also keeps items whose bind type the game hasn't loaded yet. You get an on-screen alert and a sound when the guard saves one. Items you put on the ignore list yourself stay ignored, and LootGuru asks before you add a Bind on Equip item to it.
- **Auto roll.** Put single items on a roll list with the roll to make wherever they drop: Greed on Corruptor's Scourgestone and the other drops the whole group rolls on, Need on what you always want, Pass on what you never want. Need falls back to Greed when the game won't let you Need it. LootGuru can also roll Greed for you on the armor and weapons you don't need: cloth (cloaks excepted), leather, mail, plate, shields, weapons, or anything the game won't let you Need. Or greed on everything inside an instance (dungeon or raid) you list, for that weekly run where you already have every drop, or when you're helping a guildie. Those broad rules never Need or Pass for you, and they leave Legendary items alone.
- **Roll alert.** When LootGuru Needs an item from your roll list, its icon and name pop up beside the middle of the screen and fade away, with a sound, so you know it dropped. Choose the sound and how long it stays, drag it where you like, turn the icon or the sound off, or have it alert on your Greed list too.
- **Loot log.** See what you looted and where from (the NPC, chest or quest), what was left behind and why, your group rolls and who won, and how much gold you picked up, with this session's totals. Hover an entry for its type, vendor value and, with Auctionator installed, its auction price. The last 500 entries are kept for each character.
- **Profiles for your alts.** Every setting and the ignore list live in a profile. Characters on the same profile share it; make another one, empty or as a copy, for the alt that needs something different. Copy, reset or delete profiles in the Profiles tab.
- **Takes everything when you want it.** Hold **Shift** (the game's auto-loot key) while looting to take everything just this once.
- **Tidy loot.** The loot window closes when only left-behind items remain, and chat can tell you what was left behind or greeded (both optional).

## How to use

1. Type `/lg` to open the window. It's also in the game's AddOns options and in the AddOns button by the minimap, on clients that have one.
2. On the **Ignore list** tab, pick an item from your bags and press **Ignore selected**, or look one up by id or link and press **Ignore it**.
3. On the **Options** tab, tick the qualities and types you want left behind.
4. On the **Auto roll** tab, add items to the roll list, tick what to greed on, or press **Add the instance you're in**. Nothing is rolled for you until you do.
5. Loot as usual.

The game's own Auto Loot takes everything before an addon can choose, so LootGuru turns it off while it's on and does the looting itself. Your setting comes back when you turn LootGuru off (`/lg off`).

## Commands

| Command | What it does |
|---|---|
| `/lg` (or `/lootguru`) | Open or close the window |
| `/lg add <link, id or name>` | Put an item on the ignore list |
| `/lg remove <link, id or name>` | Take an item off the ignore list |
| `/lg keep <link, id or name> <count>` | Loot an item until you have that many, then leave it (0 removes the cap) |
| `/lg list` | Print the ignore list |
| `/lg log` | Print this session's gold and item totals |
| `/lg on` / `/lg off` | Turn LootGuru on or off |
| `/lg greed` | Print the auto roll settings |
| `/lg greed here` | Auto greed everything in the instance you're in |
| `/lg greed add <item link, id or name>` | Put an item on the roll list as Greed |
| `/lg roll <need, greed or pass> <item link, id or name>` | Put an item on the roll list with that roll, or change its roll |
| `/lg alert [test, move or reset]` | Show a test roll alert, drag it somewhere else, or put it back |
| `/lg greed remove <item or instance id>` | Take an item off the roll list, or stop auto greeding in that instance (ids are shown on the Auto roll tab) |
| `/lg profile [name]` | Show your profile, or switch to another one |
| `/lg help` | List the commands |

## Good to know

- **Changed your mind?** Left-behind items stay on the corpse. Loot it again with **Shift** held to take them after all.
- **Auto roll only rolls where the game offers that roll** (a Need it can't make becomes Greed). It confirms the Bind on Pickup warning for its own rolls (an option), and only for those.
- **Partial names:** the game has no way to search items by part of a name, so the lookup bar needs an item id, a link or the full name.

## Supported versions

Retail and the Classic clients: Mists of Pandaria Classic, Titan, Anniversary, Classic Era and WoW Forever.

## Feedback

Bug reports and ideas are welcome.
