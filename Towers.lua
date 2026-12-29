-- Towers.lua: the zeppelin towers. A dock is a spot at the top of a tower, and the game only
-- tells add-ons where you are on the ground, not how high up. Heading straight for the dock
-- walks you into the foot of the tower and round in circles. So each tower knows its docks, and
-- the way up (from where you reach the tower to where you board) is learned the first time you
-- ride: what you walked just before the zeppelin left, or just after it landed.
-- Kept like a flight: { continent, north, west, north, west, ... }, the bottom first.
local _, ns = ...

-- Docks that share a tower, and which side of the top each zeppelin leaves from. The sides are
-- from the Warcraft Wiki travel guide to zeppelins and boats; they match the dock positions.
local TOWERS = {
	orgrimmar = { org_uc = "south side", org_gg = "north side" },
	undercity = { uc_org = "west side", uc_gg = "east side" },
	gromgol = { gg_org = "side over the water", gg_uc = "landward side" },
}
local NEAR_DOCK = 15   -- yards: closer than this to the dock's spot, the arrow can't help any more
local MARGIN = 15      -- yards added to the farthest dock to make the tower's reach (an estimate)
local ON_WAY = 16      -- yards from the learned way up that still count as being on it
local TOP = 6          -- yards from the end of the way up that count as being on top
local MOST_POINTS = 16 -- points kept for one way up, so it fits in one message
local SPACING = 6      -- yards between kept points

