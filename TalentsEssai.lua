-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - TalentsEssai.lua : PROVISOIRE, à retirer avant toute publication, avec sa ligne du .toc et de Core.lua, et
-- Z.TalentTrace dans Talents.lua ; effacer alors LyoruneDB.talentDiag chez l'auteur.
-- Essai en jeu de Talents.lua :
--   /lyorune talents essai            lit l'arbre, prépare tous mes points libres puis les annule : rien n'est appris
--   /lyorune talents essai refus      un talent encore fermé au milieu : tout doit être annulé, rien n'est appris
--   /lyorune talents essai poser 5    apprend pour de vrai 5 points dans ma branche de soin (nombre obligatoire)
-- Le relevé complet est gardé dans LyoruneDB.talentDiag (écrit par le jeu au /reload).

local _, Z = ...

local lines, started, listening, run = nil, nil, nil, 0
local MAX_LINES = 1500
local VERDICT, QUIET = 3, 20 -- le verdict trois secondes après la réponse ; l'écoute coupée vingt secondes après l'essai

local function Text(value) return Z.IsSecret(value) and "secret" or tostring(value) end

local function Note(text)
	lines[#lines + 1] = ("%.2f %s"):format(GetTime() - started, text)
	while #lines > MAX_LINES do table.remove(lines, 1) end
end

local function Say(text)
	Note(text)
	Z:Print(text)
end

local function Name(step)
	if type(step) ~= "table" then return Text(step) end
	return ("%s (talent %s, sort %s)"):format(tostring(step.spell and Z.SpellName(step.spell) or "?"), tostring(step.node), tostring(step.spell))
end

-- Une question au jeu, pour le relevé seulement
local function Ask(group, name, ...)
	local fn = group and group[name]
	if not fn then return "absente" end
	local ok, a, b, c = pcall(fn, ...)
	if type(a) == "table" and not Z.IsSecret(a) then a = "{" .. table.concat(a, ",") .. "}" end
	return (ok and "" or "erreur ") .. Text(a) .. "/" .. Text(b) .. "/" .. Text(c)
end

local function Ranks()
	local talents, out = Z.ReadTalentTree(), {}
	if not talents then return "illisible" end
	for _, t in ipairs(talents.list) do if t.rank > 0 then out[#out + 1] = t.node .. "=" .. t.rank end end
	return ("libres %d, prepares %s, rangs %s"):format(talents.free, Ask(C_Traits, "ConfigHasStagedChanges", talents.config), table.concat(out, " "))
end

-- Chaque réponse du jeu pendant la pose (Talents.lua)
local function Trace(name, node, ok, a, b, c)
	Note(("JEU %s %s : %s%s/%s/%s, pret %s"):format(name, Text(node), ok and "" or "erreur ", Text(a), Text(b), Text(c), Ask(C_Traits, "IsReadyForCommit")))
	if name == "CanChangeTalents" or name == "CommitConfig" then Note("PREPARE " .. Ranks()) end
end

local function Listen()
	listening = listening or CreateFrame("Frame")
	for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "CONFIG_COMMIT_FAILED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED" }) do
		pcall(listening.RegisterEvent, listening, event)
	end
	for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
		pcall(listening.RegisterUnitEvent, listening, event, "player")
	end
	listening:SetScript("OnEvent", function(_, event, a, _, c)
		local config = C_ClassTalents.GetActiveConfigID()
		Note(("EVENEMENT %s %s %s, prepares %s, pret %s"):format(event, Text(a), Text(c), Ask(C_Traits, "ConfigHasStagedChanges", config), Ask(C_Traits, "IsReadyForCommit")))
	end)
	Z.TalentTrace = Trace
end

