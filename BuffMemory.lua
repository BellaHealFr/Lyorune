-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - BuffMemory.lua : buffs manquants là où le jeu cache les buffs aux addons (champ de bataille, arène,
-- rencontre de boss), même hors combat.
-- Trois sources, de la plus sûre à la moins sûre :
--   1. un buff que le jeu laisse lisible (certains sorts ne sont jamais secrets) se lit directement, partout ;
--   2. le dernier état lu de chaque joueur, mis à jour à chaque lecture et photographié juste avant qu'une
--      restriction ne s'applique (le jeu prévient : état « Activating », les auras se lisent encore) ;
--   3. mes propres sorts réussis (clic sur une case, sur le panneau, macro, cible : tous), retenus pour leur durée.
-- Le tout par identifiant de joueur (en champ de bataille, l'ordre du raid change sans cesse), oublié à la mort
-- (au cimetière, le buff est proposé de nouveau) et gardé après un /reload. Un buff inconnu compte comme absent :
-- mieux vaut le proposer une fois de trop que jamais. Aucune boucle : Auras.lua relit une case à la fin d'un buff.
-- Valable partout où le jeu cache les buffs.

local _, Z = ...
local issecret = Z.IsSecret

local DEFAULT_DURATION = 600 -- durée d'un buff jamais lu hors restriction : 10 minutes
local NO_END = 6 * 3600      -- un buff sans fin (aura de paladin) compte pour une soirée entière
local SENT_WINDOW = 15       -- un sort annoncé (UNIT_SPELLCAST_SENT) qui réussit plus tard ne compte plus

local seen = {}   -- seen[joueur][nom du buff] = fin (GetTime) : buffs de tout le monde
local mine = {}   -- mine[joueur][nom du buff] = fin : mes buffs (bénédictions, auras, buffs uniques)
local readable = {} -- readable[numéro] = vrai / faux : le jeu le laisse lisible maintenant (vidé à chaque restriction)
local deaths = {} -- deaths[joueur] = nombre de morts vues depuis le chargement

-- Le joueur, par son identifiant (sinon l'unité, quand l'identifiant est secret). Aussi pour mes soins sur la
-- durée (Hots.lua).
local function Key(unit)
	local ok, guid = pcall(UnitGUID, unit)
	if ok and guid and not issecret(guid) then return guid end
	return unit
end
Z.PlayerKey = Key

-- Durée lue une fois sur une aura lisible (nil : jamais lue)
local function Learned(name)
	local known = Z.db and Z.db.buffDurations and Z.db.buffDurations[name]
	return type(known) == "number" and known > 0 and known or nil
end

-- Durée d'un buff de ma liste : celle déjà lue, sinon celle de sa ligne (Data.lua), sinon dix minutes. Une aura de
-- paladin et un aspect n'ont pas de fin.
local function Duration(name, check)
	if check and check.aura then return NO_END end
	return Learned(name) or check and check.duration or DEFAULT_DURATION
end

-- Le jeu cache-t-il les buffs maintenant ? (combat, boss, match JcJ)
function Z.AurasHidden()
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
	if issecret(secret) then return true end
	return secret == true
end

-- Une restriction qui cache les buffs même hors combat est-elle en place (match JcJ, boss, clé) ? Là, une liste
-- d'auras vide ou sans secret ne prouve rien : selon la version, le jeu rend des noms secrets, une erreur ou une
-- liste vide (C15). Réponse secrète : on la prend pour une restriction.
-- Réponse gardée le temps d'une image : en champ de bataille, beaucoup de cases se relisent ensemble.
local RESTRICTING = { "Encounter", "ChallengeMode", "PvPMatch" }
local restrictedAt, restricted
function Z.AurasRestricted()
	local now = GetTime()
	if restrictedAt ~= now then
		restrictedAt, restricted = now, false
		for _, name in ipairs(RESTRICTING) do
			if Z.RestrictionActive(name) then restricted = true break end
		end
	end
	return restricted
end

-- Ce buff de ma liste reste-t-il lisible malgré la restriction ? Tous ses numéros doivent l'être : alors son
-- absence est sûre (il serait dans la liste du jeu, nom lisible).
function Z.BuffReadable(check)
	if not (C_Secrets and C_Secrets.ShouldSpellAuraBeSecret) then return false end
	for _, id in ipairs(check.ids or { check.id }) do
		local known = readable[id]
		if known == nil then
			local ok, secret = pcall(C_Secrets.ShouldSpellAuraBeSecret, id)
			known = ok and not issecret(secret) and secret == false
			readable[id] = known
		end
		if not known then return false end
	end
	return true
end

-- Durée vue sur une aura lisible : retenue pour les lieux où rien ne se lit (LyoruneDB, par nom du buff)
local function Learn(name, duration)
	if issecret(duration) or type(duration) ~= "number" or duration <= 0 then return end
	Z.db.buffDurations = Z.db.buffDurations or {}
	if Z.db.buffDurations[name] ~= duration then Z.db.buffDurations[name] = duration end
end

local function EndOf(aura)
	local expires = aura.expirationTime
	if issecret(expires) or type(expires) ~= "number" then return nil end
	if expires == 0 then return GetTime() + NO_END end
	return expires
end

-- Ce que la lecture d'une case vient de trouver (lisible) : names = noms suivis, list = auras du jeu.
-- own = vrai pour mes auras (filtre HELPFUL|PLAYER). Un nom suivi absent de la liste est effacé. Une liste dont un
-- nom est secret ne dit pas tout : la mémoire reste telle quelle.
function Z.NoteBuffs(unit, list, names, own)
	for i = 1, #list do
		if issecret(list[i].name) then return end
	end
	local key = Key(unit)
	local store = own and mine or seen
	local found = store[key]
	if found then
		-- un buff là dont le jeu cache l'heure de fin (donjon, C20) : le souvenir de mon sort reste
		local kept
		for i = 1, #list do
			local name = list[i].name
			if names[name] and issecret(list[i].expirationTime) then
				kept = kept or {}
				kept[name] = true
			end
		end
		for name in pairs(names) do
			if not (kept and kept[name]) then found[name] = nil end
		end
	end
	for i = 1, #list do
		local aura = list[i]
		local name = aura.name
		if not issecret(name) and names[name] then
			local ends = EndOf(aura)
			if ends then
				found = found or {}
				store[key] = found
				found[name] = math.max(found[name] or 0, ends)
				Learn(name, aura.duration)
			end
		end
	end
end

-- Secondes avant de proposer de nouveau ce buff d'après la mémoire (nil : rien de su). Même règle que la
-- lecture : ce qui reste, moins le seuil « buffRenew », plafonné au quart de sa durée. sure : seulement si la vraie
-- durée du buff a déjà été lue (buff là mais fin cachée : une durée devinée le proposerait à tort). check : sa ligne.
function Z.BuffMemoryLeft(unit, name, own, now, margin, sure, check)
	local found = (own and mine or seen)[Key(unit)]
	local ends = found and found[name]
	if not ends then return nil end
	if sure and not Learned(name) then return nil end
	-- toujours là après la fin retenue : quelqu'un l'a relancé (fin cachée, rien de plus à savoir)
	if sure and ends <= now then return nil end
	if margin > 0 then margin = math.min(margin, Duration(name, check) * 0.25) end
	return ends - now - margin
end

-- Mes buffs uniques retenus sur ce joueur (ceux qui durent encore), comme FindMyUniques : « nom,nom » ou nil
-- absent : noms dont l'absence est sûre (lue dans une vraie liste), jamais repris de la mémoire. Rend aussi les
-- secondes avant la fin du plus proche, pour relire la case à ce moment-là (C29).
function Z.UniquesInMemory(unit, absent)
	local found = mine[Key(unit)]
	if not found then return nil end
	local now, list, soonest = GetTime(), nil, nil
	for _, check in ipairs(Z.uniqueChecks or {}) do
		local ends = found[check.name]
		if ends and ends > now and not (absent and absent[check.name]) then
			list = (list and list .. "," or "") .. check.name
			soonest = math.min(soonest or math.huge, ends - now)
		end
	end
	return list, soonest
end

-- Un joueur mort perd ses buffs : la mémoire aussi (appelé par Frames.lua, qui voit la mort même en combat)
function Z.ForgetBuffs(unit)
	local key = Key(unit)
	seen[key], mine[key], deaths[key] = nil, nil, (deaths[key] or 0) + 1
	if Z.ForgetAside then Z.ForgetAside(unit) end -- refus du jeu oublié aussi (Buffs.lua, C30)
	if Z.ForgetHots then Z.ForgetHots(unit) end -- mes soins sur la durée aussi (Hots.lua)
end

-- Nombre de morts de ce joueur : une mort après une lecture efface, en combat, les buffs lus avant (Auras.lua, C31)
function Z.BuffDeaths(unit)
	return deaths[Key(unit)] or 0
end

----------------------------------------------------------------------------------------------------
-- Mes sorts réussis
----------------------------------------------------------------------------------------------------

-- Nom de buff de ma liste lancé : la ligne qui le suit, et s'il s'agit de la version de groupe ou d'un buff à moi
-- seul (bénédiction, aura, buff unique) ; puis s'il touche toute la classe de la cible (bénédiction supérieure)
local function Watched(name)
	for _, check in ipairs(Z.buffChecks or {}) do
		if check.groupSpell == name then return check, true end
		if check.names[name] then return check, false, check.blessing or check.aura, check.covers ~= nil and check.covers[name] ~= nil end
	end
	for _, check in ipairs(Z.uniqueChecks or {}) do
		if check.name == name then return check, false, true end
	end
end

-- Cases des joueurs à qui le buff revient : la cible, ou pour la version de groupe tout son groupe, ou tout le raid
-- quand elle touche le raid (raid = true, C58), ou toute sa classe (whole), vivants et à portée (familiers à part)
local function Receivers(target, spell, group, raid, whole)
	if not (group or whole) then return { target, [target] = true } end
	local units, sub = {}, Z.BuffSubGroup(target)
	local class = whole and select(2, UnitClass(target))
	if whole and (not class or issecret(class)) then return { target, [target] = true } end
	local function SameClass(unit)
		local other = select(2, UnitClass(unit))
		return not issecret(other) and other == class
	end
	for _, b in ipairs(Z.buttons or {}) do
		local unit = b.unit
		local g = unit and Z.BuffSubGroup(unit)
		local inGroup
		if whole then inGroup = g and g > 0 and SameClass(unit) else inGroup = g and (raid and sub > 0 and g > 0 or g == sub) end
		if inGroup and not b.extra and not b.dead and not units[unit] then
			if unit == target or not Z.BuffAway(unit, spell) then
				units[unit] = true
				units[#units + 1] = unit
			end
		end
	end
	if #units == 0 then units[1], units[target] = target, true end
	return units
end

local function Remember(target, name)
	local check, group, own, whole = Watched(name)
	local ends = GetTime() + Duration(name, check)
	local units = Receivers(target, name, group, check and check.raid, whole)
	for _, unit in ipairs(units) do
		local key = Key(unit)
		seen[key] = seen[key] or {}
		seen[key][name] = ends
		if own then
			mine[key] = mine[key] or {}
			mine[key][name] = ends
		end
		if unit == "player" and Z.hiddenSelf then Z.QueueAuras(Z.hiddenSelf) end
	end
	-- leurs cases relues, en un seul passage sur les cases (et non un par joueur)
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and units[b.unit] then Z.QueueAuras(b) end
	end
	Z:QueueBuffPanel()
end

-- Le nom annoncé par le jeu (UNIT_SPELLCAST_SENT) est-il celui du joueur de cette unité ? Sur WoW Forever, les
-- personnages ont un prénom et un nom de famille : UnitName les rend à part (le second résultat, ailleurs le
-- royaume), parfois joints par un tiret, et l'annonce dit « Prénom Nom » ; ailleurs, l'annonce peut porter le
-- royaume (« Nom-Royaume »). Comparés sans espaces ni tirets. Rend 2 : nom complet identique ; 1 : le jeu ne rend
-- que le prénom et l'annonce commence par lui (à garder seulement s'il est seul) ; 0 : non.
local function Compact(text) return (text:gsub("[%- \t\r\n]+", "")) end
local function NameMatch(target, unit)
	if issecret(target) or type(target) ~= "string" or target == "" then return 0 end
	local first, second = UnitName(unit)
	if issecret(first) or issecret(second) or type(first) ~= "string" or first == "" then return 0 end
	if type(second) ~= "string" then second = "" end
	if Compact(target) == Compact(first .. second) then return 2 end
	-- un seul des deux noms connu : l'annonce plus longue que le prénom rendu, ou l'annonce au prénom seul
	if second == "" and target:match("^([^%- \t\r\n]+)[%- \t\r\n]") == first then return 1 end
	if target == first then return 1 end
	return 0
end
Z.NameMatch = NameMatch

-- Joueur d'après le nom donné par le jeu : moi, sinon sa case (nom complet d'abord ; un seul nom connu : seulement
-- si personne d'autre ne peut le porter, ma cible, ma focalisation et le joueur survolé compris, même sans case)
local function UnitNamed(target)
	if issecret(target) or type(target) ~= "string" or target == "" then return nil end
	local loose, looseKey, many
	local function Check(unit, onlyCount)
		local found = NameMatch(target, unit)
		if found == 2 and not onlyCount then return true end
		if found > 0 then
			local key = Key(unit)
			if looseKey and looseKey ~= key then many = true end
			if not onlyCount then loose = loose or unit end
			looseKey = looseKey or key
		end
	end
	if Check("player") then return "player" end
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and not b.extra and Check(b.unit) then return b.unit end
	end
	if not loose then return nil end
	for _, unit in ipairs({ "target", "focus", "mouseover" }) do
		local exists = UnitExists(unit)
		if not issecret(exists) and exists then Check(unit, true) end
	end
	if not many then return loose end
end
Z.UnitNamed = UnitNamed -- (Comm.lua : le mort que je relève)

-- Qui reçoit mon sort annoncé par le jeu (UNIT_SPELLCAST_SENT, au moment at) : le joueur nommé, sinon le dernier
-- clic sur ce buff (Buffs.lua), sinon la case cliquée à ce moment (Frames.lua, seulement avec at : à appeler à la
-- réussite du sort, la case cliquée n'est notée qu'après le lancement), sinon moi quand le jeu ne donne aucune
-- cible (sort sur soi). nil : cible nommée mais illisible (secrète), sans clic pour la retrouver.
-- Partagé avec mes soins sur la durée (Hots.lua).
function Z.CastReceiver(target, name, at)
	local unit = UnitNamed(target) or (Z.LastBuffTry and Z.LastBuffTry(name)) or (at and Z.ClickedUnit and Z.ClickedUnit(at))
	if unit then return unit end
	if not issecret(target) and (target == nil or target == "") then return "player" end
end

local sent -- le dernier buff de ma liste annoncé : { name, unit, guid, at }

local function SpellName(id)
	if not id or issecret(id) then return nil end
	local name = C_Spell.GetSpellName(id)
	return name and not issecret(name) and name or nil
end

local castFrame = CreateFrame("Frame")
castFrame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
castFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
castFrame:SetScript("OnEvent", function(_, event, ...)
	Z:Try("mémoire des buffs", function(...)
		if event == "UNIT_SPELLCAST_SENT" then
			local _, target, guid, id = ...
			local name = SpellName(id)
			local check, _, _, whole
			if name then check, _, _, whole = Watched(name) end
			if not check then sent = nil return end
			-- sans nom de cible lisible : le dernier clic sur ce buff, sinon moi (sort sur soi, version de groupe)
			-- (bénédiction supérieure : jamais moi au hasard, toute ma classe serait crue bénie ; la case cliquée le
			-- dira à la réussite du sort, sinon rien n'est retenu)
			local unit = Z.CastReceiver(target, name) or (not whole and "player" or nil)
			sent = { name = name, unit = unit, target = target, guid = guid, at = GetTime() }
		else
			local _, guid, id = ...
			local s = sent
			if not s or GetTime() - s.at > SENT_WINDOW or SpellName(id) ~= s.name then return end
			if guid and s.guid and not issecret(guid) and not issecret(s.guid) and guid ~= s.guid then return end
			sent = nil
			local unit = s.unit or Z.CastReceiver(s.target, s.name, s.at)
			if unit then Remember(unit, s.name) end
		end
	end, ...)
end)

----------------------------------------------------------------------------------------------------
-- Photo avant une restriction, message, /reload
----------------------------------------------------------------------------------------------------

-- Juste avant la restriction, tout se lit encore : l'état de chaque joueur est retenu (noms suivis : Data.lua,
-- Z.buffNames pour tout le monde, Z.ownNames pour mes bénédictions, auras et buffs uniques)
local function Snapshot()
	local all, own = Z.buffNames or {}, Z.ownNames or {}
	if not next(all) and not next(own) then return end
	local done = {}
	local function Read(unit)
		if done[unit] then return end
		done[unit] = true
		local ok, list = pcall(C_UnitAuras.GetUnitAuras, unit, "HELPFUL", 40)
		if ok and list then Z.NoteBuffs(unit, list, all, false) end
		if next(own) then
			local ok2, list2 = pcall(C_UnitAuras.GetUnitAuras, unit, "HELPFUL|PLAYER", 16)
			if ok2 and list2 then Z.NoteBuffs(unit, list2, own, true) end
		end
	end
	Read("player")
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and not b.extra and UnitExists(b.unit) then Read(b.unit) end
	end
end

local HIDING = {} -- restrictions qui cachent les buffs même hors combat
local told = {}   -- message déjà donné pour cette restriction

Z:On("ADDON_RESTRICTION_STATE_CHANGED", function(kind, state)
	local types, states = Enum.AddOnRestrictionType, Enum.AddOnRestrictionState
	if not (types and states) then return end
	if not next(HIDING) then
		for _, name in ipairs(RESTRICTING) do
			if types[name] then HIDING[types[name]] = name end
		end
	end
	wipe(readable) -- ce que le jeu laisse lire change avec chaque restriction, combat compris
	if not HIDING[kind] then return end
	if state == states.Activating then
		Snapshot()
		-- une fois par match ou par clé : dire pourquoi le panneau ne sait plus tout
		if HIDING[kind] ~= "Encounter" and not told[kind] and Z.db.buffPanel and #(Z.buffChecks or {}) > 0 then
			told[kind] = true
			Z:Print(Z.L["buffs cachés par le jeu ici : Lyorune retient vos propres buffs, pas ceux des autres joueurs."])
		end
	elseif state == states.Active or state == states.Inactive then
		-- en place : chaque case passe en mode mémoire (photo, mes sorts, inconnu = absent) ; finie : tout se relit
		if state == states.Inactive then told[kind] = nil end
		restrictedAt = nil
		for _, b in ipairs(Z.buttons or {}) do Z.QueueAuras(b) end
		if Z.hiddenSelf then Z.QueueAuras(Z.hiddenSelf) end
	end
end)

-- /reload en plein match : la mémoire passe de l'autre côté (l'horloge du jeu continue pendant un /reload ; un
-- redémarrage la remet à zéro, ce que l'heure réelle permet de voir)
Z:On("PLAYER_LOGOUT", function()
	if not Z.char then return end
	Z.char.buffMemory = (next(seen) or next(mine)) and { at = GetTime(), wall = time(), seen = seen, mine = mine } or nil
end)

Z:On("PLAYER_LOGIN", function()
	local saved = Z.char and Z.char.buffMemory
	if not saved then return end
	Z.char.buffMemory = nil
	if type(saved.at) ~= "number" or type(saved.wall) ~= "number" then return end
	if math.abs((GetTime() - saved.at) - (time() - saved.wall)) > 30 then return end
	local now = GetTime()
	for store, from in pairs({ [seen] = saved.seen, [mine] = saved.mine }) do
		for key, spells in pairs(type(from) == "table" and from or {}) do
			for name, ends in pairs(type(spells) == "table" and spells or {}) do
				if type(ends) == "number" and ends > now then
					store[key] = store[key] or {}
					store[key][name] = ends
				end
			end
		end
	end
end)

----------------------------------------------------------------------------------------------------
-- /lyorune buffs : ce que le jeu laisse lire ici, et ce que Lyorune retient
----------------------------------------------------------------------------------------------------
function Z:BuffsCommand()
	local L = Z.L
	local hidden = Z.AurasHidden()
	Z:Print(hidden and L["buffs : cachés par le jeu ici (mémoire de vos sorts)."] or L["buffs : lisibles ici."])
	local checks = {}
	for _, check in ipairs(Z.buffChecks or {}) do checks[#checks + 1] = check end
	for _, check in ipairs(Z.uniqueChecks or {}) do checks[#checks + 1] = check end
	if #checks == 0 then
		Z:Print(L["aucun buff de votre classe à surveiller."])
		return
	end
	for _, check in ipairs(checks) do
		local readableHere = not hidden or Z.BuffReadable(check)
		local known = Learned(check.spell) or check.duration
		local duration = check.aura and L["sans fin"] or known and L["%d min"]:format(math.floor(known / 60 + 0.5)) or L["durée inconnue (10 min)"]
		Z:Print(("%s : %s, %s"):format(check.spell, readableHere and L["lisible"] or L["caché"], duration))
	end
	local players, now = 0, GetTime()
	for _, store in ipairs({ seen, mine }) do
		for _, spells in pairs(store) do
			for _, ends in pairs(spells) do
				if ends > now then players = players + 1 break end
			end
		end
	end
	Z:Print(L["mémoire : %d fiche(s) de joueur en cours."]:format(players))
	for _, line in ipairs(Z.BuffDiagnostic()) do Z:Print(line) end
	for _, line in ipairs(Z.UniqueDiagnostic and Z.UniqueDiagnostic() or {}) do Z:Print(line) end -- buffs uniques (C29)
	for _, line in ipairs(Z.AsideReport and Z.AsideReport() or {}) do Z:Print(line) end -- refus du jeu (C30)
	for _, line in ipairs(Z.BuffAssignReport and Z.BuffAssignReport() or {}) do Z:Print(line) end -- qui buffe qui
end

-- Détail pour un essai en champ de bataille (C15) : ce que dit le jeu, puis pourquoi un joueur manque au panneau
local function YesNo(value)
	if issecret(value) then return Z.L["secret"] end
	return value and Z.L["oui"] or Z.L["non"]
end

function Z.BuffDiagnostic()
	local L = Z.L
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
	local match = "?"
	if C_PvP and C_PvP.GetActiveMatchState then
		local ok, value = pcall(C_PvP.GetActiveMatchState)
		if ok and value ~= nil then match = issecret(value) and L["secret"] or tostring(value) end
	end
	local lines = { L["état : buffs cachés %s, restriction %s, match JcJ %s, partie %s, en combat %s."]:format(YesNo(secret),
		YesNo(Z.AurasRestricted()), YesNo(Z.InPvPMatch and Z.InPvPMatch()), match, YesNo(InCombatLockdown())) }
	local n = { players = 0, missing = 0, dead = 0, fighting = 0, away = 0, refused = 0, secret = 0, restricted = 0, name = 0, hidden = 0, ends = 0 }
	-- une case par joueur : la visible si elle existe (une case cachée peut porter le même joueur)
	local cells = {}
	for _, b in ipairs(Z.buttons or {}) do
		local unit = b.unit
		if unit and not b.extra and (not cells[unit] or (b:IsVisible() and not cells[unit]:IsVisible())) then cells[unit] = b end
	end
	for unit, b in pairs(cells) do
		if UnitExists(unit) then
			n.players = n.players + 1
			local name = UnitName(unit)
			if not name or issecret(name) then n.name = n.name + 1 end
			if n[b.buffRead or ""] then n[b.buffRead] = n[b.buffRead] + 1 end -- refused, secret, restricted
			if b.buffEndHidden then n.ends = n.ends + 1 end -- heure de fin d'un buff cachée par le jeu (C20)
			if b.status then n.dead = n.dead + 1
			elseif not b:IsVisible() then n.hidden = n.hidden + 1
			elseif Z.BuffFighting and Z.BuffFighting(unit) then n.fighting = n.fighting + 1
			elseif b.missingBuff then
				n.missing = n.missing + 1
				if Z.BuffAway and Z.BuffAway(unit, b.missingBuff.spell) then n.away = n.away + 1 end
			end
		end
	end
	lines[#lines + 1] = L["cases : %d joueur(s), %d au panneau (dont %d hors de portée), %d mort(s), %d en combat, %d case(s) cachée(s)."]
		:format(n.players, n.missing, n.away, n.dead, n.fighting, n.hidden)
	lines[#lines + 1] = L["lecture : %d refusée(s), %d avec des noms secrets, %d lisible(s) mais sous restriction ; %d nom(s) de joueur secret(s)."]
		:format(n.refused, n.secret, n.restricted, n.name)
	lines[#lines + 1] = L["fin cachée : %d joueur(s) dont un buff a une heure de fin secrète (la mémoire de vos sorts décide)."]:format(n.ends)
	return lines
end
