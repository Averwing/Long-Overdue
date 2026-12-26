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
}
ns.DOCKS = DOCKS

-- from, to, kind, who may ride ("Horde", "Alliance" or both), one way only
local LINES = {
	{ "org_uc", "uc_org", "zeppelin", "Horde" },
	{ "org_gg", "gg_org", "zeppelin", "Horde" },
	{ "uc_gg", "gg_uc", "zeppelin", "Horde" },
	{ "ratchet", "booty", "boat" },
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
}
local RIDE = 2000 -- what waiting and riding is worth, in yards of travel
local FLY, FLY_SPEED = 250, 0.4 -- a flight: the fuss of taking off, then this much of a yard per yard
local CONTINENT_MAPS = { 1414, 1415 }

-- Flight paths. The game only says which ones you have while a flight master's map is open, so
-- they are noted then. Positions come from the game's list for each continent.
local function Learn()
	if not ns.char then return end
	local known = ns.char.taxi or {}
	for i = 1, NumTaxiNodes and NumTaxiNodes() or 0 do
		local kind, name = TaxiNodeGetType(i), TaxiNodeName(i)
		if name and (kind == "CURRENT" or kind == "REACHABLE") then known[name] = true end
	end
	if next(known) then ns.char.taxi = known end
	ns.journeys = nil
end
local taxi = CreateFrame("Frame")
pcall(taxi.RegisterEvent, taxi, "TAXIMAP_OPENED")
taxi:SetScript("OnEvent", Learn)

function ns.FlightPoints()
	local points, known = {}, ns.char and ns.char.taxi
	if not known or not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return points end
	for _, map in ipairs(CONTINENT_MAPS) do
		for _, node in ipairs(C_TaxiMap.GetTaxiNodesForMap(map) or {}) do
			if known[node.name] and node.position then
				local x, y = node.position:GetXY()
				points[#points + 1] = { map = map, x = x * 100, y = y * 100, name = node.name:match("^[^,]+") }
			end
		end
	end
	return points
end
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
local function Plan(loc)
	local continent, north, west = ns.PlayerPos()
	local goal = loc and Place(loc)
	if not continent or not goal then return end
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local start = { land = Land(map, continent), north = north, west = west }

	local places, rides = {}, {}
	for _, line in ipairs(LINES) do
		local a, b, kind, side, oneWay = line[1], line[2], line[3], line[4], line[5]
		if not side or side == ns.faction then
			places[a], places[b] = places[a] or Place(DOCKS[a]), places[b] or Place(DOCKS[b])
			if places[a] and places[b] then
				rides[#rides + 1] = { from = a, to = b, kind = kind, price = RIDE }
				if not oneWay then rides[#rides + 1] = { from = b, to = a, kind = kind, price = RIDE } end
			end
		end
	end
	local docks = setmetatable({}, { __index = DOCKS })
	local flights = ns.FlightPoints()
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
	local best, legs = Walk(start, goal), nil
	local cost, path, done = {}, {}, {}
	local function Board(here, spent, soFar)
		for _, ride in ipairs(rides) do
			local walk = Walk(here, places[ride.from])
			local total = walk and spent + walk + ride.price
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
	return legs
end

-- Asked many times a second by the arrow and the map, so an answer is kept for a second.
function ns.Journey(loc)
	if not loc then return end
	local now = GetTime()
	local kept = ns.journeys and ns.journeys[loc]
	if kept and now - kept.at < 1 then return kept.legs end
	ns.journeys = ns.journeys or setmetatable({}, { __mode = "k" })
	local legs = Plan(loc)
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
