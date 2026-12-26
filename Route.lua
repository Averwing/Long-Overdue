local _, ns = ...

-- Route planner: closest-first through the books still needed, then shortened by
-- untangling crossings (2-opt). One continent at a time, yours first.
ns.route = {}

local function Gap(a, b)
	return math.sqrt((a.north - b.north) ^ 2 + (a.west - b.west) ^ 2)
end

local function Order(stops, start)
	local path, left = {}, {}
	for _, stop in ipairs(stops) do left[#left + 1] = stop end
	local at = start
	while #left > 0 do
		local pick, pickGap = 1, nil
		for i, stop in ipairs(left) do
			local gap = at and Gap(at, stop) or stop.book.level
			if not pickGap or gap < pickGap then pick, pickGap = i, gap end
		end
		at = table.remove(left, pick)
		path[#path + 1] = at
	end
	local improved, rounds = true, 0
	while improved and rounds < 40 do
		improved, rounds = false, rounds + 1
		for i = 1, #path - 1 do
			local before = i > 1 and path[i - 1] or start
			for j = i + 1, #path do
				local after = path[j + 1]
				local old = (before and Gap(before, path[i]) or 0) + (after and Gap(path[j], after) or 0)
				local new = (before and Gap(before, path[j]) or 0) + (after and Gap(path[i], after) or 0)
				if new < old - 0.5 then
					local low, high = i, j
					while low < high do
						path[low], path[high] = path[high], path[low]
						low, high = low + 1, high - 1
					end
					improved = true
				end
			end
		end
	end
	return path
end

local function Eligible(book)
	return ns.IsNeeded(book) and book.status ~= "unconfirmed" and not ns.char.skipped[book.id]
		and (not ns.db.routeByLevel or book.level <= UnitLevel("player"))
end

function ns.PlanRoute()
	wipe(ns.route)
	local pc, pn, pw = ns.PlayerPos()
	local groups, order = {}, {}
	for _, book in ipairs(ns.books) do
		if Eligible(book) then
			local loc = ns.NearestLoc(book)
			local continent = ns.WorldPos(loc)
			if continent then
				if not groups[continent] then
					groups[continent] = {}
					order[#order + 1] = continent
				end
				table.insert(groups[continent], loc)
			end
		end
	end
	table.sort(order, function(a, b)
		if (a == pc) ~= (b == pc) then return a == pc end
		if #groups[a] ~= #groups[b] then return #groups[a] > #groups[b] end
		return a < b
	end)
	for _, continent in ipairs(order) do
		local start = continent == pc and { north = pn, west = pw } or nil
		for _, loc in ipairs(Order(groups[continent], start)) do
			ns.route[#ns.route + 1] = loc
		end
	end
end

function ns.RouteStep(loc)
	if not ns.char.routeActive then return end
	for i, stop in ipairs(ns.route) do
		if stop == loc then return i end
	end
end

-- The navigator (Navigator.lua) shows the first stop. Stops drop off as books are collected.
local function DropFinished()
	if not ns.char.routeActive then return end
	for i = #ns.route, 1, -1 do
		if not Eligible(ns.route[i].book) then table.remove(ns.route, i) end
	end
end
function ns.SkipStop()
	if ns.route[1] then
		ns.char.skipped[ns.route[1].book.id] = true
		ns.PlanRoute()
		ns.Fire("UPDATE")
	end
end

function ns.ToggleRoute(enable)
	if enable == nil then enable = not ns.char.routeActive end
	ns.char.routeActive = enable or nil
	if enable then
		wipe(ns.char.skipped)
		ns.PlanRoute()
		ns.TakeBack()
		ns.Guide(nil)
	end
	ns.Fire("UPDATE")
end

ns.On("UPDATE", DropFinished)
ns.On("LOGIN", function()
	-- The player's position isn't reliable until the world has loaded.
	C_Timer.After(2, function()
		if ns.char.routeActive then
			ns.PlanRoute()
			ns.Fire("UPDATE")
		end
	end)
end)
ns.On("SETTINGS", function()
	if ns.char.routeActive then ns.PlanRoute() end
end)
