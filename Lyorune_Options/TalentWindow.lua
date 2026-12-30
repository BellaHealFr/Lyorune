-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - TalentWindow.lua : la fenêtre « Talents de soin » (bouton « Talents » en haut des options, /lyorune talents, ou une
-- touche). Elle montre un build livré avec Lyorune sur les arbres de ma classe, et pose ses points quand je le demande.
-- Un onglet montre un build ; « Suivre ce build » le retient pour ce personnage, et seul le build suivi peut être posé.
-- Tout est lu et posé par Talents.lua (tout ou rien) : ici, seulement l'affichage. La fenêtre de talents du jeu n'est jamais touchée.

local Z = Lyorune -- la table de Lyorune (Core.lua), partagée avec ce dossier
local UI = Z.UI

local WIDTH, HEIGHT = 980, 584
local LEFT, PAGE_W = 20, 648        -- la page des arbres
local SIDE_X, SIDE_W = 692, 266     -- la colonne de droite
local TREE_W, TREE_H, TREE_GAP = 210, 341, 9
local CELL, STEP_X, STEP_Y = 35, 48, 44 -- un talent, et l'écart d'une colonne et d'une rangée à l'autre
local ROWS, ROW_H = 12, 26          -- lignes de la liste de droite, au plus, et leur hauteur
local ABOUT_Y, LIST_END = 84, 518   -- à droite : haut de la phrase du build, et bas de la liste
local FILL, FILL_MAX = 0.35, 4      -- après une pose : un point passe au doré toutes les 0,35 s, 4 secondes en tout au plus
local GLOW, GLOW_OUT = "talents-node-square-greenglow", 19 -- lueur du prochain talent, et ce qu'elle dépasse de l'icône
local BREATH = 3                    -- une respiration de cette lueur, en secondes : lente
local FIRST_LEVEL = 10              -- un point de talent par niveau depuis le niveau 10

-- Couleurs des encadrés : elles ont un sens, les mêmes dans tous les thèmes. { bordure, chiffre }.
-- Une icône en couleurs fait partie du build (ou de mes points) ; hors du build, elle est grise et sombre (DIM)
local LOOKS = {
	full  = { { 0.88, 0.71, 0.00 }, { 1.00, 0.82, 0.00 } },
	next  = { { 0.18, 0.68, 0.27 }, { 0.43, 0.94, 0.51 } },
	first = { { 0.36, 1.00, 0.47 }, { 0.62, 1.00, 0.67 } },
	part  = { { 0.88, 0.71, 0.00 }, { 1.00, 0.95, 0.82 } }, -- commencé : doré comme un talent pris, chiffre clair tant qu'il manque un point
	later = { { 0.47, 0.38, 0.10 }, { 0.76, 0.66, 0.38 } }, -- dans le build, pas commencé : le même doré, éteint
	bad   = { { 1.00, 0.29, 0.22 }, { 1.00, 0.62, 0.56 } },
	off   = { { 0.17, 0.17, 0.16 }, { 0.62, 0.60, 0.55 } },
}
local DIM = 0.42 -- clarté d'une icône hors du build : assez pour la reconnaître, sans attirer l'œil
local LEGEND = { { "full", "Déjà pris" }, { "first", "À poser" }, { "later", "Plus tard" }, { "bad", "Hors du build, ou refusé" }, { "off", "Pas dans ce build" } }
local GOOD, WARN = { 0.49, 0.86, 0.55 }, { 1.00, 0.62, 0.56 }

local window
local use           -- usage montré (Z.talentUses)
local branch        -- branche de soin montrée, pour une classe qui en a deux (prêtre) ; rien pour les autres
local note, tone    -- résultat de la dernière pose, montré jusqu'au prochain clic ; tone : GOOD ou WARN
local refused       -- talent que le jeu a refusé (numéro)
local busy = false  -- pose en cours, ou points qui passent au doré : rien d'autre ne se clique
local state         -- ce qui est montré (Read)
local queued = false

local function Points(count, one, many) return count == 1 and Z.L[one] or Z.L[many]:format(count) end

