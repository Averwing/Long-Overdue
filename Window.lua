-- Window.lua: the library. A shelf that fills as you turn books in, a catalogue of every book and a card for the one you pick.
local _, ns = ...
local S = ns.S

local window, selected
local searchText = ""

-- Filters -------------------------------------------------------------------
-- Stored as "hidden" flags so that a new character starts with the defaults below.
local FILTERS = {
	{ key = "hideMissing", text = "Missing" },
	{ key = "hideCollected", text = "Collected (bags, bank, marked)" },
	{ key = "hideTurned", text = "Turned in" },
	{ key = "hideUnusable", text = "Other faction and unavailable", default = true },
}
local function FilterOn(filter)
	local value = ns.char.filters[filter.key]
	if value == nil then value = filter.default or false end
	return value
end
local function Visible(book)
	local state = ns.State(book)
	if searchText ~= "" then
		local haystack = (ns.BookName(book) .. " " .. book.name .. " " .. book.hint)
		for _, loc in ipairs(book.locs) do haystack = haystack .. " " .. ns.ZoneName(loc.map) end
		return haystack:lower():find(searchText, 1, true) ~= nil
	end
	if ns.char.filters.favoritesOnly and not ns.char.favorites[book.id] then return false end
	if FilterOn(FILTERS[4]) and not ns.IsUsable(book) and state ~= "turned" then return false end
	if state == "missing" then return not FilterOn(FILTERS[1]) end
	if state == "turned" then return not FilterOn(FILTERS[3]) end
	return not FilterOn(FILTERS[2])
end

