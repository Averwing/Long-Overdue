-- Path.lua: the way to the book you picked, dotted across the world map: to the dock, over the
-- water, and on to the book. Straight lines from point to point; it doesn't know the roads.
local _, ns = ...

local dots, rims, marks = {}, {}, {}
local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask" -- the game's plain white circle
-- Walking is spaced green dots. A ride is a solid line: blue by boat, purple by zeppelin,
-- orange by flight path.
-- size and gap are in screen pixels.
local STYLE = {
	walk = { color = { 0.3, 1, 0.35 }, size = 7, gap = 13 },
	boat = { color = { 0.25, 0.65, 1 }, size = 5, gap = 3 },
	zeppelin = { color = { 0.8, 0.45, 1 }, size = 5, gap = 3 },
	flight = { color = { 1, 0.55, 0.1 }, size = 5, gap = 3 },
}

-- What to draw a path to: a place you picked, or the next stop of a route.
local function Target()
	if ns.navigating then return ns.navigating end
	if ns.tracked then return ns.tracked end
	if ns.char and ns.char.routeActive then return ns.route[1] end
end

-- Where a world position falls on the shown map, as 0..1. It may be off the edge.
local function OnMap(mapID, continent, north, west)
	local found, pos = C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(north, west), mapID)
	if found == mapID and pos then return pos:GetXY() end
end

-- The part of a line that lies on the map.
local function Clip(x1, y1, x2, y2)
	local dx, dy, from, to = x2 - x1, y2 - y1, 0, 1
	for _, edge in ipairs({ { -dx, x1 }, { dx, 1 - x1 }, { -dy, y1 }, { dy, 1 - y1 } }) do
		local p, q = edge[1], edge[2]
		if p == 0 then
			if q < 0 then return end
		elseif p < 0 then
			from = math.max(from, q / p)
		else
			to = math.min(to, q / p)
		end
	end
	if from < to then return x1 + from * dx, y1 + from * dy, x1 + to * dx, y1 + to * dy end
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
	return points
end

function ns.DrawPath(layer, mapID, scale, canvas)
	local used, labels = 0, 0
	local points = ns.db.mapPins and mapID and ns.PathPoints()
	if points then
		local width, height = canvas:GetWidth(), canvas:GetHeight()
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local x1, y1 = OnMap(mapID, a[1], a[2], a[3])
			local x2, y2 = OnMap(mapID, b[1], b[2], b[3])
			if x1 and x2 then
				local cx1, cy1, cx2, cy2 = Clip(x1, y1, x2, y2)
				if cx1 then
					local px, py = cx1 * width, cy1 * height
					local dx, dy = cx2 * width - px, cy2 * height - py
					local style = STYLE[a.ride and a.ride.kind or "walk"]
					local steps = math.min(500, math.max(1, math.floor(math.sqrt(dx * dx + dy * dy) * scale / style.gap)))
					for step = 0, steps do
						used = used + 1
						local dot, rim = dots[used], rims[used]
						if not dot then
							rim = layer:CreateTexture(nil, "BORDER")
							rim:SetTexture(ROUND)
							rim:SetVertexColor(0, 0, 0)
							dot = layer:CreateTexture(nil, "ARTWORK")
							dot:SetTexture(ROUND)
							dots[used], rims[used] = dot, rim
						end
						dot:SetVertexColor(style.color[1], style.color[2], style.color[3])
						local x, y = px + dx * step / steps, -(py + dy * step / steps)
						for part, size in pairs({ [dot] = style.size, [rim] = style.size + 3 }) do
							part:SetSize(size / scale, size / scale)
							part:ClearAllPoints()
							part:SetPoint("CENTER", canvas, "TOPLEFT", x, y)
							part:Show()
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
	for i = used + 1, #dots do
		dots[i]:Hide()
		rims[i]:Hide()
	end
	for i = labels + 1, #marks do marks[i]:Hide() end
end
