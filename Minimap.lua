local _, ns = ...

-- Book pins -----------------------------------------------------------------
local pins = {}
local active = {}

local function Refresh()
	wipe(active)
	if ns.db.minimapPins then
		for _, book in ipairs(ns.books) do
			local show, helping = ns.PinState(book)
			if show then
				for _, loc in ipairs(book.locs) do
					if ns.WorldPos(loc) then active[#active + 1] = { loc = loc, helping = helping } end
				end
			end
		end
	end
	-- The librarian gets a "!" while you carry a book for them, whatever your level.
	local npc = ns.IsCarrying() and ns.Librarian()
	if npc and ns.WorldPos(npc) then active[#active + 1] = { loc = npc, librarian = true } end
	for i, loc in ipairs(ns.WaypointLocs()) do active[#active + 1] = { loc = loc, waypoint = i } end
	for i, entry in ipairs(active) do
		if not pins[i] then
			pins[i] = ns.CreatePin(Minimap)
			pins[i].level, pins[i].top = Minimap:GetFrameLevel() + 3, Minimap:GetFrameLevel() + 20
		end
		pins[i]:SetSize(ns.db.minimapSize, ns.db.minimapSize)
		if entry.waypoint then
			pins[i].level = pins[i].top
			ns.StyleWaypointPin(pins[i], entry.loc, entry.waypoint)
		elseif entry.librarian then
			pins[i].level = pins[i].top
			ns.StyleLibrarianPin(pins[i], entry.loc)
			pins[i].label:SetText("") -- names don't fit on the minimap; point at it to read them
		else
			pins[i].level = Minimap:GetFrameLevel() + 3
			ns.StylePin(pins[i], entry.loc, entry.helping)
		end
	end
	for i = #active + 1, #pins do pins[i]:Hide() end
end

-- Offset of a point from the minimap centre, as fractions of its radius.
function ns.MinimapOffset(north, west, playerNorth, playerWest, radius, facing)
	local up, right = north - playerNorth, playerWest - west
	if facing then
		local cos, sin = math.cos(facing), math.sin(facing)
		right, up = right * cos + up * sin, up * cos - right * sin
	end
	return right / radius, up / radius
end

-- Ear Licker draws its own path here, to a customer or helper. One path at a time.
function ns.EarLickerPath()
	local theirs = type(EarLickerAPI) == "table" and EarLickerAPI.Guiding
	if type(theirs) ~= "function" then return false end
	local ran, guiding = pcall(theirs)
	return ran and guiding and true or false
end

local updater = CreateFrame("Frame")
local wait = 0
local route, routeAge = nil, 0 -- the path points, worked out again once a second
updater:SetScript("OnUpdate", function(_, elapsed)
	wait, routeAge = wait - elapsed, routeAge - elapsed
	if wait > 0 or not ns.db then return end
	wait = 0.05
	local continent, pn, pw = ns.PlayerPos()
	local radius = C_Minimap.GetViewRadius()
	local facing = GetCVarBool("rotateMinimap") and GetPlayerFacing() or nil
	if ns.IsSecret(facing) then return end
	if routeAge <= 0 then
		routeAge = 1
		route = ns.db.minimapPath and ns.PathPoints() or nil
	end
	ns.DrawMiniPath(not ns.EarLickerPath() and route or nil, facing)
	local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
	for i, entry in ipairs(active) do
		local pin, loc = pins[i], entry.loc
		local visible = false
		if continent and continent == loc.continent and radius and radius > 0 then
			local x, y = ns.MinimapOffset(loc.north, loc.west, pn, pw, radius, facing)
			if square then
				visible = math.abs(x) < 0.95 and math.abs(y) < 0.95
			else
				visible = x * x + y * y < 0.9
			end
			if visible then
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", Minimap, "CENTER", x * Minimap:GetWidth() / 2, y * Minimap:GetHeight() / 2)
			end
		end
		pin:SetShown(visible)
	end
end)
ns.On("UPDATE", function()
	routeAge = 0
	Refresh()
end)

-- Minimap button ------------------------------------------------------------
local button
local function PlaceButton()
	local angle = math.rad(ns.db.minimapAngle)
	local reach = Minimap:GetWidth() / 2 + 8
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * reach, math.sin(angle) * reach)
end
local function BuildButton()
	button = CreateFrame("Button", "LongOverdueMinimapButton", Minimap)
	-- Built like the usual addon button (the game's own ring and backing), so it matches the others.
	button:SetSize(31, 31)
	button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	local function Part(layer, file, size, x, y)
		local part = button:CreateTexture(nil, layer)
		part:SetTexture(file)
		part:SetSize(size, size)
		part:SetPoint("TOPLEFT", x, y)
		return part
	end
	Part("BACKGROUND", "Interface\\Minimap\\UI-Minimap-Background", 20, 7, -5)
	button.icon = Part("ARTWORK", "Interface\\AddOns\\LongOverdue\\Textures\\Button", 18, 7, -6)
	Part("OVERLAY", "Interface\\Minimap\\MiniMap-TrackingBorder", 53, 0, 0)
	local glow = Part("HIGHLIGHT", "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", 31, 0, 0)
	glow:SetBlendMode("ADD")
	button:SetScript("OnClick", function(_, which)
		if which == "RightButton" then ns.OpenSettings() else ns.ToggleWindow() end
	end)
	button:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local x, y = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			ns.db.minimapAngle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
			PlaceButton()
		end)
	end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	button:SetScript("OnEnter", function(self)
		local turned, held, usable = ns.Counts()
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Long Overdue", 1, 0.82, 0)
		GameTooltip:AddLine(string.format("%d of %d turned in, %d collected", turned, usable, held), 1, 1, 1)
		GameTooltip:AddLine("Click: open   Right-click: settings   Drag: move", 0.4, 0.9, 0.4)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local function UpdateButton()
	if ns.db.minimapButton then
		if not button then BuildButton() end
		PlaceButton()
		button:Show()
	elseif button then
		button:Hide()
	end
end
ns.On("LOGIN", UpdateButton)
ns.On("SETTINGS", UpdateButton)
