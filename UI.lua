-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - UI.lua : le style visuel et les petits éléments d'interface (boutons, cases, fenêtres).
-- Tout est dessiné avec les éléments natifs du jeu : rien de plus léger.

local _, Z = ...
local UI = {}
Z.UI = UI
local L = Z.L

local WHITE = "Interface\\Buttons\\WHITE8X8"
UI.WHITE = WHITE

-- Palette des fenêtres de Lyorune (options, visite guidée, petites fenêtres). Jamais celle des cases de soin.
-- Ces tables sont remplies par UI.ApplySkin() selon le thème de fenêtre choisi, et modifiées sur place :
-- un élément qui lit UI.accent au moment d'un survol suit donc le thème sans rien faire de plus.
UI.accent = {}  -- couleur d'accent (titres, valeurs, survol)
UI.gold   = {}  -- second accent (runes, séparateurs)
UI.bg     = {}  -- fond des fenêtres
UI.panel  = {}  -- fond des boutons et des champs
UI.side   = {}  -- fond des colonnes de côté (barre latérale, case témoin) : un ton à part de la page
UI.line   = {}  -- traits et bordures discrètes
UI.edge   = {}  -- cadre des fenêtres
UI.text   = {}  -- texte
UI.dim    = {}  -- texte secondaire
UI.btext  = {}  -- texte des boutons
UI.ROLES = { "accent", "gold", "bg", "side", "panel", "line", "edge", "text", "dim", "btext" }
-- Encre des pages de parchemin (refonte des options, lot 6b) : mêmes rôles, remplis par UI.ApplySkin quand le thème
-- a des pages (tex.page, MMORPG). Elle colore ce qui est posé dans une zone d'encre (UI.InkZone).
UI.ink = {}
for _, role in ipairs(UI.ROLES) do UI.ink[role] = {} end

-- Couleur fixe des cadres de soin (étiquettes « Groupe N », infobulle des clics) : hors thème de fenêtre
UI.frameAccent = { 0.20, 0.87, 0.53 }

-- LibSharedMedia est facultatif : s'il est installé (ElvUI, SharedMedia...), ses textures sont proposées.
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)

