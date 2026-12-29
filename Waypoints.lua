-- Waypoints.lua: /waypoint puts a spot of your own on the world map and minimap, and the arrow
-- and map path lead you there.
--
-- Pack Rat, the sister add-on, keeps waypoints too. Both share one slash entry (KEY below), and
-- whichever add-on's handler runs, the command goes to the same owner: Pack Rat when it offers
-- PackRat_Waypoints, otherwise Long Overdue. So there is one list and one set of pins.
local _, ns = ...

local KEY = "PACKRAT_WAYPOINT" -- shared with Pack Rat on purpose
local COMMAND = "/waypoint"
local ARRIVE, AWAY = 10, 25    -- yards: reached it, and far enough away to count as setting off
local MOST = 50
local list = {}                -- the waypoints, in the order added
local active                   -- the one the arrow was sent to
local nextId = 0

-- Pack Rat's waypoints, when it offers them. Then it owns them all.
local function PackRat()
	local api = PackRat_Waypoints
	if type(api) == "table" and (tonumber(api.version) or 0) >= 1
		and type(api.Command) == "function" and type(api.Add) == "function" then return api end
end

-- The waypoints Long Overdue draws: none while Pack Rat owns them.
function ns.WaypointLocs()
	if PackRat() then return {} end
	return list
end

local function Saved()
	ns.char.waypoints = type(ns.char.waypoints) == "table" and ns.char.waypoints or {}
	return ns.char.waypoints
end

-- A saved waypoint is { map, x, y, name } with x and y from 0 to 100, like book spots.
local function MakeLoc(rec)
	nextId = nextId + 1
	return { map = rec[1], x = rec[2], y = rec[3], name = rec[4] or "Waypoint", rec = rec, waypoint = true, id = nextId }
end

local function Index(loc)
	for i, item in ipairs(list) do
		if item == loc then return i end
	end
end

local function Describe(loc)
	return string.format("%s, %s %s", loc.name, ns.ZoneName(loc.map), ns.Coords(loc))
end

-- Zones by name ---------------------------------------------------------------
local zones
local function Zones()
	if zones then return zones end
	zones = {}
	local kids = C_Map.GetMapChildrenInfo and C_Map.GetMapChildrenInfo(947, nil, true)
	local ZONE, CONTINENT = Enum.UIMapType.Zone, Enum.UIMapType.Continent
	for _, info in ipairs(kids or {}) do
		-- zones (cities are zones too) and continents; not dungeons or small inside maps
		if info.mapID and info.name and (info.mapType == ZONE or info.mapType == CONTINENT) then
			local name = info.name:lower()
			if not zones[name] then zones[name] = info.mapID end
		end
	end
	return zones
end

