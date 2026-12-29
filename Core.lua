-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Cadres de soin pour WoW Forever
-- Core.lua : réglages, événements, commandes. Tout le reste s'appuie sur ce fichier.

local ADDON, Z = ...

-- Autres addons de cadres de soin, reconnus s'ils sont chargés (cohabitation, mesure des performances) : leurs noms
-- sont codés (ROT13), jamais écrits en clair, et jamais montrés au joueur (Z.HealFrameAddon)
local function Rot13(text)
	return (text:gsub("%a", function(c)
		local base = c:match("%l") and 97 or 65
		return string.char((c:byte() - base + 13) % 26 + base)
	end))
end
Z.healFrameAddons = {}
for _, coded in ipairs({ "IhuQb", "UrnyObg", "Tevq2", "Pryy" }) do Z.healFrameAddons[#Z.healFrameAddons + 1] = Rot13(coded) end
function Z.HealFrameAddon(name)
	for _, other in ipairs(Z.healFrameAddons) do if other == name then return true end end
	return false
end
_G.Lyorune = Z

Z.version = (C_AddOns and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "1.86.0"
Z.class = select(2, UnitClass("player"))

-- En combat, le client Forever rend certaines valeurs « secrètes » (vie, auras...) :
-- on peut les afficher, mais pas les comparer ni calculer avec.
local issecretvalue = issecretvalue or function() return false end
Z.IsSecret = issecretvalue

----------------------------------------------------------------------------------------------------
-- Réglages. Trois tables décrivent TOUT réglage, une seule fois :
--   Z.defaults : la valeur par défaut
--   Z.limits   : pour un nombre, { minimum, maximum, pas, unit = "%" } (unité écrite après la valeur, facultative)
--   Z.choices  : pour un choix, la liste { valeur, "libellé" }
-- La fenêtre d'options, le partage et la réinitialisation s'appuient sur ces tables.
----------------------------------------------------------------------------------------------------
-- Tailles de groupe de WoW Forever (C69) : donjon 5, raids 10, 20 et 40 (Blizzard, décembre 2026), aucune de 25.
-- Mode test, miniature de l'Accueil et commande /lyorune test ; paliers des profils : Z.GroupSize (Share.lua).
Z.groupSizes = { 5, 10, 20, 40 }
-- Champs de bataille de WoW Forever : 10, 15 ou 40 joueurs par camp (Goulet, Arathi et Îles des Sombrelances, Alterac ;
-- sites de joueurs). Un profil par taille (réglage bgSizes) : Z.BattleSize (Share.lua).
Z.battleSizes = { 10, 15, 40 }

Z.defaults = {
	-- Cadres
	width = 120, height = 60, spacing = 3,
	scale = 100,               -- échelle générale de tous les cadres, en %
	placement = {},            -- place et taille de chaque élément de la case, par forme : placement.TILE.role = { 3, -2, 150 }
	                           -- (décalage en pixels, puis taille en %, absente à 100 %). Celui du personnage connecté
	                           -- (LyoruneDB.placements, LoadPlacements plus bas), hors des profils
	layout = "GROUP",          -- rangement : par groupe de raid, par rôle, ou en une seule grille
	sortOrder = "INDEX",       -- ordre dans chaque bloc : celui du groupe, par nom, ou par classe puis nom
	keepGroupPlace = false,    -- en raid, chaque groupe garde sa place, même vide (rangement par groupe)
	groupWrap = 0,             -- en raid par groupe : nombre de groupes par rangée (0 : tous à la suite)
	gridSize = 5,              -- en grille : nombre de cases par colonne (ou par ligne)
	roleOrder = "TANK,HEALER,DAMAGER", -- ordre des rôles quand le rangement est « par rôle »
	horizontal = false,        -- false : groupes en colonnes, true : en lignes
	showSolo = true,           -- afficher mon cadre quand je suis seul
	raidOnly = false,          -- cadre « Groupe » et ses familiers cachés hors raid (tanks, cible et épinglés restent)
	visibility = "ALWAYS",     -- afficher les cadres : en permanence, ou seulement en combat
	showTanks = false,         -- cadre séparé pour les tanks
	pets = "PARTY",            -- familiers (C26) : non, en groupe (colonne à part, en face de leur maître), ou aussi en raid
	petSize = 60,              -- taille de leurs cases, en % de celle d'un joueur
	showTarget = false,        -- petite case de ma cible (cadre « Cible », déplaçable)
	showTargetTarget = false,  -- case de la cible de ma cible
	showFocus = false,         -- case de ma focalisation
	showFocusTarget = false,   -- case de la cible de ma focalisation (1.70.0)
	-- Ciblage (Aim.lua, 1.70.0) : en donjon et en raid, par la menace lue sur les barres de nom des ennemis
	hitMark = false,           -- viseur sur la case du joueur que frappe ma cible
	hitFollow = "AUTO",        -- ennemi suivi : ma cible si c'est un ennemi sinon ma focalisation, ma cible, ma focalisation
	hitColor = "ORANGE",       -- couleur du viseur
	-- Ma cible sur les cases (Frames.lua, 1.71.0) : un contour autour de la case, hors de la menace et de la dissipation
	targetMark = true,         -- contour sur la case de ma cible (avant la 1.71.0 : un bord blanc de 1 pixel, sans réglage)
	targetSize = "THIN",       -- épaisseur : fine (2 pixels à l'écran) ou épaisse (3)
	targetColor = "WHITE",     -- couleur du contour de ma cible
	focusMark = false,         -- le même contour sur la case de ma focalisation
	focusColor = "PINK",       -- sa couleur
	-- Sort incanté sur moi (Targeted.lua, 1.72.0) : ce que le jeu dit d'une incantation de ma cible, de ma focalisation
	-- et des ennemis à barre de nom ; réponses secrètes montrées telles quelles, jamais comparées
	castOnMe = false,          -- ma case prend le repère du jeu pendant qu'on incante un sort sur moi
	castTarget = false,        -- cases Cible et Focalisation : « sur : nom » du joueur visé, à la couleur de sa classe
	castCC = false,            -- sort que le jeu juge important : une teinte sur la case de l'incantateur et la mienne
	castCCColor = "YELLOW",    -- cette teinte (jaune au départ, décision de l'auteur du 19/12/2026)
	interruptMe = false,       -- un instant au-dessus de mes cases : qui a coupé mon sort
	-- Champ de bataille (Flag.lua, Share.lua, 1.71.0)
	flagMark = true,           -- fanion du jeu sur la case du porteur du drapeau, et sur la case Cible ou Focalisation
	bgSizes = false,           -- un profil par taille de champ de bataille (10, 15, 40) au lieu d'un seul
	showPinned = true,         -- cadre « Épinglés » : les joueurs de ma liste (vide, il ne s'affiche pas)
	pinned = {},               -- joueurs épinglés, par nom : pinned["Nom-Royaume"] = true
	-- Répartition entre soigneurs (Assign.lua) : les joueurs dont je m'occupe portent un repère « pour moi »
	assignMark = true,         -- repère sur mes joueurs (rien ne s'affiche tant qu'aucun groupe ni joueur n'est choisi)
	assignGroups = {},         -- groupes de raid dont je m'occupe : assignGroups[3] = true
	assignPlayers = {},        -- joueurs dont je m'occupe (un tank...), par nom : assignPlayers["Nom-Royaume"] = true
	assignFade = false,        -- (éteint au départ) estomper un peu les autres joueurs
	autoShrink = false,        -- réduire les cases en grand raid
	iconsOutside = false,      -- Barre et Bandeau : mes soins et les affaiblissements à droite de la case (Themes.lua, Z.SideRoom)
	screenPx = false,          -- « Lisible sur mon écran » : les 16 pixels comptés en pixels de l'écran (Themes.lua, Z.ScreenRatio)
	labelOptions = true,       -- clic droit sur une étiquette « Groupe » : ouvrir les options
	lockMode = "FREE",         -- déplacement des cadres : libre, verrouillé, ou en maintenant Alt, Ctrl ou Maj
	showGroupLabels = true,    -- « Groupe 1 »... au-dessus de chaque colonne (ou le rôle en rangement par rôle)
	frameAlpha = 100,          -- opacité générale, en %
	perfMode = false,          -- mode performance (Perf.lua) : portée 1 fois par seconde, auras regroupées 10 fois par seconde au plus
	minimapButton = true,      -- bouton au bord de la mini-carte
	minimapAngle = 215,        -- sa place autour de la mini-carte, en degrés

	-- Apparence
	shape = "TILE",            -- forme des cases : Barre, Tuile, Carré, Bandeau (chacune règle taille, texte et mana)
	shapeSizes = {},           -- C90 : taille, texte et mana laissés sur chaque forme, rendus au retour : shapeSizes.TILE.width
	corners = "SHARP",         -- angles des cases : droits ou arrondis
	groupPanel = false,        -- fond et bordure autour de chaque groupe
	theme = "PURE", texture = "THEME",
	color = "CLASS",           -- couleur des barres : classe, ou vie restante
	text = "DEFICIT",          -- texte de vie
	fontSize = 11,
	smooth = true,             -- barres animées
	brightness = 100,          -- luminosité des barres, en %
	classIntensity = "VIVID",  -- couleurs de classe : naturelles (celles du jeu) ou vives
	highContrast = false,      -- mode contraste élevé
	rangeAlpha = 35,           -- opacité d'un joueur hors de portée, en %
	farHint = true,            -- joueur très loin (le jeu ne le voit plus) : case plus estompée, empreintes au centre
	losHint = true,            -- soin refusé car le joueur est hors de vue : œil au centre de sa case, 3 secondes
	healthyFade = false,       -- (éteint au départ) joueur en bonne santé : vie, mana et nom estompés au-dessus du seuil (Frames.lua)
	healthyFadeAt = 90,        -- seuil de bonne santé, en % de vie

	-- Indicateurs (chacun peut être coupé)
	showIncoming = true,       -- soins en route
	incomingSplit = "SPLIT",   -- soins en route de qui : le mien puis ceux des autres (plus pâles), les miens seulement, ou tous ensemble
	castFill = true,           -- mon soin en route se remplit au rythme de mon incantation
	overhealWarn = true,       -- alerte de gaspillage : mon soin en route ambre si les soins en route dépassent la vie qui manque, cuivre au-delà d'un quart de la vie
	incomingText = false,      -- chiffre des soins en route (« +2,1k »), même en combat
	healLanding = true,        -- éclat bref sur mon soin en route quand mon incantation réussit
	hotPrediction = true,      -- ce que mes soins sur la durée vont encore rendre, sur la barre de vie (Hots.lua)
	hotPending = true,         -- ma Prière de guérison sur la barre de son porteur, « en attente » (Hots.lua)
	showAbsorb = true,         -- bouclier
	absorbStyle = "BAND",      -- place du bouclier : bande en bas de la case, ou à la suite de la vie (comme les cadres du jeu)
	absorbText = false,        -- chiffre du bouclier : ce qui reste à absorber (« +1,2k »), même en combat
	showName = true,           -- nom du joueur sur la case
	showRole = true,           -- icône de rôle
	showDpsRole = false,       -- icône de rôle aussi pour les DPS (C25, éteinte au départ)
	talentRole = true,         -- rôle du druide d'après ses talents, pas d'après sa forme (C43) ; autres classes : si le jeu n'en donne aucun
	showClassIcon = false,     -- icône de classe sur la case (éteinte au départ), placée par l'éditeur de placement
	showMarker = true,         -- marqueur de raid
	showLeader = true,         -- couronne du chef de groupe, drapeau des assistants en raid
	smallRetreat = true,       -- petite case (Tuile, Carré) qui manque de place : retire le moins utile (point E, Themes.lua)
	pingCells = true,          -- la touche « signal » du jeu marque le joueur de la case survolée
	showDispel = true,         -- cadre coloré de dissipation, et liseré de chaque icône d'affaiblissement à la couleur de son type
	dispelIcon = true,         -- icône du type à dissiper (goutte de magie, crâne de malédiction...), dessinée par le jeu
	showHots = true, hotStyle = "ICONS",
	hotCount = 4,              -- nombre de mes soins sur la durée affichés par case (icônes ou barres)
	hotSwipe = true,           -- icônes de mes soins : cercle qui se vide
	hotCountdown = true,       -- icônes de mes soins : secondes restantes, écrites par le jeu (allumé au départ depuis la refonte des options, choix de l'auteur)
	hotFade = false,           -- icônes de mes soins : l'icône s'assombrit vers la fin du soin
	hotCharges = true,         -- icônes de mes soins : nombre de charges
	showLockouts = true,       -- affaiblissement qui bloque un de mes sorts (Âme affaiblie, Longanimité, Z.lockouts) : assombri après mes soins
	lockoutCountdown = true,   -- ses secondes restantes, écrites par le jeu (même en combat)
	otherHots = false,         -- soins sur la durée des autres soigneurs (Z.otherHots), bordure grise, au bout de mes soins
	otherHotCount = 1,         -- places qu'ils prennent au bout de la rangée de mes soins
	cornerSpells = {},         -- un de mes sorts par coin de case, par classe : cornerSpells.DRUID.TOPLEFT = "Récupération"
	threatShow = "BAR",        -- menace : barre lumineuse en haut de la vie (jaune, orange, rouge), bordure rouge, les deux, ou rien (1.59.0)
	threatGlow = 50,           -- intensité du halo autour de cette barre, en % (0 : éteint ; fixe, sans clignotement)
	showDebuffs = true, debuffMode = "ALL",
	debuffCountdown = true,    -- secondes restantes sur les affaiblissements, le contrôle subi et la grande icône
	auraTooltips = "ALWAYS",  -- infobulle du jeu au survol d'une icône d'aura (Toujours, Hors combat, Non), clic-soin intact (Containers.lua)
	auraTooltipsWhich = "DEBUFFS", -- icônes qui ont cette infobulle : affaiblissements seulement, ou toutes (Containers.lua)
	debuffCount = 2,           -- nombre d'icônes d'affaiblissements par case (celui à dissiper d'abord, puis les autres)
	dispelBig = true,          -- affaiblissements que je peux dissiper un quart plus grands que les autres icônes
	dispelCount = 2,           -- affaiblissements que je peux dissiper montrés avant les autres (le plus important d'abord)
	bossDebuffs = true,        -- affaiblissement important en grand
	showControls = true,       -- joueur sous contrôle (étourdi, apeuré, métamorphosé) : l'icône au centre de sa case
	ccFirst = false,           -- contrôle que je peux dissiper (filtre RAID du jeu) : devant les autres, liseré de son type (1.72.0)
	locShow = false,           -- perte de contrôle du jeu (silence, école verrouillée...) : icône et temps restant (Loss.lua, 1.72.0)
	locHealer = false,         -- un soigneur qui perd le contrôle : liseré rouge sur sa case (Loss.lua, 1.72.0)
	charmShow = false,         -- allié sous Contrôle mental : case violette, rayée, avec un masque (Charm.lua)
	charmAlert = false,        -- le dire au-dessus de mes cases, pour moi seul, une fois par contrôle (Charm.lua)
	showDefensives = true,     -- gros défensifs posés par n'importe qui (Z.defensives, Data.lua) : leur icône sur la case
	defStyle = "SAME",         -- qui l'a posé : tous en bleu, ou distingués (le sien bleu, reçu d'un autre or, le vôtre vert et plus grand, 1.75.0)
	lowHealth = true, lowHealthAt = 25,
	rescue = false,            -- sauvetage prêt : sous le seuil de vie basse, en combat, l'icône de mon sort d'urgence prêt (Rescue.lua, 1.75.0)
	rescueSpell = 0,           -- mon sort d'urgence (Z.rescueSpells, Data.lua) ; 0, ou un sort d'une autre classe : le premier que je connais
	missingBuffs = true,       -- buff de groupe manquant (hors combat)
	uniqueLive = true,         -- mes buffs uniques (Bouclier de terre...) en temps réel sur le porteur, gris dessous (C33)
	combatBuffs = true,        -- en combat, le jeu cache les buffs : mes buffs à reposer, d'après la mémoire, en gris (Auras.lua, Due)
	pvpBuffs = true,           -- même chose en combat en champ de bataille et en arène ; là, seul ce réglage décide (Auras.lua, Due)
	buffPanel = true,          -- panneau des buffs manquants, cliquable (hors combat, Buffs.lua), buffs uniques compris
	tankBuffs = "TANK",        -- buffs de tank (Fureur vertueuse) : quand je tanke (rôle, talents, posture, seul), ou toujours (Data.lua)
	tankBuffWarn = true,       -- en groupe, mon buff de tank posé sans être le tank : un avertissement à l'écran (Data.lua)
	reagentWarn = true,        -- composant de la version de groupe : « composant manquant » ou stock bas sur la ligne (Buffs.lua)
	reagentLow = 5,            -- stock bas : composants restants à partir desquels le nombre s'affiche (0 : jamais)
	auraOther = true,          -- aura qu'un autre paladin fait déjà porter : une autre de ma liste est proposée (Data.lua)
	buffHideTaxi = true,       -- panneau des buffs manquants caché pendant un trajet en vol (pas les cases), de retour à l'arrivée (Buffs.lua)
	combatKey = true,          -- en combat, la touche du prochain buff relance mon buff unique sur son porteur (Buffs.lua)
	buffPlace = "FRAMES",      -- où : collé sous les cadres, à la forme des cases (départ), ou fenêtre posée où l'on veut
	buffWatch = {},            -- « Mes buffs » : buffWatch[numéro du buff] = { pve = bool, pvp = bool, [arbre de talents] = { pve, pvp } } ; absent : le départ de Data.lua
	buffRenew = 75,            -- proposer à nouveau un buff qui finit dans moins de N secondes (0 : seulement s'il manque)
	spiritAll = false,         -- Esprit divin pour tout le monde, pas seulement les joueurs à mana (Data.lua, Z.BuffNeedsMana)
	buffGroupAt = 3,           -- joueurs sans le buff à partir desquels la version de groupe (tout le raid) est proposée
	buffGroups = {},           -- groupes de raid que je buffe : buffGroups[3] = false écarte le groupe 3 ; vide : tous (BuffAssign.lua)
	blessingPick = {},         -- bénédiction par type de joueur : blessingPick.TANK = numéro du sort, 0 = aucune ; absent : le départ
	castIndicator = "OFF",     -- temps de recharge global et incantation (Cast.lua) : aucun, barre sous ma case, anneau au curseur
	cooldownPanel = true,      -- (allumé au départ depuis la refonte des options, choix de l'auteur) « Mes recharges » : rangée d'icônes de mes sorts à recharge sous les cadres, même en combat (Cooldowns.lua)
	cooldownShow = "ALL",      -- icônes montrées : tous mes sorts (prêts nets, en recharge grisés) ou seulement ceux qui rechargent
	cooldownIgnored = {},      -- sorts à ne pas montrer dans « Mes recharges » et les recharges du groupe, par leur nom
	totemPanel = false,        -- « Mes totems » : mes totems posés (Feu, Terre, Eau, Air) sous les cadres, même en combat (Totems.lua)
	groupCooldowns = false,    -- recharges du groupe : les gros sorts des alliés qui ont Lyorune, sous les cadres (GroupCooldowns.lua)
	channelMark = true,        -- soin canalisé sur un joueur (Pénitence) : un trait se vide sur sa case au rythme de la canalisation (Frames.lua)
	manaBars = "ALL",          -- barre de mana : personne, soigneurs, tous
	powerHeight = 4,           -- hauteur de la barre de mana, en pixels
	manaColor = "BLUE",        -- couleur de la barre de mana (teintes de Z.manaColors, Frames.lua)
	fiveSecondRule = true,     -- (allumé au départ depuis la refonte des options, choix de l'auteur) trait sur ma case pendant les 5 secondes sans régénération après un sort (Mana.lua)
	manaCost = "OFF",          -- pendant mon incantation, la mana que le sort va prendre (sort instantané : celle qu'il vient de prendre) : sur ma barre de mana, en chiffres, ou les deux (Mana.lua)
	manaEdge = 20,             -- liseré bleu au bord de l'écran quand ma mana passe sous ce % (0 : jamais ; courbe du jeu)
	lowManaHealers = 20,       -- icône de boisson sur la case d'un soigneur sous ce % de mana (0 : jamais ; courbe du jeu, marche en combat)
	drinkHealers = true,       -- soigneur qui boit : l'icône de sa boisson à côté de sa mana basse (Z.drinkSpells, Data.lua)
	manaPercent = false,       -- pourcentage de mana écrit dans la barre (elle passe alors à 8 pixels au moins)
	showTooltip = true,
	clickTooltip = true,       -- mes clics et touches dans l'infobulle d'une case (hors combat)
	showHealAbsorb = true,     -- part de vie « mangée » par un affaiblissement avant que les soins comptent
	showCenter = true,         -- icône centrale (appel, résurrection, hors de vue, invocation, autre phase, très loin)
	showSummonPhase = true,    -- icône d'invocation en cours, ou de joueur dans une autre phase
	centerTimers = true,       -- temps qui reste sur l'icône centrale (rez reçu, invocation proposée) et coche du joueur relevé
	privateAuras = true,       -- auras privées des boss, dessinées par le jeu sur la case
	privateAuraSize = 20,      -- leur taille, en pixels
	privateAuraPoint = "CENTER", -- leur place sur la case
	importantGlow = true,      -- contour lumineux quand un affaiblissement important est posé
	importantSound = false,    -- son quand un affaiblissement de la liste « À mettre en avant » est posé

	-- Clics
	castOnDown = true,         -- lancer le sort dès l'appui
	newSpellAlert = true,      -- signaler un sort appris qui n'a encore aucun clic ni aucune touche
	actionBarMacros = false,   -- créer une macro du jeu par sort de mes clics, pour les barres de sorts (à la demande)
	autoRes = true,            -- le même clic relève un joueur mort
	externalClicks = false,    -- laisser Clique ou le clic-soin du jeu gérer les cases
	clicks = {},               -- clics de souris par classe : clicks.PRIEST["shift-1"] = "Rénovation" (PRIEST2 : 2e spécialisation)
	hoverKeys = {},            -- touches au survol par classe : hoverKeys.PRIEST[1] = { key = "F", spell = "Rénovation" }
	clickTrinkets = {},        -- bijoux utilisés avant le sort : clickTrinkets.PRIEST["shift-1"] = 1, 2 ou 3 (voir Clicks.lua)
	clickVariants = {},        -- variantes d'un raccourci : clickVariants.PRIEST["shift-1"] = { enemy = ..., pvp = ..., ooc = ... } (Clicks.lua)
	enemyGuard = true,         -- aucun soin sur un ennemi : un raccourci sans variante « sur un ennemi » n'y fait rien
	keyEnemy = "NOTHING",      -- touche au survol sans sort d'ennemi, sur un ennemi : rien, ou ma barre d'action (Clicks.lua)
	charmMode = "ENEMY",       -- mes raccourcis sur la case d'un allié sous Contrôle mental : rien, comme un ennemi, mes sorts choisis (Clicks.lua)
	trinketButtons = false,    -- montrer les boutons « bijou avec le sort » sur chaque ligne de clic
	clickConflictAlert = true, -- signaler un clic que le « clic pour lancer » du jeu prend aussi
	clicksPerSpec = true,      -- des clics et des touches propres à chaque spécialisation (groupe de talents)
	clickStats = false,        -- (éteint au départ) compter mes clics et mes touches au survol, par personnage (Clicks.lua)
	rankChoice = false,        -- (éteint au départ) choisir le rang de chaque raccourci ; éteint : toujours le rang le plus haut
	rankAdapt = true,          -- un rang choisi trop fort pour un joueur de bas niveau est baissé sur sa case (hors combat)
	macros = {},               -- ma bibliothèque de macros, par classe : macros.PRIEST[1] = { name = "...", body = "..." }
	macroAutoTarget = true,    -- une commande de macro sans cible vise la case

	-- Les amis de Lyorune
	notebook = true,           -- tenir « Votre carnet » : mes soins, résurrections et buffs réussis, par personnage (Tally.lua)
	tallyExit = true,          -- bilan du jour dans la discussion en sortant d'un donjon ou d'un raid (Tally.lua)
	channelFR = false,         -- (éteint au départ) rejoindre le canal des soigneurs en français, « LyoruneFR » (Channels.lua)
	channelEN = false,         -- (éteint au départ) rejoindre le canal des soigneurs en anglais, « LyoruneEN »
	channelDE = false,         -- (éteint au départ) rejoindre le canal des soigneurs en allemand, « LyoruneDE »
	channelES = false,         -- (éteint au départ) rejoindre le canal des soigneurs en espagnol, « LyoruneES »
	channelPT = false,         -- (éteint au départ) rejoindre le canal des soigneurs en portugais, « LyorunePT »
	channelKO = false,         -- (éteint au départ) rejoindre le canal des soigneurs en coréen, « LyoruneKO »
	channelZH = false,         -- (éteint au départ) rejoindre le canal des soigneurs en chinois simplifié, « LyoruneZH »
	channelTW = false,         -- (éteint au départ) rejoindre le canal des soigneurs en chinois traditionnel, « LyoruneTW »
	channelLocks = {},         -- par faction et royaume (« Alliance-Royaume »), noms de canal refusés à l'entrée -> heure, passés un jour

	-- Listes personnelles (noms de sorts)
	extraTracked = {},         -- mes sorts à suivre en plus
	ignoredNames = {},         -- affaiblissements à ne jamais afficher
	importantNames = {},       -- affaiblissements à afficher en grand
	shownDebuffs = {},         -- affaiblissements « Toujours montrés », par numéro : vrai coché, faux décoché (Z.shownDebuffs, Data.lua)

	-- Alertes
	manaAlert = true, manaThreshold = 20, manaText = "Mana faible : {mana} % ! Laissez-moi boire.",
	regenAlert = true, regenThreshold = 90, regenText = "Mana remontée ({mana} %), prêt à repartir !",
	resAlert = true, resText = "Je ressuscite {nom}.",
	alertChannel = "SAY",
	soundDispel = false,       -- son quand une dissipation est possible
	soundMana = false,         -- son quand ma mana est faible

	-- Profils (Share.lua) : mes réglages d'apparence enregistrés sous un nom, et choisis seuls selon le groupe
	profiles = {},             -- profiles["Raid"] = { width = 80, ... } : seulement les réglages d'apparence
	activeProfile = "",        -- profil en cours ("" : aucun), enregistré tout seul avant d'en changer
	autoProfile = false,       -- changer de profil tout seul selon la taille du groupe et la spécialisation
	zoneProfile = false,       -- en raid et champ de bataille : le profil de la taille prévue par l'instance dès l'entrée
	sizePreview = false,       -- Accueil des options : la miniature prend l'apparence du profil prévu pour la taille montrée
	autoProfiles = {},         -- par classe et spécialisation : autoProfiles.PRIEST["20"] = "Raid" (PRIEST2 : 2e spécialisation)

	-- Divers
	language = "AUTO",
	newsMode = "CHAT",         -- après une mise à jour : une ligne dans le chat (CHAT), la fenêtre (WINDOW) ou rien (OFF)
	syncEnabled = true,        -- synchronisation entre joueurs (Comm.lua) : décochée, aucun message invisible ne part ni n'est lu
	versionNotice = true,      -- prévenir si un membre du groupe a une version plus récente
	acceptConfigs = true,      -- accepter qu'un joueur me propose sa configuration
	resSync = true,            -- qui relève qui : le nom du soigneur qui relève s'affiche sur la case du mort
	assignAccept = true,       -- appliquer la répartition envoyée par le chef ou un assistant (Assign.lua, BuffAssign.lua)
	cooldownShare = false,     -- partager mes recharges : mes gros sorts annoncés au groupe (éteint : au joueur de choisir)
	greaterBlessings = false,  -- Bénédictions supérieures : une par classe, quand toute la classe reçoit la même de moi (Z.GreaterPlan)
	blessingSync = true,       -- entente entre paladins : chacun annonce ses bénédictions, aucun ne pose celle d'un autre
	showRunes = true,          -- inscription runique animée au bas de la fenêtre d'options
	windowTheme = "MODERN",    -- thème des fenêtres de Lyorune (pas des cases) : Moderne, Classique, MMORPG, classes, Noël
	optionsScale = 100,        -- taille de la fenêtre des options, en % : tirée par son coin bas droit (UI.ScaleGrip)
	reduceMotion = false,      -- animations réduites : fondus courts seulement, rien en boucle
	magicEffects = true,       -- effets magiques des fenêtres : animation du logo, particules, étincelle de soin
	logoAnimation = "AURORA",  -- animation autour du logo des options (avec les effets magiques) : Aurore, Sceau, Souffle, Aucune
	errorNotice = true,        -- message discret (une fois par session) quand Lyorune rencontre une erreur
	tutorialDone = false,
	wizardDone = false,        -- assistant du premier lancement (Wizard.lua) déjà vu
}

Z.limits = {
	width = { 50, 240, 2 }, height = { 24, 120, 2 }, spacing = { 0, 12, 1 }, fontSize = { 8, 16, 1 },
	frameAlpha = { 30, 100, 5, unit = "%" }, brightness = { 40, 100, 5, unit = "%" }, rangeAlpha = { 10, 100, 5, unit = "%" },
	scale = { 50, 200, 5, unit = "%" }, petSize = { 40, 100, 5, unit = "%" }, gridSize = { 2, 20, 1 }, placement = { -240, 240, 1, size = { 50, 300, 10 } }, -- placement : décalage d'un élément dans chaque sens (jusqu'à la plus grande largeur de case, 1.49.0), et sa taille en % de sa taille d'origine
	lowHealthAt = { 10, 60, 5, unit = "%" }, threatGlow = { 0, 100, 25, unit = "%" }, healthyFadeAt = { 50, 100, 5, unit = "%" }, powerHeight = { 2, 60, 1 }, privateAuraSize = { 12, 40, 2, unit = "px" }, hotCount = { 1, 6, 1 }, otherHotCount = { 1, 3, 1 }, debuffCount = { 2, 5, 1 }, dispelCount = { 1, 3, 1 }, manaThreshold = { 5, 80, 5, unit = "%" }, regenThreshold = { 50, 100, 5, unit = "%" },
	buffRenew = { 0, 900, 15, unit = "s" }, buffGroupAt = { 2, 5, 1, unit = "joueurs" },
	reagentLow = { 0, 20, 1 },
	optionsScale = { 75, 115, 1, unit = "%" },
}

-- Le plus petit nombre permis pour un réglage : celui de la forme (Z.shapes, « min », Themes.lua), sinon Z.limits.
-- shapeId : une autre forme que celle choisie. Un « min » qui est une fonction se calcule (Bandeau : depuis la police,
-- la barre de mana et la hauteur, Z.StripLeast). height : la hauteur d'une autre case que celle des réglages (familier).
function Z.MinLimit(key, shapeId, height)
	local id = shapeId or Z.db.shape
	local shape = Z.shapes[id]
	local least = shape and shape.min
	if type(least) == "function" then least = least(id, height) end
	return least and least[key] or Z.limits[key][1]
end

-- Case plus petite que sa forme ne le permet (ancienne version, import, profil, changement de forme) : remontée
function Z.RaiseCell()
	local db = Z.db
	db.width = math.max(db.width, Z.MinLimit("width"))
	db.height = math.max(db.height, Z.MinLimit("height"))
end

Z.choices = {
	layout = { { "GROUP", "Par groupe" }, { "ROLE", "Par rôle" }, { "GRID", "Grille" } },
	sortOrder = { { "INDEX", "Ordre du groupe" }, { "NAME", "Par nom" }, { "CLASS", "Par classe, puis nom" } },
	roleOrder = {
		{ "TANK,HEALER,DAMAGER", "Tank, soin, dégâts" }, { "TANK,DAMAGER,HEALER", "Tank, dégâts, soin" },
		{ "HEALER,TANK,DAMAGER", "Soin, tank, dégâts" }, { "HEALER,DAMAGER,TANK", "Soin, dégâts, tank" },
		{ "DAMAGER,TANK,HEALER", "Dégâts, tank, soin" }, { "DAMAGER,HEALER,TANK", "Dégâts, soin, tank" },
	},
	groupWrap = { { 0, "Tous à la suite" }, { 2, "2" }, { 3, "3" }, { 4, "4" }, { 5, "5" } },
	horizontal = { { false, "En colonnes" }, { true, "En lignes" } },
	manaEdge = { { 0, "Non" }, { 10, "Sous 10 %" }, { 20, "Sous 20 %" }, { 30, "Sous 30 %" }, { 40, "Sous 40 %" } },
	hitFollow = { { "AUTO", "Ma cible, sinon ma focalisation" }, { "target", "Ma cible" }, { "focus", "Ma focalisation" } },
	hitColor = { { "ORANGE", "Orange" }, { "CYAN", "Turquoise" }, { "WHITE", "Blanc" } },
	keyEnemy = { { "NOTHING", "Ne rien faire" }, { "BAR", "Ma barre d'action" } },
	charmMode = { { "NONE", "Ne rien lancer" }, { "ENEMY", "Comme un ennemi" }, { "OWN", "Mes sorts choisis" } },
	castCCColor = { { "VIOLET", "Violet" }, { "RED", "Rouge" }, { "YELLOW", "Jaune" } },
	defStyle = { { "SAME", "Tous pareils" }, { "SPLIT", "Distinguer" } },
	targetSize = { { "THIN", "Fine" }, { "THICK", "Épaisse" } },
	targetColor = { { "WHITE", "Blanc" }, { "YELLOW", "Jaune" }, { "PINK", "Rose" } },
	focusColor = { { "WHITE", "Blanc" }, { "YELLOW", "Jaune" }, { "PINK", "Rose" } },
	threatShow = { { "BAR", "Barre lumineuse" }, { "BORDER", "Bordure rouge" }, { "BOTH", "Les deux" }, { "OFF", "Non" } },
	lowManaHealers = { { 0, "Non" }, { 10, "Sous 10 %" }, { 20, "Sous 20 %" }, { 30, "Sous 30 %" }, { 40, "Sous 40 %" } },
	absorbStyle = { { "BAND", "Bande en bas" }, { "FOLLOW", "À la suite de la vie" } },
	incomingSplit = { { "SPLIT", "Séparés" }, { "MINE", "Les miens" }, { "ALL", "Tous ensemble" } },
	shape = { { "BAR", "Barre" }, { "TILE", "Tuile" }, { "SQUARE", "Carré" }, { "BANNER", "Bandeau" } },
	corners = { { "SHARP", "Droits" }, { "ROUND", "Arrondis" } },
	classIntensity = { { "NATURAL", "Naturelles" }, { "VIVID", "Vives" } },
	lockMode = { { "FREE", "Libre" }, { "LOCKED", "Verrouillé" }, { "ALT", "Avec Alt" }, { "CTRL", "Avec Ctrl" }, { "SHIFT", "Avec Maj" } },
	visibility = { { "ALWAYS", "Toujours" }, { "COMBAT", "En combat seulement" } },
	pets = { { "OFF", "Non" }, { "PARTY", "En groupe" }, { "RAID", "En groupe et en raid" } },
	color = { { "CLASS", "Classe" }, { "HEALTH", "Vie restante" } },
	text = { { "DEFICIT", "Vie manquante" }, { "PERCENT", "Pourcentage" }, { "CURRENT", "Vie et total" }, { "NONE", "Aucun" } },
	hotStyle = { { "ICONS", "Icônes" }, { "BARS", "Barres fines" } },
	buffPlace = { { "FRAMES", "Avec les cadres" }, { "FREE", "Où vous voulez" } },
	tankBuffs = { { "TANK", "Quand je tanke" }, { "ALWAYS", "Toujours" } },
	castIndicator = { { "OFF", "Aucun" }, { "BAR", "Barre sous ma case" }, { "RING", "Anneau au curseur" } },
	cooldownShow = { { "ALL", "Tous mes sorts" }, { "COOLING", "En recharge seulement" } },
	debuffMode = { { "ALL", "Tous" }, { "USEFUL", "Utiles" }, { "DISPEL", "Ceux que je dissipe" } },
	auraTooltips = { { "ALWAYS", "Toujours" }, { "OOC", "Hors combat" }, { "NO", "Non" } },
	auraTooltipsWhich = { { "DEBUFFS", "Affaiblissements seulement" }, { "ALL", "Toutes" } },
	manaBars = { { "OFF", "Personne" }, { "HEALERS", "Soigneurs" }, { "ALL", "Tous" } },
	manaCost = { { "OFF", "Non montré" }, { "BAR", "Sur la barre" }, { "NUMBER", "En chiffres" }, { "BOTH", "Barre et chiffres" } },
	manaColor = { { "BLUE", "Bleu" }, { "SKY", "Bleu ciel" }, { "PURPLE", "Violet" }, { "TEAL", "Turquoise" }, { "WHITE", "Blanc" } },
	privateAuraPoint = { { "CENTER", "Au centre" }, { "TOP", "En haut" }, { "BOTTOM", "En bas" }, { "LEFT", "À gauche" }, { "RIGHT", "À droite" } },
	alertChannel = { { "SAY", "Dire" }, { "GROUP", "Groupe ou raid" } },
	-- Thème des fenêtres : liste déroulante en trois groupes (3e place de chaque choix, titre du menu)
	windowTheme = {
		{ "MODERN", "Moderne", "Habillages" }, { "CLASSIC", "Classique", "Habillages" }, { "MMO", "MMORPG", "Habillages" },
		{ "CLASS", "Ma classe", "Classes" }, { "DRUID", "Druide", "Classes" }, { "PRIEST", "Prêtre", "Classes" },
		{ "SHADOW", "Prêtre (Ombre)", "Classes" }, { "PALADIN", "Paladin", "Classes" }, { "SHAMAN", "Chaman", "Classes" },
		{ "WINTER", "Noël", "Saison" },
	},
	logoAnimation = { { "AURORA", "Aurore" }, { "SEAL", "Sceau" }, { "BREATH", "Souffle" }, { "OFF", "Aucune" } },
	newsMode = { { "CHAT", "Ligne dans le chat" }, { "WINDOW", "Fenêtre" }, { "OFF", "Rien" } },
	language = { { "AUTO", "Automatique" } }, -- (complétée par Z.languages, juste dessous)
}

-- Langues de Lyorune, une ligne chacune, dans l'ordre des options : code du jeu, nom écrit dans sa langue, fin du
-- nom de son canal (« LyoruneDE », réglage channelDE), libellé de sa case dans les options, virgule décimale, noms communs à majuscule,
-- second code du jeu lu par la même traduction (l'espagnol d'Amérique), police du jeu qui a ses lettres (présente dans tous les clients). Une langue traduite ailleurs que dans le code a son fichier Locales\<code>.lua ; un texte qui y manque s'écrit en anglais.
Z.languages = {
	{ code = "frFR", name = "Français", channel = "FR", label = "Canal en français", comma = true },
	{ code = "enUS", name = "English", channel = "EN", label = "Canal en anglais" },
	{ code = "deDE", name = "Deutsch", channel = "DE", label = "Canal en allemand", comma = true, capitals = true },
	{ code = "esES", name = "Español", channel = "ES", label = "Canal en espagnol", comma = true, also = "esMX" },
	{ code = "ptBR", name = "Português", channel = "PT", label = "Canal en portugais", comma = true },
	{ code = "koKR", name = "한국어", channel = "KO", label = "Canal en coréen", font = "Fonts\\2002.TTF" },
	{ code = "zhCN", name = "简体中文", channel = "ZH", label = "Canal en chinois simplifié", font = "Fonts\\ARKai_T.ttf" },
	-- (même police que le simplifié : blei00d.TTF, celle du client de Taïwan, n'a pas les lettres accentuées)
	{ code = "zhTW", name = "繁體中文", channel = "TW", label = "Canal en chinois traditionnel", font = "Fonts\\ARKai_T.ttf" },
}
local languageOf = {}
for i, language in ipairs(Z.languages) do
	languageOf[language.code] = language
	if language.also then languageOf[language.also] = language end
	Z.choices.language[i + 1] = { language.code, language.name }
end

-- Réglages propres à l'ordinateur ou au personnage : ni partagés, ni réinitialisés avec le reste
Z.private = { minimapAngle = true, tutorialDone = true, wizardDone = true, language = true,
	newsMode = true, -- comment je veux être prévenu des mises à jour : jamais pris d'une configuration partagée
	optionsScale = true, -- la taille de ma fenêtre des options : idem, et gardée par la réinitialisation
	macros = true, -- mes macros : jamais partagées, jamais effacées par la réinitialisation
	pinned = true, -- mes joueurs épinglés : des noms, jamais partagés
	assignGroups = true, assignPlayers = true, -- ma part de la répartition : propre à chaque raid, jamais partagée
	buffGroups = true, -- mes groupes à buffer : idem
	profiles = true } -- mes profils enregistrés : idem (la réinitialisation quitte seulement le profil en cours)

-- Réglages qu'un profil ne change jamais : clics, listes, annonces, fenêtres de Lyorune, profils eux-mêmes.
-- Tous les autres (cadres, apparence, indicateurs, soins) suivent le profil. Un nouveau réglage d'apparence
-- n'a donc rien à faire ici ; un nouveau réglage d'une autre sorte doit y être ajouté.
Z.notInProfile = {
	minimapButton = true, minimapAngle = true,
	castOnDown = true, newSpellAlert = true, actionBarMacros = true, autoRes = true, externalClicks = true,
	clicks = true, hoverKeys = true, clicksPerSpec = true, macros = true, macroAutoTarget = true,
	clickTrinkets = true, clickConflictAlert = true, trinketButtons = true, clickStats = true,
	rankChoice = true, rankAdapt = true, clickVariants = true, enemyGuard = true, keyEnemy = true, charmMode = true, charmAlert = true, notebook = true, tallyExit = true,
	rescue = true, rescueSpell = true, -- (sauvetage prêt : un choix de soigneur, un sort de ma classe, comme mes clics)
	channelFR = true, channelEN = true, channelDE = true, channelES = true, channelPT = true, channelKO = true, channelZH = true, channelTW = true, channelLocks = true,
	extraTracked = true, ignoredNames = true, importantNames = true, shownDebuffs = true, pinned = true,
	assignMark = true, assignGroups = true, assignPlayers = true, assignFade = true, assignAccept = true,
	manaAlert = true, manaThreshold = true, manaText = true, regenAlert = true, regenThreshold = true, regenText = true,
	resAlert = true, resText = true, alertChannel = true, soundDispel = true, soundMana = true,
	profiles = true, activeProfile = true, autoProfile = true, autoProfiles = true, bgSizes = true, zoneProfile = true, sizePreview = true,
	language = true, newsMode = true, syncEnabled = true, versionNotice = true, acceptConfigs = true, resSync = true, showRunes = true, windowTheme = true, optionsScale = true,
	reduceMotion = true, magicEffects = true, logoAnimation = true, errorNotice = true, tutorialDone = true, wizardDone = true,
	buffPanel = true, combatKey = true, buffPlace = true, castIndicator = true, buffWatch = true, buffRenew = true, buffGroupAt = true, spiritAll = true,
	cooldownPanel = true, cooldownShow = true, cooldownIgnored = true, groupCooldowns = true, cooldownShare = true, totemPanel = true,
	buffGroups = true, blessingPick = true, blessingSync = true, greaterBlessings = true,
	tankBuffs = true, tankBuffWarn = true, reagentWarn = true, reagentLow = true, auraOther = true, buffHideTaxi = true,
	placement = true, -- propre à chaque personnage (1.49.0) ; un profil en garde une copie à part (places, Share.lua)
}

-- Position des cadres : gardée pour chaque personnage (LyoruneCharDB). Un personnage neuf part d'ici.
Z.charDefaults = {
	pos = { "CENTER", -320, 60 },
	tankPos = { "CENTER", -320, 200 },
	extraPos = { "CENTER", 120, 200 }, -- cible, cible de la cible, focalisation
	pinnedPos = { "CENTER", 120, 60 }, -- joueurs épinglés
	buffPos = { "CENTER", 360, 0 },    -- panneau des buffs manquants
	channels = {},                     -- canaux des soigneurs rejoints par Lyorune sur ce personnage : { FR = "LyoruneFR" }
	buffTarget = {},                   -- buffTarget.name : le joueur de /lyorune porteur (tous mes buffs uniques) ;
	                                   -- buffTarget.byId[numéro] = { mode = "TANK"/"ME"/"NAME", name } : choix par buff (Buffs.lua)
	talentPlan = {},                   -- talentPlan.build, .build2 : build de talents suivi dans chaque spécialisation ; .quiet : vrai,
	                                   -- ne pas prévenir quand un point se débloque (fenêtre Talents de soin)
	-- specChoice (sans valeur au départ) : specChoice[arbre de talents][ligne de buff] = dernier enchantement d'arme ou
	--                                aura lancé dans cette spécialisation (Data.lua) ; lastChoice[ligne] : sans spécialisation
}

----------------------------------------------------------------------------------------------------
-- Traduction : Z.L["texte français"] renvoie la traduction si elle existe, sinon le texte lui-même. Un texte
-- absent d'une autre langue que l'anglais (les nouveautés) s'écrit en anglais.
----------------------------------------------------------------------------------------------------
Z.translations = {}
local NONE = {}
local activeTranslation, spareTranslation = NONE, NONE
Z.L = setmetatable({}, { __index = function(_, key) return activeTranslation[key] or spareTranslation[key] or key end })

-- Langue du jeu si Lyorune la parle, sinon l'anglais
function Z.GameLanguage()
	return (languageOf[GetLocale()] or languageOf.enUS).code
end

-- Polices. Un client coréen, chinois ou russe donne à STANDARD_TEXT_FONT une police qui a ses lettres (interface du
-- jeu : Blizzard_Fonts_Shared/Shared/GameFonts.xml) ; Friz Quadrata et les polices des titres ne les ont pas toutes.
local OTHER_LETTERS = { koKR = true, zhCN = true, zhTW = true, ruRU = true }
local ownFont -- police de la langue de Lyorune, si elle n'a pas l'alphabet latin
local gameLetters -- vrai : un client coréen, chinois ou russe, où les noms des joueurs demandent la police du jeu

-- Police à prendre pour écrire dans cette langue, nil si celle du jeu convient
function Z.LanguageFont(code)
	local language, game = languageOf[code], GetLocale()
	if not language or language == languageOf[game] then return nil end
	-- (la police du client de Taïwan n'a pas les lettres accentuées : celle du chinois traditionnel les a)
	return language.font or game == "zhTW" and code ~= "enUS" and languageOf.zhTW.font or nil
end

-- Police d'un texte écrit tout entier dans cette langue, quelle que soit celle de Lyorune (nom et exemple des vignettes,
-- phrases des canaux). La police chinoise n'a ni « ç » ni « ñ » (vu en jeu) : une langue à lettres latines prend celle
-- du jeu, ou Friz Quadrata, présente dans tous les clients, quand le jeu est lui-même en coréen ou en chinois.
function Z.SampleFont(code)
	local language, game = languageOf[code], languageOf[GetLocale()]
	if not language then return nil end
	if language.font then return language == game and STANDARD_TEXT_FONT or language.font end
	return game and game.font and "Fonts\\FRIZQT__.TTF" or STANDARD_TEXT_FONT
end

-- file : la police voulue par un thème (rien : celle du jeu) ; names : le texte peut être le nom d'un joueur
function Z.FontFor(file, names)
	return ownFont or not (names and gameLetters) and file or STANDARD_TEXT_FONT
end

-- Police du nom d'un joueur sur sa case : jamais celle de Lyorune, qui n'a pas toutes les lettres des noms du jeu (en
-- chinois, ni « ç » ni « ñ »)
function Z.NameFont(file)
	return not gameLetters and file or STANDARD_TEXT_FONT
end

-- Langue de Lyorune d'après ces réglages : le choix du joueur, sinon celle du jeu
local function ChosenLanguage(db)
	local wanted = db.language
	if wanted == nil or wanted == "AUTO" then wanted = Z.GameLanguage() end
	return languageOf[wanted] or languageOf.enUS
end

function Z:SetLanguage()
	local language = ChosenLanguage(Z.db)
	Z.speaks = language.code -- la langue affichée
	local english = language.code ~= "frFR" and Z.translations.enUS or NONE
	activeTranslation = Z.translations[language.code] or english -- (fichier absent ou abîmé : l'anglais)
	spareTranslation = activeTranslation ~= english and english or NONE
	Z.decimalPoint = not language.comma -- 0.25 en anglais, en coréen et en chinois, 0,25 ailleurs
	Z.keepCapitals = language.capitals
	gameLetters = OTHER_LETTERS[GetLocale()]
	ownFont = Z.LanguageFont(language.code) or language.font and STANDARD_TEXT_FONT or nil
	Z.UI.PlainSpaces(ownFont or gameLetters) -- (la police chinoise montre un carré pour l'espace insécable)
	Z.NameBindings()
end

-- Un nom au milieu d'une phrase : en minuscules, sauf dans une langue qui garde les majuscules de ses noms (allemand)
function Z.MidSentence(text) return Z.keepCapitals and text or Z.Lower(text) end

-- Majuscules et minuscules des lettres sans accent seulement : selon la langue du système, lower et upper changent
-- aussi un octet pris au milieu d'une lettre coréenne ou chinoise, qui devient illisible.
function Z.Lower(text) return (text:gsub("[A-Z]+", string.lower)) end
function Z.UpperFirst(text) return (text:gsub("^[a-z]", string.upper)) end
-- Sans espaces au début ni à la fin (même raison : jamais %s ni %c sur un nom ou un texte du joueur)
function Z.Trim(text) return (text:match("^[ \t\r\n]*(.-)[ \t\r\n]*$")) end

-- Les textes des autres langues quittent la mémoire (la traduction anglaise compte plusieurs milliers de textes) :
-- la langue choisie dans les options s'applique au prochain /reload, qui recharge tout.
function Z.FreeTranslations()
	if spareTranslation ~= NONE then -- de l'anglais, seulement ce qui manque à la langue choisie
		local rest = {}
		for key, text in pairs(spareTranslation) do
			if activeTranslation[key] == nil then rest[key] = text end
		end
		spareTranslation, Z.translations.enUS = rest, rest
	end
	for name, texts in pairs(Z.translations) do
		if texts ~= activeTranslation and texts ~= spareTranslation then Z.translations[name] = nil end
	end
end

-- Raccourcis du jeu (Bindings.xml, chargé tout seul par le jeu) : Échap, Options, Raccourcis, AddOns, Lyorune.
-- Aucune touche n'est posée au départ : le joueur choisit les siennes. Le jeu lit ces noms quand il affiche la liste.
Z.bindingNames = {
	LYORUNE_OPTIONS = "Ouvrir ou fermer les options",
	LYORUNE_FRAMES = "Afficher ou masquer les cadres (hors combat)",
	["CLICK LyoruneNextBuff:LeftButton"] = "Poser le prochain buff manquant (hors combat)",
	LYORUNE_TEST = "Mode test (faux groupe)",
	LYORUNE_TALENTS = "Ouvrir ou fermer les talents de soin",
}
function Z.NameBindings()
	_G.BINDING_HEADER_LYORUNE = "Lyorune"
	for name, text in pairs(Z.bindingNames) do _G["BINDING_NAME_" .. name] = Z.L[text] end
end

-- Appelée par les raccourcis de Bindings.xml (le prochain buff est un clic sur un bouton sécurisé, Buffs.lua)
function Lyorune_Binding(action)
	if not Z.header then return end -- Lyorune n'a pas pu démarrer
	if action == "OPTIONS" then
		Z:Try("raccourci : options", Z.ToggleOptions, Z)
	elseif action == "FRAMES" then
		Z:Try("raccourci : cadres", Z.ToggleFramesShown, Z)
	elseif action == "TEST" then
		Z:Try("raccourci : mode test", Z.TogglePreview, Z)
	elseif action == "TALENTS" then
		Z:Try("raccourci : talents de soin", Z.OpenTalents, Z)
	end
end

-- Nombre à virgule écrit pour le joueur : « 0,25 » en français, « 0.25 » en anglais
function Z.Decimal(value, digits)
	local text = ("%." .. (digits or 0) .. "f"):format(value)
	return Z.decimalPoint and text or (text:gsub("%.", ","))
end

-- Texte de la recherche : minuscules, accents retirés. Lua ne change que les lettres sans accent : sans cela,
-- « échelle » ne trouve pas « Échelle », et un mot tapé sans accent (« reglage ») ne trouve rien.
-- Le texte tapé et l'index passent tous deux par ici (options, orthographe d'un sort du grimoire).
local PLAIN = {}
for to, from in pairs({ a = "àâäáãÀÂÄÁÃ", e = "éèêëÉÈÊË", i = "îïíìÎÏÍÌ", o = "ôöóòõÔÖÓÒÕ", u = "ùûüúÙÛÜÚ",
	c = "çÇ", n = "ñÑ", y = "ÿŸ", oe = "œŒ", ae = "æÆ", ss = "ß" }) do
	for letter in from:gmatch("[\192-\255][\128-\191]*") do PLAIN[letter] = to end
end

-- Les accents d'abord : selon la langue du système, lower() peut changer les octets d'une lettre accentuée
function Z.SearchText(text)
	local plain = (text or ""):gsub("[\192-\255][\128-\191]*", PLAIN)
	return Z.Lower(plain)
end

function Z:Print(msg)
	print("|cff33dd88Lyorune|r : " .. tostring(msg))
end

----------------------------------------------------------------------------------------------------
-- Événements : Z:On("EVENEMENT", fonction)
----------------------------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local handlers = {}

function Z:On(event, fn)
	if not handlers[event] then
		if not pcall(eventFrame.RegisterEvent, eventFrame, event) then return end -- événement inconnu du client
		handlers[event] = {}
	end
	table.insert(handlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	for i = 1, #list do Z:Try(event, list[i], ...) end -- une erreur n'empêche pas la suite, et elle est notée
end)

----------------------------------------------------------------------------------------------------
-- Actions interdites en combat (taille, disposition, clics) : remises à la fin du combat
----------------------------------------------------------------------------------------------------
local pending = {}
-- C89 : prévenir seulement le joueur qui vient de changer un réglage (une fenêtre de réglages de Lyorune ouverte, ou
-- une commande /lyorune), une fois par combat. Sans elles, les remises automatiques (groupe qui change, sort appris,
-- profil par taille) se font en silence.
local SETTING_WINDOWS = { "LyoruneOptions", "LyoruneMacros", "LyorunePlacement", "LyoruneProfileCopy", "LyoruneWizard",
	"LyoruneConfigPrompt" }
local told, byCommand = false, false
local function Settling()
	if byCommand then return true end
	for _, name in ipairs(SETTING_WINDOWS) do
		local window = _G[name]
		if window and window:IsShown() then return true end
	end
	return false
end

function Z:Safe(key, fn)
	if InCombatLockdown() then
		if not told and Settling() then
			told = true
			Z:Print(Z.L["réglage gardé : le jeu interdit de changer les cadres en combat, il s'appliquera dès la fin du combat."])
		end
		pending[key] = fn
	else
		Z:Try(tostring(key), fn) -- un arrêt est écrit au journal (C17), même si un autre addon tient les erreurs
	end
end

Z:On("PLAYER_REGEN_ENABLED", function()
	told = false
	for key, fn in pairs(pending) do
		pending[key] = nil
		Z:Try("fin du combat : " .. tostring(key), fn) -- une action en erreur n'empêche pas les suivantes
	end
end)

----------------------------------------------------------------------------------------------------
-- Le groupe change (C17) : le jeu envoie GROUP_ROSTER_UPDATE en rafale (un raid qui se forme, un champ de bataille
-- qui se remplit). Lyorune l'écoute une seule fois et prévient chaque fichier en deux temps :
--   Z:OnRoster(fn)        : à l'image suivante, une fois pour toute la rafale de cette image (ce qui se voit) ;
--   Z:OnRosterSettled(fn) : quand le groupe ne bouge plus depuis un court instant (profil, réglages, listes),
--                           et toutes les 2 secondes au plus si le groupe ne cesse de bouger (grand champ de bataille).
----------------------------------------------------------------------------------------------------
local ROSTER_CALM, ROSTER_MAX = 0.4, 2 -- secondes sans changement avant le travail lourd ; attente la plus longue
local onRoster, onSettled = {}, {}
local rosterNext, rosterWave, burstStart = false, 0, nil

function Z:OnRoster(fn) onRoster[#onRoster + 1] = fn end
function Z:OnRosterSettled(fn) onSettled[#onSettled + 1] = fn end

local function RunAll(list, label)
	for i = 1, #list do Z:Try(label, list[i]) end
end

Z:On("GROUP_ROSTER_UPDATE", function()
	rosterWave = rosterWave + 1
	local wave = rosterWave
	burstStart = burstStart or GetTime()
	if not rosterNext then
		rosterNext = true
		C_Timer.After(0, function()
			rosterNext = false
			RunAll(onRoster, "groupe changé")
		end)
	end
	C_Timer.After(ROSTER_CALM, function()
		-- un autre changement est venu : il attend, sauf si la rafale dure depuis trop longtemps
		if wave == rosterWave or (burstStart and GetTime() - burstStart >= ROSTER_MAX) then
			burstStart = nil
			RunAll(onSettled, "groupe stable")
		end
	end)
end)

----------------------------------------------------------------------------------------------------
-- Démarrage
----------------------------------------------------------------------------------------------------
local function FillDefaults(db)
	for key, value in pairs(Z.defaults) do
		if db[key] == nil or type(db[key]) ~= type(value) then
			db[key] = type(value) == "table" and CopyTable(value) or value
		end
	end
	if db.rangeAlpha <= 1 then db.rangeAlpha = Z.defaults.rangeAlpha end -- ancien format (fraction)
end

-- "1.10.2" -> 11002, pour comparer deux versions
function Z.VersionNumber(text)
	local major, minor, patch = tostring(text):match("^(%d+)%.(%d+)%.?(%d*)")
	if not major then return 0 end
	return tonumber(major) * 10000 + tonumber(minor) * 100 + (tonumber(patch) or 0)
end

-- Marqueur de raid de chaque forme remis à sa place d'origine (le centre), sa taille gardée. Aussi pour un code reçu
-- d'une version d'avant (Share.lua).
function Z.CenterMarker(placement)
	for _, elements in pairs(type(placement) == "table" and placement or {}) do
		local at = type(elements) == "table" and elements.marker
		if type(at) == "table" then elements.marker = at[3] and { 0, 0, at[3] } or nil end
	end
end

-- Réglages venus d'une version plus ancienne
local function Migrate(db)
	local last, now = db.lastVersion and Z.VersionNumber(db.lastVersion), Z.VersionNumber(Z.version)
	if db.locked ~= nil then -- avant la 1.7.0 : une simple case « verrouiller »
		if db.locked == true and db.lockMode == nil then db.lockMode = "LOCKED" end
		db.locked = nil
	end
	-- 1.7.0 : la barre de mana passe à « Tous » par défaut, une seule fois, pour ceux qui gardaient l'ancien défaut
	if last and last < 10700 and db.manaBars == "HEALERS" then db.manaBars = "ALL" end
	-- 1.59.0 : bordure de menace et barre fine réunies en un seul réglage, la barre lumineuse pour tous (choix de
	-- l'auteur) ; qui avait les deux allumées les garde. Une seule fois : les deux anciens réglages s'effacent.
	if db.threatShow == nil and (db.showThreat ~= nil or db.threatBar ~= nil) then
		db.threatShow = (db.showThreat and db.threatBar) and "BOTH" or "BAR"
	end
	db.showThreat, db.threatBar = nil, nil
	-- Visite guidée coupée sur la carte « Placer les cadres » (/reload, déconnexion) : le déplacement des cadres que
	-- le joueur avait choisi revient, sauf s'il en a pris un autre pendant la carte (Tutorial.lua). Champ hors de
	-- Z.defaults : jamais partagé, jamais copié dans un profil.
	if db.lockBeforeTutorial then
		if db.lockMode == "FREE" then db.lockMode = db.lockBeforeTutorial end
		db.lockBeforeTutorial = nil
	end
	-- 1.27.0 : les icônes ont une nouvelle place en Barre, Carré et Bandeau (Z.shapes, Themes.lua). Un ancien
	-- décalage les pousserait au mauvais endroit : il repart de zéro, une seule fois, pour ces trois formes
	-- (à la première connexion avec la 1.27.0 ou plus récente).
	if last and last < 12700 and now >= 12700
		and type(db.placement) == "table" then
		local reset = { BAR = { "hots", "debuffs" }, SQUARE = { "hots", "debuffs" }, BANNER = { "hots", "debuffs", "text" } }
		for shape, keys in pairs(reset) do
			local saved = db.placement[shape]
			if type(saved) == "table" then
				for _, key in ipairs(keys) do saved[key] = nil end
				if not next(saved) then db.placement[shape] = nil end
			end
		end
	end
	-- 1.29.1 : la règle des 5 secondes devient éteinte (demande de l'auteur). La 1.29.0 l'avait allumée pour tous
	-- sans que le joueur la choisisse : elle est éteinte, une seule fois. Écrit « false » et non la valeur d'installation,
	-- allumée depuis la refonte des options : un joueur venu de la 1.29.0 la retrouve éteinte, comme voulu alors.
	if last and last == 12900 and now >= 12901 then
		db.fiveSecondRule = false
	end
	-- 1.33.7 : un buff est proposé 2 minutes avant sa fin (demande de l'auteur). Le départ était 0 de la 1.33.0 à la
	-- 1.33.6 : un joueur resté sur 0 passe au départ, une seule fois ; un autre choix est gardé (en secondes plus bas).
	if last and last < 13307 and now >= 13307
		and db.buffRefresh == 0 then
		db.buffRefresh = 2
	end
	-- 1.46.3 : le seuil « Proposer à nouveau sous » passe des minutes aux secondes (C20 : 75 s demandées par un
	-- joueur, impossible en minutes). Resté sur l'ancien départ (2 minutes) : le nouveau départ, 75 s ; un autre choix
	-- est converti. Une seule fois, l'ancienne clé disparaît.
	if type(db.buffRefresh) == "number" then
		if db.buffRefresh ~= 2 then db.buffRenew = math.min(math.max(math.floor(db.buffRefresh) * 60, 0), 900) end
	end
	db.buffRefresh = nil
	-- 1.46.5 : « Cadre séparé pour les familiers » devient « Familiers » à trois choix (C26). Coché : en groupe et en
	-- raid, comme avant ; décoché : le nouveau départ (en groupe). Une seule fois, l'ancienne clé disparaît
	-- (les profils enregistrés aussi)
	local function Pets(saved)
		if type(saved) ~= "table" then return end
		if saved.showPets == true then saved.pets = "RAID" end
		saved.showPets = nil
	end
	Pets(db)
	for _, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do Pets(profile) end
	-- 1.44.0 : « Partager mes recharges » devient éteint au départ (demande de l'auteur : au joueur de choisir).
	-- Les 1.42.1 à 1.43.1 l'allumaient pour tous : il repart du nouveau défaut, une seule fois.
	if last and last >= 14201 and last < 14400
		and now >= 14400 then
		db.cooldownShare = nil
	end
	-- 1.46.2 : Cibler (Alt + clic gauche) et Menu du joueur (Alt + clic droit) rejoignent la liste des clics (C18 :
	-- les clics de départ prennent le clic gauche et le clic droit, et rien ne disait comment cibler). Ajoutés une
	-- seule fois à chaque jeu de clics, à la connexion (Z:AddPendingClickActions, Clicks.lua).
	if last and last < 14602 and now >= 14602 then Z.clickActionsPending = true end
	-- 1.49.0 : nouvelles places d'origine des éléments de la case (C34). Les éléments déplacés ou agrandis gardent
	-- leur place à l'écran, une seule fois, à la connexion (Z.MigratePlacement, Placement.lua : il faut les cases).
	if last and last < 14900 and now >= 14900 then Z.placementPending = true end
	-- Refonte des icônes (point F, décision de l'auteur du 07/12/2026) : le marqueur de raid passe au centre de la
	-- case ; son ancien décalage partait du haut. Effacé une seule fois (markerCentered, sans numéro de version), pour
	-- chaque personnage, chaque forme, chaque profil et la sauvegarde d'import ; sa taille reste.
	if last and not db.markerCentered then
		Z.CenterMarker(db.placement)
		for _, placement in pairs(type(db.placements) == "table" and db.placements or {}) do Z.CenterMarker(placement) end
		for _, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do
			if type(profile) == "table" then Z.CenterMarker(profile.places) end
		end
		if type(db.importBackup) == "table" then Z.CenterMarker(db.importBackup.placement) end
	end
	db.markerCentered = true
	-- 1.50.2 : les buffs manquants (panneau et repères des cases) reviennent cochés, une seule fois (demande de
	-- l'auteur : décochés sans le vouloir, ils semblaient ne plus marcher en instance). Un choix fait ensuite est gardé.
	if last and last < 15002 and now >= 15002 then
		db.buffPanel, db.missingBuffs = nil, nil
	end
	-- 1.49.0 : les placements ne suivent plus les profils (un par personnage). Au passage, ceux d'un profil qui
	-- diffèrent des placements en cours sont gardés sous « Profil : nom », à copier dans l'éditeur ; puis la copie
	-- de chaque profil s'efface.
	for name, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do
		if type(profile) == "table" then
			local places = profile.placement
			if Z.placementPending and type(places) == "table" and next(places) and not Z.UI.Same(places, db.placement) then
				if type(db.placements) ~= "table" then db.placements = {} end
				db.placements[Z.PROFILE_PLACES .. tostring(name)] = places
				Z.placementProfiles = Z.placementProfiles or {}
				Z.placementProfiles[#Z.placementProfiles + 1] = places
			end
			profile.placement = nil
		end
	end
	-- 1.73.0 : « Montrer les nouveautés » devient un choix à trois valeurs. Décoché : Rien ; coché : le nouveau
	-- départ, une ligne dans le chat au lieu de la fenêtre (demande de l'auteur : moins envahissant)
	if db.showNews == false and db.newsMode == nil then db.newsMode = "OFF" end
	db.showNews = nil
	-- 1.44.0 : plus de profil « Arène » (WoW Forever n'a pas d'arène JcJ) : ses anciennes règles s'effacent
	if type(db.autoProfiles) == "table" then
		for _, rules in pairs(db.autoProfiles) do
			if type(rules) == "table" then
				rules.ARENA = nil
				-- C69 : WoW Forever a des raids de 20, pas de 25. Le profil choisi pour 25 passe à 20.
				if rules["20"] == nil then rules["20"] = rules["25"] end
				rules["25"] = nil
			end
		end
	end
end

-- Position par personnage. Le premier personnage connecté après la 1.7.0 garde l'ancienne position commune.
local function LoadCharacter(db)
	LyoruneCharDB = LyoruneCharDB or {}
	local char = LyoruneCharDB
	for key, value in pairs(Z.charDefaults) do
		if type(db[key]) == "table" and char[key] == nil then char[key] = db[key] end
		db[key] = nil
		if type(char[key]) ~= "table" then char[key] = CopyTable(value) end
	end
	char.optionChapter = nil -- avant la 1.26.0 : dernier chapitre des options, plus sauvé (Accueil à chaque connexion)
	char.optionFolds = nil -- réglages fins dépliés : plus de repli depuis la refonte des options, tout est visible
	Z.char = char
end

Z.PROFILE_PLACES = "Profil : " -- placements d'un profil d'avant la 1.49.0 (Migrate), gardés à côté des personnages

-- Personnage connecté : « Nom-Royaume ». Sur WoW Forever (C49, 1.55.1), le jeu rend le prénom et le nom de famille à
-- part (UnitName, second résultat ; pour soi-même, ce n'est jamais un royaume) ou joints par un espace, et le
-- royaume est vide : la clé devient « Prénom Nom », sans royaume, sinon tous les personnages au même prénom la
-- partageaient (« Bella- »). Rend aussi l'ancienne clé, « Prénom-Royaume », pour le passage. Calculée une fois à
-- la connexion (Z.charKey) : la déconnexion et la liste des personnages gardent la même.
local function Plain(value)
	if issecretvalue(value) or type(value) ~= "string" or value == "" then return nil end
	return value
end
local function ComputeCharKey()
	local first, second = UnitName("player")
	first, second = Plain(first), Plain(second)
	local old = (first or "?") .. "-" .. (GetRealmName() or "?")
	if not first then return old, old end
	if second then return first .. " " .. second, old end
	if first:find(" ", 1, true) then return first, old end
	local full = GetUnitName and Plain(GetUnitName("player", true))
	if full and full:find(" ", 1, true) and full:sub(1, #first) == first then return full, old end
	return old, old
end

function Z.CharKey()
	if Z.charKey then return Z.charKey, Z.oldCharKey end
	return ComputeCharKey()
end

-- Placements par personnage (1.49.0) : LyoruneDB.placements["Nom-Royaume"] (« Prénom Nom » sur Forever). Un
-- personnage qui n'en a pas encore reçoit une copie de ceux de son ancienne clé (C49 : « Prénom-Royaume »), sinon
-- des derniers placements utilisés (Z.db.placement, ceux du compte avant la 1.49.0). L'ancienne clé reste : chaque
-- personnage au même prénom la reprend à sa prochaine connexion. Gardés à la déconnexion, même si une annulation
-- ou une réinitialisation a remplacé la table.
local function LoadPlacements(db)
	if type(db.placements) ~= "table" then db.placements = {} end
	local key, old = ComputeCharKey()
	Z.charKey = key
	Z.oldCharKey = old
	local places = db.placements
	if type(places[key]) ~= "table" then
		places[key] = CopyTable(type(places[old]) == "table" and places[old] or db.placement)
	end
	db.placement = places[key]
end

Z:On("PLAYER_LOGOUT", function()
	if Z.db and type(Z.db.placements) == "table" then Z.db.placements[Z.CharKey()] = Z.db.placement end
end)

-- Textes des annonces proposés au joueur, dans la langue de Lyorune (il peut les réécrire)
Z.announceTexts = {
	enUS = {
		manaText = "Low mana: {mana}%! Let me drink.",
		regenText = "Mana is back ({mana}%), ready to go!",
		resText = "Resurrecting {nom}.",
	},
	deDE = {
		manaText = "Wenig Mana: {mana}%! Ich muss trinken.",
		regenText = "Mana ist zurück ({mana}%), weiter geht's!",
		resText = "Ich belebe {nom} wieder.",
	},
	esES = {
		manaText = "Poco maná: {mana}%. ¡Tengo que beber!",
		regenText = "Maná recuperado ({mana}%), ¡sigamos!",
		resText = "Resucitando a {nom}.",
	},
	ptBR = {
		manaText = "Pouco mana: {mana}%! Preciso beber.",
		regenText = "Mana recuperado ({mana}%), vamos!",
		resText = "Ressuscitando {nom}.",
	},
	koKR = {
		manaText = "마나 부족: {mana}%! 마나 좀 채울게요.",
		regenText = "마나 회복 완료 ({mana}%), 출발하죠!",
		resText = "부활 시전 중: {nom}",
	},
	zhCN = {
		manaText = "法力值不足：{mana}%！我需要喝水。",
		regenText = "法力值已恢复（{mana}%），出发！",
		resText = "正在复活：{nom}",
	},
	zhTW = {
		manaText = "法力不足：{mana}%！我需要喝水。",
		regenText = "法力已恢復（{mana}%），出發！",
		resText = "正在復活：{nom}",
	},
}

Z.announceTexts.frFR = { manaText = Z.defaults.manaText, regenText = Z.defaults.regenText, resText = Z.defaults.resText }

-- Un texte proposé par Lyorune dans une autre langue que la sienne
local function OtherLanguage(key, text)
	for code, texts in pairs(Z.announceTexts) do
		if texts[key] == text and Z.defaults[key] ~= text then return true end
	end
	return false
end

-- Les annonces jamais réécrites suivent la langue de Lyorune (elles ne sont dans aucun profil : Z.notInProfile)
local function TranslateAnnounces(db)
	for key, text in pairs(Z.announceTexts[ChosenLanguage(db).code]) do
		Z.defaults[key] = text
		if OtherLanguage(key, db[key]) then db[key] = text end
	end
end

-- Texte tapé par le joueur : s'il reprend mot pour mot celui d'une autre langue, une espace à la fin le marque comme
-- sien, et il n'est plus traduit
function Z.TypedAnnounce(key, text)
	return OtherLanguage(key, text) and text .. " " or text
end

-- Où écrire à l'auteur : une seule liste, pour la fenêtre d'aide, le rapport de bug et les options. Un addon
-- ne peut pas ouvrir de page : le joueur copie l'adresse.
Z.links = {
	discord = "discord.gg/uRaEPTGePu",
	curseforge = "curseforge.com/wow/addons/lyorune-healing",
	github = "github.com/BellaHealFr/Lyorune/issues",
}

-- Nouveautés pas encore lues : une version sortie depuis la dernière lecture de la fenêtre, sauf réglage sur Rien
-- (point d'or du bouton de la mini-carte, Minimap.lua). Le décompte exact est dans les options (Z:NewsUnread).
function Z:NewsPending()
	local db = Z.db
	return db and db.newsMode ~= "OFF" and db.newsSeen ~= nil
		and Z.VersionNumber(db.newsSeen) < Z.VersionNumber(Z.version) or false
end

-- Après une mise à jour (réglage « Ligne dans le chat ») : une ligne, avec un lien cliquable vers les nouveautés.
-- Lien « addon » du jeu : un clic lance seulement l'événement SetItemRef, sans infobulle.
-- La commande reste écrite, pour qui ne clique pas.
local NEWS_LINK = "addon:Lyorune:news"
function Z:NewsLine()
	local L = Z.L
	Z:Print(L["version %s installée."]:format(Z.version) .. " |cff71d5ff|H" .. NEWS_LINK .. "|h["
		.. L["Voir les nouveautés"] .. "]|h|r |cff999999(/lyorune " .. (Z.speaks == "frFR" and "nouveautes" or "news") .. ")|r")
end
if EventRegistry and EventRegistry.RegisterCallback then
	EventRegistry:RegisterCallback("SetItemRef", function(_, link)
		-- (un lien venu d'ailleurs peut être secret en combat : jamais comparé)
		if Z.IsSecret(link) or link ~= NEWS_LINK or not Z.header then return end
		Z:ShowNews()
	end, Z)
end

Z:On("ADDON_LOADED", function(name)
	if name ~= ADDON then return end
	LyoruneDB = LyoruneDB or {}
	TranslateAnnounces(LyoruneDB) -- (textes d'origine compris : nouveau joueur, « Tout réinitialiser »)
	Migrate(LyoruneDB)
	FillDefaults(LyoruneDB)
	LoadCharacter(LyoruneDB)
	LoadPlacements(LyoruneDB)
	Z.db = LyoruneDB
	Z.LoadCharProfile(LyoruneDB, Z.char) -- profil en cours propre au personnage (C64, Share.lua)
	Z:SetLanguage()
	Z.FreeTranslations()
	Z.UI.ApplySkin()
end)

Z:On("PLAYER_LOGIN", function()
	if not Z:CheckGame() then return end -- journal d'erreurs + contrôle de compatibilité (Log.lua)
	Z.TranslateSpellNames() -- jeu passé dans une autre langue : mes raccourcis suivent (SpellNames.lua)
	Z:BuildData()
	Z:CreateFrames()
	if Z.placementPending then -- 1.49.0 : les éléments déplacés restent à leur place (il faut la taille des cases)
		Z.placementPending = nil
		Z.MigratePlacement()
		for _, places in ipairs(Z.placementProfiles or {}) do Z.MigratePlacement(places) end
		Z.placementProfiles = nil
		Z:Refresh()
	end
	Z:MigrateMacros(false) -- macros écrites sur un clic avant la 1.6.0 : rangées dans la bibliothèque
	Z:AddPendingClickActions()
	Z:ApplyClicks()
	Z:StartBarMacros()
	Z:RefreshAlerts()
	Z:StartComm()

	if not Z.db.tutorialDone then -- premier lancement : l'assistant (trois questions), puis la visite guidée
		C_Timer.After(3, function()
			if Z.db.wizardDone then Z:StartTutorial() else Z:StartWizard() end
		end)
	elseif Z.db.lastVersion ~= Z.version and Z.db.newsMode ~= "OFF" then -- la fenêtre, ou une ligne dans le chat
		C_Timer.After(4, function() if Z.db.newsMode == "WINDOW" then Z:ShowNews() else Z:NewsLine() end end)
	end
	if Z.db.newsSeen == nil then Z.db.newsSeen = Z.db.lastVersion or Z.version end -- avant la 1.47.0 : la dernière version lancée
	Z.db.lastVersion = Z.version

	-- Cohabitation : Lyorune ne modifie ni ne masque les cadres des autres addons. On prévient une seule fois,
	-- sans jamais nommer un autre addon de soin (Z.HealFrameAddon)
	local healing, elv = false, C_AddOns.IsAddOnLoaded("ElvUI")
	for _, name in ipairs(Z.healFrameAddons) do
		if C_AddOns.IsAddOnLoaded(name) then healing = true break end
	end
	if (healing or elv) and not Z.db.coexistHint then
		Z.db.coexistHint = true
		if healing and elv then
			Z:Print(Z.L["ElvUI et un autre addon de cadres de soin affichent aussi des cadres de groupe. Tous fonctionnent ensemble ; pour éviter les doublons, désactivez les cadres de groupe et de raid dans leurs options."])
		else
			Z:Print((healing and Z.L["Un autre addon de cadres de soin"] or "ElvUI") .. Z.L[" affiche aussi des cadres de groupe. Les deux fonctionnent ensemble ; pour éviter les doublons, désactivez les cadres de groupe et de raid dans ses options."])
		end
	end
end)

-- Sorts appris, changement de spécialisation ou de talents : Lyorune relit ce que le joueur sait faire
-- et repose ses clics, sans /reload (à la fin du combat si besoin). Un changement de spécialisation envoie ces
-- quatre événements d'un coup, et SPELLS_CHANGED plusieurs fois : un seul passage, à l'image suivante.
local spellsQueued = false
local shownSpec -- la spécialisation des cases à l'écran
-- Mes buffs uniques suivis ici (JcE ou JcJ) : en Barre et en Bandeau, chacun a sa place sur la case (Themes.lua)
local shownUniques = ""
local shownRescue -- nombre de sorts d'urgence connus (Rescue.lua) : la page des options suit, sauvetage allumé ou non
local function FollowedUniques()
	local ids = {}
	for _, check in ipairs(Z.uniqueChecks or {}) do
		if Z.BuffWatched(check) then ids[#ids + 1] = check.id end
	end
	return table.concat(ids, ",")
end
local function ReadSpells()
	spellsQueued = false
	if Z.ReadTalents then Z.ReadTalents(true) end -- ma spécialisation d'abord : jamais un buff de l'ancienne (Roles.lua)
	Z:BuildData()
	local spec, uniques = Z.MySpec(), FollowedUniques()
	local rescue = Z.RescueChoices and #Z.RescueChoices(true) or 0
	if spec ~= shownSpec or uniques ~= shownUniques then -- « Mes buffs » dépend d'eux : repères des cases et options ouvertes suivent
		shownSpec, shownUniques = spec, uniques
		Z:Refresh()
		if Z.RefreshOptionPages then Z.RefreshOptionPages() end
	elseif shownRescue and rescue ~= shownRescue then -- un sort d'urgence appris : sa vignette s'éclaire, la note « aucun sort » s'en va
		if Z.RefreshOptionPages then Z.RefreshOptionPages() end
	end
	shownRescue = rescue
	if Z.RecheckAllBuffs then Z.RecheckAllBuffs() end -- un buff appris, ou connu après les cases (C71) : proposé aussitôt
	Z:ApplyClicks()
	Z:QueueNewSpells()
end
local function RunSpells() Z:Try("sorts changés", ReadSpells) end
local function SpellsChanged()
	if not Z.header or spellsQueued then return end
	spellsQueued = true
	C_Timer.After(0, RunSpells)
end
Z.QueueSpells = SpellsChanged -- ma spécialisation a changé (Roles.lua) : le même passage
for _, event in ipairs({ "SPELLS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_TALENT_UPDATE" }) do
	Z:On(event, SpellsChanged)
end

-- Entrée ou sortie d'un champ de bataille : un buff unique coché pour le JcJ seulement prend ou rend sa place
local function PlaceChanged()
	if not Z.header then return end
	local uniques = FollowedUniques()
	if uniques == shownUniques then return end
	shownUniques = uniques
	Z:Refresh()
end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
	Z:On(event, function() Z:Try("buffs uniques suivis", PlaceChanged) end)
end

-- Remet tous les réglages d'origine (sauf la position, le journal d'erreurs et le tutoriel)
function Z:ResetAll()
	for key, value in pairs(Z.defaults) do
		if not Z.private[key] then
			Z.db[key] = type(value) == "table" and CopyTable(value) or value
		end
	end
	Z.displayUndo = nil -- (préréglages, Share.lua)
	Z:BuildData() -- repropose les clics de la classe
	Z:Refresh()
	Z:ApplyClicks()
	Z:RefreshAlerts()
end

----------------------------------------------------------------------------------------------------
-- Commandes
----------------------------------------------------------------------------------------------------
SLASH_LYORUNE1, SLASH_LYORUNE2 = "/lyorune", "/lyo"
SlashCmdList.LYORUNE = function(msg)
	byCommand = true -- (C89 : ce que la commande reporte en combat est annoncé)
	Z:Try("commande /lyorune", Z.Command, msg)
	byCommand = false
end

function Z.Command(msg)
	msg = Z.Trim(msg or "")
	-- « épingler » est comparé tel quel : lower() ne sait pas mettre en minuscules une lettre accentuée
	local pinWord, pinName = msg:match("^([^ \t\r\n]+)[ \t\r\n]*(.-)$")
	local pin = pinWord == "épingler" or pinWord == "Épingler" or pinWord and (pinWord:lower() == "epingler" or pinWord:lower() == "pin")
	local raw = msg -- (texte tapé, avant lower(), pour les mots accentués)
	msg = msg:lower()
	if msg == "erreurs" or msg == "erreur" or msg == "log" then return Z:ShowLog() end
	if msg == "diag" then return Z:Diagnose() end
	if msg == "bug" then return Z:ShowBug() end
	if msg == "souci" or msg == "support" then return Z:ShowHelp() end -- aide et signalement (Bug.lua)
	if msg == "position" then return Z:DiagnosePosition() end
	if msg == "auras" then return Z.DiagnoseAuras() end
	if msg == "soins" or msg == "heals" then return Z:DiagnoseHeals() end
	if not Z.header then return end -- Lyorune n'a pas pu démarrer : seuls le journal et le diagnostic répondent
	if msg == "tuto" or msg == "tutoriel" or msg == "aide" then
		Z:StartTutorial()
	elseif msg == "assistant" or msg == "wizard" then
		Z:StartWizard()
	elseif msg == "verrou" or msg == "lock" then
		Z.db.lockMode = Z.db.lockMode == "LOCKED" and "FREE" or "LOCKED"
		Z:Refresh()
		if Z.RefreshOptionPages then Z.RefreshOptionPages() end -- options ouvertes : « Déplacement des cadres » suit
		Z:Print(Z.db.lockMode == "LOCKED" and Z.L["position verrouillée."] or Z.L["position déverrouillée : faites glisser une étiquette « Groupe »."])
	elseif msg == "reset" then
		-- les positions seulement (pos, tankPos...) : les canaux rejoints et le porteur des buffs restent
		for key, value in pairs(Z.charDefaults) do
			if key == "pos" or key:find("Pos$") then Z.char[key] = CopyTable(value) end
		end
		Z:Refresh()
		Z:Print(Z.L["position réinitialisée."])
	elseif pin then
		Z:PinCommand(pinName) -- le nom garde ses majuscules
	elseif pinWord and (pinWord:lower() == "pourmoi" or pinWord:lower() == "mine") then
		Z:AssignCommand(pinName) -- répartition entre soigneurs : ajoute ou retire un de mes joueurs
	elseif msg == "repartir" or msg == "répartir" or msg == "assign" then
		Z:OpenAssign()
	elseif msg == "repartir buffs" or msg == "répartir buffs" or msg == "assign buffs" then
		Z:OpenBuffAssign()
	elseif msg == "porteur" or msg:match("^porteur ") or msg == "bearer" or msg:match("^bearer ") then
		Z:BuffTargetCommand(pinName) -- le nom garde ses majuscules
	elseif msg == "sorts" or msg == "spells" then
		Z:SpellsCommand()
	elseif msg == "buffs" then
		Z:BuffsCommand()
	elseif msg == "role" or msg == "rôle" then
		Z:RoleCommand()
	elseif msg == "talents essai" or msg:find("^talents essai ") then
		Z:TalentTest(Z.Trim(msg:sub(14))) -- PROVISOIRE (TalentsEssai.lua)
	elseif msg == "talents" or msg == "talent" then
		Z:OpenTalents()
	elseif msg == "groupe" or msg == "group" then
		Z:PrintSyncMembers()
	elseif msg == "annuler" or msg == "undo" then
		local ok, message = Z:UndoImport()
		if ok and Z.RefreshOptionPages then Z.RefreshOptionPages() end -- options ouvertes : les réglages suivent
		Z:Print(message)
	elseif msg == "test" or msg:find("^test ") then
		-- /lyorune test [video] [5|10|20|40] : la taille du faux groupe, et « video » sans bandeau, pour filmer
		local rest = raw:sub(6)
		local video = rest:find("^%s*[Vv]id") ~= nil
		local wanted = tonumber(rest:match("(%d+)%s*$"))
		if wanted == 25 then wanted = 20 end -- l'ancienne taille (C69), pour les macros déjà faites
		local known
		for _, size in ipairs(Z.groupSizes) do known = known or size == wanted end
		if not known then wanted = nil end
		Z:TogglePreview(wanted, video or nil)
	elseif msg == "cadres" or msg == "frames" then
		Z:ToggleFramesShown()
	elseif msg == "mesure" or msg == "perf" or msg == "measure" then
		Z:ShowMeasure()
	elseif msg == "nouveautes" or msg == "nouveautés" or msg == "news" then
		Z:ShowNews()
	else
		Z:ToggleOptions()
	end
end

function Lyorune_OnAddonCompartmentClick()
	if Z.header then Z:ToggleOptions() end
end
