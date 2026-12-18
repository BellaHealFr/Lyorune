-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Aim.lua : joueur frappé par ma cible (viseur, réglage « hitMark »).
-- En donjon et en raid, le jeu dit à l'addon, par la menace, quel joueur tient chaque ennemi (statut 2 ou 3) : lisible
-- face au jeton de la barre de nom de l'ennemi (« nameplateN »), secret face à un jeton composé (« targettarget »).
-- Relevés en jeu du 17/12/2026 (CIBLAGE-PVP.md, § 4) ; même voie que un autre addon et un autre addon, sans leur minuterie.
-- Pas de boucle : seule la barre de nom de l'ennemi suivi est relue, à chaque UNIT_THREAT_LIST_UPDATE qui la
-- concerne, d'abord face au joueur qui le tenait déjà (un seul appel le plus souvent), le groupe entier seulement
-- quand il a changé de main. Sans barre de nom (barres masquées, ennemi trop loin) : rien ne s'allume, comme le
-- disent les options. En champ de bataille, il n'y a pas de menace entre joueurs : rien ne s'allume.

local _, Z = ...
local issecret = Z.IsSecret

local members = {}  -- unités du groupe, celles des cases : « raidN » en raid, sinon « player » et « partyN »
local isMember = {} -- les mêmes, en clés : en raid, « player » et « partyN » existent encore mais aucune case ne les porte
local aimUnit       -- unité du groupe que frappe l'ennemi suivi (viseur)
local aimPlate      -- jeton de la barre de nom de l'ennemi suivi (« nameplateN ») ; nil sans barre
local listening = false
local watch = CreateFrame("Frame")

-- Couleurs du viseur (Z.choices.hitColor), celles de la maquette ; les options en font leurs vignettes
Z.AIM_COLORS = { ORANGE = { 1, 0.604, 0.165 }, CYAN = { 0.208, 0.839, 0.816 }, WHITE = { 1, 1, 1 } }
local AIM_COLORS = Z.AIM_COLORS

