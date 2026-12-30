-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Roles.lua : ma spécialisation, et le rôle montré pour chaque joueur (C43).
-- Deux notions séparées :
--   - ma spécialisation (Z.MySpec) : mon arbre de talents le plus rempli, toutes classes ; elle choisit mes buffs ;
--   - le rôle montré (Z.UnitRole) : celui du groupe. Hors druide, le rôle donné par le jeu passe avant mes talents,
--     qui servent seulement quand le jeu ne donne aucun rôle. En raid, un joueur sans rôle désigné tank principal par
--     le chef de raid est tank, quels que soient ses talents ; GROUP_ROSTER_UPDATE, déjà suivi, prévient du changement.
-- Sur WoW Forever, le jeu change le rôle du druide selon sa forme (ours : tank, félin : DPS) et la forme
-- normale ne le remet pas : un druide Restauration resté « DPS » après un passage en félin. Lyorune prend donc,
-- pour les classes de Z.talentRoles (Data.lua), le rôle de l'arbre de talents le plus rempli :
--   - le mien est lu dans mes talents, relu quand ils changent (jamais en combat : le jeu l'interdit) ;
--   - celui des autres arrive par un message invisible (Comm.lua), s'ils ont Lyorune.
-- Pour toutes les classes, d'autres addons de groupe s'annoncent leur spécialisation (préfixe « LibSpec ») : Lyorune la
-- lit, sans jamais rien envoyer sur ce préfixe. Elle sert quand le jeu ne donne aucun rôle à ce joueur ; pour un druide
-- sans Lyorune, elle passe avant le rôle du jeu, comme son propre message l'aurait fait.
-- Arbre sans rôle fixe (Combat farouche) ou rien de connu : le rôle donné par le jeu.
-- Message (préfixe « Lyorune ») : T:H soigneur, T:D DPS, T:T tank, T:- aucun rôle tiré des talents.
-- Message (préfixe « LibSpec ») : « numéro d'arbre,talents » ; Combat farouche : « 11347,talents,TANK » ou « ,DAMAGER ».

local _, Z = ...
local UI = Z.UI
local issecret = Z.IsSecret


local LETTER = { HEALER = "H", DAMAGER = "D", TANK = "T" }
local FROM_LETTER = { H = "HEALER", D = "DAMAGER", T = "TANK" }
local MAX_ENTRIES = 80        -- jamais plus de rôles reçus en mémoire
local GATHER = 3              -- annonces demandées en rafale (arrivée dans un raid) : une seule, 3 secondes après
local RETRY = 10              -- annonce freinée hors combat : un nouvel essai 10 secondes après
local GROUPED_REFRESH = 0.2   -- spécialisations reçues en rafale : cases et buffs relus une seule fois
local SOON, AGAIN = 0.1, 1    -- talents changés : lus presque aussitôt, puis relus (points arrivés en retard)

local mySpec, specRole        -- mon arbre le plus rempli (groupe C_Traits), et son rôle (Z.talentTrees), toutes classes
local specName, specIcon      -- son nom et son icône, donnés par le jeu
local myRole                  -- le même rôle, seulement s'il passe avant celui du jeu (Z.talentRoles) : annoncé au groupe
local myTree                  -- place de mon arbre le plus rempli (1 à 3), toutes classes : peinture des thèmes de classe
local ready = false           -- mes talents ont été lus au moins une fois : rien n'est annoncé avant
local others, otherCount = {}, 0 -- clé du nom -> rôle annoncé (false : aucun rôle tiré des talents)
local specs, specCount = {}, 0 -- clé du nom -> spécialisation annoncée par un autre addon : { tree = numéro d'arbre,
                              --   role = son rôle (false : pas de rôle fixe), said = rôle du message (Combat farouche),
                              --   first = sa classe fait passer les talents avant le jeu (Z.talentRoles) }
local sentRole = false        -- dernier rôle annoncé au groupe (false : rien encore)
local pending = false         -- annonce ratée (combat de boss, envoi freiné) : refaite plus tard
local gatherAt, retryAt = -60, -60 -- heure de la dernière annonce groupée, du dernier nouvel essai
local gathering = false       -- une annonce groupée est prévue
local readAfterCombat = false
local tankForm = false        -- je suis dans une posture ou une forme de tank (Z.MyTankForm, Data.lua)

-- Le groupe de talents le plus rempli (C_Traits : les trois arbres de Forever sont des groupes d'un même arbre).
-- Rend lisible (vrai ou faux), puis le groupe (table du jeu), ses points et sa place dans la liste du jeu (1 à 3 : l'arbre de
-- gauche à droite, comme le jeu les pose sur la peinture de la classe, Blizzard_ClassTalentsFrame.lua de Camelot).
-- Sans aucun point : lisible, sans groupe.
-- Une réponse absente, mal formée ou secrète rend « illisible » : le rôle déjà connu est gardé.
local function BestGroup()
	local CT, TR = C_ClassTalents, C_Traits
	if not (CT and CT.GetActiveConfigID and TR and TR.GetConfigInfo and TR.GetGroupDisplayInfoByTreeID and TR.GetGroupCurrencyInfo) then return false end
	local ok, config = pcall(CT.GetActiveConfigID)
	if not ok or type(config) ~= "number" then return false end
	-- Points préparés, pas encore appris : le jeu les compterait. Le rôle connu reste, la validation fera relire.
	if TR.ConfigHasStagedChanges then
		local okStaged, staged = pcall(TR.ConfigHasStagedChanges, config)
		if okStaged and not issecret(staged) and staged then return false end
	end
	local okInfo, info = pcall(TR.GetConfigInfo, config)
	local tree = okInfo and type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
	if type(tree) ~= "number" then return false end
	local okGroups, groups = pcall(TR.GetGroupDisplayInfoByTreeID, tree)
	if not okGroups or type(groups) ~= "table" or not groups[1] then return false end
	local best, bestSpent, bestPlace = nil, 0, nil
	for place, group in ipairs(groups) do
		local id = type(group) == "table" and group.groupID
		if type(id) ~= "number" then return false end
		local okSpent, currency = pcall(TR.GetGroupCurrencyInfo, config, { id })
		local entry = okSpent and type(currency) == "table" and currency[1]
		local list = type(entry) == "table" and entry.currencyInfos
		local spent = type(list) == "table" and type(list[1]) == "table" and list[1].spent
		if type(spent) ~= "number" or issecret(spent) then return false end
		if spent > bestSpent then best, bestSpent, bestPlace = group, spent, place end
	end
	return true, best, bestSpent, bestPlace
end

-- Mes talents passent avant le rôle donné par le jeu (druide)
local function TalentsFirst()
	local _, class = UnitClass("player")
	return not issecret(class) and Z.talentRoles[class or ""] == true
end

local function Text(value)
	return type(value) == "string" and not issecret(value) and value ~= "" and value or nil
end

local function Refresh()
	if Z.RefreshRoles then Z.RefreshRoles() end -- Frames.lua : l'icône et ce qui dépend du rôle
	if Z.RecheckAllBuffs then Z.RecheckAllBuffs() end -- buffs de tank, bénédictions, porteur d'un buff unique
	if Z.CheckTankBuff then Z.CheckTankBuff() end -- mon buff de tank posé sans être le tank (Data.lua)
end

-- Ma posture ou ma forme de tank (Posture défensive, Forme d'ours) : sans rôle du groupe, elle me fait tank.
-- Relue à chaque changement de forme, rien n'est refait si elle ne
-- change pas de sens (un druide change souvent de forme).
-- En combat, seule l'icône suit : les buffs ne se relisent pas (Auras.lua) et la relecture attend la fin du combat.
local formLater = false
local function ReadForm()
	local now = Z.MyTankForm()
	if now ~= tankForm then
		tankForm = now
		if not InCombatLockdown() then Refresh()
		else
			if Z.RefreshRoles then Z.RefreshRoles() end
			formLater = true
		end
	end
end
Z:On("UPDATE_SHAPESHIFT_FORM", ReadForm)
Z:On("PLAYER_ENTERING_WORLD", ReadForm)

-- Annonce de mon rôle au groupe, seulement s'il a changé depuis la dernière (force : nouveau venu dans le groupe).
-- Plusieurs annonces forcées en quelques secondes (arrivée dans un raid) n'en font qu'une.
local Announce
local function Send()
	if not ready or not Z.db.syncEnabled or not IsInGroup() or not TalentsFirst() or not Z.CommSendGroup then return end
	local role = myRole or "-"
	if Z.CommSendGroup("T:" .. (LETTER[role] or "-")) then
		sentRole, pending = role, false
		return
	end
	-- Freiné ou bloqué : un nouvel essai plus tard ; en combat, à la sortie du combat
	pending = true
	if GetTime() - retryAt >= RETRY and not InCombatLockdown() then
		retryAt = GetTime()
		C_Timer.After(RETRY, function() if pending then Announce(true) end end)
	end
end
Announce = function(force)
	if gathering and GetTime() - gatherAt <= GATHER + 1 then return end -- déjà prévue : elle partira avec l'état du moment
	if not force then
		if (myRole or "-") ~= sentRole then Send() end
		return
	end
	if GetTime() - gatherAt < GATHER then return end
	gatherAt, gathering = GetTime(), true
	C_Timer.After(GATHER, function() gathering = false Send() end)
end
Z.AnnounceTalentRole = Announce

-- Place de mon arbre de talents le plus rempli (1 à 3), nil sans aucun point ou avant la première lecture
function Z.MyTalentTree()
	return myTree
end

-- Ma spécialisation : le numéro de mon arbre le plus rempli, son rôle (nil : pas de rôle fixe, ou arbre inconnu), son
-- nom et son icône. nil sans aucun point ou avant la première lecture.
function Z.MySpec()
	return mySpec, specRole, specName, specIcon
end

-- Relit mes talents. En combat, le jeu interdit d'en changer et peut cacher les points : lecture à la sortie du
-- combat. Illisible : tout ce qui est connu reste. Plus aucun point alors que j'en avais : cru seulement à la
-- relecture (sure), les points peuvent arriver un peu après le changement de spécialisation.
-- fromSpells : appelé par la relecture de mes sorts (Core.lua), qui refait déjà tout le reste.
local function Read(sure, fromSpells)
	if InCombatLockdown() then readAfterCombat = true return end
	local readable, group, _, tree = BestGroup()
	if not readable or (not group and mySpec and not sure) then return end
	local treeChanged, spec = tree ~= myTree, group and group.groupID
	local specChanged = spec ~= mySpec
	myTree, mySpec = tree, spec
	specName, specIcon = group and Text(group.displayName), group and not issecret(group.icon) and group.icon or nil
	local role = spec and Z.talentTrees[spec] or nil
	local first = not ready
	ready = true
	specRole, myRole = role, TalentsFirst() and role or nil
	-- Première lecture : le groupe apprend mon rôle ; ensuite, seulement s'il change
	Announce(first)
	-- Ma spécialisation a changé : mon rôle, mes buffs, la touche et les repères suivent, en un seul passage
	if specChanged and not fromSpells and Z.QueueSpells then Z.QueueSpells() end
	-- (et mon buff de tank resté posé sans être le tank : averti avant le prochain combat, Data.lua)
	if specChanged and Z.CheckTankBuff then Z.CheckTankBuff() end
	-- Peinture du thème « Ma classe » : après le rôle, une erreur d'affichage ne l'empêche jamais
	if treeChanged and UI and UI.Repaint and Z.db and Z.db.windowTheme == "CLASS" then Z:Try("peinture des talents", UI.Repaint) end
end
-- Les événements de talents arrivent par paquets : une lecture rapide pour tout le paquet, et une relecture une
-- seconde après le dernier. Aucune boucle.
local queued, burst = false, 0
local function ReadSoon()
	if not queued then
		queued = true
		C_Timer.After(SOON, function() queued = false Z:Try("mes talents", Read) end)
	end
	burst = burst + 1
	local mine = burst
	C_Timer.After(AGAIN, function() if mine == burst then Z:Try("mes talents", Read, true) end end)
end
function Z.ReadTalents(fromSpells) Read(false, fromSpells) end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	Z:On(event, ReadSoon)
end
-- Sortie de combat : la lecture remise à plus tard, puis l'annonce ratée (combat de boss, match JcJ)
Z:On("PLAYER_REGEN_ENABLED", function()
	if readAfterCombat then readAfterCombat = false ReadSoon() end
	if pending then Announce(true) end
	if formLater then formLater = false Refresh() else Z.CheckTankBuff() end -- (Refresh relit aussi mon buff de tank)
end)

-- Groupe stable : les rôles des joueurs partis sont oubliés (un druide qui revient en ayant changé de talents
-- ou sans Lyorune ne garde pas l'ancien), et une annonce ratée est refaite
Z:OnRosterSettled(function()
	if (otherCount > 0 or specCount > 0) and Z.CommGroupKeys then
		local present = Z.CommGroupKeys()
		for key in pairs(specs) do
			if not present[key] then specs[key], specCount = nil, specCount - 1 end
		end
		for key in pairs(others) do
			if not present[key] then others[key], otherCount = nil, otherCount - 1 end
		end
	end
	if pending then Announce(true) end
	Z.CheckTankBuff() -- (arrivée dans un groupe, rôle changé)
end)

-- Message reçu d'un membre du groupe (Comm.lua a déjà vérifié le préfixe, le débit et l'appartenance au groupe)
function Z.TalentRoleReceive(letter, sender)
	if not Z.CommKey or (letter ~= "-" and not FROM_LETTER[letter]) then return end
	local key = Z.CommKey(sender)
	local role = FROM_LETTER[letter] or false
	if others[key] == role then return end
	if others[key] == nil then
		if otherCount >= MAX_ENTRIES then wipe(others) otherCount = 0 end
		otherCount = otherCount + 1
	end
	others[key] = role
	Refresh()
end

-- Spécialisation annoncée par l'addon d'un autre joueur (Comm.lua a vérifié le préfixe, le canal, le débit et que
-- l'expéditeur est cette unité du groupe). Arbre inconnu, d'une autre classe, ou message mal formé : ignoré.
-- À l'arrivée dans un raid, tout le monde répond en même temps : les cases et les buffs sont relus une seule fois, et
-- seulement si quelque chose change pour un joueur.
local refreshQueued = false
function Z.SpecReceive(text, sender, unit)
	if #text > 255 then return end
	local number, rest = text:match("^(%d+),(.*)$")
	local tree = number and #number <= 6 and tonumber(number)
	local role = tree and Z.talentTrees[tree]
	if role == nil or not tree then return end
	local _, class = UnitClass(unit)
	if not class or issecret(class) or not Z.classTrees[class] or Z.classTrees[class][tree] == nil then return end
	local said
	if role == false then -- pas de rôle fixe : celui du message, absent dans les anciennes versions
		said = rest:match("^[^,]*,(.*)$")
		if said and said ~= "TANK" and said ~= "DAMAGER" then return end
	end
	local key = Z.CommKey(sender)
	local old = specs[key]
	if old and old.tree == tree and old.said == said then return end
	local before = Z.UnitRole(unit)
	if not old then
		if specCount >= MAX_ENTRIES then wipe(specs) specCount = 0 end
		specCount = specCount + 1
	end
	specs[key] = { tree = tree, role = role, said = said, first = Z.talentRoles[class] == true }
	if Z.UnitRole(unit) == before and not Z.blessingForTree[tree] and not (old and Z.blessingForTree[old.tree]) then return end
	if refreshQueued then return end
	refreshQueued = true
	C_Timer.After(GROUPED_REFRESH, function() refreshQueued = false Z:Try("rôles du groupe", Refresh) end)
end

-- La clé du nom de ce joueur, ou nil (nom secret) ; vrai si c'est moi
local function KeyOf(unit)
	local name = Z.CommKey and GetUnitName(unit, true)
	if not name or issecret(name) then return nil end
	local key = Z.CommKey(name)
	return key, key == Z.CommMyKey()
end

-- La spécialisation connue de ce joueur (numéro d'arbre), ou nil : la mienne, ou celle annoncée par son addon
function Z.UnitSpec(unit)
	if not Z.db.talentRole or (not mySpec and specCount == 0) then return nil end
	local key, mine = KeyOf(unit)
	if mine then return mySpec end
	local spec = key and Z.db.syncEnabled and specs[key]
	return spec and spec.tree or nil
end

-- Le rôle montré pour ce joueur : « TANK », « HEALER », « DAMAGER », « NONE », ou nil si le jeu le garde secret.
-- Sans rôle du jeu : le tank principal désigné dans le raid, avant tout talent.
-- Druide : ses talents (les miens, annoncés par Lyorune, ou par un autre addon), puis le jeu.
-- Autre classe : le jeu, puis les talents s'il ne donne aucun rôle.
function Z.UnitRole(unit)
	local game = UnitGroupRolesAssigned(unit)
	if issecret(game) then game = nil end
	if game == "NONE" and Z.IsMainTank(unit) then return "TANK" end
	-- moi, sans rôle du groupe, en posture ou forme de tank : tank (le druide garde d'abord le rôle de ses talents)
	if game == "NONE" and tankForm then
		if not (TalentsFirst() and myRole) and Z.IsMe(unit) then return "TANK" end
	end
	if not Z.db.talentRole or (not specRole and otherCount == 0 and specCount == 0) then return game end
	local _, class = UnitClass(unit)
	-- Le cas courant : le jeu donne un rôle, et il passe avant les talents de cette classe. Aucun nom à lire.
	if game ~= "NONE" and not issecret(class) and not Z.talentRoles[class or ""] then return game end
	local key, mine = KeyOf(unit)
	if not key then return game end
	if mine then return myRole or (game == "NONE" and specRole) or game end
	if not Z.db.syncEnabled then return game end -- synchronisation coupée : plus rien de reçu ne compte
	local told = others[key]
	if told then return told end
	local spec = specs[key]
	if not spec then return game end
	if game == "NONE" then return spec.role or spec.said or game end
	return spec.first and told == nil and spec.role or game
end

-- Tank, et le groupe le dit (rôle du jeu ou tank principal du raid) : il passe avant un joueur dont seuls les
-- talents disent tank, pour un buff unique (Buffs.lua). role : ce que Z.UnitRole rend pour lui.
function Z.SureTank(unit, role)
	if issecret(role) or role ~= "TANK" then return false end
	local game = UnitGroupRolesAssigned(unit)
	return not issecret(game) and game == "TANK" or Z.IsMainTank(unit)
end

-- /lyorune role : ma spécialisation, mon rôle et d'où il vient, pour un essai en jeu
function Z:RoleCommand()
	local L = Z.L
	local words = { TANK = L["Tank"], HEALER = L["Soigneur"], DAMAGER = L["Dégâts"], NONE = L["aucun"] }
	local game = UnitGroupRolesAssigned("player")
	if issecret(game) then game = nil end
	local readable, group, spent = BestGroup()
	local tree = L["illisible"]
	if readable then
		tree = group and ("%s (%d), %s"):format(Text(group.displayName) or "?", group.groupID, (L["%d points"]):format(spent)) or L["aucun point"]
	end
	local shown = Z.UnitRole("player")
	local mainTank = game == "NONE" and Z.IsMainTank("player")
	local fromForm = game == "NONE" and tankForm and shown == "TANK" and not (TalentsFirst() and myRole)
	local fromTalents = Z.db.talentRole and specRole and shown == specRole and (myRole or game == "NONE")
	local source = mainTank and L["tank principal du raid"] or fromForm and L["d'après votre posture ou forme"]
		or fromTalents and L["d'après vos talents"] or L["d'après le jeu"]
	Z:Print((L["talents : %s ; rôle de ces talents : %s ; rôle donné par le jeu : %s ; rôle montré : %s (%s)."]):format(
		tree, words[specRole or "NONE"], words[game] or "?", words[shown] or "?", source))
	-- les autres joueurs dont l'addon a annoncé la spécialisation : le rôle que Lyorune montre pour eux
	if specCount == 0 or not Z.db.syncEnabled or not Z.CommGroupUnit then return end
	local list = {}
	for key in pairs(specs) do
		local unit = Z.CommGroupUnit(key)
		local name = unit and GetUnitName(unit, true)
		if name and not issecret(name) then list[#list + 1] = Z.CommShort(name) .. " (" .. (words[Z.UnitRole(unit)] or "?") .. ")" end
	end
	if #list == 0 then return end
	table.sort(list)
	Z:Print((L["spécialisation annoncée par leurs addons, rôle montré : %s."]):format(table.concat(list, ", ")))
end
