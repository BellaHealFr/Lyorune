-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Frames.lua : les cases des joueurs (vie, soins entrants, bouclier, mana, nom, rôle, portée...).
-- Performance : chaque case n'écoute que les événements de SON joueur, et ne redessine que ce qui a changé.

local _, Z = ...
local UI = Z.UI
local L = Z.L
local issecret = Z.IsSecret

local UnitHealth, UnitHealthMax, UnitHealthPercent, UnitHealthMissing = UnitHealth, UnitHealthMax, UnitHealthPercent, UnitHealthMissing
local UnitIsConnected, UnitIsDeadOrGhost, UnitIsGhost, UnitInRange = UnitIsConnected, UnitIsDeadOrGhost, UnitIsGhost, UnitInRange
local UnitGetDetailedHealPrediction, UnitPower, UnitPowerMax = UnitGetDetailedHealPrediction, UnitPower, UnitPowerMax
local UnitPhaseReason = UnitPhaseReason
local UnitPowerPercent = UnitPowerPercent
local SummonStatus = C_IncomingSummon and C_IncomingSummon.IncomingSummonStatus

local db
local buttons = {}   -- toutes les cases, tous cadres confondus
Z.buttons = buttons
Z.headers = {}       -- cadre principal, tanks, familiers

local MANA = 0
-- Teintes de la barre de mana (réglage « manaColor ») : bleu par défaut, comme dans le jeu
Z.manaColors = {
	BLUE = { 0.25, 0.50, 1.00 }, SKY = { 0.40, 0.75, 1.00 }, PURPLE = { 0.62, 0.42, 1.00 },
	TEAL = { 0.20, 0.82, 0.82 }, WHITE = { 0.88, 0.90, 0.95 },
}

-- Couleur de la barre de ressource : la mana prend la teinte choisie (manaColor) ; rage, énergie, focalisation et les
-- autres prennent la couleur des barres du jeu (PowerBarColor), comme chez les autres cadres de soin
function Z.PowerColor(powerType, token)
	if powerType ~= MANA then
		local color = PowerBarColor and (PowerBarColor[token or ""] or PowerBarColor[powerType])
		if color and color.r then return color.r, color.g, color.b end
	end
	return unpack(Z.manaColors[Z.db.manaColor] or Z.manaColors.BLUE)
end
-- Signal du jeu (ping) : un modèle du jeu rend la case sensible à la touche de signal, qui marque alors le
-- joueur de la case pour tout le groupe. Absent d'un client plus ancien : les cases s'en passent.
local PING_TEMPLATE = PingableType_UnitFrameMixin and ",PingableUnitFrameTemplate" or ""
local SMOOTH = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
local smoothing      -- SMOOTH ou nil selon l'option

