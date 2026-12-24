import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test_pickup import *
g=Game(done=[1],level=60); g.l.execute('TT={} function GameTooltip:SetText(t) TT={t} end function GameTooltip:AddLine(t) TT[#TT+1]=t end function GameTooltip:SetOwner(o,a) OWN=a end')
g.ns.OpenBook(g.books[21]); w=g.g.LongOverdueFrame
last=lambda: list(g.g.TT.values())[-1]
rows=[r for r in g.g.ALLF.values() if r.data and r.data.kind=='book' and r._s.OnClick]
sel=[r for r in rows if r.data.book.id==g.books[21].id][0]; oth=[r for r in rows if r.data.book.id!=g.books[21].id][0]
sel._s.OnEnter(sel); print('open book :',last(),g.g.OWN)
oth._s.OnEnter(oth); print('other book:',last()); oth._s.OnClick(oth,'LeftButton'); print('after click:',last()); assert 'open its card' not in last()
sel._s.OnEnter(sel); assert 'open its card' in last()
shelf=[f for f in g.g.ALLF.values() if f.book and f._s.OnEnter and not f.data]
s=[f for f in shelf if f.book.id==oth.data.book.id]
for f in s: f._s.OnEnter(f); assert 'open its card' not in last(),last()
w.tabs[2]._s.OnClick(w.tabs[2])
for f in s: f._s.OnEnter(f); assert 'open its card' in last()
print('shelf ok',len(s))
f=[f for f in shelf if f.book.id!=oth.data.book.id][3]; f._s.OnEnter(f); assert 'open its card' in last(); f._s.OnClick(f); assert 'open its card' not in last(); print('shelf click ok')
