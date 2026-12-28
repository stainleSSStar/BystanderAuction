-- BystanderAuction - zapytania do domu aukcyjnego, laczenie aukcji w wiersze, kupowanie
--
-- Klient zna naraz tylko jedna strone wynikow (50 aukcji), a kupic mozna tylko aukcje z tej strony.
-- Dlatego kazda strona jest zapamietywana, a przed zakupem addon wczytuje jeszcze raz strone,
-- na ktorej aukcja byla, i szuka na niej aukcji o identycznym przedmiocie, ilosci i cenie.
-- Jedno klikniecie gracza to zawsze najwyzej jeden zakup.
local _, ns = ...

local GetTime, pairs, ipairs, sort, min, max, floor = GetTime, pairs, ipairs, table.sort, math.min, math.max, math.floor
local GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems = GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems

local PER_PAGE = 50
local STALE = 1             -- tyle czekamy, gdy odpowiedz jest identyczna z poprzednia strona
local NAMES, OWNERS = 2, 0.7 -- tyle czekamy na dociagniecie nazw i sprzedawcow
local TIMEOUT, TRIES = 8, 3

local active                -- wczytywane wyszukiwanie
local live                  -- co jest teraz w kliencie: { scan, page, sig }
local wait                  -- wyslane zapytanie: { scan, page, sent, event, tries }
local find                  -- szukanie aukcji do kupienia: { scan, key, pages, at, done }
ns.lists = { bidder = {}, owner = {} }

---------------------------------------------------------------------------
-- Czytanie aukcji
---------------------------------------------------------------------------
local extra = {}            -- link -> poziom przedmiotu i cena u vendora

local function readOne(kind, i)
    local name, tex, count, quality, canUse, level, minBid, inc, buyout, bid, high, owner, sale = GetAuctionItemInfo(kind, i)
    if not name then return end
    local link = GetAuctionItemLink(kind, i)
    -- identyfikator bez numeru sztuki i poziomu gracza
    local item = link and link:match("item:(%-?%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*)") or name
    local x = extra[item]
    if not x and link then
        local known, _, _, ilvl, _, _, _, _, _, _, price = GetItemInfo(link)
        if known then
            x = { ilvl, price or 0 }
            extra[item] = x
        end
    end
    count = max(1, count or 1)
    local a = {
        kind = kind, name = name, tex = tex, count = count, quality = quality or 1, canUse = canUse and true or false,
        level = level or 0, buyout = buyout or 0, raw = bid or 0, high = high or nil, owner = owner, sale = sale,
        link = link, item = item, time = GetAuctionItemTimeLeft(kind, i) or 0, ilvl = x and x[1] or 0, vendor = x and x[2] or 0,
    }
    a.bid = a.raw > 0 and a.raw or minBid or 0              -- aktualna oferta albo cena startowa
    a.need = a.raw > 0 and a.raw + (inc or 0) or a.bid      -- tyle trzeba dac, zeby przebic
    a.unit = a.buyout > 0 and a.buyout / count or nil
    a.bidUnit = a.bid / count
    a.mine = kind == "owner" or owner == UnitName("player")
    a.key = table.concat({ item, count, a.buyout, a.need, a.high and 1 or 0, a.mine and 1 or 0, sale or 0 }, "|")
    return a
end

