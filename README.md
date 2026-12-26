# myToons

A solo planner for alts, for retail and WoW Forever. It answers one question: **what should I do next?**

- Track daily and weekly tasks on every character, reset automatically.
- See every character's level, item level and professions in one table.
- See who to play next, and why.
- See every character's keys on a keyboard, and the abilities they keep on different keys.
- Clean up the warbank: see what could go, and put materials in the right character's bank (retail).

Formerly organiseMyAlts. `/alts` replaces `/oma`.

## Installation

Put the `myToons` folder in the client's AddOns directory, then restart the game:

```text
World of Warcraft/_retail_/Interface/AddOns/myToons
World of Warcraft/_forever_/Interface/AddOns/myToons
```

## Getting started

Click the minimap button or type `/alts` to open or close the window. Escape closes it too.

Log in to each character once. That scans its class, level, gear, professions and keybinds. Press Scan on the Home page
after changing gear. Keybinds are saved for each spec separately, so switch to each one once to have them all.

| Page | What it is for |
| --- | --- |
| Home | This character, its next tasks and who to play next |
| Characters | Every character in a table you can sort. Click one for its details and tasks |
| Tasks | Tick, add, remove and reset this character's daily and weekly tasks |
| Alts | Every character ranked by who to play next. Hover for all the reasons, click to open it |
| Keybinds | Your keyboard, with what each character has on every key |
| Warbank | What looks out of place in the warbank, and buttons to sort it. Retail only |
| Settings | Your enchanter (retail), and recent activity. Hover for the time, or tick Show technical details for the full log |

Tasks can only be ticked by the character they belong to. Ticking, removing and Reset offer Undo for a few seconds.
Reset all and Clear ask first.

## Who to play next

- On retail, characters are ranked by open tasks, crafting cooldowns, item level and how recent their scan is.
- On Forever, characters below the top level come first, starting with the one closest to its next level as a share of
  that level. Rested experience decides a tie. Characters at the top level follow, ranked by open
  tasks, and then any who need logging in to once before their experience is known.
- The game only gives rested experience for the character you are on. For the others it is worked out from the time since
  they logged out, using classic rates, and shown as "about".

## The warbank

Open the bank and choose the Warbank page. It lists what looks out of place and why. Tick lines and choose **Move ticked**
to take them out. A material only this character can use goes to its own bank, and everything else to your bags. One for
another character's bank stays until you log in to that character. Green, blue and purple gear is marked for your
enchanter, and only that character can tick it. Choose the enchanter on the Settings page; until you do, it is whoever
has the most Enchanting skill. Nothing is ever sold or deleted, and Undo puts things
back.

| Listed | Why |
| --- | --- |
| Grey items | Only worth selling |
| Gear | From an older expansion or for the top level, and no upgrade for any character who can wear it |
| Consumables | From an older expansion, or only one or two left |
| Gems and enhancements | From an older expansion |
| Extra copies | You have a better or equal one there; only for things that do not stack. Gear is kept while enough characters would be better off with it |
| Heirlooms | Already in your collection, so you can make them again |
| Materials | Only one of your characters can use it, or none can |

Tabards, quest items, cosmetic gear and legendary gear are never listed. Neither are materials that more than one of your
characters can use, however old, nor anything in TradeSkillMaster's `Flipping` or `Flipping Guide` profile.

| Button | What it does |
| --- | --- |
| Reagents | Moves materials only this character can use to its own bank, and shared ones from its bank to the warbank |
| Sort tabs | Moves items to the tab set up for them. Right-click a warbank tab to choose what it holds |
| Tidy | The game's own clean up, which merges stacks. It cannot be undone, so it asks first |

Who can use a material is worked out from its kind, such as cloth or herbs, and the professions of the characters you
have logged in to. For kinds that do not say, such as elemental materials, only their age counts.

Who can use gear is worked out from each character's class, level and what it wore when last scanned. One within ten
levels of being able to wear something counts. Strength, agility and intellect are not compared.

## Slash commands

These are optional: everything is in the window. Nothing is written to chat.

| Command | Opens or does |
| --- | --- |
| `/alts chars` | Characters |
| `/alts scan` | Scans this character |
| `/alts tasks` | Tasks |
| `/alts done 2`, `/alts undo 2` | Ticks or unticks the task with that number |
| `/alts daily <name>`, `/alts weekly <name>` | Adds a task |
| `/alts reset`, `/alts reset all` | Unticks this character's tasks, or everyone's after asking |
| `/alts rank` | Alts |
| `/alts keybinds` | Keybinds |
| `/alts warbank` | Warbank; add `sort`, `reagents` or `tidy` to do that straight away |
| `/alts logs` | Settings |
| `/alts debug` | Shows or hides technical details |
| `/alts logreset` | Clears recent activity after asking |

## Known limits

- Early development: expect changes between versions.
- Spells are recognised by their English names.
- On Forever there are no built-in tasks and no item level advice.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for released versions.

## Licence

MIT: see [LICENSE](LICENSE).