-- Builds the flat list: continent, zone, then books. Your faction's home continent first.
function ns.BuildList()
	local continents = {
		{ key = "EK", name = ns.ZoneName(1415), zones = {} },
		{ key = "K", name = ns.ZoneName(1414), zones = {} },
	}
	if ns.faction == "Horde" then continents[1], continents[2] = continents[2], continents[1] end
	local zoneByMap = {}
	for _, book in ipairs(ns.books) do
		if Visible(book) then
			local zone = zoneByMap[book.map]
			if not zone then
				zone = { name = ns.ZoneName(book.map), books = {} }
				zoneByMap[book.map] = zone
				local key = ns.KALIMDOR[book.map] and "K" or "EK"
				for _, continent in ipairs(continents) do
					if continent.key == key then table.insert(continent.zones, zone) end
				end
			end
			table.insert(zone.books, book)
		end
	end
	local rows = {}
	for _, continent in ipairs(continents) do
		if #continent.zones > 0 then
			local total = 0
			for _, zone in ipairs(continent.zones) do total = total + #zone.books end
			local closed = ns.char.collapsed[continent.key] and searchText == ""
			rows[#rows + 1] = { kind = "continent", key = continent.key, text = continent.name, count = total, closed = closed }
			if not closed then
				table.sort(continent.zones, function(a, b) return a.name < b.name end)
				for _, zone in ipairs(continent.zones) do
					for i, book in ipairs(zone.books) do
						rows[#rows + 1] = { kind = "book", book = book, zone = i == 1 and zone.name or nil }
					end
				end
			end
		end
	end
	return rows
end

local function ItemClick(itemID)
	local _, link = C_Item.GetItemInfo(itemID)
	if link and IsModifiedClick() then return HandleModifiedItemClick(link) end
end

-- Sharing -------------------------------------------------------------------
function ns.ShareText(book)
	local _, link = C_Item.GetItemInfo(book.id)
	local loc = ns.NearestLoc(book)
	local text = string.format("%s: %s %s.", link or ns.BookName(book), ns.ZoneName(loc.map), ns.Coords(loc))
	if #text + #book.hint + 1 <= 250 then text = text .. " " .. book.hint end
	return text
end
local function ShareMenu(owner)
	local book = selected
	if not book then return end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle("Share this book")
		local function Option(label, chatType, target)
			root:CreateButton(label, function()
				C_ChatInfo.SendChatMessage(ns.ShareText(book), chatType, nil, target)
			end)
		end
		Option("Say", "SAY")
		if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
			Option("Instance", "INSTANCE_CHAT")
		elseif IsInRaid() then
			Option("Raid", "RAID")
		elseif IsInGroup() then
			Option("Party", "PARTY")
		end
		if IsInGuild() then Option("Guild", "GUILD") end
		if UnitIsPlayer("target") then
			local name = GetUnitName("target", true)
			if name and not ns.IsSecret(name) then Option("Whisper " .. name, "WHISPER", name) end
		end
	end)
end

-- Catalogue rows -------------------------------------------------------------
local function BuildRow(row)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetPoint("TOPLEFT", 0, -1)
	row.bg:SetPoint("BOTTOMRIGHT", 0, 0)
	local glow = row:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints(row.bg)
	glow:SetColorTexture(1, 0.85, 0.45, 0.14)
	row.icon = S.Put(row, "i_missing", 18)
	row.icon:SetPoint("LEFT", 5, 0)
	row.zone = S.Text(row, 13, S.DIM, "head", "RIGHT")
	row.zone:SetPoint("RIGHT", -6, 0)
	row.zone:SetWidth(122)
	row.zone:SetWordWrap(false)
	row.name = S.Text(row, 14, S.CREAM)
	row.name:SetPoint("LEFT", 29, 0)
	row.name:SetPoint("RIGHT", row.zone, "LEFT", -4, 0)
	row.name:SetWordWrap(false)
	row.head = S.Text(row, 16, S.GOLD, "head")
	row.head:SetPoint("LEFT", 29, 0)
	-- To the left, so it never covers the card.
	local function Tip()
		local book = row.data.book
		GameTooltip:SetOwner(row, "ANCHOR_LEFT")
		ns.FillTooltip(GameTooltip, book, nil, (book == selected and "" or "Click: open its card   ")
			.. "Right-click: guide me there   Shift-click: link in chat")
	end
	row:SetScript("OnClick", function(self, button)
		local data = self.data
		if data.kind == "continent" then
			ns.char.collapsed[data.key] = not ns.char.collapsed[data.key] or nil
			ns.Fire("WINDOW")
		elseif IsShiftKeyDown() then
			ItemClick(data.book.id)
		elseif button == "RightButton" then
			ns.SetWaypoint((ns.NearestLoc(data.book)))
		else
			selected = data.book
			ns.Fire("WINDOW")
			Tip()
		end
	end)
	row:SetScript("OnEnter", function(self)
		if self.data.kind == "book" then
			Tip()
		end
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local function FillRow(row, data)
	row.data = data
	local isHead = data.kind == "continent"
	row.head:SetShown(isHead)
	row.name:SetShown(not isHead)
	if isHead then
		row.bg:SetColorTexture(0.42, 0.27, 0.13, 0.75)
		S.Art(row.icon, data.closed and "plus" or "minus")
		row.head:SetText(data.text)
		row.zone:SetText(data.count .. " books")
		return
	end
	local book, state = data.book, ns.State(data.book)
	if book == selected then row.bg:SetColorTexture(0.85, 0.64, 0.25, 0.32) else row.bg:SetColorTexture(1, 1, 1, book.index % 2 * 0.025) end
	S.Art(row.icon, "i_" .. state)
	row.name:SetText((ns.char.favorites[book.id] and "|cff5fc8f0*|r " or "") .. ns.BookName(book))
	local color = (state == "turned" or not ns.IsUsable(book)) and S.DIM or S.CREAM
	row.name:SetTextColor(color[1], color[2], color[3])
	row.zone:SetText(data.zone or "")
end

-- Books page ----------------------------------------------------------------
local STAMP = { turned = 150, bag = 176, bank = 160, marked = 150, missing = 130 }

local function BuildCard(page)
	local card = CreateFrame("Frame", nil, page)
	card:SetSize(380, 282)
	card:SetPoint("TOPLEFT", window, "TOPLEFT", 485, -144)
	S.Put(card, "card", nil, nil, "BACKGROUND"):SetAllPoints()
	card.name = S.Text(card, 20, S.INK, "head")
	card.name:SetPoint("TOPLEFT", 18, -12)
	card.name:SetSize(308, 56)
	card.name:SetJustifyV("MIDDLE")
	card.star = S.IconButton(card, "star_off", 26, function()
		ns.char.favorites[selected.id] = not ns.char.favorites[selected.id] or nil
		ns.Fire("UPDATE")
	end, "Favorite")
	card.star:SetPoint("TOPRIGHT", -16, -26)
	card.body = S.Text(card, 13, S.INK, "card")
	card.body:SetPoint("TOPLEFT", 18, -84)
	card.body:SetWidth(346)
	card.body:SetJustifyV("TOP")
	card.body:SetSpacing(5)
	card.stamp = card:CreateTexture(nil, "OVERLAY")
	card.stamp:SetPoint("BOTTOMRIGHT", -10, 42)
	card.stamp:SetAlpha(0.9)
	-- Lumen keeps watch from the corner of every book's card
	local lamp = CreateFrame("Frame", nil, card)
	lamp:SetSize(58, 58)
	lamp:SetPoint("BOTTOMLEFT", 16, 41)
	lamp:EnableMouse(true)
	lamp.art = lamp:CreateTexture(nil, "ARTWORK")
	lamp.art:SetAllPoints()
	S.Mascot(lamp.art, ns.LUMEN)
	lamp:SetScript("OnEnter", function(self)
		local name, line = ns.Mascot()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(name, 1, 0.82, 0)
		GameTooltip:AddLine(line, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	lamp:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local last
	local function Button(label, width, look, func)
		local button = S.Button(card, label, width, 26, func, look, 14)
		if last then button:SetPoint("LEFT", last, "RIGHT", 5, 0) else button:SetPoint("BOTTOMLEFT", 14, 13) end
		last = button
		return button
	end
	Button("Guide me", 98, "brass", function() ns.SetWaypoint((ns.NearestLoc(selected))) end)
	Button("Map", 66, "green", function() ns.ShowOnMap((ns.NearestLoc(selected))) end)
	Button("Share", 70, "green", ShareMenu)
	card.mark = Button("I have it", 103, "green", function() ns.ToggleMark(selected) end)

	function card.Fill()
		local book, state = selected, ns.State(selected)
		card.name:SetText(ns.BookName(book))
		S.Art(card.star.art, ns.char.favorites[book.id] and "star_on" or "star_off")
		S.Art(card.stamp, "st_" .. state)
		card.stamp:SetSize(STAMP[state], 56)
		local lines = {}
		for _, loc in ipairs(book.locs) do
			if not loc.alt then lines[#lines + 1] = "|cff8f1a10" .. ns.ZoneName(loc.map) .. "  " .. ns.Coords(loc) .. "|r" end
		end
		lines[#lines + 1] = book.hint
		if book.faction then
			lines[#lines + 1] = "|cff8f1a10" .. book.faction .. " only.|r"
		else
			lines[#lines + 1] = "Level: about " .. book.level
		end
		local npc = state == "bag" and not book.status and ns.librarians[ns.faction] and ns.librarians[ns.faction][book.senior and 2 or 1]
		if ns.char.handed[book.id] then
			lines[#lines + 1] = "Returned " .. date("%Y-%m-%d", ns.char.handed[book.id])
		elseif npc then
			lines[#lines + 1] = "Return to " .. npc.name
		elseif ns.char.found[book.id] then
			lines[#lines + 1] = "Found " .. date("%Y-%m-%d", ns.char.found[book.id])
		end
		card.body:SetText(table.concat(lines, "\n"))
		card.mark.label:SetText(state == "marked" and "Don't have it" or "I have it")
		card.mark.Allow(state == "missing" or state == "marked")
	end
	return card
end

-- The book's mascot under its card, with a slip of paper for what it says.
local function BuildMascot(page)
	local corner = CreateFrame("Frame", nil, page)
	corner:SetSize(380, 126)
	corner:SetPoint("TOPLEFT", window, "TOPLEFT", 485, -432)
	corner.art = corner:CreateTexture(nil, "OVERLAY")
	corner.art:SetSize(126, 126)
	corner.art:SetPoint("TOPLEFT", 2, 0)
	local slip = S.Nine(CreateFrame("Frame", nil, corner), "paper")
	slip:SetPoint("TOPLEFT", 130, -18)
	slip:SetSize(240, 88)
	corner.name = S.Text(slip, 19, S.RED, "head")
	corner.name:SetPoint("TOPLEFT", 14, -10)
	corner.line = S.Text(slip, 13, S.INK, "card")
	corner.line:SetPoint("TOPLEFT", 14, -34)
	corner.line:SetWidth(212)
	corner.line:SetSpacing(3)
	function corner.Say(book, extra)
		local name, line, index = ns.Mascot(book)
		S.Mascot(corner.art, index)
		corner.art:SetDesaturated(false)
		corner.name:SetText(name)
		corner.line:SetText(extra or line)
	end
	return corner
end

local function BuildBooksPage()
	local page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()

	local field = S.Nine(CreateFrame("Frame", nil, page), "field", 8)
	field:SetPoint("TOPLEFT", 40, -187)
	field:SetSize(300, 28)
	local lens = S.Put(field, "lens", 16)
	lens:SetPoint("LEFT", 8, 0)
	page.search = CreateFrame("EditBox", nil, field)
	page.search:SetPoint("TOPLEFT", 30, -3)
	page.search:SetPoint("BOTTOMRIGHT", -24, 3)
	page.search:SetAutoFocus(false)
	S.SetFont(page.search, 14, "card")
	page.search:SetTextColor(S.INK[1], S.INK[2], S.INK[3])
	local prompt = S.Text(field, 14, { 0.5, 0.42, 0.3 }, "card")
	prompt:SetPoint("LEFT", 31, 0)
	prompt:SetText("Search books and zones")
	local clear = S.IconButton(field, "x", 18, function()
		page.search:SetText("")
		page.search:ClearFocus()
	end)
	clear:SetPoint("RIGHT", -5, 0)
	clear:Hide()
	page.search:SetScript("OnEscapePressed", page.search.ClearFocus)
	page.search:SetScript("OnEnterPressed", page.search.ClearFocus)
	page.search:SetScript("OnTextChanged", function(self)
		searchText = strtrim(self:GetText()):lower()
		prompt:SetShown(self:GetText() == "")
		clear:SetShown(self:GetText() ~= "")
		ns.Fire("WINDOW")
	end)

	page.filter = S.Button(page, "Filter", 108, 28, function(self)
		MenuUtil.CreateContextMenu(self, function(_, root)
			root:CreateTitle("Show")
			for _, filter in ipairs(FILTERS) do
				root:CreateCheckbox(filter.text, function() return not FilterOn(filter) end, function()
					ns.char.filters[filter.key] = not FilterOn(filter)
					ns.Fire("WINDOW")
				end)
			end
			root:CreateCheckbox("Favorites only", function() return ns.char.filters.favoritesOnly == true end, function()
				ns.char.filters.favoritesOnly = not ns.char.filters.favoritesOnly
				ns.Fire("WINDOW")
			end)
		end)
	end, "green", 14)
	page.filter:SetPoint("LEFT", field, "RIGHT", 6, 0)

	page.list = S.List(page, 24, 14, "Button", BuildRow, FillRow)
	page.list:SetPoint("TOPLEFT", 40, -219)
	page.list:SetWidth(424)
	page.empty = S.Text(page, 14, S.DIM, "card", "CENTER")
	page.empty:SetPoint("CENTER", page.list)
	page.empty:SetWidth(300)
	page.empty:SetText("Nothing on this shelf. Try another search or filter.")
	page.card = BuildCard(page)
	page.mascot = BuildMascot(page)

	function page.Refresh()
		local rows = ns.BuildList()
		if not selected then
			for _, row in ipairs(rows) do
				if row.book and ns.IsNeeded(row.book) then selected = row.book break end
			end
			selected = selected or ns.books[1]
		end
		page.list.SetRows(rows)
		page.empty:SetShown(#rows == 0)
		page.card.Fill()
		local needs = ns.GroupNeeds(selected)
		page.mascot.Say(selected, #needs > 0 and ("Still needed by " .. table.concat(needs, ", ") .. "!") or nil)
	end
	return page
end

-- A page as wide as the window, for rewards and the group.
local function WidePage()
	local page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	local back = S.Nine(CreateFrame("Frame", nil, page), "plaque")
	back:SetPoint("TOPLEFT", 28, -176)
	back:SetPoint("BOTTOMRIGHT", -30, 58)
	local cover = S.Nine(CreateFrame("Frame", nil, page), "plaque")
	cover:SetPoint("TOPLEFT", 476, -134)
	cover:SetPoint("TOPRIGHT", -30, -134)
	cover:SetHeight(44)
	page.note = S.Text(cover, 14, S.CREAM, "card", "CENTER")
	page.note:SetPoint("CENTER")
	page.note:SetWidth(370)
	page.back = back
	return page
end

-- Rewards page --------------------------------------------------------------
function ns.RewardStatus(reward)
	if C_QuestLog.IsQuestFlaggedCompleted(reward.quest) then return "claimed", "Claimed" end
	local turned = ns.Counts()
	if turned < reward.count then
		return "locked", string.format("%d more to turn in", reward.count - turned)
	end
	if UnitLevel("player") < reward.level then return "level", "Requires level " .. reward.level end
	return "ready", "Ready to claim!"
end
local function BuildRewardsPage()
	local page = WidePage()
	page.note:SetText("Turn in books, then pick one reward from each row.")
	local cards = {}
	for i, reward in ipairs(ns.rewards) do
		local card = S.Nine(CreateFrame("Frame", nil, page.back), "paper")
		card:SetPoint("TOPLEFT", 12, -12 - (i - 1) * 91)
		card:SetPoint("RIGHT", -12, 0)
		card:SetHeight(86)
		card.count = S.Text(card, 30, S.RED, "head", "CENTER")
		card.count:SetPoint("TOPLEFT", 10, -12)
		card.count:SetWidth(76)
		card.count:SetText(reward.count)
		local small = S.Text(card, 13, S.INK, "card", "CENTER")
		small:SetPoint("TOPLEFT", 10, -48)
		small:SetWidth(76)
		small:SetText("books")
		card.status = S.Text(card, 15, S.INK, "head", "CENTER")
		card.status:SetPoint("RIGHT", -12, 0)
		card.status:SetWidth(120)
		for j, item in ipairs(reward.items) do
			local button = CreateFrame("Button", nil, card)
			button:SetSize(198, 60)
			button:SetPoint("LEFT", 92 + (j - 1) * 202, 0)
			local niche = S.Put(button, "niche", 48, 48, "BORDER")
			niche:SetPoint("LEFT", 4, 0)
			local icon = button:CreateTexture(nil, "ARTWORK")
			icon:SetSize(38, 38)
			icon:SetPoint("CENTER", niche)
			icon:SetTexture(C_Item.GetItemIconByID(item[1]) or 134400)
			icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			button.name = S.Text(button, 13, S.INK, "card")
			button.name:SetPoint("LEFT", niche, "RIGHT", 8, 0)
			button.name:SetPoint("RIGHT", -2, 0)
			button:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetItemByID(item[1])
				GameTooltip:Show()
			end)
			button:SetScript("OnLeave", function() GameTooltip:Hide() end)
			button:SetScript("OnClick", function() ItemClick(item[1]) end)
			card[j] = button
		end
		cards[i] = card
	end
	function page.Refresh()
		for i, reward in ipairs(ns.rewards) do
			local status, text = ns.RewardStatus(reward)
			local color = (status == "claimed" or status == "ready") and S.GREEN or S.INK
			cards[i].status:SetText(text)
			cards[i].status:SetTextColor(color[1], color[2], color[3])
			cards[i].Look(status == "locked" and "field" or "paper")
			for j, item in ipairs(reward.items) do
				cards[i][j].name:SetText(C_Item.GetItemNameByID(item[1]) or item[2])
			end
		end
	end
	return page
end

-- Group and Characters pages -------------------------------------------------
local function BuildMember(row)
	S.Nine(row, "banner")
	row.name = S.Text(row, 17, S.GOLD, "head")
	row.name:SetPoint("TOPLEFT", 14, -8)
	row.info = S.Text(row, 13, S.CREAM, "card", "RIGHT")
	row.info:SetPoint("TOPRIGHT", -14, -10)
	row.icons = {}
	for i, book in ipairs(ns.books) do
		local icon = CreateFrame("Frame", nil, row)
		icon:SetSize(36, 36)
		icon:SetPoint("TOPLEFT", 12 + ((i - 1) % 20) * 39, -28 - math.floor((i - 1) / 20) * 36)
		icon.texture = icon:CreateTexture(nil, "ARTWORK")
		icon.texture:SetAllPoints()
		S.Mascot(icon.texture, i)
		icon:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(ns.BookName(book), 1, 0.82, 0)
			GameTooltip:AddLine(self.text, 1, 1, 1)
			if row.mine then GameTooltip:AddLine("Click: open its card", 0.4, 0.9, 0.4) end
			GameTooltip:Show()
		end)
		icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
		icon:SetScript("OnMouseUp", function()
			if row.mine then
				GameTooltip:Hide()
				ns.OpenBook(book)
			end
		end)
		row.icons[i] = icon
	end
	row.forget = S.IconButton(row, "x", 18, function()
		GameTooltip:Hide()
		ns.ForgetCharacter(row.full)
	end, "Remove from this list. Log in with this character to bring it back.")
	row.forget:SetPoint("TOPRIGHT", -10, -7)
end
local function FillMember(row, data)
	row.mine, row.full = data.mine, data.full
	row.forget:SetShown(data.mine == true)
	row.info:SetPoint("TOPRIGHT", data.mine and -36 or -14, -10)
	row.name:SetText(ns.ClassColored(data.name, data.class))
	local turned, held, missing = 0, 0, 0
	for i, book in ipairs(ns.books) do
		local icon = row.icons[i]
		icon:SetShown(data.data ~= nil)
		if data.data then
			local state = ns.MemberState(data.data, book)
			if state == 2 then turned = turned + 1 elseif state == 1 then held = held + 1 end
			local usable = ns.IsUsable(book, data.data.faction)
			if state == 0 and usable then missing = missing + 1 end
			icon.texture:SetDesaturated(state == 0)
			icon:SetAlpha(state ~= 0 and 1 or (usable or not data.mine) and 0.3 or 0.08)
			icon.text = state == 2 and "Turned in" or state == 1 and "Collected" or book.status == "unavailable" and "Can't be found right now" or usable and "Missing" or "Not for their faction"
		end
	end
	if data.mine then
		row.info:SetText(string.format("Level %d: %d turned in, %d collected, %d missing", data.data.level or 0, turned, held, missing))
	elseif data.data then
		local version = data.data.version == ns.version and "" or ("   |cffffa040version " .. data.data.version .. "|r")
		row.info:SetText(string.format("%d turned in, %d collected%s", turned, held, version))
	else
		row.info:SetText("No Long Overdue data")
	end
end
local function BuildGroupPage()
	local page = WidePage()
	page.note:SetText("Which books does your group still need?")
	page.list = S.List(page.back, 120, 3, "Frame", BuildMember, FillMember)
	page.list:SetPoint("TOPLEFT", 10, -12)
	page.list:SetWidth(822)
	page.lamp = page.back:CreateTexture(nil, "ARTWORK")
	page.lamp:SetSize(150, 150)
	page.lamp:SetPoint("CENTER", 0, 50)
	S.Mascot(page.lamp, ns.LUMEN)
	page.empty = S.Text(page.back, 15, S.CREAM, "card", "CENTER")
	page.empty:SetPoint("CENTER", 0, -60)
	page.empty:SetWidth(460)
	page.empty:SetSpacing(4)
	function page.Refresh()
		local rows = ns.Roster()
		page.list.SetRows(rows)
		page.empty:SetShown(#rows == 0)
		page.lamp:SetShown(#rows == 0)
		page.empty:SetText(ns.db.groupSync and "It's quiet in here. Join a group, and members who also use Long Overdue will show up with the books they still need."
			or "Group sharing is turned off in the settings.")
	end
	return page
end

local function BuildCharactersPage()
	local page = WidePage()
	page.note:SetText("Which books do your other characters need?")
	page.list = S.List(page.back, 120, 3, "Frame", BuildMember, FillMember)
	page.list:SetPoint("TOPLEFT", 10, -12)
	page.list:SetWidth(822)
	page.lamp = page.back:CreateTexture(nil, "ARTWORK")
	page.lamp:SetSize(150, 150)
	page.lamp:SetPoint("CENTER", 0, 50)
	S.Mascot(page.lamp, ns.LUMEN)
	page.empty = S.Text(page.back, 15, S.CREAM, "card", "CENTER")
	page.empty:SetPoint("CENTER", 0, -60)
	page.empty:SetWidth(460)
	page.empty:SetSpacing(4)
	page.empty:SetText("Only one of you so far. Log in once with each of your other characters, and the books they still need will show up here.")
	function page.Refresh()
		local rows = ns.Characters()
		page.list.SetRows(rows)
		page.empty:SetShown(#rows == 0)
		page.lamp:SetShown(#rows == 0)
	end
	return page
end

-- The shelf along the top ----------------------------------------------------
-- One place for every book you can turn in. Colored spines are turned in, pale ones are collected.
local SPINES = { { 0.72, 0.2, 0.17 }, { 0.2, 0.42, 0.68 }, { 0.26, 0.55, 0.36 }, { 0.85, 0.62, 0.22 }, { 0.5, 0.32, 0.64 }, { 0.2, 0.56, 0.58 }, { 0.8, 0.42, 0.2 } }
local STEP = 21
local function BuildShelf()
	local shelf = CreateFrame("Frame", nil, window)
	shelf:SetPoint("TOPLEFT", 56, -54)
	shelf:SetSize(790, 56)
	shelf.slots, shelf.tags = {}, {}
	for i, reward in ipairs(ns.rewards) do
		local tag = S.Put(window, "tag", 28, 18, "OVERLAY", 1)
		tag:SetPoint("CENTER", shelf, "BOTTOMLEFT", reward.count * STEP, -7)
		local text = S.Text(window, 13, S.INK, "card", "CENTER")
		text:SetPoint("CENTER", tag, 0, 0)
		text:SetText(reward.count)
		shelf.tags[i] = tag
	end
	function shelf.Refresh()
		local rank = { turned = 1, bag = 2, bank = 2, marked = 2, missing = 3 }
		local order = {}
		for _, book in ipairs(ns.books) do
			if ns.IsUsable(book) or ns.State(book) == "turned" then order[#order + 1] = book end
		end
		table.sort(order, function(a, b)
			local ra, rb = rank[ns.State(a)], rank[ns.State(b)]
			if ra ~= rb then return ra < rb end
			return a.index < b.index
		end)
		for i = 1, math.max(#order, #shelf.slots) do
			local slot, book = shelf.slots[i], order[i]
			if not slot then
				slot = CreateFrame("Button", nil, shelf)
				slot:SetSize(20, 54)
				slot:SetPoint("BOTTOMLEFT", (i - 1) * STEP, 0)
				slot.art = S.Put(slot, "slot", 20, 54)
				slot.art:SetAllPoints()
				slot:SetScript("OnClick", function(self)
					ns.OpenBook(self.book)
					self:GetScript("OnEnter")(self) -- so the hint goes away right after the click
				end)
				slot:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
					ns.FillTooltip(GameTooltip, self.book, nil, not (window.tab == 1 and self.book == selected) and "Click: open its card" or nil)
				end)
				slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
				shelf.slots[i] = slot
			end
			slot:SetShown(book ~= nil)
			if book then
				slot.book = book
				local state = ns.State(book)
				local color = SPINES[book.index % #SPINES + 1]
				S.Art(slot.art, state == "missing" and "slot" or "spine" .. (book.index % 3 + 1))
				if state == "turned" then
					slot.art:SetVertexColor(color[1], color[2], color[3])
				elseif state == "missing" then
					slot.art:SetVertexColor(1, 1, 1)
				else
					slot.art:SetVertexColor(0.93, 0.87, 0.7)
				end
			end
		end
		local turned = ns.Counts()
		for i, reward in ipairs(ns.rewards) do S.Art(shelf.tags[i], turned >= reward.count and "tag_on" or "tag") end
	end
	return shelf
end

-- Window --------------------------------------------------------------------
local TABS = { { "Books", BuildBooksPage }, { "Rewards", BuildRewardsPage }, { "Group", BuildGroupPage }, { "Characters", BuildCharactersPage } }

-- The picture that greets you the first time you open the window ---------------
local function BuildWelcome()
	local page = S.Nine(CreateFrame("Frame", nil, window), "plaque")
	page:Hide()
	page:SetPoint("TOPLEFT", 28, -134)
	page:SetPoint("BOTTOMRIGHT", -30, 58)
	local title = S.Text(page, 30, S.GOLD, "head", "CENTER")
	title:SetPoint("TOP", 0, -16)
	title:SetText("Welcome to the library!")
	local intro = S.Text(page, 15, S.CREAM, "card", "CENTER")
	intro:SetPoint("TOP", 0, -56)
	intro:SetWidth(760)
	intro:SetText("Its books have wandered off all over Azeroth. Bring them home and earn rewards.")

	local function Column(x, name, text)
		local label = S.Text(page, 20, S.GOLD, "head", "CENTER")
		label:SetPoint("TOP", x, -214)
		label:SetText(name)
		local body = S.Text(page, 14, S.CREAM, "card", "CENTER")
		body:SetPoint("TOP", x, -242)
		body:SetWidth(236)
		body:SetSpacing(3)
		body:SetText(text)
	end
	local function Put(key, w, h, x, y, level)
		local texture = S.Put(page, key, w, h, "ARTWORK", level)
		texture:SetPoint("CENTER", page, "TOP", x, y)
		return texture
	end
	local function Cast(index, size, x, y, level)
		local texture = page:CreateTexture(nil, "ARTWORK", nil, level or 2)
		texture:SetSize(size, size)
		texture:SetPoint("CENTER", page, "TOP", x, y)
		S.Mascot(texture, index)
	end
	-- 1: a book hiding between map pins
	Put("pin", 50, 50, -346, -122, 1)
	Cast(6, 34, -346, -122)
	Put("pin_fav", 44, 44, -196, -114, 1)
	Cast(30, 30, -196, -114)
	Put("pin", 38, 38, -190, -176, 1)
	Cast(18, 26, -190, -176)
	Cast(31, 112, -270, -146)
	Column(-270, "1. Pick a book", "Choose one from the list, or spot its pin on your map.")
	-- 2: the navigator
	Put("ring", 160, 128, 0, -146, 1)
	local arrow = page:CreateTexture(nil, "ARTWORK", nil, 2)
	arrow:SetSize(104, 104)
	arrow:SetPoint("CENTER", page, "TOP", 0, -144)
	S.Arrow(arrow, 0)
	arrow:SetVertexColor(0.35, 0.95, 0.5)
	Column(0, "2. Follow the arrow", "It appears by itself near a book you need. Green means you're facing it.")
	-- 3: the librarian's lamp beside a filling shelf
	for i = 1, 4 do
		local spine = Put("spine" .. ((i - 1) % 3 + 1), 22, 60, 256 + i * 24, -164, 1)
		local color = SPINES[i]
		spine:SetVertexColor(color[1], color[2], color[3])
	end
	Cast(ns.LUMEN, 112, 226, -146)
	Column(270, "3. Hand it in", "Lumen the lamp marks your librarian. Rewards wait at 10, 20, 25 and 35 books.")

	-- A few of the books, waiting to be found
	for i, index in ipairs({ 3, 9, 15, 20, 21, 23, 29, 33, 36, 40 }) do
		Cast(index, 62, (i - 5.5) * 74, -334)
	end
	local go = S.Button(page, "Open my library", 170, 32, function() window.ShowWelcome(false) end, "brass")
	go:SetPoint("BOTTOM", 0, 14)
	return page
end
local function ShowWelcome(on)
	if on and not window.welcome then window.welcome = BuildWelcome() end
	if window.welcome then window.welcome:SetShown(on) end
	for i, tab in ipairs(window.tabs) do
		tab:SetShown(not on)
		window.pages[i]:SetShown(not on and i == window.tab)
	end
	if not on then ns.db.welcomed = true end
end

local function SelectTab(index)
	window.tab = index
	if window.welcome then window.welcome:Hide() end
	for _, tab in ipairs(window.tabs) do tab:Show() end
	for i, page in ipairs(window.pages) do
		page:SetShown(i == index)
		local tab = window.tabs[i]
		S.Art(tab.art, i == index and "tab_on" or "tab_off")
		local color = i == index and S.INK or S.CREAM
		tab.label:SetTextColor(color[1], color[2], color[3])
		tab.label:SetShadowColor(0, 0, 0, i == index and 0 or 1)
	end
	ns.Fire("WINDOW")
end

local function BuildWindow()
	window = CreateFrame("Frame", "LongOverdueFrame", UIParent)
	window:Hide()
	window:SetSize(900, 620)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:SetMovable(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, relative, x, y = self:GetPoint()
		ns.db.windowPos = { point, relative, x, y }
	end)
	local pos = ns.db.windowPos or { "CENTER", "CENTER", 0, 20 }
	window:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	table.insert(UISpecialFrames, "LongOverdueFrame") -- Escape closes it
	local art = S.Window(window:CreateTexture(nil, "BACKGROUND", nil, -8))
	art:SetAllPoints()

	local title = S.Text(window, 24, S.GOLD, "head", "CENTER")
	title:SetPoint("CENTER", window, "TOP", 0, -24)
	title:SetText("Long Overdue")
	local version = S.Text(window, 14, S.CREAM, "card")
	version:SetPoint("LEFT", window, "TOPLEFT", 64, -31)
	version:SetText("v" .. ns.version)
	window.how = S.Button(window, "How it works", 110, 24, function()
		ShowWelcome(not (window.welcome and window.welcome:IsShown()))
	end)
	window.how:SetPoint("LEFT", window, "TOPLEFT", 128, -31)
	window.ShowWelcome = ShowWelcome
	local close = S.IconButton(window, "x", 28, function() window:Hide() end)
	close:SetPoint("CENTER", window, "TOPRIGHT", -62, -33)

	window.shelf = BuildShelf()
	window.route = S.Button(window, "Start route", 120, 30, function() ns.ToggleRoute() end, "brass")
	window.route:SetPoint("BOTTOMLEFT", 62, 16)
	window.turnin = S.Button(window, "Find librarian", 130, 30, function()
		local npc = ns.Librarian()
		if npc then ns.SetWaypoint(npc) else ns.Print("Choose a faction first.") end
	end)
	window.turnin:SetPoint("LEFT", window.route, "RIGHT", 6, 0)
	window.settings = S.Button(window, "Settings", 100, 30, function() ns.OpenSettings() end)
	window.settings:SetPoint("BOTTOMRIGHT", -62, 16)
	window.talk = S.Button(window, "", 30, 30, function(self)
		MenuUtil.CreateContextMenu(self, function(_, root)
			root:CreateTitle("Talking books")
			root:CreateCheckbox("Speech bubbles", function() return ns.TalkShows("talkBubble") end,
				function() ns.ToggleTalk("talkBubble") end)
			root:CreateCheckbox("Voices", function() return ns.TalkShows("talkVoice") end,
				function() ns.ToggleTalk("talkVoice") end)
		end)
	end)
	window.talk:SetPoint("RIGHT", window.settings, "LEFT", -4, 0)
	local arrow = window.talk:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture("Interface\\ChatFrame\\ChatIcon-ScrollDown-Up")
	arrow:SetSize(28, 28)
	arrow:SetPoint("CENTER")
	window.talk:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Speech bubbles and voices")
		GameTooltip:Show()
	end)
	window.talk:SetScript("OnLeave", function() GameTooltip:Hide() end)
	window.count = S.Text(window, 15, S.CREAM, "card", "CENTER")
	window.count:SetPoint("CENTER", window, "BOTTOM", 78, 31)

	window.pages, window.tabs = {}, {}
	for i, info in ipairs(TABS) do
		window.pages[i] = info[2]()
		local tab = CreateFrame("Button", nil, window)
		tab:SetSize(104, 38)
		tab:SetPoint("TOPLEFT", 40 + (i - 1) * 108, -141)
		tab.art = S.Put(tab, "tab_off", nil, nil, "BACKGROUND")
		tab.art:SetAllPoints()
		tab.label = S.Text(tab, 17, S.CREAM, "head", "CENTER")
		tab.label:SetPoint("CENTER", 0, -1)
		tab.label:SetText(info[1])
		tab:SetScript("OnClick", function() SelectTab(i) end)
		window.tabs[i] = tab
	end
	window:SetScript("OnShow", function() ns.Fire("WINDOW") end)
	SelectTab(1)
end

local function Refresh()
	if not window or not window:IsShown() then return end
	local turned, held, usable = ns.Counts()
	window.count:SetText(string.format("%d of %d turned in, %d collected", turned, usable, held))
	window.route.label:SetText(ns.char.routeActive and "Stop route" or "Start route")
	window.shelf.Refresh()
	window.pages[window.tab].Refresh()
end
ns.On("UPDATE", Refresh)
ns.On("WINDOW", Refresh)

function ns.ToggleWindow()
	if not window then BuildWindow() end
	if not window:IsShown() and not ns.db.welcomed then ShowWelcome(true) end
	window:SetShown(not window:IsShown())
end
function ns.OpenBook(book)
	if not window then BuildWindow() end
	selected = book
	window:Show()
	SelectTab(1)
	window.pages[1].list.Reveal(function(row) return row.book == book end)
end

-- Button on the side of the Professions window ------------------------------
local side
local function AttachSide()
	if not ns.db.professionsButton then
		if side then side:Hide() end
		return
	end
	if not side then
		if not ProfessionsFrame then return end
		side = S.IconButton(ProfessionsFrame, "mini", 42, ns.ToggleWindow, "Long Overdue")
		side:SetPoint("BOTTOMLEFT", ProfessionsFrame, "BOTTOMRIGHT", 4, 24)
	end
	side:Show()
end
ns.On("LOGIN", AttachSide)
ns.On("SETTINGS", AttachSide)
ns.On("ADDON", function(name)
	if name == "Blizzard_Professions" then AttachSide() end
end)
