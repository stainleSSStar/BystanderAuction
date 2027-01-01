-- BystanderAuction - klocki okna: przyciski, pola, kwoty, menu
local _, ns = ...

local MEDIA = "Interface\\AddOns\\BystanderAuction\\media\\"
local FLAT = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\ARIALN.TTF"
local floor, max = math.floor, math.max
ns.FLAT, ns.FONT, ns.MEDIA = FLAT, FONT, MEDIA

function ns.Skin(f, a) ns.Metal.Skin(f, a) end

function ns.Text(parent, size, justify)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(FONT, size)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetShadowOffset(1, -1)
    t:SetJustifyH(justify or "LEFT")
    return t
end

function ns.Tip(self, title, line)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(title)
    if line then GameTooltip:AddLine(line, 0.75, 0.75, 0.75, 1) end
    GameTooltip:Show()
end

local function hideTip() GameTooltip:Hide() end

function ns.Button(parent, width, label, func, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(width)
    b:SetHeight(20)
    ns.Skin(b, 1)
    b.label = ns.Text(b, 12, "CENTER")
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b.on = true
    -- lit: wybrana zakladka albo przycisk, na ktory warto spojrzec
    function b:Paint(hover)
        if self.lit then self:SetBackdropColor(ns.Metal.LIT[1], ns.Metal.LIT[2], ns.Metal.LIT[3], 1) else self:SetBackdropColor(ns.Metal.FACE[1], ns.Metal.FACE[2], ns.Metal.FACE[3], 1) end
        if hover and self.on then self:SetBackdropBorderColor(ns.Metal.HOVER[1], ns.Metal.HOVER[2], ns.Metal.HOVER[3], 1) else self:SetBackdropBorderColor(ns.Metal.LINE[1], ns.Metal.LINE[2], ns.Metal.LINE[3], 1) end
        if self.on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(0.45, 0.45, 0.48) end
    end
    function b:Set(text, on, lit)
        on, lit = on and true or false, lit and true or false
        if text ~= self.label:GetText() then self.label:SetText(text) end
        if on == self.on and lit == (self.lit or false) then return end
        self.on, self.lit = on, lit
        if on then self:Enable() else self:Disable() end
        self:Paint()
    end
    b:SetScript("OnEnter", function(self) self:Paint(true) if tip then ns.Tip(self, tip[1], tip[2]) end end)
    b:SetScript("OnLeave", function(self) self:Paint() hideTip() end)
    b:SetScript("OnClick", func)
    b:Paint()
    ns.Metal.OnTheme(function() b:Paint() end)
    return b
end

function ns.IconButton(parent, icon, tip, x, func)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(14)
    b:SetHeight(14)
    b:SetPoint("TOPRIGHT", x, -4)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture(MEDIA .. icon)
    t:SetVertexColor(0.75, 0.75, 0.75)
    b:SetScript("OnEnter", function(self) t:SetVertexColor(1, 0.3, 0.3) ns.Tip(self, tip) end)
    b:SetScript("OnLeave", function() t:SetVertexColor(0.75, 0.75, 0.75) hideTip() end)
    b:SetScript("OnClick", func)
    return b
end

-- Pole wyboru: value to stan, func(value) po zmianie.
function ns.Check(parent, width, label, func, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(width)
    b:SetHeight(18)
    b.box = b:CreateTexture(nil, "ARTWORK")
    b.box:SetWidth(10)
    b.box:SetHeight(10)
    b.box:SetPoint("LEFT", 2, 0)
    b.label = ns.Text(b, 12)
    b.label:SetPoint("LEFT", 17, 0)
    b.label:SetText(label)
    function b:SetValue(v)
        self.value = v and true or false
        ns.Metal.Box(self.box, self.value)
        local c = self.value and 1 or 0.75
        self.label:SetTextColor(c, c, c)
    end
    b:SetValue(false)
    b:SetScript("OnClick", function(self) self:SetValue(not self.value) func(self.value) end)
    b:SetScript("OnEnter", function(self) self.label:SetTextColor(1, 1, 1) if tip then ns.Tip(self, tip[1], tip[2]) end end)
    b:SetScript("OnLeave", function(self) self:SetValue(self.value) hideTip() end)
    return b
end

-- Pole tekstowe. changed(self) po kazdej zmianie, enter(self) po Enterze.
function ns.Edit(parent, width, hint, changed, enter)
    local e = CreateFrame("EditBox", nil, parent)
    e:SetWidth(width)
    e:SetHeight(20)
    ns.Skin(e, 1)
    e:SetBackdropColor(ns.Metal.WELL[1], ns.Metal.WELL[2], ns.Metal.WELL[3], 1)
    e:SetBackdropBorderColor(ns.Metal.LINE[1], ns.Metal.LINE[2], ns.Metal.LINE[3], 1)
    e:SetFont(FONT, 12)
    e:SetTextInsets(5, 4, 0, 0)
    e:SetAutoFocus(false)
    e.hint = ns.Text(e, 12)
    e.hint:SetPoint("LEFT", 5, 0)
    e.hint:SetTextColor(0.42, 0.42, 0.45)
    e.hint:SetText(hint or "")
    local function showHint(self)
        if self:GetText() == "" and not self.focus then self.hint:Show() else self.hint:Hide() end
    end
    e:SetScript("OnTextChanged", function(self)
        showHint(self)
        -- gra wysyla OnTextChanged takze bez zmiany tresci
        local text = self:GetText()
        if text == self.last then return end
        self.last = text
        if changed then changed(self) end
    end)
    e.last = ""
    -- zmiana z kodu: changed dotyczy tylko tego, co wpisal gracz
    function e:Put(v)
        self.last = tostring(v)
        self:SetText(v)
    end
    e:SetScript("OnEditFocusGained", function(self) self.focus = true self:HighlightText() self:SetBackdropBorderColor(ns.Metal.HOVER[1], ns.Metal.HOVER[2], ns.Metal.HOVER[3], 1) showHint(self) end)
    e:SetScript("OnEditFocusLost", function(self) self.focus = nil self:HighlightText(0, 0) self:SetBackdropBorderColor(ns.Metal.LINE[1], ns.Metal.LINE[2], ns.Metal.LINE[3], 1) showHint(self) end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() if enter then enter(self) end end)
    e:SetScript("OnTabPressed", function(self) if self.nextBox and self.nextBox:IsVisible() then self.nextBox:SetFocus() end end)
    ns.Metal.OnTheme(function()
        e:SetBackdropColor(ns.Metal.WELL[1], ns.Metal.WELL[2], ns.Metal.WELL[3], 1)
        local color = e.focus and ns.Metal.HOVER or ns.Metal.LINE
        e:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    end)
    return e
end

function ns.NumberEdit(parent, width, letters, hint, changed, enter)
    local e = ns.Edit(parent, width, hint, changed, enter)
    e:SetNumeric(true)
    e:SetMaxLetters(letters)
    function e:Value() return tonumber(self:GetText()) end
    return e
end

-- Kwota w trzech polach. Get zwraca miedziaki, changed() po zmianie przez gracza.
function ns.MoneyEdit(parent, changed)
    local m = CreateFrame("Frame", nil, parent)
    m:SetWidth(144)
    m:SetHeight(20)
    m.boxes = {}
    local x = 0
    for i, v in ipairs({ { 62, 6, "|cffffd700g|r" }, { 32, 2, "|cffc7c7cfs|r" }, { 32, 2, "|cffeda55fc|r" } }) do
        local e = ns.NumberEdit(m, v[1], v[2], "", changed)
        e:SetPoint("LEFT", x, 0)
        e:SetTextInsets(4, 13, 0, 0)
        local s = ns.Text(e, 12)
        s:SetPoint("RIGHT", -4, 0)
        s:SetText(v[3])
        x = x + v[1] + 3
        m.boxes[i] = e
    end
    m.boxes[1].nextBox, m.boxes[2].nextBox, m.boxes[3].nextBox = m.boxes[2], m.boxes[3], m.boxes[1]
    function m:Get()
        local b = self.boxes
        return (b[1]:Value() or 0) * 10000 + (b[2]:Value() or 0) * 100 + (b[3]:Value() or 0)
    end
    function m:Set(copper)
        copper = max(0, floor((copper or 0) + 0.5))
        local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
        self.boxes[1]:Put(g > 0 and g or "")
        self.boxes[2]:Put(s > 0 and s or "")
        self.boxes[3]:Put(c > 0 and c or "")
    end
    return m
end

---------------------------------------------------------------------------
-- Menu: lista { text, checked, func, keep } przy podanej ramce
---------------------------------------------------------------------------
local menu

local function drawMenu(list)
    local width = 60
    for i, item in ipairs(list) do
        local b = menu.items[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetHeight(18)
            b:SetPoint("TOPLEFT", 1, -3 - (i - 1) * 18)
            b:SetPoint("TOPRIGHT", -1, -3 - (i - 1) * 18)
            b:SetHighlightTexture(FLAT)
            b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
            b.box = b:CreateTexture(nil, "ARTWORK")
            b.box:SetWidth(10)
            b.box:SetHeight(10)
            b.box:SetPoint("LEFT", 7, 0)
            b.label = ns.Text(b, 12)
            b.label:SetPoint("LEFT", 23, 0)
            b:SetScript("OnClick", function(self)
                self.item.func()
                if self.item.keep then drawMenu(menu.build()) else menu:Hide() end
            end)
            menu.items[i] = b
        end
        b.item = item
        b.label:SetText(item.text)
        b.label:SetTextColor(item.r or 0.9, item.g or 0.9, item.b or 0.9)
        if item.checked == nil then
            b.box:Hide()
        else
            b.box:Show()
            ns.Metal.Box(b.box, item.checked)
        end
        b:Show()
        width = max(width, b.label:GetStringWidth())
    end
    for i = #list + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetWidth(width + 38)
    menu:SetHeight(6 + #list * 18)
end

function ns.Menu(anchor, build)
    if not menu then
        menu = CreateFrame("Frame", "BystanderAuctionMenu", UIParent)
        ns.menu = menu
        menu.items = {}
        ns.Skin(menu, 0.97)
        menu:SetFrameStrata("DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        menu:Hide()
        menu:SetScript("OnUpdate", function(self, elapsed)
            if MouseIsOver(self) or MouseIsOver(self.anchor) then self.away = 0 return end
            self.away = self.away + elapsed
            if self.away > 1.2 or not self.anchor:IsVisible() then self:Hide() end
        end)
    end
    if menu:IsShown() and menu.anchor == anchor then menu:Hide() return end
    menu.anchor, menu.build, menu.away = anchor, build, 0
    menu:SetScale(ns.db.scale)
    drawMenu(build())
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    menu:Show()
end
