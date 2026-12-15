-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Placement.lua : l'éditeur de placement.
-- Chaque élément de la case (nom, texte de vie, icônes...) se décale au pixel près sur une case d'exemple
-- agrandie : on le glisse à la souris, ou on le pousse avec les flèches. Le décalage est gardé pour chaque
-- forme de case (Barre, Tuile, Carré, Bandeau), car chaque forme a sa propre disposition d'origine.
-- Chaque élément s'affiche ou se masque par sa case à cocher, liée au réglage des options (1.41.0).
-- Les icônes se grandissent ou se rapetissent aussi (molette, « - » et « + »), de 50 à 300 % de leur taille
-- d'origine, gardée par forme avec le décalage. Le nom et le texte de vie suivent la taille de la police, les auras
-- privées leur propre réglage en pixels (un seul réglage pour chaque taille).
-- Un seul réglage : Z.db.placement (Core.lua). Frames.lua, Auras.lua et Themes.lua lisent Z.Offset et
-- Z.ElementSize en posant chaque élément.

local _, Z = ...
local UI = Z.UI
local L = Z.L

-- Les éléments que l'on peut placer, dans l'ordre de la liste
Z.placeElements = {
	{ "name", "Nom" },
	{ "text", "Texte de vie" },
	{ "role", "Icône de rôle" },
	{ "class", "Icône de classe" },
	{ "marker", "Marqueur de raid" },
	{ "leader", "Chef de groupe" },
	{ "center", "Icône centrale" },
	{ "lowMana", "Mana basse d'un soigneur" },
	{ "hots", "Mes soins sur la durée" },
	{ "debuffs", "Affaiblissements" }, -- le type à dissiper est un badge sur l'icône : il la suit (point B)
	{ "big", "Affaiblissement important" },
	{ "controls", "Joueur sous contrôle" },
	{ "defensives", "Gros défensifs" },
	{ "buff", "Mes buffs" },
	{ "private", "Auras privées" },
}
local KNOWN = {}
for _, element in ipairs(Z.placeElements) do KNOWN[element[1]] = true end
-- Ceux dont la taille se règle ici : les icônes (le nom, le texte de vie et les auras privées ont leur réglage)
local SIZED = { role = true, class = true, marker = true, leader = true, center = true, lowMana = true, hots = true,
	debuffs = true, big = true, buff = true, controls = true, defensives = true }

function Z.IsPlaceElement(key)
	return KNOWN[key] == true
end

----------------------------------------------------------------------------------------------------
-- Afficher ou masquer (1.41.0) : la case à cocher de chaque élément lit et écrit LE réglage des options qui le
-- montre ; l'éditeur n'a aucun réglage à lui. Un interrupteur : sa clé. Un réglage à choix : { clé, valeur qui
-- ne montre rien } ; recoché, il reprend le choix d'avant (gardé le temps de la session), sinon sa valeur de départ.
-- Masquer ne touche jamais au placement : l'élément revient à sa place et à sa taille d'avant.
----------------------------------------------------------------------------------------------------
local SHOWN_BY = {
	name = "showName", text = { "text", "NONE" }, role = "showRole", class = "showClassIcon", marker = "showMarker", leader = "showLeader",
	center = "showCenter", lowMana = { "lowManaHealers", 0 }, hots = "showHots", debuffs = "showDebuffs",
	big = "bossDebuffs", controls = "showControls", defensives = "showDefensives", buff = "missingBuffs",
	private = "privateAuras",
}
-- « Aussi sur la case » : ce qui change la case sans place à régler
Z.alsoOnCell = {
	{ { "manaBars", "OFF" }, "Barre de mana" },
	{ "showAbsorb", "Bouclier" },
	{ "showIncoming", "Soins en route" },
	{ "lowHealth", "Barre rouge de vie basse" },
	{ { "threatShow", "OFF" }, "Menace" },
	{ "showDispel", "Cadre de dissipation" },
}
local before = {} -- choix d'avant d'un réglage à choix masqué, le temps de la session

local function Spec(spec)
	if type(spec) == "table" then return spec[1], spec[2] end
	return spec, nil
end

-- Ce réglage montre-t-il quelque chose ?
function Z.SettingShown(spec)
	local key, off = Spec(spec)
	if off == nil then return Z.db[key] and true or false end
	return Z.db[key] ~= off
end

-- Valeur qui montre (shown) ou masque ce réglage, ou nil s'il est déjà ainsi
local function ShownValue(spec, shown)
	local key, off = Spec(spec)
	if Z.SettingShown(spec) == (shown and true or false) then return key, nil end
	if off == nil then return key, shown and true or false end
	if not shown then
		before[key] = Z.db[key]
		return key, off
	end
	local value = before[key]
	if value == nil or value == off then value = Z.defaults[key] end
	return key, value
end

-- Montre ou masque : même suite qu'un changement fait dans les options (Z.SetOptions, Options.lua)
function Z.ShowSetting(spec, shown)
	local key, value = ShownValue(spec, shown)
	if value ~= nil then Z.SetOptions({ [key] = value }) end
end

function Z.ElementShown(key)
	return SHOWN_BY[key] ~= nil and Z.SettingShown(SHOWN_BY[key])
end

function Z.ShowElement(key, shown)
	if SHOWN_BY[key] then Z.ShowSetting(SHOWN_BY[key], shown) end
end

-- « Tout afficher » : chaque élément de la liste revient, d'un seul changement
function Z.ShowAllElements()
	local values = {}
	for _, element in ipairs(Z.placeElements) do
		local key, value = ShownValue(SHOWN_BY[element[1]], true)
		if value ~= nil then values[key] = value end
	end
	Z.SetOptions(values)
end

-- Un décalage entier, borné par Z.limits.placement
local function Limit(value)
	local limit = Z.limits.placement
	value = math.floor((tonumber(value) or 0) + 0.5)
	return math.max(limit[1], math.min(limit[2], value))
end

-- Une taille en %, entière, bornée par Z.limits.placement.size
local function LimitSize(value)
	local limit = Z.limits.placement.size
	value = math.floor((tonumber(value) or 100) + 0.5)
	return math.max(limit[1], math.min(limit[2], value))
end

-- Entrée enregistrée d'un élément, pour la forme choisie ou une autre
local function Entry(key, shape)
	local db = Z.db
	local all = db and type(db.placement) == "table" and db.placement[shape or db.shape]
	local at = type(all) == "table" and all[key]
	return type(at) == "table" and at or nil
end

-- Décalage enregistré, tel quel (seulement borné par Z.limits.placement)
local function Saved(key)
	local at = Entry(key)
	if not at then return 0, 0 end
	return Limit(at[1]), Limit(at[2])
end

-- Taille enregistrée, en % (100 : taille d'origine)
local function SavedSize(key, shape)
	local at = Entry(key, shape)
	return (at and at[3]) and LimitSize(at[3]) or 100
end

-- Élément dont la taille se règle dans l'éditeur (code de partage)
function Z.IsSizedElement(key)
	return SIZED[key] == true
end

-- La taille de cet élément se règle-t-elle dans l'éditeur ? Les barres fines des soins gardent leurs 3 pixels.
function Z.CanSize(key)
	return SIZED[key] == true and not (key == "hots" and Z.db.hotStyle == "BARS")
end

-- Facteur de taille d'un élément pour la forme choisie (1 : taille d'origine)
function Z.ElementScale(key)
	if not SIZED[key] then return 1 end
	return SavedSize(key) / 100
end

-- Taille d'un élément carré : sa taille d'origine (base) fois sa taille dans l'éditeur, jamais plus grande que
-- la case. Les rangées de soins et d'affaiblissements ont leur propre calcul (Z.AuraRows, Themes.lua).
-- W, H : la case essayée par le calcul de la réduction (Z.ReadableShrink), sinon celle des joueurs.
function Z.ElementSize(key, base, W, H)
	if not W then W, H = Z.CellSize() end
	return math.max(1, math.min(math.floor(base * Z.ElementScale(key) + 0.5), W, H))
end

-- Taille d'origine de la couronne du chef : un petit badge sur une ligne (Barre, Bandeau), sinon une icône.
-- shape : une autre forme que celle choisie (Z.shapes)
function Z.BadgeSize(icon, shape)
	shape = shape or Z:Shape()
	if not shape.badge then return icon - 2 end
	-- Carré : un badge plus petit, pour laisser trois de mes soins à côté du rôle
	return shape.inline and math.max(8, math.floor(icon * 0.7)) or 8
end

-- Grande icône d'affaiblissement (vraies cases, conteneurs du jeu, éditeur) : place d'origine de Z.AuraRows
function Z.BigIconSize(b)
	return ((b and b.rows) or Z.AuraRows()).homes.big.w
end

