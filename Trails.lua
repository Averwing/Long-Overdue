-- Trails.lua: learns the ground. Where you and your group walk is remembered as a web of small
-- squares, and later paths follow it instead of going straight through a mountain.
-- Only the ground is kept: no names, and nothing about who walked it.
local _, ns = ...

local CELL = 40          -- yards to a square
local MOST = 20000       -- squares remembered per account
local STEP = 100         -- further than this in a second is a teleport, not walking
local last = {}          -- where each walker was a moment ago
local cached, cachedKey

local function Key(north, west) return math.floor(north / CELL) * 100000 + math.floor(west / CELL) end
local function Middle(key)
	local x = math.floor(key / 100000 + 0.5)
	return (x + 0.5) * CELL, (key - x * 100000 + 0.5) * CELL
end
local function Land(continent)
	ns.db.trails = ns.db.trails or { size = 0 }
	ns.db.trails[continent] = ns.db.trails[continent] or {}
	return ns.db.trails[continent]
end

-- One walker is at this spot now. Links it to the square they were in before.
function ns.Tread(who, continent, north, west)
	local was = last[who]
	local key = continent and Key(north, west)
	last[who] = key and { continent = continent, key = key, north = north, west = west } or nil
	if not was or not key or was.continent ~= continent or was.key == key then return end
	if (was.north - north) ^ 2 + (was.west - west) ^ 2 > STEP * STEP then return end
	local land = Land(continent)
	for _, pair in ipairs({ { was.key, key }, { key, was.key } }) do
		local from, to = pair[1], pair[2]
		if not land[from] then
			if ns.db.trails.size >= MOST then return end
			land[from] = {}
			ns.db.trails.size = ns.db.trails.size + 1
		end
		land[from][to] = true
	end
	cachedKey = nil
end

-- The square walked before that is closest to a spot, if there is one close by.
local function Nearest(land, north, west)
	local best, bestDist
	local x, y = math.floor(north / CELL), math.floor(west / CELL)
	for dx = -4, 4 do
		for dy = -4, 4 do
			local key = (x + dx) * 100000 + y + dy
			local dist = dx * dx + dy * dy
			if land[key] and (not bestDist or dist < bestDist) then best, bestDist = key, dist end
		end
	end
	return best
end

local function Far(a, b)
	local an, aw = Middle(a)
	local bn, bw = Middle(b)
	return math.sqrt((an - bn) ^ 2 + (aw - bw) ^ 2)
end

-- Shortest way between two squares over walked ground (A*).
local function Search(land, start, goal)
	local heap, cost, from, done = {}, { [start] = 0 }, {}, {}
	local function Push(key, value)
		local i = #heap + 1
		while i > 1 do
			local up = math.floor(i / 2)
			if heap[up][2] <= value then break end
			heap[i], i = heap[up], up
		end
		heap[i] = { key, value }
	end
	local function Pop()
		local top, tail = heap[1], table.remove(heap)
		local i, n = 1, #heap
		if n > 0 then
			while i * 2 <= n do
				local child = i * 2
				if child < n and heap[child + 1][2] < heap[child][2] then child = child + 1 end
				if tail[2] <= heap[child][2] then break end
				heap[i], i = heap[child], child
			end
			heap[i] = tail
		end
		return top[1]
	end
	Push(start, 0)
	while heap[1] do
		local at = Pop()
		if at == goal then
			local path = {}
			while at do
				table.insert(path, 1, at)
				at = from[at]
			end
			return path, cost[goal]
		end
		if not done[at] then
			done[at] = true
			for next in pairs(land[at] or {}) do
				local total = cost[at] + Far(at, next)
				if not cost[next] or total < cost[next] then
					cost[next], from[next] = total, at
					Push(next, total + Far(next, goal))
				end
			end
		end
	end
end

-- The points to pass between two spots on one continent, or nil if the way isn't known.
function ns.WalkPath(continent, north, west, toNorth, toWest)
	if not ns.db or not ns.db.learn then return end
	local land = ns.db.trails and ns.db.trails[continent]
	if not land then return end
	local start, goal = Nearest(land, north, west), Nearest(land, toNorth, toWest)
	if not start or not goal or start == goal then return end
	local key = continent .. ":" .. start .. ":" .. goal
	if key ~= cachedKey then
		cachedKey, cached = key, false
		local path, length = Search(land, start, goal)
		-- A long way round usually means the direct way just hasn't been walked yet.
		if path and length < Far(start, goal) * 2.5 + 200 then
			cached = {}
			for _, square in ipairs(path) do
				local n, w = Middle(square)
				cached[#cached + 1] = { continent, n, w }
			end
		end
	end
	return cached or nil
end

local function Walker(unit)
	if (UnitExists and not UnitExists(unit)) or (UnitOnTaxi and UnitOnTaxi(unit)) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit))
		-- standing still on a moving boat is not walking
		or (GetUnitSpeed and GetUnitSpeed(unit) == 0) then
		last[unit] = nil
		return
	end
	local north, west, _, continent = UnitPosition(unit)
	if ns.IsSecret(north) or not north then
		last[unit] = nil
		return
	end
	ns.Tread(unit, continent, north, west)
end

local ticker, wait = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.db or not ns.db.learn then return end
	wait = 1
	Walker("player")
	if IsInGroup and IsInGroup() then
		local raid = IsInRaid and IsInRaid()
		for i = 1, raid and 40 or 4 do
			local unit = (raid and "raid" or "party") .. i
			if not (raid and UnitIsUnit and UnitIsUnit(unit, "player")) then Walker(unit) end
		end
	end
end)
