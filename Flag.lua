-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Flag.lua : porteur du drapeau en champ de bataille (réglage « flagMark », chapitre Champ de bataille).
-- Le jeu cache aux addons le buff du drapeau et sa propre réponse « porteur » (relevés du Goulet, 17/12/2026,
-- CIBLAGE-PVP.md § 4). Il range en revanche chaque porteur dans un emplacement d'arène, « arena1 » à « arena5 » :
-- ses anciens cadres d'arène ne servent plus qu'à cela en champ de bataille (code du jeu, branche forever,
-- Blizzard_Deprecated_ArenaUI/Deprecated_ArenaUI.lua, lignes 4 et 227 : il y montre le camp du porteur), et il les
-- met à jour sur ARENA_OPPONENT_UPDATE. Le nom d'un emplacement se lit : il est comparé au nom des joueurs des cases.
-- Un porteur tient le drapeau de l'autre camp ; camp illisible : le drapeau neutre (Îles des Sombrelances, à
-- vérifier en jeu). Aucune langue à gérer, aucune minuterie : relu sur les événements du jeu, et une fois 0,5 s
-- après chaque message du champ de bataille (prise, drapeau lâché, ramené), au cas où le nom arrive après.
-- Sur la case : le fanion du jeu, à la place et à la taille de la couronne du chef, qu'il cache le temps du port.

local _, Z = ...
local issecret = Z.IsSecret

-- Fanion du jeu, celui de ses barres de nom. Repli si
-- ce client n'a pas l'atlas : l'icône du camp que le jeu pose sur ses cadres de porteur.
local ATLAS = { Alliance = "nameplates-icon-flag-alliance", Horde = "nameplates-icon-flag-horde",
	Neutral = "nameplates-icon-flag-neutral" }
local FALLBACK = { Alliance = "Interface\\TargetingFrame\\UI-PVP-Alliance", Horde = "Interface\\TargetingFrame\\UI-PVP-Horde",
	Neutral = "Interface\\TargetingFrame\\UI-PVP-FFA" }
local OTHER = { Alliance = "Horde", Horde = "Alliance" }
local SLOTS = 5 -- MAX_ARENA_ENEMIES du jeu

local carriers = {} -- nom du porteur (Z.FlagNameKey) -> drapeau porté (Alliance, Horde, Neutral)
local listening = false
local later -- relecture prévue 0,5 s après un message du champ de bataille (une seule à la fois)
local watch = CreateFrame("Frame")

-- Nom d'une unité, en deux parties (sur WoW Forever, la 2e est le nom de famille ; ailleurs, le royaume) : même clé
-- pour la case et l'emplacement d'arène. Secret, absent, refusé ou pas encore reçu (« Inconnu ») : nil.
function Z.FlagNameKey(unit)
	local ok, first, second = pcall(UnitName, unit)
	if not ok or issecret(first) or type(first) ~= "string" or first == "" or first == UNKNOWNOBJECT then return end
	if issecret(second) then return end
	return first .. "|" .. (type(second) == "string" and second or "")
end

-- Drapeau que portent les joueurs de mon camp : celui de l'autre (mode test, vignettes des options)
function Z.EnemyFlag()
	local ok, faction = pcall(UnitFactionGroup, "player")
	return ok and not issecret(faction) and OTHER[faction] or "Neutral"
end

-- Drapeau que porte cet emplacement : celui de l'autre camp, ou le neutre si le camp ne se lit pas
local function FlagOf(slot)
	local ok, faction = pcall(UnitFactionGroup, slot)
	if not ok or issecret(faction) then return "Neutral" end
	return OTHER[faction] or "Neutral"
end

----------------------------------------------------------------------------------------------------
-- Dessin, sur les vraies cases comme sur les cases du mode test et des options
----------------------------------------------------------------------------------------------------
local atlasKnown = {}
local function SetFlag(tex, kind)
	local atlas = ATLAS[kind]
	if atlasKnown[atlas] == nil then
		atlasKnown[atlas] = (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)) and true or false
	end
	if atlasKnown[atlas] then tex:SetAtlas(atlas) else tex:SetTexture(FALLBACK[kind]) end
end

