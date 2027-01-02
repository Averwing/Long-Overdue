# Runs the add-on's real Lua outside the game, on a small stand-in for WoW (stub.lua).
# Needs: pip install lupa pillow
import lupa.lua51 as L, re, html
from PIL import ImageFont
import os
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
A=os.path.dirname(HERE[:-1])+'/'
ORDER='Data Skin Mascots Core Holidays Route Travel Towers Timers Navigator Waypoints Trails Path Group Characters Voices Talk Desk WorldMap Minimap Window Options'.split()
def fpath(f): return A+'Fonts/Heading.ttf' if 'Heading' in f else A+'Fonts/Card.ttf'
def strip(t): return re.sub(r'\|c[0-9a-f]{8}|\|r','',t)
class Game:
    def __init__(s, done=(), bags=(), bank=(), pos=(0,0,0), facing=0, party=(), fav=(), level=60, marked=()):
        s.l=L.LuaRuntime(encoding='utf-8'); g=s.g=s.l.globals()
        g.MEASURE=lambda f,z,t: ImageFont.truetype(fpath(f),int(z*8)).getlength(strip(t))/8
        g.DONE=s.l.table(); g.BAGS=s.l.table()
        s.l.execute(open(HERE+'stub.lua').read())
        s.ns=s.l.table()
        def load():
            for n in ORDER:
                fn=s.l.eval('function(src,n,ns) local f,e=loadstring(src,n) if not f then error(e) end return f("LongOverdue",ns) end')
                fn(open(A+n+'.lua').read(),'@'+n,s.ns)
        load()
        s.books={i:b for i,b in s.ns.books.items()}
        for i in done: g.DONE[s.books[i].quest]=True
        for i in bags: g.BAGS[s.books[i].id]=True
        g.LEVEL=level; s.at(pos,facing)
        g.PARTY=s.l.table_from([s.l.table_from(p) for p in party])
        s.ns_events()
        for i in bank: s.ns.char.bank[s.books[i].id]=True
        for i in fav: s.ns.char.favorites[s.books[i].id]=True
        for i in marked: s.ns.char.marked[s.books[i].id]=True
    def ns_events(s):
        for e in (('ADDON_LOADED','LongOverdue'),('PLAYER_LOGIN',)):
            for f in s.g.ALLF.values():
                h=f._s.OnEvent
                if h and not (e[0]=='PLAYER_LOGIN' and False):
                    try: h(f,*e)
                    except L.LuaError as x:
                        if 'handlers' in str(x) or 'field \'?\'' in str(x): pass
                        else: raise
    def at(s,pos,facing=0): s.g.POS=s.l.table_from(pos); s.g.FACING=facing
    def tick(s,dt=1.0,n=3):
        for _ in range(n):
            for f in list(s.g.ALLF.values()):
                h=f._s.OnUpdate
                if h: h(f,dt)
