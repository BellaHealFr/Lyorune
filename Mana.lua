-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Mana.lua : ma mana, vue sans la lire.
--   1. Liseré de mana basse (réglage « manaEdge ») : un liseré bleu doux au bord de l'écran, de plus en plus net
--      à mesure que ma mana descend sous le seuil choisi.
--   2. Règle des 5 secondes (réglage « fiveSecondRule ») : après un sort qui coûte de la mana, le jeu coupe ma
--      régénération pendant 5 secondes. Un trait fin sur ma propre case se vide pendant ce temps : quand il a
--      disparu, ma mana remonte de nouveau.
--   3. Coût du sort (réglage « manaCost ») : pendant mon incantation, la mana que le sort va prendre, au bout de
--      ma barre de mana, en chiffres, ou les deux ; après un sort instantané ou canalisé, celle qu'il vient de prendre.
-- Sur WoW Forever, ma mana est secrète, même hors combat : aucune comparaison possible. Le jeu calcule lui-même
-- l'opacité du liseré à partir d'une courbe (UnitPowerPercent), Lyorune la passe telle quelle à SetAlpha.
-- Le liseré est un cadre de Lyorune posé sur l'écran, jamais cliquable, sous toutes les fenêtres du jeu.
-- Rien ne tourne en boucle : le jeu signale chaque changement de ma mana.

local _, Z = ...
local issecret = Z.IsSecret

local MANA = 0               -- type de ressource « mana »
local EDGE_SIZE = 42         -- épaisseur du liseré, en points de l'écran
local EDGE_ALPHA = 0.5       -- opacité du liseré au plus fort (mana vide)
local EDGE_COLOR = { 0.35, 0.62, 1 } -- bleu doux
-- (aussi pour la bande « Signaux de ma mana » des options : le liseré dessiné avec les mêmes valeurs)
Z.MANA_EDGE = { SIZE = EDGE_SIZE, ALPHA = EDGE_ALPHA, COLOR = EDGE_COLOR }

local edge, edgeCurve, edgeEvents
local curveFor -- seuil de la courbe en place : refaite seulement quand il change

-- Ai-je de la mana ? Une classe absente de Z.classPower (Data.lua) en a ; pour les autres, le jeu tranche (le
-- chasseur en a peut-être sur Forever, comme Z.UsesMana). Réponse secrète (en combat) : la dernière réponse lisible,
-- sinon non. Un druide en forme d'ours ou de félin garde sa mana : le liseré la suit. Aussi pour la visite guidée.
local knownMana -- dernière réponse lisible du jeu
local function HasMana()
	if Z.class == nil then return false end
	if not (Z.classPower and Z.classPower[Z.class]) then return true end
	local kind = UnitPowerType("player")
	if issecret(kind) then return knownMana or false end
	knownMana = kind == MANA
	return knownMana
end
Z.HasMyMana = HasMana

local function Threshold()
	return tonumber(Z.db and Z.db.manaEdge) or 0
end

-- Quatre bandes en dégradé, du bord de l'écran (opaque) vers l'intérieur (transparent). Couleur unie de
-- Lyorune : aucune image du jeu.
local function BuildEdge()
	edge = CreateFrame("Frame", "LyoruneManaEdge", UIParent)
	edge:SetAllPoints(UIParent)
	edge:SetFrameStrata("BACKGROUND")
	edge:EnableMouse(false)
	local r, g, b = EDGE_COLOR[1], EDGE_COLOR[2], EDGE_COLOR[3]
	local full, none = CreateColor(r, g, b, EDGE_ALPHA), CreateColor(r, g, b, 0)
	local function Band(point1, point2, orientation, from, to, w, h)
		local t = edge:CreateTexture(nil, "BACKGROUND")
		t:SetColorTexture(1, 1, 1, 1)
		t:SetPoint(point1)
		t:SetPoint(point2)
		if w then t:SetWidth(w) else t:SetHeight(h) end
		t:SetGradient(orientation, from, to)
		return t
	end
	-- « VERTICAL » : la première couleur en bas ; « HORIZONTAL » : la première à gauche
	edge.top = Band("TOPLEFT", "TOPRIGHT", "VERTICAL", none, full, nil, EDGE_SIZE)
	edge.bottom = Band("BOTTOMLEFT", "BOTTOMRIGHT", "VERTICAL", full, none, nil, EDGE_SIZE)
	edge.left = Band("TOPLEFT", "BOTTOMLEFT", "HORIZONTAL", full, none, EDGE_SIZE)
	edge.right = Band("TOPRIGHT", "BOTTOMRIGHT", "HORIZONTAL", none, full, EDGE_SIZE)
	edge:SetAlpha(0)
	edge:Hide()
