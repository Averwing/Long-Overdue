-- Navigator.lua: a 3D arrow that appears when you're near a book you need.
-- It also leads you along a route, or to any place you clicked.
local _, ns = ...
local S = ns.S

local CONTINENTS = { [0] = "the Eastern Kingdoms", [1] = "Kalimdor" }
local ARRIVED = 12 -- yards
local SIZE = 0.75 -- the arrow at 100% in the options
local CHEER, FADE = 2.5, 0.5 -- seconds the "Collected!" card stays, the last part fading out
local nav
local guide            -- a place you asked for
local target, mode     -- what it shows now, and why: "guide", "route" or "near"
local snoozed = {}     -- books you waved away, until you leave the area
local cheer, cheerEnds -- a book you just picked up
local wanted = false   -- whether the navigator would be on screen if nothing else were
local suggest, suggestEnds -- a book offered after a find; nothing leads there until you click
local pending          -- a suggestion to make once the "Collected!" card is gone
local OFFER = 60       -- seconds a suggestion stays up

-- Ear Licker Services has its own compass. While it's up ours stays off the screen; navigation
-- carries on underneath. Looked up each time, as that add-on may load later or not at all.
local function EarLickerUp()
	local finder = EarLickerFinder
	return finder and finder.IsShown and finder:IsShown() and true or false
end
local function Display()
	if nav then nav:SetShown(wanted and not EarLickerUp()) end
end

function ns.Guide(loc)
	guide = loc
	if loc and loc.book then snoozed[loc.book.id] = nil end
	if not loc and ns.navigating then
		ns.navigating = nil
		ns.Fire("UPDATE")
	end
	if nav then nav.think = 0 end
end

-- Picks what to point at.
local function Choose()
	if ns.Handed() then return end
	if guide and guide.book and ns.State(guide.book) ~= "missing" then guide = nil end
	if guide then return guide, "guide" end
	if ns.char.routeActive and ns.route[1] then return ns.route[1], "route" end
	local best, bestDist
	for _, book in ipairs(ns.books) do
		if ns.IsNeeded(book) then
			local closest
			for _, loc in ipairs(book.locs) do
				local dist = ns.Distance(loc)
				if dist and (not closest or dist < closest) then
					closest = dist
					-- Once it shows a book it holds on a little longer, so it doesn't flicker at the edge.
					local reach = ns.db.navRange * (target == loc and 1.15 or 1)
					if dist <= reach and not snoozed[book.id] and (not bestDist or dist < bestDist) then best, bestDist = loc, dist end
				end
			end
			if snoozed[book.id] and (not closest or closest > ns.db.navRange * 1.15) then snoozed[book.id] = nil end
		end
	end
	return best, best and "near"
end
ns.NavigatorTarget = Choose

-- The next book to offer: one in the zone you're in if there is one, else the closest.
function ns.Suggest()
	local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local best, bestScore
	for _, book in ipairs(ns.books) do
		if ns.IsNeeded(book) and book.status ~= "unconfirmed" and (not ns.db.routeByLevel or book.level <= UnitLevel("player")) then
			local loc, dist = ns.NearestLoc(book)
			local score = (loc.map == here and 0 or dist and 1e6 or 2e6) + (dist or book.level)
			if not bestScore or score < bestScore then best, bestScore = loc, score end
		end
	end
	return best
end

-- Waves off every book in reach, so the next one over doesn't pop straight up.
local function WaveOff()
	for _, book in ipairs(ns.books) do
		for _, loc in ipairs(book.locs) do
			local dist = ns.Distance(loc)
			if dist and dist <= ns.db.navRange * 1.15 then snoozed[book.id] = true end
		end
	end
end

local function Accept()
	local loc = suggest
	suggest = nil
	if loc then
		snoozed[loc.book.id] = nil
		ns.SetWaypoint(loc)
	end
end

-- Cancels navigation altogether: the arrow, the route and the path on the map.
local function Dismiss()
	if cheer then
		-- Only the "Collected!" card was showing. Leave the next book or route alone.
		cheer = nil
	elseif mode == "suggest" then
		suggest = nil
	else
		if mode == "route" then ns.ToggleRoute(false) end
		guide, ns.navigating = nil, nil
		if ns.tracked then ns.StopTracking() else ns.ClearGamePin() end
		WaveOff()
		ns.Fire("UPDATE")
	end
	nav.think = 0
	GameTooltip:Hide()
