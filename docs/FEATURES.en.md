# All Lyorune features

Everything Lyorune does for you, in detail. The summary is in the [README](../README.md); to learn how to set
everything up step by step, see the [player guide](GUIDE.en.md).

[Français](FONCTIONNALITES.md)

## Contents

- [Heal with one click](#heal-with-one-click)
- [Hover keys](#hover-keys)
- [Everything at a glance](#everything-at-a-glance)
- [Dispel without searching](#dispel-without-searching)
- [Resurrect with the same click](#resurrect-with-the-same-click)
- [Your style](#your-style)
- [Test mode](#test-mode)
- [Announcements](#announcements)
- [Profiles and sharing](#profiles-and-sharing)
- [Always at hand](#always-at-hand)
- [Easy to set up](#easy-to-set-up)
- [Friends of Lyorune](#friends-of-lyorune)
- [Nothing is mandatory](#nothing-is-mandatory)

## Heal with one click

<img src="images/runes/s.png" alt="" width="40">

- Every mouse button, alone or with Shift, Ctrl, Alt, casts the spell of your choice on a player's frame.
- No targeting needed: Alt + left click still targets the player, Alt + right click opens their menu.
- All your heals and buffs can be chosen, even those without a target (Inner Fire, auras, totems), and
  `/lyorune spells` tells you why a spell is missing.
- Each binding casts the highest rank or, if you turn it on, the rank you choose (right-click the spell: level and
  mana cost of each rank), adapted to the healed player's level.

### Variants

- A line's "+" gives it variants:
  - in battlegrounds;
  - on a tank (a big rank on them, a cheaper one elsewhere);
  - or out of combat;
- your spells on an enemy (Target or Focus frame) have their own side, with enemies-only bindings and spells sorted by use (attack, interrupt, control, remove a buff); a key without an enemy spell can go back to your action bar;
- and no heal goes to an enemy by mistake.

### Extras

- A trinket can go with the spell.
- Another click stops casting.
- A click can also take the player's target (Assist).
- A counter shows which clicks you really use.
- Lyorune warns you if the game's click casting uses the same combination.
- The game's ping key on a frame marks the player for the whole group.
- Your macros are written once in My macros, then go on a click or are dragged onto a game action bar.

## Hover keys

<img src="images/runes/t.png" alt="" width="40">

- A keyboard key, an extra mouse button or the wheel casts a spell on the hovered frame.

## Everything at a glance

<img src="images/runes/u.png" alt="" width="40">

### Health and protection

- Health, with the text of your choice: missing health, percentage, health and total (1400 / 2000) or nothing, readable in combat.
- Incoming heals that glide smoothly: your heal first, other healers' heals next, paler.
- Your heal fills up while you cast, and a short flash shows where it just landed.
- Overheal warning (amber, then copper): the part that will be wasted shows on the end of the health, even at full health.
- Your heals over time on the bar: what they will still restore, the next tick brighter, even in combat; your pending Prayer of Mending.
- Shields (as a band or after the health, with what is left to absorb if you wish, even in combat).
- Heal absorbs.
- Low health (the remaining health turns red, in combat; the red border stays the threat's).
- Rescue ready: below the low health threshold, in combat, the icon of your emergency spell in the middle of the cell, only when it is ready; covered by a grey icon if Weakened Soul or Forbearance blocks it.
- Healthy players faded so the injured stand out.

### Mana

- Mana.
- Other healers' low mana and their drink while they drink.
- When your mana runs low, a soft blue edge borders the screen.
- After a spell paid with mana, a line on your cell counts the 5 seconds before your mana comes back.
- While you cast, the mana the spell will take (after an instant spell, the mana it has just taken): on your bar, in numbers, or both (optional).

### Auras and player states

- Heals over time and debuffs (drawn by the game: visible in the middle of combat, every rank of your spells; your
  external spells such as Power Infusion and Innervate; Weakened Soul and Forbearance in grey after your heals, with
  their seconds; if you like, other healers' heals over time, with a grey border, after yours).
- Boss private auras.
- Players' big defensives (Shield Wall, Divine Shield, Barkskin...), and if you wish who cast them: their own in blue, received from someone else in gold, yours in green.
- Stunned, feared or polymorphed players.
- Resurrections and summons: in progress, received with the time left to accept, green check mark when the player
  gets back up.
- Threat.
- My target on the cells: an outline around my target's cell (and my focus's if I want), thin or thick, white,
  yellow or pink.
- In battlegrounds, flag carrier: a pennant in place of the crown.
- Mind-controlled ally (optional): purple striped cell with a mask, on-screen message, and what your bindings cast on them (nothing, like an enemy, your chosen spells).
- In dungeons and raids, player hit by my target (a crosshair on the four corners, following my target or my focus), through
  the threat of enemy nameplates.
- Spell cast on me (optional): the game's outline on my cell while an enemy casts a spell on me, the name of the targeted player on
  the Target and Focus cells, a tint when the game deems the spell important, and who interrupted my spell.
- Range in three levels.
- Group leader (never on top of the role icon).
- Class and DPS icons if you wish.
- Role from talents: druids keep theirs whatever their form (Restoration: healer, Balance: DPS), shared with other players who use Lyorune; other classes, when the game gives none; the main tank set in the raid counts as a tank; `/lyorune role` tells what Lyorune knows.

### Casting and cooldowns

- Global cooldown and casting (bar or ring at the cursor).
- Your cooldown spells in a row under the frames (the game's sweep and seconds, even in combat).
- Your shaman totems with their time.
- And, below, the big spells of your allies who have Lyorune (Rebirth, Innervate, Lay on Hands...).
- And a line emptying on the cell of the player who gets your channelled heal (Penance).

### Missing buffs

- Out of combat, a panel casts all your missing buffs, for every class but the rogue (blessings, Inner Fire, shaman
  shields and weapon, mage and warlock armors, Battle Shout, hunter aspects, the tank's Earth Shield, shown in real time with its charges and in grey as soon as it drops,
  even in combat), with your list of buffs for PvE and another for PvP.
- They follow your specialization, read from your talents: default shield, weapon or aura, last one cast and checkboxes
  kept for each, changed along with it at once, without /reload.
- And on each cell only your buffs to cast again, in grey, the same row everywhere, out of combat, in combat, in
  dungeons and in battlegrounds (a buff that is up is not shown; it comes back when missing or ending soon, 75 seconds
  before it ends by default).
- Out of combat, the next one shows under your frames in a thin strip, and one click casts it.
- Separate switches for combat and for battlegrounds.
- Priest: Divine Spirit for players who use mana, or for everyone (optional).
- In combat, a key recasts your single-target buff on its holder.

### Who buffs whom

- Your buff groups in a raid.
- The blessing for each kind of player.
- And paladins never cast another paladin's blessing again (agreement between those who have Lyorune).
- Paladin: one Greater Blessing for a whole class that expects the same one (optional); mixed class, single blessings.
- Another paladin's greater blessing is recognized: the single one is not offered on top of it.
- The leader can also assign buffs.

## Dispel without searching

<img src="images/runes/d.png" alt="" width="40">

- The frame lights up when you can remove a magic effect, a curse, a disease or a poison.
- A small type badge (magic drop, curse skull...) sits on the corner of each debuff you can dispel, and each icon's edge takes the colour of its type.
- Up to 3 debuffs to dispel per cell, the most important first, with their seconds left, even in combat.
- Dispellable crowd control first (optional): a crowd control you can dispel comes before the others in the centre of
  the cell, its edge in the colour of its type, with the type badge if "Dispel type icon" is ticked.
- Loss of control (optional): the icon and seconds left of a player who is stunned, feared, silenced or has a spell
  school locked by an interrupt (with a padlock), even in combat; red edge for a healer (optional). A single icon when
  it is also a crowd control.
- Hover a debuff on the cell: the game's small tooltip tells what it does, even in combat; clicks and hover keys
  always go to the cell (Always, Out of combat or No). If you like, every icon gets one (heals over time,
  defensives, corners).
- The other debuffs as you like:
  - all;
  - only the useful ones (those the game shows on its raid frames, without Deserter or Exhaustion);
  - or none.
- "Always shown": debuffs that matter to a healer, even if they cannot be dispelled, shown in all three modes, in
  combat too, without sound or glow. At first, for every class: Weakened Soul and Forbearance.
  - A drop-down list to check, which also offers the debuffs already seen on your group.
  - A field to filter the list by name or number; Enter, or Shift-click on a spell, adds one never seen.
  - Names are those of your game, in its language: your choices stay the same if you change language.
- Those from your "Highlight" list always first (Shift-click a spell to add it), and Lyorune tells you whether it
  recognizes them in combat.

## Resurrect with the same click

<img src="images/runes/r.png" alt="" width="40">

- On a dead player, your heal click casts your resurrection spell. Nobody stays on the floor.
- Between healers: a gold line marks the players you look after, and the leader sends the assignments to everyone who
  has Lyorune, before the fight.

## Your style

<img src="images/runes/g.png" alt="" width="40">

- Five themes, high contrast, transparency, size.
- Four cell shapes that lay themselves out by height, even narrow: Bar (text at the top, one or two rows of icons below), Strip (text on the left, one or two rows at the end), Tile (like the Bar then the Strip when it is low), Square (heals at the top, debuffs at the bottom, on two lines when the height allows). Icons at 16 pixels, never less, and a name of at least 8 letters; each shape's smallest size is worked out from the font, pets included. Under the Height, a sentence tells the layout in use and from which height it changes.
- Default icon places that never overlap, checked for every shape, class and setting: one area per family, a single alert in the centre (the raid marker under it), no icon on the name line; on a small cell, the least useful goes first, in a fixed order (what you dispel goes last). The placement editor flags an element that covers another.
- Every cell element placed, resized, shown or hidden as you like (its room then goes to the others).
- Placements for each character, copied from one to another.
- Sorting by group or by role.
- Separate frame for tanks.
- Pets facing their owner.
- Pinned players kept apart.
- Target, target of target, focus and focus target cells (the last one with the player's auras, in combat too; an enemy shows none): a friendly non-player character (an escort) is healed with a click too, and an enemy's cell fades when out of range of your spell.

## Test mode

<img src="images/runes/m.png" alt="" width="40">

- A fake group of 5 to 40 players to tune everything in peace.
- A group that lives: damage, other healers, debuffs, range, threat, defensives, a disconnected player, the other
  healers' mana and drinking, a summon now and then.
- Your clicks cast your real spells on you, and the fake cell reacts like a real one: incoming heal then health going
  up by the amount of your real heal, overheal, heals over time on the bar, corners, shield and Weakened Soul, dispel,
  "On a tank" variant, channel line, Leeroy's resurrection up to the green check mark.
- Your missing buffs of the fake group in the buff strip: a click casts them.

## Announcements

<img src="images/runes/a.png" alt="" width="40">

- Low mana, mana restored, resurrection, with your own wording.
- On WoW Forever, where mana is hidden from addons, the low mana and mana restored announcements still go out on
  their own (threshold estimated from your spell costs, recovery measured while you drink).

## Profiles and sharing

<img src="images/runes/p.png" alt="" width="40">

- Three one-click presets at the top of the Home page: Simple (the essentials), Standard (as installed), Full (target,
  spells cast on me, loss of control...). "Undo" brings my settings back.
- One profile per group size, battleground and specialization, applied automatically; if I want, one per battleground
  size (10, 15, 40).
- Profile as soon as you enter an instance (optional): in raids and battlegrounds, the profile for the size the instance
  expects, right from the start, instead of changing while the group fills up; in a raid group only.
- Large raids on several rows: 2 to 5 groups per row, the next ones wrap (optional).
- Group frame in raid only: hidden solo and in a five-player group, back on its own in a raid (optional).
- One profile per group size prepared in one click, from my current settings, replacing nothing.
- Preview of the profile planned for 5, 10, 20 or 40 players on the Home page miniature, without loading it (optional).
- Copy just one part of a profile to another.
- Send your configuration to a friend, with a code or directly in game.

## Always at hand

<img src="images/runes/b.png" alt="" width="40">

- A button on the edge of the minimap opens the options or the test mode. You can move it, or remove it with a
  checkbox.
- In the game key bindings, keys of your choice open the options, hide the frames, cast the next missing buff or
  start test mode.

## Easy to set up

<img src="images/runes/f.png" alt="" width="40">

- An options window in fourteen chapters, sorted by what you look at, with a preview cell that shows every setting live while you change it.
- A window at your size: drag its bottom right corner, from 75 to 115 % (double-click: 100 %), kept for all your characters.
- A golden rune marks what you changed (one click resets it).
- Each part shows all its settings in view, the most common first.
- A search finds any setting, even in the explanations.
- Nine looks for its windows, picked from a list: Modern, Classic, MMORPG, Christmas (a snowy forest at night, a garland, snowmen) and those of the four healing classes, druid, priest (Light or Shadow), paladin and shaman, with the class emblem; "My class" takes your character's.
- A gold and green healing light brings it to life, and a checkbox turns it off.

## Friends of Lyorune

<img src="images/runes/w.png" alt="" width="40">

A chapter of its own:

- Lyorune in numbers (updates, downloads, Discord).
- The healers' channel in French, English, German, Spanish, Portuguese, Korean and Chinese (Simplified and Traditional), where healers talk about how they play and their specialisations
  (join it if you wish).
- Healing talents (priest, paladin, shaman, druid): 20 builds for leveling, dungeons, raids and PvP, shown on my three trees
  with what is left to take. One followed build per specialization; my points are placed after I confirm, all or none.
- Your healer's notebook (successful heals, resurrections and buffs, per character, in total and today, with a summary
  when leaving a dungeon, kept on your computer).
- A word from the author and a thank you wall.

## Nothing is mandatory

<img src="images/runes/n.png" alt="" width="40">

- Every element has its checkbox: keep only what you use.

---

Lyorune never changes the game's frames or other addons' frames: it runs alongside ElvUI, Clique and your other
interface addons.
