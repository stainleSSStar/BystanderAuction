-- BystanderAuction - lista z naglowkiem: sortowanie, szerokosc i wybor kolumn, przewijanie
local _, ns = ...

local floor, max, min, ipairs = math.floor, math.max, math.min, ipairs
local HEAD, BAR, NAME_MIN = 18, 10, 110

local function money(v) return v and v > 0 and ns.Money(v, true) or "|cff666666-|r" end
local TIMES = { "|cffff5040<30m|r", "|cffffb04030m-2h|r", "2h-12h", ">12h" }
local function duration(e)
    if e.sale == 1 then return "za " .. max(1, floor(e.time / 60)) .. "m" end      -- sprzedane: czas do wyplaty
    return TIMES[e.time] or ""
end

-- Pierwsza kolumna (nazwa) zajmuje reszte szerokosci.
ns.COLS = {
    name = { title = "Przedmiot", value = function(e) return e.name end },
    level = { title = "Poz.", width = 34, tip = "Wymagany poziom", value = function(e) return e.level end,
        text = function(e) return e.level > UnitLevel("player") and "|cffff4040" .. e.level .. "|r" or e.level > 0 and e.level or "" end },
    ilvl = { title = "iLvl", width = 36, tip = "Poziom przedmiotu", hidden = true, value = function(e) return e.ilvl end },
    n = { title = "Aukcji", width = 46, tip = "Ile aukcji jest w tym wierszu", value = function(e) return e.n end },
    count = { title = "Stack", width = 46, tip = "Ile sztuk ma jedna aukcja", value = function(e) return e.count end,
        text = function(e) return e.low and e.low < e.count and e.low .. "-" .. e.count or e.count end },
    units = { title = "Sztuk", width = 48, tip = "Ile sztuk jest razem w tym wierszu", value = function(e) return e.units end },
    unit = { title = "Za szt.", width = 92, tip = "Cena wykupu za jedna sztuke", value = function(e) return e.unit end,
        text = function(e) return money(e.unit) end },
    buyout = { title = "Za stack", width = 92, tip = "Cena wykupu calej aukcji", value = function(e) return e.buyout > 0 and e.buyout or nil end,
        text = function(e) return money(e.buyout) end },
    bidUnit = { title = "Licyt. za szt.", width = 92, tip = "Obecna oferta albo cena startowa za jedna sztuke", hidden = true,
        value = function(e) return e.bidUnit end, text = function(e) return money(e.bidUnit) end },
    bid = { title = "Licytacja", width = 92, tip = "Obecna oferta albo cena startowa calej aukcji; na zielono, gdy to twoja oferta",
        value = function(e) return e.bid end,
        text = function(e) return (e.kind ~= "owner" and e.high and "|cff40ff40*|r " or "") .. money(e.bid) end },
    time = { title = "Czas", width = 50, tip = "Ile zostalo do konca", value = function(e) return e.time end, text = duration },
    owner = { title = "Sprzedawca", width = 88, justify = "LEFT", value = function(e) return e.owner end,
        text = function(e) return e.mine and "|cff40ff40" .. (e.owner or "") .. "|r" or e.owner or "" end },
    status = { title = "Stan", width = 84, justify = "LEFT", value = function(e) return e.high and 1 or 2 end,
        text = function(e) return e.high and "|cff40ff40wygrywasz|r" or "|cffff4040przebity|r" end },
    buyer = { title = "Licytujacy", width = 88, justify = "LEFT", value = function(e) return e.high or nil end,
        text = function(e) return e.sale == 1 and "|cff40ff40sprzedane|r" or e.high and "|cff40ff40" .. e.high .. "|r" or "|cff666666brak ofert|r" end },
}

---------------------------------------------------------------------------
-- Wiersze
---------------------------------------------------------------------------
local function rowTip(self)
    local e = self.e
    if not e then return end
    local win = ns.win
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if win:GetRight() * win:GetEffectiveScale() < UIParent:GetRight() * UIParent:GetEffectiveScale() - 220 then
        GameTooltip:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, 0)
    else
        GameTooltip:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, 0)
    end
    if e.link then GameTooltip:SetHyperlink(e.link) else GameTooltip:SetText(e.name) end
    GameTooltip:AddLine(" ")
    if e.unit then
        GameTooltip:AddDoubleLine("Wykup za sztuke", ns.Money(e.unit), 1, 0.3, 0.3, 1, 1, 1)
        if (e.best or e).count > 1 then GameTooltip:AddDoubleLine("Wykup za stack x" .. (e.best or e).count, ns.Money(e.buyout), 1, 0.3, 0.3, 1, 1, 1) end
    end
    if e.sale ~= 1 then GameTooltip:AddDoubleLine("Licytacja", ns.Money(e.bid), 1, 0.3, 0.3, 1, 1, 1) end
    if e.vendor > 0 then GameTooltip:AddDoubleLine("Vendor daje za sztuke", ns.Money(e.vendor), 1, 0.3, 0.3, 1, 1, 1) end
    if e.n > 1 then GameTooltip:AddDoubleLine("Aukcji / sztuk razem", e.n .. " / " .. e.units, 1, 0.3, 0.3, 1, 1, 1) end
    if self.list.hint then GameTooltip:AddLine(self.list.hint, 0.5, 0.5, 0.5, 1) end
    GameTooltip:Show()
    if e.link then GameTooltip_ShowCompareItem() end
