unpack = unpack or table.unpack
ROOTS = {}
local noop = function() end
local M = {}
local SEQ = 0
local function new(kind, parent)
  SEQ = SEQ + 1
  local o = { _k = kind, _p = parent, _c = {}, _pts = {}, _s = {}, _shown = true, _w = 0, _h = 0, _seq = SEQ, _a = 1 }
  if parent then parent._c[#parent._c+1] = o end
  return setmetatable(o, { __index = function(t, k) return M[k] or (type(k)=="string" and k:match("^[A-Z][a-z]") and k~="Look" and k~="Fill" and k~="Refresh" and noop) or nil end })
end
ALLF = {}
function CreateFrame(kind, name, parent) local f = new(kind, parent) ALLF[#ALLF+1]=f if name then _G[name] = f end return f end
function M:CreateTexture(_, layer, _, lvl) local t = new("Texture", self) t._layer = layer or "ARTWORK" t._lvl = lvl or 0 return t end
function M:CreateFontString(_, layer) local t = new("Font", self) t._layer = layer or "OVERLAY" t._lvl=0 t._text="" return t end
function M:SetSize(w,h) self._w, self._h = w, h end
function M:SetWidth(w) self._w = w end
function M:SetHeight(h) self._h = h end
function M:GetWidth() return self._w end
function M:GetHeight() return self._h end
function M:SetPoint(p, a, b, c, d)
  local rel, rp, x, y
  if type(a) == "table" then
    rel = a
    if type(b) == "string" then rp, x, y = b, c, d else rp, x, y = p, b, c end
  else rel, rp, x, y = self._p, p, a, b end
  self._pts[p] = { rel, rp or p, x or 0, y or 0 }
end
function M:ClearAllPoints() self._pts = {} end
function M:SetAllPoints(o) o = o or self._p self._pts = { TOPLEFT={o,"TOPLEFT",0,0}, BOTTOMRIGHT={o,"BOTTOMRIGHT",0,0} } end
function M:Show() local w = self._shown self._shown = true if not w and self._s.OnShow then self._s.OnShow(self) end end
function M:Hide() self._shown = false end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self._shown end
function M:SetScript(n, f) self._s[n] = f end
function M:SetAlpha(a) self._a = a end
function M:SetFont(f, s, fl) self._font, self._size, self._fl = f, s, fl end
function M:GetFont() return self._font end
function M:SetText(t) self._text = tostring(t or "") if self._k=="EditBox" and self._s.OnTextChanged then self._s.OnTextChanged(self) end end
function M:GetText() return self._text or "" end
function M:GetStringWidth() return MEASURE(self._font, self._size, self._text) end
function M:SetTextColor(r,g,b) self._col = {r,g,b} end
function M:SetJustifyH(j) self._j = j end
function M:SetJustifyV(j) self._jv = j end
function M:SetSpacing(s) self._sp = s end
function M:SetWordWrap(w) self._nowrap = not w end
function M:SetShadowColor(r,g,b,a) self._sh = a end
function M:SetTexture(t) self._tex = t self._solid=nil end
function M:SetTexCoord(a,b,c,d) self._tc = {a,b,c,d} end
function M:SetVertexColor(r,g,b) self._vc = {r,g,b} end
function M:SetColorTexture(r,g,b,a) self._solid = {r,g,b,a or 1} self._tex=nil end
function M:SetDesaturated(d) self._des = d end
function M:GetFrameLevel() return 1 end
function M:GetScript(n) return self._s[n] end
UIParent = new("Frame") UIParent._w, UIParent._h = 1600, 900
Minimap = CreateFrame("Frame", nil, UIParent) Minimap._w, Minimap._h = 180, 180
GameTooltip = CreateFrame("Frame", nil, UIParent) GameTooltip._shown=false
UISpecialFrames = {} SlashCmdList = {} SOUNDKIT = {} STANDARD_TEXT_FONT = "GAME"
Enum = { UIMapType = { Continent = 2 } }
function GetLocale() return "enUS" end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function strtrim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
TODAY = { year=2027, month=8, day=4 } -- an ordinary day
date = function(f, t) if f == "*t" and not t then return TODAY end return os.date(f, t) end
C_Item = { GetItemCount=function(id, bank) return BAGS[id] and 1 or 0 end, GetItemNameByID=function() end, GetItemIconByID=function(id) return "ITEM"..id end, RequestLoadItemDataByID=noop, GetItemInfo=function() end }
C_AddOns = { GetAddOnMetadata=function() return "1.0.2" end }
C_QuestLog = { IsQuestFlaggedCompleted=function(q) return DONE[q] or false end }
local Z = { [1411]="Durotar",[1413]="The Barrens",[1414]="Kalimdor",[1415]="Eastern Kingdoms",[1416]="Alterac Mountains",[1417]="Arathi Highlands",[1418]="Badlands",[1419]="Blasted Lands",[1420]="Tirisfal Glades",[1421]="Silverpine Forest",[1422]="Western Plaguelands",[1423]="Eastern Plaguelands",[1425]="The Hinterlands",[1427]="Searing Gorge",[1428]="Burning Steppes",[1429]="Elwynn Forest",[1431]="Duskwood",[1432]="Loch Modan",[1434]="Stranglethorn Vale",[1435]="Swamp of Sorrows",[1436]="Westfall",[1437]="Wetlands",[1439]="Darkshore",[1441]="Thousand Needles",[1442]="Stonetalon Mountains",[1443]="Desolace",[1444]="Feralas",[1445]="Dustwallow Marsh",[1446]="Tanaris",[1447]="Azshara",[1448]="Felwood",[1452]="Winterspring",[1453]="Stormwind City",[1454]="Orgrimmar",[1455]="Ironforge",[1458]="Undercity",[2521]="Zephras Isle" }
-- continent, left(west), right, top(north), bottom
WB = { [1458]={0,873,-86,1850,1210}, [1429]={0,1535.42,-1935.42,-7939.58,-10254.2},[1436]={0,3016.67,-483.33,-9400,-11733.3},[1432]={0,-1993.75,-4752.08,-4487.5,-6327.08},[1431]={0,833.33,-1866.67,-9716.67,-11516.7},[1434]={0,2220.83,-4160.42,-11168.8,-15422.9},[1437]={0,-389.58,-4525,-2147.92,-4904.17},[1420]={0,3033.33,-1485.42,3837.5,825},[1421]={0,3450,-750,1666.67,-1133.33},[1417]={0,-866.67,-4466.67,-133.33,-2533.33},[1416]={0,783.33,-2016.67,1500,-366.67},[1425]={0,-1575,-5425,1466.67,-1100},[1422]={0,416.67,-3883.33,3366.67,500},[1423]={0,-2185.42,-6056.25,3799.99,1218.75},[1418]={0,-2079.17,-4566.67,-5889.58,-7547.92},[1427]={0,-322.92,-2554.17,-6100,-7587.5},[1428]={0,-266.67,-3195.83,-7031.25,-8983.33},[1435]={0,-2222.92,-4516.67,-9620.83,-11150},[1419]={0,-1241.67,-4591.67,-10566.7,-12800},[1455]={0,-713.59,-1504.22,-4569.24,-5096.85},[1453]={0,1722,-14,-7995,-9153},
[1413]={1,2622.92,-7510.42,1612.5,-5143.75},[1441]={1,-433.33,-4833.33,-3966.67,-6900},[1442]={1,3245.83,-1637.5,2916.67,-339.58},[1443]={1,4233.33,-262.5,452.08,-2545.83},[1439]={1,2941.67,-3608.33,8333.33,3966.67},[1445]={1,-975,-6225,-2033.33,-5533.33},[1446]={1,-218.75,-7118.75,-5875,-10475},[1447]={1,-3277.08,-8347.92,5341.67,1960.42},[1448]={1,1641.67,-4108.33,7133.33,3300},[1452]={1,-316.67,-7416.67,8533.33,3799.99},[1444]={1,5441.67,-1508.33,-2366.67,-6999.99} }
local function vec(x,y) return { x=x, y=y, GetXY=function(s) return s.x, s.y end } end
CreateVector2D = vec
C_Map = { GetMapInfo=function(id) return Z[id] and { name=Z[id], mapType=(id==1414 or id==1415) and 2 or 3 } end,
 GetWorldPosFromMapPos=function(m,v) local b=WB[m] if not b then return end return b[1], vec(b[4]+(b[5]-b[4])*v.y, b[2]+(b[3]-b[2])*v.x) end }
POS = { 0, 0, 0 } FACING = 0 LEVEL = 60
function UnitPosition() return POS[2], POS[3], 0, POS[1] end
function GetPlayerFacing() return FACING end
function UnitLevel() return LEVEL end
MYFACTION="Alliance" function UnitFactionGroup() return MYFACTION end
function InCombatLockdown() return false end
function IsShiftKeyDown() return false end
NOW = 1000 function GetTime() return NOW end function GetServerTime() return 1797900000 end
PlaySound = noop
function UnitName() end
function PlaySoundFile() return true, 1 end
function StopSound() end
C_Timer = { After=function() end, NewTicker=function(_, fn) TICKERS = TICKERS or {} TICKERS[#TICKERS+1] = fn return {} end }
C_ChatInfo = { SendAddonMessage=noop, RegisterAddonMessagePrefix=noop }
PARTY = {}
function IsInRaid() return false end function IsInGroup() return #PARTY>0 end function IsInGuild() return false end
function GetNumSubgroupMembers() return #PARTY end
function GetNormalizedRealmName() return "R" end
function UnitFullName(u) if u=="player" then return ME,"R" end return PARTY[tonumber(u:match("%d"))][1],"R" end
ME="Me" MYCLASS="MAGE" function UnitClass(u) if u=="player" then return MYCLASS,MYCLASS end local c=PARTY[tonumber(u:match("%d"))][2] return c,c end
local function cc(h) return { WrapTextInColorCode=function(_,t) return "|cff"..h..t.."|r" end } end
RAID_CLASS_COLORS = { MAGE=cc"3fc7eb", HUNTER=cc"aad372", PRIEST=cc"ffffff", WARRIOR=cc"c69b6d", ROGUE=cc"fff468" }
C_Minimap = { GetViewRadius=function() return 200 end } function GetCVarBool() return false end
Settings = setmetatable({}, { __index=function() return function() return setmetatable({}, {__index=function() return noop end}) end end })
MinimalSliderWithSteppersMixin = { Label={} }
OUT = {}
print = function(s) OUT[#OUT+1]=s end
Enum.TooltipDataType = { Item = 0 } ItemRefTooltip = CreateFrame("Frame", nil, UIParent)
TooltipDataProcessor = { AddTooltipPostCall=function(_, f) POST = f end }
