-- Atrapa klienta 3.3.5a i serwera aukcji. Nieznana metoda albo funkcja konczy test bledem.
NOW=1000; CHAT={}; FRAMES={}; LOCK=false; TRUSTED=0; UNITS={}; AURAS={}; CASTS={}; CHANNELS={}; PAGE=1; BONUS=0; ACTIONS={}; RANGE={}
BINDS={}; OVERRIDE={}; HOVER={}; CLASS="WARRIOR"; COMBO=0; RUNEUSED={}; TOTEMS={}; VEHICLE=false; CANEXIT=false; AIM=false; FORMS=0
RELOADS=0; LEVEL=80; WATCHED=false; XP={0,1000}; REST=false; HAPPYNESS=3; NAMES={}; PLAYERS={}; POPUPS={}; MARK=false; TIPOWNER=false; TIP={}; ROLLS={}; RANKS=false; OWNICON=false
bit={band=function(a,b) local r,p=0,1 while a>0 and b>0 do if a%2==1 and b%2==1 then r=r+p end a=math.floor(a/2) b=math.floor(b/2) p=p*2 end return r end}
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function GetTime() return NOW end
function InCombatLockdown() return LOCK end
SHIFT=false function IsShiftKeyDown() return SHIFT end
function trusted(f,...) TRUSTED=TRUSTED+1 local r={pcall(f,...)} TRUSTED=TRUSTED-1 if not r[1] then error(r[2],0) end return unpack(r,2,20) end

local M={}
local function def(names) for n in names:gmatch("%S+") do M[n]=function() end end end
def[[SetToplevel SetTextInsets ClearFocus RegisterForClicks RegisterForDrag SetClampedToScreen StartMoving StopMovingOrSizing SetShadowColor SetShadowOffset SetHighlightTexture SetCooldown]]
function M:SetDesaturated(v) assert(self.kind=="Texture") self.grey=v return 1 end
-- chroniona jest ramka bezpieczna, jej przodkowie i wszystko, do czego jest zaczepiona
local function prot(f,seen)
 if f.secure then return true end
 seen=seen or {} if seen[f] then return false end seen[f]=true
 for _,k in ipairs(f.kids) do if k.kids and prot(k,seen) then return true end end
 for k in pairs(f.anchored) do if k.kids and prot(k,seen) then return true end end
 return false
end
PROTECTED=prot
local function guard(f,what) if LOCK and TRUSTED==0 and f.kids and prot(f) then error("AKCJA ZABLOKOWANA W WALCE: "..what.." "..tostring(f.name),3) end end
local function new(kind,parent,layer,name)
 local o=setmetatable({kind=kind,parent=parent,layer=layer,name=name,pts={},scripts={},shown=true,ev={},kids={},anchored={},attr={},w=0,h=0,alpha=1,enabled=true,level=parent and (parent.level or 0)+1 or 0,strata=parent and parent.strata or "MEDIUM"},{__index=M})
 if parent then table.insert(parent.kids,o) end return o end