end

local function rowClick(self, button)
    local e = self.e
    if not e then return end
    if e.link and IsModifiedClick() and HandleModifiedItemClick(e.link) then return end
    self.list.click(e, button)
end

local function newRow(list, i)
    local r = CreateFrame("Button", nil, list.body)
    r.list, r.cells = list, {}
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.back = r:CreateTexture(nil, "BACKGROUND")
    r.back:SetAllPoints()
    r.hover = r:CreateTexture(nil, "BORDER")
    r.hover:SetAllPoints()
    r.hover:SetTexture(1, 1, 1, 0.1)
    r.hover:Hide()
    r.mark = ns.Text(r, 12, "CENTER")
    r.mark:SetPoint("LEFT", 3, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r:SetScript("OnEnter", function(self) self.hover:Show() rowTip(self) end)
    r:SetScript("OnLeave", function(self) self.hover:Hide() GameTooltip:Hide() end)
    r:SetScript("OnClick", rowClick)
    list.rows[i] = r
    return r
end

-- Ustawia pola wiersza wedlug aktualnych szerokosci kolumn.
local function layoutRow(list, r, i)
    local h = ns.db.rowH
    local size = max(9, min(14, h - 6))
    r:SetHeight(h - 1)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 0, -(i - 1) * h)
    r:SetPoint("TOPRIGHT", 0, -(i - 1) * h)
    r.icon:SetWidth(h - 3)
    r.icon:SetHeight(h - 3)
    r.mark:SetFont(ns.FONT, size)
    for _, cell in pairs(r.cells) do cell:Hide() end
    for _, c in ipairs(list.columns) do
        local cell = r.cells[c.key]
        if not cell then
            cell = ns.Text(r, size, c.key == "name" and "LEFT" or c.def.justify or "RIGHT")
            r.cells[c.key] = cell
            if cell.SetWordWrap then cell:SetWordWrap(false) end        -- nie kazda wersja klienta to ma
        end
        cell:SetFont(ns.FONT, size)
        cell:SetHeight(size + 2)                -- jedna linia, reszta jest ucinana
        cell:ClearAllPoints()
        if c.key ~= "name" then
            cell:SetPoint("LEFT", c.x + 4, 0)
            cell:SetWidth(max(1, c.w - 8))
        end
        cell:Show()
    end
    r.stamp = list.stamp
end

local function drawRow(list, r, e, i)
    r.e = e
    local selected = list.selected and (e.id == list.selected or e.best and e.best.id == list.selected and not list.open[e.item])
    if selected then r.back:SetTexture(0.75, 0.15, 0.15, 0.4)
    elseif e.child then r.back:SetTexture(0.35, 0.45, 0.7, i % 2 == 0 and 0.16 or 0.12)
    else r.back:SetTexture(1, 1, 1, i % 2 == 0 and 0.07 or 0.03) end
    local more = e.offers and #e.offers > 1
    r.mark:SetText(more and (list.open[e.item] and "-" or "+") or "")
    local x = (list.tree and 14 or 3) + (e.child and 14 or 0)
    r.icon:SetPoint("LEFT", x, 0)
    ns.SetIcon(r.icon, e.tex)
    if e.canUse then r.icon:SetVertexColor(1, 1, 1) else r.icon:SetVertexColor(1, 0.2, 0.2) end
    for _, c in ipairs(list.columns) do
        local cell = r.cells[c.key]
        if c.key == "name" then
            cell:SetPoint("LEFT", x + ns.db.rowH + 1, 0)
            cell:SetWidth(max(1, c.w - x - ns.db.rowH - 4))
            cell:SetText(e.name)
            if e.sale == 1 then cell:SetTextColor(0.5, 0.5, 0.5) else cell:SetTextColor(ns.QualityColor(e.quality)) end
        else
            cell:SetText((c.def.text or c.def.value)(e))
            cell:SetTextColor(0.88, 0.88, 0.88)
        end
    end
    r:Show()
end

