-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - TalentTexts.lua : descriptions de talents que le jeu donne en anglais à des joueurs d'une autre langue (C107).
-- Un correctif du serveur du 23 décembre 2026 (numéro 112864) a mis en anglais cinq talents de soin, en français, allemand et espagnol.
-- Une ligne n'est remplacée que si elle est, mot pour mot, la phrase anglaise ci-dessous ; les nombres restent ceux du jeu. Le jour où le jeu
-- donne la bonne langue, ou change le talent, rien n'est reconnu et rien n'est touché : ce fichier pourra alors être retiré.

local Z = Lyorune

-- Par sort : la phrase anglaise, puis la nôtre dans chaque langue du jeu ; %s : un nombre donné par le jeu, dans le même ordre
local TEXTS = {
	[14913] = { "Gives your spells a %s% chance to not lose casting time when you take damage.",
		frFR = "Vos sorts ont %s % de chances de ne pas perdre de temps d'incantation quand vous subissez des dégâts.",
		deDE = "Eure Zauber haben eine Chance von %s %, keine Zauberzeit zu verlieren, wenn Ihr Schaden erleidet.",
		esES = "Tus hechizos tienen un %s % de probabilidad de no perder tiempo de lanzamiento cuando recibes daño." },
	[16181] = { "Gives your healing spells a %s% chance to not lose casting time when you take damage.",
		frFR = "Vos sorts de soins ont %s % de chances de ne pas perdre de temps d'incantation quand vous subissez des dégâts.",
		deDE = "Eure Heilzauber haben eine Chance von %s %, keine Zauberzeit zu verlieren, wenn Ihr Schaden erleidet.",
		esES = "Tus hechizos de sanación tienen un %s % de probabilidad de no perder tiempo de lanzamiento cuando recibes daño." },
	[17063] = { "Gives your Arcane and Nature spells a %s% chance to not lose casting time when you take damage.",
		frFR = "Vos sorts des Arcanes et de Nature ont %s % de chances de ne pas perdre de temps d'incantation quand vous subissez des dégâts.",
		deDE = "Eure Arkan- und Naturzauber haben eine Chance von %s %, keine Zauberzeit zu verlieren, wenn Ihr Schaden erleidet.",
		esES = "Tus hechizos Arcanos y de Naturaleza tienen un %s % de probabilidad de no perder tiempo de lanzamiento cuando recibes daño." },
	[20177] = { "Gives you a %s% chance after Blocking and a %s% chance after receiving a non-periodic critical strike to gain an extra attack. Stores up to %s extra attacks. Cannot occur from Blocks more than once every %s sec.",
		frFR = "Vous avez %s % de chances après un blocage, et %s % de chances après un coup critique non périodique reçu, de gagner une attaque supplémentaire. Jusqu'à %s attaques peuvent être gardées. Un blocage ne peut en donner qu'une toutes les %s s.",
		deDE = "Ihr habt nach dem Blocken eine Chance von %s % und nach einem erlittenen, nicht regelmäßigen kritischen Treffer eine Chance von %s %, einen zusätzlichen Angriff zu erhalten. Bis zu %s zusätzliche Angriffe werden gespeichert. Durch Blocken höchstens einmal alle %s Sek.",
		esES = "Tienes un %s % de probabilidad tras bloquear y un %s % tras recibir un golpe crítico no periódico de obtener un ataque adicional. Acumula hasta %s ataques adicionales. Al bloquear, solo puede ocurrir una vez cada %s s." },
	[1309969] = { "Your Smite and Penance spells deal %s% increased damage to targets afflicted with your Holy Fire or Shadow Word: Pain.",
		frFR = "Châtiment et Pénitence infligent %s % de dégâts supplémentaires aux cibles touchées par vos sorts Flammes sacrées ou Mot de l'ombre : Douleur.",
		deDE = "Heilige Pein und Sühne verursachen %s % mehr Schaden an Zielen, die von Eurem Heiligen Feuer oder Schattenwort: Schmerz betroffen sind.",
		esES = "Punición y Penitencia infligen un %s % más de daño a los objetivos afectados por tu Fuego Sagrado o Palabra de las Sombras: dolor." },
}
Z.talentTexts = TEXTS

-- La phrase anglaise devient un motif : tout est lu tel quel, sauf les nombres
local function Pattern(text)
	return "^" .. text:gsub("%%s", "\1"):gsub("%p", "%%%0"):gsub("\1", "(%%d[%%d.,]*)") .. "%s*$"
end

-- Notre phrase pour cette ligne de l'infobulle de ce sort, ou rien
function Z.TalentText(spell, line)
	local texts, game = TEXTS[spell], GetLocale()
	local mine = texts and texts[game == "esMX" and "esES" or game]
	if not mine or type(line) ~= "string" or Z.IsSecret(line) then return end
	local numbers = { line:match(Pattern(texts[1])) }
	if not numbers[1] then return end
	local i = 0
	return (mine:gsub("%%s", function()
		i = i + 1
		return game == "esMX" and numbers[i] or (numbers[i]:gsub("%.", ","))
	end))
end

-- L'infobulle du jeu vient d'être remplie avec ce sort
function Z.FixTalentTip(tip, spell)
	if not TEXTS[spell] then return end
	for i = 2, tip:NumLines() do -- (la première ligne est le nom)
		local line = _G[tip:GetName() .. "TextLeft" .. i]
		local text = line and Z.TalentText(spell, line:GetText())
		if text then line:SetText(text) return end
	end
end
