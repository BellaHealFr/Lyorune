-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Loader.lua : charge Lyorune_Options au premier besoin.
-- La fenêtre d'options, les nouveautés, l'assistant et la visite guidée sont dans un second dossier, à côté de
-- celui-ci : leur code ne prend ni temps ni mémoire tant que le joueur ne les ouvre pas. Il travaille sur la même
-- table que Lyorune (la variable globale Lyorune).

local ADDON, Z = ...

local FOLDER = ADDON .. "_Options"
Z.optionsFolder = FOLDER

-- Les fonctions par où l'on entre. Chacune est remplacée par la vraie au chargement du dossier ; le reste du code
-- de Lyorune demande toujours si une fonction des options existe avant de l'appeler.
local DOORS = { "ToggleOptions", "ShowNews", "StartWizard", "StartTutorial", "ToggleTalents" }

local doors = {}
local waiting = {} -- demandé en combat, une fois par fenêtre : ouvert dans l'ordre à la fin du combat

-- Charge le dossier. Un dossier décoché dans la liste des addons est recoché : le joueur vient de le demander.
local function Load()
	local loaded, reason = C_AddOns.LoadAddOn(FOLDER)
	if not loaded and reason == "DISABLED" then
		C_AddOns.EnableAddOn(FOLDER, UnitGUID("player"))
		loaded, reason = C_AddOns.LoadAddOn(FOLDER)
	end
	return loaded, reason
end

local function Open(name, ...)
	local L = Z.L
	-- Un gros fichier lu en plein combat peut dépasser le temps de calcul que le jeu accorde : on attend la fin
	if InCombatLockdown() then
		for i, asked in ipairs(waiting) do
			if asked[1] == name then table.remove(waiting, i) break end
		end
		waiting[#waiting + 1] = { name, ... }
		Z:Print(L["cette fenêtre n'a pas encore été ouverte : elle s'ouvrira à la fin du combat."])
		return
	end
	local loaded, reason = Load()
	if not loaded then
		Z:Log("Options introuvables", FOLDER .. " : " .. tostring(reason))
		Z:Print(L["le dossier « Lyorune_Options » manque ou n'est pas reconnu. Quittez le jeu et relancez-le ; s'il manque encore, réinstallez Lyorune avec ses deux dossiers."])
		return
	end
	local version = C_AddOns.GetAddOnMetadata(FOLDER, "Version")
	local other = version and version ~= Z.version
	if other then
		Z:Print(L["les dossiers « Lyorune » et « Lyorune_Options » n'ont pas la même version. Quittez le jeu et relancez-le, ou réinstallez les deux."])
	end
	if Z[name] == doors[name] then -- le dossier est là, mais un de ses fichiers s'est arrêté sur une erreur
		Z:Log("Options en erreur", FOLDER .. " " .. tostring(version) .. " : chargé, mais " .. name .. " absente")
		if not other then Z:Print(L["les options n'ont pas pu se charger. Tapez /lyorune bug pour le signaler."]) end
		return
	end
	-- La fenêtre se construit à l'image suivante : lire le code et tout dessiner ne tombent pas dans la même image
	local args = { ... }
	C_Timer.After(0, function() Z:Try("options : " .. name, Z[name], Z, unpack(args)) end)
end

for _, name in ipairs(DOORS) do
	doors[name] = function(_, ...) Open(name, ...) end
	Z[name] = doors[name]
end

Z:On("PLAYER_REGEN_ENABLED", function()
	if #waiting == 0 then return end
	local list = waiting
	waiting = {}
	for _, asked in ipairs(list) do Z[asked[1]](Z, unpack(asked, 2)) end
end)
