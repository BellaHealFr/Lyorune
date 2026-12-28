-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Auras.lua : ce qui s'affiche sur une case à partir des auras du joueur.
-- Places (Themes.lua, Lay) en Tuile et Carré ; Barre et Bandeau : soins et affaiblissements depuis la droite,
-- mes buffs en bas à gauche, gros défensifs avant le chiffre de vie (ou tous à droite de la case, iconsOutside).
--   en haut à droite  : mes soins sur la durée (icônes ou barres fines)
--   dans les coins    : un carré de couleur par sort choisi (un de mes soins, réglage par classe)
--   en bas à gauche   : ses affaiblissements
--   en bas à droite   : mes buffs à reposer sur lui, puis un gros défensif posé par n'importe qui
--   au centre         : un contrôle subi (étourdi, apeuré, métamorphosé) par-dessus un affaiblissement important
--   bordure colorée   : je peux dissiper quelque chose
--   contour lumineux  : un affaiblissement important est posé (avec un son pour ceux de ma liste)
--   auras privées     : affaiblissements de boss cachés aux addons, que le jeu dessine lui-même sur la case
-- Performance : plusieurs changements d'auras dans la même image ne déclenchent qu'une seule mise à jour.

local _, Z = ...
local UI = Z.UI
local issecret = Z.IsSecret

local GetUnitAuras = C_UnitAuras.GetUnitAuras
local GetAuraDuration = C_UnitAuras.GetAuraDuration
local GetAuraCount = C_UnitAuras.GetAuraApplicationDisplayCount
local GetDispelColor = C_UnitAuras.GetAuraDispelTypeColor
local AddPrivateAnchor = C_UnitAuras.AddPrivateAuraAnchor
local RemovePrivateAnchor = C_UnitAuras.RemovePrivateAuraAnchor
local SORT = Enum.UnitAuraSortRule and Enum.UnitAuraSortRule.Default
local REMAINING = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
local IMMEDIATE = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
local IsFilteredOut = C_UnitAuras.IsAuraFilteredOutByInstanceID
local GetSpellName = C_Spell and C_Spell.GetSpellName

local BAR_COLORS = { { 0.35, 0.95, 0.45 }, { 0.30, 0.80, 1.00 }, { 1.00, 0.85, 0.30 }, { 1.00, 0.50, 0.85 } }
Z.BAR_COLORS = BAR_COLORS
-- Sort que je ne peux pas relancer (Âme affaiblie) : icône grise et assombrie, barre grise
Z.LOCKOUT_SHADE = 0.55
Z.LOCKOUT_BAR = { 0.45, 0.45, 0.50 }

-- Liste des auras d'un joueur pour un filtre donné (nil si le client refuse le filtre). Pendant la mise à jour
-- d'une case (UpdateAuras), une même liste n'est lue qu'une fois : soins, défensifs, boisson, buffs manquants et
-- buffs uniques la partagent (aucune n'est modifiée par ceux qui la lisent). Rangées par taille : une lecture à 40
-- (défensifs distingués) n'efface pas celle à 16.
local reading, read = nil, {} -- unité en cours de mise à jour, listes lues par taille puis par filtre (false : refusée)
local function Auras(unit, filter, count)
	local size = count or 0
	local lists = reading == unit and read[size]
	if lists and lists[filter] ~= nil then return lists[filter] or nil end
	local ok, list = pcall(GetUnitAuras, unit, filter, count, SORT, 1)
	list = ok and list or nil
	if reading == unit then
		if not lists then lists = {} read[size] = lists end
		lists[filter] = list or false
	end
	return list
end

-- Couleur selon le type : 1 magie, 2 malédiction, 3 maladie, 4 poison. Le jeu fait la correspondance,
-- ce qui fonctionne même quand le type est une valeur secrète.
local dispelCurve, veilCurve, edgeCurve
-- Couleur de chaque type (aussi pour les fausses cases et les bandes des options, Preview.lua) : magie bleu,
-- malédiction violet, maladie brun, poison vert ; dans l'ordre des numéros du jeu
Z.DISPEL_ORDER = { "Magic", "Curse", "Disease", "Poison" }
Z.DISPEL_RGB = { Magic = { 0.20, 0.60, 1.00 }, Curse = { 0.65, 0.20, 1.00 }, Disease = { 0.75, 0.50, 0.10 },
	Poison = { 0.10, 0.85, 0.20 } }
Z.DISPEL_VEIL = 0.18 -- opacité du voile de dissipation posé sur la vie (la vie reste visible dessous)

local fadeCurve -- opacité d'une icône selon les secondes restantes : 1 jusqu'à 6 s, puis s'efface jusqu'à 0,3
Z.FADE_LOW = 0.3 -- (aussi pour les bandes des options, Preview.lua : le même effacement)
Z.FADE_FROM = 6

local function BuildCurve()
	if C_CurveUtil.CreateCurve then
		fadeCurve = C_CurveUtil.CreateCurve()
		fadeCurve:SetType(Enum.LuaCurveType.Linear)
		fadeCurve:AddPoint(0, Z.FADE_LOW)
		fadeCurve:AddPoint(Z.FADE_FROM, 1)
	end
	-- Le jeu pose la couleur ET l'opacité de la courbe sur la texture (son opacité propre est remplacée) :
	-- le voile a donc sa propre courbe, aux mêmes couleurs mais presque transparente
	-- none : sans type (ou un type que Lyorune ne colore pas), transparent sauf pour le liseré des icônes (noir)
	local function Colors(alpha, none)
		none = none or { 0, 0, 0, 0 }
		local curve = C_CurveUtil.CreateColorCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, CreateColor(none[1], none[2], none[3], none[4]))
		for i, kind in ipairs(Z.DISPEL_ORDER) do
			local c = Z.DISPEL_RGB[kind]
			curve:AddPoint(i, CreateColor(c[1], c[2], c[3], alpha))
		end
		curve:AddPoint(5, CreateColor(none[1], none[2], none[3], none[4]))
		return curve
	end
	dispelCurve = Colors(1)
	veilCurve = Colors(Z.DISPEL_VEIL)
	edgeCurve = Colors(1, { 0, 0, 0, 1 })
end

-- Les mêmes courbes servent aux conteneurs d'auras du jeu (Containers.lua) : veil = true pour le voile
function Z.DispelCurve(veil)
	if not dispelCurve then BuildCurve() end
	return veil and veilCurve or dispelCurve
end

-- Liseré de chaque icône d'affaiblissement (1.43.0) : la couleur de son type, noir sans type. Deux affaiblissements
-- de types différents se voient ensemble, ce que la bordure de la case ne peut pas montrer.
function Z.EdgeCurve()
	if not dispelCurve then BuildCurve() end
	return edgeCurve
end

----------------------------------------------------------------------------------------------------
-- Type à dissiper (1.43.0, badge depuis la refonte des icônes, point B) : goutte de magie, crâne de
-- malédiction... en petit badge sur le coin haut gauche de l'icône d'un affaiblissement que je peux dissiper, comme
-- la barre de buffs du jeu. Sur les vraies cases, le jeu le dessine lui-même sur chaque icône de ce groupe
-- (Containers.lua, style « Icon »), même en combat. Ici : les fausses cases, et l'ancien affichage quand le type se
-- lit.
----------------------------------------------------------------------------------------------------
Z.DISPEL_ATLAS = { Magic = "RaidFrame-Icon-DebuffMagic", Curse = "RaidFrame-Icon-DebuffCurse",
	Disease = "RaidFrame-Icon-DebuffDisease", Poison = "RaidFrame-Icon-DebuffPoison" }

-- Taille du badge pour une icône de « size » pixels : un peu plus de la moitié, dans l'icône (jamais sur la voisine)
function Z.BadgeFor(size)
	return math.max(4, math.floor(size * 0.55 + 0.5))
end

-- Badge du type « kind » (Magic, Curse, Disease, Poison) sur une icône d'affaiblissement ; caché sans type lisible
function Z.DispelBadge(icon, kind)
	local atlas = kind ~= nil and not issecret(kind) and Z.DISPEL_ATLAS[kind]
	if not atlas then
		if icon.badge then icon.badge:Hide() end
		return
	end
	local badge = icon.badge
	if not badge then
		badge = icon.border:CreateTexture(nil, "OVERLAY") -- au-dessus du cercle de durée, comme le décompte
		badge:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
		icon.badge = badge
	end
	local size = Z.BadgeFor(icon:GetWidth())
	badge:SetSize(size, size)
	badge:SetAtlas(atlas)
	badge:Show()
end

----------------------------------------------------------------------------------------------------
-- Icônes et barres
----------------------------------------------------------------------------------------------------
-- Police du décompte à la mesure de l'icône (6 à 12 points) : le chiffre tient dans son icône au lieu de mordre
-- sur la voisine (icônes de 8 à 10 pixels en Barre, Carré et Bandeau). Le jeu demande le nom d'une police : une
-- par hauteur, créée une seule fois.
local countdownFonts = {}
function Z.CountdownFont(size)
	local height = math.max(6, math.min(12, math.floor((size or 12) * 0.62 + 0.5)))
	if not countdownFonts[height] then
		local name = "LyoruneCountdown" .. height
		local font = _G[name] or CreateFont(name)
		font:SetFont(STANDARD_TEXT_FONT, height, "OUTLINE")
		countdownFonts[height] = name
	end
	return countdownFonts[height]
end

-- Décompte d'une icône montré ou caché, à la police de sa taille (vraies cases et mode test)
function Z.SetCountdown(icon, numbers)
	icon.cooldown:SetHideCountdownNumbers(not numbers)
	if numbers and icon.cooldown.SetCountdownFont then
		local font = Z.CountdownFont(icon:GetWidth())
		if icon.countdownFont ~= font then
			icon.countdownFont = font
			icon.cooldown:SetCountdownFont(font)
		end
	end
end

local function NewIcon(b)
	local icon = CreateFrame("Frame", nil, b.over)
	icon.texture = icon:CreateTexture(nil, "ARTWORK")
	icon.texture:SetAllPoints()
	icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon.border = UI.Border(icon, 1, 1)
	icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
	icon.cooldown:SetAllPoints()
	icon.cooldown:SetReverse(true)
	icon.cooldown:SetHideCountdownNumbers(true)
	icon.cooldown:SetDrawEdge(false)
	icon.count = UI.Text(icon.border, 9, "OUTLINE")
	icon.count:SetPoint("BOTTOMRIGHT", 2, -2)
	return icon
end

-- Icône numéro « index » d'une rangée, créée à la demande. direction : 1 vers la droite, -1 vers la gauche
local function GetIcon(b, list, index, point, x, y, direction, size, frame)
	local icon = list[index]
	if not icon then
		icon = NewIcon(b)
		list[index] = icon
	end
	icon:SetSize(size, size)
	icon:ClearAllPoints()
	icon:SetPoint(point, frame or b.over, point, x + direction * (index - 1) * (size + 2), y)
	return icon
end

-- Mon bouclier (chiffre du bouclier allumé) : ce qui lui reste, écrit par le jeu, quand l'aura se laisse lire.
-- Sorts ou montants cachés (combat, donjon) : rien, l'icône garde son décompte et la case son chiffre total.
local function ShieldLeft(aura)
	local db = Z.db
	if not (db.showAbsorb and db.absorbText and Z.absorbIds) then return end
	local spell, points = aura.spellId, aura.points
	if issecret(spell) or not Z.absorbIds[spell] or issecret(points) or type(points) ~= "table" then return end
	local left = points[1]
	if left == nil or (not issecret(left) and (type(left) ~= "number" or left <= 0)) then return end
	return AbbreviateNumbers(left)
end

-- mine : icône d'un de mes soins, qui suit les réglages cercle, décompte, fondu et charges ; numbers : secondes
-- restantes sur une autre icône (affaiblissements, contrôle, grande icône, sort que je ne peux pas relancer)
local function ShowAura(icon, unit, aura, mine, numbers)
	local id = aura.auraInstanceID
	local db = Z.db
	icon.texture:SetTexture(aura.icon)
	icon.texture:SetDesaturated(false)
	icon.texture:SetVertexColor(1, 1, 1)
	local duration = GetAuraDuration(unit, id)
	icon.duration = mine and duration or nil
	if duration then
		icon.cooldown:SetCooldownFromDurationObject(duration)
	else
		icon.cooldown:Clear()
	end
	-- Cercle et décompte sont dessinés par le jeu : ils marchent en combat, même sur une durée secrète
	icon.cooldown:SetDrawSwipe(not mine or db.hotSwipe)
	if mine then numbers = db.hotCountdown end
	Z.SetCountdown(icon, numbers)
	icon.count:SetText(mine and ShieldLeft(aura) or (not mine or db.hotCharges) and GetAuraCount(unit, id, 2, 99) or "")
	icon:SetAlpha(1)
	if mine and db.hotFade then Z.FadeIcon(icon) end
	icon:Show()
end

-- Icône d'affaiblissement : ses secondes (« debuffCountdown ») et son liseré à la couleur de son type
-- (« showDispel » ; la courbe rend le noir sans type), noir sinon
local function ShowDebuff(icon, unit, aura)
	local db = Z.db
	ShowAura(icon, unit, aura, false, db.debuffCountdown)
	local color = db.showDispel and GetDispelColor(unit, aura.auraInstanceID, Z.EdgeCurve())
	if color then icon.border:SetColor(color:GetRGBA()) else icon.border:SetColor(0, 0, 0, 1) end
end

-- Icône qui s'efface : le jeu donne l'opacité à partir des secondes restantes (valeur parfois secrète)
function Z.FadeIcon(icon)
	local duration = icon.duration
	if duration and fadeCurve and duration.EvaluateRemainingDuration then
		local ok, alpha = pcall(duration.EvaluateRemainingDuration, duration, fadeCurve)
		if ok and alpha then icon:SetAlpha(alpha) end
	end
end

