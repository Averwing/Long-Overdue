-- Mascots.lua: every library book is a living book, with its own name and something to say.
-- They are in the same order as Data.lua and as they are drawn in Textures/Mascots.tga, 7 in a row.
local _, ns = ...
local CAST = {
	{ "Archibald", "Dear diary: still a wizard." },
	{ "Big Bart", "Chapter one: me. Chapter two: also me." },
	{ "Fizz", "Shake well before reading." },
	{ "Slate", "I'm not heavy. I'm well grounded." },
	{ "Quill", "Curious? Me too. What's that?" },
	{ "Vol", "Number 23. You missed 22 great ones." },
	{ "Nara", "Forecast: mostly underwater." },
	{ "Cog", "Roses are red, gears are too." },
	{ "Runa", "Ogres can't read me. I checked." },
	{ "Glimmer", "Do these pages make me look magical?" },
	{ "Step Three", "Step three: you missed step two." },
	{ "Singe", "Minor burns are part of the charm." },
	{ "Dozy", "Zzz... just five more lines... zzz." },
	{ "Rumble", "The land is cross. So am I." },
	{ "Stitches", "Some assembly was required." },
	{ "Goaz", "Nobody can read me. It's lonely." },
	{ "Pebble", "Take me for granite." },
	{ "Buckler", "Lesson one: duck." },
	{ "Fibs", "I've never told a lie. That's one." },
	{ "Cinder", "We're great roommates, honestly." },
	{ "Gaze", "Don't look up. Or do. I'm only notes." },
	{ "Wraps", "It's a wrap." },
	{ "Drip", "Rwl! Rwlrwl. Rwl?" },
	{ "Latch", "I'd love to chat, but, well. Cage." },
	{ "Crimsy", "Type O? Type oh yes." },
	{ "Maybe", "I might be here. I might not." },
	{ "Bosun", "Mind the tide. And my spine." },
	{ "Hiss", "Pack light. Pack antidote." },
	{ "Rivet", "A mind like a steel trap. It squeaks." },
	{ "Presto", "Nothing up my sleeve. Or my dust jacket." },
	{ "Crumpet", "Pinkies out, please." },
	{ "Trek", "I'm the shortcut. Trust page forty." },
	{ "Mason", "Measure twice, chisel once." },
	{ "Molly", "Magma inside, lava outside. Done." },
	{ "Deadline", "Class starts at midnight. Sharp." },
	{ "Spud", "I've got my eyes on you. All of them." },
	{ "Gleam", "Bit bright? Sorry." },
	{ "Mort", "I'm not a menace. Read my sequel." },
	{ "Valentine", "No spoilers. Bring tissues." },
	{ "Fuse", "Read fast." },
	{ "Lumen", "Mind the shelves. Some of them bite." },
}
ns.LUMEN = #CAST -- the reading lamp who looks after the library

function ns.Mascot(book)
	local index = book and book.index or ns.LUMEN
	local who = CAST[index]
	return who[1], ns.HolidayLine(index) or who[2], index
end
