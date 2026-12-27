-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Data.lua : ce que chaque classe de WoW Forever sait faire.
-- Tout est donné par identifiant de sort : le nom est traduit tout seul (client français ou anglais).

--
-- AJOUTER UNE CLASSE (par exemple si WoW Forever en introduit une) : tout se passe dans ce fichier.
--   1. Z.dispelSpells.MACLASSE  = { Magic = { id }, Curse = { id }, Disease = { id }, Poison = { id } }
--   2. Z.trackedSpells.MACLASSE = { id, id, ... }      -- ses soins sur la durée et boucliers
--      Z.spellRanks[id] = { id, id, ... }             -- leurs autres rangs, s'ils en ont (voir plus bas)
--   3. Z.clickDefaults.MACLASSE = { ["1"] = { id }, ["shift-1"] = { id }, ... }
--   4. Z.resSpells et Z.classRes : son sort de résurrection, s'il en a un
--   5. Z.raidBuffs.MACLASSE : ses buffs à surveiller (de groupe, sur soi, bénédictions, arme, départ selon l'arbre), s'il en a
--   6. Z.uniqueBuffs.MACLASSE : ses buffs à poser sur une seule personne (le tank), s'il en a
--   7. Z.classPower.MACLASSE : sa ressource si ce n'est pas la mana (rage, énergie...) ; une classe absente de
--      cette table compte comme classe à mana (buffs réservés aux joueurs à mana, comme Esprit divin)
--   8. Z.defensives.MACLASSE : ses gros défensifs, montrés sur sa case à tous les soigneurs (onOther = true sur un
--      sort qu'il pose sur un autre joueur : « reçu d'un autre » avec « Distinguer »)
--   9. Z.lockouts.MACLASSE : les affaiblissements qui l'empêchent de relancer un de ses sorts, s'il en a
--  10. Z.groupHeals.MACLASSE : ses soins sans cible (de zone, sur soi, totems), pour « Sorts et raccourcis »
--  11. Z.cooldownSpells.MACLASSE : ses gros sorts à recharge, montrés dans « Mes recharges » même sans raccourci
--  12. Z.groupCooldowns.MACLASSE : ceux que ses alliés voient dans « Recharges du groupe » (s'il a Lyorune)
--  13. Z.totemSlots.MACLASSE : les noms de ses emplacements de totems, si elle en pose (« Mes totems »), et
--      Z.totemIcons.MACLASSE : une image d'exemple par emplacement, pour le dessin des options (facultatif)
--  14. Z.hotSpells.MACLASSE : ses soins sur la durée, montrés sur la barre de vie de leur cible
--  15. Z.otherHots : ajouter ses soins sur la durée (premier rang), pour que les autres soigneurs les voient
--  16. Z.classSkin.MACLASSE : son thème des fenêtres de Lyorune (« Ma classe »), s'il en a un dans UI.lua
--  17. Z.rescueSpells.MACLASSE : ses sorts d'urgence, pour « Sauvetage prêt » (le joueur choisit le sien) ;
--      Z.rescueBlockers[sort] = l'affaiblissement qui l'empêche, s'il y en a un (à mettre aussi dans Z.lockouts, point 9)
--  18. Z.enemySpells.MACLASSE : ses sorts utiles à un soigneur sur un ennemi, rangés par usage (« Mes raccourcis sur : Ennemis »)
-- MACLASSE est le nom interne de la classe en majuscules (PRIEST, DRUID...), affiché par /lyorune erreurs.
-- Toutes ces tables sont facultatives : une classe absente fonctionne quand même (cadres, clics choisis
-- à la main dans les options, dissipation signalée par le jeu). Aucun autre fichier n'est à modifier.

local _, Z = ...

-- Sorts de dissipation : type d'affaiblissement -> sorts qui l'enlèvent
Z.dispelSpells = {
	PRIEST  = { Magic = { 527 }, Disease = { 552, 528 } },              -- Dissipation de la magie, Abolir / Guérison des maladies
	PALADIN = { Magic = { 4987 }, Disease = { 4987, 1152 }, Poison = { 4987, 1152 } }, -- Epuration, Purification
	DRUID   = { Curse = { 2782 }, Poison = { 2893, 8946 } },            -- Délivrance de la malédiction, Abolir / Guérison du poison
	SHAMAN  = { Disease = { 2870 }, Poison = { 526 } },                 -- Guérison des maladies, Guérison du poison
	MAGE    = { Curse = { 475 } },                                      -- Délivrance de la malédiction mineure
}

-- Filtres du jeu : RAID = les affaiblissements que JE peux dissiper (le jeu le sait pour toute classe, même un sort
-- appris en montant de niveau) ; !RAID = tous les autres. Les deux se complètent : ni trou, ni doublon.
-- (RAID_PLAYER_DISPELLABLE voudrait dire « dissipable par quelqu'un du raid » : pas ce qu'on cherche.)
Z.DISPEL_MINE = "HARMFUL|RAID"
Z.DISPEL_OTHERS = "HARMFUL|!RAID"

-- Soins sur la durée des autres soigneurs (réglage « otherHots », éteint au départ) : filtre du jeu = tous les buffs
-- sauf les miens (!PLAYER, même négation que !RAID), puis seulement ces numéros, que le jeu compare même en combat
-- sur un membre du groupe. Premier rang : les autres rangs viennent par le nom (Z.spellRanks, auras déjà vues).
-- Montrés après les miens, bordure grise, dans les dernières places de la rangée de mes soins (Containers.lua).
Z.OTHER_HOTS = "HELPFUL|!PLAYER"
Z.otherHots = {
	139,                                    -- Rénovation
	774,                                    -- Récupération
	8936,                                   -- Rétablissement (sa part sur la durée)
	408120,                                 -- Croissance sauvage (talent de Forever)
	408521,                                 -- Remous (talent de Forever)
	408124,                                 -- Fleur de vie (talent de Forever)
	408514,                                 -- Bouclier de terre (celui d'un autre chaman)
	401859, 401863, 401877,                 -- Prière de guérison (talent de Forever) : le sort, puis l'aura posée (rangs : Z.spellRanks)
}
Z.OTHER_HOT_EDGE = { 0.62, 0.62, 0.62 } -- bordure grise de leurs icônes
Z.OTHER_HOT_BAR = { 0.70, 0.70, 0.70 }  -- leur barre fine, en style barres

-- Mes sorts à suivre sur les cadres (soins sur la durée, boucliers, protections)
Z.trackedSpells = {
	PRIEST  = { 139, 17, 431622, 401859, 6346, 552, 10060, 402004 }, -- Rénovation, Mot de pouvoir : Bouclier, Égide divine, Prière de guérison, Gardien de peur, Abolir maladie, Infusion de puissance, Suppression de la douleur
	DRUID   = { 774, 8936, 408120, 408124, 2893, 29166 }, -- Récupération, Rétablissement, Croissance sauvage, Fleur de vie (talent de Forever), Abolir le poison, Innervation
	PALADIN = { 1022, 6940, 1044, 19752, 1310911, 1328548 }, -- Bénédictions de protection, de sacrifice, de liberté, Intervention divine, Veille de la Lumière, Serment de lumière (sorts de WoW Forever)
	SHAMAN  = { 408521, 408514 },                      -- Remous (talent de Forever), Bouclier de terre
}

-- Mes soins sur la durée, dessinés sur la barre de vie de leur cible (étape 36 c, réglage hotPrediction) :
--   id      : premier rang (les autres rangs : Z.spellRanks, vérifiés par leur nom)
--   every   : secondes entre deux soins ; duration : durée connue (la vraie durée, lue sur l'aura, passe avant)
--   kind    : "hot"     soin régulier sur une cible
--             "after"   part sur la durée d'un sort qui soigne aussi tout de suite (Rétablissement)
--             "channel" coups d'une canalisation, le premier tout de suite (ticks : nombre de coups ; also : numéros
--                       de la canalisation, distincts de ceux du lancement sur WoW Forever ; harms : le sort peut
--                       aussi viser un ennemi, il n'est alors jamais relancé sur moi)
--             "pending" soin qui attend que son porteur soit touché, puis saute (moment inconnu) : dessiné à part,
--                       « en attente », sur son porteur ; suivi quand il saute si le jeu laisse lire l'aura (auras :
--                       numéros de l'aura posée, distincts de ceux du sort sur WoW Forever)
--             "group"   plusieurs cibles : celle que je vise, et les autres seulement quand leur aura se lit
--             "consume" sort qui consomme un de mes soins sur la durée de sa cible (takes : premiers rangs possibles ;
--                       pick = "shortest" : celui qui finit le plus tôt). Hors combat, Lyorune voit lui-même quelle
--                       aura est partie ; la règle ne sert qu'en combat, quand les auras ne se lisent pas.
-- Montant appris par rang, hors combat (Hots.lua). Une classe absente de cette table n'a rien sur la barre.
Z.hotSpells = {
	PRIEST = {
		{ id = 139, every = 3, duration = 15, kind = "hot" },               -- Rénovation
		{ id = 402174, every = 1, duration = 2, ticks = 3, kind = "channel", harms = true, -- Pénitence (talent de Forever)
			also = { 402261, 402277, 1240732, 1240733, 1240734, 1240736, 1316992, 1316994 } },
		{ id = 401859, duration = 30, kind = "pending",                     -- Prière de guérison (talent de Forever)
			auras = { 401863, 401877, 1240848, 1240849 } },
	},
	DRUID = {
		{ id = 774, every = 3, duration = 12, kind = "hot" },               -- Récupération
		{ id = 8936, every = 3, duration = 21, kind = "after" },            -- Rétablissement
		{ id = 408120, every = 1, duration = 7, kind = "group" },           -- Croissance sauvage (talent de Forever)
		{ id = 18562, kind = "consume", takes = { 774, 8936 }, pick = "shortest" }, -- Prompte guérison (règle à revoir en jeu)
	},
	SHAMAN = {
		{ id = 408521, every = 3, kind = "hot" },                           -- Remous (talent de Forever) : durée lue sur l'aura
	},
}

-- Boucliers d'absorption parmi mes sorts suivis : avec le chiffre du bouclier (absorbText), l'ancien affichage
-- des icônes (Auras.lua) écrit sur l'icône ce qui reste à absorber, quand le jeu laisse lire l'aura. Tous rangs.
Z.absorbSpells = { 17, 431622 }                       -- Mot de pouvoir : Bouclier, Égide divine

-- Autres rangs des sorts suivis : sur WoW Forever, chaque rang a son propre numéro, et les conteneurs d'auras
-- du jeu (Containers.lua) ne montrent que les numéros donnés. Avec tous les rangs, un rang inférieur lancé
-- exprès (macro) ou un rang appris en plein combat s'affiche aussitôt. Un numéro dont le nom, lu dans le jeu,
-- n'est pas celui du sort est ignoré (Z:BuildData) : une erreur ici ne peut rien afficher de faux.
Z.spellRanks = {
	[139]  = { 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315,       -- Rénovation
		425268, 425269, 425270, 425271, 425272, 425273, 425274, 425275, 425276, 425277 }, -- et ses numéros de Forever
	[17]   = { 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 },      -- Mot de pouvoir : Bouclier
	[774]  = { 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299,   -- Récupération
		417057, 417058, 417059, 417060, 417061, 417062, 417063, 417064, 417065, 417066, 417068 }, -- et ses numéros de Forever
	[8936] = { 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858,                -- Rétablissement
		436937, 436938, 436939, 436940, 436942, 436943, 436944, 436945, 436946 }, -- et ses numéros de Forever
	[1022] = { 5599, 10278 },                                                  -- Bénédiction de protection
	[6940] = { 20729 },                                                        -- Bénédiction de sacrifice
	[408521] = { 1239242, 1239243, 22419, 405168, 405194, 405321, 405324, 409954 }, -- Remous : rangs 2 et 3, autres numéros
	[29166] = { 456195 },                                                      -- Innervation (variante trouvée dans le jeu)
	[401859] = { 1240826, 1240827 },                                           -- Prière de guérison : rangs 2 et 3 (lancement)
	[6346]  = { 459699 },                                                      -- Gardien de peur (numéro de Forever)
	[19752] = { 19753 },                                                       -- Intervention divine : l'aura posée sur la cible
	[25780] = { 407627 },                                                      -- Fureur vertueuse (numéro de Forever)
	[408514] = { 974, 408519, 409947, 379 },                                   -- Bouclier de terre (autres numéros du jeu)
	[408124] = { 408245, 408246, 409824 },                                     -- Fleur de vie (autres numéros du jeu)
	[402004] = { 402839 },                                                     -- Suppression de la douleur (autre numéro du jeu)
	[401877] = { 1240848, 1240849 },                                           -- Prière de guérison : rangs 2 et 3 (aura posée)
	[408120] = { 1238214, 1238215, 409810 },                                   -- Croissance sauvage : rangs 2 et 3, autre numéro
	[402174] = { 1240720, 1240721, 1316995 },                                  -- Pénitence (lancement) : rangs 2 à 4
	[1310911] = { 1311590, 1311595, 1310909, 1311593, 1311597 },               -- Veille de la Lumière : rangs 2 et 3, le buff laissé (rangs 1 à 3)
	-- Buffs de Z.raidBuffs et Z.uniqueBuffs : le jeu les dessine en combat sur les cases (Containers.lua, repères
	-- des buffs), seulement aux numéros donnés. Vérifiés hors jeu (addons portés sur Forever).
	[1243]  = { 1244, 1245, 2791, 10937, 10938 },                              -- Mot de pouvoir : Robustesse
	[21562] = { 21564, 450086 },                                               -- Prière de robustesse (et son numéro de Forever)
	[14752] = { 14818, 14819, 27841 },                                         -- Esprit divin
	[976]   = { 10957, 10958 },                                                -- Protection contre l'Ombre
	[588]   = { 7128, 602, 1006, 10951, 10952 },                               -- Feu intérieur
	[2652]  = { 19261, 19262, 19264, 19265, 19266 },                           -- Toucher de faiblesse
	[18137] = { 19308, 19309, 19310, 19311, 19312 },                           -- Garde de l'ombre
	[19740] = { 19834, 19835, 19836, 19837, 19838, 25291 },                    -- Bénédiction de puissance
	[19742] = { 19850, 19852, 19853, 19854, 25290 },                           -- Bénédiction de sagesse
	[20911] = { 20912, 20913, 20914 },                                         -- Bénédiction du sanctuaire
	[465]   = { 10290, 643, 10291, 1032, 10292, 10293 },                       -- Aura de dévotion
	[7294]  = { 10298, 10299, 10300, 10301 },                                  -- Aura de vindicte
	[19876] = { 19895, 19896 },                                                -- Aura de résistance à l'Ombre
	[19888] = { 19897, 19898 },                                                -- Aura de résistance au Givre
	[19891] = { 19899, 19900 },                                                -- Aura de résistance au Feu
	[324]   = { 325, 905, 945, 8134, 10431, 10432 },                           -- Bouclier de foudre
	[1126]  = { 5232, 6756, 5234, 8907, 9884, 9885 },                          -- Marque du fauve
	[21849] = { 21850 },                                                       -- Don du fauve
	[467]   = { 782, 1075, 8914, 9756, 9910 },                                 -- Épines
	[1459]  = { 1460, 1461, 10156, 10157 },                                    -- Intelligence des arcanes
	[25782] = { 25916 },                                                       -- Bénédiction de puissance supérieure
	[25894] = { 25918 },                                                       -- Bénédiction de sagesse supérieure
}

-- Le même sort sous un autre nom dans certaines langues (l'Intelligence des arcanes change de nom après le rang 1 en
-- portugais) : ces numéros passent sans le contrôle du nom. Noms des neuf langues comparés, build 71619 (wago.tools, SpellName).
Z.sameSpell = {
	[1460] = true, [1461] = true, [10156] = true, [10157] = true,          -- Intelligence des arcanes, rangs 2 à 5
	[456195] = true, [22419] = true, [459699] = true, [407627] = true,     -- Innervation, Remous, Gardien de peur, Fureur vertueuse
	[24355] = true, [29007] = true, [446714] = true, [468767] = true, [1330734] = true, -- Boisson
}

-- Actions proposées à toutes les classes, en plus des sorts (C18) : les clics de départ prennent le clic gauche et
-- le clic droit : Cibler et Menu du joueur ont donc leur ligne, sur Alt (pris par aucun clic de départ). Posées
-- seulement sur une combinaison libre (Z.AddClickActions, Clicks.lua), au premier lancement et à la mise à jour.
Z.clickActions = { ["alt-1"] = "@target", ["alt-2"] = "@menu" }

-- Clics proposés au premier lancement. Pour chaque case, le premier sort connu de la liste est retenu.
-- Clé : touche de modification + numéro du bouton (1 gauche, 2 droit, 3 milieu).
Z.clickDefaults = {
	PRIEST = {
		["1"] = { 2061, 2054, 2050 },      -- Soins rapides, sinon Soins, sinon Soins inférieurs
		["shift-1"] = { 2060, 2054 },      -- Soins supérieurs
		["2"] = { 139 },                   -- Rénovation
		["shift-2"] = { 17 },              -- Mot de pouvoir : Bouclier
		["ctrl-1"] = { 401859 },           -- Prière de guérison
		["3"] = { 527 },                   -- Dissipation de la magie
		["shift-3"] = { 552, 528 },        -- Abolir maladie
		["ctrl-2"] = { 2006 },             -- Résurrection
	},
	DRUID = {
		["1"] = { 5185 },                  -- Toucher guérisseur
		["shift-1"] = { 8936 },            -- Rétablissement
		["2"] = { 774 },                   -- Récupération
		["shift-2"] = { 18562 },           -- Prompte guérison
		["ctrl-1"] = { 408120 },           -- Croissance sauvage
		["3"] = { 2782 },                  -- Délivrance de la malédiction
		["shift-3"] = { 2893, 8946 },      -- Abolir le poison
		["ctrl-2"] = { 20484, 1237950 },   -- Renaissance, Ressusciter
	},
	PALADIN = {
		["1"] = { 19750, 635 },            -- Eclair lumineux
		["shift-1"] = { 635 },             -- Lumière sacrée
		["2"] = { 4987, 1152 },            -- Epuration
		["shift-2"] = { 1022 },            -- Bénédiction de protection
		["3"] = { 633 },                   -- Imposition des mains
		["ctrl-2"] = { 7328 },             -- Rédemption
	},
	SHAMAN = {
		["1"] = { 331 },                   -- Vague de soins
		["shift-1"] = { 8004 },            -- Vague de soins inférieurs
		["2"] = { 1064 },                  -- Salve de guérison
		["shift-2"] = { 408521, 22419 },   -- Remous
		["ctrl-1"] = { 408514 },           -- Bouclier de terre
		["3"] = { 526 },                   -- Guérison du poison
		["shift-3"] = { 2870 },            -- Guérison des maladies
		["ctrl-2"] = { 2008 },             -- Esprit ancestral
	},
	MAGE = {
		["3"] = { 475 },                   -- Délivrance de la malédiction mineure
	},
}

-- Soins sans cible (de zone, sur soi, totems) : le jeu ne les dit pas « utilisables sur un allié », mais
-- « Sorts et raccourcis » les propose quand même (Z:KnownSpells), comme tous les sorts de ma classe listés
-- dans ce fichier. Numéros vérifiés hors jeu (addons portés sur Forever) ; un sort que je
-- ne connais pas n'est pas proposé.
Z.groupHeals = {
	PRIEST = { 15237, 596, 13908 },     -- Nova sacrée, Prière de soins, Prière du désespoir
	DRUID  = { 740 },                   -- Tranquillité
	SHAMAN = { 5394, 16190 },           -- Totem guérisseur, Totem de vague de mana
}

-- Gros sorts à recharge (« Mes recharges », Cooldowns.lua) : montrés dès qu'ils sont connus, même sans raccourci.
-- Les sorts de mes raccourcis dont la recharge dépasse la recharge globale s'y ajoutent tout seuls : cette liste
-- ne sert qu'aux sorts qu'on lance d'une barre (Innervation, Rapidité de la nature...). Numéros vérifiés hors jeu
-- (addons portés sur Forever) ; un sort inconnu ou sans recharge n'apparaît pas.
Z.cooldownSpells = {
	PRIEST  = { 402261, 401859, 6346, 10060, 14751, 13908 }, -- Pénitence, Prière de guérison, Gardien de peur, Infusion de puissance, Focalisation intérieure, Prière du désespoir
	DRUID   = { 18562, 408120, 29166, 17116, 20484, 740 },   -- Prompte guérison, Croissance sauvage, Innervation, Rapidité de la nature, Renaissance, Tranquillité
	PALADIN = { 20473, 633, 1022, 6940, 1044, 20216, 642, 19752 }, -- Choc sacré, Imposition des mains, Bénédictions de protection, de sacrifice, de liberté, Faveur divine, Bouclier divin, Intervention divine
	SHAMAN  = { 408521, 16188, 16190 },                      -- Remous, Rapidité de la nature, Totem de vague de mana
}

-- Recharges du groupe : les sorts qui comptent pour les autres (résurrection en combat, mana, protection posée
-- sur un allié, gros soin de groupe). Chacun annonce les siens à ses alliés qui ont Lyorune ; un numéro absent
-- de cette liste n'est jamais accepté d'un autre joueur. Tous sont aussi dans Z.cooldownSpells.
Z.groupCooldowns = {
	PRIEST  = { 10060, 6346 },               -- Infusion de puissance, Gardien de peur
	DRUID   = { 20484, 29166, 740 },         -- Renaissance, Innervation, Tranquillité
	PALADIN = { 633, 1022, 6940, 19752 },    -- Imposition des mains, Bénédictions de protection et de sacrifice, Intervention divine
	SHAMAN  = { 16190 },                     -- Totem de vague de mana
}

-- Sorts d'urgence (« Sauvetage prêt », Rescue.lua, 1.75.0) : leur icône paraît au centre de la case d'un joueur sous
-- le seuil de vie basse, en combat, quand le sort ne recharge pas. Le joueur choisit le sien parmi ceux qu'il connaît
-- (le premier de la liste au départ). Premier rang ; les autres sont suivis par le nom. Numéros vérifiés hors jeu
-- (liste des sorts de Forever d'un addon porté) : Pénitence 402174 est le sort lancé (Z.hotSpells, plus haut).
-- Mot de pouvoir : Bouclier en dernier : pris d'office seulement par un prêtre qui ne connaît aucun des deux autres.
Z.rescueSpells = {
	PRIEST  = { 402004, 402174, 17 },        -- Suppression de la douleur, Pénitence, Mot de pouvoir : Bouclier
	DRUID   = { 17116, 18562 },              -- Rapidité de la nature, Prompte guérison
	PALADIN = { 633, 1022, 20473 },          -- Imposition des mains, Bénédiction de protection, Choc sacré
	SHAMAN  = { 16188, 408521 },             -- Rapidité de la nature, Remous
}
-- Ceux qu'un affaiblissement du joueur soigné empêche (un de Z.lockouts) : son icône grise couvre alors celle du
-- sauvetage (Containers.lua). Vérifié dans les tables du client (build 71619) : Longanimité (60 s) bloque la Bénédiction
-- de protection, mais ni l'Imposition des mains ni le Choc sacré ; Âme affaiblie (15 s), le Bouclier.
Z.rescueBlockers = { [17] = 6788, [1022] = 25771 }

-- Sorts utiles à un soigneur sur un ennemi (1.78.0) : la fenêtre de choix d'un sort d'ennemi les range par usage, dans cet
-- ordre ; seuls les sorts connus paraissent, et les autres sorts offensifs du grimoire suivent dans « Autres sorts ». Les
-- sorts de DPS (arbres Ombre, Vindicte, Élémentaire, Équilibre) n'y sont pas. Premier rang ; les autres se retrouvent par le
-- nom. Numéros et cibles vérifiés dans les tables du client Forever (build 71619), pas encore en jeu.
Z.enemyUses = { { "ATTACK", "Attaquer" }, { "INTERRUPT", "Interrompre" }, { "CONTROL", "Contrôler" }, { "PURGE", "Retirer un buff" } }
Z.enemySpells = {
	PRIEST = {
		ATTACK = { 402174, 585, 14914, 589 }, -- Pénitence (Discipline), Châtiment, Flammes sacrées, Mot de l'ombre : Douleur
		CONTROL = { 9484 },                   -- Entraves des morts-vivants
		PURGE = { 527 },                      -- Dissipation de la magie
	},
	DRUID = {
		ATTACK = { 5176, 770 },               -- Colère, Lucioles
		CONTROL = { 339, 2637, 2908 },        -- Sarments, Hibernation, Apaiser les animaux
	},
	PALADIN = {
		ATTACK = { 20271, 20473 },            -- Jugement, Horion sacré
		CONTROL = { 853, 2878 },              -- Marteau de la justice, Renvoi des morts-vivants
	},
	SHAMAN = {
		INTERRUPT = { 8042 },                 -- Horion de terre
		CONTROL = { 8056 },                   -- Horion de givre
		PURGE = { 370 },                      -- Expiation
	},
}

-- Emplacements de totems (« Mes totems », Totems.lua) : un nom par emplacement du jeu (GetTotemInfo 1, 2...), dans
-- l'ordre de la rangée. Vérifié hors jeu (addon porté sur Forever) : 1 Feu, 2 Terre, 3 Eau, 4 Air.
Z.totemSlots = {
	SHAMAN = { "Feu", "Terre", "Eau", "Air" },
}
-- Image d'exemple de chaque emplacement, dans le même ordre (dessin « Recharges et totems » des options) : Totem
-- incendiaire, Totem de peau de pierre, Totem guérisseur, Totem de glèbe. Noms d'icônes vérifiés hors jeu.
Z.totemIcons = {
	SHAMAN = { "Interface\\Icons\\Spell_Fire_SearingTotem", "Interface\\Icons\\Spell_Nature_StoneSkinTotem",
		"Interface\\Icons\\INV_Spear_04", "Interface\\Icons\\Spell_Nature_InvisibilityTotem" },
}

-- Sorts de résurrection (toutes classes), pour l'annonce « je ressuscite untel »
Z.resSpells = { 2006, 7328, 2008, 20484, 1237950 } -- Résurrection, Rédemption, Esprit ancestral, Renaissance, Ressusciter

-- Résurrection de chaque classe (option « le même clic relève un mort »). combat = utilisable en combat.
Z.classRes = {
	PRIEST = { 2006 }, PALADIN = { 7328 }, SHAMAN = { 2008 },
	DRUID = { 1237950, combat = 20484 },
}

-- Arbres de talents de chaque classe et leur rôle (numéro de groupe C_Traits du jeu ; Roles.lua). L'arbre le plus rempli
-- est la spécialisation : la mienne (Z.MySpec) ou celle d'un joueur du groupe (Z.UnitSpec). Numéros vérifiés hors jeu
-- (bibliothèque de spécialisations d'un addon porté sur Forever).
-- false : pas de rôle fixe (Combat farouche : ours tank ou félin DPS), le rôle du jeu reste.
-- Ajouter une classe : ses arbres ici ; leur nom et leur icône viennent du jeu.
Z.classTrees = {
	WARRIOR = { [11650] = "DAMAGER", [11657] = "DAMAGER", [11670] = "TANK" },    -- Armes, Fureur, Protection
	PALADIN = { [11486] = "HEALER",  [11541] = "TANK",    [11559] = "DAMAGER" }, -- Sacré, Protection, Vindicte
	HUNTER  = { [11372] = "DAMAGER", [11371] = "DAMAGER", [11370] = "DAMAGER" }, -- Maîtrise des bêtes, Précision, Survie
	ROGUE   = { [11580] = "DAMAGER", [11573] = "DAMAGER", [11572] = "DAMAGER" }, -- Assassinat, Combat, Finesse
	PRIEST  = { [11608] = "HEALER",  [11615] = "HEALER",  [11622] = "DAMAGER" }, -- Discipline, Sacré, Ombre
	SHAMAN  = { [11326] = "DAMAGER", [11363] = "DAMAGER", [11362] = "HEALER" },  -- Élémentaire, Amélioration, Restauration
	MAGE    = { [11582] = "DAMAGER", [11594] = "DAMAGER", [11601] = "DAMAGER" }, -- Arcanes, Feu, Givre
	WARLOCK = { [11629] = "DAMAGER", [11636] = "DAMAGER", [11637] = "DAMAGER" }, -- Affliction, Démonologie, Destruction
	DRUID   = { [11328] = "DAMAGER", [11347] = false,     [11340] = "HEALER" },  -- Équilibre, Combat farouche, Restauration
}
-- Le rôle d'un arbre par son numéro seul
Z.talentTrees = {}
for _, trees in pairs(Z.classTrees) do
	for tree, role in pairs(trees) do Z.talentTrees[tree] = role end
end

-- Classes dont les talents passent avant le rôle donné par le jeu (C43) : sur Forever, le jeu change le rôle du druide
-- selon sa forme et ne le remet pas en forme normale. Pour les autres, le rôle du jeu passe d'abord (un guerrier
-- Armes inscrit comme tank reste tank) ; leurs talents servent quand le jeu ne donne aucun rôle.
Z.talentRoles = { DRUID = true }

-- Ressource de la classe quand ce n'est pas la mana : numéro et nom du jeu (Enum.PowerType). Sert au mode test,
-- et sur les vraies cases quand le jeu garde la ressource secrète et qu'aucune n'est encore connue.
Z.classPower = { WARRIOR = { 1, "RAGE" }, ROGUE = { 3, "ENERGY" }, HUNTER = { 2, "FOCUS" } }

-- Thème des fenêtres de Lyorune pris par « Ma classe » (Général et aide, Fenêtres de Lyorune) : un nom de UI.skins
-- (UI.lua). Une classe absente prend Moderne. Le prêtre prend Lumière ; Prêtre (Ombre) se choisit dans la liste.
Z.classSkin = { DRUID = "DRUID", PRIEST = "PRIEST", PALADIN = "PALADIN", SHAMAN = "SHAMAN" }

-- Buffs à surveiller hors combat (panneau des buffs manquants, icône grise sur la case). Une ligne par buff :
--   { simple, groupe }   le sort simple, puis sa version de groupe s'il en a une (Prière de robustesse...)
--   any = { id }         d'autres sorts qui comptent aussi : un joueur qui en porte un n'a besoin de rien
--                        (le premier sort connu de la ligne est lancé)
--   self = true          sur moi seulement (Feu intérieur, boucliers du chaman)
--   mana = true          seulement les joueurs à mana : les classes absentes de Z.classPower
--   everyone = true      avec mana : tout le monde si le joueur le choisit (réglage « spiritAll » : l'Esprit rend aussi de la vie)
--   blessing = { id }    bénédictions : chaque joueur en veut une de moi ; laquelle : grille « Bénédiction par
--                        joueur » (Z.blessingSlots), sans reprendre celle qu'un autre paladin a posée ou annoncée
--                        (Z.BlessingFor, BuffAssign.lua)
--   weapon = { id }      enchantement de mon arme principale (le jeu le dit à part, pas dans les auras) : le
--                        dernier que j'ai lancé, sinon le premier connu de la liste
--   aura = { id }        auras du paladin, aspects du chasseur : une des miennes suffit (celle d'un autre joueur ne
--                        compte pas) ; la dernière lancée est proposée, sinon le départ
--   oneEach = true       (avec aura) le jeu ne garde qu'une aura de chaque sorte sur un joueur : celle qu'un autre
--                        paladin fait déjà porter rend la mienne inutile, une autre de ma liste est proposée
--                        (réglage « auraOther », Z.AuraFor)
--   last = { id }        boucliers du chaman, armures du mage : un seul suffit ; le dernier lancé, sinon le départ
--   start = { [arbre] = { id } }  départ d'une ligne weapon, aura ou last pour cette spécialisation (Z.talentTrees) :
--                        le premier connu ; false : rien de proposé tant que je n'en ai pas lancé un moi-même.
--                        Arbre absent, ou aucun sort connu : le premier connu de la ligne
--   tank = true          seulement si ma spécialisation est celle d'un tank, ou si le groupe me donne ce rôle
--   duration = 180       sa durée en secondes, pour la mémoire des buffs tant que le jeu ne l'a jamais laissé lire
--   usable = true        seulement quand le jeu dit le sort lançable (assez de rage) : jamais un rappel impossible
--   title = "..."        nom de la ligne dans « Mes buffs », quand celui de ses sorts serait trop long
--   Un sort passif sur ce client (Augure de clarté) n'est jamais proposé (Z.IsPassive).
--   racial = true       sort de race : absent de « Mes buffs » si mon personnage ne l'a pas
--   La version de groupe a sa propre ligne dans « Mes buffs » (réglage buffWatch[son numéro]) : décochée, le
--   panneau ne propose que la version simple, joueur par joueur (aucun composant dépensé) ; seule cochée, des
--   lignes « Groupe N » seulement (sans composant : la version simple, sinon rien ne pourrait être lancé).
--   pve = false, pvp = false : décoché au départ dans « Mes buffs » (options), en JcE ou en JcJ. Aucun buff ne
--                        l'est aujourd'hui : tous sont actifs au départ (demande de l'auteur, 22 novembre 2026)
--   raid = true         la version de groupe touche tout le raid sur Forever (infobulle du jeu : « tous les membres du
--                        groupe et du raid »), pas seulement le groupe de 5 de la cible : une seule ligne « Tout le
--                        raid » (C58). Sans lui, une ligne « Groupe N » par sous-groupe, comme sur Classic.
-- Le premier numéro de la ligne la désigne dans le réglage « buffWatch ». Numéros vérifiés hors jeu (addons
-- portés sur Forever) ; un sort que je ne connais pas est ignoré (Z.Knows).
Z.raidBuffs = {
	PRIEST = {
		{ 1243, 21562, raid = true },   -- Mot de pouvoir : Robustesse, Prière de robustesse
		{ 14752, 27681, mana = true, everyone = true, raid = true }, -- Esprit divin, Prière d'Esprit
		{ 976, 27683, raid = true },    -- Protection contre l'Ombre, Prière de protection contre l'Ombre
		{ 588, self = true },           -- Feu intérieur
		{ 2652, self = true, racial = true },  -- Toucher de faiblesse (sort de race)
		{ 18137, self = true, racial = true }, -- Garde de l'ombre (sort de race)
	},
	PALADIN = {
		{ blessing = { 19740, 19742, 20217, 20911 }, -- Bénédictions de puissance, de sagesse, des rois, du sanctuaire
		  greater = { 25782, 25894, 25898, 25899 } }, -- leurs versions supérieures (toute une classe du raid, 1 heure comme la
		                                -- simple ; réglage « greaterBlessings »), dans le même ordre : celle d'un autre
		                                -- paladin vaut la simple (jamais proposée par-dessus) ; une absente du jeu est ignorée
		{ 25780, self = true, tank = true }, -- Fureur vertueuse (menace : un soigneur ou un DPS n'en veut pas)
		{ aura = { 465, 19746, 7294, 20218, 19876, 19888, 19891 }, self = true, oneEach = true, -- Auras : dévotion, concentration,
		                                -- vindicte, sainteté, résistance à l'ombre, au givre, au feu
		  start = { [11541] = { 7294 }, [11559] = { 7294 } } }, -- Protection et Vindicte : aura de vindicte
	},
	SHAMAN = {
		{ last = { 408510, 324 }, self = true, -- Bouclier d'eau, Bouclier de foudre
		  start = { [11326] = { 324 }, [11363] = { 324 } } }, -- Élémentaire et Amélioration : foudre
		{ weapon = { 8024, 8017, 8232, 8033 }, self = true, -- Arme Langue de feu, Croque-roc, Furie-des-vents, Arme de givre
		  -- Amélioration : Furie-des-vents, sinon Croque-roc ; Restauration : rien, aucune n'aide un soigneur et
		  -- Croque-roc attire les monstres
		  start = { [11326] = { 8024, 8017 }, [11363] = { 8232, 8017 }, [11362] = false } },
	},
	DRUID  = {
		{ 1126, 21849, raid = true },   -- Marque du fauve, Don du fauve
		{ 16864, self = true },         -- Augure de clarté (ignoré s'il est passif sur ce client)
	},
	MAGE   = {
		{ 1459, 23028, mana = true, raid = true }, -- Intelligence des arcanes, Illumination des arcanes
		{ last = { 6117, 7302, 168 }, self = true, title = "Armure (la dernière lancée)" }, -- Armure du mage, de glace, de givre
	},
	WARLOCK = { { 706, any = { 687 }, self = true } },  -- Armure démoniaque, ou Peau de démon
	WARRIOR = { { 6673, self = true, usable = true, duration = 180 } }, -- Cri de guerre (10 de rage, 3 minutes)
	HUNTER = {
		{ 19506, self = true, duration = 1800 }, -- Aura de précision (tout le groupe autour de moi)
		-- Aspects : du faucon, du singe, de la bête, de la nature ; du guépard et de la meute (déplacement) comptent
		-- comme présents, jamais proposés
		{ aura = { 13165, 13163, 13161, 20043 }, any = { 5118, 13159 }, self = true, title = "Aspect (le dernier lancé)" },
	},
	-- ROGUE : ses poisons sont des objets de sac, pas des sorts ; rien ici
}

-- Buffs à poser sur une seule personne, hors combat : le panneau des buffs manquants les propose pour le
-- tank, ou pour le joueur choisi par /lyorune porteur. Rien n'est proposé tant que le mien est sur quelqu'un,
-- ni pendant son temps de recharge. Un numéro seul, ou { id, pve = false, pvp = false } comme plus haut.
Z.uniqueBuffs = {
	SHAMAN  = { 408514 },                             -- Bouclier de terre
	DRUID   = { 467 },                                -- Épines
	PRIEST  = { 6346 },                               -- Gardien de peur
	PALADIN = { 1328548 },                            -- Serment de lumière (talent de WoW Forever)
}

-- Bénédiction proposée à chaque joueur (paladin) : la première que je connais de sa ligne. Ligne choisie dans
-- cet ordre : TANK (rôle du joueur), le nom de sa classe, MANA (classe à mana), puis OTHER.
Z.blessingFor = {
	TANK   = { 20217, 20911, 19740 }, -- Rois, Sanctuaire, Puissance
	HUNTER = { 20217, 19740 },        -- Rois (Puissance ne donne que de la puissance au corps à corps), Puissance
	MANA   = { 19742, 20217 },        -- Sagesse, Rois
	OTHER  = { 19740, 20217 },        -- Puissance, Rois
}
-- Départ propre à une spécialisation connue (Z.UnitSpec), avant celui de la classe. La grille du joueur passe avant.
Z.blessingForTree = {
	[11559] = { 19740, 20217 },       -- paladin Vindicte, au corps à corps : Puissance, Rois
}

-- Grille « Bénédiction par joueur » (Mes buffs, paladin) : une ligne par type de joueur, dans cet ordre. Rôle du
-- joueur d'abord (TANK, HEALER), sinon sa classe. Une classe ajoutée au jeu : une entrée de plus ici, et son nom
-- dans Z.blessingSlotNames. Départ d'une ligne : Z.blessingFor[ligne], sinon MANA (soigneur, classe à mana) ou OTHER.
Z.blessingSlots = { "TANK", "HEALER", "WARRIOR", "ROGUE", "HUNTER", "PALADIN", "SHAMAN", "DRUID", "PRIEST", "MAGE", "WARLOCK" }
Z.blessingSlotNames = { TANK = "Tanks", HEALER = "Soigneurs", WARRIOR = "Guerrier", ROGUE = "Voleur", HUNTER = "Chasseur",
	PALADIN = "Paladin", SHAMAN = "Chaman", DRUID = "Druide", PRIEST = "Prêtre", MAGE = "Mage", WARLOCK = "Démoniste" }
-- Une ligne de bénédiction supérieure : toute une classe (« Guerriers (4) »)
Z.blessingClassNames = { WARRIOR = "Guerriers", ROGUE = "Voleurs", HUNTER = "Chasseurs", PALADIN = "Paladins", SHAMAN = "Chamans",
	DRUID = "Druides", PRIEST = "Prêtres", MAGE = "Mages", WARLOCK = "Démonistes" }
-- Bénédictions utiles seulement aux joueurs à mana (Sagesse) : jamais proposées à un guerrier ou un voleur, même
-- quand un autre paladin a déjà posé toutes les autres
Z.manaBlessings = { [19742] = true }

-- Gros défensifs, posés par n'importe quel joueur : leur icône va sur la case de celui qui les porte (réglage
-- « showDefensives »), même en combat (Containers.lua). Une ligne par sort : le premier numéro, puis les autres
-- numéros du même sort sur WoW Forever (rangs, doubles propres au jeu), trouvés par une recherche dans le jeu
-- le 21 novembre 2026. Un numéro dont le nom, lu dans le jeu, n'est pas celui du premier est ignoré (Z:BuildData).
-- Absents de ce client : Esprit gardien, Écorce de fer, Instincts de survie, Bénédiction de salut. Cape d'ombre,
-- Suppression de la douleur et Rage du chaman, notées absentes le 21 novembre, existent bien (numéros relevés le
-- 7 décembre 2026, à confirmer en jeu). RACIAL : les sorts de race, ITEMS : les objets, pour toutes les classes.
-- onOther : un sort posé sur un autre joueur. Avec « Distinguer » (réglage « defStyle », 1.75.0), il paraît « reçu
-- d'un autre », liseré or. Le jeu ne dit pas aux addons qui a lancé une aura, sauf « vous » (filtre PLAYER) : un
-- paladin qui se pose sa propre Bénédiction de protection paraît donc « reçu d'un autre » aux autres soigneurs.
Z.defensives = {
	WARRIOR = {
		{ 871, 15062, 29061, 1277424 },     -- Mur protecteur
		{ 12975, 12976 },                   -- Dernier rempart
	},
	PALADIN = {
		{ 642, 659, 1020, 13874 },          -- Bouclier divin
		{ 498, 5573, 13007, 27778, 27779, 458312, 458371, 1213300 }, -- Protection divine
		{ 1022, 5599, 10278, 442948, onOther = true }, -- Bénédiction de protection
		{ 6940, 20729, onOther = true },    -- Bénédiction de sacrifice
	},
	PRIEST  = { { 402004, 402839, onOther = true } }, -- Suppression de la douleur
	ROGUE   = { { 5277, 4086, 15087 }, { 462873 } }, -- Évasion, Cape d'ombre
	SHAMAN  = { { 433255 } },               -- Rage du chaman
	-- Écorce ; Régénération frénétique (22842, nom sur Forever à confirmer en jeu)
	DRUID   = { { 22812, 20655, 428713, 1289128 }, { 22842 } },
	MAGE    = { { 11958, 27619 } },         -- Bloc de glace
	HUNTER  = { { 19263 } },                -- Dissuasion
	RACIAL  = { { 20594, 7020 } },          -- Forme de pierre (nain)
	-- Invulnérabilité : potion d'invulnérabilité limitée, insensible aux coups physiques 6 s (3169, vu pour Classic,
	-- nom sur Forever à confirmer en jeu)
	ITEMS   = { { 3169 } },
}
Z.DEFENSIVE_COUNT = 2 -- gros défensifs montrés au plus sur une case (Barre, Bandeau)
-- Tuile et Carré : un seul, au coin bas droit (refonte des icônes, point C), les affaiblissements gardent leur place
function Z.DefensiveCount()
	local shape = Z:Shape()
	return shape.defensives or (shape.inline and Z.DEFENSIVE_COUNT or 1)
end

-- Affaiblissements qui m'empêchent de relancer un de mes sorts sur ce joueur, posés par n'importe qui : leur
-- icône, assombrie, suit la rangée de mes soins (réglage « showLockouts »), même en combat (Containers.lua).
-- Une ligne par affaiblissement, comme les gros défensifs : le premier numéro, puis ses doubles éventuels.
Z.lockouts = {
	PRIEST = { { 6788 } },                  -- Âme affaiblie (après Mot de pouvoir : Bouclier)
	PALADIN = { { 25771 } },                -- Longanimité (après Bouclier divin, Protection divine, Bénédiction de protection)
}
-- Les sorts qui les posent (le mode test les fait venir après ces sorts, comparés par leur nom : tous les rangs)
Z.lockoutAfter = {
	PRIEST = { 17 },                        -- Mot de pouvoir : Bouclier
	PALADIN = { 642, 498, 1022 },           -- Bouclier divin, Protection divine, Bénédiction de protection
}
Z.LOCKOUT_COUNT = 1 -- affaiblissements de ce genre montrés au plus sur une case

-- Affaiblissements « Toujours montrés » au départ, à toutes les classes et dans les trois modes de « Affaiblissements
-- affichés » : utiles à un soigneur sans être dissipables. Le joueur peut les décocher, ou en cocher d'autres
-- (Z.db.shownDebuffs, par numéro). Sa propre classe les voit au bout de ses soins (Z.lockouts), jamais deux fois.
Z.shownDebuffs = {
	6788,  -- Âme affaiblie : pas de nouveau Mot de pouvoir : Bouclier, quel que soit le prêtre
	25771, -- Longanimité : pas de nouvelle Bulle ni de Bénédiction de protection
}
Z.shownDefault = {}
for _, id in ipairs(Z.shownDebuffs) do Z.shownDefault[id] = true end

-- Boisson : un soigneur qui boit le montre sur sa case, à côté de sa mana basse (réglage « drinkHealers »).
-- Les numéros des boissons du jeu (eau de chaque niveau, eau invoquée) ; ceux dont le nom, lu dans le jeu,
-- n'est pas celui du premier sont ignorés (Z:BuildData).
-- Liste complétée par la recherche dans le jeu du 21 novembre 2026 (build 71037) : 18 numéros nommés « Boisson ».
Z.drinkSpells = { 430, 431, 432, 1133, 1135, 1137, 10250, 22734, 24355, 25696, 26261, 26402, 26473, 26475, 29007,
	446714, 468767, 1330734 }

-- Affaiblissements sans intérêt pour un soigneur, jamais dans la rangée des affaiblissements
Z.ignoredDebuffs = {
	[11196] = true, -- Bandé récemment
	[15007] = true, -- Mal de résurrection
	[26013] = true, -- Déserteur
}

function Z.SpellName(id)
	return C_Spell.GetSpellName(id)
end

-- Ce numéro est-il un rang, ou un autre numéro, du sort qui porte ce nom ?
function Z.IsRankOf(id, name)
	local own = Z.SpellName(id)
	return own ~= nil and (own == name or Z.sameSpell[id] == true)
end

function Z.Knows(id)
	if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) then return true end
	if IsPlayerSpell and IsPlayerSpell(id) then return true end
	local name = C_Spell.GetSpellName(id)
	-- un sort appris à un rang supérieur se retrouve par son nom
	return name ~= nil and C_SpellBook ~= nil and C_SpellBook.FindSpellBookSlotForSpell ~= nil
		and C_SpellBook.FindSpellBookSlotForSpell(name) ~= nil
end

-- Icône d'un sort : celle de mon grimoire (lue par le nom du sort, la version que je connais), sinon celle que le
-- jeu donne au numéro. Aucune icône n'est choisie par Lyorune.
function Z.SpellIcon(id)
	local name = Z.SpellName(id)
	local mine = name and Z.Knows(id) and C_Spell.GetSpellTexture(name)
	return mine or C_Spell.GetSpellTexture(id)
end

-- Sort passif (il ne se lance pas) : jamais proposé comme buff. Réponse absente ou secrète : non.
function Z.IsPassive(id)
	local passive = C_Spell.IsSpellPassive and C_Spell.IsSpellPassive(id)
	return passive == true
end

-- Tous les numéros d'une ligne de Z.raidBuffs ; le premier désigne la ligne (réglage « buffWatch »)
function Z.BuffIds(entry)
	local ids = {}
	for _, list in ipairs({ entry.blessing or {}, entry.weapon or {}, entry.aura or {}, entry.last or {}, entry, entry.any or {}, entry.greater or {} }) do
		for _, id in ipairs(list) do ids[#ids + 1] = id end
	end
	return ids
end

-- Le sort et l'icône d'une ligne à plusieurs choix : celui qui serait proposé maintenant (mode test, dessins des options)
local function ShowChoice(check)
	local choice = not check.blessing and Z.LastChoice(check) or check.choices[1]
	check.spell, check.icon = choice.name, choice.icon
end

-- Le numéro à lancer pour ce sort : lui-même, ou mon rang le plus haut quand il porte un autre nom ; nil si inconnu
local function CastId(id)
	local ranks, name = Z.spellRanks[id] or {}, Z.SpellName(id)
	for i = #ranks, 1, -1 do
		local rank = ranks[i]
		if Z.sameSpell[rank] and Z.SpellName(rank) ~= name and Z.Knows(rank) then return rank end
	end
	return Z.Knows(id) and id or nil
end

-- Une ligne de Z.raidBuffs lue dans le grimoire : nil si je ne connais aucun sort à lancer.
-- spell : le sort lancé ; groupSpell : sa version de groupe ; choices : les bénédictions, armes, auras... connues.
function Z.BuffCheck(entry)
	local ids = Z.BuffIds(entry)
	local check = { id = ids[1], ids = ids, names = {}, self = entry.self, mana = entry.mana, everyone = entry.everyone, pve = entry.pve,
		pvp = entry.pvp, raid = entry.raid, start = entry.start, tank = entry.tank, usable = entry.usable,
		duration = entry.duration, oneEach = entry.oneEach }
	for _, id in ipairs(ids) do
		local name = Z.SpellName(id)
		if name then check.names[name] = true end
		for _, rank in ipairs(Z.spellRanks[id] or {}) do -- (rangs qui portent un autre nom)
			local other = Z.sameSpell[rank] and Z.SpellName(rank)
			if other then check.names[other] = true end
		end
	end
	local choices = entry.blessing or entry.weapon or entry.aura or entry.last
	if choices then
		check.choices = {}
		for _, id in ipairs(choices) do
			local name = Z.Knows(id) and Z.SpellName(id)
			if name then check.choices[#check.choices + 1] = { id = id, name = name, icon = Z.SpellIcon(id) } end
			if entry.weapon then Z.weaponIds[id] = true end
			-- le dernier lancé sera proposé (Z.LastChoice) : reconnu par son nom, donc à tous ses rangs (un numéro par
			-- rang sur WoW Forever), et retenu sous le numéro de cette liste
			local spellName = not entry.blessing and Z.SpellName(id)
			if spellName then Z.choiceNames[spellName] = { line = check.id, id = id } end
		end
		if #check.choices == 0 then return end
		-- version supérieure posée : elle compte pour la simple (Auras.lua, bénédictions d'un autre paladin). Apprise,
		-- elle peut être lancée à sa place (choice.greater, Z.GreaterPlan)
		for i, id in ipairs(entry.greater or {}) do
			local greater, simple = Z.SpellName(id), choices[i] and Z.SpellName(choices[i])
			if greater and simple then
				check.covers = check.covers or {}
				check.covers[greater] = simple
				for _, choice in ipairs(Z.Knows(id) and check.choices or {}) do
					if choice.id == choices[i] then
						choice.greater = { id = id, name = greater, icon = Z.SpellIcon(id) }
						check.greater = true
					end
				end
			end
		end
		check.blessing, check.weapon, check.aura = entry.blessing ~= nil, entry.weapon ~= nil, entry.aura ~= nil
		ShowChoice(check)
		return check
	end
	-- le premier sort connu : la version simple, sinon un des autres sorts qui comptent aussi
	local castable = { entry[1] }
	for _, id in ipairs(entry.any or {}) do castable[#castable + 1] = id end
	for _, id in ipairs(castable) do
		local cast = CastId(id)
		if cast and not Z.IsPassive(cast) then
			check.spell, check.icon = Z.SpellName(cast), Z.SpellIcon(cast)
			break
		end
	end
	if not check.spell then return end
	local group = entry[2] and Z.Knows(entry[2]) and Z.SpellName(entry[2])
	if group and group ~= check.spell then check.groupSpell, check.groupId, check.groupIcon = group, entry[2], Z.SpellIcon(entry[2]) end
	return check
end

-- La liste qui compte ici : « pvp » en champ de bataille et en arène, « pve » partout ailleurs
function Z.BuffContext()
	return Z.PvPKind and Z.PvPKind() and "pvp" or "pve"
end

-- Je connais la version de groupe de ce buff (Prière de robustesse...) et elle est cochée ici
function Z.GroupWanted(check)
	return check.groupSpell ~= nil and Z.BuffWatched({ id = check.groupId })
end

-- La version de groupe à proposer : voulue, et lançable maintenant. Sans son composant (Chandelle sacrée...), le
-- jeu la dit inutilisable : les buffs se posent un par un (réponse secrète ou fonction absente : on la propose).
function Z.GroupSpell(check)
	if not Z.GroupWanted(check) then return end
	local usable = C_Spell.IsSpellUsable and C_Spell.IsSpellUsable(check.groupSpell)
	if not Z.IsSecret(usable) and usable == false then return end
	return check.groupSpell
end

-- Bénédictions supérieures voulues ici : réglage allumé, une au moins apprise, bénédictions suivies. Jamais là où le
-- jeu cache les buffs (champ de bataille, arène) : rien ne dit alors ce que porte le reste de la classe.
function Z.GreaterWanted(check)
	return check.greater and Z.db.greaterBlessings and Z.BuffContext() ~= "pvp" and not Z.AurasHidden() and Z.BuffWatched(check) or false
end

-- La version supérieure de cette bénédiction, si elle peut partir maintenant (composant, mana ; comme Z.GroupSpell)
function Z.GreaterSpell(choice)
	local usable = C_Spell.IsSpellUsable and C_Spell.IsSpellUsable(choice.greater.name)
	if not Z.IsSecret(usable) and usable == false then return end
	return choice.greater.name
end

-- Composant de la version de groupe (objet de marchand), par rang : { sort du rang, objet }, le plus haut rang
-- d'abord. Seul compte l'objet du plus haut rang que je connais : c'est lui que le jeu lance. Numéros vérifiés
-- hors jeu (addon porté sur Forever, sa liste des composants). Une version de groupe ajoutée : sa ligne ici.
Z.reagents = {
	[21562] = { { 21564, 17029 }, { 21562, 17028 } }, -- Prière de robustesse : Chandelle sacrée, Chandelle sainte
	[27681] = { { 27681, 17029 } },                    -- Prière d'Esprit : Chandelle sacrée
	[27683] = { { 27683, 17029 } },                    -- Prière de protection contre l'Ombre : Chandelle sacrée
	[21849] = { { 21850, 17026 }, { 21849, 17021 } }, -- Don du fauve : Racine-épine sauvage, Baies sauvages
	[23028] = { { 23028, 17020 } },                    -- Illumination des arcanes : Poudre des arcanes
	[25782] = { { 25916, 21177 }, { 25782, 21177 } }, -- Bénédictions supérieures : Symbole des rois (données du jeu, build 71619)
	[25894] = { { 25918, 21177 }, { 25894, 21177 } },
	[25898] = { { 25898, 21177 } },
}
Z.reagentFree = 1225503 -- talent qui retire le coût en composants de tous les sorts (même source)

-- L'objet que demande la version de groupe de ce buff, sinon nil (aucun composant, ou talent qui les retire).
-- greaterId : celui de cette bénédiction supérieure
function Z.ReagentItem(check, greaterId)
	local id = greaterId or check.groupId
	local ranks = id and Z.reagents[id]
	-- (Z.KnowsRank, Clicks.lua : le jeu ne répond oui que pour le plus haut rang appris)
	if not ranks or Z.KnowsRank(Z.reagentFree) then return end
	for _, rank in ipairs(ranks) do
		if Z.KnowsRank(rank[1]) then return rank[2] end
	end
	return ranks[#ranks][2]
end

-- Combien j'en porte dans mes sacs ; réponse absente ou secrète : nil
function Z.ReagentCount(item)
	local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(item)
	if Z.IsSecret(count) or type(count) ~= "number" then return end
	return count
end

-- Ce buff est-il dans ma liste (« Mes buffs », options) pour ce lieu ? Mon choix pour ma spécialisation du moment
-- (buffWatch[buff][numéro d'arbre]), sinon mon choix commun (fait sans spécialisation, ou avant que les choix en
-- dépendent), sinon le départ de Data.lua
local function CommonWatched(check, context, chosen)
	if chosen and chosen[context] ~= nil then return chosen[context] end
	return check[context] ~= false
end
function Z.BuffWatched(check, context)
	context = context or Z.BuffContext()
	local chosen = Z.db.buffWatch[check.id]
	if type(chosen) ~= "table" then chosen = nil end
	local mine = chosen and chosen[Z.MySpec() or 0]
	if type(mine) == "table" and mine[context] ~= nil then return mine[context] end
	return CommonWatched(check, context, chosen)
end

-- Coche ou décoche un buff pour ma spécialisation du moment (sans spécialisation : le choix commun). Un choix égal à
-- ce qui vaudrait sans lui est effacé.
function Z.SetBuffWatched(check, context, value)
	local all, spec = Z.db.buffWatch, Z.MySpec()
	local chosen = type(all[check.id]) == "table" and all[check.id] or {}
	local base, list = check[context] ~= false, chosen
	if spec then
		base = CommonWatched(check, context, chosen)
		list = type(chosen[spec]) == "table" and chosen[spec] or {}
	end
	list[context] = value
	if value == base then list[context] = nil end
	if spec then chosen[spec] = next(list) and list or nil end
	all[check.id] = next(chosen) and chosen or nil
end

-- Postures et formes de tank (sort de la posture, GetShapeshiftFormInfo) : Posture défensive, Forme d'ours, Forme
-- d'ours redoutable. Numéros de Forever vérifiés hors jeu (addon porté sur Forever). Une classe ajoutée : sa posture ici.
Z.tankForms = { [71] = true, [5487] = true, [9634] = true }

-- Suis-je dans une posture ou une forme de tank ? Réponse absente ou secrète : non.
function Z.MyTankForm()
	if not (GetShapeshiftForm and GetShapeshiftFormInfo) then return false end
	local index = GetShapeshiftForm()
	if Z.IsSecret(index) or type(index) ~= "number" or index == 0 then return false end
	local spell = select(4, GetShapeshiftFormInfo(index))
	return not Z.IsSecret(spell) and Z.tankForms[spell or 0] == true
end

-- Un buff de tank (Fureur vertueuse) : réglé « Toujours », ou je tanke, ou seul (toute spécialisation), ou en groupe
-- sans rien qui dise mon rôle (aucun rôle du groupe, aucun point de talent dépensé). C83 : un paladin tank de bas
-- niveau ne se voyait rien proposer.
local function Tanking()
	if Z.db.tankBuffs == "ALWAYS" or not IsInGroup() then return true end
	-- je tanke : ma spécialisation est celle d'un tank, ou le groupe (ou ma posture, Roles.lua) me donne ce rôle
	local role = Z.UnitRole("player")
	local spec, specRole = Z.MySpec()
	if specRole == "TANK" or role == "TANK" then return true end
	return not spec and (role == nil or role == "NONE")
end

-- En groupe, hors combat, sans être le tank : un de mes buffs de tank est sur moi (il attire les monstres). Un
-- avertissement à l'écran, une seule fois tant que rien ne change. Lu par son nom : tous les rangs comptent.
-- En combat, rien n'est lu ni oublié : la sortie de combat relit (Roles.lua).
local tankWarned = false
function Z.CheckTankBuff()
	if InCombatLockdown() then return end
	local on = false
	if Z.db.tankBuffWarn and IsInGroup() and C_UnitAuras.GetAuraDataBySpellName then
		for _, check in ipairs(Z.buffChecks or {}) do
			if check.tank then
				for name in pairs(check.names) do
					local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
					if ok and aura and not Z.IsSecret(aura) then on = name break end
				end
			end
			if on then break end
		end
		-- proposé par Lyorune (je tanke, réglé « Toujours », rien ne dit mon rôle) : pas d'avertissement
		if on and Tanking() then on = false end -- (le rôle n'est lu que si le buff est sur moi)
	end
	if on and not tankWarned then
		UIErrorsFrame:AddMessage(Z.L["%s est sur vous alors que vous n'êtes pas le tank : pensez à l'enlever."]:format(on), 1, 0.6, 0.1)
	end
	tankWarned = on and true or false
end
-- Mon buff de tank lancé : relu juste après (l'aura arrive avec un petit retard)
local tankCast = CreateFrame("Frame")
tankCast:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
tankCast:SetScript("OnEvent", function(_, _, _, _, spell)
	if Z.IsSecret(spell) or not Z.db or not Z.db.tankBuffWarn or not IsInGroup() then return end
	local name = spell and Z.SpellName(spell)
	for _, check in ipairs(Z.buffChecks or {}) do
		if check.tank and name and check.names[name] then
			tankWarned = false -- (relancé après un avertissement : il revient)
			C_Timer.After(0.3, function() Z:Try("buff de tank", Z.CheckTankBuff) end)
			return
		end
	end
end)

-- Ce buff sert-il à mon rôle ? Non pour un buff de tank sans être tank, ni pour une ligne sans rien à proposer dans ma
-- spécialisation (Z.LastChoice).
function Z.BuffForMe(check)
	if check.tank and not Tanking() then return false end
	return not check.choices or check.blessing or Z.LastChoice(check) ~= nil
end

-- Ce buff est-il suivi d'une façon ou d'une autre : sa version simple ou sa version de groupe cochée. Les deux se
-- cochent séparément : simple seule = une ligne par joueur ; groupe seule = des lignes « Groupe N » seulement.
-- Jamais un buff qui ne sert pas à mon rôle.
function Z.BuffFollowed(check)
	return Z.BuffForMe(check) and (Z.BuffWatched(check) or Z.GroupWanted(check))
end

-- Ce buff peut-il être lancé maintenant ? Seulement pour ceux qui le demandent (usable : Cri de guerre, sa rage).
-- Réponse absente ou secrète : non, jamais un rappel impossible à suivre.
function Z.BuffCastable(check)
	if not check.usable then return true end
	local usable = C_Spell.IsSpellUsable and C_Spell.IsSpellUsable(check.spell)
	return not Z.IsSecret(usable) and usable == true
end

-- Ce buff est-il réservé aux joueurs à mana ? Esprit divin : non avec « Esprit divin pour tout le monde ». Une seule
-- règle pour les vraies cases, le mode test et les dessins des options.
function Z.BuffNeedsMana(check)
	return check.mana and not (check.everyone and Z.db.spiritAll) or false
end

-- Joueur à mana : sa classe n'est pas dans Z.classPower, ou le jeu dit qu'il a de la mana (C30 : le chasseur en a
-- peut-être sur Forever, la réponse du jeu tranche). Un druide en forme garde sa mana : sa classe suffit. Un familier
-- ne compte pas ; classe ou réponse secrète : la classe décide.
function Z.UsesMana(unit)
	if unit:find("pet", 1, true) then return false end
	local class = select(2, UnitClass(unit))
	if not class or Z.IsSecret(class) then return false end
	if not Z.classPower[class] then return true end
	local kind = UnitPowerType(unit)
	return not Z.IsSecret(kind) and kind == 0
end

-- Bénédiction à poser sur ce joueur : Z.BlessingFor, dans BuffAssign.lua (grille, entente entre paladins)

-- Enchantement d'arme, aura, bouclier ou armure lancés : le dernier de chaque ligne est retenu pour ma
-- spécialisation du moment (Z.char.specChoice[numéro d'arbre]) ; sans spécialisation connue, dans Z.char.lastChoice.
function Z.NoteChoice(line, id)
	local char, spec = Z.char, Z.MySpec()
	if not char then return end
	if spec then
		char.specChoice = char.specChoice or {}
		char.specChoice[spec] = char.specChoice[spec] or {}
		char.specChoice[spec][line] = id
	else
		char.lastChoice = char.lastChoice or {}
		char.lastChoice[line] = id
	end
	for _, check in ipairs(Z.buffChecks or {}) do
		if check.id == line and check.choices then ShowChoice(check) end
	end
end

-- Les choix retenus sans spécialisation (ou avant que les choix en dépendent) vont à celle du moment, dès qu'elle est
-- connue : ils sont toujours plus récents que les siens
local function AdoptChoices()
	local last = Z.char and Z.char.lastChoice
	if not last or not Z.MySpec() then return end
	for line, id in pairs(last) do Z.NoteChoice(line, id) end
	Z.char.lastChoice = nil
end

local function FindChoice(check, id)
	for _, choice in ipairs(check.choices) do
		if choice.id == id then return choice end
	end
end

-- Enchantement d'arme, aura, bouclier ou armure à poser : le dernier que j'ai lancé dans cette spécialisation, sinon
-- son départ (start, Z.raidBuffs), sinon le premier connu. nil : rien à proposer dans cette spécialisation.
function Z.LastChoice(check)
	local char, spec = Z.char or {}, Z.MySpec()
	local mine = spec and char.specChoice and char.specChoice[spec]
	local last = mine and mine[check.id] or char.lastChoice and char.lastChoice[check.id]
	local found = last and FindChoice(check, last)
	if found then return found end
	local start = spec and check.start and check.start[spec]
	if start == false then return nil end
	for _, id in ipairs(start or {}) do
		found = FindChoice(check, id)
		if found then return found end
	end
	return check.choices[1]
end

-- Aura à proposer (paladin) quand d'autres paladins en font déjà porter (taken : { [nom] = true }, réglage
-- « auraOther ») : la dernière lancée ou le départ si elle est libre, sinon la première libre de ma liste ; nil si
-- toutes sont prises, ou si rien n'est proposé tant que je n'en ai pas lancé une (départ « false »).
function Z.AuraFor(check, taken)
	local choice = Z.LastChoice(check)
	if not choice or not taken or not taken[choice.name] then return choice end
	for _, other in ipairs(check.choices) do
		if not taken[other.name] then return other end
	end
end

-- Reconstruit les tables rapides utilisées en combat. Appelé au démarrage et quand les sorts changent.
function Z:BuildData()
	AdoptChoices()
	Z.canDispel = {}
	for dispelType, ids in pairs(Z.dispelSpells[Z.class] or {}) do
		for _, id in ipairs(ids) do
			if Z.Knows(id) then Z.canDispel[dispelType] = true end
		end
	end

	Z.resNames = {}
	for _, id in ipairs(Z.resSpells) do
		local name = Z.SpellName(id)
		if name then Z.resNames[name] = true end
	end

	Z.rowCountCache = nil -- sorts de la rangée de mes soins recomptés : ma classe a pu changer (Containers.lua)
	Z.shownCache = nil -- les rangs des affaiblissements « Toujours montrés » suivent les sorts (Themes.lua)
	Z.buffChecks = {}
	Z.buffOthers = false -- un de mes buffs va-t-il aux autres joueurs ? Sinon, leurs buffs ne sont jamais lus (Auras.lua)
	Z.weaponIds = {} -- enchantements d'arme : ma case se relit quand l'arme change (Auras.lua)
	Z.choiceNames = {} -- nom d'un sort à choix lancé (arme, aura, bouclier...) -> sa ligne et son numéro (Z.NoteChoice)
	Z.buffGeneration = (Z.buffGeneration or 0) + 1 -- les cases savent que leurs buffs manquants sont à relire
	for _, entry in ipairs(Z.raidBuffs[Z.class] or {}) do
		local check = Z.BuffCheck(entry)
		if check then
			Z.buffChecks[#Z.buffChecks + 1] = check
			Z.buffOthers = Z.buffOthers or not check.self
		end
	end

	Z.uniqueChecks = {}
	for _, entry in ipairs(Z.uniqueBuffs[Z.class] or {}) do
		entry = type(entry) == "table" and entry or { entry }
		local id = entry[1]
		local name = Z.Knows(id) and Z.SpellName(id)
		if name then
			Z.uniqueChecks[#Z.uniqueChecks + 1] = { id = id, name = name, spell = name, icon = Z.SpellIcon(id),
				unique = true, pve = entry.pve, pvp = entry.pvp }
		end
	end
	if Z.WatchCastable then Z.WatchCastable() end -- (Auras.lua) un buff à proposer seulement quand il est lançable
	-- Noms suivis, pour la mémoire des buffs (BuffMemory.lua) : ceux de tout le monde, et les miens seulement
	-- (bénédictions, auras, buffs uniques : celui d'un autre joueur ne compte pas)
	Z.buffNames = {}
	Z.ownNames = {}
	for _, check in ipairs(Z.buffChecks) do
		for name in pairs(check.names) do
			Z.buffNames[name] = true
			if check.blessing or check.aura then Z.ownNames[name] = true end
		end
	end
	for _, check in ipairs(Z.uniqueChecks) do
		Z.ownNames[check.name] = true
	end

	-- Mes soins sans cible (Tranquillité...) : jamais de trait de canalisation sur la case cliquée (Frames.lua)
	Z.untargetedNames = {}
	for _, id in ipairs(Z.groupHeals[Z.class] or {}) do
		local name = Z.SpellName(id)
		if name then Z.untargetedNames[name] = true end
	end

	Z.trackedNames = {}
	for _, id in ipairs(Z.trackedSpells[Z.class] or {}) do
		local name = Z.SpellName(id)
		if name then Z.trackedNames[name] = true end
	end
	-- Tous les rangs connus du jeu, rangés par nom : Z.rankIds["Récupération"] = { [774] = true, [1058] = true... }
	Z.rankIds = {}
	for base, ranks in pairs(Z.spellRanks) do
		local name = Z.SpellName(base)
		if name then
			local set = Z.rankIds[name] or {}
			set[base] = true
			for _, id in ipairs(ranks) do
				if Z.IsRankOf(id, name) then set[id] = true end
			end
			Z.rankIds[name] = set
		end
	end
	Z.absorbIds = {}
	for _, id in ipairs(Z.absorbSpells) do
		Z.absorbIds[id] = true
		for rank in pairs(Z.rankIds[Z.SpellName(id) or ""] or {}) do Z.absorbIds[rank] = true end
	end
	-- Numéros des gros défensifs de toutes les classes, vérifiés par leur nom : Z.defensiveIds[871] = true ; ceux posés
	-- sur un autre joueur (onOther) aussi dans Z.defensiveOtherIds (« reçu d'un autre », réglage « defStyle »)
	Z.defensiveIds = {}
	Z.defensiveOtherIds = {}
	for _, spells in pairs(Z.defensives) do
		for _, ids in ipairs(spells) do
			local name = Z.SpellName(ids[1])
			if name then
				for _, id in ipairs(ids) do
					if Z.SpellName(id) == name then
						Z.defensiveIds[id] = true
						if ids.onOther then Z.defensiveOtherIds[id] = true end
					end
				end
			end
		end
	end
	-- Affaiblissements qui bloquent un de mes sorts (ma classe seulement) et boissons, vérifiés par leur nom
	Z.lockoutIds = {}
	for _, ids in ipairs(Z.lockouts[Z.class] or {}) do
		local name = Z.SpellName(ids[1])
		if name then
			for _, id in ipairs(ids) do
				if Z.SpellName(id) == name then Z.lockoutIds[id] = true end
			end
		end
	end
	-- leurs noms, de toutes les classes : reconnus à ce qu'ils sont quand le jeu cache leur numéro (C50, Containers.lua)
	Z.lockoutNames = {}
	for _, list in pairs(Z.lockouts) do
		for _, ids in ipairs(list) do
			local name = Z.SpellName(ids[1])
			if name then Z.lockoutNames[name] = true end
		end
	end
	-- Soins sur la durée des autres soigneurs : numéros connus du jeu, et leurs noms (ancien affichage, hors combat)
	Z.otherHotIds = {}
	Z.otherHotNames = {}
	for _, id in ipairs(Z.otherHots) do
		local name = Z.SpellName(id)
		if name then Z.otherHotIds[id], Z.otherHotNames[name] = true, true end
	end
	Z.drinkIds = {}
	local drink = Z.SpellName(Z.drinkSpells[1])
	if drink then
		for _, id in ipairs(Z.drinkSpells) do
			if Z.IsRankOf(id, drink) then Z.drinkIds[id] = true end
		end
	end
	-- Les conteneurs d'auras du jeu filtrent par numéro de sort : ils suivent les sorts de la classe
	if Z.ChooseRescue then Z.ChooseRescue() end -- (mon sort d'urgence d'abord : un conteneur dépend de lui, Rescue.lua)
	if Z.RefreshAuraBoxes then Z.RefreshAuraBoxes() end

	-- Premier lancement avec cette classe : on propose des clics
	if Z.db.clicks[Z.class] == nil then
		local binds = {}
		for key, ids in pairs(Z.clickDefaults[Z.class] or {}) do
			for _, id in ipairs(ids) do
				if Z.Knows(id) then
					binds[key] = Z.SpellName(id)
					break
				end
			end
		end
		-- Si le grimoire n'est pas encore chargé, on réessaiera au prochain changement de sorts
		if next(binds) or not Z.clickDefaults[Z.class] then
			Z.AddClickActions(binds)
			Z.db.clicks[Z.class] = binds
			if Z.header then Z:ApplyClicks() end
		end
	end
end
