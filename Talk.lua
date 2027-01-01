-- Talk.lua: the books speak. One voice at a time, and never over anybody else.
local ADDON, ns = ...

local NEAR, FAR = 30, 60 -- yards: a book speaks up at NEAR, and again only after you've been beyond FAR
local GAP = 1            -- seconds of quiet between two books
local PATH = "Interface\\AddOns\\" .. ADDON .. "\\Sounds\\"

-- At the library where you hand books in, one you've already returned sometimes calls from the shelf.
local SHELF, SHELF_FAR = 25, 60 -- yards: you've walked by at SHELF, and it's a new visit after SHELF_FAR
local CHANCE = 4                -- one visit in this many
local REST = 600                -- seconds before a shelf speaks again

local queue = {}
local said, turn = {}, {}
local quietUntil, endsAt, playing = 0, 0, nil
local talkUntil = 0 -- somebody else is speaking until then
local bubble

local function Quiet(seconds)
	quietUntil = math.max(quietUntil, GetTime() + seconds)
end

local function Stop()
	if playing and playing.handle then StopSound(playing.handle) end
	playing, endsAt = nil, 0
	if bubble then bubble:Hide() end
end

local function Build()
	local S = ns.S
	bubble = S.Nine(CreateFrame("Button", "LongOverdueBubble", UIParent), "paper")
	bubble:SetSize(380, 90)
	bubble:SetFrameStrata("HIGH")
	bubble:SetClampedToScreen(true)
	bubble:SetMovable(true)
	bubble:RegisterForClicks("RightButtonUp")
	bubble:RegisterForDrag("LeftButton")
	local pos = ns.db.talkPos or { "BOTTOM", "BOTTOM", 0, 230 }
	bubble:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	bubble:SetScript("OnDragStart", bubble.StartMoving)
	bubble:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, relative, x, y = self:GetPoint()
		ns.db.talkPos = { point, relative, x, y }
	end)
	bubble:SetScript("OnClick", Stop)
	bubble.mascot = bubble:CreateTexture(nil, "OVERLAY")
	bubble.mascot:SetSize(70, 70)
	bubble.mascot:SetPoint("LEFT", 8, 0)
	bubble.name = S.Text(bubble, 14, S.RED, "head")
	bubble.name:SetPoint("TOPLEFT", 86, -10)
	bubble.name:SetPoint("RIGHT", -12, 0)
	bubble.name:SetWordWrap(false)
	bubble.words = S.Text(bubble, 13, S.INK, "card")
	bubble.words:SetPoint("TOPLEFT", 86, -30)
	bubble.words:SetWidth(280)
	bubble:Hide()
end

-- silent: somebody else is talking, so only the words are shown.
local function Play(item, silent)
	if not bubble then Build() end
	local mascot, _, index = ns.Mascot(item.book)
	ns.S.Mascot(bubble.mascot, index)
	bubble.name:SetText(mascot .. "  -  " .. (item.kind == "shelf" and "on the shelf" or ns.BookName(item.book)))
	bubble.words:SetText(item.words)
	bubble:SetHeight(math.max(90, (bubble.words.GetStringHeight and bubble.words:GetStringHeight() or 40) + 42))
	bubble:SetShown(ns.db.talkBubble)
	if ns.db.talkVoice and not silent then
		local played, handle = PlaySoundFile(PATH .. item.book.id .. "_" .. item.tag .. ".ogg", "Dialog")
		if played then item.handle = handle end
	end
	playing, endsAt = item, GetTime() + item.length + 0.4
end

