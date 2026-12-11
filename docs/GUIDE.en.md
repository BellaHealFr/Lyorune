# Lyorune: the player guide

Everything you need to heal with Lyorune. No technical knowledge required.

[Version française](TUTORIEL.md)

Good to know: Lyorune is in English when your game is in English: options, in-game tour (`/lyorune tuto`), news and chat messages. You can also force the language with "Lyorune language" (General and help chapter, Language and minimap part).

On the very first launch, a **setup assistant** asks three questions before the tour: your role (healer, tank or damage), the group size you play in most (solo or 5, raid of 10 to 25, raid of 40) and the cell shape, picked from thumbnails. Lyorune sets itself up from your answers; everything can be changed later in the options. "Skip" or the close button keeps your current settings, cell shape included. To see it again: `/lyorune assistant`, or "Setup assistant" on the Home page of the options.

## 1. The options window

Type `/lyorune` (or click Lyorune's button on the edge of the minimap). The window has three columns.

**On the left, the sidebar**: thirteen chapters, each with its own rune, sorted into five families whose discreet name comes before them: Get started, Heal, Display, Group, Share. One click opens a chapter. At each login, the window opens on Home; during the session, it reopens the chapter you used last. A golden number, at the end of each chapter, counts the settings you chose yourself that differ from the default: Lyorune never changes anything by itself.

| Family | Chapter | What you set there |
|---|---|---|
| Get started | Home | Your profile, your raid frame in miniature, your changed settings, the latest version, the tutorial, the assistant and what's new |
| Heal | Spells and bindings | Your spells on clicks and keys, ranks and trinkets, tracking your clicks, your macros |
| | My heals | Your heals over time, the cell corners, your tracked spells, the global cooldown and the channel line, your cooldowns and the group's, your totems |
| | Health and range | Incoming heals, shields, low health and good health, players far away or out of sight |
| | Debuffs | Dispelling (colour, type picture and sound), icons and their seconds, important debuffs, crowd-controlled player, boss private auras |
| Display | Layout | Shown frames (tanks, target, pets, pinned players...), sorting, position |
| | Look | Cell size, shape, colours, transparency, text and name, mana bar |
| | Players | Role, marker, leader, big defensives, centre icon, threat, healers' mana, tooltip |
| Group | Buffs and assignments | Your buffs on the cells, the buffs to cast, your players, the leader's assignments and the paladin agreement |
| | Alerts | Chat announcements, your mana signals (five-second rule, edge, sound) |
| Share | Profiles and sharing | Profiles, sharing a configuration, sync between players, reset |
| | General and help | Language, minimap button, this window's theme, effects, help, performance, reading a cell, commands |
| | Friends of Lyorune | Lyorune in numbers, the healers' channel, your notebook, a word from the author and the thanks |

**In the middle, the open chapter**: the whole page at once, each part under its title, one below the other; it scrolls with the mouse wheel. Below the chapter name, its tabs ("Shape and size", "Colours and transparency"...): a click scrolls to their part, and the lit tab, underlined, follows your reading; a button always shows its whole name, and captions never leave a number or a short word alone at the end of a line. A chapter that fits on one screen (Home, Alerts) has no tabs. At the top of a part, a dark **strip** shows fake cells in the state its settings change, each with a short caption below (in Health and range: your incoming heal, another healer's and the wasted heal; the shield and heal absorb; five players from full health to the red bar; in range, out of range, very far and out of sight): it follows every setting, with the real rules and shape of your cells, and turns grey under a veil when the part is off. Hover a fake cell or a drawing: a tooltip names the setting it shows, and a click takes you there (nothing is set on the picture: each setting exists in one place only); a drawing showing one of your spells gives the game's spell tooltip first. On a narrower page, the whole strip shrinks. Search, Home and the news take you to the right setting by themselves, and the title of its part lights up for a moment. The settings are read on a calm plate, inside the theme's look.

**On the right, the preview cell**: an enlarged fake cell that follows every setting live and shows every element turned on where you placed it, with a short sentence saying what it shows (shield, corners, heals over time...). "Replay", right of its title, plays the healing burst and the health coming back again without changing a setting (it hides when magic effects and animated bars are off). Below it, the "Place the cell elements..." button (the same as in the Look chapter, see part 6), a fake group of five, then the test mode buttons (see part 7).

**Setting things**:

- **One line per setting**: its name, and its control. The explanation is not written under the line: hover it, and it shows in "What it does".
- **Checkbox**: in front of the setting's name, one click turns it on (a rune is carved in it) or off (in the Classic theme, it is the game's own checkbox). Two simple checkboxes in a row share a line, in two columns.
- **Sub-setting**: a setting that depends on the one above sits right under it (or beside it); it fades when the one above is off.
- **Side by side choices**: click the one you want; the chosen one takes the logo's gold (or the theme's look). A longer list of choices moves to the next one on each click (right-click: the previous one).
- **Number**: a step slider. The small arrows on each side of the rail lower or raise it by one step; a click on the rail moves the value there, and you can drag it. The filled part of the rail shows where you are, the small gold line marks the default value. The value is written in a small field, with its unit ("30 %", "24 px", "3 players"). You can also click the value: type the number and press Enter, or adjust it with the mouse wheel. Shift + wheel changes the value without clicking; otherwise the wheel scrolls the page, without changing a setting on the way.
- **Everything in view**: each part shows all its settings, the most common at the top, the rarest at the end.
- **Box at the end of a title**: some parts ("Heals over time", "Incoming heals", "Debuff icons"...) have their main switch at the end of their title; a click on the title turns the part's feature on or off, and the settings that depend on it fade to grey. Search finds it under its full name ("My heals over time").
- **Greyed-out setting**: it depends on another setting that is off (for example the mana bar height while the mana bar is off). You can still change it, and it counts as soon as the other one is back on.

**What you changed**: everything is saved by itself, as soon as you touch a setting. To go back:

- **Golden rune**: it lights up in front of the name of every setting that no longer has its default value. Hover it to see that value, click it to go back to it.

- **"Reset this page"**: a gold link to the right of the name of a chapter where a setting has changed. Two clicks, and every setting of the chapter goes back to its default value. Your lists, announcement texts, clicks and profiles do not move.
- **"Undo my changes"**: at the bottom left of the window, as soon as you have changed something since it was opened, with the number of changed settings in brackets. Two clicks, and everything goes back to the value it had when you opened the window: settings, clicks, lists (pinned players included), the macros of your library, announcement texts and element placement. Your saved profiles do not move. Opening another Lyorune window, starting the tour or the setup assistant does not count as closing it; closing the window does. In combat, your clicks come back as soon as combat ends.
- **"Save my settings"**: the gold button at the bottom right, under the preview cell. Type a name and press Enter (Escape cancels): your current settings become a profile, which you will find in Profiles and sharing (see part 11).

**Finding a setting**: at the top right, type a word in "Search a setting", next to the magnifying glass ("mana", "tank", "theme"...), or press Ctrl F with the window open to type there at once. Lyorune first looks for chapters (old names included: "Clics", "Indicateurs"...), then in the setting names, then in their explanations. Each result shows its chapter and the current value of the setting. Right of the search box, the name of your active profile, followed by a small arrow: a click opens "Profiles and sharing" to change it. Capitals and accents do not matter. Clicking a result opens the right chapter, opens the right tab and makes the setting flash. "Test mode" makes the 5, 10, 25 and 40 buttons under the preview cell flash, without leaving the page.

**The Home page** shows:

- at the very top, on one line, **Active profile**: the current profile, "picked by hand" or "switched on its own", and on the right the "Change profile" button;
- **Your raid frame**: your group in miniature, with the shape, size, sorting, mana bar, group backgrounds and pets of your settings (shrunk like your real cells in large raids). In a group, it shows your real players (name, class, role, raid group); alone, "Alone, show: 5, 10, 25, 40" picks the size of the fake group (the choice is marked as in "Test mode"), arranged like the test mode, in full groups of five; these buttons only change the miniature, the test mode only opens with its own buttons, under the preview cell. Sorted by role, a real group of five stays one block, tank first, like your real cells. Gold markers 1 to 4 on the miniature point to its legend: cell shape, player sorting, mana bar, your buffs on the cells (a buff of your class; no marker if it has none), then sync between players and the window theme, each with its value and chapter. A click on a line takes you to the setting: nothing is set here. A marker on the miniature works like its line (hovered, it lights it up); a click on the cells leads to the cell shape. The "Active profile" line leads, like its button, to the Profiles and sharing chapter. With 25 or 40 players, or sorted in rows, the legend moves below, in two columns;
- **Your bindings**, followed by your specialization's name: your bindings drawn. The mouse if you click (each click with its combination, the spell's icon and name; a button used without a modifier key takes its spell's icon; the wheel lights up if it is used; side buttons only appear if they are used), the keyboard keys as keycaps with their modifier keys. In grey below, "Keys of your action bars": the keys of your game action bars that cast one of your spells on an ally, with where it goes (on your target, or on the hovered frame if the game's "Mouseover Cast" setting is on or if the key holds a "Lyo:" macro); Lyorune never changes these keys. The drawing follows your changes and your specialization. Hover a drawn click, key or mouse button: a tooltip gives its binding and spell, and a click takes you to its line in My shortcuts, which flashes; a key of your action bars gives its game slot's tooltip. "Change my bindings ›" opens Spells and bindings. If Clique or the game's click casting handles your clicks, a sentence says so instead of the drawing, with the keys of your action bars below;
- **Your changed settings**: every setting that is no longer as installed. A click on a name takes you there; a click on its golden rune puts it back. This part only exists when a setting has been changed;
- **Latest version**: what the most recent version brings, with "Show me" leading to its setting;
- **Discover**: "Start the tutorial", "Setup assistant" and "All the news". The news also opens again at any time from the "What's new" button at the top of the window, left of the search box (a gold rune and number count the versions released since you last read them), with Shift + click on the minimap button or with `/lyorune nouveautes`; after an update, a line in the chat reminds you when you close it. The news window has two columns: on the left "Since your last visit" (the versions not read yet), then each version with its date; on the right its notes, sorted into New, Improved and Fixed, with a filter above them. Under a feature, "Show me in" followed by a chapter name opens the options on that chapter, or on the setting itself, highlighted. "Full log", at the bottom, shows every version at once. It is marked as read when you close it. The tour closes the window while it shows the cells, then presents the window area by area (sidebar, chapter page, preview cell, search), and gives the window back on the chapter you were in. Its cards sit next to your frames, never on top of them; if your frames are hidden ("In combat only", or solo without your own frame), it opens the fake group of the test mode to show you the cells, then closes it. Escape or the close button stop the tour at any time, and the window comes back the same way. A window open next to the options (My macros, Placement, Report a bug...) is closed when the tour starts; opening one during the tour stops it, and the options stay on the page you are on. The setup assistant also closes the window during its three questions and gives it back on the Home page.

At the bottom of the General and help chapter (Help tab), "Reading a cell" shows the main colours of a cell on ten real cells, as your settings draw them (an element you have hidden says so under its cell, a click leads to its setting), and "Commands" lists the `/lyorune` commands in two columns. Above, the Help part draws what happens after an update (the news window, or only the gold number in the header if you turn off "What's new after an update") and the message you get if Lyorune hits an error.

## 2. The frames

Every player in your group has a frame. The coloured bar is their health: the shorter it is, the more hurt they are.

