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
local function Link(continent, a, b)
	local land = Land(continent)
	for _, pair in ipairs({ { a, b }, { b, a } }) do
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

-- Swapping paths with other players who have the add-on: close by (yell range) and in your guild.
-- Message: "T;<continent>;x,y x,y x,y|x,y x,y"  squares in the order walked; "|" is a break.
local PREFIX = "LOTRAIL"
local SEND_EVERY, MOST_SQUARES = 20, 24
local outbox, heardAt = {}, {}
local waiting, GUILD_DELAY = {}, 120 -- messages still to go to the guild
local mine = {} -- when you last walked each square

local function Square(key)
	local x = math.floor(key / 100000 + 0.5)
	return x, key - x * 100000
end
local function Remember(continent, from, to)
	local run = outbox[#outbox]
	if not run or run.continent ~= continent or run[#run] ~= from then
		run = { continent = continent, from }
		outbox[#outbox + 1] = run
	end
	run[#run + 1] = to
	while #outbox > 8 do table.remove(outbox, 1) end
end

function ns.PackTrail()
	local first = outbox[1]
	if not first then return end
	local parts, count = {}, 0
	while outbox[1] and outbox[1].continent == first.continent and count < MOST_SQUARES - 1 do
		local run, squares = outbox[1], {}
		while run[1] and count < MOST_SQUARES do
			squares[#squares + 1] = string.format("%d,%d", Square(table.remove(run, 1)))
			count = count + 1
		end
		if #squares > 1 then parts[#parts + 1] = table.concat(squares, " ") end
		if #run == 0 then table.remove(outbox, 1) end
	end
	if #parts > 0 then return "T;" .. first.continent .. ";" .. table.concat(parts, "|") end
end

function ns.HearTrail(text, sender)
	if not ns.db.learn or not ns.db.sharePaths or #text > 255 then return end
	local continent, body = text:match("^T;(%d+);([%d%-, |]+)$")
	continent = tonumber(continent)
	-- the two continents only, and one message per player every few seconds
	if continent ~= 0 and continent ~= 1 then return end
	local now = GetTime()
	if heardAt[sender] and now - heardAt[sender] < 10 then return end
	heardAt[sender] = now
	local taken = 0
	for run in body:gmatch("[^|]+") do
		local px, py
		for x, y in run:gmatch("(%-?%d+),(%-?%d+)") do
			x, y = tonumber(x), tonumber(y)
			taken = taken + 1
			if taken > MOST_SQUARES or math.abs(x) > 1000 or math.abs(y) > 1000 then return end
			-- only squares close enough to have been walked between
			if px and math.abs(x - px) <= 3 and math.abs(y - py) <= 3 and (x ~= px or y ~= py) then
				Link(continent, px * 100000 + py, x * 100000 + y)
			end
			px, py = x, y
		end
	end
end

-- Pack Rat, the sister add-on, learns routes too. Long Overdue reads what it has saved, hears
-- what Pack Rats say, and passes everything known along in the same words, so routes travel
-- from player to player. A message is "1;continent;square.steps,square.steps,..." with one
-- bit in steps for each of the eight squares next to that one.
local DIRS = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }
local PACK = "PackRatWay"
local KEPT_FOR_YOU = 5000 -- room left for your own walking
local round, roundAt, turn, packHeard = {}, 0, 0, {}
local towerTurn, TOWER_EVERY = 0, 15 -- one message in this many is a tower's way up

local function Learn(continent, key, mask)
	local x, y = math.floor(key / 2000) - 1000, key % 2000 - 1000
	for i, d in ipairs(DIRS) do
		if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then
			if ns.db.trails and ns.db.trails.size >= MOST - KEPT_FOR_YOU then return end
			Link(continent, x * 100000 + y, (x + d[1]) * 100000 + y + d[2])
		end
	end
end

function ns.BorrowTrails()
	local theirs = type(PackRatDB) == "table" and PackRatDB.trails
	if not ns.db.learn or type(theirs) ~= "table" then return end
	for continent, land in pairs(theirs) do
		if (continent == 0 or continent == 1) and type(land) == "table" then
			for key, mask in pairs(land) do
				if type(key) == "number" and type(mask) == "number" then Learn(continent, key, mask) end
			end
		end
	end
end

-- Pay Dirt hands out trails its players really walked: { continent = 1, { north, west }, ... } in
-- yards. They are only read. A gap longer than STEP isn't walking, so the trail breaks there.
function ns.BorrowPayDirt()
	local api = type(PayDirtAPI) == "table" and PayDirtAPI
	if not ns.db.learn or not api or type(api.WalkedTrails) ~= "function" then return end
	local ran, trails = pcall(api.WalkedTrails)
	if not ran or type(trails) ~= "table" then return end
	for _, trail in ipairs(trails) do
		local continent = type(trail) == "table" and trail.continent
		if continent == 0 or continent == 1 then
			local pn, pw
			for _, spot in ipairs(trail) do
				local n, w
				if type(spot) == "table" then n, w = spot[1], spot[2] end
				if type(n) ~= "number" or type(w) ~= "number" or not (math.abs(n) < 40000 and math.abs(w) < 40000) then
					pn, pw = nil, nil
				else
					local far = pn and math.sqrt((n - pn) ^ 2 + (w - pw) ^ 2)
					if far and far <= STEP then
						-- In short steps, so every square passed through is linked to the next.
						local steps, was = math.max(1, math.ceil(far / 10)), Key(pn, pw)
						for i = 1, steps do
							local key = Key(pn + (n - pn) * i / steps, pw + (w - pw) * i / steps)
							if key ~= was then
								if ns.db.trails and ns.db.trails.size >= MOST - KEPT_FOR_YOU then return end
								Link(continent, was, key)
								was = key
							end
						end
					end
					pn, pw = n, w
				end
			end
		end
	end
end

function ns.HearPack(text, sender)
	if not ns.db.learn or not ns.db.sharePaths or #text > 255 then return end
	local continent, list = text:match("^1;(%d+);([%d%.,]+)$")
	continent = tonumber(continent)
	if continent ~= 0 and continent ~= 1 then return end
	local now = GetTime()
	if packHeard[sender] and now - packHeard[sender] < 10 then return end
	packHeard[sender] = now
	for key, mask in list:gmatch("(%d+)%.(%d+)") do
		key, mask = tonumber(key), tonumber(mask)
		if key >= 2000 and key < 3998000 and mask >= 1 and mask <= 255 then Learn(continent, key, mask) end
	end
end

-- The next few squares of everything known, going round and round. Ground you walked in the
-- last two minutes is left out.
function ns.PassTrails()
	if roundAt >= #round then
		round, roundAt = {}, 0
		for continent, land in pairs(ns.db.trails or {}) do
			if type(continent) == "number" then
				for key in pairs(land) do round[#round + 1] = { continent, key } end
			end
		end
	end
	local continent, parts, now = nil, {}, GetTime()
	while roundAt < #round and #parts < 18 do
		local item = round[roundAt + 1]
		if continent and item[1] ~= continent then break end
		roundAt = roundAt + 1
		local links = ns.db.trails[item[1]] and ns.db.trails[item[1]][item[2]]
		local walked = mine[item[1] .. ":" .. item[2]]
		if links and not (walked and now - walked < GUILD_DELAY) then
			local x = math.floor(item[2] / 100000 + 0.5)
			local y = item[2] - x * 100000
			local mask = 0
			for i, d in ipairs(DIRS) do
				if links[(x + d[1]) * 100000 + y + d[2]] then mask = mask + 2 ^ (i - 1) end
			end
			if mask > 0 then
				continent = item[1]
				parts[#parts + 1] = string.format("%d.%d", (x + 1000) * 2000 + y + 1000, mask)
			end
		end
	end
	if #parts > 0 then return "1;" .. continent .. ";" .. table.concat(parts, ",") end
end

-- One channel each time round. With Pack Rat installed it does this itself.
local function PassOn()
	if type(PackRatDB) == "table" then return end
	local channels = {}
	if IsInGuild and IsInGuild() then channels[#channels + 1] = "GUILD" end
	if IsInGroup and IsInGroup() then channels[#channels + 1] = (IsInRaid and IsInRaid()) and "RAID" or "PARTY" end
	channels[#channels + 1] = "YELL"
	-- Now and then a zeppelin tower's way up instead of ground.
	towerTurn = towerTurn % TOWER_EVERY + 1
	local text = towerTurn == 1 and ns.PassTower and ns.PassTower() or ns.PassTrails()
	if not text then return end
	turn = turn % #channels + 1
	pcall(C_ChatInfo.SendAddonMessage, PACK, text, channels[turn])
end

local function Share()
	if not ns.db.sharePaths or (IsInInstance and IsInInstance()) or InCombatLockdown()
		or (C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()) then return end
	PassOn()
	local text, now = ns.PackTrail(), GetTime()
	if text then
		pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "YELL")
		waiting[#waiting + 1] = { text = text, at = now }
		while #waiting > 30 do table.remove(waiting, 1) end
	end
	-- Guildmates hear it two minutes later, so nobody can use it to follow you.
	if waiting[1] and now - waiting[1].at >= GUILD_DELAY then
		local old = table.remove(waiting, 1)
		if IsInGuild and IsInGuild() then pcall(C_ChatInfo.SendAddonMessage, PREFIX, old.text, "GUILD") end
	end
end

ns.On("LOGIN", function()
	ns.BorrowTrails()
	ns.BorrowPayDirt()
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	C_ChatInfo.RegisterAddonMessagePrefix(PACK)
	local ear = CreateFrame("Frame")
	ear:RegisterEvent("CHAT_MSG_ADDON")
	ear:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
		if ns.IsSecret(prefix) or ns.IsSecret(text) or ns.IsSecret(sender) or (prefix ~= PREFIX and prefix ~= PACK) then return end
		local me = UnitName and UnitName("player")
		if (sender:match("^[^%-]+")) == me then return end
		if prefix == PACK then
			if channel == "GUILD" or channel == "PARTY" or channel == "RAID" or channel == "YELL" then
				if text:sub(1, 2) == "Z;" then ns.HearTower(text, sender) else ns.HearPack(text, sender) end
			end
		elseif channel == "YELL" or channel == "GUILD" then
			ns.HearTrail(text, sender)
		end
	end)
end)

function ns.Tread(who, continent, north, west)
	local was = last[who]
	local key = continent and Key(north, west)
	last[who] = key and { continent = continent, key = key, north = north, west = west } or nil
	if not was or not key or was.continent ~= continent or was.key == key then return end
	if (was.north - north) ^ 2 + (was.west - west) ^ 2 > STEP * STEP then return end
	Link(continent, was.key, key)
	-- only your own steps are passed on
	if who == "player" then
		mine[continent .. ":" .. was.key], mine[continent .. ":" .. key] = GetTime(), GetTime()
		if ns.db.sharePaths then Remember(continent, was.key, key) end
	end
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
		-- A long way round can be the only way past a mountain, so it beats a straight line. Only
		-- something absurd (by way of half the continent) is put aside.
		if path and length < Far(start, goal) * 6 + 600 then
			cached = {}
			for _, square in ipairs(path) do
				local n, w = Middle(square)
				cached[#cached + 1] = { continent, n, w }
			end
			-- Squares make a staircase; twice round each corner with its neighbours.
			for _ = 1, 2 do
				local before = cached[1]
				for i = 2, #cached - 1 do
					local here, after = cached[i], cached[i + 1]
					cached[i] = { continent, (before[2] + 2 * here[2] + after[2]) / 4, (before[3] + 2 * here[3] + after[3]) / 4 }
					before = here
				end
			end
		end
	end
	return cached or nil
end

-- For Ear Licker, to lead you to a customer or helper: the walked way, as { { north, west }, ... }
-- in yards, or nil. A fresh list, so nothing of ours can be changed by accident.
LongOverdueAPI = LongOverdueAPI or {}
function LongOverdueAPI.WalkPath(continent, north, west, toNorth, toWest)
	local list = {}
	for i, spot in ipairs(ns.WalkPath(continent, north, west, toNorth, toWest) or {}) do list[i] = { spot[2], spot[3] } end
	return #list > 1 and list or nil
end

local function Walker(unit)
	-- In combat the game hides some of these from add-ons, and a hidden value can't be compared.
	local speed = GetUnitSpeed and GetUnitSpeed(unit)
	if (UnitExists and not UnitExists(unit)) or (UnitOnTaxi and UnitOnTaxi(unit)) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit))
		-- standing still on a moving boat is not walking, and nor is walking about on its deck
		or ns.IsSecret(speed) or speed == 0 or (unit == "player" and ns.Riding and ns.Riding()) then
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

local ticker, wait, sharing = CreateFrame("Frame"), 0, SEND_EVERY
ticker:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.db or not ns.db.learn then return end
	wait = 1
	sharing = sharing - 1
	if sharing <= 0 then
		sharing = SEND_EVERY
		Share()
	end
	Walker("player")
	if IsInGroup and IsInGroup() then
		local raid = IsInRaid and IsInRaid()
		for i = 1, raid and 40 or 4 do
			local unit = (raid and "raid" or "party") .. i
			if not (raid and UnitIsUnit and UnitIsUnit(unit, "player")) then Walker(unit) end
		end
	end
end)
