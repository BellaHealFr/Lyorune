-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Roles.lua : ma spécialisation, et le rôle montré pour chaque joueur (C43).
-- Deux notions séparées :
--   - ma spécialisation (Z.MySpec) : mon arbre de talents le plus rempli, toutes classes ; elle choisit mes buffs ;
--   - le rôle montré (Z.UnitRole) : celui du groupe. Hors druide, le rôle donné par le jeu passe avant mes talents,
--     qui servent seulement quand le jeu ne donne aucun rôle.
-- Sur WoW Forever, le jeu change le rôle du druide selon sa forme (ours : tank, félin : DPS) et la forme
-- normale ne le remet pas : un druide Restauration resté « DPS » après un passage en félin. Lyorune prend donc,
-- pour les classes de Z.talentRoles (Data.lua), le rôle de l'arbre de talents le plus rempli :
--   - le mien est lu dans mes talents, relu quand ils changent (jamais en combat : le jeu l'interdit) ;
--   - celui des autres arrive par un message invisible (Comm.lua), seulement s'ils ont Lyorune.
-- Arbre sans rôle fixe (Combat farouche) ou rien de connu : le rôle donné par le jeu.
-- Message (préfixe « Lyorune ») : T:H soigneur, T:D DPS, T:T tank, T:- aucun rôle tiré des talents.

local _, Z = ...
local UI = Z.UI
local issecret = Z.IsSecret


local LETTER = { HEALER = "H", DAMAGER = "D", TANK = "T" }
local FROM_LETTER = { H = "HEALER", D = "DAMAGER", T = "TANK" }
local MAX_ENTRIES = 80        -- jamais plus de rôles reçus en mémoire
local GATHER = 3              -- annonces demandées en rafale (arrivée dans un raid) : une seule, 3 secondes après
local RETRY = 10              -- annonce freinée hors combat : un nouvel essai 10 secondes après
local SOON, AGAIN = 0.1, 1    -- talents changés : lus presque aussitôt, puis relus (points arrivés en retard)

local mySpec, specRole        -- mon arbre le plus rempli (groupe C_Traits), et son rôle (Z.talentTrees), toutes classes
local specName, specIcon      -- son nom et son icône, donnés par le jeu
local myRole                  -- le même rôle, seulement s'il passe avant celui du jeu (Z.talentRoles) : annoncé au groupe
local myTree                  -- place de mon arbre le plus rempli (1 à 3), toutes classes : peinture des thèmes de classe
local myKey                   -- la clé de mon nom (Comm.lua), gardée une fois connue
local ready = false           -- mes talents ont été lus au moins une fois : rien n'est annoncé avant
local others, otherCount = {}, 0 -- clé du nom -> rôle annoncé (false : aucun rôle tiré des talents)
local sentRole = false        -- dernier rôle annoncé au groupe (false : rien encore)
local pending = false         -- annonce ratée (combat de boss, envoi freiné) : refaite plus tard
local gatherAt, retryAt = -60, -60 -- heure de la dernière annonce groupée, du dernier nouvel essai
local gathering = false       -- une annonce groupée est prévue
local readAfterCombat = false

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
end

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
	local before = TalentsFirst() and role or nil
	if role ~= specRole or before ~= myRole then
		specRole, myRole = role, before
		Refresh()
	end
	-- Première lecture : le groupe apprend mon rôle ; ensuite, seulement s'il change
	Announce(first)
	-- Ma spécialisation a changé : mes buffs, la touche et les repères suivent, en un seul passage
	if specChanged and not fromSpells and Z.QueueSpells then Z.QueueSpells() end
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
end)

-- Groupe stable : les rôles des joueurs partis sont oubliés (un druide qui revient en ayant changé de talents
-- ou sans Lyorune ne garde pas l'ancien), et une annonce ratée est refaite
Z:OnRosterSettled(function()
	if otherCount > 0 and Z.CommGroupKeys then
		local present = Z.CommGroupKeys()
		for key in pairs(others) do
			if not present[key] then others[key], otherCount = nil, otherCount - 1 end
		end
	end
	if pending then Announce(true) end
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

-- Le rôle montré pour ce joueur : « TANK », « HEALER », « DAMAGER », « NONE », ou nil si le jeu le garde secret.
-- Le mien : druide, mes talents puis le jeu ; autre classe, le jeu, puis mes talents s'il ne donne aucun rôle.
function Z.UnitRole(unit)
	local game = UnitGroupRolesAssigned(unit)
	if issecret(game) then game = nil end
	if not Z.db.talentRole or (not specRole and otherCount == 0) or not Z.CommKey then return game end
	local name = GetUnitName(unit, true)
	if not name or issecret(name) then return game end
	local key = Z.CommKey(name)
	myKey = myKey or Z.CommKey(UnitName("player"))
	if key == myKey then return myRole or (game == "NONE" and specRole) or game end
	return others[key] or game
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
	local fromTalents = Z.db.talentRole and specRole and shown == specRole and (myRole or game == "NONE")
	Z:Print((L["talents : %s ; rôle de ces talents : %s ; rôle donné par le jeu : %s ; rôle montré : %s (%s)."]):format(
		tree, words[specRole or "NONE"], words[game] or "?", words[shown] or "?", fromTalents and L["d'après vos talents"] or L["d'après le jeu"]))
end
