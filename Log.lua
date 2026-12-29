-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Log.lua : journal d'erreurs et contrôle de compatibilité avec la version du jeu.
--
-- Le journal est enregistré dans LyoruneDB.errors, donc dans le fichier
--   WTF\Account\<COMPTE>\SavedVariables\Lyorune.lua
-- En jeu : /lyorune erreurs (fenêtre à copier-coller), /lyorune diag (contrôle de compatibilité).
-- Chaque entrée dit QUOI (message), OÙ (pile d'appels : fichier et ligne) et DANS QUEL CONTEXTE
-- (version de Lyorune et du jeu, classe, combat, groupe), pour corriger sans avoir à reproduire le bug.

local ADDON, Z = ...

Z.testedInterface = 16001 -- version du jeu avec laquelle cette version de Lyorune a été testée
local MAX_ENTRIES = 30

-- Fonctions du jeu indispensables. Si une mise à jour du jeu en retire une, /lyorune diag la nomme.
Z.requiredAPI = {
	"UnitHealthPercent", "UnitHealthMissing", "UnitInRange", "UnitGetDetailedHealPrediction",
	"CreateUnitHealPredictionCalculator", "AbbreviateNumbers", "UnitGroupRolesAssigned",
	"UnitHasIncomingResurrection", "UnitThreatSituation", "CreateColor",
	"C_CurveUtil.CreateColorCurve", "Enum.LuaCurveType.Step",
	"C_UnitAuras.GetUnitAuras", "C_UnitAuras.GetAuraDuration",
	"C_UnitAuras.GetAuraApplicationDisplayCount", "C_UnitAuras.GetAuraDispelTypeColor",
	"C_ClassColor.GetClassColor", "C_Spell.GetSpellName", "C_Spell.GetSpellTexture",
	"C_Timer.After", "C_Timer.NewTicker",
	"RegisterStateDriver", "UnregisterStateDriver", "SecureCmdOptionParse",
	"C_UnitAuras.AddPrivateAuraAnchor", "C_UnitAuras.RemovePrivateAuraAnchor",
	"C_IncomingSummon.IncomingSummonStatus", "UnitPhaseReason",
	"GetBindingKey", "GetActionInfo", "PlaceAction", -- barres du jeu (Options.lua : HOME.BarKeys, ILL.DropOnSlot)
}

-- Fonctions du jeu facultatives : chacune n'a qu'une fonction de Lyorune qui s'éteint sans elle (repli prévu dans le
-- code). Une absente est nommée par /lyorune diag et le journal, mais Lyorune démarre quand même.
Z.optionalAPI = {
	"GetPhysicalScreenSize", -- « Lisible sur mon écran » (Themes.lua : Z.ScreenRatio)
	"UnitOnTaxi", -- panneau des buffs caché en vol (Buffs.lua : Z.OnTaxi)
	"C_Item.GetItemCount", -- composant de la version de groupe (Data.lua : Z.ReagentCount)
	"GetShapeshiftForm", "GetShapeshiftFormInfo", -- posture ou forme de tank (Data.lua : Z.MyTankForm)
	"C_NamePlate.GetNamePlateForUnit", -- joueur frappé par ma cible (Aim.lua : PlateOf)
	"GetCVarBool", -- barres de nom des ennemis affichées (Aim.lua : Z.EnemyPlatesShown), sort au survol (Options.lua)
	"PlayerIsSpellTarget", -- sort incanté sur moi (Targeted.lua : Refresh)
	"UnitShouldDisplaySpellTargetName", "UnitSpellTargetName", "UnitSpellTargetClass", -- nom du joueur visé (Targeted.lua : VictimOf)
	"C_Spell.IsSpellImportant", -- sort important (Targeted.lua : Important)
	"UnitNameFromGUID", -- qui a coupé mon sort (Targeted.lua : NameOf)
	"C_LossOfControl.GetActiveLossOfControlDataByUnit", "C_LossOfControl.GetActiveLossOfControlDataCountByUnit",
	"C_LossOfControl.GetActiveLossOfControlDuration", -- perte de contrôle sur la case (Loss.lua : Z.HasLoss, Z.UpdateLoss)
	"UnitIsCharmed", "HasFullControl", -- allié sous Contrôle mental (Charm.lua : Z.IsCharmed)
	"C_Traits.GetTreeNodes", "C_Traits.GetNodeInfo", "C_Traits.GetEntryInfo", "C_Traits.GetDefinitionInfo", "C_Traits.GetTreeCurrencyInfo",
	"C_Traits.CanPurchaseRank", "C_Traits.PurchaseRank", "C_Traits.CommitConfig", "C_Traits.RollbackConfig", "C_Traits.ConfigHasStagedChanges",
	"C_Traits.GetStagedChanges", "C_Traits.GetConfigInfo", "C_Traits.GetGroupDisplayInfoByTreeID",
	"C_ClassTalents.GetActiveConfigID", "C_ClassTalents.CanChangeTalents", -- lire mes talents et poser un build (Talents.lua)
	"C_Spell.GetSpellCooldown", -- sauvetage prêt (Rescue.lua : Z.CheckRescue) et Mes recharges (Cooldowns.lua : Z.SpellCooling)
}

