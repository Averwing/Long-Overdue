import io, contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test_pickup import *

g = Game(level=60); l = g.l; ns = g.ns
g.g.PLAYED = l.table_from({})
l.execute('PlaySoundFile = function(path) PLAYED[#PLAYED+1] = path return true, #PLAYED end  StopSound = function() end')
played = lambda: [g.g.PLAYED[i] for i in range(1, len(g.g.PLAYED) + 1)]
assert len(list(ns.voices.keys())) == 40
for i in range(1, 41):
    b = ns.books[i]
    for tag in ('1', '2', 'done', 'shelf'):
        assert os.path.getsize(f'../Sounds/{b.id}_{tag}.ogg') > 3000

def step(seconds):
    for _ in range(int(seconds / 0.25)):
        g.g.NOW += 0.25
        ns.TalkTicker._s.OnUpdate(ns.TalkTicker, 0.25)
def hear(event, text=None):
    ns.TalkEars._s.OnEvent(ns.TalkEars, event, text)

a, b, c = ns.books[1], ns.books[2], ns.books[3]
ns.Say(a, 'done'); ns.Say(b, 'done'); step(1)
assert len(played()) == 1, played()                     # one at a time
step(ns.voices[a.id].done[2] + 2.5)
assert len(played()) == 2                               # then the next
step(20)
hear('CHAT_MSG_MONSTER_SAY', 'Halt! ' * 10); ns.Say(c, 'done'); step(2)
B = g.g.LongOverdueBubble
assert len(played()) == 2 and B._shown                  # someone is talking: only the words
step(20); assert len(played()) == 2 and not B._shown    # and it isn't said afterwards
l.execute('CUT=0 StopSound=function() CUT=CUT+1 end')
ns.Say(c, 'done'); ns.Say(c, 'done'); step(1); ns.Say(c, 'done'); assert len(played()) == 3
hear('CHAT_MSG_MONSTER_YELL', 'Stop!'); assert B._shown and g.g.CUT == 1   # cut off: the words stay
step(30); assert len(played()) == 3 and not B._shown and g.g.CUT == 1      # once only
hear('QUEST_COMPLETE'); ns.Say(c, 'done'); step(1); assert len(played()) == 3 and not B._shown
step(3); assert len(played()) == 4                      # a greeting is only waited for
step(20); ns.db.talkBubble = False
hear('CHAT_MSG_MONSTER_SAY', 'Hi'); ns.Say(a, 'done'); step(2); assert len(played()) == 4
step(4); assert len(played()) == 5                      # no bubbles: the voice waits
hear('CHAT_MSG_MONSTER_SAY', 'Hi'); step(20); assert len(played()) == 5
ns.db.talkBubble = True
ns.db.talk = False; ns.Say(a, 'done'); step(3); assert len(played()) == 5
print('talk ok')

# the librarians
l.execute('''OFFER = {} UnitName = function() return NPC end
C_GossipInfo = { GetAvailableQuests = function() return OFFER end, GetActiveQuests = function() return {} end }''')
ns.faction = 'Horde'
senior = [ns.books[i] for i in range(1, 41) if ns.books[i].name == 'Magma or Lava?'][0]
g.g.BAGS[senior.id] = True; ns.Scan()
assert ns.ToHandIn(senior) and ns.Librarian().name == 'Oran Snakewrithe'
def visit(npc, quests=()):
    g.g.NPC = npc
    g.g.OFFER = l.table_from([l.table_from({'questID': q}) for q in quests])
    ns.Desk._s.OnEvent(ns.Desk, 'GOSSIP_SHOW')
visit('Owen Thadd'); assert not ns.IsRefused(senior)    # wrong librarian: only a reminder
visit('Oran Snakewrithe', [senior.quest]); assert not ns.IsRefused(senior)
visit('Oran Snakewrithe'); assert ns.IsRefused(senior) and not ns.IsNeeded(senior) and not ns.IsCarrying()
g.g.BAGS[senior.id] = None; ns.Scan()
assert not ns.IsNeeded(senior)                          # thrown away: still not sent after it
ns.Desk._s.OnEvent(ns.Desk, 'PLAYER_LEVEL_UP'); assert ns.IsNeeded(senior)
ns.ToHandIn(senior)
g.g.BAGS[senior.id] = True; ns.Scan()
npc = ns.librarians['Horde'][2]
p = ns.WorldPos(npc)
g.at((p[0], p[1] - 5, p[2]))
ns.DeskTicker._s.OnUpdate(ns.DeskTicker, 1)
sign = g.g.LongOverdueDesk
assert sign._shown and 'Click Oran Snakewrithe (mage trainer)' in sign.text._text, sign.text._text
g.g.BAGS[senior.id] = None; ns.Scan(); ns.DeskTicker._s.OnUpdate(ns.DeskTicker, 1)
assert not sign._shown
print('desk ok')

