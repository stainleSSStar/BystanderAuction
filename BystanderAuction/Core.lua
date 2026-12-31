-- BystanderAuction - zwiezle okno domu aukcyjnego (WoW 3.3.5a)
-- Core: ustawienia, zdarzenia, zadania z opoznieniem, formatowanie
local ADDON, ns = ...

local GetTime, pairs, floor = GetTime, pairs, math.floor

ns.defaults = {
    on = true,              -- nasze okno zamiast okna gry
    theme = "classic",      -- classic albo jeden z neonowych motywow
    scale = 1, width = 980, height = 540, rowH = 18,
    side = true,            -- panel kategorii i filtrow
    mode = "items",         -- items: wiersz na przedmiot, offers: na identyczna oferte, all: na aukcje
    pages = 40,             -- tyle stron (po 50 aukcji) wczytujemy bez pytania
    market = true,          -- po wlozeniu przedmiotu do sprzedazy sprawdz ceny innych
    unit = true,            -- ceny w sprzedazy podawane za sztuke
    duration = 2,
}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "Auction|r: " .. msg)
end

-- short: od 100g bez miedziakow, zeby kolumny byly waskie; dokladna cena jest w opisie i przy zakupie
function ns.Money(copper, short)
    copper = floor(copper + 0.5)
    local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
    if short and g >= 100 then c = 0 end
    local out = {}
    if g > 0 then out[#out + 1] = g .. "|cffffd700g|r" end
    if s > 0 then out[#out + 1] = s .. "|cffc7c7cfs|r" end
    if c > 0 or #out == 0 then out[#out + 1] = c .. "|cffeda55fc|r" end
    return table.concat(out, " ")
end

-- ITEM_QUALITY_COLORS w 3.3.5a nie ma wpisu dla kazdej jakosci (np. 7)
function ns.QualityColor(q)
    local c = ITEM_QUALITY_COLORS[q] or ITEM_QUALITY_COLORS[1]
    return c.r, c.g, c.b
end

-- Brakujacy plik zostawia w grze poprzedni obrazek, dlatego najpierw czyscimy teksture.
function ns.SetIcon(t, icon)
    t:SetTexture(nil)
    t:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
end

---------------------------------------------------------------------------
-- Zadania z opoznieniem (3.3.5a nie ma C_Timer)
---------------------------------------------------------------------------
local jobs, due = {}, {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    local now = GetTime()
    for name, job in pairs(jobs) do
        if now >= job.at then due[#due + 1] = name end
    end
    for i = #due, 1, -1 do
        local job = jobs[due[i]]
        jobs[due[i]], due[i] = nil, nil
        if job then job.func() end
    end
    if not next(jobs) then self:Hide() end
end)

function ns.After(name, seconds, func)
    jobs[name] = { at = GetTime() + seconds, func = func }
    driver:Show()
end

---------------------------------------------------------------------------
-- Zdarzenia
---------------------------------------------------------------------------
-- Okno gry otwiera UIParent po AUCTION_HOUSE_SHOW; gdy go nie dostaje, zostaje tylko nasze.
function ns.Takeover()
    if ns.db.on then
        UIParent:UnregisterEvent("AUCTION_HOUSE_SHOW")
    else
        UIParent:RegisterEvent("AUCTION_HOUSE_SHOW")
    end
end

local events = {}

function events.ADDON_LOADED(name)
    if name ~= ADDON then return end
    BystanderAuctionDB = BystanderAuctionDB or {}
    local db = BystanderAuctionDB
    for k, v in pairs(ns.defaults) do
        if db[k] == nil then db[k] = v end
    end
    -- szerokosci, ukrycie i sortowanie kolumn osobno dla kazdej listy; ostatnie ceny wedlug nazwy
    for _, k in ipairs({ "cols", "hide", "sort", "prices" }) do db[k] = db[k] or {} end
    ns.db = db
    ns.Metal.UseTheme(db)
    ns.InitUI()
    ns.Takeover()
end

function events.AUCTION_HOUSE_SHOW()
    if ns.db.on then ns.Open() end
end

function events.AUCTION_HOUSE_CLOSED() ns.Close() end
function events.AUCTION_ITEM_LIST_UPDATE() ns.ListEvent() end
function events.AUCTION_BIDDER_LIST_UPDATE() ns.OwnEvent("bidder") end
function events.AUCTION_OWNED_LIST_UPDATE() ns.OwnEvent("owner") end
function events.NEW_AUCTION_UPDATE() ns.SellEvent() end
function events.AUCTION_MULTISELL_START(total) ns.MultiSell(0, total) end
function events.AUCTION_MULTISELL_UPDATE(done, total) ns.MultiSell(done, total) end
function events.AUCTION_MULTISELL_FAILURE() ns.MultiSell() end
function events.PLAYER_MONEY() ns.dirty = true end

function events.CHAT_MSG_SYSTEM(msg)
    if msg == ERR_AUCTION_BID_PLACED then ns.DealResult(true) end
end

function events.UI_ERROR_MESSAGE(msg)
    if msg == ERR_ITEM_NOT_FOUND or msg == ERR_NOT_ENOUGH_MONEY or msg == ERR_AUCTION_HIGHER_BID or msg == ERR_AUCTION_BID_OWN
        or msg == ERR_AUCTION_BID_INCREMENT or msg == ERR_AUCTION_MIN_BID or msg == ERR_AUCTION_DATABASE_ERROR or msg == ERR_ITEM_MAX_COUNT then
        ns.DealResult(false, msg)
    end
end

local f = CreateFrame("Frame")
for event in pairs(events) do f:RegisterEvent(event) end
f:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" or ns.db then events[event](...) end
end)
