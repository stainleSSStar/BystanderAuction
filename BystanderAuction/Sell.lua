-- BystanderAuction - zakladka Sprzedaz: wystawianie, ceny innych, wlasne aukcje
local _, ns = ...

local floor, max, min, ipairs = math.floor, math.max, math.min, ipairs
local MAX_PRICE = 2000000000
local LEFT = 206

function ns.CreateSell(parent)
    local db = ns.db
    local p = CreateFrame("Frame", nil, parent)
    ns.sell = p
    p.view = "owned"
    local item                  -- { name, price, stackMax, total } z pola sprzedazy
    local progress              -- { zrobione, wszystkie } podczas wystawiania wielu aukcji
    local sure                  -- id aukcji czekajacej na potwierdzenie anulowania

    local left = CreateFrame("Frame", nil, p)
    ns.Skin(left, 0.55)
    left:SetWidth(LEFT)
    left:SetPoint("TOPLEFT", 6, 0)
    left:SetPoint("BOTTOMLEFT", 6, 0)

    local function dirty() ns.dirty = true end
    local function label(text, y, x)
        local t = ns.Text(left, 12)
        t:SetPoint("TOPLEFT", x or 8, y)
        t:SetText(text)
        t:SetTextColor(0.7, 0.7, 0.7)
        return t
    end

    local slot = CreateFrame("Button", nil, left)
    p.slot = slot
    slot:SetWidth(38)
    slot:SetHeight(38)
    slot:SetPoint("TOPLEFT", 8, -8)
    ns.Skin(slot, 1)
    slot:RegisterForDrag("LeftButton")
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetPoint("TOPLEFT", 1, -1)
    slot.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local function drop() ClickAuctionSellItemButton() end
    slot:SetScript("OnClick", drop)
    slot:SetScript("OnReceiveDrag", drop)
    slot:SetScript("OnDragStart", drop)
    slot:SetScript("OnEnter", function(self)
        if not item then return ns.Tip(self, "Wloz tu przedmiot", "Przeciagnij go z torby albo kliknij go w torbie prawym przyciskiem.") end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetAuctionSellItem()
        GameTooltip:Show()
    end)
    slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local title = ns.Text(left, 13)
    p.title = title
    title:SetPoint("TOPLEFT", 52, -9)
    title:SetWidth(LEFT - 58)
    title:SetHeight(16)
    local have = ns.Text(left, 12)
    have:SetPoint("TOPLEFT", 52, -28)
    have:SetTextColor(0.7, 0.7, 0.7)

    -- ilosc
    label("W jednej aukcji", -57)
    p.stack = ns.NumberEdit(left, 44, 4, "", dirty)
    p.stack:SetPoint("TOPLEFT", 98, -53)
    label("Liczba aukcji", -81)
    p.num = ns.NumberEdit(left, 44, 4, "", dirty)
    p.num:SetPoint("TOPLEFT", 98, -77)
    local function stackSize() return p.stack:Value() or 0 end
    local function maxNum() return item and stackSize() > 0 and floor(item.total / stackSize()) or 0 end
    p.stackMax = ns.Button(left, 48, "maks.", function()
        if not item then return end
        p.stack:Put(min(item.stackMax, item.total))
        p.num:Put(max(1, maxNum()))
        dirty()
    end)
    p.stackMax:SetPoint("LEFT", p.stack, "RIGHT", 4, 0)
    p.numMax = ns.Button(left, 48, "maks.", function() if item then p.num:Put(max(1, maxNum())) dirty() end end)
    p.numMax:SetPoint("LEFT", p.num, "RIGHT", 4, 0)

    -- ceny
    label("Ceny podaje", -108)
    p.byUnit = ns.Button(left, 50, "za szt.", function() p:PriceMode(true) end)
    p.byUnit:SetPoint("TOPLEFT", 82, -104)
    p.byStack = ns.Button(left, 58, "za stack", function() p:PriceMode(false) end)
    p.byStack:SetPoint("LEFT", p.byUnit, "RIGHT", 3, 0)
    label("Cena startowa", -130)
    p.bid = ns.MoneyEdit(left, dirty)
    p.bid:SetPoint("TOPLEFT", 8, -145)
    label("Cena wykupu", -170)
    p.buy = ns.MoneyEdit(left, dirty)
    p.buy:SetPoint("TOPLEFT", 8, -185)
    p.stack.nextBox, p.num.nextBox = p.num, p.bid.boxes[1]
    p.bid.boxes[3].nextBox, p.buy.boxes[3].nextBox = p.buy.boxes[1], p.stack

    function p:PriceMode(unit)
        if db.unit == unit then return end
        db.unit = unit
        local n = max(1, stackSize())
        local k = unit and 1 / n or n
        self.bid:Set(self.bid:Get() * k)
        self.buy:Set(self.buy:Get() * k)
        dirty()
    end

    -- Ceny za cala aukcje, tak jak chce ich gra.
    local function perStack()
        local k = db.unit and stackSize() or 1
        return p.bid:Get() * k, p.buy:Get() * k
    end
    local function setUnitPrice(bid, buy)
        local k = db.unit and 1 or max(1, stackSize())
        p.bid:Set(max(1, bid * k))
        p.buy:Set(buy * k)
        dirty()
    end

    label("Czas", -216)
    p.times = {}
    for i, h in ipairs({ "12h", "24h", "48h" }) do
        p.times[i] = ns.Button(left, 44, h, function() db.duration = i dirty() end)
        p.times[i]:SetPoint("TOPLEFT", 44 + (i - 1) * 47, -212)
    end
    p.deposit = label("", -238)
    p.sum = label("", -254)
    p.warn = label("", -270)
    p.warn:SetWidth(LEFT - 16)
    p.warn:SetHeight(28)
    p.warn:SetTextColor(1, 0.7, 0.3)
    p.post = ns.Button(left, LEFT - 16, "Wystaw", function() p:Post() end)
    p.post:SetPoint("TOPLEFT", 8, -302)
    p.low = label("", -334)
    p.low:SetWidth(LEFT - 16)
    p.low:SetHeight(28)
    p.under = ns.Button(left, LEFT - 16, "Ustaw 1c taniej", function() p:Undercut(p.best) end,
        { "Ustaw 1c taniej", "Cena wykupu o 1 miedziaka nizsza od najtanszej cudzej oferty, cena startowa o 5% nizsza od wykupu. Mozna tez kliknac dowolna oferte na liscie." })
    p.under:SetPoint("TOPLEFT", 8, -364)

    -- Zwraca true albo nil i powod.
    function p:Valid()
        if not item or progress then return end
        local n, num = stackSize(), self.num:Value() or 0
        if n < 1 or n > item.stackMax or num < 1 or n * num > item.total then return nil, "Nie masz tylu sztuk." end
        local bid, buy = perStack()
        if bid < 1 then return nil, "Podaj cene startowa." end
        if buy > 0 and buy < bid then return nil, "Cena wykupu jest nizsza od startowej." end
        if bid > MAX_PRICE or buy > MAX_PRICE then return nil, "Cena jest za wysoka." end
        return true
    end

    -- Tylko z klikniecia gracza.
    function p:Post()
        if not self:Valid() then return end
        local n, num = stackSize(), self.num:Value()
        local bid, buy = perStack()
        db.prices[item.name] = { bid / n, buy / n }
        for _, e in ipairs({ self.stack, self.num }) do e:ClearFocus() end
        DropCursorMoney()
        PlaySound("LOOTWINDOWCOINSOUND")
        StartAuction(bid, buy, db.duration, n, num)
        ns.After("owned", 1.5, function() if ns.shown then GetOwnerAuctionItems(0) end end)
    end

    function p:Undercut(o)
        if not item or not o or not o.unit then return end
        -- grosz mniej liczymy od ceny, ktora faktycznie wpisujemy
        local k = db.unit and 1 or max(1, stackSize())
        local buy = max(1, floor(o.unit * k) - (o.mine and 0 or 1))
        self.buy:Set(buy)
        self.bid:Set(max(1, floor(buy * 0.95)))
        dirty()
    end

    function p:Market()
        if not item then return end
        self.scan, self.scanName, self.view = ns.NewScan({ name = item.name, min = "", max = "", quality = -1 }), item.name, "market"
        self.sel, sure = nil, nil
        self.list.offset = 0
    end

    function ns.SellEvent()
        local name, tex, count, quality, _, price, _, stackMax, total = GetAuctionSellItemInfo()
        local was = item and item.name
        item = name and { name = name, tex = tex, quality = quality, price = price or 0, count = max(1, count or 1),
            stackMax = max(1, stackMax or 1), total = max(1, total or 1) } or nil
        if item then
            p.stack:Put(item.count)
            p.num:Put(1)
            local last = db.prices[name]
            if last then
                setUnitPrice(last[1], last[2])
            else
                setUnitPrice(max(100, floor(item.price * 1.5)) / item.count, 0)     -- jak w oknie gry
            end
            if db.market and ns.shown and (name ~= was or not p.scan) then p:Market() end
        else
            p.stack:Put("")
            p.num:Put("")
        end
        dirty()
    end

    function ns.MultiSell(done, total)
        progress = done and total and done < total and { done, total } or nil
        if not progress then ns.After("owned", 1, function() if ns.shown then GetOwnerAuctionItems(0) end end) end
        dirty()
    end

    -- prawa strona: wlasne aukcje albo ceny innych
    p.viewOwned = ns.Button(p, 100, "Moje aukcje", function() p.view = "owned" p.list.offset = 0 dirty() end)
    p.viewOwned:SetPoint("TOPLEFT", LEFT + 12, 0)
    p.viewMarket = ns.Button(p, 100, "Ceny innych", function()
        if item and p.scanName ~= item.name then p:Market() end
        p.view = "market"
        dirty()
    end, { "Ceny innych", "Oferty tego samego przedmiotu, od najtanszej za sztuke." })
    p.viewMarket:SetPoint("LEFT", p.viewOwned, "RIGHT", 3, 0)
    p.again = ns.Button(p, 70, "Odswiez", function()
        if p.view == "market" then p:Market() else GetOwnerAuctionItems(0) end
        dirty()
    end)
    p.again:SetPoint("LEFT", p.viewMarket, "RIGHT", 3, 0)
    p.status = ns.Text(p, 12)
    p.status:SetPoint("LEFT", p.again, "RIGHT", 8, 0)
    p.status:SetPoint("RIGHT", p, "TOPRIGHT", -170, -10)
    p.status:SetHeight(14)
    p.cancel = ns.Button(p, 160, "Anuluj aukcje", function()
        local o = p.sel and p.offers and p.offers[p.sel]
        if not o then return end
        if sure ~= o.id then
            sure = o.id
        else
            sure = nil
            if ns.CancelOwn(o) then ns.Note("Anuluje aukcje: " .. o.name) end
        end
        dirty()
    end, { "Anuluj aukcje", "Tracisz kaucje, a gdy ktos juz licytuje, takze 5% jego oferty. Jedno klikniecie z potwierdzeniem anuluje jedna aukcje." })
    p.cancel:SetPoint("TOPRIGHT", -6, 0)

    local function newList(id, keys, sortKey, click)
        local l = ns.NewList(p, id, keys, sortKey, click)
        l:SetPoint("TOPLEFT", LEFT + 12, -24)
        l:SetPoint("BOTTOMRIGHT", -6, 0)
        return l
    end
    p.owned = newList("owned", { "name", "n", "count", "unit", "buyout", "bid", "time", "buyer" }, "name", function(e, button)
        if button == "RightButton" then
            ns.SetTab(1)
            return ns.browse:SearchItem(e.name)
        end
        p.sel, sure = e.id, nil
        dirty()
    end)
    p.owned.hint = "Klik: wybierz. Prawy klik: szukaj tego przedmiotu."
    p.market = newList("market", { "name", "n", "count", "units", "unit", "buyout", "bid", "time", "owner" }, "unit", function(e) p:Undercut(e) end)
    p.market.hint = "Klik: ustaw cene o 1c nizsza za sztuke."
    p.list = p.owned

    function p:Refresh()
        local market = self.view == "market"
        self.list = market and self.market or self.owned
        if market then self.owned:Hide() self.market:Show() self.cancel:Hide() else self.market:Hide() self.owned:Show() self.cancel:Show() end
        self.viewOwned:Set("Moje aukcje", true, not market)
        self.viewMarket:Set("Ceny innych", item or self.scan, market)

        -- najtansza cudza oferta tego samego przedmiotu
        self.best = nil
        local state = self.scan and ns.ScanState(self.scan)
        local rows, offers = {}, {}
        if self.scan then
            rows, offers = ns.Group(ns.Auctions(self.scan), "offers", { exact = self.scanName:lower() }, {}, self.market:SortValue())
            for _, o in ipairs(rows) do
                if o.unit and not o.mine and (not self.best or o.unit < self.best.unit) then self.best = o end
            end
        end
        if market then
            self.market:SetData(rows)
            self.market.empty:SetText(#rows > 0 and "" or not self.scan and "Wloz przedmiot, zeby zobaczyc ceny innych."
                or state == "loading" and "Szukam..." or "Nikt tego teraz nie sprzedaje.")
            self.status:SetText(self.scan and (self.scanName .. (state == "loading" and ": wczytuje..." or state == "error" and ": |cffff4040serwer nie odpowiada|r"
                or state == "done" and "" or ": wczytano tylko najtansze")) or "")
        else
            rows, offers = ns.Group(ns.lists.owner, "offers", {}, {}, self.owned:SortValue())
            self.offers = offers
            if self.sel and not offers[self.sel] then self.sel, sure = nil, nil end
            self.owned.selected = self.sel
            self.owned:SetData(rows)
            self.owned.empty:SetText(#rows == 0 and "Nie masz wystawionych aukcji." or "")
            local sold, sum = 0, 0
            for _, a in ipairs(ns.lists.owner) do
                if a.sale == 1 then sold, sum = sold + 1, sum + a.bid end
            end
            self.status:SetText(("Aukcji: %d"):format(#ns.lists.owner - sold) .. (sold > 0 and (", sprzedanych: %d za %s"):format(sold, ns.Money(sum, true)) or ""))
            local o = self.sel and offers[self.sel]
            if o and sure == o.id then
                local cost = floor(o.raw * 0.05)
                self.cancel:Set(cost > 0 and "Na pewno? + " .. ns.Money(cost) or "Na pewno anulowac?", true, true)
            else
                self.cancel:Set("Anuluj aukcje", o and o.sale ~= 1)
            end
        end

        -- lewa strona
        if item then
            ns.SetIcon(slot.icon, item.tex)
            slot.icon:Show()
            title:SetText(item.name)
            title:SetTextColor(ns.QualityColor(item.quality))
            have:SetText("Masz: " .. item.total .. " szt.")
        else
            slot.icon:Hide()
            title:SetText("Wloz przedmiot")
            title:SetTextColor(0.55, 0.55, 0.55)
            have:SetText("prawy klik w torbie")
        end
        self.byUnit:Set("za szt.", true, db.unit)
        self.byStack:Set("za stack", true, not db.unit)
        self.stackMax:Set("maks.", item)
        self.numMax:Set("maks.", item)
        for i, b in ipairs(self.times) do b:Set(b.label:GetText(), true, db.duration == i) end
        local ok, why = self:Valid()
        local num = self.num:Value() or 0
        local _, buy = perStack()
        self.deposit:SetText(ok and "Kaucja: " .. ns.Money(CalculateAuctionDeposit(db.duration, stackSize() * num) or 0) or "")
        self.sum:SetText(ok and buy > 0 and (num > 1 and "Wykup razem: " or "Wykup: ") .. ns.Money(buy * num) or "")
        if ok and buy == 0 then why = "Bez ceny wykupu: tylko licytacja."
        elseif ok and buy / stackSize() < item.price / item.count then why = "Uwaga: vendor zaplaci wiecej." end
        self.warn:SetText(why or "")
        self.post:Set(progress and ("Wystawiam %d/%d"):format(progress[1], progress[2]) or num > 1 and ok and "Wystaw " .. num .. " aukcji" or "Wystaw", ok, ok)
        local fits = item and self.scanName == item.name and self.best
        self.low:SetText(fits and "Najtaniej u innych: " .. ns.Money(self.best.unit) .. " za szt. (" .. (self.best.owner or "?") .. ")" or "")
        if fits then self.under:Show() else self.under:Hide() end
    end
    return p
end
