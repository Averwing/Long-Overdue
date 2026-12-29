local _, ns = ...

-- Pins live on a plain frame of our own laid over the map canvas. They are not registered
-- with Blizzard's map system, so they can't interfere with it in combat.
local layer
-- The path has its own frame, high up: map artwork laid over the canvas was hiding it.
-- A book you picked (9000) still sits on top.
local pathLayer
local PATH_LEVEL = 8000
local pins, used = {}, 0
local shownMap, shownScale, dirty, pinged
-- Just above the map artwork (which starts at 2000), so quest and other addon icons cover the
-- books. The hand-in marker keeps the height it had.
local BOOK_LAYER, HANDIN_LEVEL = 2010, 2151

local function Place(loc, x, y, canvas, scale)
	used = used + 1
	local pin = pins[used]
	if not pin then
		pin = ns.CreatePin(layer)
		pins[used] = pin
	end
	local size = ns.db.mapSize
	pin:SetSize(size, size)
	pin:SetScale(1 / scale)
	pin:ClearAllPoints()
	pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * x * scale, -canvas:GetHeight() * y * scale)
	pin:Show()
	return pin
end

local function Position(loc, mapID, isContinent, stitched)
	if loc.map == mapID then return loc.x / 100, loc.y / 100 end
	if stitched then
		if loc.alt then return end
		local continent, north, west = ns.WorldPos(loc)
		if continent then return OpenMapAPI.CanvasFromWorldPos(continent, north, west) end
		return
	end
	if not isContinent or loc.alt then return end
	loc.onMap = loc.onMap or {}
	local cached = loc.onMap[mapID]
	if cached == nil then
		cached = false
		local continent, north, west = ns.WorldPos(loc)
		if continent then
			local found, pos = C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(north, west), mapID)
			if found == mapID and pos then
				local x, y = pos:GetXY()
				if x > 0 and x < 1 and y > 0 and y < 1 then cached = { x, y } end
			end
		end
		loc.onMap[mapID] = cached
	end
	if cached then return cached[1], cached[2] end
end

local function Draw(mapID, scale, zooming)
	used = 0
	-- OpenMap paints its own map over Blizzard's, higher than our books would otherwise be.
	local stitched = ns.Stitched()
	local art = stitched and OpenMapAPI.ArtTopLevel and OpenMapAPI.ArtTopLevel() or 0
	layer:SetFrameLevel(math.max(BOOK_LAYER, art + 1))
	pathLayer:SetFrameLevel(math.max(PATH_LEVEL, art + 3))
	if ns.db.mapPins and mapID then
		local canvas = WorldMapFrame:GetCanvas()
		local info = C_Map.GetMapInfo(mapID)
		local isContinent = ns.db.continentPins and info and info.mapType == Enum.UIMapType.Continent
		for _, book in ipairs(ns.books) do
			local show, helping = ns.PinState(book)
			if show then
				for _, loc in ipairs(book.locs) do
					local x, y = Position(loc, mapID, isContinent, stitched)
					if x then
						local pin = Place(loc, x, y, canvas, scale)
						pin.level, pin.top = layer:GetFrameLevel() + 1, 9000
						ns.StylePin(pin, loc, helping, loc == pinged)
						pin.label:SetText(ns.RouteStep(loc) or "")
					end
				end
			end
		end
		if ns.IsCarrying() then
			local npc = ns.Librarian()
			local x, y
			if npc then x, y = Position(npc, mapID, false, stitched) end
			if x then
				local pin = Place(npc, x, y, canvas, scale)
				pin.level = math.max(HANDIN_LEVEL, art + 2)
				ns.StyleLibrarianPin(pin, npc)
			end
		end
	end
	-- Waypoints you typed show whether or not book pins are on, on any map their spot falls on.
	if mapID then
		local canvas = WorldMapFrame:GetCanvas()
		for i, loc in ipairs(ns.WaypointLocs()) do
			local x, y = Position(loc, mapID, true, stitched)
			if x then
				local pin = Place(loc, x, y, canvas, scale)
				pin.level, pin.top = math.max(HANDIN_LEVEL, art + 2), 9000
				ns.StyleWaypointPin(pin, loc, i)
			end
		end
	end
	for i = used + 1, #pins do pins[i]:Hide() end
	ns.DrawPath(pathLayer, mapID, scale, WorldMapFrame:GetCanvas(), zooming)
end

local function Attach()
	if layer or not WorldMapFrame or not WorldMapFrame.GetCanvas then return end
	local canvas = WorldMapFrame:GetCanvas()
	layer = CreateFrame("Frame", nil, canvas)
	layer:SetAllPoints(canvas)
	layer:SetFrameLevel(BOOK_LAYER)
	pathLayer = CreateFrame("Frame", nil, canvas)
	pathLayer:SetAllPoints(canvas)
	pathLayer:SetFrameLevel(PATH_LEVEL)
	-- Runs only while the map is open.
	local since = 0
	layer:SetScript("OnUpdate", function(_, elapsed)
		local mapID, scale = WorldMapFrame:GetMapID(), WorldMapFrame:GetCanvasScale()
		if not scale or scale <= 0 then return end
		if dirty or mapID ~= shownMap or scale ~= shownScale then
			if mapID ~= shownMap and pinged and pinged.map ~= mapID and not ns.Stitched() then pinged = nil end
			shownMap, shownScale, dirty = mapID, scale, false
			Draw(mapID, scale)
			since = 0
		else
			-- You move while the map is open; keep the dotted path starting where you are.
			since = since + (elapsed or 0)
			if since > 0.5 then
				since = 0
				ns.DrawPath(pathLayer, mapID, scale, canvas)
			end
		end
	end)
	layer:SetScript("OnHide", function() pinged, dirty = nil, true end)
	-- Redraw in the same frame the map zooms. A frame late and everything wobbles.
	if hooksecurefunc and WorldMapFrame.OnCanvasScaleChanged then
		hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", function()
			local mapID, scale = WorldMapFrame:GetMapID(), WorldMapFrame:GetCanvasScale()
			if not layer:IsVisible() or not scale or scale <= 0 or mapID ~= shownMap then return end
			shownScale = scale
			Draw(mapID, scale, true)
		end)
	end
end

-- Draw again as a fight starts or ends, so the path stays on the open map.
local fight = CreateFrame("Frame")
fight:RegisterEvent("PLAYER_REGEN_DISABLED")
fight:RegisterEvent("PLAYER_REGEN_ENABLED")
fight:SetScript("OnEvent", function() dirty = true end)

ns.On("LOGIN", Attach)
ns.On("ADDON", function(name)
	if name == "Blizzard_WorldMap" then Attach() end
end)
ns.On("UPDATE", function() dirty = true end)
ns.On("PING", function(loc) pinged, dirty = loc, true end)
