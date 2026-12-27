-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Preview.lua : le mode test. Affiche un faux groupe (5, 10, 20 ou 40 joueurs) pour régler
-- l'apparence sans être en groupe. Les fausses cases utilisent exactement le même habillage que les vraies.
-- Le mode test se ferme tout seul à l'entrée en combat.

local _, Z = ...
local UI = Z.UI

local container
local cells = {}
local petCells = {} -- faux familiers, par numéro de faux joueur (C26)
local size = 10

-- Le faux groupe : des pseudos connus et appréciés de WoW (développeurs, légendes du jeu, joueurs JcJ et
-- streamers), un par place, et moi à la place 2 (soigneur), avec ma classe. Kungen tient le rôle de tank,
-- Leeroy est le mort à relever. Dans chaque groupe de cinq, un tank (place 1) d'une classe qui sait tanker et un
-- soigneur (place 2) d'une classe qui soigne, à tour de rôle d'un groupe à l'autre (C60) ; les autres font des
-- dégâts, classes en boucle. Leeroy (place 7) : paladin ; druides tank (place 21) et soigneur (place 12).
-- (un chasseur dans les cinq premiers : le faux groupe montre aussi un familier)
local CLASSES = { "WARRIOR", "PRIEST", "DRUID", "HUNTER", "PALADIN", "ROGUE", "SHAMAN", "MAGE", "WARLOCK" }
local TANK_CLASSES = { "WARRIOR", "DRUID", "PALADIN" }
local HEALER_CLASSES = { "PRIEST", "PALADIN", "DRUID", "SHAMAN" }
local HEALS = {}
for _, class in ipairs(HEALER_CLASSES) do HEALS[class] = true end
local NAMES = { "Kungen", false, "Tigole", "Kalgan", "Athene", "Pikaboo", "Leeroy", "Venruki", "Ghostcrawler",
	"Swifty", "Watcher", "Cdew", "Fargo", "Kripparrian", "Hydramist", "Laintime", "Xaryu", "Ziqo", "Bajheera",
	"Zarhym", "Preach", "Bashiok", "Hansol", "Sodapoppin", "Nethaera", "Maximum", "Sco", "Gingi", "Lylirra",
	"Naowh", "Scripe", "Kaivax", "Esfand", "Holinka", "Celestalon", "Payo", "Towelliee", "Samwise", "Crendor", "Taliesin" }
local PET_CLASSES = { HUNTER = true, WARLOCK = true }
Z.PET_CLASSES = PET_CLASSES -- (Buffs.lua, PetDrop)

