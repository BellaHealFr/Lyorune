-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Loss.lua : perte de contrôle sur la case (chapitre Affaiblissements, 1.72.0).
--   locShow : l'icône et le temps restant de ce que le jeu appelle une perte de contrôle (étourdi, apeuré, réduit au
--     silence, école de sorts verrouillée par une interruption). Le jeu cache le détail à l'addon (documentation de
--     l'API, branche forever : LossOfControlDocumentation.lua) ; deux champs restent lisibles, la priorité et le type
--     d'affichage (« displayType » : 0, le jeu ne la montre pas, LossOfControlFrame.lua). L'image est passée telle quelle,
--     le temps restant vient d'un objet de durée donné au cadran de l'icône (GetActiveLossOfControlDuration).
--     Une seule icône, sans rien comparer : celle-ci est à la place et à la taille du contrôle subi, un cran dessous
--     (Auras.lua, Z.LossIcon) ; quand le jeu montre le contrôle comme une aura, son icône la couvre. Elle se voit seule
--     quand aucune aura n'est derrière (école verrouillée) ou que le jeu ne classe pas l'aura parmi les contrôles.
--     Cadenas du jeu (atlas « AdventureMapIcon-Lock ») sur une école verrouillée par une interruption.
--   locHealer : un soigneur qui perd le contrôle prend un liseré rouge le temps de la perte de contrôle.
-- Écoute par case (LOSS_OF_CONTROL_ADDED et _UPDATE, Frames.lua), ouverte seulement avec le réglage. Aucune minuterie :
-- la fin du cadran cache l'icône si le jeu ne prévient pas. Aucun son : le type est caché.

local _, Z = ...
local UI = Z.UI
local issecret = Z.IsSecret

local LOCK_ATLAS = "AdventureMapIcon-Lock"
local LOCK_RATIO = 28 / 37 -- (largeur sur hauteur de l'atlas)
local MAX_READ = 8 -- pertes de contrôle lues au plus par joueur (le jeu en donne rarement plus de deux)
Z.LOSS_HEALER_EDGE = { 0.878, 0.125, 0.125 } -- liseré du soigneur (maquette secLoc)

-- Le client a-t-il ces fonctions ? (lu à chaque fois : un changement de version du jeu suffit)
function Z.HasLoss()
	local LOC = C_LossOfControl
	return LOC ~= nil and LOC.GetActiveLossOfControlDataByUnit ~= nil and LOC.GetActiveLossOfControlDataCountByUnit ~= nil
end

-- La perte de contrôle à montrer : celle de plus haute priorité que le jeu affiche lui-même (displayType ~= 0).
-- Seuls le nombre, la priorité et le type d'affichage sont lus : jamais secrets (relevé du Goulet, documentation).
local function Pick(unit)
	local LOC = C_LossOfControl
	local ok, count = pcall(LOC.GetActiveLossOfControlDataCountByUnit, unit)
	if not ok or issecret(count) or type(count) ~= "number" or count < 1 then return end
	local best, bestIndex
	for i = 1, math.min(count, MAX_READ) do
		local okData, data = pcall(LOC.GetActiveLossOfControlDataByUnit, unit, i)
		if okData and not issecret(data) and data ~= nil then
			local shown, priority = data.displayType, data.priority
			if not issecret(shown) and shown ~= 0 and not issecret(priority) and type(priority) == "number"
				and (not best or priority > best.priority) then
				best, bestIndex = data, i
			end
		end
	end
	return best, bestIndex
end

-- École verrouillée par une interruption : priorité 2 (lisible) et aucune aura derrière (numéro d'aura ni secret ni
-- présent ; une valeur secrète n'est jamais vide), deux réponses lisibles même quand le détail est caché.
local INTERRUPT_PRIORITY = 2
local function Interrupted(data)
	local id = data.auraInstanceID
	return data.priority == INTERRUPT_PRIORITY and not issecret(id) and id == nil
end

-- Le cadenas, au coin haut droit de l'icône, à la hauteur d'un badge (Z.BadgeFor) : le type reste au coin gauche
function Z.LossLock(icon, shown)
	local lock = icon.lock
	if not shown then
		if lock then lock:Hide() end
		return
	end
	if not lock then
		lock = icon.border:CreateTexture(nil, "OVERLAY") -- au-dessus du cadran, comme le badge du type
		lock:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
		lock:SetAtlas(LOCK_ATLAS)
		icon.lock = lock
	end
	local height = Z.BadgeFor(icon:GetWidth())
	lock:SetSize(math.max(3, math.floor(height * LOCK_RATIO + 0.5)), height)
	lock:Show()
end

-- Liseré rouge du soigneur : le dessin du cadre de dissipation (2 pixels dans la case), au-dessus de lui : +4, comme
-- l'icône de perte de contrôle (le cadre de dissipation des conteneurs est dans les places fixes, +3 ; l'ancien, +1)
function Z.LossEdge(b, shown)
	local edge = b.lossEdge
	if not shown then
		if edge then edge:Hide() end
		return
	end
	if not edge then
		edge = UI.Border(b.over, 2)
		edge:SetFrameLevel(b.over:GetFrameLevel() + 4)
		local rgb = Z.LOSS_HEALER_EDGE
		edge:SetColor(rgb[1], rgb[2], rgb[3], 1)
		b.lossEdge = edge
	end
	edge:Show()
end

local function Clear(b)
	if b.lossIcon then b.lossIcon:Hide() end
	Z.LossEdge(b, false)
end

-- Relit la perte de contrôle de la case (événement, changement de joueur, réglage)
function Z.UpdateLoss(b)
	local db = Z.db
	local unit = b.unit
	if not (b.lossListen and db.locShow and unit and Z.HasLoss()) then return Clear(b) end
	local data, index = Pick(unit)
	if not data then return Clear(b) end
	local icon = Z.LossIcon(b)
	icon.texture:SetTexture(data.iconTexture) -- (secret : passé tel quel, le jeu le dessine)
	icon.texture:SetDesaturated(false)
	icon.texture:SetVertexColor(1, 1, 1)
	local duration, LOC = nil, C_LossOfControl
	if LOC.GetActiveLossOfControlDuration then
		local ok, value = pcall(LOC.GetActiveLossOfControlDuration, unit, index)
		if ok then duration = value end
	end
	if duration then icon.cooldown:SetCooldownFromDurationObject(duration) else icon.cooldown:Clear() end
	icon.cooldown:SetDrawSwipe(true)
	Z.SetCountdown(icon, db.debuffCountdown)
	icon.count:SetText("")
	Z.LossLock(icon, Interrupted(data))
	icon:SetAlpha(1)
	icon:Show()
	Z.LossEdge(b, db.locHealer and b.lossHealer or false)
end

-- Écoute de la case : ouverte avec le réglage, sur le joueur de la case (UpdateRole, Frames.lua). healer : son rôle.
function Z.WatchLoss(b, healer)
	local wanted = (Z.db.locShow and b.unit and Z.HasLoss()) and true or false
	b.lossHealer = healer and true or false
	if wanted ~= b.lossListen then
		b.lossListen = wanted
		for _, event in ipairs({ "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE" }) do
			if wanted then pcall(b.RegisterUnitEvent, b, event, b.unit) else b:UnregisterEvent(event) end
		end
	end
	Z.UpdateLoss(b)
end

-- Événements d'une case (Frames.lua, OnEvent) : la case est relue entière, l'index donné par le jeu ne suffit pas
Z.lossEvents = { LOSS_OF_CONTROL_ADDED = Z.UpdateLoss, LOSS_OF_CONTROL_UPDATE = Z.UpdateLoss }
