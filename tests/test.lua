local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local b, list, bar = ns.browse, ns.browse.list, ns.browse.bar
local function find(name) type_in(b.name, name) click(b.go) end
local function row(l, i) local r = l.rows[i] return r and r.shown and r or nil end
local function cell(l, i, key) return plain(row(l, i).cells[key].text) end
local function mode(m) click(b.modes[m]) step(0.2) end

--== wszystkie strony wczytuja sie same, 130 aukcji po 1 sztuce to jeden wiersz
for i = 1, 130 do auction(1, 1, 700 + (i > 100 and 50 or 0), "Spamer") end
auction(1, 20, 12000, "Hurt") auction(5, 1, 3000, "Inny")
open() assert(ns.win.shown) eq(BLIZZ, 0) eq(ns.tab, 1)
find("saronite") step(3)
eq(#SENT, 3) eq(SENT[3].page, 2) eq(SENT[1].quality, -1) eq(ns.ScanState(b.scan), "done") eq(#ns.Auctions(b.scan), 132)
eq(#list.data, 2) eq(cell(list, 2, "name"), "Saronite Ore") eq(cell(list, 2, "n"), "131") eq(cell(list, 2, "count"), "1-20") eq(cell(list, 2, "units"), "150")
eq(cell(list, 2, "unit"), "6s") eq(cell(list, 2, "buyout"), "1g 20s") eq(cell(list, 2, "owner"), "Hurt +1")
click(list.rows[2]) step(0.2) eq(#list.data, 5) eq(cell(list, 3, "n"), "1") eq(cell(list, 4, "n"), "100") eq(cell(list, 4, "unit"), "7s") eq(cell(list, 5, "n"), "30")
eq(plain(bar.line.text), "za szt. 6s   za stack 1g 20s")
click(list.rows[2]) step(0.2) eq(#list.data, 2)
mode("offers") eq(#list.data, 4) mode("all") eq(#list.data, 132) eq(plain(b.status.text), "Wczytano 132 z 132")
eq(b.scanButton.shown, false)
-- przewijanie nie wychodzi poza liste
for _ = 1, 200 do list.scripts.OnMouseWheel(list, -1) end eq(list.offset, 132 - list:Visible()) eq(list.rows[list:Visible()].shown, true)
SHIFT = true for _ = 1, 50 do list.scripts.OnMouseWheel(list, 1) end SHIFT = false eq(list.offset, 0)
CTRL = true list.scripts.OnMouseWheel(list, -1) CTRL = false eq(ns.db.rowH, 17) assert(list:Visible() >= 21)

--== filtry dzialaja od razu, bez nowego zapytania
auction(1, 1, 700, "Spamer") auction(1, 20, 12000, "Hurt") auction(1, 10, 0, "Aukcjoner", { min = 100 }) auction(5, 5, 9000, "Tani") auction(5, 1, 4000, "Ja") auction(4, 1, 5000000, "Kowal", { use = false })
open() ns.db.mode = "offers" find("") step(1) eq(#list.data, 6) local n = #SENT
click(b.usable) step(0.2) eq(#list.data, 5) assert(plain(b.status.text):find("Zmieniono warunki")) eq(b.go.lit, true) click(b.usable)
click(b.buyout) step(0.2) eq(#list.data, 5) click(b.buyout)
click(b.mine) step(0.2) eq(#list.data, 5) click(b.mine)
click(b.vendor) step(0.2) eq(#list.data, 1) eq(cell(list, 1, "owner"), "Tani") click(b.vendor)
type_in(b.minStack, "2") step(0.2) eq(#list.data, 3) type_in(b.maxStack, "10") step(0.2) eq(#list.data, 2) type_in(b.minStack, "") type_in(b.maxStack, "")
type_in(b.owner, "HUR") step(0.2) eq(#list.data, 1) type_in(b.owner, "") type_in(b.text, "bar") step(0.2) eq(#list.data, 2) type_in(b.text, "")
type_in(b.maxUnit.boxes[2], "6") step(0.2) eq(#list.data, 1) type_in(b.maxUnit.boxes[2], "")
type_in(b.text, "xyz") step(0.2) eq(list.empty.text, "Filtry ukrywaja wszystkie wczytane aukcje.") eq(#SENT, n)
click(b.clear) step(0.2) eq(#list.data, 6) eq(b.text:GetText(), "")
-- dokladna nazwa po prawym kliknieciu
click(list.rows[1], "RightButton") step(1) eq(b.exact.value, true) eq(SENT[#SENT].name, INFO[5][1] == "Saronite Bar" and list.data[1].name)
-- warunki dla serwera
click(b.clear) type_in(b.min, "70") type_in(b.max, "80") click(b.usable) click(b.qualityButton) click(ns.menu.items[4]) eq(b.quality, 2)
click(b.cats.rows[2]) click(b.cats.rows[4]) eq(b.cats.rows[5].label.text, "Head") eq(b.cats.rows[6].label.text, "Feet") click(b.cats.rows[6]) click(b.go) step(1)
local q = SENT[#SENT] eq(q.min, "70") eq(q.max, "80") eq(q.usable, 1) eq(q.quality, 2) eq(q.class, 2) eq(q.sub, 2) eq(q.inv, 3) eq(b.go.lit, false)
click(b.cats.rows[6]) eq(b.cat.inv, nil) eq(b.cat.sub, 2) click(b.cats.rows[2]) eq(b.cat.class, nil)

--== sortowanie: bez ceny wykupu zawsze na koncu
auction(1, 1, 700, "A") auction(2, 1, 0, "B", { min = 5 }) auction(3, 2, 300, "C")
open() find("") step(1)
click(list.heads.unit) step(0.2) eq(cell(list, 1, "name"), "Frost Lotus") eq(cell(list, 3, "name"), "Titanium Ore") eq(cell(list, 3, "unit"), "-")
click(list.heads.unit) step(0.2) eq(cell(list, 1, "name"), "Saronite Ore") eq(cell(list, 3, "name"), "Titanium Ore") eq(ns.db.sort.browse.desc, true)

--== szerokosc i wybor kolumn
auction(1, 1, 700, "A") open() find("") step(1)
local grip = list.heads.unit.grip local w, name = list.heads.unit.w, list.heads.name.w
CX = 600 grip.scripts.OnMouseDown(grip) CX = 570 step(0.1) eq(list.heads.unit.w, w + 30) eq(list.heads.name.w, name - 30)
CX = -5000 step(0.1) eq(list.heads.name.w, 110) CX = 5000 step(0.1) eq(list.heads.unit.w, 20) CX = 590 step(0.1) grip.scripts.OnMouseUp(grip) CX = 100 step(0.1)
eq(ns.db.cols.browse.unit, w + 10) grip.scripts.OnDoubleClick(grip) eq(list.heads.unit.w, w)
click(list.heads.name, "RightButton") local items = ns.menu.items eq(items[2].label.text, "iLvl") eq(items[2].item.checked, false) click(items[2]) step(0.2) eq(list.heads.ilvl.shown, true) eq(cell(list, 1, "ilvl"), "75")
click(items[11]) eq(items[11].item.checked, false) eq(list.heads.owner.shown, false)
-- waskie okno: kolumny zwezaja sie, nazwa zostaje
ns.db.width = 780 ns.db.cols.browse.unit = 400 ns.ResetWindow() ns.win:SetWidth(780) step(0.2) assert(list.fit < 1) assert(list.heads.name.w >= 110)
ns.win.w = 1100 step(0.2) assert(list.heads.name.w > 110)
click(b.sideButton) step(0.2) eq(b.side.shown, false) step(2) eq(ns.menu.shown, false)

--== zakup: strona wczytana ponownie, jedno klikniecie to jedna aukcja
for i = 1, 60 do auction(1, 1, 700, "Spamer") end for i = 1, 60 do auction(2, 1, 9000, "Tytan") end
open() ns.db.mode = "offers" find("ore") step(3) eq(#SENT, 3) eq(#list.data, 2)
click(list.rows[1]) step(0.2) eq(bar.name.text, "Saronite Ore") eq(plain(bar.line.text), "cena 7s   takich aukcji: 60")
click(bar.buy) step(0.1) eq(ns.deal.phase, "find") eq(#PLACED, 0) step(1) eq(ns.deal.phase, "ready") eq(SENT[4].page, 0) eq(plain(bar.buy.label.text), "Kup za 7s")
click(bar.buy) click(bar.buy) eq(#PLACED, 1) step(0.3) click(bar.buy) eq(#PLACED, 1, "za szybkie drugie klikniecie") step(1.5)
eq(MONEY, 1000000 - 700) eq(PLACED[1].price, 700) assert(bar.line.text:find("Kupiono 1, zostalo takich: 59"))
for i = 2, 60 do step(1.2) assert(click(bar.buy), "zakup " .. i) end step(3)
eq(#PLACED, 60) eq(MONEY, 1000000 - 42000) eq(ns.deal, nil) eq(ns.note, "Kupiono: 60.") eq(#AH, 60)
for _, p in ipairs(PLACED) do assert(p.item == 1 and p.price == 700) end
step(1) eq(#list.data, 1, "kupione znikly z listy")

--== zakup, gdy klient nie odswieza listy, a kto inny kupuje pierwszy
SHRINK = false for i = 1, 3 do auction(1, 1, 700, "Spamer") end auction(1, 1, 800, "Drogi")
open() ns.db.mode = "offers" find("ore") step(1) local r = list.data[1].unit == 700 and 1 or 2
click(list.rows[r]) step(0.2) click(bar.buy) step(0.2) click(bar.buy) step(3) eq(#PLACED, 1) eq(ns.deal.phase, "ready")
table.remove(AH, 1) click(bar.buy) step(3) eq(ns.deal.phase, "ready") eq(#PLACED, 2) assert(ns.note:find("not found")) eq(MONEY, 1000000 - 700)
click(bar.buy) step(3) eq(#PLACED, 3) eq(ns.deal, nil) eq(#AH, 1) eq(MONEY, 1000000 - 1400) eq(#list.data, 1)
-- aukcja znikla calkiem
click(list.rows[1]) step(0.2) click(bar.buy) step(0.2) AH = {} click(bar.buy) step(3) eq(ns.deal, nil) assert(ns.note:find("nie ma albo zmienila sie cena")) eq(MONEY, 1000000 - 1400)

--== zmiana ceny: nie kupujemy drozej
auction(1, 1, 700, "Spamer") for i = 1, 60 do auction(2, 1, 800 + i, "X") end
open() ns.db.mode = "offers" find("ore") step(3) click(list.rows[1]) step(0.2) AH[1].buy = 90000 click(bar.buy) step(4) eq(ns.deal, nil) eq(#PLACED, 0)

--== brak zlota, brak odpowiedzi, anulowanie
auction(1, 1, 700, "Spamer") auction(2, 1, 5000000, "X") open() find("ore") step(1)
click(list.rows[2]) step(0.2) eq(click(bar.buy), false) click(list.rows[1]) step(0.2) click(bar.buy) step(0.2) click(bar.bidButton) step(0.2) eq(ns.deal, nil)
SILENT = true click(bar.buy) step(0.2) click(bar.buy) step(1) eq(click(bar.bidButton), false) step(7) eq(ns.deal, nil) assert(ns.note:find("nie odpowiedzial")) eq(#PLACED, 1)

--== licytacja
auction(1, 1, 1000, "Spamer", { min = 100 }) auction(2, 1, 0, "X", { min = 300, bid = 400 }) auction(3, 1, 500, "Ja") open() find("") step(1)
click(list.rows[2]) step(0.2) eq(bar.bid:Get(), 100) type_in(bar.bid.boxes[3], "50") type_in(bar.bid.boxes[2], "") step(0.2) eq(click(bar.bidButton), false)
type_in(bar.bid.boxes[2], "2") step(0.2) click(bar.bidButton) step(0.2) eq(plain(bar.buy.label.text), "Licytuj 2s 50c") click(bar.buy) step(3)
eq(PLACED[1].price, 250) eq(ns.note, "Oferta przyjeta.") eq(cell(list, 2, "bid"), "* 2s 50c") click(list.rows[2]) step(0.2) eq(click(bar.bidButton), false)
click(list.rows[3]) step(0.2) eq(bar.bid:Get(), 420) eq(click(bar.buy), false) click(list.rows[1]) step(0.2) eq(click(bar.bidButton), false) eq(click(bar.buy), false)
-- moje licytacje: widac stan i mozna wykupic
click(ns.tabs[2]) step(0.3) local bids = ns.bids eq(#bids.list.data, 1) eq(cell(bids.list, 1, "status"), "wygrywasz")
AH[1].high, AH[1].bid = false, 300 GetBidderAuctionItems(0) step(0.5) eq(cell(bids.list, 1, "status"), "przebity")
click(bids.list.rows[1]) step(0.2) eq(bids.bar.bid:Get(), 315) click(bids.bar.buy) step(0.2) click(bids.bar.buy) step(3) eq(PLACED[2].price, 1000) eq(#bids.list.data, 0)

--== spoznione wiadomosci, brak sprzedawcow i nazw, identyczne strony
STALE = true OWNERLAG = true for i = 1, 160 do auction(1, 1, 700, "Spamer") end
open() find("ore") step(12) eq(#ns.Auctions(b.scan), 160) eq(b.scan.pages[0][1].owner, "Spamer") eq(cell(list, 1, "owner"), "Spamer") eq(#list.data, 1)
OWNERLAG = false NAMELAG = true for i = 1, 60 do auction(2, 1, 100 + i, "T") end find("titanium") step(6) eq(#ns.Auctions(b.scan), 60) for _, a in ipairs(ns.Auctions(b.scan)) do eq(a.name, "Titanium Ore") end

--== serwer milczy: ponowienie, a potem przycisk Ponow
auction(1, 1, 700, "A") open() DEAF = 1 find("ore") step(12) eq(ns.ScanState(b.scan), "done") eq(#list.data, 1)
DEAF = 3 find("saro") step(40) eq(ns.ScanState(b.scan), "error") eq(b.scanButton.label.text, "Ponow") click(b.scanButton) step(2) eq(ns.ScanState(b.scan), "done")

--== limit stron, zatrzymanie i wczytanie reszty
for i = 1, 620 do auction(1, 1, 700 + i, "A") end open() ns.db.pages = 10 find("ore") step(1) eq(b.scanButton.label.text, "Zatrzymaj") click(b.scanButton) step(3)
local got = #ns.Auctions(b.scan) assert(got > 0 and got < 500) eq(b.scanButton.label.text, "Wczytaj wiecej") click(b.scanButton) step(9) eq(#ns.Auctions(b.scan), 500)
eq(ns.ScanState(b.scan), "limit") click(b.scanButton) step(5) eq(#ns.Auctions(b.scan), 620) eq(b.scanButton.shown, false)

--== zamkniecie i ponowne otwarcie; zakup po powrocie szuka strony od nowa
auction(1, 1, 700, "A") open() find("ore") step(1) close() eq(ns.win.shown, false) eq(TABSHOWN, false) step(2) open() step(1) eq(#list.data, 1) click(list.rows[1]) step(0.2) eq(#SENT, 1)
click(bar.buy) step(1) eq(#SENT, 2) eq(ns.deal.phase, "ready") ns.win:Hide() eq(ns.deal, nil) eq(CLOSED, 2)
-- okno gry
open() local c = CLOSED ns.OpenBlizzard() eq(BLIZZ, 1) eq(CLOSED, c) eq(ns.win.shown, false) close()
SlashCmdList.BYSTANDERAUCTION("okno") open() eq(BLIZZ, 2) eq(ns.win.shown, false) SlashCmdList.BYSTANDERAUCTION("okno") open() eq(BLIZZ, 2) eq(ns.win.shown, true)
SlashCmdList.BYSTANDERAUCTION("reset") SlashCmdList.BYSTANDERAUCTION("")

--== shift + klik i podglad na postaci
auction(1, 1, 700, "A") open() StackSplitFrame.shown = true ChatEdit_InsertLink(link(2)) step(0.1) eq(b.name:GetText(), "Titanium Ore") eq(StackSplitFrame.shown, false)
CHATOPEN = true ChatEdit_InsertLink(link(1)) eq(b.name:GetText(), "Titanium Ore") CHATOPEN = false
find("ore") step(1) CVARS.auctionDisplayOnCharacter = "1" click(list.rows[1]) eq(#DRESSED, 1) MODIFIED = true click(list.rows[1]) eq(#DRESSED, 1) eq(b.name:GetText(), "Saronite Ore")
list.rows[1].scripts.OnEnter(list.rows[1]) assert(plain(table.concat(TIP, "\n")):find("Wykup za sztuke: 7s"))

--== opcje
open() for i = 1, 6 do click(({ ns.win:GetChildren() })[3]) if not ns.menu.shown then click(({ ns.win:GetChildren() })[3]) end click(ns.menu.items[i]) step(0.1) end
eq(ns.db.rowH, 20) eq(math.floor(ns.db.scale * 100 + 0.5), 110) eq(ns.db.pages, 100) eq(ns.db.side, false) eq(ns.db.market, false) eq(CVARS.auctionDisplayOnCharacter, "1")

--== sprzedaz: podpowiedz ceny, przeliczanie, wystawianie
local s = ns.sell auction(1, 20, 12000, "Hurt") auction(1, 1, 700, "Spamer") auction(1, 5, 2500, "Ja") auction(5, 1, 100, "Inny")
open() click(ns.tabs[3]) eq(TABSHOWN, true) eq(s.post.on, true) step(0.3) eq(s.post.on, false) eq(#s.owned.data, 1)
putSell(1, 20, 45) step(2) eq(s.view, "market") eq(#s.market.data, 3) eq(s.stack:GetText(), "20") eq(s.bid:Get(), 750) eq(s.buy:Get(), 0) assert(s.warn.text:find("Bez ceny"))
assert(plain(s.low.text):find("6s za szt. %(Hurt%)")) click(s.under) step(0.2) eq(s.buy:Get(), 599) eq(s.bid:Get(), 569)
click(s.byStack) step(0.2) eq(s.buy:Get(), 11980) click(s.under) step(0.2) eq(s.buy:Get(), 11999) click(s.byUnit) step(0.2) eq(s.buy:Get(), 600)
type_in(s.buy.boxes[2], "4") type_in(s.buy.boxes[3], "") step(0.2) eq(s.warn.text, "Cena wykupu jest nizsza od startowej.") eq(click(s.post), false)
s.bid:Set(300) ns.dirty = true step(0.2) eq(s.warn.text, "Uwaga: vendor zaplaci wiecej.") click(s.market.rows[2]) step(0.2) eq(s.buy:Get(), 599)
type_in(s.num, "3") step(0.2) eq(s.warn.text, "Nie masz tylu sztuk.") click(s.numMax) step(0.2) eq(s.num:GetText(), "2") type_in(s.stack, "5") click(s.numMax) step(0.2) eq(s.num:GetText(), "9")
click(s.times[3]) step(0.2) eq(s.post.label.text, "Wystaw 9 aukcji") click(s.post) local p = POSTED[1] eq(p[1], 569 * 5) eq(p[2], 599 * 5) eq(p[3], 3) eq(p[4], 5) eq(p[5], 9)
step(3) eq(s.post.on, false) click(s.viewOwned) step(0.2) eq(#s.owned.data, 2)
-- pamietana cena
putSell(1, 10, 10) step(1) eq(s.buy:Get(), 599) eq(s.bid:Get(), 569)

--== anulowanie z potwierdzeniem, sprzedane aukcje
local s = ns.sell auction(1, 1, 700, "Ja") auction(1, 1, 700, "Ja") auction(2, 1, 9000, "Ja", { bid = 4000, bidder = "Kupiec" }) auction(3, 1, 500, "Ja", { sale = 1, bidder = "Kupiec", bid = 500, time = 1800 })
open() click(ns.tabs[3]) step(0.5) eq(#s.owned.data, 3) eq(cell(s.owned, 1, "time"), "za 30m") eq(cell(s.owned, 1, "buyer"), "sprzedane") eq(plain(s.status.text), "Aukcji: 3, sprzedanych: 1 za 5s")
click(s.owned.rows[1]) step(0.2) eq(click(s.cancel), false)
click(s.owned.rows[2]) step(0.2) click(s.cancel) step(0.2) eq(#CANCELLED, 0) eq(s.cancel.label.text, "Na pewno anulowac?") click(s.cancel) step(2) eq(#CANCELLED, 1) eq(#ns.lists.owner, 3)
click(s.owned.rows[3]) step(0.2) click(s.cancel) step(0.2) eq(plain(s.cancel.label.text), "Na pewno? + 2s") click(s.owned.rows[2]) step(0.2) eq(s.cancel.label.text, "Anuluj aukcje") eq(#CANCELLED, 1)

--== tysiace aukcji: lista rosnie na biezaco, a na koncu jest cala
for i = 1, 4000 do auction(1 + i % 3, 1 + i % 20, 700 + i, "S" .. i % 40) end open() ns.db.pages = 10000 find("") local t = os.clock() step(60) assert(os.clock() - t < 60)
eq(#ns.Auctions(b.scan), 4000) eq(ns.ScanState(b.scan), "done") eq(#list.data, 3) eq(plain(b.status.text), "Wczytano 4000 z 4000, wierszy: 3")
