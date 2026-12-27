-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Comm.lua : messages invisibles entre joueurs qui utilisent Lyorune (synchronisation, #29).
--   1. Version : chacun annonce sa version au groupe. On sait ainsi qui a Lyorune (/lyorune groupe), et si un
--      membre a une version plus récente, Lyorune le signale.
--   2. Configuration : envoyer sa configuration à un joueur précis, qui choisit de l'accepter ou non.
--   3. Qui relève qui : quand je commence une résurrection, le groupe le sait. Le nom du soigneur s'affiche sur
--      la case du mort, chez tous ceux qui ont Lyorune : deux soigneurs ne relèvent plus le même joueur.
--   4. Répartition entre soigneurs : le chef ou un assistant l'envoie avant le combat (Assign.lua).
--   5. Qui buffe qui : les paladins s'annoncent leurs bénédictions, le chef répartit les buffs (BuffAssign.lua).
--   6. Recharges du groupe : chacun annonce ses gros sorts, lancés puis prêts (GroupCooldowns.lua).
-- Un interrupteur général coupe tout ; chaque fonction a aussi sa case (onglet Profils). Rien n'est appliqué
-- sans accord. Pendant un combat de boss, le jeu bloque ces messages : la synchronisation attend la fin.
--
-- Messages (préfixe « Lyorune ») :
--   V:1.17.0          ma version               C:id:n:total:morceau   un morceau de configuration
--   R:Nom-Royaume     je relève ce joueur      R:-  j'arrête          R:+  sort réussi, il doit accepter
--   A:...             une part de la répartition entre soigneurs (format dans Assign.lua)
--   P:... et B:...    bénédictions annoncées, répartition des buffs (formats dans BuffAssign.lua)
--   K:...             recharges des gros sorts (format dans GroupCooldowns.lua)
--   T:H, T:D, T:T, T:- mon rôle tiré des talents (druide, format dans Roles.lua)
-- Préfixe « LibSpec », écouté seulement, jamais employé pour envoyer : la spécialisation que d'autres addons de groupe
--   annoncent déjà entre eux (format dans Roles.lua).

local _, Z = ...
local issecret = Z.IsSecret

local PREFIX = "Lyorune"
local SPEC_PREFIX = "LibSpec" -- spécialisations annoncées par d'autres addons : lues, rien n'est envoyé
local GROUP_CHANNELS = { PARTY = true, RAID = true, INSTANCE_CHAT = true }
local CHUNK = 200             -- taille d'un morceau de configuration (un message d'addon est limité à 255 caractères)
local MAX_CHUNKS = 40         -- morceaux d'une configuration, au plus : au-delà, le destinataire ne prend rien
local TIMEOUT = 60            -- un envoi incomplet est oublié au bout de 60 secondes (40 morceaux au rythme du jeu : 30 s)
local CONFIG_LIFE = 55        -- un envoi de configuration pas fini 55 secondes après son premier morceau est abandonné
local PARTS_LIFE = 25         -- même chose pour une répartition (le destinataire attend 30 secondes)
local SLOW_GAP = 1.5          -- freiné : un morceau toutes les 1,5 seconde (le jeu en rend un par seconde, le reste
                              -- sert aux messages courts : résurrections, recharges, bénédictions)
local PER_SENDER = 60         -- une proposition par joueur et par minute, au plus
local ACCEPT_DELAY = 2        -- le bouton Importer s'active après 2 secondes : pas d'accord donné par mégarde
local REPLY_DELAY = 10        -- je réponds à un nouveau venu au plus une fois toutes les 10 secondes
local FLOOD, FLOOD_WINDOW, FLOOD_PAUSE = 50, 10, 30 -- plus de 50 messages en 10 s : expéditeur ignoré 30 s
local RES_CAST, RES_DONE = 15, 60 -- affichage d'une résurrection : pendant le sort, puis pendant l'attente de l'accord
local MAX_ENTRIES = 80        -- aucune liste en mémoire ne dépasse cette taille