-- kind: "near", "done" or "shelf"
function ns.Say(book, kind)
	local voice = ns.voices[book.id]
	if not ns.db or not ns.db.talk or not voice then return end
	local line, tag = voice.done, "done"
	if kind == "shelf" then line, tag = voice.shelf, "shelf" end
	if kind == "near" then
		turn[book.id] = (turn[book.id] or 0) % #voice.near + 1
		line, tag = voice.near[turn[book.id]], tostring(turn[book.id])
	end
	-- The same line never waits twice.
	if playing and playing.book == book and playing.kind == kind then return end
	for _, item in ipairs(queue) do
		if item.book == book and item.kind == kind then return end
	end
	queue[#queue + 1] = { book = book, kind = kind, tag = tag, words = line[1], length = line[2] }
end

-- How far the library is: the closest of your faction's librarians, or nil from another continent.
local function ToShelf()
	local best
	for _, npc in ipairs(ns.librarians[ns.faction] or {}) do
		local dist = ns.Distance(npc)
		if dist and (not best or dist < best) then best = dist end
	end
	return best
end

local visiting, restUntil, spoke = false, 0, nil
local function Shelf()
	local dist = ToShelf()
	if not dist or dist > SHELF_FAR then visiting = false return end
	if visiting or dist > SHELF then return end
	visiting = true
	if not ns.db.talkShelf or GetTime() < restUntil or playing or queue[1] or InCombatLockdown() or ns.Flying()
		or math.random(CHANCE) > 1 then return end
	local home = {}
	for _, book in ipairs(ns.books) do
		-- With a book to hand in, you're here on business.
		if ns.ToHandIn(book) and ns.IsUsable(book) then return end
		if ns.State(book) == "turned" and ns.voices[book.id] and book ~= spoke then home[#home + 1] = book end
	end
	if #home == 0 then return end
	spoke = home[math.random(#home)]
	restUntil = GetTime() + REST
	ns.Say(spoke, "shelf")
end

-- A book that has wandered out of reach, or been picked up, has nothing left to call out about.
local function StillWanted(item)
	if item.kind == "shelf" then return ns.db.talkShelf and (ToShelf() or math.huge) <= SHELF_FAR end
	if item.kind ~= "near" then return true end
	if not ns.IsNeeded(item.book) then return false end
	local _, dist = ns.NearestLoc(item.book)
	return dist ~= nil and dist <= FAR
end

local function Look()
	for _, book in ipairs(ns.books) do
		local closest
		for _, loc in ipairs(book.locs) do
			local dist = ns.Distance(loc)
			if dist and (not closest or dist < closest) then closest = dist end
		end
		if not closest or closest > FAR then
			said[book.id] = nil
		elseif closest <= NEAR and not said[book.id] and ns.IsNeeded(book) and not InCombatLockdown() then
			said[book.id] = true
			ns.Say(book, "near")
		end
	end
end

-- The Spoken add-on reading a quest, a place or a page.
local function ReadingAloud()
	if not (Spoken and Spoken.IsPlaying) then return false end
	local ran, on = pcall(Spoken.IsPlaying, Spoken)
	return ran and on and true or false
end

-- Spoken Players reads chat through the game's text-to-speech. While a book is talking, that is
-- cut off, so the book is heard. Books are sound files, so this doesn't touch them.
local function HushChat()
	if playing and playing.handle and ns.db.talkOverChat and C_VoiceChat and C_VoiceChat.StopSpeakingText then
		pcall(C_VoiceChat.StopSpeakingText)
	end
end

-- Somebody else comes first: the book goes silent and only its words stay up. It doesn't start over.
local function GiveWay()
	if not playing or not playing.handle then return end
	if ns.db.talkBubble then
		StopSound(playing.handle)
		playing.handle = nil
	else
		Stop()
	end
end

local function Advance()
	local now = GetTime()
	local reading = ReadingAloud()
	local busy = reading or now < talkUntil
	if reading then Quiet(GAP) end
	if busy then GiveWay() end
	HushChat()
	if playing then
		if now < endsAt then return end
		playing = nil
		bubble:Hide()
		Quiet(GAP)
	end
	-- With speech bubbles off there are no words to show, so the book waits its turn.
	if busy and not ns.db.talkBubble or not busy and now < quietUntil then return end
	while queue[1] do
		local item = table.remove(queue, 1)
		if StillWanted(item) then
			Play(item, busy)
			HushChat()
			return
		end
	end
end

local ticker, wait = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	wait = wait - elapsed
	if wait > 0 or not ns.char then return end
	wait = 0.25
	if ns.db.talk then
		Look()
		Shelf()
	end
	Advance()
end)
ns.TalkTicker = ticker

-- Other voices: people speaking in the world, talking heads and the greeting you get from an NPC.
local function Spoken(text)
	local length = 0
	if not ns.IsSecret(text) and type(text) == "string" then length = #text / 14 end
	talkUntil = math.max(talkUntil, GetTime() + math.max(4, math.min(length, 12)))
	Quiet(talkUntil - GetTime())
end
local heard = {
	CHAT_MSG_MONSTER_SAY = Spoken, CHAT_MSG_MONSTER_YELL = Spoken, CHAT_MSG_MONSTER_PARTY = Spoken,
	TALKINGHEAD_REQUESTED = function() talkUntil = math.max(talkUntil, GetTime() + 10) Quiet(10) end,
}
for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
	"MERCHANT_SHOW", "TRAINER_SHOW", "QUEST_TURNED_IN" }) do
	heard[event] = function() Quiet(3) end
end
local ears = CreateFrame("Frame")
for event in pairs(heard) do pcall(ears.RegisterEvent, ears, event) end
ears:SetScript("OnEvent", function(_, event, text)
	if event:find("^CHAT_MSG") or event == "TALKINGHEAD_REQUESTED" then GiveWay() end
	heard[event](text)
end)
ns.TalkEars = ears

-- A chat line that starts while a book is talking is cut off at once.
local hush = CreateFrame("Frame")
pcall(hush.RegisterEvent, hush, "VOICE_CHAT_TTS_PLAYBACK_STARTED")
hush:SetScript("OnEvent", HushChat)
ns.HushEars = hush

ns.On("HANDED", function(book) ns.Say(book, "done") end)
-- The little arrow's two checkmarks. Clearing both turns talking books off altogether.
function ns.TalkShows(key) return ns.db.talk and ns.db[key] end
function ns.ToggleTalk(key)
	local bubbles, voices = ns.TalkShows("talkBubble"), ns.TalkShows("talkVoice")
	if key == "talkBubble" then bubbles = not bubbles else voices = not voices end
	ns.db.talk = bubbles or voices or false
	-- While it is off both stay set, so turning it on again from Settings brings back both.
	ns.db.talkBubble = not ns.db.talk or bubbles or false
	ns.db.talkVoice = not ns.db.talk or voices or false
	ns.Fire("SETTINGS")
end

-- With talking books off there is nobody to say hello, so ticking this one turns them on.
function ns.ToggleShelf()
	if ns.db.talk then
		ns.db.talkShelf = not ns.db.talkShelf
	else
		ns.db.talk, ns.db.talkShelf = true, true
	end
	ns.Fire("SETTINGS")
end

ns.On("SETTINGS", function()
	if not ns.db.talk then
		wipe(queue)
		Stop()
		return
	end
	if bubble then bubble:SetShown(playing ~= nil and ns.db.talkBubble) end
	if not ns.db.talkVoice and playing and playing.handle then
		StopSound(playing.handle)
		playing.handle = nil
	end
end)
