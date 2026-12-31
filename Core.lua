local ADDON, ns = ...

local GetItemCount = C_Item.GetItemCount
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Book_09"

ns.version = C_AddOns.GetAddOnMetadata(ADDON, "Version") or "?"
ns.turned, ns.bags = {}, {}
ns.byItem, ns.byQuest = {}, {}
for index, book in ipairs(ns.books) do
	book.index = index
	ns.byItem[book.id] = book
	ns.byQuest[book.quest] = book
	for _, loc in ipairs(book.locs) do
		loc.map, loc.x, loc.y, loc.book = loc[1], loc[2], loc[3], book
	end
	book.map = book.locs[1].map
end

local DB_DEFAULTS = {
	mapPins = true, continentPins = true, minimapPins = true, groupPins = true, groupSync = true,
	mapSize = 24, minimapSize = 18, useTomTom = true, routeByLevel = true,
	minimapButton = true, minimapAngle = 215, professionsButton = true,
	mascotPins = true, navigator = true, navRange = 300, navScale = 100, navSound = true, navCombat = true, gamePin = false, itemTooltip = true,
	learn = true, sharePaths = true, followPins = true, useSPF = true, talkOverChat = true, minimapPath = true, talk = true, talkBubble = true, talkVoice = true, talkShelf = true,
	characters = {},
}
local CHAR_DEFAULTS = { marked = {}, favorites = {}, bank = {}, found = {}, handed = {}, collapsed = {}, filters = {}, skipped = {}, refused = {}, waypoints = {} }