----------------------------------------------------------------------------------------------------
-- Jamais hors de la case : chaque décalage est borné par la place qui reste entre l'élément, à sa place
-- d'origine, et le bord de la case. Calcul fait à partir des tailles, sans mesure à l'écran (les vraies cases
-- sont protégées, et la largeur d'un nom change d'un joueur à l'autre). Un élément déjà en partie dehors à sa
-- place d'origine (agrandi au-delà de la case dans l'éditeur) ne va pas plus loin de ce côté.
-- Le nom et le texte de vie rétrécissent près du bord au lieu d'en sortir (un nom long finit par « ... »).
-- Les places d'origine ci-dessous viennent de Z.AuraRows (Themes.lua), comme celles posées par Frames.lua, Auras.lua
-- et Containers.lua (sauf le chef et les auras privées, posés ici et là de la même façon).
-- La sauvegarde n'est jamais réécrite : un ancien décalage trop grand est ramené au bord
-- à la lecture, et retrouve sa valeur si la case grandit.
----------------------------------------------------------------------------------------------------
local ICON_GAP = 2 -- écart entre deux icônes d'une rangée (Auras.lua, Containers.lua)
local TEXT_MIN = 3 -- largeur la plus petite d'un texte poussé au bord, en tailles de police

-- Largeur la plus petite d'un texte de largeur w et de hauteur h (police + 1 ou 2) près d'un bord
function Z.TextLeast(w, h)
	return math.min(w, TEXT_MIN * (h - 2))
end

-- Rectangle { gauche, droite, bas, haut } d'un élément de taille w × h dont le point « point » est en (x, y).
-- Coordonnées de la case : (0, 0) en bas à gauche.
local function Box(point, x, y, w, h)
	local left = point:find("LEFT") and x or point:find("RIGHT") and x - w or x - w / 2
	local bottom = point:find("BOTTOM") and y or point:find("TOP") and y - h or y - h / 2
	return { left, left + w, bottom, bottom + h }
end

-- Position d'un point d'un rectangle
local function Spot(rect, point, x, y)
	local px = point:find("LEFT") and rect[1] or point:find("RIGHT") and rect[2] or (rect[1] + rect[2]) / 2
	local py = point:find("BOTTOM") and rect[3] or point:find("TOP") and rect[4] or (rect[3] + rect[4]) / 2
	return px + (x or 0), py + (y or 0)
end

-- Chef de groupe accroché à l'icône de rôle posée en roleRect : petit badge sur son coin (Barre, Bandeau), descendu
-- de dy pour rester dans la case, sinon à sa droite. badge : sa taille (Z.AuraRows, leaderW), dy : rows.leaderDY.
local function LeaderSpec(roleRect, badge, dy)
	if Z:Shape().badge then
		local x, y = Spot(roleRect, "TOPRIGHT", 0, dy or 0)
		return { "CENTER", x, y, badge, badge }
	end
	local x, y = Spot(roleRect, "TOPRIGHT", 1, 0)
	return { "TOPLEFT", x, y, badge, badge }
end

-- Place d'origine de chaque élément, avec ou sans barre de mana sous la barre de vie. roleRect : rectangle de
-- l'icône de rôle, où s'accroche le chef de groupe (absent : pas de chef de groupe). rows : Z.AuraRows() déjà lu
-- (il ne dépend pas de la barre de mana). Chaque entrée :
-- { point, x, y, largeur, hauteur }, plus « text » pour un texte qui peut rétrécir (et « pad » pour le texte de vie :
-- son recul devant les petits chiffres).
local function Origins(power, roleRect, rows)
	local db, theme = Z.db, Z:Theme()
	local W, H = Z.CellSize()
	local inset = UI.Inset(theme.borderSize, db.corners == "ROUND")
	local hp = { inset, W - inset, Z.HealthFoot(inset, power), H - inset }
	local cell = { 0, W, 0, H }
	rows = rows or Z.AuraRows() -- rangées d'icônes et textes sur une ligne, selon la forme (Themes.lua)
	local o = {}
	local function Put(key, point, rect, relative, x, y, w, h, text)
		local ax, ay = Spot(rect, relative, x, y)
		o[key] = { point, ax, ay, w, h, text = text }
	end

	-- Places d'origine des éléments seuls (Z.AuraRows, Themes.lua), et du chef de groupe accroché à l'icône de rôle
	local homes = rows.homes
	for key, home in pairs(homes) do
		Put(key, home.point, home.relative == "HP" and hp or cell, home.relPoint, home.x, home.y, home.w, home.h,
			key == "name" or key == "text")
	end
	-- Barre, Bandeau : le texte de vie recule devant les chiffres du bouclier et des soins (Frames.lua), qui
	-- gardent leur place à sa droite : la place d'origine reste celle du bloc, le texte commence pad pixels avant
	o.text.pad = select(3, Z.SmallTexts(rows))
	if roleRect then o.leader = LeaderSpec(roleRect, rows.leaderW, rows.leaderDY) end

	-- Rangées : toutes les icônes réglées (la rangée la plus longue que la case montrera), sur une ou deux lignes
	local function Row(key, row)
		Put(key, row.point, row.relative == "HP" and hp or cell, row.point, row.x, row.y, row.width, row.height)
	end
	Row("hots", db.hotStyle == "BARS" and rows.bars or rows.hots) -- barres fines : côte à côte, dans la même zone
	Row("debuffs", rows.debuffs)
	Row("defensives", rows.defensives)
	Row("controls", rows.controls)
	local size, point = rows.privateSize, db.privateAuraPoint
	local spot = Z.PRIVATE_OFFSETS[point] or Z.PRIVATE_OFFSETS.CENTER
	if not Z.PRIVATE_OFFSETS[point] then point = "CENTER" end
	local rise = point == "CENTER" and rows.privateY or 0
	local shift = point == "CENTER" and rows.privateX or 0 -- (Barre, Bandeau : au milieu de la place du nom)
	Put("private", point, cell, point, spot[1] + shift, spot[2] + rise, Z.PRIVATE_SLOTS * (size + ICON_GAP) - ICON_GAP, size)
	return o
end
Z.PlacementOrigins = Origins -- pour les tests (passage à la 1.49.0)

-- Bornes { gauche, droite, bas, haut } du décalage d'un élément : jusqu'au bord de la case, sans dépasser
-- Z.limits.placement. Un texte peut s'approcher du bord tant qu'il garde TEXT_MIN tailles de police de large.
-- home : la place d'origine quand elle diffère de spec (le chef de groupe, quand l'icône de rôle a bougé) ; la
-- zone permise est la case, agrandie de la place d'origine si l'élément y dépasse déjà. Le décalage peut alors
-- devoir être positif pour rentrer dans la case (chef de groupe poussé dehors par l'icône de rôle).
local function Range(spec, W, H, home)
	local point, x, y, w, h = spec[1], spec[2], spec[3], spec[4], spec[5]
	local rect = Box(point, x, y, w, h)
	local origin = home and Box(home[1], home[2], home[3], home[4], home[5]) or rect
	local lowX, highX = math.min(0, origin[1]) - rect[1], math.max(W, origin[2]) - rect[2]
	local lowY, highY = math.min(0, origin[3]) - rect[3], math.max(H, origin[4]) - rect[4]
	if spec.text then
		local least = Z.TextLeast(w, h)
		if point:find("LEFT") then
			highX = math.max(0, W - x - least)
		elseif point:find("RIGHT") then
			lowX = math.min(0, least + (spec.pad or 0) - x) -- les petits chiffres à sa droite restent aussi dans la case
		else
			lowX, highX = math.min(0, least / 2 - x), math.max(0, W - x - least / 2)
		end
	end
	-- Dans les limites du réglage, et jamais à l'envers
	local limit = Z.limits.placement
	local function Within(low, high)
		low = math.max(limit[1], math.min(limit[2], math.ceil(low)))
		return low, math.max(low, math.min(limit[2], math.floor(high)))
	end
	lowX, highX = Within(lowX, highX)
	lowY, highY = Within(lowY, highY)
	return { lowX, highX, lowY, highY }
end

-- Garde la partie commune de deux bornes (jamais à l'envers : la borne basse l'emporte)
local function Common(a, b)
	if not a then return b end
	local low, lowY = math.max(a[1], b[1]), math.max(a[3], b[3])
	return { low, math.max(low, math.min(a[2], b[2])), lowY, math.max(lowY, math.min(a[4], b[4])) }
end

local function Clamp(range, x, y)
	return math.max(range[1], math.min(range[2], x)), math.max(range[3], math.min(range[4], y))
end

-- Bornes de tous les éléments, gardées jusqu'au prochain changement (Z:Refresh, placement, taille des cases)
local cache
local function Ranges()
	local db = Z.db
	local W, H = Z.CellSize()
	local raid = Z.InRaidLayout() -- (C84 : en raid, les icônes hors de la case reviennent dedans, le nom change de place)
	if cache and cache.db == db and cache.shape == db.shape and cache.W == W and cache.H == H and cache.raid == raid then return cache end
	-- Une case a sa barre de mana ou non selon le joueur : les bornes valent pour les deux
	local powers = db.manaBars ~= "OFF" and { false, true } or { false }
	local ranges, specs = {}, nil
	-- Tour de tous les éléments : la case, agrandie de ce qui dépasse à sa place d'origine (un élément agrandi dans
	-- l'éditeur). Aucun décalage ne mène plus loin (Range) : la case d'exemple le montre en entier.
	local outer = { 0, W, 0, H }
	local function Reach(spec)
		local rect = Box(spec[1], spec[2], spec[3], spec[4], spec[5])
		outer[1], outer[2] = math.min(outer[1], rect[1]), math.max(outer[2], rect[2])
		outer[3], outer[4] = math.min(outer[3], rect[3]), math.max(outer[4], rect[4])
	end
	-- Une seule disposition (Z.AuraRows) : elle ne dépend pas de la barre de mana
	local rows, byPower = Z.AuraRows(), {}
	local badge, dy = rows.leaderW, rows.leaderDY
	for _, power in ipairs(powers) do
		specs = Origins(power, nil, rows)
		byPower[power] = specs
		for key, spec in pairs(specs) do
			ranges[key] = Common(ranges[key], Range(spec, W, H))
			Reach(spec)
		end
	end
	-- Le chef de groupe s'accroche à l'icône de rôle, là où son propre décalage l'a posée
	local roleX, roleY = Clamp(ranges.role, Saved("role"))
	for _, power in ipairs(powers) do
		local role = byPower[power].role
		local home = Box(role[1], role[2], role[3], role[4], role[5])
		local moved = Box(role[1], role[2] + roleX, role[3] + roleY, role[4], role[5])
		local leader = LeaderSpec(home, badge, dy)
		ranges.leader = Common(ranges.leader, Range(LeaderSpec(moved, badge, dy), W, H, leader))
		Reach(leader)
	end
	cache = { db = db, shape = db.shape, W = W, H = H, raid = raid, ranges = ranges, specs = specs, outer = outer }
	return cache
end

-- Tour de tous les éléments { gauche, droite, bas, haut }, en pixels de la case (0, 0 en bas à gauche)
function Z.PlacementOuter()
	return Ranges().outer
end

-- À appeler quand un réglage change (Z:Refresh le fait)
function Z.ForgetPlacementRanges()
	cache = nil
	Z.ForgetShrink()
	Z.ForgetEdges() -- (trait vert des curseurs Largeur et Hauteur)
	if Z.ForgetPresetFit then Z.ForgetPresetFit() end -- (profil prêt « Raid 40 », Share.lua)
end

-- Met de côté les bornes calculées et en pose d'autres (nil : à recalculer) ; rend celles d'avant. Une forme
-- empruntée le temps d'un dessin (Z.WithShape, Themes.lua) rend ensuite celles des vraies cases, sans les refaire.
function Z.SwapPlacementRanges(other)
	local kept = cache
	cache = other
	return kept
end

-- Bornes du décalage d'un élément : gauche, droite, bas, haut (pour l'éditeur et les tests)
function Z.OffsetRange(key)
	local range = Ranges().ranges[key]
	if not range then return 0, 0, 0, 0 end
	return range[1], range[2], range[3], range[4]