-- Zwraca aukcje, ile jest ich lacznie, liczbe bez nazwy, liczbe bez sprzedawcy, podpis strony.
local function readAll(kind)
    local batch, total = GetNumAuctionItems(kind)
    local list, sig, names, owners = {}, {}, 0, 0
    for i = 1, batch or 0 do
        local a = readOne(kind, i)
        if a then
            list[#list + 1] = a
            sig[#sig + 1] = a.key .. a.time
            if not a.owner then owners = owners + 1 end
        else
            names = names + 1
        end
    end
    return list, total or 0, names, owners, table.concat(sig, ";")
end

local function indexOf(kind, key)
    local first, count = nil, 0
    for i = 1, GetNumAuctionItems(kind) or 0 do
        local a = readOne(kind, i)
        if a and a.key == key then
            first = first or i
            count = count + 1
        end
    end
    return first, count
end

---------------------------------------------------------------------------
-- Wczytywanie stron
---------------------------------------------------------------------------
local function send(scan, page, tries)
    local q = scan.query
    -- najtansze najpierw, zeby limit stron nie ucial najlepszych cen; dalsze kolumny ustalaja kolejnosc remisow
    SortAuctionClearSort("list")
    SortAuctionSetSort("list", "quantity", true)
    SortAuctionSetSort("list", "name", false)
    SortAuctionSetSort("list", "minbidbuyout", false)
    wait = { scan = scan, page = page, sent = GetTime(), tries = tries or 1 }
    QueryAuctionItems(q.name, q.min, q.max, q.inv, q.class, q.sub, page, q.usable, q.quality)
end

function ns.NewScan(query)
    local scan = { query = query, pages = {}, total = 0, next = 0, limit = ns.db.pages }
    if find then find = nil end
    ns.CancelDeal()
    if active and not active.done then active.stopped = true end
    active = scan
    ns.dirty = true
    return scan
end

-- "loading", "limit" (jest wiecej stron), "stopped", "error" albo "done"
function ns.ScanState(scan)
    if scan.done then return "done" end
    if scan.error then return "error" end
    if scan.stopped or scan ~= active then return "stopped" end
    if scan.next >= scan.limit then return "limit" end
    return "loading"
end

function ns.StopScan(scan) scan.stopped = true ns.dirty = true end

function ns.MoreScan(scan)
    if scan.next >= scan.limit then scan.limit = scan.next + ns.db.pages end
    if active and active ~= scan and not active.done then active.stopped = true end
    scan.stopped, scan.error, active = nil, nil, scan
    ns.dirty = true
end

-- Wszystkie wczytane aukcje w kolejnosci stron.
function ns.Auctions(scan)
    local all = {}
    for p = 0, scan.last or -1 do
        for _, a in ipairs(scan.pages[p] or {}) do all[#all + 1] = a end
    end
    return all
end

local function findNext()
    local f = find
    if live and live.scan == f.scan and not f.force and indexOf("list", f.key) then
        find = nil
        return f.done(true)
    end
    f.force = nil
    f.at = f.at + 1
    if not f.pages[f.at] then
        find = nil
        f.done(false)
    end
end

-- force: nie ufaj temu, co klient pokazuje teraz, tylko pobierz strone od nowa
local function locate(scan, key, force, done)
    local pages, seen = {}, {}
    local function add(p)
        if p >= 0 and p <= max(0, math.ceil(scan.total / PER_PAGE) - 1) and not seen[p] and #pages < 6 then
            seen[p] = true
            pages[#pages + 1] = p
        end
    end
    if live and live.scan == scan then
        for _, a in ipairs(scan.pages[live.page] or {}) do if a.key == key then add(live.page) break end end
    end
    for p = 0, scan.last or -1 do
        for _, a in ipairs(scan.pages[p] or {}) do if a.key == key then add(p) break end end
    end
    -- po cudzych zakupach aukcja mogla sie przesunac na sasiednia strone
    for i = 1, #pages do add(pages[i] - 1) add(pages[i] + 1) end
    find = { scan = scan, key = key, pages = pages, at = 0, done = done, force = force }
    findNext()
end

local function accept(list, total, sig)
    local scan, page = wait.scan, wait.page
    wait = nil
    live = { scan = scan, page = page, sig = sig }
    scan.pages[page], scan.total, scan.last = list, total, max(scan.last or 0, page)
    if page == scan.next then
        scan.next = page + 1
        if #list == 0 or scan.next * PER_PAGE >= total then scan.done = true end
    end
    ns.dirty = ns.dirty or (scan.done and true or "page")
    if find and find.scan == scan then findNext() end
end

local function answer()
    local now = GetTime()
    if not wait.event then
        if now - wait.sent < TIMEOUT then return end
        if wait.tries < TRIES then
            if CanSendAuctionQuery("list") then send(wait.scan, wait.page, wait.tries + 1) end
            return
        end
        wait.scan.error, wait = true, nil
        ns.dirty = true
        if find then
            local f = find
            find = nil
            f.done(false)
        end
        return
    end
    local list, total, names, owners, sig = readAll("list")
    -- spozniona wiadomosc o poprzedniej stronie wyglada jak odpowiedz; ale 50 takich samych aukcji
    -- na dwoch kolejnych stronach tez sie zdarza, wiec po chwili uznajemy ja za prawdziwa
    -- (przed pierwsza odpowiedzia "poprzednia strona" jest pusta)
    if sig == (live and live.sig or "") and (now - wait.sent < STALE or not CanSendAuctionQuery("list")) then return end
    if names > 0 and now - wait.event < NAMES then return end
    if owners > 0 and now - wait.event < OWNERS then return end
    accept(list, total, sig)
end

function ns.ListEvent()
    if wait then
        wait.event = wait.event or GetTime()
    elseif live then
        live.changed = true
    end
end

-- Dopisuje sprzedawcow i zmiany po zakupie na stronie, ktora klient ma teraz.
local function reread()
    live.changed = nil
    local list, total, names, _, sig = readAll("list")
    if names > 0 then return end
    live.scan.pages[live.page], live.scan.total, live.sig = list, total, sig
    ns.dirty = true
end

---------------------------------------------------------------------------
-- Kupowanie i licytowanie
---------------------------------------------------------------------------
-- ns.deal = { offer, price, buyout, scan, phase, bought }
-- phase: find (szukam aukcji), ready (czekam na klikniecie), sent (czekam na serwer), settle (czekam na odswiezenie listy)
function ns.Note(text)
    ns.note, ns.noteEnd = text, GetTime() + 8
    ns.dirty = true
end

function ns.CanAfford(o, price)
    -- wlasna wczesniejsza oferta wraca do nas, wiec wystarczy doplata
    return GetMoney() + (o.high and o.kind ~= "owner" and o.raw or 0) >= price
end

local function dealFind(force)
    local d = ns.deal
    d.phase = "find"
    ns.dirty = true
    local function done(found)
        if ns.deal ~= d then return end
        if found then
            d.phase = "ready"
            ns.dirty = true
        else
            ns.deal = nil
            ns.Note(d.bought > 0 and ("Kupiono: %d. Wiecej takich aukcji juz nie ma."):format(d.bought)
                or "Tej aukcji juz nie ma albo zmienila sie cena.")
        end
    end
    if d.scan then locate(d.scan, d.offer.key, force, done) else done(indexOf(d.offer.kind, d.offer.key)) end
end

-- scan: wyszukiwanie, z ktorego pochodzi oferta; bez niego oferta jest z listy "moje licytacje"
function ns.StartDeal(offer, price, buyout, scan)
    ns.CancelDeal()
    ns.deal = { offer = offer, price = price, buyout = buyout, scan = scan, bought = 0, at = 0 }
    dealFind()
end

function ns.CancelDeal()
    -- wyslanego zakupu nie da sie cofnac, wiec czekamy na odpowiedz serwera
    if not ns.deal or ns.deal.phase == "sent" then return end
    ns.deal, find = nil, nil
    ns.dirty = true
end

function ns.DealReady()
    local d = ns.deal
    return d and d.phase == "ready" and GetTime() >= d.at and ns.CanAfford(d.offer, d.price)
end

-- Tylko z klikniecia gracza.
function ns.ConfirmDeal()
    if not ns.DealReady() then return end
    local d = ns.deal
    local kind = d.offer.kind
    local i, count = nil, 0
    if wait == nil and (not d.scan or live and live.scan == d.scan) then i, count = indexOf(kind, d.offer.key) end
    if not i then return dealFind(true) end
    d.phase, d.count, d.sent = "sent", count, GetTime()
    ns.dirty = true
    PlaceAuctionBid(kind, i, d.price)
end

function ns.DealResult(ok, msg)
    local d = ns.deal
    if not d or d.phase ~= "sent" then return end
    if not ok then
        ns.Note("|cffff4040" .. msg .. "|r")
        return dealFind(true)
    end
    d.bought = d.bought + 1
    d.at = GetTime() + 0.5              -- przypadkowe podwojne klikniecie nie kupi drugiej aukcji
    d.phase, d.settle = "settle", GetTime() + 1.5
    ns.dirty = true
end

local function dealTick()
    local d, now = ns.deal, GetTime()
    if d.phase == "sent" and now - d.sent > 6 then
        d.phase = "failed"
        ns.CancelDeal()
        ns.Note("|cffff4040Serwer nie odpowiedzial. Sprawdz poczte i swoje licytacje, zanim sprobujesz ponownie.|r")
        if live then live.changed = true end
    elseif d.phase == "settle" then
        local _, count = indexOf(d.offer.kind, d.offer.key)
        local gone = count < d.count
        if not gone and now < d.settle then return end
        if not d.scan then GetBidderAuctionItems(0) elseif gone then reread() end
        if d.buyout and d.scan and d.bought < d.offer.n then
            dealFind(not gone)
        else
            d.phase = "done"
            ns.CancelDeal()
            if d.scan then
                ns.After("bids", 1, function() if ns.shown then GetBidderAuctionItems(0) end end)
                -- klient nie odswiezyl listy: pobieramy strone, zeby kupiona aukcja z niej zniknela
                if not gone and live and live.scan == d.scan then ns.refetch = { d.scan, live.page } end
            end
            ns.Note(d.buyout and ("Kupiono: %d."):format(d.bought) or "Oferta przyjeta.")
        end
    elseif d.phase == "ready" and not d.told and now >= d.at then
        d.told = true
        ns.dirty = true
    elseif d.phase ~= "ready" then
        d.told = nil
    end
end

-- Wolane co 0.1 s, gdy okno jest otwarte.
function ns.Tick()
    if wait then answer() end
    if live and live.changed and not wait then reread() end
    if ns.deal then dealTick() end
    if ns.note and GetTime() > ns.noteEnd then
        ns.note = nil
        ns.dirty = true
    end
    if wait or not CanSendAuctionQuery("list") then return end
    if find then
        send(find.scan, find.pages[find.at])
    elseif ns.refetch then
        send(ns.refetch[1], ns.refetch[2])
        ns.refetch = nil
    elseif active and not ns.deal and ns.ScanState(active) == "loading" then
        send(active, active.next)
    end
end

-- Po odejsciu od aukcjonera strona w kliencie przepada.
function ns.ResetScan()
    if active and not active.done then active.stopped = true end
    if ns.deal then ns.deal.phase = "done" end
    ns.CancelDeal()
    live, wait, find, ns.refetch = nil, nil, nil, nil
end

---------------------------------------------------------------------------
-- Wlasne licytacje i aukcje
---------------------------------------------------------------------------
function ns.OwnEvent(kind)
    ns.lists[kind] = (readAll(kind))
    ns.dirty = true
end

-- Anuluje jedna aukcje z identycznych. Tylko z klikniecia gracza.
function ns.CancelOwn(offer)
    local i = indexOf("owner", offer.key)
    if not i or not CanCancelAuction(i) then ns.Note("Tej aukcji nie mozna juz anulowac.") return end
    CancelAuction(i)
    ns.After("owned", 1, function() if ns.shown then GetOwnerAuctionItems(0) end end)
    return true
end

---------------------------------------------------------------------------
-- Filtry i laczenie w wiersze
---------------------------------------------------------------------------
local function pass(a, f)
    if f.usable and not a.canUse then return end
    if f.buyout and not a.unit then return end
    if f.mine and a.mine then return end
    if f.vendor and not (a.unit and a.unit < a.vendor) then return end
    if f.exact and a.name:lower() ~= f.exact then return end
    if f.text and not a.name:lower():find(f.text, 1, true) then return end
    if f.owner and not (a.owner and a.owner:lower():find(f.owner, 1, true)) then return end
    if f.minStack and a.count < f.minStack then return end
    if f.maxStack and a.count > f.maxStack then return end
    if f.maxUnit and not (a.unit and a.unit <= f.maxUnit) then return end
    return true
end

-- Tanszy za sztuke pierwszy, bez ceny wykupu na koncu.
local function cheaper(a, b)
    if a.unit ~= b.unit then
        if not a.unit or not b.unit then return a.unit ~= nil end
        return a.unit < b.unit
    end
    if a.bidUnit ~= b.bidUnit then return a.bidUnit < b.bidUnit end
    if a.count ~= b.count then return a.count > b.count end
    return a.id < b.id
end

local function addOwner(e, name)
    if not name or e.owners[name] then return end
    e.owners[name] = true
    e.numOwners = e.numOwners + 1
    e.owner = e.owner or name
end

local function finish(e)
    if e.numOwners > 1 then e.owner = e.owner .. " +" .. e.numOwners - 1 end
end

-- value(e): wartosc kolumny do sortowania. Zwraca wiersze, mape id -> oferta, liczbe aukcji po filtrach.
function ns.Group(list, mode, filter, open, value, desc)
    local offers, byKey, shown = {}, {}, 0
    for _, a in ipairs(list) do
        if pass(a, filter) then
            shown = shown + 1
            local id = mode == "all" and a.key .. "#" .. shown or a.key
            local o = byKey[id]
            if not o then
                o = {}
                for k, v in pairs(a) do o[k] = v end
                o.id, o.n, o.owners, o.numOwners, o.owner = id, 0, {}, 0, nil
                byKey[id] = o
                offers[#offers + 1] = o
            end
            o.n = o.n + 1
            o.units = o.n * o.count
            o.time = min(o.time, a.time)
            addOwner(o, a.owner)
        end
    end
    for _, o in ipairs(offers) do finish(o) end

    local rows = offers
    if mode == "items" then
        local byItem = {}
        rows = {}
        sort(offers, cheaper)
        for _, o in ipairs(offers) do
            local g = byItem[o.item]
            if not g then
                g = { id = "i" .. o.item, best = o, offers = {}, n = 0, units = 0, owners = {}, numOwners = 0, low = o.count, count = o.count }
                -- pola najtanszej oferty: to jej cene widac w wierszu
                for _, k in ipairs({ "name", "tex", "quality", "canUse", "level", "ilvl", "vendor", "link", "item", "unit", "buyout", "bid", "bidUnit", "time", "high", "kind", "mine", "raw" }) do g[k] = o[k] end
                byItem[o.item] = g
                rows[#rows + 1] = g
            end
            g.offers[#g.offers + 1] = o
            g.n, g.units = g.n + o.n, g.units + o.units
            g.low, g.count = min(g.low, o.count), max(g.count, o.count)
            for name in pairs(o.owners) do addOwner(g, name) end
        end
        for _, g in ipairs(rows) do finish(g) end
    end

    sort(rows, function(a, b)
        local x, y = value(a), value(b)
        if x ~= y then
            if x == nil or y == nil then return x ~= nil end
            if desc then return x > y end
            return x < y
        end
        if a.name ~= b.name then return a.name < b.name end
        return cheaper(a, b)
    end)

    if mode ~= "items" then return rows, byKey, shown end
    local out = {}
    for _, g in ipairs(rows) do
        out[#out + 1] = g
        if #g.offers > 1 and open[g.item] then
            for _, o in ipairs(g.offers) do
                o.child = true
                out[#out + 1] = o
            end
        end
    end
    return out, byKey, shown
end