local function ApplyDefaults(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then target[key] = {} end
		elseif type(target[key]) ~= type(value) then
			target[key] = value
		end
	end
	return target
end

-- Small message bus ---------------------------------------------------------
local listeners = {}
function ns.On(message, func)
	listeners[message] = listeners[message] or {}
	table.insert(listeners[message], func)
end
function ns.Fire(message, ...)
	for _, func in ipairs(listeners[message] or {}) do func(...) end
end

function ns.Print(text)
	print("|cffe0b050Long Overdue:|r " .. text)
end

function ns.IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end

-- Book details --------------------------------------------------------------
function ns.BookName(book)
	return C_Item.GetItemNameByID(book.id) or book.name
end
function ns.BookIcon(book)
	return C_Item.GetItemIconByID(book.id) or FALLBACK_ICON
end
function ns.ZoneName(mapID)
	local info = C_Map.GetMapInfo(mapID)
	return info and info.name or ("Map " .. mapID)
end
function ns.Coords(loc)
	return string.format("%.1f, %.1f", loc.x, loc.y)
end

-- "turned" | "bag" | "bank" | "marked" | "missing"
function ns.State(book)
	if ns.turned[book.quest] then return "turned" end
	if ns.bags[book.id] then return "bag" end
	if ns.char.bank[book.id] then return "bank" end
	if ns.char.marked[book.id] then return "marked" end
	return "missing"
end
ns.STATE_TEXT = {
	turned = "|cff40d040Turned in|r", bag = "|cffffd040In your bags|r", bank = "|cff60b0ffIn your bank|r",
	marked = "|cffb0b0b0Marked as collected|r", missing = "|cffff6060Missing|r",
}
-- A book this character can use: right faction and obtainable.
function ns.IsUsable(book, faction)
	return book.status ~= "unavailable" and (not book.faction or book.faction == (faction or ns.faction))
end
-- Who takes this book, for this character.
function ns.TakenBy(book)
	local list = ns.librarians[ns.faction]
	return list and list[book.senior and 2 or 1]
end
-- The right librarian didn't offer to take it (see Desk.lua).
function ns.IsRefused(book)
	return ns.char.refused[book.quest] and true or false
end
-- In your bags and worth taking to a librarian.
function ns.ToHandIn(book)
	return ns.State(book) == "bag" and not ns.IsRefused(book)
end
function ns.IsNeeded(book)
	return ns.IsUsable(book) and ns.State(book) == "missing" and not ns.IsRefused(book)
end
function ns.Counts()
	local turned, held, usable = 0, 0, 0
	for _, book in ipairs(ns.books) do
		local state = ns.State(book)
		if state == "turned" then
			turned = turned + 1
		elseif state ~= "missing" then
			held = held + 1
		end
		if ns.IsUsable(book) and not book.status then usable = usable + 1 end
	end
	return turned, held, usable
end
-- The librarian to visit: whoever takes the books currently carried.
function ns.Librarian()
	local list = ns.librarians[ns.faction]
	if not list then return end
	local senior
	for _, book in ipairs(ns.books) do
		if ns.ToHandIn(book) then
			if not book.senior then return list[1] end
			senior = true
		end
	end
	return senior and list[2] or list[1]
end
function ns.IsCarrying()
	for _, book in ipairs(ns.books) do
		if ns.ToHandIn(book) then return true end
	end
	return false
end

-- World positions -----------------------------------------------------------
-- World coordinates run north (first value) and west (second value), in yards.
function ns.WorldPos(loc)
	if not loc.north then
		local continent, pos = C_Map.GetWorldPosFromMapPos(loc.map, CreateVector2D(loc.x / 100, loc.y / 100))
		if not continent or not pos then return end
		loc.north, loc.west = pos:GetXY()
		loc.continent = continent
	end
	return loc.continent, loc.north, loc.west
end
-- OpenMap shows the whole world around the zone you're viewing, past the edges of its map.
function ns.Stitched()
	return OpenMapAPI and OpenMapAPI.CanvasFromWorldPos and OpenMapAPI.IsStitched() or false
end

function ns.PlayerPos()
	local north, west, _, continent = UnitPosition("player")
	if ns.IsSecret(north) or not north or not west then return end
	return continent, north, west
end
function ns.Distance(loc)
	local pc, pn, pw = ns.PlayerPos()
	local c, n, w = ns.WorldPos(loc)
	if not pc or not c or pc ~= c then return end
	return math.sqrt((n - pn) ^ 2 + (w - pw) ^ 2)
end
function ns.NearestLoc(book)
	local best, bestDist
	for _, loc in ipairs(book.locs) do
		local dist = not loc.alt and ns.Distance(loc)
		if dist and (not bestDist or dist < bestDist) then best, bestDist = loc, dist end
	end
	return best or book.locs[1], bestDist
end

-- Pack Rat, the sister add-on, has its own arrow and map path. While they're up, make room.
function ns.PackRatGuiding()
	local panel = PackRatGuide
	return panel and panel.IsShown and panel:IsShown() and true or false
end

-- Other add-ons that guide you somewhere. With one of these, map pins are left to them.
local GUIDES = { "PackRat", "ShortestPathForever", "OpenXP_Nav", "TomTom", "ZygorGuidesViewer", "ZygorGuidesViewerClassic",
	"RXPGuides", "WaypointUI", "MapPinEnhanced", "AzerothPilotReloaded" }
function ns.OtherGuide()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	for _, name in ipairs(GUIDES) do
		if loaded and loaded(name) then return name end
	end
end
-- Whether the arrow follows the pin you put on the map.
function ns.PinNav() return ns.db.followPins and not ns.OtherGuide() end

-- The game has one map pin for everyone. ns.pinSet is true while the one there is ours.
function ns.SetGamePin(loc)
	if not (C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(loc.map)) then return false end
	-- leave another add-on's pin where it is
	if ns.OtherGuide() and not ns.pinSet and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then return false end
	ns.settingPin = true
	pcall(function()
		C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(loc.map, loc.x / 100, loc.y / 100))
		C_SuperTrack.SetSuperTrackedUserWaypoint(true)
	end)
	ns.settingPin, ns.pinSet = nil, true
	return true
end
function ns.ClearGamePin()
	if not (ns.pinSet and C_Map.ClearUserWaypoint) then return end
	ns.settingPin = true
	pcall(C_Map.ClearUserWaypoint)
	ns.settingPin, ns.pinSet = nil, nil
end

-- True when the call came from some other add-on's code, not from you clicking the map.
local function FromAddOn(stack)
	for name in tostring(stack or ""):gmatch("AddOns[/\\]([^/\\]+)") do
		if name ~= "LongOverdue" and not name:find("^Blizzard_") then return true end
	end
	return false
end

local function DropPin()
	if ns.navigating and ns.navigating.pin then ns.Guide(nil) end
end

