-- Timers.lua: when the next zeppelin, boat or tram leaves. The game doesn't say, so it is
-- learned: each departure you see is noted with the server's clock, and they repeat evenly.
-- The more departures noted, the closer the guess. Players share what they see.
local _, ns = ...

local SHORTEST, LONGEST = 150, 660 -- seconds a round can take
local SLACK = 8        -- how far a departure may be from the beat and still fit
local KEEP = 20        -- departures remembered per dock
local NEAR = 250       -- yards from a dock at which its timer shows
local TRAM_MAP = 369   -- the Deeprun Tram, where the game hides where you are
local CITY = { [1453] = "tram_sw", [1455] = "tram_if" }

-- The longest round that puts every departure on the beat of the last one.
local function Fit(times)
	local last, from, to = times[#times], nil, nil
	for step = LONGEST * 4, SHORTEST * 4, -1 do
		local round, fits = step / 4, true
		for i = 1, #times - 1 do
			local off = (last - times[i] + round / 2) % round - round / 2
			if math.abs(off) > SLACK then fits = false break end
		end
		if fits then
			from, to = from or round, round
		elseif from then
			break
		end
	end
	return from and (from + to) / 2
end

local cache = {}
-- round, the departure to count from, and whether it's trustworthy.
local function Guess(key)
	local times = ns.db.departs and ns.db.departs[key]
	if not times or not times[1] then return end
	local c = cache[key]
	if c and c.last == times[#times] and c.count == #times then return c.round, c.last, c.sure end
	local recent = {}
	for _, t in ipairs(times) do
		if times[#times] - t <= 86400 then recent[#recent + 1] = t end
	end
	local round
	while #recent >= 2 do
		round = Fit(recent)
		if round then break end
		table.remove(recent, 1) -- the beat moved, as it does when the server restarts
	end
	ns.db.rounds = ns.db.rounds or {}
	local sure = false
	if round and #recent >= 3 then
		ns.db.rounds[key], sure = round, true
	elseif ns.db.rounds[key] then
		round, sure = ns.db.rounds[key], true
	elseif round and recent[#recent] - recent[1] > 900 then
		round = nil -- two sightings far apart could mean anything
	end
	cache[key] = { last = times[#times], count = #times, round = round, sure = sure }
	return round, times[#times], sure
end

-- Seconds until the next departure, and whether that's trustworthy.
function ns.NextDeparture(key)
	local round, last, sure = Guess(key)
	if not round or GetServerTime() - last > 6 * 3600 then return end
	return round - (GetServerTime() - last) % round, sure
end

function ns.NoteDeparture(key, at)
	if not ns.db.learn then return end
	ns.db.departs = ns.db.departs or {}
	local times = ns.db.departs[key] or {}
	ns.db.departs[key] = times
	for _, t in ipairs(times) do
		if math.abs(t - at) < 60 then return end -- already noted
	end
	times[#times + 1] = at
	table.sort(times)
	while #times > KEEP do table.remove(times, 1) end
	cache[key] = nil
	return true
end

-- Sharing: "D;<dock>;<server time>", to those close by at once, and to the guild two minutes
-- later so nobody can use it to follow you.
local PREFIX = "LOTRAIL"
local function Known(key)
	return key == "tram_sw" or key == "tram_if" or ns.DOCKS[key] ~= nil
end
local function Send(text, channel)
	if not ns.db.sharePaths or InCombatLockdown() then return end
	pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel)
end
local function Saw(key)
	local now = GetServerTime()
	if not ns.NoteDeparture(key, now) then return end
	local text = "D;" .. key .. ";" .. now
	Send(text, "YELL")
	if IsInGuild and IsInGuild() then C_Timer.After(120, function() Send(text, "GUILD") end) end
end
ns.On("DEPARTED", Saw)

local heardAt = {}
function ns.HearDeparture(text, sender)
	if not ns.db.learn or not ns.db.sharePaths then return end
	local key, at = text:match("^D;([%a_]+);(%d+)$")
	at = tonumber(at)
	if not key or not Known(key) or at > GetServerTime() + 10 or GetServerTime() - at > 600 then return end
	if heardAt[sender] and GetTime() - heardAt[sender] < 10 then return end
	heardAt[sender] = GetTime()
	ns.NoteDeparture(key, at)
end

local ear = CreateFrame("Frame")
ear:RegisterEvent("CHAT_MSG_ADDON")
ear:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
	if ns.IsSecret(prefix) or ns.IsSecret(text) or ns.IsSecret(sender) or prefix ~= PREFIX or not ns.db then return end
	if (sender:match("^[^%-]+")) == (UnitName and UnitName("player")) then return end
	if channel == "YELL" or channel == "GUILD" then ns.HearDeparture(text, sender) end
end)

-- The docks near enough to show, closest first, two at most (a tower has two zeppelins).
local city
local function Docks()
	local instance = GetInstanceInfo and select(8, GetInstanceInfo())
	if instance == TRAM_MAP then return { { key = city or "tram_sw", kind = "tram" } } end
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	city = CITY[map] or city
	local continent, north, west = ns.PlayerPos()
	if not continent then return {} end
	local found, seen = {}, {}
	for _, line in ipairs(ns.LINES) do
		local a, b, kind, side, oneWay = line[1], line[2], line[3], line[4], line[5]
		if not side or side == ns.faction then
			for _, pair in ipairs(oneWay and { { a, b } } or { { a, b }, { b, a } }) do
				local key = pair[1]
				local c, n, w = ns.WorldPos(ns.DOCKS[key])
				local far = c == continent and math.sqrt((n - north) ^ 2 + (w - west) ^ 2)
				if far and far <= NEAR and not seen[key] then
					seen[key] = true
					found[#found + 1] = { key = key, kind = kind, far = far, to = ns.DOCKS[pair[2]].near or ns.DOCKS[pair[2]].name }
				end
			end
		end
	end
	table.sort(found, function(x, y) return x.far < y.far end)
	found[3], found[4] = nil, nil
	return found
end

function ns.TimerLines()
	if ns.Riding() or ns.Flying() then return {}, {} end
	local lines, docks = {}, Docks()
	for i, dock in ipairs(docks) do
		local what = dock.to and (dock.kind .. " to " .. dock.to) or dock.kind
		local left, sure = ns.NextDeparture(dock.key)
		if left then
			lines[i] = string.format("Next %s: %s%d:%02d", what, sure and "" or "about ", math.floor(left / 60), math.floor(left % 60))
		else
			lines[i] = "Next " .. what .. ": still learning"
		end
	end
	return lines, docks
end

-- One button a line, so each dock can be taught on its own.
local box, rows, shown = nil, {}, nil
local function Row(i)
	local row = CreateFrame("Button", nil, box)
	row:SetPoint("TOP", box, "TOP", 0, -15 * (i - 1))
	row.text = ns.S.Text(row, 12, ns.S.CREAM, "card", "CENTER", "OUTLINE")
	row.text:SetPoint("CENTER")
	row:RegisterForClicks("LeftButtonUp")
	-- For what can't be seen (the tram, or a ship you aren't on): click as it leaves.
	row:SetScript("OnClick", function()
		if shown[i] then Saw(shown[i].key) end
	end)
	row:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Long Overdue", 1, 0.82, 0)
		GameTooltip:AddLine("Click a line as that one leaves, to teach its timer.", 0.4, 0.9, 0.4, true)
		GameTooltip:AddLine("Drag to move.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ns.Movable(box, "timer", row)
	return row
end

-- On a platform, a big sign says where this one goes.
-- The game doesn't say how high up you are, so the stairs look like the platform from here:
-- the sign waits until you stop, as you do to wait for your ride.
local ON = 45 -- yards; the closest platform wins, so the two of a tower don't get mixed up
-- A zeppelin's two docks are some 50 to 60 yards apart with the tower between them, so a short
-- reach leaves out the hills around and the foot of the tower.
local ON_TOWER = 22
local WAIT, SHOWN = 1.5, 10 -- seconds standing before it comes up, and that it stays
local sign, stopped
local function Sign(lines, docks)
	if sign and sign.dragging then return end -- stays up while you hold it
	local speed = GetUnitSpeed and GetUnitSpeed("player")
	if not ns.IsSecret(speed) and (speed or 0) > 0 then stopped = nil else stopped = stopped or GetTime() end
	local dock = docks[1]
	local stood = stopped and GetTime() - stopped or 0
	if not dock or not dock.to or dock.far > (dock.kind == "zeppelin" and ON_TOWER or ON) or stood < WAIT or stood > WAIT + SHOWN then
		if sign then sign:Hide() end
		return
	end
	if not sign then
		sign = ns.S.Nine(CreateFrame("Frame", "LongOverduePlatform", UIParent), "paper")
		sign:SetFrameStrata("HIGH")
		sign:SetPoint("TOP", UIParent, "TOP", 0, -260)
		sign.name = ns.S.Text(sign, 20, ns.S.INK, "card", "CENTER")
		sign.name:SetPoint("TOP", 0, -14)
		sign.when = ns.S.Text(sign, 14, ns.S.INK, "card", "CENTER")
		sign.when:SetPoint("TOP", sign.name, "BOTTOM", 0, -6)
		ns.Movable(sign, "platform")
	end
	local title = dock.kind:sub(1, 1):upper() .. dock.kind:sub(2) .. " to " .. dock.to
	local left, sure = ns.NextDeparture(dock.key)
	local when = left and string.format("Leaves in %s%d:%02d", sure and "" or "about ", math.floor(left / 60), math.floor(left % 60))
		or "Departure time: still learning"
	sign.name:SetText(title)
	sign.when:SetText(when)
	sign:SetSize(math.ceil(math.max(sign.name:GetStringWidth() or 0, sign.when:GetStringWidth() or 0)) + 48, 70)
	sign:Show()
end

local function Update()
	local lines, docks = ns.TimerLines()
	shown = docks
	if box and box.dragging then return end
	Sign(lines, docks)
	if #lines == 0 then
		if box then box:Hide() end
		return
	end
	if not box then
		box = CreateFrame("Frame", "LongOverdueTimer", UIParent)
		box:SetPoint("TOP", Minimap, "BOTTOM", 0, -26) -- under where coordinates usually sit
		box:SetClampedToScreen(true) -- a minimap in the corner would push the words off
	end
	local widest = 0
	for i = 1, math.max(#lines, #rows) do
		rows[i] = rows[i] or Row(i)
		if lines[i] then
			rows[i].text:SetText(lines[i])
			local width = math.ceil(rows[i].text:GetStringWidth() or 0) + 8
			rows[i]:SetSize(width, 15)
			widest = math.max(widest, width)
			rows[i]:Show()
		else
			rows[i]:Hide()
		end
	end
	box:SetSize(math.max(widest, 1), 15 * #lines)
	box:Show()
end

local ticker, wait = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.char or not ns.LINES then return end
	wait = 0.3
	Update()
end)