| What you see | What it means |
|---|---|
| Light green at the end of the bar | Heals are already on their way; on a green bar (hunter, monk, or almost full health with "Remaining health"), this part is paler to stay visible |
| Your heal, then a paler part | "Whose" (Health and range chapter, Incoming heals part): Separate, your heal at the end of the health then other healers' heals; Mine, only yours; All together, a single colour. Works in combat |
| A light veil filling your heal | You are casting: once full, the heal lands; it disappears if the cast is interrupted ("Fill while casting"; pale with "All together") |
| Your heal in amber, or copper | Overheal warning: incoming heals exceed the missing health (amber), or exceed it by more than a quarter of the health (copper). The part that will be wasted also shows as stripes of the same tint, on a dark veil, at the end of the health and the mana, even at full health; your heals over time count too, if shown. Worked out by the game, even in combat |
| A last tint after the incoming heals, brighter at its start | What your heals over time will still restore (Renew, Rejuvenation, Regrowth, Riptide, Penance, Wild Growth); the brighter part is the next tick. The segment goes down at each tick, glides when you cast again and turns paler during the last 3 seconds ("My upcoming heals over time", Health and range chapter, even in combat) |
| A light frame, barely filled | Your Prayer of Mending is waiting for this player to get hit; it follows its new carrier when it jumps, if the game lets the aura be read ("Pending Prayer of Mending", just below "My upcoming heals over time") |
| Small "+2.1k" number in the heal colour | The amount of incoming heals (only yours with "Mine"), even in combat; empty when nothing is coming ("Heal amount", off at first) |
| Short white flash on your heal | Your cast just succeeded: it shows the healed player ("Flash when the heal lands"; pale with "All together") |
| Light strip at the bottom of the bar | They have a shield (your choice, Health and range chapter, "Shield position": following the health, striped like the game's frames, with a bright line at the end when the shield exceeds the missing health) |
| Small "+1.2k" number in the shield color | What is left to absorb, every shield counted, even in combat; it disappears when the last shield breaks or ends ("Shield amount", Health and range chapter, off at first) |
| A drink at the bottom left | This healer is low on mana (threshold of your choice in the Players chapter, Healers' mana part): works in combat, even when the game hides mana |
| A second drink just to the right, draining | This healer is drinking ("Healer drinking", same part): wait until they are done before moving on |
| Dark red at the end of the health | A debuff "eats" that part of their health: your heals fill it first, before they count |
| Bar under the health | Their resource, in the game's colour: mana in blue, rage in red, energy in yellow, focus in orange; it follows the druid's form (everyone, by default; "Healers" shows only their mana; height from 2 to 60 pixels and colour adjustable in the Look chapter, the Mana bar part; the health always keeps at least 10 pixels of the cell; mana colour: blue, sky blue, purple, teal or white part). With "Mana percentage in the bar", the % is written in it, even in combat |
| Red overlay (it flashes for a few seconds when health changes) | Their health is low |
| Coloured line at the top of the health, with a soft glow | Their threat: yellow, they are about to pull the monster; orange, they have it but are about to lose it; red, they hold it firmly. "Show threat" setting (Players chapter, Threat part): glowing line (at first), red border, both, or no |
| Red border (if you choose it) | They have the monster on them |
| Glow of the line | It is steady, never flashing: "Glow around the line" sets it from 0 (off) to 100 %, 50 % at first |
| Small coloured square in a corner | A spell you placed in that corner (My heals chapter): it drains over time |
| White border | They are your target |
| Blue, purple, brown or green outline and light tint | A magic effect, a curse, a disease or a poison that YOU can remove (the name and health stay readable) |
| Faded frame | They are out of your healing range |
| Pale health, mana and name (if you turn it on) | They are healthy, above your threshold (90% by default): those who need healing stand out. Their icons, dispels and threat stay sharp, and the cell under the mouse becomes sharp again. Switch "Fade healthy players", Health and range chapter, off by default |
| Gold line on the left edge | It is one of your players: a raid group or a player you look after (Buffs and assignments chapter, My players part), or your share of the assignments sent by the leader. Nothing shows until you have chosen something |
| Frame faded further, footprints in the middle | They are far away (about 100 yards or more): you really need to move. Works in dungeons and raids too |
| An eye in the middle, for 3 seconds | The game just refused your heal: they are out of sight (behind a pillar, a wall). Step aside |
| "Dead", "Ghost", "Offline" | They are dead, a ghost, or disconnected (their frame stays in place) |
| Small icons at the top left (Tile, Square), at the top right of the health (Bar) or at the top of the block at the end of the cell (Strip) | Your heals over time on them |
| Icons at the bottom right (Tile, Square), at the bottom right of the health (Bar) or at the bottom of the block at the end of the cell (Strip) | Their debuffs (hover one: what it does) |
| Large icon on the left | An important debuff (boss, or your own list) |
| Small picture on the left, next to the big icon's place; in Bar and Strip, just before the name (blue drop, purple skull, green vial...) | The type of the debuff you can dispel: magic, curse, poison, disease |
| Pulsing golden outline | An important debuff is applied (with a sound for those in your list, if you turn it on) |
| Icon with a blue edge on the right edge (Tile, Square), or just before the health number (Bar, Strip) | A big defensive on the player, cast by anyone: Shield Wall, Divine Shield, Blessing of Protection, Barkskin, Evasion, Ice Block... (two at most) |
| Icon with a red edge in the centre | The player is crowd-controlled: stunned, feared, polymorphed, asleep... |
| Icons drawn by the game (in the centre, by default) | Boss debuffs the game hides from addons: it shows them itself on the frame |
| Row of small icons at the bottom left | Your buffs to cast again on this player, grey with a red edge: missing, lost or ending soon. A buff that is up is not shown. The same row out of combat, in combat and in battlegrounds |
| Resurrection icon in the centre | Someone is resurrecting them; with a dial emptying and seconds: the resurrection was received, they have that much time left to accept it (yours, or a synced healer's) |
| Green check mark in the centre | They just got back up (3 seconds) |
| Summon icon in the centre | A summon is offered to them (with the time they have left to accept it), or they accepted or declined it |
| Phase icon in the centre | They are in another phase: they seem close, but your spells cannot reach them |
| A druid's role icon | On WoW Forever, the game changes a druid's role with their form (bear: tank, cat: DPS) and does not set it back afterwards. Lyorune shows the role of their talents instead: a Restoration druid stays a healer, a Balance druid stays DPS; a Feral druid keeps the game's role. Yours is read from your talents, other druids' roles come through syncing if they have Lyorune (otherwise, the game's role). Setting "Druid role from talents", Players chapter. Sorting "by role" stays the game's. `/lyorune role` tells what Lyorune knows about your role |
| Crown next to the role icon | They lead the group (a small flag: a raid assistant). It never sits on the role icon: if you pushed it there in the element editor, it comes back right beside it on a tank or a healer |

The main colours are recalled in game, on real cells: General and help chapter, "Reading a cell".

Hover a frame out of combat: the tooltip shows the player, then the list of your clicks and keys with the spell or macro of each.

**Pointing a player out to the group**: hover their cell and press the game's ping key (set in the game's key bindings). The player is marked for the whole group, as if you aimed at their character, without hunting for them in the fight. Can be turned off in the Players chapter ("Game ping on a cell", in the When hovering a cell part).

## 3. Healing with one click

Click anywhere on a frame, name, health, mana and icons included: the spell is cast on that player, without targeting them. The guided tour shows you one, framed, on its "Heal with one click" card.

**Targeting a player**: Alt + left click on their cell; Alt + right click opens their menu. Both clicks are set at first (and added on update if they were free, in Lyorune and in the game's click casting) and change like any other: "Target" and "Player menu" are at the top of the spell window, for any click or hover key. To target yourself or a group member without the mouse, the game already has its own key bindings: Esc, Options, Keybindings, Targeting section ("Target Self", then each party member).

To choose your spells: `/lyorune`, **Spells and bindings** chapter. At the top, your specialization's name, then your bindings drawn, as on the Home page: the mouse and its buttons in use, the keyboard keys, each with its spell's icon. Below, all your shortcuts are on a single list, one per line: a small mouse or a small keyboard, the click or key, the spell's icon and name, then on the right "+" for a variant and "×" to remove it. When you hover a line, "What it does" recalls everything it can do; hover its spell for the game's spell tooltip.

**Adding a shortcut:**

1. Click "+ Add a click or a key".
2. On that same button, do the combination you want: a click (left, right, middle, buttons 4 and 5), with or without Alt, Ctrl, Shift, even several at once (Ctrl + Shift + right click). A keyboard key, an extra mouse button or the wheel work too.
3. Pick the spell in the window that opens. Lyorune only offers spells your character knows at its level.

**Which spells are offered?** All your heals, dispels, resurrections and buffs, even those without a target: Inner Fire, shaman shields and weapons, paladin auras and Righteous Fury, Holy Nova, Tranquility, healing totems. An offensive spell is never offered. A spell missing? Type `/lyorune spells`: Lyorune writes in the chat the spells it offers, the spells of your class that are missing and why (not learned, other specialization, passive), and the ones it leaves out.

**Choosing a spell's rank** (to save mana, or a small quick heal in a battleground): at first, all your bindings cast the highest rank. To choose, tick "Choose spell ranks" (Ranks and trinkets part); untick it again and everything goes back to the highest rank, and the ranks you chose come back if you tick it again. Then, in the choice window, a small number in the corner of an icon means the spell has several ranks. A click takes the highest rank, which follows your new ranks as you level up. A **right-click** opens the list of its ranks, with the level each one is learned at and its mana cost; the game's tooltip, on hover, gives its exact figures. The binding's line then shows the rank ("Greater Heal, rank 1"). You can also drag a rank from your spellbook: a low rank stays that rank, the highest rank becomes "highest". The game's spellbook sometimes hides low ranks: the list says so, and an option in the spellbook's settings shows them. A rank this character does not know (another player's sharing code, another character) is written in orange and casts the highest rank. The "Lyo:" macros on action bars and sharing codes keep the rank.

**A low-level player?** Nothing to set: for a buff or a heal over time cast at the highest rank, the game itself casts the strongest rank that player can receive. A rank you chose adapts too: on the cell of a player whose level is too low, Lyorune sets the best of your ranks they can receive, never stronger than the chosen one ("Rank adapted to the healed player's level", ticked at first). It is worked out out of combat, on every change of group, level, target or focus; in combat, the cell keeps its rank until the fight ends. If none of your ranks is low enough, the chosen rank is cast and the game may refuse it.

**Another spell depending on the situation (variants)**: the small "+" at the end of a line adds a variant of that binding, shown just below it, indented. The same click then casts something else:
- **On an enemy**: on a frame showing an enemy (Target, Focus, an ally under Mind Control), for example Smite or Dispel Magic instead of your heal. The choice window then offers your offensive spells. The game chooses at the moment of the click, even in combat.
- **In PvP**: in battlegrounds, for example a lower rank or a faster heal. Lyorune sets this spell when you enter and puts the other one back when you leave (if you leave in combat, at the end of the fight).
- **On a tank**: for example Greater Heal at the highest rank on the tank, and a cheaper rank on the others, with the same click. Always right in the "Tanks" frame and in the per-role frames ("By role" layout in a raid), even if the group changes mid-fight. Elsewhere, Lyorune sets it out of combat from each player's role; if a role changes in combat, the frame follows at the end of the fight. For a rank that is always right, show the "Tanks" frame. On a tank, this variant also comes before "Out of combat"; in PvP, "In PvP" comes before it.
- **Out of combat**: a spell only, for example a buff out of combat and your heal in combat. The game chooses at the moment of the click.

A variant has its own "×" to remove it alone; removing the binding also removes its variants, and changing its combination takes them along. They go into sharing codes and into the frames' "My clicks" tooltip.

**No healing on an enemy** (Casting the spell part, ticked at first): on a frame showing an enemy, a binding without an "On an enemy" variant does nothing, instead of sending your heal to them (otherwise the game may cast it on you). Target, Player menu and Stop casting work everywhere.

**What is impossible**: choosing a spell by the player's health or mana. The game hides these values in combat and no macro can read them.

There is no limit: add as many lines as you like. All lines stay visible; when the list is long, scroll the page with the mouse wheel.

- **Changing the spell**: click the spell of the line, or drag a spell from your spellbook onto it.
- **Changing the shortcut**: click the click or key of the line, then do the new combination. If it was already taken, the two spells are swapped: nothing is lost.
- **Using a trinket with the spell**: first turn on "Trinkets with spells" (Ranks and trinkets part). Each line then has two small squares towards the right, your top (1) and bottom (2) trinkets; the tooltip says which one. Click one to light it up (golden border, your trinket's icon): the trinket is used right before the spell, only if the player is alive. Click again to turn it off. If the trinket is not ready, the spell is still cast.
- **See which clicks you use**: turn on "Count my clicks" (Tracking my shortcuts part). A number appears on the right of each line ("412 times"): how many times you used it, for this character and this specialization (the tooltip says since when). A line never used is pale: a click you may want to free. Every click counts, even if the spell fails (out of range, on cooldown). Changing the spell of a line resets its count; swapping two bindings keeps each spell's count. "Reset my counts" starts again from zero for the specialization shown.
- **Stop casting**: in the spell choice window, this button turns a click into a "stop" that interrupts the spell being cast (a long heal that is no longer needed, for example).
- A left or right click without a spell, alone or with Shift, Ctrl, Alt, keeps its usual role: target the player, open their menu.

The settings of the click itself are in the **Casting the spell** part, below the list: "Cast on press", "The same shortcut raises the dead", "No healing on an enemy", "Shortcuts per specialization", then alone on its line "Let Clique or the game handle clicks". Choosing ranks and trinkets have their own part, **Ranks and trinkets**; counting your clicks and the two warnings explained below have theirs, **Tracking my shortcuts**, whose result shows in the list of your bindings.

At the top of these parts, a picture shows what your settings do, with your own spells: when your spell goes (on press or on release), what your healing binding does on a dead player (your resurrection, if you have one) and on an enemy; then the rank list of one of your spells, the rank a lower level player gets, and a binding line with its trinkets. Change a setting: the picture follows. A click on one of its drawings leads to the setting it shows.

### A click the game also uses

The game has its own click casting (in the spellbook). If it uses the same combination as a Lyorune click, it may go first. Lyorune tells you once in the chat, and the line turns orange in the **Spells and bindings** chapter: change the combination on one side or the other. Lyorune never changes the game's bindings. To stop being warned, turn off "Warn about a click the game also uses" (Tracking my shortcuts part).

Example for a priest: left click for Flash Heal, right click for Renew, Shift + right click for the shield, middle click to dispel, Ctrl + Shift + left click for Prayer of Healing.

### A new spell without a click

You just learned a spell usable on an ally, and none of your clicks or keys casts it? Lyorune tells you once in the chat, and the spell shows up in a gold-framed banner, under "Add", in the **Spells and bindings** chapter:

- hover the banner: the game's spell tooltip;
- "Assign": then do, on the "Add" button, the click or key you want, and the spell is put on it straight away;
- "×": Lyorune stops suggesting it.

Your resurrection and your group buffs are never reported. To see nothing at all, turn off "Report a spell without a shortcut" (Tracking my shortcuts part).

Your clicks are saved per class: each character keeps its own.

### One specialization, its own clicks

Your character has two specializations (two talent groups)? Each one has its own clicks and its own keys. When you switch talents, Lyorune moves to the right clicks by itself, macros included.

- At the top of the **Spells and bindings** chapter, Lyorune shows which specialization's clicks you are looking at ("Restoration: bindings of this specialization"); without "Shortcuts per specialization", it writes "Bindings of all my specializations".
- The first time, your second specialization takes over the clicks of the first. Then change whatever you like.
- "Copy the other specialization", on the same line, takes over all the clicks and keys of the other one.
- Want the same shortcuts everywhere? Turn off "Shortcuts per specialization" (Casting the spell part).

### My macros: several actions in one click

A macro does several things in one click: use a trinket then heal, resurrect a dead player or heal a living one, attack an enemy or heal an ally...

Lyorune keeps your macros in a library. You write a macro once, then put it on as many clicks and keys as you like, in both specializations. If you edit it, all its clicks follow. It takes no room in the game's `/macro` window, unless you drag it onto an action bar (see below).

**Open the library**: **Spells and bindings** chapter, "My macros..." button below the list (or the same button in the spell picker).

**Three ways to create a macro:**

1. **The wizard** ("Wizard..." button): pick your healing spell, then tick what you want: stop the current cast, use a trinket, resurrect the player if dead, cast an attack spell if it is an enemy. Lyorune writes the macro for you.
2. **Write it yourself** ("New" button), like a game macro, one command per line.
3. **Take a game macro** ("Import from /macro..." button), or drag it from the `/macro` window onto the list.

**Aiming at the player of the frame.** Nothing to write: a command without a target goes to the player of the frame.

```
/use 13
/cast Rejuvenation
```

A macro found on the Internet with `[@mouseover]` works as it is. To place the player of the frame yourself, write `{cible}`: `/cast [@cible,dead] Resurrection; [@cible] Flash Heal`. A written target (`[@player]`) is always respected. If you prefer your macros to go out exactly as written, untick "A command without a target aims at the frame" in the library.

**One macro for both specializations.** The game condition `[spec:1]` or `[spec:2]` picks the spell according to your talents:

```
/cast [spec:1] Flash Heal; [spec:2] Rejuvenation
```

**Checked while you type.** Below the macro, Lyorune points out:

- a typo in a condition (`[mod:shfit]`, `[ded]`);
- a forgotten bracket, a macro that is too long: the game accepts 255 characters at most, target included (the counter below the macro counts them);
- a macro that fits on a click but not on a game action bar, where the target takes a little more room (in yellow: it still works on your clicks);
- a spell your active specialization does not know (maybe it belongs to the other one);
- a spell written with other accents than in your spellbook: the game sometimes spells a name without its accent, and the macro then casts nothing. Lyorune gives the right spelling, and "Fix spelling", next to the "Check" title, puts it in the macro;
- a command that runs code (`/run`, `/script`).

The first three findings are written out, the number of the others is given at the end of the "Check" title. Just below, "Sent to the game" shows the exact text that goes out on the click, and "Used on" the clicks that use the macro, then its copy in `/macro` if you dragged it onto a bar. A text too long for its place can be read in full by hovering it.

The macro saves itself when you pick another macro or close the window. "Save" does it at once and says "Saved" on the button for two seconds.

The assistant, the import and the spell picker always open on top of My macros, whole.

**Putting the macro on a click:**

- drag it from the list onto the spell of a line in the **Spells and bindings** chapter;
- or click that spell: your macros are listed below your spells, in the "My macros" row.

On a small screen, the options window fades out while the library is open: close the library, the options come back, then click the spell of a line.

**Putting the macro on a game action bar:** out of combat, drag it from the list onto an action bar. Lyorune makes it a real game macro, stored in `/macro`, in your character's tab, named "Lyo:" followed by its own name. On a bar there is no frame: the macro aims at the player under your mouse (a frame or a character), otherwise your target, otherwise yourself if the game casts on you when nothing is targeted. So it works when you click the bar as well as with a key.

The copy follows the macro: when you change its text or its name, it changes too (at the end of combat if you are fighting), and it goes away when you delete the macro. Only the macros you drag take room in `/macro`; when there is none left, Lyorune says so. A macro too long for a bar is refused with the reason, and still works on your clicks. If you remove the copy yourself in `/macro`, Lyorune does not create it again. It never touches your other macros.

**Deleting a macro** asks for a second click: the macro goes away with all its clicks and keys. Changed your mind? "Undo my changes", at the bottom of the options window, gives back the macro and its clicks.

Your macros stay on your computer: they are never sent or received in a shared configuration, and "Reset everything" does not erase them. When a click holds a macro, automatic resurrection is not added to it: use the "If the player is dead: resurrect them" box of the wizard.

Already used macros with a previous version? They are moved into the library by themselves, on the same clicks.

### Ready-made macros for your action bars (optional)

If you ask for it, Lyorune creates a real game macro for each spell of your clicks. Nothing is created until the setting is turned on.

1. **Spells and bindings** chapter, "Tracking and macros" tab, "Macros for the bars" part: turn on the switch in its title. In the picture, one "Lyo:" icon per spell of your bindings, an arrow, then the first six slots of your main action bar, with what they hold and their key; with the part off, the picture stays greyed.
2. Drag an icon (or click it) and drop it on one of these six slots, or on any game action bar. Out of combat only; what the slot held comes back to your cursor, as in the game. You also find them in `/macro`, in your character's tab: their name starts with "Lyo:".

The macro heals the player under your mouse (a frame or a character), otherwise your target, otherwise yourself, even when the click holds a macro of your library. It updates when you change your clicks. Lyorune never touches your other macros. To do without them, turn off the switch of "Macros for the bars" or click "Remove Lyorune's macros": the macros you dragged from My macros stay on your bars.

## 4. Hover keys

Prefer the keyboard, or does your mouse have many buttons? Keys are set on the same list as clicks, **Spells and bindings** chapter:

1. Click "+ Add a click or a key".
2. Press the key you want: a letter, a number, a mouse button from the 6th on, the wheel, with or without Shift, Ctrl, Alt (and their combinations). Escape cancels.
3. Pick the spell.

Then hover a frame and press the key: the spell is cast on that player. The key only changes role while you hover a frame. The number of keys is not limited.

## 5. Resurrecting a player

With "The same shortcut raises the dead" (Spells and bindings chapter, Casting the spell part, on by default), simply click a dead player with your usual heal click: Lyorune casts your resurrection instead. No extra key.

## 6. Moving and sizing the frames

Where the frames go is set in the **Layout** chapter, the cell size in the **Look** chapter (Cell size part).

- **Move**: drag the "Group" label above the frames. In a raid, each group has its own column and number ("Group 1" to "Group 8"), or the role name when sorting by role: any label moves the whole set.
- **Lock**: "Moving the frames" (Position part) offers "Free", "Locked", or "With Alt", "With Ctrl", "With Shift": the frames then only move while you hold the key. While they are free, a small "unlocked" note shows above them. They can never be moved in combat. "Move frames back to the centre" brings them back to the middle of the screen.
- **Each character has its own place**: the position is kept for each character, even after logging out. A new character starts from the default position.
- **Without labels**: turn off "Group number above". They only come back while you move the frames: with "Free" in "Moving the frames", they therefore stay shown; pick "Locked" or a key (Alt, Ctrl, Shift) to hide them.
- **Size**: Look chapter, Cell size part, "Width" and "Height"; "Spacing" is further down the same part.
- **Overall scale**: "Overall scale (%)" (same part), from 50 to 200%. Everything grows or shrinks together (cells, icons, texts, labels) without changing your size settings. Test mode follows the same scale. In combat, the change waits for the end of the fight.
- **Place the cell elements**: "Place the cell elements..." button (Look chapter, Cell shape part, or below the preview cell, on every page). A sample cell, enlarged to fill the whole area right of the list, shows every element: name, health text, role icon, class icon, raid marker, group leader, centre icon, your heals over time, debuffs, important debuff, crowd-controlled player, big defensives, my buffs (one up, one to cast again) and private auras. The tick box in front of each element shows or hides it on your cells: it is the same setting as in the options (the name has its own in the Look chapter, the centre icon in the Players chapter). A hidden element stays on the sample cell, see-through, and greyed out in the list: it keeps its place and size, and gets them back when you tick it again; you can even place it before showing it again. Its room goes to the others while it is hidden: without the role icon, your heals over time reach the edge (Tile, Square) and the name starts at the far left (Bar, Strip); without my buffs, debuffs do too; in Bar and Strip, a row on its own (heals or debuffs) can take the full height of the health bar. The others give the room back when it returns. "Show all" brings them all back at once. Under the list, "Also on the cell" shows or hides the mana bar, the shield, incoming heals, the low health red bar, the threat and the dispel frame (a setting with choices, like the mana bar or the health text, gets back the choice you had when it returns). Drag an element with the mouse, or pick it in the list and nudge it with "Left", "Up", "Down", "Right": one pixel per click, five with Shift. The offset is shown under the cell and your real cells follow at once. For the size, "-" and "+" under the arrows, or the mouse wheel on an icon of the cell, make it smaller or larger by 10 % per step, from 50 to 300 % of its original size; your heals over time and debuffs change size together, and their row wraps or shrinks when it no longer fits. An icon never grows larger than the cell: "As large as this cell allows" is then shown. If a neighbour is in the way, the message names it ("The role icon is in the way: uncheck it to free its room"). "Fill the room", next to "Show all", gives the chosen element the largest size that fits in one click. The name and the health text follow "Text size", private auras "Private aura size", and the thin bars of your heals keep their thickness. A size changed in combat applies to aura icons as soon as combat ends. "Put it back" gives the chosen element its original place and size, "Reset all" does it for all of them (a second click confirms). An element stops at the edge of the cell: it never leaves it, neither on the sample cell nor on your real cells, whatever the shape and size of the cells. The name and the health text shrink near the edge instead of going out (a long name then ends with "..."). Your heals over time and debuffs are shown with the number of icons you have set: the whole row stays in the cell. When an arrow cannot push any further, "At the edge of the cell" is shown under the cell. The raid marker, which sits astride the top of the cell, can move down but not up. If you later make the cells smaller, an element pushed far comes back to the edge by itself, and gets its place back if the cells grow again. Each cell shape (Bar, Tile, Square, Strip) keeps its own placements and sizes. By default nothing overlaps: your heals over time at the top left, the role icon and the leader at the top right, the name in the middle, my buffs at the bottom left and debuffs at the bottom right (Tile, Square), all sized to the cell. **Each character has its own placements**: setting the elements on your priest changes nothing on your paladin. A new character starts from the last placements used. "Copy the placements of...", under "Show all", lists your other characters who have placed an element: pick one, its placements and sizes, for every shape, replace those of the character you are playing. Placements are not part of profiles: those one of your profiles kept before 1.49.0, if they differed from yours, are still offered in that list as "Profil : its name". A sharing code from an older version is converted on import: its elements land where its author saw them. When updating to 1.49.0, an element you had moved or resized stays exactly where you had put it, at the same size; only a row of heals or debuffs that would cover the leader crown or my buffs can lose a pixel or two.
- **Sorting**: by group, by role or as a grid (Sorting part). By role, choose the order (tank, healer, damage, or any of the six combinations) with "Role order", just under the sorting. As a grid, the whole raid is one block with no gap between groups: "Cells per column" sets its height (8 cells per column give 5 columns for 40 players). A setting that belongs to one sorting (Each group keeps its place, Role order, Cells per column) only appears with it; the search still finds it and then takes you to the sorting. **Background and border per group** puts each group on its own background, in theme's colours.
- **Order in each block**: group order, by name, or by class then name (all priests together, then all druids...). The game keeps this order up to date by itself, even in combat, when someone joins or changes group. When arranged by role, "by class" sorts by name within each role.
- **Each group keeps its place**: when arranged by group, group 3 always stays in the 3rd column, even if group 2 is empty. Handy to find a player at a glance. Turned off, groups close up.
- **Tanks**: a frame of their own, moved separately (Shown frames part).
- **Pets**: "Pets" (Shown frames part): No, In a party (the default) or In a party and a raid. Solo or in a party, pets form a column of their own, right of the group, each facing its owner: you see at once whose it is. In a raid, a "Pets" column sits right of the groups, in group order; each cell shows its owner's name (the pet's own name is in the tooltip). A pet takes its owner's class color, paler, and its cell fades when it is out of range of your left-click spell. Their cells are smaller ("Size of their cells", 60% by default). A pet summoned in combat shows at once. Test mode shows some too.
- **Pinned players**: a small "Pinned" frame for the players you want to keep apart (a second tank, a player to watch). To pin someone: hover their cell and type `/lyorune pin` (handy in a macro on a key), or target them and click "Pin my target", or type their name in the "Pinned players" list (these last two are in the Shown frames part). The same action unpins them. The frame only shows when a player from the list is in your group; move it by its label. In combat, a change to the list waits for the end of the fight.
- **Target, target's target, focus**: Shown frames part, "My target's cell", then further down the same part "My target's target cell" and "My focus cell". They appear in a small "Target" frame, moved by its label like the others. Each cell has your clicks and the same look as the group's. It only appears when the target or focus exists, even in combat. An enemy is red, a friendly non-player character green, and neither shows heal or debuff icons. A friendly character (an escort, for example) is healed with a click on your target's cell; it fades when out of range of your left-click spell. Your target's target (for example the player the boss is hitting) is checked twice a second, since the game gives no notice when it changes.
- **When to show them**: "Show the frames" offers "Always" or "In combat only". "Always" keeps the frames on screen, in and out of combat, including when you quest alone (with "My own frame when solo" on). Even without your frame, the missing buffs panel offers your own buffs when you play solo. "In combat only" makes them appear when a fight starts and disappear when it ends. The labels show along with the frames.
- **A frame stays empty?** Type `/lyorune diag`: Lyorune writes the state of each frame in the chat. Copy those lines into your report (`/lyorune bug`).
- **The game's frames**: Lyorune never touches the game's frames. In a raid, to keep only Lyorune: eye-shaped "Hide Groups" button in the raid manager, on the left of the screen. In a party, the game cannot hide its frames: move them in Edit Mode (Esc, Edit Mode).
- **Large raids**: "Shrink cells in large raids" (Look chapter, Cell size part) makes the frames smaller above 10 players (8%), then above 25 (15%), never below the minimum sizes. Bar and Strip only lose width, so their icons and text stay readable; Square, already small, does not change.

## 7. Trying without a group: test mode

Type `/lyorune test`, or click "5", "10", "25" or "40" under "Test mode", in the right column of the options window (below the preview cell). A fake group appears, and it lives like a real one: tune the look to your taste, everything changes live.

**A group that lives.** You are in second place, under your own name, with your real mana. Your teammates carry well-known WoW names: Kungen is the tank, and Leeroy is the dead player to raise. Every second the tank takes hits, the others now and then, and another healer heals the most wounded. Debuffs come and go (up to three at a time), a polymorph passes. A player wanders off and comes back (out of range, or very far). Threat changes, a big defensive lights up, a heal absorb lands. A player disconnects and comes back. The other healers spend their mana, drink, then go on. A summon arrives now and then.

**Your clicks cast your real spells.** Click a fake cell like a real one: the spell of that click is cast on you (your character), with its real rank, mana cost and cooldown. The fake cell reacts like a real cell:
- your incoming heal fills while you cast, then health goes up with a short flash, by the amount of your real heal; overhealing shows on the end of the bar (overheal warning);
- your heals over time take their place, run down and are drawn on the bar; your corners take your spell, with its time;
- your shield lands, then Weakened Soul at the end of your heals;
- your dispel removes the debuff;
- on Kungen, your "On a tank" variant is the one cast;
- your channelled heal (Penance) empties its line on the cell, and the five second rule line runs on your own cell;
- on Leeroy, your resurrection shows in progress at the centre of the cell, then received with the time left to accept; he gets up a few seconds later, with the green check mark, and he has lost his buffs.

**Your buffs.** Some fake players lack some of your buffs: they show in grey on their cell, and the buff strip offers them as for real ("Whole raid" when several lack one). A click casts the real buff on you, and the fake player (or the whole fake raid for the group version) no longer lacks it. A buff sometimes runs out: to cast again.

Drag the "Test mode" banner to move the fake group: your real frames will take the same place (same lock as the "Group" labels). To leave it, click the same number a second time, or "Close" at the end of the "Test mode" banner above the cells (or type `/lyorune test` again). Test mode also closes by itself if a fight starts.

## 8. Look

**Look** chapter, in three tabs (Shape and size, Colours and transparency, Text and mana). Each part opens on a picture of cells drawn like yours, and each choice you can see is picked as thumbnails: a small cell drawn with that choice, in your colours. Hover a cell of the picture: its setting is named, a click takes you there.

- **Cell shape**: four large thumbnails show each shape like a real cell: your colours, your icons (heals, debuffs, role, buff) and your placements, at the shape's original size, written to the right of its name. **Bar** (name on the left, health on the right), **Tile** (the original shape), **Square** (small, for large raids) and **Strip** (one long, thin line). One click is enough: size, text and mana bar follow. You then fine-tune each value in the Cell size part, just below. "Undo" cancels the last choice, "See it live" shows a fake group of 10 players.
- **Cell corners**: square or rounded, whatever the shape. Just below, "Place the cell elements", with its "Open..." button.
- **Cell size**: the picture shows three cells at their real size on your screen (scale included) with their spacing and, if "Shrink cells in large raids" is ticked, the size they take from 11 to 25 players, then from 26 to 40. Then width, height, overall scale and spacing (see part 6).
- **Colours**: the picture shows a warrior, a druid, a mage, a paladin and a rogue, in their class colour or their remaining health colour. **High contrast**: frames on a black background, white border, larger text. It also applies to Lyorune's windows, in very dark grey with light text (easier on the eyes than pure black and white). It replaces the theme and the bar texture: both choices stay greyed out while it is on, and a sentence says so. **Cell theme**: Neon, Clean, Glass, Classic or Heroic. **Bar colour** and **Class colours**, side by side: "Vivid" (default) for bold, bright colours, or "Natural" for the game's own, greyed out when the bars do not use class colours. **Bar texture**: the theme's, Lyorune, Blizzard or Raid; with LibSharedMedia, its textures are added to the thumbnails.
- **Transparency**: the picture sets three cells on a landscape: a player in range, at the frame opacity, a player out of range (both opacities add up, as on your frames) and one at the bar brightness. Then "Frame opacity", "Out-of-range opacity", "Bar brightness" and the **one-click look** as thumbnails: "Subtle", "Semi-transparent", "Clearly visible". The thumbnail whose two opacities are yours stays lit.
- **Text**: the picture shows three players at their real size, at full health, 63 % and 31 %. Then the player name, the health text as thumbnails (missing health, percentage, health and total such as "1400 / 2000", written under the name on Bar and Banner so the name keeps its room, or nothing) and the text size.
- **Mana bar**: for everyone, for healers only, or none, as thumbnails; the picture below shows two healers, a warrior and a rogue, with their bar (mana, rage, energy) or without. Its height, its colour (as swatches) and the percentage written in it come next (see part 2).

### Lyorune's windows

**General and help** chapter, "Lyorune windows" part: it dresses the options window, the guided tour and the small windows, never the cells.

- **Window theme**: nine complete looks, picked on thumbnails sorted into three groups, Styles, Classes and Season (each thumbnail is a small window in its theme's colours, "My class" in your class's; a click dresses the window, the current theme has a golden edge), each with its own frame, buttons, checkboxes and section titles. Below the thumbnails, a miniature logo and window show the logo animation, the header's healing light and the runic inscription, as your settings make them; the logo animation is also picked on thumbnails, greyed out without magic effects or with reduced motion. The change is immediate, no `/reload`, and the header (logo, name, version) stays the same; in Classic only, it takes the place it has in the game's windows.
  - **Modern** (default): clean slate background with rounded corners, flat buttons, checkboxes where a rune is carved, the logo's gold and frost runes.
  - **Classic**: like the game's own windows, with a thin metal frame, even on all four sides, on a stone background; the Lyorune logo, its name and version stay in their place at the top left, as in the other themes, and the game's red cross closes the window; the red buttons, tabs and checkboxes are the game's own, and input fields are sunken. Lyorune's small windows have the same frame.
  - **MMORPG**: an open grimoire, in the game's diamond metal frame on a stone background. Each chapter is written in brown ink on the left page of the game's spellbook, with dark red titles; the preview cell stands on the right page, in the quest log frame, on a dark background; a ribbon marks the fold. On the pages, input fields and checkboxes are light hollows (the check is a dark red rune); elsewhere, buttons are bronze plates with a golden bevel that sink when clicked, and section titles are in an ancient script. A thin dark line from the quest log underlines each section title and tops "What it does". The What's new window is written in ink too, on the right page of the book. Names on the thank-you wall keep their class colour, darkened just enough to stay readable on the parchment (the priest's white turns dark grey). Nothing is written over the page ornaments.
  - **The class themes** carry MMORPG's grimoire into the material and colours of each healing class. The window takes the frame with carved corners and the tabs of the game's talents window (the open tab lights up with a golden glow). Their runes, in the sidebar, look carved, embossed or bathed in light; the open chapter wears a line or a glow. The painting the game shows behind the class's talents runs as a band across the header and down the sidebar, veiled so everything stays readable: the one of the healing specialization (the Restoration druid's waterfall, the Holy paladin's cathedral...), the Shadow one for Priest (Shadow). The class's golden crest shows faintly at the bottom of the page and sits at the corner of the preview cell, where it lights up as the window opens (with magic effects). In high contrast, no painting and no faint crest, and the class emblem gets its coloured ring back.
    - **Druid** (Emerald Dream): a bark and moss background, brambles at the corners of the preview cell, forest green wooden buttons with a bronze edge, a sidebar that darkens towards the bottom and carved runes.
    - **Priest** and **Priest (Shadow)** (Light and Shadow): mother-of-pearl buttons with a pale gold edge (violet pearl with a silver edge in Shadow), a stained glass background veiled in white gold (in mauve for Shadow), a stained glass edge around the preview cell, runes bathed in light, pale gold or mauve, and titles in the game's book font.
    - **Paladin** (Light Incarnate): hammered gold buttons with a steel edge, a dark hammered bronze background, set stones in the corners of the preview cell, embossed golden runes, a solid gold line on the open chapter, a golden gleam along the sidebar, and titles and chapter names in an upright, engraved-looking script.
    - **Shaman** (The Four Elements): a background of stone and wooden slabs with water showing in the joints, one tint per side of the preview cell (air, earth, water, fire), stone buttons with a water blue edge and engraved text, carved earth-coloured runes, a water blue line on the open chapter and section titles in a rough script.
    - **My class**: each character gets its own class's theme, and Modern for any other class. A priest gets Priest; Priest (Shadow) is picked from the list. The painting follows your talents: the one of the tree where you spent the most points (a Balance druid sees Balance's), and it changes as soon as you change talents.
  - **Christmas**: a Winter Veil night. The game's snowy fir forest behind the whole window, the silver metal frame of the game's own windows (logo, title and close button in the bar, without the portrait ring), a garland with red bows hanging under the bar, before the News button. You read on a dark blue night pane. A snowman with a scarf stands under the last chapter of the sidebar, another with a top hat at the foot of the preview cell column, under "What it does"; when the window is too short for them, they step aside and leave the room to the text. Snowflakes fall gently in the header. Nothing sits on the preview cell. Lyorune's small windows have the same forest and frame, and their text reads on the same night pane, under the garland.
- **Magic effects** (on by default): a healing light, gold and green, sweeps across the header; an animation surrounds the logo, in the healing classes' colours (druid, paladin, priest, shaman); small motes of light rise in the header; the rune of the open chapter lights up in the sidebar; and each time you change a setting, a healing burst passes over the preview cell while its health rises. The motes take the theme colour (frost in Modern, gold in Classic, ember in MMORPG, the class glow in a class theme); in Christmas, they are falling snowflakes. None of this ever touches the healing cells.
- **Logo animation** (with magic effects): pick one of three, all slow and soft, nothing flashing.
  - **Aurora** (default): one glow per healing class drifts around the logo and the colours blend; a gleam slides across the medallion every 10 seconds and small healing sparks rise from its edge.
  - **Seal**: a golden ring holds one gem per class; a trail of light runs from one gem to the next, which lights up and gives its colour to the halo behind the logo.
  - **Breath**: every 4 seconds, a healing wave leaves the edge of the logo and fades as it widens, each time in the next class's colour.
  - **None**: just the logo, the other magic effects stay.
- **Reduced motion**: windows open with a simple fade, runes and logo stay still, nothing moves in a loop, and the magic effects are turned off. Handy if motion bothers you.

The macros, element placement, bug report, error log, news and performance windows open next to the options window and never cover it. When there is not enough room, the options window slides aside; on a small screen, it fades out while the other window is open and comes back afterwards, on the same chapter. A window bigger than your screen is scaled down to fit. Only one of these windows is open at a time: opening one closes the previous one. Called again while it is already open, a window comes to the front without losing anything: your bug report answers stay.

## 9. Choosing what is shown

Every element of the cell has its switch, filed according to what it shows. Nothing is mandatory. You can, for example, only show the debuffs you can dispel.

- **Health and range**: each part opens on an example strip, cells that follow your settings (their bars glide when you change a setting, like your cells with "Animated bars"). Incoming heals (whose, overheal warning, their amount off at first, flash when the heal lands and fill while casting, pale with "All together"), your upcoming heals over time with the pending Prayer of Mending just below, absorb shields and heal absorb side by side, then the shield position and amount (off at first), low health red bar (the remaining health turns red below the threshold, so it is never mistaken for the red threat border), in combat only and never on pets (its threshold just below), healthy players faded (off by default, its threshold just below), and the two range hints below.
- **Look**: player name, health text, mana bar.
- **My heals**: your heals over time, the cell corners, your tracked spells, the global cooldown and the channel line, your cooldowns and the group's, your totems.
- **Debuffs**: dispelling, type picture and sound, icons and their seconds, important debuffs, crowd-controlled player, boss private auras.
- **Players**: role icon, DPS icon (sword, off at first), druid role from talents (on at first), class icon (off at first), raid marker, group leader, big defensives, icon in the middle of the cell (ready check, resurrection, out of sight, summon, very far away), summon and phase, time left and check mark on arrival, who resurrects whom, threat (glowing line, red border or both, and glow intensity), healers' low mana and drinking, tooltip.
- **Buffs and assignments**: your buffs on the cells, the missing buffs to cast, my players (healer assignments), buff assignments.

### Range (Health and range chapter)

**Footprints beyond 100 m** and **Eye when the player is out of sight**: two switches, Range part. The game does not give player positions in dungeons or raids (no arrow possible); these two hints work everywhere, even in combat.

### Your heals over time (My heals chapter)

At the top of the part, a picture of three cells shows your real spells: your heals (those put in a corner are no longer there), the spell you cannot cast again at the end, then other healers' heals edged in grey. It follows each setting; a click on a cell leads to its setting.

Lyorune adapts to your class (priest, druid, paladin or shaman): it tracks your heals over time and shields (priest: Power Word: Shield and Divine Aegis; paladin: Light's Vigil and Oath of Light, with its protection blessings), plus the spells in your list. With the shield amount on, the icon of your shield also tells what it has left when the game lets it be read; otherwise it keeps its countdown and the cell's number tells what is left.

- **Number of my heals shown**: from 1 to 6 per cell (4 at first). In the Debuffs chapter, **Debuffs shown** (Icons part) does the same for debuffs: from 2 to 5 (2 at first). The ones you can dispel always come first, the most important first: **Debuffs to dispel** (Icons part) shows 1 to 3 of them (2 at first), and the row grows to match. A change made in combat applies when the fight ends.
- **Display**: icons or thin bars, each drawn in its thumbnail. On icons, four settings combine as you like (greyed out with thin bars, where they change nothing):
  - **Draining circle**: a shade turns as time passes;
  - **Countdown in seconds** (on at first): the remaining seconds, drawn by the game, sized to the icon (they never spill onto the next one);
  - **Icon fades at the end**: near the end of the heal the icon fades. Time to recast;
  - **Number of charges**: a small number when the heal has several.
- **Cell corners**: a cell in the middle, one menu at each corner, in the corner's colour: place one of your spells in each corner. It becomes a small coloured square (green, blue, yellow, pink) that drains over time, and leaves the icon row. At a glance you see who lacks your Renew or Rejuvenation. Each class keeps its own corners: your druid and your priest never mix. The chosen corners also show on the preview cell and in test mode.
- **My spells to track** (under the corners): add one of your spells, it shows with your heals over time and is offered for the corners. Power Infusion (priest) and Innervate (druid) are already tracked: you see who has them.
- **Spell I cannot cast again** (priest and paladin, on at first): after a Power Word: Shield, yours or another priest's, Weakened Soul prevents a new shield on that player. For the paladin, Forbearance (after Divine Shield, Divine Protection or Blessing of Protection) prevents all three. Its grey, darkened icon takes the last place in the row of your heals (with 4 heals set: 3 heals, then it), and leaves the debuff row. It works in combat, with its seconds left ("Its seconds left", right beside it).
- **Other healers' heals** (off at first): Renew, Rejuvenation, Regrowth, Wild Growth, Riptide or Prayer of Mending cast by another healer show too, even in combat. Their grey-bordered icon takes the last place in the row of your heals, after yours (with 4 heals set: 3 of yours, then one of theirs). "Places for their heals" gives them up to 3. Not to be confused with "Whose incoming heals" (Health and range chapter), which shows on the health bar the heal another healer is casting: here, it is their heals over time already in place.
- **Casting** and **Cooldowns and totems** each open on a picture of small group frames, with what Lyorune adds under them, drawn as in game: the bar or the ring, the channel line on a frame, your real spells with a cooldown (grey with their seconds, or sharp when ready), the totems, then the group cooldowns. An unticked row stays pale to show what it would add; hover a row or a frame: a click leads to its setting.
- **Global cooldown and casting** (Casting part, off at first): a thin bar under the frames, or a ring around the cursor, your choice, each drawn in its thumbnail. White during the global cooldown, accent colour during your cast. You see at a glance when the next heal can go, even in combat.
- **My cooldowns** (Cooldowns and totems part, on at first): a row of icons under your frames, under the missing buffs strip when it is there. It holds your bound spells whose cooldown is longer than the global cooldown (Prayer of Mending, Swiftmend, Riptide...), and your big spells even when cast from a bar (Penance, Innervate, Nature's Swiftness, Lay on Hands, Mana Tide Totem...). The game draws the sweep and the seconds itself, in the middle of combat too; the icon is grey while the spell is cooling down, sharp as soon as it is ready. Hover an icon: its binding, and whether it is ready. **Icons shown** (as thumbnails): "All my spells" (you also see what is ready) or "Cooling down only" (the row only shows up when a spell is cooling down). A spell you do not want there: type its name in **Cooldowns not to show**. Out of combat, a cell's "My clicks" tooltip writes a spell that is cooling down in red, with its seconds.
- **My totems** (same part, off at first, for the shaman): a row under your cooldowns, one slot per element (Fire, Earth, Water, Air). The totem down shows its picture and its time running, even in combat; an empty slot stays pale, and when nothing is down the row disappears. Hover an icon: the totem and its element.
- **Group cooldowns** (same part, off at first): under your cooldowns, one line per big spell of your allies: combat resurrection (Rebirth), mana (Innervate, Power Infusion, Mana Tide Totem), protections cast on someone else (Lay on Hands, Blessings of Protection and Sacrifice, Fear Ward, Divine Intervention), big group heal (Tranquility). On each line, everyone's name in their class colour: sharp when their spell is ready, pale with its seconds otherwise (written by the game). Hover a name: the spell and how long until it is ready. **Only players who have Lyorune show up**: the game hides spells cast by others from addons. During a boss fight or a PvP match, the game blocks messages between addons: the line keeps the last known state (the title says "before the boss") and updates at the end. A spell you do not want to see: same list, **Cooldowns not to show**. Your own spells reach the others with "Share my cooldowns" (same part, just below; see part 12).
- **Channel line** (Casting part, on at first): when you channel a heal on a player (the priest's Penance), a line in the accent colour empties at the top of their cell as the channel goes. You see who gets it and when it ends, even in combat. It follows the click or hover key that cast the spell; never for a heal without a target (Tranquility), nor on an enemy.

Everything works in combat. The game hides aura names there, but Lyorune recognises your heals by their number, or by the spell you just cast. A heal it cannot recognise stays in the icon row, never in the wrong corner.

### My players: healer assignments (Buffs and assignments chapter)

In a raid, each healer often looks after a few groups or a tank. "My players" part (Assignments tab). It opens on three raid groups drawn like your cells: your players wear the gold line, the others fade if you choose so, your own cell stays sharp; "Nothing chosen: no marker" until you have chosen something. With "Follow the leader's assignment", the line the chat shows when one arrives is drawn below (the real one, if you received one). Hover the picture: its setting shows, a click takes you there.

- **My raid groups**: click the numbers (1 to 8). They only count in a raid.
- **My chosen players**: a tank, a player to watch. Type their name then Enter, or hover their cell and type `/lyorune mine` (a 2nd time to remove them). In a group of five, only these players count.
- **Gold line on my players** (on by default): a gold line on the left edge of their cell. Nothing shows until you have chosen something.
- **Fade the others a little** (off by default): the players you do not look after become a little more transparent. Your own cell stays sharp, and range keeps fading those who are far away.

Everything works without any message, even if you are the only one with Lyorune. For the leader to assign everyone at once, see "Leader's assignments" in chapter 12.

### Buffs (Buffs and assignments chapter)

The "My buffs" tab opens on four cells drawn like yours, with your class's buffs: a player missing your buff (grey with a red edge), a player who has it (nothing), your single-target buff on its bearer (the real bearer you chose: the tank, you or the named player) and a player in combat. The "Buffs to cast" part shows your group with its missing buffs, then the strip under the frames (or the small window, depending on the placement chosen in thumbnails), worked out as for real: the "Whole group" line from "Group spell from", one more player with "Offer again below", the player out of range last. Next to it, your real next buff key, and what it does in combat. A setting with no effect for your class stays greyed out ("Group spell from" without a group version, "Paladin agreement" if you are not a paladin). Hover a cell of the picture: its setting shows, a click takes you there.

- **Missing buffs to cast** (priest, paladin, shaman, druid, mage): out of combat, every buff a player is missing is offered to you, one by one: a player without Fortitude or Divine Spirit has two. One click casts the buff on them, without targeting them; right-click casts the group version. When three players lack the buff, a single "Whole raid" entry ("Whole group" in a party of 5) casts the group version directly, which reaches the whole raid on WoW Forever (this number can be set: "Group spell from (players without the buff)"). A player out of range is faded and moved to the end of the list. Pets are never offered (the group version covers them). Your own buffs come first. A buff cast by another player is never replaced before it ends; a single-target buff about to end (Thorns...) is offered again on whoever wears it. If the game refuses the buff on a player (stronger buff already there, camp benefit, too far, out of sight), Lyorune moves on to the next one and offers it again later. A low-level player gets a rank they can hold. Nothing is offered while you are dead. Everything hides in combat and comes back afterwards, and disappears once all is cast. A key can also cast the first one: pick it in the game key bindings (see "Game key bindings" below). This setting has its own switch, separate from the row of your buffs on the cell ("My buffs on the cell").
- **My buffs on the cell** (on by default): at the bottom left of each cell, only your buffs **to cast again** on this player, one small **grey icon with a red edge** each: missing, lost (ended, dispelled, player dead) or ending soon (under "Offer again below"). **A buff that is up is not shown**: the cell stays clean, nothing to do. All your buffs at once (a priest has up to four), and the same row everywhere: out of combat, in combat, in dungeons and in battlegrounds. Your single-target buff (Earth Shield, Fear Ward...) shows on its holder. The row never goes past the edge of the cell. It can be moved and resized in "Place the cell elements" ("My buffs" element).
- **In combat** and **In battlegrounds** (two switches under "My buffs on the cell", on by default): in combat, the game hides buffs from addons: Lyorune keeps what it read just before combat and remembers your successful casts. A buff comes back in grey when it goes under the threshold, or if the player dies; one you cast again in combat disappears at once. Only limit: a buff dispelled mid-fight shows after combat. Turned off, nothing appears on the cells in combat (or in combat during a match); out of combat, buffs to cast again are always shown. "In combat" also covers a boss. On a player none of your buffs concern (buff unticked, group you do not buff, no blessing planned for them), nothing appears. A click on the cell (or the hover key) casts it again, even in combat. If the group changes mid-fight, the icons clear until the end of combat, until Lyorune knows again who is who. **The key in combat** ("In combat, the key recasts my single-target buff"): in combat, the "Cast the next missing buff" key recasts your single-target buff (Earth Shield, Fear Ward...) on its holder. It is set up just before combat, by the player's name: if the raid is reorganised, it never goes to anyone else.
- **Missing buffs placement**: **With the frames** (the default), they stick under your last group, lined up with the first column, with the size, scale, theme, texture and corners of your cells. A single thin strip, the same for every cell shape, exactly as wide as a cell, following your size and scale changes: the buff icon on the left, then the player on the first line ("You", a name or "Group 3", in class colour) and, below, "+2 others" if more are left after it, otherwise the short spell name in grey ("Fortitude"). Cell too narrow for the text (Square): the icon alone, with "+2" in its corner, the player and spell in the tooltip. Its height follows the text size. The full spell name is in the tooltip. The strip shows the next buff to cast, the same one the key casts: click, it moves on to the next one, until everything is cast. Frames too low on the screen: they go above. Move your frames, they follow. A buff you have just cast is not offered again for a few seconds, while the game applies it: pressing the key twice does not cast it again on the same player. Options open on the Buffs and assignments chapter and nothing to cast: an example cell shows where they will appear (it casts nothing). **Anywhere**: a small window you drag by its title, showing up to ten (its position is kept for each character); its cross closes it until the end of the next fight.
- **Each class's buffs**: priest, Fortitude, Divine Spirit (only for players who use mana), Shadow Protection, Inner Fire on you, and your racial spells (Touch of Weakness, Shadowguard), only if your character has them; paladin, one blessing from you per player (at first: Kings for the tank and the hunter, Wisdom for players who use mana, Might for the others; change it in the "Blessing per player" grid, below) Righteous Fury and your aura on you (Devotion, Concentration...: the last one you cast; another paladin's does not count); shaman, Water or Lightning Shield on you and your weapon enchantment (the last one you cast); druid, Mark of the Wild, and Omen of Clarity on you if it can be cast on this client (a passive spell is never offered); mage, Arcane Intellect (players who use mana).
- **My watched buffs** (at the bottom of "Buffs to cast"): one line per buff of your class, with two boxes. The group version (Prayer of Fortitude, Prayer of Spirit, Gift of the Wild...) has its own line, just below, marked "(group)". Both are ticked separately: both ticked, the panel picks one from the number of players without the buff; only the single version, it offers the buff player by player, without spending a reagent; only the group version, it offers a "Whole raid" line as soon as one player lacks the buff; neither, the buff is not watched. Without the group version's reagent (Sacred Candle...), the panel offers the single version, so you always have something to cast. "PvE" counts in dungeons, raids and the world; "PvP" in battlegrounds. At first everything is ticked: untick what you do not need. A spell not learned yet is greyed out, but you can already set it. Each icon is the one from your spellbook, given by the game. In battlegrounds and during a boss, the game hides buffs from addons, even out of combat. Lyorune keeps going anyway: a buff the game leaves readable is still read; the others, Lyorune noted just before the match started, and it remembers every buff you cast (click on a cell, on the missing buffs, macro or target) for its duration. A player who dies loses their buffs: at the graveyard, they are offered to you again. Buffs cast by another player during the match stay unknown: a buff Lyorune knows nothing about is offered to you, better once too often than never. A message reminds you at the start of the match, and so does the missing buffs tooltip. Even when the game refuses any reading, or hides a player's name (then shown by their group), the player is still offered, in combat or not. `/lyorune buffs` tells you, buff by buff, whether it is readable here and the duration Lyorune knows, then how many players are in the panel and why the others are not (dead, in combat, hidden frame, reading refused).
- **Offer again below (seconds)**: a buff ending in fewer seconds than this number is offered as if it were missing (grey on the cell, and under your frames), handy before a boss. At first: 75 seconds before it ends, from 0 to 15 minutes in 15-second steps (an old setting in minutes is converted). Never before the last quarter of a short buff: a 5-minute blessing waits for its last 75 seconds, so no mana is wasted. At 0, only when it is missing. A buff with no end is never offered again. In dungeons, the game sometimes hides when a buff ends: Lyorune then remembers the buffs you cast and how long they last, and still offers them in time; a buff cast by someone else still counts as up (`/lyorune buffs` tells how many players are in that case).
- **Buffs meant for a single person** (shaman: Earth Shield; druid: Thorns; priest: Fear Ward, offered once its cooldown is over; paladin: Oath of Light): as long as yours is on nobody, the missing buffs panel offers a line for its bearer, out of combat. **Choose the bearer of each buff in "My watched buffs"**, on the "On:" line just below the buff: **Tank** (at first), **Me**, or **A player** (type their name then Enter, or target them and click "My target"). A chosen player who is not in the group: the buff goes to the tank; with no tank, to you. Shortcut: hover a cell and type `/lyorune bearer` (or `/lyorune bearer Name`) to give all your single-person buffs to that player; the same command on the same player brings you back to the tank. If your buff is already on someone, Lyorune asks nothing.
- **Groups I buff** (Buff assignment part, at the top): in a raid, missing buffs are only offered for the groups that are lit (all of them at first). Handy when two paladins share the raid: one keeps groups 1 to 4, the other 5 to 8. Buffs whose group version reaches the whole raid (Prayer of Fortitude, Prayer of Spirit, Gift of the Wild, Arcane Brilliance...) are not concerned: a single spell is enough for everyone, they are offered to you for the whole raid. "Like my healing" copies in one click the groups you heal (My players part). Your own buffs are always offered to you. If the leader sends you a buff assignment with groups, it chooses for you while it lasts.
- **Blessing per player** (paladin): one line per kind of player, tanks, healers, then each class. Click a line's button to move to the next blessing (right-click: the previous one), down to "None". "(default)" shows Lyorune's choice. **Several paladins**: a blessing already given by another paladin is never cast again, even if they do not have Lyorune; Lyorune offers you the next one of the line (never Wisdom to a player without mana). With "Paladin agreement" (same chapter, Buff assignments part), paladins who have Lyorune also announce their choices to each other before the fight, so they do not step on each other even before the first cast.

### Lists

Each list sits in its own chapter: "My spells to track" in My heals (under the corners), "Ignore" (debuffs never to show) in Debuffs, Icons part, and "Highlight" (debuffs to always show, large, with glow and sound) in Debuffs, Important part. Type the exact name or the spell number, then Enter; or, with the field active, Shift-click a spell (chat, spellbook, tooltip): it goes into the list with its number. Click a name to remove it.

**Always shown** (Debuffs chapter, Icons part): debuffs that matter to a healer, even if they cannot be dispelled, shown in all three modes (in "All", among the others if the number of debuffs is set below 3), in combat too, without sound or glow. At first, for every class: Weakened Soul (no new Power Word: Shield) and Forbearance (no new bubble). The "Choose among..." button opens a drop-down list: check those to show, it stays open so you can check several. It also offers the debuffs already seen on your group. Type a name or a number in the field next to it to filter the list; Enter, or Shift-click on a spell, adds one never seen. Names are those of your game, in English or in French: your choices stay the same if you change language.

In combat, the game hides debuff names: Lyorune only recognizes them by their number. In "Highlight", a grey name is not recognized yet (hover over it): it will be the first time it is seen out of combat, or right away if you type its number or Shift-click the spell. A normal name works in combat too.

### In dungeons and raids

- **Boss private auras** (Debuffs chapter): some boss debuffs are hidden from addons. The game still agrees to draw them itself on the frame: choose their size and position (centre, top, bottom, left or right) further down the same part. Two at most per player.
- **Heal absorb** (Health and range chapter, Shields part): the dark red band at the end of the health shows what a debuff "eats". Your heals fill it first. The amount comes from the game and stays accurate in combat.
- **Dispel** and **Debuff icons** (Debuffs chapter) each open on a picture: four cells, one per type (magic, curse, poison, disease), with the frame, the type image and the sound's speaker for the ones your class dispels, "you don't dispel it" for the others; then a cell and the list of what the player wears, the debuffs your settings show in clear, sorted as on your real cells, with the game's tooltip above as you will see it. "Debuffs shown", "Icon info" and "Icons with a tooltip" are picked as thumbnails. **Sound if I can dispel** comes with the coloured frame: without it, it is greyed out. Hover a picture: a click leads to its setting.
- **Important** and **Boss private auras** (Debuffs chapter, "Important and boss auras" tab) open on a picture too: a cell with the boss debuff shown large on its left edge and the pulsing gold outline (with "All" and "Useful", it is in the row too, as on your cells), a stunned cell with the control icon in the centre and its red edge; then two private auras at the position and size you set. The position is picked as thumbnails; the four boxes (Important shown large, Glowing outline, Player under control, Sound for my list) come before the "Highlight" list.
- **Shown frames** and **Sorting** (Layout chapter) open on a picture too. The first shows your screen in a party: the "Group" frame with pets facing their owner, at the size you set, then only the frames you ticked ("Tanks", "Pinned" with your real pinned players, "Target" and its cells), and "In combat" in a corner if the frames only show in combat. The second sorts three groups, one of them empty, like your frames: by group, by role or as a grid, in columns or rows, with the group background, labels and order you chose. Hover a frame of the picture: its setting is named, a click takes you there. "Show the frames", "Pets", "Player sorting" and "Group direction" are picked as thumbnails.
- **The Players chapter** opens on pictures too, one per part. On the cell: the tank leading the group, marked with a star and under a big defensive, a druid in cat form (healer or DPS depending on "Druid role from talents") and a DPS, with or without the sword. Icon in the centre: a dead player receiving a resurrection (the time to accept it, and in green the name of the healer raising them with "Show who resurrects whom"), a summon offered, the green tick of a player who got up. Threat: the three levels, yellow, orange and red, as a line or a border. Healers' mana: a healer at 18 % mana, with the drink under the chosen threshold, and a healer drinking. On hover: your character's tooltip with your real bindings, and the cell that receives the game's ping. Hover a cell of the picture: its setting is named, a click takes you there. "Show threat" and "Healers' low mana" are picked as thumbnails.
- **Seconds left** (Debuffs chapter, Icons part, on at first): on debuff icons, the crowd-control icon and the big icon of important debuffs, the seconds left, drawn by the game, even in combat. You see whether to dispel right away or wait for the end.
- **Icon info** (Debuffs chapter, Icons part, "Always" at first): hover a debuff icon on a cell: the game's small tooltip tells what the aura does and its time left, even in combat. On the dispel type picture, it names the debuff to dispel. Clicks and your hover keys always go to the cell: your click-casting works on an icon too. "Out of combat" turns it off during fights, "No" keeps the icons silent. Out of combat, after hovering an icon, the cell tooltip (your clicks) comes back when you leave the cell and enter it again. The big icon of important debuffs (boss, your list) has it too, on its picture only: a boss debuff can be read even when it has no small icon. The icons of test mode and of the preview cell show a sample one, to try the setting. `/lyorune diag` tells whether the game accepts these tooltips; if it refused them, the icons would stay silent, never getting in the way of your clicks.
- **Icons with a tooltip** (just below, "Debuffs only" at first): "Debuffs only" gives the tooltip to debuffs, crowd control, the spell you cannot cast again yet (Weakened Soul, Forbearance), the big icon and the dispel type picture; your heals over time, big defensives, drink, your buffs and corner squares stay silent. "All" gives it to every icon on the cell. Greyed out when "Icon info" is "No".
- **Dispel type icon** (Debuffs chapter, Dispelling part, on at first): on top of the colour, the picture of the type of the debuff you can dispel (magic drop, curse skull, poison vial...), drawn by the game on the left of the cell, just right of the big icon's place (in Bar and Strip: after the role icon, the name starts after it), even in combat. Its place and size are set in "Place the cell elements..." ("Dispel type" element). With "Coloured frame when I can dispel", the edge of each debuff icon also takes the colour of its type: two different types show together.
- **Debuffs shown** (Debuffs chapter, Icons part): three choices. "All": everything the player has. "Useful": those the game shows on its own raid frames, and nothing longer than 5 minutes (Deserter, Exhaustion, holidays); a longer boss debuff stays in the large icon. "Those I dispel": only what you can remove. In all three cases, a debuff from your "Highlight" and "Always shown" lists comes first (in "All", those from "Always shown" when the number of debuffs is set to 3 or more, otherwise among the others) in the row, even if it is also in "Ignore".
- **Crowd-controlled player** (Debuffs chapter, Important part): a stunned, feared, polymorphed or sleeping player shows the icon of the crowd control in the centre of their cell, with a red edge. The game itself recognises crowd control: it works in the middle of combat.

- **Players' big defensives** (Players chapter, On the cell part): Shield Wall, Last Stand, Divine Shield, Divine Protection, Blessings of Protection and Sacrifice, Evasion, Barkskin, Ice Block, Deterrence and Stoneform show their icon, with a blue edge, on the cell of the player who has them, whoever cast them. Two at most, on the right edge of the cell (just before the health number in Bar and Strip). You know at once who is taking hits safely and who needs your heals. If you cast one of these spells yourself (Blessing of Protection), it leaves the row of your heals so it is not shown twice.

- **Glow and sound** (Debuffs chapter, Important part): a debuff from your "Highlight" list, or a boss debuff, surrounds the frame with a golden outline (those from your list also take the first place in the debuff row). The sound, to turn on further down the same part, plays for those in your list.
  Good to know: in combat the game often hides boss debuff names. Lyorune then cannot tell which one is applied: the outline still works (the game itself decides whether it is a boss debuff), the sound does not.

## 10. Announcements and your mana signals

**Alerts** chapter: Lyorune can announce that your mana is low, that it is back, and that you are resurrecting a player. Each announcement is turned on separately and its wording is yours. Write `{mana}` for your mana percentage and `{nom}` for the resurrected player. The thresholds are set with "Low mana threshold" and "Mana back up threshold" (always at least 10 points above the first). The channel ("Say" or "Party or raid") is chosen with thumbnails. Each part opens on a picture: your screen with the announcement in blue at the top and the chat, one line per ticked announcement, with your real texts ("Test" sends the announcement and lights its line for a moment, even unticked); the curve of your mana during a fight, with its two thresholds and what goes off at each (announcement, sound, or nothing); a small screen at 12% mana with the chosen edge, and your frame with the five-second line emptying (still under "Reduced motion"). For a class without mana (warrior, rogue), the mana alerts are greyed: only the resurrection one is useful.

Good to know: outside dungeons and raids, the game does not let an addon write in /say on its own. The announcement then goes to the party channel.

**My low mana edge** (Alerts chapter, My mana signals part, with thumbnails): without announcing anything, a soft blue edge lights up around the screen when your mana drops below the chosen threshold (20% at first), clearer and clearer as it goes down. The game works it out itself: it works in combat, even when mana is hidden. It covers no window and gets in the way of no click.

**Five-second rule on my frame** (My mana signals part, on at first): after a spell that costs mana, the game stops your regeneration for 5 seconds. A thin line, just above the mana bar of your own frame, empties during that time: once it is gone, your mana comes back again. Waiting for it to end before the next heal, when the group allows it, makes your mana last. A wand or an item does not restart it.

**Sound when my mana is low** (same part, off at first): an alert sound when your mana drops below the "Low mana threshold (%)", even when the announcement is off.

## 11. Profiles and sharing

**Profiles and sharing** chapter (the active profile also shows on the Home page, with the "Change profile" button), in two tabs: **My profiles** (your profiles, automatic profiles and ready-made profiles) and **Share** (between players, giving and receiving a configuration, reset):

- **My profiles**: set the look the way you like it, type a name (for example "Dungeon") and click "Save as". A profile keeps size, shape, colours, indicators and your heals over time (element placement belongs to each character). It never touches your clicks, macros, lists or announcements. Each profile has its thumbnail: its cells, in the shape and size saved in the profile (ten cells for a profile chosen for a raid, eight for a battleground), its name, and below its shape and size, or "in use" for the active profile. A click on a thumbnail picks it (gold edge); "Load "its name"" applies it (off for the profile already in use), "Delete" removes it (two clicks). "Copy..." opens a small window to copy only part of a profile to another one: choose "From" and "To", tick Layout, Look, Health and range, My heals, Debuffs, Players, Buffs and assignments or Alerts (the settings of the chapter with the same name), then "Copy". The rest of the target profile does not move. What you change while a profile is current belongs to it: Lyorune saves it by itself before switching profile and at logout. **Each character has its own current profile**: the list of profiles is shared by all your characters, but each one gets its own back at login, and what you change on one only writes into the profile that character uses. At its first login, a character without a profile gets one named after it, copied from your current settings (a chat message says so; nothing if automatic profiles pick one, nor beyond 18 profiles). Up to 20 profiles.
- **Automatic profiles**: turn on the title box ("Switch profile automatically"), then fill in the small table. Above it, an evening in four steps (solo, 5-player dungeon, 25-player raid, battleground) shows under each one the profile your rules give: click a step, and the line below says what Lyorune will write when you get there (the profile applied, or "Nothing changes"). In the table, the column of your current specialization is underlined. One row per situation (solo or 5, raid of 10, 25, 40, battleground) and one column per specialization: click a cell to move to the next profile, right-click to go back. "-" means "keep the current settings". In the 2nd specialization column, "as 1" uses the 1st one's choice. In a battleground, "by size" applies the profile set for the group size. The switch happens without /reload, as soon as the group changes size, you enter (or leave) a battleground, or you change specialization; in combat, it waits for the end of the fight. A chat message tells you which profile was applied.
- **Ready-made profiles**: Dungeon, Raid, Compact, Large and readable, each shown by a real cell at the size it gives in your shape, with its size and spacing below. One click on a cell makes your cells bigger or smaller while keeping their shape (Bar, Tile, Square or Strip): icons and the name stay arranged as in the original shape. The last one chosen has a gold ring and is named under the cells ("Applied: Raid."). Only size, text, mana bar, spacing and large-raid shrinking change: your health text, heals, sorting and clicks stay. "Undo" restores the sizes from before.
- **Give and receive a configuration**, side by side: on the left, "Give mine"; a click in the code box selects all of it (it is longer than the box), Ctrl+C copies it; send it to a friend, who pastes it on the right, in "Receive", then "Import". The code holds the look (element placements included), clicks and lists, but never your macros nor the sentences of your announcements (mana, resurrection): nobody can make you say anything in chat.
- **Direct sending**: type the name of a player who has Lyorune. They receive a request and choose whether to accept. A request only comes from a member of your group, your guild or your friends list, at most once a minute. The window shows the sender's name and realm, and the "Import" button only becomes active after two seconds.
- **Undo import** (next to the "Import" button, in Receive): you don't like a pasted code or a received configuration? This button (or `/lyorune undo`) restores your settings from before the last import: look, clicks, keys and lists. Lyorune keeps this backup even after a /reload, until the next import.
- **Reset**, at the bottom of the chapter, two buttons side by side:
  - **Restore the suggested clicks for my class**: two clicks, and the clicks and keys of your specialization become the ones suggested for your class again. Changed your mind? "Undo my changes" gives them back.
  - **Reset everything**: two clicks to go back to the default settings. Your saved profiles and the frames' position are kept. For a single chapter, use "Reset this page", next to that chapter's name, instead.

## 12. Between players who have Lyorune

Lyorune talks invisibly with the other players of the group who use it. The main switch is in the Profiles and sharing chapter, "Between players" part; each feature is set next to what it shows:

- **Sync between players**: the main switch. Turned off, nothing is sent and nothing is read; the settings that depend on it, in every chapter, are greyed out. During a boss fight or a PvP match, the game blocks messages between addons: who resurrects whom and assignments go quiet, group cooldowns keep their last state until the end. In a PvP match, a cell's tooltip says so in one line ("PvP match: the game hides buffs and blocks messages between addons"). WoW Forever has no PvP arena: Lyorune offers nothing for it.
- **Who resurrects whom** ("Show who resurrects whom", Players chapter, Centre icon part): when a healer starts a resurrection, their name shows in green instead of "Dead" on the player's cell, for everyone who has Lyorune. You see at a glance who is already taken care of: two healers no longer resurrect the same player while another one waits. The name stays during the cast, then for a minute while the player decides to accept. During a boss fight, the game blocks these messages: only the game's resurrection icon remains.
- **Leader's assignments**: the group leader or an assistant opens "Assign the healers..." (Buffs and assignments chapter, My players part, or `/lyorune assign`). One line per healer of the group (in green: those who have Lyorune), one column per raid group and per tank: they tick, then "Send to the group". For each healer who has Lyorune, their share replaces their own choice: their marks change right away, a line in the chat says so, and when hovering a cell (out of combat) the planned healer shows. It stays valid until the next sending, until "Clear for everyone", or until you leave the group (your choice then comes back), even after a /reload. Send it **before the fight**: during a boss fight or a PvP match, the game blocks these messages and Lyorune refuses to send with a message. Once received, it needs no more messages: it holds for the whole fight. A healer who leaves the group disappears from the assignments: their players no longer have a planned healer, and whoever sent them is told so they can send new ones. A healer who joins with Lyorune gets them automatically. To ignore them: untick "Follow the leader's assignment" (same part).
- **Buff assignments**: the same way, the leader or an assistant opens "Assign buffs..." (Buffs and assignments chapter, Buff assignments part, button of the healers window, or `/lyorune assign buffs`). One line per player who gives group buffs (priest, druid, mage, paladin), one column per raid group, and for each paladin the blessing they give first (click: the next one). For everyone, their groups and their blessing follow right away, with a line in the chat. Same rules as the healer assignments: before the fight, valid until the next sending, and the same "Follow the leader's assignment" box to ignore them.
- **Paladin agreement** (Buffs and assignments chapter, Buff assignments part): each paladin who has Lyorune announces to the others their blessing for each kind of player. If two want the same one, the one set by the leader comes first, then the one chosen in the grid, then the default choice; on a tie, the first name in alphabetical order keeps it, the other moves to the next one. Announced before the fight, then valid with no message at all. `/lyorune buffs` tells what everyone announced.
- **Share my cooldowns** (My heals chapter, Cooldowns and totems part, off at first: your choice to turn it on): your big spells (Rebirth, Innervate, Lay on Hands, Mana Tide Totem...) are announced to the group when you cast them and when they are ready, plus a full state when you join a group. Your allies who follow the "Group cooldowns" see them without asking you anything. No regular message, none during a boss fight (the game blocks them: your state goes out at the end).
- **Who has Lyorune**: below the main switch, your group drawn: you and four players, a circle in the class colour, the Lyorune rune for those who have it, and their version (in gold: newer than yours; "without Lyorune" otherwise). Alone, a fake group serves as an example. Below, what the sync carries, greyed when it is off, and the new version notice as it is written in chat. For the whole raid: `/lyorune group`.
- **Configurations** ("Accept configurations"): you only get the ones you accept (see "Direct sending" above). The window that would open is drawn below, with "Decline" and "Import" still off; box unticked, it is pale: no window opens.
- **New version** ("Notify of a newer version"): Lyorune tells you once if a newer version exists, with the address of its official page, where every new feature is described. After updating, the news window also details them in game.

Nothing is ever applied without your consent, except the leader's assignments if "Follow the leader's assignment" stays ticked: they only change your marks. A player who sends too many messages is ignored for a while.

A new version is only reported when two different players announce it. Download Lyorune only from its official page: [github.com/BellaHealFr/Lyorune](https://github.com/BellaHealFr/Lyorune/releases/latest). Another site, or a player sending you a file, is not a safe source.

## 13. The minimap button

A small round button in Lyorune's colours sits on the edge of the minimap.

- **Left click**: open or close the options.
- **Right click**: start or close test mode.
- **Shift + left click**: read what's new again.
- **Drag**: move it around the minimap.

Do not want it? Turn off "Minimap button" (General and help chapter, Language and minimap part: the minimap is drawn there, the button in its place, next to the language picked on three thumbnails). The `/lyorune` command always opens the options.

## 14. The runic inscription

At the bottom of the options window, under a thin line, a line of runes writes itself as the window opens, one rune after another, then a glow runs along it from time to time, from left to right. Hover it: a wave of light spreads from the centre, then the translation appears. Its colours follow the window theme: frost blue, soft gold, embers with a few sparks, the class colours in a class theme, or snow white in Christmas, where the glow becomes a red, gold and green garland. It is the sentence Muradin reads on Frostmourne's dais in Warcraft III: "Whomsoever takes up this blade shall wield power eternal."

It is there for the pleasure of the eyes only. To remove it, turn off "Runic inscription at the bottom of this window" (General and help chapter, Lyorune windows part).

## 15. Friends of Lyorune

The last chapter of the options window, at the bottom of the left sidebar. You will find:

- **Lyorune in numbers**: the number of updates, downloads (GitHub and CurseForge) and Discord members. An addon has no internet access: these numbers are those of the day your version was published, and the date is written below. The Discord link can be copied with Ctrl+C.
- **Healers' channel**: two boxes, "French channel" and "English channel", off at first. Checked, Lyorune joins the game channel "LyoruneFR" or "LyoruneEN", open to everyone whatever the language of your game: take French, English or both. It is a place for healers to talk with each other: how they play, their specialisations and talents, their tips, their struggles as well as their successes, and Lyorune of course. Beginner or veteran, everyone learns from the others. The game keeps the Alliance and the Horde apart: you meet the healers of your own faction there. You write in it with its number, as in any channel (the page gives it, for example `/6 Hello`). Lyorune never writes there for you; someone bothering you is handled with the game's tools (right-click their name: Ignore or Report). Unchecked, Lyorune leaves the channel; if you leave it yourself (`/leave`), the box gets unchecked. If a stranger has locked the channel, Lyorune moves to "LyoruneEN2", then "LyoruneEN3".
- **Your notebook**: your successful heals, resurrections and buffs, for each character, wherever they come from (cells, bars, macros, keys). Dispels do not count. The notebook stays on your computer: nothing is sent. Two columns: "In total" and "Today", since you logged in (kept after a /reload). "Summary when leaving a dungeon" (on by default) writes a chat line when you leave a dungeon or a raid: its name, how long you stayed, your numbers inside, then today's (nothing if you leave dead, to run back after a wipe). In the news, versions released since you last read them wear a golden rune "New for you". "Keep my notebook" stops it (your numbers are kept); "Reset my notebook" asks for a second click.
- **A word from the author**, and the **thank you wall**: players who help Lyorune grow (their name in their class colour, with how they play), by suggesting improvements, by reporting bugs regularly to make it as polished as possible, or by telling others about it. Is that you? Say so on Discord or GitHub: a name only appears with its player's consent.

## 16. A problem?

Type `/lyorune bug` (or "Report a bug", General and help chapter, Help part). Answer the three questions, click "Select all", copy with Ctrl+C, then paste the report into the [English bug form](https://github.com/BellaHealFr/Lyorune/issues/new?template=bug_en.yml). Your character's name, your realm and your group members' names are replaced with "(joueur)" and "(royaume)": the report is public. For a display problem, attach a screenshot. The step by step guide is in [SIGNALER_UN_BUG.md](SIGNALER_UN_BUG.md#reporting-a-bug-english).

Lyorune does not bother you with its errors: at most one discreet message per session, which you can turn off with "Warn of an error" (General and help chapter, Help part, where this message is drawn). The "Error log" (same part, or `/lyorune erreurs`) is copied the same way; "Clear the log" asks for a second click.

### The game slows down in a big raid?

Lyorune only works when a player changes (health, heals, debuffs). Only the range is checked twice per second. On a modest computer or in a 40 player raid, turn on **Performance mode** (General and help chapter, Performance part): the range is then checked once per second, and heal and debuff icons are grouped (a tenth of a second late at most). Nothing disappears from your frames. A two-second timeline shows the difference: range in green, icon updates in gold. This setting can be kept in a raid profile.

To be sure, click **Measure performance** (further down the same part) or type `/lyorune measure`, out of combat. Lyorune runs its frames on a fake group of 5, 25 and 40 players and shows:
- the time it would take each second in a busy fight, for each group size;
- its memory, next to that of the other healing or interface addons loaded;
- their real time, if the game's profiler is on.

Attach this result to your report if the game slows down with Lyorune.

## Commands

This list is also in game: General and help chapter, "Commands".

| Command | Effect |
|---|---|
| `/lyorune` | Open the options |
| `/lyorune test` | Test mode |
| `/lyorune test 5` | Test mode with 5 players (or 10, 25, 40) |
| `/lyorune tuto` | In-game tour |
| `/lyorune assistant` | Setup assistant (three questions) |
| `/lyorune verrou` | Lock or unlock the position |
| `/lyorune reset` | Move the frames back to the centre |
| `/lyorune frames` | Show or hide the frames (out of combat) |
| `/lyorune pin` | Pin or unpin the hovered player (or your target, or the name typed after) |
| `/lyorune bearer` | The hovered player (or your target, or the name typed after) gets your single-target buffs instead of the tank; a 2nd time: back to the tank |
| `/lyorune mine` | Add or remove the hovered player (or your target, or the name typed after) from your players |
| `/lyorune assign` | Assign the healers (leader or assistant) |
| `/lyorune assign buffs` | Assign buffs: groups and blessings (leader or assistant) |
| `/lyorune spells` | The spells offered in Spells and bindings, and why a spell is missing |
| `/lyorune buffs` | For each of your buffs: readable here or hidden by the game, and its known duration; why a player is missing from the panel; your buffed groups and the blessings announced by other paladins |
| `/lyorune role` | Your role: the game's, the one from your talents (druid) and the one Lyorune shows |
| `/lyorune group` | Group players who have Lyorune |
| `/lyorune undo` | Go back to the configuration from before the last import |
| `/lyorune measure` | Measure performance (out of combat) |
| `/lyorune bug` | Report a problem |
| `/lyorune nouveautes` | See what is new, with "Show me in" to reach the chapter or the setting |

## Game key bindings

Four Lyorune actions can get a key: Esc, Options, Keybindings, AddOns section, Lyorune. No key is set at first: you choose your own.

| Binding | Effect |
|---|---|
| Open or close the options | Same as `/lyorune` |
| Show or hide the frames | Out of combat. Once hidden, they stay hidden even in combat, until the next press (or `/lyorune frames`). They come back by themselves after a `/reload` or at your next login. |
| Cast the next missing buff | Out of combat: casts the first missing buff offered (under your frames, or the first line of the window, even closed). Press as many times as there are buffs left. In combat: recasts your single-target buff on its holder. |
| Test mode | Same as `/lyorune test` |
