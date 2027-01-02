import io, contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test_pickup import *
g=Game(level=60); ns=g.ns; l=g.l
# rough map edges for the zones that have docks: continent, west, east, north, south
l.execute('''for m,b in pairs({[1411]={1,-1962,-7250,1808,-1716},[1420]={0,3034,-1485,3837,824},[1434]={0,2220,-4160,-11168,-15422},
[1413]={1,2622,-7510,1612,-5143},[1437]={0,-389,-4525,-2147,-4904},[1445]={1,-975,-6225,-2033,-5533},[1439]={1,2941,-3608,8333,3966},
[1438]={1,3814,-1277,11831,8437},[1453]={0,1380,36,-8278,-9175},[1424]={0,1066,-2133,400,-1733}}) do WB[m]=WB[m] or b end
MAP=1411 C_Map.GetBestMapForUnit=function() return MAP end''')
def at(m,x,y):
    g.g.MAP=m; loc=l.table_from({'map':m,'x':x,'y':y}); p=ns.WorldPos(loc); g.at((p[0],p[1],p[2])); return loc
def way(a,b,faction):
    ns.faction=faction; goal=l.table_from({'map':b[0],'x':b[1],'y':b[2]}); at(*a)
    legs=ns.Journey(goal); return ns.Directions(legs) if legs else None
r=way((1411,52,44),(1420,60,52),'Horde'); print(r); assert r=='Take the zeppelin from Orgrimmar to Undercity.'
r=way((1420,60,52),(1413,62,36),'Horde'); print(r); assert 'zeppelin from Undercity to Orgrimmar' in r
r=way((1437,10,60),(1439,37,44),'Alliance'); print(r); assert r=='Take the boat from Menethil Harbor to Auberdine.'
r=way((1438,55,60),(1439,37,44),'Alliance'); print(r); assert r=='Take the boat from Rut\'theran Village to Auberdine.'
assert way((1413,50,30),(1413,62,36),'Horde') is None

# Books glow only when picked: Show on map, Navigate, then plain again.
g=Game(level=60); ns=g.ns; loc=g.books[1].locs[1]
pin=ns.CreatePin(g.l.eval('CreateFrame("Frame")')); pin.SetSize(pin,20,20)
ns.StylePin(pin,loc,False,False); assert not pin.glow._shown
ns.StylePin(pin,loc,False,True); assert pin.glow._shown
ns.SetWaypoint(loc); ns.StylePin(pin,loc,False,False); assert pin.glow._shown
print('glow ok')

# The path on the world map.
g=Game(level=60); ns=g.ns; l=g.l; ns.faction='Horde'
l.execute('WB[1411]={1,-1962,-7250,1808,-1716} WB[1420]={0,3034,-1485,3837,824} WB[1415]={0,16000,-19000,11000,-16000} WB[1414]={1,17000,-19700,12800,-11700} C_Map.GetBestMapForUnit=function() return 1420 end')
l.execute('''C_Map.GetMapPosFromWorldPos=function(c,v,m) local b=WB[m] if not b or b[1]~=c then return end
 local n,w=v:GetXY() return m, CreateVector2D((b[2]-w)/(b[2]-b[3]), (b[4]-n)/(b[4]-b[5])) end''')
p=ns.WorldPos(l.table_from({'map':1420,'x':62,'y':65})); g.at((p[0],p[1],p[2]))
ns.SetWaypoint(l.table_from({'map':1411,'x':45,'y':40,'name':'test'}))
pts=ns.PathPoints(); assert len(pts)==4, len(pts)
layer=l.eval('(function() local f=CreateFrame("Frame") f.CreateLine=function() local o={} for _,k in ipairs({"SetColorTexture","SetThickness","SetStartPoint","SetEndPoint","Show","Hide"}) do o[k]=function() end end return o end return f end)()'); canvas=l.eval('CreateFrame("Frame")'); canvas.SetSize(canvas,1000,667)
for m in (1415,1414,1420): ns.DrawPath(layer,m,1,canvas)
ns.Guide(None); assert ns.navigating is None and ns.PathPoints() is None
ns.DrawPath(layer,1415,1,canvas)
n=0
def count(t):
    return sum(1 for v in t._c.values() if v._shown) if t._c else 0
