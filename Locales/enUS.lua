-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
-- Lyorune - Locales/enUS.lua : traduction anglaise.
-- La clé est le texte français tel qu'il est écrit dans le code ; un texte absent d'ici reste en français.
-- Les tests listent les libellés d'options qui n'ont pas encore de traduction.

local _, Z = ...

Z.translations.enUS = {
	-- Onglets
	["Cadres"] = "Frames", ["Apparence"] = "Look", ["Indicateurs"] = "Indicators", ["Listes"] = "Lists",
	["Clics"] = "Clicks", ["Alertes"] = "Alerts", ["Profils"] = "Profiles", ["Aide"] = "Help",
	["Rechercher un réglage..."] = "Search a setting...",

	-- Cadres
	["Taille des cases"] = "Cell size", ["Largeur"] = "Width", ["Hauteur"] = "Height", ["Espacement"] = "Spacing",
	["Réduire les cases en grand raid"] = "Shrink cells in large raids",
	["Au-delà de 10 joueurs les cases rétrécissent de 15 %, au-delà de 25 de 30 %."] = "Cells shrink by 15% above 10 players and by 30% above 25.",
	["Rangement"] = "Sorting", ["Rangement des joueurs"] = "Player sorting", ["Ordre des rôles"] = "Role order",
	["Utilisé quand le rangement est « Par rôle »."] = "Used when sorting is set to \"By role\".",
	["Sens des groupes"] = "Group direction", ["Position"] = "Position",
	["Verrouiller la position (cache les poignées)"] = "Lock position (hides the handles)",
	["Remettre les cadres au centre"] = "Move frames back to the centre",
	["Cadres affichés"] = "Shown frames", ["Mon cadre quand je suis seul"] = "My own frame when solo",
	["Afficher les cadres"] = "Show the frames", ["Toujours"] = "Always",
	["En combat seulement"] = "In combat only",
	["En permanence (pratique pour se soigner en quête, en combat comme hors combat), ou seulement pendant les combats : les cadres apparaissent alors tout seuls au début du combat."] = "All the time (handy to heal yourself while questing, in and out of combat), or only during fights: the frames then appear by themselves when a fight starts.",
	["cadre %s : %s, cases créées %d, habillées %d, affichées %d."] = "frame %s: %s, cells created %d, dressed %d, shown %d.",
	["affiché"] = "shown", ["masqué"] = "hidden",
	["Cadre séparé pour les tanks"] = "Separate frame for tanks",
	["Un second cadre, déplaçable, qui ne montre que les tanks."] = "A second, movable frame that only shows tanks.",
	["Cadre séparé pour les familiers"] = "Separate frame for pets",
	["Masquer les cadres de groupe du jeu"] = "Hide the game's group frames",
	["Expérimental. Pour les faire revenir, décochez puis tapez /reload."] = "Experimental. To bring them back, untick then type /reload.",
	["Mode test"] = "Test mode", ["joueurs"] = "players", ["Joueur"] = "Player",
	["Affiche un faux groupe pour régler l'apparence. Recliquez pour le fermer."] = "Shows a fake group to tune the look. Click again to close it.",
	["Par groupe"] = "By group", ["Par rôle"] = "By role", ["En colonnes"] = "Columns", ["En lignes"] = "Rows",
	["Tank, soin, dégâts"] = "Tank, healer, damage", ["Tank, dégâts, soin"] = "Tank, damage, healer",
	["Soin, tank, dégâts"] = "Healer, tank, damage", ["Soin, dégâts, tank"] = "Healer, damage, tank",
	["Dégâts, tank, soin"] = "Damage, tank, healer", ["Dégâts, soin, tank"] = "Damage, healer, tank",
	["Tanks"] = "Tanks", ["Familiers"] = "Pets",
	["Glisser : déplacer les cadres"] = "Drag: move the frames", ["Clic droit : options"] = "Right-click: options",

	-- Apparence
	["Style"] = "Style", ["Thème"] = "Theme", ["Texture des barres"] = "Bar texture", ["Celle du thème"] = "Theme default",
	["Contraste élevé"] = "High contrast",
	["Fond noir, bordure blanche, texte plus gros : pour une lecture facile."] = "Black background, white border, larger text: easier to read.",
	["Barres animées"] = "Animated bars", ["Texte"] = "Text", ["Texte de vie"] = "Health text", ["Taille du texte"] = "Text size",
	["Couleurs et transparence"] = "Colours and transparency", ["Couleur des barres"] = "Bar colour",
	["Luminosité des barres (%)"] = "Bar brightness (%)", ["Opacité des cadres (%)"] = "Frame opacity (%)",
	["Opacité hors de portée (%)"] = "Out-of-range opacity (%)",
	["Classe"] = "Class", ["Vie restante"] = "Remaining health",
	["Vie manquante"] = "Missing health", ["Pourcentage"] = "Percentage", ["Aucun"] = "None",

	-- Indicateurs
	["Vie et mana"] = "Health and mana", ["Soins en route"] = "Incoming heals", ["Bouclier d'absorption"] = "Absorb shield",
	["Voile rouge clignotant quand la vie est basse"] = "Flashing red overlay at low health",
	["Seuil de vie basse (%)"] = "Low health threshold (%)", ["Barre de mana"] = "Mana bar",
	["Personne"] = "Nobody", ["Soigneurs"] = "Healers", ["Tous"] = "Everyone",
	["Icône de rôle (tank, soigneur)"] = "Role icon (tank, healer)", ["Marqueur de raid"] = "Raid marker",
	["Bordure rouge quand il est attaqué"] = "Red border when attacked",
	["Infobulle au survol (hors combat)"] = "Tooltip on hover (out of combat)",
	["Mes soins"] = "My heals", ["Mes soins sur la durée"] = "My heals over time",
	["Affichage des soins sur la durée"] = "Heal over time display", ["Icônes"] = "Icons", ["Barres fines"] = "Thin bars",
	["Buff de groupe manquant (hors combat)"] = "Missing group buff (out of combat)",
	["Icône grise en bas à gauche quand un joueur n'a pas votre buff de groupe."] = "Grey icon at the bottom left when a player lacks your group buff.",
	["Affaiblissements"] = "Debuffs", ["Cadre coloré quand je peux dissiper"] = "Coloured frame when I can dispel",
	["Icônes des affaiblissements"] = "Debuff icons", ["Affaiblissements affichés"] = "Debuffs shown",
	["Dissipables par moi"] = "Dispellable by me", ["Affaiblissement important en grand"] = "Large icon for important debuffs",
	["Ceux des boss, et ceux de votre liste (onglet Listes)."] = "Boss debuffs, and those in your list (Lists tab).",

	-- Listes
	["Mes sorts à suivre"] = "My spells to track", ["À ignorer"] = "Ignore", ["À mettre en avant"] = "Highlight",
	["Sorts à vous, affichés avec vos soins sur la durée. Tapez le nom exact puis Entrée."] = "Your own spells, shown with your heals over time. Type the exact name then Enter.",
	["Affaiblissements à ne jamais afficher."] = "Debuffs that are never shown.",
	["Affaiblissements affichés en grand sur la case."] = "Debuffs shown as a large icon on the cell.",
	["Cliquez pour retirer de la liste."] = "Click to remove from the list.",

	-- Clics
	["Clic gauche"] = "Left click", ["Clic droit"] = "Right click", ["Clic milieu"] = "Middle click",
	["Bouton 4"] = "Button 4", ["Bouton 5"] = "Button 5", ["Seul"] = "Alone", ["Maj"] = "Shift",
	["Cibler"] = "Target", ["Menu du joueur"] = "Player menu", ["Vider"] = "Clear",
	["Touche"] = "Key", ["Sort"] = "Spell", ["Appuyez..."] = "Press a key...",
	["Touches au survol"] = "Hover keys", ["Touche au survol"] = "Hover key", ["Comportement"] = "Behaviour",
	["Ou tapez le nom exact d'un sort, puis Entrée :"] = "Or type a spell's exact name, then Enter:",
	["Clics de souris : cliquez sur une cellule pour choisir le sort, ou une macro, lancé sur la case d'un joueur. Enregistrés par classe."] = "Mouse clicks: click a cell to pick the spell, or a macro, cast on a player's frame. Saved per class.",
	["Macro"] = "Macro", ["Macro..."] = "Macro...", ["Annuler"] = "Cancel", ["Nom du sort"] = "Spell name",
	["Enregistrer la macro"] = "Save the macro",
	["Mes macros du jeu (fenêtre /macro) :"] = "My game macros (/macro window):",
	["Pour viser le joueur de la case, écrivez [@mouseover] ou {cible} dans la macro."] = "To aim at the player of the frame, write [@mouseover] or {cible} in the macro.",
	["Macros pour vos barres de sorts"] = "Macros for your action bars",
	["Créer une macro par sort de mes clics"] = "Create one macro per spell of my clicks",
	["Lyorune crée et tient à jour de vraies macros du jeu (leur nom commence par « Lyo: »), rangées dans /macro, onglet de votre personnage. Il ne touche à aucune autre macro."] = "Lyorune creates and keeps up to date real game macros (their name starts with \"Lyo:\"), stored in /macro, in your character's tab. It never touches any other macro.",
	["Cliquez sur une icône, puis déposez-la dans une barre de sorts. La macro vise le joueur sous la souris, sinon votre cible, sinon vous."] = "Click an icon, then drop it on an action bar. The macro aims at the player under the mouse, otherwise your target, otherwise yourself.",
	["Retirer les macros de Lyorune"] = "Remove Lyorune's macros",
	["Supprime les macros « Lyo: » et décoche l'option. Vos autres macros ne sont pas touchées."] = "Deletes the \"Lyo:\" macros and unticks the option. Your other macros are left alone.",
	["Cliquez, puis déposez dans une barre de sorts."] = "Click, then drop on an action bar.",
	["impossible de modifier les macros en combat."] = "macros cannot be changed in combat.",
	["cette macro n'existe pas encore : elle sera créée dans quelques secondes."] = "this macro does not exist yet: it will be created in a few seconds.",
	["plus de place pour une macro de personnage : supprimez-en une dans /macro, ou décochez l'option dans l'onglet Clics."] = "no room left for a character macro: delete one in /macro, or untick the option in the Clicks tab.",
	["%d macro(s) créée(s) pour vos barres de sorts : onglet Clics des options, ou /macro, onglet de votre personnage."] = "%d macro(s) created for your action bars: Clicks tab of the options, or /macro, your character's tab.",
	["Bijou puis soin"] = "Trinket then heal", ["Interrompre puis soigner"] = "Stop cast then heal", ["Annonce puis soin"] = "Announce then heal",
	["Plusieurs actions en un clic : un bijou puis un soin, une annonce puis un sort..."] = "Several actions in one click: a trinket then a heal, an announcement then a spell...",
	["Écrivez la macro comme dans le jeu, une commande par ligne. {cible} désigne le joueur de la case. Partez d'un modèle, puis changez ce que vous voulez."] = "Write the macro as you would in the game, one command per line. {cible} stands for the player of the frame. Start from a template, then change whatever you like.",
	["Une macro commence par une barre oblique, par exemple /cast."] = "A macro starts with a slash, for example /cast.",
	["Une touche du clavier, un bouton de souris supplémentaire ou la molette lance un sort sur la case survolée. Cliquez sur « Touche », puis appuyez."] = "A keyboard key, an extra mouse button or the wheel casts a spell on the hovered frame. Click \"Key\", then press.",
	["Lancer le sort dès l'appui (plus rapide)"] = "Cast on key press (faster)",
	["Le même clic relève un joueur mort"] = "The same click resurrects a dead player",
	["Si la cible est morte, votre sort de soin est remplacé par votre résurrection."] = "If the target is dead, your heal is replaced by your resurrection spell.",
	["Laisser Clique ou le jeu gérer les clics"] = "Let Clique or the game handle clicks",
	["À cocher seulement si vous préférez Clique ou le clic-soin du jeu : les clics de Lyorune sont alors coupés."] = "Only tick this if you prefer Clique or the game's click-casting: Lyorune's clicks are then turned off.",

	-- Alertes
	["Annonces dans le chat"] = "Chat announcements", ["Canal des annonces"] = "Announcement channel",
	["Dire"] = "Say", ["Groupe ou raid"] = "Party or raid", ["Seuil (%)"] = "Threshold (%)", ["Tester"] = "Test",
	["Annoncer quand ma mana est faible"] = "Announce when my mana is low",
	["Annoncer quand ma mana est remontée"] = "Announce when my mana is back",
	["Annoncer quand je ressuscite un joueur"] = "Announce when I resurrect a player",
	["Sons"] = "Sounds", ["Son quand je peux dissiper un affaiblissement"] = "Sound when I can dispel a debuff",
	["Son quand ma mana est faible"] = "Sound when my mana is low",
	["Dans les textes, {mana} est remplacé par votre pourcentage de mana et {nom} par le joueur relevé. Les annonces ne partent qu'en groupe. Règle du jeu : hors instance, un addon ne peut pas écrire en /dire tout seul ; l'annonce part alors dans le canal du groupe ou du raid."] = "In the texts, {mana} is replaced by your mana percentage and {nom} by the resurrected player. Announcements are only sent while grouped. Game rule: outside instances an addon cannot write in /say on its own; the announcement then goes to the party or raid channel.",

	-- Profils
	["Profils prêts à l'emploi"] = "Ready-made profiles", ["Donjon (5 joueurs)"] = "Dungeon (5 players)", ["Raid"] = "Raid",
	["Compact"] = "Compact", ["Grand et lisible"] = "Large and readable",
	["Un point de départ en un clic. Seules la taille et la disposition changent ; vos clics sont conservés."] = "A starting point in one click. Only size and layout change; your clicks are kept.",
	["Remise à zéro"] = "Reset", ["Reprendre les clics proposés pour ma classe"] = "Restore the suggested clicks for my class",
	["Tout réinitialiser"] = "Reset everything", ["Cliquez encore pour confirmer"] = "Click again to confirm",
	["Remet tous les réglages d'origine. La position des cadres est conservée."] = "Restores every default setting. Frame positions are kept.",
	["Clics de la classe rétablis."] = "Class clicks restored.", ["Tous les réglages sont revenus à l'origine."] = "All settings are back to default.",
	["Entre joueurs"] = "Between players",
	["Accepter qu'on me propose une configuration"] = "Let players offer me their configuration",
	["Rien n'est appliqué sans votre accord : une fenêtre vous demande."] = "Nothing is applied without your consent: a window asks you first.",
	["Me prévenir si une version plus récente existe"] = "Tell me when a newer version exists",
	["Donner ma configuration"] = "Share my configuration", ["Recevoir une configuration"] = "Receive a configuration",
	["Code à copier (Ctrl+C) et à envoyer : chuchotement, Discord..."] = "Code to copy (Ctrl+C) and send: whisper, Discord...",
	["Ou envoi direct à un joueur qui a Lyorune (il devra accepter) :"] = "Or send it directly to a player who has Lyorune (they must accept):",
	["Collez le code reçu (Ctrl+V), puis Importer. Votre position à l'écran est conservée."] = "Paste the code you received (Ctrl+V), then Import. Your screen position is kept.",
	["Envoyer"] = "Send", ["Importer"] = "Import", ["Refuser"] = "Decline", ["Configuration reçue"] = "Configuration received",
	["Ce texte n'est pas un code Lyorune."] = "This text is not a Lyorune code.",
	["Ce code ne contient aucun réglage valide."] = "This code contains no valid setting.",
	["%d réglages importés."] = "%d settings imported.", ["Indiquez le nom du joueur."] = "Enter the player's name.",
	["Envoi impossible pour le moment (combat ou joueur introuvable)."] = "Cannot send right now (combat or player not found).",
	["Configuration envoyée à %s. Il doit avoir Lyorune et l'accepter."] = "Configuration sent to %s. They need Lyorune and must accept it.",
	["%s vous propose sa configuration Lyorune (apparence, clics, alertes). Votre configuration actuelle sera remplacée."] = "%s offers you their Lyorune configuration (look, clicks, alerts). Your current configuration will be replaced.",
	["une version plus récente de Lyorune existe (%s, vous avez %s)."] = "a newer version of Lyorune exists (%s, you have %s).",

	-- Aide
	["Lire une case"] = "Reading a cell", ["Commandes"] = "Commands", ["Découvrir"] = "Discover",
	["Autour de Lyorune"] = "Around Lyorune", ["Bouton sur la mini-carte"] = "Minimap button",
	["Clic gauche : options. Clic droit : mode test. Faites-le glisser pour le déplacer."] = "Left click: options. Right click: test mode. Drag it to move it.",
	["Clic gauche : ouvrir les options"] = "Left click: open the options", ["Clic droit : mode test"] = "Right click: test mode",
	["Glisser : déplacer ce bouton"] = "Drag: move this button",
	["Inscription runique au bas de cette fenêtre"] = "Runic inscription at the bottom of this window",
	["Passez la souris sur les runes pour lire leur traduction."] = "Hover the runes to read their translation.",
	["Inscription runique"] = "Runic inscription",
	["« Quiconque s'emparera de cette lame détiendra un pouvoir éternel. »"] = "\"Whomsoever takes up this blade shall wield power eternal.\"",
	["Runes du socle de Deuillegivre, déchiffrées par Muradin (Warcraft III)."] = "Runes on Frostmourne's dais, read by Muradin (Warcraft III).",
	["Lancer le tutoriel"] = "Start the tutorial", ["Nouveautés de Lyorune"] = "What's new in Lyorune",
	["Montrer les nouveautés après une mise à jour"] = "Show what's new after an update",
	["Un souci ?"] = "A problem?", ["Journal d'erreurs"] = "Error log",
	["Le journal note chaque erreur avec son contexte. Copiez-le pour obtenir de l'aide."] = "The log records every error with its context. Copy it to get help.",
	["Lyorune ne modifie aucun cadre du jeu ni des autres addons (ElvUI, un autre addon, Clique...) : ils fonctionnent ensemble."] = "Lyorune never changes the game's frames or other addons' frames (ElvUI, un autre addon, Clique...): they work side by side.",
	["Langue"] = "Language", ["Langue de Lyorune"] = "Lyorune language", ["Automatique"] = "Automatic",
	["Le changement s'applique après /reload."] = "The change applies after /reload.",
	["ouvrir cette fenêtre"] = "open this window", ["mode test (faux groupe)"] = "test mode (fake group)",
	["relancer le tutoriel"] = "restart the tutorial", ["verrouiller ou libérer la position"] = "lock or unlock the position",
	["journal d'erreurs"] = "error log", ["compatibilité avec le jeu"] = "game compatibility",
	["Vert clair au bout de la barre : soins en route"] = "Light green at the end of the bar: incoming heals",
	["Bande claire en bas : bouclier d'absorption"] = "Light strip at the bottom: absorb shield",
	["Barre bleue sous la vie : mana"] = "Blue bar under health: mana",
	["Bordure rouge : le joueur est attaqué"] = "Red border: the player is being attacked",
	["Bordure blanche : votre cible"] = "White border: your target",
	["Cadre bleu : magie que vous pouvez dissiper"] = "Blue frame: magic you can dispel",
	["Cadre violet : malédiction"] = "Purple frame: curse", ["Cadre brun : maladie"] = "Brown frame: disease",
	["Cadre vert : poison"] = "Green frame: poison", ["Case estompée : joueur hors de portée"] = "Faded cell: player out of range",

	["Préréglages de transparence"] = "Transparency presets", ["Discret"] = "Subtle",
	["Semi-transparent"] = "Semi-transparent", ["Bien visible"] = "Clearly visible",
	["Un rendu en un clic, à ajuster ensuite avec les trois réglages ci-dessus."] = "A look in one click, then fine-tune with the three settings above.",
	["Signaler un bug"] = "Report a bug", ["signaler un bug"] = "report a bug",
	["Trois questions, et un rapport prêt à copier. Fonctionne aussi pour un défaut d'affichage."] = "Three questions and a report ready to copy. Also works for a display glitch.",
	["Me prévenir quand Lyorune rencontre une erreur"] = "Tell me when Lyorune hits an error",
	["Un seul message discret par session, jamais de fenêtre."] = "One discreet message per session, never a window.",
	["Lyorune a rencontré un problème. Tapez |cff33dd88/lyorune bug|r pour le signaler."] = "Lyorune ran into a problem. Type |cff33dd88/lyorune bug|r to report it.",
	["Que faisais-tu quand c'est arrivé ?"] = "What were you doing when it happened?",
	["Que s'est-il passé ?"] = "What happened?",
	["Est-ce que ça se reproduit à chaque fois ?"] = "Does it happen every time?",
	["Rapport prêt à envoyer (Ctrl+C pour copier) :"] = "Report ready to send (Ctrl+C to copy):",
	["Colle ton rapport ici :"] = "Paste your report here:",
	["Aucune erreur technique enregistrée : pense à joindre une capture d'écran du défaut."] = "No technical error recorded: remember to attach a screenshot of the glitch.",
	["Tout sélectionner"] = "Select all",

	["Nouveau"] = "New", ["Amélioré"] = "Improved", ["Corrigé"] = "Fixed",

	-- Cases et messages
	["Mort"] = "Dead", ["Fantôme"] = "Ghost", ["Déco"] = "Offline",
	["modification appliquée à la fin du combat."] = "change applied when combat ends.",
	["position verrouillée."] = "position locked.", ["position réinitialisée."] = "position reset.",
	["position déverrouillée : faites glisser la poignée « Lyorune »."] = "position unlocked: drag the \"Lyorune\" handle.",
	["impossible de déplacer les cadres en combat."] = "frames cannot be moved in combat.",
	["le mode test n'est pas disponible en combat."] = "test mode is not available in combat.",
	["Mode test : faux groupe. /lyorune test pour quitter."] = "Test mode: fake group. /lyorune test to leave.",
	[" affiche aussi des cadres de groupe. Les deux fonctionnent ensemble ; pour éviter les doublons, désactivez les cadres de groupe et de raid dans ses options."] = " also shows group frames. Both work together; to avoid duplicates, turn off its party and raid frames in its options.",

	-- Visite guidée (les clés reprennent exactement les textes de Tutorial.lua)
	["Bienvenue dans Lyorune"] = "Welcome to Lyorune",
	["Une case par joueur"] = "One frame per player",
	["Soigner d'un clic"] = "Heal with one click",
	["Ce que disent les couleurs"] = "What the colours say",
	["Placer les cadres"] = "Placing the frames",
	["Essayer sans groupe"] = "Trying without a group",
	["Régler Lyorune"] = "Setting up Lyorune",
	["C'est parti"] = "Off you go",
	["Lyorune affiche votre groupe sous forme de cases et vous laisse soigner d'un simple clic.\n\n"
			.. "Cette visite dure une minute. Vous pourrez la relancer avec |cff33dd88/lyorune tuto|r."] =
		"Lyorune shows your group as frames and lets you heal with a single click.\n\nThis tour takes one minute. You can restart it with |cff33dd88/lyorune tuto|r.",
	["La barre colorée est la vie du joueur : plus elle est courte, plus il est blessé.\n\n"
			.. "Le |cff73ff99vert clair|r au bout de la barre montre les soins déjà en route. "
			.. "La |cff8cd9ffbande bleue|r en bas est un bouclier."] =
		"The coloured bar is the player's health: the shorter it is, the more hurt they are.\n\nThe |cff73ff99light green|r at the end of the bar shows heals already on their way. The |cff8cd9ffblue strip|r at the bottom is a shield.",
	["|cff3399ffBleu|r, |cffa633ffviolet|r, |cffbf801abrun|r ou |cff1ad933vert|r autour d'une case : "
			.. "une magie, une malédiction, une maladie ou un poison que VOUS pouvez dissiper.\n\n"
			.. "|cffff2626Bordure rouge|r : le joueur est attaqué. Case estompée : il est hors de portée.\n\n"
			.. "En haut à gauche : vos soins sur la durée. En bas à droite : ses affaiblissements."] =
		"|cff3399ffBlue|r, |cffa633ffpurple|r, |cffbf801abrown|r or |cff1ad933green|r around a frame: a magic effect, a curse, a disease or a poison that YOU can dispel.\n\n|cffff2626Red border|r: the player is being attacked. Faded frame: out of range.\n\nTop left: your heals over time. Bottom right: their debuffs.",
	["Faites glisser la poignée |cff33dd88Lyorune|r pour déplacer les cadres où vous voulez.\n\n"
			.. "Une fois satisfait, cochez « Verrouiller la position » dans les options : la poignée disparaît.\n\n"
			.. "Dans l'onglet Cadres, « Afficher les cadres » permet de les voir en permanence, ou seulement en combat."] =
		"Drag the |cff33dd88Lyorune|r handle to move the frames wherever you like.\n\nOnce you are happy, tick \"Lock position\" in the options: the handle disappears.\n\nIn the Frames tab, \"Show the frames\" lets you see them all the time, or only in combat.",
	["Le |cff33dd88mode test|r affiche un faux groupe pour régler l'apparence tranquillement : "
			.. "joueurs blessés, soins en route, dissipation, vie basse.\n\n"
			.. "Ouvrez-le avec |cff33dd88/lyorune test|r ou depuis l'onglet Cadres. Il se ferme tout seul en combat."] =
		"|cff33dd88Test mode|r shows a fake group so you can tune the look in peace: wounded players, incoming heals, dispels, low health.\n\nOpen it with |cff33dd88/lyorune test|r or from the Frames tab. It closes by itself in combat.",
	["Tout se règle ici, et rien n'est obligatoire : chaque élément a sa case à cocher.\n\n"
			.. "|cff33dd88Cadres|r : taille, rangement, tanks, familiers, mode test.\n"
			.. "|cff33dd88Apparence|r : thème, couleurs, luminosité, texte.\n"
			.. "|cff33dd88Indicateurs|r : ce qui s'affiche sur une case.\n"
			.. "|cff33dd88Listes|r : vos sorts à suivre, les affaiblissements à ignorer.\n"
			.. "|cff33dd88Clics|r : souris, touches au survol, macros, résurrection.\n"
			.. "|cff33dd88Alertes|r : annonces et sons.\n"
			.. "|cff33dd88Profils|r : profils prêts à l'emploi, partage.\n\n"
			.. "Un réglage introuvable ? Tapez un mot dans la recherche, en haut à droite."] =
		"Everything is set here, and nothing is mandatory: every element has its checkbox.\n\n|cff33dd88Frames|r: size, sorting, tanks, pets, test mode.\n|cff33dd88Look|r: theme, colours, brightness, text.\n|cff33dd88Indicators|r: what is shown on a frame.\n|cff33dd88Lists|r: your spells to track, debuffs to ignore.\n|cff33dd88Clicks|r: mouse, hover keys, macros, resurrection.\n|cff33dd88Alerts|r: announcements and sounds.\n|cff33dd88Profiles|r: ready-made profiles, sharing.\n\nCannot find a setting? Type a word in the search box, top right.",
	["Vous savez l'essentiel. Bon soin !\n\nAstuce : avant un combat important, vérifiez l'onglet Clics. "
			.. "Les changements de clics et de taille demandés en combat s'appliquent dès qu'il se termine.\n\n"
			.. "Le bouton Lyorune au bord de la mini-carte ouvre les options (clic gauche) ou le mode test (clic droit).\n\n"
			.. "Un souci ou un défaut d'affichage ? Tapez |cff33dd88/lyorune bug|r : trois questions, "
			.. "et un rapport prêt à copier pour l'auteur."] =
		"You know the essentials. Happy healing!\n\nTip: before an important fight, check the Clicks tab. Click and size changes requested in combat apply as soon as it ends.\n\nThe Lyorune button on the edge of the minimap opens the options (left click) or test mode (right click).\n\nA problem or a display glitch? Type |cff33dd88/lyorune bug|r: three questions, and a report ready to copy for the author.",
	["Cliquez sur une case pour lancer un sort sur ce joueur, sans le cibler."] = "Click a frame to cast a spell on that player, without targeting them.",
	["Aucun sort n'est encore attribué : vous les choisirez dans l'onglet Clics des options."] = "No spell is assigned yet: you will choose them in the Clicks tab of the options.",
	["Suivant"] = "Next", ["Précédent"] = "Back", ["Terminer"] = "Finish",

	-- Thèmes
	["Néon"] = "Neon", ["Épuré"] = "Clean", ["Verre"] = "Glass", ["Classique"] = "Classic", ["Héroïque"] = "Heroic",

	-- Messages du chat et journal d'erreurs
	["cette version du jeu n'est pas compatible (fonctions manquantes : %s). Lyorune reste désactivé. Détails : /lyorune erreurs"] = "this game version is not compatible (missing functions: %s). Lyorune stays disabled. Details: /lyorune erreurs",
	["le jeu est passé à l'interface %s (Lyorune a été testé pour %s). Tout semble compatible ; en cas de souci, tapez /lyorune erreurs."] = "the game moved to interface %s (Lyorune was tested for %s). Everything looks compatible; if something goes wrong, type /lyorune erreurs.",
	["jeu %s, Lyorune %s testé pour l'interface %s."] = "game %s, Lyorune %s tested for interface %s.",
	["compatibilité : toutes les fonctions nécessaires sont présentes."] = "compatibility: every required function is present.",
	["compatibilité : fonctions manquantes : %s"] = "compatibility: missing functions: %s",
	["%d erreur(s) dans le journal (/lyorune erreurs)."] = "%d error(s) in the log (/lyorune erreurs).",
	["Vider le journal"] = "Clear the log",
	["Ctrl+C pour copier, puis collez le texte à la personne qui vous aide."] = "Ctrl+C to copy, then paste the text to the person helping you.",
	["un allié"] = "an ally",

	-- Nouveautés de chaque version (les clés reprennent exactement les notes de Changes.lua).
	-- Après une publication, ajouter ici la traduction des nouvelles notes, puis relancer python outils/publier.py
	["Nouveau nom : Zenith devient Lyorune. Les commandes sont /lyorune et /lyo."] = "New name: Zenith becomes Lyorune. The commands are /lyorune and /lyo.",
	["Bouton sur la mini-carte : clic gauche pour les options, clic droit pour le mode test. Il se déplace et se désactive dans l'onglet Aide."] = "Minimap button: left click for the options, right click for test mode. It can be moved, and turned off in the Help tab.",
	["Logo de Lyorune dans la liste des addons."] = "Lyorune logo in the addon list.",
	["Inscription runique animée au bas de la fenêtre d'options : passez la souris dessus pour la traduire."] = "Animated runic inscription at the bottom of the options window: hover it to translate it.",
	["Signaler un bug en trois questions avec /lyorune bug : un rapport prêt à copier."] = "Report a bug in three questions with /lyorune bug: a report ready to copy.",
	["Trois préréglages de transparence : discret, semi-transparent, bien visible."] = "Three transparency presets: subtle, semi-transparent, clearly visible.",
	["Diagnostic de position avec /lyorune position, en vue de la flèche de direction."] = "Position diagnostic with /lyorune position, in preparation for the direction arrow.",
	["Changement de spécialisation ou de talents pris en compte sans /reload."] = "Specialization or talent changes are picked up without /reload.",
	["Un joueur déconnecté reste visible avec la mention « Déco »."] = "A disconnected player stays visible, marked \"Offline\".",
	["Notification d'erreur réglable, une seule par session."] = "Adjustable error notification, only one per session.",
	["Mode test : un faux groupe de 5 à 40 joueurs pour régler l'apparence (/lyorune test)."] = "Test mode: a fake group of 5 to 40 players to tune the look (/lyorune test).",
	["Cadres séparés pour les tanks et les familiers, ordre des rôles au choix."] = "Separate frames for tanks and pets, role order of your choice.",
	["Barre de mana des soigneurs, alerte visuelle de vie basse, buffs de groupe manquants."] = "Healer mana bar, low health visual alert, missing group buffs.",
	["Soins sur la durée en icônes ou en barres fines, affaiblissements importants en grand."] = "Heals over time as icons or thin bars, important debuffs shown large.",
	["Touches au survol, résurrection automatique sur le clic de soin."] = "Hover keys, automatic resurrection on the heal click.",
	["Listes personnelles : sorts à suivre, affaiblissements à ignorer ou à mettre en avant."] = "Personal lists: spells to track, debuffs to ignore or to highlight.",
	["Luminosité, opacité, contraste élevé, réduction automatique des cases en grand raid."] = "Brightness, opacity, high contrast, automatic frame shrinking in large raids.",
	["Profils prêts à l'emploi, envoi direct de sa configuration à un joueur, tout réinitialiser."] = "Ready-made profiles, direct sending of your configuration to a player, reset everything.",
	["Traduction anglaise des options."] = "English translation of the options.",
	["Avertissement quand un membre du groupe a une version plus récente."] = "Warning when a group member has a newer version.",
	["Options rangées en huit onglets, avec une recherche."] = "Options sorted into eight tabs, with a search box.",
	["Votre propre case n'est plus estompée comme si vous étiez hors de portée."] = "Your own frame is no longer faded as if you were out of range.",
	["Cinq thèmes, annonces de mana et de résurrection, partage de configuration par code."] = "Five themes, mana and resurrection announcements, configuration sharing by code.",
	["Journal d'erreurs (/lyorune erreurs) et contrôle de compatibilité (/lyorune diag)."] = "Error log (/lyorune erreurs) and compatibility check (/lyorune diag).",
	["Première version pour WoW Forever : cadres, clic-soin, soins en route, dissipation, tutoriel."] = "First version for WoW Forever: frames, click-healing, incoming heals, dispels, tutorial.",
	["Lyorune parle anglais partout : visite guidée, nouveautés, messages du chat et noms des thèmes."] = "Lyorune now speaks English everywhere: guided tour, news, chat messages and theme names.",
	["Sur un jeu en anglais, les annonces proposées (mana, résurrection) sont en anglais dès l'installation."] = "On an English game client, the suggested announcements (mana, resurrection) are in English from the first install.",
	["La fenêtre /lyorune bug donne le lien direct vers le formulaire de signalement, dans votre langue."] = "The /lyorune bug window gives a direct link to the report form, in your language.",
	["Réglage « Afficher les cadres » (onglet Cadres) : en permanence, ou seulement pendant les combats."] = "\"Show the frames\" setting (Frames tab): all the time, or only during fights.",
	["La commande /lyorune diag décrit l'état de chaque cadre, pour comprendre un cadre resté vide."] = "The /lyorune diag command describes the state of each frame, to understand a frame that stays empty.",
	["L'affichage des cadres est confié au jeu lui-même : il reste fiable en plein combat."] = "Showing the frames is now handled by the game itself: it stays reliable in the middle of a fight.",
	["Après le mode test, les vrais cadres reviennent dès le début du combat."] = "After test mode, the real frames come back as soon as the fight starts.",
	["Plus d'erreur quand on relâche la poignée d'un cadre pendant un combat."] = "No more error when releasing a frame handle during a fight.",
	["Les soins en route sont de nouveau accrochés au bout de la barre de vie."] = "Incoming heals are attached to the end of the health bar again.",
	["Macros : dans le choix d'un clic ou d'une touche au survol, le bouton « Macro... » propose trois modèles prêts (bijou puis soin, interrompre puis soigner, annonce puis soin) et une saisie libre."] = "Macros: when choosing a click or a hover key, the \"Macro...\" button offers three ready-made templates (trinket then heal, stop cast then heal, announce then heal) and free typing.",
	["Un code de configuration reçu d'un autre joueur ne peut contenir que des noms de sorts, jamais une commande."] = "A configuration code received from another player can only hold spell names, never a command.",
	["Macros pour vos barres de sorts : Lyorune crée et tient à jour une vraie macro du jeu pour chaque sort de vos clics. Onglet Clics : cliquez sur son icône puis déposez-la dans une barre."] = "Macros for your action bars: Lyorune creates and keeps up to date a real game macro for each spell of your clicks. Clicks tab: click its icon, then drop it on an action bar.",
	["Le rapport de /lyorune erreurs décrit maintenant l'état de chaque cadre."] = "The /lyorune erreurs report now describes the state of each frame.",
	["Les cadres s'affichent de nouveau : le jeu refusait de créer les cases, seul comme en groupe."] = "The frames show up again: the game refused to create the cells, solo as well as in a group.",
	["La fenêtre d'options est plus haute, pour que les macros des barres de sorts tiennent dans l'onglet Clics."] = "The options window is taller, so that the action bar macros fit in the Clicks tab.",
	["Une erreur dans un onglet des options ne cache plus les autres réglages, et elle est notée au journal."] = "An error in one options tab no longer hides the other settings, and it is written to the log.",
	["Vos propres macros du jeu sur un clic : la fenêtre de choix d'un sort montre les macros que vous avez écrites dans /macro."] = "Your own game macros on a click: the spell picker shows the macros you wrote in /macro.",
	["Les macros pour les barres de sorts ne sont plus créées d'office : cochez la case dans l'onglet Clics si vous les voulez. Celles créées par la 1.5.1 sont retirées."] = "Action bar macros are no longer created automatically: tick the box in the Clicks tab if you want them. Those created by 1.5.1 are removed.",
}
