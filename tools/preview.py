"""Rysuje okno bez gry: uruchamia dodatek na atrapie z tests/ i sklada obraz z prawdziwych ramek.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from draw import Shot  # noqa: E402
from run import start  # noqa: E402


SCENE = """
local function many(n, item, count, unit, owner, step, t) for i = 1, n do local x = {} for k, v in pairs(t or {}) do x[k] = v end auction(item, count, math.floor((unit + (i % 3) * (step or 0)) * count), owner, x) end end
many(137, 1, 1, 710, "Spamer", 40) many(12, 1, 20, 655, "Gornik", 0) many(5, 1, 20, 690, "Hurtownik", 0, {time = 2}) many(3, 1, 10, 600, "Ja", 0)
many(64, 5, 1, 2900, "Spamer", 100) many(6, 5, 20, 2750, "Kowalski", 0, {time = 3}) many(2, 5, 20, 1900, "Pospiech", 0, {time = 1})
many(18, 2, 1, 31500, "Spamer", 500) many(4, 2, 20, 29800, "Tytan", 0) many(9, 3, 1, 245000, "Zielarz", 5000) many(2, 3, 5, 239000, "Lotos", 0)
auction(4, 1, 48500000, "Mistrz", {use = false}) auction(4, 1, 0, "Aukcjoner", {use = false, min = 21000000})
MONEY = 48231507 open()
"""


def shot(before, k=1.4):
    lua = start()
    lua.execute(SCENE + before + " step(0.3)")
    l, b, r, t = lua.eval("RECT")(lua.eval("NS.win"))
    return Shot(lua, (l - 12, b - 12, r + 12, t + 12), k).save()


FIND = 'local ns, b = NS, NS.browse type_in(b.name, "%s") click(b.go) step(9) '
IMAGES = {
    "przedmioty": FIND % "" + 'b.list.open["x"] = true for i, r in ipairs(b.list.rows) do if r.e and r.e.name == "Saronite Bar" then click(r) break end end',
    "oferty": FIND % "saronite" + 'click(b.modes.offers) click(b.list.heads.unit) step(0.2) click(b.list.rows[2]) step(0.2) click(b.bar.buy) step(2)',
    "sprzedaz": 'local s = NS.sell click(NS.tabs[3]) putSell(1, 20, 60) step(9) click(s.under) type_in(s.num, "3")',
}

if __name__ == "__main__":
    DOCS.mkdir(exist_ok=True)
    for name, code in IMAGES.items(): shot(code).save(DOCS / f"{name}.png", optimize=True)
