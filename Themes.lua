-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Themes.lua : les 5 habillages des cases, du plus moderne au plus « MMO ».
-- Un thème n'est qu'une liste de réglages visuels : pour en créer un, copiez un bloc et changez les valeurs.
--   texture    : image de la barre de vie
--   font/flags : police du nom et du texte ("OUTLINE" = contour)
--   bg         : couleur de fond (la vie manquante), rouge, vert, bleu, opacité
--   border     : couleur de la bordure, borderSize : son épaisseur
--   shade      : relief de la barre (ombre en bas, lumière en haut), 0 = aucun
--   incoming   : couleur des soins en route, incomingOnGreen : la même sur une barre de vie verte (contraste)
--   absorb     : couleur du bouclier
--   hot        : couleur de mes soins sur la durée (ce qui reste), le prochain coup en plus franc

local _, Z = ...
local WHITE = "Interface\\Buttons\\WHITE8X8"

Z.themes = {
	{
		id = "NEON", name = "Néon", -- ultra moderne : aplats nets, aucun relief
		texture = WHITE, font = "Fonts\\ARIALN.TTF", flags = "",
		bg = { 0.02, 0.02, 0.04, 0.96 }, border = { 0, 0, 0 }, borderSize = 1,
		shade = { 0, 0 },
		incoming = { 0.20, 1.00, 0.85, 0.50 }, absorb = { 0.30, 0.90, 1.00, 1 },
		incomingOnGreen = { 0.85, 1.00, 1.00, 0.65 },
		hot = { 0.55, 0.95, 0.30, 0.40 },
	},
	{
		id = "PURE", name = "Épuré", -- moderne : aplat avec un léger relief
		texture = WHITE, font = STANDARD_TEXT_FONT, flags = "",
		bg = { 0.07, 0.07, 0.09, 1 }, border = { 0, 0, 0 }, borderSize = 1,
		shade = { 0.28, 0.10 },
		incoming = { 0.45, 1.00, 0.60, 0.42 }, absorb = { 0.55, 0.85, 1.00, 0.95 },
		incomingOnGreen = { 0.88, 1.00, 0.92, 0.60 },
		hot = { 0.35, 0.85, 0.85, 0.36 },
	},
	{
		id = "GLASS", name = "Verre", -- brillant et translucide
		texture = WHITE, font = STANDARD_TEXT_FONT, flags = "OUTLINE",
		bg = { 0.10, 0.12, 0.18, 0.70 }, border = { 0.30, 0.36, 0.50 }, borderSize = 1,
		shade = { 0.45, 0.28 },
		incoming = { 0.60, 1.00, 0.80, 0.42 }, absorb = { 0.75, 0.90, 1.00, 0.95 },
		incomingOnGreen = { 0.92, 1.00, 0.96, 0.56 },
		hot = { 0.50, 0.90, 0.95, 0.36 },
	},
	{
		id = "CLASSIC", name = "Classique", -- l'allure des cadres de raid du jeu
		texture = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", font = "Fonts\\FRIZQT__.TTF", flags = "",
		bg = { 0.10, 0.10, 0.10, 1 }, border = { 0.35, 0.35, 0.35 }, borderSize = 1,
		shade = { 0.10, 0 },
		incoming = { 0.40, 0.95, 0.45, 0.45 }, absorb = { 0.80, 0.90, 1.00, 0.90 },
		incomingOnGreen = { 0.90, 1.00, 0.85, 0.60 },
		hot = { 0.35, 0.80, 0.75, 0.40 },
	},
	{
		id = "HEROIC", name = "Héroïque", -- purement MMO : barres texturées, bordure dorée
		texture = "Interface\\TargetingFrame\\UI-StatusBar", font = "Fonts\\FRIZQT__.TTF", flags = "OUTLINE",
		bg = { 0.12, 0.08, 0.05, 1 }, border = { 0.78, 0.62, 0.26 }, borderSize = 2,
		shade = { 0.30, 0.06 },
		incoming = { 0.55, 1.00, 0.40, 0.45 }, absorb = { 1.00, 0.92, 0.60, 0.95 },
		incomingOnGreen = { 1.00, 0.95, 0.70, 0.60 },
		hot = { 0.40, 0.85, 0.75, 0.40 },
	},
}

-- Mode contraste élevé (option) : fond noir, bordure blanche, texte plus gros avec contour
local contrast = {
	id = "CONTRAST", name = "Contraste élevé",
	texture = WHITE, font = STANDARD_TEXT_FONT, flags = "OUTLINE", fontBonus = 1,
	bg = { 0, 0, 0, 1 }, border = { 1, 1, 1 }, borderSize = 1,
	shade = { 0, 0 },
	incoming = { 0.20, 1.00, 0.20, 0.85 }, absorb = { 1.00, 1.00, 0.20, 1 },
	incomingOnGreen = { 1.00, 1.00, 1.00, 0.95 },
	hot = { 0.20, 0.85, 1.00, 0.70 },
}

function Z:Theme()
	if Z.db.highContrast then return contrast end
	for _, theme in ipairs(Z.themes) do
		if theme.id == Z.db.theme then return theme end
	end
	return Z.themes[2]
end

