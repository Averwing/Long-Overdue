-- Skin.lua: the look. Artwork, fonts and every kind of button in one place.
local ADDON, ns = ...
local S = {}
ns.S = S
local PATH = "Interface\\AddOns\\" .. ADDON .. "\\"
-- name = x, y, width, height in Textures/Atlas.tga (1024 x 1024)
local R = {
	banner = { 206, 786, 200, 96 },
	brass = { 2, 686, 200, 96 },
	card = { 2, 2, 579, 429 },
	check_off = { 954, 786, 52, 52 },
	check_on = { 912, 2, 52, 52 },
	field = { 614, 686, 200, 96 },
	gone = { 818, 686, 200, 96 },
	green = { 206, 686, 200, 96 },
	i_bag = { 54, 886, 48, 48 },
	i_bank = { 106, 886, 48, 48 },
	i_marked = { 158, 886, 48, 48 },
	i_missing = { 2, 886, 48, 48 },
	i_turned = { 968, 2, 48, 48 },
	lens = { 314, 886, 44, 44 },
	mini = { 2, 438, 128, 128 },
	minus = { 490, 886, 40, 40 },
	niche = { 882, 438, 104, 104 },
	paper = { 410, 686, 200, 96 },
	pin = { 588, 262, 128, 128 },
	pin_fav = { 852, 262, 128, 128 },
	pin_help = { 720, 262, 128, 128 },
	plaque = { 2, 786, 200, 96 },
	plus = { 534, 886, 40, 40 },
	ring = { 588, 2, 320, 256 },
	slot = { 838, 438, 40, 108 },
	spine1 = { 894, 570, 40, 108 },
	spine2 = { 938, 570, 40, 108 },
	spine3 = { 794, 438, 40, 108 },
	st_bag = { 438, 438, 352, 112 },
	st_bank = { 2, 570, 320, 112 },
	st_marked = { 326, 570, 300, 112 },
	st_missing = { 630, 570, 260, 112 },
	st_turned = { 134, 438, 300, 112 },
	star_off = { 262, 886, 48, 48 },
	star_on = { 210, 886, 48, 48 },
	tab_off = { 634, 786, 220, 80 },
	tab_on = { 410, 786, 220, 80 },
	tag = { 362, 886, 60, 40 },
	tag_on = { 426, 886, 60, 40 },
	thumb = { 858, 786, 28, 80 },
	x = { 890, 786, 60, 60 },
}
S.INK, S.RED, S.GREEN = { 0.18, 0.1, 0.05 }, { 0.62, 0.12, 0.08 }, { 0.09, 0.4, 0.24 }
S.CREAM, S.GOLD, S.DIM = { 0.98, 0.93, 0.8 }, { 1, 0.84, 0.46 }, { 0.62, 0.58, 0.47 }

local function Smooth(texture)
	if texture.SetSnapToPixelGrid then
		texture:SetSnapToPixelGrid(false)
		texture:SetTexelSnappingBias(0)
	end
	return texture
end
local function Crop(texture, file, x, y, w, h)
	texture:SetTexture(PATH .. "Textures\\" .. file)
	texture:SetTexCoord(x / 1024, (x + w) / 1024, y / 1024, (y + h) / 1024)
	return Smooth(texture)
end
function S.Art(texture, key)
	local r = R[key]
	return Crop(texture, "Atlas", r[1], r[2], r[3], r[4])
end
function S.Put(parent, key, w, h, layer, level)
	local texture = S.Art(parent:CreateTexture(nil, layer or "ARTWORK", nil, level), key)
	texture:SetSize(w or R[key][3] / 2, h or w or R[key][4] / 2)
	return texture
end
function S.Window(texture) return Crop(texture, "Library", 0, 0, 1024, 705) end
-- One of the 64 turns of the 3D arrow. angle: radians, counter-clockwise, 0 is straight ahead.
function S.Arrow(texture, angle)
	local turn = math.floor(angle / (2 * math.pi) * 64 + 0.5) % 64
	return Crop(texture, "Arrow", turn % 8 * 128, math.floor(turn / 8) * 128, 128, 128)
end
local CELL = 146
local worn = setmetatable({}, { __mode = "k" }) -- who is drawn on which texture
function S.Mascot(texture, index)
	worn[texture] = index
	index = index - 1
	local holiday = ns.Holiday()
	return Crop(texture, holiday and holiday.sheet or "Mascots", index % 7 * CELL, math.floor(index / 7) * CELL, CELL, CELL)
end
-- Call this before drawing something else on a texture that had a mascot.
function S.Unmascot(texture) worn[texture] = nil end
-- Draws every mascot again, after the holiday changed.
function S.Redress()
	local all = {}
	for texture, index in pairs(worn) do all[texture] = index end
	for texture, index in pairs(all) do S.Mascot(texture, index) end
end

