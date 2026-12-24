from emu import *
g=Game(level=60); g.ns.ToggleWindow(); w=g.g.LongOverdueFrame
assert w._shown and w.welcome._shown and not any(t._shown for t in w.tabs.values()) and not any(p._shown for p in w.pages.values())
# closing without pressing the button shows it again next time
g.ns.ToggleWindow(); g.ns.ToggleWindow(); assert w.welcome._shown
# opening a book from the map goes straight to its card
g.ns.OpenBook(g.books[21]); assert not w.welcome._shown and w.pages[1]._shown and all(t._shown for t in w.tabs.values())
g.ns.ToggleWindow(); g.ns.ToggleWindow(); assert w.welcome._shown
go=[c for c in w.welcome._c.values() if c._s.OnClick][0]; go._s.OnClick(go)
assert not w.welcome._shown and w.pages[1]._shown and all(t._shown for t in w.tabs.values())
g.ns.ToggleWindow(); g.ns.ToggleWindow(); assert not w.welcome._shown      # only once
w.tabs[2]._s.OnClick(w.tabs[2])
w.how._s.OnClick(w.how); assert w.welcome._shown and not w.pages[2]._shown
w.how._s.OnClick(w.how); assert not w.welcome._shown and w.pages[2]._shown # back where you were
print('ok')
