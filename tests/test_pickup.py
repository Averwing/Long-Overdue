from emu import *
def tip(g,i,frame=None):
    g.l.execute('TT={} function GameTooltip:AddLine(t) TT[#TT+1]=t end function GameTooltip:AddDoubleLine(a,b) TT[#TT+1]=a..": "..b end')
    g.g.POST(frame or g.g.GameTooltip,g.l.table_from({'id':g.books[i].id})); return [strip(t) for t in g.g.TT.values()]
g=Game(done=[1],bags=[40,24],bank=[30],level=60)
print(tip(g,1),tip(g,40),tip(g,24),tip(g,30),tip(g,31),sep='\n')
g.g.POST(g.g.GameTooltip,g.l.table_from({'id':6948})); g.g.POST(g.g.GameTooltip,g.l.table_from({}))
g.ns.faction='Horde'; print(tip(g,40)); g.ns.faction='Alliance'
g.ns.db.itemTooltip=False; assert tip(g,40)==[]; g.ns.db.itemTooltip=True
# pick-up card timing, 30 frames a second, with a second needed book in range
import math
def loot(near):
    g=Game(done=[i for i in range(1,41) if i not in (40,)+((39,) if near else ())],level=60)
    G=g.g; b=g.books[40]
    if near: g.books[39].locs[1].north=None; g.books[39].locs[1].map=b.locs[1].map; g.books[39].locs[1].x=b.locs[1].x+.5; g.books[39].locs[1].y=b.locs[1].y
    p=g.ns.WorldPos(b.locs[1]); g.at((p[0],p[1]-5,p[2])); g.tick(.05,20); n=G.LongOverdueNavigator; assert n._shown
    return g,n,b
def step(g,t):
    for _ in range(round(t*30)): g.g.NOW+=1/30; g.tick(1/30,1)
g,n,b=loot(False); g.g.BAGS[b.id]=True; g.ns.Fire('FOUND',b); g.ns.Scan()
step(g,.2); assert n.info._text=='Collected!' and n._a==1; step(g,2.05); assert n._shown and 0<n._a<1; step(g,.4); assert not n._shown; print('card gone at <2.7s')
g,n,b=loot(True); g.g.BAGS[b.id]=True; g.ns.Fire('FOUND',b); g.ns.Scan(); step(g,.2); assert n.info._text=='Collected!'
grip=[c for c in n._c.values() if c._s.OnClick][0]; grip._s.OnClick(grip,'RightButton'); step(g,.6)
# the next book is only offered: nothing leads there until you click
assert n._shown and n._a==1 and n.name._text==g.books[39].name and 'Want this one' in n.line._text; print('next book offered:',n.name._text)
assert g.ns.PathPoints() is None
grip._s.OnClick(grip,'LeftButton'); step(g,.6); assert g.ns.PathPoints() is not None and 'Want' not in n.line._text
grip._s.OnClick(grip,'RightButton'); step(g,.6); assert not n._shown
g,n,b=loot(True); g.g.BAGS[b.id]=True; g.ns.Fire('FOUND',b); g.ns.Scan(); step(g,2.8); assert n._a==1 and n.name._text==g.books[39].name
print('ok')
