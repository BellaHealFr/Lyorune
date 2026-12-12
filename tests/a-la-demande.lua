-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Essais du chargement à la demande de Lyorune_Options, dans un client neuf (tests/run.py, a_la_demande) : NS est
-- la table de Lyorune, OPTIONS les fichiers du second dossier, { texte, nom }, que le faux LoadAddOn charge.
local Z = NS
local function step(label, fn)
	local ok, err = pcall(fn)
	print((ok and "OK    " or "ERREUR ") .. label .. (ok and "" or (" : " .. tostring(err))))
	if not ok then FAILED = true end
end

local state = { loads = 0, reason = nil, said = {} }
local isLoaded, delayed = false, {}
UnitGUID = UnitGUID or function() return "Player-1-1" end
local known = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(name) if name == "Lyorune_Options" then return isLoaded end return known(name) end
C_AddOns.EnableAddOn = function(name) state.enabled = name if state.reason == "DISABLED" then state.reason = nil end end
C_AddOns.LoadAddOn = function(name)
	assert(name == "Lyorune_Options", "autre dossier demande")
	assert(not InCombatLockdown(), "charge en combat")
	state.loads = state.loads + 1
	if state.reason then return false, state.reason end
	for _, file in ipairs(OPTIONS) do assert(loadstring(file[1], file[2]))("Lyorune_Options", {}) end
	isLoaded = true
	return true
end
local function Errors()
	local list = Z.db.errors or {}
	return #list, list[1] and list[1].message
end

step("options a part : l'addon demarre et vit sans elles", function()
	Z.Print = function(_, text) state.said[#state.said + 1] = text end
	-- un joueur habitué : ni assistant, ni nouveautés au démarrage
	LyoruneDB = { tutorialDone = true, wizardDone = true, lastVersion = Z.version }
	FireEvent("ADDON_LOADED", "Lyorune")
	FireEvent("PLAYER_LOGIN")
	assert(Z.header and not Z.OptionsWindow and not Z.changes, "les options sont deja la")
	Z:Refresh()
	Z:ApplyClicks()
	Z:CheckNewSpells()
	Z:RefreshTally()
	Z:TogglePreview(10)
	Z:Refresh()
	Z:TogglePreview()
	for _, command in ipairs({ "verrou", "verrou", "reset", "annuler", "erreurs", "bug", "mesure", "sorts", "buffs", "groupe", "repartir", "repartir buffs" }) do
		Z.Command(command)
	end
	FireEvent("GROUP_ROSTER_UPDATE")
	FireEvent("PLAYER_REGEN_DISABLED")
	FireEvent("PLAYER_REGEN_ENABLED")
	local count, message = Errors()
	assert(count == 0, message)
	assert(state.loads == 0, "charge sans etre demande")
end)

step("options a part : dossier absent, message clair et rien de casse", function()
	state.reason, state.said = "MISSING", {}
	Z:ToggleOptions()
	assert(#state.said >= 1 and state.said[#state.said]:find("Lyorune_Options", 1, true), "pas de message")
	assert(not Z.OptionsWindow)
	state.reason = nil
	wipe(Z.db.errors)
end)

step("options a part : dossier d'une autre version, ou fichier en erreur : le bon message, et un journal", function()
	local files, version = OPTIONS, Z.version
	OPTIONS, state.said = {}, {}
	Z:ToggleOptions()
	assert(#state.said >= 1 and state.said[#state.said]:find("pas pu se charger", 1, true), "fichier en erreur : mauvais message")
	assert(Z.db.errors[1] and Z.db.errors[1].message:find("ToggleOptions", 1, true), "rien au journal")
	Z.version, state.said = "0.0.1", {}
	Z:ToggleOptions()
	assert(#state.said >= 1 and state.said[#state.said]:find("même version", 1, true), "autre version : mauvais message")
	OPTIONS, Z.version, isLoaded = files, version, false
	wipe(Z.db.errors)
end)

step("options a part : demandees en combat, ouvertes a la fin du combat, sur le bon chapitre", function()
	state.loads, state.said = 0, {}
	COMBAT = true
	Z:ToggleOptions("Apparence")
	assert(state.loads == 0 and #state.said == 1, "charge en combat ou sans message")
	Z:ShowNews() -- une ouverture automatique n'efface pas la demande du joueur
	COMBAT = false
	state.reason = "DISABLED" -- et le joueur a decoche le dossier : il est recoche
	local after = C_Timer.After
	C_Timer.After = function(delay, fn) delayed[#delayed + 1] = fn end
	FireEvent("PLAYER_REGEN_ENABLED")
	assert(state.enabled == "Lyorune_Options" and isLoaded, "pas charge a la fin du combat")
	assert(not Z:OptionsWindow(), "construite dans la meme image que la lecture du code")
	C_Timer.After = after
	for _, fn in ipairs(delayed) do fn() end
	assert(Z:OptionsWindow():IsShown() and Z:OptionChapter() == "Apparence", "fenetre fermee ou autre chapitre")
	assert(LyoruneNews and LyoruneNews:IsShown(), "nouveautes oubliees")
	LyoruneNews:Hide()
	local count, message = Errors()
	assert(count == 0, message)
end)

step("options a part : ensuite tout passe par les vraies fonctions, en combat aussi", function()
	local loads = state.loads
	COMBAT = true
	Z:ToggleOptions()
	assert(not Z:OptionsWindow():IsShown())
	Z:ToggleOptions()
	COMBAT = false
	assert(Z:OptionsWindow():IsShown() and state.loads == loads, "recharge")
	FireEvent("PLAYER_REGEN_ENABLED")
	assert(Z:OptionsWindow():IsShown(), "refermee a la fin du combat")
	Z:ShowNews()
	assert(LyoruneNews:IsShown())
	LyoruneNews:Hide()
	Z:StartTutorial()
	assert(Z:TutorialRunning())
	Z:StopTutorial()
	Z:StartWizard()
	assert(Z:WizardRunning())
	local count, message = Errors()
	assert(count == 0, message)
end)

step("options a part : la mesure compte les deux dossiers", function()
	MEMORY.Lyorune, MEMORY.Lyorune_Options = 1000, 500
	assert(Z:Measure().addons[1].memory == 1500, "memoire des options oubliee")
end)
