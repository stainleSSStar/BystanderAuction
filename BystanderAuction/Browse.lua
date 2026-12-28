-- BystanderAuction - zakladki Szukaj i Moje licytacje
local _, ns = ...

local ipairs, min, max = ipairs, math.min, math.max
local SIDE, CAT_H = 168, 17

---------------------------------------------------------------------------
-- Pasek zakupu pod lista
---------------------------------------------------------------------------
-- selected(): wybrana oferta albo nil; scan(): wyszukiwanie, z ktorego pochodzi (nil = moje licytacje)
function ns.NewBuyBar(parent, selected, scan)
    local bar = CreateFrame("Frame", nil, parent)
    ns.Skin(bar, 0.55)
    bar:SetHeight(44)
    bar.icon = bar:CreateTexture(nil, "ARTWORK")
    bar.icon:SetWidth(32)
    bar.icon:SetHeight(32)
    bar.icon:SetPoint("LEFT", 6, 0)
    bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    bar.name = ns.Text(bar, 13)
    bar.name:SetPoint("TOPLEFT", 46, -7)
    bar.name:SetHeight(15)
    bar.line = ns.Text(bar, 12)
    bar.line:SetPoint("TOPLEFT", 46, -24)
    bar.line:SetHeight(14)
    bar.line:SetTextColor(0.75, 0.75, 0.75)

    bar.buy = ns.Button(bar, 150, "Kup teraz", function()
        local o = selected()
        if ns.deal then ns.ConfirmDeal() elseif o then ns.StartDeal(o, o.buyout, true, scan()) end
    end)
    bar.buy:SetPoint("RIGHT", -6, 0)
    bar.bidButton = ns.Button(bar, 66, "Licytuj", function()
        if ns.deal then return ns.CancelDeal() end
        local o = selected()
        if not o then return end
        local price = bar.bid:Get()
        -- oferta rowna cenie wykupu albo wyzsza to po prostu wykup
        if o.buyout > 0 and price >= o.buyout then ns.StartDeal(o, o.buyout, true, scan()) else ns.StartDeal(o, price, false, scan()) end
    end)
    bar.bidButton:SetPoint("RIGHT", bar.buy, "LEFT", -6, 0)
    bar.bid = ns.MoneyEdit(bar, function() ns.dirty = true end)
    bar.bid:SetPoint("RIGHT", bar.bidButton, "LEFT", -4, 0)

    function bar:Update()
        local d, o = ns.deal, selected()
        if d then o = d.offer end
        if not o then
            self.icon:Hide()
            self.bid:Hide()
            self.id = nil
            self.name:SetText("Wybierz aukcje z listy")
            self.name:SetTextColor(0.55, 0.55, 0.55)
            self.line:SetText("")
            self.buy:Set("Kup teraz", false)
            self.bidButton:Set("Licytuj", false)
            return
        end
        ns.SetIcon(self.icon, o.tex)
        self.icon:Show()
        self.name:SetText(o.name .. (o.count > 1 and " x" .. o.count or ""))
        self.name:SetTextColor(ns.QualityColor(o.quality))
        if d then
            self.id = nil
            self.bid:Hide()
            local left = o.n - d.bought
            local text = d.buyout and "Potwierdz zakup jednej aukcji" or "Potwierdz oferte"
            if d.phase == "find" then text = "Szukam tej aukcji..."
            elseif d.phase == "sent" then text = "Czekam na serwer..."
            elseif d.phase == "settle" then text = "Kupione, odswiezam liste..."
            elseif not ns.CanAfford(o, d.price) then text = "|cffff4040Masz za malo zlota|r" end
            if d.bought > 0 then text = "Kupiono " .. d.bought .. ", zostalo takich: " .. left .. ". " .. text end
            self.line:SetText(text)
            self.buy:Set((d.buyout and "Kup za " or "Licytuj ") .. ns.Money(d.price), ns.DealReady(), ns.DealReady())
            self.bidButton:Set(d.bought > 0 and "Koniec" or "Anuluj", d.phase ~= "sent")
            return
        end
        self.bid:Show()
        if self.id ~= o.id then
            self.id = o.id
            self.bid:Set(o.need)
        end
        local parts = {}
        if o.unit then
            if o.count > 1 then parts[1] = "za szt. " .. ns.Money(o.unit) end
            parts[#parts + 1] = (o.count > 1 and "za stack " or "cena ") .. ns.Money(o.buyout)
        else
            parts[1] = "bez ceny wykupu"
        end
        if o.n > 1 then parts[#parts + 1] = "takich aukcji: " .. o.n end
        if o.mine then parts[#parts + 1] = "|cff40ff40twoja aukcja|r" end
        self.line:SetText(table.concat(parts, "   "))
        self.buy:Set("Kup teraz", o.unit and not o.mine and ns.CanAfford(o, o.buyout))
        local price = self.bid:Get()
        self.bidButton:Set("Licytuj", not o.mine and not o.high and price >= o.need and price > 0 and price <= 2000000000 and ns.CanAfford(o, price))
    end
    bar:SetScript("OnSizeChanged", function(self)
        local w = max(60, self:GetWidth() - 46 - 6 - 150 - 6 - 66 - 4 - 144 - 10)
        self.name:SetWidth(w)
        self.line:SetWidth(w)
    end)
    return bar
end

local function dressUp(e)
    if e.link and GetCVarBool("auctionDisplayOnCharacter") then DressUpItemLink(e.link) end
end

---------------------------------------------------------------------------
-- Szukaj
---------------------------------------------------------------------------
function ns.CreateBrowse(parent)
    local db = ns.db
    local p = CreateFrame("Frame", nil, parent)
    p.cat, p.catOffset, p.sel = {}, 0, nil
    ns.browse = p
    local list

    local function query()
        return { name = p.name:GetText(), min = p.min:GetText(), max = p.max:GetText(), inv = p.cat.inv, class = p.cat.class,
            sub = p.cat.sub, usable = p.usable.value and 1 or nil, quality = p.quality }
    end
    local function same(a, b)
        for _, k in ipairs({ "name", "min", "max", "inv", "class", "sub", "usable", "quality" }) do
            if a[k] ~= b[k] then return false end
        end
        return true
    end

    function p:Search()
        self.scan = ns.NewScan(query())
        self.sel, list.offset = nil, 0
        wipe(list.open)
        for _, e in ipairs({ self.name, self.min, self.max }) do e:ClearFocus() end
    end

    -- Tylko ten jeden przedmiot, bez pozostalych warunkow.
    function p:SearchItem(name)
        self:Clear()
        self.name:Put(name)
        self.exact:SetValue(true)
        self:Search()
    end

    local function dirty() ns.dirty = true end
    local function search() p:Search() end

    -- gorny pasek: to, co idzie do serwera
    p.name = ns.Edit(p, 210, "Nazwa przedmiotu", dirty, search)
    p.name:SetPoint("TOPLEFT", 6, 0)
    p.name:SetMaxLetters(63)
    p.min = ns.NumberEdit(p, 34, 2, "od", dirty, search)
    p.min:SetPoint("LEFT", p.name, "RIGHT", 6, 0)
    p.max = ns.NumberEdit(p, 34, 2, "do", dirty, search)
    p.max:SetPoint("LEFT", p.min, "RIGHT", 3, 0)
    p.name.nextBox, p.min.nextBox, p.max.nextBox = p.min, p.max, p.name
    local lvl = ns.Text(p, 11)
    lvl:SetPoint("LEFT", p.max, "RIGHT", 4, 0)
    lvl:SetTextColor(0.6, 0.6, 0.6)
    lvl:SetText("poz.")
    p.quality = -1
    local function qualityName(q) return q < 0 and "Kazda jakosc" or _G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q) end
    local function setQuality(q)
        p.quality = q
        p.qualityButton:Set(qualityName(q), true)
        if q >= 0 then p.qualityButton.label:SetTextColor(ns.QualityColor(q)) else p.qualityButton.label:SetTextColor(1, 1, 1) end
        dirty()
    end
    p.qualityButton = ns.Button(p, 96, "Kazda jakosc", function(self)
        ns.Menu(self, function()
            local out = {}
            for q = -1, 6 do
                local r, g, b = 1, 1, 1
                if q >= 0 then r, g, b = ns.QualityColor(q) end
                out[#out + 1] = { text = qualityName(q), checked = p.quality == q, r = r, g = g, b = b, func = function() setQuality(q) end }
            end
            return out
        end)
    end, { "Najnizsza jakosc" })
    p.qualityButton:SetPoint("LEFT", p.max, "RIGHT", 30, 0)
    p.usable = ns.Check(p, 84, "Moge uzyc", dirty, { "Moge uzyc", "Tylko przedmioty, ktorych twoja postac moze teraz uzyc (klasa, poziom, umiejetnosci)." })
    p.usable:SetPoint("LEFT", p.qualityButton, "RIGHT", 8, 0)
    p.go = ns.Button(p, 72, "Szukaj", search)
    p.go:SetPoint("LEFT", p.usable, "RIGHT", 6, 0)
    p.clear = ns.Button(p, 66, "Wyczysc", function() p:Clear() end, { "Czysci wyszukiwanie i wszystkie filtry" })
    p.clear:SetPoint("LEFT", p.go, "RIGHT", 4, 0)

    -- panel boczny: kategorie i filtry dzialajace od razu na wczytanych aukcjach
    local side = CreateFrame("Frame", nil, p)
    p.side = side
    ns.Skin(side, 0.55)
    side:SetWidth(SIDE)
    side:SetPoint("TOPLEFT", 6, -26)
    side:SetPoint("BOTTOMLEFT", 6, 0)
    local cats = CreateFrame("Frame", nil, side)
    p.cats = cats
    cats:SetPoint("TOPLEFT", 1, -2)
    cats:SetPoint("BOTTOMRIGHT", -1, 208)
    cats.rows = {}

    local function categories()
        local out, cat = {}, p.cat
        for i, name in ipairs({ GetAuctionItemClasses() }) do
            out[#out + 1] = { text = name, x = 5, on = cat.class == i, set = { class = i } }
            if cat.class == i then
                for j, sub in ipairs({ GetAuctionItemSubClasses(i) }) do
                    out[#out + 1] = { text = sub, x = 15, on = cat.sub == j, set = { class = i, sub = j } }
                    if cat.sub == j then
                        -- pary: nazwa globalnego tekstu, czy pokazywac
                        local inv = { GetAuctionInvTypes(i, j) }
                        for k = 1, select("#", GetAuctionInvTypes(i, j)), 2 do
                            local n = (k + 1) / 2
                            if inv[k + 1] then
                                out[#out + 1] = { text = _G[inv[k]] or inv[k], x = 25, on = cat.inv == n, set = { class = i, sub = j, inv = n } }
                            end
                        end
                    end
                end
            end
        end
        return out
    end

    local function drawCats()
        local all = categories()
        local rows = max(1, math.floor(cats:GetHeight() / CAT_H))
        p.catOffset = max(0, min(p.catOffset, #all - rows))
        for i = 1, max(rows, #cats.rows) do
            local item, r = i <= rows and all[p.catOffset + i], cats.rows[i]
            if item and not r then
                r = CreateFrame("Button", nil, cats)
                r:SetHeight(CAT_H)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * CAT_H)
                r:SetPoint("TOPRIGHT", 0, -(i - 1) * CAT_H)
                r.back = r:CreateTexture(nil, "BACKGROUND")
                r.back:SetAllPoints()
                r.back:SetTexture(0.75, 0.15, 0.15, 0.4)
                r:SetHighlightTexture(ns.FLAT)
                r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.1)
                r.label = ns.Text(r, 12)
                r.label:SetHeight(14)
                r:SetScript("OnClick", function(self)
                    local set = self.item.set
                    -- klik na wybranej kategorii cofa wybor o poziom wyzej
                    if self.item.on then
                        p.cat = set.inv and { class = set.class, sub = set.sub } or set.sub and { class = set.class } or {}
                    else
                        p.cat = set
                    end
                    drawCats()
                    dirty()
                end)
                cats.rows[i] = r
            end
            if item then
                r.item = item
                r.label:SetPoint("LEFT", item.x, 0)
                r.label:SetWidth(SIDE - item.x - 6)
                r.label:SetText(item.text)
                local c = item.on and 1 or item.x == 5 and 0.85 or 0.65
                r.label:SetTextColor(c, c, c)
                if item.on then r.back:Show() else r.back:Hide() end
                r:Show()
            elseif r then
                r:Hide()
            end
        end
        cats.more = #all > p.catOffset + rows
    end
    cats:EnableMouseWheel(true)
    cats:SetScript("OnMouseWheel", function(_, delta) p.catOffset = p.catOffset - delta * 3 drawCats() end)
    cats:SetScript("OnSizeChanged", drawCats)
    p.DrawCats = drawCats

    local y = 202
    local function place(w, x, step) w:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", x, y - 18) y = y - (step or 0) end
    local head = ns.Text(side, 12)
    head:SetPoint("BOTTOMLEFT", 6, y - 14)
    head:SetText("Filtruj wczytane")
    head:SetTextColor(1, 0.4, 0.4)
    local line = side:CreateTexture(nil, "ARTWORK")
    line:SetTexture(0.22, 0.22, 0.24, 1)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 1, y + 3)
    line:SetPoint("BOTTOMRIGHT", -1, y + 3)
    y = y - 18
    p.buyout = ns.Check(side, SIDE - 8, "Tylko z cena wykupu", dirty)
    place(p.buyout, 4, 17)
    p.mine = ns.Check(side, SIDE - 8, "Ukryj moje aukcje", dirty)
    place(p.mine, 4, 17)
    p.vendor = ns.Check(side, SIDE - 8, "Taniej niz u vendora", dirty, { "Taniej niz u vendora", "Tylko aukcje, za ktore vendor zaplaci wiecej, niz wynosi cena wykupu." })
    place(p.vendor, 4, 17)
    p.exact = ns.Check(side, SIDE - 8, "Dokladna nazwa", dirty, { "Dokladna nazwa", "Nazwa musi byc taka sama jak w polu wyszukiwania, a nie tylko ja zawierac." })
    place(p.exact, 4, 21)
    local function label(text)
        local t = ns.Text(side, 12)
        t:SetText(text)
        t:SetTextColor(0.75, 0.75, 0.75)
        t:SetPoint("BOTTOMLEFT", 6, y - 15)
    end
    label("Stack")
    p.minStack = ns.NumberEdit(side, 44, 4, "od", dirty)
    place(p.minStack, 60)
    p.maxStack = ns.NumberEdit(side, 44, 4, "do", dirty)
    place(p.maxStack, 107, 23)
    p.text = ns.Edit(side, SIDE - 12, "Nazwa zawiera...", dirty)
    place(p.text, 6, 23)
    p.owner = ns.Edit(side, SIDE - 12, "Sprzedawca...", dirty)
    place(p.owner, 6, 21)
    label("Najwyzej za sztuke:")
    y = y - 19
    p.maxUnit = ns.MoneyEdit(side, dirty)
    place(p.maxUnit, 6)
    p.minStack.nextBox, p.maxStack.nextBox, p.text.nextBox, p.owner.nextBox = p.maxStack, p.text, p.owner, p.maxUnit.boxes[1]

    function p:Clear()
        self.name:Put("")
        self.min:Put("")
        self.max:Put("")
        self.usable:SetValue(false)
        self.cat, self.catOffset = {}, 0
        setQuality(-1)
        for _, c in ipairs({ self.buyout, self.mine, self.vendor, self.exact }) do c:SetValue(false) end
        for _, e in ipairs({ self.minStack, self.maxStack, self.text, self.owner }) do e:Put("") end
        self.maxUnit:Set(0)
        drawCats()
        dirty()
    end

    local function filter()
        local function word(e)
            local t = e:GetText():lower()
            return t ~= "" and t or nil
        end
        local unit = p.maxUnit:Get()
        return { usable = p.usable.value, buyout = p.buyout.value, mine = p.mine.value, vendor = p.vendor.value,
            exact = p.exact.value and p.scan and p.scan.query.name ~= "" and p.scan.query.name:lower() or nil, text = word(p.text), owner = word(p.owner),
            minStack = p.minStack:Value(), maxStack = p.maxStack:Value(), maxUnit = unit > 0 and unit or nil }
    end

    -- pasek stanu nad lista: postep, tryb laczenia
    p.sideButton = ns.Button(p, 22, "<", function() db.side = not db.side p:Layout() end, { "Pokaz albo ukryj kategorie i filtry" })
    p.status = ns.Text(p, 12)
    p.status:SetHeight(14)
    p.scanButton = ns.Button(p, 96, "", function()
        if not p.scan then return end
        if ns.ScanState(p.scan) == "loading" then ns.StopScan(p.scan) else ns.MoreScan(p.scan) end
    end)
    p.modes = {}
    local anchor
    for _, m in ipairs({ { "all", "Kazda aukcja", "Jeden wiersz na aukcje, jak w oknie gry." },
        { "offers", "Oferty", "Identyczne aukcje (ten sam przedmiot, ilosc i cena) w jednym wierszu." },
        { "items", "Przedmioty", "Jeden wiersz na przedmiot z najtansza cena za sztuke. Klik rozwija wszystkie jego oferty." } }) do
        local b = ns.Button(p, 84, m[2], function() db.mode = m[1] list.offset = 0 dirty() end, { m[2], m[3] })
        if anchor then b:SetPoint("RIGHT", anchor, "LEFT", -3, 0) else b:SetPoint("TOPRIGHT", -6, -26) end
        anchor = b
        p.modes[m[1]] = b
    end
    p.scanButton:SetPoint("RIGHT", anchor, "LEFT", -12, 0)

    list = ns.NewList(p, "browse", { "name", "level", "ilvl", "n", "count", "units", "unit", "buyout", "bidUnit", "bid", "time", "owner" }, "name", function(e, button)
        if button == "RightButton" then return p:SearchItem(e.name) end
        if ns.deal then
            if ns.deal.phase == "sent" then return end
            ns.CancelDeal()
        end
        if e.offers and #e.offers > 1 then list.open[e.item] = not list.open[e.item] or nil end
        p.sel = (e.best or e).id
        dressUp(e)
        dirty()
    end)
    p.list = list
    list.hint = "Klik: wybierz / rozwin. Prawy klik: szukaj tylko tego przedmiotu."
    p.bar = ns.NewBuyBar(p, function() return p.sel and p.offers and p.offers[p.sel] end, function() return p.scan end)
    p.bar:SetPoint("BOTTOMRIGHT", -6, 0)

    function p:Layout()
        local x = db.side and SIDE + 12 or 6
        if db.side then side:Show() else side:Hide() end
        self.sideButton:Set(db.side and "<" or ">", true)
        self.sideButton:ClearAllPoints()
        self.sideButton:SetPoint("TOPLEFT", x, -26)
        self.status:ClearAllPoints()
        self.status:SetPoint("LEFT", self.sideButton, "RIGHT", 6, 0)
        self.status:SetPoint("RIGHT", self.scanButton, "LEFT", -6, 0)
        self.bar:SetPoint("BOTTOMLEFT", x, 0)
        list:ClearAllPoints()
        list:SetPoint("TOPLEFT", x, -50)
        list:SetPoint("BOTTOMRIGHT", -6, 48)
        list:Layout()
        dirty()
    end

    function p:Refresh()
        local scan = self.scan
        local all = scan and ns.Auctions(scan) or {}
        list.tree = db.mode == "items"
        local rows, offers, shown = ns.Group(all, db.mode, filter(), list.open, list:SortValue())
        self.offers = offers
        if self.sel and not offers[self.sel] and not ns.deal then self.sel = nil end
        list.selected = self.sel
        list:SetData(rows)
        for k, b in pairs(self.modes) do b:Set(b.label:GetText(), true, k == db.mode) end

        local state = scan and ns.ScanState(scan)
        local changed = scan and not same(scan.query, query())
        self.go:Set("Szukaj", true, changed or not scan)
        if #rows > 0 then list.empty:SetText("")
        elseif not scan then list.empty:SetText("Wpisz nazwe albo wybierz kategorie i kliknij Szukaj.")
        elseif state == "loading" then list.empty:SetText("Szukam...")
        elseif #all > 0 then list.empty:SetText("Filtry ukrywaja wszystkie wczytane aukcje.")
        else list.empty:SetText("Nic nie znaleziono.") end

        self.heavy = state == "loading" and #all > 3000
        if not scan then
            self.status:SetText("")
            self.scanButton:Hide()
            return
        end
        local text = scan.last and ("Wczytano %d z %d"):format(#all, scan.total) or "Szukam..."
        if shown < #all then text = text .. (", po filtrach %d"):format(shown) end
        if scan.last and db.mode ~= "all" then text = text .. (", wierszy: %d"):format(#rows) end
        if state == "error" then text = "|cffff4040Serwer nie odpowiada.|r " .. text end
        if changed then text = "|cffffb040Zmieniono warunki, kliknij Szukaj.|r " .. text end
        self.status:SetText(text)
        if state == "done" then self.scanButton:Hide() else self.scanButton:Show() end
        self.scanButton:Set(state == "loading" and "Zatrzymaj" or state == "error" and "Ponow" or "Wczytaj wiecej", true)
    end
    p:SetScript("OnShow", function() drawCats() end)
    p:Layout()
    return p
end

---------------------------------------------------------------------------
-- Moje licytacje
---------------------------------------------------------------------------
function ns.CreateBids(parent)
    local p = CreateFrame("Frame", nil, parent)
    ns.bids = p
    p.list = ns.NewList(p, "bids", { "name", "level", "status", "n", "count", "unit", "buyout", "bid", "time", "owner" }, "time", function(e, button)
        if button == "RightButton" then
            ns.SetTab(1)
            return ns.browse:SearchItem(e.name)
        end
        ns.CancelDeal()
        p.sel = e.id
        dressUp(e)
        ns.dirty = true
    end)
    p.list.hint = "Klik: wybierz. Prawy klik: szukaj tego przedmiotu."
    p.list:SetPoint("TOPLEFT", 6, 0)
    p.list:SetPoint("BOTTOMRIGHT", -6, 48)
    p.bar = ns.NewBuyBar(p, function() return p.sel and p.offers and p.offers[p.sel] end, function() end)
    p.bar:SetPoint("BOTTOMLEFT", 6, 0)
    p.bar:SetPoint("BOTTOMRIGHT", -6, 0)
    function p:Refresh()
        local rows, offers = ns.Group(ns.lists.bidder, "offers", {}, {}, self.list:SortValue())
        self.offers = offers
        if self.sel and not offers[self.sel] then self.sel = nil end
        self.list.selected = self.sel
        self.list:SetData(rows)
        self.list.empty:SetText(#rows == 0 and "Nie licytujesz zadnej aukcji." or "")
    end
    return p
end
