-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Share.lua : échanger sa configuration avec un autre joueur, et profils prêts à l'emploi.
-- L'export produit un code (du texte simple) à copier : en chuchotement, sur Discord, dans un message...
-- L'autre joueur le colle dans l'onglet Profils et clique sur Importer. (Envoi direct en jeu : voir Comm.lua.)
--
-- Format : Lyorune2;cle=tVALEUR;...   avec t = n (nombre), b (oui/non) ou s (texte).
--   c.CLASSE.touche=sSort   un clic de souris        h.CLASSE.numero=sTOUCHE|Sort   une touche au survol
--   l.liste=sNom            une entrée d'une liste personnelle
--   p.FORME.element=sX,Y    un élément décalé dans l'éditeur de placement ; sX,Y,T avec sa taille T en %
--                           (absente à 100 % : un code sans taille reste lisible par les anciennes versions)
--   pv=n3                   marqueur de raid au centre de la case ; en dessous, son décalage reçu est effacé
--                           (Z.CenterMarker). pv=n2 : places d'origine de la 1.49.0 ; absent (code plus ancien), les
--                           placements reçus passent d'abord par Z.MigratePlacement (ignoré par les anciennes versions)
-- Les caractères spéciaux sont écrits %XX. A l'import, chaque valeur est contrôlée avec les tables
-- Z.defaults, Z.limits et Z.choices (Core.lua) : un code abîmé ou malveillant ne peut rien casser.
-- Un texte libre (les annonces dites dans le chat) n'est jamais partagé : un code reçu pourrait sinon faire dire
-- n'importe quoi en mon nom. Seuls circulent les textes choisis dans une liste (thème, texture, choix des options).

local _, Z = ...

local PREFIX = "Lyorune2"
local LISTS = { extraTracked = true, ignoredNames = true, importantNames = true }
local PLACES_VERSION = 3 -- 2 : places d'origine de la 1.49.0 (C34) ; 3 : marqueur de raid au centre
local MAX_KEYS = 100 -- touches au survol reçues par spécialisation : sans limite dans les options, bornées à l'import