local builtinTextures = {
	{ "Lyorune", WHITE },
	{ "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar" },
	{ "Raid", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
}

-- Chaque nom une seule fois : LibSharedMedia a aussi sa « Blizzard », un doublon bloquerait le tour des choix
function UI.TextureList()
	local list, seen = {}, {}
	local function add(name)
		if not seen[name] then seen[name] = true list[#list + 1] = name end
	end
	for _, entry in ipairs(builtinTextures) do add(entry[1]) end
	if LSM then
		for _, name in ipairs(LSM:List("statusbar")) do add(name) end
	end
	return list
end

-- Texture inconnue (addon désinstallé) : celle du thème, comme l'affiche la ligne « Texture des barres »
function UI.BarTexture()
	local wanted = Z.db.texture
	if wanted == "THEME" then return Z:Theme().texture end
	for _, entry in ipairs(builtinTextures) do
		if entry[1] == wanted then return entry[2] end
	end
	return (LSM and LSM:Fetch("statusbar", wanted, true)) or Z:Theme().texture
end

function UI.Font()
	return Z.FontFor()
end

----------------------------------------------------------------------------------------------------
-- Thèmes des fenêtres : Moderne, Classique, MMORPG, Noël, thèmes de classe (réglage « windowTheme »)
-- Chaque thème donne une couleur par rôle, la police des titres, le cadre et les couleurs des runes.
-- Les cases de soin ne sont jamais concernées : seuls les éléments notés avec UI.Paint sont repeints.
----------------------------------------------------------------------------------------------------
-- Un thème complet = un ensemble cohérent : cadre de fenêtre, boutons, cases à cocher, rubriques et runes.
--   kit       : famille des éléments (MODERN plat et net, CLASSIC textures du jeu, MMO pierre et or)
--   headFont  : police des titres de rubrique (la police décorative est réservée aux titres)
--   L'en-tête des fenêtres (logo, nom, version) garde la même police et la même taille dans tous les thèmes.
-- Lisibilité (guides d'accessibilité des jeux) : aucun fond noir pur, gris très foncé à la place, trois tons
-- pour séparer les plans (page, colonnes de côté, boutons et champs), texte blanc cassé, contraste du texte
-- 4,5:1 au moins (7:1 en contraste élevé) sans être poussé au maximum. Les cases de soin ne sont pas concernées.
--   side, sideAlpha : fond des colonnes de côté, posé sur celui de la fenêtre (voile léger sur un cadre du jeu)
--   tex       : images du thème (la famille dit comment s'en servir, le thème dit lesquelles). Images de Lyorune
--               dessinées par outils/habillage.py et découpées en 9 (marge SLICE), ou textures du jeu :
--     plate, plateDown : bouton au repos et enfoncé (MMO) ; button, buttonDown, buttonLight : bouton du jeu (CLASSIC)
--     tab, tabActive : onglet ; field : champ creusé ; box : case à cocher ; check : sa coche (sans elle : une rune)
--     backdrop  : fond et bordure du jeu de la fenêtre (bgFile, edgeFile...) ; un fond seul se pose en mosaïque
--     frame     : bordure de fenêtre dessinée, { file, margins = { gauche, haut, droite, bas } }, ou celle du jeu
--                 { atlas } (découpée par le jeu, jamais teinte ; sans elle, aucune bordure dessinée)
--     tabAtlas  : { onglet, onglet actif } du jeu (atlas), à la place de tab et tabActive s'il existe
--     witness   : cadre de la case témoin et du faux groupe, { file, margins, outset = { g, h, d, b } } (sinon un trait),
--                 ou { atlas, outset, dark = fond sombre opaque sous la case }
--     metal     : cadre du jeu par le nom de sa mise en page, { portrait = fenêtre à logo, plain = les autres,
--                 bare = cadre seul, sans barre de titre } ; plainBackdrop prend la place de backdrop si le jeu n'a
--                 plus ces mises en page
--     page      : pages de parchemin (atlas du jeu) { left, right, ribbon, top, bottom }, voir UI.PageArt
--     divider   : trait du jeu (atlas) à la place du trait à rune des séparateurs (UI.Divider)
--     scene     : paysage du jeu derrière toute la fenêtre, { atlas, focus = hauteur gardée en vue, de 0 à 1 }
--     garland   : guirlande sous la barre du cadre de métal, { atlas, crop, ratio = largeur / hauteur du morceau,
--                 height } ; crop = { gauche, haut, droite, bas } en fractions de l'atlas (UI.AtlasCrop)
--     figures   : personnages posés sur un rebord libre, { side = bas de la barre latérale, witness = pied de la
--                 colonne de la case témoin } ; chacun { atlas, crop, width, height } (UI.Figure)
--   ink    : couleurs de l'encre écrite sur ces pages, par rôle (UI.InkZone)
--     gameTabs  : onglets du haut du jeu (atlas uiframe-tab-*) pour les onglets de partie (UI.Tab) ; les autres
--                 boutons à bascule (UI.SetTab) gardent tab et tabActive
--   plateAlpha : opacité de la plaque de lecture (0,55 sans elle), plus forte sur un paysage clair
--   texTint   : { r, g, b }, teinte posée en jeu sur le fond, le cadre et la case témoin dessinés en gris neutres
--               (prêtre : blanc-or pour la Lumière, mauve pour l'Ombre, sur les mêmes images)
--   motes     : "SNOW", les particules de l'en-tête tombent en se balançant au lieu de monter
--   runeGlows : une couleur par rune pour la lueur de l'inscription (à tour de rôle), à la place de runeGlow
--   runeStyle : matière des runes de la barre latérale et des angles (UI.RuneMatter) : "RELIEF", "GRAVURE", "HALO"
--   sideMark  : marque du chapitre ouvert, à la place de sa bordure : { role, bar = pixels du trait à gauche,
--               glow = opacité de la lueur qui part de la gauche } (l'un, l'autre ou les deux)
--   class     : classe du thème (nom interne : DRUID...), dont l'emblème s'allume sur la case témoin
--   sideFont  : "STANDARD", les noms des chapitres gardent la police du jeu (sinon : celle des titres, en MMORPG)
--   sideFade  : { r, g, b, a }, la barre latérale descend vers cette couleur (dégradé vertical par-dessus son fond)
--   sideGlint : { r, g, b, a }, reflet de cette couleur le long du bord droit de la barre latérale
--   paint     : peinture de la classe que le jeu montre derrière ses talents (lot 7a) : { atlas, tree = volet montré
--               d'office (1 à 3, l'arbre de soin), focus = { { x, y } par volet } : point à garder en vue, de 0 à 1
--               (x dans la barre latérale, y dans le bandeau de l'en-tête) } ; « Ma classe » montre le volet de
--               l'arbre le plus rempli du personnage (Z.MyTalentTree, Roles.lua)
--   sigil     : blason d'or de la classe (atlas du jeu), en filigrane sous la page et au coin de la case témoin
--   btextStyle : "GRAVURE", le texte des boutons paraît creusé (son ombre passe au-dessus) ; sans lui, l'ombre portée
--               habituelle le montre en relief (l'ombre en bas à droite, comme les runes en relief)
local MEDIA = "Interface\\AddOns\\Lyorune\\Media\\"
-- Textures du jeu lui-même (présentes sur Forever) pour les thèmes Classique et MMORPG
local GAME = {
	dialogBg = "Interface\\DialogFrame\\UI-DialogBox-Background",
	dialogEdge = "Interface\\DialogFrame\\UI-DialogBox-Border",
	goldEdge = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
	rock = "Interface\\FrameGeneral\\UI-Background-Rock",
	button = "Interface\\Buttons\\UI-Panel-Button-Up",
	buttonDown = "Interface\\Buttons\\UI-Panel-Button-Down",
	buttonHighlight = "Interface\\Buttons\\UI-Panel-Button-Highlight",
	checkBox = "Interface\\Buttons\\UI-CheckBox-Up",
	check = "Interface\\Buttons\\UI-CheckBox-Check",
	arrow = "Interface\\ChatFrame\\ChatFrameExpandArrow", -- petite flèche vers la droite (sous-menus du jeu)
}
UI.GAME = GAME
UI.skins = {
	MODERN = { -- net, gris ardoise ; l'or du logo pour les choix, le givre aux runes seulement (refonte des options,
		-- lot 2 : plus de bleu vif sur l'ardoise) ; angles arrondis, éléments plats
		accent = { 0.93, 0.75, 0.35 }, gold = { 0.93, 0.75, 0.35 },
		bg = { 0.09, 0.10, 0.12 }, side = { 0.12, 0.13, 0.16 }, panel = { 0.17, 0.18, 0.22 },
		line = { 0.26, 0.29, 0.36 }, edge = { 0.30, 0.34, 0.42 },
		text = { 0.88, 0.90, 0.93 }, dim = { 0.66, 0.70, 0.76 }, btext = { 0.88, 0.90, 0.93 },
		bgAlpha = 0.92, sideAlpha = 0.9, kit = "MODERN", headFont = "STANDARD", headSize = 13, inner = 1,
		runeBase = { 0.62, 0.84, 1.00 }, runeGlow = { 0.80, 0.93, 1.00 }, tex = {},
	},
	CLASSIC = { -- les fenêtres du jeu : cadre de métal à portrait, pierre, boutons rouges, onglets et cases du jeu
		accent = { 1.00, 0.82, 0.00 }, gold = { 1.00, 0.82, 0.00 },
		bg = { 0.10, 0.10, 0.10 }, side = { 0.16, 0.16, 0.16 }, panel = { 0.16, 0.16, 0.16 },
		line = { 0.34, 0.34, 0.34 }, edge = { 1, 1, 1 },
		text = { 0.95, 0.95, 0.95 }, dim = { 0.72, 0.72, 0.72 }, btext = { 1.00, 0.82, 0.00 },
		bgAlpha = 1, sideAlpha = 0.4, kit = "CLASSIC", headFont = "Fonts\\FRIZQT__.TTF", headSize = 13, inner = 7,
		runeBase = { 0.93, 0.75, 0.35 }, runeGlow = { 1.00, 0.90, 0.60 },
		tex = {
			button = GAME.button, buttonDown = GAME.buttonDown, buttonLight = GAME.buttonHighlight,
			box = GAME.checkBox, check = GAME.check, gameTabs = true,
			-- boutons à bascule (groupes de raid, liste du placement...) : l'onglet dessiné, à bords découpés en 9
			tab = MEDIA .. "ThemeClassiqueOnglet", tabActive = MEDIA .. "ThemeClassiqueOngletActif",
			field = MEDIA .. "ThemeClassiqueChamp",
			-- Cadre de métal : la mise en page du jeu (Blizzard_SharedXML, NineSliceLayouts.lua) sans portrait, en métal
			-- fin sur les quatre côtés (thin : le bas retourné en haut), sans barre de titre (bare) : logo, nom et
			-- version à leur place de toujours (maquette, s29 : l'anneau du portrait rapetissait le logo) ; la croix
			-- rouge du jeu dans l'en-tête (cross)
			metal = { portrait = "ButtonFrameTemplateNoPortrait", plain = "ButtonFrameTemplateNoPortrait", thin = true,
				bare = true, cross = true },
			backdrop = { bgFile = GAME.rock, tile = true, tileSize = 256,
				insets = { left = 2, right = 2, top = 2, bottom = 2 } },
			-- Sans les mises en page du jeu (version qui les retirerait) : la boîte de dialogue du jeu, comme avant
			plainBackdrop = { bgFile = GAME.dialogBg, edgeFile = GAME.dialogEdge, tile = true, tileSize = 32, edgeSize = 24,
				insets = { left = 6, right = 6, top = 6, bottom = 6 } },
		},
	},
	MMO = { -- grimoire : cadre de métal à diamants du jeu sur la pierre, pages du livre de sorts écrites à l'encre
		-- brune, ruban dans la pliure, plaques dorées, braise (refonte des options, lot 6b)
		accent = { 1.00, 0.78, 0.30 }, gold = { 1.00, 0.78, 0.30 },
		bg = { 0.10, 0.085, 0.07 }, side = { 0.15, 0.12, 0.09 }, panel = { 0.18, 0.14, 0.10 },
		line = { 0.55, 0.42, 0.20 }, edge = { 1, 1, 1 },
		text = { 0.96, 0.92, 0.84 }, dim = { 0.76, 0.70, 0.60 }, btext = { 1.00, 0.88, 0.62 },
		bgAlpha = 1, sideAlpha = 0.5, kit = "MMO", headFont = "Fonts\\MORPHEUS.TTF", headSize = 15, inner = 18,
		runeBase = { 1.00, 0.78, 0.30 }, runeGlow = { 1.00, 0.50, 0.15 }, sparks = true,
		-- Encre des pages : brun pour le texte, rouge sombre pour les titres et les choix, or bruni pour les runes ; champs
		-- en creux clair. Les rôles absents gardent la couleur du thème (texte des plaques). Gris et rouge assez foncés
		-- pour se lire sur le parchemin (retour d'essai du 05/12/2026 : phrases et titres trop pâles). Encres de la maquette
		-- (10m2) : texte #22160a, gris #3b2a14, titres et choix #5a1508, or bruni #5e3c06.
		ink = {
			text = { 0.133, 0.086, 0.039 }, dim = { 0.231, 0.165, 0.078 }, accent = { 0.353, 0.082, 0.031 }, gold = { 0.369, 0.235, 0.024 },
			line = { 0.36, 0.24, 0.10 }, edge = { 0.36, 0.24, 0.10 }, panel = { 0.93, 0.87, 0.72 },
		},
		tex = {
			plate = MEDIA .. "ThemeMMOPlaque", plateDown = MEDIA .. "ThemeMMOPlaqueClic",
			tab = MEDIA .. "ThemeMMOOnglet", tabActive = MEDIA .. "ThemeMMOOngletActif",
			field = MEDIA .. "ThemeMMOChamp", box = MEDIA .. "ThemeMMOCase",
			-- Cadre de métal à diamants : la mise en page « Dialog » du jeu (Blizzard_SharedXML, NineSliceLayouts.lua),
			-- sans barre de titre (bare : l'en-tête garde sa place) ; pierre à 6 pixels du bord, comme la fenêtre de
			-- signalement du jeu (ReportFrameShared.xml). Son bord du bas est peint de 9,5 à 24 pixels du bord
			-- (_ui-frame-diamondmetal-edgebottom-2x, 64 de haut) : foot relève d'autant le pied des options, posé dessus
			metal = { portrait = "Dialog", plain = "Dialog", bare = true, foot = 22 },
			backdrop = { bgFile = GAME.rock, tile = true, tileSize = 128, insets = { left = 6, right = 6, top = 6, bottom = 6 } },
			-- Sans la mise en page du jeu : bordure dorée de boîte de dialogue, comme avant
			plainBackdrop = { bgFile = GAME.rock, edgeFile = GAME.goldEdge, tile = true, tileSize = 128, edgeSize = 24,
				insets = { left = 6, right = 6, top = 6, bottom = 6 } },
			-- Pages du livre de sorts du jeu (Blizzard_PlayerSpells, SpellBookTemplates.xml) : la gauche sous la page
			-- d'un chapitre, la droite sous la case témoin, le ruban dans la pliure. Rien ne s'écrit sur leurs
			-- ornements : top = place laissée en haut de la page droite, bottom = au bas de la page gauche.
			page = { left = "spellbook-background-evergreen-left", right = "spellbook-background-evergreen-right",
				ribbon = "spellbook-background-evergreen-ribbon", top = 34, bottom = 44 },
			-- Case témoin et faux groupe sur fond sombre, dans le cadre du journal de quêtes, qui déborde comme dans
			-- le jeu (QuestMapFrame.xml, QuestLogBorderFrameTemplate)
			witness = { atlas = "QuestLog-frame", outset = { 3, 7, 3, 6 }, dark = true },
			-- Trait du journal de quêtes du jeu (QuestMapFrame.xml) sous les titres de rubrique et au-dessus de « À quoi
			-- ça sert » (UI.Divider)
			divider = "QuestLog-frame-devider",
		},
	},
	WINTER = { -- Noël, une nuit du Voile d'hiver (refonte des options, lot 8) : forêt de sapins enneigée du jeu
		-- derrière toute la fenêtre, cadre de métal argenté du jeu, guirlande à nœuds rouges sous sa barre, vitre de nuit
		-- pour lire, bonshommes de neige sur des rebords libres, neige qui tombe ; bleu nuit (rouge clair pour l'accent :
		-- il reste lisible à 7:1 quand le contraste élevé passe par-dessus)
		accent = { 1.00, 0.66, 0.58 }, gold = { 0.98, 0.82, 0.45 },
		bg = { 0.05, 0.08, 0.13 }, side = { 0.07, 0.11, 0.18 }, panel = { 0.11, 0.16, 0.25 },
		line = { 0.30, 0.40, 0.54 }, edge = { 1, 1, 1 },
		text = { 0.95, 0.96, 0.98 }, dim = { 0.74, 0.80, 0.88 }, btext = { 0.98, 0.95, 0.90 },
		-- La forêt se voit dans l'en-tête et le pied, à peine sous les colonnes ; la vitre de lecture la couvre presque
		bgAlpha = 0.45, sideAlpha = 0.75, plateAlpha = 0.85,
		kit = "MMO", headFont = "Fonts\\MORPHEUS.TTF", headSize = 15, inner = 7,
		runeBase = { 0.92, 0.95, 1.00 }, runeGlow = { 0.80, 0.92, 1.00 }, sparks = true, motes = "SNOW",
		runeGlows = { { 0.97, 0.36, 0.33 }, { 0.98, 0.82, 0.45 }, { 0.45, 0.88, 0.55 } }, -- rouge, or, vert
		tex = {
			-- Plaques, onglets, champs et cases dessinés par outils/habillage.py
			plate = MEDIA .. "ThemeNoelPlaque", plateDown = MEDIA .. "ThemeNoelPlaqueClic",
			tab = MEDIA .. "ThemeNoelOnglet", tabActive = MEDIA .. "ThemeNoelOngletActif",
			field = MEDIA .. "ThemeNoelChamp", box = MEDIA .. "ThemeNoelCase",
			-- Cadre de métal du jeu, sans l'anneau du portrait (retour en jeu du 07/12, même défaut que le Classique :
			-- le logo y paraissait minuscule et l'anneau débordait du coin) ; logo, titre et croix dans la barre
			metal = { portrait = "ButtonFrameTemplateNoPortrait", plain = "ButtonFrameTemplateNoPortrait" },
			-- Sans les mises en page du jeu : bordure de boîte de dialogue autour de la forêt
			plainBackdrop = { edgeFile = GAME.dialogEdge, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } },
			-- Forêt enneigée de nuit (boutique du jeu, 1612 × 914), recadrée sans déformation, le haut des sapins en vue
			scene = { atlas = "shop-bg-environment-snow", focus = 0.34 },
			-- Morceaux d'atlas (fractions de l'image : gauche, haut, droite, bas ; mesurés sur l'image du jeu, 801 × 161
			-- et 527 × 171) : la bande de guirlande seule, et les bonshommes coupés au ras de leur congère
			snowdrift = "perks-theme-winterveil-tp-topbig", -- congère posée sur Nouveautés (UI.Snowdrift)
			garland = { atlas = "perks-theme-winterveil-tl-top", crop = { 0.06617, 0.28571, 0.99750, 0.45963 }, ratio = 746 / 28, height = 16 },
			figures = {
				side = { atlas = "perks-theme-winterveil-tl-top", crop = { 0.49938, 0.45963, 0.72409, 0.85093 }, width = 126, height = 44 },
				witness = { atlas = "perks-theme-winterveil-tp-bottombig", crop = { 0.60152, 0.13450, 1, 0.69006 }, width = 80, height = 36 },
			},
		},
	},
}
-- Discipline, Sacré, Ombre (le château sous l'orage) : volets du prêtre, pour la Lumière et pour l'Ombre
local PRIEST_FOCUS = { { 0.50, 0.40 }, { 0.50, 0.36 }, { 0.40, 0.34 } }
-- Thèmes de classe (étape 48), de la famille MMORPG, chacun avec ses couleurs (accent 7:1 sur les gris du contraste
-- élevé, qui le garde), la matière de ses runes, la marque du chapitre ouvert et l'emblème de sa classe. Un thème
-- sans images ni police à lui prend celles de MMORPG. « Ma classe » : Z.classSkin (Data.lua).
local function ClassSkin(class, skin)
	skin.class, skin.edge, skin.bgAlpha, skin.sideAlpha, skin.kit = class, { 1, 1, 1 }, 0.78, 0.5, "MMO"
	skin.headFont, skin.headSize = skin.headFont or "Fonts\\MORPHEUS.TTF", skin.headSize or 15
	skin.sparks, skin.inner = true, skin.inner or 13
	if not skin.tex then skin.tex, skin.ink = UI.skins.MMO.tex, skin.ink or UI.skins.MMO.ink end
	return skin
end
UI.ClassSkin = ClassSkin -- pour un thème de classe ajouté plus tard (et les essais hors jeu)
-- Les images d'un thème habillé (outils/habillage.py), avec les découpes et le débord qu'il y note ; « shared » :
-- le fond et la case témoin sont ceux d'un autre thème (l'Ombre reprend ceux du prêtre, teints autrement). Cadre et
-- onglets : ceux des talents du jeu (Blizzard_ClassTalentsFrame.xml de Camelot), les mêmes pour chaque classe.
-- Le test « image absente de Media » lit les noms passés ici : ils restent écrits en clair à l'appel.
local function Dressed(name, witness, outset, shared)
	local path = ("%sTheme%s"):format(MEDIA, name)
	local base = shared and ("%sTheme%s"):format(MEDIA, shared) or path
	return {
		plate = path .. "Plaque", plateDown = path .. "PlaqueClic", tab = path .. "Onglet", tabActive = path .. "OngletActif",
		field = path .. "Champ", box = path .. "Case",
		tabAtlas = { "Talents-Tabs-c60", "Talents-Tabs-glow-c60" },
		backdrop = { bgFile = base .. "Fond", tile = true, tileSize = 128 },
		frame = { atlas = "Talents-inner-frame-c60" },
		witness = { file = base .. "Temoin", margins = { witness, witness, witness, witness }, outset = { outset, outset, outset, outset } },
	}
end
UI.skins.DRUID = ClassSkin("DRUID", { -- Songe d'émeraude : écorce, mousse et pousses, sans éclat
	accent = { 0.58, 0.86, 0.46 }, gold = { 0.88, 0.74, 0.45 },
	bg = { 0.08, 0.09, 0.06 }, side = { 0.11, 0.13, 0.08 }, panel = { 0.15, 0.17, 0.11 }, line = { 0.33, 0.40, 0.24 },
	text = { 0.92, 0.93, 0.86 }, dim = { 0.70, 0.74, 0.62 }, btext = { 0.95, 0.90, 0.74 },
	runeBase = { 0.54, 0.74, 0.44 }, runeGlow = { 0.72, 1.00, 0.56 },
	runeStyle = "GRAVURE", sideMark = { role = "accent", glow = 0.18 }, -- lueur verte douce, sans trait
	headFont = "Fonts\\FRIZQT__.TTF", headSize = 14, -- sobre, jamais « médiéval lourd »
	sideFade = { 0.03, 0.10, 0.04, 0.6 }, -- la barre latérale descend vers un vert plus profond
	tex = Dressed("Druide", 20, 4), -- ronces de la case témoin : découpe 20 (les épines ne tiennent pas dans 16)
	-- Équilibre, Farouche, Restauration (la cascade)
	paint = { atlas = "talent-background-druid", tree = 3, focus = { { 0.30, 0.30 }, { 0.40, 0.30 }, { 0.45, 0.38 } } },
	sigil = "talents-animations-class-druid",
})
UI.skins.PRIEST = ClassSkin("PRIEST", { -- Lumière et Ombre, la Lumière : lumière prismatique, filets de vitrail, or pâle
	accent = { 0.96, 0.88, 0.62 }, gold = { 1.00, 0.86, 0.50 },
	bg = { 0.10, 0.10, 0.11 }, side = { 0.14, 0.14, 0.15 }, panel = { 0.19, 0.19, 0.20 }, line = { 0.40, 0.38, 0.33 },
	text = { 0.95, 0.94, 0.90 }, dim = { 0.74, 0.73, 0.70 }, btext = { 0.98, 0.96, 0.90 },
	runeBase = { 0.98, 0.92, 0.70 }, runeGlow = { 1.00, 0.97, 0.85 },
	runeStyle = "HALO", sideMark = { role = "gold", glow = 0.20 }, -- halo doré diffus, sans trait
	headFont = "Fonts\\K_PAGETEXT.TTF", headSize = 15, -- police des livres du jeu, fine, à empattements
	texTint = { 1.00, 0.93, 0.76 }, -- fond et case témoin voilés de blanc-or (le cadre du jeu reste tel quel)
	tex = Dressed("Pretre", 12, 4), -- case témoin : filet de vitrail et halo doux, qui déborde de 4 pixels
	paint = { atlas = "talent-background-priest", tree = 2, focus = PRIEST_FOCUS },
	sigil = "talents-animations-class-priest",
})
UI.skins.SHADOW = ClassSkin("PRIEST", { -- Prêtre (Ombre) : violet du Vide
	accent = { 0.84, 0.70, 1.00 }, gold = { 0.93, 0.80, 0.55 },
	bg = { 0.08, 0.06, 0.11 }, side = { 0.12, 0.09, 0.16 }, panel = { 0.16, 0.12, 0.21 }, line = { 0.36, 0.28, 0.48 },
	text = { 0.93, 0.91, 0.96 }, dim = { 0.72, 0.68, 0.80 }, btext = { 0.95, 0.92, 0.98 },
	runeBase = { 0.72, 0.54, 0.96 }, runeGlow = { 0.86, 0.62, 1.00 },
	runeStyle = "HALO", sideMark = { role = "accent", glow = 0.20 }, -- lueur mauve, sans trait
	headFont = "Fonts\\K_PAGETEXT.TTF", headSize = 15,
	texTint = { 0.74, 0.58, 1.00 }, -- les filets du prêtre, teints de mauve
	tex = Dressed("Ombre", 12, 4, "Pretre"), -- nacre violette au liseré d'argent ; fond et case du prêtre
	paint = { atlas = "talent-background-priest", tree = 3, focus = PRIEST_FOCUS },
	sigil = "talents-animations-class-priest",
})
UI.skins.PALADIN = ClassSkin("PALADIN", { -- Lumière incarnée : or chaud, acier bleuté
	accent = { 1.00, 0.80, 0.36 }, gold = { 1.00, 0.84, 0.42 },
	bg = { 0.10, 0.09, 0.08 }, side = { 0.15, 0.12, 0.09 }, panel = { 0.19, 0.16, 0.12 }, line = { 0.42, 0.50, 0.60 },
	text = { 0.96, 0.93, 0.86 }, dim = { 0.76, 0.72, 0.64 }, btext = { 1.00, 0.92, 0.72 },
	runeBase = { 1.00, 0.80, 0.34 }, runeGlow = { 1.00, 0.93, 0.62 },
	runeStyle = "RELIEF", sideMark = { role = "gold", bar = 3, glow = 0.14 }, -- lame de lumière : trait or plein
	headFont = "Fonts\\NIM_____.TTF", headSize = 15, -- droite, comme gravée ; aussi aux noms des chapitres
	sideGlint = { 1.00, 0.84, 0.42, 0.18 }, -- reflet doré le long du bord droit de la barre latérale
	tex = Dressed("Paladin", 12, 4), -- case témoin : découpe 12, débord de 4 pixels
	-- Sacré (la cathédrale), Protection, Vindicte
	paint = { atlas = "talent-background-paladin", tree = 1, focus = { { 0.50, 0.44 }, { 0.35, 0.40 }, { 0.50, 0.62 } } },
	sigil = "talents-animations-class-paladin",
})
UI.skins.SHAMAN = ClassSkin("SHAMAN", { -- Les Quatre Éléments : bois, pierre brute et l'eau de la Restauration
	accent = { 0.50, 0.80, 1.00 }, gold = { 0.90, 0.76, 0.46 },
	bg = { 0.09, 0.09, 0.10 }, side = { 0.13, 0.11, 0.09 }, panel = { 0.17, 0.15, 0.13 }, line = { 0.38, 0.34, 0.28 },
	text = { 0.93, 0.92, 0.88 }, dim = { 0.72, 0.70, 0.64 }, btext = { 0.94, 0.92, 0.86 },
	runeBase = { 0.82, 0.68, 0.48 }, runeGlow = { 0.48, 0.82, 1.00 },
	runeStyle = "GRAVURE", sideMark = { role = "accent", bar = 2 }, -- trait bleu eau
	headFont = "Fonts\\SKURRI_CYR.TTF", headSize = 15, -- rugueuse, aux titres de rubrique seulement :
	sideFont = "STANDARD", -- les noms des chapitres gardent la police du jeu (Skurri, large, les couperait)
	btextStyle = "GRAVURE", -- texte des boutons creusé dans la pierre
	tex = Dressed("Chaman", 8, 3), -- case témoin : découpe 8, débord de 3 pixels
	-- Élémentaire, Amélioration, Restauration
	paint = { atlas = "talent-background-shaman", tree = 3, focus = { { 0.35, 0.40 }, { 0.55, 0.30 }, { 0.50, 0.45 } } },
	sigil = "talents-animations-class-shaman",
})
-- Contraste élevé : appliqué par-dessus le thème choisi (cadre plat, fond opaque gris très foncé, texte blanc
-- cassé, bordure blanche). Le blanc pur sur noir pur « bave » à la lecture : ni l'un ni l'autre ici.
local CONTRAST = {
	bg = { 0.08, 0.08, 0.08 }, side = { 0.12, 0.12, 0.12 }, panel = { 0.18, 0.18, 0.18 },
	text = { 0.93, 0.93, 0.93 }, btext = { 0.93, 0.93, 0.93 }, dim = { 0.82, 0.82, 0.82 },
	line = { 0.75, 0.75, 0.75 }, edge = { 1, 1, 1 }, bgAlpha = 1, sideAlpha = 1,
}
UI.CONTRAST = CONTRAST -- pour les tests

-- Famille d'éléments en vigueur (le contraste élevé ramène toujours au cadre plat, le plus lisible)
function UI.Kit()
	if Z.db and Z.db.highContrast then return "FLAT" end
	return UI.skin.kit
end

-- Bord intérieur du cadre d'une fenêtre, en pixels depuis son bord (skin.inner, maquette 10m2 : Moderne 1,
-- Classique et Noël 7, MMORPG 18, classes 13 ; 2 en contraste élevé, sa bordure). Le logo, la croix et les boutons
-- du pied des options et des nouveautés se posent à 12 pixels de ce bord.
function UI.FrameInner()
	if UI.Kit() == "FLAT" then return 2 end
	return UI.skin.inner or 1
end

-- Marge du corps des options et des nouveautés (barre latérale, page, case témoin) : 10 pixels, ou le bord du cadre
-- quand il est plus près (Classique et Noël, maquette 10m2 : 7) ; jamais plus, la page garde sa largeur
function UI.BodyMargin()
	local kit = UI.Kit()
	if kit == "MODERN" or kit == "FLAT" then return 10 end
	return math.min(10, UI.skin.inner or 1)
end

-- Champs d'un atlas du jeu (C_Texture.GetAtlasInfo), lus une fois par nom : les atlas du client ne changent pas
-- pendant la partie (la mémoire repart à zéro si C_Texture est remplacé, comme dans les essais hors jeu)
local atlasInfo, atlasSource = {}, nil
local function AtlasInfo(name)
	if not (name and C_Texture and C_Texture.GetAtlasInfo) then return end
	if atlasSource ~= C_Texture then atlasInfo, atlasSource = {}, C_Texture end
	local info = atlasInfo[name]
	if info == nil then
		info = C_Texture.GetAtlasInfo(name) or false
		atlasInfo[name] = info
	end
	return info or nil
end
-- Atlas du jeu, s'il existe dans ce client (un build peut en retirer un : l'appelant garde alors son repli)
local function GameAtlas(name)
	if AtlasInfo(name) then return name end
end
-- Pages de parchemin d'un thème (tex.page), seulement si le jeu a les deux pages : sans elles, ni encre ni place
-- gardée pour leurs ornements
local function Pages(tex)
	local page = tex and tex.page
	if page and GameAtlas(page.left) and GameAtlas(page.right) then return page end
end

-- Images du thème en vigueur pour la famille « kit » : aucune en cadre plat (contraste élevé)
local NO_IMAGES = {}
local function Images(kit)
	return kit ~= "FLAT" and UI.skin.tex or NO_IMAGES
end

-- Teinte du fond, du cadre et de la case témoin (texTint), blanc sans elle : posée à chaque thème, car un calque
-- sert à tous les thèmes de sa famille et garderait sinon la teinte du précédent (le mauve de l'Ombre en Noël)
local NO_TINT = { 1, 1, 1 }
local function Tint()
	return UI.skin.texTint or NO_TINT
end

-- Éléments notés, gardés par une référence forte : un élément retenu seulement ici (un titre de rubrique, par
-- exemple) ne doit jamais disparaître de la liste, sinon il ne serait plus repeint au changement de thème.
local painted, paintOrder = {}, {} -- élément -> { rôle, opacité, facteur } ; éléments dans l'ordre de création
local windows, hooks = {}, {}
UI.skin = UI.skins.MODERN

-- Zones d'encre (lot 6b) : un cadre noté inkZone (page d'un chapitre, colonne de la case témoin) écrit à l'encre
-- quand le thème a des pages de parchemin ; un cadre noté inkStop (bouton à plaque, onglet à image, scène sombre de
-- la case témoin) garde les couleurs du thème pour tout ce qu'il porte. Rien en contraste élevé (UI.inkOn faux).
local function Inked(obj)
	if not UI.inkOn then return false end
	local f = obj
	while f do
		if f.inkStop then return false end
		if f.inkZone then return true end
		f = f.GetParent and f:GetParent()
	end
	return false
end
UI.Inked = Inked

-- Palette d'un élément : l'encre dans une zone d'encre, sinon celle du thème (UI.Palette(self).accent)
function UI.Palette(obj)
	return Inked(obj) and UI.ink or UI
end

-- Note un cadre comme zone d'encre, avant d'y poser quoi que ce soit (la couleur se choisit à la création)
function UI.InkZone(frame)
	frame.inkZone = true
	return frame
end

local function Paint(obj, role, alpha, factor)
	local inked = Inked(obj)
	local c, f = (inked and UI.ink or UI)[role], factor or 1
	if type(alpha) == "string" then alpha = UI[alpha] or UI.skin[alpha] end -- « bgAlpha », « sideAlpha »
	local r, g, b, a = c[1] * f, c[2] * f, c[3] * f, alpha or 1
	local kind = not obj.isBorder and obj:GetObjectType()
	if obj.isBorder then
		obj:SetColor(r, g, b, a)
	elseif kind == "FontString" or kind == "EditBox" then
		obj:SetTextColor(r, g, b, a)
		-- Sur le parchemin, une ombre claire et légère (jamais noire sous l'encre) ; l'ombre noire de UI.Text revient
		-- quand l'élément quitte l'encre. Un texte jamais encré garde l'ombre qu'on lui a donnée.
		if inked or obj.inked then
			obj.inked = inked
			if inked then obj:SetShadowColor(1, 0.94, 0.78, 0.2) else obj:SetShadowColor(0, 0, 0, 1) end
		end
	else
		obj:SetVertexColor(r, g, b, a)
	end
end

-- Note un élément de fenêtre (texture, texte ou bordure) et lui donne la couleur d'un rôle.
-- alpha : nombre, ou nom d'un champ du thème (« bgAlpha », « sideAlpha ») ; factor : assombrit (0,45 = 45 %).
function UI.Paint(obj, role, alpha, factor)
	if not painted[obj] then paintOrder[#paintOrder + 1] = obj end
	painted[obj] = { role, alpha, factor }
	Paint(obj, role, alpha, factor)
	return obj
end

-- Titre d'une fenêtre : police et taille fixes dans tous les thèmes (l'en-tête ne bouge jamais)
function UI.Title(parent, size)
	return UI.Paint(UI.Text(parent, size), "accent")
end

-- Habillage des éléments selon le thème : UI.Style(élément, "button" | "check" | "heading" | "divider").
-- Chaque famille construit ses textures à la première utilisation, puis seulement les montre ou les cache.
local styled, styledAt = {}, {} -- { élément, famille } dans l'ordre de création ; élément -> sa place
UI.styles = {}

-- Un élément habillé une seconde fois (un bouton devenu choix d'une rangée) garde sa place et prend la nouvelle
-- famille, qui comprend l'ancienne : il n'est repeint qu'une fois au changement de thème.
function UI.Style(widget, kind)
	local at = styledAt[widget]
	if at then
		styled[at][2] = kind
	else
		styled[#styled + 1] = { widget, kind }
		styledAt[widget] = #styled
	end
	UI.styles[kind](widget, UI.Kit())
	return widget
end

-- Police des titres de rubrique. Seul un refus explicite (false) ramène la police par défaut.
-- size : une autre taille que celle du thème (la lettre de l'auteur, page des amis)
local function HeadFont(fs, size)
	local skin = UI.skin
	local file = Z.FontFor(skin.headFont ~= "STANDARD" and UI.Kit() ~= "FLAT" and skin.headFont)
	if fs:SetFont(file, size or skin.headSize, "") == false then fs:SetFont(UI.Font(), size or 13, "") end
end
UI.HeadFont = HeadFont

function UI.styles.heading(fs)
	HeadFont(fs)
end

-- Appelée à chaque changement de thème (fonction(skin)) : pour ce qui n'est pas une simple couleur
function UI.OnSkin(fn)
	hooks[#hooks + 1] = fn
end

-- Texte coloré dans une chaîne : "|cff" .. UI.Hex("accent") ; obj (le texte qui la porte) : l'encre s'il est posé
-- sur une page de parchemin
function UI.Hex(role, obj)
	local c = UI.Palette(obj)[role]
	return string.format("%02x%02x%02x", c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5)
end

-- Couleur vive (couleur de classe) pour le texte obj : sur une page de parchemin, assombrie par pas de 10 % jusqu'à
-- 4,5:1 de contraste avec le papier (prêtre blanc, voleur jaune deviennent lisibles), la teinte gardée ; telle
-- quelle ailleurs
local function Luminance(r, g, b)
	local function Linear(c) return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * Linear(r) + 0.7152 * Linear(g) + 0.0722 * Linear(b)
end
function UI.InkColor(r, g, b, obj)
	if not Inked(obj) then return r, g, b end
	local paper = Luminance(UI.ink.panel[1], UI.ink.panel[2], UI.ink.panel[3]) + 0.05
	for _ = 1, 20 do
		if paper / (Luminance(r, g, b) + 0.05) >= 4.5 then break end
		r, g, b = r * 0.9, g * 0.9, b * 0.9
	end
	return r, g, b
end

-- Nom du thème à montrer pour une valeur du réglage : « Ma classe » (CLASS) prend celui de la classe du personnage
-- (Z.classSkin, Data.lua) ; une classe sans thème, ou une valeur inconnue (version plus récente), prend Moderne.
local function SkinName(value)
	if value == "CLASS" then value = Z.classSkin and Z.classSkin[Z.class] end
	return UI.skins[value] and value or "MODERN"
end
UI.SkinName = SkinName -- (vignettes des thèmes, Options.lua)

local SCENE_GONE_ALPHA = 0.92 -- voile uni d'un thème dont le paysage manque
local PLATE_ALPHA = 0.55 -- plaque de lecture, sauf thème qui la veut plus opaque (plateAlpha)
-- Remplit la palette selon le réglage, puis repeint une fois tout ce qui a été noté. Aucun coût en jeu.
function UI.ApplySkin()
	local db = Z.db or {}
	UI.skinName = SkinName(db.windowTheme)
	local skin = UI.skins[UI.skinName]
	UI.skin = skin
	UI.applied = { db.windowTheme, db.highContrast and true or false }
	-- Encre : seulement si le thème a des pages de parchemin, jamais en contraste élevé (cadre plat, sans pages)
	local ink = not db.highContrast and Pages(skin.tex) and skin.ink
	UI.inkOn = ink and true or false
	for _, role in ipairs(UI.ROLES) do
		local c = db.highContrast and CONTRAST[role] or skin[role]
		UI[role][1], UI[role][2], UI[role][3] = c[1], c[2], c[3]
		local k = ink and ink[role] or c
		UI.ink[role][1], UI.ink[role][2], UI.ink[role][3] = k[1], k[2], k[3]
	end
	UI.bgAlpha = db.highContrast and CONTRAST.bgAlpha or skin.bgAlpha
	-- Paysage du thème que le jeu n'a plus (nouveau build) : le voile uni redevient presque opaque, rien du monde
	-- ne se lit au travers de la fenêtre
	local scene = not db.highContrast and skin.tex and skin.tex.scene
	if scene and not AtlasInfo(scene.atlas) then UI.bgAlpha = SCENE_GONE_ALPHA end
	UI.sideAlpha = db.highContrast and CONTRAST.sideAlpha or skin.sideAlpha
	UI.plateAlpha = not db.highContrast and skin.plateAlpha or PLATE_ALPHA
	-- Chaque élément est repeint à part : une erreur sur l'un (notée dans le journal) n'arrête pas les autres
	local failed
	for _, obj in ipairs(paintOrder) do
		local entry = painted[obj]
		local ok, err = pcall(Paint, obj, entry[1], entry[2], entry[3])
		if not ok and not failed then failed = err end
	end
	for _, w in ipairs(windows) do
		if Z.Try then Z:Try("thème des fenêtres", UI.Decorate, w, true) else UI.Decorate(w, true) end
	end
	local kit = UI.Kit()
	for _, entry in ipairs(styled) do
		local ok, err = pcall(UI.styles[entry[2]], entry[1], kit)
		if not ok and not failed then failed = err end
	end
	if failed and Z.Log and Z.db then Z:Log("Erreur Lua", "thème des fenêtres : " .. tostring(failed), "") end
	for _, fn in ipairs(hooks) do
		if Z.Try then Z:Try("thème des fenêtres", fn, skin) else fn(skin) end
	end
end

-- Pour les tests
function UI.Painted()
	return painted, paintOrder
end

-- Vrai si le thème ou le contraste élevé a changé depuis le dernier UI.ApplySkin()
function UI.SkinChanged()
	local db = Z.db or {}
	return not UI.applied or UI.applied[1] ~= db.windowTheme or UI.applied[2] ~= (db.highContrast and true or false)
end

-- Animations réduites : seulement des fondus courts, rien en boucle
function UI.Calm()
	return Z.db and Z.db.reduceMotion
end

----------------------------------------------------------------------------------------------------
-- Briques de base
----------------------------------------------------------------------------------------------------
function UI.Tex(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	t:SetTexture(WHITE)
	t:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
	return t
end

function UI.Text(parent, size, flags)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(UI.Font(), size or 12, flags or "")
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	fs:SetTextColor(0.92, 0.94, 0.97)
	return fs
end

-- Texte d'une fenêtre de Lyorune : sa couleur suit le thème de fenêtre (rôle « text » par défaut)
function UI.Label(parent, size, flags, role)
	return UI.Paint(UI.Text(parent, size, flags), role or "text")
end

-- Angles arrondis : une petite image (Media/Angle*.tga, dessinée par outils/angles.py) dont le jeu étire le milieu
-- en gardant les coins à leur taille. Aucun masque, aucun calcul : une seule texture de plus par élément.
local CORNER = 6 -- marge des coins dans l'image, en pixels (MARGE dans outils/angles.py)
UI.ROUND = MEDIA .. "Angle"

-- Texture aux coins arrondis : file = UI.ROUND (plein), ou UI.ROUND .. "1" / "2" (contour)
function UI.RoundTex(parent, layer, file)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	t:SetTexture(file or UI.ROUND)
	if t.SetTextureSliceMargins then t:SetTextureSliceMargins(CORNER, CORNER, CORNER, CORNER) end
	return t
end

-- Retrait des barres à l'intérieur d'une case : leurs coins carrés ne dépassent jamais d'un angle arrondi
function UI.Inset(borderSize, rounded)
	return rounded and math.max(borderSize, 2) or borderSize
end

-- Bordure de « size » pixels autour de parent, décalée de « outset » vers l'extérieur
-- Appelée à chaque icône d'affaiblissement montrée (combat) : la couleur gardée réutilise sa table, sans en créer
local function BorderSetColor(self, r, g, b, a)
	a = a or 1
	for i = 1, 4 do self[i]:SetVertexColor(r, g, b, a) end
	if self.round then self.round:SetVertexColor(r, g, b, a) end
	local c = self.color
	if c then c[1], c[2], c[3], c[4] = r, g, b, a else self.color = { r, g, b, a } end
end

-- Trait d'au moins « size » vrais pixels : à une échelle d'interface non entière, un trait de 1 posé entre deux
-- pixels de l'écran serait arrondi à zéro par le jeu et disparaîtrait (bord droit des cases à cocher).
local function Line(t, horizontal, size)
	if PixelUtil and PixelUtil.SetWidth then
		if horizontal then PixelUtil.SetHeight(t, size, size) else PixelUtil.SetWidth(t, size, size) end
	elseif horizontal then
		t:SetHeight(size)
	else
		t:SetWidth(size)
	end
end

local function BorderSetThickness(self, size)
	self.size = size
	Line(self[1], true, size)
	Line(self[2], true, size)
	self[3]:SetPoint("TOPLEFT", 0, -size) self[3]:SetPoint("BOTTOMLEFT", 0, size) Line(self[3], false, size)
	self[4]:SetPoint("TOPRIGHT", 0, -size) self[4]:SetPoint("BOTTOMRIGHT", 0, size) Line(self[4], false, size)
	if self.round then self.round:SetTexture(UI.ROUND .. (size >= 3 and "3" or size >= 2 and "2" or "1")) end
end

-- Angles droits (quatre traits) ou arrondis (une image de contour)
local function BorderSetRounded(self, rounded)
	rounded = rounded and true or false
	if rounded and not self.round then
		self.round = UI.RoundTex(self, "OVERLAY", UI.ROUND .. "1")
		self.round:SetAllPoints()
		if self.color then self.round:SetVertexColor(unpack(self.color)) end
		BorderSetThickness(self, self.size)
	end
	for i = 1, 4 do self[i]:SetShown(not rounded) end
	if self.round then self.round:SetShown(rounded) end
	self.rounded = rounded
end

function UI.Border(parent, size, outset)
	local f = CreateFrame("Frame", nil, parent)
	outset = outset or 0
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", -outset, outset)
	f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", outset, -outset)
	for i = 1, 4 do f[i] = UI.Tex(f, "OVERLAY", 0, 0, 0, 1) end
	f[1]:SetPoint("TOPLEFT") f[1]:SetPoint("TOPRIGHT")
	f[2]:SetPoint("BOTTOMLEFT") f[2]:SetPoint("BOTTOMRIGHT")
	f.isBorder = true
	f.SetColor = BorderSetColor
	f.SetThickness = BorderSetThickness
	f.SetRounded = BorderSetRounded
	f:SetThickness(size)
	return f
end

local function Click()
	PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
end

----------------------------------------------------------------------------------------------------
-- Runes et animations (toutes jouées par le jeu : aucun calcul à chaque image)
----------------------------------------------------------------------------------------------------
UI.RUNES = MEDIA .. "Runes"      -- atlas de 8 colonnes sur 4 lignes (outils/runes.py)
UI.HALOS = MEDIA .. "RunesHalo"  -- les mêmes runes, floues, pour leur halo
local RUNE_COLUMNS, RUNE_ROWS = 8, 4

-- Découpe une rune de l'atlas (index 1 à 24, ordre de outils/runes.py) dans une texture
function UI.CutRune(texture, index, size, file)
	local column, row = (index - 1) % RUNE_COLUMNS, math.floor((index - 1) / RUNE_COLUMNS)
	texture:SetTexture(file or UI.RUNES)
	texture:SetTexCoord(column / RUNE_COLUMNS, (column + 1) / RUNE_COLUMNS, row / RUNE_ROWS, (row + 1) / RUNE_ROWS)
	texture:SetSize(size, size)
	texture.runeIndex, texture.runeSize = index, size -- pour ses copies (UI.RuneMatter)
	return texture
end

function UI.Rune(parent, layer, index, size)
	return UI.CutRune(parent:CreateTexture(nil, layer or "ARTWORK"), index, size or 12)
end

-- Matière d'une rune (champ runeStyle du thème), rendue par la lumière : à 12 ou 16 pixels, un grain de bois ou de
-- pierre ne se verrait pas. Deux copies de la rune posées sous elle, décalées d'un vrai pixel : RELIEF (métal), reflet
-- clair en haut à gauche et ombre en bas à droite ; GRAVURE (bois, pierre), l'inverse, la rune paraît creusée.
-- HALO (lumière) : sa lueur floue, allumée doucement. Plate en contraste élevé et dans les thèmes sans matière.
-- Copies créées à la première rune qui en a besoin, puis seulement replacées, recolorées, montrées ou cachées.
-- layer : celui de la rune (copies juste dessous) ; strength : 0 à 1, plus faible pour une rune au repos.
local LIT_SIDE = { RELIEF = 1, GRAVURE = -1 } -- 1 : reflet en haut à gauche ; -1 : en bas à droite
local function Nudge(t, rune, x, y)
	t:ClearAllPoints()
	if PixelUtil and PixelUtil.SetPoint then
		PixelUtil.SetPoint(t, "CENTER", rune, "CENTER", x, y, 1, 1) -- au moins un pixel de l'écran, à toute échelle
	else
		t:SetPoint("CENTER", rune, "CENTER", x, y)
	end
end

local function MatterCopy(rune, layer, file, size)
	return UI.CutRune(rune:GetParent():CreateTexture(nil, layer, nil, -2), rune.runeIndex, size, file)
end

function UI.RuneMatter(rune, layer, strength)
	local style = UI.Kit() ~= "FLAT" and UI.skin.runeStyle
	local side, m, s = LIT_SIDE[style], rune.matter, strength or 1
	if not m then
		if not style then return end
		m = {}
		rune.matter = m
	end
	if side and not m.light then
		m.light = MatterCopy(rune, layer, UI.RUNES, rune.runeSize)
		m.dark = MatterCopy(rune, layer, UI.RUNES, rune.runeSize)
	end
	if side then
		Nudge(m.light, rune, -side, side)
		Nudge(m.dark, rune, side, -side)
		-- l'ombre suit aussi : sous une rune au repos (en partie transparente), elle la ternirait
		m.light:SetVertexColor(1, 1, 1, 0.4 * s)
		m.dark:SetVertexColor(0, 0, 0, 0.8 * s)
	end
	if m.light then m.light:SetShown(side ~= nil) m.dark:SetShown(side ~= nil) end
	if style == "HALO" and not m.halo then
		m.halo = MatterCopy(rune, layer, UI.HALOS, math.floor(rune.runeSize * 2.1 + 0.5))
		m.halo:SetPoint("CENTER", rune)
		m.halo:SetBlendMode("ADD")
	end
	if m.halo then
		local c = UI.skin.runeGlow
		m.halo:SetVertexColor(c[1], c[2], c[3], 0.35 * s)
		m.halo:SetShown(style == "HALO")
	end
end

-- Ajoute une animation d'opacité à un groupe. Courbe OUT par défaut : jamais IN pour répondre au joueur.
function UI.AlphaAnim(group, from, to, duration, smoothing, order, delay)
	local a = group:CreateAnimation("Alpha")
	a:SetFromAlpha(from)
	a:SetToAlpha(to)
	a:SetDuration(duration)
	a:SetSmoothing(smoothing or "OUT")
	a:SetOrder(order or 1)
	if delay then a:SetStartDelay(delay) end
	return a
end
local AlphaAnim = UI.AlphaAnim

-- Respiration lente et sans fin (logo, rune de l'étape en cours) : coupée par « Animations réduites »
function UI.Breathe(region, low, period)
	local group = region:CreateAnimationGroup()
	group:SetLooping("BOUNCE")
	AlphaAnim(group, 1, low, period / 2, "IN_OUT")
	return group
end

-- Petite rune qui s'allume à côté d'un réglage qu'on vient de changer (0,4 s), puis s'éteint.
-- Cachée par Hide, jamais par l'opacité : un changement de thème la repeint à l'opacité 1 (règle C1).
function UI.Confirm(widget)
	if not widget.confirm then
		local rune = UI.Paint(UI.Rune(widget, "OVERLAY", 20, 10), "gold")
		rune:SetPoint("RIGHT", widget, "LEFT", -5, 0)
		rune:Hide()
		widget.confirmRune = rune
		widget.confirm = rune:CreateAnimationGroup()
		AlphaAnim(widget.confirm, 0, 1, 0.1, "OUT", 1)
		AlphaAnim(widget.confirm, 1, 0, 0.3, "IN_OUT", 2)
		widget.confirm:SetScript("OnFinished", function() rune:Hide() end)
	end
	widget.confirm:Stop()
	widget.confirmRune:Show()
	widget.confirm:Play()
	UI.SoothingSpark(widget)
end

----------------------------------------------------------------------------------------------------
-- Effets magiques (réglage « magicEffects ») : animation du logo au choix (Logo.lua), particules de lumière dans
-- l'en-tête, étincelle de soin avec la rune de confirmation. Couleur de la lueur du thème (givre, or, braise) pour
-- les particules et l'étincelle.
-- Jamais sur les cases de soin. Coupés par « Animations réduites ». Images : outils/runes.py.
----------------------------------------------------------------------------------------------------
UI.MAGIC_SPARK = MEDIA .. "MagieEtincelle"
local FLASHES = 3 -- au plus 3 éclairs par seconde, toutes fenêtres confondues
local flashes = {}
local HEADER = 44 -- hauteur de l'en-tête des fenêtres (titre, recherche, fermeture), identique dans tous les thèmes
-- Lumière de soin, or et vert (choix de l'auteur), la même dans tous les thèmes : faisceau de l'en-tête, rune du
-- chapitre ouvert, éclat de la case témoin
UI.HEAL_GOLD = { 0.96, 0.82, 0.48 }
UI.HEAL_GREEN = { 0.50, 0.89, 0.63 }
-- Lisibilité des icônes des cases (Apparence, maquette : #3fb950 et #e3a33a), dans tous les thèmes : vert, 16 pixels
-- ou plus ; orange, plus petit (pastilles des formes, trait vert des curseurs Largeur et Hauteur)
UI.READ_GOOD, UI.READ_LOW = { 0.247, 0.725, 0.314 }, { 0.890, 0.639, 0.227 }
local BEAM = 300 -- longueur du faisceau de l'en-tête

function UI.Magic()
	return Z.db and Z.db.magicEffects and not Z.db.reduceMotion and true or false
end

-- Vrai si un éclair peut partir maintenant (sinon il est simplement sauté)
function UI.Flash()
	local now = GetTime()
	while flashes[1] and now - flashes[1] >= 1 do table.remove(flashes, 1) end
	if #flashes >= FLASHES then return false end
	flashes[#flashes + 1] = now
	return true
end

local function MagicColor(texture, alpha)
	local c = UI.skin.runeGlow
	texture:SetVertexColor(c[1], c[2], c[3], alpha or 1)
end

-- Étincelle qui monte au-dessus de la rune de confirmation (0,5 s), puis s'éteint
function UI.SoothingSpark(widget)
	if not UI.Magic() or not UI.Flash() then return end
	if not widget.spark then
		local spark = widget:CreateTexture(nil, "OVERLAY")
		spark:SetTexture(UI.MAGIC_SPARK)
		spark:SetSize(12, 12)
		spark:SetBlendMode("ADD")
		spark:SetPoint("CENTER", widget, "LEFT", -10, 0) -- sur la rune de confirmation
		spark:SetAlpha(0)
		local group = spark:CreateAnimationGroup()
		AlphaAnim(group, 0, 1, 0.1, "OUT", 1)
		AlphaAnim(group, 1, 0, 0.4, "IN", 2)
		for order, rise in ipairs({ { 3, 0.1 }, { 9, 0.4 } }) do
			local up = group:CreateAnimation("Translation")
			up:SetOffset(0, rise[1])
			up:SetDuration(rise[2])
			up:SetSmoothing("OUT")
			up:SetOrder(order)
		end
		group:SetToFinalAlpha(true)
		group:SetScript("OnFinished", function() spark:SetAlpha(0) end)
		widget.spark, widget.sparkRise = spark, group
	end
	MagicColor(widget.spark)
	widget.sparkRise:Stop()
	widget.sparkRise:Play()
end

-- Particules de l'en-tête (maquette 10m) : douze points de 2 pixels sur toute la ligne d'en-tête, seulement dans
-- les thèmes qui en ont (skin.sparks : MMORPG, thèmes de classe, Noël ; ni Moderne ni Classique). Étincelles à la
-- lueur du thème : partent du bas, montent de 48 pixels en 3 à 5 s. Flocons (skin.motes = "SNOW") : blancs, partent
-- du haut, descendent de 52 pixels en glissant de 4 vers la gauche, en 5 à 9 s. Chacun s'allume sur le premier
-- cinquième (le premier septième pour un flocon) et s'éteint sur le reste, à vitesse constante. Chacun part d'un
-- instant à lui de sa boucle (Play(false, décalage)), comme le délai
-- négatif de la maquette : jamais d'attente où la particule resterait allumée et immobile (règle C1).
local MOTES = { COUNT = 12, SIZE = 2, HEIGHT = 50, PHASE = 6,
	SPARK = { y = 48, x = 0, min = 3, spread = 2, light = 0.2, alpha = 0.7 },
	SNOW = { y = -52, x = -4, min = 5, spread = 4, light = 0.15, alpha = 0.85 } }
UI.MOTES = MOTES
local WHITE_RGB = { 1, 1, 1 } -- flocons
local function Mote(field, kind, at)
	local spec = MOTES[kind]
	local mote = field:CreateTexture(nil, "ARTWORK")
	mote:SetTexture(WHITE)
	mote:SetSize(MOTES.SIZE, MOTES.SIZE)
	mote:SetBlendMode("ADD")
	mote:SetAlpha(0)
	mote.at = at -- place sur la largeur de l'en-tête, de 0 à 1
	local group = mote:CreateAnimationGroup()
	group:SetLooping("REPEAT")
	local length = spec.min + math.random() * spec.spread
	group.phase = (math.random() * MOTES.PHASE) % length
	for order, part in ipairs({ spec.light, 1 - spec.light }) do
		AlphaAnim(group, order == 1 and 0 or spec.alpha, order == 1 and spec.alpha or 0, part * length, "NONE", order)
		local move = group:CreateAnimation("Translation")
		move:SetOffset(spec.x * part, spec.y * part)
		move:SetDuration(part * length)
		move:SetOrder(order)
	end
	return mote, group
end

-- Zone des particules d'une fenêtre à ligne d'en-tête (options, nouveautés), sous le bord intérieur du cadre et la
-- guirlande de Noël. Les étincelles et les flocons sont créés au premier thème qui les montre ; un changement de
-- thème arrête les uns et lance les autres. Coupées par « Effets magiques » et « Animations réduites ».
function UI.HeaderMotes(w)
	local p = { motes = {}, rises = {}, flakes = {}, falls = {} }
	p.field = CreateFrame("Frame", nil, w)
	p.field:SetHeight(MOTES.HEIGHT)
	p.field:SetClipsChildren(true)

	-- Chaque particule à sa place sur la largeur de l'en-tête (elle suit la taille de la fenêtre)
	local function Spread(list, kind)
		local width = p.field:GetWidth()
		for _, mote in ipairs(list) do
			mote:ClearAllPoints()
			mote:SetPoint(kind == "SNOW" and "TOP" or "BOTTOM", p.field, kind == "SNOW" and "TOPLEFT" or "BOTTOMLEFT",
				math.floor(mote.at * width), 0)
		end
	end
	local function Build(list, groups, kind)
		if list[1] then return end
		for i = 1, MOTES.COUNT do list[i], groups[i] = Mote(p.field, kind, math.random()) end
	end

	function p.Place()
		local inner = UI.FrameInner()
		local top = w.headDrop and UI.HeadDrop(w) + 1 or inner -- bord intérieur du cadre, guirlande de Noël comprise
		p.field:ClearAllPoints()
		p.field:SetPoint("TOPLEFT", inner, -top)
		p.field:SetPoint("TOPRIGHT", -inner, -top)
	end

	-- Arrêtées et éteintes : la couleur posée rend son opacité à la texture (règle C1), jamais un point figé
	local function Halt(list, groups)
		for i, group in ipairs(groups) do
			group:Stop()
			list[i]:SetAlpha(0)
		end
	end
	function p.Stop()
		Halt(p.motes, p.rises)
		Halt(p.flakes, p.falls)
	end

	function p.Update()
		-- (contraste élevé : cadre plat, sans particules, comme le reste de ses décors)
		local kind = UI.Kit() ~= "FLAT" and UI.skin.sparks and (UI.skin.motes == "SNOW" and "SNOW" or "SPARK") or nil
		local on = kind and UI.Magic() and w:IsShown() and true or false
		p.field:SetShown(on)
		if not on then return p.Stop() end
		local snow = kind == "SNOW"
		local list, groups = snow and p.flakes or p.motes, snow and p.falls or p.rises
		Build(list, groups, kind)
		Spread(list, kind)
		local c = snow and WHITE_RGB or UI.skin.runeGlow
		for _, mote in ipairs(list) do mote:SetVertexColor(c[1], c[2], c[3]) end
		if p.kind ~= kind then -- passage neige et étincelles : l'autre liste s'arrête
			if snow then Halt(p.motes, p.rises) else Halt(p.flakes, p.falls) end
			p.kind = kind
		end
		for _, group in ipairs(groups) do
			if not group:IsPlaying() then group:Play(false, group.phase) end
		end
	end

	w:HookScript("OnShow", function() p.Update() end)
	w:HookScript("OnHide", p.Stop)
	-- Largeur de l'en-tête connue ou changée : seule la place des particules en cours se refait
	p.field:SetScript("OnSizeChanged", function()
		if p.kind == "SNOW" then Spread(p.flakes, "SNOW") elseif p.kind then Spread(p.motes, "SPARK") end
	end)
	UI.OnSkin(p.Place)
	UI.OnSkin(p.Update) -- la neige remplace les étincelles (ou l'inverse) dès le changement de thème
	p.Place()
	p.Update()
	return p
end

-- Faisceau de la lumière de soin : un halo doux, puis le trait en trois dégradés (rien, or, vert, rien)
local function Beam(parent)
	local beam = CreateFrame("Frame", nil, parent)
	beam:SetSize(BEAM, 14)
	beam.haze = beam:CreateTexture(nil, "BACKGROUND")
	beam.haze:SetTexture(UI.MAGIC_SPARK)
	beam.haze:SetBlendMode("ADD")
	beam.haze:SetAllPoints()
	beam.haze:SetVertexColor(UI.HEAL_GOLD[1], UI.HEAL_GOLD[2], UI.HEAL_GOLD[3], 0.35)
	local gold, green, third = UI.HEAL_GOLD, UI.HEAL_GREEN, BEAM / 3
	beam.pieces = {}
	for i, ends in ipairs({ { false, gold }, { gold, green }, { green, false } }) do
		local from, to = ends[1] or ends[2], ends[2] or ends[1]
		local t = beam:CreateTexture(nil, "ARTWORK")
		t:SetTexture(WHITE)
		t:SetBlendMode("ADD")
		t:SetSize(third, 2)
		t:SetPoint("LEFT", (i - 1) * third, 0)
		t:SetGradient("HORIZONTAL", CreateColor(from[1], from[2], from[3], ends[1] and 1 or 0),
			CreateColor(to[1], to[2], to[3], ends[2] and 1 or 0))
		beam.pieces[i] = t
	end
	return beam
end

-- Effets de l'en-tête de la fenêtre d'options : animation derrière « logo » (Logo.lua, chargé après ce fichier),
-- particules sur toute la ligne d'en-tête (UI.HeaderMotes), lumière de soin qui parcourt le trait sous l'en-tête. Le
-- faisceau coupe tout ce qui sort de sa zone.
function UI.HeaderMagic(w, logo)
	local m = { motes = UI.HeaderMotes(w) }
	m.logo = UI.LogoMagic(w, logo)

	-- Trait sous l'en-tête : celui de la fenêtre en Classique et MMORPG (liseré doré), le sien ailleurs
	m.rail = UI.Paint(UI.Tex(w, "ARTWORK"), "line")
	m.rail:SetHeight(1)
	m.rail:SetPoint("TOPLEFT", 22, -HEADER)
	m.rail:SetPoint("TOPRIGHT", -22, -HEADER)
	-- Lumière de soin : le faisceau traverse le trait de gauche à droite (7 s), puis se repose (3 s)
	m.track = CreateFrame("Frame", nil, w) -- placé par m.Rail
	m.track:SetHeight(14)
	m.track:SetClipsChildren(true)
	m.beam = Beam(m.track)
	m.beam:SetPoint("LEFT", m.track, "LEFT", -BEAM, 0)
	m.sweep = m.beam:CreateAnimationGroup()
	m.sweep:SetLooping("REPEAT")
	m.pass = m.sweep:CreateAnimation("Translation")
	m.pass:SetDuration(7)
	m.pass:SetSmoothing("IN_OUT")
	m.pass:SetEndDelay(3)

	-- Trait et faisceau suivent la ligne d'en-tête, descendue sous la barre du cadre de métal
	function m.Rail()
		local kit, drop = UI.Kit(), UI.HeadDrop(w)
		m.rail:SetShown(kit ~= "CLASSIC" and kit ~= "MMO")
		m.track:SetPoint("TOPLEFT", 22, -HEADER + 7 - drop)
		m.track:SetPoint("TOPRIGHT", -22, -HEADER + 7 - drop)
	end

	function m.Stop()
		m.logo.Stop()
		m.sweep:Stop()
	end

	-- À l'ouverture et à chaque changement de réglage : tout part, ou tout s'arrête et se cache
	function m.Update()
		local on = UI.Magic()
		m.track:SetShown(on)
		m.logo.Update(on and w:IsShown())
		if not on or not w:IsShown() then return m.Stop() end
		if not m.sweep:IsPlaying() then
			m.pass:SetOffset(w:GetWidth() - 44 + BEAM, 0) -- de tout à gauche du trait à tout à droite
			m.sweep:Play()
		end
	end

	w:HookScript("OnShow", function() m.Update() end)
	w:HookScript("OnHide", m.Stop)
	UI.OnSkin(m.Update)
	UI.OnSkin(m.Rail)
	m.Rail()
	m.Update()
	return m
end

-- Éclat de soin au centre de « parent » (case témoin) : une lueur or et vert qui grandit et s'efface en 0,9 s.
-- Posé au-dessus des cadres de « parent ». burst.Play() le relance.
function UI.HealBurst(parent)
	local burst = CreateFrame("Frame", nil, parent)
	burst:SetAllPoints()
	burst:SetFrameLevel(parent:GetFrameLevel() + 30) -- au-dessus de la case et de ses icônes
	burst.glows, burst.groups = {}, {}
	for i, spec in ipairs({ { 64, UI.HEAL_GOLD, 0.55 }, { 34, UI.HEAL_GREEN, 0.9 } }) do
		local glow = burst:CreateTexture(nil, "OVERLAY")
		glow:SetTexture(UI.MAGIC_SPARK)
		glow:SetBlendMode("ADD")
		glow:SetSize(spec[1], spec[1])
		glow:SetPoint("CENTER")
		glow:SetVertexColor(spec[2][1], spec[2][2], spec[2][3])
		glow:SetAlpha(0)
		local group = glow:CreateAnimationGroup()
		AlphaAnim(group, 0, spec[3], 0.22, "OUT", 1)
		AlphaAnim(group, spec[3], 0, 0.68, "IN", 2)
		for order, size in ipairs({ { 0.4, 1, 0.22 }, { 1, 1.6, 0.68 } }) do
			local grow = group:CreateAnimation("Scale")
			if grow.SetScaleFrom then
				grow:SetScaleFrom(size[1], size[1])
				grow:SetScaleTo(size[2], size[2])
			end
			grow:SetDuration(size[3])
			grow:SetSmoothing("OUT")
			grow:SetOrder(order)
		end
		group:SetToFinalAlpha(true)
		group:SetScript("OnFinished", function() glow:SetAlpha(0) end)
		burst.glows[i], burst.groups[i] = glow, group
	end
	function burst.Play()
		for _, group in ipairs(burst.groups) do
			group:Stop()
			group:Play()
		end
	end
	return burst
end

-- Emblème de classe (case témoin) : l'icône ronde de la classe du thème (champ class) dans l'anneau de Lyorune, teinté
-- de la couleur officielle de la classe (jamais sur du texte). Il s'allume quand il paraît (ouverture de la fenêtre,
-- thème d'une autre classe) : fondu et léger grossissement en 0,6 s avec les effets magiques, fixe sinon. Caché hors
-- thème de classe, et si le jeu n'a pas l'icône de la classe.
local EMBLEM = 26 -- l'icône (6 de moins) remplit le creux de l'anneau, qui la cercle
-- Blason d'or de la classe, centré sur l'angle haut droit du cadre (C74). Son dessin, centré dans l'image, en occupe
-- 62 % au plus (mesuré sur les quatre blasons du jeu) : 27 sur 44, la place libre avant le cadre épais de la fenêtre
-- (12 à droite de la case). À 60, centré, il passait dessous (retour d'essai du 05/12).
local SIGIL = 44
local SIGIL_X, SIGIL_Y = -1, 0 -- l'angle du trait des cadres de classe (un pixel dans la case), dessin recentré en hauteur
-- Blason d'or du thème en vigueur (sigil), s'il existe dans le jeu ; aucun en contraste élevé
local function Sigil()
	return UI.Kit() ~= "FLAT" and GameAtlas(UI.skin.sigil) or nil
end
-- Atlas posé seulement s'il change (SetAtlas remet la taille et les coordonnées de l'image) ; rend vrai s'il a changé
local function SetSkinAtlas(t, atlas)
	if atlas and t.skinAtlas ~= atlas then
		t.skinAtlas = atlas
		t:SetAtlas(atlas)
		return true
	end
end
-- Image d'un thème quitté, relâchée (le jeu la libère quand plus rien n'y renvoie) ; reposée au retour du thème
local function Release(t)
	if t.skinFile or t.skinAtlas then
		t:SetTexture(nil)
		t.skinFile, t.skinAtlas = nil, nil
	end
end

function UI.ClassEmblem(parent)
	local e = CreateFrame("Frame", nil, parent)
	e:SetSize(EMBLEM, EMBLEM)
	e:SetFrameLevel(parent:GetFrameLevel() + 20) -- au-dessus du cadre et de la case, sous l'éclat de soin
	e.icon = e:CreateTexture(nil, "ARTWORK")
	e.icon:SetSize(EMBLEM - 6, EMBLEM - 6)
	e.icon:SetPoint("CENTER")
	e.ring = e:CreateTexture(nil, "OVERLAY")
	e.ring:SetTexture(MEDIA .. "Anneau")
	e.ring:SetAllPoints()
	e.light = e:CreateAnimationGroup()
	AlphaAnim(e.light, 0, 1, 0.6, "OUT")
	local grow = e.light:CreateAnimation("Scale")
	if grow.SetScaleFrom then
		grow:SetScaleFrom(0.8, 0.8)
		grow:SetScaleTo(1, 1)
	end
	grow:SetDuration(0.6)
	grow:SetSmoothing("OUT")
	function e.Light()
		e.light:Stop()
		if UI.Magic() and e:IsVisible() then e.light:Play() end
	end
	function e.Update()
		local class = UI.skin.class
		-- Thème qui a le blason de la classe (lot 7a) : lui seul, plus grand ; l'anneau en contraste élevé ou si le
		-- jeu n'a plus le blason
		local sigil = Sigil()
		if sigil and not e.sigil then
			e.sigil = e:CreateTexture(nil, "ARTWORK")
			e.sigil:SetSize(SIGIL, SIGIL)
			e.sigil:SetPoint("CENTER")
		end
		if e.sigil then
			SetSkinAtlas(e.sigil, sigil)
			e.sigil:SetShown(sigil and true or false)
		end
		e:ClearAllPoints()
		e:SetPoint("CENTER", parent, "TOPRIGHT", sigil and SIGIL_X or -1, sigil and SIGIL_Y or 1)
		e.icon:SetShown(not sigil)
		e.ring:SetShown(not sigil)
		local shown = sigil and true or class and Z.SetClassIcon(e.icon, class) or false
		if shown and not sigil then
			local c = C_ClassColor.GetClassColor(class)
			if c then e.ring:SetVertexColor(c.r, c.g, c.b) else e.ring:SetVertexColor(UI.gold[1], UI.gold[2], UI.gold[3]) end
		end
		local was = e.class
		e.class = shown and class or nil
		e:SetShown(shown)
		if shown and was ~= class then e.Light() end
	end
	e:HookScript("OnShow", e.Light)
	UI.OnSkin(e.Update)
	e.Update()
	return e
end

-- Peinture de la classe (lot 7a) : le triptyque que le jeu montre derrière ses trois arbres de talents
-- (talent-background-<classe>, Blizzard_PlayerSpells/Camelot/ClassTalents : un volet par arbre, de gauche à droite),
-- appelé par son nom. Un seul volet est montré, recadré pour remplir sa zone sans se déformer. Coordonnées du volet
-- « panel » (1 à 3) d'un atlas (champs de C_Texture.GetAtlasInfo) pour une zone de w × h pixels : le point fx, fy du
-- volet (de 0 à 1) reste en vue ; zoom > 1 approche encore. Rien (nil) pour une taille ou un atlas sans mesure.
-- Recadrage d'une bande de l'atlas (à partir du pixel « from », large de pw) pour couvrir w × h sans se déformer
local function Cover(info, from, pw, w, h, fx, fy, zoom)
	local width, height = info.width or 0, info.height or 0
	w, h = w or 0, h or 0
	if pw <= 0 or height <= 0 or w <= 0 or h <= 0 then return end
	local scale = math.max(w / pw, h / height) * (zoom or 1)
	local vw, vh = w / scale, h / scale -- pixels de la bande en vue
	local x0, y0 = from + (pw - vw) * fx, (height - vh) * fy
	local u = (info.rightTexCoord - info.leftTexCoord) / width
	local v = (info.bottomTexCoord - info.topTexCoord) / height
	return info.leftTexCoord + x0 * u, info.leftTexCoord + (x0 + vw) * u, info.topTexCoord + y0 * v, info.topTexCoord + (y0 + vh) * v
end

function UI.PaintCoords(info, panel, w, h, fx, fy, zoom)
	local pw = (info.width or 0) / 3
	return Cover(info, (panel - 1) * pw, pw, w, h, fx, fy, zoom)
end

-- Coordonnées d'un morceau d'atlas : crop = { gauche, haut, droite, bas } en fractions de l'atlas
function UI.AtlasCrop(info, crop)
	local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	return l + (r - l) * crop[1], l + (r - l) * crop[3], t + (b - t) * crop[2], t + (b - t) * crop[4]
end

-- Fichier et champs d'un atlas du jeu (C_Texture.GetAtlasInfo), nil s'il n'existe pas dans ce client
local function AtlasFile(atlas)
	local info = AtlasInfo(atlas)
	local file = info and (info.file or info.filename)
	if file then return file, info end
end

-- Texture posée sur un fichier d'atlas, seulement s'il change (SetTexture remet les coordonnées de l'image)
local function SetSkinFile(t, file)
	if t.skinFile ~= file then
		t.skinFile = file
		t:SetTexture(file)
	end
end

-- Volet montré : celui de l'arbre le plus rempli du personnage avec « Ma classe », sinon l'arbre de soin du thème
local function PaintPanel(paint)
	local tree = Z.db and Z.db.windowTheme == "CLASS" and Z.MyTalentTree and Z.MyTalentTree()
	return paint.focus[tree] and tree or paint.tree
end

-- Zones peintes : { tex, voiles, mesure, axe } ; recadrées au changement de thème, de taille et de talents
local paintings = {}
local function Crop(p, veils)
	local paint = UI.Kit() ~= "FLAT" and UI.skin.paint
	local file, info = AtlasFile(paint and paint.atlas)
	local l, r, t, b
	if file then
		local panel = PaintPanel(paint)
		local focus, w, h = paint.focus[panel], p.Size()
		if p.band then
			l, r, t, b = UI.PaintCoords(info, panel, w, h, 0.5, focus[2])
		else
			l, r, t, b = UI.PaintCoords(info, panel, w, h, focus[1], 0.4, 1.28)
		end
	end
	local shown = l and true or false
	p.tex:SetShown(shown)
	for _, veil in ipairs(p.veils) do veil:SetShown(shown) end
	if not shown then
		Release(p.tex)
		return
	end
	SetSkinFile(p.tex, file)
	p.tex:SetTexCoord(l, r, t, b)
	if not veils then return end -- taille changée : les voiles gardent leurs couleurs
	-- Voiles de la couleur du fond, pour lire par-dessus : bandeau sombre aux deux bouts (titre, recherche), plus
	-- clair au milieu ; barre latérale qui s'assombrit vers le bas, sous le fond du thème qui la voile déjà à moitié
	local c = UI.bg
	local dark, light = CreateColor(c[1], c[2], c[3], 0.85), CreateColor(c[1], c[2], c[3], 0.35)
	if p.band then
		p.veils[1]:SetGradient("HORIZONTAL", dark, light)
		p.veils[2]:SetGradient("HORIZONTAL", light, dark)
	else
		p.veils[1]:SetGradient("VERTICAL", dark, light) -- de bas en haut
	end
end

local function Veil(owner, layer, sublevel)
	local t = owner:CreateTexture(nil, layer, nil, sublevel)
	t:SetTexture(WHITE)
	return t
end

-- Peinture de la classe sur owner, cachée hors des thèmes de classe et en contraste élevé. band : bandeau de
-- l'en-tête (cadré en hauteur, deux voiles côte à côte), sinon colonne (barre latérale, cadrée en largeur, un voile
-- vertical). Size() rend la taille de la zone ; layer, sublevel : calque de la peinture, ses voiles juste au-dessus.
-- Rend la texture, à placer comme une autre ; ses voiles la suivent.
function UI.ClassPaint(owner, band, Size, layer, sublevel)
	local p = { band = band, Size = Size, veils = {} }
	p.tex = owner:CreateTexture(nil, layer, nil, sublevel)
	p.tex:Hide()
	for i = 1, band and 2 or 1 do
		local veil = Veil(owner, layer, sublevel + 1)
		veil:Hide()
		p.veils[i] = veil
	end
	if band then
		p.veils[1]:SetPoint("TOPLEFT", p.tex)
		p.veils[1]:SetPoint("BOTTOMRIGHT", p.tex, "BOTTOM")
		p.veils[2]:SetPoint("TOPLEFT", p.tex, "TOP")
		p.veils[2]:SetPoint("BOTTOMRIGHT", p.tex)
	else
		p.veils[1]:SetAllPoints(p.tex)
	end
	paintings[#paintings + 1] = p
	owner:HookScript("OnSizeChanged", function() Crop(p) end)
	Crop(p, true)
	return p.tex
end

-- Toutes les peintures recadrées (changement de thème, de talents)
function UI.Repaint()
	for _, p in ipairs(paintings) do Crop(p, true) end
end
UI.OnSkin(UI.Repaint)

-- Blason d'or de la classe en filigrane (sous la page d'un chapitre) : à peine visible, caché hors des thèmes de
-- classe et en contraste élevé
local FILIGREE_ALPHA = 0.08
function UI.Filigree(owner, size)
	local t = owner:CreateTexture(nil, "BORDER", nil, -1)
	t:SetSize(size, size)
	t:SetAlpha(FILIGREE_ALPHA)
	local function Update()
		local sigil = Sigil()
		SetSkinAtlas(t, sigil)
		t:SetShown(sigil and true or false)
	end
	UI.OnSkin(Update)
	Update()
	return t
end

-- Bordure qui s'allume en douceur au survol d'un bouton (créée au premier survol seulement).
-- Thème Classique : le bouton du jeu a déjà son reflet au survol, la bordure n'est pas ajoutée ; un onglet fait de
-- texte seul (UI.Tab sans image) n'a pas de cadre non plus.
local function Glow(button, on)
	if button.gameLook or button.textTab and not button.restKey then return end
	if not button.glow then
		button.glow = UI.Paint(UI.Border(button, 1), "accent")
		button.glow:SetAlpha(0)
		button.glowIn = button.glow:CreateAnimationGroup()
		AlphaAnim(button.glowIn, 0, 1, 0.15)
		button.glowIn:SetToFinalAlpha(true)
		button.glowOut = button.glow:CreateAnimationGroup()
		AlphaAnim(button.glowOut, 1, 0, 0.15)
		button.glowOut:SetToFinalAlpha(true)
	end
	button.glowIn:Stop()
	button.glowOut:Stop()
	if on then button.glowIn:Play() else button.glowOut:Play() end
end

----------------------------------------------------------------------------------------------------
-- Styles des éléments, un par famille de thème
----------------------------------------------------------------------------------------------------
-- Images des thèmes (champ « tex » de chaque thème), découpées en 9 : les bords gardent leur taille
local SLICE = 6 -- MARGE dans outils/habillage.py
local SLICES = { SLICE, SLICE, SLICE, SLICE }

-- Calque d'habillage d'un élément : créé à la première utilisation, puis seulement montré ou caché.
-- Un seul calque visible à la fois par élément (« key » = celui à montrer, nil = aucun). Un calque sert à tous les
-- thèmes d'une famille : il prend l'image du thème en vigueur (MMORPG puis Noël : la plaque change sur place), sans
-- calque nouveau. margins : découpe en 9 (gauche, haut, droite, bas), nil pour une image entière.
local function Layer(owner, key, file, layer, margins, region)
	owner.layers = owner.layers or {}
	local t = owner.layers[key]
	if not t then
		t = owner:CreateTexture(nil, layer or "BACKGROUND", nil, 1)
		t:SetAllPoints(region or owner)
		owner.layers[key] = t
	end
	if t.skinFile ~= file then
		t.skinFile = file
		t:SetTexture(file)
		if margins and t.SetTextureSliceMargins then t:SetTextureSliceMargins(unpack(margins)) end
	end
	return t
end

-- Un calque fait de plusieurs morceaux (bouton du jeu en trois parties, onglet du jeu) a le nom de son groupe
local function ShowLayer(owner, key)
	for name, t in pairs(owner.layers or {}) do t:SetShown((t.group or name) == key) end
end

-- Morceau d'un calque pris dans un atlas du jeu (appelé par son nom, jamais copié). init(t) : réglages fixes,
-- refaits seulement quand l'atlas change (SetAtlas remet les coordonnées de l'image)
local function AtlasLayer(owner, key, atlas, group, layer, init)
	owner.layers = owner.layers or {}
	local t = owner.layers[key]
	if not t then
		t = owner:CreateTexture(nil, layer or "BACKGROUND", nil, 1)
		t.group = group
		owner.layers[key] = t
	end
	if SetSkinAtlas(t, atlas) and init then init(t) end
	return t
end

-- Bouton du jeu en trois parties, comme son gabarit (Blizzard_SharedXML, SecureUIPanelTemplates.xml,
-- UIPanelButtonNoTooltipTemplate) : bords de 12 pixels, le milieu s'étire ; jamais plus que la moitié d'un bouton étroit
local GAME_BUTTON = { { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }
local PARTS = { "L", "M", "R" }
local function GameButton(b, key, file)
	local side = math.min(12, math.floor((b:GetWidth() or 24) / 2))
	for i, part in ipairs(PARTS) do
		local t = Layer(b, key .. part, file)
		t.group = key
		t:SetTexCoord(GAME_BUTTON[i][1], GAME_BUTTON[i][2], 0, 0.6875)
		t:ClearAllPoints()
	end
	local left, middle, right = b.layers[key .. "L"], b.layers[key .. "M"], b.layers[key .. "R"]
	left:SetPoint("TOPLEFT")
	left:SetPoint("BOTTOMLEFT")
	left:SetWidth(side)
	right:SetPoint("TOPRIGHT")
	right:SetPoint("BOTTOMRIGHT")
	right:SetWidth(side)
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
end

-- Onglets du haut du jeu (Blizzard_SharedXML, SharedUIPanelTemplates : PanelTopTabButtonMixin) : les morceaux de
-- l'onglet du bas retournés (SetTexCoord 0, 1, 1, 0,25), à 75 % de leur hauteur, débordant du bouton à gauche et à
-- droite. Tailles des atlas (Ketho, AtlasInfo de Forever ; 35 × 42 mesuré en jeu) : gauche 35, droite 37, hauteur 36
-- (42 pour l'onglet actif). Ramenés à la hauteur du bouton : l'onglet actif la prend toute, l'autre est plus bas.
-- Nom de l'onglet descendu sous le centre du bouton, comme le jeu pour ses onglets du haut (isTopTab) : 8 pixels
-- fermé, 4 ouvert, sur un bouton de 32 (wow-ui-source, Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua,
-- PanelTemplates_DeselectTab et PanelTemplates_SelectTab)
local GAME_TABS = {
	gameTab = { "uiframe-tab-left", "_uiframe-tab-center", "uiframe-tab-right", 36, -3, 7, -8 },
	gameTabOn = { "uiframe-activetab-left", "_uiframe-activetab-center", "uiframe-activetab-right", 42, -1, 8, -4 },
}
local function Flip(t) t:SetTexCoord(0, 1, 1, 0.25) end
local function TabLight(t)
	Flip(t)
	t:SetBlendMode("ADD")
	t:SetAlpha(0.4)
end
-- Onglet des talents du jeu (123 × 34, sans découpe dans le jeu, wago.tools UiTextureAtlasElementSliceData) : posé
-- sur tout le bouton, bords gardés sur 8 pixels (son liseré est plus fin, à la taille normale comme en haute
-- définition)
local function FillParent(t) t:SetAllPoints() end
local function TabSlice(t)
	FillParent(t)
	if t.SetTextureSliceMargins then t:SetTextureSliceMargins(8, 8, 8, 8) end
end
local function GameTab(b, key)
	local spec = GAME_TABS[key]
	local k = (b:GetHeight() or 24) / (42 * 0.75)
	local height = spec[4] * 0.75 * k
	local left = AtlasLayer(b, key .. "L", spec[1], key, nil, Flip)
	local middle = AtlasLayer(b, key .. "M", spec[2], key, nil, Flip)
	local right = AtlasLayer(b, key .. "R", spec[3], key, nil, Flip)
	for _, part in ipairs(PARTS) do
		local t = b.layers[key .. part]
		t:ClearAllPoints()
		t:SetHeight(height)
	end
	left:SetWidth(35 * k)
	left:SetPoint("BOTTOMLEFT", spec[5] * k, 0)
	right:SetWidth(37 * k)
	right:SetPoint("BOTTOMRIGHT", spec[6] * k, 0)
	middle:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT")
	middle:SetPoint("TOPRIGHT", right, "TOPLEFT")
	b.textY = spec[7] * k
	if key == "gameTab" then -- reflet au survol de l'onglet fermé, comme le jeu : ses morceaux, ajoutés, à 40 %
		for i, part in ipairs(PARTS) do
			AtlasLayer(b, key .. "Light" .. i, spec[i], key, "HIGHLIGHT", TabLight):SetAllPoints(b.layers[key .. part])
		end
	end
end

-- Un bouton qui prend ou perd sa plaque (inkStop) repeint aussitôt ce qu'il porte : le repeint du thème
-- (UI.ApplySkin) passe avant les styles et a lu l'ancienne valeur
local INK_PARTS = { "label", "arrow", "glow", "bg", "border" }
local function SetInkStop(b, stop)
	if b.inkStop == stop then return end
	b.inkStop = stop
	for _, key in ipairs(INK_PARTS) do
		local obj = b[key]
		local entry = obj and painted[obj]
		if entry then Paint(obj, entry[1], entry[2], entry[3]) end
	end
end

-- Calque montré tant que le bouton est enfoncé, pour chaque calque au repos qui en a un
local PRESSED = { gameUp = "gameDown", plate = "plateDown", cross = "crossDown" }

-- Texte d'un bouton habillé d'une image : creusé si le thème le veut (btextStyle, l'ombre passe au-dessus du
-- texte, comme la gravure des runes), sinon l'ombre portée de tous les textes (UI.Text)
local function Engrave(b, textured)
	if not b.label then return end
	local engraved = textured and UI.skin.btextStyle == "GRAVURE"
	b.label:SetShadowOffset(engraved and -1 or 1, engraved and 1 or -1)
end

-- Bouton. Moderne : plat, bordure fine. Classique : bouton rouge du jeu, son reflet et son état enfoncé.
-- MMORPG : plaque de bronze au biseau doré (image), qui s'enfonce au clic.
-- Un onglet (b.isTab) prend l'image d'onglet du thème, plus claire quand il est actif (UI.SetTab).
-- Nom d'un onglet de partie (maquette, « .tabs a ») : sur les onglets du jeu (Classique), comme le jeu, le choisi en
-- blanc et les autres en or (polices GameFontHighlightSmall et GameFontNormalSmall des onglets du jeu) ; sur une autre image d'onglet, l'or quand il est actif ; en texte souligné sur la page de la
-- famille MMORPG (MMORPG, Noël), le gris secondaire, et l'or (l'encre rouge sur le parchemin) quand il est actif ; en
-- texte seul ailleurs, gris fondu au repos (le « mute » de la maquette : le gris secondaire à 80 %), clair au survol
-- et actif
local function TabInk(b)
	if b.gameTab then
		UI.Paint(b.label, b.active and "text" or "gold")
	elseif b.textured then
		UI.Paint(b.label, b.active and "gold" or "dim")
	elseif b.pageTab then
		UI.Paint(b.label, b.active and (UI.inkOn and "accent" or "gold") or "dim")
	elseif b.active or b.hover then
		UI.Paint(b.label, "text")
	else
		UI.Paint(b.label, "dim", 0.8)
	end
end

local BUTTON_MIN_H = 24 -- hauteur la plus basse d'un bouton sur image du jeu
function UI.styles.button(b, kit, segment)
	local tex, key = Images(kit)
	local gameTabs = tex.gameTabs and GameAtlas(GAME_TABS.gameTab[1]) and GameAtlas(GAME_TABS.gameTabOn[1])
	-- Onglet de partie en MMORPG et Noël : texte souligné sur la page (maquette s27 : l'encre se lisait mal sur l'image
	-- sombre de l'onglet) ; les thèmes de classe gardent les onglets des talents
	local pageTab = b.textTab and kit == "MMO" and not UI.skin.class
	if pageTab then
		key = nil
	elseif b.textTab and gameTabs then
		-- Onglet de partie : celui du jeu, normal ou actif (il déborde du bouton : jamais sur un bouton à bascule)
		key = b.active and "gameTabOn" or "gameTab"
		GameTab(b, key)
	elseif b.isTab and tex.tabAtlas and GameAtlas(tex.tabAtlas[b.active and 2 or 1]) then
		-- Onglet des talents du jeu (thèmes de classe), sa lueur d'or quand il est actif
		key = "tabAtlas"
		AtlasLayer(b, key, tex.tabAtlas[b.active and 2 or 1], nil, "BACKGROUND", TabSlice)
	elseif b.isTab and tex.tab then
		-- Onglet : l'image du thème, normale ou active
		key = "tab"
		Layer(b, key, tex[b.active and "tabActive" or "tab"], "BACKGROUND", SLICES)
	elseif b.cross then
		-- Croix de la fenêtre posée sur le cadre de métal du jeu : celle du jeu
		key = "cross"
		AtlasLayer(b, "cross", "RedButton-Exit"):SetAllPoints()
		AtlasLayer(b, "crossDown", "RedButton-exit-pressed"):SetAllPoints()
		AtlasLayer(b, "crossLight", "RedButton-Highlight", "cross", "HIGHLIGHT", function(t) t:SetBlendMode("ADD") end):SetAllPoints()
	elseif kit == "CLASSIC" then
		-- Bouton du jeu en trois parties : seule la partie dessinée de l'image (le reste est vide)
		GameButton(b, "gameUp", tex.button)
		GameButton(b, "gameDown", tex.buttonDown)
		if not b.gameLight then
			b.gameLight = b:CreateTexture(nil, "HIGHLIGHT")
			b.gameLight:SetBlendMode("ADD")
			b.gameLight:SetAllPoints()
		end
		b.gameLight:SetTexture(tex.buttonLight)
		b.gameLight:SetTexCoord(0, 0.625, 0, 0.6875)
		key = "gameUp"
	elseif kit == "MMO" then
		Layer(b, "plate", tex.plate, "BACKGROUND", SLICES)
		Layer(b, "plateDown", tex.plateDown, "BACKGROUND", SLICES)
		key = "plate"
	end
	if not b.pressHooked then
		b.pressHooked = true
		b:HookScript("OnMouseDown", function(self)
			local down = PRESSED[self.restKey]
			if down then ShowLayer(self, down) end
		end)
		b:HookScript("OnMouseUp", function(self) ShowLayer(self, self.restKey) end)
	end
	b.restKey = key
	ShowLayer(b, key)
	-- Bouton posé sur une image du jeu (Classique, plaque) : jamais sous 24 px, sinon le texte touche le bord bas de
	-- l'image (maquette : boutons de 24) ; seule la hauteur ainsi relevée revient dans les autres thèmes (la croix
	-- et un bouton agrandi par sa fenêtre gardent la leur). Un choix côte à côte (segment) garde la sienne : il
	-- tient dans sa rangée.
	local floor = not segment and (key == "gameUp" or key == "plate") and BUTTON_MIN_H or 0
	if floor > 0 and b:GetHeight() < floor then
		b.baseH = b.baseH or b:GetHeight()
		b:SetHeight(floor)
	elseif floor == 0 and b.baseH then
		b:SetHeight(b.baseH)
		b.baseH = nil
	end
	local textured = key ~= nil
	SetInkStop(b, textured) -- texte sur la plaque ou l'onglet : jamais à l'encre, même posé sur une page de parchemin
	-- Image du jeu avec son propre reflet au survol : pas de bordure qui s'allume en plus (Glow)
	b.gameLook = key == "cross" or kit == "CLASSIC" and (not b.isTab or b.textTab and gameTabs) and true or false
	b.bg:SetShown(not textured)
	b.border:SetShown(not textured)
	if b.label then b.label:SetShown(key ~= "cross") end
	if b.gameLight then b.gameLight:SetShown(key == "gameUp") end
	if b.glow then b.glow:SetAlpha(0) end
	Engrave(b, textured)
	if b.primary then -- bouton principal (« Enregistrer mes réglages ») : plein d'or et texte sombre en Moderne ; les
		-- thèmes à images gardent leur plaque, le contraste élevé son bouton sombre
		local gold = kit == "MODERN"
		UI.Paint(b.bg, gold and "gold" or "panel")
		UI.Paint(b.label, gold and "bg" or "btext")
	end
	if b.textTab then -- onglet de partie (UI.Tab) : sans image d'onglet, un simple texte souligné quand il est actif
		-- Nom à la hauteur que le jeu donne à ses onglets ; centré sur les autres
		b.gameTab = key == "gameTab" or key == "gameTabOn"
		local y = b.gameTab and b.textY or 0
		if b.labelY ~= y then
			b.labelY = y
			b.label:ClearAllPoints()
			b.label:SetPoint("LEFT", 6, y)
			b.label:SetPoint("RIGHT", -6, y)
		end
		b.bg:Hide()
		b.border:Hide()
		b.textured = textured
		b.pageTab = pageTab
		b.under:SetShown(not textured and b.active)
		TabInk(b)
	end
end

-- Onglet actif ou non : change d'image dans les thèmes Classique et MMORPG
function UI.SetTab(b, active)
	b.isTab, b.active = true, active and true or false
	UI.styles.button(b, UI.Kit())
end

-- Onglet d'une partie de chapitre (fenêtre d'options) : sa largeur suit son nom. Moderne et thèmes sans image
-- d'onglet : texte seul, souligné de l'accent quand il est actif ; ailleurs, l'image d'onglet du thème.
function UI.Tab(parent, text, onClick)
	local b = UI.Button(parent, text, 48, 24, onClick)
	b.label:SetJustifyH("CENTER")
	local name = math.ceil(b.label:GetStringWidth())
	b:SetWidth(math.max(48, name + 20))
	b.under = UI.Paint(UI.Tex(b, "ARTWORK"), "accent")
	b.under:SetHeight(2)
	b.under:SetPoint("BOTTOM") -- souligné sur toute la largeur du nom, pas plus
	b.under:SetWidth(name)
	b.textTab = true
	b:HookScript("OnEnter", function(self) self.hover = true TabInk(self) end)
	b:HookScript("OnLeave", function(self) self.hover = false TabInk(self) end)
	UI.SetTab(b, false)
	return b
end

-- Écart entre deux onglets de partie : celui de la maquette (18 pixels) dans les thèmes habillés (Classique, MMORPG,
-- classes, Noël ; s27 et s30), le petit écart des onglets en texte du Moderne et du contraste élevé
function UI.TabGap()
	local kit = UI.Kit()
	return (kit == "MODERN" or kit == "FLAT") and 4 or 18
end

-- Trait sous une rangée d'onglets : l'or du jeu à 25 % sous les onglets du Classique, le trait du thème ailleurs
function UI.TabLine(parent)
	local t = UI.Tex(parent, "ARTWORK")
	t:SetHeight(1)
	return UI.Style(t, "tabLine")
end

function UI.styles.tabLine(t, kit)
	local classic = kit == "CLASSIC"
	UI.Paint(t, classic and "gold" or "line", classic and 0.25 or nil)
end

-- Congère de neige du thème (Noël : l'atlas du jeu perks-theme-winterveil-tp-topbig, 527 × 108) posée sur le haut
-- d'un bouton, débordant de 7 pixels de chaque côté et de 9 au-dessus (maquette 10m, « Nouveautés ») ; cachée dans
-- les autres thèmes et si le jeu n'a plus l'atlas
function UI.Snowdrift(b)
	local t = b:CreateTexture(nil, "OVERLAY")
	t:SetPoint("TOPLEFT", -7, 9)
	t:SetPoint("TOPRIGHT", 7, 9)
	t:SetHeight(15)
	return UI.Style(t, "snowdrift")
end

function UI.styles.snowdrift(t, kit)
	local atlas = GameAtlas(Images(kit).snowdrift)
	if atlas then SetSkinAtlas(t, atlas) else Release(t) end
	t:SetShown(atlas and true or false)
end

-- Plaque de lecture, enchâssée dans la matière du thème (cadre, barre latérale, en-tête et pied restent en matière) :
-- un fond plus sombre et calme, une ombre d'un pixel en haut et à gauche, un liseré clair en bas et à droite. Posée
-- sur le cadre owner (calque BORDER : sous tout ce que ses enfants dessinent) ; ses couleurs suivent le thème.
-- plate:SetPoint(...) la place comme une texture. Une fenêtre qui a la sienne ne prend jamais la vitre (Glass).
local Plate
-- Montre ou cache une plaque de lecture et ses liserés
local function ShowPlate(plate, shown)
	plate:SetShown(shown)
	plate.shadowTop:SetShown(shown)
	plate.shadowLeft:SetShown(shown)
	plate.lipBottom:SetShown(shown)
	plate.lipRight:SetShown(shown)
end

-- Barre latérale d'une grande fenêtre (options, nouveautés) : à gauche, de head pixels sous le haut jusqu'à foot
-- pixels du bas, sur un ton à part de la page (side, sideAlpha), habillée par le thème (dégradé du druide, reflet du
-- paladin) et fermée à droite par un trait fin
function UI.SidePanel(window, width, head, foot)
	local side = CreateFrame("Frame", nil, window)
	side:SetPoint("TOPLEFT", 10, -head)
	side:SetPoint("BOTTOMLEFT", 10, foot)
	side:SetWidth(width)
	side.bg = UI.Paint(UI.Tex(side, "BACKGROUND"), "side", "sideAlpha")
	side.bg:SetAllPoints()
	UI.Style(side, "sidebar")
	side.line = UI.Paint(UI.Tex(side, "ARTWORK"), "line")
	side.line:SetWidth(1)
	side.line:SetPoint("TOPRIGHT")
	side.line:SetPoint("BOTTOMRIGHT")
	return side
end

function UI.ReadingPlate(owner)
	owner.plated = true
	if owner.glass then ShowPlate(owner.glass, false) end
	return Plate(owner)
end

function Plate(owner)
	local plate = UI.Paint(UI.Tex(owner, "BORDER"), "bg", "plateAlpha", 0.6)
	plate:SetDrawLayer("BORDER", -2)
	local function Edge(from, to, size, role, alpha, factor)
		local t = UI.Paint(UI.Tex(owner, "BORDER"), role, alpha, factor)
		t:SetDrawLayer("BORDER", -1)
		t:SetPoint(from, plate, from)
		t:SetPoint(to, plate, to)
		if from == "TOPLEFT" and to == "TOPRIGHT" or from == "BOTTOMLEFT" and to == "BOTTOMRIGHT" then
			t:SetHeight(size)
		else
			t:SetWidth(size)
		end
		return t
	end
	plate.shadowTop = Edge("TOPLEFT", "TOPRIGHT", 1, "bg", 0.9, 0.2)
	plate.shadowLeft = Edge("TOPLEFT", "BOTTOMLEFT", 1, "bg", 0.9, 0.2)
	plate.lipBottom = Edge("BOTTOMLEFT", "BOTTOMRIGHT", 1, "line", 0.55)
	plate.lipRight = Edge("TOPRIGHT", "BOTTOMRIGHT", 1, "line", 0.55)
	return plate
end

-- Case à cocher. Moderne et contraste élevé : carré plat, la coche est une rune. Classique : case et coche du jeu.
-- MMORPG et thèmes habillés : creux cerclé d'or (image), la coche est une rune. Sur une page de parchemin : creux
-- clair au trait d'encre, la coche est une rune rouge sombre.
-- c.indent : la case commence à cette distance du bord gauche (ligne de la page d'options : la rune d'or d'un
-- réglage changé se pose devant, dans cette marge)
function UI.styles.check(c, kit)
	local tex = Inked(c) and NO_IMAGES or Images(kit)
	local indent = c.indent or 0
	c.box:ClearAllPoints()
	c.mark:ClearAllPoints()
	c.box:SetTexCoord(0, 1, 0, 1)
	if tex.box then
		local size = kit == "CLASSIC" and 22 or 18
		c.box:SetTexture(tex.box)
		c.box:SetVertexColor(1, 1, 1, 1)
		c.box:SetSize(size, size)
		c.box:SetPoint("LEFT", indent + (kit == "CLASSIC" and -3 or -1), 0)
		c.border:Hide()
	else
		c.box:SetTexture(WHITE)
		c.box:SetSize(16, 16)
		c.box:SetPoint("LEFT", indent, 0)
		c.border:Show()
	end
	if tex.check then
		c.mark:SetTexture(tex.check)
		c.mark:SetTexCoord(0, 1, 0, 1)
		c.mark:SetVertexColor(1, 1, 1, 1)
		c.mark:SetAllPoints(c.box)
	else
		UI.CutRune(c.mark, 20, 12) -- sa couleur d'accent revient au repeint du thème (UI.ApplySkin, avant les styles)
		c.mark:SetPoint("CENTER", c.box)
	end
	c.label:ClearAllPoints()
	c.label:SetPoint("LEFT", indent + 24, 0) -- même place dans chaque thème : les noms des lignes s'alignent
end

-- Champ de saisie, liste ou zone de texte (élément avec .bg et, s'il en a une, .border).
-- Moderne : fond uni et bordure fine. Classique et MMORPG : champ creusé (image). Sur une page de parchemin : creux
-- clair au trait d'encre (couleurs de l'encre, sans image).
function UI.styles.field(f, kit)
	local file = not Inked(f) and Images(kit).field
	if file then Layer(f, "field", file, "BACKGROUND", SLICES, f.bg) end
	ShowLayer(f, file and "field" or nil)
	f.bg:SetAlpha(file and 0 or 1)
	if f.border then f.border:SetShown(not file or f.focused) end
end

-- Pour un fond de zone (texture seule, sans cadre) : habillé comme un champ
function UI.Field(frame, bg, border)
	frame.bg, frame.border = bg, border
	return UI.Style(frame, "field")
end

-- Cadre d'une zone de démonstration (case témoin, faux groupe ; élément avec .border, un trait fin) : l'image du
-- thème s'il en a une (« witness », qui peut déborder de la zone), sinon le trait.
-- Un cadre pris dans un atlas du jeu (MMORPG : celui du journal de quêtes) a son propre calque : un même calque
-- passé d'un atlas à un fichier puis revenu garderait le fichier. dark : fond sombre opaque sous la case (f.bg,
-- dont l'opacité d'origine est f.shade), qui se détache du parchemin.
local NO_OUTSET = { 0, 0, 0, 0 }
function UI.styles.frame(f, kit)
	local spec = Images(kit).witness
	if spec and spec.atlas and not GameAtlas(spec.atlas) then spec = nil end
	local key = spec and (spec.atlas and "witnessAtlas" or "witness")
	if spec then
		local tint = Tint()
		local t = spec.atlas and AtlasLayer(f, key, spec.atlas, nil, "BORDER")
			or Layer(f, key, spec.file, "BORDER", spec.margins or SLICES)
		local o = spec.outset or NO_OUTSET
		t:SetVertexColor(tint[1], tint[2], tint[3])
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", -o[1], o[2])
		t:SetPoint("BOTTOMRIGHT", o[3], -o[4])
	end
	ShowLayer(f, key)
	f.border:SetShown(not spec)
	if f.bg and f.shade then
		if spec and spec.dark then f.bg:SetVertexColor(0.05, 0.04, 0.03, 0.96) else f.bg:SetVertexColor(0, 0, 0, f.shade) end
	end
end

-- Page de parchemin d'un thème qui en a (tex.page) : side = "left" (sous la page d'un chapitre), "right" (sous la
-- case témoin) ou "ribbon" (le ruban de la pliure). Posée sur owner, au calque et au sous-niveau donnés (au-dessus
-- du fond, sous tout le reste) ; cachée dans les autres thèmes. owner:SetPoint(...) la place comme une texture.
function UI.PageArt(owner, side, layer, sublevel)
	local t = owner:CreateTexture(nil, layer or "BORDER", nil, sublevel or 0)
	t.pageSide = side
	return UI.Style(t, "page")
end

-- Voile clair posé sur chaque page (maquette 10m2 : parchemin éclairci, rgba(250,238,208,.5)), jamais sur le ruban
local PAGE_VEIL = { 0.98, 0.933, 0.816, 0.5 }

function UI.styles.page(t, kit)
	local page = Pages(Images(kit))
	local atlas = page and GameAtlas(page[t.pageSide])
	local shown = atlas and true or false
	if atlas then SetSkinAtlas(t, atlas) else Release(t) end
	t:SetShown(shown)
	if t.pageSide == "ribbon" then return end
	if shown and not t.veil then
		local layer, sublevel = t:GetDrawLayer()
		t.veil = t:GetParent():CreateTexture(nil, layer, nil, math.min((sublevel or 0) + 1, 7))
		t.veil:SetTexture(WHITE)
		t.veil:SetVertexColor(PAGE_VEIL[1], PAGE_VEIL[2], PAGE_VEIL[3], PAGE_VEIL[4])
		t.veil:SetAllPoints(t)
	end
	if t.veil then t.veil:SetShown(shown) end
end

-- Place à laisser aux ornements des pages de parchemin (« top » : haut de la page droite, « bottom » : bas de la
-- page gauche), 0 sans pages
function UI.PageMargin(edge)
	local page = Pages(Images(UI.Kit()))
	return page and page[edge] or 0
end

-- Pied d'une fenêtre relevé au-dessus du bord du bas d'un cadre épais (metal.foot, MMORPG), 0 sinon. Gardé si le jeu
-- n'a plus la mise en page : la bordure dorée de remplacement (24 pixels) est presque aussi haute
function UI.FootLift()
	local metal = Images(UI.Kit()).metal
	return metal and metal.foot or 0
end

function UI.Framed(frame)
	return UI.Style(frame, "frame")
end

-- Séparateur de rubrique. Moderne : trait coupé par une rune. Classique : simple trait doré du jeu. Thème à trait
-- du jeu (tex.divider, MMORPG) : ce trait seul, 150 × 15, à gauche (f.align = "CENTER" : au milieu) ; le jeu
-- l'étire en largeur à 15 de haut (QuestMapFrame.xml). Créé au premier thème qui en a un.
local DIVIDER_W, DIVIDER_H = 150, 15
function UI.styles.divider(f, kit)
	local atlas = GameAtlas(Images(kit).divider)
	if atlas and not f.art then
		f.art = f:CreateTexture(nil, "ARTWORK")
		f.art:SetSize(DIVIDER_W, DIVIDER_H)
		f.art:SetPoint(f.align or "LEFT")
	end
	if f.art then
		if atlas then SetSkinAtlas(f.art, atlas) else Release(f.art) end
		f.art:SetShown(atlas and true or false)
	end
	local rune = kit ~= "CLASSIC" and not atlas
	f.rune:SetShown(rune)
	f.left:SetShown(not atlas)
	f.right:SetShown(rune)
	if atlas then return end
	f.left:ClearAllPoints()
	f.left:SetPoint("LEFT")
	f.left:SetPoint("RIGHT", rune and f.rune or f, rune and "LEFT" or "RIGHT", rune and -5 or 0, 0)
end

-- Réglage qui s'allume ou s'éteint dans la page d'options : la case à coche runique du thème, à droite de son
-- libellé (nom à gauche, commande à droite). Jamais d'interrupteur de téléphone (règle 5 de la refonte).
function UI.styles.switch(c, kit)
	UI.styles.check(c, kit)
	c.box:ClearAllPoints()
	c.box:SetPoint("RIGHT", kit == "CLASSIC" and 3 or 0, 0)
	c.label:ClearAllPoints()
	c.label:SetPoint("LEFT")
	c.label:SetPoint("RIGHT", c.box, "LEFT", -10, 0)
	c.label:SetJustifyH("LEFT")
end

-- Un choix d'une rangée de choix côte à côte. Choisi : fond d'accent rectangulaire (Moderne, l'or du logo, et
-- contraste élevé), bouton du jeu (Classique) ou plaque dorée (MMORPG). Les autres restent transparents.
function UI.styles.segment(b, kit)
	UI.styles.button(b, kit, true)
	local textured = b.restKey ~= nil
	if not b.selected then
		b.restKey = nil -- pas de plaque enfoncée au clic
		ShowLayer(b, nil)
		Engrave(b, false) -- sans plaque, rien où graver
		SetInkStop(b, false) -- écrit à même la page
	end
	b.gameLook = b.selected and kit == "CLASSIC"
	if b.gameLight then b.gameLight:SetShown(b.gameLook) end
	b.bg:SetShown(b.selected and not textured)
	b.border:Hide()
	UI.Paint(b.label, b.selected and (textured and "btext" or "bg") or "dim")
end

-- Marque du chapitre ouvert (champ sideMark du thème) : trait plein contre le bord gauche, et lueur de la couleur
-- d'un rôle qui part de la gauche et s'éteint aux trois quarts du bouton. Créés au premier thème qui en a une.
local SHEEN = 144 -- longueur de la lueur (le bouton en fait 192)
local function SideMark(b, mark)
	if mark and not b.bar then
		b.bar = b:CreateTexture(nil, "BORDER")
		b.bar:SetTexture(WHITE)
		b.bar:SetPoint("TOPLEFT")
		b.bar:SetPoint("BOTTOMLEFT")
		b.sheen = b:CreateTexture(nil, "BACKGROUND", nil, 2)
		b.sheen:SetTexture(WHITE)
		b.sheen:SetPoint("TOPLEFT")
		b.sheen:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", SHEEN, 0)
	end
	if not b.bar then return end
	b.bar:SetShown(mark and mark.bar ~= nil or false)
	b.sheen:SetShown(mark and mark.glow ~= nil or false)
	if mark and mark.bar then
		Line(b.bar, false, mark.bar)
		Paint(b.bar, mark.role) -- repris ici à chaque changement de thème, sans passer par la liste de UI.Paint
	end
	if mark and mark.glow then -- un dégradé : repris ici à chaque changement de thème, jamais par UI.Paint
		local c = UI[mark.role]
		b.sheen:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], mark.glow), CreateColor(c[1], c[2], c[3], 0))
	end
end

-- Bouton de chapitre de la barre latérale. Ouvert : fond léger et bordure, nom en clair (doré en Classique et
-- MMORPG), rune dorée. Fermé : nom et rune discrets. Police des titres en MMORPG, sauf si le thème garde celle du
-- jeu aux noms des chapitres (sideFont). Un thème peut remplacer la bordure
-- du chapitre ouvert par sa marque (sideMark) et donner une matière aux runes (runeStyle) ; ni l'une ni l'autre en
-- contraste élevé.
function UI.styles.side(b, kit)
	local active, rounded = b.active, kit == "MODERN"
	local mark = active and kit ~= "FLAT" and UI.skin.sideMark or nil
	b.bg:SetShown(active and not rounded)
	b.round:SetShown(active and rounded)
	b.border:SetShown(active and not mark)
	b.border:SetRounded(rounded)
	SideMark(b, mark)
	UI.Paint(b.label, active and ((kit == "CLASSIC" or kit == "MMO") and "gold" or "text") or "dim")
	UI.Paint(b.rune, active and "gold" or "dim", active and 1 or 0.7)
	UI.RuneMatter(b.rune, "ARTWORK", active and 1 or 0.4)
	-- Une seule taille dans tous les thèmes (demande de l'auteur, 11/12 : noms des chapitres uniformes), seule la
	-- police change
	local mmo = kit == "MMO" and UI.skin.sideFont ~= "STANDARD"
	if b.label:SetFont(Z.FontFor(mmo and UI.skin.headFont), 13, "") == false then
		b.label:SetFont(UI.Font(), 13, "")
	end
	if b.Light then b:Light() end
end

-- Barre latérale (élément avec .bg, le fond peint) : un thème peut la faire descendre vers une couleur plus profonde
-- (sideFade) ou faire briller son bord droit (sideGlint), par des calques à part posés sur le fond, qui garde sa
-- couleur. Chacun est créé au premier thème qui en a un ; rien en contraste élevé.
local GLINT = 28 -- largeur du reflet du bord droit (il s'arrête sous les chiffres, avant les noms des chapitres)
local function Overlay(f, key, color, place)
	local t = f[key]
	if color and not t then
		t = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		t:SetTexture(WHITE)
		place(t, f.bg)
		f[key] = t
	end
	if t then t:SetShown(color and true or false) end
	return color and t
end
local function Whole(t, bg) t:SetAllPoints(bg) end
local function RightEdge(t, bg)
	t:SetPoint("TOPRIGHT", bg)
	t:SetPoint("BOTTOMRIGHT", bg)
	t:SetWidth(GLINT)
end
function UI.styles.sidebar(f, kit)
	local plain, fade, glint = kit == "FLAT", UI.skin.sideFade, UI.skin.sideGlint
	local t = Overlay(f, "fade", not plain and fade, Whole)
	if t then -- dégradé vertical : la couleur en bas, transparent en haut
		t:SetGradient("VERTICAL", CreateColor(fade[1], fade[2], fade[3], fade[4]), CreateColor(fade[1], fade[2], fade[3], 0))
	end
	t = Overlay(f, "glint", not plain and glint, RightEdge)
	if t then -- dégradé horizontal : transparent à gauche, la couleur contre le bord
		t:SetGradient("HORIZONTAL", CreateColor(glint[1], glint[2], glint[3], 0), CreateColor(glint[1], glint[2], glint[3], glint[4]))
	end
end

----------------------------------------------------------------------------------------------------
-- Éléments des fenêtres
----------------------------------------------------------------------------------------------------
-- Bulle d'un bouton ou d'un lien (champ tip) et clic (son, puis onClick) : communs à UI.Button et UI.Link
-- (champ spellID : la bulle du sort du jeu d'abord, la phrase du champ tip dessous)
local function ShowTip(self)
	if not (self.tip or self.spellID) then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	if self.spellID then
		GameTooltip:SetSpellByID(self.spellID)
		if self.tip then GameTooltip:AddLine(self.tip, 0.8, 0.8, 0.8, true) end
	else
		GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
	end
	GameTooltip:Show()
end
local function Clicked(self, button)
	Click()
	if self.onClick then self.onClick(self, button) end
end

function UI.Button(parent, text, width, height, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, height)
	b.bg = UI.Paint(UI.Tex(b, "BACKGROUND"), "panel")
	b.bg:SetAllPoints()
	b.border = UI.Paint(UI.Border(b, 1), "line")
	b.label = UI.Label(b, 12, nil, "btext")
	b.label:SetPoint("LEFT", 6, 0)
	b.label:SetPoint("RIGHT", -6, 0)
	b.label:SetWordWrap(false)
	b.label:SetText(text or "")
	b:SetScript("OnEnter", function(self)
		Glow(self, true)
		ShowTip(self)
	end)
	b:SetScript("OnLeave", function(self)
		Glow(self, false)
		GameTooltip:Hide()
	end)
	b.onClick = onClick
	b:SetScript("OnClick", Clicked)
	return UI.Style(b, "button")
end

-- Un bouton tient son nom sur une ligne sans le couper (maquette des options) : élargi au besoin, jamais rétréci
function UI.FitButton(b)
	local need = math.ceil(b.label:GetUnboundedStringWidth()) + 16 -- (GetStringWidth : la largeur déjà coupée par le bouton)
	if b:GetWidth() < need then b:SetWidth(need) end
	return b
end

-- Lien de texte (maquette des options : « Rétablir cette page », « Rejouer », « Annuler mes changements ») : des
-- mots à la couleur du rôle, soulignés au survol, sans plaque ni bordure, jamais sur deux lignes. Sa largeur suit
-- son texte : b:Write(texte) le change et la refait. Bulle : b.tip.
function UI.Link(parent, text, role, onClick, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(20)
	b.isLink = true
	b.label = UI.Label(b, size or 12, nil, role)
	b.label:SetPoint("LEFT")
	b.label:SetWordWrap(false)
	b.under = UI.Paint(UI.Tex(b, "ARTWORK"), role)
	b.under:SetHeight(1)
	b.under:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -1)
	b.under:SetPoint("TOPRIGHT", b.label, "BOTTOMRIGHT", 0, -1)
	b.under:Hide()
	function b.Write(self, value)
		self.label:SetText(value or "")
		self:SetWidth(math.max(1, math.ceil(self.label:GetStringWidth())))
	end
	b:Write(text)
	b:SetScript("OnEnter", function(self)
		self.under:Show()
		ShowTip(self)
	end)
	b:SetScript("OnLeave", function(self)
		self.under:Hide()
		GameTooltip:Hide()
	end)
	b.onClick = onClick
	b:SetScript("OnClick", Clicked)
	return b
end

-- Bouton plat (maquette des options, lignes de « Mes raccourcis ») : un texte à gauche, sans plaque ni bordure ;
-- le survol est montré par la ligne qui le porte. Bulle : b.tip. b.label sert aussi à l'attente d'un raccourci.
function UI.Flat(parent, width, height, onClick, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, height)
	b.label = UI.Label(b, size or 12)
	b.label:SetPoint("LEFT")
	b.label:SetPoint("RIGHT")
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b:SetScript("OnEnter", ShowTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b.onClick = onClick
	b:SetScript("OnClick", Clicked)
	return b
end

-- Après chaque mise à jour d'un réglage affiché : sa rune des réglages changés suit (UI.ChangedRune)
local function Changed(widget)
	if widget.changed then widget.changed:Update() end
end

-- Case à cocher, libellé à droite (« check ») ou à gauche (« switch », lignes de la page d'options) : même
-- fonctionnement, seule la place change. get() donne l'état, set(valeur) l'enregistre. Cochée d'un clic, la rune
-- apparaît en fondu court (0,15 s, rien en animations réduites).
local function Toggle(parent, label, get, set, kind)
	local c = CreateFrame("Button", nil, parent)
	c:SetSize(250, kind == "switch" and 26 or 20)
	c.box = UI.Paint(UI.Tex(c, "BACKGROUND"), "panel")
	c.border = UI.Paint(UI.Border(c, 1), "line")
	c.border:ClearAllPoints()
	c.border:SetAllPoints(c.box)
	c.mark = UI.Paint(UI.Tex(c, "ARTWORK"), "accent")
	c.markIn = c.mark:CreateAnimationGroup()
	AlphaAnim(c.markIn, 0, 1, 0.15)
	c.label = UI.Label(c, 12)
	c.label:SetText(label)
	c.Update = function(self, animate)
		self.on = get() and true or false
		self.mark:SetShown(self.on)
		self.markIn:Stop()
		if animate and self.on and not UI.Calm() then self.markIn:Play() end
		Changed(self)
	end
	c:SetScript("OnClick", function(self)
		Click()
		set(not get())
		self:Update(true)
		UI.Confirm(self)
	end)
	c:SetScript("OnShow", function(self) self:Update() end)
	c.on = get() and true or false
	UI.Style(c, kind)
	c:Update()
	return c
end

function UI.Check(parent, label, get, set)
	return Toggle(parent, label, get, set, "check")
end

-- Réglage qui s'allume ou s'éteint : libellé à gauche, case à droite (le nom est resté, l'allure a changé)
function UI.Switch(parent, label, get, set)
	return Toggle(parent, label, get, set, "switch")
end

-- Molette passée à la page qui défile autour de « frame » (s'il y en a une)
local function PassWheel(frame, delta)
	local p = frame:GetParent()
	while p do
		if p.offset and p.ScrollTo then -- une page de UI.Scroll
			local wheel = p:GetScript("OnMouseWheel")
			if wheel then wheel(p, delta) end
			return
		end
		p = p:GetParent()
	end
end

-- Curseur à pas (maquette de la refonte, sous-lot 10b) : flèche discrète, rail fin, flèche, puis la valeur et son
-- unité dans un petit champ. La part remplie du rail dit où en est la valeur entre ses limites ; un trait d'or
-- marque la valeur d'installation (SetMark, posé par UI.ChangedRune). Un clic sur le rail y porte la valeur, le
-- glisser la suit (seulement pendant qu'on le tient). La valeur se saisit aussi au clavier (clic dessus, Entrée) :
-- le champ ne montre alors que le nombre. La molette change le nombre seulement quand la valeur est active (après un
-- clic dessus) ou avec Maj : sinon elle fait défiler la page, sans changer un réglage au passage. Un nombre saisi ou
-- pointé est ramené entre les limites et sur le pas le plus proche. unit : « % », « px »... (Z.limits), après une
-- espace insécable : le nombre et son unité ne se séparent jamais. min : un nombre, ou une fonction relue à chaque
-- Update quand le minimum dépend d'un autre réglage (taille des cases selon la forme).
local RAIL_W, RAIL_H, BAR_H, ARROW_W, VALUE_W = 128, 16, 3, 16, 40
local NBSP = "\194\160"
UI.NBSP = NBSP
function UI.PlainSpaces(plain) -- vrai : une espace ordinaire à la place (coréen, chinois)
	NBSP = plain and " " or "\194\160"
	UI.NBSP = NBSP
end

-- Légende (maquette, s30) : un nombre ou un mot court n'est jamais seul au bout ou au début d'une ligne. Deviennent
-- insécables : l'espace autour d'un nombre (« espacement 4 », « 3 joueurs »), après un mot d'une ou deux lettres
-- (« à dissiper », « en bas »), avant le dernier mot s'il est court, et avant les deux-points. Le jeu ne coupe pas
-- une ligne sur l'espace insécable (à tester en jeu, comme l'unité du curseur).
function UI.Unbreak(text)
	if type(text) ~= "string" or text == "" then return text end
	-- Jamais %s ni %S : selon la langue du système, ils prennent un octet de l'espace insécable
	text = " " .. text -- tête : un mot court en début de légende se lie aussi ; dernier mot : son point ne compte pas
	text = text:gsub("%f[^ ]([^ ][^ ]?) ", "%1" .. NBSP) -- « à », « en » (en octets : « à » en compte deux)
	text = text:gsub("([^ ]) ([^ ][^ ]?[^ ]?[%.,;!?]?)$", "%1" .. NBSP .. "%2"):gsub("([^ ]) :", "%1" .. NBSP .. ":")
	return (text:sub(2):gsub("([0-9]) ", "%1" .. NBSP):gsub(" ([0-9])", NBSP .. "%1"))
end

----------------------------------------------------------------------------------------------------
-- Bande d'illustration (maquette de la refonte, sous-lot 10c) : de fausses cases côte à côte dans un cadre sombre,
-- chacune avec sa légende dessous. Sa palette claire est fixe, quel que soit le thème de la fenêtre : les cases y
-- sont posées comme à l'écran. Trop large pour sa place (page plus étroite d'un thème), tout le dessin se réduit à
-- la même échelle, cases et légendes ensemble. Jamais de vraie unité ni de bouton protégé : des fausses cases
-- (Z.FakeCell) dans l'état que la bande veut montrer (Z.FakePose), avec les vraies règles des cases.
--   draw() renvoie la liste des figures, puis l'écart entre elles (16 sinon) :
--     { { pose = Z.FakePose({...}), index = n, w = 140, h = 40, caption = "Légende" }, ... }
--     w et h : la place de la case ; la case garde les proportions de vos cases et s'y loge.
--     Dessin à la place d'une case (10e2a) : { kind = "rangs", build = function(parent) return frame end,
--     paint = function(frame) end, caption = ... } ; build une seule fois par place et par sorte, paint à chaque
--     redessin, qui donne aussi sa taille au dessin. br = true : la figure ouvre une nouvelle rangée (centrée).
--     captionW : largeur de sa légende (CAPTION_W sinon ; maquette : 250 pour une figure large, 10e2b).
--   keys : les réglages que la bande montre (une fonction : un texte qui dit un réglage en table, les coins par
--   classe). band.Changed() la redessine seulement si l'un d'eux (ou la taille des cases) a changé, en l'animant ; band:Update() la redessine toujours, sans animation (RefreshPage :
--   ouverture du chapitre, profil chargé).
-- Animations (après un réglage changé, page à l'écran) : les barres glissent vers leur nouvelle part, comme les
-- vraies cases avec « Barres animées » (c'est le jeu qui anime la barre, jamais sous « Animations réduites ») ; une
-- case dont la légende change (liseré, estompée, hors de portée...) paraît en fondu de 0,2 s (fondu court : permis
-- sous « Animations réduites »). Rien en boucle, rien qui joue fenêtre fermée.
-- Partie coupée (band.SetOff) : un voile gris sombre par-dessus, jamais une bande transparente sur la page du thème.
----------------------------------------------------------------------------------------------------
UI.BAND = { PAD_TOP = 13, PAD_BOTTOM = 9, PAD_X = 12, GAP = 16, ROW_GAP = 12, CAPTION_W = 150, CAPTION_GAP = 6, MIN_SCALE = 0.6,
	CAPTION_SIZE = 10.5, BG = { 0.031, 0.035, 0.043 }, LINE = { 0.227, 0.235, 0.259 }, MUTE = { 0.663, 0.675, 0.694 },
	VEIL = { 0.09, 0.09, 0.10, 0.62 }, FADE_FROM = 0.35, FADE = 0.2 }
local BAND_GLIDE = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut

-- Figure d'une bande qui mène à un réglage : son nom en bulle, un clic y mène (band.Go, posé par Options.lua)
-- Bulle d'un dessin qui mène à un réglage : son nom, et ce que fait un clic ; spell : un dessin qui montre un de
-- mes sorts donne d'abord la bulle du sort du jeu (fig.spell)
function UI.GoTip(owner, name, spell)
	if not name then return end
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	if spell then
		GameTooltip:SetSpellByID(spell)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(name, 1, 1, 1)
	else
		GameTooltip:SetText(name, 1, 1, 1)
	end
	GameTooltip:AddLine(L["Un clic mène au réglage."], 0.8, 0.8, 0.8, true)
	GameTooltip:Show()
end
local function FigureEnter(f)
	f.hover:Show()
	UI.GoTip(f, f.band.Name and f.band.Name(f.go), f.spell)
end
local function FigureLeave(f)
	f.hover:Hide()
	if GameTooltip:GetOwner() == f then GameTooltip:Hide() end
end
local function FigureClick(f, button)
	-- (relâché hors du dessin : rien, comme un vrai bouton)
	if button ~= "LeftButton" or not f.go or not f.band.Go or not f:IsMouseOver() then return end
	PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
	f.band.Go(f.go)
end
-- (aussi pour une partie d'un dessin qui mène à son réglage : f.hover, f.band, f.go ; Options.lua, rangées des recharges)
UI.FigureEnter, UI.FigureLeave, UI.FigureClick = FigureEnter, FigureLeave, FigureClick

function UI.Band(parent, width, draw, keys)
	local B = UI.BAND
	local band = CreateFrame("Frame", nil, parent)
	band:SetSize(width, 60)
	band.isBand = true -- (Options.lua : grisée sous son voile, redessinée par band.Changed)
	band.keys = keys -- réglages suivis (sa signature)
	band.inkStop = true -- fond sombre : jamais l'encre de la page de parchemin (MMORPG)
	band.bg = UI.Tex(band, "BACKGROUND", B.BG[1], B.BG[2], B.BG[3], 1)
	band.bg:SetAllPoints()
	band.border = UI.Border(band, 1)
	band.border:SetColor(B.LINE[1], B.LINE[2], B.LINE[3], 1)
	band.holder = CreateFrame("Frame", nil, band)
	band.figs = {}
	band.veil = CreateFrame("Frame", nil, band)
	band.veil:SetAllPoints()
	band.veil.tex = UI.Tex(band.veil, "OVERLAY", B.VEIL[1], B.VEIL[2], B.VEIL[3], B.VEIL[4])
	band.veil.tex:SetAllPoints()
	band.veil:SetAlpha(0)

	local signature
	local function Signature()
		local db, width, height = Z.db, Z.CellSize()
		local parts = { width, height }
		for _, key in ipairs(keys or {}) do parts[#parts + 1] = type(key) == "function" and key() or tostring(db[key]) end
		return table.concat(parts, "|")
	end

	function band:Update(animate)
		signature = Signature()
		local figs, gap = draw()
		gap = gap or B.GAP
		local glide = animate and Z.db.smooth and not UI.Calm() and BAND_GLIDE or nil
		local same = #figs == band.count -- (figures comparées place par place : seulement si leur nombre ne change pas)
		band.count = #figs
		local cellW, cellH = Z.CellSize()
		local x = 0
		local rows = { { figs = {} } } -- rangées de figures (br), centrées l'une sous l'autre
		for i, fig in ipairs(figs) do
			local f = band.figs[i]
			if not f then
				f = CreateFrame("Frame", nil, band.holder)
				f.arts = {} -- (f.cell, la fausse case, n'est faite qu'à la première figure qui en montre une)
				f.caption = UI.Text(f, B.CAPTION_SIZE)
				f.caption:SetTextColor(B.MUTE[1], B.MUTE[2], B.MUTE[3])
				f.caption:SetJustifyH("CENTER")
				f.caption:SetJustifyV("TOP")
				f.caption:SetSpacing(1)
				f.hover = UI.Tex(f, "BACKGROUND", 1, 1, 1, 0.05) -- éclairée au survol, comme une ligne de légende
				f.hover:SetPoint("TOPLEFT", -4, 4)
				f.hover:SetPoint("BOTTOMRIGHT", 4, -2)
				f.hover:Hide()
				f:SetScript("OnEnter", FigureEnter)
				f:SetScript("OnLeave", FigureLeave)
				f:SetScript("OnMouseUp", FigureClick)
				f.band = band
				band.figs[i] = f
			end
			-- une figure mène à son réglage (fig.go, sa clé) : rien ne se règle sur un dessin, chaque réglage n'a
			-- qu'un endroit ; une figure faite de vrais boutons (icônes « Lyo: », cases de la barre) n'en a pas
			f.go, f.spell = fig.go, fig.spell
			f:EnableMouse(fig.go ~= nil)
			if fig.br and #rows[#rows].figs > 0 then
				rows[#rows].width = x - gap
				rows[#rows + 1] = { figs = {} }
				x = 0
			end
			local row = rows[#rows]
			row.figs[#row.figs + 1] = f
			local shown, w, h, dx -- la case, ou le dessin de la figure ; dx : recul de la case (icônes hors de la case)
			for kind, art in pairs(f.arts) do art:SetShown(kind == fig.kind) end
			if fig.kind then
				if f.cell then f.cell:Hide() end
				shown = f.arts[fig.kind] or fig.build(f)
				f.arts[fig.kind] = shown
				shown:Show()
				fig.paint(shown)
				w, h = shown:GetWidth(), shown:GetHeight()
			else
				f.cell = f.cell or Z.FakeCell(f)
				shown = f.cell
				f.cell:Show()
				-- (icônes hors de la case, Z.SideRoom : la figure compte leur place, la case recule d'autant)
				local side = Z.SideRoom(cellW, cellH)
				local scale = math.min((fig.w or 140) / (cellW + side), (fig.h or 40) / cellH)
				f.cell:SetScale(scale)
				if fig.pose then fig.pose.glide = glide end
				Z.DrawFakeCell(f.cell, fig.index or 3, false, cellW, cellH, nil, fig.pose)
				w, h, dx = (cellW + side) * scale, cellH * scale, -side / 2
			end
			-- l'aspect de la case a changé (sa légende le dit) : elle paraît en fondu
			if animate and same and f.said and f.said ~= fig.caption then
				if not f.fade then
					f.fade = f:CreateAnimationGroup()
					AlphaAnim(f.fade, B.FADE_FROM, 1, B.FADE)
				end
				f.fade:Stop()
				f.fade:Play()
			end
			f.said = fig.caption
			local captionW = fig.captionW or B.CAPTION_W
			f.caption:SetWidth(captionW)
			f.caption:SetText(UI.Unbreak(fig.caption or ""))
			-- (2 pixels de marge : une largeur au pixel près peut renvoyer le dernier mot à la ligne)
			local fw = math.max(w, math.min(captionW, math.ceil(f.caption:GetStringWidth()) + 2))
			f.caption:SetWidth(fw)
			f:SetSize(fw, h + B.CAPTION_GAP + f.caption:GetStringHeight())
			shown:ClearAllPoints()
			shown:SetPoint("TOP", f, "TOP", dx or 0, 0)
			f.caption:ClearAllPoints()
			f.caption:SetPoint("TOP", f, "TOP", 0, -(h + B.CAPTION_GAP))
			f.x = x
			f:Show()
			x = x + fw + gap
			row.height = math.max(row.height or 0, f:GetHeight())
		end
		rows[#rows].width = x - gap
		for i = #figs + 1, #band.figs do band.figs[i]:Hide() end
		-- les rangées, centrées dans la plus large, l'une sous l'autre
		local total, y = 1, 0
		for _, row in ipairs(rows) do total = math.max(total, row.width) end
		for _, row in ipairs(rows) do
			for _, f in ipairs(row.figs) do
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", band.holder, "TOPLEFT", f.x + math.floor((total - row.width) / 2), -y)
			end
			y = y + (row.height or 0) + B.ROW_GAP
		end
		local tallest = math.max(1, y - B.ROW_GAP)
		-- trop large pour sa place : réduit à la même échelle (jamais en dessous de MIN_SCALE)
		local k = math.max(B.MIN_SCALE, math.min(1, (band:GetWidth() - 2 * B.PAD_X) / total))
		band.scale = k
		band.holder:SetScale(k)
		band.holder:SetSize(total, tallest)
		band.veil:SetFrameLevel(band:GetFrameLevel() + 50) -- au-dessus des cases et de leurs icônes
		-- (band.minHeight : place gardée pour ce qui est posé autour du dessin, les menus des coins ; le dessin y
		-- est centré en hauteur)
		local natural = math.floor(B.PAD_TOP + tallest * k + B.PAD_BOTTOM + 0.5)
		local height, was = math.max(band.minHeight or 0, natural), band:GetHeight()
		band.holder:ClearAllPoints()
		band.holder:SetPoint("TOP", band, "TOP", 0, -(B.PAD_TOP + math.floor((height - natural) / 2)) / k) -- (décalage compté à l'échelle du dessin)
		band:SetHeight(height)
		if height ~= was and band.Relayout then band.Relayout() end -- la page se range de nouveau
	end

	-- Après un changement : redessinée seulement si un réglage qu'elle montre a changé
	function band.Changed()
		if band.waiting then return end -- (premier dessin en attente, Options.lua : ILL.Later)
		if Signature() ~= signature then band:Update(true) end
	end

	-- Partie coupée : le voile paraît ou s'efface (fondu de 0,2 s quand la page est à l'écran)
	function band.SetOff(off, fade)
		band.off = off
		band.veil:SetAlpha(off and 1 or 0)
		if not fade then return end
		if not band.veilFade then
			band.veilFade = band.veil:CreateAnimationGroup()
			band.veilAnim = AlphaAnim(band.veilFade, 0, 1, 0.2)
		end
		band.veilFade:Stop()
		band.veilAnim:SetFromAlpha(off and 0 or 1)
		band.veilAnim:SetToAlpha(off and 1 or 0)
		band.veilFade:Play()
	end
	return band
end

-- Petite flèche du jeu (vers la droite, ou la gauche) sur un bouton de curseur
local function Arrow(b, left)
	b.arrow = UI.Paint(b:CreateTexture(nil, "OVERLAY"), "accent")
	b.arrow:SetTexture(GAME.arrow)
	b.arrow:SetSize(10, 10)
	b.arrow:SetPoint("CENTER")
	if left then b.arrow:SetRotation(math.pi) end
	return b
end

-- Flèche discrète du curseur : sans fond ni bordure, grise, claire au survol
local function StepArrow(parent, left, onClick)
	local b = Arrow(CreateFrame("Button", nil, parent), left)
	b:SetSize(ARROW_W, 20)
	UI.Paint(b.arrow, "dim")
	b:SetScript("OnClick", function() Click() onClick() end)
	b:SetScript("OnEnter", function(self) UI.Paint(self.arrow, "text") end)
	b:SetScript("OnLeave", function(self) UI.Paint(self.arrow, "dim") end)
	return b
end

function UI.Stepper(parent, label, min, max, step, get, set, unit)
	local readMin = type(min) == "function" and min
	if readMin then min = readMin() end
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(250, 22)
	s.label = UI.Label(s, 12)
	s.label:SetPoint("LEFT")
	s.label:SetText(label)
	s.unit = unit
	-- Valeur : petit champ habillé comme les autres, élargi pour une unité longue (jamais pliée)
	local e = CreateFrame("EditBox", nil, s)
	e:SetSize(VALUE_W, 20)
	e:SetPoint("RIGHT")
	e:SetAutoFocus(false)
	e:SetFont(UI.Font(), 11, "")
	e:SetJustifyH("CENTER")
	UI.Paint(e, "text")
	UI.Field(e, UI.Paint(UI.Tex(e, "BACKGROUND"), "panel"), UI.Paint(UI.Border(e, 1), "line"))
	e.bg:SetAllPoints()
	s.value = e
	-- Rail : un trait fin habillé comme un champ ; part remplie, trait d'or de l'installation, repère de la valeur.
	-- Le cadre garde 16 pixels de haut pour la souris.
	local rail = CreateFrame("Frame", nil, s)
	rail:SetSize(RAIL_W, RAIL_H)
	rail.bg = UI.Paint(UI.Tex(rail, "BACKGROUND"), "panel")
	rail.bg:SetPoint("LEFT")
	rail.bg:SetPoint("RIGHT")
	rail.bg:SetHeight(BAR_H)
	rail.border = UI.Paint(UI.Border(rail, 1), "line")
	rail.border:ClearAllPoints()
	rail.border:SetPoint("TOPLEFT", rail.bg, -1, 1)
	rail.border:SetPoint("BOTTOMRIGHT", rail.bg, 1, -1)
	rail.fill = UI.Paint(UI.Tex(rail, "ARTWORK"), "accent", 0.85)
	rail.fill:SetPoint("LEFT", rail.bg)
	rail.fill:SetHeight(BAR_H)
	rail.mark = UI.Paint(rail:CreateTexture(nil, "OVERLAY", nil, 1), "gold")
	rail.mark:SetTexture(WHITE)
	rail.mark:SetSize(1, 11)
	rail.mark:Hide()
	-- Trait vert (Largeur, Hauteur des cases) : la plus petite valeur où toutes les icônes se lisent (s.ReadGoal)
	rail.goal = rail:CreateTexture(nil, "OVERLAY", nil, 1)
	rail.goal:SetTexture(WHITE)
	rail.goal:SetVertexColor(UI.READ_GOOD[1], UI.READ_GOOD[2], UI.READ_GOOD[3], 1)
	rail.goal:SetSize(2, 11)
	rail.goal:Hide()
	rail.knobEdge = rail:CreateTexture(nil, "OVERLAY", nil, 2) -- liseré noir du repère
	rail.knobEdge:SetTexture(WHITE)
	rail.knobEdge:SetVertexColor(0, 0, 0, 1)
	rail.knobEdge:SetSize(10, 14)
	rail.thumb = UI.Paint(rail:CreateTexture(nil, "OVERLAY", nil, 3), "text")
	rail.thumb:SetTexture(WHITE)
	rail.thumb:SetSize(8, 12)
	s.rail = rail
	local function Offset(value) -- position d'une valeur dans le rail, en pixels depuis son bord gauche
		if max <= min then return 0 end
		return RAIL_W * math.max(0, math.min(1, (value - min) / (max - min)))
	end
	local function Place(t, value)
		t:ClearAllPoints()
		t:SetPoint("CENTER", rail, "LEFT", Offset(value), 0)
	end
	s.Text = function(value) -- la valeur en mots : le nombre, et son unité après une espace insécable
		return unit and (tostring(value) .. NBSP .. unit) or tostring(value)
	end
	s.Update = function(self)
		local low = readMin and readMin()
		if low and low ~= min then -- le rail change d'échelle : le trait d'or suit
			min = low
			if self.marked then Place(rail.mark, self.marked) end
		end
		if self.ReadGoal then -- (le trait vert suit la forme, l'autre côté de la case et les icônes réglées)
			local goal = self.ReadGoal()
			rail.goal:SetShown(goal ~= nil)
			if goal then Place(rail.goal, goal) end
		end
		local value = get()
		self.value:SetText(self.value:HasFocus() and tostring(value) or self.Text(value))
		Place(rail.thumb, value)
		Place(rail.knobEdge, value)
		local width = Offset(value)
		rail.fill:SetShown(width >= 1)
		rail.fill:SetWidth(math.max(width, 1))
		Changed(self)
	end
	-- Largeur du champ fixée une fois, pour la valeur la plus longue : le rail ne bouge jamais sous la souris, et les
	-- rails d'une page restent alignés. Un EditBox ne mesure pas son texte : un texte caché le fait.
	local measure = UI.Text(s, 11)
	measure:Hide()
	local widest = 0
	for _, value in ipairs({ min, max }) do
		measure:SetText(s.Text(value))
		widest = math.max(widest, math.ceil(measure:GetStringWidth() or 0))
	end
	e:SetWidth(math.max(VALUE_W, widest + 12))
	s.SetMark = function(_, value)
		s.marked = type(value) == "number" and value or nil
		rail.mark:SetShown(s.marked ~= nil)
		if s.marked then Place(rail.mark, value) end
	end
	local function apply(value, quiet)
		value = math.max(min, math.min(max, value))
		if value == get() then return s:Update() end
		set(value)
		s:Update()
		if quiet then s.dragged = true else UI.Confirm(s) end
	end
	local function change(delta) apply(get() + delta) end
	s.Snap = function(value)
		return math.max(min, math.min(max, min + math.floor((value - min) / step + 0.5) * step))
	end
	-- Valeur sous la souris (x : pixels depuis le bord gauche du rail)
	s.ValueAt = function(x)
		return s.Snap(min + (max - min) * math.max(0, math.min(1, x / RAIL_W)))
	end
	local function Follow()
		local left = rail:GetLeft()
		if not left then return end
		local value = s.ValueAt(GetCursorPosition() / rail:GetEffectiveScale() - left)
		if value ~= get() then apply(value, true) end -- souris tenue sans changer de cran : rien à refaire
	end
	local function Release(self)
		self:SetScript("OnUpdate", nil)
		if s.dragged then s.dragged = nil UI.Confirm(s) end
	end
	rail:EnableMouse(true)
	rail:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then return end -- le clic droit a un autre sens ailleurs (choix précédent)
		Click()
		Follow()
		self:SetScript("OnUpdate", Follow)
	end)
	rail:SetScript("OnMouseUp", Release)
	rail:SetScript("OnHide", Release)
	local function Wheel(self, delta)
		if (self.HasFocus and self:HasFocus()) or IsShiftKeyDown() then return change(delta > 0 and step or -step) end
		PassWheel(self, delta)
	end
	rail:EnableMouseWheel(true)
	rail:SetScript("OnMouseWheel", Wheel)
	e:EnableMouseWheel(true)
	e:SetScript("OnMouseWheel", Wheel)
	e:SetScript("OnEnterPressed", function(self)
		local number = self:GetText():gsub(NBSP, " "):match("^%s*(%-?[%d%.,]+)") -- l'unité tapée avec est permise
		local typed = number and tonumber((number:gsub(",", ".")))
		self:ClearFocus()
		if typed then apply(s.Snap(typed)) else s:Update() end
	end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() s:Update() end)
	e:SetScript("OnHide", e.ClearFocus) -- fenêtre fermée : le clavier revient au jeu
	e:SetScript("OnEditFocusGained", function(self)
		self.focused = true
		UI.Style(self, "field") -- bordure montrée pendant la saisie
		self:SetText(tostring(get())) -- le nombre seul, à saisir
		self:HighlightText()
	end)
	e:SetScript("OnEditFocusLost", function(self)
		self.focused = nil
		UI.Style(self, "field")
		self:HighlightText(0, 0)
		s:Update()
	end)
	e:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(L["Clic : saisir la valeur au clavier, ou l'ajuster à la molette. Maj + molette : la changer sans clic."], 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	e:SetScript("OnLeave", function() GameTooltip:Hide() end)
	s.plus = StepArrow(s, false, function() change(step) end)
	s.plus:SetPoint("RIGHT", e, "LEFT", -4, 0)
	rail:SetPoint("RIGHT", s.plus, "LEFT", -4, 0)
	s.minus = StepArrow(s, true, function() change(-step) end)
	s.minus:SetPoint("RIGHT", rail, "LEFT", -4, 0)
	s:SetScript("OnShow", s.Update)
	s:Update()
	return s
end

-- Choix parmi une liste : chaque clic passe au choix suivant (clic droit : précédent).
-- choices = { { valeur, "libellé" }, ... }
function UI.Cycle(parent, label, choices, get, set)
	local c = CreateFrame("Frame", nil, parent)
	c:SetSize(250, 22)
	c.label = UI.Label(c, 12)
	c.label:SetPoint("LEFT")
	c.label:SetText(label)
	local function index()
		local current = get()
		for i, choice in ipairs(choices) do
			if choice[1] == current then return i end
		end
		return 1
	end
	c.button = UI.Button(c, "", 130, 22, function(_, mouseButton)
		local i = index() + (mouseButton == "RightButton" and -1 or 1)
		if i > #choices then i = 1 elseif i < 1 then i = #choices end
		set(choices[i][1])
		c:Update()
		UI.Confirm(c)
	end)
	c.button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c.button:SetPoint("RIGHT")
	c.button.label:SetJustifyH("CENTER")
	UI.Paint(c.button.label, "accent")
	c.Update = function(self)
		self.button.label:SetText(choices[index()][2])
		Changed(self)
	end
	c:SetScript("OnShow", c.Update)
	c:Update()
	return c
end

-- Liste déroulante : le bouton d'un UI.Cycle ouvre le menu du jeu, un choix à pastille par possibilité. Sans le
-- menu du jeu, il reste un cycle (clic : suivant, clic droit : précédent). La petite flèche vers le bas dit « liste ».
-- Un choix peut porter un groupe en 3e place ({ valeur, "libellé", "groupe" }) : son titre s'écrit dans le menu
-- avant le premier choix du groupe (le cycle de repli reste une liste plate).
function UI.Dropdown(parent, label, choices, get, set)
	local c = UI.Cycle(parent, label, choices, get, set)
	local b = Arrow(c.button)
	b.arrow:ClearAllPoints()
	b.arrow:SetPoint("RIGHT", -6, 0)
	b.arrow:SetRotation(-math.pi / 2)
	b.label:SetPoint("RIGHT", b.arrow, "LEFT", -2, 0)
	local function choose(value)
		if get() == value then return end
		set(value)
		c:Update()
		UI.Confirm(c)
	end
	local function chosen(value) return get() == value end
	local cycle = b:GetScript("OnClick")
	b:SetScript("OnClick", function(self, mouseButton)
		if not (MenuUtil and MenuUtil.CreateContextMenu) then return cycle(self, mouseButton) end
		Click()
		GameTooltip:Hide() -- l'aide du bouton ne cache pas le menu
		MenuUtil.CreateContextMenu(self, function(_, root)
			local group
			for _, choice in ipairs(choices) do
				if choice[3] and choice[3] ~= group then group = choice[3] root:CreateTitle(group) end
				root:CreateRadio(choice[2], chosen, choose, choice[1])
			end
		end)
	end)
	return c
end

----------------------------------------------------------------------------------------------------
-- Briques de la fenêtre d'options à chapitres (1.26.0) : choix côte à côte, réglages fins repliables, rune des
-- réglages changés, page qui défile, bouton de chapitre. Toutes suivent le thème des fenêtres.
----------------------------------------------------------------------------------------------------

-- Choix côte à côte, pour 2 à 4 possibilités (au-delà, UI.Cycle ou UI.Dropdown). choices = { { valeur, "libellé" }, ... }
function UI.Segmented(parent, label, choices, get, set)
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(250, 26)
	s.label = UI.Label(s, 12)
	s.label:SetPoint("LEFT")
	s.label:SetJustifyH("LEFT")
	s.label:SetText(label)
	local strip = CreateFrame("Frame", nil, s)
	strip:SetPoint("RIGHT")
	strip.bg = UI.Paint(UI.Tex(strip, "BACKGROUND"), "panel")
	strip.bg:SetAllPoints()
	strip.border = UI.Paint(UI.Border(strip, 1), "line")
	s.strip = strip
	s.segments = {}
	local x = 2
	for i, choice in ipairs(choices) do
		local b = UI.Button(strip, choice[2], 10, 22, function()
			if get() == choice[1] then return end
			set(choice[1])
			s:Update()
			UI.Confirm(s)
		end)
		b.value = choice[1]
		b.label:SetJustifyH("CENTER")
		UI.Paint(b.bg, "accent", 0.85) -- fond du choix sélectionné (Moderne et contraste élevé), rectangulaire
		local width = math.max(48, math.ceil(b.label:GetStringWidth()) + 20)
		b:SetWidth(width)
		b:SetPoint("LEFT", strip, "LEFT", x, 0)
		x = x + width + 2
		s.segments[i] = b
	end
	strip:SetSize(x, 26)
	s.label:SetPoint("RIGHT", strip, "LEFT", -10, 0)
	s.Update = function(self)
		local current, kit = get(), UI.Kit()
		for _, b in ipairs(self.segments) do
			b.selected = b.value == current
			UI.styles.segment(b, kit)
		end
		Changed(self)
	end
	for _, b in ipairs(s.segments) do UI.Style(b, "segment") end
	s:SetScript("OnShow", s.Update)
	s:Update()
	return s
end

-- Vignette d'un choix (maquette des options, « .pick ») : un petit dessin en haut (t.art, que chaque chapitre
-- remplit), le nom du choix dessous, sur un fond de champ au trait fin. Survolée : trait plus clair et nom en clair ;
-- choisie (t:SetChosen(true)) : trait de l'accent et nom en clair. Largeur : 92 au moins, sinon celle du nom.
local PICK = { MIN_W = 92, TOP = 7, GAP = 5, BOTTOM = 5, TEXT_H = 12, SPACE = 8, GROUP_H = 16, CHIP_H = 22, CHIP_GAP = 5,
	CHIP_DOT = 14, SAYS_H = 13 }
UI.PICK = PICK

-- Sur une page de parchemin, l'encre « edge » vaut « line » : le survol y prend l'accent pour rester visible.
-- Commun aux vignettes de forme (Options.lua) : t.border, t.label, t.chosen, t.hover.
local function PickColors(t)
	local hover = Inked(t) and "accent" or "edge"
	UI.Paint(t.border, t.chosen and "accent" or t.hover and hover or "line")
	UI.Paint(t.label, (t.chosen or t.hover) and "text" or "dim")
end
UI.PickColors = PickColors

function UI.PickTile(parent, label, artHeight, onClick)
	local t = CreateFrame("Button", nil, parent)
	t.bg = UI.Paint(UI.Tex(t, "BACKGROUND"), "panel")
	t.bg:SetAllPoints()
	t.border = UI.Border(t, 1)
	t.art = CreateFrame("Frame", nil, t)
	t.art:SetSize(72, artHeight)
	t.art:SetPoint("TOP", 0, -PICK.TOP)
	t.label = UI.Label(t, 11, nil, "dim")
	t.label:SetPoint("BOTTOM", 0, PICK.BOTTOM)
	t.label:SetWordWrap(false)
	t.label:SetText(label)
	t:SetSize(math.max(PICK.MIN_W, math.ceil(t.label:GetStringWidth()) + 18),
		PICK.TOP + artHeight + PICK.GAP + PICK.TEXT_H + PICK.BOTTOM)
	t.SetChosen = function(self, chosen)
		self.chosen = chosen and true or false
		PickColors(self)
	end
	t:SetScript("OnEnter", function(self)
		self.hover = true
		PickColors(self)
		ShowTip(self)
	end)
	t:SetScript("OnLeave", function(self)
		self.hover = false
		PickColors(self)
		GameTooltip:Hide()
	end)
	t.onClick = onClick
	t:SetScript("OnClick", Clicked)
	t:SetChosen(false)
	return t
end

-- Choix en vignettes, pour un choix qui se voit (maquette : .lab et .pick) : le nom en petit et en gris au-dessus
-- (à x du bord gauche), les vignettes dessous, qui se partagent toute la largeur jusqu'à width, à parts égales ;
-- sur plusieurs rangées seulement si leurs noms ne tiennent pas. art = { height = n, draw = function(tile, value) }
-- facultatif : chaque chapitre y met ses dessins (sans art, une vignette garde une bande vide de 14 pixels).
-- art.state() facultatif : l'état des réglages que montrent les dessins ; tant qu'il ne change pas, les vignettes ne
-- sont pas redessinées (vignettes à fausses cases d'Apparence : les redessiner à chaque ouverture figeait le jeu).
-- art.says[valeur] facultatif : quelques mots en petit sous le nom de la vignette.
function UI.Picks(parent, label, choices, get, set, art, x, width)
	local p = CreateFrame("Frame", nil, parent)
	x, width = x or 0, width or 250
	p.label = UI.Label(p, 11.5, nil, "dim")
	p.label:SetPoint("TOPLEFT", x, -4)
	p.label:SetJustifyH("LEFT")
	p.label:SetWordWrap(false)
	p.label:SetText(label)
	p.runeY = 0 -- rune d'or d'un réglage changé : à la hauteur du nom (UI.ChangedRune)
	p.tiles = {}
	local height = art and art.height or 14
	local left, top, tileH = x, -20, 0
	local rows, row, group = {}, nil, nil
	p.groups = {} -- (plus de titres de groupe : le Thème des fenêtres les sépare d'un point, art.chips)
	for i, choice in ipairs(choices) do
		local t = UI.PickTile(p, choice[2], height, function()
			if get() == choice[1] then return end
			set(choice[1])
			p:Update()
			if get() == choice[1] then UI.Confirm(p) end -- (un choix refusé, sort inconnu : ni rune ni éclat)
		end)
		t.value = choice[1]
		if art and art.says then
			t.says = UI.Label(t, 10, nil, "dim")
			t.says:SetPoint("BOTTOM", 0, PICK.BOTTOM)
			t.says:SetWordWrap(false)
			t.says:SetText(art.says[choice[1]] or "")
			t.label:SetPoint("BOTTOM", 0, PICK.BOTTOM + PICK.SAYS_H)
			t:SetSize(math.max(t:GetWidth(), math.ceil(t.says:GetStringWidth()) + 12), t:GetHeight() + PICK.SAYS_H)
		end
		if art and art.chips then
			-- Bouton à pastille (Thème des fenêtres, choix C de l'auteur, 11/12/2026) : la pastille de 8 pixels
			-- (t.art, que art.draw colore) puis le nom, sur 22 de haut, à sa largeur ; les boutons se suivent et
			-- passent à la ligne ; un point sépare deux groupes (3e champ du choix)
			t.art:ClearAllPoints()
			t.art:SetSize(8, 8)
			t.art:SetPoint("LEFT", 9, 0)
			t.label:ClearAllPoints()
			t.label:SetPoint("LEFT", t.art, "RIGHT", 6, 0)
			t:SetSize(math.ceil(t.label:GetStringWidth()) + 32, PICK.CHIP_H)
			tileH = PICK.CHIP_H
			local opens = choice[3] and group and choice[3] ~= group
			group = choice[3]
			local need = (opens and PICK.CHIP_DOT or 0) + t:GetWidth()
			if left > x and left + need > width then left, top = x, top - tileH - PICK.CHIP_GAP end
			if opens and left > x then -- (en début de ligne, pas de point : la ligne sépare déjà)
				local dot = UI.Label(p, 11, nil, "dim")
				dot:SetText("·")
				dot:SetAlpha(0.6)
				dot:SetPoint("CENTER", p, "TOPLEFT", left + PICK.CHIP_DOT / 2 - PICK.CHIP_GAP / 2, top - tileH / 2)
				left = left + PICK.CHIP_DOT
			end
			t:SetPoint("TOPLEFT", left, top)
			left = left + t:GetWidth() + PICK.CHIP_GAP
		else
			tileH = t:GetHeight()
			if left > x and left + t:GetWidth() > width then left, top = x, top - tileH - PICK.SPACE end
			if left == x then row = { top = top } rows[#rows + 1] = row end
			row[#row + 1] = t
			left = left + t:GetWidth() + PICK.SPACE
		end
		p.tiles[i] = t
	end
	-- chaque rangée prend toute la largeur : parts égales, ou la place qui reste partagée si un nom est plus long
	for _, r in ipairs(rows) do
		local room, natural, widest = width - x - PICK.SPACE * (#r - 1), 0, 0
		for _, t in ipairs(r) do natural, widest = natural + t:GetWidth(), math.max(widest, t:GetWidth()) end
		local share, extra = room / #r, math.max(0, room - natural) / #r -- (jamais sous la largeur de son nom)
		local at = x
		for _, t in ipairs(r) do
			t:SetWidth(math.floor(widest <= share and share or t:GetWidth() + extra))
			t:SetPoint("TOPLEFT", at, r.top)
			at = at + t:GetWidth() + PICK.SPACE
		end
	end
	p:SetSize(width, -top + tileH + 6)
	p.Update = function(self)
		local current = get()
		local state = art and art.state and art.state()
		local redraw = art and art.draw and (state == nil or state ~= self.drawn)
		self.drawn = state
		for _, t in ipairs(self.tiles) do
			t:SetChosen(t.value == current)
			if redraw then art.draw(t, t.value) end
		end
		Changed(self)
	end
	p:SetScript("OnShow", p.Update)
	p:Update()
	return p
end

-- Deux valeurs de réglage égales ? Les tables (positions, listes) sont comparées champ par champ.
function UI.Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do
		if not UI.Same(v, b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k] == nil then return false end
	end
	return true
end

-- Valeur d'un réglage en mots, pour l'infobulle de la rune : libellé du choix, « Activé », « Coupé » ou nombre
function UI.Describe(key, value)
	for _, choice in ipairs(Z.choices[key] or {}) do
		if choice[1] == value then return L[choice[2]] end
	end
	if type(value) == "boolean" then return L[value and "Activé" or "Coupé"] end
	if type(value) == "number" or type(value) == "string" then return tostring(value) end
end

-- Rune d'or à côté d'un réglage changé (valeur différente de Z.defaults). Infobulle « Rétablir : valeur »,
-- clic : le réglage reprend sa valeur d'installation. Elle suit toute seule l'élément « widget » (case,
-- interrupteur, nombre, choix) : sa mise à jour la montre ou la cache. Elle se pose à gauche de « anchor »
-- (la commande de la ligne, entre le nom et elle), ou à gauche de l'élément ; anchor = "MARGIN" : plus petite, dans
-- la marge gauche de l'élément, devant son nom (lignes de la page d'options) ; un curseur à pas y prend le trait
-- d'or de la valeur d'installation. describe(valeur) donne la valeur en
-- mots quand le réglage a sa propre liste de choix (Thème, Texture) : jamais un nom interne dans l'infobulle.
function UI.ChangedRune(widget, key, get, set, anchor, describe)
	local r = CreateFrame("Button", nil, widget)
	local margin = anchor == "MARGIN"
	r:SetSize(margin and 14 or 20, 20)
	if margin and widget.runeY then -- ligne haute (vignettes) : la rune à la hauteur du nom, en haut
		r:SetPoint("TOPLEFT", widget, "TOPLEFT", 0, widget.runeY)
	elseif margin then r:SetPoint("LEFT", widget, "LEFT", 0, 0) else r:SetPoint("RIGHT", anchor or widget, "LEFT", -4, 0) end
	r.halo = UI.Paint(UI.CutRune(r:CreateTexture(nil, "BACKGROUND"), 22, margin and 15 or 20, UI.HALOS), "gold", 0.5)
	r.halo:SetPoint("CENTER")
	r.rune = UI.Paint(UI.Rune(r, "ARTWORK", 22, margin and 10 or 14), "gold")
	r.rune:SetPoint("CENTER")
	r.key = key
	r.Update = function(self) self:SetShown(not UI.Same(get(), Z.defaults[self.key])) end
	r:SetScript("OnEnter", function(self)
		local default = Z.defaults[self.key]
		local value = describe and describe(default) or UI.Describe(self.key, default)
		if value == "" then value = nil end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(value and L["Rétablir : %s"]:format(value) or L["Rétablir comme à l'installation"], 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self)
		Click()
		GameTooltip:Hide()
		local value = Z.defaults[self.key]
		set(type(value) == "table" and CopyTable(value) or value)
		if widget.Update then widget:Update() end
		self:Update()
	end)
	widget.changed = r
	if widget.SetMark then widget:SetMark(Z.defaults[key]) end -- trait d'or de la valeur d'installation (curseur)
	r:Update()
	return r
end

-- Page qui défile : cadre de défilement du jeu, molette, barre fine aux couleurs du thème (poignée à glisser).
-- Le contenu se pose dans scroll.content ; sa hauteur est donnée par scroll:SetContentHeight(h).
-- Aucune boucle : la barre est recalculée au défilement et au changement de taille, la poignée suit la souris
-- seulement pendant qu'on la tient.
local WHEEL, BAR = 40, 8

local function ScrollBar(s)
	local view, range = s:GetHeight() or 0, s:Range()
	s.bar:SetShown(range > 0)
	if range <= 0 then return end
	local track = s.bar:GetHeight() or view
	local size = math.max(24, track * view / (view + range))
	s.thumb:SetHeight(size)
	s.thumb:ClearAllPoints()
	s.thumb:SetPoint("TOP", s.bar, "TOP", 0, -(track - size) * s.offset / range)
end

local function ScrollRange(s)
	return math.max(0, (s.content:GetHeight() or 0) - (s:GetHeight() or 0))
end

-- s.OnScrolled(s) : appelé à chaque défilement (onglet d'une page qui suit la lecture), jamais en boucle
local function ScrollTo(s, y)
	s.offset = math.max(0, math.min(y, s:Range()))
	s:SetVerticalScroll(s.offset)
	ScrollBar(s)
	if s.OnScrolled then s:OnScrolled() end
end

-- Fait défiler jusqu'à un élément de la page (recherche) : il arrive en haut, avec un peu de marge
local function ScrollToWidget(s, widget)
	local top, target = s.content:GetTop(), widget:GetTop()
	if top and target then s:ScrollTo(top - target - 20) end
end

local function ThumbDrag(thumb)
	local s = thumb.scroll
	local _, y = GetCursorPosition()
	local moved = (thumb.startY - y) / (thumb:GetEffectiveScale() or 1)
	local room = (s.bar:GetHeight() or 0) - (thumb:GetHeight() or 0)
	if room > 0 then s:ScrollTo(thumb.startOffset + moved * s:Range() / room) end
end

-- ink : zone d'encre (page d'un chapitre), notée avant que la barre de défilement soit peinte
function UI.Scroll(parent, ink)
	local s = CreateFrame("ScrollFrame", nil, parent)
	s.inkZone = ink
	s.offset = 0
	s.content = CreateFrame("Frame", nil, s)
	s.content:SetSize(1, 1)
	s:SetScrollChild(s.content)
	s.Range, s.ScrollTo, s.ScrollToWidget = ScrollRange, ScrollTo, ScrollToWidget
	s.SetContentHeight = function(self, height)
		self.content:SetHeight(math.max(1, height))
		self:ScrollTo(self.offset) -- reste dans les limites si la page a raccourci
	end
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, delta) self:ScrollTo(self.offset - delta * WHEEL) end)
	s:SetScript("OnSizeChanged", function(self, width)
		self.content:SetWidth(math.max(1, (width or self:GetWidth() or 0) - BAR - 6))
		self:ScrollTo(self.offset)
	end)
	s.bar = CreateFrame("Frame", nil, s)
	s.bar:SetWidth(BAR)
	s.bar:SetPoint("TOPRIGHT")
	s.bar:SetPoint("BOTTOMRIGHT")
	s.track = UI.Paint(UI.Tex(s.bar, "BACKGROUND"), "line", 0.25)
	s.track:SetAllPoints()
	local thumb = CreateFrame("Button", nil, s.bar)
	thumb:SetWidth(BAR)
	thumb.scroll = s
	thumb.tex = UI.Paint(UI.Tex(thumb, "ARTWORK"), "gold", 0.45)
	thumb.tex:SetAllPoints()
	thumb:SetScript("OnEnter", function(self) UI.Paint(self.tex, "gold", 0.8) end)
	thumb:SetScript("OnLeave", function(self) if not self.dragging then UI.Paint(self.tex, "gold", 0.45) end end)
	thumb:SetScript("OnMouseDown", function(self)
		local _, y = GetCursorPosition()
		self.startY, self.startOffset, self.dragging = y, s.offset, true
		self:SetScript("OnUpdate", ThumbDrag)
	end)
	thumb:SetScript("OnMouseUp", function(self)
		self.dragging = nil
		self:SetScript("OnUpdate", nil)
		if not self:IsMouseOver() then UI.Paint(self.tex, "gold", 0.45) end
	end)
	thumb:SetScript("OnHide", function(self) self.dragging = nil self:SetScript("OnUpdate", nil) end)
	s.thumb = thumb
	ScrollBar(s)
	return s
end

-- Bouton de chapitre de la barre latérale : rune, nom, chiffre d'or du nombre de réglages changés.
-- b:SetActive(vrai) pour le chapitre ouvert, b:SetCount(n) pour ce chiffre (caché à zéro).
local SIDE_NAME_GAP = 6 -- entre la fin du nom d'un chapitre et son chiffre d'or
function UI.SideButton(parent, rune, name, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(192, 38)
	b.bg = UI.Paint(UI.Tex(b, "BACKGROUND"), "accent", 0.08)
	b.bg:SetAllPoints()
	b.round = UI.Paint(UI.RoundTex(b, "BACKGROUND"), "accent", 0.08)
	b.round:SetAllPoints()
	b.border = UI.Paint(UI.Border(b, 1), "line")
	b.light = b:CreateTexture(nil, "HIGHLIGHT") -- reflet discret au survol
	b.light:SetTexture(WHITE)
	b.light:SetVertexColor(1, 1, 1, 0.04)
	b.light:SetAllPoints()
	b.rune = UI.Rune(b, "ARTWORK", rune, 16)
	b.rune:SetPoint("LEFT", 12, 0)
	-- Chapitre ouvert (effets magiques) : la lumière de soin s'allume derrière sa rune et respire (3 s)
	b.halo = UI.CutRune(b:CreateTexture(nil, "ARTWORK", nil, -1), rune, 34, UI.HALOS)
	b.halo:SetPoint("CENTER", b.rune)
	b.halo:SetBlendMode("ADD")
	b.halo:SetVertexColor(UI.HEAL_GOLD[1], UI.HEAL_GOLD[2], UI.HEAL_GOLD[3])
	b.halo:Hide()
	b.pulse = b.halo:CreateAnimationGroup()
	b.pulse:SetLooping("BOUNCE")
	AlphaAnim(b.pulse, 0.35, 0.9, 1.5, "IN_OUT")
	b.label = UI.Label(b, 13, nil, "dim")
	b.label:SetPoint("LEFT", b.rune, "RIGHT", 10, 0)
	b.label:SetPoint("RIGHT", -8, 0) -- SetCount le pose ensuite jusqu'au chiffre d'or
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b.label:SetText(name)
	-- Réglages changés : un simple chiffre d'or, sans pastille (règle 4 de la refonte des options)
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetSize(18, 18)
	b.badge:SetPoint("RIGHT", -8, 0)
	b.badge.text = UI.Label(b.badge, 11, nil, "gold")
	b.badge.text:SetPoint("RIGHT")
	b.SetActive = function(self, active)
		self.active = active and true or false
		UI.styles.side(self, UI.Kit())
	end
	b.SetCount = function(self, count)
		self.count = count or 0
		self.badge:SetShown(self.count > 0)
		self.badge.text:SetText(self.count > 99 and "99+" or tostring(self.count))
		self.badge:SetWidth(math.max(18, math.ceil(self.badge.text:GetStringWidth())))
		-- Nom sur une ligne (maquette) : il va jusqu'au chiffre d'or, ou jusqu'au bord quand il n'y en a pas
		self.label:SetPoint("RIGHT", self.count > 0 and self.badge.text or self, self.count > 0 and "LEFT" or "RIGHT",
			self.count > 0 and -SIDE_NAME_GAP or -8, 0)
		-- Ce sont les choix du joueur, pas des changements de Lyorune : le texte le dit (retour d'essai)
		self.tip = self.count == 1 and L["1 réglage différent de l'installation, choisi par vous. Une rune d'or le marque dans le chapitre."]
			or self.count > 1 and L["%d réglages différents de l'installation, choisis par vous. Une rune d'or les marque dans le chapitre."]:format(self.count)
			or nil
	end
	-- Allume ou éteint la lumière de la rune (chapitre ouvert, effets magiques, bouton à l'écran)
	b.Light = function(self)
		local on = self.active and UI.Magic() and self:IsVisible() and true or false
		self.halo:SetShown(on)
		if not on then
			self.pulse:Stop()
		elseif not self.pulse:IsPlaying() then
			self.halo:SetAlpha(0.35)
			self.pulse:Play()
		end
	end
	b:HookScript("OnShow", b.Light)
	b:HookScript("OnHide", function(self) self.pulse:Stop() end)
	b:SetScript("OnClick", function(self, button)
		Click()
		if onClick then onClick(self, button) end
	end)
	b:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetCount(0)
	return UI.Style(b, "side")
end

-- Champ de saisie. onEnter(texte) est appelé à la touche Entrée.
function UI.Edit(parent, width, onEnter)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(width, 22)
	e:SetAutoFocus(false)
	e:SetFont(UI.Font(), 12, "")
	e:SetTextInsets(6, 6, 0, 0)
	UI.Paint(e, "text") -- sans couleur, le jeu écrit en blanc pur
	e.bg = UI.Paint(UI.Tex(e, "BACKGROUND"), "panel")
	e.bg:SetAllPoints()
	e.border = UI.Paint(UI.Border(e, 1), "line")
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnHide", e.ClearFocus) -- fenêtre fermée : le clavier revient au jeu
	-- Champ actif : bordure d'accent, montrée aussi par-dessus les champs creusés des thèmes texturés
	e:SetScript("OnEditFocusGained", function(self)
		self.focused = true
		self.border:SetColor(unpack(UI.Palette(self).accent))
		self.border:Show()
		self:HighlightText()
	end)
	e:SetScript("OnEditFocusLost", function(self)
		self.focused = false
		self.border:SetColor(unpack(UI.Palette(self).line))
		UI.styles.field(self, UI.Kit())
		self:HighlightText(0, 0)
	end)
	e:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if onEnter then onEnter(Z.Trim(self:GetText())) end
	end)
	return UI.Style(e, "field")
end

-- Séparateur de rubrique : un trait fin coupé en son milieu par une petite rune dorée ; align : place du trait du
-- jeu quand le thème en a un ("LEFT" sans rien dire, "CENTER")
function UI.Divider(parent, align)
	local f = CreateFrame("Frame", nil, parent)
	f.align = align
	f:SetHeight(9)
	f.rune = UI.Paint(UI.Rune(f, "ARTWORK", 20, 9), "gold", 0.8)
	f.rune:SetPoint("CENTER")
	f.left = UI.Paint(UI.Tex(f, "ARTWORK"), "line")
	f.left:SetHeight(1)
	f.right = UI.Paint(UI.Tex(f, "ARTWORK"), "line")
	f.right:SetPoint("LEFT", f.rune, "RIGHT", 5, 0)
	f.right:SetPoint("RIGHT")
	f.right:SetHeight(1)
	return UI.Style(f, "divider")
end

-- Titre de rubrique : sa police suit le thème (police décorative en MMORPG, celle du jeu en Classique)
function UI.Heading(parent, size)
	return UI.Style(UI.Label(parent, size or 13, nil, "accent"), "heading")
end

----------------------------------------------------------------------------------------------------
-- Fenêtres
----------------------------------------------------------------------------------------------------
-- Cadre de métal du jeu (Classique) : la mise en page du jeu elle-même (NineSliceUtil, avec les décalages propres à
-- Forever, Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua), l'anneau du portrait pour une fenêtre à logo.
-- Faux si le thème n'en a pas ou si le jeu n'a plus la mise en page : la fenêtre garde alors l'ancien habillage.
-- MMORPG (lot 6b) : cadre seul (bare), sans barre de titre ; w.metalShown ne dit vrai que pour une barre de titre.
-- Métal fin (Classique, maquette s29) : la mise en page du jeu dont le haut reprend les pièces du bas (coins et bord),
-- décalages renversés ; métal égal sur les quatre côtés, sans barre de titre. NineSliceUtil.ApplyLayout accepte une
-- table propre, chaque pièce avec son atlas (wow-ui-source, branche forever, Blizzard_SharedXML/NineSlice.lua) ; le
-- jeu ne retourne que les pièces du bas et de droite : celles du haut sont retournées ici (MirrorTop).
local THIN_TOP = { TopLeftCorner = "BottomLeftCorner", TopRightCorner = "BottomRightCorner", TopEdge = "BottomEdge" }
local thinLayouts = {}
local function ThinLayout(base, name)
	if thinLayouts[name] then return thinLayouts[name] end
	local layout = {}
	for key, value in pairs(base) do layout[key] = value end
	for top, bottom in pairs(THIN_TOP) do
		local from, piece = base[bottom], {}
		if not from then return nil end
		for key, value in pairs(from) do piece[key] = value end
		if top == "TopEdge" then -- bord : ses deux points d'ancrage échangés, renversés
			piece.y, piece.y1 = from.y1 and -from.y1, from.y and -from.y
		else
			piece.y = from.y and -from.y
		end
		layout[top] = piece
	end
	thinLayouts[name] = layout
	return layout
end

-- Retourne de haut en bas les pièces du haut posées par ApplyLayout (coordonnées de l'atlas gardées, rangées inversées)
local function MirrorTop(container)
	for top in pairs(THIN_TOP) do
		local piece = container[top]
		if piece and piece.GetTexCoord then
			local ulx, uly, llx, lly, urx, ury, lrx, lry = piece:GetTexCoord()
			if lry then piece:SetTexCoord(llx, lly, ulx, uly, lrx, lry, urx, ury) end
		end
	end
end

local function Metal(w, spec)
	local name = spec and (w.logo and spec.portrait or spec.plain)
	local layout = name and NineSliceUtil and NineSliceUtil.GetLayout and NineSliceUtil.GetLayout(name)
	if layout and spec.thin then
		layout = ThinLayout(layout, name)
		name = layout and "thin:" .. name
	end
	w.metalShown = layout and not spec.bare and true or false
	if not layout then
		if w.metal then w.metal:Hide() end
		return false
	end
	if not w.metal then
		-- Le métal passe sur les bords de la fenêtre, que le contenu ne touche pas ; le titre (crown) et la croix
		-- passent sur le métal. Aucun des deux cadres ne prend la souris.
		w.metal = CreateFrame("Frame", nil, w)
		w.metal:SetAllPoints()
		w.crown = CreateFrame("Frame", nil, w)
		w.crown:SetAllPoints()
		w.crown:SetFrameLevel(w.metal:GetFrameLevel() + 2)
		w.close:SetFrameLevel(w.crown:GetFrameLevel() + 1)
	end
	if w.metal.layout ~= name then
		NineSliceUtil.ApplyLayout(w.metal, layout)
		if spec.thin then MirrorTop(w.metal) end
		w.metal.layout = name
	end
	w.metal:Show()
	return true
end

-- Ligne d'en-tête d'une fenêtre (logo, titre, recherche et profil des options, nouveautés : w.headDrop pixels)
-- descendue sous la barre de titre du cadre de métal et sa guirlande (Noël, maquette 10m : 19 pixels)
-- (w.headDrop) ; et, comme la maquette (10m2), à 12 pixels sous le bord intérieur du cadre (UI.FrameInner) : la
-- place de toujours en Moderne, plus bas dans les cadres épais
UI.HEAD_DROP = 19
function UI.HeadDrop(w)
	if not w.headDrop then return 0 end
	return (w.metalShown and w.headDrop or 0) + UI.FrameInner() - 1
end

-- Titre, logo et croix. Sur le cadre de métal, à la place que le jeu leur donne (Blizzard_SharedXML,
-- SharedUIPanelTemplates.xml et .lua) : titre centré dans la barre entre 58 et 24 pixels des bords, à 5 du haut ;
-- croix de 28 pixels à (0, 3), valeurs de Camelot. Plus d'anneau de portrait (Classique s29, Noël 07/12 : le logo y
-- paraissait minuscule) : le logo, à sa taille de toujours, au bout gauche de la barre, centré sur elle.
-- Ailleurs, la place de toujours (w.titleX : titre décalé par un logo). Une fenêtre à ligne d'en-tête (w.headDrop :
-- options, nouveautés) garde logo, titre et croix sur cette ligne, descendue sous la barre de titre et sa guirlande
-- (Noël, maquette 10m : en-tête descendu de 19 pixels, la barre de métal reste vide).
local LOGO_CENTER_X, LOGO_CENTER_Y = 22, -11
local function HeaderPlaces(w, metal, restyled, crossed)
	local drop = UI.HeadDrop(w)
	if w.headDrop then metal = false end
	-- Ligne d'en-tête (options, nouveautés) : logo, centré comme celui de la maquette (30 pixels), et croix à 12 pixels
	-- du bord intérieur du cadre ; ailleurs, la place de toujours
	local inner = w.headDrop and UI.FrameInner()
	local logoX = inner and inner + 14 or 16
	local title = w.title
	title:SetParent(metal and w.crown or w)
	title:ClearAllPoints()
	if metal then
		title:SetPoint("TOP", w, "TOP", w.logo and 17 or 0, -5)
	else
		title:SetPoint("TOPLEFT", w, "TOPLEFT", (w.titleX or 18) + logoX - 16, -16 - drop)
	end
	if w.logo then
		w.logo:SetSize(26, 26) -- toujours 26 pixels : l'animation du logo (Logo.lua) est réglée sur cette taille
		w.logo:ClearAllPoints()
		if metal then
			w.logo:SetPoint("CENTER", w, "TOPLEFT", LOGO_CENTER_X, LOGO_CENTER_Y)
		else
			w.logo:SetPoint("TOPLEFT", w, "TOPLEFT", logoX, (inner and -13 or -11) - drop)
		end
		-- au-dessus du métal et sous le titre (retour en jeu du 07/12 : le métal cachait le logo)
		local host = w.logoHost
		if host then
			host:SetFrameLevel(w.metalShown and w.metal:GetFrameLevel() + 1 or w:GetFrameLevel() + 1)
		else
			w.logo:SetParent(metal and w.crown or w)
		end
	end
	local close = w.close
	close.cross = (metal or crossed) and GameAtlas("RedButton-Exit") and true -- crossed : métal sans barre (Classique)
	close:ClearAllPoints()
	if metal then
		close:SetSize(28, 28)
		close:SetPoint("TOPRIGHT", 0, 3)
	elseif inner then
		close:SetSize(26, 26) -- celle de la maquette
		close:SetPoint("TOPRIGHT", -inner - 12, -13 - drop)
	else
		close:SetSize(22, 22)
		close:SetPoint("TOPRIGHT", -12, -12 - drop)
	end
	if not restyled then UI.styles.button(close, UI.Kit()) end
end

-- Paysage du thème (tex.scene, Noël) derrière toute la fenêtre, sous la barre de titre du cadre de métal ; recadré
-- sans déformation à chaque changement de taille. Caché dans les autres thèmes et si le jeu n'a plus l'atlas.
local function SceneCrop(w)
	local t, spec = w.scene, w.scene.spec
	local file, info = AtlasFile(spec and spec.atlas)
	local width, height = w:GetWidth(), w:GetHeight()
	local top = w.metalShown and 21 or 2
	local l, r, tc, b
	if file then
		l, r, tc, b = Cover(info, 0, info.width or 0, (width or 0) - 4, (height or 0) - top - 2, 0.5, spec.focus)
	end
	t:SetShown(l and true or false)
	if not l then return end
	SetSkinFile(t, file)
	t:SetTexCoord(l, r, tc, b)
	t:SetPoint("TOPLEFT", 2, -top)
	t:SetPoint("BOTTOMRIGHT", -2, 2)
end

local function Scene(w, spec)
	if not w.scene then
		if not spec then return end
		w.scene = w:CreateTexture(nil, "BACKGROUND", nil, 1) -- sous le voile uni (w.shade)
		w:HookScript("OnSizeChanged", function() if w.scene.spec then SceneCrop(w) end end)
	end
	w.scene.spec = spec
	if spec then
		SceneCrop(w)
	else
		w.scene:Hide()
		Release(w.scene)
	end
end

-- Vitre de lecture d'une petite fenêtre sur un paysage (Noël) : la plaque de lecture des options, du bas de la
-- guirlande (barre de titre de 21 pixels, guirlande de 16 pendue à 17) jusqu'au pied, entre les bords du cadre. Le
-- paysage reste visible dans la barre et derrière la guirlande. Jamais sur une fenêtre qui a sa propre plaque
-- (options, nouveautés, qui la posent avant leur premier affichage) : construite au premier affichage sur un paysage.
local GLASS_TOP, GLASS_EDGE = 36, 7
local function Glass(w, shown)
	shown = shown and not w.plated
	if not w.glass then
		if not shown or not w:IsShown() then return end
		w.glass = Plate(w)
		w.glass:SetPoint("TOPLEFT", GLASS_EDGE, -GLASS_TOP)
		w.glass:SetPoint("BOTTOMRIGHT", -GLASS_EDGE, GLASS_EDGE)
	end
	ShowPlate(w.glass, shown)
end

-- Guirlande du thème (tex.garland, Noël) : pendue sous la barre de titre du cadre de métal, du logo (ou du bord
-- gauche) jusqu'au bord droit ; une fenêtre à ligne d'en-tête (options, nouveautés) la porte d'un bord à l'autre, à
-- 22 pixels des côtés, au-dessus de sa ligne descendue (maquette 10m) : rien ne s'écrit sur elle. Morceaux entiers côte à côte, grandis ou rapetissés d'un bloc (jamais déformés) pour remplir
-- la place : jamais un bout coupé. Place où aucun nombre de morceaux ne tombe près de la taille voulue (fenêtre
-- étroite) ou sans barre de titre : cachée.
local GARLAND_TOP = 17 -- la corde passe sur le bas de la barre, les nœuds pendent dessous
local GARLAND_MIN, GARLAND_MAX = 0.7, 1.3 -- hauteur d'un morceau, en part de celle voulue
local function GarlandFill(g)
	local spec, width = g.spec, g:GetWidth() or 0
	local base = math.max(1, math.floor(width / (spec.height * spec.ratio) + 0.5))
	local count, height -- le nombre de morceaux dont la hauteur est la plus proche de celle voulue
	for n = math.max(1, base - 1), base + 1 do
		local h = width / n / spec.ratio
		if h >= spec.height * GARLAND_MIN and h <= spec.height * GARLAND_MAX
			and (not height or math.abs(h - spec.height) < math.abs(height - spec.height)) then
			count, height = n, h
		end
	end
	count = count or 0
	g:SetHeight(height or spec.height)
	for i = 1, math.max(count, #g.pieces) do
		local t = g.pieces[i]
		if i <= count then
			if not t then
				t = g:CreateTexture(nil, "ARTWORK")
				g.pieces[i] = t
			end
			SetSkinFile(t, g.file)
			t:SetTexCoord(g.l, g.r, g.t, g.b)
			t:SetSize(width / count, height)
			t:SetPoint("TOPLEFT", (i - 1) * width / count, 0)
		end
		t:SetShown(i <= count)
	end
end

local function Garland(w, spec)
	local file, info = AtlasFile(w.metalShown and spec and spec.atlas)
	if not file then
		if w.garland then
			w.garland:Hide()
			for _, t in ipairs(w.garland.pieces) do Release(t) end
		end
		return
	end
	local g = w.garland
	if not g then
		g = CreateFrame("Frame", nil, w)
		g:SetFrameLevel(w.metal:GetFrameLevel() + 1) -- sur la barre de métal, sous le titre et la croix
		g.pieces = {}
		g:SetScript("OnSizeChanged", GarlandFill)
		w.garland = g
	end
	g.spec, g.file = spec, file
	g.l, g.r, g.t, g.b = UI.AtlasCrop(info, spec.crop) -- les mêmes pour chaque morceau
	g:ClearAllPoints()
	g:SetPoint("TOPLEFT", w.headDrop and 22 or w.logo and 60 or 12, -GARLAND_TOP)
	g:SetPoint("TOPRIGHT", w.headDrop and -22 or -32, -GARLAND_TOP)
	g:Show()
	GarlandFill(g)
end

-- Personnage du thème (tex.figures, Noël : un bonhomme de neige) posé sur un rebord libre de son cadre : « side »
-- (bas de la barre latérale) ou « witness » (pied de la colonne de la case témoin). Caché dans les autres thèmes, si
-- le jeu n'a plus l'atlas, ou quand la place manque : UI.FigureRoom(t, pixels de haut) la donne, nil = assez.
-- Rend la texture, à placer.
function UI.Figure(owner, where)
	local t = owner:CreateTexture(nil, "ARTWORK")
	t.where = where
	return UI.Style(t, "figure")
end

function UI.styles.figure(t, kit)
	local figures = Images(kit).figures
	local spec = figures and figures[t.where]
	local file, info = AtlasFile(spec and spec.atlas)
	t.spec = file and spec or nil
	if t.spec then
		SetSkinFile(t, file)
		t:SetTexCoord(UI.AtlasCrop(info, spec.crop))
		t:SetSize(spec.width, spec.height)
	else
		Release(t)
	end
	t:SetShown(t.spec and (t.room or spec.height) >= spec.height or false)
end

-- Hauteur que prend le personnage dans le thème en vigueur (0 sans lui)
function UI.FigureHeight(t)
	return t.spec and t.spec.height or 0
end

function UI.FigureRoom(t, room)
	if t.room == room then return end
	t.room = room
	UI.styles.figure(t, UI.Kit())
end

-- Habille une fenêtre selon le thème. Moderne : fond uni aux angles arrondis, bordure fine, liseré givre.
-- Classique : cadre de métal du jeu, pierre, titre dans la barre et logo dans l'anneau (sans les mises en page du
-- jeu : cadre et fond de boîte de dialogue). MMORPG : fond de pierre assombri derrière le texte, cadre de métal à
-- diamants du jeu (sans lui : bordure dorée et une rune gravée dans chaque angle, jamais sur les diamants). Un
-- thème habillé de la famille MMORPG (classes, Noël) a son fond en mosaïque (backdrop sans bordure), teint s'il le
-- faut (texTint), et sa bordure : dessinée (« frame », Noël), teinte elle aussi, avec ses runes d'angle, ou celle du
-- jeu (classes : le cadre des talents), sans runes sur ses ornements. Noël : le cadre de métal du Classique sur la
-- forêt enneigée, la guirlande sous sa barre. Les calques sont construits une fois.
-- restyled : appelé par UI.ApplySkin, qui restyle ensuite tous les éléments (la croix comprise)
function UI.Decorate(w, restyled)
	local kit = UI.Kit()
	local tex = Images(kit)
	local flat, framed = kit == "MODERN" or kit == "FLAT", kit == "CLASSIC" or kit == "MMO"
	local rounded, tint = kit == "MODERN", Tint()
	local metal = Metal(w, tex.metal)
	w.bg:SetShown(kit == "FLAT")
	w.round:SetShown(rounded)
	w.border:SetShown(flat)
	w.border:SetThickness(kit == "FLAT" and 2 or 1)
	w.border:SetRounded(rounded)
	if w.SetBackdrop then
		local backdrop = framed and (not metal and tex.plainBackdrop or tex.backdrop) or nil
		w:SetBackdrop(backdrop)
		if backdrop then -- Noël sur le métal : aucun fond (la forêt est un atlas, posé à part)
			w:SetBackdropColor(tint[1], tint[2], tint[3], 1)
			w:SetBackdropBorderColor(1, 1, 1, 1)
		end
	end
	-- Bordure : celle du jeu (atlas, thèmes de classe : le cadre des talents, que le jeu découpe lui-même, jamais
	-- teint), sinon l'image dessinée, teinte du thème ; un atlas absent du jeu ne laisse aucune bordure dessinée
	local frame = framed and tex.frame
	local atlas = frame and GameAtlas(frame.atlas)
	local key = atlas and "frameAtlas" or frame and frame.file and "frame" or nil
	if atlas then
		AtlasLayer(w, key, atlas, nil, "BORDER", FillParent)
	elseif key then
		Layer(w, key, frame.file, "BORDER", frame.margins or SLICES):SetVertexColor(tint[1], tint[2], tint[3])
	end
	ShowLayer(w, key)
	Scene(w, framed and tex.scene)
	Glass(w, w.scene and w.scene:IsShown())
	Garland(w, framed and tex.garland)
	-- Voile uni derrière le texte : la pierre reste visible mais ne gêne jamais la lecture
	w.shade:SetShown(kit == "MMO")
	w.accent:ClearAllPoints()
	if framed then
		local y = HEADER + UI.HeadDrop(w)
		w.accent:SetPoint("TOPLEFT", 12, -y)
		w.accent:SetPoint("TOPRIGHT", -12, -y)
		w.accent:SetHeight(1)
	else
		local inset = rounded and 6 or 2
		w.accent:SetPoint("TOPLEFT", inset, -1)
		w.accent:SetPoint("TOPRIGHT", -inset, -1)
		w.accent:SetHeight(2)
	end
	if kit == "MMO" and not w.ornate then
		w.ornate = CreateFrame("Frame", nil, w)
		w.ornate:SetAllPoints()
		w.ornate.runes = {}
		for i, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			local rune = UI.Paint(UI.Rune(w.ornate, "OVERLAY", ({ 4, 9, 17, 22 })[i], 12), "gold", 0.9)
			rune:SetPoint("CENTER", w, corner, corner:find("LEFT") and 8 or -8, corner:find("TOP") and -8 or 8)
			w.ornate.runes[i] = rune
		end
	end
	if w.ornate then
		w.ornate:SetShown(kit == "MMO" and not metal and not atlas) -- jamais sur les ornements d'un cadre du jeu
		for _, rune in ipairs(w.ornate.runes) do UI.RuneMatter(rune, "OVERLAY", 0.9) end
	end
	HeaderPlaces(w, w.metalShown, restyled, metal and tex.metal.cross)
end

-- Taille à la mesure de l'écran : une fenêtre plus grande que l'écran (moins une marge) est réduite d'un bloc,
-- sans rien changer à sa disposition, jamais sous 75 % pour rester lisible (elle ne peut de toute façon pas
-- sortir de l'écran). Une fenêtre qui a sa fonction Stretch (les options) garde sa largeur réduite et prend la
-- hauteur qui reste, sa page défile. Refait à chaque ouverture et quand l'écran ou l'échelle de l'interface change.
-- want : la taille choisie par le joueur (fenêtre qui a sa poignée, w.wantScale), à la place de 100 %.
local MARGIN_X, MARGIN_Y, MIN_SCALE = 40, 60, 0.75
function UI.FitScale(width, height, screenW, screenH, want)
	want = want or 1
	if not (screenW and screenH and screenW > MARGIN_X and screenH > MARGIN_Y) then return want end
	return math.max(MIN_SCALE, math.min(want, (screenW - MARGIN_X) / width, (screenH - MARGIN_Y) / height))
end

function UI.Fit(w)
	if InCombatLockdown() and w:IsProtected() then return end -- un cadre qui porte des boutons sécurisés
	local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
	local scale = UI.FitScale(w:GetWidth(), w.Stretch and 1 or w:GetHeight(), screenW, screenH, w.wantScale and w.wantScale())
	if w.Stretch then w.Stretch(screenH and screenH / scale) end
	if math.abs(w:GetScale() - scale) > 0.001 then w:SetScale(scale) end
end

-- Poignée du coin bas droit : on la tire, toute la fenêtre grandit ou rétrécit d'un bloc (de min à max %, un léger
-- arrêt à 100 %), son coin haut gauche ne bouge pas ; double-clic : 100 %. get et set lisent et gardent la taille en %.
-- Le calcul ne tourne que pendant le glissé : OnUpdate posé au clic, retiré au relâché. Pas de StartSizing, qui
-- se trompe sur une fenêtre mise à l'échelle. La taille passe par UI.Fit : jamais plus grande que l'écran.
local GRIP = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"
local function GripTip(grip)
	local pct = grip.get()
	GameTooltip:SetOwner(grip, "ANCHOR_TOP")
	GameTooltip:SetText(L["Taille de la fenêtre : %d %%"]:format(pct), 1, 1, 1)
	if math.abs(grip:GetParent():GetScale() * 100 - pct) > 0.5 then -- écran trop petit : la fenêtre s'arrête à sa taille
		GameTooltip:AddLine(L["Limitée par la taille de l'écran."], 1, 0.82, 0)
	end
	if not grip.drag then
		GameTooltip:AddLine(L["Tirez pour agrandir ou réduire toute la fenêtre. Double-clic : taille normale."], 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end
-- Nouvelle taille, en gardant le coin haut gauche à sa place (en points de l'écran) ; vrai si elle a changé
local function GripApply(grip, pct)
	pct = math.max(grip.min, math.min(grip.max, math.floor(pct + 0.5)))
	if math.abs(pct - 100) <= 2 then pct = 100 end -- léger arrêt à la taille normale
	if pct == grip.get() then return end
	local w = grip:GetParent()
	local left, top, old = w:GetLeft(), w:GetTop(), w:GetScale()
	grip.set(pct)
	UI.Fit(w)
	if left and top then
		local new = w:GetScale()
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / new, top * old / new)
	end
	if GameTooltip:IsOwned(grip) then GripTip(grip) end
	return true
end
-- Fin du glissé (relâché, bouton lâché hors du jeu, fenêtre fermée) : les fenêtres posées à côté reprennent leur place
local function GripStop(grip)
	local d = grip.drag
	grip.drag = nil
	grip:SetScript("OnUpdate", nil)
	if d and d.changed then UI.Resized(grip:GetParent()) end
end
local function GripMove(grip)
	if not IsMouseButtonDown("LeftButton") then return GripStop(grip) end -- relâché jamais reçu (Alt+Tab)
	local d, x = grip.drag, GetCursorPosition() / UIParent:GetEffectiveScale()
	-- Rien tant que la souris n'a pas bougé : un simple clic garde la taille voulue, même limitée par l'écran
	if math.abs(x - d.x0) < 1 or d.x0 - d.left <= 1 then return end
	if GripApply(grip, d.pct * (x - d.left) / (d.x0 - d.left)) then d.changed = true end
end
function UI.ScaleGrip(w, get, set, min, max)
	local grip = CreateFrame("Button", nil, w)
	grip:SetSize(16, 16)
	grip:SetFrameLevel(w:GetFrameLevel() + 20)
	grip:SetNormalTexture(GRIP .. "Up")
	grip:SetHighlightTexture(GRIP .. "Highlight")
	grip:SetPushedTexture(GRIP .. "Down")
	grip.get, grip.set, grip.min, grip.max = get, set, min, max
	w.wantScale = function() return get() / 100 end
	grip:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then return end
		local left = w:GetLeft()
		if not left then return end
		-- tout en points de l'écran : bord gauche de la fenêtre, curseur, taille en % au départ
		self.drag = { left = left * w:GetScale(), x0 = GetCursorPosition() / UIParent:GetEffectiveScale(), pct = w:GetScale() * 100 }
		self:SetScript("OnUpdate", GripMove)
		GripTip(self)
	end)
	grip:SetScript("OnMouseUp", function(self, button)
		if button ~= "LeftButton" then return end -- un clic droit pendant le glissé ne l'arrête pas
		GripStop(self)
		if self:IsMouseOver() then GripTip(self) else GameTooltip:Hide() end
	end)
	grip:SetScript("OnDoubleClick", function(self) if GripApply(self, 100) then UI.Resized(w) end end)
	grip:SetScript("OnEnter", GripTip)
	grip:SetScript("OnLeave", function(self) if not self.drag then GameTooltip:Hide() end end)
	grip:SetScript("OnHide", function(self) -- fenêtre fermée pendant le glissé
		GripStop(self)
		if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	end)
	return grip
end

-- Bords d'une fenêtre (gauche, droite, haut) en points de l'écran, quelle que soit son échelle
local function Edges(f)
	local l, r, t = f:GetLeft(), f:GetRight(), f:GetTop()
	if not (l and r and t) then return end
	local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return l * k, r * k, t * k
end

-- Une fenêtre secondaire (macros, placement, rapport de bug, journal, nouveautés, mesure, copie de profil) s'ouvre
-- à côté de la fenêtre d'options, jamais par-dessus : à droite s'il y a la place, sinon à gauche ; sinon les
-- options glissent pour lui faire la place si les deux tiennent dans l'écran ; sinon les options s'effacent
-- (fondu) le temps qu'elle est ouverte et reviennent à sa fermeture, sur le même chapitre, au même défilement.
local GAP = 8
local away = {} -- fenêtres ouvertes pendant que les options sont effacées
local slid      -- la fenêtre pour laquelle les options ont glissé, et où elles étaient

-- Au milieu de la place des options effacées
local function Center(w, l, r, t)
	local k = w:GetEffectiveScale() / UIParent:GetEffectiveScale()
	w:SetPoint("TOP", UIParent, "BOTTOMLEFT", (l + r) / 2 / k, t / k)
end

function UI.PlaceBeside(w)
	local main = UI.main
	if not main or main == w then return end
	local left, right, top = Edges(main)
	local screen = UIParent:GetWidth()
	if not (left and screen) then return end
	if next(away) then -- options déjà effacées par une autre fenêtre
		away[w] = true
		w:ClearAllPoints()
		return Center(w, left, right, top)
	end
	if not main:IsShown() then return end
	-- Options déjà glissées pour une autre fenêtre (qui va se fermer) : elles restent où elles sont pour la nouvelle,
	-- et reviennent à sa fermeture. Sinon la fermeture de l'ancienne les remettait en place sous la nouvelle.
	-- Déplacées par le joueur depuis : leur place d'origine est oubliée, celle qu'il a choisie compte.
	if slid then
		if math.abs(left - slid.left) < 1 then slid.w = w else slid = nil end
	end
	local width = w:GetWidth() * w:GetEffectiveScale() / UIParent:GetEffectiveScale()
	w:ClearAllPoints()
	if screen - right >= width + GAP then
		w:SetPoint("TOPLEFT", main, "TOPRIGHT", GAP, 0)
	elseif left >= width + GAP then
		w:SetPoint("TOPRIGHT", main, "TOPLEFT", -GAP, 0)
	elseif screen >= right - left + GAP + width then
		local x, k = math.floor((screen - (right - left) - GAP - width) / 2), main:GetEffectiveScale() / UIParent:GetEffectiveScale()
		slid = slid or { point = { main:GetPoint(1) } }
		slid.w, slid.left = w, x
		main:ClearAllPoints()
		main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, top / k)
		w:SetPoint("TOPLEFT", main, "TOPRIGHT", GAP, 0)
	else
		away[w] = true
		Center(w, left, right, top)
		main:Close()
	end
end

-- Vrai quand les options sont effacées le temps d'une fenêtre secondaire : elles reviendront à sa fermeture
function UI.Away()
	return next(away) ~= nil
end

-- Fenêtre posée sur une autre (choix d'un sort, import, assistant de macro). À Échap, le jeu ferme d'un coup
-- toutes les fenêtres de UISpecialFrames : le temps qu'elle est ouverte, les autres fenêtres de Lyorune quittent
-- cette liste, et y reviennent à sa fermeture. Échap ferme ainsi seulement celle du dessus. Seulement nos noms,
-- aucune fonction du jeu touchée. Deux fenêtres l'une sur l'autre (assistant, puis choix d'un sort) : chacune
-- rend ce qu'elle a retiré.
local lifted = {} -- nom retiré -> nom de la fenêtre qui l'a retiré
-- Les fenêtres sont « d'un bloc » (UI.Window) : un clic les passe devant. Le temps qu'une fenêtre posée par-dessus
-- est ouverte, celles qu'elle couvre ne le sont plus (un clic dans la marge de Mes macros cachait l'assistant).
local untopped = {} -- fenêtre couverte -> nom de la fenêtre posée par-dessus
local tops = {} -- fenêtres posées par-dessus, ouvertes, dans l'ordre d'ouverture (la dernière est le dessus)
local function Untrack(w)
	for i = #tops, 1, -1 do if tops[i] == w then table.remove(tops, i) end end
end

-- Niveau le plus haut d'un cadre et de tous ses enfants
local function Highest(frame, best)
	best = math.max(best, frame:GetFrameLevel() or 0)
	for _, child in ipairs({ frame:GetChildren() }) do best = Highest(child, best) end
	return best
end

-- Fenêtre posée sur une autre : au-dessus de toutes les fenêtres de Lyorune ouvertes, enfants compris. Raise seul
-- la laissait sous les enfants de la fenêtre du dessous (zones de Mes macros lisibles par-dessus l'import, croix
-- qui ne prenait plus le clic). Le jeu borne les niveaux vers 10 000 : la place de ses propres enfants reste.
local LEVEL_CAP = 9000
function UI.Lift(w)
	local top = 0
	for _, other in ipairs(windows) do
		if other ~= w and other:IsShown() then top = Highest(other, top) end
	end
	w:SetFrameLevel(math.min(math.max(top + 1, w:GetFrameLevel() or 0), LEVEL_CAP))
end

function UI.OnTop(w)
	local name = w:GetName()
	-- Fond opaque dans tous les thèmes : rien de la fenêtre du dessous ne se lit au travers
	UI.Paint(w.bg, "bg", 1)
	UI.Paint(w.shade, "bg", 1)
	w:HookScript("OnShow", function()
		UI.Lift(w)
		Untrack(w)
		tops[#tops + 1] = w
		if untopped[w] then -- couverte par une autre encore ouverte : elle reprend le dessus
			untopped[w] = nil
			w:SetToplevel(true)
		end
		-- (même strate seulement : un clic ne passe une fenêtre devant qu'à l'intérieur de sa strate)
		local strata = w:GetFrameStrata()
		for _, other in ipairs(windows) do
			if other ~= w and other:IsShown() and not untopped[other] and other:IsToplevel()
				and other:GetFrameStrata() == strata then
				other:SetToplevel(false)
				untopped[other] = name
			end
		end
		if lifted[name] then -- retirée par la fenêtre du dessous : c'est elle, maintenant, le dessus
			lifted[name] = nil
			tinsert(UISpecialFrames, name)
		end
		for i = #UISpecialFrames, 1, -1 do
			local other = UISpecialFrames[i]
			if other ~= name and other:find("^Lyorune") and not lifted[other] then
				table.remove(UISpecialFrames, i)
				lifted[other] = name
			end
		end
	end)
	-- Fermée alors qu'une autre la couvre encore (l'assistant fermé sous le choix d'un sort) : ce qu'elle avait
	-- retiré passe à celle du dessus, qui le rendra à sa propre fermeture
	w:HookScript("OnHide", function()
		Untrack(w)
		local liftedBy, untoppedBy = lifted[name], untopped[w]
		for other, by in pairs(lifted) do
			if by == name then
				if liftedBy then lifted[other] = liftedBy else
					lifted[other] = nil
					tinsert(UISpecialFrames, other)
				end
			end
		end
		for other, by in pairs(untopped) do
			if by == name then
				if untoppedBy then untopped[other] = untoppedBy else
					untopped[other] = nil
					other:SetToplevel(true)
				end
			end
		end
	end)
end

-- Passe une fenêtre devant les autres de sa strate, sauf les fenêtres posées par-dessus encore ouvertes (Mes
-- macros rouverte sous l'import) : elles restent devant, dans l'ordre où elles ont été ouvertes
function UI.Front(w)
	w:Raise()
	for _, top in ipairs(tops) do
		if top ~= w then UI.Lift(top) end
	end
end

-- Montre une fenêtre, même pendant son fondu de fermeture (qui l'aurait cachée juste après)
function UI.Reopen(w)
	if w.outro and w.outro:IsPlaying() then w.outro:Stop() end
	w:Show()
end

-- Fenêtre secondaire fermée : les options reviennent (effacées) ou retournent à leur place (glissées), sauf si le
-- joueur les a déplacées entre-temps
local function GiveBack(w)
	local main = UI.main
	if away[w] then
		away[w] = nil
		if not next(away) and main then UI.Reopen(main) end
	end
	if slid and slid.w == w then
		local left = Edges(main)
		if left and math.abs(left - slid.left) < 1 and slid.point[1] then
			main:ClearAllPoints()
			main:SetPoint(unpack(slid.point))
		end
		slid = nil
	end
end

-- Apparition : fondu et léger grossissement (0,25 s), ou simple fondu de 0,15 s en animations réduites
function UI.Appear(w)
	UI.Fit(w)
	Glass(w, w.scene and w.scene:IsShown()) -- vitre de Noël construite au premier affichage
	if w.beside then
		UI.PlaceBeside(w)
		-- Une seule fenêtre à côté des options : la nouvelle ferme l'ancienne, qui était à la même place
		-- (après PlaceBeside, pour que les options effacées ou glissées restent comme la nouvelle les veut)
		for _, other in ipairs(windows) do
			if other ~= w and other.beside and other:IsShown() then other:Hide() end
		end
		-- Visite en cours : sa carte, posée à côté des options, tomberait sur cette fenêtre. Elle s'arrête, et la
		-- fenêtre se pose à côté des options qu'elle a pu rendre.
		if Z.TutorialRunning and Z:TutorialRunning() then
			Z:StopTutorial()
			UI.PlaceBeside(w)
		end
	end
	if w == UI.main and next(away) then -- options rouvertes par le joueur : les fenêtres qui les effaçaient se ferment
		local open = away
		away = {}
		for f in pairs(open) do f:Hide() end
	end
	w.outro:Stop()
	UI.Front(w) -- ouverte : devant les autres fenêtres de sa hauteur
	if UI.Calm() then w.calm:Play() else w.intro:Play() end
end

-- Ferme d'un coup les fenêtres posées à côté des options (la visite qui commence) ; les options effacées
-- reviennent
function UI.CloseBeside()
	for _, w in ipairs(windows) do
		if w.beside and w:IsShown() then w:Hide() end
	end
end

-- Écran ou échelle de l'interface changés : chaque fenêtre ouverte reprend sa taille, puis sa place
local function Rebeside()
	for _, w in ipairs(windows) do
		if w.beside and w:IsShown() then
			UI.PlaceBeside(w)
			if w.Placed then w.Placed() end -- ce qui suit la place des options (consigne de Mes macros)
		end
	end
end
local function Refit()
	for _, w in ipairs(windows) do
		if w:IsShown() then UI.Fit(w) end
	end
	Rebeside()
end

-- Options agrandies ou réduites par leur poignée (UI.ScaleGrip) : la fenêtre posée à côté reprend sa place. La place
-- d'avant leur glissement pour elle est oubliée (notée à l'ancienne taille) : elles restent où le joueur les voit.
function UI.Resized(w)
	if w ~= UI.main then return end
	slid = nil
	Rebeside()
end
Z:On("UI_SCALE_CHANGED", Refit)
Z:On("DISPLAY_SIZE_CHANGED", Refit)

-- Fermeture par la croix : fondu de 0,15 s (Échap ferme sans attendre)
local function WindowClose(self)
	if UI.Calm() or not self:IsShown() then return self:Hide() end
	self.outro:Play()
end

-- Fenêtre déplaçable avec titre et bouton de fermeture. Titre et croix ont la même place dans tous les thèmes,
-- en retrait des cadres épais (MMORPG), sauf sur le cadre de métal du Classique : celle du jeu (UI.Decorate).
function UI.Window(name, title, width, height)
	local w = CreateFrame("Frame", name, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	w:SetSize(width, height)
	w:SetPoint("CENTER")
	w:SetFrameStrata("DIALOG")
	-- D'un bloc : un clic la passe devant, avec tout ce qu'elle contient, et la fenêtre d'un autre addon ouverte
	-- à la même hauteur ne se glisse plus entre son fond et son texte (UI.Appear la passe aussi devant)
	w:SetToplevel(true)
	w:SetClampedToScreen(true)
	w:EnableMouse(true)
	w:SetMovable(true)
	w:RegisterForDrag("LeftButton")
	w:SetScript("OnDragStart", w.StartMoving)
	w:SetScript("OnDragStop", w.StopMovingOrSizing)
	w.bg = UI.Paint(UI.Tex(w, "BACKGROUND"), "bg", "bgAlpha")
	w.bg:SetAllPoints()
	w.round = UI.Paint(UI.RoundTex(w, "BACKGROUND"), "bg", "bgAlpha")
	w.round:SetAllPoints()
	w.shade = UI.Paint(UI.Tex(w, "BACKGROUND", 0, 0, 0, 1), "bg", "bgAlpha")
	w.shade:SetDrawLayer("BACKGROUND", 2)
	w.shade:SetPoint("TOPLEFT", 7, -7)
	w.shade:SetPoint("BOTTOMRIGHT", -7, 7)
	w.border = UI.Paint(UI.Border(w, 1), "edge")
	w.accent = UI.Paint(UI.Tex(w, "ARTWORK"), "accent")
	w.title = UI.Title(w, 15) -- placé par UI.Decorate, comme la croix
	w.title:SetText(title)
	w.Close = WindowClose
	w.close = UI.Button(w, "x", 22, 22, function() w:Close() end)
	w.close.label:SetJustifyH("CENTER")

	w.intro = w:CreateAnimationGroup()
	AlphaAnim(w.intro, 0, 1, 0.25)
	local grow = w.intro:CreateAnimation("Scale")
	if grow.SetScaleFrom then
		grow:SetScaleFrom(0.96, 0.96)
		grow:SetScaleTo(1, 1)
	end
	grow:SetDuration(0.25)
	grow:SetSmoothing("OUT")
	w.calm = w:CreateAnimationGroup()
	AlphaAnim(w.calm, 0, 1, 0.15)
	-- Fin de l'apparition : la fenêtre peut se redessiner (w.Appeared). En jeu, le fondu remet à 1 l'opacité des
	-- petits cadres qu'elle contient (mesuré, C16) : la transparence posée pendant le fondu est perdue
	local function Appeared() if w.Appeared then w:Appeared() end end
	w.intro:SetScript("OnFinished", Appeared)
	w.calm:SetScript("OnFinished", Appeared)
	w.outro = w:CreateAnimationGroup()
	AlphaAnim(w.outro, 1, 0, 0.15)
	w.outro:SetScript("OnFinished", function() w:Hide() end)
	w:HookScript("OnShow", UI.Appear)
	w:HookScript("OnHide", GiveBack)

	windows[#windows + 1] = w
	UI.Decorate(w)
	w:Hide()
	return w
end

-- Pour les tests
function UI.Windows()
	return windows
end

-- Bouton à confirmer : un premier clic l'arme (texte rouge pendant 4 secondes), le second agit.
-- Chaque armement a son numéro : un délai ne désarme que le sien (armé, confirmé puis réarmé avant la fin des
-- 4 secondes, le bouton reste armé ses 4 secondes).
-- link : rôle de couleur d'un lien de texte (UI.Link, largeur suivant le texte) à la place d'un bouton ; text : la
-- clé du texte, ou une fonction qui le donne déjà traduit (« Annuler mes changements (3) ») ; button.Refresh() le
-- réécrit quand il n'attend pas de confirmation
function Z.ArmedButton(parent, text, armed, width, onConfirm, link)
	local button
	local function Text() return type(text) == "function" and text() or Z.L[text] end
	local function Write(value)
		if button.isLink then button:Write(value) else button.label:SetText(value) end
	end
	local function Click(self)
		self.arming = (self.arming or 0) + 1
		if not self.armed then
			self.armed = true
			Write("|cffff5555" .. Z.L[armed] .. "|r")
			local mine = self.arming
			C_Timer.After(4, function()
				if button.arming ~= mine then return end -- confirmé ou réarmé depuis
				button.armed = false
				Write(Text())
			end)
			return
		end
		self.armed = false
		Write(Text())
		onConfirm()
	end
	if link then
		button = UI.Link(parent, Text(), link, Click)
	else
		button = UI.Button(parent, Text(), width, 24, Click)
		button.label:SetJustifyH("CENTER")
	end
	-- Désarme tout de suite (la chose visée a changé : une autre macro choisie)
	function button.Disarm()
		button.arming = (button.arming or 0) + 1
		button.armed = false
		Write(Text())
	end
	function button.Refresh()
		if not button.armed then Write(Text()) end
	end
	return button
end

UI.ApplySkin() -- palette de départ (Moderne) ; reprise avec les réglages du joueur au chargement