-- Appelé 2 fois par seconde avec le contrôle de portée, seulement si le réglage est coché
function Z.FadeHots(b)
	for _, icon in ipairs(b.hots) do
		if icon:IsShown() then Z.FadeIcon(icon) end
	end
end

-- Barre fine numéro « index » : elle se vide avec la durée restante du soin
-- Barre fine numéro « index » de mes soins (style « Barres ») : dans la zone des icônes de mes soins, côte à côte
-- (Z.AuraRows, rows.bars : point F), plus le décalage de l'éditeur
local function GetBar(b, index, row, dx, dy)
	local bar = b.hotBars[index]
	if not bar then
		bar = CreateFrame("StatusBar", nil, b.over)
		bar:SetStatusBarTexture(UI.WHITE)
		bar.bg = UI.Tex(bar, "BACKGROUND", 0, 0, 0, 0.6)
		bar.bg:SetAllPoints()
		local color = BAR_COLORS[index] or BAR_COLORS[1]
		bar:SetStatusBarColor(color[1], color[2], color[3])
		b.hotBars[index] = bar
	end
	bar:SetSize(row.w, row.h)
	Z.RowSpot(b, bar, row, index, dx, dy)
	return bar
end

local function ShowBar(bar, unit, aura)
	local duration = GetAuraDuration(unit, aura.auraInstanceID)
	if not (duration and bar.SetTimerDuration and pcall(bar.SetTimerDuration, bar, duration, IMMEDIATE, REMAINING)) then
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(1)
	end
	bar:Show()
end

----------------------------------------------------------------------------------------------------
-- Coins : un carré de couleur par sort choisi. Il se vide avec la durée du soin, comme un sablier.
----------------------------------------------------------------------------------------------------
local CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
Z.CORNERS = CORNERS
local CORNER_COLORS = {
	TOPLEFT = { 0.35, 0.95, 0.45 }, TOPRIGHT = { 0.30, 0.80, 1.00 },
	BOTTOMLEFT = { 1.00, 0.85, 0.30 }, BOTTOMRIGHT = { 1.00, 0.50, 0.85 },
}
Z.CORNER_COLORS = CORNER_COLORS
local CORNER_SIGN = { TOPLEFT = { 1, -1 }, TOPRIGHT = { -1, -1 }, BOTTOMLEFT = { 1, 1 }, BOTTOMRIGHT = { -1, 1 } }
Z.CORNER_SIGN = CORNER_SIGN

-- Mes coins pour la classe jouée : { TOPLEFT = "Récupération", ... } ; sans coin, une table vide partagée (lue
-- seulement), pas une nouvelle à chaque appel
local NO_CORNERS = {}
function Z.MyCorners()
	return Z.db.cornerSpells[Z.class] or NO_CORNERS
end

-- Taille des carrés, et place que les autres icônes laissent libre quand un coin est pris
local function CornerSize(b)
	return math.max(6, math.floor((b.iconSize or 12) * 0.55 + 0.5))
end
Z.CornerSize = CornerSize
function Z.CornerShift(b, point)
	local name = Z.MyCorners()[point]
	return (name and name ~= "") and CornerSize(b) + 2 or 0
end

local function GetCorner(b, point)
	b.corners = b.corners or {}
	local square = b.corners[point]
	if not square then
		square = CreateFrame("Frame", nil, b.over)
		square:SetFrameLevel(b.over:GetFrameLevel() + 3) -- (+4 : la perte de contrôle, Loss.lua)
		square.fill = square:CreateTexture(nil, "ARTWORK")
		square.fill:SetAllPoints()
		square.border = UI.Border(square, 1, 1)
		square.border:SetColor(0, 0, 0, 1)
		square.cooldown = CreateFrame("Cooldown", nil, square, "CooldownFrameTemplate")
		square.cooldown:SetAllPoints()
		square.cooldown:SetReverse(true)
		square.cooldown:SetHideCountdownNumbers(true)
		square.cooldown:SetDrawEdge(false)
		b.corners[point] = square
	end
	local size, sign = CornerSize(b), CORNER_SIGN[point]
	local color = CORNER_COLORS[point]
	square.fill:SetColorTexture(color[1], color[2], color[3], 1)
	square:SetSize(size, size)
	square:ClearAllPoints()
	square:SetPoint(point, b.over, point, sign[1] * 2, sign[2] * 2)
	return square
end
Z.CornerSquare = GetCorner -- aussi pour les fausses cases (mode test, case témoin)

----------------------------------------------------------------------------------------------------
-- Place de chaque rangée d'icônes : celle d'origine, plus le décalage de l'éditeur de placement (Z.Offset).
-- Les vraies cases, le mode test et la case d'exemple de l'éditeur passent tous par ici.
----------------------------------------------------------------------------------------------------
-- Icône numéro « index » d'une rangée de Z.AuraRows (Themes.lua) : elle passe à la ligne après row.perLine icônes
-- Place de l'élément numéro « index » d'une rangée de Z.AuraRows (icônes, ou barres fines : row.w × row.h), plus
-- le décalage de l'éditeur : un seul calcul pour les deux
function Z.RowSpot(b, region, row, index, dx, dy)
	local w, h = row.w or row.size, row.h or row.size
	local column, line = (index - 1) % row.perLine, math.floor((index - 1) / row.perLine)
	-- (accrochée au milieu d'un bord, Barre et Bandeau : ses lignes centrées sur row.y, comme son conteneur et
	-- l'éditeur de placement la comptent)
	local y = row.y
	if row.lines > 1 and not row.point:find("TOP") and not row.point:find("BOTTOM") then
		y = y - row.dirY * (row.lines - 1) * (h + 2) / 2
	end
	region:ClearAllPoints()
	region:SetPoint(row.point, row.relative == "HP" and b.hp or b.over, row.point,
		row.x + dx + row.dirX * column * (w + 2), y + dy + row.dirY * line * (h + 2))
end

local function RowIcon(b, list, index, row, dx, dy)
	local icon = list[index]
	if not icon then
		icon = NewIcon(b)
		list[index] = icon
	end
	icon:SetSize(row.size, row.size)
	Z.RowSpot(b, icon, row, index, dx, dy)
	return icon
end

-- edge : liseré (Z.OTHER_HOT_EDGE, gris, pour le soin d'un autre soigneur), noir sinon (la place a pu le porter)
function Z.HotIcon(b, index, edge)
	local dx, dy = Z.Offset("hots")
	local icon = RowIcon(b, b.hots, index, (b.rows or Z.AuraRows()).hots, dx, dy)
	if edge then icon.border:SetColor(edge[1], edge[2], edge[3], 1) else icon.border:SetColor(0, 0, 0, 1) end
	return icon
end

function Z.HotBar(b, index)
	local dx, dy = Z.Offset("hots")
	return GetBar(b, index, (b.rows or Z.AuraRows()).bars, dx, dy)
end

-- mine : un affaiblissement que je peux dissiper, plus grand que les autres (réglage « dispelBig », row.big) : il pousse
-- les suivants sur sa ligne, et la ligne du dessus. Les icônes d'une rangée se posent dans l'ordre, de la première à la dernière.
function Z.DebuffIcon(b, index, mine)
	local dx, dy = Z.Offset("debuffs")
	local row = (b.rows or Z.AuraRows()).debuffs
	if row.big then
		local line = math.floor((index - 1) / row.perLine)
		local raised = false
		for i = 1, index - 1 do
			if b.debuffs[i] and b.debuffs[i].zBig then
				if math.floor((i - 1) / row.perLine) == line then dx = dx + row.dirX * row.extra else raised = true end
			end
		end
		if raised then dy = dy + row.dirY * row.extra end
	end
	local icon = RowIcon(b, b.debuffs, index, row, dx, dy)
	icon.zBig = row.big and mine and true or nil
	if icon.zBig then
		icon:SetSize(row.big, row.big)
		-- hors de la case : centrée sur la ligne, comme les petites
		if row.outside then Z.RowSpot(b, icon, row, index, dx, dy + math.floor(row.extra / 2)) end
	end
	return icon
end

-- C101 : l'icône de l'affaiblissement qui bloque un de mes sorts, à la dernière place des affaiblissements quand la
-- case est trop courte (Z.LockoutUnder) ; nil si elle a sa place au bout de mes soins, ou si « shown » affaiblissements
-- montrés prennent déjà toute la rangée
function Z.LockoutUnderIcon(b, shown)
	local rows = b.rows or Z.AuraRows()
	local under, last = Z.LockoutUnder(rows)
	if under and not last then -- sa place à elle (C105) : son icône à part, jamais celle d'un affaiblissement
		b.lockIcons = b.lockIcons or {}
		return RowIcon(b, b.lockIcons, 1, under, 0, 0)
	end
	if not under or shown >= last then return nil end
	local icon = Z.DebuffIcon(b, last)
	local dx, dy = Z.Offset("debuffs")
	icon:ClearAllPoints()
	icon:SetPoint(under.point, under.relative == "HP" and b.hp or b.over, under.point, under.x + dx, under.y + dy)
	Z.DispelBadge(icon, nil)
	return icon
end

-- Boisson d'un soigneur : à côté de son icône de mana basse, à la même taille et avec le même décalage (éditeur
-- de placement). Tuile, Carré (coin haut gauche) : en dessous (à droite si elle irait sur les affaiblissements) ; Barre,
-- Bandeau : à droite, vers l'intérieur (en dessous ou au-dessus si elle irait sur les gros défensifs d'une case très
-- haute ; à gauche si elle est poussée trop à droite). Rend x, y, la taille, le
-- point, le cadre ("HP" ou "CELL") et le point du cadre.
function Z.DrinkPlace(b)
	local dx, dy = Z.Offset("lowMana")
	local rows = (b and b.rows) or Z.AuraRows()
	local home, def = rows.homes.lowMana, rows.defensives
	local W, H = Z.CellSize()
	local size, x, y = home.w, home.x + dx, home.y + dy
	if home.point == "TOPLEFT" then
		if H + y - 2 * size - 2 < rows.lowTop then x = x + size + 2 else y = y - size - 2 end
	else
		local crowded = Z.db.showDefensives and x + 2 * size + 4 > W + def.x - def.width
		if crowded and H / 2 + y - 1.5 * size - 8 > rows.buffW then
			y = y - size - 2
		elseif crowded and H / 2 + y + 1.5 * size + 4 < H then
			y = y + size + 2
		else
			x = x + size + 2
			-- Bandeau bas (lot B) : mes buffs à côté du rôle, la boisson se pose après eux (elle peut passer sur le nom)
			local buff = rows.homes.buff
			if Z.db.missingBuffs and buff.x > home.x and x < buff.x + (rows.buffFit or 1) * (rows.buffW + 2) then
				x = buff.x + (rows.buffFit or 1) * (rows.buffW + 2)
			end
		end
		if x + size > W - 4 then x = x - 2 * (size + 2) end
	end
	return x, y, size, home.point, home.relative, home.relPoint
end

function Z.DrinkIcon(b)
	b.drinkList = b.drinkList or {}
	local icon = b.drinkList[1]
	if not icon then
		icon = NewIcon(b)
		b.drinkList[1] = icon
	end
	local x, y, size, point, relative, relPoint = Z.DrinkPlace(b)
	icon:SetSize(size, size)
	icon:ClearAllPoints()
	icon:SetPoint(point, relative == "HP" and b.hp or b.over, relPoint, x, y)
	icon:SetFrameLevel(b.over:GetFrameLevel() + 10) -- devant la couronne du chef (+9, Frames.lua : C99)
	b.drinkIcon = icon
	return icon
end

-- Icône assombrie d'un sort que je ne peux pas relancer
function Z.DarkenIcon(icon)
	icon.texture:SetDesaturated(true)
	icon.texture:SetVertexColor(Z.LOCKOUT_SHADE, Z.LOCKOUT_SHADE, Z.LOCKOUT_SHADE)
end

