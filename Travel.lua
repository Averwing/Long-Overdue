-- Travel.lua: which boats and zeppelins to take when you can't just walk or ride there.
-- Docks are map positions from Forever's client data, as published by players.
local _, ns = ...

local DOCKS = {
	org_uc = { map = 1411, x = 51.0, y = 13.9, name = "Orgrimmar" },
	org_gg = { map = 1411, x = 50.5, y = 12.7, name = "Orgrimmar" },
	uc_org = { map = 1420, x = 60.6, y = 58.9, name = "Undercity" },
	uc_gg = { map = 1420, x = 61.9, y = 58.9, name = "Undercity" },
	gg_org = { map = 1434, x = 31.2, y = 30.4, name = "Grom'gol" },
	gg_uc = { map = 1434, x = 31.5, y = 29.1, name = "Grom'gol" },
	steamwheedle = { map = 1446, x = 68.6, y = 23.0, name = "Steamwheedle Port" },
	powderfuse = { map = 2548, x = 80.6, y = 54.6, name = "Powderfuse Port" },
	ratchet = { map = 1413, x = 63.8, y = 38.8, name = "Ratchet" },
	booty = { map = 1434, x = 25.7, y = 73.1, name = "Booty Bay" },
	menethil_t = { map = 1437, x = 4.7, y = 63.8, name = "Menethil Harbor" },
	theramore = { map = 1445, x = 71.7, y = 56.7, name = "Theramore" },
	menethil_n = { map = 1437, x = 4.5, y = 56.7, name = "Menethil Harbor" },
	southshore = { map = 1424, x = 50.7, y = 70.4, name = "Southshore" },
	auber_loop = { map = 1439, x = 32.3, y = 44.1, name = "Auberdine" },
	auber_sw = { map = 1439, x = 30.5, y = 40.9, name = "Auberdine" },
	stormwind = { map = 1453, x = 21.8, y = 56.8, name = "Stormwind Harbor" },
	auber_teld = { map = 1439, x = 33.3, y = 39.8, name = "Auberdine" },
	ruttheran = { map = 1438, x = 54.8, y = 97.2, name = "Rut'theran Village" },
	-- Zephras Isle, where the Skyborne start: a skyboat on each side of Valanaar.
	val_dal = { map = 2521, x = 65.9, y = 83.5, name = "Valanaar" },
	dal_val = { map = 1416, x = 12.5, y = 51.8, name = "Dalaran" },
	val_mul = { map = 2521, x = 57.9, y = 80.9, name = "Valanaar" },
	mul_val = { map = 1412, x = 34.3, y = 25.8, name = "Skywatcher Plateau", near = "Thunder Bluff" },
}
ns.DOCKS = DOCKS