end

-- Icônes hors de la case (réglage « iconsOutside », décision de l'auteur, 14/12/2026) : mes soins et les
-- affaiblissements ont une place fixe, à droite de la case (la place réservée par Z.SideRoom). Leur décalage enregistré
-- ne compte plus, mais il est gardé : ils le retrouvent en revenant dans la case. Leur taille se règle toujours.
local PLACED_OUTSIDE = { hots = true, debuffs = true }
function Z.PlacedOutside(key)
	return PLACED_OUTSIDE[key] == true and Z.IconsOutside()
end

-- Décalage d'un élément pour la forme choisie, en pixels de la case (0, 0 : place d'origine), ramené dans la case
function Z.Offset(key)
	if Z.PlacedOutside(key) then return 0, 0 end
	local range = KNOWN[key] and Ranges().ranges[key]
	if not range then return 0, 0 end
	return Clamp(range, Saved(key))
end

-- Largeur du nom ou du texte de vie, décalage compris : il rétrécit près du bord au lieu d'en sortir
function Z.TextWidth(key)
	local all = Ranges()
	local spec = all.specs[key]
	local point, x, w = spec[1], spec[2] + Z.Offset(key), spec[4]
	if point:find("LEFT") then return math.min(w, all.W - x) end
	if point:find("RIGHT") then return math.max(1, math.min(w, x - (spec.pad or 0))) end
	return math.min(w, 2 * x, 2 * (all.W - x))
end