FX={'LEFT':0,'RIGHT':1}; FY={'TOP':1,'BOTTOM':0}
def fr(p): return (0 if 'LEFT' in p else 1 if 'RIGHT' in p else .5, 1 if 'TOP' in p else 0 if 'BOTTOM' in p else .5)
def key(o): return o._seq
class Rend:
    def __init__(s,root): s.root=root; s.c={}
    def rect(s,o):  # x0,y0(bottom),x1,y1 ; None where unknown
        k=o._seq
        if k in s.c: return s.c[k]
        if k==s.root._seq: r=(0,0,o._w,o._h,1,1); s.c[k]=r; return r
        xs={};ys={}
        for p,v in o._pts.items():
            R=s.rect(v[1]); rx,ry=fr(v[2]); fx,fy=fr(p)
            X=R[0]+(R[2]-R[0])*rx+v[3]; Y=R[1]+(R[3]-R[1])*ry+v[4]
            if fx!=.5 or fx not in xs: 
                # a side point's vertical/horizontal centre is weaker than an edge
                xs.setdefault(fx,X)
            ys.setdefault(fy,Y)
        def ax(d,size):
            if 0 in d and 1 in d: return d[0],d[1],None
            if 0 in d: return d[0],d[0]+size,0
            if 1 in d: return d[1]-size,d[1],1
            c=d.get(.5,0); return c-size/2,c+size/2,.5
        x0,x1,_=ax(xs,o._w or 0); y0,y1,_=ax(ys,o._h or 0)
        r=(x0,y0,x1,y1,xs,ys); s.c[k]=r; return r
    def html(s,tex,icons=None,extra=''):
        H=s.root._h; out=[]
        def px(v): return f'{v:.2f}px'
        def walk(o,al):
            if not o._shown: return
            al=al*(o._a if o._a is not None else 1)
            kids=list(o._c.values())
            if o._k in('Texture','Font'):
                return
            lay={'BACKGROUND':0,'BORDER':1,'ARTWORK':2,'OVERLAY':3}
            regs=[c for c in kids if c._k in('Texture','Font') and c._layer!='HIGHLIGHT' and c._shown]
            regs.sort(key=lambda c:(lay[c._layer],1 if c._k=='Font' else 0,c._lvl or 0,c._seq))
            for c in regs: draw(c,al*c._a)
            for c in kids:
                if c._k not in('Texture','Font'): walk(c,al)
        def draw(c,al):
            x0,y0,x1,y1,xs,ys=s.rect(c); w=x1-x0;h=y1-y0
            if c._k=='Font':
                if not c._text: return
                col=c._col; rgb='rgb(%d,%d,%d)'%tuple(round(col[i]*255) for i in(1,2,3))
                f=c._font; fam='GameF' if f=='GAME' else 'Head' if 'Heading' in f else 'Card'
                t=html.escape(c._text,quote=False)
                t=re.sub(r'\|cff([0-9a-f]{6})(.*?)\|r',r'<span style="color:#\1">\2</span>',t).replace('\n','<br>')
                st=f'font-family:{fam};font-size:{c._size}px;line-height:{c._size*(1.2 if fam!="Card" else 1.0)+(c._sp or 0)*1.0:.2f}px;color:{rgb};opacity:{al};text-align:{(c._j or "CENTER").lower()};'
                if c._sh: st+='text-shadow:1px 1px 0 #000;'
                if c._fl=='OUTLINE': st+='-webkit-text-stroke:2.4px #000;paint-order:stroke fill;'
                fixed=w>1
                if fixed: st+=f'left:{px(x0)};width:{px(w)};'
                if c._nowrap or not fixed: st+='white-space:nowrap;'
                if c._nowrap and fixed: st+='overflow:hidden;text-overflow:ellipsis;'
                tx=0
                if not fixed:
                    a=0 if 0 in xs else 1 if 1 in xs else .5; st+=f'left:{px(x0)};'; tx=-100*a
                if h>1:
                    st+=f'top:{px(H-y1)};height:{px(h)};display:flex;flex-direction:column;justify-content:{"center" if (c._jv or "MIDDLE")=="MIDDLE" else "flex-start"};'; ty=0; t=f'<div>{t}</div>'
                else:
                    a=0 if 1 in ys else 1 if 0 in ys else .5; st+=f'top:{px(H-y1)};'; ty=-100*a
                out.append(f'<div style="{st}transform:translate({tx}%,calc({ty}% + {1 if fam=='Head' else c._size*0.13 if fam=='Card' and 1 not in ys else 0}px))">{t}</div>')
                return
            base=f'left:{px(x0)};top:{px(H-y1)};width:{px(w)};height:{px(h)};opacity:{al};'
            if c._solid:
                q=c._solid; out.append(f'<div style="{base}background:rgba({q[1]*255:.0f},{q[2]*255:.0f},{q[3]*255:.0f},{q[4]})"></div>'); return
            if not c._tex: return
            if c._tex.startswith('ITEM'):
                out.append(f'<div style="{base}">{(icons or {}).get(c._tex[4:],"")}</div>'); return
            n=c._tex.split('\\')[-1]; a,b,d,e=(c._tc[i] for i in(1,2,3,4))
            src=tex(n,round(a*1024),round(d*1024),round(b*1024),round(e*1024),tuple(c._vc.values()) if c._vc else None,bool(c._des))
            out.append(f'<img src="{src}" style="{base}">')
        walk(s.root,1)
        return f'<div class="wow" style="width:{s.root._w}px;height:{s.root._h}px">'+''.join(out)+extra+'</div>'
# textures cut to files
import os
from PIL import Image
_T={}
def tex(n,x0,y0,x1,y1,vc=None,des=False):
    fn=f'cut/{n}_{x0}_{y0}_{x1}_{y1}'+('_'+'_'.join(f'{v*255:.0f}' for v in vc) if vc and vc!=(1,1,1) else '')+('_d' if des else '')+'.png'
    os.makedirs('cut',exist_ok=True)
    if not os.path.exists(fn):
        if n not in _T: _T[n]=Image.open(A+'Textures/'+n+'.tga').convert('RGBA')
        im=_T[n].crop((x0,y0,x1,y1))
        r,g,b,a=im.split()
        if des: r=g=b=im.convert('L')
        if vc: r,g,b=(ch.point(lambda p,v=v:int(p*v)) for ch,v in zip((r,g,b),vc))
        Image.merge('RGBA',(r,g,b,a)).save(fn)
    return fn