print('path ok')

# Flight paths are used once a flight master has been opened.
g=Game(level=60); ns=g.ns; l=g.l; ns.faction='Horde'
l.execute('''WB[1458]={0,873,-86,1877,1237} WB[1420]={0,3034,-1485,3837,824} WB[1423]={0,-2185,-6056,3800,1219}
C_Map.GetBestMapForUnit=function() return 1420 end
NumTaxiNodes=function() return 2 end
TaxiNodeName=function(i) return ({"Undercity, Tirisfal","Light's Hope Chapel, Eastern Plaguelands"})[i] end
TaxiNodeGetType=function(i) return i==1 and "CURRENT" or "REACHABLE" end''')
p=ns.WorldPos(l.table_from({'map':1420,'x':62,'y':65})); g.at((p[0],p[1],p[2]))
goal=l.table_from({'map':1423,'x':80,'y':58})
assert not ns.char.taxi
ns.char.taxi=l.table_from({"Undercity, Tirisfal":True,"Light's Hope Chapel, Eastern Plaguelands":True})
r=ns.Directions(ns.Journey(goal)); print(r); assert r.startswith('Fly from Undercity to Light'), r
print('flight ok')

# Walked ground is remembered and followed, round a corner.
g=Game(level=60); ns=g.ns
for i in range(0,21): ns.Tread('me',0,i*30,0)
for i in range(1,21): ns.Tread('me',0,600,i*30)
way=ns.WalkPath(0,0,0,600,600); assert way, 'no path'
assert any(p[2]>500 and p[3]<100 for p in way.values()), 'did not follow the corner'
ns.db.learn=False; assert ns.WalkPath(0,0,0,600,600) is None
ns.db.learn=True; assert ns.WalkPath(1,0,0,600,600) is None
g.tick(.05,40); print('trails ok')

# Paths passed between players.
a=Game(level=60); b=Game(level=60)
for i in range(0,21): a.ns.Tread('player',0,i*30,-300)
msgs=[]
while True:
    m=a.ns.PackTrail()
    if not m: break
    assert len(m)<=255, len(m); msgs.append(m)
assert msgs
for i,m in enumerate(msgs): b.ns.HearTrail(m,'x%d'%i)
assert b.ns.WalkPath(0,0,-300,600,-300), 'nothing learned'
size=b.ns.db.trails.size
for bad in ('T;9;1,1 1,2','T;0;1,1 500,500','hello','T;0;99999,1 99999,2'): b.ns.HearTrail(bad,bad)
assert b.ns.db.trails.size==size
print('sharing ok')

# With Shortest Path Forever installed, a picked book is handed to it.
g=Game(level=60); ns=g.ns; l=g.l; loc=g.books[1].locs[1]
l.execute("""SPF={calls={}}
ShortestPathForever={API={version=1,
 Navigate=function(o,m,x,y) SPF.owner,SPF.x,SPF.stop=o,x,1 return not SPF.refuse end,
 CurrentStop=function() return SPF.stop end,
 Cancel=function() SPF.stop=nil SPF.cancelled=true return true end,
 Ended=function() return SPF.why end}}""")