-- Formes des cases. Choisir une forme règle la taille, le texte et la barre de mana d'un coup ; chaque valeur se
-- retouche ensuite dans les options. « inline » : nom à gauche et vie à droite, sur une seule ligne.
-- « shrink » : réduction en grand raid (Z.CellSize, Frames.lua), "WIDTH" en largeur seulement, "BOTH" les deux,
-- absent : aucune.
-- Les noms et les choix sont dans Z.choices.shape (Core.lua) ; pour en ajouter une, ajoutez les deux.
-- « auras » : place et taille d'origine des rangées de mes soins sur la durée et des affaiblissements
--   size        : taille des icônes, en part de la hauteur de la case
--   hots, debuffs : coin de départ de chaque rangée
--   hotLine, debuffLine : largeur permise à la rangée : "ROLE" jusqu'au rôle, au chef et à l'icône de classe,
--                 "BUFF" jusqu'à mes buffs et aux gros défensifs, un nombre : part de la largeur de la case. Trop
--                 longue, la rangée rapetisse.
--   wrap        : la rangée trop longue passe d'abord à la ligne (2 lignes au plus)
--   inline      : "EDGES" rangées collées aux bords haut et bas de la barre de vie, à une taille qui laisse libre
--                 la ligne du texte ; "BLOCK" les deux rangées l'une sur l'autre au bout de la case, le chiffre
--                 de vie rangé à leur gauche. Ces deux rangées partent d'un coin de droite.
-- Placement par défaut (08/12/2026, choix de l'auteur) : des zones fixes, des icônes jamais plus petites que
-- FLOOR ; une rangée trop longue montre moins d'icônes (rows.hotCap, rows.otherCap, rows.debuffCap). Le joueur
-- reste libre de tout déplacer ou agrandir dans l'éditeur de placement.
--   badge      : le chef est un petit badge sur le coin de l'icône de rôle (sinon à sa droite)
--   defensives : gros défensifs montrés au plus (Z.DefensiveCount)
--   oneLine    : le nom et la vie sur la même ligne (Tuile : les bandes d'icônes y gagnent leur hauteur)
Z.shapes = {
	BAR    = { width = 124, height = 30, fontSize = 11, powerHeight = 3, inline = true, shrink = "WIDTH", badge = true,
		defensives = 1,
		auras = { size = 0.37, hots = "TOPRIGHT", debuffs = "BOTTOMRIGHT", hotLine = 0.45, debuffLine = 0.45, inline = "EDGES" } },
	TILE   = { width = 86,  height = 42, fontSize = 11, powerHeight = 4, shrink = "BOTH",
		auras = { size = 0.26, hots = "TOPRIGHT", debuffs = "BOTTOMLEFT", hotLine = "ROLE", debuffLine = "BUFF", oneLine = true } },
	SQUARE = { width = 54,  height = 54, fontSize = 10, powerHeight = 4, badge = true,
		auras = { size = 0.19, hots = "TOPRIGHT", debuffs = "BOTTOMLEFT", hotLine = "ROLE", debuffLine = "BUFF", wrap = true } },
	BANNER = { width = 170, height = 24, fontSize = 10, powerHeight = 2, inline = true, shrink = "WIDTH", badge = true,
		auras = { size = 0.38, hots = "TOPRIGHT", debuffs = "BOTTOMRIGHT", hotLine = 0.3, debuffLine = 0.3, inline = "BLOCK" } },
}
Z.shapeKeys = { "width", "height", "fontSize", "powerHeight" } -- les réglages qu'une forme décide

function Z:Shape()
	return Z.shapes[Z.db.shape] or Z.shapes.TILE
end

----------------------------------------------------------------------------------------------------
-- Rangées d'icônes de la forme choisie, à la taille de la case : un seul calcul, lu par les vraies cases
-- (Auras.lua, Containers.lua), le mode test, la case témoin et les bornes de l'éditeur (Placement.lua).
----------------------------------------------------------------------------------------------------
local GAP, MIN_ICON = 2, 5 -- écart entre deux icônes, icône la plus petite (agrandie dans l'éditeur, case minuscule)
local FLOOR = 10 -- icône la plus petite d'une rangée à sa taille d'origine : au-delà, moins d'icônes
local SIGN = { TOPLEFT = { 1, -1 }, TOPRIGHT = { -1, -1 }, BOTTOMLEFT = { 1, 1 }, BOTTOMRIGHT = { -1, 1 } }

-- Affaiblissements que je peux dissiper montrés avant les autres (1 à 3)
function Z.DispelCount()
	local limits = Z.limits.dispelCount
	return math.max(limits[1], math.min(limits[2], math.floor(tonumber(Z.db.dispelCount) or limits[1])))
end

-- Affaiblissements « Toujours montrés » : ceux de Data.lua que je n'ai pas décochés et ceux que j'ai cochés, avec
-- tous leurs rangs, par numéro (le jeu les trouve aussi en combat). Sans le sort bloqué de ma classe, déjà montré
-- au bout de mes soins. Gardés jusqu'au prochain Z:Refresh ou changement de sorts : lus à chaque relecture d'aura.
function Z.ShownIds()
	if Z.shownCache then return Z.shownCache end
	local set, chosen = {}, Z.db.shownDebuffs or {}
	local function Add(id) -- un numéro inconnu du jeu est ignoré (comme dans Data.lua)
		local name = Z.SpellName(id)
		if not name then return end
		set[id] = true
		for rank in pairs(Z.rankIds and Z.rankIds[name] or {}) do set[rank] = true end
	end
	for _, id in ipairs(Z.shownDebuffs) do
		if chosen[id] ~= false then Add(id) end
	end
	for id, on in pairs(chosen) do
		if on == true and type(id) == "number" then Add(id) end
	end
	if Z.ShowsLockouts() then
		for id in pairs(Z.lockoutIds) do set[id] = nil end
	end
	-- sorts de départ décochés : plus montrés du tout (Containers.lua, Auras.lua)
	local off = {}
	for id in pairs(Z.shownDefault) do
		if chosen[id] == false then off[id] = true end
	end
	Z.shownCache, Z.shownOffCache = set, off
	return set
end

-- Les sorts de départ décochés, gardés avec Z.ShownIds
function Z.ShownOff()
	if not Z.shownCache then Z.ShownIds() end
	return Z.shownOffCache
end

-- Une place pour eux en tête de la rangée : en « Utiles » et « Ceux que je dissipe » (sans elle, le mode les
-- écarterait), et en « Tous » quand la rangée montre au moins 3 affaiblissements (prise sur les autres). Avec moins,
-- en « Tous », ils restent parmi les autres : la rangée de départ, réglée pour chaque forme (C34), ne change pas.
function Z.ShownPlace()
	if next(Z.ShownIds()) == nil then return 0 end
	if Z.db.debuffMode == "ALL" and Z.db.debuffCount < 3 then return 0 end
	return 1
end

-- Point E, petite case (Tuile, Carré) : ce qu'elle a retiré faute de place (Build, rows.retreat), lu par les
-- comptes de places ci-dessous, la case (icône de classe, Frames.lua) et mes buffs à reposer (Auras.lua).
-- rows absent : rien de retiré.
local function Retreated(rows, key)
	return (rows and rows.retreat and rows.retreat[key]) and true or false
end
Z.Retreated = Retreated

-- Places de la rangée des affaiblissements : ceux de ma liste « À mettre en avant » (deux au plus, quel que soit
-- le mode) et la place des « Toujours montrés », ceux à dissiper, puis les autres (« Tous » et « Utiles ») ;
-- « Ceux que je dissipe » : rien de plus. En « Tous » et « Utiles », la place des « Toujours montrés » est prise
-- sur les autres s'il leur en reste au moins une (la rangée garde sa longueur), sinon elle s'ajoute (« Utiles »).
-- Avec les conteneurs du jeu, seul un nom reconnu par son numéro compte (sinon le jeu ne peut pas le montrer).
-- Un sort bloqué (Âme affaiblie) ne compte jamais : il est montré au bout de mes soins.
local LISTED_MAX = 2
-- rows : les rangées d'une case (Z.AuraRows) ; sur une petite case, le 2e affaiblissement que je ne dissipe pas
-- peut être retiré (point E : une seule place pour les autres).
function Z.DebuffPlaces(rows)
	local listed, boxes = 0, Z.HasAuraBoxes and Z.HasAuraBoxes()
	for name in pairs(Z.db.importantNames) do
		if listed >= LISTED_MAX then break end
		local known = Z.KnownAuraIds and Z.KnownAuraIds(name, true)
		if known or (known == nil and not boxes) then listed = listed + 1 end
	end
	local shown = Z.ShownPlace()
	local others = Z.db.debuffMode ~= "DISPEL" and Z.db.debuffCount - 1 or 0
	if others > 1 then others = others - shown end -- (« Ceux que je dissipe » : aucune autre place)
	if Retreated(rows, "debuff") then others = math.min(others, 1) end
	local first, dispel = listed + shown, Z.DispelCount()
	-- rangée trop courte (rows.debuffCap) : les autres partent d'abord, puis ma liste, ceux à dissiper en dernier
	local cap = rows and rows.debuffCap
	if cap and first + dispel + others > cap then
		others = math.max(0, math.min(others, cap - first - dispel))
		first = math.max(0, math.min(first, cap - dispel))
		dispel = math.max(1, math.min(dispel, cap))
	end
	return first, dispel, others
end

function Z.DebuffSlots(rows)
	local listed, dispel, others = Z.DebuffPlaces(rows)
	if rows and rows.debuffCap then return math.min(rows.debuffCap, listed + dispel + others) end
	return listed + dispel + others
end

-- Affaiblissements qui bloquent un de mes sorts (Âme affaiblie) : montrés au bout de la rangée de mes soins si
-- ma classe en a (Z.lockouts, Data.lua) et si le réglage est coché
function Z.ShowsLockouts()
	local db = Z.db
	return (db.showHots and db.showLockouts and Z.lockoutIds ~= nil and next(Z.lockoutIds) ~= nil) or false
end

-- Soins sur la durée des autres soigneurs (Z.otherHots, Data.lua) : places au bout de la rangée de mes soins ;
-- aucune sur une petite case qui les a retirés (point E, rows : les rangées de la case)
function Z.OtherHotCount(rows)
	local db = Z.db
	if Retreated(rows, "otherHots") then return 0 end
	local count = (db.showHots and db.otherHots and Z.otherHotIds ~= nil and next(Z.otherHotIds) ~= nil) and db.otherHotCount or 0
	if rows and rows.otherCap then count = math.min(count, rows.otherCap) end
	return count
end

-- Places prises au bout de la rangée : l'affaiblissement qui bloque un de mes sorts, puis les soins des autres
local function TailCount(rows)
	return (Z.ShowsLockouts() and Z.LOCKOUT_COUNT or 0) + Z.OtherHotCount(rows)
end

-- Mes soins montrés dans la rangée : « Nombre de soins » en tout, les places du bout prises sur les miens, mais il
-- m'en reste toujours une (les places du bout s'ajoutent alors après elle). Jamais plus de places que de sorts de
-- ma classe qui restent dans la rangée (point A : un chaman n'en a que 2, la rangée ne rapetisse pas pour rien).
-- Une petite case qui retire les soins des autres (point E) ne donne pas leurs places aux miens : la rangée raccourcit.
-- rows : les rangées de la case ; une rangée trop courte pour toutes les places à FLOOR en garde moins (rows.hotCap).
function Z.HotCount(rows)
	local mine = Z.db.hotCount - TailCount()
	if Z.class and Z.RowSpellCount then mine = math.min(mine, Z.RowSpellCount()) end
	if rows and rows.hotCap then mine = math.min(mine, rows.hotCap) end
	return math.max(1, mine)
end

-- Places de la rangée de mes soins : mes soins, l'affaiblissement qui bloque un de mes sorts, les soins des autres
function Z.HotSlots(rows)
	return Z.HotCount(rows) + TailCount(rows)
end

-- Une rangée de n icônes de taille « size », qui doit tenir dans « line » pixels de large : elle passe à la
-- ligne si elle peut (2 lignes au plus), sinon elle rapetisse. Rend la taille, les icônes par ligne, les lignes.
-- (Barre, Bandeau ; Tuile et Carré ont leurs bandes : FitBand)
local function Fit(n, size, line, maxH, canWrap)
	size = math.max(MIN_ICON, math.min(size, maxH))
	local perLine = math.max(1, math.floor((line + GAP) / (size + GAP)))
	if n <= perLine then return size, n, 1 end
	if canWrap and math.ceil(n / perLine) <= 2 then return size, perLine, 2 end
	local each = math.ceil(n / (canWrap and 2 or 1))
	local small = math.max(MIN_ICON, math.floor((line + GAP) / each - GAP))
	return math.min(size, small), each, math.ceil(n / each)
end

-- Tuile et Carré (C34) : une rangée qui tient dans sa bande (hauteur « cap ») et dans « line » pixels de large.
-- Sur une ligne, elle rapetisse jusqu'à tenir ; sur deux lignes (si elle peut passer à la ligne), chaque ligne
-- prend la moitié de la bande. La plus grande des deux l'emporte (une seule ligne à égalité).
-- Trop longue même à la plus petite taille, elle passe à la ligne si elle peut, quitte à sortir de sa bande.
local function FitBand(n, wanted, line, cap, canWrap)
	local one = math.max(MIN_ICON, math.min(wanted, cap, math.floor((line + GAP) / n - GAP)))
	if canWrap and n > 1 then
		local each = math.ceil(n / 2)
		local two = math.max(MIN_ICON, math.min(wanted, math.floor((cap - GAP) / 2), math.floor((line + GAP) / each - GAP)))
		if two > one or n * (one + GAP) - GAP > line then return two, each, 2 end
	end
	return one, n, 1
end

-- Hauteur des lettres et largeur du chiffre de vie, en tailles de police : ce que les places d'origine
-- laissent libre pour le nom et la vie (C34)
Z.LETTERS = 0.8
Z.DIGITS = 3.2
Z.TOTAL_DIGITS = 6 -- « Vie et total » (« 12,5K / 15K ») demande presque le double de « -12,5K »
-- Largeur du chiffre de vie pour le format montré sur les cases (rows : Z.AuraRows de la case, sinon le réglage)
function Z.Digits(rows)
	local mode = rows and rows.textMode or Z.db.text
	return mode == "CURRENT" and Z.TOTAL_DIGITS or Z.DIGITS
end

-- Format de la vie écrit sur la case b (point H) : le réglage, ou le pourcentage quand « Vie et total » n'a pas sa
-- place (Build)
function Z.TextMode(b)
	return (b and b.rows and b.rows.textMode) or Z.db.text
end

-- Une place d'origine : point de l'élément, cadre ("HP" la barre de vie, "CELL" la case), point du cadre,
-- décalage, largeur et hauteur
local function Home(point, relative, relPoint, x, y, w, h)
	return { point = point, relative = relative, relPoint = relPoint, x = x, y = y, w = w, h = h or w }
end

-- Les places d'origine (refonte des icônes, lot 3). Une zone par famille, jamais sur la ligne du nom :
-- Tuile et Carré, trois bandes. En haut, le rôle (le chef à sa droite) puis l'icône de classe depuis la gauche,
-- mes soins depuis la droite ; au milieu, le nom et la vie sous lui ; en bas, les affaiblissements depuis la
-- gauche, mes buffs puis les gros défensifs au coin droit.
-- Barre et Bandeau : le rôle et la classe au bord gauche, le nom, la vie au bout ; mes soins et les
-- affaiblissements depuis la droite, le buff en bas à gauche, les gros défensifs avant le chiffre de vie.
-- Le type à dissiper est un badge sur l'icône de l'affaiblissement (point B), jamais une icône à part.
-- Un seul centre (point C) : contrôle, affaiblissement important et icône centrale à la même place et à la même
-- taille, l'un sur l'autre (le contrôle par-dessus) ; le nom et la vie restent écrits au-dessus (point G).
-- La vie (point H) : sous le nom en Tuile et Carré, au bout de la ligne en Barre et Bandeau ; « Vie et total »
-- trop large pour sa place (ou sans deuxième ligne en Barre et Bandeau) : le pourcentage à la place.
local function Build(W, H)
	local db, theme = Z.db, Z:Theme()
	local shape = Z:Shape()
	local rules = shape.auras or Z.shapes.TILE.auras
	local inset = Z.UI.Inset(theme.borderSize, db.corners == "ROUND")
	local icon = math.max(10, math.floor(H * 0.30 + 0.5)) -- comme Z.IconSize, à la hauteur de cette case
	local sizes = { iconSize = icon }
	local function Shift(point) return Z.CornerShift(sizes, point) end
	local font = db.fontSize + (theme.fontBonus or 0)
	local nameL, textL = math.ceil(font * Z.LETTERS), math.ceil((font - 1) * Z.LETTERS)
	local textOn = db.text ~= "NONE"
	local want = math.max(MIN_ICON, math.floor(H * rules.size + 0.5))
	local inline = rules.inline
	local canWrap = rules.wrap and not inline and Z.CanWrapAuras()
	local roleOn, buffOn = db.showRole and true or false, db.missingBuffs and true or false
	local leaderOn = db.showLeader and true or false
	local classOn = db.showClassIcon and true or false
	-- (les barres fines prennent la zone des icônes de mes soins : point F, rows.bars plus bas)
	local hotsOn = db.showHots and true or false
	local debuffsOn = db.showDebuffs and true or false
	local defOn = db.showDefensives and true or false
	local powerH = db.manaBars ~= "OFF" and Z.PowerHeight() + 1 or 0
	local hpH = H - 2 * inset - powerH -- la barre de vie la plus basse : celle d'une case avec sa barre de mana
	local rows = { homes = {} }
	local homes = rows.homes

	-- Point H : « Vie et total » sur sa propre ligne, assez large (Tuile, Carré) ou assez haute (Barre, Bandeau),
	-- sinon le pourcentage
	local textMode = db.text
	if textMode == "CURRENT" then
		local wide = math.ceil(font * Z.TOTAL_DIGITS)
		if (inline and hpH - 2 < nameL + textL + 1) or (not inline and W - 8 < wide) then textMode = "PERCENT" end
	end
	rows.textMode = textMode
	local digits = textOn and math.ceil(font * Z.Digits(rows)) or 0
	-- Barre (08/12/2026) : le nom en haut, la vie dessous, à gauche des rangées, qui prennent chacune une demi-barre
	-- de vie ; trop basse pour deux lignes, la ligne du texte reste libre entre elles
	local edgesTwo = inline == "EDGES" and (not textOn or hpH - 2 >= nameL + textL + 1)
	-- Tuile : le nom et la vie sur la même ligne (« Vie et total », trop large, garde sa ligne sous le nom)
	local oneLine = not inline and rules.oneLine and textOn and textMode ~= "CURRENT"
	rows.oneLine = oneLine

	-- Bandes (Tuile, Carré) : la même hauteur en haut et en bas, autour du milieu (lettres du nom et de la vie),
	-- un pixel d'écart de chaque côté du milieu
	local band, mid, corner
	local nameY, textY = 0, 0
	if not inline then
		local need = oneLine and nameL or nameL + (textOn and textL + 1 or 0)
		band = math.max(MIN_ICON, math.floor((H - 4 - need - 2) / 2))
		mid = math.max(MIN_ICON, H - 4 - 2 * band - 2)
		-- la vie sous le nom : le bloc des deux lignes est centré dans le milieu
		if textOn and not oneLine then nameY, textY = math.ceil((textL + 1) / 2), -math.ceil((nameL + 1) / 2) end
		corner = math.min(band, math.max(MIN_ICON, math.floor(W * 0.2))) -- rôle, chef, classe : les soins gardent leur place
	end
	local function Cap(base, cap) return math.max(1, cap and math.min(base, cap) or base) end

	-- Icônes seules : leur taille d'origine, jamais plus haute que leur bande (Tuile, Carré), puis la taille
	-- choisie dans l'éditeur (Z.ElementSize)
	local roleBase = Cap(icon - 2, corner)
	local roleW = Z.ElementSize("role", roleBase)
	local badge = shape.badge
	local leaderW = Z.ElementSize("leader", badge and Z.BadgeSize(icon) or Cap(Z.BadgeSize(icon), corner))
	local buffW = Z.ElementSize("buff", Cap(icon, band and math.min(band, want))) -- pas plus grand qu'une rangée
	local classW = Z.ElementSize("class", Cap(icon - 2, corner))
	local lowW = Z.ElementSize("lowMana", roleBase) -- à la place de l'icône de rôle, à sa taille
	rows.leaderW = leaderW

	-- Barre et Bandeau : l'icône de rôle remonte juste ce qu'il faut pour passer au-dessus du buff (bord gauche)
	local roleY = 0
	if inline and buffOn then
		roleY = math.max(0, math.ceil(3 + buffW + roleW / 2 - H / 2))
		roleY = math.min(roleY, math.max(0, math.floor((H - powerH) / 2 - inset - roleW / 2))) -- dans la barre de vie
	end
	-- Barre, Bandeau : le badge du chef, centré sur le coin haut droit de l'icône de rôle, descend juste ce qu'il
	-- faut pour rester dans la case (point F), barre de mana comprise (elle remonte la barre de vie)
	if badge then
		local roleTop = inline and (H + powerH) / 2 + roleY + roleW / 2 or H - 2
		rows.leaderDY = math.min(0, math.floor(H - roleTop - leaderW / 2))
	end
	local roleLeft = 2 + Shift("TOPLEFT")
	-- Barre, Bandeau : le rôle (et la mana basse, le chef) après le carré du coin haut gauche (point F)
	local lead = inline and Shift("TOPLEFT") or 0
	local role = inline and { inset + 3 + lead, inset + 3 + lead + roleW } or { roleLeft, roleLeft + roleW }
	-- Tuile, Carré : bord droit de ce qui est posé en haut à gauche (rôle, chef à sa droite, classe), où
	-- s'arrêtent mes soins
	local topRight, classX = roleLeft - 2, nil
	local function TopRight() -- (refait quand une petite case retire l'icône de classe : point E)
		topRight = roleLeft - 2
		if roleOn or leaderOn then topRight = role[2] end
		if leaderOn then topRight = role[2] + (badge and math.ceil(leaderW / 2) or 1 + leaderW) end
		classX = topRight + 2
		if classOn then topRight = classX + classW end
	end
	if not inline then TopRight() end
	local function Start(point)
		return point:find("LEFT") and 2 + Shift(point) or W - 2 - Shift(point)
	end
	-- bord gauche d'une rangée partie de la droite (Barre, Bandeau : centre, gros défensifs, auras privées)
	local function RowLeft(row) return W - 2 - Shift(row.point) - row.width end

	-- Tuile, Carré : le coin bas droit, gros défensifs au bord puis mes buffs à leur gauche. Leur place est
	-- réservée à la plus grande taille que les icônes peuvent prendre ici (elles ne font que rapetisser ensuite).
	local n = Z.DefensiveCount()
	local bottomRight = W - 2 - Shift("BOTTOMRIGHT")
	local function DefWidth(s) return (not inline and defOn) and n * (s + GAP) or 0 end
	local first = inline and want or math.min(want, band)
	local reserved = DefWidth(math.max(MIN_ICON, math.floor(first * Z.ElementScale("defensives") + 0.5)))
	local buff = inline and { 2 + Shift("BOTTOMLEFT"), 2 + Shift("BOTTOMLEFT") + buffW }
		or { bottomRight - reserved - buffW, bottomRight - reserved }

	-- Largeur permise à une rangée, et ce qui l'arrête ("ROLE", "BUFF", "DEFENSIVES", sinon nil : la case).
	-- Masqués (1.41.1), le rôle et le buff ne bornent plus rien.
	local function Line(spec, point)
		if type(spec) == "number" then return math.floor(W * spec), nil end
		local obstacle, blocker
		if spec == "ROLE" then
			if roleOn or leaderOn or classOn then obstacle, blocker = { role[1], topRight }, (roleOn or leaderOn) and "ROLE" or nil end
		elseif buffOn then
			obstacle, blocker = { buff[1], buff[2] }, "BUFF"
		elseif reserved > 0 then
			obstacle, blocker = { bottomRight - reserved + GAP, bottomRight }, "DEFENSIVES"
		end
		if not obstacle then return point:find("LEFT") and W - 2 - Start(point) or Start(point) - 2, nil end
		if point:find("LEFT") then return obstacle[1] - GAP - Start(point), blocker end
		return Start(point) - obstacle[2] - GAP, blocker
	end

	-- Rangées montrées : en Barre et Bandeau, une rangée seule peut grandir sur toute la hauteur de la barre de vie
	-- (1.41.1) ; à sa taille d'origine, elle laisse libre la ligne du texte.
	local size, maxH = want, math.floor((H - 4) / (canWrap and 2 or 1)) - (canWrap and 1 or 0)
	local maxAlone
	if inline then
		local both = hotsOn and debuffsOn
		local room = (inline == "EDGES" and not edgesTwo) and math.floor((hpH - textL - 2) / 2)
			or (both and math.floor((hpH - 1) / 2) or hpH)
		size = math.max(MIN_ICON, math.min(want, room))
		maxH = math.max(MIN_ICON, math.floor((hpH - 1) / 2))
		maxAlone = math.max(MIN_ICON, hpH)
	else
		size = math.min(want, band)
	end
	local largest = Z.limits.placement.size[2] / 100
	-- probe : seulement la taille que la rangée prendrait à la taille d'origine (sans celle de l'éditeur)
	local function Row(key, point, spec, count, alone, probe)
		local scale = probe and 1 or Z.ElementScale(key)
		local wanted = math.max(MIN_ICON, math.floor(size * scale + 0.5))
		local room, obstacle = Line(spec, point)
		local s, perLine, lines, blocker
		if inline then
			local high = (alone and maxAlone) or maxH
			s, perLine, lines = Fit(count, wanted, room, high, canWrap)
			if probe then return s end
			-- Ce qui l'empêcherait de grandir encore (message de l'éditeur), vu à la plus grande taille permise : un
			-- obstacle qui raccourcit sa ligne, l'autre rangée qui partage la hauteur, sinon la case
			local most = Fit(count, high, room, high, canWrap)
			if obstacle and most < high then blocker = obstacle
			elseif not alone and most >= high then blocker = key == "hots" and "DEBUFFS" or "HOTS" end
		else
			-- Plus grande que sa taille d'origine (éditeur), elle peut sortir de sa bande, jamais de la case
			local cap = math.min(H - 4, math.max(band, math.floor(band * scale)))
			s, perLine, lines = FitBand(count, wanted, room, cap, canWrap)
			if probe then return s end
			local high = math.min(H - 4, math.floor(band * largest))
			if obstacle and FitBand(count, high, room, high, canWrap) < high then blocker = obstacle end
		end
		local sign = SIGN[point]
		local x, y = sign[1] * (2 + Shift(point)), sign[2] * 2
		if inline then x, y = sign[1] * (2 + Shift(point) - inset), 0 end -- au bord de la barre de vie
		rows[key] = { point = point, relative = inline and "HP" or "CELL", x = x, y = y, size = s,
			perLine = perLine, lines = lines, dirX = sign[1], dirY = sign[2], blocker = blocker,
			width = perLine * (s + GAP) - GAP, height = lines * (s + GAP) - GAP }
	end
	-- Point D : une seule taille pour les petites icônes de la case (mes soins, affaiblissements, buff, gros
	-- défensifs), celle de la rangée montrée qui doit rapetisser le plus. La taille choisie dans l'éditeur
	-- s'applique ensuite à chacune.
	-- Point E, petite case (Tuile, Carré) : une rangée plus petite que sa taille d'origine retire, dans un ordre
	-- fixe, ce qui la gêne : en haut les soins des autres puis l'icône de classe, en bas le 2e affaiblissement que
	-- je ne dissipe pas puis mes buffs à reposer (un seul, le premier de ma liste). Jamais mes soins ni ce qui est à
	-- dissiper. Chaque retrait n'a lieu que si sa rangée manque encore de place.
	rows.retreat = {}
	if not inline and db.smallRetreat then
		local function Short(key) -- plus petite que sa taille d'origine (« size », encore celle de la forme ici)
			if key == "hots" then
				return hotsOn and Row("hots", rules.hots, rules.hotLine, Z.HotSlots(rows), false, true) < size
			end
			return debuffsOn and Row("debuffs", rules.debuffs, rules.debuffLine, Z.DebuffSlots(rows), false, true) < size
		end
		local steps = {
			{ "otherHots", "hots", Z.OtherHotCount() > 0 },
			{ "class", "hots", classOn },
			{ "debuff", "debuffs", select(3, Z.DebuffPlaces()) > 1 },
			{ "buff", "debuffs", buffOn },
		}
		for _, step in ipairs(steps) do
			if step[3] and Short(step[2]) then
				rows.retreat[step[1]] = true
				if step[1] == "class" then classOn = false TopRight() end
			end
		end
	end
	-- Placement par défaut (08/12/2026) : jamais sous FLOOR. Une rangée trop courte pour toutes ses places à cette
	-- taille en montre moins : les soins des autres partent d'abord, puis mes soins en trop ; pour les
	-- affaiblissements, les autres d'abord, ceux à dissiper en dernier (Z.DebuffPlaces). Réglage « Petite case :
	-- retirer le moins utile » décoché : tout reste, les rangées rapetissent comme avant (le choix du joueur).
	local floorSize = math.min(FLOOR, size)
	-- (une rangée réduite dans l'éditeur de placement en garde davantage : le choix du joueur passe avant)
	local function Capacity(key, spec, point, alone)
		local room = Line(spec, point)
		local least = math.max(MIN_ICON, math.floor(floorSize * Z.ElementScale(key) + 0.5))
		local perLine = math.max(1, math.floor((room + GAP) / (least + GAP)))
		local high = inline and ((alone and maxAlone) or maxH) or band
		local lines = (canWrap and 2 * least + GAP <= high) and 2 or 1
		return perLine * lines
	end
	local capped = db.smallRetreat
	if hotsOn and capped then
		local cap = Capacity("hots", rules.hotLine, rules.hots, inline and not debuffsOn)
		if Z.HotSlots(rows) > cap then
			local lock = Z.ShowsLockouts() and Z.LOCKOUT_COUNT or 0
			local mine = Z.HotCount()
			rows.otherCap = math.max(0, cap - mine - lock)
			rows.hotCap = math.max(1, cap - lock - Z.OtherHotCount(rows))
		end
	end
	if debuffsOn and capped then
		local cap = Capacity("debuffs", rules.debuffLine, rules.debuffs, inline and not hotsOn)
		if Z.DebuffSlots(rows) > cap then rows.debuffCap = math.max(1, cap) end
	end
	local hotSlots, debuffSlots = Z.HotSlots(rows), Z.DebuffSlots(rows)
	if hotsOn then size = math.min(size, Row("hots", rules.hots, rules.hotLine, hotSlots, inline and not debuffsOn, true)) end
	if debuffsOn then size = math.min(size, Row("debuffs", rules.debuffs, rules.debuffLine, debuffSlots, inline and not hotsOn, true)) end
	Row("hots", rules.hots, rules.hotLine, hotSlots, inline and not debuffsOn)
	Row("debuffs", rules.debuffs, rules.debuffLine, debuffSlots, inline and not hotsOn)
	-- le buff à la même taille (jamais plus grand : il borne déjà la rangée des affaiblissements)
	buffW = math.min(buffW, Z.ElementSize("buff", size))
	rows.buffW = buffW
	-- Barre, Bandeau : une place pour mes buffs à reposer, plus une par buff unique suivi (Bouclier de terre...), le
	-- nom commençant après elles (décision de l'auteur, 07/12/2026 : le buff unique ne prend jamais
	-- la place d'un buff à reposer)
	local buffSlots = 1
	if inline then
		if buffOn and Z.UniqueLive() then
			for _, check in ipairs(Z.uniqueChecks or {}) do
				if Z.BuffWatched(check) then buffSlots = buffSlots + 1 end
			end
		end
		buff[2] = buff[1] + buffSlots * (buffW + GAP) - GAP
	end

	-- Gros défensifs (Z.DefensiveCount au plus), du bord vers la gauche. Tuile et Carré : au coin bas droit, à la
	-- taille commune, mes buffs juste à leur gauche. Barre et Bandeau : sur la ligne du texte, juste avant le
	-- chiffre de vie ; ils s'arrêtent avant le buff, et passent entre les rangées qui vont jusqu'à eux.
	-- « flow » : coin d'où le conteneur du jeu range ses icônes.
	local defWanted = math.max(MIN_ICON, math.floor(size * Z.ElementScale("defensives") + 0.5))
	if not inline then
		local s = math.min(defWanted, H - 4)
		rows.defensives = { point = "BOTTOMRIGHT", relative = "CELL", x = -(2 + Shift("BOTTOMRIGHT")), y = 2, size = s,
			perLine = n, lines = 1, dirX = -1, dirY = 1, width = n * (s + GAP) - GAP, height = s }
		-- mes buffs collés aux défensifs (à leur taille réelle), vers la gauche quand il y en a plusieurs
		local right = bottomRight - DefWidth(s)
		buff = { right - buffW, right }
	end
	homes.buff = Home("BOTTOMLEFT", "CELL", "BOTTOMLEFT", buff[1], 2, buffW)
	rows.buffDir = inline and 1 or -1

	if inline then
		-- Nom et chiffre de vie sur une ligne (Barre, Bandeau). Le nom part après l'icône de rôle, à sa taille
		-- choisie, et après le badge du chef posé sur son coin ; l'icône masquée, il prend sa place (1.41.1).
		local overhang = leaderOn and math.max(0, math.ceil(leaderW / 2) - 2) or 0
		local nameAfter = lead + ((roleOn or leaderOn) and roleW + 5 + overhang or 3)
		-- jamais sur le buff, poussé vers la droite par un carré de coin. Barre sur deux lignes (08/12/2026) : le buff
		-- est en bas à gauche, seule la vie (en bas) commence après lui, le nom (en haut) part après le rôle
		local textAfter = nameAfter
		if buffOn then textAfter = math.max(nameAfter, buff[2] + 2 - inset) end
		if not edgesTwo then nameAfter = textAfter end
		classX = nameAfter -- l'icône de classe (allumée) juste après l'icône de rôle
		if classOn then nameAfter = nameAfter + classW + 2 end
		-- le nom s'arrête avant le chiffre de vie (au bout de la barre de vie) ; vie masquée, il va jusqu'au bout
		local textX, textW = -4, W - 2 * inset - 8
		local nameW = math.max(font, W - 2 * inset - 4 - digits - 2 - nameAfter)
		-- bord gauche d'une rangée montrée, en pixels de la case (nil : rangée éteinte ou vide)
		local function Left(key, on, count)
			if on and count > 0 then return Start(rows[key].point) - rows[key].width end
		end
		local hotsLeft, debuffsLeft = Left("hots", hotsOn, hotSlots), Left("debuffs", debuffsOn, debuffSlots)
		if inline == "BLOCK" then
			-- Le bloc fait la largeur de la plus longue rangée réglée (et montrée) ; le chiffre de vie se range à sa
			-- gauche, le nom s'arrête avant lui
			local left = (hotsLeft or debuffsLeft) and math.min(hotsLeft or W, debuffsLeft or W)
			if left then
				local textRight = math.max(inset + 1, left - 4)
				textW = math.max(1, math.min(digits, textRight - inset))
				textX = textRight - (W - inset)
				nameW = math.max(font, textRight - textW - 2 - (inset + nameAfter))
			end
		end
		-- « Vie et total » (« 2635 / 3875 ») sur deux lignes (la barre de vie est assez haute, sinon le pourcentage :
		-- point H), le nom en haut jusqu'à la rangée de mes soins, la vie en bas jusqu'à celle des affaiblissements
		-- (toujours à droite, comme sur une ligne)
		local nameY, textY = 0, 0
		if textOn and (textMode == "CURRENT" or edgesTwo) then
			local top, bottom = hotsLeft or W - 2, debuffsLeft or W - 2
			-- une rangée plus haute qu'une demi-barre de vie (seule, agrandie dans l'éditeur) arrête les deux lignes
			if hotsLeft and rows.hots.height * 2 > hpH then bottom = math.min(bottom, hotsLeft) end
			if debuffsLeft and rows.debuffs.height * 2 > hpH then top = math.min(top, debuffsLeft) end
			nameY, textY = math.ceil((textL + 1) / 2), -math.ceil((nameL + 1) / 2)
			nameW = math.max(font, top - GAP - (inset + nameAfter))
			-- (Barre : la vie part après le buff, l'icône de classe est sur la ligne du nom)
			local textFrom = edgesTwo and textAfter or classX
			local textRight = math.max(inset + textFrom + 1, bottom - 4)
			textX, textW = textRight - (W - inset), textRight - (inset + textFrom)
			rows.textLeft = inset + textFrom -- les petits chiffres raccourcissent la vie sans la pousser sous le buff
			rows.twoLines = math.min(top, bottom) -- les gros défensifs se posent avant les rangées
		end
		-- Barre sans texte de vie : le nom seul s'arrête avant les rangées
		if edgesTwo and not textOn then
			local stop = math.min(hotsLeft or W - 2, debuffsLeft or W - 2)
			nameW = math.max(font, math.min(nameW, stop - GAP - (inset + nameAfter)))
			rows.rowsLeft = stop -- les gros défensifs se posent avant les rangées
		end
		rows.textX, rows.textW = textX, textW -- chiffre du bouclier, gros défensifs
		rows.textEdge = W - inset + textX -- bord droit du texte de vie, en pixels de la case (petits chiffres, Frames.lua)
		homes.role = Home("LEFT", "HP", "LEFT", 3 + lead, roleY, roleW)
		homes.lowMana = Home("LEFT", "HP", "LEFT", 3 + lead, roleY, lowW)
		homes.class = Home("LEFT", "HP", "LEFT", classX, nameY, classW)
		homes.name = Home("LEFT", "HP", "LEFT", nameAfter, nameY, nameW, font + 2)
		homes.text = Home("RIGHT", "HP", "RIGHT", textX, textY, textW, font + 1)
	else
		-- Tuile, Carré : rôle, mana basse et classe en haut à gauche ; le nom au milieu sur toute la largeur, la vie
		-- sous lui
		homes.role = Home("TOPLEFT", "CELL", "TOPLEFT", roleLeft, -2, roleW)
		homes.lowMana = Home("TOPLEFT", "CELL", "TOPLEFT", roleLeft, -2, lowW)
		homes.class = Home("TOPLEFT", "CELL", "TOPLEFT", classX, -2, classW)
		if oneLine then
			homes.name = Home("LEFT", "CELL", "LEFT", 4, 0, math.max(font, W - 8 - digits - 4), font + 2)
			homes.text = Home("RIGHT", "CELL", "RIGHT", -4, 0, digits, font + 1)
		else
			homes.name = Home("CENTER", "CELL", "CENTER", 0, nameY, W - 8, font + 2)
			homes.text = Home("CENTER", "CELL", "CENTER", 0, textY, W - 8, font + 1)
		end
	end

	-- Point C, un seul centre : contrôle, affaiblissement important et icône centrale à la même place et à la même
	-- taille, jamais plus hauts que le milieu (Tuile, Carré). Barre et Bandeau : ils passent entre mes soins et les
	-- affaiblissements quand ces rangées vont jusqu'au centre de la case.
	local alertCap = mid
	if not inline then
		local top = hotsOn and rows.hots.height or 0
		local bottom = math.max(debuffsOn and rows.debuffs.height or 0, buffOn and buffW or 0, defOn and size or 0)
		alertCap = math.max(mid, H - 4 - 2 * math.max(top, bottom, roleOn and roleW or 0) - 2)
	end
	if inline then
		local topH, bottomH = 0, 0
		local function Reach(row, on, s) return on and RowLeft(row) < (W + s) / 2 end
		if Reach(rows.hots, hotsOn, icon + 8) then topH = rows.hots.height + 1 end
		if Reach(rows.debuffs, debuffsOn, icon + 8) then bottomH = rows.debuffs.height + 1 end
		local centerCap = math.floor(2 * math.min(H / 2 - inset - powerH - bottomH, H / 2 - inset - topH))
		alertCap = math.max(MIN_ICON, math.min(centerCap, hpH - 2 * math.max(topH, bottomH) - 2))
	end
	local alert = Cap(icon + 8, alertCap)
	homes.big = Home("CENTER", "CELL", "CENTER", 0, 0, Z.ElementSize("big", alert))
	homes.center = Home("CENTER", "CELL", "CENTER", 0, 0, Z.ElementSize("center", alert))
	local s = math.max(MIN_ICON, math.floor(alert * Z.ElementScale("controls") + 0.5))
	s = Fit(1, s, W - 4, inline and math.max(MIN_ICON, hpH - 2) or H - 4, false)
	rows.controls = { point = "CENTER", relative = "CELL", x = 0, y = 0, size = s, perLine = 1,
		lines = 1, dirX = 1, dirY = -1, flow = "TOPLEFT", width = s, height = s }

	if inline then
		local x, defLine = rows.textX - (inline == "BLOCK" and rows.textW or digits) - GAP, math.floor(W * 0.5)
		-- sur deux lignes : juste avant les rangées, sur la ligne du nom (plus bas)
		if rows.twoLines then x = math.min(-2, rows.twoLines - GAP - (W - inset)) end
		if rows.rowsLeft then x = math.min(-2, rows.rowsLeft - GAP - (W - inset)) end
		local right = W - inset + x -- bord droit des défensifs, dans la case
		if buffOn then defLine = math.min(defLine, right - buff[2] - GAP) end
		-- (le nom garde au moins sa largeur la plus petite avant eux : point F)
		if defOn then defLine = math.min(defLine, right - (inset + homes.name.x + font) - GAP) end
		local reach = 0
		for key, on in pairs({ hots = hotsOn, debuffs = debuffsOn }) do
			local row = rows[key]
			if on and RowLeft(row) < right then reach = math.max(reach, row.height + 1) end
		end
		-- Sur deux lignes (point F) : sur la ligne du nom seulement, sans descendre sur celle de la vie
		local y, high = 0, hpH - 2 * reach - 2
		if rows.twoLines then
			y = homes.name.y
			high = math.min(2 * (hpH / 2 - reach - 1 - y), 2 * (y - homes.text.y - textL / 2 - 1))
		end
		s = Fit(n, defWanted, math.max(MIN_ICON, defLine), math.max(MIN_ICON, math.floor(high)), false)
		rows.defensives = { point = "RIGHT", relative = "HP", x = x, y = y, size = s, perLine = n,
			lines = 1, dirX = -1, dirY = -1, flow = "TOPRIGHT", width = n * (s + GAP) - GAP, height = s }
		-- Point F (décision de l'auteur, 07/12/2026) : le nom s'arrête avant les gros défensifs (place gardée tant que
		-- le réglage est coché) ; une alerte du centre peut passer sur eux
		if defOn then
			local name = homes.name
			name.w = math.max(font, math.min(name.w, right - rows.defensives.width - GAP - (inset + name.x)))
		end
	end

	-- Point F, décision de l'auteur (07/12/2026) : le marqueur de raid rejoint le centre, sous les alertes, jamais
	-- plus grand qu'elles
	homes.marker = Home("CENTER", "CELL", "CENTER", 0, 0, Z.ElementSize("marker", math.min(icon, alert)))

	-- Point F : mes buffs, autant que la place en laisse. Tuile et Carré : vers la gauche jusqu'aux affaiblissements.
	-- Barre et Bandeau : leurs places (buffSlots), le nom commence juste après elles.
	rows.buffFit = buffSlots
	if not inline then
		local left = 2 + Shift("BOTTOMLEFT")
		if debuffsOn then left = left + rows.debuffs.width + GAP end
		rows.buffFit = math.max(1, math.floor((buff[2] - left + GAP) / (buffW + GAP)))
	end

	-- Point F, décision de l'auteur (07/12/2026) : les auras privées (dessinées par le jeu) bornées à la place libre
	-- au centre. Le réglage est une taille au plus : jamais plus hautes que le centre, et leurs places côte à côte
	-- entre ce qui le borde (Barre, Bandeau : le début du nom à gauche, mes soins ou les affaiblissements à droite
	-- quand ils sont à leur hauteur). Le nom, la vie, les alertes et les gros défensifs peuvent être dessous.
	local slots = Z.PRIVATE_SLOTS or 2
	local private = math.max(MIN_ICON, math.min(tonumber(db.privateAuraSize) or 20, inline and hpH or alertCap))
	local function PrivateFits(p)
		local half = (slots * (p + GAP) - GAP) / 2
		if not inline then return W / 2 - half >= 2 end
		if W / 2 - half < inset + homes.name.x then return false end
		local low, high = H / 2 - p / 2, H / 2 + p / 2
		for key, on in pairs({ hots = hotsOn, debuffs = debuffsOn }) do
			local row = rows[key]
			local bottom = key == "hots" and H - inset - row.height or inset + powerH
			local top = key == "hots" and H - inset or inset + powerH + row.height
			if on and high > bottom and low < top and W / 2 + half > RowLeft(row) - GAP then return false end
		end
		return true
	end
	-- Barre, Bandeau (08/12/2026) : les rangées prennent chacune une demi-barre de vie ; les auras privées se posent
	-- au milieu de la place du nom et de la vie, avant les rangées, sur toute la hauteur de la barre de vie (le nom
	-- et la vie restent écrits dessous). rows.privateX : leur recul depuis le centre de la case (place « Centre »).
	rows.privateX = 0
	if inline then
		local left, right = inset + homes.name.x, W - 2
		for key, on in pairs({ hots = hotsOn, debuffs = debuffsOn }) do
			if on then right = math.min(right, RowLeft(rows[key]) - GAP) end
		end
		local fit = math.floor((right - left + GAP) / slots - GAP)
		private = math.max(MIN_ICON, math.min(private, fit, hpH - 2))
		rows.privateX = math.floor((left + right) / 2 - W / 2)
	else
		while private > MIN_ICON and not PrivateFits(private) do private = private - 1 end
	end
	rows.privateSize = private

	-- Point F, décision de l'auteur (07/12/2026) : les barres fines de mes soins dans la zone des icônes, côte à côte
	-- sur 2 colonnes (une seule si le jeu ne passe pas à la ligne), à l'épaisseur qui tient (3 pixels au plus).
	-- Toujours calculées : la case d'exemple de l'éditeur les montre même masquées.
	do
		local row = rows.hots
		local cols = (hotSlots > 1 and Z.CanWrapAuras()) and 2 or 1
		-- (une colonne de plus tant que les lignes d'un pixel ne tiennent pas dans la hauteur de la zone)
		local most = math.max(1, math.floor((row.height + GAP) / (1 + GAP)))
		if cols > 1 then cols = math.max(cols, math.ceil(hotSlots / most)) end
		local lines = math.ceil(hotSlots / cols)
		local w = math.max(1, math.floor((row.width - (cols - 1) * GAP) / cols))
		local h = math.max(1, math.min(3, math.floor((row.height + GAP) / lines) - GAP))
		rows.bars = { point = row.point, relative = row.relative, x = row.x, y = row.y, dirX = row.dirX, dirY = row.dirY,
			perLine = cols, lines = lines, w = w, h = h, size = h, width = cols * (w + GAP) - GAP, height = lines * (h + GAP) - GAP }
	end
	return rows
end

-- Rend { hots, debuffs, defensives, controls (des rangées), homes (places d'origine des autres éléments),
-- textMode (format de la vie montré : point H), buffDir (sens de mes buffs : 1 vers la droite, -1 vers la gauche) }.
-- Une rangée : point d'accroche, cadre ("CELL" la case, "HP" la barre de vie), décalage x et y, taille des
-- icônes, icônes par ligne, lignes, sens (dirX, dirY), largeur et hauteur. La taille choisie dans l'éditeur de
-- placement (Z.ElementScale) agrandit ou réduit chaque rangée ; trop grande, elle passe à la ligne ou rapetisse.
-- width, height : taille d'une case plus petite (familier), sinon celle des joueurs.
function Z.AuraRows(width, height)
	local W, H = Z.CellSize()
	return Build(width or W, height or H)
end

-- Rangées des cases de joueurs pendant un passage sur toutes les cases (Z:Refresh, mode test) : un seul calcul,
-- refait si le premier conteneur d'auras vient de dire si le jeu passe à la ligne (Containers.lua : Probe).
-- pass : une table vide au début du passage.
function Z.PassRows(pass)
	if not pass.rows or pass.wrap ~= Z.boxWrap then pass.rows, pass.wrap = Z.AuraRows(), Z.boxWrap end
	return pass.rows
end

-- Choisit une forme. L'état d'avant est gardé : « Revenir » le rétablit (Z:UndoShape).
function Z:ApplyShape(id)
	local shape = Z.shapes[id]
	if not shape then return end
	local undo = { shape = Z.db.shape }
	for _, key in ipairs(Z.shapeKeys) do undo[key] = Z.db[key] end
	Z.shapeUndo = undo
	Z.db.shape = id
	for _, key in ipairs(Z.shapeKeys) do Z.db[key] = shape[key] end
	Z:Refresh()
end

function Z:UndoShape()
	local undo = Z.shapeUndo
	if not undo then return end
	Z.shapeUndo = nil
	for key, value in pairs(undo) do Z.db[key] = value end
	Z:Refresh()
end

-- Fait fn() comme si la forme id était choisie, à sa taille d'origine (vignettes de « Forme des cases ») : la
-- vraie disposition de cette forme, placements du joueur compris. Les réglages sont rendus aussitôt, même si fn
-- échoue ; les bornes du placement des vraies cases sont mises de côté, puis rendues telles quelles.
function Z.WithShape(id, fn)
	local shape, db = Z.shapes[id], Z.db
	if not shape then return end
	local saved = { shape = db.shape, autoShrink = db.autoShrink }
	for _, key in ipairs(Z.shapeKeys) do saved[key] = db[key] end
	db.shape, db.autoShrink = id, false
	for _, key in ipairs(Z.shapeKeys) do db[key] = shape[key] end
	local kept = Z.SwapPlacementRanges(nil)
	local ok, err = pcall(fn)
	for key, value in pairs(saved) do db[key] = value end
	Z.SwapPlacementRanges(kept)
	if not ok then error(err, 0) end
end

-- Icône d'une classe (nom interne : PRIEST...) sur une texture : l'image du jeu (atlas « classicon- »), sinon les
-- cercles de classe du jeu. Classe inconnue ou secrète : texture cachée. Rend true si elle est montrée.
function Z.SetClassIcon(tex, class)
	if type(class) ~= "string" or Z.IsSecret(class) then tex:Hide() return false end
	local atlas = "classicon-" .. class:lower()
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		tex:SetAtlas(atlas)
	elseif CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
		tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
		tex:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
	else
		tex:Hide()
		return false
	end
	tex:Show()
	return true
end

-- Couleur de classe, naturelle (celle du jeu) ou vive : plus saturée, sans perdre la teinte de la classe
function Z.ClassColor(class)
	local color = class and C_ClassColor.GetClassColor(class)
	if not color then return 0.6, 0.6, 0.6 end
	local r, g, b = color.r, color.g, color.b
	if Z.db.classIntensity ~= "VIVID" then return r, g, b end
	local gray = (r + g + b) / 3
	r, g, b = gray + (r - gray) * 1.35, gray + (g - gray) * 1.35, gray + (b - gray) * 1.35
	local top = math.max(r, g, b, 0.01)
	local lift = math.min(1 / top, 1.15) -- éclaircit sans dépasser le blanc
	return math.max(0, math.min(1, r * lift)), math.max(0, math.min(1, g * lift)), math.max(0, math.min(1, b * lift))
end
