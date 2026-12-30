-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - TalentBuilds.lua : builds de soin proposés par Lyorune, livrés avec chaque version.
-- Un build par usage au plus, pour chaque branche de soin de la classe : { id = "nom unique, jamais réutilisé", use = usage (Z.talentUses, Talents.lua),
-- code = "LyoruneT1;..." (TalentCode.lua) }. id est gardé par le personnage qui suit le build.
-- branch : la branche du jeu, seulement pour une classe qui a deux branches de soin (prêtre : 11608 Discipline, 11615 Sacré).
-- note : une phrase sur le build, traduite (Locales) ; {numéro} : nom du sort, écrit par le jeu dans sa langue. Même code pour deux usages : chacun garde sa ligne et son id.
-- played : parmi les meilleurs joueurs relevés en raid, combien (en %) jouent exactement ce build ; split : sur les 100 meilleurs en PvP, combien
-- ont la même répartition de points. Chiffres du mois Z.healBuildsMonth, à relire à la source avant chaque version ; rien si aucun n'est connu.
-- Drapeau N : aucun ordre connu, le build se pose en une fois, sans halo.

local _, Z = ...

Z.healBuildsMonth = "12/2026"
Z.healBuilds = {
	PRIEST = {
		{ id = "lyorune-priest-discipline-leveling-1", use = "leveling", branch = 11608, code = "LyoruneT1;PRIEST;1;O;29oa229o952dj8129nx229o4129o3329o6329nz129o2329nu129nv529o0329nw12djb529on529or32dj9529oq2;397a2057",
			note = "Pour soigner en donjon pendant la montée de niveau : boucliers et {402174}. Pas prévu pour jouer seul." },
		{ id = "lyorune-priest-discipline-dungeon-1", use = "dungeon", branch = 11608, code = "LyoruneT1;PRIEST;1;N;29nu129nv529nw129nx529nz129o0329o2229o3329o4129o6329o9529oa229oi329ok329om129on529oq12dj812djb5;f1f521d0",
			note = "Boucliers, {402174} et {10060}, avec {15237} pour soigner tout le groupe." },
		{ id = "lyorune-priest-discipline-raid-1", use = "raid", played = 37.7, branch = 11608, code = "LyoruneT1;PRIEST;1;N;29nu129nv529nw129nx529nz129o0329o2329o3329o4129o6329o9529og129oi329ok329on529oq32djb5;ae831ef7",
			note = "Protéger avec les boucliers et {431622}, soigner avec {402174}, aider avec {10060}." },
		{ id = "lyorune-priest-discipline-pvp-1", use = "pvp", split = 44, branch = 11608, code = "LyoruneT1;PRIEST;1;N;29nu129nv529nw129nx529nz129o0329o2329o3329o4129o6329o9529og129oi329ok329on529oq32djb5;ae831ef7",
			note = "Boucliers, {402174} et {10060}. Même build qu'en raid." },
		{ id = "lyorune-priest-holy-leveling-1", use = "leveling", branch = 11615, code = "LyoruneT1;PRIEST;1;O;29oa229nt529or329oq329o9329nx529o3329on529om129ok12djb229oh229oi329oe129of229od529oc329ob129o41;17572244",
			note = "Pour soigner pendant la montée de niveau : {15237}, puis {401859} au bout de l'arbre Sacré." },
		{ id = "lyorune-priest-holy-dungeon-1", use = "dungeon", branch = 11615, code = "LyoruneT1;PRIEST;1;N;29nu129nx529o2329o3329o4129o6329o9529oc329od429oe129of229og129oi329ok329on529oq32djb5;999f1ef5",
			note = "{402174} et boucliers renforcés, avec {14901} pour tirer plus de soins de votre Esprit." },
		{ id = "lyorune-priest-holy-raid-1", use = "raid", played = 16.2, branch = 11615, code = "LyoruneT1;PRIEST;1;N;29nx529o2329o3329o4129o9529ob129oc329od529oe129of229og129oi329ok329on529oq329or22djb5;9bd61f1f",
			note = "{401859} pour le groupe, {14901} pour tirer plus de soins de votre Esprit." },
		{ id = "lyorune-priest-holy-pvp-1", use = "pvp", split = 42, branch = 11615, code = "LyoruneT1;PRIEST;1;N;29nx529o2329o3329o4129o9529ob129oc329od529oe129of229og129oi329ok329on529oq329or22djb5;9bd61f1f",
			note = "{401859} et soins renforcés pour garder votre équipe en vie. Même build qu'en raid." },
	},
	PALADIN = {
		{ id = "lyorune-paladin-holy-leveling-1", use = "leveling", code = "LyoruneT1;PALADIN;1;O;299z52djr2299x3299p1299t5299u12djt2299r2299n12fof229k81299l5299k129ka529k7329k5229k32299w529id229i81;84a021e5",
			note = "Pour soigner en donjon pendant la montée de niveau : {1311606}, puis {1310911}. Pas prévu pour jouer seul." },
		{ id = "lyorune-paladin-holy-dungeon-1", use = "dungeon", code = "LyoruneT1;PALADIN;1;N;299k1299l5299n1299o2299p1299t5299u1299w5299x3299z529k3229k7329k8229k9229ka52djr22djs22djt22fof2;9dab20e4",
			note = "{1311606} et {1310911} pour soigner, {1237268} et {1310905} pour ajouter des dégâts." },
		{ id = "lyorune-paladin-holy-raid-1", use = "raid", played = 21, code = "LyoruneT1;PALADIN;1;N;299k1299l5299n1299o2299p1299r1299t5299u1299w5299x3299z529i8229k3229k5329k7329ka52djr22djt22fof2;95322081",
			note = "{1311606} et {1310911} pour soigner, {20210} au maximum pour économiser le mana." },
		{ id = "lyorune-paladin-holy-pvp-1", use = "pvp", split = 36, code = "LyoruneT1;PALADIN;1;N;299k1299l5299n1299o2299p1299r1299t5299u1299w5299x3299z529i8229k3229k5329k7329ka52djr22djt22fof2;95322081",
			note = "{1311606} pour soigner sans s'arrêter, {26022} pour se déplacer plus vite. Même build qu'en raid." },
	},
	SHAMAN = {
		{ id = "lyorune-shaman-restoration-leveling-1", use = "leveling", code = "LyoruneT1;SHAMAN;1;O;28t5528ta328tf528t8128t7328t4128te528t2128t3328t1528t0128tt528t6528t9328tw5;544b1afc",
			note = "Pour soigner pendant la montée de niveau : {16190}, puis {408521} au bout de l'arbre Restauration." },
		{ id = "lyorune-shaman-restoration-dungeon-1", use = "dungeon", code = "LyoruneT1;SHAMAN;1;O;28t5528ta328tf528t8128t7328t4128t6528t2128te528t3328t0128tt528t9328t1528tw5;52f71afc",
			note = "{408521}, {16178} au maximum et {16190} pour tenir tout le donjon. Même build qu'en raid." },
		{ id = "lyorune-shaman-restoration-raid-1", use = "raid", played = 62.2, code = "LyoruneT1;SHAMAN;1;O;28t5528ta328tf528t8128t7328t4128t6528t2128te528t3328t0128tt528t9328t1528tw5;52f71afc",
			note = "{408521}, {16178} au maximum et {16190} pour tenir les longs combats." },
		{ id = "lyorune-shaman-restoration-pvp-1", use = "pvp", split = 45, code = "LyoruneT1;SHAMAN;1;N;28t0128t1528t2128t3328t4128t5328t7328t8128t9328ta328te528tf528tp128ts228tt528tu228tw528tx2;fa001fbf",
			note = "{408521} et {16188} pour les urgences, {16262} pour se déplacer." },
	},
	DRUID = {
		{ id = "lyorune-druid-restoration-leveling-1", use = "leveling", code = "LyoruneT1;DRUID;1;O;28zi528yi528ye128yc528y8128ya328y7328yh128yg328y9528y6128yk528yn228yl328yo128y5228yb5;9edd1efd",
			note = "Pour soigner pendant la montée de niveau : {18562}, puis {408120} pour soigner le groupe." },
		{ id = "lyorune-druid-restoration-dungeon-1", use = "dungeon", code = "LyoruneT1;DRUID;1;N;28y6128y7328y8128y9528ya328yc528ye128yg328yh128yi528yj528yk528yl228yn228yo128yp228yq128zi5;2a5d20c3",
			note = "Des soins sur la durée pour tout le groupe, avec {408120}, et {18562} pour les urgences. Même build qu'en raid." },
		{ id = "lyorune-druid-restoration-raid-1", use = "raid", played = 18.5, code = "LyoruneT1;DRUID;1;N;28y6128y7328y8128y9528ya328yc528ye128yg328yh128yi528yj528yk528yl228yn228yo128yp228yq128zi5;2a5d20c3",
			note = "Des soins sur la durée pour tout le raid, avec {408120}, et {18562} pour les urgences." },
		{ id = "lyorune-druid-restoration-pvp-1", use = "pvp", split = 20, code = "LyoruneT1;DRUID;1;N;28y6128y7328y8128y9528ya328yc528ye128yg328yh128yi528yj528yk528yl228yn228yo128yp228yq128zi5;2a5d20c3",
			note = "Soigner son équipe en champ de bataille : {408120}, {18562} et {17116}. Même build qu'en raid." },
	},
}