ns.SetWaypoint(loc); assert ns.Handed() and ns.PathPoints() is None
assert g.g.SPF.owner=='LongOverdue' and 0<=g.g.SPF.x<=1
# cancelled over there: we don't carry on with it
l.execute('SPF.stop=nil SPF.why="cancelled"'); assert not ns.Handed() and ns.navigating is None
# refused: we guide it ourselves
l.execute('SPF.refuse=true SPF.why=nil'); ns.SetWaypoint(loc); l.execute('SPF.stop=nil'); assert not ns.Handed() and ns.navigating is not None
# starting a route takes our journey back
l.execute('SPF.refuse=false SPF.cancelled=false'); ns.SetWaypoint(loc); ns.ToggleRoute(True); assert g.g.SPF.cancelled and not ns.Handed()
# switched off in the settings
ns.db.useSPF=False; l.execute('SPF.owner=nil'); ns.SetWaypoint(loc); assert g.g.SPF.owner is None
print('hand-off ok')

# What has been learned is kept in the saved file, which the game writes when you close it.
g=Game(level=60); ns=g.ns
for i in range(0,21): ns.Tread('player',0,i*30,0)
assert g.g.LongOverdueDB.trails.size > 5
print('saved ok')

# The only walked way goes a long way round (a mountain in between): still follow it.
g=Game(level=60); ns=g.ns
for i in range(0,31): ns.Tread('me',0,i*30,0)
for i in range(1,11): ns.Tread('me',0,900,i*30)
for i in range(1,31): ns.Tread('me',0,900-i*30,300)
way=ns.WalkPath(0,0,0,0,300); assert way and any(p[2]>800 for p in way.values()), 'went through the mountain'
print('long way ok')

# In combat the game hides your speed: nothing is compared or learned.
g=Game(level=60); ns=g.ns
g.l.execute('SECRET={} GetUnitSpeed=function() return SECRET end issecretvalue=function(v) return v==SECRET end')
g.tick(.05,100); assert not g.g.LongOverdueDB.trails or g.g.LongOverdueDB.trails.size==0
g.l.execute('issecretvalue=nil GetUnitSpeed=nil')
print('combat ok')

# Navigate opens a map.
g=Game(level=60); ns=g.ns
g.l.execute('C_Map.OpenWorldMap=function(m) OPENED=m end')
ns.NavigateTo(g.books[1].locs[1]); assert g.g.OPENED, 'no map'
l.execute('OPENED=nil'); ns.ShowWay(g.books[1].locs[1]); assert g.g.OPENED, 'no map for a route'
print('open ok')

# Flights: stops from the flight map curve the line, flying records it, and the minimap draws it.
g=Game(level=60); ns=g.ns; l=g.l; ns.faction='Horde'
l.execute("""WB[1454]={1,-3680,-5080,2270,1340} WB[1452]={1,-3200,-7100,9500,4700} WB[1447]={1,-3200,-8100,5600,1900} WB[1413]={1,2622,-7510,1612,-5143}
NumTaxiNodes=function() return 3 end
TaxiNodeName=function(i) return ({"Orgrimmar, Durotar","Valormok, Azshara","Everlook, Winterspring"})[i] end
TaxiNodeGetType=function(i) return i==1 and "CURRENT" or "REACHABLE" end
GetNumRoutes=function(i) return i-1 end
TaxiGetNodeSlot=function(i,leg,src) return src and leg or leg+1 end
onTaxi=false UnitOnTaxi=function() return onTaxi end""")
def master(name):
    for p in ns.FlightPoints().values():
        if p.name==name: return ns.WorldPos(p)
ns.db.hops=l.table_from({'Orgrimmar>Everlook':l.table_from(['Orgrimmar','Valormok','Everlook'])})
way=ns.FlightTrack('Orgrimmar','Everlook'); assert len(way)==17, len(way)
assert len(ns.FlightTrack('Everlook','Orgrimmar'))==17
a=master('Orgrimmar'); b=master('Everlook')
g.at((a[0],a[1],a[2])); ns.TookFlight(3); l.execute('onTaxi=true'); ns.WatchFlight()
assert ns.FlyingTo().name=='Everlook'
for i in range(1,11):
    g.at((a[0], a[1]+(b[1]-a[1])*i/10 + (300 if i==5 else 0), a[2]+(b[2]-a[2])*i/10)); ns.WatchFlight()