-- Fonctions absentes d'une liste (Z.requiredAPI au départ)
function Z:MissingAPI(list)
	local missing = {}
	for _, path in ipairs(list or Z.requiredAPI) do
		local value = _G
		for part in path:gmatch("[^.]+") do
			value = type(value) == "table" and value[part] or nil
		end
		if value == nil then missing[#missing + 1] = path end
	end
	return missing
end

local function GameVersion()
	local version, build, _, interface = GetBuildInfo()
	return ("%s.%s (interface %s)"):format(tostring(version), tostring(build), tostring(interface)), interface
end

----------------------------------------------------------------------------------------------------
-- Enregistrement
----------------------------------------------------------------------------------------------------
local warned, logging
local HIDDEN_MESSAGE = "(message caché par le jeu : valeur secrète)"

local function Write(db, kind, message, stack, diagnostic)
	db.errors = db.errors or {}
	local now = date("%Y-%m-%d %H:%M:%S")
	if diagnostic then -- (le plus récent d'abord : le passage d'avant reste, les plus anciens partent)
		local kept, old = 0, {}
		for i, entry in ipairs(db.errors) do
			if entry.diagnostic and entry.kind == kind then
				kept = kept + 1
				if kept >= 2 then old[#old + 1] = i end
			end
		end
		for i = #old, 1, -1 do table.remove(db.errors, old[i]) end
	end
	for i, entry in ipairs(db.errors) do
		if entry.message == message then -- même erreur : on compte au lieu de remplir le journal, et elle
			entry.count = (tonumber(entry.count) or 0) + 1 -- remonte en tête (le plus récent d'abord)
			entry.last = now
			if i > 1 then table.insert(db.errors, 1, table.remove(db.errors, i)) end
			if not entry.diagnostic then Z.firstError = Z.firstError or entry end
			return
		end
	end
	table.insert(db.errors, 1, {
		kind = kind,
		message = message,
		stack = stack,
		first = now,
		last = now,
		count = 1,
		diagnostic = diagnostic or nil,
		lyorune = Z.version,
		game = GameVersion(),
		class = Z.class,
		level = UnitLevel("player"),
		spec = Z:SpecName(),
		combat = InCombatLockdown() and true or false,
		group = IsInRaid() and ("raid de " .. GetNumGroupMembers()) or IsInGroup() and "groupe" or "seul",
		zone = GetRealZoneText and GetRealZoneText() or "?",
		instance = Z:InstanceState(),
	})
	while #db.errors > MAX_ENTRIES do table.remove(db.errors) end
	if not diagnostic then
		Z.firstError = Z.firstError or db.errors[1] -- la première de la session : les suivantes en découlent souvent
		if not warned and db.errorNotice then
			warned = true
			Z:Print(Z.L["Lyorune a rencontré un problème. Tapez |cff33dd88/lyorune bug|r pour le signaler."])
		end
	end
end

-- diagnostic : le résultat d'une commande de vérification (/lyorune soins, /lyorune auras), pas une erreur : ni
-- alerte, ni « première erreur » de /lyorune bug, et seuls ses deux derniers passages restent au journal.
-- Un message ou une pile devenus secrets (valeur du jeu glissée dans le texte) ne se comparent ni ne s'enregistrent :
-- remplacés. Un accident pendant l'écriture ne bloque jamais le journal pour le reste de la session.
function Z:Log(kind, message, stack, diagnostic)
	local db = Z.db
	if not db or logging then return end
	logging = true
	if Z.IsSecret(message) then message = HIDDEN_MESSAGE end
	if Z.IsSecret(stack) then stack = nil end
	pcall(Write, db, kind, message, stack, diagnostic)
	logging = false
end

-- Pile d'appels prise AU MOMENT de l'erreur (xpcall) : elle montre la ligne fautive et le chemin qui y mène,
-- pas seulement l'endroit où l'erreur a été rattrapée. Le jeu accepte des paramètres après le gestionnaire ;
-- sinon (ancien client, tests hors jeu), pcall et la pile de l'appelant.
local errorStack
local function KeepStack(err)
	errorStack = debugstack and debugstack(2, 12, 0) or nil
	return err
end
local XPCALL_ARGS = select(2, xpcall(function(value) return value end, KeepStack, true)) == true

-- Exécute fn. Une erreur est écrite au journal sans passer par le gestionnaire d'erreurs du jeu,
-- qu'un autre addon peut avoir remplacé. Renvoie true si tout s'est bien passé.
function Z:Try(label, fn, ...)
	local ok, err
	errorStack = nil
	if XPCALL_ARGS then ok, err = xpcall(fn, KeepStack, ...) else ok, err = pcall(fn, ...) end
	if not ok then
		if Z.db then
			Z:Log("Erreur Lua", tostring(label) .. " : " .. tostring(err), errorStack or debugstack(2, 8, 0))
		else
			print("|cff33dd88Lyorune|r : " .. tostring(label) .. " : " .. tostring(err)) -- avant le chargement des réglages
		end
	end
	return ok
end

-- Où se trouve le joueur, et si le jeu cache les auras aux addons : « donjon, auras secrètes ».
-- Beaucoup d'erreurs n'arrivent qu'en instance, où le jeu rend plus de valeurs secrètes.
function Z:InstanceState()
	local ok, text = pcall(function()
		local inside, kind = IsInInstance()
		local where = inside and ({ party = "donjon", raid = "raid", pvp = "champ de bataille", arena = "arène",
			scenario = "scénario" })[kind] or (inside and tostring(kind)) or "extérieur"
		local secrets = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
		if Z.IsSecret(secrets) or secrets == true then where = where .. ", auras secrètes" end
		return where
	end)
	return ok and text or "?"
end

-- Nom de ma spécialisation, d'après mes talents (Z.MySpec, Roles.lua) : sur Forever, GetSpecialization rend toujours 1.
-- « ? » sans aucun talent, ou avant leur première lecture.
function Z:SpecName()
	if not Z.MySpec then return "?" end -- (erreur pendant le chargement, avant Roles.lua)
	local tree, _, name = Z.MySpec()
	return name or tree and ("n° " .. tree) or "?"
end

-- Rapport complet, lisible par un humain
local HIDDEN_LINE = "(ligne cachée par le jeu : valeur secrète)"
function Z:LogText()
	local lines = {
		"=== Journal Lyorune ===",
		"Lyorune " .. Z.version .. " (testé pour l'interface " .. Z.testedInterface .. ")",
		"Jeu : " .. GameVersion(),
		"Classe : " .. tostring(Z.class) .. ", niveau " .. tostring(UnitLevel("player")) .. ", langue " .. tostring(GetLocale()),
	}
	local missing, optional = Z:MissingAPI(), Z:MissingAPI(Z.optionalAPI)
	lines[#lines + 1] = "Fonctions du jeu manquantes : " .. (#missing > 0 and table.concat(missing, ", ") or "aucune")
	lines[#lines + 1] = "Fonctions facultatives absentes : " .. (#optional > 0 and table.concat(optional, ", ") or "aucune")
	if Z.header then
		lines[#lines + 1] = "État des cadres :"
		for _, line in ipairs(Z:FrameState()) do lines[#lines + 1] = Z.IsSecret(line) and HIDDEN_LINE or "  " .. line end
	end
	local errors = Z.db.errors or {}
	local count = Z.ErrorCount()
	lines[#lines + 1] = "Erreurs enregistrées : " .. count
		.. (#errors > count and (", diagnostics : " .. (#errors - count)) or "")
	for i, e in ipairs(errors) do
		lines[#lines + 1] = ""
		-- une entrée abîmée dans la sauvegarde (champ absent) ne bloque pas le rapport
		lines[#lines + 1] = ("--- %d. %s (x%d) ---"):format(i, tostring(e.kind), tonumber(e.count) or 1)
		lines[#lines + 1] = "Message : " .. tostring(e.message)
		lines[#lines + 1] = ("Première fois : %s, dernière fois : %s"):format(tostring(e.first), tostring(e.last))
		lines[#lines + 1] = ("Contexte : Lyorune %s, jeu %s, %s niveau %s spé %s, %s, %s, %s (%s)"):format(tostring(e.lyorune), tostring(e.game),
			tostring(e.class), tostring(e.level), tostring(e.spec), e.combat and "en combat" or "hors combat", tostring(e.group), tostring(e.zone),
			tostring(e.instance or "?"))
		if e.stack and e.stack ~= "" then lines[#lines + 1] = "Pile d'appels :\n" .. e.stack end
	end
	-- Filet (C23) : une ligne devenue secrète (valeur du jeu glissée dans un message) ne bloque plus tout le journal
	for i, line in ipairs(lines) do
		if Z.IsSecret(line) then lines[i] = HIDDEN_LINE end
	end
	return Z:Anonymize(table.concat(lines, "\n")) -- Bug.lua : sans nom de joueur ni de royaume
end

----------------------------------------------------------------------------------------------------
-- Capture : toute erreur Lua qui cite Lyorune, et toute action que le jeu bloque à Lyorune
----------------------------------------------------------------------------------------------------
local function HookErrors()
	local previous = geterrorhandler()
	seterrorhandler(function(message, ...)
		if type(message) == "string" and not Z.IsSecret(message) and message:find(ADDON, 1, true) then
			pcall(Z.Log, Z, "Erreur Lua", message, debugstack(3, 15, 0))
		end
		return previous(message, ...)
	end)
end

local function Blocked(kind)
	return function(addon, action)
		if addon == ADDON or addon == Z.optionsFolder then
			Z:Log(kind, tostring(action), debugstack(2, 15, 0))
		end
	end
end
Z:On("ADDON_ACTION_BLOCKED", Blocked("Action interdite en combat"))
Z:On("ADDON_ACTION_FORBIDDEN", Blocked("Action réservée au jeu"))

----------------------------------------------------------------------------------------------------
-- Contrôle au démarrage. Renvoie false si Lyorune ne peut pas fonctionner avec ce client.
----------------------------------------------------------------------------------------------------
function Z:CheckGame()
	HookErrors()
	local _, interface = GameVersion()
	local missing = Z:MissingAPI()
	if #missing > 0 then
		Z:Log("Incompatibilité", "Fonctions du jeu manquantes : " .. table.concat(missing, ", "))
		Z:Print(Z.L["cette version du jeu n'est pas compatible (fonctions manquantes : %s). Lyorune reste désactivé. Détails : /lyorune erreurs"]:format(table.concat(missing, ", ")))
		return false
	end
	if interface ~= Z.testedInterface and Z.db.lastInterface ~= interface then
		Z:Print(Z.L["le jeu est passé à l'interface %s (Lyorune a été testé pour %s). Tout semble compatible ; en cas de souci, tapez /lyorune erreurs."]:format(tostring(interface), Z.testedInterface))
	end
	Z.db.lastInterface = interface
	return true
end

function Z:Diagnose()
	local missing = Z:MissingAPI()
	Z:Print(Z.L["jeu %s, Lyorune %s testé pour l'interface %s."]:format((GameVersion()), Z.version, Z.testedInterface))
	if #missing == 0 then
		Z:Print(Z.L["compatibilité : toutes les fonctions nécessaires sont présentes."])
	else
		Z:Print(Z.L["compatibilité : fonctions manquantes : %s"]:format(table.concat(missing, ", ")))
	end
	local optional = Z:MissingAPI(Z.optionalAPI)
	if #optional > 0 then
		Z:Print(Z.L["fonctions facultatives absentes (la fonction de Lyorune qui s'en sert reste éteinte) : %s"]:format(table.concat(optional, ", ")))
	end
	if Z.header then Z:DiagnoseFrames() end
	-- Infobulles des icônes (étape 38) : le jeu rend-il le mouvement de la souris à la case ? (Containers.lua, Hover)
	if Z.db.auraTooltips ~= "NO" and Z.HasAuraBoxes() then
		local accepted = Z.auraPropagation
		local L = Z.L
		Z:Print(accepted and L["infobulles des icônes : acceptées par le jeu, le clic et les touches au survol passent à la case."]
			or accepted == false and L["infobulles des icônes : refusées par le jeu, les icônes restent muettes (clic-soin et touches au survol intacts)."]
			or L["infobulles des icônes : aucune icône encore posée sur une case."])
		if Z.auraTipRefused then
			Z:Print(L["infobulle de la grande icône : refusée par le jeu, la grande icône reste muette."])
		end
	end
	Z:Print(Z.L["%d erreur(s) dans le journal (/lyorune erreurs)."]:format(Z.ErrorCount()))
end

-- Les vraies erreurs du journal (les diagnostics n'en sont pas) : leur nombre, et la plus récente
function Z.ErrorCount()
	local count, latest = 0, nil
	for _, entry in ipairs(Z.db.errors or {}) do
		if not entry.diagnostic then count = count + 1 latest = latest or entry end
	end
	return count, latest
end
function Z.LastError()
	return select(2, Z.ErrorCount())
end

-- Vide le journal, et oublie la première erreur de la session : /lyorune bug ne la signale plus
function Z:ClearLog()
	Z.db.errors = {}
	Z.firstError = nil
end

----------------------------------------------------------------------------------------------------
-- Fenêtre du journal : texte à sélectionner et copier
----------------------------------------------------------------------------------------------------
local window

function Z:ShowLog()
	local UI = Z.UI
	if not window then
		window = UI.Window("LyoruneLog", Z.L["Journal d'erreurs"], 660, 440)
		window.beside = true -- à côté des options, jamais dessous ni par-dessus
		window:SetFrameStrata("FULLSCREEN_DIALOG")
		tinsert(UISpecialFrames, "LyoruneLog")

		local scroll = CreateFrame("ScrollFrame", nil, window)
		scroll:SetPoint("TOPLEFT", 14, -44)
		scroll:SetPoint("BOTTOMRIGHT", -14, 50)
		scroll.bg = UI.Paint(UI.Tex(scroll, "BACKGROUND"), "panel")
		scroll.bg:SetAllPoints()
		UI.Field(scroll, scroll.bg) -- zone de texte habillée selon le thème
		scroll:EnableMouseWheel(true)
		scroll:SetScript("OnMouseWheel", function(self, delta)
			local position = self:GetVerticalScroll() - delta * 60
			self:SetVerticalScroll(math.max(0, math.min(position, self:GetVerticalScrollRange())))
		end)

		local edit = CreateFrame("EditBox", nil, scroll)
		edit:SetMultiLine(true)
		edit:SetAutoFocus(false)
		edit:SetFont(UI.Font(), 11, "")
		UI.Paint(edit, "text") -- sans couleur, le jeu écrit en blanc pur
		edit:SetWidth(620)
		edit:SetTextInsets(6, 6, 6, 6)
		edit:SetScript("OnEscapePressed", edit.ClearFocus)
		scroll:SetScrollChild(edit)
		window.edit, window.scroll = edit, scroll

		-- Nouveau texte : lu depuis le haut (le texte raccourci ne laisse pas une zone vide à l'écran)
		function window.Fill()
			edit:SetText(Z:LogText())
			scroll:SetVerticalScroll(0)
		end

		local select = UI.Button(window, Z.L["Tout sélectionner"], 140, 24, function()
			edit:SetFocus()
			edit:HighlightText()
		end)
		select:SetPoint("BOTTOMLEFT", 14, 14)
		select.label:SetJustifyH("CENTER")
		-- Toutes les erreurs gardées d'un coup, sans retour possible : un second clic confirme (Options.lua)
		local clear = Z.ArmedButton(window, "Vider le journal", "Confirmer", 130, function()
			Z:ClearLog()
			window.Fill()
		end)
		clear:SetPoint("LEFT", select, "RIGHT", 6, 0)
		window:HookScript("OnHide", clear.Disarm)
		window.clear = clear
		-- Accrochée aussi au bord droit : sur deux lignes plutôt que hors de la fenêtre
		local hint = UI.Label(window, 11, nil, "dim")
		hint:SetPoint("LEFT", clear, "RIGHT", 12, 0)
		hint:SetPoint("RIGHT", window, "BOTTOMRIGHT", -14, 26) -- même hauteur que le milieu du bouton
		hint:SetJustifyH("LEFT")
		hint:SetMaxLines(2)
		hint:SetText(Z.L["Ctrl+C pour copier, puis collez le texte à la personne qui vous aide."])
		window.hint = hint
	end
	-- Rappelée alors qu'elle est ouverte : elle relit le journal et passe devant
	window.Fill()
	UI.Reopen(window)
	Z.UI.Front(window)
end
