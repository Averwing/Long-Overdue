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
			for _, spot in ipairs(ns.WalkPath(a[1], a[2], a[3], b[2], b[3]) or {}) do full[#full + 1] = spot end
		end
	end
	return full
end

function ns.DrawPath(layer, mapID, scale, canvas)
	local used, labels = 0, 0
	local points = ns.db.mapPins and mapID and ns.PathPoints()
	if points then
		local width, height = canvas:GetWidth(), canvas:GetHeight()
		local carry = 0 -- how far into the next walking piece its first dot falls
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local x1, y1 = OnMap(mapID, a[1], a[2], a[3])
			local x2, y2 = OnMap(mapID, b[1], b[2], b[3])
			if x1 and x2 then
				local px, py = x1 * width, y1 * height
				local dx, dy = x2 * width - px, y2 * height - py
				local long = math.sqrt(dx * dx + dy * dy)
				local style = STYLE[a.ride and a.ride.kind or "walk"]
				-- A ride arcs over the map, always bulging upwards; walking goes straight.
				local bx, by = 0, 0
				if a.ride and long > 0 then
					local side = dx >= 0 and 1 or -1
					bx, by = side * dy / long * long * 0.22, -side * dx / long * long * 0.22
				end
				local spots = {}
				if a.ride then
					local steps = math.min(500, math.max(1, math.floor(long * 1.1 * scale / style.gap)))
					for step = 0, steps do spots[#spots + 1] = step / steps end
					carry = 0
				else
					local gap, d = style.gap / scale, carry
					while d <= long and #spots < 500 do
						spots[#spots + 1] = long > 0 and d / long or 0
						d = d + gap
					end
					carry = d - long
				end
				for _, t in ipairs(spots) do
					local x, y = px + dx * t + bx * 4 * t * (1 - t), py + dy * t + by * 4 * t * (1 - t)
					if x >= 0 and x <= width and y >= 0 and y <= height then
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
						for part, size in pairs({ [dot] = style.size, [rim] = style.size + 3 }) do
							part:SetSize(size / scale, size / scale)
							part:ClearAllPoints()
							part:SetPoint("CENTER", canvas, "TOPLEFT", x, -y)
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