end

local function Build()
	nav = CreateFrame("Frame", "LongOverdueNavigator", UIParent)
	nav:SetSize(320, 196)
	nav:SetFrameStrata("MEDIUM")
	nav:SetClampedToScreen(true)
	nav:SetMovable(true)
	local pos = ns.db.navPos or { "TOP", "TOP", 0, -70 }
	nav:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])

	-- Only the arrow itself takes the mouse, so the text never blocks a click on the world.
	local grip = CreateFrame("Button", nil, nav)
	grip:SetSize(130, 98)
	grip:SetPoint("TOP", 0, -4)
	grip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	grip:RegisterForDrag("LeftButton")
	grip:SetScript("OnDragStart", function() nav:StartMoving() end)
	grip:SetScript("OnDragStop", function()
		nav:StopMovingOrSizing()
		local point, _, relative, x, y = nav:GetPoint()
		ns.db.navPos = { point, relative, x, y }
	end)
	grip:SetScript("OnClick", function(_, which)
		if which == "RightButton" then Dismiss() elseif mode == "suggest" then Accept() end
	end)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if target and target.book then
			ns.FillTooltip(GameTooltip, target.book, target, "Drag to move. Click the X to cancel.")
		else
			GameTooltip:SetText("Long Overdue", 1, 0.82, 0)
			GameTooltip:AddLine("Drag to move. Click the X to cancel.", 0.4, 0.9, 0.4, true)
			GameTooltip:Show()
		end
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

	nav.ring = S.Put(nav, "ring", 124, 99, "BACKGROUND")
	nav.ring:SetPoint("CENTER", nav, "TOP", 0, -50)
	nav.arrow = nav:CreateTexture(nil, "ARTWORK")
	nav.arrow:SetSize(116, 116)
	nav.arrow:SetPoint("CENTER", nav, "TOP", 0, -48)
	nav.mascot = nav:CreateTexture(nil, "OVERLAY")

	local banner = S.Nine(CreateFrame("Frame", nil, nav), "banner")
	banner:SetPoint("TOP", nav, "TOP", 0, -104)
	banner:SetSize(250, 46)
	nav.banner = banner
	-- A plain red X sitting on the right end of the green bar.
	nav.close = CreateFrame("Button", nil, banner, "UIPanelCloseButton")
	nav.close:SetSize(28, 28)
	nav.close:SetPoint("CENTER", banner, "TOPRIGHT", -12, -1)
	nav.close:SetScript("OnClick", Dismiss)
	nav.name = S.Text(banner, 16, S.GOLD, "head", "CENTER")
	nav.name:SetPoint("TOP", 0, -7)
	nav.name:SetWordWrap(false)
	nav.info = S.Text(banner, 13, S.CREAM, "card", "CENTER")
	nav.info:SetPoint("TOPLEFT", 10, -27)
	nav.info:SetPoint("RIGHT", -10, 0)
	nav.info:SetWordWrap(false)
	nav.line = S.Text(nav, 13, S.CREAM, "card", "CENTER", "OUTLINE")
	nav.line:SetPoint("TOP", banner, "BOTTOM", 0, -4)
	nav.line:SetWidth(300)

	nav.think = 0
	nav.clock = 0
end

local function SetTitle(text)
	if nav.title == text then return end
	nav.title = text
	nav.name:SetText(text)
	-- The banner grows with long titles.
	nav.banner:SetWidth(math.max(250, math.min(420, nav.name:GetStringWidth() + 36)))
end

-- big: the mascot takes the arrow's place and hops on the spot.
local function ShowMascot(book, big)
	local _, _, index = ns.Mascot(book)
	if nav.mascotIndex ~= index then
		nav.mascotIndex = index
		S.Mascot(nav.mascot, index)
	end
	nav.mascot:ClearAllPoints()
	if big then
		nav.mascot:SetSize(96, 96)
		nav.mascot:SetPoint("BOTTOM", nav, "TOP", 0, -102 + math.abs(math.sin(nav.clock * 4)) * 10)
	else
		nav.mascot:SetSize(56, 56)
		nav.mascot:SetPoint("BOTTOM", nav.banner, "TOPLEFT", 14, -10)
	end
	nav.arrow:SetShown(not big)
