local _, ns = ...

-- Shares progress with party or raid members who also run Long Overdue.
-- Message: "S;<version>;<A|H>;<one digit per book>"  0 missing, 1 collected, 2 turned in.   "R" asks for a reply.
local PREFIX = "LONGOVERDUE"
ns.members = {}

local function Channel()
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid() then return "RAID" end
	if IsInGroup() then return "PARTY" end
end
local function Send(text)
	local channel = Channel()
	if not channel or not ns.db.groupSync then return end
	if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return end
	C_ChatInfo.SendAddonMessage(PREFIX, text, channel)
end

function ns.ProgressDigits()
	local digits = {}
	for i, book in ipairs(ns.books) do
		local state = ns.State(book)
		digits[i] = state == "turned" and "2" or state == "missing" and "0" or "1"
	end
	return table.concat(digits)
end
function ns.EncodeProgress()
	return string.format("S;%s;%s;%s", ns.version, ns.faction == "Horde" and "H" or "A", ns.ProgressDigits())
end

local lastSent, queued
local function QueueSend(force)
	if force then lastSent = nil end
	if queued or not Channel() then return end
	queued = true
	C_Timer.After(2 + math.random() * 2, function()
		queued = false
		local text = ns.EncodeProgress()
		if text ~= lastSent then
			lastSent = text
			Send(text)
		end
	end)
end

function ns.Receive(text, sender)
	if text == "R" then
		QueueSend(true)
		return
	end
	local version, side, digits = text:match("^S;([%w%.%-]+);([AH]);([012]+)$")
	if not version or #digits > 200 or #version > 16 then return end
	ns.members[sender] = { version = version, faction = side == "H" and "Horde" or "Alliance", digits = digits }
	ns.Fire("UPDATE")
end

-- Full "Name-Realm" for a unit, or nil while the game hides it.
local function FullName(unit)
	local name, realm = UnitFullName(unit)
	if ns.IsSecret(name) or ns.IsSecret(realm) or not name then return end
	if not realm or realm == "" then realm = GetNormalizedRealmName() end
	return realm and (name .. "-" .. realm) or name, name
end

-- { { full, name, class, data } } for everyone else in the group.
function ns.Roster()
	local list = {}
	local raid, me = IsInRaid(), FullName("player")
	for i = 1, raid and GetNumGroupMembers() or GetNumSubgroupMembers() do
		local unit = (raid and "raid" or "party") .. i
		local full, name = FullName(unit)
		if full and full ~= me then
			local _, class = UnitClass(unit)
			if ns.IsSecret(class) then class = nil end
			list[#list + 1] = { full = full, name = name, class = class, data = ns.members[full] }
		end
	end
	return list
end

function ns.MemberState(data, book)
	return tonumber(data.digits:sub(book.index, book.index)) or 0
end
function ns.GroupNeeds(book)
	local names = {}
	if not ns.db.groupSync then return names end
	for full, data in pairs(ns.members) do
		if ns.IsUsable(book, data.faction) and ns.MemberState(data, book) == 0 then
			names[#names + 1] = full:match("^[^%-]+")
		end
	end
	table.sort(names)
	return names
end
function ns.ClassColored(name, class)
	local color = class and RAID_CLASS_COLORS[class]
	return color and color:WrapTextInColorCode(name) or name
end

local rosterKey = ""
local function RosterChanged()
	local present, keys = {}, {}
	for _, member in ipairs(ns.Roster()) do
		present[member.full] = true
		keys[#keys + 1] = member.full
	end
	for full in pairs(ns.members) do
		if not present[full] then ns.members[full] = nil end
	end
	table.sort(keys)
	local key = table.concat(keys, ",")
	if key ~= rosterKey then
		rosterKey = key
		if key ~= "" then
			Send("R")
			QueueSend(true)
		end
	end
	ns.Fire("UPDATE")
end

local rosterQueued
local function QueueRoster()
	if rosterQueued then return end
	rosterQueued = true
	C_Timer.After(1, function()
		rosterQueued = false
		RosterChanged()
	end)
end

ns.On("LOGIN", function()
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("CHAT_MSG_ADDON")
	frame:RegisterEvent("GROUP_ROSTER_UPDATE")
	frame:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
		if event == "GROUP_ROSTER_UPDATE" then
			QueueRoster()
			return
		end
		if ns.IsSecret(prefix) or ns.IsSecret(text) or ns.IsSecret(sender) or prefix ~= PREFIX then return end
		if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
		if not sender:find("-", 1, true) then sender = sender .. "-" .. (GetNormalizedRealmName() or "") end
		if sender ~= FullName("player") and ns.db.groupSync then ns.Receive(text, sender) end
	end)
	QueueRoster()
end)
ns.On("UPDATE", function() QueueSend() end)
ns.On("SETTINGS", function()
	if not ns.db.groupSync then wipe(ns.members) else rosterKey = "" QueueRoster() end
end)
