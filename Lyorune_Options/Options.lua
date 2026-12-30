-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Options.lua : la fenêtre /lyorune.
-- Une barre latérale de quatorze chapitres en cinq familles, le plus utile d'abord, chaque réglage à un seul endroit
-- (rangement des options, 1.56.0 ; familles, refonte des options) :
--   Commencer   Accueil              de quoi bien commencer
--   Soigner     Sorts et raccourcis  souris, touches au survol, rangs, macros (ancien nom : Clics)
--               Mes soins            mes soins sur la durée, les coins de la case, incantation, recharges
--               Vie et portée        soins en route, boucliers, vie basse, portée
--               Affaiblissements     dissipation, icônes, importants, auras privées, listes
--   Voir        Disposition          quels cadres, comment les cases sont rangées, où
--               Apparence            taille, forme, couleurs, texte des cases, barre de mana
--               Joueurs              rôle, icône au centre, menace, mana des soigneurs, survol, ma cible
--   Groupe      Buffs et répartition buffs sur les cases et à poser, mes joueurs, répartition du chef
--               Alertes              annonces dans le chat, signaux de ma mana
--               Champ de bataille    porteur du drapeau, un profil par taille
--   Partager    Profils et partage   profils, partage, synchronisation
--               Général et aide      langue, cette fenêtre, l'aide (ancien nom : Fenêtre et aide)
--               Les amis de Lyorune  chiffres, canal, carnet, merci
-- Chaque chapitre est une page décrite par une liste (Chapters) : ajouter un réglage = ajouter une ligne. Chaque
-- partie du chapitre a son onglet ; la partie ouverte défile, tous ses réglages visibles (les plus rares à la fin).
-- La page se lit sur une plaque calme, enchâssée dans l'habillage du thème.
-- En-tête : Nouveautés (nombre de versions non lues), recherche (Ctrl F) d'un réglage par son nom ou son
-- explication, ou d'un chapitre par son nom (anciens noms compris), et lien du profil actif.
-- Au bas de la fenêtre, de chaque côté de l'inscription runique : « Enregistrer mes réglages » et « Annuler mes
-- changements » (retour à l'ouverture de la fenêtre).

local Z = Lyorune -- la table de Lyorune (Core.lua), partagée avec ce dossier
local UI = Z.UI
local L = Z.L

local WIDTH, HEIGHT = 1080, 708
local SIDE = 212            -- largeur de la barre latérale
local HEAD = 58             -- en-tête : logo, titre, recherche
local SEARCH_RIGHT = 226     -- recherche de l'en-tête, à cette distance du bord droit
local FOOT = 34             -- bas de la fenêtre : inscription runique, Enregistrer et Annuler
local ROW = 520             -- largeur d'une ligne de réglage
-- Ligne de réglage (maquette, sous-lot 10b) : la rune d'or d'un réglage changé dans la marge de gauche, puis la case,
-- puis le nom ; les noms des nombres et des choix s'alignent sur ceux des cases. Un sous-réglage (réglage qui
-- dépend de celui du dessus) s'aligne sur lui, sans décalage ni fil (maquette v4), et pâlit quand il est sans effet.
local LINE = {
	INDENT = 14,            -- marge de la rune d'or, devant la case ou le nom
	NAME_X = 14 + 24,       -- début du nom d'une ligne (après la case d'une case à cocher)
	HALF = (ROW - 18) / 2,  -- largeur d'une case simple dans sa colonne (18 pixels entre les deux colonnes)
}
local WITNESS = 290         -- largeur de la colonne de la case témoin, à droite
local PAGE_W = WIDTH - SIDE - 28 - WITNESS - 8 -- largeur de la page d'un chapitre (en-tête et réglages)
local TAB_H = 26            -- hauteur d'une rangée d'onglets de partie
local window, picker, witness
local chapters
local searchIndex = {}      -- { text, more, chapter, widget, label, key } : nom, explications, chapitre, élément
-- Aide du bouton « Placer les éléments de la case... », dans Apparence et sous la case témoin
local PLACE_HINT = "Nom, texte de vie, icônes : décalez chaque élément au pixel près sur une case d'exemple agrandie."
local AfterChange           -- après un changement : chiffres de la barre latérale, réglages dépendants, « Rétablir cette page » (plus bas)
local UpdateFoot            -- après un changement : « Annuler mes changements » paraît ou disparaît (plus bas)
local DIMMED = 0.42         -- transparence d'un réglage sans effet (son réglage parent est coupé)
local ILL = {}              -- bandes d'illustration des chapitres (plus bas) ; Alertes s'en sert dès ses textes d'annonce

----------------------------------------------------------------------------------------------------
-- Lecture et écriture d'un réglage. Après chaque changement, les cadres sont rafraîchis.
----------------------------------------------------------------------------------------------------
local CLICK_OPTIONS = { castOnDown = true, autoRes = true, externalClicks = true, actionBarMacros = true, clicksPerSpec = true,
	clickConflictAlert = true, rankChoice = true, rankAdapt = true, enemyGuard = true, keyEnemy = true, charmMode = true }

-- Après un ou plusieurs réglages changés (keys : leurs clés) : cadres, alertes, clics, chiffres de la barre latérale
local function Applied(keys)
	Z:Refresh()
	Z:RefreshAlerts()
	local clicks, battle, home = false, false, false
	for _, key in ipairs(keys) do
		clicks = clicks or CLICK_OPTIONS[key] == true
		battle = battle or key == "bgSizes" or key == "zoneProfile" or key == "autoProfile"
		home = home or key == "sizePreview"
	end
	if clicks then Z:ApplyClicks() end
	-- liste des clics à l'écran (ApplyClicks s'en charge, sauf en combat où il attend)
	if Z.RefreshClicks and (not clicks or InCombatLockdown()) then Z.RefreshClicks() end
	if battle then Z:CheckAutoProfile() end -- profils automatiques, un profil par taille de champ de bataille, profil dès l'entrée : relu tout de suite
	-- (réglage posé sur l'Accueil : « Vos réglages changés », sur la même page, le suit ; RefreshOptionPages finit par AfterChange)
	if home then Z.RefreshOptionPages() elseif AfterChange then AfterChange() end
	if witness then witness.Spark() end -- éclat de soin sur la case témoin (effets magiques)
end

local function Option(key)
	return function() return Z.db[key] end, function(value)
		Z.db[key] = value
		Applied({ key })
	end
end

local Plain = Z.SearchText -- minuscules, sans accents (Core.lua)

-- Un réglage retrouvable par la recherche. page : la page du chapitre ;
-- more : ses explications (phrase visible et infobulle), cherchées aussi.
-- item : la ligne du réglage dans Chapters (sa clé, et ses choix pour dire sa valeur dans les résultats).
local function Register(page, label, widget, more, item)
	local entry = { text = Plain(label), more = Plain(more), chapter = page.tabIndex, widget = widget,
		label = label, item = item, key = item and item[2] }
	searchIndex[#searchIndex + 1] = entry
	return entry
end

-- Aides des éléments dessinés à part, lues par la page et par la recherche (LINE.FIND) : une ou plusieurs phrases
LINE.HELP = {
	GROUPS = { "Les groupes dont vous vous occupez. Ils ne comptent qu'en raid ; en groupe de cinq, seuls les joueurs choisis. Utile même si vous êtes seul à avoir Lyorune." },
	WATCH = { "Les buffs de votre classe à surveiller : une liste pour les donjons, raids et le monde (JcE), une autre pour les champs de bataille (JcJ).",
		"Les cases valent pour votre spécialisation du moment : chacune garde les siennes, et Lyorune suit dès que vous en changez.",
		"La version simple et la version de groupe se cochent séparément.",
		"En champ de bataille, le jeu cache les buffs : Lyorune retient ceux que vous lancez (/lyorune buffs).",
		"Un buff à poser sur une seule personne se règle juste en dessous : le tank, vous, ou un joueur choisi (son nom, ou votre cible)." },
	BUFF_GROUPS = { "En raid, les buffs manquants ne sont proposés que pour ces groupes, sauf ceux dont la version de groupe touche tout le raid (Prière de robustesse, Don du fauve...). Tous au départ. Vos propres buffs restent toujours proposés." },
	BLESSING = { "Paladin : la bénédiction à poser à chaque type de joueur (tanks, soigneurs, puis chaque classe).",
		"Au départ, un paladin Vindicte dont la spécialisation est connue reçoit d'abord Puissance ; votre choix dans la grille passe avant.",
		"Une bénédiction déjà posée par un autre paladin n'est jamais reprise : la suivante est proposée." },
	ALERT = { "Le texte de l'annonce, 120 lettres au plus. {mana} devient votre pourcentage de mana, {nom} le joueur relevé. Tester l'envoie tout de suite." },
	RULER = { "Sur WoW Forever, le jeu cache votre mana. Lyorune prend un de vos sorts qui coûte à peu près le seuil : quand il manque de mana, votre mana est sous le seuil. Le sort change avec le seuil et votre classe." },
	LATEST = { "Les nouveautés de la dernière version ; « Me montrer » mène au réglage." },
	PRESETS = { "Un rendu en un clic : opacité des cadres et opacité hors de portée, à ajuster ensuite avec les réglages ci-dessus." },
	DISCORD = { "Le lien à copier (Ctrl+C) : un addon ne peut pas ouvrir de page." },
	NOTEBOOK = { "Demande un second clic pour confirmer." },
	AUTHOR = { "Le mot de BellaDroode, qui a créé Lyorune." },
	BEARER = { "Qui reçoit ce buff : le tank du groupe, vous, ou un joueur nommé (tapez son nom, ou Ma cible). Le joueur nommé absent, mort ou déconnecté : le tank le reçoit ; sans tank, vous." },
	PERF = { "Fait tourner Lyorune sur un faux groupe de 5, 20 et 40 joueurs, et compare sa mémoire et son temps aux autres addons de soin chargés. Hors combat. Aussi : /lyorune mesure." },
}
function LINE.Help(name)
	local parts = {}
	for i, text in ipairs(LINE.HELP[name]) do parts[i] = L[text] end
	return table.concat(parts, " ")
end

local function Heading(parent, text)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(ROW, 24)
	local label = UI.Heading(f, 13)
	label:SetPoint("BOTTOMLEFT", 0, 6)
	label:SetText(L[text])
	f.label = label -- le nom de la partie (et de son interrupteur, dans le titre)
	local divider = UI.Divider(f) -- trait fin coupé par une rune
	divider:SetPoint("BOTTOMLEFT", 0, -4)
	divider:SetPoint("BOTTOMRIGHT", 0, -4)
	return f
end

-- Le titre d'une partie s'éclaire quand on y arrive (onglet, recherche, « Me montrer ») : un fond d'accent qui
-- s'éteint en 0,9 s (0,3 s en animations réduites). Construit au premier éclairage ; caché par Hide, jamais par
-- l'opacité (un changement de thème le repeint, règle C1) ; au plus 3 éclairs par seconde (UI.Flash).
local function LightTitle(title)
	if not title or not UI.Flash() then return end
	if not title.light then
		title.glow = UI.Paint(UI.Tex(title, "BACKGROUND"), "accent", 0.2)
		title.glow:SetPoint("TOPLEFT", -8, 0)
		title.glow:SetPoint("BOTTOMRIGHT", 8, 0)
		title.light = title.glow:CreateAnimationGroup()
		title.lightFade = UI.AlphaAnim(title.light, 1, 0, 0.9)
		title.light:SetScript("OnFinished", function() title.glow:Hide() end)
		title.light:SetScript("OnStop", function() title.glow:Hide() end) -- page quittée pendant l'éclat
	end
	title.lightFade:SetDuration(UI.Calm() and 0.3 or 0.9)
	title.light:Stop()
	title.glow:Show()
	title.light:Play()
end

-- Interrupteur principal d'une partie, dans son titre (maquette v4) : le réglage lui-même, sa case à droite du
-- titre ; un clic sur le titre l'allume ou le coupe. Le titre est son nom court ; son nom long reste celui de la
-- recherche et de « À quoi ça sert », qui reprend sa phrase (elle n'est plus écrite sous le titre).
local function TitleSwitch(title, switch)
	switch:SetParent(title)
	switch:ClearAllPoints()
	switch:SetPoint("TOPLEFT")
	switch:SetPoint("BOTTOMRIGHT")
	switch.label:SetText("")
	title.switch = switch
	title.Update = function() switch:Update() end -- RefreshPage : le titre suit un profil chargé
end

local function Note(parent, text, x, y, width)
	local note = UI.Text(parent, 11)
	note:SetPoint("TOPLEFT", x, y)
	note:SetWidth(width or ROW)
	note:SetJustifyH("LEFT")
	note:SetSpacing(3)
	UI.Paint(note, "dim")
	note:SetText(L[text])
	return note
end

-- Texte d'attente gris dans un champ de saisie vide
local function Placeholder(edit, text)
	edit.placeholder = UI.Label(edit, 11, nil, "dim")
	edit.placeholder:SetPoint("LEFT", 6, 0)
	edit.placeholder:SetText(L[text])
	edit:HookScript("OnTextChanged", function(self) self.placeholder:SetShown(self:GetText() == "") end)
	return edit.placeholder
end

-- « À quoi ça sert » (refonte des options, lot 4) : survoler une ligne de réglage, son nom comme sa commande,
-- écrit son aide dans la colonne de la case témoin (BuildWitness), à la place de la bulle. La ligne et chacun de
-- ses éléments (flèches, rail, choix, rune d'or) préviennent la colonne ; la bulle que la colonne ouvre faute de
-- place se ferme en quittant l'élément.
local function LeaveHelp(self)
	if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end

local function Explain(widget, label, text, item)
	widget.help = text and L[text] or nil
	local function Enter(self)
		if witness then witness.Explain(self, label, widget.help, item) end
	end
	-- Seulement les éléments qui prennent déjà la souris (boutons, rail, rune d'or) : en jeu, accrocher OnEnter à un
	-- cadre lui donne la souris (vu en jeu, 05/12/2026) ; une bordure ou une bande de choix avalait alors les clics
	-- des boutons qu'elle couvre. Leur survol passe à la ligne, qui prévient la colonne.
	local function Hook(frame)
		if frame:IsMouseEnabled() then
			frame:HookScript("OnEnter", Enter)
			frame:HookScript("OnLeave", LeaveHelp)
		end
		for _, child in ipairs({ frame:GetChildren() }) do Hook(child) end
	end
	widget:EnableMouse(true) -- la ligne entière, nom compris
	Hook(widget)
end

----------------------------------------------------------------------------------------------------
-- Construction d'une ligne de réglage à partir de sa description
--   { "head", "Titre" }                       titre (pages dessinées à part ; ailleurs, le titre de la partie)
--   { "check", cle, "Libellé", "aide" }       interrupteur
--   { "seg", cle, "Libellé", nil, "aide" }    choix côte à côte, 2 à 4 possibilités (liste dans Z.choices)
--   { "step", cle, "Libellé", "aide" }        nombre (limites dans Z.limits)
--   { "cycle", cle, "Libellé", choix, "aide" } choix (liste dans Z.choices, ou fournie)
--   { "button", "Libellé", fonction, "aide" } bouton
--   { "buttons", { bouton, bouton... } }      boutons côte à côte (même description que « button »)
--   { "note", "Texte", hauteur }              explication
--   { "custom", fonction }                    élément dessiné à part : fonction(page, largeur) renvoie le cadre ;
--                                             son Update() le remet à jour à l'ouverture du chapitre, Fit(cadre, h)
--                                             change sa hauteur et range de nouveau la page
-- Champs nommés, tous facultatifs :
--   desc = "Phrase"     ce que le nom ne dit pas : écrite dans « À quoi ça sert », avant l'aide (jamais sous la ligne)
--   fine = true         réglage plus rare : placé à la fin de sa partie, après les réglages courants
--   dep = { cle, v }    réglage qui n'a d'effet que si le réglage cle vaut v ("!v" : tout sauf v) : grisé sinon ;
--                       plusieurs conditions à la fois : dep = { { cle, v }, { cle2, v2 } }
--   only = { cle, v }   réglage propre à un choix (Ordre des rôles, rangement « Par rôle ») : montré seulement pour
--                       lui, caché sinon (la page se range de nouveau) ; la recherche le trouve quand même et mène
--                       alors au réglage cle, où l'on fait ce choix
--   menu = true         « cycle » en liste déroulante (menu du jeu), pour une longue liste de choix
--   pick = true         « seg » en vignettes (UI.Picks), pour un choix qui se voit ; pick = { height = n,
--                       draw = function(vignette, valeur) } : le dessin que le chapitre pose dans chaque vignette ;
--                       look = true : redessiné à chaque réglage changé (vignettes à vraies cases d'Apparence)
--   half = true         vignettes en demi-largeur, à côté de leur voisine (deux colonnes, comme les cases simples)
--   idle = fonction     vraie quand le réglage est sans effet pour ma classe (grisé comme un dep, 10j1)
-- Chaque ligne de réglage reçoit sa rune d'or (réglage changé) devant son nom, dans la marge de gauche.
----------------------------------------------------------------------------------------------------
local SETTING_KINDS = { check = true, seg = true, step = true, cycle = true } -- lignes qui portent un réglage

local function TranslatedChoices(list)
	local choices = {}
	for _, choice in ipairs(list) do choices[#choices + 1] = { choice[1], L[choice[2]], choice[3] and L[choice[3]] } end
	return choices
end

-- Valeur d'un réglage en mots : le libellé du choix (liste propre au réglage, comme Thème et Texture, ou
-- Z.choices), « Activé », « Coupé » ou le nombre. Sert à la liste de l'Accueil et à l'infobulle des runes d'or.
local function ValueText(item, value)
	if (item[1] == "cycle" or item[1] == "seg") and type(item[4]) == "table" then
		for _, choice in ipairs(item[4]) do
			if choice[1] == value then return L[choice[2]] end
		end
		-- (item.first : la valeur d'installation veut dire « le premier », que first() nomme, ou aucun : Mon sort
		-- d'urgence ; un sort choisi sur un personnage d'une autre classe : son nom, pas son numéro)
		if item.first then
			local name = value == Z.defaults[item[2]] and (item.first() or L["Aucun sort d'urgence connu"])
				or type(value) == "number" and Z.SpellName(value)
			if name then return name end
		end
	end
	return UI.Describe(item[2], value) or ""
end


-- Un bouton de la page tient toujours son nom sur une ligne, sans le couper : il s'élargit au besoin (maquette)
local function BuildButton(page, item)
	local button = UI.Button(page, L[item[2]], item.width or 200, 24, item[3])
	UI.FitButton(button)
	button.label:SetJustifyH("CENTER")
	button.tip = item[4] and L[item[4]]
	Register(page, L[item[2]], button, item[4] and L[item[4]])
	return button
end

-- Textes d'une ligne de réglage : son aide (brute, puis traduite) et sa phrase « desc », qui passe avant l'aide, sauf
-- si l'aide la dit déjà (vu en jeu : Thème des fenêtres en double)
function LINE.Texts(item)
	local tip = item[(item[1] == "seg" or item[1] == "cycle") and 5 or 4]
	local help = type(tip) == "string" and L[tip] or ""
	local desc = item.desc and L[item.desc] or ""
	if desc ~= "" and help:find(desc, 1, true) then desc = "" end
	return tip, help, desc
end

-- master : l'interrupteur principal d'une partie, posé ensuite dans son titre (case à droite) ; ailleurs, une case
-- à cocher est devant son nom.
local function BuildItem(page, item, width, master)
	local kind, widget = item[1], nil
	width = width or ROW
	local tip, help, desc = LINE.Texts(item)
	local more = desc .. " " .. help
	-- Nom court dans la page (maquette) ; la recherche et « À quoi ça sert » gardent le nom long (item[3])
	local shown = SETTING_KINDS[kind] and L[item.short or item[3]]
	if kind == "head" then
		widget = Heading(page, item[2])
	elseif kind == "check" and master then
		widget = UI.Switch(page, shown, Option(item[2]))
	elseif kind == "check" then
		widget = UI.Check(page, shown, Option(item[2]))
		widget:SetHeight(26)
		widget.indent = LINE.INDENT
		UI.Style(widget, "check")
	elseif (kind == "seg" or kind == "cycle") and item.pick then
		local get, set = Option(item[2])
		-- (Mon sort d'urgence : get, le sort montré, « le premier » quand rien n'est choisi ; can : un sort inconnu ne se
		-- choisit pas)
		get = item.get or get
		if item.can then
			local base = set
			set = function(value)
				if not item.can(value) then return end
				-- (le premier sort, celui montré sans choix : la valeur d'installation, jamais un réglage changé)
				local first = item.first and select(2, item.first())
				base(first == value and Z.defaults[item[2]] or value)
			end
		end
		-- (une liste propre au réglage, comme Thème et Texture, en item[4] ; half : en demi-largeur, à côté de sa voisine)
		widget = UI.Picks(page, shown, TranslatedChoices(type(item[4]) == "table" and item[4] or Z.choices[item[2]]), get, set,
			type(item.pick) == "table" and item.pick or nil, LINE.INDENT, item.half and LINE.HALF or width) -- (nom et vignettes alignés sur les cases)
	elseif kind == "seg" then
		widget = UI.Segmented(page, shown, TranslatedChoices(Z.choices[item[2]]), Option(item[2]))
	elseif kind == "step" then
		local limit = Z.limits[item[2]]
		-- L'unité s'écrit dans le champ de la valeur : le nom la perd (« Seuil de vie basse (%) »), pas la recherche
		if limit.unit then shown = shown:gsub("%s*%b()$", ""):gsub("（.-）$", "") end -- (parenthèses larges du chinois comprises)
		local get, set = Option(item[2])
		-- (largeur et hauteur : le minimum suit la forme des cases)
		local key = item[2]
		local min = (key == "width" or key == "height") and function() return Z.MinLimit(key) end or limit[1]
		widget = UI.Stepper(page, shown, min, limit[2], limit[3], get, set, limit.unit and L[limit.unit])
		-- trait vert : la plus petite valeur où toutes les icônes réglées se lisent (Z.ReadableEdge, Themes.lua)
		if key == "width" or key == "height" then widget.ReadGoal = function() return Z.ReadableEdge(key) end end
	elseif kind == "cycle" then
		widget = (item.menu and UI.Dropdown or UI.Cycle)(page, shown, TranslatedChoices(item[4] or Z.choices[item[2]]), Option(item[2]))
	elseif kind == "button" then
		widget = BuildButton(page, item)
	elseif kind == "buttons" then
		widget = CreateFrame("Frame", nil, page)
		widget:SetSize(width, 24)
		widget.buttons = {}
		local each, x, y = math.floor((width - 6 * (#item[2] - 1)) / #item[2]), 0, 0
		for i, sub in ipairs(item[2]) do
			sub.width = math.min(each, 160)
			local button = BuildButton(page, sub) -- plus large que sa part si son nom le demande
			button:SetParent(widget)
			-- Trop long pour la ligne (noms anglais) : à la ligne suivante, jamais sous la colonne de droite
			if x > 0 and x + button:GetWidth() > width then x, y = 0, y - 30 end
			button:SetPoint("TOPLEFT", x, y)
			x = x + button:GetWidth() + 6
			widget.buttons[i] = button
		end
		widget:SetHeight(24 - y)
	elseif kind == "note" then
		widget = CreateFrame("Frame", nil, page)
		widget:SetSize(width, item[3] or 30)
		Note(widget, item[2], 0, 0, width)
	elseif kind == "custom" then
		widget = item[2](page, width)
	end
	if SETTING_KINDS[kind] then -- un outil de la page peut retrouver un réglage (page.settings.syncEnabled)
		Register(page, L[item[3]], widget, more, item)
		page.settings = page.settings or {}
		page.settings[item[2]] = widget
		-- Nom aligné sur ceux des cases (la case à cocher a déjà le sien) ; le titre d'une partie garde le sien
		if kind ~= "check" and widget.label and not item.pick then -- les vignettes placent le leur, en haut
			widget.label:SetPoint("LEFT", LINE.NAME_X, 0)
			widget.label:SetWordWrap(false) -- nom serré contre une bande de choix : coupé, jamais sur la ligne suivante
		end
		-- Rune d'or devant le nom quand le réglage n'est plus celui de l'installation (dans le titre : devant la case)
		if Z.defaults[item[2]] ~= nil then
			local get, set = Option(item[2])
			UI.ChangedRune(widget, item[2], get, set, master and widget.box or "MARGIN",
				function(value) return ValueText(item, value) end)
		end
		Explain(widget, L[item[3]], type(tip) == "string" and tip or item.desc, item) -- après la rune d'or, qui prévient aussi la colonne
		-- La phrase d'une ligne passe dans « À quoi ça sert », avant l'aide (ligne compacte de la maquette)
		if desc ~= "" and help ~= "" then widget.help = desc .. "\n\n" .. help end
	end
	if widget.SetWidth and kind ~= "button" then widget:SetWidth(width) end
	return widget
end

----------------------------------------------------------------------------------------------------
-- Chapitres décrits par une liste
----------------------------------------------------------------------------------------------------
local function ThemeChoices()
	local list = {}
	for _, theme in ipairs(Z.themes) do list[#list + 1] = { theme.id, theme.name } end
	return list
end

local function TextureChoices()
	local list = { { "THEME", "Celle du thème" } }
	for _, name in ipairs(UI.TextureList()) do list[#list + 1] = { name, name } end
	return list
end

-- Une bande redessinée à son tour (ILL.Later), une seule fois même demandée plusieurs fois : toutes les bandes
-- d'une page, redessinées dans l'image du clic, figeaient le jeu (Apparence, retour de l'auteur, 11/12/2026)
local function BandChanged(band)
	if band.queuedChange then return end
	band.queuedChange = true
	ILL.Later(3, function() band.queuedChange = nil band.Changed() end)
end

-- Chaque ligne affichée d'une page se remet à jour
local function RefreshPage(page)
	if page.hides then -- une partie qui paraît ou disparaît (réglages changés de l'Accueil) : seulement si l'état change
		for s, section in ipairs(page.sections) do
			if section.hide and (section.hide() or nil) ~= page.gone[s] then page.Relayout() break end
		end
	end
	for _, part in ipairs(page.parts) do
		local widget = part.widget
		if widget.signed and widget:IsShown() then BandChanged(widget) -- (bande tout entière décrite par ses réglages)
		elseif widget.Update and widget:IsShown() then widget:Update() end
	end
end

-- Les valeurs affichées suivent un changement fait par un bouton (page ouverte seulement)
local function RefreshShownPages()
	for _, chapter in ipairs(chapters or {}) do
		local page = chapter.page
		if page and page.scroll:IsShown() then RefreshPage(page) end
	end
	if AfterChange then AfterChange() end -- profil chargé, configuration reçue : chiffres de la barre latérale et grisage suivent
end
Z.RefreshOptionPages = RefreshShownPages -- numéro d'un nom de liste appris en jeu (Containers.lua)

-- Réglages changés hors de la fenêtre d'options, par une autre fenêtre (l'éditeur de placement) : même suite
-- qu'un changement fait ici, et les interrupteurs des pages ouvertes suivent. values : { clé = valeur }.
function Z.SetOptions(values)
	local keys = {}
	for key, value in pairs(values) do
		Z.db[key] = value
		keys[#keys + 1] = key
	end
	if #keys == 0 then return end
	Applied(keys)
	RefreshShownPages()
end

-- Un élément dessiné à part change de hauteur (liste qui s'allonge) : la page se range de nouveau
local function Fit(widget, height)
	if math.abs((widget:GetHeight() or 0) - height) < 0.5 then return end
	widget:SetHeight(height)
	if widget.Relayout then widget.Relayout() end
end

----------------------------------------------------------------------------------------------------
-- Forme des cases : une vignette par forme, dessinée en direct avec le thème, les angles et les couleurs
-- choisis. Un clic choisit la forme ; « Revenir » rétablit l'état d'avant ; « Voir en vrai » lance le mode test.
----------------------------------------------------------------------------------------------------
local THUMB_W, THUMB_H = 150, 62
-- Fond sombre du dessin d'une vignette (maquette .apart : #08090b, trait #2a2c31), commun aux vignettes d'Apparence
LINE.APP_BOX = { { 0.031, 0.035, 0.043 }, { 0.165, 0.173, 0.192 } }
-- Ce fond, posé en haut de parent (marges pad sur les côtés, top en haut), sur height pixels
function LINE.DarkBox(parent, pad, top, height)
	local A = LINE.APP_BOX
	local box = CreateFrame("Frame", nil, parent)
	box:SetPoint("TOPLEFT", pad, -top)
	box:SetPoint("TOPRIGHT", -pad, -top)
	box:SetHeight(height)
	box.bg = UI.Tex(box, "BACKGROUND", A[1][1], A[1][2], A[1][3], 1)
	box.bg:SetAllPoints()
	UI.Border(box, 1):SetColor(A[2][1], A[2][2], A[2][3], 1)
	return box
end
-- Dans la page (maquette .apsh, 10i) : deux colonnes sur toute la largeur, le dessin sur un fond sombre de 62 pixels,
-- le nom à gauche et la taille d'origine à droite dessous
LINE.SHAPE = { GAP = 8, PAD = 6, BOX_H = 62, TEXT_H = 14, READ_H = 13 }
LINE.SHAPE.WEIGHT = 3 -- (une case complète et ses icônes : une vignette de forme par image)
-- Bulle de chaque vignette (formes étroites, lot G) : comment la forme se range seule selon la hauteur de la case
LINE.SHAPE.LAYOUT = {
	BAR = "Se range seule selon la hauteur : le texte en haut, une ou deux rangées d'icônes dessous ; plus basse, le texte à gauche et les icônes au bout.",
	TILE = "Se range seule selon la hauteur : vos soins en haut, les affaiblissements en bas, le nom au milieu ; plus basse, comme la Barre, puis comme le Bandeau.",
	SQUARE = "Vos soins en haut, les affaiblissements en bas, le nom au milieu ; chaque rangée passe sur deux lignes quand la hauteur le permet.",
	BANNER = "Se range seul selon la hauteur : le texte à gauche, une rangée d'icônes au bout, deux rangées quand la hauteur le permet.",
}
local thumbs = {}

-- Lisibilité des icônes (maquette, fin du plan des icônes : pastilles, trait vert, phrases de « Taille des cases »).
-- Une taille dite comme le joueur la lit : en pixels de l'écran avec « Lisible sur mon écran » (Z.ShownPx).
function LINE.PxText(px)
	return (Z.db.screenPx and L["%d px à l'écran"] or L["%d px"]):format(px)
end
-- « 1 soin », « 3 soins » ; « 1 affaiblissement », « 2 affaiblissements »
function LINE.HotsText(n) return (n == 1 and L["%d soin"] or L["%d soins"]):format(n) end
function LINE.DebuffsText(n) return (n == 1 and L["%d affaiblissement"] or L["%d affaiblissements"]):format(n) end
-- Disque vert (16 pixels ou plus) ou orange (plus petit), masque rond du jeu comme les repères de l'Accueil
function LINE.ReadDot(parent)
	local dot = parent:CreateTexture(nil, "ARTWORK")
	dot:SetSize(7, 7)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(dot)
	dot:AddMaskTexture(mask)
	dot.Set = function(self, px)
		local c = px >= Z.READABLE and UI.READ_GOOD or UI.READ_LOW
		self:SetColorTexture(c[1], c[2], c[3], 1)
	end
	return dot
end
-- Combien d'icônes restent pour chaque taille de groupe (« Petite case : retirer le moins utile ») : en groupe, en
-- raid de 20 et de 40 avec la réduction en grand raid, sinon la case telle quelle. nil : rien ne part.
function LINE.KeptText()
	local db = Z.db
	if not db.smallRetreat or not Z.IconRead(db.width, db.height) then return nil end
	local sizes = (db.autoShrink and Z:Shape().shrink) and { { 5, "En groupe" }, { 20, "raid 20" }, { 40, "raid 40" } }
		or { { 5, "Cette case" } }
	local wantHots, wantDebuffs = db.showHots and db.hotStyle ~= "BARS" and Z.HotCount() or 0, db.showDebuffs and Z.DebuffSlots() or 0
	local parts, lost = {}, false
	for i, size in ipairs(sizes) do
		local px, hots, debuffs
		Z.WithRaidLayout(size[1] > 5, function() px, hots, debuffs = Z.IconRead(Z.CellSize(size[1])) end) -- (C84)
		lost = lost or hots < wantHots or debuffs < wantDebuffs
		local text = L["%s : %s et %s"]:format(L[size[2]], LINE.HotsText(hots), LINE.DebuffsText(debuffs))
		if px < Z.READABLE then text = text .. " (" .. LINE.PxText(px) .. ")" end
		parts[i] = text
	end
	if not lost then return nil end
	return table.concat(parts, L[" ; "]) .. L[", sur %d et %d réglés."]:format(wantHots, wantDebuffs)
end
-- Phrase sous la Hauteur, seulement sous le seuil des 16 pixels : rien n'est bloqué
function LINE.SmallText()
	local px = Z.IconRead(Z.db.width, Z.db.height)
	if not px or px >= Z.READABLE then return nil end
	-- (« Icônes hors de la case » n'existe qu'en Barre et Bandeau, Z.IconsOutside)
	local text = Z:Shape().auras.inline
		and L["Icônes à %s, sous les 16 px lisibles. Pour des cases plus petites : moins de soins affichés, soins en barres, icônes hors de la case ou profil prêt « Raid 40 »."]
		or L["Icônes à %s, sous les 16 px lisibles. Pour des cases plus petites : moins de soins affichés, soins en barres ou profil prêt « Raid 40 »."]
	return text:format(LINE.PxText(px))
end
-- Phrase sous la Hauteur (formes étroites, lot F) : la disposition prise par la case, et la hauteur où elle change
-- (Z.LayoutSteps, Themes.lua). Toujours là : chaque forme choisit seule son palier selon la hauteur.
function LINE.LayoutText()
	local now, height, next = Z.LayoutSteps()
	local text = L["Disposition : %s."]:format(L[now])
	if height then text = text .. " " .. L["Dès %d px de haut : %s."]:format(height, Z.MidSentence(L[next])) end
	return text
end
-- Ligne de phrase de « Taille des cases » : text() la rend, ou nil (la ligne disparaît, item.only)
local function ReadNote(text, name, help)
	return function(page, width)
		local box = CreateFrame("Frame", nil, page)
		box:SetSize(width, 20)
		box.text = UI.Label(box, 11, nil, "dim")
		box.text:SetPoint("TOPLEFT")
		box.text:SetWidth(width)
		box.text:SetJustifyH("LEFT")
		box.text:SetSpacing(3)
		box.Update = function(self)
			self.text:SetText(text() or "")
			Fit(self, math.ceil(self.text:GetStringHeight()) + 2)
		end
		box:SetScript("OnShow", box.Update)
		box:Update()
		Register(page, L[name], box, L[help])
		return box
	end
end
-- (nom et aide de chaque phrase, repris par la recherche des options, LINE.FIND)
LINE.SMALL = { "Cases trop petites pour les icônes", "Rien n'est bloqué : la taille reste celle que vous choisissez." }
LINE.KEPT = { "Icônes gardées", "Calculé sur la taille des cases ; vos réglages de Mes soins et Affaiblissements restent le maximum." }
LINE.LAYOUT = { "Disposition des cases", "Chaque forme range seule le nom, la vie et les icônes selon la hauteur des cases : la phrase dit la disposition prise et la hauteur où elle change." }
LINE.SmallNote = ReadNote(LINE.SmallText, LINE.SMALL[1], LINE.SMALL[2])
LINE.LayoutNote = ReadNote(LINE.LayoutText, LINE.LAYOUT[1], LINE.LAYOUT[2])
LINE.KeptNote = ReadNote(LINE.KeptText, LINE.KEPT[1], LINE.KEPT[2])

-- La vraie case de la forme, à sa taille d'origine (Z.WithShape, Themes.lua) : même dessin que la case témoin
-- (Z.DrawFakeCell), avec la disposition d'origine de la forme, vos placements, vos indicateurs, votre thème et
-- vos couleurs ; réduite pour tenir dans la vignette (ou dans son fond sombre)
local function DrawThumb(thumb)
	local shape, db = Z.shapes[thumb.id], Z.db
	local cell = thumb.cell
	-- (largeur du fond gardée à la construction : le cadre n'a pas encore sa taille avant d'être posé dans la page)
	local w, h = thumb.boxW or THUMB_W, thumb.boxW and LINE.SHAPE.BOX_H + 14 or THUMB_H
	local read = thumb.read
	local group, raid, kept, wanted
	-- un seul emprunt de la forme (Z.WithShape) pour la place, le dessin et la pastille
	Z.WithShape(thumb.id, function()
		-- icônes hors de la case (Z.SideRoom) : la vignette compte leur place, la case recule d'autant
		local side = Z.SideRoom(shape.width, shape.height)
		cell:SetScale(math.min(1, (w - 20) / (shape.width + side), (h - 22) / shape.height))
		cell:ClearAllPoints()
		cell:SetPoint("CENTER", thumb.box or thumb, "CENTER", -side / 2, thumb.box and 0 or 6)
		Z.DrawFakeCell(cell, 2, true, shape.width, shape.height)
		if read then
			-- ses icônes, puis en raid de 40, réduction en grand raid comprise (comme si elle était cochée) ; mes
			-- soins gardés là, et ceux réglés. En dernier : Z.WithShape rend ensuite la réduction.
			Z.WithRaidLayout(false, function() group = Z.IconRead(shape.width, shape.height) end) -- (en groupe de cinq)
			Z.db.autoShrink = true
			Z.WithRaidLayout(true, function() raid, kept = Z.IconRead(Z.CellSize(40)) end) -- (C84 : en raid, dans la case)
			wanted = Z.db.showHots and Z.db.hotStyle ~= "BARS" and Z.HotCount() or 0 -- (soins en barres : aucun ne compte)
		end
	end)
	if read then -- pastille : icônes en groupe et en raid de 40, vertes à 16 pixels et plus
		read:SetShown(group ~= nil)
		if group then
			-- chiffres seuls (l'infobulle dit l'unité) : les deux textes tiennent dans la demi-colonne
			read.dot1:Set(group)
			read.text1:SetText(L["Icônes %d px"]:format(group))
			read.dot2:Set(raid)
			read.text2:SetText(L["raid 40 : %d px"]:format(raid) .. (db.smallRetreat and kept < wanted
				and ", " .. LINE.HotsText(kept) or ""))
		end
	end

	thumb.chosen = db.shape == thumb.id
	UI.PickColors(thumb) -- couleurs des vignettes de choix (UI.PickTile)
end

-- width : vignette de la page (fond sombre, taille d'origine écrite) ; sans width, la petite de l'assistant
local function BuildThumb(parent, id, label, onClick, width)
	local thumb = CreateFrame("Button", nil, parent)
	thumb:SetSize(width or THUMB_W, width and LINE.SHAPE.PAD + LINE.SHAPE.BOX_H + 5 + LINE.SHAPE.TEXT_H + 4 or THUMB_H)
	thumb.id = id
	thumb.bg = UI.Paint(UI.Tex(thumb, "BACKGROUND"), "panel")
	thumb.bg:SetAllPoints()
	thumb.border = UI.Border(thumb, 1)
	thumb.label = UI.Text(thumb, width and 12 or 11)
	thumb.label:SetPoint("BOTTOMLEFT", 6, 4)
	thumb.label:SetText(L[label])

	local cell = Z.FakeCell(thumb)
	if width then
		thumb.box = LINE.DarkBox(thumb, LINE.SHAPE.PAD, LINE.SHAPE.PAD, LINE.SHAPE.BOX_H)
		thumb.boxW = width - 2 * LINE.SHAPE.PAD
		cell:SetParent(thumb.box)
		local shape = Z.shapes[id]
		thumb.size = UI.Label(thumb, 10.5, nil, "dim")
		thumb.size:SetPoint("BOTTOMRIGHT", -6, 5 + LINE.SHAPE.READ_H + 2)
		thumb.size:SetText(L["%d × %d, texte %d"]:format(shape.width, shape.height, shape.fontSize))
		thumb.label:SetPoint("BOTTOMLEFT", 6, 4 + LINE.SHAPE.READ_H + 2)
		thumb:SetHeight(thumb:GetHeight() + LINE.SHAPE.READ_H + 2)
		-- Pastille (maquette .apdot), sous le nom : écrite par DrawThumb
		local read = CreateFrame("Frame", nil, thumb)
		read:SetPoint("BOTTOMLEFT", 6, 4)
		read:SetSize(width - 12, LINE.SHAPE.READ_H)
		read.dot1 = LINE.ReadDot(read)
		read.dot1:SetPoint("LEFT")
		read.text1 = UI.Label(read, 10.5, nil, "dim")
		read.text1:SetPoint("LEFT", read.dot1, "RIGHT", 4, 0)
		read.dot2 = LINE.ReadDot(read)
		read.dot2:SetPoint("LEFT", read.text1, "RIGHT", 8, 0)
		read.text2 = UI.Label(read, 10.5, nil, "dim")
		read.text2:SetPoint("LEFT", read.dot2, "RIGHT", 4, 0)
		read.text2:SetPoint("RIGHT", read, "RIGHT") -- (trop long : coupé, jamais hors de la vignette)
		read.text2:SetJustifyH("LEFT")
		read.text2:SetWordWrap(false)
		thumb.read = read -- (sans souris : un clic sur elle choisit la forme ; son explication est dans l'infobulle)
	end
	thumb.cell = cell -- (posée par DrawThumb)

	thumb:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
		Z:ApplyShape(self.id)
		if onClick then onClick(self) else RefreshShownPages() end
	end)
	thumb:SetScript("OnEnter", function(self)
		self.hover = true
		UI.PickColors(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(L[label], UI.accent[1], UI.accent[2], UI.accent[3])
		-- (C90 : les tailles qu'un clic donnera, les vôtres si cette forme a déjà été réglée, Themes.lua)
		local sizes, mine = Z.ShapeSizes(self.id)
		local text = mine and L["Vos cases de %d x %d, texte %d, gardées de votre dernier passage."] or L["Cases de %d x %d, texte %d."]
		GameTooltip:AddLine(text:format(sizes.width, sizes.height, sizes.fontSize), 1, 1, 1)
		GameTooltip:AddLine(L["Chaque valeur se retouche ensuite dans le chapitre Apparence ; chaque forme garde les vôtres."], 0.6, 0.64, 0.7, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L[LINE.SHAPE.LAYOUT[self.id]], 1, 1, 1, true)
		GameTooltip:AddLine(L["Icônes à 16 px, jamais moins, sauf si « Petite case : retirer le moins utile » est décoché : elles rapetissent alors pour toutes tenir. Les curseurs ne descendent pas sous la plus petite case où le nom, la vie, un de vos soins et un affaiblissement tiennent."], 0.6, 0.64, 0.7, true)
		if self.read and self.read:IsShown() then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(L["Taille réelle de vos soins et des affaiblissements avec cette forme, en groupe et en raid 40 (cases réduites). Vert : 16 px ou plus, lisible ; orange : plus petit. Soins en barres : seuls les affaiblissements comptent. Avec « Lisible sur mon écran », en pixels de votre écran ; avec « Petite case : retirer le moins utile », le nombre de soins gardés en raid 40."], 0.6, 0.64, 0.7, true)
		end
		GameTooltip:Show()
	end)
	thumb:SetScript("OnLeave", function(self)
		self.hover = false
		UI.PickColors(self)
		GameTooltip:Hide()
	end)
	return thumb
end

local function ShapePicker(page, width)
	width = width or ROW
	local picker = CreateFrame("Frame", nil, page)
	local each = math.floor((width - LINE.SHAPE.GAP) / 2)
	local thumbH
	for index, choice in ipairs(Z.choices.shape) do
		local thumb = BuildThumb(picker, choice[1], choice[2], nil, each)
		thumbH = thumb:GetHeight()
		thumb:SetPoint("TOPLEFT", ((index - 1) % 2) * (each + LINE.SHAPE.GAP), -math.floor((index - 1) / 2) * (thumbH + LINE.SHAPE.GAP))
		thumbs[#thumbs + 1] = thumb
	end
	local rows = math.ceil(#Z.choices.shape / 2)
	picker:SetSize(width, rows * (thumbH + LINE.SHAPE.GAP) + 24)
	-- (maquette .aprow : les deux boutons à droite, sous les vignettes)
	local real = UI.Button(picker, L["Voir en vrai"], 90, 24, function()
		Z:TogglePreview(not Z.previewActive and 10 or nil)
	end)
	UI.FitButton(real)
	real:SetPoint("BOTTOMRIGHT")
	real.label:SetJustifyH("CENTER")
	real.tip = L["Affiche un faux groupe de 10 joueurs avec la forme choisie. Recliquez pour le fermer."]
	local undo = UI.Button(picker, L["Revenir"], 90, 24, function()
		Z:UndoShape()
		RefreshShownPages()
	end)
	UI.FitButton(undo)
	undo:SetPoint("RIGHT", real, "LEFT", -LINE.SHAPE.GAP, 0)
	undo.label:SetJustifyH("CENTER")
	undo.tip = L["Rétablit la forme et les tailles d'avant le dernier choix."]
	picker.Update = function()
		-- chaque forme à son tour (ILL.Later) : les huit, redessinées dans l'image du clic, figeaient le jeu
		for _, thumb in ipairs(thumbs) do
			thumb.chosen = Z.db.shape == thumb.id -- (le cadre doré du choix, tout de suite ; la case suit)
			UI.PickColors(thumb)
			if not thumb.queued then
				thumb.queued = true
				ILL.Later(LINE.SHAPE.WEIGHT, function() thumb.queued = nil DrawThumb(thumb) end)
			end
		end
		undo:SetAlpha(Z.shapeUndo and 1 or 0.4)
		undo:EnableMouse(Z.shapeUndo ~= nil)
	end
	picker:SetScript("OnShow", picker.Update)
	picker.thumbs, picker.undo, picker.real = thumbs, undo, real
	Z.shapePicker = picker
	picker:Update()
	Register(page, L["Forme des cases"], picker).key = "shape"
	return picker
end

-- Vignette de forme pour une autre fenêtre (assistant du premier lancement) : thumb:Draw() la redessine,
-- onClick(thumb) suit le choix de la forme
function Z.ShapeThumb(parent, id, label, onClick)
	local thumb = BuildThumb(parent, id, label, onClick)
	thumb.Draw = DrawThumb
	return thumb
end

-- Appelé après chaque changement d'option (Z:Refresh) : les vignettes et la case témoin suivent le thème, les
-- angles, les couleurs et chaque indicateur. Rien n'est redessiné fenêtre fermée.
function Z:RefreshShapes()
	if Z.shapePicker and Z.shapePicker:IsVisible() then Z.shapePicker:Update() end
	if witness and witness:IsVisible() then Z:Try("case témoin", witness.Update) end
	if UpdateFoot then UpdateFoot() end -- changement fait ailleurs (placement, liste, profil automatique)
end

-- Choix d'un coin : « Aucun », puis mes sorts suivis (ceux de ma classe et ma liste), par ordre alphabétique.
-- Le réglage est gardé par classe : un prêtre et un druide ont chacun leurs coins.
-- La liste est refaite à chaque mise à jour : un sort ajouté à « Mes sorts à suivre » y entre aussitôt, et le sort
-- du coin reste affiché même s'il a quitté la liste (sinon « Aucun » s'afficherait alors que le coin est pris).
function Z.CornerChoices(point)
	local names, seen = {}, {}
	local function Add(name)
		if name and name ~= "" and not seen[name] then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	for name in pairs(Z.trackedNames or {}) do Add(name) end
	for name in pairs(Z.db.extraTracked) do Add(name) end
	Add(Z.MyCorners()[point])
	table.sort(names)
	local choices = { { "", L["Aucun"] } }
	for _, name in ipairs(names) do choices[#choices + 1] = { name, name } end
	return choices
end

-- Menu d'un coin (maquette : le nom du coin à sa couleur, au-dessus de sa liste), posé dans la grille des coins
-- (ILL.Corners) : « Aucun », puis mes sorts suivis. La liste est refaite à chaque mise à jour (CornerChoices).
local CORNER_HELP = { "Un de vos sorts par coin : un carré de couleur qui se vide avec le temps. Le sort quitte alors la rangée d'icônes. Chaque classe garde ses propres coins ; la liste propose les sorts de votre classe et ceux de « Mes sorts à suivre », plus bas.",
	"En combat, le jeu cache le nom des auras : Lyorune reconnaît vos soins à leur numéro, ou au sort que vous venez de lancer. Un soin qu'il ne peut pas reconnaître reste dans la rangée d'icônes, jamais dans un mauvais coin." }
function LINE.CornerHelp() return L[CORNER_HELP[1]] .. "\n\n" .. L[CORNER_HELP[2]] end
local function CornerMenu(page, parent, point, label)
	local choices = Z.CornerChoices(point)
	local menu = UI.Dropdown(parent, L[label], choices,
		function() return Z.MyCorners()[point] or "" end,
		function(value)
			local all = Z.db.cornerSpells
			all[Z.class] = all[Z.class] or {}
			all[Z.class][point] = value ~= "" and value or nil
			Applied({}) -- cadres, bandes de la page (le sort quitte la rangée), éclat sur la case témoin
		end)
	local show = menu.Update
	local color = Z.CORNER_COLORS[point]
	menu.Update = function(self)
		wipe(choices)
		for _, choice in ipairs(Z.CornerChoices(point)) do choices[#choices + 1] = choice end
		show(self)
		-- le nom est peint en couleur de texte (UI.Label) : chaque changement de thème le repeint, la couleur
		-- du coin est donc remise ici (appelé aussi au changement de thème, Recolor)
		self.label:SetTextColor(color[1], color[2], color[3])
	end
	menu:SetScript("OnShow", menu.Update)
	-- le nom au-dessus, la liste dessous ; à gauche de la case, le nom se range contre elle
	local left = point:find("LEFT") ~= nil
	menu.label:ClearAllPoints()
	menu.label:SetPoint(left and "TOPRIGHT" or "TOPLEFT")
	menu.label:SetJustifyH(left and "RIGHT" or "LEFT")
	menu.button:ClearAllPoints()
	menu.button:SetPoint("BOTTOMLEFT")
	menu.button:SetPoint("BOTTOMRIGHT")
	local help = LINE.CornerHelp()
	Register(page, L[label], menu, help)
	Explain(menu, L[label])
	menu.help = help
	menu:Update()
	return menu
end

----------------------------------------------------------------------------------------------------
-- Listes de sorts et de joueurs : une ligne par liste, dans le chapitre qu'elle concerne. On tape un nom puis
-- Entrée ; un clic sur un nom le retire. La ligne s'allonge avec la liste.
----------------------------------------------------------------------------------------------------
local CHIPS, CHIP_H = 3, 25 -- noms par rangée, hauteur d'une rangée

-- Lien de sort (Maj-clic dans la discussion, le grimoire ou une infobulle) : son nom et son numéro
function Z.SpellFromLink(text)
	if type(text) ~= "string" then return end
	local id = tonumber(text:match("|Hspell:(%d+)") or "")
	local name = text:match("|h%[(.-)%]|h")
	if id and name and name ~= "" then return name, id end
end

-- Ajoute un nom tapé, ou un lien de sort (le numéro du lien est retenu pour ce nom : reconnu même en combat)
function Z.AddToList(key, text, clean)
	local name, id = Z.SpellFromLink(text)
	if name then
		text = name
		if Z.RememberAuraId then Z.RememberAuraId(name, id) end
	end
	if clean then text = clean(text) end
	if not text or text == "" then return end
	Z.db[key][text] = true
	Z:Refresh()
	return text
end

-- Maj-clic sur un sort pendant qu'un champ de liste est actif : le sort entre dans la liste. Le jeu passe tous
-- les liens par ChatFrameUtil.InsertLink (ChatEdit_InsertLink sur les clients plus anciens) ; on ne fait que
-- lire le lien après lui, sans rien changer à la discussion.
local linkTarget
local SPELL_LISTS = { extraTracked = true, cooldownIgnored = true, ignoredNames = true, importantNames = true } -- pas les joueurs
local function WatchLinks()
	if Z.linksWatched then return end
	local function OnLink(link)
		local edit = linkTarget
		if not (edit and edit:IsVisible() and edit:HasFocus() and Z.SpellFromLink(link)) then return end
		if edit.onLink then edit.onLink(link) return end -- liste par numéros (« Toujours montrés »)
		Z.AddToList(edit.listKey, link, edit.clean)
		RefreshShownPages()
	end
	if ChatFrameUtil and ChatFrameUtil.InsertLink then
		hooksecurefunc(ChatFrameUtil, "InsertLink", OnLink)
	elseif ChatEdit_InsertLink then
		hooksecurefunc("ChatEdit_InsertLink", OnLink)
	else
		return
	end
	Z.linksWatched = true
end

local function ListBox(key, title, hint, clean, fields, status)
	local item = { "custom", function(page, width)
		local box = CreateFrame("Frame", nil, page)
		box:SetSize(width, 60)
		box.label = UI.Label(box, 12)
		box.label:SetPoint("TOPLEFT", 0, -5)
		box.label:SetText(L[title])
		box.hint = UI.Label(box, 11, nil, "dim")
		box.hint:SetPoint("TOPLEFT", 0, -28)
		box.hint:SetWidth(width)
		box.hint:SetJustifyH("LEFT")
		box.hint:SetText(L[hint])
		local edit = UI.Edit(box, 210, function(text) Z.AddToList(key, text, clean) end)
		edit:SetPoint("TOPRIGHT")
		Placeholder(edit, "Nom exact, puis Entrée")
		edit.listKey, edit.clean = key, clean
		if SPELL_LISTS[key] then
			edit:HookScript("OnEditFocusGained", function(self)
				WatchLinks()
				linkTarget = self
			end)
		end
		edit:HookScript("OnEnterPressed", function(self)
			self:SetText("")
			RefreshShownPages() -- la liste, et les coins qui proposent les sorts suivis
		end)
		box.edit, box.key = edit, key
		box.empty = UI.Label(box, 11, nil, "dim")
		box.empty:SetText(L["Liste vide."])
		box.chips = {}
		local chipWidth = math.floor((width - 6 * (CHIPS - 1)) / CHIPS)
		box.Update = function(self)
			local names = {}
			for name in pairs(Z.db[key]) do names[#names + 1] = name end
			table.sort(names)
			local top = 28 + math.ceil(self.hint:GetStringHeight()) + 8
			for i, name in ipairs(names) do
				local chip = self.chips[i]
				if not chip then
					chip = UI.Button(self, "", chipWidth, 22, function(button)
						Z.db[key][button.name] = nil
						Z:Refresh()
						RefreshShownPages()
					end)
					self.chips[i] = chip
				end
				chip:ClearAllPoints()
				chip:SetPoint("TOPLEFT", ((i - 1) % CHIPS) * (chipWidth + 6), -top - math.floor((i - 1) / CHIPS) * CHIP_H)
				chip.name = name
				chip.label:SetText(name)
				-- État d'un nom (listes « À mettre en avant » et « À ignorer ») : gris s'il ne marche pas en combat
				local tip = status and status(name)
				UI.Paint(chip.label, tip and tip.dim and "dim" or "btext")
				local remove = L["Cliquez pour retirer de la liste."]
				chip.tip = tip and tip.text .. "\n" .. remove or remove
				chip:Show()
			end
			for i = #names + 1, #self.chips do self.chips[i]:Hide() end
			self.empty:ClearAllPoints()
			self.empty:SetPoint("TOPLEFT", 4, -top - 4)
			self.empty:SetShown(#names == 0)
			Fit(self, top + math.max(1, math.ceil(#names / CHIPS)) * CHIP_H - 3)
		end
		box:SetScript("OnShow", box.Update)
		box:Update()
		Register(page, L[title], box, L[hint]).list = key
		return box
	end }
	item.find = { { title, hint, list = key } }
	for field, value in pairs(fields or {}) do item[field] = value end -- fine, dep
	return item
end

-- État d'un nom de « À mettre en avant » : en combat le nom est secret, le jeu ne le trouve que par son numéro
-- (C52 : le jeu cache le numéro de la plupart des affaiblissements sur les cases, il ne peut alors rien en faire)
local function ImportantStatus(name)
	local known = Z.KnownAuraIds and Z.KnownAuraIds(name)
	if known then
		return { text = L["Reconnu par son numéro : le jeu le trouve aussi en combat."] }
	end
	if known == false then
		return { dim = true, text = L["Caché par le jeu sur les cases : il ne laisse pas un addon reconnaître cet affaiblissement. Les affaiblissements de boss restent montrés en grand par le jeu lui-même."] }
	end
	return { dim = true, text = L["Pas encore reconnu : il sera appris la première fois qu'il est vu hors combat. Ou tapez son numéro, ou faites Maj-clic sur le sort."] }
end

-- État d'un nom de « À ignorer » : seul un affaiblissement que le jeu ne cache pas peut être écarté des cases
local function IgnoredStatus(name)
	if Z.AuraIdsHidden and Z.AuraIdsHidden(name) then
		return { dim = true, text = L["Caché par le jeu sur les cases : il ne laisse pas un addon écarter cet affaiblissement, il reste montré."] }
	end
end


-- Coché ? Mon choix, sinon le départ de Data.lua
function Z.ShownOn(id)
	local chosen = Z.db.shownDebuffs[id]
	if chosen ~= nil then return chosen end
	return Z.shownDefault[id] == true
end

-- Un sort de départ recoché redevient « départ » ; décoché, il est ignoré (Containers.lua, Auras.lua). Un autre
-- décoché reste dans la liste, décoché.
function Z.SetShown(id, on)
	if Z.shownDefault[id] and on then Z.db.shownDebuffs[id] = nil else Z.db.shownDebuffs[id] = on and true or false end
	Z:Refresh()
	RefreshShownPages() -- la liste, son résumé et « Annuler mes changements »
end

-- Numéro d'un texte tapé : lien de sort, numéro connu du jeu, nom (affaiblissement déjà vu, sans tenir compte des
-- accents ni des majuscules ; numéro retenu hors combat ; sort du jeu), nil sinon
function Z.ShownIdFromText(text)
	if type(text) ~= "string" or text == "" then return end
	local _, linked = Z.SpellFromLink(text)
	if linked then return linked end
	local number = tonumber(text)
	if number then return C_Spell.GetSpellName(number) and number or nil end
	local wanted = Plain(text)
	for id in pairs(Z.db.debuffsSeen or {}) do
		local name = C_Spell.GetSpellName(id)
		if name and Plain(name) == wanted then return id end
	end
	local learned = Z.db.auraIds and Z.db.auraIds[text]
	if type(learned) == "table" and next(learned) then return (next(learned)) end
	local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(text)
	if type(info) == "table" and type(info.spellID) == "number" then return info.spellID end
end

-- Une entrée répond-elle à la recherche (déjà passée par Plain) ? Nom sans accents (entry.plain), ou numéro
local function ShownMatch(entry, search)
	return search == "" or entry.plain:find(search, 1, true) ~= nil or tostring(entry.id):find(search, 1, true) ~= nil
end

-- Ce que la liste propose, filtré par la recherche : { { id, name, on }, ... }, cochés d'abord, puis par nom
function Z.ShownCatalog(search)
	local ids = {}
	for id in pairs(Z.shownDefault) do ids[id] = true end
	for id in pairs(Z.db.shownDebuffs) do
		if type(id) == "number" then ids[id] = true end
	end
	for id in pairs(Z.db.debuffsSeen or {}) do ids[id] = true end
	search = Plain(search)
	local list = {}
	for id in pairs(ids) do
		local name = C_Spell.GetSpellName(id)
		local entry = name and { id = id, name = name, plain = Plain(name), on = Z.ShownOn(id) }
		if entry and ShownMatch(entry, search) then list[#list + 1] = entry end
	end
	table.sort(list, function(x, y)
		if x.on ~= y.on then return x.on end
		if x.name ~= y.name then return x.name < y.name end
		return x.id < y.id
	end)
	return list
end

-- « Toujours montrés » : un bouton ouvre la liste déroulante du jeu, une case à cocher par affaiblissement (ceux de
-- départ, ceux que j'ai ajoutés, ceux vus sur le groupe hors combat), le menu reste ouvert pour en cocher plusieurs.
-- Le champ à côté filtre ce menu (nom dans la langue du jeu, ou numéro) et ajoute un affaiblissement jamais vu (nom,
-- numéro ou Maj-clic sur un sort, puis Entrée). Tout est gardé par numéro : rien ne change avec la langue.
local SHOWN_MENU_H = 20 * 20 -- hauteur du menu avant qu'il défile
local SHOWN_SUMMARY = 4      -- noms cochés écrits sous le bouton, les autres comptés

-- Une ligne du menu : icône, nom donné par le jeu, numéro en gris, et si le jeu le cache sur les cases (C50)
local function ShownText(entry)
	local icon = C_Spell.GetSpellTexture(entry.id)
	local hidden = Z.HiddenDebuff and Z.HiddenDebuff(entry.id) and ", " .. L["caché par le jeu sur les cases"] or ""
	return (icon and "|T" .. icon .. ":14|t " or "") .. entry.name .. "  |cff808080" .. L["n° %d"]:format(entry.id)
		.. hidden .. "|r"
end

-- Ce qui est coché, en clair sous le bouton (« Âme affaiblie, Longanimité ») ; list : le catalogue complet, s'il
-- est déjà fait
function Z.ShownSummary(list)
	local names, count = {}, 0
	for _, entry in ipairs(list or Z.ShownCatalog("")) do
		if not entry.on then break end -- les cochés viennent d'abord
		count = count + 1
		if count <= SHOWN_SUMMARY then names[#names + 1] = entry.name end
	end
	if count == 0 then return L["Aucun de coché."] end
	local text = table.concat(names, ", ")
	if count > SHOWN_SUMMARY then text = text .. " " .. L["et %d autres"]:format(count - SHOWN_SUMMARY) end
	return text
end

local function ShownMenu(box)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	local list = Z.ShownCatalog(box.search)
	MenuUtil.CreateContextMenu(box.choose, function(_, root)
		if root.SetScrollMode then root:SetScrollMode(SHOWN_MENU_H) end
		root:CreateTitle(box.search and box.search ~= "" and L["Affaiblissements contenant « %s »"]:format(box.search)
			or L["Toujours montrés"])
		if #list == 0 then
			root:CreateTitle(L["Aucun affaiblissement trouvé. Tapez son nom exact ou son numéro, puis Entrée."])
			return
		end
		for _, entry in ipairs(list) do
			root:CreateCheckbox(ShownText(entry), function(id) return Z.ShownOn(id) end, function(id)
				Z.SetShown(id, not Z.ShownOn(id))
			end, entry.id)
		end
	end)
end

local function ShownList(title, hint)
	return { "custom", function(page, width)
		local box = CreateFrame("Frame", nil, page)
		box:SetSize(width, 60)
		box.label = UI.Label(box, 12)
		box.label:SetPoint("TOPLEFT", 0, -5)
		box.label:SetText(L[title])
		box.hint = UI.Label(box, 11, nil, "dim")
		box.hint:SetPoint("TOPLEFT", 0, -28)
		box.hint:SetWidth(width)
		box.hint:SetJustifyH("LEFT")
		box.hint:SetText(L[hint])
		local function Add(text)
			if text == "" then return end
			local id = Z.ShownIdFromText(text)
			if id then
				Z.SetShown(id, true)
			else
				Z:Print(L["Affaiblissement inconnu du jeu : tapez son nom exact ou son numéro, ou faites Maj-clic sur le sort."])
			end
		end
		local edit = UI.Edit(box, 210, Add)
		edit:SetPoint("TOPRIGHT")
		Placeholder(edit, "Chercher ou ajouter...")
		edit.onLink = function(link)
			Add(link)
			edit:SetText("") -- vide aussi la recherche (OnTextChanged)
		end
		edit:HookScript("OnEditFocusGained", function(self)
			WatchLinks()
			linkTarget = self
		end)
		edit:HookScript("OnTextChanged", function(self)
			box.search = self:GetText()
			box:Update()
		end)
		edit:HookScript("OnEnterPressed", function(self)
			self:SetText("")
		end)
		box.edit = edit
		box.choose = UI.Button(box, "", 230, 22, function() ShownMenu(box) end)
		box.summary = UI.Label(box, 11, nil, "dim")
		box.summary:SetJustifyH("LEFT")
		box.Update = function(self)
			local top = 28 + math.ceil(self.hint:GetStringHeight()) + 8
			-- un seul catalogue : le résumé et le compte des trouvés en sortent
			local all, search = Z.ShownCatalog(""), Plain(self.search)
			local count = 0
			for _, entry in ipairs(all) do
				if ShownMatch(entry, search) then count = count + 1 end
			end
			local filtered = search ~= ""
			self.choose.label:SetText(filtered and L["Choisir parmi %d trouvés..."]:format(count)
				or L["Choisir parmi %d affaiblissements..."]:format(count))
			self.choose:ClearAllPoints()
			self.choose:SetPoint("TOPLEFT", 0, -top)
			self.summary:ClearAllPoints()
			self.summary:SetPoint("LEFT", self.choose, "RIGHT", 10, 0)
			self.summary:SetWidth(math.max(60, width - 240))
			self.summary:SetText(Z.ShownSummary(all))
			Fit(self, top + 26)
		end
		box:SetScript("OnShow", box.Update)
		box:Update()
		Register(page, L[title], box, L[hint]).list = "shownDebuffs"
		return box
	end, dep = { "showDebuffs", true }, find = { { title, hint, list = "shownDebuffs" } } }
end

-- Épingler ma cible : sous la liste des joueurs épinglés
local function PinTarget()
	local name = Z.UnitPinName("target")
	if name and Z.db.pinned[name] then return Z:Print(L["%s est déjà épinglé."]:format(name)) end
	Z:Print(Z:TogglePin(name))
	RefreshShownPages()
end

----------------------------------------------------------------------------------------------------
-- Répartition entre soigneurs (Assign.lua) : mes groupes de raid, et la répartition reçue du chef
----------------------------------------------------------------------------------------------------
-- Une ligne de groupes (maquette : .gline) : le nom à gauche, les huit numéros à droite
LINE.GLINE = { H = 26, SIZE = 22, GAP = 4 }
function LINE.GroupButtonsAt(box, button, g)
	button:SetPoint("RIGHT", box, "TOPRIGHT", -(8 - g) * (LINE.GLINE.SIZE + LINE.GLINE.GAP), -LINE.GLINE.H / 2)
end

local function AssignGroups(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, LINE.GLINE.H)
	box.label = UI.Label(box, 12)
	box.label:SetPoint("LEFT", 0, 0)
	box.label:SetText(L["Mes groupes de raid"])
	box.buttons = {}
	for g = 1, 8 do
		local button = UI.Button(box, tostring(g), LINE.GLINE.SIZE, LINE.GLINE.SIZE, function()
			Z.db.assignGroups[g] = not Z.db.assignGroups[g] or nil
			Z.RefreshAssign()
			box:Update()
			if AfterChange then AfterChange() end
		end)
		LINE.GroupButtonsAt(box, button, g)
		button.label:SetJustifyH("CENTER")
		box.buttons[g] = button
	end
	box.Update = function(self)
		for g, button in ipairs(self.buttons) do UI.SetTab(button, Z.db.assignGroups[g] == true) end
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Register(page, L["Mes groupes de raid"], box, LINE.Help("GROUPS"))
	return box
end

-- « Mes buffs » : une ligne par buff de ma classe (Data.lua), deux cases : JcE (donjons, raids, monde) et JcJ
-- (champ de bataille, arène). Écrit Z.db.buffWatch[numéro] ; un choix égal au départ de Data.lua est effacé.
-- Sous le titre, la spécialisation pour laquelle les cases valent (Z.MySpec) ; sans spécialisation connue, rien.
local WATCH_ROW = 24
local WATCH_TOP = 28  -- haut de la première ligne
local WATCH_SPEC = 18 -- hauteur de la ligne « Pour : Restauration »
local WATCH_GAP = 60 -- écart entre les colonnes JcE et JcJ
-- Bord droit d'une case à cocher dans sa ligne : +4 met le bord droit de la case contre celui de la ligne, comme
-- la case des interrupteurs au-dessus (même résultat dans les trois thèmes : la case est collée à gauche du bouton)
local WATCH_RIGHT = 4
local function BuffWatchList(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 40)
	box.label = UI.Label(box, 12)
	box.label:SetPoint("TOPLEFT", 0, -5)
	box.label:SetText(L["Mes buffs surveillés"])
	box.specIcon = box:CreateTexture(nil, "ARTWORK")
	box.specIcon:SetSize(14, 14)
	box.specIcon:SetPoint("TOPLEFT", 2, -25)
	box.specIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	box.spec = UI.Label(box, 11, nil, "dim")
	box.spec:SetWidth(width - 2 * WATCH_GAP - 24) -- (s'arrête avant les titres des colonnes)
	box.spec:SetJustifyH("LEFT")
	box.spec:SetWordWrap(false)
	box.columns = {}
	for i, text in ipairs({ "JcE", "JcJ" }) do
		local column = UI.Label(box, 11, nil, "dim")
		column:SetText(L[text]) -- accroché au centre de sa colonne de cases (Update)
		box.columns[i] = column
	end
	box.empty = Note(box, "Votre classe n'a aucun buff à surveiller.", 0, -28, width)
	box.lines = {}
	-- Nom affiché : le sort, « ou » ses autres sorts qui comptent aussi ; un mot pour les bénédictions et l'arme
	local function Entries()
		local list = {}
		for _, entry in ipairs(Z.raidBuffs[Z.class] or {}) do
			local ids, known, icon = Z.BuffIds(entry), false, nil
			for _, id in ipairs(ids) do
				if Z.Knows(id) then
					known = true
					icon = icon or Z.SpellIcon(id) -- la bénédiction, l'arme ou le bouclier que je connais
				end
			end
			local name = Z.SpellName(ids[1]) or ("#" .. ids[1])
			if entry.blessing then name = L["Bénédictions (une de vous par joueur)"]
			elseif entry.weapon then name = L["Enchantement de l'arme"]
			elseif entry.title then name = L[entry.title]
			elseif entry.aura then name = L["Aura (la dernière lancée)"]
			else
				for i = 2, #(entry.last or {}) do name = name .. L[" ou "] .. (Z.SpellName(entry.last[i]) or "#" .. entry.last[i]) end
				for _, id in ipairs(entry.any or {}) do name = name .. L[" ou "] .. (Z.SpellName(id) or "#" .. id) end
				if entry.self then name = name .. "  |cffb3b3b3(" .. L[entry.tank and "sur vous, en tank" or "sur vous"] .. ")|r" end
			end
			local passive = not (entry.blessing or entry.weapon or entry.aura or entry.last) and Z.IsPassive(ids[1])
			if (known or not entry.racial) and not passive then -- sort de race d'une autre race, sort passif : rien à régler
				list[#list + 1] = { id = ids[1], pve = entry.pve, pvp = entry.pvp, name = name, known = known,
					icon = icon or Z.SpellIcon(ids[1]) }
				-- sa version de groupe (Prière de robustesse...) : sa propre ligne, juste en dessous, reconnue à sa
				-- mention « (groupe) » (icônes et noms alignés sur les autres lignes)
				local group = entry[2] and Z.SpellName(entry[2])
				if group then
					list[#list + 1] = { id = entry[2], group = true, known = Z.Knows(entry[2]), icon = Z.SpellIcon(entry[2]),
						name = group .. "  |cffb3b3b3(" .. L["groupe"] .. ")|r" }
				end
			end
		end
		for _, entry in ipairs(Z.uniqueBuffs[Z.class] or {}) do
			entry = type(entry) == "table" and entry or { entry }
			list[#list + 1] = { id = entry[1], pve = entry.pve, pvp = entry.pvp, known = Z.Knows(entry[1]), icon = Z.SpellIcon(entry[1]), unique = true,
				name = (Z.SpellName(entry[1]) or "#" .. entry[1]) .. "  |cffb3b3b3(" .. L["une personne"] .. ")|r" }
		end
		return list
	end
	local function Toggle(row, context)
		return function() return Z.BuffWatched(row.entry, context) end, function(value)
			Z.SetBuffWatched(row.entry, context, value) -- pour ma spécialisation du moment
			Z:Refresh()
			if AfterChange then AfterChange() end
		end
	end
	-- Buff à une personne : une 2e ligne « Sur : Tank / Moi / Un joueur », le nom et « Ma cible » (Z.SetBuffBearer)
	local MODES = { { "TANK", "Tank" }, { "ME", "Moi" }, { "NAME", "Un joueur" } }
	local function Bearer(row)
		-- (sa 2e ligne, à part : son nom « Qui reçoit Épines » et son aide dans « À quoi ça sert », maquette 10j1)
		local line = CreateFrame("Frame", nil, row)
		line:SetPoint("TOPLEFT", 0, -WATCH_ROW)
		line:SetSize(width, WATCH_ROW)
		row.on = UI.Label(line, 11, nil, "dim")
		row.on:SetPoint("TOPLEFT", 28, -4)
		row.on:SetText(L["Sur :"])
		row.modes = {}
		for m, mode in ipairs(MODES) do
			local button = UI.Button(line, L[mode[2]], 70, 20, function()
				local _, name = Z.BuffBearer(row.entry.id)
				Z.SetBuffBearer(row.entry.id, mode[1], name)
				box:Update()
				if AfterChange then AfterChange() end
			end)
			button:SetPoint("TOPLEFT", 62 + (m - 1) * 74, 0)
			row.modes[m] = button
		end
		row.edit = UI.Edit(line, 120, function(text)
			local name = Z.CleanPinName(text)
			Z.SetBuffBearer(row.entry.id, name and "NAME" or "TANK", name)
			box:Update()
			if AfterChange then AfterChange() end
		end)
		row.edit:SetPoint("TOPLEFT", 62 + 3 * 74 + 4, -1)
		Placeholder(row.edit, "Nom, puis Entrée")
		row.pick = UI.Button(line, L["Ma cible"], 74, 20, function()
			local name = Z.UnitPinName("target")
			if not name then
				Z:Print(L["ciblez d'abord le joueur qui doit recevoir ce buff."])
				return
			end
			Z.SetBuffBearer(row.entry.id, "NAME", name)
			box:Update()
			if AfterChange then AfterChange() end
		end)
		row.pick:SetPoint("LEFT", row.edit, "RIGHT", 6, 0)
		row.pick.tip = L["Le joueur que vous ciblez reçoit ce buff."]
		-- (nom lu au survol : la ligne peut servir ensuite à un autre buff unique)
		local function Enter(self)
			if witness then witness.Explain(self, L["Qui reçoit %s"]:format(Z.SpellName(row.entry.id) or ""), LINE.Help("BEARER")) end
		end
		line:EnableMouse(true)
		for _, frame in ipairs({ line, row.edit, row.pick, unpack(row.modes) }) do
			frame:HookScript("OnEnter", Enter)
			frame:HookScript("OnLeave", LeaveHelp)
		end
		if not box.bearerFound then -- (une seule entrée de recherche, sur la première ligne de porteur)
			box.bearerFound = true
			Register(page, L["Qui reçoit mon buff unique"], line, LINE.Help("BEARER")) -- (un nom traduit pour la recherche)
		end
		row.bearerLine = line
	end
	local function ShowBearer(row)
		local unique = row.entry.unique
		if unique and not row.modes then Bearer(row) end
		if not row.modes then return end
		local mode, name = Z.BuffBearer(row.entry.id)
		row.bearerLine:SetShown(unique)
		for m, button in ipairs(row.modes) do
			UI.SetTab(button, MODES[m][1] == mode)
			button:SetShown(unique)
		end
		local named = unique and mode == "NAME"
		row.edit:SetShown(named)
		row.pick:SetShown(named)
		if named and not row.edit.focused then row.edit:SetText(name or "") end
	end
	box.Update = function(self)
		local entries = Entries()
		local _, _, spec, icon = Z.MySpec()
		local named = spec ~= nil and #entries > 0
		self.spec:SetShown(named)
		self.specIcon:SetShown(named and icon ~= nil)
		if named then
			self.spec:SetText(L["Pour : %s"]:format(spec))
			self.spec:ClearAllPoints()
			self.spec:SetPoint("TOPLEFT", icon and 22 or 2, -26)
			if icon then self.specIcon:SetTexture(icon) end
		end
		local y = WATCH_TOP + (named and WATCH_SPEC or 0)
		for i, entry in ipairs(entries) do
			local row = self.lines[i]
			if not row then
				row = CreateFrame("Frame", nil, self)
				row:SetSize(width, WATCH_ROW)
				row.icon = row:CreateTexture(nil, "ARTWORK")
				row.icon:SetSize(18, 18)
				row.icon:SetPoint("TOPLEFT", 2, -(WATCH_ROW - 18) / 2) -- en haut : un buff à une personne a une 2e ligne
				row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				row.name = UI.Label(row, 12)
				row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
				row.name:SetJustifyH("LEFT")
				row.name:SetWordWrap(false)
				row.entry = entry -- avant les cases : elles lisent leur état dès leur création
				row.checks = {}
				for c, context in ipairs({ "pve", "pvp" }) do
					local check = UI.Check(row, "", Toggle(row, context))
					check:SetSize(20, 20)
					check:SetPoint("TOPRIGHT", WATCH_RIGHT - (2 - c) * WATCH_GAP, -(WATCH_ROW - 20) / 2)
					row.checks[c] = check
				end
				row.name:SetPoint("RIGHT", row.checks[1], "LEFT", -12, 0)
				self.lines[i] = row
			end
			row.entry = entry
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 0, -y)
			row:SetHeight(entry.unique and WATCH_ROW * 2 + 2 or WATCH_ROW)
			y = y + row:GetHeight()
			ShowBearer(row)
			row.icon:SetTexture(entry.icon)
			row.name:SetText(entry.name)
			row.name:SetAlpha(entry.known and 1 or DIMMED) -- pas encore appris : grisé, mais réglable
			for _, check in ipairs(row.checks) do check:Update() end
			row:Show()
		end
		for i = #entries + 1, #self.lines do self.lines[i]:Hide() end
		self.empty:SetShown(#entries == 0)
		for c, column in ipairs(self.columns) do
			local first = self.lines[1]
			column:ClearAllPoints()
			if first then column:SetPoint("BOTTOM", first.checks[c].box, "TOP", 0, 6) end -- centré sur ses cases
			column:SetShown(#entries > 0)
		end
		Fit(self, math.max(y, WATCH_TOP + WATCH_ROW))
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Z.buffWatchBox = box
	Register(page, L["Mes buffs surveillés"], box, LINE.Help("WATCH"))
	return box
end

-- Qui buffe qui (BuffAssign.lua) : mes groupes de raid à buffer. Un bouton par groupe, tous allumés au départ ;
-- « Comme mes soins » recopie mes groupes de soin. Une répartition du chef qui me donne des groupes les remplace.
local function BuffGroups(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, LINE.GLINE.H * 2 + 4)
	box.label = UI.Label(box, 12)
	box.label:SetPoint("LEFT", box, "TOPLEFT", 0, -LINE.GLINE.H / 2)
	box.label:SetText(L["Groupes que je buffe"])
	box.buttons = {}
	for g = 1, 8 do
		local button = UI.Button(box, tostring(g), LINE.GLINE.SIZE, LINE.GLINE.SIZE, function()
			if Z.db.buffGroups[g] == false then Z.db.buffGroups[g] = nil else Z.db.buffGroups[g] = false end
			Z.RecheckAllBuffs()
			box:Update()
			if AfterChange then AfterChange() end
		end)
		LINE.GroupButtonsAt(box, button, g)
		button.label:SetJustifyH("CENTER")
		box.buttons[g] = button
	end
	box.like = UI.Button(box, L["Comme mes soins"], 130, 22, function()
		if not Z.BuffGroupsLikeHealing() then Z:Print(L["choisissez d'abord vos groupes de soin (Mes joueurs)."]) end
		box:Update()
		if AfterChange then AfterChange() end
	end)
	box.like:SetPoint("TOPRIGHT", 0, -(LINE.GLINE.H + 4)) -- (sous les numéros, à droite)
	box.like.label:SetJustifyH("CENTER")
	box.like.tip = L["Vos groupes de soin (Mes joueurs) deviennent vos groupes à buffer."]
	box.chief = Note(box, "", 0, -(LINE.GLINE.H * 2 + 8), width)
	box.Update = function(self)
		local groups, chief = Z.BuffGroupsChoice()
		for g, button in ipairs(self.buttons) do UI.SetTab(button, groups[g] == true) end
		self.chief:SetText(chief and L["La répartition des buffs du chef choisit vos groupes pour l'instant."] or "")
		Fit(self, LINE.GLINE.H * 2 + 4 + (chief and 20 or 0))
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Z.buffGroupsBox = box -- (pour les tests)
	Register(page, L["Groupes que je buffe"], box, LINE.Help("BUFF_GROUPS"))
	return box
end

-- La bénédiction d'une ligne de la grille (paladin) : choisie, sinon la première de son départ (Z.BlessingDefault)
-- que je connais, sinon la première connue. Rend son entrée { id, name, icon } (nil : « Aucune ») et vrai au départ.
function LINE.Blessing(check, slot)
	local pick = Z.BlessingPick(slot)
	if pick == 0 then return nil end
	local function Find(id)
		for _, choice in ipairs(check.choices) do if choice.id == id then return choice end end
	end
	if pick then return Find(pick) or { id = pick, name = Z.SpellName(pick) or ("#" .. pick), icon = Z.SpellIcon(pick) }, false end
	for _, id in ipairs(Z.BlessingDefault(slot)) do
		local choice = Find(id)
		if choice then return choice, true end
	end
	return check.choices[1], true
end

-- Grille « Bénédiction par joueur » (paladin) : une ligne par type de joueur (Z.blessingSlots), un bouton qui
-- passe d'une bénédiction à l'autre (clic droit : en arrière). Départ, chaque bénédiction connue, puis Aucune.
local function BlessingGrid(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 40)
	box.label = UI.Label(box, 12)
	box.label:SetPoint("TOPLEFT", 0, -5)
	box.label:SetText(L["Bénédiction par joueur"])
	box.empty = Note(box, "Réservé aux paladins.", 0, -28, width)
	box.rows = {}
	local half = math.floor((width - 12) / 2)
	local function Blessings()
		for _, check in ipairs(Z.buffChecks or {}) do
			if check.blessing then return check end
		end
	end
	local function Choices(check)
		local list = { false } -- départ
		for _, choice in ipairs(check.choices) do list[#list + 1] = choice.id end
		list[#list + 1] = 0 -- aucune
		return list
	end
	box.Update = function(self)
		local check = Blessings()
		self.empty:SetShown(not check)
		for _, row in ipairs(self.rows) do row:Hide() end
		if not check then return Fit(self, 48) end
		for i, slot in ipairs(Z.blessingSlots) do
			local row = self.rows[i]
			if not row then
				row = CreateFrame("Frame", nil, self)
				row:SetSize(half, 24)
				row.name = UI.Label(row, 12)
				row.name:SetPoint("LEFT")
				row.name:SetWidth(80)
				row.name:SetJustifyH("LEFT")
				row.name:SetWordWrap(false)
				row.pick = UI.Button(row, "", half - 86, 22, function(_, mouse)
					local list = Choices(Blessings())
					local now = Z.BlessingPick(row.slot)
					local at = 1
					for k, id in ipairs(list) do if id == (now or false) then at = k end end
					at = mouse == "RightButton" and (at - 2) % #list + 1 or at % #list + 1
					local value = list[at]
					Z.db.blessingPick[row.slot] = value ~= false and value or nil
					Z.BlessingsChanged()
					self:Update()
					if AfterChange then AfterChange() end
				end)
				row.pick:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				row.pick:SetPoint("LEFT", 84, 0)
				row.pick.label:SetJustifyH("CENTER")
				-- l'image de la bénédiction, à gauche dans le bouton (maquette : .bl5 b i)
				row.pick.icon = row.pick:CreateTexture(nil, "OVERLAY")
				row.pick.icon:SetSize(14, 14)
				row.pick.icon:SetPoint("LEFT", 5, 0)
				row.pick.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				row.pick.tip = L["Clic : la bénédiction suivante. Clic droit : la précédente."]
				self.rows[i] = row
			end
			row.slot = slot
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", ((i - 1) % 2) * (half + 12), -28 - math.floor((i - 1) / 2) * 26)
			row.name:SetText(L[Z.blessingSlotNames[slot]])
			local choice, start = LINE.Blessing(check, slot)
			local text = choice and choice.name or L["Aucune"]
			if choice and start then text = text .. "  |cffb3b3b3(" .. L["départ"] .. ")|r" end
			row.pick.icon:SetTexture(choice and choice.icon or nil)
			row.pick.icon:SetShown(choice ~= nil)
			row.pick.label:SetText(text)
			row:Show()
		end
		Fit(self, 28 + math.ceil(#Z.blessingSlots / 2) * 26 + 4)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Z.blessingGridBox = box -- (pour les tests)
	Register(page, L["Bénédiction par joueur"], box, LINE.Help("BLESSING"))
	return box
end

----------------------------------------------------------------------------------------------------
-- Page des clics (chapitre Sorts et raccourcis)
----------------------------------------------------------------------------------------------------
local rows, barIcons = {}, {}
-- Une ligne de raccourci (maquette : .cl) : signe 22, combinaison 150, sort, bijoux, compte, « + » 26, « × » 26,
-- écarts de 6 ; 26 de haut, toutes visibles, la page défile. Survol : le texte à 6 %. Ligne jamais utilisée : 45 %.
local CLICK_ROW = { H = 26, SIGN_W = 22, KEY_W = 150, X_W = 26, COUNT_W = 40, TRINKET = 16, TRINKET_GAP = 3, GAP = 6,
	PAD = 6, HOVER = 0.06, UNUSED = 0.45, WARN = "f0a040", WARN_INK = "7a2e00", BANNER_H = 32, BANNER_GAP = 6, ADD_H = 26,
	-- « À quoi ça sert » d'une ligne : l'aide de la maquette, puis les deux notes de la page d'avant (rien de perdu)
	HELP = "Un clic sur le sort le change ; glissez un sort du grimoire sur la ligne pour le poser. « + » : une variante (en JcJ, sur un tank, hors combat) ; « × » : retirer. Vos sorts sur un ennemi : « Mes raccourcis sur : Ennemis ». Un clic ou une touche par ligne, autant que vous voulez, avec Alt, Ctrl, Maj ou leurs combinaisons. Le sort part sur la case survolée. Au départ, Alt + clic gauche cible le joueur et Alt + clic droit ouvre son menu. « Cibler », « Menu du joueur », « Assister » et « Arrêter l'incantation » se posent sur toute ligne : en haut de la fenêtre des sorts." }
local HOME = {} -- Accueil (plus bas) ; son dessin des raccourcis sert aussi à « Mes raccourcis » (HOME.listBinds)
local clickList, specLine -- lignes du chapitre Sorts et raccourcis, créées à sa première ouverture
local homeBinds -- « Vos raccourcis » de l'Accueil (HOME.Binds), redessinés avec la liste

local function SpellText(value)
	return Z:ActionText(value)
end

local RefreshClicks -- définie plus bas
local clickBands = {} -- bandes qui montrent mes raccourcis (Lancement, Rangs, Recharges) : RefreshClicks les redessine

-- Icône d'un bouton de bijou : le bijou porté quand il est choisi, sinon l'emplacement Bijou vide du jeu
local TRINKET_SLOT_NAMES = { [13] = "Trinket0Slot", [14] = "Trinket1Slot" }
local function TrinketIcon(slot, chosen)
	local worn = chosen and GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
	if worn then return worn end
	local empty
	if GetInventorySlotInfo then empty = select(2, GetInventorySlotInfo(TRINKET_SLOT_NAMES[slot])) end
	return empty or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket"
end
local NewRow        -- une ligne de raccourci de plus (définie plus bas)

-- Bulle de la situation d'une sous-ligne de variante
local VARIANT_TIPS = {
	pvp = "En champ de bataille, ce raccourci lance ceci. Posé à l'entrée du lieu, retiré à la sortie.",
	tank = "Sur un tank, ce raccourci lance ceci (par exemple le rang le plus haut, et un rang économe sur les autres). Toujours juste dans le cadre « Tanks », même en combat ; ailleurs, posé hors combat selon le rôle de chacun et reposé à la fin du combat.",
	ooc = "Hors combat, ce raccourci lance ce sort ; en combat, le sort de la ligne du dessus. Le jeu choisit au moment du clic.",
}

-- La liste d'un autre côté (allié contrôlé, ennemis) à l'écran, ou nil
CLICK_ROW.sideLists = {}
function CLICK_ROW.VisibleSide()
	for _, list in pairs(CLICK_ROW.sideLists) do
		if list:IsVisible() then return list end
	end
end

-- Le nom de la ligne de spécialisation : le nom de la spécialisation s'il est connu, sinon son numéro
function CLICK_ROW.SpecText()
	if not Z.db.clicksPerSpec then return L["Raccourcis de toutes mes spécialisations"] end
	-- (les raccourcis suivent le groupe de talents, Z:SpecGroup : sans nom, son numéro ; le second le dit toujours, les
	-- deux groupes peuvent avoir la même spécialisation)
	local name, group = Z:SpecName(), Z:SpecGroup()
	if name == "?" or name:find("^n° ") then return L["Raccourcis de la spécialisation %d"]:format(group) end
	if group > 1 then name = name .. " (" .. group .. ")" end
	return L["%s : raccourcis de cette spécialisation"]:format(name)
end

function RefreshClicks()
	local side = CLICK_ROW.VisibleSide()
	if side then side:Update() end
	if HOME.listBinds and HOME.listBinds:IsVisible() then HOME.listBinds:Update() end
	if clickList then
		local C = CLICK_ROW
		-- Clique ou le jeu gère les clics : la liste pâlit sous une phrase (elle reste utilisable)
		local external = Z.db.externalClicks
		clickList.ext:SetShown(external)
		for _, part in ipairs({ clickList.add, clickList.banner, clickList.list }) do part:SetAlpha(external and 0.4 or 1) end
		local top = external and 20 or 0
		clickList.add:ClearAllPoints()
		clickList.add:SetPoint("TOPLEFT", 0, -top)
		top = top + C.ADD_H + C.BANNER_GAP
		-- Nouveau sort sans raccourci : le plus ancien, sous le bouton « Ajouter », cadré d'or
		local banner = clickList.banner
		local spell = Z:NewSpells()[1]
		banner.spell = spell
		banner:SetShown(spell ~= nil)
		if spell then
			banner.icon:SetTexture(spell.icon)
			banner.text:SetText(L["Nouveau sort sans raccourci :"] .. " |cff" .. UI.Hex("text", banner.text) .. spell.name .. "|r")
			banner:ClearAllPoints()
			banner:SetPoint("TOPLEFT", 0, -top)
			top = top + C.BANNER_H + C.BANNER_GAP
		end
		clickList.list:ClearAllPoints()
		clickList.list:SetPoint("TOPLEFT", 0, -top)
		-- Une ligne par clic ou par touche, suivie d'une sous-ligne par variante (en JcJ, sur un tank, hors combat ; le sort
		-- d'ennemi a son côté, « Ennemis »)
		local bindings = Z:Bindings()
		local conflicts = Z.db.clickConflictAlert and Z:GameClickConflicts() or {}
		local lines = {}
		for _, binding in ipairs(bindings) do
			lines[#lines + 1] = { binding = binding }
			for _, kind in ipairs(Z.variantKinds) do
				local value = binding.variants and binding.variants[kind[1]]
				if value and kind[1] ~= "enemy" then lines[#lines + 1] = { binding = binding, variant = kind, value = value } end
			end
		end
		for i = #rows + 1, #lines do rows[i] = NewRow(i) end
		for i, row in ipairs(rows) do
			local line = lines[i]
			local binding = line and line.binding
			row.binding, row.variant = binding, line and line.variant
			row:SetShown(binding ~= nil)
			row.add:SetShown(line ~= nil and not line.variant and binding.value ~= Z.ENEMY_ONLY)
			local value = line and (line.variant and line.value or binding.value)
			if value and value ~= "" then
				row.spell.label:SetText(SpellText(value))
				HOME.SetBindIcon(row.spell.icon, value)
			elseif binding then
				row.spell.label:SetText("|cff" .. UI.Hex("dim", row.spell.label) .. L["Sort"] .. "|r")
			end
			local icon = value ~= nil and value ~= ""
			row.spell.spellID = icon and HOME.SpellID(value) or nil -- au survol : la bulle du sort du jeu, puis l'aide
			row.spell.icon:SetShown(icon)
			row.spell.edge:SetShown(icon)
			if icon then row.spell.label:SetPoint("LEFT", row.spell.icon, "RIGHT", 6, 0) else row.spell.label:SetPoint("LEFT", 0, 0) end
			local right = row.add -- le sort s'arrête avant ce qui le suit sur la ligne
			if line and line.variant then
				-- sous-ligne : la situation, en retrait et en gris, puis ce que lance la variante, et « × »
				row.sign:Hide()
				row.key.label:SetPoint("LEFT", 14, 0)
				row.key.label:SetText("|cff" .. UI.Hex("dim", row.key.label) .. L[line.variant[2]] .. "|r")
				row.key.tip = L[VARIANT_TIPS[line.variant[1]]]
				for _, toggle in ipairs(row.trinkets) do toggle:Hide() end
				row.count:Hide()
				row:SetAlpha(1)
				right = row.clear
				row.clear.tip = L["Retirer cette variante"]
			elseif binding then
				row.clear.tip = L[binding.variants and binding.variants.enemy and "Retirer ce raccourci, et son sort du côté « Ennemis »" or "Retirer ce raccourci"]
				row.sign:Show()
				row.sign:SetTexture(HOME.BINDS.ART .. (HOME.IsMouse(binding) and "SignSouris" or "SignClavier"))
				row.key.label:SetPoint("LEFT", 0, 0)
				-- en orange : le clic pour lancer du jeu prend aussi cette combinaison
				local game = binding.kind == "click" and conflicts[binding.key]
				-- (orange brûlé sur le parchemin du MMORPG, maquette 10m2)
				local text = Z:TriggerLabel(binding)
				if game then text = "|cff" .. (UI.Inked(row.key.label) and C.WARN_INK or C.WARN) .. text .. "|r" end
				row.key.label:SetText(text)
				row.key.tip = game and L["Le clic pour lancer du jeu lance aussi %s avec cette combinaison, et peut passer avant Lyorune. Changez l'un des deux : cliquez ici pour une autre combinaison, ou retirez-la dans le clic pour lancer du jeu."]:format(game)
					or L["Changer ce raccourci : cliquez, puis faites la nouvelle combinaison. S'il était déjà pris, les deux sorts sont échangés."]
				-- Statistiques de mes clics (réglage clickStats) : « 412 fois », ligne pâle si jamais utilisée
				local stats = Z.db.clickStats and not external and binding.value ~= ""
				local count = stats and Z:ClickCount(binding, binding.value) or 0
				row.count:SetShown(stats)
				row.count.label:SetText(L["%d fois"]:format(count))
				row.count.n = count
				if stats then right = row.count end
				row:SetAlpha((stats and count == 0) and C.UNUSED or 1)
				-- Bijoux : montrés si « Bijoux avec les sorts » est allumé, ou si la ligne a déjà un bijou
				local trinkets = Z.TakesTrinket(binding.value) and (Z.db.trinketButtons or (binding.trinkets or 0) > 0)
				for index = #row.trinkets, 1, -1 do
					local toggle = row.trinkets[index]
					local on = Z.MaskHas(binding.trinkets, index)
					toggle:SetShown(trinkets)
					toggle.icon:SetTexture(TrinketIcon(Z.TRINKET_SLOTS[index], on))
					toggle.icon:SetAlpha(on and 1 or 0.5)
					toggle.chosen:SetShown(on)
					if trinkets then
						toggle:ClearAllPoints()
						toggle:SetPoint("RIGHT", right, "LEFT", index == #row.trinkets and -C.GAP or -C.TRINKET_GAP, 0)
						right = toggle
					end
				end
			end
			if binding then
				row.spell:SetPoint("RIGHT", right, "LEFT", -C.GAP, 0)
			end
		end
		clickList.empty:SetShown(#bindings == 0)
		local height = math.max(1, #lines) * C.H
		clickList.list:SetHeight(height)
		Fit(clickList, top + height)
	end
	-- Spécialisation dont on voit les clics
	if specLine then
		specLine.label:SetText(CLICK_ROW.SpecText())
		specLine.help = L[Z.db.clicksPerSpec and "Chaque spécialisation a ses raccourcis ; ils changent tout seuls avec vos talents." or "Les mêmes raccourcis pour toutes vos spécialisations."]
		specLine.copy:SetShown(Z.db.clicksPerSpec)
	end
	CLICK_ROW.After()
end
-- Les bandes plus bas sur la page montrent mes sorts : elles suivent un raccourci changé (seulement à l'écran)
function CLICK_ROW.After()
	for _, band in ipairs(clickBands) do
		if band:IsVisible() then band:Update() end
	end
	if UpdateFoot then UpdateFoot() end -- un clic changé, même en combat
end
-- Appelé aussi par ApplyClicks : la liste suit les changements faits ailleurs (macros, partage), si elle est visible
Z.RefreshClicks = function()
	if homeBinds and homeBinds:IsVisible() then homeBinds:Update() end -- (fermé : redessiné à l'ouverture)
	if clickList and clickList:IsVisible() then RefreshClicks() -- « Annuler mes changements » suit aussi
		return
	end
	local side = CLICK_ROW.VisibleSide()
	if side then -- (la liste cachée se refait quand elle revient)
		side:Update()
		CLICK_ROW.After()
	elseif UpdateFoot then UpdateFoot() end
end

-- Prend une macro de Lyorune « en main », pour la déposer dans une barre de sorts
local function PickupBarMacro(icon)
	if not icon.macro or not Z.db.actionBarMacros then return end -- (partie coupée : la macro n'existe pas)
	if InCombatLockdown() then return Z:Print(L["impossible de modifier les macros en combat."]) end
	local index = GetMacroIndexByName(icon.macro.name)
	if index and index > 0 then
		PickupMacro(index)
	else
		Z:Print(L["cette macro n'existe pas encore : elle sera créée dans quelques secondes."])
	end
end

-- Liste des rangs d'un sort (clic droit sur son icône dans la fenêtre de choix) : « le plus haut », puis chaque
-- rang appris avec son niveau d'apprentissage et son coût en mana ; la bulle du jeu au survol donne ses chiffres.
local ranks
local function OpenRanks(icon)
	if not ranks then
		ranks = UI.Window("LyoruneRanks", "", 280, 120)
		ranks:SetFrameStrata("FULLSCREEN_DIALOG")
		tinsert(UISpecialFrames, "LyoruneRanks")
		UI.OnTop(ranks)
		ranks.rows = {}
		ranks.hint = UI.Label(ranks, 11, nil, "dim")
		ranks.hint:SetWidth(252)
		ranks.hint:SetJustifyH("LEFT")
		picker:HookScript("OnHide", function() ranks:Hide() end)
	end
	local spell = icon.spell
	local list, hidden = Z.RankChoices(spell)
	ranks.title:SetText(spell.name)
	for i, choice in ipairs(list) do
		local row = ranks.rows[i]
		if not row then
			row = UI.Button(ranks, "", 252, 22, function(self) picker.Choose(self.value) end)
			row:SetPoint("TOPLEFT", 14, -42 - (i - 1) * 25)
			row:HookScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetSpellByID(self.id)
				GameTooltip:Show()
			end)
			ranks.rows[i] = row
		end
		row.value, row.id = choice.value, choice.id
		row.label:SetText(i == 1 and "|cff" .. UI.Hex("accent", row.label) .. choice.text .. "|r" or choice.text)
		row:Show()
	end
	for i = #list + 1, #ranks.rows do ranks.rows[i]:Hide() end
	local height = 42 + #list * 25
	-- rangs cachés par le grimoire du jeu : on dit comment les voir
	ranks.hint:SetShown(hidden)
	if hidden then
		ranks.hint:ClearAllPoints()
		ranks.hint:SetPoint("TOPLEFT", 14, -height - 4)
		ranks.hint:SetText(L["Les autres rangs sont cachés par le grimoire du jeu : dans le menu des réglages du grimoire, cochez l'option qui montre tous les rangs, puis rouvrez cette liste."])
		height = height + 8 + ranks.hint:GetStringHeight()
	end
	ranks:SetHeight(height + 16)
	ranks:ClearAllPoints()
	ranks:SetPoint("TOPLEFT", picker, "TOPRIGHT", 4, 0)
	UI.Reopen(ranks) -- (même pendant son fondu de fermeture)
	UI.Lift(ranks)
end

-- Fenêtre de choix d'un sort : une icône par sort connu. onChoose(valeur) reçoit le choix.
-- spellsOnly : seulement les sorts (pour l'assistant de macro), sans « Cibler », « Menu » ni macros.
-- side = "enemy" : les sorts offensifs (variante « Sur un ennemi »), rangés par usage si ma classe a sa liste (Z:EnemyGroups)
local function OpenPicker(title, onChoose, spellsOnly, side)
	if not picker then
		picker = UI.Window("LyorunePicker", "", 372, 200)
		picker:SetFrameStrata("FULLSCREEN_DIALOG")
		tinsert(UISpecialFrames, "LyorunePicker")
		UI.OnTop(picker) -- Échap ferme seulement cette fenêtre, pas les options ni Mes macros
		picker.icons = {}
		local function Choose(value)
			picker.onChoose(value)
			picker:Hide()
			RefreshClicks()
		end
		picker.Choose = Choose
		picker.actions = CreateFrame("Frame", nil, picker)
		picker.actions:SetPoint("TOPLEFT", 14, -42)
		picker.actions:SetSize(344, 48)
		local target = UI.Button(picker.actions, L["Cibler"], 70, 22, function() Choose("@target") end)
		target:SetPoint("TOPLEFT")
		local menu = UI.Button(picker.actions, L["Menu du joueur"], 110, 22, function() Choose("@menu") end)
		menu:SetPoint("LEFT", target, "RIGHT", 6, 0)
		local none = UI.Button(picker.actions, L["Vider"], 60, 22, function() Choose(nil) end)
		none:SetPoint("LEFT", menu, "RIGHT", 6, 0)
		local macro = UI.Button(picker.actions, L["Mes macros..."], 92, 22, function()
			picker:Hide()
			Z:OpenMacros()
		end)
		macro:SetPoint("LEFT", none, "RIGHT", 6, 0)
		macro.label:SetJustifyH("CENTER")
		macro.tip = L["Plusieurs actions en un clic : écrivez vos macros une fois, posez-les sur autant de raccourcis que vous voulez."]
		local stop = UI.Button(picker.actions, L["Arrêter l'incantation"], 186, 22, function() Choose("@stop") end)
		stop:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 0, -4)
		stop.label:SetJustifyH("CENTER")
		stop.tip = L["Interrompt le sort en cours, par exemple un long soin devenu inutile."]
		local assist = UI.Button(picker.actions, L["Assister"], 92, 22, function() Choose("@assist") end)
		assist:SetPoint("LEFT", stop, "RIGHT", 6, 0)
		assist.label:SetJustifyH("CENTER")
		assist.tip = L["Prend la cible de ce joueur. Un clic sur la case du tank, et vous visez ce qu'il combat."]
		picker.assist = assist -- (côté allié seulement, comme la maquette : montré ou caché à chaque ouverture)
		picker.hint = UI.Text(picker, 11)
		picker.hint:SetPoint("BOTTOMLEFT", 14, 44)
		UI.Paint(picker.hint, "dim")
		picker.hint:SetText(L["Ou tapez le nom exact d'un sort, puis Entrée :"])
		picker.edit = UI.Edit(picker, 344, function(text)
			if text ~= "" then Choose(text) end
		end)
		picker.edit:SetPoint("BOTTOMLEFT", 14, 14)
	end

	if ranks then ranks:Hide() end -- (rangs d'un sort du choix d'avant : un clic dessus irait sur ce raccourci-ci)
	picker.onChoose = onChoose
	picker.title:SetText(title)
	picker.edit:SetText("")
	picker.actions:SetShown(not spellsOnly)

	-- Les sorts connus, puis les macros de ma bibliothèque
	local spells, macros = Z:KnownSpells(side), spellsOnly and {} or Z:GetMacros()
	local perRow, size = 10, 32
	-- left, columns : une rangée d'usage, à droite de son titre
	local function Place(index, slot, top, left, columns)
		left, columns = left or 14, columns or perRow
		local icon = picker.icons[index]
		if not icon then
			icon = CreateFrame("Button", nil, picker)
			icon:SetSize(size, size)
			icon.texture = icon:CreateTexture(nil, "ARTWORK")
			icon.texture:SetAllPoints()
			icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			icon.border = UI.Border(icon, 1)
			icon:SetScript("OnEnter", function(self)
				self.border:SetColor(unpack(UI.Palette(self).accent))
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				if self.spell then
					GameTooltip:SetSpellByID(self.spell.id)
					if Z.db.rankChoice and (self.spell.top or 0) > 1 then
						GameTooltip:AddLine(" ")
						GameTooltip:AddLine(L["Clic : le rang le plus haut. Clic droit : choisir un rang."], UI.accent[1], UI.accent[2], UI.accent[3], true)
						GameTooltip:Show()
					end
				else
					GameTooltip:SetText(self.macro.name, UI.accent[1], UI.accent[2], UI.accent[3])
					GameTooltip:AddLine(self.macro.body, 1, 1, 1)
				end
				GameTooltip:Show()
			end)
			icon:SetScript("OnLeave", function(self)
				self.border:SetColor(0, 0, 0)
				GameTooltip:Hide()
			end)
			icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			icon:SetScript("OnClick", function(self, mouse)
				-- clic droit sur un sort à plusieurs rangs : la liste des rangs ; sinon le rang le plus haut
				if mouse == "RightButton" and Z.db.rankChoice and self.spell and (self.spell.top or 0) > 1 then return OpenRanks(self) end
				picker.Choose(self.spell and self.spell.name or "@macro:" .. self.macro.name)
			end)
			-- chiffre du rang le plus haut, dans le coin : ce sort a plusieurs rangs (clic droit)
			icon.rank = UI.Text(icon, 10, "OUTLINE")
			icon.rank:SetPoint("BOTTOMRIGHT", -1, 2)
			picker.icons[index] = icon
		end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", left + ((slot - 1) % columns) * (size + 3), top - math.floor((slot - 1) / columns) * (size + 3))
		icon:Show()
		return icon
	end

	local top = spellsOnly and -74 or -100 -- 2e ligne d'actions : « Arrêter l'incantation »
	local function PlaceSpell(index, slot, spell, ...)
		local icon = Place(index, slot, top, ...)
		icon.spell, icon.macro = spell, nil
		icon.texture:SetTexture(spell.icon)
		icon.rank:SetText(Z.db.rankChoice and (spell.top or 0) > 1 and spell.top or "")
	end
	local groups = side == "enemy" and Z:EnemyGroups(spells) or nil
	picker.heads = picker.heads or {}
	for i = #(groups or {}) + 1, #picker.heads do picker.heads[i]:Hide() end
	if groups then
		local left, columns, index = 142, 6, 0
		for i, group in ipairs(groups) do
			local head = picker.heads[i]
			if not head then
				head = UI.Text(picker, 11)
				head:SetSize(left - 20, size)
				head:SetJustifyH("LEFT")
				head:SetWordWrap(false)
				UI.Paint(head, "accent")
				picker.heads[i] = head
			end
			head:SetPoint("TOPLEFT", 14, top)
			head:SetText(L[group[1]])
			head:Show()
			for slot, spell in ipairs(group[2]) do
				index = index + 1
				PlaceSpell(index, slot, spell, left, columns)
			end
			top = top - math.ceil(#group[2] / columns) * (size + 3) - 3
		end
	else
		for i, spell in ipairs(spells) do PlaceSpell(i, i, spell) end
		top = top - math.ceil(#spells / perRow) * (size + 3)
	end

	if not picker.macroHead then
		picker.macroHead = UI.Text(picker, 11)
		UI.Paint(picker.macroHead, "accent")
		picker.macroHead:SetText(L["Mes macros :"])
	end
	local shown = math.min(#macros, 40)
	picker.macroHead:SetShown(shown > 0)
	if shown > 0 then
		picker.macroHead:ClearAllPoints()
		picker.macroHead:SetPoint("TOPLEFT", 14, top - 6)
		top = top - 24
		for i = 1, shown do
			local icon = Place(#spells + i, i, top)
			icon.spell, icon.macro = nil, macros[i]
			icon.texture:SetTexture(Z:MacroIcon(macros[i].body))
			icon.rank:SetText("")
		end
		top = top - math.ceil(shown / perRow) * (size + 3)
	end
	for i = #spells + shown + 1, #picker.icons do picker.icons[i]:Hide() end

	picker:SetHeight(-top + 72)
	picker:ClearAllPoints()
	picker:SetPoint("CENTER", (spellsOnly or not window) and UIParent or window, "CENTER")
	if picker.assist then picker.assist:SetShown(side ~= "enemy") end -- (Assister : côté allié, comme la maquette)
	UI.Reopen(picker)
	UI.Lift(picker) -- déjà ouverte : repasse au-dessus
	return picker
end
Z.OpenPicker = OpenPicker

-- Une case de clic accepte un sort glissé du grimoire, une macro glissée de /macro ou de ma bibliothèque
-- can (facultatif) : fausse, rien n'est pris et le sort reste sous la souris
local function Droppable(button, setValue, can)
	button.dropValue = setValue
	button:SetScript("OnReceiveDrag", function()
		if can and not can() then return end
		local value = Z:TakeCursor()
		if value then
			setValue(value)
			RefreshClicks()
		end
	end)
end

-- Attend le prochain raccourci, à la souris ou au clavier, et le renvoie à onTrigger({ kind, key }) :
--   un bouton de souris de 1 à 5 sur ce bouton-ci   -> un clic   ("ctrl-shift-1")
--   un bouton à partir du 6e, la molette, une touche -> une touche au survol ("CTRL-SHIFT-F", "BUTTON6")
-- Alt, Ctrl et Maj seuls ne font qu'attendre la suite ; Échap annule.
local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }
local MOUSE_CLICKS = { LeftButton = "1", RightButton = "2", MiddleButton = "3", Button4 = "4", Button5 = "5" }

local function CaptureTrigger(button, onTrigger)
	local function Finish(trigger)
		button.capturing = nil
		button.ignoreUntil = GetTime() + 0.3 -- le relâchement du clic capturé ne relance pas l'attente
		button:EnableKeyboard(false)
		button:EnableMouseWheel(false)
		button:SetScript("OnKeyDown", nil)
		button:SetScript("OnMouseWheel", nil)
		button:SetScript("OnMouseDown", nil)
		if button.idle then button.label:SetText(button.idle) end
		RefreshClicks()
		if trigger then onTrigger(trigger) end
	end
	local function Upper()
		return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
	end
	-- Bouton caché pendant l'attente (autre chapitre, croix, options effacées) : l'attente est annulée et le
	-- clavier rendu, sinon la première touche tapée au retour deviendrait le raccourci
	button.cancelCapture = function() Finish(nil) end
	if not button.captureHooked then
		button.captureHooked = true
		button:HookScript("OnHide", function(self)
			if self.capturing then self.cancelCapture() end
		end)
	end
	button.capturing = true
	button.label:SetText("|cff" .. UI.Hex("accent", button.label) .. L["Cliquez ici ou appuyez sur une touche..."] .. "|r")
	button:EnableKeyboard(true)
	button:EnableMouseWheel(true)
	button:SetScript("OnKeyDown", function(_, key)
		if MODIFIER_KEYS[key] then return end
		if key == "ESCAPE" then return Finish(nil) end
		local full = Upper() .. key
		Finish(Z.ValidKey(full) and { kind = "key", key = full } or nil)
	end)
	button:SetScript("OnMouseWheel", function(_, delta)
		Finish({ kind = "key", key = Upper() .. (delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") })
	end)
	button:SetScript("OnMouseDown", function(_, mouse)
		local click = MOUSE_CLICKS[mouse]
		if click then return Finish({ kind = "click", key = Upper():lower() .. click }) end
		local number = mouse and mouse:match("^Button(%d+)$") -- boutons supplémentaires des souris MMO
		if number then Finish({ kind = "key", key = Upper() .. "BUTTON" .. number }) end
	end)
end

-- Ouvre la fenêtre de choix pour un raccourci ; « value » est posé directement s'il est donné
local function ChooseAction(trigger, value)
	if value then
		Z:SetBinding(trigger, value)
		return RefreshClicks()
	end
	OpenPicker(Z:TriggerLabel(trigger), function(chosen) Z:SetBinding(trigger, chosen) end)
end

local function Trigger(row)
	return { kind = row.binding.kind, key = row.binding.key }
end

-- Ouvre la fenêtre de choix pour la variante « kind » d'un raccourci ; « value » est posé directement s'il est donné.
-- Sur un ennemi : les sorts offensifs ; hors combat : un sort seulement (une macro ne peut pas en lancer une autre).
local function ChooseVariant(trigger, kind, value)
	if value then
		if not Z.ValidVariant(kind[1], value) then return Z:Print(L["hors combat : un sort seulement, pas de macro."]) end
		Z:SetVariant(trigger, kind[1], value)
		return RefreshClicks()
	end
	OpenPicker(Z:TriggerLabel(trigger) .. " : " .. Z.MidSentence(L[kind[2]]), function(chosen)
		if chosen == nil or Z.ValidVariant(kind[1], chosen) then Z:SetVariant(trigger, kind[1], chosen) end
	end, kind[1] == "ooc", (kind[1] == "enemy" or kind[1] == "charm") and "enemy" or nil)
end

-- Le « + » d'une ligne : la liste des variantes qu'elle n'a pas encore (menu du jeu ; sans lui, la première)
local function AddVariant(row)
	local trigger, have = Trigger(row), row.binding.variants or {}
	local missing = {}
	for _, kind in ipairs(Z.variantKinds) do
		local onPlayer = kind[1] == "ooc" or kind[1] == "tank" -- hors combat, sur un tank : un raccourci qui lance un sort
		if kind[1] ~= "enemy" and not have[kind[1]] and (not onPlayer or Z.TakesTrinket(row.binding.value)) then missing[#missing + 1] = kind end
	end
	if #missing == 0 then return end
	if not (MenuUtil and MenuUtil.CreateContextMenu) or #missing == 1 then return ChooseVariant(trigger, missing[1]) end
	MenuUtil.CreateContextMenu(row.add, function(_, root)
		root:CreateTitle(L["Ajouter une variante"])
		for _, kind in ipairs(missing) do
			root:CreateButton(L[kind[2]], function() ChooseVariant(trigger, kind) end)
		end
	end)
end

-- Une ligne de raccourci : déclencheur, sort, bijoux, retirer
function NewRow(i)
	local C = CLICK_ROW
	local width = clickList.width
	local row = CreateFrame("Frame", nil, clickList.list)
	row:SetSize(width, C.H)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * C.H)
	-- survol de la ligne entière (maquette : .cl:hover), suivi par la ligne et chacun de ses boutons
	row.hl = UI.Paint(UI.Tex(row, "BACKGROUND"), "text", C.HOVER)
	row.hl:SetPoint("TOPLEFT", -C.PAD, 0)
	row.hl:SetPoint("BOTTOMRIGHT", C.PAD, 0)
	row.hl:Hide()
	local function Hover() row.hl:SetShown(row:IsMouseOver()) end
	row:EnableMouse(true)
	row:SetScript("OnEnter", Hover)
	row:SetScript("OnLeave", Hover)
	-- petite souris ou petit clavier : ce qui fait le raccourci
	row.sign = row:CreateTexture(nil, "ARTWORK")
	row.sign:SetSize(18, 14)
	row.sign:SetPoint("LEFT", 2, 0)
	row.sign:SetTexCoord(0, 36 / 64, 0, 28 / 32)
	UI.Paint(row.sign, "dim", 0.8)
	row.key = UI.Flat(row, C.KEY_W, C.H, function(self)
		if self.capturing or GetTime() < (self.ignoreUntil or 0) or not row.binding or row.variant then return end
		local from = Trigger(row)
		CaptureTrigger(self, function(to)
			Z:MoveBinding(from, to)
			RefreshClicks()
		end)
	end)
	row.key:SetPoint("LEFT", C.SIGN_W + C.GAP, 0)
	row.key.tip = L["Changer ce raccourci : cliquez, puis faites la nouvelle combinaison. S'il était déjà pris, les deux sorts sont échangés."]
	-- « × » retirer, « + » ajouter une variante (en JcJ, sur un tank, hors combat) : gris, or au survol
	local function Mark(text, onClick)
		local b = UI.Flat(row, C.X_W, C.H, onClick)
		b.label:SetJustifyH("CENTER")
		b.label:SetText(text)
		UI.Paint(b.label, "dim", 0.8)
		b:HookScript("OnEnter", function(self) UI.Paint(self.label, "accent") end)
		b:HookScript("OnLeave", function(self) UI.Paint(self.label, "dim", 0.8) end)
		return b
	end
	row.clear = Mark("×", function()
		if not row.binding then return end
		if row.variant then Z:SetVariant(Trigger(row), row.variant[1], nil) else Z:SetBinding(Trigger(row), nil) end
		RefreshClicks()
	end)
	row.clear:SetPoint("RIGHT")
	row.clear.tip = L["Retirer ce raccourci"]
	row.add = Mark("+", function()
		if row.binding and not row.variant then AddVariant(row) end
	end)
	row.add:SetPoint("RIGHT", row.clear, "LEFT", -C.GAP, 0)
	row.add.tip = L["Ajouter une variante : un autre sort en champ de bataille, sur un tank ou hors combat."]
	-- Nombre d'utilisations (statistiques de mes clics) : « 412 fois », caché sans le réglage
	row.count = CreateFrame("Frame", nil, row)
	row.count:SetSize(C.COUNT_W, C.H)
	row.count:SetPoint("RIGHT", row.add, "LEFT", -C.GAP, 0)
	row.count.label = UI.Label(row.count, 10.5)
	UI.Paint(row.count.label, "dim", 0.8)
	row.count.label:SetAllPoints()
	row.count.label:SetJustifyH("RIGHT")
	row.count:SetScript("OnEnter", function(self)
		Hover()
		local since = Z:ClickStatsSince()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Utilisé %d fois"]:format(self.n or 0), 1, 1, 1)
		if since then GameTooltip:AddLine(L["Depuis le %s"]:format(date(L["%d/%m/%Y"], since)), 0.6, 0.64, 0.7) end
		GameTooltip:AddLine(L["Chaque clic compte, même si le sort échoue (hors de portée, en recharge)."], 0.6, 0.64, 0.7, true)
		GameTooltip:Show()
	end)
	row.count:SetScript("OnLeave", function() Hover() GameTooltip:Hide() end)
	row.count:Hide()
	-- Bijou 1 (emplacement 13) et bijou 2 (emplacement 14), utilisés juste avant le sort : deux carrés de 16 points,
	-- pâles, pleins et cerclés d'or quand le bijou est choisi
	row.trinkets = {}
	for index, slot in ipairs(Z.TRINKET_SLOTS) do
		local toggle = UI.Flat(row, C.TRINKET, C.TRINKET, function()
			if row.binding then Z:ToggleTrinket(Trigger(row), index) RefreshClicks() end
		end)
		toggle.icon = toggle:CreateTexture(nil, "ARTWORK")
		toggle.icon:SetAllPoints()
		toggle.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		UI.Border(toggle, 1) -- (noir)
		toggle.chosen = UI.Paint(UI.Border(toggle, 1, 1), "gold")
		toggle.chosen:Hide()
		toggle.tip = L["Bijou %d (emplacement %d) : utilisé juste avant le sort, sur un joueur vivant. Cliquez pour l'ajouter ou le retirer."]:format(index, slot)
		row.trinkets[index] = toggle
	end
	-- Le sort : son icône (12 points, bord noir) et son nom ; un clic le change, un sort glissé dessus est posé
	row.spell = UI.Flat(row, 100, C.H, function() -- largeur : RefreshClicks
		if not row.binding then return end
		-- un sort ou une macro tenu sous la souris est posé directement
		if row.variant then return ChooseVariant(Trigger(row), row.variant, Z:TakeCursor()) end
		ChooseAction(Trigger(row), Z:TakeCursor())
	end)
	row.spell:SetPoint("LEFT", row.key, "RIGHT", C.GAP, 0)
	row.spell.icon = row.spell:CreateTexture(nil, "ARTWORK")
	row.spell.icon:SetSize(12, 12)
	row.spell.icon:SetPoint("LEFT", 1, 0)
	row.spell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local edge = UI.Border(row.spell, 1)
	edge:ClearAllPoints()
	edge:SetPoint("TOPLEFT", row.spell.icon, "TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", row.spell.icon, "BOTTOMRIGHT", 1, -1)
	row.spell.edge = edge
	row.spell.label:ClearAllPoints()
	row.spell.label:SetPoint("LEFT", row.spell.icon, "RIGHT", 6, 0)
	row.spell.label:SetPoint("RIGHT")
	row.spell.tip = L["Changer le sort de ce raccourci ; un sort glissé du grimoire sur la ligne est posé."]
	Droppable(row.spell, function(value)
		if row.variant then
			if row.binding and Z.ValidVariant(row.variant[1], value) then Z:SetVariant(Trigger(row), row.variant[1], value) end
		elseif row.binding then
			Z:SetBinding(Trigger(row), value)
		end
	end)
	local function Hook(child)
		child:HookScript("OnEnter", Hover)
		child:HookScript("OnLeave", Hover)
	end
	for _, child in ipairs({ row.key, row.spell, row.add, row.clear }) do Hook(child) end
	for _, toggle in ipairs(row.trinkets) do Hook(toggle) end
	Explain(row, L["Mes raccourcis"], C.HELP)
	return row
end

-- Spécialisation dont on voit les raccourcis (« Restauration : raccourcis de cette spécialisation »), et copie
-- depuis l'autre ; sans « Raccourcis par spécialisation », les mêmes partout
local function SpecLine(page, width)
	specLine = CreateFrame("Frame", nil, page)
	specLine:SetSize(width, 24)
	specLine.label = UI.Label(specLine, 12, nil, "accent")
	specLine.label:SetPoint("LEFT")
	specLine.label:SetJustifyH("LEFT")
	specLine.label:SetWordWrap(false)
	specLine.copy = UI.FitButton(UI.Button(specLine, L["Copier l'autre spécialisation"], 140, 22, function()
		Z:CopyOtherSpec()
		RefreshClicks()
	end))
	specLine.copy:SetPoint("RIGHT")
	specLine.copy.label:SetJustifyH("CENTER")
	specLine.label:SetPoint("RIGHT", specLine.copy, "LEFT", -8, 0)
	specLine.copy.tip = L["Remplace les raccourcis de cette spécialisation par ceux de l'autre."]
	specLine.Update = function() RefreshClicks() end
	specLine:SetScript("OnShow", specLine.Update)
	Explain(specLine, L["Spécialisation"], nil) -- (son aide suit le réglage, RefreshClicks)
	return specLine
end

-- « Mes raccourcis sur » (maquette du ciblage : secSides) : le côté que l'on règle, mes alliés (les lignes de toujours)
-- un allié sous Contrôle mental, ou un ennemi. Un seul côté à l'écran ; le jeu, lui, choisit au clic.
CLICK_ROW.side = "ALLY"
CLICK_ROW.SIDES = { { "ALLY", "Alliés", { 0.247, 0.725, 0.314 } }, { "CHARM", "Allié contrôlé", { 0.545, 0.247, 0.839 } },
	{ "ENEMY", "Ennemis", { 0.753, 0.224, 0.169 } } }
CLICK_ROW.SIDES_HELP = "Les mêmes clics et les mêmes touches, trois côtés à régler : vos soins sur les alliés, ce que vous lancez sur un allié qui vous attaque sous Contrôle mental, et vos sorts sur un ennemi."
function CLICK_ROW.OnAlly() return CLICK_ROW.side == "ALLY" end
function CLICK_ROW.OnCharm() return CLICK_ROW.side == "CHARM" end
function CLICK_ROW.OnEnemy() return CLICK_ROW.side == "ENEMY" end
function CLICK_ROW.SetSide(side)
	if CLICK_ROW.side == side then return end
	CLICK_ROW.side = side
	local bar = CLICK_ROW.sides
	if not bar then return end
	bar:Update()
	if bar.Relayout then bar.Relayout() end -- (les lignes de l'autre côté se cachent)
	if not bar:IsVisible() then RefreshClicks() end -- (à l'écran, la liste s'est refaite en paraissant)
end
function CLICK_ROW.ShowAlly() CLICK_ROW.SetSide("ALLY") end
function CLICK_ROW.ShowCharm() CLICK_ROW.SetSide("CHARM") end
function CLICK_ROW.ShowEnemy() CLICK_ROW.SetSide("ENEMY") end
function CLICK_ROW.Sides(page, width)
	local list = {}
	for i, side in ipairs(CLICK_ROW.SIDES) do list[i] = { side[1], L[side[2]] } end
	local bar = UI.Segmented(page, L["Mes raccourcis sur"], list, function() return CLICK_ROW.side end, CLICK_ROW.SetSide)
	bar:SetWidth(width)
	-- une pastille de couleur devant chaque nom
	local x = 2
	for i, b in ipairs(bar.segments) do
		local rgb = CLICK_ROW.SIDES[i][3]
		b.dot = UI.Tex(b, "OVERLAY", rgb[1], rgb[2], rgb[3], 1)
		b.dot:SetSize(8, 8)
		b.dot:SetPoint("LEFT", 8, 0)
		b:SetWidth(b:GetWidth() + 14)
		b.label:ClearAllPoints()
		b.label:SetPoint("LEFT", 20, 0)
		b.label:SetPoint("RIGHT", -6, 0)
		b:ClearAllPoints()
		b:SetPoint("LEFT", bar.strip, "LEFT", x, 0)
		x = x + b:GetWidth() + 2
	end
	bar.strip:SetWidth(x)
	CLICK_ROW.sides = bar
	Register(page, L["Mes raccourcis sur"], bar, L[CLICK_ROW.SIDES_HELP])
	Explain(bar, L["Mes raccourcis sur"], CLICK_ROW.SIDES_HELP)
	return bar
end

-- Côtés « Allié contrôlé » et « Ennemis » : une ligne par raccourci, ce qu'il lance de ce côté, ce qu'il lance sur un
-- allié (en pâle), et « × ». side : kind (la variante écrite, son nom), Free (peut-on choisir ?), Cast (ce qui part),
-- help, name (bulle de la ligne) ; offer : le bandeau « Aussi sur un ennemi » et le bouton du raccourci réservé.
-- Allié contrôlé : on ne choisit un sort qu'avec « Mes sorts choisis » ; sinon les lignes, pâles, disent ce qui part.
CLICK_ROW.CHARM_HELP = "Ce que ce raccourci lance sur la case du groupe d'un allié sous Contrôle mental. Pour le changer, choisissez « Mes sorts choisis » au-dessus : un clic sur le sort le change, « × » le retire, et sans sort rien ne part."
CLICK_ROW.ENEMY_HELP = "Ce que ce raccourci lance sur une case qui montre un ennemi (Cible, Focalisation, allié contrôlé réglé « Comme un ennemi »). Un clic sur le sort le change, « × » le retire. Le jeu choisit au moment du clic, en combat aussi."
CLICK_ROW.ONLY_HELP = "Cliquez, puis faites la combinaison voulue sur ce bouton, et choisissez le sort. Ce clic ou cette touche ne lance rien sur un allié. Combinaison déjà prise : son sort d'allié reste, seul celui d'ennemi change."
CLICK_ROW.BOTH_HELP = "Ce sort aide un allié et agit aussi sur un ennemi. Lyorune le propose une fois, il ne le pose jamais seul."
function CLICK_ROW.CharmList(page, width)
	return CLICK_ROW.SideList(page, width, { kind = { "charm", "Allié contrôlé" }, help = CLICK_ROW.CHARM_HELP,
		Free = function() return Z.db.charmMode == "OWN" end, Cast = Z.CharmCast })
end
function CLICK_ROW.EnemyList(page, width)
	return CLICK_ROW.SideList(page, width, { kind = { "enemy", "Sur un ennemi" }, help = CLICK_ROW.ENEMY_HELP, offer = true,
		Free = function() return true end, Cast = Z.EnemyCast })
end
-- « Aussi sur un ennemi » : un bandeau cadré d'or, « Le poser aussi ici » et « × » (une seule fois par sort)
function CLICK_ROW.BothBanner(box, width)
	local C = CLICK_ROW
	local banner = CreateFrame("Frame", nil, box)
	banner:SetSize(width, C.BANNER_H)
	UI.Paint(UI.Border(banner, 1), "gold")
	banner.dismiss = UI.Flat(banner, C.X_W, 24, function()
		if banner.binding then Z:AnswerBothSides(banner.binding, banner.spell, false) RefreshClicks() end
	end)
	banner.dismiss:SetPoint("RIGHT", -4, 0)
	banner.dismiss.label:SetJustifyH("CENTER")
	banner.dismiss.label:SetText("×")
	UI.Paint(banner.dismiss.label, "dim", 0.8)
	banner.dismiss.tip = L["Ne plus proposer ce sort."]
	banner.accept = UI.FitButton(UI.Button(banner, L["Le poser aussi ici"], 110, 24, function()
		if banner.binding then Z:AnswerBothSides(banner.binding, banner.spell, true) RefreshClicks() end
	end))
	banner.accept:SetPoint("RIGHT", banner.dismiss, "LEFT", -2, 0)
	banner.accept.label:SetJustifyH("CENTER")
	banner.text = UI.Label(banner, 11.5, nil, "dim")
	banner.text:SetPoint("LEFT", 9, 0)
	banner.text:SetPoint("RIGHT", banner.accept, "LEFT", -6, 0)
	banner.text:SetJustifyH("LEFT")
	banner.text:SetWordWrap(false)
	banner:Hide()
	Explain(banner, L["Aussi sur un ennemi"], C.BOTH_HELP)
	return banner
end
-- « + Raccourci réservé aux ennemis » : la combinaison, puis le sort ; déjà prise, elle garde son sort d'allié
function CLICK_ROW.OnlyButton(page, box, width, kind)
	local C = CLICK_ROW
	local only = UI.Button(box, "", width, C.ADD_H, function(self)
		if self.capturing or GetTime() < (self.ignoreUntil or 0) then return end
		CaptureTrigger(self, function(trigger)
			OpenPicker(Z:TriggerLabel(trigger) .. " : " .. Z.MidSentence(L[kind[2]]), function(value)
				if not Z.ValidVariant(kind[1], value) then return end
				if (Z:GetBinding(trigger) or "") == "" then Z:SetBinding(trigger, Z.ENEMY_ONLY, true) end
				Z:SetVariant(trigger, kind[1], value)
			end, false, "enemy")
		end)
	end)
	only.idle = "+ " .. L["Raccourci réservé aux ennemis"]
	only.label:SetText(only.idle)
	only.label:SetJustifyH("CENTER")
	only.tip = L[C.ONLY_HELP]
	Register(page, L["Raccourci réservé aux ennemis"], only, L[C.ONLY_HELP])
	return only
end
function CLICK_ROW.SideList(page, width, side)
	local C, ALLY_W, kind, Free = CLICK_ROW, 170, side.kind, side.Free
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, C.H)
	box.sideRows = {}
	-- Clique ou le jeu gère les clics : la même phrase qu'au-dessus de la liste des alliés
	box.ext = UI.Label(box, 11, nil, "dim")
	box.ext:SetPoint("TOPLEFT", 0, -2)
	box.ext:SetWidth(width)
	box.ext:SetJustifyH("LEFT")
	box.ext:SetWordWrap(false)
	box.ext:SetText(L["Coupés : Clique ou le jeu gère les clics (« Lancement du sort », plus bas)."])
	if side.offer then
		box.both = C.BothBanner(box, width)
		box.only = C.OnlyButton(page, box, width, kind)
	end
	local function Row(i)
		local row = CreateFrame("Frame", nil, box)
		row:SetSize(width, C.H)
		row.trigger = UI.Label(row, 12)
		row.trigger:SetPoint("LEFT", C.SIGN_W + C.GAP, 0)
		row.trigger:SetWidth(C.KEY_W)
		row.trigger:SetJustifyH("LEFT")
		row.trigger:SetWordWrap(false)
		row.clear = UI.Flat(row, C.X_W, C.H, function()
			if row.binding and Free() then Z:SetVariant(Trigger(row), kind[1], nil) RefreshClicks() end
		end)
		row.clear.label:SetJustifyH("CENTER")
		row.clear.label:SetText("×")
		UI.Paint(row.clear.label, "dim", 0.8)
		row.clear:SetPoint("RIGHT")
		row.clear.tip = L["Retirer cette variante"]
		row.ally = UI.Label(row, 11, nil, "dim")
		row.ally:SetPoint("RIGHT", row.clear, "LEFT", -C.GAP, 0)
		row.ally:SetWidth(ALLY_W)
		row.ally:SetJustifyH("LEFT")
		row.ally:SetWordWrap(false)
		row.spell = UI.Flat(row, 100, C.H, function()
			if row.binding and Free() then ChooseVariant(Trigger(row), kind, Z:TakeCursor()) end
		end)
		row.spell:SetPoint("LEFT", row.trigger, "RIGHT", C.GAP, 0)
		row.spell:SetPoint("RIGHT", row.ally, "LEFT", -C.GAP, 0)
		row.spell.icon = row.spell:CreateTexture(nil, "ARTWORK")
		row.spell.icon:SetSize(12, 12)
		row.spell.icon:SetPoint("LEFT", 1, 0)
		row.spell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.spell.label:ClearAllPoints()
		row.spell.label:SetPoint("RIGHT")
		row.spell.label:SetJustifyH("LEFT")
		row.spell.label:SetWordWrap(false)
		Droppable(row.spell, function(value)
			if row.binding and Free() then Z:SetVariant(Trigger(row), kind[1], value) end
		end, function() return row.binding ~= nil and Free() end)
		Explain(row, L[kind[2]], side.help)
		return row
	end
	box.Update = function(self)
		local bindings, free = {}, Free()
		local external = Z.db.externalClicks
		local top, alpha = external and 20 or 0, (free and not external) and 1 or DIMMED
		self.ext:SetShown(external)
		if self.both then
			local both, name
			if not external then both, name = Z:BothSidesSpell() end
			self.both.binding, self.both.spell = both, name
			self.both:SetShown(both ~= nil)
			if both then
				self.both.text:SetText(L["%s : « %s » marche aussi sur un ennemi."]:format(Z:TriggerLabel(both), "|cff" .. UI.Hex("text", self.both.text) .. name .. "|r"))
				self.both:SetPoint("TOPLEFT", 0, -top)
				top = top + C.BANNER_H + C.BANNER_GAP
			end
		end
		for _, binding in ipairs(Z:Bindings()) do
			if binding.value ~= "" then bindings[#bindings + 1] = binding end
		end
		for i = 1, math.max(#bindings, #self.sideRows) do
			local row, binding = self.sideRows[i], bindings[i]
			if not row then
				row = Row(i)
				self.sideRows[i] = row
			end
			row.binding = binding
			row:SetShown(binding ~= nil)
			row:SetPoint("TOPLEFT", 0, -top - (i - 1) * C.H)
			row:SetAlpha(alpha)
			if binding then
				local cast, bar = side.Cast(binding.value, binding.variants, binding.kind == "key")
				row.trigger:SetText(Z:TriggerLabel(binding))
				row.ally:SetText(binding.value == Z.ENEMY_ONLY and Z:ActionText(binding.value) or L["allié : %s"]:format(Z:ActionText(binding.value)))
				row.spell.label:SetText(cast and SpellText(cast) or "|cff" .. UI.Hex("dim", row.spell.label) .. L[bar and "Ma barre d'action" or "Ne lance rien"] .. "|r")
				row.spell.icon:SetShown(cast ~= nil)
				if cast then HOME.SetBindIcon(row.spell.icon, cast) end
				row.spell.label:SetPoint("LEFT", cast and 19 or 0, 0)
				row.spell.spellID = cast and HOME.SpellID(cast) or nil
				row.spell.tip = free and L["Changer le sort de ce raccourci ; un sort glissé du grimoire sur la ligne est posé."] or nil
				row.clear:SetShown(free and binding.variants ~= nil and binding.variants[kind[1]] ~= nil)
			end
		end
		top = top + math.max(1, #bindings) * C.H
		if self.only then
			self.only:SetAlpha(external and DIMMED or 1)
			self.only:SetPoint("TOPLEFT", 0, -top - C.BANNER_GAP)
			top = top + C.BANNER_GAP + C.ADD_H
		end
		Fit(self, top)
	end
	box:SetScript("OnShow", box.Update)
	C.sideLists[kind[1]] = box
	box:Update()
	return box
end

-- Mes raccourcis : « Ajouter », le nouveau sort sans raccourci, puis une ligne par raccourci
local function ClickList(page, width)
	local C = CLICK_ROW
	clickList = CreateFrame("Frame", nil, page)
	clickList:SetSize(width, 64)
	clickList.width = width

	-- Clique ou le jeu gère les clics : une phrase au-dessus de la liste pâlie
	clickList.ext = UI.Label(clickList, 11, nil, "dim")
	clickList.ext:SetPoint("TOPLEFT", 0, -2)
	clickList.ext:SetWidth(width)
	clickList.ext:SetJustifyH("LEFT")
	clickList.ext:SetWordWrap(false)
	clickList.ext:SetText(L["Coupés : Clique ou le jeu gère les clics (« Lancement du sort », plus bas)."])
	clickList.ext:Hide()

	-- Ajouter : on clique sur le bouton, puis on fait la combinaison voulue (clic, touche ou molette)
	local add = UI.Button(clickList, "", width, C.ADD_H, function(self)
		local preset = self.preset
		self.preset = nil -- (lu avant le refus : un sort proposé ne reste jamais pour un « Ajouter » suivant)
		if self.capturing or GetTime() < (self.ignoreUntil or 0) then return end
		CaptureTrigger(self, function(trigger) ChooseAction(trigger, preset) end)
	end)
	add.idle = "+ " .. L["Ajouter un clic ou une touche"]
	add.label:SetText(add.idle)
	add.label:SetJustifyH("CENTER")
	add.tip = L["Cliquez, puis faites la combinaison voulue sur ce bouton : un clic (avec Alt, Ctrl, Maj...), une touche du clavier, un bouton de souris supplémentaire ou la molette. Échap : annuler."]
	add:SetPoint("TOPLEFT")
	Register(page, L["Ajouter un clic ou une touche"], add, L[C.HELP])
	Register(page, L["Touches au survol"], add)
	clickList.add = add

	-- Nouveau sort appris, sans aucun raccourci (option « newSpellAlert ») : bandeau cadré d'or, l'icône, le nom,
	-- « Attribuer » (24 de haut) et « × » pour ne plus le proposer
	local banner = CreateFrame("Frame", nil, clickList)
	banner:SetSize(width, C.BANNER_H)
	UI.Paint(UI.Border(banner, 1), "gold")
	banner.icon = banner:CreateTexture(nil, "ARTWORK")
	banner.icon:SetSize(12, 12)
	banner.icon:SetPoint("LEFT", 9, 0)
	banner.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local edge = UI.Border(banner, 1)
	edge:ClearAllPoints()
	edge:SetPoint("TOPLEFT", banner.icon, "TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", banner.icon, "BOTTOMRIGHT", 1, -1)
	banner.text = UI.Label(banner, 11.5, nil, "dim")
	banner.text:SetPoint("LEFT", banner.icon, "RIGHT", 8, 0)
	banner.text:SetPoint("RIGHT", -120, 0)
	banner.text:SetJustifyH("LEFT")
	banner.text:SetWordWrap(false)
	banner.dismiss = UI.Flat(banner, C.X_W, 24, function()
		if banner.spell then Z:DismissNewSpell(banner.spell.name) end
	end)
	banner.dismiss:SetPoint("RIGHT", -4, 0)
	banner.dismiss.label:SetJustifyH("CENTER")
	banner.dismiss.label:SetText("×")
	UI.Paint(banner.dismiss.label, "dim", 0.8)
	banner.dismiss.tip = L["Ne plus proposer ce sort."]
	banner.assign = UI.FitButton(UI.Button(banner, L["Attribuer"], 74, 24, function()
		if not banner.spell then return end
		add.preset = banner.spell.name
		add:GetScript("OnClick")(add, "LeftButton")
	end))
	banner.assign:SetPoint("RIGHT", banner.dismiss, "LEFT", -2, 0)
	banner.assign.label:SetJustifyH("CENTER")
	banner.assign.tip = L["Puis, sur le bouton « Ajouter », faites le clic ou la touche qui lancera ce sort."]
	-- au survol du bandeau (pas de ses boutons) : la bulle du sort du jeu
	banner:HookScript("OnEnter", function(self)
		if not (self.spell and self.spell.id) then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetSpellByID(self.spell.id)
		GameTooltip:Show()
	end)
	banner:HookScript("OnLeave", function(self) if GameTooltip:GetOwner() == self then GameTooltip:Hide() end end)
	banner:Hide()
	clickList.banner = banner
	Explain(banner, L["Nouveau sort sans raccourci"], "Quand vous apprenez un sort utilisable sur un allié qui n'a ni clic ni touche : un message, et ce bandeau avec « Attribuer ».")

	-- La liste : toutes les lignes, la page défile
	clickList.list = CreateFrame("Frame", nil, clickList)
	clickList.list:SetSize(width, C.H)
	clickList.list:SetPoint("TOPLEFT", 0, -36)
	local empty = UI.Label(clickList.list, 11, nil, "dim")
	empty:SetPoint("TOPLEFT", 4, -6)
	empty:SetWidth(width - 8)
	empty:SetJustifyH("LEFT")
	empty:SetText(L["Aucun raccourci pour l'instant : cliquez sur « Ajouter », puis faites un clic ou appuyez sur une touche."])
	clickList.empty = empty

	clickList.Update = function()
		Z:CheckNewSpells()
		RefreshClicks()
	end
	clickList:SetScript("OnShow", clickList.Update)
	RefreshClicks()
	return clickList
end

----------------------------------------------------------------------------------------------------
-- Annonces et sons (chapitre Alertes) : le texte d'une annonce et son essai, la règle de la mana
----------------------------------------------------------------------------------------------------
-- La bande de l'écran et de la discussion (ILL.AlertScreen) : « Tester » y allume un instant la ligne de son
-- annonce (ILL.alertFlash : low, regen ou res), un texte changé s'y lit aussitôt
ILL.FLASH_SECONDS = 0.9
function ILL.RedrawAlerts()
	if ILL.alertBand and ILL.alertBand:IsVisible() then ILL.alertBand.Changed() end
end
local function AlertText(textKey, test, dep, flash, name, idle)
	return { "custom", function(page, width)
		local line = CreateFrame("Frame", nil, page)
		line:SetSize(width, 22)
		local edit = UI.Edit(line, width - 90)
		edit:SetPoint("LEFT")
		edit:SetMaxLetters(120)
		edit:HookScript("OnTextChanged", function(self, byUser)
			if byUser and self:GetText():match("%S") then
				Z.db[textKey] = Z.TypedAnnounce(textKey, self:GetText())
				UpdateFoot() -- « Annuler mes changements » paraît (texte à part, hors de Option)
				ILL.RedrawAlerts()
			end
		end)
		local button = UI.Button(line, L["Tester"], 80, 22, function()
			test()
			local token = {} -- (un autre essai avant la fin du premier garde sa ligne allumée jusqu'au bout)
			ILL.alertFlash, ILL.flashToken = flash, token
			ILL.RedrawAlerts()
			C_Timer.After(ILL.FLASH_SECONDS, function()
				if ILL.flashToken ~= token then return end
				ILL.alertFlash = nil
				ILL.RedrawAlerts()
			end)
		end)
		button:SetPoint("RIGHT")
		button.label:SetJustifyH("CENTER")
		line.edit, line.test, line.flash = edit, button, flash
		line.Update = function()
			if not edit.focused then edit:SetText(Z.db[textKey]) end
		end
		line:SetScript("OnShow", line.Update)
		line:Update()
		Register(page, L[name], line, LINE.Help("ALERT"))
		return line
	end, dep = dep, idle = idle, find = { { name, function() return LINE.Help("ALERT") end } } }
end

-- WoW Forever cache ma mana aux addons : le sort qui sert de règle (Alerts.lua)
local function RulerNote(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	box.text = UI.Label(box, 11, nil, "dim")
	box.text:SetPoint("TOPLEFT")
	box.text:SetWidth(width)
	box.text:SetJustifyH("LEFT")
	box.text:SetSpacing(3)
	box.Update = function(self)
		self.text:SetText(Z:ManaRulerText())
		Fit(self, math.ceil(self.text:GetStringHeight()) + 2)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Register(page, L["Mana cachée par le jeu"], box, LINE.Help("RULER"))
	return box
end

----------------------------------------------------------------------------------------------------
-- Chapitre Profils et partage : une ligne dessinée à part par outil, en une colonne. Chaque outil écrit sa
-- réussite ou son échec juste dessous.
----------------------------------------------------------------------------------------------------
local GOOD, BAD = "|cff33dd88", "|cffff5555"

local function Say(label, ok, message)
	label:SetText((ok and GOOD or BAD) .. message .. "|r")
end

-- Ligne de message sous un outil
local function Result(box, y, width)
	local result = UI.Label(box, 11)
	result:SetPoint("TOPLEFT", 0, y)
	result:SetWidth(width)
	result:SetJustifyH("LEFT")
	return result
end

local ArmedButton = Z.ArmedButton -- bouton à confirmer par un second clic (UI.lua)

-- Fenêtre « Copier une partie » (#44) : de quel profil, vers lequel, et quelles parties (un chapitre chacune)
local copyWindow
local function OpenCopyWindow(onDone)
	if copyWindow then
		if copyWindow:IsShown() then return copyWindow:Close() end
		copyWindow:Show()
		return
	end
	local w = UI.Window("LyoruneProfileCopy", L["Copier une partie d'un profil"], 320, 326) -- huit parties sur quatre lignes
	w:SetFrameStrata("FULLSCREEN_DIALOG")
	w.beside = true -- à côté des options, sans les recouvrir
	tinsert(UISpecialFrames, "LyoruneProfileCopy")
	copyWindow = w
	local from, to, parts = false, false, {}
	local fromChoices, toChoices = {}, {}
	local function Fill(list)
		wipe(list)
		for _, name in ipairs(Z:ProfileNames()) do list[#list + 1] = { name, name } end
		if #list == 0 then list[1] = { false, L["(aucun)"] } end
	end
	Fill(fromChoices) Fill(toChoices) -- jamais vides : le sélecteur affiche tout de suite un choix
	w.from = UI.Cycle(w, L["De"], fromChoices, function() return from end, function(value) from = value end)
	w.from:SetWidth(288)
	w.from:SetPoint("TOPLEFT", 16, -48)
	w.to = UI.Cycle(w, L["Vers"], toChoices, function() return to end, function(value) to = value end)
	w.to:SetWidth(288)
	w.to:SetPoint("TOPLEFT", 16, -78)
	local hint = UI.Label(w, 11, nil, "dim")
	hint:SetPoint("TOPLEFT", 16, -112)
	hint:SetWidth(288)
	hint:SetJustifyH("LEFT")
	hint:SetText(L["Parties à copier : les réglages du chapitre du même nom."])
	w.parts = {}
	for i, part in ipairs(Z.profileParts) do
		local check = UI.Check(w, L[part], function() return parts[part] end, function(value) parts[part] = value or nil end)
		check:SetWidth(140)
		check:SetPoint("TOPLEFT", 16 + ((i - 1) % 2) * 148, -136 - math.floor((i - 1) / 2) * 26)
		w.parts[part] = check
	end
	local result = UI.Label(w, 11)
	result:SetPoint("TOPLEFT", 16, -282)
	result:SetWidth(288)
	result:SetJustifyH("LEFT")
	w.result = result
	w.copy = UI.Button(w, L["Copier"], 288, 24, function()
		local ok, message = Z:CopyProfileParts(from, to, parts)
		Say(result, ok, message)
		if ok and onDone then onDone() end
	end)
	w.copy:SetPoint("TOPLEFT", 16, -248)
	w.copy.label:SetJustifyH("CENTER")
	w.copy.tip = L["Le profil d'arrivée prend ces réglages ; ses autres parties ne changent pas. Si c'est le profil en cours, les cadres changent tout de suite."]
	w:HookScript("OnShow", function()
		Fill(fromChoices) Fill(toChoices)
		local names = Z:ProfileNames()
		if not (from and Z.db.profiles[from]) then from = Z.db.profiles[Z.db.activeProfile] and Z.db.activeProfile or names[1] or false end
		if not (to and Z.db.profiles[to]) or to == from then
			to = false
			for _, name in ipairs(names) do if name ~= from then to = name break end end
		end
		w.from:Update() w.to:Update()
		for _, check in pairs(w.parts) do check:Update() end
		result:SetText("")
	end)
	w:Show()
end

-- Pour les tests
function Z:ProfileCopyWindow()
	return copyWindow
end

-- Un profil chargé tout seul (Share.lua) : la page ouverte suit
Z.RefreshProfiles = function() RefreshShownPages() end

-- Mes profils (#24 ; 10k1, maquette .pf6) : une vignette par profil, ses cases dans la forme et à la taille lues dans
-- le profil enregistré (jamais celles du moment), « en cours » sous le profil actif ; un clic choisit, « Charger »
-- l'applique ; Supprimer, Copier..., et un nom pour enregistrer les réglages du moment.
ILL.PROFILE = { NAME_W = 130, PER_ROW = 4, GAP = 8, PAD = 8, ART_H = 44, H = 94, K = 0.3, K_MANY = 0.22, CELL_GAP = 2, ACTIONS_H = 78,
	BOX = { 0.031, 0.035, 0.043 }, RUNE = 20, -- (la rune du chapitre devant « en cours »)
	HELP = "Vos réglages d'apparence enregistrés sous un nom : chaque vignette montre la forme et la taille de ses cases. Un clic choisit un profil, Charger l'applique. Clics, macros, listes et annonces n'en font pas partie : ils restent les mêmes quel que soit le profil." }

-- Cases d'une vignette de profil : 10 pour un profil choisi pour un raid (profils automatiques de ma classe), 8 pour
-- un champ de bataille, 5 sinon (maquette : raid, 10 cases ; Champ de bataille, 8)
function ILL.ProfileCells(name)
	local raid, pvp = false, false
	for _, set in ipairs({ Z.class, Z.class .. 2 }) do
		for size, wanted in pairs(Z.db.autoProfiles[set] or {}) do
			if wanted == name then
				if Z.IsBattleRow(size) then pvp = true elseif size ~= "5" then raid = true end
			end
		end
	end
	return raid and 10 or pvp and 8 or 5
end

-- Nom d'une forme de cases dans la langue choisie
function ILL.ShapeName(id)
	for _, choice in ipairs(Z.choices.shape) do
		if choice[1] == id then return L[choice[2]] end
	end
	return id
end

-- Forme et taille d'un profil enregistré (celles d'origine de sa forme si le profil ne les dit pas)
function ILL.ProfileLook(profile)
	local id = Z.shapes[profile.shape] and profile.shape or "TILE"
	local shape = Z.shapes[id]
	local height = math.max(tonumber(profile.height) or shape.height, Z.MinLimit("height", id))
	-- (la plus petite largeur suit la hauteur de la case : celle du profil, pas celle des cases du moment)
	return id, math.max(tonumber(profile.width) or shape.width, Z.MinLimit("width", id, height)), height
end

function ILL.ProfileTile(parent, width, onClick)
	local P = ILL.PROFILE
	local t = CreateFrame("Button", nil, parent)
	t:SetSize(width, P.H)
	t.bg = UI.Paint(UI.Tex(t, "BACKGROUND"), "panel")
	t.bg:SetAllPoints()
	t.border = UI.Border(t, 1)
	t.mini = CreateFrame("Frame", nil, t)
	t.mini:SetSize(width - 2 * P.PAD, P.ART_H)
	t.mini:SetPoint("TOP", 0, -P.PAD)
	t.mini.bg = UI.Tex(t.mini, "ARTWORK", P.BOX[1], P.BOX[2], P.BOX[3], 1)
	t.mini.bg:SetAllPoints()
	t.mini.edge = UI.Border(t.mini, 1)
	t.mini.edge:SetColor(0, 0, 0, 1)
	t.mini.cells = {}
	t.name = UI.Label(t, 11.5, nil, "text")
	t.name:SetPoint("TOPLEFT", t.mini, "BOTTOMLEFT", 0, -6)
	t.name:SetWidth(width - 2 * P.PAD)
	t.name:SetJustifyH("LEFT")
	t.name:SetWordWrap(false)
	t.rune = UI.Paint(UI.Rune(t, "ARTWORK", P.RUNE, 10), "accent")
	t.rune:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", 0, -4)
	t.sub = UI.Label(t, 10.5, nil, "dim")
	t.sub:SetJustifyH("LEFT")
	t.sub:SetWordWrap(false)
	t.sub:SetWidth(width - 2 * P.PAD)
	local function Colors(self) UI.Paint(self.border, self.chosen and "accent" or self.hover and "edge" or "line") end
	t:SetScript("OnEnter", function(self) self.hover = true Colors(self) end)
	t:SetScript("OnLeave", function(self) self.hover = false Colors(self) end)
	t:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
		onClick(self)
	end)
	t.Colors = Colors
	return t
end

-- Les cases d'un profil dans sa vignette, côte à côte et centrées, à la couleur des classes du faux groupe ; les
-- lignes qui ne tiennent pas dans la boîte sont coupées, comme la maquette
function ILL.PaintProfileMini(mini, w, h, count)
	local P = ILL.PROFILE
	local k = count > 5 and P.K_MANY or P.K
	local cw, ch = math.max(4, math.floor(w * k + 0.5)), math.max(3, math.floor(h * k + 0.5))
	local room = mini:GetWidth() - 4
	local per = math.max(1, math.min(count, math.floor((room + P.CELL_GAP) / (cw + P.CELL_GAP))))
	local lines = math.min(math.ceil(count / per), math.max(1, math.floor((P.ART_H - 4 + P.CELL_GAP) / (ch + P.CELL_GAP))))
	local top = math.floor((P.ART_H - (lines * ch + (lines - 1) * P.CELL_GAP)) / 2)
	local n = 0
	for line = 1, lines do
		local inLine = math.min(per, count - (line - 1) * per)
		local left = math.floor((mini:GetWidth() - (inLine * cw + (inLine - 1) * P.CELL_GAP)) / 2)
		for i = 1, inLine do
			n = n + 1
			local c = mini.cells[n]
			if not c then
				c = mini:CreateTexture(nil, "ARTWORK", nil, 2)
				c:SetColorTexture(0, 0, 0, 1)
				c.fill = mini:CreateTexture(nil, "ARTWORK", nil, 3)
				c.fill:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
				c.fill:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
				mini.cells[n] = c
			end
			c.fill:SetColorTexture(Z.ClassColor((Z.PreviewMember(n))))
			c:SetSize(cw, ch)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", left + (i - 1) * (cw + P.CELL_GAP), -(top + (line - 1) * (ch + P.CELL_GAP)))
			c:Show()
			c.fill:Show()
		end
	end
	for i = n + 1, #mini.cells do
		mini.cells[i]:Hide()
		mini.cells[i].fill:Hide()
	end
	return n
end

function ILL.PaintProfileTile(t, name, chosen, active)
	local profile = Z.db.profiles[name] or {}
	local id, w, h = ILL.ProfileLook(profile)
	t.name:SetText(name)
	t.rune:SetShown(active)
	t.sub:ClearAllPoints()
	t.sub:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", active and 13 or 0, -3)
	if active then
		t.sub:SetText(L["en cours"])
		UI.Paint(t.sub, "accent")
	else
		t.sub:SetText(L["%s, %d × %d"]:format(ILL.ShapeName(id), w, h))
		UI.Paint(t.sub, "dim")
	end
	t.cellCount = ILL.PaintProfileMini(t.mini, w, h, ILL.ProfileCells(name))
	t.chosen = chosen
	t:Colors()
end

local function ProfileBox(page, width)
	local P = ILL.PROFILE
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, P.ACTIONS_H)
	box.tiles = {}
	local selected = false
	local tileW = math.floor((width - (P.PER_ROW - 1) * P.GAP) / P.PER_ROW)
	box.none = Note(box, "Aucun profil pour l'instant : tapez un nom plus bas, puis Enregistrer sous.", 0, -2, width)
	local actions = CreateFrame("Frame", nil, box)
	actions:SetSize(width, P.ACTIONS_H)
	local result = Result(actions, -60, width)

	local load = UI.Button(actions, L["Charger"], 110, 24, function()
		if selected and selected ~= Z.db.activeProfile and Z:LoadProfile(selected) then
			RefreshShownPages()
			Say(result, true, L["Profil « %s » chargé."]:format(selected))
		end
	end)
	load:SetPoint("TOPLEFT")
	load.label:SetJustifyH("CENTER")
	Explain(load, L["Charger"], "Applique le profil choisi, avec la place et la taille de ses éléments, même s'il vient d'un autre personnage. Le profil en cours est enregistré tout seul avant d'en changer.")
	box.load = load
	local delete = ArmedButton(actions, "Supprimer", "Confirmer", 100, function()
		if not selected then return end
		Z:DeleteProfile(selected)
		Say(result, true, L["Profil « %s » supprimé."]:format(selected))
		selected = nil
		RefreshShownPages()
	end)
	delete:SetPoint("LEFT", load, "RIGHT", 6, 0)
	Explain(delete, L["Supprimer"], "Demande un second clic pour confirmer.")
	box.delete = delete
	local copy = UI.FitButton(UI.Button(actions, L["Copier..."], 90, 24, function() OpenCopyWindow(RefreshShownPages) end))
	copy:SetPoint("LEFT", delete, "RIGHT", 6, 0)
	copy.label:SetJustifyH("CENTER")
	Explain(copy, L["Copier..."], "Seulement une partie d'un profil vers un autre : un ou plusieurs chapitres, de Disposition à Alertes.")
	Register(page, L["Copier une partie d'un profil"], copy)
	box.copyButton = copy

	local name
	local function Save()
		local ok, message = Z:SaveProfile(name:GetText())
		Say(result, ok, message)
		if ok then
			selected = Z.ProfileName(name:GetText())
			name:SetText("")
		end
		RefreshShownPages()
	end
	-- (maquette .row6 : le champ au bout de la 1re ligne, après Copier..., « Enregistrer sous » seul sur la 2e)
	name = UI.Edit(actions, P.NAME_W, Save)
	Placeholder(name, "Nom du profil")
	Explain(name, L["Nom du profil"], "Tapez un nom, puis Enregistrer sous : vos réglages d'apparence du moment deviennent ce profil (nouveau, ou remplacé). 20 profils au plus, 24 lettres par nom.")
	box.edit = name
	local save = UI.FitButton(UI.Button(actions, L["Enregistrer sous"], 140, 22, Save))
	save.label:SetJustifyH("CENTER")
	Explain(save, L["Enregistrer sous"], "Vos réglages d'apparence du moment deviennent ce profil.")
	Register(page, L["Enregistrer sous"], save)

	local function Choose(tile)
		selected = tile.profile
		delete.Disarm()
		box:Update()
	end
	box.Update = function()
		local names = Z:ProfileNames()
		if not (selected and Z.db.profiles[selected]) then
			selected = Z.db.profiles[Z.db.activeProfile] and Z.db.activeProfile or names[1] or false
		end
		for i, n in ipairs(names) do
			local t = box.tiles[i]
			if not t then
				t = ILL.ProfileTile(box, tileW, Choose)
				Explain(t, L["Mes profils"], P.HELP)
				box.tiles[i] = t
			end
			t.profile = n
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", ((i - 1) % P.PER_ROW) * (tileW + P.GAP), -math.floor((i - 1) / P.PER_ROW) * (P.H + P.GAP))
			ILL.PaintProfileTile(t, n, n == selected, n == Z.db.activeProfile)
			t:Show()
		end
		for i = #names + 1, #box.tiles do box.tiles[i]:Hide() end
		box.none:SetShown(#names == 0)
		local top = #names == 0 and 24 or math.ceil(#names / P.PER_ROW) * (P.H + P.GAP)
		actions:ClearAllPoints()
		actions:SetPoint("TOPLEFT", 0, -top)
		-- « Charger « nom » » : sa largeur suit le nom ; éteint pour le profil déjà en cours
		load.label:SetText(selected and L["Charger « %s »"]:format(selected) or L["Charger"])
		load:SetWidth(math.max(110, math.ceil(load.label:GetStringWidth()) + 16))
		-- Un long nom pousse le champ au début de la 2e ligne, devant « Enregistrer sous » (la maquette passe à la ligne)
		name:ClearAllPoints()
		save:ClearAllPoints()
		if load:GetWidth() + delete:GetWidth() + copy:GetWidth() + 4 * 6 + P.NAME_W <= width then
			name:SetPoint("TOPRIGHT", 0, -1)
			save:SetPoint("TOPLEFT", 0, -31)
		else
			name:SetPoint("TOPLEFT", 0, -31)
			save:SetPoint("LEFT", name, "RIGHT", 6, 0)
		end
		local can = selected and selected ~= Z.db.activeProfile or false
		load:SetAlpha(can and 1 or 0.45)
		load:EnableMouse(can)
		delete:SetAlpha(selected and 1 or 0.45)
		delete:EnableMouse(selected and true or false)
		Fit(box, top + P.ACTIONS_H)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Register(page, L["Mes profils"], box, L[P.HELP])
	return box
end

-- Profils automatiques : une ligne par situation (taille du groupe, champ de bataille), une colonne par
-- spécialisation. Clic : profil suivant, clic droit : précédent. Le même tableau sert au chapitre Champ de bataille,
-- une ligne par taille (« BG10 », « BG15 », « BG40 », réglage bgSizes) ; la ligne « Champ de bataille » des Profils se
-- cache alors (un seul endroit pour la régler, maquette du 18/12/2026).
local SIZE_LABELS = { ["5"] = "Seul, 5", ["10"] = "10 joueurs", ["20"] = "20 joueurs", ["40"] = "40 joueurs", BG = "Champ de bataille" }
local function SizeLabel(size)
	local battle = size:match("^BG(%d+)$")
	if battle then return L["Champ de bataille, %s"]:format(battle) end
	return L[SIZE_LABELS[size]]
end

-- sizes : les lignes ; hidden(size) : vrai pour une ligne cachée ; name, help : sa place dans la recherche
local function RuleGrid(page, width, sizes, hidden, name, help)
	local grid = CreateFrame("Frame", nil, page)
	local LABEL_W = 150
	local CELL_W = math.floor((width - LABEL_W - 6) / 2)
	grid:SetSize(width, 18 + #sizes * 24)
	local heads = {}
	for group = 1, 2 do
		local head = UI.Label(grid, 11, nil, "accent")
		head:SetPoint("TOPLEFT", LABEL_W + (group - 1) * (CELL_W + 6), 0)
		head:SetWidth(CELL_W)
		head:SetJustifyH("CENTER")
		head:SetText(L["Spé. %d"]:format(group))
		-- (maquette .ag6 .now : la spécialisation en cours, soulignée)
		head.now = UI.Paint(UI.Tex(grid, "ARTWORK"), "accent")
		head.now:SetHeight(1)
		head.now:SetWidth(math.ceil(head:GetStringWidth()) + 2)
		head.now:SetPoint("TOP", head, "BOTTOM", 0, -1)
		heads[group] = head
	end
	local CLICK_HINT = L["Clic : profil suivant, clic droit : précédent."]
	local cells, rows = {}, {}
	for i, size in ipairs(sizes) do
		local label = UI.Label(grid, 11)
		label:SetText(SizeLabel(size))
		local row = { size = size, label = label, cells = {} }
		rows[i] = row
		for group = 1, 2 do
			local cell = UI.Button(grid, "", CELL_W, 22, function(self, mouseButton)
				local rules = Z:ProfileRules(group)
				local list = { false } -- false : aucun profil
				for _, n in ipairs(Z:ProfileNames()) do list[#list + 1] = n end
				local at = 1
				for k, n in ipairs(list) do if n == rules[size] then at = k end end
				at = at + (mouseButton == "RightButton" and -1 or 1)
				if at > #list then at = 1 elseif at < 1 then at = #list end
				rules[size] = list[at] or nil
				self:Update()
				UI.Confirm(self)
				Z:CheckAutoProfile()
				if ILL.sizeBox and ILL.sizeBox:IsVisible() then ILL.sizeBox:Update() end -- (une taille de plus ou de moins à préparer)
				UpdateFoot() -- « Annuler mes changements » paraît, même si aucun profil ne change tout de suite
			end)
			cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			cell.label:SetJustifyH("CENTER")
			cell.Update = function(self)
				local wanted = Z:ProfileRules(group)[size]
				local pvp = Z.IsBattleRow(size)
				-- (vide : celui de la taille du groupe, sur toutes les lignes de champ de bataille)
				self.label:SetText(wanted or (group == 2 and L["comme 1"] or pvp and L["selon le groupe"] or "-"))
				if wanted then
					self.tip = wanted
				elseif group == 2 then
					self.tip = L["Rien de choisi : le profil de la spécialisation 1 s'applique."]
				elseif pvp then
					self.tip = L["Rien de choisi : le profil prévu pour la taille du groupe s'applique."]
				else
					self.tip = L["Aucun profil : les réglages du moment restent."]
				end
				self.tip = self.tip .. "\n|cff" .. UI.Hex("dim") .. CLICK_HINT .. "|r" -- suit le thème
			end
			cell.size, cell.group = size, group
			cells[#cells + 1] = cell
			row.cells[group] = cell
		end
	end
	grid.profileCells = cells
	grid.Update = function()
		local shown = 0
		for _, row in ipairs(rows) do
			local show = not (hidden and hidden(row.size))
			row.label:SetShown(show)
			for group, cell in ipairs(row.cells) do
				cell:SetShown(show)
				if show then
					local y = -16 - shown * 24
					if group == 1 then
						row.label:ClearAllPoints()
						row.label:SetPoint("TOPLEFT", 0, y - 5)
					end
					cell:ClearAllPoints()
					cell:SetPoint("TOPLEFT", LABEL_W + (group - 1) * (CELL_W + 6), y)
					cell:Update()
				end
			end
			if show then shown = shown + 1 end
		end
		for group, head in ipairs(heads) do head.now:SetShown(Z:SpecGroup() == group) end
		Fit(grid, 18 + shown * 24)
	end
	grid:SetScript("OnShow", grid.Update)
	grid:Update()
	Register(page, L[name], grid, help and L[help])
	return grid
end

local function ProfileGrid(page, width)
	return RuleGrid(page, width, Z.profileSizes, function(size) return size == "BG" and Z.db.bgSizes end, "Profils automatiques")
end

-- Un profil par taille en un clic : ce qui sera créé est écrit sous le bouton avant le clic (Z:SizeProfilePlan)
ILL.SIZES = { "Préparer un profil par taille", "Crée un profil pour chaque taille de groupe qui n'en a pas (5, 10, 20 et 40 joueurs), avec vos réglages d'apparence du moment, et le relie à sa taille. Un profil déjà préparé qui ne sert plus à aucune taille est relié tel quel. Vos profils et vos choix du tableau ne sont jamais remplacés." }
-- La phrase, si le bouton peut servir, et le nombre de tailles sans profil
function ILL.SizesText()
	local plan, short = Z:SizeProfilePlan()
	if #plan == 0 then return L["Chaque taille a déjà son profil : rien à préparer."], false, 0 end
	local new, old = {}, {}
	for _, entry in ipairs(plan) do
		local list = entry[3] and old or new
		list[#list + 1] = L["« %s »"]:format(entry[2])
	end
	if short > 0 then return L["%d profils à créer, mais 20 au plus : supprimez-en %d d'abord."]:format(#new, short), false, #plan end
	local parts = {}
	if #new > 0 then parts[1] = L["Sera créé avec vos réglages du moment : %s."]:format(table.concat(new, ", ")) end
	if #old > 0 then parts[#parts + 1] = L["Déjà enregistré, sera relié à sa taille sans changement : %s."]:format(table.concat(old, ", ")) end
	return table.concat(parts, " "), true, #plan
end
function ILL.SizeProfiles(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 50)
	local made -- tailles servies par le dernier clic : le résultat reste écrit jusqu'à ce que la page se rouvre ou qu'une taille soit sans profil
	box.button = UI.FitButton(UI.Button(box, L[ILL.SIZES[1]], 200, 24, function()
		local active = Z.db.activeProfile
		made = Z:MakeSizeProfiles()
		-- (profil de la taille du moment déjà chargé : la page vient d'être refaite)
		if not made or active ~= Z.db.activeProfile then return box:Update() end
		RefreshShownPages()
	end))
	box.button:SetPoint("TOPLEFT")
	box.button.label:SetJustifyH("CENTER")
	box.text = UI.Label(box, 11, nil, "dim")
	box.text:SetPoint("TOPLEFT", 0, -30)
	box.text:SetWidth(width)
	box.text:SetJustifyH("LEFT")
	function box:Update()
		local text, can, left = ILL.SizesText()
		if left > 0 then made = nil end
		if made then
			text = GOOD .. L["Tailles qui ont maintenant leur profil : %d."]:format(made) .. "|r"
			if not Z.db.autoProfile then text = text .. " " .. L["Cochez « Changer de profil tout seul » pour qu'ils servent."] end
		end
		self.text:SetText(text)
		self.button:SetAlpha(can and 1 or 0.45)
		self.button:EnableMouse(can)
		Fit(self, 32 + math.ceil(self.text:GetStringHeight()))
	end
	box:SetScript("OnShow", function() made = nil box:Update() end)
	box:Update()
	Explain(box.button, L[ILL.SIZES[1]], ILL.SIZES[2])
	Register(page, L[ILL.SIZES[1]], box, L[ILL.SIZES[2]])
	ILL.sizeBox = box
	return box
end

-- Champ de bataille : une ligne par taille, 10, 15 et 40 joueurs par camp (maquette htmlBG, .ag6)
local BATTLE_GRID = { "Un profil par taille", "Le profil à charger pour chaque taille de champ de bataille et chaque spécialisation. Clic : profil suivant, clic droit : précédent. Spé. 2 vide : celui de la Spé. 1. Taille vide : celui de la taille du groupe." }
local function BattleGrid(page, width)
	local grid = RuleGrid(page, width, Z.battleProfileSizes, nil, BATTLE_GRID[1], BATTLE_GRID[2])
	grid.battleCells, grid.profileCells = grid.profileCells, nil -- (tests : distinct du tableau des Profils)
	return grid
end

-- Ailleurs dans les options (chapitre Champ de bataille) : les réglages JcJ d'aujourd'hui restent sur leur ligne ;
-- ici, un lien par réglage, comme « Vos réglages changés » de l'Accueil (ChangedRow) : un clic mène à la ligne et
-- l'éclaire. Rien ne se règle ici. { texte, chapitre, key = réglage } ou { texte, chapitre, label = nom d'une partie }
local BATTLE_LINKS = {
	{ "Variante « En JcJ » d'un raccourci", "Sorts et raccourcis", label = "Mes raccourcis" },
	{ "Buffs surveillés, colonne JcJ", "Buffs et répartition", label = "Mes buffs surveillés" },
	{ "Mes buffs en champ de bataille", "Buffs et répartition", key = "pvpBuffs" },
	{ "Profils automatiques", "Profils et partage", key = "autoProfile" },
}
local BATTLE_LINKS_HELP = { "Ailleurs dans les options", "Rien ne se règle ici : chaque réglage n'existe qu'à un seul endroit." }
local function BattleLinks(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, #BATTLE_LINKS * 24)
	for i, link in ipairs(BATTLE_LINKS) do
		local row = UI.Button(box, "", width, 22, function()
			if link.key then Z:GoToOption(link.key) else Z:GoToOptionLabel(L[link.label], link[2]) end
		end)
		row:SetPoint("TOPLEFT", 0, -(i - 1) * 24)
		row.label:ClearAllPoints()
		row.label:SetPoint("LEFT", 6, 0)
		row.label:SetJustifyH("LEFT")
		row.label:SetText(L[link[1]])
		row.where = UI.Label(row, 11, nil, "dim")
		row.where:SetPoint("RIGHT", -6, 0)
		row.where:SetJustifyH("RIGHT")
		row.where:SetText(L[link[2]])
		row.tip = L["Aller au réglage"]
	end
	Register(page, L[BATTLE_LINKS_HELP[1]], box, L[BATTLE_LINKS_HELP[2]])
	return box
end

-- Profils prêts à l'emploi, sous leur bande (ILL.Ready) : le dernier appliqué, et « Revenir » (maquette .row6)
local function PresetButtons(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 26)
	box.said = Note(box, "", 0, -6, width - 130)
	local undo = UI.Button(box, L["Revenir"], 110, 24, function()
		Z:UndoPreset()
		RefreshShownPages()
	end)
	undo:SetPoint("TOPRIGHT")
	undo.label:SetJustifyH("CENTER")
	Explain(undo, L["Revenir"], "Les tailles d'avant le dernier profil prêt choisi.")
	box.undo = undo
	box.Update = function()
		local name, shown = nil, ILL.PresetShown()
		for _, preset in ipairs(Z.presets) do
			if preset[1] == shown then name = L[preset[2]] end
		end
		box.said:SetText(name and L["Appliqué : %s."]:format(name) or L["Taille de vos cases inchangée."])
		undo:SetAlpha(Z.presetUndo and 1 or 0.45)
		undo:EnableMouse(Z.presetUndo ~= nil)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Register(page, L["Profils prêts à l'emploi"], box, L[ILL.READY.HELP])
	return box
end

-- Code d'une configuration dans une boîte de deux lignes (maquette .dr6 .code, 52 px) : champ sur plusieurs lignes,
-- coupé au bord de la boîte comme le texte des interrupteurs (SetClipsChildren) ; le code entier reste copié ou collé.
-- Rend le champ ; sa boîte est edit.frame.
local CODE_H = 52
local function CodeBox(parent, width, onEnter)
	local box = CreateFrame("Frame", nil, parent)
	box:SetSize(width, CODE_H)
	local bg = UI.Paint(UI.Tex(box, "BACKGROUND"), "panel")
	bg:SetAllPoints()
	UI.Field(box, bg, UI.Paint(UI.Border(box, 1), "line"))
	local clip = CreateFrame("Frame", nil, box)
	clip:SetPoint("TOPLEFT", 6, -5)
	clip:SetPoint("BOTTOMRIGHT", -6, 5)
	clip:SetClipsChildren(true)
	local edit = CreateFrame("EditBox", nil, clip)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFont(UI.Font(), 12, "")
	UI.Paint(edit, "text") -- sans couleur, le jeu écrit en blanc pur
	edit:SetPoint("TOPLEFT")
	edit:SetWidth(width - 12)
	edit:SetHeight(CODE_H - 10)
	edit.frame = box
	edit:SetScript("OnEscapePressed", edit.ClearFocus)
	edit:SetScript("OnHide", edit.ClearFocus) -- fenêtre fermée : le clavier revient au jeu
	-- Champ actif : bordure d'accent, comme UI.Edit
	edit:SetScript("OnEditFocusGained", function(self)
		box.focused = true -- (lu par UI.styles.field : la bordure reste au changement de thème)
		box.border:SetColor(unpack(UI.Palette(box).accent))
		box.border:Show()
		self:HighlightText()
	end)
	edit:SetScript("OnEditFocusLost", function(self)
		box.focused = nil
		box.border:SetColor(unpack(UI.Palette(box).line))
		UI.styles.field(box, UI.Kit())
		self:HighlightText(0, 0)
	end)
	edit:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if onEnter then onEnter() end
	end)
	box:EnableMouse(true) -- un clic dans la marge de la boîte donne le clavier au champ
	box:SetScript("OnMouseDown", function() edit:SetFocus() end)
	return edit
end

-- Donner et recevoir une configuration, côte à côte (maquette .dr6) : à gauche le code à copier et l'envoi direct à
-- un joueur, à droite le code reçu, Importer et « Annuler l'import » ; la réussite ou l'échec dessous
local function ShareBox(page, width)
	local box = CreateFrame("Frame", nil, page)
	local half = math.floor((width - 18) / 2)
	local right = width - half
	box:SetSize(width, 124)
	local function Title(text, x)
		local label = UI.Label(box, 11, nil, "dim")
		label:SetPoint("TOPLEFT", x, 0)
		label:SetText(L[text])
		return label
	end
	Title("Donner la mienne", 0)
	Title("Recevoir", right)
	local result = Result(box, -108, width)

	local export = CodeBox(box, half)
	export.frame:SetPoint("TOPLEFT", 0, -18)
	export:HookScript("OnTextChanged", function(_, byUser)
		if byUser then box:Update() end -- le code n'est pas modifiable à la main
	end)
	Explain(export, L["Code à copier"], "Code à copier (Ctrl+C) et à envoyer : chuchotement, Discord...")
	local target = UI.Edit(box, half - 96)
	target:SetPoint("TOPLEFT", 0, -79)
	Placeholder(target, "Nom du joueur")
	Explain(target, L["Nom du joueur"], "Envoi direct à un joueur qui a Lyorune : il devra accepter.")
	local send = UI.Button(box, L["Envoyer"], 90, 22, function()
		Say(result, Z:SendConfig(target:GetText()))
	end)
	send:SetPoint("LEFT", target, "RIGHT", 6, 0)
	send.label:SetJustifyH("CENTER")
	Explain(send, L["Envoyer"], "Envoi direct, par la synchronisation entre joueurs.")

	local import
	local function DoImport()
		local ok, message = Z:Import(import:GetText())
		if ok then
			import:SetText("")
			RefreshShownPages() -- le code à donner, la synchronisation, « Annuler l'import »
		end
		Say(result, ok, message)
	end
	import = CodeBox(box, half, DoImport)
	import.frame:SetPoint("TOPLEFT", right, -18)
	Placeholder(import, "Collez le code reçu (Ctrl+V)")
	import.placeholder:ClearAllPoints()
	import.placeholder:SetPoint("TOPLEFT", 0, -1)
	Explain(import, L["Code reçu"], "Collez le code reçu (Ctrl+V), puis Importer. Votre position à l'écran est conservée.")
	-- Sauvegarde avant import : grisé tant qu'aucun import n'a eu lieu
	local undo = UI.FitButton(UI.Button(box, L["Annuler l'import"], 120, 24, function()
		local ok, message = Z:UndoImport()
		if ok then RefreshShownPages() end
		Say(result, ok, message)
	end))
	undo:SetPoint("TOPRIGHT", 0, -78)
	undo.label:SetJustifyH("CENTER")
	Explain(undo, L["Annuler l'import"], "Remet la configuration d'avant le dernier import (code collé ou configuration reçue). Aussi : /lyorune annuler.")
	local button = UI.Button(box, L["Importer"], 90, 24, DoImport)
	button:SetPoint("RIGHT", undo, "LEFT", -6, 0)
	button.label:SetJustifyH("CENTER")
	Explain(button, L["Importer"], "Applique le code collé.")
	box.export, box.import, box.undo = export, import, undo
	box.Update = function()
		export:SetText(Z:Export())
		export:SetCursorPosition(0)
		local can = Z:CanUndoImport()
		undo:SetAlpha(can and 1 or 0.4)
		undo:EnableMouse(can)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Register(page, L["Donner ma configuration"], box)
	Register(page, L["Recevoir une configuration"], box)
	Register(page, L["Annuler l'import"], undo)
	return box
end

-- Remise à zéro : clics de la classe ou tous les réglages, côte à côte (#29 ; « Annuler l'import » est dans Recevoir)
local function ResetBox(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 46)
	local result = Result(box, -30, width)
	-- Remplace tous les clics de la spécialisation : à confirmer, et « Annuler mes changements » paraît
	local clicks = ArmedButton(box, "Reprendre les clics proposés pour ma classe", "Cliquez encore pour confirmer", 300,
		function()
			Z:ResetClassClicks()
			RefreshShownPages()
			Say(result, true, L["Raccourcis de la classe rétablis."])
		end)
	UI.FitButton(clicks)
	clicks:SetPoint("TOPLEFT")
	Explain(clicks, L["Reprendre les clics proposés pour ma classe"], "Vos raccourcis redeviennent ceux proposés pour votre classe. Demande un second clic pour confirmer.")
	box.classClicks = clicks
	Register(page, L["Reprendre les clics proposés pour ma classe"], clicks)
	local reset = ArmedButton(box, "Tout réinitialiser", "Cliquez encore pour confirmer", 200, function()
		Z:ResetAll()
		RefreshShownPages()
		Say(result, true, L["Tous les réglages sont revenus à l'origine."])
	end)
	reset:SetPoint("LEFT", clicks, "RIGHT", 6, 0)
	Explain(reset, L["Tout réinitialiser"], "Remet tous les réglages d'origine ; la position des cadres et vos profils enregistrés sont conservés. Demande un second clic pour confirmer.")
	Register(page, L["Tout réinitialiser"], reset)
	return box
end

----------------------------------------------------------------------------------------------------
-- Accueil : le profil en cours, les réglages changés, de quoi bien commencer
----------------------------------------------------------------------------------------------------
-- Chaque réglage décrit dans les chapitres : fonction(ligne, numéro du chapitre, chapitre)
local function EachSetting(list, fn)
	for i, chapter in ipairs(list) do
		for _, section in ipairs(chapter.sections) do
			for _, item in ipairs(section[2]) do
				if SETTING_KINDS[item[1]] then fn(item, i, chapter) end
			end
		end
	end
end

-- Un réglage n'est plus celui de l'installation (rune d'or, chiffre de la barre latérale, liste de l'Accueil)
local function IsChanged(key)
	return Z.defaults[key] ~= nil and not UI.Same(Z.db[key], Z.defaults[key])
end

-- Accueil : ses parties dans une table (le fichier est à la limite des 200 variables locales de Lua)

-- Au moins un réglage changé, dans tous les chapitres (la partie « Vos réglages changés » de l'Accueil existe)
function HOME.AnyChanged()
	for _, chapter in ipairs(chapters or {}) do
		for _, section in ipairs(chapter.sections) do
			for _, item in ipairs(section[2]) do
				if SETTING_KINDS[item[1]] and IsChanged(item[2]) then return true end -- arrêt au premier
			end
		end
	end
	return false
end

-- Un réglage dépendant a-t-il un effet ? dep = { cle, v } : le réglage cle vaut v ("!v" : tout sauf v)
local function DepOk(dep)
	if type(dep) == "function" then return dep() and true or false end -- (une phrase qui paraît selon un calcul)
	if type(dep[1]) == "table" then -- plusieurs conditions : toutes à la fois
		for _, one in ipairs(dep) do if not DepOk(one) then return false end end
		return true
	end
	local want, have = dep[2], Z.db[dep[1]]
	if type(want) == "string" and want:sub(1, 1) == "!" then return have ~= want:sub(2) end
	if type(want) == "table" then -- un des choix de la liste
		for _, value in ipairs(want) do if have == value then return true end end
		return false
	end
	return have == want
end

-- Nombre de réglages changés d'un chapitre (chiffre d'or de la barre latérale)
local function ChapterChanges(chapter)
	local count = 0
	EachSetting({ chapter }, function(item) if IsChanged(item[2]) then count = count + 1 end end)
	return count
end

-- Profil actif (maquette : une ligne) : « Profil actif », son nom, comment il a été choisi, et à droite le bouton
-- vers le chapitre Profils et partage. La phrase entière est dans « À quoi ça sert ».
HOME.PROFILE_HELP = "Le profil en cours. Choisi à la main, il ne change que si vous en chargez un autre ; avec le changement automatique, il suit la taille du groupe et votre spécialisation. « Changer de profil » ouvre le chapitre Profils et partage."
local function ActiveProfile(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 28)
	box.title = UI.Label(box, 12, nil, "dim")
	box.title:SetPoint("LEFT", LINE.INDENT, 0)
	box.title:SetText(L["Profil actif"])
	box.name = UI.Label(box, 12)
	box.name:SetPoint("LEFT", box.title, "RIGHT", 12, 0)
	box.name:SetWordWrap(false)
	box.desc = UI.Label(box, 11, nil, "dim")
	box.desc:SetPoint("LEFT", box.name, "RIGHT", 10, 0)
	box.desc:SetWordWrap(false)
	box.go = UI.FitButton(UI.Button(box, L["Changer de profil"], 130, 24, function() Z:ToggleOptions("Profils et partage") end))
	box.go:SetPoint("RIGHT")
	box.go.label:SetJustifyH("CENTER")
	box.desc:SetPoint("RIGHT", box.go, "LEFT", -8, 0) -- un nom long s'arrête avant le bouton (« ... »)
	box.desc:SetJustifyH("LEFT")
	box.Update = function(self)
		local active = Z.db.activeProfile
		-- le nom garde la place de « changé tout seul » avant le bouton ; trop long, il se coupe (« ... »)
		self.name:SetWidth(width - LINE.INDENT - self.title:GetStringWidth() - 12 - self.go:GetWidth() - 8 - 110)
		if active ~= "" and Z.db.profiles[active] then
			self.name:SetText(active)
			self.desc:SetText(L[Z.db.autoProfile and "changé tout seul" or "choisi à la main"])
		else
			self.name:SetText(L["Aucun profil"])
			self.desc:SetText("")
		end
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Explain(box, L["Profil actif"], HOME.PROFILE_HELP)
	-- la ligne entière mène aussi au chapitre Profils et partage, comme son bouton
	box:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" and box:IsMouseOver() then box.go:Click() end end)
	box:HookScript("OnEnter", function() UI.GoTip(box, L["Profils et partage"]) end)
	box:HookScript("OnLeave", function() if GameTooltip:GetOwner() == box then GameTooltip:Hide() end end)
	Register(page, L["Profil actif"], box, L[HOME.PROFILE_HELP])
	return box
end

----------------------------------------------------------------------------------------------------
-- Votre cadre de raid (maquette : illRaid) : votre groupe en miniature, rangé comme le mode test du jeu (faux
-- joueurs de Preview.lua, mêmes classes, rôles et noms), avec la forme, la taille (réduite en grand raid comme les
-- vraies cases), le rangement et la barre de mana de vos réglages. En groupe : la taille de votre vrai groupe ; seul :
-- « Seul, montrer : 5, 10, 20, 40 », la même valeur que « Mode test » sous la case témoin (Z:SetPreviewSize).
-- Jamais de vraie unité lue : des fausses cases (Z.FakeCell) dans un état posé (Z.FakePose). Repères d'or 1 à 4 sur
-- la miniature, et leur légende : chaque ligne mène à son réglage (Z:GoToOption), rien ne se règle ici.
-- Trop grand pour la page : réduit à la même échelle (jusqu'à 0,3) ; au-delà de 10 joueurs ou en lignes, la légende
-- passe dessous, sur deux colonnes. Redessiné à l'ouverture de l'Accueil et quand la taille montrée change.
----------------------------------------------------------------------------------------------------
HOME.RAID = { PAD = 12, LABEL_H = 14, LEGEND_W = 200, LINE_H = 30, GAP = 18, MIN_SCALE = 0.2, MARK = 14,
	TEXT = { 0.886, 0.890, 0.898 }, GOLD = { 0.910, 0.722, 0.310 }, SIZES = Z.groupSizes }
-- valeur en or, puis « · chapitre » en gris (palette fixe des bandes), écrites une fois
HOME.RAID.VALUE = ("|cff%02x%02x%02x%%s|r|cff%02x%02x%02x · %%s|r"):format(HOME.RAID.GOLD[1] * 255, HOME.RAID.GOLD[2] * 255,
	HOME.RAID.GOLD[3] * 255, UI.BAND.MUTE[1] * 255, UI.BAND.MUTE[2] * 255, UI.BAND.MUTE[3] * 255)
HOME.PET_CLASSES = { HUNTER = true, WARLOCK = true } -- classes à familier du faux groupe (comme Preview.lua)
HOME.RAID_HEALTH = { 96, 100, 83, 71, 100, 88, 64, 100, 91, 77 } -- vie des faux joueurs de la miniature, en %
HOME.RAID_HELP = "Un clic mène au réglage, dans « %s ». Rien ne se règle ici : chaque réglage n'existe qu'à un seul endroit."
HOME.SIZE_HELP = "En jeu, Lyorune dessine votre vrai groupe. Seul, il montre un faux groupe de cette taille, rangé comme le mode test. Ces boutons ne changent que ce dessin : le mode test garde les siens, sous la case témoin."

-- Repère d'or : un disque (masque rond du jeu, déjà celui du logo du Classique) et son chiffre
function HOME.RaidMark(parent, n)
	local m = CreateFrame("Frame", nil, parent)
	m:SetSize(HOME.RAID.MARK, HOME.RAID.MARK)
	m.disc = m:CreateTexture(nil, "ARTWORK")
	m.disc:SetAllPoints()
	m.disc:SetColorTexture(HOME.RAID.GOLD[1], HOME.RAID.GOLD[2], HOME.RAID.GOLD[3], 1)
	local mask = m:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(m.disc)
	m.disc:AddMaskTexture(mask)
	m.text = UI.Text(m, 9)
	m.text:SetPoint("CENTER", 0, 0)
	m.text:SetTextColor(0.08, 0.07, 0.05)
	m.text:SetText(n or "")
	return m
end

-- Combien de joueurs montrer : votre groupe, sinon « Seul, montrer » (le faux groupe aussi quand le mode test est
-- ouvert). « Seul, montrer » ne règle que la miniature, jamais le mode test (retour en jeu du 07/12 : le mode test a
-- ses propres boutons) ; au départ, la taille du mode test. Non enregistré : ce n'est pas un réglage.
function HOME.RaidCount()
	if not Z.previewActive and IsInGroup() then return math.max(1, math.min(40, GetNumGroupMembers())), true end
	return HOME.size or Z:PreviewSize(), false
end

-- Aperçu du profil prévu (réglage sizePreview) : le profil que la miniature emprunte pour la taille montrée, ou nil (les
-- réglages du moment). En groupe, jamais : elle montre le vrai groupe tel qu'il est. 2e réponse : le profil prévu,
-- même s'il est déjà en cours ; 3e : la taille.
function HOME.SizeProfile()
	local count, grouped = HOME.RaidCount()
	if grouped or not (Z.db.sizePreview and Z.db.autoProfile) then return nil end
	local size = Z.groupSizes[#Z.groupSizes]
	for _, step in ipairs(Z.groupSizes) do if count <= step then size = step break end end
	local wanted = Z:WantedProfile(tostring(size))
	return wanted ~= Z.db.activeProfile and wanted or nil, wanted, size
end
HOME.SIZE_NOTE = { "Profil montré par la miniature", "Ce que montre le cadre de raid de l'Accueil : vos réglages du moment, ou le profil prévu pour la taille choisie. Rien n'est chargé." }
function HOME.SizeText()
	if not Z.db.sizePreview then return L["La taille du groupe montré garde l'apparence de votre profil en cours."] end
	if not Z.db.autoProfile then
		return "|cffffb347" .. L["Les profils automatiques sont coupés : aucun profil n'est prévu. Allumez-les dans Profils et partage."] .. "|r"
	end
	if select(2, HOME.RaidCount()) then return L["En groupe : votre vrai groupe, avec vos réglages du moment."] end
	local shown, wanted, size = HOME.SizeProfile()
	if shown then
		return L["Aperçu du profil « %s », prévu pour %d joueurs. Il n'est pas chargé : un clic sur la légende mène aux réglages de votre profil en cours."]:format(shown, size)
	end
	if wanted then return L["« %s », prévu pour %d joueurs, est déjà votre profil en cours."]:format(wanted, size) end
	return L["Aucun profil prévu pour %d joueurs : vos réglages du moment."]:format(size)
end

-- Une valeur lisible (jamais secrète), sinon nil : rien n'est comparé sur une valeur secrète
function HOME.Readable(value)
	if value == nil or Z.IsSecret(value) then return nil end
	return value
end

-- Les joueurs de la miniature. En groupe : vos vrais joueurs, leur nom, leur classe, leur rôle (Z.UnitRole) et leur
-- groupe de raid (GetRaidRosterInfo, comme Assign.lua), chacun lu seulement s'il est lisible (jamais une valeur
-- secrète : à sa place, celle du faux joueur de même place) ; jamais leur vie ni leurs auras. Seul : le faux groupe du
-- mode test (mêmes classes, rôles et noms).
function HOME.RaidMembers(count, grouped)
	local list = {}
	for i = 1, count do
		local class, role, name = Z.PreviewMember(i)
		local m = { index = i, class = class, role = role or "DAMAGER", name = name, group = math.ceil(i / 5),
			me = i == 2, pet = HOME.PET_CLASSES[class] }
		if grouped then
			local raid = IsInRaid()
			local unit = raid and "raid" .. i or (i == 1 and "player" or "party" .. (i - 1))
			local petUnit = raid and "raidpet" .. i or (i == 1 and "pet" or "partypet" .. (i - 1))
			if UnitExists(unit) then
				m.unit, m.me = unit, Z.IsMe(unit) or false
				m.name = HOME.Readable(GetUnitName(unit, false)) or m.name
				m.class = HOME.Readable(select(2, UnitClass(unit))) or m.class
				m.role = Z.UnitRole(unit) or m.role
				if m.role == "NONE" then m.role = "DAMAGER" end
				if raid then m.group = HOME.Readable(select(3, GetRaidRosterInfo(i))) or m.group end
				m.pet = HOME.Readable(UnitExists(petUnit)) or false
				m.real = true
			end
		end
		list[i] = m
	end
	return list
end

-- Les blocs de la miniature, comme les vrais cadres (Frames.lua, HeaderAttributes) : par groupe (« Groupe » seul en
-- groupe de cinq), par rôle dans l'ordre choisi, ou une seule grille ; trié dans chaque bloc. Par rôle, un groupe de
-- cinq reste un seul bloc « Groupe », rangé par rôle (le cadre « Groupe » du jeu, trié par ASSIGNEDROLE : retour en
-- jeu du 07/12, la miniature le coupait en blocs par rôle) ; un raid aussi, en un bloc « Raid » (08/12). Seul, le faux groupe est rangé comme le mode test
-- (Preview.lua, Layout) : par paquets de cinq, quel que soit le rangement, ou en une grille (retour en jeu du 07/12 :
-- par rôle, le faux groupe de 40 laissait des trous, loin des huit groupes pleins du mode test)
function HOME.RaidBlocks(count, grouped)
	local db = Z.db
	local member = HOME.RaidMembers(count, grouped)
	local rank = {}
	local n = 0
	for class in Z.ClassOrder():gmatch("[^,]+") do n = n + 1; rank[class] = n end
	local sort = db.sortOrder
	if db.layout == "ROLE" and sort == "CLASS" then sort = "NAME" end -- comme les vrais cadres : par nom dans chaque rôle
	local party = count <= 5
	if not grouped then sort = db.sortOrder end -- (faux groupe : trié comme le mode test, Preview.lua Order)
	local roleRank -- vrai groupe ou raid rangé par rôle : le rôle d'abord, dans l'ordre choisi
	if grouped and db.layout == "ROLE" then
		roleRank = {}
		local r = 0
		for role in (db.roleOrder .. ",NONE"):gmatch("[^,]+") do r = r + 1; roleRank[role] = r end
	end
	local function before(a, b)
		if roleRank and a.role ~= b.role then return (roleRank[a.role] or 99) < (roleRank[b.role] or 99) end
		if sort == "CLASS" and a.class ~= b.class then return (rank[a.class] or 99) < (rank[b.class] or 99) end
		if sort == "INDEX" or a.name == b.name then return a.index < b.index end
		return a.name < b.name
	end
	local blocks = {}
	local function Add(label, list, group)
		if #list == 0 then return end
		table.sort(list, before)
		blocks[#blocks + 1] = { label = label, list = list, group = group }
	end
	if db.layout == "GRID" then
		Add(L["Raid"], member)
	elseif db.layout == "ROLE" and grouped and not party then
		Add(L["Raid"], member) -- (comme les vrais cadres : tout le raid en colonnes de 5, rôle par rôle)
	elseif party then
		Add(L["Groupe"], member)
	else
		for g = 1, 8 do
			local list = {}
			for _, m in ipairs(member) do if m.group == g then list[#list + 1] = m end end
			Add(L["Groupe %d"]:format(g), list, g)
		end
	end
	return blocks
end

-- Les six lignes de la légende : repère, nom, réglage (sa valeur, son chapitre)
function HOME.RaidLegend(width, height, marks)
	local db = Z.db
	local function YesNo(v) return L[v and "Oui" or "Non"] end
	local layout = UI.Describe("layout", db.layout) .. ", " .. (UI.Describe("horizontal", db.horizontal) or ""):gsub("^[A-Z]", string.lower)
	return {
		-- (la forme se choisit sur ses vignettes, hors de la liste des chapitres : son chapitre est donné ici)
		{ marks[1] and 1, "Forme des cases", "shape", (UI.Describe("shape", db.shape) or "") .. ", " .. width .. " × " .. height, "Apparence" },
		{ marks[2] and 2, "Rangement des joueurs", "layout", layout },
		{ marks[3] and 3, "Barre de mana", "manaBars", UI.Describe("manaBars", db.manaBars) },
		{ marks[4] and 4, "Mes buffs sur les cases", "missingBuffs", YesNo(db.missingBuffs) },
		{ nil, "Synchronisation entre joueurs", "syncEnabled", YesNo(db.syncEnabled) },
		{ nil, "Thème des fenêtres", "windowTheme", UI.Describe("windowTheme", db.windowTheme) },
	}
end

-- Une ligne de la légende : bouton sur toute sa largeur, éclairé au survol
function HOME.RaidLine(box)
	local line = CreateFrame("Button", nil, box)
	line:SetHeight(HOME.RAID.LINE_H)
	line.hover = UI.Tex(line, "BACKGROUND", 1, 1, 1, 0.05)
	line.hover:SetAllPoints()
	line.hover:Hide()
	line.mark = HOME.RaidMark(line)
	line.mark:SetPoint("TOPLEFT", 0, -3)
	line.dot = UI.Text(line, 11)
	line.dot:SetPoint("CENTER", line.mark, "CENTER")
	line.dot:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	line.dot:SetText("·")
	line.name = UI.Text(line, 11.5)
	line.name:SetPoint("TOPLEFT", HOME.RAID.MARK + 8, -2)
	line.name:SetPoint("RIGHT", -14, 0)
	line.name:SetJustifyH("LEFT")
	line.name:SetWordWrap(false)
	line.name:SetTextColor(HOME.RAID.TEXT[1], HOME.RAID.TEXT[2], HOME.RAID.TEXT[3])
	line.value = UI.Text(line, 10.5)
	line.value:SetPoint("TOPLEFT", HOME.RAID.MARK + 8, -16)
	line.value:SetPoint("RIGHT", -14, 0)
	line.value:SetJustifyH("LEFT")
	line.value:SetWordWrap(false)
	line.go = UI.Text(line, 12)
	line.go:SetPoint("RIGHT", -2, 0)
	line.go:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	line.go:SetText("›")
	line:SetScript("OnEnter", function(self)
		self.hover:Show()
		if witness then witness.Explain(self, self.name:GetText(), self.help) end
	end)
	line:SetScript("OnLeave", function(self)
		self.hover:Hide()
		LeaveHelp(self)
	end)
	line:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
		if Z:GoToOption(self.key) then return end
		for index, chapter in ipairs(chapters) do -- réglage hors de la liste (la forme) : par son chapitre
			if chapter.name == self.chapter then
				UI.Reopen(window)
				window.GoToSetting(self.key, index)
			end
		end
	end)
	return line
end

-- Cadre sombre des bandes (palette fixe, quel que soit le thème)
function HOME.RaidPanel(parent)
	local B = UI.BAND
	local f = CreateFrame("Frame", nil, parent)
	f.inkStop = true
	f.bg = UI.Tex(f, "BACKGROUND", B.BG[1], B.BG[2], B.BG[3], 1)
	f.bg:SetAllPoints()
	f.border = UI.Border(f, 1)
	f.border:SetColor(B.LINE[1], B.LINE[2], B.LINE[3], 1)
	return f
end

function HOME.RaidFrame(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 200)
	-- « Seul, montrer : 5 10 20 40 » : une petite rangée de choix, le choisi marqué comme dans « Mode test » sous la
	-- case témoin (fond d'accent, bouton du jeu ou plaque dorée selon le thème : retour en jeu du 07/12, le trait
	-- d'or seul disparaissait sous la plaque des boutons du thème Druide), même valeur que « Mode test »
	box.size = CreateFrame("Frame", nil, box)
	box.size:SetSize(width, 22)
	box.size:SetPoint("TOPLEFT")
	box.size.label = UI.Label(box.size, 11, nil, "dim")
	box.size.label:SetPoint("LEFT", LINE.INDENT, 0)
	box.size.label:SetText(L["Seul, montrer :"])
	local strip = CreateFrame("Frame", nil, box.size)
	strip:SetPoint("LEFT", LINE.INDENT + math.ceil(box.size.label:GetStringWidth()) + 8, 0)
	strip.bg = UI.Paint(UI.Tex(strip, "BACKGROUND"), "panel")
	strip.bg:SetAllPoints()
	strip.border = UI.Paint(UI.Border(strip, 1), "line")
	local seg = { segments = {}, strip = strip }
	local x = 2
	for i, count in ipairs(HOME.RAID.SIZES) do
		local b = UI.Button(strip, tostring(count), 30, 18, function()
			if HOME.size == count then return end
			HOME.size = count
			box:Update()
		end)
		b.value = count
		b.label:SetJustifyH("CENTER")
		b.label:SetFont(UI.Font(), 11, "")
		b.tip = L["Faux groupe de %d joueurs."]:format(count)
		UI.Paint(b.bg, "accent", 0.85) -- fond du choix sélectionné, comme UI.Segmented
		b:SetPoint("LEFT", x, 0)
		x = x + 30 + 2
		UI.Style(b, "segment")
		seg.segments[i] = b
	end
	strip:SetSize(x, 22)
	function seg.Update()
		local current, kit = HOME.RaidCount(), UI.Kit()
		for _, b in ipairs(seg.segments) do
			b.selected = b.value == current
			UI.styles.segment(b, kit)
		end
	end
	box.seg = seg
	Explain(box.size, L["Taille du groupe montré"], HOME.SIZE_HELP)
	Register(page, L["Taille du groupe montré"], box.size, L[HOME.SIZE_HELP])

	box.frame = HOME.RaidPanel(box)    -- la miniature (et la légende à côté, jusqu'à 10 joueurs en colonnes)
	box.legend = HOME.RaidPanel(box)   -- la légende dessous, sur deux colonnes
	box.holder = CreateFrame("Frame", nil, box.frame) -- les cases, réduites d'un bloc
	box.cells, box.labels, box.lines, box.marks, box.pets, box.panels, box.boxes = {}, {}, {}, {}, {}, {}, {}
	for n = 1, 4 do box.marks[n] = HOME.RaidMark(box.frame, n) end
	-- Repères sur la miniature : chacun fait comme sa ligne de légende (éclairée au survol, un clic mène au
	-- réglage) ; les cases mènent au repère 1, la forme des cases. Rien ne se règle sur le dessin.
	local function Lead(frame, n)
		frame:EnableMouse(true)
		frame:SetScript("OnEnter", function()
			local line = box.lines[n]
			if not line then return end
			line:GetScript("OnEnter")(line)
			UI.GoTip(frame, line.name:GetText())
		end)
		frame:SetScript("OnLeave", function()
			local line = box.lines[n]
			if line then line:GetScript("OnLeave")(line) end
			if GameTooltip:GetOwner() == frame then GameTooltip:Hide() end
		end)
		frame:SetScript("OnMouseUp", function(_, button) -- (relâché hors du dessin : rien, comme un vrai bouton)
			local line = box.lines[n]
			if line and button == "LeftButton" and frame:IsMouseOver() then line:Click() end
		end)
	end
	for n = 1, 4 do Lead(box.marks[n], n) end
	Lead(box.holder, 1)

	-- (C84 : dessiné comme en raid au-delà de 5 joueurs : les icônes hors de la case y restent dans la case)
	function box:Update()
		local name = HOME.SizeProfile()
		self.profile = name
		local function Draw() Z.WithMembers((HOME.RaidCount()), function() self:Paint() end) end
		if name then Z.WithProfile(name, Draw) else Draw() end
		-- (hauteur posée réglages rendus : la page qui se range relit vos vrais réglages)
		Fit(self, self.tall)
		if HOME.sizeNote and HOME.sizeNote:IsVisible() then HOME.sizeNote:Write() end
	end
	function box:Paint()
		local db = Z.db
		local count, grouped = HOME.RaidCount()
		self.size:SetShown(not grouped)
		self.seg:Update()
		local w, h = Z.CellSize(count)
		local sp = db.spacing
		local grid = db.layout == "GRID"
		local perColumn = grid and db.gridSize or 5
		local rows = db.horizontal
		local labelH = db.showGroupLabels and HOME.RAID.LABEL_H or 0
		-- entre deux blocs : l'écart des cases, plus le débord de deux fonds de groupe (comme les vrais cadres)
		local apart = sp + (db.groupPanel and 6 or 0)
		local blocks = HOME.RaidBlocks(count, grouped)
		-- familiers (comme le mode test, Preview.lua) : en groupe de cinq, chacun en face de son maître ; en raid, une
		-- colonne après les groupes (« En raid aussi »)
		local party = count <= 5
		local petW, petH = Z.PetSize()
		local petGap = Z.PetGap()
		local partyPets = party and db.pets ~= "OFF"
		local raidPets = not party and db.pets == "RAID"
		local side, petSide = Z.SideRoom(w, h), Z.SideRoom(petW, petH) -- icônes hors de la case, à droite de chacune
		local owners, petUsed = {}, 0
		-- cases à leur place, bloc par bloc (à l'échelle 1, dans le cadre réduit ensuite)
		local used, labelUsed, x0, y0 = 0, 0, 0, 0
		local fullW, fullH = 0, 0
		-- un buff de groupe de votre classe, suivi (aucun : pas de repère 4), montré seulement sur qui il concerne
		local buff
		for _, check in ipairs(db.missingBuffs and Z.buffChecks or {}) do
			if not buff and check.icon and not check.weapon and not check.self and Z.BuffFollowed(check) then buff = check end
		end
		local marks = {}
		local first, firstLabel, manaCell, buffCell, firstLabelX
		local wrap, line = Z.GroupWrap(), 0 -- groupes par rangée (rangement par groupe, en raid)
		for b, block in ipairs(blocks) do
			local n = #block.list
			local on = wrap and block.group and math.floor((block.group - 1) / wrap) or 0
			if on ~= line then
				line = on
				x0, y0 = Z.GroupSpot(on * wrap, w, h, labelH)
			end
			-- place d'un familier en face de son maître : seulement dans un bloc où quelqu'un en a un (retour en jeu,
			-- 07/12 : réservée partout, elle écartait les blocs et réduisait la miniature jusqu'à la rendre illisible)
			local petRoom, petDrop = 0, 0
			if partyPets then for _, m in ipairs(block.list) do if m.pet then petRoom, petDrop = Z.PetRoom() break end end end
			if petRoom == 0 then petRoom = side end -- (la place des familiers compte déjà celle des icônes)
			local columns, slots = math.ceil(n / perColumn), math.min(n, perColumn)
			local bw = rows and slots * (w + sp + petRoom) - sp or columns * (w + sp + petRoom) - sp
			local bh = rows and columns * (h + sp + petDrop) - sp or slots * (h + sp) - sp
			if labelH > 0 then
				labelUsed = labelUsed + 1
				local label = self.labels[labelUsed] or UI.Text(self.holder, 10)
				self.labels[labelUsed] = label
				label:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
				label:SetText(block.label)
				label:ClearAllPoints()
				label:SetPoint("BOTTOM", self.holder, "TOPLEFT", x0 + math.min(bw, w) / 2, -(y0 + labelH - 2))
				label:Show()
				if not firstLabel then firstLabel, firstLabelX = label, math.min(bw, w) / 2 - label:GetStringWidth() / 2 end
			end
			for k, m in ipairs(block.list) do
				used = used + 1
				local cell = self.cells[used] or Z.FakeCell(self.holder)
				self.cells[used] = cell
				local col, slot = math.floor((k - 1) / perColumn), (k - 1) % perColumn
				local cx = rows and slot * (w + sp + petRoom) or col * (w + sp + petRoom)
				local cy = rows and col * (h + sp + petDrop) or slot * (h + sp)
				local health = HOME.RAID_HEALTH[(m.index - 1) % #HOME.RAID_HEALTH + 1]
				-- buff de groupe manquant sur un joueur de dégâts blessé, s'il le concerne (buff de mana : classe à mana)
				local missing = buff and not m.me and m.role == "DAMAGER" and health < 90
					and (not Z.BuffNeedsMana(buff) or not Z.classPower[m.class])
				Z.DrawFakeCell(cell, m.index, false, w, h, nil, Z.FakePose({ health = health, class = m.class,
					name = m.name, role = m.role, buffs = missing and { [buff] = true } or {} }))
				cell:ClearAllPoints()
				cell:SetPoint("TOPLEFT", self.holder, "TOPLEFT", x0 + cx, -(y0 + labelH + cy))
				cell:Show()
				first = first or cell
				if cell.powerShown and not manaCell then manaCell = cell end
				if missing and not buffCell then buffCell = cell end
				if m.pet and (partyPets or raidPets) then owners[#owners + 1] = { cell, m } end
			end
			-- fond du groupe (réglage groupPanel), autour du bloc : celui des vraies cases
			local panel = self.panels[b]
			local area = self.boxes[b] or CreateFrame("Frame", nil, self.holder)
			self.boxes[b] = area
			area:ClearAllPoints()
			area:SetPoint("TOPLEFT", self.holder, "TOPLEFT", x0, -(y0 + labelH))
			area:SetSize(bw, bh)
			if db.groupPanel then
				panel = panel or Z.BuildPanel(self.holder)
				self.panels[b] = panel
				Z.StylePanel(panel, area, area)
				panel:Show()
			elseif panel then
				panel:Hide()
			end
			fullW = math.max(fullW, x0 + bw)
			fullH = math.max(fullH, y0 + labelH + bh)
			if rows then y0 = y0 + labelH + bh + apart else x0 = x0 + bw + apart end
		end
		for b = #blocks + 1, #self.panels do if self.panels[b] then self.panels[b]:Hide() end end
		local belowTop = fullH + Z.PetsBelowGap() -- (familiers sous le groupe, Z.PetsBelow)
		if rows and wrap and raidPets and #owners > 0 then -- familiers après la dernière rangée utile (Frames.lua)
			fullW = math.max(fullW, (Z.GroupSpot(Z.LastWrap(not grouped and math.ceil(count / 5) or nil), w, h, labelH)) + perColumn * (w + sp + side) - sp)
		end
		-- familiers : la case pâle de la couleur de son maître, sans chiffre de vie
		for k, owner in ipairs(owners) do
			local cell, m = owner[1], owner[2]
			petUsed = petUsed + 1
			local pet = self.pets[petUsed]
			if not pet then
				pet = Z.FakeCell(self.holder)
				pet.isPet = true
				self.pets[petUsed] = pet
			end
			Z.DrawFakeCell(pet, m.index, false, petW, petH, nil, Z.FakePose({ health = 100, class = m.class, role = "DAMAGER" }))
			if db.color == "CLASS" then pet.hp:SetStatusBarColor(Z.PetColor(m.class)) end
			pet.role:Hide() pet.class:Hide() pet.leader:Hide()
			pet.text:SetText("")
			pet:ClearAllPoints()
			if party and Z.PetsBelow() then -- sous le groupe, serrés, comme le mode test (C84)
				pet.name:SetText(m.name)
				pet:SetPoint("TOPLEFT", self.holder, "TOPLEFT", 0, -(belowTop + (k - 1) * (petH + sp)))
			elseif party then
				pet.name:SetText(L["Familier"])
				Z.PlacePet(pet, cell)
			else
				pet.name:SetText(m.name) -- en raid : le nom du maître, comme le mode test
				local column, line = math.floor((k - 1) / perColumn), (k - 1) % perColumn
				local px, py
				if rows then
					px = fullW + petGap + line * (petW + sp + petSide)
					py = labelH + column * (h + sp) + math.floor((h - petH) / 2)
				else
					px = fullW + petGap + column * (petW + sp + petSide)
					py = labelH + line * (h + sp) + math.floor((h - petH) / 2)
				end
				pet:SetPoint("TOPLEFT", self.holder, "TOPLEFT", px, -py)
			end
			pet:Show()
		end
		for i = petUsed + 1, #self.pets do self.pets[i]:Hide() end
		if party and Z.PetsBelow() and #owners > 0 then -- (sous le groupe : le dessin s'allonge)
			fullH = belowTop + #owners * (petH + sp) - sp
		end
		if raidPets and #owners > 0 then -- la colonne des familiers élargit le dessin
			local columns = math.ceil(#owners / perColumn)
			fullW = fullW + petGap + (rows and math.min(#owners, perColumn) or columns) * (petW + sp + petSide) - sp
		end
		for i = used + 1, #self.cells do self.cells[i]:Hide() end
		for i = labelUsed + 1, #self.labels do self.labels[i]:Hide() end
		self.holder:SetSize(math.max(1, fullW), math.max(1, fullH))
		self.holder:SetAlpha(db.frameAlpha / 100)

		-- repères d'or, posés sur les cases (hors du cadre réduit : ils gardent leur taille)
		local M = self.marks
		marks[1], marks[3], marks[4] = first, manaCell, buffCell
		marks[2] = firstLabel or first
		M[1]:ClearAllPoints() M[1]:SetPoint("CENTER", first, "TOPLEFT", -1, 1)
		M[3]:ClearAllPoints()
		if manaCell then M[3]:SetPoint("CENTER", manaCell, "BOTTOMRIGHT", 1, -1) end
		-- repère 4 sur l'icône du buff à reposer, là où la forme la place (C82 : accroché au coin bas gauche de la
		-- case, il restait à l'ancienne place après le nouveau placement des icônes de la 1.68.0)
		M[4]:ClearAllPoints()
		local buffIcon = buffCell and buffCell.buffList and buffCell.buffList[1]
		if buffIcon and buffIcon:IsShown() then M[4]:SetPoint("CENTER", buffIcon, "TOPLEFT", -1, 1)
		elseif buffCell then M[4]:SetPoint("CENTER", buffCell, "BOTTOMLEFT", -1, -1) end
		for n = 1, 4 do M[n]:SetShown(marks[n] ~= nil) M[n]:SetFrameLevel(self.holder:GetFrameLevel() + 60) end

		-- échelle, et légende à côté ou dessous
		local big = count > 10 or rows
		local room = big and width - 2 * HOME.RAID.PAD or width - 2 * HOME.RAID.PAD - HOME.RAID.LEGEND_W - HOME.RAID.GAP
		local k = math.max(rows and wrap and 0.1 or HOME.RAID.MIN_SCALE, math.min(1, room / fullW)) -- (plusieurs rangées de lignes : très large)
		self.holder:SetScale(k)
		-- repère 2 devant l'étiquette du premier bloc ; trop près du bord de la case (miniature très réduite), il
		-- passerait sur le repère 1 : il se met alors après l'étiquette ; sans étiquette, sur la première case
		M[2]:ClearAllPoints()
		if not firstLabel then M[2]:SetPoint("CENTER", first, "TOPRIGHT", 1, 1)
		elseif firstLabelX * k < 2 * HOME.RAID.MARK + 4 then M[2]:SetPoint("LEFT", firstLabel, "RIGHT", 3, 0)
		else M[2]:SetPoint("RIGHT", firstLabel, "LEFT", -3, 0) end
		self.holder:ClearAllPoints()
		local top = self.size:IsShown() and 28 or 0
		self.frame:ClearAllPoints()
		self.frame:SetPoint("TOPLEFT", 0, -top)
		self.frame:SetPoint("TOPRIGHT", 0, -top)
		local legend = HOME.RaidLegend(w, h, marks)
		local inside = not big
		local lineParent = inside and self.frame or self.legend
		local columns = inside and 1 or 2
		local lineW = inside and HOME.RAID.LEGEND_W or math.floor((width - 2 * HOME.RAID.PAD - HOME.RAID.GAP) / 2)
		for i, entry in ipairs(legend) do
			local line = self.lines[i] or HOME.RaidLine(lineParent) -- créées une fois, posées dans le cadre ou dessous
			self.lines[i] = line
			if line:GetParent() ~= lineParent then line:SetParent(lineParent) end
			local chapter = entry[5] or Z.TabOfSetting(entry[3]) or ""
			line.key, line.chapter = entry[3], chapter
			line.mark:SetShown(entry[1] ~= nil)
			line.mark.text:SetText(entry[1] or "")
			line.dot:SetShown(entry[1] == nil)
			line.name:SetText(L[entry[2]])
			line.value:SetText(HOME.RAID.VALUE:format(entry[4] or "", L[chapter]))
			line.help = L[HOME.RAID_HELP]:format(L[chapter])
			line:SetWidth(lineW)
			line:ClearAllPoints()
			local c, r = (i - 1) % columns, math.floor((i - 1) / columns)
			if inside then
				line:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -HOME.RAID.PAD, -HOME.RAID.PAD - (i - 1) * HOME.RAID.LINE_H)
			else
				line:SetPoint("TOPLEFT", self.legend, "TOPLEFT", HOME.RAID.PAD + c * (lineW + HOME.RAID.GAP), -8 - r * HOME.RAID.LINE_H)
			end
			line:Show()
		end
		local drawnH = fullH * k
		local frameH
		if inside then
			frameH = math.max(drawnH, #legend * HOME.RAID.LINE_H) + 2 * HOME.RAID.PAD
			self.holder:SetPoint("LEFT", self.frame, "LEFT", HOME.RAID.PAD / k, 0)
			self.legend:Hide()
		else
			frameH = drawnH + 2 * HOME.RAID.PAD
			self.holder:SetPoint("TOP", self.frame, "TOP", 0, -HOME.RAID.PAD / k)
			self.legend:ClearAllPoints()
			self.legend:SetPoint("TOPLEFT", self.frame, "BOTTOMLEFT", 0, -8)
			self.legend:SetPoint("TOPRIGHT", self.frame, "BOTTOMRIGHT", 0, -8)
			self.legend:SetHeight(math.ceil(#legend / 2) * HOME.RAID.LINE_H + 16)
			self.legend:Show()
		end
		self.frame:SetHeight(math.floor(frameH + 0.5))
		self.scale = k
		self.tall = top + self.frame:GetHeight() + (inside and 0 or 8 + self.legend:GetHeight())
	end
	box:Update()
	-- Le groupe change pendant que l'Accueil est ouvert : la miniature suit, une fois le groupe stable (Core.lua) ;
	-- fenêtre fermée ou autre chapitre, rien (elle se redessine à l'ouverture)
	function box.OnRoster()
		if box:IsVisible() then box:Update() end
	end
	Z:OnRosterSettled(box.OnRoster)
	HOME.raidBox = box
	return box
end
-- La phrase sous l'interrupteur, relue à chaque réglage changé ; la miniature ne se redessine que si le profil montré change
do
	local Note = ReadNote(HOME.SizeText, HOME.SIZE_NOTE[1], HOME.SIZE_NOTE[2])
	function HOME.SizeNote(page, width)
		local note = Note(page, width)
		note.Write = note.Update
		function note:Update()
			self:Write()
			local raid = HOME.raidBox
			if raid and raid:IsVisible() and raid.profile ~= (HOME.SizeProfile()) then raid:Update() end
		end
		HOME.sizeNote = note
		return note
	end
end

----------------------------------------------------------------------------------------------------
-- Vos raccourcis (maquette, illBinds) : les raccourcis de la spécialisation active (Z:Bindings), dessinés. La souris
-- si vous cliquez (boutons 1 à 5, et les touches Bouton 6 et plus ou la molette, qui sont des boutons de la souris),
-- ses boutons de côté seulement s'ils servent ; les touches du clavier en capuchons, avec leurs modificateurs. Un
-- bouton utilisé sans modificateur prend l'icône de son sort (sous un masque de la forme du bouton) ; la molette est
-- en or si elle sert (molette ou clic milieu). Souris et clavier côte à côte, le clavier dessous s'il manque de la
-- place. Images de la souris : outils/souris.py. Redessiné à l'ouverture et à chaque changement de raccourci
-- (Z.RefreshClicks, appelé par ApplyClicks, donc aussi au changement de talents) ; rien quand l'Accueil est fermé.
----------------------------------------------------------------------------------------------------
HOME.BINDS = { PAD_TOP = 13, PAD_BOTTOM = 9, PAD_X = 12, GAP = 26, SIDE_GAP = 12, LABEL_GAP = 7, KEY_ROW = 8, KEY_COL = 18,
	ICON = 12, CAP_H = 24, MOUSE_W = 54, MOUSE_H = 84, ART_W = 64, ART_H = 128, SIDE_H = 11, TINT = 0.6,
	BODY = { 0.110, 0.114, 0.129 }, EDGE = { 0.420, 0.435, 0.471 }, IDLE = { 0.165, 0.173, 0.192 },
	WHEEL = { 0.784, 0.627, 0.251 }, GRAY = { 0.553, 0.553, 0.553 }, TEXT = { 0.925, 0.925, 0.925 },
	KEY = { 0.910, 0.910, 0.910 }, MOD = { 0.722, 0.722, 0.722 }, ART = "Interface\\AddOns\\Lyorune\\Media\\" }
HOME.BINDS_HELP = "Le dessin suit vos raccourcis : la souris si vous cliquez, ses boutons de côté s'ils servent, les touches si vous jouez au clavier. Le sort part toujours sur la case survolée. En gris dessous : les touches de vos barres du jeu qui lancent un de vos sorts sur un allié ; elles partent sur votre cible, ou sur la case survolée avec « Lancer sur survol » du jeu ou une macro « Lyo: ». Lyorune ne change jamais ces touches."
HOME.BINDS_EXTERNAL = "Clique ou le clic-soin du jeu gère vos clics (« Laisser Clique ou le jeu gérer les clics », dans Sorts et raccourcis) : Lyorune ne lance aucun sort sur ses cases."
HOME.BINDS_EMPTY = "Aucun raccourci dans cette spécialisation."
HOME.MODIFIER_PREFIX = { "ALT%-", "CTRL%-", "SHIFT%-", "META%-" }
HOME.BARS_GAP, HOME.BARS_HEAD = 14, 18 -- touches des barres : écart sous le dessin, place de leur titre
HOME.BARS_ALPHA = 0.7 -- « liste grise » (plan accepté le 07/12)

-- Touches des barres du jeu (10e2b, plan accepté par l'auteur le 07/12) : nom de la touche de chaque bouton de barre
-- et première case de sa barre. Barre principale en tête : une touche déjà vue n'est pas reprise.
HOME.BARS = { { "ACTIONBUTTON", 1 }, { "MULTIACTIONBAR1BUTTON", 61 }, { "MULTIACTIONBAR2BUTTON", 49 },
	{ "MULTIACTIONBAR3BUTTON", 25 }, { "MULTIACTIONBAR4BUTTON", 37 }, { "MULTIACTIONBAR5BUTTON", 145 },
	{ "MULTIACTIONBAR6BUTTON", 157 }, { "MULTIACTIONBAR7BUTTON", 169 } }

-- Une valeur lisible (jamais une valeur secrète du jeu)
function HOME.Plain(value)
	return value ~= nil and not (issecretvalue and issecretvalue(value))
end

-- Le sort d'une case de barre : un sort, ou le sort d'une macro (le jeu donne le sort avec « spell » en 3e
-- réponse, un client plus ancien le numéro de la macro : GetMacroSpell)
function HOME.SlotSpell(slot)
	local kind, id, sub = GetActionInfo(slot)
	if not (HOME.Plain(kind) and HOME.Plain(id)) or (kind ~= "spell" and kind ~= "macro") then return nil end
	if kind == "macro" then
		if sub == nil then id = GetMacroSpell and GetMacroSpell(id) -- (client plus ancien : le numéro de la macro)
		elseif not (HOME.Plain(sub) and sub == "spell") then return nil end -- (un objet, ou une réponse secrète)
		if not HOME.Plain(id) then return nil end
	end
	local name = type(id) == "number" and C_Spell.GetSpellName(id)
	return HOME.Plain(name) and name or nil, kind == "macro"
end

-- Les touches de mes barres qui lancent un de mes sorts pour un allié (Z:KnownSpells) : { kind = "key", key, value,
-- hover, slot }. hover : le sort part sur la case survolée (réglage du jeu « Lancer sur survol », CVar enableMouseoverCast,
-- ou une macro « Lyo: », nommée par GetActionText).
-- Rien n'est changé : ni ces touches, ni les raccourcis de Lyorune.
function HOME.BarKeys()
	if not (GetBindingKey and GetActionInfo) then return {} end
	local mine -- mes sorts pour un allié, lus du grimoire à la première touche qui lance un sort
	local hoverCast = GetCVarBool and GetCVarBool("enableMouseoverCast") == true
	local list, seen = {}, {}
	for _, bar in ipairs(HOME.BARS) do
		for i = 1, 12 do
			local key = GetBindingKey(bar[1] .. i)
			if HOME.Plain(key) and key ~= "" and not seen[key] then
				local slot = bar[2] + i - 1
				local name, macro = HOME.SlotSpell(slot)
				if name and not mine then
					mine = {}
					for _, spell in ipairs(Z:KnownSpells()) do mine[spell.name] = true end
				end
				if name and mine[name] then
					seen[key] = true
					local text = macro and GetActionText and GetActionText(slot)
					local lyo = HOME.Plain(text) and type(text) == "string" and text:sub(1, 4) == "Lyo:"
					list[#list + 1] = { kind = "key", key = key, value = name, hover = hoverCast or lyo, slot = slot }
				end
			end
		end
	end
	return list, hoverCast
end

-- « Vos raccourcis : Restauration » : le nom de la spécialisation active, s'il est connu
function HOME.BindsTitle()
	local name = Z:SpecName()
	if name == "?" or name:find("^n° ") then return "" end
	return " : " .. name
end

-- Icône de ce que lance un raccourci : le sort, l'icône d'une macro ; nil pour Cibler, Menu, Arrêter (carré gris)
function HOME.BindIcon(value)
	if type(value) ~= "string" or value == "" then return nil end
	local ref = Z.MacroRef(value)
	if ref then
		local macro = Z:FindMacro(ref)
		return macro and Z:MacroIcon(macro.body) or nil
	end
	if value:sub(1, 1) == "@" then return nil end
	if Z.IsMacro(value) then return Z:MacroIcon(value) end
	return C_Spell.GetSpellTexture(Z.SpellOf(value))
end

-- Numéro du sort que lance vraiment un raccourci (Z.CastOf : un rang fixe appris, sinon le rang le plus haut), pour
-- la bulle du sort du jeu ; nil pour une macro, Cibler, Menu du joueur (« @... »)
function HOME.SpellID(value)
	if type(value) ~= "string" or value == "" or value:sub(1, 1) == "@" or Z.IsMacro(value) then return nil end
	local cast = Z.CastOf(value)
	if type(cast) == "number" then return cast end
	local info = C_Spell.GetSpellInfo(cast)
	return type(info) == "table" and type(info.spellID) == "number" and info.spellID or nil
end

-- Un élément du dessin des raccourcis (étiquette, ligne du clavier, bouton de la souris) : sa bulle dit chaque
-- raccourci qu'il montre (f.binds), un clic mène à la ligne du premier dans « Mes raccourcis ». Une touche de mes
-- barres du jeu (binding.slot) : la bulle de la case du jeu (GameTooltip:SetAction), sans clic (ce n'est pas un raccourci de Lyorune).
function HOME.BindEnter(f)
	local list = f.binds
	if not (list and list[1]) then return end
	if f.hover and not list[1].slot then f.hover:Show() end -- (une touche des barres n'a pas de clic : pas éclairée)
	GameTooltip:SetOwner(f, "ANCHOR_TOP")
	if list[1].slot then
		GameTooltip:SetAction(list[1].slot)
	else
		for i, binding in ipairs(list) do
			local line = Z:TriggerLabel(binding) .. " : " .. SpellText(binding.value)
			if i == 1 then GameTooltip:SetText(line, 1, 1, 1) else GameTooltip:AddLine(line, 1, 1, 1) end
		end
		GameTooltip:AddLine(L["Un clic mène à sa ligne, dans Mes raccourcis."], 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end
function HOME.BindLeave(f)
	if f.hover then f.hover:Hide() end
	if GameTooltip:GetOwner() == f then GameTooltip:Hide() end
end
function HOME.BindClick(f, button)
	local binding = f.binds and f.binds[1]
	-- (relâché hors de l'élément : rien, comme un vrai bouton)
	if button ~= "LeftButton" or not binding or binding.slot or not f:IsMouseOver() then return end
	if Z:GoToBinding(binding) then PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856) end
end
-- Donne la souris à un élément du dessin ; light : éclairé au survol (pas un bouton de la souris, arrondi)
function HOME.Lead(f, light)
	if light then
		f.hover = UI.Tex(f, "BACKGROUND", 1, 1, 1, 0.05)
		f.hover:SetPoint("TOPLEFT", -3, 2)
		f.hover:SetPoint("BOTTOMRIGHT", 3, -2)
		f.hover:Hide()
	end
	f:SetScript("OnEnter", HOME.BindEnter)
	f:SetScript("OnLeave", HOME.BindLeave)
	f:SetScript("OnMouseUp", HOME.BindClick)
	return f
end

-- Ce que fait un raccourci : son bouton de souris (1 à 9...), s'il est fait sans modificateur, s'il est la molette
function HOME.ReadBind(binding)
	if binding.kind == "click" then
		local modifier, n = Z.ParseClickKey(binding.key)
		return tonumber(n), modifier == "", false
	end
	local bare, before = binding.key, nil
	repeat -- (modificateurs dans n'importe quel ordre : « SHIFT-CTRL-F »)
		before = bare
		for _, prefix in ipairs(HOME.MODIFIER_PREFIX) do bare = bare:gsub("^" .. prefix, "") end
	until bare == before
	return tonumber(bare:match("^BUTTON(%d+)$")), bare == binding.key, bare:find("^MOUSEWHEEL") ~= nil
end

-- Vrai pour un raccourci de la souris (un clic, un bouton de côté, la molette), faux pour une touche du clavier
function HOME.IsMouse(binding)
	local button, _, wheel = HOME.ReadBind(binding)
	return button ~= nil or wheel
end

-- Range les raccourcis : ceux de la souris (côté gauche : clic gauche et boutons de côté ; côté droit : clic droit,
-- milieu, molette) et ceux du clavier. Renvoie aussi, pour la souris, la valeur de chaque bouton utilisé sans
-- modificateur (teinte), les boutons de côté qui servent et si la molette sert.
function HOME.SplitBinds(bindings)
	local split = { left = {}, right = {}, keys = {}, plain = {}, sides = {}, wheel = false, byButton = {} }
	local sideSeen = {}
	for _, binding in ipairs(bindings) do
		local button, plain, wheel = HOME.ReadBind(binding)
		if button then -- tous les raccourcis d'un bouton (bulle du bouton dessiné), celui sans modificateur d'abord
			local list = split.byButton[button] or {}
			split.byButton[button] = list
			table.insert(list, plain and 1 or #list + 1, binding)
		end
		if wheel or button == 3 then split.wheel = true end
		if button and button >= 4 and not sideSeen[button] then
			sideSeen[button] = true
			split.sides[#split.sides + 1] = button
		end
		if button and plain and not split.plain[button] then split.plain[button] = binding.value end
		if button == 1 or (button and button >= 4) then split.left[#split.left + 1] = binding
		elseif button or wheel then split.right[#split.right + 1] = binding
		else split.keys[#split.keys + 1] = binding end
	end
	table.sort(split.sides)
	return split
end

-- L'icône d'un sort (12 pixels, bord noir) et son nom, sur une étiquette de la souris ou une ligne du clavier
function HOME.IconSpell(f)
	local B = HOME.BINDS
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetSize(B.ICON, B.ICON)
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.edge = UI.Border(f, 1)
	f.edge:ClearAllPoints()
	f.edge:SetPoint("TOPLEFT", f.icon, "TOPLEFT", -1, 1)
	f.edge:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", 1, -1)
	f.edge:SetColor(0, 0, 0, 1)
	f.spell = UI.Text(f, 12)
	f.spell:SetTextColor(B.TEXT[1], B.TEXT[2], B.TEXT[3])
	f.spell:SetWordWrap(false)
	return f
end

-- Une étiquette de la souris : le nom de la combinaison (petit, gris) au-dessus, puis l'icône et le sort
function HOME.BindLabel(parent)
	local f = HOME.Lead(HOME.IconSpell(CreateFrame("Frame", nil, parent)), true)
	f.combo = UI.Text(f, 10)
	f.combo:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	f.combo:SetWordWrap(false)
	return f
end

-- Pose l'icône d'un raccourci (carré gris sans icône : Cibler, Menu du joueur)
function HOME.SetBindIcon(texture, value)
	local icon = HOME.BindIcon(value)
	if icon then
		texture:SetTexture(icon)
		texture:SetVertexColor(1, 1, 1, 1)
	else
		texture:SetColorTexture(HOME.BINDS.GRAY[1], HOME.BINDS.GRAY[2], HOME.BINDS.GRAY[3], 1)
	end
end

-- Remplit une étiquette ; right : alignée à droite (côté gauche de la souris). Renvoie sa largeur.
function HOME.FillBindLabel(f, binding, right)
	local B = HOME.BINDS
	f.binds = { binding }
	f.combo:SetText(Z:TriggerLabel(binding))
	f.spell:SetText(SpellText(binding.value))
	HOME.SetBindIcon(f.icon, binding.value)
	local comboW, spellW = math.ceil(f.combo:GetStringWidth()), math.ceil(f.spell:GetStringWidth())
	local width = math.max(comboW, 1 + B.ICON + 6 + spellW) -- (1 : le bord noir de l'icône)
	local anchor = right and "RIGHT" or "LEFT"
	f.combo:ClearAllPoints()
	f.combo:SetPoint("TOP" .. anchor, 0, 0)
	-- l'icône à la même hauteur des deux côtés de la souris, le nom centré sur elle
	f.icon:ClearAllPoints()
	if right then f.icon:SetPoint("BOTTOMRIGHT", -(spellW + 6), 2) else f.icon:SetPoint("BOTTOMLEFT", 1, 2) end
	f.spell:ClearAllPoints()
	f.spell:SetPoint("LEFT", f.icon, "RIGHT", 6, 0)
	f:SetSize(width, 28)
	f:Show()
	return width
end

-- Un capuchon de touche : bord gris, bas plus épais, fond sombre (petit et gris pour un modificateur)
function HOME.KeyCap(parent)
	local B = HOME.BINDS
	local cap = CreateFrame("Frame", nil, parent)
	cap:SetHeight(B.CAP_H)
	cap.edge = UI.RoundTex(cap, "BORDER")
	cap.edge:SetAllPoints()
	cap.edge:SetVertexColor(B.EDGE[1], B.EDGE[2], B.EDGE[3], 1)
	cap.fill = UI.RoundTex(cap, "ARTWORK")
	cap.fill:SetPoint("TOPLEFT", 1, -1)
	cap.fill:SetPoint("BOTTOMRIGHT", -1, 3)
	cap.fill:SetVertexColor(B.BODY[1], B.BODY[2], B.BODY[3], 1)
	cap.text = UI.Text(cap, 11)
	cap.text:SetPoint("CENTER", 0, 1)
	cap.text:SetWordWrap(false)
	return cap
end

-- Écrit un capuchon ; renvoie sa largeur (24 au moins, 5 de marge de chaque côté)
function HOME.FillKeyCap(cap, text, modifier)
	local B = HOME.BINDS
	local color = modifier and B.MOD or B.KEY
	cap.text:SetFont(UI.Font(), modifier and 9.5 or 11, "")
	cap.text:SetTextColor(color[1], color[2], color[3])
	cap.text:SetText(text)
	local width = math.max(B.CAP_H, math.ceil(cap.text:GetStringWidth()) + 12)
	cap:SetWidth(width)
	cap:Show()
	return width
end

-- Une ligne du clavier : ses modificateurs, sa touche, puis l'icône et le sort
function HOME.KeyRow(parent)
	local row = HOME.Lead(HOME.IconSpell(CreateFrame("Frame", nil, parent)), true)
	row:SetHeight(HOME.BINDS.CAP_H)
	row.caps = {}
	return row
end

-- Remplit une ligne du clavier ; renvoie sa largeur
function HOME.FillKeyRow(row, binding)
	local B = HOME.BINDS
	row.binds = { binding }
	-- « Ctrl + Maj + F » : un capuchon par mot (coupé sur « + » entouré d'espaces : la touche « + » reste entière)
	local parts, rest = {}, Z:TriggerLabel(binding)
	while true do
		local a, b = rest:find(" + ", 1, true)
		if not a then break end
		parts[#parts + 1] = rest:sub(1, a - 1)
		rest = rest:sub(b + 1)
	end
	parts[#parts + 1] = rest
	local x = 0
	for i, part in ipairs(parts) do
		local cap = row.caps[i] or HOME.KeyCap(row)
		row.caps[i] = cap
		cap:ClearAllPoints()
		cap:SetPoint("LEFT", x, 0)
		x = x + HOME.FillKeyCap(cap, part, i < #parts) + 4
	end
	for i = #parts + 1, #row.caps do row.caps[i]:Hide() end
	x = x + 4
	row.icon:ClearAllPoints()
	row.icon:SetPoint("LEFT", x + 1, 0)
	HOME.SetBindIcon(row.icon, binding.value)
	row.spell:SetText(SpellText(binding.value) .. (binding.note and " (" .. binding.note .. ")" or ""))
	row.spell:ClearAllPoints()
	row.spell:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	local width = x + B.ICON + 6 + math.ceil(row.spell:GetStringWidth())
	row:SetWidth(width)
	row:Show()
	return width
end

-- Une image de la souris (outils/souris.py), posée sur toute la place du dessin, à sa couleur
function HOME.MouseLayer(art, name, layer, color, sub)
	local t = art:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(HOME.BINDS.ART .. name)
	t:SetAllPoints()
	if color then t:SetVertexColor(color[1], color[2], color[3], 1) end
	return t
end

-- La souris : corps, deux boutons (icône du sort sous un masque de leur forme, ou rien), molette, contours ;
-- boutons de côté à part (4 et 5 sur une colonne, 6 et plus sur une 2e colonne à gauche)
function HOME.Mouse(parent)
	local B = HOME.BINDS
	local m = CreateFrame("Frame", nil, parent)
	m.art = CreateFrame("Frame", nil, m)
	m.art:SetSize(B.ART_W, B.ART_H)
	HOME.MouseLayer(m.art, "SourisCorps", "BACKGROUND", B.BODY)
	m.buttons = {}
	for n, name in ipairs({ "SourisGauche", "SourisDroite" }) do
		local icon = m.art:CreateTexture(nil, "BORDER")
		-- l'icône couvre le bouton (de 4,5 à 25,5 sur 4,5 à 34,5 points), le masque garde sa forme arrondie
		icon:SetPoint("TOPLEFT", n == 1 and 4.5 or 28.5, -4.5)
		icon:SetSize(21, 30)
		icon:SetTexCoord(0.15, 0.85, 0, 1)
		local mask = m.art:CreateMaskTexture()
		mask:SetTexture(B.ART .. name, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(m.art)
		icon:AddMaskTexture(mask)
		icon:SetAlpha(B.TINT)
		m.buttons[n] = icon
		-- le bouton prend la souris : ses raccourcis en bulle, un clic mène à sa ligne (HOME.Lead)
		local hit = HOME.Lead(CreateFrame("Frame", nil, m.art))
		hit:SetAllPoints(icon)
		m.hits = m.hits or {}
		m.hits[n] = hit
	end
	m.wheel = HOME.MouseLayer(m.art, "SourisMolette", "ARTWORK", B.IDLE)
	HOME.MouseLayer(m.art, "SourisTrait", "ARTWORK", B.EDGE, 1)
	m.sides = {}
	return m
end

-- Teinte d'un bouton : l'icône de son sort (carré gris sans icône), ou rien s'il ne sert pas sans modificateur
function HOME.TintButton(texture, value)
	texture:SetShown(value ~= nil)
	if value then HOME.SetBindIcon(texture, value) end
end

-- Dessine la souris de « split » ; renvoie sa largeur (avec ses boutons de côté)
function HOME.DrawMouse(m, split)
	local B = HOME.BINDS
	local side, column = #split.sides > 0, false
	for _, n in ipairs(split.sides) do column = column or n > 5 end
	local shift = side and (column and 16 or 4) or 0 -- place des boutons de côté, à gauche du corps
	local width = B.MOUSE_W + shift
	m:SetSize(width, B.MOUSE_H)
	m.art:ClearAllPoints()
	m.art:SetPoint("TOPLEFT", shift, 0)
	HOME.TintButton(m.buttons[1], split.plain[1])
	HOME.TintButton(m.buttons[2], split.plain[2])
	for n, hit in ipairs(m.hits) do
		hit.binds = split.byButton[n]
		hit:EnableMouse(hit.binds ~= nil)
	end
	local wheel = split.wheel and B.WHEEL or B.IDLE
	m.wheel:SetVertexColor(wheel[1], wheel[2], wheel[3], 1)
	local shown = 0
	for _, n in ipairs(split.sides) do
		-- 6 à 9 sur la 2e colonne, au pas de 11 (le bas de la souris) ; au-delà, plus de place : l'étiquette le dit
		local y = n < 6 and (n == 5 and 40 or 54) or 40 + (n - 6) * 11
		if y + B.SIDE_H <= B.MOUSE_H then
			shown = shown + 1
			local s = m.sides[shown]
			if not s then
				s = CreateFrame("Frame", nil, m)
				s.fill = s:CreateTexture(nil, "ARTWORK")
				s.fill:SetTexture(B.ART .. "SourisCote")
				s.fill:SetAllPoints()
				s.icon = s:CreateTexture(nil, "ARTWORK", nil, 1)
				s.icon:SetAllPoints()
				s.icon:SetTexCoord(0.25, 0.75, 0.1, 0.9)
				s.icon:SetAlpha(B.TINT)
				s.mask = s:CreateMaskTexture()
				s.mask:SetTexture(B.ART .. "SourisCote", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
				s.mask:SetAllPoints()
				s.icon:AddMaskTexture(s.mask)
				s.edge = s:CreateTexture(nil, "OVERLAY")
				s.edge:SetTexture(B.ART .. "SourisCoteTrait")
				s.edge:SetAllPoints()
				s.edge:SetVertexColor(B.EDGE[1], B.EDGE[2], B.EDGE[3], 1)
				HOME.Lead(s)
				m.sides[shown] = s
			end
			s.binds = split.byButton[n]
			s.fill:SetVertexColor(B.IDLE[1], B.IDLE[2], B.IDLE[3], 1)
			HOME.TintButton(s.icon, split.plain[n])
			s:SetSize(n < 6 and 6 or 9, B.SIDE_H)
			s:ClearAllPoints()
			s:SetPoint("TOPLEFT", shift + (n < 6 and -1 or -13), -y)
			s:Show()
		end
	end
	for i = shown + 1, #m.sides do m.sides[i]:Hide() end
	return width
end

-- Le dessin des raccourcis : « Vos raccourcis » de l'Accueil, ou « Mes raccourcis » (list : sans le lien
-- « Changer mes raccourcis », titre de la partie fixe)
function HOME.Binds(page, width, list)
	local B = HOME.BINDS
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 120)
	box.frame = HOME.RaidPanel(box) -- cadre sombre des bandes
	box.frame:SetPoint("TOPLEFT")
	box.frame:SetWidth(width)
	box.holder = CreateFrame("Frame", nil, box.frame) -- le dessin, réduit d'un bloc s'il est trop large
	box.mouse = HOME.Mouse(box.holder)
	box.leftCol = CreateFrame("Frame", nil, box.holder)
	box.rightCol = CreateFrame("Frame", nil, box.holder)
	box.keyboard = CreateFrame("Frame", nil, box.holder)
	box.labels, box.keyRows, box.barRows = { left = {}, right = {} }, {}, {}
	box.bars = CreateFrame("Frame", nil, box.holder) -- touches des barres du jeu : un titre, puis leurs lignes
	box.bars:SetAlpha(HOME.BARS_ALPHA)
	box.barsTitle = UI.Text(box.bars, 10)
	box.barsTitle:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	box.barsTitle:SetPoint("TOPLEFT")
	box.barGrid = CreateFrame("Frame", nil, box.bars)
	box.barGrid:SetPoint("TOPLEFT", 0, -HOME.BARS_HEAD)
	box.note = UI.Text(box.frame, 11)
	box.note:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	box.note:SetPoint("TOPLEFT", B.PAD_X, -B.PAD_TOP)
	box.note:SetPoint("TOPRIGHT", -B.PAD_X, -B.PAD_TOP)
	box.note:SetJustifyH("CENTER")
	box.note:SetSpacing(2)
	if not list then
		box.change = UI.Link(box, L["Changer mes raccourcis"] .. " ›", "accent", function()
			CLICK_ROW.ShowAlly()
			Z:ToggleOptions("Sorts et raccourcis")
		end, 11)
		box.change.tip = L["Changer vos clics et vos touches, dans Sorts et raccourcis."]
	end

	-- Une colonne d'étiquettes de la souris ; renvoie sa largeur et sa hauteur
	local function Column(col, pool, list, right)
		local widest, y = 0, 0
		for i, binding in ipairs(list) do
			local f = pool[i] or HOME.BindLabel(col)
			pool[i] = f
			widest = math.max(widest, HOME.FillBindLabel(f, binding, right))
		end
		for i = #list + 1, #pool do pool[i]:Hide() end
		for i = 1, #list do
			local f = pool[i]
			f:ClearAllPoints()
			f:SetPoint(right and "TOPRIGHT" or "TOPLEFT", 0, -y)
			y = y + f:GetHeight() + B.LABEL_GAP
		end
		local height = math.max(0, y - B.LABEL_GAP)
		col:SetSize(math.max(1, widest), math.max(1, height))
		return widest, height
	end

	-- Lignes du clavier sur deux colonnes ; renvoie la largeur et la hauteur (0 sans ligne)
	local function Grid(frame, pool, list)
		local colW = { 0, 0 }
		for i, binding in ipairs(list) do
			local row = pool[i] or HOME.KeyRow(frame)
			pool[i] = row
			local c = (i - 1) % 2 + 1
			colW[c] = math.max(colW[c], HOME.FillKeyRow(row, binding))
		end
		for i = #list + 1, #pool do pool[i]:Hide() end
		if #list == 0 then return 0, 0 end
		local rows = math.ceil(#list / 2)
		for i = 1, #list do
			local c, r = (i - 1) % 2, math.floor((i - 1) / 2)
			pool[i]:ClearAllPoints()
			pool[i]:SetPoint("TOPLEFT", c == 0 and 0 or colW[1] + B.KEY_COL, -r * (B.CAP_H + B.KEY_ROW))
		end
		local w = colW[1] + (#list > 1 and B.KEY_COL + colW[2] or 0)
		local h = rows * B.CAP_H + (rows - 1) * B.KEY_ROW
		frame:SetSize(w, h)
		return w, h
	end

	-- Le bloc gris des touches des barres du jeu (titre, lignes) ; renvoie sa largeur et sa hauteur
	local function FillBars(bars, hoverCast)
		for _, binding in ipairs(bars) do -- (une macro « Lyo: » vise la case survolée, même sans le réglage)
			binding.note = not hoverCast and binding.hover and L["sur la case survolée"] or nil
		end
		box.barsTitle:SetText(L["Touches de vos barres"] .. " : " .. L[hoverCast and "sur la case survolée" or "sur votre cible"])
		local gridW, gridH = Grid(box.barGrid, box.barRows, bars)
		local barsW, barsH = math.max(gridW, math.ceil(box.barsTitle:GetStringWidth())), HOME.BARS_HEAD + gridH
		box.bars:SetSize(barsW, barsH)
		return barsW, barsH
	end

	function box:Update()
		-- (dans la liste, Clique ou le jeu : le dessin reste tracé, pâli avec la liste, sous sa phrase ; maquette)
		local external = Z.db.externalClicks and not list
		if list then box:SetAlpha(Z.db.externalClicks and 0.4 or 1) end
		local bindings = external and {} or Z:Bindings()
		local split = HOME.SplitBinds(bindings)
		local hasMouse = #split.left + #split.right > 0
		local hasKeys = #split.keys > 0
		-- les touches des barres du jeu lancent vos sorts même sans raccourci Lyorune, ou avec Clique : toujours montrées
		local bars, hoverCast = HOME.BarKeys()
		box.bars:SetShown(#bars > 0)
		box.note:SetShown(external or not (hasMouse or hasKeys))
		box.holder:SetShown(hasMouse or hasKeys or #bars > 0)
		local panelH
		if external or not (hasMouse or hasKeys) then
			box.note:SetText(L[external and HOME.BINDS_EXTERNAL or HOME.BINDS_EMPTY])
			local noteH = math.ceil(box.note:GetStringHeight())
			panelH = B.PAD_TOP + noteH + B.PAD_BOTTOM
			if #bars > 0 then -- sous la phrase, seulement les touches des barres
				box.mouse:Hide() box.leftCol:Hide() box.rightCol:Hide() box.keyboard:Hide()
				local barsW, barsH = FillBars(bars, hoverCast)
				box.bars:ClearAllPoints()
				box.bars:SetPoint("TOPLEFT")
				local k = math.min(1, (width - 2 * B.PAD_X) / math.max(1, barsW))
				box.scale = k
				box.holder:SetScale(k)
				box.holder:SetSize(barsW, barsH)
				box.holder:ClearAllPoints()
				box.holder:SetPoint("TOP", box.frame, "TOP", 0, -(B.PAD_TOP + noteH + HOME.BARS_GAP) / k)
				panelH = math.floor(panelH + HOME.BARS_GAP + barsH * k + 0.5)
			end
		else
			-- la souris et ses deux colonnes d'étiquettes
			local mouseW, mouseH = 0, 0
			box.mouse:SetShown(hasMouse)
			box.leftCol:SetShown(hasMouse)
			box.rightCol:SetShown(hasMouse)
			if hasMouse then
				local lw, lh = Column(box.leftCol, box.labels.left, split.left, true)
				local rw, rh = Column(box.rightCol, box.labels.right, split.right, false)
				local mw = HOME.DrawMouse(box.mouse, split)
				mouseH = math.max(B.MOUSE_H, lh, rh)
				local x = lw > 0 and lw + B.SIDE_GAP or 0
				box.mouse.x, box.rightCol.x = x, x + mw + B.SIDE_GAP -- (posées plus bas, une fois la place connue)
				mouseW = x + mw + (rw > 0 and B.SIDE_GAP + rw or 0)
			end
			-- le clavier : deux colonnes de lignes
			box.keyboard:SetShown(hasKeys)
			local keyW, keyH = Grid(box.keyboard, box.keyRows, split.keys)
			-- côte à côte s'il y a la place, sinon le clavier dessous ; trop large : réduit d'un bloc
			local room = width - 2 * B.PAD_X
			local beside = hasMouse and hasKeys and mouseW + B.GAP + keyW <= room
			local totalW, totalH, mouseX, mouseY, keyX, keyY
			if beside or not (hasMouse and hasKeys) then
				totalW = mouseW + keyW + (beside and B.GAP or 0)
				totalH = math.max(mouseH, keyH)
				mouseX, mouseY = 0, (totalH - mouseH) / 2
				keyX, keyY = mouseW + (beside and B.GAP or 0), (totalH - keyH) / 2
			else
				totalW = math.max(mouseW, keyW)
				totalH = mouseH + B.GAP + keyH
				mouseX, mouseY = (totalW - mouseW) / 2, 0
				keyX, keyY = (totalW - keyW) / 2, mouseH + B.GAP
			end
			-- les touches des barres du jeu, en gris dessous (sur votre cible, ou sur la case survolée)
			if #bars > 0 then
				local barsW, barsH = FillBars(bars, hoverCast)
				local shift = math.max(0, (barsW - totalW) / 2) -- le dessin centré au-dessus d'une liste plus large
				mouseX, keyX = mouseX + shift, keyX + shift
				totalW = math.max(totalW, barsW)
				box.bars:ClearAllPoints()
				box.bars:SetPoint("TOPLEFT", (totalW - barsW) / 2, -(totalH + HOME.BARS_GAP))
				totalH = totalH + HOME.BARS_GAP + barsH
			end
			if hasMouse then
				box.leftCol:ClearAllPoints()
				box.leftCol:SetPoint("TOPLEFT", mouseX, -(mouseY + (mouseH - box.leftCol:GetHeight()) / 2))
				box.mouse:ClearAllPoints()
				box.mouse:SetPoint("TOPLEFT", mouseX + box.mouse.x, -(mouseY + (mouseH - B.MOUSE_H) / 2))
				box.rightCol:ClearAllPoints()
				box.rightCol:SetPoint("TOPLEFT", mouseX + box.rightCol.x, -(mouseY + (mouseH - box.rightCol:GetHeight()) / 2))
			end
			box.keyboard:ClearAllPoints()
			box.keyboard:SetPoint("TOPLEFT", keyX, -keyY)
			local k = math.min(1, room / math.max(1, totalW))
			box.scale = k
			box.holder:SetScale(k)
			box.holder:SetSize(math.max(1, totalW), math.max(1, totalH))
			box.holder:ClearAllPoints()
			box.holder:SetPoint("TOP", box.frame, "TOP", 0, -B.PAD_TOP / k)
			box.beside = beside
			panelH = math.floor(B.PAD_TOP + totalH * k + B.PAD_BOTTOM + 0.5)
		end
		box.frame:SetHeight(panelH)
		if list then return Fit(box, panelH + 6) end
		box.change:ClearAllPoints()
		box.change:SetPoint("TOPRIGHT", box.frame, "BOTTOMRIGHT", 0, -2)
		-- le titre suit la spécialisation (changement de talents)
		local title = box.part and page.page and page.page.titles[box.part.section]
		if title then title.label:SetText(L["Vos raccourcis"] .. HOME.BindsTitle()) end
		Fit(box, panelH + 2 + 20)
	end
	if not list then box:SetScript("OnShow", box.Update) end -- (la liste : redessiné par RefreshClicks)
	box:Update()
	local name = list and "Mes raccourcis" or "Vos raccourcis"
	if list then HOME.listBinds = box else homeBinds = box end
	Explain(box.frame, L[name], HOME.BINDS_HELP)
	Register(page, L[name], box, L[HOME.BINDS_HELP])
	return box
end

-- Vos réglages changés : un clic sur le nom mène au réglage, un clic sur la rune d'or le rétablit. La partie
-- n'existe que s'il y a un réglage changé : à zéro, elle disparaît avec son titre.
local CHANGED_H = 24
HOME.CHANGED_HELP = "Un clic sur le nom mène au réglage ; un clic sur sa rune d'or le remet comme à l'installation. Cette partie n'existe que s'il y a un réglage changé."

local function ChangedRow(box, width)
	local row = UI.Button(box, "", width - 24, 22, function(self) window.GoToSetting(self.key, self.chapter) end)
	row.label:ClearAllPoints()
	row.label:SetPoint("LEFT", 6, 0)
	row.label:SetWidth(270)
	row.label:SetJustifyH("LEFT")
	row.value = UI.Label(row, 11, nil, "accent")
	row.value:SetPoint("LEFT", 282, 0)
	row.value:SetWidth(104) -- s'arrête à 386 : le nom du chapitre commence à 390 (ligne de 496)
	row.value:SetJustifyH("LEFT")
	row.value:SetWordWrap(false)
	row.where = UI.Label(row, 11, nil, "dim")
	row.where:SetPoint("RIGHT", -6, 0)
	row.where:SetWidth(100)
	row.where:SetJustifyH("RIGHT")
	row.where:SetWordWrap(false)
	row.tip = L["Aller au réglage"]
	local function Get() return Z.db[row.key] end
	local function Set(value)
		select(2, Option(row.key))(value)
		if HOME.raidBox and HOME.raidBox:IsVisible() then HOME.raidBox:Update() end -- la miniature, sur la même page, suit
	end
	row.rune = UI.ChangedRune(row, row.key, Get, Set, nil, function(value) return ValueText(row.item, value) end)
	row.Update = function() box:Update() end -- rétabli : la liste se range de nouveau
	Explain(row, L["Vos réglages changés"], HOME.CHANGED_HELP)
	return row
end

local function ChangedList(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, CHANGED_H)
	box.rows = {}
	box.Update = function(self)
		local list = {}
		EachSetting(chapters, function(item, index)
			if IsChanged(item[2]) then
				list[#list + 1] = { item = item, chapter = index }
			end
		end)
		for i, entry in ipairs(list) do
			local row = self.rows[i] or ChangedRow(self, width)
			self.rows[i] = row
			row.key, row.chapter, row.item = entry.item[2], entry.chapter, entry.item
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 24, -(i - 1) * CHANGED_H)
			row.label:SetText(L[entry.item[3]])
			row.value:SetText(ValueText(entry.item, Z.db[row.key]))
			row.where:SetText(L[chapters[entry.chapter].name])
			row.rune.key = row.key
			row.rune:Update()
			row:Show()
		end
		for i = #list + 1, #self.rows do self.rows[i]:Hide() end
		self.count = #list
		-- (à zéro, la partie disparaît avec son titre : « hide » de la partie, lu par Layout et RefreshPage)
		Fit(self, math.max(1, #list) * CHANGED_H)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	-- (la recherche ne la propose pas quand elle n'existe pas : rien de changé)
	Register(page, L["Vos réglages changés"], box, L[HOME.CHANGED_HELP]).Hidden = function() return not HOME.AnyChanged() end
	return box
end

-- Dernière version (maquette) : les lignes de la version la plus récente (Changes.lua), chacune avec « Me montrer »
-- quand elle a un réglage ou un chapitre (Z.ChangeLink, comme la fenêtre des nouveautés). Reste utile quand la
-- fenêtre des nouveautés a été fermée ou coupée.
function HOME.LatestTitle()
	local entry = Z.changes and Z.changes[1]
	return entry and " : " .. entry.version or ""
end

function HOME.LatestVersion(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	box.notes = {}
	local entry = Z.changes and Z.changes[1]
	local y, n = 0, 0
	for _, section in ipairs(entry and Z.changeSections or {}) do
		for i, note in ipairs(entry[section[1]] or {}) do
			n = n + 1
			local target = Z.ChangeLink(entry.version, section[1], i, note)
			local row = CreateFrame("Frame", nil, box)
			row.text = UI.Label(row, 11)
			row.text:SetPoint("TOPLEFT", LINE.INDENT, 0)
			row.text:SetWidth(width - LINE.INDENT - (target and 90 or 0))
			row.text:SetJustifyH("LEFT")
			row.text:SetSpacing(2)
			row.text:SetText((L[note]:gsub("%s*%(Options › [^%)]+%)", "")))
			if target then
				local kind, value = target:match("^(%a+):(.+)$")
				row.show = UI.Link(row, L["Me montrer"], "accent", function()
					if kind == "show" then Z:GoToOption(value) else Z:ToggleOptions(value) end
				end, 11)
				row.show:SetPoint("TOPRIGHT", 0, 2)
			end
			local h = math.max(16, math.ceil(row.text:GetStringHeight()))
			row:SetSize(width, h)
			row:SetPoint("TOPLEFT", 0, -y)
			y = y + h + 6
			box.notes[n] = row
		end
	end
	Fit(box, math.max(16, y - 6))
	Register(page, L["Dernière version"], box, LINE.Help("LATEST"))
	return box
end

----------------------------------------------------------------------------------------------------
-- Bandes d'illustration (maquette : illIncoming, illShield, illLife, illRange) : de fausses cases dans l'état que
-- chaque réglage change, dessinées avec les vraies règles des cases (Preview.lua, Fill) : la bande montre ce que
-- vos cases feront. Légendes de la maquette, selon les réglages. Une ligne { "custom", ILL.Incoming } par bande.
----------------------------------------------------------------------------------------------------
-- Réglages qui changent toutes les cases d'une bande (vie basse, estompage, portée), suivis par chacune
ILL.COMMON = { "lowHealth", "lowHealthAt", "healthyFade", "healthyFadeAt", "rangeAlpha" }
-- Dessins qui attendent leur tour, après l'ouverture de la page : ILL.PER_FRAME de poids par image (une vignette
-- pèse 1, une bande 3), pendant le fondu d'entrée de la page. Apparence (70 fausses cases) faisait attendre le clic.
ILL.PER_FRAME = 3
ILL.later = {}
ILL.away = {} -- dessins hors de l'écran : ils attendent que la page défile jusqu'à eux (ILL.Arrive)
function ILL.Step()
	local queue, used = ILL.later, 0
	while queue[1] and (used == 0 or used + queue[1][1] <= ILL.PER_FRAME) do
		local job = table.remove(queue, 1)
		if job[3] and job[3]() then
			ILL.away[#ILL.away + 1] = job
		else
			used = used + job[1]
			Z:Try("dessin des options", job[2])
		end
	end
	if queue[1] then C_Timer.After(0, ILL.Step) else ILL.running = nil end
end
-- Pour les tests : tous les dessins en attente, tout de suite (un faux minuteur peut avoir arrêté la chaîne)
function Z.FlushOptionDrawings()
	local queue = ILL.later
	ILL.running = nil
	for _, job in ipairs(ILL.away) do queue[#queue + 1] = job end
	ILL.away = {}
	while queue[1] do Z:Try("dessin des options", table.remove(queue, 1)[2]) end
end
-- away (facultatif) : vraie tant que le dessin est hors de l'écran
function ILL.Later(weight, fn, away)
	local queue = ILL.later
	queue[#queue + 1] = { weight, fn, away }
	if ILL.running then return end -- (déjà en route : une seule chaîne, même si un dessin en ajoute un autre)
	ILL.running = true
	C_Timer.After(0, ILL.Step)
end
-- Page ouverte, rangée ou qui défile : les dessins arrivés à l'écran prennent leur tour
function ILL.Arrive()
	local away = ILL.away
	if not away[1] then return end
	ILL.away = {}
	for _, job in ipairs(away) do
		if job[3]() then ILL.away[#ILL.away + 1] = job else ILL.Later(job[1], job[2], job[3]) end
	end
end
-- Une ligne de page (widget.part) est-elle hors de l'écran ? AHEAD pixels de marge : dessinée un peu avant de paraître
ILL.AHEAD = 120
function ILL.IsAway(widget)
	local part, content = widget.part, widget:GetParent()
	local scroll = content and content.page and content.page.scroll
	if not (part and scroll) then return false end
	if not (scroll:IsVisible() and widget:IsShown()) or not part.y then return true end
	local view = scroll:GetHeight() or 0
	if view <= 0 then return false end
	return part.y > scroll.offset + view + ILL.AHEAD or part.y + widget:GetHeight() < scroll.offset - ILL.AHEAD
end

-- signed : la bande ne montre que ses réglages (keys) ; à l'ouverture de la page, elle n'est redessinée que si l'un
-- d'eux a changé, et son premier dessin attend son tour (ILL.Later) : les bandes d'Apparence, dessinées d'un coup,
-- figeaient le jeu puis retardaient le clic. nocells : la bande ne dessine aucune case de joueur, elle ne suit pas
-- ILL.COMMON (glisser « Vie basse sous » ne la redessine pas)
function ILL.Make(draw, keys, signed, nocells)
	if not nocells then
		keys = { unpack(keys) } -- (copie : une liste partagée ne grandit pas à chaque appel)
		for _, key in ipairs(ILL.COMMON) do keys[#keys + 1] = key end
	end
	return function(page, width)
		local band = UI.Band(page, width, draw, keys)
		band.signed = signed
		-- une figure à clé (go) mène à son réglage, dans cette page ou une autre : bulle à son nom
		band.Go = function(key) Z:GoToOption(key) end
		band.Name = Z.SettingName
		if signed then
			band.waiting = true -- (band.Changed attend ce premier dessin)
			function band.First()
				if not band.waiting then return end
				band.waiting = nil
				band:Update()
			end
			ILL.Later(3, band.First)
		else
			band:Update()
		end
		return band
	end
end
-- Une bande de mes raccourcis : RefreshClicks la redessine quand un raccourci change (Recharges, Lancement, Rangs)
function ILL.FollowClicks(make)
	return function(page, width)
		local band = make(page, width)
		clickBands[#clickBands + 1] = band
		return band
	end
end

-- Soins en route : mon soin (qui se remplit pendant l'incantation), celui d'un autre soigneur, trop de soins
ILL.Incoming = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local on, split = db.showIncoming, db.incomingSplit
	local veil = on and db.castFill and split ~= "ALL"
	-- (mes soins sur la durée sur la barre : seulement pour une classe qui en a, Z.hotSpells ; jamais le paladin)
	local other = split == "SPLIT" and "Le vôtre, puis celui d'un autre soigneur, plus pâle"
		or split == "MINE" and "Seulement le vôtre" or "Tous les soins, une seule couleur"
	return {
		{ index = 3, pose = P({ class = "WARRIOR", health = 52, mine = on and 18 or 0, veil = veil and 0.6 or nil,
			hotLeft = Z.hotSpells[Z.class] and 8 or 0 }), go = "showIncoming", caption = L[veil and "Votre soin en route, qui se remplit pendant l'incantation" or "Votre soin en route"] },
		{ index = 4, pose = P({ class = "MAGE", health = 48, mine = on and 14 or 0, others = on and 12 or 0 }), go = "incomingSplit", caption = L[other] },
		{ index = 5, pose = P({ class = "PALADIN", health = 82, mine = on and 26 or 0 }), go = "overhealWarn",
			caption = L[db.overhealWarn and "Trop de soins : la part perdue en rayures" or "Trop de soins (alerte coupée)"] },
	}
end, { "showIncoming", "incomingSplit", "incomingText", "overhealWarn", "castFill", "hotPrediction" })

-- Boucliers : le bouclier à sa place, l'absorption de soins
ILL.Shield = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local shield = not db.showAbsorb and "Bouclier caché"
		or db.absorbStyle == "FOLLOW" and "Bouclier à la suite de la vie" or "Bouclier en bande sous la vie"
	return {
		{ index = 3, pose = P({ class = "WARRIOR", health = 70, shield = 18 }), go = db.showAbsorb and "absorbStyle" or "showAbsorb",
			caption = L[shield] },
		{ index = 8, pose = P({ class = "WARLOCK", health = 64, healAbsorb = 14 }), go = "showHealAbsorb",
			caption = L[db.showHealAbsorb and "Absorption de soins : la part « mangée » avant vos soins" or "Absorption de soins cachée"] },
	}
end, { "showAbsorb", "absorbStyle", "absorbText", "showHealAbsorb" })

-- Les faux joueurs des bandes : jamais la place 1 ou 2 d'un groupe de cinq (tank, soigneur : icône de rôle, chef,
-- vie plus grande), toujours des places de dégâts
ILL.PLACES = { 3, 4, 5, 8, 9 }
-- Vie basse et bonne santé : cinq joueurs de la pleine vie à presque mort, barre rouge et estompage selon les seuils
-- (mêmes comparaisons que les cases : vie au plus le seuil bas, au moins le seuil de bonne santé)
ILL.LIFE = { { 100, "HUNTER" }, { 94, "ROGUE" }, { 63, "WARRIOR" }, { 31, "SHAMAN" }, { 17, "PRIEST" } }
ILL.Life = ILL.Make(function()
	local db, figs = Z.db, {}
	for i, life in ipairs(ILL.LIFE) do
		local health = life[1]
		local red = db.lowHealth and health <= db.lowHealthAt
		local fade = db.healthyFade and health >= db.healthyFadeAt
		local note = red and "|cffe0604f" .. L["barre rouge"] .. "|r" or fade and L["estompé"] or UI.NBSP
		figs[i] = { index = ILL.PLACES[i], w = 84, h = 34, pose = Z.FakePose({ class = life[2], health = health }),
			go = health >= 50 and "healthyFadeAt" or "lowHealthAt", -- le haut suit l'estompage, le bas la vie basse
			caption = health .. " %\n" .. note }
	end
	return figs, 10
end, {})

-- Sauvetage prêt (Rescue.lua, maquette du ciblage : addVie, 1.75.0) : Kesh sous le seuil de vie basse, l'icône de mon
-- sort d'urgence au centre ; bloqué (Âme affaiblie, Longanimité), l'icône grise ; le même en recharge, rien ; Ishka au-dessus du seuil, rien. Leur vie suit le seuil réglé.
ILL.Rescue = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local id, spell = Z.RescueSpell()
	local blocker = id and Z.rescueBlockers[id] and Z.SpellName(Z.rescueBlockers[id]) -- (seulement pour un sort qui peut l'être)
	local low = math.max(1, db.lowHealthAt - 4)
	local first = not spell and L["Aucun sort d'urgence connu"]
		or db.rescue and L["Vie basse et %s disponible : l'icône paraît"]:format(spell) or L["Vie basse seulement"]
	local function Kesh(rescue, blocked)
		return P({ class = "DEATHKNIGHT", name = "Kesh", health = low, rescue = rescue, rescueBlocked = blocked,
			lockoutRest = blocked and 0.6 or nil, leader = false, role = false })
	end
	local figs = {
		{ index = 3, go = spell and "rescueSpell" or "rescue", caption = first,
			pose = Kesh(true) },
		{ index = 3, go = "rescue", caption = L["En recharge : pas d'icône, pas de fausse promesse"],
			pose = Kesh(false) },
		{ index = 4, go = "lowHealthAt", caption = L["Au-dessus du seuil : rien"],
			pose = P({ class = "MAGE", name = "Ishka", health = 72, leader = false, role = false }) },
	}
	if db.rescue and blocker then
		table.insert(figs, 2, { index = 3, go = "rescueSpell", caption = L["%s : sort bloqué, icône grise"]:format(blocker),
			pose = Kesh(true, true) })
	end
	return figs
end, { "rescue", "rescueSpell", "lowHealth", "lowHealthAt" })

-- Portée : à portée, hors de portée, très loin (empreintes), soin refusé hors de vue (l'œil). Sans « Empreintes »,
-- un joueur très loin est seulement hors de portée, comme sur les cases ; sans l'icône au centre, ni l'un ni l'autre.
ILL.Range = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local far = db.farHint and db.showCenter
	local eye = db.losHint and db.showCenter
	local function Fig(range, los, caption, go) -- le même mage, à quatre distances
		return { index = 4, w = 96, h = 34, pose = P({ class = "MAGE", health = 72, range = range, los = los }), caption = L[caption],
			go = go }
	end
	return {
		Fig(nil, nil, "À portée", "rangeAlpha"),
		Fig(1, nil, "Hors de portée", "rangeAlpha"),
		Fig(db.farHint and 2 or 1, nil, far and "Très loin : empreintes" or "Très loin", "farHint"),
		Fig(nil, true, eye and "Soin refusé, hors de vue" or "Hors de vue (rien)", "losHint"),
	}
end, { "farHint", "losHint", "showCenter" })

-- Mes soins (maquette : illHots, illCorners ; 10f) : mes vrais sorts suivis, ceux d'un coin hors de la rangée
-- (Z.RowAway), le sort que ma classe ne peut pas relancer (Z.lockouts) et les soins des autres, avec les vraies
-- règles des cases (Preview.lua) ; chaque cercle figé à sa part. Rien d'écrit pour une classe : sans sort bloqué
-- (druide, chaman), la légende le dit.
ILL.HOT_RESTS = { 0.62, 0.48, 0.8, 0.7, 0.55, 0.4 } -- part restante de mes soins, place par place (6 au plus)
ILL.HOT_LAST = 2 -- le dernier montré, à 2 secondes de sa fin : il pâlit avec « Icône qui pâlit à la fin »
ILL.HOT_CHARGES = { nil, 3 } -- le 2e porte ses charges (maquette)
ILL.CORNER_RESTS = { TOPLEFT = 0.7, TOPRIGHT = 0.45, BOTTOMLEFT = 0.85, BOTTOMRIGHT = 0.3 }
-- Mes coins et ma rangée en un texte : une bande qui les montre se redessine quand un coin change
function ILL.CornerKey()
	local corners, parts = Z.MyCorners(), {}
	for _, point in ipairs(Z.CORNERS) do parts[#parts + 1] = corners[point] or "" end
	for _, id in ipairs(Z.RowSpells()) do parts[#parts + 1] = id end
	return table.concat(parts, ",")
end
-- Mes coins posés sur une fausse case, chacun à sa part ; et leur nombre
function ILL.PoseCorners()
	local corners, count = {}, 0
	for point, name in pairs(Z.MyCorners()) do
		if name ~= "" then
			corners[name] = Z.PoseHot(nil, ILL.CORNER_RESTS[point] or 0.5)
			count = count + 1
		end
	end
	return corners, count
end
ILL.HOT_KEYS = { "showHots", "hotStyle", "hotCount", "hotSwipe", "hotCountdown", "hotFade", "hotCharges", "showLockouts",
	"lockoutCountdown", "otherHots", "otherHotCount", "showDefensives", ILL.CornerKey }
ILL.CORNER_KEYS = { unpack(ILL.HOT_KEYS) } -- (copie : ILL.Make ajoute ILL.COMMON à chaque liste)

ILL.Hots = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	-- 1. mes soins : autant que la rangée en montre, ceux d'un coin dans leur coin, le dernier presque fini
	-- (autant que la case dessinée en garde : « Petite case : retirer le moins utile »)
	local rows = Z.AuraRows()
	local hots, shown, row = Z.PoseHots(Z.HotCount(rows), ILL.HOT_RESTS, ILL.HOT_LAST, ILL.HOT_CHARGES)
	local corners, cornered = ILL.PoseCorners()
	local mine
	if not db.showHots then
		mine = L["Vos soins cachés"]
	elseif shown == 0 then -- (tous dans leurs coins, ou hors de la rangée : buff unique, gros défensif)
		mine = L["Aucun de vos soins dans la rangée"]
	else
		if Z.trackedSpells[Z.class] then
			mine = shown == 1 and L["Un de vos soins"] or L["%d de vos soins"]:format(shown)
		else -- (classe sans soin suivi : les soins dessinés sont des exemples, Preview.lua SAMPLE_HOTS)
			mine = shown == 1 and L["Un soin d'exemple"] or L["%d soins d'exemple"]:format(shown)
		end
		if row > shown then mine = mine .. L[" sur %d"]:format(row) end
		if cornered == 1 then mine = mine .. L[", un autre dans son coin"]
		elseif cornered > 1 then mine = mine .. L[", d'autres dans leurs coins"] end
		if db.hotFade and db.hotStyle == "ICONS" and shown > 1 then mine = mine .. L[", le dernier pâlit"] end
	end
	-- 2. le sort que je ne peux pas relancer, assombri au bout de mes soins (seulement pour une classe qui en a)
	local lockId = next(Z.lockoutIds or {})
	local lockName = lockId and Z.SpellName(lockId)
	local lock = not lockName and L["Votre classe n'a pas de sort bloqué"]
		or Z.ShowsLockouts() and L["%s : assombri au bout de vos soins"]:format(lockName) or L["Sort bloqué caché"]
	-- 3. les soins des autres soigneurs, bordés de gris, au bout de la rangée
	local others = Z.OtherHotCount(rows)
	local other = others == 0 and Z.OtherHotCount() > 0 and L["Les soins des autres n'ont pas la place sur cette case"]
		or others == 0 and L["Les soins des autres cachés"]
		or shown == 0 and L["Les soins des autres soigneurs, bordés de gris"] -- (aucun des miens avant eux)
		or others == 1 and L["Puis celui d'un autre soigneur, bordé de gris"] or L["Puis ceux des autres soigneurs, bordés de gris"]
	return {
		{ index = 3, w = 150, h = 62, pose = P({ class = "WARRIOR", health = 58, hots = hots, corners = corners }),
			go = "hotCount", caption = mine },
		{ index = 4, w = 150, h = 62, pose = P({ class = "PRIEST", health = 66, hots = (Z.PoseHots(1, { 0.7 })),
			lockoutRest = lockName and 0.55 or nil }), go = "showLockouts", caption = lock },
		{ index = 5, w = 150, h = 62, pose = P({ class = "WARLOCK", health = 44, hots = (Z.PoseHots(1, { 0.4 })),
			otherRest = 0.5 }), go = "otherHots", caption = other },
	}
end, ILL.HOT_KEYS)

-- Coins de la case : la case au milieu (mes soins et mes coins), un menu à chaque coin, à la couleur du coin
ILL.CORNER = { CELL_W = 190, CELL_H = 70, MENU_W = 130, MENU_H = 36, EDGE = 10, MIN_H = 98 }
ILL.CORNER_NAMES = { TOPLEFT = "En haut à gauche", TOPRIGHT = "En haut à droite", BOTTOMLEFT = "En bas à gauche",
	BOTTOMRIGHT = "En bas à droite" }
function ILL.Corners(page, width)
	local C = ILL.CORNER
	local band = ILL.Make(function()
		local hots = Z.PoseHots(Z.HotCount(), ILL.HOT_RESTS, ILL.HOT_LAST, ILL.HOT_CHARGES)
		return { { index = 3, w = C.CELL_W, h = C.CELL_H, pose = Z.FakePose({ class = "WARRIOR", health = 62, hots = hots,
			corners = (ILL.PoseCorners()) }), caption = "" } }
	end, ILL.CORNER_KEYS)(page, width)
	band.minHeight = C.MIN_H
	-- les menus de part et d'autre de la case, jamais sur elle
	local menuW = math.min(C.MENU_W, math.floor((width - C.CELL_W) / 2) - UI.BAND.PAD_X - 8)
	band.menus = {}
	for _, point in ipairs(Z.CORNERS) do
		local menu = CornerMenu(page, band, point, ILL.CORNER_NAMES[point])
		menu:SetSize(menuW, C.MENU_H)
		menu:SetFrameLevel(band:GetFrameLevel() + 10)
		local top, left = point:find("TOP") ~= nil, point:find("LEFT") ~= nil
		menu:SetPoint(point, band, point, left and UI.BAND.PAD_X or -UI.BAND.PAD_X, top and -C.EDGE or C.EDGE)
		band.menus[#band.menus + 1] = menu
	end
	local paint = band.Update
	function band:Update(animate)
		paint(self, animate)
		for _, menu in ipairs(self.menus) do menu:Update() end
	end
	band:Update()
	return band
end

-- Incantation et Recharges (maquette : illCast, illCooldowns ; 10f2) : de petits cadres de groupe, et dessous ce
-- que Lyorune y ajoute, dessiné comme le vrai (Cast.lua, Cooldowns.lua, Totems.lua, GroupCooldowns.lua) : mêmes
-- briques (Z.UnderRowIcon), mêmes couleurs, cercles du jeu arrêtés à leur part (Cooldown:Pause). Mes vrais sorts
-- (Z.CooldownList, sinon Z.cooldownSpells de ma classe), les totems et les recharges du groupe lus de Data.lua.
ILL.FRAMES = { "WARRIOR", "MAGE", "PALADIN", "DEATHKNIGHT", "HUNTER", "WARLOCK", "PRIEST", "ROGUE", "DRUID", "SHAMAN" }
ILL.RECF = { W = 40, H = 15, GAP = 2 } -- un petit cadre (maquette : .recf)
ILL.RING = "Interface\\AddOns\\Lyorune\\Media\\Anneau" -- l'anneau de Cast.lua
ILL.CURSOR = "Interface\\CURSOR\\Point" -- la flèche du jeu
-- Un cercle du jeu arrêté : rest (de 0 à 1) d'une durée de length secondes ; repris avant d'être reposé ou effacé
-- (Resume, comme Preview.lua), sans quoi il peut rester figé à son ancienne part
function ILL.Thaw(cd)
	if cd.Resume then cd:Resume() end
end
function ILL.Frozen(cd, rest, length)
	ILL.Thaw(cd)
	cd:SetCooldown(GetTime() - (1 - rest) * length, length)
	if cd.Pause then cd:Pause() end
end
function ILL.Unfreeze(cd)
	ILL.Thaw(cd)
	cd:Clear()
end
-- Les petits cadres de groupe (count : 5 ou 10, en rangées de 5), à la couleur de chaque classe, à x du bord
function ILL.Recf(parent, count, x)
	local R, cells = ILL.RECF, {}
	for i = 1, count do
		local c = CreateFrame("Frame", nil, parent)
		c:SetSize(R.W, R.H)
		c:SetPoint("TOPLEFT", (x or 0) + ((i - 1) % 5) * (R.W + R.GAP), -math.floor((i - 1) / 5) * (R.H + R.GAP))
		c.tex = UI.Tex(c, "ARTWORK", Z.ClassColor(ILL.FRAMES[i]))
		c.tex:SetAllPoints()
		UI.Border(c, 1) -- (noir)
		cells[i] = c
	end
	return cells, 5 * R.W + 4 * R.GAP, math.ceil(count / 5) * (R.H + R.GAP) - R.GAP
end

ILL.CAST_REST = 0.65 -- l'incantation en cours, aux deux tiers
ILL.Cast = ILL.Make(function()
	local db = Z.db
	local mode = db.castIndicator
	local caption = mode == "BAR" and "Barre sous votre case : votre incantation, en blanc pour la seule recharge globale"
		or mode == "RING" and "Anneau autour du curseur" or "Ni barre ni anneau"
	return {
		{ kind = "incantation", go = "castIndicator", caption = L[caption], captionW = 250,
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a.frames, a.fw, a.fh = ILL.Recf(a, 10)
				a.bar = CreateFrame("StatusBar", nil, a) -- (Cast.lua : sous ma case seule, la 2e, par-dessus l'écart)
				a.bar:SetFrameLevel(a:GetFrameLevel() + 5)
				a.bar:SetStatusBarTexture(UI.WHITE)
				a.bar:SetMinMaxValues(0, 1)
				a.bar:SetSize(ILL.RECF.W, 3)
				a.bar:SetPoint("TOPLEFT", a.frames[2], "BOTTOMLEFT", 0, 1) -- (mord sur ma case, pas sur la suivante)
				a.bar.bg = UI.Tex(a.bar, "BACKGROUND", 0, 0, 0, 0.55)
				a.bar.bg:SetAllPoints()
				a.ring = CreateFrame("Frame", nil, a) -- (Cast.lua : l'anneau, fond noir, balayage à l'accent)
				a.ring:SetSize(34, 34)
				a.ring:SetPoint("LEFT", a, "TOPLEFT", a.fw + 8, -a.fh / 2) -- (à mi-hauteur des cadres : tout dans le dessin)
				a.ring.bg = a.ring:CreateTexture(nil, "BACKGROUND")
				a.ring.bg:SetAllPoints()
				a.ring.bg:SetTexture(ILL.RING)
				a.ring.bg:SetVertexColor(0, 0, 0, 0.45)
				a.ring.swipe = CreateFrame("Cooldown", nil, a.ring)
				a.ring.swipe:SetAllPoints()
				a.ring.swipe:SetSwipeTexture(ILL.RING)
				a.ring.swipe:SetDrawEdge(false)
				a.ring.swipe:SetDrawBling(false)
				a.ring.swipe:SetHideCountdownNumbers(true)
				a.ring.swipe:SetReverse(true)
				a.cursor = a.ring:CreateTexture(nil, "OVERLAY")
				a.cursor:SetTexture(ILL.CURSOR)
				a.cursor:SetSize(18, 18)
				a.cursor:SetPoint("TOPLEFT", a.ring, "CENTER", -3, 3)
				-- (la place de l'anneau est gardée : le dessin ne bouge pas d'un choix à l'autre)
				a:SetSize(a.fw + 8 + 34, math.max(a.fh + 8, a.fh / 2 + 3 + 18))
				return a
			end,
			paint = function(a)
				local accent = UI.accent
				a.bar:SetShown(mode == "BAR")
				a.bar:SetStatusBarColor(accent[1], accent[2], accent[3], 1)
				a.bar:SetValue(ILL.CAST_REST)
				a.ring:SetShown(mode == "RING")
				if mode == "RING" then
					a.ring.swipe:SetSwipeColor(accent[1], accent[2], accent[3], 0.95)
					ILL.Frozen(a.ring.swipe, 1 - ILL.CAST_REST, 2)
				end
			end },
		{ index = 4, w = 130, h = 44, pose = Z.FakePose({ class = "MAGE", health = 70, channel = db.channelMark and 0.55 or nil }),
			go = "channelMark", caption = L[db.channelMark and "Soin canalisé : le trait se vide sur la case" or "Trait de canalisation coupé"] },
	}
end, { "castIndicator", "channelMark" })

-- Recharges et totems : une rangée par case, en pâle quand elle est décochée (fondu de 0,2 s) ; chaque rangée mène
-- à sa case
ILL.CD = { LABEL_W = 86, GAP = 6, ROW_GAP = 7, ICONS = 5, GHOST = 0.18, ICON_MAX = 24 }
-- Mes recharges d'exemple, place par place : secondes restantes et durée (rien : prêt), comme la maquette
ILL.CD_STATES = { { 134, 180 }, false, { 242, 300 }, false, { 38, 60 } }
ILL.TOTEM_RESTS = { 0.6, 0.3, false, 0.8 } -- (l'eau : emplacement vide, pâle comme dans Totems.lua)
ILL.GROUP = { { "Liss", false }, { "Oryn", 134 }, { "Pelin", 38 } } -- trois alliés : prêt, puis en recharge
-- Mes icônes : mes vraies recharges (raccourcis et gros sorts connus), sinon les gros sorts de ma classe
function ILL.CooldownIcons()
	local icons, ignored = {}, Z.db.cooldownIgnored or {}
	for _, entry in ipairs(Z.CooldownList and Z.CooldownList() or {}) do icons[#icons + 1] = { id = entry.id, icon = entry.icon } end
	if #icons == 0 then
		for _, id in ipairs(Z.cooldownSpells[Z.class] or {}) do
			local name = Z.SpellName(id)
			if name and not ignored[name] then icons[#icons + 1] = { id = id, icon = Z.SpellIcon(id) } end
		end
	end
	return icons
end
-- Trois gros sorts du groupe, de trois classes (Data.lua, Z.groupCooldowns), dans l'ordre des noms de classe
function ILL.GroupSpells()
	local classes, list, ignored = {}, {}, Z.db.cooldownIgnored or {}
	for class in pairs(Z.groupCooldowns or {}) do classes[#classes + 1] = class end
	table.sort(classes)
	for _, class in ipairs(classes) do
		for _, id in ipairs(Z.groupCooldowns[class]) do
			local name = Z.SpellName(id)
			if name and not ignored[name] then
				list[#list + 1] = { id = id, class = class }
				break
			end
		end
		if #list == #ILL.GROUP then break end
	end
	return list
end
function ILL.IgnoredKey()
	local names = {}
	for name in pairs(Z.db.cooldownIgnored or {}) do names[#names + 1] = name end
	table.sort(names)
	return table.concat(names, ",")
end
-- Une rangée : son nom à gauche (maquette : .rl), mène à son réglage au survol et au clic, comme une figure
-- (UI.FigureEnter : bulle à son nom, éclairée ; parent : la figure de la bande)
function ILL.CdRow(parent, label, go)
	local row = CreateFrame("Frame", nil, parent)
	row.go, row.band = go, parent:GetParent().band
	row.label = UI.Text(row, 10)
	row.label:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	row.label:SetJustifyH("RIGHT")
	row.label:SetWidth(ILL.CD.LABEL_W)
	row.label:SetPoint("LEFT")
	row.label:SetText(L[label])
	row.hover = UI.Tex(row, "BACKGROUND", 1, 1, 1, 0.05)
	row.hover:SetPoint("TOPLEFT", -4, 2)
	row.hover:SetPoint("BOTTOMRIGHT", 4, -2)
	row.hover:Hide()
	row:EnableMouse(true)
	row:SetScript("OnEnter", UI.FigureEnter)
	row:SetScript("OnLeave", UI.FigureLeave)
	row:SetScript("OnMouseUp", UI.FigureClick)
	row.fade = row:CreateAnimationGroup()
	row.fadeAnim = UI.AlphaAnim(row.fade, 1, 1, 0.2)
	row.fade:SetToFinalAlpha(true)
	return row
end
-- Pâle quand sa case est décochée ; fondu court quand ça change (permis sous « Animations réduites »)
function ILL.CdGhost(row, on)
	local to = on and 1 or ILL.CD.GHOST
	if row.was and row.was ~= to and row:IsVisible() then
		row.fade:Stop()
		row.fadeAnim:SetFromAlpha(row.was)
		row.fadeAnim:SetToAlpha(to)
		row.fade:Play()
	end
	row.was = to
	row:SetAlpha(to)
end
function ILL.CdIcons(row, pool, count, size)
	for i = 1, count do
		local f = pool[i]
		if not f then
			f = Z.UnderRowIcon(row, nil, nil)
			f:EnableMouse(false) -- (la rangée entière mène à sa case)
			pool[i] = f
		end
		Z.SizeUnderRowIcon(f, size)
		f:ClearAllPoints()
		f:SetPoint("LEFT", row, "LEFT", ILL.CD.LABEL_W + ILL.CD.GAP + (i - 1) * (size + 2), 0)
		f:Show()
	end
	for i = count + 1, #pool do pool[i]:Hide() end
end

ILL.Cooldowns = ILL.FollowClicks(ILL.Make(function()
	local db, D = Z.db, ILL.CD
	local onlyCooling = db.cooldownShow == "COOLING"
	local group = db.groupCooldowns and db.syncEnabled
	local slots = Z.totemSlots[Z.class]
	local totemClass = slots and Z.class or next(Z.totemSlots or {})
	local parts = {}
	parts[1] = (db.cooldownPanel or db.totemPanel or group) and "Sous les cadres, ce qui est coché"
		or "Rien de coché : en pâle, ce que chaque case ajoute sous les cadres"
	if db.totemPanel and not slots and totemClass then -- (la case ne fait rien pour ma classe : la légende le dit)
		parts[#parts + 1] = L["les totems : %s seulement"]:format(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[totemClass] or totemClass)
	end
	if db.cooldownShare and db.syncEnabled then parts[#parts + 1] = L["vos gros sorts annoncés au groupe"] end
	parts[1] = L[parts[1]]
	return {
		{ kind = "recharges", captionW = 250, caption = table.concat(parts, L[" ; "]),
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a.frames, a.fw, a.fh = ILL.Recf(a, 5, D.LABEL_W + D.GAP)
				a.mine = ILL.CdRow(a, "Mes recharges", "cooldownPanel")
				a.mine.icons = {}
				a.mine.none = UI.Text(a.mine, 10)
				a.mine.none:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
				a.mine.none:SetPoint("LEFT", D.LABEL_W + D.GAP, 0)
				a.mine.none:SetText(L["Aucun sort à recharge pour l'instant"])
				a.totems = ILL.CdRow(a, "Mes totems", "totemPanel")
				a.totems.icons = {}
				a.group = ILL.CdRow(a, "Du groupe", "groupCooldowns")
				a.group.title = UI.Text(a.group, 10.5)
				a.group.title:SetText(L["Recharges du groupe"])
				a.group.title:SetPoint("TOPLEFT", D.LABEL_W + D.GAP, 0)
				a.group.label:ClearAllPoints()
				a.group.label:SetPoint("TOPLEFT", 0, -1) -- (en face du titre)
				a.group.lines = {}
				return a
			end,
			paint = function(a)
				local size = math.min(D.ICON_MAX, Z.UnderRowIconSize and Z.UnderRowIconSize() or 20)
				local y = a.fh + D.ROW_GAP
				local width = D.LABEL_W + D.GAP + a.fw
				-- 1. mes recharges, les prêtes nettes, celles qui rechargent grisées avec leur cercle et leurs secondes
				local icons, shown = ILL.CooldownIcons(), {}
				for i, icon in ipairs(icons) do
					local state = ILL.CD_STATES[i]
					if i > D.ICONS then break end
					if state or not onlyCooling then shown[#shown + 1] = { icon = icon, state = state } end
				end
				local row = a.mine
				ILL.CdIcons(row, row.icons, #shown, size)
				for i, item in ipairs(shown) do
					local f = row.icons[i]
					f.icon:SetTexture(item.icon.icon)
					f.icon:SetDesaturated(item.state and true or false) -- (Cooldowns.lua : grisée et un peu pâle)
					f.icon:SetAlpha(item.state and 0.75 or 1)
					if item.state then ILL.Frozen(f.cd, item.state[1] / item.state[2], item.state[2]) else ILL.Unfreeze(f.cd) end
				end
				row.none:SetShown(#shown == 0)
				row:SetSize(D.LABEL_W + D.GAP + math.max(#shown * (size + 2), row.none:GetStringWidth()), size)
				row:SetPoint("TOPLEFT", 0, -y)
				ILL.CdGhost(row, db.cooldownPanel)
				width, y = math.max(width, row:GetWidth()), y + size + D.ROW_GAP
				-- 2. mes totems (ceux de la classe qui en pose), un emplacement vide pâle
				local totems = Z.totemIcons and Z.totemIcons[totemClass] or {}
				row = a.totems
				local count = totemClass and #Z.totemSlots[totemClass] or 0
				ILL.CdIcons(row, row.icons, count, size)
				for i = 1, count do
					local f, rest = row.icons[i], ILL.TOTEM_RESTS[i]
					f.icon:SetTexture(totems[i] or "Interface\\Icons\\INV_Misc_QuestionMark")
					f:SetAlpha(rest and 1 or 0.3)
					if rest then ILL.Frozen(f.cd, rest, 120) else ILL.Unfreeze(f.cd) end
				end
				row:SetSize(D.LABEL_W + D.GAP + count * (size + 2), size)
				row:SetPoint("TOPLEFT", 0, -y)
				row:SetShown(count > 0)
				ILL.CdGhost(row, db.totemPanel and slots ~= nil)
				if count > 0 then width, y = math.max(width, row:GetWidth()), y + size + D.ROW_GAP end
				-- 3. les recharges du groupe : le titre, puis une ligne par sort (son icône, l'allié à la couleur de
				-- sa classe, net s'il est prêt, pâle avec ses secondes sinon), comme GroupCooldowns.lua
				row = a.group
				local spells, line = ILL.GroupSpells(), 13
				local x0 = D.LABEL_W + D.GAP
				row.title:SetTextColor(UI.accent[1], UI.accent[2], UI.accent[3])
				local w = row.title:GetStringWidth()
				for i, spell in ipairs(spells) do
					local l = row.lines[i]
					if not l then
						l = CreateFrame("Frame", nil, row)
						l.icon = l:CreateTexture(nil, "ARTWORK")
						l.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						l.icon:SetSize(line, line)
						l.icon:SetPoint("LEFT")
						l.name = UI.Text(l, 10.5)
						l.name:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
						l.clock = UI.Text(l, 10.5)
						l.clock:SetTextColor(0.9, 0.9, 0.9)
						l.clock:SetPoint("LEFT", l.name, "RIGHT", 2, 0)
						row.lines[i] = l
					end
					local who, left = ILL.GROUP[i][1], ILL.GROUP[i][2]
					l.icon:SetTexture(Z.SpellIcon(spell.id))
					l.icon:SetDesaturated(left and true or false)
					local r, g, b = Z.ClassColor(spell.class)
					l.name:SetText(who)
					l.name:SetTextColor(r, g, b, left and 0.55 or 1)
					l.clock:SetText(left and (left >= 60 and ("%d:%02d"):format(math.floor(left / 60), left % 60) or L["%d s"]:format(left)) or "")
					l:SetSize(line + 6 + l.name:GetStringWidth() + 2 + l.clock:GetStringWidth(), line)
					l:ClearAllPoints()
					l:SetPoint("TOPLEFT", x0, -(14 + (i - 1) * (line + 2)))
					l:Show()
					w = math.max(w, l:GetWidth())
				end
				for i = #spells + 1, #row.lines do row.lines[i]:Hide() end
				local h = 14 + #spells * (line + 2) - 2
				row:SetSize(x0 + w, h)
				row:SetPoint("TOPLEFT", 0, -y)
				ILL.CdGhost(row, group)
				width, y = math.max(width, row:GetWidth()), y + h
				a:SetSize(width, y)
			end },
	}
end, { "cooldownPanel", "cooldownShow", "totemPanel", "groupCooldowns", "cooldownShare", "syncEnabled", ILL.IgnoredKey }))

-- Bandes de « Sorts et raccourcis » (maquette : illBehave, illRanks ; 10e2a). Des dessins à côté des fausses
-- cases (UI.Band : kind, build, paint), avec les sorts du joueur : ses raccourcis, son grimoire, sa résurrection
-- (Z.classRes). Rien d'écrit pour une classe : une classe sans rang ni résurrection a des légendes justes.
ILL.GRAY = { 0.784, 0.784, 0.784 } -- traits de la frise (maquette : #c8c8c8)
ILL.WORD = { 0.604, 0.604, 0.604 } -- mots sous la frise (#9a9a9a)
ILL.PANEL = { 0.071, 0.075, 0.09 } -- fond de la liste des rangs (#121317)
ILL.GOLD = { 0.886, 0.718, 0.380 } -- bijou choisi
ILL.ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- masque rond du jeu (Logo.lua)

-- Mon premier raccourci qui lance un sort (pas Cibler ni Menu du joueur), ou nil

function ILL.HealBinding()
	for _, binding in ipairs(Z:Bindings()) do
		if Z.TakesTrinket(binding.value) and HOME.BindIcon(binding.value) then return binding end
	end
end

-- Lancement : la frise appui / relâché, un mort, un ennemi
ILL.Behave = ILL.FollowClicks(ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local heal = ILL.HealBinding()
	local icon = heal and HOME.BindIcon(heal.value) or "Interface\\Icons\\INV_Misc_QuestionMark"
	-- la résurrection de ma classe (le druide : une autre en combat)
	local res = Z.classRes[Z.class]
	local raise = res and C_Spell.GetSpellName(res[1])
	local fight = res and res.combat and C_Spell.GetSpellName(res.combat)
	local dead
	if db.autoRes and raise then
		dead = fight and L["Votre raccourci de soin lance %s (%s en combat)"]:format(raise, fight)
			or L["Votre raccourci de soin lance %s"]:format(raise)
	else
		dead = L["Votre raccourci de soin ne fait rien sur un mort"]
	end
	return {
		{ kind = "frise", go = "castOnDown", spell = heal and HOME.SpellID(heal.value), caption = L[db.castOnDown and "Le sort part dès l'appui" or "Le sort part quand le bouton est relâché"],
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a:SetSize(150, 44)
				local line = UI.Tex(a, "ARTWORK", 0.42, 0.435, 0.47, 1)
				line:SetSize(134, 1)
				line:SetPoint("TOPLEFT", 8, -30)
				for i, x in ipairs({ 30, 110 }) do -- flèche vers le bas (appui), vers le haut (relâché)
					local stem = UI.Tex(a, "ARTWORK", ILL.GRAY[1], ILL.GRAY[2], ILL.GRAY[3], 1)
					stem:SetSize(1.5, 17)
					stem:SetPoint("TOP", a, "TOPLEFT", x, -13)
					local head = a:CreateTexture(nil, "ARTWORK")
					head:SetTexture(UI.GAME.arrow)
					head:SetVertexColor(ILL.GRAY[1], ILL.GRAY[2], ILL.GRAY[3])
					head:SetSize(9, 9)
					head:SetRotation(i == 1 and -math.pi / 2 or math.pi / 2)
					head:SetPoint("CENTER", a, "TOPLEFT", x, i == 1 and -26 or -16)
					local word = UI.Text(a, 9)
					word:SetTextColor(ILL.WORD[1], ILL.WORD[2], ILL.WORD[3])
					word:SetPoint("TOP", a, "TOPLEFT", x, -34)
					word:SetText(L[i == 1 and "appui" or "relâché"])
				end
				a.dot = a:CreateTexture(nil, "OVERLAY") -- le sort, rond, au-dessus du moment où il part
				a.dot:SetSize(10, 10)
				local mask = a:CreateMaskTexture()
				mask:SetTexture(ILL.ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
				mask:SetAllPoints(a.dot)
				a.dot:AddMaskTexture(mask)
				return a
			end,
			paint = function(a)
				a.dot:SetTexture(icon)
				a.dot:ClearAllPoints()
				a.dot:SetPoint("CENTER", a, "TOPLEFT", db.castOnDown and 30 or 110, -6)
			end },
		{ index = 6, w = 110, h = 38, pose = P({ class = "PALADIN", health = 0, name = "Kesh" }), go = "autoRes", caption = dead,
			spell = db.autoRes and raise and res[1] or nil },
		{ index = 7, w = 110, h = 38, pose = P({ health = 76, enemy = true, name = L["Squelette"], text = L["Cible"] }), go = "enemyGuard",
			caption = L[db.enemyGuard and "Ennemi : un raccourci sans sort du côté « Ennemis » ne lance rien" or "Ennemi : votre soin part quand même"] },
	}
end, { "castOnDown", "autoRes", "enemyGuard" }))

-- Un de mes sorts à plusieurs rangs, celui d'un de mes raccourcis d'abord (Z:KnownSpells), et ce raccourci
function ILL.RankSpell()
	local known, first = {}, nil
	for _, spell in ipairs(Z:KnownSpells()) do
		if (spell.top or 0) > 1 then
			known[spell.name] = spell
			first = first or spell
		end
	end
	for _, binding in ipairs(Z:Bindings()) do
		local _, name = Z.CastOf(binding.value)
		if name and known[name] then return known[name], binding end
	end
	return first, ILL.HealBinding()
end

-- Le rang qu'un joueur de ce niveau reçoit (Z.CanReceive, la règle du jeu de Z.FitRank)
function ILL.Received(spell, level)
	local best
	for _, rank in ipairs(spell.ranks) do
		if Z.CanReceive(rank.id, level) then best = rank end
	end
	return best
end

-- Rangs et bijoux : la liste des rangs d'un sort, un joueur de bas niveau, une ligne avec ses bijoux
ILL.Ranks = ILL.FollowClicks(ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local spell, binding = ILL.RankSpell()
	local ranks = spell and spell.ranks or {}
	local top = ranks[#ranks]
	local topLevel = top and Z.RankFacts(top.id)
	local level = topLevel and math.max(1, topLevel - 16) or 44 -- un joueur trop bas pour mon rang le plus haut
	local rows = {} -- textes de la liste : mes quatre rangs les plus hauts, ou « Rang le plus haut »
	if db.rankChoice and top then
		for i = #ranks, math.max(1, #ranks - 3), -1 do
			local rank = ranks[i]
			local text = (rank.sub and rank.sub ~= "") and rank.sub or L["Rang %d"]:format(rank.n)
			local learned = Z.RankFacts(rank.id)
			rows[#rows + 1] = learned and text .. " · " .. L["niveau %d"]:format(learned) or text
		end
	else
		rows[1] = L["Rang le plus haut"]
	end
	local title = spell and spell.name or (binding and SpellText(binding.value)) or L["Sort"]
	local got = spell and ILL.Received(spell, level)
	local cell
	if not db.rankChoice then
		cell = L["Joueur de niveau %d : le jeu baisse le rang tout seul"]:format(level)
	elseif db.rankAdapt and got then
		cell = L["Joueur de niveau %d : il reçoit le rang %d"]:format(level, got.n)
	else
		cell = L["Il reçoit le rang choisi"]
	end
	return {
		{ kind = "rangs", go = "rankChoice", spell = top and top.id, caption = L[db.rankChoice and "Clic droit sur un sort de la fenêtre de choix : ses rangs" or "Toujours le rang le plus haut"],
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a.bg = UI.Tex(a, "BACKGROUND", ILL.PANEL[1], ILL.PANEL[2], ILL.PANEL[3], 1)
				a.bg:SetAllPoints()
				UI.Border(a, 1):SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
				a.title = UI.Label(a, 11, nil, "accent")
				a.title:SetPoint("TOPLEFT", 10, -7)
				a.on = UI.Tex(a, "BORDER", 1, 1, 1, 0.06) -- le rang choisi, éclairé
				a.lines = {}
				return a
			end,
			paint = function(a)
				a.title:SetText(title)
				local width = a.title:GetStringWidth()
				for i, text in ipairs(rows) do
					local line = a.lines[i]
					if not line then
						line = UI.Label(a, 11, nil, i == 1 and "text" or "dim")
						line:SetPoint("TOPLEFT", 10, -7 - i * 15)
						a.lines[i] = line
					end
					line:SetText(text)
					line:Show()
					width = math.max(width, line:GetStringWidth())
				end
				for i = #rows + 1, #a.lines do a.lines[i]:Hide() end
				a:SetSize(math.max(150, math.ceil(width) + 20), 12 + (#rows + 1) * 15)
				a.on:ClearAllPoints()
				a.on:SetPoint("TOPLEFT", 1, -5 - 15)
				a.on:SetPoint("RIGHT", -1, 0)
				a.on:SetHeight(15)
			end },
		{ index = 8, w = 120, h = 38, pose = P({ class = "HUNTER", health = 55, name = "Pipou", text = L["niveau %d"]:format(level) }), go = "rankAdapt",
			caption = cell },
		{ kind = "ligne", br = true, go = "trinketButtons", spell = binding and HOME.SpellID(binding.value) or spell and spell.id, caption = L[db.trinketButtons and "Bijou du haut utilisé juste avant le sort" or "Pas de bouton de bijou"],
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a.key = UI.Label(a, 11.5)
				a.key:SetPoint("LEFT")
				a.box = CreateFrame("Frame", nil, a) -- l'icône du sort, à bord noir
				a.box:SetSize(12, 12)
				UI.Border(a.box, 1)
				a.icon = a.box:CreateTexture(nil, "ARTWORK")
				a.icon:SetAllPoints()
				a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				a.name = UI.Label(a, 11.5)
				a.trinkets = {}
				for index = 1, 2 do
					local t = CreateFrame("Frame", nil, a)
					t:SetSize(16, 16)
					t.icon = t:CreateTexture(nil, "ARTWORK")
					t.icon:SetAllPoints()
					t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					UI.Border(t, 1) -- (noir)
					t.chosen = UI.Border(t, 1, 1)
					t.chosen:SetColor(ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3], 1)
					a.trinkets[index] = t
				end
				return a
			end,
			paint = function(a)
				local value = binding and binding.value
				a.key:SetText(binding and Z:TriggerLabel(binding) or L["Clic gauche"])
				if value then HOME.SetBindIcon(a.icon, value) else a.icon:SetTexture(spell and spell.icon) end
				a.box:ClearAllPoints()
				a.box:SetPoint("LEFT", a.key, "RIGHT", 10, 0)
				a.name:SetText(value and SpellText(value) or title)
				a.name:ClearAllPoints()
				a.name:SetPoint("LEFT", a.box, "RIGHT", 6, 0)
				local width = a.key:GetStringWidth() + 10 + 12 + 6 + a.name:GetStringWidth()
				for index, t in ipairs(a.trinkets) do
					local on = index == 1 -- le bijou du haut, choisi
					t:SetShown(db.trinketButtons)
					t.icon:SetTexture(TrinketIcon(Z.TRINKET_SLOTS[index], on))
					t.icon:SetAlpha(on and 1 or 0.5)
					t.chosen:SetShown(on)
					t:ClearAllPoints()
					t:SetPoint("LEFT", a.name, "RIGHT", 6 + (index - 1) * 19, 0)
				end
				if db.trinketButtons then width = width + 6 + 16 + 3 + 16 end
				a:SetSize(math.ceil(width), 20)
			end },
	}
end, { "rankChoice", "rankAdapt", "trinketButtons" }))

-- Macros pour les barres (maquette : illMacros ; 10e2b) : les vraies icônes « Lyo: » de mes raccourcis (Z:BarMacros),
-- qu'on clique ou qu'on glisse dans une barre de sorts, une flèche d'or, puis les six premières cases de ma barre
-- principale, vraies elles aussi : leur icône et leur touche, et une icône « Lyo: » déposée (glissée, ou cliquée
-- puis cliquée sur la case) s'y pose (PlaceAction, hors combat).
-- Comme dans le jeu, ce que la case portait revient sous la souris. Partie coupée : icônes et cases sous le voile,
-- jamais prises en main ni remplies.
-- Une case de ma barre principale reçoit ce que je tiens sous la souris (une macro seulement : jamais autre chose)
function ILL.DropOnSlot(slot)
	if not Z.db.actionBarMacros or GetCursorInfo() ~= "macro" then return end
	if InCombatLockdown() then return Z:Print(L["impossible de modifier les macros en combat."]) end
	PlaceAction(slot.n)
	Z.RefreshClicks() -- la bande montre la case remplie
end
ILL.MACRO = { NONE = "Interface\\Icons\\INV_Misc_QuestionMark", ICON = 26, ICON_GAP = 4, PER_ROW = 5, GAP = 14, ARROW_W = 34, SLOT = 24, SLOT_GAP = 3, SLOTS = 6,
	SLOT_BG = { 0.047, 0.051, 0.063 }, SLOT_LINE = { 0.227, 0.235, 0.259 }, CAPTION_W = 250 }
function ILL.MacroIcon(parent)
	local M = ILL.MACRO
	local icon = CreateFrame("Button", nil, parent)
	icon:SetSize(M.ICON, M.ICON)
	icon.texture = icon:CreateTexture(nil, "ARTWORK")
	icon.texture:SetAllPoints()
	icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon.border = UI.Border(icon, 1)
	icon:RegisterForDrag("LeftButton")
	icon:SetScript("OnClick", PickupBarMacro)
	icon:SetScript("OnDragStart", PickupBarMacro)
	icon:SetScript("OnEnter", function(button)
		button.border:SetColor(ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3])
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:SetText(button.macro.name, UI.accent[1], UI.accent[2], UI.accent[3])
		GameTooltip:AddLine(button.macro.body, 1, 1, 1)
		GameTooltip:AddLine(L[Z.db.actionBarMacros and "Cliquez, puis déposez dans une barre de sorts." or "Cochez « Macros pour les barres » : Lyorune crée cette macro."], 0.6, 0.6, 0.65)
		GameTooltip:Show()
	end)
	icon:SetScript("OnLeave", function(button)
		button.border:SetColor(0, 0, 0)
		GameTooltip:Hide()
	end)
	return icon
end
ILL.Macros = ILL.FollowClicks(ILL.Make(function()
	local M = ILL.MACRO
	local macros = Z:BarMacros()
	return {
		{ kind = "macros", captionW = M.CAPTION_W,
			caption = L["Une icône « Lyo: » par sort de vos raccourcis, à glisser dans une barre ; elle vise le joueur sous la souris, sinon votre cible, sinon vous"],
			build = function(parent)
				local a = CreateFrame("Frame", nil, parent)
				a.icons = CreateFrame("Frame", nil, a)
				a.arrow = CreateFrame("Frame", nil, a) -- trait et pointe d'or (maquette : 34 × 14)
				a.arrow:SetSize(M.ARROW_W, 14)
				local stem = UI.Tex(a.arrow, "ARTWORK", ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3], 1)
				stem:SetSize(26, 1.5)
				stem:SetPoint("LEFT", 2, 0)
				local head = a.arrow:CreateTexture(nil, "ARTWORK")
				head:SetTexture(UI.GAME.arrow)
				head:SetVertexColor(ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3])
				head:SetSize(10, 10)
				head:SetPoint("RIGHT", -2, 0)
				a.bar = CreateFrame("Frame", nil, a) -- une barre de sorts du jeu, six cases vides
				a.bar:SetSize(M.SLOTS * M.SLOT + (M.SLOTS - 1) * M.SLOT_GAP, M.SLOT)
				a.slots = {}
				for i = 1, M.SLOTS do -- les cases 1 à 6 de ma barre principale
					local slot = CreateFrame("Button", nil, a.bar)
					slot.n = i
					slot:SetSize(M.SLOT, M.SLOT)
					slot:SetPoint("LEFT", (i - 1) * (M.SLOT + M.SLOT_GAP), 0)
					UI.Tex(slot, "BACKGROUND", M.SLOT_BG[1], M.SLOT_BG[2], M.SLOT_BG[3], 1):SetAllPoints()
					slot.edge = UI.Border(slot, 1)
					slot.edge:SetColor(M.SLOT_LINE[1], M.SLOT_LINE[2], M.SLOT_LINE[3], 1)
					slot.icon = slot:CreateTexture(nil, "ARTWORK")
					slot.icon:SetPoint("TOPLEFT", 1, -1)
					slot.icon:SetPoint("BOTTOMRIGHT", -1, 1)
					slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					slot.key = UI.Text(slot, 9)
					slot.key:SetPoint("TOPRIGHT", -1, -1)
					slot:SetScript("OnClick", ILL.DropOnSlot)
					slot:SetScript("OnReceiveDrag", ILL.DropOnSlot)
					slot:SetScript("OnEnter", function(self)
						self.edge:SetColor(ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3], 1)
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:SetText(L["Case %d de votre barre principale"]:format(self.n), UI.accent[1], UI.accent[2], UI.accent[3])
						GameTooltip:AddLine(L["Déposez-y une icône « Lyo: » : elle remplace ce que la case porte, qui revient sous la souris."], 1, 1, 1, true)
						GameTooltip:Show()
					end)
					slot:SetScript("OnLeave", function(self)
						self.edge:SetColor(M.SLOT_LINE[1], M.SLOT_LINE[2], M.SLOT_LINE[3], 1)
						GameTooltip:Hide()
					end)
					a.slots[i] = slot
				end
				return a
			end,
			paint = function(a)
				for i = #barIcons + 1, #macros do barIcons[i] = ILL.MacroIcon(a.icons) end
				for i, icon in ipairs(barIcons) do
					local macro = macros[i]
					icon.macro = macro
					icon:SetShown(macro ~= nil)
					if macro then
						icon.texture:SetTexture(macro.icon or M.NONE)
						icon:ClearAllPoints()
						icon:SetPoint("TOPLEFT", ((i - 1) % M.PER_ROW) * (M.ICON + M.ICON_GAP), -math.floor((i - 1) / M.PER_ROW) * (M.ICON + M.ICON_GAP))
					end
				end
				local count = #macros
				local across = math.min(count, M.PER_ROW)
				local iconsW = across > 0 and across * M.ICON + (across - 1) * M.ICON_GAP or 0
				local height = count > 0 and math.ceil(count / M.PER_ROW) * (M.ICON + M.ICON_GAP) - M.ICON_GAP or M.SLOT
				a.icons:SetSize(math.max(1, iconsW), height)
				a.icons:ClearAllPoints()
				a.icons:SetPoint("LEFT")
				a.arrow:ClearAllPoints()
				a.arrow:SetPoint("LEFT", iconsW + (count > 0 and M.GAP or 0), 0)
				a.bar:ClearAllPoints()
				a.bar:SetPoint("LEFT", a.arrow, "RIGHT", M.GAP, 0)
				for _, slot in ipairs(a.slots) do -- ce que porte vraiment chaque case, et sa touche
					local texture = GetActionTexture and GetActionTexture(slot.n)
					local key = GetBindingKey and GetBindingKey("ACTIONBUTTON" .. slot.n)
					texture = HOME.Plain(texture) and texture or nil
					slot.icon:SetTexture(texture)
					slot.icon:SetShown(texture ~= nil)
					slot.key:SetText(HOME.Plain(key) and GetBindingText and GetBindingText(key, true) or "")
				end
				a:SetSize(iconsW + (count > 0 and M.GAP or 0) + M.ARROW_W + M.GAP + a.bar:GetWidth(), math.max(height, M.SLOT))
			end },
	}
end, { "actionBarMacros", "rankChoice" }, nil, true))

-- Affaiblissements (maquette : illDispel, illIcons ; 10g1). Ce que voit votre classe : les types qu'elle dissipe
-- (Z.canDispel, de Z.dispelSpells), le vrai tri des places (Z.DebuffOrder, Auras.lua) sur une liste d'affaiblissements
-- portés, de fausses auras : aucune valeur lue sur un vrai joueur. Images du jeu vérifiées sur wago.tools.
ILL.ICONS = "Interface\\Icons\\"
-- Ce que porte le joueur de la bande, dans l'ordre du jeu ; shown : le premier « Toujours montrés » coché (son vrai
-- sort) ; left, duration : ses secondes restantes et sa durée (plus de 5 min : écarté en « Utiles »)
ILL.WORN = {
	{ name = "Malédiction de faiblesse", dispelName = "Curse", texture = "Spell_Shadow_CurseOfTounges", left = 12, duration = 120 },
	{ name = "Mot de l'ombre : Douleur", dispelName = "Magic", texture = "Spell_Shadow_ShadowWordPain", left = 10, duration = 18 },
	{ name = "Poison mortel", dispelName = "Poison", texture = "Ability_Rogue_DualWeild", left = 6, duration = 12 },
	{ name = "Peste progressive", dispelName = "Disease", texture = "Spell_Nature_BloodLust", left = 15, duration = 30 },
	{ name = "Blessures profondes", texture = "Ability_BackStab", left = 9, duration = 12 },
	{ shown = true, left = 14, duration = 15 },
	{ name = "Épuisement", texture = "Spell_Nature_Sleep", left = 580, duration = 600 },
	{ name = "Hémorragie", texture = "Ability_Rogue_Rupture", left = 4, duration = 15 },
}
ILL.WORN_OF = {} -- l'affaiblissement porté de chaque type
for _, entry in ipairs(ILL.WORN) do if entry.dispelName then ILL.WORN_OF[entry.dispelName] = entry end end
ILL.TYPE_NAMES = { Magic = "Magie", Curse = "Malédiction", Poison = "Poison", Disease = "Maladie" }
ILL.SOUND = " |TInterface\\Common\\VoiceChat-Speaker:12:12|t" -- (le haut-parleur du jeu, à la place du ♪ de la maquette)

-- Les fausses auras portées (numéro d'aura : leur place), et celles que je dissipe, bornées comme sur les cases
function ILL.Worn()
	local worn, dispellable = {}, {}
	for i, entry in ipairs(ILL.WORN) do
		local aura = { auraInstanceID = i, dispelName = entry.dispelName, left = entry.left, duration = entry.duration }
		if entry.shown then -- le premier sort de départ encore coché, sinon un autre coché, sinon rien (mon sort
			-- bloqué n'y est pas quand il va au bout de mes soins, Z.ShownIds : un prêtre voit alors Longanimité)
			local shown = Z.ShownIds()
			for _, id in ipairs(Z.shownDebuffs) do
				if not aura.spellId and shown[id] then aura.spellId = id end
			end
			if not aura.spellId then aura.spellId = next(shown) end
			aura.name = aura.spellId and Z.SpellName(aura.spellId)
			aura.texture = aura.spellId and C_Spell.GetSpellTexture(aura.spellId)
			aura.shown = true
		else
			aura.name, aura.texture = L[entry.name], ILL.ICONS .. entry.texture
		end
		if aura.name then
			worn[#worn + 1] = aura
			if aura.dispelName and Z.canDispel and Z.canDispel[aura.dispelName] and #dispellable < Z.DispelCount() then
				dispellable[#dispellable + 1] = aura
			end
		end
	end
	return worn, dispellable
end

Z.BandWorn = ILL.Worn -- (pour les tests : la bande trie comme une vraie case)

-- Les listes qui changent le tri, en un texte : la bande se redessine quand l'une change
function ILL.DebuffLists()
	local parts = {}
	for _, key in ipairs({ "importantNames", "ignoredNames" }) do
		for name in pairs(Z.db[key]) do parts[#parts + 1] = key .. name end
	end
	for id in pairs(Z.ShownIds()) do parts[#parts + 1] = id end
	for kind in pairs(Z.canDispel or {}) do parts[#parts + 1] = kind end -- (spécialisation changée, page ouverte)
	table.sort(parts, function(a, b) return tostring(a) < tostring(b) end)
	return table.concat(parts, ",")
end

-- Quatre cases, une par type : le cadre, l'image du type et le son seulement pour un type que vous dissipez
ILL.DISPEL_CELLS = { { "Magic", "MAGE" }, { "Curse", "SHAMAN" }, { "Poison", "HUNTER" }, { "Disease", "ROGUE" } }
ILL.Dispel = ILL.Make(function()
	local db, figs = Z.db, {}
	for i, cell in ipairs(ILL.DISPEL_CELLS) do
		local kind = cell[1]
		local mine = Z.canDispel and Z.canDispel[kind]
		local caption = L[ILL.TYPE_NAMES[kind]]
		if not mine then caption = caption .. "\n" .. L["vous ne la dissipez pas"]
		elseif db.soundDispel and db.showDispel then caption = caption .. ILL.SOUND end
		local entry = ILL.WORN_OF[kind]
		local debuff = { name = L[entry.name], dispelName = kind, texture = ILL.ICONS .. entry.texture, left = 8, duration = 12 }
		figs[i] = { index = ILL.PLACES[i], w = 96, h = 42, caption = caption, go = "showDispel",
			pose = Z.FakePose({ class = cell[2], health = 64, dispelKind = mine and kind or nil, debuffs = { debuff } }) }
	end
	return figs, 12
end, { "showDispel", "dispelIcon", "soundDispel", "showDebuffs", "debuffCountdown", "dispelBig", ILL.DebuffLists })

-- Secondes en mots (« 12 s », « 9:40 »), comme l'infobulle
function ILL.Seconds(left)
	if left >= 60 then return ("%d:%02d"):format(math.floor(left / 60), left % 60) end
	return L["%d s"]:format(left)
end

-- La case du joueur, sa rangée triée, et au-dessus l'infobulle du jeu dessinée sur la première icône, avec la flèche
ILL.TIP = { BG = { 0.063, 0.067, 0.078 }, EDGE = { 0.420, 0.435, 0.471 }, ROOM = 38, W = 200, H = 62 }
-- Un cadre d'infobulle du jeu dessiné : fond et bordure
function ILL.TipFrame(parent)
	local T, tip = ILL.TIP, CreateFrame("Frame", nil, parent)
	tip.bg = UI.Tex(tip, "BACKGROUND", T.BG[1], T.BG[2], T.BG[3], 1)
	tip.bg:SetAllPoints()
	UI.Border(tip, 1):SetColor(T.EDGE[1], T.EDGE[2], T.EDGE[3], 1)
	return tip
end
function ILL.DebuffCell(f)
	local art = CreateFrame("Frame", nil, f)
	art.cell = Z.FakeCell(art)
	art.tip = ILL.TipFrame(art)
	art.tip.name = UI.Text(art.tip, 11)
	art.tip.name:SetPoint("TOPLEFT", 7, -5)
	art.tip.name:SetTextColor(1, 1, 1)
	art.tip.when = UI.Text(art.tip, 10.5)
	art.tip.when:SetPoint("TOPLEFT", art.tip.name, "BOTTOMLEFT", 0, -2)
	art.tip.when:SetTextColor(0.91, 0.91, 0.91)
	art.pointer = art:CreateTexture(nil, "OVERLAY", nil, 7)
	art.pointer:SetTexture(ILL.CURSOR)
	art.pointer:SetSize(16, 16)
	return art
end

ILL.Debuffs = ILL.Make(function()
	local db, T = Z.db, ILL.TIP
	local worn, dispellable = ILL.Worn()
	local row = db.showDebuffs and Z.DebuffOrder(worn, dispellable, Z.ShowsLockouts(), {}, Z.AuraRows()) or {}
	local inRow = {}
	for _, aura in ipairs(row) do inRow[aura] = true end
	local caption
	if not db.showDebuffs then caption = L["Aucune icône d'affaiblissement"]
	elseif #row == 1 then caption = L["1 icône sur %d affaiblissements portés"]:format(#worn)
	else caption = L["%d icônes sur %d affaiblissements portés"]:format(#row, #worn) end
	local _, _, name = Z.PreviewMember(3)
	local cell = {
		kind = "debuffCell", build = ILL.DebuffCell, go = "debuffMode", caption = caption, captionW = 220,
		paint = function(art)
			local cellW, cellH = Z.CellSize()
			local side = Z.SideRoom(cellW, cellH) -- (icônes hors de la case comprises)
			local scale = math.min(T.W / (cellW + side), T.H / cellH)
			art.cell:SetScale(scale)
			-- (le cadre et l'image du type : le premier à dissiper, comme une vraie case, icônes cachées ou non)
			Z.DrawFakeCell(art.cell, 3, false, cellW, cellH, nil, Z.FakePose({ class = "WARRIOR", health = 58, debuffs = row,
				dispelKind = dispellable[1] and dispellable[1].dispelName }))
			art.cell:ClearAllPoints()
			art.cell:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", 0, 0)
			art:SetSize((cellW + side) * scale, cellH * scale + T.ROOM)
			-- l'infobulle du jeu au survol de la première icône (réglage « Infos des icônes »)
			local first = row[1] and art.cell.debuffs and art.cell.debuffs[1]
			local tip = first and db.auraTooltips ~= "NO"
			art.tip:SetShown(tip and true or false)
			art.pointer:SetShown(tip and true or false)
			if not tip then return end
			art.tip.name:SetText(row[1].name)
			art.tip.when:SetText(L[db.auraTooltips == "OOC" and "Hors combat seulement" or "Même en combat"] .. " · |cffffd100"
				.. ILL.Seconds(row[1].left) .. "|r")
			art.tip:SetSize(math.max(art.tip.name:GetStringWidth(), art.tip.when:GetStringWidth()) + 16, 36)
			-- au-dessus de la case et devant, depuis son bord gauche (maquette) : accrochée à l'icône, plus large
			-- qu'elle, l'infobulle partait vers la gauche et sortait de la page
			art.tip:SetFrameLevel(first:GetFrameLevel() + 5)
			art.tip:ClearAllPoints()
			art.tip:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", -6, cellH * scale + 3)
			art.pointer:ClearAllPoints()
			art.pointer:SetPoint("TOPLEFT", first, "CENTER", 0, 0)
		end,
	}
	-- la liste de ce qu'il porte : en clair ce qui est montré, pâle le reste, avec ce qui le distingue
	local list = {
		kind = "debuffWorn", go = "debuffCount", caption = "",
		build = function(f)
			local art = CreateFrame("Frame", nil, f)
			art.head = UI.Text(art, 10.5)
			art.head:SetPoint("TOPLEFT")
			art.head:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
			art.lines = {}
			return art
		end,
		paint = function(art)
			art.head:SetText(L["Ce que porte %s :"]:format(name))
			local widest = art.head:GetStringWidth()
			for i, aura in ipairs(worn) do
				local line = art.lines[i]
				if not line then
					line = UI.Text(art, 10.5)
					line:SetPoint("TOPLEFT", art.head, "BOTTOMLEFT", 12, -2 - (i - 1) * 15)
					line:SetTextColor(0.80, 0.81, 0.83)
					-- le rond plein ou vide, dessiné : les polices du jeu n'ont pas ces signes (rectangles à l'écran)
					line.dot = ILL.Round(art, 7)
					line.dot:SetPoint("RIGHT", line, "LEFT", -5, 0)
					art.lines[i] = line
				end
				local what
				local c = aura.dispelName and Z.DISPEL_RGB[aura.dispelName]
				if c then
					what = ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, L[ILL.TYPE_NAMES[aura.dispelName]])
				elseif aura.shown then
					what = L["toujours montré"]
				elseif aura.duration > 300 then
					what = L["plus de 5 min"]
				end
				line:SetText(aura.name .. (what and "  " .. what or ""))
				line:SetAlpha(inRow[aura] and 1 or 0.4)
				line:Show()
				-- (pâli par sa couleur : avec une transparence, le bord se verrait à travers le rond vide)
				local edge, fill = inRow[aura] and 0.81 or 0.36, inRow[aura] and 0.81 or 0.03
				line.dot.edge:SetColorTexture(edge, edge, edge, 1)
				line.dot.fill:SetColorTexture(fill, fill, fill, 1)
				line.dot:Show()
				widest = math.max(widest, 12 + line:GetStringWidth())
			end
			for i = #worn + 1, #art.lines do
				art.lines[i]:Hide()
				art.lines[i].dot:Hide()
			end
			art:SetSize(math.max(200, math.ceil(widest)), 17 + #worn * 15)
		end,
	}
	return { cell, list }, 22
end, { "showDebuffs", "debuffMode", "dispelCount", "debuffCount", "debuffCountdown", "auraTooltips", "showDispel",
	"showHots", "showLockouts", "dispelBig", ILL.DebuffLists })

-- Importants (maquette : illImportant ; 10g2) : un affaiblissement de boss sur une case, le contrôle subi sur l'autre,
-- dessinés par les règles des vraies cases (Preview.lua, pose bigAura, glow, controlAura). La grande icône se pose au
-- centre de la case, comme en vrai (Themes.lua, homes.big, la place du contrôle subi). Comme sur une
-- vraie case (Z.DebuffOrder ne les retire pas), l'affaiblissement et le contrôle sont aussi dans la rangée en « Tous »
-- et « Utiles » (ils durent moins de 5 min), jamais en « Ceux que je dissipe » (ils ne se dissipent pas). Étourdi : Aiguillon perfide.
ILL.BOSS = { name = "Affaiblissement de boss", texture = "Spell_Shadow_ShadowWordPain", left = 21, duration = 30 }
ILL.STUN = { name = "Étourdi", texture = "Ability_Rogue_KidneyShot", left = 3, duration = 6 }
function ILL.Posed(entry) -- une fausse aura de la bande : nom traduit, image du jeu
	return { name = L[entry.name], texture = ILL.ICONS .. entry.texture, left = entry.left, duration = entry.duration }
end
ILL.Important = ILL.Make(function()
	local db = Z.db
	local boss, stun = ILL.Posed(ILL.BOSS), ILL.Posed(ILL.STUN)
	local inRow = db.showDebuffs and db.debuffMode ~= "DISPEL"
	local bossCaption = L[db.bossDebuffs and "Affaiblissement de boss en grand" or inRow and "Rangée normale seulement"
		or "Affaiblissement de boss non montré"]
	if db.importantGlow then bossCaption = bossCaption .. L[", contour doré qui pulse"] end
	return {
		{ index = ILL.PLACES[1], w = 130, h = 50, go = "bossDebuffs", caption = bossCaption,
			pose = Z.FakePose({ class = "PALADIN", health = 47, bigAura = boss, glow = true,
				debuffs = inRow and { boss } or nil }) },
		{ index = ILL.PLACES[2], w = 130, h = 50, go = "showControls",
			caption = L[db.showControls and "Étourdi : l'icône du contrôle au centre, liseré rouge" or "Contrôle non montré"],
			pose = Z.FakePose({ class = "WARRIOR", health = 81, controlAura = stun, debuffs = inRow and { stun } or nil }) },
	}, 12
end, { "bossDebuffs", "importantGlow", "showControls", "showDebuffs", "debuffMode", "debuffCountdown", "corners" })

-- Contrôle à dissiper d'abord (maquette du ciblage : addDebuffs, 1.72.0) : un sommeil de poison sur une case. Coché :
-- liseré à la couleur du type ; décoché : le liseré rouge des contrôles. Le cadre de dissipation s'allume dans les deux
-- cas s'il est coché (comme en jeu : il vient de la liste des affaiblissements à dissiper, pas de ce réglage)
ILL.SLEEP = { name = "Sommeil (poison)", texture = "Spell_Nature_Sleep", left = 6, duration = 8 }
function ILL.PoisonSleep()
	local sleep = ILL.Posed(ILL.SLEEP)
	sleep.dispelName = "Poison"
	return sleep
end
ILL.CcFirst = ILL.Make(function()
	local db = Z.db
	local on = db.showControls and db.ccFirst
	local badge, lit = on and db.dispelIcon, on and db.showDispel
	return {
		{ index = ILL.PLACES[1], w = 130, h = 50, go = "ccFirst",
			caption = L[not db.showControls and "Contrôle non montré"
				or badge and lit and "Sommeil (poison) que vous dissipez : couleur du type, badge du poison, et la case s'allume"
				or badge and "Sommeil (poison) que vous dissipez : couleur du type et badge du poison"
				or lit and "Sommeil (poison) que vous dissipez : couleur du type, et la case s'allume"
				or on and "Sommeil (poison) que vous dissipez : couleur du type"
				or "Liseré rouge pour tous les contrôles"],
			pose = Z.FakePose({ class = "WARRIOR", health = 81, controlAura = ILL.PoisonSleep(), dispelKind = "Poison" }) },
	}, 12
end, { "showControls", "ccFirst", "showDispel", "dispelIcon", "debuffCountdown" })

-- Perte de contrôle (maquette du ciblage : secLoc, 1.72.0) : un soigneur réduit au silence (liseré rouge au choix), un
-- joueur interrompu (école verrouillée, cadenas), et un sommeil à la fois contrôle et perte de contrôle (le contrôle
-- couvre la perte de contrôle : une seule icône). Images vérifiées sur Forever : Silence, Coup de pied.
ILL.SILENCE = { name = "Réduit au silence", texture = "Spell_Shadow_ImpPhaseShift", left = 4, duration = 6 }
ILL.KICK = { name = "École verrouillée", texture = "Ability_Kick", left = 3, duration = 4 }
ILL.Loss = ILL.Make(function()
	local db = Z.db
	local on = db.locShow
	local sleep = ILL.PoisonSleep()
	local silence, kick = ILL.Posed(ILL.SILENCE), ILL.Posed(ILL.KICK)
	kick.lock = true
	return {
		{ index = ILL.PLACES[1], w = 130, h = 50, go = "locShow",
			caption = on and (L["Soigneur réduit au silence : 4 s"] .. (db.locHealer and L[", liseré rouge"] or ""))
				or L["Un silence ne se voit pas"],
			pose = Z.FakePose({ class = "PRIEST", name = "", health = 72, role = "HEALER", loss = silence }) },
		{ index = ILL.PLACES[2], w = 130, h = 50, go = "locShow",
			caption = L[on and "Interrompu : école du Sacré verrouillée 3 s, cadenas" or "Rien ne dit qu'il est interrompu"],
			pose = Z.FakePose({ class = "PALADIN", name = "", health = 85, role = false, loss = kick }) },
		{ index = ILL.PLACES[3], w = 130, h = 50, go = "locShow",
			caption = L[on and "Un sommeil, contrôle et perte de contrôle à la fois : une seule icône" or "Un sommeil : l'icône des contrôles"],
			pose = Z.FakePose({ class = "WARRIOR", name = "", health = 81, role = false, controlAura = sleep, loss = sleep,
				dispelKind = "Poison" }) },
	}, 12
end, { "locShow", "locHealer", "showControls", "ccFirst", "showDispel", "dispelIcon", "debuffCountdown" })

-- Auras privées des boss (maquette : illPrivate) : deux auras à la place et à la taille réglées, au cadre où le jeu
-- dessine les vraies (Z.PrivateHolder, Auras.lua). Images déjà employées par le mode test (Preview.lua).
ILL.PRIVATE = { ILL.ICONS .. "Spell_Shadow_AbominationExplosion", ILL.ICONS .. "Spell_Nature_Slow" }
ILL.Private = ILL.Make(function()
	local db, place = Z.db, ""
	for _, choice in ipairs(Z.choices.privateAuraPoint) do
		if choice[1] == db.privateAuraPoint then place = L[choice[2]]:gsub("^À", "à"):gsub("^[A-Z]", string.lower) end
	end
	return {
		{ index = ILL.PLACES[3], w = 150, h = 54, go = "privateAuraPoint",
			caption = L["Deux au plus, dessinées par le jeu : %s, %d px"]:format(place, Z.AuraRows().privateSize), -- (la taille dessinée : bornée à la place libre)
			pose = Z.FakePose({ class = "WARLOCK", health = 66, private = ILL.PRIVATE }) },
	}
end, { "privateAuras", "privateAuraPoint", "privateAuraSize" })

-- Disposition (10h1, maquette : illScreen, illLayout) : de petites étiquettes de joueurs aux couleurs de leur
-- classe, rangées comme les vrais cadres (Frames.lua) : le faux groupe du mode test (Z.PreviewMember), jamais une
-- vraie unité, sauf le nom et la classe d'un joueur épinglé quand le jeu les laisse lire. Chaque cadre de l'écran
-- dessiné mène à son réglage (bulle, clic) ; le dessin du rangement mène au rangement.
ILL.TILE = { W = 52, H = 16, GAP = 2, TEXT = 8.5, PAD = 3, LABEL_H = 12 }
ILL.SCREEN = { W = 440, H = 150, BG = { 0.051, 0.055, 0.067 }, LABEL = { 0.784, 0.784, 0.784 }, PET_GAP = 4 }
ILL.LAYOUT = { GOLD = { 0.784, 0.627, 0.251 }, GAP = 6 } -- (maquette : #c8a040)
ILL.ENEMY = { 0.753, 0.224, 0.169 } -- un ennemi, en rouge comme sur la vraie case (#c0392b)
ILL.STRANGER = { 0.45, 0.48, 0.55 } -- un joueur épinglé hors du groupe : sa classe ne se lit pas
-- (les mots de la maquette pour le déplacement, selon « Déplacement des cadres »)
ILL.LOCK_WORDS = { FREE = "libre : glisser une étiquette", LOCKED = "verrouillé : rien ne bouge",
	ALT = "Alt + glisser une étiquette", CTRL = "Ctrl + glisser une étiquette", SHIFT = "Maj + glisser une étiquette" }

-- Un dessin ou une partie de dessin qui mène à son réglage (go) : éclairé au survol, comme une figure
function ILL.Leads(f, band, go)
	f.band, f.go = band, go
	if not f.hover then
		f.hover = UI.Tex(f, "BACKGROUND", 1, 1, 1, 0.06)
		f.hover:SetPoint("TOPLEFT", -2, 2)
		f.hover:SetPoint("BOTTOMRIGHT", 2, -2)
		f.hover:Hide()
		f:SetScript("OnEnter", UI.FigureEnter)
		f:SetScript("OnLeave", UI.FigureLeave)
		f:SetScript("OnMouseUp", UI.FigureClick)
	end
	f:EnableMouse(go ~= nil)
end

-- Une étiquette de joueur (maquette : .t2) : sa couleur, son nom en blanc, un trait noir
function ILL.Tile(parent)
	local t = CreateFrame("Frame", nil, parent)
	t.tex = UI.Tex(t, "ARTWORK")
	t.tex:SetAllPoints()
	UI.Border(t, 1) -- (noir)
	t.name = UI.Text(t, ILL.TILE.TEXT)
	t.name:SetPoint("LEFT", 3, 0)
	t.name:SetPoint("RIGHT", -2, 0)
	t.name:SetJustifyH("LEFT")
	t.name:SetWordWrap(false)
	return t
end
-- p : { nom, r, g, b, opacité, échelle (familier) }
function ILL.PaintTile(t, p)
	local T, k = ILL.TILE, p[6] or 1
	t:SetSize(math.floor(T.W * k + 0.5), math.floor(T.H * k + 0.5))
	t.tex:SetVertexColor(p[2], p[3], p[4], 1)
	t:SetAlpha(p[5] or 1)
	t.name:SetText(p[1] or "")
	t:Show()
end

-- Un cadre de joueurs : son étiquette (nil : cachée), ses étiquettes de joueurs en colonnes de « per » (en lignes
-- de « per » si across), sur un fond et une bordure (panel), comme Frames.lua. Renvoie sa largeur et sa hauteur.
function ILL.Block(parent)
	local b = CreateFrame("Frame", nil, parent)
	b.panel = UI.Tex(b, "BACKGROUND", 1, 1, 1, 0.05)
	b.panel:SetAllPoints()
	b.edge = UI.Border(b, 1)
	b.edge:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	b.label = UI.Text(b, ILL.TILE.TEXT)
	b.label:SetWordWrap(false)
	b.tiles = {}
	return b
end
function ILL.FillBlock(b, label, color, list, per, across, panel)
	local T = ILL.TILE
	local pad = panel and T.PAD or 0
	local top = label and T.LABEL_H or 0
	b.panel:SetShown(panel and true or false)
	b.edge:SetShown(panel and true or false)
	b.label:SetShown(label ~= nil)
	b.label:ClearAllPoints()
	b.label:SetPoint("TOPLEFT", pad, -pad)
	b.label:SetText(label or "")
	b.label:SetTextColor(color[1], color[2], color[3])
	per = math.max(1, per or #list)
	local cols, rows = 0, 0
	for i, p in ipairs(list) do
		local t = b.tiles[i] or ILL.Tile(b)
		b.tiles[i] = t
		ILL.PaintTile(t, p)
		local line, column = (i - 1) % per, math.floor((i - 1) / per)
		if across then line, column = column, line end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", pad + column * (T.W + T.GAP), -(pad + top + line * (T.H + T.GAP)))
		cols, rows = math.max(cols, column + 1), math.max(rows, line + 1)
	end
	for i = #list + 1, #b.tiles do b.tiles[i]:Hide() end
	local w = math.max(cols * (T.W + T.GAP) - T.GAP, label and math.ceil(b.label:GetStringWidth()) or 0)
	local h = top + math.max(0, rows * (T.H + T.GAP) - T.GAP)
	b:SetSize(math.max(1, w + 2 * pad), math.max(1, h + 2 * pad))
	b:Show()
	return b:GetWidth(), b:GetHeight()
end

-- Les étiquettes des vrais cadres paraissent si « Numéro de groupe au-dessus » est coché, ou pour les déplacer :
-- toujours en déplacement libre, le temps de tenir la touche sinon (Frames.lua, UpdateHandle et CanMove)
function ILL.LabelsShown()
	return Z.db.showGroupLabels or Z.db.lockMode == "FREE"
end
-- Un faux joueur : { nom, r, g, b } aux couleurs de sa classe, son rôle, sa classe
function ILL.Member(index)
	local class, role, name = Z.PreviewMember(index)
	local r, g, b = Z.ClassColor(class)
	return { name, r, g, b, index = index, class = class, role = role or "DAMAGER" }
end
-- Un joueur épinglé : son nom sans royaume, sa classe si le jeu la laisse lire (dans le groupe), gris sinon
function ILL.Pinned(full)
	local class = HOME.Readable(UnitExists(full)) and HOME.Readable(select(2, UnitClass(full)))
	local r, g, b = unpack(ILL.STRANGER)
	if class then r, g, b = Z.ClassColor(class) end
	return { full:match("^[^%-]+") or full, r, g, b }
end

-- Cadres affichés : votre écran en groupe de cinq. Le cadre « Groupe » et les familiers en face de leur maître
-- (Preview.lua : « Familier », couleur pâlie du maître, à la taille réglée) ; « Tanks » ; « Épinglés » (votre vraie
-- liste) ; « Cible » : un seul cadre de quatre cases au plus, comme Frames.lua (ma cible, la cible de ma cible, ma
-- focalisation, la cible de ma focalisation). « En combat » dans le coin quand les cadres ne paraissent qu'en combat.
function ILL.BuildScreen(f)
	local S = ILL.SCREEN
	local a = CreateFrame("Frame", nil, f)
	a:SetSize(S.W, S.H)
	a.bg = UI.Tex(a, "BACKGROUND", S.BG[1], S.BG[2], S.BG[3], 1)
	a.bg:SetAllPoints()
	a.border = UI.Border(a, 1)
	a.border:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	a.combat = UI.Text(a, 9)
	a.combat:SetPoint("BOTTOMRIGHT", -8, 6)
	a.combat:SetTextColor(0.604, 0.604, 0.604)
	a.combat:SetText(L["En combat"])
	a.blocks = {}
	for _, key in ipairs({ "group", "tanks", "pinned", "target" }) do
		a.blocks[key] = ILL.Block(a)
		ILL.Leads(a.blocks[key], f.band)
	end
	a.pets = {}
	return a
end
function ILL.PaintScreen(a)
	local db, S, T = Z.db, ILL.SCREEN, ILL.TILE
	local label = ILL.LabelsShown()
	local function Label(text) return label and L[text] or nil end
	local group = {}
	for i = 1, 5 do group[i] = ILL.Member(i) end
	local blocks = a.blocks
	-- le groupe, en haut à gauche ; ses familiers en face de leur maître
	ILL.FillBlock(blocks.group, Label("Groupe"), S.LABEL, group, 5, false, db.groupPanel)
	blocks.group:ClearAllPoints()
	blocks.group:SetPoint("TOPLEFT", 16, -16)
	ILL.Leads(blocks.group, blocks.group.band, "visibility")
	local n = 0
	if db.pets ~= "OFF" then
		local k = db.petSize / 100
		for i, m in ipairs(group) do
			if HOME.PET_CLASSES[m.class] then
				n = n + 1
				local pet = a.pets[n] or ILL.Tile(a)
				a.pets[n] = pet
				ILL.Leads(pet, blocks.group.band, "petSize")
				local r, g, b = Z.PetColor(m.class)
				ILL.PaintTile(pet, { L["Familier"], r, g, b, 1, k })
				pet:ClearAllPoints()
				pet:SetPoint("LEFT", blocks.group.tiles[i], "RIGHT", S.PET_GAP, 0)
			end
		end
	end
	for i = n + 1, #a.pets do a.pets[i]:Hide() end
	-- les autres cadres, à droite ; un cadre décoché n'est pas dessiné
	local y = -16
	local tanks = {}
	for _, m in ipairs(group) do if m.role == "TANK" then tanks[#tanks + 1] = m end end
	blocks.tanks:SetShown(db.showTanks)
	if db.showTanks then
		local _, h = ILL.FillBlock(blocks.tanks, Label("Tanks"), S.LABEL, tanks, 5, false, db.groupPanel)
		blocks.tanks:ClearAllPoints()
		blocks.tanks:SetPoint("TOPLEFT", 160, y)
		ILL.Leads(blocks.tanks, blocks.tanks.band, "showTanks")
		y = y - h - 10
	end
	blocks.pinned:SetShown(db.showPinned)
	if db.showPinned then
		local list = {}
		for i, full in ipairs(Z:PinnedList()) do if i <= 4 then list[i] = ILL.Pinned(full) end end
		ILL.FillBlock(blocks.pinned, Label("Épinglés"), S.LABEL, list, 4, false, db.groupPanel)
		blocks.pinned:ClearAllPoints()
		blocks.pinned:SetPoint("TOPLEFT", 160, y)
		ILL.Leads(blocks.pinned, blocks.pinned.band, "showPinned")
	end
	local target, go = {}, nil
	local enemy = ILL.ENEMY
	if db.showTarget then
		target[#target + 1] = { L["Ennemi"], enemy[1], enemy[2], enemy[3] }
		go = "showTarget"
	end
	if db.showTargetTarget then target[#target + 1] = group[1]; go = go or "showTargetTarget" end
	if db.showFocus then target[#target + 1] = group[3]; go = go or "showFocus" end
	if db.showFocusTarget then -- (maquette : un ennemi ; un ennemi n'a pas d'auras sur sa case, Auras.lua)
		target[#target + 1] = { L["Squelette"], enemy[1], enemy[2], enemy[3] }
		go = go or "showFocusTarget"
	end
	blocks.target:SetShown(#target > 0)
	if #target > 0 then
		ILL.FillBlock(blocks.target, Label("Cible"), S.LABEL, target, 4, false, false)
		blocks.target:ClearAllPoints()
		blocks.target:SetPoint("TOPLEFT", 300, -16)
		ILL.Leads(blocks.target, blocks.target.band, go)
	end
	-- « En raid seulement » : en groupe, son cadre et ses familiers sont cachés (dessinés pâles, ils mènent au réglage)
	local shade = db.raidOnly and 0.25 or 1
	blocks.group:SetAlpha(shade)
	for i = 1, n do a.pets[i]:SetAlpha(shade) end
	a.combat:SetShown(db.visibility == "COMBAT")
	a:SetSize(S.W, S.H)
end
ILL.Screen = ILL.Make(function()
	local db = Z.db
	local caption = L["Votre écran en groupe"]
	if db.visibility == "COMBAT" then caption = caption .. L[", pendant un combat (hors combat : rien)"] end
	if db.raidOnly then caption = caption .. L[" ; le cadre du groupe attend un raid"]
	elseif db.showSolo then caption = caption .. L[" ; seul, votre case reste affichée"] end
	if db.showPinned and #Z:PinnedList() == 0 then caption = caption .. L[" ; aucun joueur épinglé"] end
	return { { kind = "ecran", go = "visibility", caption = caption, captionW = 250,
		build = ILL.BuildScreen, paint = ILL.PaintScreen } }
end, { "visibility", "raidOnly", "showSolo", "showTanks", "showTarget", "showTargetTarget", "showFocus", "showFocusTarget", "showPinned", "pets",
	"petSize", "showGroupLabels", "lockMode", "groupPanel", "classIntensity",
	function() return table.concat(Z:PinnedList(), ",") end })

-- Rangement : le groupe 1, le groupe 2 vide et le groupe 3 du faux raid, rangés comme les vrais cadres (Frames.lua,
-- HeaderAttributes) : par groupe (le groupe vide garde sa place ou se resserre), par rôle (tout le raid en colonnes
-- de 5, les rôles dans l'ordre choisi), ou en
-- une grille de « Cases par colonne » ; en colonnes ou en lignes ; triés dans chaque bloc comme la miniature de
-- l'Accueil (HOME.RaidBlocks : par rôle, « par classe » range par nom).
ILL.RAID = { 1, 2, 3, 4, 5, 11, 12, 13, 14, 15 } -- faux joueurs des groupes 1 et 3
function ILL.SortMembers(list)
	local db, rank, n = Z.db, {}, 0
	for class in Z.ClassOrder():gmatch("[^,]+") do n = n + 1; rank[class] = n end
	local sort = db.sortOrder
	if db.layout == "ROLE" and sort == "CLASS" then sort = "NAME" end
	table.sort(list, function(a, b)
		if sort == "CLASS" and a.class ~= b.class then return (rank[a.class] or 99) < (rank[b.class] or 99) end
		if sort == "INDEX" or a[1] == b[1] then return a.index < b.index end
		return a[1] < b[1]
	end)
	return list
end
function ILL.LayoutBlocks()
	local db, blocks = Z.db, {}
	local all = {}
	for i, index in ipairs(ILL.RAID) do all[i] = ILL.Member(index) end
	if db.layout == "GRID" then
		blocks[1] = { label = "Raid", list = ILL.SortMembers(all), per = math.max(1, math.min(db.gridSize, #all)) }
	elseif db.layout == "ROLE" then -- tout le raid en colonnes de 5 comme un groupe, rôle par rôle (Frames.lua)
		local list = {}
		for role in db.roleOrder:gmatch("[^,]+") do
			local one = {}
			for _, m in ipairs(all) do if m.role == role then one[#one + 1] = m end end
			for _, m in ipairs(ILL.SortMembers(one)) do list[#list + 1] = m end
		end
		blocks[1] = { label = "Raid", list = list, per = 5 }
	else
		for g = 1, 3 do
			local list = {}
			for _, m in ipairs(all) do if math.ceil(m.index / 5) == g then list[#list + 1] = m end end
			if #list > 0 then
				blocks[#blocks + 1] = { group = g, list = ILL.SortMembers(list) }
			elseif db.keepGroupPlace then -- sa place, gardée vide
				blocks[#blocks + 1] = { group = g, list = { { "", 0, 0, 0 } }, gap = true }
			end
		end
	end
	return blocks
end
function ILL.BuildLayout(f)
	local a = CreateFrame("Frame", nil, f)
	a.blocks = {}
	return a
end
function ILL.PaintLayout(a)
	local db, gap = Z.db, ILL.LAYOUT.GAP
	local grid, across = db.layout == "GRID", db.horizontal and true or false
	local label = ILL.LabelsShown()
	local x, y, w, h = 0, 0, 0, 0
	local list = ILL.LayoutBlocks()
	local wrap, line, fullW, fullH = Z.GroupWrap(), 0, 0, 0
	for i, data in ipairs(list) do
		local b = a.blocks[i] or ILL.Block(a)
		a.blocks[i] = b
		local text = label and (data.group and L["Groupe %d"]:format(data.group) or L[data.label]) or nil
		local bw, bh = ILL.FillBlock(b, text, ILL.LAYOUT.GOLD, data.list, data.per or 5, across, db.groupPanel)
		b:SetAlpha(data.gap and 0 or 1)
		if i == 1 then fullW, fullH = bw, bh end -- (le groupe 1, complet)
		local on = wrap and math.floor((data.group - 1) / wrap) or 0
		if on ~= line then -- retour à la ligne
			line = on
			if across then x, y = on * (fullW + gap), 0 else x, y = 0, on * (fullH + gap) end
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", x, -y)
		if across and not grid then -- en lignes : les blocs l'un sous l'autre
			y = y + bh + gap
			w, h = math.max(w, x + bw), math.max(h, y - gap)
		else
			x = x + bw + gap
			w, h = math.max(w, x - gap), math.max(h, y + bh)
		end
	end
	for i = #list + 1, #a.blocks do a.blocks[i]:Hide() end
	a:SetSize(math.max(1, w), math.max(1, h))
end
ILL.Layout = ILL.Make(function()
	local db = Z.db
	local caption = db.layout == "GRID" and L["Tout le raid d'un seul tenant, %d par colonne"]:format(db.gridSize)
		or L[db.layout == "ROLE" and "Tout le raid en colonnes de 5, rôle par rôle" or "Un bloc par groupe"]
	if db.layout == "GROUP" then
		caption = caption .. L[db.keepGroupPlace and ", le groupe 2 vide garde sa place" or ", le groupe 2 vide est resserré"]
		if db.groupWrap > 0 then caption = caption .. L[", %d groupes par rangée"]:format(db.groupWrap) end
	end
	caption = caption .. L[" ; déplacer : "] .. L[ILL.LOCK_WORDS[db.lockMode] or ILL.LOCK_WORDS.FREE]
	if not db.showGroupLabels and db.lockMode ~= "LOCKED" then
		caption = caption .. L[db.lockMode == "FREE" and " (l'étiquette reste pour déplacer)" or " (l'étiquette revient pour déplacer)"]
	end
	return { { kind = "rangement", go = "layout", caption = caption, captionW = 250,
		build = ILL.BuildLayout, paint = ILL.PaintLayout } }
end, { "layout", "keepGroupPlace", "groupWrap", "roleOrder", "gridSize", "sortOrder", "horizontal", "groupPanel", "showGroupLabels",
	"lockMode", "classIntensity" })

-- Joueurs (10h2, maquette : illOnCell, illCenter, illThreat, illMana, illHover) : de fausses cases dessinées par les
-- règles des vraies (Preview.lua, Fill). Écarts où le code a raison : la bordure rouge paraît dès que le joueur a le
-- monstre (orange et rouge, Frames.lua, PaintThreat) ; le cadran de l'invocation se montre aussi avec les temps ; la
-- boisson tourne sans chiffres (Auras.lua, ShowAura) ; le nom du joueur reste sous l'icône au centre.
ILL.Role = ILL.Make(function()
	local db, P, figs = Z.db, Z.FakePose, {}
	local tank = Z.PreviewMember(1) -- (le faux joueur 1 : le tank, chef du groupe)
	figs[1] = { index = 1, w = 130, h = 44, go = "showRole", pose = P({ class = tank, health = 72, role = "TANK", marker = true,
		defensive = true }), caption = L["Tank, chef du groupe, marqué d'une étoile, sous Mur protecteur"] }
	-- le rôle par les talents : montré sur un druide, la classe où il passe avant celui du jeu (Z.talentRoles)
	if Z.talentRoles.DRUID then
		figs[#figs + 1] = { index = 4, w = 130, h = 44, go = "talentRole", pose = P({ class = "DRUID", health = 88,
			role = db.talentRole and "HEALER" or "DAMAGER" }),
			caption = L[db.talentRole and "Druide Restauration en félin : reste soigneur" or "Druide en félin : le jeu le dit DPS"] }
	end
	figs[#figs + 1] = { index = 8, w = 130, h = 44, go = "showDpsRole", pose = P({ class = "MAGE", health = 64, role = "DAMAGER" }),
		caption = L[db.showRole and db.showDpsRole and "DPS : l'épée" or "DPS : pas d'icône, case plus lisible"] }
	return figs
end, { "showRole", "showDpsRole", "talentRole", "showClassIcon", "showMarker", "showLeader", "flagMark", "showDefensives" }) -- (flagMark : place de la couronne)

-- Icône au centre : résurrection reçue (et qui relève), invocation proposée, coche verte du relevé (Frames.lua,
-- Z.FakeCenter : les mêmes règles que les vraies cases)
ILL.REZ_LEFT = 48 -- secondes qui restent pour accepter la résurrection montrée
ILL.Center = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local on, timers = db.showCenter, db.centerTimers
	local rezzer = db.syncEnabled and db.resSync and select(3, Z.PreviewMember(7)) or nil -- (un faux soigneur)
	local res = L["Rien au centre"]
	if on then
		res = L["Résurrection reçue"]
		if timers then res = res .. L[", %d s pour l'accepter"]:format(ILL.REZ_LEFT) end
	end
	-- (le nom de qui relève remplace « Mort » même sans icône au centre, comme sur les vraies cases)
	if rezzer then res = res .. L[" ; qui la relève, chez tous ceux qui ont Lyorune"] end
	local summon = on and db.showSummonPhase
	return {
		{ index = 5, w = 120, h = 42, go = "resSync", pose = P({ class = "ROGUE", health = 0, center = "rez", centerLeft = ILL.REZ_LEFT,
			rezzer = rezzer }), caption = res },
		{ index = 9, w = 120, h = 42, go = "showSummonPhase", pose = P({ class = "HUNTER", health = 90, center = "summon",
			centerLeft = 95 }), caption = L[summon and "Invocation proposée" or "Invocation non montrée"] },
		{ index = 10, w = 120, h = 42, go = "centerTimers", pose = P({ class = "WARLOCK", health = 20, center = "check" }),
			caption = L[on and timers and "Relevé : coche verte 3 secondes" or "Pas de coche"] },
	}
end, { "showCenter", "showSummonPhase", "centerTimers", "resSync", "syncEnabled", "farHint", "losHint" })

-- Menace : les trois niveaux du jeu (1 : va prendre le monstre, 2 : l'a mais va le perdre, 3 : l'a solidement)
ILL.THREAT = { "Va prendre le monstre", "L'a, mais va le perdre", "L'a solidement" }
ILL.Threat = ILL.Make(function()
	local P = Z.FakePose
	if Z.db.threatShow == "OFF" then
		return { { index = 8, w = 110, h = 40, go = "threatShow", pose = P({ class = "MAGE", health = 70 }),
			caption = L["Menace non montrée"] } }
	end
	local figs = {}
	for level, caption in ipairs(ILL.THREAT) do
		figs[level] = { index = 8, w = 110, h = 40, go = (level == 1 and Z.db.threatShow ~= "BORDER") and "threatGlow" or "threatShow",
			pose = P({ class = "MAGE", health = 70, threat = level }), caption = L[caption] }
	end
	return figs
end, { "threatShow", "threatGlow" })

-- Ma cible sur les cases (Frames.lua, maquette secMine, 1.71.0) : une colonne de cinq joueurs (Ishka, ma cible ;
-- Liss, ma focalisation si elle est cochée), ma cible avec une magie à dissiper, ma cible qui a la menace. Coupé : le
-- contour reste montré (pose.mark), sous le voile de la partie coupée, avec la ligne « Coupé. En pâle... ».
ILL.TARGET = { W = 104, H = 26, GAP = 3, COLUMN = { { "WARRIOR", "Torvald", 58 }, { "MAGE", "Ishka", 71, "target" },
	{ "DEATHKNIGHT", "Kesh", 90 }, { "HUNTER", "Liss", 64, "focus" }, { "ROGUE", "Oryn", 100 } } }
function ILL.TargetColumn(f)
	local art = CreateFrame("Frame", nil, f)
	art.cells = {}
	for i = 1, #ILL.TARGET.COLUMN do art.cells[i] = Z.FakeCell(art) end
	return art
end
function ILL.PaintTargetColumn(art)
	local M, db = ILL.TARGET, Z.db
	local cellW, cellH = Z.CellSize()
	local side = Z.SideRoom(cellW, cellH) -- (icônes hors de la case comprises, comme les autres figures)
	local scale = math.min(M.W / (cellW + side), M.H / cellH)
	for i, who in ipairs(M.COLUMN) do
		local cell = art.cells[i]
		cell:SetScale(scale)
		Z.DrawFakeCell(cell, 3, false, cellW, cellH, nil, Z.FakePose({ class = who[1], name = who[2], health = who[3],
			leader = false, role = false, mark = true, target = who[4] == "target", focus = db.focusMark and who[4] == "focus" }))
		cell:ClearAllPoints()
		-- (décalages dans l'échelle de la case : l'écart entre les cases reste de 3 pixels dans la bande)
		cell:SetPoint("TOPLEFT", art, "TOPLEFT", side / 2, -(i - 1) * (cellH + M.GAP / scale))
	end
	art:SetSize((cellW + side) * scale, #M.COLUMN * cellH * scale + (#M.COLUMN - 1) * M.GAP)
end
ILL.TARGET_THREAT = { BORDER = "La menace rouge garde sa place, entre la case et le contour", OFF = "Le contour seul, autour de la case",
	BAR = "La menace reste visible : le contour est autour de la case" }
ILL.Target = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local column = L["Ishka, votre cible : le contour se voit d'un coup d'œil"]
	if db.focusMark then column = column .. L[" ; Liss, votre focalisation, à sa couleur"] end
	local threat = (db.threatShow == "BORDER" or db.threatShow == "BOTH") and "BORDER" or db.threatShow == "OFF" and "OFF" or "BAR"
	return {
		{ kind = "targetColumn", build = ILL.TargetColumn, paint = ILL.PaintTargetColumn, go = "targetMark", caption = column },
		{ index = 3, w = 130, h = 44, go = "targetSize", pose = P({ class = "MAGE", name = "Ishka", health = 66, text = "-9 800",
			dispelKind = "Magic", mark = true, target = true, focus = false, leader = false, role = false }),
			caption = L[db.showDispel and "Une magie à dissiper : sa couleur dedans, votre contour autour" or "Votre cible : le contour autour de la case"] },
		{ index = 3, w = 130, h = 44, go = "targetColor", pose = P({ class = "WARRIOR", name = "Torvald", health = 44, text = "-18 300",
			threat = 3, mark = true, target = true, focus = false, leader = false, role = false }), caption = L[ILL.TARGET_THREAT[threat]] },
	}, 14 -- (écart des bandes de Joueurs à trois vignettes, décision de l'auteur du 18/12 : la bande tient sans réduction)
end, { "targetMark", "targetSize", "targetColor", "focusMark", "focusColor", "showDispel", "threatShow", "threatGlow" })
ILL.TARGET_OFF = { "Contour coupé", "Les vignettes montrent le contour que vous verrez une fois « Ma cible sur les cases » coché." }
function ILL.TargetOffText()
	if Z.db.targetMark then return nil end
	return L["Coupé. En pâle : ce que vous verrez une fois « %s » coché."]:format(L["Ma cible sur les cases"])
end
ILL.TargetOff = ReadNote(ILL.TargetOffText, ILL.TARGET_OFF[1], ILL.TARGET_OFF[2])

-- Qui a posé le défensif (maquette du ciblage : addJoueurs, 1.75.0). Distinguer : le sien en bleu (Torvald), reçu d'un
-- autre en or (Ishka), le vôtre en vert et plus grand (Kesh) ; Tous pareils : le même liseré bleu
ILL.DefStyle = ILL.Make(function()
	local function Fig(class, name, kind, caption)
		return { index = 3, w = 130, h = 44, go = "defStyle", caption = L[caption],
			pose = Z.FakePose({ class = class, name = name, health = 64, defensive = true, defKind = kind, leader = false, role = false }) }
	end
	if Z.db.defStyle ~= "SPLIT" then
		return { Fig("WARRIOR", "Torvald", "SELF", "Le même liseré bleu, quel que soit le lanceur") }, 14
	end
	return {
		Fig("WARRIOR", "Torvald", "SELF", "Le sien : bleu"),
		Fig("MAGE", "Ishka", "OTHER", "Reçu d'un autre : or"),
		Fig("DEATHKNIGHT", "Kesh", "MINE", "Posé par vous : vert, plus grand, devant"),
	}, 14 -- (écart des bandes de Joueurs à trois vignettes)
end, { "showDefensives", "defStyle" })

-- Joueur frappé par ma cible (Aim.lua, maquette secTarget) : l'ennemi suivi, le tank qu'il frappe (le viseur), l'autre
-- tank. Barres de nom masquées : rien. Réglage coupé (décision de l'auteur, 17/12/2026, maquette) : l'effet reste montré,
-- avec sa vraie légende, pour voir à quoi il sert avant de le cocher, sous le voile de la partie coupée (dep).
-- L'état des barres de nom fait partie de sa signature : la touche V la redessine (CVAR_UPDATE, plus bas).
ILL.HIT_WHO = { AUTO = "focalisation", focus = "votre focalisation", target = "votre cible" }
ILL.Hit = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local see = not db.hitMark or Z.EnemyPlatesShown()
	return {
		{ index = 7, w = 130, h = 44, go = "hitFollow", pose = P({ health = 88, enemy = true, name = L["Gardien"],
			text = L[ILL.HIT_WHO[db.hitFollow] or "votre cible"] }),
			caption = L[db.hitFollow == "AUTO" and "L'ennemi en focalisation : vous ciblez une alliée, le viseur le suit quand même" or "L'ennemi"] },
		{ index = 1, w = 130, h = 44, go = "hitMark", pose = P({ class = "WARRIOR", name = "Torvald", health = 46, text = "-17 100",
			aim = see, leader = false, role = false }), caption = L[see and "Il frappe Torvald : le viseur est sur sa case" or "Rien ne s'allume"] },
		{ index = 6, w = 130, h = 44, go = "hitColor", pose = P({ class = "SHAMAN", name = "Garok", health = 92, text = "", leader = false, role = false }),
			caption = L["L'autre tank : rien. À l'échange, le viseur change de case"] },
	}, 14 -- (écart du chapitre Joueurs dans la maquette)
end, { "hitMark", "hitFollow", "hitColor", function() return tostring(Z.EnemyPlatesShown()) end })
-- Réglage coupé : une ligne sous ses vignettes dit que l'effet montré n'est pas encore allumé
ILL.HIT_OFF = { "Viseur coupé", "Les vignettes montrent le viseur que vous verrez une fois « Joueur frappé par ma cible » coché." }
function ILL.HitOffText()
	if Z.db.hitMark then return nil end
	return L["Coupé. En pâle : ce que vous verrez une fois « %s » coché."]:format(L["Joueur frappé par ma cible"])
end
ILL.HitOff = ReadNote(ILL.HitOffText, ILL.HIT_OFF[1], ILL.HIT_OFF[2])
-- Barres de nom des ennemis masquées (réglage du jeu, lu, jamais changé) : le viseur reste éteint
ILL.PLATES = { "Barres de nom ennemies", "Le jeu ne dit qui chaque ennemi frappe que par ses barres de nom : touche V pour les afficher." }
function ILL.PlatesText()
	if Z.EnemyPlatesShown() then return nil end -- (viseur coupé aussi, comme la maquette : on le sait avant de cocher)
	return "|cffffb347" .. L["Barres de nom ennemies masquées : le viseur reste éteint (touche V pour les afficher)."] .. "|r"
end
ILL.PlatesNote = ReadNote(ILL.PlatesText, ILL.PLATES[1], ILL.PLATES[2])

-- Sort incanté sur moi (Targeted.lua, maquette secCast) : ma cible incante, ma case. Sans « Sort important », un sort
-- ordinaire (Boule de feu), sinon un sort que le jeu juge important (Peur) : la maquette le choisit à la main, en jeu
-- c'est le jeu qui le dit. Rien de coupé n'est montré : chaque interrupteur ajoute ce qu'il fait.
-- Une case de bande sans couronne, icône de rôle ni contour de cible ou de focalisation (sort incanté, drapeau)
ILL.BARE = { leader = false, role = false, target = false, focus = false }
function ILL.BarePose(fields)
	for key, value in pairs(ILL.BARE) do fields[key] = value end
	return Z.FakePose(fields)
end
ILL.CastOnMe = ILL.Make(function()
	local db, Pose = Z.db, ILL.BarePose
	local cc = db.castCC and true or nil
	local spell = L[cc and "Peur" or "Boule de feu"]
	local mine = L[db.castOnMe and "Votre case : le repère du jeu, le temps de l'incantation" or "Rien ne vous prévient"]
	if cc then mine = mine .. ". " .. L["Le jeu le juge important et il vous vise : la même teinte sur sa case et la vôtre"] end
	return {
		{ index = 7, w = 130, h = 44, go = "castTarget", pose = Pose({ health = 81, enemy = true, name = L["Invocateur"], text = "",
			caster = true, castCC = cc, castWho = "Bella", castWhoClass = "DRUID" }),
			caption = (db.castTarget and L["Votre cible incante %s, et vous lisez sur qui, à la couleur de sa classe"]
				or L["Votre cible incante %s"]):format(spell) },
		{ index = 2, w = 130, h = 44, go = "castOnMe", pose = Pose({ class = "DRUID", name = "Bella", health = 74, text = L["vous"],
			castOnMe = (db.castOnMe or cc) and true or nil, castCC = cc }), caption = mine },
	}, 14 -- (écart du chapitre Joueurs dans la maquette)
end, { "castOnMe", "castTarget", "castCC", "castCCColor" })
-- Allié sous Contrôle mental (Charm.lua, maquette secCharm) : sa case, et l'infobulle qui dit ce qui partira sur lui
function ILL.Charmed(go, caption, shown)
	return { index = 3, w = 130, h = 44, go = go, caption = L[caption],
		pose = ILL.BarePose({ class = "DEATHKNIGHT", name = shown and "" or "Kesh", health = 78, text = "", charmed = shown }) }
end
function ILL.CharmTip(f)
	local tip = CreateFrame("Frame", nil, f)
	tip:SetSize(210, 58)
	UI.Tex(tip, "BACKGROUND", 0.039, 0.043, 0.051, 0.95):SetAllPoints()
	UI.Border(tip, 1):SetColor(0.35, 0.35, 0.4, 1)
	tip.lines = {}
	for i = 1, 3 do
		local line = UI.Text(tip, i == 1 and 12 or 11)
		line:SetPoint("TOPLEFT", 8, i == 1 and -6 or i == 2 and -22 or -40)
		line:SetPoint("RIGHT", -8, 0)
		line:SetJustifyH("LEFT")
		line:SetWordWrap(false)
		tip.lines[i] = line
	end
	return tip
end
function ILL.PaintCharmTip(tip)
	local rgb, first = Z.CHARM_TEXT, Z:CharmSummary()[1]
	tip.lines[1]:SetText("Kesh")
	tip.lines[2]:SetText(L["Sous Contrôle mental"])
	tip.lines[2]:SetTextColor(rgb[1], rgb[2], rgb[3])
	tip.lines[3]:SetText(first and first[1] .. "  " .. first[2] or L["Vos raccourcis ne lancent rien sur lui"])
end
ILL.Charm = ILL.FollowClicks(ILL.Make(function()
	local on = Z.db.charmShow
	return {
		ILL.Charmed("charmShow", on and "Kesh vous attaque : case violette, rayée, avec un masque" or "Rien ne change sur sa case", on),
		{ kind = "charmTip", captionW = 220, go = "charmMode", build = ILL.CharmTip, paint = ILL.PaintCharmTip,
			caption = L["L'infobulle dit ce qui partira (hors combat)"] },
	}, 14
end, { "charmShow", "charmMode", "enemyGuard" }))
ILL.CHARM_MODE = { NONE = "Kesh est contrôlé : aucun sort ne part", ENEMY = "Vos sorts d'ennemi partent aussi sur Kesh",
	OWN = "Seuls les sorts choisis ici partent sur Kesh" }
ILL.CharmMode = ILL.Make(function()
	return { ILL.Charmed("charmMode", ILL.CHARM_MODE[Z.db.charmMode] or ILL.CHARM_MODE.ENEMY, true) }
end, { "charmMode" })
ILL.CharmAlert = ILL.Make(function()
	return { { kind = "interrupt", captionW = 340, go = "charmAlert", caption = L["Un instant au-dessus de vos cases, pour vous seul, une fois par contrôle"],
		build = function(f) return Z.InterruptNote(f) end, paint = function(note) Z.CharmText(note, "Kesh") end } }
end, { "charmAlert" }, nil, true)

-- Qui a coupé mon sort : le message, avec le nom, puis sans (le jeu ne le connaît pas)
ILL.INTERRUPT_BY = "Wdasjg Bearmantle"
function ILL.InterruptFig(name, caption, br)
	return { kind = "interrupt", br = br, captionW = 340, caption = L[caption], go = "interruptMe",
		build = function(f) return Z.InterruptNote(f) end,
		paint = function(note) Z.InterruptText(note, Z.SpellName(8936) or L["Rétablissement"], name) end }
end
ILL.Interrupt = ILL.Make(function()
	return {
		ILL.InterruptFig(ILL.INTERRUPT_BY, "Un instant au-dessus de vos cases, puis il s'efface"),
		ILL.InterruptFig(nil, "Quand le jeu ne donne pas son nom : le message sans nom", true),
	}
end, { "interruptMe" }, nil, true)

-- Porteur du drapeau (Flag.lua, maquette htmlBG) : un joueur de mon camp avec le drapeau de l'autre camp, un porteur du
-- drapeau neutre, un porteur ennemi pris pour cible. Le fanion prend la place de la couronne. Coupé (décision de
-- l'auteur, 17/12/2026) : l'effet reste montré, avec sa vraie légende, sous le voile de la partie coupée.
ILL.FLAG_CAPTION = { Alliance = "Liss porte le drapeau de l'Alliance : le fanion prend la place de la couronne",
	Horde = "Liss porte le drapeau de la Horde : le fanion prend la place de la couronne" }
ILL.Flag = ILL.Make(function()
	local Pose, ours = ILL.BarePose, Z.EnemyFlag()
	local theirs = ours == "Alliance" and "Horde" or ours == "Horde" and "Alliance" or "Neutral"
	return {
		{ index = 2, w = 130, h = 44, go = "flagMark", pose = Pose({ class = "HUNTER", name = "Liss", health = 63, text = "", flag = ours }),
			caption = L[ILL.FLAG_CAPTION[ours] or ILL.FLAG_CAPTION.Alliance] },
		{ index = 4, w = 130, h = 44, go = "flagMark", pose = Pose({ class = "PALADIN", name = "Brann", health = 81, text = "", flag = "Neutral" }),
			caption = L["Drapeau neutre : le fanion neutre"] },
		{ index = 7, w = 130, h = 44, go = "flagMark", pose = Pose({ health = 70, enemy = true, name = "Wdasjg", text = L["votre cible"], flag = theirs }),
			caption = L["Un porteur ennemi pris pour cible ou en focalisation : le même fanion"] },
	}, 14 -- (écart de la maquette : trois vignettes de 150 px tiennent dans la bande)
end, { "flagMark" })
ILL.FLAG_OFF = { "Porteur du drapeau coupé", "Les vignettes montrent le fanion que vous verrez une fois « Porteur du drapeau » coché." }
function ILL.FlagOffText()
	if Z.db.flagMark then return nil end
	return L["Coupé. En pâle : ce que vous verrez une fois « %s » coché."]:format(L["Porteur du drapeau"])
end
ILL.FlagOff = ReadNote(ILL.FlagOffText, ILL.FLAG_OFF[1], ILL.FLAG_OFF[2])
-- Un profil par taille : ce qu'il fait, coché ou non ; profils automatiques coupés : en orange (maquette)
ILL.BATTLE_SIZES = { "Taille d'un champ de bataille", "Le jeu dit la taille prévue dès l'entrée : rien à régler pour un nouveau champ de bataille." }
function ILL.BattleSizesText()
	return L[Z.db.bgSizes and "10, 15 ou 40 joueurs par camp : chaque taille prend son profil dès l'entrée."
		or "Coupé : un seul profil pour tous les champs de bataille."]
end
ILL.BattleSizesNote = ReadNote(ILL.BattleSizesText, ILL.BATTLE_SIZES[1], ILL.BATTLE_SIZES[2])
ILL.BATTLE_AUTO = { "Profils automatiques coupés", "Ces lignes ne servent que si « Changer de profil tout seul » est coché, dans Profils et partage." }
function ILL.BattleAutoText()
	if Z.db.autoProfile then return nil end
	return "|cffffb347" .. L["Les profils automatiques sont coupés : ces lignes servent quand ils sont allumés, dans Profils et partage."] .. "|r"
end
ILL.BattleAutoNote = ReadNote(ILL.BattleAutoText, ILL.BATTLE_AUTO[1], ILL.BATTLE_AUTO[2])
-- Profils automatiques, un profil par taille coché : la ligne « Champ de bataille » est partie dans son chapitre
ILL.BATTLE_MOVED = { "Champ de bataille, par taille", "Un profil par taille de champ de bataille est coché : ses trois lignes se règlent dans le chapitre Champ de bataille." }
function ILL.BattleMovedText()
	if not Z.db.bgSizes then return nil end
	return L["« Champ de bataille » a trois lignes, une par taille : elles se règlent dans Champ de bataille."]
end
ILL.BattleMovedNote = ReadNote(ILL.BattleMovedText, ILL.BATTLE_MOVED[1], ILL.BATTLE_MOVED[2])
-- Profil dès l'entrée en instance (1.72.0, maquette « Entrée dans un raid de 40 », .relt) : les joueurs qui arrivent,
-- puis le profil que l'on a à chaque moment. Coupé : un profil par palier, liseré orange à chaque changement ; coché :
-- le profil de 40 dès le premier joueur, liseré vert. Noms d'exemple fixes (décision de l'auteur, 19/12/2026).
ILL.ZONE = { LABEL_W = 105, COL_W = 62, GAP_X = 5, GAP_Y = 4, CELL_H = 19, SIZE = 10.5, ARRIVED = { 4, 9, 18, 31, 40 },
	MUTE = { 0.667, 0.690, 0.722 }, FILL = { 0.141, 0.149, 0.173 }, EDGE = { 0.227, 0.235, 0.259 }, NAME = { 0.902, 0.902, 0.902 },
	ON = { 0.247, 0.725, 0.314 }, CHANGE = { 0.878, 0.627, 0.188 },
	OFF = { { "Groupe" }, { "Raid 10", true }, { "Raid 20", true }, { "Raid 40", true }, { "Raid 40" } } }
function ILL.BuildZone(f)
	local Z_ = ILL.ZONE
	local art = CreateFrame("Frame", nil, f)
	local function Head(text, y)
		local t = UI.Text(art, Z_.SIZE)
		t:SetTextColor(Z_.MUTE[1], Z_.MUTE[2], Z_.MUTE[3])
		t:SetJustifyH("LEFT")
		t:SetWidth(Z_.LABEL_W)
		t:SetWordWrap(false)
		t:SetPoint("LEFT", art, "TOPLEFT", 0, y)
		return t
	end
	local top = -7 -- (milieu de la ligne des joueurs arrivés)
	local cellY = top - 7 - Z_.GAP_Y
	art.arrived = Head(L["Joueurs arrivés"], top)
	art.profile = Head("", cellY - Z_.CELL_H / 2)
	art.cells = {}
	for i, count in ipairs(Z_.ARRIVED) do
		local x = Z_.LABEL_W + Z_.GAP_X + (i - 1) * (Z_.COL_W + Z_.GAP_X)
		local n = UI.Text(art, Z_.SIZE)
		n:SetTextColor(Z_.MUTE[1], Z_.MUTE[2], Z_.MUTE[3])
		n:SetPoint("CENTER", art, "TOPLEFT", x + Z_.COL_W / 2, top)
		n:SetText(count)
		local c = CreateFrame("Frame", nil, art)
		c:SetSize(Z_.COL_W, Z_.CELL_H)
		c:SetPoint("TOPLEFT", x, cellY)
		c.bg = UI.Tex(c, "BACKGROUND", Z_.FILL[1], Z_.FILL[2], Z_.FILL[3], 1)
		c.bg:SetAllPoints()
		c.edge = UI.Border(c, 1)
		c.name = UI.Text(c, Z_.SIZE)
		c.name:SetTextColor(Z_.NAME[1], Z_.NAME[2], Z_.NAME[3])
		c.name:SetPoint("CENTER")
		c.name:SetWidth(Z_.COL_W - 4)
		c.name:SetWordWrap(false)
		art.cells[i] = c
	end
	art:SetSize(Z_.LABEL_W + #Z_.ARRIVED * (Z_.COL_W + Z_.GAP_X), -(cellY - Z_.CELL_H))
	return art
end
function ILL.PaintZone(art)
	local Z_, on = ILL.ZONE, Z.db.zoneProfile
	art.profile:SetText(L[on and "Votre profil" or "Coupé"])
	for i, c in ipairs(art.cells) do
		local step = on and { "Raid 40" } or Z_.OFF[i]
		local edge = on and Z_.ON or step[2] and Z_.CHANGE or Z_.EDGE
		c.name:SetText(L[step[1]])
		c.edge:SetColor(edge[1], edge[2], edge[3], 1)
	end
end
ILL.ZoneBand = ILL.Make(function()
	return { { kind = "entree", go = "zoneProfile", build = ILL.BuildZone, paint = ILL.PaintZone, captionW = 440, caption = "" } }
end, { "zoneProfile" }, nil, true)
-- Titre de la vignette (maquette .lab : 11,5 px, gris clair)
ILL.ZONE_TITLE = { "Entrée dans un raid de 40", "Profil dès l'entrée en instance : ce que vous voyez pendant que le raid se remplit." }
function ILL.ZoneTitle(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 18)
	box.text = UI.Label(box, 11.5, nil, "dim")
	box.text:SetPoint("BOTTOMLEFT", 0, 3)
	box.text:SetText(L[ILL.ZONE_TITLE[1]])
	Register(page, L[ILL.ZONE_TITLE[1]], box, L[ILL.ZONE_TITLE[2]])
	return box
end
ILL.ZONE_NOTE = { "Profil dès l'entrée", "En raid et en champ de bataille, la taille prévue par l'instance choisit le profil dès l'entrée." }
function ILL.ZoneText()
	return L[Z.db.zoneProfile and "Le bon profil dès l'entrée : les cases ne changent plus de taille pendant que le raid se remplit."
		or "Trois changements d'apparence pendant que le raid se remplit."]
end
ILL.ZoneNote = ReadNote(ILL.ZoneText, ILL.ZONE_NOTE[1], ILL.ZONE_NOTE[2])
-- Touche V (ou réglage du jeu changé) pendant que la fenêtre est ouverte : la ligne orange et les vignettes du viseur
-- suivent tout de suite. Le premier argument de CVAR_UPDATE est le nom du réglage, comparé en minuscules.
ILL.cvarWatch = CreateFrame("Frame")
ILL.cvarWatch:RegisterEvent("CVAR_UPDATE")
ILL.cvarWatch:SetScript("OnEvent", function(_, _, name)
	if type(name) ~= "string" or name:lower() ~= "nameplateshowenemies" then return end
	-- (la ligne orange par le grisage, la vignette du viseur par sa signature : rien d'autre n'est redessiné)
	if window and window:IsShown() and AfterChange then Z:Try("barres de nom des ennemis", AfterChange) end
end)

-- Mana des soigneurs : un soigneur à 18 % de mana (la boisson sous le seuil), un autre qui boit
ILL.LOW_MANA = 18
ILL.Mana = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local at = tonumber(db.lowManaHealers) or 0
	local low = L["Mana basse non montrée"]
	if at > 0 then
		low = ILL.LOW_MANA <= at and L["Soigneur à %d %% de mana : la boisson à la place du rôle"]:format(ILL.LOW_MANA)
			or L["%d %% : au-dessus du seuil de %d %%, rien"]:format(ILL.LOW_MANA, at)
	end
	return {
		{ index = 7, w = 130, h = 44, go = "lowManaHealers", pose = P({ class = Z.PreviewMember(7), health = 90, role = "HEALER",
			mana = ILL.LOW_MANA }), caption = low },
		{ index = 12, w = 130, h = 44, go = "drinkHealers", pose = P({ class = Z.PreviewMember(12), health = 95, role = "HEALER",
			mana = 6, drink = true, drinkLeft = 14 }),
			caption = L[db.drinkHealers and "Il boit : sa boisson et le temps qui reste" or "Boisson non montrée"] },
	}
end, { "lowManaHealers", "drinkHealers", "manaBars", "manaPercent" })

-- Au survol : l'infobulle du jeu (votre personnage) et vos raccourcis, comme les vraies cases hors combat (Frames.lua,
-- OnEnter) ; la case qui reçoit le signal du jeu (la flèche du jeu et un contour doré : l'image du signal n'est pas
-- vérifiée, elle n'est pas dessinée)
ILL.HOVER = { LINES = 4, W = 180 }
function ILL.BuildTip(f)
	local art = ILL.TipFrame(f)
	art.lines = {}
	return art
end
function ILL.TipLine(art, i, left, right, r, g, b)
	local line = art.lines[i]
	if not line then
		line = { left = UI.Text(art, 10.5), right = UI.Text(art, 10.5) }
		line.left:SetPoint("TOPLEFT", 7, -5 - (i - 1) * 14)
		line.right:SetPoint("TOPRIGHT", -7, -5 - (i - 1) * 14)
		art.lines[i] = line
	end
	line.left:SetText(left)
	line.left:SetTextColor(r, g, b)
	line.right:SetText(right or "")
	line.right:SetTextColor(1, 1, 1)
	line.left:Show()
	line.right:Show()
	return math.ceil(line.left:GetStringWidth() + (right and line.right:GetStringWidth() + 14 or 0))
end
function ILL.PaintTip(art)
	local db, n, wide = Z.db, 0, 0
	local function Add(...) n = n + 1; wide = math.max(wide, ILL.TipLine(art, n, ...)) end
	local name = UnitName("player") or L["Joueur"]
	if db.showTooltip then
		local cr, cg, cb = Z.ClassColor(Z.class)
		Add(name, nil, cr, cg, cb)
		Add(L["Niveau %d %s %s"]:format(UnitLevel("player") or 0, UnitRace("player") or "", UnitClass("player") or ""), nil, 1, 1, 1)
	else
		Add(name, nil, 1, 1, 1)
	end
	local clicks = ILL.hoverClicks or {}
	if #clicks > 0 then
		Add(" ", nil, 1, 1, 1)
		Add(L["Mes clics"], nil, UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3])
		for i, line in ipairs(clicks) do
			if i > ILL.HOVER.LINES then Add(L["... et %d autre(s) : chapitre Sorts et raccourcis."]:format(#clicks - ILL.HOVER.LINES), nil, 0.6, 0.6, 0.65) break end
			Add(line[1], line[2], 0.75, 0.78, 0.85)
		end
	end
	for i = n + 1, #art.lines do art.lines[i].left:Hide() art.lines[i].right:Hide() end
	art:SetSize(math.max(ILL.HOVER.W, wide + 14), n * 14 + 10)
end
function ILL.BuildPing(f)
	local art = CreateFrame("Frame", nil, f)
	art.cell = Z.FakeCell(art)
	art.cell:SetPoint("BOTTOMLEFT")
	art.edge = UI.Border(art.cell, 2)
	art.edge:SetColor(ILL.GOLD[1], ILL.GOLD[2], ILL.GOLD[3], 1)
	art.pointer = art:CreateTexture(nil, "OVERLAY", nil, 7)
	art.pointer:SetTexture(ILL.CURSOR)
	art.pointer:SetSize(16, 16)
	art.pointer:SetPoint("TOPLEFT", art.cell, "CENTER", 0, 0)
	return art
end
function ILL.PaintPing(art)
	local cellW, cellH = Z.CellSize()
	local side = Z.SideRoom(cellW, cellH) -- (icônes hors de la case comprises)
	local scale = math.min(130 / (cellW + side), 44 / cellH)
	art.cell:SetScale(scale)
	Z.DrawFakeCell(art.cell, 3, false, cellW, cellH, nil, Z.FakePose({ class = Z.class, health = 80,
		name = UnitName("player"), role = "HEALER" }))
	art.edge:SetShown(Z.db.pingCells)
	art.pointer:SetShown(Z.db.pingCells)
	art:SetSize((cellW + side) * scale, cellH * scale)
end
ILL.Hover = ILL.FollowClicks(ILL.Make(function()
	local db = Z.db
	-- (ni infobulle ni raccourcis : le jeu n'en ouvre aucune, la case seule le dit)
	local tip = { kind = "tip", go = "clickTooltip", build = ILL.BuildTip, paint = ILL.PaintTip,
		caption = L[db.showTooltip and "Hors combat : l'infobulle du jeu" or "Seulement le nom"] }
	ILL.hoverClicks = db.clickTooltip and Z:ClickSummary() or {} -- (lus une fois : PaintTip les reprend)
	if not (db.showTooltip or #ILL.hoverClicks > 0) then
		tip = { index = 3, w = 130, h = 44, go = "showTooltip", pose = Z.FakePose({ class = Z.class, health = 80,
			name = UnitName("player") }), caption = L["Aucune infobulle au survol"] }
	end
	return {
		tip,
		{ kind = "ping", go = "pingCells", caption = L[db.pingCells and "Touche de signal sur la case : le joueur marqué pour tout le groupe"
			or "Signal du jeu sur les cases coupé"], build = ILL.BuildPing, paint = ILL.PaintPing },
	}, 18
end, { "showTooltip", "clickTooltip", "pingCells" }))

-- Apparence (10i, maquette : illSize, illColors, illAlpha, illText, illMana et les vignettes « .apk ») : de fausses
-- cases dessinées par les règles des vraies (Preview.lua, Fill), à leur vraie taille dans les bandes de taille et de
-- texte. Une vignette montre la case du choix dessinée comme si ce choix était fait (ILL.With), réduite. Joueurs
-- d'exemple : un guerrier, un druide, un mage, un paladin, un voleur (couleurs et ressources lues du jeu et de Data.lua).
ILL.APP = {
	-- paysage derrière les cases de la transparence (maquette .apwrld : #3a4a2a, #433526, puis #5a5236, #2e3d4a)
	WORLD = { { 0.227, 0.290, 0.165 }, { 0.263, 0.208, 0.149 }, { 0.353, 0.322, 0.212 }, { 0.180, 0.239, 0.290 } },
	PICK_H = 34, PAD = 8, TEXTURE_PICKS = 8, WORLD_PAD = 9, GAP = 2,
	-- réglages qui changent l'allure d'une case : chaque bande et chaque vignette d'Apparence les suit
	LOOK = { "shape", "corners", "theme", "texture", "highContrast", "color", "classIntensity", "brightness", "showName",
		"text", "fontSize", "manaBars", "powerHeight", "manaColor", "manaPercent", "manaCost", "scale", "spacing", "autoShrink",
		"iconsOutside", "screenPx", "frameAlpha", "rangeAlpha", "smooth" },
	-- (index des faux joueurs : des places de dégâts, ILL.PLACES ; un soigneur reçoit son rôle posé)
	PLAYERS = { WARRIOR = { 3, 63 }, DRUID = { 4, 100 }, MAGE = { 5, 48 }, PALADIN = { 8, 82 }, ROGUE = { 9, 31 } },
	COLORS = { "WARRIOR", "DRUID", "MAGE", "PALADIN", "ROGUE" },
	-- nom d'une ressource qui n'est pas la mana (Z.classPower), en minuscules comme dans la maquette
	POWER_NAMES = { RAGE = "rage", ENERGY = "énergie", FOCUS = "focalisation", RUNIC_POWER = "puissance runique" },
}

-- Copie de ces clés pour une bande (ILL.Make y ajoute ILL.COMMON) ; leur état en un texte (vignettes, AfterChange)
function ILL.LookKeys() return { unpack(ILL.APP.LOOK) } end
function ILL.LookState()
	local parts = {}
	for i, key in ipairs(ILL.APP.LOOK) do parts[i] = tostring(Z.db[key]) end
	return table.concat(parts, "|")
end
-- Tous les réglages simples en un texte (art.state des vignettes à fausses cases, UI.Picks) : un réglage changé, où
-- que ce soit, les fait redessiner ; sinon elles gardent leur dessin
function ILL.DbState()
	local parts = {}
	for key, value in pairs(Z.db) do
		if type(value) ~= "table" then parts[#parts + 1] = key .. "=" .. tostring(value) end
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

-- fn() comme si les réglages values étaient choisis (une vignette dessine son choix) ; rendus aussitôt, même en cas
-- d'échec (comme Z.WithShape, Themes.lua)
function ILL.With(values, fn)
	if not values then return fn() end
	local db, saved = Z.db, {}
	for key, value in pairs(values) do
		saved[#saved + 1] = { key, db[key] }
		db[key] = value
	end
	local ok, err = pcall(fn)
	for _, pair in ipairs(saved) do db[pair[1]] = pair[2] end
	if not ok then error(err, 0) end
end

-- Nom d'une classe dans la langue du jeu
function ILL.ClassName(class)
	return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
end

-- Fausses cases côte à côte dans un dessin (figure de bande, vignette), centrées en hauteur : specs = { { class,
-- health, w, h (taille à l'écran), k (réduction : la case est dessinée à w / k et réduite, textes compris), with
-- (réglages du choix montré), members (dessinée comme dans un groupe de tant de joueurs : Z.WithMembers), pose (l'état entier de la case, à la place de class, health, range, role et mana), index (le faux joueur : 1, le chef), alpha (opacité en plus de la sienne), range (1 : hors de portée), role, mana }, ... }.
-- Renvoie la largeur et la hauteur prises, marges comprises.
function ILL.PaintCells(art, specs, gap, pad)
	art.cells = art.cells or {}
	local x, tall = pad or 0, 0
	for i, s in ipairs(specs) do
		local cell = art.cells[i] or Z.FakeCell(art)
		art.cells[i] = cell
		local k, who = s.k or 1, ILL.APP.PLAYERS[s.class] or { 3, 100 }
		local side = 0 -- icônes hors de la case (Z.SideRoom) : la case suivante s'écarte d'autant
		local function Draw()
			Z.DrawFakeCell(cell, s.index or who[1], false, s.w / k, s.h / k, nil, Z.FakePose(s.pose or { class = s.class, health = s.health or who[2],
				range = s.range, role = s.role, mana = s.mana }))
			side = Z.SideRoom(s.w / k, s.h / k) * k
		end
		ILL.With(s.with, function() if s.members then Z.WithMembers(s.members, Draw) else Draw() end end)
		cell:SetScale(k)
		if s.alpha then cell:SetAlpha(cell:GetAlpha() * s.alpha) end
		cell:ClearAllPoints()
		cell:SetPoint("LEFT", art, "LEFT", x / k, 0) -- (décalage compté à l'échelle de la case)
		cell:Show()
		x, tall = x + s.w + side + (gap or ILL.APP.GAP), math.max(tall, s.h)
	end
	for i = #specs + 1, #art.cells do art.cells[i]:Hide() end
	return x - (gap or ILL.APP.GAP) + (pad or 0), tall + 2 * (pad or 0)
end

-- Paysage derrière des cases (transparence) : deux dégradés croisés, faits une fois
function ILL.World(art)
	if art.world then return end
	local W = ILL.APP.WORLD
	art.world = UI.Tex(art, "BACKGROUND")
	art.world:SetDrawLayer("BACKGROUND", 1) -- (au-dessus d'un fond sombre de vignette, sous-niveau 0)
	art.world:SetAllPoints()
	art.world:SetColorTexture(1, 1, 1, 1)
	art.world:SetGradient("VERTICAL", CreateColor(W[2][1], W[2][2], W[2][3], 1), CreateColor(W[1][1], W[1][2], W[1][3], 1))
	art.world2 = UI.Tex(art, "BACKGROUND")
	art.world2:SetDrawLayer("BACKGROUND", 2)
	art.world2:SetAllPoints()
	art.world2:SetColorTexture(1, 1, 1, 1)
	art.world2:SetGradient("HORIZONTAL", CreateColor(W[3][1], W[3][2], W[3][3], 0.55), CreateColor(W[4][1], W[4][2], W[4][3], 0.55))
end

-- Figure de bande faite de fausses cases (kind : sa sorte ; world : sur le paysage)
function ILL.CellsFig(kind, specs, go, caption, gap, world, captionW)
	return { kind = kind, go = go, caption = caption, captionW = captionW,
		build = function(f) return CreateFrame("Frame", nil, f) end,
		paint = function(art)
			if world then ILL.World(art) end
			local pad = world and ILL.APP.WORLD_PAD or 0
			art:SetSize(ILL.PaintCells(art, specs, gap, pad))
		end }
end

-- Taille des cases : trois cases à leur taille réelle (échelle comprise) et leur espacement ; réduites en grand raid
ILL.Size = ILL.Make(function()
	local db = Z.db
	local k = db.scale / 100
	local function Group(w, h)
		local specs = {}
		for i, class in ipairs({ "WARRIOR", "DRUID", "MAGE" }) do specs[i] = { class = class, w = w * k, h = h * k, k = k, members = 5 } end -- (k : textes compris, comme l'échelle des vrais cadres)
		return specs
	end
	local function Px(v) return math.floor(v * k + 0.5) end -- (légendes : la taille à l'écran, échelle comprise)
	local side -- icônes hors de la case : la légende dit l'écart en plus, en groupe de cinq (en raid : aucun, C84)
	Z.WithRaidLayout(false, function() side = Z.SideRoom(db.width, db.height) end)
	local read = Z.IconRead(db.width, db.height) -- (taille des icônes, à l'écran avec « Lisible sur mon écran »)
	local figs = { ILL.CellsFig("taille", Group(db.width, db.height), "width", L["Taille réelle : %d × %d, espacement %d"]:format(
		Px(db.width), Px(db.height), Px(db.spacing)) .. (read and L[", icônes %s"]:format(LINE.PxText(read)) or "")
		.. (side > 0 and L[", hors de la case en groupe : %d px à droite"]:format(Px(side)) or ""),
		db.spacing * k, false, 250) }
	if db.autoShrink then
		if Z:Shape().shrink then -- (Z.CellSize : les mêmes seuils que les vraies cases, 11 à 20 puis 21 à 40 joueurs)
			for _, raid in ipairs({ { 20, "11 à 20 joueurs : %d × %d" }, { 40, "21 à 40 joueurs : %d × %d" } }) do
				local w, h = Z.CellSize(raid[1])
				local fig = ILL.CellsFig("raid" .. raid[1], { { class = "MAGE", w = w * k, h = h * k, k = k, members = raid[1] } }, "autoShrink",
					L[raid[2]]:format(Px(w), Px(h)))
				fig.br = raid[1] == 20 -- (une seconde rangée : la première garde sa taille réelle, sans réduction)
				figs[#figs + 1] = fig
			end
		else
			figs[#figs + 1] = { kind = "fixe", go = "autoShrink", br = true, caption = L["Le %s ne rétrécit pas"]:format(UI.Describe("shape", db.shape) or ""),
				build = function(f) local a = CreateFrame("Frame", nil, f) a:SetSize(1, db.height * k) return a end,
				paint = function(a) a:SetSize(1, db.height * k) end }
		end
	end
	return figs, 18
end, (function() -- (la légende dit la taille des icônes : elle suit aussi leur nombre et leur affichage)
	local keys = ILL.LookKeys()
	for _, key in ipairs({ "showHots", "hotStyle", "hotCount", "showDebuffs", "debuffCount", "smallRetreat" }) do keys[#keys + 1] = key end
	return keys
end)(), true)

-- Couleurs : les cinq joueurs d'exemple, à la couleur de leur classe ou de leur vie restante
ILL.Colors = ILL.Make(function()
	local health = Z.db.color == "HEALTH"
	local figs = {}
	for i, class in ipairs(ILL.APP.COLORS) do
		local who = ILL.APP.PLAYERS[class]
		figs[i] = { index = who[1], w = 96, h = 36, go = health and "color" or "classIntensity",
			pose = Z.FakePose({ class = class, health = who[2] }), caption = health and (who[2] .. " %") or ILL.ClassName(class) }
	end
	return figs, 8
end, ILL.LookKeys(), true)

-- Transparence : sur un paysage, un joueur à portée (opacité des cadres), un hors de portée (les deux opacités, comme
-- les vraies cases : le cadre puis la case), un à la luminosité des barres
ILL.Alpha = ILL.Make(function()
	local db = Z.db
	local frame = db.frameAlpha / 100
	return {
		ILL.CellsFig("portee", { { class = "PALADIN", w = 110, h = 40, alpha = frame } }, "frameAlpha",
			L["À portée : %d %%"]:format(db.frameAlpha), nil, true),
		ILL.CellsFig("loin", { { class = "MAGE", w = 110, h = 40, alpha = frame, range = 1 } }, "rangeAlpha",
			L["Hors de portée : %d %%"]:format(db.rangeAlpha), nil, true),
		ILL.CellsFig("lumiere", { { class = "WARRIOR", w = 110, h = 40, alpha = frame } }, "brightness",
			L["Luminosité %d %%"]:format(db.brightness), nil, true),
	}, 14
end, ILL.LookKeys(), true)

-- Texte : trois joueurs à leur taille réelle, de la pleine vie à 31 %
ILL.Text = ILL.Make(function()
	local db = Z.db
	local k = db.scale / 100
	local figs = {}
	for i, life in ipairs({ { "DRUID", 100, "Pleine vie" }, { "WARRIOR", 63 }, { "ROGUE", 31 } }) do
		local who = ILL.APP.PLAYERS[life[1]]
		figs[i] = { index = who[1], w = db.width * k, h = db.height * k, go = i == 1 and "showName" or "text",
			pose = Z.FakePose({ class = life[1], health = life[2] }), caption = life[3] and L[life[3]] or (life[2] .. " %") }
	end
	return figs, 14
end, ILL.LookKeys(), true)

-- Barre de mana : deux soigneurs (mana), un guerrier et un voleur (leur ressource), avec ou sans barre selon le choix
-- (mêmes règles que les vraies cases : « Soigneurs », la mana des soigneurs seulement)
ILL.MANA_LEVELS = { 62, 47, 81, 36 }
ILL.ManaBar = ILL.Make(function()
	local db, figs = Z.db, {}
	for i, who in ipairs({ { "DRUID", true }, { "PALADIN", true }, { "WARRIOR" }, { "ROGUE" } }) do
		local class, healer = who[1], who[2]
		local power = Z.classPower[class]
		local shown = db.manaBars == "ALL" or (db.manaBars == "HEALERS" and healer and not power)
		local name = ILL.ClassName(class)
		local caption
		if not shown then caption = L["%s : pas de barre"]:format(name)
		elseif power then caption = name .. " : " .. L[ILL.APP.POWER_NAMES[power[2]] or power[2]]
		else caption = L["%s soigneur : mana"]:format(name) end
		local at = ILL.APP.PLAYERS[class]
		figs[i] = { index = at[1], w = db.width * db.scale / 100, h = db.height * db.scale / 100, go = "manaBars", caption = caption,
			pose = Z.FakePose({ class = class, health = at[2], role = healer and "HEALER" or nil, mana = ILL.MANA_LEVELS[i] }) }
	end
	return figs, 12
end, ILL.LookKeys(), true)

-- Vignettes à vraies cases (maquette .apk .apart) : un fond sombre au trait fin, les cases du choix au centre.
-- specsOf(valeur) renvoie les cases ; world : sur le paysage.
-- Le dessin d'une vignette attend son tour (ILL.Later), et que sa ligne soit à l'écran : la cinquantaine de cases des
-- vignettes d'Apparence, créées d'un coup, figeait le jeu ; celles qu'on ne regarde pas ne sont jamais créées.
function ILL.QueueTile(tile, paint, weight)
	if tile.queued then return end
	tile.queued = true
	ILL.Later(weight or 1, function()
		tile.queued = nil
		paint(tile, tile.value)
	end, function() return ILL.IsAway(tile:GetParent()) end)
end
-- weight : 3 pour une case chargée (icônes, viseur, menace) : une seule vignette par image, comme une bande
function ILL.CellPick(specsOf, height, world, weight)
	height = height or ILL.APP.PICK_H
	local function Paint(tile, value)
		local art, A = tile.art, ILL.APP
		if not tile.box then
			tile.box = LINE.DarkBox(tile, A.PAD, UI.PICK.TOP, height)
			if world then ILL.World(tile.box) end -- (au-dessus du fond sombre : sous-niveaux 1 et 2)
			art:SetFrameLevel(tile.box:GetFrameLevel() + 1)
		end
		local w, h = ILL.PaintCells(art, specsOf(value))
		art:SetSize(math.max(1, w), height)
	end
	-- Redessin aussi à son tour (un réglage changé redessinait les 70 vignettes dans la même image : le clic figeait
	-- le jeu, retour de l'auteur, 11/12/2026) ; une vignette déjà dans la file n'y entre pas deux fois
	return { height = height, look = true, state = ILL.DbState, draw = function(tile)
		ILL.QueueTile(tile, Paint, weight)
	end }
end
-- Les vignettes d'Apparence suivent l'allure des cases : look = true, redessinées à chaque réglage changé, page à
-- l'écran (AfterChange)
function ILL.Flat(specs) -- (cases sans barre de mana, à la vie pleine : la vignette montre seulement son choix)
	for _, s in ipairs(specs) do
		s.with = s.with or {}
		s.with.manaBars = s.with.manaBars or "OFF"
	end
	return specs
end
ILL.PICK_CORNERS = ILL.CellPick(function(v) return ILL.Flat({ { class = "PALADIN", w = 84, h = 28, k = 0.8, with = { corners = v } } }) end)
ILL.PICK_THEME = ILL.CellPick(function(v) return ILL.Flat({ { class = "DRUID", w = 62, h = 24, k = 0.6, with = { theme = v } } }) end)
ILL.PICK_COLOR = ILL.CellPick(function(v)
	local specs = {}
	for i, class in ipairs(v == "HEALTH" and { "MAGE", "MAGE", "MAGE" } or { "WARRIOR", "DRUID", "MAGE" }) do
		specs[i] = { class = class, health = v == "HEALTH" and ({ 90, 55, 20 })[i] or 100, w = 26, h = 18, k = 0.45, with = { color = v } }
	end
	return ILL.Flat(specs)
end)
ILL.PICK_INTENSITY = ILL.CellPick(function(v)
	local specs = {}
	for i, class in ipairs({ "WARRIOR", "DRUID", "PALADIN" }) do
		specs[i] = { class = class, health = 100, w = 26, h = 18, k = 0.45, with = { color = "CLASS", classIntensity = v } }
	end
	return ILL.Flat(specs)
end)
ILL.PICK_TEXTURE = ILL.CellPick(function(v) return ILL.Flat({ { class = "WARRIOR", health = 100, w = 62, h = 20, k = 0.5, with = { texture = v } } }) end)
ILL.PICK_TEXT = ILL.CellPick(function(v) return ILL.Flat({ { class = "WARRIOR", w = 76, h = 24, k = 0.7, with = { text = v, showName = false } } }) end)
ILL.PICK_MANA = ILL.CellPick(function(v)
	local specs = {}
	for i, who in ipairs({ { "DRUID", "HEALER" }, { "WARRIOR" }, { "ROGUE" } }) do
		specs[i] = { class = who[1], role = who[2], w = 34, h = 22, k = 0.55, mana = ILL.MANA_LEVELS[i], with = { manaBars = v } }
	end
	return specs
end)
-- Couleur de la barre de mana : une pastille de barre à chaque teinte (Z.manaColors, Frames.lua)
ILL.PICK_MANA_COLOR = { height = 14, draw = function(tile, value)
	local art = tile.art
	if not art.swatch then
		art.swatch = UI.Tex(art, "ARTWORK")
		art.swatch:SetSize(60, 12)
		art.swatch:SetPoint("CENTER")
		UI.Border(art, 1)
		art:SetSize(60, 12)
	end
	local c = Z.manaColors[value] or Z.manaColors.BLUE
	art.swatch:SetColorTexture(c[1], c[2], c[3], 1)
end }

-- Préréglages Sobre, Standard, Complet (Z.displays, Share.lua), sous le profil actif de l'Accueil : une vignette par
-- préréglage, la même case dessinée avec ses réglages ; dessous, celui en cours et « Revenir »
HOME.DISPLAY_HELP = "Un clic choisit ce que montrent vos cases, pour le profil en cours. La forme, la taille, les couleurs, les raccourcis et les sons ne changent pas. Ce que vous avez coupé ailleurs reste coupé. Chaque détail se règle ensuite dans les chapitres."
HOME.DISPLAY_TIPS = {
	SOBER = "L'essentiel pour soigner. Sans alerte de gaspillage, éclat du soin, soins sur la durée sur la barre, trait de canalisation, règle des 5 secondes, halo de menace, liseré de mana ni couronne.",
	STANDARD = "Comme à l'installation, pour tout ce que Sobre et Complet changent.",
	FULL = "Standard, avec la case de votre cible, le joueur qu'elle frappe, les sorts incantés sur vous, les pertes de contrôle, les soins des autres soigneurs, le chiffre des boucliers, le coût de vos sorts et qui a posé chaque défensif.",
}
-- La case a au moins 130 x 44 ; plus grande, elle garde sa vraie taille et se réduit tout entière, barre de ressource et
-- textes compris (C108 : écrasée à 44 de haut, l'icône de rôle, le nom et la vie se couvraient)
HOME.DISPLAY_W, HOME.DISPLAY_H = 130, 58
HOME.DISPLAY_ART = ILL.CellPick(function(id)
	local values = Z.DisplayValues(id)
	-- (la place du dessin : icônes dans la case, un seul soin à moi, pour que celui d'un autre soigneur garde la sienne)
	values.iconsOutside, values.hotCount = false, 1
	local w, h = math.max(130, Z.db.width), math.max(44, Z.db.height)
	local k = math.min(1, HOME.DISPLAY_W / w, HOME.DISPLAY_H / h)
	return { { index = 1, w = w * k, h = h * k, k = k, with = values, pose = Z.FakePose({ class = "WARRIOR", name = "Torvald", health = 55, mine = 12,
		hotLeft = Z.hotSpells[Z.class] and 14 or 0, shield = 20, threat = 3, hots = (Z.PoseHots(1, { 0.7 })), otherRest = 0.5, aim = values.hitMark, target = false,
		focus = false }) } }
end, 64, nil, 3)
function HOME.Display(page, width)
	local box = CreateFrame("Frame", nil, page)
	local choices, names = {}, {}
	for i, display in ipairs(Z.displays) do
		names[display[1]] = L[display[2]]
		choices[i] = { display[1], L[display[2]] }
	end
	HOME.DISPLAY_ART.says = { SOBER = L["L'essentiel"], STANDARD = L["Comme à l'installation"], FULL = L["Plus d'informations"] }
	local picks = UI.Picks(box, L["Ce qui s'affiche"], choices, Z.DisplayNow, function(id)
		Z:ApplyDisplay(id)
		RefreshShownPages()
	end, HOME.DISPLAY_ART, LINE.INDENT, width)
	picks:SetPoint("TOPLEFT")
	picks:SetScript("OnShow", nil) -- (box.Update s'en charge)
	box.picks = picks
	box.said = Note(box, "", LINE.INDENT, -picks:GetHeight() - 4, width - LINE.INDENT - 130)
	box.undo = UI.Button(box, L["Revenir"], 110, 24, function()
		Z:UndoDisplay()
		RefreshShownPages()
	end)
	box.undo:SetPoint("TOPRIGHT", 0, -picks:GetHeight())
	box.undo.label:SetJustifyH("CENTER")
	box:SetSize(width, picks:GetHeight() + 32)
	box.Update = function()
		picks:Update()
		local now, plates = Z.DisplayNow(), Z.db.hitMark and ILL.PlatesText()
		local said = now and L["En cours : %s."]:format(names[now]) or L["En cours : vos réglages."]
		box.said:SetText(plates and now == "FULL" and said .. " " .. plates or said)
		local can = Z.CanUndoDisplay()
		box.undo:SetAlpha(can and 1 or 0.45)
		box.undo:EnableMouse(can)
	end
	box:SetScript("OnShow", box.Update)
	box:Update()
	Explain(box, L["Ce qui s'affiche"], HOME.DISPLAY_HELP)
	Explain(box.undo, L["Revenir"], "Vos réglages d'avant les préréglages, ou d'avant le dernier si vous avez changé un détail entre deux.")
	Register(page, L["Ce qui s'affiche"], box, L[HOME.DISPLAY_HELP])
	for _, tile in ipairs(picks.tiles) do
		tile.tip = L[HOME.DISPLAY_TIPS[tile.value]]
		Register(page, names[tile.value], tile, tile.tip)
	end
	return box
end

-- Rendu en un clic : opacité des cadres et opacité hors de portée d'un coup ; la vignette dont les deux valeurs sont
-- celles des réglages est allumée. Pas un réglage : les deux curseurs le sont.
ILL.PRESETS = { { "DISCREET", "Discret", 55, 25 }, { "HALF", "Semi-transparent", 80, 35 }, { "CLEAR", "Bien visible", 100, 45 } }
function ILL.Presets(page, width)
	local of = {}
	for _, p in ipairs(ILL.PRESETS) do of[p[1]] = p end
	local choices = {}
	for i, p in ipairs(ILL.PRESETS) do choices[i] = { p[1], L[p[2]] } end
	local function Get()
		for _, p in ipairs(ILL.PRESETS) do
			if Z.db.frameAlpha == p[3] and Z.db.rangeAlpha == p[4] then return p[1] end
		end
	end
	local function Set(id)
		local p = of[id]
		Z.SetOptions({ frameAlpha = p[3], rangeAlpha = p[4] })
	end
	local art = ILL.CellPick(function(id)
		local p = of[id]
		return ILL.Flat({ { class = "PALADIN", w = 40, h = 18, k = 0.5, alpha = p[3] / 100 },
			{ class = "MAGE", w = 40, h = 18, k = 0.5, alpha = p[3] / 100, range = 1, with = { rangeAlpha = p[4] } } }) -- (les deux opacités, comme ILL.Alpha)
	end, nil, true)
	local picks = UI.Picks(page, L["Rendu en un clic"], choices, Get, Set, art, LINE.INDENT, width)
	picks.look = true -- (allumée selon les deux curseurs : redessinée à chaque réglage changé)
	Register(page, L["Rendu en un clic"], picks, LINE.Help("PRESETS"))
	for i, tile in ipairs(picks.tiles) do
		local p = ILL.PRESETS[i]
		tile.tip = L["Opacité des cadres %d %%, hors de portée %d %%."]:format(p[3], p[4])
		Register(page, L[p[2]], tile)
	end
	return picks
end

-- Une ligne avec un bouton à droite (maquette : « Placer les éléments de la case », « Ouvrir... ») ; search : le nom
-- que trouve la recherche
function LINE.ButtonRow(label, button, onClick, tip, search)
	return { "custom", find = { { search or label, tip } }, function(page, width)
		local row = CreateFrame("Frame", nil, page)
		row:SetSize(width, 26)
		row.label = UI.Text(row, 12)
		row.label:SetPoint("LEFT", LINE.NAME_X, 0)
		row.label:SetText(L[label])
		row.button = UI.Button(row, L[button], 80, 22, onClick)
		UI.FitButton(row.button)
		row.button.label:SetJustifyH("CENTER")
		row.button:SetPoint("LEFT", row, "LEFT", LINE.HALF + 40, 0)
		row.button.tip = tip and L[tip]
		Register(page, L[search or label], row, tip and L[tip])
		return row
	end }
end

----------------------------------------------------------------------------------------------------
-- Buffs et répartition (10j1, maquette illOnCells, illPanel, illMine) : mes buffs de classe (Z.buffChecks,
-- Z.uniqueChecks, sorts appris) sur le faux groupe (Preview.lua : 1 le tank, 2 moi). Rien de lu sur un vrai joueur.
----------------------------------------------------------------------------------------------------
-- MISSING : faux joueurs sans mon buff ; RENEW : le sien finit dans RENEW_AT secondes (proposé si « Proposer à
-- nouveau sous » va jusque-là) ; FAR : un joueur hors de portée (sa ligne en dernier, plus pâle)
ILL.BUFF = { MISSING = { 1, 4, 5 }, RENEW = 3, RENEW_AT = 60, FAR = 6, CELL_W = 104, CELL_H = 30, CELL_GAP = 2, STRIP_GAP = 4,
	WIN_W = 170, ROW_H = 18, FAR_ALPHA = 0.55, CHAT_W = 420, CHAT = { 0.784, 0.784, 0.784 } }

-- Le buff de ma classe montré par les bandes : le premier que je pose sur les autres, sinon le premier (sur moi), et
-- mon buff unique (nil s'il n'y en a pas). Jamais un buff qui ne sert pas à mon rôle (Z.BuffForMe).
function ILL.MyBuff()
	local first
	for _, check in ipairs(Z.buffChecks or {}) do
		if Z.BuffForMe(check) then
			if not (check.self or check.weapon or check.aura) then first = check break end
			first = first or check
		end
	end
	-- (le buff unique : le premier coché, comme la touche de combat ; sinon le premier)
	local unique = (Z.uniqueChecks or {})[1]
	for _, u in ipairs(Z.uniqueChecks or {}) do
		if Z.BuffWatched(u) then unique = u break end
	end
	return first, unique
end

-- Ligne de la grille d'un faux joueur (comme Z.BlessingSlot : son rôle, sinon sa classe)
function ILL.SlotOf(index)
	local class, role = Z.PreviewMember(index)
	if role == "TANK" or role == "HEALER" then return role end
	return Z.blessingSlotNames[class] and class or nil
end

-- Image et nom du buff de check pour le faux joueur index : sa bénédiction (paladin), sinon le sort
function ILL.BuffFor(check, index)
	if check.blessing then
		local choice = LINE.Blessing(check, ILL.SlotOf(index))
		if choice then return choice.icon, choice.name end
	end
	return check.icon, check.spell
end

-- Le porteur de mon buff unique dans le faux groupe (Z.PickBearer, comme les vraies cases) : { index, nom, classe } ;
-- un joueur nommé est montré sous son nom (sa classe si le jeu la laisse lire, gris sinon)
function ILL.Bearer(unique)
	local mode, chosen = Z.BuffBearer(unique.id)
	if mode == "NAME" and chosen then -- (classe inconnue : celle du faux joueur à sa place)
		local class = HOME.Readable(UnitExists(chosen)) and HOME.Readable(select(2, UnitClass(chosen)))
		return { index = 4, name = chosen:match("^[^%-]+") or chosen, class = class or nil }
	end
	local members = {}
	for i = 1, 5 do
		local class, role, name = Z.PreviewMember(i)
		members[i] = { index = i, name = name, class = class, me = i == 2, tank = role == "TANK" }
	end
	local picked = Z.PickBearer(mode, chosen, members)
	return { index = picked.index, name = picked.name, class = picked.class, me = picked.me }
end

-- État de mes buffs que les bandes montrent (listes cochées, ce que ma spécialisation propose, porteur, touche du
-- prochain buff) : en un texte
function ILL.BuffState()
	local parts = {}
	for _, check in ipairs(Z.buffChecks or {}) do
		parts[#parts + 1] = tostring(Z.BuffWatched(check)) .. tostring(Z.GroupWanted(check)) .. tostring(Z.BuffForMe(check)) .. tostring(check.spell)
	end
	for _, check in ipairs(Z.uniqueChecks or {}) do
		parts[#parts + 1] = tostring(Z.BuffWatched(check)) .. table.concat({ Z.BuffBearer(check.id) }, ":")
	end
	for _, slot in ipairs(Z.blessingSlots) do parts[#parts + 1] = tostring(Z.BlessingPick(slot)) end
	parts[#parts + 1] = tostring((GetBindingKey("CLICK LyoruneNextBuff:LeftButton"))) -- (sans touche, le jeu ne renvoie rien)
	return table.concat(parts, "|")
end

-- Mes buffs sur les cases : il lui manque mon buff (gris à bord rouge), buff posé (rien), mon buff unique sur son
-- porteur (en couleur en temps réel, sinon dans la rangée de mes soins s'il y est suivi), en combat
ILL.BuffCells = ILL.Make(function()
	local db, P = Z.db, Z.FakePose
	local check, unique = ILL.MyBuff()
	local on = db.missingBuffs
	if not check and not unique then
		return { { index = 3, w = 100, h = 42, go = "missingBuffs", pose = P({ class = Z.PreviewMember(3), health = 90 }),
			caption = L["Votre classe n'a aucun buff à surveiller"] } }
	end
	local figs = {}
	-- (un buff décoché : rien sur les vraies cases non plus ; la version de groupe seule cochée : son image, comme
	-- Z.BuffFollowed sur les vraies cases)
	local watched = check and on and Z.BuffFollowed(check)
	local who = check and check.self and 2 or 1 -- (un buff sur moi seulement : ma case, aussi en combat)
	local function Mark(index)
		if not Z.BuffWatched(check) and check.groupIcon then return check.groupIcon end
		return (ILL.BuffFor(check, index))
	end
	if check then
		local texture = Mark(who)
		figs[#figs + 1] = { index = who, w = 100, h = 42, go = "missingBuffs", pose = P({ class = Z.PreviewMember(who), health = 72,
			buffMarks = watched and { { texture = texture } } or nil }),
			caption = L[not watched and "Rien sur les cases" or who == 1 and "Il lui manque votre buff : gris à bord rouge"
				or check.usable and "Ce buff vous manque et vous pouvez le lancer : gris à bord rouge" or "Ce buff vous manque : gris à bord rouge"] }
		local clean = who == 2 and 2 or 3
		figs[#figs + 1] = { index = clean, w = 100, h = 42, go = "missingBuffs", pose = P({ class = Z.PreviewMember(clean), health = 90 }),
			caption = L["Buff posé : rien, la case reste propre"] }
	end
	if unique then
		local bearer, caption = ILL.Bearer(unique), nil
		local pose = P({ class = bearer.class or Z.PreviewMember(bearer.index), health = 81, name = bearer.name })
		local followed = Z.BuffWatched(unique) -- (décoché : aucun repère sur les vraies cases)
		if Z.UniqueLive() and followed then
			pose.buffMarks = { { texture = unique.icon, id = unique.id, live = true } }
			caption = L["%s en couleur sur %s ; tombé, son repère gris paraît aussitôt"]:format(unique.name, bearer.name)
		else
			-- (sans temps réel : le sort suivi reste dans la rangée de mes soins, Z.trackedSpells ; sinon rien sur sa case)
			if db.showHots and not Z.RowAway()[unique.name] then -- (comme Fill : rangée allumée, sort pas dans un coin)
				for n, id in ipairs(Z.trackedSpells[Z.class] or {}) do
					if id == unique.id then pose.hots[n] = Z.PoseHot(id, 0.7) end
				end
			end
			caption = next(pose.hots) and L["%s sur %s, dans la rangée de vos soins"]:format(unique.name, bearer.name)
				or L["%s sur %s : rien sur sa case ; tombé, son repère gris paraît"]:format(unique.name, bearer.name)
		end
		if (not on or not followed) and not next(pose.hots) then caption = L["Rien sur les cases"] end -- (la rangée de mes soins reste)
		figs[#figs + 1] = { index = bearer.index, w = 100, h = 42, go = "uniqueLive", pose = pose, caption = caption }
	end
	if check then
		local fighting = watched and db.combatBuffs
		local fighter = who == 2 and 2 or 5
		figs[#figs + 1] = { index = fighter, w = 100, h = 42, go = "combatBuffs", pose = P({ class = Z.PreviewMember(fighter), health = 64,
			text = L["en combat"], buffMarks = fighting and { { texture = Mark(fighter) } } or nil }),
			caption = L[fighting and "En combat : finit bientôt, revient en gris" or "En combat : rien"] }
	end
	return figs, 8
end, { "missingBuffs", "uniqueLive", "combatBuffs", "buffPanel", "showHots", "hotStyle", ILL.BuffState })

-- Les lignes de buffs à poser du faux groupe, calculées comme le panneau (Buffs.lua) : un groupe sans mon buff à
-- partir de « Sort de groupe dès » donne une seule ligne pour sa version de groupe ; un joueur hors de portée garde
-- sa ligne, en dernier. Rend les lignes { index, group (nombre), icon, spell, far } et le repère de chaque case.
function ILL.BuffRows(check)
	local db, B = Z.db, ILL.BUFF
	local rows, marks = {}, {}
	if check.self then -- (sur moi seulement)
		local icon, spell = ILL.BuffFor(check, 2)
		if Z.BuffWatched(check) then rows[1], marks[2] = { index = 2, icon = icon, spell = spell }, icon end
		return rows, marks
	end
	local missing = { unpack(B.MISSING) }
	if db.buffRenew >= B.RENEW_AT then table.insert(missing, 2, B.RENEW) end
	local simple, group = Z.BuffWatched(check), Z.GroupWanted(check)
	if group and (#missing >= db.buffGroupAt or not simple) then
		rows[1] = { group = #missing, icon = check.groupIcon, spell = check.groupSpell }
		for _, i in ipairs(missing) do marks[i] = check.groupIcon end
	elseif simple then
		for _, i in ipairs(missing) do
			local icon, spell = ILL.BuffFor(check, i)
			rows[#rows + 1] = { index = i, icon = icon, spell = spell }
			marks[i] = icon
		end
	end
	if simple then
		local icon, spell = ILL.BuffFor(check, B.FAR)
		rows[#rows + 1] = { index = B.FAR, icon = icon, spell = spell, far = true }
	end
	return rows, marks
end

-- Qui reçoit une ligne : « Tout le groupe », « Vous » ou le faux joueur ; et sa couleur (Buffs.lua, EntryText)
function ILL.RowWho(row)
	if row.group then return L["Tout le groupe"], UI.accent end
	local m = ILL.Member(row.index)
	return row.index == 2 and L["Vous"] or m[1], { m[2], m[3], m[4] }
end

-- Le bandeau sous les cadres (Buffs.lua, StyleTile) : icône, trait, le joueur en couleur, puis « +N autres » ou le
-- nom court du sort ; à la largeur d'une case
function ILL.Strip(parent)
	local s = CreateFrame("Frame", nil, parent)
	s.bg = UI.Tex(s, "BACKGROUND", 0.1, 0.1, 0.1, 1)
	s.bg:SetAllPoints()
	s.fill = UI.Tex(s, "BORDER")
	s.fill:SetPoint("TOPLEFT", 1, -1)
	s.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	s.edge = UI.Border(s, 1)
	s.icon = s:CreateTexture(nil, "OVERLAY")
	s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	s.icon:SetPoint("TOPLEFT", 1, -1)
	s.line = UI.Tex(s, "OVERLAY", 0, 0, 0, 0.8)
	s.line:SetWidth(1)
	s.line:SetPoint("TOPLEFT", s.icon, "TOPRIGHT")
	s.line:SetPoint("BOTTOMLEFT", s.icon, "BOTTOMRIGHT")
	s.label = UI.Text(s, 10.5)
	s.label:SetWordWrap(false)
	s.label:SetJustifyH("LEFT")
	s.label:SetPoint("BOTTOMLEFT", s.line, "RIGHT", 5, 1)
	s.label:SetPoint("RIGHT", -4, 0)
	s.sub = UI.Text(s, 9.5)
	s.sub:SetWordWrap(false)
	s.sub:SetJustifyH("LEFT")
	s.sub:SetPoint("TOPLEFT", s.line, "RIGHT", 5, -1)
	s.sub:SetPoint("RIGHT", -4, 0)
	return s
end
function ILL.PaintStrip(s, row, others)
	local B, theme = ILL.BUFF, Z:Theme()
	s:SetSize(B.CELL_W, B.CELL_H)
	s.bg:SetVertexColor(theme.bg[1], theme.bg[2], theme.bg[3], 1)
	s.edge:SetColor(theme.border[1], theme.border[2], theme.border[3], 1)
	local who, color = ILL.RowWho(row)
	s.fill:SetColorTexture(color[1], color[2], color[3], 0.25)
	s.icon:SetSize(B.CELL_H - 2, B.CELL_H - 2)
	s.icon:SetTexture(row.icon)
	s.label:SetText(who)
	s.label:SetTextColor(color[1], color[2], color[3])
	if others > 0 then
		s.sub:SetText(others == 1 and L["+1 autre"] or L["+%d autres"]:format(others))
		s.sub:SetTextColor(0.85, 0.85, 0.85)
	else
		s.sub:SetText(Z.ShortSpell(row.spell))
		s.sub:SetTextColor(0.6, 0.6, 0.6)
	end
	s:Show()
end

-- La colonne du faux groupe (cinq cases et leurs repères), puis le bandeau s'il est sous les cadres
function ILL.BuildBuffColumn(f)
	local art = CreateFrame("Frame", nil, f)
	art.cells, art.strip = {}, ILL.Strip(art)
	return art
end
function ILL.PaintBuffColumn(art)
	local B = ILL.BUFF
	local check = ILL.MyBuff()
	local rows, marks = ILL.BuffRows(check)
	local y = 0
	for i = 1, 5 do
		local cell = art.cells[i] or Z.FakeCell(art)
		art.cells[i] = cell
		local mark = marks[i] -- (Fill ne dessine les repères qu'avec « Mes buffs sur la case »)
		Z.DrawFakeCell(cell, i, false, B.CELL_W, B.CELL_H, nil, Z.FakePose({ class = Z.PreviewMember(i),
			health = ({ 72, 100, 90, 58, 93 })[i], buffMarks = mark and { { texture = mark } } or nil }))
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", 0, -y)
		cell:Show()
		y = y + B.CELL_H + B.CELL_GAP
	end
	local framed = Z.db.buffPlace ~= "FREE" and rows[1]
	art.strip:SetShown(framed and true or false)
	if framed then
		ILL.PaintStrip(art.strip, rows[1], #rows - 1)
		art.strip:ClearAllPoints()
		art.strip:SetPoint("TOPLEFT", 0, -(y - B.CELL_GAP + B.STRIP_GAP))
		y = y - B.CELL_GAP + B.STRIP_GAP + B.CELL_H
	else
		y = y - B.CELL_GAP
	end
	art:SetSize(B.CELL_W + Z.SideRoom(B.CELL_W, B.CELL_H), y) -- (icônes hors de la case comprises)
end

-- La fenêtre « où vous voulez » (Buffs.lua, ShowWindow) : son titre, une ligne par buff, hors de portée plus pâle
function ILL.BuildBuffWindow(f)
	local w = CreateFrame("Frame", nil, f)
	w.bg = UI.Tex(w, "BACKGROUND", 0.071, 0.075, 0.09, 1)
	w.bg:SetAllPoints()
	w.edge = UI.Border(w, 1)
	w.edge:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	w.title = UI.Text(w, 11)
	w.title:SetPoint("TOPLEFT", 8, -6)
	w.title:SetText(L["Buffs manquants"])
	w.close = UI.Text(w, 11)
	w.close:SetPoint("TOPRIGHT", -7, -6)
	w.close:SetText("×")
	w.rows = {}
	return w
end
function ILL.PaintBuffWindow(w)
	local B = ILL.BUFF
	local rows = ILL.BuffRows(ILL.MyBuff())
	for i, row in ipairs(rows) do
		local line = w.rows[i]
		if not line then
			line = CreateFrame("Frame", nil, w)
			line:SetSize(B.WIN_W - 16, B.ROW_H)
			line.icon = line:CreateTexture(nil, "ARTWORK")
			line.icon:SetSize(B.ROW_H - 4, B.ROW_H - 4)
			line.icon:SetPoint("LEFT")
			line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			line.label = UI.Text(line, 10.5)
			line.label:SetPoint("LEFT", line.icon, "RIGHT", 6, 0)
			line.label:SetPoint("RIGHT")
			line.label:SetJustifyH("LEFT")
			line.label:SetWordWrap(false)
			w.rows[i] = line
		end
		local who, color = ILL.RowWho(row)
		line.icon:SetTexture(row.icon)
		line.label:SetText(row.group and who .. "  |cffb3b3b3(" .. row.group .. ")|r" or who)
		line.label:SetTextColor(color[1], color[2], color[3])
		line:SetAlpha(row.far and B.FAR_ALPHA or 1)
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", 8, -24 - (i - 1) * B.ROW_H)
		line:Show()
	end
	for i = #rows + 1, #w.rows do w.rows[i]:Hide() end
	w:SetSize(B.WIN_W, 24 + #rows * B.ROW_H + 8)
end

-- La touche du prochain buff (Bindings.xml) : ses capuchons, ou « Aucune touche »
function ILL.BuildBuffKey(f)
	local k = CreateFrame("Frame", nil, f)
	k.caps = {}
	k.none = UI.Text(k, 10.5)
	k.none:SetTextColor(UI.BAND.MUTE[1], UI.BAND.MUTE[2], UI.BAND.MUTE[3])
	k.none:SetPoint("CENTER")
	k.none:SetText(L["Aucune touche"])
	return k
end
function ILL.PaintBuffKey(k)
	local key = GetBindingKey("CLICK LyoruneNextBuff:LeftButton")
	local parts = {}
	if key then
		local rest = Z:KeyLabel(key)
		while true do
			local a, b = rest:find(" + ", 1, true)
			if not a then break end
			parts[#parts + 1] = rest:sub(1, a - 1)
			rest = rest:sub(b + 1)
		end
		parts[#parts + 1] = rest
	end
	local x = 0
	for i, part in ipairs(parts) do
		local cap = k.caps[i] or HOME.KeyCap(k)
		k.caps[i] = cap
		cap:ClearAllPoints()
		cap:SetPoint("LEFT", x, 0)
		x = x + HOME.FillKeyCap(cap, part, i < #parts) + 4
	end
	for i = #parts + 1, #k.caps do k.caps[i]:Hide() end
	k.none:SetShown(#parts == 0)
	k:SetSize(#parts > 0 and x - 4 or math.ceil(k.none:GetStringWidth()), HOME.BINDS.CAP_H)
end

-- Buffs à poser : le faux groupe et le bandeau sous les cadres (ou la fenêtre où vous voulez), la touche de combat
ILL.BuffPanel = ILL.Make(function()
	local db = Z.db
	local check, unique = ILL.MyBuff()
	local figs = {}
	if check then
		local free = db.buffPlace == "FREE"
		figs[1] = { kind = "colonne", go = "buffPlace", build = ILL.BuildBuffColumn, paint = ILL.PaintBuffColumn,
			caption = L[free and "Hors combat, rien sous les cadres" or "Sous le dernier groupe : le prochain buff, un clic le lance"] }
		if free then
			figs[2] = { kind = "fenetre", go = "buffPlace", build = ILL.BuildBuffWindow, paint = ILL.PaintBuffWindow, captionW = 200,
				caption = L["Où vous voulez : une ligne par buff, un clic le lance ; hors de portée en dernier"] }
		end
	end
	local combat
	if not check and not unique then -- (voleur : rien à poser, aucune touche à choisir)
		return { { index = 3, w = 100, h = 42, go = "buffPanel", pose = Z.FakePose({ class = Z.PreviewMember(3), health = 90 }),
			caption = L["Votre classe n'a aucun buff à surveiller"] } }
	end
	if not unique then combat = L["En combat, la touche ne relance rien : votre classe n'a pas de buff unique"]
	elseif db.combatKey and Z.BuffWatched(unique) then combat = L["En combat, la touche du prochain buff relance %s sur %s"]:format(unique.name, ILL.Bearer(unique).name)
	else combat = L["En combat, la touche du prochain buff ne relance rien"] end
	local bound = GetBindingKey("CLICK LyoruneNextBuff:LeftButton")
	figs[#figs + 1] = { kind = "touche", go = "combatKey", build = ILL.BuildBuffKey, paint = ILL.PaintBuffKey,
		caption = bound and combat or L["Touche à choisir : raccourcis du jeu, AddOns, Lyorune"] }
	return figs, 18
end, { "buffPanel", "buffPlace", "buffGroupAt", "buffRenew", "combatKey", "missingBuffs", "theme", ILL.BuffState })

-- Réglages sans effet pour ma classe (grisés, item.idle) : pas de buff unique ; aucune version de groupe connue ; pas
-- de bénédiction
function ILL.NoUnique()
	return #(Z.uniqueChecks or {}) == 0
end
-- Aucun de mes buffs n'a ce champ (groupSpell, tank, everyone, oneEach, blessing, greater)
local function NoCheck(field)
	for _, check in ipairs(Z.buffChecks or {}) do if check[field] then return false end end
	return true
end
function ILL.NoGroupBuff() return NoCheck("groupSpell") and (not Z.db.greaterBlessings or NoCheck("greater")) end
function ILL.NoGreater() return NoCheck("greater") end -- (paladin qui a appris une bénédiction supérieure)
function ILL.NoTankBuff() return NoCheck("tank") end -- (Fureur vertueuse)
function ILL.NoSpirit() return NoCheck("everyone") end -- (Esprit divin du prêtre)
function ILL.NoOneEach() return NoCheck("oneEach") end -- (auras du paladin)
function ILL.NoBlessing() return NoCheck("blessing") end

-- Mes joueurs : trois groupes du faux raid, trait d'or sur mes joueurs (mes groupes de raid, ou un joueur choisi
-- montré par le premier tank, comme le mode test), les autres estompés ; la répartition reçue du chef en dessous
ILL.MINE = { GROUPS = 3, PER = 3, CELL_W = 92, CELL_H = 28, GAP = 2, COL_GAP = 10, LABEL_H = 14 }
function ILL.MineState()
	local groups, players, shared = Z.AssignChoice()
	local list = {}
	for g = 1, 8 do list[g] = groups[g] and "1" or "0" end
	local names = {}
	for name in pairs(players) do names[#names + 1] = name end
	table.sort(names) -- (ordre stable : pas de redessin pour rien)
	return table.concat(list, ",") .. table.concat(names, ",") .. tostring(shared and shared.by)
end
function ILL.BuildMine(f)
	local art = CreateFrame("Frame", nil, f)
	art.labels, art.cells = {}, {}
	return art
end
-- (des groupes de raid : dessinés comme en raid, icônes dans la case, C84)
function ILL.PaintMine(art)
	Z.WithRaidLayout(true, function() ILL.PaintMineRaid(art) end)
end
function ILL.PaintMineRaid(art)
	local M, G = ILL.MINE, ILL.LAYOUT.GOLD
	local groups, players = Z.AssignChoice()
	local any = next(groups) ~= nil or next(players) ~= nil
	local side = Z.SideRoom(M.CELL_W, M.CELL_H) -- icônes hors de la case : les groupes s'écartent d'autant
	for g = 1, M.GROUPS do
		local x = (g - 1) * (M.CELL_W + side + M.COL_GAP)
		local label = art.labels[g] or UI.Text(art, 9.5)
		art.labels[g] = label
		label:SetTextColor(G[1], G[2], G[3])
		label:SetText(L["Groupe %d"]:format(g))
		label:ClearAllPoints()
		label:SetPoint("TOPLEFT", x, 0)
		for p = 1, M.PER do
			local index = (g - 1) * 5 + p
			local n = (g - 1) * M.PER + p
			local cell = art.cells[n] or Z.FakeCell(art)
			art.cells[n] = cell
			local assigned -- (rien de choisi : nil, ni trait ni estompage)
			if any then assigned = groups[g] == true or (next(players) ~= nil and index == 1) end
			Z.DrawFakeCell(cell, index, false, M.CELL_W, M.CELL_H, nil, Z.FakePose({ class = Z.PreviewMember(index), health = 85,
				assigned = assigned, me = index == 2 }))
			cell:ClearAllPoints()
			cell:SetPoint("TOPLEFT", x, -(M.LABEL_H + (p - 1) * (M.CELL_H + M.GAP)))
			cell:Show()
		end
	end
	art:SetSize(M.GROUPS * (M.CELL_W + side) + (M.GROUPS - 1) * M.COL_GAP, M.LABEL_H + M.PER * M.CELL_H + (M.PER - 1) * M.GAP)
end
-- La ligne de la discussion : la répartition reçue (vraie), sinon un exemple avec mes groupes
function ILL.BuildChat(f)
	local c = CreateFrame("Frame", nil, f)
	c.bg = UI.Tex(c, "BACKGROUND", 0, 0, 0, 0.5)
	c.bg:SetAllPoints()
	c.edge = UI.Border(c, 1)
	c.edge:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	c.text = UI.Text(c, 10.5)
	c.text:SetPoint("TOPLEFT", 7, -5)
	c.text:SetJustifyH("LEFT")
	c.text:SetWidth(ILL.BUFF.CHAT_W - 14)
	return c
end
function ILL.PaintChat(c)
	local groups, players, shared = Z.AssignChoice()
	local by = shared and shared.by or (select(3, Z.PreviewMember(1)))
	if not shared and not next(groups) and not next(players) then groups = { [1] = true, [2] = true } end -- (exemple)
	c.text:SetText("|cff33dd88Lyorune|r : " .. L["répartition de %s : vous soignez %s."]:format(by, Z.AssignDescribe(groups, players)))
	c:SetSize(ILL.BUFF.CHAT_W, math.ceil(c.text:GetStringHeight()) + 10)
end
ILL.MineBand = ILL.Make(function()
	local db = Z.db
	local groups, players, shared = Z.AssignChoice()
	local any = next(groups) ~= nil or next(players) ~= nil
	local caption = L["Rien de choisi : aucun repère"]
	if any then
		caption = L[db.assignMark and "Trait d'or sur vos joueurs" or "Pas de trait d'or"]
			.. (db.assignFade and L[", les autres estompés (votre case reste nette)"] or "")
	end
	local figs = { { kind = "groupes", go = "assignMark", build = ILL.BuildMine, paint = ILL.PaintMine, caption = caption, captionW = 300 } }
	if db.assignAccept and db.syncEnabled then
		figs[2] = { kind = "discussion", go = "assignAccept", br = true, build = ILL.BuildChat, paint = ILL.PaintChat, captionW = 300,
			caption = L[shared and "Répartition reçue du chef : elle remplace votre choix jusqu'à la sortie du groupe"
				or "Répartition reçue du chef : vos repères suivent aussitôt"] }
	end
	return figs
end, { "assignMark", "assignFade", "assignAccept", "syncEnabled", ILL.MineState })
-- (Assign.lua la redessine quand une répartition arrive ou s'efface : Z.assignStatus)
function ILL.Mine(page, width)
	local band = ILL.MineBand(page, width)
	Z.assignStatus = band
	return band
end

----------------------------------------------------------------------------------------------------
-- Alertes (10j2, maquette illChat, illMana, illSignals). Des exemples, aucune vraie mana lue :
--   écran : l'annonce en bleu en haut (comme Z:Announce, UIErrorsFrame) et la discussion, une ligne par annonce
--   cochée, avec vos vrais textes et votre nom ; « Tester » allume la sienne un instant, même décochée ;
--   courbe : votre mana pendant un combat, ses deux seuils (la remontée au moins 10 points au-dessus, comme
--   Alerts.lua) et ce qui part à chacun ;
--   signaux : le liseré au bord d'un petit écran (valeurs de Mana.lua) et le trait des 5 secondes sur votre case
--   (Z.FiveSecondLine), qui se vide en boucle seulement quand on le voit, fixe sous « Animations réduites ».
----------------------------------------------------------------------------------------------------
ILL.ALERT = { W = 420, H = 118, CHAT_W = 300, LINES = 3, LINE_H = 16, PAD = 8, TOP = 12, TEXT = 10.5,
	BG = { 0.051, 0.055, 0.067 }, EDGE = { 0.227, 0.235, 0.259 }, BLUE = { 0.35, 0.65, 1 }, SAY = { 1, 1, 1 },
	PARTY = { 0.667, 0.667, 1 }, NONE = { 0.42, 0.435, 0.471 }, FLASH = { 1, 0.82, 0, 0.18 } }
ILL.ALERTS = { { "low", "manaAlert" }, { "regen", "regenAlert" }, { "res", "resAlert" } }
-- Ma classe n'a pas de mana (guerrier, voleur ; le chasseur selon le jeu) : la mana des alertes est sans effet,
-- grisée (item.idle). Un druide en forme d'ours garde sa mana : jamais grisé.
function ILL.NoMana()
	return Z.classPower[Z.class] ~= nil and Z.HasMyMana ~= nil and not Z.HasMyMana()
end
function ILL.Raised() return (select(3, Z.PreviewMember(3))) end
function ILL.RegenAt() return math.max(Z.db.regenThreshold, Z.db.manaThreshold + 10) end -- (Alerts.lua, CheckMana)
function ILL.AlertText(kind)
	if kind == "low" then return Z:ManaText(Z.db.manaThreshold) end
	if kind == "regen" then return Z:RegenText(ILL.RegenAt()) end
	return Z:ResText(ILL.Raised()) -- un joueur du faux groupe relevé (aussi dans l'essai)
end
function ILL.AlertsShown()
	local shown = {}
	for _, alert in ipairs(ILL.ALERTS) do
		if Z.db[alert[2]] or ILL.alertFlash == alert[1] then shown[#shown + 1] = alert[1] end
	end
	return shown
end
function ILL.BuildAlertScreen(f)
	local A = ILL.ALERT
	local s = CreateFrame("Frame", nil, f)
	s:SetSize(A.W, A.H)
	s.bg = UI.Tex(s, "BACKGROUND", A.BG[1], A.BG[2], A.BG[3], 1)
	s.bg:SetAllPoints()
	s.edge = UI.Border(s, 1)
	s.edge:SetColor(A.EDGE[1], A.EDGE[2], A.EDGE[3], 1)
	s.top = UI.Text(s, 12)
	s.top:SetPoint("TOP", 0, -A.TOP)
	s.top:SetWidth(A.W - 20)
	s.top:SetWordWrap(false)
	s.top:SetTextColor(A.BLUE[1], A.BLUE[2], A.BLUE[3])
	s.chat = CreateFrame("Frame", nil, s)
	s.chat:SetSize(A.CHAT_W, 8 + A.LINES * A.LINE_H)
	s.chat:SetPoint("BOTTOMLEFT", A.PAD, A.PAD)
	s.chat.bg = UI.Tex(s.chat, "BACKGROUND", 0, 0, 0, 0.6)
	s.chat.bg:SetAllPoints()
	s.lines = {}
	for i = 1, A.LINES do
		local line = CreateFrame("Frame", nil, s.chat)
		line:SetSize(A.CHAT_W - 8, A.LINE_H)
		line:SetPoint("TOPLEFT", 4, -(4 + (i - 1) * A.LINE_H))
		line.flash = UI.Tex(line, "BACKGROUND", A.FLASH[1], A.FLASH[2], A.FLASH[3], A.FLASH[4])
		line.flash:SetAllPoints()
		line.text = UI.Text(line, A.TEXT)
		line.text:SetPoint("LEFT", 3, 0)
		line.text:SetWidth(A.CHAT_W - 14)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false) -- (trop long : coupé en « ... », comme la maquette)
		s.lines[i] = line
	end
	return s
end
function ILL.PaintAlertScreen(s)
	local A = ILL.ALERT
	local say = Z.db.alertChannel == "SAY"
	local me = UnitName("player") or "?"
	local shown = ILL.AlertsShown()
	-- (en haut : l'annonce qu'on vient de tester, comme Z:Announce, sinon la mana faible quand elle est cochée)
	local top = (ILL.alertFlash or shown[1]) and ILL.AlertText(ILL.alertFlash or shown[1]) or ""
	s.top:SetText(top)
	local color = say and A.SAY or A.PARTY
	for i, line in ipairs(s.lines) do
		local kind = shown[i]
		line.flash:SetShown(kind ~= nil and ILL.alertFlash == kind)
		if kind then
			local text = ILL.AlertText(kind)
			line.text:SetText(say and L["[%s] dit : %s"]:format(me, text) or L["[Groupe] [%s] : %s"]:format(me, text))
			line.text:SetTextColor(color[1], color[2], color[3])
			line:Show()
		elseif i == 1 then
			line.text:SetText(L["Aucune annonce cochée"])
			line.text:SetTextColor(A.NONE[1], A.NONE[2], A.NONE[3])
			line:Show()
		else
			line:Hide()
		end
	end
end
ILL.AlertScreenBand = ILL.Make(function()
	return { { kind = "ecran", go = "alertChannel", build = ILL.BuildAlertScreen, paint = ILL.PaintAlertScreen, captionW = 300,
		caption = L[Z.db.alertChannel == "SAY"
			and "En /dire autour de vous, et en bleu en haut de votre écran. Hors instance, le jeu interdit /dire à un addon : l'annonce part dans le groupe."
			or "Dans le canal du groupe ou du raid, et en bleu en haut de votre écran. Seulement en groupe."] } }
end, { "alertChannel", "manaAlert", "regenAlert", "resAlert", "manaThreshold", "regenThreshold", "manaText", "regenText",
	"resText", function() return ILL.alertFlash or "" end }, nil, true)
-- (« Tester » et les textes d'annonce redessinent cette bande : ILL.alertBand, AlertText)
function ILL.AlertScreen(page, width)
	ILL.alertBand = ILL.AlertScreenBand(page, width)
	return ILL.alertBand
end

-- La courbe de ma mana : elle descend sous le seuil (annonce, son), puis remonte jusqu'au seuil de remontée.
-- Points de la maquette : { part du combat (0 à 1), % de mana }.
ILL.CURVE = { W = 420, H = 120, X0 = 34, RIGHT = 10, TOP = 12, SPAN = 90, DASH = 4, GAP = 3, DOT = 8, THICK = 2,
	POINTS = { { 0, 96 }, { 0.18, 70 }, { 0.38, 34 }, { 0.5, 12 }, { 0.56, 11 }, { 0.72, 48 }, { 0.9, 92 }, { 1, 100 } },
	MANA = { 0.169, 0.424, 1 }, LOW = { 0.878, 0.376, 0.31 }, HIGH = { 0.384, 0.878, 0.549 }, MARK = { 1, 0.82, 0 },
	AXIS = { 0.553, 0.561, 0.588 }, TEXT = 10 }
function ILL.CurveX(t) local C = ILL.CURVE return C.X0 + t * (C.W - C.RIGHT - C.X0) end
function ILL.CurveY(p) local C = ILL.CURVE return C.TOP + (100 - p) * C.SPAN / 100 end -- (depuis le haut)
-- Où la courbe passe le seuil, en descendant (down) ou en montant : sa part du combat, ou nil
function ILL.Cross(p, down)
	local P = ILL.CURVE.POINTS
	for i = 2, #P do
		local a, b = P[i - 1], P[i]
		if (down and a[2] >= p and b[2] < p) or (not down and a[2] < p and b[2] >= p) then
			return a[1] + (p - a[2]) / (b[2] - a[2]) * (b[1] - a[1])
		end
	end
end
function ILL.CurveText(parent, color, size)
	local text = UI.Text(parent, size or ILL.CURVE.TEXT)
	text:SetTextColor(color[1], color[2], color[3])
	return text
end
-- Un trait en pointillé d'un bout à l'autre de la courbe, dans un cadre fin qui monte et descend avec son seuil
function ILL.Dashes(parent, color)
	local C = ILL.CURVE
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(C.W - C.RIGHT - C.X0, 1)
	for x = 0, holder:GetWidth() - C.DASH, C.DASH + C.GAP do
		local dash = UI.Tex(holder, "ARTWORK", color[1], color[2], color[3], 1)
		dash:SetSize(C.DASH, 1)
		dash:SetPoint("LEFT", x, 0)
	end
	return holder
end
function ILL.CurveDot(parent, color)
	local dot = CreateFrame("Frame", nil, parent)
	dot:SetSize(ILL.CURVE.DOT, ILL.CURVE.DOT)
	dot.edge = UI.Tex(dot, "ARTWORK", 0, 0, 0, 1)
	dot.edge:SetAllPoints()
	dot.fill = UI.Tex(dot, "OVERLAY", color[1], color[2], color[3], 1)
	dot.fill:SetPoint("TOPLEFT", 1, -1)
	dot.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	local mask = dot:CreateMaskTexture()
	mask:SetTexture(ILL.ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints()
	dot.edge:AddMaskTexture(mask)
	dot.fill:AddMaskTexture(mask)
	dot.label = ILL.CurveText(parent, color)
	dot.label:SetPoint("BOTTOM", dot, "TOP", 0, 2)
	return dot
end
function ILL.BuildCurve(f)
	local C = ILL.CURVE
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(C.W, C.H)
	art.full = ILL.CurveText(art, C.AXIS)
	art.full:SetPoint("LEFT", art, "TOPLEFT", 0, -ILL.CurveY(100))
	art.full:SetText("100" .. UI.NBSP .. "%")
	art.empty = ILL.CurveText(art, C.AXIS)
	art.empty:SetPoint("LEFT", art, "TOPLEFT", 0, -ILL.CurveY(0))
	art.empty:SetText("0" .. UI.NBSP .. "%")
	art.low, art.high = ILL.Dashes(art, C.LOW), ILL.Dashes(art, C.HIGH)
	art.lowText = ILL.CurveText(art, C.LOW)
	art.lowText:SetPoint("TOPRIGHT", art.low, "BOTTOMRIGHT", 0, -2)
	art.highText = ILL.CurveText(art, C.HIGH)
	art.highText:SetPoint("BOTTOM", art.high, "TOPLEFT", 0.55 * art.high:GetWidth(), 2)
	-- la courbe : des traits du jeu (CreateLine) d'un point au suivant ; sans eux, un point bleu à chaque sommet
	local P = C.POINTS
	for i = 1, #P do
		local x, y = ILL.CurveX(P[i][1]), -ILL.CurveY(P[i][2])
		if art.CreateLine and i > 1 then
			local line = art:CreateLine(nil, "ARTWORK", nil, 2)
			line:SetColorTexture(C.MANA[1], C.MANA[2], C.MANA[3], 1)
			line:SetThickness(C.THICK)
			line:SetStartPoint("TOPLEFT", art, ILL.CurveX(P[i - 1][1]), -ILL.CurveY(P[i - 1][2]))
			line:SetEndPoint("TOPLEFT", art, x, y)
		elseif not art.CreateLine then
			local point = UI.Tex(art, "ARTWORK", C.MANA[1], C.MANA[2], C.MANA[3], 1)
			point:SetSize(3, 3)
			point:SetPoint("CENTER", art, "TOPLEFT", x, y)
		end
	end
	art.lowDot, art.highDot = ILL.CurveDot(art, C.MARK), ILL.CurveDot(art, C.HIGH)
	art.lowDot:SetFrameLevel(art:GetFrameLevel() + 2)
	art.highDot:SetFrameLevel(art:GetFrameLevel() + 2)
	return art
end
function ILL.PaintCurve(art)
	local db = Z.db
	local low, high = db.manaThreshold, ILL.RegenAt()
	art.low:ClearAllPoints()
	art.low:SetPoint("LEFT", art, "TOPLEFT", ILL.CURVE.X0, -ILL.CurveY(low))
	art.high:ClearAllPoints()
	art.high:SetPoint("LEFT", art, "TOPLEFT", ILL.CURVE.X0, -ILL.CurveY(high))
	art.lowText:SetText(L["mana faible %d %%"]:format(low))
	art.highText:SetText(L["remontée %d %%"]:format(high)
		.. (high > db.regenThreshold and L[" (10 points au-dessus au moins)"] or ""))
	local said = {}
	if db.manaAlert then said[#said + 1] = L["annonce"] end
	if db.soundMana then said[#said + 1] = L["son"] end
	-- un point où la courbe passe le seuil, et ce qui part (nil : la courbe ne descend pas si bas)
	local function Mark(dot, p, down, text)
		local t = ILL.Cross(p, down)
		dot:SetShown(t ~= nil)
		dot.label:SetShown(t ~= nil)
		if not t then return end
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", art, "TOPLEFT", ILL.CurveX(t), -ILL.CurveY(p))
		dot.label:SetText(text)
	end
	Mark(art.lowDot, low, true, #said > 0 and table.concat(said, " + ") or L["rien"])
	Mark(art.highDot, high, false, L[db.regenAlert and "annonce" or "rien"])
end
ILL.ManaCurve = ILL.Make(function()
	return { { kind = "courbe", go = "manaThreshold", build = ILL.BuildCurve, paint = ILL.PaintCurve, captionW = 300,
		caption = ILL.NoMana() and L["Votre classe n'a pas de mana : rien ne part."]
			or L["Votre mana pendant un combat : ce qui part, et quand. Une annonce de mana faible toutes les 30 secondes au plus."] } }
end, { "manaThreshold", "regenThreshold", "manaAlert", "soundMana", "regenAlert" }, nil, true)

-- Signaux de ma mana : un petit écran à 12 % de mana, avec le liseré du seuil choisi, et ma case (ma classe, mon nom,
-- ma barre de mana si elle est montrée) avec le trait des 5 secondes à sa vraie place, puis la même pendant une
-- incantation, avec le coût du sort
ILL.SIGNAL = { W = 240, H = 100, MANA = 12, EDGE_K = 0.55, CELL_W = 150, CELL_H = 50, MY_MANA = 46, COST = 380, COST_MAX = 2700, LOOP_PAUSE = 1 }
function ILL.BuildEdgeScreen(f)
	local S, A, E = ILL.SIGNAL, ILL.ALERT, Z.MANA_EDGE
	local s = CreateFrame("Frame", nil, f)
	s:SetSize(S.W, S.H)
	s.bg = UI.Tex(s, "BACKGROUND", A.BG[1], A.BG[2], A.BG[3], 1)
	s.bg:SetAllPoints()
	s.edge = UI.Border(s, 1)
	s.edge:SetColor(A.EDGE[1], A.EDGE[2], A.EDGE[3], 1)
	-- le liseré de Mana.lua, à l'échelle du petit écran : quatre bandes en dégradé, du bord vers l'intérieur
	s.glow = CreateFrame("Frame", nil, s)
	s.glow:SetAllPoints()
	local r, g, b = E.COLOR[1], E.COLOR[2], E.COLOR[3]
	local full, none = CreateColor(r, g, b, E.ALPHA), CreateColor(r, g, b, 0)
	local size = math.floor(E.SIZE * S.EDGE_K + 0.5)
	local function Side(point1, point2, orientation, from, to, horizontal)
		local t = s.glow:CreateTexture(nil, "ARTWORK")
		t:SetColorTexture(1, 1, 1, 1)
		t:SetPoint(point1)
		t:SetPoint(point2)
		if horizontal then t:SetWidth(size) else t:SetHeight(size) end
		t:SetGradient(orientation, from, to)
	end
	Side("TOPLEFT", "TOPRIGHT", "VERTICAL", none, full)
	Side("BOTTOMLEFT", "BOTTOMRIGHT", "VERTICAL", full, none)
	Side("TOPLEFT", "BOTTOMLEFT", "HORIZONTAL", full, none, true)
	Side("TOPRIGHT", "BOTTOMRIGHT", "HORIZONTAL", none, full, true)
	s.text = ILL.CurveText(s, ILL.CURVE.AXIS, 10.5)
	s.text:SetPoint("CENTER")
	s.text:SetText(L["votre écran, mana à %d %%"]:format(S.MANA))
	return s
end
function ILL.PaintEdgeScreen(s)
	-- opacité comme la courbe du jeu (Mana.lua) : pleine à mana vide, nulle au seuil et au-dessus
	local at = tonumber(Z.db.manaEdge) or 0
	s.glow:SetAlpha(at > ILL.SIGNAL.MANA and 1 - ILL.SIGNAL.MANA / at or 0)
end
function ILL.BuildMyCell(f)
	local art = CreateFrame("Frame", nil, f)
	art.cell = Z.FakeCell(art)
	art.cell:SetPoint("TOPLEFT")
	-- le trait se vide en boucle (5 secondes, puis une pause) seulement quand on le voit
	art.Loop = function()
		if not art.loop then return end
		if art.on and not UI.Calm() then
			if not art.loop:IsPlaying() then art.loop:Play() end
		else
			art.loop:Stop() -- (fixe : le trait entier)
		end
	end
	art:SetScript("OnShow", art.Loop)
	art:SetScript("OnHide", function(self) if self.loop then self.loop:Stop() end end)
	return art
end
function ILL.PlaceMyCell(art)
	local S = ILL.SIGNAL
	local cellW, cellH = Z.CellSize()
	local side = Z.SideRoom(cellW, cellH) -- (icônes hors de la case comprises)
	local k = math.min(S.CELL_W / (cellW + side), S.CELL_H / cellH)
	art.cell:SetScale(k)
	Z.DrawFakeCell(art.cell, 2, false, cellW, cellH, nil, Z.FakePose({ class = Z.class or Z.PreviewMember(2), health = 88,
		role = "HEALER", mana = S.MY_MANA, name = UnitName("player") }))
	art:SetSize((cellW + side) * k, cellH * k)
end
-- Ma case pendant une incantation : la part que le sort va prendre, sur ma barre de mana ou en chiffres (Z.PaintManaCost)
function ILL.PaintMyCost(art)
	Z.CellNeeds(art.cell, true) -- (le pourcentage de mana au-dessus du coût du sort, comme sur une vraie case)
	ILL.PlaceMyCell(art)
	Z.PaintManaCost(art.cell, art.cell.powerShown and Z.ManaCostSeen() and ILL.SIGNAL.COST or nil, ILL.SIGNAL.COST_MAX)
end
function ILL.PaintMyCell(art)
	local S, db = ILL.SIGNAL, Z.db
	ILL.PlaceMyCell(art)
	local line = Z.FiveSecondLine(art.cell) -- (au-dessus de la barre de mana, sinon au bas de la vie)
	if not art.loop then
		art.loop = line:CreateAnimationGroup()
		local drain = art.loop:CreateAnimation("Scale")
		if drain.SetScaleFrom then
			drain:SetScaleFrom(1, 1)
			drain:SetScaleTo(0.001, 1)
		end
		if drain.SetOrigin then drain:SetOrigin("LEFT", 0, 0) end
		drain:SetDuration(Z.FIVE_SECONDS)
		if drain.SetEndDelay then drain:SetEndDelay(S.LOOP_PAUSE) end
		art.loop:SetLooping("REPEAT")
	end
	art.on = db.fiveSecondRule and not ILL.NoMana()
	line:SetShown(art.on)
	if art:IsVisible() then art.Loop() end
end
ILL.Signals = ILL.Make(function()
	local db = Z.db
	local at = tonumber(db.manaEdge) or 0
	local five = db.fiveSecondRule and not ILL.NoMana()
	return {
		{ kind = "lisere", go = "manaEdge", build = ILL.BuildEdgeScreen, paint = ILL.PaintEdgeScreen, captionW = 200,
			caption = at > 0 and L["Liseré au bord de l'écran sous %d %%, plus net à mesure que la mana baisse"]:format(at)
				or L["Pas de liseré"] },
		{ br = true, kind = "ma case", go = "fiveSecondRule", build = ILL.BuildMyCell, paint = ILL.PaintMyCell, captionW = 170,
			caption = L[five and "Après un sort : un trait se vide en 5 secondes, puis la mana remonte"
				or "Règle des 5 secondes non montrée"] },
		{ kind = "mon sort", go = "manaCost", build = ILL.BuildMyCell, paint = ILL.PaintMyCost, captionW = 170,
			caption = L[Z.ManaCostSeen() and "Pendant l'incantation : la mana que le sort va prendre"
				or "Coût du sort non montré"] },
	}, 18
end, { "manaEdge", "fiveSecondRule", "reduceMotion",
	function() return tostring(Z.ManaCostSeen()) end, ILL.LookState })

----------------------------------------------------------------------------------------------------
-- Profils et partage (10k1, maquette illAuto, illPresets, illSync, illOffer). Des exemples, rien n'est envoyé :
--   soirée : quatre étapes (seul, donjon, raid, champ de bataille), le profil que vos vraies règles donnent à chacune
--   (Z:WantedProfile, comme le changement automatique) ; un clic sur une étape écrit dessous le message du jeu ;
--   profils prêts : une vraie case à la taille que chacun donne dans votre forme (Z.PresetValues), un clic l'applique ;
--   entre joueurs : votre groupe et la version de Lyorune de chacun (un faux groupe seul), ce que la
--   synchronisation fait passer, et l'avis d'une version plus récente ;
--   proposition : la fenêtre qu'ouvre une configuration proposée (Comm.lua, Ask), Importer éteint 2 secondes.
----------------------------------------------------------------------------------------------------
ILL.SAY = { W = 448, TEXT = 10.5, NONE = { 0.604, 0.604, 0.604 } }
-- Une ligne de la discussion, sur toute la largeur de la bande (text : déjà en couleurs ; muted : en gris)
function ILL.BuildSay(f)
	local c = CreateFrame("Frame", nil, f)
	c.bg = UI.Tex(c, "BACKGROUND", 0, 0, 0, 0.5)
	c.bg:SetAllPoints()
	c.edge = UI.Border(c, 1)
	c.edge:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	c.text = UI.Text(c, ILL.SAY.TEXT)
	c.text:SetPoint("TOPLEFT", 8, -6)
	c.text:SetJustifyH("LEFT")
	c.text:SetSpacing(2)
	c.text:SetWidth(ILL.SAY.W - 16)
	c.rows = { c.text }
	return c
end
-- (width : une ligne plus étroite, à côté d'un autre dessin, sans passer à la ligne de la bande)
-- (text : un texte, ou une liste de lignes { texte, police }, chacune dans la police de sa langue)
function ILL.SayFig(kind, go, text, muted, width)
	local w = width or ILL.SAY.W
	return { kind = kind, go = go, br = not width, build = ILL.BuildSay, captionW = w, paint = function(c)
		local rows, y = type(text) == "table" and text or { { text } }, 6
		for i = 1, math.max(#rows, #c.rows) do
			local row, line = rows[i], c.rows[i]
			if row then
				if not line then
					line = UI.Text(c, ILL.SAY.TEXT)
					line:SetPoint("TOPLEFT", 8, -y)
					line:SetJustifyH("LEFT")
					line:SetSpacing(2)
					c.rows[i] = line
				end
				line:SetWidth(w - 16)
				line:SetFont(row[2] or UI.Font(), ILL.SAY.TEXT, "")
				line:SetText(row[1])
				if muted then line:SetTextColor(ILL.SAY.NONE[1], ILL.SAY.NONE[2], ILL.SAY.NONE[3])
				else line:SetTextColor(1, 1, 1) end
				line:SetPoint("TOPLEFT", 8, -y) -- (même ancre : le jeu la déplace)
				y = y + math.ceil(line:GetStringHeight()) + 2
			end
			line:SetShown(row ~= nil)
		end
		c:SetSize(w, y + 4)
	end }
end
ILL.LYO = "|cff33dd88Lyorune|r : " -- (comme Z:Print)

-- Un rond : bord noir, fond de la couleur donnée (masque rond du jeu)
function ILL.Round(parent, size)
	local dot = CreateFrame("Frame", nil, parent)
	dot:SetSize(size, size)
	-- (couleurs posées par SetColorTexture, sommets blancs : une couleur de sommet les multiplierait)
	dot.edge = UI.Tex(dot, "ARTWORK")
	dot.edge:SetColorTexture(0, 0, 0, 1)
	dot.edge:SetAllPoints()
	dot.fill = UI.Tex(dot, "ARTWORK")
	dot.fill:SetDrawLayer("ARTWORK", 1)
	dot.fill:SetPoint("TOPLEFT", 1, -1)
	dot.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	-- un masque rond chacun : le remplissage, plus petit d'un pixel, laisse voir le bord tout autour
	for _, tex in ipairs({ dot.edge, dot.fill }) do
		local mask = dot:CreateMaskTexture()
		mask:SetTexture(ILL.ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(tex)
		tex:AddMaskTexture(mask)
	end
	return dot
end

-- Une soirée (maquette .tl6) : une colonne par étape, reliées par un trait ; l'étape choisie a son rond en or
ILL.AUTO = { STEP_W = 112, DOT = 13, LINE = { 0.227, 0.235, 0.259 }, DOT_BG = { 0.165, 0.173, 0.192 },
	DOT_EDGE = { 0.42, 0.435, 0.471 }, ON = { 1, 0.82, 0 }, WORD = { 0.784, 0.784, 0.784 }, NAME = { 0.941, 0.941, 0.941 },
	STEPS = { { "Seul", "5" }, { "Donjon à 5", "5" }, { "Raid de 20", "20" }, { "Champ de bataille", "20", "BG", 15 } } } -- (15 par camp : groupe de 20, ligne BG15)
ILL.autoStep = 1
-- Le profil en cours à chaque étape : celui d'avant, ou celui que vos règles donnent à cette situation
function ILL.AutoSteps()
	local on, now, list = Z.db.autoProfile, Z.db.activeProfile ~= "" and Z.db.activeProfile or nil, {}
	for i, step in ipairs(ILL.AUTO.STEPS) do
		local wanted = Z:WantedProfile(step[2], step[3], step[4])
		list[i] = { wanted = wanted, before = now }
		if on and wanted then now = wanted end
		list[i].now = now
	end
	return list
end
function ILL.AutoState()
	local parts = { Z.db.activeProfile, ILL.autoStep, Z:SpecGroup(), tostring(Z.db.bgSizes) } -- (bgSizes : l'étiquette de la ligne)
	for _, step in ipairs(ILL.AutoSteps()) do parts[#parts + 1] = tostring(step.wanted) end
	return table.concat(parts, "|")
end
function ILL.BuildEvening(f)
	local A = ILL.AUTO
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(#A.STEPS * A.STEP_W, 46)
	art.steps = {}
	for i, step in ipairs(A.STEPS) do
		local s = CreateFrame("Button", nil, art)
		s:SetSize(A.STEP_W, 46)
		s:SetPoint("TOPLEFT", (i - 1) * A.STEP_W, 0)
		s.line = UI.Tex(s, "BACKGROUND", A.LINE[1], A.LINE[2], A.LINE[3], 1)
		s.line:SetHeight(1)
		s.line:SetPoint("TOPLEFT", i == 1 and A.STEP_W / 2 or 0, -8)
		s.line:SetPoint("TOPRIGHT", i == #A.STEPS and -A.STEP_W / 2 or 0, -8)
		s.dot = ILL.Round(s, A.DOT)
		s.dot:SetPoint("TOP", 0, -2)
		s.word = UI.Text(s, 10.5)
		s.word:SetPoint("TOP", s.dot, "BOTTOM", 0, -4)
		s.word:SetTextColor(A.WORD[1], A.WORD[2], A.WORD[3])
		s.word:SetText(L[step[1]])
		s.name = UI.Text(s, 11)
		s.name:SetPoint("TOP", s.word, "BOTTOM", 0, -3)
		s.name:SetWidth(A.STEP_W - 6)
		s.name:SetWordWrap(false)
		s.hover = UI.Tex(s, "BACKGROUND", 1, 1, 1, 0.05)
		s.hover:SetAllPoints()
		s.hover:Hide()
		s:SetScript("OnEnter", function(self) self.hover:Show() end)
		s:SetScript("OnLeave", function(self) self.hover:Hide() end)
		s:SetScript("OnClick", function()
			PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
			ILL.autoStep = i
			if ILL.autoBand then ILL.autoBand.Changed() end
		end)
		Explain(s, L["Profils automatiques"], "Une soirée : cliquez une étape pour lire ce que Lyorune fait en y arrivant. Le profil sous chaque étape est celui de vos règles, pour votre spécialisation.")
		art.steps[i] = s
	end
	return art
end
function ILL.PaintEvening(art, steps)
	local A, on = ILL.AUTO, Z.db.autoProfile
	for i, step in ipairs(steps) do
		local s, chosen = art.steps[i], i == ILL.autoStep
		s.dot.fill:SetColorTexture(unpack(chosen and A.ON or A.DOT_BG))
		s.dot.edge:SetColorTexture(unpack(chosen and { 0, 0, 0 } or A.DOT_EDGE))
		s.name:SetText(step.now or L["aucun"])
		local color = on and A.NAME or A.WORD -- (coupé : en gris, les réglages du moment restent)
		s.name:SetTextColor(color[1], color[2], color[3], on and 1 or 0.75)
	end
end
-- Ce que Lyorune écrit en arrivant à l'étape choisie (le message de Z:CheckAutoProfile)
function ILL.EveningLine(steps)
	local step = ILL.AUTO.STEPS[ILL.autoStep]
	local at = steps[ILL.autoStep]
	if not Z.db.autoProfile then return L["Changement automatique coupé : les réglages du moment restent."], true end
	if at.wanted and at.wanted ~= at.before then
		return ILL.LYO .. L["profil « %s » appliqué (%s)."]:format(at.wanted, Z.SituationLabel(Z.BattleRow(step[3], step[4]) or step[2]))
	end
	return L[at.wanted and "Rien ne change : ce profil est déjà en cours." or "Rien ne change : aucun profil choisi pour ce cas."], true
end
ILL.AutoBand = ILL.Make(function()
	local steps = ILL.AutoSteps() -- (une fois par dessin : la frise et sa ligne)
	return {
		{ kind = "soiree", build = ILL.BuildEvening, paint = function(art) ILL.PaintEvening(art, steps) end, captionW = 300,
			caption = L["Une soirée : cliquez une étape. En combat, le changement attend la fin du combat."] },
		ILL.SayFig("message", "autoProfile", ILL.EveningLine(steps)),
	}, 10
end, { "autoProfile", ILL.AutoState })
function ILL.Auto(page, width)
	ILL.autoBand = ILL.AutoBand(page, width)
	return ILL.autoBand
end

-- Profils prêts à l'emploi (maquette .ps6) : une vraie case à la taille que donne chaque profil dans votre forme ;
-- un clic l'applique (Z:ApplyPreset), le dernier appliqué est cerclé d'or
ILL.READY = { CAPTION_W = 210, GOLD = { 0.902, 0.753, 0.416 }, HOVER = { 0.227, 0.235, 0.259 }, PAD = 6,
	HELP = "Un clic : vos cases prennent cette taille, dans leur forme. Le reste de vos réglages ne change pas.",
	HELP_FIT = "Un clic : les plus petites cases de votre forme où 3 de vos soins et 2 affaiblissements gardent des icônes de 16 px, pour un raid de 40. Le reste de vos réglages ne change pas." }
function ILL.ReadyCaption(id, name)
	local v = Z.PresetValues(id)
	return "|cfff0f0f0" .. L[name] .. "|r" .. L[" : %d × %d, espacement %d"]:format(v.width, v.height, v.spacing)
		.. (v.hotCount and L[", %d soins, %d affaiblissements"]:format(v.hotCount, v.debuffCount) or "")
		.. (v.autoShrink and L[", réduites en grand raid"] or "")
		.. (v.unreadable and L[" (aucune taille ne garde 16 px : taille de la forme)"] or "")
end
function ILL.ReadyFig(preset, index)
	local R, id = ILL.READY, preset[1]
	return { kind = "pret" .. index, br = index == 3, captionW = R.CAPTION_W, caption = ILL.ReadyCaption(id, preset[2]),
		build = function(f)
			local b = CreateFrame("Button", nil, f)
			b.cells = CreateFrame("Frame", nil, b)
			b.cells:SetPoint("CENTER")
			b.edge = UI.Border(b, 1)
			b:SetScript("OnEnter", function(self) self.hover = true ILL.ReadyEdge(self) end)
			b:SetScript("OnLeave", function(self) self.hover = false ILL.ReadyEdge(self) end)
			b:SetScript("OnClick", function()
				PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
				Z:ApplyPreset(id)
				RefreshShownPages()
			end)
			Explain(b, L[preset[2]], preset[3].fit and R.HELP_FIT or R.HELP)
			return b
		end,
		paint = function(b)
			local v = Z.PresetValues(id)
			b.id = id
			local w, h = ILL.PaintCells(b.cells, { { class = "WARRIOR", w = v.width, h = v.height,
				with = { width = v.width, height = v.height, fontSize = v.fontSize, powerHeight = v.powerHeight,
					hotCount = v.hotCount, debuffCount = v.debuffCount } } })
			b.cells:SetSize(w, h)
			b:SetSize(w + 2 * R.PAD, h + 2 * R.PAD)
			ILL.ReadyEdge(b)
		end }
end
-- Le profil prêt appliqué en dernier, tant que les cases ont encore ses tailles (un profil chargé, un import ou une
-- remise à zéro les change : plus rien n'est dit appliqué)
function ILL.PresetShown()
	local v = Z.presetLast and Z.PresetValues(Z.presetLast)
	if v and Z.db.width == v.width and Z.db.height == v.height and Z.db.spacing == v.spacing then return Z.presetLast end
end
function ILL.ReadyEdge(b)
	local R = ILL.READY
	local color = ILL.PresetShown() == b.id and R.GOLD or b.hover and R.HOVER
	b.edge:SetColor(color and color[1] or 0, color and color[2] or 0, color and color[3] or 0, color and 1 or 0)
end
ILL.ReadyKeys = ILL.LookKeys()
ILL.ReadyKeys[#ILL.ReadyKeys + 1] = function() return tostring((ILL.PresetShown())) end -- (rien : « nil »)
ILL.Ready = ILL.Make(function()
	local figs = {}
	for i, preset in ipairs(Z.presets) do figs[i] = ILL.ReadyFig(preset, i) end
	return figs, 24
end, ILL.ReadyKeys)

-- Entre joueurs (maquette .gp6, .ln6) : vous et quatre joueurs du groupe, un rond à la couleur de la classe, la rune
-- de Lyorune pour qui l'a, et sa version (en or : plus récente que la vôtre) ; seul, un faux groupe en exemple
ILL.SYNC = { DOT = 30, PLAYER_W = 80, GAP = 8, SHOWN = 5, LIST_W = 470, LIST_ROW = 16, GREEN = { 0.384, 0.878, 0.549 },
	OFF = { 0.227, 0.235, 0.259 }, TEXT = { 0.816, 0.816, 0.816 }, DIM = { 0.541, 0.541, 0.541 }, NAME = { 0.91, 0.91, 0.91 },
	VERSION = { 0.604, 0.604, 0.604 }, NEW = { 1, 0.82, 0 },
	WHAT = { "Qui a Lyorune dans le groupe", "Qui relève qui, sur la case du mort", "La répartition des soigneurs du chef",
		"Bénédictions, répartition des buffs", "Les recharges des gros sorts", "Une configuration proposée" } }
-- Une version plus récente que la mienne ? (« 1.66.0 » contre « 1.65.4 », nombre par nombre)
function ILL.Newer(version)
	if not version then return false end
	local a, b = { tostring(version):match("^(%d+)%.(%d+)%.?(%d*)") }, { tostring(Z.version):match("^(%d+)%.(%d+)%.?(%d*)") }
	for i = 1, 3 do
		local x, y = tonumber(a[i]) or 0, tonumber(b[i]) or 0
		if x ~= y then return x > y end
	end
	return false
end
-- La version qui suivrait la mienne (exemple du faux groupe et de l'avis)
function ILL.NextVersion()
	local major, minor = tostring(Z.version):match("^(%d+)%.(%d+)")
	return major and (major .. "." .. (tonumber(minor) + 1) .. ".0") or Z.version
end
function ILL.SyncGroup()
	local me = { name = UnitName("player") or "?", class = Z.class, version = Z.version, me = true }
	local list = { me }
	if not IsInGroup() then -- exemple : le faux groupe du mode test
		local later = ILL.NextVersion()
		for i, version in ipairs({ later, later, Z.version, false }) do
			local class, _, name = Z.PreviewMember(i + 1)
			list[#list + 1] = { name = name, class = class, version = version or nil }
		end
		return list, true
	end
	local versions = {}
	for _, entry in ipairs(Z:SyncMembers()) do versions[(entry.name or ""):match("^[^%-]+") or ""] = entry.version end
	local raid = IsInRaid()
	for i = 1, raid and 40 or 4 do
		if #list >= ILL.SYNC.SHOWN then break end
		local unit = (raid and "raid" or "party") .. i
		local name = UnitExists(unit) and UnitName(unit) -- (en raid, ma propre ligne est passée par son nom)
		if name and not Z.IsSecret(name) and name ~= me.name then
			list[#list + 1] = { name = name, class = select(2, UnitClass(unit)), version = versions[name:match("^[^%-]+")] }
		end
	end
	return list, false
end
function ILL.SyncState()
	local parts = {}
	for _, p in ipairs((ILL.SyncGroup())) do parts[#parts + 1] = p.name .. ":" .. tostring(p.version) end
	return table.concat(parts, ",")
end
function ILL.BuildSync(f)
	local S = ILL.SYNC
	local art = CreateFrame("Frame", nil, f)
	art.players, art.what = {}, {}
	for i = 1, S.SHOWN do
		local p = CreateFrame("Frame", nil, art)
		p:SetSize(S.PLAYER_W, S.DOT + 30)
		p.dot = ILL.Round(p, S.DOT)
		p.dot:SetPoint("TOP")
		p.rune = UI.Rune(p.dot, "OVERLAY", ILL.PROFILE.RUNE, 14)
		p.rune:SetVertexColor(0, 0, 0, 1)
		p.rune:SetPoint("CENTER")
		p.name = UI.Text(p, 11)
		p.name:SetPoint("TOP", p.dot, "BOTTOM", 0, -3)
		p.name:SetTextColor(S.NAME[1], S.NAME[2], S.NAME[3])
		p.name:SetWidth(S.PLAYER_W)
		p.name:SetWordWrap(false)
		p.version = UI.Text(p, 10.5)
		p.version:SetPoint("TOP", p.name, "BOTTOM", 0, -2)
		p.version:SetWidth(S.PLAYER_W)
		p.version:SetWordWrap(false)
		art.players[i] = p
	end
	for i, text in ipairs(S.WHAT) do
		local line = CreateFrame("Frame", nil, art)
		line:SetSize(S.LIST_W / 2 - 9, S.LIST_ROW)
		line.dot = ILL.Round(line, 7)
		line.dot.edge:Hide()
		line.dot:SetPoint("LEFT", 0, 0)
		line.text = UI.Text(line, 11)
		line.text:SetPoint("LEFT", 14, 0)
		line.text:SetJustifyH("LEFT")
		line.text:SetText(L[text])
		line:SetPoint("TOPLEFT", ((i - 1) % 2) * (S.LIST_W / 2 + 9), -(S.DOT + 40 + math.floor((i - 1) / 2) * S.LIST_ROW))
		art.what[i] = line
	end
	return art
end
function ILL.PaintSync(art)
	local S, on = ILL.SYNC, Z.db.syncEnabled
	local list = ILL.SyncGroup()
	local count = #list
	local left = math.floor((S.LIST_W - (count * S.PLAYER_W + (count - 1) * S.GAP)) / 2)
	for i, p in ipairs(art.players) do
		local who = list[i]
		p:SetShown(who ~= nil)
		if who then
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", left + (i - 1) * (S.PLAYER_W + S.GAP), 0)
			local r, g, b = Z.ClassColor(who.class)
			p.dot.fill:SetColorTexture(r, g, b, 1)
			p.dot:SetAlpha(who.version and 1 or 0.45)
			p.rune:SetShown(who.version ~= nil)
			p.name:SetText(who.name)
			local text = who.me and L["vous, %s"]:format(who.version) or not who.version and L["sans Lyorune"]
				or on and who.version or "?"
			local color = on and not who.me and ILL.Newer(who.version) and S.NEW or S.VERSION
			p.version:SetText(text)
			p.version:SetTextColor(color[1], color[2], color[3])
			p.newer = color == S.NEW
		end
	end
	for _, line in ipairs(art.what) do
		local dot, text = on and S.GREEN or S.OFF, on and S.TEXT or S.DIM
		line.dot.fill:SetColorTexture(dot[1], dot[2], dot[3], 1)
		line.text:SetTextColor(text[1], text[2], text[3])
	end
	art:SetSize(S.LIST_W, S.DOT + 40 + math.ceil(#S.WHAT / 2) * S.LIST_ROW)
end
-- L'avis d'une version plus récente, comme Comm.lua l'écrit (exemple : la version qui suivrait la vôtre)
function ILL.NoticeLine()
	local db = Z.db
	if not db.syncEnabled then return L["Synchronisation coupée : rien ne part, rien n'est lu."], true end
	if not db.versionNotice then return L["Pas d'avis de nouvelle version."], true end
	local later = ILL.NextVersion()
	return ILL.LYO .. L["Lyorune %s est sortie (vous avez %s). Ce qu'elle apporte : github.com/BellaHealFr/Lyorune/releases/tag/v%s (seule source officielle). Après la mise à jour, les nouveautés détaillent chaque changement en jeu."]:format(later, Z.version, later)
end
ILL.SyncBand = ILL.Make(function()
	local on = Z.db.syncEnabled
	return {
		{ kind = "groupe", go = "syncEnabled", build = ILL.BuildSync, paint = ILL.PaintSync, captionW = 300,
			caption = L[on and "Messages invisibles entre ceux qui ont Lyorune ; pendant un combat de boss ou un match JcJ, ils attendent la fin"
				or "Coupée : Lyorune ne voit plus qui l'a, ni ce que font les autres"] },
		ILL.SayFig("avis", "versionNotice", ILL.NoticeLine()),
	}, 10
end, { "syncEnabled", "versionNotice", ILL.SyncState })
-- (le groupe change, ou un joueur annonce sa version, page ouverte : la bande suit ; Comm.lua, Z.RefreshSyncWho)
function ILL.Sync(page, width)
	local band = ILL.SyncBand(page, width)
	Z.RefreshSyncWho = function() if band:IsVisible() then band.Changed() end end
	Z:OnRosterSettled(Z.RefreshSyncWho)
	return band
end

-- Une configuration proposée (maquette .pr6) : la vraie phrase de la fenêtre, Refuser, et Importer encore éteint ;
-- sans « Accepter les configurations », la fenêtre ne s'ouvre pas (pâle, sans boutons)
ILL.OFFER = { W = 300, BG = { 0.071, 0.075, 0.086 }, EDGE = { 0.227, 0.235, 0.259 }, BUTTON = { 0.29, 0.302, 0.333 },
	TEXT = { 0.91, 0.91, 0.91 }, WAIT = { 0.541, 0.541, 0.541 } }
function ILL.BuildOffer(f)
	local O = ILL.OFFER
	local w = CreateFrame("Frame", nil, f)
	w.bg = UI.Tex(w, "BACKGROUND", O.BG[1], O.BG[2], O.BG[3], 1)
	w.bg:SetAllPoints()
	w.edge = UI.Border(w, 1)
	w.edge:SetColor(O.EDGE[1], O.EDGE[2], O.EDGE[3], 1)
	w.text = UI.Text(w, 11)
	w.text:SetPoint("TOPLEFT", 12, -10)
	w.text:SetWidth(O.W - 24)
	w.text:SetJustifyH("LEFT")
	w.text:SetSpacing(2)
	w.text:SetTextColor(O.TEXT[1], O.TEXT[2], O.TEXT[3])
	w.buttons = {}
	for i, word in ipairs({ "Importer", "Refuser" }) do -- (de droite à gauche)
		local b = CreateFrame("Frame", nil, w)
		b.edge = UI.Border(b, 1)
		b.edge:SetColor(O.BUTTON[1], O.BUTTON[2], O.BUTTON[3], 1)
		b.label = UI.Text(b, 10.5)
		b.label:SetPoint("CENTER")
		b.label:SetText(L[word])
		local color = i == 1 and O.WAIT or O.TEXT
		b.label:SetTextColor(color[1], color[2], color[3])
		b:SetSize(math.ceil(b.label:GetStringWidth()) + 24, 20)
		if i == 1 then b:SetPoint("BOTTOMRIGHT", -12, 10) else b:SetPoint("RIGHT", w.buttons[1], "LEFT", -6, 0) end
		w.buttons[i] = b
	end
	return w
end
function ILL.PaintOffer(w)
	local on = Z.db.syncEnabled and Z.db.acceptConfigs
	local who = select(3, Z.PreviewMember(1))
	w.text:SetText(on and L["%s vous propose sa configuration Lyorune (apparence, clics, alertes). Votre configuration actuelle sera remplacée."]:format(who)
		or L["%s vous propose sa configuration..."]:format(who))
	for _, b in ipairs(w.buttons) do b:SetShown(on) end
	w:SetAlpha(on and 1 or 0.35)
	w:SetSize(ILL.OFFER.W, math.ceil(w.text:GetStringHeight()) + (on and 50 or 20))
end
ILL.Offer = ILL.Make(function()
	local on = Z.db.syncEnabled and Z.db.acceptConfigs
	return { { kind = "proposition", go = "acceptConfigs", build = ILL.BuildOffer, paint = ILL.PaintOffer, captionW = 300,
		caption = L[on and "Rien sans votre accord : Importer s'allume après 2 secondes" or "Ignorée : aucune fenêtre ne s'ouvre"] } }
end, { "syncEnabled", "acceptConfigs" })

----------------------------------------------------------------------------------------------------
-- Général et aide, onglet Réglages (10k2a, maquette htmlGeneral) : la langue en vignettes et la mini-carte dessinée
-- à côté ; les thèmes des fenêtres en vignettes, le logo et une fenêtre miniatures qui suivent effets, animations
-- réduites et runes ; l'animation du logo en vignettes ; la frise des performances
----------------------------------------------------------------------------------------------------
ILL.GENERAL = {
	DARK = { 0.110, 0.114, 0.129 }, -- fond des petites barres (maquette #1c1d21)
	GREEN = { 0.384, 0.878, 0.549 }, GOLD = { 1, 0.82, 0 }, GEM = { 0.290, 0.302, 0.333 },
	-- Mini-carte (maquette .mm6) : anneau, terre, chemin, le joueur au centre, le bouton de Lyorune à sa vraie place
	MAP = { W = 170, ART = 96, RING = 86, LAND = 76, RING_RGB = { 0.541, 0.478, 0.322 }, LAND_RGB = { 0.141, 0.188, 0.118 },
		PATH_RGB = { 0.239, 0.310, 0.192 }, BUTTON = 20, BUTTON_K = 20 / 31 },
	-- Fenêtre miniature (maquette .mw6) et logo (maquette .lg6, médaillon de 44 pixels : le logo de 26 agrandi)
	WIN = { W = 240, H = 110, SIDE = 56, HEAD = 18, SWEEP = 60, SWEEP_TIME = 3.5, RUNE = 9, RUNES = { 19, 24, 22, 5, 2, 10, 17 } },
	LOGO = { ART = 96, SCALE = 44 / 26 },
	-- Frise des performances (maquette .tk6) : 2 secondes, la portée en vert, les mises à jour des icônes en or
	PERF = { W = 480, H = 84, X0 = 40, PER_S = 170, LABEL = { 0.702, 0.702, 0.702 }, AXIS = { 0.227, 0.235, 0.259 },
		MUTE = { 0.604, 0.604, 0.604 },
		EVENTS = { 0.03, 0.07, 0.08, 0.21, 0.22, 0.24, 0.47, 0.5, 0.52, 0.53, 0.81, 0.96, 1.02, 1.04, 1.33, 1.37, 1.38, 1.66, 1.71, 1.9 } },
}

-- Langue (maquette langPick) : chaque vignette écrit « Soins en route » dans sa langue ; Automatique, la langue du jeu
ILL.LANG_SAMPLE = { frFR = "Soins en route", enUS = "Incoming heals", deDE = "Heilung naht", esES = "Curas en ruta", ptBR = "Curas por vir", koKR = "들어오는 치유", zhCN = "预计治疗", zhTW = "預計治療" } -- (jamais traduits : l'exemple de chaque langue)
ILL.PICK_LANG = { height = 14, state = function() return 1 end, draw = function(tile, value) -- (dessinée une fois)
	local art = tile.art
	if not art.text then
		art.text = UI.Paint(UI.Text(art, 11.5), "text") -- (à l'encre sur une page de parchemin, comme le nom)
		art.text:SetPoint("CENTER")
	end
	local font = Z.SampleFont(value) -- (chaque langue avec une police qui a ses lettres)
	if font then
		art.text:SetFont(font, 11.5, "")
		tile.label:SetFont(font, 11, "")
	end
	art.text:SetText(ILL.LANG_SAMPLE[value] or L["Langue du jeu"])
end }

-- Thème des fenêtres en boutons à pastille (choix C de l'auteur, 11/12/2026 : les dix vignettes étaient trop
-- lourdes) : la pastille prend l'accent du thème ; « Ma classe » suit la classe du personnage
ILL.PICK_WINDOW = { chips = true, state = function() return Z.class end, draw = function(tile, value)
	local art = tile.art
	if not art.dot then
		art.dot = UI.Tex(art, "ARTWORK")
		art.dot:SetAllPoints()
	end
	art.theme = UI.SkinName(value)
	local c = UI.skins[art.theme].accent
	art.dot:SetVertexColor(c[1], c[2], c[3], 1)
end }

-- Animation du logo (maquette MB["logoAnimation:*"]) : une petite barre par choix
function ILL.LogoBar(art, value)
	local G = ILL.GENERAL
	if not art.base then
		art:SetSize(72, 12)
		art.base = UI.Tex(art, "ARTWORK", G.DARK[1], G.DARK[2], G.DARK[3], 1)
		art.base:SetAllPoints()
		art.glows = {}
		for i = 1, 3 do
			local t = UI.Tex(art, "ARTWORK")
			t:SetDrawLayer("ARTWORK", 1)
			t:SetSize(24, 12)
			t:SetPoint("LEFT", (i - 1) * 24, 0)
			art.glows[i] = t
		end
		art.gems = {}
		for i, x in ipairs({ 8, 26, 44, 62 }) do
			local t = UI.Tex(art, "ARTWORK")
			t:SetDrawLayer("ARTWORK", 2)
			t:SetSize(5, 6)
			t:SetPoint("LEFT", x, 0)
			art.gems[i] = t
		end
	end
	local dark, green, gold = G.DARK, G.GREEN, G.GOLD
	local function Ends(t, a, aa, b, ba)
		t:SetGradient("HORIZONTAL", CreateColor(a[1], a[2], a[3], aa), CreateColor(b[1], b[2], b[3], ba))
	end
	local aurora, breath = value == "AURORA", value == "BREATH"
	for i, t in ipairs(art.glows) do
		t:SetShown(aurora or breath)
		if aurora then -- (lueurs vertes puis or qui dérivent)
			if i == 1 then Ends(t, dark, 1, green, 0.6) elseif i == 2 then Ends(t, green, 0.6, gold, 0.5) else Ends(t, gold, 0.5, dark, 1) end
		elseif breath then -- (une onde verte au centre)
			if i == 1 then Ends(t, dark, 1, green, 0.35) elseif i == 2 then Ends(t, green, 0.7, green, 0.7) else Ends(t, green, 0.35, dark, 1) end
		end
	end
	for i, t in ipairs(art.gems) do
		t:SetShown(value == "SEAL")
		local c = i == 2 and gold or G.GEM
		t:SetVertexColor(c[1], c[2], c[3], 1)
	end
end
ILL.PICK_LOGO = { height = 12, state = function() return 1 end, draw = function(tile, value) ILL.LogoBar(tile.art, value) end }

-- Mini-carte (maquette illMinimap) : le bouton de Lyorune fait des mêmes images que le vrai (Minimap.lua), à sa place
-- autour de la carte (minimapAngle), seulement s'il est montré
function ILL.BuildMap(f)
	local M = ILL.GENERAL.MAP
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(M.ART, M.ART)
	art.ring = ILL.Round(art, M.RING)
	art.ring:SetPoint("CENTER")
	art.ring.fill:SetColorTexture(M.RING_RGB[1], M.RING_RGB[2], M.RING_RGB[3], 1)
	art.land = ILL.Round(art, M.LAND)
	art.land:SetPoint("CENTER")
	art.land.fill:SetColorTexture(M.LAND_RGB[1], M.LAND_RGB[2], M.LAND_RGB[3], 1)
	art.land.edge:Hide()
	-- un chemin en trois traits, coupé au bord de la carte par le même masque rond
	local mask = art.land:CreateMaskTexture()
	mask:SetTexture(ILL.ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(art.land)
	for _, piece in ipairs({ { -24, 4, 40, -0.55 }, { 2, -2, 28, 0.35 }, { 24, 4, 30, -0.45 } }) do
		local t = art.land:CreateTexture(nil, "ARTWORK", nil, 2)
		t:SetColorTexture(M.PATH_RGB[1], M.PATH_RGB[2], M.PATH_RGB[3], 1)
		t:SetSize(piece[3], 6)
		t:SetPoint("CENTER", piece[1], piece[2])
		t:SetRotation(piece[4])
		t:AddMaskTexture(mask)
	end
	art.me = ILL.Round(art, 6)
	art.me:SetPoint("CENTER")
	art.me.fill:SetColorTexture(1, 0.82, 0, 1)
	-- le bouton : fond sombre, médaillon du logo recadré, anneau doré du jeu (Minimap.lua), réduits ensemble
	local k = M.BUTTON_K
	local b = CreateFrame("Frame", nil, art)
	b:SetSize(M.BUTTON, M.BUTTON)
	b:SetFrameLevel(art:GetFrameLevel() + 5)
	b.background = b:CreateTexture(nil, "BACKGROUND")
	b.background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	b.background:SetSize(24 * k, 24 * k)
	b.background:SetPoint("CENTER")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexture("Interface\\AddOns\\Lyorune\\Media\\Minimap")
	b.icon:SetTexCoord(0.12, 0.88, 0.12, 0.88)
	b.icon:SetSize(18 * k, 18 * k)
	b.icon:SetPoint("CENTER")
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	b.border:SetSize(50 * k, 50 * k)
	b.border:SetPoint("TOPLEFT")
	art.button = b
	return art
end
function ILL.PaintMap(art)
	local M, angle = ILL.GENERAL.MAP, math.rad(Z.db.minimapAngle or 0)
	local radius = M.RING / 2 + 3 -- (le vrai bouton : 6 pixels hors du bord de la mini-carte)
	art.button:SetShown(Z.db.minimapButton and true or false)
	art.button:ClearAllPoints()
	art.button:SetPoint("CENTER", art, "CENTER", math.floor(math.cos(angle) * radius + 0.5), math.floor(math.sin(angle) * radius + 0.5))
end
ILL.MapBand = ILL.Make(function()
	return { { kind = "minicarte", go = "minimapButton", build = ILL.BuildMap, paint = ILL.PaintMap, captionW = 140,
		caption = L[Z.db.minimapButton and "Clic : options ; clic droit : mode test" or "Pas de bouton"] } }
end, { "minimapButton", "minimapAngle" })
-- (le vrai bouton glissé autour de la mini-carte, page ouverte : le dessin suit, Minimap.lua)
function ILL.Minimap(page, width)
	local band = ILL.MapBand(page, width)
	Z.RefreshMinimapDrawing = function() if band:IsVisible() then band.Changed() end end
	return band
end

-- Logo miniature (maquette .lg6) : le vrai logo et sa vraie animation (UI.LogoMagic), agrandis ; immobile sans les
-- effets magiques ou avec les animations réduites. L'animation ne tourne que la page à l'écran.
function ILL.BuildLogo(f)
	local G = ILL.GENERAL.LOGO
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(G.ART, G.ART)
	local holder = CreateFrame("Frame", nil, art)
	holder:SetSize(G.ART / G.SCALE, G.ART / G.SCALE)
	holder:SetScale(G.SCALE)
	holder:SetPoint("CENTER")
	art.logo = holder:CreateTexture(nil, "ARTWORK")
	art.logo:SetTexture("Interface\\AddOns\\Lyorune\\Media\\Logo")
	art.logo:SetSize(26, 26)
	art.logo:SetPoint("CENTER")
	art.magic = UI.LogoMagic(holder, art.logo)
	art:SetScript("OnShow", function(self) self.magic.Update(UI.Magic()) end)
	art:SetScript("OnHide", function(self) self.magic.Stop() end)
	return art
end
function ILL.PaintLogo(art)
	art.magic.Update(UI.Magic() and art:IsVisible()) -- (Update(false) arrête tout, Logo.lua)
end

-- Fenêtre miniature (maquette .mw6) : couleurs du thème porté (contraste élevé compris), la lumière de soin qui passe
-- dans l'en-tête (effets magiques, sans animations réduites), l'inscription runique en bas
function ILL.BuildWindow(f)
	local W = ILL.GENERAL.WIN
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(W.W, W.H)
	art.bg = UI.Tex(art, "BACKGROUND")
	art.bg:SetAllPoints()
	art.side = UI.Tex(art, "BORDER")
	art.side:SetPoint("TOPLEFT")
	art.side:SetPoint("BOTTOMLEFT")
	art.side:SetWidth(W.SIDE)
	art.edge = UI.Border(art, 1)
	art.edge:SetColor(0, 0, 0, 1)
	local head = CreateFrame("Frame", nil, art)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	head:SetHeight(W.HEAD)
	head:SetClipsChildren(true) -- (la lumière entre et sort par les bords)
	art.head = UI.Tex(head, "BACKGROUND")
	art.head:SetAllPoints()
	art.headLine = UI.Tex(head, "BORDER", 0, 0, 0, 0.6)
	art.headLine:SetPoint("BOTTOMLEFT")
	art.headLine:SetPoint("BOTTOMRIGHT")
	art.headLine:SetHeight(1)
	local sweep = CreateFrame("Frame", nil, head)
	sweep:SetSize(W.SWEEP, W.HEAD)
	sweep:SetPoint("LEFT", head, "LEFT", -W.SWEEP, 0)
	for i, ends in ipairs({ { false, UI.HEAL_GOLD, 0.5 }, { UI.HEAL_GOLD, UI.HEAL_GREEN, 0.5 }, { UI.HEAL_GREEN, false, 0.35 } }) do
		local from, to = ends[1] or ends[2], ends[2] or ends[1]
		local t = UI.Tex(sweep, "ARTWORK")
		t:SetBlendMode("ADD")
		t:SetSize(W.SWEEP / 3, W.HEAD)
		t:SetPoint("LEFT", (i - 1) * W.SWEEP / 3, 0)
		t:SetGradient("HORIZONTAL", CreateColor(from[1], from[2], from[3], ends[1] and ends[3] or 0),
			CreateColor(to[1], to[2], to[3], ends[2] and ends[3] or 0))
	end
	art.sweep = sweep
	art.pass = sweep:CreateAnimationGroup()
	art.pass:SetLooping("REPEAT")
	local move = art.pass:CreateAnimation("Translation")
	move:SetOffset(W.W + W.SWEEP, 0)
	move:SetDuration(W.SWEEP_TIME)
	art.runes = {}
	local x0 = W.SIDE + math.floor((W.W - W.SIDE - #W.RUNES * (W.RUNE + 3)) / 2)
	for i, index in ipairs(W.RUNES) do
		local rune = UI.Rune(art, "ARTWORK", index, W.RUNE)
		rune:SetPoint("BOTTOMLEFT", x0 + (i - 1) * (W.RUNE + 3), 4)
		art.runes[i] = rune
	end
	art:SetScript("OnHide", function(self) self.pass:Stop() end)
	art:SetScript("OnShow", function(self) if self.sweep:IsShown() then self.pass:Play() end end)
	return art
end
function ILL.PaintWindow(art)
	local function Color(t, c) t:SetVertexColor(c[1], c[2], c[3], 1) end
	Color(art.bg, UI.bg)
	Color(art.side, UI.side)
	Color(art.head, UI.panel)
	local rune = Z.db.highContrast and UI.text or UI.skin.runeBase or UI.gold
	for _, t in ipairs(art.runes) do
		Color(t, rune)
		t:SetShown(Z.db.showRunes and true or false)
	end
	local moving = UI.Magic()
	art.sweep:SetShown(moving)
	if moving and art:IsVisible() then
		if not art.pass:IsPlaying() then art.pass:Play() end
	else
		art.pass:Stop()
	end
end
ILL.LOGO_SAID = { AURORA = "Aurore : des lueurs qui dérivent", SEAL = "Sceau : une lumière passe de gemme en gemme",
	BREATH = "Souffle : une onde lente", OFF = "Aucune animation" }
ILL.Windows = ILL.Make(function()
	local db = Z.db
	local logo = not db.magicEffects and "Logo immobile (effets magiques coupés)"
		or db.reduceMotion and "Logo immobile (animations réduites)" or ILL.LOGO_SAID[db.logoAnimation] or ILL.LOGO_SAID.OFF
	local parts = {}
	if db.magicEffects then
		parts[#parts + 1] = L[db.reduceMotion and "lumière de soin coupée (animations réduites)" or "lumière de soin dans l'en-tête"]
	end
	if db.showRunes then parts[#parts + 1] = L["inscription runique en bas"] end
	local window = #parts > 0 and table.concat(parts, ", ") or L["ni lumière ni runes"]
	window = Z.UpperFirst(window) -- (première lettre : jamais accentuée dans ces phrases)
	return {
		{ kind = "logo", go = "logoAnimation", build = ILL.BuildLogo, paint = ILL.PaintLogo, captionW = 160, caption = L[logo] },
		{ kind = "fenetre", go = "windowTheme", build = ILL.BuildWindow, paint = ILL.PaintWindow, captionW = 240, caption = window },
	}, 28
end, { "windowTheme", "highContrast", "magicEffects", "reduceMotion", "showRunes", "logoAnimation" }, nil, true)

-- Frise des performances (maquette illPerf) : deux secondes de portée (2 vérifications par seconde, 1 en mode
-- performance, Frames.lua) et les mises à jour des icônes (chaque changement, ou regroupées par dixième de seconde,
-- Auras.lua) sur un même exemple de changements
function ILL.BuildPerf(f)
	local P = ILL.GENERAL.PERF
	local art = CreateFrame("Frame", nil, f)
	art:SetSize(P.W, P.H)
	local function X(t) return P.X0 + t * P.PER_S end
	local function Text(text, x, y, color, justify)
		local fs = UI.Text(art, 10)
		fs:SetTextColor(color[1], color[2], color[3])
		if justify == "RIGHT" then fs:SetPoint("RIGHT", art, "TOPLEFT", x, y)
		elseif justify == "CENTER" then fs:SetPoint("CENTER", art, "TOPLEFT", x, y)
		else fs:SetPoint("LEFT", art, "TOPLEFT", x, y) end
		if text then fs:SetText(L[text]) end
		return fs
	end
	Text("Portée", 0, -22, P.LABEL)
	Text("Icônes", 0, -56, P.LABEL)
	for _, y in ipairs({ 22, 56 }) do
		local axis = UI.Tex(art, "BORDER", P.AXIS[1], P.AXIS[2], P.AXIS[3], 1)
		axis:SetSize(X(2) - P.X0, 1)
		axis:SetPoint("TOPLEFT", P.X0, -y)
	end
	Text("0 s", P.X0, -76, P.MUTE)
	Text("1 s", X(1), -76, P.MUTE, "CENTER")
	Text("2 s", X(2), -76, P.MUTE, "RIGHT")
	art.rate = Text(nil, X(2) + 8, -22, ILL.GENERAL.GREEN)
	art.count = Text(nil, X(2) + 8, -56, ILL.GENERAL.GOLD)
	art.X, art.ticks, art.marks = X, {}, {}
	return art
end
-- Les instants d'une rangée : n traits à la couleur donnée (créés au besoin, les autres cachés)
local function Strokes(art, pool, times, y, height, width, color)
	for i, t in ipairs(times) do
		local s = pool[i]
		if not s then
			s = UI.Tex(art, "ARTWORK")
			pool[i] = s
		end
		s:SetVertexColor(color[1], color[2], color[3], 1)
		s:SetSize(width, height)
		s:ClearAllPoints()
		s:SetPoint("TOP", art, "TOPLEFT", art.X(t), -y)
		s:Show()
	end
	for i = #times + 1, #pool do pool[i]:Hide() end
end
-- Mises à jour des icônes sur l'exemple : chaque changement, ou une par dixième de seconde où il y en a eu
function ILL.PerfMarks(perf)
	local marks, seen = {}, {}
	for _, t in ipairs(ILL.GENERAL.PERF.EVENTS) do
		if not perf then marks[#marks + 1] = t
		else
			local tenth = math.ceil(t * 10 - 1e-9) / 10
			if not seen[tenth] then
				seen[tenth] = true
				marks[#marks + 1] = tenth
			end
		end
	end
	return marks
end
function ILL.PaintPerf(art)
	local perf = Z.db.perfMode
	local marks = ILL.PerfMarks(perf)
	Strokes(art, art.ticks, perf and { 0, 1 } or { 0, 0.5, 1, 1.5 }, 14, 16, 2, ILL.GENERAL.GREEN)
	Strokes(art, art.marks, marks, 48, 16, 1.5, ILL.GENERAL.GOLD)
	art.rate:SetText(L["%d par s"]:format(perf and 1 or 2))
	art.count:SetText(L["%d mises à jour"]:format(#marks))
end
ILL.Perf = ILL.Make(function()
	return { { kind = "frise", go = "perfMode", build = ILL.BuildPerf, paint = ILL.PaintPerf, captionW = 330,
		caption = L[Z.db.perfMode and "Mode performance : portée une fois par seconde, icônes regroupées (un dixième de seconde de retard au plus). Rien ne disparaît."
			or "Normal : portée deux fois par seconde, icônes mises à jour à chaque changement"] } }
end, { "perfMode" })

-- Sous la frise (maquette .row6) : ce que fait la mesure, et son bouton à droite
local function PerfMeasure(page, width)
	local box = CreateFrame("Frame", nil, page)
	local label, help = L["Mesurer les performances"], LINE.HELP.PERF[1]
	local button = UI.FitButton(UI.Button(box, label, 180, 24, function() Z:ShowMeasure() end))
	button:SetPoint("TOPRIGHT")
	button.label:SetJustifyH("CENTER")
	Explain(button, label, help)
	Register(page, label, button, L[help])
	box.button = button
	box.note = Note(box, "Hors combat : un faux groupe de 5, 20 et 40 joueurs, comparé aux autres addons de soin chargés.", 0, -2,
		width - button:GetWidth() - 12)
	box:SetSize(width, math.max(26, math.ceil(box.note:GetStringHeight()) + 4))
	return box
end

-- Aide (maquette illHelp) : ce qui arrive après une mise à jour (la ligne du chat, la fenêtre des nouveautés, ou le
-- compteur d'or de l'en-tête, Z:NewsUnread) et quand Lyorune rencontre une erreur (le vrai message de Log.lua, ou rien)
ILL.HELP = { NEWS_W = 190, SAY_W = 290, TITLE = { 0.902, 0.753, 0.416 }, DIM = { 0.702, 0.702, 0.702 } }
function ILL.BuildNews(f)
	local H = ILL.HELP
	local c = CreateFrame("Frame", nil, f)
	c.bg = UI.Tex(c, "BACKGROUND", 0, 0, 0, 0.5)
	c.bg:SetAllPoints()
	c.edge = UI.Border(c, 1)
	c.edge:SetColor(UI.BAND.LINE[1], UI.BAND.LINE[2], UI.BAND.LINE[3], 1)
	c.title = UI.Text(c, 10.5) -- la fenêtre qui s'ouvre : son titre en or, ce qu'elle fait en gris
	c.title:SetPoint("TOPLEFT", 8, -7)
	c.title:SetWidth(H.NEWS_W - 16)
	c.title:SetJustifyH("LEFT")
	c.title:SetTextColor(H.TITLE[1], H.TITLE[2], H.TITLE[3])
	c.sub = UI.Text(c, 10.5)
	c.sub:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -3)
	c.sub:SetWidth(H.NEWS_W - 16)
	c.sub:SetJustifyH("LEFT")
	c.sub:SetTextColor(H.DIM[1], H.DIM[2], H.DIM[3])
	c.button = UI.Text(c, 10.5) -- le bouton de l'en-tête : son nom, et le chiffre sur une pastille d'or
	c.button:SetPoint("LEFT", 8, 0)
	c.button:SetText(L["Nouveautés"])
	c.pill = UI.RoundTex(c, "ARTWORK")
	c.pill:SetVertexColor(H.TITLE[1], H.TITLE[2], H.TITLE[3], 1)
	c.pill:SetPoint("RIGHT", -8, 0)
	c.count = UI.Text(c, 10)
	c.count:SetTextColor(0, 0, 0)
	c.count:SetPoint("CENTER", c.pill)
	return c
end
function ILL.PaintNews(c)
	local open = Z.db.newsMode == "WINDOW"
	c.title:SetShown(open)
	c.sub:SetShown(open)
	c.button:SetShown(not open)
	c.pill:SetShown(not open)
	c.count:SetShown(not open)
	if open then
		c.title:SetText(L["Nouveautés de Lyorune %s"]:format(Z.version))
		c.sub:SetText(L["s'ouvre une fois après la mise à jour"])
		c:SetSize(ILL.HELP.NEWS_W, math.ceil(c.title:GetStringHeight() + c.sub:GetStringHeight()) + 17)
	else
		-- (après une mise à jour, une version au moins attend : le chiffre d'or n'est jamais 0 sur ce dessin)
		local unread = math.max(1, Z:NewsUnread())
		c.count:SetText(unread > 99 and "99+" or tostring(unread))
		c.pill:SetSize(math.max(16, math.ceil(c.count:GetStringWidth()) + 10), 13)
		c:SetSize(ILL.HELP.NEWS_W, 26)
	end
end
ILL.Help = ILL.Make(function()
	local db = Z.db
	local figs
	if db.newsMode == "CHAT" then -- la ligne du chat (Z:NewsLine), son lien en bleu clair comme dans le jeu
		local line = ILL.SayFig("nouveautes-chat", "newsMode", ILL.LYO .. L["version %s installée."]:format(Z.version)
			.. " |cff71d5ff[" .. L["Voir les nouveautés"] .. "]|r", false, ILL.HELP.NEWS_W)
		line.caption = L["Une ligne dans le chat, et un point d'or sur le bouton de la mini-carte"]
		figs = { line }
	else
		figs = { { kind = "nouveautes", go = "newsMode", build = ILL.BuildNews, paint = ILL.PaintNews, captionW = ILL.HELP.NEWS_W,
			caption = L[db.newsMode == "WINDOW" and "Après une mise à jour, la fenêtre des nouveautés s'ouvre une fois"
				or "Rien ne s'ouvre : le compteur d'or attend dans l'en-tête"] } }
	end
	local say = ILL.SayFig("erreur", "errorNotice", db.errorNotice and ILL.LYO .. L["Lyorune a rencontré un problème. Tapez |cff33dd88/lyorune bug|r pour le signaler."]
		or L["Aucun message : l'erreur reste dans le journal d'erreurs."], not db.errorNotice, ILL.HELP.SAY_W)
	say.caption = L[db.errorNotice and "Une seule fois par session, jamais de fenêtre" or "Prévenir d'une erreur : coupé"]
	figs[2] = say
	return figs
end, { "newsMode", "errorNotice", function() return Z:NewsUnread() end })
-- (nouveautés lues, page ouverte : le chiffre d'or suit celui de l'en-tête ; window.UpdateNews, Z.RefreshHelpNews)
function ILL.HelpBand(page, width)
	local band = ILL.Help(page, width)
	Z.RefreshHelpNews = function() if band:IsVisible() then band.Changed() end end
	return band
end

-- Lire une case (maquette illRead) : chaque couleur sur une vraie case, telle que vos réglages la dessinent (ce que
-- le réglage cache le dit) ; un clic mène au réglage. Noms de la maquette, cinq par rangée.
ILL.READ = { W = 86, H = 32, CLASSES = { "WARRIOR", "MAGE", "PRIEST", "ROGUE", "HUNTER" } }
ILL.READ_MARK = { WHITE = "contour blanc autour", YELLOW = "contour jaune autour", PINK = "contour rose autour" }
ILL.READ_THREAT = { BAR = "barre rouge en haut", BORDER = "bordure rouge", BOTH = "barre et bordure rouges", OFF = "menace cachée" }
ILL.READ_DISPEL = { { "Magic", "Magie", "cadre bleu, à dissiper" }, { "Curse", "Malédiction", "cadre violet" },
	{ "Disease", "Maladie", "cadre brun" }, { "Poison", "Poison", "cadre vert" } }
ILL.Read = ILL.Make(function()
	local db, R = Z.db, ILL.READ
	-- (vie des cases : ni rouge de vie basse ni estompée par la bonne santé, quels que soient ces seuils)
	local hp = 70
	if db.lowHealth then hp = math.max(hp, db.lowHealthAt + 12) end
	if db.healthyFade then hp = math.min(hp, db.healthyFadeAt - 1) end
	local list = {
		{ "Soins en route", { mine = 16 }, "showIncoming", db.showIncoming and "vert clair au bout de la barre" or "soins en route cachés" },
		{ "Bouclier", { shield = 18 }, db.showAbsorb and "absorbStyle" or "showAbsorb",
			not db.showAbsorb and "bouclier caché" or db.absorbStyle == "FOLLOW" and "bouclier à la suite de la vie" or "bande claire en bas" },
		-- (un soigneur qui a de la mana : sa barre se montre aussi avec « Soigneurs », Preview.lua)
		{ "Mana", { mana = 62, role = "HEALER" }, "manaBars", db.manaBars == "OFF" and "barre de mana cachée" or "barre bleue sous la vie" },
		{ "Attaqué", { threat = 3 }, "threatShow", ILL.READ_THREAT[db.threatShow] or ILL.READ_THREAT.BAR },
		{ "Votre cible", { target = true, focus = false }, "targetMark", db.targetMark and ILL.READ_MARK[db.targetColor] or "contour coupé" },
	}
	for _, kind in ipairs(ILL.READ_DISPEL) do
		list[#list + 1] = { kind[2], { dispelKind = kind[1] }, "showDispel", db.showDispel and kind[3] or "cadre de dissipation coupé" }
	end
	list[#list + 1] = { "Hors de portée", { range = 1 }, "rangeAlpha", "case estompée" }
	local figs = {}
	for i, entry in ipairs(list) do
		local pose = entry[2]
		pose.class, pose.name = R.CLASSES[(i - 1) % #R.CLASSES + 1], L[entry[1]]
		pose.health = hp
		figs[i] = { index = 3, w = R.W, h = R.H, pose = Z.FakePose(pose), go = entry[3], caption = L[entry[4]], captionW = R.W,
			br = i == 6 }
	end
	return figs
end, { "showIncoming", "incomingSplit", "showAbsorb", "absorbStyle", "manaBars", "threatShow", "threatGlow", "showDispel", "dispelIcon", "targetMark", "targetColor", "targetSize" })
-- (la recherche trouve la partie et ses couleurs, comme l'ancienne légende)
ILL.READ_HELP = "Chaque couleur d'une case sur une vraie case : soins en route, bouclier, mana, menace, votre cible, magie, malédiction, maladie, poison, hors de portée. Un clic mène au réglage."
function ILL.ReadBand(page, width)
	local band = ILL.Read(page, width)
	Register(page, L["Lire une case"], band, L[ILL.READ_HELP])
	return band
end

----------------------------------------------------------------------------------------------------
-- Les amis de Lyorune (10l, maquette illChannel, illTally, htmlAmis) : les chiffres du projet sur une ligne (About.lua,
-- écrits à chaque publication), le canal des soigneurs dessiné comme la discussion (vrais numéros des canaux
-- rejoints, Channels.lua), mon carnet (Tally.lua) et la ligne du bilan, la lettre de l'auteur, le mur des
-- remerciements (noms donnés par l'auteur, joueurs d'accord seulement). Des exemples, rien n'est envoyé.
----------------------------------------------------------------------------------------------------

local Grouped = Z.Grouped -- 12345 -> "12 345" (Tally.lua)

-- "2026-12-04" -> "4 décembre" (l'année seulement si ce n'est pas celle-ci)
ILL.MONTHS = { "%s janvier", "%s février", "%s mars", "%s avril", "%s mai", "%s juin", "%s juillet", "%s août",
	"%s septembre", "%s octobre", "%s novembre", "%s décembre" }
local function Day(iso)
	local y, m, d = tostring(iso or ""):match("^(%d+)-(%d+)-(%d+)$")
	local month = ILL.MONTHS[tonumber(m or 0)]
	if not month then return tostring(iso or "") end
	d = tonumber(d)
	local text = L[month]:format(d == 1 and L["1er"] or tostring(d))
	if y ~= date("%Y") then text = L["%s %s"]:format(text, y) end -- (« 4 janvier 2025 », « January 4, 2025 »)
	return text
end

-- Une phrase en petit, à gauche (maquette .sm6)
function ILL.SmallText(parent, width, size)
	local label = UI.Label(parent, size or 11, nil, "dim")
	label:SetWidth(width)
	label:SetJustifyH("LEFT")
	label:SetSpacing(3)
	return label
end

-- Lyorune en chiffres (maquette .nb6) : une ligne sobre, chaque chiffre à l'accent, des points entre ; la date dessous,
-- puis le lien du Discord sur sa ligne, le champ à droite
ILL.NUMBERS_HELP = "Les versions publiées (journal des versions), les téléchargements (GitHub et CurseForge) et les membres du Discord. Un addon n'a pas internet : chiffres du jour où votre version a été publiée."
function ILL.FriendsNumbers(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	box.numbers = CreateFrame("Frame", nil, box)
	box.numbers:SetPoint("TOPLEFT")
	box.line = UI.Label(box.numbers, 12)
	box.line:SetPoint("TOPLEFT")
	box.line:SetWidth(width)
	box.line:SetJustifyH("LEFT")
	box.when = ILL.SmallText(box.numbers, width)
	box.when:SetPoint("TOPLEFT", box.line, "BOTTOMLEFT", 0, -4)
	Explain(box.numbers, L["Lyorune en chiffres"], ILL.NUMBERS_HELP)
	Register(page, L["Lyorune en chiffres"], box, L[ILL.NUMBERS_HELP])
	-- Lien du Discord à copier (un addon ne peut pas ouvrir de page)
	box.linkLabel = UI.Label(box, 12)
	box.linkLabel:SetText(L["Discord de Lyorune (Ctrl+C)"])
	box.link = UI.Edit(box, 220)
	box.link:SetText(Z.links.discord) -- (Core.lua, une seule liste des adresses)
	box.link:SetScript("OnTextChanged", function(self)
		if self:GetText() ~= Z.links.discord then self:SetText(Z.links.discord) self:HighlightText() end
	end)
	Explain(box.link, L["Discord de Lyorune"], LINE.HELP.DISCORD[1])
	Register(page, L["Discord de Lyorune"], box.link, LINE.Help("DISCORD"))
	box.Update = function(self)
		local about, line = Z.about or {}, self.line
		local function Part(n, word) return "|cff" .. UI.Hex("accent", line) .. Grouped(n) .. "|r " .. L[word] end
		local dot = "  |cff" .. UI.Hex("dim", line) .. "·|r  "
		line:SetText(Part(#(Z.changes or {}), "mises à jour") .. dot .. Part((about.github or 0) + (about.curseforge or 0), "téléchargements")
			.. dot .. Part(about.discord or 0, "sur le Discord"))
		self.when:SetText(L["Chiffres du %s, mis à jour à chaque version de Lyorune."]:format(Day(about.date)))
		local top = math.ceil(line:GetStringHeight() + self.when:GetStringHeight()) + 4
		self.numbers:SetSize(width, top)
		local y = top + 8
		self.link:ClearAllPoints()
		self.link:SetPoint("TOPRIGHT", 0, -y)
		self.linkLabel:ClearAllPoints()
		self.linkLabel:SetPoint("LEFT", self, "TOPLEFT", 0, -(y + self.link:GetHeight() / 2))
		Fit(self, y + self.link:GetHeight())
	end
	box:Update() -- (chiffres fixes pour une version ; RefreshPage le redessine à l'ouverture du chapitre)
	return box
end

-- Canal des soigneurs (maquette illChannel) : la discussion telle qu'elle paraît dans chaque canal rejoint (vrai
-- numéro et vrai nom, couleur des canaux du jeu), un ou deux exemples par canal ; rien de rejoint : la ligne en gris
ILL.CHANNEL = { MUTED_W = 250, COLOR = { 1, 0.753, 0.753 }, -- (couleur des canaux du jeu si ChatTypeInfo ne la donne pas)
	SAID = { FR = { { "Elwen", "Bonsoir ! Une astuce pour tenir la mana en raid de 20 ?" }, { "Bella", "Boire entre deux packs, et la règle des 5 secondes !" } },
		EN = { { "Holyfox", "Any tips for a new Restoration druid?" } },
		DE = { { "Lichtwin", "Habt Ihr Tipps für einen neuen Heiligpaladin?" } },
		ES = { { "Lunaria", "¿Algún consejo para una sacerdotisa que empieza?" } },
		PT = { { "Auroraluz", "Alguma dica para um xamã Restauração iniciante?" } },
		KO = { { "달빛사제", "초보 신성 사제인데 마나 관리 팁 좀 있을까요?" } },
		ZH = { { "月光祭司", "新手神圣牧师，有什么节省法力值的技巧吗？" } },
		TW = { { "月影祭司", "新手神聖牧師，有什麼節省法力的技巧嗎？" } } }, -- (ce qu'on lit dans le canal, dans sa langue)
	HELLO = { FR = "Bonjour", EN = "Hello", DE = "Hallo", ES = "Hola", PT = "Olá", KO = "안녕하세요", ZH = "你好", TW = "你好" } }
-- Les canaux rejoints, celui de la langue de Lyorune d'abord, puis dans l'ordre de Z.languages : { lang, number, name,
-- font (la police de ses phrases), letters (vrai : lettres coréennes ou chinoises) }
function ILL.Joined()
	local numbers, list = Z.ChannelNumbers(), {}
	for _, language in ipairs(Z.languages) do
		local lang = language.channel
		local here = numbers[lang]
		if here and here.number then
			table.insert(list, language.code == Z.speaks and 1 or #list + 1,
				{ lang = lang, number = here.number, name = here.name, font = Z.SampleFont(language.code), letters = language.font ~= nil })
		end
	end
	return list
end
ILL.CHANNEL_KEYS = {} -- ce qui redessine la bande : la case de chaque langue, puis les canaux rejoints
for i, language in ipairs(Z.languages) do ILL.CHANNEL_KEYS[i] = "channel" .. language.channel end
function ILL.JoinedKey()
	local parts = {}
	for _, ch in ipairs(ILL.Joined()) do parts[#parts + 1] = ch.number .. ch.name end
	return table.concat(parts, ",")
end
table.insert(ILL.CHANNEL_KEYS, ILL.JoinedKey)
ILL.Channel = ILL.Make(function()
	local C, joined, lines = ILL.CHANNEL, ILL.Joined(), {}
	for _, ch in ipairs(joined) do
		-- (couleur du canal dans la discussion du joueur : WIM, Modules/ChatEngine.lua, ChatTypeInfo["CHANNEL" .. n])
		local info = ChatTypeInfo and ChatTypeInfo["CHANNEL" .. ch.number]
		local r, g, b = C.COLOR[1], C.COLOR[2], C.COLOR[3]
		if info and info.r then r, g, b = info.r, info.g, info.b end
		local hex = ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
		for _, said in ipairs(C.SAID[ch.lang]) do
			lines[#lines + 1] = { "|cff" .. hex .. L["[%d. %s] [%s] : %s"]:format(ch.number, ch.name, said[1], said[2]) .. "|r", ch.font }
		end
	end
	local first = joined[1]
	local say = ILL.SayFig("canal", first and "channel" .. first.lang or "channelFR", first and lines or L["Aucun canal rejoint pour l'instant."],
		not first, not first and C.MUTED_W or nil)
	-- (la légende est dans la police de Lyorune : « Hello » si elle n'a pas les lettres de ce canal)
	local hello = first and C.HELLO[first.letters and first.font ~= UI.Font() and "EN" or first.lang]
	say.caption = first and L["Vous y écrivez avec son numéro : /%d %s"]:format(first.number, hello)
		or L["Cochez une langue : Lyorune rejoint le canal du jeu, comme /join"]
	return { say }
end, ILL.CHANNEL_KEYS)
-- (Channels.lua la redessine quand un canal est rejoint, quitté ou renuméroté : Z.ChannelsChanged)
ILL.CHANNEL_HELP = "Un lieu pour que les soigneurs échangent entre eux : vos façons de jouer, vos spécialisations et vos talents, vos astuces de placement ou de mana, vos difficultés comme vos réussites. Débutant ou vétéran, chacun y apprend des autres."
function ILL.ChannelBand(page, width)
	local band = ILL.Channel(page, width)
	band.channels = true
	Z.ChannelsChanged = function() if band:IsVisible() then band.Changed() end end
	Register(page, L["Canal des soigneurs"], band, L[ILL.CHANNEL_HELP])
	return band
end

-- Règles du canal (maquette : une liste) ; l'aide garde le texte entier d'avant (rien ne se perd)
ILL.CHANNEL_RULES = {
	"Ouverts à tous, quelle que soit la langue de votre jeu. Chaque faction a son canal.",
	"Entraide et bienveillance. Ni publicité, ni vente, ni insulte.",
	"Lyorune n'y écrit jamais à votre place. Un gêneur ? Clic droit sur son nom : Ignorer ou Signaler.",
}
ILL.CHANNEL_RULES_LONG = {
	"Ouverts à tous, quelle que soit la langue de votre jeu : un seul canal ou plusieurs, à votre choix. Le jeu sépare l'Alliance et la Horde : chaque faction a son canal.",
	"Entraide et bienveillance entre soigneurs de tous niveaux, et Lyorune bien sûr. Ni publicité, ni vente, ni insulte.",
	"Lyorune n'y écrit jamais à votre place. Un gêneur ? Clic droit sur son nom : Ignorer ou Signaler, comme partout dans le jeu.",
}
function ILL.ChannelHelp()
	local long = { L["Les règles du canal des soigneurs."] }
	for _, rule in ipairs(ILL.CHANNEL_RULES_LONG) do long[#long + 1] = L[rule] end
	return table.concat(long, "\n\n")
end
function ILL.ChannelRules(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	box.rules, box.dots = {}, {}
	for i, rule in ipairs(ILL.CHANNEL_RULES) do
		box.dots[i] = UI.Label(box, 12, nil, "dim")
		box.dots[i]:SetText("•")
		box.rules[i] = ILL.SmallText(box, width - 18, 12)
		box.rules[i]:SetText(L[rule])
	end
	Explain(box, L["Règles du canal"])
	box.help = ILL.ChannelHelp()
	Register(page, L["Règles du canal"], box, box.help)
	box.Update = function(self)
		local y = 0
		for i, text in ipairs(self.rules) do
			self.dots[i]:SetPoint("TOPLEFT", 6, -y)
			text:SetPoint("TOPLEFT", 18, -y)
			y = y + math.ceil(text:GetStringHeight()) + 4
		end
		Fit(self, y)
	end
	box:Update()
	return box
end

-- Votre carnet (maquette illTally) : le tableau de mes vrais chiffres (pâle carnet fermé), puis la ligne du bilan en
-- sortant d'un donjon (un exemple, au vrai format de Tally.lua), ou ce qui arrive sans elle
ILL.TALLY = { W = 300, ROW = 22, COLS = { 0, 100, 200 }, OFF = 0.35, HEAD = { 0.702, 0.702, 0.702 }, TEXT = { 0.91, 0.91, 0.91 },
	VALUE = { 0.902, 0.753, 0.416 }, LINES = { { "heals", "Soins lancés" }, { "res", "Résurrections" }, { "buffs", "Buffs posés" } },
	OUTING = { "Gnomeregan", 42, { 212, 3, 41 }, { 380, 5, 66 } } } -- (le donjon d'exemple : nom, minutes, ses chiffres, ceux du jour)
function ILL.BuildTally(f)
	local T = ILL.TALLY
	local c = CreateFrame("Frame", nil, f)
	for i, title in ipairs({ "En tout", "Aujourd'hui" }) do
		local head = UI.Text(c, 11)
		head:SetTextColor(T.HEAD[1], T.HEAD[2], T.HEAD[3])
		head:SetPoint("TOPLEFT", T.COLS[i + 1], 0)
		head:SetText(L[title])
	end
	c.tallyRows, c.tonightRows = {}, {}
	for i, line in ipairs(T.LINES) do
		local name = UI.Text(c, 12)
		name:SetTextColor(T.TEXT[1], T.TEXT[2], T.TEXT[3])
		name:SetPoint("TOPLEFT", T.COLS[1], -i * T.ROW)
		name:SetText(L[line[2]])
		for column, rows in ipairs({ c.tallyRows, c.tonightRows }) do
			local value = UI.Text(c, 12)
			value:SetTextColor(T.VALUE[1], T.VALUE[2], T.VALUE[3])
			value:SetPoint("TOPLEFT", T.COLS[column + 1], -i * T.ROW)
			rows[line[1]] = value
		end
	end
	c:SetSize(T.W, #T.LINES * T.ROW + 14)
	return c
end
function ILL.PaintTally(c)
	local tally, tonight = Z.Tally(), Z.Tonight()
	for _, line in ipairs(ILL.TALLY.LINES) do
		c.tallyRows[line[1]]:SetText(Grouped(tally[line[1]]))
		c.tonightRows[line[1]]:SetText(Grouped(tonight[line[1]]))
	end
	c:SetAlpha(Z.db.notebook and 1 or ILL.TALLY.OFF)
end
function ILL.TallyKey()
	local t, n = Z.Tally(), Z.Tonight()
	return table.concat({ t.since, t.heals, t.res, t.buffs, n.heals, n.res, n.buffs }, ",")
end
ILL.Tally = ILL.Make(function()
	local db, T = Z.db, ILL.TALLY
	local exit = db.notebook and db.tallyExit
	local text
	if exit then
		local o = T.OUTING
		text = ILL.LYO .. L["%s (%d min) : %s."]:format(o[1], o[2], Z.TallyNumbers(o[3][1], o[3][2], o[3][3])) .. " "
			.. L["Bilan du jour : %s."]:format(Z.TallyNumbers(o[4][1], o[4][2], o[4][3]))
	else
		text = L[db.notebook and "En sortant d'un donjon : rien dans la discussion." or "Carnet fermé : rien n'est compté."]
	end
	local say = ILL.SayFig("bilan", "tallyExit", text, not exit)
	say.caption = L["En sortant d'un donjon ou d'un raid, vivant"]
	return {
		{ kind = "carnet", go = "notebook", build = ILL.BuildTally, paint = ILL.PaintTally, captionW = T.W,
			caption = L["Depuis le %s pour ce personnage ; aujourd'hui depuis votre connexion"]:format(Day(Z.Tally().since)) },
		say,
	}
end, { "notebook", "tallyExit", ILL.TallyKey })
ILL.TALLY_HELP = "Vos chiffres en tout, depuis le début du carnet, et aujourd'hui, depuis votre connexion, pour ce personnage. Tous vos sorts réussis comptent : cases, barres, macros et touches. Carnet fermé : plus rien n'est compté, vos chiffres sont gardés."
function ILL.TallyBand(page, width)
	local band = ILL.Tally(page, width)
	band.tally = true
	-- (un sort compté, page ouverte : seulement les chiffres du tableau ; réglages et remise à zéro : RefreshPage)
	Z.TallyChanged = function()
		local f = band.figs[1]
		if band:IsVisible() and f and f.arts.carnet then ILL.PaintTally(f.arts.carnet) end
	end
	Register(page, L["Votre carnet"], band, L[ILL.TALLY_HELP])
	return band
end

-- Remettre mon carnet à zéro : à droite, sous la case du bilan (deux clics)
function ILL.NotebookReset(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 24)
	box.reset = ArmedButton(box, "Remettre mon carnet à zéro", "Cliquez encore pour confirmer", 200, function()
		Z.ResetTally()
		RefreshShownPages() -- (la date du carnet change : la bande se redessine)
	end)
	UI.FitButton(box.reset)
	box.reset:SetPoint("TOPRIGHT")
	Explain(box.reset, L["Remettre mon carnet à zéro"], LINE.HELP.NOTEBOOK[1])
	Register(page, L["Remettre mon carnet à zéro"], box.reset, LINE.Help("NOTEBOOK"))
	return box
end

-- Un mot de BellaDroode (maquette .lt6) : une lettre, le grand guillemet d'or, trois paragraphes entiers, la signature
-- et le sceau de la rune
ILL.LETTER = { MAX_W = 560, LEFT = 30, GAP = 8, RUNE = 19, SEAL = 22, -- (rune « l », outils/runes.py)
	WORDS = { "Soigner, c'est le plus beau rôle de Warcraft. C'est voir une barre de vie plonger et la relever d'un geste, tenir tout un raid debout quand le boss frappe fort, sentir le groupe avancer parce que vous êtes là.",
		"J'aime ce jeu de tout mon cœur, et j'ai créé Lyorune pour que chaque soigneur vive ces instants pleinement, les yeux sur ses alliés et non sur ses cadres.",
		"Merci à vous qui le faites vivre, qui proposez des idées et signalez les bugs : chaque version vous doit un peu. Bons soins, et que la Lumière, la nature ou les esprits guident vos mains !" } }
-- Le sceau : la rune dans l'anneau de Cast.lua
function ILL.Seal(parent, size, r, g, b)
	local seal = CreateFrame("Frame", nil, parent)
	seal:SetSize(size, size)
	seal.ring = seal:CreateTexture(nil, "ARTWORK")
	seal.ring:SetTexture(ILL.RING)
	seal.ring:SetAllPoints()
	seal.rune = UI.Rune(seal, "ARTWORK", ILL.LETTER.RUNE, math.floor(size * 0.6))
	seal.rune:SetPoint("CENTER")
	if r then
		seal.ring:SetVertexColor(r, g, b, 1)
		seal.rune:SetVertexColor(r, g, b, 1)
	else
		UI.Paint(seal.ring, "gold")
		UI.Paint(seal.rune, "gold")
	end
	return seal
end
function ILL.AuthorWord(page, width)
	local W = ILL.LETTER
	local box = CreateFrame("Frame", nil, page)
	local inner = math.min(width, W.MAX_W) - W.LEFT - 6
	box:SetSize(width, 20)
	box.quote = UI.Label(box, 34, nil, "accent")
	box.quote:SetPoint("TOPLEFT", 2, 6)
	box.quote:SetText("«")
	box.paragraphs = {}
	for i, words in ipairs(W.WORDS) do
		local p = UI.Label(box, 13)
		p:SetWidth(inner)
		p:SetJustifyH("LEFT")
		p:SetSpacing(7)
		p:SetText(L[words])
		box.paragraphs[i] = p
	end
	box.sign = UI.Label(box, 14, nil, "gold")
	box.sign:SetText("BellaDroode")
	local function Fonts()
		UI.HeadFont(box.quote, 34)
		UI.HeadFont(box.sign, 14)
	end
	Fonts()
	UI.OnSkin(Fonts)
	box.seal = ILL.Seal(box, W.SEAL)
	box.seal:SetPoint("RIGHT", box.sign, "LEFT", -8, 0)
	Explain(box, L["Un mot de BellaDroode"], LINE.HELP.AUTHOR[1])
	Register(page, L["Un mot de BellaDroode"], box, LINE.Help("AUTHOR"))
	box.Update = function(self)
		local y = 4
		for _, p in ipairs(self.paragraphs) do
			p:SetPoint("TOPLEFT", W.LEFT, -y)
			y = y + math.ceil(p:GetStringHeight()) + W.GAP
		end
		self.sign:SetPoint("TOPRIGHT", self, "TOPLEFT", W.LEFT + inner, -(y + 4))
		Fit(self, y + W.SEAL + 4)
	end
	box:Update()
	return box
end

-- Merci (maquette .wl6) : une bande sombre, la rune entre deux traits d'or, une plaque par nom (à la couleur de sa
-- classe, puis sa classe et son mode de jeu traduits), « Votre nom ici ? » en pointillés ; la phrase dessous
ILL.WALL = { PLAQUE_W = 150, PAD_X = 14, PAD_Y = 7, GAP_X = 14, GAP_Y = 10, TOP = 34, LINE = { 0.541, 0.439, 0.220 },
	EDGE = { 0.290, 0.255, 0.188 }, DASH = { 0.353, 0.329, 0.275 }, FILL = { 0.902, 0.753, 0.416, 0.05 },
	GOLD = { 0.902, 0.753, 0.416 }, MUTE = { 0.663, 0.675, 0.694 }, DASH_LEN = 3, DASH_GAP = 3 }
ILL.wallW = 480 -- (largeur du dessin : celle de la bande, posée à sa création)
-- Un ami du mur : son nom, la couleur de sa classe, puis sa classe et son mode de jeu (traduits mot par mot)
function ILL.FriendLine(friend)
	if type(friend) == "string" then return friend, 1, 1, 1, "" end
	local r, g, b = 1, 1, 1
	if friend.class and friend.class ~= "" then r, g, b = Z.ClassColor(friend.class) end
	local about = {}
	if Z.blessingSlotNames[friend.class or ""] then about[1] = L[Z.blessingSlotNames[friend.class]] end
	for word in tostring(friend.mode or ""):gmatch("[^,]+") do
		word = Z.Trim(word)
		if word ~= "" then about[#about + 1] = L[word] end
	end
	return friend.name or "", r, g, b, table.concat(about, ", ")
end
-- Pointillés autour d'un cadre (le jeu n'a pas de bordure en tirets)
function ILL.Dashed(frame, color)
	local M = ILL.WALL
	frame.dashes = frame.dashes or {}
	for _, dash in ipairs(frame.dashes) do dash:Hide() end
	local w, h, n = frame:GetWidth(), frame:GetHeight(), 0
	local function Dash(x, y, dw, dh)
		n = n + 1
		local dash = frame.dashes[n] or UI.Tex(frame, "BORDER")
		frame.dashes[n] = dash
		dash:SetColorTexture(color[1], color[2], color[3], 1)
		dash:ClearAllPoints()
		dash:SetPoint("TOPLEFT", x, -y)
		dash:SetSize(dw, dh)
		dash:Show()
	end
	local step = M.DASH_LEN + M.DASH_GAP
	for x = 0, w - 1, step do
		local len = math.min(M.DASH_LEN, w - x)
		Dash(x, 0, len, 1)
		Dash(x, h - 1, len, 1)
	end
	for y = step, h - 2, step do
		local len = math.min(M.DASH_LEN, h - 1 - y)
		Dash(0, y, 1, len)
		Dash(w - 1, y, 1, len)
	end
end
function ILL.Plaque(parent, nameSize)
	local M = ILL.WALL
	local p = CreateFrame("Frame", nil, parent)
	p.fill = UI.Tex(p, "BACKGROUND", M.FILL[1], M.FILL[2], M.FILL[3], M.FILL[4])
	p.fill:SetAllPoints()
	p.edge = UI.Border(p, 1)
	p.edge:SetColor(M.EDGE[1], M.EDGE[2], M.EDGE[3], 1)
	p.name = UI.Text(p, nameSize or 14)
	p.name:SetPoint("TOP", 0, -M.PAD_Y)
	p.about = UI.Text(p, 11)
	p.about:SetTextColor(M.MUTE[1], M.MUTE[2], M.MUTE[3])
	p.about:SetPoint("TOP", p.name, "BOTTOM", 0, -2)
	return p
end
function ILL.BuildWall(f)
	local M = ILL.WALL
	local c = CreateFrame("Frame", nil, f)
	c.seal = ILL.Seal(c, 22, M.GOLD[1], M.GOLD[2], M.GOLD[3])
	c.seal:SetPoint("TOP", 0, 0)
	-- deux traits d'or de chaque côté du sceau, chacun clair au milieu et effacé aux bouts
	c.lines = {}
	for side = 1, 2 do
		for half = 1, 2 do
			local t = c:CreateTexture(nil, "ARTWORK")
			t:SetTexture("Interface\\Buttons\\WHITE8X8")
			local from, to = half == 1 and 0 or 1, half == 1 and 1 or 0
			t:SetGradient("HORIZONTAL", CreateColor(M.LINE[1], M.LINE[2], M.LINE[3], from), CreateColor(M.LINE[1], M.LINE[2], M.LINE[3], to))
			c.lines[#c.lines + 1] = { tex = t, side = side, half = half }
		end
	end
	c.plaques = {}
	c.you = ILL.Plaque(c, 13)
	c.you.fill:Hide()
	c.you.edge:Hide()
	c.you.name:SetTextColor(M.GOLD[1], M.GOLD[2], M.GOLD[3])
	return c
end
function ILL.PaintWall(c)
	local M, width = ILL.WALL, ILL.wallW
	-- les traits : de chaque côté du sceau, 12 pixels d'écart
	local each = math.floor((width - 22 - 24) / 2)
	for _, line in ipairs(c.lines) do
		local x = (line.side == 1 and 0 or each + 22 + 24) + (line.half - 1) * math.floor(each / 2)
		line.tex:ClearAllPoints()
		line.tex:SetPoint("TOPLEFT", x, -11)
		line.tex:SetSize(math.ceil(each / 2), 1)
	end
	-- les plaques : les noms donnés par l'auteur, puis l'invitation ; rangées centrées
	local list = {}
	for i, friend in ipairs(Z.about and Z.about.names or {}) do
		local p = c.plaques[i] or ILL.Plaque(c)
		c.plaques[i] = p
		local name, r, g, b, about = ILL.FriendLine(friend)
		p.name:SetText(name)
		p.name:SetTextColor(r, g, b)
		p.about:SetText(about)
		list[#list + 1] = p
	end
	for i = #list + 1, #c.plaques do c.plaques[i]:Hide() end
	c.you.name:SetText(L["Votre nom ici ?"])
	c.you.about:SetText(L["Discord ou GitHub"])
	list[#list + 1] = c.you
	local rows, row, x = {}, nil, 0
	for _, p in ipairs(list) do
		local w = math.max(M.PLAQUE_W, math.ceil(math.max(p.name:GetStringWidth(), p.about:GetStringWidth())) + 2 * M.PAD_X)
		local h = 2 * M.PAD_Y + math.ceil(p.name:GetStringHeight() + p.about:GetStringHeight()) + 2
		p:SetSize(w, h)
		if not row or x + w > width then
			row = { width = 0, height = 0 }
			rows[#rows + 1] = row
			x = 0
		end
		row[#row + 1] = p
		x = x + w + M.GAP_X
		row.width, row.height = x - M.GAP_X, math.max(row.height, h)
	end
	local y = M.TOP
	for _, line in ipairs(rows) do
		local left = math.floor((width - line.width) / 2)
		for _, p in ipairs(line) do
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", left, -y)
			p:Show()
			left = left + p:GetWidth() + M.GAP_X
		end
		y = y + line.height + M.GAP_Y
	end
	ILL.Dashed(c.you, M.DASH)
	c:SetSize(width, y - M.GAP_Y)
end
function ILL.NamesKey()
	local parts = {}
	for _, friend in ipairs(Z.about and Z.about.names or {}) do parts[#parts + 1] = (ILL.FriendLine(friend)) end
	return table.concat(parts, ",")
end
ILL.Wall = ILL.Make(function()
	return { { kind = "mur", build = ILL.BuildWall, paint = ILL.PaintWall } }
end, { ILL.NamesKey })
ILL.THANKS_HELP = "Les joueurs qui font grandir Lyorune. Vous en êtes ? Dites-le sur le Discord ou sur GitHub : un nom n'y figure qu'avec l'accord de son joueur."
function ILL.ThanksWall(page, width)
	ILL.wallW = width - 2 * UI.BAND.PAD_X
	local band = ILL.Wall(page, width)
	band.wall = true
	Explain(band, L["Merci"], ILL.THANKS_HELP)
	Register(page, L["Merci"], band, L[ILL.THANKS_HELP])
	return band
end
-- La phrase sous le mur
function ILL.ThanksNote(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	box.how = ILL.SmallText(box, width)
	box.how:SetPoint("TOPLEFT", 0, 0)
	box.how:SetText(L["Ce mur remercie les joueurs qui font grandir Lyorune : en proposant des améliorations, en signalant des bugs régulièrement pour le rendre le plus parfait possible, ou en le faisant connaître autour d'eux. Vous en êtes ? Dites-le sur le Discord ou sur GitHub : un nom n'y figure qu'avec l'accord de son joueur."])
	box.Update = function(self) Fit(self, math.ceil(self.how:GetStringHeight()) + 2) end
	box:Update()
	return box
end

-- Commandes (maquette .cm6) : sur deux colonnes, la commande à l'accent de la fenêtre ; dessous, où poser les touches
-- (troisième valeur : le mot anglais, montré dans toutes les autres langues ; Lyorune comprend toujours les deux)
local COMMANDS = {
	{ "", "ouvrir cette fenêtre" }, { " test", "mode test (faux groupe)" }, { " tuto", "relancer le tutoriel" },
	{ " assistant", "assistant de départ", " wizard" }, { " verrou", "verrouiller ou libérer la position", " lock" },
	{ " epingler", "épingler ou retirer le joueur survolé", " pin" }, { " porteur", "le joueur survolé reçoit mes buffs uniques", " bearer" },
	{ " pourmoi", "ajouter ou retirer le joueur survolé de mes joueurs", " mine" }, { " repartir", "répartir les soigneurs", " assign" },
	{ " cadres", "afficher ou masquer les cadres", " frames" }, { " sorts", "quels sorts Lyorune propose", " spells" }, { " buffs", "buffs lisibles ici, ou cachés par le jeu" },
	{ " groupe", "qui a Lyorune dans le groupe", " group" }, { " annuler", "annuler le dernier import", " undo" },
	{ " mesure", "mesurer les performances", " measure" }, { " bug", "signaler un bug" }, { " souci", "aide et signalement", " support" }, { " talents", "talents de soin" },
	{ " diag", "compatibilité avec le jeu" },
}
-- (ce que la liste courte de la maquette ne dit plus passe dans l'aide, rien ne se perd)
local COMMANDS_HELP = "À taper dans la discussion. /lyorune repartir : chef ou assistant du groupe. /lyorune sorts dit aussi pourquoi un sort manque."
local function CommandList(page, width)
	local box = CreateFrame("Frame", nil, page)
	box:SetSize(width, 20)
	local half = math.floor((width - 18) / 2)
	box.columns = {}
	for i = 1, 2 do
		local list = UI.Label(box, 12)
		list:SetPoint("TOPLEFT", (i - 1) * (half + 18), 0)
		list:SetWidth(half)
		list:SetJustifyH("LEFT")
		list:SetSpacing(4)
		box.columns[i] = list
	end
	box.keys = UI.Label(box, 12)
	box.keys:SetWidth(width)
	box.keys:SetJustifyH("LEFT")
	box.keys:SetSpacing(4)
	-- les raccourcis du jeu (Bindings.xml) : où les trouver, aucune touche n'étant posée au départ
	box.keys:SetText(L["Touches au choix dans les raccourcis du jeu (Échap, Options, Raccourcis, AddOns, Lyorune) : ouvrir les options, afficher ou masquer les cadres, poser le prochain buff manquant, mode test, talents de soin. Aucune touche au départ."])
	box.Update = function()
		local c, first = "|cff" .. UI.Hex("accent", box.columns[1]), math.floor(#COMMANDS / 2) -- (la moitié des commandes dans chaque colonne)
		local lines = { {}, {} }
		for i, command in ipairs(COMMANDS) do
			local col = lines[i <= first and 1 or 2]
			col[#col + 1] = c .. "/lyorune" .. (Z.speaks ~= "frFR" and command[3] or command[1]) .. "|r " .. L[command[2]]
		end
		local tall = 0
		for i, list in ipairs(box.columns) do
			list:SetText(table.concat(lines[i], "\n"))
			tall = math.max(tall, math.ceil(list:GetStringHeight()))
		end
		box.keys:SetPoint("TOPLEFT", 0, -(tall + 12)) -- (même ancre : le jeu la déplace)
		Fit(box, tall + 12 + math.ceil(box.keys:GetStringHeight()) + 2)
	end
	UI.OnSkin(box.Update)
	box:Update()
	Explain(box, L["Commandes"], COMMANDS_HELP)
	Register(page, L["Commandes"], box, L[COMMANDS_HELP])
	return box
end

-- Petites barres des vignettes de choix (maquette : .pick .mb et MB) : fond sombre, trait noir, la vie à la couleur
-- de sa classe puis les segments du choix, en part de la barre : { début, largeur, couleur, hauteur (bande) }.
-- Couleurs de la maquette : mon soin, celui d'un autre soigneur (plus pâle), tous ensemble, bouclier.
local MINI = { W = 72, H = 12, ME = { 0.384, 0.878, 0.549, 1 }, OTHER = { 0.384, 0.878, 0.549, 0.45 },
	ALL = { 0.498, 0.827, 0.604, 1 }, SHIELD = { 0.910, 0.933, 0.961, 0.85 } }
MINI.PARTS = {
	SPLIT = { { 0, 0.50 }, { 0.50, 0.18, MINI.ME }, { 0.68, 0.16, MINI.OTHER } },
	MINE = { { 0, 0.50 }, { 0.50, 0.18, MINI.ME } },
	ALL = { { 0, 0.50 }, { 0.50, 0.34, MINI.ALL } },
	BAND = { { 0, 0.62 }, { 0, 0.50, MINI.SHIELD, 3 } },
	FOLLOW = { { 0, 0.62 }, { 0.62, 0.20, MINI.SHIELD } },
}
-- Mes soins (10f) : trois icônes en haut à droite, ou trois barres fines au même bord (couleurs des barres,
-- Z.BAR_COLORS ; maquette MB["hotStyle:*"], comme sur les cases : mes soins depuis la droite, Themes.lua).
-- 5e champ : hauteur du bas de la pièce, en pixels (le haut de la vignette pour une icône ou une barre).
MINI.BAR = {}
for i, color in ipairs(Z.BAR_COLORS) do MINI.BAR[i] = { color[1], color[2], color[3], 1 } end
MINI.PARTS.ICONS = { { 0, 1 }, { 64 / 72, 6 / 72, MINI.BAR[1], 6, 4 }, { 56 / 72, 6 / 72, MINI.BAR[2], 6, 4 },
	{ 48 / 72, 6 / 72, MINI.BAR[3], 6, 4 } }
MINI.PARTS.BARS = { { 0, 1 }, { 38 / 72, 32 / 72, MINI.BAR[1], 2, 9 }, { 48 / 72, 22 / 72, MINI.BAR[2], 2, 6 },
	{ 42 / 72, 28 / 72, MINI.BAR[3], 2, 3 } }
-- Mes soins, fin (10f2, maquette MB["castIndicator:*"] et MB["cooldownShow:*"]) : leurs valeurs (ALL) croisent
-- celles des soins en route, d'où leurs propres tables. Couleur "ACCENT" : l'accent de la fenêtre au dessin (celui
-- de la barre et de l'anneau, Cast.lua) ; 6e champ : une image (l'anneau de Cast.lua) à la place d'un aplat.
MINI.DARK = { 0.227, 0.165, 0.110, 1 } -- (maquette : #3a2a1c)
MINI.READY = { 0.353, 0.659, 0.310, 1 } -- icône prête (#5aa84f)
MINI.COOLING = { 0.416, 0.416, 0.416, 1 } -- icône grisée (#6a6a6a)
MINI.CAST = {
	OFF = { { 0, 1, MINI.DARK } },
	-- (la vraie barre a une couleur à la fois : blanche pour la seule recharge globale, à l'accent pendant
	-- l'incantation, Cast.lua ; la maquette les mettait bout à bout)
	BAR = { { 0, 1, MINI.DARK, 8, 4 }, { 0, 0.7, "ACCENT", 2 } },
	RING = { { 30 / 72, 12 / 72, "ACCENT", 12, 0, "Interface\\AddOns\\Lyorune\\Media\\Anneau" } },
}
MINI.SHOW = { ALL = {}, COOLING = {} }
for i = 0, 3 do
	MINI.SHOW.ALL[i + 1] = { (i * 12 + 2) / 72, 8 / 72, i % 2 == 1 and MINI.COOLING or MINI.READY, 8, 2 }
	if i < 2 then MINI.SHOW.COOLING[i + 1] = { (i * 12 + 2) / 72, 8 / 72, MINI.COOLING, 8, 2 } end
end
-- Affaiblissements (10g1, maquette MB["debuffMode:*"], MB["auraTooltips:*"], MB["auraTooltipsWhich:*"]) : la rangée
-- depuis le bord gauche (le type à dissiper à sa couleur des cases, Z.DISPEL_RGB), l'infobulle, l'icône qui en a
-- une ; mes soins au bord droit, comme sur les cases
MINI.BROWN = { 0.353, 0.227, 0.165, 1 } -- un affaiblissement sans type (#5a3a2a)
MINI.GREEN = { 0.247, 0.541, 0.227, 1 } -- une autre icône de la case (#3f8a3a)
MINI.TIP = { 0.420, 0.435, 0.471, 1 } -- bord de l'infobulle (#6b6f78)
MINI.TIP_BG = { 0.063, 0.067, 0.078, 1 } -- (#101114)
MINI.GOLD = { 1, 0.82, 0, 1 }
function MINI.Square(right, color, size, bottom) -- un carré à right pixels du bord droit
	size = size or 8
	return { (MINI.W - right - size) / MINI.W, size / MINI.W, color, size, bottom or 2 }
end
function MINI.LeftSquare(left, color, size, bottom) -- un carré à left pixels du bord gauche
	size = size or 8
	return { left / MINI.W, size / MINI.W, color, size, bottom or 2 }
end
function MINI.Color(kind) local c = Z.DISPEL_RGB[kind] return { c[1], c[2], c[3], 1 } end
MINI.DEBUFF = {}
for mode, kinds in pairs({ ALL = { "Curse", false, false, false }, USEFUL = { "Curse", false, false }, DISPEL = { "Curse", "Poison" } }) do
	local parts = { { 0, 1, MINI.DARK } }
	for i, kind in ipairs(kinds) do parts[#parts + 1] = MINI.LeftSquare(2 + (i - 1) * 10, kind and MINI.Color(kind) or MINI.BROWN) end
	MINI.DEBUFF["debuffMode" .. mode] = parts
end
MINI.DEBUFF.auraTooltipsNO = { { 0, 1, MINI.DARK } }
MINI.DEBUFF.auraTooltipsALWAYS = { { 0, 1, MINI.DARK }, { 8 / 72, 40 / 72, MINI.TIP, 8, 2 }, { 9 / 72, 38 / 72, MINI.TIP_BG, 6, 3 } }
MINI.DEBUFF.auraTooltipsOOC = { unpack(MINI.DEBUFF.auraTooltipsALWAYS) }
for x = 11, 43, 6 do -- bord en pointillé : hors combat seulement
	tinsert(MINI.DEBUFF.auraTooltipsOOC, { x / 72, 2 / 72, MINI.TIP_BG, 1, 9 })
	tinsert(MINI.DEBUFF.auraTooltipsOOC, { x / 72, 2 / 72, MINI.TIP_BG, 1, 2 })
end
MINI.DEBUFF.auraTooltipsWhichDEBUFFS = { { 0, 1, MINI.DARK }, MINI.LeftSquare(1, MINI.GOLD, 10, 1), MINI.LeftSquare(2, MINI.BROWN),
	MINI.Square(2, MINI.GREEN) }
MINI.DEBUFF.auraTooltipsWhichALL = { { 0, 1, MINI.DARK }, MINI.LeftSquare(1, MINI.GOLD, 10, 1), MINI.LeftSquare(2, MINI.BROWN),
	MINI.Square(1, MINI.GOLD, 10, 1), MINI.Square(2, MINI.GREEN) }
-- Place des auras privées (maquette : MB["privateAuraPoint:*"]) : un carré violet à sa place sur la barre
MINI.PRIVATE = { 0.690, 0.290, 0.753, 1 } -- (#b04ac0)
for point, at in pairs({ CENTER = { 32, 3 }, TOP = { 32, 4 }, BOTTOM = { 32, 2 }, LEFT = { 1, 3 }, RIGHT = { 62, 3 } }) do
	MINI.DEBUFF["privateAuraPoint" .. point] = { { 0, 1, MINI.DARK }, { at[1] / 72, 8 / 72, MINI.PRIVATE, 8, at[2] } }
end
function MINI.DebuffPick(key)
	return { height = MINI.H, draw = function(tile, value) MINI.Paint(tile, MINI.DEBUFF[key .. value]) end }
end
-- Disposition (10h1, maquette MB["visibility:*"], MB["pets:*"], MB["layout:*"], MB["horizontal:*"]) : un cadre
-- (couleur du guerrier, nil), l'ennemi du combat, le familier pâle, trois groupes, trois rôles, la grille, les sens.
-- Pièces en pixels de la vignette de 72 : { début, largeur, couleur, hauteur, bas }.
MINI.PANEL = { 0.110, 0.114, 0.129, 1 } -- (#1c1d21)
MINI.RED = { 0.753, 0.224, 0.169, 1 } -- (#c0392b)
MINI.WARLOCK = { 0.529, 0.533, 0.933, 1 } -- (#8788EE)
MINI.MAGE = { 0.247, 0.780, 0.922, 1 } -- (#3FC7EB)
MINI.TANK = { 0.247, 0.498, 0.847, 1 } -- (#3f7fd8)
MINI.HEAL = { 0.247, 0.749, 0.310, 1 } -- (#3fbf4f)
MINI.DPS = { 0.847, 0.290, 0.227, 1 } -- (#d84a3a)
function MINI.Px(x, w, color, h, bottom) return { x / MINI.W, w / MINI.W, color, h, bottom } end
MINI.DISPO = {
	visibilityALWAYS = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(4, 20, nil, 8, 2) },
	visibilityCOMBAT = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(4, 20, nil, 8, 2), MINI.Px(48, 20, MINI.RED, 10, 1) },
	petsOFF = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(4, 22, nil, 10, 1) },
	layoutGROUP = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(3, 14), MINI.Px(22, 14, MINI.WARLOCK), MINI.Px(41, 14, MINI.MAGE) },
	layoutROLE = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(3, 14, MINI.TANK), MINI.Px(22, 14, MINI.HEAL), MINI.Px(41, 14, MINI.DPS) },
	layoutGRID = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(3, 12, MINI.WARLOCK), MINI.Px(17, 12, MINI.WARLOCK),
		MINI.Px(31, 12, MINI.WARLOCK), MINI.Px(45, 10, MINI.WARLOCK) },
	horizontalfalse = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(20, 8), MINI.Px(32, 8, MINI.WARLOCK) },
	horizontaltrue = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(10, 52, nil, 5, 7), MINI.Px(10, 52, MINI.WARLOCK, 5, 0) },
}
MINI.DISPO.petsPARTY = { MINI.DISPO.petsOFF[1], MINI.DISPO.petsOFF[2], MINI.Px(28, 14, "PET", 6, 3) }
MINI.DISPO.petsRAID = { MINI.DISPO.petsPARTY[1], MINI.DISPO.petsPARTY[2], MINI.DISPO.petsPARTY[3], MINI.Px(46, 22, MINI.WARLOCK, 10, 1) }
-- Joueurs (10h2, maquette MB["threatShow:*"], MB["lowManaHealers:*"]) : la case du mage, le trait de menace en haut,
-- la bordure rouge ; la mana basse en barre bleue à sa part du seuil
MINI.THREAT = { 1, 0.188, 0.125, 1 } -- (#ff3020)
MINI.MANA = { 0.169, 0.424, 1, 1 } -- (#2b6cff)
-- Cadre de couleur d'une vignette, en vrais pixels comme sur les cases (Z.StyleMarks) : juste dans le trait noir de son
-- bord, « px » pixels (C97, C98 : en unités de la vignette, le trait noir couvrait un pixel de la couleur et l'arrondi
-- effaçait parfois tout un côté). Sans px, le cadre est caché.
function MINI.Ring(tile, px, color)
	local art = tile.art
	if not px then
		if art.ring then art.ring:Hide() end
		return
	end
	art.ring = art.ring or UI.Border(art, px)
	local one, scale = 1, art:GetEffectiveScale()
	if PixelUtil and PixelUtil.GetNearestPixelSize and scale and scale > 0 then one = PixelUtil.GetNearestPixelSize(1, scale, 1) end
	art.ring:ClearAllPoints()
	art.ring:SetPoint("TOPLEFT", art, "TOPLEFT", one, -one)
	art.ring:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", -one, one)
	art.ring:SetThickness(px) -- (Line arrondit lui-même au pixel, au moins px)
	art.ring:SetColor(color[1], color[2], color[3], color[4] or 1)
	art.ring[1]:Show()
	art.ring:Show()
	return art.ring
end
-- Menace : la bordure rouge de 2 pixels en cadre de couleur ; avec « Les deux », le trait de menace prend le haut (le
-- côté du haut du cadre s'efface, comme sous le trait de la maquette)
MINI.DISPO.threatShowOFF = { MINI.Px(0, 72, MINI.MAGE) }
MINI.DISPO.threatShowBAR = { MINI.Px(0, 72, MINI.MAGE), MINI.Px(0, 72, MINI.THREAT, 3, 9) }
MINI.DISPO.threatShowBORDER = MINI.DISPO.threatShowOFF
MINI.DISPO.threatShowBOTH = MINI.DISPO.threatShowBAR
MINI.ThreatPick = { height = MINI.H, draw = function(tile, value)
	MINI.Paint(tile, MINI.DISPO["threatShow" .. value])
	local ring = MINI.Ring(tile, (value == "BORDER" or value == "BOTH") and 2 or nil, MINI.RED)
	if ring and value == "BOTH" then ring[1]:Hide() end
end }
-- Contour de ma cible (maquette MB["targetSize:*"], MB["targetColor:*"]) : un cadre de la couleur autour du fond sombre,
-- 2 ou 3 pixels
MINI.MARK_BG = { 0.110, 0.114, 0.129, 1 } -- (#1c1d21)
MINI.MARK_FILL = { MINI.Px(0, 72, MINI.MARK_BG) }
function MINI.MarkPick(key)
	return { height = MINI.H, draw = function(tile, value)
		local thick = key == "targetSize" -- (l'épaisseur en blanc ; les couleurs à l'épaisseur fine)
		local px, rgb = Z.MARK_PIXELS[thick and value or "THIN"], Z.MARK_COLORS[thick and "WHITE" or value]
		MINI.Paint(tile, MINI.MARK_FILL)
		MINI.Ring(tile, px, rgb)
	end }
end
-- Viseur (maquette MB["hitColor:*"], MB["hitFollow:*"]) : la couleur pleine ; l'ennemi en rouge, l'alliée ciblée en bleu
for id, rgb in pairs(Z.AIM_COLORS) do MINI.DISPO["hitColor" .. id] = { MINI.Px(0, 72, { rgb[1], rgb[2], rgb[3], 1 }) } end
-- Teinte du sort important (maquette MB["castCCColor:*"]) : la couleur voilée (0,45) sur le fond sombre
for id, rgb in pairs(Z.CAST_CC_COLORS) do
	MINI.DISPO["castCCColor" .. id] = { MINI.Px(0, 72, MINI.MARK_BG), MINI.Px(0, 72, { rgb[1], rgb[2], rgb[3], 0.45 }) }
end
-- Qui a posé le défensif (maquette MB["defStyle:*"]) : trois icônes au liseré de 2 pixels sur le fond sombre, toutes
-- bleues, ou bleue, or et verte
do
	local ICON = { 0.541, 0.416, 0.227, 1 } -- (#8a6a3a)
	local function Edge(rgb) return { rgb[1], rgb[2], rgb[3], 1 } end
	local function Three(a, b, c)
		local parts = { MINI.Px(0, 72, MINI.MARK_BG) }
		for i, rgb in ipairs({ a, b, c }) do
			local x = 10.8 + (i - 1) * 19.44
			parts[#parts + 1] = MINI.Px(x, 11.52, Edge(rgb))
			parts[#parts + 1] = MINI.Px(x + 2, 7.52, ICON, MINI.H - 4, 2)
		end
		return parts
	end
	local blue = Z.DEFENSIVE_EDGE
	MINI.DISPO.defStyleSAME = Three(blue, blue, blue)
	MINI.DISPO.defStyleSPLIT = Three(blue, Z.DEFENSIVE_OTHER_EDGE, Z.DEFENSIVE_MINE_EDGE)
end
-- Allié sous Contrôle mental (maquette MB["charmMode:*"]) : le violet, puis rien, le rouge d'un ennemi, ou mon sort
do
	local violet = { Z.CHARM_COLOR[1], Z.CHARM_COLOR[2], Z.CHARM_COLOR[3], 1 }
	MINI.DISPO.charmModeNONE = { MINI.Px(0, 36, violet), MINI.Px(36, 36, MINI.PANEL) }
	MINI.DISPO.charmModeENEMY = { MINI.Px(0, 36, violet), MINI.Px(36, 36, MINI.RED) }
	MINI.DISPO.charmModeOWN = { MINI.Px(0, 36, violet), MINI.Px(36, 36, MINI.HEAL) }
end
-- Touche sans sort d'ennemi (maquette MB["keyEnemy:*"]) : rien, ou quatre cases de barre d'action
MINI.DISPO.keyEnemyNOTHING = { MINI.Px(0, 72, MINI.PANEL) }
MINI.DISPO.keyEnemyBAR = { MINI.Px(0, 72, MINI.PANEL) }
for _, x in ipairs({ 2, 19, 37, 54 }) do table.insert(MINI.DISPO.keyEnemyBAR, MINI.Px(x, 14, { 0.420, 0.435, 0.471, 1 })) end
MINI.DISPO.hitFollowAUTO = { MINI.Px(0, 25.2, MINI.RED), MINI.Px(25.2, 25.2, MINI.MAGE) }
-- Mon sort d'urgence (maquette MB["rescueSpell:*"] : la couleur de l'icône de la case) : l'icône du sort, au centre du
-- fond sombre, avec le liseré vert de la case ; pâlie si je ne connais pas le sort (redessinée quand le grimoire change)
MINI.RESCUE_FILL = { MINI.Px(0, 72, MINI.MARK_BG) }
MINI.RescuePick = { height = MINI.H, state = function()
	local known = ""
	for _, choice in ipairs(Z.RescueChoices(true)) do known = known .. choice[1] .. " " end
	return known
end, draw = function(tile, value)
	MINI.Paint(tile, MINI.RESCUE_FILL)
	tile:SetAlpha(Z.Knows(value) and 1 or 0.4)
	local art = tile.art
	if not art.spell then
		art.spellEdge = UI.Tex(art, "OVERLAY")
		art.spellEdge:SetPoint("CENTER")
		art.spellEdge:SetSize(MINI.H, MINI.H)
		art.spellEdge:SetVertexColor(Z.RESCUE_EDGE[1], Z.RESCUE_EDGE[2], Z.RESCUE_EDGE[3], 1)
		art.spell = art:CreateTexture(nil, "OVERLAY", nil, 1)
		art.spell:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		art.spell:SetPoint("CENTER")
		art.spell:SetSize(MINI.H - 2, MINI.H - 2)
	end
	art.spell:SetTexture(Z.SpellIcon(value))
end }
MINI.DISPO.hitFollowtarget = { MINI.Px(0, 50.4, MINI.RED) }
MINI.DISPO.hitFollowfocus = { MINI.Px(0, 50.4, MINI.MAGE) }
for _, choice in ipairs(Z.choices.lowManaHealers) do
	local at = choice[1]
	MINI.DISPO["lowManaHealers" .. at] = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(0, at == 0 and 72 or at * 1.8 * 0.72, MINI.MANA, 4) }
end
-- Buffs (10j1, maquette MB["buffPlace:*"]) : le bandeau sombre sous le cadre, ou la petite fenêtre à côté, avec le
-- trait du buff à gauche
MINI.STRIP = { 0.290, 0.302, 0.333, 1 } -- (#4a4d55)
MINI.BUFF = { 0.753, 0.416, 0.816, 1 } -- (#c06ad0)
MINI.DISPO.buffPlaceFRAMES = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(10, 30, MINI.WARLOCK, 6, 6), MINI.Px(10, 30, MINI.STRIP, 5, 0),
	MINI.Px(10, 6, MINI.BUFF, 5, 0) }
MINI.DISPO.buffPlaceFREE = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(4, 22, MINI.WARLOCK), MINI.Px(40, 28, MINI.STRIP, 10, 1),
	MINI.Px(40, 5, MINI.BUFF, 10, 1) }
-- Alertes (10j2, maquette MB["alertChannel:*"], MB["manaEdge:*"]) : une ligne de la discussion, nom puis texte (en
-- /dire blanc et gris clair, dans le groupe bleu et orange) ; le liseré bleu au bord d'un écran sombre, plus épais et
-- plus net à mesure que le seuil monte
MINI.SCREEN = { 0.051, 0.055, 0.067, 1 } -- (#0d0e11)
MINI.DISPO.alertChannelSAY = { MINI.Px(0, 72, MINI.SCREEN), MINI.Px(4, 26, { 1, 1, 1, 1 }, 2, 5),
	MINI.Px(33, 34, { 0.867, 0.867, 0.867, 1 }, 2, 5) }
MINI.DISPO.alertChannelGROUP = { MINI.Px(0, 72, MINI.SCREEN), MINI.Px(4, 26, { 0.667, 0.667, 1, 1 }, 2, 5),
	MINI.Px(33, 34, { 1, 0.498, 0, 1 }, 2, 5) }
-- (le liseré en cadre de couleur, C98 : 2 pixels sous 10 et 20 %, 3 sous 30 et 40 %, de plus en plus opaque)
MINI.SCREEN_FILL = { MINI.Px(0, 72, MINI.SCREEN) }
MINI.ManaEdgePick = { height = MINI.H, draw = function(tile, value)
	local at = tonumber(value) or 0
	MINI.Paint(tile, MINI.SCREEN_FILL)
	MINI.Ring(tile, at > 0 and (at >= 30 and 3 or 2) or nil, { 0.35, 0.62, 1, 0.25 + at / 80 })
end }
-- Coût du sort : une barre de mana, avec sa part claire au bout, le chiffre à droite, ou les deux
MINI.DISPO.manaCostOFF = { MINI.Px(0, 72, MINI.PANEL), MINI.Px(0, 44, MINI.MANA) }
MINI.DISPO.manaCostNUMBER = MINI.DISPO.manaCostOFF
MINI.DISPO.manaCostBAR = { MINI.DISPO.manaCostOFF[1], MINI.DISPO.manaCostOFF[2], MINI.Px(32, 12, { 1, 1, 1, 0.55 }) }
MINI.DISPO.manaCostBOTH = MINI.DISPO.manaCostBAR
MINI.CostPick = { height = MINI.H, draw = function(tile, value)
	MINI.Paint(tile, MINI.DISPO["manaCost" .. value])
	local art = tile.art
	if (value == "NUMBER" or value == "BOTH") and not art.cost then -- (une vignette garde toujours sa valeur)
		art.cost = art:CreateFontString(nil, "OVERLAY")
		art.cost:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
		art.cost:SetPoint("RIGHT", -3, 0)
		art.cost:SetText("-" .. ILL.SIGNAL.COST)
	end
end }
-- (valeur vraie ou fausse de « Sens des groupes » : écrite en mots pour la clé)
function MINI.DispoPick(key)
	return { height = MINI.H, draw = function(tile, value) MINI.Paint(tile, MINI.DISPO[key .. tostring(value)]) end }
end

function MINI.Paint(tile, parts)
	local art = tile.art
	parts = parts or {}
	if not art.bars then
		art.bg = UI.Tex(art, "BACKGROUND", 0.102, 0.059, 0.031, 1)
		art.bg:SetAllPoints()
		UI.Border(art, 1) -- (noir)
		art.bars = {}
	end
	local r, g, b = Z.ClassColor("WARRIOR") -- la vie du guerrier, comme Torvald dans les bandes
	for i, part in ipairs(parts) do
		local bar = art.bars[i]
		if not bar then
			bar = UI.Tex(art, "ARTWORK")
			bar:SetDrawLayer("ARTWORK", math.min(i - 9, 7)) -- chaque segment au-dessus du précédent (la bande sur la vie ; le jeu n'accepte que -8 à 7)
			art.bars[i] = bar
		end
		local color = part[3] == "ACCENT" and UI.accent or part[3]
		bar:SetTexture(part[6] or UI.WHITE)
		if color == "PET" then -- le familier : la couleur pâlie de son maître (Z.PetColor)
			local pr, pg, pb = Z.PetColor("WARRIOR")
			bar:SetVertexColor(pr, pg, pb, 1)
		elseif color then bar:SetVertexColor(color[1], color[2], color[3], color[4] or 1) else bar:SetVertexColor(r, g, b, 1) end
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", part[1] * MINI.W, part[5] or 0)
		bar:SetSize(part[2] * MINI.W, part[4] or MINI.H)
		bar:Show()
	end
	for i = #parts + 1, #art.bars do art.bars[i]:Hide() end
end
function MINI.Draw(tile, value) MINI.Paint(tile, MINI.PARTS[value]) end
MINI.Pick = { height = MINI.H, draw = MINI.Draw }
MINI.CastPick = { height = MINI.H, draw = function(tile, value) MINI.Paint(tile, MINI.CAST[value]) end }
MINI.ShowPick = { height = MINI.H, draw = function(tile, value) MINI.Paint(tile, MINI.SHOW[value]) end }

----------------------------------------------------------------------------------------------------
-- Les chapitres, dans l'ordre de la barre latérale : nom, famille, rune de l'atlas (1 à 24, ordre de outils/runes.py), phrase sous le titre, anciens noms
-- d'onglet encore acceptés (Z:ToggleOptions("Clics") du tutoriel), parties { titre, lignes }.
-- Tout est en une colonne ; les outils (listes, clics, profils, légende) sont des lignes « custom ».
----------------------------------------------------------------------------------------------------
-- Ce que la recherche trouve dans les éléments dessinés à part, sans construire leur page : pour chacun, ses entrées
-- { nom, aide (texte, ou fonction qui la rend traduite), key = réglage, Hidden = fonction }, les mêmes que ses appels à
-- Register (un test compare les deux). Les listes, textes d'annonce et lignes à bouton donnent les leurs (item.find).
function HOME.ListBinds(page, width) return HOME.Binds(page, width, true) end
do
	local function Help(name) return function() return LINE.Help(name) end end
	local function One(name, help) return { { name, help } } end
	local corners, presets = {}, { { "Rendu en un clic", Help("PRESETS") } }
	for i, point in ipairs(Z.CORNERS) do corners[i] = { ILL.CORNER_NAMES[point], LINE.CornerHelp } end
	for _, p in ipairs(ILL.PRESETS) do presets[#presets + 1] = { p[2] } end
	local displays = One("Ce qui s'affiche", HOME.DISPLAY_HELP)
	for _, display in ipairs(Z.displays) do displays[#displays + 1] = { display[2], HOME.DISPLAY_TIPS[display[1]] } end
	LINE.FIND = {
		[ActiveProfile] = One("Profil actif", HOME.PROFILE_HELP),
		[HOME.Display] = displays,
		[HOME.RaidFrame] = One("Taille du groupe montré", HOME.SIZE_HELP),
		[HOME.SizeNote] = One(HOME.SIZE_NOTE[1], HOME.SIZE_NOTE[2]),
		[ILL.SizeProfiles] = One(ILL.SIZES[1], ILL.SIZES[2]),
		[HOME.Binds] = One("Vos raccourcis", HOME.BINDS_HELP),
		[HOME.ListBinds] = One("Mes raccourcis", HOME.BINDS_HELP),
		[ChangedList] = { { "Vos réglages changés", HOME.CHANGED_HELP, Hidden = function() return not HOME.AnyChanged() end } },
		[HOME.LatestVersion] = One("Dernière version", Help("LATEST")),
		[CLICK_ROW.Sides] = One("Mes raccourcis sur", CLICK_ROW.SIDES_HELP),
		[CLICK_ROW.EnemyList] = { { "Raccourci réservé aux ennemis", CLICK_ROW.ONLY_HELP } },
		[ClickList] = { { "Ajouter un clic ou une touche", CLICK_ROW.HELP }, { "Touches au survol" } },
		[ILL.Corners] = corners,
		[ShapePicker] = { { "Forme des cases", key = "shape" } },
		[ILL.Presets] = presets,
		[BuffWatchList] = { { "Mes buffs surveillés", Help("WATCH") },
			{ "Qui reçoit mon buff unique", Help("BEARER"), Hidden = ILL.NoUnique } },
		[AssignGroups] = One("Mes groupes de raid", Help("GROUPS")),
		[BuffGroups] = One("Groupes que je buffe", Help("BUFF_GROUPS")),
		[BlessingGrid] = One("Bénédiction par joueur", Help("BLESSING")),
		[RulerNote] = One("Mana cachée par le jeu", Help("RULER")),
		[LINE.LayoutNote] = { { LINE.LAYOUT[1], LINE.LAYOUT[2] } },
		[LINE.SmallNote] = { { LINE.SMALL[1], LINE.SMALL[2], Hidden = function() return LINE.SmallText() == nil end } },
		[LINE.KeptNote] = { { LINE.KEPT[1], LINE.KEPT[2], Hidden = function() return LINE.KeptText() == nil end } },
		[ILL.PlatesNote] = { { ILL.PLATES[1], ILL.PLATES[2], Hidden = function() return ILL.PlatesText() == nil end } },
		[ILL.HitOff] = { { ILL.HIT_OFF[1], ILL.HIT_OFF[2], Hidden = function() return ILL.HitOffText() == nil end } },
		[ILL.TargetOff] = { { ILL.TARGET_OFF[1], ILL.TARGET_OFF[2], Hidden = function() return ILL.TargetOffText() == nil end } },
		[ProfileBox] = { { "Copier une partie d'un profil" }, { "Enregistrer sous" }, { "Mes profils", ILL.PROFILE.HELP } },
		[ProfileGrid] = One("Profils automatiques"),
		[BattleGrid] = One(BATTLE_GRID[1], BATTLE_GRID[2]),
		[BattleLinks] = One(BATTLE_LINKS_HELP[1], BATTLE_LINKS_HELP[2]),
		[ILL.FlagOff] = { { ILL.FLAG_OFF[1], ILL.FLAG_OFF[2], Hidden = function() return ILL.FlagOffText() == nil end } },
		[ILL.BattleSizesNote] = { { ILL.BATTLE_SIZES[1], ILL.BATTLE_SIZES[2] } },
		[ILL.BattleAutoNote] = { { ILL.BATTLE_AUTO[1], ILL.BATTLE_AUTO[2], Hidden = function() return ILL.BattleAutoText() == nil end } },
		[ILL.BattleMovedNote] = { { ILL.BATTLE_MOVED[1], ILL.BATTLE_MOVED[2], Hidden = function() return ILL.BattleMovedText() == nil end } },
		[ILL.ZoneTitle] = One(ILL.ZONE_TITLE[1], ILL.ZONE_TITLE[2]),
		[ILL.ZoneNote] = { { ILL.ZONE_NOTE[1], ILL.ZONE_NOTE[2] } },
		[PresetButtons] = One("Profils prêts à l'emploi", ILL.READY.HELP),
		[ShareBox] = { { "Donner ma configuration" }, { "Recevoir une configuration" }, { "Annuler l'import" } },
		[ResetBox] = { { "Reprendre les clics proposés pour ma classe" }, { "Tout réinitialiser" } },
		[PerfMeasure] = One("Mesurer les performances", Help("PERF")),
		[ILL.ReadBand] = One("Lire une case", ILL.READ_HELP),
		[CommandList] = One("Commandes", COMMANDS_HELP),
		[ILL.FriendsNumbers] = { { "Lyorune en chiffres", ILL.NUMBERS_HELP }, { "Discord de Lyorune", Help("DISCORD") } },
		[ILL.ChannelBand] = One("Canal des soigneurs", ILL.CHANNEL_HELP),
		[ILL.ChannelRules] = One("Règles du canal", ILL.ChannelHelp),
		[ILL.TallyBand] = One("Votre carnet", ILL.TALLY_HELP),
		[ILL.NotebookReset] = One("Remettre mon carnet à zéro", Help("NOTEBOOK")),
		[ILL.AuthorWord] = One("Un mot de BellaDroode", Help("AUTHOR")),
		[ILL.ThanksWall] = One("Merci", ILL.THANKS_HELP),
	}
end

local function Chapters()
	if chapters then return chapters end -- (déjà lus : une seule liste)
	return {
		{ name = "Accueil", family = "Commencer", rune = 19, intro = "Votre profil, vos réglages changés et de quoi bien commencer.", sections = {
			-- ordre de la maquette : le profil (sans titre), le cadre de raid, vos raccourcis, les réglages changés
			-- (seulement s'il y en a), la dernière version, Découvrir
			{ "Profil actif", bare = true, {
				{ "custom", ActiveProfile },
				{ "custom", HOME.Display, only = function() return true end }, -- (relue à chaque réglage changé, touche V comprise)
			} },
			{ "Votre cadre de raid", {
				{ "custom", HOME.RaidFrame },
				{ "check", "sizePreview", "Aperçu du profil prévu", "Quand vous changez la taille du groupe montré, les cases prennent l'apparence du profil prévu pour cette taille, sans le charger. Décoché : elles gardent votre profil en cours.", dep = { "autoProfile", true } },
				{ "custom", HOME.SizeNote, only = function() return true end },
			} },
			{ "Vos raccourcis", more = HOME.BindsTitle, {
				{ "custom", HOME.Binds },
			} },
			{ "Vos réglages changés", hide = function() return not HOME.AnyChanged() end, {
				{ "custom", ChangedList },
			} },
			{ "Dernière version", more = HOME.LatestTitle, {
				{ "custom", HOME.LatestVersion },
			} },
			{ "Découvrir", {
				{ "buttons", {
					{ "button", "Lancer le tutoriel", function() Z:StartTutorial() end }, -- la fenêtre revient à la fin
					{ "button", "Assistant de départ", function() Z:StartWizard() end, "Trois questions (rôle, taille de groupe, forme des cases) pour régler Lyorune d'un coup." }, -- la fenêtre revient sur l'Accueil à la fin
					{ "button", "Toutes les nouveautés", function() Z:ShowNews() end, "Toutes les versions de Lyorune et ce qu'elles ont changé, avec « Me montrer » vers chaque réglage." },
				} },
			} },
		} },
		{ name = "Sorts et raccourcis", family = "Soigner", rune = 1, old = { "Clics" }, intro = "Un clic sur une case, un sort lancé.", sections = {
			{ "Mes raccourcis", tab = "Mes raccourcis", {
				-- (maquette : la spécialisation, le dessin, « Ajouter », le bandeau du nouveau sort, les lignes ; les deux
				-- notes d'avant passent dans « À quoi ça sert » de la liste, CLICK_HELP)
				-- « Mes raccourcis sur » choisit le côté montré (only) ; show : le remet à l'écran quand on y est mené
				{ "custom", CLICK_ROW.Sides },
				{ "custom", SpecLine, only = CLICK_ROW.OnAlly, show = CLICK_ROW.ShowAlly },
				{ "custom", HOME.ListBinds, only = CLICK_ROW.OnAlly, show = CLICK_ROW.ShowAlly },
				{ "custom", ClickList, only = CLICK_ROW.OnAlly, show = CLICK_ROW.ShowAlly },
				{ "button", "Mes macros...", function() Z:OpenMacros() end, "Votre bibliothèque de macros : écrire, vérifier, importer de /macro, puis glisser sur un clic ou dans une barre de sorts.", only = CLICK_ROW.OnAlly, show = CLICK_ROW.ShowAlly },
				{ "seg", "charmMode", "Sur un allié sous Contrôle mental", pick = MINI.DispoPick("charmMode"), nil, "Ce que font vos raccourcis sur sa case du groupe. Ne rien lancer : aucun sort ne part. Comme un ennemi : vos sorts du côté « Ennemis » ; sans sort, « Aucun soin sur un ennemi » décide. Mes sorts choisis : un sort à vous par raccourci, juste en dessous. Cibler, Menu du joueur, Assister et Arrêter l'incantation marchent toujours. Le jeu choisit au moment du clic, en combat aussi. Un membre du groupe en duel avec vous suit le même choix.", only = CLICK_ROW.OnCharm, show = CLICK_ROW.ShowCharm },
				{ "custom", ILL.CharmMode, only = CLICK_ROW.OnCharm, show = CLICK_ROW.ShowCharm },
				{ "custom", CLICK_ROW.CharmList, only = CLICK_ROW.OnCharm, show = CLICK_ROW.ShowCharm },
				{ "note", "Sur sa case du groupe. Si vous le prenez pour cible, la case Cible le traite comme un ennemi.", 18, only = CLICK_ROW.OnCharm, show = CLICK_ROW.ShowCharm },
				{ "custom", CLICK_ROW.EnemyList, only = CLICK_ROW.OnEnemy, show = CLICK_ROW.ShowEnemy },
				{ "seg", "keyEnemy", "Touche sans sort d'ennemi", pick = MINI.DispoPick("keyEnemy"), nil, "Au survol d'un ennemi, une touche qui n'a qu'un soin. Ne rien faire : elle ne lance rien. Ma barre d'action : elle lance ce que votre barre du jeu a sur cette touche. Lyorune regarde quand la souris entre sur la case : si votre cible change sous une souris immobile, ressortez et revenez. Les clics de souris ne changent pas.", only = CLICK_ROW.OnEnemy, show = CLICK_ROW.ShowEnemy },
			} },
			{ "Lancement du sort", tab = "Lancement et rangs", {
				{ "custom", ILL.Behave },
				{ "check", "castOnDown", "Lancer le sort dès l'appui (plus rapide)", short = "Lancer dès l'appui" },
				{ "check", "autoRes", "Le même clic relève un joueur mort", short = "Le même raccourci relève un mort", "Si la cible est morte, votre sort de soin est remplacé par votre résurrection." },
				{ "check", "enemyGuard", "Aucun soin sur un ennemi", "Sur une case qui montre un ennemi (Cible, Focalisation, allié contrôlé réglé « Comme un ennemi »), un raccourci sans sort du côté « Ennemis » ne fait rien : votre soin ne part jamais vers lui. Cibler, Menu du joueur, Assister et Arrêter l'incantation marchent partout.", desc = "Un raccourci sans sort d'ennemi n'y fait rien." },
				{ "check", "clicksPerSpec", "Clics propres à chaque spécialisation", short = "Raccourcis par spécialisation", "Chaque groupe de talents a ses clics et ses touches ; ils changent tout seuls avec vos talents. Décoché : les mêmes partout.", fine = true },
				{ "check", "externalClicks", "Laisser Clique ou le jeu gérer les clics", "À cocher seulement si vous préférez Clique ou le clic-soin du jeu : les clics de Lyorune sont alors coupés.", fine = true, full = true },
			} },
			{ "Rangs et bijoux", {
				{ "custom", ILL.Ranks },
				{ "check", "rankChoice", "Choisir le rang des sorts", "Pour garder de la mana : dans la fenêtre de choix d'un sort, un clic droit sur un sort à plusieurs rangs ouvre la liste de ses rangs (niveau, coût en mana). Décoché : tous vos raccourcis lancent le rang le plus haut ; les rangs déjà choisis sont gardés et reviennent si vous recochez.", desc = "Sinon, toujours le rang le plus haut." },
				{ "check", "rankAdapt", "Rang adapté au niveau du joueur soigné", short = "Rang adapté au niveau du joueur", "Un rang choisi trop fort pour un joueur de bas niveau est remplacé, sur sa case, par le meilleur de vos rangs qu'il peut recevoir (jamais plus fort que celui choisi). Calculé hors combat ; en combat, la case garde son rang. Le rang le plus haut est déjà adapté par le jeu.", fine = true, dep = { "rankChoice", true } },
				{ "check", "trinketButtons", "Bijoux avec les sorts", "Deux boutons au bout de chaque ligne : votre bijou du haut ou du bas, utilisé juste avant le sort, sur un joueur vivant. Une ligne qui a déjà un bijou garde ses boutons.", fine = true },
			} },
			{ "Suivi de mes raccourcis", tab = "Suivi et macros", {
				{ "check", "clickStats", "Compter mes clics", short = "Compter mes clics et mes touches", "À côté de chaque ligne de ce chapitre : combien de fois vous l'avez utilisée, par personnage et par spécialisation. Une ligne jamais utilisée est grisée. Chaque clic compte, même si le sort échoue. Changer le sort d'une ligne remet son compte à zéro.", desc = "Combien de fois chaque ligne a servi." },
				{ "check", "newSpellAlert", "Signaler un nouveau sort sans clic", short = "Signaler un sort sans raccourci", "Quand vous apprenez un sort utilisable sur un allié qui n'a encore ni clic ni touche : un message, et le sort en haut de ce chapitre avec le bouton « Attribuer »." },
				{ "check", "clickConflictAlert", "Signaler un clic pris aussi par le jeu", short = "Signaler un clic pris par le jeu", "Si le « clic pour lancer » du jeu utilise la même combinaison qu'un clic de Lyorune : un message, et la ligne en orange dans ce chapitre. Lyorune ne modifie jamais les raccourcis du jeu." },
				{ "button", "Remettre mes comptes à zéro", function()
					Z:ResetClickStats()
					RefreshClicks()
				end, "Remet à zéro les comptes de la spécialisation affichée.", dep = { "clickStats", true } },
				{ "note", "Le résultat se voit dans « Mes raccourcis », plus haut : nombre de fois à droite, ligne jamais utilisée en pâle, bandeau du sort sans raccourci, clic pris par le jeu en orange.", 30 },
			} },
			{ "Macros pour les barres", master = "actionBarMacros", {
				{ "check", "actionBarMacros", "Créer une macro par sort de mes clics", "Lyorune crée et tient à jour de vraies macros du jeu (leur nom commence par « Lyo: »), rangées dans /macro, onglet de votre personnage. Il ne touche à aucune autre macro." },
				-- (maquette : la bande, puis le bouton ; la note d'avant est dans sa légende et dans la bulle des icônes)
				{ "custom", ILL.Macros, dep = { "actionBarMacros", true } },
				{ "button", "Retirer les macros de Lyorune", function()
					if not Z:RemoveBarMacros() then return end -- en combat : refusé, l'option reste cochée
					Z.db.actionBarMacros = false
					RefreshShownPages() -- l'interrupteur et les icônes suivent
				end, "Supprime les macros « Lyo: » et décoche l'option. Vos autres macros ne sont pas touchées.", dep = { "actionBarMacros", true } }, -- (grisé, toujours utilisable)
			} },
		} },
		{ name = "Mes soins", family = "Soigner", rune = 23, old = { "Soins" }, intro = "Ce que vous voyez de vos soins posés sur les joueurs.", sections = {
			{ "Soins sur la durée", tab = "Soins sur la durée", master = "showHots", {
				{ "check", "showHots", "Mes soins sur la durée" },
				-- (maquette : la bande, l'affichage en vignettes, le nombre, les quatre cases des icônes sur deux
				-- colonnes, grisées en barres fines, puis le sort bloqué et les soins des autres)
				{ "custom", ILL.Hots, dep = { "showHots", true } },
				{ "seg", "hotStyle", "Affichage des soins sur la durée", short = "Affichage", pick = MINI.Pick, dep = { "showHots", true } },
				{ "step", "hotCount", "Nombre de soins affichés", short = "Nombre de mes soins affichés", dep = { "showHots", true } },
				{ "check", "hotSwipe", "Cercle qui se vide", "Sur les icônes de vos soins : un voile tourne et découvre l'icône à mesure que le temps passe.", dep = { { "showHots", true }, { "hotStyle", "ICONS" } } },
				{ "check", "hotCountdown", "Décompte en secondes", "Sur les icônes de vos soins : les secondes restantes, écrites par le jeu (visibles en combat).", dep = { { "showHots", true }, { "hotStyle", "ICONS" } } },
				{ "check", "hotFade", "Icône qui s'efface à la fin", short = "Icône qui pâlit à la fin", "Vers la fin du soin, l'icône s'assombrit : c'est le moment de relancer.", dep = { { "showHots", true }, { "hotStyle", "ICONS" } } },
				{ "check", "hotCharges", "Nombre de charges", "Petit chiffre en bas de l'icône quand votre soin a plusieurs charges.", dep = { { "showHots", true }, { "hotStyle", "ICONS" } } },
				{ "check", "showLockouts", "Sort que je ne peux pas relancer", "Prêtre : Âme affaiblie, après un Mot de pouvoir : Bouclier (le vôtre ou celui d'un autre prêtre), pas de nouveau bouclier tant qu'elle est là. Paladin : Longanimité, après Bouclier divin, Protection divine ou Bénédiction de protection, aucun des trois tant qu'elle est là. Son icône assombrie prend la dernière place de la rangée de vos soins. Case trop courte : elle a sa propre place à côté. Très petite case : la dernière place des affaiblissements, tant qu'aucun autre ne la prend.", desc = "Âme affaiblie (prêtre), Longanimité (paladin), assombries après vos soins.", dep = { "showHots", true } },
				{ "check", "lockoutCountdown", "Ses secondes restantes", "Sur l'icône assombrie : les secondes avant de pouvoir relancer votre sort sur ce joueur, écrites par le jeu, même en combat.", dep = { { "showLockouts", true }, { "hotStyle", "ICONS" } } },
				{ "check", "otherHots", "Soins des autres soigneurs", full = true, "Rénovation, Récupération, Rétablissement, Croissance sauvage, Remous et Prière de guérison posés par un autre soigneur, même en combat : leur icône bordée de gris prend les dernières places de la rangée de vos soins, après les vôtres.", desc = "Leurs soins sur la durée, bordés de gris, après les vôtres.", dep = { "showHots", true } },
				{ "step", "otherHotCount", "Places pour leurs soins", dep = { "otherHots", true } },
			} },
			{ "Coins de la case", tab = "Coins et incantation", {
				-- (maquette : la case au milieu, un menu à chaque coin ; les deux notes d'avant sont dans « À quoi ça
				-- sert » de chaque menu, CORNER_HELP)
				{ "custom", ILL.Corners },
				ListBox("extraTracked", "Mes sorts à suivre", "Vos sorts affichés avec vos soins sur la durée, et proposés pour les coins. Tous leurs rangs sont suivis."),
			} },
			{ "Incantation", {
				-- (maquette : la bande, les trois vignettes, puis le trait)
				{ "custom", ILL.Cast },
				{ "seg", "castIndicator", "Recharge globale et incantation", pick = MINI.CastPick, nil, "Une fine barre sous votre case, ou un anneau autour du curseur, qui suit le temps de recharge global (blanc) et votre incantation en cours (couleur d'accent) : vous savez quand le prochain soin peut partir, même en combat." },
				{ "check", "channelMark", "Trait de canalisation", "Quand vous canalisez un soin sur un joueur (Pénitence), un trait à la couleur d'accent se vide en haut de sa case au rythme de la canalisation : vous voyez qui reçoit le soin et quand il finit, même en combat. Jamais pour un soin sans cible (Tranquillité).", desc = "Pénitence : un trait se vide sur la case soignée." },
			} },
			{ "Recharges et totems", tab = "Recharges et totems", {
				-- (maquette : la bande, les quatre cases sur deux colonnes, puis les vignettes et la liste)
				{ "custom", ILL.Cooldowns },
				{ "check", "cooldownPanel", "Mes recharges", "Une rangée d'icônes sous les cadres (sous les buffs manquants s'ils sont là) : vos sorts de raccourcis dont la recharge dépasse la recharge globale, et vos gros sorts (Pénitence, Innervation, Imposition des mains, Rapidité de la nature...). Le jeu y dessine le balayage et les secondes, même en combat ; l'icône est grisée tant que le sort recharge, nette quand il est prêt. Survolez une icône : son raccourci.", desc = "Vos sorts à recharge sous les cadres, même en combat." },
				{ "check", "totemPanel", "Mes totems (chaman)", "Une rangée sous vos recharges : un emplacement par élément (Feu, Terre, Eau, Air), avec l'image du totem posé et le temps qui tourne, même en combat. Un emplacement vide reste pâle ; rien de posé, la rangée disparaît. Sans effet pour une autre classe.", desc = "Vos totems posés et leur temps, sous les cadres." },
				{ "check", "groupCooldowns", "Recharges du groupe", "Sous vos recharges, une ligne par gros sort de vos alliés (Renaissance, Innervation, Imposition des mains, Totem de vague de mana...) : le nom de chacun, net quand le sort est prêt, avec ses secondes sinon. Seuls les joueurs qui ont Lyorune y figurent (le jeu cache les sorts des autres) ; pendant un combat de boss ou un match JcJ, le jeu bloque les messages : la ligne garde le dernier état connu, marqué « avant le boss », et se met à jour à la fin.", desc = "Les gros sorts de vos alliés qui ont Lyorune.", dep = { "syncEnabled", true } },
				{ "check", "cooldownShare", "Partager mes recharges", "Vos gros sorts (résurrection en combat, mana, protections, gros soins de groupe) sont annoncés au groupe quand vous les lancez et quand ils sont prêts : vos alliés qui suivent les recharges du groupe les voient sans que vous ayez rien à faire. Aucun message régulier.", dep = { "syncEnabled", true } },
				{ "seg", "cooldownShow", "Icônes montrées", pick = MINI.ShowPick, nil, "Tous mes sorts : vous voyez aussi ce qui est prêt. En recharge seulement : la rangée n'apparaît que quand un sort recharge.", dep = { "cooldownPanel", true } },
				ListBox("cooldownIgnored", "Recharges à ne pas montrer", "Un sort de « Mes recharges » ou des recharges du groupe que vous ne voulez pas voir : son nom exact."),
			} },
		} },
		{ name = "Vie et portée", family = "Soigner", rune = 16, old = { "Indicateurs" }, intro = "Ce que la barre de vie vous dit, et qui est à portée.", sections = {
			{ "Soins en route", tab = "Soins en route et boucliers", master = "showIncoming", {
				{ "check", "showIncoming", "Soins en route", desc = "La part de vie que les soins en cours vont rendre." },
				{ "custom", ILL.Incoming, dep = { "showIncoming", true } },
				{ "seg", "incomingSplit", "Soins en route de qui", short = "De qui", pick = MINI.Pick, nil, "Séparés : votre soin au bout de la vie, puis celui des autres soigneurs, plus pâle. Les miens : seulement les vôtres. Tous ensemble : une seule couleur.", dep = { "showIncoming", true } },
				{ "check", "overhealWarn", "Alerte de gaspillage", "Votre soin en route devient ambre quand les soins en route dépassent la vie qui manque, cuivre quand ils la dépassent de plus d'un quart de la vie. La part qui sera perdue se voit aussi en rayures de la même teinte, sur un voile sombre, au bout de la vie et de la mana, même à pleine vie ; vos soins sur la durée y comptent aussi, s'ils sont affichés. Calculé par le jeu, marche en combat.", desc = "Votre soin en route change de teinte s'il va être perdu.", dep = { "showIncoming", true } },
				{ "check", "incomingText", "Chiffre des soins en route", short = "Chiffre des soins", "Le montant des soins en route, en petit à leur couleur : « +2,1k ». Les miens seulement si « Soins en route de qui » est sur « Les miens », sinon tous. Écrit par le jeu, il marche en combat et s'efface quand plus rien n'arrive. Il suit le texte de vie dans l'éditeur de placement.", desc = "Le montant des soins en route, même en combat.", dep = { "showIncoming", true } },
				{ "check", "healLanding", "Éclat quand mon soin arrive", short = "Éclat à l'arrivée du soin", "Quand votre incantation réussit, votre soin en route s'éclaire un court instant sur le joueur soigné : vous voyez où le soin est tombé. Pas en « Tous ensemble ».", dep = { { "showIncoming", true }, { "incomingSplit", "!ALL" } } },
				{ "check", "castFill", "Mon soin se remplit pendant l'incantation", short = "Remplissage pendant l'incantation", "Pendant que vous incantez, un voile clair remplit votre soin en route de gauche à droite : plein, le soin arrive. Il s'arrête si l'incantation est interrompue. Pas en « Tous ensemble ».", dep = { { "showIncoming", true }, { "incomingSplit", "!ALL" } } },
				{ "check", "hotPrediction", "Mes soins sur la durée sur la barre", short = "Mes soins sur la durée à venir", "Ce que vos soins sur la durée vont encore rendre (Rénovation, Récupération, Rétablissement, Remous, Pénitence, Croissance sauvage sur votre cible et sur les autres joueurs quand le jeu le laisse lire), à la suite des soins en route, dans une teinte à part. Sa partie plus franche, au début, c'est le prochain coup ; le segment descend à chaque coup, glisse quand vous relancez le sort et s'éclaircit pendant ses 3 dernières secondes. Le montant est lu sur le sort et réappris chaque fois que vous le lancez hors combat (équipement changé compris).", desc = "Ce que vos soins sur la durée vont encore rendre, même en combat." },
				{ "check", "hotPending", "Ma Prière de guérison en attente", short = "Prière de guérison en attente", "Sur le joueur qui porte votre Prière de guérison, le soin qu'elle rendra quand il sera touché : un cadre clair à la teinte de vos soins sur la durée, à peine rempli, car rien ne dit quand il tombera. Quand elle saute, elle suit son nouveau porteur si le jeu laisse lire l'aura ; sinon, en combat, elle s'efface dès que son porteur a pu la perdre.", dep = { "hotPrediction", true } },
			} },
			{ "Boucliers", {
				{ "custom", ILL.Shield },
				{ "check", "showAbsorb", "Bouclier d'absorption", short = "Boucliers d'absorption" },
				{ "check", "showHealAbsorb", "Absorption de soins", "Bande rouge sombre au bout de la vie : la part qu'un affaiblissement « mange » avant que vos soins comptent. Calculée par le jeu, visible en combat.", desc = "Bande rouge sombre : la part qu'un affaiblissement mange avant vos soins." },
				{ "seg", "absorbStyle", "Place du bouclier", pick = MINI.Pick, nil, "Bande en bas : un trait fin sous la vie. À la suite de la vie : comme les cadres du jeu, le bouclier prolonge la vie, et un trait lumineux s'allume au bout quand il dépasse la vie manquante.", dep = { "showAbsorb", true } },
				{ "check", "absorbText", "Chiffre du bouclier", "Ce qui reste à absorber, tous boucliers comptés (le vôtre, celui d'un autre prêtre ou d'un paladin, Barrière de glace...), en petit à la couleur du bouclier : « +1,2k ». Écrit par le jeu, il marche en combat. Il s'efface quand le dernier bouclier est cassé ou fini. Il suit le texte de vie dans l'éditeur de placement.", desc = "Ce qui reste à absorber, même en combat.", dep = { "showAbsorb", true } },
			} },
			{ "Vie basse et bonne santé", tab = "Vie basse et portée", {
				{ "custom", ILL.Life },
				{ "check", "lowHealth", "Barre rouge quand la vie est basse", "En combat, sous le seuil, la vie restante passe au rouge, sans clignoter. La bordure rouge reste celle de la menace : on ne les confond pas. Hors combat, rien : la vie remonte toute seule. Le jeu le calcule lui-même, et Lyorune le revoit deux fois par seconde : il ne reste jamais affiché à tort. Le mode test le montre même hors combat, pour le voir." },
				{ "step", "lowHealthAt", "Seuil de vie basse (%)", short = "Seuil de vie basse", dep = function() return Z.db.lowHealth or Z.db.rescue end }, -- (la barre rouge et le sauvetage)
				{ "check", "healthyFade", "Estomper les joueurs en bonne santé", "Au-dessus du seuil, la vie, la mana et le nom d'un joueur s'estompent : ceux qui ont besoin de soins ressortent. Ses icônes, la dissipation et la menace restent nettes. La case survolée reste nette. Le jeu le calcule lui-même : ça marche en combat.", desc = "Ceux qui ont besoin de soins ressortent." },
				{ "step", "healthyFadeAt", "Seuil de bonne santé (%)", short = "Seuil de bonne santé", dep = { "healthyFade", true } },
			} },
			{ "Sauvetage prêt", master = "rescue", {
				{ "check", "rescue", "Sauvetage prêt", "En combat, quand un joueur passe sous le seuil de vie basse et que votre sort d'urgence est prêt, son icône paraît au centre de sa case. En recharge : rien. Joueur bloqué par Âme affaiblie (Mot de pouvoir : Bouclier) ou Longanimité (Bénédiction de protection) : leur icône grise la couvre.", desc = "Votre sort d'urgence prêt, au centre d'un joueur en danger." },
				{ "custom", ILL.Rescue, dep = { "rescue", true } },
				{ "seg", "rescueSpell", "Mon sort d'urgence", Z.RescueChoices(), "Parmi les sorts d'urgence que vous connaissez.", pick = MINI.RescuePick,
					get = function() return (Z.RescueSpell()) end, can = Z.Knows, dep = { "rescue", true },
					first = function() local first = Z.RescueChoices(true)[1] if first then return first[2], first[1] end end,
					only = function() return Z.RescueSpell() ~= nil end },
				{ "note", "Ce personnage ne connaît aucun sort d'urgence de la liste de Lyorune.", 18,
					only = function() return Z.RescueSpell() == nil end },
			} },
			{ "Portée", {
				{ "custom", ILL.Range },
				{ "check", "farHint", "Joueur très loin : empreintes", short = "Empreintes au-delà de 100 m", "Trois paliers, même en donjon et en raid : à portée de soin, proche (case estompée), très loin (plus de 100 mètres environ : case encore plus estompée, empreintes au centre).", desc = "Au-delà de 100 mètres environ, la case s'estompe encore et montre des empreintes." },
				{ "check", "losHint", "Soin refusé, hors de vue : un œil", short = "Œil quand le joueur est hors de vue", "Quand le jeu refuse votre soin parce que le joueur est derrière un pilier ou un mur, un œil apparaît 3 secondes au centre de sa case.", dep = { "showCenter", true } },
			} },
		} },
		{ name = "Affaiblissements", family = "Soigner", rune = 3, old = { "Listes" }, intro = "Les affaiblissements à voir, à dissiper ou à surveiller.", sections = {
			{ "Dissipation", tab = "Dissipation et icônes", {
				{ "custom", ILL.Dispel },
				{ "check", "showDispel", "Cadre coloré quand je peux dissiper", short = "Cadre coloré si je peux dissiper", "Bleu magie, violet malédiction, vert poison, brun maladie, autour de la case. Le liseré de chaque icône d'affaiblissement prend aussi la couleur de son type : deux types différents se voient ensemble.", desc = "Bleu magie, violet malédiction, vert poison, brun maladie." },
				{ "check", "dispelIcon", "Icône du type à dissiper", "Goutte de magie, crâne de malédiction, fiole de poison... : un petit badge posé par le jeu sur le coin de chaque affaiblissement que vous pouvez dissiper, même en combat. Il suit son icône, rien à placer. Utile si les couleurs se distinguent mal.", desc = "Le badge du type, en plus de la couleur." },
				{ "check", "soundDispel", "Son quand je peux dissiper un affaiblissement", short = "Son si je peux dissiper", "Un son court quand un joueur reçoit un affaiblissement que vous pouvez retirer (au plus un toutes les 2 secondes). Il part avec le cadre coloré : sans lui, pas de son.", dep = { "showDispel", true } },
			} },
			{ "Icônes des affaiblissements", master = "showDebuffs", {
				{ "check", "showDebuffs", "Icônes des affaiblissements" },
				{ "custom", ILL.Debuffs, dep = { "showDebuffs", true } },
				{ "seg", "debuffMode", "Affaiblissements affichés", pick = MINI.DebuffPick("debuffMode"), nil, "Tous : tout ce que porte le joueur. Utiles : ceux que le jeu montre sur ses propres cadres de raid, rien de plus de 5 minutes (Déserteur, Épuisement) ; un affaiblissement de boss plus long reste dans la grande icône. Ceux que je dissipe : seulement ce que vous pouvez retirer. Dans les trois cas, ceux de vos listes « À mettre en avant » et « Toujours montrés » passent en tête (en « Tous », ceux de « Toujours montrés » quand « Nombre d'affaiblissements » vaut 3 ou plus, sinon parmi les autres).", desc = "Tous, Utiles, ou seulement ceux que je dissipe.", dep = { "showDebuffs", true } },
				{ "step", "dispelCount", "Affaiblissements à dissiper", short = "À dissiper, montrés d'abord", desc = "Montrés avant les autres, le plus important d'abord.", dep = { "showDebuffs", true } },
				{ "step", "debuffCount", "Nombre d'affaiblissements", "Les places de la rangée : celles à dissiper comptent pour une, les autres affaiblissements prennent le reste (3 : deux places pour eux). Sans effet en « Ceux que je dissipe ».", dep = { { "showDebuffs", true }, { "debuffMode", "!DISPEL" } } },
				{ "check", "debuffCountdown", "Secondes restantes", "Sur les icônes d'affaiblissements, celle du contrôle subi et la grande icône des affaiblissements importants : les secondes restantes, écrites par le jeu, même en combat. Vous voyez s'il faut dissiper ou attendre la fin.", desc = "Dissiper tout de suite, ou attendre la fin ?" },
				{ "check", "dispelBig", "Affaiblissement à dissiper plus grand", "Les affaiblissements que vous pouvez dissiper sont un quart plus grands que les autres icônes (20 pixels quand elles font 16), même en combat : vous les repérez d'un coup d'œil. Quand la place manque, ils grandissent moins, sans jamais couvrir le nom ni retirer une icône.", desc = "Un quart de plus que les autres icônes.", dep = { "showDebuffs", true } },
				ShownList("Toujours montrés", "Montrés dans les trois modes (en « Tous », parmi les autres si « Nombre d'affaiblissements » vaut moins de 3), même s'ils ne se dissipent pas, en combat aussi, sans son ni contour. Au départ : Âme affaiblie et Longanimité, pour savoir qu'un bouclier ou une bulle ne peut pas être relancé. Le bouton ouvre la liste : cochez ceux à montrer, elle propose aussi ceux déjà vus sur votre groupe. Tapez un nom ou un numéro pour filtrer la liste ; Entrée, ou Maj-clic sur un sort, pour en ajouter un."),
				ListBox("ignoredNames", "À ignorer", "Affaiblissements à ne jamais afficher, sauf s'ils sont dans « À mettre en avant » ou cochés dans « Toujours montrés ». Un nom, un numéro, ou Maj-clic sur un sort. Un nom en gris ne peut pas être écarté : survolez-le.", nil, nil, IgnoredStatus),
				{ "seg", "auraTooltips", "Infos des icônes", pick = MINI.DebuffPick("auraTooltips"), nil, "Passez la souris sur une icône d'une case : la petite infobulle du jeu dit ce que fait l'aura et son temps restant, même en combat. Le clic et vos touches au survol partent toujours sur la case : le clic-soin reste intact. Toujours : en combat aussi. Hors combat : jamais pendant un combat. Non : les icônes restent muettes. La grande icône des affaiblissements importants (boss, votre liste) l'a sur sa seule image. Essayez sur la case témoin.", desc = "Survolez une icône : ce que fait l'aura." },
				{ "seg", "auraTooltipsWhich", "Icônes avec une infobulle", pick = MINI.DebuffPick("auraTooltipsWhich"), nil, "Affaiblissements seulement : les affaiblissements, le contrôle subi et le sort que vous ne pouvez pas relancer ; vos soins sur la durée, les défensifs, la boisson, vos buffs et les coins restent muets. Toutes : chaque icône d'aura de la case a son infobulle (les repères gris des buffs à reposer restent muets).", desc = "Les affaiblissements seulement, ou toutes.", dep = { "auraTooltips", "!NO" } },
			} },
			{ "Importants", tab = "Importants et auras des boss", {
				{ "custom", ILL.Important },
				{ "check", "bossDebuffs", "Affaiblissement important en grand", short = "Important en grand", "Ceux des boss, et ceux de votre liste « À mettre en avant », plus bas." },
				{ "check", "importantGlow", "Contour lumineux si important", short = "Contour lumineux", "La case s'entoure d'un contour doré qui pulse. Marche en combat pour les affaiblissements de boss : le jeu décide lui-même." },
				{ "check", "showControls", "Joueur sous contrôle", "Étourdi, apeuré, métamorphosé, endormi... : l'icône du contrôle au centre de la case, avec un liseré rouge. Le jeu le reconnaît lui-même, même en combat.", desc = "Étourdi, apeuré, métamorphosé : son icône au centre de la case." },
				{ "custom", ILL.CcFirst },
				{ "check", "ccFirst", "Contrôle à dissiper d'abord", "Un contrôle que vous pouvez dissiper passe devant les autres, au centre de la case, avec la couleur de son type.", dep = { "showControls", true } },
				{ "custom", ILL.Loss },
				{ "check", "locShow", "Perte de contrôle", "L'icône et le temps restant de ce que le jeu appelle une perte de contrôle : étourdi, apeuré, réduit au silence, ou une école de sorts verrouillée par une interruption. Le jeu cache le détail à l'addon, mais dessine lui-même l'icône et le temps. Le silence et l'école verrouillée ne sont pas des affaiblissements : sans ce réglage, rien ne les montre." },
				{ "check", "locHealer", "Liseré rouge pour un soigneur", "Un soigneur qui ne peut plus soigner : sa case prend un liseré rouge le temps de la perte de contrôle.", dep = { "locShow", true } },
				{ "note", "C'est le jeu qui dit quand un joueur perd le contrôle : rien à tenir à jour pour une nouvelle classe.", 18 },
				{ "check", "importantSound", "Son pour ceux de ma liste", short = "Son pour ma liste", "Un son d'alerte quand un affaiblissement de la liste « À mettre en avant » est posé. En combat, le jeu cache souvent le nom des affaiblissements de boss : le son ne peut alors pas partir." },
				ListBox("importantNames", "À mettre en avant", "Toujours montrés en tête de la rangée, quel que soit le mode, même s'ils sont dans « À ignorer » ; en grand comme ceux des boss, avec contour lumineux et son. Un nom, un numéro, ou Maj-clic sur un sort. Un nom en gris n'est pas encore reconnu en combat : survolez-le.", nil, nil, ImportantStatus),
			} },
			{ "Auras privées des boss", master = "privateAuras", {
				{ "check", "privateAuras", "Afficher les auras privées", "Certains affaiblissements de boss sont cachés aux addons : le jeu les dessine lui-même sur la case, à la place choisie ici (deux au plus).", desc = "Le jeu les dessine lui-même sur la case." },
				{ "custom", ILL.Private, dep = { "privateAuras", true } },
				{ "seg", "privateAuraPoint", "Place des auras privées", short = "Place", pick = MINI.DebuffPick("privateAuraPoint"), dep = { "privateAuras", true } },
				{ "step", "privateAuraSize", "Taille des auras privées", "Taille au plus des icônes des auras privées des boss. Sur une petite case, elles rapetissent pour rester dans la place libre au centre.", short = "Taille", dep = { "privateAuras", true } },
			} },
		} },
		{ name = "Disposition", family = "Voir", rune = 5, old = { "Cadres" }, intro = "Où et comment les cases sont rangées à l'écran.", sections = {
			{ "Cadres affichés", tab = "Cadres affichés", {
				{ "custom", ILL.Screen },
				{ "seg", "visibility", "Afficher les cadres", pick = MINI.DispoPick("visibility"), nil, "En permanence (pratique pour se soigner en quête, en combat comme hors combat), ou seulement pendant les combats : les cadres apparaissent alors tout seuls au début du combat." },
				{ "check", "raidOnly", "En raid seulement", "Seul et en groupe de cinq, le cadre du groupe et ses familiers sont cachés ; ils reviennent tout seuls en raid, même en combat. Les cadres Tanks, Cible et Épinglés gardent leur propre interrupteur. Se combine avec « En combat seulement ».", desc = "Cache le cadre du groupe hors raid." },
				{ "check", "showSolo", "Mon cadre quand je suis seul", dep = { "raidOnly", false } },
				{ "check", "showTanks", "Cadre séparé pour les tanks", short = "Cadre des tanks", desc = "Un second cadre, déplaçable, qui ne montre que les tanks." },
				{ "check", "showTarget", "Case de ma cible", "Dans un petit cadre « Cible », déplaçable : mêmes raccourcis et même apparence que les autres cases. Un ennemi est en rouge, sans icônes." },
				{ "check", "showTargetTarget", "Case de la cible de ma cible", "Par exemple le joueur que le boss frappe. Dans le cadre « Cible », sous votre cible. Revue deux fois par seconde : le jeu ne prévient pas quand elle change." },
				{ "check", "showFocus", "Case de ma focalisation", "Dans le cadre « Cible », sous les deux autres." },
				{ "check", "showFocusTarget", "Case de la cible de ma focalisation", short = "Cible de ma focalisation", "Dans le cadre « Cible », sous les autres : le joueur que votre focalisation frappe, ou l'ennemi que votre tank combat. Avec les auras du joueur (un ennemi n'en montre pas), en combat aussi, comme la cible de votre cible." },
				{ "check", "showPinned", "Cadre des joueurs épinglés", "Un petit cadre « Épinglés » avec les joueurs de la liste ci-dessous, par exemple un 2e tank. Pour épingler : survolez sa case et tapez /lyorune epingler.", desc = "Pour épingler : survolez une case et tapez /lyorune epingler." },
				ListBox("pinned", "Joueurs épinglés", "Montrés dans le cadre « Épinglés ». Tapez un nom puis Entrée.", Z.CleanPinName, { dep = { "showPinned", true } }),
				{ "button", "Épingler ma cible", PinTarget, "Aussi : survolez une case et tapez /lyorune epingler (une macro sur une touche, par exemple).", dep = { "showPinned", true } },
				{ "seg", "pets", "Familiers", pick = MINI.DispoPick("pets"), nil, "En groupe : les familiers forment une colonne à part, à droite du groupe, chacun en face de son maître (dessous quand les groupes sont en lignes), aux couleurs de son maître en plus pâle. En raid aussi : une colonne « Familiers » à droite des groupes, rangée dans l'ordre des groupes, chaque case portant le nom du maître. Un familier apparaît dès qu'il est appelé, même en combat.", desc = "En groupe : en face de leur maître. En raid : une colonne à droite des groupes." },
				{ "step", "petSize", "Taille des familiers (%)", "Taille de leurs cases, par rapport à celle d'un joueur. Jamais sous la plus petite case de la forme : leur nom et leurs icônes restent lisibles.", short = "Taille de leurs cases", dep = { "pets", "!OFF" } },
			} },
			{ "Rangement", tab = "Rangement et position", {
				{ "custom", ILL.Layout },
				{ "seg", "layout", "Rangement des joueurs", pick = MINI.DispoPick("layout"), nil, "Par groupe : un bloc par groupe de raid. Par rôle : tout le raid en colonnes de 5, rôle par rôle dans l'ordre choisi. Grille : tout le raid d'un seul tenant, sans trou entre les groupes." },
				{ "check", "keepGroupPlace", "Chaque groupe garde sa place", "Rangement par groupe : le groupe 3 reste en 3e colonne même si le groupe 2 est vide (avec « Groupes par rangée », à son rang). Décoché, les groupes se resserrent.", full = true, only = { "layout", "GROUP" } },
				{ "cycle", "groupWrap", "Groupes par rangée", desc = "En raid : 4 donne deux rangées de 4 groupes à 40 joueurs.", nil, "Rangement par groupe, en raid : après ce nombre de groupes, les suivants passent à la ligne. Avec 4, les groupes 5 à 8 se placent sous les groupes 1 à 4 (à leur droite quand les groupes sont en lignes). « Tous à la suite » : une seule rangée.", only = { "layout", "GROUP" } },
				{ "cycle", "roleOrder", "Ordre des rôles", desc = "Utilisé quand le rangement est « Par rôle ».", only = { "layout", "ROLE" } },
				{ "step", "gridSize", "Cases par colonne en grille", short = "Cases par colonne", desc = "En grille : la hauteur du bloc (par ligne quand les groupes sont en lignes).", only = { "layout", "GRID" } },
				{ "cycle", "sortOrder", "Ordre dans chaque bloc", nil, "Le jeu tient l'ordre à jour tout seul, même en combat. En rangement par rôle, « par classe » range par nom." },
				{ "seg", "horizontal", "Sens des groupes", pick = MINI.DispoPick("horizontal"), nil, "En colonnes : chaque groupe de haut en bas, les groupes côte à côte. En lignes : chaque groupe de gauche à droite, les groupes l'un sous l'autre." },
				{ "check", "groupPanel", "Fond et bordure par groupe", "Chaque groupe (ou chaque rôle) est posé sur un fond aux couleurs du thème." },
				{ "check", "showGroupLabels", "Numéro de groupe au-dessus des cases", short = "Numéro de groupe au-dessus", "« Groupe 1 » à « Groupe 8 » en raid, ou le rôle en rangement par rôle. Décoché, l'étiquette ne revient que pour déplacer les cadres : en déplacement libre, elle reste donc affichée." },
			} },
			{ "Position", {
				{ "cycle", "lockMode", "Déplacement des cadres", nil, "Libre : glisser une étiquette « Groupe ». Verrouillé : rien ne bouge. Avec Alt, Ctrl ou Maj : maintenir la touche puis glisser. Jamais en combat.", desc = "Jamais en combat." },
				{ "check", "labelOptions", "Clic droit sur l'étiquette : ouvrir les options", "Clic droit sur l'étiquette « Groupe » (ou sur le bandeau du mode test). Décoché, il ne fait plus rien : aucun risque d'ouvrir les réglages par accident ; vos clics sur les cases ne changent pas, et les options s'ouvrent toujours par la mini-carte ou /lyorune. « Verrouillé » : l'étiquette ne réagit à aucun clic.", full = true, dep = { "lockMode", "!LOCKED" } },
				{ "button", "Remettre les cadres au centre", function() SlashCmdList.LYORUNE("reset") end, "Tous les cadres de Lyorune reviennent au centre de l'écran." },
			} },
		} },
		{ name = "Apparence", family = "Voir", rune = 14, intro = "Taille, forme, couleurs et texte des cases.", sections = {
			-- (10i, maquette : htmlApp ; chaque partie s'ouvre sur ses cases dessinées, chaque choix en vignettes de vraies cases)
			{ "Forme des cases", tab = "Forme et taille", {
				{ "custom", ShapePicker },
				{ "seg", "corners", "Angles des cases", pick = ILL.PICK_CORNERS, nil, "Droits ou arrondis, pour toutes les formes et tous les thèmes." },
				LINE.ButtonRow("Placer les éléments de la case", "Ouvrir...", function() Z:OpenPlacement() end, PLACE_HINT,
					"Placer les éléments de la case..."),
			} },
			{ "Taille des cases", {
				{ "custom", ILL.Size },
				{ "step", "width", "Largeur", "Largeur d'une case, en pixels, à l'échelle 100 %. Le trait vert : la plus petite largeur où toutes vos icônes tiennent à 16 px." },
				{ "step", "height", "Hauteur", "Hauteur d'une case, en pixels, à l'échelle 100 %. Le trait vert : la plus petite hauteur où toutes vos icônes tiennent à 16 px. La phrase dessous dit comment la case se range à cette hauteur, et dès quelle hauteur elle change." },
				{ "custom", LINE.LayoutNote },
				{ "custom", LINE.SmallNote, only = function() return LINE.SmallText() ~= nil end },
				{ "step", "scale", "Échelle générale (%)", "Agrandit ou réduit tous les cadres de Lyorune d'un coup." },
				{ "step", "spacing", "Espacement", "Écart entre deux cases, en pixels." },
				{ "check", "autoShrink", "Réduire les cases en grand raid", desc = "Au-delà de 10 joueurs les cases rétrécissent de 8 %, au-delà de 20 de 15 %, jamais au point de faire passer les icônes sous 16 pixels ni d'écraser le nom (avec « Petite case : retirer le moins utile », la case rétrécit et garde moins d'icônes). Barre et Bandeau en largeur seulement, le Carré ne change pas. Un groupe qui change en plein combat : la taille suit à la fin du combat." },
				{ "check", "iconsOutside", "Icônes hors de la case", "Barre et Bandeau, en groupe de cinq : vos soins et les affaiblissements se placent à droite de la case, sur une ligne, de 16 à 24 pixels selon sa hauteur. La case ne garde que le nom, la vie et ses autres icônes, et peut être plus petite ; vos familiers passent sous le groupe. En raid, elles restent dans la case : les colonnes ne s'écartent pas.", desc = "Barre et Bandeau : les icônes à droite de la case.", dep = { "shape", { "BAR", "BANNER" } } },
				{ "check", "screenPx", "Lisible sur mon écran", "Les 16 px lisibles se comptent en vrais pixels de votre écran, avec l'échelle de l'interface du jeu et celle de Lyorune. Utile sur un grand écran ou avec une petite échelle : les pastilles des formes, le trait vert, les phrases de cette partie et la réduction en grand raid suivent.", desc = "Les 16 px comptés en pixels de votre écran." },
				{ "check", "smallRetreat", "Petite case : retirer le moins utile", "Quand la place manque (petite case, grand raid, beaucoup d'icônes réglées), les icônes restent à 16 pixels tant que possible et le moins utile part : les soins des autres soigneurs, l'icône de classe, le 2e affaiblissement que vous ne dissipez pas, vos buffs à reposer sauf le premier, puis vos soins en trop. Ce que vous dissipez part en dernier. Éteint : rien n'est retiré, les icônes rapetissent.", desc = "Des icônes lisibles : le moins utile part d'abord." },
				{ "custom", LINE.KeptNote, only = function() return LINE.KeptText() ~= nil end },
			} },
			{ "Couleurs", tab = "Couleurs et transparence", {
				{ "custom", ILL.Colors },
				{ "check", "highContrast", "Contraste élevé", "Cases sur fond noir, bordure blanche, texte plus gros : pour une lecture facile. Les fenêtres de Lyorune passent aussi en contraste élevé (gris très foncé, texte clair).", desc = "Fond noir, bordure blanche, texte plus gros." },
				{ "check", "smooth", "Barres animées", "Les barres glissent vers leur nouvelle valeur au lieu de sauter." },
				-- Le contraste élevé remplace le thème et la texture : grisés tant qu'il est allumé, avec la phrase qui le dit
				{ "seg", "theme", "Thème des cases", ThemeChoices(), pick = ILL.PICK_THEME, desc = "Sans effet quand « Contraste élevé » est allumé : il le remplace.", dep = { "highContrast", false } },
				{ "note", "Le contraste élevé remplace le thème et la texture des cases.", 18, only = { "highContrast", true } },
				{ "seg", "color", "Couleur des barres", pick = ILL.PICK_COLOR, half = true },
				{ "seg", "classIntensity", "Couleurs de classe", pick = ILL.PICK_INTENSITY, half = true, nil, "Naturelles : celles du jeu. Vives : plus franches et plus lumineuses, chaque classe garde sa teinte.", dep = { "color", "CLASS" } },
				-- (vignettes ; au-delà de ILL.APP.TEXTURE_PICKS choix, LibSharedMedia en ajoute beaucoup : liste déroulante)
				#TextureChoices() <= ILL.APP.TEXTURE_PICKS
					and { "seg", "texture", "Texture des barres", TextureChoices(), pick = ILL.PICK_TEXTURE, desc = "Sans effet quand « Contraste élevé » est allumé : il le remplace.", dep = { "highContrast", false } }
					or { "cycle", "texture", "Texture des barres", TextureChoices(), menu = true, desc = "Sans effet quand « Contraste élevé » est allumé : il le remplace.", dep = { "highContrast", false } },
				{ "note", "Avec LibSharedMedia, ses textures s'ajoutent à la liste.", 18 },
			} },
			{ "Transparence", {
				{ "custom", ILL.Alpha },
				{ "step", "frameAlpha", "Opacité des cadres (%)", "Opacité de tous les cadres." },
				{ "step", "rangeAlpha", "Opacité hors de portée (%)", "Un joueur trop loin pour vos soins pâlit jusqu'à cette opacité." },
				{ "step", "brightness", "Luminosité des barres (%)", "Plus bas : des barres moins vives, pour reposer les yeux." },
				{ "custom", ILL.Presets },
			} },
			{ "Texte", tab = "Texte et mana", {
				{ "custom", ILL.Text },
				{ "check", "showName", "Nom du joueur", full = true },
				{ "seg", "text", "Texte de vie", nil, "Au bout de la ligne du nom en Tuile, sous le nom en Barre, Carré et Bandeau (et en Tuile basse). « Vie et total » demande sa propre ligne, assez large : quand elle est trop étroite, le pourcentage s'écrit à la place, le nom garde toute sa place.", pick = ILL.PICK_TEXT },
				{ "step", "fontSize", "Taille du texte", "Taille du nom et du texte de vie." },
			} },
			{ "Barre de mana", {
				{ "seg", "manaBars", "Barre de mana", pick = ILL.PICK_MANA, nil, "Tous : chaque joueur avec sa ressource, à la couleur du jeu (mana, rage, énergie, focalisation...), qui suit la forme du druide. Soigneurs : leur mana seulement." },
				{ "custom", ILL.ManaBar },
				{ "step", "powerHeight", "Hauteur de la barre de mana", "Hauteur de la barre de mana, en pixels.", dep = { "manaBars", "!OFF" } },
				{ "seg", "manaColor", "Couleur de la barre de mana", pick = ILL.PICK_MANA_COLOR, nil, "Seulement pour la mana : rage, énergie et les autres ressources gardent la couleur du jeu.", dep = { "manaBars", "!OFF" } },
				{ "check", "manaPercent", "Pourcentage de mana dans la barre", "Le % de mana écrit au milieu de la barre, lisible en combat. La barre passe alors à 8 pixels de haut au moins.", full = true, dep = { "manaBars", "!OFF" } },
			} },
		} },
		{ name = "Joueurs", family = "Voir", rune = 18, intro = "Qui est qui dans le groupe, et ce qui lui arrive.", sections = {
			{ "Sur la case", tab = "Sur la case", {
				-- (maquette : la bande, puis les sept cases sur deux colonnes, dans son ordre)
				{ "custom", ILL.Role },
				{ "check", "showRole", "Icône de rôle (tank, soigneur)" },
				{ "check", "showDpsRole", "Icône des DPS aussi", "L'épée des DPS sur leur case, à la place de l'icône de rôle. Éteinte : seuls les tanks et les soigneurs ont une icône, les cases restent plus lisibles.", desc = "L'épée des DPS, à côté des tanks et des soigneurs.", dep = { "showRole", true } },
				{ "check", "talentRole", "Rôle d'après les talents", "Druide : le jeu change son rôle selon sa forme (ours : tank, félin : DPS) et ne le remet pas en forme normale. Cochée, un druide Restauration reste soigneur et un druide Équilibre reste DPS, quelle que soit sa forme (un druide Farouche garde le rôle du jeu). Autres classes : le rôle donné par le jeu passe d'abord ; s'il n'en donne aucun, celui des talents le remplace. Toutes classes : sans rôle du jeu, le tank principal désigné dans le raid est tank, même décoché. Les vôtres sont lus directement ; ceux des autres joueurs arrivent par la synchronisation, si un de leurs addons les annonce. Sert à l'icône, à la mana des soigneurs, aux buffs et à la répartition. Le rangement « par rôle » reste celui du jeu. /lyorune role dit ce que Lyorune sait.", desc = "Le druide garde son rôle en félin ou en ours ; les autres classes, quand le jeu n'en donne aucun." },
				{ "check", "showClassIcon", "Icône de classe", "Une petite icône de la classe du joueur sur sa case : après l'icône de rôle en Barre et en Bandeau, en haut à gauche en Tuile et en Carré, après le rôle et le chef. Sa place et sa taille se règlent dans l'éditeur de placement.", desc = "La classe de chaque joueur, en image." },
				{ "check", "showMarker", "Marqueur de raid", "Le marqueur de raid (crâne, étoile...) au centre de la case, sous les alertes : une alerte le cache le temps qu'elle dure." },
				{ "check", "showLeader", "Chef de groupe et assistants", "Sa place reste gardée pour le fanion du porteur du drapeau tant que « Porteur du drapeau » est coché (chapitre Champ de bataille).", short = "Chef et assistants", desc = "Une couronne sur la case du chef, un petit drapeau sur celles des assistants en raid." },
				{ "check", "showDefensives", "Gros défensifs des joueurs", "Mur protecteur, Bouclier divin, Bénédiction de protection, Écorce, Évasion, Bloc de glace... : posés par n'importe qui, avec un liseré bleu, même en combat. Un seul : au coin bas droit de la case en Tuile et en Carré, dans la rangée du bas avant les affaiblissements en Barre, juste avant les icônes du bout en Bandeau. Un de vos sorts de la liste quitte alors la rangée de vos soins.", desc = "Mur protecteur, Bouclier divin, Écorce... : posés par n'importe qui." },
				{ "custom", ILL.DefStyle, dep = { "showDefensives", true } },
				{ "seg", "defStyle", "Qui a posé le défensif", pick = MINI.DispoPick("defStyle"), nil, "Tous pareils : liseré bleu, quel que soit le lanceur. Distinguer : bleu pour celui du joueur lui-même, or pour celui reçu d'un autre, vert et un quart plus grand pour le vôtre. Un seul à la fois : le vôtre passe devant, puis celui reçu d'un autre.", dep = { "showDefensives", true } },
			} },
			{ "Icône au centre", master = "showCenter", {
				{ "check", "showCenter", "Icône au centre de la case", "Réponse à l'appel, résurrection en cours, soin refusé car hors de vue, invocation, autre phase, joueur très loin. Éteinte : aucune de ces icônes (un joueur très loin reste estompé).", desc = "Appel, résurrection, hors de vue, invocation, joueur très loin." },
				{ "custom", ILL.Center },
				{ "check", "showSummonPhase", "Invocation en cours, autre phase", short = "Invocation, autre phase", "Icône au centre de la case : invocation proposée, acceptée ou refusée, ou joueur dans une autre phase (proche en apparence, mais hors d'atteinte).", dep = { "showCenter", true } },
				{ "check", "centerTimers", "Temps restant et coche à l'arrivée", short = "Temps restant et coche verte", "Icône au centre de la case : le temps qu'il reste pour accepter une résurrection reçue (la vôtre, ou celle d'un soigneur synchronisé) ou une invocation proposée, avec le cadran du jeu qui se vide. Un joueur qui se relève a une coche verte pendant 3 secondes.", dep = { "showCenter", true } },
				{ "check", "resSync", "Montrer qui relève qui", "Quand un soigneur commence une résurrection, son nom remplace « Mort » sur la case, chez tous ceux qui ont Lyorune. Pendant un combat de boss ou un match JcJ, le jeu bloque ces messages.", dep = { "syncEnabled", true } },
			} },
			{ "Menace", tab = "Menace, mana et survol", {
				{ "custom", ILL.Threat },
				{ "seg", "threatShow", "Montrer la menace", pick = MINI.ThreatPick, nil, "Barre lumineuse : un trait en haut de la vie, jaune quand le joueur va prendre le monstre, orange quand il l'a mais va le perdre, rouge quand il l'a solidement. Bordure rouge : le tour de la case, seulement quand il a le monstre.", desc = "Barre lumineuse en haut de la vie, bordure rouge, ou les deux." },
				{ "step", "threatGlow", "Intensité de la surbrillance (%)", short = "Halo autour du trait", "Halo doux de la même couleur autour du trait, pour le voir d'un coup d'œil. Fixe, sans clignotement. 0 : pas de halo.", fine = true, dep = { "threatShow", { "BAR", "BOTH" } } },
			} },
			{ "Mana des soigneurs", {
				{ "custom", ILL.Mana },
				{ "seg", "lowManaHealers", "Mana basse des soigneurs", pick = MINI.DispoPick("lowManaHealers"), nil, "Une icône de boisson sur la case d'un soigneur dont la mana passe sous ce seuil. Le jeu la calcule lui-même : elle marche en combat, même quand la mana est cachée.", desc = "Une icône de boisson, même en combat." },
				{ "check", "drinkHealers", "Soigneur qui boit", "Un soigneur qui boit montre l'icône de sa boisson sur sa case, à côté de sa mana basse, avec le temps qui reste. Utile pour attendre qu'il ait fini avant d'avancer.", desc = "L'icône de sa boisson, à côté de sa mana basse." },
			} },
			{ "Au survol d'une case", {
				{ "custom", ILL.Hover },
				{ "check", "showTooltip", "Infobulle au survol (hors combat)", short = "Infobulle hors combat" },
				{ "check", "clickTooltip", "Mes clics dans l'infobulle", short = "Mes raccourcis dans l'infobulle", "Au survol d'une case, hors combat : chaque clic et chaque touche avec son sort ou sa macro.", fine = true },
				{ "check", "pingCells", "Signal du jeu sur une case", "Survolez une case et appuyez sur la touche de signal du jeu : le joueur est marqué pour tout le groupe, sans viser son personnage.", fine = true },
			} },
			{ "Ma cible sur les cases", tab = "Ciblage", master = "targetMark", {
				{ "check", "targetMark", "Ma cible sur les cases", "La case du joueur que vous ciblez prend un contour, posé autour de la case : il ne cache ni la couleur d'une dissipation, ni la menace, ni le viseur. Le jeu dit qui est votre cible même en combat : le contour ne se perd jamais. Rien sur la case Cible, qui l'est déjà.", desc = "Un contour autour de la case du joueur que vous ciblez." },
				{ "custom", ILL.Target, dep = { "targetMark", true } },
				{ "custom", ILL.TargetOff, only = function() return ILL.TargetOffText() ~= nil end },
				{ "seg", "targetSize", "Épaisseur", pick = MINI.MarkPick("targetSize"), nil, "Fine : 2 pixels à l'écran. Épaisse : 3 pixels. Jamais moins, même quand les cases rapetissent dans un raid de 40.", dep = { "targetMark", true } },
				{ "seg", "targetColor", "Couleur du contour", pick = MINI.MarkPick("targetColor"), nil, "Blanc au départ. Aucune de ces couleurs ne sert à la dissipation ni à la menace.", dep = { "targetMark", true } },
				{ "check", "focusMark", "Ma focalisation aussi", "Le joueur mis en focalisation prend le même contour, de sa propre couleur. S'il est aussi votre cible, la couleur de la cible passe devant.", full = true, dep = { "targetMark", true } },
				{ "seg", "focusColor", "Couleur pour la focalisation", pick = MINI.MarkPick("focusColor"), nil, "Une autre couleur que celle de la cible, pour ne pas les confondre.", only = { "focusMark", true }, dep = { "targetMark", true } },
				{ "note", "Le contour se loge dans l'écart entre les cases : 3 pixels en Fine, 4 en Épaisse. Avec un écart plus petit (Disposition), il passe sous la case voisine, qui reste entière.", 18 },
			} },
			{ "Joueur frappé par ma cible", master = "hitMark", {
				{ "check", "hitMark", "Joueur frappé par ma cible", "En donjon et en raid, la case du joueur que votre cible attaque prend un viseur à ses quatre angles. Vous ciblez le boss et vous voyez tout de suite qui soigner, même quand les tanks échangent. Barres de nom ennemies nécessaires (touche V). En champ de bataille, le jeu ne le dit pas.", desc = "Un viseur sur la case de celui que votre cible frappe." },
				{ "custom", ILL.Hit, dep = { "hitMark", true } },
				{ "custom", ILL.HitOff, only = function() return ILL.HitOffText() ~= nil end },
				{ "seg", "hitFollow", "Suivre", pick = MINI.DispoPick("hitFollow"), nil, "Au départ, votre cible si c'est un ennemi, sinon votre focalisation : vous pouvez cibler vos alliés pour les soigner, le viseur suit toujours le boss mis en focalisation.", dep = { "hitMark", true } },
				{ "seg", "hitColor", "Couleur du viseur", pick = MINI.DispoPick("hitColor"), nil, "La forme suffit à le reconnaître : il ne se confond ni avec le contour de votre cible, ni avec la menace.", dep = { "hitMark", true } },
				{ "custom", ILL.PlatesNote, only = function() return ILL.PlatesText() ~= nil end },
				{ "note", "En donjon et en raid : le jeu dit qui chaque ennemi frappe. En champ de bataille, il le cache.", 18 },
			} },
			{ "Sort incanté sur moi", {
				{ "custom", ILL.CastOnMe },
				{ "check", "castOnMe", "On incante sur moi", "Pendant qu'un ennemi incante un sort sur vous (votre cible, votre focalisation, ou un ennemi proche quand les barres de nom sont affichées), votre case prend le repère que le jeu met sur ses barres de nom." },
				{ "check", "castTarget", "Nom du joueur visé", "Sur les cases Cible et Focalisation : le nom de celui sur qui le sort est incanté, à la couleur de sa classe." },
				{ "check", "castCC", "Sort important", "Quand votre cible ou votre focalisation incante un sort que le jeu juge important (gros dégâts, contrôle, soin puissant...), sa case prend une teinte, et la vôtre aussi quand un ennemi vous vise avec un tel sort. C'est le jeu qui décide : rien à tenir à jour." },
				{ "check", "interruptMe", "Qui a coupé mon sort", "Quand un ennemi interrompt votre sort, son nom s'affiche un instant au-dessus de vos cases. Le jeu le dit pour vos sorts seulement." },
				{ "seg", "castCCColor", "Teinte du sort important", pick = MINI.DispoPick("castCCColor"), nil, "Choisissez celle qui se distingue le mieux des autres couleurs de vos cases.", only = { "castCC", true } },
				{ "custom", ILL.Interrupt, only = { "interruptMe", true } },
				{ "note", "Le jeu ne dit pas à l'addon si le sort vous vise ni s'il est important : il le montre lui-même sur la case. Pour cela, pas de son possible.", 18 },
			} },
			{ "Allié sous Contrôle mental", master = "charmShow", {
				{ "check", "charmShow", "Allié sous Contrôle mental", "Sa case devient violette et rayée, avec un masque : il vous attaque. Elle reprend sa couleur dès qu'il est libéré.", desc = "Une case violette, rayée, avec un masque." },
				{ "custom", ILL.Charm },
				{ "note", "Ce que font vos raccourcis sur lui se choisit dans « Sorts et raccourcis », « Mes raccourcis sur : Allié contrôlé ».", 18 },
			} },
		} },
		{ name = "Buffs et répartition", family = "Groupe", rune = 8, intro = "Vos buffs sur les joueurs, et qui soigne ou buffe qui dans le groupe.", sections = {
			{ "Mes buffs sur les cases", tab = "Mes buffs", master = "missingBuffs", {
				{ "check", "missingBuffs", "Mes buffs sur la case", "En bas à droite de la case, avant le gros défensif (en bas à gauche en Barre et en Bandeau), seulement vos buffs à reposer sur ce joueur, gris à bord rouge : absent, perdu, ou bientôt fini. Un buff posé ne se montre pas, la case reste propre. Le même affichage hors combat, en combat et en champ de bataille.", desc = "Gris à bord rouge : à reposer. Un buff posé ne se montre pas." },
				{ "custom", ILL.BuffCells },
				{ "check", "uniqueLive", "Buffs uniques en temps réel", short = "Buff unique en temps réel", "Bouclier de terre, Gardien de peur, Épines, Serment de lumière : sur le joueur qui le porte, votre buff unique se montre en couleur avec ses charges, dessiné par le jeu, même en combat. Dessous attend son repère gris à bord rouge : dès que le buff tombe (charges épuisées, dissipé, fini), le repère apparaît, sans délai. Il quitte alors la rangée de vos soins.", desc = "En couleur avec ses charges ; gris dès qu'il tombe, même en combat.", dep = { "missingBuffs", true }, idle = ILL.NoUnique },
				{ "check", "combatBuffs", "En combat", "En combat (et contre un boss), le jeu cache les buffs : Lyorune garde ce qu'il a lu avant le combat et vos sorts réussis. Un buff revient en gris quand il finit bientôt, ou à la mort du joueur. Un buff dissipé en combat se voit à la fin du combat. Éteint : rien sur les cases en combat.", desc = "Gris à bord rouge : à reposer, d'après ce que Lyorune retient.", dep = { "missingBuffs", true } },
				{ "check", "pvpBuffs", "En champ de bataille", "Même chose en combat pendant un match. Hors combat, les buffs à reposer restent toujours montrés (lus ou retenus). Éteint : rien sur les cases en combat pendant un match.", desc = "Vos buffs à reposer, en combat pendant un match.", dep = { "missingBuffs", true } },
			} },
			{ "Buffs à poser", master = "buffPanel", {
				{ "check", "buffPanel", "Buffs manquants à poser", "Hors combat, chaque buff qui manque à un joueur est proposé : un clic le lui lance. Un groupe entier sans buff : une seule ligne pour la version de groupe. Un buff à poser sur une seule personne (Bouclier de terre, Épines, Gardien de peur) est proposé pour son porteur. Tout disparaît en combat et quand tout est posé. Une touche peut lancer le premier : raccourcis du jeu, AddOns, Lyorune." },
				{ "custom", ILL.BuffPanel }, -- (maquette : la bande, l'emplacement, les deux curseurs, la touche, puis la liste)
				{ "seg", "buffPlace", "Emplacement des buffs manquants", pick = MINI.DispoPick("buffPlace"), nil, "Avec les cadres : un bandeau fin sous le dernier groupe (le joueur, puis « +N autres » ou le sort), qui passe au buff suivant après chaque sort. Où vous voulez : une petite fenêtre à déplacer." },
				{ "step", "buffGroupAt", "Sort de groupe dès (joueurs sans le buff)", "Nombre de joueurs sans le buff, à portée du sort, à partir duquel une seule ligne « Tout le raid » lance la version de groupe (Prière de robustesse, Don du fauve...), qui touche tout le raid. Leurs cases montrent alors l'icône de cette version. Un joueur trop loin ne compte pas : il garde sa propre ligne. Bénédictions supérieures du paladin : une ligne par classe, le nombre se compte dans la classe.", idle = ILL.NoGroupBuff, desc = "Ex. : à 3, trois joueurs sans Marque du fauve donnent une seule ligne qui lance Don du fauve." },
				{ "step", "buffRenew", "Proposer à nouveau sous (secondes)", "Un buff qui finit dans moins de secondes que ce nombre est proposé comme s'il manquait, en gris sur la case : pratique avant un boss. Jamais avant le dernier quart d'un buff court. 0 : seulement quand il manque.", desc = "Au départ : 75 secondes avant la fin. 0 : seulement quand le buff manque." },
				{ "check", "spiritAll", "Esprit divin pour tout le monde", "Prêtre : Esprit divin et Prière d'Esprit sont proposés aussi pour les guerriers, les voleurs et les chasseurs, sur leurs cases comme dans les buffs à poser. L'Esprit leur rend de la vie plus vite, surtout hors combat. Éteint : seulement pour les joueurs à mana.", desc = "Aussi pour les guerriers, voleurs et chasseurs : l'Esprit leur rend de la vie plus vite.", idle = ILL.NoSpirit },
				{ "check", "combatKey", "En combat, la touche relance mon buff unique", short = "Touche de combat : mon buff unique", "En combat, la touche du prochain buff manquant relance votre buff unique (Bouclier de terre, Gardien de peur...) sur son porteur, choisi dans Mes buffs. Préparée juste avant le combat, par le nom du joueur : elle ne part jamais sur quelqu'un d'autre.", full = true, dep = { "buffPanel", true }, idle = ILL.NoUnique },
				{ "seg", "tankBuffs", "Buffs de tank (Fureur vertueuse)", nil, "Quand je tanke : proposés si votre spécialisation est celle d'un tank, si le groupe vous donne ce rôle, et aussi seul, ou en groupe sans rôle ni point de talent dépensé. Toujours : proposés dans toutes les spécialisations, même en groupe.", idle = ILL.NoTankBuff },
				{ "check", "tankBuffWarn", "Avertir si mon buff de tank reste posé", short = "Avertir : buff de tank sans être tank", "En groupe, hors combat, quand vous n'êtes pas le tank : un message à l'écran si votre buff de tank (Fureur vertueuse) est encore sur vous. Il attire les monstres sur vous. Sans effet avec « Toujours » : vous l'avez voulue partout.", desc = "Un message à l'écran, en groupe.", dep = { "tankBuffs", "TANK" }, idle = ILL.NoTankBuff },
				{ "check", "reagentWarn", "Composant de la version de groupe", short = "Composant manquant ou bas", "Sans chandelles, baies, poudre ou symboles dans vos sacs, la version de groupe (Prière de robustesse, Don du fauve, Illumination des arcanes, Bénédictions supérieures) ne peut pas partir : la version simple est proposée, joueur par joueur, avec « composant manquant » en orange. Quand il en reste peu, leur nombre s'affiche sur la ligne de groupe.", desc = "« Composant manquant » en orange, ou le nombre qui reste.", dep = { "buffPanel", true }, idle = ILL.NoGroupBuff },
				{ "step", "reagentLow", "Stock bas à partir de", "Composants restants à partir desquels leur nombre s'affiche sur la ligne de la version de groupe. 0 : jamais, seulement quand il n'en reste plus.", desc = "Au départ : 5. 0 : seulement quand il n'en reste plus.", dep = { { "reagentWarn", true }, { "buffPanel", true } }, idle = ILL.NoGroupBuff },
				{ "check", "auraOther", "Aura déjà portée par un autre paladin", short = "Aura d'un autre paladin : une autre", "Le jeu ne garde qu'une aura de chaque sorte sur un joueur. Si un autre paladin du groupe vous fait déjà porter la vôtre (Aura de dévotion...), une autre aura de votre liste est proposée à la place. Toutes déjà prises : rien n'est proposé.", desc = "Une autre aura de votre liste est proposée.", idle = ILL.NoOneEach },
				{ "check", "buffHideTaxi", "Cacher pendant un trajet en vol", short = "Caché en vol", "Sur un griffon ou une wyverne, le panneau des buffs manquants se cache : rien ne peut partir. Il revient à l'arrivée. Vos buffs à reposer restent sur les cases.", desc = "De retour à l'arrivée.", dep = { "buffPanel", true } },
				{ "custom", BuffWatchList },
			} },
			{ "Mes joueurs", tab = "Répartition", {
				{ "custom", ILL.Mine }, -- (maquette : la bande, mes groupes, mes joueurs choisis, trois cases, le bouton)
				{ "custom", AssignGroups },
				ListBox("assignPlayers", "Mes joueurs choisis", "Un tank, un joueur à surveiller. Tapez un nom puis Entrée, ou survolez sa case et tapez /lyorune pourmoi.", Z.CleanPinName),
				{ "check", "assignMark", "Repère sur mes joueurs", short = "Trait d'or sur mes joueurs", "Un trait doré au bord gauche de la case de chaque joueur dont vous vous occupez : vos groupes de raid et vos joueurs choisis. Rien ne s'affiche tant que vous n'avez rien choisi." },
				{ "check", "assignFade", "Estomper un peu les autres", "Les joueurs dont vous ne vous occupez pas sont un peu plus transparents. Votre propre case reste nette." },
				{ "check", "assignAccept", "Appliquer la répartition du chef", short = "Suivre la répartition du chef", "Le chef ou un assistant envoie qui soigne quoi et qui buffe quoi : vos repères et vos buffs suivent tout de suite, avec une ligne dans la discussion. Votre propre choix revient quand vous quittez le groupe. Décochée : les répartitions reçues sont ignorées. Pendant un combat de boss ou un match JcJ, le jeu bloque les messages : la répartition part avant.", dep = { "syncEnabled", true } },
				{ "button", "Répartir les soigneurs...", function() Z:OpenAssign() end, "Chef ou assistant : cochez ce que chaque soigneur soigne et envoyez-le avant le combat. Ceux qui ont Lyorune le voient sur leurs cases, et le soigneur prévu s'affiche au survol. Aussi : /lyorune repartir." },
			} },
			{ "Répartition des buffs", {
				{ "custom", BuffGroups }, -- déplacé de « Buffs à poser » (maquette s21)
				{ "custom", BlessingGrid },
				{ "check", "greaterBlessings", "Bénédictions supérieures", "Paladin : quand tous les joueurs d'une classe attendent la même bénédiction de vous, une seule ligne à son nom (Guerriers, Prêtres...) lance la version supérieure : elle touche toute la classe dans tout le raid, dure une heure comme la simple et demande un Symbole des rois. Les simples restent proposées si la classe est mélangée (un tank aux Rois, les autres à la Puissance), si un de ses joueurs n'est pas sur vos cases ou dans vos groupes à buffer, s'il porte déjà une autre bénédiction de vous, et en champ de bataille. À partir de combien de joueurs : « Sort de groupe dès ».", desc = "Un seul sort pour toute une classe qui attend la même. Classe mélangée : les simples.", dep = { "buffPanel", true }, idle = ILL.NoGreater },
				{ "check", "blessingSync", "Entente entre paladins", "Les paladins qui ont Lyorune s'annoncent leurs bénédictions avant le combat : aucun ne pose celle d'un autre sur le même joueur. Sans cette case, une bénédiction déjà posée par un autre paladin est tout de même respectée.", dep = { "syncEnabled", true }, idle = ILL.NoBlessing },
				{ "button", "Répartir les buffs...", function() Z:OpenBuffAssign() end, "Chef ou assistant : cochez les groupes que chacun buffe et la bénédiction que chaque paladin pose en premier, puis envoyez avant le combat. Aussi : /lyorune repartir buffs." },
			} },
		} },
		{ name = "Alertes", family = "Groupe", rune = 4, intro = "Annonces dans le chat, et les signaux de votre mana.", sections = {
			{ "Annonces dans le chat", {
				{ "custom", ILL.AlertScreen },
				{ "seg", "alertChannel", "Canal des annonces", short = "Canal", pick = MINI.DispoPick("alertChannel"), nil, "Dire : autour de vous, en /dire ; hors instance, le jeu interdit /dire à un addon, l'annonce part alors dans le canal du groupe ou du raid. Groupe ou raid : toujours dans le canal du groupe. Les annonces ne partent qu'en groupe, et s'affichent aussi en bleu en haut de votre écran. « Tester » envoie toujours en /dire si vous l'avez choisi : c'est vous qui cliquez.", desc = "Dans les textes, {mana} devient votre pourcentage de mana, {nom} le joueur relevé." },
			} },
			{ "Ma mana, faible puis remontée", {
				{ "custom", ILL.ManaCurve },
				{ "step", "manaThreshold", "Seuil de mana faible (%)", short = "Seuil de mana faible", "Sous ce seuil, l'annonce et le son de mana faible partent. Le son s'en sert aussi : ce seuil compte même si seul le son est coché.", idle = ILL.NoMana }, -- (Alerts.lua)
				{ "check", "manaAlert", "Annoncer quand ma mana est faible", short = "Annoncer ma mana faible", "Une annonce quand votre mana passe sous le seuil, en groupe : une toutes les 30 secondes au plus. Un sort refusé faute de mana en combat la déclenche aussi.", idle = ILL.NoMana },
				{ "check", "soundMana", "Son quand ma mana est faible", "Un son pour vous seul quand votre mana passe sous le seuil, même sans annonce.", idle = ILL.NoMana },
				AlertText("manaText", function() Z:Announce(Z:ManaText(Z.db.manaThreshold), true) end, { "manaAlert", true }, "low", "Texte de mana faible", ILL.NoMana),
				{ "check", "regenAlert", "Annoncer quand ma mana est remontée", short = "Annoncer ma mana remontée", "Après une mana faible, une annonce quand votre mana a remonté jusqu'au seuil de remontée : le groupe sait que vous êtes prêt à repartir.", idle = ILL.NoMana },
				{ "step", "regenThreshold", "Seuil de mana remontée (%)", short = "Seuil de mana remontée", "Toujours au moins 10 points au-dessus du seuil de mana faible : à 20 % de mana faible, la remontée part à 30 % au plus tôt.", dep = { "regenAlert", true }, idle = ILL.NoMana },
				AlertText("regenText", function() Z:Announce(Z:RegenText(ILL.RegenAt()), true) end, { "regenAlert", true }, "regen", "Texte de mana remontée", ILL.NoMana),
				{ "custom", RulerNote },
			} },
			{ "Résurrection", master = "resAlert", {
				{ "check", "resAlert", "Annoncer quand je ressuscite un joueur", "En groupe, une annonce avec le nom du joueur quand vous lancez une résurrection sur lui." },
				AlertText("resText", function() Z:Announce(Z:ResText(ILL.Raised()), true) end, { "resAlert", true }, "res", "Texte de résurrection"),
			} },
			{ "Allié sous Contrôle mental", master = "charmAlert", {
				{ "check", "charmAlert", "Signaler un allié sous Contrôle mental", short = "Signaler un allié contrôlé", "Un message à l'écran, pour vous seul, une fois par contrôle : le nom du joueur, un instant au-dessus de vos cases." },
				{ "custom", ILL.CharmAlert },
			} },
			{ "Signaux de ma mana", {
				{ "custom", ILL.Signals },
				{ "check", "fiveSecondRule", "Règle des 5 secondes sur ma case", "Après un sort qui coûte de la mana, le jeu coupe votre régénération pendant 5 secondes. Un trait fin sur votre case se vide pendant ce temps : quand il a disparu, votre mana remonte de nouveau.", desc = "Un trait qui se vide jusqu'au retour de la régénération.", idle = ILL.NoMana },
				{ "seg", "manaCost", "Coût du sort sur ma barre de mana", pick = MINI.CostPick, nil, "Pendant votre incantation, la mana que le sort va prendre, sur votre case. Sur la barre : cette part se détache au bout de votre barre de mana. En chiffres : son montant s'écrit à droite dans la barre ; toutes les barres de mana passent alors à 8 pixels de haut au moins, et une case très basse grandit un peu. Si la case est trop étroite, la barre le remplace. Un sort instantané ou canalisé paie dès le début : la mana qu'il vient de prendre se voit alors une seconde. Votre barre de mana doit être montrée (chapitre Apparence).", desc = "La mana que votre sort en cours va prendre.", dep = { "manaBars", "!OFF" }, idle = ILL.NoMana },
				{ "seg", "manaEdge", "Liseré de ma mana basse", pick = MINI.ManaEdgePick, nil, "Un liseré bleu doux au bord de l'écran, de plus en plus net à mesure que votre mana descend sous ce seuil. Le jeu le calcule lui-même : il marche en combat, même quand la mana est cachée.", desc = "Un liseré bleu doux au bord de l'écran.", idle = ILL.NoMana },
			} },
		} },
		{ name = "Champ de bataille", family = "Groupe", rune = 15, intro = "Ce qui ne sert qu'en champ de bataille : le drapeau, un profil par taille.", sections = {
			-- (maquette htmlBG, demande de l'auteur du 17/12/2026 : seulement ce qui ne sert qu'en JcJ ; ce qui sert aussi en
			-- donjon reste à sa place)
			{ "Porteur du drapeau", tab = "Drapeau", master = "flagMark", {
				{ "check", "flagMark", "Porteur du drapeau", "En champ de bataille, le joueur de votre groupe qui porte le drapeau a sur sa case le fanion du jeu, à la place de la couronne du chef : le drapeau de l'autre camp, ou le drapeau neutre. Un porteur ennemi pris pour cible ou en focalisation l'a aussi. Tout de suite, dans toutes les langues du jeu.", desc = "Le fanion du jeu sur la case du porteur." },
				{ "custom", ILL.Flag, dep = { "flagMark", true } },
				{ "custom", ILL.FlagOff, only = function() return ILL.FlagOffText() ~= nil end },
				{ "note", "Le jeu dit qui porte le drapeau, des deux côtés : rien à régler pour un nouveau champ de bataille.", 18 },
			} },
			{ "Un profil par taille", tab = "Profils", master = "bgSizes", {
				{ "check", "bgSizes", "Un profil par taille de champ de bataille", "10, 15 ou 40 joueurs par camp : une ligne de profils par taille.", desc = "10, 15 ou 40 joueurs par camp." },
				{ "custom", BattleGrid, dep = { "bgSizes", true } },
				{ "custom", ILL.BattleSizesNote },
				{ "custom", ILL.BattleAutoNote, only = function() return ILL.BattleAutoText() ~= nil end },
			} },
			{ "Ailleurs dans les options", tab = "Ailleurs", {
				{ "note", "Ces réglages servent aussi en champ de bataille, mais restent sur leur ligne : un clic y mène.", 18 },
				{ "custom", BattleLinks },
			} },
		} },
		{ name = "Profils et partage", family = "Partager", rune = 20, old = { "Profils" }, intro = "Vos profils, le partage avec vos amis et la synchronisation.", sections = {
			{ "Mes profils", tab = "Mes profils", {
				{ "custom", ProfileBox },
			} },
			{ "Profils automatiques", master = "autoProfile", {
				{ "check", "autoProfile", "Changer de profil tout seul", "Selon la taille du groupe, le champ de bataille et votre spécialisation, sans /reload. En combat, le changement attend la fin du combat." },
				{ "custom", ILL.Auto }, -- (maquette : la soirée, puis le tableau des règles)
				{ "custom", ProfileGrid },
				{ "custom", ILL.SizeProfiles, only = function() return true end }, -- (relue à chaque réglage changé)
				{ "custom", ILL.ZoneTitle },
				{ "custom", ILL.ZoneBand },
				{ "custom", ILL.ZoneNote, only = function() return true end }, -- (« only » en fonction : relue à chaque réglage changé)
				{ "check", "zoneProfile", "Profil dès l'entrée en instance", "En raid et en champ de bataille, Lyorune prend tout de suite le profil de la taille prévue, au lieu de changer pendant que le groupe se remplit.", dep = { "autoProfile", true } },
				{ "custom", ILL.BattleMovedNote, only = function() return ILL.BattleMovedText() ~= nil end },
			} },
			{ "Profils prêts à l'emploi", {
				{ "custom", ILL.Ready },
				{ "custom", PresetButtons },
			} },
			{ "Entre joueurs", tab = "Partager", master = "syncEnabled", {
				{ "check", "syncEnabled", "Synchronisation entre joueurs", "Messages invisibles entre joueurs qui ont Lyorune. Décochée : rien ne part, rien n'est lu. Pendant un combat de boss ou un match JcJ, le jeu les bloque : rien ne part." },
				{ "custom", ILL.Sync }, -- (maquette : le groupe et ce qui passe, puis les deux cases et la proposition)
				{ "check", "versionNotice", "Me prévenir si une version plus récente existe", short = "Prévenir d'une version plus récente", "Quand deux joueurs du groupe annoncent la même version plus récente que la vôtre, un message dans la discussion donne sa page officielle, une seule fois. Un seul joueur ne suffit pas : personne ne peut vous faire croire à une fausse version.", desc = "Un message dans la discussion, avec la page officielle de la version.", dep = { "syncEnabled", true } },
				{ "check", "acceptConfigs", "Accepter qu'on me propose une configuration", short = "Accepter les configurations", "Seulement d'un membre du groupe, de la guilde ou d'un ami. Rien n'est appliqué sans votre accord : une fenêtre vous demande.", dep = { "syncEnabled", true } },
				{ "custom", ILL.Offer }, -- (coupée : la bande le dit elle-même, pâle)
			} },
			{ "Donner et recevoir une configuration", {
				{ "custom", ShareBox },
			} },
			{ "Remise à zéro", {
				{ "custom", ResetBox },
			} },
		} },
		{ name = "Général et aide", family = "Partager", rune = 21, old = { "Aide", "Fenêtre et aide" }, intro = "La langue, les fenêtres de Lyorune, et de l'aide si besoin.", sections = {
			{ "Langue et mini-carte", tab = "Réglages", {
				{ "custom", ILL.Minimap, aside = true, width = ILL.GENERAL.MAP.W }, -- (maquette : la mini-carte à droite de la langue et de la case ; Layout)
				{ "cycle", "language", "Langue de Lyorune", short = "Langue de Lyorune (après /reload)", pick = ILL.PICK_LANG, width = ROW - ILL.GENERAL.MAP.W - 18, desc = "Le changement s'applique après /reload." },
				{ "check", "minimapButton", "Bouton sur la mini-carte", "Clic gauche : options. Clic droit : mode test. Faites-le glisser pour le déplacer. Un point d'or en haut à droite du bouton : une mise à jour a des nouveautés que vous n'avez pas lues (Maj + clic gauche pour les lire ; il s'en va quand vous les fermez).", full = true },
			} },
			{ "Fenêtres de Lyorune", {
				{ "cycle", "windowTheme", "Thème des fenêtres", short = "Thème des fenêtres (pas des cases) : un clic habille cette fenêtre", pick = ILL.PICK_WINDOW, nil, "Options, visite guidée et petites fenêtres (pas les cases). Moderne : net, ardoise, or du logo et runes de givre. Classique : comme les fenêtres du jeu. MMORPG : pierre sombre, cadre doré et runes gravées. Noël : une nuit du Voile d'hiver, forêt enneigée et cadre de métal du jeu, guirlande, bonshommes de neige et neige qui tombe. Classes : Songe d'émeraude (druide), Lumière et Ombre (prêtre), Lumière incarnée (paladin), Les Quatre Éléments (chaman) ; Ma classe prend celui de votre personnage (Moderne pour une autre classe).", desc = "Options, visite guidée et petites fenêtres (pas les cases)." },
				{ "custom", ILL.Windows }, -- (maquette : le logo et une fenêtre miniatures, sous les thèmes)
				{ "check", "magicEffects", "Effets magiques", "Lumière de soin, or et vert, qui traverse l'en-tête, animation du logo, particules de lumière, rune du chapitre ouvert qui s'allume, éclat sur la case témoin quand un réglage change. Jamais sur vos vraies cases de soin. Coupés par « Animations réduites ».", desc = "Lumière dans l'en-tête, animation du logo, étincelle quand un réglage change." },
				{ "check", "reduceMotion", "Animations réduites", "Seulement des fondus courts : runes fixes, logo immobile, rien ne bouge en boucle. La lueur au survol reste." },
				{ "check", "showRunes", "Inscription runique au bas de cette fenêtre", short = "Inscription runique en bas", "Passez la souris sur les runes pour lire leur traduction." },
				{ "seg", "logoAnimation", "Animation du logo", pick = ILL.PICK_LOGO, dep = { { "magicEffects", true }, { "reduceMotion", false } }, nil, "Autour du logo de cette fenêtre, aux couleurs des classes de soin. Aurore : des lueurs qui dérivent lentement, un reflet, des étincelles de soin. Sceau : quatre gemmes, une lumière passe de l'une à l'autre. Souffle : une onde de soin lente, d'une couleur à l'autre. Demande « Effets magiques », coupée par « Animations réduites ».", desc = "Aurore, Sceau ou Souffle, aux couleurs des classes de soin." },
			} },
			{ "Performances", master = "perfMode", {
				{ "check", "perfMode", "Mode performance", "Pour les grands raids ou un ordinateur modeste : portée vérifiée une fois par seconde au lieu de deux, icônes des soins et des affaiblissements regroupées (un dixième de seconde de retard au plus). Rien ne disparaît. Peut être gardé dans un profil de raid." },
				{ "custom", ILL.Perf }, -- (maquette : la frise, puis la mesure et son bouton)
				{ "custom", PerfMeasure },
			} },
			{ "Aide", tab = "Aide", {
				{ "custom", ILL.HelpBand }, -- (maquette : la fenêtre des nouveautés et le message d'erreur, puis les deux cases et les boutons)
				{ "seg", "newsMode", "Annoncer les nouveautés après une mise à jour", short = "Nouveautés après une mise à jour", nil, "Ligne dans le chat : une seule ligne à votre arrivée, avec le lien [Voir les nouveautés], et un point d'or sur le bouton de la mini-carte tant qu'elles ne sont pas lues. Fenêtre : la fenêtre des nouveautés s'ouvre une fois, quelques secondes après votre arrivée. Rien : aucun message. Toujours : le chiffre d'or du bouton Nouveautés, en haut de cette fenêtre, compte les versions à lire (aussi : Maj + clic sur le bouton de la mini-carte, /lyorune nouveautes).", desc = "Une ligne dans le chat, la fenêtre, ou rien." },
				{ "check", "errorNotice", "Me prévenir quand Lyorune rencontre une erreur", short = "Prévenir d'une erreur", "Un seul message discret par session, jamais de fenêtre. Décoché : aucun message ; l'erreur reste dans le journal d'erreurs.", desc = "Un seul message discret par session, jamais de fenêtre." },
				{ "buttons", {
					{ "button", "Aide et signalement", function() Z:ShowHelp() end, "Signaler un bug, le journal d'erreurs, et où écrire à l'auteur (Discord, CurseForge, GitHub). Aussi : le bouton « Un souci ? » en haut de cette fenêtre, /lyorune souci." },
				} },
			} },
			{ "Lire une case", {
				{ "custom", ILL.ReadBand }, -- (maquette : chaque couleur sur une vraie case, cinq par rangée)
			} },
			{ "Commandes", {
				{ "custom", CommandList },
			} },
		} },
		{ name = "Les amis de Lyorune", family = "Partager", rune = 7, intro = "Lyorune en chiffres, le canal des soigneurs, votre carnet et un grand merci.", sections = {
			{ "Lyorune en chiffres", tab = "Chiffres et canal", {
				{ "custom", ILL.FriendsNumbers },
			} },
			{ "Canal des soigneurs", {
				{ "custom", ILL.ChannelBand }, -- (maquette : la discussion, puis une case par langue et les règles)
				{ "check", "channelFR", "Canal en français", "Rejoint le canal du jeu « LyoruneFR », pour échanger entre soigneurs en français : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/5 Bonjour). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneFR », pour parler soins et Lyorune." },
				{ "check", "channelEN", "Canal en anglais", "Rejoint le canal du jeu « LyoruneEN », pour échanger entre soigneurs en anglais : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/6 Hello). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneEN », pour parler soins et Lyorune en anglais." },
				{ "check", "channelDE", "Canal en allemand", "Rejoint le canal du jeu « LyoruneDE », pour échanger entre soigneurs en allemand : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/7 Hallo). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneDE », pour parler soins et Lyorune en allemand." },
				{ "check", "channelES", "Canal en espagnol", "Rejoint le canal du jeu « LyoruneES », pour échanger entre soigneurs en espagnol : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/8 Hola). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneES », pour parler soins et Lyorune en espagnol." },
				{ "check", "channelPT", "Canal en portugais", "Rejoint le canal du jeu « LyorunePT », pour échanger entre soigneurs en portugais : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/9 Olá). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyorunePT », pour parler soins et Lyorune en portugais." },
				{ "check", "channelKO", "Canal en coréen", "Rejoint le canal du jeu « LyoruneKO », pour échanger entre soigneurs en coréen : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/10 Hello). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneKO », pour parler soins et Lyorune en coréen." },
				{ "check", "channelZH", "Canal en chinois simplifié", "Rejoint le canal du jeu « LyoruneZH », pour échanger entre soigneurs en chinois simplifié : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/10 Hello). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneZH », pour parler soins et Lyorune en chinois simplifié." },
				{ "check", "channelTW", "Canal en chinois traditionnel", "Rejoint le canal du jeu « LyoruneTW », pour échanger entre soigneurs en chinois traditionnel : façons de jouer, spécialisations, astuces. Vous y écrivez avec son numéro, comme dans tout canal (/10 Hello). Décochée : Lyorune quitte le canal. Vaut pour tous vos personnages.", desc = "Le canal « LyoruneTW », pour parler soins et Lyorune en chinois traditionnel." },
				{ "custom", ILL.ChannelRules },
			} },
			{ "Votre carnet", tab = "Carnet et merci", master = "notebook", {
				{ "check", "notebook", "Tenir mon carnet", "Compte vos soins, vos résurrections et vos buffs réussis, pour chaque personnage, d'où qu'ils partent : cases, barres, macros, touches. Les dissipations ne comptent pas. Rien n'est envoyé : le carnet reste sur votre ordinateur.", desc = "Vos soins, résurrections et buffs réussis, par personnage." },
				{ "custom", ILL.TallyBand }, -- (maquette : le tableau et la ligne du bilan, puis la case et la remise à zéro)
				{ "check", "tallyExit", "Bilan en sortant d'un donjon", "En sortant d'un donjon ou d'un raid, une ligne dans la discussion donne son nom, sa durée et vos soins, résurrections et buffs dedans, puis ceux du jour (depuis votre connexion). Rien quand vous sortez mort, pour revenir après un wipe.", dep = { "notebook", true } },
				{ "custom", ILL.NotebookReset },
			} },
			{ "Un mot de BellaDroode", {
				{ "custom", ILL.AuthorWord },
			} },
			{ "Merci", {
				{ "custom", ILL.ThanksWall },
				{ "custom", ILL.ThanksNote },
			} },
		} },
	}
end

-- Chapitre où se règle un réglage, lu dans la liste ci-dessus : la copie d'une partie d'un profil s'en sert
-- (Share.lua). Calculé une seule fois, au premier besoin.
local settingChapter, settingName
function Z.TabOfSetting(key)
	if not settingChapter then
		settingChapter, settingName = {}, {}
		EachSetting(Chapters(), function(item, _, chapter)
			settingChapter[item[2]] = chapter.name
			settingName[item[2]] = L[item.short or item[3]] -- le nom montré dans la page
		end)
	end
	return settingChapter[key]
end

-- Nom d'un réglage tel que la page le montre (bulle d'un dessin qui y mène), nil s'il n'a pas de ligne
function Z.SettingName(key)
	return Z.TabOfSetting(key) and settingName[key]
end

-- Un chapitre par son nom ou un ancien nom (« Me montrer dans <chapitre> » des nouveautés, Changes.lua) : son
-- nom d'aujourd'hui et sa rune, nil s'il n'existe plus. Lu une seule fois dans la liste, au premier besoin.
local chapterInfo
function Z.ChapterInfo(name)
	if not chapterInfo then
		chapterInfo = {}
		for _, chapter in ipairs(Chapters()) do
			local info = { name = chapter.name, rune = chapter.rune }
			chapterInfo[chapter.name] = info
			for _, old in ipairs(chapter.old or {}) do chapterInfo[old] = info end
		end
	end
	return chapterInfo[name]
end

----------------------------------------------------------------------------------------------------
-- Fenêtre, barre latérale, pages qui défilent et recherche
----------------------------------------------------------------------------------------------------
-- Un chapitre par son nom, ou par l'ancien nom de son onglet
local function ChapterIndex(name)
	for i, chapter in ipairs(chapters) do
		if chapter.name == name then return i end
		for _, old in ipairs(chapter.old or {}) do
			if old == name then return i end
		end
	end
end

-- Range la page entière de haut en bas : chaque partie sous son titre, l'une sous l'autre. page.tabY : la hauteur
-- où commence chaque onglet (le titre de sa première partie), où un clic sur l'onglet fait défiler.
local SECTION_GAP = 14 -- au-dessus du titre d'une partie, sauf la première
local BOTTOM_MARGIN = 24 -- sous le dernier réglage d'un chapitre, dans chaque thème (maquette, s30)
-- Deux cases simples qui se suivent dans une partie partagent une ligne (part.half) : la première à gauche, la
-- seconde dans la colonne de droite.
-- Une ligne qui paraît peut changer de hauteur et rappeler Layout (Fit) : ce rangement-là a tout posé, celui-ci s'arrête.
local function Layout(page)
	local pass = (page.pass or 0) + 1
	page.pass = pass
	local y, left = page.top, nil -- left : case simple posée seule à gauche, qui attend sa voisine
	local aside -- dessin posé à droite des lignes de sa partie (item.aside : la mini-carte), qui descend à côté d'elles
	local gone = {} -- parties cachées par leur « hide » (lu une fois par partie ; gardé pour RefreshPage)
	page.gone = gone
	if page.hides then
		for s, section in ipairs(page.sections) do gone[s] = section.hide and section.hide() or nil end
	end
	for _, part in ipairs(page.parts) do
		local only = part.item and part.item.only
		part.hidden = only and not DepOk(only) or nil -- réglage propre à un autre choix
		if gone[part.section] or part.hidden then
			part.widget:Hide()
			if part.hidden and not part.half then left = nil end -- (deux cases simples ne se rejoignent pas par-dessus elle)
		else
			if aside and aside.section ~= part.section then -- la partie suivante commence sous le dessin
				y = math.min(y, aside.bottom - 8)
				aside = nil
			end
			part.widget:Show()
			if page.pass ~= pass then return end
			part.widget:ClearAllPoints()
			if part.item and part.item.aside then
				part.widget:SetPoint("TOPRIGHT", page.content, "TOPLEFT", ROW, y)
				part.y = -y
				aside = { section = part.section, bottom = y - part.widget:GetHeight() }
			elseif part.half and left and left.section == part.section then
				part.widget:SetPoint("TOPLEFT", page.content, "TOPLEFT", ROW - LINE.HALF, -left.y)
				part.y = left.y
				y = math.min(y, -left.y - part.widget:GetHeight() - 8)
				left = nil
			else
				y = y - (part.before or 0)
				part.widget:SetPoint("TOPLEFT", page.content, "TOPLEFT", 0, y)
				part.y = -y
				if part.opens then page.tabY[part.tab] = -y end
				y = y - part.widget:GetHeight() - 8 -- une ligne compacte : sa phrase est dans « À quoi ça sert »
				left = part.half and part or nil
			end
		end
	end
	if aside then y = math.min(y, aside.bottom - 8) end
	page.used = -y -- hauteur occupée (contrôlée par les tests)
	page.scroll:SetContentHeight(-y - 8 + BOTTOM_MARGIN)
end

-- Réglage grisé ou rallumé : fondu de 0,2 s quand la page est à l'écran (partie coupée par l'interrupteur de son
-- titre, ou réglage parent coupé). La ligne prend tout de suite son opacité ; l'animation Alpha du jeu remplace
-- l'opacité le temps du passage (une texture à 0 montrée par une animation de 1 à 1).
local function Dim(part, dimmed, live)
	local widget, was = part.widget, part.dimmed
	part.dimmed = dimmed
	-- bande d'illustration : grisée sous un voile, jamais transparente sur la page du thème
	if widget.isBand then return widget.SetOff(dimmed, live and was ~= nil and was ~= dimmed) end
	widget:SetAlpha(dimmed and DIMMED or 1)
	if was == nil or was == dimmed or not live then return end
	if not widget.dimFade then
		widget.dimFade = widget:CreateAnimationGroup()
		widget.dimAnim = UI.AlphaAnim(widget.dimFade, 1, 1, 0.2)
	end
	widget.dimFade:Stop()
	widget.dimAnim:SetFromAlpha(dimmed and 1 or DIMMED)
	widget.dimAnim:SetToAlpha(dimmed and DIMMED or 1)
	widget.dimFade:Play()
end

-- Réglages dépendants : grisés quand leur réglage parent les rend sans effet. Ils restent réglables (on peut
-- préparer une valeur avant d'allumer le réglage parent).
local function ApplyDeps(page)
	local live = page.scroll:IsVisible() -- page à l'écran : fondu
	local relayout
	for _, part in ipairs(page.parts) do
		local dep = part.item and part.item.dep
		-- idle : sans effet pour ma classe (Sort de groupe dès sans version de groupe, entente sans être paladin)
		local idle = part.item and part.item.idle
		if dep or idle then Dim(part, (dep and not DepOk(dep)) or (idle and idle()) or false, live) end
		local only = part.item and part.item.only
		if only and (not DepOk(only) or nil) ~= part.hidden then relayout = true end
		-- phrase calculée (« Taille des cases ») déjà à l'écran : son texte suit le réglage (OnShow ne repart pas ;
		-- cachée, OnShow la refera)
		-- (show : un côté de « Mes raccourcis sur », RefreshClicks et RefreshPage s'en chargent déjà)
		if type(only) == "function" and not part.item.show and not part.hidden and part.widget.Update and part.widget:IsVisible() then part.widget:Update() end
	end
	if relayout and page.Relayout then page.Relayout() end -- un réglage propre à un choix paraît ou disparaît
end

-- « Rétablir cette page » : chaque réglage du chapitre reprend sa valeur d'installation. Les listes, les clics,
-- les coins et les profils ne sont pas touchés. Un seul rafraîchissement des cadres, à la fin.
local function ResetChapter(chapter)
	local clicks
	EachSetting({ chapter }, function(item)
		local key = item[2]
		if IsChanged(key) then
			local value = Z.defaults[key]
			Z.db[key] = type(value) == "table" and CopyTable(value) or value
			if CLICK_OPTIONS[key] then clicks = true end
		end
	end)
	Z:Refresh()
	Z:RefreshAlerts()
	if clicks then Z:ApplyClicks() end
	if chapter.page then RefreshPage(chapter.page) end
	AfterChange()
end

-- En-tête de la page, à droite du nom : « Rétablir cette page », un lien d'or (maquette), montré seulement si le
-- chapitre a un réglage changé ; deux clics, le premier demande confirmation
local function ResetLine(chapter, page)
	local line = CreateFrame("Frame", nil, page.head)
	line:SetSize(200, 24)
	line:SetPoint("TOPRIGHT", 0, -2)
	line.button = ArmedButton(line, "Rétablir cette page", "Cliquez encore pour confirmer", nil,
		function() ResetChapter(chapter) end, "gold")
	line.button:SetPoint("RIGHT")
	line.button.tip = L["Chaque réglage de ce chapitre reprend sa valeur d'installation. Vos listes, vos textes d'annonce, vos raccourcis et vos profils ne changent pas."]
	page.reset = line
end

-- Après chaque changement : le chiffre de chaque chapitre, le grisage des réglages dépendants des pages déjà
-- construites, « Rétablir cette page » qui paraît ou disparaît dans l'en-tête, et la lumière
-- de la rune du chapitre ouvert (effets magiques allumés ou coupés)
AfterChange = function()
	if not chapters then return end
	for _, chapter in ipairs(chapters) do
		chapter.changes = ChapterChanges(chapter)
		if chapter.button then
			chapter.button:SetCount(chapter.changes)
			chapter.button:Light()
		end
		local page = chapter.page
		if page then
			ApplyDeps(page)
			if page.reset then page.reset:SetShown(chapter.changes > 0) end
			-- bandes de la page à l'écran seulement (fenêtre fermée ou autre chapitre : rien n'est redessiné)
			if page.bands and window and window:IsShown() and page.scroll:IsShown() then
				for _, band in ipairs(page.bands) do BandChanged(band) end -- (à leur tour : pas dans l'image du clic)
			end
			if page.looks and window and window:IsShown() and page.scroll:IsShown() then
				local look = ILL.LookState() -- (seulement si l'allure des cases a changé)
				for _, picks in ipairs(page.looks) do
					if picks.lookState ~= look then picks.lookState = look picks:Update() end
				end
			end
		end
	end
	UpdateFoot()
	if window and window.UpdateProfile then window.UpdateProfile() end
end

local ShowTab, FollowTab -- onglets d'un chapitre (plus bas)

-- Onglets du chapitre, sous sa phrase, sur une ou plusieurs rangées selon la longueur des noms et l'écart du thème
-- (UI.TabGap) : une partie qui porte « tab = nom » ouvre un onglet, les suivantes le partagent. Un chapitre sans
-- onglet tient sur un écran : pas de rangée d'onglets. Replacés à chaque thème (PlacePages) ; renvoie la hauteur prise.
-- page.tabOf[s] : l'onglet qui mène à la partie s (1 pour une partie d'avant le premier onglet, ou sans onglet).
local TABS_Y = -54
local function LayTabs(page)
	if #page.tabs == 0 then return 0 end
	local x, rows, gap = 0, 1, UI.TabGap()
	for _, tab in ipairs(page.tabs) do
		local width = tab:GetWidth()
		if x > 0 and x + width > PAGE_W then x, rows = 0, rows + 1 end
		tab:SetPoint("TOPLEFT", x, TABS_Y - (rows - 1) * TAB_H)
		x = x + width + gap
	end
	page.tabLine:SetPoint("TOPLEFT", 0, TABS_Y - rows * TAB_H + 1)
	page.tabLine:SetPoint("TOPRIGHT", 0, TABS_Y - rows * TAB_H + 1)
	return rows * TAB_H
end
local function PartTabs(page, chapter)
	page.tabs, page.tabOf = {}, {}
	for s, section in ipairs(chapter.sections) do
		page.tabOf[s] = math.max(#page.tabs, 1)
		if section.tab then
			local t = #page.tabs + 1
			page.tabs[t] = UI.Tab(page.head, L[section.tab], function() ShowTab(page, t) end)
			page.tabOf[s] = t
		end
	end
	if #page.tabs > 0 then page.tabLine = UI.TabLine(page.head) end -- un trait sous les onglets
end

-- Page d'un chapitre, construite à sa première ouverture. En haut, fixe : la rune du chapitre, son nom, sa phrase,
-- « Rétablir cette page » et les onglets de ses parties ; dessous, la partie ouverte, qui défile. Le chapitre
-- s'ouvre sur sa première partie ; l'onglet choisi reste ouvert pendant la partie de jeu.
-- Bas d'une page de chapitre : au-dessus du pied, et de l'ornement du bas de la page de parchemin s'il y en a une
-- Haut du pied : relevé au-dessus du bord du bas d'un cadre épais (MMORPG)
local function Foot()
	return FOOT + UI.FootLift()
end
-- Haut du corps de la fenêtre (barre latérale, page, case témoin) : sous l'en-tête, descendu avec lui sous la barre
-- de titre et la guirlande de Noël
local function Top()
	return HEAD + UI.HeadDrop(window)
end
local function PlaceScroll(scroll)
	scroll:SetPoint("BOTTOMRIGHT", -WITNESS - 8, Foot() + UI.PageMargin("bottom"))
end
-- En-tête d'une page (rune, nom, phrase, puis ses onglets, replacés selon le thème) et la partie qui défile dessous,
-- sous l'en-tête de la fenêtre ; refait à chaque thème (PlacePages)
local function PlacePage(page)
	local y, height = Top(), -TABS_Y + LayTabs(page) + 8
	page.head:SetHeight(height)
	page.head:SetPoint("TOPLEFT", SIDE + 28, -y - 10)
	page.scroll:SetPoint("TOPLEFT", SIDE + 28, -y - 10 - height)
	PlaceScroll(page.scroll)
end

-- Ordre des lignes d'une partie : tout est visible (retour d'essai du 05/12/2026 : les onglets suffisent) ; les
-- réglages plus rares viennent après les courants. L'interrupteur du titre reste à sa place (il va dans le titre).
function LINE.Order(section)
	local order, fine = {}, {}
	for _, item in ipairs(section[2]) do
		if item.fine and item[2] ~= section.master then fine[#fine + 1] = item else order[#order + 1] = item end
	end
	for _, item in ipairs(fine) do order[#order + 1] = item end
	return order
end

local function BuildChapter(index)
	local chapter = chapters[index]
	if chapter.page then return chapter.page end
	-- En-tête et partie ouverte s'écrivent à l'encre sur la page de parchemin du MMORPG (UI.InkZone)
	local head = UI.InkZone(CreateFrame("Frame", nil, window))
	head:SetWidth(PAGE_W)
	local scroll = UI.Scroll(window, true) -- placés par PlacePage, plus bas : la case témoin occupe la droite ; en
	-- bas, la place des ornements de la page de parchemin
	-- Toute la page, de l'en-tête au bas de la partie ouverte (la visite guidée l'encadre)
	local area = CreateFrame("Frame", nil, window)
	area:SetPoint("TOPLEFT", head)
	area:SetPoint("BOTTOMRIGHT", scroll)
	scroll:Hide() -- montrées par Select, avec leur en-tête
	head:Hide()
	area:Hide()
	local content = scroll.content
	content.tabIndex = index
	local page = { scroll = scroll, head = head, area = area, content = content, parts = {}, top = -6, tab = 1 }
	chapter.page = page
	content.page = page -- (une partie dessinée à part retrouve son titre : « Vos raccourcis » suit la spécialisation)

	page.rune = UI.Paint(UI.Rune(head, "ARTWORK", chapter.rune, 30), "gold")
	page.rune:SetPoint("TOPLEFT", 2, -4)
	page.title = UI.Title(head, 20)
	page.title:SetPoint("TOPLEFT", 46, -2)
	page.title:SetText(L[chapter.name])
	page.intro = UI.Label(head, 12, nil, "dim")
	page.intro:SetPoint("TOPLEFT", 46, -30)
	page.intro:SetText(L[chapter.intro])
	PartTabs(page, chapter)
	PlacePage(page)
	page.tabY, page.tabTitle, page.titles = {}, {}, {}
	if page.tabs[1] then UI.SetTab(page.tabs[1], true) end
	-- (la fenêtre rouverte avant la fin des dessins : ils reprennent leur tour)
	scroll:HookScript("OnShow", function() ILL.Arrive() end)
	scroll.OnScrolled = function() FollowTab(page) ILL.Arrive() end -- l'onglet s'allume en suivant la lecture, les vignettes se dessinent

	-- Page entière : chaque partie sous son titre, l'une sous l'autre (part.tab : l'onglet qui y mène)
	-- section.bare : une partie sans titre (le profil en haut de l'Accueil) ; section.more() : la suite du titre
	-- (« Dernière version : 1.65.4 ») ; section.hide() : la partie disparaît avec son titre (Layout)
	page.sections, page.Relayout = chapter.sections, function() Layout(page) end
	for s, section in ipairs(chapter.sections) do
		local tab = page.tabOf[s]
		local title = not section.bare and Heading(content, section[1])
		if title then
			if section.more then title.label:SetText(L[section[1]] .. section.more()) end
			local head = { widget = title, tab = tab, section = s, title = true, opens = section.tab and true, before = s > 1 and SECTION_GAP or 0 }
			title.part = head
			page.titles[s] = title
			if section.tab then page.tabTitle[tab] = title end -- titre qui s'éclaire au clic sur l'onglet
			page.parts[#page.parts + 1] = head
		end
		if section.hide then page.hides = true end
		local order = LINE.Order(section)
		for _, item in ipairs(order) do
			-- Un réglage qui échoue est noté au journal et ne cache pas les suivants
			Z:Try("option " .. tostring(type(item[2]) == "string" and item[2] or item[1]), function()
				local master = section.master and item[2] == section.master
				local widget = BuildItem(content, item, item.width or ROW, master) -- (width : ligne plus courte, à côté d'une part « aside »)
				if master then return TitleSwitch(title, widget) end -- dans le titre
				local part = { widget = widget, item = item, tab = tab, section = s }
				widget.part = part
				widget.Relayout = function() Layout(page) end -- Fit : la ligne a changé de hauteur
				if item.half or item[1] == "check" and not item.full and widget.label:GetStringWidth() <= LINE.HALF - LINE.NAME_X - 4 then
					part.half = true -- case simple : sur deux colonnes avec sa voisine (full : seule sur sa ligne)
					widget:SetWidth(LINE.HALF)
				end
				page.parts[#page.parts + 1] = part
				if widget.look or (type(item.pick) == "table" and item.pick.look) then -- vignettes à vraies cases (Apparence)
					page.looks = page.looks or {}
					page.looks[#page.looks + 1] = widget
				end
				if widget.isBand then -- bande d'illustration : suit les réglages qu'elle montre (AfterChange)
					page.bands = page.bands or {}
					page.bands[#page.bands + 1] = widget
				end
			end)
		end
	end
	-- chapitre qui porte des réglages (pas l'Accueil : un seul, sa rune d'or suffit)
	if content.settings and chapter.name ~= "Accueil" then ResetLine(chapter, page) end
	chapter.changes = ChapterChanges(chapter)
	Layout(page) -- (avant ApplyDeps : les lignes propres à un choix sont déjà rangées, la page ne l'est qu'une fois)
	ApplyDeps(page)
	return page
end

-- La page entre en fondu en montant de 6 pixels (0,2 s) ; simple fondu en animations réduites
local function Enter(scroll)
	if not scroll.enter then
		scroll.enter = scroll:CreateAnimationGroup()
		scroll.drop = scroll.enter:CreateAnimation("Translation")
		scroll.drop:SetDuration(0)
		scroll.drop:SetOrder(1)
		scroll.rise = scroll.enter:CreateAnimation("Translation")
		scroll.rise:SetDuration(0.2)
		scroll.rise:SetSmoothing("OUT")
		scroll.rise:SetOrder(2)
		scroll.fade = UI.AlphaAnim(scroll.enter, 0, 1, 0.2, "OUT", 2)
	end
	local calm = UI.Calm()
	scroll.drop:SetOffset(0, calm and 0 or -6)
	scroll.rise:SetOffset(0, calm and 0 or 6)
	scroll.fade:SetDuration(calm and 0.15 or 0.2)
	scroll.enter:Stop()
	scroll.enter:Play()
end

-- Allume l'onglet t. Seuls deux onglets changent d'état (un changement de thème les restyle tous, UI.ApplySkin).
local function LightTab(page, t)
	if page.tab == t or not page.tabs[t] then return end
	if page.tabs[page.tab] then UI.SetTab(page.tabs[page.tab], false) end
	page.tab = t
	UI.SetTab(page.tabs[t], true)
end

-- Onglet qui suit la lecture : le dernier dont le titre est passé sous le haut de la page (à 60 pixels près) ; tout
-- en bas de la page, le dernier onglet si son titre est en vue (sa partie peut être trop courte pour monter jusqu'en
-- haut). Appelé seulement quand la page défile ; pas pendant le défilement d'un clic sur un onglet (page.pinned).
FollowTab = function(page)
	if not page.tabs[2] or page.pinned then return end
	local scroll, at, last = page.scroll, 1, #page.tabs
	local offset = scroll.offset
	if offset > 0 and offset >= scroll:Range() - 2 and (page.tabY[last] or math.huge) - offset < (scroll:GetHeight() or 0) then
		at = last
	else
		for t = 2, last do -- les titres des onglets vont de haut en bas
			if (page.tabY[t] or math.huge) - offset >= 60 then break end
			at = t
		end
	end
	LightTab(page, at)
end

-- Un clic sur un onglet fait défiler la page jusqu'au titre de sa première partie et l'allume, même si la page ne
-- peut pas défiler assez loin pour que ce titre monte en haut
ShowTab = function(page, tab)
	if not page.tabs[tab] then return end
	page.pinned = true
	page.scroll:ScrollTo((page.tabY[tab] or 0) - 4)
	page.pinned = nil
	LightTab(page, tab)
	LightTitle(page.tabTitle[tab])
end

local current
-- Ouvre un chapitre, par son numéro ou son nom (Z:ToggleOptions("Clics")). La fenêtre rouvre le dernier chapitre
-- pendant la partie ; il n'est pas sauvé : chaque connexion ou /reload ouvre l'Accueil (retour d'essai).
local function Select(index, quiet)
	if type(index) == "string" then index = ChapterIndex(index) or 1 end
	if not chapters[index] then index = 1 end
	local page = BuildChapter(index)
	local changed = current ~= index
	current = index
	for i, chapter in ipairs(chapters) do
		local other = chapter.page
		if other and i ~= index then
			other.scroll:Hide()
			other.head:Hide()
			other.area:Hide()
		end
		chapter.button:SetActive(i == index)
	end
	ApplyDeps(page) -- avant de montrer la page : un changement fait ailleurs ne joue pas de fondu à l'ouverture
	page.scroll:Show()
	page.head:Show()
	page.area:Show()
	RefreshPage(page) -- chaque ligne suit les changements faits ailleurs (profil, partage, liste)
	AfterChange()
	ILL.Arrive()
	if Z.QueueBuffPanel then Z:QueueBuffPanel() end -- chapitre Buffs et répartition : l'exemple des buffs manquants (Buffs.lua)
	if changed and not quiet then
		Enter(page.scroll)
		Enter(page.head)
	end
	if picker then picker:Hide() end
	return page
end

-- Montre un élément d'une page : son chapitre, la page entière (recherche, aller à un réglage, visite guidée) ;
-- l'appelant fait défiler jusqu'à lui (l'onglet suit). Renvoie la page, la ligne qui le porte (lui-même, ou la ligne dessinée à part qui le
-- contient) et l'élément de cette ligne ; rien si l'élément n'est sur aucune page.
local function Reveal(widget)
	local holder = widget
	while holder and not holder.part do holder = holder:GetParent() end
	local part = holder and holder.part
	local index = part and holder:GetParent() and holder:GetParent().tabIndex
	if not index then return end
	return Select(index), part, holder
end

-- Valeur actuelle d'un réglage trouvé par la recherche, en mots (nil pour une couleur ou une liste)
local function SearchValue(entry)
	if not entry.key then return end
	local value = Z.db[entry.key]
	local text = entry.item and ValueText(entry.item, value) or UI.Describe(entry.key, value)
	if text and text ~= "" then return text end
end

-- Entrées de recherche d'un chapitre pas encore construit, lues dans sa description : les mêmes noms et aides que sa
-- page inscrirait (Register). unbuilt : le résultat cliqué construit sa page, puis retrouve sa ligne (Go).
function LINE.Words(index)
	local chapter = chapters[index]
	if chapter.words then return chapter.words end
	local words = {}
	local function Add(label, more, item)
		local entry = { text = Plain(L[label]), more = Plain(more), chapter = index, label = L[label], item = item,
			key = item and item[2], unbuilt = true }
		words[#words + 1] = entry
		return entry
	end
	local function Button(item) Add(item[2], item[4] and L[item[4]]) end
	for _, section in ipairs(chapter.sections) do
		for _, item in ipairs(LINE.Order(section)) do
			if SETTING_KINDS[item[1]] then
				local _, help, desc = LINE.Texts(item)
				Add(item[3], desc .. " " .. help, item)
			elseif item[1] == "button" then
				Button(item)
			elseif item[1] == "buttons" then
				for _, sub in ipairs(item[2]) do Button(sub) end
			else
				for _, find in ipairs(item.find or LINE.FIND[item[2]] or {}) do
					local help = find[2]
					local entry = Add(find[1], type(help) == "function" and help() or help and L[help])
					entry.key, entry.list, entry.Hidden = find.key, find.list, find.Hidden
				end
			end
		end
	end
	chapter.words = words
	return words
end
-- Toutes les entrées, dans l'ordre des chapitres : celles des pages construites, la description des autres
function LINE.Entries()
	-- (gardée d'une lettre tapée à l'autre ; une page construite ajoute ses entrées à searchIndex)
	if LINE.entries and LINE.entriesOf == #searchIndex then return LINE.entries end
	local all, built = {}, {}
	for _, entry in ipairs(searchIndex) do
		if entry.chapter then
			built[entry.chapter] = built[entry.chapter] or {}
			table.insert(built[entry.chapter], entry)
		else
			all[#all + 1] = entry -- (hors des pages : « Mode test »)
		end
	end
	for i, chapter in ipairs(chapters) do
		for _, entry in ipairs(chapter.page and built[i] or not chapter.page and LINE.Words(i) or {}) do all[#all + 1] = entry end
	end
	LINE.entries, LINE.entriesOf = all, #searchIndex
	return all
end
-- L'entrée d'une page construite qui répond à une entrée de description (les noms sont uniques)
function LINE.Built(entry)
	if not entry.unbuilt then return entry end
	BuildChapter(entry.chapter)
	for _, other in ipairs(searchIndex) do
		if other.chapter == entry.chapter and other.label == entry.label then return other end
	end
end

-- Recherche (Ctrl F) : les chapitres dont le nom ou un ancien nom contient le texte tapé, puis les réglages dont
-- le nom le contient, puis ceux dont l'explication le contient. Chaque résultat dit son chapitre et la valeur
-- actuelle du réglage. Un clic ouvre le chapitre et l'onglet, fait défiler jusqu'au
-- réglage et le fait clignoter.
local RESULT_W = 340
local function BuildSearch()
	local results = CreateFrame("Frame", nil, window)
	results:SetFrameStrata("FULLSCREEN_DIALOG")
	results:SetSize(RESULT_W, 10)
	results.bg = UI.Paint(UI.Tex(results, "BACKGROUND"), "bg", 0.98)
	results.bg:SetAllPoints()
	results.border = UI.Border(results, 1)
	UI.Paint(results.border, "line")
	results.rows = {}
	results:Hide()

	local flash = UI.Paint(UI.Tex(window, "OVERLAY"), "accent", 0.35)
	flash:Hide()
	window.flash = flash

	local edit = UI.Edit(window, 230)
	-- placée par PlaceHeader (Build). Loupe du jeu à gauche (texture vérifiée sur Forever)
	edit:SetTextInsets(24, 6, 0, 0) -- pas sur la loupe (le rappel « Ctrl F » part dès la saisie)
	edit.glass = UI.Paint(edit:CreateTexture(nil, "OVERLAY"), "dim")
	edit.glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
	edit.glass:SetSize(14, 14)
	edit.glass:SetPoint("LEFT", 6, -1)
	Placeholder(edit, "Chercher un réglage"):SetPoint("LEFT", 24, 0) -- après la loupe
	results:SetPoint("TOPRIGHT", edit, "BOTTOMRIGHT", 0, -2)
	-- Raccourci rappelé dans le champ vide, tant qu'il n'a pas le clavier, une fois Ctrl F branché (hors combat)
	edit.hint = UI.Label(edit, 10, nil, "dim")
	edit.hint:SetPoint("RIGHT", -6, 0)
	edit.hint:SetText(L["Ctrl F"])
	local function Hint(self) self.hint:SetShown(window.keys and self:GetText() == "" and not self.focused or false) end
	edit.Hint = Hint
	Hint(edit)
	edit:HookScript("OnTextChanged", Hint)
	edit:HookScript("OnEditFocusGained", Hint)
	edit:HookScript("OnEditFocusLost", Hint)
	-- Les chapitres, par leur nom et leurs anciens noms (« Clics », « Indicateurs »...)
	local chapterEntries = {}
	for i, chapter in ipairs(chapters) do
		local names = { Plain(L[chapter.name]) }
		for _, old in ipairs(chapter.old or {}) do names[#names + 1] = Plain(L[old]) end
		chapterEntries[i] = { text = table.concat(names, "|"), label = L[chapter.name], chapter = i, isChapter = true }
	end

	local function Go(entry)
		results:Hide()
		edit:SetText("")
		edit:ClearFocus()
		if entry.isChapter then return Select(entry.chapter) end
		if entry.Show then -- élément hors des chapitres (case témoin) : il se montre lui-même, la page ne change pas
			window.found = entry
			flash.count = (flash.count or 0) + 1
			flash:Hide()
			return entry.Show()
		end
		local real = LINE.Built(entry)
		if not real then return Select(entry.chapter) end -- (ligne absente de la page : son chapitre)
		entry = real
		-- réglage propre à un autre choix, caché (Ordre des rôles hors « Par rôle ») : on mène au réglage du choix
		local own = entry.widget.part
		-- ligne d'un côté caché de « Mes raccourcis sur » (ou élément posé dedans) : on passe à ce côté
		local above = entry.widget
		while above and not above.part do above = above:GetParent() end
		local item = above and above.part.item
		if item and item.show then item.show() end
		if own and own.hidden and type(own.item.only) == "table" then
			for _, other in ipairs(searchIndex) do
				if other.key == own.item.only[1] then return Go(other) end
			end
		end
		local page, part, holder = Reveal(entry.widget)
		page = page or Select(entry.chapter)
		-- bandes encore à dessiner : tout de suite, leur hauteur déplacerait la ligne une fois la page défilée
		for _, band in ipairs(page.bands or {}) do if band.First then band.First() end end
		if part and part.y then
			local inside = 0 -- dans une ligne dessinée à part : la place de l'élément dans la ligne
			if holder ~= entry.widget then
				local top, target = holder:GetTop(), entry.widget:GetTop()
				if top and target then inside = top - target end
			end
			page.scroll:ScrollTo(part.y + inside - 30)
			LightTitle(page.titles[part.section])
		end
		window.found = entry
		flash:ClearAllPoints()
		flash:SetPoint("TOPLEFT", entry.widget, "TOPLEFT", -4, 3)
		flash:SetPoint("BOTTOMRIGHT", entry.widget, "BOTTOMRIGHT", 4, -3)
		flash:Show()
		flash.count = (flash.count or 0) + 1 -- deux recherches de suite : seul le dernier délai éteint
		local mine = flash.count
		C_Timer.After(1.5, function() if flash.count == mine then flash:Hide() end end)
	end

	edit:HookScript("OnTextChanged", function(self)
		local text = Z.Trim(Plain(self:GetText()))
		if #text < 2 then return results:Hide() end
		local entries = LINE.Entries() -- la recherche couvre tous les chapitres, sans construire leur page
		local count, dim = 0, UI.Hex("dim")
		local function Add(entry)
			count = count + 1
			local row = results.rows[count]
			if not row then
				row = UI.Button(results, "", RESULT_W - 8, 22, function(button) Go(button.entry) end)
				row:SetPoint("TOPLEFT", 4, -4 - (count - 1) * 24)
				-- la valeur, à droite : jamais coupée par un nom long
				row.value = UI.Label(row, 12, nil, "accent")
				row.value:SetPoint("RIGHT", -6, 0)
				row.value:SetWordWrap(false)
				row.label:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
				results.rows[count] = row
			end
			row.entry = entry
			local where = entry.isChapter and L["Chapitre"] or entry.chapter and L[chapters[entry.chapter].name] or entry.where
			row.label:SetText(entry.label .. "  |cff" .. dim .. where .. "|r")
			row.value:SetText(SearchValue(entry) or "")
			row:Show()
		end
		for _, entry in ipairs(chapterEntries) do
			if count < 8 and entry.text:find(text, 1, true) then Add(entry) end
		end
		for pass = 1, 2 do -- d'abord par le nom, puis par l'explication
			for _, entry in ipairs(entries) do
				local byName = entry.text:find(text, 1, true)
				local hit = (pass == 1 and byName) or (pass == 2 and not byName and entry.more:find(text, 1, true))
				if count < 8 and hit and not (entry.Hidden and entry.Hidden()) then Add(entry) end
			end
		end
		for i = count + 1, #results.rows do results.rows[i]:Hide() end
		results:SetHeight(count * 24 + 8)
		results:SetShown(count > 0)
	end)
	window.search, window.results, window.Go = edit, results, Go
end

----------------------------------------------------------------------------------------------------
-- Case témoin, dans la colonne de droite : une fausse case agrandie qui suit chaque réglage, un faux groupe de
-- cinq dessous, puis les boutons du mode test. Ce sont les fausses cases du mode test (Preview.lua) : de simples
-- cadres, jamais de bouton protégé, aucune valeur lue sur un vrai joueur. Redessinée après chaque Z:Refresh()
-- (Z:RefreshShapes), seulement quand la fenêtre est ouverte.
----------------------------------------------------------------------------------------------------
local STAGE_W, STAGE_H = 250, 140 -- fond de la case témoin
local TEST_SIZES = Z.groupSizes
local TEST_HINT = "Pose un faux groupe à l'écran, à la vraie taille, pour régler l'apparence en vrai."

-- Ce que montre la case témoin, en une phrase
local function WitnessLegend(hots)
	local db, bits = Z.db, {}
	if db.showDispel then bits[#bits + 1] = L["cadre de couleur : affaiblissement à dissiper"] end
	if db.showAbsorb then
		bits[#bits + 1] = L[db.absorbStyle == "FOLLOW" and "bouclier à la suite de la vie" or "bouclier en bande sous la vie"]
	end
	local names = {}
	for _, point in ipairs(Z.CORNERS) do
		local name = Z.MyCorners()[point]
		if name and name ~= "" then names[#names + 1] = name end
	end
	if #names > 0 then bits[#bits + 1] = L["coins : %s"]:format(table.concat(names, ", ")) end
	if hots == 1 then bits[#bits + 1] = L["1 soin sur la durée"] end
	if hots > 1 then bits[#bits + 1] = L["%d soins sur la durée"]:format(hots) end
	if #bits == 0 then return L["Case nue : tous les indicateurs sont coupés."] end
	local text = table.concat(bits, ", ") -- chaque morceau commence par une lettre sans accent
	return UI.Unbreak(Z.UpperFirst(text) .. ".") -- jamais un nombre ou un mot court seul à la ligne
end

local function BuildWitness()
	local col = UI.InkZone(CreateFrame("Frame", nil, window)) -- à l'encre sur la page droite du MMORPG
	col:SetPoint("TOPRIGHT", -10, -Top())
	col:SetWidth(WITNESS - 10)
	col.bg = UI.Paint(UI.Tex(col, "BACKGROUND"), "side", "sideAlpha")
	col.bg:SetAllPoints()
	col.line = UI.Paint(UI.Tex(col, "ARTWORK"), "line")
	col.line:SetWidth(1)
	col.line:SetPoint("TOPLEFT")
	col.line:SetPoint("BOTTOMLEFT")
	-- MMORPG : page droite du livre de sorts (au-dessus du fond, sous la lueur du mode test) et ruban dans la pliure,
	-- entre la barre de défilement de la page et le titre de la colonne
	col.pageArt = UI.PageArt(col, "right", "BORDER", -8)
	col.pageArt:SetAllPoints()
	col.ribbon = UI.PageArt(col, "ribbon", "OVERLAY")
	col.ribbon:SetSize(20, 110)
	col.ribbon:SetPoint("TOPLEFT", -6, -10)
	col.title = UI.Heading(col, 15)
	col.title:SetText(L["Case témoin"])
	col.intro = UI.Label(col, 11, nil, "dim")
	col.intro:SetText(L["Elle suit chaque réglage, en direct."])

	-- La case, agrandie, sur un fond ; le porteur reçoit l'opacité des cadres
	local stage = CreateFrame("Frame", nil, col)
	stage:SetSize(STAGE_W, STAGE_H)
	stage.inkStop = true -- fond sombre : les couleurs du thème, jamais l'encre
	stage.bg, stage.shade = UI.Tex(stage, "BACKGROUND", 0, 0, 0, 0.35), 0.35
	stage.bg:SetAllPoints()
	stage.border = UI.Paint(UI.Border(stage, 1), "line")
	UI.Framed(stage) -- cadre du thème s'il en a un, sinon ce trait fin
	stage.holder = CreateFrame("Frame", nil, stage)
	stage.holder:SetAllPoints()
	stage.cell = Z.FakeCell(stage.holder)
	stage.cell:SetPoint("CENTER")
	stage.burst = UI.HealBurst(stage) -- éclat de soin quand un réglage change
	stage.emblem = UI.ClassEmblem(stage) -- thèmes de classe : emblème au coin haut droit, à cheval sur le cadre
	col.stage = stage
	col.legend = UI.Label(col, 11, nil, "dim")
	col.legend:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -6)
	col.legend:SetWidth(STAGE_W)
	col.legend:SetJustifyH("LEFT")
	col.legend:SetSpacing(2)

	-- Raccourci vers la fenêtre de placement (demande de l'auteur, 28/11/2026) : le même bouton que dans Apparence,
	-- ancré sous la légende : une légende longue le pousse au lieu de le couvrir
	col.place = UI.Button(col, L["Placer les éléments de la case..."], STAGE_W, 24, function() Z:OpenPlacement() end)
	col.place:SetPoint("TOPLEFT", col.legend, "BOTTOMLEFT", 0, -8)
	col.place.tip = L[PLACE_HINT]

	-- Faux groupe : cinq petites cases, trois puis deux
	col.groupTitle = UI.Heading(col, 13)
	col.groupTitle:SetPoint("TOPLEFT", col.place, "BOTTOMLEFT", 0, -12)
	col.groupTitle:SetText(L["Faux groupe"])
	local group = CreateFrame("Frame", nil, col)
	group:SetPoint("TOPLEFT", col.groupTitle, "BOTTOMLEFT", 0, -6)
	group:SetSize(STAGE_W, 80)
	group.inkStop = true
	group.bg, group.shade = UI.Tex(group, "BACKGROUND", 0, 0, 0, 0.3), 0.3
	group.bg:SetAllPoints()
	group.border = UI.Paint(UI.Border(group, 1), "line")
	UI.Framed(group)
	group.holder = CreateFrame("Frame", nil, group)
	group.holder:SetAllPoints()
	group.slots = {}
	for i = 1, 5 do
		local slot = CreateFrame("Frame", nil, group.holder)
		slot.cell = Z.FakeCell(slot)
		slot.cell.noAim = true -- (sans viseur, comme la maquette : il se montre dans l'onglet Ciblage et le mode test)
		slot.cell:SetPoint("CENTER")
		group.slots[i] = slot
	end
	col.group = group

	-- Mode test : le faux groupe posé à l'écran. Un clic ouvre, un second clic sur le même nombre ferme.
	col.testTitle = UI.Heading(col, 13)
	col.testTitle:SetPoint("TOPLEFT", group, "BOTTOMLEFT", 0, -14)
	col.testTitle:SetText(L["Mode test"])
	local choices = {}
	for i, count in ipairs(TEST_SIZES) do choices[i] = { count, tostring(count) } end
	local test = UI.Segmented(col, "", choices, function() return Z.previewActive and Z:PreviewSize() or nil end,
		function(count) Z:TogglePreview(count) end)
	test:SetWidth(STAGE_W)
	test:SetPoint("TOPLEFT", col.testTitle, "BOTTOMLEFT", 0, -6)
	local each = math.floor((STAGE_W - 2) / #TEST_SIZES) - 2
	for i, b in ipairs(test.segments) do
		b:SetWidth(each)
		b:ClearAllPoints()
		b:SetPoint("LEFT", test.strip, "LEFT", 2 + (i - 1) * (each + 2), 0)
		b.tip = L["Faux groupe de %d joueurs."]:format(b.value)
		b:SetScript("OnClick", function(self)
			PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
			Z:TogglePreview(self.value) -- même nombre : ferme le mode test
			test:Update()
			RefreshShownPages() -- le cadre de raid de l'Accueil, s'il est ouvert, suit la même taille
		end)
	end
	test.strip:SetWidth(2 + #TEST_SIZES * (each + 2))
	col.test = test
	col.testText = UI.Label(col, 11, nil, "dim")
	col.testText:SetPoint("TOPLEFT", test, "BOTTOMLEFT", 0, -6)
	col.testText:SetWidth(STAGE_W)
	col.testText:SetJustifyH("LEFT")
	col.testText:SetSpacing(2)
	-- Trouvé par la recherche (retour d'essai 22) : les boutons clignotent ici, sur le chapitre ouvert. Ils ont quitté
	-- Disposition pour cette colonne ; y mener le joueur ne lui montrait rien.
	local glow = UI.Paint(UI.Tex(col, "BORDER"), "accent", 0.35) -- au-dessus du fond de la colonne, sous les boutons
	glow:SetPoint("TOPLEFT", test.strip, "TOPLEFT", -4, 3)
	glow:SetPoint("BOTTOMRIGHT", test.strip, "BOTTOMRIGHT", 4, -3)
	glow:Hide()
	col.glow = glow
	local function Blink() -- trois éclats en 1,5 seconde ; un seul, fixe, avec « Réduire les mouvements »
		glow.count = (glow.count or 0) + 1 -- deux recherches de suite : seule la dernière décide
		local mine, steps = glow.count, Z.db.reduceMotion and 1 or 6
		local function Step(n)
			if glow.count ~= mine then return end
			glow:SetShown(n < steps and n % 2 == 0)
			if n < steps then C_Timer.After(steps == 1 and 1.5 or 0.25, function() Step(n + 1) end) end
		end
		Step(0)
	end
	searchIndex[#searchIndex + 1] = { text = Plain(L["Mode test"]), more = Plain(L[TEST_HINT]), widget = test,
		label = L["Mode test"], where = L["Case témoin"], Show = Blink }

	-- « À quoi ça sert » (refonte des options, lot 4) : nom, valeur d'installation et aide du réglage survolé
	-- (Explain, plus haut), dans la place qui reste au bas de la colonne. L'aide reste jusqu'au survol suivant :
	-- rien ne bouge quand la souris traverse la page. Fenêtre trop basse pour le bloc, ou aide coupée faute de
	-- place : elle part aussi en bulle au-dessus du réglage, rien n'est perdu. La place est revue à chaque mise à
	-- jour de la colonne (légende, faux groupe et mode test changent de hauteur).
	local help = CreateFrame("Frame", nil, col)
	help:SetPoint("TOPLEFT", col.testText, "BOTTOMLEFT", 0, -14)
	help:SetPoint("BOTTOMRIGHT", col, "BOTTOMLEFT", 15 + STAGE_W, 8)
	help.divider = UI.Divider(help, "CENTER") -- trait au-dessus du bloc (celui du journal de quêtes en MMORPG)
	help.divider:SetPoint("TOPLEFT", 0, -2)
	help.divider:SetPoint("TOPRIGHT", 0, -2)
	help.title = UI.Heading(help, 13)
	help.title:SetPoint("TOPLEFT", 0, -14)
	help.title:SetText(L["À quoi ça sert"])
	help.name = UI.Label(help, 12, nil, "gold")
	help.name:SetPoint("TOPLEFT", help.title, "BOTTOMLEFT", 0, -6)
	help.name:SetWidth(STAGE_W)
	help.name:SetJustifyH("LEFT")
	help.default = UI.Label(help, 11, nil, "dim")
	help.default:SetPoint("TOPLEFT", help.name, "BOTTOMLEFT", 0, -2)
	help.default:SetWidth(STAGE_W)
	help.default:SetJustifyH("LEFT")
	help.text = UI.Label(help, 12)
	help.text:SetPoint("TOPLEFT", help.default, "BOTTOMLEFT", 0, -4)
	help.text:SetPoint("BOTTOMRIGHT")
	help.text:SetJustifyH("LEFT")
	help.text:SetJustifyV("TOP")
	help.text:SetSpacing(2)
	col.help = help
	local HELP_MIN = 94 -- trait, titre, nom et deux lignes d'aide
	-- Noël (lot 8) : un bonhomme de neige au pied de la colonne, seulement si l'aide tient encore au-dessus de lui ;
	-- sinon il s'efface et l'aide reprend sa place. La place ne dépend pas du réglage survolé : rien ne bouge au survol.
	col.figure = UI.Figure(col, "witness")
	col.figure:SetPoint("BOTTOMRIGHT", -6, 0)
	help.base = 8 -- marge du bas du bloc
	local function Fits() -- place sous le mode test (inconnue avant le premier affichage : on suppose que oui)
		local low, bottom = col.testText:GetBottom(), col:GetBottom()
		local space = low and bottom and low - bottom - 14 -- sous l'écart qui précède le bloc
		local figure = UI.FigureHeight(col.figure)
		local withFigure = figure > 0 and (not space or space - figure - 2 >= HELP_MIN)
		UI.FigureRoom(col.figure, withFigure and figure or 0)
		local base = withFigure and figure + 2 or 8
		if help.base ~= base then
			help.base = base
			help:SetPoint("BOTTOMRIGHT", col, "BOTTOMLEFT", 15 + STAGE_W, base)
		end
		return not space or space - base >= HELP_MIN
	end
	local function Write(label, value, text) -- renvoie vrai si le bloc a la place
		help.name:SetText(label or "")
		help.default:SetText(value ~= "" and L["À l'installation : %s"]:format(value) or "")
		help.text:SetText(text or "")
		local fits = Fits()
		help:SetShown(fits)
		return fits
	end
	local function Rest() -- à l'ouverture : l'invitation à survoler
		Write(nil, "", L["Survolez un réglage : son explication s'écrit ici."])
	end
	col.Explain = function(owner, label, text, item)
		local key = item and item[2]
		local value = key and Z.defaults[key] ~= nil and ValueText(item, Z.defaults[key]) or ""
		local fits = Write(label, value, text)
		if not text or (fits and not help.text:IsTruncated()) then return end
		if GameTooltip:IsShown() and GameTooltip:GetOwner() == owner then return end -- sa propre bulle (rune d'or, valeur)
		GameTooltip:SetOwner(owner, "ANCHOR_TOP")
		GameTooltip:SetText(text, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end

	-- Trait d'or de la case témoin (demande de l'auteur, 12/12/2026) : son survol dit dans « À quoi ça sert » ce
	-- qu'il marque, pour quel choix, et où le changer. Zone plus large que le trait, fin ; là seulement s'il se voit.
	local gold = CreateFrame("Frame", nil, stage)
	gold:SetFrameLevel(stage:GetFrameLevel() + 30) -- au-dessus de la case
	gold:SetPoint("TOPLEFT", stage.cell, "TOPLEFT", -8, 0)
	gold:SetPoint("BOTTOMLEFT", stage.cell, "BOTTOMLEFT", -8, 0)
	gold:SetWidth(24)
	gold:EnableMouse(true)
	gold:SetScript("OnEnter", function(self)
		local groups, players, shared = Z.AssignChoice()
		local mine = Z.AssignDescribe(groups, players)
		col.Explain(self, L["Trait d'or : un de vos joueurs"],
			(shared and L["Répartition reçue de %s, vous soignez : %s."]:format(shared.by, mine) or L["Vous avez choisi : %s."]:format(mine))
			.. " " .. L["En jeu, ce trait marque leurs cases ; un groupe ne compte qu'en raid. Réglage : Buffs et répartition, « Mes joueurs »."])
	end)
	gold:SetScript("OnLeave", function() GameTooltip:Hide() end)
	stage.gold = gold

	col.Update = function()
		local db = Z.db
		local width, height = Z.CellSize()
		-- icônes hors de la case (Z.SideRoom) : comptées dans la place, la case recule d'autant vers la gauche
		local side = Z.SideRoom(width, height)
		stage.cell:SetScale(math.min(1.9, (STAGE_W - 24) / (width + side), (STAGE_H - 24) / height))
		stage.cell:ClearAllPoints()
		stage.cell:SetPoint("CENTER", -side / 2, 0)
		local _, _, hots = Z.DrawFakeCell(stage.cell, 2, true, width, height)
		stage.gold:SetShown(stage.cell.assign:IsShown())
		stage.holder:SetAlpha(db.frameAlpha / 100)
		col.legend:SetText(WitnessLegend(hots))
		local mini = math.min(1, 74 / (width + side), 34 / height)
		local w, h = (width + side) * mini, height * mini
		for i, slot in ipairs(group.slots) do
			local row, place = math.floor((i - 1) / 3), (i - 1) % 3
			local inRow = row == 0 and 3 or 2
			slot:SetSize(w, h)
			slot:ClearAllPoints()
			slot:SetPoint("TOPLEFT", (STAGE_W - inRow * w - (inRow - 1) * 3) / 2 + place * (w + 3), -8 - row * (h + 3))
			slot.cell:SetScale(mini)
			slot.cell:ClearAllPoints()
			slot.cell:SetPoint("CENTER", -side / 2, 0)
			Z.DrawFakeCell(slot.cell, i, false, width, height)
		end
		group:SetHeight(16 + 2 * h + 3)
		group.holder:SetAlpha(db.frameAlpha / 100)
		test:Update()
		col.testText:SetText(Z.previewActive and L["Faux groupe de %d joueurs à l'écran. Recliquez pour le fermer."]:format(Z:PreviewSize())
			or L[TEST_HINT])
		help:SetShown(Fits()) -- la hauteur au-dessus du bloc vient de changer
		if col.Replayable then col.Replayable() end
	end
	-- Après un réglage changé (effets magiques, au plus 3 éclairs par seconde) : éclat de soin sur la case, et sa
	-- vie qui remonte quand les barres sont animées (c'est le jeu qui anime la barre). « Rejouer » relance la scène
	-- sans changer de réglage : la vie qui remonte même sans effets magiques, l'éclat seulement avec eux.
	local SMOOTH = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
	local function Play()
		if not col:IsVisible() or not UI.Flash() then return end
		if UI.Magic() then stage.burst.Play() end
		local hp = stage.cell.hp
		local health = hp:GetValue() -- valeur d'exemple de la fausse case, jamais celle d'un vrai joueur
		if Z.db.smooth and SMOOTH and not Z.db.reduceMotion and health and health > 14 then
			hp:SetValue(health - 14)
			hp:SetValue(health, SMOOTH)
		end
	end
	col.Spark = function()
		if UI.Magic() then Play() end
	end
	-- Rien à rejouer sans effets magiques ni barres animées (ou avec « Réduire les mouvements ») : le lien se cache
	col.replay = UI.Link(col, L["Rejouer"], "dim", Play, 11)
	col.replay:SetPoint("BOTTOMRIGHT", col.title, "BOTTOMLEFT", STAGE_W, 0)
	col.replay.tip = L["Rejoue l'éclat de soin et la vie qui remonte sur la case témoin, sans changer de réglage."]
	col.Replayable = function()
		col.replay:SetShown(UI.Magic() or Z.db.smooth and SMOOTH and not Z.db.reduceMotion and true or false)
	end
	col.Replayable()
	witness, window.witness = col, col
	col:SetScript("OnShow", function()
		Rest()
		Z:Try("case témoin", col.Update)
	end)
	Rest()
	col.Update()
end

-- Mène à un réglage par sa clé, dans son chapitre (liste des réglages changés de l'Accueil)
local function GoToSetting(key, index)
	BuildChapter(index)
	for _, entry in ipairs(searchIndex) do
		if entry.key == key then return window.Go(entry) end
	end
end

----------------------------------------------------------------------------------------------------
-- Bas de la fenêtre, de chaque côté de l'inscription runique (retour d'essai de l'auteur) :
--   « Enregistrer mes réglages », toujours là : une petite case de nom s'ouvre au-dessus du bouton ; Entrée garde
--   les réglages du moment comme profil (Z:SaveProfile), Échap annule. On reste sur la page.
--   « Annuler mes changements », montré seulement si un réglage a changé depuis l'ouverture de la fenêtre : en deux
--   clics, tout reprend la valeur qu'il avait à l'ouverture (réglages, clics, listes, coins, placement). La copie
--   est prise à l'ouverture et gardée tant que la fenêtre n'est pas vraiment fermée : une fenêtre secondaire qui
--   l'efface (UI.Away) ou la visite guidée ne la ferment pas. Mes profils et les réglages propres à l'ordinateur
--   (Z.private) n'en font pas partie, sauf la liste des joueurs épinglés (une liste comme les autres, gardée hors
--   des profils partagés seulement) et mes macros (les clics qui les portent reviennent : leur macro aussi). En
--   combat, les clics reviennent à la fin du combat.
----------------------------------------------------------------------------------------------------
local opened -- les réglages copiés à l'ouverture de la fenêtre

local function Copy(value)
	return type(value) == "table" and CopyTable(value) or value
end

-- Réglages de Z.private repris quand même : « Joueurs épinglés » est une liste du chapitre Disposition, privée
-- seulement pour ne pas partir avec un profil partagé ; la bibliothèque de macros suit les clics (une macro
-- renommée ou supprimée puis « Annuler » : le clic revenu retrouve sa macro, sinon il ne ferait plus rien)
local UNDO_PRIVATE = { pinned = true, macros = true }

local function TakeCopy()
	local copy = {}
	for key in pairs(Z.defaults) do
		if not Z.private[key] or UNDO_PRIVATE[key] then copy[key] = Copy(Z.db[key]) end
	end
	return copy
end

-- Nombre de réglages changés depuis l'ouverture (une liste compte pour un). Le profil en cours seul ne compte pas :
-- enregistrer un profil ne change aucun réglage (il revient quand même avec le reste, sinon le profil d'avant
-- recevrait de mauvais réglages). Les tailles gardées de chaque forme non plus : un aller-retour entre deux formes
-- les remplit sans rien changer de visible (C90).
local function ChangedSinceOpen()
	local count = 0
	if not opened then return count end
	for key, value in pairs(opened) do
		if key ~= "activeProfile" and key ~= "shapeSizes" and not UI.Same(value, Z.db[key]) then count = count + 1 end
	end
	return count
end

local function UndoChanges()
	if not opened then return end
	for key, value in pairs(opened) do Z.db[key] = Copy(value) end
	Z.displayUndo = nil -- (préréglages, Share.lua)
	if Z.MacrosUndone then Z.MacrosUndone() end -- Mes macros, si elle est ouverte, reprend sa macro
	Z:Refresh()
	Z:RefreshAlerts()
	Z:ApplyClicks() -- en combat, attend la fin du combat (boutons protégés)
	if Z.RefreshClicks then Z.RefreshClicks() end
	RefreshShownPages()
	if witness then witness.Spark() end
	if InCombatLockdown() then Z:Print(L["vos raccourcis reviendront à la fin du combat."]) end
end

UpdateFoot = function()
	local undo = window and window.undo
	if not undo then return end
	undo.count = ChangedSinceOpen()
	undo:SetShown(undo.count > 0)
	if undo.count > 0 then undo.Refresh() end
end

-- Case de nom au-dessus de « Enregistrer mes réglages »
local function SaveBox(save)
	local box = CreateFrame("Frame", nil, window)
	box:SetSize(save:GetWidth(), 84) -- le message peut tenir sur deux lignes
	box:SetPoint("BOTTOMRIGHT", save, "TOPRIGHT", 0, 6)
	box:SetFrameLevel(window:GetFrameLevel() + 30) -- au-dessus de la case témoin
	box:EnableMouse(true)
	box.bg = UI.Paint(UI.Tex(box, "BACKGROUND"), "bg", 0.98)
	box.bg:SetAllPoints()
	box.border = UI.Paint(UI.Border(box, 1), "line")
	box.title = UI.Label(box, 11)
	box.title:SetPoint("TOPLEFT", 8, -8)
	box.title:SetText(L["Nom du profil"])
	box.status = UI.Label(box, 10, nil, "dim")
	box.status:SetPoint("TOPLEFT", 8, -56)
	box.status:SetWidth(box:GetWidth() - 16)
	box.status:SetJustifyH("LEFT")

	local function Save(text)
		local ok, message = Z:SaveProfile(text)
		Say(box.status, ok, message)
		if not ok then return box.edit:SetFocus() end
		RefreshShownPages() -- Accueil (profil actif), Profils et partage
		local mine = {} -- deux enregistrements de suite sous le même nom : seul le dernier délai ferme la case
		box.done = mine
		C_Timer.After(2.5, function()
			if box.done == mine then box:Hide() end
		end)
	end
	box.edit = UI.Edit(box, box:GetWidth() - 16, Save)
	box.edit:SetPoint("TOPLEFT", 8, -26)
	Placeholder(box.edit, "Par exemple : Raid")
	box.edit:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		box:Hide()
	end)
	box:SetScript("OnShow", function()
		box.done = nil
		box.status:SetText(L["Entrée : enregistrer. Échap : annuler."])
		local active = Z.db.activeProfile
		box.edit:SetText(active ~= "" and Z.db.profiles[active] and active or "") -- le profil en cours, à remplacer
		box.edit:SetFocus()
	end)
	box:Hide()
	return box
end

local function BuildFoot()
	-- Comme la maquette : à droite, sous la case témoin, le bouton d'or ; en retrait des cadres épais (Classique,
	-- MMORPG) ; placés par PlacePages
	local save = UI.Button(window, L["Enregistrer mes réglages"], 200, 26, function() -- taille de la maquette
		if window.saveBox:IsShown() then window.saveBox:Hide() else window.saveBox:Show() end
	end)
	save.primary = true
	UI.Style(save, "button")
	save.label:SetJustifyH("CENTER")
	save.tip = L["Tout s'enregistre déjà tout seul. Ce bouton garde en plus vos réglages du moment sous un nom, comme profil : vous y reviendrez par Profils et partage. Vos raccourcis et vos listes restent les mêmes dans tous les profils."]
	window.save, window.saveBox = save, SaveBox(save)

	-- À gauche, sous la barre latérale, un lien avec le nombre de réglages changés : montré seulement si un réglage a
	-- changé depuis l'ouverture
	local undo
	undo = ArmedButton(window, function() return L["Annuler mes changements (%d)"]:format(undo and undo.count or 0) end,
		"Cliquez encore pour confirmer", nil, UndoChanges, "dim")
	undo.tip = L["Tout ce que vous avez changé depuis l'ouverture de cette fenêtre reprend sa valeur d'avant : réglages, raccourcis, listes et macros. Vos profils enregistrés ne changent pas."]
	undo:Hide()
	window.undo = undo

	-- Le bas est déjà revu par AfterChange, juste avant (crochet de Build) : sans copie, « Annuler » est caché, et
	-- une copie toute neuve est égale aux réglages. Le comparer encore ici reprenait tous les réglages pour rien.
	window:HookScript("OnShow", function()
		if not opened then opened = TakeCopy() end
	end)
	-- Fermée par le joueur : la copie est lâchée. Effacée par une fenêtre secondaire ou par la visite : gardée.
	window:HookScript("OnHide", function()
		window.saveBox:Hide()
		if not (UI.Away() or Z.TutorialRunning and Z:TutorialRunning() or Z.WizardRunning and Z:WizardRunning()) then
			opened = nil
			CLICK_ROW.ShowAlly() -- rouverte plus tard : la liste des raccourcis, avec « Ajouter »
		end
	end)
end

-- Pour les tests : la copie prise à l'ouverture de la fenêtre
function Z:OptionsOpenedCopy()
	return opened
end

-- Une fenêtre qui a fermé les options en gardant la copie (la visite) ne les rend pas : la copie est lâchée, sinon
-- « Annuler mes changements » reprendrait plus tard des changements faits hors de la fenêtre
function Z:ForgetOptionsCopy()
	opened = nil
	UpdateFoot()
end

-- Hauteur de la fenêtre : jamais plus haute que l'écran moins 60 pixels, la page du chapitre défile
function Z.OptionsHeight(screen)
	screen = screen or 0
	return screen > 400 and math.min(HEIGHT, math.floor(screen - 60)) or HEIGHT
end

-- Hauteur de la fenêtre et pas des boutons de la barre latérale, refaits à chaque ouverture et quand l'écran
-- change (UI.Fit) ; screen : hauteur de l'écran dans l'échelle de la fenêtre. Le nom d'une famille prend
-- FAMILY_H au-dessus de son premier chapitre.
local FAMILY_H = 20
local function PlaceSide(height)
	local foot = Foot()
	local step = math.min(36, math.floor((height - Top() - foot - 16 - #window.families * FAMILY_H) / #chapters))
	local y = -4
	for _, chapter in ipairs(chapters) do
		local family = chapter.familyLabel
		if family then
			family:SetPoint("BOTTOMLEFT", window.side, "TOPLEFT", 14, y - FAMILY_H + 3)
			y = y - FAMILY_H
		end
		chapter.button:SetSize(SIDE - 20, step - 2)
		chapter.button:SetPoint("TOPLEFT", 5, y)
		y = y - step
	end
	UI.FigureRoom(window.side.figure, height - Top() - foot + y) -- place sous le dernier chapitre
end
local function Stretch(screen)
	local height = Z.OptionsHeight(screen)
	window:SetHeight(height)
	PlaceSide(height)
end

-- Place des ornements des pages de parchemin (MMORPG, lot 6b) : rien ne s'écrit dessus. La colonne de la case
-- témoin descend sous celui du haut de la page droite ; chaque page de chapitre s'arrête au-dessus de celui du bas
-- de la page gauche. Le pied monte au-dessus du bord du bas d'un cadre épais (retour d'essai du 05/12 : en MMORPG,
-- le métal couvrait les runes et touchait les boutons). Refait à chaque thème (sans pages : la place de toujours).
local function PlacePages()
	local col, top, foot, y = window.witness, UI.PageMargin("top"), Foot(), Top()
	-- Marges du corps (10, ou 7 au bord d'un cadre fin) ; Annuler et Enregistrer à 12 pixels du bord intérieur du
	-- cadre (maquette 10m2)
	local m, edge = UI.BodyMargin(), UI.FrameInner() + 12
	window.side:SetPoint("TOPLEFT", m, -y)
	window.side:SetPoint("BOTTOMLEFT", m, foot)
	col:SetPoint("TOPRIGHT", -m, -y)
	window.plate:SetPoint("TOPLEFT", SIDE + m, -y - 2)
	col:SetPoint("BOTTOMRIGHT", -m, foot)
	window.plate:SetPoint("BOTTOMRIGHT", -WITNESS + 8 - m, foot + 4)
	window.foot:SetPoint("BOTTOMLEFT", m, foot)
	window.foot:SetPoint("BOTTOMRIGHT", -m, foot)
	window.undo:SetPoint("BOTTOMLEFT", edge, foot - FOOT + 8)
	-- à 6 pixels du bas, comme la maquette ; 12 pixels plus à gauche, le coin reste libre pour la poignée
	window.save:SetPoint("BOTTOMRIGHT", -edge - 12, foot - FOOT + 6)
	-- Poignée : à 2 pixels du bord intérieur du cadre, à droite comme en bas (au-dessus du métal du MMORPG), jamais
	-- dans l'angle arrondi du Moderne
	local grip = math.max(edge - 12, 3) + 2
	window.grip:SetPoint("BOTTOMRIGHT", -grip, math.max(foot - FOOT + 2, grip))
	PlaceSide(window:GetHeight()) -- boutons des chapitres dans la hauteur qui reste
	col.title:SetPoint("TOPLEFT", 15, -12 - top)
	col.intro:SetPoint("TOPLEFT", 15, -32 - top)
	col.stage:SetPoint("TOPLEFT", 15, -52 - top)
	for _, chapter in ipairs(chapters) do
		if chapter.page then PlacePage(chapter.page) end
	end
end

local function Build()
	window = UI.Window("LyoruneOptions", "Lyorune", WIDTH, HEIGHT)
	-- Taille de toute la fenêtre, tirée par son coin bas droit (placé par PlacePages) ; réglage personnel du compte
	-- (bornée à la lecture : une valeur hors bornes d'un fichier modifié à la main revient dans 75 à 115 %)
	local size = Z.limits.optionsScale
	window.grip = UI.ScaleGrip(window, function() return math.max(size[1], math.min(size[2], Z.db.optionsScale)) end,
		function(pct) Z.db.optionsScale = pct end, size[1], size[2])
	tinsert(UISpecialFrames, "LyoruneOptions")
	UI.main = window -- les fenêtres secondaires s'ouvrent à côté d'elle (UI.PlaceBeside)
	chapters = Chapters()
	-- Changement de thème : le numéro de version du titre et les couleurs écrites dans un texte (« |cff... ») ou
	-- données à la main (noms des coins) suivent, sur les pages affichées
	local function Recolor()
		window.title:SetText("Lyorune  |cff" .. UI.Hex("dim") .. Z.version .. "|r")
		if window.witness then PlacePages() end
		if window.UpdateNews then window.UpdateNews() end
		if window:IsShown() then RefreshShownPages() elseif window.UpdateProfile then window.UpdateProfile() end
	end
	Recolor()
	UI.OnSkin(Recolor)

	-- Barre latérale : un bouton par chapitre (rune, nom, pastille des réglages changés)
	local side = UI.SidePanel(window, SIDE - 10, HEAD, FOOT)
	-- Noël : un bonhomme de neige sur le rebord libre sous le dernier chapitre, s'il a la place (Stretch)
	side.figure = UI.Figure(side, "side")
	side.figure:SetPoint("BOTTOMLEFT", 12, 0)
	-- Thèmes de classe : la peinture de la spécialisation sous le fond, qui la voile à moitié, assombrie vers le bas
	side.paint = UI.ClassPaint(side, false, function() return side:GetWidth(), side:GetHeight() end, "BACKGROUND", -2)
	side.paint:SetAllPoints()
	window.side = side
	-- Plaque de lecture sous la page du chapitre : la matière du thème l'entoure, on lit sur un fond calme
	window.plate = UI.ReadingPlate(window)
	window.plate:SetPoint("TOPLEFT", SIDE + 10, -Top() - 2)
	-- MMORPG : la page gauche du livre de sorts du jeu par-dessus (cachée dans les autres thèmes)
	window.pageArt = UI.PageArt(window, "left")
	window.pageArt:SetAllPoints(window.plate)
	-- Thèmes de classe : le blason d'or de la classe en filigrane, au bas de la page ; la peinture de la
	-- spécialisation en bandeau dans l'en-tête, entre les bords du cadre, voilée aux deux bouts pour lire
	window.filigree = UI.Filigree(window, 300)
	window.filigree:SetPoint("BOTTOMRIGHT", window.plate, "BOTTOMRIGHT", -12, 8)
	window.band = UI.ClassPaint(window, true, function() return window:GetWidth() - 14, HEAD - 7 end, "BACKGROUND", 3)
	window.band:SetPoint("TOPLEFT", 7, -7)
	window.band:SetPoint("TOPRIGHT", -7, -7)
	window.band:SetHeight(HEAD - 7)
	-- Familles (Commencer, Soigner, Voir, Groupe, Partager) : leur nom, discret, au-dessus de leurs chapitres
	window.families = {}
	for i, chapter in ipairs(chapters) do
		if chapter.family ~= (chapters[i - 1] and chapters[i - 1].family) then
			chapter.familyLabel = UI.Label(side, 11, nil, "dim")
			chapter.familyLabel:SetText(L[chapter.family])
			window.families[#window.families + 1] = chapter.familyLabel
		end
		chapter.button = UI.SideButton(side, chapter.rune, L[chapter.name], function() Select(i) end)
	end
	window.Stretch = Stretch
	UI.Fit(window)

	-- Logo dans l'en-tête : il respire lentement (coupé par « Animations réduites »)
	local logo = window:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\Lyorune\\Media\\Logo")
	window.logo, window.breath = logo, UI.Breathe(logo, 0.85, 12) -- souffle doux et lent : 12 s par respiration
	-- Place du logo, du titre à sa droite et de la ligne d'en-tête (descendue sous la barre du cadre de métal et sa
	-- guirlande, en Noël) : UI.Decorate, refait à chaque thème
	window.titleX, window.headDrop = 48, UI.HEAD_DROP
	UI.Decorate(window)
	window:HookScript("OnShow", function()
		if not UI.Calm() then window.breath:Play() end
		if window.Keys then window.Keys() end
		window.UpdateNews()
		AfterChange() -- réglages changés pendant que la fenêtre était fermée (commande, assistant, profil)
		if Z.QueueBuffPanel then Z:QueueBuffPanel() end -- l'exemple des buffs manquants vient
	end)
	window:HookScript("OnHide", function()
		window.breath:Stop()
		if Z.QueueBuffPanel then Z:QueueBuffPanel() end -- l'exemple des buffs manquants s'en va
	end)

	-- Bas de la fenêtre : un trait sur toute la largeur, puis l'inscription runique au milieu (Runes.lua), placés par PlacePages
	window.foot = UI.Paint(UI.Tex(window, "ARTWORK"), "line")
	window.foot:SetHeight(1)
	BuildFoot() -- Enregistrer mes réglages, Annuler mes changements

	BuildSearch()
	BuildWitness()
	PlacePages()
	-- Nouveautés, à gauche de la recherche : toujours à portée, quel que soit le chapitre ouvert, avec en chiffre
	-- d'or le nombre de versions sorties depuis la dernière lecture
	local news = UI.Button(window, L["Nouveautés"], 110, 22, function() Z:ShowNews() end)
	news:SetPoint("RIGHT", window.search, "LEFT", -8, 0)
	-- Noël : une congère de neige posée sur Nouveautés (maquette 10m)
	news.snow = UI.Snowdrift(news)
	-- Comme la maquette : « Nouveautés », puis la rune d'or ᛟ et le chiffre d'or, centrés ensemble (UpdateNews)
	news.label:SetJustifyH("LEFT")
	news.label:ClearAllPoints()
	news.rune = UI.Paint(UI.Rune(news, "OVERLAY", 22, 10), "gold")
	news.rune:SetPoint("LEFT", news.label, "RIGHT", 7, 0)
	news.count = UI.Label(news, 11, nil, "gold")
	news.count:SetPoint("LEFT", news.rune, "RIGHT", 2, 0)
	news.gap = 7 + 10 + 2 -- écart, rune et écart entre le mot et le chiffre (ancres ci-dessus)
	window.news = news
	-- « Un souci ? », à gauche de Nouveautés : la fenêtre « Aide et signalement » (rapport de bug, journal
	-- d'erreurs, où écrire à l'auteur), à un clic de n'importe quel chapitre
	local trouble = UI.FitButton(UI.Button(window, L["Un souci ?"], 96, 22, function() Z:ShowHelp() end))
	trouble:SetPoint("RIGHT", news, "LEFT", -8, 0)
	trouble.label:SetJustifyH("CENTER")
	trouble.tip = L["Signaler un bug, le journal d'erreurs, et où écrire à l'auteur (Discord, CurseForge, GitHub)."]
	window.trouble = trouble
	-- « Talents », à gauche d'« Un souci ? » : la fenêtre Talents de soin (TalentWindow.lua), classes de soin seulement
	if Z.healTrees[Z.class] then
		local talents = UI.FitButton(UI.Button(window, L["Talents"], 72, 22, function() Z:OpenTalents() end))
		talents:SetPoint("RIGHT", trouble, "LEFT", -8, 0)
		talents.label:SetJustifyH("CENTER")
		talents.tip = L["Talents de soin : un build à suivre, et ses points à poser."]
		window.talents = talents
	end

	-- Profil actif, à droite de la recherche : un simple lien vers « Profils et partage » (jamais un second
	-- sélecteur de profil)
	local profile = CreateFrame("Button", nil, window)
	profile:SetSize(170, 22) -- placé par PlaceHeader, comme la recherche
	-- Petite flèche vers le bas après le nom (maquette) : la flèche des sous-menus du jeu, tournée
	profile.arrow = UI.Paint(profile:CreateTexture(nil, "OVERLAY"), "dim")
	profile.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
	profile.arrow:SetSize(9, 9)
	profile.arrow:SetRotation(-math.pi / 2)
	profile.arrow:SetPoint("RIGHT")
	profile.label = UI.Label(profile, 12)
	profile.label:SetPoint("RIGHT", -13, 0)
	profile.label:SetWordWrap(false)
	profile.label:SetJustifyH("RIGHT")
	profile.under = UI.Paint(UI.Tex(profile, "ARTWORK"), "accent")
	profile.under:SetHeight(1)
	profile.under:SetPoint("TOPLEFT", profile.label, "BOTTOMLEFT", 0, -2)
	profile.under:SetPoint("TOPRIGHT", profile.label, "BOTTOMRIGHT", 0, -2)
	profile.under:Hide()
	profile.tip = L["Votre profil actif. Un clic ouvre « Profils et partage » pour en changer."]
	profile:SetScript("OnClick", function() Select("Profils et partage") end)
	profile:SetScript("OnEnter", function(self)
		self.under:Show()
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	profile:SetScript("OnLeave", function(self)
		self.under:Hide()
		GameTooltip:Hide()
	end)
	window.profile = profile

	-- Chiffre des Nouveautés : à l'ouverture, à la lecture des nouveautés, au changement de thème
	window.UpdateNews = function()
		local unread = Z:NewsUnread()
		news.count:SetText(unread > 0 and tostring(unread) or "")
		if Z.RefreshHelpNews then Z.RefreshHelpNews() end -- (le dessin de l'onglet Aide, page ouverte)
		news.rune:SetShown(unread > 0)
		local width = news.label:GetStringWidth() + (unread > 0 and news.gap + news.count:GetStringWidth() or 0)
		news.label:SetPoint("LEFT", math.max(6, math.floor((news:GetWidth() - width) / 2)), 0)
		news.tip = unread == 1 and L["Une version depuis votre dernière lecture des nouveautés. Un clic pour la lire, avec « Me montrer » pour aller au réglage."]
			or unread > 1 and L["%d versions depuis votre dernière lecture des nouveautés. Un clic pour les lire, avec « Me montrer » pour aller au réglage."]:format(unread)
			or L["Relire les nouveautés de chaque version, avec « Me montrer » pour aller au réglage."]
	end
	-- Nom du profil : après chaque changement (AfterChange : profil chargé, changé tout seul), au changement de thème
	window.UpdateProfile = function()
		local active = Z.db.activeProfile
		if active and active ~= "" and Z.db.profiles[active] then
			profile.label:SetText("|cff" .. UI.Hex("dim") .. L["Profil :"] .. "|r " .. active)
		else
			profile.label:SetText("|cff" .. UI.Hex("dim") .. L["Aucun profil"] .. "|r")
		end
		profile.label:SetWidth(0)
		local width = math.min(157, math.ceil(profile.label:GetStringWidth()))
		profile.label:SetWidth(width)
		profile:SetWidth(width + 13)
	end
	window.UpdateHeader = function()
		window.UpdateNews()
		window.UpdateProfile()
	end
	window.UpdateHeader()

	-- Ctrl F : le clavier passe dans la recherche. Branché hors combat seulement (le jeu refuse
	-- SetPropagateKeyboardInput en combat) ; toutes les touches continuent d'aller au jeu.
	window.Keys = function()
		if window.keys or InCombatLockdown() then return end
		window:SetPropagateKeyboardInput(true)
		window:EnableKeyboard(true)
		window:SetScript("OnKeyDown", function(_, key)
			if key == "F" and IsControlKeyDown() then window.search:SetFocus() end
		end)
		window.keys = true
		window.search.Hint(window.search) -- le rappel « Ctrl F » paraît une fois le raccourci branché
	end
	-- Ligne d'en-tête (recherche, Nouveautés qui la suit, profil) : sous la barre du cadre de métal en Noël
	local function PlaceHeader()
		-- à 12 pixels de la croix (26 pixels, à 12 du bord intérieur du cadre)
		local y, dx = -13 - UI.HeadDrop(window), UI.FrameInner() + 4
		window.search:SetPoint("TOPRIGHT", -SEARCH_RIGHT - dx, y)
		profile:SetPoint("TOPRIGHT", -46 - dx, y)
	end
	PlaceHeader()
	UI.OnSkin(PlaceHeader)
	window.magic = UI.HeaderMagic(window, logo)
	if Z.RefreshRunes then Z:RefreshRunes(window) end
	window.Select, window.GoToSetting, window.Reveal = Select, GoToSetting, Reveal
	window.chapters = chapters
	Select(1, true) -- l'Accueil à la première ouverture de la partie
end

-- Le chapitre ouvert (son nom), ou nil si la fenêtre n'a jamais été ouverte
function Z:OptionChapter()
	return current and chapters[current] and chapters[current].name
end

-- Z:ToggleOptions() ouvre ou ferme. Z:ToggleOptions("Clics") ouvre sur un chapitre (nom, ou ancien nom d'onglet).
function Z:ToggleOptions(chapter)
	if not window then Build() end
	-- pendant le fondu de fermeture, la fenêtre est encore montrée : l'ouvrir arrête le fondu
	if chapter then
		Select(chapter)
		UI.Reopen(window)
	elseif window:IsShown() and not window.outro:IsPlaying() then
		window:Hide()
	else
		UI.Reopen(window)
	end
end

-- Ouvre les options sur un réglage, par sa clé (« Me montrer » des nouveautés) : son chapitre, la ligne mise en
-- lumière. Faux si le réglage n'a pas de ligne dans les options.
function Z:GoToOption(key)
	if not window then Build() end
	local index = ChapterIndex(Z.TabOfSetting(key) or "")
	if not index then return false end
	UI.Reopen(window)
	GoToSetting(key, index)
	return true
end

-- Ouvre les options sur un élément sans clé (une liste, un tableau), par son nom traduit, dans ce chapitre (liens
-- « Ailleurs dans les options » du chapitre Champ de bataille). Introuvable : le chapitre seul.
function Z:GoToOptionLabel(label, chapter)
	if not window then Build() end
	local index = ChapterIndex(chapter)
	if not index then return false end
	UI.Reopen(window)
	BuildChapter(index)
	for _, entry in ipairs(searchIndex) do
		if entry.label == label and entry.chapter == index then return window.Go(entry) end
	end
	Select(index)
	return true
end

-- Mène à la ligne d'un raccourci dans « Mes raccourcis » (dessin de « Vos raccourcis ») : la page défile jusqu'à
-- elle et la ligne clignote, comme un résultat de la recherche. Faux si le raccourci n'a pas de ligne.
function Z:GoToBinding(binding)
	if not window then Build() end
	local index = ChapterIndex("Sorts et raccourcis")
	if not index then return false end
	BuildChapter(index)
	CLICK_ROW.SetSide("ALLY")
	if not clickList then return false end -- (construction de la page en échec, notée par Z:Try)
	if not clickList:IsVisible() then RefreshClicks() end -- (page cachée : les lignes suivent les raccourcis du moment)
	local _, row = Z:ClickCell(binding.key, binding.kind)
	if not row then return false end
	UI.Reopen(window)
	window.Go({ widget = row, chapter = index })
	return true
end

-- Pour les tests : les icônes des macros de barre, une case de clic
function Z:BarIcons()
	return barIcons
end

-- La ligne d'un raccourci dans le chapitre Sorts et raccourcis (bouton du sort, puis la ligne) ; kind : "click" ou "key"
function Z:ClickCell(key, kind, variant) -- variant : "enemy", "pvp", "ooc" pour une sous-ligne
	for _, row in ipairs(rows) do
		if row.binding and row.binding.key == key and row.binding.kind == (kind or "click") and row:IsShown()
			and (row.variant and row.variant[1]) == variant then return row.spell, row end
	end
end

-- Pour les tests : les chapitres, leurs boutons et leurs pages
function Z:OptionsTabs()
	return chapters
end

function Z:OptionsWindow()
	return window
end

-- Pour les tests : chapitres où chaque réglage a sa ligne (un réglage n'en a qu'une)
function Z:OptionKeys()
	Z:OptionLabels()
	local keys = {}
	for _, entry in ipairs(searchIndex) do
		if entry.key then
			keys[entry.key] = keys[entry.key] or {}
			table.insert(keys[entry.key], chapters[entry.chapter].name)
		end
	end
	return keys
end

-- Pour les tests : libellés de tous les réglages, après construction de tous les chapitres
function Z:OptionLabels()
	if not window then Build() end
	for i = 1, #chapters do BuildChapter(i) end
	local labels = {}
	for _, entry in ipairs(searchIndex) do labels[#labels + 1] = entry.label end
	return labels
end

-- Pour les tests : les entrées de recherche lues dans la description d'un chapitre, et celles de sa page construite
function Z:OptionWords(index)
	if not window then Build() end
	BuildChapter(index)
	local built = {}
	for _, entry in ipairs(searchIndex) do if entry.chapter == index then built[#built + 1] = entry end end
	return LINE.Words(index), built
end