local function PinPlaced(point)
	if ns.settingPin then return end
	ns.pinSet = nil
	if FromAddOn(debugstack and debugstack()) or not ns.PinNav() then return DropPin() end
	local at = point and point.position
	if not at or not point.uiMapID then return end
	local x, y = at:GetXY()
	local loc = { map = point.uiMapID, x = x * 100, y = y * 100, name = "Your map pin", pin = true }
	if not ns.WorldPos(loc) then return end
	ns.navigating = loc
	ns.Guide(loc)
	local legs = ns.Journey and ns.Journey(loc)
	if legs then ns.Print(ns.Directions(legs)) end
	ns.Fire("UPDATE")
end

ns.On("LOGIN", function()
	if not (hooksecurefunc and C_Map.SetUserWaypoint) then return end
	hooksecurefunc(C_Map, "SetUserWaypoint", PinPlaced)
	if C_Map.ClearUserWaypoint then
		hooksecurefunc(C_Map, "ClearUserWaypoint", function()
			if ns.settingPin then return end
			ns.pinSet = nil
			DropPin()
		end)
	end
end)

-- Shortest Path Forever knows the ground itself. When you pick a place and it is installed, it does
-- the guiding through its public API, and our arrow and map path stay out of the way.
local OWNER = "LongOverdue"
local function SPF()
	local api = ShortestPathForever and ShortestPathForever.API
	if api and api.version == 1 and api.Navigate and api.CurrentStop and api.Cancel then return api end
end

-- Stops the journey we asked for. One you planned yourself is left alone.
function ns.TakeBack()
	local api = ns.handed and SPF()
	ns.handed = nil
	if api then pcall(api.Cancel, OWNER) end
end

function ns.HandOff(loc, title)
	local api = ns.db.useSPF and SPF()
	if api then
		local ran, started = pcall(api.Navigate, OWNER, loc.map, loc.x / 100, loc.y / 100, title)
		if ran and started then
			ns.handed = loc
			return true
		end
	end
	-- It said no (in combat, or switched off there), so we guide, and our old journey goes.
	ns.TakeBack()
	return false
end

-- True while Shortest Path Forever is on the journey we gave it.
function ns.Handed()
	local loc, api = ns.handed, SPF()
	if not loc or not api then return false end
	local ran, stop = pcall(api.CurrentStop, OWNER)
	if ran and stop then return true end
	ns.handed = nil
	-- Cancelled or swapped for another trip over there: don't carry on with it here.
	local ended, why = false, nil
	if api.Ended then ended, why = pcall(api.Ended, OWNER) end
	if ended and why and why ~= "arrived" then
		if ns.tracked == loc then ns.StopTracking() end
		if ns.navigating == loc then ns.Guide(nil) end
	end
	return false
end

-- Navigation ----------------------------------------------------------------
-- Points the navigator at a place. Also uses TomTom or the game's own pin when that is switched on.
function ns.SetWaypoint(loc, title)
	title = title or (loc.book and ns.BookName(loc.book)) or loc.name
	if ns.db.useTomTom and TomTom and TomTom.AddWaypoint then
		TomTom:AddWaypoint(loc.map, loc.x / 100, loc.y / 100, { title = title, from = "Long Overdue", persistent = false })
	elseif ns.PinNav() or ns.db.gamePin or not ns.db.navigator then
		ns.SetGamePin(loc)
	end
	if ns.db.navigator then ns.Guide(loc) end
	ns.Print(string.format("Guiding you to %s, %s %s", title, ns.ZoneName(loc.map), ns.Coords(loc)))
	local legs = ns.Journey and ns.Journey(loc)
	local handed = not (ns.db.useTomTom and TomTom) and ns.HandOff(loc, title)
	if handed then
		ns.Print("Shortest Path Forever will take you there.")
	elseif legs then
		ns.Print(ns.Directions(legs))
	end
	if not handed and ns.char and not ns.char.taxi then ns.Print("Flights assume you have every flight path. Open any flight master once and I'll use only yours.") end
	ns.navigating = loc
	ns.Fire("UPDATE")
end
function ns.ShowOnMap(loc, map)
	map = map or loc.map
	if InCombatLockdown() then
		ns.Print("The map can't be opened from here during combat.")
		return
	end
	if C_Map.OpenWorldMap then C_Map.OpenWorldMap(map) else OpenWorldMap(map) end
	ns.Fire("PING", loc)
end

