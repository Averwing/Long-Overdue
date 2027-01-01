local _, ns = ...

local category
local function Changed()
	ns.Fire("SETTINGS")
	ns.Fire("UPDATE")
end

ns.On("LOGIN", function()
	category = Settings.RegisterVerticalLayoutCategory("Long Overdue")
	local function Add(key, kind, name)
		local setting = Settings.RegisterAddOnSetting(category, "LongOverdue_" .. key, key, ns.db, kind, name, ns.defaults[key])
		setting:SetValueChangedCallback(Changed)
		return setting
	end
	local function Check(key, name, tooltip)
		Settings.CreateCheckbox(category, Add(key, "boolean", name), tooltip)
	end
	local function Slider(key, name, low, high, tooltip, step)
		local options = Settings.CreateSliderOptions(low, high, step or 1)
		options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
		Settings.CreateSlider(category, Add(key, "number", name), options, tooltip)
	end
	Check("navigator", "Show the navigator", "A 3D arrow appears when you're near a book you need, and leads you on routes and to places you click.")
	Slider("navRange", "Navigator range in yards", 50, 1000, "How close a book has to be before the navigator appears by itself.", 50)
	Slider("navScale", "Navigator size", 60, 160, "Size of the navigator, in percent.", 10)
	Check("navSound", "Page-turn sound near a book", "Plays a quiet page turn when the navigator finds a book nearby.")
	Check("talk", "Talking books", "A book you need speaks up when you get close, and has something to say when you hand it in.")
	Check("talkBubble", "Show book text on screen", "What a book says pops up in a speech bubble.")
	Check("talkVoice", "Book voices", "Play the voices.")
	Check("talkShelf", "Library books say hello", "Now and then a book you've handed in speaks up from the shelf as you walk by your librarian.")
	Check("holidays", "Holiday costumes", "On holidays the mascots dress up, have holiday lines, and one of them greets you once a day.")
	Check("talkOverChat", "Books talk over chat read aloud", "While a book is speaking, chat read aloud by Spoken Players (or other text-to-speech) is cut off. Those lines are not repeated.")
	Check("learn", "Learn paths as you travel", "Remembers the ground you and your group walk, so later map paths follow it.")
	Check("sharePaths", "Swap paths with guildmates and nearby players", "Guildmates, group and players close by who run Long Overdue or Pack Rat pass walked ground along to each other. No names are sent.")
	Check("useSPF", "Let Shortest Path Forever guide me", "When it is installed, picking a book hands the trip to it. This replaces a journey you already had going there.")
	Check("followPins", "Guide me to my map pins", "Put a pin on the world map and the arrow and path lead you there. Steps aside if Pack Rat or another navigation add-on is installed.")
	Check("navCombat", "Hide the navigator in combat", "It comes back when the fight is over.")
	Check("mapPins", "Show books on the world map", "Marks each book you still need on its zone map.")
	Check("continentPins", "Also show them on continent maps", "Marks books on the Kalimdor and Eastern Kingdoms maps.")
	Slider("mapSize", "World map icon size", 12, 40, "Size of the book icons on the world map.")
	Check("minimapPins", "Show books on the minimap", "Marks nearby books on the minimap.")
	Check("minimapPath", "Show the path on the minimap", "The same way shown on the world map, drawn on the minimap.")
	Slider("minimapSize", "Minimap icon size", 10, 30, "Size of the book icons on the minimap.")
	Check("mascotPins", "Use mascots as map icons", "Shows each book's mascot on the maps. Turn it off for the game's item icons.")
	Check("routeByLevel", "Route only through zones for my level", "Leaves out books in zones above your level when planning a route.")
	Check("useTomTom", "Also use TomTom", "Also sends places to TomTom, if it is installed.")
	Check("gamePin", "Also set the game's map pin", "Places the game's own map pin along with the navigator.")
	Check("itemTooltip", "Show book status on the item", "Pointing at a library book in your bags or bank says whether you have it or turned it in, and who takes it.")
	Check("groupSync", "Share progress with my group", "Exchanges book progress with party and raid members who use Long Overdue.")
	Check("groupPins", "Show books my group needs", "Keeps a greyed-out pin for books you have but a group member still needs.")
	Check("minimapButton", "Show the minimap button", "Shows the Long Overdue button on the edge of the minimap.")
	Check("professionsButton", "Show a button on the Professions window", "Adds a Long Overdue button to the side of the Professions window.")
	Settings.RegisterAddOnCategory(category)
end)

function ns.OpenSettings()
	if InCombatLockdown() then
		ns.Print("Settings can't be opened during combat.")
		return
	end
	Settings.OpenToCategory(category:GetID())
end