local function FindZone(text)
	local want = strtrim(text):lower()
	if want == "" then return end
	local all = Zones()
	if all[want] then return all[want] end
	-- the start of a name is enough, if only one zone begins that way
	local found
	for name, mapID in pairs(all) do
		if name:sub(1, #want) == want then
			if found and found ~= mapID then return nil, "more than one zone starts with \"" .. strtrim(text) .. "\"" end
			found = mapID
		end
	end
	if not found then return nil, "I don't know a zone called \"" .. strtrim(text) .. "\"" end
	return found
end

-- "61.4 22.4", "61.4, 22.4", "Tirisfal Glades 61.4 22.4 Cage", "#1420 61.4 22.4 Cage"
-- Returns map, x, y, name, or nil and what's wrong.
local function Parse(text)
	local map, why
	local id, rest = text:match("^#(%d+)%s+(.*)$")
	if id then
		map = tonumber(id)
		if not C_Map.GetMapInfo(map) then return nil, "there's no map #" .. id end
		text = rest
	end
	local zone, x, y, name = text:match("^(.-)%s*(%d+%.?%d*)%s*[,%s]%s*(%d+%.?%d*)%s*(.*)$")
	x, y = tonumber(x), tonumber(y)
	if not x or not y then return nil, "type the spot as two numbers, like " .. COMMAND .. " 61.4 22.4" end
	if x > 100 or y > 100 then return nil, "map coordinates go from 0 to 100" end
	zone = strtrim(zone or "")
	if not map then
		if zone ~= "" then
			map, why = FindZone(zone)
			if not map then return nil, why end
		else
			map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
			if not map then return nil, "the game won't say which map you're on, so add the zone name" end
		end
	elseif zone ~= "" then
		name = strtrim(zone .. " " .. (name or ""))
	end
	name = strtrim(name or "")
	if name == "" then name = nil end
	return map, x, y, name
end

-- Keeping the list ----------------------------------------------------------
local function Remember(map, x, y, name)
	if #list >= MOST then return nil, "you have " .. MOST .. " waypoints already. " .. COMMAND .. " clear removes them" end
	local rec = { map, x, y, name }
	local loc = MakeLoc(rec)
	if not name then
		loc.name = "Waypoint " .. (#list + 1)
		rec[4] = loc.name
	end
	if not ns.WorldPos(loc) then return nil, "the game can't place that spot in the world" end
	local dist = ns.Distance(loc)
	loc.away = not dist or dist > AWAY
	table.insert(Saved(), rec)
	list[#list + 1] = loc
	return loc
end

-- Points the arrow and map path at a waypoint.
local function Go(loc, quiet)
	for _, item in ipairs(list) do item.rec.on = nil end
	active = loc
	loc.rec.on = true
	ns.Guide(loc)
	ns.navigating = loc
	if ns.db.gamePin then ns.SetGamePin(loc) end
	if not quiet then
		ns.Print("Guiding you to " .. Describe(loc) .. ".")
		local legs = ns.Journey and ns.Journey(loc)
		if legs then ns.Print(ns.Directions(legs)) end
		if not ns.db.navigator then ns.Print("The navigator is off, so only the map path shows the way. /overdue nav turns it on.") end
	end
	ns.Fire("UPDATE")
end

local function Forget(loc)
	local i = Index(loc)
	if i then table.remove(list, i) end
	local saved = Saved()
	for n, rec in ipairs(saved) do
		if rec == loc.rec then
			table.remove(saved, n)
			break
		end
	end
	if active == loc then
		active = nil
		if ns.navigating == loc then
			ns.Guide(nil)
			if ns.db.gamePin and not ns.tracked then ns.ClearGamePin() end
		end
	end
	ns.Fire("UPDATE")
end

local function ClearAll()
	local count = #list
	if active and ns.navigating == active then
		ns.Guide(nil)
		if ns.db.gamePin and not ns.tracked then ns.ClearGamePin() end
	end
	active = nil
	wipe(list)
	wipe(Saved())
	ns.Fire("UPDATE")
	return count
end

-- The next one to head for: the closest on this continent, or the newest.
local function Closest()
	local best, bestDist
	for _, loc in ipairs(list) do
		local dist = ns.Distance(loc)
		if dist and (not bestDist or dist < bestDist) then best, bestDist = loc, dist end
	end
	return best or list[#list]
end

function ns.GoWaypoint(loc) if Index(loc) then Go(loc) end end
function ns.RemoveWaypoint(loc)
	if not Index(loc) then return end
	Forget(loc)
	ns.Print("Removed " .. loc.name .. ".")
end

-- The command ---------------------------------------------------------------
local HELP = {
	COMMAND .. " 61.4 22.4  puts a waypoint on your current map",
	COMMAND .. " Tirisfal Glades 61.4 22.4 Cage  in another zone, with a name",
	COMMAND .. " #1420 61.4 22.4  by map number",
	COMMAND .. " list  shows your waypoints",
	COMMAND .. " go 2  points the arrow at waypoint 2",
	COMMAND .. " remove 2  removes waypoint 2",
	COMMAND .. " clear  removes them all",
}

local function Pick(rest)
	local n = tonumber(rest)
	local loc = n and list[n]
	if not loc then ns.Print(#list == 0 and "You have no waypoints." or ("Pick a number from 1 to " .. #list .. ". " .. COMMAND .. " list shows them.")) end
	return loc
end

local function Command(text)
	text = strtrim(text or "")
	local word, rest = text:match("^(%S*)%s*(.-)$")
	word = (word or ""):lower()
	if text == "" or word == "help" then
		for _, line in ipairs(HELP) do ns.Print(line) end
	elseif word == "list" then
		if #list == 0 then return ns.Print("You have no waypoints.") end
		for i, loc in ipairs(list) do
			local dist = ns.Distance(loc)
			ns.Print(string.format("%d. %s%s%s", i, Describe(loc), dist and string.format(", %d yards", dist) or "",
				(loc == active and ns.navigating == loc) and " (the arrow points here)" or ""))
		end
	elseif word == "clear" then
		local count = ClearAll()
		ns.Print(count == 1 and "Removed your waypoint." or string.format("Removed %d waypoints.", count))
	elseif word == "remove" or word == "delete" or word == "del" then
		local loc = Pick(rest)
		if loc then ns.RemoveWaypoint(loc) end
	elseif word == "go" then
		local loc = Pick(rest)
		if loc then Go(loc) end
	else
		local map, x, y, name = Parse(text)
		if not map then return ns.Print("Can't add that waypoint: " .. x .. ".") end
		local loc, why = Remember(map, x, y, name)
		if not loc then return ns.Print("Can't add that waypoint: " .. why .. ".") end
		Go(loc)
	end
end

-- Whoever owns waypoints gets the command: Pack Rat if it offers them, otherwise us.
function ns.WaypointCommand(text)
	local api = PackRat()
	if api then
		if not pcall(api.Command, text or "") then ns.Print("Pack Rat couldn't take that waypoint.") end
		return
	end
	Command(text)
end

-- For other add-ons. x and y go from 0 to 1, as in the game's own map functions. While Pack Rat
-- owns waypoints, every call goes on to PackRat_Waypoints.
LongOverdue_Waypoints = {
	version = 1,
	Add = function(map, x, y, title, from, quiet)
		local api = PackRat()
		if api then return api.Add(map, x, y, title, from, quiet) end
		map, x, y = tonumber(map), tonumber(x), tonumber(y)
		if not map or not x or not y or x < 0 or x > 1 or y < 0 or y > 1 or not C_Map.GetMapInfo(map) then return nil, "bad spot" end
		title = type(title) == "string" and title:sub(1, 60) or nil
		local loc, why = Remember(map, x * 100, y * 100, title)
		if not loc then return nil, why end
		if quiet then ns.Fire("UPDATE") else Go(loc) end
		return loc.id
	end,
	Remove = function(id)
		local api = PackRat()
		if api then return api.Remove and api.Remove(id) end
		for _, loc in ipairs(list) do
			if loc.id == id then
				Forget(loc)
				return true
			end
		end
		return false
	end,
	Clear = function()
		local api = PackRat()
		if api then return api.Clear and api.Clear() end
		return ClearAll()
	end,
	List = function()
		local api = PackRat()
		if api then return api.List and api.List() or {} end
		local out = {}
		for _, loc in ipairs(list) do
			out[#out + 1] = { id = loc.id, map = loc.map, x = loc.x / 100, y = loc.y / 100, title = loc.name }
		end
		return out
	end,
	Command = function(text) ns.WaypointCommand(text) end,
}

-- Start up ------------------------------------------------------------------
-- Another add-on's command that is also /waypoint, if there is one.
local function TakenBy()
	for key in pairs(SlashCmdList) do
		if key ~= KEY then
			for i = 1, 20 do
				local word = _G["SLASH_" .. key .. i]
				if type(word) == "string" and word:lower() == COMMAND then return key end
			end
		end
	end
end

-- Saved waypoints go over to Pack Rat once it owns them. Any it won't take stay here.
local function HandOver(api)
	local saved, kept, moved = Saved(), {}, 0
	for _, rec in ipairs(saved) do
		local ran, id = pcall(api.Add, rec[1], rec[2] / 100, rec[3] / 100, rec[4], "Long Overdue", true)
		if ran and id then moved = moved + 1 else kept[#kept + 1] = rec end
	end
	wipe(saved)
	for _, rec in ipairs(kept) do saved[#saved + 1] = rec end
	wipe(list)
	active = nil
	if moved > 0 then ns.Print(string.format("Moved %d waypoint%s over to Pack Rat.", moved, moved == 1 and "" or "s")) end
end

ns.On("LOGIN", function()
	local other = TakenBy()
	if other then
		if ns.db.wayClash ~= other then
			ns.db.wayClash = other
			ns.Print(COMMAND .. " belongs to another add-on, so type /overdue way instead, like /overdue way 61.4 22.4.")
		end
	else
		ns.db.wayClash = nil
		if not _G["SLASH_" .. KEY .. "1"] then _G["SLASH_" .. KEY .. "1"] = COMMAND end
		-- Pack Rat may have put its handler here already. Both send the command to the same owner.
		if not SlashCmdList[KEY] then SlashCmdList[KEY] = function(text) ns.WaypointCommand(text) end end
	end
	-- Pack Rat sets itself up at login too, so give it a moment.
	C_Timer.After(3, function()
		local api = PackRat()
		if api then
			if #Saved() > 0 then HandOver(api) end
			return
		end
		local back
		for _, rec in ipairs(Saved()) do
			if type(rec) == "table" and tonumber(rec[1]) and tonumber(rec[2]) and tonumber(rec[3]) then
				local loc = MakeLoc(rec)
				if ns.WorldPos(loc) then
					list[#list + 1] = loc
					if rec.on then back = loc end
				end
			end
		end
		-- After a reload the arrow carries on to the one it was pointing at.
		if back and not ns.navigating then Go(back, true) else ns.Fire("UPDATE") end
	end)
	C_Timer.NewTicker(0.5, function()
		if not active then return end
		-- You dismissed the arrow or picked something else: the waypoint stays, unguided.
		if ns.navigating ~= active then
			active.rec.on = nil
			active = nil
			return
		end
		local dist = ns.Distance(active)
		if not dist then return end
		if dist > AWAY then active.away = true end
		if dist <= ARRIVE and active.away then
			local done = active
			ns.Print("You reached " .. done.name .. ".")
			Forget(done)
			local after = Closest()
			if after then Go(after) end
		end
	end)
end)
