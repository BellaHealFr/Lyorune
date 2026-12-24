-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Targeted.lua : sort incanté sur moi (chapitre Joueurs, onglet Ciblage, 1.72.0).
--   castOnMe : ma case prend le repère du jeu pendant qu'un ennemi (ma cible, ma focalisation ou une barre de nom)
--     incante un sort sur moi. Le jeu le dit par PlayerIsSpellTarget (réponse secrète), et pose lui-même l'image
--     « ui-hud-nameplates-targetedbyenemy » autour de sa barre d'incantation, 4 pixels plus grande de chaque côté
--     (code du jeu, branche forever : CastingBarFrame.lua, UpdateHighlightWhenCastTarget ; Blizzard_NamePlateCastingBar.lua).
--     Ici autour de ma case, découpée en neuf (angles arrondis gardés, trait de même épaisseur).
--   castTarget : sur les cases Cible et Focalisation, « sur : nom » du joueur visé, à la couleur de sa classe, comme la
--     barre d'incantation du jeu (UnitShouldDisplaySpellTargetName, UnitSpellTargetName, UnitSpellTargetClass).
--   castCC : sort que le jeu juge important (C_Spell.IsSpellImportant, le jeu décide) : une teinte sur la case de
--     l'incantateur, et sur la mienne si le sort me vise. Deux réponses secrètes ne se combinent pas : la teinte est
--     posée dans le repère, chacun règle sa propre opacité (le sort me vise, puis le sort est important).
--   interruptMe : qui a coupé mon sort (interruptedBy, lisible pour mes sorts seulement), un instant au-dessus des cases ;
--     nommé comme le fait la barre d'incantation du jeu (UnitNameFromGUID, CastingBarFrame.lua).
-- Comme le jeu, la réponse est lue au début de l'incantation ; elle est relue à chaque événement d'incantation de
-- l'unité, et quand ma cible ou ma focalisation change. Écoute par unité : ma cible et ma focalisation (un cadre),
-- et un petit cadre par barre de nom affichée. Aucune minuterie, sauf l'effacement du message « coupé ».
-- Le jeu cache ses réponses : pas de son possible, rien n'est comparé ni compté.

local _, Z = ...
local L = Z.L
local UI = Z.UI
local issecret = Z.IsSecret

local ATLAS = "ui-hud-nameplates-targetedbyenemy"
local OUTSET, SLICE = 4, 9 -- débord autour de la case (celui du jeu) ; marges de la découpe en neuf (la moitié de l'image)
-- Teintes du sort important (Z.choices.castCCColor), celles de la maquette ; les options en font leurs vignettes
Z.CAST_CC_COLORS = { VIOLET = { 0.69, 0.361, 1 }, RED = { 1, 0.231, 0.231 }, YELLOW = { 1, 0.824, 0.227 } }
local TINT_ALPHA, TINT_EDGE = 0.45, 3
local NOTE_TIME = 3 -- secondes du message « coupé »

-- (EMPOWER : le jeu les donne aussi ; un client qui ne les connaît pas les refuse, sans erreur)
local CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_EMPOWER_START",
	"UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_STOP", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_FAILED" }

local active = {}   -- incantateur (« target », « focus », « nameplateN ») -> ma case qui porte son repère
local plates = {}   -- jeton de barre de nom -> son petit cadre d'écoute (gardé, réutilisé)
local watched = {}  -- jetons de barre écoutés en ce moment
local listening, platesOn, interruptOn = false, false, false
local fixed = CreateFrame("Frame") -- ma cible et ma focalisation
local mine = CreateFrame("Frame")  -- mes sorts coupés

----------------------------------------------------------------------------------------------------
-- Dessin, sur les vraies cases comme sur celles du mode test et des options
----------------------------------------------------------------------------------------------------
-- Teinte du sort important : la case voilée et un bord de 3 pixels (maquette secCast)
local function Tint(parent, level)
	local f = CreateFrame("Frame", nil, parent)
	f:SetAllPoints()
	if level then f:SetFrameLevel(level) end
	f.fill = f:CreateTexture(nil, "ARTWORK")
	f.fill:SetAllPoints()
	f.fill:SetTexture("Interface\\Buttons\\WHITE8x8")
	f.edge = UI.Border(f, TINT_EDGE)
	f:SetAlpha(0)
	return f
end

-- on : le sort est important (booléen secret ou non) ; nil : pas de teinte
local function PaintTint(f, on)
	if on == nil then return f:SetAlpha(0) end
	local rgb = Z.CAST_CC_COLORS[Z.db.castCCColor] or Z.CAST_CC_COLORS.YELLOW
	f.fill:SetVertexColor(rgb[1], rgb[2], rgb[3], TINT_ALPHA)
	f.edge:SetColor(rgb[1], rgb[2], rgb[3], 1)
	f:SetAlphaFromBoolean(on, 1, 0)
end

-- Le repère d'un incantateur sur ma case : une case en porte un par incantateur (ma cible et sa barre de nom
-- peuvent incanter le même sort : deux repères identiques l'un sur l'autre)
local function Holder(cell, token)
	cell.castMarks = cell.castMarks or {}
	local m = cell.castMarks[token]
	if m then return m end
	m = CreateFrame("Frame", nil, cell)
	m:SetAllPoints()
	m:SetFrameLevel(cell:GetFrameLevel() + 19) -- (juste sous le viseur, Aim.lua : +20)
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ATLAS) then
		local ring = m:CreateTexture(nil, "OVERLAY")
		ring:SetPoint("TOPLEFT", m, "TOPLEFT", -OUTSET, OUTSET)
		ring:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", OUTSET, -OUTSET)
		ring:SetAtlas(ATLAS)
		if ring.SetTextureSliceMargins then pcall(ring.SetTextureSliceMargins, ring, SLICE, SLICE, SLICE, SLICE) end
		m.ring = ring
	else -- (client sans cette image : un trait rouge, à la même place)
		m.ring = UI.Border(m, 2, OUTSET - 1)
		m.ring:SetColor(1, 0.231, 0.188, 1)
	end
	m.cc = Tint(m)
	cell.castMarks[token] = m
	return m
