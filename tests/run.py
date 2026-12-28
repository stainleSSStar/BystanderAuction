"""Uruchamia testy dodatku w Lua 5.1 na atrapie API WoW 3.3.5a i serwera aukcji.

    pip install lupa
    python tests/run.py
"""
import re
from pathlib import Path

from lupa.lua51 import LuaRuntime

TESTS = Path(__file__).resolve().parent
ADDON = TESTS.parent / "BystanderAuction"
ALLOWED = """BystanderAuctionDB SLASH_BYSTANDERAUCTION1 SLASH_BYSTANDERAUCTION2 BystanderAuctionFrame BystanderAuctionMenu
NS FOCUS SLOT""".split()


def start(before=""):
    """Wczytuje dodatek i loguje postac. before: kod Lua wykonany przed zalogowaniem."""
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((TESTS / "mock.lua").read_text())
    lua.execute((TESTS / "items.lua").read_text())
    # Kazda niespodziewana zmienna globalna (wyciek albo literowka) konczy test bledem.
    lua.execute("""
    function guard(names)
        local allow = {}
        for n in names:gmatch("%S+") do allow[n] = true end
        setmetatable(_G, {
            __newindex = function(t, k, v) if not allow[k] then error("wyciek globalnej " .. k, 2) end rawset(t, k, v) end,
            __index = function(_, k) if not allow[k] then error("nieznana globalna " .. tostring(k), 2) end end,
        })
    end""")
    load = lua.eval('function(src, name, ns) local f = assert(loadstring(src, "@" .. name)) NS = ns f("BystanderAuction", ns) end')
    lua.globals().guard(" ".join(ALLOWED))
    ns = lua.table()
    for line in (ADDON / "BystanderAuction.toc").read_text().splitlines():
        if line.endswith(".lua"):
            load((ADDON / line).read_text(), line, ns)
    lua.execute(before)
    lua.execute('fire("ADDON_LOADED", "Inny") assert(NS.db == nil) fire("ADDON_LOADED", "BystanderAuction")')
    return lua


if __name__ == "__main__":
    parts = (TESTS / "test.lua").read_text().split("\n--== ")
    failed = 0
    for part in parts[1:]:
        title, _, code = part.partition("\n")
        before = re.match(r"-- przed: (.*)", code)
        try:
            start(before.group(1) if before else "").execute(parts[0] + "\n" + code)
        except Exception as e:
            failed += 1
            print("BLAD w czesci:", title, "\n ", e)
    if failed:
        raise SystemExit(1)
    print(f"OK, wszystkie testy przeszly ({len(parts) - 1} czesci)")
