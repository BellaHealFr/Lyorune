-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Talents.lua : lire mes talents, et poser un build en « tout ou rien ».
-- Rien ici ne connaît le code à coller ni le site : un build est une simple liste.
--   build = { ordered = vrai ou faux, { node = numéro du talent, spell = numéro du sort, points = nombre }, ... }
--   ordered : la liste est un ordre (montée de niveau) ; sans assez de points, le début du build seulement est posé.
--   sinon : seul le résultat compte, le jeu ouvre les rangées au fur et à mesure ; sans assez de points, rien n'est posé.
-- Le déroulement : tout vérifier, préparer tous les points (rien n'est encore appris), valider une seule fois. Au moindre
-- refus, les points préparés sont annulés. Les rangées et les talents exigés sont demandés au jeu, jamais recalculés ici.
-- Un numéro de talent ne suffit pas : un correctif du jeu peut y mettre un autre sort. Les deux doivent concorder.

local _, Z = ...
local issecret = Z.IsSecret

local TIMEOUT = 15   -- sans réponse du jeu après la validation (son incantation dure quelques secondes)
local SETTLE = 0.5   -- le jeu annonce la fin : les rangs sont relus aussitôt, puis une demi-seconde après

local LATE = 30      -- après un échec annoncé, une réponse tardive du jeu est encore écoutée ce temps-là

local waiting        -- validation en cours : { config = numéro, ranks = talent -> rang voulu, count, left, done = fonction }
local late           -- la dernière validation dite ratée, si jamais elle aboutit quand même
local undoLater      -- annulation refusée pendant un combat : refaite à la sortie (numéro de configuration)

-- Une fonction du jeu, sans erreur possible : rien si elle manque, échoue ou répond une valeur secrète
local function Call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if not ok or issecret(a) then return nil end
	return a, not issecret(b) and b or nil, not issecret(c) and c or nil
end

-- La même chose pour ce qui prépare, annule ou valide : l'essai en jeu note la vraie réponse (Z.TalentTrace, PROVISOIRE)
local function Act(group, name, ...)
	local fn = group and group[name]
	if not Z.TalentTrace then return Call(fn, ...) end
	local ok, a, b, c = false, "absente", nil, nil
	if fn then ok, a, b, c = pcall(fn, ...) end
	Z.TalentTrace(name, select(2, ...), ok, a, b, c)
	if ok then return Call(function() return a, b, c end) end
end

local function Number(value)
	return type(value) == "number" and not issecret(value) and value or nil
end

local function Table(value)
	return type(value) == "table" and not issecret(value) and value or nil
end

local function Traits() return C_Traits or {} end

-- Les sorts d'un talent (un choix en a plusieurs) : sort -> son entrée dans le jeu, puis le premier sort
local function Spells(config, info)
	local spells, first = {}, nil
	for _, entry in ipairs(Table(info.entryIDs) or {}) do
		local data = Table(Call(Traits().GetEntryInfo, config, entry))
		local definition = data and Number(data.definitionID)
		local known = definition and Table(Call(Traits().GetDefinitionInfo, definition))
		local spell = known and (Number(known.spellID) or Number(known.overriddenSpellID))
		if spell then
			spells[spell] = entry
			first = first or spell
		end
	end
	return spells, first
end

-- Mes talents dans la spécialisation active, ou rien si le jeu ne les donne pas :
--   { config, tree, free = points libres, groups = branches du jeu, list = talents, nodes = numéro -> talent }
--   talent : { node, spell, spells, choice = plusieurs sorts au choix, rank, max, info = réponse du jeu }. Le rang compte aussi les points préparés.
function Z.ReadTalentTree()
	local TR = Traits()
	local config = Number(Call(C_ClassTalents and C_ClassTalents.GetActiveConfigID))
	local about = config and Table(Call(TR.GetConfigInfo, config))
	local tree = about and Table(about.treeIDs) and Number(about.treeIDs[1])
	local ids = tree and Table(Call(TR.GetTreeNodes, tree))
	local money = ids and Table(Call(TR.GetTreeCurrencyInfo, config, tree, false))
	local free = money and Table(money[1]) and Number(money[1].quantity)
	if not free then return nil end
	local talents = { config = config, tree = tree, free = free, list = {}, nodes = {},
		groups = Table(Call(TR.GetGroupDisplayInfoByTreeID, tree)) or {} }
	for _, id in ipairs(ids) do
		local info = Table(Call(TR.GetNodeInfo, config, id))
		local rank, max = info and Number(info.ranksPurchased), info and Number(info.maxRanks)
		if info and not (rank and max) then return nil end -- lecture incomplète : un point oublié fausserait tout
		if info and max > 0 then
			local spells, spell = Spells(config, info)
			local talent = { node = id, spell = spell, spells = spells, choice = #(Table(info.entryIDs) or {}) > 1, rank = rank, max = max, info = info }
			talents.list[#talents.list + 1] = talent
			talents.nodes[id] = talent
		end
	end
	if not talents.list[1] then return nil end
	return talents
end

-- Des points préparés, pas encore validés ? Rien si le jeu ne répond pas.
local function Staged(config)
	return Call(Traits().ConfigHasStagedChanges, config)
end
Z.TalentsStaged = Staged

-- Tout ce qui manque à mes talents pour ce build, sans compter mes points libres : la liste des achats (un par rang) et
-- les rangs que le build demande. Sinon rien, la raison, et le talent en cause.
function Z.MissingTalents(talents, build)
	local wanted, order = {}, {}
	if type(build) ~= "table" or build[1] == nil then return nil, "INVALID" end
	for _, step in ipairs(build) do
		local points = type(step) == "table" and step.points
		if type(points) ~= "number" or points < 1 or points % 1 ~= 0 then return nil, "INVALID", step end
		local talent = talents.nodes[step.node]
		if not talent then return nil, "UNKNOWN", step end
		if not talent.spells[step.spell] then return nil, "CHANGED", step end
		if talent.choice then return nil, "CHOICE", step end -- PurchaseRank ne dit pas quel sort choisir
		wanted[step.node] = (wanted[step.node] or 0) + points
		if wanted[step.node] > talent.max then return nil, "RANKS", step end
	end
	local have = {}
	for _, talent in ipairs(talents.list) do have[talent.node] = talent.rank end
	for _, step in ipairs(build) do
		for _ = 1, step.points do
			if have[step.node] > 0 then have[step.node] = have[step.node] - 1
			else order[#order + 1] = step end
		end
	end
	return order, wanted
end

-- Ce qu'il faut poser maintenant : la liste des achats (un par rang), les rangs à atteindre, et le nombre de points du
-- build qui devront attendre (montée de niveau). most : pas plus de points que ce nombre (build à ordre seulement).
-- Sinon rien, la raison, et le talent en cause (ou le nombre de points qui manquent).
function Z.PlanTalents(talents, build, most)
	local order, wanted, detail = Z.MissingTalents(talents, build)
	if not order then return nil, wanted, detail end
	-- point déjà pris hors du build : sans ordre, le compte n'y est plus. Avec un ordre, la suite se pose quand même.
	for _, talent in ipairs(build.ordered and {} or talents.list) do
		if talent.rank > (wanted[talent.node] or 0) then return nil, "PLACED", talent end
	end
	if not order[1] then return nil, "COMPLETE" end
	local room, left = talents.free, 0
	if #order > room and (not build.ordered or room <= 0) then return nil, "POINTS", #order - room end
	if build.ordered and most then room = math.min(room, most) end
	if #order > room then
		left = #order - room
		for i = #order, room + 1, -1 do order[i] = nil end
	end
	local ranks = {}
	for _, step in ipairs(order) do
		ranks[step.node] = (ranks[step.node] or talents.nodes[step.node].rank) + 1
	end
	return order, ranks, left
end

-- Prépare un rang. Le jeu dit lui-même si la rangée et le talent exigé sont ouverts. Second retour : il était ouvert.
local function Stage(talents, step)
	local entry = talents.nodes[step.node].spells[step.spell]
	if Act(C_Traits, "CanPurchaseRank", talents.config, step.node, entry) ~= true then return false, false end
	return Act(C_Traits, "PurchaseRank", talents.config, step.node) == true, true
end

-- Prépare tous les achats. Rend le talent qui bloque, ou rien si tout est passé.
local function StageAll(talents, order, ordered)
	if ordered then
		for _, step in ipairs(order) do
			if not Stage(talents, step) then return step end
		end
		return
	end
	-- sans ordre : des tours de liste, tant qu'un tour pose quelque chose
	local rest = order
	while rest[1] do
		local again, culprit = {}, nil
		for _, step in ipairs(rest) do
			local placed, open = Stage(talents, step)
			if not placed then
				again[#again + 1] = step
				if open then culprit = culprit or step end -- ouvert, et pourtant refusé : c'est lui
			end
		end
		if #again == #rest then
			if culprit then return culprit end
			local function Row(step) return Number(talents.nodes[step.node].info.posY) or 0 end
			culprit = again[1]
			for _, step in ipairs(again) do if Row(step) < Row(culprit) then culprit = step end end
			return culprit -- le plus haut dans l'arbre : les autres l'attendaient
		end
		rest = again
	end
end

-- Annule les points préparés. Vrai si plus rien n'est préparé.
local function Undo(config)
	Act(C_Traits, "RollbackConfig", config)
	if Staged(config) == false then return true end
	if InCombatLockdown() then undoLater = config end
	return false
end
Z:On("PLAYER_REGEN_ENABLED", function()
	local config = undoLater
	undoLater = nil
	if config and Staged(config) ~= false then Act(C_Traits, "RollbackConfig", config) end
end)

-- Tous les points voulus sont appris. Un point préparé à la main sur un autre talent pendant l'attente ne compte pas.
local function Settled(mine)
	if Staged(mine.config) ~= false then
		local bought = Table(Call(Traits().GetStagedChanges, mine.config))
		if not bought then return false end
		for _, node in ipairs(bought) do
			if issecret(node) or mine.ranks[node] then return false end
		end
	end
	for node, rank in pairs(mine.ranks) do
		local info = Table(Call(Traits().GetNodeInfo, mine.config, node))
		if (info and Number(info.ranksPurchased) or 0) < rank then return false end
	end
	return true
end

-- Fin de la validation : les points sont là, ou les points préparés sont annulés
local function Finish(reason)
	local mine = waiting
	if not mine then return end
	waiting = nil
	if reason == "OK" then return mine.done("OK", mine.count, mine.left) end
	late = mine
	C_Timer.After(LATE, function() if late == mine then late = nil end end)
	if Staged(mine.config) ~= false and not Undo(mine.config) then reason = "ROLLBACK" end
	mine.done(reason)
end

Z:On("TRAIT_CONFIG_UPDATED", function(config)
	local mine = waiting or late
	if not mine or config ~= mine.config then return end
	local function Look()
		if not Settled(mine) then return false end
		if waiting == mine then Finish("OK")
		elseif late == mine then
			late = nil
			mine.done("LATE", mine.count, mine.left)
		end
		return true
	end
	if not Look() then C_Timer.After(SETTLE, Look) end
end)
Z:On("CONFIG_COMMIT_FAILED", function(config)
	if waiting and config == waiting.config then Finish("COMMIT") end
end)

-- Pose un build. done(raison, détail, reste) est appelé une seule fois, tout de suite ou à la fin de la validation ; une
-- seconde fois seulement avec LATE : après COMMIT ou TIMEOUT, le jeu a finalement appris les points.
-- dry : tout est préparé puis annulé, rien n'est appris. most : voir Z.PlanTalents (« Poser le suivant » : 1).
-- Raisons : OK, LATE, DRY (essai réussi), avec le nombre de points posés et celui qui attendra (montée de niveau) ;
-- COMBAT, BUSY (validation en cours), UNREADABLE (le jeu ne donne pas les talents, ou une fonction manque),
-- PENDING (points déjà préparés à la main), INVALID (build mal écrit) ; UNKNOWN, CHANGED, CHOICE, RANKS, PLACED, REFUSED,
-- avec le talent ; COMPLETE ; POINTS, avec le nombre qui manque ; FORBIDDEN, avec le texte du jeu ; COMMIT (validation
-- refusée ou interrompue), TIMEOUT (résultat inconnu : le joueur doit regarder ses talents) ; ROLLBACK (des points préparés
-- n'ont pas pu être annulés : le joueur doit les annuler dans la fenêtre de talents, sans les appliquer).
function Z.ApplyTalents(build, done, dry, most)
	local TR = Traits()
	if InCombatLockdown() then return done("COMBAT") end
	if waiting then return done("BUSY") end
	late = nil
	local talents = Z.ReadTalentTree()
	if not talents then return done("UNREADABLE") end
	local staged = Staged(talents.config)
	if staged == nil or not (TR.CanPurchaseRank and TR.PurchaseRank and TR.RollbackConfig and TR.CommitConfig) then return done("UNREADABLE") end
	if staged then return done("PENDING") end
	local order, ranks, left = Z.PlanTalents(talents, build, most)
	if not order then return done(ranks, left) end

	local function Cancel(reason, ...)
		return done(Undo(talents.config) and reason or "ROLLBACK", ...)
	end
	local refused = StageAll(talents, order, build.ordered)
	if refused then return Cancel("REFUSED", refused) end
	-- après la préparation : le jeu répond « non » quand rien n'est préparé (sa documentation)
	if C_ClassTalents.CanChangeTalents then
		local change, add, why = Act(C_ClassTalents, "CanChangeTalents")
		if not change and not add then return Cancel("FORBIDDEN", why) end
	end
	if dry then return Cancel("DRY", #order, left) end

	local mine = { config = talents.config, ranks = ranks, count = #order, left = left, done = done }
	waiting = mine -- avant la validation : le jeu peut répondre pendant l'appel
	C_Timer.After(TIMEOUT, function()
		if waiting == mine then Finish(Settled(mine) and "OK" or "TIMEOUT") end
	end)
	-- (C_ClassTalents.CommitConfig attend une configuration enregistrée, que la fenêtre de Forever ne propose pas)
	if Act(TR, "CommitConfig", talents.config) ~= true and waiting == mine then Finish("COMMIT") end
end

----------------------------------------------------------------------------------------------------
-- Builds livrés avec Lyorune (TalentBuilds.lua), et celui que ce personnage suit
----------------------------------------------------------------------------------------------------
-- Usages, dans l'ordre des onglets : nom du fichier du site, nom affiché
Z.talentUses = { { "leveling", "Montée de niveau" }, { "dungeon", "Donjon" }, { "raid", "Raid" }, { "pvp", "PvP" } }

-- Le build livré pour ma classe dont ce champ (use, id) a cette valeur ; branch : celui de cette branche de soin (prêtre)
function Z.FindTalentBuild(field, value, branch)
	for _, entry in ipairs(value and Z.healBuilds[Z.class] or {}) do
		if entry[field] == value and (not branch or not entry.branch or entry.branch == branch) then return entry end
	end
end

-- Le build suivi : un par spécialisation, pour ne jamais poser celui de l'une dans l'autre
local function PlanKey()
	local group = Z:SpecGroup()
	return group > 1 and "build" .. group or "build"
end
function Z.FollowedBuild() return Z.FindTalentBuild("id", Z.char.talentPlan[PlanKey()]) end
function Z.FollowBuild(entry) Z.char.talentPlan[PlanKey()] = entry.id end

-- Le build lisible d'une ligne de TalentBuilds.lua, lu une seule fois ; rien si son code est refusé
function Z.TalentBuildOf(entry)
	if entry.build == nil then
		local build = Z.DecodeBuild(entry.code)
		entry.build = build and build.class == Z.class and build or false
	end
	return entry.build or nil
end

-- Un point se débloque : une ligne dans la discussion, si je suis un build (réglage dans la fenêtre Talents de soin).
-- Rien n'est posé ici. En combat, la ligne attend la fin.
local GRANTED = 2 -- le jeu donne le point un peu après l'annonce du niveau
local tellLater = false

local function Tell()
	if InCombatLockdown() then tellLater = true return end
	tellLater = false
	local entry = not Z.char.talentPlan.quiet and Z.FollowedBuild()
	local build = entry and Z.TalentBuildOf(entry)
	local talents = build and Z.ReadTalentTree()
	if not talents or Staged(talents.config) ~= false then return end
	local order = Z.PlanTalents(talents, build)
	if not order then return end
	local names, seen, more = {}, {}, false
	for _, step in ipairs(order) do
		if not seen[step.node] then
			seen[step.node] = true
			if #names < 3 then names[#names + 1] = Z.SpellName(step.spell) or "?" else more = true end
		end
	end
	local list = table.concat(names, ", ") .. (more and "..." or "")
	Z:Print(#order == 1 and Z.L["1 point à poser : %s"]:format(list) or Z.L["%d points à poser : %s"]:format(#order, list))
end
Z:On("PLAYER_LEVEL_UP", function() C_Timer.After(GRANTED, function() Z:Try("point de talent débloqué", Tell) end) end)
Z:On("PLAYER_REGEN_ENABLED", function() if tellLater then Tell() end end)

-- Bouton des options, /lyorune talents et touche : la fenêtre, pour une classe de soin seulement
function Z:OpenTalents()
	if not Z.healTrees[Z.class] then
		return Z:Print(Z.L["les talents de soin sont pour les prêtres, les paladins, les chamans et les druides."])
	end
	Z:ToggleTalents()
end
