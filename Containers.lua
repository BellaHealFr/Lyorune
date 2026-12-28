-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Containers.lua : les icônes d'auras des vraies cases, dessinées par le jeu.
-- En combat, le jeu refuse à tout addon la lecture des auras (« auras secrètes »). Il prête en revanche des
-- conteneurs : Lyorune leur dit quoi montrer (filtres, numéros de sorts) et où, le jeu y dessine les auras,
-- leur durée et la couleur de dissipation. Rien n'est lu, rien ne tourne en boucle.
-- Sept conteneurs par case, huit avec le contrôle à dissiper (mes buffs n'en ont plus, C31 : seul ce qu'il faut reposer, en gris, Auras.lua ; sauf mes
-- buffs uniques, C33, une place fixe chacun dans « slots », posée sur leur repère gris) :
--   hots       : mes soins sur la durée en icônes (place et taille selon la forme, Z.AuraRows dans Themes.lua),
--                puis, assombri, l'affaiblissement qui bloque un de mes sorts (Âme affaiblie, Z.lockouts)
--   bars       : les mêmes en barres fines (style « Barres »)
--   debuffs    : affaiblissements (selon la forme aussi), celui que je peux dissiper en premier
--   defensives : gros défensifs posés par n'importe qui (Z.defensives, Data.lua)
--   defOther, defMine : seulement avec « Distinguer » (1.75.0) : à la même place, par-dessus, celui reçu d'un autre
--                (liseré or) puis le vôtre (vert, un quart plus grand) ; « defensives » garde alors le sien, en bleu
--   controls   : contrôle subi (étourdi, apeuré, métamorphosé), filtre « CROWD_CONTROL » du jeu
--   rescueLock : seulement si mon sort d'urgence peut être bloqué (Z.RescueBlocker) : l'affaiblissement qui l'empêche, gris,
--                par-dessus l'icône du sauvetage, dans un voile à l'opacité de cette icône (b.rescueVeil, Frames.lua) ;
--                rescueOther : le même posé par un autre, quand le jeu ne le reconnaît pas à son numéro (b.rescueVeilOther)
--   lockUnder  : seulement sur une case trop courte (C101) : l'affaiblissement qui bloque un de mes sorts, sous la
--                dernière place des affaiblissements, ou à sa propre place (C105 ; Z.LockoutUnder, Themes.lua)
--   ccDispel   : seulement avec « Contrôle à dissiper d'abord » (1.72.0) : le contrôle que je peux dissiper, à la place
--                du précédent et un cran au-dessus, liseré de son type ; « controls » garde alors les autres
--   drink      : la boisson d'un soigneur qui boit (Z.drinkSpells), à côté de sa mana basse
--   slots      : places fixes : un carré par coin, la bordure de dissipation, l'icône du type à dissiper, la
--                grande icône et son contour, mes buffs uniques (Bouclier de terre, avec ses charges)
-- Si le jeu n'a pas ces conteneurs, Auras.lua garde l'ancien affichage (lecture des auras).

local _, Z = ...
local issecret = Z.IsSecret

local SPACING = 2

-- Les conteneurs existent-ils dans ce client ? (lu à chaque fois : un changement de version du jeu suffit)
function Z.HasAuraBoxes()
	return AuraContainerSortMethod ~= nil and AnchorUtil ~= nil and AnchorUtil.FlowDirection ~= nil
		and Enum.CustomAuraButtonDispelTypeTextureStyle ~= nil
end