-- Navigate from a button: start guiding and open the map that shows the way. Your zone when the
-- spot is in it, otherwise the continent, or the world for a spot across the sea.
function ns.NavigateTo(loc)
	ns.SetWaypoint(loc)
	ns.ShowWay(loc)
end

function ns.ShowWay(loc)
	local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local mine, theirs = ns.PlayerPos(), (ns.WorldPos(loc))
	local map = loc.map
	if here ~= loc.map and mine and theirs then
		map = mine ~= theirs and 947 or mine == 1 and 1414 or mine == 0 and 1415 or loc.map
	end
	ns.ShowOnMap(loc, map)
end

function ns.ToggleMark(book)
	local state = ns.State(book)
	if state == "missing" then
		ns.char.marked[book.id] = true
	elseif state == "marked" then
		ns.char.marked[book.id] = nil
	else
		ns.Print("That book is tracked automatically (" .. ns.STATE_TEXT[state] .. ").")
		return
	end
	ns.Fire("UPDATE")
end

-- Tooltip shared by map pins, minimap pins and the list ----------------------
function ns.FillTooltip(tooltip, book, loc, help)
	loc = loc or ns.NearestLoc(book)
	tooltip:SetText(ns.BookName(book), 1, 0.82, 0)
	tooltip:AddLine(ns.ZoneName(loc.map) .. "  " .. ns.Coords(loc), 1, 1, 1)
	local dist = ns.Distance(loc)
	if dist then tooltip:AddLine(string.format("%d yards away", dist), 0.7, 0.7, 0.7) end
	tooltip:AddLine(book.hint, 0.9, 0.9, 0.9, true)
	if loc.alt then tooltip:AddLine("Possible spawn point, not confirmed.", 1, 0.6, 0.2, true) end
	tooltip:AddLine(ns.STATE_TEXT[ns.State(book)])
	if book.faction then tooltip:AddLine(book.faction .. " hand-in only", 1, 0.5, 0.5) end
	if ns.IsRefused(book) then
		tooltip:AddLine((ns.TakenBy(book).name) .. " didn't offer to take this one.", 1, 0.6, 0.2, true)
	end
	local needs = ns.GroupNeeds(book)
	if #needs > 0 then
		tooltip:AddLine("Needed by: " .. table.concat(needs, ", "), 0.5, 0.8, 1, true)
	end
	local alts = ns.CharacterNeeds(book)
	if #alts > 0 then
		tooltip:AddLine("Your other characters missing it: " .. table.concat(alts, ", "), 1, 0.75, 0.4, true)
	end
	local turned = ns.Counts()
	tooltip:AddLine(string.format("Your library: %d turned in", turned), 0.7, 0.7, 0.7)
	if help then tooltip:AddLine(help, 0.4, 0.9, 0.4, true) end
	tooltip:Show()
end

-- On the book itself, in your bags, your bank or a chat link.
local function ItemTooltip(tooltip, data)
	if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
	local id = data and data.id
	if ns.IsSecret(id) or not id or not ns.char or not ns.db.itemTooltip then return end
	local book = ns.byItem[id]
	if not book then return end
	local state = ns.State(book)
	tooltip:AddDoubleLine("Long Overdue", ns.STATE_TEXT[state], 0.88, 0.69, 0.31)
	if state == "bag" or state == "bank" then
		local list = ns.librarians[ns.faction]
		if not ns.IsUsable(book) then
			if book.faction then tooltip:AddLine("Only the " .. book.faction .. " can hand this in.", 1, 0.5, 0.5) end
		elseif book.status == "unconfirmed" and list and not ns.IsRefused(book) then
			-- The game data has a hand-in quest for it, but no player has reported one working.
			tooltip:AddLine("Try " .. ns.TakenBy(book).name .. ". Nobody has confirmed this hand-in yet.", 1, 0.6, 0.2, true)
		elseif book.status and not ns.IsRefused(book) then
			tooltip:AddLine("No librarian is confirmed to take this one.", 1, 0.6, 0.2)
		elseif ns.IsRefused(book) then
			tooltip:AddLine(ns.TakenBy(book).name .. " didn't offer to take this one.", 1, 0.6, 0.2)
		elseif list then
			local npc = ns.TakenBy(book)
			tooltip:AddLine("Hand in to " .. npc.name .. ", " .. ns.ZoneName(npc.map), 1, 1, 1)
			if book.senior then
				tooltip:AddLine("The mage trainer, not " .. list[1].name .. " the librarian.", 1, 0.6, 0.2)
			end
		end
	end
	local alts = ns.CharacterNeeds(book)
	if #alts > 0 then
		tooltip:AddLine("Your other characters missing it: " .. table.concat(alts, ", "), 1, 0.75, 0.4, true)
	end
