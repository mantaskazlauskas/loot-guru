# CLAUDE.md

LootGuru is a standalone WoW addon (Lua 5.1, no libraries): auto loot that leaves ignored items on the corpse. `LootGuru/` is the folder that ships; the rest is tooling.

## Commands

```
pip install lupa          # once
python tests/run.py       # all scenarios; `python tests/run.py looter` runs matching ones
python deploy.py          # copy into a WoW client (prompts for the version folder)
python release.py         # dry run; --create tags and makes the GitHub release
```

`deploy.py`, `release.py` and the release workflow are shared verbatim with the other addon repos (npc-sonar, tank-tools): fix them there too.

## Working here

- Architecture, registries and load order: [docs/architecture.md](docs/architecture.md). Loot behaviour and the decisions behind it: [docs/looting.md](docs/looting.md). Saved variables and profiles: [docs/saved-variables.md](docs/saved-variables.md). Auto greed: [docs/auto-greed.md](docs/auto-greed.md).
- The `.toc` is the dependency graph; every module must stay removable. `tests/run.py` has a "without <file>" scenario per module: add one for a new module.
- Cross-file calls go through stubs in `Core/Namespace.lua`; add one for any new cross-file function.
- Client API calls for items, bags and CVars live in `Core/Items.lua` and `Modules/Looter.lua` only; loot rolls and instance info in `Modules/AutoGreed.lua`; the quest-completed check in `Modules/QuestStarters.lua`; the loot history, quest turn-ins and unit names for the log in `Modules/LootLog.lua`; Auctionator only in `Modules/AuctionPrice.lua`. Settings go through `m.db` on every use (profiles swap the table). Check `../wow-api-docs/<build>/` (Retail `12.1.0.69814`, Forever `1.60.1.70938-forever`) before using a new API.
- New WoW globals go in `.luarc.json`'s `diagnostics.globals`.
- Releases are driven by `## Version:` in `LootGuru/LootGuru.toc`.
- `CURSEFORGE.md` is the CurseForge project description. CurseForge doesn't read it from the repo: paste it on the project page by hand when features change (it's kept out of the zip in `pkgmeta.yaml`).
