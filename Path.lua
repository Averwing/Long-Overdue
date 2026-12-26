-- Path.lua: the way to the book you picked, dotted across the world map: to the dock, over the
-- water, and on to the book. Straight lines from point to point; it doesn't know the roads.
local _, ns = ...

local dots, lines, rims, marks = {}, {}, {}, {}
local DOT = "Interface\\AddOns\\LongOverdue\\Textures\\Dot" -- a crisp circle with a dark edge
-- Walking is evenly spaced green dots where the ground has been walked, faded grey where it
-- hasn't (that only shows the direction). A ride is one smooth line: blue by boat, purple by
-- zeppelin, orange by flight path. size and gap are in screen pixels.
local STYLE = {
	unknown = { color = { 0.8, 0.8, 0.8 }, alpha = 0.7, size = 8, gap = 18 },
	walk = { color = { 0.35, 1, 0.4 }, size = 10, gap = 14 },
	boat = { color = { 0.3, 0.7, 1 }, size = 3.5, gap = 3 },
	zeppelin = { color = { 0.82, 0.5, 1 }, size = 3.5, gap = 3 },
	flight = { color = { 1, 0.6, 0.15 }, size = 3.5, gap = 3 },
}
local PIECES = 40 -- straight pieces in one arc

-- What to draw a path to: a place you picked, or else whatever the arrow is pointing at.
local function Target()
	if ns.Handed() then return end
	if ns.navigating then return ns.navigating end
	if ns.tracked then return ns.tracked end
	if ns.char and ns.char.routeActive then return ns.route[1] end
	-- Not on top of a path Pack Rat is showing, unless you picked a book yourself.
	if ns.db.navigator and ns.NavigatorTarget and not ns.PackRatGuiding() then return (ns.NavigatorTarget()) end
end

-- Where a world position falls on the shown map, as 0..1. It may be off the edge.
local function OnMap(mapID, continent, north, west)
	local found, pos = C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(north, west), mapID)
	if found == mapID and pos then return pos:GetXY() end
end