-- (jamais %w : selon la langue du système, il laisse passer un octet d'une lettre accentuée, coréenne ou chinoise)
local function Encode(text)
	return (tostring(text):gsub("[^A-Za-z0-9]", function(c) return ("%%%02X"):format(c:byte()) end))
end

-- Un réglage partagé : ni propre à ce personnage (Z.private), ni un texte libre
local function Shared(key)
	local default = Z.defaults[key]
	if default == nil or type(default) == "table" or Z.private[key] then return false end
	if key == "autoProfile" or key == "activeProfile" or key == "bgSizes" or key == "sizePreview" then return false end -- sans mes profils (jamais partagés), ils n'ont pas de sens
	-- (sauvetage prêt et mon sort d'urgence, de ma classe : un choix de soigneur, comme mes clics, jamais partagé)
	if key == "rescue" or key == "rescueSpell" then return false end
	if key:find("^channel%u%u$") then return false end -- (channelFR... : chacun choisit ses canaux ; channelMark, lui, se partage)
	return type(default) ~= "string" or Z.choices[key] ~= nil or key == "theme" or key == "texture"
end

-- Sauvegarde avant import (#29) : tout ce qu'un import peut remplacer, copié juste avant. Un seul niveau,
-- gardé dans mes réglages (Z.db.importBackup) : il survit à un /reload, le prochain import le remplace.
local BACKUP_TABLES = { "clicks", "hoverKeys", "clickTrinkets", "clickVariants", "placement", "extraTracked", "ignoredNames", "importantNames" }

local function Backup()
	local copy = { settings = {} }
	for key in pairs(Z.defaults) do
		if Shared(key) then copy.settings[key] = Z.db[key] end
	end
	for _, key in ipairs(BACKUP_TABLES) do copy[key] = CopyTable(Z.db[key]) end
	copy.placementOwner = Z.CharKey() -- les placements sont ceux de ce personnage (1.49.0)
	return copy
end

local function Decode(text)
	return (text:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

-- short : sans les numéros des sorts (ils servent à un joueur dont le jeu est dans une autre langue)
function Z:Export(short)
	local parts = { PREFIX }
	local keys = {}
	for key, value in pairs(Z.defaults) do
		if Shared(key) then keys[#keys + 1] = key end
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local value = Z.db[key]
		local kind = type(value) == "number" and "n" or type(value) == "boolean" and "b" or "s"
		parts[#parts + 1] = key .. "=" .. kind .. Encode(value)
	end
	for class, binds in pairs(Z.db.clicks) do
		for key, spell in pairs(binds) do
			if not Z.IsMacro(spell) and not Z.MacroRef(spell) then parts[#parts + 1] = "c." .. class .. "." .. Encode(key) .. "=s" .. Encode(spell) end
		end
	end
	for class, list in pairs(Z.db.hoverKeys) do
		local index = 0
		for _, entry in ipairs(list) do
			if not Z.IsMacro(entry.spell) and not Z.MacroRef(entry.spell) then
				index = index + 1
				parts[#parts + 1] = "h." .. class .. "." .. index .. "=s" .. Encode(entry.key .. "|" .. entry.spell)
			end
		end
	end
	-- bijoux d'un clic ou d'une touche (1, 2 ou 3), seulement s'il est partagé lui aussi
	for class, marks in pairs(Z.db.clickTrinkets or {}) do
		local binds = Z.db.clicks[class] or {}
		for id, mask in pairs(marks) do
			local key = id:match("^key:(.+)$")
			local value = binds[id]
			if key then
				for _, entry in ipairs(Z.db.hoverKeys[class] or {}) do
					if entry.key == key then value = entry.spell end
				end
			end
			if value and not Z.IsMacro(value) and not Z.MacroRef(value) then
				parts[#parts + 1] = "t." .. class .. "." .. Encode(id) .. "=n" .. mask
			end
		end
	end
	-- variantes d'un raccourci (sur un ennemi, en JcJ, sur un tank, hors combat) : jamais une macro, comme les clics
	for class, marks in pairs(Z.db.clickVariants or {}) do
		for id, entry in pairs(marks) do
			for kind, value in pairs(entry) do
				if not Z.IsMacro(value) and not Z.MacroRef(value) then
					parts[#parts + 1] = "v." .. class .. "." .. Encode(id) .. "." .. kind .. "=s" .. Encode(value)
				end
			end
		end
	end
	for list in pairs(LISTS) do
		for name in pairs(Z.db[list]) do
			parts[#parts + 1] = "l." .. list .. "=s" .. Encode(name)
		end
	end
	parts[#parts + 1] = "pv=n" .. PLACES_VERSION
	for shape, elements in pairs(Z.db.placement) do
		for key, at in pairs(elements) do
			local size = at[3] and ("," .. at[3]) or ""
			parts[#parts + 1] = "p." .. shape .. "." .. key .. "=s" .. Encode(at[1] .. "," .. at[2] .. size)
		end
	end
	if not short then -- « n.2061=sSoins%20rapides » : le numéro de chaque sort nommé plus haut (SpellNames.lua)
		local listed, names = {}, {}
		Z.EachSpellName({ clicks = Z.db.clicks, hoverKeys = Z.db.hoverKeys, clickVariants = Z.db.clickVariants, extraTracked = Z.db.extraTracked,
			ignoredNames = Z.db.ignoredNames, importantNames = Z.db.importantNames }, function(value)
			local id = type(value) == "string" and not listed[value] and Z.SpellIdOf(value)
			if id then
				listed[value] = true
				names[#names + 1] = "n." .. id .. "=s" .. Encode(value)
			end
			return value
		end)
		table.sort(names)
		for _, name in ipairs(names) do parts[#parts + 1] = name end
	end
	return table.concat(parts, ";")
end

-- Contrôle une valeur importée. Renvoie la valeur acceptée, ou nil.
local function Validate(key, kind, raw)
	if not Shared(key) then return nil end
	local default = Z.defaults[key]
	if type(default) == "boolean" then
		if kind == "b" and raw == "true" then return true end
		if kind == "b" and raw == "false" then return false end
	elseif type(default) == "number" then
		local number, limit = kind == "n" and tonumber(raw), Z.limits[key]
		if number and limit then -- dans les bornes, au pas du réglage (comme le curseur des options)
			number = math.max(limit[1], math.min(limit[2], number))
			local step = limit[3] or 1
			return math.min(limit[2], limit[1] + math.floor((number - limit[1]) / step + 0.5) * step)
		end
		-- un nombre choisi dans une liste (seuils de mana) : seulement l'un de ses choix
		local list = number and Z.choices[key]
		if list then
			for _, choice in ipairs(list) do
				if choice[1] == number then return number end
			end
		end
	elseif kind == "s" then
		if Z.choices[key] then
			for _, choice in ipairs(Z.choices[key]) do
				if choice[1] == raw then return raw end
			end
		elseif key == "theme" then
			for _, theme in ipairs(Z.themes) do
				if theme.id == raw then return raw end
			end
		elseif key == "texture" then -- celle du thème, ou une texture présente chez moi
			if raw == "THEME" then return raw end
			for _, name in ipairs(Z.UI.TextureList()) do
				if name == raw then return raw end
			end
		end
	end
	return nil
end

-- Un nom de sort reçu d'un autre joueur : jamais une macro, jamais de saut de ligne (il finirait dans une commande)
local function SafeSpell(raw)
	return #raw > 0 and #raw <= 80 and not Z.IsMacro(raw) and not Z.MacroRef(raw) and not raw:find("[%z\1-\31\127]")
end

-- Ce raccourci reçu lance-t-il un sort que mon jeu sait nommer ? Un des sorts proposés pour sa classe compte même s'il
-- n'est pas encore appris (mine : ceux de ma classe). nil : pas un nom de sort (rang fixe, action), ou une classe dont
-- Lyorune ne connaît pas les sorts : impossible de dire « autre langue » plutôt que « pas encore appris ».
local function Readable(value, set, mine)
	local class = set:match("^%u+")
	if type(value) ~= "string" or not value:find("^[^@#]") or not Z.clickDefaults[class] then return nil end
	if class == Z.class and mine[value] then return true end
	for _, ids in pairs(Z.clickDefaults[class]) do
		for _, id in ipairs(ids) do
			if Z.SpellNameOf(id) == value then return true end
		end
	end
	if not C_Spell.GetSpellInfo then return true end
	local ok, info = pcall(C_Spell.GetSpellInfo, value)
	return not ok or info ~= nil
end

-- Renvoie true et un résumé, ou false et la raison du refus
function Z:Import(code)
	local L = Z.L
	code = (code or ""):gsub("[ \t\r\n]+", "")
	if not code:match("^Lyorune%d;") then
		return false, L["Ce texte n'est pas un code Lyorune."]
	end

	local settings, clicks, hovers, lists, places, count = {}, {}, {}, {}, {}, 0
	local trinkets, variants, numbers = {}, {}, {}
	local placesVersion
	for entry in code:gmatch("[^;]+") do
		local key, kind, raw = entry:match("^([%w%.%%]+)=(%a)(.*)$")
		if key then
			raw = Decode(raw)
			local class, click = key:match("^c%.(%u+%d?)%.(.+)$") -- PRIEST, ou PRIEST2 : seconde spécialisation
			local hoverClass, index = key:match("^h%.(%u+%d?)%.(%d+)$")
			local trinketClass, trinketId = key:match("^t%.(%u+%d?)%.(.+)$")
			local variantClass, variantId, variantKind = key:match("^v%.(%u+%d?)%.([%w%%]+)%.(%a+)$")
			local list = key:match("^l%.(%a+)$")
			local shape, element = key:match("^p%.(%u+)%.(%a+)$")
			local number = key:match("^n%.(%d+)$")
			if number then
				if kind == "s" and #number <= 8 and SafeSpell(raw) then numbers[raw] = tonumber(number) end
			elseif key == "pv" then
				placesVersion = tonumber(raw)
			elseif class then
				click = Decode(click)
				if kind == "s" and Z.ParseClickKey(click) and SafeSpell(raw) then
					clicks[class] = clicks[class] or {}
					clicks[class][click] = raw
					count = count + 1
				end
			elseif variantClass then
				-- une variante connue, sur un clic ou une touche valable, avec un sort reçu (jamais une macro)
				variantId = Decode(variantId)
				local hoverKey = variantId:match("^key:(.+)$")
				local validId = hoverKey and Z.ValidKey(hoverKey) or not hoverKey and Z.ParseClickKey(variantId)
				if kind == "s" and validId and SafeSpell(raw) and Z.ValidVariant(variantKind, raw) then
					variants[variantClass] = variants[variantClass] or {}
					variants[variantClass][variantId] = variants[variantClass][variantId] or {}
					variants[variantClass][variantId][variantKind] = raw
					count = count + 1
				end
			elseif trinketClass then
				-- un masque de 1 à 3 sur un clic ou une touche valable : rien d'autre n'entre
				trinketId = Decode(trinketId)
				local mask, hoverKey = kind == "n" and tonumber(raw), trinketId:match("^key:(.+)$")
				local validId = hoverKey and Z.ValidKey(hoverKey) or not hoverKey and Z.ParseClickKey(trinketId)
				if (mask == 1 or mask == 2 or mask == 3) and validId then
					trinkets[trinketClass] = trinkets[trinketClass] or {}
					trinkets[trinketClass][trinketId] = mask
					count = count + 1
				end
			elseif hoverClass then
				local hoverKey, spell = raw:match("^([^|]+)|(.+)$")
				local taken = hovers[hoverClass] or {}
				if kind == "s" and Z.ValidKey(hoverKey) and SafeSpell(spell) and #taken < MAX_KEYS then
					hovers[hoverClass] = hovers[hoverClass] or {}
					table.insert(hovers[hoverClass], { key = hoverKey, spell = spell })
					count = count + 1
				end
			elseif shape then
				-- forme et élément connus, deux nombres entiers bornés, et la taille d'une icône : rien d'autre n'entre
				local x, y, size = raw:match("^(%-?%d+),(%-?%d+),?(%d*)$")
				local limit = Z.limits.placement
				if kind == "s" and x and Z.shapes[shape] and Z.IsPlaceElement(element) then
					x = math.max(limit[1], math.min(limit[2], tonumber(x)))
					y = math.max(limit[1], math.min(limit[2], tonumber(y)))
					size = tonumber(size)
					if size and Z.IsSizedElement(element) then
						size = math.max(limit.size[1], math.min(limit.size[2], size))
						if size == 100 then size = nil end
					else
						size = nil
					end
					places[shape] = places[shape] or {}
					places[shape][element] = { x, y, size }
					count = count + 1
				end

			elseif list then
				if kind == "s" and LISTS[list] and #raw > 0 and #raw <= 80 then
					lists[list] = lists[list] or {}
					lists[list][raw] = true
					count = count + 1
				end
			else
				local value = Validate(key, kind, raw)
				if value ~= nil then
					settings[key] = value
					count = count + 1
				end
			end
		end
	end

	-- Sorts reçus par leur numéro : le nom de mon jeu remplace celui de l'expéditeur. Un code sans numéros (Lyorune plus
	-- ancien) dont la plupart des sorts me sont inconnus vient d'un jeu dans une autre langue : mes raccourcis restent.
	local received = { clicks = clicks, hoverKeys = hovers, clickVariants = variants, extraTracked = lists.extraTracked,
		ignoredNames = lists.ignoredNames, importantNames = lists.importantNames }
	local score, mine = {}, Z:ClassSpellNames() -- par jeu de clics : sorts connus moins sorts inconnus
	local fromId = {}
	Z.EachSpellName(received, function(value, set)
		local name = Z.SpellNameOf(numbers[value])
		if name and not SafeSpell(name) then name = nil end
		if name then fromId[name] = true end
		if set then
			local readable = name ~= nil or Readable(value, set, mine)
			if readable ~= nil then score[set] = (score[set] or 0) + (readable and 1 or -1) end
		end
		return name or value
	end)
	local foreign = false
	for set, points in pairs(score) do foreign = foreign or points < 0 and set:match("^%u+") == Z.class end
	if foreign then
		for list, names in pairs(lists) do -- mes listes aussi, si aucun de leurs noms n'a de numéro
			local size, numbered = 0, false
			for name in pairs(names) do size, numbered = size + 1, numbered or fromId[name] end
			if not numbered then lists[list], count = nil, count - size end
		end
		for set, points in pairs(score) do
			if points < 0 then
				for _, entry in pairs(variants[set] or {}) do
					for _ in pairs(entry) do count = count - 1 end
				end
				for _, all in ipairs({ clicks, hovers, trinkets }) do
					for _ in pairs(all[set] or {}) do count = count - 1 end
					all[set] = nil
				end
				variants[set] = nil
			end
		end
	end
	local kept = L["Vos raccourcis sont gardés : ceux de ce code viennent d'un jeu dans une autre langue."]
	if count <= 0 then
		return false, foreign and kept or L["Ce code ne contient aucun réglage valide."]
	end

	Z.db.importBackup = Backup() -- la configuration d'avant, pour /lyorune annuler
	for key, value in pairs(settings) do Z.db[key] = value end
	for class, binds in pairs(clicks) do Z.db.clicks[class] = binds end
	for class, list in pairs(hovers) do Z.db.hoverKeys[class] = list end
	-- les bijoux et les variantes suivent les raccourcis reçus ; un code sans touche (ou sans clic) laisse les miennes
	-- avec les leurs
	local function Follow(name, received)
		local all = Z.db[name] or {}
		Z.db[name] = all
		local function Merge(class)
			local merged = {}
			local function Take(list, wanted)
				for id, value in pairs(list or {}) do
					if ((id:sub(1, 4) == "key:" and hovers or clicks)[class] ~= nil) == wanted then merged[id] = value end
				end
			end
			Take(all[class], false)
			Take(received[class], true)
			return merged
		end
		for class in pairs(clicks) do all[class] = Merge(class) end
		for class in pairs(hovers) do
			if not clicks[class] then all[class] = Merge(class) end
		end
	end
	Follow("clickTrinkets", trinkets)
	Follow("clickVariants", variants)
	for list, names in pairs(lists) do Z.db[list] = names end
	-- un code d'aujourd'hui dit tous les placements : un élément laissé à sa place d'origine chez l'autre y revient
	-- aussi ici (C75 ; avant, mes propres déplacements restaient mêlés aux siens)
	if placesVersion then wipe(Z.db.placement) end
	if (placesVersion or 1) < 3 then Z.CenterMarker(places) end
	for shape, elements in pairs(places) do Z.db.placement[shape] = elements end
	Z.RaiseCell() -- la taille reçue convient peut-être à une autre forme (les décalages se calculent dessus)
	-- code d'avant la 1.49.0 : ses décalages partent des anciennes places d'origine
	if next(places) and (placesVersion or 1) < 2 then Z.MigratePlacement(nil, places) end
	Z.displayUndo = nil
	Z:Refresh()
	Z:ApplyClicks()
	Z:RefreshAlerts()
	return true, (L["%d réglages importés. Pour revenir en arrière : /lyorune annuler."]):format(count) .. (foreign and " " .. kept or "")
end

-- Retour à la configuration d'avant le dernier import. La copie vient de mes propres réglages enregistrés :
-- chaque valeur est quand même contrôlée (type attendu), un fichier abîmé ne peut rien casser.
function Z:UndoImport()
	local L, copy = Z.L, Z.db.importBackup
	if type(copy) ~= "table" or type(copy.settings) ~= "table" then
		return false, L["Aucun import à annuler."]
	end
	for key, value in pairs(copy.settings) do
		if Shared(key) and type(value) == type(Z.defaults[key]) then Z.db[key] = value end
	end
	-- les placements reviennent seulement au personnage qui a importé (un autre garde les siens)
	local key, old = Z.CharKey() -- ancienne clé comprise (C49 : sauvegarde faite avant la 1.55.1)
	local mine = copy.placementOwner == nil or copy.placementOwner == key or copy.placementOwner == old
	for _, key in ipairs(BACKUP_TABLES) do
		if type(copy[key]) == "table" and (key ~= "placement" or mine) then Z.db[key] = copy[key] end
	end
	Z.db.importBackup = nil
	Z.displayUndo = nil
	Z:Refresh()
	Z:ApplyClicks()
	Z:RefreshAlerts()
	return true, L["Configuration d'avant l'import rétablie."]
end

function Z:CanUndoImport()
	return type(Z.db.importBackup) == "table"
end

----------------------------------------------------------------------------------------------------
-- Profils prêts à l'emploi : un point de départ en un clic, que l'on ajuste ensuite.
-- Un profil garde la forme choisie (Barre, Tuile, Carré, Bandeau) et la met à l'échelle : largeur, hauteur, texte
-- et barre de mana de la forme d'origine, fois le même facteur. Les proportions restent celles de la forme, donc
-- le placement d'origine des icônes et du nom (Z.AuraRows, Themes.lua) reste le même, en plus grand ou plus petit.
-- Le facteur est borné s'il le faut pour rester dans Z.limits, au moins la case la plus petite de la forme
-- (Z.MinLimit), sans déformer la case ; plus petites, la Barre et le Bandeau ne perdent qu'en largeur (comme en
-- grand raid, Z.CellSize). Rien d'autre ne change
-- (texte de vie, soins, rangement, clics). « Revenir » rétablit les tailles d'avant le dernier clic.
-- « Raid 40 » (fit) n'a pas de facteur : la plus petite case de la forme où 3 de mes soins et 2 affaiblissements
-- tiennent à 16 pixels (Z.IconRead, à l'écran avec screenPx) ; il règle aussi ces deux nombres.
----------------------------------------------------------------------------------------------------
Z.presets = {
	{ "DUNGEON", "Donjon (5 joueurs)", { scale = 1.25, spacing = 4, autoShrink = false } },
	{ "RAID", "Raid", { scale = 1, spacing = 2, autoShrink = true } },
	{ "RAID40", "Raid 40", { fit = true, scale = 1, spacing = 2, autoShrink = true, hotCount = 3, debuffCount = 2 } },
	{ "COMPACT", "Compact", { scale = 0.9, spacing = 2, autoShrink = false } },
	{ "LARGE", "Grand et lisible", { scale = 1.4, spacing = 4, autoShrink = false } },
}
local PRESET_KEYS = { "width", "height", "fontSize", "powerHeight", "spacing", "autoShrink", "hotCount", "debuffCount" }

local function Preset(id)
	for _, preset in ipairs(Z.presets) do
		if preset[1] == id then return preset end
	end
end

-- « Raid 40 » : la plus petite case lisible de la forme, cherchée comme dans la maquette : la forme agrandie ou
-- réduite d'un même facteur (Barre et Bandeau : en largeur seulement, jusqu'à la plus grande largeur permise), puis
-- la largeur seule, hauteur gardée.
-- Le texte et la mana suivent la hauteur. nil : aucune rangée d'icônes montrée, ou rien de lisible dans les bornes.
-- Gardé jusqu'au prochain changement de réglage (Z.ForgetPresetFit, appelé par Z.ForgetPlacementRanges).
local fitted = {}
function Z.ForgetPresetFit() fitted = {} end
local function Fit(preset, shapeId, Clamp)
	local db = Z.db
	shapeId = shapeId or db.shape
	local key = shapeId .. ":" .. Z.ReadableFloor()
	if fitted[key] ~= nil then return fitted[key] or nil end
	local shape, found = Z.shapes[shapeId], nil
	local function Search()
		local saved = {}
		for _, k in ipairs({ "width", "height", "fontSize", "powerHeight", "hotCount", "debuffCount", "autoShrink" }) do saved[k] = db[k] end
		-- (cases essayées à leur taille entière, sans réduction en grand raid ; leurs calculs gardés à part)
		db.hotCount, db.debuffCount, db.autoShrink = preset[3].hotCount, preset[3].debuffCount, false
		local kept, keptShrink = Z.SwapPlacementRanges(nil), Z.SwapShrink(nil)
		local function Values(w, h)
			return { width = w, height = h, fontSize = Clamp("fontSize", shape.fontSize * h / shape.height),
				powerHeight = Clamp("powerHeight", shape.powerHeight * h / shape.height) }
		end
		local function Readable(w, h)
			local v = Values(w, h)
			for k, value in pairs(v) do db[k] = value end
			local px, _, _, all = Z.IconRead(w, h)
			return px and all and px >= Z.READABLE, px
		end
		local ok, err = pcall(function()
			local widthOnly = shape.shrink == "WIDTH"
			-- (facteur de 0,5 à 1,4, par 0,02 ; en largeur seulement, jusqu'à la plus grande largeur : Bandeau étroit, lot B)
			local last = widthOnly and math.max(70, math.floor(Z.limits.width[2] * 50 / shape.width)) or 70
			for i = 25, last do
				local h = widthOnly and shape.height or Clamp("height", shape.height * i / 50)
				local w = Clamp("width", shape.width * i / 50, h)
				local good, px = Readable(w, h)
				if px == nil then return end
				if good then found = Values(w, h) break end
			end
			if not found then return end
			local step = Z.limits.width[3]
			for w = Z.MinLimit("width", nil, found.height), found.width - step, step do
				if Readable(w, found.height) then found = Values(w, found.height) break end
			end
		end)
		for k, value in pairs(saved) do db[k] = value end
		Z.SwapPlacementRanges(kept)
		Z.SwapShrink(keptShrink)
		if not ok then error(err, 0) end
	end
	-- (cherchée comme en raid : là, les icônes hors de la case restent dans la case, C84)
	local function RaidSearch() Z.WithRaidLayout(true, Search) end
	if shapeId == db.shape then RaidSearch() else Z.WithShape(shapeId, RaidSearch) end
	fitted[key] = found or false
	return found
end

-- Réglages que donne un profil pour une forme (celle des cases par défaut) : { width, height, fontSize... }
function Z.PresetValues(id, shapeId)
	local preset, shape = Preset(id), Z.shapes[shapeId or Z.db.shape] or Z.shapes.TILE
	if not preset then return nil end
	local lim = Z.limits
	-- height : la hauteur de la case donnée par le profil (la plus petite largeur en dépend, Z.MinLimit), pas celle
	-- des cases d'avant
	local function Min(key, height) return Z.MinLimit(key, shapeId, height) end
	local function Clamp(key, value, height)
		local r = lim[key]
		value = math.floor(value / r[3] + 0.5) * r[3]
		return math.max(Min(key, height), math.min(r[2], value))
	end
	local k = preset[3].scale
	k = math.min(k, lim.width[2] / shape.width, lim.height[2] / shape.height)
	k = math.max(k, Min("height") / shape.height)
	k = math.max(k, Min("width", Clamp("height", shape.height * k)) / shape.width)
	-- Plus petite qu'à l'origine, une forme qui ne rétrécit qu'en largeur en grand raid (Barre, Bandeau : la hauteur
	-- porte le texte et les icônes) fait de même ici
	local kW, kH = k, k
	if preset[3].scale < 1 and shape.shrink == "WIDTH" then
		kW, kH = math.max(preset[3].scale, Min("width", Clamp("height", shape.height)) / shape.width), 1
	end
	-- Plus grande, déjà à la largeur permise (Bandeau) : la hauteur grandit quand même, sinon « Donjon » et « Grand et
	-- lisible » donneraient la même case
	if preset[3].scale > 1 and shape.shrink == "WIDTH" then kH = math.min(preset[3].scale, lim.height[2] / shape.height) end
	local fit = preset[3].fit and Fit(preset, shapeId and Z.shapes[shapeId] and shapeId or nil, Clamp)
	-- (« Raid 40 » sans taille lisible dans les bornes, écran trop petit par exemple : la forme à sa taille, et la
	-- légende le dit, ILL.ReadyCaption)
	local height = Clamp("height", shape.height * kH)
	local values = fit or {
		width = Clamp("width", shape.width * kW, height), height = height,
		fontSize = Clamp("fontSize", shape.fontSize * kH), powerHeight = Clamp("powerHeight", shape.powerHeight * kH),
	}
	-- (la plus petite largeur suit la police : celle que donne le profil, pas celle des cases du moment ; sinon la case
	-- montrée sous le profil serait plus étroite que celle que les cases prennent une fois remontées, Z.RaiseCell)
	Z.WithShape(Z.shapes[shapeId or Z.db.shape] and (shapeId or Z.db.shape) or "TILE", function()
		Z.db.fontSize, Z.db.powerHeight = values.fontSize, values.powerHeight
		values.width = math.max(values.width, Z.MinLimit("width", nil, values.height))
	end)
	return { width = values.width, height = values.height, fontSize = values.fontSize, powerHeight = values.powerHeight,
		spacing = preset[3].spacing, autoShrink = preset[3].autoShrink, hotCount = preset[3].hotCount, debuffCount = preset[3].debuffCount,
		-- (sans aucune icône à mesurer, soins en barres ou cachés et affaiblissements cachés : rien à dire)
		unreadable = preset[3].fit and not fit and ((Z.db.showHots and Z.db.hotStyle ~= "BARS") or Z.db.showDebuffs) or nil }
end

function Z:ApplyPreset(id)
	local values = Z.PresetValues(id)
	if not values then return end
	local undo = {}
	for _, key in ipairs(PRESET_KEYS) do undo[key] = Z.db[key] end
	Z.presetUndo = undo
	Z.presetLast = id -- (« Appliqué : ... » sous les profils prêts)
	for key, value in pairs(values) do
		if key ~= "unreadable" then Z.db[key] = value end -- (une indication pour la légende, pas un réglage)
	end
	Z:Refresh()
	return true
end

function Z:UndoPreset()
	local undo = Z.presetUndo
	if not undo then return end
	Z.presetUndo = nil
	Z.presetLast = nil
	for key, value in pairs(undo) do Z.db[key] = value end
	Z:Refresh()
end

----------------------------------------------------------------------------------------------------
-- Préréglages Sobre, Standard, Complet (1.79.0, haut de l'Accueil) : un clic choisit ce qui s'affiche sur les cases,
-- jamais leur forme, taille, placement ou couleurs, ni les clics, listes, annonces et sons. Une seule table : ce qui
-- s'écarte de l'installation. Un réglage absent d'une colonne y garde sa valeur d'installation (Z.defaults) ;
-- Standard n'en écarte aucun. Seulement des réglages qui suivent le profil (jamais Z.notInProfile) : un clic ne
-- change que le profil en cours. Le préréglage en cours n'est pas enregistré : il se lit dans les réglages.
----------------------------------------------------------------------------------------------------
Z.displays = {
	{ "SOBER", "Sobre", { overhealWarn = false, healLanding = false, hotPrediction = false, hotPending = false,
		channelMark = false, fiveSecondRule = false, manaEdge = 0, threatGlow = 0, showLeader = false } },
	{ "STANDARD", "Standard", {} },
	{ "FULL", "Complet", { absorbText = true, otherHots = true, showTarget = true, hitMark = true, castOnMe = true,
		castTarget = true, castCC = true, ccFirst = true, locShow = true, locHealer = true, charmShow = true,
		defStyle = "SPLIT", manaCost = "BAR" } },
}

-- Les valeurs d'un préréglage : tous les réglages de la table, ceux d'un autre préréglage compris
function Z.DisplayValues(id)
	local own
	for _, display in ipairs(Z.displays) do
		if display[1] == id then own = display[3] end
	end
	if not own then return end
	local values = {}
	for _, display in ipairs(Z.displays) do
		for key in pairs(display[3]) do values[key] = Z.defaults[key] end
	end
	for key, value in pairs(own) do values[key] = value end
	return values
end

local function Holds(values)
	for key, value in pairs(values) do
		if Z.db[key] ~= value then return false end
	end
	return true
end

-- Le préréglage en cours, ou nil : les réglages du joueur ne sont aucun des trois
function Z.DisplayNow()
	for _, display in ipairs(Z.displays) do
		if Holds(Z.DisplayValues(display[1])) then return display[1] end
	end
end

-- « Revenir » rend les réglages d'avant : essayer les trois à la suite garde ceux du départ. Oublié quand un profil,
-- un import ou une remise à zéro change les réglages (Z.displayUndo = nil).
function Z:ApplyDisplay(id)
	local values = Z.DisplayValues(id)
	if not values then return end
	if not (Z.displayUndo and Z.DisplayNow()) then
		local undo = {}
		for key in pairs(values) do undo[key] = Z.db[key] end
		Z.displayUndo = undo
	end
	for key, value in pairs(values) do Z.db[key] = value end
	Z:Refresh()
	return true
end

function Z.CanUndoDisplay()
	return Z.displayUndo ~= nil and not Holds(Z.displayUndo)
end

function Z:UndoDisplay()
	if not Z.CanUndoDisplay() then return end
	for key, value in pairs(Z.displayUndo) do Z.db[key] = value end
	Z.displayUndo = nil
	Z:Refresh()
end

----------------------------------------------------------------------------------------------------
-- Mes profils (#24) : mes réglages d'apparence enregistrés sous un nom. Les clics, les macros, les listes et les
-- annonces n'en font pas partie (Z.notInProfile, Core.lua) : ils restent les mêmes quel que soit le profil.
-- Le profil en cours est enregistré tout seul avant d'en changer et à la déconnexion : ce que l'on règle pendant
-- qu'il est actif lui appartient.
-- Profils automatiques : pour 5, 10, 20 et 40 joueurs et en champ de bataille (#44), le profil voulu, pour
-- chaque spécialisation. La seconde spécialisation reprend le choix de la première quand rien n'est choisi
-- pour elle ; en champ de bataille sans choix, la règle de la taille du groupe s'applique. Le changement
-- se fait sans /reload, à la fin du combat si besoin.
-- Un profil par taille de champ de bataille (1.71.0, réglage bgSizes) : 10, 15 ou 40 par camp, lue dès l'entrée ; ses
-- lignes se règlent dans le chapitre Champ de bataille, la ligne « Champ de bataille » de Profils se cache alors.
-- Copie d'une partie (#44) : les réglages d'un chapitre des options (Disposition, Apparence, Vie et portée, Mes
-- soins, Affaiblissements, Joueurs, Buffs et répartition, Alertes) d'un profil vers un autre. La partie d'un réglage est le chapitre où il se règle
-- (Z.TabOfSetting, Options.lua) : un nouveau réglage suit tout seul son chapitre.
----------------------------------------------------------------------------------------------------
local MAX_PROFILES, MAX_NAME = 20, 24
Z.profileSizes = { "5", "10", "20", "40", "BG" }
-- Un profil par taille de champ de bataille (réglage bgSizes, chapitre Champ de bataille) : « BG10 », « BG15 », « BG40 »
Z.battleProfileSizes = {}
for i, size in ipairs(Z.battleSizes) do Z.battleProfileSizes[i] = "BG" .. size end
Z.profileParts = { "Disposition", "Apparence", "Vie et portée", "Mes soins", "Affaiblissements", "Joueurs",
	"Buffs et répartition", "Alertes" }

local function InProfile(key)
	return Z.defaults[key] ~= nil and not Z.notInProfile[key]
end

-- Les réglages d'apparence du moment, copiés
local function Snapshot()
	local copy = {}
	for key in pairs(Z.defaults) do
		if InProfile(key) then
			local value = Z.db[key]
			copy[key] = type(value) == "table" and CopyTable(value) or value
		end
	end
	copy.places = CopyTable(Z.db.placement) -- lus seulement par LoadProfile et CopyProfileParts (C75)
	return copy
end

-- Placements d'un profil (C75). Profil d'avant la 1.67.3, sans eux : ceux du personnage dont il porte le nom
-- (Z:MakeCharProfile), sinon nil, et les miens ne changent pas.
local function ProfilePlaces(name)
	local places = Z.db.profiles[name].places
	if places == nil and name ~= Z.CharKey() then places = (Z.db.placements or {})[name] end
	return type(places) == "table" and places or nil
end

-- Une valeur d'un profil enregistré, contrôlée comme un réglage reçu : un profil d'une version plus ancienne ne
-- peut rien casser (choix disparu, nombre hors des limites).
local function Accept(key, value)
	local default = Z.defaults[key]
	if not InProfile(key) or type(value) ~= type(default) then return nil end
	if type(value) == "number" and Z.limits[key] then
		local limit = Z.limits[key]
		return math.max(limit[1], math.min(limit[2], value))
	end
	if Z.choices[key] then
		for _, choice in ipairs(Z.choices[key]) do
			if choice[1] == value then return value end
		end
		return nil
	end
	return type(value) == "table" and CopyTable(value) or value
end

-- Un nom de profil : 1 à 24 caractères, sans caractère de contrôle. Renvoie le nom nettoyé, ou nil.
function Z.ProfileName(text)
	text = Z.Trim(tostring(text or ""))
	local letters = #text:gsub("[\128-\191]", "") -- (une lettre accentuée, coréenne ou chinoise : plusieurs octets, comptée une fois)
	if letters == 0 or letters > MAX_NAME or text:find("[%z\1-\31\127]") then return nil end
	return text
end

-- Noms des profils, dans l'ordre alphabétique
function Z:ProfileNames()
	local names = {}
	for name in pairs(Z.db.profiles) do names[#names + 1] = name end
	table.sort(names)
	return names
end

-- Enregistre les réglages du moment sous ce nom (nouveau profil, ou remplacement). Renvoie true, ou false et la raison.
function Z:SaveProfile(text)
	local L = Z.L
	local name = Z.ProfileName(text)
	if not name then return false, L["Nom de profil vide ou trop long (24 caractères au plus)."] end
	if not Z.db.profiles[name] and #Z:ProfileNames() >= MAX_PROFILES then
		return false, (L["%d profils au plus : supprimez-en un d'abord."]):format(MAX_PROFILES)
	end
	Z.db.profiles[name] = Snapshot()
	Z.db.activeProfile = name
	return true, (L["Profil « %s » enregistré."]):format(name)
end

-- Les réglages d'un profil, contrôlés, copiés dans les réglages « db »
local function ApplyProfile(db, profile)
	for key, value in pairs(profile) do
		local accepted = Accept(key, value)
		if accepted ~= nil then db[key] = accepted end
	end
	-- C90 : un profil d'avant la 1.70.0 n'a pas de tailles gardées par forme ; celles du profil quitté ne le suivent pas
	if type(profile.shapeSizes) ~= "table" then db.shapeSizes = {} end
	-- (de même, un profil d'avant l'étape 42 ne garde pas le groupe caché ni les rangées du profil quitté)
	for _, key in ipairs({ "raidOnly", "groupWrap" }) do
		if profile[key] == nil then db[key] = Z.defaults[key] end
	end
end

-- Charge un profil. Le profil en cours garde d'abord ce qui a été réglé pendant qu'il était actif.
-- Chargé à la main, il apporte aussi ses placements (C75, décision de l'auteur du 12/12/2026) ; changé tout seul
-- (auto : taille du groupe, champ de bataille), les placements du personnage ne bougent pas.
function Z:LoadProfile(name, auto)
	local profile = Z.db.profiles[name]
	if not profile then return false end
	local active = Z.db.activeProfile
	if active ~= name and Z.db.profiles[active] then Z.db.profiles[active] = Snapshot() end
	local places = not auto and ProfilePlaces(name)
	ApplyProfile(Z.db, profile)
	Z.displayUndo = nil
	if places then Z.TakePlacements(places) end
	Z.db.activeProfile = name
	Z:Refresh()
	return true
end

-- Profil en cours propre à chaque personnage (C64) : LyoruneCharDB.activeProfile. La liste des profils reste commune
-- au compte. À la connexion, le personnage reprend son profil et ses réglages ; sans profil, il garde les réglages du
-- moment et n'écrit dans aucun profil (avant, un 2e personnage réécrivait le profil du 1er à sa déconnexion).
-- Z.db.activeProfile sert pendant la session, recopié dans le personnage à la déconnexion.
-- Passage (1re connexion depuis C64) : l'ancien profil du compte ne revient qu'au seul personnage connu (placements,
-- sans les anciennes clés « Prénom-Royaume » ni les placements d'un profil d'avant la 1.49.0), jamais à un autre par
-- erreur ; avec plusieurs personnages, son nom est gardé pour le message de MakeCharProfile.
local function KnownCharacters(db)
	local known = 0
	for key in pairs(db.placements or {}) do
		if (key ~= Z.oldCharKey or Z.charKey == Z.oldCharKey) and key:find(Z.PROFILE_PLACES, 1, true) ~= 1 then
			known = known + 1
		end
	end
	return known
end

function Z.LoadCharProfile(db, char)
	local name = char.activeProfile
	if name == nil then
		name = db.activeProfile
		if KnownCharacters(db) > 1 then
			if type(name) == "string" and db.profiles[name] then Z.formerProfile = name end
			name = ""
		end
	end
	local profile = type(name) == "string" and db.profiles[name]
	if profile then ApplyProfile(db, profile) else name = "" end
	db.activeProfile, char.activeProfile = name, name
end

-- Un personnage sans profil en reçoit un à son nom, une seule fois (C64, comme AceDB : chaque personnage garde ses
-- réglages sans rien faire). Fait à la connexion : le nom du personnage est sûr. Un profil quitté ensuite par le
-- joueur (« Aucun profil », réinitialisation) n'est pas recréé. Rien si Lyorune n'a pas démarré, si les profils
-- automatiques vont en choisir un, ni s'il ne resterait que deux places sur 20 (place gardée aux profils du joueur).
function Z:MakeCharProfile()
	local char = Z.char
	if not (char and Z.header) or char.profileMade then return end
	if Z.db.activeProfile ~= "" or (Z.db.autoProfile and Z:WantedProfile()) then char.profileMade = true return end
	local first = UnitName("player")
	if Z.IsSecret(first) or type(first) ~= "string" or first == "" then return end -- nom illisible : prochaine connexion
	char.profileMade = true
	local key = Z.CharKey()
	local name = Z.ProfileName(key) and not key:find("?", 1, true) and key or first
	if Z.db.profiles[name] or #Z:ProfileNames() >= MAX_PROFILES - 2 then return end -- jamais un profil remplacé
	if Z:SaveProfile(name) then
		char.activeProfile = name
		local L = Z.L
		local former = Z.formerProfile and Z.db.profiles[Z.formerProfile] and Z.formerProfile
		Z:Print(former and L["profil « %s » créé pour ce personnage : ses réglages lui restent propres. Votre profil « %s » reste dans la liste : chargez-le pour le reprendre."]:format(name, former)
			or L["profil « %s » créé pour ce personnage : ses réglages lui restent propres."]:format(name))
	end
	Z.formerProfile = nil
end

-- Partie d'un réglage du profil : le chapitre où il se règle. Ce qui n'est dans aucun de ces chapitres (forme,
-- bouton « Placer les éléments », mode performance du chapitre Général et aide) est rangé ici.
-- Le mode performance compte pour la taille du raid : il reste copié avec Disposition.
-- (flagMark : réglé dans Champ de bataille, chapitre sans partie à copier ; copié avec les autres repères du ciblage)
local OTHER_PART = { shape = "Apparence", cornerSpells = "Mes soins", perfMode = "Disposition", flagMark = "Joueurs" }

function Z.ProfilePart(key)
	if not InProfile(key) then return nil end
	return OTHER_PART[key] or (Z.TabOfSetting and Z.TabOfSetting(key)) or "Apparence"
end

-- Copie les parties choisies (parts.Disposition = true...) du profil « from » vers le profil « to ». Le profil en cours
-- est lu et changé en direct. Renvoie true et le message, ou false et la raison.
function Z:CopyProfileParts(from, to, parts)
	local L = Z.L
	local profiles, active = Z.db.profiles, Z.db.activeProfile
	if not (from and profiles[from] and to and profiles[to]) then return false, L["Choisissez deux profils enregistrés."] end
	if from == to then return false, L["Choisissez deux profils différents."] end
	local any = false
	for _, part in ipairs(Z.profileParts) do any = any or parts[part] == true end
	if not any then return false, L["Cochez au moins une partie à copier."] end
	local source = from == active and Snapshot() or profiles[from]
	local count = 0
	for key in pairs(Z.defaults) do
		local part = Z.ProfilePart(key)
		if part and parts[part] then
			local value = Accept(key, source[key])
			if value == nil then value = Accept(key, Z.defaults[key]) end -- absent d'un profil ancien : valeur d'origine
			if to == active then Z.db[key] = value else profiles[to][key] = value end
			count = count + 1
		end
	end
	-- les placements vont avec Apparence, où ils se règlent (C75)
	local places = parts.Apparence and (from == active and source.places or ProfilePlaces(from))
	if places then
		if to == active then Z.TakePlacements(places) else profiles[to].places = CopyTable(places) end
	end
	if to == active then
		Z.displayUndo = nil
		Z:Refresh()
	end
	return true, (L["%d réglages copiés de « %s » vers « %s »."]):format(count, from, to)
end

function Z:DeleteProfile(name)
	if not Z.db.profiles[name] then return false end
	Z.db.profiles[name] = nil
	if Z.db.activeProfile == name then Z.db.activeProfile = "" end
	for _, rules in pairs(Z.db.autoProfiles) do -- plus aucune règle ne mène à un profil disparu
		for size, wanted in pairs(rules) do
			if wanted == name then rules[size] = nil end
		end
	end
	return true
end

-- Joueurs prévus par l'instance de raid ou le champ de bataille où l'on est (5e réponse de GetInstanceInfo, jamais
-- secrète selon la documentation ; 10 au Goulet, relevé du 17/12/2026), sinon nil : hors instance, en donjon, ou quand
-- le jeu ne la donne pas encore (0 juste après l'entrée : relue une fois 2 secondes plus tard, voir Entered).
function Z.InstanceSize()
	local inside, kind = IsInInstance()
	if not inside or (kind ~= "raid" and kind ~= "pvp") then return nil end
	local ok, _, _, _, _, most = pcall(GetInstanceInfo)
	if ok and not Z.IsSecret(most) and type(most) == "number" and most > 5 then return most end
end

-- Taille du groupe, en palier : « 5 » seul ou en groupe, puis « 10 », « 20 » ou « 40 » selon le raid. Profil dès
-- l'entrée (réglage zoneProfile, 1.72.0) : en raid, la taille prévue par l'instance plutôt que les joueurs déjà
-- arrivés, sans liste de cartes ; hors d'un groupe de raid, rien ne change (seul dans un ancien raid : « 5 »).
function Z.GroupSize()
	if not IsInRaid() then return "5" end
	local members = Z.db and Z.db.zoneProfile and Z.InstanceSize() or GetNumGroupMembers()
	return members <= 10 and "10" or members <= 20 and "20" or "40"
end

-- Combat entre joueurs : « BG » en champ de bataille, sinon nil. WoW Forever n'a pas d'arène JcJ (1.44.0, choix
-- de l'auteur : rien n'est promis pour elle) ; si le jeu en ouvre une, elle compte comme un champ de bataille.
function Z.PvPKind()
	local _, kind = IsInInstance()
	return (kind == "pvp" or kind == "arena") and "BG" or nil
end

-- Match JcJ en cours (restriction « PvPMatch » du jeu) : buffs cachés et messages entre addons bloqués tout le
-- match, même hors combat. Réponse secrète : on la prend pour un match (le jeu cache quelque chose).
function Z.RestrictionActive(name)
	local R, types = C_RestrictedActions, Enum and Enum.AddOnRestrictionType
	local kind = types and types[name]
	if not (R and R.IsAddOnRestrictionActive and kind ~= nil) then return false end
	local ok, active = pcall(R.IsAddOnRestrictionActive, kind)
	if not ok then return false end
	if Z.IsSecret(active) then return true end
	return active == true
end

function Z.InPvPMatch()
	return Z.RestrictionActive("PvPMatch")
end

-- Taille d'un champ de bataille, en palier de Z.battleSizes (10, 15, 40) : celle que le jeu prévoit pour l'instance,
-- dès l'entrée (5e réponse de GetInstanceInfo ; 10 au Goulet, relevé du 17/12/2026), sinon le nombre de joueurs du
-- groupe. Aucune liste de cartes : un nouveau champ de bataille marche tout seul. size : un nombre de joueurs donné
-- (frise des options) au lieu de la partie en cours.
function Z.BattleSize(size)
	local count = tonumber(size)
	if not count then
		count = Z.InstanceSize() or GetNumGroupMembers()
	end
	for _, step in ipairs(Z.battleSizes) do
		if count <= step then return step end
	end
	return Z.battleSizes[#Z.battleSizes]
end

-- Ligne des profils d'un champ de bataille : « BG15 » avec un profil par taille, sinon pvp tel quel (« BG », ou nil
-- hors champ de bataille). size : un nombre de joueurs donné (frise des options) au lieu de la partie en cours.
function Z.BattleRow(pvp, size)
	if pvp and Z.db.bgSizes then return pvp .. Z.BattleSize(size) end
	return pvp
end

-- Une ligne des profils propre aux champs de bataille (« BG », « BG10 »...)
function Z.IsBattleRow(size)
	return type(size) == "string" and size:find("^BG") ~= nil
end

-- Où l'on est, pour les profils automatiques : la ligne du champ de bataille, sinon la taille du groupe
function Z.Situation()
	return Z.BattleRow(Z.PvPKind()) or Z.GroupSize()
end

-- Nom lisible d'une situation : « 20 joueurs », « champ de bataille », « champ de bataille de 15 »
function Z.SituationLabel(size)
	local L = Z.L
	if size == "BG" then return L["champ de bataille"] end
	local battle = type(size) == "string" and size:match("^BG(%d+)$")
	if battle then return (L["champ de bataille de %s"]):format(battle) end
	return (L["%s joueurs"]):format(size)
end

-- Règles d'une spécialisation (1 ou 2), créées au besoin
function Z:ProfileRules(group)
	local set = (group or 1) > 1 and Z.class .. group or Z.class
	Z.db.autoProfiles[set] = Z.db.autoProfiles[set] or {}
	return Z.db.autoProfiles[set]
end

-- Le profil voulu maintenant, ou nil (aucun choix : on garde les réglages du moment)
-- Ordre : ma spécialisation puis la 1re, d'abord pour le champ de bataille, puis pour la taille du groupe.
-- Un profil par taille de champ de bataille (bgSizes) : la ligne de sa taille (« BG15 ») à la place de « BG ».
-- size (et pvp, « BG » ou nil ; battle, joueurs par camp) : pour cette situation au lieu de celle du moment (frise
-- d'une soirée des options)
function Z:WantedProfile(size, pvp, battle)
	local group, rules = Z:SpecGroup(), Z.db.autoProfiles
	local own, first = group > 1 and rules[Z.class .. group], rules[Z.class]
	local live = not size
	if live then size, pvp = Z.GroupSize(), Z.PvPKind() end
	pvp = Z.BattleRow(pvp, not live and (battle or size) or nil)
	for _, size in ipairs({ pvp or false, size }) do
		if size then
			for _, set in ipairs({ own or false, first or false }) do
				local name = set and set[size]
				if name and Z.db.profiles[name] then return name end
			end
		end
	end
end

-- Fait fn() comme si le profil name était en cours, changé tout seul (les placements du personnage ne bougent pas),
-- sans le charger : aperçu d'un profil par taille dans les options. Les réglages et les calculs gardés des vraies
-- cases sont rendus aussitôt, même si fn échoue (comme Z.WithShape, Themes.lua). fn ne fait que dessiner.
function Z.WithProfile(name, fn)
	local profile, db = Z.db.profiles[name], Z.db
	if not profile then return fn() end
	local saved = {}
	for key in pairs(Z.defaults) do
		if InProfile(key) then saved[key] = db[key] end
	end
	local kept, keptShrink = Z.SwapPlacementRanges(nil), Z.SwapShrink(nil)
	-- (sorts de la rangée et affaiblissements toujours montrés : comptés selon des réglages du profil)
	local count, shown, off = Z.rowCountCache, Z.shownCache, Z.shownOffCache
	Z.rowCountCache, Z.shownCache, Z.shownOffCache = nil, nil, nil
	local ok, err = pcall(function()
		ApplyProfile(db, profile)
		Z.RaiseCell() -- (comme Z:Refresh après un vrai chargement)
		fn()
	end)
	for key, value in pairs(saved) do db[key] = value end
	Z.rowCountCache, Z.shownCache, Z.shownOffCache = count, shown, off
	Z.SwapPlacementRanges(kept)
	Z.SwapShrink(keptShrink)
	if not ok then error(err, 0) end
end

-- Un profil par taille en un clic : ce qui serait fait, { taille, nom, relié } pour chaque taille de groupe sans profil
-- (pour ma spécialisation), et combien de places manquent (0 : tout tient). Le nom dit ma classe, car les règles sont
-- par classe et la liste des profils commune au compte. Un profil de ce nom qui ne sert à aucune taille (préparé, puis
-- « Annuler mes changements ») est relié tel quel (3e valeur) ; s'il sert ailleurs, un numéro : jamais remplacé.
function Z:SizeProfilePlan()
	local L, plan, new, used = Z.L, {}, 0, {}
	for _, set in ipairs({ Z.class, Z.class .. 2 }) do
		for _, name in pairs(Z.db.autoProfiles[set] or {}) do used[name] = true end
	end
	local class = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[Z.class] or UnitClass("player")
	for _, size in ipairs(Z.groupSizes) do
		if not Z:WantedProfile(tostring(size)) then
			local short = L["%d joueurs"]:format(size)
			local base = class .. " " .. short
			if not Z.ProfileName(base .. " 20") then base = short end -- (nom de classe trop long)
			local name, n = base, 1
			while Z.db.profiles[name] and used[name] do n = n + 1 name = base .. " " .. n end
			local linked = Z.db.profiles[name] ~= nil
			if not linked then new = new + 1 end
			plan[#plan + 1] = { size, name, linked }
		end
	end
	return plan, new > 0 and math.max(0, #Z:ProfileNames() + new - MAX_PROFILES) or 0
end

-- Crée ces profils avec mes réglages du moment et les relie à leur taille : tous ou aucun. Reliés à la première
-- spécialisation, que la seconde reprend. Sans placements : charger l'un d'eux à la main garde ceux du personnage.
-- Renvoie le nombre de tailles servies, ou nil si rien n'est fait.
function Z:MakeSizeProfiles()
	local plan, short = Z:SizeProfilePlan()
	if #plan == 0 or short > 0 then return nil end
	local rules = Z:ProfileRules(1)
	for _, entry in ipairs(plan) do
		if not entry[3] then
			local copy = Snapshot()
			copy.places = nil
			Z.db.profiles[entry[2]] = copy
		end
		rules[tostring(entry[1])] = entry[2]
	end
	Z:CheckAutoProfile()
	return #plan
end

-- Appelé quand le groupe change de taille, à la connexion et au changement de spécialisation
function Z:CheckAutoProfile()
	if not (Z.header and Z.db.autoProfile) then return end
	local name = Z:WantedProfile()
	if not name or name == Z.db.activeProfile then return end
	Z:Safe("profile", function()
		local wanted = Z:WantedProfile() -- le groupe a pu changer encore pendant le combat
		if wanted and wanted ~= Z.db.activeProfile and Z:LoadProfile(wanted, true) then
			Z:Print((Z.L["profil « %s » appliqué (%s)."]):format(wanted, Z.SituationLabel(Z.Situation())))
			if Z.RefreshProfiles then Z.RefreshProfiles() end
		end
	end)
end

do
	local lastSize
	-- Rien à faire tant que la situation ne change pas (palier du groupe, entrée ou sortie d'un champ de bataille)
	local function Changed()
		local size = Z.Situation()
		if size == lastSize then return end
		lastSize = size
		Z:CheckAutoProfile()
	end
	-- Entrée dans une zone. Profil dès l'entrée : juste après l'entrée, le jeu peut encore répondre 0 joueur prévu ; une
	-- seule relecture, 2 secondes plus tard (une par entrée, jamais de boucle)
	local waiting
	local function Entered()
		Changed()
		if waiting or not (Z.db and Z.db.zoneProfile) then return end
		local inside, kind = IsInInstance()
		if inside and (kind == "raid" or kind == "pvp") and not Z.InstanceSize() then
			waiting = true
			C_Timer.After(2, function() waiting = nil Changed() end)
		end
	end
	Z:OnRosterSettled(Changed) -- palier lu une fois le groupe stable : un seul changement de profil par rafale (C17)
	Z:On("PLAYER_ENTERING_WORLD", Entered)
	Z:On("ZONE_CHANGED_NEW_AREA", Changed)
	Z:On("PLAYER_LOGIN", function()
		Z:MakeCharProfile()
		lastSize = Z.Situation()
		Z:CheckAutoProfile()
	end)
	for _, event in ipairs({ "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED" }) do
		Z:On(event, function() Z:CheckAutoProfile() end)
	end
	-- Ce qui a été réglé pendant la session reste dans le profil en cours
	Z:On("PLAYER_LOGOUT", function()
		if Z.db and Z.db.profiles[Z.db.activeProfile] then Z.db.profiles[Z.db.activeProfile] = Snapshot() end
		if Z.db and Z.char then Z.char.activeProfile = Z.db.activeProfile end -- C64 : propre au personnage
	end)
end