-- kind : Alliance, Horde, Neutral, ou nil pour rien. Le fanion prend la place et la taille de la couronne (b.leader,
-- posée et mesurée même cachée : Frames.lua, PlaceLeader) ; la couronne se cache pendant ce temps (rendue par
-- l'appelant, Z.UpdateLeader)
function Z.PaintFlag(cell, kind)
	local flag = cell.flag
	if not flag then return end
	if not kind then
		flag:Hide()
		flag.kind = nil
		return
	end
	if flag.kind ~= kind then
		flag.kind = kind
		SetFlag(flag, kind)
	end
	flag:Show()
	cell.leader:Hide()
end

----------------------------------------------------------------------------------------------------
-- Les vraies cases
----------------------------------------------------------------------------------------------------
-- Une case du groupe, ou la case Cible ou Focalisation (un porteur ennemi pris pour cible l'a aussi). Familiers et
-- case « cible de ma cible » : rien.
local function CarrierOf(b)
	local unit = b.unit
	if not (listening and unit and next(carriers)) or b.isPet then return end
	if b.extra and unit ~= "target" and unit ~= "focus" then return end
	local key = Z.FlagNameKey(unit)
	return key and carriers[key]
end

-- noLeader : la couronne sera relue juste après par l'appelant (Frames.lua, UpdateAll)
function Z.PaintFlagCell(b, noLeader)
	if not b.flag or not listening and not b.flag.kind then return end -- (hors champ de bataille : rien à faire)
	local kind = CarrierOf(b) -- (rien sans écoute : case décochée ou hors champ de bataille)
	local was = b.flag.kind
	Z.PaintFlag(b, kind)
	if was and not kind and not noLeader and Z.UpdateLeader then Z.UpdateLeader(b) end -- la couronne revient
end

local function RepaintAll()
	for _, b in ipairs(Z.buttons or {}) do
		if b.unit and b:IsVisible() then Z.PaintFlagCell(b) end
	end
end

-- Les porteurs du moment, lus dans les emplacements d'arène
local function ReadSlots()
	local now = {}
	for i = 1, SLOTS do
		local slot = "arena" .. i
		local key = Z.FlagNameKey(slot)
		if key then now[key] = FlagOf(slot) end
	end
	return now
end

-- Les cases repeintes seulement si les porteurs changent
local function Reread()
	local now = listening and ReadSlots() or {}
	local changed = false
	for key, kind in pairs(carriers) do if now[key] ~= kind then changed = true end end
	for key in pairs(now) do if carriers[key] == nil then changed = true end end
	if not changed then return end
	carriers = now
	RepaintAll()
end

local function RereadLater()
	if later then return end
	later = true
	C_Timer.After(0.5, function()
		later = nil
		Z:Try("porteur du drapeau", Reread)
	end)
end

local EVENTS = { "ARENA_OPPONENT_UPDATE", "UNIT_NAME_UPDATE", "CHAT_MSG_BG_SYSTEM_ALLIANCE", "CHAT_MSG_BG_SYSTEM_HORDE",
	"CHAT_MSG_BG_SYSTEM_NEUTRAL" }

watch:SetScript("OnEvent", function(_, event, unit)
	if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
		return Z:Try(event, function() Z:RefreshFlags() end)
	end
	if event == "UNIT_NAME_UPDATE" then
		if issecret(unit) or type(unit) ~= "string" or not unit:match("^arena%d$") then return end
	end
	Z:Try(event, Reread)
	if event:find("^CHAT_MSG_BG_SYSTEM") then RereadLater() end
end)
watch:RegisterEvent("PLAYER_ENTERING_WORLD")
watch:RegisterEvent("ZONE_CHANGED_NEW_AREA")

-- Réglage changé, entrée ou sortie d'un champ de bataille : écoute ouverte seulement en champ de bataille, case cochée.
-- quiet : sans repeindre (Z:Refresh repeint toutes les cases juste après, Frames.lua)
function Z:RefreshFlags(quiet)
	local _, kind = IsInInstance()
	local wanted = Z.db and Z.db.flagMark and kind == "pvp" or false
	if wanted ~= listening then
		listening = wanted
		for _, event in ipairs(EVENTS) do
			if wanted then pcall(watch.RegisterEvent, watch, event) else watch:UnregisterEvent(event) end
		end
	end
	if not listening then
		if not next(carriers) then return end
		carriers = {}
		if not quiet then RepaintAll() end
		return
	end
	if quiet then
		carriers = ReadSlots()
	else
		Reread()
	end
end

-- Pour les tests
Z.FlagState = function() return carriers, listening end
