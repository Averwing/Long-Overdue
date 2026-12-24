import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test_pickup import *
from collections import Counter
for fac in ('Alliance','Horde'):
    c=Counter(); odd=[]
    for i in range(1,41):
        res=[]
        for kw in ({},{'bags':[i]},{'bank':[i]},{'done':[i]}):
            g=Game(level=60,**kw); g.ns.faction=fac; res.append(tip(g,i))
        st=[r[0] for r in res]
        assert st==['Long Overdue: Missing','Long Overdue: In your bags','Long Overdue: In your bank','Long Overdue: Turned in'],(i,st)
        l=res[1][1] if len(res[1])>1 else 'NO HAND-IN LINE'
        c[l]+=1
        if not l.startswith('Hand in'): odd.append((g.books[i].name,g.books[i].status,l))
        # pick-up card
        g=Game(level=60); g.ns.faction=fac; g.ns.Fire('FOUND',g.books[i]); g.tick(.05,20); n=g.g.LongOverdueNavigator
        assert n.info._text=='Collected!'; g.g.NOW+=2.6; g.tick(.05,20); assert not(n._shown and n.info._text=='Collected!')
    print(fac,dict(c)); print(*odd,sep='\n')
ids=[b.id for b in g.books.values()]; print(len(set(ids)), len(set(b.quest for b in g.books.values())))