end
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ItemTooltip)

-- Tracking is the game's own marker: it floats on screen over the spot.
function ns.IsTracked(loc) return ns.tracked == loc end
function ns.IsSought(loc) return ns.tracked == loc or ns.navigating == loc end
local function SayDirections(loc)
	local legs = ns.Journey and ns.Journey(loc)
	if legs then ns.Print(ns.Directions(legs)) end
end
function ns.Track(loc)
	if not (C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(loc.map)) then
		ns.Print("The game can't track a spot on that map. Use Navigate instead.")
		return
	end
	if not ns.SetGamePin(loc) then
		ns.Print("Another add-on is using the game's map pin, so I'll point the way instead.")
		return ns.SetWaypoint(loc)
	end
	ns.tracked = loc
	ns.Print("Tracking " .. ns.BookName(loc.book) .. ".")
	if ns.HandOff(loc, ns.BookName(loc.book)) then
		ns.Print("Shortest Path Forever will take you there.")
	else
		SayDirections(loc)
	end
	ns.Fire("UPDATE")
end
function ns.StopTracking()
	if ns.handed == ns.tracked then ns.TakeBack() end
	ns.tracked = nil
	ns.ClearGamePin()
	ns.Fire("UPDATE")
end
-- A book you no longer need stops being tracked.
ns.On("UPDATE", function()
	if ns.tracked and not ns.PinState(ns.tracked.book) then ns.StopTracking() end
	if ns.handed and ns.handed.book and not ns.PinState(ns.handed.book) then ns.TakeBack() end
	local going = ns.navigating
	if going and going.book and not ns.PinState(going.book) then ns.navigating = nil end
end)

local function PinMenu(pin, loc)
	MenuUtil.CreateContextMenu(pin, function(_, root)
		root:CreateTitle(ns.BookName(loc.book))
		if ns.IsTracked(loc) then
			root:CreateButton("Stop tracking", ns.StopTracking)
		else
			root:CreateButton("Track", function() ns.Track(loc) end)
		end
		root:CreateButton("Navigate", function() ns.NavigateTo(loc) end)
		root:CreateButton("Details", function() ns.OpenBook(loc.book) end)
	end)
end

function ns.PinClick(loc, button, pin)
	if IsShiftKeyDown() then
		ns.ToggleMark(loc.book)
	elseif button == "RightButton" then
		ns.OpenBook(loc.book)
	else
		PinMenu(pin, loc)
	end
end
ns.PIN_HELP = "Click: track or navigate   Right-click: details   Shift-click: mark or unmark"

-- Round badge used for both kinds of map pin.
function ns.CreatePin(parent)
	local S = ns.S
	local pin = CreateFrame("Button", nil, parent)
	pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pin.border = S.Put(pin, "pin", nil, nil, "BACKGROUND")
	pin.border:SetAllPoints()
	pin.glow = pin:CreateTexture(nil, "BACKGROUND", nil, -8)
	pin.glow:SetTexture("Interface\\AddOns\\LongOverdue\\Textures\\Glow")
	pin.glow:SetBlendMode("ADD")
	pin.glow:SetPoint("CENTER")
	pin.icon = pin:CreateTexture(nil, "ARTWORK")
	pin.label = S.Text(pin, 13, S.CREAM, nil, "CENTER", "OUTLINE")
	pin.label:SetPoint("CENTER", pin, "BOTTOMRIGHT", -2, 3)
	pin:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.waypoint then
			local loc = self.waypoint
			GameTooltip:SetText(loc.name, 1, 0.82, 0)
			GameTooltip:AddLine(ns.ZoneName(loc.map) .. "  " .. ns.Coords(loc), 1, 1, 1)
			local dist = ns.Distance(loc)
			if dist then GameTooltip:AddLine(string.format("%d yards away", dist), 0.7, 0.7, 0.7) end
			GameTooltip:AddLine("Click: guide me there   Right-click: remove", 0.4, 0.9, 0.4, true)
			GameTooltip:Show()
		elseif self.librarian then
			GameTooltip:SetText(self.librarian.name, 1, 0.82, 0)
			GameTooltip:AddLine(self.librarian.place, 1, 1, 1)
			GameTooltip:AddLine("Hand in the books you are carrying here.", 0.4, 0.9, 0.4, true)
			for _, book in ipairs(ns.books) do
				if ns.ToHandIn(book) and ns.IsUsable(book) then
					GameTooltip:AddDoubleLine(ns.BookName(book), ns.TakenBy(book).name, 1, 1, 1, 1, 0.82, 0)
				end
			end
			GameTooltip:Show()
		else
			ns.FillTooltip(GameTooltip, self.loc.book, self.loc, ns.PIN_HELP)
		end
	end)
	pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
	pin:SetScript("OnClick", function(self, button)
		if self.waypoint then
			if button == "RightButton" then ns.RemoveWaypoint(self.waypoint) else ns.GoWaypoint(self.waypoint) end
		elseif self.librarian then
			ns.SetWaypoint(self.librarian)
		else
			ns.PinClick(self.loc, button, self)
		end
	end)
	return pin
