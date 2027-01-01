# LootGuru

![LootGuru](assets/logo.png)

Auto loot that leaves behind the items you don't want: quest starters for quests you've finished, junk you'd only delete, whole qualities or item types. Everything else, money included, is looted as usual.

Works on Retail, Mists Classic, Titan, Anniversary, Forever and Classic Era (one `.toc`, listed clients in `## Interface`).

## Using it

- `/lg` (or `/lootguru`) opens the window. So do LootGuru's page in the game's Options > AddOns, and the AddOns button by the minimap on clients that have one.
- **Ignore list tab:**
  - **Look up any item** asks the server by item id or shift-clicked link, so it finds items you've never had; **Ignore it** puts the result on the list. A name only works for items the game has already seen; an unknown name can still go on the list by name.
  - **Search your bags and the ignore list** narrows the two lists below. Pick a bag item and press **Ignore selected**, type a name and press **Ignore** (or Enter), or drag an item onto **Drop item here**. The **x** on a row takes it off the list.
- **Auto roll tab:** a roll list of single items with the roll to make wherever they drop: Need, Greed or Pass (Greed on Corruptor's Scourgestone, Need on a tome you always want, Pass on what you never want). Also roll Greed automatically on cloth, leather, mail, plate, shields, weapons or anything you can't Need, and on everything inside instances you list (**Add the instance you're in**). Those broad rules never Need or Pass for you. When an item from the roll list is Needed, its icon and name pop up beside the middle of the screen with a sound (options: sound, duration, position, also for Greed, or off).
- **Options tab:** leave items behind by quality (grey, white, green, blue) or type (food and drink, potions, trade goods, ...); starters of quests you've done (on by default); greys worth less than a vendor price, and always take items worth more than one; the Bind on Equip guard; looting options.
- **Keep up to N:** pick an entry in the ignore list and type a count under it: the item is looted until you own that many (bags and bank), then left.
- **Loot log tab:** gold, items looted, left behind (with the reason), quest rewards, greed rolls and group roll results, newest first, with this session's totals and what the loot is worth; narrow it to one kind, or clear it. Each entry says where it came from (the NPC, chest or quest); hover it for the item type, how it was looted, the rolls, and its vendor and Auctionator value. The last 500 entries are kept per character.
- **Profiles tab:** every setting and the ignore list live in a profile. Characters on the same profile share it; make another (from defaults or as a copy) for alts that need something different.
- Hold **Shift** while looting to take everything once.

The game's own Auto Loot takes everything before an addon can choose, so LootGuru turns it off while it's on and loots itself; your setting comes back with `/lg off`.

## Commands

`/lg help` lists them: `add <link|id|name>`, `remove <link|id|name>`, `keep <link|id|name> <count>`, `list`, `log`, `on`, `off`, `greed [here | add <item> | remove <item or instance id>]`, `roll <need|greed|pass> <item>`, `alert [test | move | reset]`, `profile [name]`.

## Development

See [CLAUDE.md](CLAUDE.md) and [docs/](docs/README.md).

```
pip install lupa
python tests/run.py      # every scenario, including one per removable module
python deploy.py         # copy into a local WoW client (pick the version)
python release.py        # dry run of a GitHub release (version from the .toc)
```