-- L'arbre du jeu, ligne par ligne, pour le comparer au fichier du site
local function Dump(talents)
	Note(("ARBRE %d config %d libres %d"):format(talents.tree, talents.config, talents.free))
	for _, money in ipairs(C_Traits.GetTreeCurrencyInfo(talents.config, talents.tree, false)) do
		Note(("POINTS monnaie %s libres %s max %s poses %s"):format(Text(money.traitCurrencyID), Text(money.quantity), Text(money.maxQuantity), Text(money.spent)))
	end
	for _, id in ipairs(C_Traits.GetTreeNodes(talents.tree)) do
		if not talents.nodes[id] then Note("ECARTE " .. Text(id)) end
	end
	for _, t in ipairs(talents.list) do
		local info, edges, gates, cost = t.info, {}, {}, "?"
		for _, edge in ipairs(info.visibleEdges or {}) do edges[#edges + 1] = Text(edge.targetNode) .. ":" .. Text(edge.type) end
		for _, id in ipairs(info.conditionIDs or {}) do
			local ok, c = pcall(C_Traits.GetConditionInfo, talents.config, id)
			if ok and c then gates[#gates + 1] = Text(c.type) .. ":" .. Text(c.spentAmountRequired) .. ":" .. Text(c.isMet) end
		end
		local ok, costs = pcall(C_Traits.GetNodeCost, talents.config, t.node)
		if ok and costs and costs[1] then cost = Text(costs[1].amount) end
		Note(("T %d sort %s rang %d/%d x %s y %s groupes %s liens %s paliers %s visible %s sorts %d cout %s"):format(t.node, tostring(t.spell), t.rank, t.max,
			Text(info.posX), Text(info.posY), table.concat(info.groupIDs or {}, ","), table.concat(edges, ","), table.concat(gates, ","),
			Text(info.isVisible), #(info.entryIDs or {}), cost))
	end
end

-- Ma branche de soin (la plus remplie s'il y en a deux) : ses talents, de haut en bas, et son nom
local function HealTalents(talents)
	local best, bestSpent, bestName
	for _, group in ipairs(talents.groups) do
		if Z.talentTrees[group.groupID] == "HEALER" then
			local list, spent = {}, 0
			for _, t in ipairs(talents.list) do
				for _, id in ipairs(t.info.groupIDs or {}) do
					if id == group.groupID and t.info.isVisible then
						list[#list + 1] = t
						spent = spent + t.rank
						break
					end
				end
			end
			if list[1] and (not best or spent > bestSpent) then best, bestSpent, bestName = list, spent, Text(group.displayName) .. " " .. group.groupID end
		end
	end
	if best then
		table.sort(best, function(a, b)
			if a.info.posY ~= b.info.posY then return a.info.posY < b.info.posY end
			return a.info.posX < b.info.posX
		end)
	end
	return best, bestName
end

-- Un build d'essai : ce que j'ai déjà, puis « count » points de plus dans ma branche de soin (sans le talent « without »).
-- Rend aussi la place du premier ajout.
local function TestBuild(talents, heal, count, without)
	local build = { ordered = true }
	for _, t in ipairs(talents.list) do
		if t.rank > 0 then build[#build + 1] = { node = t.node, spell = t.spell, points = t.rank } end
	end
	local first = #build + 1
	for _, t in ipairs(heal) do
		local points = t ~= without and math.min(count, t.max - t.rank) or 0
		if points > 0 then
			build[#build + 1] = { node = t.node, spell = t.spell, points = points }
			count = count - points
		end
	end
	return build, first
end

-- Le même build, à l'envers et sans ordre : le moteur doit retrouver seul un ordre possible
local function Reversed(build)
	local back = { ordered = false }
	for i = #build, 1, -1 do back[#back + 1] = build[i] end
	return back
end

-- Fait un essai. wanted = la raison attendue, node = le talent attendu ; same = rien ne doit avoir changé.
local function Try(title, build, dry, wanted, node, same, after)
	local before, start = Ranks(), debugprofilestop()
	run = run + 1
	local mine = run
	Note(title .. " AVANT " .. before)
	Z.ApplyTalents(build, function(reason, detail, left)
		Say(("%s : %s%s%s, %.0f ms"):format(title, reason, detail and " " .. Name(detail) or "", (left or 0) ~= 0 and ", reste " .. Text(left) or "", debugprofilestop() - start))
		if reason == "ROLLBACK" then Say("ATTENTION : des points sont encore préparés. N'appliquez rien : bouton Annuler de la fenêtre de talents.") end
		Note(title .. " APRES " .. Ranks())
		C_Timer.After(VERDICT, function()
			local now = Ranks()
			Note(title .. " APRES 3 s " .. now)
			local good = reason == wanted and (not node or type(detail) == "table" and detail.node == node)
			if same and now ~= before then Say("ATTENTION : les talents ont changé.")
			elseif good then Say(title .. " : réussi" .. (same and ", talents inchangés." or "."))
			else Say(title .. " : non concluant, ce n'est pas la réponse attendue (" .. wanted .. ").") end
			if after and good and now == before then return after() end
			Say("Tapez /reload pour enregistrer le relevé.")
		end)
	end, dry)
	C_Timer.After(QUIET + 2 * VERDICT, function()
		if run ~= mine then return end
		listening:UnregisterAllEvents()
		Z.TalentTrace = nil
	end)
end

function Z:TalentTest(args)
	if InCombatLockdown() then return Z:Print("pas en combat.") end
	local count = tonumber(args:match("^poser (%d+)$"))
	if args ~= "" and args ~= "refus" and not count then
		return Z:Print("essai : « talents essai », « talents essai refus » ou « talents essai poser 5 » (nombre obligatoire). Rien n'a été fait.")
	end
	lines = Z.db.talentDiag or {}
	Z.db.talentDiag = lines
	started = started or GetTime()
	local version, build = GetBuildInfo()
	Note(("ESSAI %s, %s, jeu %s %s, %s niveau %s, specialisation %s"):format(args, date("%d/%m %H:%M:%S"), Text(version), Text(build), tostring(Z.class),
		Text(UnitLevel("player")), Ask(C_SpecializationInfo, "GetActiveSpecGroup")))
	local talents = Z.ReadTalentTree()
	if not talents then return Say("talents illisibles (le jeu ne les donne pas).") end
	Dump(talents)
	local heal, branch = HealTalents(talents)
	if not heal then return Say("pas de branche de soin pour cette classe.") end
	Say(("%d talents lus, %d points libres, branche de soin : %s."):format(#talents.list, talents.free, branch))
	if talents.free < 1 then return Say("aucun point libre : seul l'arbre a été relevé. Tapez /reload pour l'enregistrer.") end
	if count then
		if count < 1 or count > talents.free then return Say(("il faut un nombre de 1 à %d. Rien n'a été fait."):format(talents.free)) end
		local wish = TestBuild(talents, heal, count)
		Listen()
		Say(("validation de %d point(s) dans %s, ne bougez pas."):format(count, branch))
		return Try("pose", wish, false, "OK")
	end
	if args == "refus" then
		-- au milieu : un point dans le talent le plus bas de la branche, encore fermé
		local last = heal[#heal]
		local ok, open = pcall(C_Traits.CanPurchaseRank, talents.config, last.node, last.spells[last.spell])
		if talents.free < 2 or last.rank > 0 or not ok or open ~= false then
			return Say("essai impossible ici : il faut 2 points libres et le dernier talent de la branche encore fermé. Rien n'a été fait.")
		end
		local wish, first = TestBuild(talents, heal, math.min(4, talents.free - 1), last)
		if not wish[first] then return Say("essai impossible ici : la branche est déjà pleine. Rien n'a été fait.") end
		table.insert(wish, first + 1, { node = last.node, spell = last.spell, points = 1 })
		Listen()
		return Try("refus voulu", wish, true, "REFUSED", last.node, true)
	end
	local wish = TestBuild(talents, heal, talents.free)
	Listen()
	Try("dans l'ordre", wish, true, "DRY", nil, true, function()
		Try("sans ordre", Reversed(wish), true, "DRY", nil, true)
	end)
end