end
function ns.StylePin(pin, loc, helping, pinged)
	local S, size = ns.S, pin:GetWidth()
	pin.loc, pin.librarian, pin.waypoint = loc, nil, nil
	pin.icon:SetVertexColor(1, 1, 1)
	-- Only a book you picked (Track, Navigate or Show on map) glows and comes to the top.
	-- The rest stay plain, underneath other addons' icons.
	local tracked = pinged or ns.IsSought(loc)
	pin.glow:SetSize(size * 1.8, size * 1.8)
	pin.glow:SetShown(tracked)
	if pin.level then pin:SetFrameLevel(tracked and pin.top or pin.level) end
	if pin.alert then pin.alert:Hide() end
	pin.label:ClearAllPoints()
	pin.label:SetPoint("CENTER", pin, "BOTTOMRIGHT", -2, 3)
	pin.icon:ClearAllPoints()
	pin.icon:SetPoint("CENTER")
	if ns.db.mascotPins then
		S.Mascot(pin.icon, loc.book.index)
		pin.icon:SetSize(size * 0.9, size * 0.9)
	else
		pin.icon:SetTexture(ns.BookIcon(loc.book))
		pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		pin.icon:SetSize(size * 0.58, size * 0.58)
	end
	pin.icon:SetDesaturated(helping or false)
	pin:SetAlpha((helping or loc.alt) and 0.65 or 1)
	S.Art(pin.border, (pinged or ns.char.favorites[loc.book.id]) and "pin_fav" or helping and "pin_help" or "pin")
