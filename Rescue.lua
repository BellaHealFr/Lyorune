-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Rescue.lua : sauvetage prêt (chapitre Vie et portée, 1.75.0, réglage « rescue », éteint au départ).
--   En combat, quand un joueur passe sous le seuil de vie basse (« lowHealthAt », celui de la barre rouge, qu'elle
--   soit allumée ou non) et que mon sort d'urgence est prêt, son icône paraît au centre de sa case. En recharge :
--   rien, pas de fausse promesse.
--   Rien n'est comparé : la vie est secrète en combat. L'icône prend l'opacité de la courbe de vie basse du jeu
--   (Frames.lua, UpdateLow, comme la barre rouge) ; elle n'est montrée que si le sort ne recharge pas
--   (Z.SpellCooling : isActive et isOnGCD, jamais secrets d'après la documentation du jeu ; secrets quand même, ou
--   fonction absente : rien de montré). La recharge globale ne compte pas.
--   Mon sort d'urgence : celui choisi parmi les sorts de ma classe que je connais (Z.rescueSpells, Data.lua), sinon le
--   premier. Suivi par son nom : le jeu prend le rang que je connais (le nom est un « SpellIdentifier »).
--   Écoute de SPELL_UPDATE_COOLDOWN et SPELLS_CHANGED seulement avec le réglage. Le jeu ne prévient pas toujours à la
--   fin d'une recharge : le passage de la portée la revoit en combat (2 fois par seconde, Frames.lua). Aucune boucle de
--   plus. Les cases ne sont redessinées que quand la réponse change.

local _, Z = ...

local current -- mon sort d'urgence : { id, name, icon } (Choose), nil sans réglage ou sans sort connu
local ready = false -- prêt ? (Z.CheckRescue)
local events
local known = 0 -- nombre de sorts d'urgence connus (la page des options suit quand il change)

-- Sorts d'urgence de ma classe, dans l'ordre de Z.rescueSpells : { { id, nom } } (les vignettes des options, celles
-- des sorts inconnus pâlies) ; known : seulement ceux que je connais
function Z.RescueChoices(known)
	local list = {}
	for _, id in ipairs(Z.rescueSpells[Z.class or ""] or {}) do
		local name = Z.SpellName(id)
		if name and (not known or Z.Knows(id)) then list[#list + 1] = { id, name } end
	end
	return list
end

-- Mon sort d'urgence : le numéro et le nom de celui choisi s'il est de ma classe et connu, sinon du premier que je
-- connais ; rien sans aucun
function Z.RescueSpell()
	local list = Z.RescueChoices(true)
	for _, choice in ipairs(list) do
		if choice[1] == Z.db.rescueSpell then return choice[1], choice[2] end
	end
	if list[1] then return list[1][1], list[1][2] end
end

local function Choose()
	local id, name = nil, nil
	if Z.db.rescue then id, name = Z.RescueSpell() end
	known = #Z.RescueChoices(true)
	current = id and { id = id, name = name, icon = Z.SpellIcon(id) } or nil
end

-- Image de mon sort d'urgence (icône des cases, Auras.lua), nil sans sort
function Z.RescueTexture()
	return current and current.icon
end

function Z.RescueReady()
	return ready
end

-- Relit si mon sort est prêt. Les cases suivent quand la réponse change, ou toujours avec force (nouvelle image).
-- quiet : pas de dessin, le passage qui appelle redessine les cases lui-même.
-- (une réponse vide du jeu, par le nom puis par le numéro, n'est jamais « prêt » : pas de fausse promesse)
function Z.CheckRescue(quiet, force)
	local now = false
	if current and C_Spell.GetSpellCooldown then
		local spell = C_Spell.GetSpellCooldown(current.name) and current.name
			or C_Spell.GetSpellCooldown(current.id) and current.id
		now = spell and Z.SpellCooling(spell) == false or false
	end
	if now == ready and not force then return end
	ready = now
	if not quiet and Z.RedrawRescue then Z.RedrawRescue() end
end

-- Écoute : le grimoire tant que le réglage est allumé (un sort appris plus tard), les recharges avec un sort connu
local function Listen()
	local wanted = { SPELLS_CHANGED = Z.db.rescue and true or false, SPELL_UPDATE_COOLDOWN = current ~= nil }
	if not events then
		if not wanted.SPELLS_CHANGED then return end
		events = CreateFrame("Frame")
		events:SetScript("OnEvent", function(_, event)
			Z:Try("sauvetage prêt", function()
				local force = false
				if event == "SPELLS_CHANGED" then -- sort appris, rang monté, grimoire relu : le sort et son image aussi
					local before, count = Z.RescueTexture(), known
					Choose()
					Listen()
					force = Z.RescueTexture() ~= before
					-- sort appris, options ouvertes : la vignette s'éclaire, la note « aucun sort » s'en va
					if known ~= count and Z.RefreshOptionPages then Z.RefreshOptionPages() end
				end
				Z.CheckRescue(false, force)
			end)
		end)
	end
	for event, on in pairs(wanted) do
		if on then events:RegisterEvent(event) else events:UnregisterEvent(event) end
	end
end

-- Réglage, classe ou grimoire changés (Z:Refresh, avant le passage sur les cases : quiet)
function Z:RefreshRescue(quiet)
	Choose()
	Listen()
	Z.CheckRescue(quiet, not quiet)
end