-- Le faux joueur index tient-il le rôle de tank (le premier de chaque groupe de cinq) ?
-- Icône claire de la rangée des soins, sans cercle ni nombre (la place a pu porter l'Âme affaiblie, assombrie)
-- Cercle d'une bande des options : figé à sa part (Cooldown:Pause du jeu), repris avant d'être reposé (Resume) ;
-- hors bande (pose nil), rien
local function Freeze(pose, cooldown) if pose and cooldown.Pause then cooldown:Pause() end end
local function Thaw(cooldown) if cooldown.Resume then cooldown:Resume() end end

local function PlainIcon(icon, texture)
	icon.texture:SetTexture(texture)
	icon.texture:SetDesaturated(false)
	icon.texture:SetVertexColor(1, 1, 1)
	icon:SetAlpha(1) -- (une place qui a pâli dans une bande redevient nette)
	Thaw(icon.cooldown)
	icon.cooldown:Clear()
	icon.count:SetText("")
	icon:Show()
end

local function IsTank(index)
	return index ~= nil and (index - 1) % 5 == 0
end

-- Classe et nom du faux joueur index (place 2 : moi). Le tank et le soigneur de chaque groupe prennent une classe de
-- leur rôle
local function ClassOf(index)
	if index == 2 and Z.class then return Z.class end
	local slot, group = (index - 1) % 5, math.floor((index - 1) / 5)
	if slot == 0 then return TANK_CLASSES[group % #TANK_CLASSES + 1] end
	if slot == 1 then return HEALER_CLASSES[group % #HEALER_CLASSES + 1] end
	return CLASSES[(index - 1) % #CLASSES + 1]
end

-- Rôle du faux joueur index : TANK, HEALER, ou nil (dégâts). Moi : soigneur seulement si ma classe soigne (C60)
local function RoleOf(index)
	local slot = (index - 1) % 5
	if slot == 0 then return "TANK" end
	if slot == 1 and (index ~= 2 or HEALS[ClassOf(2)]) then return "HEALER" end
end
local function NameOf(index)
	return NAMES[index] or UnitName("player") or Z.L["Joueur"]
end
-- Classe, rôle et nom du faux joueur index (tests ; cadre de raid en miniature de l'Accueil des options)
Z.PreviewMember = function(index) return ClassOf(index), RoleOf(index), NameOf(index) end
local HEALTH = { 100, 62, 100, 18, 85, 100, 0, 45, 100, 73 } -- vie des faux joueurs, en %
local CLASS_POWER = Z.classPower -- ressource de chaque classe quand ce n'est pas la mana (Data.lua)
local DISPEL_COLORS = { Z.DISPEL_RGB.Magic, Z.DISPEL_RGB.Curse, Z.DISPEL_RGB.Poison } -- (couleurs des vraies cases, Auras.lua)
local DISPEL_KINDS = { "Magic", "Curse", "Poison" } -- les mêmes types, pour l'icône du type à dissiper

-- Contrôle à dissiper d'abord (1.72.0) : le liseré à la couleur de son type (rgb, rien : inchangé) et son badge (nil : aucun)
local function TypedControl(icon, rgb, badge)
	if rgb then icon.border:SetColor(rgb[1], rgb[2], rgb[3], 1) end
	Z.DispelBadge(icon, badge)
end
-- Icônes d'exemple : affaiblissements, gros défensifs, buffs à reposer (créées une fois, lues à chaque dessin)
local DEBUFF_TEXTURES = { "Interface\\Icons\\Spell_Shadow_CurseOfTounges", "Interface\\Icons\\Spell_Nature_Slow",
	"Interface\\Icons\\Spell_Shadow_AbominationExplosion" }
local DEFENSIVE_TEXTURES = { "Interface\\Icons\\Ability_Warrior_ShieldWall", "Interface\\Icons\\Spell_Holy_DivineIntervention" }
-- « Distinguer » (1.75.0) : qui a posé le défensif. Le sien (Mur protecteur), reçu d'un autre (Bénédiction de
-- sacrifice), le vôtre (Bénédiction de protection) : image et infobulle de chaque sorte (images vérifiées sur Forever)
local DEF_KINDS = { "SELF", "OTHER", "MINE" }
local DEF_SAMPLES = {
	SELF = { "Interface\\Icons\\Ability_Warrior_ShieldWall", "Gros défensif du joueur lui-même" },
	OTHER = { "Interface\\Icons\\Spell_Holy_SealOfSacrifice", "Gros défensif reçu d'un autre" },
	MINE = { "Interface\\Icons\\Spell_Holy_SealOfProtection", "Votre gros défensif" },
}
local NONE, BLACK = {}, { 0, 0, 0 }
local BUFF_TEXTURES = { "Interface\\Icons\\Spell_Holy_WordFortitude", "Interface\\Icons\\Spell_Holy_MagicalSentry" }

-- Buffs à reposer d'exemple (case témoin, vignettes, placement) : les miens, ceux de ma case d'abord (Bouclier
-- d'eau, enchantement de l'arme du chaman...), deux au plus ; sans buff suivi, deux icônes neutres (C65)
function Z.SampleBuffTextures()
	local list = {}
	for pass = 1, 2 do
		for _, check in ipairs(Z.buffChecks or NONE) do
			if #list < 2 and check.icon and (check.self and pass == 1 or not check.self and pass == 2)
				and Z.BuffFollowed(check) then
				list[#list + 1] = check.icon
			end
		end
	end
	return #list > 0 and list or BUFF_TEXTURES
end

-- Faux groupe vivant : l'état de chaque faux joueur avance une fois par seconde, porté par le contrôle de portée
-- déjà en place (Frames.lua) : aucun minuteur de plus, et rien du tout quand le mode test est fermé.
-- live[numéro] = { health, shield, others (soin en route d'un autre soigneur), mine (le mien), debuff et control
-- (secondes), kind, hots = { [place] = soin sur la durée, voir NewHot } } ; nil quand le mode test est fermé (la
-- case témoin garde l'état fixe). Vie, soins et bouclier en % de la vie max du faux joueur (MaxOf).
local live
local cellOf = {} -- fausse case qui montre chaque faux joueur (refait à chaque rangement)
local HOT_TIME = 12  -- durée d'un faux soin sur la durée, en secondes, quand mon sort n'en dit rien
local HOT_SHARE = 15 -- ce qu'il rend, en % de la vie, quand son montant n'est pas encore appris
local ENDING = 3     -- les 3 dernières secondes d'un soin sur la durée : segment éclairci, comme en vrai
local CORNER_TIME = 30 -- durée d'un coin quand mon sort n'en dit rien (Z.hotSpells), en secondes
-- Âme affaiblie (prêtre) après mon bouclier, Longanimité (paladin) : leur durée dans le jeu
local LOCKOUT_TIME = { PRIEST = 15, PALADIN = 60 }
local OTHER_HOT_TIME = 15 -- soin sur la durée d'un autre soigneur (Rénovation, Récupération)
local SAMPLE_HOTS = { 139, 774 } -- soins d'exemple d'une classe sans sort suivi (Rénovation, Récupération)
local OTHER_SAMPLE = { 1, 5, 6 } -- soins des autres d'une bande des options : Rénovation, Remous, Prière de guérison (Z.otherHots)
-- Résurrection et invocation : le jeu laisse 60 secondes pour accepter une résurrection et 120 pour une invocation ;
-- le faux joueur accepte au bout de quelques secondes. La coche verte du relevé reste 3 secondes, comme en vrai.
local RES_WAIT, SUMMON_WAIT, ARRIVED = 60, 120, 3
local DRINK_TIME = 30 -- durée d'une boisson posée dans une bande (Options.lua, 10h2)

-- Vie max des faux joueurs : la mienne (lisible hors combat), le tank un peu plus ; sinon 4000
local FAKE_MAX = 4000
local baseMax = FAKE_MAX
local function MaxOf(index)
	return (index - 1) % 5 == 0 and baseMax * 1.5 or baseMax
end

-- Des points de vie en % de la vie max du faux joueur index
local function Share(index, points)
	return points / MaxOf(index) * 100
end

-- Ce que rend un soin sur la durée en % de la vie du faux joueur index : son montant appris, sinon HOT_SHARE
local function HotShare(index, plan)
	return plan and plan.total and Share(index, plan.total) or HOT_SHARE
end

-- Un de mes soins sur la durée sur un faux joueur, avec le vrai montant appris de mon sort (Z.HotPlan, Hots.lua),
-- rapporté à sa vie max. heals : il soigne (un sort suivi qui ne soigne pas n'a que son icône). plan : déjà lu
-- (false : aucun). Champs : id, start, duration, every, ticks, total (% rendu en tout), done (coups tombés),
-- wait (Prière de guérison : % qui attend).
local function NewHot(id, start, index, heals, plan)
	if plan == nil then plan = id and Z.HotPlan and Z.HotPlan(id) end
	local duration = plan and plan.duration or HOT_TIME
	local every = plan and plan.every or 3
	local amount = HotShare(index, plan)
	local hot = { id = id, start = start, duration = duration, every = every, done = 0,
		ticks = plan and plan.ticks or math.max(1, math.floor(duration / every + 0.5)), total = 0, heals = heals }
	if plan and plan.kind == "pending" then hot.wait = amount
	elseif heals then hot.total = amount end
	return hot
end

-- Ce que mes soins sur la durée vont encore rendre (%), ce qu'en rend le prochain coup, l'un d'eux dans ses
-- dernières secondes, et le soin qui attend (comme Z.HotAmounts sur une vraie case)
local function HotSums(s, now)
	local left, soon, ending, waiting = 0, 0, false, 0
	for _, hot in pairs(s.hots) do
		if hot.wait then
			waiting = waiting + hot.wait
		elseif hot.total > 0 and hot.done < hot.ticks then
			local each = hot.total / hot.ticks
			left, soon = left + each * (hot.ticks - hot.done), soon + each
			ending = ending or now >= hot.start + hot.duration - ENDING
		end
	end
	return left, soon, ending, waiting
end

-- Buffs manquants du faux groupe (lot 2b) : mes buffs suivis (Z.buffChecks, « Mes buffs ») que tel faux joueur n'a
-- pas. Ma case (place 2) : mes buffs sur moi seulement (Feu intérieur...), lus sur moi (lisibles hors combat) ; les
-- autres : les buffs de groupe, selon leur classe (mana). L'enchantement de mon arme (chaman) : sur ma case
-- seulement, lu sur ma vraie arme (C65). anyone : sans regarder la mana. Un faux joueur retient ainsi ce qui lui
-- manque ; la mana se regarde au dessin, et « Esprit divin pour tout le monde » se voit tout de suite en mode test.
local function Concerns(check, index, anyone)
	if not Z.BuffFollowed(check) then return false end
	if index == 2 then return check.self and Z.BuffCastable(check) or false end
	if check.weapon then return false end
	if check.self then return false end
	return anyone or not Z.BuffNeedsMana(check) or not CLASS_POWER[ClassOf(index)]
end

local function OnMe(check)
	if not C_UnitAuras.GetAuraDataBySpellName then return false end
	for name in pairs(check.names) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
		if ok and aura then return true end
	end
	return false
end

-- Les buffs qui manquent au faux joueur index à l'ouverture : quelques-uns ici et là, et tout le groupe 2 sans le
-- premier (la version de groupe a de quoi servir). Esprit divin : à tous ceux sans mana, personne ne le leur a posé ;
-- « Esprit divin pour tout le monde » se voit alors dès le clic, même à 5.
local function MissingAtStart(index)
	local missing = {}
	for k, check in ipairs(Z.buffChecks or NONE) do
		if Concerns(check, index, true) then
			if index == 2 then
				if check.weapon then
					if Z.WeaponLeft and Z.WeaponLeft() <= 0 then missing[check] = true end
				elseif not OnMe(check) then missing[check] = true end
			elseif (index * 7 + k * 3) % 4 == 0 or (k == 1 and index >= 6 and index <= 10)
				or (check.everyone and CLASS_POWER[ClassOf(index)]) then
				missing[check] = true
			end
		end
	end
	return missing
end

-- Ma case du faux groupe (place 2) : ma vraie ressource, comme sur ma vraie case. Valeurs données telles quelles au
-- jeu (la mana est secrète sur Forever, même hors combat) : jamais comparées ni calculées.
local function MyPower(cell)
	if not cell or not cell.powerShown then return end
	local kind = cell.powerType or 0
	cell.power:SetMinMaxValues(0, UnitPowerMax("player", kind))
	cell.power:SetValue(UnitPower("player", kind))
	if Z.db.manaPercent and UnitPowerPercent and CurveConstants and CurveConstants.ScaleTo100 and cell.powerText then
		cell.powerText:SetFormattedText("%.0f%%", UnitPowerPercent("player", kind, false, CurveConstants.ScaleTo100))
		cell.powerText:Show()
	end
end

local function NewLive()
	live = {}
	local now = GetTime()
	local mine = UnitHealthMax("player")
	baseMax = (not Z.IsSecret(mine) and type(mine) == "number" and mine > 0) and mine or FAKE_MAX
	-- mes sorts suivis, au rang dont le montant est appris (sinon le plus haut rang du jeu) : un plan par place
	local spells, plans = Z.trackedSpells[Z.class] or NONE, {}
	local learned = Z.char and Z.char.hotAmounts or NONE
	local ranked = {}
	for place = 1, 2 do
		local id = spells[place]
		local name = id and Z.SpellName(id)
		-- (rang appris : 2, rang que je connais : 1, autre : 0 ; à égalité, le plus haut)
		local best, bestScore = id, -1
		for rank in pairs(name and Z.rankIds and Z.rankIds[name] or NONE) do
			local known = (C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(rank))
				or (IsPlayerSpell and IsPlayerSpell(rank))
			local score = learned[rank] and 2 or known and 1 or 0
			if score > bestScore or (score == bestScore and rank > best) then best, bestScore = rank, score end
		end
		ranked[place] = best
		plans[place] = ranked[place] and Z.HotPlan and Z.HotPlan(ranked[place]) or false
	end
	for i = 1, 40 do
		local s = { health = HEALTH[(i - 1) % #HEALTH + 1], hots = {}, others = 0 }
		local alive = s.health > 0
		s.shield = (alive and i % 5 == 2) and 30 or 0
		s.others = (alive and s.health < 90 and i % 4 == 0) and 6 or 0
		if alive and i % 3 ~= 0 then -- mes soins sur la durée, à des moments différents
			for place = 1, i % 2 == 0 and 2 or 1 do
				local id, plan = ranked[place], plans[place]
				if id then
					local hot = NewHot(id, now, i, plan and plan.kind ~= "pending", plan)
					if place == 1 then hot.start = now - i % math.max(1, math.floor(hot.duration - 1)) end
					hot.done = math.min(hot.ticks, math.floor((now - hot.start) / hot.every))
					s.hots[place] = hot
				end
			end
		end
		if alive and (i % 6 == 3 or i % 7 == 5) then
			s.debuff, s.kind = 6 + i % 9, math.floor(i / 6) % #DISPEL_COLORS + 1
			s.dispel = i % 6 == 3
			if i == 3 then s.kind = 3 end -- (poison : avec le contrôle ci-dessous, le sommeil de poison de « ccFirst »)
		end
		if alive and i % 11 == 3 then s.control = 6 end -- une métamorphose qui finit par passer
		-- perte de contrôle (1.72.0) : un soigneur réduit au silence, un joueur interrompu (école verrouillée) ; la fin du
		-- cadran les efface, comme sur les vraies cases
		if alive and (i == 7 or i == 13) then s.loss = { start = now, duration = i == 7 and 12 or 9, lock = i == 13 } end
		s.buffs = alive and MissingAtStart(i) or {}
		-- mes coins et l'Âme affaiblie, déjà là sur quelques joueurs (ensuite, ce sont mes sorts qui les posent)
		s.corners = {}
		if alive and i % 3 ~= 0 then
			for _, name in pairs(Z.MyCorners()) do
				if name ~= "" then s.corners[name] = { start = now - i % 5, duration = CORNER_TIME } end
			end
		end
		s.lockout = (alive and i % 5 == 2) and now - i % 10 or nil
		s.otherHot = (alive and i % 4 == 3) and now - i % 8 or nil -- posé par un autre soigneur
		s.threat = (alive and (i - 1) % 5 == 0) and 3 or nil -- les tanks tiennent les monstres
		s.debuffs = s.debuff and (i % 3 + 1) or nil
		if i ~= 2 and (i - 1) % 5 == 1 and not CLASS_POWER[ClassOf(i)] then -- les autres soigneurs (à mana)
			s.mana = i % 10 == 2 and 15 or 60 + i % 40
		end
		if i == 9 then s.offline, s.debuff, s.dispel, s.debuffs = 25, nil, nil, nil end -- un déconnecté, qui revient
		live[i] = s
	end
end

-- Une seconde de vie du faux groupe. Renvoie true quand l'état du faux joueur a changé.
-- Un soin reçu par le faux joueur s : l'absorption de soins le mange d'abord (comme en vrai), le reste remonte la vie
-- (jamais au-delà du maximum). Rend la part qui a soigné.
local function Heal(s, amount)
	local eaten = math.min(s.healAbsorb or 0, amount)
	if eaten > 0 then s.healAbsorb = s.healAbsorb - eaten > 0.5 and s.healAbsorb - eaten or nil end
	local healed = math.max(0, math.min(amount - eaten, 100 - s.health))
	s.health = s.health + healed
	return healed
end

-- Un compte à rebours d'une seconde sur s[key] : nil quand il arrive au bout. Vrai quand il change.
local function Count(s, key)
	if not s[key] then return false end
	s[key] = s[key] > 1 and s[key] - 1 or nil
	return true
end

-- La vie autour du faux joueur (lot 2g) : déconnexion, portée en trois paliers, menace, gros défensif, absorption de
-- soins, mana des autres soigneurs et leur boisson. Vrai quand la case change.
local function Around(s, index)
	local slot, changed = (index - 1) % 5, false
	if index ~= 2 then
		-- portée : un joueur s'éloigne de temps en temps (hors de portée, ou très loin), puis revient
		if s.range then
			s.rangeFor = s.rangeFor - 1
			if s.rangeFor <= 0 then s.range, s.rangeFor = nil, nil end
			changed = changed or not s.range
		elseif math.random() < 0.01 then
			s.range, s.rangeFor, changed = math.random() < 0.3 and 2 or 1, math.random(4, 10), true
		end
		-- menace : le tank tient les monstres (rouge), il en perd parfois un (orange) ; un autre en attire un, un instant
		if s.threatFor then
			changed = Count(s, "threatFor") or changed
			if not s.threatFor then s.threat = slot == 0 and 3 or nil end
		elseif math.random() < (slot == 0 and 0.03 or 0.006) then
			s.threat, s.threatFor, changed = slot == 0 and 2 or math.random(1, 3), math.random(2, 5), true
		end
	end
	-- gros défensif : le tank plus souvent, quelques secondes
	if s.defensive then
		changed = Count(s, "defensive") or changed
	elseif math.random() < (slot == 0 and 0.02 or 0.004) then
		s.defensive, s.defKind, changed = math.random(8, 12), DEF_KINDS[math.random(#DEF_KINDS)], true -- (sorte : « Distinguer »)
	end
	-- absorption de soins (un boss) : il faut la soigner avant que la vie remonte
	if not s.healAbsorb and math.random() < 0.004 then s.healAbsorb, changed = math.random(8, 20), true end
	-- les autres soigneurs dépensent leur mana, boivent quand ils n'en ont plus, puis repartent
	if s.mana then
		local limit = tonumber(Z.db.lowManaHealers) or 0
		local before, drank, low = s.mana, s.drink, s.mana <= limit
		if s.drink then
			s.mana = math.min(100, s.mana + 4)
			if s.mana >= 100 then s.drink = nil end
		else
			s.mana = math.max(0, s.mana - math.random(0, 3) * 0.5)
			if s.mana <= 10 then s.drink = true end
		end
		-- redessin quand la barre (montrée), la mana basse ou la boisson changent ; barre cachée : seulement aux seuils
		if s.mana ~= before and (Z.db.manaBars ~= "OFF" or drank ~= s.drink
			or low ~= (s.mana <= limit)) then changed = true end
	end
	return changed
end

-- Résurrection reçue, coche verte, invocation : ce qui se passe au centre de la case. Vrai quand la case change,
-- puis vrai s'il vient de se relever.
local function Center(s, index, now)
	local changed, revived = false, false
	if s.offer and now >= s.offer + s.acceptIn then -- il accepte ma résurrection : debout, sans ses buffs
		s.health, s.offer, s.arrived, changed, revived = 30, nil, now, true, true
		s.buffs = {}
		for _, check in ipairs(Z.buffChecks or NONE) do
			if Concerns(check, index, true) and not check.weapon then s.buffs[check] = true end -- (l'arme reste enchantée)
		end
		Z:QueueBuffPanel()
	end
	if s.arrived and now >= s.arrived + ARRIVED then s.arrived, changed = nil, true end
	if s.summon then
		if s.summon.accepted and now >= s.summon.accepted + ARRIVED then s.summon, changed = nil, true
		elseif not s.summon.accepted and now >= s.summon.at + s.summon.acceptIn then s.summon.accepted, changed = now, true end
	elseif s.health > 0 and index ~= 2 and (index - 1) % 5 ~= 0 and math.random() < 0.003 then
		s.summon, changed = { at = now, acceptIn = math.random(5, 10) }, true -- une invocation de temps en temps
	end
	return changed, revived
end

local function Live(s, index)
	if s.offline then -- déconnecté : il revient au bout d'un moment, et ses buffs manquants avec lui
		local back = Count(s, "offline") and not s.offline
		return back, back
	end
	local centered, revived = Center(s, index, GetTime())
	if s.health <= 0 or revived then return centered end -- le mort attend qu'on le relève (relevé : rien d'autre)
	centered = Around(s, index) or centered
	local slot = (index - 1) % 5
	local before = s.health
	local changed = false
	if s.others > 0 then -- le soin d'un autre soigneur arrive
		Heal(s, s.others)
		s.others, changed = 0, true
	end
	-- mes soins sur la durée : chaque coup tombé rend sa part du vrai montant ; fini, il s'efface
	local now, bars = GetTime(), Z.db.hotStyle == "BARS"
	for place, hot in pairs(s.hots) do
		-- montant appris juste après la pose (bulle de l'aura, Hots.lua) : repris les premières secondes
		if hot.id and hot.total > 0 and now - hot.start < 2 then hot.total = HotShare(index, Z.HotPlan(hot.id)) end
		local due = math.min(hot.ticks, math.floor((now - hot.start) / hot.every))
		if due > hot.done then
			Heal(s, (due - hot.done) * hot.total / hot.ticks)
			hot.done, changed = due, true
		end
		local ends = hot.start + hot.duration
		if now >= ends then s.hots[place], changed = nil, true end
		-- redessin : ses dernières secondes (segment éclairci), ou sa barre qui s'écoule (le cercle, le jeu l'anime)
		if bars or (hot.total > 0 and now >= ends - ENDING and now < ends - ENDING + 1) then changed = true end
	end
	-- Dégâts : le tank en prend souvent, les autres de temps en temps ; le bouclier passe d'abord, et un soin qui
	-- attend d'être touché (Prière de guérison) part. Jamais sous 5 % : le faux groupe ne meurt pas tout seul.
	if math.random() < (slot == 0 and 0.7 or 0.3) then
		local damage = math.random(2, slot == 0 and 9 or 7)
		local absorbed = math.min(s.shield, damage)
		s.shield, damage, changed = s.shield - absorbed, damage - absorbed, true
		s.health = math.max(5, s.health - damage)
		for place, hot in pairs(s.hots) do
			if hot.wait and damage > 0 then Heal(s, hot.wait) s.hots[place] = nil end
		end
	end
	if s.debuff then
		s.debuff, changed = s.debuff - 1, true
		if s.debuff <= 0 then s.debuff, s.dispel = nil, nil end
	elseif math.random() < 0.02 then
		s.debuff, s.kind, s.dispel, changed = math.random(8, 15), math.random(#DISPEL_COLORS), math.random() < 0.6, true
		s.debuffs = math.random(1, 3) -- jusqu'à trois à la fois
	end
	-- contrôle subi (métamorphose) : quelques secondes, de temps en temps, jamais sur le tank
	if s.control then
		s.control, changed = s.control - 1, true
		if s.control <= 0 then s.control = nil end
	elseif slot ~= 0 and math.random() < 0.01 then
		s.control, changed = math.random(4, 8), true
	end
	-- coins et Âme affaiblie qui finissent ; en style barres, la barre de l'Âme affaiblie s'écoule
	for name, corner in pairs(s.corners) do
		if now >= corner.start + corner.duration then s.corners[name], changed = nil, true end
	end
	if s.lockout then -- (en icône, le cadran s'anime tout seul : redessin à la fin ; en barre, chaque seconde)
		if now >= s.lockout + (LOCKOUT_TIME[Z.class] or 15) then s.lockout, changed = nil, true
		elseif bars and Z.ShowsLockouts() then changed = true end
	end
	-- soin d'un autre soigneur : il s'écoule, puis un autre soigneur en repose un de temps en temps
	if s.otherHot then
		if now >= s.otherHot + OTHER_HOT_TIME then s.otherHot, changed = nil, true
		elseif bars and Z.OtherHotCount() > 0 then changed = true end
	elseif math.random() < 0.02 then
		s.otherHot, changed = now, true
	end
	-- un de mes buffs finit (rarement) : de nouveau à reposer. Jamais sur ma case (mes vrais buffs).
	local lost
	if index ~= 2 and math.random() < 0.006 then
		local check = (Z.buffChecks or NONE)[math.random(math.max(1, #(Z.buffChecks or NONE)))]
		if check and Concerns(check, index) and not s.buffs[check] then s.buffs[check], changed, lost = true, true, true end
	end
	s.health = math.min(100, s.health)
	return changed or centered or s.health ~= before, lost
end

-- Infobulle d'essai sur les icônes des fausses cases (étape 38, réglage « auraTooltips ») : le réglage se voit tout
-- de suite, dans le mode test et sur la case témoin. Petite, comme celle que le jeu ouvre sur les vraies icônes :
-- un cadre d'infobulle propre à Lyorune, réduit (jamais l'infobulle du jeu retouchée). Le clic reste à la case,
-- le mouvement de la souris lui est rendu. what : numéro d'un sort, ou nom déjà traduit ; nil : pas d'infobulle.
-- harmful : un affaiblissement (les autres icônes n'ont l'infobulle qu'avec « Toutes », réglage « auraTooltipsWhich », comme sur les vraies cases).
local function TipEnter(icon)
	if not icon.zTip or (Z.db.auraTooltips == "OOC" and InCombatLockdown()) then return end
	local tip = Z.IconTip() -- (Auras.lua)
	tip:SetOwner(icon, "ANCHOR_TOP")
	if type(icon.zTip) == "number" then tip:SetSpellByID(icon.zTip) else tip:SetText(icon.zTip, 1, 1, 1) end
	tip:AddLine(Z.L["Exemple : sur une vraie case, l'infobulle du jeu dit ce que fait l'aura et son temps restant."], 0.8, 0.8, 0.8, true)
	tip:Show()
end
local function TipLeave() Z.IconTip():Hide() end

local tipOff -- fausse case du mode test qui porte sa couche de clics (posé par Fill)
local function Tip(icon, what, harmful)
	-- sur une fausse case cliquable, survoler une icône ferait quitter la couche de clics (touches au survol
	-- effacées, « @mouseover » perdu) : l'icône laisse passer la souris, comme sur une vraie case
	if tipOff then what = nil end
	icon.zTip = what
	-- (C56) En combat, le jeu interdit de régler la souris des icônes d'auras (fenêtre d'options ouverte en combat :
	-- « Action interdite ») : elles gardent le réglage d'avant, remis à jour au prochain dessin hors combat
	if InCombatLockdown() then return end
	if not icon.zTipReady then
		icon.zTipReady = true
		icon:SetScript("OnEnter", TipEnter)
		icon:SetScript("OnLeave", TipLeave)
		if icon.SetPropagateMouseMotion then pcall(icon.SetPropagateMouseMotion, icon, true) end
		icon:SetMouseClickEnabled(false)
	end
	local db = Z.db
	icon:SetMouseMotionEnabled(what ~= nil and db.auraTooltips ~= "NO" and (harmful or db.auraTooltipsWhich == "ALL"))
end
Z.SampleTip = Tip -- (pour les tests)

-- Remplit une fausse case avec un état d'exemple. sample : la case témoin des options, à mon nom, où chaque
-- indicateur allumé dans les options se voit. Renvoie le nombre de soins sur la durée montrés.
local function Fill(cell, index, sample, pose)
	local db, L = Z.db, Z.L
	local class = (sample and Z.class) or (pose and pose.class) or ClassOf(index)
	local r, g, b = Z.ClassColor(class)
	-- état posé par une bande d'illustration (Z.FakePose), sinon l'état vivant du faux joueur (mode test ouvert),
	-- sinon l'état fixe d'exemple
	local state = pose or (not sample and not cell.isPet and live and live[index])
	-- bande : ses barres glissent vers leur nouvelle part quand un réglage change (pose.glide : l'animation du jeu,
	-- Enum.StatusBarInterpolation), comme les vraies cases avec « Barres animées » ; sinon elles sautent
	local glide = pose and pose.glide
	local function Put(bar, value)
		if glide then bar:SetValue(value, glide) else bar:SetValue(value) end
	end
	tipOff = cell.zClick ~= nil
	local health = state and state.health or cell.fakeHealth or HEALTH[(index - 1) % #HEALTH + 1] -- (faux familier : en pleine forme)
	local offline = state and state.offline
	local dead = health <= 0 or offline -- (déconnecté : grisé comme un mort, « Déco »)
	local per = (state and MaxOf(index) or FAKE_MAX) / 100 -- points de vie d'un %
	local function Points(percent) return AbbreviateNumbers(math.floor(percent * per + 0.5)) end

	cell.hp:SetMinMaxValues(0, 100)
	Put(cell.hp, health)
	-- allié sous Contrôle mental (Charm.lua). Bande : pose.charmed. Mode test : la 5e case (petit faux groupe : jamais)
	local charmed
	if pose then charmed = pose.charmed else charmed = db.charmShow and index == 5 and not sample and not cell.isPet and not cell.noAim end
	charmed = charmed and not dead or false
	Z.PaintCharm(cell, charmed)
	cell.name:SetText(sample and UnitName("player") or (pose and pose.name) or NameOf(index)) -- (pose.name : un vrai nom lisible, Accueil)
	if dead then
		cell.hp:SetStatusBarColor(0.25, 0.25, 0.28)
		cell.name:SetTextColor(0.65, 0.65, 0.68)
		-- (pose.rezzer : le soigneur qui le relève remplace « Mort », en vert, comme sur les vraies cases)
		local rezzer = not offline and pose and pose.rezzer
		cell.text:SetText(offline and L["Déco"] or rezzer or L["Mort"])
		if rezzer then cell.text:SetTextColor(0.45, 1, 0.55) else cell.text:SetTextColor(0.95, 0.35, 0.35) end
	else
		local br, bg, bb = r, g, b -- couleur de la barre : classe, ou vie restante
		if pose and pose.enemy then -- ennemi posé (bande « Lancement du sort ») : la couleur de camp des vraies cases
			br, bg, bb = Z.ENEMY_COLOR[1], Z.ENEMY_COLOR[2], Z.ENEMY_COLOR[3]
			cell.name:SetTextColor(1, 1, 1)
		elseif db.color == "CLASS" then
			cell.name:SetTextColor(1, 1, 1)
		else
			br, bg, bb = 1 - health / 100, health / 100 * 0.8, 0.2
			cell.name:SetTextColor(r, g, b)
		end
		if charmed then br, bg, bb = Z.CHARM_COLOR[1], Z.CHARM_COLOR[2], Z.CHARM_COLOR[3] end
		cell.hp:SetStatusBarColor(br, bg, bb)
		if db.showIncoming then -- teinte de contraste sur une barre verte ; ceux des autres plus pâles
			Z.SetIncomingColor(cell, Z.IncomingColor(br, bg, bb))
		end
		cell.text:SetTextColor(1, 1, 1)
		local mode = Z.TextMode(cell) -- « Vie et total » sans sa place : le pourcentage (point H)
		if mode == "DEFICIT" then
			cell.text:SetText(health < 100 and ("-" .. Points(100 - health)) or "")
		elseif mode == "PERCENT" then
			cell.text:SetText(math.floor(health + 0.5) .. "%")
		elseif mode == "CURRENT" then
			cell.text:SetText(Points(health) .. Z.TotalSep(cell) .. Points(100))
		else
			cell.text:SetText("")
		end
		if pose and pose.text then cell.text:SetText(pose.text) end -- texte posé : « Cible », « niveau 44 »
	end
	-- Joueur en bonne santé estompé (réglage healthyFade), comme sur les vraies cases
	local faded = db.healthyFade and not dead and not charmed and health >= db.healthyFadeAt
	local alpha = faded and Z.HEALTHY_ALPHA or 1
	Z.SetHealthyAlpha(cell, alpha)
	cell.text:SetAlpha(alpha)

	-- Soins en route et bouclier sur quelques joueurs blessés
	cell.incoming:SetMinMaxValues(0, 100)
	-- soins en route : le mien, puis celui d'un autre soigneur sur une case sur quatre (réglage incomingSplit)
	local my, others
	if state then
		my, others = state.mine or 0, (not dead and state.others) or 0
	else
		local healed = not dead and health < 90 and index % 2 == 0
		my, others = healed and 9 or 0, healed and index % 4 == 0 and 6 or 0
	end
	-- comme le jeu : les segments s'arrêtent à la vie qui manque, le soin en trop devient l'alerte de gaspillage
	local all = my + (db.incomingSplit == "MINE" and 0 or others)
	local missing = dead and 0 or 100 - health
	if state then
		my = math.min(my, missing)
		others = math.min(others, missing - my)
	end
	if db.incomingSplit == "MINE" then others = 0 end
	Put(cell.incoming, db.incomingSplit == "ALL" and my + others or my)
	if cell.incomingOthers then
		cell.incomingOthers:SetMinMaxValues(0, 100)
		Put(cell.incomingOthers, db.incomingSplit == "SPLIT" and others or 0)
	end
	-- Chiffre des soins en route (incomingText) : ce que montrent les segments
	if cell.incomingSwitch then
		local amount = my + others
		cell.incomingSwitch:SetValue(amount > 0 and 1 or 0)
		cell.incomingText:SetText(amount > 0 and ("+" .. Points(amount)) or "")
	end
	cell.absorb:SetMinMaxValues(0, 100)
	local shield = state and (not dead and state.shield or 0) or (not dead and (sample or index % 5 == 2)) and (sample and 18 or 30) or 0
	Put(cell.absorb, shield)
	-- Chiffre du bouclier (absorbText) : même procédé que les vraies cases, la barre de 0 à 1 le montre ou le cache
	if cell.absorbSwitch then
		cell.absorbSwitch:SetValue(shield > 0 and 1 or 0)
		cell.absorbText:SetText(shield > 0 and ("+" .. Points(shield)) or "")
	end
	-- Absorption de soins : bornes données, sinon le jeu dessine la barre pleine et teinte toute la case en rouge
	cell.healAbsorb:SetMinMaxValues(0, 100)
	Put(cell.healAbsorb, state and not dead and state.healAbsorb or 0)
	-- Mes soins sur la durée sur la barre (hotPrediction), part perdue, gaspillage et voile de mon incantation :
	-- en mode test, comme sur une vraie case ; ailleurs vides (rien ne reste de la mesure des performances)
	local now = GetTime()
	local left, soon, ending, waiting = 0, 0, false, 0
	if pose then
		left, soon, waiting = not dead and pose.hotLeft or 0, 0, not dead and pose.pending or 0
	elseif state and not dead then
		left, soon, ending, waiting = HotSums(state, now)
	end
	local alpha = ending and Z.HOT_ENDING_ALPHA or 1
	cell.hot:SetAlpha(alpha) cell.hotNext:SetAlpha(alpha)
	cell.hot:SetMinMaxValues(0, 100) Put(cell.hot, left)
	cell.hotNext:SetMinMaxValues(0, 100) Put(cell.hotNext, soon)
	cell.pending:SetMinMaxValues(0, 100) Put(cell.pending, waiting)
	-- gaspillage : les soins en route dépassent la vie qui manque (cuivre : de plus d'un quart de la vie)
	local over = state and all > 0 and all > missing or false
	local overMore = over and all > missing + 25
	-- part perdue, comme sur une vraie case : tous les soins en route bornés à la vie max, depuis le bord droit (rognés
	-- à la vie), et mes soins sur la durée à leur gauche quand ils sont sur la barre
	for _, bar in ipairs(cell.lostBars or NONE) do bar:SetMinMaxValues(0, 100) Put(bar, state and math.min(all, 100) or 0) end
	for _, bar in ipairs(cell.lostHots or NONE) do bar:SetMinMaxValues(0, 100) Put(bar, cell.hot:IsShown() and left or 0) end
	for _, more in ipairs(cell.lostMores or NONE) do more:SetAlpha(overMore and 1 or 0) end
	cell.overheal:SetAlpha(over and 1 or 0) cell.overhealMore:SetAlpha(overMore and 1 or 0)
	if pose then -- bande : le voile arrêté à sa part (pose.veil, de 0 à 1), jamais animé
		cell.castFill:SetMinMaxValues(0, 1)
		cell.castFill:SetValue(pose.veil or 0)
	end
	cell.castFill:SetAlpha(state and state.veil and 1 or 0)
	-- bande : le trait de canalisation arrêté à sa part (pose.channel, de 0 à 1), comme celui des vraies cases
	-- (Frames.lua, ChannelMark : 3 pixels en haut de la vie, à l'accent des cadres, sur un fond noir)
	if pose and pose.channel and not cell.bandChannel then
		local mark = CreateFrame("StatusBar", nil, cell.top)
		mark:SetStatusBarTexture(UI.WHITE)
		mark:SetPoint("TOPLEFT", cell.hp, "TOPLEFT", 0, 0)
		mark:SetPoint("TOPRIGHT", cell.hp, "TOPRIGHT", 0, 0)
		mark:SetHeight(3)
		mark:SetMinMaxValues(0, 1)
		mark.bg = UI.Tex(mark, "BACKGROUND", 0, 0, 0, 0.6)
		mark.bg:SetAllPoints()
		cell.bandChannel = mark
	end
	if cell.bandChannel then
		local mark, color = cell.bandChannel, UI.frameAccent
		mark:SetStatusBarColor(color[1], color[2], color[3], 1)
		mark:SetValue(pose and pose.channel or 0)
		mark:SetShown(pose and pose.channel ~= nil or false)
	end

	-- Rôles : un tank et un soigneur par groupe de cinq
	local slot = (index - 1) % 5
	local role = RoleOf(index) -- nil : un DPS
	if pose and pose.role then -- rôle posé (cadre de raid de l'Accueil : le rôle lisible d'un vrai joueur)
		role = (pose.role == "TANK" or pose.role == "HEALER") and pose.role or nil
	end
	local enemy = pose and pose.enemy -- ennemi posé : ni rôle, ni classe, ni ressource, comme une vraie case de cible ennemie
	if enemy then role = nil end
	local icon = not enemy and (role == "TANK" and "roleicon-tiny-tank" or role == "HEALER" and "roleicon-tiny-healer"
		or db.showDpsRole and "roleicon-tiny-dps") -- (C25, comme les vraies cases)
	-- (bande du viseur : pose.role == false, aucune icône de rôle, comme la maquette ; le rôle garde ses effets)
	cell.role:SetShown(db.showRole and icon and not (pose and pose.role == false) and true or false)
	if icon then cell.role:SetAtlas(icon) end
	Z.PlaceLeader(cell) -- l'icône de rôle vient d'apparaître ou de disparaître (C24)
	-- (retirée d'une petite case qui manque de place, comme en vrai : point E)
	if db.showClassIcon and not enemy and not Z.Retreated(cell.rows, "class") then Z.SetClassIcon(cell.class, class) else cell.class:Hide() end
	-- Chef de groupe sur la première case, un assistant par groupe de cinq en raid (bande du viseur : pose.leader == false, aucun)
	local leader = db.showLeader and not (pose and pose.leader == false) and ((sample or index == 1) and "LeaderIcon" or size > 5 and slot == 0 and "AssistantIcon")
	if leader then cell.leader:SetTexture("Interface\\GroupFrame\\UI-Group-" .. leader) end
	cell.leader:SetShown(leader and true or false)
	-- Barre de ressource comme sur les vraies cases : mana, rage, énergie ou focalisation selon la classe.
	-- Le druide montre sa forme : ours (rage) quand il tank, félin (énergie) un druide sur deux en dégâts
	local power = CLASS_POWER[class]
	if class == "DRUID" and not sample then
		if role == "TANK" then
			power = CLASS_POWER.WARRIOR
		elseif not role and index % 2 == 1 then
			power = CLASS_POWER.ROGUE
		end
	end
	cell.powerType, cell.powerToken = power and power[1] or 0, power and power[2] or "MANA"
	local mana = not enemy and (db.manaBars == "ALL" or (db.manaBars == "HEALERS" and role == "HEALER" and not power))
	if mana ~= cell.powerShown then
		cell.powerShown = mana
		cell.power:SetShown(mana)
		Z.StyleButton(cell, cell.rows) -- (rangées déjà calculées par le dessin de la case)
	end
	cell.power:SetStatusBarColor(Z.PowerColor(cell.powerType, cell.powerToken))
	cell.power:SetMinMaxValues(0, 100)
	local level = state and state.mana or 65 -- (les autres soigneurs du faux groupe dépensent la leur)
	cell.power:SetValue(level)
	if cell.powerText then -- pourcentage écrit dans la barre (réglage manaPercent), comme sur les vraies cases
		cell.powerText:SetText(math.floor(level + 0.5) .. "%")
		cell.powerText:SetShown(db.manaPercent and mana and true or false)
	end
	if state and not pose and index == 2 then MyPower(cell) end -- ma vraie mana sur ma case (jamais dans une bande)
	-- Un soigneur sur deux est à court de mana ; un bouclier dépasse la vie manquante
	cell.lowMana:SetAlpha(1)
	-- (jamais ma case du faux groupe : ma vraie mana n'y est pas, je ne bois pas)
	-- mode test : sous le seuil du réglage, comme en vrai ; il boit quand il n'a plus rien
	local threshold = tonumber(db.lowManaHealers) or 0
	local thirsty, drinking
	if state then
		thirsty = not dead and state.mana ~= nil and state.mana <= threshold
		drinking = not dead and state.drink
	else
		thirsty = role == "HEALER" and index % 10 == 2 and (sample or index ~= 2) and not dead
		drinking = thirsty
	end
	cell.lowMana:SetShown(threshold > 0 and thirsty or false)
	local over = state and shield > 0 and health + shield > 100 or not state and index % 5 == 2 and health >= 75
	cell.overAbsorb:SetAlpha(over and 1 or 0)

	-- Marqueur de raid : seulement sur la case témoin (le faux groupe en serait couvert)
	-- (bande : pose.marker, l'étoile du joueur marqué)
	local marked = (sample or (pose and pose.marker)) and db.showMarker and true or false
	if marked then SetRaidTargetIconTexture(cell.marker, 1) end
	cell.marker:SetShown(marked)
	-- menace : barre et bordure, comme sur les vraies cases (mode test : elle va et vient)
	local threat
	if state then threat = state.threat elseif sample or slot == 0 then threat = 3 end
	Z.PaintThreat(cell, not dead and threat or nil)
	-- viseur (Aim.lua). Bande : pose.aim (le viseur, s'il est coché). Mode test : le premier tank est frappé par ma cible.
	-- (petit faux groupe des options, cell.noAim : jamais, comme la maquette)
	local aimed
	if pose then
		aimed = pose.aim
	elseif not sample and not cell.isPet and not cell.noAim then
		aimed = db.hitMark and index == 1
	end
	Z.PaintAim(cell, not dead and aimed and db.hitColor or nil)
	-- porteur du drapeau (Flag.lua), à la place de la couronne. Bande : pose.flag (Alliance, Horde, Neutral). Mode
	-- test : la 3e case porte le drapeau de l'autre camp (petit faux groupe des options, cell.noAim : jamais)
	local flag
	if pose then
		flag = pose.flag
	elseif not sample and not cell.isPet and not cell.noAim then
		flag = db.flagMark and index == 3 and Z.EnemyFlag() or nil
	end
	Z.PaintFlag(cell, not dead and flag or nil)
	-- sort incanté sur moi (Targeted.lua). Bande : pose.castOnMe (le repère du jeu), pose.castCC (sort important :
	-- la teinte), pose.caster (case de l'incantateur : teinte et pose.castWho, « sur : nom »). Mode test : ma case
	-- est visée par un sort important si « Sort important » est coché (petit faux groupe des options : jamais).
	if Z.PaintCastMark then
		local onMe, important
		if pose then
			onMe, important = pose.castOnMe, pose.castCC
		elseif not sample and not cell.isPet and not cell.noAim and index == 2 then
			onMe = (db.castOnMe or db.castCC) and true or nil
			important = db.castCC and true or nil
		end
		Z.PaintCastMark(cell, "test", not dead and onMe or nil, important)
		if pose and pose.caster then Z.PaintCaster(cell, true, pose.castCC, pose.castWho, pose.castWhoClass)
		elseif cell.ccTint or cell.castWhoOn then Z.PaintCaster(cell, false) end
	end
	local low = db.lowHealth and not dead and not charmed and not cell.isPet and health <= db.lowHealthAt
	cell.low.fill:SetAlpha(low and 1 or 0) -- vie restante en rouge ; montrée ici même hors combat, pour la voir (C32)
	-- Contour de ma cible et de ma focalisation, chacun s'il est coché : la deuxième et la quatrième case du faux
	-- groupe (maquette secMine : Ishka et Liss). Bande : pose.target, pose.focus ; pose.mark : montré même coupé (la
	-- bande « Ma cible sur les cases » montre en pâle ce qu'on verra une fois coché).
	local target = db.targetMark or pose and pose.mark
	local focused = db.targetMark and db.focusMark or pose and pose.mark
	if pose and pose.target ~= nil then target = target and pose.target else target = target and index == 2 and not sample end
	if pose and pose.focus ~= nil then focused = focused and pose.focus else focused = focused and index == 4 and not sample end
	cell.selected:SetAlpha(target and 1 or 0)
	cell.focused:SetAlpha(focused and not target and 1 or 0)
	-- Répartition entre soigneurs : mes groupes (en raid) portent le repère, un joueur choisi est montré par le
	-- premier tank ; la case témoin le porte dès qu'un choix existe. Les autres s'estompent (réglage assignFade).
	local groups, players = Z.AssignChoice()
	local useGroups = size > 5 and next(groups) ~= nil
	local active = not pose and (useGroups or next(players) ~= nil) -- (une bande montre son sujet, sans répartition)
	local mine = sample or (useGroups and groups[math.floor((index - 1) / 5) + 1]) or (next(players) ~= nil and index == 1)
	local marked, dim = db.assignMark and active and mine, (db.assignFade and active and not mine) and Z.ASSIGN_DIM or 1
	-- (bande de la répartition, 10j1 : pose.assigned, un de mes joueurs (true) ou celui d'un autre (false) ; ma case,
	-- pose.me, reste nette, comme une vraie)
	if pose and pose.assigned ~= nil then
		marked = db.assignMark and pose.assigned
		dim = (db.assignFade and not pose.assigned and not pose.me) and Z.ASSIGN_DIM or 1
	end
	cell.assign:SetShown(marked and true or false)
	-- portée en trois paliers (mode test : un joueur s'éloigne puis revient) : à portée, hors de portée, très loin
	local away = db.rangeAlpha / 100
	local range = state and (state.range == 2 and math.max(0.1, away * 0.5) or state.range == 1 and away or 1)
		or ((index % 10 == 9 and not sample) and away or 1)
	cell:SetAlpha(range * dim)

	-- Dissipation possible sur un joueur sur six
	-- (bande : pose.dispelKind, un type que je dissipe, Magic, Curse, Disease ou Poison, à sa couleur des vraies cases)
	local kind = state and state.kind or math.floor(index / 6) % #DISPEL_COLORS + 1
	local posedKind = pose and pose.dispelKind
	local toDispel = not dead and (sample or (state and state.dispel) or posedKind or (not state and index % 6 == 3)) and true or false
	local dispel = db.showDispel and toDispel and (posedKind and Z.DISPEL_RGB[posedKind] or DISPEL_COLORS[kind])
	if dispel then
		Z.ShowDispel(cell, true, dispel[1], dispel[2], dispel[3], 1)
	else
		Z.ShowDispel(cell, false)
	end

	-- Soins sur la durée d'exemple, avec les icônes de mes vrais sorts
	Z.HideAuras(cell)
	local mine = not dead and (sample or (state and next(state.hots) ~= nil) or (not state and index % 3 ~= 0)) -- joueurs qui portent mes soins
	local shown = 0
	if db.showHots and mine then
		-- case témoin : autant que le réglage, chaque sort une seule fois, comme sur une vraie case (C65) : sans
		-- ceux qui quittent la rangée (coin, buff unique, gros défensif), montrés à leur propre place
		local spells = Z.trackedSpells[Z.class] or SAMPLE_HOTS
		local away = Z.RowAway()
		local row = Z.trackedSpells[Z.class] and Z.RowSpells() or spells
		local function ShowHot(id, hot)
			shown = shown + 1
			if db.hotStyle == "BARS" then
				local bar, color = Z.HotBar(cell, shown), Z.BAR_COLORS[shown] or Z.BAR_COLORS[1]
				bar:SetStatusBarColor(color[1], color[2], color[3])
				bar:SetMinMaxValues(0, 1)
				bar:SetValue(hot and math.max(0, hot.start + hot.duration - now) / hot.duration or shown == 1 and 0.8 or 0.4)
				bar:Show()
			else
				local icon = Z.HotIcon(cell, shown)
				Tip(icon, id)
				PlainIcon(icon, C_Spell.GetSpellTexture(id))
				if hot then -- cercle et décompte dessinés par le jeu, selon les mêmes réglages que les vraies icônes
					icon.cooldown:SetCooldown(hot.start, hot.duration)
					icon.cooldown:SetDrawSwipe(db.hotSwipe)
					Z.SetCountdown(icon, db.hotCountdown) -- (police à la taille de l'icône, comme en vrai)
					Freeze(pose, icon.cooldown)
				end
				if pose and hot then -- bande : l'icône presque finie pâlit comme une vraie (Auras.lua), ses charges en petit
					local left = hot.start + hot.duration - now
					icon:SetAlpha(db.hotFade and math.min(1, Z.FADE_LOW + (1 - Z.FADE_LOW) * left / Z.FADE_FROM) or 1)
					icon.count:SetText(db.hotCharges and hot.charges or "")
				end
			end
		end
		if state then -- mode test : chaque soin posé à sa place de la liste de mes sorts suivis, il s'écoule puis s'efface
			local most = Z.HotCount(cell.rows)
			for n = 1, #spells do
				local name = Z.SpellName(spells[n])
				if state.hots[n] and shown < most and not (name and away[name]) then ShowHot(spells[n], state.hots[n]) end
			end
		else
			local most = Z.HotCount(cell.rows)
			local want = math.min(sample and most or 2, most, #row)
			for n = 1, want do ShowHot(row[n]) end
		end
	end
	-- Âme affaiblie (prêtre) : assombrie au bout de mes soins, sur la case témoin et un joueur sur quatre
	local lasts = LOCKOUT_TIME[Z.class] or 15
	local lockout = state and state.lockout
	if pose and pose.lockoutRest then lockout = now - (1 - pose.lockoutRest) * lasts end -- (bande : à sa part)
	local tail = shown -- dernière place prise dans la rangée
	local locked = not dead and (sample or lockout or (not state and index % 4 == 1))
	local function ShowLockout(icon, id, texture)
		Tip(icon, id, true)
		PlainIcon(icon, texture)
		Z.DarkenIcon(icon)
		if lockout then -- (ses secondes : réglage « lockoutCountdown », comme sur les vraies cases, Auras.lua)
			icon.cooldown:SetCooldown(lockout, lasts)
			icon.cooldown:SetDrawSwipe(db.hotSwipe)
			Z.SetCountdown(icon, db.lockoutCountdown)
			Freeze(pose, icon.cooldown)
		end
	end
	if Z.LockoutCount(cell.rows) > 0 and locked then
		local id = next(Z.lockoutIds)
		local texture = C_Spell.GetSpellTexture(id)
		if db.hotStyle == "BARS" then
			local bar = Z.HotBar(cell, shown + 1)
			bar:SetStatusBarColor(Z.LOCKOUT_BAR[1], Z.LOCKOUT_BAR[2], Z.LOCKOUT_BAR[3])
			bar:SetMinMaxValues(0, 1)
			bar:SetValue(lockout and math.max(0, lockout + lasts - now) / lasts or 0.6)
			bar:Show()
			tail = shown + 1
		elseif texture then
			tail = shown + 1
			ShowLockout(Z.HotIcon(cell, shown + 1), id, texture)
		end
	end
	-- Soins sur la durée des autres soigneurs : au bout de la rangée, bordés de gris, sur la case témoin (toutes leurs
	-- places) et un joueur sur cinq (une place) ; mode test vivant : posés par un autre soigneur, ils s'écoulent
	local otherCount = Z.OtherHotCount(cell.rows)
	local otherHot = state and state.otherHot
	if pose and pose.otherRest then otherHot = now - (1 - pose.otherRest) * OTHER_HOT_TIME end -- (bande : toutes leurs places)
	if otherCount > 0 and not dead and (sample or otherHot or (not state and index % 5 == 2)) then
		for n = 1, (sample or pose) and otherCount or 1 do
			tail = tail + 1
			local id = pose and Z.otherHots[OTHER_SAMPLE[n] or 1] or Z.otherHots[(n + index) % 2 + 1]
			if db.hotStyle == "BARS" then
				local bar = Z.HotBar(cell, tail)
				bar:SetStatusBarColor(Z.OTHER_HOT_BAR[1], Z.OTHER_HOT_BAR[2], Z.OTHER_HOT_BAR[3])
				bar:SetMinMaxValues(0, 1)
				bar:SetValue(otherHot and math.max(0, otherHot + OTHER_HOT_TIME - now) / OTHER_HOT_TIME or 0.7)
				bar:Show()
			else
				local icon = Z.HotIcon(cell, tail, Z.OTHER_HOT_EDGE)
				Tip(icon, id)
				PlainIcon(icon, C_Spell.GetSpellTexture(id))
				if otherHot then
					icon.cooldown:SetCooldown(otherHot, OTHER_HOT_TIME)
					icon.cooldown:SetDrawSwipe(db.hotSwipe)
					Z.SetCountdown(icon, db.hotCountdown)
					Freeze(pose, icon.cooldown)
				end
			end
		end
	end
	-- Boisson sur le soigneur à court de mana (comme en vrai : sur les soigneurs seulement ; jamais moi)
	if db.drinkHealers and drinking then
		local icon = Z.DrinkIcon(cell)
		Tip(icon, L["Boisson"])
		icon.texture:SetTexture("Interface\\Icons\\INV_Drink_18")
		icon.texture:SetDesaturated(false)
		icon.texture:SetVertexColor(1, 1, 1)
		Thaw(icon.cooldown)
		icon.cooldown:Clear()
		-- bande : le cercle de la boisson arrêté à pose.drinkLeft secondes, sans chiffres (comme ShowAura)
		if pose and pose.drinkLeft then
			icon.cooldown:SetCooldown(now - (DRINK_TIME - pose.drinkLeft), DRINK_TIME)
			Freeze(pose, icon.cooldown)
		end
		icon.count:SetText("")
		icon:Show()
	end
	-- Coins : un carré par sort choisi (montrés même soins sur la durée coupés, comme en vrai). Mode test : posés par
	-- mes sorts, avec leur temps ; ailleurs, sur les mêmes joueurs que mes soins sur la durée.
	for point, name in pairs(Z.MyCorners()) do
		local corner = state and not dead and state.corners[name]
		if name ~= "" and (corner or (not state and mine)) then
			local square = Z.CornerSquare(cell, point)
			Tip(square, name)
			Thaw(square.cooldown)
			if corner then square.cooldown:SetCooldown(corner.start, corner.duration) Freeze(pose, square.cooldown) else square.cooldown:Clear() end
			square:Show()
		end
	end
	-- Affaiblissements : sur la case témoin, autant à dissiper que le réglage le permet (deux au plus)
	local worn = 0 -- places prises
	local debuffed = sample or dispel or (state and state.debuff ~= nil) or (not state and index % 7 == 5)
	if pose and pose.debuffs then -- bande : la rangée posée, déjà triée (Z.DebuffOrder), chacune figée à sa part
		for i, debuff in ipairs(db.showDebuffs and not dead and pose.debuffs or NONE) do
			worn = i
			local mine = debuff.dispelName and Z.canDispel and Z.canDispel[debuff.dispelName]
			local icon = Z.DebuffIcon(cell, i, mine)
			Tip(icon, debuff.name or L["Affaiblissement"], true)
			PlainIcon(icon, debuff.texture)
			-- liseré à la couleur de son type, que je le dissipe ou non (Auras.lua, ShowDebuff), noir sans type
			local edge = db.showDispel and debuff.dispelName and Z.DISPEL_RGB[debuff.dispelName] or BLACK
			icon.border:SetColor(edge[1], edge[2], edge[3], 1)
			-- badge du type, sur ceux que je dissipe (point B)
			Z.DispelBadge(icon, (mine and db.dispelIcon) and debuff.dispelName or nil)
			icon.cooldown:SetCooldown(now - (debuff.duration - debuff.left), debuff.duration)
			icon.cooldown:SetDrawSwipe(true) -- (comme les vraies : le cercle des affaiblissements se voit toujours)
			Z.SetCountdown(icon, db.debuffCountdown)
			Freeze(pose, icon.cooldown)
		end
	elseif db.showDebuffs and debuffed and not dead then
		-- case témoin : toute la rangée réglée, ceux à dissiper d'abord (comme la case d'exemple du placement)
		local slots = Z.DebuffSlots(cell.rows)
		for i = 1, sample and slots or math.min(slots, state and state.debuffs or 1) do
			worn = i
			local mine = toDispel and ((not sample and not state) or i <= Z.DispelCount())
			local icon = Z.DebuffIcon(cell, i, mine)
			Tip(icon, L["Affaiblissement"], true)
			icon.texture:SetTexture(DEBUFF_TEXTURES[(i - 1) % #DEBUFF_TEXTURES + 1])
			icon.texture:SetDesaturated(false) -- (la place a pu porter l'Âme affaiblie, assombrie : C101)
			icon.texture:SetVertexColor(1, 1, 1)
			-- liseré à la couleur du type quand ils sont à dissiper, noir sinon ; badge du type (point B)
			local edge = (dispel and mine) and dispel or BLACK
			icon.border:SetColor(edge[1], edge[2], edge[3], 1)
			Z.DispelBadge(icon, (mine and db.dispelIcon) and (posedKind or DISPEL_KINDS[kind]) or nil)
			icon.cooldown:Clear()
			icon.count:SetText("")
			icon:Show()
		end
	end
	-- case trop courte (C101) : l'Âme affaiblie à la dernière place des affaiblissements, si elle est libre
	if locked and Z.LockoutUnder(cell.rows) then
		local id = next(Z.lockoutIds)
		local texture = C_Spell.GetSpellTexture(id)
		local icon = texture and Z.LockoutUnderIcon(cell, worn)
		if icon then
			icon.border:SetColor(BLACK[1], BLACK[2], BLACK[3], 1)
			ShowLockout(icon, id, texture)
		end
	end
	-- Gros défensif (Mur protecteur) sur la case témoin et un joueur sur huit ; contrôle subi (métamorphose) sur
	-- la case témoin et un joueur sur onze du faux groupe
	local function Sample(icon, texture, what, harmful)
		Tip(icon, what, harmful)
		icon.texture:SetTexture(texture)
		icon.texture:SetDesaturated(false)
		icon.cooldown:Clear()
		icon.count:SetText("")
		icon:Show()
	end
	if db.showDefensives and not dead and (sample or (state and state.defensive) or (not state and index % 8 == 4)) then
		if db.defStyle == "SPLIT" then
			-- « Distinguer » : un seul, au liseré de qui l'a posé. La case témoin montre le vôtre, une bande sa pose
			-- (pose.defKind), le mode test la sorte tirée au début du défensif, le faux groupe une sorte par joueur
			local kind = (sample and "MINE") or (state and state.defKind)
				or (not state and DEF_KINDS[math.floor(index / 8) % #DEF_KINDS + 1]) or "SELF"
			local what = DEF_SAMPLES[kind]
			Sample(Z.DefensiveIcon(cell, 1, kind), what[1], L[what[2]])
		else
			for i = 1, sample and Z.DefensiveCount() or 1 do
				Sample(Z.DefensiveIcon(cell, i), DEFENSIVE_TEXTURES[(i - 1) % #DEFENSIVE_TEXTURES + 1], L["Gros défensif"])
			end
		end
	end
	if db.showControls and not dead and (sample or (state and state.control) or (not state and index % 11 == 3)) then
		local icon = Z.ControlIcon(cell)
		if db.ccFirst and toDispel then
			-- contrôle à dissiper d'abord (1.72.0) : un sommeil que je dissipe, liseré à la couleur du cadre de dissipation
			Sample(icon, "Interface\\Icons\\Spell_Nature_Sleep", L["Contrôle à dissiper"], true)
			TypedControl(icon, posedKind and Z.DISPEL_RGB[posedKind] or DISPEL_COLORS[kind],
				db.dispelIcon and (posedKind or DISPEL_KINDS[kind]) or nil)
			icon:SetFrameLevel(cell.over:GetFrameLevel() + 8) -- (devant le sauvetage, comme Containers.lua)
		else
			Sample(icon, "Interface\\Icons\\Spell_Nature_Polymorph", L["Joueur sous contrôle"], true)
			Z.DispelBadge(icon, nil)
		end
	end
	-- Perte de contrôle (Loss.lua, 1.72.0) : à la place du contrôle, un cran dessous (le contrôle la couvre) ; cadenas
	-- sur une école verrouillée, liseré rouge d'un soigneur. pose.loss : { lock, left, duration }, figée dans les bandes
	local loss = db.locShow and not dead and ((pose and pose.loss)
		or (state and state.loss and now < state.loss.start + state.loss.duration and state.loss)
		or (not pose and not state and (sample or index % 13 == 7) and { left = 4, duration = 6 }))
	if loss then
		local icon = Z.LossIcon(cell)
		Tip(icon, L[loss.lock and "École verrouillée" or "Réduit au silence"], true)
		PlainIcon(icon, loss.lock and "Interface\\Icons\\Ability_Kick" or "Interface\\Icons\\Spell_Shadow_ImpPhaseShift")
		local start = loss.start or now - (loss.duration - loss.left)
		icon.cooldown:SetCooldown(start, loss.duration)
		icon.cooldown:SetDrawSwipe(true)
		Z.SetCountdown(icon, db.debuffCountdown)
		Freeze(pose or not state, icon.cooldown) -- (figée aussi sur une case fixe : la fin du cadran la cacherait, Z.LossIcon)
		Z.LossLock(icon, loss.lock and true or false)
		Z.LossEdge(cell, db.locHealer and role == "HEALER")
	end
	-- Sauvetage prêt (Rescue.lua, 1.75.0) : l'icône de mon sort d'urgence au centre d'un joueur sous le seuil de vie
	-- basse (barre rouge allumée ou non), montrée ici même hors combat, s'il est prêt comme le vrai (Z.RescueReady). La
	-- case témoin la montre toujours ; une bande, si pose.rescue (sans sort connu : rien à montrer)
	if db.rescue and not dead and not charmed and not cell.isPet and Z.RescueTexture() then
		local shown
		if pose then shown = pose.rescue else shown = sample or (health <= db.lowHealthAt and Z.RescueReady()) end
		if shown then
			-- joueur bloqué (Âme affaiblie, Longanimité) : l'icône grise de l'affaiblissement la couvre (pose.rescueBlocked)
			local blocker = Z.RescueBlocker()
			local blocked = blocker and not sample and (pose and pose.rescueBlocked or not pose and locked)
			local icon = Z.RescueIcon(cell, blocked and C_Spell.GetSpellTexture(blocker) or nil)
			Tip(icon, nil) -- (muette, comme sur une vraie case : ce n'est pas une aura)
			Thaw(icon.cooldown)
			icon.cooldown:Clear()
			if blocked and lockout then -- (son temps restant, comme sur une vraie case)
				icon.cooldown:SetCooldown(lockout, lasts)
				icon.cooldown:SetDrawSwipe(true)
				Z.SetCountdown(icon, db.lockoutCountdown)
				Freeze(pose, icon.cooldown)
			end
			icon:SetAlpha(1)
			icon:Show()
		end
	end
	-- Bande des affaiblissements importants (Options.lua, 10g2) : la grande icône (bigAura) et le contrôle subi
	-- (controlAura), { name, texture, left, duration }, figés à leur part, aux places des vraies cases (Auras.lua) ;
	-- le contour doré qui pulse (glow) ; les auras privées (private), deux à la place et à la taille réglées
	if pose and not dead then
		local function Posed(icon, aura)
			Tip(icon, aura.name, true)
			PlainIcon(icon, aura.texture)
			icon.cooldown:SetCooldown(now - (aura.duration - aura.left), aura.duration)
			icon.cooldown:SetDrawSwipe(true)
			Z.SetCountdown(icon, db.debuffCountdown)
			Freeze(pose, icon.cooldown)
		end
		if pose.bigAura and db.bossDebuffs then Posed(Z.BigIcon(cell), pose.bigAura) end
		if pose.controlAura and db.showControls then
			local icon, kind = Z.ControlIcon(cell), db.ccFirst and pose.controlAura.dispelName
			Posed(icon, pose.controlAura)
			-- (contrôle à dissiper d'abord : le liseré de son type, et son badge avec « Icône du type à dissiper »)
			TypedControl(icon, kind and Z.DISPEL_RGB[kind], (kind and db.dispelIcon) and kind or nil)
		end
		if pose.glow and db.importantGlow then Z.ImportantGlow(cell):Show() end
	end
	if pose and pose.private and db.privateAuras and not dead then -- (cadre gardé par l'éditeur de placement : sans pose, rien)
		local holder, size = Z.PrivateHolder(cell)
		holder.posed = holder.posed or {}
		for i, texture in ipairs(pose.private) do
			local icon = holder.posed[i] or holder:CreateTexture(nil, "ARTWORK")
			holder.posed[i] = icon
			icon:SetTexture(texture)
			icon:SetSize(size, size)
			icon:ClearAllPoints()
			icon:SetPoint("LEFT", holder, "LEFT", (i - 1) * (size + 2), 0) -- (comme les ancres du jeu, Auras.lua)
			icon:Show()
		end
		for i = #pose.private + 1, #holder.posed do holder.posed[i]:Hide() end -- (pose précédente plus longue)
		holder:Show()
	elseif pose and cell.privateHolder then -- (bande seulement : la case du placement garde ses « ? »)
		cell.privateHolder:Hide()
	end
	-- Mes buffs uniques en temps réel (Bouclier de terre...) : en couleur au début des repères des buffs, sur leur
	-- porteur (le tank, Kungen) et la case témoin, comme sur une vraie case ; ils ont quitté la rangée de mes soins
	local uniques = 0
	-- Bande des buffs (Options.lua, 10j1) : pose.buffMarks, ses repères à leur place des vraies cases, dans l'ordre :
	-- { texture, id, live } ; live : mon buff unique en couleur (dessiné par le jeu sur une vraie case), sinon gris à
	-- bord rouge (à reposer). Une bande ne montre que ses repères.
	if pose and not dead and db.missingBuffs then
		for i, mark in ipairs(pose.buffMarks or NONE) do
			local icon = Z.BuffIcon(cell, i)
			Sample(icon, mark.texture, mark.live and mark.id or nil) -- (repère gris muet, comme sur une vraie case)
			icon.texture:SetDesaturated(not mark.live)
			if mark.live then icon.border:SetColor(0, 0, 0, 1) else icon.border:SetColor(1, 0.2, 0.2, 1) end
		end
	end
	if Z.UniqueLive() and not dead and not pose and (sample or index == 1) then
		for _, check in ipairs(Z.uniqueChecks) do
			if Z.BuffWatched(check) then
				uniques = uniques + 1
				local icon = Z.BuffIcon(cell, uniques)
				Sample(icon, check.icon, check.id)
				icon.border:SetColor(0, 0, 0, 1)
			end
		end
	end
	-- Case témoin : chaque élément allumé que l'on place dans « Placer les éléments de la case », à sa place et à
	-- sa taille (retour d'essai du 28/11/2026 : ce qu'on y plaçait ne se voyait pas toujours ici)
	if sample then
		if db.bossDebuffs and not dead then Sample(Z.BigIcon(cell), "Interface\\Icons\\Spell_Shadow_ShadowWordPain", L["Affaiblissement"], true) end
		if db.missingBuffs and not dead then -- mes buffs à reposer : gris à bord rouge, comme sur les vraies cases
			local room = Z.BuffRoom(cell, uniques) -- la place de leur zone (points E et F)
			for i, texture in ipairs(Z.SampleBuffTextures()) do
				if i > room then break end
				local icon = Z.BuffIcon(cell, uniques + i)
				Sample(icon, texture) -- (cadre de Lyorune sur les vraies cases : muet, pas d'infobulle du jeu)
				icon.texture:SetDesaturated(true)
				icon.border:SetColor(1, 0.2, 0.2, 1)
			end
		end
		Z.SampleCenter(cell, db.showCenter == true) -- appel, rez, invocation, tour à tour
	elseif cell.center then
		-- icône au centre, comme sur une vraie case : coche du relevé, ma résurrection en cours, puis reçue avec le
		-- temps pour l'accepter ; invocation proposée (avec son attente) puis acceptée. Sans état vivant : rien.
		local summon = state and state.summon
		if not state then Z.FakeCenter(cell, nil)
		elseif pose and pose.center then -- bande : l'icône posée (rez, summon, check), son cadran arrêté à centerLeft
			Z.FakeCenter(cell, pose.center)
			if pose.centerLeft and cell.center:IsShown() and db.centerTimers then
				Z.FrozenCenterClock(cell, pose.centerLeft, pose.center == "rez" and RES_WAIT or SUMMON_WAIT)
			end
		elseif state.arrived then Z.FakeCenter(cell, "check")
		elseif state.rezCast then Z.FakeCenter(cell, "rez")
		elseif state.los then Z.FakeCenter(cell, "los") -- soin refusé, hors de vue : l'œil (réglage losHint)
		elseif state.offer then Z.FakeCenter(cell, "rez", state.offer + RES_WAIT, RES_WAIT)
		elseif summon and summon.accepted then Z.FakeCenter(cell, "summoned")
		elseif summon then Z.FakeCenter(cell, "summon", summon.at + SUMMON_WAIT, SUMMON_WAIT)
		elseif state.range == 2 then Z.FakeCenter(cell, "far") -- très loin : empreintes (réglage farHint)
		else Z.FakeCenter(cell, nil) end
	end
	if state and db.missingBuffs and not dead then -- mes buffs à reposer sur ce faux joueur, comme en vrai
		local n, most = uniques, math.min(3, Z.BuffRoom(cell, uniques)) -- la place de leur zone (points E et F)
		for _, check in ipairs(Z.buffChecks or NONE) do
			if state.buffs[check] and n < uniques + most and (pose or Concerns(check, index)) then -- (bande : déjà choisi)
				n = n + 1
				local icon = Z.BuffIcon(cell, n)
				Sample(icon, check.icon)
				icon.texture:SetDesaturated(true)
				icon.border:SetColor(1, 0.2, 0.2, 1)
			end
		end
	end
	return shown
end

-- Une fausse case hors du mode test (case témoin des options) : même habillage, simple cadre, jamais de bouton
-- protégé, aucune valeur lue sur un vrai joueur. Elle naît légère (Frames.lua) : chaque dessin ajoute ce qu'il montre
function Z.FakeCell(parent)
	local cell = CreateFrame("Frame", nil, parent)
	Z.BuildVisuals(cell, true)
	return cell
end

-- Ce qu'un dessin montre au-delà d'une case légère : les segments de la barre de vie, puis les signes (mêmes
-- conditions que Fill ; un test compare les deux). Case témoin et mode test ouvert : tout.
local function Needs(cell, index, sample, pose)
	if sample or (live and not pose) then return true, true end
	local db = Z.db
	if not pose then -- faux joueur à l'état fixe d'exemple
		local health = cell.fakeHealth or HEALTH[(index - 1) % #HEALTH + 1]
		local groups, players = Z.AssignChoice()
		return health > 0 and (index % 5 == 2 or index % 2 == 0 and health < 90),
			index % 5 == 1 or index % 5 == 2 or index % 6 == 3 or db.targetMark and db.focusMark and index == 4 or next(groups) ~= nil or next(players) ~= nil
	end
	local segments = pose.mine > 0 or pose.others > 0 or pose.shield > 0 or pose.healAbsorb > 0 or pose.hotLeft or pose.pending or pose.veil
	local target = pose.target
	if target == nil then target = index == 2 end
	target = target or (db.targetMark and db.focusMark or pose.mark) and (pose.focus or pose.focus == nil and index == 4) -- (contour de ma focalisation : Fill)
	local signs = target or pose.flag or pose.marker or pose.assigned or pose.center or pose.los or pose.range == 2 or pose.dispel or pose.dispelKind
		or pose.arrived or pose.rezCast or pose.offer or pose.summon or (pose.threat or 0) > 0
		or pose.mana and pose.mana <= (tonumber(db.lowManaHealers) or 0)
		or db.showLeader and pose.leader ~= false and (index == 1 or size > 5 and index % 5 == 1) -- (comme Fill)
	return segments, signs
end

-- Dessine une fausse case à la taille des vraies, avec l'état du faux joueur index. Renvoie sa largeur, sa hauteur
-- et le nombre de soins sur la durée montrés. rows : Z.AuraRows() déjà calculé (mode test), sinon nil.
-- pose : l'état d'une bande d'illustration des options (Z.FakePose), à la place de l'état du faux joueur.
function Z.DrawFakeCell(cell, index, sample, width, height, rows, pose)
	if not width then width, height = Z.CellSize() end
	cell:SetSize(width, height)
	if not (cell.segments and cell.signs) then Z.CellNeeds(cell, Needs(cell, index, sample, pose)) end
	Z.StyleButton(cell, rows)
	return width, height, Fill(cell, index, sample, pose)
end

-- État d'une fausse case de bande d'illustration (Options.lua) : le faux joueur dans l'état que la bande veut
-- montrer, rien d'autre (ni soins sur la durée, ni affaiblissements, ni coins, ni répartition). En % de sa vie :
-- health, mine (mon soin en route), others (celui d'un autre soigneur), shield, healAbsorb, hotLeft (mes soins sur
-- la durée sur la barre), pending ; veil (voile de l'incantation, de 0 à 1), range (1 : hors de portée, 2 : très
-- loin), los (œil hors de vue), dispelKind (un type que je dissipe : cadre et image du type), debuffs (la rangée des
-- affaiblissements, déjà triée : { name, texture, dispelName, left, duration }), threat (menace, 0 à 3), target (bordure de ma cible), channel (trait de canalisation, de 0 à 1), class, name, text (à la place du texte de vie), enemy (couleur d'un ennemi), bigAura et controlAura (grande icône et contrôle subi ; controlAura.dispelName : un contrôle que je dissipe, liseré de son type avec « ccFirst »), glow (contour doré), leader (false : ni couronne ni drapeau d'assistant), role ("TANK", "HEALER", autre : un DPS ; false : sans icône de rôle), flag (fanion du porteur du drapeau : "Alliance", "Horde" ou "Neutral"), castOnMe, castCC, caster, castWho, castWhoClass (sort incanté sur moi, Targeted.lua),
-- private (images des auras privées) ; glide (posé par UI.Band : les barres glissent). Aucune valeur lue sur un vrai
-- joueur.
function Z.FakePose(fields)
	local pose = { health = 100, mine = 0, others = 0, shield = 0, healAbsorb = 0, hots = {}, corners = {}, buffs = {} }
	for key, value in pairs(fields) do pose[key] = value end
	return pose
end

-- Soin posé dans une bande (pose.hots, pose.corners) : à sa part restante rest (de 0 à 1), à la durée de mon sort
-- (Z.HotPlan) ; charges : son nombre de charges, écrit en petit si « Nombre de charges » est coché ; most : au plus
-- tant de secondes restantes (le dernier soin pâlit alors vraiment, quelle que soit la durée du sort). Une bande de mes
-- soins (Options.lua, 10f) pose aussi pose.lockoutRest (le sort que je ne peux pas relancer) et pose.otherRest (les
-- soins des autres, toutes leurs places).
function Z.PoseHot(id, rest, charges, most)
	local plan = id and Z.HotPlan and Z.HotPlan(id)
	local duration = plan and plan.duration or HOT_TIME
	if most then rest = math.min(rest, most / duration) end
	return { id = id, start = GetTime() - (1 - rest) * duration, duration = duration, charges = charges }
end

-- Mes soins d'une bande : les « count » premiers de la rangée (sans ceux d'un coin, d'un buff unique ou d'un gros
-- défensif : Z.RowAway, comme le mode test), le i-e à sa part rests[i], le dernier à « last » secondes de sa fin
-- s'il y en a plusieurs. Rangés comme le mode test (à la place du sort dans mes sorts suivis). Renvoie pose.hots, le nombre
-- montré et la longueur de la rangée.
function Z.PoseHots(count, rests, last, charges)
	local spells, away, hots = Z.trackedSpells[Z.class] or SAMPLE_HOTS, Z.RowAway(), {}
	local kept = {}
	for n, id in ipairs(spells) do
		local name = Z.SpellName(id)
		if not (name and away[name]) then kept[#kept + 1] = n end
	end
	local shown = math.min(count, #kept)
	for i = 1, shown do
		local n = kept[i]
		local ending = i == shown and shown > 1 and last
		hots[n] = Z.PoseHot(spells[n], ending and 1 or rests[i] or 0.5, charges and charges[i], ending or nil)
	end
	return hots, shown, #kept
end

-- Ordre des faux joueurs, comme le jeu le ferait : trié dans chaque groupe de cinq, ou dans toute la grille.
-- Renvoie la liste des numéros de faux joueurs, place par place.
local function Order()
	local db, L = Z.db, Z.L
	local classRank, rank = {}, 0
	for class in Z.ClassOrder():gmatch("[^,]+") do rank = rank + 1; classRank[class] = rank end
	local name = NameOf
	local function before(a, b)
		if db.sortOrder == "CLASS" then
			local ca = classRank[ClassOf(a)] or 99
			local cb = classRank[ClassOf(b)] or 99
			if ca ~= cb then return ca < cb end
		end
		if db.sortOrder == "INDEX" then return a < b end
		return name(a) < name(b)
	end
	local order, block = {}, db.layout == "GRID" and size or 5
	for first = 1, size, block do
		local chunk = {}
		for i = first, math.min(first + block - 1, size) do chunk[#chunk + 1] = i end
		table.sort(chunk, before)
		for _, i in ipairs(chunk) do order[#order + 1] = i end
	end
	return order
end

-- Range les fausses cases comme le ferait le jeu : par paquets de cinq, chaque paquet sur son fond (réglage),
-- ou en une seule grille de la hauteur choisie
local function Layout()
	if Z.SideRoomPass(Layout) then return end -- (Z.SideRoom : un calcul par taille de case pour tout le passage)
	local db = Z.db
	local width, height = Z.CellSize()
	local grid = db.layout == "GRID"
	local perColumn = grid and db.gridSize or 5
	local wrap = size > 5 and Z.GroupWrap() or nil -- groupes par rangée
	local apart = (db.groupPanel and not grid) and 6 or 0 -- même écart que les vrais cadres entre deux fonds de groupe
	local order = Order()
	-- Familiers (C26), comme les vrais : en groupe, chacun en face de son maître (une colonne de place gardée) ; en
	-- raid, une colonne après les groupes, dans l'ordre des groupes
	local party = size <= 5
	local petWidth, petHeight = Z.PetSize()
	local gapToPets = Z.PetGap()
	local petsShown = db.pets == "RAID" or (party and db.pets == "PARTY")
	local petRoom, petDrop = 0, 0
	if party then petRoom, petDrop = Z.PetRoom() end
	-- icônes hors de la case (Z.SideRoom) : à droite de chaque case, comptées dans la place des familiers collés
	local side, petSide = Z.SideRoom(), Z.SideRoom(petWidth, petHeight)
	if petRoom == 0 then petRoom = side end
	local owners = {}
	local pass = {} -- rangées d'icônes : un seul calcul pour toutes les fausses cases (Z.PassRows, comme Z:Refresh)
	wipe(cellOf)
	for place, cell in ipairs(cells) do
		local shown = place <= size
		cell:SetShown(shown)
		if shown then
			local group, slot = math.floor((place - 1) / perColumn), (place - 1) % perColumn
			local x, y
			if wrap then
				x, y = Z.GroupSpot(group, width, height, Z.LabelSpace()) -- (étiquettes des vrais cadres)
				if db.horizontal then x = x + slot * (width + db.spacing + side) else y = y + slot * (height + db.spacing) end
				y = -y
			elseif db.horizontal then
				x, y = slot * (width + db.spacing + petRoom), -group * (height + db.spacing + apart + petDrop)
			else
				x, y = group * (width + db.spacing + apart + petRoom), -slot * (height + db.spacing)
			end
			cell:ClearAllPoints()
			cell:SetPoint("TOPLEFT", container, "TOPLEFT", x, y)
			cell.petRoom, cell.petDrop = petRoom, petDrop -- le fond de groupe compte les familiers (Z.StylePanel)
			Z.DrawFakeCell(cell, order[place], false, width, height, Z.PassRows(pass))
			cellOf[order[place]] = cell
			cell.zIndex = order[place] -- (la couche de clics retrouve le faux joueur de sa case)
			-- un faux tank : la variante « Sur un tank » de mes raccourcis (rien si la couche l'a déjà)
			if cell.zClick and Z.previewActive then Z:PutBaseClicks(cell.zClick, IsTank(cell.zIndex)) end
			if petsShown and PET_CLASSES[ClassOf(order[place])] then owners[#owners + 1] = { cell, order[place] } end
		end
	end
	for _, pet in pairs(petCells) do pet:Hide() end
	local groups = math.min(math.ceil(size / perColumn), wrap or 40)
	for k, owner in ipairs(owners) do
		local cell, index = owner[1], owner[2]
		local pet = petCells[index]
		if not pet then
			pet = CreateFrame("Frame", nil, container)
			pet.isPet, pet.fakeHealth = true, 100
			Z.BuildVisuals(pet)
			petCells[index] = pet
		end
		Z.DrawFakeCell(pet, index, false, petWidth, petHeight)
		if db.color == "CLASS" then pet.hp:SetStatusBarColor(Z.PetColor(ClassOf(index))) end
		pet.role:Hide() pet.class:Hide() pet.leader:Hide()
		pet.text:SetText("") -- pas de chiffre de vie sur un familier, comme sur les vraies cases (C35)
		pet:ClearAllPoints()
		if party and Z.PetsBelow() then -- sous la colonne du groupe, serrés, comme le vrai cadre « Familiers » (C84)
			pet.name:SetText(NameOf(index))
			local rows = math.min(size, perColumn)
			pet:SetPoint("TOPLEFT", container, "TOPLEFT", 0,
				-(rows * (height + db.spacing) - db.spacing + Z.PetsBelowGap() + (k - 1) * (petHeight + db.spacing)))
		elseif party then
			pet.name:SetText(Z.L["Familier"])
			Z.PlacePet(pet, cell)
		else
			pet.name:SetText(NameOf(index)) -- en raid : le nom du maître
			local column, line = math.floor((k - 1) / perColumn), (k - 1) % perColumn -- comme le vrai cadre
			local x, y
			if db.horizontal then
				x = (wrap and Z.GroupSpot(Z.LastWrap(math.ceil(size / 5)), width, height, Z.LabelSpace()) or 0)
					+ perColumn * (width + db.spacing + side) - db.spacing + gapToPets + line * (petWidth + db.spacing + petSide)
				y = -column * (height + db.spacing) - math.floor((height - petHeight) / 2)
			else
				x = groups * (width + db.spacing + apart + side) - db.spacing - apart + gapToPets + column * (petWidth + db.spacing + petSide)
				y = -line * (height + db.spacing) - math.floor((height - petHeight) / 2)
			end
			pet:SetPoint("TOPLEFT", container, "TOPLEFT", x, y)
		end
		pet:Show()
	end
	for group = 1, 8 do
		local first = cells[(group - 1) * 5 + 1]
		local wanted = db.groupPanel and first and first:IsShown()
		local last = cells[math.min(group * 5, size)]
		if grid then -- un seul fond pour toute la grille, posé sur un cadre invisible de sa taille
			wanted = wanted and group == 1
			local columns, rows = math.ceil(size / perColumn), math.min(size, perColumn)
			if db.horizontal then columns, rows = rows, columns end
			container.box = container.box or CreateFrame("Frame", nil, container)
			container.box:ClearAllPoints()
			container.box:SetPoint("TOPLEFT", container, "TOPLEFT")
			container.box:SetSize(columns * width + (columns - 1) * (db.spacing + petRoom), rows * height + (rows - 1) * (db.spacing + petDrop))
			container.box.petRoom, container.box.petDrop = petRoom, petDrop
			first, last = container.box, container.box
		end
		local panel = container.panels[group]
		if wanted and not panel then
			panel = Z.BuildPanel(container)
			container.panels[group] = panel
		end
		if panel then
			if wanted then Z.StylePanel(panel, first, last) end
			panel:SetShown(wanted and true or false)
		end
	end
	container:SetAlpha(db.frameAlpha / 100)
	-- même échelle générale que les vrais cadres (posé sur le monde 3D en mode vidéo : même taille à l'écran)
	local lift = container.zLifted and UIParent:GetEffectiveScale() / WorldFrame:GetEffectiveScale() or 1
	container:SetScale(db.scale / 100 * lift)
	if Z.PlaceStack then Z.PlaceStack() end -- bandeau des buffs et « Mes recharges » sous le faux groupe (C57)
end

function Z:RefreshPreview()
	if Z.previewActive then Layout() end
end

-- Redessine la fausse case d'un faux joueur, si elle est montrée
local function Redraw(index)
	if cellOf[index] then Fill(cellOf[index], index, false) end
end

-- Une seconde du faux groupe vivant, appelée par le contrôle de portée (Frames.lua) tant que le mode test est
-- ouvert : seules les cases dont l'état a changé sont redessinées (Fill, rangées déjà calculées)
function Z.PreviewTick()
	if not (Z.previewActive and live) or InCombatLockdown() then return end
	local lowest, buffs
	for index = 1, size do
		local s = live[index]
		local changed, lost = Live(s, index)
		buffs = buffs or lost
		-- un autre soigneur soigne le plus blessé du faux groupe, une seconde sur deux environ
		if s.health > 0 and s.health < 80 and s.others == 0 and (not lowest or s.health < live[lowest].health) then lowest = index end
		if changed then Redraw(index) end
	end
	if lowest and math.random() < 0.5 then
		live[lowest].others = math.random(8, 20)
		Redraw(lowest)
	end
	if buffs then Z:QueueBuffPanel() end
end

-- Buffs qui manquent au faux groupe, pour le panneau des buffs (Buffs.lua, Missing) : une entrée par faux joueur et
-- par buff, comme pour un vrai joueur, mais l'unité est moi (le vrai buff part sur moi) et fake dit qui la case est.
function Z.PreviewMissing()
	local list = {}
	if not live then return list end
	for index = 1, size do
		local s = live[index]
		if s.health > 0 and not s.offline then
			for _, check in ipairs(Z.buffChecks or NONE) do
				if s.buffs[check] and Concerns(check, index) then
					list[#list + 1] = { unit = "player", fake = index, check = check, spell = check.spell,
						icon = check.icon, name = NameOf(index), group = math.floor((index - 1) / 5) + 1, class = ClassOf(index) }
				end
			end
		end
	end
	return list
end

-- Mon buff est bien parti depuis une ligne du faux groupe : ce faux joueur (ou tous ceux d'une ligne de groupe)
-- ne le manque plus. spell : le sort parti ; la version de groupe lancée (clic droit sur la ligne d'un joueur)
-- touche tout son faux groupe, ou tout le faux raid quand elle touche le raid (C58).
function Z.PreviewBuffed(entry, spell)
	if not live then return end
	local check = entry.check
	local group = not entry.players and entry.fake and spell and spell == check.groupSpell
		and math.floor((entry.fake - 1) / 5)
	local whole = check.raid and spell and spell == check.groupSpell -- tout le raid, ceux qu'un réglage cache aussi
	local class = check.covers and spell and check.covers[spell] and (entry.class or entry.fake and ClassOf(entry.fake)) -- bénédiction supérieure : toute la classe
	local hit = {}
	for _, one in ipairs(entry.players or { entry }) do if one.fake then hit[one.fake] = true end end
	for index = 1, size do
		local touched = whole or hit[index] or (class and ClassOf(index) == class) or (group and math.floor((index - 1) / 5) == group)
		if touched and live[index].buffs[check] then
			live[index].buffs[check] = nil
			Redraw(index)
		end
	end
	Z:QueueBuffPanel()
end

-- Ma case du faux groupe (place 2), mode test ouvert : le trait des 5 secondes s'y pose (Mana.lua)
function Z.PreviewMyCell()
	return live and cellOf[2] or nil
end

-- État vivant des faux joueurs (pour les tests)
function Z:PreviewLive()
	return live
end

----------------------------------------------------------------------------------------------------
-- Clics sur les fausses cases : chaque fausse case porte un bouton sécurisé dont l'unité est le joueur. Le clic
-- lance donc le vrai sort sur moi (rang, mana, recharge, macro, bijou réellement essayés), avec la version « base »
-- de mes raccourcis (Clicks.lua). Créé et réglé hors combat seulement ; le mode test se ferme avant le combat.
-- La fausse case réagit seulement si le sort part vraiment : la case cliquée est retenue avant le clic (PreClick),
-- puis mes événements de sort disent la suite (en route pendant l'incantation, effet à la réussite, rien sinon).
----------------------------------------------------------------------------------------------------
local clicked    -- { index, at } : la fausse case qui vient d'être cliquée
local casts = {} -- [guid] = numéro du faux joueur : mes sorts partis d'une fausse case (deux peuvent se suivre)
local clickEvents

local function OnPreClick(self)
	local index = self:GetParent().zIndex
	clicked = index and { index = index, at = GetTime() } or nil
end

-- Le bouton a un nom : le jeu refuse sinon d'y poser mes touches au survol (SetBindingClick, C102). Il les rend aussi
-- quand il se cache (_onhide) : si le mode test se ferme sous la souris immobile, le jeu ne lance pas _onleave.
local function ClickLayer(index)
	local cell = cells[index]
	if cell.zClick or InCombatLockdown() then return cell.zClick end
	local b = CreateFrame("Button", "LyorunePreviewClick" .. index, cell,
		"SecureUnitButtonTemplate,SecureHandlerEnterLeaveTemplate,SecureHandlerShowHideTemplate")
	b:SetAttribute("_onhide", "self:ClearBindings()")
	b:SetAllPoints()
	-- au-dessus de tout ce que porte la case (conteneurs d'auras du jeu compris) : c'est elle que la souris survole,
	-- comme le bouton d'une vraie case
	b:SetFrameLevel(cell:GetFrameLevel() + 50)
	b:SetAttribute("unit", "player")
	b:HookScript("PreClick", OnPreClick)
	cell.zClick = b
	return b
end

-- Mes raccourcis sur chaque couche de clics, et le sens des clics (appui ou relâchement) des vraies cases.
-- Seulement mode test ouvert : TogglePreview l'appelle à l'ouverture.
function Z.RefreshPreviewClicks()
	if not Z.previewActive or InCombatLockdown() then return end
	for _, cell in ipairs(cells) do
		local b = cell.zClick
		if b then
			Z:PutBaseClicks(b, IsTank(cell.zIndex))
			Z.SetClickMode(b)
		end
	end
end

-- Ce que fait un de mes sorts sur une fausse case, d'après son nom (sur Forever, chaque rang a son numéro) :
-- "dispel", "res", "shield", "hot" (soin sur la durée), "after" (soin tout de suite puis sur la durée) ou "aura"
-- (icône seulement), avec sa place dans mes sorts suivis et sa durée ; sinon "heal" (soin direct)
local kinds
local KIND = { hot = "hot", group = "hot", after = "after", pending = "aura" } -- genres de Z.hotSpells
local function KindOf(spellID)
	if not kinds then
		kinds = {}
		local function add(id, kind, place, duration)
			local name = Z.SpellName(id)
			if name and not Z.IsSecret(name) and not kinds[name] then kinds[name] = { kind, place, duration } end
		end
		for _, ids in pairs(Z.dispelSpells[Z.class] or NONE) do
			for _, id in ipairs(ids) do add(id, "dispel") end
		end
		for _, id in ipairs(Z.resSpells) do add(id, "res") end
		local heals, shields = {}, {}
		for _, hot in ipairs(Z.hotSpells[Z.class] or NONE) do heals[hot.id] = hot end
		for _, id in ipairs(Z.absorbSpells) do shields[id] = true end
		for place, id in ipairs(Z.trackedSpells[Z.class] or NONE) do
			local hot = heals[id]
			add(id, shields[id] and "shield" or hot and KIND[hot.kind] or hot and "heal" or "aura", place, hot and hot.duration)
		end
		-- mes buffs (simple et version de groupe) : posés sur le faux joueur, jamais pris pour un soin
		for _, check in ipairs(Z.buffChecks or NONE) do
			for name in pairs(check.names) do kinds[name] = kinds[name] or { "buff", check } end
		end
	end
	local name = spellID and not Z.IsSecret(spellID) and C_Spell.GetSpellName(spellID)
	local kind = name and not Z.IsSecret(name) and kinds[name]
	if kind then return kind[1], kind[2], kind[3] end
	return "heal"
end

-- Ce que rend mon soin direct (ou mon bouclier) sur le faux joueur index, en % de sa vie : le montant prévu par le
-- jeu pendant l'incantation (UNIT_HEAL_PREDICTION), sinon celui de la description du sort, sinon un quart de la vie
local HEAL_SHARE = 25
local function Estimate(index, spellID)
	local ok, text = pcall(C_Spell.GetSpellDescription, spellID)
	local amount = ok and Z.HealFromText(text)
	if not amount and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, spellID) end
	return amount and Share(index, amount) or HEAL_SHARE
end

-- Éclat à l'arrivée de mon soin (réglage healLanding), comme sur une vraie case : la part soignée brille
local function Flash(index, amount)
	local cell = cellOf[index]
	if not (cell and cell.landing:IsShown() and amount > 0) then return end
	cell.landing:SetMinMaxValues(0, 100)
	cell.landing:SetValue(amount)
	cell.landingFlash:Stop()
	cell.landingFlash:Play()
end

-- Mon sort a réussi sur la fausse case index : son effet, comme sur une vraie case
local landed -- { index, at } : la fausse case du dernier sort réussi (une canalisation commence juste après)
-- Noms des sorts de ma classe qui posent un affaiblissement de ce genre (Z.lockoutAfter, Data.lua), relus avec kinds
local afterNames
local function lockoutAfter()
	if not afterNames then
		afterNames = {}
		for _, id in ipairs(Z.lockoutAfter[Z.class] or NONE) do
			local name = Z.SpellName(id)
			if name then afterNames[name] = true end
		end
	end
	return afterNames
end
local function Land(index, spellID)
	local s = live and live[index]
	if not s or s.offline then return end -- (un déconnecté ne reçoit rien)
	local kind, place, duration = KindOf(spellID)
	local now = GetTime()
	landed = { index = index, at = now }
	if s.health > 0 then
		local name = spellID and not Z.IsSecret(spellID) and C_Spell.GetSpellName(spellID)
		if name and Z.IsSecret(name) then name = nil end
		if name then
			-- un coin à mon sort : il prend sa place, avec son temps
			for _, corner in pairs(Z.MyCorners()) do
				if corner == name then s.corners[name] = { start = now, duration = duration or CORNER_TIME } end
			end
			if lockoutAfter()[name] then -- Âme affaiblie, Longanimité (Z.lockoutAfter)
				s.lockout = now
				-- Bouclier divin, Protection divine : aucun soin (sans montant, ils seraient pris pour un soin direct)
				if kind == "heal" then return Redraw(index) end
			end
		end
		if kind == "buff" then
			-- (le coin, même si le buff ne manquait pas ; sinon PreviewBuffed redessine)
			if not s.buffs[place] then Redraw(index) end
			if Z.PreviewBuffed then Z.PreviewBuffed({ fake = index, check = place }, name) end
			return
		end
	end
	local predicted = s.mine or 0
	s.mine, s.veil = 0, nil
	if s.health <= 0 then
		-- un mort : relevé par ma résurrection, ou par le même clic (option « résurrection automatique »)
		-- (il reçoit la résurrection, l'accepte au bout de quelques secondes : Center)
		s.rezCast = nil
		if kind == "res" or (Z.db.autoRes and Z.classRes[Z.class]) then
			s.hots, s.debuff, s.dispel, s.control = {}, nil, nil, nil
			s.offer, s.acceptIn = GetTime(), math.random(3, 6)
		end
	elseif kind == "dispel" then
		s.debuff, s.dispel = nil, nil
	elseif kind ~= "res" then
		local heals = kind == "hot" or kind == "after"
		if place then s.hots[place] = NewHot(spellID, GetTime(), index, heals) end
		if kind == "shield" then
			s.shield = Estimate(index, spellID)
		elseif kind == "heal" or kind == "after" then
			-- le soin entier, même en trop : la vie s'arrête au maximum
			local amount = predicted > 0 and predicted or Estimate(index, spellID)
			local healed = Heal(s, amount)
			Redraw(index)
			return Flash(index, healed)
		end
	end
	Redraw(index)
end

-- Voile de mon incantation sur mon soin en route (réglage castFill) : la durée vient du jeu, qui anime la barre
local function Veil(index)
	local cell = cellOf[index]
	if not (cell and cell.castFill:IsShown() and UnitCastingDuration and cell.castFill.SetTimerDuration
		and Enum.StatusBarTimerDirection and Enum.StatusBarInterpolation) then return false end
	local duration = UnitCastingDuration("player")
	if not duration then return false end
	cell.castFill:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.ElapsedTime)
	return true
end

-- Le soin que le jeu prévoit pour mon incantation en cours (lisible hors combat) : il remplace l'estimation
local casting -- { index, guid } : mon incantation de soin en cours vers une fausse case
local function Predicted()
	if not (casting and live and UnitGetIncomingHeals) then return end
	local amount = UnitGetIncomingHeals("player", "player")
	if Z.IsSecret(amount) or type(amount) ~= "number" or amount <= 0 then return end
	local s = live[casting.index]
	if s and s.health > 0 then
		s.mine = Share(casting.index, amount)
		Redraw(casting.index)
	end
end

local function OnCastEvent(event, unit, a, b)
	if unit ~= "player" or not live or InCombatLockdown() then return end
	if event == "UNIT_HEAL_PREDICTION" then return Predicted() end
	if event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" then return MyPower(cellOf[2]) end
	if event == "UNIT_SPELLCAST_SENT" then -- (unit, cible, guid, sort) : le sort part ; d'une fausse case ?
		-- juste après le clic, et sur moi : un sort de la barre d'action sur un autre n'est pas pris pour le clic
		local target, guid = a, b
		local me = UnitName("player")
		local onMe = target == nil or Z.IsSecret(target) or target == "" -- (nom seul, ou avec le royaume)
			or (type(target) == "string" and me and target:sub(1, #me) == me)
		if clicked and onMe and guid and GetTime() - clicked.at < 0.5 then casts[guid] = clicked.index end
		clicked = nil
		return
	end
	local guid, spellID = a, b
	local index = guid and casts[guid]
	-- une canalisation (Pénitence) : le jeu dit sa réussite avant son début, le trait suit la case du sort réussi
	if event == "UNIT_SPELLCAST_CHANNEL_START" then
		local at = index or (landed and GetTime() - landed.at < 0.5 and landed.index)
		if at and Z.FakeChannel then Z.FakeChannel(cellOf[at]) end -- (le soin en route, lui, est déjà tombé)
	end
	if not index then return end
	local s = live[index]
	if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
		local kind = KindOf(spellID)
		if s and s.health > 0 and not s.offline and (kind == "heal" or kind == "after") then -- soin en route le temps de l'incantation
			casting = { index = index, guid = guid }
			s.mine = Estimate(index, spellID)
			s.veil = Veil(index)
			Redraw(index)
			Predicted()
		elseif s and s.health <= 0 and not s.offer and (kind == "res" or (Z.db.autoRes and Z.classRes[Z.class])) then
			s.rezCast = true -- ma résurrection en cours sur le mort
			Redraw(index)
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		casts[guid] = nil
		if casting and casting.guid == guid then casting = nil end
		Land(index, spellID)
	else -- raté, interrompu : le soin en route disparaît
		casts[guid] = nil
		if casting and casting.guid == guid then casting = nil end
		if s and ((s.mine or 0) > 0 or s.veil or s.rezCast) then
			s.mine, s.veil, s.rezCast = 0, nil, nil
			Redraw(index)
		end
	end
end

local CAST_EVENTS = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_HEAL_PREDICTION",
	"UNIT_POWER_UPDATE", "UNIT_MAXPOWER" } -- (ma mana sur ma case du faux groupe)

-- Mes sorts ne sont écoutés que tant que le mode test est ouvert
local function WatchCasts(on)
	clicked, casting = nil, nil
	wipe(casts)
	if not on then
		if clickEvents then clickEvents:UnregisterAllEvents() end
		return
	end
	if not clickEvents then
		clickEvents = CreateFrame("Frame")
		clickEvents:SetScript("OnEvent", function(_, event, ...) Z:Try("mode test", OnCastEvent, event, ...) end)
	end
	for _, event in ipairs(CAST_EVENTS) do pcall(clickEvents.RegisterUnitEvent, clickEvents, event, "player") end
end

-- Mode vidéo : bandeau « Mode test » et bouton Fermer cachés, et le faux groupe posé sur le monde 3D (WorldFrame)
-- au lieu de l'interface : Alt+Z cache toute l'interface du jeu, le faux groupe reste à l'écran, cliquable, à la
-- même place (toujours accroché à l'ancre des cadres) et à la même taille. Hors combat seulement (couches de clics).
-- Le bandeau reste là, invisible : glisser la zone vide au-dessus du groupe le déplace toujours.
local function ShowBanner(on)
	container.banner:SetAlpha(on and 1 or 0)
	container.close:SetShown(on)
	local lifted = not on
	if container.zLifted == lifted or InCombatLockdown() then return end
	container.zLifted = lifted
	container:SetParent(lifted and WorldFrame or UIParent)
	container:SetFrameStrata("MEDIUM")
	if Z.previewActive then Layout() end -- (échelle et pile refaites)
end

-- Mode vidéo en cours : le faux groupe est sur le monde 3D (la pile sous les cadres le suit, Z.StackScale)
function Z.PreviewLifted()
	return Z.previewActive and container ~= nil and container.zLifted == true
end

local function Stop()
	if not Z.previewActive then return end
	Z.previewActive = false
	live = nil
	WatchCasts(false)
	container:Hide()
	ShowBanner(true) -- retour sur l'interface (avant le combat : Stop part de PLAYER_REGEN_DISABLED)
	Z:Refresh() -- réaffiche les vrais cadres (à la fin du combat si besoin)
	if Z.PlaceStack then Z.PlaceStack() end -- la pile retourne sous les vrais cadres (C57)
	Z:QueueBuffPanel() -- de nouveau les buffs de mon vrai groupe
end

function Z:PreviewSize()
	return size
end

-- Taille du faux groupe, la même pour le mode test et le cadre de raid en miniature de l'Accueil (« Seul,
-- montrer ») : aucun réglage en double. Mode test ouvert, il passe à cette taille ; fermé, il s'ouvrira à elle.
function Z:SetPreviewSize(count)
	if Z.previewActive then
		if count ~= size then Z:TogglePreview(count) end
	else
		size = count
	end
end

-- Le cadre du mode test et ses fausses cases, créés une seule fois, au premier besoin
local function EnsureCells(count)
	if not container then
		container = CreateFrame("Frame", "LyorunePreview", UIParent)
		container:SetSize(10, 10)
		container:SetPoint("TOPLEFT", Z.anchor, "BOTTOMLEFT", 0, -3)
		container.panels = {}
		-- Bandeau « Mode test » : il se fait glisser comme les étiquettes « Groupe » et déplace les vrais cadres
		container.banner = CreateFrame("Frame", nil, container)
		container.banner:SetPoint("BOTTOMLEFT", Z.anchor, "TOPLEFT", 0, 3)
		container.banner:SetHeight(14)
		container.label = UI.Text(container.banner, 11)
		container.label:SetPoint("LEFT")
		container.label:SetTextColor(UI.frameAccent[1], UI.frameAccent[2], UI.frameAccent[3])
		Z.MakeDragHandle(container.banner, "pos", function() return Z.L["Mode test : faux groupe."] end)
		-- Bouton pour quitter le mode test à la souris, au bout du bandeau
		container.close = UI.FitButton(UI.Button(container, Z.L["Fermer"], 60, 18, Stop))
		container.close:SetPoint("LEFT", container.label, "RIGHT", 8, 0)
		container.close.label:SetJustifyH("CENTER")
		container.close.tip = Z.L["Quitte le mode test et réaffiche vos vrais cadres. Clic droit sur le bouton de la mini-carte ou /lyorune test font de même."]
		Z:On("PLAYER_REGEN_DISABLED", Stop)
		container:Hide()
	end
	for index = #cells + 1, count do
		local cell = CreateFrame("Frame", nil, container)
		Z.BuildVisuals(cell)
		cells[index] = cell
	end
	return cells
end

-- La mesure des performances (Perf.lua) prête ces mêmes cases : aucun cadre de plus en mémoire
function Z:PreviewCells(count)
	return EnsureCells(count)
end

-- Faux familiers, par numéro de faux joueur (pour les tests)
function Z:PreviewPets()
	return petCells
end
-- La fausse case de ce faux joueur (la pile sous les cadres, Buffs.lua)
function Z.PreviewCellOf(index) return cellOf[index] end

-- Z:TogglePreview() ouvre ou ferme. Z:TogglePreview(20) ouvre avec 20 faux joueurs.
-- clean (/lyorune test video) : sans bandeau ni bouton Fermer, pour filmer ; déjà ouvert, cache le bandeau.
-- Il se ferme comme d'habitude (même commande, /lyorune test, raccourci, mini-carte, combat).
function Z:TogglePreview(wanted, clean)
	if Z.previewActive and (not wanted or wanted == size) then
		if clean and not container.zLifted then return ShowBanner(false) end
		return Stop()
	end
	if InCombatLockdown() then
		return Z:Print(Z.L["le mode test n'est pas disponible en combat."])
	end
	size = wanted or size
	EnsureCells(size)
	container.label:SetText(Z.L["Mode test : faux groupe."])
	container.banner:SetWidth(container.label:GetStringWidth() + 2)
	container.banner:EnableMouse(Z.db.lockMode ~= "LOCKED")
	ShowBanner(not clean)
	if not live then kinds, afterNames = nil, nil NewLive() end -- (un changement de taille garde le faux groupe tel qu'il vit ;
	-- mes sorts relus à chaque ouverture : nouveau rang, autre spécialisation)
	for index = 1, size do ClickLayer(index) end
	WatchCasts(true)
	Z.previewActive = true
	container:Show()
	Z:Refresh() -- masque les vrais cadres et dessine les faux (Layout pose la version de chaque couche : tank ou base)
	Z.RefreshPreviewClicks() -- (puis le sens des clics ; les raccourcis déjà posés ne sont pas reposés)
	Z:QueueBuffPanel() -- les buffs du faux groupe à poser
end
