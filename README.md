# Long Overdue: Library Book Finder

![The Long Overdue window](art/preview.png)

Download it from [CurseForge](https://www.curseforge.com/wow/addons/long-overdue).

Tracks every library book in World of Warcraft: Forever, and points the way when you're near one you need. All 40 books have their own mascot, and their own voice.

## Install
1. Close the game.
2. Extract the zip into `World of Warcraft\_forever_\Interface\AddOns`. You should end up with `AddOns\LongOverdue\LongOverdue.toc`.
3. Turn off other library book add-ons, or you will see two sets of map pins.
4. Start the game and type `/overdue`.

Books you have already turned in are picked up automatically. Visit your bank once so banked books are counted.

## Commands
| Command | What it does |
| --- | --- |
| `/overdue` | Open or close the window |
| `/overdue route` | Start or stop the route |
| `/overdue nav` | Turn the navigator on or off |
| `/overdue next` | Guide me to the closest missing book |
| `/overdue turnin` | Guide me to your librarian |
| `/overdue talk` | Turn the talking books on or off |
| `/overdue map` | Show or hide all pins |
| `/overdue settings` | Open the settings |
| `/overdue reset` | Clear books marked by hand and skipped stops |

Map pins: click to be guided there, right-click for details, shift-click to mark or unmark.

## Your other characters
Log in once with each character. After that, the My Alts tab shows what all your other characters have turned in, collected and still miss. Click a mascot to open that book's card. The x removes a character from the list.

## Talking books
Get close to a book you need and it calls out to you. Hand it in and it has something to say about that too. Only one speaks at a time, and they wait while an NPC is talking. You can switch off the voices and keep the speech bubble, or switch off both.

## At the librarian
A sign says who to click for each book you're carrying, and the hand-in marker on the map has a "!" over it. Some books go to the mage trainer, not the librarian. If the right person doesn't offer to take a book, the add-on stops sending you after it. `/overdue reset` undoes that.

## On the book itself
Point at a library book in your bags or bank to see whether it's collected or turned in, and who to hand it in to. You can turn this off in the settings.

## The navigator
It appears by itself within 300 yards of a book you need. The arrow is green when you face the book, amber when it's to your side and red when it's behind you. It points in a straight line, not along roads. When you arrive, it tells you where to look. Drag it to move it, and right-click to dismiss it. You can change its range and size in the settings.

## Good to know
- The Liminal and the Arcane is hidden by default because players report it can't be found in Forever.
- A Luddite's Guide to Caring for Your Demonic Pet is shown, but no librarian is confirmed to take it, so routes leave it out.
- The Zephras Isle spots for Bewitchments and Glamours are unconfirmed and drawn faded.
- Book names follow your game language. The rest of the add-on is in English.
- TomTom is optional.

## Credits
All code and artwork is original. Fonts: Almendra (SIL Open Font License) and Special Elite (Apache License 2.0). Book IDs and coordinates were checked against the public QuestieDB data and several WoW Forever guides.

## Voices

The book voices are computer-made with [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).

## Support

Long Overdue is free. If you would like to support it:

- [Buy Me a Coffee](https://buymeacoffee.com/averwing)
- [PayPal](https://www.paypal.com/donate/?hosted_button_id=J88WP3MDSR8EW)
