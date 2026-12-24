local _, ns = ...

-- Remembers every character you log in with, so each one can see what the others still need.
-- Kept in LongOverdueDB.characters as { name, realm, class, faction, level, version, digits }.
-- digits: one per book, in the order of Data.lua. 0 missing, 1 collected, 2 turned in.

local function Me()
	local name, realm = UnitFullName("player")
	if ns.IsSecret(name) or ns.IsSecret(realm) or not name then return end
	if not realm or realm == "" then realm = GetNormalizedRealmName() end
	if not realm then return end
	return name .. "-" .. realm, name, realm
end

local function Remember()
	local key, name, realm = Me()
	if not key or not ns.char or not ns.faction then return end
	local _, class = UnitClass("player")
	if ns.IsSecret(class) then class = nil end
	ns.db.characters[key] = {
		name = name, realm = realm, class = class, faction = ns.faction, level = UnitLevel("player"),
		version = ns.version, digits = ns.ProgressDigits(),
	}
end

-- Every other character, by name. Same shape as ns.Roster(), so both pages can share their rows.
function ns.Characters()
	local list = {}
	local me, _, realm = Me()
	for key, data in pairs(ns.db.characters) do
		if key ~= me and type(data) == "table" and type(data.digits) == "string" and data.name then
			local name = data.realm == realm and data.name or (data.name .. "-" .. (data.realm or "?"))
			list[#list + 1] = { full = key, name = name, class = data.class, data = data, mine = true }
		end
	end
	table.sort(list, function(a, b) return a.full < b.full end)
	return list
end

-- Names of your other characters that can use this book and don't have it yet.
function ns.CharacterNeeds(book)
	local names = {}
	for _, character in ipairs(ns.Characters()) do
		if ns.IsUsable(book, character.data.faction) and ns.MemberState(character.data, book) == 0 then
			names[#names + 1] = character.name
		end
	end
	return names
end

-- For characters that were deleted or renamed. A character comes back when you log in with it.
function ns.ForgetCharacter(key)
	ns.db.characters[key] = nil
	ns.Fire("WINDOW")
end

ns.On("UPDATE", Remember)
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGOUT" and ns.db then Remember() end
end)
