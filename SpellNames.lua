-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - SpellNames.lua : les sorts des raccourcis d'une langue du jeu à l'autre.
-- Un raccourci garde le nom de son sort (« Soins rapides »), que seul un jeu dans la même langue comprend. Le numéro
-- d'un sort, lui, est le même partout : Lyorune le retient à côté du nom (Z.db.spellIds["Soins rapides"] = 2061).
--   * Jeu passé dans une autre langue : à la connexion, chaque nom retenu devient celui du nouveau client.
--   * Code partagé (Share.lua) : il porte ces numéros, et celui qui le reçoit retrouve les noms de son propre jeu.
-- Les macros du joueur ne sont jamais réécrites.

local _, Z = ...

local LISTS = { "extraTracked", "ignoredNames", "importantNames", "cooldownIgnored" }

-- Passe sur chaque nom de sort de ces réglages (clics, touches, variantes, listes) et le remplace par change(nom, jeu de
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
	for _, list in ipairs(LISTS) do
		if type(db[list]) == "table" then
			local renamed = {}
			for name, value in pairs(db[list]) do renamed[change(name)] = value end
			wipe(db[list])
			for name, value in pairs(renamed) do db[list][name] = value end
		end
	end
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
		local name = NameOf(ids[value])
		if name then found[name] = ids[value] end
		return name or value
	end
	if db.spellLocale and db.spellLocale ~= game then
		Z.EachSpellName(db, Mine)
		if type(db.importBackup) == "table" then Z.EachSpellName(db.importBackup, Mine) end
	end
	db.spellLocale = game
	if char.spellLocale and char.spellLocale ~= game then
		char.knownSpells, char.newSpells = nil, nil -- relus en silence, comme au premier lancement (Z:CheckNewSpells)
		local asked = {}
		for name in pairs(char.enemyAsked or {}) do asked[Mine(name)] = true end
		char.enemyAsked = asked
	end
	char.spellLocale = game
	-- (les anciens noms restent retenus : un autre personnage peut encore les porter)
	for name, id in pairs(found) do ids[name] = id end
end