----------------------------------------------------------------------------------------------------
-- Ce que la fenêtre montre
----------------------------------------------------------------------------------------------------
-- have, want : rang que j'ai et rang demandé, par talent ; spent : points du build, par branche ; todo : points à poser maintenant ; order : tout ce qui manque
local function Read()
	local s = { have = {}, want = {}, spent = {}, todo = {}, order = {}, count = 0, extra = 0, placed = 0 }
	s.entry = Z.FindTalentBuild("use", use, branch)
	s.build = s.entry and Z.TalentBuildOf(s.entry)
	s.mine = Z.FollowedBuild() -- celui que je suis
	s.follow = s.entry ~= nil and s.entry == s.mine
	s.broken = s.entry ~= nil and not s.build
	s.talents = Z.ReadTalentTree()
	if s.talents then
		s.free, s.staged = s.talents.free, Z.TalentsStaged(s.talents.config)
		for _, talent in ipairs(s.talents.list) do
			s.have[talent.node] = talent.rank
			s.placed = s.placed + talent.rank
		end
	end
	if not s.build then return s end
	for _, step in ipairs(s.build) do
		local talent = Z.healTrees[Z.class].nodes[step.node]
		s.want[step.node] = (s.want[step.node] or 0) + step.points
		s.spent[talent[3]] = (s.spent[talent[3]] or 0) + step.points
	end
	if not s.talents then return s end
	local order = Z.MissingTalents(s.talents, s.build)
	if not order then s.broken = true return s end
	s.order = order
	for node, rank in pairs(s.have) do s.extra = s.extra + math.max(0, rank - (s.want[node] or 0)) end
	-- sans ordre, le build se pose en une fois : tant qu'il manque des points libres, tout attend
	s.count = (s.build.ordered or #order <= s.free) and math.min(#order, s.free) or 0
	for i = 1, s.count do s.todo[order[i].node] = (s.todo[order[i].node] or 0) + 1 end
	s.first = s.build.ordered and order[1] and order[1].node or nil -- même sans point libre : le halo guide jusqu'au bout du build
	return s
end

local function Look(s, node)
	local have, want = s.have[node] or 0, s.want[node] or 0
	if node == refused or s.build and not s.broken and have > want then return "bad" end
	if node == s.first then return "first" end
	if s.todo[node] then return "next" end
	if have < want then return have > 0 and "part" or "later" end
	return have > 0 and "full" or "off"
end

-- La phrase sous les arbres, et sa couleur ; troisième retour : les points peuvent être posés
local function Message(s)
	local L = Z.L
	if not s.entry then return L["Pas encore de build pour cet usage."] end
	if s.broken then return L["Le jeu a changé cet arbre : ce build n'est plus valable."], WARN end
	if not s.follow then -- seulement regardé : dire si mes points lui conviennent (des points préparés ne sont pas encore pris)
		if not s.talents or s.placed == 0 or s.staged ~= false then return L["Vous regardez ce build. Pour poser ses points, suivez-le."] end
		local text = s.extra == 0 and L["Tous vos points font partie de ce build."]
			or Points(s.extra, "1 de vos points ne fait pas partie de ce build (en rouge).", "%d de vos points ne font pas partie de ce build (en rouge).")
		return text .. " " .. L["Pour poser ses points, suivez-le."], s.extra == 0 and GOOD or WARN
	end
	if UnitLevel("player") < FIRST_LEVEL then return L["Votre premier point de talent arrive au niveau 10."] end
	if not s.talents or s.staged == nil then return L["Le jeu ne donne pas vos talents pour l'instant. Rouvrez cette fenêtre dans un moment."], WARN end
	if s.staged then return L["Des points attendent dans la fenêtre de talents du jeu. Appliquez-les ou annulez-les."], WARN end
	-- avec un ordre, un point hors du build ne bloque pas la suite : il est seulement dit
	local go = s.extra > 0 and s.build.ordered and s.order[1] ~= nil
	if s.extra > 0 and not go then
		return Points(s.extra, "1 point est hors de ce build, en rouge. Retirez-le dans le jeu, puis revenez ici.", "%d points sont hors de ce build, en rouge. Retirez-les dans le jeu, puis revenez ici."), WARN
	end
	if #s.order == 0 then return L["Tous vos points sont en place."], GOOD end
	if go and (s.free == 0 or not InCombatLockdown()) then
		return Points(s.extra, "1 point est hors de ce build, en rouge : le build restera incomplet.", "%d points sont hors de ce build, en rouge : le build restera incomplet."), WARN, s.count > 0
	end
	if s.free == 0 and s.build.ordered then return L["Vos talents suivent ce build. Prochain point au niveau suivant."], GOOD end
	if s.count == 0 then
		return Points(#s.order - s.free, "Ce build se pose en une fois : il vous manque 1 point libre.", "Ce build se pose en une fois : il vous manque %d points libres.")
	end
	if InCombatLockdown() then return L["En combat : possible dès la fin du combat."], WARN end
	return s.build.ordered and L["Tous les points ou aucun, dans l'ordre du build."] or L["Tous les points ou aucun."], nil, true
end

----------------------------------------------------------------------------------------------------
-- Les arbres
----------------------------------------------------------------------------------------------------
local function CellTip(cell)
	local L, s, talent = Z.L, state, cell.talent
	local have, want, look = s.have[cell.node] or 0, s.want[cell.node] or 0, cell.look
	GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
	GameTooltip:SetSpellByID(talent[1])
	Z.FixTalentTip(GameTooltip, talent[1])
	GameTooltip:AddLine(L["Rang %d/%d"]:format(have, talent[2]), 1, 1, 1)
	if talent[5] > 0 then GameTooltip:AddLine(L["Demande %d points au-dessus dans cet arbre."]:format(talent[5]), 0.66, 0.64, 0.58, true) end
	if talent[7] then
		local needed = Z.healTrees[Z.class].nodes[talent[7]]
		GameTooltip:AddLine(L["Demande %s au rang maximum."]:format(Z.SpellName(needed[1]) or "?"), 0.66, 0.64, 0.58, true)
	end
	local text
	if cell.node == refused then text = L["Le jeu a refusé ce point."]
	elseif look == "bad" then text = Points(have - want, "1 point hors de ce build.", "%d points hors de ce build.")
	elseif look == "first" then text = L["Prochain point. Ce build en demande %d."]:format(want)
	elseif look == "next" then text = L["À poser. Ce build en demande %d."]:format(want)
	elseif look == "full" then text = s.build and L["Déjà pris, comme dans ce build."] or L["Déjà pris."]
	elseif look == "part" then text = L["Déjà pris. Ce build ira jusqu'à %d."]:format(want)
	elseif look == "later" then text = L["Plus tard : ce build en demande %d."]:format(want)
	elseif s.build then text = L["Pas dans ce build."] end
	local color = LOOKS[look][2]
	if text then GameTooltip:AddLine(text, color[1], color[2], color[3], true) end
	GameTooltip:Show()
end

local function Cell(grid, node, talent)
	local b = CreateFrame("Button", nil, grid)
	b:SetSize(CELL, CELL)
	b:SetPoint("TOPLEFT", (talent[6] - 1) * STEP_X + 2, -(talent[4] - 1) * STEP_Y - 1)
	b.node, b.talent = node, talent
	b.icon = b:CreateTexture(nil, "BACKGROUND")
	b.icon:SetAllPoints()
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.icon:SetTexture(C_Spell.GetSpellTexture(talent[1]))
	b.border = UI.Border(b, 2)
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetFrameLevel(b.border:GetFrameLevel() + 1)
	b.badge:SetPoint("BOTTOMRIGHT", 7, -6)
	b.badge:SetSize(25, 14)
	UI.Tex(b.badge, "BACKGROUND", 0, 0, 0, 1):SetAllPoints()
	b.badge.border = UI.Border(b.badge, 1)
	b.rank = UI.Text(b.badge, 10)
	b.rank:SetPoint("CENTER")
	b:SetScript("OnEnter", CellTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

-- Trait d'un talent exigé vers celui qui l'attend : au-dessus de lui, ou à côté sur la même rangée
local function Link(grid, from, to)
	local line = UI.Tex(grid, "BACKGROUND")
	line.from, line.to = from, to
	if from.talent[4] == to.talent[4] then
		line:SetPoint("LEFT", from, "CENTER")
		line:SetPoint("RIGHT", to, "CENTER")
		line:SetHeight(3)
	else
		line:SetPoint("TOP", from, "CENTER")
		line:SetPoint("BOTTOM", to, "CENTER")
		line:SetWidth(3)
	end
	return line
end

-- Les trois branches, de gauche à droite comme dans le jeu, avec le nom que le jeu leur donne
local function BuildTrees()
	local tree, groups, places = Z.healTrees[Z.class], {}, {}
	local ok, list = pcall(function() return C_Traits.GetGroupDisplayInfoByTreeID(tree.tree) end)
	for _, group in ipairs(ok and type(list) == "table" and list or {}) do
		if Z.classTrees[Z.class][group.groupID] ~= nil then groups[#groups + 1] = { id = group.groupID, name = group.displayName } end
	end
	if #groups ~= 3 then -- le jeu ne répond pas : les branches restent lisibles, sans leur nom
		groups = {}
		for id in pairs(Z.classTrees[Z.class]) do groups[#groups + 1] = { id = id } end
		table.sort(groups, function(a, b) return a.id < b.id end)
	end
	window.branches, window.cells, window.links = {}, {}, {}
	for i, group in ipairs(groups) do
		local branch = CreateFrame("Frame", nil, window)
		branch:SetSize(TREE_W, TREE_H)
		branch:SetPoint("TOPLEFT", LEFT + (i - 1) * (TREE_W + TREE_GAP), -144)
		branch.bg = UI.Tex(branch, "BACKGROUND", 0.05, 0.05, 0.05, 0.75)
		branch.bg:SetAllPoints()
		branch.border = UI.Paint(UI.Border(branch, 1), "line")
		branch.id, branch.name = group.id, type(group.name) == "string" and not Z.IsSecret(group.name) and group.name or ""
		branch.title = UI.Text(branch, 12)
		branch.title:SetPoint("TOP", 0, -7)
		branch.grid = CreateFrame("Frame", nil, branch)
		branch.grid:SetSize(188, 304)
		branch.grid:SetPoint("TOP", 0, -28)
		window.branches[i], places[group.id] = branch, branch.grid
	end
	for node, talent in pairs(tree.nodes) do window.cells[node] = Cell(places[talent[3]], node, talent) end
	for _, cell in pairs(window.cells) do
		local needed = cell.talent[7]
		if needed then window.links[#window.links + 1] = Link(places[cell.talent[3]], window.cells[needed], cell) end
	end
	-- Lueur du prochain talent : une seule, posée sur lui, qui respire doucement (fixe en animations réduites)
	-- C'est la lueur verte des talents du jeu ; un client qui ne l'aurait plus garde un simple cadre
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(GLOW)
	if info then
		window.halo = CreateFrame("Frame", nil, window)
		window.halo.glow = window.halo:CreateTexture(nil, "OVERLAY")
		window.halo.glow:SetAtlas(GLOW)
		window.halo.glow:SetBlendMode("ADD")
		window.halo.glow:SetAllPoints()
	else
		window.halo = UI.Border(window, 3)
		window.halo:SetColor(0.36, 1, 0.47, 0.9)
	end
	window.halo.out = info and GLOW_OUT or 4
	window.breath = UI.Breathe(window.halo, 0.3, BREATH)
end

local function DrawCells(s)
	local best = 0
	for _, rank in pairs(s.spent) do best = math.max(best, rank) end
	for _, branch in ipairs(window.branches) do
		local mine = s.spent[branch.id] or 0
		branch.title:SetText(s.build and ("%s (%d)"):format(branch.name, mine) or branch.name)
		local main = best > 0 and mine == best -- la branche principale du build
		branch.title:SetTextColor(main and 1 or 0.80, main and 0.82 or 0.78, main and 0 or 0.73)
		UI.Paint(branch.border, main and "gold" or "line")
	end
	local first
	for node, cell in pairs(window.cells) do
		local look = Look(s, node)
		local colors, talent = LOOKS[look], cell.talent
		cell.look = look
		local off = look == "off" -- les talents du build ressortent, les autres s'effacent
		local light = off and DIM or 1
		cell.icon:SetDesaturated(off)
		cell.icon:SetVertexColor(light, light, light)
		cell.border:SetThickness(off and 1 or 3)
		cell.border:SetColor(unpack(colors[1]))
		cell.badge.border:SetColor(unpack(colors[1]))
		-- points pris / points que le build demande ; hors du build, le rang maximum du jeu
		local have, want = s.have[node] or 0, s.want[node] or 0
		cell.rank:SetText(have .. "/" .. (want > 0 and have <= want and want or talent[2]))
		cell.rank:SetTextColor(unpack(colors[2]))
		cell.badge:SetShown(not off or not s.build) -- hors du build : pas de chiffre, seuls ses talents se lisent
		if look == "first" then first = cell end
	end
	for _, line in ipairs(window.links) do
		local on = (s.want[line.to.node] or 0) > 0
		line:SetVertexColor(on and 0.72 or 0.17, on and 0.56 or 0.17, on and 0.12 or 0.16, 1)
	end
	local halo, breath = window.halo, window.breath
	halo:SetShown(first ~= nil)
	if halo.on ~= first or UI.Calm() then breath:Stop() end
	if first and halo.on ~= first then
		window.halo:ClearAllPoints()
		window.halo:SetPoint("TOPLEFT", first, -window.halo.out, window.halo.out)
		window.halo:SetPoint("BOTTOMRIGHT", first, window.halo.out, -window.halo.out)
		window.halo:SetFrameLevel(first.border:GetFrameLevel())
	end
	halo.on = first
	if first and not UI.Calm() and not breath:IsPlaying() then breath:Play() end -- (jamais relancée pour rien : elle sauterait)
end

----------------------------------------------------------------------------------------------------
-- Autour des arbres
----------------------------------------------------------------------------------------------------
-- La phrase du build, avec le nom des sorts dans la langue du jeu
local function NoteText(entry)
	if not entry.note then return "" end
	return Z.L[entry.note]:gsub("{(%d+)}", function(id) return Z.SpellName(tonumber(id)) or "?" end) .. "\n\n"
end

-- Nom du build d'après ses points : « Restauration 11/0/40 », puis l'arbre qui en a le plus
local function BuildName(s)
	local points, best, name = {}, -1, ""
	for i, branch in ipairs(window.branches) do
		points[i] = s.spent[branch.id] or 0
		if points[i] > best then best, name = points[i], branch.name end
	end
	return name .. " " .. table.concat(points, "/"), name
end

-- Combien de joueurs jouent ce build, seulement si le chiffre est connu (TalentBuilds.lua)
local function Popularity(s)
	local L, month, entry = Z.L, Z.healBuildsMonth, s.entry
	local _, tree = BuildName(s)
	if entry.played then return L["Le build le plus joué en raid (%s) : %s %% des meilleurs joueurs (%s)."]:format(tree, Z.Decimal(entry.played, entry.played % 1 == 0 and 0 or 1), month) end
	if entry.split then return L["En JcJ, %d des 100 meilleurs joueurs (%s) ont cette répartition de points (%s)."]:format(entry.split, tree, month) end
	return L["Pas de chiffre de popularité pour cet usage."]
end

-- Les points de cette partie de la liste, regroupés par talent ; at : place du premier point du groupe
local function Grouped(order, last, first)
	local groups = {}
	for i = first or 1, last do
		local group, step = groups[#groups], order[i]
		if group and group.node == step.node then group.count = group.count + 1
		else groups[#groups + 1] = { node = step.node, spell = step.spell, count = 1, at = i } end
	end
	return groups
end

-- Ce que la liste de droite montre : les points à poser (vert), puis tout ce qui reste à prendre, avec son niveau si le build a un
-- ordre ; un build complet montre ses talents. Second retour : le build est complet
local function Listing(s)
	if not s.build or s.broken or not s.talents then return {} end
	local groups = Grouped(s.order, s.count)
	for _, group in ipairs(groups) do group.text, group.color = "+" .. group.count, LOOKS.next[2] end
	-- le niveau se compte avec les points : UnitLevel change un peu avant que le jeu donne le point
	local level = FIRST_LEVEL - 1 + s.placed + s.free
	for _, group in ipairs(Grouped(s.order, #s.order, s.count + 1)) do
		local at = level + group.at - s.count
		local known = s.build.ordered and at + group.count - 1 < FIRST_LEVEL + Z.healTrees[Z.class].points
		group.text, group.color = known and Z.L["niveau %d"]:format(at) or "+" .. group.count, LOOKS.off[2]
		groups[#groups + 1] = group
	end
	if groups[1] or s.staged ~= false then return groups end -- des points préparés ne sont pas encore pris
	for _, step in ipairs(s.build) do
		groups[#groups + 1] = { node = step.node, spell = step.spell, text = step.points .. "/" .. step.points, color = LOOKS.full[2] }
	end
	return groups, true
end

-- La colonne de droite : le build en une phrase, puis la liste, qui prend toute la place restante
local function DrawSide(s)
	local L = Z.L
	window.about:SetText(not s.entry and L["Les builds de Lyorune arrivent avec une prochaine version."]
		or NoteText(s.entry) .. (s.build and Popularity(s) .. "\n\n" or "") .. L["Proposé par Lyorune et livré avec l'addon. Vérifié pour les arbres du jeu %s."]:format(Z.healTreesBuild))
	local groups, complete = Listing(s)
	local top = ABOUT_Y + math.ceil(window.about:GetStringHeight()) + 18
	local fit = math.min(ROWS, math.floor((LIST_END - top - 24) / ROW_H))
	local shown = #groups > fit and fit - 1 or #groups -- la dernière ligne dit combien il en reste
	window.next:SetPoint("TOPLEFT", SIDE_X, -top)
	window.next:SetText(complete and L["Déjà pris"] or L["Prochains points"])
	window.next:SetShown(groups[1] ~= nil)
	window.order:SetShown(groups[1] ~= nil and not complete and s.build.ordered)
	for i, row in ipairs(window.rows) do
		local group = i <= shown and groups[i]
		row:SetShown(group and true or false)
		if group then
			row:SetPoint("TOPLEFT", SIDE_X, -top - 24 - (i - 1) * ROW_H)
			row.icon:SetTexture(C_Spell.GetSpellTexture(group.spell))
			row.name:SetText(Z.SpellName(group.spell) or "?")
			row.count:SetText(group.text)
			row.count:SetTextColor(unpack(group.color))
		end
	end
	local seen, others = {}, 0 -- un talent à poser en partie a deux lignes : il ne compte qu'une fois
	for i, group in ipairs(groups) do
		if i > shown and not seen[group.node] then others = others + 1 end
		seen[group.node] = true
	end
	window.more:SetText(others > 0 and Points(others, "et 1 autre talent", "et %d autres talents") or "")
	window.more:SetPoint("TOPLEFT", SIDE_X, -top - 28 - shown * ROW_H)
end

local function Enable(button, on)
	button:SetEnabled(on)
	button:SetAlpha(on and 1 or 0.45)
end

local function Draw(s)
	local L = Z.L
	state = s
	DrawCells(s)
	DrawSide(s)
	window.who:SetText(L["%s niveau %d, spécialisation %d"]:format(UnitClass("player") or "", UnitLevel("player"), Z:SpecGroup()))
	window.uses:Update()
	if window.specs then window.specs:Update() end
	window.placed:SetText(s.talents and L["%d points sur %d"]:format(s.placed, Z.healTrees[Z.class].points) or "")
	window.free:SetText(not s.talents and "" or s.free == 0 and L["Aucun point libre"] or Points(s.free, "1 point libre", "%d points libres"))

	window.name:SetText(s.build and (BuildName(s)) or s.entry and L["Build à mettre à jour"] or L["Pas encore de build"])
	window.origin:SetText(s.entry and L["Build de Lyorune"] or "")
	window.followed:SetShown(s.follow)
	window.follow:SetShown(s.build ~= nil and not s.follow)
	window.back:SetShown(s.mine ~= nil and not s.follow)
	window.back:ClearAllPoints()
	if s.build then window.back:SetPoint("RIGHT", window.follow, "LEFT", -6, 0) else window.back:SetPoint("RIGHT", -6, 0) end
	Enable(window.follow, not busy)
	Enable(window.back, not busy)

	local text, color, ready = Message(s)
	if note then text, color = note, tone end
	window.message:SetText(text)
	if color then window.message:SetTextColor(unpack(color)) else UI.Paint(window.message, "text") end
	window.all.label:SetText(s.count > 0 and Points(s.count, "Poser 1 point", "Poser %d points") or L["Rien à poser"])
	UI.FitButton(window.all)
	Enable(window.all, ready and not busy or false)
	Enable(window.one, ready and not busy or false)
	window.one:SetShown(s.count > 1 and s.build.ordered) -- (sans ordre, pas de « suivant » : le build se pose entier)
	window.message:SetPoint("LEFT", window.one:IsShown() and window.one or window.all, "RIGHT", 12, 0)
end

local FAILURES = {
	COMMIT = "Le jeu n'a pas validé les points. Aucun point n'a été posé.",
	TIMEOUT = "Le jeu n'a pas répondu. Regardez vos talents avant de recommencer.",
	ROLLBACK = "Des points préparés n'ont pas pu être annulés. Dans la fenêtre de talents du jeu, annulez-les sans les appliquer.",
	BUSY = "Une pose est déjà en cours.",
	FORBIDDEN = "Le jeu ne permet pas de changer de talents ici.",
}

-- Un clic du joueur, ou un changement de situation : le dernier résultat s'efface
local function Clear() note, tone, refused = nil, nil, nil end

-- Ce que la question « Poser ces points ? » a montré : si cela change pendant qu'elle est ouverte, elle ne vaut plus
local function Listed(s, count)
	local list = { Z:SpecGroup(), s.talents and s.talents.config or 0, s.entry and s.entry.id or "", s.count >= count and count or 0 }
	for i = 1, math.min(count, #s.order) do list[#list + 1] = s.order[i].node end
	return table.concat(list, " ")
end

local function Refresh()
	if not (window and window:IsShown()) or busy then return end
	local s = Read()
	if note == Z.L[FAILURES.ROLLBACK] and s.staged == false then Clear() end -- annulés depuis (fin du combat)
	if tone == GOOD and s.staged ~= false then Clear() end -- un point préparé à la main après la pose : le dire
	Draw(s)
	local ask = window.ask
	if ask:IsShown() and ask.listed ~= Listed(s, ask.count) then ask:Hide() end
end

-- Le jeu annonce chaque point préparé ou annulé : une seule lecture, à l'image suivante
local function Queue()
	if queued or busy or not (window and window:IsShown()) then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		Z:Try("fenêtre des talents", Refresh)
	end)
end

----------------------------------------------------------------------------------------------------
-- Poser
----------------------------------------------------------------------------------------------------
-- Les points appris passent du vert au doré, un par un, dans l'ordre du build
local function Fill(shown, count)
	local function End()
		busy = false
		Refresh()
	end
	if UI.Calm() or not window:IsShown() then return End() end
	local i = 0
	local ticker
	ticker = C_Timer.NewTicker(math.min(FILL, FILL_MAX / count), function()
		if not busy then return ticker and ticker:Cancel() end
		i = i + 1
		local step = shown.order[i]
		if i > count or not step or not window:IsShown() then
			if ticker then ticker:Cancel() end
			return End()
		end
		local node = step.node
		shown.have[node] = (shown.have[node] or 0) + 1
		shown.todo[node] = shown.todo[node] and shown.todo[node] > 1 and shown.todo[node] - 1 or nil
		shown.first = shown.build.ordered and shown.order[i + 1] and shown.order[i + 1].node or nil
		DrawCells(shown)
		if UI.Flash() then -- jamais plus de 3 éclairs par seconde
			local flash = window.flash
			flash:ClearAllPoints()
			flash:SetAllPoints(window.cells[node])
			flash:SetFrameLevel(window.cells[node].border:GetFrameLevel() + 2)
			flash:Show()
			flash.fade:Stop()
			flash.fade:Play()
		end
	end)
end

-- Fenêtre fermée pendant la validation : le résultat se lit dans la discussion
local function Tell()
	if note and not window:IsShown() then Z:Print(note) end
end

local function Done(shown, reason, detail)
	note, tone = nil, nil -- « ne bougez pas » ne vaut plus
	if reason == "OK" or reason == "LATE" then
		note, tone = Points(detail, "1 point posé.", "%d points posés."), GOOD
		Tell()
		if reason == "OK" then
			shown.placed, shown.free = shown.placed + detail, shown.free - detail
			Draw(shown) -- le résultat s'écrit tout de suite, les couleurs suivent
			return Fill(shown, detail)
		end
	elseif reason == "REFUSED" then
		refused = detail.node
		note, tone = Z.L["Le jeu a refusé « %s ». Aucun point n'a été posé."]:format(Z.SpellName(detail.spell) or "?"), WARN
		Tell()
	elseif FAILURES[reason] then
		note, tone = Z.L[FAILURES[reason]], WARN
		Tell()
	end -- les autres raisons se lisent dans l'état des talents (Message)
	busy = false
	Refresh()
end

local function Apply(count)
	window.ask:Hide()
	Clear()
	local shown = Read()
	if not (shown.follow and shown.build) or window.ask.listed ~= Listed(shown, count) then return Refresh() end
	busy = true
	note = Z.L["Le jeu valide vos points, ne bougez pas."]
	Draw(shown)
	Z.ApplyTalents(shown.build, function(reason, detail) Z:Try("pose des talents", Done, shown, reason, detail) end, false, count)
end

-- Rien n'est posé sans avoir vu la liste : talents et points, puis Poser ou Annuler
local function Ask(count)
	local ask, lines = window.ask, {}
	for i, group in ipairs(Grouped(state.order, count)) do lines[i] = (Z.SpellName(group.spell) or "?") .. " +" .. group.count end
	ask.count, ask.listed = count, Listed(state, count)
	ask.question:SetText(Points(count, "Poser ce point ?", "Poser ces %d points ?"))
	ask.list:SetText(table.concat(lines, "\n"))
	ask.box:SetHeight(math.max(130, 106 + math.ceil(ask.list:GetStringHeight())))
	ask:Show()
end

----------------------------------------------------------------------------------------------------
-- La fenêtre
----------------------------------------------------------------------------------------------------
local function CenterButton(b)
	b.label:SetJustifyH("CENTER")
	return UI.FitButton(b)
end

local function BuildAsk()
	local L = Z.L
	local ask = CreateFrame("Button", nil, window) -- rien ne se clique dessous ; un clic à côté de la question annule
	ask:SetAllPoints()
	ask:SetScript("OnClick", ask.Hide)
	ask:SetFrameLevel(window:GetFrameLevel() + 30)
	UI.Tex(ask, "BACKGROUND", 0, 0, 0, 0.62):SetAllPoints()
	local box = CreateFrame("Frame", nil, ask)
	box:SetWidth(400)
	box:EnableMouse(true)
	box:SetPoint("CENTER")
	UI.Paint(UI.Tex(box, "BACKGROUND"), "bg", 1):SetAllPoints()
	UI.Paint(UI.Border(box, 1), "gold")
	ask.box = box
	ask.question = UI.Label(box, 13)
	ask.question:SetPoint("TOP", 0, -18)
	ask.list = UI.Label(box, 12, nil, "accent")
	ask.list:SetPoint("TOP", 0, -44)
	ask.list:SetWidth(370)
	ask.list:SetSpacing(4)
	ask.yes = CenterButton(UI.Button(box, L["Poser"], 110, 26, function() Apply(ask.count) end))
	ask.yes:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -6, 16)
	ask.no = CenterButton(UI.Button(box, L["Annuler"], 110, 26, function() ask:Hide() end))
	ask.no:SetPoint("BOTTOMLEFT", box, "BOTTOM", 6, 16)
	ask:Hide()
	window.ask = ask
end

local function BuildSide()
	local L = Z.L
	local side = UI.Paint(UI.Tex(window, "BACKGROUND"), "side", "sideAlpha")
	side:SetDrawLayer("BACKGROUND", 5)
	side:SetPoint("TOPLEFT", SIDE_X - 12, -52)
	side:SetPoint("BOTTOMRIGHT", -14, 16)
	window.next = UI.Heading(window, 13)
	window.order = UI.Label(window, 11, nil, "dim")
	window.order:SetPoint("LEFT", window.next, "RIGHT", 8, 0)
	window.order:SetText(L["dans l'ordre"])
	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Frame", nil, window)
		row:SetSize(SIDE_W, 24)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(20, 20)
		row.icon:SetPoint("LEFT")
		row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		row.count = UI.Text(row, 12)
		row.count:SetPoint("RIGHT")
		row.name = UI.Label(row, 12)
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
		row.name:SetPoint("RIGHT", row.count, "LEFT", -8, 0)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		window.rows[i] = row
	end
	window.more = UI.Label(window, 12, nil, "dim")
	local about = UI.Heading(window, 13)
	about:SetPoint("TOPLEFT", SIDE_X, -60)
	about:SetText(L["Ce build"])
	window.about = UI.Label(window, 12)
	window.about:SetPoint("TOPLEFT", SIDE_X, -ABOUT_Y)
	window.about:SetWidth(SIDE_W)
	window.about:SetJustifyH("LEFT")
	window.about:SetSpacing(3)
	window.alert = UI.Check(window, L["Prévenir quand un point se débloque"], function() return not Z.char.talentPlan.quiet end,
		function(on) Z.char.talentPlan.quiet = not on or nil end)
	window.alert:SetWidth(SIDE_W)
	window.alert:SetPoint("TOPLEFT", SIDE_X, -526)
end

local function Build()
	local L = Z.L
	window = UI.Window("LyoruneTalents", L["Talents de soin"], WIDTH, HEIGHT)
	window.beside = true -- à côté des options, jamais dessous ni par-dessus
	window:SetFrameStrata("FULLSCREEN_DIALOG")
	tinsert(UISpecialFrames, "LyoruneTalents")
	window.logo = window:CreateTexture(nil, "ARTWORK")
	window.logo:SetTexture("Interface\\AddOns\\Lyorune\\Media\\Logo")
	window.titleX = 48
	UI.Decorate(window)
	window.who = UI.Label(window, 12, nil, "dim")
	window.who:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -48, -36)

	-- Usage, et mes points
	window.uses = UI.Segmented(window, "", (function()
		local list = {}
		for i, entry in ipairs(Z.talentUses) do list[i] = { entry[1], L[entry[2]] } end
		return list
	end)(), function() return use end, function(value)
		if busy then return end
		use = value
		Clear()
		Refresh()
	end)
	window.uses:SetWidth(window.uses.strip:GetWidth())
	window.uses:SetPoint("TOPLEFT", LEFT, -58)
	window.placed = UI.Label(window, 14, nil, "accent")
	window.placed:SetPoint("TOPRIGHT", window, "TOPLEFT", LEFT + PAGE_W, -55)
	window.free = UI.Label(window, 12)
	window.free:SetPoint("TOPRIGHT", window.placed, "BOTTOMRIGHT", 0, -2)

	-- Le build montré : le suivre, ou revenir à celui que je suis
	local bar = CreateFrame("Frame", nil, window)
	bar:SetSize(PAGE_W, 36)
	bar:SetPoint("TOPLEFT", LEFT, -98)
	UI.Paint(UI.Tex(bar, "BACKGROUND"), "panel"):SetAllPoints()
	UI.Paint(UI.Border(bar, 1), "line")
	window.name = UI.Label(bar, 14, nil, "accent")
	window.name:SetPoint("LEFT", 10, 0)
	window.origin = UI.Label(bar, 12, nil, "dim")
	window.origin:SetPoint("LEFT", window.name, "RIGHT", 10, 0)
	window.followed = UI.Text(bar, 12)
	window.followed:SetPoint("RIGHT", -12, 0)
	window.followed:SetTextColor(unpack(GOOD))
	window.followed:SetText(L["Build suivi"])
	window.follow = CenterButton(UI.Button(bar, L["Suivre ce build"], 120, 24, function()
		if busy or not state.entry then return end
		Z.FollowBuild(state.entry)
		Clear()
		Refresh()
	end))
	window.follow:SetPoint("RIGHT", -6, 0)
	window.back = CenterButton(UI.Button(bar, L["Revenir au mien"], 120, 24, function()
		if busy or not state.mine then return end
		use, branch = state.mine.use, state.mine.branch or branch
		Clear()
		Refresh()
	end))

	BuildTrees()

	-- Deux branches de soin (prêtre) : laquelle, à droite des usages, avec le nom que le jeu leur donne
	if branch then
		local list = {}
		for i, tree in ipairs(window.branches) do
			if Z.classTrees[Z.class][tree.id] == "HEALER" then list[#list + 1] = { tree.id, tree.name ~= "" and tree.name or tostring(i) } end
		end
		window.specs = UI.Segmented(window, "", list, function() return branch end, function(value)
			if busy then return end
			branch = value
			Clear()
			Refresh()
		end)
		window.specs:SetWidth(window.specs.strip:GetWidth())
		window.specs:SetPoint("LEFT", window.uses, "RIGHT", 12, 0)
	end

	-- Légende
	local before
	for i, entry in ipairs(LEGEND) do
		local dot = CreateFrame("Frame", nil, window)
		dot:SetSize(12, 12)
		if before then dot:SetPoint("LEFT", before, "RIGHT", 16, 0) else dot:SetPoint("TOPLEFT", LEFT + 2, -495) end
		if entry[1] == "off" then UI.Tex(dot, "BACKGROUND", DIM, DIM, DIM, 1):SetAllPoints() -- comme les icônes : gris
		else UI.Border(dot, 2):SetColor(unpack(LOOKS[entry[1]][1])) end
		before = UI.Label(window, 11, nil, "dim")
		before:SetPoint("LEFT", dot, "RIGHT", 6, 0)
		before:SetText(L[entry[2]])
	end

	window.all = CenterButton(UI.Button(window, "", 130, 28, function() if not busy and state.count > 0 then Ask(state.count) end end))
	window.all:SetPoint("TOPLEFT", LEFT, -522)
	window.one = CenterButton(UI.Button(window, L["Poser le suivant"], 130, 28, function() if not busy and state.count > 0 then Ask(1) end end))
	window.one:SetPoint("LEFT", window.all, "RIGHT", 8, 0)
	window.message = UI.Label(window, 12)
	window.message:SetPoint("RIGHT", window, "TOPLEFT", LEFT + PAGE_W, -536)
	window.message:SetJustifyH("LEFT")

	BuildSide()

	-- Éclat d'un point qui vient d'être appris
	local flash = CreateFrame("Frame", nil, window)
	UI.Tex(flash, "OVERLAY", 1, 0.89, 0.48, 1):SetAllPoints()
	flash:Hide() -- (jamais éteint par son opacité : le fondu d'ouverture la remettrait à 1)
	flash.fade = flash:CreateAnimationGroup()
	UI.AlphaAnim(flash.fade, 0.8, 0, 0.3)
	flash.fade:SetScript("OnFinished", function() flash:Hide() end)
	window.flash = flash

	BuildAsk()
	-- Le fondu d'ouverture remet à 1 la transparence posée pendant lui (UI.Window) : redessiner, sans relire les talents
	window.Appeared = function() if state and not busy then Draw(state) end end
	window:HookScript("OnShow", function()
		Clear()
		Refresh()
	end)
	window:HookScript("OnHide", function()
		window.breath:Stop()
		window.ask:Hide()
	end)
	UI.OnSkin(Queue)
	for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
		Z:On(event, Queue)
	end
	for _, event in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_REGEN_DISABLED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
		Z:On(event, function()
			if not busy then Clear() end
			Queue()
		end)
	end
end

-- La branche de soin à montrer d'abord : celle du build suivi, sinon ma spécialisation, sinon la première
local function FirstBranch(mine)
	local first
	for _, entry in ipairs(Z.healBuilds[Z.class] or {}) do
		if entry.branch and entry.branch == Z.MySpec() then first = entry.branch break end
		first = first or entry.branch
	end
	return mine and mine.branch or first
end

function Z:ToggleTalents()
	if window and window:IsShown() then return window:Close() end
	if not window then
		local mine = Z.FollowedBuild()
		use, branch = mine and mine.use or Z.talentUses[1][1], FirstBranch(mine)
		Build()
	end
	UI.Reopen(window)
	UI.Front(window)
end

-- Pour les tests
function Z:TalentsWindow() return window, state end