end
function ns.StyleLibrarianPin(pin, npc)
	local size = pin:GetWidth()
	pin.librarian, pin.loc, pin.waypoint = npc, nil, nil
	pin.icon:SetVertexColor(1, 1, 1)
	pin.glow:Hide()
	if pin.level then pin:SetFrameLevel(pin.level) end
	if not pin.alert then
		pin.alert = pin:CreateTexture(nil, "OVERLAY")
		pin.alert:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
	end
	pin.alert:SetSize(size * 0.6, size * 0.6)
	pin.alert:ClearAllPoints()
	pin.alert:SetPoint("CENTER", pin, "TOPRIGHT", -size * 0.1, -size * 0.1)
	pin.alert:Show()
	pin:SetAlpha(1)
	pin.icon:ClearAllPoints()
	pin.icon:SetPoint("CENTER")
	pin.icon:SetSize(size * 0.95, size * 0.95)
	pin.icon:SetDesaturated(false)
	ns.S.Mascot(pin.icon, ns.LUMEN)
	ns.S.Art(pin.border, "pin")
	local names, seen = {}, {}
	for _, book in ipairs(ns.books) do
		local taker = ns.ToHandIn(book) and ns.IsUsable(book) and ns.TakenBy(book)
		if taker and not seen[taker.name] then
			seen[taker.name] = true
			names[#names + 1] = taker.name
		end
	end
	-- Who to hand in to, under the circle, one name per line.
	pin.label:ClearAllPoints()
	pin.label:SetPoint("TOP", pin, "BOTTOM", 0, -2)
	pin.label:SetText(table.concat(names, "\n"))
end
-- A waypoint you typed with /waypoint: a gold dot with its number.
function ns.StyleWaypointPin(pin, loc, number)
	local size = pin:GetWidth()
	pin.waypoint, pin.loc, pin.librarian = loc, nil, nil
	local sought = ns.IsSought(loc)
	pin.glow:SetSize(size * 1.8, size * 1.8)
	pin.glow:SetShown(sought)
	if pin.level then pin:SetFrameLevel(sought and pin.top or pin.level) end
	if pin.alert then pin.alert:Hide() end
	pin.icon:ClearAllPoints()
	pin.icon:SetPoint("CENTER")
	pin.icon:SetTexture("Interface\\AddOns\\LongOverdue\\Textures\\Dot")
	pin.icon:SetTexCoord(0, 1, 0, 1)
	pin.icon:SetSize(size * 0.5, size * 0.5)
	pin.icon:SetVertexColor(1, 0.82, 0.25)
	pin.icon:SetDesaturated(false)
	pin:SetAlpha(1)
	ns.S.Art(pin.border, "pin")
	pin.label:ClearAllPoints()
	pin.label:SetPoint("CENTER", pin, "BOTTOMRIGHT", -2, 3)
	pin.label:SetText(number or "")
end
-- Returns show, helping
function ns.PinState(book)
	if ns.IsNeeded(book) then return true, false end
	if ns.db.groupPins and book.status ~= "unavailable" and #ns.GroupNeeds(book) > 0 then return true, true end
	return false, false
end

-- Scanning ------------------------------------------------------------------
local ready, bankOpen = false, false

function ns.Scan()
	if not ns.char then return end
	local changed = false
	for _, book in ipairs(ns.books) do
		if not ns.turned[book.quest] and C_QuestLog.IsQuestFlaggedCompleted(book.quest) then
			ns.turned[book.quest] = true
			ns.char.bank[book.id] = nil
			changed = true
		end
		local carried = GetItemCount(book.id)
		local inBags = carried > 0 or nil
		if inBags ~= ns.bags[book.id] then
			-- Only stamp a date for a pick-up we actually saw, and not for a spare copy of a book already handed in.
			if inBags and ready and not ns.turned[book.quest] and not bankOpen and not ns.char.bank[book.id] and not ns.char.found[book.id] then
				ns.char.found[book.id] = GetServerTime()
				ns.Fire("FOUND", book)
			end
			ns.bags[book.id] = inBags
			changed = true
		end
		if bankOpen then
			local inBank = (GetItemCount(book.id, true, false, false, true) - carried) > 0 or nil
			if ns.turned[book.quest] then inBank = nil end
			if inBank ~= ns.char.bank[book.id] then
				ns.char.bank[book.id] = inBank
				changed = true
			end
		end
	end
	if changed then ns.Fire("UPDATE") end
end

local scanQueued = false
local function QueueScan()
	if scanQueued then return end
	scanQueued = true
	C_Timer.After(0.1, function()
		scanQueued = false
		ns.Scan()
	end)
end

ns.On("FOUND", function(book)
	ns.Print("Collected " .. ns.BookName(book) .. ".")
end)

local events = CreateFrame("Frame")
local handlers = {}
function handlers.ADDON_LOADED(name)
	if name == ADDON then
		LongOverdueDB = ApplyDefaults(type(LongOverdueDB) == "table" and LongOverdueDB or {}, DB_DEFAULTS)
		LongOverdueCharDB = ApplyDefaults(type(LongOverdueCharDB) == "table" and LongOverdueCharDB or {}, CHAR_DEFAULTS)
		ns.db, ns.char = LongOverdueDB, LongOverdueCharDB
		ns.defaults = DB_DEFAULTS
	end
	if ns.db then ns.Fire("ADDON", name) end
end
function handlers.PLAYER_LOGIN()
	ns.faction = UnitFactionGroup("player")
	for _, book in ipairs(ns.books) do C_Item.RequestLoadItemDataByID(book.id) end
	ns.Scan()
	ns.Fire("LOGIN")
	ns.Fire("UPDATE")
	C_Timer.After(5, function()
		ns.Scan()
		ready = true
	end)
end
function handlers.QUEST_TURNED_IN(questID)
	local book = ns.byQuest[questID]
	if book then
		ns.turned[questID] = true
		ns.char.handed[book.id] = GetServerTime()
		ns.char.bank[book.id] = nil
		ns.char.refused[questID] = nil
		ns.Fire("HANDED", book)
		ns.Print(string.format("Turned in %s. Library total: %d.", ns.BookName(book), (ns.Counts())))
		ns.Fire("UPDATE")
	end
	QueueScan()
end
function handlers.BANKFRAME_OPENED() bankOpen = true QueueScan() end
function handlers.BANKFRAME_CLOSED() bankOpen = false end
handlers.BAG_UPDATE_DELAYED = QueueScan
handlers.PLAYER_ENTERING_WORLD = QueueScan
handlers.NEUTRAL_FACTION_SELECT_RESULT = function() ns.faction = UnitFactionGroup("player") ns.Fire("UPDATE") end
local nameQueued = false
function handlers.ITEM_DATA_LOAD_RESULT(itemID)
	if ns.byItem[itemID] and not nameQueued then
		nameQueued = true
		C_Timer.After(0.5, function() nameQueued = false ns.Fire("UPDATE") end)
	end
end
for event in pairs(handlers) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

-- Commands ------------------------------------------------------------------
local HELP = {
	"/overdue  opens or closes the window",
	"/overdue route  starts or stops the route",
	"/overdue next  guides you to the closest missing book",
	"/overdue turnin  guides you to your librarian",
	"/overdue nav  turns the navigator on or off",
	"/overdue talk  turns the talking books on or off",
	"/overdue map  shows or hides all book pins",
	"/overdue settings  opens the settings",
	"/overdue reset  clears books you marked by hand and skipped route stops",
	"/waypoint 61.4 22.4  puts a waypoint on the map (/waypoint help for more)",
}
local commands = {}
function commands.route() ns.ToggleRoute() end
function commands.next()
	local best, bestDist
	for _, book in ipairs(ns.books) do
		if ns.IsNeeded(book) and book.status ~= "unconfirmed" then
			local loc, dist = ns.NearestLoc(book)
			if dist and (not bestDist or dist < bestDist) then best, bestDist = loc, dist end
		end
	end
	if best then ns.SetWaypoint(best) else ns.Print("No missing books on this continent.") end
end
function commands.turnin()
	local npc = ns.Librarian()
	if npc then ns.SetWaypoint(npc) end
end
function commands.map()
	local show = not (ns.db.mapPins or ns.db.minimapPins)
	ns.db.mapPins, ns.db.minimapPins = show, show
	ns.Print(show and "Book pins shown." or "Book pins hidden.")
	ns.Fire("UPDATE")
end
function commands.nav()
	ns.db.navigator = not ns.db.navigator
	ns.Print(ns.db.navigator and "Navigator on. It appears when you're near a book you need." or "Navigator off.")
	ns.Fire("SETTINGS")
	ns.Fire("UPDATE")
end
function commands.talk()
	ns.db.talk = not ns.db.talk
	ns.Print(ns.db.talk and "Talking books on." or "Talking books off.")
	ns.Fire("SETTINGS")
end
function commands.settings() ns.OpenSettings() end
commands.options = commands.settings
function commands.reset()
	wipe(ns.char.marked)
	wipe(ns.char.skipped)
	wipe(ns.char.refused)
	ns.Print("Cleared books marked by hand, skipped route stops and books a librarian didn't take.")
	ns.Fire("UPDATE")
end
function commands.help()
	for _, line in ipairs(HELP) do ns.Print(line) end
end
SLASH_LONGOVERDUE1, SLASH_LONGOVERDUE2 = "/overdue", "/lo"
SlashCmdList.LONGOVERDUE = function(input)
	local word = strtrim(input or ""):lower()
	-- /overdue way works even when another add-on has /waypoint
	local first, rest = strtrim(input or ""):match("^(%S+)%s*(.-)$")
	if first and (first:lower() == "way" or first:lower() == "waypoint") then return ns.WaypointCommand(rest) end
	if word == "path" then return ns.Print(ns.PathReport()) end
	if word == "" then
		ns.ToggleWindow()
	else
		(commands[word] or commands.help)()
	end
end
function LongOverdue_OnCompartmentClick() ns.ToggleWindow() end