end

-- Ma case pendant l'incantation de token. onMe : le sort me vise (secret ou non) ; nil : pas d'incantation, rien.
-- important : le sort est important (secret ou non) ; nil sans « Sort important ».
function Z.PaintCastMark(cell, token, onMe, important)
	local m = cell.castMarks and cell.castMarks[token]
	if onMe == nil then
		if m then m:Hide() end
		return
	end
	m = m or Holder(cell, token)
	m.ring:SetShown(Z.db.castOnMe and true or false)
	PaintTint(m.cc, important)
	m:SetAlphaFromBoolean(onMe, 1, 0)
	m:Show()
end

-- Couleur d'une classe, même secrète (C_ClassColor accepte une valeur secrète) ; inconnue : blanc
local function ClassRGB(class)
	if not issecret(class) and class == nil then return 1, 1, 1 end
	if not (C_ClassColor and C_ClassColor.GetClassColor) then return 1, 1, 1 end
	local ok, color = pcall(C_ClassColor.GetClassColor, class)
	if not ok or issecret(color) or type(color) ~= "table" or not color.GetRGB then return 1, 1, 1 end
	return color:GetRGB()
end

-- La case de l'incantateur (Cible, Focalisation). casting : il incante ; important : comme PaintCastMark ;
-- name, class : le joueur visé (secrets ou non ; nil : rien d'écrit)
function Z.PaintCaster(cell, casting, important, name, class)
	if not cell.ccTint then
		if not casting then return end
		cell.ccTint = Tint(cell, cell.over and cell.over:GetFrameLevel() + 1 or nil) -- (sous le nom et le texte)
	end
	local tint -- (jamais « casting and important or nil » : la réponse peut être secrète, son test est refusé)
	if casting then tint = important end
	PaintTint(cell.ccTint, tint)
	local text = cell.text
	if not text then return end
	local show = casting and Z.db.castTarget and (issecret(name) or name ~= nil)
	local who = cell.castWho
	if show then
		if not who then
			who = (cell.top or cell):CreateFontString(nil, "OVERLAY")
			who:SetWordWrap(false)
			who:SetShadowColor(0, 0, 0, 1)
			who:SetShadowOffset(1, -1)
			cell.castWho = who
		end
		-- à la place du texte de vie, avec sa police et sa place (thème, forme de case)
		local font, size, flags = text:GetFont()
		if font then who:SetFont(font, size, flags) end
		who:ClearAllPoints()
		who:SetAllPoints(text)
		who:SetJustifyH(text:GetJustifyH())
		who:SetFormattedText("|cffffffff%s|r %s", L["sur :"], name)
		who:SetTextColor(ClassRGB(class))
		who:Show()
		if not cell.castWhoOn then cell.castTextAlpha = text:GetAlpha() end
		cell.castWhoOn = true
		text:SetAlpha(0)
	elseif cell.castWhoOn then
		cell.castWhoOn = nil
		who:Hide()
		-- le texte de vie revient : relu sur une vraie case, montré sur une case d'exemple
		if cell.unit and not cell.fake and Z.cellUpdates then Z:Try("sort incanté", Z.cellUpdates.health, cell)
		else text:SetAlpha(cell.castTextAlpha or 1) end
	end
end

----------------------------------------------------------------------------------------------------
-- Les vraies cases
----------------------------------------------------------------------------------------------------
-- token incante-t-il ? Et quel sort (numéro, secret ou non ; true s'il est inconnu)
local function CastOf(token)
	for i = 1, 2 do
		local ok, name, _, _, _, _, _, _, a8, a9 = pcall(i == 1 and UnitCastingInfo or UnitChannelInfo, token)
		if ok and (issecret(name) or name ~= nil) then
			local id = a8 -- (numéro du sort : 9e réponse d'une incantation, 8e d'une canalisation ; peut-être secret)
			if i == 1 then id = a9 end
			if issecret(id) or id ~= nil then return true, id end
			return true, true
		end
	end
	return false
end

-- Le jeu juge-t-il ce sort important ? (secret ou non ; nil s'il ne répond pas)
local function Important(spell)
	if not (issecret(spell) or type(spell) == "number") then return false end
	if not (C_Spell and C_Spell.IsSpellImportant) then return nil end
	local ok, important = pcall(C_Spell.IsSpellImportant, spell)
	if ok then return important end
end

-- Le joueur visé par l'incantation de token : nom et classe, ou rien si le jeu dit de ne pas l'écrire
local function VictimOf(token)
	if UnitShouldDisplaySpellTargetName then
		local ok, shown = pcall(UnitShouldDisplaySpellTargetName, token)
		if ok and not issecret(shown) and not shown then return end
	end
	if not UnitSpellTargetName then return end
	local ok, name = pcall(UnitSpellTargetName, token)
	if not ok then return end
	local class
	if UnitSpellTargetClass then
		local okClass, value = pcall(UnitSpellTargetClass, token)
		if okClass then class = value end
	end
	return name, class
end

-- La case Cible ou Focalisation de cette unité, même cachée : le jeu ne la montre qu'à l'image suivante (RegisterUnitWatch,
-- SecureStateDriver.lua), elle est déjà juste quand elle paraît
local function CasterCell(token)
	for _, b in pairs(Z.extraButtons or {}) do
		if b.unit == token then return b end
	end
end

-- Un ennemi ? Le jeu répond pour toute unité qui incante sur moi, un allié qui me soigne compris (PlayerIsSpellTarget) :
-- le repère est celui des ennemis. Lu à chaque fois (un allié sous contrôle mental devient ennemi) ; réponse jamais
-- secrète (documentation, UnitCanAttack) ; sans réponse, comme avant : le jeu décide seul.
local function Hostile(token)
	local ok, yes = pcall(UnitCanAttack, "player", token)
	if not ok or issecret(yes) then return true end
	return yes and true or false
end

-- Tout ce qu'une incantation de token change : mon repère, sa case. gone : barre de nom partie (rien à relire).
local function Refresh(token, gone)
	local db = Z.db
	local own = token == "target" or token == "focus" -- (sa case montre aussi l'incantation d'un allié)
	local enemy = listening and not gone and Hostile(token)
	local casting, spell = false, nil
	if enemy or (listening and not gone and own) then casting, spell = CastOf(token) end
	local important
	if casting and db.castCC then important = Important(spell) end
	-- ma case : le repère d'un ennemi, et la teinte si le sort me vise
	local cell = casting and enemy and (db.castOnMe or db.castCC) and Z.MyCell and Z.MyCell() or nil
	local before = active[token]
	if before and before ~= cell then Z.PaintCastMark(before, token, nil) end
	active[token] = cell
	if cell then
		local onMe = false
		local ok, answer = pcall(PlayerIsSpellTarget, token)
		if ok then onMe = answer end
		Z.PaintCastMark(cell, token, onMe, important)
	end
	-- sa case, Cible ou Focalisation : la teinte, et sur qui
	if own then
		local caster = CasterCell(token)
		if caster then
			local name, class
			if casting and db.castTarget then name, class = VictimOf(token) end
			Z.PaintCaster(caster, casting and (db.castTarget or db.castCC) and true or false, important, name, class)
		end
	end
end

local function OnCast(_, event, unit)
	if issecret(unit) or type(unit) ~= "string" then return end
	Z:Try(event, Refresh, unit)
end

-- Une barre de nom : son petit cadre écoute ses seules incantations
local function WatchPlate(token)
	local f = plates[token]
	if not f then
		f = CreateFrame("Frame")
		f:SetScript("OnEvent", OnCast)
		plates[token] = f
	end
	for _, event in ipairs(CAST_EVENTS) do pcall(f.RegisterUnitEvent, f, event, token) end
	watched[token] = true
	Refresh(token) -- (elle incante peut-être déjà)
end

local function DropPlate(token)
	if not watched[token] then return end
	watched[token] = nil
	plates[token]:UnregisterAllEvents()
	Refresh(token, true)
end

fixed:SetScript("OnEvent", function(_, event, unit)
	if event == "PLAYER_TARGET_CHANGED" then return Z:Try(event, Refresh, "target") end
	if event == "PLAYER_FOCUS_CHANGED" then return Z:Try(event, Refresh, "focus") end
	if event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		if issecret(unit) or type(unit) ~= "string" then return end
		return Z:Try(event, event == "NAME_PLATE_UNIT_ADDED" and WatchPlate or DropPlate, unit)
	end
	OnCast(nil, event, unit)
end)

----------------------------------------------------------------------------------------------------
-- Qui a coupé mon sort
----------------------------------------------------------------------------------------------------
-- Le message (maquette .chatl : fond sombre, trait gris, texte orange), aussi dessiné dans la bande des options
function Z.InterruptNote(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(320, 30)
	local bg = UI.Tex(f, "BACKGROUND", 0.039, 0.043, 0.051, 0.92)
	bg:SetAllPoints()
	f.edge = UI.Border(f, 1)
	f.edge:SetColor(0.173, 0.188, 0.212, 1)
	f.text = UI.Text(f, 12)
	f.text:SetPoint("LEFT", 12, 0)
	f.text:SetPoint("RIGHT", -12, 0)
	f.text:SetWordWrap(false)
	f.text:SetTextColor(1, 0.706, 0.235)
	return f
end

-- Écrit le message, à la largeur de son texte, au moins 300 (maquette) ; un nom secret ne se mesure pas : place large
function Z.NoteText(f, format, ...)
	f.text:SetFormattedText(format, ...)
	local ok, width = pcall(f.text.GetUnboundedStringWidth, f.text)
	if not ok or issecret(width) or type(width) ~= "number" then width = 360 end
	f:SetWidth(math.max(300, math.ceil(width) + 24))
end

-- Le texte du message : sort coupé, et celui qui l'a coupé s'il est connu (secret ou non ; nil : sans nom)
function Z.InterruptText(f, spell, name)
	if issecret(name) or name ~= nil then Z.NoteText(f, L["Votre %s a été coupé par %s"], spell, name)
	else Z.NoteText(f, L["Votre %s a été coupé"], spell) end
end

local note, noteSerial = nil, 0
local function Note()
	if note then return note end
	note = Z.InterruptNote(UIParent)
	note:SetFrameStrata("HIGH")
	note:Hide()
	return note
end

-- Le nom de celui qui a coupé, joueur ou monstre, comme le message « Interrompu par » du jeu : vide quand le jeu ne le
-- connaît pas (rien : message sans nom) ; secret quand le jeu cache son identité (écrit tel quel, sans test)
local function NameOf(guid)
	if not UnitNameFromGUID then return end
	local ok, name = pcall(UnitNameFromGUID, guid)
	if not ok then return end
	if issecret(name) then return name end
	if type(name) == "string" and name ~= "" then return name end
end

-- Montre le message un instant ; write(f, ...) écrit son texte. Le dernier remplace celui d'avant.
function Z.ShowNote(write, ...)
	local f = Note()
	write(f, ...)
	-- au-dessus de mes cases (le premier cadre montré : « Groupe », sinon le premier groupe du raid), sinon en haut de l'écran
	f:ClearAllPoints()
	local header
	for _, h in ipairs(Z.headers or {}) do
		if not (h.def and h.def.extra) and h:IsVisible() then header = h break end
	end
	if header then f:SetPoint("BOTTOM", header, "TOP", 0, 22)
	else f:SetPoint("TOP", UIParent, "TOP", 0, -180) end
	f:Show()
	noteSerial = noteSerial + 1
	local serial = noteSerial
	C_Timer.After(NOTE_TIME, function() if serial == noteSerial then f:Hide() end end)
end

-- by : identifiant de celui qui a coupé (vide ou absent : sort arrêté sans lui, rien à dire)
function Z.ShowInterrupt(spellID, by)
	if not issecret(by) and (by == nil or by == "") then return end
	local spell
	if not issecret(spellID) and spellID and C_Spell and C_Spell.GetSpellName then
		local ok, value = pcall(C_Spell.GetSpellName, spellID)
		if ok and not issecret(value) then spell = value end
	end
	spell = spell or L["sort"]
	local name
	if not issecret(by) then name = NameOf(by) end
	Z.ShowNote(Z.InterruptText, spell, name)
end

-- (sort renforcé : le 4e argument dit s'il est allé au bout, celui qui l'a coupé vient en 5e ; documentation de l'API)
mine:SetScript("OnEvent", function(_, event, _, _, spellID, by, byEmpower)
	if event == "UNIT_SPELLCAST_EMPOWER_STOP" then by = byEmpower end
	if Z.db.interruptMe then Z:Try(event, Z.ShowInterrupt, spellID, by) end
end)

----------------------------------------------------------------------------------------------------
-- Réglages
----------------------------------------------------------------------------------------------------
-- Réglages changés (Z:Refresh), groupe changé : écoute ouverte seulement pour ce qui sert, puis tout relu
function Z:RefreshTargeted()
	local db = Z.db
	local wanted = (db.castOnMe or db.castTarget or db.castCC) and true or false
	local wantPlates = (db.castOnMe or db.castCC) and true or false
	if wanted ~= listening then
		listening = wanted
		for _, event in ipairs(CAST_EVENTS) do
			if wanted then pcall(fixed.RegisterUnitEvent, fixed, event, "target", "focus")
			else fixed:UnregisterEvent(event) end
		end
		for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED" }) do
			if wanted then fixed:RegisterEvent(event) else fixed:UnregisterEvent(event) end
		end
	end
	if wantPlates ~= platesOn then
		platesOn = wantPlates
		for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }) do
			if wantPlates then pcall(fixed.RegisterEvent, fixed, event) else fixed:UnregisterEvent(event) end
		end
		if wantPlates then -- les barres déjà là
			for i = 1, 40 do
				local token = "nameplate" .. i
				local here = UnitExists(token)
				if issecret(here) or here then WatchPlate(token) end
			end
		else
			for token in pairs(watched) do DropPlate(token) end
		end
	end
	local wantInterrupt = db.interruptMe and true or false
	if wantInterrupt ~= interruptOn then
		interruptOn = wantInterrupt
		for _, event in ipairs({ "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_STOP" }) do
			if wantInterrupt then pcall(mine.RegisterUnitEvent, mine, event, "player") else mine:UnregisterEvent(event) end
		end
	end
	-- tout relu : couleur changée, réglage coupé (ce qui était allumé s'éteint), ma case changée
	Refresh("target")
	Refresh("focus")
	for token in pairs(watched) do Refresh(token) end
end

-- Connexion, /reload : l'écoute s'ouvre d'elle-même si un réglage est coché (après Core.lua : les cases existent)
Z:On("PLAYER_LOGIN", function() Z:RefreshTargeted() end)

-- Groupe changé : ma case peut changer de place (une fois par image, Core.lua)
Z:OnRoster(function()
	if listening then Z:RefreshTargeted() end
end)

-- Pour les tests
Z.TargetedState = function() return active, watched, listening, platesOn, interruptOn end
