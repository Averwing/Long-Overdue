-- Desk.lua: at the librarian's. Says who takes what, and remembers a book the right one won't take.
local _, ns = ...

local function Offered()
	local offered = {}
	if C_GossipInfo then
		for _, list in ipairs({ C_GossipInfo.GetAvailableQuests() or {}, C_GossipInfo.GetActiveQuests() or {} }) do
			for _, quest in ipairs(list) do offered[quest.questID] = true end
		end
	end
	if GetNumAvailableQuests then
		for i = 1, GetNumAvailableQuests() do
			local questID = select(5, GetAvailableQuestInfo(i))
			if questID then offered[questID] = true end
		end
		for i = 1, GetNumActiveQuests() do offered[GetActiveQuestID(i)] = true end
	end
	return offered
end

local told = {}

-- A sign that stands while you're at the desk with books: who to click for each one.
local CLOSE = 15 -- yards
local sign
local function Sign()
	local list = ns.faction and ns.librarians[ns.faction]
	if not list then return end
	local near = false
	for _, npc in ipairs(list) do
		local dist = ns.Distance(npc)
		if dist and dist <= CLOSE then near = true end
	end
	local lines = {}
	if near then
		for _, npc in ipairs(list) do
			local names = {}
			for _, book in ipairs(ns.books) do
				if ns.ToHandIn(book) and ns.IsUsable(book) and ns.TakenBy(book) == npc then
					names[#names + 1] = ns.BookName(book)
				end
			end
			if #names > 0 then
				local job = npc.senior and " (mage trainer)" or " (librarian)"
				lines[#lines + 1] = "|cff9e1f14Click " .. npc.name .. job .. "|r\n" .. table.concat(names, "\n")
			end
		end
	end
	if sign and sign.dragging then return end
	if #lines == 0 then
		if sign then sign:Hide() end
		return
	end
	if not sign then
		sign = ns.S.Nine(CreateFrame("Frame", "LongOverdueDesk", UIParent), "paper")
		sign:SetFrameStrata("HIGH")
		sign:SetPoint("TOP", UIParent, "TOP", 0, -270)
		sign.text = ns.S.Text(sign, 15, ns.S.INK, "card", "CENTER")
		sign.text:SetPoint("TOP", 0, -14)
		sign.text:SetWidth(330)
		ns.Movable(sign, "desk")
		sign:Hide()
	end
	sign.text:SetText(table.concat(lines, "\n\n"))
	sign:SetSize(360, (sign.text.GetStringHeight and sign.text:GetStringHeight() or 80) + 28)
	sign:Show()
end

local ticker, wait = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.char then return end
	wait = 0.5
	Sign()
	if ns.LibrarianPlates then ns.LibrarianPlates() end
end)
ns.DeskTicker = ticker

-- Big words in the middle of the screen, for when it's the wrong person.
local function Shout(text)
	if RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
	end
	ns.Print(text)
end
local function Visit()
	local who = UnitName("npc")
	local list = ns.librarians[ns.faction]
	if not list or ns.IsSecret(who) or not who then return end
	local here
	for _, npc in ipairs(list) do
		if npc.name == who then here = npc end
	end
	if not here then return end
	local offered, changed = Offered(), false
	for _, book in ipairs(ns.books) do
		if ns.State(book) == "bag" and ns.IsUsable(book) then
			local npc = ns.TakenBy(book)
			if offered[book.quest] then
				if ns.char.refused[book.quest] then ns.char.refused[book.quest], changed = nil, true end
			elseif npc == here then
				if not ns.char.refused[book.quest] then
					ns.char.refused[book.quest], changed = true, true
					ns.Print(string.format("%s didn't offer to take %s, so I'll stop sending you after it. /overdue reset undoes that.",
						here.name, ns.BookName(book)))
				end
			elseif not told[book.quest] then
				told[book.quest] = true
				Shout(string.format("Wrong person! Give %s to %s, not %s.", ns.BookName(book), npc.name, here.name))
			end
		end
	end
	if changed then ns.Fire("UPDATE") end
end

-- A "!" over the librarian's head when their nameplate is showing. The game's own mark is hidden
-- if you have low level quests switched off, and add-ons can't turn that back on for one person.
local plates = {}
local function Mark(unit)
	local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit(unit)
	if not plate then return end
	local who = UnitName(unit)
	local wanted = false
	if not ns.IsSecret(who) and who then
		for _, book in ipairs(ns.books) do
			if ns.ToHandIn(book) and ns.IsUsable(book) and ns.TakenBy(book).name == who then wanted = true end
		end
	end
	if wanted and not plate.loMark then
		plate.loMark = plate:CreateTexture(nil, "OVERLAY")
		plate.loMark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
		plate.loMark:SetSize(28, 28)
		plate.loMark:SetPoint("BOTTOM", plate, "TOP", 0, 2)
	end
	if plate.loMark then plate.loMark:SetShown(wanted) end
end
local heads = CreateFrame("Frame")
pcall(heads.RegisterEvent, heads, "NAME_PLATE_UNIT_ADDED")
pcall(heads.RegisterEvent, heads, "NAME_PLATE_UNIT_REMOVED")
heads:SetScript("OnEvent", function(_, event, unit)
	if not unit then return end
	if event == "NAME_PLATE_UNIT_ADDED" then
		plates[unit] = true
		if ns.char then Mark(unit) end
	else
		plates[unit] = nil
		local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit(unit)
		if plate and plate.loMark then plate.loMark:Hide() end -- the game reuses nameplates
	end
end)
ns.On("UPDATE", function()
	for unit in pairs(plates) do Mark(unit) end
end)
ns.Heads = heads

-- The "!" needs a nameplate to sit on, and friendly ones are usually off. They're switched on
-- while you stand by a librarian with a book for them, then put back the way you had them.
local PLATES = { "nameplateShowFriends", "nameplateShowFriendlyNPCs" }
local BY = 30 -- yards
local function Plates()
	if not (GetCVar and SetCVar) or InCombatLockdown() then return end
	local near = false
	local list = ns.faction and ns.librarians[ns.faction] or {}
	for _, book in ipairs(ns.books) do
		if ns.ToHandIn(book) and ns.IsUsable(book) then
			local npc = ns.TakenBy(book)
			local dist = npc and ns.Distance(npc)
			if dist and dist <= BY then near = true end
		end
	end
	if near and not ns.char.plates then
		local before = {}
		for _, name in ipairs(PLATES) do
			local value = GetCVar(name)
			if value and value ~= "1" then
				before[name] = value
				SetCVar(name, "1")
			end
		end
		ns.char.plates = before
	elseif not near and ns.char.plates then
		for name, value in pairs(ns.char.plates) do SetCVar(name, value) end
		ns.char.plates = nil
	end
end
ns.LibrarianPlates = Plates

local desk = CreateFrame("Frame")
desk:RegisterEvent("GOSSIP_SHOW")
desk:RegisterEvent("QUEST_GREETING")
desk:RegisterEvent("PLAYER_LEVEL_UP")
desk:RegisterEvent("GOSSIP_CLOSED")
desk:SetScript("OnEvent", function(_, event)
	if event == "GOSSIP_CLOSED" then
		wipe(told)
	elseif event == "PLAYER_LEVEL_UP" then
		-- A higher level may open a hand-in that was closed before.
		if next(ns.char.refused) then
			wipe(ns.char.refused)
			ns.Fire("UPDATE")
		end
	else
		Visit()
	end
end)
ns.Desk = desk
