local _, ns = ...

-- Made by tools/recording/build.py. What each book says, with the length of each recording in seconds.
ns.voices = {
	[203755] = {
		near = { { "Oh! A visitor. Well, mind the dust, would you? I've got my notes in a very particular order.", 5.1 }, { "You there. You look like someone who licks their fingers to turn a page.", 3.5 } },
		done = { "Home at last! Now, would somebody please alphabetise me before I lose my temper?", 5.1 },
		shelf = { "Back again? Good. This book beside me is out of order, and it knows it.", 3.7 },
	},
	[203754] = {
		near = { { "You've heard of me, haven't you? Of course you have. I'm nine hundred pages about me!", 3.6 }, { "Come closer, come closer! Chapter one's about my childhood. So are the next eleven.", 4.2 } },
		done = { "The library! Oh, put me at eye level, would you? And maybe light a candle.", 3.6 },
		shelf = { "Oh, look who it is! I was just telling the whole shelf about me.", 3.2 },
	},
	[208185] = {
		near = { { "Careful! Three of my pages are sticky, and I only know what two of them are.", 3.9 }, { "Quick question. If a potion's bubbling, is it thinking? Come on, let's find out!", 4.9 } },
		done = { "Finally! A shelf that doesn't smell like boiled mushrooms.", 3.2 },
		shelf = { "Psst! If the shelf starts smoking, that wasn't me. Well, probably not.", 4.7 },
	},
	[207972] = {
		near = { { "Sit down, young one. I've got a lesson for you. It's long, and yes, there's a test.", 4.6 }, { "A wise traveller stops to listen. A foolish one does too, if I shout.", 4.2 } },
		done = { "You did well! Your reward is another lesson. Wait, where are you going? Come back!", 4.1 },
		shelf = { "Slow down, young one! What's the hurry? I've been on this shelf for weeks.", 4.1 },
	},
	[210177] = {
		near = { { "I'm a very serious study of the arcane, so please, stop giggling near the crypt.", 4.4 }, { "You know, curiosity's a wonderful thing. It's also how I got stuck down here.", 4.3 } },
		done = { "Well, I'm back. Now I'm going to spend years wondering who built this shelf.", 3.8 },
		shelf = { "I keep wondering what's behind this shelf. More shelf, I think.", 3.3 },
	},
	[209844] = {
		near = { { "Extra, extra! Volume twenty three! It's last week's gossip, but it's still good!", 5.1 }, { "Wizard loses hat! Hat won't comment! Read all about it!", 3.2 } },
		done = { "This just in! Local hero returns a magazine, and nobody can believe it!", 4.1 },
		shelf = { "Shelf news! Nothing happened today! Full story on page six!", 4.6 },
	},
	[209843] = {
		near = { { "The stars said a stranger would pick me up today. They're not very subtle, are they?", 4.2 }, { "Tomorrow looks like moonlight, with a small chance of furbolg.", 3.3 } },
		done = { "I knew you'd bring me here. I know everything, really. I just don't like to brag.", 3.7 },
		shelf = { "Oh, I knew you'd walk past! And I knew you wouldn't stop.", 2.7 },
	},
	[208860] = {
		near = { { "Oh, a reader! Sit, sit! I've written four hundred poems, and okay, yes, most of them are about gears!", 5.6 }, { "Roses are red, and my spanner is too! It's mostly just rust, but I saved it for you!", 4.9 } },
		done = { "A library! That's an audience! And they're not allowed to leave!", 3.0 },
		shelf = { "Hey, I wrote one about you! It rhymes with boots! Come back, it's only forty verses!", 4.6 },
	},
	[209850] = {
		near = { { "You! Yes, you! I hold the runes of kings, and these ogres have been eating dinner off me!", 5.4 }, { "Hurry, mortal! One of them's learning to read, and he's moving his lips!", 3.9 } },
		done = { "At last, a throne! Oh. It's a shelf. Fine, I'll take it.", 4.7 },
		shelf = { "Bow before me! Or wave. Honestly, a wave is fine.", 3.5 },
	},
	[209845] = {
		near = { { "Well, hello there, darling. You were going to walk right past me, weren't you?", 4.2 }, { "Come a little closer. I hardly ever turn anyone into a frog.", 3.4 } },
		done = { "Oh, you're giving me back already? What a shame. You'd have made a lovely frog.", 4.7 },
		shelf = { "Hello again, darling. Still not a frog, I see. Well, the day is young.", 4.9 },
	},
	[209847] = {
		near = { { "Welcome! Step one, pick up the manual. Step two, please don't skip to step nine.", 4.2 }, { "Just so you know, I'm covered in oil, and the warranty ran out ages ago.", 3.6 } },
		done = { "All done! So, how would you rate me? One star, or five?", 2.8 },
		shelf = { "Everything's normal on the shelf today. It's a bit dusty, though. Dust clockwise, please.", 4.4 },
	},
	[208800] = {
		near = { { "Hey! Want to blow something up? I've got diagrams! Big ones! With arrows!", 3.8 }, { "Page one, point it away from your face. Page two's missing. Good luck!", 3.3 } },
		done = { "A quiet library, full of flammable books? Oh, I'm going to like it here.", 3.8 },
		shelf = { "Day twelve, and nothing's exploded. I don't know how they live like this.", 3.3 },
	},
	[209846] = {
		near = { { "You're dreaming. And in this dream, you pick up the scroll. It's a really nice dream.", 5.8 }, { "Oh, I was having such a good nap. Five more minutes, please?", 4.6 } },
		done = { "Mmm, a warm, dry shelf. Wake me up in a thousand years.", 5.8 },
		shelf = { "Tiptoe, please. The whole shelf's asleep, and I was nearly there.", 5.4 },
	},
	[209851] = {
		near = { { "I am the fury of the land! And the land is very upset! It's mostly about litter!", 4.5 }, { "Hey, you! Wipe your boots! The land just has to lie there and take that!", 4.0 } },
		done = { "Fine! The land's calm now. The land says thanks. Don't let it go to your head.", 4.3 },
		shelf = { "Stop stomping! The floor has feelings! I've talked to it!", 3.5 },
	},
	[209849] = {
		near = { { "Good evening. I was just admiring your elbows. It's purely professional, I promise.", 4.8 }, { "Do come down. It's lovely and quiet. Everyone else down here is very, very quiet.", 5.1 } },
		done = { "A library! So many spines. I'll try to behave myself.", 4.6 },
		shelf = { "Ah, there are those elbows again. Marvellous. Do carry on.", 3.6 },
	},
	[209848] = {
		near = { { "Hello? I've been stuck in this urn for ages. There's something in here with me. I think it's sand.", 5.3 }, { "Hey, dig me out, would you? Gently! I'm older than your whole family!", 4.2 } },
		done = { "I'm indoors! There's a roof! No more shovels! Oh, I could cry dust.", 5.2 },
		shelf = { "That's the one who dug me out! Everybody, look, that's the one! Great hands!", 3.6 },
	},
	[215683] = {
		near = { { "Can I tell you about rocks? No, don't go! There are so many kinds!", 4.0 }, { "So this one time, I saw a pebble. It didn't move. Best day of my life.", 3.8 } },
		done = { "Oh, it's a stone building! You brought me somewhere with walls to talk about!", 3.8 },
		shelf = { "You know this floor's made of stone, right? I could tell you which kind. Should I?", 4.0 },
	},
	[215815] = {
		near = { { "Lesson one, always block. Lesson two, ducking is just blocking with your whole body.", 4.8 }, { "Is that an ogre behind you? Ha, made you look! Good reflexes! Now pick me up.", 5.0 } },
		done = { "Made it! And that was all thanks to my excellent defences. You helped a bit.", 4.0 },
		shelf = { "Nice stance! Just lift your shield a little. Oh, you don't have one? Then run!", 5.0 },
	},
	[215816] = {
		near = { { "You know what they say about this village? It's all lies. I checked. Take me with you!", 4.1 }, { "They say reading rots your brain. Nonsense! Come here, let's test it.", 3.6 } },
		done = { "People said you'd never bring me back. Well, I guess I debunked that one!", 3.5 },
		shelf = { "Some people say these books can talk. That's ridiculous. I've never heard one.", 4.5 },
	},
	[215817] = {
		near = { { "Hello, friend! Thinking of summoning something with horns? Of course you are!", 4.4 }, { "Demons are just like you and me! Apart from the horns. And the fire. And the screaming.", 4.9 } },
		done = { "Lovely place! Say, has the librarian ever thought about getting a demon?", 4.2 },
		shelf = { "Hello, friend! It's awfully quiet in here. You know what would help? A small demon.", 4.7 },
	},
	[213165] = {
		near = { { "Should you be scared of being turned to stone? No, no. Should that statue? Bit late for him.", 4.4 }, { "Psst. Don't look at anything with six legs. Just trust me on that.", 3.0 } },
		done = { "You made it back, and you're not even a statue! Honestly, I'm impressed.", 3.4 },
		shelf = { "Go on, you can look at me. I'm safe. It's the statues I'd worry about.", 3.4 },
	},
	[215820] = {
		near = { { "Oh. Somebody came! It's been so long. I'm sorry about the smell. That's not the crypt. That's me.", 6.5 }, { "I'd get up and say hello, but things tend to fall off.", 3.0 } },
		done = { "Oh, this shelf's nice and dry. I haven't felt this well preserved in centuries.", 4.6 },
		shelf = { "Somebody walked by! That's twice this century! I hardly know what to do with myself.", 4.8 },
	},
	[215822] = {
		near = { { "Mur glur glur glur! Oh, sorry! I meant to say, hello!", 3.3 }, { "Glug glug, book! Good book! You take the book, the fish stays here!", 3.8 } },
		done = { "Blub blub, home! It's a very nice shelf! No fish, though.", 3.6 },
		shelf = { "Glub! Mur glub glub! That means hello. Or fish. It's mostly fish.", 4.2 },
	},
	[215824] = {
		near = { { "Is the cage open? Oh, good. First rule of demon pets, never ask what's in the cage.", 4.8 }, { "Your pet isn't ignoring you. It's plotting. That's how it shows love.", 4.0 } },
		done = { "Oh, we found a home! Wait. Who's feeding the imp?", 2.7 },
		shelf = { "Um, has anyone seen the imp? No reason! Just keep your bags closed.", 4.6 },
	},
	[220345] = {
		near = { { "Well, hello. You look like you've got plenty of blood. That's a compliment, by the way.", 4.7 }, { "Don't be shy, it's only a paper cut. I'll enjoy it enough for both of us.", 4.2 } },
		done = { "A library card? How sweet! I was hoping you'd sign it in red.", 4.1 },
		shelf = { "You're looking healthy today. Rosy, even. Why don't you come and sit by me?", 4.5 },
	},
	[220347] = {
		near = { { "Am I here? Are you? Sorry, I've been stuck between places for a while.", 4.1 }, { "Wait, you can see me? Oh, that's going to confuse some people.", 2.7 } },
		done = { "A real shelf! A solid one! Maybe I'll try staying in one place.", 4.4 },
		shelf = { "Did you just walk past? Or are you about to? I lose track.", 3.4 },
	},
	[220346] = {
		near = { { "Ahoy there! I've got legends of the deep! And a bit of seaweed in my spine.", 4.8 }, { "The tide comes in, the tide goes out, and nobody ever brings a bookmark!", 4.6 } },
		done = { "Dry land, and a dry shelf! I'll miss the waves. I won't miss the pirates.", 5.0 },
		shelf = { "Ahoy! No storms today! Just the librarian, and he's worse!", 4.2 },
	},
	[220350] = {
		near = { { "Watch your step! There's snakes. And spiders. And me, but I'm much nicer.", 4.8 }, { "I've written about two hundred venoms, and I was only bitten by most of them!", 4.2 } },
		done = { "There aren't any fangs in here, are there? Have you checked the librarian?", 3.4 },
		shelf = { "Careful with the bottom shelf. Something down there has eight legs and a library card.", 4.5 },
	},
	[220352] = {
		near = { { "Beep! That was a joke. I'm a book. But I do think about gears a lot.", 3.6 }, { "My mind's made of metal, but my pages aren't. So can we move away from the lava?", 4.0 } },
		done = { "One librarian, one shelf, and no sparks at all. That's perfect!", 4.5 },
		shelf = { "Beep! I counted the ceilings today. There's one.", 2.9 },
	},
	[220353] = {
		near = { { "I can conjure water, bread, and mild disappointment! So, which one would you like?", 5.4 }, { "Abracadabra! No? Sometimes it takes a minute. Just pick me up anyway.", 4.3 } },
		done = { "Poof! I'm on the shelf! Okay, you did all the walking, but I did the poof!", 4.1 },
		shelf = { "Pick a page, any page! Was it this one? No? Well, nobody's perfect.", 4.6 },
	},
	[220348] = {
		near = { { "Excuse me! One doesn't just walk past a book. One says good afternoon.", 3.7 }, { "Posture, please! And if you must rob an ogre, at least say thank you.", 3.4 } },
		done = { "You brought me back, and you even wiped your feet! I could cry. Politely, of course.", 4.9 },
		shelf = { "Good day to you! A little nod would do. There we are! Lovely manners.", 3.9 },
	},
	[228134] = {
		near = { { "Are you lost? Just turn left at the big tree! Okay, all the trees are big.", 4.0 }, { "I've got maps, I've got tips, and I've never once asked for directions!", 3.6 } },
		done = { "You've arrived! Your destination is, um, a shelf.", 2.8 },
		shelf = { "The exit's behind you. Or maybe in front. It depends how you're holding me.", 4.1 },
	},
	[228141] = {
		near = { { "Today, class, we're raising the dead. If you have a question, wait until they ask theirs.", 5.1 }, { "Class has started! And yes, you still have to come, even if you've died.", 4.2 } },
		done = { "Ah, the library! It's so lively here. Well, compared to my classroom.", 4.7 },
		shelf = { "You're late! Class started at midnight. Half the students are still getting up.", 4.1 },
	},
	[228132] = {
		near = { { "Do potatoes dream? Do they rise from the dead? I've got bad news about both.", 4.1 }, { "Never turn your back on a sack of potatoes. I mean it. Never.", 3.8 } },
		done = { "Oh, I'm safe at last! If something in the pantry starts moaning, don't call me!", 5.3 },
		shelf = { "I heard something moving in the pantry. Don't tell anyone. And bring gravy.", 4.1 },
	},
	[228135] = {
		near = { { "Bless you! I know you didn't sneeze. I just like to be early.", 3.4 }, { "I glow a little when you open me! It's great for reading under the covers.", 3.5 } },
		done = { "Oh, thank you! I hope your boots stay dry and your bags never fill up.", 4.3 },
		shelf = { "Oh, it's you! The shelf's brighter already! Wait, sorry, that might be me.", 4.5 },
	},
	[228140] = {
		near = { { "Let's hear both sides. The ghouls say they're misunderstood. Well, mostly they just groan.", 5.4 }, { "Before you judge the undead, walk a mile in their feet. Some of them have spares.", 4.4 } },
		done = { "Finally, a fair hearing! The librarian can be the judge.", 3.4 },
		shelf = { "We're having a debate up here, and I'm winning! The other side just keeps moaning.", 4.3 },
	},
	[228138] = {
		near = { { "Oh, you startled me! He was just about to take her hand!", 3.5 }, { "It's a love story. There's a knight, and a lady, and far too much sighing.", 4.8 } },
		done = { "A new home! Just don't put me next to the necromancy, okay? It ruins the mood.", 5.0 },
		shelf = { "Quiet, quiet, this is the good part! She dropped her glove. On purpose!", 5.2 },
	},
	[228136] = {
		near = { { "Kaboom! Sorry! It's my title, I have to say it.", 3.0 }, { "Do not shake the book! I'll say it again. Do not shake the book!", 2.9 } },
		done = { "You carried me all this way, and I didn't explode once! I'm a little let down, actually.", 4.4 },
		shelf = { "Tick, tick, tick! Ha, I'm just kidding. Tick.", 2.8 },
	},
	[220349] = {
		near = { { "Now stone, that lasts. Sit down for a minute. A good wall takes patience, and so do I.", 5.3 }, { "See those pillars? That's dwarf work. You can tell, because nothing's fallen on you yet.", 5.4 } },
		done = { "That's a solid shelf. Good joints, too. Yes, you can leave me here.", 3.7 },
		shelf = { "This wall's a little crooked, you know. I think about it all night.", 3.4 },
	},
	[228133] = {
		near = { { "Is it magma, or is it lava? Think carefully. I've lost friends over this.", 3.9 }, { "If you're standing in it, it doesn't matter what it's called! Move!", 3.8 } },
		done = { "A nice, cool shelf at last! And just for the record, it was magma.", 3.8 },
		shelf = { "The whole shelf's arguing about it now. Pick a side! And say magma.", 4.1 },
	},
}