local incoming = {}           -- configurations en cours de réception, par expéditeur
local lastOffer = {}          -- heure de la dernière proposition de chaque joueur
local newerVotes = {}         -- version plus récente annoncée -> joueurs qui l'ont annoncée
local members = {}            -- joueurs du groupe qui ont Lyorune : clé du nom -> { name, version }
local traffic, trafficSize = {}, 0 -- débit de chaque expéditeur
local rezzers, rezzerCount = {}, 0 -- clé du nom du mort -> { by = soigneur (nom court), from = clé du soigneur, ends, done }
local myRes                   -- ma résurrection en cours : { guid } (identifiant du sort lancé)
local newerSeen, lastAnnounce, lastReply = false, -60, -REPLY_DELAY
local prompt

local function Enabled() return Z.db.syncEnabled end

-- Le jeu bloque les messages d'addon pendant un combat de boss ou un match JcJ
local function Lockdown()
	return (C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()) and true or false
end
Z.CommLockdown = Lockdown

-- Envoi d'un message. Le jeu rend un code (Enum.SendAddonMessageResult : 0 réussi, 3 et 8 freiné, 11 bloqué) ;
-- un client plus ancien rendait vrai ou rien. Un envoi freiné ou bloqué compte comme raté ; le second résultat
-- dit si le message a seulement été freiné (il peut repartir un peu plus tard).
local function Send(text, channel, target)
	if Lockdown() then return false end
	local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel, target)
	if not ok then return false end
	return result == nil or result == true or result == 0, result == 3 or result == 8
end

-- Groupe trouvé par l'outil de recherche (donjon, raid) : le canal d'instance ; sinon le groupe ou le raid.
-- Sert aussi aux annonces (Alerts.lua) : « PARTY » est refusé en silence dans un groupe d'instance.
local function GroupChannel()
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME) then
		return "INSTANCE_CHAT"
	end
	return IsInRaid() and "RAID" or "PARTY"
end
Z.GroupChannel = GroupChannel

local function SendGroup(text)
	if not IsInGroup() then return false end
	return Send(text, GroupChannel())
end
Z.CommSend = Send
Z.CommSendGroup = SendGroup

-- File des envois en plusieurs morceaux (répartitions, configuration). Le jeu accepte quelques messages d'un coup
-- par préfixe, puis un par seconde (10 par défaut, réglable par le serveur) : la file envoie tant que le jeu
-- accepte puis, dès qu'il freine, un morceau toutes les 1,5 seconde jusqu'à ce qu'elle soit vide. Pas de boucle
-- permanente : une minuterie seulement pendant l'attente. Un envoi de même nature vers le même destinataire
-- remplace celui qui attend encore. Un envoi pas fini à temps est abandonné (le destinataire aurait oublié les
-- premiers morceaux) : la durée compte depuis son premier morceau, et l'attente dans la file au plus autant.
local queue, waiting, slow = {}, false, false

local function Flush()
	waiting = false
	local sent = 0
	while queue[1] do
		local job = queue[1]
		if slow and sent > 0 then break end -- freiné : un seul morceau à chaque fois
		local ok, throttled
		if GetTime() <= job.deadline and (job.target or IsInGroup()) then
			ok, throttled = Send(job.texts[job.index], job.target and "WHISPER" or GroupChannel(), job.target)
		end
		if ok then
			sent = sent + 1
			if job.index == 1 then job.deadline = GetTime() + job.life end
			job.index = job.index + 1
			if job.index > #job.texts then table.remove(queue, 1) end
		elseif throttled then
			slow = true
			break
		else -- trop tard, bloqué, hors du groupe, joueur introuvable : rien ne sert de réessayer
			table.remove(queue, 1)
			job.dropped = true
			if job.failed then job.failed() end
		end
	end
	if queue[1] then
		waiting = true
		C_Timer.After(SLOW_GAP, Flush)
	else
		slow = false
	end
end