# The arrow's checkmarks.
ns.db.talk=True; ns.db.talkBubble=True; ns.db.talkVoice=True
ns.ToggleTalk('talkVoice'); assert ns.db.talk and ns.db.talkBubble and not ns.db.talkVoice
ns.ToggleTalk('talkBubble'); assert not ns.db.talk and not ns.TalkShows('talkBubble')
ns.ToggleTalk('talkVoice'); assert ns.db.talk and ns.db.talkVoice and not ns.db.talkBubble
n=len(played()); ns.Say(a,'done'); step(8); assert len(played())==n+1 and not g.g.LongOverdueBubble._shown
print('checkmarks ok')

# Books only show their words while Spoken reads, and cut off chat read aloud while they talk.
g=Game(level=60); l=g.l; ns=g.ns
l.execute("""PLAYS=0 STOPS=0 BUSY=false
PlaySoundFile=function() PLAYS=PLAYS+1 return true,PLAYS end StopSound=function() end
C_VoiceChat={StopSpeakingText=function() STOPS=STOPS+1 end}
Spoken={IsPlaying=function(self) return BUSY end}""")
a=ns.books[1]
l.execute('BUSY=true'); ns.Say(a,'done'); step(2); assert g.g.PLAYS==0 and g.g.STOPS==0 and g.g.LongOverdueBubble._shown
l.execute('BUSY=false'); step(20); assert g.g.PLAYS==0; ns.Say(a,'done'); step(2); assert g.g.PLAYS==1 and g.g.STOPS>0
l.execute('BUSY=true'); step(1); assert g.g.LongOverdueBubble._shown
l.execute('BUSY=false'); step(20); assert g.g.PLAYS==1, 'not said again'
step(30); n=g.g.STOPS; step(3); assert g.g.STOPS==n, 'chat left alone when no book talks'
ns.db.talkOverChat=False; ns.Say(a,'done'); step(3); assert g.g.STOPS==n
print('spoken ok')

# The librarian is marked over the head while you carry a book for them.
g=Game(level=60); l=g.l; ns=g.ns; ns.faction='Horde'
l.execute("""PLATE=CreateFrame("Frame")
PLATE.CreateTexture=function() local t={shown=false} t.SetTexture=function() end t.SetSize=function() end t.SetPoint=function() end
 t.SetShown=function(s,v) s.shown=v end t.Hide=function(s) s.shown=false end return t end
C_NamePlate={GetNamePlateForUnit=function() return PLATE end} UnitName=function() return "Owen Thadd" end""")
book=[ns.books[i] for i in range(1,41) if not ns.books[i].senior][0]
g.g.BAGS[book.id]=True; ns.Scan()
ns.Heads._s.OnEvent(ns.Heads,'NAME_PLATE_UNIT_ADDED','nameplate1')
assert g.g.PLATE.loMark.shown
g.g.BAGS[book.id]=None; ns.Scan(); assert not g.g.PLATE.loMark.shown
print('head mark ok')

# Walking by the library: now and then one of the books you returned says something.
g=Game(level=60); l=g.l; ns=g.ns; ns.faction='Horde'
l.execute("""PLAYED={} PlaySoundFile=function(p) PLAYED[#PLAYED+1]=p return true,#PLAYED end StopSound=function() end
ROLL=1 math.random=function(n) return n==4 and ROLL or n end""")
p=ns.WorldPos(ns.librarians['Horde'][1])
def away(): g.at((p[0],p[1]-200,p[2])); step(1)
def by(): g.at((p[0],p[1]-10,p[2])); step(2)
count=lambda: l.eval('#PLAYED')
def turn(b): ns.turned[b.quest]=True
away(); by(); assert count()==0, 'nothing handed in yet'
one,two=ns.books[1],ns.books[2]; turn(one); turn(two)
l.execute('ROLL=2'); away(); by(); assert count()==0, 'not every time'
l.execute('ROLL=1'); step(5); assert count()==0, 'one roll a visit'
away(); by(); assert count()==1 and l.eval('PLAYED[1]').endswith('_shelf.ogg')
b=g.g.LongOverdueBubble; assert b._shown and 'on the shelf' in b.name._text
first=l.eval('PLAYED[1]')
step(20); away(); by(); assert count()==1, 'rests a while'
g.g.NOW+=700; away(); by(); assert count()==2 and l.eval('PLAYED[2]')!=first, 'not the same book twice'
g.g.NOW+=700; step(10); ns.ToggleShelf(); away(); by(); assert count()==2, 'switched off'
ns.ToggleShelf(); g.g.BAGS[ns.books[3].id]=True; ns.Scan(); away(); by(); assert count()==2, 'not with a book to hand in'
g.g.BAGS[ns.books[3].id]=None; ns.Scan(); away(); by(); assert count()==3
print('shelf ok')