-- Liseré des gros défensifs (bleu clair) et du contrôle subi (rouge) : on les distingue des affaiblissements.
-- « Distinguer » (réglage « defStyle », 1.75.0, maquette du ciblage) : or pour un défensif reçu d'un autre, vert pour
-- le vôtre ; le sien garde le bleu.
Z.DEFENSIVE_EDGE = { 0.45, 0.80, 1.00 }
Z.DEFENSIVE_OTHER_EDGE = { 1.00, 0.82, 0.00 } -- (#ffd100)
Z.DEFENSIVE_MINE_EDGE = { 0.25, 0.86, 0.35 } -- (#3fdc5a)
Z.CONTROL_EDGE = { 1.00, 0.30, 0.20 }

-- Le gros défensif posé par vous, avec « Distinguer » : un quart plus grand (20 pixels pour 16, comme un
-- affaiblissement à dissiper agrandi), à la place des autres et par-dessus. Accroché au même coin en Tuile et en
-- Carré (il grandit vers le haut et la gauche, dans la case) ; centré sur la même place en Barre et en Bandeau.
-- row : la rangée des défensifs (Z.AuraRows) ; rend une rangée d'une icône, à sa taille.
function Z.MyDefensiveRow(row)
	local mine = {}
	for key, value in pairs(row) do mine[key] = value end
	local size = math.floor(row.size * 1.25 + 0.5)
	if row.point == "RIGHT" or row.point == "LEFT" then mine.x = row.x - row.dirX * math.floor((size - row.size) / 2) end
	mine.size, mine.width, mine.height, mine.perLine, mine.lines = size, size, size, 1, 1
	return mine
end

-- kind : "OTHER" (reçu d'un autre, or), "MINE" (le vôtre, vert et plus grand), sinon le liseré bleu
local DEFENSIVE_EDGES = { OTHER = Z.DEFENSIVE_OTHER_EDGE, MINE = Z.DEFENSIVE_MINE_EDGE }
function Z.DefensiveIcon(b, index, kind)
	local dx, dy = Z.Offset("defensives")
	b.defensives = b.defensives or {}
	local row = (b.rows or Z.AuraRows()).defensives
	local icon = RowIcon(b, b.defensives, index, kind == "MINE" and Z.MyDefensiveRow(row) or row, dx, dy)
	local edge = DEFENSIVE_EDGES[kind] or Z.DEFENSIVE_EDGE
	icon.border:SetColor(edge[1], edge[2], edge[3], 1)
	return icon
end

-- Une icône à la place et à la taille du contrôle (point C), à son niveau, liseré rouge des contrôles
local function CenterIcon(b, listKey, iconKey, level)
	local dx, dy = Z.Offset("controls")
	b[listKey] = b[listKey] or {}
	local icon = RowIcon(b, b[listKey], 1, (b.rows or Z.AuraRows()).controls, dx, dy)
	b[iconKey] = icon
	icon:SetFrameLevel(b.over:GetFrameLevel() + level)
	icon.border:SetColor(Z.CONTROL_EDGE[1], Z.CONTROL_EDGE[2], Z.CONTROL_EDGE[3], 1)
	return icon
end

-- Contrôle et affaiblissement important : au centre, l'un sur l'autre (point C), le contrôle par-dessus, comme les
-- conteneurs du jeu (Containers.lua) ; l'icône centrale reste dessous (Frames.lua)
function Z.ControlIcon(b)
	return CenterIcon(b, "controlList", "controlIcon", 5)
end

-- Perte de contrôle (Loss.lua, 1.72.0) : à la place et à la taille du contrôle, un cran dessous (+4, sous le contrôle
-- +5 et ses conteneurs) : quand le jeu montre le contrôle comme une aura, il la couvre, une seule icône se voit
function Z.LossIcon(b)
	local icon = CenterIcon(b, "lossList", "lossIcon", 4)
	local cooldown = icon.cooldown
	if not cooldown.cell then -- la fin du cadran relit la case (le jeu ne prévient pas toujours) : elle se cache, ou une autre suit
		cooldown.cell = b
		cooldown:SetScript("OnCooldownDone", function(self) Z:Try("perte de contrôle", Z.UpdateLoss, self.cell) end)
	end
	return icon
end

-- Sauvetage prêt (Rescue.lua, 1.75.0) : l'icône de mon sort d'urgence, à la place et à la taille du contrôle, par-dessus
-- les icônes du centre (+6 ; sous le contrôle à dissiper, +8, le nom et les textes, +9), liseré vert, sans cadran.
-- Replacée seulement quand les rangées de la case changent (Style) : elle suit chaque changement de vie.
Z.RESCUE_EDGE = { 0.25, 0.86, 0.35 } -- (#3fdc5a, maquette du ciblage : addVie)
Z.RESCUE_BLOCKED_EDGE = { 0, 0, 0 }
-- blocked (mode test et bandes des options) : l'image de l'affaiblissement qui bloque mon sort, grise, comme le jeu la
-- dessine par-dessus sur une vraie case (Containers.lua, « rescueLock »)
function Z.RescueIcon(b, blocked)
	local icon, rows, texture = b.rescueIcon, b.rows, blocked or Z.RescueTexture()
	if not icon or not rows or icon.zRows ~= rows then
		icon = CenterIcon(b, "rescueList", "rescueIcon", 6)
		icon.border:SetFrameLevel(icon:GetFrameLevel()) -- (sous l'icône grise du jeu, +7 : son liseré vert ne dépasse pas)
		icon.zRows, icon.zBlocked = rows, nil -- (nil : liseré et couleurs reposés plus bas)
		icon.cooldown:Clear()
		icon.count:SetText("")
	end
	if icon.zTexture ~= texture then
		icon.texture:SetTexture(texture)
		icon.zTexture = texture
	end
	blocked = blocked and true or false
	if icon.zBlocked ~= blocked then
		icon.zBlocked = blocked
		local edge = blocked and Z.RESCUE_BLOCKED_EDGE or Z.RESCUE_EDGE
		icon.border:SetColor(edge[1], edge[2], edge[3], 1)
		icon.texture:SetDesaturated(false)
		icon.texture:SetVertexColor(1, 1, 1)
		if blocked then Z.DarkenIcon(icon) end
	end
	return icon
end

-- Cache l'icône du sauvetage et son voile (l'affaiblissement qui bloque mon sort, dessiné par le jeu)
function Z.HideRescue(b)
	if b.rescueIcon then b.rescueIcon:Hide() end
	if b.rescueVeil then b.rescueVeil:SetAlpha(0) end
	if b.rescueVeilOther then b.rescueVeilOther:SetAlpha(0) end
end

function Z.BigIcon(b)
	local dx, dy = Z.Offset("big")
	b.bigList = b.bigList or {}
	local home = (b.rows or Z.AuraRows()).homes.big
	b.bigIcon = GetIcon(b, b.bigList, 1, home.point, home.x + dx, home.y + dy, 1, home.w)
	b.bigIcon:SetFrameLevel(b.over:GetFrameLevel() + 3)
	return b.bigIcon
end

-- Place de mes buffs (x, y du coin bas gauche du premier, taille, sens) : Tuile et Carré, en bas à droite juste
-- avant les gros défensifs, puis vers la gauche ; Barre et Bandeau, en bas à gauche après le carré de coin, puis
-- vers la droite (Z.AuraRows, homes.buff)
function Z.BuffMarkPlace(b)
	local dx, dy = Z.Offset("buff")
	local rows = b.rows or Z.AuraRows()
	local home = rows.homes.buff
	return home.x + dx, home.y + dy, rows.buffW, rows.buffDir
end

-- Icône numéro « index » des buffs à reposer (gris à bord rouge), sur la barre de vie : au-dessus de la mana
function Z.BuffIcon(b, index)
	local x, y, size, dir = Z.BuffMarkPlace(b)
	b.buffList = b.buffList or {}
	local icon = GetIcon(b, b.buffList, index or 1, "BOTTOMLEFT", x, y, dir, size, b.hp)
	b.buffIcon = b.buffList[1]
	return icon
end

-- Buffs à reposer qui ont encore leur place après « uniques » buffs uniques : la zone de mes buffs, jamais sur les
-- affaiblissements ni sous le nom (point F, rows.buffFit) ; petite case qui manque de place : un seul (point E).
-- Vraies cases, mode test, case témoin et case d'exemple de l'éditeur.
function Z.BuffRoom(b, uniques)
	local rows = b.rows or Z.AuraRows()
	local room = math.max(0, (rows.buffFit or 1) - uniques)
	if Z.Retreated(rows, "buff") then room = math.min(room, 1) end
	return room
end

function Z.HideBuffIcons(b, from)
	for index = from or 1, #(b.buffList or {}) do b.buffList[index]:Hide() end
end

local function ShowCorner(square, unit, aura)
	local duration = GetAuraDuration(unit, aura.auraInstanceID)
	if duration then square.cooldown:SetCooldownFromDurationObject(duration) else square.cooldown:Clear() end
	square:Show()
end

----------------------------------------------------------------------------------------------------
-- Reconnaître mes soins en combat. Le jeu y cache le nom des auras, mais pas leur numéro (auraInstanceID) :
--   1. un nom lu une fois (hors combat, ou sort resté lisible) est retenu pour ce numéro ;
--   2. quand je lance un de mes sorts (mon propre sort reste lisible), les auras à moi qui apparaissent
--      dans le même instant sur un joueur reçoivent ce nom.
-- Rien n'est lu en boucle : seulement à l'arrivée d'une aura.
----------------------------------------------------------------------------------------------------
local known, knownCount = {}, 0       -- numéro d'aura -> nom de mon sort
-- Buffs de cette ligne qu'un autre joueur lui a posés (présents, mais pas de moi) : { [nom] = true }, sinon nil.
-- Une version supérieure compte pour la simple (check.covers, Data.lua : bénédictions).
local function PosedByOthers(check, present, mine)
	local taken
	for name in pairs(check.names) do
		if present[name] and not mine[name] then
			taken = taken or {}
			taken[check.covers and check.covers[name] or name] = true
		end
	end
	return taken
end

local lastCast, lastCastTime = nil, 0
local CAST_WINDOW = 0.3               -- secondes entre mon sort et l'aura qu'il pose

-- Un de mes sorts suivis (soins suivis ou coins) ? Seuls ceux-là sont retenus, ici et à mon lancer
local function Wanted(name)
	if Z.trackedNames[name] or Z.db.extraTracked[name] then return true end
	for _, wanted in pairs(Z.MyCorners()) do
		if wanted == name then return true end
	end
end

-- Seuls mes sorts suivis entrent dans la table (tout le groupe passe par NoteAuraChanges) : à 400, elle était vidée,
-- et mes soins posés avant le combat perdaient leur coin
local function Remember(id, name)
	if issecret(id) or issecret(name) or not id or not name or known[id] == name or not Z.db or not Wanted(name) then return end
	if not known[id] then
		knownCount = knownCount + 1
		if knownCount > 400 then wipe(known) knownCount = 1 end -- garde-fou : jamais plus de 400 numéros
	end
	known[id] = name
end

-- Nom d'une de mes auras : lisible, sinon retrouvé par son numéro, sinon nil (secret et inconnu)
local function AuraName(aura)
	local name, id = aura.name, aura.auraInstanceID
	if not issecret(name) then
		Remember(id, name)
		return name
	end
	if id and not issecret(id) then return known[id] end
end
Z.AuraName = AuraName

local function IsMine(unit, id)
	if not IsFilteredOut or not id or issecret(id) then return false end
	local ok, out = pcall(IsFilteredOut, unit, id, "HELPFUL|PLAYER")
	return ok and out == false
end

-- Appelé par la case à chaque UNIT_AURA, avec le détail des changements donné par le jeu.
-- En donjon, le jeu peut rendre ce détail secret (les listes elles-mêmes, ou chaque aura) : on ne le lit alors
-- pas, et la mise à jour des icônes se fait quand même (Frames.lua, UNIT_AURA).
function Z.NoteAuraChanges(b, info)
	if type(info) ~= "table" or issecret(info) then return end
	local removed, added = info.removedAuraInstanceIDs, info.addedAuras
	if type(removed) == "table" and not issecret(removed) then
		for _, id in ipairs(removed) do
			if not issecret(id) and known[id] then
				known[id] = nil
				knownCount = knownCount - 1
			end
		end
	end
	if type(added) == "table" and not issecret(added) then
		local recent = lastCast and GetTime() - lastCastTime <= CAST_WINDOW
		for _, aura in ipairs(added) do
			local id = type(aura) == "table" and not issecret(aura) and aura.auraInstanceID
			if not id then
				-- aura secrète : rien à retenir
			elseif not issecret(aura.name) then
				-- le même soin posé par un autre joueur de ma classe n'est pas le mien
				if Z.db and Wanted(aura.name) and IsMine(b.unit, id) then Remember(id, aura.name) end
			elseif recent and IsMine(b.unit, id) then
				Remember(id, lastCast)
			end
		end
	end
end

local castWatcher = CreateFrame("Frame")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
local function OnMyCast(spellID)
	if not spellID or issecret(spellID) or not GetSpellName or not Z.db then return end
	local name = Z.SpellName(spellID) -- comme Z.choiceNames (Data.lua)
	if not name or issecret(name) then return end
	-- enchantement d'arme, aura, bouclier ou armure lancé, quel que soit son rang : c'est lui que le panneau des buffs
	-- proposera ensuite
	local choice = Z.choiceNames and Z.choiceNames[name]
	if choice then Z.NoteChoice(choice.line, choice.id) end
	if Wanted(name) then
		lastCast, lastCastTime = name, GetTime()
	end
end
castWatcher:SetScript("OnEvent", function(_, _, _, _, spellID) Z:Try("mes sorts lancés", OnMyCast, spellID) end)

-- Mon enchantement d'arme posé ou fini (chaman) : ma case relit ses buffs manquants. Événements absents d'un
-- client : ignorés sans erreur.
local weaponTip -- infobulle de l'arme lue (WeaponLeft) : { left = secondes ou false, at = GetTime() }
local weaponWatcher = CreateFrame("Frame")
pcall(weaponWatcher.RegisterEvent, weaponWatcher, "WEAPON_ENCHANT_CHANGED")
pcall(weaponWatcher.RegisterUnitEvent, weaponWatcher, "UNIT_INVENTORY_CHANGED", "player")
local function QueueMe()
	for _, b in ipairs(Z.buttons or {}) do
		if Z.IsMe(b.unit) then Z.QueueAuras(b) end
	end
	Z.QueueAuras(Z.hiddenSelf) -- (seul, sans ma case)
end
local function WeaponChanged()
	weaponTip = nil -- l'infobulle de l'arme sera relue (WeaponLeft)
	QueueMe()
end
local weaponAgain = false -- une seconde lecture, une demi-seconde après : le jeu peut prévenir avant d'être à jour
weaponWatcher:SetScript("OnEvent", function()
	if not (Z.weaponIds and next(Z.weaponIds) and Z.buttons) then return end
	WeaponChanged()
	if weaponAgain then return end
	weaponAgain = true
	C_Timer.After(0.5, function() weaponAgain = false Z:Try("arme", WeaponChanged) end)
end)

-- Buff proposé seulement quand il est lançable (Cri de guerre, Z.BuffCastable) : le jeu prévient à chaque changement de
-- rage, jusqu'à dix fois par seconde ; ma case ne se relit que si la réponse change. Écouté seulement si j'en ai un.
local castable = {} -- [ligne de buff] = dernière réponse
local castableWatcher = CreateFrame("Frame")
local function CheckCastable()
	local changed = false
	for _, entry in pairs(castable) do
		local now = Z.BuffCastable(entry.check)
		if now ~= entry.now then entry.now, changed = now, true end
	end
	if changed then QueueMe() end
end
castableWatcher:SetScript("OnEvent", function() Z:Try("buff lançable", CheckCastable) end)
function Z.WatchCastable()
	wipe(castable)
	for _, check in ipairs(Z.buffChecks) do
		if check.usable then castable[check.id] = { check = check, now = Z.BuffCastable(check) } end
	end
	if next(castable) then pcall(castableWatcher.RegisterEvent, castableWatcher, "SPELL_UPDATE_USABLE")
	else castableWatcher:UnregisterAllEvents() end
end

-- Cache toutes les icônes d'une case (changement de style ou de taille)
function Z.HideAuras(b)
	if b.corners then for _, square in pairs(b.corners) do square:Hide() end end
	for _, list in ipairs({ b.hots, b.hotBars, b.debuffs, b.defensives or {}, b.lockIcons or {} }) do
		for _, element in ipairs(list) do element:Hide() end
	end
	if b.controlIcon then b.controlIcon:Hide() end
	if b.bigIcon then b.bigIcon:Hide() end
	Z.HideBuffIcons(b)
	if b.drinkIcon then b.drinkIcon:Hide() end
	if b.glow then b.glow:Hide() end
	Z.HideRescue(b) -- (sauvetage prêt : revient au prochain changement de vie)
	-- perte de contrôle (Loss.lua) : cachée, ou remise à sa nouvelle place sur une vraie case qui l'écoute
	if Z.UpdateLoss then Z.UpdateLoss(b) end
end

-- Contour lumineux qui pulse autour de la case. Le cadre porteur reçoit l'opacité décidée par le jeu,
-- la bordure à l'intérieur porte l'animation : les deux ne se gênent pas.
local function GetGlow(b)
	if b.glow then return b.glow end
	local glow = CreateFrame("Frame", nil, b.over)
	glow:SetAllPoints()
	glow:SetFrameLevel(b.over:GetFrameLevel() + 2)
	local border = UI.Border(glow, 2, 2)
	border:SetColor(1, 0.82, 0.25, 1)
	border:SetRounded(Z.db.corners == "ROUND")
	glow.border = border
	local pulse = border:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local fade = pulse:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.3)
	fade:SetDuration(0.6)
	glow:SetScript("OnShow", function() pulse:Play() end)
	pulse:Play()
	b.glow = glow
	return glow
end
Z.ImportantGlow = GetGlow -- (le même contour sur une fausse case de bande, Preview.lua)

----------------------------------------------------------------------------------------------------
-- Auras privées : le jeu cache certains affaiblissements de boss aux addons, mais accepte de les dessiner
-- lui-même à une place qu'on lui indique (une « ancre »). Lyorune ne sait ni lesquels ni combien : il réserve
-- deux emplacements. Les ancres suivent le joueur de la case et sont refaites quand un réglage change.
----------------------------------------------------------------------------------------------------
local PRIVATE_SLOTS = 2
local PRIVATE_OFFSETS = { CENTER = { 0, 0 }, TOP = { 0, -2 }, BOTTOM = { 0, 2 }, LEFT = { 2, 0 }, RIGHT = { -2, 0 } }

-- Le cadre qui reçoit les auras privées : place choisie dans les options, plus le décalage de l'éditeur
function Z.PrivateHolder(b)
	local db = Z.db
	-- (taille au plus : bornée à la place libre au centre, point F)
	local rows = b.rows or Z.AuraRows()
	local size, point = rows.privateSize, db.privateAuraPoint
	local offset = PRIVATE_OFFSETS[point] or PRIVATE_OFFSETS.CENTER
	-- (Barre, Bandeau : « Centre » est le milieu de la place du nom, avant les rangées : rows.privateX)
	local centered = offset == PRIVATE_OFFSETS.CENTER
	local shift, rise = centered and rows.privateX or 0, centered and rows.privateY or 0
	local dx, dy = Z.Offset("private")
	local holder = b.privateHolder
	if not holder then
		holder = CreateFrame("Frame", nil, b.over)
		holder:SetFrameLevel(b.over:GetFrameLevel() + 10) -- au-dessus des icônes et des textes de la case (+9, Frames.lua)
		b.privateHolder = holder
	end
	holder:SetSize(PRIVATE_SLOTS * (size + 2) - 2, size)
	holder:ClearAllPoints()
	holder:SetPoint(point, b.over, point, offset[1] + shift + dx, offset[2] + rise + dy)
	return holder, size
end
Z.PRIVATE_SLOTS = PRIVATE_SLOTS
Z.PRIVATE_OFFSETS = PRIVATE_OFFSETS -- pour borner leur décalage au bord de la case (Placement.lua)

function Z.AnchorPrivateAuras(b)
	if b.privateAnchors then
		for _, id in ipairs(b.privateAnchors) do pcall(RemovePrivateAnchor, id) end
		b.privateAnchors = nil
	end
	local db = Z.db
	if not (b.unit and db.privateAuras and AddPrivateAnchor and RemovePrivateAnchor) then
		if b.privateHolder then b.privateHolder:Hide() end
		return
	end

	local holder, size = Z.PrivateHolder(b)
	holder:Show()

	-- Un cadre par aura, à la taille de son icône (C91) : le jeu étend l'infobulle d'une aura privée à tout son
	-- cadre ; sur un cadre commun, la zone de la seconde recouvrait la première, qui restait muette
	holder.slots = holder.slots or {}
	b.privateAnchors = {}
	for index = 1, PRIVATE_SLOTS do
		local slot = holder.slots[index] or CreateFrame("Frame", nil, holder)
		holder.slots[index] = slot
		slot:SetSize(size, size)
		slot:ClearAllPoints()
		slot:SetPoint("LEFT", holder, "LEFT", (index - 1) * (size + 2), 0)
		local ok, id = pcall(AddPrivateAnchor, {
			unitToken = b.unit,
			auraIndex = index,
			parent = slot,
			showCountdownFrame = true,
			showCountdownNumbers = false,
			iconInfo = {
				iconWidth = size,
				iconHeight = size,
				iconAnchor = { point = "CENTER", relativeTo = slot, relativePoint = "CENTER", offsetX = 0, offsetY = 0 },
			},
		})
		if ok and id then b.privateAnchors[#b.privateAnchors + 1] = id end
	end
end

----------------------------------------------------------------------------------------------------
-- Tri des auras
----------------------------------------------------------------------------------------------------
-- Un de mes sorts suivis ? Si le nom est secret (en combat), on l'affiche dans le doute.
local function IsTracked(aura)
	local name = aura.name
	if issecret(name) then return true end
	return Z.trackedNames[name] or Z.db.extraTracked[name]
end

-- Un gros défensif (Z.defensiveIds) ? Montré alors à part, quel que soit le lanceur (réglage « showDefensives »)
local function IsDefensive(aura)
	local id = aura.spellId
	return Z.db.showDefensives and not issecret(id) and Z.defensiveIds ~= nil and Z.defensiveIds[id] == true
end

-- Le premier gros défensif d'une liste d'auras (de ceux de « only » : Z.defensiveOtherIds), ou nil
local function FirstDefensive(list, only)
	for _, aura in ipairs(list or {}) do
		if IsDefensive(aura) and (not only or only[aura.spellId]) then return aura end
	end
end

-- Un affaiblissement qui bloque un de mes sorts (Âme affaiblie) ? Montré alors au bout de mes soins
local function IsLockout(aura)
	local id = aura.spellId
	return not issecret(id) and Z.lockoutIds ~= nil and Z.lockoutIds[id] == true
end

-- Un soin sur la durée d'un autre soigneur (Z.otherHots) ? Par son nom, lisible hors combat seulement : dans le doute,
-- rien (le filtre « pas les miens » laisse passer tous les autres buffs)
local function IsOtherHot(aura)
	local name = aura.name
	return not issecret(name) and Z.otherHotNames ~= nil and Z.otherHotNames[name] == true
end

-- Icônes du bout de la rangée : Âme affaiblie assombrie, soin d'un autre soigneur bordé de gris
local function DressLockout(b, unit, aura, place)
	local icon = Z.HotIcon(b, place)
	ShowAura(icon, unit, aura, false, Z.db.lockoutCountdown)
	Z.DarkenIcon(icon)
end

local function DressOtherHot(b, unit, aura, place)
	ShowAura(Z.HotIcon(b, place, Z.OTHER_HOT_EDGE), unit, aura, false)
end

-- Au bout de la rangée (après « shown » places prises), au plus « most » auras de « list » qui passent « test » :
-- barre de couleur « barColor », ou icône (« dress » la finit). Rend la dernière place prise.
local function Tail(b, unit, bars, shown, list, most, test, barColor, dress)
	local placed = 0
	for i = 1, #list do
		if placed >= most then break end
		if test(list[i]) then
			shown, placed = shown + 1, placed + 1
			if bars then
				local bar = Z.HotBar(b, shown)
				bar:SetStatusBarColor(barColor[1], barColor[2], barColor[3])
				ShowBar(bar, unit, list[i])
			else
				dress(b, unit, list[i], shown)
			end
		end
	end
	return shown
end

-- La boisson d'un soigneur (Z.drinkIds, Data.lua) ? Lisible hors combat seulement
local function FindDrink(unit)
	for _, aura in ipairs(Auras(unit, "HELPFUL", 40) or {}) do
		local id = aura.spellId
		if not issecret(id) and Z.drinkIds and Z.drinkIds[id] then return aura end
	end
end

-- Dans une liste de noms : par son nom, ou par son numéro tapé (ou pris dans un lien), s'ils se lisent
local function InList(list, aura)
	local name, id = aura.name, aura.spellId
	if name and not issecret(name) and list[name] then return true end
	return id and not issecret(id) and list[tostring(id)] and true or false
end

-- « Toujours montré » (Z.ShownIds, par numéro : lisible hors combat seulement dans cet affichage)
local function IsShown(aura)
	local id = aura.spellId
	return id ~= nil and not issecret(id) and Z.ShownIds()[id] == true
end

-- Mes listes « À mettre en avant » et « Toujours montrés » gagnent sur « À ignorer » ; un sort de départ de
-- « Toujours montrés » décoché est ignoré
local function IsIgnored(aura)
	if InList(Z.db.importantNames, aura) or IsShown(aura) then return false end
	local id = aura.spellId
	if id and not issecret(id) and (Z.ignoredDebuffs[id] or Z.ShownOff()[id]) then
		return true
	end
	return InList(Z.db.ignoredNames, aura)
end

-- « Utiles » (ancien affichage) : rien de plus de 5 minutes ni sans fin (Déserteur, Épuisement) ; une durée
-- secrète laisse l'affaiblissement montré
local function Useful(aura)
	local duration = aura.duration
	if duration == nil or issecret(duration) then return true end
	return duration > 0 and duration <= 300
end

-- Ordre de la rangée des affaiblissements (places de Z.DebuffPlaces) : ceux de ma liste « À mettre en avant » et
-- les « Toujours montrés » (s'ils ont leur place), puis ceux à dissiper (dispellable, déjà bornés), puis les autres
-- (« Tous » et « Utiles »), sans « À ignorer » ni un sort bloqué (lockouts : montré au bout de mes soins). Une aura
-- n'est jamais montrée deux fois (par son numéro d'aura, s'il se lit). Remplit et rend out. Sert aussi à la bande
-- des options (Options.lua, 10g), avec de fausses auras : le même tri que les vraies cases.
local taken = {}
local function Put(out, aura)
	out[#out + 1] = aura
	local id = aura.auraInstanceID
	if id and not issecret(id) then taken[id] = true end
end
local function Taken(aura)
	local id = aura.auraInstanceID
	return id and not issecret(id) and taken[id]
end
function Z.DebuffOrder(harmful, dispellable, lockouts, out, rows)
	wipe(out)
	wipe(taken)
	local listedMax, _, othersMax = Z.DebuffPlaces(rows) -- (rows : la case, qui peut en garder moins)
	local listedShown, shownRow = 0, Z.ShownPlace() > 0
	for i = 1, #harmful do
		if listedShown >= listedMax then break end
		local aura = harmful[i]
		if (InList(Z.db.importantNames, aura) or (shownRow and IsShown(aura))) and not (lockouts and IsLockout(aura)) then
			listedShown = listedShown + 1
			Put(out, aura)
		end
	end
	for _, aura in ipairs(dispellable) do
		if not Taken(aura) then Put(out, aura) end
	end
	local others, useful = 0, Z.db.debuffMode == "USEFUL"
	for i = 1, #harmful do
		if others >= othersMax then break end
		local aura = harmful[i]
		if not Taken(aura) and not IsIgnored(aura) and not (lockouts and IsLockout(aura)) and (not useful or Useful(aura)) then
			others = others + 1
			Put(out, aura)
		end
	end
	return out
end
local debuffOrder = {} -- (la rangée d'une case, refaite à chaque mise à jour)

-- Affaiblissement important : d'abord ceux de ma liste (nom lisible), puis ceux marqués « boss » par le jeu.
-- Renvoie l'aura, « le jeu décide » (marque secrète en combat), et « de ma liste ».
local function FindImportant(harmful)
	for i = 1, #harmful do
		if InList(Z.db.importantNames, harmful[i]) then return harmful[i], false, true end
	end
	for i = 1, #harmful do
		local boss = harmful[i].isBossAura
		if not issecret(boss) and boss then return harmful[i] end
	end
	-- En combat ces informations peuvent être secrètes : on laisse le jeu décider de la visibilité
	local first = harmful[1]
	if first and issecret(first.isBossAura) then return first, true end
end

-- Son d'alerte : une fois par affaiblissement de ma liste posé sur un joueur, au plus toutes les 2 secondes
local lastAlert = 0
local function ImportantSound(b, aura, fromList)
	-- clé stable, en combat comme hors combat : le numéro s'il se lit, sinon le nom lisible ; jamais une valeur
	-- secrète testée, gardée ni comparée
	local name
	if fromList then
		local id, text = aura.spellId, aura.name
		if not issecret(id) and id ~= nil then name = tostring(id)
		elseif not issecret(text) then name = text end
	end
	if name and name ~= b.alertedName and Z.db.importantSound and GetTime() - lastAlert > 2 then
		lastAlert = GetTime()
		PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
	end
	b.alertedName = name
end

local lastSound = 0
local function DispelSound()
	if Z.db.soundDispel and GetTime() - lastSound > 2 then
		lastSound = GetTime()
		PlaySound(3081, "Master")
	end
end

-- Secondes restantes d'un buff : sans fin (ou inconnues) = toujours là
local function Remaining(aura, now)
	local expires = aura.expirationTime
	if issecret(expires) or not expires or expires == 0 then return math.huge end
	return expires - now
end

-- Secondes avant de proposer ce buff à nouveau : ce qui lui reste, moins le seuil « buffRenew », plafonné au quart
-- de sa durée (un buff de 5 minutes n'est jamais proposé avant ses 75 dernières secondes : pas de mana perdue).
-- Durée secrète ou inconnue : le seuil entier.
local function Until(aura, now, margin)
	local left = Remaining(aura, now)
	local duration = aura.duration
	if margin > 0 and not issecret(duration) and type(duration) == "number" and duration > 0 then
		margin = math.min(margin, duration * 0.25)
	end
	return left - margin
end

-- Durée restante écrite dans l'infobulle de mon arme (« Croque-roc 1 (60 min) ») : les formats du jeu, traduits,
-- deviennent des motifs une fois pour toutes ; nil si aucune ligne ne correspond
local tipFormats
local function TipWeaponLeft()
	if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return nil end
	if not tipFormats then
		tipFormats = {}
		for _, f in ipairs({ { ITEM_ENCHANT_TIME_LEFT_SEC, 1 }, { ITEM_ENCHANT_TIME_LEFT_MIN, 60 },
			{ ITEM_ENCHANT_TIME_LEFT_HOURS, 3600 } }) do
			if type(f[1]) == "string" then
				local p = f[1]:gsub("%%%d%$", "%%")      -- « %1$s » : sans numéro
					:gsub("|4[^;]*;", "\1")             -- pluriels du jeu (« heure:heures; »)
					:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
					:gsub("%%s", ".+"):gsub("%%d", "(%%d+)"):gsub("\1", "%%S+")
				tipFormats[#tipFormats + 1] = { "^" .. p .. "$", f[2] }
			end
		end
	end
	local ok, tip = pcall(C_TooltipInfo.GetInventoryItem, "player", 16)
	for _, line in ipairs(ok and type(tip) == "table" and tip.lines or {}) do
		local text = line.leftText
		if type(text) == "string" and not issecret(text) then
			for _, f in ipairs(tipFormats) do
				local n = tonumber(text:match(f[1]))
				if n then return n * f[2] end
			end
		end
	end
end

-- Cette aura vient-elle de moi ? Le lanceur lisible d'abord, sinon le filtre « mes auras » du jeu. Rend vrai,
-- faux, ou nil quand rien n'est sûr (aussi pour mes soins sur la durée, Hots.lua).
function Z.AuraFromMe(unit, aura)
	local source = aura.sourceUnit
	if source and not issecret(source) then
		local same = Z.IsMe(source)
		if same ~= nil then return same end
	end
	local id = aura.auraInstanceID
	if IsFilteredOut and id and not issecret(id) then
		local ok, out = pcall(IsFilteredOut, unit, id, "HELPFUL|PLAYER")
		if ok and not issecret(out) and out ~= nil then return out == false end
	end
	return nil
end
-- (rien de sûr : le buff est traité comme venant de moi, comme avant, repris sous le seuil)
local function FromMe(unit, aura) return Z.AuraFromMe(unit, aura) ~= false end

-- Mon enchantement d'arme principale : secondes restantes (0 : aucun ; inconnu : toujours là). Sans arme en main
-- principale, rien à enchanter. GetWeaponEnchantInfo répond « aucun » sur Forever avec Croque-roc posé (C30) ;
-- C_PaperDollInfo.GetTemporaryEnchantmentInfo le voit (C71 ; documentation du build 71139) et passe en premier. Sans
-- elle : l'infobulle de l'arme a le dernier mot, gardée jusqu'au prochain changement d'arme.
local function WeaponLeft()
	local temporary = C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo
	if not (temporary or GetWeaponEnchantInfo) then return math.huge end
	if GetInventoryItemID then
		local item = GetInventoryItemID("player", 16)
		if not issecret(item) and not item then return math.huge end
	end
	if temporary then
		local ok, info = pcall(temporary, 16)
		if ok then
			if issecret(info) then return math.huge end
			if not info then return 0 end
			local left = info.remainingTimeMs
			if issecret(left) or type(left) ~= "number" or left <= 0 then return math.huge end -- (là, fin inconnue)
			return left / 1000
		end
		if not GetWeaponEnchantInfo then return math.huge end
	end
	local has, expiration = GetWeaponEnchantInfo()
	if issecret(has) or issecret(expiration) then return math.huge end
	if has then return (tonumber(expiration) or 0) / 1000 end
	-- « aucun » relu au bout de 5 s : juste après la connexion, l'infobulle peut ne pas être prête
	if not weaponTip or (not weaponTip.left and GetTime() - weaponTip.at > 5) then weaponTip = { left = TipWeaponLeft() or false, at = GetTime() } end
	if not weaponTip.left then return 0 end
	return math.max(0, weaponTip.left - (GetTime() - weaponTip.at))
end
Z.WeaponLeft = WeaponLeft -- (mode test : ma case du faux groupe, Preview.lua)

-- Relire la case quand un buff passe sous le seuil « buffRenew » (aucun événement du jeu ne le dit) ; un seul
-- rendez-vous par case, le plus proche
local function Recheck(b, seconds)
	if seconds == math.huge then return end
	local now = GetTime()
	local at = now + seconds + 0.5
	if b.buffRecheckAt and b.buffRecheckAt > now and b.buffRecheckAt <= at then return end
	b.buffRecheckAt = at
	C_Timer.After(seconds + 0.5, function()
		if b.buffRecheckAt == at then
			b.buffRecheckAt = nil
			Z.QueueAuras(b)
		end
	end)
end

-- Buff là, mais heure de fin secrète (donjon, C20) : ce qu'en dit la mémoire de mes sorts (BuffMemory.lua), si sa
-- durée a été lue une fois ailleurs ; sinon il reste « là » (jamais proposé à tort). Noté pour /lyorune buffs.
local function EndFromMemory(b, unit, check, own, left, endHidden, now, margin)
	if left ~= math.huge then return left, false end
	local memory
	for name in pairs(check.names) do
		if endHidden[name] then
			b.buffEndHidden = true
			local found = Z.BuffMemoryLeft(unit, name, own, now, margin, true)
			if found then memory = math.max(memory or -math.huge, found) end
		end
	end
	return memory or left, memory ~= nil
end

-- Ce buff de ma liste concerne-t-il ce joueur ? (sur moi seulement, joueurs à mana, jamais un familier, en raid
-- seulement mes groupes à buffer : BuffAssign.lua ; sauf un buff dont la version de groupe touche tout le raid, C58 :
-- un seul sort sert tout le monde, le partage des groupes entre buffeurs n'a plus de sens)
local function Concerns(check, unit, me)
	-- un familier n'est jamais proposé (C28, demande de l'auteur) : la
	-- version de groupe le couvre de toute façon
	if unit:find("pet", 1, true) then return false end
	if check.self and not me then return false end
	if not me and not check.raid and not Z.BuffGroupOK(unit) then return false end
	if Z.BuffNeedsMana(check) and not Z.UsesMana(unit) then return false end
	return Z.BuffFollowed(check) -- version simple ou version de groupe cochée
end
Z.BuffConcerns = Concerns -- aussi pour les repères des buffs dessinés par le jeu (Containers.lua)

-- Buffs de ma liste que ce joueur n'a pas, tous, dans l'ordre de Data.lua : { { check, spell, icon }, ... }, et
-- une clé qui les résume. Hors combat seulement. Un buff qui finit dans moins de « buffRenew » secondes
-- compte comme absent (au plus le quart de sa durée, Until). Heure de fin cachée par le jeu (donjon, même hors
-- combat, C20) : la mémoire de mes sorts dit quand il finit ; rien de su, il compte comme présent.
-- Là où le jeu cache les buffs même hors combat (champ de bataille, arène) : un buff qui reste
-- lisible se lit, les autres viennent de la mémoire (BuffMemory.lua), et un buff inconnu compte comme absent.
-- Une lecture refusée par le jeu (match JcJ) compte comme une liste cachée, pas comme « rien ne manque ».
local function FindMissingBuffs(b, unit)
	b.buffRead, b.buffEndHidden = nil, nil -- pour /lyorune buffs : seulement la dernière lecture faite
	if not (Z.db.missingBuffs or Z.db.buffPanel) or #Z.buffChecks == 0 or b.status or InCombatLockdown() then return end
	if not Z.buffOthers and not Z.IsMe(unit) then -- tous mes buffs sont pour moi (guerrier, chasseur...) : rien à lire sur lui
		local ok, guid = pcall(UnitGUID, unit)
		return nil, nil, { unit = unit, deaths = Z.BuffDeaths(unit), guid = ok and not issecret(guid) and guid or nil }
	end
	local list = Auras(unit, "HELPFUL", 40)
	local refused = not list
	if refused then
		-- lecture refusée : là où le jeu cache les buffs (match JcJ), la mémoire décide (C15) ; ailleurs, rien de sûr
		b.buffRead = "refused"
		if not Z.AurasHidden() then return end
		list = {}
	end
	local now, margin = GetTime(), Z.db.buffRenew
	-- restriction en place : même une liste lisible ne dit pas ce qui manque, seulement ce qui est là
	local restricted = refused or Z.AurasRestricted()
	local present, mine, secret = {}, nil, false
	local endHidden = {} -- noms lisibles dont l'heure de fin est secrète (C20)
	for i = 1, #list do
		local name = list[i].name
		if issecret(name) then
			secret = true
		else
			-- le buff d'un autre joueur compte jusqu'à sa fin, jamais repris avant (C30) : le sien peut être plus fort
			-- (talents), et le jeu refuserait le mien ; seuls mes buffs sont repris sous le seuil « buffRenew »
			local aura = list[i]
			local left = (Z.buffNames[name] and not FromMe(unit, aura)) and Remaining(aura, now) or Until(aura, now, margin)
			present[name] = math.max(present[name] or -math.huge, left)
			if issecret(list[i].expirationTime) then endHidden[name] = true end
		end
	end
	local hidden = restricted or secret
	-- l'absence d'un buff toujours lisible n'est sûre que dans une vraie liste (ni refusée, ni vide sous restriction)
	local trusted = not refused and #list > 0
	if not refused then b.buffRead = secret and "secret" or restricted and "restricted" or "ok" end -- pour /lyorune buffs
	if not hidden then Z.NoteBuffs(unit, list, Z.buffNames, false) end
	local me = Z.IsMe(unit)
	local missing, key, soonest = {}, Z.buffGeneration .. "|", math.huge
	local okGuid, guid = pcall(UnitGUID, unit)
	if not okGuid or issecret(guid) then guid = nil end
	-- pour la case, en combat aussi (C31, Due) ; guid : le même joueur après un changement de groupe en combat
	local watch = { unit = unit, deaths = Z.BuffDeaths(unit), guid = guid }
	for _, check in ipairs(Z.buffChecks) do
		if Concerns(check, unit, me) then
			local left, choice, fromMemory = -math.huge, nil, false -- secondes avant de le proposer à nouveau (absent : jamais assez)
			local own = check.blessing or check.aura
			if check.weapon then
				local weapon = WeaponLeft()
				choice = Z.LastChoice(check)
				if weapon > 0 then
					left = weapon - margin
					soonest = math.min(soonest, weapon) -- l'arme ne prévient pas quand elle s'éteint
				end
			elseif own then
				-- seule une bénédiction ou une aura de moi compte : celle d'un autre paladin ne remplace pas la mienne
				if not mine then
					mine = {}
					local list2 = Auras(unit, "HELPFUL|PLAYER", 16)
					local hidden2 = not list2
					if hidden2 then
						if not Z.AurasHidden() then return end
						list2 = {}
					end
					for i = 1, #list2 do
						local name = list2[i].name
						if issecret(name) then
							hidden2 = true
						else
							mine[name] = math.max(mine[name] or -math.huge, Until(list2[i], now, margin))
							if issecret(list2[i].expirationTime) then endHidden[name] = true end
						end
					end
					if hidden2 or restricted then hidden = true else Z.NoteBuffs(unit, list2, Z.ownNames, true) end
				end
				for name in pairs(check.names) do left = math.max(left, mine[name] or -math.huge) end
				left, fromMemory = EndFromMemory(b, unit, check, own, left, endHidden, now, margin)
				if check.blessing then
					-- bénédictions qu'un autre paladin lui a posées : jamais reprises, la suivante de sa ligne est proposée ;
					-- une version supérieure compte pour la simple (check.covers, Data.lua)
					choice = Z.BlessingFor(check, unit, PosedByOthers(check, present, mine))
					if not choice then left = math.huge end -- aucune choisie, ou toutes déjà posées par d'autres
					-- pour la version supérieure (Z.GreaterPlan) : celle qu'il attend de moi, celle de moi qu'il porte encore
					if check.greater and Z.db.greaterBlessings and not b.extra then
						local held
						for name in pairs(check.names) do
							if (mine[name] or 0) > 0 then held = check.covers and check.covers[name] or name end
						end
						watch.blessing = { unit = unit, guid = guid, choice = choice and choice.id, held = held, unread = hidden or nil }
					end
				elseif check.oneEach and Z.db.auraOther then
					-- auras qu'un autre paladin fait déjà porter (le jeu n'en garde qu'une de chaque sorte) : une autre
					-- des miennes est proposée ; toutes prises, ou rien à proposer, aucune (Z.AuraFor, Data.lua)
					choice = Z.AuraFor(check, PosedByOthers(check, present, mine))
					if not choice then left = math.huge end
				else
					choice = Z.LastChoice(check)
				end
			else
				for name in pairs(check.names) do left = math.max(left, present[name] or -math.huge) end
				left, fromMemory = EndFromMemory(b, unit, check, own, left, endHidden, now, margin)
				choice = check.choices and Z.LastChoice(check) -- (bouclier du chaman, armure du mage)
			end
			-- caché par le jeu : la mémoire (photo d'avant la restriction, mes sorts), relue à la fin du buff retenu
			local remembered = false
			if hidden and left <= 0 and not check.weapon and not (trusted and Z.BuffReadable(check)) then
				for name in pairs(check.names) do
					local memory = Z.BuffMemoryLeft(unit, name, own, now, margin, nil, check)
					if memory then left, remembered = math.max(left, memory), true end
				end
			end
			if choice or not check.blessing then -- (aucune bénédiction à poser : rien à reposer non plus)
				-- (noMana : Esprit divin sur un joueur sans mana, retenu pour suivre le réglage même en combat, Due)
				watch[#watch + 1] = { check = check, names = check.names, own = own, at = now + left,
					noMana = check.everyone and not Z.UsesMana(unit) or nil,
					spell = choice and choice.name or check.spell, icon = choice and choice.icon or check.icon }
			end
			if left <= 0 and not Z.BuffCastable(check) then
				watch.waiting = watch.waiting or {} -- il manque, mais ne peut pas être lancé : proposé dès qu'il peut l'être
				watch.waiting[check.id] = true
			elseif left <= 0 then
				local spell = choice and choice.name or check.spell
				missing[#missing + 1] = { check = check, spell = spell, icon = choice and choice.icon or check.icon }
				key = key .. check.id .. ":" .. spell .. ";"
			elseif margin > 0 or remembered or fromMemory then
				soonest = math.min(soonest, left)
			end
		end
	end
	Recheck(b, soonest)
	if #missing > 0 then return missing, key, watch end
	return nil, nil, watch
end

-- Mes buffs uniques (Bouclier de terre...) sur ce joueur, hors combat seulement. Rend trois listes « nom,nom » (ou
-- nil) : posés et assez longs ; posés mais sous le seuil « buffRenew » (à renouveler sur lui, C30) ; posés par un
-- autre joueur (jamais remplacés, C30). Caché par le jeu : ceux que je lui ai lancés et qui durent encore
-- (BuffMemory.lua).
local function Add(list, name) return (list and list .. "," or "") .. name end

-- Range sur la case ce que la lecture a trouvé ; vrai si quelque chose a changé (le panneau est à relire)
local function StoreBuffs(b, list, key, uniques, renew, others)
	local changed = b.missingKey ~= key or b.myUniques ~= uniques or b.renewUniques ~= renew or b.otherUniques ~= others
		or (b.missingBuff ~= nil) ~= (list ~= nil)
	b.missingBuffs, b.missingBuff, b.missingKey, b.myUniques = list, list and list[1], key, uniques
	b.renewUniques, b.otherUniques = renew, others
	return changed
end

local function FindMyUniques(b, unit)
	if not Z.db.buffPanel or #Z.uniqueChecks == 0 or b.status or InCombatLockdown() then return end
	local list = Auras(unit, "HELPFUL|PLAYER", 16)
	if not list then -- lecture refusée en match (C15) : la mémoire, relue à sa fin (C29)
		if not Z.AurasHidden() then return nil end
		local remembered, soonest = Z.UniquesInMemory(unit)
		if soonest then Recheck(b, soonest) end
		return remembered
	end
	local now, margin = GetTime(), Z.db.buffRenew
	local mine, renew, hidden, seen, soonest = nil, nil, false, {}, math.huge
	for i = 1, #list do
		local name = list[i].name
		if issecret(name) then
			hidden = true
		else
			for _, check in ipairs(Z.uniqueChecks) do
				if check.name == name and not seen[name] then
					seen[name] = true
					local left = Until(list[i], now, margin)
					if left > 0 then
						mine = Add(mine, name)
						soonest = math.min(soonest, left) -- relu quand il passe sous le seuil
					else
						renew = Add(renew, name)
					end
				end
			end
		end
	end
	if not hidden and not Z.AurasRestricted() then
		Z.NoteBuffs(unit, list, Z.ownNames, true)
		Recheck(b, soonest)
		-- celui d'un autre joueur (Gardien de peur d'un autre prêtre...) : le mien ne ferait que le remplacer
		local others
		if C_UnitAuras.GetAuraDataBySpellName then
			for _, check in ipairs(Z.uniqueChecks) do
				if not seen[check.name] then
					local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, check.name, "HELPFUL")
					if ok and aura and not issecret(aura) then others = Add(others, check.name) end
				end
			end
		end
		return mine, renew, others
	end
	-- caché par le jeu : la mémoire de mes sorts, sauf pour un buff que le jeu laisse lire et qui n'est pas dans une
	-- vraie liste (son absence est sûre) ; la case se relit quand le souvenir finit (C29 : aucun événement du jeu)
	local absent
	if #list > 0 then
		for _, check in ipairs(Z.uniqueChecks) do
			if Z.BuffReadable(check) and not seen[check.name] then
				absent = absent or {}
				absent[check.name] = true
			end
		end
	end
	-- lu sous le seuil : à renouveler, jamais cru « assez long » d'après la mémoire
	for name in (renew or ""):gmatch("[^,]+") do
		absent = absent or {}
		absent[name] = true
	end
	local remembered, memorySoon = Z.UniquesInMemory(unit, absent)
	if memorySoon then Recheck(b, memorySoon) end
	return mine or remembered, renew
end

----------------------------------------------------------------------------------------------------
-- Mise à jour des auras d'une case
----------------------------------------------------------------------------------------------------
local UpdateAuras, UpdateBuffs

-- Cases sans conteneurs (client qui n'en a pas) : Lyorune lit les auras et dessine lui-même les icônes
local function UpdateWithReading(b)
	local unit = b.unit
	local db = Z.db
	-- Case cible ou focalisation sur un ennemi : ni soins, ni dissipation, ni buffs à lui montrer
	local enemy = b.extra and UnitCanAttack("player", unit)
	if issecret(enemy) then enemy = false end

	-- 1. Mes soins sur la durée et boucliers ; un sort placé dans un coin n'est plus dans la rangée
	local shown = 0
	local bars = db.hotStyle == "BARS"
	local cornerOf, used = {}, {}
	for point, name in pairs(Z.MyCorners()) do
		if name ~= "" then cornerOf[name] = point end
	end
	local wantCorners = next(cornerOf) ~= nil
	local mine = Z.HotCount(b.rows)
	if not enemy and ((db.showHots and (next(Z.trackedNames) or next(db.extraTracked))) or wantCorners) then
		local list = Auras(unit, "HELPFUL|PLAYER", 16)
		if list then
			for i = 1, #list do
				local aura = list[i]
				local name = wantCorners and AuraName(aura)
				local point = name and cornerOf[name]
				if point then
					if not used[point] then
						used[point] = true
						ShowCorner(GetCorner(b, point), unit, aura)
					end
				elseif db.showHots and shown < mine and IsTracked(aura) and not IsDefensive(aura) then
					shown = shown + 1
					if bars then
						local bar, color = Z.HotBar(b, shown), BAR_COLORS[shown] or BAR_COLORS[1]
						bar:SetStatusBarColor(color[1], color[2], color[3])
						ShowBar(bar, unit, aura)
					else
						ShowAura(Z.HotIcon(b, shown), unit, aura, true)
					end
				end
			end
		end
	end
	-- Âme affaiblie (posée par n'importe qui) : au bout de mes soins, assombrie
	local harmful = not enemy and Auras(unit, "HARMFUL", 8)
	if harmful then Z.NoteSeenDebuffs(harmful) end -- vus sur le groupe : proposés dans « Toujours montrés »
	local lockouts = not enemy and harmful and Z.LockoutCount(b.rows) > 0
	if lockouts then
		shown = Tail(b, unit, bars, shown, harmful, Z.LOCKOUT_COUNT, IsLockout, Z.LOCKOUT_BAR, DressLockout)
	end
	-- Soins sur la durée des autres soigneurs : au bout de la rangée, bordure grise
	local otherCount = not enemy and Z.OtherHotCount(b.rows) or 0
	local others = otherCount > 0 and Auras(unit, Z.OTHER_HOTS, 40) -- en raid, bien des buffs avant le leur
	if others then
		shown = Tail(b, unit, bars, shown, others, otherCount, IsOtherHot, Z.OTHER_HOT_BAR, DressOtherHot)
	end
	if b.corners then
		for point, square in pairs(b.corners) do
			if not used[point] then square:Hide() end
		end
	end
	for i = (bars and 1 or shown + 1), #b.hots do b.hots[i]:Hide() end
	for i = (bars and shown + 1 or 1), #b.hotBars do b.hotBars[i]:Hide() end

	-- 2. Affaiblissements que je peux dissiper moi-même (réglage « dispelCount ») : le filtre RAID du jeu ; mes
	-- propres sorts seulement si le jeu refuse le filtre (une liste vide veut dire « rien à dissiper » : un
	-- affaiblissement Magie que personne ne retire ne doit pas sonner)
	local dispelMax = select(2, Z.DebuffPlaces(b.rows)) -- (une petite case peut en garder moins : Z.DebuffPlaces)
	local dispellable = {}
	local mine = not enemy and Auras(unit, Z.DISPEL_MINE, dispelMax)
	for _, aura in ipairs(mine or {}) do
		if #dispellable < dispelMax then dispellable[#dispellable + 1] = aura end
	end
	if mine == nil and not enemy and harmful then
		for i = 1, #harmful do
			local kind = harmful[i].dispelName
			if #dispellable < dispelMax and kind and not issecret(kind) and Z.canDispel[kind] then
				dispellable[#dispellable + 1] = harmful[i]
			end
		end
	end
	local toDispel = dispellable[1]

	local color = toDispel and db.showDispel and GetDispelColor(unit, toDispel.auraInstanceID, dispelCurve)
	if color then
		if not b.dispel:IsShown() then DispelSound() end
		Z.ShowDispel(b, true, color:GetRGBA())
	else
		Z.ShowDispel(b, false)
	end

	-- 3. Icônes d'affaiblissements : ceux à dissiper en premier, puis les autres (comme les conteneurs du jeu :
	-- une place pour le premier à dissiper, « debuffCount - 1 » pour les autres)
	-- Ceux de ma liste « À mettre en avant » d'abord (deux au plus), quel que soit le mode
	shown = 0
	if db.showDebuffs and harmful then
		local order = Z.DebuffOrder(harmful, dispellable, lockouts, debuffOrder, b.rows)
		-- badge du type sur ceux que je peux dissiper (ancien affichage : seulement quand le type se lit, hors combat)
		local mine = {}
		for _, aura in ipairs(dispellable) do mine[aura] = true end
		for i = 1, #order do
			local icon = Z.DebuffIcon(b, i, mine[order[i]])
			ShowDebuff(icon, unit, order[i])
			Z.DispelBadge(icon, (mine[order[i]] and db.dispelIcon) and order[i].dispelName or nil)
		end
		shown = #order
	end
	for i = shown + 1, #b.debuffs do b.debuffs[i]:Hide() end
	if b.lockIcons then b.lockIcons[1]:Hide() end
	-- case trop courte (C101) : l'Âme affaiblie à la dernière place, si elle est libre et pas déjà montrée
	if db.showDebuffs and harmful and not lockouts and Z.LockoutUnder(b.rows) then
		local found
		for i = 1, #harmful do
			if IsLockout(harmful[i]) then found = harmful[i] break end
		end
		for i = 1, shown do
			if debuffOrder[i] == found then found = nil end
		end
		local icon = found and Z.LockoutUnderIcon(b, shown)
		if icon then
			ShowAura(icon, unit, found, false, db.lockoutCountdown)
			Z.DarkenIcon(icon)
		end
	end

	-- 4. Affaiblissement important : en grand sur la gauche, contour lumineux, son
	local important, gameDecides, fromList
	if harmful and (db.bossDebuffs or db.importantGlow or db.importantSound) then
		important, gameDecides, fromList = FindImportant(harmful)
	end
	if important and db.bossDebuffs then
		ShowAura(Z.BigIcon(b), unit, important, false, db.debuffCountdown)
		if gameDecides then b.bigIcon:SetAlphaFromBoolean(important.isBossAura, 1, 0) end
	elseif b.bigIcon then
		b.bigIcon:Hide()
	end
	if important and db.importantGlow then
		local glow = GetGlow(b)
		if gameDecides then glow:SetAlphaFromBoolean(important.isBossAura, 1, 0) else glow:SetAlpha(1) end
		glow:Show()
	elseif b.glow then
		b.glow:Hide()
	end
	ImportantSound(b, important or {}, fromList)

	-- 5. Gros défensifs, posés par n'importe qui, et contrôle subi (étourdi, apeuré, métamorphosé)
	shown = 0
	local helpful = not enemy and db.showDefensives and next(Z.defensiveIds or {}) and Auras(unit, "HELPFUL", 40)
	if helpful and db.defStyle == "SPLIT" then
		-- « Distinguer » (1.75.0) : un seul, le vôtre d'abord (filtre PLAYER du jeu), puis un reçu d'un autre, puis le sien
		local aura, kind = FirstDefensive(Auras(unit, "HELPFUL|PLAYER", 40)), "MINE"
		if not aura then
			aura, kind = FirstDefensive(helpful, Z.defensiveOtherIds or {}), "OTHER"
			if not aura then aura, kind = FirstDefensive(helpful), nil end
		end
		if aura then
			shown = 1
			ShowAura(Z.DefensiveIcon(b, 1, kind), unit, aura)
		end
	else
		for i = 1, helpful and #helpful or 0 do
			if shown >= Z.DefensiveCount() then break end
			if IsDefensive(helpful[i]) then
				shown = shown + 1
				ShowAura(Z.DefensiveIcon(b, shown), unit, helpful[i])
			end
		end
	end
	for i = shown + 1, #(b.defensives or {}) do b.defensives[i]:Hide() end
	-- Contrôle à dissiper d'abord (1.72.0) : celui que je peux dissiper (filtre RAID du jeu) passe devant les autres,
	-- liseré à la couleur de son type (la courbe du jeu : jamais lu, même secret)
	local control, typed
	if not enemy and db.showControls then
		control = db.ccFirst and Auras(unit, Z.DISPEL_MINE .. "|CROWD_CONTROL", 1)
		typed = control and control[1] ~= nil
		if not typed then control = Auras(unit, "HARMFUL|CROWD_CONTROL", 1) end
	end
	if control and control[1] then
		local icon = Z.ControlIcon(b)
		ShowAura(icon, unit, control[1], false, db.debuffCountdown)
		local color = typed and GetDispelColor(unit, control[1].auraInstanceID, Z.EdgeCurve())
		if color then icon.border:SetColor(color:GetRGBA()) end -- (sinon le liseré rouge de Z.ControlIcon)
		-- badge du type (« Icône du type à dissiper ») : seulement quand le type se lit (hors combat)
		Z.DispelBadge(icon, (typed and db.dispelIcon) and control[1].dispelName or nil)
	elseif b.controlIcon then
		b.controlIcon:Hide()
	end
	-- Soigneur qui boit (b.drinkShown, Frames.lua)
	local drink = not enemy and b.drinkShown and FindDrink(unit)
	if drink then
		ShowAura(Z.DrinkIcon(b), unit, drink)
	elseif b.drinkIcon then
		b.drinkIcon:Hide()
	end

	UpdateBuffs(b, unit, enemy)
end

-- Cases à conteneurs (Containers.lua) : le jeu dessine toutes les icônes. Lyorune lit les auras seulement quand
-- le jeu le permet (hors combat, ou en combat hors des zones protégées) : sons, numéros de sorts, buffs manquants.
local function Readable()
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
	if issecret(secret) then return false end
	return not secret
end

local function Learn(list, test)
	if not list then return end
	for i = 1, #list do
		if not test or test(list[i]) then Z.LearnAuraId(list[i].name, list[i].spellId) end
	end
end

-- Affaiblissements vus sur le groupe, lisibles (hors combat) : la liste « Toujours montrés » les propose à cocher.
-- Par numéro seulement (le nom vient du jeu, dans la langue du client), 200 au plus : la liste ne grossit plus.
local SEEN_MAX = 200
local seenTable, seenCount -- compte refait si la table change (réglages remis à zéro)
local function NoteSeenDebuffs(list)
	if not list or #list == 0 then return end
	local seen = Z.db.debuffsSeen
	if seen and seenTable ~= seen then
		seenTable, seenCount = seen, 0
		for _ in pairs(seen) do seenCount = seenCount + 1 end
	end
	for i = 1, #list do
		local id = list[i].spellId
		if type(id) == "number" and not issecret(id) and not (seen and seen[id]) then
			if not seen then
				seen = {}
				Z.db.debuffsSeen = seen
				seenTable, seenCount = seen, 0
			end
			if seenCount >= SEEN_MAX then return end
			seen[id], seenCount = true, seenCount + 1
		end
	end
end
Z.NoteSeenDebuffs = NoteSeenDebuffs -- pour les tests

local function UpdateWithBoxes(b)
	local unit, db = b.unit, Z.db
	local enemy = b.extra and UnitCanAttack("player", unit)
	if issecret(enemy) then enemy = false end
	Z.ShowAuraBoxes(b, not enemy)
	if not enemy and Readable() then
		Learn(Auras(unit, "HELPFUL|PLAYER", 16))
		local harmful = Auras(unit, "HARMFUL", 8)
		Learn(harmful)
		NoteSeenDebuffs(harmful)
		-- soins sur la durée des autres soigneurs : leurs autres rangs appris ici, montrés ensuite même en combat
		if Z.OtherHotCount() > 0 then Learn(Auras(unit, Z.OTHER_HOTS, 40), IsOtherHot) end
		local dispellable = db.showDispel and Auras(unit, Z.DISPEL_MINE, 1)
		local hasDispel = dispellable and dispellable[1] ~= nil or false
		if hasDispel and not b.dispelHeard then DispelSound() end
		b.dispelHeard = hasDispel
		local important, gameDecides, fromList
		if harmful and db.importantSound then important, gameDecides, fromList = FindImportant(harmful) end
		if gameDecides then important = nil end
		ImportantSound(b, important or {}, fromList)
	end
	UpdateBuffs(b, unit, enemy)
end

UpdateAuras = function(b)
	for _, lists in pairs(read) do wipe(lists) end
	reading = b.unit
	if b.boxes then UpdateWithBoxes(b) else UpdateWithReading(b) end
	reading = nil
end

-- Porteur de chaque buff unique (Z.UniqueBearer, Buffs.lua), cherché une fois par image pour toutes les cases
local bearers, bearersAt = {}, nil
local function Bearer(check)
	local now = GetTime()
	if bearersAt ~= now then bearers, bearersAt = {}, now end
	if bearers[check.id] == nil then bearers[check.id] = Z.UniqueBearer and Z.UniqueBearer(check) or false end
	return bearers[check.id] or nil
end

local function Listed(list, name)
	return list ~= nil and ("," .. list .. ","):find("," .. name .. ",", 1, true) ~= nil
end

-- Mes buffs uniques suivis dont ce joueur est le porteur (Bouclier de terre sur le tank...) : ajoutés aux buffs
-- suivis de la case, à reposer s'il ne l'a pas ou s'il passe sous le seuil ; jamais celui d'un autre joueur (C30)
-- Mon buff unique posé sur une autre case : le panneau ne propose rien (UniqueRows, Buffs.lua), la case non plus
local function PlacedElsewhere(unit, name)
	for _, other in ipairs(Z.buttons or {}) do
		if other.unit and other.unit ~= unit and not other.extra and Listed(other.myUniques, name) then return true end
	end
	return false
end

local function WatchUniques(b, watch, unit, uniques, others)
	if not Z.db.buffPanel or unit:find("pet", 1, true) then return end -- (FindMyUniques ne lit rien sans le panneau)
	local now, margin = GetTime(), Z.db.buffRenew
	for index, check in ipairs(Z.uniqueChecks or {}) do
		-- en temps réel (C33), la place du jeu le montre et son repère gris attend dessous (UniquePlaces)
		local bearer = not Z.HasUniquePlace(b, index) and Z.BuffWatched(check) and Bearer(check)
		local same = bearer and Z.SameUnit(unit, bearer)
		if same and not Listed(others, check.name) and not PlacedElsewhere(unit, check.name) then
			-- posé : hors combat, la lecture relit la case sous le seuil ; en combat, la fin retenue si sa durée est sûre
			local left = -math.huge
			if Listed(uniques, check.name) then left = Z.BuffMemoryLeft(unit, check.name, true, now, margin, true) or math.huge end
			watch[#watch + 1] = { check = check, names = { [check.name] = true }, own = true, at = now + left,
				spell = check.spell, icon = check.icon }
		end
	end
end

-- Buffs de la case à reposer maintenant (C31, demande de l'auteur : un buff posé ne se montre jamais, il revient en
-- gris quand il faut le reposer). Hors combat, la lecture vient d'en décider (b.buffWatch : l'heure où chaque buff
-- suivi est à reposer). En combat, le jeu cache les buffs : la même heure, prolongée par mes sorts réussis en combat
-- (BuffMemory.lua), effacée à la mort du joueur ; un buff dissipé en combat se voit à la fin du combat (limite
-- acceptée par l'auteur). Réglages : « missingBuffs » partout ; en combat, « pvpBuffs » en champ de bataille et
-- « combatBuffs » ailleurs.
local function Due(b, unit, enemy)
	local db, watch = Z.db, b.buffWatch
	if enemy or b.status or not db.missingBuffs or not watch or watch.unit ~= unit or watch.stale then return nil end
	local combat = InCombatLockdown()
	if combat then
		if b.extra then return nil end -- cible, focalisation : le joueur visé peut changer sans prévenir
		if Z.PvPKind and Z.PvPKind() then
			if not db.pvpBuffs then return nil end
		elseif not db.combatBuffs then
			return nil
		end
	end
	local now, margin = GetTime(), db.buffRenew
	local forgot = combat and Z.BuffDeaths(unit) ~= watch.deaths -- mort depuis la lecture
	local due, soonest = {}, math.huge
	for _, entry in ipairs(watch) do
		local left = (forgot and not entry.check.weapon) and -math.huge or entry.at - now -- (l'arme reste enchantée)
		if combat then
			for name in pairs(entry.names) do
				local memory = Z.BuffMemoryLeft(unit, name, entry.own, now, margin, nil, entry.check)
				if memory then left = math.max(left, memory) end
			end
		end
		if left <= 0 then
			local wanted = not (entry.noMana and Z.BuffNeedsMana(entry.check))
			if wanted and Z.BuffCastable(entry.check) then due[#due + 1] = entry end
		else
			soonest = math.min(soonest, left)
		end
	end
	if combat then Recheck(b, soonest) end -- hors combat, la lecture a déjà pris rendez-vous
	return due
end

-- Mes buffs uniques en temps réel (C33, demande de l'auteur) : sur leur porteur, le repère gris attend à la place
-- « index », sous le buff que le jeu dessine en couleur avec ses charges (Containers.lua, PlaceUnique). Rien n'est lu :
-- dès que le buff tombe (charges épuisées, dissipé, fini), le jeu cesse de le dessiner et le repère se découvre, même
-- en combat. Rend le nombre de places gardées au début de la rangée (jusqu'au dernier buff unique qui concerne ce
-- joueur : porteur, ou buff posé sur lui) et les places où montrer le repère.
local NO_GRAY = {}
local function UniquePlaces(b, unit, enemy)
	if enemy or not b.slots or not Z.UniqueLive() or unit:find("pet", 1, true) then return 0, NO_GRAY end
	local used, gray = 0, NO_GRAY
	for index, check in ipairs(Z.uniqueChecks) do
		if Z.HasUniquePlace(b, index) then
			local bearer = not b.extra and not b.status and Z.BuffWatched(check) and Bearer(check)
			local same = bearer and Z.SameUnit(unit, bearer)
			if same and not Listed(b.otherUniques, check.name) and not PlacedElsewhere(unit, check.name) then
				if gray == NO_GRAY then gray = {} end
				gray[index], used = check, index
			elseif Listed(b.myUniques, check.name) then
				used = index -- posé sur lui sans qu'il soit le porteur : sa place reste libre pour le buff en couleur
			end
		end
	end
	return used, gray
end

-- Petite infobulle de Lyorune pour ses propres icônes (repères gris, cases d'exemple de Preview.lua) : un cadre à
-- lui, réduit comme celle que le jeu ouvre sur les vraies icônes (jamais l'infobulle du jeu retouchée)
local TIP_SCALE = 0.8
local tip
function Z.IconTip()
	if not tip then
		tip = CreateFrame("GameTooltip", "LyoruneIconTooltip", UIParent, "GameTooltipTemplate")
		tip:SetScale(TIP_SCALE)
	end
	return tip
end

-- Infobulle d'un repère gris (C68) : le buff à reposer, sa description, et si un seul sort de groupe le pose.
local function MarkEnter(icon)
	if not icon.buffSpell or (Z.db.auraTooltips == "OOC" and InCombatLockdown()) then return end
	local L, frame = Z.L, Z.IconTip()
	frame:SetOwner(icon, "ANCHOR_TOP")
	local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(icon.buffSpell)
	local id = info and info.spellID
	if id and not issecret(id) then frame:SetSpellByID(id) else frame:SetText(icon.buffSpell, 1, 1, 1) end
	frame:AddLine(icon.buffClass and L["Buff à reposer : la version supérieure suffit pour toute sa classe."]
		or icon.buffGroup and L["Buff à reposer : la version de groupe suffit pour tous."] or L["Buff à reposer sur ce joueur."],
		1, 0.4, 0.35, true)
	frame:Show()
end
local function MarkLeave(icon)
	if tip and tip:IsOwned(icon) then tip:Hide() end
end

-- Souris d'un repère gris : mêmes réglages et même règle que les icônes du jeu (Containers.lua, Hover) : le clic et le
-- mouvement vont à la case ; propagation refusée, il reste muet. Jamais réglée en combat (C56) : au dessin suivant.
local function MarkMouse(icon)
	local wanted = Z.db.auraTooltips ~= "NO" and Z.db.auraTooltipsWhich == "ALL"
	if icon.markMouse == wanted or InCombatLockdown() then return end
	icon.markMouse = wanted
	if not icon.markReady then
		icon.markReady = true
		icon:SetScript("OnEnter", MarkEnter)
		icon:SetScript("OnLeave", MarkLeave)
		icon:SetScript("OnHide", MarkLeave)
		icon.markPasses = icon.SetPropagateMouseMotion and pcall(icon.SetPropagateMouseMotion, icon, true) or false
		if icon.markPasses and icon.GetPropagateMouseMotion then -- (refus sans erreur : vu à la relecture)
			icon.markPasses = icon:GetPropagateMouseMotion() == true
		end
	end
	icon:SetMouseMotionEnabled(wanted and icon.markPasses)
	icon:SetMouseClickEnabled(false)
end

-- Repère gris à bord rouge : un buff à reposer (spell : son nom ; group : posé par la version de groupe)
local function GrayMark(icon, texture, spell, group, class)
	icon.buffSpell, icon.buffGroup, icon.buffClass = spell, group, class -- (class : une bénédiction supérieure)
	MarkMouse(icon)
	icon.texture:SetTexture(texture)
	icon.texture:SetDesaturated(true)
	icon.border:SetColor(1, 0.2, 0.2, 1)
	icon.cooldown:Clear()
	icon.count:SetText("")
	icon:Show()
end

-- Garde ce que la lecture dit de ma bénédiction sur ce joueur (b.blessing, pour Z.GreaterPlan) ; vrai si cela change :
-- la ligne de toute sa classe peut changer. Ses buffs sont cachés pendant qu'il combat : le même joueur garde sa
-- dernière lecture, un autre (raid réorganisé, nouveau venu) n'en a pas de sûre, et sa classe garde les simples.
local function StoreBlessing(b, unit, watch)
	local old, new = b.blessing, watch and watch.blessing
	if InCombatLockdown() or not old and not new then return false end
	if Z.BuffFighting and Z.BuffFighting(unit) then
		local ok, guid = pcall(UnitGUID, unit)
		if old and old.unit == unit and old.guid and ok and not issecret(guid) and guid == old.guid then return false end
		new = { unit = unit, unread = true }
	end
	b.blessing = new
	return not old or not new or old.unit ~= new.unit or old.choice ~= new.choice or old.held ~= new.held or old.unread ~= new.unread
end

-- Le panneau des buffs manquants (Buffs.lua) lit b.missingBuffs (toutes les absences, hors combat) ; b.missingBuff
-- est la première. Sur la case, une seule rangée : les buffs à reposer, en gris à bord rouge (Due).
UpdateBuffs = function(b, unit, enemy)
	local list, key, watch
	if not enemy then list, key, watch = FindMissingBuffs(b, unit) end
	local uniques, renew, others
	if InCombatLockdown() then
		-- rien ne se lit en combat : ce qui a été lu avant reste (le repère gris en dépend, UniquePlaces)
		uniques, renew, others = b.myUniques, b.renewUniques, b.otherUniques
	elseif not enemy then
		uniques, renew, others = FindMyUniques(b, unit)
	end
	local changed = StoreBuffs(b, list, key, uniques, renew, others)
	changed = StoreBlessing(b, unit, watch) or changed
	if Z.BuffArrived then Z.BuffArrived(b, watch) end
	if changed then Z:QueueBuffPanel() end
	-- gardé tel quel en combat. Gardé aussi pour un joueur déjà en combat (rien ne se lit sur lui : Z.BuffFighting) ou
	-- mort (relevé en combat, Due voit sa mort) ; ailleurs, sa lecture le remplace.
	if not InCombatLockdown() then
		b.buffFighting = Z.BuffFighting and Z.BuffFighting(unit) and true or nil -- relu dès qu'il en sort (Frames.lua, C67)
		if b.buffFighting then
			b.buffWatch = b.buffWatch or { unit = unit, stale = true } -- (aucune lecture sûre : rien à montrer)
		elseif watch or not b.status then
			if watch then WatchUniques(b, watch, unit, uniques, others) end
			b.buffWatch = watch
		end
	end
	local places, gray = UniquePlaces(b, unit, enemy)
	for index = 1, places do
		local icon = Z.BuffIcon(b, index)
		-- sous le bouton du jeu, là où il est vraiment : verrouillé en champ de bataille, il peut ne pas avoir suivi
		-- la barre de mana (C92, Containers.lua)
		local spot = gray[index] and Z.UniqueSpot(b, index)
		if spot then
			icon:SetSize(spot.size, spot.size)
			icon:ClearAllPoints()
			icon:SetPoint("BOTTOMLEFT", b.over, "BOTTOMLEFT", spot.x, spot.y)
		end
		if gray[index] then GrayMark(icon, gray[index].icon, gray[index].spell) else icon:Hide() end
	end
	local shown = places
	local due = Due(b, unit, enemy)
	if due then
		-- jamais au-delà du bord de la case vers lequel ils vont : autant d'icônes que sa largeur en laisse
		local x, _, size, dir = Z.BuffMarkPlace(b)
		local width = b.GetWidth and b:GetWidth() or 0
		local fit = dir < 0 and math.max(1, math.floor(x / (size + 2)) + 1)
			or (issecret(width) or width <= 0) and math.huge or math.max(1, math.floor((width - x) / (size + 2)))
		-- la place de leur zone (point F), un seul sur une petite case qui manque de place (point E)
		fit = math.min(fit, shown + Z.BuffRoom(b, shown))
		for _, entry in ipairs(due) do
			if shown >= fit then break end
			shown = shown + 1
			-- un seul sort de groupe le posera (bandeau, ligne « Groupe N ») : son icône, pour le voir sur la case
			local cover, coverSpell, coverClass
			if Z.GroupCover then cover, coverSpell, coverClass = Z.GroupCover(unit, entry.check) end
			GrayMark(Z.BuffIcon(b, shown), cover or entry.icon, cover and coverSpell or entry.spell, cover ~= nil, coverClass)
		end
	end
	Z.HideBuffIcons(b, shown + 1)
end

-- Une restriction du jeu change (boss, match) : chaque case revoit ses buffs à reposer
local function AllBuffs()
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit then Z.QueueAuras(b) end
	end
end
Z:On("ADDON_RESTRICTION_STATE_CHANGED", AllBuffs) -- (entrée et sortie de combat : Frames.lua relit déjà les cases)

-- Le groupe change en plein combat : un même nom d'unité peut désigner un autre joueur. S'il n'est plus le même (ou
-- si le jeu ne le dit pas), rien sur sa case jusqu'à la fin du combat, puis tout se relit.
Z:On("GROUP_ROSTER_UPDATE", function() -- tout de suite : le combat se lit au moment du changement
	if not InCombatLockdown() then return end
	for _, b in ipairs(Z.buttons or {}) do
		local watch = b.buffWatch
		if watch and not watch.stale then
			local ok, guid = pcall(UnitGUID, b.unit)
			if not (ok and guid and watch.guid and not issecret(guid) and guid == watch.guid) then
				watch.stale = true
				Z.QueueAuras(b)
			end
		end
	end
end)

-- Hors combat, après une relecture du panneau des buffs (Buffs.lua) : le porteur d'un buff unique a pu changer
-- (joueur choisi, tank, mort). Seulement s'il a changé, chaque case se relit.
local bearerKey
function Z.RecheckBearers()
	if InCombatLockdown() or #(Z.uniqueChecks or {}) == 0 then return end
	local parts = {}
	for _, check in ipairs(Z.uniqueChecks) do
		local bearer = Z.BuffWatched(check) and Bearer(check)
		parts[#parts + 1] = tostring(bearer and Z.UnitPinName(bearer))
	end
	local now = table.concat(parts, ",")
	if now ~= bearerKey then
		bearerKey = now
		AllBuffs()
	end
end

----------------------------------------------------------------------------------------------------
-- File d'attente : une seule mise à jour par case et par image
-- (mode performance : les changements sont regroupés, 10 passages par seconde au plus)
----------------------------------------------------------------------------------------------------
local PERF_WAIT = 0.1
local dirty = {}
local driver = CreateFrame("Frame")
driver:Hide()
driver.waited = 0
driver:SetScript("OnUpdate", function(self, elapsed)
	if Z.db.perfMode then
		self.waited = self.waited + (elapsed or 0)
		if self.waited < PERF_WAIT then return end
	end
	self.waited = 0
	self:Hide()
	if not dispelCurve then BuildCurve() end
	-- Une case en erreur est notée au journal sans arrêter les autres : sinon une seule case fautive
	-- laissait toutes les cases sans auras
	for b in pairs(dirty) do
		dirty[b] = nil
		if b.unit and b:IsVisible() then Z:Try("auras", UpdateAuras, b) end
	end
end)

function Z.QueueAuras(b)
	if b.hiddenSelf then return Z.UpdateHiddenSelf() end -- mon personnage sans case (plus bas)
	dirty[b] = true
	driver:Show()
end

-- Mon personnage quand ma case est cachée (seul, « Mon cadre quand je suis seul » décoché) : le panneau des buffs lit
-- les cases, il ne me verrait plus. Une petite fiche lue comme une case (mêmes règles, FindMissingBuffs et
-- FindMyUniques), seulement dans ce cas, sur mes propres événements : rien de plus à lire en groupe ni en raid.
local hiddenSelf = { unit = "player", hiddenSelf = true }
Z.hiddenSelf = hiddenSelf

-- Seul, sans ma case ? En groupe, ma case est toujours là (le jeu la montre dans le groupe et le raid), sauf hors raid
-- avec « En raid seulement ». Seul ou à cinq, elle porte l'unité « player ». Aucune valeur secrète lue.
function Z.SelfHidden()
	if IsInGroup() and (IsInRaid() or not Z.db.raidOnly) then return false end
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit == "player" and not b.extra and b:IsVisible() then return false end
	end
	return true
end

function Z.UpdateHiddenSelf()
	reading = nil -- (une mise à jour de case arrêtée par une erreur ne prête pas ses listes)
	local b = hiddenSelf
	local list, key, watch, uniques, renew, others
	if Z.db and Z.SelfHidden() then
		local dead = UnitIsDeadOrGhost("player")
		b.status = (not issecret(dead) and dead) and "dead" or nil
		list, key, watch = FindMissingBuffs(b, "player")
		uniques, renew, others = FindMyUniques(b, "player")
	end
	local changed = StoreBuffs(b, list, key, uniques, renew, others)
	changed = StoreBlessing(b, "player", watch) or changed
	if Z.BuffArrived then Z.BuffArrived(b, watch) end
	if changed then Z:QueueBuffPanel() end
end

local selfEvents = CreateFrame("Frame")
selfEvents:RegisterUnitEvent("UNIT_AURA", "player")
selfEvents:RegisterEvent("WEAPON_ENCHANT_CHANGED")
selfEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
selfEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
selfEvents:RegisterEvent("PLAYER_DEAD")
selfEvents:RegisterEvent("PLAYER_UNGHOST")
selfEvents:RegisterEvent("PLAYER_ALIVE")
selfEvents:SetScript("OnEvent", function()
	-- ma case visible : elle fait déjà ce travail ; une fiche encore pleine est vidée une fois
	if hiddenSelf.missingKey or hiddenSelf.myUniques or Z.SelfHidden() then Z:Try("auras", Z.UpdateHiddenSelf) end
end)

-- Mise à jour immédiate, hors file : pour la mesure des performances (Perf.lua)
function Z.UpdateAurasNow(b)
	if not dispelCurve then BuildCurve() end
	UpdateAuras(b)
end

----------------------------------------------------------------------------------------------------
-- Diagnostic (/lyorune auras) : ce que le jeu donne à Lyorune pour la case du joueur, étape par étape.
-- À taper en combat quand des icônes manquent ; le résultat va aussi au journal (lu par outils/erreurs.py).
----------------------------------------------------------------------------------------------------
local function Describe(value)
	if issecret(value) then return "secret" end
	return tostring(value)
end

local function Diagnose(Add)
	local b
	for _, button in ipairs(Z.buttons) do
		if Z.IsMe(button.unit) then b = button break end
	end
	b = b or Z.buttons[1]
	Add("combat " .. tostring(InCombatLockdown()) .. ", auras lisibles " .. tostring(Readable()))
	local box = b and b.boxes
	Add("conteneurs du jeu : " .. (box and ("oui, joueur " .. Describe(box.hots.GetUnit and box.hots:GetUnit())
		.. ", visibles " .. Describe(box.slots:IsVisible())) or b and b.boxesFailed and "création refusée"
		or Z.HasAuraBoxes() and "pas encore créés" or "absents de ce client"))
	if box then
		local ok, err = pcall(Z.DescribeAuraBoxes, b, Add)
		if not ok then Add("description des conteneurs impossible : " .. tostring(err)) end
	end
	if not (b and b.unit) then Add("aucune case") else
		local unit, db = b.unit, Z.db
		local tracked = 0
		for _ in pairs(Z.trackedNames) do tracked = tracked + 1 end
		Add(("case %s, visible %s, showHots %s, showDebuffs %s, sorts suivis %d"):format(unit, tostring(b:IsVisible()),
			tostring(db.showHots), tostring(db.showDebuffs), tracked))
		for _, filter in ipairs({ "HELPFUL|PLAYER", "HARMFUL" }) do
			local ok, list = pcall(GetUnitAuras, unit, filter, 16, SORT, 1)
			if not ok then
				Add(filter .. " : erreur " .. tostring(list))
			elseif issecret(list) then
				Add(filter .. " : liste secrète")
			elseif type(list) ~= "table" then
				Add(filter .. " : " .. type(list))
			else
				Add(("%s : %d aura(s)"):format(filter, #list))
				for i = 1, math.min(#list, 3) do
					local aura = list[i]
					if issecret(aura) then Add("  aura secrète") else
						local okT, isTracked = pcall(IsTracked, aura)
						Add(("  nom %s, icône %s, sort %s, instance %s, suivie %s"):format(Describe(aura.name), Describe(aura.icon),
							Describe(aura.spellId), Describe(aura.auraInstanceID), okT and Describe(isTracked) or "erreur"))
					end
				end
			end
		end
		local hots, debuffs = 0, 0
		for _, icon in ipairs(b.hots) do if icon:IsShown() then hots = hots + 1 end end
		for _, icon in ipairs(b.debuffs) do if icon:IsShown() then debuffs = debuffs + 1 end end
		Add(("icônes affichées : soins %d, affaiblissements %d, opacité du calque %s"):format(hots, debuffs,
			Describe(b.over:GetEffectiveAlpha())))
		local ok, err = pcall(UpdateAuras, b)
		Add("mise à jour : " .. (ok and "sans erreur" or tostring(err)))
	end
end

-- Chaque ligne est gardée au fur et à mesure : un plantage n'efface pas ce qui a déjà été trouvé
function Z.DiagnoseAuras()
	local lines = {}
	-- une ligne devenue secrète (valeur du jeu mêlée au texte) est remplacée : rien ne doit planter
	local ok, err = pcall(Diagnose, function(text) lines[#lines + 1] = issecret(text) and "(ligne secrète)" or tostring(text) end)
	if not ok then lines[#lines + 1] = "diagnostic interrompu : " .. tostring(err) end
	for _, text in ipairs(lines) do Z:Print(text) end
	Z:Log("Diagnostic auras", table.concat(lines, " | "), "", true)
end