ahead=ns.FlightAhead(); assert ahead is not None
l.execute('onTaxi=false'); ns.WatchFlight()
assert ns.db.flights['Orgrimmar>Everlook'], 'not recorded'
assert len(ns.FlightTrack('Orgrimmar','Everlook'))==11 or len(ns.FlightTrack('Orgrimmar','Everlook'))==10
print('flights ok')
g.at((a[0],a[1],a[2]))
l.execute("""local function obj() local o={} for _,k in ipairs({"SetColorTexture","SetThickness","SetStartPoint","SetEndPoint","Show","Hide","SetTexture","SetVertexColor","SetSize","ClearAllPoints","SetPoint"}) do o[k]=function() end end return o end
local make=CreateFrame CreateFrame=function(...) local f=make(...) f.CreateLine=function() return obj() end f.CreateTexture=function() return obj() end f.SetAllPoints=function() end return f end
Minimap=CreateFrame("Frame") Minimap.GetWidth=function() return 140 end Minimap.GetFrameLevel=function() return 1 end
C_Minimap={GetViewRadius=function() return 200 end}""")
pts=l.table_from([l.table_from([a[0],a[1],a[2]]), l.table_from([a[0],a[1]+500,a[2]])])
used,drawn=ns.DrawMiniPath(pts,None); assert used>3, used
print('minimap ok')

# Ear Licker's compass: our navigator hides, navigation carries on.
g=Game(level=60); ns=g.ns; l=g.l
def run():
    g.tick(.05,20)
    for f in g.g.TICKERS.values(): f()
nav=lambda: g.g.LongOverdueNavigator
loc=g.books[1].locs[1]
run(); assert not nav()._shown
ns.SetWaypoint(loc); run(); assert nav()._shown
l.execute('UP=true EarLickerFinder={IsShown=function() return UP end}'); run()
assert not nav()._shown and ns.navigating is not None
ns.SetWaypoint(loc); run(); assert not nav()._shown, 'started while the compass is up'
l.execute('UP=false'); run(); assert nav()._shown, 'comes back'
l.execute('UP=true'); run(); ns.Guide(None); run(); l.execute('UP=false'); run(); assert not nav()._shown, 'ended while hidden'
print('ear licker ok')

# OpenMap: the path carries on past the edge of the zone's own map
g=Game(level=60); ns=g.ns; l=g.l
ns.SetWaypoint(g.books[1].locs[1])
l.execute("""placed={} local make=CreateFrame
CreateFrame=function(...) local f=make(...)
 f.CreateTexture=function() local o={} for _,k in ipairs({"SetTexture","SetVertexColor","SetSize","ClearAllPoints","Show","Hide"}) do o[k]=function() end end
  o.SetPoint=function(_,_,_,_,x) placed[#placed+1]=x end return o end
 f.CreateLine=function() local o={} for _,k in ipairs({"SetColorTexture","SetThickness","SetStartPoint","SetEndPoint","Show","Hide"}) do o[k]=function() end end return o end
 return f end
OpenMapAPI={IsStitched=function() return true end, ArtTopLevel=function() return 3000 end,
 CanvasFromWorldPos=function(c,n,w) if n==select(1,UnitPosition("player")) then return -0.5,0.5 end return 0.5,0.5 end}""")
layer=l.eval('CreateFrame("Frame")'); canvas=l.eval('CreateFrame("Frame")'); canvas.SetSize(canvas,1000,667)
ns.DrawPath(layer,1423,1,canvas)
assert l.eval('(function() for _,x in ipairs(placed) do if x<0 then return true end end return false end)()'), 'cut off at the edge'
print('openmap ok')

