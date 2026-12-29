local _, ns = ...

-- Every library book.
--   id      item ID            quest   hand-in quest ID
--   level   rough zone level   faction "Alliance"/"Horde" when only that side can hand it in
--   locs    { uiMapID, x, y [, alt = true] }   alt = one of several possible spawns
--   status  "unavailable": not obtainable right now   "unconfirmed": no confirmed hand-in
--   senior  handed to the mage trainer rather than the librarian
-- The order is part of the group-sync message. Only ever add books at the end.
ns.books = {
	{ id = 203755, quest = 79092, level = 1, name = "Archmage Theocritus' Research Journal",
		locs = { { 1429, 65.39, 70.06 } }, hint = "Tower of Azora, on a low table upstairs." },
	{ id = 203754, quest = 79091, level = 1, faction = "Alliance", name = "Archmage Antonidas: The Unabridged Autobiography",
		locs = { { 1455, 75.79, 10.82 } }, hint = "Hall of Explorers, on the large table." },
	{ id = 208185, quest = 79095, level = 1, name = "The Apothecary's Metaphysical Primer",
		locs = { { 1420, 59.41, 52.30 } }, hint = "Brill, on a shelf in the alchemy shop." },
	{ id = 207972, quest = 79094, level = 1, faction = "Horde", name = "The Lessons of Ta'zo",
		locs = { { 1454, 38.70, 78.40 } }, hint = "Valley of Spirits, the painted mural near the mage trainer." },
	{ id = 210177, quest = 79096, level = 10, faction = "Horde", name = "Ataeric: On Arcane Curiosities",
		locs = { { 1421, 43.38, 41.24 } }, hint = "The Sepulcher, bottom floor of the tomb." },
	{ id = 209844, quest = 78127, level = 10, name = "The Dalaran Digest, Vol. 23",
		locs = { { 1421, 63.51, 63.15 } }, hint = "Ambermill, bookshelf in the main hall." },
	{ id = 209843, quest = 78124, level = 10, name = "Nar'thalas Almanac, Vol. 74",
		locs = { { 1439, 59.58, 22.16 } }, hint = "Ruins of Mathystra, on a landing of the inside stairs." },
	{ id = 208860, quest = 79093, level = 10, name = "Rumi of Gnomeregan: The Collected Works",
		locs = { { 1436, 52.67, 53.76 }, { 1432, 35.56, 48.91 } }, hint = "In the inn at Sentinel Hill, or upstairs in the inn at Thelsamar. You only need one copy." },
	{ id = 209850, quest = 78148, level = 10, name = "Runes of the Sorcerer-Kings",
		locs = { { 1432, 77.41, 14.04 } }, hint = "Mo'grosh Stronghold, left path inside the ogre cave." },
	{ id = 209845, quest = 78142, level = 10, name = "Bewitchments and Glamours",
		locs = {
			{ 1436, 45.38, 70.38 },
			{ 2521, 35.6, 24.1, alt = true }, { 2521, 37.1, 32.9, alt = true }, { 2521, 44.3, 26.7, alt = true },
			{ 2521, 51.8, 67.4, alt = true }, { 2521, 55.7, 59.7, alt = true }, { 2521, 61.8, 51.5, alt = true },
			{ 2521, 65.0, 36.3, alt = true }, { 2521, 65.5, 69.9, alt = true },
		}, hint = "Moonbrook, bookshelf in the first house on the left. It is also reported at one of several spots on Zephras Isle." },
	{ id = 209847, quest = 78145, level = 10, name = "Arcanic Systems Manual",
		locs = { { 1413, 56.29, 8.76 } }, hint = "The Sludge Fen, in the control room on top of the oil rig." },
	{ id = 208800, quest = 79097, level = 10, name = "Baxtan: On Destructive Magics",
		locs = { { 1413, 62.67, 36.27 } }, hint = "Ratchet, in the building with Gazlowe." },
	{ id = 209846, quest = 78143, level = 10, name = "Secrets of the Dreamers",
		locs = { { 1413, 46.0, 36.5 } }, hint = "The pin marks the cave entrance at Lushwater Oasis. The scrolls are in the Cavern of Mists, before the Wailing Caverns dungeon, at 52.8, 54.7 on the cave map." },
	{ id = 209851, quest = 78149, level = 15, name = "Fury of the Land",
		locs = { { 1442, 74.36, 85.69 } }, hint = "Grimtotem Post, in the tent east of the big totem." },
	{ id = 209849, quest = 78147, level = 18, name = "Crimes Against Anatomy",
		locs = { { 1431, 16.66, 28.46 } }, hint = "Raven Hill, Dawning Wood Catacombs, on a bench at the end of the stairs." },
	{ id = 209848, quest = 78146, level = 20, name = "Goaz Scrolls",
		locs = { { 1437, 33.64, 47.91 } }, hint = "Whelgar's Excavation Site, in an urn on the lowest level." },
	{ id = 215683, quest = 79947, level = 25, name = "Geomancy: The Stone-Cold Truth",
		locs = { { 1441, 34.39, 40.05 } }, hint = "Darkcloud Pinnacle, in the largest hut." },
	{ id = 215815, quest = 79948, level = 30, name = "Defensive Magics 101",
		locs = { { 1416, 48.49, 57.65 } }, hint = "Gallows' Corner, first ogre tower." },
	{ id = 215816, quest = 79949, level = 30, name = "A Web of Lies: Debunking Myths and Legends",
		locs = { { 1417, 73.57, 65.24 } }, hint = "Witherbark Village, scrolls beside a tent." },
	{ id = 215817, quest = 79950, level = 30, name = "Demons and You",
		locs = { { 1443, 55.06, 26.20 } }, hint = "Thunder Axe Fortress, on a bench in the large building." },
	{ id = 213165, quest = 79535, level = 30, name = "Basilisks: Should Petrification be Feared?",
		locs = { { 1434, 41.50, 50.86 } }, hint = "Crystalvein Mine, on the wooden platform beside the entrance." },
	{ id = 215820, quest = 79951, level = 35, name = "Mummies: A Guide to the Unsavory Undead",
		locs = { { 1418, 56.67, 39.87 } }, hint = "In the crypt on top of the plateau. The climb starts near 56, 45." },
	{ id = 215822, quest = 79952, level = 35, name = "RwlRwlRwlRwl!",
		locs = { { 1445, 57.20, 20.81 } }, hint = "East side of the murloc camp near Witch Hill, on the ground." },
	{ id = 215824, quest = 79953, level = 35, status = "unconfirmed", name = "A Luddite's Guide to Caring for Your Demonic Pet",
		locs = { { 1435, 61.40, 22.40 } }, hint = "Fallow Sanctuary, in the Rusted Cage. Lost Ones here drop the Rusted Cage Key, which only a mage can use. Others sometimes loot the book through the bars: point at the cage until the tooltip names the book. Some players found the cage empty, and the hand-in isn't confirmed yet." },
	{ id = 220345, quest = 81947, level = 35, name = "Sanguine Sorcery",
		locs = { { 1435, 70.29, 51.86 } }, hint = "On top of the Temple of Atal'Hakkar, at the back." },
	{ id = 220347, quest = 81951, level = 40, status = "unavailable", name = "The Liminal and the Arcane",
		locs = { { 1444, 50.60, 15.70 } }, hint = "South of Jademir Lake. Players report that this book can't be found in WoW Forever." },
	{ id = 220346, quest = 81949, level = 40, name = "Legends of the Tidesages",
		locs = { { 1446, 72.66, 47.82 } }, hint = "Lost Rigger Cove, bookshelf in the middle building." },
	{ id = 220350, quest = 81954, level = 40, name = "Venomous Journeys",
		locs = { { 1425, 35.97, 72.77 } }, hint = "Shadra'Alor, behind the curved wall at the first pyramid on the left." },
	{ id = 220352, quest = 81955, level = 43, name = "A Mind of Metal",
		locs = { { 1427, 37.86, 49.56 } }, hint = "The Cauldron, on a table under a Dark Iron tent." },
	{ id = 220353, quest = 81956, level = 47, name = "Conjurer's Codex",
		locs = { { 1419, 55.36, 32.22 } }, hint = "Between Dreadmaul Hold and Nethergarde Keep." },
	{ id = 220348, quest = 81952, level = 48, name = "Everyday Etiquette",
		locs = { { 1447, 20.72, 61.97 } }, hint = "Haldarr Encampment, on a crate beside a hut." },
	{ id = 228134, quest = 84397, level = 48, senior = true, name = "Northern Kalimdor - A Comprehensive Guide",
		locs = { { 1448, 65.21, 3.26 } }, hint = "In the Timbermaw Hold tunnel, next to the bridge." },
	{ id = 220349, quest = 81953, level = 50, name = "Stonewrought Design",
		locs = { { 1428, 29.09, 28.87 } }, hint = "Inside Blackrock Mountain, beside Franclorn Forgewright's tomb. You don't need to enter the dungeon." },
	{ id = 228133, quest = 84396, level = 50, senior = true, name = "Magma or Lava?",
		locs = { { 1428, 26.15, 22.29 } }, hint = "Inside Blackrock Mountain, below the central vault, along the right-hand wall near Lothos Riftwaker." },
	{ id = 228141, quest = 84402, level = 50, senior = true, name = "Necromancy 101",
		locs = { { 1422, 69.41, 72.84 } }, hint = "Caer Darrow, top-floor room of the Scholomance building, outside the dungeon." },
	{ id = 228132, quest = 84395, level = 50, senior = true, name = "Undead Potatoes",
		locs = { { 1422, 38.21, 54.57 } }, hint = "Felstone Field, upstairs in the farmhouse." },
	{ id = 228135, quest = 84398, level = 53, senior = true, name = "A Study of the Light",
		locs = { { 1423, 71.83, 48.28 } }, hint = "Light's Hope Chapel, inside at the back left." },
	{ id = 228140, quest = 84401, level = 53, senior = true, name = "Scourge: Undead Menace or Misunderstood?",
		locs = { { 1423, 26.43, 15.12 } }, hint = "On a table before the bridge to Stratholme." },
	{ id = 228138, quest = 84400, level = 53, senior = true, name = "The Knight and the Lady",
		locs = { { 1423, 47.31, 42.24 } }, hint = "In the burnt-down house by Blackwood Lake." },
	{ id = 228136, quest = 84399, level = 55, senior = true, name = "Ka-Boom!",
		locs = { { 1452, 60.75, 37.72 } }, hint = "Everlook, on a shelf in the alchemy building." },
}

