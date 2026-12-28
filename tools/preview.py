"""Rysuje okno bez gry: uruchamia dodatek na atrapie z tests/ i sklada obraz z prawdziwych ramek.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
from itertools import groupby
import re
import sys
import zlib
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from run import start  # noqa: E402

MEDIA, DOCS = ROOT / "BystanderAuction" / "media", ROOT / "docs"
STRATA = ["BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG"]
LAYERS = {"BACKGROUND": 0, "BORDER": 1, "ARTWORK": 2, "OVERLAY": 3}
FONTS = ["/System/Library/Fonts/Supplemental/Arial Narrow.ttf", "C:/Windows/Fonts/ARIALN.TTF", "DejaVuSansCondensed.ttf"]


@lru_cache(None)
def font(size):
    for f in FONTS:
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default(size)


@lru_cache(None)
def texture(name):
    if name == "Interface\\Buttons\\WHITE8X8": return np.ones((8, 8, 4))
    if "BystanderAuction\\media\\" in name:
        return np.asarray(Image.open(MEDIA / (name.split("\\")[-1] + ".tga")).convert("RGBA"), float) / 255
    # ikona gry: kolorowe pole
    h = zlib.crc32(name.encode())
    a = np.ones((16, 16, 4))
    a[..., :3] = np.array([0.3 + (h >> s & 255) / 420 for s in (0, 8, 16)]) * np.linspace(1.15, 0.7, 16)[:, None, None]
    return a.clip(0, 1)


class Shot:
    def __init__(self, lua, rect, k=2, sky=((0.29, 0.34, 0.36), (0.34, 0.32, 0.25))):
        self.lua, self.k, (self.l, self.b, self.r, self.t) = lua, k, rect
        self.w, self.h = round((self.r - self.l) * k), round((self.t - self.b) * k)
        way = np.linspace(0, 1, self.h)[:, None, None]
        self.px = np.array(sky[0]) * (1 - way) + np.array(sky[1]) * way + np.zeros((self.h, self.w, 3))
        self.rect = lua.eval("RECT")
        self.frames = []
        for root in ("WorldFrame", "UIParent"): self.walk(lua.globals()[root], 1.0, 1.0)
        # jak w grze: ramki z tego samego poziomu rysuja sie warstwami na przemian, a nie jedna po drugiej
        self.frames.sort(key=lambda v: v[:3])
        for _, group in groupby(self.frames, key=lambda v: v[:2]):
            group = [v[3:] for v in group]
            for v in group: self.backdrop(*v)
            for f, alpha, scale in group:
                if f.kind == "EditBox" and f.text: self.edit(f, alpha, scale)
            parts = [(LAYERS[c.layer or "ARTWORK"], c.kind == "FontString", n, c, alpha, scale) for n, (f, alpha, scale) in enumerate(group)
                     for c in f.kids.values() if c.kind in ("Texture", "FontString") and c.shown]
            for _, words, _, c, alpha, scale in sorted(parts, key=lambda v: v[:3]):
                if words: self.text(c, alpha * c.alpha, scale)
                else: self.image(c, alpha * c.alpha)

    def walk(self, f, alpha, scale):
        if not f.shown: return
        alpha, scale = alpha * (f.alpha or 1), scale * (f.scale or 1)
        self.frames.append((STRATA.index(f.strata), f.level, len(self.frames), f, alpha, scale))
        for c in f.kids.values():
            if c.kids and c.kind not in ("Texture", "FontString"): self.walk(c, alpha, scale)

    def backdrop(self, f, alpha, scale):
        if f.bd:
            box = self.rect(f)
            if f.bdc: self.fill(box, list(f.bdc.values()), alpha)
            if f.bdb and f.bd.edgeFile:
                l, b, r, t = box
                for part in ((l, b, r, b + scale), (l, t - scale, r, t), (l, b, l + scale, t), (r - scale, b, r, t)):
                    self.fill(part, list(f.bdb.values()), alpha)

    def span(self, box):
        l, b, r, t = box
        return round((l - self.l) * self.k), round((self.t - t) * self.k), round((r - self.l) * self.k), round((self.t - b) * self.k)

    def put(self, x0, y0, a, add=False):
        h, w = a.shape[:2]
        cx, cy = max(0, -x0), max(0, -y0)
        a = a[cy:max(cy, min(h, self.h - y0)), cx:max(cx, min(w, self.w - x0))]
        if not a.size: return
        spot = self.px[y0 + cy:y0 + cy + a.shape[0], x0 + cx:x0 + cx + a.shape[1]]
        spot[:] = spot + a[..., :3] * a[..., 3:] if add else spot * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]

    def fill(self, box, color, alpha):
        x0, y0, x1, y1 = self.span(box)
        a = np.empty((max(1, y1 - y0), max(1, x1 - x0), 4))
        a[:] = [*color[:3], (color[3] if len(color) > 3 else 1) * alpha]
        self.put(x0, y0, a)

    def image(self, t, alpha):
        if t.rgba: return self.fill(self.rect(t), list(t.rgba.values()), alpha)
        if not t.tex or t.mark: return
        x0, y0, x1, y1 = self.span(self.rect(t))
        if x1 <= x0 or y1 <= y0 or x1 - x0 > 4000: return
        a = texture(t.tex)
        l, r, top, low = t.tc.values() if t.tc else (0, 1, 0, 1)
        H, W = a.shape[:2]
        im = Image.fromarray((a * 255).astype("uint8"))
        if l > r: im, l, r = im.transpose(Image.FLIP_LEFT_RIGHT), 1 - l, 1 - r
        im = im.resize((x1 - x0, y1 - y0), Image.BILINEAR, box=(l * W, top * H, max(r * W, l * W + 0.01), max(low * H, top * H + 0.01)))
        a = np.asarray(im, float) / 255
        if t.grey: a[..., :3] = (a[..., :3] * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
        if t.grad:
            way, *c = t.grad.values()
            c1, c2 = np.array(c[:4]), np.array(c[4:])
            v = np.linspace(1, 0, a.shape[0])[:, None, None] if way == "VERTICAL" else np.linspace(0, 1, a.shape[1])[None, :, None]
            a = a * (c1 * (1 - v) + c2 * v)
        elif t.vc: a = a * np.array(list(t.vc.values()))
        a[..., 3] *= alpha
        self.put(x0, y0, a.clip(0, 1), t.blend == "ADD")

    def text(self, t, alpha, scale):
        if not t.text or not len(t.pts): return
        base = tuple(t.tcol.values()) if t.tcol else (1, 1, 1)
        runs, color = [], base
        for piece in re.split(r"(\|c[0-9a-fA-F]{8}|\|r)", t.text):
            if piece.startswith("|c"): color = tuple(int(piece[i:i + 2], 16) / 255 for i in (4, 6, 8))
            elif piece == "|r": color = base
            elif piece: runs.append((piece, color))
        f = font(max(5, round(t.font * scale * self.k)))
        l, b, r, top = self.rect(t)
        if t.w or len(t.pts) > 1:
            room, cut = (r - l) * self.k, []
            for p, c in runs:
                while p and f.getlength(p) > room + 1: p = p[:-1]
                room -= f.getlength(p)
                cut.append((p, c))
            runs = cut
        width = sum(f.getlength(p) for p, _ in runs)
        anchor = [p[1] for p in t.pts.values()][:1]
        side = "L" if "LEFT" in anchor[0] else "R" if "RIGHT" in anchor[0] else "C"
        if (t.w or len(t.pts) > 1) and t.j: side = {"LEFT": "L", "RIGHT": "R"}.get(t.j, "C")
        x = {"L": (l - self.l) * self.k, "R": (r - self.l) * self.k - width, "C": ((l + r) / 2 - self.l) * self.k - width / 2}[side]
        y = (self.t - (b + top) / 2) * self.k
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        edge = max(1, round(0.8 * self.k * scale)) * (2 if t.outline == "THICKOUTLINE" else 1) if t.outline else 0
        for p, c in runs:
            d.text((x, y), p, font=f, anchor="lm", fill=tuple(int(v * 255) for v in c) + (255,), stroke_width=edge, stroke_fill=(0, 0, 0, 255))
            x += f.getlength(p)
        cut = im.getbbox()
        if cut: self.put(cut[0], cut[1], np.asarray(im.crop(cut), float) / 255 * [1, 1, 1, alpha])

    def edit(self, e, alpha, scale):
        l, b, r, t = self.rect(e)
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        ImageDraw.Draw(im).text(((l - self.l + 5) * self.k, (self.t - (b + t) / 2) * self.k), e.text, font=font(round(e.font * scale * self.k)), anchor="lm", fill=(255, 255, 255, 255))
        cut = im.getbbox()
        if cut: self.put(cut[0], cut[1], np.asarray(im.crop(cut), float) / 255 * [1, 1, 1, alpha])

    def save(self): return Image.fromarray((self.px.clip(0, 1) * 255).astype("uint8"))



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
    return Shot(lua, (l - 6, b - 6, r + 6, t + 6), k).save()


FIND = 'local ns, b = NS, NS.browse type_in(b.name, "%s") click(b.go) step(9) '
IMAGES = {
    "przedmioty": FIND % "" + 'b.list.open["x"] = true for i, r in ipairs(b.list.rows) do if r.e and r.e.name == "Saronite Bar" then click(r) break end end',
    "oferty": FIND % "saronite" + 'click(b.modes.offers) click(b.list.heads.unit) step(0.2) click(b.list.rows[2]) step(0.2) click(b.bar.buy) step(2)',
    "sprzedaz": 'local s = NS.sell click(NS.tabs[3]) putSell(1, 20, 60) step(9) click(s.under) type_in(s.num, "3")',
}

if __name__ == "__main__":
    DOCS.mkdir(exist_ok=True)
    for name, code in IMAGES.items(): shot(code).save(DOCS / f"{name}.png", optimize=True)
