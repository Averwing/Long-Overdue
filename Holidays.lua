-- Holidays.lua: on holidays the books dress up and have something else to say.
local _, ns = ...
local S = ns.S

-- Lunar New Year's Day, by year: month, day. From the Chinese calendar.
local LUNAR = {
	[2027] = { 2, 6 }, [2028] = { 1, 26 }, [2029] = { 2, 13 }, [2030] = { 2, 3 }, [2031] = { 1, 23 }, [2032] = { 2, 11 },
	[2033] = { 1, 31 }, [2034] = { 2, 19 }, [2035] = { 2, 8 }, [2036] = { 1, 28 }, [2037] = { 2, 15 }, [2038] = { 2, 4 },
	[2039] = { 1, 24 }, [2040] = { 2, 12 },
}
local ANIMALS = { "Rat", "Ox", "Tiger", "Rabbit", "Dragon", "Snake", "Horse", "Goat", "Monkey", "Rooster", "Dog", "Pig" }

-- Every date below is a day of the year, 1 to 366.
local function Day(year, month, day)
	local leap = (year % 4 == 0 and year % 100 ~= 0) or year % 400 == 0
	local before = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
	return before[month] + day + ((leap and month > 2) and 1 or 0)
end
-- 0 is Sunday. (Sakamoto)
local function Weekday(year, month, day)
	local shift = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }
	if month < 3 then year = year - 1 end
	return (year + math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400) + shift[month] + day) % 7
end
-- The nth given weekday of a month, as a day of the year.
local function Nth(year, month, weekday, nth)
	return Day(year, month, 1 + (weekday - Weekday(year, month, 1)) % 7 + (nth - 1) * 7)
end
-- Easter Sunday. (Anonymous Gregorian algorithm)
local function Easter(year)
	local f = math.floor
	local a, b, c = year % 19, f(year / 100), year % 100
	local h = (19 * a + b - f(b / 4) - f((b - f((b + 8) / 25) + 1) / 3) + 15) % 30
	local l = (32 + 2 * (b % 4) + 2 * f(c / 4) - h - c % 4) % 7
	local m = f((a + 11 * h + 22 * l) / 451)
	local n = h + l - 7 * m + 114
	return Day(year, f(n / 31), n % 31 + 1)
end
local function Between(today, first, last) return today >= first and today <= last end

local HOLIDAYS = {
	{
		key = "newyear", name = "New Year", sheet = "HolidayNewYear",
		when = function(year, today) return today <= 2 or today == Day(year, 12, 31) end,
		lines = {
			"Happy New Year! May your fines be few.",
			"New year, new chapter!",
			"My resolution? Fewer coffee rings.",
			"Ten! Nine! Eight! Sorry, I skip pages.",
			"Happy New Year! I've turned over a new leaf.",
			"Three cheers for page one!",
			"This year, I get returned on time.",
			"Is it midnight yet? I read ahead.",
			"Good health, good luck, good lighting!",
			"I stayed up all night. I'm a real page-turner.",
		},
	},
	{
		key = "valentine", name = "Valentine's Day", sheet = "HolidayHearts",
		when = function(year, today) return Between(today, Day(year, 2, 12), Day(year, 2, 14)) end,
		lines = {
			"Happy Valentine's Day! You had me at 'overdue'.",
			"I've got a soft spot. It's page ninety.",
			"You can check me out any time.",
			"Roses are red. My cover's a bit worn.",
			"Somebody left a love letter in me. It's sweet!",
			"Be my bookmark?",
			"I fall for everyone who reads me.",
			"My heart's in the right place. Chapter two.",
			"Chocolate? Yes. On my pages? No.",
			"You're one for the books.",
		},
	},
	{
		key = "lunar", name = "Lunar New Year", sheet = "HolidayLunar",
		lines = {
			"Happy New Year! It's the Year of the %s!",
			"Xin nian kuai le! Happy New Year!",
			"Gong xi fa cai! Wishing you good fortune.",
			"Gung hay fat choy! May your bags be full.",
			"Red's lucky. I've dressed for it.",
			"Sweep before the new year. My shelf's spotless.",
			"The lanterns are up! I can read myself at night.",
			"Dumplings first. Then books. Then dumplings.",
			"Good luck comes in red envelopes.",
			"Firecrackers! Lovely. From over there, please.",
		},
	},
	{
		key = "stpatrick", name = "St. Patrick's Day", sheet = "HolidayLucky",
		when = function(year, today) return Between(today, Day(year, 3, 15), Day(year, 3, 17)) end,
		lines = {
			"Happy St. Patrick's Day!",
			"Green suits me, doesn't it?",
			"Found a four-leaf clover. I've pressed it in chapter four.",
			"The gold's at the end of the last page.",
			"Lucky you, finding me!",
			"Nobody pinch me. My cover creases.",
			"May the road rise up, and the murlocs stay down.",
			"Feeling lucky? Open me anywhere.",
			"I'm here for the music and the hats.",
			"Keep your gold. I'll keep the hat.",
		},
	},
	{
		key = "easter", name = "Easter", sheet = "HolidaySpring",
		when = function(year, today) return Between(today, Easter(year) - 2, Easter(year) + 1) end,
		lines = {
			"Happy Easter!",
			"I hid an egg. Now I can't find it.",
			"Hop to it! There are books to find.",
			"Spring's here. I'm airing my pages.",
			"Someone's nibbled my corners. Long ears.",
			"Egg hunt, book hunt. Same skills!",
			"Do these ears make me look taller?",
			"A chocolate bookmark was a mistake.",
			"Everything's in bloom. Even my margins.",
			"Don't put all your books in one basket.",
		},
	},
	{
		key = "halloween", name = "Halloween", sheet = "HolidaySpooky",
		when = function(year, today) return Between(today, Day(year, 10, 18), Day(year, 11, 1)) end,
		lines = {
			"Happy Halloween! Boo! Did I get you?",
			"Trick or read!",
			"Something rustled on the shelf. It was me.",
			"I'm dressed as a scarier book.",
			"Careful. Chapter thirteen bites.",
			"One sweet for me, one for you. None on the pages.",
			"It was a dark and stormy night. I love those.",
			"The library's not haunted. The ghosts told me so.",
			"I tried to be a ghost writer once.",
			"Fangs for finding me!",
		},
	},
	{
		key = "thanksgiving", name = "Thanksgiving", sheet = "HolidayHarvest",
		when = function(year, today)
			-- Canada: the second Monday of October, with its weekend. United States: the fourth Thursday of November, and three days on.
			local canada, states = Nth(year, 10, 1, 2), Nth(year, 11, 4, 4)
			return Between(today, canada - 2, canada) or Between(today, states - 1, states + 3)
		end,
		lines = {
			"Happy Thanksgiving!",
			"I'm thankful for you. And dry shelves.",
			"Save me a slice. Not near my pages.",
			"Full belly, good book. That's the plan.",
			"Thanks for bringing us all home.",
			"The leaves are turning. So are mine.",
			"Is there room for one more at the table?",
			"Pie first. I don't make the rules. I wish I did.",
			"So much to be thankful for. I keep a list.",
			"Anyone for seconds? I've got a second edition.",
		},
	},
	{
		key = "winter", name = "Winter holidays", sheet = "HolidayWinter",
		when = function(year, today) return Between(today, Day(year, 12, 15), Day(year, 12, 30)) end,
		lines = {
			"Happy Holidays!",
			"Merry Christmas! Books make lovely gifts. Hint.",
			"Snow outside, story inside. Perfect.",
			"Season's readings!",
			"I've been good all year. Mostly page six.",
			"Hot cocoa near me? Brave. Very brave.",
			"Wrap me up. I love a surprise ending.",
			"Warm wishes from the whole shelf!",
			"Is that bells, or is the shelf shaking?",
			"Peace, joy and no late fees.",
		},
	},
}
local byKey = {}
for _, holiday in ipairs(HOLIDAYS) do byKey[holiday.key] = holiday end
ns.holidays = HOLIDAYS

