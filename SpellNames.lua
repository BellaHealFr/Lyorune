-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - SpellNames.lua : les sorts des raccourcis d'une langue du jeu à l'autre.
-- Un raccourci garde le nom de son sort (« Soins rapides »), que seul un jeu dans la même langue comprend. Le numéro
-- d'un sort, lui, est le même partout : Lyorune le retient à côté du nom (Z.db.spellIds["Soins rapides"] = 2061).
--   * Jeu passé dans une autre langue : à la connexion, chaque nom retenu devient celui du nouveau client.
--   * Code partagé (Share.lua) : il porte ces numéros, et celui qui le reçoit retrouve les noms de son propre jeu.
-- Les macros du joueur ne sont jamais réécrites.

local _, Z = ...

local LISTS = { "extraTracked", "ignoredNames", "importantNames", "cooldownIgnored" }

-- Passe sur chaque nom de sort de ces réglages (clics, touches, variantes, coins de case, listes) et le remplace par change(nom, jeu de
-- clics) ; le jeu de clics (« PRIEST », « PRIEST2 ») est nil pour une liste. Rangs fixes, actions et macros comprises :
-- change rend ce qu'il ne connaît pas tel quel.
function Z.EachSpellName(db, change)
	for set, binds in pairs(db.clicks or {}) do
		for key, value in pairs(binds) do binds[key] = change(value, set) end
	end
	for set, list in pairs(db.hoverKeys or {}) do
		for _, entry in ipairs(list) do entry.spell = change(entry.spell, set) end
	end
	for set, marks in pairs(db.clickVariants or {}) do
		for _, entry in pairs(marks) do
			for kind, value in pairs(entry) do entry[kind] = change(value, set) end
		end
	end
	for class, corners in pairs(db.cornerSpells or {}) do
		for point, name in pairs(corners) do corners[point] = change(name, class) end
	end
	for _, list in ipairs(LISTS) do
		if type(db[list]) == "table" then
			local renamed, changed = {}, false
			for name, value in pairs(db[list]) do
				local new = change(name)
				renamed[new], changed = value, changed or new ~= name
			end
			if changed then
				wipe(db[list])
				for name, value in pairs(renamed) do db[list][name] = value end
			end
		end
	end
end

-- Numéro retenu pour ce nom : celui d'un raccourci, sinon celui d'une aura déjà vue (un affaiblissement n'est pas dans
-- mon grimoire : seul LyoruneDB.auraIds le connaît, Containers.lua). Ou nil.
function Z.SpellIdOf(name)
	local ids, seen = Z.db.spellIds, Z.db.auraIds
	local id = type(ids) == "table" and ids[name]
	if id then return id end
	seen = type(seen) == "table" and seen[name]
	return type(seen) == "table" and next(seen) or nil
end

-- Nom de ce numéro dans mon jeu, ou nil
local function NameOf(id)
	local name = id and Z.SpellName(id)
	return type(name) == "string" and name ~= "" and name or nil
end
Z.SpellNameOf = NameOf

-- Numéros des sorts de mes raccourcis, retenus chaque fois qu'ils sont posés (Z:ApplyClicks). Le jeu ne trouve par son
-- nom qu'un sort de mon grimoire : les autres classes gardent les numéros retenus à leur dernière connexion.
function Z.NoteSpellNames()
	if not C_Spell.GetSpellInfo then return end
	if type(Z.db.spellIds) ~= "table" then Z.db.spellIds = {} end
	local ids = Z.db.spellIds
	Z.EachSpellName(Z.db, function(value, set)
		if type(value) == "string" and not ids[value] and value:find("^[^@#/]") and (not set or set:match("^%u+") == Z.class) then
			local ok, info = pcall(C_Spell.GetSpellInfo, value)
			local id = ok and type(info) == "table" and info.spellID
			if id and NameOf(id) == value then ids[value] = id end -- (un talent peut rendre un autre sort que celui demandé)
		end
		return value
	end)
end

-- À la connexion, avant de lire les raccourcis : le jeu a-t-il changé de langue depuis la dernière fois ?
function Z.TranslateSpellNames()
	local db, char, game = Z.db, Z.char, GetLocale()
	local ids = type(db.spellIds) == "table" and db.spellIds or {}
	local found = {}
	local function Mine(value)
		local id = Z.SpellIdOf(value)
		local name = NameOf(id)
		if name then
			found[name] = id
			local seen = type(db.auraIds) == "table" and db.auraIds
			if seen and seen[value] and not seen[name] then seen[name] = seen[value] end -- (lu par les places du jeu, Containers.lua)
		end
		return name or value
	end
	if db.spellLocale and db.spellLocale ~= game then
		Z.EachSpellName(db, Mine)
		if type(db.importBackup) == "table" then Z.EachSpellName(db.importBackup, Mine) end
		for _, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do Z.EachSpellName(profile, Mine) end
	end
	db.spellLocale = game
	if char.spellLocale and char.spellLocale ~= game then
		char.knownSpells, char.newSpells = nil, nil -- relus en silence, comme au premier lancement (Z:CheckNewSpells)
		local asked = {}
		for name in pairs(char.enemyAsked or {}) do asked[Mine(name)] = true end
		char.enemyAsked = asked
		for _, stats in pairs(char.clickStats or {}) do -- les comptes de mes clics suivent leur sort
			for _, line in pairs(stats.lines or {}) do line.v = Mine(line.v) end
		end
	end
	char.spellLocale = game
	-- (les anciens noms restent retenus : un autre personnage peut encore les porter)
	for name, id in pairs(found) do ids[name] = id end
end