-- Ordre de dessin des segments dans la barre de vie. Elle rogne ses enfants : le jeu y ignore alors l'ordre des
-- cadres, seules comptent les couches (sous-niveaux d'ARTWORK). Des places restent libres pour les segments à
-- venir (mon soin séparé de celui des autres, soins sur la durée). Le relief du thème (b.shade) passe sur tout.
-- Les segments qui se suivent (mon soin, celui des autres, soins sur la durée) ne se recouvrent jamais : même couche.
-- Au-dessus de mon soin : la teinte du gaspillage (ambre puis cuivre), et tout en haut le voile de l'incantation.
-- Le prochain coup de mes soins sur la durée, plus franc, se pose sur le début de leur segment.
-- La part perdue se pose sur la fin de la vie (jamais sur un segment), sous le bouclier en bande et l'absorption.
-- La vie basse (vie restante en rouge) se pose sur la vie, juste dessous la part perdue : celle-ci reste lisible.
local LAYER = { health = -1, incoming = 1, others = 1, hot = 1, hotNext = 2, pending = 1, overheal = 2, overhealMore = 3, absorb = 4,
	stripes = 5, healAbsorb = 6, castFill = 7, landing = 7, lost = 1, lostStripes = 2, lostMore = 3, low = 0 }
-- Alerte de gaspillage : ambre, puis cuivre au-delà de 25 % de la vie. Jamais de rouge (il veut dire « en danger »).
local OVERHEAL_COLOR, OVERHEAL_MORE_COLOR = { 1.00, 0.76, 0.22, 0.70 }, { 0.86, 0.45, 0.20, 0.75 }
local OTHERS_ALPHA = 0.5 -- soins en route des autres : la teinte du mien, plus pâle
local PENDING_FILL = 0.35 -- soin en attente : la teinte de mes soins sur la durée, à peine remplie
Z.OTHERS_ALPHA = OTHERS_ALPHA -- (le mode test aussi)
-- Teinte des soins en route d'une case : le mien, puis ceux des autres plus pâles (cases et mode test)
function Z.SetIncomingColor(cell, c)
	cell.incoming:SetStatusBarColor(c[1], c[2], c[3], c[4])
	if cell.incomingOthers then cell.incomingOthers:SetStatusBarColor(c[1], c[2], c[3], (c[4] or 1) * OTHERS_ALPHA) end
end
local SHIELD_ATLAS = "RaidFrame-Shield-Overlay" -- rayures du bouclier des cadres du jeu
local SHIELD_STRIPES = "Interface\\RaidFrame\\Shield-Overlay" -- les mêmes, en image (client sans l'atlas)
-- Part perdue : rayures ambre (cuivre au-delà d'un quart) sur un voile sombre, visibles sur toutes les couleurs de
-- barre (l'ambre seul se fond dans l'orange du druide)
local LOST_VEIL = { 0, 0, 0, 0.55 }
local LOST_COLOR, LOST_MORE_COLOR = { 1.00, 0.78, 0.25, 1 }, { 1.00, 0.45, 0.15, 1 }
-- Remplissage au demi-pixel près : sans le calage sur les pixels de l'écran, une barre étroite (mon soin en route,
-- son voile) avance d'un mouvement continu au lieu de petits sauts d'un pixel
local function Unsnap(tex)
	if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
	if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
end
Z.Unsnap = Unsnap
local function SetLayer(bar, sub)
	local tex = bar:GetStatusBarTexture()
	tex:SetDrawLayer("ARTWORK", sub)
	Unsnap(tex)
end
-- Rayures du jeu en mosaïque, calées sur le remplissage d'une barre : le jeu les répète à sa taille (aucun calcul sur
-- la largeur, qui suit une valeur secrète). L'atlas des cadres du jeu à son échelle, sinon l'image répétée.
local function Stripes(bar, sub)
	local tex = bar:CreateTexture(nil, "ARTWORK", nil, sub)
	local wrap = TextureKitConstants and TextureKitConstants.AddressModeWrap
	local atlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(SHIELD_ATLAS)
	if not (atlas and SetTextureWithAddressModeOptions and wrap and pcall(SetTextureWithAddressModeOptions, tex,
		SHIELD_ATLAS, TextureKitConstants.IgnoreAtlasSize, wrap, wrap)) then
		tex:SetTexture(SHIELD_STRIPES, "REPEAT", "REPEAT")
		if tex.SetHorizTile then tex:SetHorizTile(true) end
		if tex.SetVertTile then tex:SetVertTile(true) end
	end
	tex:SetAllPoints(bar:GetStatusBarTexture())
	Unsnap(tex)
	return tex
end
-- Rayures sur la vie elle-même, sous tous les segments (allié sous Contrôle mental, Charm.lua)
function Z.LifeStripes(hp) return Stripes(hp, LAYER.low) end
-- /lyorune soins : l'état de la part perdue sur une case (affichée, visible, opacité, niveaux, tailles, valeur)
function Z.LostReport(b)
	local function N(v) return issecret(v) and "secret" or type(v) == "number" and ("%.1f"):format(v) or tostring(v) end
	local parts = { ("réglages : alerte %s, soins en route %s, couleur %s, vie %s, niveau vie %s"):format(
		tostring(db.overhealWarn), tostring(db.showIncoming), tostring(db.color),
		b.hp:IsVisible() and "visible" or "cachée", N(b.hp:GetFrameLevel())) }
	for i, bar in ipairs(b.lostBars or {}) do
		local owner, fill, mask = bar:GetParent(), bar:GetStatusBarTexture(), bar.mask
		parts[#parts + 1] = ("morceau %d : montré %s, visible %s, opacité %s, niveau %s (porteur %s), masque %s x %s, barre %s x %s, valeur %s, remplissage montré %s"):format(
			i, tostring(bar:IsShown()), tostring(bar:IsVisible()), N(bar:GetEffectiveAlpha()), N(bar:GetFrameLevel()),
			N(owner:GetFrameLevel()), N(mask:GetWidth()), N(mask:GetHeight()), N(bar:GetWidth()), N(bar:GetHeight()),
			N(bar:GetValue()), tostring(fill and fill:IsShown()))
		local hot = b.lostHots and b.lostHots[i]
		if hot then
			parts[#parts + 1] = ("morceau %d, soins sur la durée : montré %s, valeur %s, largeur %s"):format(
				i, tostring(hot:IsShown()), N(hot:GetValue()), N(hot:GetWidth()))
		end
	end
	return parts
end

-- Un morceau de la part perdue : une barre remplie depuis le bord droit, de la taille de « area » (vie, ou mana),
-- suivie à gauche de celle de mes soins sur la durée (b.lostHots),
-- enfant de « owner », coupée au bout de la vie par un masque de la barre elle-même (un masque ne coupe que les
-- textures de son cadre), du bas gauche de « area » au coin « corner » du remplissage de la vie ; voile sombre,
-- rayures ambre et trait ambre là où la perte commence, rayures et trait cuivre allumés par un booléen du jeu. Tous
-- les morceaux d'une case : b.lostBars, et leur cuivre b.lostMores.
-- Un masque, pas un cadre qui rogne : un cadre rogné dont un bord suit une valeur secrète (le bout de la vie) cesse de
-- s'afficher en contenu restreint (essai en jeu du 28/11/2026 : invisible, bien que montré, visible et opaque).
local function LostMask(b, bar, area, corner)
	local mask = bar:CreateMaskTexture()
	mask:SetTexture(UI.WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "NEAREST")
	mask:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT")
	mask:SetPoint("TOPRIGHT", b.hp:GetStatusBarTexture(), corner)
	Unsnap(mask)
	bar.mask = mask
	return mask
end
-- Voile, rayures ambre (et cuivre si copper : rendues pour b.lostMores) d'une barre de la part perdue, masqués
local function LostLook(bar, mask, copper)
	bar:SetReverseFill(true)
	bar:SetStatusBarTexture(UI.WHITE)
	SetLayer(bar, LAYER.lost)
	bar:SetStatusBarColor(unpack(LOST_VEIL))
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	bar:GetStatusBarTexture():AddMaskTexture(mask)
	local made = {}
	for _, more in ipairs(copper and { false, true } or { false }) do
		-- (rayures du jeu passées en gris : sinon leur bleu pâle écrase la teinte)
		local stripes = Stripes(bar, more and LAYER.lostMore or LAYER.lostStripes)
		if stripes.SetDesaturated then stripes:SetDesaturated(true) end
		stripes:SetVertexColor(unpack(more and LOST_MORE_COLOR or LOST_COLOR))
		stripes:AddMaskTexture(mask)
		if more then stripes:SetAlpha(0) made[#made + 1] = stripes end
	end
	return made
end
local function LostBar(b, owner, area, corner)
	b.lostBars, b.lostHots, b.lostMores = b.lostBars or {}, b.lostHots or {}, b.lostMores or {}
	-- les soins en route annoncés par le jeu, depuis le bord droit
	local bar = CreateFrame("StatusBar", nil, owner)
	bar:SetAllPoints(area)
	for _, more in ipairs(LostLook(bar, LostMask(b, bar, area, corner), true)) do b.lostMores[#b.lostMores + 1] = more end
	b.lostBars[#b.lostBars + 1] = bar
	-- puis, à leur gauche, ce que mes soins sur la durée rendront encore (Hots.lua : le jeu ne les annonce pas) ;
	-- toujours la plus à gauche, même vide : son trait marque où la perte commence
	local fill = bar:GetStatusBarTexture()
	local hot = CreateFrame("StatusBar", nil, owner)
	hot:SetPoint("TOPRIGHT", fill, "TOPLEFT")
	hot:SetPoint("BOTTOMRIGHT", fill, "BOTTOMLEFT")
	hot:SetFrameLevel(bar:GetFrameLevel() + 1) -- (son trait toujours au-dessus du voile de la première)
	local hotMask = LostMask(b, hot, area, corner)
	LostLook(hot, hotMask, false)
	b.lostHots[#b.lostHots + 1] = hot
	local hotFill = hot:GetStatusBarTexture()
	for _, more in ipairs({ false, true }) do
		local edge = hot:CreateTexture(nil, "ARTWORK", nil, more and LAYER.lostMore or LAYER.lostStripes)
		edge:SetColorTexture(unpack(more and LOST_MORE_COLOR or LOST_COLOR))
		edge:SetPoint("TOPLEFT", hotFill, "TOPLEFT")
		edge:SetPoint("BOTTOMLEFT", hotFill, "BOTTOMLEFT")
		edge:SetWidth(2)
		Unsnap(edge)
		edge:AddMaskTexture(hotMask)
		if more then edge:SetAlpha(0) b.lostMores[#b.lostMores + 1] = edge end
	end
	return bar
end

-- Soins en route sur une barre verte : la teinte de contraste du thème, sinon le vert du soin se fond dans
-- celui de la vie. Couleur lisible (classe, camp, mode test) : jamais une valeur secrète.
local incomingTheme -- thème courant, gardé par BuildCurves à chaque Refresh
local function IsGreen(r, g, bl) return g - math.max(r, bl) >= 0.15 end
function Z.IncomingColor(r, g, bl)
	local theme = incomingTheme or Z:Theme()
	return IsGreen(r, g, bl) and theme.incomingOnGreen or theme.incoming -- (thème sans contraste : couleur normale)
end
local rangeAlpha = 0.35

----------------------------------------------------------------------------------------------------
-- Courbes : le jeu calcule la couleur à partir de la vie, même quand la valeur est secrète
----------------------------------------------------------------------------------------------------
local function ColorCurve(step, points)
	local curve = C_CurveUtil.CreateColorCurve()
	curve:SetType(step and Enum.LuaCurveType.Step or Enum.LuaCurveType.Linear)
	for i = 1, #points, 5 do
		curve:AddPoint(points[i], CreateColor(points[i + 1], points[i + 2], points[i + 3], points[i + 4]))
	end
	return curve
end

local healthCurve, hideWhenFullCurve, lowHealthCurve, lowManaCurve, healCalculator
local overCalculator -- alerte de gaspillage, second niveau : les soins en route dépassent la vie de plus de 25 %
local lostCalculator -- part perdue : les soins en route bornés à la vie max (pas à la vie qui manque)
local incomingCurve, othersCurve -- couleur des soins en route (le mien, ceux des autres) en « Vie restante » (BuildCurves)
local healthyCurve, healthyDeficitCurve -- joueur en bonne santé estompé (réglage healthyFade, BuildCurves)

-- Joueur en bonne santé estompé (réglage healthyFade, éteint au départ) : au-dessus du seuil, la vie, la mana, le
-- nom et le chiffre de vie passent à HEALTHY_ALPHA. L'opacité vient d'une courbe du jeu : la vie n'est jamais
-- comparée, ça marche en combat. Les icônes, la dissipation, la menace et le contour de ma cible restent nets :
-- un joueur en bonne santé mais à dissiper ressort quand même. La case survolée reste nette (b.hovered).
-- Ma cible n'a pas d'exception : « est-ce ma cible » peut être secret et ne se combine pas avec la courbe.
local HEALTHY_ALPHA = 0.5
Z.HEALTHY_ALPHA = HEALTHY_ALPHA -- le mode test estompe de la même façon
function Z.SetHealthyAlpha(b, alpha)
	b.hp:SetAlpha(alpha)
	b.power:SetAlpha(alpha)
	b.name:SetAlpha(alpha)
end

-- Taille d'une case, réduite en grand raid si l'option est cochée (C62 : moins fort qu'avant, 0,7 effaçait les
-- icônes et le nom). En mode test, on compte les faux joueurs : l'aperçu à 40 montre la vraie taille d'un raid de 40.
-- members : un nombre de joueurs donné (cadre de raid en miniature de l'Accueil des options).
local drawnMembers -- joueurs d'un dessin des options (Z.WithMembers) ; nil : la situation du moment
local function ShrinkFactor(members)
	if not db.autoShrink then return 1 end
	members = members or drawnMembers or (Z.previewActive and Z:PreviewSize() or GetNumGroupMembers())
	return members > 20 and 0.85 or members > 10 and 0.92 or 1
end

-- Fait fn() comme dans un groupe de count joueurs (dessins des options) : taille des cases et des familiers, place du
-- nom et des icônes, disposition de raid au-delà de 5 (Z.WithRaidLayout). La situation d'avant est rendue ensuite,
-- même si fn échoue.
function Z.WithMembers(count, fn)
	local kept, ranges = drawnMembers, Z.SwapPlacementRanges(nil)
	drawnMembers = count
	local ok, err = pcall(Z.WithRaidLayout, count > 5, fn)
	drawnMembers = kept
	Z.SwapPlacementRanges(ranges)
	if not ok then error(err, 0) end
end

-- La réduction suit la forme (Z.shapes, Themes.lua, « shrink ») : "WIDTH" (Barre, Bandeau) seulement en largeur,
-- car la hauteur porte la ligne du texte et les rangées d'icônes ; "BOTH" (Tuile) les deux, proportions gardées ;
-- sans « shrink » (Carré, déjà la plus petite), rien. Jamais sous les tailles minimales de la forme (Z.MinLimit), ni
-- au point de faire passer les icônes sous 16 pixels (Z.ReadableFloor : à l'écran avec screenPx), ou sous leur taille dans la case entière si elle
-- est plus petite, ni d'écraser le nom (Z.ReadableShrink, Themes.lua).
function Z.CellSize(members)
	local factor, width, height = ShrinkFactor(members), db.width, db.height
	local how = factor < 1 and Z:Shape().shrink
	if not how then return width, height end
	local k = math.max(factor, Z.MinLimit("width") / width)
	if how == "BOTH" then
		k = Z.ReadableShrink(math.max(k, Z.MinLimit("height") / height), how, width, height)
		return math.floor(width * k + 0.5), math.floor(height * k + 0.5)
	end
	k = Z.ReadableShrink(k, how, width, height)
	return math.floor(width * k + 0.5), height
end

-- Case d'un familier (C26) : une part de celle d'un joueur (réglage petSize, 60 % au départ), en face de son maître.
-- Formes étroites, lot F : jamais sous le minimum de la forme à sa hauteur (Z.MinLimit), comme celle d'un joueur : le
-- nom garde 8 lettres et les icônes 16 pixels. Jamais plus grande que celle d'un joueur. Barre et Tuile basses ont un
-- minimum plus large que la case (138 pixels sur une ligne) : le familier gagne alors en hauteur, jusqu'au palier où sa
-- largeur tient (Barre de 122 x 50 à 40 % : 98 x 42, deux rangées au bout).
function Z.PetSize()
	local width, height = Z.CellSize()
	local k = db.petSize / 100
	local step = Z.limits.height[3] or 1
	local h = math.min(height, math.max(Z.MinLimit("height"), math.floor(height * k + 0.5)))
	local least = Z.MinLimit("width", nil, h)
	while h < height and least > width do
		h = math.min(height, h + step)
		least = Z.MinLimit("width", nil, h)
	end
	return math.min(width, math.max(least, math.floor(width * k + 0.5))), h
end
-- Écart entre les joueurs et la colonne de leurs familiers : un vrai espace, plus large qu'entre deux cases
function Z.PetGap() return db.spacing + 8 end
-- Familiers sous le groupe (C84, décision de l'auteur, 14/12/2026) : en groupe de cinq, en colonnes, avec les icônes
-- hors de la case, ils ne sont plus collés à droite de leur maître (derrière ses icônes, loin des cases) mais rangés
-- dans le cadre « Familiers », sous la colonne du groupe. En raid, les icônes restent dans la case (Z.IconsOutside).
-- « En raid seulement » : pas de groupe de cinq à l'écran, ce cadre garde ses réglages de raid (prêt même en combat).
function Z.PetsBelow()
	if db.raidOnly and not Z.previewActive then return false end
	return db.pets ~= "OFF" and not db.horizontal and Z.IconsOutside()
end
-- Écart entre un joueur et son familier collé à sa droite : après les icônes hors de la case du joueur (Z.SideRoom)
function Z.PetOffset() return Z.PetGap() + (db.horizontal and 0 or Z.SideRoom()) end
-- Place gardée aux familiers collés à leur maître (groupe de cinq) : à droite de chaque joueur, ou dessous quand les
-- groupes sont en lignes (C76 : à droite, elle écartait tous les joueurs). Rend la largeur, puis la hauteur.
function Z.PetRoom()
	if db.pets == "OFF" or Z.PetsBelow() then return 0, 0 end -- (sous le groupe : le cadre « Familiers » a sa place)
	local width, height = Z.PetSize()
	if db.horizontal then return 0, Z.PetGap() + height end
	return Z.PetOffset() + width + Z.SideRoom(width, height), 0
end
-- Pose un familier contre son maître, après un vrai espace (aussi dans CONFIG_SNIPPET, pour une case créée en combat)
function Z.PlacePet(pet, owner)
	pet:ClearAllPoints()
	if db.horizontal then pet:SetPoint("TOP", owner, "BOTTOM", 0, -Z.PetGap())
	else pet:SetPoint("LEFT", owner, "RIGHT", Z.PetOffset(), 0) end
end

-- Taille des icônes de la case (rôle, marqueur, grande icône...) : 30 % de sa hauteur, 10 pixels au moins.
-- Les rangées de mes soins et des affaiblissements ont leur propre taille, selon la forme (Z.AuraRows).
function Z.IconSize()
	local _, height = Z.CellSize()
	return math.max(10, math.floor(height * 0.30 + 0.5))
end

----------------------------------------------------------------------------------------------------
-- Mises à jour d'une case. « b » est la case, b.unit son joueur ("raid7", "party2", "player"...)
----------------------------------------------------------------------------------------------------
-- Couleur de classe, naturelle ou vive selon le réglage (Z.ClassColor, Themes.lua)
-- Sur les cases cible et focalisation (extra), un personnage non joueur prend la couleur de son camp.
local ENEMY_COLOR, FRIEND_COLOR = { 0.85, 0.20, 0.18 }, { 0.30, 0.75, 0.35 }
Z.ENEMY_COLOR = ENEMY_COLOR -- (bande « Lancement du sort » des options : la même couleur sur une fausse case ennemie)

-- Maître d'un familier (C26) : pet -> player, partypet2 -> party2, raidpet7 -> raid7
local function OwnerUnit(unit)
	if unit == "pet" then return "player" end
	return (unit:gsub("pet", "", 1))
end
Z.OwnerUnit = OwnerUnit

-- Un familier prend la couleur de la classe de son maître (la sienne serait celle de la créature : un diablotin
-- compterait comme mage), pâlie pour ne jamais passer pour un joueur
local PET_PALE = 0.35
function Z.PetColor(class)
	local r, g, bl = Z.ClassColor(class)
	return r + (1 - r) * PET_PALE, g + (1 - g) * PET_PALE, bl + (1 - bl) * PET_PALE
end
local function ClassColor(unit, extra, pet)
	if pet then return Z.PetColor((select(2, UnitClass(OwnerUnit(unit))))) end
	if extra then
		local player = UnitIsPlayer(unit)
		if not issecret(player) and not player then
			local enemy = UnitCanAttack("player", unit)
			local color = (not issecret(enemy) and enemy) and ENEMY_COLOR or FRIEND_COLOR
			return color[1], color[2], color[3]
		end
	end
	local _, class = UnitClass(unit)
	return Z.ClassColor(class)
end

-- Petits chiffres (bouclier : absorbText, soins en route : incomingText) : montant secret, écrit par le jeu.
-- Pour ne pas afficher « +0 » sans rien comparer, le texte est rangé dans un cadre qui le coupe, accroché au
-- remplissage d'une barre de 0 à 1 : le moindre montant la remplit, zéro la laisse vide et le texte disparaît.
local function SetSmallText(switch, text, amount)
	if amount == nil then return end
	switch:SetValue(amount)
	text:SetFormattedText("+%s", AbbreviateNumbers(amount))
end

local function UpdateAbsorbText(b, absorbs)
	local total = healCalculator.GetTotalDamageAbsorbs and healCalculator:GetTotalDamageAbsorbs() or absorbs
	SetSmallText(b.absorbSwitch, b.absorbText, total)
end

-- Éclat à l'arrivée de mon soin (healLanding) : la barre de l'éclat garde mon soin en route, figée le temps de
-- l'éclat (PlayLanding), pour qu'il reste visible pendant que le soin passe dans la vie.
local landingFrozen = false

-- Soins en route, bouclier, et absorption de soins : montants calculés par le jeu, lisibles en combat.
-- Les soins en route : tous, le mien, ceux des autres, et « ça dépasse la vie qui manque » (booléen secret).
local function UpdateIncoming(b, max)
	local all, mine, others, over = healCalculator:GetIncomingHeals()
	b.incoming:SetMinMaxValues(0, max)
	-- (un « a and b or c » testerait la valeur, secrète en combat : deux appels distincts)
	if db.incomingSplit == "ALL" then b.incoming:SetValue(all, smoothing) else b.incoming:SetValue(mine, smoothing) end
	if b.incomingOthers:IsShown() then
		b.incomingOthers:SetMinMaxValues(0, max)
		b.incomingOthers:SetValue(others, smoothing)
	end
	-- Chiffre : ce que montrent les segments (le mien seul, ou tous)
	if b.incomingSwitch:IsShown() then
		if db.incomingSplit == "MINE" then
			SetSmallText(b.incomingSwitch, b.incomingText, mine)
		else
			SetSmallText(b.incomingSwitch, b.incomingText, all)
		end
	end
	if b.landing:IsShown() and not landingFrozen then
		b.landing:SetMinMaxValues(0, max)
		b.landing:SetValue(mine)
	end
	-- Gaspillage : aucun test sur la valeur, le booléen du jeu est branché sur l'opacité de la teinte
	if b.overheal:IsShown() then
		if over ~= nil then b.overheal:SetAlphaFromBoolean(over, 1, 0) else b.overheal:SetAlpha(0) end
		if b.overhealMore:IsShown() then
			if overCalculator.ResetPredictedValues then overCalculator:ResetPredictedValues() end
			UnitGetDetailedHealPrediction(b.unit, "player", overCalculator)
			local overMore = select(4, overCalculator:GetIncomingHeals())
			-- (le cuivre de la part perdue aussi : lostCalculator n'existe jamais sans overCalculator)
			if overMore ~= nil then
				b.overhealMore:SetAlphaFromBoolean(overMore, 1, 0)
				for _, more in ipairs(b.lostMores) do more:SetAlphaFromBoolean(overMore, 1, 0) end
			else
				b.overhealMore:SetAlpha(0)
				for _, more in ipairs(b.lostMores) do more:SetAlpha(0) end
			end
		end
		-- Part perdue : tous les soins en route, bornés à la vie max, depuis le bord droit (rognés à la vie)
		if b.lost:IsShown() then
			if lostCalculator.ResetPredictedValues then lostCalculator:ResetPredictedValues() end
			UnitGetDetailedHealPrediction(b.unit, "player", lostCalculator)
			local lost = (lostCalculator:GetIncomingHeals())
			for _, bar in ipairs(b.lostBars) do
				bar:SetMinMaxValues(0, max)
				bar:SetValue(lost, smoothing)
			end
		end
	end
end

-- Mes soins sur la durée (Hots.lua) : montants connus de Lyorune, lisibles ; seule la vie max est secrète.
-- Éclairci quand l'un d'eux vit ses 3 dernières secondes (à relancer). Ensuite, à part, le soin qui attend que le
-- joueur soit touché (Prière de guérison, hotPending).
local HOT_ENDING_ALPHA = 0.45
Z.HOT_ENDING_ALPHA = HOT_ENDING_ALPHA -- (aussi pour le mode test)
local function UpdateHots(b, max)
	if not b.hot:IsShown() then return end
	local left, soon, ending, waiting = Z.HotAmounts(b.unit)
	-- aucun de mes soins sur ce joueur, barres déjà vides : rien à reposer (presque toutes les cases, à chaque vie)
	local empty = left == 0 and waiting == 0
	if empty and b.hotsEmpty then return end
	b.hotsEmpty = empty
	if b.pending:IsShown() then
		b.pending:SetMinMaxValues(0, max)
		b.pending:SetValue(waiting, smoothing)
	end
	local alpha = ending and HOT_ENDING_ALPHA or 1
	b.hot:SetAlpha(alpha)
	b.hotNext:SetAlpha(alpha)
	b.hot:SetMinMaxValues(0, max)
	b.hot:SetValue(left, smoothing)
	-- la part perdue de mes soins sur la durée (alerte de gaspillage), à gauche de celle des soins en route
	if b.lost:IsShown() then
		for _, bar in ipairs(b.lostHots) do
			bar:SetMinMaxValues(0, max)
			bar:SetValue(left, smoothing)
		end
	end
	b.hotNext:SetMinMaxValues(0, max)
	b.hotNext:SetValue(soon, smoothing)
end

-- max : la vie max déjà lue par UpdateHealth (une seule lecture par changement de vie)
local function Predict(b, max)
	local unit = b.unit
	UpdateHots(b, max)
	if not (db.showIncoming or db.showAbsorb or db.showHealAbsorb) then return end
	if healCalculator.ResetPredictedValues then healCalculator:ResetPredictedValues() end -- rien de la case précédente
	UnitGetDetailedHealPrediction(unit, "player", healCalculator)
	if db.showIncoming then UpdateIncoming(b, max) end
	b.absorb:SetMinMaxValues(0, max)
	local absorbs, clamped = healCalculator:GetDamageAbsorbs()
	b.absorb:SetValue(absorbs, smoothing)
	-- Bouclier plus grand que la vie manquante : le jeu le dit par un booléen (secret), branché sur l'opacité
	if b.overAbsorb:IsShown() and clamped ~= nil then b.overAbsorb:SetAlphaFromBoolean(clamped, 1, 0) end
	if b.absorbSwitch:IsShown() then UpdateAbsorbText(b, absorbs) end
	if healCalculator.GetHealAbsorbs then
		b.healAbsorb:SetMinMaxValues(0, max)
		b.healAbsorb:SetValue((healCalculator:GetHealAbsorbs()), smoothing)
	end
end
local function UpdatePrediction(b) Predict(b, UnitHealthMax(b.unit)) end

local UpdateCenter

-- Identifiant du joueur d'une unité, ou nil (secret, ou fonction absente)
local function Guid(unit)
	local ok, guid = pcall(UnitGUID, unit)
	if ok and guid and not issecret(guid) then return guid end
end

-- Un joueur se relève (UpdateState) : la coche verte, 3 secondes, s'il est bien celui qui était mort sur la case
local function MarkArrived(b, guid)
	if not (db.centerTimers and guid and guid == Guid(b.unit)) then return end
	local untilTime = GetTime() + 3
	b.arrivedUntil, b.arrivedGuid = untilTime, guid
	C_Timer.After(3.05, function()
		if b.arrivedUntil == untilTime and b.unit and b:IsVisible() then UpdateCenter(b) end
	end)
	UpdateCenter(b)
end

-- Connecté ? Seul un joueur a une connexion : un familier, même en cible ou en focalisation, est dit « hors ligne »
-- par le jeu (C54), il compte donc toujours comme connecté (mort ou absent, le jeu le dit à part). Réponse secrète :
-- connecté.
local function IsConnected(unit)
	if unit:find("pet", 1, true) then return true end -- pet, partypet1, raidpet3
	local player = UnitIsPlayer(unit)
	if issecret(player) or not player then return true end
	local connected = UnitIsConnected(unit)
	if issecret(connected) then return true end
	return connected
end

-- Mort, fantôme, hors ligne : la case devient grise et affiche l'état
local function UpdateState(b)
	local unit = b.unit
	local connected = IsConnected(unit)
	local dead = UnitIsDeadOrGhost(unit)
	local secretDead = issecret(dead)
	if secretDead then dead = false end
	local revived
	if b.dead and not dead then
		Z.ClearResFor(unit) -- relevé : le nom du soigneur ne sert plus
		-- (une réponse secrète n'est pas un relevé : pas de coche, l'identifiant du mort est gardé)
		if not secretDead then revived, b.deadGuid = b.deadGuid, nil end
	elseif dead and not b.dead and not b.extra and Z.ForgetBuffs then
		Z.ForgetBuffs(unit) -- ses buffs sont partis
	end
	-- mort : son identifiant est relu (la case peut passer d'un mort à un autre, ou l'avoir eu secret)
	if dead then b.deadGuid = Guid(unit) or b.deadGuid elseif not secretDead then b.deadGuid = nil end
	b.dead = dead
	if revived then MarkArrived(b, revived) end

	local status, rezzer
	if not connected then
		status = L["Déco"]
	elseif dead then
		local ghost = UnitIsGhost(unit)
		status = (not issecret(ghost) and ghost) and L["Fantôme"] or L["Mort"]
		rezzer = Z.ResBy(unit) -- qui relève qui (Comm.lua) : le nom du soigneur remplace « Mort »
		if rezzer then status = rezzer end
	end
	-- mort, relevé, déconnecté : le panneau des buffs se relit (un buff à une personne change de porteur)
	local changed = status ~= b.status
	b.status = status
	if changed and b.lowManaShown then -- mana basse : jamais sur un mort ni un déconnecté (C95)
		b.lowMana:SetAlpha(status and 0 or UnitPowerPercent(unit, MANA, false, lowManaCurve).a)
	end
	if changed and Z.QueueBuffPanel then
		Z:QueueBuffPanel()
		if Z.QueueAuras then Z.QueueAuras(b) end -- relevé, reconnecté : ses buffs aussi (C67)
	end

	local charmed = Z.ReadCharm(b) -- (Charm.lua ; après b.status : jamais un mort ni un déconnecté)
	Z.PaintCharm(b, charmed)
	if status then
		b.hp:SetStatusBarColor(0.25, 0.25, 0.28)
		b.name:SetTextColor(0.65, 0.65, 0.68)
		b.text:SetText(status)
		if rezzer then b.text:SetTextColor(0.45, 1, 0.55) else b.text:SetTextColor(0.95, 0.35, 0.35) end
		b.text:SetAlpha(1)
		b.low.fill:SetAlpha(0)
		Z.HideRescue(b) -- mort ou déconnecté : plus de sauvetage (UpdateLow n'est plus appelé)
	else
		b.text:SetTextColor(1, 1, 1)
		local r, g, bl = ClassColor(unit, b.extra, b.isPet)
		if db.color == "CLASS" then
			b.hp:SetStatusBarColor(r, g, bl)
			if db.showIncoming then
				Z.SetIncomingColor(b, Z.IncomingColor(r, g, bl))
			end
			b.name:SetTextColor(1, 1, 1)
		else
			b.name:SetTextColor(r, g, bl)
		end
		if charmed then b.hp:SetStatusBarColor(Z.CHARM_COLOR[1], Z.CHARM_COLOR[2], Z.CHARM_COLOR[3]) end
	end
end

-- Vie basse (C32, puis retour en jeu du 07/12) : la vie restante passe au rouge sous le seuil, en combat seulement,
-- jamais de battement. Plus de liseré : la bordure rouge est celle de la menace, et on ne les confond plus. Son
-- opacité vient d'une courbe du jeu (rien n'est comparé). Recalculée à chaque changement de vie, au passage de la
-- portée (2 fois par seconde) et en entrant ou en sortant de combat : elle ne reste jamais bloquée.
local fighting = InCombatLockdown() and true or false
-- Jamais sur un familier : sa vie basse n'aide pas le soigneur, et mort en combat (état parfois secret), il
-- restait en rouge.
-- Sauvetage prêt (Rescue.lua, 1.75.0) : la même opacité pour l'icône de mon sort d'urgence, montrée seulement s'il
-- est prêt ; jamais sur un mort, un déconnecté, un familier ni un joueur passé à l'ennemi (Contrôle mental). Elle
-- marche même sans la barre rouge (réglage « lowHealth » coupé).
-- known : max est la vie max déjà lue par UpdateHealth ; sinon elle est lue ici
local function UpdateLow(b, max, known)
	local rescue = db.rescue
	if not rescue and b.rescueIcon then Z.HideRescue(b) end
	if not (db.lowHealth or rescue) then return end
	-- (hors combat, sort en recharge : icône cachée sans rien demander au jeu, ni la vie si la barre rouge est coupée)
	local blocked = b.status or b.isPet or b.charmed or not fighting -- (allié contrôlé : sa case reste violette)
	local show = rescue and not blocked and Z.RescueReady()
	local alpha = 0
	if not blocked and (db.lowHealth or show) then
		if not known then max = UnitHealthMax(b.unit) end
		-- vie maximale lisible à 0 (joueur que le jeu ne connaît pas encore, en chargement) : jamais de rouge
		if issecret(max) or (tonumber(max) or 0) > 0 then
			alpha = UnitHealthPercent(b.unit, true, lowHealthCurve).a -- visible sous le seuil seulement
		end
	end
	if db.lowHealth then b.low.fill:SetAlpha(alpha) end
	if not rescue then return end
	if show then -- (en dernier : le joueur passé à l'ennemi ; secret, montré)
		local foe = UnitCanAttack("player", b.unit)
		show = issecret(foe) or not foe
	end
	if not show then
		Z.HideRescue(b)
		return
	end
	local icon = Z.RescueIcon(b)
	icon:SetAlpha(alpha)
	icon:Show()
	if b.rescueVeil then -- joueur bloqué : l'icône grise du jeu, par-dessus (Containers.lua) ; alpha peut être secret
		local fits, others = Z.RescueLockFits(b)
		if fits then b.rescueVeil:SetAlpha(alpha) else b.rescueVeil:SetAlpha(0) end
		if b.rescueVeilOther then
			if others then b.rescueVeilOther:SetAlpha(alpha) else b.rescueVeilOther:SetAlpha(0) end
		end
	end
end

local function UpdateHealth(b)
	local unit = b.unit
	local dead = UnitIsDeadOrGhost(unit)
	if issecret(dead) then dead = false end
	if dead ~= b.dead then UpdateState(b) end

	local hp, max = b.hp, UnitHealthMax(unit)
	hp:SetMinMaxValues(0, max)
	local current = UnitHealth(unit)
	hp:SetValue(current, smoothing)
	local healthy = 1 -- opacité de bonne santé (réglage healthyFade)

	if not b.status then
		if db.color == "HEALTH" then
			if not b.charmed then hp:SetStatusBarColor(UnitHealthPercent(unit, true, healthCurve):GetRGB()) end -- (Charm.lua)
			if db.showIncoming then
				b.incoming:SetStatusBarColor(UnitHealthPercent(unit, true, incomingCurve):GetRGBA())
				if b.incomingOthers:IsShown() then b.incomingOthers:SetStatusBarColor(UnitHealthPercent(unit, true, othersCurve):GetRGBA()) end
			end
		end
		UpdateLow(b, max, true)
		local fade = db.healthyFade and not b.hovered and not b.charmed
		-- estompage de bonne santé : la courbe lue une fois, pour le chiffre et pour la case
		if fade then healthy = UnitHealthPercent(unit, true, healthyCurve).a end
		local mode = Z.TextMode(b) -- « Vie et total » sans sa place sur la case : le pourcentage (point H)
		if b.isPet then
			b.text:SetText("") -- familier : case étroite, le chiffre de vie cachait son nom (C35) ; « Mort » reste
		elseif mode == "DEFICIT" then
			b.text:SetFormattedText("-%s", AbbreviateNumbers(UnitHealthMissing(unit)))
			-- invisible à 100 % ; estompé au-dessus du seuil de bonne santé (une seule courbe pour les deux)
			b.text:SetAlpha(UnitHealthPercent(unit, true, fade and healthyDeficitCurve or hideWhenFullCurve).a)
		elseif mode == "PERCENT" and CurveConstants and CurveConstants.ScaleTo100 then
			b.text:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
			b.text:SetAlpha(healthy)
		elseif mode == "CURRENT" and (issecret(max) or max > 0) then
			-- vie et total : deux nombres écrits par le jeu, sans calcul ni comparaison (secrets en combat) ;
			-- rien tant que le jeu ne connaît pas la vie (joueur en chargement, « 0 / 0 »)
			b.text:SetFormattedText("%s" .. Z.TotalSep(b) .. "%s", AbbreviateNumbers(current), AbbreviateNumbers(max))
			b.text:SetAlpha(healthy)
		else
			b.text:SetText("")
		end
	end
	-- case Cible ou Focalisation qui écrit sur qui son joueur incante (Targeted.lua) : le texte de vie attend
	if b.castWhoOn and not b.status then b.text:SetAlpha(0) end
	Z.SetHealthyAlpha(b, healthy)
	Predict(b, max)
end

-- La case change d'état sans changement de vie (Charm.lua) : couleurs, puis vie basse et couleur selon la vie
function Z.RepaintState(b)
	UpdateState(b)
	UpdateHealth(b)
end
-- L'état seul ; la vie aussi si le joueur vient d'être contrôlé ou libéré (couleur selon la vie, vie basse, estompage)
function Z.StateChanged(b)
	local was = b.charmed
	UpdateState(b)
	if b.charmed ~= was then UpdateHealth(b) end
end

-- Hauteur réelle de la barre de mana : 8 pixels au moins quand le pourcentage ou le coût de mon sort y est écrit, pour
-- qu'il se lise.
-- Elle prend sa place dans la case : la barre de vie en garde toujours au moins MIN_HEALTH pixels.
local PERCENT_HEIGHT, MIN_HEALTH = 8, 10
Z.PERCENT_HEIGHT = PERCENT_HEIGHT -- (le coût de mon sort, de la même taille, Mana.lua)
-- cellHeight : hauteur de case essayée par le calcul de la réduction (Z.ReadableShrink), sinon celle des cases ;
-- setting : une autre hauteur réglée que celle des cases (plus petite case d'une autre forme, Z.StripLeast)
function Z.PowerHeight(cellHeight, setting)
	local db = Z.db -- (lue aussi avant la création des cases : le minimum des formes)
	setting = setting or db.powerHeight
	local written = db.manaPercent or (Z.CostInDigits and Z.CostInDigits())
	local height = written and math.max(setting, PERCENT_HEIGHT) or setting
	if not cellHeight then cellHeight = select(2, Z.CellSize()) end
	return math.max(2, math.min(height, cellHeight - MIN_HEALTH))
end

-- Bas de la barre de vie dans la case : la marge du thème, plus la barre de mana si elle est montrée (power). Lu par
-- la case, ses buffs uniques (Containers.lua) et l'éditeur de placement.
function Z.HealthFoot(inset, power)
	return inset + (power and Z.PowerHeight() + 1 or 0)
end

local function UpdatePower(b)
	-- Icône de mana basse d'un soigneur : opacité donnée par la courbe du jeu, même quand la mana est secrète
	-- (mort, fantôme ou déconnecté : sa mana à 0 ne veut pas dire qu'il doit boire, C95)
	if b.lowManaShown then b.lowMana:SetAlpha(b.status and 0 or UnitPowerPercent(b.unit, MANA, false, lowManaCurve).a) end
	if not b.powerShown then return end
	local powerType = b.powerType or MANA -- la ressource du joueur : mana, rage, énergie...
	b.power:SetMinMaxValues(0, UnitPowerMax(b.unit, powerType))
	b.power:SetValue(UnitPower(b.unit, powerType))
	-- Le pourcentage est calculé par le jeu : il reste lisible en combat, même quand la mana est secrète
	if db.manaPercent and UnitPowerPercent and CurveConstants and CurveConstants.ScaleTo100 then
		b.powerText:SetFormattedText("%.0f%%", UnitPowerPercent(b.unit, powerType, false, CurveConstants.ScaleTo100))
		b.powerText:Show()
	else
		b.powerText:Hide()
	end
end

-- En raid, la colonne des familiers ne les met pas en face de leur maître : son nom remplace celui du familier
-- (C26), qui reste dans l'infobulle
local function UpdateName(b)
	local unit = b.unit
	if b.isPet and not b.owner then unit = OwnerUnit(unit) end -- (colonne du raid : seuls familiers sans maître collé)
	b.name:SetText(UnitName(unit))
end

-- Distance, en trois paliers, sans la position des joueurs (cachée par le jeu en donjon et en raid) :
--   à portée de soin (UnitInRange, environ 40 m) : case normale ;
--   proche mais hors de portée (le jeu voit encore le joueur, environ 100 m) : case estompée ;
--   loin (le jeu ne le voit plus) : case encore plus estompée, empreintes au centre (réglage « farHint »).
-- Si le jeu rend une réponse secrète, Lyorune s'en tient à l'estompage simple.

-- (la réponse sert aussi à relire ses buffs quand il revient, C67 : demandée même sans « farHint »)
local function IsFar(unit)
	if not UnitIsVisible then return false end
	local visible = UnitIsVisible(unit)
	if issecret(visible) or not IsConnected(unit) then return false end
	return not visible
end

local function SetFar(b, far)
	if b.away ~= far then
		-- de retour près de moi : ce que le jeu savait de ses buffs a pu dater (C67)
		if b.away and not far and Z.QueueAuras then Z.QueueAuras(b) end
		b.away = far
	end
	far = far and db.farHint and true or false
	if b.far == far then return end
	b.far = far
	UpdateCenter(b)
end

-- Hors de mon combat, un coéquipier sort du sien : ses buffs, cachés jusque-là, se lisent enfin (C67) ; il y entre :
-- le panneau cesse de le proposer. b.buffFighting : il était en combat à la dernière lecture (Auras.lua). Vu par
-- UNIT_FLAGS ; le passage de la portée (2 fois par seconde) rattrape une sortie que le jeu n'a pas annoncée.
local function CheckFighting(b)
	if InCombatLockdown() or b.extra or b.isPet or not Z.BuffFighting then return end
	local now = Z.BuffFighting(b.unit) and true or nil
	if now == b.buffFighting then return end
	b.buffFighting = now
	Z.QueueAuras(b)
	Z:QueueBuffPanel()
end

-- Le joueur d'un autre soigneur (réglage assignFade, UpdateAssign) : toute la case un peu plus estompée, la
-- portée garde ses paliers par-dessus (b.assignDim vaut 1 ou ASSIGN_DIM)
local ASSIGN_DIM = 0.6
Z.ASSIGN_DIM = ASSIGN_DIM -- le mode test estompe de la même façon

-- Portée d'un familier (C26) : le jeu ne répond pas pour lui avec UnitInRange (toujours « loin »). La portée du
-- sort de mon clic gauche d'abord, sinon celle de son maître (un familier reste près de lui). Même sort pour les
-- cases Cible et focalisation hors du groupe. Le sort est relu toutes les 5 secondes au plus (sort appris)
-- et dès que mes raccourcis changent.
local IsEnemyCell, UpdateRange
do -- (un bloc : Lua limite un fichier à 200 variables locales)
local petSpell, petSpellAt, enemySpell, enemySpellAt = nil, -10, nil, -10
local function PetSpell()
	local now = GetTime()
	if now - petSpellAt > 5 then
		petSpellAt = now
		local value = Z.GetClicks and Z:GetClicks()["1"]
		petSpell = type(value) == "string" and value ~= "" and value:sub(1, 1) ~= "@"
			and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(value) and value or nil
	end
	return petSpell
end
-- Le sort qui mesure la portée d'un ennemi (Clicks.lua), relu au même rythme, seulement si une case en montre un
local function EnemySpell()
	local now = GetTime()
	if now - enemySpellAt > 5 then
		enemySpellAt = now
		enemySpell = Z.EnemyRangeSpell and Z:EnemyRangeSpell()
	end
	return enemySpell
end
function Z.ForgetRangeSpells() petSpellAt, enemySpellAt = -10, -10 end -- mes raccourcis ont changé (Z:ApplyClicks)

-- La case Cible ou Focalisation (et leurs cibles) montre-t-elle quelqu'un que je peux attaquer ?
function IsEnemyCell(b)
	if not b.extra or not b.unit then return false end
	local enemy = UnitCanAttack("player", b.unit)
	return not issecret(enemy) and enemy and true or false
end

-- La portée du sort « spell » sur ce joueur : la réponse du jeu (peut-être secrète), true ; rien s'il ne répond pas
local function AskRange(spell, unit)
	if not (spell and C_Spell.IsSpellInRange) then return end
	local ok, inRange = pcall(C_Spell.IsSpellInRange, spell, unit)
	if ok and (issecret(inRange) or inRange ~= nil) then return inRange, true end
end

-- Portée du sort de mon clic gauche ; sans réponse du jeu (sort inconnu, ennemi), rien, sauf pour un familier :
-- celle de son maître. Sert aussi aux cases Cible et focalisation hors du groupe (UpdateRange).
local function SpellRange(b)
	local inRange, checked = AskRange(PetSpell(), b.unit)
	if checked then return inRange, true end
	if not b.isPet then return end
	if b.unit == "pet" then return true, true end -- le mien, sans réponse : près de moi
	return UnitInRange(OwnerUnit(b.unit))
end

-- Case Cible ou Focalisation (et leurs cibles) : un personnage que UnitInRange ne sait pas mesurer (hors de mon groupe, ou
-- familier). Pour lui, le jeu garde secrètes la portée et « portée vérifiée » : la seconde ne peut pas servir de test.
-- Groupe secret : traité comme un joueur du groupe.
local function IsOutsider(b)
	if not (b.extra and UnitPlayerOrPetInParty and UnitPlayerOrPetInRaid) then return false end
	local party, raid, player = UnitPlayerOrPetInParty(b.unit), UnitPlayerOrPetInRaid(b.unit), UnitIsPlayer(b.unit)
	if issecret(party) or issecret(raid) or issecret(player) then return false end
	return not ((party or raid) and player)
end

function UpdateRange(b)
	local k = b.assignDim or 1
	if b.owner then k = k * db.frameAlpha / 100 end -- familier collé : sa propre portée, pas celle de son maître
	if Z.IsMe(b.unit) then SetFar(b, false) return b:SetAlpha(1) end -- je suis toujours à portée de moi-même
	local far = IsFar(b.unit)
	SetFar(b, far)
	if far and db.farHint then
		return b:SetAlpha(math.max(0.1, rangeAlpha * 0.5) * k)
	end
	local inRange, checked
	-- un ennemi : la portée du sort que mes raccourcis lui lancent (1.78.0) ; sans sort ou sans réponse, case normale.
	-- Jamais UnitInRange : hors du groupe, sa réponse est « non », peut-être secrète, et la case resterait estompée
	local enemy = IsEnemyCell(b)
	if enemy then inRange, checked = AskRange(EnemySpell(), b.unit)
	elseif not b.isPet and not IsOutsider(b) then inRange, checked = UnitInRange(b.unit) end
	-- Familier, ou case Cible ou focalisation hors du groupe (PNJ d'escorte, joueur inconnu) : le jeu ne donne pas
	-- sa portée, celle du sort de mon clic gauche la remplace (étape 44) ; sans réponse, case normale
	if b.isPet or (b.extra and not enemy and not issecret(checked) and not checked) then
		local spellIn, spellChecked = SpellRange(b)
		-- C61 : la portée du maître d'un familier est secrète en donjon (seconde réponse comprise) ; jamais testée
		if issecret(spellChecked) or spellChecked then inRange, checked = spellIn, true end
	end
	if issecret(inRange) then
		b:SetAlphaFromBoolean(inRange, k, rangeAlpha * k)
	elseif checked and not inRange then
		b:SetAlpha(rangeAlpha * k)
	else
		b:SetAlpha(k)
	end
end
end

-- Répartition entre soigneurs (Assign.lua) : trait doré au bord gauche de mes joueurs ; les autres un peu
-- estompés (réglage assignFade). Réponse secrète (nom, groupe) : la case garde son état.
local function UpdateAssign(b)
	local mine, active = Z.AssignState(b.unit)
	if mine == nil then return end
	b.assign:SetShown((db.assignMark and active and mine) or false)
	local dim = (db.assignFade and active and not mine) and ASSIGN_DIM or 1
	if dim ~= (b.assignDim or 1) then
		b.assignDim = dim
		UpdateRange(b)
	end
end

-- Menace : bordure rouge quand ce joueur a l'attention d'un monstre, et barre fine en haut de la vie
-- (jaune : il va prendre le monstre, orange : il l'a mais va le perdre, rouge : il l'a solidement)
local THREAT_COLORS = { { 1, 0.85, 0.25 }, { 1, 0.50, 0.10 }, { 1, 0.12, 0.12 } }
-- Dessin de la menace d'une case (situation 0 à 3 du jeu, nil : aucune) ; le mode test le prête à ses fausses cases
local function PaintThreat(b, situation)
	local show = db.threatShow
	local bar, border = show == "BAR" or show == "BOTH", show == "BORDER" or show == "BOTH"
	if not (bar or border) then situation = nil end
	b.threat:SetShown(border and situation and situation >= 2 or false)
	local color = bar and situation and THREAT_COLORS[situation]
	if color then b.threatBar:SetColorTexture(color[1], color[2], color[3], 0.95) end
	b.threatBar:SetShown(color and true or false)
	-- Halo fixe de la même couleur, sans clignotement (photosensibilité) : dégradé qui s'efface en s'éloignant du trait
	local glow = color and (tonumber(db.threatGlow) or 0) / 100 * 0.7 or 0
	if glow > 0 then
		local clear, lit = b.threatGlowClear, b.threatGlowLit -- deux couleurs par case, réutilisées
		clear:SetRGBA(color[1], color[2], color[3], 0)
		lit:SetRGBA(color[1], color[2], color[3], glow)
		b.threatGlowDown:SetGradient("VERTICAL", clear, lit)
		b.threatGlowUp:SetGradient("VERTICAL", lit, clear)
	end
	b.threatGlowDown:SetShown(glow > 0)
	b.threatGlowUp:SetShown(glow > 0 and b.threatGlowUpRoom)
end
Z.PaintThreat = PaintThreat

local function UpdateThreat(b)
	local show = db.threatShow
	local situation = (show == "BAR" or show == "BORDER" or show == "BOTH") and UnitThreatSituation(b.unit)
	if issecret(situation) then situation = nil end
	PaintThreat(b, situation or nil)
end

-- Place la barre de vie selon le thème, et la barre de mana si elle est affichée
local function LayoutBars(b)
	local inset = UI.Inset(Z:Theme().borderSize, db.corners == "ROUND")
	b.hp:ClearAllPoints()
	b.hp:SetPoint("TOPLEFT", inset, -inset)
	b.hp:SetPoint("BOTTOMRIGHT", -inset, Z.HealthFoot(inset, b.powerShown))
end

-- La ressource montrée par le jeu pour ce joueur. Réponse secrète ou inconnue : celle déjà connue, sinon
-- celle de sa classe (Data.lua), sinon la mana. Relue à la sortie de combat.
function Z.PowerOf(b, unit)
	local powerType, token = UnitPowerType(unit)
	if issecret(powerType) or type(powerType) ~= "number" then
		local _, class = UnitClass(unit)
		local guess = Z.classPower[not issecret(class) and class or ""]
		if b.powerType then
			powerType, token = b.powerType, b.powerToken
		elseif guess then
			powerType, token = guess[1], guess[2]
		else
			powerType, token = MANA, "MANA"
		end
	end
	if issecret(token) or type(token) ~= "string" then token = nil end
	return powerType, token
end

-- Barre de ressource voulue. Tous : chaque joueur avec sa ressource ; Soigneurs : leur mana
function Z.PowerWanted(role, powerType)
	return db.manaBars == "ALL" or (db.manaBars == "HEALERS" and role == "HEALER" and powerType == MANA)
end

-- La barre de mana que ce joueur aura, sans attendre UpdateRole : mes buffs uniques s'y posent dès leur création
-- (C92). Le jeu crée leur bouton pendant le changement de joueur, quand la barre vient d'être retirée ; en champ de
-- bataille il le verrouille ensuite tout le match, et le bouton restait sur la barre de mana.
function Z.PowerWantedFor(b)
	if db.manaBars == "ALL" then return true end
	if db.manaBars ~= "HEALERS" or not b.unit then return false end
	local role = Z.UnitRole(b.unit)
	return role == "HEALER" and Z.PowerWanted(role, (Z.PowerOf(b, b.unit)))
end

-- Rôle : icône, et barre de ressource pour les soigneurs (ou tous) selon l'option. Appelé aussi quand la
-- ressource change (UNIT_DISPLAYPOWER : druide en forme d'ours ou de félin, véhicule).
local function UpdateRole(b)
	local unit = b.unit
	local role = Z.UnitRole(unit) -- le rôle du jeu, ou celui des talents du druide (C43, Roles.lua) ; nil si secret
	local had = b.role:IsShown()
	if db.showRole and role == "TANK" then
		b.role:SetAtlas("roleicon-tiny-tank")
		b.role:Show()
	elseif db.showRole and role == "HEALER" then
		b.role:SetAtlas("roleicon-tiny-healer")
		b.role:Show()
	elseif db.showRole and db.showDpsRole and role == "DAMAGER" then -- (C25, éteint au départ)
		b.role:SetAtlas("roleicon-tiny-dps")
		b.role:Show()
	else
		b.role:Hide()
	end
	if b.role:IsShown() ~= had then Z.PlaceLeader(b) end -- l'icône de rôle est apparue ou partie (défini plus bas)

	local powerType, token = Z.PowerOf(b, unit)
	local hasMana = powerType == MANA
	if powerType ~= b.powerType or token ~= b.powerToken then
		b.powerType, b.powerToken = powerType, token
		b.power:SetStatusBarColor(Z.PowerColor(powerType, token))
	end
	local wanted = Z.PowerWanted(role, powerType)
	if wanted ~= b.powerShown then
		b.powerShown = wanted
		b.power:SetShown(wanted)
		LayoutBars(b)
		Z.PlaceUniques(b) -- mes buffs uniques suivent la barre de mana (Containers.lua)
		-- leur repère gris aussi (posé sur le bouton du jeu, C92) : véhicule, sans changement d'aura
		if Z.QueueAuras then Z.QueueAuras(b) end
	end
	if Z.ShowManaCost then Z.ShowManaCost(b) end -- coût de mon sort : la case change de joueur ou de ressource (Mana.lua)
	-- Mana basse d'un soigneur (seulement si le jeu a UnitPowerPercent : jamais de comparaison de la mana)
	local drop = (hasMana and (tonumber(db.lowManaHealers) or 0) > 0 and role == "HEALER" and UnitPowerPercent ~= nil) or false
	if drop ~= b.lowManaShown then
		b.lowManaShown = drop
		b.lowMana:SetShown(drop)
	end
	-- Soigneur qui boit : sa boisson à côté de sa mana basse (conteneur du jeu, sinon lecture des auras)
	local drinks = (db.drinkHealers and role == "HEALER") or false
	if drinks ~= b.drinkShown then
		b.drinkShown = drinks
		if Z.ShowDrinkBox then Z.ShowDrinkBox(b) end
		if not drinks and b.drinkIcon then b.drinkIcon:Hide() end
		if drinks and not b.boxes and Z.QueueAuras then Z.QueueAuras(b) end
	end
	-- Perte de contrôle (Loss.lua, 1.72.0) : seulement sur les cases du groupe (joueurs et familiers), comme la maquette
	if Z.WatchLoss and unit and (unit == "player" or unit == "pet" or unit:find("^party") or unit:find("^raid")) then Z.WatchLoss(b, role == "HEALER") end
	-- Les événements de mana servent à la barre comme à l'icône
	local listen = wanted or drop
	if listen ~= b.powerListen then
		b.powerListen = listen
		if listen then
			b:RegisterUnitEvent("UNIT_POWER_UPDATE", unit)
			b:RegisterUnitEvent("UNIT_MAXPOWER", unit)
		else
			b:UnregisterEvent("UNIT_POWER_UPDATE")
			b:UnregisterEvent("UNIT_MAXPOWER")
		end
	end
	UpdatePower(b)
end

-- Marqueur de raid : sur Forever, le jeu rend toujours un numéro secret (C78, documentation de l'API) ; sans marqueur, il
-- ne rend rien. Jamais comparé ni calculé : donné tel quel au jeu, qui découpe l'image (4 colonnes, 4 rangées).
local function UpdateMarker(b)
	local index = db.showMarker and GetRaidTargetIndex(b.unit)
	if index then
		b.marker:SetSpriteSheetCell(index, 4, 4)
		b.marker:Show()
	else
		b.marker:Hide()
	end
end

-- Chef de groupe (couronne) ou assistant en raid (petit drapeau). En combat, une réponse secrète laisse l'icône
-- telle qu'elle était : le chef ne change pas en plein combat.
local LEADER_ICON = "Interface\\GroupFrame\\UI-Group-LeaderIcon"
local ASSIST_ICON = "Interface\\GroupFrame\\UI-Group-AssistantIcon"

-- Icône de classe : seulement pour un joueur, classe lisible (jamais secrète d'ordinaire) ; retirée d'une petite
-- case qui manque de place pour mes soins (point E, Themes.lua)
local function UpdateClass(b)
	if not db.showClassIcon or Z.Retreated(b.rows, "class") then return b.class:Hide() end
	local player = UnitIsPlayer(b.unit)
	if issecret(player) or not player then return b.class:Hide() end
	Z.SetClassIcon(b.class, (select(2, UnitClass(b.unit))))
end

local function UpdateLeader(b)
	-- porteur du drapeau (Flag.lua) : le fanion a pris la place de la couronne
	if not db.showLeader or b.flag and b.flag.kind then return b.leader:Hide() end
	local unit = b.unit
	local leader = UnitIsGroupLeader(unit)
	if issecret(leader) then return end
	local assist = not leader and IsInRaid() and UnitIsGroupAssistant(unit)
	if issecret(assist) then return end
	if leader then
		b.leader:SetTexture(LEADER_ICON)
	elseif assist then
		b.leader:SetTexture(ASSIST_ICON)
	end
	b.leader:SetShown(leader or assist or false)
end
Z.UpdateLeader = UpdateLeader -- la couronne revient quand le drapeau est lâché (Flag.lua)

-- Icônes du jeu pour la résurrection et l'invocation (C45) : l'atlas des cadres de raid quand ce client le connaît
-- (vérifié par C_Texture.GetAtlasInfo, une seule fois par nom), sinon le fichier du même dessin. L'ancien nom
-- « Raid-Icon-Summon... » ne dessinait rien sur WoW Forever.
local REZ_ICON = { "RaidFrame-Icon-Rez", "Interface\\RaidFrame\\Raid-Icon-Rez" }
-- Invocation en cours : 1 proposée, 2 acceptée, 3 refusée (0 : aucune)
local SUMMON_ICONS = {
	{ "RaidFrame-Icon-SummonPending", "Interface\\RaidFrame\\Raid-Icon-SummonPending" },
	{ "RaidFrame-Icon-SummonAccepted", "Interface\\RaidFrame\\Raid-Icon-SummonAccepted" },
	{ "RaidFrame-Icon-SummonDeclined", "Interface\\RaidFrame\\Raid-Icon-SummonDeclined" },
}
local atlasKnown = {}

-- Pose une icône du jeu : un nom d'atlas, un fichier, ou { atlas, fichier de repli }. Sur ce client, les images de
-- l'appel (READY_CHECK_..._TEXTURE) sont des noms d'atlas : posées par SetTexture, elles donnaient un « ? » rouge.
local function SetGameIcon(tex, icon)
	if not icon then return tex:SetTexture(nil) end -- nom absent de ce client : image vide
	local atlas, file = icon, icon
	if type(icon) == "table" then atlas, file = icon[1], icon[2] end
	if atlasKnown[atlas] == nil then
		atlasKnown[atlas] = (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)) and true or false
	end
	if atlasKnown[atlas] then
		tex:SetAtlas(atlas)
	else
		tex:SetTexCoord(0, 1, 0, 1) -- un atlas posé avant laisse son découpage : une image entière ensuite
		tex:SetTexture(file)
	end
end

-- Cases d'exemple (case témoin des options, éditeur de placement) : l'icône centrale montre tour à tour l'appel,
-- le rez et l'invocation (proposée, acceptée), une image toutes les 2 secondes. Un petit cadre enfant compte le
-- temps : il ne tourne que tant que la case se voit.
local SAMPLE_CENTER = { "READY", REZ_ICON, SUMMON_ICONS[1], SUMMON_ICONS[2] }
local function DrawSampleCenter(cell)
	local icon = SAMPLE_CENTER[cell.sampleStep]
	SetGameIcon(cell.center, icon == "READY" and READY_CHECK_READY_TEXTURE or icon)
end
-- shown : l'icône centrale est allumée (sinon l'horloge s'arrête)
function Z.SampleCenter(cell, shown)
	cell.sampleStep = cell.sampleStep or 1
	if cell.sampleStep > 2 and not db.showSummonPhase then cell.sampleStep = 1 end
	DrawSampleCenter(cell)
	cell.center:SetShown(shown)
	if cell.sampleClock then return cell.sampleClock:SetShown(shown) end
	local clock, elapsed = CreateFrame("Frame", nil, cell), 0
	clock:SetScript("OnUpdate", function(_, delta)
		elapsed = elapsed + delta
		if elapsed < 2 then return end
		elapsed = 0
		-- invocation éteinte : seulement l'appel et le rez
		cell.sampleStep = cell.sampleStep % (db.showSummonPhase and #SAMPLE_CENTER or 2) + 1
		DrawSampleCenter(cell)
	end)
	clock:SetShown(shown)
	cell.sampleClock = clock
end

-- Invocation proposée (étape 37) : le moment où le jeu l'a annoncée, par joueur, pour le temps qui reste.
-- Une invocation attend 2 minutes l'accord du joueur. Seules les invocations en attente sont gardées.
-- status : réponse lisible du jeu (jamais secrète). Renvoie la fin de l'attente et sa durée, ou nil.
local SummonEnds
do
	local WAIT, summonSince = 120, {}
	function SummonEnds(unit, status)
		if status ~= 1 and next(summonSince) == nil then return nil end -- (aucune invocation en attente)
		local guid = Guid(unit)
		if not guid then return nil end
		if status ~= 1 then summonSince[guid] = nil return nil end
		if not summonSince[guid] then summonSince[guid] = GetTime() end
		return summonSince[guid] + WAIT, WAIT
	end
end

-- Dans une autre phase : à côté de moi en apparence, mais hors d'atteinte. Seulement pour un joueur connecté.
local function InOtherPhase(unit)
	if not UnitPhaseReason then return false end
	local player, connected = UnitIsPlayer(unit), UnitIsConnected(unit)
	if issecret(player) or issecret(connected) or not (player and connected) then return false end
	local reason = UnitPhaseReason(unit)
	return reason ~= nil and not issecret(reason)
end

-- Icône centrale : réponse à l'appel, coche du joueur relevé, résurrection en cours ou reçue, soin refusé car
-- hors de vue, invocation, autre phase, joueur très loin
local LOS_ICON = "Interface\\Icons\\Ability_EyeOfTheOwl"
local FAR_ICON = "Interface\\Icons\\Ability_Tracking"

-- L'icône à montrer, puis, quand une attente se compte (réglage centerTimers), sa fin et sa durée
local function CenterIcon(b)
	local unit = b.unit
	local ready = b.readyCheck and GetReadyCheckStatus(unit)
	if ready == "ready" then return READY_CHECK_READY_TEXTURE end
	if ready == "notready" then return READY_CHECK_NOT_READY_TEXTURE end
	if ready == "waiting" then return READY_CHECK_WAITING_TEXTURE end
	local timers = db.centerTimers
	-- relevé depuis moins de 3 secondes (UpdateState) : la coche verte
	if timers and b.arrivedUntil and GetTime() < b.arrivedUntil and b.arrivedGuid == Guid(unit) then
		return READY_CHECK_READY_TEXTURE
	end
	local res = UnitHasIncomingResurrection(unit)
	if issecret(res) or not res then res = Z.ResComing and Z.ResComing(unit) end -- ma résurrection en cours (Comm.lua)
	if res then return REZ_ICON end
	if timers and Z.ResOffer then -- résurrection reçue : le temps qu'il reste pour l'accepter
		local ends, length = Z.ResOffer(unit)
		if ends then return REZ_ICON, ends, length end
	end
	if b.losUntil and GetTime() < b.losUntil then return LOS_ICON end
	if db.showSummonPhase then
		local status = SummonStatus and SummonStatus(unit)
		if issecret(status) then status = nil end -- (secrète : le départ noté reste, rien n'est effacé)
		local ends, length
		if status ~= nil then ends, length = SummonEnds(unit, status) end
		local icon = SUMMON_ICONS[status or 0]
		if icon then
			if timers and ends then return icon, ends, length end
			return icon
		end
		if InOtherPhase(unit) then return "Interface\\TargetingFrame\\UI-PhasingIcon" end
	end
	if b.far then return FAR_ICON end
end

-- Temps qui reste (étape 37) : le cadran du jeu se vide sur l'icône, le nombre de secondes est écrit dessus.
-- Le cadran relit ses chiffres lui-même, au moment où ils changent : il ne tourne que tant qu'il se voit.
local SetClock
do
	local function Tick(clock, delta)
		clock.wait = clock.wait - delta
		if clock.wait > 0 then return end
		local left = clock.ends - GetTime()
		if left <= 0 then clock:Hide() clock.ends = nil return end
		clock.text:SetText(math.ceil(left))
		clock.wait = left - math.floor(left) -- jusqu'au prochain changement de chiffre
	end
	function SetClock(b, ends, length)
		local clock = b.centerClock
		if not ends or ends <= GetTime() then
			if clock then clock:Hide() clock.ends = nil end
			return
		end
		if not clock then
			clock = CreateFrame("Cooldown", nil, b.center:GetParent(), "CooldownFrameTemplate")
			clock:SetAllPoints(b.center)
			clock:SetHideCountdownNumbers(true) -- (nos chiffres, toujours là, quel que soit le réglage du jeu)
			clock:SetDrawEdge(false)
			clock.text = UI.Text(clock, 10, "OUTLINE")
			clock.text:SetPoint("CENTER")
			clock:SetScript("OnUpdate", Tick)
			clock.tick = Tick
			b.centerClock = clock
		end
		if clock.ends ~= ends then clock:SetCooldown(ends - length, length) clock.ends = ends end
		clock:Show()
		clock.wait = 0
		Tick(clock, 0)
	end
end

function UpdateCenter(b)
	local icon, ends, length
	if db.showCenter then icon, ends, length = CenterIcon(b) end -- réglage « Icône au centre de la case »
	if icon then SetGameIcon(b.center, icon) end -- (le découpage d'un atlas d'avant y est remis à zéro)
	b.center:SetShown(icon ~= nil)
	SetClock(b, ends, length)
end

-- Icône centrale d'une fausse case du mode test (Preview.lua), mêmes images et même cadran que les vraies cases :
-- kind "rez" (résurrection en cours, ou reçue avec ends et length : le temps pour l'accepter), "check" (relevé),
-- "summon" (invocation proposée, avec son attente), "summoned" (acceptée), "far" (très loin) ou "los" (hors de
-- vue, bandes des options) ; nil : rien. Mêmes réglages (showCenter, centerTimers, showSummonPhase, farHint, losHint).
function Z.FakeCenter(cell, kind, ends, length)
	local icon = kind == "rez" and REZ_ICON or kind == "check" and (READY_CHECK_READY_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-Ready")
		or kind == "summon" and SUMMON_ICONS[1] or kind == "summoned" and SUMMON_ICONS[2]
		or kind == "far" and db.farHint and FAR_ICON or kind == "los" and db.losHint and LOS_ICON or nil
	if (kind == "summon" or kind == "summoned") and not db.showSummonPhase then icon = nil end
	if kind == "check" and not db.centerTimers then icon = nil end -- (la coche vient avec les temps, comme en vrai)
	if not db.showCenter then icon = nil end
	if icon then SetGameIcon(cell.center, icon) end
	cell.center:SetShown(icon ~= nil)
	local clock = cell.centerClock
	if clock and clock.frozen then -- (une bande l'avait arrêté : il repart)
		clock.frozen = nil
		if clock.Resume then clock:Resume() end
		clock:SetScript("OnUpdate", clock.tick)
	end
	SetClock(cell, icon and db.centerTimers and ends or nil, length)
end

-- Bande des options (Joueurs, 10h2) : le cadran du centre arrêté à left secondes sur length, chiffre écrit une fois
function Z.FrozenCenterClock(cell, left, length)
	SetClock(cell, GetTime() + left, length)
	local clock = cell.centerClock
	if not clock then return end
	clock.frozen = true
	clock:SetScript("OnUpdate", nil) -- (SetClock vient d'écrire le chiffre)
	if clock.Pause then clock:Pause() end
end

-- Le contour (maquette secMine, 1.71.0) : autour de la case, jamais dessus. De la case vers l'extérieur : la menace
-- (1 pixel, b.threat), sous elle un trait noir, puis la couleur, 2 ou 3 pixels à l'écran (PixelUtil du jeu :
-- jamais moins, à toute échelle). La dissipation reste dedans : aucun ne cache l'autre.
-- Une case légère (fausses cases des options) le reçoit aussi : c'est un cadre à part, montré par son opacité.
Z.MARK_COLORS = { WHITE = { 1, 1, 1 }, YELLOW = { 1, 0.824, 0.227 }, PINK = { 1, 0.373, 0.824 } }
Z.MARK_PIXELS = { THIN = 2, THICK = 3 }
function Z.MarkRing(parent, level)
	local ring = CreateFrame("Frame", nil, parent)
	ring:SetAllPoints()
	ring:SetFrameLevel(level) -- (avant ses traits, qui se posent juste au-dessus)
	ring.back = UI.Border(ring, 1, 1)
	ring.back:SetColor(0, 0, 0, 1)
	ring.line = UI.Border(ring, 2, 3)
	ring:SetAlpha(0)
	return ring
end
-- Les deux contours d'une case (réglages targetSize, targetColor, focusColor) : épaisseur réelle calculée une fois
function Z.StyleMarks(b, rounded)
	local selected = b.selected
	if not (selected and selected.line) then return end -- (case légère : rien à poser)
	local px = Z.MARK_PIXELS[db.targetSize] or 2
	local scale = selected:GetEffectiveScale() -- (les deux contours, enfants de la case : la même)
	local one, size = 1, px
	if PixelUtil and PixelUtil.GetNearestPixelSize and scale and scale > 0 then
		one = PixelUtil.GetNearestPixelSize(1, scale, 1)
		size = PixelUtil.GetNearestPixelSize(px, scale, px)
	end
	local key = one .. ":" .. size .. ":" .. tostring(rounded)
	for i = 1, 2 do -- (ma focalisation, puis ma cible)
		local ring = i == 1 and b.focused or selected
		if ring.key ~= key then -- posé seulement quand l'épaisseur ou les angles changent
			ring.key = key
			local line, back = ring.line, ring.back
			back:ClearAllPoints()
			back:SetPoint("TOPLEFT", ring, "TOPLEFT", -one, one)
			back:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT", one, -one)
			back:SetThickness(1) -- (Line arrondit lui-même au pixel : une taille déjà arrondie le serait deux fois)
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", ring, "TOPLEFT", -(one + size), one + size)
			line:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT", one + size, -(one + size))
			line:SetThickness(px)
			back:SetRounded(rounded)
			line:SetRounded(rounded)
		end
		local rgb = Z.MARK_COLORS[i == 1 and db.focusColor or db.targetColor] or Z.MARK_COLORS.WHITE
		ring.line:SetColor(rgb[1], rgb[2], rgb[3], 1)
	end
end

-- Contour de ma cible, et de ma focalisation (réglages targetMark, focusMark) : le jeu dit si c'est elle, même en combat
-- (valeur secrète, passée telle quelle). La case Cible (ou Focalisation) n'a pas besoin de le dire.
-- (une seule variable locale pour les trois : Frames.lua est au plafond de 200 du langage)
local Mark = {}
-- (les cases Cible et Focalisation n'en ont aucun : ce sont déjà elles)
function Mark.Target(b)
	if not db.targetMark or b.unit == "target" or b.unit == "focus" then b.selected:SetAlpha(0)
	else b.selected:SetAlphaFromBoolean(UnitIsUnit(b.unit, "target"), 1, 0) end
end
function Mark.Focus(b)
	if not (db.targetMark and db.focusMark) or b.unit == "target" or b.unit == "focus" then b.focused:SetAlpha(0) -- (section coupée : tout)
	else b.focused:SetAlphaFromBoolean(UnitIsUnit(b.unit, "focus"), 1, 0) end
end

-- Barres animées (réglage smooth) : posées d'un coup à leur valeur, quand la case change de joueur
local SNAPPED = { "hp", "incoming", "incomingOthers", "hot", "hotNext", "pending", "absorb", "healAbsorb" }
local function SnapBars(b)
	-- joueur pas encore connu du jeu (UpdateAll n'a rien posé) : rien à sauter, on attend le prochain affichage
	local known = b.unit and UnitExists(b.unit)
	if issecret(known) or not known then return end
	b.snapPending = nil
	for _, key in ipairs(SNAPPED) do
		local bar = b[key]
		if bar.SetToTargetValue then bar:SetToTargetValue() end
	end
	-- la part perdue : sur la vie et sur la mana, et celle de mes soins sur la durée
	for _, list in ipairs({ b.lostBars, b.lostHots }) do
		for _, bar in ipairs(list) do
			if bar.SetToTargetValue then bar:SetToTargetValue() end
		end
	end
end

local function UpdateAll(b)
	if not b.unit or not UnitExists(b.unit) then return end
	if not b.segments and not Z.CompleteCell(b) then return end -- (case d'avance d'un cadre caché : rien à dessiner)
	UpdateName(b)
	UpdateState(b)
	UpdateHealth(b)
	UpdateRange(b)
	UpdateThreat(b)
	UpdateRole(b)
	UpdateClass(b)
	if Z.PaintFlagCell then Z.PaintFlagCell(b, true) end -- porteur du drapeau (Flag.lua), avant la couronne qu'il cache
	UpdateLeader(b)
	UpdateMarker(b)
	UpdateCenter(b)
	Mark.Target(b) Mark.Focus(b)
	UpdateAssign(b)
	if Z.PaintAimCell then Z.PaintAimCell(b) end -- viseur (Aim.lua)
	Z.QueueAuras(b)
end

-- Case affichée : tout est relu ; si elle a changé de joueur pendant qu'elle était cachée, ses barres sautent
local function ShownAgain(b)
	UpdateAll(b)
	if b.snapPending then SnapBars(b) end
	if Z.CastFill then Z.CastFill(b) end -- (montrée pendant mon incantation : son voile aussi)
end

-- Les mises à jour d'une case, pour la mesure des performances (Perf.lua) : le vrai code, chronométré
Z.cellUpdates = { all = UpdateAll, health = UpdateHealth, prediction = UpdatePrediction, power = UpdatePower, range = UpdateRange }

----------------------------------------------------------------------------------------------------
-- Événements d'une case
----------------------------------------------------------------------------------------------------
local unitEvents = {
	UNIT_HEALTH = UpdateHealth,
	UNIT_MAXHEALTH = UpdateHealth,
	UNIT_HEAL_PREDICTION = UpdatePrediction,
	UNIT_ABSORB_AMOUNT_CHANGED = UpdatePrediction,
	UNIT_HEAL_ABSORB_AMOUNT_CHANGED = UpdatePrediction,
	UNIT_PHASE = UpdateCenter,
	UNIT_AURA = function(b, _, info) -- la mise à jour d'abord
		Z.QueueAuras(b) Z.NoteAuraChanges(b, info)
		Z.CheckHots(b.unit, info) -- (rien à faire sans soin retenu : réglage éteint compris)
	end,
	UNIT_CONNECTION = UpdateAll,
	UNIT_NAME_UPDATE = function(b) -- (et le fanion : le porteur se reconnaît à son nom, arrivé en retard)
		UpdateName(b)
		if Z.PaintFlagCell then Z.PaintFlagCell(b) end
	end,
	UNIT_FLAGS = function(b) Z.StateChanged(b) CheckFighting(b) end,
	UNIT_FACTION = function(b) Z.CheckCharm(b) end, -- allié contrôlé, ou libéré (Charm.lua)
	UNIT_THREAT_SITUATION_UPDATE = UpdateThreat,
	INCOMING_RESURRECT_CHANGED = UpdateCenter,
	UNIT_DISPLAYPOWER = UpdateRole, -- forme du druide : énergie, rage ou mana
}
local powerEvents = { UNIT_POWER_UPDATE = UpdatePower, UNIT_MAXPOWER = UpdatePower }

-- On retire de la liste les événements que ce client ne connaît pas
do
	local probe = CreateFrame("Frame")
	for event in pairs(unitEvents) do
		if not pcall(probe.RegisterEvent, probe, event) then unitEvents[event] = nil end
	end
	probe:UnregisterAllEvents()
end

-- Chaque événement d'une case passe par Z:Try : une erreur est notée au journal de Lyorune, même quand un autre
-- addon a pris le gestionnaire d'erreurs du jeu, et n'empêche pas les événements suivants.
local function OnEvent(b, event, ...)
	if b.unit then Z:Try(event, unitEvents[event] or powerEvents[event] or Z.lossEvents[event], b, ...) end -- (perte de contrôle : Loss.lua)
end

-- L'en-tête sécurisé du jeu attribue un joueur à la case en changeant son attribut « unit »
local function OnAttributeChanged(b, name, value)
	if name ~= "unit" or b.unit == value then return end
	Z.ForgetCharm(b) -- (Charm.lua)
	b.unit = value
	b.losUntil = nil -- l'œil « hors de vue » concernait le joueur d'avant : il ne suit pas la case
	b.assign:Hide() -- le repère « pour moi » aussi (UpdateAssign repose celui du nouveau)
	b.assignDim = nil
	b:UnregisterAllEvents()
	b.powerType, b.powerToken = nil, nil -- la ressource du joueur d'avant (avant PlaceUniques) : UpdateRole repose la sienne
	if b.powerShown then
		b.powerShown = false
		b.power:Hide()
		LayoutBars(b)
		Z.PlaceUniques(b)
	end
	b.powerListen, b.lowManaShown, b.lossListen = false, false, false -- événements retirés ci-dessus : UpdateRole les reprendra
	b.drinkShown = nil -- le rôle du joueur d'avant : UpdateRole repose celui du nouveau
	b.lowMana:Hide()
	if value and (not b.owner or b:IsShown()) then -- un familier collé caché n'écoute rien (PetShown)
		if not b.segments then Z.CompleteCell(b) end
		for event in pairs(unitEvents) do b:RegisterUnitEvent(event, value) end
		-- nouveau joueur : ses barres d'emblée, sans glisser depuis celles du joueur d'avant. Le jeu cache souvent la
		-- case pendant ce changement : le saut se fait alors à son affichage (ShownAgain).
		b.snapPending = true
		if b:IsVisible() then UpdateAll(b) SnapBars(b) end
	end
	Z.AnchorPrivateAuras(b) -- les auras privées suivent le joueur de la case
	Z.BindAuraBoxes(b) -- les conteneurs d'auras du jeu aussi (Containers.lua)
	if InCombatLockdown() then Z:FitAllRanks() else Z:FitRanks(b) end -- rang choisi : au niveau du nouveau joueur
end

-- Familier collé (C26) : il n'écoute ses événements que pendant qu'il est montré (pas appelé, ou familiers coupés :
-- caché). Montrer et cacher une case sont confiés au jeu ; ces abonnements, eux, sont permis en combat.
local function PetShown(b)
	if b.unit then
		if not b.segments then Z.CompleteCell(b) end
		for event in pairs(unitEvents) do b:RegisterUnitEvent(event, b.unit) end
	end
	if Z.PetMoved then Z.PetMoved() end -- la pile sous les cadres (Buffs.lua)
end
local function PetHidden(b)
	if Z.PetMoved then Z.PetMoved() end
	b:UnregisterAllEvents()
	b.powerListen, b.lowManaShown, b.lossListen = false, false, false -- UpdateRole les reprend quand il revient
end

-- Infobulle hors combat : le joueur (infobulle du jeu), puis mes clics et touches (option)
local function OnEnter(b)
	b.hover:Show()
	b.hovered = true -- la case survolée n'est jamais estompée (réglage healthyFade)
	if db.healthyFade and b.unit then UpdateHealth(b) end
	Z.hovered = b -- /lyorune epingler : le joueur survolé
	if not b.unit or InCombatLockdown() then return end
	local charmed = Z.CellCharmed(b) -- allié contrôlé : ce que mes raccourcis lancent sur lui
	local enemy = IsEnemyCell(b) -- case Cible ou Focalisation sur un ennemi : mes sorts d'ennemi seulement
	local clicks
	if db.clickTooltip and not ((charmed or enemy) and db.externalClicks) then -- (Clique ou le jeu : Lyorune ne sait pas ce qui part)
		clicks = enemy and Z:EnemySummary() or charmed and Z:CharmSummary() or Z:ClickSummary()
	end
	if clicks and #clicks == 0 and not (charmed or enemy) then clicks = nil end
	local healers = Z.AssignHealers(b.unit) -- répartition reçue du chef : le soigneur prévu pour ce joueur
	local match = Z.InPvPMatch() -- match JcJ : le dire, une ligne (1.44.0)
	if not (db.showTooltip or clicks or healers or match or charmed) then return end
	GameTooltip_SetDefaultAnchor(GameTooltip, b)
	if db.showTooltip then
		GameTooltip:SetUnit(b.unit)
	else
		GameTooltip:SetText(UnitName(b.unit) or "", 1, 1, 1)
	end
	if healers then
		GameTooltip:AddLine(L["Soigneur prévu : %s"]:format(table.concat(healers, ", ")), UI.gold[1], UI.gold[2], UI.gold[3])
	end
	if match then
		GameTooltip:AddLine(L["Match JcJ : le jeu cache les buffs et bloque les messages entre addons."], 1, 0.82, 0.3, true)
	end
	if charmed then GameTooltip:AddLine(L["Sous Contrôle mental"], Z.CHARM_TEXT[1], Z.CHARM_TEXT[2], Z.CHARM_TEXT[3]) end
	if clicks then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(enemy and L["Mes clics sur un ennemi"] or L["Mes clics"], UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3])
		if #clicks == 0 then GameTooltip:AddLine(L["Vos raccourcis ne lancent rien sur lui"], 0.75, 0.78, 0.85) end
		local TOOLTIP_LINES = 16 -- les raccourcis ne sont pas limités, mais l'infobulle reste courte
		for i, line in ipairs(clicks) do
			if i > TOOLTIP_LINES then
				GameTooltip:AddLine(L["... et %d autre(s) : chapitre Sorts et raccourcis."]:format(#clicks - TOOLTIP_LINES), 0.6, 0.6, 0.65)
				break
			end
			if line.cooldown then -- sort en recharge : en rouge, avec ses secondes
				GameTooltip:AddDoubleLine(line[1], line[2] .. "  " .. L["(%d s)"]:format(math.ceil(line.cooldown)), 0.75, 0.78, 0.85, 1, 0.4, 0.35)
			else
				GameTooltip:AddDoubleLine(line[1], line[2], 0.75, 0.78, 0.85, 1, 1, 1)
			end
		end
	end
	GameTooltip:Show()
end

local function OnLeave(b)
	b.hover:Hide()
	b.hovered = nil
	if db.healthyFade and b.unit then UpdateHealth(b) end
	if Z.hovered == b then Z.hovered = nil end
	GameTooltip:Hide()
end

----------------------------------------------------------------------------------------------------
-- Apparence d'une case (appelé à la création et quand une option change)
----------------------------------------------------------------------------------------------------
local HEAL_ABSORB_COLOR = { 0.45, 0.02, 0.10, 0.75 } -- rouge sombre, si le thème n'en donne pas
local ASSIGN_COLOR = { 1.00, 0.80, 0.30 } -- repère « pour moi » : or, lisible sur toutes les couleurs de classe
local LOW_COLOR = { 0.92, 0.10, 0.10 } -- vie basse : la vie restante en rouge vif (le rouge sombre est l'absorption de soins)
Z.ASSIGN_COLOR = ASSIGN_COLOR

-- Voiles posés sur toute la case : à l'intérieur des angles quand ils sont arrondis
local function Cover(texture, inset)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", inset, -inset)
	texture:SetPoint("BOTTOMRIGHT", -inset, inset)
end

-- Pose un élément à sa place d'origine, plus le décalage choisi dans l'éditeur de placement (Z.Offset)
local function Place(region, key, point, relative, relativePoint, x, y)
	local dx, dy = Z.Offset(key)
	region:ClearAllPoints()
	region:SetPoint(point, relative, relativePoint, x + dx, y + dy)
end

-- Nom, vie et rôle selon la forme : au centre (Tuile, Carré) ou sur une ligne (Barre, Bandeau).
-- Le marqueur et l'icône centrale suivent aussi l'éditeur de placement. Les places d'origine viennent de
-- Z.AuraRows (Themes.lua), lue aussi par Placement.lua (Origins) qui borne les décalages au bord de la case.
-- Largeur du nom et du texte de vie : Z.TextWidth, qui les fait rétrécir quand ils sont poussés vers un bord.
-- Petits chiffres (bouclier : absorbText, soins en route : incomingText) : sur la ligne du texte de vie, dont ils
-- suivent le décalage de l'éditeur de placement. Barre et Bandeau : au bout du texte de vie, qui recule d'autant ;
-- Tuile et Carré : en bas à droite. Le chiffre des soins se met à gauche de celui du bouclier (shift).
local function SmallTextSize()
	local size = math.max(7, db.fontSize + (Z:Theme().fontBonus or 0) - 2)
	return math.floor(size * 3.4), size + 4
end

-- Petits chiffres du bouclier et des soins en route. Barre, Bandeau : à droite du texte de vie, qui recule d'autant
-- (Placement.lua garde aussi cette place dans la case). Une case trop étroite ne garde que ceux qui tiennent sans
-- serrer le texte de vie sous sa largeur la plus petite (Z.TextLeast), les soins en route d'abord : le texte de
-- vie n'est jamais caché. rows : Z.AuraRows de la case. Rend shield, heal (montrés) et le recul du texte de vie.
function Z.SmallTexts(rows)
	if not db then return false, false, 0 end
	local shield = (db.showAbsorb and db.absorbText) and true or false
	local heal = (db.showIncoming and db.incomingText) and true or false
	if not rows.strip then return shield, heal, 0 end
	local step = SmallTextSize() + 2
	local text = rows.homes.text
	local room = rows.textEdge - (rows.textLeft or 0) - Z.TextLeast(text.w, text.h)
	heal = heal and step <= room
	shield = shield and (heal and 2 or 1) * step <= room
	return shield, heal, (shield and step or 0) + (heal and step or 0)
end

local function PlaceSmallText(b, switch, inline, shift)
	local width, height = SmallTextSize()
	local dx, dy = Z.Offset("text")
	switch:ClearAllPoints()
	switch:SetSize(width, height)
	if inline then
		switch:SetPoint("RIGHT", b.hp, "RIGHT", b.rows.textX + dx + shift, b.rows.homes.text.y + dy) -- sur la ligne de la vie
	else
		switch:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", -2 - Z.CornerShift(b, "BOTTOMRIGHT") + shift, 2 + dy)
	end
end

-- Chef de groupe (C24). Barre et Bandeau : petit badge sur le coin de l'icône de rôle. Tuile et Carré : à droite de
-- l'icône de rôle (en haut à gauche de la case), plus le décalage de l'éditeur de placement ; si ce décalage le pose
-- sur une icône de rôle affichée (tank, soigneur, DPS), il revient à droite d'elle, à la même hauteur. Revu quand
-- le rôle change.
local function PlaceLeader(b)
	if Z.Badged(b.rows) then
		return Place(b.leader, "leader", "CENTER", b.role, "TOPRIGHT", 0, b.rows and b.rows.leaderDY or 0) -- (dans la case : point F)
	end
	local dx, dy = Z.Offset("leader")
	if b.role:IsShown() then
		local badge, width, height = b.leader:GetWidth(), b.role:GetWidth(), b.role:GetHeight()
		if dx < -1 and dx > -(width + badge + 1) and dy < badge and dy > -height then -- l'un sur l'autre
			local minX, maxX = Z.OffsetRange("leader") -- jamais hors de la case : à gauche si la droite en sort
			if maxX >= 0 then dx = 0 elseif -(width + badge + 2) >= minX then dx = -(width + badge + 2) end
		end
	end
	b.leader:ClearAllPoints()
	b.leader:SetPoint("TOPLEFT", b.role, "TOPRIGHT", 1 + dx, dy)
end
Z.PlaceLeader = PlaceLeader -- case d'exemple de l'éditeur de placement

-- Place d'origine d'un élément (Z.AuraRows, Themes.lua), plus le décalage de l'éditeur ; dx : un recul en plus
local function PlaceHome(b, region, key, home, dx)
	Place(region, key, home.point, home.relative == "HP" and b.hp or b, home.relPoint, home.x + (dx or 0), home.y)
end

-- Entre la vie et le total : « / », sans espaces dans un texte étroit (b.tightText). Cases, mode test, éditeur.
function Z.TotalSep(b) return b.tightText and "/" or " / " end

local function PlaceTexts(b)
	local shield, heal, recul = Z.SmallTexts(b.rows)
	local inline = b.rows.strip
	local homes = b.rows.homes
	local step = SmallTextSize() + 2
	PlaceHome(b, b.role, "role", homes.role)
	PlaceHome(b, b.class, "class", homes.class)
	PlaceHome(b, b.name, "name", homes.name)
	-- Barre, Bandeau : le chiffre de vie recule devant ceux du bouclier et des soins
	PlaceHome(b, b.text, "text", homes.text, -recul)
	local oneLine = b.rows.oneLine -- Tuile : le nom à gauche, la vie à droite, sur la même ligne
	b.name:SetJustifyH((inline or oneLine) and "LEFT" or "CENTER")
	b.text:SetJustifyH((inline or oneLine) and "RIGHT" or "CENTER")
	-- Largeurs gardées en nombres : celle d'un texte secret (vie d'un vrai joueur) est secrète à la lecture (C59)
	b.nameW = Z.TextWidth("name")
	-- vie sur deux lignes (Barre, Bandeau) : les petits chiffres la raccourcissent, son début ne bouge pas
	b.textW = Z.TextWidth("text") - (b.rows.textLeft and recul or 0)
	b.name:SetWidth(b.nameW)
	b.text:SetWidth(b.textW)
	PlaceHome(b, b.marker, "marker", homes.marker)
	PlaceHome(b, b.center, "center", homes.center)
	PlaceHome(b, b.lowMana, "lowMana", homes.lowMana)
	b.absorbSwitch:SetShown(shield)
	b.incomingSwitch:SetShown(heal)
	if shield then PlaceSmallText(b, b.absorbSwitch, inline, 0) end
	if heal then PlaceSmallText(b, b.incomingSwitch, inline, shield and -step or 0) end
end

local function StyleSmallText(text, theme, c)
	text:SetFont(Z.FontFor(theme.font, true), (select(2, SmallTextSize())) - 4, theme.flags)
	text:SetTextColor(c[1] + (1 - c[1]) * 0.4, c[2] + (1 - c[2]) * 0.4, c[3] + (1 - c[3]) * 0.4)
end

local SQUARE_HOMES = { "role", "class", "center", "lowMana", "marker" } -- icônes carrées à leur taille d'origine
-- rows : Z.AuraRows() déjà calculé pour toutes les cases de la taille des joueurs (Z:Refresh, mode test), sinon nil
-- partsOnly : la case vient de recevoir ses parties (Z.CompleteCell) ; ses auras, déjà habillées, ne changent pas
local function Style(b, rows, partsOnly)
	local theme = Z:Theme()
	local texture = UI.BarTexture()
	local width, height
	if b.isPet then width, height = Z.PetSize() else width, height = Z.CellSize() end
	local rounded = db.corners == "ROUND"
	local inset = UI.Inset(theme.borderSize, rounded)
	LayoutBars(b)
	b.hp:SetStatusBarTexture(texture)
	SetLayer(b.hp, LAYER.health)
	b.incoming:SetStatusBarTexture(texture)
	SetLayer(b.incoming, LAYER.incoming)
	b.incoming:SetWidth(width - 2 * inset)
	b.incoming:SetShown(db.showIncoming)
	-- Soins des autres, à la suite du mien, plus pâles (réglage incomingSplit)
	b.incomingOthers:SetStatusBarTexture(texture)
	SetLayer(b.incomingOthers, LAYER.others)
	Z.SetIncomingColor(b, theme.incoming) -- teinte de contraste sur une barre verte : UpdateState, UpdateHealth
	b.incomingOthers:SetWidth(width - 2 * inset)
	b.incomingOthers:SetShown(db.showIncoming and db.incomingSplit == "SPLIT")
	b.incomingOthers:SetValue(0)
	-- Alerte de gaspillage et voile de l'incantation, sur mon soin
	local warn = db.showIncoming and db.overhealWarn and b.overheal.SetAlphaFromBoolean ~= nil
	b.overheal:SetShown(warn)
	b.overhealMore:SetShown(warn and overCalculator ~= nil)
	b.overheal:SetAlpha(0)
	b.overhealMore:SetAlpha(0)
	for _, bar in ipairs(b.lostBars) do
		bar:SetShown(warn and lostCalculator ~= nil)
		bar:SetValue(0)
	end
	for _, bar in ipairs(b.lostHots) do
		bar:SetShown(warn and lostCalculator ~= nil)
		bar:SetWidth(width - 2 * inset)
		bar:SetValue(0)
	end
	for _, more in ipairs(b.lostMores) do more:SetAlpha(0) end
	-- (voile et éclat pas en « Tous ensemble » : le segment y porte aussi les soins des autres, sur toutes les cases)
	b.castFill:SetShown(db.showIncoming and db.castFill and db.incomingSplit ~= "ALL")
	b.castFill:SetAlpha(0) -- (une case cachée pendant mon incantation ne garde pas le voile)
	b.landing:SetShown(db.showIncoming and db.healLanding and db.incomingSplit ~= "ALL")
	b.landing:SetWidth(width - 2 * inset)
	b.landingFlash:Stop()
	b.landing:SetAlpha(0)
	-- Mes soins sur la durée, à la suite des soins en route (ou de la vie s'ils sont coupés)
	local afterIncoming = b.incomingOthers:IsShown() and b.incomingOthers:GetStatusBarTexture()
		or db.showIncoming and b.incoming:GetStatusBarTexture() or b.hp:GetStatusBarTexture()
	local hotColor = theme.hot or theme.incoming
	b.hotsEmpty = nil -- (barres reposées au prochain dessin)
	for _, bar in ipairs({ b.hot, b.hotNext }) do
		bar:SetStatusBarTexture(texture)
		bar:SetWidth(width - 2 * inset)
		bar:SetShown(db.hotPrediction)
	end
	SetLayer(b.hot, LAYER.hot)
	SetLayer(b.hotNext, LAYER.hotNext)
	b.hot:SetStatusBarColor(hotColor[1], hotColor[2], hotColor[3], hotColor[4] or 1)
	b.hotNext:SetStatusBarColor(hotColor[1], hotColor[2], hotColor[3], math.min(1, (hotColor[4] or 1) * 1.9))
	b.hot:ClearAllPoints()
	b.hot:SetPoint("TOPLEFT", afterIncoming, "TOPRIGHT")
	b.hot:SetPoint("BOTTOMLEFT", afterIncoming, "BOTTOMRIGHT")
	-- en attente (Prière de guérison) : la même teinte, à peine remplie et bordée en haut et en bas
	b.pending:SetStatusBarTexture(texture)
	b.pending:SetWidth(width - 2 * inset)
	b.pending:SetShown(db.hotPrediction and db.hotPending)
	SetLayer(b.pending, LAYER.pending)
	b.pending:SetStatusBarColor(hotColor[1], hotColor[2], hotColor[3], (hotColor[4] or 1) * PENDING_FILL)
	for _, edge in ipairs(b.pendingEdges) do
		edge:SetColorTexture(hotColor[1], hotColor[2], hotColor[3], math.min(1, (hotColor[4] or 1) * 1.9))
	end
	b.absorb:SetStatusBarTexture(UI.WHITE)
	SetLayer(b.absorb, LAYER.absorb)
	local follow = db.absorbStyle == "FOLLOW"
	local shield = theme.absorb
	b.absorb:SetStatusBarColor(shield[1], shield[2], shield[3], (shield[4] or 1) * (follow and 0.45 or 1))
	-- à la suite de la vie : les rayures du bouclier du jeu, en mosaïque sur ce fond (jamais étirées)
	b.stripes:SetVertexColor(shield[1], shield[2], shield[3], shield[4] or 1)
	b.stripes:SetShown(db.showAbsorb and follow)
	b.absorb:SetShown(db.showAbsorb)
	b.absorb:ClearAllPoints()
	if follow then
		-- À la suite des soins en route et de mes soins sur la durée (ou de la vie), comme les cadres du jeu
		local after = b.pending:IsShown() and b.pending:GetStatusBarTexture()
			or db.hotPrediction and b.hot:GetStatusBarTexture() or afterIncoming
		b.absorb:SetPoint("TOPLEFT", after, "TOPRIGHT")
		b.absorb:SetPoint("BOTTOMLEFT", after, "BOTTOMRIGHT")
		b.absorb:SetWidth(width - 2 * inset)
	else
		b.absorb:SetPoint("BOTTOMLEFT")
		b.absorb:SetPoint("BOTTOMRIGHT")
		b.absorb:SetHeight(3)
	end
	b.overAbsorb:SetShown(db.showAbsorb and follow)
	b.overAbsorb:SetAlpha(0)
	b.healAbsorb:SetStatusBarTexture(texture)
	SetLayer(b.healAbsorb, LAYER.healAbsorb)
	b.healAbsorb:SetStatusBarColor(unpack(theme.healAbsorb or HEAL_ABSORB_COLOR))
	b.healAbsorb:SetWidth(width - 2 * inset)
	b.healAbsorb:SetShown(db.showHealAbsorb)
	b.power:SetStatusBarTexture(texture)
	-- Couleur posée après la texture : le jeu remet en blanc toute nouvelle texture de barre
	b.power:SetStatusBarColor(Z.PowerColor(b.powerType or MANA, b.powerToken))
	b.power:SetHeight(Z.PowerHeight())
	b.barWidth = width - 2 * inset -- largeur des barres (coût de mon sort, Mana.lua)
	b.digitFont = Z.FontFor(theme.font, true) -- (aussi pour le coût de mon sort, Mana.lua)
	b.powerText:SetFont(b.digitFont, PERCENT_HEIGHT, "OUTLINE")
	local threatHeight = math.max(2, math.floor(height / 18))
	b.threatBar:SetHeight(threatHeight)
	b.threatGlowDown:SetHeight(threatHeight * 3)
	-- Au-dessus du trait, le halo reste dans la marge de la case : jamais sur la bordure ni sur la case voisine
	b.threatGlowUpRoom = inset > 0
	b.threatGlowUp:SetHeight(math.max(1, math.min(threatHeight, inset)))
	b.bg:SetVertexColor(unpack(theme.bg))
	b.bgRound:SetVertexColor(unpack(theme.bg))
	b.bg:SetShown(not rounded)
	b.bgRound:SetShown(rounded)
	b.border:SetThickness(theme.borderSize)
	b.border:SetColor(theme.border[1], theme.border[2], theme.border[3], 1)
	for _, border in ipairs({ b.border, b.threat, b.dispel, b.glow and b.glow.border }) do border:SetRounded(rounded) end
	Z.StyleMarks(b, rounded)
	for _, veil in ipairs({ b.hover, b.dispel.fill }) do Cover(veil, rounded and inset or 0) end
	-- Couleurs vives : un relief plus léger, pour ne pas ternir la couleur de la classe
	local shade = db.classIntensity == "VIVID" and 0.5 or 1
	b.shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, theme.shade[1] * shade), CreateColor(1, 1, 1, theme.shade[2]))
	b.dim:SetAlpha(1 - db.brightness / 100)
	local lowShown = db.lowHealth and not b.isPet
	b.low.fill:SetShown(lowShown)
	if not lowShown then b.low.fill:SetAlpha(0) end
	b.assign:SetColorTexture(ASSIGN_COLOR[1], ASSIGN_COLOR[2], ASSIGN_COLOR[3], 0.95)
	b.assign:SetWidth(math.max(2, math.floor(height / 14)))

	local size = db.fontSize + (theme.fontBonus or 0)
	if b.isPet and db.petSize < 100 then size = math.max(8, size - 2) end -- case plus petite : texte un peu plus petit
	b.name:SetFont(b.realName and Z.NameFont(theme.font) or Z.FontFor(theme.font, true), size, theme.flags)
	b.name:SetShown(db.showName) -- réglage « Nom du joueur » (vraies cases, mode test, case témoin)
	b.text:SetFont(Z.FontFor(theme.font, true), size - 1, theme.flags)
	-- Petits chiffres : couleur du bouclier ou des soins en route du thème, éclaircie pour rester lisible sur la vie
	if db.showAbsorb and db.absorbText then StyleSmallText(b.absorbText, theme, theme.absorb) end
	if db.showIncoming and db.incomingText then StyleSmallText(b.incomingText, theme, theme.incoming) end

	local icon = b.isPet and math.max(10, math.floor(height * 0.30 + 0.5)) or Z.IconSize()
	b.iconSize = icon
	b.rows = b.isPet and Z.AuraRows(width, height) or rows or Z.AuraRows() -- rangées de mes soins et des affaiblissements, à la mesure de la forme (Themes.lua)
	PlaceTexts(b)
	if b.isPet then -- case étroite : le nom et le chiffre ne débordent pas
		b.nameW, b.textW = math.min(b.nameW, width - 6), math.min(b.textW, width - 6)
		b.name:SetWidth(b.nameW)
		b.text:SetWidth(b.textW)
	end
	-- « Vie et total » dans un texte étroit (Carré, familier) : sans espaces autour de la barre, pour tenir en entier.
	-- Mesuré sur la largeur posée par Lyorune, jamais lue sur le texte : GetWidth d'un texte secret est secret (C59)
	-- (à côté de l'icône grise, C105 : à la vraie police de la vie, comme Strip)
	b.tightText = b.textW < math.ceil((b.rows.homes.text.h - (b.rows.lockout and 2 or 1)) * Z.Digits(b.rows))
	-- Tailles d'origine (Z.AuraRows), fois la taille choisie dans l'éditeur de placement (Z.ElementSize)
	local homes = b.rows.homes
	for _, key in ipairs(SQUARE_HOMES) do b[key]:SetSize(homes[key].w, homes[key].w) end
	b.leader:SetSize(b.rows.leaderW, b.rows.leaderW)
	PlaceLeader(b) -- après les tailles : il mesure les deux icônes

	if partsOnly then return end
	Z.HideAuras(b)
	Z.AnchorPrivateAuras(b)
	Z.StyleAuraBoxes(b)
end
Z.StyleButton = Style

-- Sens des clics : dès l'appui ou au relâchement. Le jeu refuse ce réglage en combat sur une case sécurisée
-- (C10) : il n'est donné qu'à une case dont le sens change, et jamais en combat (la fin du combat le reprend).
-- Une touche au survol (SetBindingClick) part selon « useOnKeyDown », ou à défaut selon le réglage « lancer à
-- l'appui » du jeu : posé au même sens que la case, sinon la touche ne lance rien quand les deux diffèrent (C11).
-- Les clics de souris ne lisent pas cet attribut (SecureActionButton_OnClick du jeu).
local ClickModeChanged, ApplyClickMode, ClickModeFor
do
	local function ClickMode()
		return db.castOnDown and "AnyDown" or "AnyUp"
	end

	-- Une case déjà réglée a-t-elle un autre sens que celui voulu ? (une case créée en combat attend la fin du
	-- combat sans compter ici : changer un autre réglage en combat n'affiche donc aucun message)
	function ClickModeChanged()
		local mode = ClickMode()
		for _, b in ipairs(buttons) do
			if b.clickMode and b.clickMode ~= mode then return true end
		end
		return false
	end

	local function SetClickMode(b, mode)
		if b.clickMode ~= mode and b.RegisterForClicks then
			b:RegisterForClicks(mode)
			b:SetAttribute("useOnKeyDown", mode == "AnyDown")
			b.clickMode = mode
		end
	end

	-- (les couches de clics du mode test aussi, Preview.lua ; hors combat)
	function Z.SetClickMode(b) SetClickMode(b, ClickMode()) end

	function ApplyClickMode()
		if InCombatLockdown() then return end
		local mode = ClickMode()
		for _, b in ipairs(buttons) do SetClickMode(b, mode) end
	end

	-- Une case qui vient d'être créée : les autres ont déjà le leur ; en combat, la fin du combat le donne
	function ClickModeFor(b)
		if not InCombatLockdown() then SetClickMode(b, ClickMode()) end
	end
end

----------------------------------------------------------------------------------------------------
-- Habillage d'une case : barres, textes, icônes, bordures. Sert aussi aux fausses cases du mode test.
----------------------------------------------------------------------------------------------------
-- Petit chiffre : barre de 0 à 1 invisible ; le cadre qui coupe le texte s'arrête au bout de son remplissage
-- (SetSmallText). Montant nul : remplissage nul, texte coupé en entier.
local function SmallText(parent)
	local switch = CreateFrame("StatusBar", nil, parent)
	switch:SetSize(30, 14)
	switch:SetStatusBarTexture(UI.WHITE)
	switch:SetStatusBarColor(0, 0, 0, 0)
	switch:SetMinMaxValues(0, 1)
	switch:SetValue(0)
	switch:Hide()
	local clip = CreateFrame("Frame", nil, switch)
	clip:SetPoint("TOPLEFT")
	clip:SetPoint("BOTTOMRIGHT", switch:GetStatusBarTexture(), "BOTTOMRIGHT")
	clip:SetClipsChildren(true)
	local text = UI.Text(clip, 9)
	text:SetAllPoints(switch)
	text:SetJustifyH("RIGHT")
	text:SetWordWrap(false)
	return switch, text
end

-- Une case complète compte une centaine d'éléments, que le jeu ne rend jamais. Les fausses cases des options naissent
-- donc légères : fond, vie, mana, textes, icônes de rôle et de classe, bordure ; une vraie case aussi, tant qu'elle n'a
-- pas eu de joueur (Z.CompleteCell). Tant qu'un dessin n'a pas besoin du reste, chaque partie qui manque est ABSENT, un
-- objet muet qui accepte tout sans rien dessiner : Style (plus haut) et Fill (Preview.lua) restent les mêmes pour toutes
-- les cases, sans aucune règle en double.
do
local ABSENT = {}
for _, name in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "Show", "Hide", "SetShown",
	"SetAlpha", "SetDrawLayer", "SetStatusBarTexture", "SetStatusBarColor", "SetMinMaxValues", "SetValue", "SetTexture",
	"SetColorTexture", "SetVertexColor", "SetGradient", "SetText", "SetFont", "SetTextColor", "SetColor", "SetRounded",
	"SetThickness", "Stop", "SetAlphaFromBoolean" }) do
	ABSENT[name] = function() end
end
ABSENT.GetStatusBarTexture = function() return ABSENT end
ABSENT.GetWidth = function() return 0 end
ABSENT.GetHeight, ABSENT.GetAlpha, ABSENT.GetValue = ABSENT.GetWidth, ABSENT.GetWidth, ABSENT.GetWidth
ABSENT.IsShown = function() return false end
ABSENT.fill = ABSENT -- (b.dispel.fill)
local PARTS = { "incoming", "incomingOthers", "hot", "hotNext", "pending", "overheal", "overhealMore", "castFill", "landing",
	"landingFlash", "healAbsorb", "absorb", "stripes", "overAbsorb", "absorbSwitch", "absorbText", "incomingSwitch", "incomingText",
	"hover", "leader", "marker", "center", "lowMana", "threat", "threatBar", "threatGlowDown", "threatGlowUp", "dispel", "selected", "focused", "assign" }
local function LightParts(b)
	for _, key in ipairs(PARTS) do b[key] = ABSENT end
	b.pendingEdges, b.lostBars, b.lostHots, b.lostMores = {}, {}, {}, {}
end

-- light : une case sans ses segments ni ses signes (Z.CellNeeds les ajoute au besoin)
function Z.BuildVisuals(b, light)
	b.bg = UI.Tex(b, "BACKGROUND", 0.07, 0.07, 0.09, 1)
	b.bg:SetAllPoints()
	b.bgRound = UI.RoundTex(b, "BACKGROUND") -- le même fond, aux angles arrondis (réglage)
	b.bgRound:SetAllPoints()
	b.bgRound:Hide()

	-- Vie
	local hp = CreateFrame("StatusBar", nil, b)
	hp:SetStatusBarTexture(UI.WHITE) -- la texture doit exister avant d'y accrocher les soins en route
	hp:SetClipsChildren(true)
	b.hp = hp

	-- Mana (soigneurs ou tous, selon l'option) : sous la barre de vie
	local power = CreateFrame("StatusBar", nil, b)
	power:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -1)
	power:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, -1)
	power:SetHeight(3)
	power:SetStatusBarColor(0.25, 0.50, 1)
	power:Hide()
	b.power = power
	b.powerShown = false
	-- Pourcentage de mana, écrit au milieu de la barre (réglage)
	b.powerText = power:CreateFontString(nil, "OVERLAY")
	b.powerText:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
	b.powerText:SetPoint("CENTER", power, "CENTER", 0, 0)
	b.powerText:Hide()

	-- Tout ce qui se pose par-dessus les barres
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over:SetFrameLevel(hp:GetFrameLevel() + 3)
	b.over = over

	b.dim = UI.Tex(over, "BACKGROUND", 0, 0, 0, 1) -- voile sombre : réglage de luminosité
	b.dim:SetAllPoints(hp)
	b.shade = over:CreateTexture(nil, "BACKGROUND", nil, 1) -- léger dégradé pour le relief
	b.shade:SetTexture(UI.WHITE)
	b.shade:SetAllPoints(hp)

	-- Vie basse : la vie restante en rouge, posée sur le remplissage de la barre de vie (le jeu la tient à la taille
	-- de la vie : aucun calcul sur une valeur secrète), opacité calculée par le jeu, en combat seulement (UpdateLow)
	local low = { fill = b.hp:CreateTexture(nil, "ARTWORK", nil, LAYER.low) }
	low.fill:SetColorTexture(LOW_COLOR[1], LOW_COLOR[2], LOW_COLOR[3], 1)
	low.fill:SetAllPoints(b.hp:GetStatusBarTexture())
	Unsnap(low.fill)
	low.fill:SetAlpha(0)
	low.fill:Hide()
	b.low = low

	-- Premier plan : nom, vie et signes restent lisibles au-dessus des icônes d'auras
	-- (conteneurs du jeu jusqu'au niveau +8, contrôle à dissiper compris, auras privées des boss au niveau +10). Point G :
	-- le nom n'est jamais couvert, même par une alerte du centre.
	local top = CreateFrame("Frame", nil, over)
	top:SetAllPoints()
	top:SetFrameLevel(over:GetFrameLevel() + 9)
	b.top = top

	b.name = UI.Text(top, 11)
	b.name:SetPoint("CENTER", hp, "CENTER", 0, 3)
	b.name:SetWordWrap(false)

	b.text = UI.Text(top, 10)
	b.text:SetPoint("BOTTOM", hp, "BOTTOM", 0, 4)
	b.text:SetWordWrap(false)

	b.role = top:CreateTexture(nil, "ARTWORK")
	b.role:SetPoint("TOPRIGHT", -2, -2)

	b.class = top:CreateTexture(nil, "ARTWORK") -- icône de classe (réglage showClassIcon)
	b.class:SetPoint("LEFT", 3, 0)
	b.class:Hide()

	b.border = UI.Border(over, 1) -- thème (toujours) ; les autres bordures : Z.CellSigns

	b.hots, b.hotBars, b.debuffs, b.defensives = {}, {}, {}, {}
	if light then
		LightParts(b)
	else
		Z.CellSegments(b)
		Z.CellSigns(b)
	end
end
end

-- Segments de la barre de vie et petits chiffres : soins en route, mes soins sur la durée, part perdue, voile et éclat
-- de mon soin, absorption de soins, bouclier
function Z.CellSegments(b)
	b.segments = true
	local hp, power, top = b.hp, b.power, b.top
	-- Soins en route (les miens et ceux des autres), à la suite de la vie
	local incoming = CreateFrame("StatusBar", nil, hp)
	incoming:SetPoint("TOPLEFT", hp:GetStatusBarTexture(), "TOPRIGHT")
	incoming:SetPoint("BOTTOMLEFT", hp:GetStatusBarTexture(), "BOTTOMRIGHT")
	incoming:SetStatusBarTexture(UI.WHITE) -- la texture doit exister avant d'y accrocher la suite
	b.incoming = incoming
	-- Ceux des autres soigneurs, à la suite du mien (réglage incomingSplit)
	local others = CreateFrame("StatusBar", nil, hp)
	others:SetPoint("TOPLEFT", incoming:GetStatusBarTexture(), "TOPRIGHT")
	others:SetPoint("BOTTOMLEFT", incoming:GetStatusBarTexture(), "BOTTOMRIGHT")
	others:SetStatusBarTexture(UI.WHITE)
	others:Hide()
	b.incomingOthers = others
	-- Mes soins sur la durée (hotPrediction) : ce qui reste à rendre, à la suite des soins en route (accroché dans
	-- Style), et par-dessus son début ce que rendent les prochains coups, plus franc
	local hot = CreateFrame("StatusBar", nil, hp)
	hot:SetStatusBarTexture(UI.WHITE)
	hot:Hide()
	b.hot = hot
	-- (bornes dès la création : sans elles, le jeu dessine la barre pleine, mode test compris)
	local hotNext = CreateFrame("StatusBar", nil, hp)
	hotNext:SetPoint("TOPLEFT", hot, "TOPLEFT")
	hotNext:SetPoint("BOTTOMLEFT", hot, "BOTTOMLEFT")
	hotNext:SetStatusBarTexture(UI.WHITE)
	hotNext:Hide()
	b.hotNext = hotNext
	-- Mon soin qui attend que le joueur soit touché (hotPending), à la suite des précédents : un cadre clair
	local pending = CreateFrame("StatusBar", nil, hp)
	pending:SetPoint("TOPLEFT", hot:GetStatusBarTexture(), "TOPRIGHT")
	pending:SetPoint("BOTTOMLEFT", hot:GetStatusBarTexture(), "BOTTOMRIGHT")
	pending:SetStatusBarTexture(UI.WHITE)
	pending:Hide()
	b.pending = pending
	for _, bar in ipairs({ hot, hotNext, pending }) do bar:SetMinMaxValues(0, 1) bar:SetValue(0) end
	b.pendingEdges = {}
	for _, side in ipairs({ "TOP", "BOTTOM" }) do
		local edge = pending:CreateTexture(nil, "OVERLAY")
		edge:SetPoint(side .. "LEFT", pending:GetStatusBarTexture(), side .. "LEFT")
		edge:SetPoint(side .. "RIGHT", pending:GetStatusBarTexture(), side .. "RIGHT")
		edge:SetHeight(1)
		Unsnap(edge)
		b.pendingEdges[#b.pendingEdges + 1] = edge
	end
	-- Alerte de gaspillage : deux teintes posées sur mon soin, allumées par un booléen du jeu
	b.overheal = incoming:CreateTexture(nil, "ARTWORK", nil, LAYER.overheal)
	b.overheal:SetColorTexture(unpack(OVERHEAL_COLOR))
	b.overheal:SetAllPoints(incoming:GetStatusBarTexture())
	b.overhealMore = incoming:CreateTexture(nil, "ARTWORK", nil, LAYER.overhealMore)
	b.overhealMore:SetColorTexture(unpack(OVERHEAL_MORE_COLOR))
	b.overhealMore:SetAllPoints(incoming:GetStatusBarTexture())
	Unsnap(b.overheal)
	Unsnap(b.overhealMore)
	-- Part perdue (même réglage) : les soins en route comptés depuis le bord droit de la barre vers la gauche, coupés
	-- au bout de la vie par un masque. Seule reste visible la part qui recouvre la vie : exactement ce qui sera perdu,
	-- même à pleine vie, sans aucun calcul (le jeu place les bords, les montants restent secrets).
	-- (masque de la barre de vie jusqu'au bout de sa vie ; la barre de vie rogne déjà à ses bords fixes)
	b.lost = LostBar(b, hp, hp, "TOPRIGHT")
	-- Voile de mon incantation : se remplit sur mon soin, au rythme du jeu (aucune boucle, SetTimerDuration).
	-- Lancé sur toutes les cases : là où je ne soigne pas, mon soin a une largeur nulle et le voile ne se voit pas.
	local fill = CreateFrame("StatusBar", nil, hp)
	fill:SetAllPoints(incoming:GetStatusBarTexture())
	fill:SetStatusBarTexture(UI.WHITE)
	SetLayer(fill, LAYER.castFill)
	fill:SetStatusBarColor(1, 1, 1, 0.30)
	fill:SetAlpha(0) -- visible seulement pendant mon incantation
	b.castFill = fill
	-- Éclat à l'arrivée de mon soin (healLanding) : mon soin, compté depuis le bout de mon segment vers la gauche.
	-- Quand le soin arrive, la vie avance d'autant et mon segment se vide : ce bout ne bouge pas, l'éclat reste
	-- sur la part de vie que le soin vient de rendre. Joué sur toutes les cases : sans mon soin, largeur nulle.
	local landing = CreateFrame("StatusBar", nil, hp)
	landing:SetPoint("TOPRIGHT", incoming:GetStatusBarTexture(), "TOPRIGHT")
	landing:SetPoint("BOTTOMRIGHT", incoming:GetStatusBarTexture(), "BOTTOMRIGHT")
	landing:SetReverseFill(true)
	landing:SetStatusBarTexture(UI.WHITE)
	SetLayer(landing, LAYER.landing)
	landing:SetStatusBarColor(1, 1, 1, 0.95)
	landing:SetMinMaxValues(0, 1)
	landing:SetValue(0)
	landing:SetAlpha(0)
	-- (allumé un court instant, puis effacé doucement : un éclat trop bref passait inaperçu en jeu)
	local flash = landing:CreateAnimationGroup()
	local hold = flash:CreateAnimation("Alpha")
	hold:SetFromAlpha(1)
	hold:SetToAlpha(1)
	hold:SetDuration(0.25)
	hold:SetOrder(1)
	local fade = flash:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0)
	fade:SetDuration(0.6)
	fade:SetOrder(2)
	flash:SetScript("OnFinished", function() landing:SetAlpha(0) end)
	b.landing, b.landingFlash = landing, flash

	-- Absorption de soins : la part de vie qu'un affaiblissement « mange », au bout de la vie, vers la gauche
	local healAbsorb = CreateFrame("StatusBar", nil, hp)
	healAbsorb:SetPoint("TOPRIGHT", hp:GetStatusBarTexture(), "TOPRIGHT")
	healAbsorb:SetPoint("BOTTOMRIGHT", hp:GetStatusBarTexture(), "BOTTOMRIGHT")
	healAbsorb:SetReverseFill(true)
	b.healAbsorb = healAbsorb

	-- Bouclier d'absorption : bande en bas de la barre de vie
	local absorb = CreateFrame("StatusBar", nil, hp)
	absorb:SetPoint("BOTTOMLEFT")
	absorb:SetPoint("BOTTOMRIGHT")
	absorb:SetHeight(3)
	absorb:SetStatusBarTexture(UI.WHITE) -- la texture doit exister avant d'y poser les rayures
	b.absorb = absorb
	-- Rayures du bouclier : une texture en mosaïque calée sur le remplissage, le jeu la répète à sa taille
	-- (aucun calcul sur la largeur, qui suit une valeur secrète)
	local stripes = Stripes(absorb, LAYER.stripes)
	stripes:Hide()
	b.stripes = stripes
	-- Bouclier plus grand que la vie manquante : trait lumineux au bout de la vie (style « à la suite de la vie »)
	local overAbsorb = hp:CreateTexture(nil, "OVERLAY")
	if not pcall(overAbsorb.SetAtlas, overAbsorb, "RaidFrame-Shield-Overshield") then
		overAbsorb:SetColorTexture(1, 1, 1, 0.9)
	end
	overAbsorb:SetBlendMode("ADD")
	overAbsorb:SetPoint("TOPRIGHT", hp, "TOPRIGHT", 3, 0)
	overAbsorb:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", 3, 0)
	overAbsorb:SetWidth(8)
	overAbsorb:Hide()
	b.overAbsorb = overAbsorb

	-- La part perdue continue sur la mana et l'espace au-dessus (toute la hauteur de la case) : coupée au même bout
	-- de la vie, cachée avec la barre de mana
	local lowArea = CreateFrame("Frame", nil, power)
	lowArea:SetPoint("TOPLEFT", power, "TOPLEFT", 0, 1)
	lowArea:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT")
	-- (le haut de la zone est le bas de la vie : masque jusqu'au coin bas du bout de la vie)
	LostBar(b, power, lowArea, "BOTTOMRIGHT")
	-- le pourcentage de mana au-dessus de la part perdue
	local powerTextHolder = CreateFrame("Frame", nil, power)
	powerTextHolder:SetAllPoints()
	powerTextHolder:SetFrameLevel(b.lostHots[#b.lostHots]:GetFrameLevel() + 1) -- (au-dessus de son trait)
	b.powerText:SetParent(powerTextHolder)

	-- Petits chiffres du bouclier et des soins en route (SetSmallText)
	b.absorbSwitch, b.absorbText = SmallText(top)
	b.incomingSwitch, b.incomingText = SmallText(top)
end

-- Signes d'une case : survol, chef, marqueur, icône centrale, mana basse, menace, dissipation, cible, répartition
function Z.CellSigns(b)
	b.signs = true
	local hp, over, top = b.hp, b.over, b.top
	b.hover = UI.Tex(over, "BORDER", 1, 1, 1, 0.10)
	b.hover:SetAllPoints()
	b.hover:Hide()

	b.leader = top:CreateTexture(nil, "OVERLAY") -- chef de groupe ou assistant
	b.leader:SetPoint("TOPLEFT", 2, -2)
	b.leader:Hide()
	-- Porteur du drapeau (Flag.lua) : à la place et à la taille de la couronne, qu'il cache le temps du port
	b.flag = top:CreateTexture(nil, "OVERLAY")
	b.flag:SetAllPoints(b.leader)
	b.flag:Hide()


	-- Icône centrale : sous l'affaiblissement important (niveau +4) et le contrôle (+5), à la même place (point C) :
	-- une seule alerte se voit, la plus importante
	local alerts = CreateFrame("Frame", nil, over)
	alerts:SetAllPoints()
	alerts:SetFrameLevel(over:GetFrameLevel() + 2)
	b.center = alerts:CreateTexture(nil, "OVERLAY")
	b.center:SetPoint("CENTER")
	b.center:Hide()
	-- Marqueur de raid : au centre lui aussi, sous les alertes (point F, décision de l'auteur du 07/12/2026)
	b.marker = alerts:CreateTexture(nil, "ARTWORK")
	b.marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	b.marker:SetPoint("CENTER")
	b.marker:Hide()

	-- Mana basse d'un soigneur : une boisson, montrée par la courbe du jeu (UpdatePower). Toujours devant la couronne
	-- du chef, sur la même couche : sans sous-niveau, le jeu choisit lequel passe devant (C88)
	b.lowMana = top:CreateTexture(nil, "OVERLAY", nil, 1)
	b.lowMana:SetTexture("Interface\\Icons\\INV_Drink_07")
	b.lowMana:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.lowMana:Hide()

	-- Bordures : rouge (menace), couleur du type (dissipation possible), blanche (ma cible)
	b.threat = UI.Border(over, 1, 1)
	b.threat:SetColor(1, 0.15, 0.15, 1)
	b.threat:Hide()

	-- Barre fine de menace, collée en haut de la vie (réglage)
	b.threatBar = over:CreateTexture(nil, "ARTWORK")
	b.threatBar:SetPoint("TOPLEFT", hp, "TOPLEFT")
	b.threatBar:SetPoint("TOPRIGHT", hp, "TOPRIGHT")
	b.threatBar:SetHeight(2)
	b.threatBar:Hide()
	-- Son halo (réglage « Intensité de la surbrillance ») : sous le trait et un peu au-dessus, en lumière ajoutée
	b.threatGlowDown = over:CreateTexture(nil, "ARTWORK", nil, -1)
	b.threatGlowDown:SetTexture("Interface\\Buttons\\WHITE8x8")
	b.threatGlowDown:SetBlendMode("ADD")
	b.threatGlowDown:SetPoint("TOPLEFT", b.threatBar, "BOTTOMLEFT")
	b.threatGlowDown:SetPoint("TOPRIGHT", b.threatBar, "BOTTOMRIGHT")
	b.threatGlowDown:Hide()
	b.threatGlowUp = over:CreateTexture(nil, "ARTWORK", nil, -1)
	b.threatGlowUp:SetTexture("Interface\\Buttons\\WHITE8x8")
	b.threatGlowUp:SetBlendMode("ADD")
	b.threatGlowUp:SetPoint("BOTTOMLEFT", b.threatBar, "TOPLEFT")
	b.threatGlowUp:SetPoint("BOTTOMRIGHT", b.threatBar, "TOPRIGHT")
	b.threatGlowUp:Hide()
	b.threatGlowClear, b.threatGlowLit = CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0)
	b.dispel = UI.Border(over, 2)
	b.dispel:Hide()
	-- Voile léger de la couleur du type, posé SOUS le nom et la vie : ils restent toujours lisibles
	b.dispel.fill = UI.Tex(over, "ARTWORK", 1, 1, 1, 1)
	b.dispel.fill:SetAllPoints()
	b.dispel.fill:Hide()
	-- Les contours, sous over et ses bordures : sur la case voisine (écart plus petit que le contour), sa bordure et sa
	-- dissipation passent devant ; la menace (over) reste devant le trait noir. Ma cible au-dessus de ma focalisation.
	b.focused = Z.MarkRing(b, b:GetFrameLevel() + 1)
	b.selected = Z.MarkRing(b, b:GetFrameLevel() + 2)

	-- Un de mes joueurs (répartition entre soigneurs) : trait doré au bord gauche de la vie, au-dessus des bordures
	b.assign = top:CreateTexture(nil, "ARTWORK")
	b.assign:SetPoint("TOPLEFT", hp, "TOPLEFT")
	b.assign:SetPoint("BOTTOMLEFT", hp, "BOTTOMLEFT")
	b.assign:Hide()
end

-- Une vraie case préparée d'avance (PrepareCells : un raid entier) naît légère elle aussi, et reçoit le reste à son
-- premier joueur (rend vrai). Permis en combat : rien de sécurisé n'est touché, et les auras de la case ne sont pas replacées.
-- preparing : le jeu prête un joueur aux cases d'un cadre caché le temps de les créer, il leur est repris aussitôt.
function Z.CompleteCell(b)
	if Z.preparing then return false end
	Z.CellNeeds(b, true, true)
	Z.StyleButton(b, b.rows, true)
	return true
end

-- Ajoute à une case légère ce que son prochain dessin montre (Preview.lua) : jamais retiré ensuite
function Z.CellNeeds(b, segments, signs)
	if segments and not b.segments then Z.CellSegments(b) end
	if signs and not b.signs then Z.CellSigns(b) end
end

-- Dissipation possible : contour et voile de la couleur du type (shown = false : rien).
-- Sur une texture, SetVertexColor remplace aussi l'opacité : le voile reçoit donc la sienne ici,
-- sinon il devient opaque et cache la vie.
function Z.ShowDispel(b, shown, r, g, bl, a)
	if shown then
		b.dispel:SetColor(r, g, bl, a)
		-- couleur venue du jeu en donjon : son opacité peut être secrète (aucun calcul permis), elle vaut alors 1
		b.dispel.fill:SetVertexColor(r, g, bl, issecret(a) and Z.DISPEL_VEIL or (a or 1) * Z.DISPEL_VEIL)
	end
	b.dispel:SetShown(shown)
	b.dispel.fill:SetShown(shown)
end

-- Fond et bordure d'un groupe (réglage « groupPanel ») : posé sous les cases, aux couleurs du thème.
-- Sert aux vrais cadres comme au mode test.
local PANEL_OUTSET = 3

function Z.BuildPanel(parent)
	local panel = CreateFrame("Frame", nil, parent)
	panel:SetFrameLevel(parent:GetFrameLevel()) -- les cases, au-dessus, le recouvrent
	panel.bg = UI.Tex(panel, "BACKGROUND")
	panel.bg:SetAllPoints()
	panel.bgRound = UI.RoundTex(panel, "BACKGROUND")
	panel.bgRound:SetAllPoints()
	panel.border = UI.Border(panel, 1)
	panel:Hide()
	return panel
end

-- Place le fond autour de first (coin haut gauche) et last (coin bas droit), puis l'habille
function Z.StylePanel(panel, first, last)
	local theme, rounded = Z:Theme(), db.corners == "ROUND"
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", first, "TOPLEFT", -PANEL_OUTSET, PANEL_OUTSET)
	local corner = last or first
	panel:SetPoint("BOTTOMRIGHT", corner, "BOTTOMRIGHT", PANEL_OUTSET + (corner.petRoom or 0), -PANEL_OUTSET - (corner.petDrop or 0))
	local r, g, bl = theme.bg[1], theme.bg[2], theme.bg[3]
	panel.bg:SetVertexColor(r, g, bl, 0.75)
	panel.bgRound:SetVertexColor(r, g, bl, 0.75)
	panel.bg:SetShown(not rounded)
	panel.bgRound:SetShown(rounded)
	panel.border:SetColor(theme.border[1], theme.border[2], theme.border[3], 0.9)
	panel.border:SetRounded(rounded)
end

-- Une case apparaît ou disparaît : l'étiquette de son groupe suit (pas d'étiquette sur un groupe vide).
-- Un raid qui se forme montre des dizaines de cases d'un coup : les étiquettes sont revues une fois, à l'image suivante.
local MembersChanged
do
	local queued = false
	local function HandlesNow()
		queued = false
		if Z.UpdateHandles then Z:Try("étiquettes des cadres", Z.UpdateHandles) end
	end
	function MembersChanged()
		if queued then return end
		queued = true
		C_Timer.After(0, HandlesNow)
	end
end

-- Soin refusé car hors de vue (réglage « losHint ») : le jeu ne dit pas d'avance qu'un joueur est derrière un
-- pilier, mais il le dit quand il refuse le sort. Lyorune retient la case cliquée (clic ou touche au survol),
-- garde ce lien pendant l'incantation qui suit, et pose un œil au centre de cette case pendant 3 secondes.
-- castCell : la case de l'incantation en cours (ou finie depuis castEndAt). Un nouveau clic pendant l'incantation
-- (sort refusé, clics répétés) ne la change pas.
local LOS_SECONDS, CLICK_WINDOW = 3, 0.5
local clicked, clickedAt, castCell, castEndAt = nil, 0, nil, nil

local function NoteClick(b, button)
	clicked, clickedAt = b, GetTime()
	if db.clickStats then Z:Try("compte des clics", Z.CountClick, Z, button) end -- statistiques de mes clics (Clicks.lua)
end

-- Joueur de la case cliquée dans la même image que ce moment (GetTime ne change pas pendant une image), ou à peine
-- avant : qui reçoit le sort annoncé par le jeu à ce moment (Z.CastReceiver, BuffMemory.lua). Un clic plus tard
-- (pendant l'incantation) ou plus ancien (un clic de ciblage avant une macro) ne compte pas.
local SAME_CLICK = 0.1
function Z.ClickedUnit(at)
	local ago = at - clickedAt
	if clicked and clicked.unit and ago >= 0 and ago <= SAME_CLICK then return clicked.unit end
end

-- Mes incantations : celle qui part juste après un clic sur une case est liée à cette case
local function CastStarted(unit)
	if unit ~= "player" then return end
	castCell = clicked and GetTime() - clickedAt <= CLICK_WINDOW and clicked or nil
	castEndAt = nil
end

local function CastEnded(unit)
	if unit == "player" and castCell and not castEndAt then castEndAt = GetTime() end
end

function Z.MarkOutOfSight(b)
	if not b or not b.unit or not db.losHint then return end
	b.losUntil = GetTime() + LOS_SECONDS
	UpdateCenter(b)
	C_Timer.After(LOS_SECONDS + 0.05, function()
		if b.losUntil and GetTime() >= b.losUntil then
			b.losUntil = nil
			if b.unit then Z:Try("hors de vue", UpdateCenter, b) end
		end
	end)
end

local function OnGameError(_, message)
	if issecret(message) or message ~= SPELL_FAILED_LINE_OF_SIGHT then return end
	local now = GetTime()
	-- refus immédiat (sort instantané ou début d'incantation) : la case cliquée ; sinon, pendant ou à la fin d'une
	-- incantation partie d'un clic : la case de cette incantation
	if clicked and now - clickedAt <= CLICK_WINDOW then
		Z.MarkOutOfSight(clicked)
	elseif castCell and (not castEndAt or now - castEndAt <= CLICK_WINDOW) then
		Z.MarkOutOfSight(castCell)
	end
end

-- Soin canalisé sur un joueur (réglage « channelMark », Pénitence) : la bande des soins en route du jeu ne montre
-- peut-être pas une canalisation. Quand une canalisation part juste après un clic sur une case (même lien que
-- l'œil hors de vue), un trait à la couleur d'accent des cadres se vide sur cette case au rythme de la
-- canalisation : l'objet durée du jeu (lisible en combat), sinon le début et la fin. Aucune quantité inventée.
-- Jamais pour un soin sans cible (Tranquillité, Z.untargetedNames) ni sur un ennemi. Vaut pour toute
-- canalisation : rien d'écrit par classe.
local channelCell

local function ChannelUpdate(mark)
	if mark.finish then mark:SetValue(math.max(0, mark.finish - GetTime())) end
end

local function ChannelMark(b)
	if b.channel then return b.channel end
	local mark = CreateFrame("StatusBar", nil, b.top)
	mark:SetStatusBarTexture(UI.WHITE)
	mark:SetPoint("TOPLEFT", b.hp, "TOPLEFT", 0, 0)
	mark:SetPoint("TOPRIGHT", b.hp, "TOPRIGHT", 0, 0)
	mark:SetHeight(3)
	mark.bg = UI.Tex(mark, "BACKGROUND", 0, 0, 0, 0.6)
	mark.bg:SetAllPoints()
	mark:Hide()
	b.channel = mark
	return mark
end

local function ChannelStopped()
	local b = channelCell
	channelCell = nil
	if b and b.channel then
		b.channel:SetScript("OnUpdate", nil)
		b.channel.finish = nil
		b.channel:Hide()
	end
end

-- Pose (ou remet à jour, update) le trait sur la case de la canalisation qui commence. fake : une fausse case du
-- mode test (Preview.lua) qui a lancé la canalisation sur moi ; pendant le mode test, les vraies cases sont cachées
-- et seul le mode test pose le trait.
local function ChannelStarted(update, fake)
	if not update and not fake and Z.previewActive then return end
	local b = fake or (update and channelCell or clicked)
	if not update then
		ChannelStopped()
		if not db.channelMark or not b or not b:IsVisible() then return end
		if not fake and (not b.unit or GetTime() - clickedAt > CLICK_WINDOW) then return end
	end
	if not b or not (b.unit or b == fake or b.zIndex) then return end
	local _, _, _, startMS, endMS, _, _, spellID = UnitChannelInfo("player")
	if not issecret(spellID) and spellID then
		local name = C_Spell.GetSpellName(spellID)
		if not issecret(name) and name and Z.untargetedNames and Z.untargetedNames[name] then return end
	end
	local enemy = b.unit and UnitCanAttack and UnitCanAttack("player", b.unit)
	if not issecret(enemy) and enemy then return end
	local mark = ChannelMark(b)
	local color = UI.frameAccent
	mark:SetStatusBarColor(color[1], color[2], color[3], 1)
	local duration = UnitChannelDuration and UnitChannelDuration("player")
	local readable = not issecret(startMS) and not issecret(endMS) and startMS and endMS and endMS > startMS
	mark.finish = nil
	mark:SetScript("OnUpdate", nil)
	if duration and mark.SetTimerDuration and Enum.StatusBarInterpolation and Enum.StatusBarTimerDirection then
		mark:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.RemainingTime)
	elseif readable then
		mark.finish = endMS / 1000
		mark:SetMinMaxValues(0, (endMS - startMS) / 1000)
		ChannelUpdate(mark)
		mark:SetScript("OnUpdate", ChannelUpdate) -- seulement le temps de la canalisation, trait visible
	else
		return
	end
	channelCell = b
	mark:Show()
end
Z.ChannelCell = function() return channelCell end -- pour les tests
Z.FakeChannel = function(cell) ChannelStarted(false, cell) end -- mode test : la fausse case de ma canalisation

-- Familier collé à son maître (C26, modèle LyoruneOwnerTemplate de Pets.xml) : le jeu le montre seulement s'il
-- existe, en suivant l'unité que le code sécurisé lui donne. Confié au jeu hors combat seulement : une case créée en
-- plein combat attend la fin du combat (petsAfterCombat).
local petsAfterCombat
local function WatchPet(pet)
	if InCombatLockdown() then petsAfterCombat = true return end
	if db.pets ~= "OFF" and not Z.PetsBelow() then -- (sous le groupe : le cadre « Familiers » les montre, C84)
		RegisterUnitWatch(pet)
	else
		UnregisterUnitWatch(pet)
		pet:Hide()
	end
end
Z:On("PLAYER_REGEN_ENABLED", function()
	if not petsAfterCombat then return end
	petsAfterCombat = false
	for _, b in ipairs(buttons) do
		if b.owner then WatchPet(b) end
	end
end)

-- Création d'une case : le jeu crée le bouton sécurisé, Lyorune l'habille.
local function InitButton(h, name)
	local b = _G[name]
	if not b or b.hp then return end
	buttons[#buttons + 1] = b
	if h and h.def and h.def.key == "pets" then b.isPet = true end -- colonne des familiers du raid
	Z.BuildVisuals(b, true) -- complétée à son premier joueur (Z.CompleteCell)

	b:SetScript("OnEvent", OnEvent)
	b:HookScript("OnAttributeChanged", OnAttributeChanged)
	if b.owner then -- avant UpdateAll : ses événements d'abord
		b:HookScript("OnShow", PetShown)
		b:HookScript("OnHide", PetHidden)
	elseif b.isPet then -- cadre « Familiers » : sous le groupe, la pile se replace (Buffs.lua, C84)
		local function Moved() if Z.PetMoved then Z.PetMoved() end end
		b:HookScript("OnShow", Moved)
		b:HookScript("OnHide", Moved)
	end
	b:HookScript("OnShow", ShownAgain)
	b:HookScript("OnShow", MembersChanged)
	b:HookScript("OnHide", MembersChanged)
	b:HookScript("OnEnter", OnEnter)
	b:HookScript("OnLeave", OnLeave)
	b:HookScript("OnClick", NoteClick) -- après le clic, sans toucher au sort lancé

	b.realName = true -- (le nom vient du jeu, jamais d'une traduction : police de Z.NameFont)
	Style(b)
	ClickModeFor(b)
	Z:RegisterExternalClicks(b)
	OnAttributeChanged(b, "unit", b:GetAttribute("unit"))

	local pet = b.zPet -- sa case de familier, si le cadre en porte (cadre « Groupe », Pets.xml)
	if pet and not pet.hp then
		pet.isPet, pet.owner = true, b
		b.petCell = pet
		if pet.SetIgnoreParentAlpha then pet:SetIgnoreParentAlpha(true) end -- sa portée, pas celle de son maître
		InitButton(h, pet:GetName())
		WatchPet(pet)
	end
end

----------------------------------------------------------------------------------------------------
-- Les cadres. Chacun est un en-tête sécurisé du jeu, qui crée et range une case par joueur, même en plein
-- combat (aucun calcul de placement côté addon).
--   Seul ou en groupe : un seul cadre, « Groupe ».
--   En raid : un cadre par groupe (1 à 8), ou par rôle en rangement par rôle, chacun avec son étiquette.
-- Le jeu choisit lui-même lesquels afficher (règle de visibilité), même si le raid se forme en plein combat.
-- Les étiquettes servent de poignées : n'importe quel numéro de groupe déplace tout le cadre principal.
----------------------------------------------------------------------------------------------------
local RAID_GROUPS = 8
local LABEL_SPACE = 14 -- place gardée au-dessus des cases pour les étiquettes
-- Place de l'étiquette, si elle est montrée (réglage, ou déplacement libre)
function Z.LabelSpace() return (db.showGroupLabels or db.lockMode == "FREE") and LABEL_SPACE or 0 end
-- Écart entre le bas du groupe et les familiers posés dessous (Z.PetsBelow, C84) : un fond de groupe ne touche pas
-- l'autre, l'étiquette « Familiers » a sa place. Lu aussi par le mode test et la pile sous les cases (Buffs.lua).
function Z.PetsBelowGap()
	return db.spacing + (db.groupPanel and 2 * PANEL_OUTSET or 0) + Z.LabelSpace()
end

-- Retour à la ligne des grands raids (rangement par groupe) : nombre de groupes par rangée, nil si tous se suivent
function Z.GroupWrap()
	return db.layout == "GROUP" and db.groupWrap > 0 and db.groupWrap or nil
end

-- Place d'un groupe de raid qui a son rang (rank : 0 pour le premier), depuis le coin du premier : à droite, puis vers
-- le bas. Chaque rangée garde la place de groupes complets : un joueur qui arrive en combat ne couvre donc personne.
-- « label » : hauteur gardée au-dessus de chaque groupe. Lu aussi par le mode test et la miniature de l'Accueil.
function Z.GroupSpot(rank, width, height, label)
	local wrap = Z.GroupWrap() or RAID_GROUPS
	local line, place = math.floor(rank / wrap), rank % wrap
	local panel = db.groupPanel and 2 * PANEL_OUTSET or 0
	local stepX, stepY = width + db.spacing + Z.SideRoom(width, height), height + db.spacing
	if db.horizontal then return line * (5 * stepX + panel), place * (stepY + panel + label) end
	return place * (stepX + panel), line * (5 * stepY + panel + label)
end

-- Plus haut groupe de raid occupé, au moins « last »
function Z.HighestGroup(last)
	for i = 1, GetRaidRosterInfo and IsInRaid() and GetNumGroupMembers() or 0 do
		local _, _, group = GetRaidRosterInfo(i)
		if group and not Z.IsSecret(group) then last = math.max(last, group) end
	end
	return last
end

-- Groupes en lignes : rang du premier groupe de la dernière rangée utile (les familiers du raid passent après elle).
-- last : nombre de groupes (mode test, miniature) ; sinon ceux de mon raid : la taille au-dessus de l'effectif ou de
-- celle prévue par l'instance (un joueur qui arrive en combat a sa place), ou le plus haut groupe occupé.
function Z.LastWrap(last)
	local wrap = Z.GroupWrap()
	if not wrap then return 0 end
	if not last then
		local count = math.max(IsInRaid() and GetNumGroupMembers() or 0, Z.InstanceSize() or 0)
		last = RAID_GROUPS
		for _, size in ipairs(Z.groupSizes) do
			if size > 5 and size >= count then last = math.min(last, math.ceil(size / 5)) end
		end
		last = Z.HighestGroup(last)
	end
	return math.floor((last - 1) / wrap) * wrap
end

-- Familiers du raid en lignes : la dernière rangée utile a changé depuis la dernière disposition
local petsWrap = 0
local function WrapMoved()
	return db.horizontal and db.pets == "RAID" and IsInRaid() and Z.LastWrap() ~= petsWrap
end

local frameDefs = {
	{ key = "main", name = "LyoruneHeader", template = "SecureGroupHeaderTemplate", pos = "pos", label = "Groupe" },
}
for i = 1, RAID_GROUPS do
	frameDefs[#frameDefs + 1] = { key = "raid" .. i, raid = i, name = "LyoruneRaid" .. i, template = "SecureGroupHeaderTemplate", pos = "pos" }
end
frameDefs[#frameDefs + 1] = { key = "tanks", name = "LyoruneTanks", template = "SecureGroupHeaderTemplate", pos = "tankPos", label = "Tanks", option = "showTanks", always = true }
-- Joueurs épinglés : un en-tête du jeu qui ne montre que les noms de la liste (attribut « nameList »). Le jeu
-- range lui-même ces joueurs quand ils rejoignent le groupe, même en combat ; la liste ne change que hors combat.
frameDefs[#frameDefs + 1] = { key = "pinned", name = "LyorunePinned", template = "SecureGroupHeaderTemplate", pos = "pinnedPos", label = "Épinglés", always = true }
-- Familiers (C26) : seul ou en groupe, chacun est collé à son maître (Pets.xml). En raid, une colonne
-- « Familiers » collée à droite des groupes (sous la première ligne si les groupes sont en lignes), qui les suit :
-- son étiquette déplace tout le cadre principal.
frameDefs[#frameDefs + 1] = { key = "pets", name = "LyorunePets", template = "SecureGroupPetHeaderTemplate", pos = "pos", label = "Familiers" }
-- Cadre « Cible » (#25) : quatre cases fixes, chacune avec son interrupteur. Ce n'est pas un en-tête de groupe :
-- Lyorune crée lui-même les quatre boutons sécurisés, et le jeu les montre ou les cache selon que l'unité existe.
frameDefs[#frameDefs + 1] = { key = "extra", extra = true, name = "LyoruneExtra", template = "SecureHandlerStateTemplate", pos = "extraPos", label = "Cible", always = true }
local EXTRA_SLOTS = {
	{ unit = "target", option = "showTarget" },
	{ unit = "targettarget", option = "showTargetTarget" }, -- aucun événement du jeu pour elle : revue avec la portée
	{ unit = "focus", option = "showFocus" },
	{ unit = "focustarget", option = "showFocusTarget" }, -- comme la cible de ma cible : revue avec la portée
}
local extraButtons = {}
Z.extraButtons = extraButtons -- rangées à leur place, avec des trous (Clicks.lua : leur rang choisi)

local raidHeaders = {}
local anchors = {}   -- un point d'attache invisible par position enregistrée (cadre principal, tanks, épinglés...)
local unlockNote     -- mention discrète « déverrouillé »

-- La première ligne nomme Lyorune : le jeu la cite si ce code échoue, et le journal d'erreurs la reconnaît.
local CONFIG_SNIPPET = [[-- Lyorune
	local header = self:GetParent()
	self:SetWidth(header:GetAttribute("z-width"))
	self:SetHeight(header:GetAttribute("z-height"))
	self:SetAttribute("*type1", "target")
	self:SetAttribute("*type2", "togglemenu")
	self:SetAttribute("toggleForVehicle", true)
	self:SetAttribute("ping-receiver", header:GetAttribute("z-ping"))
	local pet -- case du familier collée à droite, ou dessous en lignes (cadre « Groupe », Pets.xml)
	local kids = newtable(self:GetChildren())
	for i = 1, #kids do
		if kids[i]:GetAttribute("z-pet") then pet = kids[i] end
	end
	if pet then
		pet:SetWidth(header:GetAttribute("z-petwidth") or 30)
		pet:SetHeight(header:GetAttribute("z-petheight") or 16)
		pet:ClearAllPoints()
		if header:GetAttribute("z-petbelow") then
			pet:SetPoint("TOP", self, "BOTTOM", 0, -(header:GetAttribute("z-petgap") or 0))
		else
			pet:SetPoint("LEFT", self, "RIGHT", header:GetAttribute("z-petgap") or 0, 0)
		end
		pet:SetAttribute("*type1", "target")
		pet:SetAttribute("*type2", "togglemenu")
	end
	for i = 1, header:GetAttribute("z-count") or 0 do
		self:SetAttribute(header:GetAttribute("z-key" .. i), header:GetAttribute("z-value" .. i))
		if pet then pet:SetAttribute(header:GetAttribute("z-key" .. i), header:GetAttribute("z-value" .. i)) end
	end
	header:CallMethod("InitButton", self:GetName())
]]
-- Attention : dans ce code, le jeu refuse tout attribut dont le nom commence par « _ » (erreur « Invalid attribute
-- name », et plus aucune case n'est créée). Les attributs _onenter et _onleave des nouvelles cases passent donc par
-- la liste « _initialAttributeNames » de l'en-tête, que le jeu recopie lui-même (voir CreateHeader et Clicks.lua).

----------------------------------------------------------------------------------------------------
-- Verrou : libre, verrouillé, ou déplaçable en maintenant Alt, Ctrl ou Maj. Jamais en combat.
----------------------------------------------------------------------------------------------------
local MODIFIERS = { ALT = "IsAltKeyDown", CTRL = "IsControlKeyDown", SHIFT = "IsShiftKeyDown" }
local MODIFIER_NAMES = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Maj" }

local function CanMove()
	if InCombatLockdown() then return false end
	if db.lockMode == "FREE" then return true end
	local check = MODIFIERS[db.lockMode]
	return check and _G[check]() or false
end

-- Le jeu montre toujours ses cases à la suite, de la première à la dernière occupée : la première suffit
local function Occupied(h)
	local child = h:GetAttribute("child1")
	return child ~= nil and child:IsShown()
end

-- Étiquette d'un cadre : visible si l'option est cochée, ou le temps de déplacer les cadres
local function UpdateHandle(h)
	local handle = h.handle
	local movable = CanMove()
	local wanted = (db.showGroupLabels or movable) and h.labelText ~= nil
	local occupied = Occupied(h)
	if wanted and not h.def.always then wanted = occupied end
	handle:SetShown(wanted)
	h.panel:SetShown(db.groupPanel and occupied)
	handle:EnableMouse(db.lockMode ~= "LOCKED")
	handle.line:SetShown(movable)
end

local function UpdateHandles()
	if not db then return end
	local mainShown = false
	for _, h in ipairs(Z.headers) do
		UpdateHandle(h)
		if h.def.pos == "pos" and h.handle:IsVisible() then mainShown = true end
	end
	if unlockNote then
		unlockNote:SetShown(mainShown and db.lockMode == "FREE" and not InCombatLockdown() and not Z.previewActive)
	end
end
Z.UpdateHandles = UpdateHandles

local function GetAnchor(key)
	local anchor = anchors[key]
	if not anchor then
		anchor = CreateFrame("Frame", nil, UIParent)
		anchor:SetSize(1, 1)
		anchor:SetMovable(true)
		anchor:SetClampedToScreen(true)
		anchors[key] = anchor
	end
	return anchor
end

local function CreateHandle(h, def)
	local handle = CreateFrame("Frame", def.name .. "Label", h)
	handle:SetHeight(12)
	handle:SetPoint("BOTTOMLEFT", h, "TOPLEFT", 0, 2)
	handle.text = UI.Text(handle, 10)
	handle.text:SetAllPoints()
	handle.text:SetWordWrap(false)
	handle.text:SetTextColor(UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3])
	handle.line = UI.Tex(handle, "ARTWORK", UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3], 0.6) -- souligné : déplaçable
	handle.line:SetPoint("BOTTOMLEFT", 6, -1)
	handle.line:SetPoint("BOTTOMRIGHT", -6, -1)
	handle.line:SetHeight(1)
	Z.MakeDragHandle(handle, def.pos, function() return h.labelText or "" end)
	handle:Hide()
	return handle
end

-- Fin d'un glissement : les cadres restent où ils sont, leur place est gardée. C93 : sans fin, les cadres
-- suivaient la souris sans arrêt (champ de bataille). Elle vient aussi quand la poignée se cache en plein glissement
-- (groupe qui change ; seulement celle qui glisse, plusieurs déplacent la même position), quand le bouton de la souris est lâché ailleurs, et au début d'un combat, juste avant que le
-- jeu verrouille les cadres (PLAYER_REGEN_DISABLED, juste dessous). En combat, plus rien n'est permis.
function Z.StopDrag(pos)
	local anchor = anchors[pos]
	if not (anchor and anchor.moving) or InCombatLockdown() then return end -- glissement refusé : rien à arrêter
	anchor.moving, anchor.mover = false, nil
	anchor:SetScript("OnUpdate", nil)
	anchor:StopMovingOrSizing()
	local point, _, _, x, y = anchor:GetPoint(1)
	Z.char[pos] = { point, x, y }
	if Z.QueueBuffPanel then Z:QueueBuffPanel() end -- les buffs manquants collés aux cadres suivent
	if Z.PlaceCooldowns then Z.PlaceCooldowns() end -- le reste de la pile aussi, même sans buff manquant (C100)
end

-- le combat commence : le jeu prévient juste avant de verrouiller les cadres, le glissement s'arrête là
Z:On("PLAYER_REGEN_DISABLED", function() for key in pairs(anchors) do Z.StopDrag(key) end end)

-- Rend un cadre (étiquette « Groupe », bandeau du mode test) capable de déplacer une position enregistrée,
-- selon le verrou choisi (libre, verrouillé, ou avec Alt, Ctrl ou Maj). title() donne le titre de l'infobulle.
function Z.MakeDragHandle(handle, pos, title)
	handle:RegisterForDrag("LeftButton")
	local function stop() Z.StopDrag(pos) end
	-- pendant le glissement seulement : le bouton gauche lâché sans que le jeu prévienne la poignée
	local function watch() if not IsMouseButtonDown("LeftButton") then stop() end end
	handle:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return Z:Print(L["impossible de déplacer les cadres en combat."]) end
		if not CanMove() then return end
		local anchor = anchors[pos]
		anchor.moving, anchor.mover = true, self
		anchor:StartMoving()
		anchor:SetScript("OnUpdate", watch)
	end)
	handle:SetScript("OnDragStop", stop)
	-- la poignée d'un autre groupe qui se cache ne coupe pas le glissement en cours
	handle:SetScript("OnHide", function(self) if anchors[pos].mover == self then stop() end end)
	handle:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" and db.labelOptions then Z:ToggleOptions() end
	end)
	handle:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(title(), UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3])
		if db.lockMode == "FREE" then
			GameTooltip:AddLine(L["Glisser : déplacer les cadres"], 1, 1, 1)
		elseif MODIFIERS[db.lockMode] then
			GameTooltip:AddLine(L["Maintenir %s et glisser : déplacer les cadres"]:format(L[MODIFIER_NAMES[db.lockMode]]), 1, 1, 1)
		end
		if db.labelOptions then GameTooltip:AddLine(L["Clic droit : options"], 1, 1, 1) end
		GameTooltip:Show()
	end)
	handle:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function CreateHeader(def)
	local h = CreateFrame("Frame", def.name, UIParent, def.template)
	h:Hide() -- on règle tout avant d'afficher : les cases sont créées au premier affichage
	h.def = def
	h.labelText = def.label and L[def.label]
	h.handle = CreateHandle(h, def)
	h.panel = Z.BuildPanel(h)
	GetAnchor(def.pos)
	-- Une erreur pendant l'habillage d'une case est écrite au journal, même si un autre addon a pris la main
	-- sur le gestionnaire d'erreurs du jeu.
	h.InitButton = function(self, name) Z:Try("habillage d'une case", InitButton, self, name) end
	h:HookScript("OnShow", UpdateHandles)
	h:HookScript("OnHide", UpdateHandles)
	Z.headers[#Z.headers + 1] = h
	if def.extra then return h end -- ses cases sont créées à la première demande (LayoutExtra)
	-- Les cases du cadre « Groupe » portent la case de leur familier (Pets.xml)
	local owner = def.key == "main" and ",LyoruneOwnerTemplate" or ""
	h:SetAttribute("template", "SecureUnitButtonTemplate,SecureHandlerEnterLeaveTemplate" .. PING_TEMPLATE .. owner)
	h:SetAttribute("showPlayer", true)
	h:SetAttribute("showParty", not def.raid and def.key ~= "pets") -- familiers hors raid : collés à leur maître
	h:SetAttribute("showRaid", def.key ~= "main") -- en raid, les cadres par groupe prennent le relais
	h:SetAttribute("sortMethod", "INDEX")
	h:SetAttribute("initialConfigFunction", CONFIG_SNIPPET)
	h:SetAttribute("_initialAttributeNames", "_onenter,_onleave")
	h:SetAttribute("_initialAttribute-_onenter", "self:ClearBindings()")
	h:SetAttribute("_initialAttribute-_onleave", "self:ClearBindings()")
	if def.key == "tanks" then h:SetAttribute("roleFilter", "TANK") end
	if def.raid then
		raidHeaders[def.raid] = h
		-- Un groupe vide ne prend aucune place (sinon le jeu lui laisse celle d'une case) : les groupes suivants et la
		-- colonne des familiers se collent aux groupes remplis
		h:SetAttribute("minWidth", 0.1)
		h:SetAttribute("minHeight", 0.1)
	end
	return h
end

-- Quand afficher un cadre. La règle est confiée au jeu, qui l'applique seul, même en plein combat :
-- Lyorune n'a donc jamais à afficher ou masquer un cadre pendant un combat (le jeu le lui interdirait).
-- En mode test, les vrais cadres reviennent d'eux-mêmes si un combat commence.
local function VisibilityRule(def)
	if Z.framesHidden then return "hide" end -- masqués par le joueur (raccourci ou /lyorune cadres), même en combat
	if db.raidOnly and def.key == "main" then return "hide" end -- « En raid seulement »
	local combat = Z.previewActive or db.visibility == "COMBAT"
	if def.key == "pets" and Z.PetsBelow() then -- (sous le groupe de cinq, C84 : comme le cadre « Groupe »)
		return combat and "[group:raid] hide; [combat] show; hide" or "[group:raid] hide; show"
	elseif def.raid or def.key == "pets" then
		return combat and "[group:raid,combat] show; hide" or "[group:raid] show; hide"
	elseif def.key == "main" then
		return combat and "[group:raid] hide; [combat] show; hide" or "[group:raid] hide; show"
	end
	return combat and "[combat] show; hide" or "show"
end

-- Cadre « Cible » : seules les cases cochées prennent une place, côte à côte (en lignes) ou l'une sous l'autre.
-- Chaque case cochée est confiée au jeu (RegisterUnitWatch) : il la montre quand l'unité existe, même en combat.
-- Renvoie true si au moins une case est cochée.
-- Une case du cadre « Cible », créée hors combat la première fois qu'elle est cochée. Mêmes réglages que les cases
-- du jeu (CONFIG_SNIPPET) : clic gauche cible, clic droit menu, puis mes clics (Z:ApplyClicks).
local function CreateExtraButton(h, i)
	local b = CreateFrame("Button", h.def.name .. i, h, "SecureUnitButtonTemplate,SecureHandlerEnterLeaveTemplate" .. PING_TEMPLATE)
	b.extra = true
	b:SetAttribute("*type1", "target")
	b:SetAttribute("*type2", "togglemenu")
	b:Hide()
	h:SetAttribute("child" .. i, b) -- comme un en-tête : l'étiquette et le diagnostic retrouvent ses cases
	extraButtons[i] = b
	h:InitButton(b:GetName())
	b:SetAttribute("unit", EXTRA_SLOTS[i].unit)
	if Z.ApplyClicks then Z:ApplyClicks() end
	return b
end

local function LayoutExtra(h, width, height)
	local count, step = 0, width + db.spacing + Z.SideRoom() -- (en ligne : après les icônes hors de la case)
	for i, slot in ipairs(EXTRA_SLOTS) do
		local b = extraButtons[i]
		if db[slot.option] then
			b = b or CreateExtraButton(h, i)
			b:ClearAllPoints()
			b:SetSize(width, height)
			local x, y = 0, 0
			if db.horizontal then x = count * step else y = -count * (height + db.spacing) end
			b:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
			RegisterUnitWatch(b)
			count = count + 1
		elseif b then -- décochée : le jeu ne la montre plus
			UnregisterUnitWatch(b)
			b:Hide()
		end
	end
	local across = math.max(count, 1)
	if db.horizontal then
		h:SetSize(across * step - db.spacing - Z.SideRoom(), height)
	else
		h:SetSize(width, across * height + (across - 1) * db.spacing)
	end
	return count > 0
end

-- Toutes les classes du jeu, dans l'ordre du jeu : lues au jeu lui-même, une classe ajoutée est donc rangée
-- sans rien changer ici. Le jeu ne montre pas un joueur dont la classe manque à la liste : elle doit être complète.
local classOrder
local function ClassOrder()
	if classOrder then return classOrder end
	local list, seen = {}, {}
	local function add(class)
		if class and not seen[class] then seen[class] = true; list[#list + 1] = class end
	end
	for i = 1, (GetNumClasses and GetNumClasses() or 0) do add(select(2, GetClassInfo(i))) end
	for _, class in ipairs(CLASS_SORT_ORDER or {}) do add(class) end
	for class in pairs(Z.dispelSpells or {}) do add(class) end -- classes décrites dans Data.lua
	classOrder = table.concat(list, ",")
	return classOrder
end
Z.ClassOrder = ClassOrder

-- Ordre des joueurs dans un cadre, confié au jeu : il le tient à jour seul, même en plein combat.
-- groupBy et groupingOrder rangent d'abord par paquets (groupe, rôle ou classe), sortMethod trie dans chaque paquet.
local function ApplySort(h, groupBy, groupingOrder)
	local sort = db.sortOrder
	if sort == "CLASS" and not groupBy then groupBy, groupingOrder = "CLASS", ClassOrder() end
	h:SetAttribute("groupBy", groupBy)
	h:SetAttribute("groupingOrder", groupingOrder)
	h:SetAttribute("sortMethod", sort == "INDEX" and "INDEX" or "NAME")
end

-- Réglages d'un cadre (taille, tri, filtres, sens) : appelée pendant que le cadre du jeu attend (_ignore).
-- Renvoie true si le cadre doit être affiché.
local function HeaderAttributes(h, width, height, petWidth, petHeight, grid, perColumn, roles)
	local def = h.def
	local enabled = not def.option or db[def.option]
	if def.extra then enabled = LayoutExtra(h, width, height) end
	if def.label then h.labelText = L[def.label] end -- suit le changement de langue
	local pets = def.key == "pets"
	h:SetAttribute("z-width", pets and petWidth or width)
	h:SetAttribute("z-height", pets and petHeight or height)
	h:SetAttribute("z-petwidth", petWidth) -- case du familier en face de son maître (cadre « Groupe », CONFIG_SNIPPET)
	h:SetAttribute("z-petheight", petHeight)
	h:SetAttribute("z-petgap", Z.PetOffset())
	h:SetAttribute("z-petbelow", db.horizontal or nil)
	-- « Groupe » ne montre jamais plus de 5 joueurs : pas de colonnes en trop, donc pas de cases en trop
	h:SetAttribute("maxColumns", math.ceil((def.key == "main" and 5 or 40) / perColumn))
	if def.key == "main" then
		if db.layout == "ROLE" then -- le rôle d'abord ; « par classe » devient alors « par nom » dans chaque rôle
			ApplySort(h, "ASSIGNEDROLE", db.roleOrder .. ",NONE")
		elseif db.sortOrder == "INDEX" then
			ApplySort(h, "GROUP", "1,2,3,4,5,6,7,8")
		else
			ApplySort(h)
		end
		h:SetAttribute("showSolo", db.showSolo)
	elseif def.raid then
		if grid then -- une seule grille pour tout le raid : le premier cadre prend tout le monde
			enabled = def.raid == 1
			h:SetAttribute("roleFilter", nil)
			h:SetAttribute("groupFilter", "1,2,3,4,5,6,7,8")
			if db.sortOrder == "INDEX" then ApplySort(h, "GROUP", "1,2,3,4,5,6,7,8") else ApplySort(h) end
			h.labelText = L["Raid"]
		elseif roles then -- tout le raid dans le premier cadre, en colonnes de 5 comme un groupe, rangé par rôle dans
			-- l'ordre choisi (demande de l'auteur, 08/12/2026 : même forme que par groupe, plus un bloc par rôle)
			enabled = def.raid == 1
			h:SetAttribute("roleFilter", nil)
			h:SetAttribute("groupFilter", "1,2,3,4,5,6,7,8")
			ApplySort(h, "ASSIGNEDROLE", table.concat(roles, ","))
			h.labelText = L["Raid"]
		else
			h:SetAttribute("roleFilter", nil)
			h:SetAttribute("groupFilter", tostring(def.raid))
			h:SetAttribute("maxColumns", 1)
			ApplySort(h)
			h.labelText = L["Groupe %d"]:format(def.raid)
		end
	elseif def.key == "pets" then -- dans l'ordre des groupes de leurs maîtres, tenu à jour par le jeu même en combat
		local below = Z.PetsBelow() -- (C84 : en groupe de cinq, sous la colonne du groupe)
		enabled = db.pets == "RAID" or below
		h:SetAttribute("showParty", below)
		h:SetAttribute("showSolo", below and db.showSolo or nil)
		h:SetAttribute("groupBy", "GROUP")
		h:SetAttribute("groupingOrder", "1,2,3,4,5,6,7,8")
		h:SetAttribute("sortMethod", "INDEX")
	elseif def.key == "tanks" then
		ApplySort(h)
	elseif def.key == "pinned" then
		local names = Z:PinnedList()
		enabled = db.showPinned and #names > 0
		h:SetAttribute("groupFilter", nil)
		h:SetAttribute("roleFilter", nil)
		h:SetAttribute("nameList", table.concat(names, ","))
		ApplySort(h)
	end
	h:SetAttribute("z-ping", db.pingCells or nil) -- cases créées plus tard, même en combat (CONFIG_SNIPPET)
	-- Familiers : leur place à droite de chaque joueur du cadre « Groupe », ou dessous en lignes
	local petRoom, petDrop = 0, 0
	if def.key == "main" then petRoom, petDrop = Z.PetRoom() end
	-- Icônes hors de la case : à droite de chaque case, les cases voisines s'écartent d'autant
	local side = pets and Z.SideRoom(petWidth, petHeight) or Z.SideRoom()
	if petRoom == 0 then petRoom = side end -- (la place des familiers compte déjà celle des icônes)
	h.petRoom, h.petDrop = petRoom, petDrop -- au-delà du bord du cadre (fond de groupe)
	if db.horizontal then
		h:SetAttribute("point", "LEFT")
		h:SetAttribute("xOffset", db.spacing + side)
		h:SetAttribute("yOffset", 0)
		h:SetAttribute("columnAnchorPoint", "TOP")
		-- colonne des familiers du raid : chaque rangée à la hauteur d'une ligne de joueurs
		h:SetAttribute("columnSpacing", db.spacing + petDrop + (pets and height - petHeight or 0))
	else
		h:SetAttribute("point", "TOP")
		h:SetAttribute("xOffset", 0)
		-- colonne des familiers du raid : chacun à la hauteur d'une ligne de joueurs (sous le groupe : serrés, C84)
		h:SetAttribute("yOffset", -db.spacing - ((pets and not Z.PetsBelow()) and height - petHeight or 0))
		h:SetAttribute("columnAnchorPoint", "LEFT")
		h:SetAttribute("columnSpacing", db.spacing + petRoom)
	end
	h:SetAttribute("unitsPerColumn", perColumn) -- 5 par groupe, ou la taille choisie en grille
	return enabled
end

-- Nombre de cases qu'un cadre peut avoir à montrer dans la disposition choisie. Le jeu crée une case quand un joueur
-- arrive ; en combat, cette création est refusée (« action bloquée ») et le joueur reste sans case jusqu'à la fin du
-- combat. Toutes ces cases sont donc créées d'avance, hors combat : 5 pour « Groupe » et pour un groupe de raid, une
-- par nom épinglé, un raid entier pour la grille, un rôle, les tanks et les familiers.
local function CellsNeeded(def, grid, roles)
	if def.key == "main" or (def.raid and not grid and not roles) then return 5 end
	if def.key == "pinned" then return #Z:PinnedList() end
	if def.key == "pets" and Z.PetsBelow() then return 5 end -- (sous le groupe de cinq, C84 : en raid, 40)
	return MAX_RAID_MEMBERS or 40
end

-- Crée d'avance les cases d'un cadre visible ou caché : le jeu en prépare autant que de places quand la liste des
-- joueurs commence avant le premier (startingIndex négatif), puis le cadre revient à la normale. Rien n'est noté :
-- si l'interface était masquée (Alt+Z) ou si le jeu a refusé, les cases manquent encore et le prochain réglage
-- recommence. Renvoie true si le cadre visible vient d'être replacé.
local function PrepareCells(h, count)
	if count < 1 or InCombatLockdown() or h:GetAttribute("child" .. count) then return end
	local hidden = not h:IsShown()
	Z.preparing = hidden -- (ces cases restent légères : Z.CompleteCell)
	local ok, err = pcall(function()
		h:SetAttribute("startingIndex", 1 - count) -- cadre visible : le jeu crée les cases tout de suite
		if hidden then h:Show() end -- cadre caché : il les crée en s'affichant
	end)
	local back, why = pcall(function()
		-- toujours, même après une erreur : sinon le cadre resterait vide (le jeu range alors les joueurs du groupe)
		h:SetAttribute("startingIndex", 1)
		if not hidden then return end
		h:Hide()
		-- cadre caché : ses cases gardaient les joueurs du groupe et écoutaient leurs événements pour rien ;
		-- le jeu leur redonne un joueur quand le cadre apparaît
		local index, child = 1, h:GetAttribute("child1")
		while child do
			child:SetAttribute("unit", nil)
			index = index + 1
			child = h:GetAttribute("child" .. index)
		end
	end)
	Z.preparing = nil -- (même après une erreur : sinon plus aucune case ne se compléterait)
	if not (ok and back) then error(not ok and err or why, 0) end
	return not hidden
end

-- Cadres montrés en combat seulement : leurs cases reçoivent leur premier joueur dans l'image où le combat commence.
-- Elles sont complétées d'avance, hors combat, une par image, dans la limite du groupe ; les autres attendent leur joueur.
function Z.ReadyCells()
	if Z.readying or db.visibility ~= "COMBAT" or Z.framesHidden then return end
	local raid, members = IsInRaid(), math.max(1, GetNumGroupMembers() or 0)
	local function Next()
		for _, h in ipairs(Z.headers) do
			local key = h.def.key
			local count = math.min(h.cellsAhead or 0, members)
			if key == "main" and (raid or db.raidOnly) or (h.def.raid or key == "pets" and not Z.PetsBelow()) and not raid then count = 0 end
			if key == "tanks" then count = math.min(count, 5) end
			for i = 1, count do
				local b = h:GetAttribute("child" .. i)
				if b and b.hp and not b.segments then return b end
			end
		end
	end
	local function Step()
		Z.readying = nil
		local b = not InCombatLockdown() and Next()
		if not b or not Z.CompleteCell(b) then return end
		Z.readying = true
		C_Timer.After(0, Step)
	end
	Z.readying = true
	C_Timer.After(0, Step)
end
Z:OnRosterSettled(function() Z.ReadyCells() end)
Z:On("PLAYER_REGEN_ENABLED", function() Z.ReadyCells() end)

-- Disposition de tous les cadres (C17). Un cadre de groupe du jeu replace toutes ses cases à chaque réglage
-- changé tant qu'il est visible : avec une vingtaine de réglages par cadre et 40 joueurs, l'interface gelait, et un
-- cadre de raid sans filtre le temps d'un réglage montrait tout le raid. Chaque cadre attend donc la fin de ses
-- réglages (_ignore), puis se replace une seule fois. Les cases ne perdent jamais leur place : elles ne sont
-- détachées que pendant cette attente, et le replacement a lieu même si un réglage échoue.
local layoutWave = 0
-- (la place des icônes hors de la case, Z.SideRoom, calculée une fois par taille de case pour tout le passage)
local function ApplyLayout()
	if Z.SideRoomPass(ApplyLayout) then return end
	local width, height = Z.CellSize()
	local petWidth, petHeight = Z.PetSize()
	for _, b in ipairs(buttons) do
		if b.isPet then b:SetSize(petWidth, petHeight) else b:SetSize(width, height) end
		-- (pas sur un familier collé : son modèle n'est pas du type « signal » du jeu)
		if PING_TEMPLATE ~= "" and not b.owner then b:SetAttribute("ping-receiver", db.pingCells or nil) end
		if b.owner then -- familier collé à son maître (C26)
			Z.PlacePet(b, b.owner)
			WatchPet(b)
		end
	end
	local gap = Z.LabelSpace()
	local side = Z.SideRoom() -- icônes hors de la case, à droite de chaque case
	local grid = db.layout == "GRID"
	local perColumn = grid and db.gridSize or 5
	local wrap = Z.GroupWrap()
	petsWrap = Z.LastWrap()
	local roles
	if db.layout == "ROLE" then
		roles = {}
		for role in (db.roleOrder .. ",NONE"):gmatch("[^,]+") do roles[#roles + 1] = role end
	end

	for key, anchor in pairs(anchors) do
		local pos = Z.char[key]
		anchor:ClearAllPoints()
		anchor:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
	end

	layoutWave = layoutWave + 1
	local lastRaid -- dernier cadre de raid affiché : la colonne des familiers se colle à sa droite
	local mainHeader -- cadre « Groupe » : les familiers passent dessous (Z.PetsBelow, C84)
	for _, h in ipairs(Z.headers) do
		local def = h.def
		local wasShown = h:IsVisible()
		h:SetAttribute("_ignore", true)
		-- Le jeu repose ses cases sans retirer leurs anciennes ancres : détachées ici, pendant l'attente, pour qu'un
		-- changement de sens (lignes ou colonnes) ne laisse pas deux ancres contraires
		local i, child = 1, h:GetAttribute("child1")
		while child do
			child:ClearAllPoints()
			i = i + 1
			child = h:GetAttribute("child" .. i)
		end
		local enabled = false
		Z:Try("disposition du cadre " .. tostring(def.key), function()
			enabled = HeaderAttributes(h, width, height, petWidth, petHeight, grid, perColumn, roles)
		end)
		h:SetAttribute("_ignore", nil)

		-- Placement : les cadres de raid se suivent ; un groupe vide ne laisse pas de trou, sauf si chaque groupe
		-- garde sa place : il est alors posé à son rang, que les groupes d'avant soient remplis ou non.
		h:ClearAllPoints()
		local previous = def.raid and raidHeaders[def.raid - 1]
		local apart = db.spacing + (db.groupPanel and 2 * PANEL_OUTSET or 0) -- deux fonds de groupe ne se touchent pas
		if not db.horizontal then apart = apart + side end -- (en colonnes : après les icônes hors de la case)
		-- (avec un retour à la ligne, le premier groupe de chaque rangée a toujours son rang)
		local fixed = def.raid and db.layout == "GROUP" and (db.keepGroupPlace or wrap and (def.raid - 1) % wrap == 0)
		if def.key == "pets" and Z.PetsBelow() and mainHeader then -- sous la colonne du groupe de cinq (C84)
			h:SetPoint("TOPLEFT", mainHeader, "BOTTOMLEFT", 0, -Z.PetsBelowGap())
		elseif def.key == "pets" and db.horizontal then -- à droite de la première ligne de groupes
			h:SetPoint("TOPLEFT", anchors[def.pos], "BOTTOMLEFT",
				(Z.GroupSpot(petsWrap, width, height, gap)) + perColumn * (width + db.spacing + side) - db.spacing + Z.PetGap(),
				-gap - math.floor((height - petHeight) / 2))
		elseif def.key == "pets" and lastRaid then -- au milieu de la première ligne de joueurs
			h:SetPoint("TOPLEFT", lastRaid, "TOPRIGHT", Z.PetGap() + side, -math.floor((height - petHeight) / 2))
		elseif fixed then
			local x, y = Z.GroupSpot(def.raid - 1, width, height, gap)
			h:SetPoint("TOPLEFT", anchors[def.pos], "BOTTOMLEFT", x, -gap - y)
		elseif previous and db.horizontal then
			h:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -(apart + gap))
		elseif previous then
			h:SetPoint("TOPLEFT", previous, "TOPRIGHT", apart, 0)
		else
			h:SetPoint("TOPLEFT", anchors[def.pos], "BOTTOMLEFT", 0, -gap)
		end
		h.handle:SetWidth(width)
		h.handle.text:SetText(h.labelText or "")
		Z.StylePanel(h.panel, h)
		h.handle:SetPoint("BOTTOMLEFT", h, "TOPLEFT", 0, db.groupPanel and PANEL_OUTSET + 2 or 2)

		if enabled and def.raid and def.raid <= (wrap or RAID_GROUPS) then lastRaid = h end -- (la première rangée)
		if def.key == "main" then mainHeader = h end
		local replaced = false
		h.cellsAhead = enabled and not def.extra and CellsNeeded(def, grid, roles) or nil
		if h.cellsAhead then
			Z:Try("cases d'avance du cadre " .. tostring(def.key), function()
				replaced = PrepareCells(h, h.cellsAhead)
			end)
		end
		if enabled then
			local rule = VisibilityRule(def)
			RegisterStateDriver(h, "visibility", rule)
			h:SetShown(SecureCmdOptionParse(rule) == "show") -- tout de suite, sans attendre le prochain contrôle du jeu
		else
			UnregisterStateDriver(h, "visibility")
			h:Hide()
		end
		-- Le seul replacement : un cadre qui vient d'apparaître s'est déjà replacé en s'affichant (le jeu le fait seul),
		-- un cadre caché se replacera quand il apparaîtra
		if wasShown and not replaced and h:IsVisible() then h:SetAttribute("z-layout", layoutWave) end
		h:SetAlpha(db.frameAlpha / 100)
		h:SetScale(db.scale / 100) -- échelle générale : cases, icônes et étiquette grandissent ensemble
	end
	UpdateHandles()
	Z.ReadyCells()
	if Z.FitAllRanks then Z:FitAllRanks() end -- variante « Sur un tank » : un cadre a pu changer de rôle (Clicks.lua)
end

local function BuildCurves()
	healthCurve = healthCurve or ColorCurve(false, {
		0.0, 0.90, 0.15, 0.15, 1,
		0.5, 0.95, 0.80, 0.20, 1,
		1.0, 0.25, 0.80, 0.35, 1,
	})
	-- Soins en route en mode « Vie restante » : teinte de contraste là où la courbe de vie est verte (au-dessus
	-- d'environ 70 %), refaite seulement quand le thème change
	local theme = Z:Theme()
	if theme ~= incomingTheme then
		incomingTheme = theme
		local normal = theme.incoming
		local onGreen = theme.incomingOnGreen or normal
		local function Curve(alpha)
			return ColorCurve(false, {
				0.0, normal[1], normal[2], normal[3], (normal[4] or 1) * alpha,
				0.65, normal[1], normal[2], normal[3], (normal[4] or 1) * alpha,
				0.75, onGreen[1], onGreen[2], onGreen[3], (onGreen[4] or 1) * alpha,
				1.0, onGreen[1], onGreen[2], onGreen[3], (onGreen[4] or 1) * alpha,
			})
		end
		incomingCurve, othersCurve = Curve(1), Curve(OTHERS_ALPHA)
	end
	hideWhenFullCurve = hideWhenFullCurve or ColorCurve(true, {
		0.0, 1, 1, 1, 1,
		1.0, 1, 1, 1, 0,
	})
	-- Bonne santé : estompé à partir du seuil ; pour le chiffre de vie manquante, invisible aussi à 100 %
	local healthy = (tonumber(db.healthyFadeAt) or 90) / 100
	healthyCurve = ColorCurve(true, {
		0.0, 1, 1, 1, 1,
		healthy, 1, 1, 1, HEALTHY_ALPHA,
	})
	healthyDeficitCurve = healthy < 1 and ColorCurve(true, {
		0.0, 1, 1, 1, 1,
		healthy, 1, 1, 1, HEALTHY_ALPHA,
		1.0, 1, 1, 1, 0,
	}) or hideWhenFullCurve
	lowHealthCurve = ColorCurve(true, {
		0.0, 1, 1, 1, 1,
		db.lowHealthAt / 100, 1, 1, 1, 0,
	})
	-- Mana basse d'un soigneur : visible sous le seuil seulement (la mana peut être secrète : jamais comparée)
	lowManaCurve = ColorCurve(true, {
		0.0, 1, 1, 1, 1,
		(tonumber(db.lowManaHealers) or 0) / 100, 1, 1, 1, 0,
	})
	-- Bouclier à la suite de la vie : limité à la vie manquante, pour savoir quand il la dépasse
	if healCalculator and healCalculator.SetDamageAbsorbClampMode and Enum.UnitDamageAbsorbClampMode then
		local modes = Enum.UnitDamageAbsorbClampMode
		local mode = modes.MaximumHealth
		if db.absorbStyle == "FOLLOW" then
			mode = (not db.showIncoming and modes.MissingHealthWithoutIncomingHeals) or modes.MissingHealth
		end
		healCalculator:SetDamageAbsorbClampMode(mode)
	end
end

-- /lyorune diag : état de chaque cadre, pour comprendre un cadre vide sans avoir à deviner
function Z:DiagnoseFrames()
	for _, h in ipairs(Z.headers) do
		-- hors raid, les cadres par groupe restent vides : inutile de les citer ; « Cible » et « Épinglés » seulement s'ils servent
		if (not h.def.raid or IsInRaid()) and not (h.def.extra and not next(extraButtons))
			and not (h.def.key == "pinned" and not next(db.pinned)) then
			local created, shown, dressed = 0, 0, 0
			while h:GetAttribute("child" .. (created + 1)) do
				created = created + 1
				local b = h:GetAttribute("child" .. created)
				if b:IsShown() then shown = shown + 1 end
				if b.hp then dressed = dressed + 1 end
			end
			Z:Print(L["cadre %s : %s, cases créées %d, habillées %d, affichées %d."]:format(h.labelText or h.def.key,
				h:IsShown() and L["affiché"] or L["masqué"], created, dressed, shown))
		end
	end
	Z:SaveFrameState("frameStateDiag") -- relevé détaillé du moment, écrit dans le fichier de sauvegarde au /reload
end

-- Relevé détaillé, rangé dans LyoruneDB.frameState à la connexion et à la déconnexion : il se lit dans le
-- fichier SavedVariables, sans que le joueur ait quoi que ce soit à recopier.
-- Une valeur secrète (transparence réglée par la vie ou la mana) est écrite « secret » : un texte qui la
-- contiendrait deviendrait secret lui aussi, et le journal ne pourrait plus s'afficher (C23).
local function Describe(frame)
	local function call(method, ...)
		local ok, a, b = pcall(frame[method], frame, ...)
		return ok and a, ok and b
	end
	local function text(value) return issecret(value) and "secret" or tostring(value) end
	local width, height = call("GetSize")
	return ("shown=%s visible=%s taille=%sx%s gauche=%s haut=%s alpha=%s echelle=%s points=%s"):format(
		text(call("IsShown")), text(call("IsVisible")), text(width), text(height),
		text(call("GetLeft")), text(call("GetTop")), text(call("GetAlpha")),
		text(call("GetEffectiveScale")), text(call("GetNumPoints")))
end

-- Couches visibles qui couvrent au moins la moitié de la case (C38 : une case recouverte d'une couleur inconnue) :
-- chemin des champs de la case, calque, couleur et opacité vue à l'écran. Tout passe par pcall et « secret ».
local function BigLayers(b, lines)
	local function text(value)
		if issecret(value) then return "secret" end
		return type(value) == "number" and ("%.2f"):format(value) or tostring(value)
	end
	local names = {}
	for key, value in pairs(b) do
		if type(value) == "table" and type(value.GetObjectType) == "function" then names[value] = key end
	end
	local ok, W, H = pcall(b.GetSize, b)
	if not ok or issecret(W) or issecret(H) or not W or W * H <= 0 then return end
	local function Scan(frame, path, depth)
		local function Look(region, name)
			local okSize, w, h = pcall(region.GetSize, region)
			if not okSize or issecret(w) or issecret(h) or not w or w * h < W * H / 2 then return end
			local okShown, visible = pcall(region.IsVisible, region)
			if not okShown or (not issecret(visible) and not visible) then return end -- secrète : décrite quand même (C44)
			local _, r, g, bl, a = pcall(region.GetVertexColor, region)
			-- opacité vue : celle de la texture fois celle, effective, de son cadre (une texture n'a pas GetEffectiveAlpha, C96)
			local okAlpha, own, seen = pcall(function()
				return region:GetAlpha(), region:GetParent():GetEffectiveAlpha()
			end)
			local alpha = not okAlpha and "?" or (issecret(own) or issecret(seen)) and "secret" or own * seen
			local _, layer = pcall(region.GetDrawLayer, region)
			lines[#lines + 1] = ("    couche %s : %s %dx%d couleur=%s,%s,%s,%s opacite=%s"):format(name, tostring(layer),
				math.floor(w + 0.5), math.floor(h + 0.5), text(r), text(g), text(bl), text(a), text(alpha))
		end
		local okRegions, regions = pcall(function() return { frame:GetRegions() } end)
		for _, region in ipairs(okRegions and regions or {}) do
			local okType, texture = pcall(region.IsObjectType, region, "Texture")
			if okType and texture then Look(region, path .. "." .. (names[region] or "?")) end
		end
		local okChildren, children = pcall(function() return { frame:GetChildren() } end)
		if depth < 4 and okChildren then
			for _, child in ipairs(children) do Scan(child, path .. "/" .. (names[child] or "cadre"), depth + 1) end
		end
	end
	Scan(b, "case", 0)
end

function Z:FrameState()
	local lines = {
		("%s, Lyorune %s, combat=%s, groupe=%s, raid=%s, membres=%s, joueur existe=%s, cases habillees=%d"):format(
			date("%Y-%m-%d %H:%M:%S"), Z.version, tostring(InCombatLockdown()), tostring(IsInGroup()), tostring(IsInRaid()),
			tostring(GetNumGroupMembers()), tostring(UnitExists("player")), #buttons),
		("reglages : visibility=%s showSolo=%s lockMode=%s frameAlpha=%s test=%s raidOnly=%s groupWrap=%s"):format(tostring(db.visibility),
			tostring(db.showSolo), tostring(db.lockMode), tostring(db.frameAlpha), tostring(Z.previewActive),
			tostring(db.raidOnly), tostring(db.groupWrap)),
	}
	for _, h in ipairs(Z.headers) do
		lines[#lines + 1] = ("cadre %s : %s | showSolo=%s showPlayer=%s showParty=%s showRaid=%s groupBy=%s visibilite=%s"):format(
			h.def.key, Describe(h), tostring(h:GetAttribute("showSolo")), tostring(h:GetAttribute("showPlayer")),
			tostring(h:GetAttribute("showParty")), tostring(h:GetAttribute("showRaid")), tostring(h:GetAttribute("groupBy")),
			tostring(h:GetAttribute("state-visibility")))
		lines[#lines + 1] = "  etiquette : " .. Describe(h.handle)
		local index = 1
		while h:GetAttribute("child" .. index) and index <= 5 do
			local b = h:GetAttribute("child" .. index)
			lines[#lines + 1] = ("  case %d : %s | unit=%s habillee=%s"):format(index, Describe(b),
				tostring(b:GetAttribute("unit")), tostring(b.hp ~= nil))
			if b.hp then lines[#lines + 1] = "    barre de vie : " .. Describe(b.hp) end
			-- vie basse (C12, C32) : dit si la vie était inconnue (maximum 0) ou vraiment basse
			if b.low then
				local unit = b:GetAttribute("unit")
				local max = unit and UnitHealthMax(unit)
				local veil = b.low.fill:GetAlpha()
				lines[#lines + 1] = ("    vie basse : vie max=%s barre rouge=%s combat=%s"):format(
					issecret(max) and "secret" or tostring(max), issecret(veil) and "secret" or tostring(veil),
					tostring(fighting))
			end
			if b.hp and b:IsVisible() then BigLayers(b, lines) end
			index = index + 1
		end
		if index == 1 then lines[#lines + 1] = "  aucune case creee par le jeu" end
	end
	return lines
end

function Z:SaveFrameState(key)
	if Z.header then db[key or "frameState"] = Z:FrameState() end
end

-- Raccourci « Afficher ou masquer les cadres » et /lyorune cadres. Hors combat seulement : le jeu interdit de
-- changer la règle de visibilité en combat. Pour cette session : après /reload ou à la connexion, les cadres
-- reviennent (un joueur qui a oublié les avoir masqués ne croit pas l'addon cassé).
function Z:ToggleFramesShown()
	if InCombatLockdown() then return Z:Print(L["les cadres s'affichent ou se masquent hors combat seulement."]) end
	Z.framesHidden = not Z.framesHidden or nil
	Z:Safe("layout", ApplyLayout)
	Z:Print(Z.framesHidden and L["cadres masqués, même en combat. La même touche ou /lyorune cadres les ramène."]
		or L["cadres affichés."])
end

-- Appelé après chaque changement d'option
-- Répartition changée (mon choix, répartition reçue, réglage) : seulement le repère et l'estompage
function Z.RefreshAssign()
	for _, b in ipairs(buttons) do
		if b.unit and b:IsVisible() then UpdateAssign(b) end
	end
	if Z.RefreshPreview then Z:RefreshPreview() end
end

function Z:Refresh()
	Z.shownCache = nil -- affaiblissements « Toujours montrés » relus (Themes.lua)
	Z.rowCountCache = nil -- sorts de la rangée de mes soins recomptés (Containers.lua)
	-- Thème des fenêtres en premier : il ne dépend pas des cases, une erreur plus bas ne doit pas l'empêcher
	if Z.UI.SkinChanged() then Z:Try("thème des fenêtres", Z.UI.ApplySkin) end
	Z.RaiseCell() -- jamais sous la taille minimale de la forme (Core.lua)
	Z.ForgetPlacementRanges() -- bornes du placement : la taille, la forme ou le thème ont pu changer
	smoothing = db.smooth and SMOOTH or nil
	rangeAlpha = db.rangeAlpha / 100
	BuildCurves()
	Z:Safe("layout", ApplyLayout)
	if Z.WatchTargets then Z.WatchTargets() end -- cible de ma focalisation écoutée seulement si sa case est cochée
	-- Viseur relu avant le passage sur les cases (Aim.lua), qui le dessinent : un seul passage
	if Z.RefreshAim then Z:RefreshAim(true) end
	if Z.RefreshFlags then Z:RefreshFlags(true) end -- porteurs du drapeau (Flag.lua), dessinés par le même passage
	if Z.RefreshTargeted then Z:RefreshTargeted() end -- sort incanté sur moi (Targeted.lua)
	if Z.RefreshRescue then Z:RefreshRescue(true) end -- sauvetage prêt (Rescue.lua) : prêt ou non, avant le passage
	if Z.BeginAuraPass then Z.BeginAuraPass() end -- filtres des conteneurs d'auras calculés une fois (Containers.lua)
	local pass = {} -- rangées d'icônes des cases de joueurs : un seul calcul pour toutes (Z.PassRows)
	for _, b in ipairs(buttons) do
		Style(b, not b.isPet and Z.PassRows(pass) or nil)
		if b:IsVisible() then
			UpdateAll(b)
			if Z.CastFill then Z.CastFill(b) end -- (Style efface le voile : mon incantation en cours le garde)
		end
	end
	if Z.EndAuraPass then Z.EndAuraPass() end
	if ClickModeChanged() then Z:Safe("sens des clics", ApplyClickMode) end
	if Z.RefreshPreview then Z:RefreshPreview() end
	if Z.RefreshMinimap then Z:RefreshMinimap() end
	if Z.RefreshRunes then Z:RefreshRunes() end
	if Z.RefreshShapes then Z:RefreshShapes() end
	if Z.RefreshPlacement then Z:RefreshPlacement() end
	if Z.QueueBuffPanel then Z:QueueBuffPanel() end
	if Z.RefreshCastIndicator then Z:RefreshCastIndicator() end
	if Z.RefreshHotPrediction then Z:RefreshHotPrediction() end
	if Z.RefreshCooldowns then Z:RefreshCooldowns() end
	if Z.RefreshTotems then Z:RefreshTotems() end
	if Z.RefreshGroupCooldowns then Z:RefreshGroupCooldowns() end
	if Z.RefreshManaEdge then Z:RefreshManaEdge() end
	if Z.RefreshFiveSecondRule then Z:RefreshFiveSecondRule() end
	if Z.RefreshManaCost then Z:RefreshManaCost() end
	if Z.KeepOnScreen then Z.KeepOnScreen() end -- taille du groupe et de sa pile, pour le bord de l'écran (C100)
end

function Z:CreateFrames()
	db = Z.db
	Z.RaiseCell() -- taille gardée d'une ancienne version : avant les cases et le passage des placements
	smoothing = db.smooth and SMOOTH or nil
	rangeAlpha = db.rangeAlpha / 100
	BuildCurves()

	healCalculator = CreateUnitHealPredictionCalculator()
	if healCalculator.SetIncomingHealClampMode and Enum.UnitIncomingHealClampMode then
		healCalculator:SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MissingHealth)
	end
	if healCalculator.SetHealAbsorbClampMode and Enum.UnitHealAbsorbClampMode then
		healCalculator:SetHealAbsorbClampMode(Enum.UnitHealAbsorbClampMode.CurrentHealth) -- jamais plus que la vie
	end
	-- Alerte de gaspillage : le premier calculateur dit « dépasse la vie qui manque » ; le second, réglé sur 125 %,
	-- dit « la dépasse de plus d'un quart de la vie ». Sans la fonction du jeu, seul le premier niveau reste.
	if healCalculator.SetIncomingHealOverflowPercent then
		healCalculator:SetIncomingHealOverflowPercent(1.0)
		overCalculator = CreateUnitHealPredictionCalculator()
		if overCalculator.SetIncomingHealClampMode and Enum.UnitIncomingHealClampMode then
			overCalculator:SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MissingHealth)
		end
		overCalculator:SetIncomingHealOverflowPercent(1.25)
		if healCalculator.SetIncomingHealClampMode and Enum.UnitIncomingHealClampMode and Enum.UnitIncomingHealClampMode.MaximumHealth then
			lostCalculator = CreateUnitHealPredictionCalculator()
			lostCalculator:SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MaximumHealth)
			lostCalculator:SetIncomingHealOverflowPercent(1.0)
		end
	end
	BuildCurves() -- refait maintenant que le calculateur existe : il prend la limite du bouclier (réglage absorbStyle)

	for _, def in ipairs(frameDefs) do CreateHeader(def) end
	Z.header = Z.headers[1]
	Z.anchor = anchors.pos

	-- Mention discrète au-dessus des étiquettes tant que les cadres se déplacent librement
	unlockNote = CreateFrame("Frame", nil, UIParent)
	unlockNote:SetSize(120, 10)
	unlockNote:SetPoint("BOTTOMLEFT", Z.anchor, "TOPLEFT", 1, 0)
	unlockNote.text = UI.Text(unlockNote, 9)
	unlockNote.text:SetPoint("BOTTOMLEFT")
	unlockNote.text:SetText(L["déverrouillé"])
	unlockNote.text:SetTextColor(0.6, 0.64, 0.7)
	unlockNote:SetAlpha(0.8)
	unlockNote:Hide()

	ApplyLayout()

	-- Événements communs à toutes les cases
	local function ForVisible(fn)
		return function()
			for _, b in ipairs(buttons) do
				if b.unit and b:IsVisible() then fn(b) end
			end
		end
	end
	local updateAll = ForVisible(UpdateAll)
	-- Un de mes soins sur la durée posé, relu, tombé d'un coup ou fini (Hots.lua) : les cases de ce joueur seulement
	function Z.RedrawHots(key)
		if not db.hotPrediction then return end
		for _, b in ipairs(buttons) do
			if b.unit and b:IsVisible() and Z.PlayerKey(b.unit) == key then UpdateHots(b, UnitHealthMax(b.unit)) end
		end
	end
	-- Sauvetage prêt (Rescue.lua) : mon sort devient prêt ou part en recharge, la vie basse de chaque case est relue
	-- (hors combat l'icône est cachée : l'entrée en combat refait UpdateLow sur toutes les cases)
	local redrawRescue = ForVisible(function(b) UpdateLow(b) end)
	Z.RedrawRescue = function() if fighting then redrawRescue() end end
	local lastFactor, lastRaid = ShrinkFactor(), Z.InRaidLayout()
	-- Le groupe change (C17) : les cases visibles sont redessinées une fois par image ; la taille des cases (option)
	-- n'est revue qu'une fois le groupe stable, pour ne pas tout refaire à chaque joueur qui entre.
	Z:OnRoster(updateAll)
	Z:OnRosterSettled(function()
		-- (C84 : en passant de groupe à raid, les icônes hors de la case reviennent dans la case, et l'inverse)
		local factor, raid = ShrinkFactor(), Z.InRaidLayout()
		local rules = Z:Shape().auras -- (Tuile et Carré : le réglage reste sans effet, rien à refaire)
		local outside = raid ~= lastRaid and db.iconsOutside and rules and rules.inline
		lastRaid = raid
		if factor ~= lastFactor or outside or WrapMoved() then
			lastFactor = factor
			Z:Refresh()
		end
	end)
	-- À la connexion, après un /reload ou un chargement, tout n'est pas prêt à la première lecture (arme en main, sorts,
	-- état des joueurs) et rien ne le dit toujours ensuite : tout est relu deux fois, puis plus rien (C71).
	local function ReadAgain()
		updateAll()
		if WrapMoved() then Z:Refresh() end -- (la taille de l'instance n'est pas toujours connue à l'entrée)
		if Z.QueueBuffPanel then Z:QueueBuffPanel() end
	end
	Z:On("PLAYER_ENTERING_WORLD", function()
		updateAll()
		for _, seconds in ipairs({ 1, 4 }) do
			C_Timer.After(seconds, function() Z:Try("relecture après un chargement", ReadAgain) end)
		end
	end)
	Z:On("PLAYER_ROLES_ASSIGNED", ForVisible(UpdateRole))
	Z.RefreshRoles = ForVisible(UpdateRole) -- rôle tiré des talents, le mien ou annoncé par un druide (Roles.lua)
	Z:On("PARTY_LEADER_CHANGED", ForVisible(UpdateLeader))
	-- Contours : seulement celui qui a changé, et rien quand il est décoché (Z:Refresh les a déjà éteints, UpdateAll)
	local markTarget, markFocus = ForVisible(Mark.Target), ForVisible(Mark.Focus)
	Z:On("PLAYER_TARGET_CHANGED", function() if db.targetMark then markTarget() end end)
	Z:On("PLAYER_FOCUS_CHANGED", function() if db.targetMark and db.focusMark then markFocus() end end)
	-- Cases cible et focalisation : leur unité change de personne sans que la case se cache ni s'affiche
	local function RefreshExtra(...)
		local units = { ... }
		return function()
			for _, b in pairs(extraButtons) do -- (rangées à leur place : la focalisation seule est la 3e, sans 1re ni 2e)
				for _, wanted in ipairs(units) do
					-- (la case garde son unité, le joueur change : ses barres sautent au lieu de glisser)
					if b.unit == wanted and b:IsVisible() then UpdateAll(b) SnapBars(b) end
				end
			end
		end
	end
	Z:On("PLAYER_TARGET_CHANGED", RefreshExtra("target", "targettarget"))
	Z:On("PLAYER_FOCUS_CHANGED", RefreshExtra("focus", "focustarget"))
	-- Changement de cible de ma cible ou de ma focalisation : écouté pour elles seulement (le jeu l'enverrait sinon
	-- pour chaque joueur du raid et chaque plaque de nom)
	-- (la focalisation seulement si la case de sa cible est cochée : coupée, elle n'écoute rien ; Z:Refresh la revoit)
	local targetWatch = CreateFrame("Frame")
	local watchingFocus
	function Z.WatchTargets()
		local focus = db.showFocusTarget and true or false
		if focus == watchingFocus then return end
		watchingFocus = focus
		targetWatch:UnregisterEvent("UNIT_TARGET")
		if focus then pcall(targetWatch.RegisterUnitEvent, targetWatch, "UNIT_TARGET", "target", "focus")
		else pcall(targetWatch.RegisterUnitEvent, targetWatch, "UNIT_TARGET", "target") end
	end
	Z.WatchTargets()
	local refreshTargetTarget, refreshFocusTarget = RefreshExtra("targettarget"), RefreshExtra("focustarget")
	targetWatch:SetScript("OnEvent", function(_, event, unit)
		Z:Try(event, unit == "focus" and refreshFocusTarget or refreshTargetTarget)
		if Z.FitExtra then Z:Try(event, Z.FitExtra) end -- son rang choisi et sa version tank suivent aussi
	end)
	Z:On("RAID_TARGET_UPDATE", ForVisible(UpdateMarker))
	Z:On("INCOMING_SUMMON_CHANGED", ForVisible(UpdateCenter))
	-- qui relève qui : une résurrection annoncée ou finie (Comm.lua), nom sur la case et icône au centre
	Z.RefreshResBy = ForVisible(function(b) Z.StateChanged(b) UpdateCenter(b) end)
	-- Entrée et sortie de combat, un seul passage sur les cases : les buffs manquants (lus hors combat seulement), le
	-- vie basse en rouge (en combat seulement, C32) et, à la sortie, la ressource de chacun relue (une forme a pu
	-- changer pendant une réponse secrète)
	local enterCombat = ForVisible(function(b) Z.QueueAuras(b) UpdateLow(b) end)
	local leaveCombat = ForVisible(function(b) Z.QueueAuras(b) UpdateLow(b) UpdateRole(b) end)
	Z:On("PLAYER_REGEN_DISABLED", function()
		fighting = true
		-- (le jeu ne prévient pas toujours de la fin d'une recharge hors combat : relue avant le premier dessin)
		if db.rescue and Z.CheckRescue then Z:Try("sauvetage prêt", Z.CheckRescue, true) end
		enterCombat()
	end)
	Z:On("PLAYER_REGEN_ENABLED", function() fighting = false leaveCombat() end)
	-- Étiquettes : masquées pendant un combat si elles ne servaient qu'au déplacement, revenues ensuite ;
	-- en mode « Alt, Ctrl ou Maj », elles apparaissent le temps de maintenir la touche
	Z:On("PLAYER_REGEN_DISABLED", UpdateHandles)
	Z:On("PLAYER_REGEN_ENABLED", UpdateHandles)
	Z:On("PLAYER_REGEN_ENABLED", ApplyClickMode) -- cases créées pendant le combat (C10)
	-- « Lisible sur mon écran » : l'échelle de l'interface ou la taille de l'écran change les 16 pixels à l'écran,
	-- donc la réduction en grand raid (Z.ReadableFloor, Themes.lua), le trait vert et les phrases des options. Sans le
	-- réglage, rien à refaire. Une fenêtre qu'on redimensionne envoie une rafale : une seule relecture, un peu après.
	-- En combat, les cases ne changent pas de taille : tout attend la fin du combat.
	local screenQueued, screenLater = false, false
	local function ScreenNow()
		screenQueued = false
		if not db.screenPx then return end
		if InCombatLockdown() then screenLater = true return end
		Z:Refresh()
	end
	local function ScreenChanged()
		if not db.screenPx or screenQueued then return end
		screenQueued = true
		C_Timer.After(0.2, function() Z:Try("taille de l'écran", ScreenNow) end)
	end
	Z:On("UI_SCALE_CHANGED", ScreenChanged)
	Z:On("DISPLAY_SIZE_CHANGED", ScreenChanged)
	Z:On("PLAYER_REGEN_ENABLED", function() if screenLater then screenLater = false ScreenNow() end end)
	Z:On("MODIFIER_STATE_CHANGED", function()
		if MODIFIERS[db.lockMode] then UpdateHandles() end
	end)

	-- Les réponses restent 5 secondes après la fin de l'appel. Un appel relancé entre-temps garde les siennes :
	-- chaque appel a son numéro, et l'effacement prévu pour un appel fini ne touche pas au suivant.
	local readyCheckNumber = 0
	local function ReadyCheck(active)
		return function()
			for _, b in ipairs(buttons) do
				b.readyCheck = active
				if b.unit and b:IsVisible() then UpdateCenter(b) end
			end
		end
	end
	local clearReadyCheck = ReadyCheck(false)
	Z:On("READY_CHECK", function() readyCheckNumber = readyCheckNumber + 1 ReadyCheck(true)() end)
	Z:On("READY_CHECK_CONFIRM", ReadyCheck(true))
	Z:On("READY_CHECK_FINISHED", function()
		local finished = readyCheckNumber
		C_Timer.After(5, function()
			if finished == readyCheckNumber then clearReadyCheck() end
		end)
	end)

	-- Soin refusé car hors de vue : message d'erreur du jeu, et mes incantations pour le relier au bon clic
	Z:On("UI_ERROR_MESSAGE", OnGameError)
	-- Voile de mon incantation sur mon soin en route (réglage castFill) : la durée vient du jeu, qui anime la barre.
	-- Fin, échec ou interruption : le voile s'efface (opacité nulle) ; il repart de zéro à l'incantation suivante.
	local castDuration
	local function CastFill(b)
		if not b.castFill:IsShown() then return end
		if castDuration and b.castFill.SetTimerDuration and Enum.StatusBarTimerDirection and Enum.StatusBarInterpolation then
			b.castFill:SetTimerDuration(castDuration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.ElapsedTime)
			b.castFill:SetAlpha(1)
		else
			b.castFill:SetAlpha(0)
		end
	end
	Z.CastFill = CastFill
	local castFillAll = ForVisible(CastFill)
	local function castFillStart()
		if not (db.showIncoming and db.castFill and UnitCastingDuration and Enum.StatusBarTimerDirection
			and Enum.StatusBarInterpolation) then return end
		castDuration = UnitCastingDuration("player")
		castFillAll()
	end
	local function castFillStop()
		if not castDuration then return end
		castDuration = nil
		castFillAll()
	end
	-- Éclat à l'arrivée de mon soin (healLanding) : mon sort réussit, l'éclat part sur toutes les cases (seule celle
	-- de ma cible a mon soin en route, donc une largeur). La barre reste figée le temps de l'éclat.
	local function PlayLanding(b)
		if b.landing:IsShown() then b.landingFlash:Stop() b.landingFlash:Play() end -- (un 2e soin relance l'éclat)
	end
	local playLandingAll = ForVisible(PlayLanding)
	local landingCount = 0
	local function UpdateLanding(b)
		if not b.landing:IsShown() then return end
		if healCalculator.ResetPredictedValues then healCalculator:ResetPredictedValues() end
		UnitGetDetailedHealPrediction(b.unit, "player", healCalculator)
		b.landing:SetMinMaxValues(0, UnitHealthMax(b.unit))
		b.landing:SetValue((select(2, healCalculator:GetIncomingHeals()))) -- (une seule valeur : le jeu refuse une valeur secrète en 2e argument)
	end
	local refreshLandingAll = ForVisible(UpdateLanding)
	-- Seulement l'incantation qui réussit (même numéro qu'à son début) : pas un bijou ni un sort instantané lancé
	-- pendant elle. Un numéro secret ne se compare pas : l'éclat part alors comme avant.
	local castGUID
	local function landingStart(guid)
		if not (db.showIncoming and db.healLanding) or castGUID == nil then return end
		if not (issecret(guid) or issecret(castGUID)) and guid ~= castGUID then return end
		castGUID = nil
		landingCount = landingCount + 1
		local count = landingCount
		landingFrozen = true
		playLandingAll()
		C_Timer.After(0.9, function() -- (le dernier sort) : les barres reprennent mon soin du moment
			if count ~= landingCount then return end
			landingFrozen = false
			refreshLandingAll()
		end)
	end
	local casts = CreateFrame("Frame") -- mes incantations seulement, pas celles de tout le raid
	for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_STOP",
		"UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP",
		"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_SUCCEEDED" }) do
		pcall(casts.RegisterUnitEvent, casts, event, "player")
	end
	-- Un sort refusé pendant une incantation ou une canalisation (clic répété) envoie aussi FAILED : elle continue,
	-- avec son voile et son lien à la case cliquée (œil « hors de vue » à sa fin)
	local function Busy(info)
		local name = info and info("player")
		return issecret(name) or name ~= nil
	end
	local function StillCasting()
		return Busy(UnitCastingInfo) or Busy(UnitChannelInfo)
	end
	casts:SetScript("OnEvent", function(_, event, unit, guid)
		if event == "UNIT_SPELLCAST_SUCCEEDED" then return Z:Try(event, landingStart, guid) end
		if event == "UNIT_SPELLCAST_START" then castGUID = guid end
		if event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then -- canalisation retardée : le trait suit
			if channelCell then Z:Try(event, ChannelStarted, true) end
			return
		end
		if event == "UNIT_SPELLCAST_DELAYED" then return Z:Try(event, castFillStart) end -- incantation repoussée
		if event == "UNIT_SPELLCAST_FAILED" and StillCasting() then return end
		if event == "UNIT_SPELLCAST_START" then
			Z:Try(event, castFillStart)
		else
			Z:Try(event, castFillStop)
		end
		if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
			Z:Try(event, CastStarted, unit)
			if event == "UNIT_SPELLCAST_CHANNEL_START" then Z:Try(event, ChannelStarted) end
		else
			Z:Try(event, CastEnded, unit)
			if event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then ChannelStopped() end
		end
	end)

	-- Relevé de l'état des cadres : quelques secondes après la connexion, puis à la déconnexion
	C_Timer.After(6, function() Z:SaveFrameState() end)
	Z:On("PLAYER_LOGOUT", function() Z:SaveFrameState("frameStateLogout") end)

	-- Portée : le seul contrôle périodique de l'addon (2 fois par seconde, coût négligeable)
	-- Le même passage efface peu à peu les icônes de mes soins qui finissent (réglage « hotFade »), et revoit les
	-- cases « cible de ma cible » et « cible de ma focalisation », pour lesquelles le jeu n'envoie aucun événement,
	-- pas même pour leurs auras : UpdateAll les relit en entier (portée et auras comprises, Containers.lua :
	-- UpdateAllAuras pour les cases du cadre « Cible »).
	-- Mode performance : une fois par seconde seulement.
	local everyCell = ForVisible(function(b)
		if b.unit == "targettarget" or b.unit == "focustarget" then UpdateAll(b) else UpdateRange(b) end
		Z.CheckCharm(b) -- (rien de demandé au jeu si les deux réglages sont coupés)
		if b.buffFighting then CheckFighting(b) end -- (rien à demander au jeu pour les autres cases)
		if fighting then UpdateLow(b) end -- vie basse : jamais bloquée si le jeu tarde à envoyer un changement de vie (C32)
		if db.hotFade then Z.FadeHots(b) end
	end)
	local ticks = 0
	C_Timer.NewTicker(0.5, function()
		ticks = ticks + 1
		-- mode test ouvert : le faux groupe vit une fois par seconde (Preview.lua), rien quand il est fermé
		if Z.previewActive and ticks % 2 == 0 then Z:Try("mode test", Z.PreviewTick) end
		if db.perfMode and ticks % 2 == 0 then return end
		-- sauvetage prêt : la fin d'une recharge, que le jeu ne signale pas toujours, revue avant les cases (Rescue.lua)
		if fighting and db.rescue and Z.CheckRescue then Z:Try("sauvetage prêt", Z.CheckRescue, true) end
		Z:Try("portée", everyCell)
	end)
end

----------------------------------------------------------------------------------------------------
-- Joueurs épinglés (réglage « pinned » : un nom par joueur, « Nom » ou « Nom-Royaume » comme le jeu les écrit)
----------------------------------------------------------------------------------------------------
-- Les noms épinglés, triés : c'est la liste confiée au cadre « Épinglés »
function Z:PinnedList()
	local names = {}
	for name in pairs(db.pinned) do names[#names + 1] = name end
	table.sort(names)
	return names
end

-- Les joueurs du groupe, avec leur nom complet (le royaume s'ajoute pour un joueur d'un autre royaume)
local function MemberNames()
	local units = { "player" }
	if IsInRaid() then
		units = {}
		for i = 1, GetNumGroupMembers() do units[i] = "raid" .. i end
	else
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	local names = {}
	for _, unit in ipairs(units) do
		local name = UnitExists(unit) and GetUnitName(unit, true)
		if name and not issecret(name) then names[#names + 1] = name end
	end
	return names
end

-- Un nom tapé à la main : sans espace ni virgule (la virgule sépare les noms pour le jeu). Si un joueur du groupe
-- porte ce nom, quelle que soit la casse, Lyorune prend son nom exact. Sinon, la première lettre en majuscule.
function Z.CleanPinName(text)
	if type(text) ~= "string" or issecret(text) then return nil end
	text = text:gsub("[, \t\r\n]", "") -- (ni %s ni %c : selon le système, ils prennent un octet d'une lettre coréenne ou chinoise)
	if text == "" or #text > 60 then return nil end
	local wanted = text:lower()
	for _, name in ipairs(MemberNames()) do
		if name:lower() == wanted or name:match("^[^-]+"):lower() == wanted then return name end
	end
	return Z.UpperFirst(text)
end

-- Le nom à épingler pour une unité (« target », « raid7 »...), ou nil si ce n'est pas un joueur
local function UnitPinName(unit)
	if not unit or not UnitExists(unit) then return nil end
	local player = UnitIsPlayer(unit)
	if issecret(player) or not player then return nil end
	local name = GetUnitName(unit, true)
	if not name or issecret(name) then return nil end
	return name
end
Z.UnitPinName = UnitPinName

-- Épingle le joueur, ou le retire s'il l'était. Renvoie le message à afficher.
function Z:TogglePin(name)
	if not name then return L["aucun joueur : survolez sa case ou ciblez-le."] end
	local added = not db.pinned[name]
	db.pinned[name] = added or nil
	if added then db.showPinned = true end -- épingler quelqu'un montre le cadre
	Z:Refresh()
	return (added and L["%s épinglé."] or L["%s retiré des épinglés."]):format(name)
end

-- /lyorune epingler [nom] : le nom donné, sinon le joueur de la case survolée, sinon ma cible
function Z:PinCommand(text)
	local name
	if text and text ~= "" then
		name = Z.CleanPinName(text)
	else
		local hovered = Z.hovered and Z.hovered:IsVisible() and Z.hovered.unit
		name = UnitPinName(hovered) or UnitPinName("target")
	end
	Z:Print(Z:TogglePin(name))
end