-- The holiday on a date, or nil. Where two meet, the eve and day of Lunar New Year win, then the shorter one.
function ns.HolidayOn(year, month, day)
	local today, lunar = Day(year, month, day), LUNAR[year]
	local start = lunar and Day(year, lunar[1], lunar[2])
	if start and Between(today, start - 1, start) then return byKey.lunar end
	for _, holiday in ipairs(HOLIDAYS) do
		if holiday.key == "lunar" then
			if start and Between(today, start, start + 14) then return holiday end
		elseif holiday.when(year, today) then
			return holiday
		end
	end
end

local preview, current
local function Find()
	if preview then return preview end
	if not ns.db or not ns.db.holidays then return end
	local now = date("*t")
	return ns.HolidayOn(now.year, now.month, now.day)
end
-- The holiday the books are dressed for right now, or nil.
function ns.Holiday() return current end

-- What a mascot says instead of its usual line, or nil on an ordinary day.
function ns.HolidayLine(index)
	if not current then return end
	local line = current.lines[(index - 1) % #current.lines + 1]
	if line:find("%%s") then
		local year = date("*t").year
		line = line:format(ANIMALS[(year - 4) % 12 + 1])
	end
	return line
end

-- Changes everybody's clothes if the day, the setting or the preview changed.
local function Dress()
	local holiday = Find()
	if holiday == current then return end
	current = holiday
	S.Redress()
	ns.Fire("DRESSED")
	ns.Fire("UPDATE")
end

-- Once a day, one book you've found (or Lumen) wishes you well, a little after you log in.
local function Greet()
	if not current or preview or not ns.db.talk or not ns.db.talkBubble then return end
	local now = date("*t")
	local today = string.format("%04d-%02d-%02d", now.year, now.month, now.day)
	if ns.db.greeted == today then return end
	local home = {}
	for _, book in ipairs(ns.books) do
		if ns.State(book) ~= "missing" then home[#home + 1] = book end
	end
	ns.db.greeted = today
	ns.SayHoliday(home[1] and home[math.random(#home)] or nil)
end

ns.On("LOGIN", function()
	Dress()
	C_Timer.After(12, Greet)
	C_Timer.NewTicker(60, Dress) -- midnight
end)
ns.On("SETTINGS", Dress)

-- /overdue holiday lunar: try the costumes on any day. It lasts until you log out or type it again.
function ns.HolidayCommand(word)
	word = (word or ""):lower()
	if byKey[word] then
		preview = byKey[word]
		Dress()
		ns.Print(preview.name .. " costumes on. Type /overdue holiday off to go back.")
		ns.SayHoliday()
		return
	end
	if word == "off" then
		preview = nil
		Dress()
		ns.Print(current and ("Back to today: " .. current.name .. ".") or "Costumes put away.")
		return
	end
	local keys = {}
	for _, holiday in ipairs(HOLIDAYS) do keys[#keys + 1] = holiday.key end
	ns.Print("Try on costumes with /overdue holiday and one of: " .. table.concat(keys, ", ") .. ". Type off to stop.")
end