function CreateFrame(k,name,parent,template)
 assert(({Frame=1,Button=1,CheckButton=1,StatusBar=1,Cooldown=1,ScrollFrame=1,EditBox=1})[k] or template=="Blizzard",k)
 assert(template==nil or template=="SecureHandlerStateTemplate" or template=="SecureUnitButtonTemplate" or template=="BlizzardSecure" or template=="Blizzard" or template=="ContainerFrameItemButtonTemplate",template)
 local f=new(k,parent,nil,name) FRAMES[#FRAMES+1]=f if name then _G[name]=f end
 if template=="ContainerFrameItemButtonTemplate" then itemButton(f) elseif template and template~="Blizzard" then f.secure=true end
 if template=="SecureHandlerStateTemplate" then f.refs={} f.SetFrameRef=function(s,l,r) assert(r.kids) guard(s,"SetFrameRef") s.refs[l]=r end end
 return f end
function M:CreateTexture(n,l) local t=new("Texture",self,l,n) if n then _G[n]=t end return t end
function M:CreateFontString(n,l) local t=new("FontString",self,l,n) if n then _G[n]=t end return t end
function M:GetObjectType() return self.kind end
function M:GetName() return self.name end
function M:GetParent() return self.parent end
local function pick(f,region) local t={} for _,k in ipairs(f.kids) do if (k.kind=="Texture" or k.kind=="FontString")==region then t[#t+1]=k end end return t end
function M:GetRegions() return unpack(pick(self,true)) end
function M:GetChildren() return unpack(pick(self,false)) end
function M:GetNumChildren() return #pick(self,false) end
function M:SetParent(p) guard(self,"SetParent")
 for i,k in ipairs(self.parent.kids) do if k==self then table.remove(self.parent.kids,i) break end end self.parent=p table.insert(p.kids,self) end
function M:UnregisterEvent(e) self.ev[e]=nil end
function M:SetScript(n,f) assert(f==nil or type(f)=="function") self.scripts[n]=f end
function M:HookScript(n,f) local o=self.scripts[n] self.scripts[n]=o and function(...) o(...) f(...) end or f end
function M:RegisterEvent(e) assert(type(e)=="string") self.ev[e]=true end
function vis(f) while f do if not f.shown then return false end f=f.parent end return true end
local function shown(f,on)
 if f.shown==on then return end local was=vis(f) f.shown=on local now=vis(f) if was~=now and f.scripts[now and "OnShow" or "OnHide"] then f.scripts[now and "OnShow" or "OnHide"](f) end end
function M:Show() guard(self,"Show") shown(self,true) end
function M:Hide() guard(self,"Hide") shown(self,false) end
function M:IsShown() return self.shown end
function M:SetPoint(p,a,b,c,d) guard(self,"SetPoint") assert(({TOP=1,BOTTOM=1,LEFT=1,RIGHT=1,CENTER=1,TOPLEFT=1,TOPRIGHT=1,BOTTOMLEFT=1,BOTTOMRIGHT=1})[p],p)
 local rel,rp,x,y=self.parent,p,0,0
 if type(a)=="number" then x,y=a,b elseif a~=nil then rel=a if type(b)=="string" then rp,x,y=b,c or 0,d or 0 else x,y=b or 0,c or 0 end end
 assert(type(rel)=="table" and rel~=self and type(x)=="number" and type(y)=="number" and x==x and y==y)
 if self.kids and rel.anchored then rel.anchored[self]=true end
 for i,q in ipairs(self.pts) do if q[1]==p then table.remove(self.pts,i) break end end
 table.insert(self.pts,{p,rel,rp,x,y}) end
function M:SetAllPoints(r) r=r or self.parent self.pts={{"TOPLEFT",r,"TOPLEFT",0,0},{"BOTTOMRIGHT",r,"BOTTOMRIGHT",0,0}} end
function M:ClearAllPoints() guard(self,"ClearAllPoints") for _,q in ipairs(self.pts) do if q[2].anchored then q[2].anchored[self]=nil end end self.pts={} end
function M:SetWidth(v) guard(self,"SetWidth") assert(type(v)=="number" and v==v) self.w=v end
function M:SetHeight(v) guard(self,"SetHeight") assert(type(v)=="number" and v==v) self.h=v end
function M:SetScale(s) guard(self,"SetScale") assert(s>0) self.scale=s end
function M:SetFrameLevel(l) assert(l>=0) self.level=l end
function M:SetFrameStrata(s) assert(({BACKGROUND=1,LOW=1,MEDIUM=1,HIGH=1,DIALOG=1,FULLSCREEN=1,FULLSCREEN_DIALOG=1})[s],s) guard(self,"SetFrameStrata") self.strata=s end
function M:SetAlpha(a) assert(a>=0 and a<=1.0001,a) self.alpha=a end
function M:GetAlpha() return self.alpha end
function M:EnableMouse(v) guard(self,"EnableMouse") self.mouse=v end
function M:EnableMouseWheel(v) self.wheel=v end
function M:SetMovable(v) guard(self,"SetMovable") self.movable=v end
function M:SetUserPlaced(v) assert(self.movable) self.placed=v end
function M:IsUserPlaced() return self.placed end
function M:SetResizable(v) self.resizable=v end function M:SetMinResize(w,h) assert(w and h) end function M:SetMaxResize(w,h) assert(w and h) end
function M:SetClampRectInsets(...) assert(select("#",...)==4) self.insets={...} end
-- okno wiadomosci, pole tekstowe i przewijanie
function M:SetFading(v) assert(type(v)=="boolean") self.fading=v end function M:SetTimeVisible(v) assert(type(v)=="number") self.visible=v end
function M:ScrollUp() self.at=(self.at or 0)+1 end function M:ScrollDown() self.at=math.max(0,(self.at or 0)-1) end function M:PageUp() self.at=(self.at or 0)+10 end
function M:PageDown() self.at=math.max(0,(self.at or 0)-10) end function M:ScrollToTop() self.at=99 end function M:ScrollToBottom() self.at=0 end function M:AtBottom() return (self.at or 0)==0 end
-- historia wpisow prowadzona przez gre; altArrows: strzalki dzialaja tylko z Altem
function M:SetAltArrowKeyMode(v) assert(self.kind=="EditBox") self.altArrows=v and true or false end
function M:AddHistoryLine(t) assert(self.kind=="EditBox") self.lines=self.lines or {} table.insert(self.lines,t) if #self.lines>32 then table.remove(self.lines,1) end self.at=nil end
function ARROW(e,key,alt) if e.altArrows and not alt or not e.lines then return end e.at=math.max(1,math.min(#e.lines,(e.at or #e.lines+1)+(key=="UP" and -1 or 1))) e:SetText(e.lines[e.at]) end
function M:SetMultiLine(v) assert(self.kind=="EditBox") end function M:SetAutoFocus(v) assert(self.kind=="EditBox") end function M:SetFocus() assert(self.kind=="EditBox") FOCUS=self end function M:HighlightText() assert(self.kind=="EditBox") self.lit=true end
function M:SetScrollChild(c) assert(self.kind=="ScrollFrame" and c.parent==self) self.child=c end function M:SetVerticalScroll(v) assert(v>=0) self.v=v end function M:GetVerticalScroll() return self.v or 0 end function M:GetVerticalScrollRange() return 120 end
function M:GetID() return self.id or 0 end function M:GetFontString() return self.fs end
function M:GetFont() return self.face,self.font,self.outline end
FOCUS=false
function M:GetFrameLevel() return self.level end
function M:GetEffectiveScale() return 1 end
-- polozenie na ekranie (poczatek w lewym dolnym rogu)
function RECT(o)
 if o==UIParent or o==WorldFrame then return 0,0,1365,768 end
 local s=1 do local f=o while f do s=s*(f.scale or 1) f=f.parent end end
 local w,h=o.w*s,o.h*s if o.kind=="FontString" and o.w==0 then w=o:GetStringWidth()*s end if o.kind=="FontString" and o.h==0 then h=(o.font or 12)*s end
 local X,Y={},{}
 for _,p in ipairs(o.pts) do local l,b,r,t=RECT(p[2])
  local ax=p[3]:find("LEFT") and l or p[3]:find("RIGHT") and r or (l+r)/2 local ay=p[3]:find("TOP") and t or p[3]:find("BOTTOM") and b or (t+b)/2
  X[p[1]:find("LEFT") and "l" or p[1]:find("RIGHT") and "r" or "c"]=ax+p[4]*s Y[p[1]:find("TOP") and "t" or p[1]:find("BOTTOM") and "b" or "c"]=ay+p[5]*s end
 local l,r if X.l and X.r then l,r=X.l,X.r elseif X.l then l,r=X.l,X.l+w elseif X.r then l,r=X.r-w,X.r else l=(X.c or 0)-w/2 r=l+w end
 local b,t if Y.b and Y.t then b,t=Y.b,Y.t elseif Y.b then b,t=Y.b,Y.b+h elseif Y.t then b,t=Y.t-h,Y.t else b=(Y.c or 0)-h/2 t=b+h end
 return l,b,r,t end
local function size(f) if f.w==0 and #f.pts>1 then local l,b,r,t=RECT(f) return r-l,t-b end return f.w,f.h end
function M:GetWidth() return (size(self)) end
function M:GetHeight() return (select(2,size(self))) end
function M:GetLeft() return (RECT(self)) end
function M:GetRight() return (select(3,RECT(self))) end
function M:SetDrawLayer(l) assert(({BACKGROUND=1,BORDER=1,ARTWORK=1,OVERLAY=1})[l]) self.layer=l end
function M:SetID(i) self.id=i end
function M:GetNormalTexture() return self.normal end
function M:GetBottom() return (select(2,RECT(self))) end
function M:GetCenter() local l,b,r,t=RECT(self) return (l+r)/2,(b+t)/2 end
function M:SetBackdrop(b) self.bd=b end
function M:SetBackdropColor(...) self.bdc={...} end
function M:SetBackdropBorderColor(...) assert(select("#",...)>=3) self.bdb={...} end
function M:SetTexture(a,b,c,d) if type(a)=="string" and a:find("BRAK") then return end if type(a)=="number" then self.rgba={a,b,c,d or 1} self.tex=nil else self.tex=a self.rgba=nil end end
function M:GetTexture() return self.tex end
function M:SetBlendMode(m) assert(self.kind=="Texture" and (m=="ADD" or m=="BLEND")) self.blend=m end
function M:SetTexCoord(...) assert(select("#",...)==4) self.tc={...} end
function M:SetVertexColor(r,g,b,a) assert(type(b)=="number") self.vc={r,g,b,a or 1} self.grad=nil end
function M:GetVertexColor() return unpack(self.vc or {1,1,1,1}) end
function M:SetGradientAlpha(o,...) assert(o=="VERTICAL" or o=="HORIZONTAL") assert(select("#",...)==8) for i=1,8 do assert(type((select(i,...)))=="number") end self.grad={o,...} end
function M:SetFont(f,s,o) assert((self.kind=="FontString" or self.kind=="EditBox" or self.kind=="ScrollingMessageFrame") and type(s)=="number") assert(({["Fonts\\ARIALN.TTF"]=1,["Fonts\\FRIZQT__.TTF"]=1,["Fonts\\MORPHEUS.TTF"]=1,["Fonts\\SKURRI.TTF"]=1})[f],f) self.font=s self.face=f self.outline=o end
function M:SetText(t) assert((self.kind=="FontString" or self.kind=="EditBox") and self.font,"brak czcionki") self.text=t and tostring(t) end
function M:GetText() return self.text end
function M:SetTextColor(r,g,b) assert(type(b)=="number") self.tcol={r,g,b} end
function M:SetJustifyH(j) self.j=j end
function M:GetStringWidth() local s=(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") return #s*(self.font or 12)*0.45 end
function M:GetStatusBarColor() return unpack(self.sbc) end
function M:GetMinMaxValues() return 0,self.top end
function M:GetValue() return self.val end
-- ponizej: to, co potrzebne do domu aukcyjnego
local function text(self,t) assert((self.kind=="FontString" or self.kind=="EditBox") and self.font,"brak czcionki") t=t and tostring(t) or "" 
 if self.kind=="EditBox" then assert(not self.numeric or t:match("^%d*$"),"litery w polu liczbowym: "..t) if self.letters then t=t:sub(1,self.letters) end end
 self.text=t if self.kind=="EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
M.SetText=text
function M:GetText() if self.kind=="EditBox" then return self.text or "" end return self.text end
function M:SetNumeric(v) assert(self.kind=="EditBox") self.numeric=v end function M:SetMaxLetters(n) assert(self.kind=="EditBox") self.letters=n end
function M:IsVisible() return vis(self) end
function M:Enable() self.enabled=true end function M:Disable() self.enabled=false end
function M:GetHighlightTexture() self.hlt=self.hlt or {SetVertexColor=function() end} return self.hlt end
function M:StartSizing(p) assert(self.resizable and p) end
function M:GetTop() return (select(4,RECT(self))) end
function M:GetFrameLevel() return self.level end
-- wpisanie przez gracza
function type_in(e,t) assert(vis(e),"niewidoczne pole") if e.scripts.OnEditFocusGained then e.scripts.OnEditFocusGained(e) end e:SetText(t) if e.scripts.OnEditFocusLost then e.scripts.OnEditFocusLost(e) end end

function fire(e,...) for i=1,#FRAMES do local f=FRAMES[i] if f.ev[e] then f.scripts.OnEvent(f,e,...) end end end
TIMED={} function later(t,f) TIMED[#TIMED+1]={NOW+t,f} end
local function sizes() for i=1,#FRAMES do local f=FRAMES[i] if f.scripts.OnSizeChanged then local w,h=f:GetWidth(),f:GetHeight() if w~=f.sw or h~=f.sh then f.sw,f.sh=w,h f.scripts.OnSizeChanged(f,w,h) end end end end
function step(t) for _=1,math.floor(t/0.05+0.5) do NOW=NOW+0.05
 local due={} for i=#TIMED,1,-1 do if NOW>=TIMED[i][1] then table.insert(due,1,table.remove(TIMED,i)[2]) end end for _,f in ipairs(due) do f() end
 sizes() for i=1,#FRAMES do local f=FRAMES[i] if f.scripts.OnUpdate and vis(f) then f.scripts.OnUpdate(f,0.05) end end end end
HARD=false
function click(b,btn) assert(vis(b),"niewidoczny przycisk") if not b.enabled then return false end HARD=true b.scripts.OnClick(b,btn or "LeftButton") HARD=false return true end

UIParent=CreateFrame("Frame","UIParent") UIParent.w=1365 UIParent.h=768
WorldFrame=CreateFrame("Frame","WorldFrame") WorldFrame.w=1365 WorldFrame.h=768 WorldFrame.strata="BACKGROUND"
StackSplitFrame=CreateFrame("Frame","StackSplitFrame",UIParent) StackSplitFrame.shown=false
TIP={} GameTooltip=setmetatable({},{__index=function(_,k) assert(({SetOwner=1,Show=1,Hide=1,SetText=1,AddLine=1,AddDoubleLine=1,SetHyperlink=1,SetAuctionSellItem=1,ClearAllPoints=1,SetPoint=1})[k],k) return function(_,a,b) if k=="SetOwner" then TIP={} elseif k=="AddDoubleLine" then TIP[#TIP+1]=a..": "..b elseif k=="SetText" or k=="AddLine" or k=="SetHyperlink" then assert(a) TIP[#TIP+1]=a end end end})
function GameTooltip_ShowCompareItem() end
SlashCmdList={} UISpecialFrames={} DEFAULT_CHAT_FRAME={AddMessage=function(_,m) CHAT[#CHAT+1]=m end}
CX,CY=5,5 function GetCursorPosition() return CX,CY end
function MouseIsOver(f) return HOVER[f] end
CTRL=false function IsControlKeyDown() return CTRL end
SOUNDS={} function PlaySound(s) SOUNDS[#SOUNDS+1]=s end
MODIFIED=false function IsModifiedClick() return MODIFIED end function HandleModifiedItemClick(l) ChatEdit_InsertLink(l) return true end
CHATOPEN=false function ChatEdit_GetActiveWindow() return CHATOPEN end function ChatEdit_InsertLink() return false end
CVARS={} function GetCVarBool(k) return CVARS[k]=="1" and 1 or nil end function SetCVar(k,v) CVARS[k]=v end DRESSED={} function DressUpItemLink(l) DRESSED[#DRESSED+1]=l end
MONEY=1000000 function GetMoney() return MONEY end function UnitLevel() return 80 end function UnitName(u) assert(u=="player") return "Ja" end
ITEM_QUALITY_COLORS={} for i,c in pairs{[-1]={1,1,1},[0]={.62,.62,.62},[1]={1,1,1},[2]={.12,1,0},[3]={0,.44,.87},[4]={.64,.21,.93},[5]={1,.5,0},[6]={.9,.8,.5}} do ITEM_QUALITY_COLORS[i]={r=c[1],g=c[2],b=c[3]} end
for i,n in pairs{[0]="Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom"} do _G["ITEM_QUALITY"..i.."_DESC"]=n end
INVTYPE_HEAD="Head" INVTYPE_CHEST="Chest" INVTYPE_FEET="Feet"
ERR_AUCTION_BID_PLACED="Bid accepted." ERR_ITEM_NOT_FOUND="The item was not found." ERR_NOT_ENOUGH_MONEY="You don't have enough money." ERR_AUCTION_HIGHER_BID="There is already a higher bid on that item."
ERR_AUCTION_BID_OWN="You cannot bid on your own auction." ERR_AUCTION_BID_INCREMENT="Your bid increment is too small." ERR_AUCTION_MIN_BID="You must meet the min bid." ERR_AUCTION_DATABASE_ERROR="Internal auction error." ERR_ITEM_MAX_COUNT="You can't carry any more of those items."

-- przedmioty: INFO[id] = { nazwa, jakosc, wymagany poziom, ilvl, cena vendora, ikona }
INFO={} function link(id,uid) return "|cffffffff|Hitem:"..id..":0:0:0:0:0:0:"..(uid or 0)..":80|h["..INFO[id][1].."]|h|r" end
function GetItemInfo(l) local x=INFO[tonumber(tostring(l):match("item:(%d+)"))] if x then return x[1],l,x[2],x[4],x[3],"","",20,"",x[6],x[5] end end
function GetAuctionItemClasses() return "Weapon","Armor","Container","Consumable","Glyph","Trade Goods","Projectile","Quiver","Recipe","Gem","Miscellaneous","Quest" end
function GetAuctionItemSubClasses(i) if i==2 then return "Miscellaneous","Cloth","Leather" elseif i==6 then return "Elemental","Cloth","Leather","Metal & Stone" end end
function GetAuctionInvTypes(i,j) if i==2 and j==2 then return "INVTYPE_HEAD",1,"INVTYPE_CHEST",nil,"INVTYPE_FEET",1 end end

-- serwer. AH[n] = { id=, item=, count=, min=, bid=, buy=, owner=, time=, high=, use=, sale= }
AH={} NEXT=1 LAG=0.2 SENT={} QUERY=false OPEN=false LASTQ=0 STALE=false OWNERLAG=false NAMELAG=false SHRINK=true DEAF=0 SILENT=false PLACED={} POSTED={} CANCELLED={} CLOSED=0 SORTS={}
CLIENT={list={},bidder={},owner={}} TOTAL=0
function auction(item,count,buy,owner,t) t=t or {} t.id=NEXT NEXT=NEXT+1 t.item,t.count,t.buy,t.owner=item,count,buy,owner t.min=t.min or math.max(1,math.floor(buy*0.8)) t.bid=t.bid or 0 t.time=t.time or 4 AH[#AH+1]=t return t end
function SortAuctionClearSort(k) SORTS[k]={} end function SortAuctionSetSort(k,c,r) assert(({quantity=1,name=1,minbidbuyout=1})[c] and type(r)=="boolean") table.insert(SORTS[k],c) end
function CanSendAuctionQuery(k) assert(k=="list") return OPEN and not QUERY and NOW-LASTQ>=0.3 end
local function copy(t) local n={} for k,v in pairs(t) do n[k]=v end return n end
local function reply(kind,out,total) CLIENT[kind]=out if kind=="list" then TOTAL=total end
 local e=({list="AUCTION_ITEM_LIST_UPDATE",bidder="AUCTION_BIDDER_LIST_UPDATE",owner="AUCTION_OWNED_LIST_UPDATE"})[kind]
 if kind=="list" and (OWNERLAG or NAMELAG) then for _,a in ipairs(out) do a.noowner=OWNERLAG a.noname=NAMELAG end later(0.3,function() for _,a in ipairs(out) do a.noowner,a.noname=nil end fire(e) end) end
 fire(e) end
function QueryAuctionItems(name,mn,mx,inv,class,sub,page,usable,quality)
 assert(CanSendAuctionQuery("list"),"zapytanie za wczesnie") assert(#name<=63 and page>=0 and (usable==nil or usable==1) and quality) assert(#SORTS.list<=12)
 SENT[#SENT+1]={name=name,min=mn,max=mx,inv=inv,class=class,sub=sub,page=page,usable=usable,quality=quality} QUERY=true LASTQ=NOW
 if DEAF>0 then DEAF=DEAF-1 later(5,function() QUERY=false end) return end
 if STALE then later(0.05,function() fire("AUCTION_ITEM_LIST_UPDATE") end) end
 later(LAG,function() QUERY=false if not OPEN then return end local all={} for _,a in ipairs(AH) do local x=INFO[a.item]
   if not a.sale and x[1]:lower():find(name:lower(),1,true) and (not usable or a.use~=false) and x[2]>=quality and (class~=2 or x.armor) then all[#all+1]=a end end
  table.sort(all,function(a,b) if a.buy~=b.buy then return a.buy<b.buy end return a.id<b.id end)
  local out={} for i=page*50+1,math.min(#all,page*50+50) do out[#out+1]=copy(all[i]) end reply("list",out,#all) end) end
function GetNumAuctionItems(k) return #CLIENT[k],k=="list" and TOTAL or #CLIENT[k] end
function GetAuctionItemInfo(k,i) local a=CLIENT[k][i] if not a or a.noname then return end local x=INFO[a.item]
 local high=a.high if k=="owner" then high=a.bidder elseif high then high=1 end
 return x[1],x[6],a.count,x[2],a.use~=false and 1 or nil,x[3],a.min,a.bid>0 and math.max(1,math.floor(a.bid*0.05)) or 0,a.buy,a.bid,high,not a.noowner and a.owner or nil,a.sale or 0 end
function GetAuctionItemLink(k,i) local a=CLIENT[k][i] return a and not a.noname and link(a.item,a.id) end
function GetAuctionItemTimeLeft(k,i) return CLIENT[k][i].time end
local function own(kind) return function(p) assert(p==0) if not OPEN then return end later(LAG,function() local out={} for _,a in ipairs(AH) do if kind=="owner" and a.owner=="Ja" or kind=="bidder" and a.mybid then out[#out+1]=copy(a) end end reply(kind,out) end) end end
GetBidderAuctionItems=own("bidder") GetOwnerAuctionItems=own("owner")
local function byId(id) for i,a in ipairs(AH) do if a.id==id then return a,i end end end
function PlaceAuctionBid(k,i,price) assert(HARD,"zakup bez klikniecia gracza") assert(OPEN) local c=assert(CLIENT[k][i],"zly numer aukcji") PLACED[#PLACED+1]={id=c.id,price=price,item=c.item,count=c.count}
 if SILENT then return end
 later(LAG,function() local a,n=byId(c.id)
  if not a then fire("UI_ERROR_MESSAGE",ERR_ITEM_NOT_FOUND) return end if a.owner=="Ja" then fire("UI_ERROR_MESSAGE",ERR_AUCTION_BID_OWN) return end
  if price<(a.bid>0 and a.bid+math.max(1,math.floor(a.bid*0.05)) or a.min) and price~=a.buy then fire("UI_ERROR_MESSAGE",ERR_AUCTION_HIGHER_BID) return end
  if a.buy>0 and price>=a.buy then MONEY=MONEY-a.buy+(a.high and a.bid or 0) table.remove(AH,n) if SHRINK then for j,x in ipairs(CLIENT[k]) do if x.id==a.id then table.remove(CLIENT[k],j) break end end end
  else MONEY=MONEY-price a.bid,a.high,a.mybid=price,true,true c.bid,c.high=price,true end
  fire("CHAT_MSG_SYSTEM",ERR_AUCTION_BID_PLACED) fire("PLAYER_MONEY") fire(k=="list" and "AUCTION_ITEM_LIST_UPDATE" or "AUCTION_BIDDER_LIST_UPDATE") end) end
function CanCancelAuction(i) local a=CLIENT.owner[i] return a and not a.sale end
function CancelAuction(i) assert(HARD,"anulowanie bez klikniecia") local a=assert(CLIENT.owner[i]) CANCELLED[#CANCELLED+1]=a.id later(LAG,function() local _,n=byId(a.id) table.remove(AH,n) end) end
-- pole sprzedazy: SLOT = { item, w stacku, razem }
SLOT=nil TABSHOWN=false function SetAuctionsTabShowing(v) assert(type(v)=="boolean") TABSHOWN=v end
function GetAuctionSellItemInfo() if not SLOT then return end local x=INFO[SLOT[1]] return x[1],x[6],SLOT[2],x[2],1,x[5]*SLOT[2],x[5],20,SLOT[3] end
function putSell(id,count,total) SLOT=id and {id,count,total} or nil fire("NEW_AUCTION_UPDATE") end
function ClickAuctionSellItemButton() putSell(nil) end function DropCursorMoney() end
function CalculateAuctionDeposit(d,n) assert(d>=1 and d<=3 and n) return d*n end
function StartAuction(bid,buy,d,n,num) assert(HARD) assert(SLOT and bid>=1 and bid==math.floor(bid) and buy==math.floor(buy),"zla cena") POSTED[#POSTED+1]={bid,buy,d,n,num} local id=SLOT[1]
 if num>1 then fire("AUCTION_MULTISELL_START",num) end for i=1,num do auction(id,n,buy,"Ja",{min=bid}) if num>1 then fire("AUCTION_MULTISELL_UPDATE",i,num) end end putSell(nil) end
function CloseAuctionHouse() CLOSED=CLOSED+1 OPEN=false end
BLIZZ=0 function AuctionFrame_LoadUI() end function AuctionFrame_Show() BLIZZ=BLIZZ+1 end
UIParent:SetScript("OnEvent",function(_,e) if e=="AUCTION_HOUSE_SHOW" then AuctionFrame_LoadUI() AuctionFrame_Show() end end) UIParent:RegisterEvent("AUCTION_HOUSE_SHOW")
function open() OPEN=true QUERY=false fire("AUCTION_HOUSE_SHOW") step(0.3) end
function close() OPEN=false fire("AUCTION_HOUSE_CLOSED") step(0.1) end
function hooksecurefunc(n,f) local o=assert(_G[n],n) rawset(_G,n,function(...) local r={o(...)} f(...) return unpack(r) end) end
