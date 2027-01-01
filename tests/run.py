#!/usr/bin/env python3
"""
Load LootGuru into Lua 5.1 against a stubbed WoW client and run the suites.

harness.lua stubs the client; the addon files are the shipping ones, loaded in
.toc order. The "without ..." scenarios leave one module out, to check that each
can be removed from the .toc and the rest keeps working.

    pip install lupa
    python tests/run.py            # every scenario
    python tests/run.py looter     # scenarios whose name contains "looter"
"""

import pathlib
import sys

try:
    from lupa.lua51 import LuaRuntime  # WoW runs Lua 5.1
except ImportError:
    sys.exit("tests need lupa: pip install lupa")

HERE = pathlib.Path(__file__).resolve().parent
ADDON = HERE.parent / "LootGuru"

MODULES = ["Modules\\Looter.lua", "Modules\\IgnoreList.lua", "Modules\\Filters.lua",
           "Modules\\BoeGuard.lua", "Modules\\AutoGreed.lua", "Modules\\RollAlert.lua", "Modules\\QuestStarters.lua", "Modules\\ValueFilter.lua", "Modules\\AuctionPrice.lua", "Modules\\LootLog.lua", "UI\\LogTab.lua", "UI\\ManagerTab.lua", "UI\\GreedTab.lua", "UI\\ProfilesTab.lua", "UI\\OptionsTab.lua", "UI\\Launchers.lua", "UI\\SettingsEntry.lua"]

# scenario -> (suite, files left out of the .toc)
SCENARIOS = {
    "core": ("suite_core.lua", set()),
    "looter": ("suite_looter.lua", set()),
    "ignore list": ("suite_ignore.lua", set()),
    "window": ("suite_window.lua", set()),
    "profiles": ("suite_profiles.lua", set()),
    "auto greed": ("suite_greed.lua", set()),
    "roll alert": ("suite_alert.lua", set()),
    "value and quest starters": ("suite_value.lua", set()),
    "loot log": ("suite_log.lua", set()),
}
for m in MODULES:
    SCENARIOS["without " + m] = ("suite_removed.lua", {m})


def addon_files(skip):
    for line in (ADDON / "LootGuru.toc").read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and line not in skip:
            yield line


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    failed = 0
    for name, (suite, skip) in SCENARIOS.items():
        if only and only not in name:
            continue
        print("#### " + name)
        lua = LuaRuntime(unpack_returned_tuples=True)
        run = lua.eval("function(src, name, ...) return assert(loadstring(src, '@' .. name))(...) end")
        run((HERE / "harness.lua").read_text(encoding="utf-8"), "harness.lua")
        lua.globals().SKIPPED = lua.table_from({f: True for f in skip})
        ns = lua.table()
        for f in addon_files(skip):
            run((ADDON / f.replace("\\", "/")).read_text(encoding="utf-8"), f, "LootGuru", ns)
        run((HERE / suite).read_text(encoding="utf-8"), suite, ns)
        failed += lua.eval("FAILED")
    print("%d FAILED" % failed if failed else "all passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