-- The points along the way: { continent, north, west }, with .ride set where you board.
function ns.PathPoints()
	local target = Target()
	if not target then return end
	local continent, north, west = ns.PlayerPos()
	local c, n, w = ns.WorldPos(target)
	if not continent or not c then return end
	local points = { { continent, north, west } }
	for _, leg in ipairs(ns.Journey(target) or {}) do
		local ac, an, aw = ns.WorldPos(leg.dock)
		local bc, bn, bw = ns.WorldPos(leg.to)
		points[#points + 1] = { ac, an, aw, ride = leg }
		points[#points + 1] = { bc, bn, bw }
	end
	points[#points + 1] = { c, n, w }
	-- Where you walk, follow ground that has been walked before.
	local full = {}
	for i, a in ipairs(points) do
		full[#full + 1] = a
		local b = points[i + 1]
		if b and not a.ride and a[1] == b[1] then
			local known = ns.WalkPath(a[1], a[2], a[3], b[2], b[3])
			-- Nobody has walked this stretch: the dots can only say which way it is.
			a.unknown = not known and (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 > 60 * 60 or nil
			for _, spot in ipairs(known or {}) do full[#full + 1] = spot end
		end
	end
	return full
end

-- Says why there is or isn't a path on the map you have open (/lo path).
function ns.PathReport()
	local target = Target()
	if not ns.db.mapPins then return "Map path: off, because books on the map are turned off." end
	if not target then return "Map path: nothing to draw to. Pick a book on the map, or walk near one." end
	local name = target.book and ns.BookName(target.book) or target.name or "a spot"
	if not ns.PlayerPos() then return "Map path to " .. name .. ": the game won't say where you are in here." end
	local points = ns.PathPoints()
	if not points then return "Map path to " .. name .. ": the game can't place it in the world." end
	local mapID = WorldMapFrame and WorldMapFrame:GetMapID()
	local placed = 0
	for _, p in ipairs(points) do
		if mapID and OnMap(mapID, p[1], p[2], p[3]) then placed = placed + 1 end
	end
	return string.format("Map path to %s: %d points, %d fit on map %s, %d dots and %d lines made.",
		name, #points, placed, tostring(mapID), #dots, #lines)
end

-- A ride to another continent has one end this map can't hold. Which way it lies, as seen on
-- the world map: Kalimdor to the west, the Eastern Kingdoms to the east.
local function Heading(a, b, width, height)
	local ax, ay = OnMap(947, a[1], a[2], a[3])
	local bx, by = OnMap(947, b[1], b[2], b[3])
	local dx, dy = b[1] == 1 and -1 or 1, 0
	if ax and bx then dx, dy = (bx - ax) * width, (by - ay) * height end
	local long = math.sqrt(dx * dx + dy * dy)
	if long > 0 then return dx / long, dy / long end
	return 1, 0
end

local last -- the points drawn last, so zooming doesn't work the whole way out again

function ns.DrawPath(layer, mapID, scale, canvas, zooming)
	local used, drawn, labels = 0, 0, 0
	local points = ns.db.mapPins and mapID and (zooming and last or ns.PathPoints())
	last = points
	-- Dots are spaced by zoom steps, so they don't crawl along the path while you zoom.
	local step = 1.25 ^ math.floor(math.log(scale) / math.log(1.25) + 0.5)
	if points then
		local width, height = canvas:GetWidth(), canvas:GetHeight()
		local carry = 0 -- how far into the next walking piece its first dot falls
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local x1, y1 = OnMap(mapID, a[1], a[2], a[3])
			local x2, y2 = OnMap(mapID, b[1], b[2], b[3])
			local off -- the far end of a ride, past the edge of this map
			if a.ride and (x1 == nil) ~= (x2 == nil) then
				local ux, uy = Heading(a, b, width, height)
				local reach = 0.7 -- in map widths: far enough to leave the map
				if x1 then
					x2, y2 = x1 + ux * reach, y1 + uy * reach * width / height
				else
					x1, y1 = x2 - ux * reach, y2 - uy * reach * width / height
				end
				off = true
			end
			if x1 and x2 then
				local px, py = x1 * width, y1 * height
				local dx, dy = x2 * width - px, y2 * height - py
				local long = math.sqrt(dx * dx + dy * dy)
				local style = STYLE[a.ride and a.ride.kind or a.unknown and "unknown" or "walk"]
				-- A ride arcs over the map, always bulging upwards; walking goes straight.
				local bx, by = 0, 0
				if a.ride and long > 0 then
					local side = dx >= 0 and 1 or -1
					local bulge = off and 0.1 or 0.22 -- flatter when leaving, so it stays in view
					bx, by = side * dy / long * long * bulge, -side * dx / long * long * bulge
				end
				local function At(t)
					return px + dx * t + bx * 4 * t * (1 - t), py + dy * t + by * 4 * t * (1 - t)
				end
				local function Inside(x, y) return x >= 0 and x <= width and y >= 0 and y <= height end
				if a.ride and layer.CreateLine then
					-- Lines are drawn piece by piece: a dark one underneath, the colour on top.
					for piece = 1, PIECES do
						local x1a, y1a = At((piece - 1) / PIECES)
						local x2a, y2a = At(piece / PIECES)
						if Inside(x1a, y1a) and Inside(x2a, y2a) then
							drawn = drawn + 1
							local line, rim = lines[drawn], rims[drawn]
							if not line then
								rim = layer:CreateLine(nil, "BORDER")
								line = layer:CreateLine(nil, "ARTWORK")
								lines[drawn], rims[drawn] = line, rim
							end
							rim:SetColorTexture(0.05, 0.04, 0.02, 0.9)
							line:SetColorTexture(style.color[1], style.color[2], style.color[3])
							for part, thick in pairs({ [line] = style.size, [rim] = style.size + 3 }) do
								part:SetThickness(thick / scale)
								part:SetStartPoint("TOPLEFT", canvas, x1a, -y1a)
								part:SetEndPoint("TOPLEFT", canvas, x2a, -y2a)
								part:Show()
							end
						end
					end
					carry = 0
				else
					local spots, gap = {}, style.gap / step
					local d = a.ride and 0 or carry
					local reach = a.ride and long * 1.1 or long
					while d <= reach and #spots < 500 do
						spots[#spots + 1] = long > 0 and d / reach or 0
						d = d + gap
					end
					carry = a.ride and 0 or d - long
					for _, t in ipairs(spots) do
						local x, y = At(t)
						if Inside(x, y) then
							used = used + 1
							local dot = dots[used]
							if not dot then
								dot = layer:CreateTexture(nil, "OVERLAY")
								dot:SetTexture(DOT)
								dots[used] = dot
							end
							dot:SetVertexColor(style.color[1], style.color[2], style.color[3], style.alpha or 1)
							local size = (a.ride and 10 or style.size) / scale
							dot:SetSize(size, size)
							dot:ClearAllPoints()
							dot:SetPoint("CENTER", canvas, "TOPLEFT", x, -y)
							dot:Show()
						end
					end
				end
			end
			-- Name the ride at the dock where you board it.
			if b.ride and x2 and x2 >= 0 and x2 <= 1 and y2 >= 0 and y2 <= 1 then
				labels = labels + 1
				local mark = marks[labels]
				if not mark then
					mark = CreateFrame("Frame", nil, layer)
					mark:SetSize(1, 1)
					mark.text = ns.S.Text(mark, 13, ns.S.CREAM, "card", "CENTER", "OUTLINE")
					mark.text:SetPoint("BOTTOM", mark, "CENTER", 0, 6)
					marks[labels] = mark
				end
				mark:SetScale(1 / scale)
				mark:ClearAllPoints()
				mark:SetPoint("CENTER", canvas, "TOPLEFT", x2 * width * scale, -y2 * height * scale)
				local Kind = b.ride.kind == "boat" and "Boat to " or b.ride.kind == "flight" and "Fly to " or "Zeppelin to "
				local color = STYLE[b.ride.kind].color
				mark.text:SetTextColor(color[1], color[2], color[3])
				mark.text:SetText(Kind .. b.ride.to.name)
				mark:Show()
			end
		end
	end
	for i = used + 1, #dots do dots[i]:Hide() end
	for i = drawn + 1, #lines do
		lines[i]:Hide()
		rims[i]:Hide()
	end
	for i = labels + 1, #marks do marks[i]:Hide() end
end