-- How far up the way you've got, per dock. It only moves forward, because a ramp that winds
-- round the tower passes over the same ground more than once.
local progress = {}
local towerOf = {} -- dock key -> { key, side, docks = { dock keys } }
for key, docks in pairs(TOWERS) do
	local tower = { key = key, docks = {} }
	for dock, side in pairs(docks) do
		tower.docks[#tower.docks + 1] = dock
		towerOf[dock] = { tower = tower, side = side }
	end
end

-- The dock's key in ns.DOCKS, from the dock itself.
local keyOf = setmetatable({}, { __mode = "k" })
local function DockKey(dock)
	if keyOf[dock] then return keyOf[dock] end
	for key, value in pairs(ns.DOCKS) do
		if value == dock then
			keyOf[dock] = key
			return key
		end
	end
end

-- Where the zeppelin from this dock goes. Every zeppelin line runs both ways between two docks.
local function Across(key)
	for _, line in ipairs(ns.LINES) do
		if line[1] == key then return line[2] end
		if line[2] == key and not line[5] then return line[1] end
	end
end

-- The name a way up is kept under, the same on every client: "Undercity>Grom'gol".
local function Name(key)
	local other = Across(key)
	return other and (ns.DOCKS[key].name .. ">" .. ns.DOCKS[other].name)
end
local byName = {} -- filled on first use
local function DockByName(name)
	if not next(byName) then
		for key in pairs(towerOf) do
			local found = Name(key)
			if found then byName[found] = key end
		end
	end
	return byName[name]
end

-- The middle of a tower and how far it reaches, worked out from its docks.
local function Shape(tower)
	if tower.continent then return tower.continent, tower.north, tower.west, tower.reach end
	local c, n, w, count = nil, 0, 0, 0
	for _, key in ipairs(tower.docks) do
		local dc, dn, dw = ns.WorldPos(ns.DOCKS[key])
		if not dc then return end
		c, n, w, count = dc, n + dn, w + dw, count + 1
	end
	n, w = n / count, w / count
	local reach = 0
	for _, key in ipairs(tower.docks) do
		local _, dn, dw = ns.WorldPos(ns.DOCKS[key])
		reach = math.max(reach, math.sqrt((dn - n) ^ 2 + (dw - w) ^ 2))
	end
	tower.continent, tower.north, tower.west, tower.reach = c, n, w, reach + MARGIN
	return c, n, w, tower.reach
end

local function Far(n1, w1, n2, w2) return math.sqrt((n1 - n2) ^ 2 + (w1 - w2) ^ 2) end

-- A way up is only taken if every point is near its dock.
local function Sane(key, track)
	if type(track) ~= "table" or #track < 7 or #track > 1 + MOST_POINTS * 2 or (#track - 1) % 2 ~= 0 then return end
	local dc, dn, dw = ns.WorldPos(ns.DOCKS[key])
	if not dc or track[1] ~= dc then return end
	for i = 2, #track, 2 do
		if type(track[i]) ~= "number" or type(track[i + 1]) ~= "number" or Far(track[i], track[i + 1], dn, dw) > 150 then return end
	end
	return true
end

-- The way up to a dock: yours first, then Pack Rat's, then one heard from another player.
local function Climb(key)
	local name = Name(key)
	if not name then return end
	local mine = ns.db and ns.db.towers and ns.db.towers[name]
	if Sane(key, mine) then return mine end
	local theirs = type(PackRatDB) == "table" and type(PackRatDB.towers) == "table" and PackRatDB.towers[name]
	if Sane(key, theirs) then return theirs end
	local heard = ns.db and ns.db.heardTowers and ns.db.heardTowers[name]
	if Sane(key, heard) then return heard end
end

-- At most MOST_POINTS spots, at least SPACING yards apart, keeping both ends.
local function Thin(spots)
	local kept = { spots[1] }
	for i = 2, #spots - 1 do
		local last = kept[#kept]
		if Far(spots[i][1], spots[i][2], last[1], last[2]) >= SPACING then kept[#kept + 1] = spots[i] end
	end
	kept[#kept + 1] = spots[#spots]
	while #kept > MOST_POINTS do
		local out = {}
		for i, spot in ipairs(kept) do
			if i == 1 or i == #kept or i % 2 == 0 then out[#out + 1] = spot end
		end
		kept = out
	end
	return kept
end

local function Keep(key, continent, spots, heard)
	if #spots < 3 or not ns.db.learn then return end
	local name = Name(key)
	if not name then return end
	local track = { continent }
	for _, spot in ipairs(Thin(spots)) do
		track[#track + 1] = math.floor(spot[1] + 0.5)
		track[#track + 1] = math.floor(spot[2] + 0.5)
	end
	if not Sane(key, track) then return end
	local place = heard and "heardTowers" or "towers"
	ns.db[place] = ns.db[place] or {}
	ns.db[place][name] = track
	ns.journeys = nil
	return true
end

-- Riding ------------------------------------------------------------------------
-- On a boat or zeppelin you move while the game says your own speed is nought. That is how a
-- ride is noticed: it starts the moment the ship pulls away, and ends when you walk off it.
local recent = {}       -- where you were lately: { time, continent, north, west }
local ride              -- { from = dock key, at = time } while you're on board
local landed            -- { key, continent, spots } while you walk down after landing
local still             -- where you stood still last, before the ride pulled away
local HISTORY = 120     -- seconds of walking kept, to find the way up when you board

local function NearestDock(continent, north, west, most)
	local best, bestDist
	for key, dock in pairs(ns.DOCKS) do
		local c, n, w = ns.WorldPos(dock)
		local dist = c == continent and Far(n, w, north, west)
		if dist and dist <= most and (not bestDist or dist < bestDist) then best, bestDist = key, dist end
	end
	return best
end

-- The way you walked up to where the ride began, if you came in from outside the tower.
local function LearnClimb(key, continent, north, west)
	local info = towerOf[key]
	if not info then return end
	local tc, tn, tw, reach = Shape(info.tower)
	if tc ~= continent then return end
	local spots, outside = { { north, west } }, false
	for i = #recent, 1, -1 do
		local r = recent[i]
		if r[2] ~= continent then break end
		if Far(r[3], r[4], tn, tw) > reach then
			outside = true
			break
		end
		table.insert(spots, 1, { r[3], r[4] })
	end
	-- Logged in on top, or the history ran out: how you reached the tower wasn't seen.
	if outside then Keep(key, continent, spots) end
end

function ns.Riding() return ride and true or false end

-- The dock you're riding to, if it is clear which one (a boat going round stops at several).
function ns.RidingTo()
	if not ride then return end
	local found
	for _, line in ipairs(ns.LINES) do
		local other = line[1] == ride.from and line[2] or line[2] == ride.from and not line[5] and line[1] or nil
		if other and found and other ~= found then return end
		found = other or found
	end
	return found and ns.DOCKS[found], ride.kind
end

local function Watch(now)
	local continent, north, west = ns.PlayerPos()
	local speed = GetUnitSpeed and GetUnitSpeed("player")
	if not continent or ns.IsSecret(speed) or ns.Flying() then
		ride, landed, still = nil, nil, nil
		return
	end
	local last = recent[#recent]
	local moved = last and (last[2] ~= continent or Far(last[3], last[4], north, west) > 1.5)
	if moved or not last then recent[#recent + 1] = { now, continent, north, west } end
	while recent[1] and now - recent[1][1] > HISTORY do table.remove(recent, 1) end

	if speed == 0 and not moved then
		still = { continent, north, west }
	elseif speed == 0 and moved and not ride and still then
		-- Standing still, yet carried along: the ship has left. Where you stood was the deck.
		local key = NearestDock(still[1], still[2], still[3], 40)
		if key then
			local kind
			for _, line in ipairs(ns.LINES) do
				if line[1] == key or line[2] == key then kind = line[3] end
			end
			ride = { from = key, at = now, kind = kind }
			landed = nil
			for dock in pairs(progress) do progress[dock] = nil end
			LearnClimb(key, still[1], still[2], still[3])
			ns.Fire("DEPARTED", key)
			ns.journeys = nil
		end
		still = nil
	elseif speed and speed > 0 then
		still = nil
		-- Walking again near a dock, a while after leaving: you've landed.
		if ride and now - ride.at > 20 then
			local key = NearestDock(continent, north, west, 60)
			local across = Across(ride.from)
			if across and key and key ~= across then
				local c, n, w = ns.WorldPos(ns.DOCKS[across])
				if c == continent and Far(n, w, north, west) <= 60 then key = across end
			end
			if key and key ~= ride.from then
				ride = nil
				ns.journeys = nil
				if towerOf[key] then landed = { key = key, continent = continent, spots = { { north, west } }, at = now } end
			end
		end
	end
	if ride and now - ride.at > 900 then ride = nil end

	-- Walking down after landing. Once you're off the tower, that was the way up, backwards.
	if landed and continent == landed.continent then
		local _, tn, tw, reach = Shape(towerOf[landed.key].tower)
		local spots = landed.spots
		local tail = spots[#spots]
		if Far(tail[1], tail[2], north, west) >= 1.5 then spots[#spots + 1] = { north, west } end
		if tn and Far(north, west, tn, tw) > reach then
			local up = {}
			for i = #spots - 1, 1, -1 do up[#up + 1] = spots[i] end
			Keep(landed.key, continent, up)
			landed = nil
		elseif now - landed.at > HISTORY then
			landed = nil
		end
	elseif landed then
		landed = nil
	end
end

local watcher, wait = CreateFrame("Frame"), 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.db then return end
	wait = 0.25
	Watch(GetTime())
end)

-- Guiding -------------------------------------------------------------------------

-- Where to join a way up from where you stand: the nearest point, or the lowest of the points
-- nearly as near, since a ramp can pass over the same ground twice and from the ground you're
-- at the bottom. Also says how far that point is.
local function Join(track, north, west)
	local count, nearest = (#track - 1) / 2, math.huge
	for i = 1, count do nearest = math.min(nearest, Far(north, west, track[i * 2], track[i * 2 + 1])) end
	for i = 1, count do
		if Far(north, west, track[i * 2], track[i * 2 + 1]) <= nearest + 4 then return i, nearest end
	end
end

-- What the arrow should do on the way to a zeppelin dock. Returns nil for any other dock, or
--   aim   { continent, north, west } to point at, or nil to show no arrow
--   line  what to tell you
function ns.TowerStep(dock)
	local key = DockKey(dock)
	local info = key and towerOf[key]
	if not info then return end
	local pc, pn, pw = ns.PlayerPos()
	local tc, tn, tw, reach = Shape(info.tower)
	if not pc or pc ~= tc then return end
	local to = ns.DOCKS[Across(key)]
	local toName = to and to.name or "?"
	local inside = Far(pn, pw, tn, tw) <= reach
	local track = Climb(key)
	if track then
		local count = (#track - 1) / 2
		local function Point(i) return track[i * 2], track[i * 2 + 1] end
		local function Gap(i) local n, w = Point(i) return Far(pn, pw, n, w) end
		if Far(pn, pw, tn, tw) > reach + 10 then progress[key] = nil end
		local at = progress[key]
		if at then
			-- The nearest of the next few points along the way. Too far from all of them: lost it.
			local best, bestDist = at, nil
			for i = at, math.min(count, at + 4) do
				if not bestDist or Gap(i) < bestDist then best, bestDist = i, Gap(i) end
			end
			at = bestDist <= ON_WAY and best or nil
		end
		if not at then
			if not inside then
				local fn, fw = Point(1)
				return { pc, fn, fw }, string.format("Take the zeppelin to %s from %s.", toName, dock.name)
			end
			-- Beside the tower: join the way where it's nearest, at the lowest point if it passes
			-- over the same ground twice, since from the ground you're at the bottom.
			local nearest
			at, nearest = Join(track, pn, pw)
			if nearest > ON_WAY then
				local n, w = Point(at)
				return { pc, n, w }, string.format("Go up the tower here for the zeppelin to %s.", toName)
			end
		end
		progress[key] = at
		if at >= count - 1 and Gap(count) <= TOP then
			return nil, string.format("Wait here for the zeppelin to %s.", toName)
		end
		local n, w = Point(math.min(count, at + 1))
		return { pc, n, w }, string.format("Keep going up. The zeppelin to %s is at the top.", toName)
	end
	-- The way up isn't known yet. Point at the right side of the tower until you're at it.
	local dc, dn, dw = ns.WorldPos(dock)
	if Far(pn, pw, dn, dw) > NEAR_DOCK then
		return { dc, dn, dw }, inside and string.format("Go up the tower. The zeppelin to %s leaves from the %s.", toName, info.side)
			or string.format("Take the zeppelin to %s from %s.", toName, dock.name)
	end
	return nil, string.format("Go up to the top. The zeppelin to %s leaves from the %s.", toName, info.side)
end

-- The points to walk from where you are to a dock, for the path on the map, as
-- { continent, north, west, climb = true }. climb means: go straight on, don't look for roads.
-- up false gives the way down from a dock you land at, ending where you leave the tower.
function ns.TowerPoints(dock, up)
	local key = DockKey(dock)
	local info = key and towerOf[key]
	if not info then return end
	local track = Climb(key)
	local out = {}
	if track then
		local first = 1
		if up and ns.AtTower(dock) then
			local pc, pn, pw = ns.PlayerPos()
			first = progress[key] or (pc == track[1] and Join(track, pn, pw)) or 1
		end
		local count = (#track - 1) / 2
		for i = first, count do
			out[#out + 1] = { track[1], track[i * 2], track[i * 2 + 1], climb = true }
		end
		if not up then
			local down = {}
			for i = #out, 1, -1 do down[#down + 1] = out[i] end
			out = down
			out[#out].climb = nil -- off the tower, find the road again
		end
	end
	return out
end

-- Whether you're standing at the tower of this dock (the map path then goes straight).
function ns.AtTower(dock)
	local key = DockKey(dock)
	local info = key and towerOf[key]
	if not info then return false end
	local pc, pn, pw = ns.PlayerPos()
	local tc, tn, tw, reach = Shape(info.tower)
	return pc ~= nil and pc == tc and Far(pn, pw, tn, tw) <= reach
end

-- Sharing ------------------------------------------------------------------------------
-- Ways up travel with Pack Rat's paths on the same channel:
--   "Z;<continent>;<From>><To>;north,west north,west ..."  bottom first, in yards.
local turn = 0
function ns.PassTower()
	local names = {}
	for name, track in pairs(ns.db.towers or {}) do
		local key = DockByName(name)
		if key and Sane(key, track) then names[#names + 1] = name end
	end
	if #names == 0 then return end
	table.sort(names)
	turn = turn % #names + 1
	local name = names[turn]
	local track = ns.db.towers[name]
	local parts = {}
	for i = 2, #track, 2 do parts[#parts + 1] = string.format("%d,%d", track[i], track[i + 1]) end
	local text = "Z;" .. track[1] .. ";" .. name .. ";" .. table.concat(parts, " ")
	if #text <= 255 then return text end
end

local heardAt = {}
function ns.HearTower(text, sender)
	if not ns.db.learn or not ns.db.sharePaths or #text > 255 then return end
	local continent, name, body = text:match("^Z;(%d+);([^;]+);([%d%-, ]+)$")
	continent = tonumber(continent)
	local key = name and DockByName(name)
	if not key or (continent ~= 0 and continent ~= 1) then return end
	-- Your own way up is never replaced by someone else's.
	if ns.db.towers and ns.db.towers[name] then return end
	local now = GetTime()
	if heardAt[sender] and now - heardAt[sender] < 10 then return end
	heardAt[sender] = now
	local spots = {}
	for n, w in body:gmatch("(%-?%d+),(%-?%d+)") do
		spots[#spots + 1] = { tonumber(n), tonumber(w) }
		if #spots > MOST_POINTS then return end
	end
	Keep(key, continent, spots, true)
end

-- For Pack Rat and anyone else who asks: every tower dock, its side and its way up if known.
-- Returns { ["Undercity>Grom'gol"] = { continent, north, west, side, reach, climb = track or nil } }.
function ns.TowerData()
	local out = {}
	for key, info in pairs(towerOf) do
		local name = Name(key)
		local c, n, w = ns.WorldPos(ns.DOCKS[key])
		local _, _, _, reach = Shape(info.tower)
		if name and c then out[name] = { c, n, w, side = info.side, reach = reach, climb = Climb(key) } end
	end
	return out
end

-- The same for other add-ons, as a global, since this add-on's own table is private.
function LongOverdue_TowerData() return ns.TowerData() end