-- A frame drawn from nine pieces, so its corners keep their shape at any size.
function S.Nine(frame, key, cap)
	cap = cap or 10
	local pieces = {}
	for row = 1, 3 do
		for col = 1, 3 do
			local texture = Smooth(frame:CreateTexture(nil, "BACKGROUND"))
			local x1, x2 = col == 3 and -cap or col == 2 and cap or 0, col == 1 and cap or col == 2 and -cap or 0
			local y1, y2 = row == 3 and cap or row == 2 and -cap or 0, row == 1 and -cap or row == 2 and cap or 0
			texture:SetPoint("TOPLEFT", frame, (row == 3 and "BOTTOM" or "TOP") .. (col == 3 and "RIGHT" or "LEFT"), x1, y1)
			texture:SetPoint("BOTTOMRIGHT", frame, (row == 1 and "TOP" or "BOTTOM") .. (col == 1 and "LEFT" or "RIGHT"), x2, y2)
			pieces[#pieces + 1] = texture
		end
	end
	function frame.Look(which)
		local r, c = R[which], cap * 2
		local xs = { r[1], r[1] + c, r[1] + r[3] - c, r[1] + r[3] }
		local ys = { r[2], r[2] + c, r[2] + r[4] - c, r[2] + r[4] }
		for i, texture in ipairs(pieces) do
			local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
			Crop(texture, "Atlas", xs[col], ys[row], xs[col + 1] - xs[col], ys[row + 1] - ys[row])
		end
	end
	frame.Look(key)
	return frame
end

-- Our lettering covers western alphabets. Other languages get the game's own font.
local OURS = not ({ ruRU = true, koKR = true, zhCN = true, zhTW = true })[GetLocale()]
-- style: "head" (calligraphy), "card" (typewriter) or nil for the game's font
function S.SetFont(object, size, style, flags)
	if style and OURS then
		object:SetFont(PATH .. (style == "head" and "Fonts\\Heading.ttf" or "Fonts\\Card.ttf"), size, flags or "")
	end
	if not (style and OURS) or not object:GetFont() then object:SetFont(STANDARD_TEXT_FONT, size - 1, flags or "") end
end
function S.Text(parent, size, color, style, justify, flags)
	local text = parent:CreateFontString(nil, "OVERLAY")
	S.SetFont(text, size, style, flags)
	text:SetTextColor(color[1], color[2], color[3])
	text:SetJustifyH(justify or "LEFT")
	if color[1] > 0.6 and color[2] > 0.4 then
		text:SetShadowColor(0, 0, 0, 1)
		text:SetShadowOffset(1, -1)
	end
	return text
end

-- look: "brass" (main action), "green" or "paper"
function S.Button(parent, label, w, h, func, look, size)
	look = look or "green"
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(w, h)
	S.Nine(button, look, math.min(10, math.floor(h / 3)))
	button.label = S.Text(button, size or 15, look == "green" and S.CREAM or S.INK, "head", "CENTER")
	button.label:SetPoint("CENTER", 0, 1)
	button.label:SetText(label)
	local glow = button:CreateTexture(nil, "HIGHLIGHT")
	glow:SetPoint("TOPLEFT", 3, -3)
	glow:SetPoint("BOTTOMRIGHT", -3, 3)
	glow:SetColorTexture(1, 0.95, 0.7, 0.2)
	button:SetScript("OnClick", func)
	button:SetScript("OnMouseDown", function(self) self.label:SetPoint("CENTER", 0, 0) end)
	button:SetScript("OnMouseUp", function(self) self.label:SetPoint("CENTER", 0, 1) end)
	function button.Allow(on)
		button:SetEnabled(on)
		button.Look(on and look or "gone")
		button.label:SetAlpha(on and 1 or 0.5)
	end
	return button
end
function S.IconButton(parent, key, size, func, tip)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(size, size)
	button.art = S.Put(button, key, size)
	button.art:SetAllPoints()
	local glow = S.Put(button, key, size, size, "HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0.35)
	button:SetScript("OnClick", func)
	if tip then
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(tip)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return button
end

-- A list that scrolls with the mouse wheel or its brass handle. build(row) runs once per row, fill(row, data) on every change.
function S.List(parent, rowHeight, visible, kind, build, fill)
	local list = CreateFrame("Frame", nil, parent)
	list:SetHeight(rowHeight * visible)
	local rows, data, offset = {}, {}, 0
	local thumb = CreateFrame("Button", nil, list)
	thumb:SetSize(12, 40)
	S.Put(thumb, "thumb"):SetAllPoints()
	local function Range() return math.max(0, #data - visible) end
	local function Draw()
		offset = math.max(0, math.min(offset, Range()))
		for i = 1, visible do
			local row, item = rows[i], data[i + offset]
			if item and not row then
				row = CreateFrame(kind, nil, list)
				row:SetHeight(rowHeight)
				row:SetPoint("TOPLEFT", 0, -(i - 1) * rowHeight)
				row:SetPoint("RIGHT", list, "RIGHT", -16, 0)
				build(row)
				rows[i] = row
			end
			if row then
				row:SetShown(item ~= nil)
				if item then fill(row, item) end
			end
		end
		thumb:SetShown(Range() > 0)
		if Range() > 0 then thumb:SetPoint("TOPRIGHT", 0, -(list:GetHeight() - 40) * offset / Range()) end
	end
	function list.SetRows(new)
		data = new
		Draw()
	end
	function list.Reveal(test)
		for i, item in ipairs(data) do
			if test(item) then
				if i <= offset or i > offset + visible then offset = i - math.floor(visible / 2) end
				return Draw()
			end
		end
	end
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * math.max(1, math.floor(visible / 5))
		Draw()
	end)
	thumb:SetScript("OnMouseDown", function(self)
		self:SetScript("OnUpdate", function()
			local _, y = GetCursorPosition()
			local top = list:GetTop() - y / list:GetEffectiveScale() - 20
			offset = math.floor(top / (list:GetHeight() - 40) * Range() + 0.5)
			Draw()
		end)
	end)
	thumb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
	thumb:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
	return list
end

-- Lets a window be dragged by the handle (itself if none) and remembers where it was put.
function ns.Movable(frame, key, handle)
	handle = handle or frame
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		frame.dragging = true
		frame:StartMoving()
	end)
	handle:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		frame.dragging = nil
		local point, _, to, x, y = frame:GetPoint()
		ns.db.spots = ns.db.spots or {}
		ns.db.spots[key] = { point, to, x, y }
	end)
	local spot = ns.db.spots and ns.db.spots[key]
	if spot then
		frame:ClearAllPoints()
		frame:SetPoint(spot[1], UIParent, spot[2], spot[3], spot[4])
	end
end
