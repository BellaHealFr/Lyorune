-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - TalentCode.lua : lire un code de build du site (format commun LyoruneT1).
--   LyoruneT1;CLASSE;VERSION;DRAPEAU;SEGMENTS;SOMME
--   VERSION : numéro des arbres du site pour cette classe, 1 à 6 chiffres. DRAPEAU : O la suite est un ordre, N non.
--   SEGMENTS : collés, 5 caractères chacun en base 36, 4 pour le numéro du talent et 1 pour ses points.
--   SOMME : Adler-32 de tout ce qui précède, dernier « ; » compris, 8 chiffres hexadécimaux.
-- Strict : le moindre écart est refusé, jamais réparé, et rien n'est exécuté. Les mêmes exemples servent au site et à
-- l'addon (tests/codes-talents.json) : ne pas changer une règle ici sans la changer là-bas.
-- La case où l'on colle le code retire elle-même les espaces autour (Z.Trim) : ici, ils sont refusés.

local _, Z = ...

local PREFIX, MAX_LENGTH, SEGMENT = "LyoruneT1;", 320, 5

-- Adler-32, en deux moitiés : %x ne sait pas écrire partout un nombre de plus de 31 bits
local function Checksum(text)
	local a, b = 1, 0
	for i = 1, #text do
		a = (a + text:byte(i)) % 65521
		b = (b + a) % 65521
	end
	return ("%04x%04x"):format(b, a)
end

-- Rangée ouverte et talent exigé, segment par segment. have : les points comptés (ceux d'avant pour un ordre, tous sinon).
local function Open(nodes, step, have)
	local talent, above = nodes[step.node], 0
	for node, points in pairs(have) do
		local other = nodes[node]
		if other[3] == talent[3] and other[4] < talent[4] then above = above + points end
	end
	return above >= talent[5], not talent[7] or (have[talent[7]] or 0) >= nodes[talent[7]][2]
end

-- Rend le build ({ class, version, known = version connue de ce Lyorune, ordered, { node, spell, points }, ... }, celui
-- que Z.ApplyTalents attend), ou rien, puis la raison et le segment en cause :
--   length, prefix, shape, sum, class, talent, points, order, tier, required, healing (contrôlées dans cet ordre).
-- Une version inconnue n'est pas un refus : le joueur est prévenu, et le jeu tranche talent par talent.
function Z.DecodeBuild(code)
	if type(code) ~= "string" or Z.IsSecret(code) then return nil, "shape" end
	if #code > MAX_LENGTH then return nil, "length" end
	if code:sub(1, #PREFIX) ~= PREFIX then return nil, "prefix" end
	local class, version, flag, segments, sum = code:match("^LyoruneT1;([A-Z]+);([1-9]%d*);([NO]);([0-9a-z]+);([0-9a-f]+)$")
	if not class or #version > 6 or #segments % SEGMENT ~= 0 or #sum ~= 8 then return nil, "shape" end
	if Checksum(code:sub(1, -9)) ~= sum then return nil, "sum" end
	local tree = Z.healTrees[class]
	if not tree then return nil, "class" end

	local nodes = tree.nodes
	local build = { class = class, version = tonumber(version), ordered = flag == "O" }
	build.known = build.version == tree.version
	for i = 1, #segments, SEGMENT do
		local node, points = tonumber(segments:sub(i, i + 3), 36), tonumber(segments:sub(i + 4, i + 4), 36)
		local step = { node = node, spell = nodes[node] and nodes[node][1], points = points }
		if not step.spell then return nil, "talent", step end
		build[#build + 1] = step
	end

	local all, total = {}, 0
	for _, step in ipairs(build) do
		all[step.node] = (all[step.node] or 0) + step.points
		total = total + step.points
		if step.points < 1 or all[step.node] > nodes[step.node][2] or total > tree.points then return nil, "points", step end
	end
	for i = 2, #build do
		local before, now = build[i - 1].node, build[i].node
		if before == now or not build.ordered and before > now then return nil, "order", build[i] end
	end

	local have, shut = build.ordered and {} or all, nil
	for _, step in ipairs(build) do
		local row, needed = Open(nodes, step, have)
		if not row then return nil, "tier", step end
		if not needed then shut = shut or step end -- dit seulement si toutes les rangées sont bonnes
		if build.ordered then have[step.node] = (have[step.node] or 0) + step.points end
	end
	if shut then return nil, "required", shut end

	-- Build de soin : aucune branche n'a plus de points qu'une branche de soin (à égalité, c'en est un)
	local branches, heal, other = {}, 0, 0
	for node, points in pairs(all) do
		local group = nodes[node][3]
		branches[group] = (branches[group] or 0) + points
	end
	for group, points in pairs(branches) do
		if Z.talentTrees[group] == "HEALER" then heal = math.max(heal, points) else other = math.max(other, points) end
	end
	if heal < other then return nil, "healing" end
	return build
end