end

-- Green when you face it, amber to the side, red behind you.
function ns.ArrowColor(angle)
	local off = math.abs((angle + math.pi) % (2 * math.pi) - math.pi)
	if off < 0.45 then return 0.35, 0.95, 0.5 end
	if off < 1.75 then return 1, 0.76, 0.25 end
	return 1, 0.36, 0.28
end
local function NearLine(dist)
	if dist > 150 then return "There's a book you need around here!" end
	if dist > 60 then return "Getting warmer..." end
	return "So close! Keep going."
end

local function Paint()
	nav:SetAlpha(cheer and math.max(0, math.min(1, (cheerEnds - GetTime()) / FADE)) or 1)
	if cheer then
		local turned, held = ns.Counts()
		ShowMascot(cheer, true)
		SetTitle(ns.BookName(cheer))
		nav.info:SetText("Collected!")
		nav.line:SetText(string.format("%s joins your library. That's %d so far.", (ns.Mascot(cheer)), turned + held))
		return
	end
	local book = target.book
	if mode == "suggest" then
		ShowMascot(book, true)
		SetTitle(ns.BookName(book))
		local dist = ns.Distance(target)
		nav.info:SetText(dist and string.format("%d yards  -  %s", dist, ns.ZoneName(target.map)) or ns.ZoneName(target.map))
		nav.line:SetText("Want this one next? Click me. X for no.")
		return
	end
	local pc, pn, pw = ns.PlayerPos()
	local c, n, w = ns.WorldPos(target)
	SetTitle(book and ns.BookName(book) or target.name)
	local landing = ns.FlyingTo()
	if landing then
		ShowMascot(book, true)
		nav.info:SetText("Flying to " .. landing.name)
		nav.line:SetText("Sit back. I'll pick up when you land.")
		return
	end
	local riding, rideKind = ns.RidingTo()
	if ns.Riding() then
		ShowMascot(book, true)
		nav.info:SetText(riding and string.format("On the %s to %s", rideKind or "ship", riding.name) or "On board")
		nav.line:SetText("Enjoy the ride. I'll pick up when you land.")
		return
	end
	-- Too far to walk: lead the way to the dock first.
	local leg = pc and nav.legs and nav.legs[1]
	if leg then
		local dc, dn, dw = ns.WorldPos(leg.dock)
		if dc == pc then
			local far = math.sqrt((dn - pn) ^ 2 + (dw - pw) ^ 2)
			local Kind = leg.kind == "boat" and "Boat" or leg.kind == "flight" and "Flight" or "Zeppelin"
			nav.info:SetText(string.format("%s to %s  -  %d yards", Kind, leg.to.name, far))
			nav.banner:SetWidth(math.max(250, math.min(420, math.max(nav.name:GetStringWidth(), nav.info:GetStringWidth()) + 36)))
			nav.title = nil
			local facing = GetPlayerFacing()
			-- A zeppelin leaves from the top of a tower: lead to the tower and up it.
			local aim, words = nil, nil
			if leg.kind == "zeppelin" then aim, words = ns.TowerStep(leg.dock) end
			if words then
				if not aim or ns.IsSecret(facing) or not facing then
					ShowMascot(book, true)
					nav.line:SetText(words)
					return
				end
				local angle = math.atan2(aim[3] - pw, aim[2] - pn) - facing
				ShowMascot(book, false)
				S.Arrow(nav.arrow, angle)
				nav.arrow:SetVertexColor(ns.ArrowColor(angle))
				nav.line:SetText(words)
				return
			end
			if far <= 40 or ns.IsSecret(facing) or not facing then
				ShowMascot(book, true)
				nav.line:SetText(leg.kind == "flight" and ("Fly to " .. leg.to.name .. " from here.")
					or string.format("Board the %s to %s here.", leg.kind, leg.to.name))
				return
			end
			local angle = math.atan2(dw - pw, dn - pn) - facing
			ShowMascot(book, false)
			S.Arrow(nav.arrow, angle)
			nav.arrow:SetVertexColor(ns.ArrowColor(angle))
			nav.line:SetText(leg.kind == "flight" and ("Fly from " .. leg.dock.name .. ".")
				or string.format("Take the %s from %s.", leg.kind, leg.dock.name))
			return
		end
	end
	if not pc or pc ~= c then
		ShowMascot(book, true)
		nav.info:SetText(ns.ZoneName(target.map) .. " " .. ns.Coords(target))
		nav.line:SetText(c and CONTINENTS[c] and pc and ("Travel to " .. CONTINENTS[c] .. ".") or "I can't see the way from in here.")
		return
	end
	local dist = math.sqrt((n - pn) ^ 2 + (w - pw) ^ 2)
	nav.info:SetText(string.format("%d yards  -  %s", dist, ns.ZoneName(target.map)))
	if dist <= ARRIVED then
		ShowMascot(book, true)
		nav.line:SetText(book and book.hint or target.pin and "You're at your pin." or target.waypoint and "You're there." or "Hand in the books you are carrying here.")
		return
	end
	local facing = GetPlayerFacing()
	if ns.IsSecret(facing) or not facing then
		ShowMascot(book, true)
		nav.line:SetText("")
		return
	end
	local angle = math.atan2(w - pw, n - pn) - facing
	ShowMascot(book, false)
	S.Arrow(nav.arrow, angle)
	nav.arrow:SetVertexColor(ns.ArrowColor(angle))
	nav.line:SetText(mode == "near" and NearLine(dist) or mode == "route" and (#ns.route .. " stops left") or "")
end

local function Think()
	local was = target
	target, mode = Choose()
	if cheer and GetTime() > cheerEnds then cheer = nil end
	if pending and not cheer then
		pending = false
		WaveOff()
		suggest, suggestEnds = ns.Suggest(), GetTime() + OFFER
		target, mode = Choose()
	end
	if suggest and (target or GetTime() > suggestEnds or ns.State(suggest.book) ~= "missing") then suggest = nil end
	if suggest and not cheer and not pending then target, mode = suggest, "suggest" end
	nav.legs = target and mode ~= "suggest" and ns.Journey(target) or nil
	local show = ns.db.navigator and (target or cheer) and not (ns.db.navCombat and InCombatLockdown()) and true or false
	if show and mode == "near" and target ~= was and not cheer and ns.db.navSound then
		PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
	end
	-- A librarian has done their job once you're standing in front of them.
	-- (A waypoint clears itself when you reach it; see Waypoints.lua.)
	if mode == "guide" and not target.book and not target.waypoint and (ns.Distance(target) or 99) < 5 then ns.Guide(nil) end
	nav:SetScale(ns.db.navScale / 100 * SIZE)
	-- Sit beside Pack Rat's arrow while it is up, unless you've put ours somewhere yourself.
	local aside = not ns.db.navPos and ns.PackRatGuiding() and 320 or 0
	if not ns.db.navPos and aside ~= (nav.aside or 0) then
		nav.aside = aside
		nav:ClearAllPoints()
		nav:SetPoint("TOP", UIParent, "TOP", aside, -70)
	end
	wanted = show
	Display()
end

ns.On("FOUND", function(book)
	cheer, cheerEnds = book, GetTime() + CHEER
	suggest = nil
	-- Finding the book you were led to ends the trip: the next one is only offered.
	-- A book picked up on the way somewhere else changes nothing.
	if not (target and mode ~= "suggest" and target.book ~= book) then
		pending = true
		if ns.navigating and ns.navigating.book == book then
			ns.navigating = nil
			ns.ClearGamePin()
		end
		if guide and guide.book == book then guide = nil end
		if ns.char.routeActive then ns.ToggleRoute(false) end
		WaveOff()
	end
	if nav then nav.think = 0 end
end)
ns.On("LOGIN", function()
	Build()
	nav:Hide()
	-- Its own ticker: a few times a second is enough.
	C_Timer.NewTicker(0.25, Display)
	-- A separate driver, because a hidden frame gets no updates.
	local wait = 0
	CreateFrame("Frame"):SetScript("OnUpdate", function(_, elapsed)
		wait = wait - elapsed
		nav.clock = nav.clock + elapsed
		nav.think = nav.think - elapsed
		if wait > 0 then return end
		wait = 0.03
		if nav.think <= 0 or (cheer and GetTime() > cheerEnds) then
			nav.think = 0.4
			Think()
		end
		if nav:IsShown() and (target or cheer) then Paint() end
	end)
end)
ns.On("UPDATE", function() if nav then nav.think = 0 end end)