end

-- Opacité : 1 à mana vide, 0 au seuil et au-dessus (courbe linéaire, calculée par le jeu)
local function BuildCurve()
	if not (C_CurveUtil and C_CurveUtil.CreateColorCurve) then return nil end
	local curve = C_CurveUtil.CreateColorCurve()
	curve:SetType(Enum.LuaCurveType.Linear)
	curve:AddPoint(0, CreateColor(1, 1, 1, 1))
	curve:AddPoint(Threshold() / 100, CreateColor(1, 1, 1, 0))
	curve:AddPoint(1, CreateColor(1, 1, 1, 0))
	return curve
end

local function UpdateEdge()
	if not edge or not edge:IsShown() or not edgeCurve then return end
	local dead = UnitIsDeadOrGhost("player")
	if not issecret(dead) and dead then
		edge:SetAlpha(0)
		return
	end
	local ok, color = pcall(UnitPowerPercent, "player", MANA, false, edgeCurve)
	edge:SetAlpha(ok and color and color.a or 0)
end

local EDGE_EVENTS = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }

-- Réglage changé : le liseré n'existe et n'écoute ma mana que s'il est voulu
function Z:RefreshManaEdge()
	local threshold = Threshold()
	local wanted = threshold > 0 and HasMana() and UnitPowerPercent ~= nil
	if not wanted then
		if edgeEvents then edgeEvents:UnregisterAllEvents() end
		if edge then edge:Hide() end
		return
	end
	if not edge then BuildEdge() end
	if curveFor ~= threshold then edgeCurve, curveFor = BuildCurve(), threshold end
	if not edgeEvents then
		edgeEvents = CreateFrame("Frame")
		edgeEvents:SetScript("OnEvent", function(_, event, _, kind)
			-- une autre ressource que la mana (énergie, rage d'un druide en forme) : ma mana n'a pas bougé
			if event == "UNIT_POWER_UPDATE" and kind ~= nil and not issecret(kind) and kind ~= "MANA" then return end
			Z:Try("liseré de mana", UpdateEdge)
		end)
	end
	for _, event in ipairs(EDGE_EVENTS) do pcall(edgeEvents.RegisterUnitEvent, edgeEvents, event, "player") end
	for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_ENTERING_WORLD" }) do
		edgeEvents:RegisterEvent(event)
	end
	edge:Show()
	UpdateEdge()
end

-- Pour les tests et /lyorune diag
function Z:ManaEdge()
	return edge
end

----------------------------------------------------------------------------------------------------
-- 2. Règle des 5 secondes. Le numéro de mes sorts reste lisible en combat (vu en jeu le 21 novembre 2026) ;
-- s'il ne l'était pas, le sort est compté comme payé en mana : le trait part, il ne manque jamais.
-- Le trait se vide par une animation du jeu (échelle de 1 à 0 depuis la gauche) : aucune boucle de Lyorune.
----------------------------------------------------------------------------------------------------
local RULE_SECONDS = 5
local RULE_COLOR = { 0.78, 0.9, 1, 0.95 }
local RULE_HEIGHT = 2
local ruleEvents

-- Ce sort a-t-il coûté de la mana ? (baguette, objet, sort sans coût : non)
-- Seul un numéro ou un coût caché par le jeu compte comme payé (le trait ne manque jamais un soin en combat).
-- Un coût que le jeu ne donne pas (pêche, métiers, objets) compte comme gratuit : aucun trait (1.29.1).
local function PaidMana(spellID)
	if issecret(spellID) then return true end
	if not spellID then return false end
	local ok, costs = pcall(C_Spell.GetSpellPowerCost, spellID)
	if ok and issecret(costs) then return true end
	if not ok or type(costs) ~= "table" then return false end
	for _, cost in ipairs(costs) do
		if issecret(cost.type) or issecret(cost.cost) then return true end
		if cost.type == MANA and (cost.cost or 0) > 0 then return true end
	end
	return false
end

-- Le trait d'une case : juste au-dessus de la barre de mana si elle est montrée, sinon au bas de la vie
local function RuleLine(b)
	local line = b.fiveLine
	if not line then
		line = b.over:CreateTexture(nil, "OVERLAY", nil, 6)
		line:SetColorTexture(RULE_COLOR[1], RULE_COLOR[2], RULE_COLOR[3], RULE_COLOR[4])
		line:Hide()
		local group = line:CreateAnimationGroup()
		local drain = group:CreateAnimation("Scale")
		if drain.SetScaleFrom then
			drain:SetScaleFrom(1, 1)
			drain:SetScaleTo(0.001, 1)
		end
		if drain.SetOrigin then drain:SetOrigin("LEFT", 0, 0) end
		drain:SetDuration(RULE_SECONDS)
		group:SetScript("OnFinished", function() line:Hide() end)
		line.drain = group
		line:SetHeight(RULE_HEIGHT)
		b.fiveLine = line
	end
	-- reposé seulement quand la barre de mana apparaît ou disparaît (les barres d'une case ne changent jamais)
	local onPower = b.powerShown and true or false
	if line.onPower == onPower then return line end
	line.onPower = onPower
	line:ClearAllPoints()
	if onPower then
		-- Juste au-dessus de la barre de mana, collé à elle, sans la recouvrir (demande de l'auteur, 1.29.1)
		line:SetPoint("BOTTOMLEFT", b.power, "TOPLEFT", 0, 0)
		line:SetPoint("BOTTOMRIGHT", b.power, "TOPRIGHT", 0, 0)
	else
		line:SetPoint("BOTTOMLEFT", b.hp, "BOTTOMLEFT", 0, 0)
		line:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", 0, 0)
	end
	return line
end

-- (aussi pour la bande « Signaux de ma mana » des options : le trait posé à sa vraie place sur une fausse case)
Z.FiveSecondLine = RuleLine
Z.FIVE_SECONDS = RULE_SECONDS

local function Drain(b)
	local line = RuleLine(b)
	line.drain:Stop()
	line:Show()
	line.drain:Play()
end

-- Mes cases (le cadre principal, et un cadre épinglé s'il me montre aussi), et ma case du faux groupe en mode test
local function StartRule()
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and b.over and b:IsVisible() then
			if Z.IsMe(b.unit) then Drain(b) end
		end
	end
	local fake = Z.PreviewMyCell and Z.PreviewMyCell()
	if fake and fake.over and fake:IsVisible() then Drain(fake) end
end

local function Halt(b)
	if b and b.fiveLine then
		b.fiveLine.drain:Stop()
		b.fiveLine:Hide()
	end
end

local function StopRule()
	for _, b in ipairs(Z.buttons or {}) do Halt(b) end
	Halt(Z.PreviewMyCell and Z.PreviewMyCell())
end

local function OnCast(_, _, _, _, spellID)
	if PaidMana(spellID) then StartRule() end
end

-- Réglage changé : mes sorts ne sont écoutés que si le trait est voulu (et si ma classe a de la mana)
function Z:RefreshFiveSecondRule()
	local wanted = Z.db and Z.db.fiveSecondRule and HasMana()
	if not wanted then
		if ruleEvents then ruleEvents:UnregisterAllEvents() end
		StopRule()
		return
	end
	if not ruleEvents then
		ruleEvents = CreateFrame("Frame")
		ruleEvents:SetScript("OnEvent", function(...) Z:Try("règle des 5 secondes", OnCast, ...) end)
	end
	pcall(ruleEvents.RegisterUnitEvent, ruleEvents, "UNIT_SPELLCAST_SUCCEEDED", "player")
end

----------------------------------------------------------------------------------------------------
-- 3. Coût du sort en cours, au bout de ma barre de mana. Le jeu dit en clair le coût de mes sorts et ma mana
-- maximum ; seule ma mana du moment est secrète. Une seconde barre, remplie à l'envers, est accrochée au bout de la
-- première : le jeu place ce bord lui-même, rien n'est calculé ni comparé. Un sort instantané ou canalisé (Récupération,
-- Tranquillité) paie dès le début : la part partie se voit un instant, juste après le bout de la mana (C106). Rien quand
-- le jeu cache le coût. En chiffres : le coût seul, jamais la mana qui restera.
----------------------------------------------------------------------------------------------------
local COST_LIGHT = { 1, 1, 1, 0.55 }        -- voile clair sur une barre de couleur
local COST_DARK = { 0.08, 0.16, 0.42, 0.6 } -- voile sombre sur une barre presque blanche (teinte « WHITE »)
local SPENT_SECONDS = 1                     -- temps pendant lequel le coût d'un sort instantané reste montré
local CHANNEL_LINK = 1.5                    -- une canalisation est rattachée à un sort annoncé il y a moins de ce temps
local COST_MARGIN = 2                       -- place libre de chaque côté du chiffre, en pixels
local PERCENT_HALF = 12                     -- demi-largeur du pourcentage de mana, écrit au milieu (« 100% », secret)
local costEvents
local castCost         -- coût en mana montré en ce moment (rien : aucun)
local castSpent        -- vrai : ce coût est celui d'un sort instantané ou canalisé, déjà payé
local castID           -- numéro de ma dernière incantation, gardé après elle (sa réussite peut suivre sa fin)
local sentCost, sentGUID, sentID, sentAt -- mon dernier sort annoncé : son coût à cet instant, son numéro d'incantation, le sort, l'heure
local heardAt          -- heure de la dernière annonce, même d'un sort gratuit
local spentCount = 0   -- compte les coûts déjà payés : seul le dernier s'efface à son heure
local costCells = {}   -- cases où le coût est montré (une fausse case comprise, même mode test fermé entre-temps)

-- Coût en mana d'un sort, ou rien. Plusieurs coûts (une forme, un effet) : le jeu marque celui qui s'applique
-- (hasRequiredAura) ; à défaut, le coût qui ne demande aucun effet (requiredAuraID à 0, jamais marqué).
local function ManaCost(spellID)
	if issecret(spellID) or not spellID then return nil end
	local ok, costs = pcall(C_Spell.GetSpellPowerCost, spellID)
	if not ok or issecret(costs) or type(costs) ~= "table" then return nil end
	local found
	for _, info in ipairs(costs) do
		if issecret(info.type) or issecret(info.cost) or issecret(info.hasRequiredAura) or issecret(info.requiredAuraID) then
			return nil
		end
		if info.type == MANA then
			if info.hasRequiredAura then
				found = info.cost
				break
			elseif #costs == 1 or info.requiredAuraID == 0 then
				found = found or info.cost
			end
		end
	end
	return (found or 0) > 0 and found or nil
end

-- Le coût se verra-t-il sur ma case ? Réglage allumé, de la mana, et une barre de mana pour mon rôle (« Soigneurs » :
-- aucune sur un tank ou un joueur de dégâts). Pour l'image des options et la visite guidée.
function Z.ManaCostSeen()
	return Z.db.manaCost ~= "OFF" and HasMana() and Z.PowerWanted(Z.UnitRole("player"), MANA) or false
end

-- Le coût s'écrit-il en chiffres ? La barre de mana est alors assez haute pour eux (Z.PowerHeight, Frames.lua)
function Z.CostInDigits()
	local mode = Z.db.manaCost
	return (mode == "NUMBER" or mode == "BOTH") and HasMana()
end

-- Le chiffre, à droite dans la barre de mana, de la même écriture que le pourcentage, à gauche du carré de coin s'il y en
-- a un (en bas à droite). Rend faux, chiffre caché, si la barre est trop étroite pour lui, ou pour lui et le pourcentage.
local function PaintCostText(b, cost)
	local text = b.manaCostText
	if not cost then
		if text then text:Hide() end
		return false
	end
	if not text then
		text = b.powerText:GetParent():CreateFontString(nil, "OVERLAY") -- (au-dessus du voile et de la part perdue)
		b.manaCostText = text
	end
	local right = math.max(COST_MARGIN, Z.CornerShift(b, "BOTTOMRIGHT"))
	text:ClearAllPoints()
	text:SetPoint("RIGHT", b.power, "RIGHT", -right, 0)
	text:SetFont(b.digitFont or STANDARD_TEXT_FONT, Z.PERCENT_HEIGHT, "OUTLINE")
	text:SetFormattedText("-%.0f", cost)
	local bar = b.barWidth or 0
	local room = Z.db.manaPercent and bar / 2 - PERCENT_HALF - right or bar - COST_MARGIN - right
	local width = text:GetUnboundedStringWidth()
	local fits = not issecret(width) and width <= room -- (largeur cachée par le jeu : la barre)
	text:SetShown(fits)
	return fits
end

-- Dessine un coût sur une case (nil : l'efface), rien de plus. Aussi pour la bande « Signaux de ma mana » des options.
-- spent : ce coût est déjà parti, il se dessine après le bout de la mana et non sur elle.
function Z.PaintManaCost(b, cost, max, spent)
	local bar = b.manaCost
	local written = PaintCostText(b, Z.CostInDigits() and cost or nil)
	-- (en chiffres seulement, mais pas la place de les écrire : la barre les remplace)
	if not cost or (written and Z.db.manaCost == "NUMBER") then
		if bar then bar:Hide() end
		return
	end
	if not bar then
		-- rogné aux bords fixes de la barre (mana brûlée pendant l'incantation) : un cadre à part, la barre de mana ne
		-- rogne pas (la part perdue la dépasse d'un pixel) ; sous le pourcentage écrit
		local clip = CreateFrame("Frame", nil, b.power)
		clip:SetAllPoints(b.power)
		clip:SetClipsChildren(true)
		bar = CreateFrame("StatusBar", nil, clip)
		bar:SetFrameLevel(clip:GetFrameLevel())
		bar:SetStatusBarTexture(Z.UI.WHITE)
		b.manaCost = bar
	end
	-- (raccroché à chaque fois : le jeu peut changer la texture de la barre avec le thème)
	local fill = b.power:GetStatusBarTexture()
	bar:ClearAllPoints()
	local side = spent and "LEFT" or "RIGHT"
	bar:SetPoint("TOP" .. side, fill, "TOPRIGHT")
	bar:SetPoint("BOTTOM" .. side, fill, "BOTTOMRIGHT")
	bar:SetReverseFill(not spent)
	bar:SetWidth(b.barWidth or 1)
	local r, g, bl = Z.PowerColor(MANA)
	-- (la part déjà partie est sur le fond sombre de la case : toujours claire)
	bar:SetStatusBarColor(unpack(not spent and (r + g + bl) / 3 > 0.8 and COST_DARK or COST_LIGHT))
	bar:SetMinMaxValues(0, max)
	bar:SetValue(cost)
	bar:Show()
end

-- Le coût de mon vrai sort sur une case (shown faux : l'efface). La case est retenue pour la fin du sort ;
-- l'image des options, dessinée sans passer ici, n'est jamais effacée par un vrai sort.
local function MarkCost(b, shown)
	shown = shown and castCost and b.powerShown and (b.powerType or MANA) == MANA
	costCells[b] = shown and true or nil
	Z.PaintManaCost(b, shown and castCost or nil, shown and UnitPowerMax("player", MANA), castSpent)
end

-- Le coût en cours sur une vraie case, seulement si c'est la mienne et qu'elle montre ma mana (appelé aussi par
-- UpdateRole, Frames.lua)
function Z.ShowManaCost(b)
	if not castCost and not costCells[b] then return end
	MarkCost(b, castCost and b.unit and Z.IsMe(b.unit))
end

-- Le coût en cours sur toutes mes cases, effacé des autres (aucun : effacé partout)
local function DrawCost()
	for b in pairs(costCells) do MarkCost(b, false) end
	if not castCost then return end
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and b:IsVisible() then Z.ShowManaCost(b) end
	end
	local fake = Z.PreviewMyCell and Z.PreviewMyCell() -- ma case du faux groupe montre ma vraie mana
	if fake and fake:IsVisible() then MarkCost(fake, true) end
end

local function ClearCost()
	castCost, castSpent = nil, nil
	DrawCost()
end

local function StartCost(guid, spellID)
	castCost, castSpent, castID = ManaCost(spellID), nil, guid
	DrawCost()
end

-- Deux numéros lisibles et égaux ?
local function Same(a, b)
	return not (issecret(a) or issecret(b)) and a ~= nil and a == b
end

-- Un coût déjà payé, montré un instant. L'annonce est oubliée : un même sort ne se montre jamais deux fois.
local function SpendCost(cost)
	sentCost, sentGUID, sentID = nil, nil, nil
	if not cost then return end
	castCost, castSpent = cost, true
	spentCount = spentCount + 1
	local count = spentCount
	DrawCost()
	C_Timer.After(SPENT_SECONDS, function()
		if castSpent and count == spentCount then ClearCost() end -- (une incantation commencée depuis garde le sien)
	end)
end

-- Le coût d'une canalisation qui commence. Sur WoW Forever, elle peut porter un autre numéro d'incantation et un autre
-- numéro de sort que son annonce (Pénitence) : rattachée par le temps. Déjà montrée à sa réussite, ou gratuite : rien.
local function ChannelCost(spellID)
	local now = GetTime()
	if sentCost and now - sentAt < CHANNEL_LINK then return sentCost end
	if not heardAt or now - heardAt >= CHANNEL_LINK then return ManaCost(spellID) end -- (aucune annonce : le coût du moment)
end

-- Une fin annoncée par le jeu est-elle celle de mon incantation ? Un sort instantané ou un clic refusé pendant
-- elle a un autre numéro : elle continue, avec son coût.
local function CostEnded(guid)
	if Same(guid, castID) then return true end
	local name = UnitCastingInfo and UnitCastingInfo("player")
	return not issecret(name) and name == nil
end

local function OnCostEvent(_, event, _, ...)
	if event == "UNIT_SPELLCAST_SENT" then
		local _, guid, spellID = ... -- (le nom de la cible d'abord)
		local cost = ManaCost(spellID)
		-- (un bijou ou un sort gratuit lancé par le même clic ne fait pas oublier le soin ; le même sort, devenu gratuit, si)
		heardAt = GetTime()
		if cost or Same(spellID, sentID) then sentCost, sentGUID, sentID, sentAt = cost, guid, spellID, heardAt end
		return
	end
	local guid, spellID = ...
	if event == "UNIT_SPELLCAST_START" then return StartCost(guid, spellID) end
	if event == "UNIT_SPELLCAST_CHANNEL_START" then return SpendCost(ChannelCost(spellID)) end
	if castCost and not castSpent then
		if not CostEnded(guid) then return end
		ClearCost()
	end
	-- Un sort sans incantation vient de réussir : seulement s'il est celui que j'ai annoncé, pas un effet déclenché. Son coût
	-- est celui de l'annonce : l'effet qui rend un sort gratuit a pu être consommé quand il réussit.
	if event == "UNIT_SPELLCAST_SUCCEEDED" and not Same(guid, castID) and (Same(guid, sentGUID) or Same(spellID, sentID)) then
		SpendCost(sentCost)
	end
end

local COST_EVENTS = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED",
	"UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_START" }

-- Réglage changé : mes sorts ne sont écoutés que si le coût est voulu (et si ma classe a de la mana)
function Z:RefreshManaCost()
	if not (Z.db and Z.db.manaCost ~= "OFF" and HasMana()) then
		if costEvents then costEvents:UnregisterAllEvents() end
		ClearCost()
		return
	end
	if not costEvents then
		costEvents = CreateFrame("Frame")
		costEvents:SetScript("OnEvent", function(...) Z:Try("coût du sort", OnCostEvent, ...) end)
	end
	for _, event in ipairs(COST_EVENTS) do pcall(costEvents.RegisterUnitEvent, costEvents, event, "player") end
	if castCost then DrawCost() end -- taille, forme ou mode test changés pendant l'incantation
end

-- Chasseur connecté en plein combat : le jeu ne dit qu'après s'il a de la mana, les cases le suivent alors
Z:On("PLAYER_REGEN_ENABLED", function()
	if Z.classPower[Z.class] and knownMana == nil and HasMana() then Z:Refresh() end
end)

Z:On("PLAYER_LOGIN", function()
	Z:RefreshManaEdge()
	Z:RefreshFiveSecondRule()
	Z:RefreshManaCost()
end)