local function Members()
	wipe(members)
	wipe(isMember)
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do members[#members + 1] = "raid" .. i end
	else
		members[1] = "player"
		for i = 1, 4 do members[#members + 1] = "party" .. i end
	end
	for i = 1, #members do isMember[members[i]] = true end
end

-- Ce joueur tient-il cet ennemi ? Réponse secrète ou absente : non (le secret se teste avant toute comparaison)
local function Holds(unit, enemy)
	local status = UnitThreatSituation(unit, enemy)
	if issecret(status) or not status then return false end
	return status >= 2
end

-- Qui tient cet ennemi : celui d'avant d'abord, sinon le premier du groupe dont la menace le dit (un seul à la fois)
local function FindHolder(enemy, before)
	if before and isMember[before] and UnitExists(before) and Holds(before, enemy) then return before end
	for i = 1, #members do
		local unit = members[i]
		if unit ~= before and UnitExists(unit) and Holds(unit, enemy) then return unit end
	end
end

-- Jeton de la barre de nom d'une unité (« target ») : la menace s'y lit, pas sur le jeton composé.
-- Barre absente, interdite (amis en instance) ou secrète : nil. Le secret se teste avant tout test de valeur.
-- Cadre de la barre de nom d'une unité, ou nil (refusée, absente ou secrète)
local function PlateFrame(unit)
	if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
	if not ok or issecret(plate) or type(plate) ~= "table" then return end
	return plate
end

local function PlateOf(unit)
	local plate = PlateFrame(unit)
	if not plate then return end
	local token = plate.namePlateUnitToken
	if issecret(token) then return end
	if token == nil and type(plate.UnitFrame) == "table" then token = plate.UnitFrame.unit end
	if issecret(token) or type(token) ~= "string" or not token:match("^nameplate%d+$") then return end
	return token
end

----------------------------------------------------------------------------------------------------
-- Dessin, sur les vraies cases comme sur les cases du mode test et des options
----------------------------------------------------------------------------------------------------
-- Viseur : un angle à chacun des quatre coins, débordant un peu de la case, trait de couleur sur un trait noir
local CORNERS = { { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }
-- Longueur des angles selon la taille de la case (6 à 12 px), recalculée seulement si elle change
local function FitAim(aim, w, h)
	local arm = math.max(6, math.min(12, math.floor(math.min(w or 0, h or 0) / 3)))
	if aim.arm == arm then return end
	aim.arm = arm
	for _, part in ipairs(aim.parts) do
		local point, sx, sy = part.corner[1], part.corner[2], part.corner[3]
		local out, thick, long = part.black and 3 or 2, part.black and 5 or 3, arm + (part.black and 3 or 1)
		part.tex:ClearAllPoints()
		part.tex:SetPoint(point, aim, point, -sx * out, -sy * out)
		if part.across then part.tex:SetSize(long, thick) else part.tex:SetSize(thick, long) end
	end
end

local function BuildAim(cell)
	local aim = CreateFrame("Frame", nil, cell)
	aim:SetAllPoints()
	aim:SetFrameLevel(cell:GetFrameLevel() + 20) -- au-dessus des icônes et de la case voisine
	aim.parts = {}
	for _, corner in ipairs(CORNERS) do
		for _, layer in ipairs({ 0, 1 }) do -- noir dessous, couleur dessus
			for _, across in ipairs({ true, false }) do
				local tex = aim:CreateTexture(nil, "OVERLAY", nil, layer)
				tex:SetTexture("Interface\\Buttons\\WHITE8x8")
				if layer == 0 then tex:SetVertexColor(0, 0, 0, 1) end
				aim.parts[#aim.parts + 1] = { tex = tex, corner = corner, black = layer == 0, across = across }
			end
		end
	end
	aim:Hide()
	-- La case change de taille (forme, profil par taille, réduction en raid : en combat, à la fin du combat) : les
	-- angles suivent, sans attendre le prochain dessin
	aim:SetScript("OnSizeChanged", function(self, w, h) self:Fit(w, h) end)
	aim.Fit = FitAim
	cell.aim = aim
	return aim
end

-- color : une clé de Z.choices.hitColor, ou nil pour rien
function Z.PaintAim(cell, color)
	local rgb = color and AIM_COLORS[color]
	if not rgb then
		if cell.aim then cell.aim:Hide() end
		return
	end
	local aim = cell.aim or BuildAim(cell)
	FitAim(aim, cell:GetSize())
	if aim.color ~= color then -- (le trait noir ne change jamais)
		aim.color = color
		for _, part in ipairs(aim.parts) do
			if not part.black then part.tex:SetVertexColor(rgb[1], rgb[2], rgb[3], 1) end
		end
	end
	aim:Show()
end

----------------------------------------------------------------------------------------------------
-- Les vraies cases
----------------------------------------------------------------------------------------------------
-- Une case : son viseur (Frames.lua, UpdateAll). Cases Cible, familiers : rien.
function Z.PaintAimCell(b)
	local db = Z.db
	local unit = not b.extra and b.unit or nil
	Z.PaintAim(b, db.hitMark and unit and unit == aimUnit and db.hitColor or nil)
end

-- Les cases d'une ou deux unités seulement (une case par joueur et par cadre : Groupe, Tanks, Épinglés)
local function Repaint(a, c)
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and (b.unit == a or b.unit == c) and b:IsVisible() then Z.PaintAimCell(b) end
	end
end

-- L'ennemi suivi : ma cible, ma focalisation, ou ma cible si c'est un ennemi et sinon ma focalisation (« AUTO »)
local function Followed()
	local follow = Z.db.hitFollow
	if follow == "target" or follow == "focus" then return follow end
	if UnitExists("target") then
		-- Réponse secrète : ma cible seulement si elle a une barre de nom (un allié ciblé en instance n'en a pas)
		local enemy = UnitCanAttack("player", "target")
		if issecret(enemy) then return PlateOf("target") and "target" or "focus" end
		-- Une cible morte reste attaquable : le boss en focalisation reprend la main (réponse secrète : vivante)
		local dead = UnitIsDeadOrGhost("target")
		if enemy and (issecret(dead) or not dead) then return "target" end
	end
	return "focus"
end

-- Barre de nom suivie : la menace n'est écoutée que pour elle (un seul ennemi, pas tous ceux du combat)
local function SetPlate(plate)
	if plate == aimPlate then return end
	aimPlate = plate
	if plate then watch:RegisterUnitEvent("UNIT_THREAT_LIST_UPDATE", plate)
	else watch:UnregisterEvent("UNIT_THREAT_LIST_UPDATE") end
end

-- Qui tient l'ennemi suivi, relu sur sa barre (menace changée, barre apparue) ; repeint si ça change de main
local function Reread()
	local before = aimUnit
	aimUnit = FindHolder(aimPlate, before)
	if aimUnit ~= before then Repaint(before, aimUnit) end
end

-- L'ennemi suivi relu : sa barre de nom, puis qui il frappe. gone : barre en train de partir (pendant
-- NAME_PLATE_UNIT_REMOVED, le jeu la donne encore) ; quiet : sans repeindre (RereadAll repeint tout ensuite).
local function RefreshAim(gone, quiet)
	local before = aimUnit
	aimUnit = nil
	local plate
	if Z.db.hitMark then
		local source = Followed()
		plate = UnitExists(source) and PlateOf(source) or nil
		if plate == gone then plate = nil end
	end
	SetPlate(plate)
	if plate then aimUnit = FindHolder(plate, before) end
	if not quiet and aimUnit ~= before then Repaint(before, aimUnit) end
end

-- Tout relire : groupe changé, réglage changé. Un seul passage sur les cases ; le joueur d'avant reste le premier
-- relu (sa menace est vérifiée, même si un changement de groupe a donné son jeton à un autre).
local function RereadAll(quiet)
	Members()
	RefreshAim(nil, true)
	if quiet then return end
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and b:IsVisible() then Z.PaintAimCell(b) end
	end
end

-- (UNIT_THREAT_LIST_UPDATE à part : écouté pour la seule barre suivie, SetPlate)
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED" }

-- Le tri d'abord, sans rien créer : seule la barre de l'ennemi suivi compte
watch:SetScript("OnEvent", function(_, event, unit)
	if event == "UNIT_THREAT_LIST_UPDATE" or event == "NAME_PLATE_UNIT_REMOVED" then
		if not aimPlate or issecret(unit) or unit ~= aimPlate then return end
		if event == "NAME_PLATE_UNIT_REMOVED" then Z:Try(event, RefreshAim, unit) else Z:Try(event, Reread) end
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		if issecret(unit) or type(unit) ~= "string" then return end
		-- Jeton de la barre suivie donné à un nouvel ennemi (son départ manqué) : l'ennemi suivi est relu
		if unit == aimPlate then return Z:Try(event, RefreshAim) end
		if aimPlate then return end -- l'ennemi suivi a déjà sa barre
		-- Le jeton reçu est celui de la barre : le champ que lit PlateOf peut ne pas être encore posé par le jeu.
		-- Les deux cadres de barre comparés d'abord (des tables, jamais secrètes), sinon UnitIsUnit (parfois secret).
		local source = Followed()
		if not UnitExists(source) then return end
		local mine = PlateFrame(source)
		local same = mine ~= nil and mine == PlateFrame(unit)
		if not same then
			same = UnitIsUnit(unit, source)
			if issecret(same) then return Z:Try(event, RefreshAim) end -- réponse refusée : relecture complète
		end
		if same then SetPlate(unit); Z:Try(event, Reread) end
	else
		Z:Try(event, RefreshAim) -- cible ou focalisation changée
	end
end)

-- Réglages changés (Z:Refresh) : écoute ouverte seulement si le viseur sert
-- quiet : sans repeindre les cases (Z:Refresh les repeint toutes juste après, Frames.lua)
function Z:RefreshAim(quiet)
	local wanted = Z.db.hitMark and true or false
	if not wanted and not listening and not aimUnit then return end -- (coupé et déjà éteint : rien à relire)
	if wanted ~= listening then
		listening = wanted
		for _, event in ipairs(EVENTS) do
			if wanted then pcall(watch.RegisterEvent, watch, event) else watch:UnregisterEvent(event) end
		end
		-- Ma cible qui devient hostile sans changer (PNJ qui se change en boss) : l'ennemi suivi est relu
		if wanted then pcall(watch.RegisterUnitEvent, watch, "UNIT_FACTION", "target")
		else watch:UnregisterEvent("UNIT_FACTION") end
	end
	RereadAll(quiet)
end

-- Connexion, /reload : l'écoute s'ouvre d'elle-même si le viseur est coché (Z:Refresh n'y passe pas à coup sûr).
-- Après celui de Core.lua (fichier chargé avant) : les cases existent déjà.
Z:On("PLAYER_LOGIN", function() Z:RefreshAim() end)

-- Groupe changé : les jetons « raidN » changent de joueur (une fois par image, Core.lua)
-- (sans repeindre : le rappel de Frames.lua, inscrit après celui-ci, redessine ensuite toutes les cases visibles)
Z:OnRoster(function()
	if listening then RereadAll(true) end
end)

-- Barres de nom des ennemis affichées ? (réglage du jeu, lu, jamais changé)
function Z.EnemyPlatesShown()
	if not GetCVarBool then return true end
	local ok, shown = pcall(GetCVarBool, "nameplateShowEnemies")
	return not ok or shown and true or false
end

-- Pour les tests
Z.AimState = function() return aimUnit, aimPlate end