-- Reward quests. items: choose one.
ns.rewards = {
	{ count = 10, quest = 78150, level = 1, title = "Friend of the Library",
		items = { { 277203, "Scholarly Pendant" }, { 277204, "Erudite's Amulet" } } },
	{ count = 20, quest = 79536, level = 20, title = "Greater Friend of the Library",
		items = { { 281634, "Field Researcher's Loop" }, { 281635, "Philanthropist's Ring" } } },
	{ count = 25, quest = 82208, level = 35, title = "Greater Friend of the Library",
		items = { { 277254, "Truthseeker's Bow" }, { 277258, "Crest of Elucidation" }, { 277260, "Researcher's Night Light" } } },
	{ count = 35, quest = 84394, level = 50, title = "Greater Friend of the Library", senior = true,
		items = { { 281637, "Antique Bulwark" }, { 281636, "Museum Keeper's Chain" }, { 277202, "Artifact Seeker's Pendant" } } },
}

ns.librarians = {
	Alliance = {
		{ name = "Garion Wendell", map = 1453, x = 48.95, y = 86.52, place = "Wizard's Sanctum, Mage Quarter" },
		{ name = "Jennea Cannon", map = 1453, x = 49.56, y = 85.80, place = "Wizard's Sanctum, Mage Quarter", senior = true },
	},
	Horde = {
		{ name = "Owen Thadd", map = 1458, x = 73.68, y = 33.04, place = "Magic Quarter" },
		{ name = "Oran Snakewrithe", map = 1458, x = 73.06, y = 32.85, place = "Magic Quarter", senior = true },
	},
}

-- Used to group zones in the list. Zone names themselves come from the game client.
ns.KALIMDOR = { [1411] = true, [1412] = true, [1413] = true, [1438] = true, [1439] = true, [1440] = true, [1441] = true,
	[1442] = true, [1443] = true, [1444] = true, [1445] = true, [1446] = true, [1447] = true, [1448] = true,
	[1449] = true, [1450] = true, [1451] = true, [1452] = true, [1454] = true, [1456] = true, [1457] = true }
