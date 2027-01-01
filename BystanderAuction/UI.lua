-- BystanderAuction - okno, zakladki, opcje i komendy
local _, ns = ...

local floor, max, min, ipairs = math.floor, math.max, math.min, ipairs
local MIN_W, MIN_H = 780, 440
local TOP = 28                  -- gdzie zaczynaja sie zakladki
local HEIGHTS = { 14, 16, 18, 20, 22, 26, 30 }
local PAGES = { 10, 20, 40, 100, 10000 }

local db, win
local tabs = {}

local function place()
    local s = db.scale
    win:SetScale(s)
    win:SetWidth(max(MIN_W, db.width))
    win:SetHeight(max(MIN_H, db.height))
    win:ClearAllPoints()
    if db.pos then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.pos.x / s, db.pos.y / s)
    else
        win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16 / s, -90 / s)
    end
end

local function savePlace()
    win:StopMovingOrSizing()
    db.pos = { x = win:GetLeft() * db.scale, y = win:GetTop() * db.scale }
    db.width, db.height = floor(win:GetWidth() + 0.5), floor(win:GetHeight() + 0.5)
    place()
end

local function relayout()
    for _, l in ipairs({ ns.browse.list, ns.bids.list, ns.sell.owned, ns.sell.market }) do
        l:Layout()
        l:Draw()
    end
    ns.dirty = true
end