# The arrow doesn't send you back for a flight that saves little, or after you've walked past.
g=Game(level=60); ns=g.ns; l=g.l; ns.faction='Horde'
l.execute('WB[1423]={0,0,-10000,3800,1219} C_Map.GetBestMapForUnit=function() return 1423 end')
ns.FlightPoints=l.eval('function() return {{map=1423,x=10,y=50,name="Near"},{map=1423,x=95,y=50,name="Far"}} end')
def stand(x): p=ns.WorldPos(l.table_from({'map':1423,'x':x,'y':50})); g.at((p[0],p[1],p[2])); ns.journeys=None
def goal(x=96): return l.table_from({'map':1423,'x':x,'y':50})
stand(12); assert ns.Journey(goal())[1].kind=='flight'   # a big saving
stand(12); assert ns.Journey(goal(29)) is None           # a small one: walk
there=goal()
stand(12); assert ns.Journey(there)[1].kind=='flight'
stand(18); assert ns.Journey(there) is None              # walked on past the flight master
stand(11); assert ns.Journey(there) is None              # and it stays that way
stand(18); assert ns.Journey(goal())[1].kind=='flight'   # a fresh pick still offers it
print('no doubling back ok')

# The timer learns the beat from departures, and says nothing sure until it has three.
g=Game(level=60); ns=g.ns; l=g.l
now=[1797900000]; g.g.GetServerTime=lambda: now[0]
assert ns.NextDeparture('org_uc') is None
for t in (now[0]-900, now[0]-600): assert ns.NoteDeparture('org_uc',t)
left,sure=ns.NextDeparture('org_uc'); assert not sure, left
assert ns.NoteDeparture('org_uc',now[0]-301+1)   # a second out, as real sightings are
left,sure=ns.NextDeparture('org_uc'); assert sure and abs(left)<=5 or abs(left-300)<=5, left
assert not ns.NoteDeparture('org_uc',now[0]-290)  # the same sailing seen twice
now[0]+=100; left,sure=ns.NextDeparture('org_uc'); assert abs(left-200)<=5, left
ns.HearDeparture('D;org_gg;%d'%now[0],'a'); ns.HearDeparture('D;nowhere;%d'%now[0],'b')
assert ns.db.departs['org_gg'] and not ns.db.departs['nowhere']
print('timer ok')

# Finding the book you were led to ends the trip and only offers the next one.
g=Game(level=60); ns=g.ns; l=g.l; G=g.g
book=g.books[1]; p=ns.WorldPos(book.locs[1]); g.at((p[0],p[1]-50,p[2]))
ns.ToggleRoute(True); g.tick(.5,4); assert ns.char.routeActive
first=ns.route[1].book
g.g.BAGS[first.id]=True; ns.Scan(); ns.Fire('FOUND',first); ns.Fire('UPDATE')
assert not ns.char.routeActive and ns.navigating is None
g.g.NOW+=5; g.tick(.5,4)
assert ns.PathPoints() is None, 'still leading somewhere'
assert ns.Suggest().book.id!=first.id
n=G.LongOverdueNavigator
print('offer ok')

# In the air with nowhere picked, nothing draws (flights are still recorded, see above).
g=Game(level=60); ns=g.ns
ns.navigating=None; ns.tracked=None; ns.db.navigator=False
assert ns.PathPoints() is None
p=ns.WorldPos(g.books[1].locs[1]); g.at((p[0],p[1],p[2]))
ns.FlightAhead=g.l.eval('function() return { {%d,%f,%f}, {%d,%f,%f} } end'%(p[0],p[1]+100,p[2],p[0],p[1]+200,p[2]))
assert ns.PathPoints() is None
print('flight line ok')

# Pay Dirt's walked trails are added to the learned ground; missing or broken ones do no harm.
g=Game(level=60); ns=g.ns; l=g.l
ns.db.trails=None; ns.BorrowPayDirt(); assert ns.db.trails is None
for bad in ('{}','{WalkedTrails=5}','{WalkedTrails=function() error("x") end}','{WalkedTrails=function() return nil end}',
    '{WalkedTrails=function() return {1,{},{continent=5,{0,0},{50,0}},{continent=1,{0,0},"x",{0/0,1},{50,0}},{continent=1,{0,0},{900,0}}} end}'):
    l.execute('PayDirtAPI='+bad); ns.BorrowPayDirt(); assert ns.db.trails is None, bad