-- from, to, kind, who may ride ("Horde", "Alliance" or both), one way only, who is sent that way
local LINES = {
	{ "org_uc", "uc_org", "zeppelin", "Horde" },
	{ "org_gg", "gg_org", "zeppelin", "Horde" },
	{ "uc_gg", "gg_uc", "zeppelin", "Horde" },
	{ "ratchet", "booty", "boat" },
	{ "steamwheedle", "powderfuse", "boat" },
	{ "menethil_t", "theramore", "boat", "Alliance" },
	{ "auber_sw", "stormwind", "boat", "Alliance" },
	{ "auber_teld", "ruttheran", "boat", "Alliance" },
	-- One boat going round: Menethil, Southshore, Auberdine.
	{ "menethil_n", "southshore", "boat", "Alliance", true },
	{ "southshore", "auber_loop", "boat", "Alliance", true },
	{ "auber_loop", "menethil_n", "boat", "Alliance", true },
	{ "menethil_n", "auber_loop", "boat", "Alliance", true },
	{ "southshore", "menethil_n", "boat", "Alliance", true },
	{ "auber_loop", "southshore", "boat", "Alliance", true },
	-- Anyone may board either skyboat, but each lands by one side's city, so only they are sent.
	{ "val_dal", "dal_val", "skyboat", nil, nil, "Alliance" },
	{ "val_mul", "mul_val", "skyboat", nil, nil, "Horde" },
}
ns.LINES = LINES
local RIDE = 2000 -- what waiting and riding is worth, in yards of travel
local FLY, FLY_SPEED = 900, 0.4 -- a flight: the fuss of taking off, then this much of a yard per yard
-- A flight is only suggested when it beats walking by a good margin. Once suggested it is kept
-- until the margin gets small, so the arrow doesn't swap back and forth.
local WORTH, KEEP = 0.8, 0.95
local PASSED = 300 -- yards on past a flight master before we take it you're walking
-- Flight masters: map, x, y, who may use it, name. From foreverwowmap.com.
local MASTERS = {
	{ 1425, 11.1, 46.1, "A", "Aerie Peak" },
	{ 1434, 27.5, 77.7, "A", "Booty Bay" },
	{ 1434, 26.8, 77, "H", "Booty Bay" },
	{ 1422, 42.9, 85, "A", "Chillwind Camp" },
	{ 1431, 77.6, 44.4, "A", "Darkshire" },
	{ 2548, 60.6, 81.6, "A", "Farholde Keep" },
	{ 1428, 65.6, 24.2, "H", "Flame Crest" },
	{ 1434, 32.5, 29.3, "H", "Grom'gol" },
	{ 1417, 73.1, 32.6, "H", "Hammerfall" },
	{ 1455, 55.9, 47.9, "A", "Ironforge" },
	{ 1418, 4.1, 44.9, "H", "Kargath" },
	{ 1433, 25.3, 59, "A", "Lakeshire" },
	{ 1423, 71.7, 49.6, "A", "Light's Hope Chapel" },
	{ 1423, 70.4, 47.6, "H", "Light's Hope Chapel" },
	{ 1437, 9.5, 59.7, "A", "Menethil Harbor" },
	{ 1428, 84.4, 68.3, "A", "Morgan's Vigil" },
	{ 1419, 65.5, 24.4, "A", "Nethergarde Keep" },
	{ 1417, 45.8, 46.1, "A", "Refuge Pointe" },
	{ 1425, 81.7, 81.9, "H", "Revantusk Village" },
	{ 2548, 59.6, 45.1, "H", "Rog'mar" },
	{ 1436, 56.6, 52.7, "A", "Sentinel Hill" },
	{ 1424, 49.4, 52.1, "A", "Southshore" },
	{ 1435, 46.1, 54.7, "H", "Stonard" },
	{ 1453, 71.6, 72.3, "A", "Stormwind" },
	{ 1424, 60.2, 18.8, "H", "Tarren Mill" },
	{ 1421, 45.6, 42.4, "H", "The Sepulcher" },
	{ 1432, 33.9, 50.8, "A", "Thelsamar" },
	{ 1427, 37.9, 30.4, "A", "Thorium Point" },
	{ 1427, 34.8, 30.6, "H", "Thorium Point" },
	{ 1458, 63.1, 48.3, "H", "Undercity" },
	{ 1440, 34.5, 48, "A", "Astranaar" },
	{ 1439, 36.4, 45.6, "A", "Auberdine" },
	{ 1448, 34.4, 53.9, "H", "Bloodvenom Post" },
	{ 1445, 35.6, 31.8, "H", "Brackenwall Village" },
	{ 1444, 75.4, 44.3, "H", "Camp Mojache" },
	{ 1413, 44.5, 59.1, "H", "Camp Taurajo" },
	{ 1451, 50.7, 34.6, "A", "Cenarion Hold" },
	{ 1451, 48.8, 36.7, "H", "Cenarion Hold" },
	{ 1413, 51.5, 30.4, "H", "Crossroads" },
	{ 1452, 62.3, 36.6, "A", "Everlook" },
	{ 1452, 60.5, 36.3, "H", "Everlook" },
	{ 1444, 30.3, 43.3, "A", "Feathermoon" },
	{ 1441, 45, 49.1, "H", "Freewind Post" },
	{ 1446, 51, 29.3, "A", "Gadgetzan" },
	{ 1446, 51.6, 25.5, "H", "Gadgetzan" },
	{ 1449, 45.3, 6, "B", "Marshal's Refuge" },
	{ 1450, 47.9, 67.1, "A", "Moonglade" },
	{ 1450, 32.2, 66.3, "H", "Moonglade" },
	{ 1443, 64.7, 10.4, "A", "Nijel's Point" },
	{ 1454, 45.3, 63.7, "H", "Orgrimmar" },
	{ 1413, 63.1, 37.1, "B", "Ratchet" },
	{ 1438, 58.4, 93.9, "A", "Rut'theran Village" },
	{ 1443, 21.6, 74, "H", "Shadowprey Village" },
	{ 1440, 73.3, 61.7, "H", "Splintertree Post" },
	{ 1442, 36.5, 7.2, "A", "Stonetalon Peak" },
	{ 2482, 68.6, 44.1, "B", "Summit of Eternity" },
	{ 1442, 45.2, 59.9, "H", "Sun Rock Retreat" },
	{ 2482, 55.1, 82.5, "B", "Tainted Foothills" },
	{ 1448, 62.5, 24.2, "A", "Talonbranch Glade" },
	{ 1447, 11.9, 77.5, "A", "Talrendis Point" },
	{ 1444, 89.5, 45.9, "A", "Thalanaar" },
	{ 1445, 67.5, 51.2, "A", "Theramore" },
	{ 1456, 46.7, 49.9, "H", "Thunder Bluff" },
	{ 1447, 22, 49.7, "H", "Valormok" },
	{ 1440, 12.2, 33.8, "H", "Zoram'gar Outpost" },
}

