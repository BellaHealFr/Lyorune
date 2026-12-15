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
--   size        : taille voulue des icônes, en part de la hauteur de la case (formes étroites, lot A, 14/12/2026 :
--                 16 pixels au départ, cette taille, 24 au plus, seulement si toutes les icônes et le nom y tiennent)
--   hots, debuffs : coin de départ de chaque rangée
--   hotLine, debuffLine : largeur permise à la rangée : "ROLE" jusqu'au rôle, au chef et à l'icône de classe,
--                 "BUFF" jusqu'à mes buffs et aux gros défensifs, un nombre : part de la largeur de la case. Trop
--                 longue, la rangée rapetisse.
--   wrap        : la rangée trop longue passe d'abord à la ligne (2 lignes au plus)
--   inline      : "EDGES" rangées collées aux bords haut et bas de la barre de vie, à une taille qui laisse libre
--                 la ligne du texte ; "LINE" (Bandeau) : colonnes de gauche à droite, par paliers selon la hauteur
--                 (Strip, formes étroites, lot B) ; hotLine et debuffLine n'y servent pas.
-- Placement par défaut (08/12/2026, choix de l'auteur) : des zones fixes, des icônes jamais plus petites que
-- FLOOR ; une rangée trop longue montre moins d'icônes (rows.hotCap, rows.otherCap, rows.debuffCap). Le joueur
-- reste libre de tout déplacer ou agrandir dans l'éditeur de placement.
--   badge      : le chef est un petit badge sur le coin de l'icône de rôle (sinon à sa droite)
--   defensives : gros défensifs montrés au plus (Z.DefensiveCount)
--   oneLine    : le nom et la vie sur la même ligne (Tuile : les bandes d'icônes y gagnent leur hauteur)
--   low        : "STACK", trop basse pour ses deux bandes d'icônes, la case prend les paliers de la Barre (Tuile)
-- « min » : case la plus petite de la forme (décision de l'auteur, 12/12/2026), au-dessus de Z.limits : en dessous,
-- les éléments se couvrent. Lu par Z.MinLimit (Core.lua).
Z.shapes = {
	BAR    = { width = 122, height = 50, fontSize = 11, powerHeight = 3, inline = true, shrink = "WIDTH", badge = true,
		defensives = 1, min = function(id) return Z.StripLeast(id) end,
		auras = { size = 0.32, hots = "RIGHT", debuffs = "RIGHT", hotLine = 0.5, debuffLine = 0.5, inline = "STACK" } },
	TILE   = { width = 120, height = 60, fontSize = 11, powerHeight = 4, shrink = "BOTH",
		min = function(id) return Z.TileLeast(id) end,
		auras = { size = 0.26, hots = "TOPRIGHT", debuffs = "BOTTOMLEFT", hotLine = "ROLE", debuffLine = "BUFF", oneLine = true,
			low = "STACK" } },
	SQUARE = { width = 74,  height = 62, fontSize = 10, powerHeight = 4, badge = true,
		min = function(id) return Z.SquareLeast(id) end,
		auras = { size = 0.175, hots = "TOPRIGHT", debuffs = "BOTTOMLEFT", hotLine = "ROLE", debuffLine = "BUFF", wrap = true } },
	BANNER = { width = 128, height = 30, fontSize = 10, powerHeight = 2, inline = true, shrink = "WIDTH", badge = true,
		defensives = 1, min = function(id) return Z.StripLeast(id) end,
		auras = { size = 0.67, hots = "RIGHT", debuffs = "RIGHT", hotLine = 0.5, debuffLine = 0.5, inline = "LINE" } },
}
Z.shapeKeys = { "width", "height", "fontSize", "powerHeight" } -- les réglages qu'une forme décide

function Z:Shape()
	return Z.shapes[Z.db.shape] or Z.shapes.TILE
end

-- Icônes hors de la case (réglage « iconsOutside ») : Barre et Bandeau seulement, sans effet en Tuile et en Carré.
-- C84 (décision de l'auteur, 14/12/2026) : en groupe de cinq seulement. En raid, elles restent dans la case : les
-- colonnes ne s'écartent plus et le raid de 40 tient sur l'écran. Le raid : le vrai groupe, celui du mode test (plus
-- de 5 faux joueurs), ou celui que pose Z.WithRaidLayout (dessins d'un raid dans les options, profil « Raid 40 »).
local forcedRaid -- (nil : la situation du moment)
function Z.InRaidLayout()
	if forcedRaid ~= nil then return forcedRaid end
	if Z.previewActive then return Z:PreviewSize() > 5 end
	return IsInRaid() and true or false
end
-- Fait fn() comme en raid (raid vrai) ou en groupe de cinq (faux), puis rend la situation d'avant, même si fn échoue
function Z.WithRaidLayout(raid, fn)
	local kept = forcedRaid
	forcedRaid = raid and true or false
	local ok, err = pcall(fn)
	forcedRaid = kept
	if not ok then error(err, 0) end
end
function Z.IconsOutside()
	local rules = Z:Shape().auras
	return Z.db.iconsOutside and rules and rules.inline and not Z.InRaidLayout() and true or false
end

----------------------------------------------------------------------------------------------------
-- Rangées d'icônes de la forme choisie, à la taille de la case : un seul calcul, lu par les vraies cases
-- (Auras.lua, Containers.lua), le mode test, la case témoin et les bornes de l'éditeur (Placement.lua).
----------------------------------------------------------------------------------------------------
local GAP, MIN_ICON = 2, 5 -- écart entre deux icônes, icône la plus petite (agrandie dans l'éditeur, case minuscule)
local FLOOR = 16 -- icône la plus petite d'une rangée à sa taille d'origine : au-delà, moins d'icônes
local SIGN = { TOPLEFT = { 1, -1 }, TOPRIGHT = { -1, -1 }, BOTTOMLEFT = { 1, 1 }, BOTTOMRIGHT = { -1, 1 }, RIGHT = { -1, -1 } }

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

-- Place de l'affaiblissement qui bloque un de mes sorts, au bout de mes soins : aucune sur un Bandeau trop court qui
-- l'a retirée (après mes soins en trop, avant les affaiblissements : Strip)
function Z.LockoutCount(rows)
	return (Z.ShowsLockouts() and not Retreated(rows, "lockout")) and Z.LOCKOUT_COUNT or 0
end

-- Places prises au bout de la rangée : l'affaiblissement qui bloque un de mes sorts, puis les soins des autres
local function TailCount(rows)
	return Z.LockoutCount(rows) + Z.OtherHotCount(rows)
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

-- Une rangée de n icônes de taille « size », qui doit tenir dans « line » pixels de large : trop longue, elle
-- rapetisse. Rend la taille, les icônes par ligne, les lignes (une).
-- (Barre, Bandeau ; Tuile et Carré ont leurs bandes : FitBand)
local function Fit(n, size, line, maxH)
	local most = math.floor((line + GAP) / math.max(1, n) - GAP)
	return math.max(MIN_ICON, math.min(size, maxH, most)), n, 1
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

----------------------------------------------------------------------------------------------------
-- Bandeau (formes étroites, lot B, décision de l'auteur du 14/12/2026). Des colonnes de gauche à droite, chacune
-- sur la hauteur de la barre de vie, jamais l'une sur l'autre :
--   1. l'icône de rôle (le chef en badge sur son coin) et mes buffs à reposer : l'un au-dessus de l'autre quand la
--      barre de vie est assez haute, sinon côte à côte ;
--   2. le nom en haut, la vie dessous (au milieu, seul, si l'autre est masqué) ; l'icône de classe avant le nom ;
--   3. palier bas : le gros défensif, puis une rangée au bout (mes soins au bord, les affaiblissements à leur
--      gauche) ; palier haut, quand deux rangées de FLOOR tiennent dans la hauteur : mes soins en haut au bout de la
--      ligne du nom, les affaiblissements en bas au bout de celle de la vie, le gros défensif juste avant eux.
-- Les icônes gardent FLOOR : le nom garde ses 8 lettres (Z.NameLeast) et la vie son chiffre, les places d'icônes sont
-- ce qui reste. Ce qui manque de place part dans l'ordre : soins des autres, 2e affaiblissement que je ne dissipe
-- pas, mes soins en trop, l'affaiblissement qui bloque un de mes sorts, puis les affaiblissements (ceux à dissiper en
-- dernier) ; il reste toujours un de mes soins et un affaiblissement. L'icône de classe part avant tout cela.
-- Chef de groupe en badge sur le coin de l'icône de rôle : formes qui le veulent, et toute case dessinée en
-- rangées (rows.strip : Barre, Bandeau, Tuile basse). rows : Z.AuraRows de la case (nil : la forme seule).
function Z.Badged(rows)
	return (Z:Shape().badge or (rows and rows.strip)) and true or false
end

-- Le centre (alertes, marqueur, auras privées) se pose entre la colonne 1 et les rangées : il peut passer sur le
-- texte et le gros défensif, jamais sur le reste. La plus petite case (Z.StripLeast) est celle où tout cela tient.
----------------------------------------------------------------------------------------------------
local TEXT_GAP = 3 -- entre le texte (nom, vie) et l'icône qui le suit

-- Palier haut : deux rangées de FLOOR l'une sur l'autre dans la barre de vie (hpH : sa hauteur, barre de mana montrée)
local function StripHigh(hpH) return hpH >= 2 * FLOOR + GAP + 2 end

-- Hauteur du bloc du texte : le nom au-dessus de la vie (leurs lignes autour de son milieu), ou celui des deux qui
-- est montré, 0 sans aucun
local function TextBlock(nameL, textL, nameOn, textOn)
	if nameOn and textOn then
		return math.max(2 * math.ceil((textL + 1) / 2) + nameL, 2 * math.ceil((nameL + 1) / 2) + textL)
	end
	return nameOn and nameL or textOn and textL or 0
end

-- Barre (formes étroites, lot C, décision de l'auteur du 14/12/2026) : rangées d'icônes de FLOOR qui tiennent en bas,
-- sous le bloc du texte (block). Rend 2 (deux rangées : mes soins au-dessus des affaiblissements), 1 (une rangée),
-- ou nil : trop basse, la Barre prend les paliers du Bandeau. both : mes soins et les affaiblissements montrés.
local function StackRows(hpH, block, both)
	local free = hpH - 2 - (block > 0 and block + GAP or 0)
	if both and free >= 2 * FLOOR + GAP then return 2 end
	if free >= FLOOR then return 1 end
end

-- Colonne 1. x0 : son bord gauche (pixels de la case) ; roleW : 0 sans rôle ni chef ; badge : 0 sans chef ; buffW :
-- taille de mes buffs, buffWide : leur largeur (0 : éteints). Rend son bord droit, l'abscisse de mes buffs et la
-- hauteur du rôle depuis le milieu de la barre de vie (nil : au milieu, côte à côte).
-- L'un au-dessus de l'autre : mes buffs en bas (un pixel au-dessus du bas), le rôle en haut, et son badge, descendu
-- pour rester dans la case (comme rows.leaderDY), au-dessus d'eux aussi.
local function StripLeft(x0, roleW, badge, buffW, buffWide, hpH, inset)
	local roleRight = roleW > 0 and x0 + roleW + (badge > 0 and math.ceil(badge / 2) or 0) or nil
	if buffWide == 0 then return roleRight or x0, nil, nil end
	if not roleRight then return x0 + buffWide, x0, nil end
	local buffTop = 1 + buffW -- (pixels depuis le bas de la barre de vie)
	for margin = 2, 0, -1 do
		local top = hpH - margin
		local fits = top - roleW >= buffTop
		if fits and badge > 0 then fits = top + math.min(0, math.floor(hpH + inset - top - badge / 2)) - badge / 2 >= buffTop end
		if fits then return math.max(roleRight, x0 + buffWide), x0, hpH / 2 - margin - roleW / 2 end
	end
	return roleRight + GAP + buffWide, roleRight + GAP, nil
end

-- Règle 4 des formes étroites : la plus petite case du Bandeau id, calculée depuis ce qui doit y tenir (le rôle, le
-- chef et un buff ; le nom de 8 lettres et la vie ; le gros défensif, un de mes soins et un affaiblissement à FLOOR),
-- à la police, au thème et à la barre de mana réglés. Pour une autre forme que celle choisie : sa police et sa barre
-- de mana d'origine (celles qu'elle donnerait). La largeur suit la hauteur de la case (basse, la colonne 1 est côte à
-- côte). Rend { width, height }, arrondis au pas des réglages.
function Z.StripLeast(id)
	local db, theme, shape, lim = Z.db, Z:Theme(), Z.shapes[id], Z.limits
	local own = id == db.shape
	local font = (own and db.fontSize or shape.fontSize) + (theme.fontBonus or 0)
	local inset = Z.UI.Inset(theme.borderSize, db.corners == "ROUND")
	local power = db.manaBars ~= "OFF" and Z.PowerHeight(lim.height[2], not own and shape.powerHeight or nil) + 1 or 0
	local function Grid(key, value)
		local r = lim[key]
		return math.max(r[1], math.min(r[2], r[1] + math.ceil((value - r[1]) / r[3]) * r[3]))
	end
	-- hauteur : une icône de FLOOR, et le nom au-dessus de la vie (Strip : leurs lignes autour du milieu)
	local nameL, textL = math.ceil(font * Z.LETTERS), math.ceil((font - 1) * Z.LETTERS)
	local nameOn, textOn = db.showName and true or false, db.text ~= "NONE"
	local lines = nameOn and textOn and TextBlock(nameL, textL, true, true) or nameL
	local height = Grid("height", math.max(FLOOR + 2, lines) + 2 * inset + power)
	-- largeur, à la hauteur de la case (jamais sous la plus petite)
	local H = math.max(height, own and db.height or shape.height)
	local hpH = H - 2 * inset - power
	local icon = math.max(10, math.floor(H * 0.30 + 0.5))
	local left = StripLeft(inset + 3, icon - 2, Z.BadgeSize(icon, shape), FLOOR, FLOOR, hpH, inset) + GAP
	local name, digits = Z.NameLeast(font), math.ceil(font * Z.DIGITS)
	local need = math.max(name, digits) + TEXT_GAP + 3 * FLOOR + 2 * GAP
	if StripHigh(hpH) then need = math.max(name + TEXT_GAP + FLOOR, digits + TEXT_GAP + 2 * FLOOR + GAP) end
	-- Barre empilée : le texte sur toute la largeur (jusqu'à 4 pixels du bord), les rangées en bas
	local stacked = shape.auras.inline == "STACK" or shape.auras.low == "STACK"
	local stack = stacked and StackRows(hpH, TextBlock(nameL, textL, nameOn, textOn), true)
	if stack then
		local text = math.max(nameOn and name or 0, textOn and digits or 0) + inset + 2
		need = math.max(text, stack == 2 and 2 * FLOOR + GAP or 3 * FLOOR + 2 * GAP)
	end
	return { width = Grid("width", left + need + 2), height = height }
end

-- Tuile (formes étroites, lot D, 15/12/2026) : vrai quand ses deux bandes d'icônes (mes soins en haut, les
-- affaiblissements en bas, autour du nom et de la vie) ne tiennent plus à FLOOR dans la case de hauteur H : elle
-- prend alors les paliers de la Barre (Strip). Même calcul que les bandes de Lay.
local function TileLow(H, inset, powerH, nameL, textL, oneLine, textOn)
	local need = oneLine and nameL or nameL + (textOn and textL + 1 or 0)
	local total = H - 2 - (inset + powerH + 1) - need - 2
	if textOn and not oneLine and total == 2 * FLOOR - 1 then total = total + 1 end
	return math.floor(total / 2) < FLOOR
end

-- Règle 4 pour la Tuile : basse, le minimum de la Barre (Z.StripLeast) ; assez haute pour ses bandes, la largeur
-- du nom de 8 lettres et de la vie sur la même ligne (ou du nom seul, la vie sous lui). Rend { width, height }.
function Z.TileLeast(id)
	local db, theme, shape, lim = Z.db, Z:Theme(), Z.shapes[id], Z.limits
	local least = Z.StripLeast(id)
	local own = id == db.shape
	local font = (own and db.fontSize or shape.fontSize) + (theme.fontBonus or 0)
	local inset = Z.UI.Inset(theme.borderSize, db.corners == "ROUND")
	local H = math.max(least.height, own and db.height or shape.height)
	local power = db.manaBars ~= "OFF" and Z.PowerHeight(H, not own and shape.powerHeight or nil) + 1 or 0
	local textOn = db.text ~= "NONE"
	local oneLine = textOn and db.text ~= "CURRENT"
	local nameL, textL = math.ceil(font * Z.LETTERS), math.ceil((font - 1) * Z.LETTERS)
	if TileLow(H, inset, power, nameL, textL, oneLine, textOn) then return least end
	local need = (db.showName and Z.NameLeast(font) or 0) + (oneLine and math.ceil(font * Z.DIGITS) + 4 or 0) + 8
	-- (la bande du bas : un affaiblissement, mon buff et le gros défensif à FLOOR, dans les bords)
	need = math.max(need, 3 * FLOOR + 2 * GAP + 4 + 2 * inset)
	local r = lim.width
	return { width = math.max(r[1], math.min(r[2], r[1] + math.ceil((need - r[1]) / r[3]) * r[3])), height = least.height }
end

-- Règle 4 pour le Carré (formes étroites, lot E) : ses deux bandes d'icônes de FLOOR autour du nom et de la vie (même
-- calcul que les bandes de Lay), le nom de 8 lettres sur la largeur (W - 8), et la bande du bas (un affaiblissement,
-- mon buff et le gros défensif). Jamais sous 60 x 60 (taille de départ de la forme). Rend { width, height }.
function Z.SquareLeast(id)
	local db, theme, shape, lim = Z.db, Z:Theme(), Z.shapes[id], Z.limits
	local own = id == db.shape
	local font = (own and db.fontSize or shape.fontSize) + (theme.fontBonus or 0)
	local inset = Z.UI.Inset(theme.borderSize, db.corners == "ROUND")
	local power = db.manaBars ~= "OFF" and Z.PowerHeight(lim.height[2], not own and shape.powerHeight or nil) + 1 or 0
	local textOn = db.text ~= "NONE"
	local need = math.ceil(font * Z.LETTERS) + (textOn and math.ceil((font - 1) * Z.LETTERS) + 1 or 0)
	-- (Lay : total = H - 2 - pied - milieu - 2, deux bandes de FLOOR ; un pixel d'écart cédé avec la vie sous le nom)
	local height = 2 * FLOOR + 4 + (inset + power + 1) + need - (textOn and 1 or 0)
	local width = math.max(db.showName and Z.NameLeast(font) + 8 or 0, 3 * FLOOR + 2 * GAP + 4 + 2 * inset)
	local function Grid(key, value)
		local r = lim[key]
		return math.max(60, r[1], math.min(r[2], r[1] + math.ceil((value - r[1]) / r[3]) * r[3]))
	end
	return { width = Grid("width", width), height = Grid("height", height) }
end

-- Le Bandeau dans la case W x H (Lay lui passe ce qu'il a déjà calculé : c). Remplit rows ; rend les places de mes
-- soins et des affaiblissements (pour les rangées hors de la case : Finish).
local function Strip(W, H, rows, c)
	local db, homes, inset, hpH, font, Shift, Size = Z.db, rows.homes, c.inset, c.hpH, c.font, c.Shift, c.Size
	local icon, nameL, textL = c.icon, c.nameL, c.textL
	local nameOn, textOn = db.showName and true or false, db.text ~= "NONE"
	local roleOn, leaderOn, buffOn, defOn, classOn = c.roleOn, c.leaderOn, c.buffOn, c.defOn, c.classOn
	local hotsOn, debuffsOn, capped = c.hotsOn, c.debuffsOn, db.smallRetreat
	local lowOn = (tonumber(db.lowManaHealers) or 0) > 0
	-- Barre empilée (lot C) : le bloc du texte en haut, une ou deux rangées en bas (stack : leur nombre)
	local block = TextBlock(nameL, textL, nameOn, textOn)
	local stack = c.stack and StackRows(hpH, block, hotsOn and debuffsOn) or nil
	local high = not stack and StripHigh(hpH)
	local split = high or stack == 2 -- (mes soins et les affaiblissements chacun sur sa rangée)
	-- icônes : la taille voulue (FLOOR, plus quand tout tient : Fitted), dans la hauteur de leur rangée
	local rowRoom = high and math.floor((hpH - GAP - 2) / 2) or hpH - 2
	if stack then rowRoom = math.floor((hpH - 2 - (block > 0 and block + GAP or 0) - (stack - 1) * GAP) / stack) end
	local s = math.max(MIN_ICON, math.min(c.want, rowRoom))
	-- (agrandie dans l'éditeur : jusqu'à la hauteur de sa rangée, toute la barre de vie si l'autre rangée est éteinte)
	-- (empilée : jamais plus haute que sa rangée, le texte garde sa place)
	local alone = { hots = not stack and not debuffsOn, debuffs = not stack and not hotsOn }
	local function Scaled(key)
		return math.max(MIN_ICON, math.min(alone[key] and hpH - 2 or rowRoom, math.floor(s * Z.ElementScale(key) + 0.5)))
	end

	-- Colonne 1
	local roleW, lowW = Size("role", icon - 2), Size("lowMana", icon - 2)
	local colW = (roleOn or leaderOn or lowOn) and math.max(roleW, lowOn and lowW or 0) or 0
	local leaderW = Size("leader", Z.BadgeSize(icon, Z:Shape().badge and Z:Shape() or Z.shapes.BAR)) -- (Tuile basse : en badge)
	rows.leaderW, rows.strip = leaderW, true
	local buffW = math.min(rowRoom, Size("buff", s))
	local buffSlots = 0
	if buffOn then
		buffSlots = 1 -- (plus une par buff unique suivi, Bouclier de terre... : jamais à la place d'un buff à reposer)
		if Z.UniqueLive() then
			for _, check in ipairs(Z.uniqueChecks or {}) do
				if Z.BuffWatched(check) then buffSlots = buffSlots + 1 end
			end
		end
	end
	local x0 = inset + 3 + Shift("TOPLEFT")
	local colRight, buffX, roleY, textFrom
	local function Column() -- (refaite quand le buff unique rend sa place : plus bas)
		colRight, buffX, roleY = StripLeft(x0, colW, leaderOn and leaderW or 0, buffW,
			buffSlots > 0 and buffSlots * (buffW + GAP) - GAP or 0, hpH, inset)
		roleY = roleY or 0
		textFrom = colRight > x0 and colRight + GAP or x0
	end
	Column()

	-- Ce que le texte demande, et les places d'icônes qui restent
	local R = W - 2 - Shift("RIGHT") -- bord droit des rangées
	local classW = Size("class", math.min(icon - 2, nameL + 2)) -- (jamais plus haute que la ligne du nom)
	local nameNeed, digits = nameOn and Z.NameLeast(font) or 0, textOn and math.ceil(font * Z.DIGITS) or 0
	local n = Z.DefensiveCount()
	local defS = Scaled("defensives")
	local defWide = n * (defS + GAP) - GAP
	local function Line(need) return need > 0 and need + TEXT_GAP or 0 end
	local function Places(room) return math.floor((room + GAP) / (s + GAP)) end
	local function Top() return Line(nameNeed + (classOn and classW + 2 or 0)) end
	local function Bottom() return Line(digits) + (defOn and defWide + GAP or 0) end
	local defBlock = defOn and defWide + GAP or 0
	local function Room() -- places de la rangée du palier bas ; du palier haut, celles d'en haut et d'en bas
		if stack == 2 then return Places(R - textFrom), Places(R - textFrom - defBlock) end
		if stack then return Places(R - textFrom - defBlock) end
		if high then return Places(R - textFrom - Top()), Places(R - textFrom - Bottom()) end
		local need = math.max(Top(), Line(digits))
		return Places(R - textFrom - need - defBlock)
	end
	-- Barre empilée : les places du buff unique (Bouclier de terre...) ne prennent jamais celle d'un de mes soins ou d'un
	-- affaiblissement ; la rangée du bas trop courte, mes buffs n'en gardent qu'une
	local function Short()
		local one, two = Room()
		if split then return one < (hotsOn and 1 or 0) or two < (debuffsOn and 1 or 0) end
		return one < (hotsOn and 1 or 0) + (debuffsOn and 1 or 0)
	end
	if stack and capped and buffSlots > 1 and Short() then buffSlots = 1 Column() end
	local lineEnd = math.min(R + GAP - TEXT_GAP, W - inset - 4) -- (empilée : fin des lignes du texte)
	if stack then -- l'icône de classe part quand le nom n'a plus ses 8 lettres après elle
		if classOn and capped and nameOn and lineEnd - textFrom - classW - 2 < nameNeed then classOn, rows.retreat.class = false, true end
	else
		local least = (hotsOn and 1 or 0) + (high and 0 or (debuffsOn and 1 or 0))
		if classOn and capped and (Room()) < least then classOn, rows.retreat.class = false, true end
		-- Bandeau : puis la place du buff unique, pour que le nom garde ses 8 lettres (choix du 15/12/2026)
		if capped and buffSlots > 1 and Short() then buffSlots = 1 Column() end
	end

	-- Retraits, dans l'ordre fixe, tant que la rangée (cap places) déborde
	local function Trim(cap, withHots, withDebuffs)
		local function Over() return (withHots and Z.HotSlots(rows) or 0) + (withDebuffs and Z.DebuffSlots(rows) or 0) - cap end
		if withHots and Over() > 0 and Z.OtherHotCount(rows) > 0 then
			rows.otherCap = math.max(0, Z.OtherHotCount(rows) - Over())
		end
		if withDebuffs and Over() > 0 and select(3, Z.DebuffPlaces(rows)) > 1 then rows.retreat.debuff = true end
		if withHots and Over() > 0 then rows.hotCap = math.max(1, Z.HotCount(rows) - Over()) end
		if withHots and Over() > 0 and Z.LockoutCount(rows) > 0 then rows.retreat.lockout = true end
		if withDebuffs and Over() > 0 then rows.debuffCap = math.max(1, Z.DebuffSlots(rows) - Over()) end
	end
	if capped then
		local one, two = Room()
		if split then
			if hotsOn then Trim(one, true, false) end
			if debuffsOn then Trim(two, false, true) end
		else
			Trim(one, hotsOn, debuffsOn)
		end
	end
	local hotSlots, debuffSlots = Z.HotSlots(rows), Z.DebuffSlots(rows)
	-- « Petite case : retirer le moins utile » décoché : tout reste, les icônes rapetissent (le choix du joueur)
	if not capped then
		local function Fits(places, count) return count > 0 and math.floor((places * (s + GAP)) / count - GAP) or s end
		local one, two = Room()
		if split then
			s = math.min(s, hotsOn and Fits(one, hotSlots) or s, debuffsOn and Fits(two, debuffSlots) or s)
		else
			s = math.min(s, Fits(one, (hotsOn and hotSlots or 0) + (debuffsOn and debuffSlots or 0)))
		end
		s = math.max(MIN_ICON, s)
		buffW = math.min(buffW, s)
	end

	-- Rangées, de la droite vers la gauche
	local hotS, debS = Scaled("hots"), Scaled("debuffs")
	local grown = debuffsOn and c.extra or 0
	local hotsWide = hotSlots * (hotS + GAP) - GAP
	local bigs = grown > 0 and math.min((select(2, Z.DebuffPlaces(rows))), debuffSlots) or 0
	local debWide = debuffSlots * (debS + GAP) - GAP + bigs * grown
	local edge = R + GAP -- bord gauche de ce qui est déjà posé à droite, écart compris
	local function Put(on, wide)
		if not on then return nil end
		edge = edge - GAP - wide
		return edge + wide
	end
	-- fin d'une ligne de texte : avant ce qui la suit, à 4 pixels du bord de la barre de vie si rien ne la suit
	local function TextEnd() return math.min(edge - TEXT_GAP, W - inset - 4) end
	local hotsY, lowY, nameY, textY = 0, 0, 0, 0
	if nameOn and textOn then nameY, textY = math.ceil((textL + 1) / 2), -math.ceil((nameL + 1) / 2) end
	local hotsRight, debRight, defRight, nameEnd, textEnd, stop
	local debY, defY, blockTop, blockLow, under -- (empilée : places des rangées en bas, bornes du bloc du texte)
	if stack then
		-- Barre empilée : les rangées collées en bas (un pixel au-dessus du bas de la barre de vie), mes soins au bord ;
		-- sur deux rangées, mes soins au-dessus. Le nom et la vie au milieu de la place qui reste en haut, jusqu'au bout.
		local function Low(size, below) return -(hpH / 2 - 1 - (below or 0) - size / 2) end
		nameEnd = TextEnd()
		textEnd = nameEnd
		local rowsH
		if stack == 2 then
			debRight = Put(debuffsOn, debWide)
			defRight = Put(defOn, defWide)
			under = math.max(debuffsOn and debS + grown or 0, defOn and defS or 0)
			edge = R + GAP
			hotsRight = Put(hotsOn, hotsWide)
			hotsY, rowsH = Low(hotS, under + GAP), under + GAP + hotS
		else
			hotsRight = Put(hotsOn, hotsWide)
			debRight = Put(debuffsOn, debWide)
			defRight = Put(defOn, defWide)
			rowsH = math.max(hotsOn and hotS or 0, debuffsOn and debS + grown or 0, defOn and defS or 0)
			hotsY, under = Low(hotS), rowsH
		end
		debY, defY = Low(debS + grown), Low(defS)
		blockTop, blockLow = hpH / 2 - 1, -(hpH / 2 - 1) + rowsH + GAP
		local mid = (blockTop + blockLow) / 2
		nameY, textY = mid, mid
		if nameOn and textOn then nameY, textY = mid + math.ceil((textL + 1) / 2), mid - math.ceil((nameL + 1) / 2) end
		stop = R + GAP
	elseif high then
		-- (le nom et la vie au milieu des rangées à leur taille d'origine ; mes soins agrandis restent dans la case)
		nameY, textY = hpH / 2 - 1 - s / 2, -(hpH / 2 - 1 - s / 2)
		hotsY, lowY = hpH / 2 - 1 - hotS / 2, textY
		hotsRight = Put(hotsOn, hotsWide)
		nameEnd, stop = TextEnd(), edge
		edge = R + GAP
		debRight = Put(debuffsOn, debWide)
		stop = math.min(stop, edge)
		defRight = Put(defOn, defWide)
		textEnd = TextEnd()
	else
		hotsRight = Put(hotsOn, hotsWide)
		debRight = Put(debuffsOn, debWide)
		stop = edge
		defRight = Put(defOn, defWide)
		textEnd = TextEnd()
		nameEnd = textEnd
	end
	stop = stop - GAP
	local function Row(right, size, count, y, wide)
		return { point = "RIGHT", relative = "HP", x = (right or R) - (W - inset), y = y, size = size, recess = R - (right or R),
			flow = "TOPRIGHT", perLine = count, lines = 1, dirX = -1, dirY = -1, room = wide, width = wide, height = size }
	end
	rows.hots = Row(hotsRight, hotS, hotSlots, hotsY, hotsWide)
	-- (éditeur : ce qui l'empêche de grandir encore, l'autre rangée qui partage la place)
	rows.hots.blocker = debuffsOn and "DEBUFFS" or nil
	local row = Row(debRight, debS, debuffSlots, debY or (lowY == 0 and 0 or -(hpH / 2 - 1 - (debS + grown) / 2)), debWide)
	if grown > 0 then -- (ceux que je dissipe plus grands : au milieu de la rangée, les petits à côté)
		row.extra, row.big, row.bigs, row.height, row.flow = grown, debS + grown, bigs, debS + grown, "RIGHT"
	end
	row.blocker = hotsOn and "HOTS" or nil
	rows.debuffs = row
	rows.defensives = Row(defRight, defS, n, defY or (lowY == 0 and 0 or -(hpH / 2 - 1 - defS / 2)), defWide)
	rows.defensives.perLine, rows.defensives.room = n, nil

	-- Texte : la vie sur sa ligne jusqu'à ce qui la suit ; le nom après l'icône de classe
	local classX = textFrom
	local nameX = classOn and classX + classW + 2 or classX
	local textW = math.max(1, textEnd - textFrom)
	rows.textMode, rows.stack = db.text, stack -- (stack : palier empilé de la Barre, 1 ou 2 rangées, nil sinon)
	if db.text == "CURRENT" and textW < math.ceil(font * Z.TOTAL_DIGITS) then rows.textMode = "PERCENT" end -- (point H)
	rows.textX, rows.textW, rows.textEdge, rows.textLeft = textEnd - (W - inset), textW, textEnd, textFrom
	rows.squeezed = (textOn and textW < digits) or (defOn and defS < math.floor(s * Z.ElementScale("defensives") + 0.5)) or nil
	-- place laissée aux affaiblissements à dissiper agrandis (BigExtra) : en hauteur, et sur la ligne qu'ils raccourcissent
	local nameW = math.max(font, nameEnd - nameX)
	local spare = textW - digits
	if not high and nameOn then spare = math.min(spare, nameW - nameNeed) end
	rows.growHigh = high and hpH - 2 - GAP - hotS - debS or hpH - 2 - debS
	rows.growWide = math.max(0, spare)
	if stack then -- (empilée : la place libre au-dessus de leur rangée, et le bout de leur rangée qui reste vide)
		rows.growHigh = math.floor(blockTop - blockLow - block + under - debS)
		local used = (stack == 1 and hotsOn) and hotsWide + GAP or 0
		rows.growWide = math.max(0, R - textFrom - used - (debWide - bigs * grown) - defBlock)
	end

	homes.role = Home("LEFT", "HP", "LEFT", x0 - inset, roleY, roleW)
	homes.lowMana = Home("LEFT", "HP", "LEFT", x0 - inset, roleY, lowW)
	homes.class = Home("LEFT", "HP", "LEFT", classX - inset, nameY, classW)
	homes.name = Home("LEFT", "HP", "LEFT", nameX - inset, nameY, nameW, font + 2)
	homes.text = Home("RIGHT", "HP", "RIGHT", rows.textX, textY, textW, font + 1)
	homes.buff = Home("BOTTOMLEFT", "HP", "BOTTOMLEFT", (buffX or x0) - inset, 1, buffW)
	rows.buffW, rows.buffDir, rows.buffFit = buffW, 1, math.max(1, buffSlots)
	-- le badge du chef, centré sur le coin haut droit de l'icône de rôle, descend juste ce qu'il faut pour rester dans
	-- la case (barre de mana comprise : elle remonte la barre de vie)
	rows.leaderDY = math.min(0, math.floor(H - ((H + c.powerH) / 2 + roleY + roleW / 2) - leaderW / 2))

	-- Le centre, entre la colonne 1 (et l'icône de classe) et les rangées ; Barre empilée : au milieu du bloc du texte,
	-- jamais plus haut que lui (le nom et la vie restent écrits dessus), au-dessus des rangées
	local from = colRight > x0 and colRight + GAP or x0
	if classOn then from = math.max(from, classX + classW + GAP) end
	local tall, centerY = hpH - 2, 0
	if stack then
		tall = math.floor(blockTop - blockLow)
		-- (depuis le milieu de la case : la barre de vie commence au-dessus de la barre de mana)
		centerY = math.floor(inset + c.powerH + hpH / 2 + (blockTop + blockLow) / 2 - H / 2 + 0.5)
	end
	local alert = math.max(1, math.min(icon + 8, math.max(MIN_ICON, math.min(stop - from, tall))))
	local centerX = math.floor((from + stop) / 2 - W / 2)
	homes.big = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("big", alert))
	homes.center = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("center", alert))
	homes.marker = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("marker", math.min(icon, alert)))
	local size = math.max(MIN_ICON, math.floor(alert * Z.ElementScale("controls") + 0.5))
	size = Fit(1, size, W - 4, math.max(MIN_ICON, tall))
	rows.controls = { point = "CENTER", relative = "CELL", x = centerX, y = centerY, size = size, perLine = 1,
		lines = 1, dirX = 1, dirY = -1, flow = "TOPLEFT", width = size, height = size }
	local slots = Z.PRIVATE_SLOTS or 2
	rows.privateSize = math.max(MIN_ICON, math.min(tonumber(db.privateAuraSize) or 20,
		math.floor((stop - from + GAP) / slots - GAP), tall))
	rows.privateX, rows.privateY = centerX, centerY
	return hotSlots, debuffSlots
end

-- Fin commune de Lay et du Bandeau (Strip) : rangées hors de la case et barres fines de mes soins. hotsOut, debuffsOut :
-- les rangées sorties de la case ; hotSlots, debuffSlots : leurs places.
local function Finish(rows, W, H, outside, hotsOut, debuffsOut, hotSlots, debuffSlots)
	local db = Z.db
	-- Icônes hors de la case (décision de l'auteur, 11/12/2026) : mes soins puis les affaiblissements sur une ligne, à
	-- 5 pixels du bord droit de la case, de 16 à 24 pixels selon sa hauteur (la taille de l'éditeur s'applique
	-- ensuite) ; ceux que je dissipe un quart plus grands (« dispelBig »), jamais plus de 4 pixels au-dessus de la
	-- hauteur de la case. rows.side : la largeur ajoutée à droite de la case (Z.SideRoom), 0 sans ces rangées.
	rows.side, rows.outside = 0, outside or nil
	if outside then
		local s = math.max(FLOOR, math.min(24, H - 4))
		local x = W + 5
		local function Out(key, count)
			-- (agrandie dans l'éditeur : jamais plus de 4 pixels au-dessus de la hauteur de la case non plus)
			local size = math.max(MIN_ICON, math.min(H + 4, math.floor(s * Z.ElementScale(key) + 0.5)))
			local n = math.max(1, count)
			local width = n * (size + GAP) - GAP
			rows[key] = { point = "TOPLEFT", relative = "CELL", x = x, y = -math.floor((H - size) / 2), size = size, recess = 0,
				perLine = n, lines = 1, dirX = 1, dirY = -1, room = width, width = width, height = size, outside = true }
			return rows[key]
		end
		local hots = Out("hots", hotSlots)
		if hotsOut then x = x + hots.width + 2 * GAP end
		local row = Out("debuffs", debuffSlots)
		local grow = db.dispelBig and math.max(0, math.min(math.floor(row.size * 1.25 + 0.5), H + 4) - row.size) or 0
		if grow > 0 then
			row.extra, row.big, row.bigs = grow, row.size + grow, math.min(select(2, Z.DebuffPlaces(rows)), row.perLine)
			row.width = row.width + row.bigs * grow
		end
		if debuffsOut then x = x + row.width elseif hotsOut then x = x - 2 * GAP else x = W end
		rows.side = x - W
	end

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
		-- (hors de la case : elles restent à gauche de la rangée sortie, x = largeur + 5 compté depuis la gauche)
		if row.point == "RIGHT" then rows.bars.flow = "TOPRIGHT" end -- (Bandeau : le bloc au milieu de la rangée)
	end
	return rows
end

-- Les places d'origine (refonte des icônes, lot 3). Une zone par famille, jamais sur la ligne du nom :
-- Tuile et Carré, trois bandes. En haut, le rôle (le chef à sa droite) puis l'icône de classe depuis la gauche,
-- mes soins depuis la droite ; au milieu, le nom et la vie sous lui ; en bas, les affaiblissements depuis la
-- gauche, mes buffs puis les gros défensifs au coin droit.
-- Les icônes du bas s'accrochent à la barre de vie (12/12/2026) : jamais sur la barre de mana, tout en bas sans elle.
-- Le nom, la vie et le centre se posent au milieu de la place libre entre les rangées du haut et du bas.
-- Barre et Bandeau : le rôle et la classe au bord gauche, le nom, la vie au bout ; mes soins et les
-- affaiblissements depuis la droite, le buff en bas à gauche, les gros défensifs avant le chiffre de vie.
-- Le type à dissiper est un badge sur l'icône de l'affaiblissement (point B), jamais une icône à part.
-- Un seul centre (point C) : contrôle, affaiblissement important et icône centrale à la même place et à la même
-- taille, l'un sur l'autre (le contrôle par-dessus) ; le nom et la vie restent écrits au-dessus (point G).
-- La vie (point H) : sous le nom en Tuile et Carré, au bout de la ligne en Barre et Bandeau ; « Vie et total »
-- trop large pour sa place (ou sans deuxième ligne en Barre et Bandeau) : le pourcentage à la place.
-- trial : case essayée pour la réduction en grand raid (Z.ReadableShrink) ; Z.CellSize attend ce calcul, jamais l'inverse
-- floor : taille des icônes (FLOOR, ou plus quand tout y tient : Fitted)
-- extra : pixels de plus pour les affaiblissements que je peux dissiper (BigExtra), nil : tous à la même taille
-- Le Bandeau a sa propre disposition (Strip).
local function Lay(W, H, trial, floor, extra)
	local db, theme = Z.db, Z:Theme()
	local shape = Z:Shape()
	local rules = shape.auras or Z.shapes.TILE.auras
	local inset = Z.UI.Inset(theme.borderSize, db.corners == "ROUND")
	local icon = math.max(10, math.floor(H * 0.30 + 0.5)) -- comme Z.IconSize, à la hauteur de cette case
	local sizes = { iconSize = icon }
	local function Shift(point) -- (« RIGHT » : une rangée au milieu du bord, à côté des deux coins de droite)
		if point == "RIGHT" then return math.max(Z.CornerShift(sizes, "TOPRIGHT"), Z.CornerShift(sizes, "BOTTOMRIGHT")) end
		return Z.CornerShift(sizes, point)
	end
	local font = db.fontSize + (theme.fontBonus or 0)
	local nameL, textL = math.ceil(font * Z.LETTERS), math.ceil((font - 1) * Z.LETTERS)
	local textOn = db.text ~= "NONE"
	local want = floor
	local inline = rules.inline
	local canWrap = rules.wrap and not inline and Z.CanWrapAuras()
	local roleOn, buffOn = db.showRole and true or false, db.missingBuffs and true or false
	local leaderOn = db.showLeader and true or false
	local classOn = db.showClassIcon and true or false
	-- (les barres fines prennent la zone des icônes de mes soins : point F, rows.bars plus bas)
	local hotsOn = db.showHots and true or false
	local debuffsOn = db.showDebuffs and true or false
	local defOn = db.showDefensives and true or false
	-- Icônes hors de la case (réglage « iconsOutside », Barre et Bandeau) : la case se calcule comme sans mes soins ni
	-- les affaiblissements, toutes leurs places gardées ; leurs rangées se posent à sa droite (plus bas, Outside)
	local outside = Z.IconsOutside()
	local hotsOut, debuffsOut = outside and hotsOn, outside and debuffsOn
	if outside then hotsOn, debuffsOn = false, false end
	local powerH = db.manaBars ~= "OFF" and Z.PowerHeight(trial and H) + 1 or 0
	local hpH = H - 2 * inset - powerH -- la barre de vie la plus basse : celle d'une case avec sa barre de mana
	local foot = inset + powerH + 1 -- bas des icônes du bas (Tuile, Carré), un pixel au-dessus de la barre de mana
	local function Size(key, base) return Z.ElementSize(key, base, trial and W, trial and H) end
	local rows = { homes = {}, lifeH = hpH, retreat = {} }
	local homes = rows.homes
	if inline == "LINE" or inline == "STACK" then
		local hotSlots, debuffSlots = Strip(W, H, rows, { inset = inset, hpH = hpH, powerH = powerH, font = font,
			Shift = Shift, Size = Size, icon = icon, nameL = nameL, textL = textL, want = want, extra = extra or 0,
			roleOn = roleOn, leaderOn = leaderOn, buffOn = buffOn, defOn = defOn, classOn = classOn,
			hotsOn = hotsOn, debuffsOn = debuffsOn, stack = inline == "STACK" })
		return Finish(rows, W, H, outside, hotsOut, debuffsOut, hotSlots, debuffSlots)
	end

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
	local tall = hpH - 2 >= nameL + textL + 1
	local edgesTwo = inline == "EDGES" and (not textOn or tall)
	-- Tuile : le nom et la vie sur la même ligne (« Vie et total », trop large, garde sa ligne sous le nom)
	local oneLine = not inline and rules.oneLine and textOn and textMode ~= "CURRENT"
	rows.oneLine = oneLine
	-- Tuile trop basse pour ses deux bandes d'icônes de FLOOR (formes étroites, lot D) : les paliers de la Barre
	-- (nom et vie en haut, une ou deux rangées en bas ; plus basse, ceux du Bandeau)
	if rules.low == "STACK" and TileLow(H, inset, powerH, nameL, textL, oneLine, textOn) then
		rows.oneLine = nil
		local hotSlots, debuffSlots = Strip(W, H, rows, { inset = inset, hpH = hpH, powerH = powerH, font = font,
			Shift = Shift, Size = Size, icon = icon, nameL = nameL, textL = textL, want = want, extra = extra or 0,
			roleOn = roleOn, leaderOn = leaderOn, buffOn = buffOn, defOn = defOn, classOn = classOn,
			hotsOn = hotsOn, debuffsOn = debuffsOn, stack = true })
		return Finish(rows, W, H, outside, hotsOut, debuffsOut, hotSlots, debuffSlots)
	end

	-- Bandes (Tuile, Carré) : en haut et en bas, autour du milieu (lettres du nom et de la vie), un pixel d'écart de
	-- chaque côté du milieu. La même hauteur ; si mes soins passent à la ligne (Carré), celle du haut prend d'abord
	-- la place de deux lignes.
	local bands, corner, need
	local nameY, textY = 0, 0
	if not inline then
		need = oneLine and nameL or nameL + (textOn and textL + 1 or 0)
		local total = H - 2 - foot - need - 2
		if textOn and not oneLine and total == 2 * want - 1 then total = total + 1 end -- (un pixel d'écart cédé plutôt que des icônes plus petites)
		local top = math.floor(total / 2)
		local bottom = top
		if canWrap then
			top = math.max(top, math.min(2 * want + GAP, total - want))
			bottom = total - top
		end
		bands = { hots = math.max(MIN_ICON, top), debuffs = math.max(MIN_ICON, bottom) }
		-- la vie sous le nom : le bloc des deux lignes est centré dans le milieu
		if textOn and not oneLine then nameY, textY = math.ceil((textL + 1) / 2), -math.ceil((nameL + 1) / 2) end
		corner = math.min(bands.hots, math.max(MIN_ICON, math.floor(W * 0.2))) -- rôle, chef, classe : les soins gardent leur place
	end
	local function Cap(base, cap) return math.max(1, cap and math.min(base, cap) or base) end

	-- Icônes seules : leur taille d'origine, jamais plus haute que leur bande (Tuile, Carré), puis la taille
	-- choisie dans l'éditeur (Z.ElementSize)
	local roleBase = Cap(icon - 2, corner)
	if inline and buffOn then roleBase = math.max(MIN_ICON, math.min(roleBase, hpH - 2 - MIN_ICON)) end -- la place du buff sous lui
	local roleW = Size("role", roleBase)
	local badge = shape.badge
	local leaderCap = corner
	if badge then leaderCap = inline and buffOn and math.max(MIN_ICON, hpH - 1 - MIN_ICON) or nil end -- (le buff sous lui)
	local leaderW = Size("leader", Cap(Z.BadgeSize(icon), leaderCap))
	local buffW = Size("buff", Cap(bands and math.max(icon, FLOOR) or icon, bands and math.min(bands.debuffs, want) or math.max(MIN_ICON, hpH - 2 - roleW))) -- pas plus grand qu'une rangée
	local classW = Size("class", Cap(icon - 2, corner))
	local lowW = Size("lowMana", roleBase) -- à la place de l'icône de rôle, à sa taille
	rows.leaderW = leaderW

	-- Barre et Bandeau : l'icône de rôle remonte juste ce qu'il faut pour passer au-dessus du buff (bord gauche)
	local roleY = 0
	if inline and buffOn then
		roleY = math.max(0, math.ceil(2 + buffW + roleW / 2 - hpH / 2))
		roleY = math.min(roleY, math.max(0, math.floor((H - powerH) / 2 - inset - roleW / 2))) -- dans la barre de vie
	end
	-- Barre sur deux lignes : le rôle en haut, sur la ligne du nom
	if inline == "EDGES" and tall then roleY = math.max(roleY, math.floor(hpH / 2 - 2 - roleW / 2)) end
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
	local function RowLeft(row) return W - 2 - Shift(row.point) - row.recess - row.width end

	-- Tuile, Carré : le coin bas droit, gros défensifs au bord puis mes buffs à leur gauche. Leur place est
	-- réservée à la plus grande taille que les icônes peuvent prendre ici (elles ne font que rapetisser ensuite).
	local n = Z.DefensiveCount()
	local bottomRight = W - 2 - Shift("BOTTOMRIGHT")
	local function DefWidth(s) return (not inline and defOn) and n * (s + GAP) or 0 end
	local first = inline and want or math.min(want, bands.debuffs)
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
	local size, maxH = want, nil
	local maxAlone
	if inline then
		local both = hotsOn and debuffsOn
		local room = (inline == "EDGES" and not edgesTwo) and math.floor((hpH - textL - 2) / 2)
			or (both and math.floor((hpH - 1) / 2) or hpH)
		size = math.max(MIN_ICON, math.min(want, room))
		maxH = math.max(MIN_ICON, math.floor((hpH - 1) / 2))
		maxAlone = math.max(MIN_ICON, hpH)
	else
		size = math.min(want, bands.hots, bands.debuffs)
	end
	local largest = Z.limits.placement.size[2] / 100
	-- probe : seulement la taille d'origine que la rangée permet ; agrandie dans l'éditeur, elle ne fait pas rapetisser
	-- les autres, réduite, elle ne compte que la place qu'elle prend
	local function Row(key, point, spec, count, alone, probe)
		local scale = Z.ElementScale(key)
		if probe then scale = math.min(1, scale) end
		local wanted = math.max(MIN_ICON, math.floor(size * scale + 0.5))
		local room, obstacle = Line(spec, point)
		local s, perLine, lines, blocker
		if inline then
			local high = (alone and maxAlone) or maxH
			s, perLine, lines = Fit(count, wanted, room, high)
			if probe then return s >= wanted and size or math.min(size, math.floor(s / scale + 0.5)) end
			-- Ce qui l'empêcherait de grandir encore (message de l'éditeur), vu à la plus grande taille permise : un
			-- obstacle qui raccourcit sa ligne, l'autre rangée qui partage la hauteur, sinon la case
			local most = Fit(count, high, room, high)
			if obstacle and most < high then blocker = obstacle
			elseif not alone and most >= high then blocker = key == "hots" and "DEBUFFS" or "HOTS" end
		else
			-- Plus grande que sa taille d'origine (éditeur), elle peut sortir de sa bande, jamais de la case
			local cap = math.min(H - 2 - foot, math.max(bands[key], math.floor(bands[key] * scale)))
			s, perLine, lines = FitBand(count, wanted, room, cap, canWrap)
			if probe then return s >= wanted and size or math.min(size, math.floor(s / scale + 0.5)) end
			local high = math.min(H - 2 - foot, math.floor(bands[key] * largest))
			if obstacle and FitBand(count, high, room, high, canWrap) < high then blocker = obstacle end
		end
		local sign = SIGN[point]
		local x, y = sign[1] * (2 + Shift(point)), sign[2] * 2
		local onLife = inline or key == "debuffs" -- au bord de la barre de vie
		if onLife then x, y = sign[1] * (2 + Shift(point) - inset), inline and 0 or 1 end
		rows[key] = { point = point, relative = onLife and "HP" or "CELL", x = x, y = y, size = s, recess = 0,
			perLine = perLine, lines = lines, dirX = sign[1], dirY = sign[2], blocker = blocker, room = room,
			width = perLine * (s + GAP) - GAP, height = lines * (s + GAP) - GAP }
	end
	-- Point D : une seule taille pour les petites icônes de la case (mes soins, affaiblissements, buff, gros
	-- défensifs), celle de la rangée montrée qui doit rapetisser le plus. La taille choisie dans l'éditeur
	-- s'applique ensuite à chacune.
	-- Point E, petite case (Tuile, Carré) : une rangée plus petite que sa taille d'origine retire, dans un ordre
	-- fixe, ce qui la gêne : en haut les soins des autres puis l'icône de classe, en bas le 2e affaiblissement que
	-- je ne dissipe pas puis mes buffs à reposer (un seul, le premier de ma liste). Jamais mes soins ni ce qui est à
	-- dissiper. Chaque retrait n'a lieu que si sa rangée manque encore de place.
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
	local floorSize = math.min(floor, size)
	-- (une rangée réduite dans l'éditeur de placement en garde davantage : le choix du joueur passe avant)
	local function Capacity(key, spec, point, alone)
		local room = Line(spec, point)
		local least = math.max(MIN_ICON, math.floor(floorSize * Z.ElementScale(key) + 0.5))
		local perLine = math.max(1, math.floor((room + GAP) / (least + GAP)))
		local high = inline and ((alone and maxAlone) or maxH) or bands[key]
		local lines = (canWrap and 2 * least + GAP <= high) and 2 or 1
		return perLine * lines
	end
	local capped = db.smallRetreat
	local function CapHots(cap) -- mes soins dans « cap » places : ceux des autres partent d'abord, puis les miens en trop
		if Z.HotSlots(rows) <= cap then return end
		local lock = Z.ShowsLockouts() and Z.LOCKOUT_COUNT or 0
		rows.otherCap = math.max(0, cap - Z.HotCount() - lock)
		rows.hotCap = math.max(1, cap - lock - Z.OtherHotCount(rows))
		-- (Tuile étroite, lot D : comme en Barre, la place de l'affaiblissement bloquant part après mes soins en trop)
		if lock > 0 and Z.HotSlots(rows) > cap then rows.retreat.lockout = true end
	end
	if hotsOn and capped then
		CapHots(Capacity("hots", rules.hotLine, rules.hots, inline and not debuffsOn))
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
	-- Ceux que je peux dissiper, plus grands (réglage « dispelBig ») : la rangée s'allonge et monte d'autant, les autres
	-- icônes gardent leur taille. row.big : leur taille, row.bigs : leurs places sur la première ligne.
	local grown = debuffsOn and extra or 0
	if grown > 0 then
		local row = rows.debuffs
		local dispel, step = select(2, Z.DebuffPlaces(rows)), row.size + GAP
		-- Carré : la ligne pleine, la dernière icône passe au-dessus, au bord de la case, à côté de la vie (seulement
		-- quand toutes les places sont prises) ; row.over : ces icônes
		if canWrap and row.lines == 1 then
			local per = row.perLine
			while per > 1 and per * step - GAP + math.min(dispel, per) * grown > row.room do per = per - 1 end
			if per < row.perLine then
				row.over, row.overSize = debuffSlots - per, dispel > per and row.size + grown or row.size
				row.perLine, row.width = per, per * step - GAP
			end
		end
		row.extra, row.big, row.bigs = grown, row.size + grown, math.min(dispel, row.perLine)
		row.width, row.height = row.width + row.bigs * grown, row.height + grown
	end
	-- le buff à la même taille (jamais plus grand : il borne déjà la rangée des affaiblissements)
	buffW = math.min(buffW, Size("buff", size))
	-- Barre, Bandeau : agrandis dans l'éditeur, mes buffs s'arrêtent à la hauteur libre sous l'icône de rôle
	if inline and roleOn and Z.ElementScale("buff") > 1 then
		buffW = math.max(math.min(buffW, size, Cap(icon, math.max(MIN_ICON, hpH - 2 - roleW))), math.min(buffW, math.floor(hpH / 2 + roleY - roleW / 2 + inset)))
	end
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
		local s = math.min(defWanted, H - 2 - foot)
		rows.defensives = { point = "BOTTOMRIGHT", relative = "HP", x = -(2 + Shift("BOTTOMRIGHT") - inset), y = 1, size = s,
			perLine = n, lines = 1, dirX = -1, dirY = 1, width = n * (s + GAP) - GAP, height = s }
		-- mes buffs collés aux défensifs (à leur taille réelle), vers la gauche quand il y en a plusieurs
		local right = bottomRight - DefWidth(s)
		buff = { right - buffW, right }
	end
	-- Barre, Bandeau : mes buffs agrandis dans l'éditeur descendent de ce qu'il faut pour ne pas toucher l'icône de
	-- rôle, jamais plus bas que la case (sans barre de mana, la barre de vie commence à « inset »)
	local buffY = 1
	if inline and roleOn and Z.ElementScale("buff") > 1 then
		local over = math.ceil(1 + buffW - (hpH / 2 + roleY - roleW / 2))
		buffY = math.max(-inset, 1 - math.max(0, over))
	end
	homes.buff = Home("BOTTOMLEFT", "HP", "BOTTOMLEFT", buff[1] - inset, buffY, buffW)
	rows.buffDir = inline and 1 or -1

	-- le centre : sa hauteur (alertCap), la place libre entre les rangées (midCap), son recul depuis le milieu de la case
	local alertCap, midCap, centerX, centerY = MIN_ICON, nil, 0, 0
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
			if on and count > 0 then return RowLeft(rows[key]) end
		end
		local hotsLeft, debuffsLeft = Left("hots", hotsOn, hotSlots), Left("debuffs", debuffsOn, debuffSlots)
		-- Barre trop étroite pour une lettre du nom et le gros défensif avant les rangées : l'icône de classe part
		if classOn and edgesTwo and tall and db.smallRetreat then
			local room = math.min(hotsLeft or W - 2, debuffsLeft or W - 2) - GAP - (inset + nameAfter)
			if room < font + (defOn and rows.hots.size + 2 * GAP or 0) then
				classOn, rows.retreat.class = false, true
				nameAfter = nameAfter - classW - 2
			end
		end
		-- « Vie et total » (« 2635 / 3875 ») sur deux lignes (la barre de vie est assez haute, sinon le pourcentage :
		-- point H), le nom en haut jusqu'à la rangée de mes soins, la vie en bas jusqu'à celle des affaiblissements
		-- (toujours à droite, comme sur une ligne)
		local nameY, textY = 0, 0
		-- (Barre : la même place sans texte de vie, le nom ne bouge pas)
		if (textOn and textMode == "CURRENT") or (edgesTwo and tall) then
			local top, bottom = hotsLeft or W - 2, debuffsLeft or W - 2
			-- une rangée plus haute qu'une demi-barre de vie (seule, agrandie dans l'éditeur) arrête les deux lignes
			if hotsLeft and rows.hots.height * 2 > hpH then bottom = math.min(bottom, hotsLeft) end
			if debuffsLeft and rows.debuffs.height * 2 > hpH then top = math.min(top, debuffsLeft) end
			nameY, textY = math.ceil((textL + 1) / 2), -math.ceil((nameL + 1) / 2)
			-- Barre : le nom à la hauteur de mes soins, la vie à celle des affaiblissements, quand la case est assez haute
			if edgesTwo then
				nameY = math.max(nameY, math.floor(hpH / 2 - 4 - font / 2))
				textY = math.min(textY, -math.floor(hpH / 2 - 4 - (font - 1) / 2))
			end
			nameW = math.max(font, top - GAP - (inset + nameAfter))
			-- (Barre : la vie part après le buff, l'icône de classe est sur la ligne du nom)
			local textFrom = edgesTwo and textAfter or classX
			local textRight = math.max(inset + textFrom + 1, bottom - 4)
			textX, textW = textRight - (W - inset), textRight - (inset + textFrom)
			rows.textLeft = inset + textFrom -- les petits chiffres raccourcissent la vie sans la pousser sous le buff
			rows.twoLines = math.min(top, bottom) -- les gros défensifs se posent avant les rangées
		end
		-- Barre trop basse pour deux lignes : le nom seul s'arrête avant les rangées
		if edgesTwo and not tall then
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
		-- Milieu de la place libre entre les rangées du haut et du bas, depuis le milieu de la barre de vie : le même
		-- avec et sans barre de mana
		-- (la mana basse, à la taille du rôle, ne compte qu'agrandie dans l'éditeur)
		local lowOn = (tonumber(db.lowManaHealers) or 0) > 0 and Z.ElementScale("lowMana") > 1
		local top = 2 - inset + math.max(lowOn and lowW or 0, hotsOn and rows.hots.height or 0, roleOn and roleW or 0, leaderOn and not badge and leaderW or 0)
		local bottom = 1 + math.max(debuffsOn and rows.debuffs.height or 0, buffOn and buffW or 0,
			defOn and rows.defensives.height or 0)
		local midY = math.floor((bottom - top) / 2 + 0.5)
		-- le centre recule devant les affaiblissements agrandis s'il garde 16 pixels ; sinon il reste à sa hauteur et les
		-- évite de côté (Aside, plus bas)
		local plainLow = 1 + math.max(debuffsOn and rows.debuffs.height - grown or 0, buffOn and buffW or 0,
			defOn and rows.defensives.height or 0)
		if hpH - top - bottom - 2 >= FLOOR then plainLow = bottom end
		local centerBase = math.floor((plainLow - top) / 2 + 0.5)
		rows.free = hpH - top - bottom - need
		-- Un élément agrandi dans l'éditeur ne laisse plus la place du nom : il reste à l'écart du bord d'en face, et
		-- l'éditeur signale l'élément agrandi. rows.lack : la réduction en grand raid n'en crée jamais (Z.ReadableShrink).
		local lack, nameMid = -rows.free, midY
		if lack > 0 then
			local function Bigger(key, on) return on and Z.ElementScale(key) > 1 end
			local up = Bigger("debuffs", debuffsOn) or Bigger("defensives", defOn) or Bigger("buff", buffOn) or false
			local down = Bigger("hots", hotsOn) or Bigger("role", roleOn) or lowOn or Bigger("leader", leaderOn and not badge) or false
			if up ~= down then midY = midY + (up and -1 or 1) * math.ceil(lack / 2) end
		end
		-- l'icône passée au-dessus (Carré) : sous le nom, et à gauche du chiffre de vie
		local over = grown > 0 and rows.debuffs.over
		if over then
			-- (le nom et la vie montent de ce qu'il faut, dans la place libre sous mes soins)
			local up = math.ceil(1 + rows.debuffs.height + GAP + rows.debuffs.overSize - (hpH / 2 + nameMid + nameY - nameL / 2))
			if up > 0 then midY, nameMid = midY + up, nameMid + up end
			rows.tight = hpH / 2 + nameMid + nameY + nameL / 2 > hpH - top
				or 2 + Shift("BOTTOMLEFT") + over * (rows.debuffs.overSize + GAP) > (W - digits) / 2
		end
		-- ce que le nom (et la vie sous lui) couvre vraiment en haut et en bas, arrondis compris
		local low = (textOn and not oneLine) and textY - textL / 2 or -nameL / 2
		rows.lack = math.max(0, nameMid + nameY + nameL / 2 - (hpH / 2 - top)) + math.max(0, bottom - hpH / 2 - nameMid - low)
		rows.lowTop = foot + (debuffsOn and rows.debuffs.height or 0) -- haut des affaiblissements (boisson, Auras.lua)
		if oneLine then
			homes.name = Home("LEFT", "HP", "LEFT", 4 - inset, midY, math.max(font, W - 8 - digits - 4), font + 2)
			homes.text = Home("RIGHT", "HP", "RIGHT", inset - 4, midY, digits, font + 1)
		else
			homes.name = Home("CENTER", "HP", "CENTER", 0, midY + nameY, W - 8, font + 2)
			homes.text = Home("CENTER", "HP", "CENTER", 0, midY + textY, W - 8, font + 1)
		end
		-- (le centre garde sa place avec et sans mana : celle de la case qui a sa barre de mana)
		centerY = math.floor(inset + powerH + hpH / 2 + centerBase - H / 2)
		midCap = math.max(MIN_ICON, hpH - top - plainLow - 2)
		-- Tuile (décision de l'auteur, 12/12/2026) : les alertes du centre gardent 16 pixels, quitte à mordre sur les
		-- rangées. Le marqueur de raid et les auras privées restent dans la place libre.
		alertCap = rules.oneLine and math.max(midCap, math.min(FLOOR, hpH - 2)) or midCap
		rows.alertOver = alertCap > midCap
	end

	-- Point C, un seul centre : contrôle, affaiblissement important et icône centrale à la même place et à la même
	-- taille, jamais plus hauts que le milieu (Tuile, Carré). Barre et Bandeau : ils reculent avant les rangées, sur la
	-- place du nom et de la vie, sans aller sur le buff, le rôle ni la classe (à côté de lui, ou plus bas s'il y a plus de place).
	local alert = Cap(icon + 8, alertCap)
	local stop = W - 2 -- Barre, Bandeau : bord gauche des rangées montrées
	if inline then
		if hotsOn then stop = math.min(stop, RowLeft(rows.hots) - GAP) end
		if debuffsOn then stop = math.min(stop, RowLeft(rows.debuffs) - GAP) end
		local free = stop - (buffOn and buff[2] + GAP or inset)
		-- (le milieu de la barre de vie sans la mana : là où le rôle et la classe descendent le plus)
		if roleOn or leaderOn or classOn then
			local low = classOn and homes.class.y - classW / 2 or roleY - roleW / 2
			if roleOn or leaderOn then low = math.min(low, roleY - roleW / 2) end
			local side = classOn and inset + homes.class.x + classW or role[2]
			free = math.min(free, math.max(2 * math.floor(low), math.floor(stop - side - GAP)))
		end
		alert = Cap(icon + 8, math.max(MIN_ICON, math.min(free, 2 * math.floor(H / 2 - inset - powerH))))
		centerX = math.min(0, math.floor(stop - alert / 2 - W / 2))
	end
	-- Tuile, Carré : un élément du centre (w × h) qui toucherait les affaiblissements agrandis glisse juste à leur droite
	local function Aside(w, h)
		local row = rows.debuffs
		if grown == 0 or H / 2 + centerY - h / 2 >= foot + row.height then return 0 end
		local places = math.max(1, math.min(row.perLine, (Z.DebuffPlaces(rows)) + row.bigs)) -- (ma liste passe avant eux)
		local edge = 2 + Shift("BOTTOMLEFT") + places * (row.size + GAP) + row.bigs * grown
		local wanted, most = math.ceil(edge - (W - w) / 2), math.floor((W - w) / 2) - 2
		return math.max(0, math.min(wanted, most)), wanted > math.max(0, most) -- (vrai : pas assez de place à droite)
	end
	if not inline then centerX, rows.clash = Aside(alert, alert) end
	homes.big = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("big", alert))
	homes.center = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("center", alert))
	local s = math.max(MIN_ICON, math.floor(alert * Z.ElementScale("controls") + 0.5))
	s = Fit(1, s, W - 4, inline and math.max(MIN_ICON, hpH - 2) or H - 4)
	rows.controls = { point = "CENTER", relative = "CELL", x = centerX, y = centerY, size = s, perLine = 1,
		lines = 1, dirX = 1, dirY = -1, flow = "TOPLEFT", width = s, height = s }

	if inline then
		local x, defLine = rows.textX - digits - GAP, math.floor(W * 0.5)
		-- sur deux lignes : juste avant les rangées, sur la ligne du nom (plus bas)
		if rows.twoLines then x = math.min(-2, rows.twoLines - GAP - (W - inset)) end
		if rows.rowsLeft then x = math.min(-2, rows.rowsLeft - GAP - (W - inset)) end
		local right = W - inset + x -- bord droit des défensifs, dans la case
		if buffOn then defLine = math.min(defLine, right - buff[2] - GAP) end
		-- (le nom garde au moins sa largeur la plus petite avant eux : point F)
		-- nom masqué : sa place est à eux
		if defOn then defLine = math.min(defLine, right - (inset + homes.name.x + (db.showName and font or 0)) - GAP) end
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
		s = Fit(n, defWanted, math.max(MIN_ICON, defLine), math.max(MIN_ICON, math.floor(high)))
		rows.squeezed = rows.squeezed or (defOn and defLine < math.min(defWanted, size)) -- plus assez de largeur pour lui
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
	homes.marker = Home("CENTER", "CELL", "CENTER", centerX, centerY, Size("marker", math.min(icon, alert, midCap or alert)))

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
	-- entre ce qui le borde (Barre, Bandeau : le début du nom ou mes buffs à gauche, les rangées à droite). Le nom, la vie, les alertes et les gros défensifs peuvent être dessous.
	local slots = Z.PRIVATE_SLOTS or 2
	local private = math.max(MIN_ICON, math.min(tonumber(db.privateAuraSize) or 20, inline and hpH or midCap))
	-- Barre, Bandeau (08/12/2026) : les rangées prennent chacune une demi-barre de vie ; les auras privées se posent
	-- au milieu de la place du nom et de la vie, avant les rangées, sur toute la hauteur de la barre de vie (le nom
	-- et la vie restent écrits dessous). rows.privateX : leur recul depuis le centre de la case (place « Centre »).
	rows.privateX, rows.privateY = 0, centerY
	if inline then
		local left = math.max(inset + homes.name.x, buffOn and buff[2] + GAP or 0)
		local fit = math.floor((stop - left + GAP) / slots - GAP)
		private = math.max(MIN_ICON, math.min(private, fit, hpH - 2))
		rows.privateX = math.floor((left + stop) / 2 - W / 2)
	else
		private = math.max(MIN_ICON, math.min(private, math.floor((W - 4 + GAP) / slots - GAP)))
		local x, tight = Aside(slots * (private + GAP) - GAP, private)
		if tight then -- moins hautes plutôt que sur eux
			private, x = math.max(MIN_ICON, math.min(private, math.floor(H + 2 * (centerY - foot - rows.debuffs.height)))), 0
		end
		rows.privateX = x
		-- (Carré : jamais sur l'icône passée au-dessus, Build réduit alors les affaiblissements agrandis)
		local over = rows.debuffs.over
		if over and W / 2 + x - (slots * (private + GAP) - GAP) / 2 < 2 + Shift("BOTTOMLEFT") + over * (rows.debuffs.overSize + GAP)
			and H / 2 + centerY - private / 2 < foot + rows.debuffs.height + GAP + rows.debuffs.overSize then rows.tight = true end
	end
	rows.privateSize = private

	return Finish(rows, W, H, outside, hotsOut, debuffsOut, hotSlots, debuffSlots)
end

-- Formes étroites, lot A (décision de l'auteur, 14/12/2026)
-- Règle 1 : icônes à FLOOR (16 pixels), jamais moins ; seule la réduction choisie dans l'éditeur les rapetisse. Elles
-- grandissent jusqu'à la taille de la forme (part de la hauteur de la case, BIGGEST au plus) seulement si toutes les
-- icônes réglées et le nom y tiennent encore.
-- Règle 2 : le nom garde la place de 8 lettres (Z.NameLeast). Ce qui manque de place part dans un ordre fixe (Lay) :
-- soins des autres, 2e affaiblissement que je ne dissipe pas, mes soins en trop, affaiblissements (ceux à dissiper en
-- dernier). Bandeau : ses places se comptent depuis ce que le texte demande (Strip).
-- Largeur moyenne d'une minuscule, en tailles de police : 0,50 en Friz Quadrata (police du jeu, thèmes Épuré, Verre,
-- Classique, Héroïque), 0,40 en Arial Narrow (Néon), lue dans les fichiers de police. La plus large compte.
local NAME_LETTER, NAME_LETTERS, BIGGEST, TINY = 0.5, 8, 24, 7
-- Largeur gardée au nom, en pixels, à la taille de police font (absente : celle des cases)
function Z.NameLeast(font)
	font = font or Z.db.fontSize + (Z:Theme().fontBonus or 0)
	return math.ceil(NAME_LETTERS * NAME_LETTER * font)
end
local function Fitted(W, H, trial)
	local db, rules = Z.db, Z:Shape().auras or Z.shapes.TILE.auras
	local rows, with = Lay(W, H, trial, FLOOR), { FLOOR }
	-- toutes les icônes réglées à la taille voulue, et le nom (ou, Tuile et Carré, le nom et la vie) à sa place
	local function Whole(r, size)
		if r.hotCap or r.otherCap or r.debuffCap or next(r.retreat) then return false end
		if db.showHots and r.hots.size < size or db.showDebuffs and r.debuffs.size < size then return false end
		if (r.free or 0) < 0 or r.squeezed then return false end
		return not db.showName or r.homes.name.w >= Z.NameLeast()
	end
	local big = math.min(BIGGEST, math.floor(H * rules.size + 0.5))
	if big > FLOOR and Whole(rows, FLOOR) then
		local grown = Lay(W, H, trial, big)
		if Whole(grown, big) then return grown, { big } end
	end
	-- Carré dont même une icône de 16 ne tient pas dans une rangée (sorts dans les coins du bas) : la plus grande taille,
	-- de 15 à TINY, où chaque rangée garde une icône, plutôt que 5 pixels (en attendant un minimum qui compte les coins)
	if rules.wrap and (db.showHots and rows.hots.size < FLOOR or db.showDebuffs and rows.debuffs.size < FLOOR) then
		for floor = FLOOR - 1, TINY, -1 do
			local tried = Lay(W, H, trial, floor)
			if not (db.showHots and tried.hots.size < floor or db.showDebuffs and tried.debuffs.size < floor) then
				return tried, { floor }
			end
		end
	end
	return rows, with
end

-- Affaiblissements que je peux dissiper un quart plus grands (réglage « dispelBig », décision de l'auteur, 11 et
-- 12/12/2026) : les pixels de plus qui tiennent dans la case rows, sans couvrir la rangée de mes soins, le nom, la
-- vie ni mes buffs, et sans retirer d'icône. Tous ceux que je dissipe, pas seulement le premier : en combat, le jeu
-- garde son bouton à chaque affaiblissement, un deuxième passé en tête serait resté petit.
local function BigExtra(rows)
	local db, rules, row = Z.db, Z:Shape().auras or Z.shapes.TILE.auras, rows.debuffs
	if not (db.dispelBig and db.showDebuffs) or rows.outside then return 0 end -- (hors de la case : Lay les agrandit)
	local count = math.max(1, math.min(select(2, Z.DebuffPlaces(rows)), row.perLine))
	local high, wide
	if rows.strip then
		high = math.floor((rows.lifeH - 1) / 2) - row.size
		local name = db.showName and rows.homes.name.w - Z.NameLeast() or math.huge
		if rows.growWide then -- Bandeau : ce que Strip a mesuré (le texte recule devant eux)
			high, wide = rows.growHigh, rows.growWide
		else -- Barre : la vie recule devant eux ; le nom, seulement s'ils dépassent mes soins
			if db.showHots then name = name + math.max(0, rows.hots.width - row.width) end
			wide = math.min(name, rows.homes.text.w - (db.text ~= "NONE" and math.ceil((db.fontSize + (Z:Theme().fontBonus or 0)) * Z.Digits(rows)) or 0))
		end
		-- les petits chiffres (bouclier, soins en route) qui tenaient à côté de la vie gardent leur place
		local text, pad = rows.homes.text, select(3, Z.SmallTexts(rows))
		if pad > 0 then wide = math.min(wide, rows.textEdge - (rows.textLeft or 0) - Z.TextLeast(text.w, text.h) - pad) end
	else
		high = rows.free
		-- (Carré sur une ligne : Lay passe à la ligne ; déjà sur deux lignes, la place qui reste avant le buff)
		wide = (rules.wrap and Z.CanWrapAuras() and row.lines == 1) and math.huge or row.room - row.width
	end
	return math.max(0, math.min(math.floor(row.size * 1.25 + 0.5) - row.size, high, wide == math.huge and high or math.floor(wide / count)))
end

local function Build(W, H, trial)
	local rows, with = Fitted(W, H, trial)
	local extra = not trial and BigExtra(rows) or 0 -- (la réduction en grand raid se décide sans eux)
	while extra > 0 do
		local grown = Lay(W, H, trial, with[1], extra)
		if not (grown.clash or grown.tight) and (grown.lack or 0) <= (rows.lack or 0) then return grown end
		extra = extra - 1 -- (petite case : l'alerte du centre, le nom et la vie passent avant eux)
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
	if width and height then return Build(width, height) end -- (taille donnée : pas de calcul de la case)
	local W, H = Z.CellSize()
	return Build(width or W, height or H)
end

-- Largeur ajoutée à droite d'une case par les icônes hors de la case (0 sans elles) : les colonnes, les familiers et
-- le fond de groupe s'écartent d'autant (Frames.lua, Preview.lua, miniatures des options). width, height : une autre
-- case que celle des joueurs (familier).
-- Pendant une mise en page (Z.SideRoomPass, Frames.lua) : un seul calcul par taille de case, au lieu d'un par
-- familier, colonne et cadre.
local sidePass
-- Fait fn() avec ce calcul gardé, oublié ensuite même si fn échoue. Rend false si un passage est déjà en cours
-- (l'appelant continue alors lui-même), true une fois fn faite.
function Z.SideRoomPass(fn)
	if sidePass then return false end
	sidePass = {}
	local ok, err = pcall(fn)
	sidePass = nil
	if not ok then error(err, 0) end
	return true
end
function Z.SideRoom(width, height)
	if not Z.IconsOutside() then return 0 end
	local key = sidePass and (tostring(width) .. ":" .. tostring(height))
	if key and sidePass[key] then return sidePass[key] end
	local side = Z.AuraRows(width, height).side or 0
	if key then sidePass[key] = side end
	return side
end

Z.READABLE = FLOOR -- en dessous, une icône se lit mal

-- « Lisible sur mon écran » (réglage screenPx, éteint au départ) : pixels de l'écran pour un pixel des cases.
-- Règle du jeu (GetPhysicalScreenSize et UIParent:GetEffectiveScale) : 768 pixels de
-- l'interface à l'échelle 1 couvrent toute la hauteur de l'écran ; les cases ont en plus l'échelle générale de
-- Lyorune (Frames.lua, SetScale). Éteint : 1, les 16 pixels se comptent dans la case, comme avant.
function Z.ScreenRatio()
	local db = Z.db
	if not db.screenPx or not GetPhysicalScreenSize or not UIParent then return 1 end
	local _, high = GetPhysicalScreenSize()
	if not high or high <= 0 then return 1 end
	return high / 768 * UIParent:GetEffectiveScale() * db.scale / 100
end
-- Une taille de la case (pixels de l'interface) dite comme le joueur la lit : en pixels de l'écran avec screenPx.
-- Arrondie vers le bas, avec la même tolérance que Z.ReadableFloor : 16 ou plus exactement quand la taille atteint
-- Z.ReadableFloor (15,6 pixels ne passent pas pour 16).
function Z.ShownPx(px)
	return math.floor(px * Z.ScreenRatio() + 0.001)
end
-- Plus petite icône lisible, en pixels de la case : 16, ou ce qui fait 16 pixels à l'écran avec screenPx
function Z.ReadableFloor()
	return math.max(MIN_ICON, math.ceil(FLOOR / Z.ScreenRatio() - 0.001))
end

-- Lecture d'une case de width × height (forme du moment, sans réduction) : taille des icônes qui comptent, comme le
-- joueur la lit (Z.ShownPx), mes soins et les affaiblissements gardés, et vrai si tous ceux réglés y sont. Soins en
-- barres fines : seuls les affaiblissements comptent (comme Z.ReadableShrink). nil : aucune rangée d'icônes.
function Z.IconRead(width, height)
	local db = Z.db
	local rows = Z.AuraRows(width, height)
	local hotsOn, debuffsOn = db.showHots and db.hotStyle ~= "BARS", db.showDebuffs
	if not hotsOn and not debuffsOn then return nil end
	local size = math.min(hotsOn and rows.hots.size or math.huge, debuffsOn and rows.debuffs.size or math.huge)
	local hots, debuffs = hotsOn and Z.HotCount(rows) or 0, debuffsOn and Z.DebuffSlots(rows) or 0
	local all = (not hotsOn or Z.HotSlots(rows) >= Z.HotSlots()) and (not debuffsOn or debuffs >= Z.DebuffSlots())
	return Z.ShownPx(size), hots, debuffs, all
end

-- Plus petite largeur (key "width", hauteur gardée) ou hauteur (key "height") où toutes les icônes réglées tiennent
-- et se lisent (16 pixels, à l'écran avec screenPx) : le trait vert des curseurs et la phrase sous la hauteur des
-- options. nil : aucune dans les bornes du curseur (ou aucune icône montrée). Gardé jusqu'au prochain changement de
-- réglage (Z.ForgetEdges, appelé par Z.ForgetPlacementRanges) : chaque dessin du curseur le redemande.
local edges = {}
function Z.ForgetEdges() edges = {} end
function Z.ReadableEdge(key)
	local db, limit = Z.db, Z.limits[key]
	local id = key .. ":" .. db.shape .. ":" .. db.width .. ":" .. db.height .. ":" .. tostring(Z.InRaidLayout()) -- (C84 : en raid, icônes dans la case)
	if edges[id] ~= nil then return edges[id] or nil end
	local found
	for v = Z.MinLimit(key), limit[2], math.max(1, limit[3] or 1) do
		local px, _, _, all = Z.IconRead(key == "width" and v or db.width, key == "height" and v or db.height)
		if not px then break end
		if all and px >= FLOOR then found = v break end
	end
	edges[id] = found or false
	return found
end

-- Réduction en grand raid (Z.CellSize) : le facteur k, remonté juste ce qu'il faut pour que la case réduite reste
-- lisible : icônes à 16 pixels, ou à leur taille dans la case entière si elle est plus petite (décision de l'auteur,
-- 11/12/2026), nom d'au moins Z.NameLeast() pixels, et pas de rangées qui se mettent à couvrir le nom. Un nom déjà plus
-- court dans la case entière garde sa largeur ; réduit à une lettre, la case ne rétrécit pas. how : "WIDTH" ou "BOTH". Le calcul est gardé
-- jusqu'au prochain changement de réglage (Z:Refresh).
local shrunk = {}
function Z.ForgetShrink() shrunk = {} end
-- Met de côté les calculs gardés et en pose d'autres (nil : aucun) ; rend ceux d'avant. La clé ne dit ni le texte,
-- ni la mana, ni le nombre d'icônes : une forme empruntée (Z.WithShape) ou une recherche du profil « Raid 40 »
-- (Share.lua) calcule à part, puis rend ceux des vraies cases.
function Z.SwapShrink(other)
	local kept = shrunk
	shrunk = other or {}
	return kept
end
function Z.ReadableShrink(k, how, width, height)
	local db = Z.db
	local shape, asked, floor = db.shape, k, Z.ReadableFloor() -- (screenPx : 16 pixels à l'écran)
	local raid = Z.InRaidLayout() -- (C84 : en raid, les icônes hors de la case reviennent dedans)
	for _, e in ipairs(shrunk) do -- (une ou deux entrées : la taille des cases du moment)
		if e.shape == shape and e.k == k and e.width == width and e.height == height and e.floor == floor and e.raid == raid then return e.result end
	end
	if k < 1 then
		local full = Build(width, height, true)
		local name = db.showName and math.min(Z.NameLeast(), full.homes.name.w) or 0
		if db.showName and name <= db.fontSize + (Z:Theme().fontBonus or 0) or not db.showName and full.squeezed then k = 1 end
		-- taille à garder pour chaque rangée (0 : rangée absente ou en barres fines, rien à garder)
		local hots = db.showHots and db.hotStyle ~= "BARS" and math.min(floor, full.hots.size) or 0
		local debuffs = db.showDebuffs and math.min(floor, full.debuffs.size) or 0
		local function Small(f)
			local rows = Build(math.floor(width * f + 0.5), how == "BOTH" and math.floor(height * f + 0.5) or height, true)
			return (hots > 0 and rows.hots.size < hots) or (debuffs > 0 and rows.debuffs.size < debuffs)
				or (name > 0 and rows.homes.name.w < name) or (rows.lack or 0) > (full.lack or 0)
				or (not db.showName and rows.squeezed)
		end
		while k < 1 and Small(k) do k = math.min(1, k + 0.01) end
	end
	shrunk[#shrunk + 1] = { shape = shape, k = asked, width = width, height = height, floor = floor, raid = raid, result = k }
	return k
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
	local kept, keptShrink = Z.SwapPlacementRanges(nil), Z.SwapShrink(nil)
	local ok, err = pcall(fn)
	for key, value in pairs(saved) do db[key] = value end
	Z.SwapPlacementRanges(kept)
	Z.SwapShrink(keptShrink)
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