l.execute("""T={{continent=1,{1000,2000},{1090,2000},{1090,2090},{1180,2090},{1180,2300},{1270,2300}}}
PayDirtAPI={WalkedTrails=function() return T end}""")
assert ns.WalkPath(1,1000,2000,1180,2090) is None
ns.BorrowPayDirt(); size=ns.db.trails.size; assert size>=6, size
assert ns.WalkPath(1,1000,2000,1180,2090) is not None
ns.BorrowPayDirt(); assert ns.db.trails.size==size, 'the same trail counted twice'
assert l.eval('#T[1]==6 and T[1].continent==1')          # only read
assert ns.WalkPath(1,1000,2000,1270,2300) is None         # the 210-yard gap isn't bridged
ns.db.trails=None; ns.db.learn=False; ns.BorrowPayDirt(); assert ns.db.trails is None
ns.db.learn=True; ns.Fire('LOGIN'); assert ns.db.trails.size==size, 'read at login'
print('pay dirt ok')

# The skyboats of Zephras Isle, which is a world of its own.
g=Game(level=60); ns=g.ns; l=g.l
l.execute("""WB[2521]={2991,3000,-3000,2000,-2000} WB[1416]={0,783,-2016,1500,-366} WB[1412]={1,2047,-3089,-272,-3697}
WB[1411]={1,-1962,-7250,1808,-1716} WB[1420]={0,3034,-1485,3837,824} WB[1424]={0,1066,-2133,400,-1733}
MAP=2521 C_Map.GetBestMapForUnit=function() return MAP end""")
def at(m,x,y):
    g.g.MAP=m; loc=l.table_from({'map':m,'x':x,'y':y}); p=ns.WorldPos(loc); g.at((p[0],p[1],p[2])); return loc
def way(a,b,faction):
    ns.faction=faction; goal=l.table_from({'map':b[0],'x':b[1],'y':b[2]}); at(*a)
    legs=ns.Journey(goal); return ns.Directions(legs) if legs else None
r=way((2521,60,70),(1411,45,40),'Horde'); print(r); assert r.startswith('Take the skyboat from Valanaar to Skywatcher Plateau'), r
r=way((2521,60,70),(1424,50,50),'Alliance'); print(r); assert r=='Take the skyboat from Valanaar to Dalaran.'
r=way((1412,40,40),(1420,60,52),'Horde'); assert not r or 'skyboat' not in r, r    # never a way across the sea
r=way((1412,40,40),(2521,50,40),'Horde'); assert r=='Take the skyboat from Skywatcher Plateau to Valanaar.', r
for side in ('Horde','Alliance'):
    ns.faction=side
    at(2521,57.9,80.9); lines,docks=ns.TimerLines(); assert lines[1]=='Next skyboat to Thunder Bluff: still learning', lines[1]
    at(2521,65.9,83.5); lines,docks=ns.TimerLines(); assert lines[1].startswith('Next skyboat to Dalaran')
    at(1416,12.5,51.8); lines,docks=ns.TimerLines(); assert lines[1].startswith('Next skyboat to Valanaar')
    at(1412,34.3,25.8); lines,docks=ns.TimerLines(); assert lines[1].startswith('Next skyboat to Valanaar')
at(2521,57.9,80.9); ns.NoteDeparture('val_mul',l.eval('GetServerTime()')-100)
ns.SetWaypoint(l.table_from({'map':1411,'x':45,'y':40,'name':'test'}))
pts=ns.PathPoints(); assert any(p.ride and p.ride.kind=='skyboat' for p in pts.values())
print('skyboat ok')
