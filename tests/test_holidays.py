from emu import *
import datetime as dt
g=Game(level=60,done=[1,2]); l=g.l; ns=g.ns
on=lambda y,m,d: (lambda h: h and h.key)(ns.HolidayOn(y,m,d))
want={(2027,1,1):'newyear',(2027,1,3):None,(2027,12,31):'newyear',(2027,2,4):None,(2027,2,5):'lunar',(2027,2,6):'lunar',(2027,2,11):'lunar',(2027,2,14):'valentine',
 (2027,2,15):'lunar',(2027,2,20):'lunar',(2027,2,21):None,(2028,1,26):'lunar',(2029,2,12):'lunar',(2029,2,13):'lunar',(2029,2,14):'valentine',(2028,2,14):'valentine',(2027,3,17):'stpatrick',
 (2027,3,28):'easter',(2027,3,26):'easter',(2027,3,30):None,(2028,4,16):'easter',(2030,4,21):'easter',(2027,10,11):'thanksgiving',(2027,10,8):None,(2027,11,25):'thanksgiving',(2027,11,29):None,
 (2028,11,23):'thanksgiving',(2027,10,31):'halloween',(2027,11,2):None,(2028,10,9):'thanksgiving',(2027,12,25):'winter',(2028,12,31):'newyear',(2027,12,14):None,(2027,7,1):None}
for k,v in want.items(): assert on(*k)==v,(k,on(*k),v)
d=dt.date(2027,1,1)
while d.year<2041: on(d.year,d.month,d.day); d+=dt.timedelta(1)
# the artwork and lines are there, and every line fits the slip of paper (212 wide, 3 rows)
from PIL import ImageFont
f=ImageFont.truetype(A+'Fonts/Card.ttf',13*8)
def rows(t):
    n,cur=1,''
    for w in t.split():
        if f.getlength((cur+' '+w).strip())/8>212: n+=1; cur=w
        else: cur=(cur+' '+w).strip()
    return n
for h in ns.holidays.values():
    assert os.path.getsize(A+f'Textures/{h.sheet}.tga')==4194322
    for x in h.lines.values(): assert rows(x.replace('%s','Rooster'))<=3,(rows(x),x)
def today(y,m,d): g.g.TODAY=l.table_from({'year':y,'month':m,'day':d}); ns.Fire('SETTINGS')
ns.ToggleWindow(); ns.OpenBook(ns.books[1]); w=g.g.LongOverdueFrame; art=w.pages[1].mascot
plain=art.line._text; assert art.art._tex.endswith('Mascots')
today(2027,2,6); assert art.art._tex.endswith('HolidayLunar') and art.line._text=="Happy New Year! It's the Year of the Goat!",art.line._text
ns.db.holidays=False; ns.Fire('SETTINGS'); assert art.art._tex.endswith('Mascots') and art.line._text==plain
ns.HolidayCommand('winter'); assert art.art._tex.endswith('HolidayWinter')
ns.HolidayCommand('off'); assert art.art._tex.endswith('Mascots')
g.g.SlashCmdList.LONGOVERDUE('Holiday Halloween'); assert art.art._tex.endswith('HolidaySpooky'); ns.HolidayCommand('off')
# a pin that became an item icon is left alone
pin=l.eval('CreateFrame("Frame",nil,UIParent)'); pin.icon=pin.CreateTexture(pin); ns.S.Mascot(pin.icon,1); ns.S.Unmascot(pin.icon); pin.icon.SetTexture(pin.icon,'ITEM')
ns.db.holidays=True; ns.Fire('SETTINGS'); assert pin.icon._tex=='ITEM'
# greeting: one silent bubble a day, also with nobody at home (Lumen)
def greet(done):
    import emu
    g=Game(level=60,done=done); l=g.l; ns=g.ns
    l.execute('PLAYED=0 PlaySoundFile=function() PLAYED=PLAYED+1 return true,1 end AFTER={} C_Timer.After=function(t,f) AFTER[t]=f end TODAY={year=2027,month=1,day=1}')
    def step(n):
        for _ in range(int(n*4)): g.g.NOW+=.25; ns.TalkTicker._s.OnUpdate(ns.TalkTicker,.25)
    ns.Fire('LOGIN'); g.g.AFTER[12](); step(1)
    b=g.g.LongOverdueBubble; assert b._shown and b.name._text.endswith('New Year') and g.g.PLAYED==0, b.name._text
    assert b.mascot._tex.endswith('HolidayNewYear'); step(10); assert not b._shown
    ns.Fire('LOGIN'); g.g.AFTER[12](); step(1); assert not b._shown
    g.g.TODAY=l.table_from({'year':2027,'month':1,'day':2}); g.g.AFTER[12](); step(1); assert b._shown
greet([1,2]); greet([])
print('holidays ok')
