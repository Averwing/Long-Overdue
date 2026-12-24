from emu import *
def save(g): return g.g.LongOverdueDB
# log in as an alt, then as another on the same saved file
def play(db,name,cls,fac,lvl,done,bags=()):
    import emu
    class G(Game): pass
    g=Game.__new__(Game)
    orig=L.LuaRuntime
    # inject identity + saved data before the add-on loads
    def rt(*a,**k):
        r=orig(*a,**k); ex=r.execute
        class W:
            def __getattr__(s,n): return getattr(r,n)
            def execute(s,code):
                ex(code); ex(f'ME="{name}" MYCLASS="{cls}" MYFACTION="{fac}"')
                if db: r.globals().LongOverdueDB=r.table_from({'characters':r.table_from({k:r.table_from(v) for k,v in db.items()})})
        return W()
    L.LuaRuntime=rt
    try: g.__init__(done=done,bags=bags,level=lvl)
    finally: L.LuaRuntime=orig
    return g,{k:dict(v.items()) for k,v in g.g.LongOverdueDB.characters.items()}
if __name__=='__main__':
    g,db=play({}, 'Mira','MAGE','Alliance',60,[1,2,3,6,7],[8]); assert len(g.ns.Characters())==0
    f=g.g; g.ns.ToggleWindow(); w=f.LongOverdueFrame; w.tabs[4]._s.OnClick(w.tabs[4]); assert w.pages[4].empty._shown and w.pages[4].lamp._shown
    g,db=play(db,'Grok','WARRIOR','Horde',30,[4,5],[]); 
    g,db=play(db,'Tess','ROGUE','Alliance',42,[1],[]); print(sorted(db), db['Mira-R']['digits'])
    ch=list(g.ns.Characters().values()); assert [c.name for c in ch]==['Grok','Mira']
    b=g.books
    assert list(g.ns.CharacterNeeds(b[1]).values())==['Grok']; assert list(g.ns.CharacterNeeds(b[2]).values())==[]   # Alliance book: Mira has it, Grok can't use it
    assert list(g.ns.CharacterNeeds(b[8]).values())==['Grok']; assert list(g.ns.CharacterNeeds(b[26]).values())==[]
    g.ns.ToggleWindow(); w=g.g.LongOverdueFrame; w.tabs[4]._s.OnClick(w.tabs[4]); 
    rows=[c for c in w.pages[4].list._c.values() if c.icons]; print([r.info._text for r in rows])
    usable=lambda f: sum(1 for x in b.values() if g.ns.IsUsable(x,f))
    assert f'{usable("Horde")-2} missing' in rows[0].info._text and f'{usable("Alliance")-6} missing' in rows[1].info._text
    rows[0].icons[9]._s.OnMouseUp(rows[0].icons[9]); assert w.tab==1
    w.tabs[4]._s.OnClick(w.tabs[4]); rows[0].forget._s.OnClick(rows[0].forget); assert [r.info._text for r in rows if r._shown].__len__()==1 and len(g.ns.Characters())==1
    # group page still behaves, no x there
    g.g.PARTY=g.l.table_from([g.l.table_from(('Aria','MAGE'))]); g.ns.Receive('S;1.0.0;A;'+'2'*40,'Aria-R'); w.tabs[3]._s.OnClick(w.tabs[3])
    r=[c for c in w.pages[3].list._c.values() if c.icons][0]; assert r._shown and not r.forget._shown; print(r.info._text)
    # tooltip line
    g.l.execute('TT={} function GameTooltip:AddLine(t) TT[#TT+1]=t end'); g.ns.FillTooltip(g.g.GameTooltip,b[9]); print([t for t in g.g.TT.values() if 'other char' in t])
    # upgrade from v1.0.0 saved data with no characters table
    g=Game(done=[1]); g.g.LongOverdueDB=g.l.table_from({'mapSize':30}); g.ns_events(); assert g.ns.db.characters and g.ns.db.mapSize==30
    print('all ok')
