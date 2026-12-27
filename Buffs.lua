-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Buffs.lua : buffs manquants, hors combat seulement : collés sous les cadres, à la forme des cases
-- (départ), ou dans une petite fenêtre posée où l'on veut (réglage « buffPlace »).
-- Une ligne par buff qui manque à un joueur (tous ses buffs manquants, pas seulement le premier) : un clic le
-- lui lance, sans le cibler. Seuls comptent les buffs de ma liste pour ce lieu (« Mes buffs », JcE ou JcJ).
-- Un buff unique (Bouclier de terre...) a sa ligne pour le tank, ou pour le joueur choisi, s'il n'est sur personne.
-- Quand je connais la version de groupe du buff et que N joueurs en manquent (réglage « buffGroupAt »), une seule
-- ligne lance la version de groupe : moins de clics, moins de mana. Sur Forever, elle touche tout le raid
-- (raid = true, Data.lua) : une ligne « Tout le raid » (« Tout le groupe » en groupe de 5) pour tous (C58) ; un
-- sort de groupe qui ne toucherait que le groupe de 5 de sa cible aurait une ligne « Groupe N » par sous-groupe.
-- Bénédictions supérieures du paladin (réglage « greaterBlessings ») : une ligne par classe, « Guerriers (4) », quand
-- toute la classe attend la même bénédiction de moi (Z.GreaterPlan, BuffAssign.lua) ; mêmes seuil et composant.
-- Le panneau se cache à l'entrée en combat (avant que le jeu ne verrouille ses boutons) et revient après.
-- Un joueur hors de portée passe en fin de liste. Il lit ce que les cases ont déjà trouvé (b.missingBuff, Auras.lua) : aucune lecture d'aura en plus.

local _, Z = ...
local UI = Z.UI
local issecret = Z.IsSecret

local MAX_ROWS = 10    -- au-delà, une ligne « et N autres »
local ROW_H = 22
local WIDTH = 230

local panel, more
local rows = {}
local queued = false
-- Fenêtre fermée par la croix : les absences écartées à ce moment-là, { [clé] = true } ; nil : pas fermée. Une absence
-- qui n'y est pas la rouvre, comme la fin d'un combat. Un buff revu posé en sort (Z.BuffArrived) : perdu de nouveau,
-- il rouvre la fenêtre (C77).
local dismissed
local cooldownAt       -- fin de recharge d'un buff unique déjà attendue (UniqueRows)

-- Buff que je viens de lancer : ce joueur n'est plus proposé pour ce buff pendant quelques secondes, le temps que
-- le jeu pose l'aura et que sa case la relise (sinon la touche, pressée de nouveau, le relancerait sur lui). Le
-- clic note le joueur et le sort ; seul le sort réussi (UNIT_SPELLCAST_SUCCEEDED) l'écarte : un sort raté, hors
-- de portée ou interrompu n'écarte personne. Dès que sa case a vu le buff posé, c'est fini (Z.BuffArrived, C70) :
-- enlevé aussitôt après, il est proposé de nouveau sans attendre. Ce délai ne sert que si l'aura ne vient pas.
local RECENT = 4
local recent = {} -- recent["unité|sort"] = { untilAt, unit, spell }
local tried       -- le dernier clic : { unit, spell, at }

local function Recent(unit, spell)
	local entry = unit and spell and recent[unit .. "|" .. spell]
	return entry ~= nil and entry.untilAt > GetTime()
end

-- Clic sur un bouton de buff (case du bloc, ligne de la fenêtre, touche), noté AVANT l'action du jeu (PreClick) :
-- l'envoi du sort et les refus immédiats arrivent pendant le clic. spell : le sort lancé (comparé aux événements du
-- jeu) ; key : le sort de la ligne (clic droit : la ligne garde son sort simple), pour la mise de côté
local function NoteTry(button, mouse)
	if button.sample then return end
	local unit = button:GetAttribute("unit")
	local spell = button:GetAttribute("spell")
		or (mouse == "RightButton" and button:GetAttribute("spell2") or button:GetAttribute("spell1"))
	if type(spell) == "number" then spell = C_Spell.GetSpellName(spell) end -- rang lancé par son numéro (CastFor)
	local key = button.spellName or (button.entry and button.entry.spell) or spell
	tried = unit and spell and not issecret(spell) and { unit = unit, spell = spell, key = key, at = GetTime(),
		fake = button.zFake } or nil
end

-- Le sort à lancer sur ce joueur : un rang qu'il peut recevoir (règle du jeu : niveau d'apprentissage du rang moins
-- 10, Z.FitRank, Clicks.lua), lancé par son numéro, sinon le sort par son nom (mon rang le plus haut). Rien de
-- perdu si le jeu sait déjà baisser le rang tout seul ; s'il ne le sait pas, plus de « niveau trop bas » (C30).
local function CastFor(spell, unit)
	-- interrupteur « Rang adapté au niveau du joueur soigné » (le même que pour les clics)
	if not (spell and unit and Z.db.rankAdapt and Z.FitRank and C_Spell.GetSpellInfo) then return spell end
	local level = UnitLevel(unit)
	if issecret(level) or type(level) ~= "number" or level <= 0 then return spell end
	local info = C_Spell.GetSpellInfo(spell)
	local id = info and info.spellID
	if not id or issecret(id) then return spell end
	local fit = Z.FitRank(id, level)
	if fit and fit ~= id then return fit end
	return spell
end
Z.BuffCastFor = CastFor -- pour les tests