----------------------------------------------------------------------------------------------------
-- Point F (refonte des icônes, lot 5) : aucun élément montré n'en couvre un autre ni ne sort de la case. Un seul
-- calcul, sur les places réelles (place d'origine de Origins, plus le décalage et la taille de l'éditeur), lu par le
-- test de recouvrement et par l'avertissement de l'éditeur. Sans mesure à l'écran : le nom et la vie prennent la
-- hauteur de leurs lettres, le nom toute la largeur qui lui est laissée, la vie la largeur de son format le plus
-- large (Z.Digits) plus les petits chiffres à sa droite.
-- Recouvrements voulus : le centre (contrôle, affaiblissement important, icône centrale, marqueur de raid et auras
-- privées l'un sur l'autre, le nom et la vie écrits par-dessus : points C et G), la mana basse sur l'icône de rôle
-- (elle la remplace), le chef en badge sur le coin de l'icône de rôle ou de la mana basse (Barre, Bandeau). En Barre
-- et Bandeau, ce qui est au centre peut passer sur les gros défensifs (décision de l'auteur, 07/12/2026). En Tuile
-- trop basse (rows.alertOver), les alertes du centre gardent 16 pixels et mordent sur les rangées (12/12/2026), tant
-- qu'elles ne sont ni déplacées ni agrandies dans l'éditeur.
----------------------------------------------------------------------------------------------------
local WORDS = { name = true, text = true }
local STACK = { big = true, center = true, controls = true, marker = true, private = true }
local ALERTS = { big = true, center = true, controls = true }
local ROW_PART = { debuffs = "debuffs", debuffsBig = "debuffs", debuffsOver = "debuffs" } -- morceaux d'une même rangée
local function AtHome(key)
	local x, y = Z.Offset(key)
	return x == 0 and y == 0 and Z.ElementScale(key) <= 1
end
local function Allowed(a, b, rows)
	if ROW_PART[a] and ROW_PART[b] then return true end
	if rows.alertOver and ((ALERTS[a] and AtHome(a)) or (ALERTS[b] and AtHome(b))) then return true end
	if (STACK[a] or WORDS[a]) and (STACK[b] or WORDS[b]) and not (WORDS[a] and WORDS[b]) then return true end
	local pair = a < b and a .. "+" .. b or b .. "+" .. a
	if pair == "lowMana+role" then return true end
	if Z:Shape().badge and (pair == "leader+role" or pair == "leader+lowMana") then return true end
	if not Z:Shape().inline then return false end
	return (STACK[a] and b == "defensives") or (STACK[b] and a == "defensives") or false
end

-- Rectangles { gauche, droite, bas, haut } des éléments montrés, en pixels de la case (0, 0 en bas à gauche),
-- avec ou sans barre de mana. Une entrée par élément (les carrés de coin : une par coin, « corner »).
-- rows : Z.AuraRows() déjà lu (la disposition ne dépend pas de la barre de mana)
function Z.PlacementRects(power, rows)
	local db, theme = Z.db, Z:Theme()
	rows = rows or Z.AuraRows()
	local specs = Origins(power, nil, rows)
	-- le chef suit l'icône de rôle là où son décalage l'a posée
	local role, rx, ry = specs.role, Z.Offset("role")
	specs.leader = LeaderSpec(Box(role[1], role[2] + rx, role[3] + ry, role[4], role[5]), rows.leaderW, rows.leaderDY)
	local font = db.fontSize + (theme.fontBonus or 0)
	local rects = {}
	for key, spec in pairs(specs) do
		local shown = Z.ElementShown(key) and not (key == "class" and Z.Retreated(rows, "class"))
		if shown then
			local point, w, h = spec[1], spec[4], spec[5]
			local x, y = Z.Offset(key)
			x, y = spec[2] + x, spec[3] + y
			if key == "name" then
				w, h = Z.TextWidth(key), math.ceil(font * Z.LETTERS)
			elseif key == "text" then
				local digits = math.ceil(font * Z.Digits(rows)) + (spec.pad or 0)
				w, h = math.min(Z.TextWidth(key), digits), math.ceil((font - 1) * Z.LETTERS)
			elseif key == "buff" then
				-- mes buffs, de leur place vers la gauche (Tuile, Carré) ou vers la droite, autant que la place en laisse
				local count = rows.buffFit or 1
				w = count * (w + ICON_GAP) - ICON_GAP
				if rows.buffDir < 0 then x = x - w + spec[4] end
			end
			rects[key] = Box(point, x, y, w, h)
			-- Tuile, Carré : seuls ceux que je dissipe montent plus haut que la rangée, et pas sur toute sa largeur
			local row = key == "debuffs" and rows.debuffs
			if row and row.big and row.lines == 1 and not Z:Shape().inline then
				local places = math.min(row.perLine, (Z.DebuffPlaces(rows)) + row.bigs)
				rects.debuffsBig = Box(point, x, y, places * (row.size + ICON_GAP) - ICON_GAP + row.bigs * row.extra, row.big)
				rects[key] = Box(point, x, y, w, row.size)
				if row.over then -- (Carré : la dernière icône passée au-dessus)
					rects.debuffsOver = Box(point, x, y + row.big + ICON_GAP, row.over * (row.overSize + ICON_GAP) - ICON_GAP, row.overSize)
				end
			end
		end
	end
	local W, H = Z.CellSize()
	local size = Z.CornerSize({ iconSize = Z.IconSize() })
	for point, name in pairs(Z.MyCorners()) do
		if name ~= "" and Z.CORNER_SIGN[point] then
			local x = point:find("LEFT") and 2 or W - 2
			local y = point:find("BOTTOM") and 2 or H - 2
			rects["corner" .. point] = Box(point, x, y, size, size)
		end
	end
	return rects
end

local EDGE = 0.01 -- deux bords qui se touchent ne se recouvrent pas
local function Covers(a, b)
	return a[1] < b[2] - EDGE and b[1] < a[2] - EDGE and a[3] < b[4] - EDGE and b[3] < a[4] - EDGE
end

-- Recouvrements de la case telle que réglée : { { clé, clé }, ... } (chaque paire une fois, dans l'ordre des clés),
-- et les éléments qui sortent de la case { clé, ... }. Avec la barre de mana et sans, si elle peut se montrer.
function Z.PlacementOverlaps()
	local W, H = Z.CellSize()
	local pairs_, outside, seen, rows = {}, {}, {}, Z.AuraRows()
	for _, power in ipairs(Z.db.manaBars ~= "OFF" and { false, true } or { false }) do
		local rects = Z.PlacementRects(power, rows)
		local keys = {}
		for key in pairs(rects) do keys[#keys + 1] = key end
		table.sort(keys)
		for i, a in ipairs(keys) do
			local r = rects[a]
			local whole = ROW_PART[a] or a
			-- (icônes hors de la case, réglage « iconsOutside » : leurs rangées sont à leur place hors de la case)
			local out = not (rows[whole] and rows[whole].outside)
				and (r[1] < -EDGE or r[2] > W + EDGE or r[3] < -EDGE or r[4] > H + EDGE)
			if out and not seen[whole] then seen[whole] = true outside[#outside + 1] = whole end
			for j = i + 1, #keys do
				local b = keys[j]
				local one, two = ROW_PART[a] or a, ROW_PART[b] or b
				if not seen[one .. "+" .. two] and not Allowed(a, b, rows) and Covers(r, rects[b]) then
					seen[one .. "+" .. two] = true
					pairs_[#pairs_ + 1] = { one, two }
				end
			end
		end
	end
	return pairs_, outside
end

-- Écrit l'entrée d'un élément : { x, y } ou { x, y, taille }. Place et taille d'origine effacent l'entrée : le
-- réglage reste léger.
local function Store(shape, key, x, y, size)
	local all = Z.db.placement
	all[shape] = all[shape] or {}
	if size == 100 then size = nil end
	all[shape][key] = (x ~= 0 or y ~= 0 or size) and { x, y, size } or nil
	if not next(all[shape]) then all[shape] = nil end
	cache = nil
end

-- Enregistre un décalage, la taille reste. Pour la forme choisie, le décalage s'arrête au bord de la case ;
-- pour une autre forme (code de partage), seulement aux limites du réglage.
function Z.SetOffset(key, x, y, shape)
	if not KNOWN[key] then return end
	shape = shape or Z.db.shape
	x, y = Limit(x), Limit(y)
	if shape == Z.db.shape then x, y = Clamp(Ranges().ranges[key], x, y) end
	Store(shape, key, x, y, SavedSize(key, shape))
end

-- Enregistre une taille en % (bornée par Z.limits.placement.size), le décalage reste
function Z.SetElementSize(key, size, shape)
	if not SIZED[key] then return end
	shape = shape or Z.db.shape
	local at = Entry(key, shape)
	Store(shape, key, at and Limit(at[1]) or 0, at and Limit(at[2]) or 0, LimitSize(size))
end

-- Taille enregistrée d'un élément, en % (pour l'éditeur, le partage et les tests)
function Z.GetElementSize(key, shape)
	return SIZED[key] and SavedSize(key, shape) or 100
end


-- Tous les éléments de la forme choisie reviennent à leur place d'origine
function Z.ResetPlacement()
	Z.db.placement[Z.db.shape] = nil
	cache = nil
end

----------------------------------------------------------------------------------------------------
-- Placements propres à chaque personnage (1.49.0) : LyoruneDB.placements["Nom-Royaume"], dans le fichier du compte
-- pour pouvoir copier ceux d'un autre personnage. Z.db.placement est celui du personnage connecté (Core.lua,
-- LoadPlacements) ; un profil chargé à la main ou un code reçu le remplace (C75, Share.lua), un profil changé tout
-- seul jamais.
----------------------------------------------------------------------------------------------------
-- Les autres personnages qui ont au moins un élément placé, dans l'ordre alphabétique (sans mon ancienne clé, C49 :
-- ses placements sont déjà les miens)
function Z.PlacementCharacters()
	local list, all, me, old = {}, LyoruneDB and LyoruneDB.placements, Z.CharKey()
	for name, places in pairs(type(all) == "table" and all or {}) do
		if name ~= me and name ~= old and type(places) == "table" and next(places) then list[#list + 1] = name end
	end
	table.sort(list)
	return list
end

-- Mes placements (toutes les formes) remplacés par une copie de ceux d'un autre personnage. Rend true si copiés.
function Z.CopyPlacements(name)
	local all = LyoruneDB and LyoruneDB.placements
	local from = type(all) == "table" and all[name]
	if name == Z.CharKey() or type(from) ~= "table" then return false end
	Z.TakePlacements(from)
	return true
end

-- Mes placements (toutes les formes) remplacés par une copie de ceux-ci : un autre personnage, ou un profil chargé à
-- la main (Share.lua)
function Z.TakePlacements(from)
	local mine = Z.db.placement
	wipe(mine)
	for shape, elements in pairs(from) do
		if Z.shapes[shape] and type(elements) == "table" then mine[shape] = CopyTable(elements) end
	end
	cache = nil
end

----------------------------------------------------------------------------------------------------
-- Passage à la 1.49.0 (C34), une seule fois : les places d'origine ont changé. Chaque élément enregistré garde, au
-- pixel près, la place et la taille qu'il avait à l'écran (règles d'avant : Z.OldPlacementOrigins, PlacementOld.lua).
-- Chaque forme est calculée à ses tailles de cases : celles réglées pour la forme choisie, celles de la forme pour
-- les autres (choisir une forme les reprend), sans le rétrécissement des grands groupes, avec la barre de mana si
-- elle est affichée. Un élément jamais touché prend sa nouvelle place d'origine.
----------------------------------------------------------------------------------------------------
local MIGRATED_SIZES = { "role", "leader", "buff", "class", "lowMana",
	"hots", "debuffs", "defensives", "big", "center", "controls" }

-- Mesure d'un élément sur la case (éditeur, passage à la 1.49.0) : taille d'une icône des rangées, sinon sa
-- largeur ; la couronne du chef à sa vraie taille (bornée par le coin)
local function Measure(key)
	local rows = Z.AuraRows()
	if rows[key] then return rows[key].size end
	if key == "leader" then return rows.leaderW end
	if key == "buff" then return rows.buffW end
	return rows.homes[key] and rows.homes[key].w
end

-- La taille en % qui redonne à l'élément sa mesure d'avant (la plus proche, puis la plus proche du calcul)
local function MatchSize(key, target)
	local limit = Z.limits.placement.size
	Z.SetElementSize(key, 100)
	local base = Measure(key)
	if not (base and base > 0 and target) then return end
	local guess = math.max(limit[1], math.min(limit[2], math.floor(100 * target / base + 0.5)))
	local best, bestGap
	for size = math.max(limit[1], guess - 15), math.min(limit[2], guess + 15) do
		Z.SetElementSize(key, size)
		local gap = math.abs(Measure(key) - target)
		if not bestGap or gap < bestGap or (gap == bestGap and math.abs(size - guess) < math.abs(best - guess)) then
			best, bestGap = size, gap
		end
	end
	Z.SetElementSize(key, best)
end

local function MigrateShape(shape)
	local db = Z.db
	local power = db.manaBars ~= "OFF"
	local keys = {}
	for key in pairs(db.placement[shape] or {}) do
		if KNOWN[key] and key ~= "marker" and key ~= "private" then keys[key] = true end -- mêmes règles qu'avant
	end
	if not next(keys) then return end
	local function Raw(key)
		local at = Entry(key, shape)
		return at and Limit(at[1]) or 0, at and Limit(at[2]) or 0
	end
	local function Moved(spec, dx, dy) return Box(spec[1], spec[2] + dx, spec[3] + dy, spec[4], spec[5]) end
	-- Où était chaque élément à l'écran (règles, décalages et tailles d'avant) : un décalage trop grand était ramené
	-- au bord de la case à la lecture, comme aujourd'hui (Range) ; le chef suit le rôle ainsi borné
	local W, H = Z.CellSize()
	local function Shown(spec, key) return Clamp(Range(spec, W, H), Raw(key)) end
	local old = Z.OldPlacementOrigins(power)
	old = Z.OldPlacementOrigins(power, Moved(old.role, Shown(old.role, "role")))
	local before = {}
	for key in pairs(keys) do before[key] = { Shown(old[key], key) } end
	-- Tailles : quatre tours au plus, car la taille d'un élément peut changer la place des autres (le rôle borne mes
	-- soins) ; le tour le plus proche des tailles d'avant est gardé
	local best, least
	for _ = 1, 4 do
		for _, key in ipairs(MIGRATED_SIZES) do
			if keys[key] and Z.CanSize(key) then MatchSize(key, old.rowSize[key] or old[key][4]) end
		end
		local gap = 0
		for key in pairs(keys) do
			if Z.CanSize(key) then gap = gap + math.abs(Measure(key) - (old.rowSize[key] or old[key][4])) end
		end
		if not least or gap < least then best, least = CopyTable(db.placement[shape] or {}), gap end -- (absente : tout à 100 %, sans décalage)
		if gap == 0 then break end
	end
	db.placement[shape] = next(best) and best or nil
	-- Décalages : le point d'accroche d'aujourd'hui posé là où il était à l'écran
	local function Follow(key, new)
		local x, y = Spot(Moved(old[key], before[key][1], before[key][2]), new[key][1])
		Store(shape, key, Limit(x - new[key][2]), Limit(y - new[key][3]), SavedSize(key, shape))
	end
	local new = Origins(power)
	if keys.role then Follow("role", new) end
	new = Origins(power, Moved(new.role, Raw("role")))
	for key in pairs(keys) do
		if key ~= "role" then Follow(key, new) end
	end
end

-- placement : la table à passer (celle du personnage connecté si absente) ; only : seulement ces formes (code de
-- partage d'avant la 1.49.0). Une forme dont le passage échoue revient telle qu'elle était, jamais à moitié passée.
function Z.MigratePlacement(placement, only)
	local db = Z.db
	placement = placement or db.placement
	if type(placement) ~= "table" then return end
	local keep = { shape = db.shape, autoShrink = db.autoShrink, placement = db.placement, dispelBig = db.dispelBig }
	for _, key in ipairs(Z.shapeKeys) do keep[key] = db[key] end
	local shapes = {}
	for shape, elements in pairs(placement) do
		if Z.shapes[shape] and type(elements) == "table" and (not only or only[shape]) then shapes[#shapes + 1] = shape end
	end
	db.autoShrink, db.placement = false, placement
	db.dispelBig = false -- (la rangée à une seule taille, comme celle d'avant)
	for _, shape in ipairs(shapes) do
		db.shape = shape
		for _, key in ipairs(Z.shapeKeys) do db[key] = shape == keep.shape and keep[key] or Z.shapes[shape][key] end
		cache = nil
		local saved = CopyTable(placement[shape])
		if not Z:Try("placements de la 1.49.0", MigrateShape, shape) then placement[shape] = saved end
	end
	for key, value in pairs(keep) do db[key] = value end
	cache = nil
end

----------------------------------------------------------------------------------------------------
-- La fenêtre : la liste des éléments à gauche (une case à cocher devant chacun), la case d'exemple à droite, les
-- flèches dessous, puis « Aussi sur la case »
----------------------------------------------------------------------------------------------------
-- Liste des éléments : une ligne tous les 24 pixels (la hauteur d'une case à cocher). « Aussi sur la case » et la
-- note se rangent sous la liste, la fenêtre grandit d'autant (15 éléments : 573 pixels, sous les 600 permis).
local ROW = 24
local LIST_END = 48 + #Z.placeElements * ROW
local WIDTH, HEIGHT = 580, LIST_END + 165
local HIDDEN_ALPHA = 0.25 -- élément masqué, sur la case d'exemple
local STAGE_W, STAGE_H = 352, 216 -- (les boutons dessous finissent au-dessus de « Aussi sur la case », C79)
local STAGE_MARGIN = 8
local win, stage, cell, highlight
local selected = "name"
local drag

local SAMPLE_ICONS = {
	debuffs = { "Interface\\Icons\\Spell_Shadow_CurseOfTounges", "Interface\\Icons\\Spell_Nature_Slow" },
	big = "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
	defensives = { "Interface\\Icons\\Ability_Warrior_ShieldWall", "Interface\\Icons\\Spell_Holy_DivineIntervention" },
	controls = "Interface\\Icons\\Spell_Nature_Polymorph",
	private = "Interface\\Icons\\INV_Misc_QuestionMark",
}

local function SampleIcon(icon, texture)
	icon.texture:SetTexture(texture)
	icon.texture:SetDesaturated(false)
	icon.texture:SetVertexColor(1, 1, 1)
	icon.border:SetColor(0, 0, 0, 1)
	icon.cooldown:Clear()
	icon.count:SetText("")
	icon:SetAlpha(1)
	icon:Show()
end

-- Les morceaux qui forment un élément sur la case d'exemple (les rangées entières, comme réglées)
local function Row(list, count)
	local row = {}
	for index = 1, count do row[index] = list[index] end
	return row
end

local function Regions(key)
	if key == "hots" then
		return Row(Z.db.hotStyle == "BARS" and cell.hotBars or cell.hots, Z.HotSlots(cell.rows))
	elseif key == "debuffs" then
		return Row(cell.debuffs, Z.DebuffSlots(cell.rows))
	elseif key == "big" then
		return { cell.bigIcon }
	elseif key == "defensives" then
		return Row(cell.defensives, Z.DefensiveCount())
	elseif key == "controls" then
		return { cell.controlIcon }
	elseif key == "buff" then
		return Row(cell.buffList or {}, cell.buffShown or 0)
	elseif key == "private" then
		-- les deux « ? » eux-mêmes (C16) : l'opacité posée sur leur cadre revenait à 1 en jeu peu après l'ouverture
		local holder = cell.privateHolder
		return holder and holder.sample or {}
	end
	return { cell[key] }
end

-- Rectangle d'un élément (gauche, droite, haut, bas), en coordonnées de la case
local function Bounds(key)
	local left, right, top, bottom
	for _, region in ipairs(Regions(key)) do
		local l, r, t, b = region:GetLeft(), region:GetRight(), region:GetTop(), region:GetBottom()
		if l and r and t and b then
			left, right = math.min(left or l, l), math.max(right or r, r)
			top, bottom = math.max(top or t, t), math.min(bottom or b, b)
		end
	end
	return left, right, top, bottom
end

-- Contour d'accent autour de l'élément choisi : un pixel d'écran, quel que soit l'agrandissement de la case
local function ShowHighlight()
	local left, right, top, bottom = Bounds(selected)
	local cellLeft, cellTop = cell:GetLeft(), cell:GetTop()
	if not (left and cellLeft and cellTop) then return highlight:Hide() end
	local pixel = highlight.border.size -- posé par FitCell
	highlight:ClearAllPoints()
	highlight:SetPoint("TOPLEFT", cell, "TOPLEFT", left - cellLeft - pixel, top - cellTop + pixel)
	highlight:SetSize(right - left + 2 * pixel, top - bottom + 2 * pixel)
	highlight.border:SetColor(UI.accent[1], UI.accent[2], UI.accent[3], 1)
	highlight:Show()
end

-- Point F (refonte des icônes, lot 5) : ce que l'élément choisi couvre sur la case, sinon le premier recouvrement
-- de la case ou un élément qui en sort (Z.PlacementOverlaps), écrit sous la case à la place de sa forme et entouré
-- de rouge sur la case d'exemple. Seuls les éléments affichés comptent : un élément décoché laisse sa place.
local OVERLAP_EDGE = { 1, 0.25, 0.25 }
local function ElementName(key)
	for _, element in ipairs(Z.placeElements) do
		if element[1] == key then return L[element[2]] end
	end
	return L["Carré de coin"] -- (« cornerTOPLEFT »... : les carrés de mes sorts en coin, Auras.lua)
end

-- Rend le texte de l'avertissement (nil : rien à dire) et les éléments à entourer
function Z.PlacementWarning(key)
	local found, outside = Z.PlacementOverlaps()
	local covered, first = {}, found[1]
	for _, pair in ipairs(found) do
		if pair[1] == key then covered[#covered + 1] = pair[2]
		elseif pair[2] == key then covered[#covered + 1] = pair[1] end
	end
	if #covered > 0 then
		local names = {}
		for index, other in ipairs(covered) do names[index] = ElementName(other) end
		return L["Couvre : %s"]:format(table.concat(names, ", ")), covered
	elseif first then
		return L["Se recouvrent : %s et %s"]:format(ElementName(first[1]), ElementName(first[2])), first
	elseif outside[1] then
		return L["Sort de la case : %s"]:format(ElementName(outside[1])), { outside[1] }
	end
	return nil, {}
end

local function ShowOverlaps()
	local text, marked = Z.PlacementWarning(selected)
	win.shape:SetShown(text == nil)
	win.warn:SetText(text or "")
	win.warn:SetShown(text ~= nil)
	local cellLeft, cellTop = cell:GetLeft(), cell:GetTop()
	local pixel = highlight.border.size
	local used = 0
	for _, key in ipairs(marked) do
		local left, right, top, bottom = Bounds(key)
		if left and cellLeft and cellTop then
			used = used + 1
			local mark = win.marks[used]
			if not mark then
				mark = CreateFrame("Frame", nil, cell)
				mark:SetFrameLevel(highlight:GetFrameLevel())
				mark.border = UI.Border(mark, 1)
				win.marks[used] = mark
			end
			mark.border:SetThickness(pixel)
			mark.border:SetColor(OVERLAP_EDGE[1], OVERLAP_EDGE[2], OVERLAP_EDGE[3], 1)
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", cell, "TOPLEFT", left - cellLeft - pixel, top - cellTop + pixel)
			mark:SetSize(right - left + 2 * pixel, top - bottom + 2 * pixel)
			mark:Show()
		end
	end
	for index = used + 1, #win.marks do win.marks[index]:Hide() end
end

local function ShapeName(id)
	for _, choice in ipairs(Z.choices.shape) do
		if choice[1] == id then return L[choice[2]] end
	end
	return id
end

-- Agrandissement de la case d'exemple : la plus grande qui tient dans la scène, proportions gardées, à
-- STAGE_MARGIN du bord le plus proche. width × height : le tour de tous les éléments (Z.PlacementOuter), pas
-- plus, car rien ne va plus loin.
local function StageScale(width, height)
	return math.min((STAGE_W - 2 * STAGE_MARGIN) / width, (STAGE_H - 2 * STAGE_MARGIN) / height)
end

-- La case, agrandie et posée pour que le tour de ses éléments soit au centre de la scène
local function FitCell(width, height)
	local outer = Z.PlacementOuter()
	local scale = StageScale(outer[2] - outer[1], outer[4] - outer[3])
	cell:SetScale(scale)
	highlight.border:SetThickness(1 / scale) -- le contour d'accent garde un pixel d'écran
	-- Décalage en pixels de la case (ceux de son échelle) : le centre du tour vient sur le centre de la scène
	cell:ClearAllPoints()
	cell:SetPoint("CENTER", stage, "CENTER", (width - outer[1] - outer[2]) / 2, (height - outer[3] - outer[4]) / 2)
end

-- Dessine la case d'exemple avec TOUS les éléments, même ceux masqués (en transparence) : on peut les placer
-- d'avance. Les vraies cases, le mode test et cette case passent par les mêmes fonctions de placement.
local function Draw()
	local db = Z.db
	local width, height = Z.CellSize()
	cell:SetSize(width, height)
	FitCell(width, height)
	cell.powerShown = db.manaBars ~= "OFF"
	cell.power:SetShown(cell.powerShown)
	Z.StyleButton(cell)

	cell.hp:SetMinMaxValues(0, 100)
	cell.hp:SetValue(68)
	cell.hp:SetStatusBarColor(Z.ClassColor(Z.class))
	cell.power:SetMinMaxValues(0, 100)
	cell.power:SetValue(60)
	cell.name:SetText(UnitName("player") or L["Joueur"])
	cell.name:SetTextColor(1, 1, 1)
	local mode = Z.TextMode(cell) -- « Vie et total » sans sa place : le pourcentage (point H)
	cell.text:SetText(mode == "PERCENT" and "68%" or mode == "CURRENT" and "2635" .. Z.TotalSep(cell) .. "3875" or "-1240")
	cell.text:SetTextColor(1, 1, 1)
	cell.role:SetAtlas("roleicon-tiny-healer")
	cell.role:Show()
	Z.PlaceLeader(cell) -- le chef ne se pose jamais sur l'icône de rôle (C24)
	Z.SetClassIcon(cell.class, Z.class or "PRIEST")
	SetRaidTargetIconTexture(cell.marker, 1)
	cell.marker:Show()
	cell.leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
	cell.leader:Show()
	Z.SampleCenter(cell, true) -- appel, rez, invocation, tour à tour
	cell.name:Show() -- masqué sur les vraies cases (Style), toujours là sur la case d'exemple
	cell.lowMana:SetAlpha(1)
	cell.lowMana:Show()

	-- Rangées entières, avec le nombre d'icônes réglé : c'est la rangée la plus longue qui reste dans la case
	local spells = Z.trackedSpells[Z.class] and Z.RowSpells() or { 139, 774 } -- (sans coin, buff unique ni défensif)
	for _, list in ipairs({ cell.hots, cell.hotBars, cell.debuffs }) do
		for _, region in ipairs(list) do region:Hide() end
	end
	-- Au bout de mes soins, la place de l'Âme affaiblie (prêtre), assombrie, puis celles des soins des autres
	-- soigneurs, bordées de gris
	local lockout = Z.LockoutCount(cell.rows) > 0 and C_Spell.GetSpellTexture(next(Z.lockoutIds))
	-- (une petite case retire ce qui ne tient pas : point E, Themes.lua)
	local slots, mine = Z.HotSlots(cell.rows), Z.HotCount(cell.rows)
	local otherFrom = slots - Z.OtherHotCount(cell.rows)
	for index = 1, slots do
		local other = index > otherFrom
		local locked = not other and index > mine
		if db.hotStyle == "BARS" then
			local bar = Z.HotBar(cell, index)
			local color = other and Z.OTHER_HOT_BAR or locked and Z.LOCKOUT_BAR or Z.BAR_COLORS[index] or Z.BAR_COLORS[1]
			bar:SetStatusBarColor(color[1], color[2], color[3])
			bar:SetMinMaxValues(0, 1)
			bar:SetValue(1 - (index - 1) * 0.2)
			bar:Show()
		elseif other then
			local icon = Z.HotIcon(cell, index)
			SampleIcon(icon, C_Spell.GetSpellTexture(Z.otherHots[(index - otherFrom - 1) % 2 + 1]))
			icon.border:SetColor(Z.OTHER_HOT_EDGE[1], Z.OTHER_HOT_EDGE[2], Z.OTHER_HOT_EDGE[3], 1)
		else
			local icon = Z.HotIcon(cell, index)
			local id = spells[index]
			if locked or id then
				SampleIcon(icon, locked and lockout or C_Spell.GetSpellTexture(id))
				if locked then Z.DarkenIcon(icon) end
			else -- place que mes sorts suivis ne remplissent pas : vide, jamais un sort montré deux fois (C65)
				SampleIcon(icon, nil)
				icon.texture:SetColorTexture(0, 0, 0, 0.45)
			end
		end
	end
	-- le premier à dissiper porte le badge de son type (point B)
	for index = 1, Z.DebuffSlots(cell.rows) do
		local icon = Z.DebuffIcon(cell, index, index <= select(2, Z.DebuffPlaces(cell.rows)))
		SampleIcon(icon, SAMPLE_ICONS.debuffs[(index - 1) % #SAMPLE_ICONS.debuffs + 1])
		Z.DispelBadge(icon, (index == 1 and Z.db.dispelIcon) and "Magic" or nil)
	end
	SampleIcon(Z.BigIcon(cell), SAMPLE_ICONS.big)
	-- Gros défensifs et contrôle : leur liseré de couleur, comme sur les vraies cases
	local function Edge(icon, color) icon.border:SetColor(color[1], color[2], color[3], 1) end
	for index = 1, Z.DefensiveCount() do
		local icon = Z.DefensiveIcon(cell, index)
		SampleIcon(icon, SAMPLE_ICONS.defensives[(index - 1) % #SAMPLE_ICONS.defensives + 1])
		Edge(icon, Z.DEFENSIVE_EDGE)
	end
	SampleIcon(Z.ControlIcon(cell), SAMPLE_ICONS.controls)
	Edge(cell.controlIcon, Z.CONTROL_EDGE)
	-- Mes buffs : seulement ceux à reposer, gris à bord rouge, comme sur les vraies cases (un buff posé ne se montre pas)
	-- mes buffs uniques en temps réel d'abord, en couleur, à leur place fixe (C33) ; puis ceux à reposer
	local uniques = 0
	if Z.UniqueLive() then
		for _, check in ipairs(Z.uniqueChecks) do
			if Z.BuffWatched(check) then
				uniques = uniques + 1
				SampleIcon(Z.BuffIcon(cell, uniques), check.icon)
			end
		end
	end
	local room, shown = Z.BuffRoom(cell, uniques), uniques -- la place de leur zone (points E et F)
	for index, texture in ipairs(Z.SampleBuffTextures()) do
		if index > room then break end
		shown = uniques + index
		local again = Z.BuffIcon(cell, shown)
		SampleIcon(again, texture)
		again.texture:SetDesaturated(true)
		again.border:SetColor(1, 0.2, 0.2, 1)
	end
	Z.HideBuffIcons(cell, shown + 1)
	cell.buffShown = shown

	-- Auras privées : le jeu les dessine lui-même, la case d'exemple montre deux points d'interrogation
	local holder, size = Z.PrivateHolder(cell)
	holder.sample = holder.sample or {}
	for index = 1, Z.PRIVATE_SLOTS do
		local sample = holder.sample[index] or holder:CreateTexture(nil, "ARTWORK")
		holder.sample[index] = sample
		sample:SetTexture(SAMPLE_ICONS.private)
		sample:SetSize(size, size)
		sample:ClearAllPoints()
		sample:SetPoint("LEFT", holder, "LEFT", (index - 1) * (size + 2), 0)
	end
	holder:SetAlpha(1) -- la transparence d'un élément masqué se pose sur les « ? » (Regions)
	holder:Show()

	local x, y = Z.Offset(selected)
	-- hors de la case : place fixe, les flèches et le glissement ne la déplacent pas (Z.PlacedOutside)
	local fixed = Z.PlacedOutside(selected)
	win.coords:SetText(fixed and L["Place fixe, hors de la case"] or L["Décalage : %d, %d"]:format(x, y))
	for _, arrow in ipairs({ win.left, win.up, win.down, win.right }) do
		arrow:SetEnabled(not fixed)
		arrow:SetAlpha(fixed and 0.4 or 1)
		arrow.tip = fixed and L["Hors de la case : place fixe, à droite de la case. Seule la taille se règle."] or L["Un pixel par clic, cinq avec Maj."]
	end
	-- Taille : les icônes seulement ; le nom, le texte de vie et les auras privées renvoient à leur réglage
	local sized = Z.CanSize(selected)
	for _, button in ipairs({ win.smaller, win.bigger, win.fill }) do
		button:SetEnabled(sized)
		button:SetAlpha(sized and 1 or 0.4)
	end
	if sized then
		win.size:SetText(L["Taille : %d %%"]:format(Z.GetElementSize(selected)))
	elseif selected == "hots" then
		win.size:SetText(L["Les barres fines prennent la place des icônes de mes soins."])
	else
		local setting = selected == "private" and "Taille des auras privées" or "Taille du texte"
		win.size:SetText(L["Taille : réglage « %s »"]:format(L[setting]))
	end
	win.shape:SetText(L["Forme : %s"]:format(ShapeName(db.shape)))
	-- Élément masqué : en transparence sur la case, grisé dans la liste, toujours plaçable
	for index, button in ipairs(win.list) do
		local shown = Z.ElementShown(button.key)
		-- l'icône de classe retirée d'une petite case (point E) : en transparence aussi, la case ne la montre pas
		local onCell = shown and not (button.key == "class" and Z.Retreated(cell.rows, "class"))
		for _, region in ipairs(Regions(button.key)) do region:SetAlpha(onCell and 1 or HIDDEN_ALPHA) end
		UI.SetTab(button, button.key == selected)
		button.label:SetAlpha(shown and 1 or 0.45)
		win.checks[index]:Update()
	end
	for _, check in ipairs(win.also) do check:Update() end
	ShowHighlight()
	ShowOverlaps()
end

-- Un changement fait dans l'éditeur : vraies cases, mode test et case d'exemple (Z:RefreshPlacement)
local function Changed()
	Z:Refresh()
end

local function Select(key)
	selected = key
	Draw()
end

-- Pousse l'élément choisi d'un pixel (Maj : 5 pixels). Au bord de la case, il s'arrête et le dit.
local function Nudge(dx, dy)
	if Z.PlacedOutside(selected) then return end -- (place fixe hors de la case : flèches au clavier aussi)
	local step = IsShiftKeyDown() and 5 or 1
	local x, y = Z.Offset(selected)
	Z.SetOffset(selected, x + dx * step, y + dy * step)
	Changed()
	local newX, newY = Z.Offset(selected)
	if newX == x and newY == y then win.coords:SetText(L["Au bord de la case : %d, %d"]:format(x, y)) end
end


-- Ce qui empêche l'élément de grandir encore (1.41.1) : un voisin à décocher, sinon la case elle-même
local BLOCKED = {
	ROLE = "Au plus grand : %d %%. L'icône de rôle bloque : décochez-la pour lui laisser sa place.",
	BUFF = "Au plus grand : %d %%. Mes buffs bloquent : décochez-les pour leur laisser la place.",
	HOTS = "Au plus grand : %d %%. Mes soins prennent l'autre moitié : décochez-les pour lui laisser la place.",
	DEBUFFS = "Au plus grand : %d %%. Les affaiblissements prennent l'autre moitié : décochez-les.",
	DEFENSIVES = "Au plus grand : %d %%. Le gros défensif bloque : décochez-le pour lui laisser la place.",
}
local function FullText(key, size)
	local row = Z.AuraRows()[key]
	local blocker = row and row.blocker
	if blocker and BLOCKED[blocker] then return L[BLOCKED[blocker]]:format(size) end
	return L["Au plus grand pour cette case : %d %%"]:format(size)
end
Z.PlacementFullText = FullText -- pour les tests

-- Plus grande taille utile d'un élément : la plus petite en % qui atteint la plus grande mesure possible sur la
-- case. Au-delà, rien ne grandirait : la taille enregistrée ne dépasse jamais ce que la case montre.
function Z.FillSize(key)
	if not Z.CanSize(key) then return nil end
	local limit = Z.limits.placement.size
	local old = Z.GetElementSize(key)
	local best, bestSize
	for size = limit[1], limit[2], limit[3] do
		Z.SetElementSize(key, size)
		local measure = Measure(key)
		if not best or measure > best then best, bestSize = measure, size end
	end
	Z.SetElementSize(key, old)
	return bestSize
end

-- « Remplir la place » : l'élément choisi prend sa plus grande taille utile et le message dit ce qui l'arrête
local function Fill()
	local size = Z.FillSize(selected)
	if not size then return end
	Z.SetElementSize(selected, size)
	Changed()
	win.size:SetText(FullText(selected, size))
end

-- Grandit (+1) ou rapetisse (-1) l'élément choisi de 10 %. Il s'arrête quand la case est pleine et le dit (une
-- taille qui ne gagne pas un pixel, par arrondi, n'arrête rien : on regarde si la plus grande taille gagnerait).
local function Resize(delta)
	if not Z.CanSize(selected) then return end
	local limit = Z.limits.placement.size
	local old, before = Z.GetElementSize(selected), Measure(selected)
	Z.SetElementSize(selected, old + delta * limit[3])
	local full = false
	if delta > 0 and Z.GetElementSize(selected) ~= old and Measure(selected) <= before then
		local wanted = Z.GetElementSize(selected)
		Z.SetElementSize(selected, limit[2])
		full = Measure(selected) <= before
		Z.SetElementSize(selected, full and old or wanted)
	end
	Changed()
	local size = Z.GetElementSize(selected)
	if full or (delta > 0 and size == old) then
		win.size:SetText(FullText(selected, size))
	elseif delta < 0 and size == old then
		win.size:SetText(L["Au plus petit : %d %%"]:format(size))
	end
end

-- L'élément sous la souris ; s'ils se recouvrent, le plus petit (une icône posée sur le nom)
local function ElementAt()
	local x, y = GetCursorPosition()
	local scale = cell:GetEffectiveScale()
	x, y = x / scale, y / scale
	local found, area
	for _, element in ipairs(Z.placeElements) do
		local left, right, top, bottom = Bounds(element[1])
		if left and x >= left and x <= right and y >= bottom and y <= top then
			local size = (right - left) * (top - bottom)
			if not area or size < area then found, area = element[1], size end
		end
	end
	return found
end

-- Glisser : la souris ne sert qu'à l'intérieur de la case d'exemple, et seulement pendant le glissement
local function Dragging()
	local x, y = GetCursorPosition()
	local scale = cell:GetEffectiveScale()
	local wantX = drag.offsetX + (x - drag.x) / scale
	local wantY = drag.offsetY + (y - drag.y) / scale
	local oldX, oldY = Z.Offset(drag.key)
	Z.SetOffset(drag.key, wantX, wantY)
	local newX, newY = Z.Offset(drag.key)
	if newX ~= oldX or newY ~= oldY then Draw() end
end

local function StopDrag()
	stage:SetScript("OnUpdate", nil)
	if drag then
		drag = nil
		Z:Refresh()
	end
end

local function StartDrag(_, button)
	if button ~= "LeftButton" then return end
	local key = ElementAt()
	if not key then return end
	Select(key)
	if Z.PlacedOutside(key) then return end -- (place fixe hors de la case : choisie, jamais déplacée)
	local x, y = GetCursorPosition()
	local offsetX, offsetY = Z.Offset(key)
	drag = { key = key, x = x, y = y, offsetX = offsetX, offsetY = offsetY }
	stage:SetScript("OnUpdate", Dragging)
end

local function Arrow(label, dx, dy)
	local button = UI.Button(win, L[label], 64, 22, function() Nudge(dx, dy) end)
	button.label:SetJustifyH("CENTER")
	button.tip = L["Un pixel par clic, cinq avec Maj."]
	return button
end

-- Case à cocher d'un élément ou de « Aussi sur la case » ; label : son nom (aucun devant la liste, le bouton suit)
local function Shown(get, set, tip, label)
	local check = UI.Check(win, label or "", get, set)
	check:SetSize(label and 180 or 22, label and 22 or 24)
	check.tip = L[tip]
	check:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	check:HookScript("OnLeave", function() GameTooltip:Hide() end)
	return check
end

local function BuildWindow()
	win = UI.Window("LyorunePlacement", L["Placement des éléments"], WIDTH, HEIGHT)
	win:SetFrameStrata("FULLSCREEN_DIALOG")
	win.beside = true -- à côté des options, sans les recouvrir
	tinsert(UISpecialFrames, "LyorunePlacement")
	win.Appeared = function() Z:RefreshPlacement() end -- éléments masqués : transparence reposée (C16)

	-- Liste des éléments, chacun avec sa case à cocher : le réglage des options qui le montre
	win.list, win.checks = {}, {}
	for index, element in ipairs(Z.placeElements) do
		local key = element[1]
		local check = Shown(function() return Z.ElementShown(key) end, function(on) Z.ShowElement(key, on) end,
			"Coché : affiché sur vos cases. Décoché : masqué, il garde sa place et sa taille pour son retour. Même réglage que dans les options.")
		check:SetPoint("TOPLEFT", 16, -48 - (index - 1) * ROW)
		win.checks[index] = check
		local button = UI.Button(win, L[element[2]], 162, 22, function(self) Select(self.key) end)
		button.key = key
		button:SetPoint("TOPLEFT", 40, -48 - (index - 1) * ROW)
		win.list[index] = button
	end

	-- Case d'exemple, agrandie, sur un fond
	stage = CreateFrame("Frame", nil, win)
	stage:SetSize(STAGE_W, STAGE_H)
	stage:SetPoint("TOPLEFT", 214, -48)
	stage:SetClipsChildren(true) -- en filet : rien ne déborde de la scène, ni sur la liste ni hors de la fenêtre
	stage.bg = UI.Paint(UI.Tex(stage, "BACKGROUND"), "panel")
	stage.bg:SetAllPoints()
	stage.border = UI.Paint(UI.Border(stage, 1), "line")
	stage:EnableMouse(true)
	stage:SetScript("OnMouseDown", StartDrag)
	stage:SetScript("OnMouseUp", StopDrag)
	stage:SetScript("OnHide", StopDrag)
	-- Molette : l'élément sous la souris (sinon celui choisi) grandit ou rapetisse
	stage:EnableMouseWheel(true)
	stage:SetScript("OnMouseWheel", function(_, delta)
		if drag then return end
		local key = ElementAt()
		if key and key ~= selected then Select(key) end
		Resize(delta > 0 and 1 or -1)
	end)

	cell = CreateFrame("Frame", nil, stage) -- posée par FitCell
	Z.BuildVisuals(cell)
	highlight = CreateFrame("Frame", nil, cell)
	highlight:SetFrameLevel(cell.over:GetFrameLevel() + 10)
	highlight.border = UI.Border(highlight, 1)
	highlight:Hide()
	win.cell, win.stage, win.highlight = cell, stage, highlight

	win.shape = UI.Label(win, 11, nil, "dim")
	win.shape:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -8)
	win.coords = UI.Label(win, 12, nil, "accent")
	win.coords:SetPoint("TOPRIGHT", stage, "BOTTOMRIGHT", 0, -8)
	-- un élément en couvre un autre : dit à la place de la forme (point F)
	win.warn = UI.Label(win, 11, nil, "gold")
	win.warn:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -8)
	win.warn:SetPoint("RIGHT", win.coords, "LEFT", -8, 0)
	win.warn:SetJustifyH("LEFT")
	win.warn:SetWordWrap(false)
	win.warn:Hide()
	win.marks = {}

	-- Flèches : un pixel, cinq avec Maj
	win.left = Arrow("Gauche", -1, 0)
	win.left:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -30)
	win.up = Arrow("Haut", 0, 1)
	win.up:SetPoint("LEFT", win.left, "RIGHT", 6, 0)
	win.down = Arrow("Bas", 0, -1)
	win.down:SetPoint("LEFT", win.up, "RIGHT", 6, 0)
	win.right = Arrow("Droite", 1, 0)
	win.right:SetPoint("LEFT", win.down, "RIGHT", 6, 0)

	-- Taille : 10 % par clic, ou la molette sur la case
	local function SizeButton(label, delta, tip)
		local button = UI.Button(win, label, 44, 22, function() Resize(delta) end)
		button.label:SetJustifyH("CENTER")
		button.tip = L[tip]
		return button
	end
	win.smaller = SizeButton("-", -1, "Plus petit : 10 % par clic, ou la molette sur la case.")
	win.smaller:SetPoint("TOPLEFT", win.left, "BOTTOMLEFT", 0, -8)
	win.bigger = SizeButton("+", 1, "Plus grand : 10 % par clic, ou la molette sur la case.")
	win.bigger:SetPoint("LEFT", win.smaller, "RIGHT", 6, 0)
	-- Taille, ou sur deux lignes ce qui empêche l'élément de grandir
	win.size = UI.Label(win, 11, nil, "accent")
	win.size:SetPoint("LEFT", win.bigger, "RIGHT", 10, 0)
	win.size:SetPoint("RIGHT", stage, "RIGHT", 0, 0)
	win.size:SetJustifyH("LEFT")
	win.size:SetMaxLines(2)

	win.reset = UI.Button(win, L["Remettre à sa place"], 172, 22, function()
		-- (place fixe hors de la case : la taille seulement, la place prise dans la case est gardée pour son retour)
		if not Z.PlacedOutside(selected) then Z.SetOffset(selected, 0, 0) end
		Z.SetElementSize(selected, 100)
		Changed()
	end)
	win.reset:SetPoint("TOPLEFT", win.smaller, "BOTTOMLEFT", 0, -8)
	win.reset.label:SetJustifyH("CENTER")
	win.reset.tip = L["Place et taille d'origine de cet élément."]
	-- Tous les éléments d'un coup : un second clic confirme (Options.lua)
	win.resetAll = Z.ArmedButton(win, "Tout remettre", "Confirmer", 172, function()
		Z.ResetPlacement()
		Changed()
	end)
	win.resetAll:SetHeight(22)
	win.resetAll:SetPoint("LEFT", win.reset, "RIGHT", 8, 0)
	win:HookScript("OnHide", win.resetAll.Disarm)
	win.resetAll.tip = L["Tous les éléments de cette forme de case reviennent à leur place et à leur taille d'origine."]

	win.showAll = UI.Button(win, L["Tout afficher"], 172, 22, Z.ShowAllElements)
	win.showAll:SetPoint("TOPLEFT", win.reset, "BOTTOMLEFT", 0, -8)
	win.showAll.label:SetJustifyH("CENTER")
	win.showAll.tip = L["Chaque élément masqué de la liste revient sur vos cases, à sa place et à sa taille d'avant."]
	win.fill = UI.Button(win, L["Remplir la place"], 172, 22, Fill)
	win.fill:SetPoint("LEFT", win.showAll, "RIGHT", 8, 0)
	win.fill.label:SetJustifyH("CENTER")
	win.fill.tip = L["L'élément choisi prend la plus grande taille qui tient sur la case. Un élément masqué laisse sa place aux autres."]

	-- Chaque personnage a ses placements (1.49.0) : ceux d'un autre personnage se copient d'un clic
	win.copy = UI.Button(win, L["Copier les placements de..."], 352, 22, function(self) Z.ChooseCopyPlacements(self) end)
	win.copy:SetPoint("TOPLEFT", win.showAll, "BOTTOMLEFT", 0, -8)
	win.copy.label:SetJustifyH("CENTER")
	win.copy.tip = L["Vos placements sont propres à ce personnage. Choisissez un autre de vos personnages (ou un ancien profil) : ses placements et ses tailles, pour toutes les formes de case, remplacent les vôtres."]

	-- Aussi sur la case : ce qui n'a pas de place à régler mais change la case, trois par ligne
	local also = UI.Label(win, 12, nil, "accent")
	also:SetPoint("TOPLEFT", 16, -LIST_END - 13)
	also:SetText(L["Aussi sur la case"])
	win.also = {}
	for index, item in ipairs(Z.alsoOnCell) do
		local spec = item[1]
		local check = Shown(function() return Z.SettingShown(spec) end, function(on) Z.ShowSetting(spec, on) end,
			"Même réglage que dans les options.", L[item[2]])
		check:SetPoint("TOPLEFT", 16 + ((index - 1) % 3) * 184, -LIST_END - 33 - math.floor((index - 1) / 3) * 22)
		win.also[index] = check
	end

	local note = UI.Label(win, 11, nil, "dim")
	note:SetPoint("TOPLEFT", 16, -LIST_END - 85)
	note:SetPoint("RIGHT", -16, 0)
	note:SetJustifyH("LEFT")
	note:SetSpacing(3)
	note:SetText(L["Glissez un élément sur la case, ou choisissez-le dans la liste et poussez-le avec les flèches (Maj : 5 pixels). La molette sur une icône, ou « - » et « + », change sa taille. Rien ne sort de la case. Chaque personnage et chaque forme de case gardent leurs propres placements. Un élément décoché est masqué sur vos cases et laisse sa place aux autres : il reste ici en transparence, prêt à revenir."])


	win:HookScript("OnShow", Draw)
	win.StageScale, win.STAGE_MARGIN = StageScale, STAGE_MARGIN -- pour les tests
end

-- « Copier les placements de... » : la liste de mes autres personnages qui ont placé un élément
function Z.ChooseCopyPlacements(button)
	local names = Z.PlacementCharacters()
	if #names == 0 then
		win.size:SetText(L["Aucun autre de vos personnages n'a encore placé d'élément."])
		return
	end
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(button, function(_, root)
		root:CreateTitle(L["Remplacer mes placements par ceux de :"])
		for _, name in ipairs(names) do
			root:CreateButton(name, function()
				if not Z.CopyPlacements(name) then return end
				Changed()
				win.size:SetText(L["Placements de %s copiés."]:format(name))
			end)
		end
	end)
end

-- Rappelée alors qu'elle est ouverte, la fenêtre passe devant sans se fermer (OnShow la dessine)
function Z:OpenPlacement()
	if not win then BuildWindow() end
	UI.Reopen(win)
	win:Raise()
end

-- Appelé après chaque changement d'option : la case d'exemple suit la forme, le thème et les tailles
function Z:RefreshPlacement()
	if win and win:IsShown() and not drag then Draw() end
end

-- Pour les tests
function Z:PlacementWindow()
	return win
end