-- Mes buffs uniques en temps réel sur leur porteur (C33, réglage « uniqueLive », sous « Mes buffs sur la case »).
-- Sans conteneurs, l'ancien affichage reste : le buff unique suivi est dans la rangée de mes soins. Comme le suivi des
-- buffs uniques, seulement avec le panneau des buffs (« buffPanel ») : c'est lui qui lit qui le porte.
function Z.UniqueLive()
	local db = Z.db
	return (db.uniqueLive and db.missingBuffs and db.buffPanel and #(Z.uniqueChecks or {}) > 0 and Z.HasAuraBoxes()) and true or false
end

-- Sorts qui quittent la rangée de mes soins, par nom (comme Wanted, plus bas) : un sort mis dans un coin, mes buffs
-- uniques en temps réel, les gros défensifs. Pour le mode test, la case témoin et le placement : jamais deux fois (C65).
function Z.RowAway()
	local away = {}
	for _, name in pairs(Z.MyCorners()) do
		if name ~= "" then away[name] = true end
	end
	if Z.UniqueLive() then
		for _, check in ipairs(Z.uniqueChecks) do away[check.name] = true end
	end
	if Z.db.showDefensives then
		for id in pairs(Z.defensiveIds or {}) do
			local name = Z.SpellName(id)
			if name then away[name] = true end
		end
	end
	return away
end

-- Mes sorts suivis qui restent dans la rangée de mes soins, dans leur ordre
function Z.RowSpells()
	local away, list = Z.RowAway(), {}
	for _, id in ipairs(Z.trackedSpells[Z.class] or {}) do
		local name = Z.SpellName(id)
		if not (name and away[name]) then list[#list + 1] = id end
	end
	return list
end

-- Nombre de sorts différents qui restent dans la rangée de mes soins : ceux de ma classe que le client connaît
-- (Z.RowSpells, comptés par nom : les autres numéros d'un même sort ne comptent pas), plus mes sorts à suivre en
-- plus. La rangée n'a jamais plus de places qu'eux (refonte des icônes, point A). Gardé jusqu'au prochain
-- Z:Refresh ou Z:BuildData (lu à chaque changement d'auras par l'ancien affichage).
function Z.RowSpellCount()
	if Z.rowCountCache then return Z.rowCountCache end
	local away, names, count = Z.RowAway(), {}, 0
	local function Add(name)
		if name and not names[name] and not away[name] then names[name], count = true, count + 1 end
	end
	for _, id in ipairs(Z.trackedSpells[Z.class] or {}) do Add(Z.SpellName(id)) end
	for name in pairs(Z.db.extraTracked) do Add(name) end
	Z.rowCountCache = count
	return count
end

-- Cette case a-t-elle la place du jeu de mon buff unique numéro « index », montrée ? (case refaite à la fin du
-- combat, conteneurs refusés, joueur pas encore suivi : non, et son repère gris ne serait couvert par rien)
function Z.HasUniquePlace(b, index)
	return (b.slots and b.slots["unique" .. index] and b.boxesShown ~= false and not b.boxesRefused and Z.UniqueLive())
		and true or false
end

-- Une rangée peut-elle passer à la ligne (Carré) ? Le jeu le fait avec SetFlowLayoutMaximumLineSize, en pixels.
-- Sans elle, la rangée rapetisse pour tenir sur une ligne (Z.AuraRows). L'ancien affichage pose chaque icône
-- lui-même : il passe toujours à la ligne. Z.boxWrap est lu sur un premier conteneur (Probe, plus bas).
function Z.CanWrapAuras()
	if not Z.HasAuraBoxes() then return true end
	return Z.boxWrap ~= false
end

-- Appel protégé d'une méthode du jeu : une erreur est notée une fois au journal, jamais avalée sans trace
local logged = {}
local function Call(object, method, ...)
	local f = type(object) == "table" and object[method]
	if not f then return end
	local ok, result = pcall(f, object, ...)
	if ok then return result end
	if not logged[method] then
		logged[method] = true
		Z:Log("Conteneur d'auras", method .. " : " .. tostring(result), "")
		Z:Print("Conteneur d'auras, " .. method .. " : " .. tostring(result))
	end
end

-- Pour /lyorune auras : l'état de chaque conteneur de la case, tel que le jeu le voit
local function Show(value)
	if issecret(value) then return "secret" end
	return tostring(value)
end

function Z.DescribeAuraBoxes(b, Add)
	local names = { "hots", "bars", "debuffs", "defensives", "controls", "drink", "slots" }
	if b.boxes.lockUnder then table.insert(names, "lockUnder") end -- (seulement sur une case trop courte : C101)
	if b.boxes.rescueLock then table.insert(names, "rescueLock") if b.boxes.rescueOther then table.insert(names, "rescueOther") end end -- (seulement avec un sort d'urgence qui peut être bloqué)
	if b.boxes.ccDispel then table.insert(names, 6, "ccDispel") end -- (seulement avec « Contrôle à dissiper d'abord »)
	if b.boxes.defMine then table.insert(names, 5, "defOther") table.insert(names, 6, "defMine") end -- (« Distinguer »)
	for _, name in ipairs(names) do
		local box = b.boxes[name]
		local ok, text = pcall(function()
			local point, relative, _, x, y = box:GetPoint()
			return ("%s : montré %s, visible %s, actif %s, joueur %s, taille %dx%d, échelle %.2f, opacité %s, ancre %s %s %d %d"):format(
				name, Show(box:IsShown()), Show(box:IsVisible()), Show(Call(box, "IsEnabled")), Show(Call(box, "GetUnit")),
				box:GetWidth(), box:GetHeight(), box:GetScale(), Show(box:GetEffectiveAlpha()), tostring(point),
				tostring(relative and relative.GetName and relative:GetName() or relative), x or 0, y or 0)
		end)
		Add(ok and text or (name .. " : " .. tostring(text)))
	end
	-- Les boutons dessinés par le jeu peuvent répondre par des valeurs secrètes : tout passe par Show et pcall
	local function Frame(button)
		if not button then return "aucun" end
		local ok, text = pcall(function()
			return "montré " .. Show(button:IsShown()) .. ", visible " .. Show(button:IsVisible())
				.. ", taille " .. Show(button:GetWidth()) .. " x " .. Show(button:GetHeight())
				.. ", opacité " .. Show(button:GetEffectiveAlpha())
		end)
		return ok and text or ("illisible : " .. tostring(text))
	end
	for key, list in pairs(b.boxButtons) do
		-- « dispellable » et « others » sont dans « debuffs », « lockouts » dans « hots », « lockbars » dans « bars »
		local box = b.boxes[key] or (key == "lockouts" and (b.boxes.lockUnder or b.boxes.hots)) or (key == "lockbars" and b.boxes.bars)
			or b.boxes.debuffs
		Add(("  groupe %s : boutons habillés %d, comptés par le jeu %s, premier %s"):format(key, #list,
			Show(Call(box, "GetAuraGroupFrameCount", key)), Frame(Call(box, "GetAuraGroupFrame", key, 1))))
	end
	for key, button in pairs(b.slots) do Add("  place " .. key .. " : " .. Frame(button)) end
	for method in pairs(logged) do Add("  erreur notée : " .. method) end
end

----------------------------------------------------------------------------------------------------
-- Numéros de sorts. Le jeu filtre par numéro, Lyorune connaît des noms (réglages, listes).
-- Un nom donne : le nombre tapé par le joueur, le sort de mon grimoire, tous ses rangs (Z.spellRanks), et les numéros vus sur les auras
-- quand elles étaient lisibles (hors combat), gardés dans LyoruneDB.auraIds pour les sessions suivantes.
----------------------------------------------------------------------------------------------------
local function Seen()
	Z.db.auraIds = Z.db.auraIds or {}
	return Z.db.auraIds
end

local function AddIds(set, name)
	if type(name) ~= "string" or name == "" then return end
	local number = tonumber(name)
	if number then set[number] = true return end
	local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	if type(info) == "table" and info.spellID then set[info.spellID] = true end
	for id in pairs(Z.rankIds and Z.rankIds[name] or {}) do set[id] = true end -- tous les rangs (Data.lua)
	local seen = Seen()[name]
	if type(seen) == "table" then
		for id in pairs(seen) do set[id] = true end
	end
end

local function Empty(set) return next(set) == nil end

-- Les numéros voulus par chaque élément, selon les réglages et la classe jouée
local function Wanted()
	local db = Z.db
	local corners, inCorner = {}, {}
	for point, name in pairs(Z.MyCorners()) do
		if name ~= "" then
			local set = {}
			AddIds(set, name)
			if not Empty(set) then
				corners[point] = set
				for id in pairs(set) do inCorner[id] = true end
			end
		end
	end
	local hots = {}
	for _, id in ipairs(Z.trackedSpells[Z.class] or {}) do
		hots[id] = true
		AddIds(hots, Z.SpellName(id))
	end
	for name in pairs(db.extraTracked) do AddIds(hots, name) end
	-- Mes buffs uniques en temps réel (C33) : chacun sa place fixe au début des repères des buffs, ils quittent la
	-- rangée de mes soins (jamais deux fois)
	local uniques = {}
	if Z.UniqueLive() then
		for index, check in ipairs(Z.uniqueChecks) do
			local set = { [check.id] = true }
			AddIds(set, check.name)
			uniques[index] = set
			for id in pairs(set) do hots[id] = nil end
		end
	end
	for id in pairs(inCorner) do hots[id] = nil end -- un sort placé dans un coin n'est plus dans la rangée
	-- Soins sur la durée des autres soigneurs (filtre « pas les miens » : jamais deux fois avec les miens)
	local others = {}
	if Z.OtherHotCount() > 0 then
		for id in pairs(Z.otherHotIds) do others[id] = true end
		for name in pairs(Z.otherHotNames) do AddIds(others, name) end
	end
	-- Gros défensifs : montrés à part pour tout lanceur, ils quittent la rangée de mes soins (jamais deux fois) ;
	-- ceux posés sur un autre joueur à part (« reçu d'un autre », réglage « defStyle »)
	local defensives, defOthers = {}, {}
	if db.showDefensives then
		for id in pairs(Z.defensiveIds or {}) do
			defensives[id] = true
			hots[id] = nil
			if Z.defensiveOtherIds and Z.defensiveOtherIds[id] then defOthers[id] = true end
		end
	end
	local ignored = {}
	for id in pairs(Z.ignoredDebuffs) do ignored[id] = true end
	for name in pairs(db.ignoredNames) do AddIds(ignored, name) end
	-- un sort de départ de « Toujours montrés » décoché : plus montré du tout (Âme affaiblie, Longanimité)
	for id in pairs(Z.ShownOff()) do ignored[id] = true end
	-- Affaiblissement qui bloque un de mes sorts : au bout de mes soins, il quitte la rangée des affaiblissements
	local lockouts = {}
	if Z.ShowsLockouts() then
		for id in pairs(Z.lockoutIds) do
			lockouts[id] = true
			ignored[id] = true
		end
	end
	-- Ma liste « À mettre en avant » gagne sur « À ignorer » (pas sur le sort bloqué, montré au bout de mes soins)
	local important, listed, rowIgnored = {}, {}, {}
	for name in pairs(db.importantNames) do AddIds(important, name) end
	for id in pairs(important) do
		if not lockouts[id] then
			ignored[id] = nil
			listed[id] = true
		end
	end
	-- « Toujours montrés » (sans le sort bloqué, Z.ShownIds) : gagnent aussi sur « À ignorer » ; avec leur place
	-- (Z.ShownPlace), ils rejoignent le groupe de tête, sinon ils restent parmi les autres (« Tous »)
	local shownRow = Z.ShownPlace() > 0
	for id in pairs(Z.ShownIds()) do
		ignored[id] = nil
		if shownRow then listed[id] = true end
	end
	-- Rangée des affaiblissements : ma liste a son propre groupe en tête, les autres groupes l'écartent (aucun doublon)
	for id in pairs(ignored) do rowIgnored[id] = true end
	for id in pairs(listed) do rowIgnored[id] = true end
	return hots, corners, ignored, important, defensives, lockouts, listed, rowIgnored, uniques, others, defOthers
end

-- Passage sur toutes les cases (Z:Refresh, Z.RefreshAuraBoxes) : les numéros voulus ne dépendent pas de la case,
-- ils sont calculés une fois, ainsi que leur empreinte (Signature). Valable pendant cette image seulement, même si le
-- passage s'interrompt sur une erreur. Les tables rendues par Wanted ne sont jamais modifiées ensuite.
local pass
function Z.BeginAuraPass() pass = { time = GetTime(), sorted = {} } end
function Z.EndAuraPass() pass = nil end
local function Pass()
	if pass and pass.time ~= GetTime() then pass = nil end
	return pass
end

local function WantedOnce()
	local current = Pass()
	if not current then return Wanted() end
	current.wanted = current.wanted or { Wanted() }
	return unpack(current.wanted, 1, 11)
end

-- Un nom qui intéresse Lyorune (soins suivis, coins, listes) : son numéro vaut la peine d'être retenu
local function Interesting(name)
	local db = Z.db
	if Z.trackedNames[name] or db.extraTracked[name] or db.ignoredNames[name] or db.importantNames[name]
		or (db.otherHots and Z.otherHotNames and Z.otherHotNames[name]) then
		return true
	end
	for _, wanted in pairs(Z.MyCorners()) do
		if wanted == name then return true end
	end
end

-- Un nom de liste d'affaiblissements est-il reconnu par son numéro ? (sinon le jeu ne peut pas le trouver en
-- combat, nom secret). Rend nil sans numéro. Faux si le jeu cache tous ses numéros sur les cases (C52, Z.HiddenDebuff)
-- ou, avec outsideLockouts, si tous sont des sorts bloqués (Âme affaiblie), montrés au bout de mes soins et jamais
-- dans la rangée des affaiblissements.
function Z.KnownAuraIds(name, outsideLockouts)
	local set = {}
	AddIds(set, name)
	if Empty(set) then return nil end
	if outsideLockouts and Z.ShowsLockouts() then
		for id in pairs(Z.lockoutIds) do set[id] = nil end
	end
	if Z.HasAuraBoxes() then
		for id in pairs(set) do
			if Z.HiddenDebuff(id) then set[id] = nil end -- Âme affaiblie, Longanimité : reconnues à leur allure
		end
	end
	return not Empty(set)
end

-- Le jeu cache-t-il ce nom sur les cases ? Vrai si on lui connaît des numéros et qu'aucun n'est « jamais secret » :
-- il ne peut alors ni être mis en avant ni être écarté (C52). Signalé dans les options.
function Z.AuraIdsHidden(name)
	if not Z.HasAuraBoxes() then return false end
	local set = {}
	AddIds(set, name)
	if Empty(set) then return false end
	for id in pairs(set) do
		if Z.NeverSecret(id) then return false end
	end
	return true
end

-- Numéro pris dans un lien de sort glissé dans une liste : retenu pour ce nom, comme un numéro vu hors combat
-- Rend vrai si le numéro est nouveau pour ce nom
function Z.RememberAuraId(name, id)
	if type(name) ~= "string" or name == "" or type(id) ~= "number" then return end
	local seen = Seen()
	if type(seen[name]) ~= "table" then seen[name] = {} end
	if seen[name][id] then return end
	seen[name][id] = true
	return true
end

-- Appelé par Auras.lua quand une aura est lisible (hors combat) : un numéro nouveau met les filtres à jour
local refilterQueued -- nil, « boxes » (filtres) ou « all » (la rangée change de taille)
function Z.LearnAuraId(name, id)
	if not name or not id or issecret(name) or issecret(id) or not Z.HasAuraBoxes() then return end
	if not Interesting(name) then return end
	local listed = Z.db.importantNames[name] and Z.DebuffPlaces()
	if not Z.RememberAuraId(name, id) then return end
	if Z.db.importantNames[name] and Z.RefreshOptionPages then Z.RefreshOptionPages() end -- le nom n'est plus gris
	if not refilterQueued then
		C_Timer.After(0, function()
			local all = refilterQueued == "all"
			refilterQueued = nil
			if all then Z:Refresh() else Z:Try("filtres des auras", Z.RefreshAuraBoxes) end
		end)
	end
	-- Un nom de « À mettre en avant » reconnu peut ouvrir une place dans la rangée : tout est remesuré
	if listed and Z.DebuffPlaces() ~= listed then refilterQueued = "all" else refilterQueued = refilterQueued or "boxes" end
end

----------------------------------------------------------------------------------------------------
-- Habillage des boutons créés par le jeu. Ce sont des objets protégés : leurs textures viennent toutes de
-- Containers.xml. Lyorune ne les touche que pendant leur création (le jeu l'y autorise), ou plus tard quand
-- le jeu répond qu'ils sont accessibles (CanBeAccessedInContext). Tout passe par Call : jamais d'erreur.
----------------------------------------------------------------------------------------------------
-- Élément déclaré dans Containers.xml (nil s'il manque)
local function Part(object, key)
	return type(object) == "table" and object[key] or nil
end

local function Open(button)
	return button ~= nil and Call(button, "CanBeAccessedInContext") == true
end

local function Silent(button)
	Call(button, "EnableMouse", false) -- les clics vont à la case (clic-soin), jamais aux icônes
	Call(button, "SetMouseClickEnabled", false)
	Call(button, "SetMouseMotionEnabled", false)
end

-- Infobulle du jeu au survol d'une icône (étape 38, réglage « auraTooltips ») : le jeu l'ouvre, la remplit et la
-- tient à jour lui-même, même quand l'aura est secrète. Le clic reste coupé (il va à la case : clic-soin intact) ;
-- seul le mouvement de la souris est vu, et il est rendu à la case (propagation) : elle se sait toujours survolée,
-- ses touches au survol et « @mouseover » marchent sur l'icône (essai en jeu du 29/11/2026, en combat aussi).
-- Si le jeu refuse la propagation, l'icône reste muette : jamais une touche au survol perdue en silence.
-- Z.auraPropagation : nil (aucune icône encore réglée), true (acceptée) ou false (refusée), dit par /lyorune diag.
-- harmful : un affaiblissement (rangée des affaiblissements, contrôle subi, sort que je ne peux pas relancer, image
-- du type à dissiper) ; les autres icônes n'ont l'infobulle qu'avec « Toutes » (réglage « auraTooltipsWhich »).
-- Icône née en plein combat : le jeu peut y refuser ce réglage ; elle est reprise à la fin du combat (C68), au lieu
-- de rester muette jusqu'à la reconstruction de la case.
local mute = setmetatable({}, { __mode = "k" }) -- mute[bouton] = harmful, à reprendre hors combat
local function Hover(button, harmful)
	Silent(button)
	mute[button] = nil
	local mode = Z.db.auraTooltips
	if mode ~= "ALWAYS" and mode ~= "OOC" then return end
	if not harmful and Z.db.auraTooltipsWhich ~= "ALL" then return end
	local propagate = button.SetPropagateMouseMotion
	local accepted = propagate and pcall(propagate, button, true)
	-- un refus sans erreur (action bloquée) se voit à la relecture : la propagation n'est pas allumée
	local read = accepted and button.GetPropagateMouseMotion
	if read then
		local ok, on = pcall(read, button)
		accepted = ok and on == true
	end
	if not accepted then
		if InCombatLockdown() then mute[button] = harmful or false else Z.auraPropagation = false end
		return
	end
	Z.auraPropagation = Z.auraPropagation ~= false -- un refus déjà vu reste dit (/lyorune diag)
	Call(button, "SetMouseMotionEnabled", true)
	Call(button, "SetHideTooltipInCombat", mode == "OOC")
end

Z:On("PLAYER_REGEN_ENABLED", function()
	for button, harmful in pairs(mute) do
		if Open(button) then Z:Try("infobulles des icônes", Hover, button, harmful) end -- (sinon, au prochain combat fini)
	end
end)

-- Secondes restantes d'un groupe d'icônes qui n'est pas celui de mes soins (1.43.0) : affaiblissements et contrôle
-- subi (« debuffCountdown »), sort que je ne peux pas relancer (« lockoutCountdown ») ; jamais les gros défensifs
local function Numbers(key)
	local db = Z.db
	if key == "lockouts" or key == "rescueLock" or key == "rescueOther" then return db.lockoutCountdown and true or false end
	if key == "listedRow" or key == "dispellable" or key == "others" or key == "controls" or key == "ccDispel" then return db.debuffCountdown and true or false end
	return false
end

-- Réglages d'une icône : cercle, décompte (police à la taille de l'icône), charges, voile de fin (seulement pour
-- mes soins). numbers : secondes restantes d'une autre icône (Numbers)
local function StyleIcon(button, mine, size, numbers)
	local db = Z.db
	local cooldown = button.Cooldown
	if mine then numbers = db.hotCountdown end
	Call(cooldown, "SetDrawSwipe", not mine or db.hotSwipe)
	Call(cooldown, "SetHideCountdownNumbers", not numbers)
	if numbers then Call(cooldown, "SetCountdownFont", Z.CountdownFont(size)) end
	Call(button.Texts, "SetAlpha", (not mine or db.hotCharges) and 1 or 0)
	Call(button.Veil, "SetAlpha", (mine and db.hotFade) and 1 or 0)
end

-- Icône d'aura ; mine = un de mes soins ; size = taille de sa rangée ; edge = couleur du liseré (noir sinon) ;
-- dark = assombrie (un sort que je ne peux pas relancer) ; numbers = secondes restantes (StyleIcon) ; typed =
-- liseré à la couleur du type de l'affaiblissement, posée par le jeu (même en combat), noir sans type ;
-- harmful = un affaiblissement (Hover) ; badge = image du type posée par le jeu sur le coin haut gauche (point B,
-- style « Icon », comme l'ancienne icône du type à dissiper de la 1.43.0)
-- Les quatre bords fins du liseré (Containers.xml) : rien derrière l'image, une icône que le jeu montre avant
-- d'avoir son image (chargement d'une instance) reste transparente au lieu d'un carré noir (C87)
local EDGES = { "EdgeTop", "EdgeBottom", "EdgeLeft", "EdgeRight" }

local function DressIcon(button, mine, size, edge, dark, numbers, typed, harmful, badge)
	Hover(button, harmful)
	if badge then
		local mark, side = Part(button.Texts, "Badge"), Z.BadgeFor(size)
		Call(mark, "SetSize", side, side)
		Call(button, "AddDispelTypeTexture", mark, {
			style = Enum.CustomAuraButtonDispelTypeTextureStyle.Icon, showWhenHarmful = true, showWhenHelpful = false,
		})
	end
	if typed then
		local options = {
			style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
			showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = true, -- sans type : noir
			customDispelColorCurve = Z.EdgeCurve(),
		}
		for _, key in ipairs(EDGES) do
			Call(button[key], "SetColorTexture", 1, 1, 1, 1)
			Call(button[key], "SetVertexColor", 0, 0, 0, 1)
			Call(button, "AddDispelTypeTexture", button[key], options)
		end
	end
	if dark then
		Call(button.Icon, "SetDesaturated", true)
		Call(button.Icon, "SetVertexColor", Z.LOCKOUT_SHADE, Z.LOCKOUT_SHADE, Z.LOCKOUT_SHADE)
	end
	if edge then
		for _, key in ipairs(EDGES) do Call(button[key], "SetColorTexture", edge[1], edge[2], edge[3], 1) end
	end
	Call(button.Texts, "SetFrameLevel", (Call(button.Cooldown, "GetFrameLevel") or 1) + 1)
	Call(button, "SetIcon", button.Icon)
	Call(button, "SetDurationCooldown", button.Cooldown)
	Call(button, "SetApplicationCount", Part(button.Texts, "Count"), {})
	-- Fin du soin : le jeu montre ce voile pendant les derniers instants (réglage « hotFade »)
	if mine then Call(button, "AddPandemicRegion", button.Veil) end
	StyleIcon(button, mine, size, numbers)
end

-- Barre fine : couleur selon son rang (grise pour un sort que je ne peux pas relancer), largeur selon la case
-- entry : son groupe (Plan), qui porte la taille des barres fines (rows.bars : côte à côte, point F)
local function DressBar(button, index, color, entry)
	Silent(button)
	color = color or Z.BAR_COLORS[index] or Z.BAR_COLORS[1]
	Call(button.Bar, "SetStatusBarColor", color[1], color[2], color[3])
	Call(button.Bar, "SetSize", entry.w, entry.h)
	Call(button, "SetDurationBar", button.Bar, { direction = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime })
end

-- Places fixes : position et taille, refaites à chaque changement d'options quand le jeu l'autorise
local function PlaceCorner(b, button, point)
	local size, sign = Z.CornerSize(b), Z.CORNER_SIGN[point]
	Call(button, "SetSize", size, size)
	Call(button, "ClearAllPoints")
	Call(button, "SetPoint", point, b.boxes.slots, point, sign[1] * 2, sign[2] * 2)
end

-- Place de la grande image dans la case : la même pour la grande icône (PlaceBig) et son infobulle (PlaceTip)
local function BigHome(b)
	local dx, dy = Z.Offset("big")
	return (b.rows or Z.AuraRows()).homes.big, dx, dy
end

local function PlaceBig(b, button)
	local db = Z.db
	local home, dx, dy = BigHome(b)
	local big = home.w
	Call(button, "SetAllPoints", b.boxes.slots)
	Call(button.Face, "SetSize", big, big)
	Call(button.Face, "ClearAllPoints")
	Call(button.Face, "SetPoint", home.point, button, home.relPoint, home.x + dx, home.y + dy)
	Call(button.Face, "SetShown", db.bossDebuffs)
	Call(button.Glow, "SetShown", db.importantGlow)
	-- secondes restantes, comme les autres affaiblissements (1.43.0)
	local cooldown = Part(button.Face, "Cooldown")
	Call(cooldown, "SetHideCountdownNumbers", not db.debuffCountdown)
	if db.debuffCountdown then Call(cooldown, "SetCountdownFont", Z.CountdownFont(big)) end
end

-- Infobulle de la grande icône (étape 38) : un bouton sans image exactement sur la grande image (même place que
-- Face dans PlaceBig), jamais sur toute la case
local function PlaceTip(b, button)
	local home, dx, dy = BigHome(b)
	Call(button, "SetSize", home.w, home.w)
	Call(button, "ClearAllPoints")
	Call(button, "SetPoint", home.point, b.boxes.slots, home.relPoint, home.x + dx, home.y + dy)
end

-- Buff unique numéro « index » (C33) : exactement sur la place de son repère gris (Z.BuffIcon), qu'il recouvre
-- entièrement (liseré noir compris) tant qu'il est là. Accroché à la case, jamais à la barre de vie : un bouton
-- protégé accroché à elle empêcherait de la replacer en combat (LayoutBars, Frames.lua).
-- La place donnée est retenue (b.uniqueSpots) : le jeu verrouille ses boutons tant que les auras sont secrètes, en
-- combat comme pendant tout un champ de bataille (C92) ; le repère gris se pose alors sur le bouton, là où il est
-- resté (Z.UniqueSpot, Auras.lua), jamais à côté.
local function PlaceUnique(b, button, index)
	local x, y, size, dir = Z.BuffMarkPlace(b)
	Call(button, "SetSize", size, size)
	Call(button, "ClearAllPoints")
	local inset = Z.UI.Inset(Z:Theme().borderSize, Z.db.corners == "ROUND") -- (le coin de la barre de vie)
	-- la barre de mana que le joueur aura, pas celle du moment : créé pendant un changement de joueur, le bouton
	-- verrouillé ensuite ne la suivrait plus (C92)
	local power = Z.PowerWantedFor and Z.PowerWantedFor(b)
	if power == nil then power = b.powerShown end
	local spotX, spotY = inset + x + dir * (index - 1) * (size + 2), Z.HealthFoot(inset, power) + y
	Call(button, "SetPoint", "BOTTOMLEFT", b.over, "BOTTOMLEFT", spotX, spotY)
	b.uniqueSpots = b.uniqueSpots or {}
	b.uniqueSpots[index] = { x = spotX, y = spotY, size = size }
end

-- Place réelle du bouton de mon buff unique numéro « index » (x, y depuis le coin bas gauche de b.over, taille), ou
-- nil s'il n'a pas encore de place
function Z.UniqueSpot(b, index)
	return b.uniqueSpots and b.uniqueSpots[index]
end

-- Mes buffs uniques à leur place quand la barre de mana paraît ou part. Ceux que le jeu ne laisse pas toucher
-- attendent la fin du combat ou du blocage (champ de bataille : C92), puis leur case relit ses repères gris.
local late = {}
function Z.PlaceUniques(b)
	for index = 1, b.slots and #(Z.uniqueChecks or {}) or 0 do
		local button = b.slots["unique" .. index]
		if Open(button) then PlaceUnique(b, button, index)
		elseif button then late[b] = true end
	end
end

local function PlaceLate()
	if not next(late) then return end
	local cells = late
	late = {}
	for b in pairs(cells) do
		Z:Try("buffs uniques", Z.PlaceUniques, b)
		if b.unit and Z.QueueAuras then Z.QueueAuras(b) end -- le repère gris suit le bouton à sa nouvelle place
	end
end
Z:On("PLAYER_REGEN_ENABLED", PlaceLate)
Z:On("ADDON_RESTRICTION_STATE_CHANGED", PlaceLate)

local function DressCorner(b, point)
	return function(button)
		Hover(button)
		local color = Z.CORNER_COLORS[point]
		Call(button.Fill, "SetVertexColor", color[1], color[2], color[3], 1)
		Call(button, "SetDurationCooldown", button.Cooldown)
		PlaceCorner(b, button, point)
	end
end

local SIDES = { "Top", "Bottom", "Left", "Right" } -- (bordure de dissipation, Containers.xml)

local function DressDispel(b)
	return function(button)
		Silent(button)
		Call(button, "SetAllPoints", b.boxes.slots)
		local function Options(veil)
			return {
				style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
				showWhenHarmful = true, showWhenHelpful = false,
				customDispelColorCurve = Z.DispelCurve(veil),
			}
		end
		local edge = Options(false)
		for _, key in ipairs(SIDES) do
			Call(button, "AddDispelTypeTexture", button[key], edge)
		end
		-- voile léger : la vie reste visible dessous (une opacité pleine cachait toute la barre)
		Call(button, "AddDispelTypeTexture", button.Fill, Options(true))
	end
end

local function DressTip(b)
	return function(button)
		Hover(button, true)
		PlaceTip(b, button)
	end
end

local function DressBig(b)
	return function(button)
		Silent(button)
		Call(button, "SetIcon", Part(button.Face, "Icon"))
		Call(button, "SetDurationCooldown", Part(button.Face, "Cooldown"))
		Call(Part(button.Glow, "Pulse"), "Play")
		PlaceBig(b, button)
	end
end

----------------------------------------------------------------------------------------------------
-- Construction des conteneurs d'une case.
-- Règles du jeu, vérifiées sur Forever :
--   * ordre : créer, ancrer, SetUnit, AddAuraGroup / AddAuraSlot, SetEnabled(true) en dernier ;
--   * jamais de création ni de SetEnabled en combat : la construction attend la fin du combat ;
--   * un filtre ne se modifie pas : un réglage changé reconstruit les conteneurs (l'ancien est caché).
----------------------------------------------------------------------------------------------------
local function NilIfEmpty(set) if set and next(set) then return set end end

-- C50 : le jeu ne compare jamais le numéro d'un affaiblissement posé sur un allié ou sur moi, même hors combat, sauf
-- pour un sort qu'il classe « jamais secret » : sinon un groupe « par numéro » reste vide, et une liste à écarter
-- est ignorée. Un client sans ce classement compare tout. Le classement d'un sort ne change pas pendant la session.
Z.neverSecret = {} -- (vidé par les tests)
function Z.NeverSecret(id)
	local secrets, levels = C_Secrets, Enum and Enum.SecrecyLevel
	if not (secrets and secrets.GetSpellAuraSecrecy and levels and levels.NeverSecret ~= nil) then return true end
	local known = Z.neverSecret
	if known[id] == nil then
		local ok, level = pcall(secrets.GetSpellAuraSecrecy, id)
		known[id] = ok and not issecret(level) and level == levels.NeverSecret
	end
	return known[id]
end

-- Un sort qui bloque un autre sort (Âme affaiblie, Longanimité), de toutes les classes (Z.lockoutNames, Data.lua)
local function LockoutLike(id)
	return Z.lockoutNames ~= nil and Z.lockoutNames[Z.SpellName(id) or ""] == true
end

-- Un affaiblissement que le jeu ne laisse pas montrer sur une case (numéro caché, ni reconnu à ce qu'il est) :
-- signalé dans la liste « Toujours montrés » des options
function Z.HiddenDebuff(id)
	return not Z.NeverSecret(id) and not LockoutLike(id)
end

-- Les numéros que le jeu compare, et vrai s'il en reste un qui bloque un sort
local function Comparable(set)
	local exact, lockoutLike = {}, false
	for id in pairs(set) do
		if Z.NeverSecret(id) then
			exact[id] = true
		elseif LockoutLike(id) then
			lockoutLike = true
		end
	end
	return exact, lockoutLike
end

-- Même chose, une fois par passage sur toutes les cases pour une liste de Wanted (la table rendue est alors partagée,
-- jamais modifiée, et son empreinte n'est triée qu'une fois)
local function ComparableOnce(set)
	local current = Pass()
	if not current then return Comparable(set) end
	current.comparable = current.comparable or {}
	local known = current.comparable[set]
	if not known then
		known = { Comparable(set) }
		current.comparable[set] = known
	end
	return known[1], known[2]
end

-- Âme affaiblie et Longanimité reconnues à ce qu'elles sont quand le jeu cache leur numéro : affaiblissement posé
-- par un joueur, sans type de dissipation, court, pas une aura de boss ni de rôle. Un autre de ce genre (Récemment
-- bandé) peut prendre leur place. Durée large : Âme affaiblie 15 s, Longanimité de 30 s à 2 min selon les versions.
local LOCKOUT_LOOK = {
	excludeDispelTypes = { Magic = true, Curse = true, Disease = true, Poison = true, Bleed = true, Enrage = true },
	maxDuration = 120, isBossOrRoleAura = false, isFromPlayerOrPlayerPet = true,
}

-- Les mêmes, reconnues une par une (le bout de mes soins, l'icône grise du sauvetage) : la durée exacte de chacune
-- (tables du client, limite comprise : Blizzard_CustomAuraContainer.lua). Âme affaiblie, 15 s : ni « Récemment bandé »
-- (60 s), ni l'effet de la Déflagration des arcanes sur le mage (18 s) n'y passent. Longanimité, 60 s : pour un paladin,
-- le jeu la classe « prioritaire » d'après son vrai numéro (Blizzard_FrameXMLUtil, AuraUtil.IsPriorityDebuff), ce
-- que ne sont ni l'un ni l'autre ; un filtre ouvert aux addons (isPriorityAura).
local LOCKOUT_SECONDS = { [6788] = 15, [25771] = 60 }
local FORBEARANCE = 25771
local looks = {}
-- Vrai si le jeu reconnaît cet affaiblissement à son numéro : un coup d'un joueur ennemi ne peut pas passer pour lui
function Z.SureLockout(id)
	if id ~= FORBEARANCE or Z.class ~= "PALADIN" or not (AuraUtil and AuraUtil.IsPriorityDebuff) then return false end
	local ok, priority = pcall(AuraUtil.IsPriorityDebuff, id)
	return ok and not issecret(priority) and priority == true
end
local function LockoutLook(id)
	local sure = Z.SureLockout(id)
	local key = tostring(id) .. tostring(sure)
	if not looks[key] then
		local look = {}
		for field, value in pairs(LOCKOUT_LOOK) do look[field] = value end
		look.maxDuration = LOCKOUT_SECONDS[id] or look.maxDuration
		if sure then look.isPriorityAura = true end
		looks[key] = look
	end
	return looks[key]
end
-- Plusieurs d'un coup (« Toujours montrés », une seule façon de choisir par groupe) : l'allure de la plus longue
local function LongestLook(set)
	local best, most
	for id in pairs(set) do
		local seconds = LOCKOUT_SECONDS[id]
		if seconds and seconds > (most or 0) then best, most = id, seconds end
	end
	return best and LockoutLook(best) or LOCKOUT_LOOK
end
-- Jamais un contrôle (étourdissement, peur) pris pour l'un d'eux
local LOCKOUT_FILTER = "HARMFUL|!CROWD_CONTROL"

-- « Utiles » : le jeu trie comme pour ses cadres de raid si ce client sait le faire (politique de traitement des
-- auras) ; sinon seule la durée trie
local USEFUL_SECONDS = 300
function Z.UsefulPolicy()
	local changed = AuraUtil and AuraUtil.AuraUpdateChangedType
	return (changed and changed.Debuff and CustomAuraContainerAuraProcessingPolicy
		and CustomAuraContainerAuraProcessingPolicy.ProcessAura) and true or false
end

-- Ce que les conteneurs d'une case doivent montrer, selon les réglages et la classe jouée.
-- Chaque entrée : conteneur, clé, filtre du jeu, filtres de candidats, nombre (groupes) ou place fixe.
local function Plan(b)
	local db = Z.db
	local hots, corners, ignored, important, defensives, lockouts, listedIds, rowIgnored, uniques, others, defOthers = WantedOnce()
	-- Ce que le jeu ne laisse régler qu'à la création d'un bouton (il le protège ensuite) : place et taille de la
	-- grande icône, taille des coins, largeur des barres, taille et coin de départ des rangées (Z.AuraRows),
	-- réglages des icônes, leur infobulle (Hover). Un changement reconstruit les conteneurs (en combat : à la fin du combat).
	local rows = b.rows or Z.AuraRows()
	local bigX, bigY = Z.Offset("big")
	local drinkSize = select(3, Z.DrinkPlace(b))
	local look = table.concat({ tostring(db.debuffCountdown), tostring(db.lockoutCountdown), bigX, bigY, Z.BigIconSize(b),
		rows.homes.big.x, rows.homes.big.y, Z.CornerSize(b), rows.bars.w, rows.bars.h, drinkSize,
		rows.hots.size, rows.hots.point, rows.debuffs.size, rows.debuffs.point, tostring(rows.debuffs.big), rows.defensives.size, rows.controls.size,
		tostring(db.hotSwipe), tostring(db.hotCountdown), tostring(db.hotFade), tostring(db.hotCharges),
		tostring(db.bossDebuffs), tostring(db.importantGlow), tostring(db.auraTooltips),
		tostring(db.auraTooltipsWhich) }, ",")
	local plan = { look = look, groups = {}, slots = {}, rows = rows }
	local function Group(box, key, filter, candidates, max, index, template, dress, size)
		size = size or rows[box] and rows[box].size or 12 -- barres fines : leur taille est donnée à part (Build)
		table.insert(plan.groups, { box = box, key = key, filter = filter, candidates = candidates, max = max,
			index = index, template = template, dress = dress, size = size, w = rows.bars.w, h = rows.bars.h })
	end
	local function Slot(key, filter, candidates, template, dress)
		table.insert(plan.slots, { key = key, filter = filter, candidates = candidates, template = template, dress = dress })
	end

	if db.showHots and not Empty(hots) then
		Group("hots", "hots", "HELPFUL|PLAYER", { includeSpellIDs = hots }, Z.HotCount(rows), 1, "LyoruneAuraIcon", "mine")
		Group("bars", "bars", "HELPFUL|PLAYER", { includeSpellIDs = hots }, Z.HotCount(rows), 1, "LyoruneAuraBar", "bar")
	end
	-- Âme affaiblie (posée par n'importe qui) : après mes soins, dans la même rangée, assombrie. Numéro caché par le
	-- jeu (C50) : reconnue à ce qu'elle est, dans tous les modes (sa place est comptée dans la rangée ; en « Tous »,
	-- les autres affaiblissements peuvent la montrer aussi, le jeu n'écartant pas son numéro). Un seul groupe ainsi :
	-- celui-ci passe avant ma liste.
	local lockExact, lockByLook = ComparableOnce(lockouts)
	local lockCandidates = lockByLook and LockoutLook(next(lockouts)) or not Empty(lockExact) and { includeSpellIDs = lockExact }
	-- (case trop courte : sa place part du bout de mes soins, Z.LockoutCount, Themes.lua)
	local lockCount = Z.LockoutCount(rows)
	if lockCandidates and lockCount > 0 then
		Group("hots", "lockouts", lockByLook and LOCKOUT_FILTER or "HARMFUL", lockCandidates, lockCount, 2, "LyoruneAuraIcon", "lockout")
		Group("bars", "lockbars", lockByLook and LOCKOUT_FILTER or "HARMFUL", lockCandidates, lockCount, 2, "LyoruneAuraBar", "lockbar")
	elseif lockCandidates then -- C101 : alors sous la dernière place des affaiblissements, dans un conteneur à elle
		local under = Z.LockoutUnder(rows)
		plan.lockUnder = under ~= nil
		if under then
			Group("lockUnder", "lockouts", lockByLook and LOCKOUT_FILTER or "HARMFUL", lockCandidates, 1, 1, "LyoruneAuraIcon", "lockout", under.size)
		end
	end
	-- Soins sur la durée des autres soigneurs : au bout de la rangée, après mes soins, bordure grise
	local otherCount = Z.OtherHotCount(rows) -- (aucun sur une petite case qui les a retirés : point E)
	if otherCount > 0 and not Empty(others) then
		local candidates = { includeSpellIDs = others }
		Group("hots", "otherHots", Z.OTHER_HOTS, candidates, otherCount, 3, "LyoruneAuraIcon", "otherHot")
		Group("bars", "otherBars", Z.OTHER_HOTS, candidates, otherCount, 3, "LyoruneAuraBar", "otherBar")
	end
	-- Boisson : montrée seulement sur les soigneurs (Visibility), à côté de leur mana basse
	if db.drinkHealers and Z.drinkIds and not Empty(Z.drinkIds) then
		Group("drink", "drink", "HELPFUL", { includeSpellIDs = Z.drinkIds }, 1, 1, "LyoruneAuraIcon", "other", drinkSize)
	end
	for _, point in ipairs(Z.CORNERS) do
		if corners[point] then
			Slot(point, "HELPFUL|PLAYER", { includeSpellIDs = corners[point] }, "LyoruneAuraSquare", "corner")
		end
	end

	-- Un de ma liste « À mettre en avant » d'abord, quel que soit le mode ; puis ceux que je peux dissiper
	-- moi-même (filtre RAID du jeu, réglage « dispelCount »), puis les autres (!RAID : le contraire exact, ni trou
	-- ni doublon ; réglage « debuffCount »). Le jeu sait ce que je peux dissiper, même un sort appris en montant de
	-- niveau. « Utiles » : le jeu choisit comme pour ses cadres de raid (type d'aura traité « affaiblissement »),
	-- et rien de plus de 5 minutes (Déserteur, Épuisement, fêtes).
	local excluded = NilIfEmpty(ignored)
	if db.showDebuffs then
		local listed, dispel, others = Z.DebuffPlaces(rows)
		local rowExcluded = NilIfEmpty(rowIgnored)
		-- ma liste par numéro ; Âme affaiblie ou Longanimité au numéro caché (C50) : reconnues à ce qu'elles sont,
		-- et alors seules (un groupe ne prend qu'une façon de choisir ; les autres numéros de ma liste sont presque
		-- toujours cachés aussi). Pas quand les autres les montrent déjà (« Tous », ou « Utiles » sans le choix du
		-- jeu : seule la durée trie) : un doublon
		local othersAll = others > 0 and (db.debuffMode == "ALL" or db.debuffMode == "USEFUL" and not Z.UsefulPolicy())
		local made = false
		if listed > 0 and not Empty(listedIds) then
			local exact, like = ComparableOnce(listedIds)
			local byLook = like and not othersAll and not lockByLook
			local candidates = byLook and LongestLook(listedIds)
				or not Empty(exact) and { includeSpellIDs = exact }
			if candidates then
				Group("debuffs", "listedRow", byLook and LOCKOUT_FILTER or "HARMFUL", candidates, listed, 1, "LyoruneAuraIcon", "debuff")
				made = true
			end
		end
		-- groupe de tête absent : ses places reviennent aux autres (la rangée garde sa longueur)
		if not made and others > 0 then others = others + listed end
		-- (plus grands que les autres, réglage « dispelBig » : chaque groupe donne au jeu la taille de ses icônes)
		Group("debuffs", "dispellable", Z.DISPEL_MINE, { excludeSpellIDs = rowExcluded }, dispel, 2,
			"LyoruneAuraIcon", "debuff", rows.debuffs.big)
		if others > 0 then
			local candidates = { excludeSpellIDs = rowExcluded }
			if db.debuffMode == "USEFUL" then
				candidates.maxDuration = USEFUL_SECONDS
				plan.useful = Z.UsefulPolicy() -- le conteneur reçoit alors la politique du jeu (Build)
				if plan.useful then candidates.processedAuraType = AuraUtil.AuraUpdateChangedType.Debuff end
			end
			Group("debuffs", "others", Z.DISPEL_OTHERS, candidates, others, 3, "LyoruneAuraIcon", "debuff")
		end
	end
	-- Gros défensifs de tout lanceur, et contrôle subi : le jeu les reconnaît lui-même, même en combat
	-- « Distinguer » (1.75.0) : un seul à la fois. Le jeu ne filtre le lanceur que pour « vous » (PLAYER) et n'a pas
	-- de plafond commun à deux groupes d'un conteneur : trois conteneurs à la même place, par-dessus dans cet ordre,
	-- le sien (tous, bleu), reçu d'un autre (Z.defensiveOtherIds, or), le vôtre (vert, un quart plus grand, qui
	-- couvre les deux autres)
	if db.showDefensives and not Empty(defensives) then
		local split = db.defStyle == "SPLIT"
		plan.defSplit = split
		Group("defensives", "defensives", "HELPFUL", { includeSpellIDs = defensives }, split and 1 or Z.DefensiveCount(), 1,
			"LyoruneAuraIcon", "defensive")
		if split then
			if not Empty(defOthers) then
				Group("defOther", "defOther", "HELPFUL", { includeSpellIDs = defOthers }, 1, 1, "LyoruneAuraIcon", "defOther",
					rows.defensives.size)
			end
			Group("defMine", "defMine", "HELPFUL|PLAYER", { includeSpellIDs = defensives }, 1, 1, "LyoruneAuraIcon", "defMine",
				Z.MyDefensiveRow(rows.defensives).size)
		end
	end
	-- Contrôle à dissiper d'abord (1.72.0) : celui que je peux dissiper (filtre RAID du jeu) dans son conteneur, un
	-- cran au-dessus, et les autres (!RAID : le contraire exact) dans celui des contrôles. Le jeu n'a pas de plafond
	-- commun à deux groupes d'un conteneur : deux conteneurs à la même place, le mien par-dessus.
	if db.showControls then
		local first = db.ccFirst and true or false
		plan.ccFirst = first
		if first then
			Group("ccDispel", "ccDispel", Z.DISPEL_MINE .. "|CROWD_CONTROL", { excludeSpellIDs = excluded }, 1, 1,
				"LyoruneAuraIcon", "ccDispel", rows.controls.size)
		end
		Group("controls", "controls", (first and Z.DISPEL_OTHERS or "HARMFUL") .. "|CROWD_CONTROL",
			{ excludeSpellIDs = excluded }, 1, 1, "LyoruneAuraIcon", "control")
	end
	-- Joueur bloqué pour mon sort d'urgence : l'affaiblissement qui l'empêche, par-dessus l'icône du sauvetage. Numéro
	-- caché (C50) : reconnu à ce qu'il est (LockoutLook), jamais un contrôle (étourdissement, peur).
	local blocker, blockerSet = nil, nil
	if not b.isPet and Z.RescueBlocker then blocker, blockerSet = Z.RescueBlocker() end
	if blocker then
		local exact, like = ComparableOnce(blockerSet)
		local candidates = like and LockoutLook(blocker)
			or not Empty(exact) and { includeSpellIDs = exact }
		if candidates then
			plan.rescueLock = blocker
			-- à son allure seulement (Âme affaiblie) : la mienne, sûre (filtre PLAYER du jeu), et celle d'un autre prêtre dans
			-- un second conteneur, caché en champ de bataille où un coup ennemi lui ressemblerait (Frames.lua, UpdateLow)
			plan.rescueSplit = like and not Z.SureLockout(blocker)
			Group("rescueLock", "rescueLock", plan.rescueSplit and "HARMFUL|PLAYER" or LOCKOUT_FILTER, candidates, 1, 1,
				"LyoruneAuraIcon", "rescueLock", rows.controls.size)
			if plan.rescueSplit then
				Group("rescueOther", "rescueOther", LOCKOUT_FILTER .. "|!PLAYER", candidates, 1, 1, "LyoruneAuraIcon", "rescueLock",
					rows.controls.size)
			end
		end
	end
	-- Mes buffs uniques (C33) : une place fixe chacun, à l'endroit de son repère gris (Auras.lua, UpdateBuffs)
	for index, set in ipairs(uniques) do
		Slot("unique" .. index, "HELPFUL|PLAYER", { includeSpellIDs = set }, "LyoruneAuraIcon", "unique")
		plan.slots[#plan.slots].index = index
	end
	-- leur place suit celle des repères : réglée à la création des boutons, elle refait les conteneurs si elle change
	if #uniques > 0 then plan.look = plan.look .. "," .. table.concat({ Z.BuffMarkPlace(b) }, ",") end
	if db.showDispel then Slot("dispel", Z.DISPEL_MINE, nil, "LyoruneAuraCover", "dispel") end
	if db.bossDebuffs or db.importantGlow then
		-- grande icône montrée et infobulles allumées : un bouton sans image sur la seule grande image, qui suit la
		-- même aura (le grand bouton couvre toute la case : il reste muet)
		local tip = db.bossDebuffs and db.auraTooltips ~= "NO"
		Slot("boss", "HARMFUL", { isBossAura = true }, "LyoruneAuraBig", "big")
		if tip then Slot("bossTip", "HARMFUL", { isBossAura = true }, "LyoruneAuraTip", "tip") end
		-- seulement les numéros que le jeu compare (C52) : les autres laisseraient la place vide
		local exact = ComparableOnce(important)
		if not Empty(exact) then
			Slot("listed", "HARMFUL", { includeSpellIDs = exact }, "LyoruneAuraBig", "big")
			if tip then Slot("listedTip", "HARMFUL", { includeSpellIDs = exact }, "LyoruneAuraTip", "tip") end
		end
	end
	-- badge du type sur les icônes à dissiper (point B) : réglé à la création des boutons
	plan.look = plan.look .. "," .. tostring(db.dispelIcon)
	return plan
end

-- Empreinte d'un plan : deux plans égaux donnent le même texte (rien à reconstruire)
local function Sorted(set)
	local list = {}
	for key, value in pairs(set or {}) do list[#list + 1] = tostring(key) .. "=" .. tostring(value) end
	table.sort(list)
	return table.concat(list, ",")
end

-- Une liste de numéros (table de Wanted, partagée par les cases d'un même passage) : triée une fois par passage
local function SortedSet(set)
	local current = Pass()
	if not current then return Sorted(set) end
	local text = current.sorted[set]
	if not text then
		text = Sorted(set)
		current.sorted[set] = text
	end
	return text
end

local function Signature(plan)
	local parts = { plan.look }
	for _, list in ipairs({ plan.groups, plan.slots }) do
		for _, entry in ipairs(list) do
			local candidates = {}
			for key, value in pairs(entry.candidates or {}) do
				candidates[key] = type(value) == "table" and "{" .. SortedSet(value) .. "}" or tostring(value)
			end
			parts[#parts + 1] = (entry.box or "slot") .. ":" .. entry.key .. ":" .. entry.filter .. ":" .. tostring(entry.max)
				.. ":" .. Sorted(candidates)
		end
	end
	return table.concat(parts, "|")
end

local DEFENSIVE_EDGES = { defensive = "DEFENSIVE_EDGE", defOther = "DEFENSIVE_OTHER_EDGE", defMine = "DEFENSIVE_MINE_EDGE" }
local function Dresser(b, entry)
	local how = entry.dress
	if how == "mine" then return function(button) DressIcon(button, true, entry.size) end end
	if how == "other" then return function(button) DressIcon(button, false, entry.size) end end
	if how == "debuff" then
		local numbers, typed = Numbers(entry.key), Z.db.showDispel and true or false
		-- badge du type : seulement sur ceux que je peux dissiper (point B)
		local badge = entry.key == "dispellable" and Z.db.dispelIcon and true or false
		return function(button) DressIcon(button, false, entry.size, nil, false, numbers, typed, true, badge) end
	end
	if DEFENSIVE_EDGES[how] then
		local edge = Z[DEFENSIVE_EDGES[how]] -- (bleu, or pour reçu d'un autre, vert pour le vôtre : Auras.lua)
		return function(button) DressIcon(button, false, entry.size, edge) end
	end
	if how == "control" then
		return function(button) DressIcon(button, false, entry.size, Z.CONTROL_EDGE, false, Numbers("controls"), nil, true) end
	end
	-- contrôle que je peux dissiper : liseré à la couleur de son type, posé par le jeu (même en combat)
	if how == "ccDispel" then
		local badge = Z.db.dispelIcon and true or false -- (badge du type, comme les affaiblissements que je dissipe)
		return function(button) DressIcon(button, false, entry.size, nil, false, Numbers("ccDispel"), true, true, badge) end
	end
	if how == "lockout" then
		return function(button) DressIcon(button, false, entry.size, nil, true, Numbers("lockouts"), nil, true) end
	end
	if how == "rescueLock" then -- (muette, comme l'icône du sauvetage : invisible, elle prendrait encore la souris)
		return function(button)
			DressIcon(button, false, entry.size, nil, true, Numbers("rescueLock"), nil, true)
			Silent(button)
			mute[button] = nil -- (jamais reprise à la fin du combat)
		end
	end
	if how == "bar" then return function(button, index) DressBar(button, index, nil, entry) end end
	if how == "lockbar" then return function(button, index) DressBar(button, index, Z.LOCKOUT_BAR, entry) end end
	if how == "otherHot" then return function(button) DressIcon(button, false, entry.size, Z.OTHER_HOT_EDGE) end end
	if how == "otherBar" then return function(button, index) DressBar(button, index, Z.OTHER_HOT_BAR, entry) end end
	if how == "corner" then return DressCorner(b, entry.key) end
	if how == "dispel" then return DressDispel(b) end
	if how == "tip" then return DressTip(b) end
	if how == "unique" then
		return function(button)
			DressIcon(button, false, (select(3, Z.BuffMarkPlace(b)))) -- charges toujours écrites par le jeu
			PlaceUnique(b, button, entry.index)
		end
	end
	return DressBig(b)
end

local function NewBox(b, level, parent)
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, parent or b.over, "LyoruneAuraBox")
	if not ok or not box then return end
	Call(box, "SetMouseClickEnabled", false)
	Call(box, "SetMouseMotionEnabled", false)
	Call(box, "SetFrameLevel", b.over:GetFrameLevel() + level)
	return box
end

local function Flow(box, point, horizontal, vertical, axis)
	Call(box, "SetFlowLayoutAnchorPoint", point)
	Call(box, "SetFlowLayoutAxis", axis or AnchorUtil.FlowLayoutAxis.Horizontal)
	Call(box, "SetFlowLayoutGrowthDirection", horizontal, vertical)
end

-- Une rangée de Z.AuraRows : coin de départ, sens, et longueur d'une ligne (au-delà, le jeu passe à la ligne).
-- La longueur compte l'écart après la dernière icône : juste assez pour row.perLine icônes, que le jeu compte
-- cet écart ou non.
-- row.flow : coin de départ des icônes quand la rangée s'accroche par un bord ou par son centre (défensifs,
-- contrôle) ; une rangée accrochée au centre a juste sa largeur, pour rester centrée.
-- row.w : largeur d'un élément plus large que haut (barres fines de mes soins, rows.bars), sinon row.size.
local function PlaceRow(b, box, row, dx, dy)
	local DIR = AnchorUtil.FlowDirection
	local line = row.perLine * ((row.w or row.size) + SPACING) + (row.bigs or 0) * (row.extra or 0)
	Call(box, "ClearAllPoints")
	Call(box, "SetPoint", row.point, row.relative == "HP" and b.hp or b.over, row.point, row.x + dx, row.y + dy)
	Call(box, "SetSize", row.point == "CENTER" and row.width or line, row.height)
	-- une seule colonne sur plusieurs lignes (barres fines quand le jeu ne passe pas à la ligne) : rangée à la verticale
	local axis = (row.perLine == 1 and row.lines > 1) and AnchorUtil.FlowLayoutAxis.Vertical or nil
	Flow(box, row.flow or row.point, row.dirX < 0 and DIR.Left or DIR.Right, row.dirY < 0 and DIR.Down or DIR.Up, axis)
	if Z.boxWrap then Call(box, "SetFlowLayoutMaximumLineSize", line) end
end

local waiting = {} -- cases à construire à la fin du combat, d'un blocage ou d'un chargement (Rebuild, Settle)
local deferLogged = false -- (une ligne de journal par session : C94)

-- Places des conteneurs dans la case (les conteneurs ne sont pas protégés : refait librement). Une case qui
-- attend la fin du combat pour être refaite (une taille changée) garde les rangées de ses boutons d'avant.
local function Place(b)
	local db = Z.db
	local boxes = b.boxes
	local rows = (waiting[b] and b.boxRows) or b.rows or Z.AuraRows()

	local dx, dy = Z.Offset("hots")
	PlaceRow(b, boxes.hots, rows.hots, dx, dy)

	PlaceRow(b, boxes.bars, rows.bars, dx, dy) -- barres fines : dans la zone des icônes, côte à côte (point F)

	local x, y, size, point, relative, relPoint = Z.DrinkPlace(b)
	Call(boxes.drink, "ClearAllPoints")
	Call(boxes.drink, "SetPoint", point, relative == "HP" and b.hp or b.boxes.slots, relPoint, x, y)
	Call(boxes.drink, "SetSize", size, size)

	dx, dy = Z.Offset("debuffs")
	PlaceRow(b, boxes.debuffs, rows.debuffs, dx, dy)
	local under = boxes.lockUnder and Z.LockoutUnder(rows)
	if under and under == rows.lockout then dx, dy = 0, 0 end -- (sa place à elle, C105 : elle ne suit pas les affaiblissements déplacés)
	if under then PlaceRow(b, boxes.lockUnder, under, dx, dy) end
	PlaceRow(b, boxes.defensives, rows.defensives, Z.Offset("defensives"))
	local mine = boxes.defMine and Z.MyDefensiveRow(rows.defensives) -- (« Distinguer » : le vôtre, plus grand, même place)
	if mine then
		PlaceRow(b, boxes.defOther, rows.defensives, Z.Offset("defensives"))
		PlaceRow(b, boxes.defMine, mine, Z.Offset("defensives"))
	end
	PlaceRow(b, boxes.controls, rows.controls, Z.Offset("controls"))
	for _, key in ipairs({ "rescueLock", "rescueOther" }) do
		if boxes[key] then PlaceRow(b, boxes[key], rows.controls, Z.Offset("controls")) end
	end
	if boxes.ccDispel then PlaceRow(b, boxes.ccDispel, rows.controls, Z.Offset("controls")) end

	Call(boxes.slots, "SetAllPoints", b.over)

	-- Boutons déjà créés par le jeu : seulement s'il nous laisse y toucher (sinon, à la prochaine occasion)
	for key, button in pairs(b.slots) do
		if Open(button) then
			if Z.CORNER_SIGN[key] then PlaceCorner(b, button, key)
			elseif key == "boss" or key == "listed" then PlaceBig(b, button)
			elseif key == "bossTip" or key == "listedTip" then PlaceTip(b, button)
			elseif key:match("^unique%d+$") then PlaceUnique(b, button, tonumber(key:match("%d+"))) end
		elseif key:match("^unique%d+$") then
			late[b] = true -- verrouillé : replacé à la fin du blocage (PlaceLate)
		end
	end
	for _, button in ipairs(b.boxButtons.hots or {}) do
		if Open(button) then StyleIcon(button, true, rows.hots.size) end
	end
	for key, row in pairs({ listedRow = rows.debuffs, dispellable = rows.debuffs, others = rows.debuffs, defensives = rows.defensives,
		defOther = rows.defensives, defMine = mine, controls = rows.controls, ccDispel = rows.controls, rescueLock = rows.controls, rescueOther = rows.controls, lockouts = under or rows.hots,
		otherHots = rows.hots }) do
		for _, button in ipairs(b.boxButtons[key] or {}) do
			if Open(button) then StyleIcon(button, false, key == "dispellable" and row.big or row.size, Numbers(key)) end
		end
	end
	for _, key in ipairs({ "bars", "lockbars", "otherBars" }) do
		for _, button in ipairs(b.boxButtons[key] or {}) do
			if Open(button) then Call(button.Bar, "SetSize", rows.bars.w, rows.bars.h) end
		end
	end
end

-- Montrés ou cachés : pas de joueur, ennemi visé, style d'icônes (icônes ou barres), boisson des soigneurs
local function Visibility(b)
	if not b.boxes then return end
	local shown = b.unit ~= nil and b.boxesShown ~= false and not b.boxesRefused
	local bars = Z.db.hotStyle == "BARS"
	Call(b.boxes.slots, "SetShown", shown)
	Call(b.boxes.debuffs, "SetShown", shown)
	Call(b.boxes.lockUnder, "SetShown", shown) -- (absent d'une case assez longue : Call ne fait rien)
	Call(b.boxes.defensives, "SetShown", shown)
	Call(b.boxes.defOther, "SetShown", shown) -- (absents sans « Distinguer » : Call ne fait rien)
	Call(b.boxes.defMine, "SetShown", shown)
	Call(b.boxes.controls, "SetShown", shown)
	Call(b.boxes.ccDispel, "SetShown", shown) -- (absent sans « Contrôle à dissiper d'abord » : Call ne fait rien)
	Call(b.boxes.rescueOther, "SetShown", shown)
	Call(b.boxes.rescueLock, "SetShown", shown) -- (absent sans sort d'urgence qui peut être bloqué)
	Call(b.boxes.hots, "SetShown", shown and not bars)
	Call(b.boxes.bars, "SetShown", shown and bars)
	Call(b.boxes.drink, "SetShown", shown and b.drinkShown == true)
end

local function EachBox(b, method, ...)
	for _, box in pairs(b.boxes) do Call(box, method, ...) end
end

-- Anciens conteneurs : cachés, éteints (le jeu cesse de suivre leurs auras) et oubliés (le jeu ne sait pas retirer
-- un groupe). Jamais en combat (Rebuild attend la fin du combat avant d'appeler Drop).
-- C94 : un ancien conteneur que le jeu refuse de cacher n'est jamais oublié à l'écran (ses icônes y restaient en
-- cadres noirs vides). Il est gardé ici et caché dès la fin du blocage (Settle, plus bas).
local orphans = {}
local orphanLogged = false
local function HideOld(box)
	if pcall(box.Hide, box) and not box:IsShown() then
		orphans[box] = nil
		pcall(box.SetEnabled, box, false) -- le jeu cesse de suivre ses auras
		return
	end
	orphans[box] = true
	if not orphanLogged then
		orphanLogged = true
		Z:Log("Conteneur d'auras", "ancien conteneur que le jeu refuse de cacher, réessayé à la fin du blocage (C94)", "")
	end
end

local function Drop(b)
	if not b.boxes then return end
	for _, box in pairs(b.boxes) do HideOld(box) end
	b.boxes, b.boxButtons, b.slots, b.boxesSig, b.boxesRefused = nil, nil, nil, nil, nil
	b.rescueLockFor = nil
	b.uniqueSpots = nil -- (places des boutons partis)
end

local function Build(b, plan)
	b.boxes, b.boxButtons, b.slots = {}, {}, {}
	local boxes = b.boxes
	boxes.hots = NewBox(b, 1)
	boxes.bars = NewBox(b, 1)
	-- C101 : un cran de plus au-dessus d'elle, ses secondes (un cran au-dessus de son icône) restent couvertes aussi
	boxes.debuffs = NewBox(b, plan.lockUnder and 2 or 1)
	if plan.lockUnder then
		boxes.lockUnder = NewBox(b, 0)
		if not boxes.lockUnder then error("création refusée") end
	end
	boxes.defensives = NewBox(b, 2)
	-- « Distinguer » (1.75.0) : reçu d'un autre puis le vôtre, à la même place, par-dessus (le vôtre au-dessus des
	-- places fixes, +3, sous les contrôles, +5) ; créés seulement si le réglage le demande
	if plan.defSplit then
		boxes.defOther = NewBox(b, 3)
		boxes.defMine = NewBox(b, 4)
		if not (boxes.defOther and boxes.defMine) then error("création refusée") end
	end
	-- au-dessus des autres icônes et de l'affaiblissement important (même place, point C) : un joueur qui ne peut
	-- plus agir se voit d'abord
	boxes.controls = NewBox(b, 5)
	-- contrôle que je peux dissiper (1.72.0) : à la même place, par-dessus, et devant l'icône grise du sauvetage (+6), ses secondes comprises (toujours sous le nom et les textes, +9,
	-- Frames.lua) ; créé seulement si le réglage le demande
	if plan.ccFirst then
		boxes.ccDispel = NewBox(b, 8)
		if not boxes.ccDispel then error("création refusée") end
	end
	-- joueur bloqué pour mon sort d'urgence : par-dessus l'icône du sauvetage (+6, Auras.lua). Le voile porte l'opacité
	-- de la vie basse (Frames.lua, UpdateLow) : le conteneur lui-même n'est jamais touché en combat.
	if plan.rescueLock then
		for veil, key in pairs({ rescueVeil = "rescueLock", rescueVeilOther = plan.rescueSplit and "rescueOther" or nil }) do
			if not b[veil] then
				b[veil] = CreateFrame("Frame", nil, b.over)
				b[veil]:SetAllPoints(b.over)
				b[veil]:SetAlpha(0)
			end
			boxes[key] = NewBox(b, 6, b[veil])
			if not boxes[key] then error("création refusée") end
		end
		b.rescueLockFor = plan.rescueLock -- (l'affaiblissement qu'il montre : Z.RescueLockFits)
	end
	-- boisson d'un soigneur, avec son temps restant : au-dessus de la couronne du chef et des textes (+9, Frames.lua),
	-- comme l'image de mana basse posée à la même place (C88, C99)
	boxes.drink = NewBox(b, 10)
	boxes.slots = NewBox(b, 3) -- au-dessus des icônes, sous la perte de contrôle (+4, Loss.lua) et les auras privées
	if plan.useful then -- « Utiles » : le jeu marque chaque aura comme pour ses cadres de raid
		Call(boxes.debuffs, "SetAuraProcessingPolicy", CustomAuraContainerAuraProcessingPolicy.ProcessAura,
			{ displayOnlyDispellableDebuffs = false })
	end
	for _, key in ipairs({ "hots", "bars", "debuffs", "defensives", "controls", "drink", "slots" }) do
		if not boxes[key] then error("création refusée") end
	end

	-- 1. ancrer (les rangées de soins et d'affaiblissements prennent leur sens dans Place)
	local DIR = AnchorUtil.FlowDirection
	Flow(boxes.drink, "BOTTOMLEFT", DIR.Right, DIR.Up)
	Place(b)

	-- 2. le joueur suivi, avant les groupes
	for _, box in pairs(boxes) do
		local ok, err = pcall(box.SetUnit, box, b.unit)
		if not ok then error("SetUnit : " .. tostring(err)) end
	end

	-- 3. groupes et places fixes, filtres donnés à la création
	for _, entry in ipairs(plan.groups) do
		local list, made, dress = {}, 0, Dresser(b, entry)
		b.boxButtons[entry.key] = list
		local width, height = entry.size, entry.size
		if entry.template == "LyoruneAuraBar" then width, height = entry.w, entry.h end
		local box = boxes[entry.box]
		local ok, err = pcall(box.AddAuraGroup, box, entry.key, entry.filter, {
			maxFrameCount = entry.max,
			sortMethod = AuraContainerSortMethod.Default,
			templateNames = { entry.template },
			candidateFilters = entry.candidates,
			layout = { elementWidth = width, elementHeight = height, elementSpacing = SPACING, lineSpacing = SPACING,
				groupSpacing = SPACING, layoutIndex = entry.index },
			initializeFrame = function(button)
				made = made + 1
				Call(button, "SetSize", width, height)
				dress(button, made)
				list[#list + 1] = button
			end,
		})
		if not ok then error("AddAuraGroup " .. entry.key .. " : " .. tostring(err)) end
	end
	local tips, tipRefused = false, nil -- infobulle de la grande icône : réponse du jeu à cette construction
	for _, entry in ipairs(plan.slots) do
		tips = tips or entry.dress == "tip"
		local dress = Dresser(b, entry)
		local box = boxes.slots
		local ok, button = pcall(box.AddAuraSlot, box, entry.key, entry.filter, {
			templateNames = { entry.template },
			candidateFilters = entry.candidates,
			initializeFrame = function(button) dress(button) end,
		})
		-- infobulle de la grande icône refusée (deux places sur la même aura) : la case se fait sans elle
		if not ok and entry.dress == "tip" then
			tipRefused = true
		elseif not ok then
			error("AddAuraSlot " .. entry.key .. " : " .. tostring(button))
		else
			b.slots[entry.key] = button
		end
	end
	if tips then Z.auraTipRefused = tipRefused end
	-- 4. en dernier : le jeu se met à suivre les auras
	EachBox(b, "SetEnabled", true)
	Visibility(b)
	EachBox(b, "UpdateAllAuras")
end

----------------------------------------------------------------------------------------------------
-- Points d'entrée (Frames.lua, Auras.lua)
----------------------------------------------------------------------------------------------------


-- Un premier conteneur, hors combat, dit si le jeu sait passer à la ligne (Z.CanWrapAuras). Sans réponse, la
-- taille des rangées compte sur le passage à la ligne : la case est refaite dès que la réponse change la taille.
local function Probe(b)
	if Z.boxWrap ~= nil or InCombatLockdown() then return end
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, b.over, "LyoruneAuraBox")
	if not ok or not box then return end
	Z.boxWrap = type(box.SetFlowLayoutMaximumLineSize) == "function"
	Call(box, "Hide")
	b.rows = b.isPet and Z.AuraRows(Z.PetSize()) or Z.AuraRows() -- un familier : à la taille de sa case (comme Style)
end

-- Construit ou reconstruit les conteneurs si le plan a changé ; en combat, attend la fin du combat.
-- Rend vrai si les conteneurs viennent d'être faits (Build les a déjà placés et montrés)
local function Rebuild(b)
	if b.boxesFailed or not Z.HasAuraBoxes() or not b.over then return end
	if not b.unit then -- case sans joueur : ses conteneurs sont revus quand un joueur y revient (BindAuraBoxes)
		if b.boxes then waiting[b] = true end
		return
	end
	Probe(b)
	local plan = Plan(b)
	local signature = Signature(plan)
	if b.boxes and b.boxesSig == signature then waiting[b] = nil return end
	-- C94 : jamais en combat. Une case qui a déjà ses conteneurs n'est pas refaite non plus pendant un écran de
	-- chargement : les anciens restaient à l'écran, vides. Une case sans conteneurs les reçoit quand même (sinon, aucune
	-- icône). Auras secrètes (champ de bataille, boss) : refaite, un ancien conteneur refusé attend dans orphans.
	if InCombatLockdown() or (b.boxes and Z.loadingScreen) then
		if b.boxes and not InCombatLockdown() and not deferLogged then
			deferLogged = true
			Z:Log("Conteneur d'auras", "reconstruction reportée pendant un chargement (C94)", "")
		end
		waiting[b] = true
		return
	end
	waiting[b] = nil
	Drop(b)
	local ok, err = pcall(Build, b, plan)
	if not ok then
		-- l'ancien affichage reste en place pour cette case
		Drop(b)
		b.boxesFailed = true
		Z:Log("Conteneur d'auras", tostring(err), "")
		Z:Print("Conteneur d'auras : " .. tostring(err))
		return
	end
	b.boxesSig, b.boxRows = signature, plan.rows
	Z.HideAuras(b)
	Z.ShowDispel(b, false)
	return true
end

-- Après un écran de chargement, le jeu redessine ses conteneurs au prochain changement d'aura seulement :
-- UpdateAllAuras, venu d'un addon, ne fait que les marquer. Les cacher puis les remontrer dans la même image (rien
-- ne se dessine entre les deux) les fait tout relire. Hors combat ; sinon à sa fin.
-- Auras secrètes : le jeu pourrait accepter Hide et refuser Show ; attendu à la fin du blocage (Settle).
local bouncePending, bounceLogged = false, false
local bounceFailed = {} -- cases dont un conteneur caché n'a pas été remontré : remises dans l'état voulu au réessai
local function Bounce()
	if InCombatLockdown() or Z.AurasHidden() then bouncePending = true return end
	bouncePending = false
	for b in pairs(bounceFailed) do
		bounceFailed[b] = nil
		Visibility(b)
	end
	for _, b in ipairs(Z.buttons or {}) do
		if b.boxes and b.unit and b:IsVisible() then
			local failed = false
			for _, box in pairs(b.boxes) do
				if box:IsShown() then
					pcall(box.Hide, box)
					if not (pcall(box.Show, box) and box:IsShown()) then failed = true end
				end
			end
			if failed then -- (la case reprend l'état voulu, sinon à la fin du blocage)
				Visibility(b)
				bounceFailed[b], bouncePending = true, true
				if not bounceLogged then
					bounceLogged = true
					Z:Log("Conteneur d'auras", "conteneur pas remontré après un chargement, réessayé (C94)", "")
				end
			end
		end
	end
end

-- Fin du combat, d'un blocage ou d'un chargement : les anciens conteneurs restés à l'écran sont cachés, les cases
-- en attente refaites (Rebuild les remet en attente si le blocage dure)
local function Settle()
	if InCombatLockdown() then return end -- (PLAYER_REGEN_ENABLED rappellera)
	for box in pairs(orphans) do HideOld(box) end
	if next(waiting) then
		local list = waiting
		waiting = {}
		for b in pairs(list) do
			if b.unit then Z:Try("conteneurs d'auras", Rebuild, b) else waiting[b] = true end -- (refaite à son joueur)
		end
	end
	if bouncePending then Bounce() end
end
Z:On("PLAYER_REGEN_ENABLED", Settle)
Z:On("ADDON_RESTRICTION_STATE_CHANGED", Settle)

-- Écran de chargement (téléport, instance, champ de bataille) : rien n'est refait pendant ; 1 s après sa fin, ce
-- qui attendait est fait et les conteneurs sont relus (une seconde : les cases arrivent parfois un peu après)
-- Chaque chargement a son numéro : un minuteur d'un chargement fini n'agit pas pendant le suivant.
local loadingId = 0
local function AfterLoading(id, fallback)
	if id ~= loadingId then return end -- (un autre chargement a commencé depuis)
	if fallback and not Z.loadingScreen then return end -- (secours : le chargement a déjà fini normalement)
	Z.loadingScreen = nil
	bouncePending = true -- (Settle relit les conteneurs en dernier, une seule fois)
	Settle()
end
local function AfterLoadingIn(seconds, fallback)
	local id = loadingId
	C_Timer.After(seconds, function() Z:Try("conteneurs d'auras", AfterLoading, id, fallback) end)
end
Z:On("LOADING_SCREEN_ENABLED", function()
	loadingId = loadingId + 1
	Z.loadingScreen = true
end)
Z:On("LOADING_SCREEN_DISABLED", function() AfterLoadingIn(1) end)
-- (secours : jamais bloqué si la fin du chargement ne vient pas)
Z:On("PLAYER_ENTERING_WORLD", function() if Z.loadingScreen then AfterLoadingIn(5, true) end end)

-- Le joueur de la case change : les conteneurs le suivent (SetUnit est permis en combat)
function Z.BindAuraBoxes(b)
	if not b.boxes then return Rebuild(b) end
	-- une reconstruction attendait que la case ait un joueur (Settle) : faite maintenant, si rien ne l'empêche
	if b.unit and waiting[b] and not InCombatLockdown() and not Z.loadingScreen and (Rebuild(b) or not b.boxes) then return end
	if b.unit then
		-- refusé : ne jamais montrer les auras de l'ancien joueur (b.boxesRefused, que la mise à jour suivante des
		-- auras ne rallume pas), conteneurs refaits à la fin du combat, tout de suite hors combat. Revu à chaque
		-- joueur : accepté par tous les conteneurs, la case se montre de nouveau.
		local refused = false
		for _, box in pairs(b.boxes) do
			if not pcall(box.SetUnit, box, b.unit) then refused = true break end
		end
		b.boxesRefused = refused or nil
		if refused then
			b.boxesSig, waiting[b] = nil, true
			-- (pendant un chargement, Rebuild attend : la case se cache en attendant, plus bas)
			if not InCombatLockdown() and (Rebuild(b) or not b.boxes) then return end -- (échec : plus de conteneurs)
		end
	end
	Visibility(b)
	if b.unit then EachBox(b, "UpdateAllAuras") end
end

-- Réglages changés (Frames.lua, Style) : reconstruction si les filtres ont changé, sinon les places
function Z.StyleAuraBoxes(b)
	if Rebuild(b) or not b.boxes then return end
	local ok, err = pcall(Place, b)
	if not ok then Z:Log("Conteneur d'auras", tostring(err), "") end
	Visibility(b)
end

-- Toutes les cases : nouveau numéro de sort appris, sorts de la classe changés
function Z.RefreshAuraBoxes()
	Z.BeginAuraPass()
	for _, b in ipairs(Z.buttons or {}) do Z.StyleAuraBoxes(b) end
	Z.EndAuraPass()
end

-- Le rôle du joueur a changé (Frames.lua) : la boisson ne se montre que sur un soigneur
function Z.ShowDrinkBox(b)
	Visibility(b)
end

-- Case cible ou focalisation sur un ennemi : rien à lui montrer.
-- Ces cases gardent le même nom d'unité (« target ») quand le joueur visé change : on redemande les auras.
function Z.ShowAuraBoxes(b, shown)
	if not b.boxes then return end
	if b.extra and shown then EachBox(b, "UpdateAllAuras") end
	if b.boxesShown == shown then return end
	b.boxesShown = shown
	Visibility(b)
end