-- Refus du jeu après mon clic (C30) : ce joueur est mis de côté pour ce buff, sinon il resterait en tête et bloquerait
-- le bandeau et la touche. Une seule règle pour tous les refus, lus dans les messages d'erreur du jeu :
--   - le buff ne peut pas aller sur lui (un buff plus fort déjà là, avantage de camp de Forever, niveau trop bas) :
--     10 minutes, ou jusqu'à sa mort ;
--   - il est trop loin ou hors de vue : 20 secondes, le temps de se rapprocher.
-- Par identifiant de joueur (l'ordre du raid peut changer). Seul un refus qui suit mon clic compte : tout de suite
-- (avant l'envoi du sort), ou dans les 3 secondes si c'est bien ce sort qui est parti (réponse du serveur).
local ASIDE_LONG, ASIDE_SHORT = 600, 20
local aside = {} -- aside["joueur|sort"] = { untilAt, why }
local REFUSALS = {
	{ "SPELL_FAILED_AURA_BOUNCED", ASIDE_LONG }, { "SPELL_FAILED_LOWLEVEL", ASIDE_LONG },
	{ "SPELL_FAILED_TARGET_TOO_LOW", ASIDE_LONG }, -- (au cas où le jeu prendrait ce nom)
	{ "ERR_OUT_OF_RANGE", ASIDE_SHORT }, { "SPELL_FAILED_OUT_OF_RANGE", ASIDE_SHORT },
	{ "ERR_SPELL_OUT_OF_RANGE", ASIDE_SHORT }, { "SPELL_FAILED_LINE_OF_SIGHT", ASIDE_SHORT },
}

local function PlayerKey(unit)
	local ok, guid = pcall(UnitGUID, unit)
	if ok and guid and not issecret(guid) then return guid end
	return unit
end

local function Aside(unit, spell)
	if not (unit and spell and next(aside)) then return false end
	local key = PlayerKey(unit) .. "|" .. spell
	local entry = aside[key]
	if entry and entry[1] <= GetTime() then aside[key], entry = nil, nil end -- fini : effacé
	return entry ~= nil
end

-- Durée de mise de côté pour ce message du jeu, ou nil (autre message)
local function RefusalTime(message)
	for _, r in ipairs(REFUSALS) do
		local text = _G[r[1]]
		if type(text) == "string" and text ~= "" and (message == text or message:find(text, 1, true)) then return r[2], r[1] end
	end
end

-- Un joueur mort perd ses buffs : sa mise de côté aussi (Z.ForgetBuffs, BuffMemory.lua)
function Z.ForgetAside(unit)
	local key = PlayerKey(unit) .. "|"
	for k in pairs(aside) do
		if k:sub(1, #key) == key then aside[k] = nil end
	end
end

-- /lyorune buffs : les joueurs mis de côté en ce moment
function Z.AsideReport()
	local lines, now = {}, GetTime()
	for k, entry in pairs(aside) do
		if entry[1] > now then
			lines[#lines + 1] = Z.L["mis de côté : %s, %s (%s), encore %d s."]:format(entry[3] or "?", k:match("|(.*)$") or "?",
				entry[2], math.ceil(entry[1] - now))
		end
	end
	return lines
end

-- Le faux joueur (mode test, Preview.lua) d'une ligne : le sien, ou le premier d'une ligne « Groupe N » ; sinon nil
local function FakeOf(entry)
	return entry.fake or (entry.players and entry.players[1].fake)
end

-- Le joueur du dernier clic, mis de côté pour ce buff ; le panneau passe au suivant, et le reprend à la fin
local function SetAside(seconds, kind)
	local name = UnitName(tried.unit)
	aside[PlayerKey(tried.unit) .. "|" .. tried.key] = { GetTime() + seconds, kind,
		name and not issecret(name) and name or tried.unit }
	tried = nil
	Z:QueueBuffPanel()
	C_Timer.After(seconds + 0.1, function() Z:QueueBuffPanel() end) -- de nouveau proposé
end

-- Nom sans royaume, pour comparer le nom donné par le jeu à l'envoi d'un sort et celui d'une case
local function Bare(name)
	if not name or issecret(name) or name == "" then return nil end
	return name:match("^[^-]+") or name
end

-- Le sort est-il parti sur un autre que ce joueur ? Seulement si les deux noms se lisent et ne concordent ni sans
-- royaume, ni comme prénom et nom de famille de Forever (l'annonce dit « Prénom Nom », Z.NameMatch, BuffMemory.lua)
local function OtherTarget(target, unit)
	local wanted, sent = Bare(UnitName(unit)), Bare(target)
	if not (wanted and sent) or wanted == sent then return false end
	return not (Z.NameMatch and (Z.NameMatch(target, unit) > 0 or sent ~= target and Z.NameMatch(sent, unit) > 0))
end

-- Clic sur une ligne du faux groupe (mode test, Preview.lua) : ce faux joueur (ou son groupe) est servi par spell
local function ServeFake(spell)
	local fake = tried.fake
	tried = nil
	if Z.PreviewBuffed then Z.PreviewBuffed(fake, spell) end
end

local castWatch = CreateFrame("Frame")
castWatch:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
castWatch:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
castWatch:RegisterEvent("UI_ERROR_MESSAGE")
castWatch:SetScript("OnEvent", function(_, event, a, b, c, d)
	if not tried or GetTime() - tried.at > 3 then return end
	if event == "UI_ERROR_MESSAGE" then
		if issecret(b) or type(b) ~= "string" then return end
		local seconds, kind = RefusalTime(b)
		if not seconds then return end
		local age = GetTime() - tried.at
		if tried.other or age > (tried.sent and 3 or 1) then return end
		-- mode test : le refus vient de moi (un buff plus fort déjà sur moi...) ; mon vrai buff n'est pas mis de côté,
		-- et le faux joueur est compté comme servi, sinon sa ligne resterait en tête à jamais
		if tried.fake then return ServeFake(tried.spell) end
		SetAside(seconds, kind)
		return
	end
	local spellID = event == "UNIT_SPELLCAST_SENT" and d or c
	local name = spellID and not issecret(spellID) and C_Spell.GetSpellName(spellID)
	if not name or issecret(name) then return end
	if event == "UNIT_SPELLCAST_SENT" then
		-- un autre sort parti entre-temps : un refus ne peut plus être attribué à ce clic
		if name == tried.spell and not tried.sent then
			tried.sent = true
			-- parti sur quelqu'un d'autre que le joueur visé : hors de vue, le jeu l'a lancé sur moi (C30). Sans
			-- mise de côté, ce joueur resterait en tête et chaque clic me rebufferait.
			if tried.unit ~= "player" and OtherTarget(b, tried.unit) then SetAside(ASIDE_SHORT, "SPELL_FAILED_LINE_OF_SIGHT") end
		else
			tried.other = true
		end
		return
	end
	if name ~= tried.spell then return end
	if tried.fake then return ServeFake(name) end -- ligne du faux groupe (mode test) : reçu, rien à mettre de côté
	recent[tried.unit .. "|" .. tried.key] = { untilAt = GetTime() + RECENT, unit = tried.unit, spell = tried.key }
	tried = nil
	Z:QueueBuffPanel()
	C_Timer.After(RECENT + 0.1, function() Z:QueueBuffPanel() end) -- l'aura n'est pas venue : de nouveau proposé
end)

-- Raccourci « Poser le prochain buff manquant » (Bindings.xml : CLICK LyoruneNextBuff:LeftButton). Un bouton
-- sécurisé caché, créé au chargement (hors combat), qui lance la première ligne du panneau. Il est vidé dès que
-- le panneau n'a plus rien à proposer et à l'entrée en combat : une touche ne lance jamais un ancien buff.
-- Il suit le panneau même fermé par la croix (le joueur n'a pas besoin de le voir pour appuyer).
local nextBuff = CreateFrame("Button", "LyoruneNextBuff", UIParent, "SecureActionButtonTemplate")
nextBuff:Hide()

local function SetNextBuff(entry)
	if InCombatLockdown() then return end
	-- une touche part selon « useOnKeyDown », posé au même sens que les clics (comme les cases, C11)
	local down = Z.db and Z.db.castOnDown and true or false
	local unit, spell = entry and entry.unit, entry and CastFor(entry.spell, entry.unit)
	nextBuff.entry, nextBuff.combat = entry, nil
	nextBuff.zFake = entry and FakeOf(entry) and entry or nil -- (mode test : le faux joueur visé)
	-- le panneau se relit souvent hors combat : les attributs du jeu ne sont posés que s'ils changent
	if nextBuff.armed and nextBuff.armUnit == unit and nextBuff.armSpell == spell and nextBuff.armDown == down then return end
	nextBuff:RegisterForClicks(down and "AnyDown" or "AnyUp")
	nextBuff:SetAttribute("useOnKeyDown", down)
	nextBuff:SetAttribute("unit", unit)
	nextBuff:SetAttribute("type", entry and "spell")
	nextBuff:SetAttribute("spell", spell)
	nextBuff:SetAttribute("macrotext", nil)
	nextBuff.armed, nextBuff.armUnit, nextBuff.armSpell, nextBuff.armDown = true, unit, spell, down
end

-- En combat (choix de l'auteur, 22 novembre 2026), la même touche relance mon premier buff unique suivi sur son
-- porteur (Z.UniqueBearer). Préparée juste avant le verrouillage des boutons, par le nom du porteur (macro
-- « /cast [@Nom] Sort ») : si le raid se réorganise en plein combat, le sort ne part jamais sur un autre joueur.
-- Réglage « combatKey » ; sans buff unique ni porteur, la touche est vidée comme avant.
local function CombatKey()
	if InCombatLockdown() then return end
	SetNextBuff(nil)
	if not (Z.db.combatKey and Z.db.buffPanel) then return end
	for _, check in ipairs(Z.uniqueChecks or {}) do
		if Z.BuffWatched(check) then
			local _, name = Z.UniqueBearer(check)
			if name then
				nextBuff:SetAttribute("type", "macro")
				nextBuff:SetAttribute("macrotext", "/cast [@" .. name .. "] " .. check.spell)
				nextBuff.combat, nextBuff.armed = { name = name, spell = check.spell }, false -- reposé hors combat
				return
			end
		end
	end
end
Z.CombatBuffKey = CombatKey -- pour les tests et /lyorune buffs

-- Après l'appui : un mot quand rien n'est parti (combat, ou aucun buff à poser), pour que la touche ne semble
-- pas cassée
nextBuff:SetScript("PreClick", NoteTry)
nextBuff:SetScript("PostClick", function(self)
	if InCombatLockdown() then
		if not self.combat then Z:Print(Z.L["le prochain buff manquant se pose hors combat seulement."]) end
	elseif not self.entry then
		Z:Print(Z.L["aucun buff manquant à poser."])
	end
end)

-- Joueur hors de vue ou hors de portée de ce sort, lisible hors combat. Sur Forever, UnitInRange reste secret même hors combat :
-- la portée du sort lui-même d'abord (C_Spell.IsSpellInRange, souvent 30 m), puis UnitInRange s'il répond.
-- Une valeur secrète ou inconnue compte comme « à portée » (rien n'est écarté à tort).
-- La distance elle-même reste lisible hors combat (sauf en instance, où elle n'est pas vérifiée) : comparée à la
-- portée du sort, elle écarte aussi un joueur entre 30 et 40 m, que UnitInRange laisserait passer.
local reach = {} -- portée de chaque sort, en mètres, oubliée quand mes sorts changent (talent, nouveau rang)
local function Reach(spell)
	if not reach[spell] then
		local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spell)
		local range = info and info.maxRange
		if issecret(range) or type(range) ~= "number" or range <= 0 then return 30 end -- (relue la fois suivante)
		reach[spell] = range
	end
	return reach[spell]
end
Z:On("SPELLS_CHANGED", function() wipe(reach) end)

local function Away(unit, spell)
	if not unit then return false end
	if Z.IsMe(unit) then return false end
	-- hors de vue (une centaine de mètres) : le jeu ne peut pas le cibler, le sort partirait sur moi
	local visible = UnitIsVisible and UnitIsVisible(unit)
	if not issecret(visible) and visible == false then return true end
	if spell and UnitDistanceSquared then
		local distance, checked = UnitDistanceSquared(unit)
		if not issecret(distance) and not issecret(checked) and checked and type(distance) == "number"
			and distance > Reach(spell) ^ 2 then return true end
	end
	if spell and C_Spell.IsSpellInRange then
		local ok, inRange = pcall(C_Spell.IsSpellInRange, spell, unit)
		if ok and not issecret(inRange) and inRange == false then return true end
	end
	local inRange, checked = UnitInRange(unit)
	return not issecret(inRange) and not issecret(checked) and checked and not inRange or false
end

-- Un autre joueur déjà en combat : le jeu cache alors ses buffs aux addons, ils sembleraient tous manquer (au
-- début d'un combat, le tank y entre un instant avant moi). Il est laissé de côté jusqu'à la relecture.
-- Là où le jeu cache les buffs de tous (match JcJ), la mémoire décide, combat ou non : personne n'est écarté (C15).
local function Fighting(unit)
	if Z.AurasHidden() then return false end
	if Z.IsMe(unit) then return false end
	local fighting = UnitAffectingCombat and UnitAffectingCombat(unit)
	return not issecret(fighting) and fighting or false
end

-- Groupe de raid d'une unité (1 en groupe de 5 ; 0 pour un familier, toujours sur sa propre ligne). « player » en
-- raid : son vrai groupe (Z.UnitRaidGroup, Assign.lua), pas le groupe 1.
local function SubGroup(unit)
	if unit:find("pet", 1, true) then return 0 end
	return Z.UnitRaidGroup and Z.UnitRaidGroup(unit) or 1
end

-- Nom à montrer : celui du jeu, sinon (nom secret, match JcJ) celui de la liste du raid, sinon sa classe et son
-- groupe, « Prêtre (Groupe 2) », pour ne pas le confondre avec une ligne de version de groupe (C15)
local function ShownName(unit)
	local name = UnitName(unit)
	if name and not issecret(name) then return name end
	local index = unit:match("^raid(%d+)$")
	if index and GetRaidRosterInfo then
		local roster = GetRaidRosterInfo(tonumber(index))
		if roster and not issecret(roster) then return (roster:match("^[^-]+")) end
	end
	local class = UnitClass(unit)
	if not class or issecret(class) then class = Z.L["Joueur"] end
	local group = SubGroup(unit)
	if group == 0 then return class end -- un familier n'a pas de ligne « Groupe N »
	return class .. " (" .. Z.L["Groupe %d"]:format(group) .. ")"
end

-- Pour la mémoire des buffs (BuffMemory.lua) : groupe, portée, combat, et le joueur du dernier clic sur ce buff
Z.BuffSubGroup = SubGroup
Z.BuffAway = Away
Z.BuffFighting = Fighting
function Z.LastBuffTry(spell)
	if tried and tried.spell == spell and GetTime() - tried.at <= 3 then return tried.unit end
end

-- Buffs qui manquent aux joueurs, lus sur les cases visibles (chaque joueur une seule fois) : une entrée par
-- joueur et par buff
local function Missing()
	local list, seen = {}, {}
	-- mode test : les buffs du faux groupe (Preview.lua), les vrais cadres sont cachés
	if Z.previewActive and Z.PreviewMissing then list = Z.PreviewMissing() seen = nil end
	for _, b in ipairs(seen and Z.buttons or {}) do
		local unit = b.unit
		if unit and b.missingBuff and not b.extra and not seen[unit] and b:IsVisible() and not Fighting(unit) then
			seen[unit] = true
			local name, group, class = ShownName(unit), SubGroup(unit), select(2, UnitClass(unit))
			if issecret(class) then class = nil end
			for _, missing in ipairs(b.missingBuffs or { b.missingBuff }) do
				list[#list + 1] = { unit = unit, check = missing.check, spell = missing.spell, icon = missing.icon,
					name = name, group = group, class = class }
			end
		end
	end
	-- moi, case cachée (seul) : ma fiche (Auras.lua, Z.hiddenSelf)
	local me = Z.hiddenSelf
	local myName = seen and me and me.missingBuffs and UnitName("player")
	if myName and not issecret(myName) then
		for _, missing in ipairs(me.missingBuffs) do
			list[#list + 1] = { unit = "player", check = missing.check, spell = missing.spell, icon = missing.icon,
				name = myName, group = 1, class = select(2, UnitClass("player")) }
		end
	end
	table.sort(list, function(a, b)
		if a.group ~= b.group then return a.group < b.group end
		return a.name < b.name
	end)
	return list
end

-- Sort en recharge (hors temps de recharge global) : secondes restantes, sinon nil. Lisible hors combat.
local function CooldownLeft(name)
	local info = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(name)
	if not info or issecret(info.startTime) or issecret(info.duration) or issecret(info.isOnGCD) then return end
	if info.isOnGCD or not info.startTime or info.startTime == 0 or (info.duration or 0) <= 1.5 then return end
	local left = info.startTime + info.duration - GetTime()
	return left > 0 and left or nil
end

-- Ce nom est-il dans une liste « nom,nom » ? (nom entier : jamais une partie d'un autre)
local function HasName(list, name)
	return list ~= nil and ("," .. list .. ","):find("," .. name .. ",", 1, true) ~= nil
end

-- Ce sort manque-t-il encore à ce joueur, d'après la lecture de sa case ? read : ce que la lecture vient de trouver
-- (nil : rien de lu) ; read.waiting : les buffs qui manquent sans pouvoir être lancés (Cri de guerre sans rage)
local function StillMissing(b, spell, read)
	for _, check in ipairs(Z.uniqueChecks or {}) do
		if check.spell == spell then return not HasName(b.myUniques, check.name) end
	end
	if not read then return true end
	for _, missing in ipairs(b.missingBuffs or {}) do
		local covers = missing.check.covers
		if missing.spell == spell or missing.check.groupSpell == spell or covers and covers[spell] then return true end
	end
	for _, check in ipairs(read.waiting and Z.buffChecks or {}) do
		if read.waiting[check.id] and check.spell == spell then return true end
	end
	return false
end

-- Clés des absences écartées par la croix : un buff de groupe par joueur, un buff unique quel que soit son porteur
local function MissKey(name, check) return name .. "|" .. check.id end
local function UniqueKey(check) return "*|" .. check.name end

-- Les absences écartées par la croix que cette lecture montre posées : oubliées (C77)
local function ForgetArrived(b, read)
	for _, check in ipairs(Z.uniqueChecks or {}) do
		if HasName(b.myUniques, check.name) then dismissed[UniqueKey(check)] = nil end
	end
	if not read then return end
	local name, still = ShownName(b.unit), {}
	for _, missing in ipairs(b.missingBuffs or {}) do still[missing.check.id] = true end
	for _, check in ipairs(Z.buffChecks) do
		if not (still[check.id] or read.waiting and read.waiting[check.id]) then dismissed[MissKey(name, check)] = nil end
	end
end

-- La case vient de relire ses buffs (Auras.lua) : un buff que je viens de lancer et qui est bien posé n'est plus mis
-- de côté (C70), ni écarté par la croix (C77). Un joueur mort ou en combat ne prouve rien : rien ne change.
function Z.BuffArrived(b, read)
	if not (dismissed or next(recent)) or InCombatLockdown() or not b.unit or b.status or b.extra then return end
	if dismissed and not Fighting(b.unit) then ForgetArrived(b, read) end
	for key, entry in pairs(recent) do
		if entry.unit == b.unit and not Fighting(b.unit) and not StillMissing(b, entry.spell, read) then recent[key] = nil end
	end
end

-- Une ligne de buff unique pour son porteur, si elle est à proposer
local function UniqueRow(result, check, placed, target, why)
	local wanted = not placed[check.name] and Z.BuffWatched(check)
	local wait = wanted and CooldownLeft(check.spell)
	if wait then
		-- un seul rendez-vous à la fois : le panneau se relit souvent hors combat
		local at = GetTime() + wait
		if not (cooldownAt and cooldownAt > GetTime() and cooldownAt <= at) then
			cooldownAt = at
			C_Timer.After(wait + 0.2, function() Z:QueueBuffPanel() end)
		end
	elseif wanted then
		result[#result + 1] = { check = check, spell = check.spell, icon = check.icon, unit = target.unit,
			name = target.name, class = select(2, UnitClass(target.unit)), why = why }
	end
end

-- Sur qui poser un buff unique : « TANK » (départ), « ME » (moi) ou « NAME » (un joueur choisi, name). Choix par
-- buff dans « Mes buffs » (Z.char.buffTarget.byId), sinon le joueur de /lyorune porteur (buffTarget.name), sinon
-- le tank. Gardé pour ce personnage.
function Z.BuffBearer(id)
	local target = Z.char.buffTarget
	local chosen = target.byId and target.byId[id]
	if chosen then return chosen.mode, chosen.name end
	if target.name then return "NAME", target.name end
	return "TANK"
end

function Z.SetBuffBearer(id, mode, name)
	local target = Z.char.buffTarget
	target.byId = target.byId or {}
	target.byId[id] = { mode = mode, name = mode == "NAME" and name or nil }
	Z:QueueBuffPanel()
end

-- Le porteur parmi des joueurs { name, me, tank, sure } (dans l'ordre des cases) : le joueur choisi (mode « NAME » et
-- son nom) ou moi (« ME ») ; absent : le premier tank, d'abord celui du groupe (sure, Z.SureTank), puis celui que
-- seuls ses talents disent tank ; sans tank : moi. Rend son entrée, ou nil. Sert aux vraies cases
-- et à la bande des options (faux groupe). count : le nombre d'entrées à lire (une liste réutilisée), tout sinon.
function Z.PickBearer(mode, chosen, members, count)
	local found, sure, tank, me
	for i = 1, count or #members do
		local m = members[i]
		if mode == "NAME" and chosen and m.name == chosen then found = found or m end
		if m.me then me = me or m end
		if m.sure then sure = sure or m end
		if m.tank then tank = tank or m end
	end
	if mode == "ME" then found = me end
	return found or sure or tank or me
end

-- Le porteur de ce buff unique, sur les cases du groupe, hors combat : son unité et son nom, ou nil. Même choix
-- que le panneau (joueur choisi, moi, sinon le tank, sinon moi), mais qu'il soit en combat ou que mon buff soit
-- déjà posé : sert aux repères dessinés par le jeu (Containers.lua) et au raccourci en combat (CombatKey).
-- (souvent appelée : ses entrées sont réutilisées d'un appel à l'autre, aucune table créée)
local bearerMembers = {}
function Z.UniqueBearer(check)
	local mode, chosen = Z.BuffBearer(check.id)
	local count = 0
	for _, b in ipairs(Z.buttons or {}) do
		local unit = b.unit
		if unit and not b.extra and not unit:find("pet", 1, true) and not b.status then
			local name = Z.UnitPinName(unit)
			if name then
				local role = Z.UnitRole(unit) -- (C43)
				count = count + 1
				local m = bearerMembers[count] or {}
				bearerMembers[count] = m
				m.unit, m.name, m.me, m.tank = unit, name, Z.IsMe(unit), not issecret(role) and role == "TANK"
				m.sure = m.tank and Z.SureTank(unit, role)
			end
		end
	end
	local picked = Z.PickBearer(mode, chosen, bearerMembers, count)
	-- (en groupe, ma case cachée par « En raid seulement » : le tank n'est pas lu, je ne le remplace pas)
	local unit = picked and picked.unit
		or (Z.SelfHidden() and (not IsInGroup() or mode == "ME" or mode == "NAME" and chosen == Z.UnitPinName("player")) and "player") or nil
	if unit then return unit, Z.UnitPinName(unit) end
end

-- Buffs uniques (Bouclier de terre...) : une ligne par buff pour son porteur (Z.BuffBearer) : le joueur choisi,
-- moi, ou le tank ; joueur choisi absent (ou mort, ou déconnecté) : le tank ; pas de tank : moi. Seulement tant que le mien n'est posé sur
-- personne, s'il est dans ma liste et s'il n'est pas en recharge (le panneau se relit à la fin de la recharge).
-- Lu sur les cases visibles (b.myUniques, Auras.lua).
local function UniqueRows(result)
	if #Z.uniqueChecks == 0 then return end
	local placed, members, sure, tank, me = {}, {}, nil, nil, nil
	local renewOn, others = {}, {} -- mon buff à renouveler sur ce joueur ; buff d'un autre joueur sur lui (C30)
	for _, b in ipairs(Z.buttons) do
		local unit = b.unit
		if unit and not b.extra and b:IsVisible() and not unit:find("pet", 1, true) then
			for name in (b.myUniques or ""):gmatch("[^,]+") do placed[name] = true end
			local name = Z.UnitPinName(unit)
			-- mort, fantôme ou déconnecté : ne peut pas recevoir le buff ; en combat : ses buffs sont cachés
			if name and not b.status and not Fighting(unit) then
				local player = { unit = unit, name = name }
				for spell in (b.renewUniques or ""):gmatch("[^,]+") do renewOn[spell] = renewOn[spell] or player end
				if b.otherUniques then others[name] = b.otherUniques end
				members[name] = members[name] or player
				local role = Z.UnitRole(unit) -- (C43)
				if not issecret(role) and role == "TANK" then
					tank = tank or player
					if not sure and Z.SureTank(unit, role) then sure = player end
				end
				if Z.IsMe(unit) then me = me or player end
			end
		end
	end
	-- moi, case cachée (seul) : ma fiche (Auras.lua, Z.hiddenSelf)
	tank = sure or tank -- (même ordre que Z.PickBearer)
	local hidden, alone = Z.hiddenSelf, true
	if hidden and (hidden.missingKey or hidden.myUniques or hidden.status == nil) and Z.SelfHidden() then
		for name in (hidden.myUniques or ""):gmatch("[^,]+") do placed[name] = true end
		local name = Z.UnitPinName("player")
		if name and not hidden.status and not me then
			me = { unit = "player", name = name }
			alone = not IsInGroup() -- (à cinq, « En raid seulement » : le tank n'est pas lu, je ne le remplace pas)
			members[name] = members[name] or me
			for spell in (hidden.renewUniques or ""):gmatch("[^,]+") do renewOn[spell] = renewOn[spell] or me end
			if hidden.otherUniques then others[name] = hidden.otherUniques end
		end
	end
	for _, check in ipairs(Z.uniqueChecks) do
		local mode, name = Z.BuffBearer(check.id)
		local target, why
		-- presque fini : renouvelé sur le joueur qui le porte, même s'il l'a reçu à la place du porteur prévu
		if renewOn[check.name] then target, why = renewOn[check.name], Z.L["à renouveler"]
		elseif mode == "NAME" and members[name] then target, why = members[name], Z.L["choisi"]
		elseif mode == "ME" and me then target, why = me, Z.L["vous"] end
		if not target and tank then target, why = tank, Z.L["tank"] end
		if not target and me and alone then target, why = me, Z.L["vous"] end
		-- le même buff posé par un autre joueur sur lui : le mien ne ferait que le remplacer
		if target and HasName(others[target.name], check.name) then target = nil end
		if target then UniqueRow(result, check, placed, target, why) end
	end
end

-- Ce buff unique est-il déjà sur ce joueur, posé par un autre (lu par sa case, b.otherUniques) ?
function Z.UniqueTakenOn(unit, name)
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit == unit and not b.extra and HasName(b.otherUniques, name) then return true end
	end
	return false
end

-- /lyorune buffs (C29) : pour chaque buff unique, pourquoi il est proposé ou non (porteur, déjà posé et d'où on le
-- sait, porteur en combat, recharge, décoché dans Mes buffs)
function Z.UniqueDiagnostic()
	local L, lines = Z.L, {}
	for _, check in ipairs(Z.uniqueChecks or {}) do
		local unit, name = Z.UniqueBearer(check)
		local where
		for _, b in ipairs(Z.buttons or {}) do
			if b.unit and not b.extra and HasName(b.myUniques, check.name) then where = Z.UnitPinName(b.unit) or "?" end
		end
		local why
		if not Z.BuffWatched(check) then why = L["décoché dans Mes buffs"]
		elseif not unit then why = L["aucun porteur (ni tank, ni vous)"]
		elseif where then why = L["déjà posé sur %s"]:format(where)
		elseif Z.UniqueTakenOn(unit, check.name) then why = L["un autre joueur le lui a déjà posé"]
		elseif Fighting(unit) then why = L["porteur en combat"]
		elseif CooldownLeft(check.spell) then why = L["en recharge"]
		else why = L["proposé"] end
		lines[#lines + 1] = L["%s : porteur %s, %s."]:format(check.spell, name or "-", why)
	end
	return lines
end

-- Lignes du panneau : un buff après l'autre (ordre de Data.lua), un joueur ou un groupe entier par ligne
-- Joueurs couverts par une ligne « Groupe N » : { [unité] = { [check] = true } } (ou la bénédiction supérieure de leur
-- classe, à la place de true), relu par les cases (Auras.lua) pour montrer l'icône de la version de groupe. Une case dont la couverture change est relue.
local coveredNow = {}
local watched = {} -- { unit, spell, away } des joueurs triés par la portée : un changement relit le panneau

local function SameCover(a, b)
	for check, by in pairs(a or {}) do if not (b and b[check] == by) then return false end end
	for check, by in pairs(b or {}) do if not (a and a[check] == by) then return false end end
	return true
end

local function KeepCover(covered)
	local old = coveredNow
	coveredNow = covered
	for _, b in ipairs(Z.buttons or {}) do
		local unit = b.unit
		if unit and not SameCover(old[unit], covered[unit]) then
			Z.QueueAuras(b) -- icônes grises de Lyorune
		end
	end
end

-- Ce buff manque à ce joueur, et la version de groupe le lui posera : l'icône à montrer sur sa case, son sort,
-- et vrai pour une bénédiction supérieure (toute sa classe) ; sinon nil
function Z.GroupCover(unit, check)
	local mine = unit and coveredNow[unit]
	local by = mine and mine[check]
	if not by then return nil end
	if by == true then return check.groupIcon, check.groupSpell end
	return by.icon, by.name, true
end

-- Composants comptés à la dernière lecture : { [objet] = nombre }. Un nombre qui change (achat, sort lancé) relit
-- le panneau (BAG_UPDATE_DELAYED, plus bas).
local reagentSeen = {}

-- Composant de la version de groupe voulue : compté même sans le réglage « reagentWarn » (un achat la rend lançable,
-- le panneau se relit). Avec le réglage : 0 quand il manque et que la version simple est proposée à sa place, le
-- nombre quand il passe sous le seuil « reagentLow », sinon nil ; puis l'objet. greater : bénédiction supérieure.
local function ReagentState(check, groupSpell, greater)
	if not greater and not Z.GroupWanted(check) then return end
	local item = Z.ReagentItem(check, greater and greater.id)
	local count = item and Z.ReagentCount(item)
	if not count then return end
	reagentSeen[item] = count
	if not Z.db.reagentWarn then return end
	if count == 0 then
		if not groupSpell then return 0, item end -- (le jeu la dit lançable quand même : on le croit)
	elseif groupSpell and count <= Z.db.reagentLow then
		return count, item
	end
end

function Z.BuffRows()
	local result, covered, byCheck, plans = {}, {}, {}, {}
	wipe(watched)
	wipe(reagentSeen)
	-- les entrées de chaque buff, par groupe, dans l'ordre de la liste (groupe puis nom), en une seule passe. Buff
	-- dont la version de groupe touche tout le raid : tous les joueurs ensemble (groupe 1), familiers à part (0). Bénédictions : une classe qui
	-- attend la même de moi a sa clé (« WARRIOR »), les autres joueurs restent rangés par groupe.
	for _, entry in ipairs(Missing()) do
		local sorted = byCheck[entry.check]
		if not sorted then sorted = { byGroup = {}, order = {} } byCheck[entry.check] = sorted end
		local key = entry.check.raid and entry.group > 0 and 1 or entry.group
		if entry.check.greater then
			if plans[entry.check] == nil then plans[entry.check] = Z.GreaterPlan(entry.check) or false end
			local choice = plans[entry.check] and entry.class and plans[entry.check][entry.class]
			if choice and choice.name == entry.spell then key = entry.class end
		end
		local players = sorted.byGroup[key]
		if not players then
			players = {}
			sorted.byGroup[key] = players
			sorted.order[#sorted.order + 1] = key
		end
		players[#players + 1] = entry
	end
	local none = { byGroup = {}, order = {} }
	for _, check in ipairs(Z.buffChecks) do
		local byGroup, order = (byCheck[check] or none).byGroup, (byCheck[check] or none).order
		-- « Mes buffs » : version de groupe décochée = la version simple seulement ; version simple décochée = la
		-- version de groupe seulement, dès un joueur du groupe sans le buff (un familier seul, groupe 0 : rien).
		-- Sans le composant de la version de groupe : la version simple, comme si elle était seule cochée.
		local groupSpell = Z.GroupSpell(check)
		local simple = Z.BuffWatched(check) or not groupSpell
		local groupAt = simple and Z.db.buffGroupAt or 1
		local groupReagent, groupItem = ReagentState(check, groupSpell)
		-- composant manquant : dit seulement là où la version de groupe serait partie (assez de joueurs sans le buff)
		local wantAt = Z.BuffWatched(check) and Z.db.buffGroupAt or 1
		for _, group in ipairs(order) do
			local players = byGroup[group]
			local greater = type(group) == "string" and plans[check][group].greater or nil -- (toute une classe)
			local cast, reagent, reagentItem = groupSpell, groupReagent, groupItem
			if greater then
				cast = Z.GreaterSpell(plans[check][group])
				reagent, reagentItem = ReagentState(check, cast, greater)
			end
			local several = greater or group > 0 -- (0 : un familier, toujours seul)
			-- seuls comptent les joueurs que le sort de groupe toucherait : à sa portée (un joueur loin garde sa
			-- ligne à lui, en fin de liste). La ligne de groupe vise le premier que le jeu n'a pas refusé (C30).
			-- Version de groupe seule cochée : personne n'a de ligne à lui, tous restent dans la ligne de groupe.
			local reached, rest, aim = players, players, nil
			if cast and several and #players >= groupAt then -- (en dessous : aucune ligne de groupe possible)
				local near
				if simple then reached, rest = {}, {} end
				for _, entry in ipairs(players) do
					local away = Away(entry.unit, cast)
					-- (faux joueur du mode test : rien à surveiller, il est « moi »)
					if not entry.fake then watched[#watched + 1] = { entry.unit, cast, away and true or false } end
					entry.away = away or nil
					if simple then
						if away then rest[#rest + 1] = entry else reached[#reached + 1] = entry end
					end
				end
				for _, entry in ipairs(reached) do
					if entry.fake or not Aside(entry.unit, cast) then -- (faux joueur : ma mise de côté ne compte pas)
						if not entry.away then near = near or entry end
						aim = aim or entry
					end
				end
				aim = near or aim
			end
			local grouped = aim and #reached >= groupAt
			if grouped then
				result[#result + 1] = { check = check, spell = cast, icon = greater and greater.icon or check.groupIcon or check.icon,
					unit = aim.unit, class = greater and group or nil, greater = greater, group = group, count = #reached, players = reached, whole = check.raid,
					reagent = reagent, reagentItem = reagentItem }
				for _, entry in ipairs(reached) do
					if not entry.fake then -- (le faux groupe ne couvre jamais ma vraie case)
						covered[entry.unit] = covered[entry.unit] or {}
						covered[entry.unit][check] = greater or true
					end
				end
			end
			if simple then
				local short = reagent == 0 and several and #players >= wantAt and 0 or nil
				for _, entry in ipairs(grouped and rest or players) do
					result[#result + 1] = { check = check, spell = entry.spell, spell2 = cast, icon = entry.icon, greater = greater,
						unit = entry.unit, name = entry.name, class = entry.class, away = grouped and entry.away, fake = entry.fake,
						reagent = short, reagentItem = short and reagentItem }
				end
			end
		end
	end
	KeepCover(covered)
	UniqueRows(result)
	-- hors de portée : en fin de liste (lisible hors combat), l'ordre reste le même dans chaque partie
	-- un buff qui me manque passe en tête (C30) : rien à viser, il part toujours, même en raid où ma case est loin
	local mine, near, far = {}, {}, {}
	for _, entry in ipairs(result) do
		if FakeOf(entry) then mine[#mine + 1] = entry -- (mode test : tout est « moi »)
		elseif Recent(entry.unit, entry.spell) then -- je viens de le lui lancer : l'aura arrive
		elseif Aside(entry.unit, entry.spell) then -- le jeu l'a refusé sur lui (C30)
		elseif not entry.count and Z.IsMe(entry.unit) then mine[#mine + 1] = entry
		elseif entry.away then far[#far + 1] = entry -- (déjà surveillé plus haut)
		else
			-- surveillé aussi (C67) : il s'approche ou s'éloigne, la liste se remet dans l'ordre (UpdateRange)
			local away = Away(entry.unit, entry.spell) and true or false
			watched[#watched + 1] = { entry.unit, entry.spell, away }
			if away then far[#far + 1] = entry else near[#near + 1] = entry end
		end
	end
	for _, entry in ipairs(near) do mine[#mine + 1] = entry end
	for _, entry in ipairs(far) do mine[#mine + 1] = entry end
	return mine
end

-- Portée : une ligne hors de portée est estompée, comme sa case (le jeu ne dit rien en combat, le panneau
-- n'existe pas en combat)
local tiles = {} -- cases du bloc collé aux cadres

local function UpdateRange()
	for _, list in ipairs({ rows, tiles }) do for _, row in ipairs(list) do
		if row:IsShown() and row.unitToken then
			row:SetAlpha(Away(row.unitToken, row.spellName) and 0.4 or 1)
		end
	end end
	-- un joueur entre ou sort de la portée du sort de groupe : la ligne « Groupe N » et les icônes des cases suivent
	for _, seen in ipairs(watched) do
		if (Away(seen[1], seen[2]) and true or false) ~= seen[3] then Z:QueueBuffPanel() return end
	end
end

local function RowEnter(self)
	self.hover:Show()
	local L = Z.L
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if self.sample then
		GameTooltip:SetText(L["Exemple"], 1, 1, 1)
		GameTooltip:AddLine(L["Hors combat, vos buffs manquants s'afficheront ici, un à la fois : un clic le pose, puis le suivant prend sa place."], 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
		return
	end
	GameTooltip:SetText(self.tip or self.label:GetText() or "", 1, 1, 1)
	GameTooltip:AddLine(L["Clic : %s"]:format(self.spellName or ""), UI.accent[1], UI.accent[2], UI.accent[3])
	if self.why then
		GameTooltip:AddLine(Z.L["Un autre joueur : /lyorune porteur en survolant sa case."], 0.8, 0.8, 0.8, true)
	end
	if self.spell2Name then
		local key = self.spell2Class and "Clic droit : %s (toute sa classe)"
			or self.spell2Raid and "Clic droit : %s (tout le raid)" or "Clic droit : %s (tout son groupe)"
		GameTooltip:AddLine(L[key]:format(self.spell2Name), 0.8, 0.8, 0.8)
	end
	if self.reagent then
		local item = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(self.reagentItem)
		item = type(item) == "string" and not issecret(item) and item or L["son composant"]
		if self.reagent == 0 then
			GameTooltip:AddLine(L["Sans %s dans vos sacs, %s ne peut pas partir : la version simple est proposée, joueur par joueur."]:format(item, self.groupName or ""), 1, 0.6, 0.2, true)
		else
			GameTooltip:AddLine(L["%s : plus que %d dans vos sacs."]:format(item, self.reagent), 1, 0.6, 0.2, true)
		end
	end
	if Z.AurasHidden() then -- champ de bataille, arène : le jeu cache les buffs (BuffMemory.lua)
		GameTooltip:AddLine(L["Buffs cachés par le jeu ici : Lyorune retient vos propres buffs, pas ceux des autres joueurs."], 1, 0.82, 0.3, true)
	end
	GameTooltip:Show()
end

local function RowLeave(self)
	self.hover:Hide()
	GameTooltip:Hide()
end

-- Une ligne : bouton sécurisé du jeu (il lance le sort sur l'unité), créé hors combat
local function Row(index)
	if rows[index] then return rows[index] end
	local row = CreateFrame("Button", "LyoruneBuffsRow" .. index, panel, "SecureActionButtonTemplate")
	row:SetSize(WIDTH - 28, ROW_H)
	row:SetPoint("TOPLEFT", 14, -42 - (index - 1) * (ROW_H + 2))
	row.bg = UI.Paint(UI.Tex(row, "BACKGROUND"), "panel")
	row.bg:SetAllPoints()
	row.hover = UI.Paint(UI.Tex(row, "BORDER"), "accent", 0.18)
	row.hover:SetAllPoints()
	row.hover:Hide()
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(ROW_H - 4, ROW_H - 4)
	row.icon:SetPoint("LEFT", 2, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.label = UI.Text(row, 12)
	row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	row.label:SetPoint("RIGHT", -4, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	row:SetScript("OnEnter", RowEnter)
	row:SetScript("OnLeave", RowLeave)
	row:SetScript("PreClick", NoteTry)
	rows[index] = row
	return row
end

local function SavePosition(self)
	self:StopMovingOrSizing()
	local point, _, relative, x, y = self:GetPoint()
	Z.char.buffPos = { point, math.floor(x + 0.5), math.floor(y + 0.5), relative }
end

-- La croix : tout ce qui manque maintenant est écarté, même ce que la fenêtre ne montre pas (au-delà de dix lignes,
-- buff refusé à l'instant par le jeu)
local shownList = {} -- la dernière liste montrée par la fenêtre
local function Dismiss()
	dismissed = {}
	for _, entry in ipairs(Missing()) do dismissed[MissKey(entry.name, entry.check)] = true end
	for _, entry in ipairs(shownList) do
		if entry.sample then dismissed.sample = true
		elseif entry.why then dismissed[UniqueKey(entry.check)] = true end
	end
end

-- Cette liste propose-t-elle une absence que la croix n'a pas écartée ?
local function HasNews(list)
	local proposed = {}
	for _, entry in ipairs(list) do
		if entry.sample then return not dismissed.sample end
		if entry.why then
			if not dismissed[UniqueKey(entry.check)] then return true end
		else
			proposed[entry.check] = true
		end
	end
	if not next(proposed) then return false end
	for _, entry in ipairs(Missing()) do -- joueur par joueur : une ligne de groupe en compte plusieurs
		if proposed[entry.check] and not dismissed[MissKey(entry.name, entry.check)] then return true end
	end
	return false
end

local function Build()
	panel = UI.Window("LyoruneBuffs", Z.L["Buffs manquants"], WIDTH, 80)
	panel:SetFrameStrata("MEDIUM")
	panel:SetScript("OnDragStop", SavePosition)
	panel.close:SetScript("OnClick", function()
		Dismiss()
		panel:Close()
	end)
	more = UI.Label(panel, 11, nil, "dim")
	more:SetJustifyH("LEFT")
	local elapsed = 0
	panel:SetScript("OnUpdate", function(_, delta) -- portée seulement, et seulement panneau ouvert
		elapsed = elapsed + delta
		if elapsed >= 0.5 then
			elapsed = 0
			UpdateRange()
		end
	end)
	local pos = Z.char.buffPos
	panel:ClearAllPoints()
	panel:SetPoint(pos[1], UIParent, pos[4] or pos[1], pos[2], pos[3])
end

-- Qui reçoit la version de groupe d'une ligne : « Tout le raid » (faux raid du mode test compris), « Tout le
-- groupe » en groupe de 5, « Guerriers » pour une bénédiction supérieure, ou « Groupe N » pour un sort qui ne touche
-- que le groupe de sa cible
local function GroupLabel(entry)
	local L = Z.L
	if entry.greater then return L[Z.blessingClassNames[entry.class] or entry.class] end
	if not entry.whole then return L["Groupe %d"]:format(entry.group) end
	local raid
	if Z.previewActive then raid = Z:PreviewSize() > 5 else raid = IsInRaid() end
	return L[raid and "Tout le raid" or "Tout le groupe"]
end
Z.BuffGroupLabel = GroupLabel -- (pour les tests)

-- Composant de la version de groupe : « composant manquant », ou le nombre qui reste quand il est bas ; sinon nil
local function ReagentNote(entry)
	local count = entry.reagent
	if not count then return end
	if count == 0 then return Z.L["composant manquant"] end
	return Z.L["composants : %d"]:format(count)
end

-- Couleur d'une ligne de groupe : celle de la classe pour une bénédiction supérieure, sinon l'or
local function Color(entry)
	if entry.greater then return Z.ClassColor(entry.class) end
	return unpack(UI.accent)
end

-- Texte d'une entrée : « Tout le raid (nombre) », « Nom (tank) » ou le nom, suivi du composant en orange s'il y a
-- lieu ; et sa couleur
local function EntryText(entry)
	local note = ReagentNote(entry)
	note = note and "  |cffff9933" .. note .. "|r" or ""
	if entry.count then
		return GroupLabel(entry) .. "  |cffb3b3b3(" .. entry.count .. ")|r" .. note, Color(entry)
	elseif entry.why then
		return entry.name .. "  |cffb3b3b3(" .. entry.why .. ")|r" .. note, Z.ClassColor(entry.class)
	end
	return entry.name .. note, Z.ClassColor(entry.class)
end

-- Réglages communs d'un bouton du jeu qui lance le buff d'une entrée (ligne de la fenêtre ou case du bloc)
local function Arm(button, entry)
	-- le jeu ne garde qu'un temps du clic, selon « useOnKeyDown » (sinon son réglage « lancer à l'appui ») : posé au
	-- même sens que RegisterForClicks, sinon un clic n'y lance rien quand les deux réglages diffèrent (C27, comme C11)
	local down = Z.db.castOnDown and true or false
	local unit = not entry.sample and entry.unit or nil -- l'exemple ne lance rien
	local spell1 = not entry.sample and CastFor(entry.spell, entry.unit) or nil
	local spell2 = not entry.sample and CastFor(entry.spell2, entry.unit) or nil
	button.sample = entry.sample
	button.zFake = FakeOf(entry) and entry or nil -- (mode test)
	button.unitToken, button.spellName, button.spell2Name, button.why = entry.unit, entry.spell, entry.spell2, entry.why
	button.spell2Raid, button.spell2Class = entry.spell2 and entry.check.raid, entry.spell2 and entry.greater ~= nil
	button.reagent, button.reagentItem, button.groupName = entry.reagent, entry.reagentItem, entry.greater and entry.greater.name or entry.check.groupSpell
	-- attributs du jeu posés seulement s'ils changent (la même ligne revient à chaque relecture du panneau)
	if button.armed and button.armUnit == unit and button.armSpell1 == spell1 and button.armSpell2 == spell2
		and button.armDown == down then return end
	button:RegisterForClicks(down and "AnyDown" or "AnyUp")
	button:SetAttribute("useOnKeyDown", down)
	button:SetAttribute("unit", unit)
	button:SetAttribute("type1", spell1 and "spell" or nil)
	button:SetAttribute("spell1", spell1)
	button:SetAttribute("type2", spell2 and "spell" or nil)
	button:SetAttribute("spell2", spell2)
	button.armed, button.armUnit, button.armSpell1, button.armSpell2, button.armDown = true, unit, spell1, spell2, down
end

----------------------------------------------------------------------------------------------------
-- Bloc collé aux cadres (« Emplacement : avec les cadres », le départ). Sous la case la plus basse des cadres
-- du groupe, aligné sur la première colonne, à l'échelle et à l'écart des cases ; jamais au-dessus
-- (C100 : le groupe s'arrête assez haut pour lui laisser la place, Z.KeepOnScreen). Une seule case (demande de l'auteur, 22 novembre 2026) : le
-- prochain buff, celui que lance aussi la touche « prochain buff » ; après chaque sort, la case passe au suivant.
-- Bandeau fin (1.37.1, choix de l'auteur) : même disposition pour Barre, Tuile, Carré et Bandeau. Hauteur tirée
-- de la taille du texte (deux lignes), largeur exacte d'une case (1.40.1, C13 : mesurée sur une vraie case, donc
-- juste à toute échelle et en grand raid réduit) ; icône carrée de toute la hauteur, un trait, puis le joueur et,
-- dessous, « +N autres » ou le nom court du sort. Case trop étroite pour le texte (Carré) : icône seule, centrée,
-- « +N » dans son coin (choix de l'auteur), le reste dans l'infobulle. Thème, texture, angles et échelle des cases. Replacé seulement quand les cadres changent (groupe, taille, déplacement, réglages) : aucune
-- boucle, sauf la portée deux fois par seconde quand il est visible.
----------------------------------------------------------------------------------------------------
local LABEL_GAP = 14 -- place de l'étiquette « Groupe » au-dessus des cases (LABEL_SPACE, Frames.lua)
local PANEL_OUTSET = 3 -- débord du fond de groupe autour des cases (Frames.lua)
local TEXT_MIN_W = 40 -- place du texte en dessous de laquelle le bandeau montre l'icône seule et « +N »
local block

-- Nom court d'un sort : « Mot de pouvoir : Robustesse » devient « Robustesse », « 신의 권능: 인내 » devient « 인내 »,
-- « 真言术：韧 » (deux-points large du chinois) devient « 韧 »
local function ShortSpell(name)
	return name and (name:match(".*: (.+)$") or name:match(".*：(.+)$") or name) or ""
end
Z.ShortSpell = ShortSpell

local function Tile(index)
	if tiles[index] then return tiles[index] end
	local tile = CreateFrame("Button", "LyoruneBuffsTile" .. index, block, "SecureActionButtonTemplate")
	tile.bg = UI.Tex(tile, "BACKGROUND")
	tile.bg:SetAllPoints()
	tile.bgRound = UI.RoundTex(tile, "BACKGROUND")
	tile.bgRound:SetAllPoints()
	tile.fill = tile:CreateTexture(nil, "BORDER")
	tile.hover = UI.Tex(tile, "ARTWORK", 1, 1, 1, 0.12)
	tile.hover:Hide()
	tile.icon = tile:CreateTexture(nil, "OVERLAY")
	tile.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	tile.line = tile:CreateTexture(nil, "OVERLAY") -- trait entre l'icône et le texte
	tile.label = UI.Text(tile, 11)
	tile.label:SetWordWrap(false)
	tile.sub = UI.Text(tile, 11)
	tile.sub:SetWordWrap(false)
	tile.border = UI.Border(tile, 1)
	tile:SetScript("OnEnter", RowEnter)
	tile:SetScript("OnLeave", RowLeave)
	tile:SetScript("PreClick", NoteTry)
	tiles[index] = tile
	return tile
end

-- Case des cadres du groupe (pas les tanks, familiers, épinglés ni la cible)
local function MainCell(b)
	local header = b:GetParent()
	return b.unit and not b.extra and not b.isPet and b:IsVisible() and header and header.def and header.def.pos == "pos"
end
Z.MainCell = MainCell -- pour la barre d'incantation (Cast.lua)

-- Les cases sous lesquelles la pile se pose : celles du faux groupe pendant le mode test (C57 : les vraies y sont
-- cachées, la pile tombait au point de départ des cadres, sur la case du Joueur 1), sinon les vraies.
-- Rend la liste et le filtre d'une case à compter.
local function PreviewCell(b) return b:IsVisible() end
local function StackCells()
	if Z.previewActive then return Z:PreviewCells(Z:PreviewSize()), PreviewCell end
	return Z.buttons, MainCell
end

-- Largeur d'une case en unités du bandeau : mesurée sur une case visible (échelles des cadres et du bandeau,
-- grand raid réduit, forme), sinon calculée (seul avec ma case cachée, cadres pas encore placés).
local function CellWidth()
	local eff = block:GetEffectiveScale()
	local cells, counted = StackCells()
	for _, b in ipairs(cells) do
		local w = counted(b) and b:GetWidth()
		if w and not issecret(w) and w > 0 and eff > 0 then return math.floor(w * b:GetEffectiveScale() / eff + 0.5) end
	end
	return (Z.CellSize())
end

-- Taille du bandeau : deux lignes de texte et leurs marges (environ 28 à la taille 11), largeur d'une case
local function BlockHeight(theme, inset)
	local size = Z.db.fontSize + (theme.fontBonus or 0)
	return 2 * size + 4 + 2 * inset, size
end
local function BlockSize(theme, inset) return CellWidth(), BlockHeight(theme, inset) end

-- Habille la case du bloc comme une case des cadres (thème, texture, angles), en bandeau fin : icône à gauche,
-- trait, ligne 1 le joueur (« Vous », « Groupe 3 ») en couleur de classe, ligne 2 « +N autres » s'il en reste
-- (« others » : nombre de buffs après celui-ci), sinon le nom court du sort en gris. Le nom complet est dans
-- l'infobulle. Rend la largeur et la hauteur.
local function StyleTile(tile, entry, others)
	local db, theme, L = Z.db, Z:Theme(), Z.L
	local rounded = db.corners == "ROUND"
	local inset = UI.Inset(theme.borderSize, rounded)
	local w, h, size = BlockSize(theme, inset)
	tile:SetSize(w, h)
	tile.bg:SetVertexColor(unpack(theme.bg))
	tile.bgRound:SetVertexColor(unpack(theme.bg))
	tile.bg:SetShown(not rounded)
	tile.bgRound:SetShown(rounded)
	tile.border:SetThickness(theme.borderSize)
	tile.border:SetColor(theme.border[1], theme.border[2], theme.border[3], 1)
	tile.border:SetRounded(rounded)
	for _, region in ipairs({ tile.fill, tile.hover }) do
		region:ClearAllPoints()
		region:SetPoint("TOPLEFT", inset, -inset)
		region:SetPoint("BOTTOMRIGHT", -inset, inset)
	end
	local text, r, g, b = EntryText(entry)
	tile.fill:SetTexture(UI.BarTexture())
	tile.fill:SetVertexColor(r, g, b, 0.25) -- la couleur de la classe en fond léger : le texte reste lisible
	tile.tip = text
	local icon = math.min(h, w) - 2 * inset
	local narrow = w - 2 * inset - icon - 9 < TEXT_MIN_W -- la place du texte (trait et marges ôtés)
	tile.icon:SetTexture(entry.icon or entry.check.icon)
	tile.icon:ClearAllPoints()
	tile.icon:SetSize(icon, icon)
	local ours, theirs = Z.FontFor(theme.font, true), Z.NameFont(theme.font) -- un texte de Lyorune, un nom venu du jeu
	tile.sub:SetFont(ours, size - 1, theme.flags)
	tile.label:ClearAllPoints()
	tile.sub:ClearAllPoints()
	if narrow then -- icône seule, centrée ; « +N » dans son coin s'il reste d'autres buffs
		tile.icon:SetPoint("CENTER")
		tile.line:Hide()
		tile.label:Hide()
		tile.sub:SetJustifyH("RIGHT")
		tile.sub:SetPoint("BOTTOMRIGHT", tile.icon, "BOTTOMRIGHT", 0, 1)
		tile.sub:SetText(others and others > 0 and ("+" .. others) or "")
		tile.sub:SetTextColor(1, 1, 1)
		tile.sub:SetShown(others and others > 0 or false)
		return w, h
	end
	tile.icon:SetPoint("TOPLEFT", inset, -inset)
	tile.line:Show()
	tile.line:ClearAllPoints()
	tile.line:SetColorTexture(theme.border[1], theme.border[2], theme.border[3], 0.8)
	tile.line:SetWidth(1)
	tile.line:SetPoint("TOPLEFT", tile.icon, "TOPRIGHT", 0, 0)
	tile.line:SetPoint("BOTTOMLEFT", tile.icon, "BOTTOMRIGHT", 0, 0)
	tile.label:SetJustifyH("LEFT")
	tile.sub:SetJustifyH("LEFT")
	tile.label:SetPoint("BOTTOMLEFT", tile.line, "RIGHT", 5, 1)
	tile.label:SetPoint("RIGHT", -inset - 3, 0)
	tile.sub:SetPoint("TOPLEFT", tile.line, "RIGHT", 5, -1)
	tile.sub:SetPoint("RIGHT", -inset - 3, 0)
	local who, font = entry.name, ours
	if entry.count then
		who = GroupLabel(entry)
	elseif entry.unit and not entry.sample and not entry.fake then
		if Z.IsMe(entry.unit) then who = L["Vous"] else font = theirs end
	end
	tile.label:SetFont(font, size, theme.flags)
	tile.label:SetText(who or "")
	tile.label:SetTextColor(r, g, b)
	tile.label:Show()
	if entry.reagent then -- composant manquant ou bas, en orange, avant « +N » (sinon jamais vu dans un groupe)
		local more = others and others > 0 and ("+" .. others .. " · ") or ""
		tile.sub:SetText(more .. ReagentNote(entry))
		tile.sub:SetTextColor(1, 0.6, 0.2)
	elseif others and others > 0 then
		tile.sub:SetText(others == 1 and L["+1 autre"] or L["+%d autres"]:format(others))
		tile.sub:SetTextColor(0.85, 0.85, 0.85)
	else
		tile.sub:SetFont(theirs, size - 1, theme.flags)
		tile.sub:SetText(ShortSpell(entry.spell))
		tile.sub:SetTextColor(0.6, 0.6, 0.6)
	end
	tile.sub:Show()
	return w, h
end

-- Le familier de cette case se tient-il sous les cases (bas : bottom), entre ces deux bords (pixels de l'écran) ?
-- Centré sous son maître (Z.PlacePet) ; en grille, celui d'une rangée du haut reste entre deux rangées. Bord pas
-- encore connu ou caché : oui, la pile ne couvre jamais un familier.
local function PetBetween(owner, petWidth, from, to, bottom)
	local l, r, low = owner:GetLeft(), owner:GetRight(), owner:GetBottom()
	if issecret(l) or issecret(r) or issecret(low) or not l or not r or not low then return true end
	local s = owner:GetEffectiveScale()
	if low * s > bottom + 1 then return false end
	local middle, half = (l + r) / 2 * s, petWidth / 2 * s
	return middle - half < to and middle + half > from
end

-- Groupes en lignes : les familiers sont sous leur maître (C76). Ce qui est posé entre ces deux bords passe dessous
-- seulement s'il y en a un là ; sinon, il reste collé aux cases (C81). La place d'un joueur d'une classe à familier
-- compte, montré ou non : un familier appelé en combat ne couvre rien. Rend la hauteur à sauter.
-- Familiers sous le groupe (Z.PetsBelow, C84) : la pile passe sous leur colonne. Chaque joueur d'une classe à familier
-- compte, montré ou non (un familier appelé en combat ne couvre rien), plus chaque familier montré d'une autre classe
-- (goule, créature contrôlée). Une case qui apparaît ou disparaît replace la pile (Z.PetMoved).
local function PetClass(unit)
	local _, class = UnitClass(unit)
	return not issecret(class) and class and Z.PET_CLASSES[class] and true or false
end
local function BelowDrop()
	local count = 0
	if Z.previewActive then
		for _, pet in pairs(Z:PreviewPets()) do if pet:IsShown() then count = count + 1 end end
	else
		for _, b in ipairs(Z.buttons) do
			local header = b:GetParent()
			if b.isPet and b.unit and b:IsVisible() and header and header.def and header.def.key == "pets" then
				if not PetClass(Z.OwnerUnit(b.unit)) then count = count + 1 end
			elseif MainCell(b) and PetClass(b.unit) then
				count = count + 1
			end
		end
	end
	if count == 0 then return 0 end
	local _, petHeight = Z.PetSize()
	return Z.PetsBelowGap() + count * (petHeight + Z.db.spacing) - Z.db.spacing
end

local function PetDrop(from, to, bottom)
	if Z.PetsBelow() then return BelowDrop() end
	local _, drop = Z.PetRoom()
	local raid
	if Z.previewActive then raid = Z:PreviewSize() > 5 else raid = IsInRaid() end
	if drop == 0 or raid then return 0 end
	if Z.db.groupPanel then return drop end -- le fond de groupe compte toujours cette place
	local petWidth = Z.PetSize()
	if Z.previewActive then
		for index, pet in pairs(Z:PreviewPets()) do
			local owner = pet:IsShown() and Z.PreviewCellOf(index)
			if owner and PetBetween(owner, petWidth, from, to, bottom) then return drop end
		end
		return 0
	end
	for _, b in ipairs(Z.buttons) do
		if b.petCell and MainCell(b) then
			local _, class = UnitClass(b.unit)
			if (b.petCell:IsVisible() or not issecret(class) and class and Z.PET_CLASSES[class])
				and PetBetween(b, petWidth, from, to, bottom) then return drop end
		end
	end
	return 0
end

-- Bord des cases des cadres du groupe (pas les tanks, familiers, épinglés ni la cible), en pixels de l'écran
local function MainCells()
	local left, bottom, top, right, scale
	local cells, counted = StackCells()
	for _, b in ipairs(cells) do
		if counted(b) then
			local l, bt, t, r = b:GetLeft(), b:GetBottom(), b:GetTop(), b:GetRight()
			if l and bt and t and not issecret(l) and not issecret(bt) and not issecret(t) then
				local s = b:GetEffectiveScale()
				l, bt, t = l * s, bt * s, t * s
				left = left and math.min(left, l) or l
				bottom = bottom and math.min(bottom, bt) or bt
				top = top and math.max(top, t) or t
				if r and not issecret(r) then right = math.max(right or 0, r * s) end
				scale = s
			end
		end
	end
	return left, bottom, top, scale, right
end

-- Largeur des cadres du groupe dans les unités de « frame » (au moins une case) : la rangée « Mes recharges »
-- (Cooldowns.lua) passe à la ligne au bord des cadres
function Z.CellsWidth(frame)
	local left, _, _, _, right = MainCells()
	local eff = frame:GetEffectiveScale()
	if left and right and right > left and eff > 0 then return math.floor((right - left) / eff + 0.5) end
	return (Z.CellSize())
end

-- Pose « frame » sous les cadres du groupe, toujours dessous (C100 : Z.KeepOnScreen garde la place), ou sous leur
-- point de départ s'ils sont cachés ; frame.where : « BELOW » ou « ANCHOR ». Sert au bandeau des buffs
-- manquants et à « Mes recharges » (Cooldowns.lua). Aucun bouton du jeu n'est déplacé : marche en combat.
-- frame.depth : distance entre le bas des cases et le haut de « frame », en pixels de l'écran (Z.PlaceInStack).
function Z.PlaceUnderCells(frame)
	local db = Z.db
	local gap = db.spacing + (db.groupPanel and 2 * PANEL_OUTSET or 0) -- le bloc ne touche pas un fond de groupe
	local left, bottom, _, scale = MainCells()
	frame:ClearAllPoints()
	if not left then -- aucune case visible (seul, ma case cachée) : là où les cadres commencent
		frame:SetPoint("TOPLEFT", Z.anchor or UIParent, "BOTTOMLEFT", 0, -LABEL_GAP)
		frame.where, frame.depth = "ANCHOR", 0
		return
	end
	local eff = frame:GetEffectiveScale()
	frame.depth = (gap + PetDrop(left, left + frame:GetWidth() * eff, bottom)) * scale
	local y = bottom - frame.depth
	frame.where = "BELOW"
	-- accroché au point de départ des cadres (comme leurs groupes) : il les suit pendant qu'on les déplace.
	-- Point de départ pas encore mesuré : posé sur l'écran, il sera replacé au prochain changement.
	local anchor = Z.anchor
	local ax, ay = anchor and anchor:GetLeft(), anchor and anchor:GetTop()
	if ax and ay then
		local aEff = anchor:GetEffectiveScale()
		frame:SetPoint("TOPLEFT", anchor, "TOPLEFT", (left - ax * aEff) / eff, (y - ay * aEff) / eff)
	else
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / eff, y / eff)
	end
end

-- Pose « frame » sous les cadres, collée au premier des cadres donnés (le plus proche d'abord) qui est visible
-- du même côté : la pile bandeau des buffs, « Mes recharges », « Mes totems », recharges du groupe.
function Z.PlaceInStack(frame, ...)
	Z.PlaceUnderCells(frame)
	for i = 1, select("#", ...) do
		local above = select(i, ...)
		if above and above:IsShown() and above.where == frame.where then
			local gap = Z.db.spacing
			frame:ClearAllPoints()
			-- collé à celui du dessus, ou plus bas si un familier se tient là (C81)
			local eff = frame:GetEffectiveScale()
			local depth = above.depth + above:GetHeight() * above:GetEffectiveScale() + gap * eff
			local more = math.max(0, frame.depth - depth)
			frame.depth = depth + more
			frame:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap - more / eff)
			return
		end
	end
end

-- Appelle « fn » quand les cadres du groupe changent de taille, apparaissent ou disparaissent (une fois par
-- fonction, dès que les cadres existent). Un seul crochet par cadre, pour toutes les fonctions.
local followers = {}
local function CellsMoved()
	for _, fn in ipairs(followers) do fn() end
end
function Z.FollowCells(fn)
	if #followers == 0 then
		for _, h in ipairs(Z.headers or {}) do
			if h.def and h.def.pos == "pos" then
				h:HookScript("OnSizeChanged", CellsMoved)
				h:HookScript("OnShow", CellsMoved)
				h:HookScript("OnHide", CellsMoved)
			end
		end
	end
	followers[#followers + 1] = fn
end

-- Hauteur gardée sous les cases pour toute la pile, écarts compris, à l'échelle des cadres. La place du bandeau et
-- de toutes mes recharges compte même quand rien n'est montré : le groupe ne bouge pas à chaque buff perdu.
local function StackRoom()
	local db, rooms = Z.db, {}
	if db.buffPanel and db.buffPlace ~= "FREE" and (#Z.buffChecks > 0 or #Z.uniqueChecks > 0) then
		local theme = Z:Theme()
		rooms[1] = (BlockHeight(theme, UI.Inset(theme.borderSize, db.corners == "ROUND")))
	end
	for _, frame in ipairs({ Z.CooldownRow and (Z:CooldownRow()) or false, Z.TotemRow and (Z:TotemRow()) or false }) do
		if frame and (frame.room or 0) > 0 then rooms[#rooms + 1] = frame.room end
	end
	local panel = Z.GroupCooldownPanel and Z:GroupCooldownPanel()
	if panel and panel:IsShown() then rooms[#rooms + 1] = panel:GetHeight() end
	local total = 0
	for _, height in ipairs(rooms) do total = total + height + db.spacing end
	return #rooms > 0 and total - db.spacing or 0, #rooms > 0
end

-- Hauteur des cases d'un groupe complet, étiquettes et familiers compris, à l'échelle des cadres (C100, choix de
-- l'auteur, 21/12/2026) : 5 joueurs, même seul, ou la taille de raid au-dessus (Z.groupSizes). Un joueur qui arrive en
-- combat a donc déjà sa place : le jeu interdit de déplacer les cadres à ce moment-là. Sert aussi quand aucune case
-- ne se mesure (cadres montrés en combat seulement, ma case cachée). 0 : cadres masqués par le joueur.
local function FullRoom()
	if Z.framesHidden then return 0 end
	local db, raid, here = Z.db, IsInRaid(), IsInGroup() and GetNumGroupMembers() or 1
	local count = 5
	if raid then
		count = math.max(here, Z.groupSizes[#Z.groupSizes])
		for _, size in ipairs(Z.groupSizes) do
			if size > 5 and size >= here then count = math.min(count, size) end
		end
	end
	local _, height = Z.CellSize()
	local label = (db.showGroupLabels or db.lockMode == "FREE") and LABEL_GAP or 0
	local per = db.layout == "GRID" and db.gridSize or 5
	local wrap = Z.GroupWrap()
	if raid and db.layout == "GROUP" and (db.horizontal or wrap) then -- un cadre par groupe, l'un sous l'autre
		local last = Z.HighestGroup(math.ceil(count / 5))
		local panel = db.groupPanel and 2 * PANEL_OUTSET or 0
		-- en colonnes, avec un retour à la ligne : une rangée de groupes complets sous l'autre
		if not db.horizontal then return math.ceil(last / wrap) * (label + 5 * (height + db.spacing) + panel) - db.spacing - panel end
		local room = math.min(last, wrap or last) * (label + height + db.spacing + panel)
		if wrap and db.pets == "RAID" then -- moins de lignes de groupes que de lignes de familiers, à leur droite
			local pets = 0
			for i = 1, here do if PetClass("raid" .. i) then pets = pets + 1 end end
			room = math.max(room, label + math.ceil(pets / 5) * (height + db.spacing))
		end
		return room
	end
	local lines = db.horizontal and math.ceil(count / per) or math.min(count, per)
	local total = label + lines * (height + db.spacing) - db.spacing
	if raid then return total end
	if not Z.PetsBelow() then return total + select(2, Z.PetRoom()) end
	-- familiers sous le groupe : ceux des classes à familier présentes, et un par joueur qui peut encore arriver
	local pets = 5 - here + (PetClass("player") and 1 or 0)
	for i = 1, here - 1 do if PetClass("party" .. i) then pets = pets + 1 end end
	if pets <= 0 then return total end
	local _, petHeight = Z.PetSize()
	return total + Z.PetsBelowGap() + pets * (petHeight + db.spacing) - db.spacing
end

-- C100 (choix de l'auteur, 21/12/2026) : la pile reste toujours sous le groupe. Le jeu garde déjà le point de départ
-- des cadres dans l'écran ; il reçoit ici la hauteur du groupe et de sa pile, et arrête le tout au bord du bas, même
-- pendant un déplacement. La position enregistrée ne change pas. Hors combat seulement : des boutons du jeu suivent
-- ce point.
local roomHooked = false
function Z.KeepOnScreen()
	local anchor = Z.anchor
	if not anchor or InCombatLockdown() then return end
	if not roomHooked and Z.headers and #Z.headers > 0 then
		roomHooked = true
		Z.FollowCells(function() Z:Try("bord de l'écran", Z.KeepOnScreen) end)
	end
	local db = Z.db
	local start, aEff = anchor:GetBottom(), anchor:GetEffectiveScale()
	if issecret(start) or not start or aEff <= 0 then return end
	local left, bottom, _, scale, right = MainCells()
	local bars, some = StackRoom()
	local gap = some and db.spacing + (db.groupPanel and 2 * PANEL_OUTSET or 0) or db.groupPanel and PANEL_OUTSET or 0
	-- (mode test : la taille du faux groupe, qui ne change pas en combat)
	local cells = Z.previewActive and left and 0 or FullRoom()
	local total = (math.max(LABEL_GAP, cells > 0 and cells + gap or 0) + bars) * UIParent:GetEffectiveScale() * db.scale / 100
	if left then
		total = math.max(total, start * aEff - bottom + (gap + PetDrop(left, right or left, bottom) + bars) * scale)
	end
	-- plus haut que l'écran (grand raid en lignes) : l'étiquette du premier groupe reste visible
	local most = UIParent:GetHeight() * UIParent:GetEffectiveScale() - 2 * LABEL_GAP * aEff
	local room = math.max(0, math.ceil(math.min(total, most) / aEff))
	if anchor.room and math.abs(room - anchor.room) <= 1 then return end -- (arrondis de l'écran)
	anchor.room = room
	anchor:SetClampRectInsets(0, 0, 0, -room) -- négatif : le bord protégé descend sous le point de départ
end
Z:On("PLAYER_REGEN_ENABLED", function() Z.KeepOnScreen() end) -- groupe changé pendant le combat

local function PlaceBlock()
	Z.PlaceUnderCells(block)
end

-- Toute la pile replacée (bandeau, « Mes recharges », totems, recharges du groupe) : le mode test l'appelle à
-- chaque dessin du faux groupe et à sa fermeture (C57)
function Z.PlaceStack()
	-- (mode vidéo : la pile passe sur le monde 3D avec le faux groupe, puis revient ; voir Z.StackScale)
	for _, frame in ipairs({ block or false, Z.CooldownRow and (Z:CooldownRow()) or false,
		Z.TotemRow and (Z:TotemRow()) or false, Z.GroupCooldownPanel and (Z:GroupCooldownPanel()) or false }) do
		if frame then Z.StackScale(frame) end
	end
	if block and block:IsShown() then PlaceBlock() end
	if Z.PlaceCooldowns then Z.PlaceCooldowns() end
end

-- Un familier collé apparaît ou disparaît (Frames.lua), même celui d'une classe sans familier (créature contrôlée) :
-- la pile se replace, une fois par image. En combat aussi, le bandeau à part (Z:QueueBuffPanel attend la fin).
local petMoved = false
function Z.PetMoved()
	if petMoved or (select(2, Z.PetRoom()) == 0 and not Z.PetsBelow()) then return end
	petMoved = true
	C_Timer.After(0, function()
		petMoved = false
		Z:Try("place des familiers", function()
			Z:QueueBuffPanel()
			if Z.PlaceCooldowns then Z.PlaceCooldowns() end
		end)
	end)
end

-- Échelle d'un cadre de la pile sous les cadres (bandeau des buffs, « Mes recharges », totems, recharges du groupe).
-- Mode vidéo du mode test (Preview.lua) : le faux groupe est posé sur le monde 3D pour rester à l'écran quand Alt+Z
-- cache l'interface ; la pile le suit, à la même taille à l'écran. Hors combat seulement (le bandeau porte des
-- boutons du jeu) ; le mode test se ferme avant le combat et la rend à l'interface.
function Z.StackScale(frame)
	local parent = Z.PreviewLifted and Z.PreviewLifted() and WorldFrame or UIParent
	if frame:GetParent() ~= parent and not InCombatLockdown() then
		frame:SetParent(parent)
		frame:SetFrameStrata("MEDIUM")
	end
	local lift = frame:GetParent() == WorldFrame and UIParent:GetEffectiveScale() / WorldFrame:GetEffectiveScale() or 1
	frame:SetScale(Z.db.scale / 100 * lift)
end

local function BuildBlock()
	block = CreateFrame("Frame", "LyoruneBuffsBlock", UIParent)
	block:SetFrameStrata("MEDIUM")
	local elapsed = 0
	block:SetScript("OnUpdate", function(_, delta) -- portée seulement, et seulement bloc visible
		elapsed = elapsed + delta
		if elapsed >= 0.5 then
			elapsed = 0
			UpdateRange()
		end
	end)
	-- les cadres du groupe changent de taille, apparaissent ou disparaissent : le bloc se replace, une fois
	-- « Mes recharges » se range sous le bandeau quand il est là (Cooldowns.lua)
	local function Follow() if Z.PlaceCooldowns then Z.PlaceCooldowns() end end
	block:HookScript("OnShow", Follow)
	block:HookScript("OnHide", Follow)
	block:HookScript("OnSizeChanged", Follow)
	Z.FollowCells(function() Z:QueueBuffPanel() end)
	block:Hide()
end

local function ShowBlock(list)
	if not block then BuildBlock() end
	local entry, tile = list[1], Tile(1)
	Arm(tile, entry)
	tile:ClearAllPoints()
	Z.StackScale(block) -- avant la mesure de la largeur, qui en dépend
	local w, h = StyleTile(tile, entry, #list - 1)
	tile:SetPoint("TOPLEFT", 0, 0)
	tile:Show()
	block:SetSize(w, h)
	PlaceBlock()
	UpdateRange()
	if not block:IsShown() then block:Show() end
	if Z.PlaceCooldowns then Z.PlaceCooldowns() end
end

-- Fenêtre « où vous voulez » : une ligne par entrée (10 au plus), « et N autres »
local function ShowWindow(list)
	if dismissed and #list > 0 then
		if HasNews(list) then
			dismissed = nil
			if panel then panel.outro:Stop() end -- fondu de la croix en cours : il cacherait la fenêtre rouverte
		else
			list = {}
		end
	end
	shownList = list
	if #list == 0 then
		if panel then panel:Hide() end
		return
	end
	if not panel then Build() end
	local L = Z.L
	local shown = math.min(#list, MAX_ROWS)
	for i = 1, shown do
		local entry, row = list[i], Row(i)
		Arm(row, entry)
		row.icon:SetTexture(entry.icon or entry.check.icon)
		local text, r, g, b = EntryText(entry)
		row.label:SetText(text)
		row.label:SetTextColor(r, g, b)
		row:Show()
	end
	for i = shown + 1, #rows do
		rows[i]:Hide()
		rows[i].unitToken = nil
	end
	local height = 42 + shown * (ROW_H + 2) + 12
	more:ClearAllPoints()
	more:SetPoint("TOPLEFT", 16, -42 - shown * (ROW_H + 2) - 2)
	if #list > shown then
		more:SetText(L["et %d autres"]:format(#list - shown))
		more:Show()
		height = height + 16
	else
		more:Hide()
	end
	panel:SetHeight(height)
	UpdateRange()
	if not panel:IsShown() then panel:Show() end
end

-- Exemple : options ouvertes sur le chapitre Buffs et répartition, où se règlent les buffs, et rien à
-- poser : une case d'exemple montre où et à quoi ressembleront les buffs manquants. Elle ne lance rien.
local function SampleList()
	local window = Z.OptionsWindow and Z:OptionsWindow()
	if not (window and window:IsShown() and Z:OptionChapter() == "Buffs et répartition") then return {} end
	local check = Z.buffChecks[1] or Z.uniqueChecks[1]
	local name = UnitName("player")
	if not check or not name or issecret(name) then return {} end
	return { { check = check, spell = check.spell, icon = check.icon, unit = "player", name = name,
		class = select(2, UnitClass("player")), sample = true } }
end

-- Sur un trajet en vol (griffon, wyverne) avec le réglage « buffHideTaxi » : rien à poser avant l'arrivée.
-- Réponse absente ou secrète : non.
function Z.OnTaxi()
	if not Z.db.buffHideTaxi or not UnitOnTaxi then return false end
	local taxi = UnitOnTaxi("player")
	return not issecret(taxi) and taxi == true
end

function Z:UpdateBuffPanel()
	queued = false
	if InCombatLockdown() then return end -- les boutons du jeu ne bougent plus en combat
	Z.UpdateHiddenSelf() -- ma case cachée (seul) : ma fiche à jour avant la lecture (relit le panneau si elle change)
	if Z.RecheckBearers then Z.RecheckBearers() end -- porteur d'un buff unique changé : les cases se relisent (Auras.lua)
	-- mort ou fantôme : rien ne peut partir avant mon retour (C30)
	local dead = UnitIsDeadOrGhost("player")
	dead = not issecret(dead) and dead
	-- panneau éteint, ou sur un trajet en vol (réglage « buffHideTaxi ») : aucune ligne « Groupe N », les cases
	-- gardent l'icône de la version simple
	local read = not dead and not Z.OnTaxi() and Z.db.buffPanel and (#Z.buffChecks > 0 or #Z.uniqueChecks > 0)
	local list = read and Z.BuffRows() or {}
	if not read then KeepCover({}) wipe(watched) end
	SetNextBuff(list[1])
	if #list == 0 and Z.db.buffPanel then list = SampleList() end
	if Z.db.buffPlace == "FREE" then
		if block then block:Hide() end
		if not Z.db.buffPanel then dismissed = nil end -- éteint puis rallumé : la fenêtre revient
		ShowWindow(list)
	else
		dismissed = nil
		if panel then panel:Hide() end
		if #list == 0 then
			if block then block:Hide() end
		else
			ShowBlock(list)
		end
	end
end

-- Plusieurs cases qui changent presque ensemble : une seule mise à jour du panneau, un dixième de seconde après la
-- première (C67 ; mode performance : trois dixièmes)
function Z:QueueBuffPanel()
	if queued then return end
	queued = true
	C_Timer.After(Z.db.perfMode and 0.3 or 0.1, function() Z:Try("panneau des buffs", Z.UpdateBuffPanel, Z) end)
end

function Z:BuffPanel()
	return panel
end

function Z:BuffBlock()
	return block
end

-- Entrée en combat : le jeu verrouille les boutons juste après cet événement, on cache le panneau avant
Z:On("PLAYER_REGEN_DISABLED", function()
	CombatKey()
	if InCombatLockdown() then return end
	if panel then panel:Hide() end
	if block then block:Hide() end
end)
Z:On("PLAYER_REGEN_ENABLED", function()
	dismissed = nil
	Z:QueueBuffPanel()
end)
Z:OnRosterSettled(function()
	Z:QueueBuffPanel()
	if Z.PlaceCooldowns then Z.PlaceCooldowns() end -- un chasseur a pu changer de place : son familier aussi (C81)
end)
for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
	Z:On(event, function() Z:QueueBuffPanel() end)
end
-- le jeu rend ou reprend la main au départ et à l'arrivée d'un trajet en vol (aussi à chaque peur ou étourdissement :
-- rien en combat, ni sans le réglage « buffHideTaxi »). Il peut ne dire « en vol » qu'un peu après la perte de
-- contrôle : une seconde lecture, une seconde plus tard.
local function ControlChanged(lost)
	if InCombatLockdown() or not Z.db.buffHideTaxi then return end
	Z:QueueBuffPanel()
	if lost then C_Timer.After(1, function() Z:QueueBuffPanel() end) end
end
Z:On("PLAYER_CONTROL_LOST", function() ControlChanged(true) end)
Z:On("PLAYER_CONTROL_GAINED", function() ControlChanged(false) end)
-- un composant compté par le panneau change dans les sacs (achat, sort de groupe lancé) : relecture, hors combat
Z:On("BAG_UPDATE_DELAYED", function()
	if InCombatLockdown() then return end
	for item, count in pairs(reagentSeen) do
		if Z.ReagentCount(item) ~= count then Z:QueueBuffPanel() return end
	end
end)

-- /lyorune porteur [nom] : le joueur qui reçoit mes buffs uniques à la place du tank (le joueur survolé, ou ma
-- cible). Le même joueur une 2e fois, ou sans joueur : retour au tank. Gardé pour ce personnage.
function Z:BuffTargetCommand(text)
	local L, target = Z.L, Z.char.buffTarget
	local name
	if text and text ~= "" then
		name = Z.CleanPinName(text)
	else
		local hovered = Z.hovered and Z.hovered:IsVisible() and Z.hovered.unit
		name = Z.UnitPinName(hovered) or Z.UnitPinName("target")
	end
	target.byId = nil -- la commande vaut pour tous mes buffs uniques : les choix par buff s'effacent
	if not name or name == target.name then
		target.name = nil
		Z:Print(L["buffs uniques : de retour sur le tank."])
	else
		target.name = name
		Z:Print(L["buffs uniques : %s les recevra."]:format(name))
	end
	Z:QueueBuffPanel()
end
