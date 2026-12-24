-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Charm.lua : allié sous Contrôle mental (chapitres Joueurs, Sorts et raccourcis, Alertes).
--   charmShow  : sa case devient violette et rayée, avec un masque au centre ;
--   charmMode  : ce que lancent mes raccourcis sur sa case du groupe (posé par Clicks.lua, choisi par le jeu au clic) :
--     NONE rien, ENEMY comme sur un ennemi, OWN mes sorts choisis (variante « charm » du raccourci) ;
--   charmAlert : un message au-dessus de mes cases, pour moi seul, une fois par contrôle.
-- Comment le savoir (documentation de l'API, branche forever) : UnitCanAttack n'est pas marquée secrète, UnitIsCharmed
-- peut l'être. Un joueur du groupe que je peux attaquer est contrôlé, ou en duel avec moi : quand UnitIsCharmed se
-- lit, elle les départage ; secrète, je peux l'attaquer, donc il est contrôlé. Mais si c'est moi qu'on contrôle, tout
-- mon groupe devient attaquable : sans réponse lisible, rien n'est montré tant que je n'ai pas la main (HasFullControl).
-- Relu sur UNIT_FLAGS et UNIT_FACTION, et au passage de la portée (Frames.lua) si le jeu ne prévient pas.

local _, Z = ...
local L, UI = Z.L, Z.UI
local issecret = Z.IsSecret

Z.CHARM_COLOR = { 0.545, 0.247, 0.839 }        -- la vie d'un allié contrôlé (#8b3fd6, maquette du ciblage)
local STRIPES = { 0.118, 0, 0.235, 0.85 }      -- ses rayures (30, 0, 60)
Z.CHARM_TEXT = { 0.839, 0.659, 1 }             -- « Sous Contrôle mental » dans l'infobulle (#d6a8ff)
local MASK = "Interface\\AddOns\\Lyorune\\Media\\Masque"
local MASK_RATIO = 1.5                         -- largeur sur hauteur du dessin (30 x 20, outils/masque.py)
local CONFIRM = 0.2                            -- secondes avant le message : le contrôle doit durer jusque-là
local AGAIN = 2                                -- secondes : un même joueur qui change de case n'est pas annoncé deux fois

-- Le joueur de cette unité (une unité du groupe) est-il contrôlé par l'ennemi ? nil : impossible à dire (réponse
-- secrète, et je n'ai pas la main)
function Z.IsCharmed(unit)
	if not unit then return false end
	local attack = UnitCanAttack("player", unit)
	if issecret(attack) or not attack then return false end
	local charmed = nil
	if UnitIsCharmed then charmed = UnitIsCharmed(unit) end
	if not issecret(charmed) then return charmed and true or false end
	local mine = HasFullControl == nil or HasFullControl()
	if issecret(mine) or mine then return true end
end

----------------------------------------------------------------------------------------------------
-- Le message
----------------------------------------------------------------------------------------------------
local MOST = 4 -- noms écrits dans un même message, au plus
-- Un ou plusieurs noms, peut-être secrets : écrits par le jeu, jamais assemblés ici
function Z.CharmText(f, ...)
	local count = select("#", ...)
	if count == 1 then return Z.NoteText(f, L["%s est sous Contrôle mental."], ...) end
	local names = ("%s, "):rep(math.min(count, MOST) - 1) .. "%s" .. (count > MOST and "..." or "")
	Z.NoteText(f, L["%s sont sous Contrôle mental."]:format(names), ...)
end

local seen = {} -- par joueur : true tant qu'il est contrôlé, puis l'heure où il a été libéré
local function Key(unit)
	local ok, guid = pcall(UnitGUID, unit)
	if ok and guid and not issecret(guid) then return guid end
	return unit
end

-- Seulement les joueurs de mes cadres : ni familier, ni case Cible ou Focalisation (elles montrent un ennemi).
-- Réponse impossible : le même joueur garde l'état connu (une peur sur moi ne le « libère » pas).
function Z.CellCharmed(b)
	if b.extra or b.isPet then return false end
	local now = Z.IsCharmed(b.unit)
	if now == nil then return b.charmSeen and Key(b.unit) == b.charmKey or false end
	return now
end
local CellCharmed = Z.CellCharmed

-- Un seul message pour les joueurs contrôlés en même temps
local waiting = {}
local function Tell()
	local list, names, count = waiting, {}, 0
	waiting = {}
	if not Z.db.charmAlert then return end
	for _, one in ipairs(list) do
		if UnitExists(one.unit) and Key(one.unit) == one.key and Z.IsCharmed(one.unit) then
			count = count + 1
			names[count] = (UnitName(one.unit))
		end
	end
	if count > 0 then Z.ShowNote(Z.CharmText, unpack(names, 1, count)) end
end

local function Announce(b)
	local key = Key(b.unit)
	b.charmKey = key
	local last = seen[key]
	seen[key] = true
	if not Z.db.charmAlert or last == true or (last and GetTime() - last < AGAIN) then return end
	waiting[#waiting + 1] = { unit = b.unit, key = key }
	if #waiting == 1 then C_Timer.After(CONFIRM, Tell) end
end

----------------------------------------------------------------------------------------------------
-- La case
----------------------------------------------------------------------------------------------------
-- Relit l'état de la case et prévient. Renvoie vrai s'il faut la peindre en violet (appelé par UpdateState, Frames.lua)
function Z.ReadCharm(b)
	local db = Z.db
	local now = (db.charmShow or db.charmAlert) and not b.status and CellCharmed(b) or false
	local same = now and b.charmSeen and Key(b.unit) == b.charmKey
	if not same then
		if b.charmSeen and b.charmKey then seen[b.charmKey] = GetTime() end
		b.charmSeen = now or nil
		if now then Announce(b) else b.charmKey = nil end
	end
	b.charmed = now and db.charmShow or nil
	return b.charmed
end

-- Rayures et masque, créés la première fois. Aussi pour les fausses cases (Preview.lua). Le nom et la vie restent
-- écrits par-dessus.
function Z.PaintCharm(b, shown)
	local mask = b.charmMask
	if not shown then
		if mask then
			mask:Hide()
			b.charmStripes:Hide()
		end
		return
	end
	if not mask then
		b.charmStripes = Z.LifeStripes(b.hp)
		b.charmStripes:SetVertexColor(STRIPES[1], STRIPES[2], STRIPES[3], STRIPES[4])
		mask = CreateFrame("Frame", nil, b.over)
		mask:SetPoint("CENTER", b, "CENTER")
		mask.texture = mask:CreateTexture(nil, "ARTWORK")
		mask.texture:SetAllPoints()
		mask.texture:SetTexture(MASK)
		mask.texture:SetTexCoord(4 / 128, 124 / 128, 24 / 128, 104 / 128)
		b.charmMask = mask
	end
	-- la moitié de la hauteur de la case (maquette : 22 sur 44), au plus la moitié de sa largeur
	local height = math.max(8, math.floor(math.min(b:GetHeight() / 2, b:GetWidth() / 2 / MASK_RATIO) + 0.5))
	mask:SetSize(math.floor(height * MASK_RATIO + 0.5), height)
	b.charmStripes:Show()
	mask:Show()
end

-- La case change de joueur (Frames.lua : OnAttributeChanged) : rien ne suit de celui d'avant
function Z.ForgetCharm(b)
	if not b.charmSeen then return end
	if b.charmKey then seen[b.charmKey] = GetTime() end
	b.charmSeen, b.charmKey, b.charmed = nil, nil, nil
	Z.PaintCharm(b, false)
end

-- L'état a-t-il changé ? (UNIT_FACTION, passage de la portée, contrôle de mon personnage) La case est alors relue
function Z.CheckCharm(b)
	local db = Z.db
	if not (db.charmShow or db.charmAlert) or b.status or not b.unit then return end
	if CellCharmed(b) ~= (b.charmSeen or false) then Z.RepaintState(b) end
end

local function CheckAll()
	if not (Z.db.charmShow or Z.db.charmAlert) then return end
	for _, b in ipairs(Z.buttons) do
		if b.unit and b:IsVisible() then Z.CheckCharm(b) end
	end
end
Z:On("PLAYER_CONTROL_LOST", CheckAll)
Z:On("PLAYER_CONTROL_GAINED", CheckAll)
-- Écran de chargement : le groupe et ses cases peuvent avoir changé sans que chacune soit relue
Z:On("PLAYER_ENTERING_WORLD", function()
	for _, b in ipairs(Z.buttons) do
		if b.charmSeen then
			Z.ForgetCharm(b)
			if b.unit and b:IsVisible() then Z.RepaintState(b) end
		end
	end
	for key, value in pairs(seen) do if value ~= true then seen[key] = nil end end
end)