-- texts : les morceaux, dans l'ordre ; target : le joueur (chuchotement) ou rien (le groupe) ; life : secondes
-- pour tout envoyer ; failed : appelée si l'envoi échoue plus tard (un refus immédiat est rendu par faux).
local function Queue(kind, texts, target, life, failed)
	if #texts == 0 then return true end
	local job = { kind = kind, texts = texts, target = target, index = 1, life = life, deadline = GetTime() + 2 * life }
	local placed
	for i, other in ipairs(queue) do
		if other.kind == kind and other.target == target then queue[i], placed = job, true break end
	end
	if not placed then
		if #queue >= MAX_ENTRIES then return false end
		queue[#queue + 1] = job
	end
	if not waiting then Flush() end
	if job.dropped then return false end
	job.failed = failed
	return true
end

-- Oublie les envois d'une nature encore en file (répartition effacée, groupe quitté)
local function Cancel(kind)
	for i = #queue, 1, -1 do
		if queue[i].kind == kind then table.remove(queue, i) end
	end
end
Z.CommCancel = Cancel

local function GroupFailed()
	Z:Print(Z.L["Envoi impossible pour le moment (combat ou messages freinés par le jeu). Réessayez dans un instant."])
end

-- Les parts d'une répartition (Assign.lua, BuffAssign.lua), à un joueur ou au groupe. Échec plus tard : le
-- joueur la recevra dès que le jeu le permet (pending), au groupe on le dit.
function Z.CommSendParts(kind, texts, target, pending)
	return Queue(kind, texts, target, PARTS_LIFE, target and function() pending[target] = true end or GroupFailed)
end

-- Effacement d'une répartition : les parts encore en file arriveraient après lui, elles sont oubliées
function Z.CommClear(kind, text)
	Cancel(kind)
	return Queue(kind, { text }, nil, PARTS_LIFE, GroupFailed)
end

-- Nom complet « Nom-Royaume » (le jeu omet mon royaume), puis clé de comparaison sans espace ni apostrophe
local function Full(name)
	if name:find("-", 1, true) then return name end
	local realm = GetNormalizedRealmName and GetNormalizedRealmName()
	return realm and (name .. "-" .. realm) or name
end
local function Key(name) return (Full(name):gsub("[ \t\r\n']", "")) end
local function Short(name) return name:match("^[^-]+") or name end
Z.CommKey = Key
Z.CommShort = Short

local function GroupUnits()
	local units = {}
	if IsInRaid() then
		for i = 1, 40 do units[#units + 1] = "raid" .. i end
	elseif IsInGroup() then
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	return units
end

-- Le nom de chaque membre du groupe (sauf moi), par clé
local function GroupKeys()
	local keys = {}
	for _, unit in ipairs(GroupUnits()) do
		local name = UnitExists(unit) and GetUnitName(unit, true)
		if name and not issecret(name) then keys[Key(name)] = name end
	end
	return keys
end

Z.CommGroupKeys = GroupKeys -- (Roles.lua : oublier les rôles des joueurs partis)

-- L'unité d'un membre du groupe (sauf moi) par clé de nom, ou nil : arrêt au premier trouvé, sans construire
-- la liste de tout le groupe (aussi pour Assign.lua, BuffAssign.lua et GroupCooldowns.lua)
local function GroupUnit(key)
	local raid = IsInRaid()
	if not raid and not IsInGroup() then return nil end
	local prefix = raid and "raid" or "party"
	for i = 1, raid and 40 or 4 do
		local unit = prefix .. i
		local name = UnitExists(unit) and GetUnitName(unit, true)
		if name and not issecret(name) and Key(name) == key then return unit end
	end
end
Z.CommGroupUnit = GroupUnit

local function InGroup(sender)
	return GroupUnit(Key(sender)) ~= nil
end

-- Ma clé, tirée du même nom que celui des autres unités (GetUnitName) : sur WoW Forever, UnitName("player") rend le
-- nom de famille à part, et la clé du prénom seul ne ressemblait ni à celle de mes cases ni à celle de mes messages.
-- Gardée tant que ce nom ne change pas (juste après la connexion, le nom de famille ou le royaume peut manquer).
local myName, myKey
local function MyKey()
	local name = GetUnitName("player", true)
	if not name or issecret(name) then name = myName or UnitName("player") end
	if name ~= myName or not myKey:find("-", 1, true) then myName, myKey = name, Key(name) end
	return myKey
end
Z.CommMyKey = MyKey -- (aussi pour Assign.lua, BuffAssign.lua, GroupCooldowns.lua et Roles.lua)

-- La clé du nom de cette unité, ou nil : nom secret, ou familier (il peut porter le nom d'un joueur)
local function UnitKey(unit)
	if unit == "player" then return MyKey() end
	local name = not unit:find("pet", 1, true) and GetUnitName(unit, true)
	if name and not issecret(name) then return Key(name) end
end

-- Ces deux unités sont-elles le même joueur ? UnitIsUnit peut répondre une valeur secrète en instance : le même mot
-- d'unité d'abord, puis l'identifiant, puis UnitIsUnit, puis le nom, chacun seulement s'il se lit. Vrai, faux, ou nil
-- quand rien ne se lit.
function Z.SameUnit(a, b)
	if not a or not b then return false end
	if a == b then return true end
	local okA, guidA = pcall(UnitGUID, a)
	local okB, guidB = pcall(UnitGUID, b)
	if okA and okB and not issecret(guidA) and not issecret(guidB) and guidA and guidB then return guidA == guidB end
	local same = UnitIsUnit(a, b)
	if not issecret(same) and same ~= nil then return same and true or false end -- (nil : mots d'unité que le jeu ne compare pas)
	local keyA = UnitKey(a)
	local keyB = keyA and UnitKey(b)
	if keyB then return keyA == keyB end
	return nil
end
-- Est-ce moi ? La seule façon de le demander dans Lyorune
function Z.IsMe(unit) return Z.SameUnit(unit, "player") end

-- Débit : un expéditeur qui envoie trop de messages est ignoré un moment. La table ne grossit pas sans fin.
local function Flooding(sender, now)
	local t = traffic[sender]
	if not t then
		if trafficSize >= MAX_ENTRIES * 2 then wipe(traffic) trafficSize = 0 end
		t = { start = now, count = 0, muted = 0 }
		traffic[sender], trafficSize = t, trafficSize + 1
	end
	if now < t.muted then return true end
	if now - t.start > FLOOD_WINDOW then t.start, t.count = now, 0 end
	t.count = t.count + 1
	if t.count > FLOOD then
		t.muted = now + FLOOD_PAUSE
		return true
	end
	return false
end

local VersionNumber = Z.VersionNumber -- Core.lua

-- Une version annoncée par un autre joueur : format exact, et au plus une version majeure d'écart avec la mienne.
-- « V:99.0 » envoyé par un plaisantin ne fait donc rien croire.
local function Plausible(version)
	local major, minor, patch = version:match("^(%d+)%.(%d+)%.(%d+)$")
	if not major or #minor > 2 or #patch > 2 then return false end
	local mine = tonumber(Z.version:match("^(%d+)")) or 0
	return tonumber(major) <= mine + 1
end

local function AnnounceVersion()
	if not Enabled() or not IsInGroup() or GetTime() - lastAnnounce < 60 then return end
	lastAnnounce, lastReply = GetTime(), GetTime()
	SendGroup("V:" .. Z.version)
	if Z.AnnounceTalentRole then Z.AnnounceTalentRole(true) end -- mon rôle tiré des talents (Roles.lua)
end

----------------------------------------------------------------------------------------------------
-- Joueurs du groupe qui ont Lyorune
----------------------------------------------------------------------------------------------------
-- Liste triée { name, version }, moi en premier (avec ma clé, nom de famille compris). Seuls les joueurs encore dans le groupe y figurent.
function Z:SyncMembers()
	local list = { { name = UnitName("player"), key = MyKey(), version = Z.version } }
	local present = GroupKeys()
	local others = {}
	for key, entry in pairs(members) do
		if present[key] then others[#others + 1] = entry else members[key] = nil end
	end
	table.sort(others, function(a, b) return a.name < b.name end)
	for _, entry in ipairs(others) do list[#list + 1] = entry end
	return list
end

function Z:PrintSyncMembers()
	local L = Z.L
	if not Enabled() then return Z:Print(L["la synchronisation entre joueurs est coupée (chapitre Profils et partage)."]) end
	if not IsInGroup() then return Z:Print(L["vous n'êtes pas en groupe."]) end
	local parts = {}
	for _, entry in ipairs(Z:SyncMembers()) do parts[#parts + 1] = Short(entry.name) .. " (" .. entry.version .. ")" end
	Z:Print((L["avec Lyorune dans le groupe : %s."]):format(table.concat(parts, ", ")))
end

----------------------------------------------------------------------------------------------------
-- Qui relève qui
----------------------------------------------------------------------------------------------------
local function RefreshCells()
	if Z.RefreshResBy then Z.RefreshResBy() end
end

local function ExpireLater(delay)
	C_Timer.After(delay + 0.1, RefreshCells)
end

-- La résurrection notée pour ce joueur, encore valable, ou nil
local function EntryFor(unit)
	if rezzerCount == 0 then return nil end
	local name = GetUnitName(unit, true)
	if not name or issecret(name) then return nil end
	local entry = rezzers[Key(name)]
	if entry and GetTime() < entry.ends then return entry end
end

-- Le nom (court) du soigneur qui relève ce joueur, ou nil
function Z.ResBy(unit)
	if not (Z.db.syncEnabled and Z.db.resSync) then return nil end
	local entry = EntryFor(unit)
	return entry and entry.by
end

-- Une résurrection est-elle en train d'être lancée sur ce joueur (icône du centre, C45) ? La mienne toujours :
-- sur WoW Forever, UnitHasIncomingResurrection reste faux pendant le sort. Celles des autres soigneurs seulement
-- avec la synchronisation. Finie (le joueur décide d'accepter) : plus d'icône, le nom du soigneur reste.
function Z.ResComing(unit)
	local entry = EntryFor(unit)
	if not entry or entry.done then return false end
	return entry.from == MyKey() or (Z.db.syncEnabled and Z.db.resSync) or false
end

-- Résurrection reçue (étape 37) : la fin de l'attente de l'accord du joueur et sa durée, ou nil. La mienne
-- toujours, celles des autres soigneurs seulement avec la synchronisation (même règle que ResComing).
function Z.ResOffer(unit)
	local entry = EntryFor(unit)
	if not (entry and entry.done) then return nil end
	if entry.from == MyKey() or (Z.db.syncEnabled and Z.db.resSync) then
		return entry.ends, RES_DONE
	end
end

-- Le joueur est debout : son entrée ne sert plus (s'il retombe, l'ancien nom ne doit pas revenir)
function Z.ClearResFor(unit)
	if rezzerCount == 0 then return end
	local name = GetUnitName(unit, true)
	if not name or issecret(name) then return end
	local key = Key(name)
	if rezzers[key] then rezzers[key], rezzerCount = nil, rezzerCount - 1 end
end

-- Les résurrections en cours d'un soigneur : arrêtées (« - ») ou réussies (« + »). Une résurrection réussie
-- reste affichée pendant que le joueur relevé décide d'accepter. quiet : les cases seront relues juste après.
local function EndRes(from, success, quiet)
	local now = GetTime()
	for key, entry in pairs(rezzers) do
		if entry.from == from and not entry.done then
			if success then
				entry.done, entry.ends = true, now + RES_DONE
			else
				rezzers[key], rezzerCount = nil, rezzerCount - 1
			end
		end
	end
	if success then ExpireLater(RES_DONE) end
	if not quiet then RefreshCells() end
end

local function StartRes(target, from, by)
	EndRes(from, false, true) -- un soigneur relève un seul joueur à la fois
	local key = Key(target)
	if not rezzers[key] and rezzerCount >= MAX_ENTRIES then
		-- liste pleine : les entrées périmées partent d'abord (un mort qui a quitté le groupe ne se relève
		-- jamais sous nos yeux, son entrée resterait sinon pour toujours)
		local now = GetTime()
		for old, entry in pairs(rezzers) do
			if now >= entry.ends then rezzers[old], rezzerCount = nil, rezzerCount - 1 end
		end
	end
	if not rezzers[key] then
		if rezzerCount >= MAX_ENTRIES then return end
		rezzerCount = rezzerCount + 1
	end
	rezzers[key] = { by = by, from = from, ends = GetTime() + RES_CAST }
	ExpireLater(RES_CAST)
	RefreshCells()
end

local function Announce() return Z.db.syncEnabled and Z.db.resSync end

-- Le nom du mort tel que le groupe le connaît : l'annonce du jeu dit « Prénom Nom » sur WoW Forever, la case
-- retrouvée par ce nom (BuffMemory.lua) donne le nom de son joueur, comme sur la case et chez les autres soigneurs
local function TargetName(target)
	local unit = Z.UnitNamed and Z.UnitNamed(target)
	local name = unit and unit ~= "player" and GetUnitName(unit, true)
	if name and not issecret(name) then return name end
	return target
end

local resWatch = CreateFrame("Frame")
local function OnResEvent(event, a, b, c)
	if event == "UNIT_SPELLCAST_SENT" then -- a : cible, b : identifiant du sort lancé, c : sort
		if issecret(c) or not c or issecret(a) or not a or a == "" or issecret(b) or not b then return end
		local spell = C_Spell.GetSpellName(c)
		if not spell or not (Z.resNames and Z.resNames[spell]) then return end
		local me, target = UnitName("player"), TargetName(a)
		myRes = { guid = b }
		StartRes(target, MyKey(), Short(me))
		if Announce() then SendGroup("R:" .. Key(target)) end -- sans espace (royaume composé) : refusé sinon
	elseif myRes and not issecret(a) and a == myRes.guid then -- a : identifiant du sort qui s'arrête ou réussit
		local success = event == "UNIT_SPELLCAST_SUCCEEDED"
		myRes = nil
		EndRes(MyKey(), success)
		if Announce() then SendGroup(success and "R:+" or "R:-") end
	end
end
resWatch:SetScript("OnEvent", function(_, event, _, a, b, c) Z:Try("qui relève qui", OnResEvent, event, a, b, c) end)

-- N'écoute mes sorts que si l'une des deux options en a besoin : qui relève qui, ou l'icône au centre de la case
-- (mes propres résurrections, que le jeu ne signale pas sur WoW Forever)
function Z:RefreshComm()
	resWatch:UnregisterAllEvents()
	if Announce() or Z.db.showCenter then
		for _, event in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do
			pcall(resWatch.RegisterUnitEvent, resWatch, event, "player")
		end
	end
	RefreshCells()
end

----------------------------------------------------------------------------------------------------
-- Envoi de ma configuration à un joueur
----------------------------------------------------------------------------------------------------
function Z:SendConfig(target)
	local L = Z.L
	if not Enabled() then return false, L["La synchronisation entre joueurs est coupée (chapitre Profils et partage)."] end
	target = Z.Trim(target or "")
	if target == "" then return false, L["Indiquez le nom du joueur."] end
	local code = Z:Export()
	if #code > MAX_CHUNKS * CHUNK then code = Z:Export(true) end -- sans les numéros des sorts, il passe peut-être
	local total = math.ceil(#code / CHUNK)
	if total > MAX_CHUNKS then return false, L["Configuration trop longue pour l'envoi direct : donnez plutôt le code à copier."] end
	local id = math.random(1000, 9999)
	local texts = {}
	for i = 1, total do
		texts[i] = ("C:%d:%d:%d:%s"):format(id, i, total, code:sub((i - 1) * CHUNK + 1, i * CHUNK))
	end
	local failed = function() Z:Print(L["Envoi impossible pour le moment (combat ou joueur introuvable)."]) end
	if not Queue("C", texts, target, CONFIG_LIFE, failed) then
		return false, L["Envoi impossible pour le moment (combat ou joueur introuvable)."]
	end
	return true, (L["Configuration envoyée à %s. Il doit avoir Lyorune et l'accepter."]):format(target)
end

-- Un joueur que je connais : membre de mon groupe, de ma guilde, ou dans ma liste d'amis
local function Known(sender)
	if InGroup(sender) then return true end
	local short = Ambiguate and Ambiguate(sender, "none") or sender
	local ok, found = pcall(function()
		if C_GuildInfo and C_GuildInfo.MemberExistsByName and IsInGuild() and C_GuildInfo.MemberExistsByName(short) then return true end
		return C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(short) ~= nil
	end)
	return ok and found == true
end

-- Fenêtre « untel vous propose sa configuration »
local function Ask(sender, code)
	local UI, L = Z.UI, Z.L
	if not prompt then
		prompt = UI.Window("LyoruneConfigPrompt", L["Configuration reçue"], 380, 150)
		prompt:SetFrameStrata("FULLSCREEN_DIALOG")
		prompt.text = UI.Text(prompt, 12)
		prompt.text:SetPoint("TOPLEFT", 16, -46)
		prompt.text:SetWidth(348)
		prompt.text:SetJustifyH("LEFT")
		prompt.accept = UI.Button(prompt, L["Importer"], 110, 26, function()
			if GetTime() < prompt.readyAt then return end
			local ok, message = Z:Import(prompt.code)
			if ok and Z.RefreshOptionPages then Z.RefreshOptionPages() end -- options ouvertes : réglages et « Annuler l'import » suivent
			Z:Print(message)
			prompt:Hide()
		end)
		prompt.accept:SetPoint("BOTTOMRIGHT", -14, 14)
		prompt.accept.label:SetJustifyH("CENTER")
		prompt.refuse = UI.Button(prompt, L["Refuser"], 110, 26, function() prompt:Hide() end)
		prompt.refuse:SetPoint("RIGHT", prompt.accept, "LEFT", -6, 0)
		prompt.refuse.label:SetJustifyH("CENTER")
	end
	prompt.code = code
	prompt.readyAt = GetTime() + ACCEPT_DELAY
	prompt.accept:SetEnabled(false)
	C_Timer.After(ACCEPT_DELAY, function() if prompt.code == code then prompt.accept:SetEnabled(true) end end)
	prompt.text:SetText((L["%s vous propose sa configuration Lyorune (apparence, clics, alertes). Votre configuration actuelle sera remplacée."]):format(sender))
	prompt:Show()
end

----------------------------------------------------------------------------------------------------
-- Réception
----------------------------------------------------------------------------------------------------
local function OnVersion(version, sender)
	local db = Z.db
	if not Plausible(version) then return end
	-- Un membre du groupe qui a Lyorune : noté. Un nouveau venu reçoit ma version en retour (une fois par
	-- 10 secondes au plus), pour qu'il me voie aussi dans sa liste.
	if InGroup(sender) then
		local key = Key(sender)
		local known = members[key]
		members[key] = { name = Full(sender), version = version } -- seulement des membres du groupe : 40 au plus
		if not known and Z.RefreshSyncWho then Z.RefreshSyncWho() end -- « Entre joueurs », si la page est ouverte
		if not known and Z.AssignNewMember then Z.AssignNewMember(sender) end -- il reçoit la répartition en cours
		if not known and Z.BuffAssignNewMember then Z.BuffAssignNewMember(sender) end -- mes bénédictions, la répartition des buffs
		if not known and Z.CooldownNewMember then Z.CooldownNewMember() end -- mes recharges
		if not known and Z.AnnounceTalentRole then Z.AnnounceTalentRole(true) end -- mon rôle tiré des talents
		if not known and GetTime() - lastReply >= REPLY_DELAY then
			lastReply = GetTime()
			SendGroup("V:" .. Z.version)
		end
	end

	if not db.versionNotice or newerSeen or VersionNumber(version) <= VersionNumber(Z.version) then return end
	-- Deux joueurs différents doivent annoncer la même version : un seul ne suffit pas à y croire
	local votes = newerVotes[version]
	if not votes then
		if #newerVotes >= 10 then return end -- pas de table qui grossit sans fin
		votes = { count = 0 }
		newerVotes[version], newerVotes[#newerVotes + 1] = votes, version
	end
	if not votes[sender] then
		votes[sender] = true
		votes.count = votes.count + 1
	end
	if votes.count >= 2 then
		newerSeen = true
		-- Le contenu d'une version future est inconnu de ce client, et un texte libre venu d'un autre joueur ne
		-- s'affiche jamais : l'avis donne donc la page officielle de cette version, où chaque nouveauté est décrite.
		Z:Print((Z.L["Lyorune %s est sortie (vous avez %s). Ce qu'elle apporte : github.com/BellaHealFr/Lyorune/releases/tag/v%s (seule source officielle). Après la mise à jour, les nouveautés détaillent chaque changement en jeu."]):format(version, Z.version, version))
	end
end

local function OnRes(arg, sender)
	if not Z.db.resSync or not InGroup(sender) then return end
	local from = Key(sender)
	if arg == "-" or arg == "+" then return EndRes(from, arg == "+") end
	-- « Nom-Royaume » (royaume vide sur WoW Forever), sans espace ni deux-points, d'une longueur raisonnable
	if #arg > 60 or not arg:match("^[^ \t\r\n:%-]+%-[^ \t\r\n:%-]*$") then return end
	StartRes(arg, from, Short(sender))
end

local function OnConfig(id, index, total, chunk, sender, now)
	index, total = tonumber(index), tonumber(total)
	if total < 1 or total > MAX_CHUNKS or index < 1 or index > total or #chunk > CHUNK then return end
	for name, old in pairs(incoming) do -- envois restés incomplets : oubliés
		if now - old.started > TIMEOUT then incoming[name] = nil end
	end
	-- Fenêtre déjà ouverte : rien ne la remplace. Inconnu, ou proposition trop rapprochée : ignoré.
	if (prompt and prompt:IsShown()) or (lastOffer[sender] and now - lastOffer[sender] < PER_SENDER) or not Known(sender) then return end
	local transfer = incoming[sender]
	-- (même envoi annoncé avec un autre nombre de morceaux : on repart de zéro, sinon une configuration trouée
	-- pouvait être proposée)
	if not transfer or transfer.id ~= id or transfer.total ~= total then
		transfer = { id = id, total = total, parts = {}, count = 0, started = now }
		incoming[sender] = transfer
	end
	if not transfer.parts[index] then
		transfer.parts[index] = chunk
		transfer.count = transfer.count + 1
	end
	if transfer.count == total then
		incoming[sender] = nil
		lastOffer[sender] = now
		-- Nom et royaume, toujours : un homonyme d'un autre royaume ne peut pas se faire passer pour un ami
		Ask(Full(sender), table.concat(transfer.parts))
	end
end

local function OnMessage(prefix, text, channel, sender)
	if (prefix ~= PREFIX and prefix ~= SPEC_PREFIX) or issecret(text) or issecret(sender) or type(text) ~= "string" or type(sender) ~= "string" then return end
	if not Enabled() or sender == "" then return end
	-- (ces annonces passent aussi par la guilde, et « R » est une demande à laquelle Lyorune ne répond pas)
	if prefix == SPEC_PREFIX and (issecret(channel) or not GROUP_CHANNELS[channel] or text == "R") then return end
	-- Mes propres messages au groupe me reviennent : en raid, je suis l'une des unités « raidN » et je me
	-- comptais comme un autre membre qui a Lyorune (deux fois dans /lyorune groupe, répartition renvoyée à moi-même)
	if Key(sender) == MyKey() then return end
	local now = GetTime()
	if Flooding(sender, now) then return end

	if prefix == SPEC_PREFIX then
		local unit = GroupUnit(Key(sender))
		if unit then Z.SpecReceive(text, sender, unit) end -- Roles.lua
		return
	end

	local version = text:match("^V:([%d%.]+)$")
	if version then return OnVersion(version, sender) end

	local res = text:match("^R:(.+)$")
	if res then return OnRes(res, sender) end

	local share = text:match("^A:(.+)$")
	if share then return Z.AssignReceive(share, sender) end -- Assign.lua

	local blessings = text:match("^P:(.+)$")
	if blessings then return Z.BlessingReceive(blessings, sender) end -- BuffAssign.lua

	local buffs = text:match("^B:(.+)$")
	if buffs then return Z.BuffAssignReceive(buffs, sender) end -- BuffAssign.lua

	local talentRole = text:match("^T:([HDT%-])$")
	if talentRole then
		if InGroup(sender) then Z.TalentRoleReceive(talentRole, sender) end -- Roles.lua
		return
	end

	local cooldowns = text:match("^K:(.+)$")
	if cooldowns then return Z.GroupCooldownReceive(cooldowns, sender) end -- GroupCooldowns.lua

	local id, index, total, chunk = text:match("^C:(%d+):(%d+):(%d+):(.*)$")
	if id and Z.db.acceptConfigs then OnConfig(id, index, total, chunk, sender, now) end
end

function Z:StartComm()
	Z:RefreshComm()
	if not (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix and C_ChatInfo.SendAddonMessage) then return end
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	C_ChatInfo.RegisterAddonMessagePrefix(SPEC_PREFIX) -- (déjà enregistré par un autre addon : sans effet)
	Z:On("CHAT_MSG_ADDON", OnMessage)
	Z:OnRosterSettled(AnnounceVersion)
	AnnounceVersion()
end