---------------------------------------------------------------------------
-- Lista
---------------------------------------------------------------------------
-- keys: kolumny w kolejnosci; click(e, button); sortKey: domyslne sortowanie
function ns.NewList(parent, id, keys, sortKey, click)
    local list = CreateFrame("Frame", nil, parent)
    ns.Skin(list, 0.55)
    list.id, list.keys, list.click = id, keys, click
    list.rows, list.data, list.open, list.offset, list.stamp, list.heads = {}, {}, {}, 0, 0, {}
    local db = ns.db
    db.cols[id], db.hide[id] = db.cols[id] or {}, db.hide[id] or {}
    db.sort[id] = db.sort[id] or { key = sortKey, desc = false }
    for _, k in ipairs(keys) do
        if ns.COLS[k].hidden and db.hide[id][k] == nil then db.hide[id][k] = true end
    end
    list.body = CreateFrame("Frame", nil, list)
    list.body:SetPoint("TOPLEFT", 1, -HEAD - 1)
    list.body:SetPoint("BOTTOMRIGHT", -BAR - 2, 1)
    list.empty = ns.Text(list.body, 13, "CENTER")
    list.empty:SetPoint("TOP", 0, -40)
    list.empty:SetTextColor(0.6, 0.6, 0.6)

    function list:SortValue()
        local s = db.sort[id]
        return ns.COLS[s.key].value, s.desc
    end

    function list:Visible() return max(1, floor(self.body:GetHeight() / db.rowH)) end

    -- Przelicza polozenie kolumn. Nazwa bierze reszte, a gdy brakuje miejsca, inne kolumny zwezaja sie rowno.
    function list:Layout()
        local avail, sum = self.body:GetWidth(), 0
        self.wide = avail
        self.columns = {}
        for _, k in ipairs(keys) do
            if k == "name" or not db.hide[id][k] then
                local c = { key = k, def = ns.COLS[k], w = k == "name" and 0 or db.cols[id][k] or ns.COLS[k].width }
                self.columns[#self.columns + 1] = c
                sum = sum + c.w
            end
        end
        local fit = sum > 0 and min(1, max(0.1, (avail - NAME_MIN) / sum)) or 1
        local x = avail
        for i = #self.columns, 2, -1 do
            local c = self.columns[i]
            c.w = floor(c.w * fit)
            x = x - c.w
            c.x = x
        end
        self.columns[1].x, self.columns[1].w = 0, x
        self.fit, self.stamp = fit, self.stamp + 1
        for _, h in pairs(self.heads) do h:Hide() end
        for _, c in ipairs(self.columns) do self:Head(c) end
    end

    local function columnMenu()
        local out = {}
        for _, k in ipairs(keys) do
            if k ~= "name" then
                out[#out + 1] = { text = ns.COLS[k].title, checked = not db.hide[id][k], keep = true,
                    func = function() db.hide[id][k] = not db.hide[id][k] list:Layout() list:Draw() end }
            end
        end
        out[#out + 1] = { text = "Domyslne kolumny", keep = true, func = function()
            wipe(db.cols[id])
            for _, k in ipairs(keys) do db.hide[id][k] = ns.COLS[k].hidden or false end
            list:Layout()
            list:Draw()
        end }
        return out
    end

    function list:Head(c)
        local h = self.heads[c.key]
        if not h then
            h = CreateFrame("Button", nil, self)
            h:SetHeight(HEAD - 1)
            h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            h.back = h:CreateTexture(nil, "BACKGROUND")
            h.back:SetAllPoints()
            h.back:SetTexture(0.15, 0.15, 0.17, 1)
            h.label = ns.Text(h, 11, c.key == "name" and "LEFT" or c.def.justify or "RIGHT")
            h.label:SetPoint("LEFT", 4, 0)
            h.label:SetPoint("RIGHT", -4, 0)
            h.label:SetHeight(13)
            h:SetScript("OnClick", function(self, button)
                if button == "RightButton" then return ns.Menu(self, columnMenu) end
                local s = db.sort[id]
                if s.key == c.key then s.desc = not s.desc else s.key, s.desc = c.key, false end
                ns.dirty = true
            end)
            h:SetScript("OnEnter", function(self)
                self.back:SetTexture(0.25, 0.25, 0.28, 1)
                ns.Tip(self, c.def.tip or c.def.title, "Klik: sortuj. Prawy klik: wybierz kolumny."
                    .. (c.key ~= "name" and " Przeciagnij lewa krawedz, zeby zmienic szerokosc; podwojny klik na niej przywraca domyslna." or ""))
            end)
            h:SetScript("OnLeave", function(self) self.back:SetTexture(0.15, 0.15, 0.17, 1) GameTooltip:Hide() end)
            if c.key ~= "name" then
                local g = CreateFrame("Button", nil, h)
                g:SetWidth(9)
                g:SetPoint("TOPLEFT", -4, 0)
                g:SetPoint("BOTTOMLEFT", -4, 0)
                g:SetFrameLevel(h:GetFrameLevel() + 3)
                g.line = g:CreateTexture(nil, "ARTWORK")
                g.line:SetWidth(1)
                g.line:SetPoint("TOP")
                g.line:SetPoint("BOTTOM")
                g.line:SetTexture(0.45, 0.45, 0.5, 1)
                local function drag(self)
                    local now = GetCursorPosition() / self:GetEffectiveScale()
                    local most = self.from + self.room - NAME_MIN
                    db.cols[id][c.key] = floor(max(20, min(most, self.from + self.x - now)))
                    list:Layout()
                    list:Draw()
                end
                g:SetScript("OnEnter", function(self) self.line:SetTexture(1, 0.3, 0.3, 1) end)
                g:SetScript("OnLeave", function(self) if not self.x then self.line:SetTexture(0.45, 0.45, 0.5, 1) end end)
                g:SetScript("OnMouseDown", function(self)
                    self.x = GetCursorPosition() / self:GetEffectiveScale()
                    for _, s in ipairs(list.columns) do
                        -- przy zwezonych kolumnach zapisujemy to, co widac
                        if s.key ~= "name" and list.fit < 1 then db.cols[id][s.key] = s.w end
                        if s.key == c.key then self.from = s.w end
                    end
                    self.room = list.columns[1].w
                    self:SetScript("OnUpdate", drag)
                end)
                g:SetScript("OnMouseUp", function(self)
                    self.x = nil
                    self:SetScript("OnUpdate", nil)
                    self.line:SetTexture(0.45, 0.45, 0.5, 1)
                end)
                g:SetScript("OnDoubleClick", function() db.cols[id][c.key] = nil list:Layout() list:Draw() end)
                h.grip = g
            end
            self.heads[c.key] = h
        end
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", c.x + 1, -1)
        h:SetWidth(c.w)
        h:Show()
    end

    function list:SetData(data)
        self.data = data
        self:Draw()
    end

    function list:Draw()
        if not self.columns or self.wide ~= self.body:GetWidth() then self:Layout() end
        local rows = self:Visible()
        local most = max(0, #self.data - rows)
        self.offset = max(0, min(self.offset, most))
        local s = db.sort[id]
        for _, c in ipairs(self.columns) do
            local h = self.heads[c.key]
            h.label:SetText(c.def.title .. (s.key == c.key and (s.desc and " v" or " ^") or ""))
            if s.key == c.key then h.label:SetTextColor(1, 0.4, 0.4) else h.label:SetTextColor(0.8, 0.8, 0.8) end
        end
        for i = 1, rows do
            local e = self.data[self.offset + i]
            local r = self.rows[i]
            if e then
                r = r or newRow(self, i)
                if r.stamp ~= self.stamp then layoutRow(self, r, i) end
                drawRow(self, r, e, self.offset + i)
            elseif r then
                r.e = nil
                r:Hide()
            end
        end
        for i = rows + 1, #self.rows do self.rows[i].e = nil self.rows[i]:Hide() end
        -- suwak
        local h = self.body:GetHeight()
        if most == 0 then self.thumb:Hide() return end
        local size = max(20, h * rows / #self.data)
        self.thumb:SetHeight(size)
        self.thumb:SetPoint("TOPRIGHT", -1, -HEAD - 1 - (h - size) * self.offset / most)
        self.thumb:Show()
    end

    function list:Scroll(rows)
        self.offset = self.offset + rows
        self:Draw()
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        if IsControlKeyDown() then return ns.SetRowHeight(db.rowH + delta) end
        self:Scroll(-delta * (IsShiftKeyDown() and self:Visible() - 1 or 3))
    end)
    list:SetScript("OnSizeChanged", function(self) if self.columns then self:Layout() self:Draw() end end)

    local t = CreateFrame("Button", nil, list)
    list.thumb = t
    t:SetWidth(BAR - 1)
    t.tex = t:CreateTexture(nil, "ARTWORK")
    t.tex:SetAllPoints()
    t.tex:SetTexture(0.4, 0.4, 0.44, 1)
    t:SetScript("OnEnter", function(self) self.tex:SetTexture(1, 0.3, 0.3, 1) end)
    t:SetScript("OnLeave", function(self) self.tex:SetTexture(0.4, 0.4, 0.44, 1) end)
    t:SetScript("OnMouseDown", function(self)
        local _, y = GetCursorPosition()
        self.y, self.from = y / self:GetEffectiveScale(), list.offset
        self:SetScript("OnUpdate", function()
            local _, now = GetCursorPosition()
            local way = list.body:GetHeight() - self:GetHeight()
            if way <= 0 then return end
            list.offset = floor(self.from + (self.y - now / self:GetEffectiveScale()) / way * max(0, #list.data - list:Visible()) + 0.5)
            list:Draw()
        end)
    end)
    t:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    return list
end