-- The game only says which flight paths you have while a flight master's map is open, so they
-- are noted then. Until the first time, all of your side's are assumed.
local LearnHops
local function Learn()
	if not ns.char then return end
	local known = ns.char.taxi or {}
	for i = 1, NumTaxiNodes and NumTaxiNodes() or 0 do
		local kind, name = TaxiNodeGetType(i), TaxiNodeName(i)
		if name and (kind == "CURRENT" or kind == "REACHABLE") then known[name] = true end
	end
	if next(known) then ns.char.taxi = known end
	LearnHops()
	ns.journeys = nil
end
function ns.FlightPoints()
	local points, known = {}, ns.char and ns.char.taxi
	local have
	if known then
		have = {}
		for name in pairs(known) do have[name:match("^[^,]+")] = true end
	end
	local side = ns.faction == "Horde" and "H" or "A"
	for _, m in ipairs(MASTERS) do
		if (m[4] == "B" or m[4] == side) and (not have or have[m[5]]) then
			points[#points + 1] = { map = m[1], x = m[2], y = m[3], name = m[5] }
		end
	end
	return points
end

-- Flight routes ---------------------------------------------------------------
-- Two things are learned. The flight map says which stops a flight passes over, and flying it
-- records the exact curve. Both are kept by name: "Orgrimmar>Everlook".
local function Short(name) return name and (name:match("^[^,]+")) end

-- The stops on each flight from the master you're talking to.
function LearnHops()
	if not (GetNumRoutes and TaxiGetNodeSlot and NumTaxiNodes) then return end
	ns.db.hops = ns.db.hops or {}
	for i = 1, NumTaxiNodes() do
		if TaxiNodeGetType(i) == "REACHABLE" then
			local stops = {}
			for leg = 1, GetNumRoutes(i) do
				local from, to = TaxiGetNodeSlot(i, leg, true), TaxiGetNodeSlot(i, leg, false)
				if leg == 1 then stops[1] = Short(TaxiNodeName(from)) end
				stops[#stops + 1] = Short(TaxiNodeName(to))
			end
			if #stops > 1 then ns.db.hops[stops[1] .. ">" .. stops[#stops]] = stops end
		end
	end
end

local function Master(name)
	local side = ns.faction == "Horde" and "H" or "A"
	for _, m in ipairs(MASTERS) do
		if m[5] == name and (m[4] == "B" or m[4] == side) then return { map = m[1], x = m[2], y = m[3], name = name } end
	end
end

local taking, air -- the flight just chosen, and the one you're on
local trips = setmetatable({}, { __mode = "k" }) -- per destination, see WalkingOn

function ns.TookFlight(slot)
	local from
	for i = 1, NumTaxiNodes() do
		if TaxiNodeGetType(i) == "CURRENT" then from = Short(TaxiNodeName(i)) end
	end
	local to = Short(TaxiNodeName(slot))
	if from and to then taking = { from = from, to = to, at = GetTime() } end
end

function ns.Flying()
	local on = UnitOnTaxi and UnitOnTaxi("player")
	return not ns.IsSecret(on) and on and true or false
end

-- The master you're flying to, if you're in the air and picked it since logging in.
function ns.FlyingTo() return ns.Flying() and air and Master(air.to) or nil end

-- A recorded flight: { continent, north, west, north, west, ... }. Pack Rat's count too.
local function Recorded(from, to)
	local key, back = from .. ">" .. to, to .. ">" .. from
	local theirs = type(PackRatDB) == "table" and type(PackRatDB.flights) == "table" and PackRatDB.flights or {}
	local mine = ns.db.flights or {}
	local track, reverse = mine[key] or theirs[key], false
	if not track then track, reverse = mine[back] or theirs[back], true end
	if type(track) ~= "table" or #track < 5 then return end
	local points = {}
	for i = 2, #track - 1, 2 do
		local spot = { track[1], track[i], track[i + 1] }
		if reverse then table.insert(points, 1, spot) else points[#points + 1] = spot end
	end
	return points
end

-- A smooth curve through a handful of spots.
local function Curve(spots)
	if #spots < 3 then return spots end
	local out = {}
	for i = 1, #spots - 1 do
		local a, b, c, d = spots[i - 1] or spots[i], spots[i], spots[i + 1], spots[i + 2] or spots[i + 1]
		for step = 0, 7 do
			local t = step / 8
			local function At(k)
				return 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t
					+ (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t * t * t)
			end
			out[#out + 1] = { b[1], At(2), At(3) }
		end
	end
	out[#out + 1] = spots[#spots]
	return out
end

-- The way a flight goes, as { continent, north, west } spots from one master to the other.
function ns.FlightTrack(from, to)
	local known = Recorded(from, to)
	if known then return known end
	local hops, names = ns.db.hops or {}, nil
	if hops[from .. ">" .. to] then
		names = hops[from .. ">" .. to]
	elseif hops[to .. ">" .. from] then
		names = {}
		for i, name in ipairs(hops[to .. ">" .. from]) do table.insert(names, 1, name) end
	else
		names = { from, to }
	end
	local spots = {}
	for _, name in ipairs(names) do
		local master = Master(name)
		if master then
			local c, n, w = ns.WorldPos(master)
			if c then spots[#spots + 1] = { c, n, w } end
		end
	end
	return Curve(spots)
end

-- What's left of the flight you're on.
function ns.FlightAhead()
	if not ns.FlyingTo() then return end
	local track = ns.FlightTrack(air.from, air.to)
	local continent, north, west = ns.PlayerPos()
	if not continent then return end
	local nearest, best = 1, nil
	for i, p in ipairs(track) do
		local d = (p[2] - north) ^ 2 + (p[3] - west) ^ 2
		if not best or d < best then nearest, best = i, d end
	end
	local ahead = {}
	for i = nearest + 1, #track do ahead[#ahead + 1] = track[i] end
	return ahead, air.to
end

-- Watches for take off and landing, and notes where the flight goes on the way.
function ns.WatchFlight()
	local continent, north, west = ns.PlayerPos()
	if ns.Flying() then
		if not air and taking and GetTime() - taking.at < 30 then
			air, taking = { from = taking.from, to = taking.to, track = {} }, nil
			ns.journeys = nil
		end
		if air and continent then
			local t, n = air.track, #air.track
			if n == 0 then t[1] = continent n = 1 end
			if t[1] == continent and (n == 1 or (t[n - 1] - north) ^ 2 + (t[n] - west) ^ 2 > 60 * 60) then
				t[n + 1], t[n + 2] = math.floor(north + 0.5), math.floor(west + 0.5)
			end
		end
	elseif air then
		-- Only a flight that reached where it was going is kept.
		local master = Master(air.to)
		local c, n, w
		if master then c, n, w = ns.WorldPos(master) end
		if ns.db.learn and c and c == continent and (n - north) ^ 2 + (w - west) ^ 2 < 250 * 250 and #air.track >= 5 then
			ns.db.flights = ns.db.flights or {}
			ns.db.flights[air.from .. ">" .. air.to] = air.track
		end
		air, ns.journeys = nil, nil
	end
end

local watcher, tick = CreateFrame("Frame"), 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	tick = tick - elapsed
	if tick > 0 or not ns.db then return end
	tick = 0.5
	ns.WatchFlight()
end)
ns.On("LOGIN", function()
	if hooksecurefunc and TakeTaxiNode then hooksecurefunc("TakeTaxiNode", ns.TookFlight) end
end)

local taxi = CreateFrame("Frame")
pcall(taxi.RegisterEvent, taxi, "TAXIMAP_OPENED")
-- Standing at a flight master puts flights back on the table.
taxi:SetScript("OnEvent", function()
	wipe(trips)
	Learn()
end)

local ISLAND = { [1438] = true, [1457] = true } -- Teldrassil and Darnassus: no way off on foot

local function Land(map, continent) return ISLAND[map] and "teldrassil" or continent end

local function Place(loc)
	local continent, north, west = ns.WorldPos(loc)
	if continent then return { land = Land(loc.map, continent), north = north, west = west } end
end
local function Walk(a, b)
	if a.land ~= b.land then return end
	return math.sqrt((a.north - b.north) ^ 2 + (a.west - b.west) ^ 2)
end

-- The rides to take from where you stand to loc, in order, or nil to go straight there.
local function Plan(loc, noFlights, flying)
	local continent, north, west = ns.PlayerPos()
	local goal = loc and Place(loc)
	if not continent or not goal then return end
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	-- In the air or on board: plan from where you'll land.
	local landing = ns.FlyingTo() or (ns.RidingTo and ns.RidingTo())
	if landing then
		continent, north, west = ns.WorldPos(landing)
		map = landing.map
	end
	local start = { land = Land(map, continent), north = north, west = west }

	local places, rides = {}, {}
	for _, line in ipairs(LINES) do
		local a, b, kind, side, oneWay = line[1], line[2], line[3], line[4] or line[6], line[5]
		if not side or side == ns.faction then
			places[a], places[b] = places[a] or Place(DOCKS[a]), places[b] or Place(DOCKS[b])
			if places[a] and places[b] then
				rides[#rides + 1] = { from = a, to = b, kind = kind, price = RIDE }
				if not oneWay then rides[#rides + 1] = { from = b, to = a, kind = kind, price = RIDE } end
			end
		end
	end
	local docks = setmetatable({}, { __index = DOCKS })
	local flights = noFlights and {} or ns.FlightPoints()
	for i, point in ipairs(flights) do
		docks["taxi" .. i] = point
		places["taxi" .. i] = Place(point)
	end
	for i = 1, #flights do
		for j = 1, #flights do
			local a, b = places["taxi" .. i], places["taxi" .. j]
			local far = i ~= j and a and b and Walk(a, b)
			if far then rides[#rides + 1] = { from = "taxi" .. i, to = "taxi" .. j, kind = "flight", price = FLY + far * FLY_SPEED } end
		end
	end

	-- Cheapest way through the docks. cost[dock] is the price of landing there.
	local straight = Walk(start, goal)
	local best, legs = straight, nil
	local cost, path, done = {}, {}, {}
	local function Board(here, spent, soFar)
		local flown = soFar[#soFar] and soFar[#soFar].kind == "flight"
		for _, ride in ipairs(rides) do
			local walk = not (flown and ride.kind == "flight") and Walk(here, places[ride.from])
			local total = walk and spent + walk + ride.price
			-- A flight master further from the book than you are means doubling back: count it.
			if total and ride.kind == "flight" and straight then
				local off = Walk(places[ride.from], goal)
				if off then total = total + math.max(0, off - straight) end
			end
			if total and (not cost[ride.to] or total < cost[ride.to]) then
				cost[ride.to] = total
				local list = {}
				for i, leg in ipairs(soFar) do list[i] = leg end
				list[#list + 1] = { dock = docks[ride.from], to = docks[ride.to], kind = ride.kind }
				path[ride.to] = list
			end
		end
	end
	Board(start, 0, {})
	while true do
		local at
		for dock, value in pairs(cost) do
			if not done[dock] and (not at or value < cost[at]) then at = dock end
		end
		if not at then break end
		done[at] = true
		local walk = Walk(places[at], goal)
		if walk and (not best or cost[at] + walk < best) then best, legs = cost[at] + walk, path[at] end
		Board(places[at], cost[at], path[at])
	end
	if legs and straight and best > straight * (flying and KEEP or WORTH) then
		for _, leg in ipairs(legs) do
			if leg.kind ~= "flight" then return legs end
		end
		return
	end
	return legs
end

-- Per destination: the flight master you were sent to, and whether you walked on past.
local function WalkingOn(loc, leg)
	local trip = trips[loc]
	local far, left = ns.Distance(leg.dock), ns.Distance(loc)
	if not far or not left then return end
	if not trip or trip.dock ~= leg.dock.name or far < trip.far then
		trips[loc] = { dock = leg.dock.name, far = far, left = left }
		return
	end
	-- Further from the flight master than you were, and nearer the book: you're walking.
	if far > trip.far + PASSED and left < trip.left - PASSED / 2 then
		trip.walking = true
		return true
	end
end

-- Asked many times a second by the arrow and the map, so an answer is kept for a second.
function ns.Journey(loc)
	if not loc then return end
	local now = GetTime()
	local kept = ns.journeys and ns.journeys[loc]
	if kept and now - kept.at < 2 then return kept.legs end
	ns.journeys = ns.journeys or setmetatable({}, { __mode = "k" })
	local walking = trips[loc] and trips[loc].walking
	local flying = kept and kept.legs and kept.legs[1].kind == "flight"
	local legs = Plan(loc, walking, flying)
	if not walking and legs and legs[1].kind == "flight" and not ns.Flying() and WalkingOn(loc, legs[1]) then
		legs = Plan(loc, true)
	end
	ns.journeys[loc] = { at = now, legs = legs }
	return legs
end

-- "Take the zeppelin from Orgrimmar to Undercity, then ..."
function ns.Directions(legs)
	local parts = {}
	for i, leg in ipairs(legs) do
		if leg.kind == "flight" then
			parts[i] = string.format("fly from %s to %s", leg.dock.name, leg.to.name)
		else
			parts[i] = string.format("take the %s from %s to %s", leg.kind, leg.dock.name, leg.to.name)
		end
	end
	local text = table.concat(parts, ", then ")
	return (text:gsub("^%l", string.upper)) .. "."
end