function ns.SetRowHeight(h)
    db.rowH = max(HEIGHTS[1], min(HEIGHTS[#HEIGHTS], h))
    relayout()
end

function ns.SetTab(i)
    if ns.tab ~= i then ns.CancelDeal() end
    ns.tab = i
    for k, t in ipairs(tabs) do
        if k == i then t.page:Show() else t.page:Hide() end
        t:Set(t.label:GetText(), true, k == i)
    end
    -- przy otwartej sprzedazy gra wklada przedmiot klikniety w torbie prawym przyciskiem do pola aukcji
    SetAuctionsTabShowing(i == 3 and ns.shown and true or false)
    ns.dirty = true
end

---------------------------------------------------------------------------
-- Opcje
---------------------------------------------------------------------------
local function nextOf(list, value)
    for _, v in ipairs(list) do if v > value then return v end end
    return list[1]
end

local function options()
    local dress = GetCVarBool("auctionDisplayOnCharacter")
    return {
        { text = ("Wysokosc wiersza: %d (takze Ctrl + kolko myszy)"):format(db.rowH), keep = true, func = function() ns.SetRowHeight(nextOf(HEIGHTS, db.rowH)) end },
        { text = ("Skala okna: %d%%"):format(db.scale * 100 + 0.5), keep = true, func = function()
            local s = floor(db.scale * 100 + 0.5) + 10
            db.scale = (s > 140 and 70 or s) / 100
            place()
        end },
        { text = db.pages >= 10000 and "Wczytuj bez pytania: wszystko" or ("Wczytuj bez pytania do %d aukcji"):format(db.pages * 50), keep = true,
            func = function() db.pages = nextOf(PAGES, db.pages) end },
        { text = "Panel kategorii i filtrow", checked = db.side, keep = true, func = function() db.side = not db.side ns.browse:Layout() end },
        { text = "Sprawdzaj ceny innych przy wystawianiu", checked = db.market, keep = true, func = function() db.market = not db.market end },
        { text = "Pokazuj wybrany przedmiot na postaci", checked = dress and true or false, keep = true,
            func = function() SetCVar("auctionDisplayOnCharacter", dress and "0" or "1") end },
        { text = "Motyw: " .. ns.Metal.ThemeName(), keep = true, func = function() ns.Metal.NextTheme(db) end },
        { text = "Domyslne polozenie i rozmiar", func = ns.ResetWindow },
        { text = "Otworz teraz okno gry", func = ns.OpenBlizzard },
    }
end

function ns.ResetWindow()
    db.pos = nil
    for _, k in ipairs({ "scale", "width", "height", "rowH" }) do db[k] = ns.defaults[k] end
    place()
    relayout()
end

---------------------------------------------------------------------------
-- Otwieranie i zamykanie
---------------------------------------------------------------------------
function ns.Open()
    if win:IsShown() then return end
    ns.shown = true
    win:Show()
    ns.SetTab(ns.tab or 1)
    PlaySound("AuctionWindowOpen")
    GetBidderAuctionItems(0)
    GetOwnerAuctionItems(0)
end

function ns.Close() win:Hide() end

-- Oryginalne okno, bez konczenia rozmowy z aukcjonerem.
function ns.OpenBlizzard()
    if not ns.shown then ns.Print("najpierw porozmawiaj z aukcjonerem.") return end
    ns.switching = true
    win:Hide()
    ns.switching = nil
    AuctionFrame_LoadUI()
    AuctionFrame_Show()
end

local function onHide()
    if not ns.shown then return end
    ns.shown = nil
    ns.ResetScan()
    if ns.menu then ns.menu:Hide() end
    GameTooltip:Hide()
    SetAuctionsTabShowing(false)
    PlaySound("AuctionWindowClose")
    if not ns.switching then CloseAuctionHouse() end
end

function ns.InitUI()
    db = ns.db
    win = CreateFrame("Frame", "BystanderAuctionFrame", UIParent)
    ns.win = win
    win:Hide()
    ns.Skin(win, 0.93)
    win:SetFrameStrata("MEDIUM")
    win:SetToplevel(true)               -- klik wysuwa okno przed torby, a klik w torbe odwrotnie
    win:SetMovable(true)
    win:SetResizable(true)
    win:SetMinResize(MIN_W, MIN_H)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", savePlace)
    win:SetScript("OnHide", onHide)
    place()
    local head = win:CreateTexture(nil, "BORDER")
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(22)
    ns.Metal.Head(head, win)
    local title = ns.Text(win, 13)
    title:SetPoint("TOPLEFT", 7, -5)
    local function titleTheme()
        title:SetText("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "Auction|r")
    end
    titleTheme()
    ns.Metal.OnTheme(titleTheme)
    ns.IconButton(win, "close", "Zamknij", -5, function() win:Hide() end)
    ns.IconButton(win, "options", "Opcje", -23, function(self) ns.Menu(self, options) end)

    local x = 130
    for i, t in ipairs({ { "Szukaj", ns.CreateBrowse }, { "Moje licytacje", ns.CreateBids }, { "Sprzedaz", ns.CreateSell } }) do
        local b = ns.Button(win, 100, t[1], function() ns.SetTab(i) end)
        b:SetPoint("TOPLEFT", x, -2)
        x = x + 103
        b.page = t[2](win)
        b.page:SetPoint("TOPLEFT", 0, -TOP)
        b.page:SetPoint("BOTTOMRIGHT", 0, 22)
        b.page:Hide()
        tabs[i] = b
    end
    ns.tabs = tabs

    win.note = ns.Text(win, 12)
    win.note:SetPoint("BOTTOMLEFT", 8, 4)
    win.note:SetPoint("BOTTOMRIGHT", -170, 4)
    win.note:SetHeight(14)
    win.money = ns.Text(win, 12, "RIGHT")
    win.money:SetPoint("BOTTOMRIGHT", -22, 4)

    local grip = CreateFrame("Button", nil, win)
    win.grip = grip
    grip:SetWidth(14)
    grip:SetHeight(14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(win:GetFrameLevel() + 10)
    for i = 1, 3 do
        local t = grip:CreateTexture(nil, "ARTWORK")
        t:SetTexture(0.55, 0.55, 0.58, 1)
        t:SetWidth(i * 4 - 1)
        t:SetHeight(1)
        t:SetPoint("BOTTOMRIGHT", 0, (3 - i) * 3)
    end
    grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", savePlace)
    grip:SetScript("OnEnter", function(self) ns.Tip(self, "Zmien rozmiar okna") end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local acc = 0
    win:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.1 then return end
        acc = 0
        ns.Tick()
        local page, now = tabs[ns.tab].page, GetTime()
        -- przy tysiacach aukcji kolejne strony pokazujemy co 2 s, klikniecia dalej dzialaja od razu
        if not ns.dirty or ns.dirty == "page" and page.heavy and now < page.nextDraw then return end
        ns.dirty, page.nextDraw = nil, now + 2
        page:Refresh()
        if page.bar then page.bar:Update() end
        win.note:SetText(ns.note or "")
        win.money:SetText(ns.Money(GetMoney()))
    end)
    table.insert(UISpecialFrames, "BystanderAuctionFrame")       -- Escape zamyka okno

    -- Shift + klik na przedmiocie wpisuje jego nazwe, jak w oknie gry
    hooksecurefunc("ChatEdit_InsertLink", function(text)
        if not text or not ns.shown or ns.tab ~= 1 or ChatEdit_GetActiveWindow() or not text:find("item:", 1, true) then return end
        local name = GetItemInfo(text)
        if not name then return end
        ns.browse.name:Put(name)
        ns.dirty = true
        -- gra nie wie, ze klikniecie zostalo obsluzone, i otwiera okienko dzielenia stacka
        ns.After("split", 0, function() if StackSplitFrame:IsShown() then StackSplitFrame:Hide() end end)
    end)

    SLASH_BYSTANDERAUCTION1, SLASH_BYSTANDERAUCTION2 = "/bauc", "/bystanderauction"
    SlashCmdList["BYSTANDERAUCTION"] = function(msg)
        local cmd = msg:match("^%s*(%S*)"):lower()
        if cmd == "okno" then
            db.on = not db.on
            ns.Takeover()
            ns.Print(db.on and "aukcjoner otwiera BystanderAuction." or "aukcjoner otwiera okno gry. Powrot: /bauc okno")
        elseif cmd == "reset" then
            ns.ResetWindow()
            ns.Print("przywrocono polozenie, rozmiar i wysokosc wierszy.")
        else
            ns.Print("okno otwiera sie u aukcjonera. /bauc okno - przelacz miedzy tym oknem a oknem gry, /bauc reset - domyslne polozenie i rozmiar")
        end
    end
end
