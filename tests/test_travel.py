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
