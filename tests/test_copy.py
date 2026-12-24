import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test_pickup import *
def run(i,ready=True,**kw):
    g=Game(level=60,**kw)
    if ready: # let the 5-second start-up timer finish, then run queued scans at once
        g.l.execute('C_Timer.After=function(_,f) f() end')
        for f in g.g.ALLF.values():
            if f._s.OnEvent:
                try: f._s.OnEvent(f,'PLAYER_LOGIN')
                except L.LuaError: pass
    b=g.books[i]; fired=[]; g.ns.On('FOUND',lambda x: fired.append(x.name))
    p=g.ns.WorldPos(b.locs[1]); 
    if p: g.at((p[0],p[1]-5,p[2]))
    arrow=g.ns.NavigatorTarget(); arrow=arrow[0] if isinstance(arrow,tuple) else arrow
    shown=bool(arrow and arrow.book and arrow.book.id==b.id)
    g.g.BAGS[b.id]=True; g.ns.Scan(); return shown,bool(fired),strip(g.ns.STATE_TEXT[g.ns.State(b)])
print('needed book      ',run(40))
print('copy, handed in  ',run(40,done=[40]))
bad=[i for i in range(1,41) if run(i,done=[i])[:2]!=(False,False)]
print('handed-in books that still go off:',len(bad))
assert not bad
