# Journal des versions

Tous les changements notables de Lyorune, version par version. [English version](CHANGELOG.en.md)

Présentation inspirée de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) ; numérotation en [versions sémantiques](https://semver.org/lang/fr/).

<!-- Fichier généré par outils/publier.py à partir de Changes.lua. Ne pas le modifier à la main. -->

## [1.87.1] - 2026-12-30

### Amélioré

- Talents de soin : les builds de donjon du prêtre (Discipline et Sacré) ont maintenant leurs propres points, au lieu de ceux du raid.
- Talents de soin : les chiffres de popularité des builds sont retirés, les sources ne sont pas d'accord entre elles.

### Corrigé

- Mes recharges : un sort de nouveau prêt pendant la recharge globale ne reste plus gris.

## [1.87.0] - 2026-12-30

### Ajouté

- Talents de soin (bouton « Talents » en haut des options, ou /lyorune talents) : 20 builds pour le prêtre, le paladin, le chaman et le druide, pour la montée de niveau, le donjon, le raid et le JcJ. Vos trois arbres montrent ce qu'il vous reste à prendre, et vos points se posent quand vous confirmez, tous ou aucun.
- Un build suivi par spécialisation, et une ligne dans la discussion quand un point se débloque (à éteindre en bas de la fenêtre Talents de soin).

### Amélioré

- Accueil : quelques mots sous Sobre, Standard et Complet disent ce que chacun montre.

### Corrigé

- Accueil : avec une grande case, l'icône de rôle, le nom et la vie ne se couvrent plus dans les vignettes Sobre, Standard et Complet.

## [1.86.0] - 2026-12-29

### Ajouté

- Coût du sort sur votre barre de mana (Alertes, « Signaux de ma mana ») : pendant votre incantation, la mana que le sort va prendre se voit sur votre case, sur la barre, en chiffres, ou les deux. Après un sort instantané ou canalisé (Récupération, Tranquillité), celle qu'il vient de prendre se voit une seconde. Non montré au départ.

### Amélioré

- Le préréglage « Complet » montre aussi le coût du sort sur votre barre de mana. Déjà en « Complet » ? Cliquez de nouveau dessus pour l'avoir.

## [1.85.2] - 2026-12-28

### Corrigé

- Prêtre et paladin : l'icône grise d'Âme affaiblie ou de Longanimité ne se cache plus sous un affaiblissement à dissiper. En Barre et en Bandeau, elle a maintenant sa propre place, et le nom raccourcit un peu si la case est basse. Seules les très petites cases partagent encore cette place.

## [1.85.1] - 2026-12-28

### Corrigé

- Répartir les soigneurs : une case cochée après l'envoi ne change plus la répartition en cours. Elle reste un brouillon jusqu'au prochain envoi, et un joueur qui rejoint le groupe reçoit bien la répartition envoyée.

## [1.85.0] - 2026-12-27

### Ajouté

- Lyorune parle six langues de plus : allemand, espagnol, portugais, coréen, chinois simplifié et chinois traditionnel. La langue de votre jeu est suivie toute seule, et vous pouvez en choisir une autre (« Langue de Lyorune », Général et aide). Traductions à relire : un mot sonne faux ? Dites-le-nous sur GitHub.
- Un canal des soigneurs pour chacune de ces langues, à rejoindre si vous le voulez (Les amis de Lyorune). Éteints au départ.
- Vos raccourcis, vos coins de case et vos listes suivent votre jeu quand il change de langue, et une configuration reçue d'un joueur d'une autre langue retrouve les noms de vos sorts.

### Amélioré

- Les annonces dans la discussion sont écrites dans la langue de Lyorune, tant que vous ne les avez pas réécrites.

### Corrigé

- Soins sur la durée chiffrés sur la barre : les descriptions des sorts sont maintenant lues aussi quand le jeu est en allemand, en coréen ou en chinois.

## [1.84.0] - 2026-12-27

### Ajouté

- « Sauvetage prêt » (Vie et portée) : les prêtres peuvent choisir Mot de pouvoir : Bouclier comme sort d'urgence.
- « Sauvetage prêt » : si Âme affaiblie empêche votre Bouclier, ou Longanimité votre Bénédiction de protection, une icône grise couvre celle du sort : il ne partirait pas sur ce joueur.

### Corrigé

- Âme affaiblie et Longanimité au bout de vos soins : un effet plus long posé par un joueur n'est plus pris pour l'une d'elles.

## [1.83.0] - 2026-12-25

### Ajouté

- « Bénédictions supérieures » (Buffs et répartition) : pour les paladins, une seule ligne par classe quand tous ses joueurs attendent la même bénédiction de vous, avec le Symbole des rois compté. Classe mélangée : les simples restent proposées. Éteint au départ.

## [1.82.0] - 2026-12-25

### Ajouté

- « Esprit divin pour tout le monde » (Buffs et répartition, Mes buffs) : pour les prêtres, Esprit divin et Prière d'Esprit sont proposés aussi pour les guerriers, les voleurs et les chasseurs. Éteint au départ.

### Corrigé

- Accueil : la miniature du cadre de raid suit tout de suite un réglage rétabli par sa rune d'or.

## [1.81.0] - 2026-12-25

### Ajouté

- « En raid seulement » (Disposition, Cadres affichés) : le cadre du groupe et ses familiers sont cachés quand vous êtes seul ou en groupe de cinq, et reviennent tout seuls en raid, même en combat. Tanks, Cible et Épinglés gardent leur interrupteur. Éteint au départ.
- « Groupes par rangée » (Disposition, Rangement) : les groupes d'un grand raid passent à la ligne après 2 à 5 groupes. Avec 4, un raid de 40 tient en deux rangées de 4 groupes. « Tous à la suite » au départ.

## [1.80.0] - 2026-12-25

### Ajouté

- Préparer un profil par taille : un bouton, dans Profils et partage, crée un profil pour chaque taille de groupe qui n'en a pas (5, 10, 20, 40 joueurs), avec vos réglages du moment, et le relie à sa taille. Aucun profil n'est remplacé.
- Aperçu du profil prévu, sur l'Accueil : la miniature de votre cadre de raid prend l'apparence du profil prévu pour 5, 10, 20 ou 40 joueurs, sans le charger. Éteint au départ, avec les profils automatiques.

### Amélioré

- Cocher « Changer de profil tout seul » applique tout de suite le profil de la taille du moment, sans attendre que le groupe change.

### Corrigé

- Options : à 20 ou 40 joueurs, la miniature de l'Accueil et les vignettes de « Taille des cases » placent le nom et les icônes comme vos vraies cases réduites.

## [1.79.0] - 2026-12-25

### Ajouté

- Trois préréglages en haut de l'Accueil : Sobre (l'essentiel pour soigner), Standard (comme à l'installation) et Complet (cible, sorts incantés sur vous, pertes de contrôle...). Un clic choisit ce qui s'affiche sur vos cases, pour le profil en cours seulement.
- « Revenir », sous les préréglages, rend ce que montraient vos cases avant de les essayer. Forme, taille, couleurs, raccourcis et sons ne changent jamais.

## [1.78.0] - 2026-12-25

### Ajouté

- Case de votre cible : elle s'estompe quand l'ennemi est hors de portée de votre sort sur lui (celui du clic gauche, sinon le premier de vos raccourcis qui en a un).

### Amélioré

- Choix d'un sort sur un ennemi : pour les prêtres, paladins, chamans et druides, les sorts utiles à un soigneur sont rangés par usage (Attaquer, Interrompre, Contrôler, Retirer un buff). Le reste est dans « Autres sorts ».
- Infobulle au survol d'un ennemi : elle ne montre que ce que vos raccourcis lancent sur lui.

### Corrigé

- Un personnage amical hors du groupe (une escorte, par exemple) n'est plus estompé alors qu'il est tout près.
- Choix d'un sort : la liste des rangs se ferme quand vous passez à un autre raccourci.

## [1.77.0] - 2026-12-24

### Ajouté

- Vos sorts sur un ennemi : en haut de Sorts et raccourcis, « Mes raccourcis sur : Ennemis ». Les mêmes clics et les mêmes touches lancent vos sorts offensifs sur une case qui montre un ennemi (Cible, Focalisation), même en combat.
- Raccourci réservé aux ennemis : un clic ou une touche qui ne lance rien sur un allié.
- Touche sans sort d'ennemi : au survol d'un ennemi, une touche qui n'a qu'un soin peut lancer ce que votre barre d'action a sur cette touche. Au départ, elle ne fait rien, comme avant.

### Amélioré

- Un sort qui marche des deux côtés, comme Dissipation de la magie : Lyorune propose une fois de le poser aussi sur les ennemis, sans jamais le faire seul.

### Corrigé

- Importer des raccourcis sans touche au survol ne retire plus les variantes ni les bijoux de vos propres touches.

## [1.76.0] - 2026-12-24

### Ajouté

- Allié sous Contrôle mental : sa case devient violette et rayée, avec un masque, tant qu'il vous attaque, et un message à l'écran peut dire son nom. Deux réglages éteints au départ, dans Joueurs et dans Alertes. Dites-nous comment cela se passe face à un vrai Contrôle mental !
- Vos raccourcis sur un allié contrôlé : ne rien lancer, comme sur un ennemi (au départ, rien ne change), ou un sort à vous par raccourci. À choisir en haut de Sorts et raccourcis, « Mes raccourcis sur : Allié contrôlé ».

### Corrigé

- Une macro renommée ou supprimée l'est aussi dans les variantes de vos raccourcis (sur un ennemi, en JcJ, sur un tank).

## [1.75.3] - 2026-12-23

### Corrigé

- Mode test : vos touches au survol marchent sur les fausses cases, comme vos clics, et ne provoquent plus d'erreur à chaque passage de la souris. Elles reprennent leur rôle normal quand le mode test se ferme.

## [1.75.2] - 2026-12-22

### Corrigé

- Prêtre et paladin : Âme affaiblie et Longanimité ne disparaissent plus sur une case trop courte (Barre et Bandeau à leur taille de départ). Leur icône grise passe à la dernière place des affaiblissements, avec ses secondes, tant qu'aucun autre affaiblissement ne prend cette place.

## [1.75.1] - 2026-12-21

### Corrigé

- Buffs manquants et recharges : ils restent toujours sous vos cadres. Près du bas de l'écran, vos cadres s'arrêtent assez haut pour leur laisser la place, au lieu de les voir passer au-dessus.
- Un joueur qui arrive en plein combat a déjà sa place : celle d'un groupe complet est gardée en bas de l'écran (5 joueurs, ou 10, 20 et 40 en raid).
- Mes recharges se replacent aussitôt après un déplacement des cadres, même quand aucun buff ne manque.

## [1.75.0] - 2026-12-21

### Ajouté

- Sauvetage prêt : en combat, quand un joueur passe sous le seuil de vie basse et que votre sort d'urgence est prêt (Suppression de la douleur, Imposition des mains, Rapidité de la nature...), son icône paraît au centre de sa case. En recharge : rien, pas de fausse promesse. Éteint au départ. (Options › Vie et portée › Sauvetage prêt)
- Qui a posé le défensif : avec « Distinguer », le gros défensif que vous avez posé paraît en vert et un quart plus grand, celui reçu d'un autre (Bénédiction de protection ou de sacrifice, Suppression de la douleur) en or, le sien en bleu. Un seul à la fois, le vôtre devant : vous ne doublez plus un défensif. Régénération frénétique et la potion d'invulnérabilité rejoignent la liste. (Options › Joueurs › Qui a posé le défensif)

## [1.74.0] - 2026-12-20

### Ajouté

- Fenêtre des options à votre taille : tirez son coin bas droit pour l'agrandir ou la réduire d'un bloc, de 75 à 115 % (double-clic : taille normale). La taille est retenue pour tous vos personnages.

## [1.73.0] - 2026-12-20

### Ajouté

- Nouveautés discrètes : après une mise à jour, une seule ligne dans le chat avec le lien [Voir les nouveautés], et un point d'or sur le bouton de la mini-carte tant qu'elles ne sont pas lues. Au choix : ligne dans le chat, fenêtre ou rien. (Options › Général et aide › Aide)
- Aide et signalement : le bouton « Un souci ? », en haut des options, ouvre une petite fenêtre avec Signaler un bug, le journal d'erreurs et les adresses Discord, CurseForge et GitHub à copier. Aussi : /lyorune souci.

### Amélioré

- Les fenêtres de Lyorune restent d'un bloc : celle d'un autre addon ouverte en même temps ne se mélange plus avec elles, et le texte des nouveautés a un fond plein dans tous les thèmes.
- Le rapport de bug donne aussi le Discord et CurseForge, pour qui n'a pas de compte GitHub.

### Corrigé

- Une fenêtre rouverte pendant son fondu de fermeture (assistant de macro, import, choix d'un sort) ne se referme plus aussitôt.

## [1.72.0] - 2026-12-20

### Ajouté

- On incante sur moi : pendant qu'un ennemi vous incante un sort, votre case prend le repère que le jeu met sur ses barres de nom ; au choix, le nom du joueur visé sur les cases Cible et Focalisation, une teinte quand le jeu juge le sort important, et le nom de celui qui a coupé votre sort. Éteint au départ. (Options › Joueurs › On incante sur moi)
- Contrôle à dissiper d'abord : un contrôle que vous pouvez dissiper passe devant les autres au centre de la case, liseré à la couleur de son type. Éteint au départ. (Options › Affaiblissements › Contrôle à dissiper d'abord)
- Perte de contrôle : l'icône et les secondes restantes d'un joueur étourdi, apeuré, réduit au silence ou dont une école de sorts est verrouillée (avec un cadenas), même en combat ; au choix, un liseré rouge pour un soigneur. Éteint au départ. (Options › Affaiblissements › Perte de contrôle)
- Profil dès l'entrée en instance : en raid et en champ de bataille, le profil de la taille prévue par l'instance s'applique dès l'entrée, au lieu de changer pendant que le groupe se remplit. Éteint au départ. (Options › Profils et partage › Profil dès l'entrée en instance)

### Corrigé

- La boisson en cours passe devant la couronne du chef de groupe, comme l'image de mana basse.
- Options : les vignettes du contour de ma cible, de la menace et du liseré de mana basse montrent un trait net et égal sur chaque côté.
- Relevé d'état des cadres : l'opacité de chaque couche se lit correctement.

## [1.71.1] - 2026-12-19

### Corrigé

- Champ de bataille : votre buff unique (Épines par exemple) n'apparaît plus deux fois sur votre case, en couleur et en gris juste au-dessus.
- Les cadres ne restent plus collés à la souris après un glisser sur l'étiquette du groupe, même si le groupe change ou si le combat commence.
- Plus de carrés noirs vides sur les cases après un écran de chargement (téléport, instance).
- L'icône de boisson (mana basse) ne s'affiche plus sur un joueur mort ou déconnecté.

## [1.71.0] - 2026-12-19

### Ajouté

- Ma cible sur les cases : un contour bien visible autour de la case du joueur que vous ciblez, Fine ou Épaisse, de la couleur de votre choix ; votre focalisation aussi, d'une autre couleur. Il ne cache ni la dissipation, ni la menace, ni le viseur. (Options › Joueurs › Ma cible sur les cases)
- Porteur du drapeau : en champ de bataille, le joueur qui porte le drapeau a le fanion du jeu sur sa case, à la place de la couronne du chef ; un porteur ennemi en cible ou en focalisation l'a aussi. Allumé au départ. (Options › Champ de bataille › Porteur du drapeau)
- Un profil par taille de champ de bataille : 10, 15 ou 40 joueurs par camp, chaque taille a sa ligne de profils automatiques. (Options › Champ de bataille › Un profil par taille de champ de bataille)

## [1.70.1] - 2026-12-18

### Corrigé

- Options, onglet Ciblage : les vignettes du viseur montrent seulement le viseur, comme prévu (sans couronne, drapeau, icône de rôle ni texte de vie en trop) ; le petit faux groupe sous la case témoin n'affiche plus de viseur.

## [1.70.0] - 2026-12-18

### Ajouté

- Joueur frappé par ma cible : en donjon et en raid, un viseur aux quatre angles sur la case du joueur que frappe votre cible, ou le boss mis en focalisation pendant que vous ciblez vos alliés. Barres de nom ennemies nécessaires (touche V). Éteint au départ. (Options › Joueurs › Joueur frappé par ma cible)
- Case de la cible de ma focalisation, dans le cadre « Cible » : le joueur que votre focalisation frappe, avec ses auras, en combat aussi. (Options › Disposition › Case de la cible de ma focalisation)
- Assister : un raccourci prend la cible du joueur cliqué ; un clic sur la case du tank et vous visez ce qu'il combat. (Options › Sorts et raccourcis)

### Amélioré

- Une fonction coupée montre quand même son effet dans ses vignettes, en pâle, avec la phrase « Coupé » : vous voyez à quoi elle sert avant de la cocher.

### Corrigé

- La boisson de mana basse passe toujours devant la couronne du chef de groupe.
- En combat, le message de report ne part plus tout seul : seulement quand vous changez un réglage, une fois, avec la raison.
- Chaque forme de case garde sa taille, son texte et sa mana ; en revenant sur une forme, ses icônes sont à leur place.
- Chaque aura privée au centre des cases a de nouveau son infobulle au survol.

## [1.69.1] - 2026-12-15

### Corrigé

- En entrant dans une instance, des cadres noirs vides n'apparaissent plus quelques secondes à la place de vos soins sur la durée : les icônes n'ont plus de fond noir, leur liseré est fait de bords fins.

## [1.69.0] - 2026-12-15

### Ajouté

- Cases qui se rangent seules selon leur taille : Barre, Bandeau, Tuile et Carré gardent des icônes de 16 pixels et au moins 8 lettres du nom, même étroits. Barre : le nom et la vie en haut, une ou deux rangées d'icônes dessous. Bandeau : sur deux lignes, une ou deux rangées d'icônes au bout. Tuile basse : comme la Barre, puis comme le Bandeau. Carré : vos soins sur deux lignes quand la hauteur le permet. Une phrase sous la Hauteur dit la disposition prise. (Options › Apparence)
- Taille minimale calculée pour chaque forme, selon la police et vos sorts dans les coins : les curseurs ne descendent pas plus bas, et les cases plus petites, familiers compris, y sont remontées. (Options › Apparence)
- Icônes hors de la case en Barre et Bandeau : en groupe de cinq, vos soins et les affaiblissements à droite de la case, les familiers et le bandeau des buffs sous le groupe. En raid, elles restent dans la case. (Options › Apparence)
- Lisibilité des icônes dans les options : sous chaque forme, une pastille dit leur taille en groupe et en raid de 40 (verte à 16 pixels, orange en dessous) ; un trait vert sur la Largeur et la Hauteur marque la plus petite taille où toutes tiennent à 16 pixels. (Options › Apparence)
- « Lisible sur mon écran » : les 16 pixels comptés en vrais pixels de votre écran, avec l'échelle du jeu. Éteint au départ. (Options › Apparence)
- Profil prêt « Raid 40 » : les plus petites cases de votre forme où 3 soins et 2 affaiblissements restent à 16 pixels ; « Revenir » rend vos réglages d'avant. (Options › Profils et partage)
- Buffs manquants : sans chandelles, baies ou poudre, la version simple est proposée avec « composant manquant » en orange, et le nombre qui reste s'affiche quand il est bas ; une aura qu'un autre paladin fait déjà porter n'est plus proposée ; le panneau se cache pendant un trajet en vol. (Options › Buffs et répartition)

### Amélioré

- Nouvelles tailles de départ : Barre 122 × 50, Bandeau 128 × 30, Carré 74 × 62.
- Petite case : l'Âme affaiblie part avant vos affaiblissements, le buff unique avant les lettres du nom. En Tuile, le buff passe à 16 pixels.
- Profils prêts : chacun montré par une vraie case à la taille qu'il donne, jamais sous le minimum de la forme. (Options › Profils et partage)
- Fureur vertueuse : proposée seulement quand vous tankez, ou toujours si vous le choisissez ; un message vous prévient si elle reste sur vous en groupe alors que vous n'êtes pas le tank. (Options › Buffs et répartition)
- Rôle : quand le groupe ne vous en donne aucun, votre Posture défensive ou votre Forme d'ours vous fait tank.
- Familiers : jamais plus petits que le minimum de leur forme, jamais plus grands qu'un joueur.
- Vignettes des options : affaiblissements depuis la gauche, soins à droite, comme sur les cases ; la bulle de chaque forme dit comment elle se range.

## [1.68.1] - 2026-12-13

### Corrigé

- Accueil, miniature « Votre cadre de raid » : le repère 4 (« Mes buffs sur les cases ») est de nouveau sur l'icône du buff à reposer, avec le nouveau placement des icônes.

## [1.68.0] - 2026-12-13

### Ajouté

- Buffs manquants selon votre classe et votre spécialisation : Cri de guerre du guerrier (seulement avec assez de rage), armure du démoniste et du mage, aspects et Aura de précision du chasseur. Arme du chaman, bouclier et aura du paladin sont proposés d'après vos talents ; vos choix sont retenus pour chaque spécialisation. (Options › Buffs et répartition)
- Rôle des autres joueurs : quand le groupe n'en donne aucun, Lyorune suit le tank principal du raid, puis la spécialisation que leurs addons annoncent.
- Nouveau placement des icônes dans les quatre formes : icônes de 16 pixels, gardées en raid de 40 ; aucun élément n'en couvre un autre ni ne sort de la case ; nom toujours lisible ; une seule alerte et le marqueur de raid au centre.
- Affaiblissements que vous pouvez dissiper un quart plus grands, avec le badge de leur type sur le coin. (Options › Affaiblissements)
- Petite case : quand la place manque, le moins utile part d'abord (soins des autres, icône de classe), jamais vos soins ni ce qui est à dissiper. (Options › Apparence)
- Nouveaux sorts suivis sur les cases : Fleur de vie, Suppression de la douleur, Cape d'ombre, Rage du chaman, Bouclier de terre d'un autre chaman.

### Amélioré

- Fureur vertueuse : proposée seulement au paladin tank. Bénédiction de puissance : proposée d'abord au paladin Vindicte. (Options › Buffs et répartition)
- « Mes buffs » dit pour quelle spécialisation les cases valent, et l'assistant de départ propose votre rôle d'après vos talents. (Options › Buffs et répartition)
- Moins de travail en raid : les classes dont tous les buffs sont pour elles-mêmes ne lisent plus ceux des autres joueurs.
- Tailles de départ et tailles minimales revues pour chaque forme ; les tailles que vous avez déjà réglées ne changent pas. (Options › Apparence)
- Placement des éléments : l'éditeur signale un élément qui en couvre un autre.
- Clic droit sur l'étiquette « Groupe » : un interrupteur pour ne plus ouvrir les options par accident. (Options › Disposition)

### Corrigé

- Groupes en lignes : les buffs manquants et « Mes recharges » restent collés sous les cases, quelle que soit leur forme, sans couvrir les familiers.
- Noms avec nom de famille de WoW Forever : Lyorune reconnaît votre personnage pour votre rôle, les répartitions et les résurrections.
- Donjon et champ de bataille : vos propres buffs et le porteur « Moi » sont reconnus même quand le jeu cache sa réponse. (Options › Buffs et répartition)

## [1.67.3] - 2026-12-13

### Corrigé

- Les marqueurs de raid (étoile, crâne...) s'affichent de nouveau sur les cases.
- Interface transférée vers un autre personnage ou un autre joueur, par un profil ou un code : chaque élément garde sa place et sa taille. (Options › Profils et partage)
- Groupes en lignes avec les familiers : ils se placent sous leur maître et n'écartent plus les joueurs.
- Fenêtre des buffs manquants fermée par la croix : elle revient dès qu'un autre buff manque, à vous ou à votre groupe. (Options › Buffs et répartition)
- Placement des éléments : le bouton « Copier les placements de... » ne recouvre plus les cases à cocher du dessous.

## [1.67.2] - 2026-12-12

### Corrigé

- Buffs manquants : proposés dès qu'un coéquipier sort de combat, se relève ou revient près de vous, les joueurs à portée d'abord. (Options › Buffs et répartition)
- Un buff enlevé juste après avoir été posé est proposé de nouveau tout de suite. (Options › Buffs et répartition)
- Après un /reload ou un écran de chargement, les buffs manquants s'affichent bien, enchantement d'arme du chaman compris. (Options › Buffs et répartition)
- Avec « Icônes avec une infobulle » sur « Toutes », les buffs à reposer ont aussi la leur ; une icône apparue en combat retrouve la sienne à la fin du combat. (Options › Affaiblissements)
- Tailles de raid de WoW Forever : 10, 20 et 40 joueurs, plus de 25. Un profil choisi pour 25 joueurs passe à 20. (Options › Profils et partage)
- Icônes des affaiblissements : dans l'exemple, l'infobulle n'est plus coupée et des ronds remplacent les rectangles devant les noms. (Options › Affaiblissements)
- Fenêtre « Performances » : les noms d'addons longs ne se chevauchent plus. (Options › Général et aide)
- Thèmes de classe : l'emblème est centré sur l'angle de la case témoin. (Options › Général et aide)

## [1.67.1] - 2026-12-12

### Amélioré

- Case témoin : passez la souris sur le trait d'or, au bord gauche, « À quoi ça sert » dit pour quel groupe ou quel joueur il est là, et où le changer. (Options › Buffs et répartition)

## [1.67.0] - 2026-12-12

### Amélioré

- Plus léger à la connexion : la fenêtre d'options, les nouveautés, l'assistant et la visite guidée ne se chargent qu'à leur première ouverture. Tant que vous ne les ouvrez pas, elles ne prennent pas de mémoire.
- Lyorune a maintenant deux dossiers, « Lyorune » et « Lyorune_Options » : gardez les deux. Après cette mise à jour, quittez le jeu et relancez-le.
- Options ouvertes pour la première fois en plein combat : un message vous prévient, et elles s'ouvrent toutes seules à la fin du combat. Ensuite, elles s'ouvrent aussi en combat.

## [1.66.0] - 2026-12-12

### Ajouté

- Fenêtre d'options redessinée : chaque chapitre tient sur une page, une ligne par réglage, et des onglets qui suivent votre lecture.
- Options : la plupart des parties s'ouvrent sur une image qui suit vos réglages (vos vrais soins, soins en route, portée, recharges, alertes) ; un clic sur un dessin mène à son réglage.
- Accueil : votre cadre de raid en miniature et vos raccourcis dessinés sur une souris et un clavier, avec l'icône de chaque sort. (Options › Accueil)
- Apparence : formes, thèmes, couleurs et textes se choisissent sur des vignettes de vraies cases. (Options › Apparence)

### Amélioré

- Barre d'incantation : juste sous votre case, au lieu du bas du groupe. (Options › Mes soins)
- Vie basse : la vie restante passe au rouge, au lieu d'un liseré qu'on confondait avec la menace. (Options › Vie et portée)
- Secondes sur vos soins, règle des 5 secondes et « Mes recharges » : allumées au départ pour les nouveaux joueurs et les nouveaux profils.
- Thèmes des fenêtres en petits boutons, en-têtes animés en MMORPG, Noël et thèmes de classe. (Options › Général et aide)

### Corrigé

- Mode test : chaque soin sur la durée n'est montré qu'une fois, et l'enchantement d'arme manquant du chaman apparaît.
- Bouton de la mini-carte : il suit le bord d'une mini-carte carrée (ElvUI). (Options › Général et aide)

## [1.65.4] - 2026-12-06

### Corrigé

- Chaque personnage garde son propre profil en cours : un profil créé sur un autre personnage n'est plus écrasé à la déconnexion, et un personnage sans profil en reçoit un à son nom à sa première connexion.

## [1.65.3] - 2026-12-04

### Corrigé

- Réduire les cases en grand raid : plus douce, selon la forme (Barre et Bandeau en largeur seulement, le Carré ne change pas), jamais sous les tailles minimales ; icônes et nom restent lisibles à 40 joueurs.
- Cases jusqu'à 240 de large : en Bandeau, « Grand et lisible » est enfin plus grand que « Donjon », et « Compact » rétrécit vraiment.
- Vignettes de « Forme des cases » : chaque forme montrée comme une vraie case, avec vos icônes et vos placements.

## [1.65.2] - 2026-12-04

### Corrigé

- Profils prêts à l'emploi : ils gardent la forme de vos cases et l'agrandissent ou la réduisent, icônes et nom bien rangés ; votre texte de vie, vos soins et votre rangement ne changent plus, et « Revenir » rétablit les tailles d'avant.
- Barre et Bandeau sans texte de vie : le nom prend toute la place.

## [1.65.1] - 2026-12-04

### Corrigé

- Plus d'erreur Lua en donjon sur la portée du familier d'un autre joueur.

## [1.65.0] - 2026-12-04

### Ajouté

- Thèmes de classe pour les fenêtres : druide, prêtre, paladin, chaman, ou selon votre classe. (Options › Général et aide)

## [1.64.0] - 2026-12-03

### Ajouté

- Thème de Noël pour les fenêtres : neige qui tombe, guirlande de runes. (Options › Général et aide)

### Amélioré

- Thème des fenêtres choisi dans une liste déroulante. (Options › Général et aide)

## [1.63.2] - 2026-12-02

### Corrigé

- Buffs de groupe en raid : une seule ligne « Tout le raid », même avec vos groupes à buffer.

## [1.63.1] - 2026-12-02

### Corrigé

- Mode test : le faux groupe s'affiche de nouveau (bloqué en 1.63.0).
- Mode test : chaque tank et chaque soigneur a une classe qui tient ce rôle.

## [1.63.0] - 2026-12-02

### Ajouté

- Soins des autres soigneurs : leurs soins sur la durée déjà posés, en icônes bordées de gris, même en combat. (Options › Mes soins)
- Texte de vie « Vie et total » (1400 / 2000), lisible en combat. (Options › Apparence)

### Amélioré

- « Vie et total » sur deux lignes en Barre et Bandeau : le nom garde sa place.
- Rangs propres à Forever reconnus pour les soins sur la durée, les défensifs et les buffs.

## [1.62.0] - 2026-12-02

### Ajouté

- Case de la cible : un personnage non joueur amical (une escorte) s'estompe hors de portée du sort du clic gauche.

## [1.61.0] - 2026-12-02

### Amélioré

- Visite guidée : la carte des cases montre où cliquer sur la case encadrée.
- Visite guidée : la carte « Placer les cadres » dit où masquer les cadres du jeu (œil « Masquer les groupes » en raid, mode Édition en groupe).

## [1.60.2] - 2026-12-01

### Amélioré

- Plus léger : moins de calcul à chaque mise à jour des cadres, options fermées.

### Corrigé

- /lyorune tuto en combat : la visite guidée ne s'arrête plus sur la carte des cases.
- Assistant de départ : « Passer » rend la forme d'avant et laisse le mode test ouvert.
- Carnet remis à zéro dans un donjon : plus de soins négatifs à la sortie. (Options › Les amis de Lyorune)

## [1.60.1] - 2026-12-01

### Amélioré

- Plus léger : la fenêtre d'options calcule moins à l'ouverture et à chaque clic changé.

### Corrigé

- Bulle d'aide rétablie sur quelques réglages : Taille des familiers, Sort de groupe dès, Icônes montrées...
- La ligne « Entre joueurs » suit la synchronisation rétablie par sa rune d'or. (Options › Profils et partage)
- /lyorune verrou et /lyorune annuler : les options ouvertes suivent tout de suite.

## [1.60.0] - 2026-12-01

### Ajouté

- Mode test vivant : le faux groupe prend des coups, se soigne, s'éloigne, boit, se déconnecte, et Leeroy attend d'être relevé.
- Mode test : vos clics lancent vos vrais sorts sur vous, et la fausse case réagit comme une vraie (soin, buff, dissipation, résurrection).
- Mode test : les buffs manquants du faux groupe dans le bandeau, un clic les pose.
- Mode test : des pseudos connus de WoW, et vous à la place 2 avec votre vraie mana.

## [1.59.5] - 2026-12-01

### Amélioré

- Plus léger : mode test, thème des fenêtres et icônes d'affaiblissement demandent moins de calculs.

### Corrigé

- Mode test : le bandeau des buffs et Mes recharges se posent sous le faux groupe, plus sur la case du Joueur 1.
- Partage : « Liseré de ma mana basse » et « Mana basse des soigneurs » passent à l'import. (Options › Profils et partage)
- Familier : ses icônes ont la taille de sa case dès la connexion.
- Petit écran : une fenêtre ouverte à côté des options ne se pose plus dessus.

## [1.59.4] - 2026-12-01

### Amélioré

- Plus léger : recharges, alertes de mana et placement des éléments demandent moins de calculs.

### Corrigé

- Mana cachée : l'alerte de mana faible ne sonne plus à chaque passage, elle dure jusqu'à la remontée. (Options › Alertes)
- Barre et Bandeau : le texte de vie poussé à gauche et les petits chiffres restent dans la case. (Options › Apparence)
- Barre ou Bandeau étroits : seuls les petits chiffres qui tiennent restent, celui des soins d'abord. (Options › Vie et portée)
- Placement : « Remplir la place » donne bien sa plus grande taille à la couronne du chef. (Options › Apparence)

## [1.59.3] - 2026-12-01

### Amélioré

- Plus léger : buffs, macros et synchronisation demandent moins de calculs.

### Corrigé

- Un buff cliqué sur un joueur à nom de famille ne le met plus « hors de vue ». (Options › Buffs et répartition)
- En raid, un buff de groupe lancé sur moi compte pour mon propre groupe. (Options › Buffs et répartition)
- Bandeau des buffs, Mes recharges et Mes totems restent à leur place quand le jeu cache la position des cases.
- Une macro de /macro glissée sur Mes macros est de nouveau copiée. (Options › Sorts et raccourcis)
- Assistant de macro : le rang choisi au clic droit est bien lancé. (Options › Sorts et raccourcis)
- Une macro « [target={cible}] » vise bien la case cliquée. (Options › Sorts et raccourcis)
- En raid, je ne me compte plus moi-même parmi ceux qui ont Lyorune.
- Répartir les soigneurs : toutes les colonnes tiennent, même avec 8 groupes et 5 tanks. (Options › Buffs et répartition)
- Effacer pour tous refusé en combat de boss : les cases cochées restent. (Options › Buffs et répartition)
- Répartitions de plus de 10 joueurs et configuration envoyée en instance arrivent en entier. (Options › Buffs et répartition)
- Une configuration reçue incomplète n'est plus proposée. (Options › Profils et partage)

## [1.59.2] - 2026-11-30

### Amélioré

- Plus léger : clics, auras, icônes des cases et mana demandent moins de calculs.

### Corrigé

- Une macro longue avec un sort « Hors combat » part de nouveau : le sort hors combat est retiré si la macro devient trop longue.
- En raid, les coins de mes soins posés avant le combat restent pendant le combat (Options › Mes soins › Coins de la case).
- Un affaiblissement de ma liste ne fige plus les icônes en combat et ne sonne qu'une fois (Options › Affaiblissements › Son pour ceux de ma liste).
- Les icônes d'une case ne montrent plus l'ancien joueur quand le jeu refuse le nouveau.
- Liseré de ma mana basse et règle des 5 secondes aussi pour un chasseur qui a de la mana (Options › Alertes).

## [1.59.1] - 2026-11-30

### Amélioré

- Plus léger : changement de spécialisation, vie, arrivée des joueurs, entrée et sortie de combat demandent moins de calculs.

### Corrigé

- La case de ma focalisation suit le changement de focalisation, même sans la case de la cible de ma cible (Options › Disposition › Case de ma focalisation).
- L'œil « hors de vue » vient aussi quand un second sort est refusé pendant l'incantation.
- La remise à zéro de la position garde le canal rejoint et le porteur des buffs.
- Journal d'erreurs plus fiable : l'erreur qui revient passe en tête, plus de blocage sur une entrée incomplète.

## [1.59.0] - 2026-11-30

### Ajouté

- Halo fixe autour de la barre de menace, de sa couleur, sans clignotement (Options › Joueurs › Intensité de la surbrillance).

### Amélioré

- Bordure et barre de menace réunies : barre lumineuse pour tous au départ, bordure rouge, les deux ou non (Options › Joueurs › Montrer la menace).

### Corrigé

- Aide de la menace : jaune, il va prendre le monstre ; orange, il l'a mais va le perdre ; rouge, il l'a solidement.
- Plus d'« Action interdite » en ouvrant les options en combat.

## [1.58.0] - 2026-11-30

### Ajouté

- Résurrection et invocation : le temps restant pour accepter s'affiche sur la case (Options › Joueurs).
- Coche verte quand un joueur se relève.

## [1.57.0] - 2026-11-29

### Ajouté

- Infobulles des icônes : survolez une icône d'une case, même en combat, pour savoir ce que fait l'aura et son temps restant (la petite infobulle du jeu). Au départ, les affaiblissements seulement (grande icône des affaiblissements importants comprise) ; « Toutes » au choix. Le clic et vos touches au survol partent toujours sur la case. Réglages « Infos des icônes » et « Icônes avec une infobulle », chapitre Affaiblissements, partie Icônes.

## [1.56.1] - 2026-11-29

### Corrigé

- Icônes de résurrection et d'invocation : les images du jeu s'affichent enfin sur les cases (elles ne dessinaient rien sur WoW Forever), et votre propre résurrection en cours se voit sur la case du mort, même sans synchronisation.
- Un familier n'est plus jamais affiché « Déco ».
- Appel : la coche, la croix et le sablier s'affichent de nouveau au centre des cases (un « ? » rouge les remplaçait).
- Case témoin et « Placer les éléments » : l'icône centrale montre tour à tour l'appel, la résurrection et l'invocation.
- « Placer les éléments » : un élément décoché reste en transparence, il ne semble plus revenir à l'ouverture de la fenêtre.

## [1.56.0] - 2026-11-29

### Amélioré

- Options rangées en treize chapitres, par ce que vous regardez : chaque réglage à côté de ce qu'il montre, nouveau chapitre Buffs et répartition, Fenêtre et aide devient Général et aide. Vos réglages ne changent pas.
- Case témoin : chaque élément allumé s'y voit, à la place où vous l'avez mis, et « Placer les éléments de la case... » s'ouvre juste sous elle.

## [1.55.3] - 2026-11-28

### Corrigé

- Annonce « Mana remontée » sur WoW Forever : elle part au bon moment, le jeu disant lui-même quand votre mana atteint le seuil (une estimation reste en secours).

## [1.55.2] - 2026-11-28

### Corrigé

- Âme affaiblie et Longanimité (« Toujours montrés », et au bout des soins du prêtre et du paladin) : de nouveau visibles sur les cases, le jeu cachant leur numéro.
- « À mettre en avant » et « À ignorer » : un affaiblissement que le jeu ne laisse pas reconnaître passe en gris, avec l'explication au survol, et ne laisse plus de place vide.

## [1.55.1] - 2026-11-28

### Corrigé

- Placements par personnage : sur WoW Forever, deux personnages au même prénom ont maintenant chacun les leurs (le nom de famille compte).

## [1.55.0] - 2026-11-28

### Ajouté

- Vos soins sur la durée sur la barre : ce qu'ils vont encore rendre, le prochain coup plus franc, la descente à chaque coup, même en combat (Rénovation, Récupération, Rétablissement, Remous, Pénitence, Croissance sauvage).
- Votre Prière de guérison en attente sur le joueur qui la porte, suivie quand elle saute.

### Amélioré

- Alerte de gaspillage : la part qui sera perdue se voit aussi sur la fin de la vie, même à pleine vie.

## [1.54.0] - 2026-11-28

### Ajouté

- Soins en route de qui : votre soin au bout de la vie, puis celui des autres soigneurs, plus pâle (Séparés, Les miens, Tous ensemble), même en combat.
- Alerte de gaspillage : votre soin en route devient ambre quand les soins en route dépassent la vie qui manque, cuivre au-delà d'un quart de la vie.
- Votre soin en route se remplit pendant votre incantation, et un bref éclat montre où il vient de tomber.
- Chiffre des soins en route (« +2,1k »), éteint au départ, même en combat.

## [1.53.0] - 2026-11-28

### Amélioré

- Soins en route, bouclier et absorption de soins glissent en douceur, comme la vie ; bouclier rayé à la suite de la vie ; sur une barre verte, les soins en route pâlissent pour rester visibles.

## [1.51.1] - 2026-11-27

### Corrigé

- Druide : l'icône de rôle ne reste plus en DPS ou en tank après un passage en forme de félin ou d'ours. Le rôle vient de l'arbre de talents le plus rempli (Restauration : soigneur, Équilibre : DPS) et passe aux autres joueurs qui ont Lyorune. Réglage « Rôle du druide d'après ses talents » dans Joueurs, essai avec la commande /lyorune role.
- Plus d'erreur au relevé de la position des cadres quand le jeu garde secrète la visibilité d'un élément.

## [1.51.0] - 2026-11-27

### Ajouté

- Liste « Toujours montrés » : Âme affaiblie et Longanimité visibles pour toutes les classes, aussi en « Utiles » et « Ceux que je dissipe », avec une liste déroulante à cocher qui propose les affaiblissements vus sur le groupe.

### Corrigé

- La bénédiction supérieure d'un autre paladin est reconnue : la simple n'est plus proposée par-dessus.

## [1.50.2] - 2026-11-25

### Corrigé

- Buffs manquants : le panneau et les repères gris des cases sont de nouveau cochés, une seule fois, pour ceux qui les avaient décochés sans le vouloir (ils semblaient ne plus marcher en instance). Les cases cachées ne suivent plus les joueurs du groupe pour rien, et /lyorune buffs compte toujours la case visible.

## [1.50.1] - 2026-11-25

### Corrigé

- Plus d'« action bloquée » quand un joueur rejoint le groupe ou le raid pendant un combat : sa case apparaît tout de suite, au lieu d'attendre la fin du combat.

## [1.50.0] - 2026-11-24

### Ajouté

- Canal des soigneurs, en français et en anglais : sur la page « Les amis de Lyorune », deux cases (éteintes au départ) font rejoindre le canal du jeu LyoruneFR ou LyoruneEN, ouvert à tous quelle que soit la langue de votre jeu, pour échanger entre soigneurs sur vos façons de jouer, vos spécialisations, vos astuces et vos difficultés. Lyorune vous donne le numéro à taper et n'y écrit jamais à votre place ; chaque faction a son canal.

## [1.49.0] - 2026-11-24

### Ajouté

- Placements propres à chaque personnage : chaque personnage garde la place et la taille de ses éléments, qui ne suivent plus les profils. Un nouveau personnage part de vos derniers placements, et le bouton « Copier les placements de... » de la fenêtre Placement des éléments reprend ceux d'un autre personnage.

### Amélioré

- Icônes mieux placées par défaut : rien ne se couvre plus aux tailles d'origine des quatre formes. En Tuile et en Carré, trois bandes (soins sur la durée, affaiblissements, rôle et buff) laissent le nom et la vie lisibles. Les éléments que vous aviez déplacés ou agrandis restent exactement à leur place.

## [1.48.1] - 2026-11-24

### Amélioré

- Nouveautés toujours à portée : un bouton Nouveautés en haut de la fenêtre d'options, à gauche de la recherche, et Maj + clic sur le bouton de la mini-carte. Après une mise à jour, une ligne dans la discussion rappelle comment les relire.

### Corrigé

- Familiers : un familier mort n'est plus cerclé de rouge, le liseré de vie basse ne se montre jamais sur un familier.

## [1.48.0] - 2026-11-24

### Ajouté

- Buffs uniques en temps réel : votre Bouclier de terre, Gardien de peur ou buff unique se voit en couleur sur le porteur, avec ses charges, et passe en gris dès qu'il tombe, même en combat (épuisé ou dissipé). Un buff unique d'un autre soigneur est reconnu.

### Amélioré

- Vie basse : un liseré rouge fixe, sans clignotement, en combat seulement ; le cadre de dissipation reste visible par-dessus.

### Corrigé

- Familiers : le chiffre de vie ne recouvre plus leur nom.

## [1.47.0] - 2026-11-24

### Ajouté

- Bilan en sortant d'un donjon ou d'un raid : une ligne dans la discussion donne son nom, sa durée, vos soins, résurrections et buffs dedans, puis ceux du jour. Le carnet a une colonne Aujourd'hui, depuis votre connexion.
- Nouveautés : un lien Me montrer mène au réglage de chaque nouveauté, et une rune d'or Nouveau pour vous marque les versions pas encore lues.

### Amélioré

- Buffs sur les cases : un buff posé ne se montre plus, la case reste propre. Il revient en gris seulement quand il faut le reposer (absent, perdu, bientôt fini, joueur mort), hors combat comme en combat, en JcE et en JcJ. En combat, Lyorune garde ce qu'il a lu avant le combat et retient vos sorts réussis.

## [1.46.5] - 2026-11-24

### Amélioré

- Familiers repensés : en groupe, une colonne à part, chacun en face de son maître, en cases plus petites (taille réglable) ; en raid, une colonne après les groupes, rangée par groupe, avec le nom du maître. Couleur du maître en plus pâle, portée juste, réglage à trois choix (Non, En groupe, En groupe et en raid), familiers aussi dans le mode test.

## [1.46.4] - 2026-11-24

### Corrigé

- Buffs manquants, version de groupe : seuls les joueurs à portée du sort comptent pour la ligne « Groupe N » (un joueur trop loin garde sa propre ligne), leurs cases montrent l'icône de la version de groupe, et le réglage « Sort de groupe dès » est toujours visible, sous « Mes buffs ».

## [1.46.3] - 2026-11-24

### Corrigé

- Buff presque fini : proposé de nouveau 75 secondes avant sa fin, en donjon aussi.
- Sur la case : tous les buffs qui manquent, en JcE comme en JcJ, et un buff perdu en gris.
- Bandeau des buffs manquants : un clic lance de nouveau le buff, quel que soit le réglage « lancer à l'appui ».
- Les familiers ne sont plus proposés aux buffs.
- Épines, Bouclier de terre et Gardien de peur de nouveau proposés dès qu'ils tombent, en donjon aussi.
- Buff refusé par le jeu (buff plus fort, avantage de camp, niveau trop bas, trop loin, hors de vue) : le joueur est mis de côté et le bandeau passe au suivant. Rang adapté au niveau, buff d'un autre jamais remplacé, buffs uniques renouvelés sur leur porteur, arme du chaman lue correctement, rien proposé quand vous êtes mort.

## [1.46.2] - 2026-11-24

### Corrigé

- Cibler un joueur : Alt + clic gauche cible le joueur et Alt + clic droit ouvre son menu, deux lignes de la liste des clics, ajoutées à la mise à jour si ces clics sont libres (dans Lyorune et dans le clic pour lancer du jeu). La visite guidée et le guide disent comment cibler.

## [1.46.1] - 2026-11-24

### Ajouté

- Icône des DPS au choix : l'épée des DPS sur leur case, à côté des tanks et des soigneurs (chapitre Joueurs, éteinte au départ).

### Corrigé

- Groupe qui change (champ de bataille, raid de 40) : l'interface ne gèle plus et les cases ne perdent plus leur place. Chaque cadre est réglé d'un coup puis replacé une seule fois, et les changements en rafale sont regroupés.
- Le journal d'erreurs s'ouvre de nouveau en donjon et en combat, même quand le jeu cache certaines valeurs.
- La couronne du chef ne se pose plus sur l'icône de rôle d'un tank ou d'un soigneur, même déplacée dans l'éditeur de placement.

## [1.46.0] - 2026-11-23

### Ajouté

- Mes totems (chaman) : vos totems posés sous les cadres, un emplacement par élément, avec leur temps, même en combat (éteint au départ).
- Icône de classe sur la case, placée et réglée dans l'éditeur de placement (éteinte au départ).

## [1.45.0] - 2026-11-23

### Ajouté

- Les amis de Lyorune : un nouveau chapitre des options avec Lyorune en chiffres (mises à jour, téléchargements, Discord), votre carnet de soigneur (soins, résurrections et buffs réussis, par personnage, avec son interrupteur), un mot de l'auteur et un mur de remerciements.

### Corrigé

- Nouveautés de la 1.44.1 : la ligne sur /lyorune buffs s'affiche correctement.

## [1.44.1] - 2026-11-23

### Amélioré

- /lyorune buffs dit aussi ce que le jeu cache ici et pourquoi un joueur manque au panneau (mort, en combat, case cachée, lecture refusée).

### Corrigé

- Buffs manquants en champ de bataille : le panneau ne restait plus vide. Quand le jeu refuse de lire les buffs pendant un match ou un boss, Lyorune s'appuie sur ce qu'il a retenu (avant le match, vos sorts) et propose un buff dont il ne sait rien ; joueurs en combat et noms cachés gardés.

## [1.44.0] - 2026-11-23

### Ajouté

- Match JcJ : hors combat pendant un match, l'infobulle d'une case dit en une ligne que le jeu cache les buffs et bloque les messages entre addons.

### Amélioré

- Partager mes recharges est éteint au départ : à vous de l'allumer (chapitre Profils et partage). Il s'éteint une fois pour ceux qui l'avaient eu allumé d'office depuis la 1.42.1.
- Plus de profil « Arène » ni de mention de l'arène : WoW Forever n'a pas d'arène JcJ. Les profils automatiques gardent la taille du groupe et le champ de bataille.
- Aides de la synchronisation, de « Qui relève qui » et de la répartition : le jeu bloque les messages entre addons pendant un combat de boss ou un match JcJ.

## [1.43.1] - 2026-11-23

### Ajouté

- Affaiblissements affichés : nouveau choix « Utiles », ceux que le jeu montre sur ses propres cadres de raid, sans ceux de plus de 5 minutes (Déserteur, Épuisement), même en combat.
- Liste « À mettre en avant » : Maj-clic sur un sort pour l'ajouter avec son numéro ; un nom en gris n'est pas encore reconnu en combat (survolez-le).

### Amélioré

- Les affaiblissements de votre liste « À mettre en avant » sont toujours montrés en tête de la rangée (deux au plus), quel que soit le mode, même s'ils sont aussi dans « À ignorer ».

## [1.43.0] - 2026-11-23

### Ajouté

- Secondes restantes sur les affaiblissements, le contrôle subi et la grande icône des affaiblissements importants, écrites par le jeu, même en combat (chapitre Affaiblissements, allumé au départ).
- Paladin : Longanimité grisée au bout de vos soins, comme Âme affaiblie pour le prêtre ; toutes deux avec leurs secondes restantes.
- Icône du type à dissiper (goutte de magie, crâne de malédiction...) posée par le jeu sur la case, même en combat, nouvel élément du placement ; le liseré de chaque icône d'affaiblissement prend la couleur de son type.

## [1.42.1] - 2026-11-23

### Ajouté

- Recharges du groupe : sous vos recharges, une ligne par gros sort de vos alliés qui ont Lyorune (Renaissance, Innervation, Infusion de puissance, Imposition des mains, Bénédictions de protection et de sacrifice, Gardien de peur, Totem de vague de mana, Tranquillité...) : le nom de chacun à la couleur de sa classe, net quand le sort est prêt, avec ses secondes sinon. Pendant un combat de boss ou un match JcJ, le jeu bloque les messages : la ligne garde le dernier état connu et se met à jour à la fin (chapitre Mes soins, éteint au départ).
- Partager mes recharges : vos gros sorts sont annoncés au groupe quand vous les lancez et quand ils sont prêts, sans aucun message régulier (chapitre Profils et partage, allumé au départ).

## [1.42.0] - 2026-11-23

### Ajouté

- Mes recharges : une rangée d'icônes sous les cadres (sous les buffs manquants s'ils sont là) avec vos sorts de raccourcis dont la recharge dépasse la recharge globale et vos gros sorts (Pénitence, Innervation, Imposition des mains, Rapidité de la nature...). Le jeu y dessine le balayage et les secondes, même en combat ; grisée en recharge, nette quand le sort est prêt. Tous vos sorts ou seulement ceux en recharge, et une liste des sorts à ne pas montrer (chapitre Mes soins, éteint au départ).
- Trait de canalisation : quand vous canalisez un soin sur un joueur (Pénitence), un trait se vide en haut de sa case au rythme de la canalisation, même en combat (jamais pour un soin sans cible comme Tranquillité).

### Amélioré

- Infobulle « Mes clics » : hors combat, un sort en recharge s'écrit en rouge avec ses secondes.

## [1.41.1] - 2026-11-23

### Amélioré

- Placement des éléments : la place d'un élément masqué profite aux autres (sans icône de rôle, vos soins sur la durée vont jusqu'au bord et le nom commence tout à gauche ; sans buff manquant, les affaiblissements aussi ; en Barre et Bandeau, une rangée seule prend toute la hauteur de la barre de vie) et revient quand il est recoché. Taille de 50 à 300 %, bouton « Remplir la place » (la plus grande taille qui tient), et un message qui nomme le voisin qui bloque.

## [1.41.0] - 2026-11-23

### Ajouté

- Placement des éléments : une case à cocher devant chaque élément l'affiche ou le masque sur vos cases, avec le même réglage que dans les options. Un élément masqué reste sur la case d'exemple, en transparence, et retrouve sa place et sa taille quand il revient. Bouton « Tout afficher », et « Aussi sur la case » pour la barre de mana, le bouclier, les soins en route, la vie basse, la menace et la dissipation.
- Deux nouveaux interrupteurs, chapitre Joueurs : « Nom du joueur » et « Icône au centre de la case » (appel, résurrection, hors de vue, invocation, joueur très loin).

### Corrigé

- Placement des éléments : la case d'exemple remplit toute la zone à droite de la liste, avec un contour d'un pixel autour de l'élément choisi.

## [1.40.1] - 2026-11-22

### Corrigé

- Buffs manquants sous les cadres : le bandeau fait exactement la largeur d'une case, en Tuile et en Carré aussi, et suit vos changements de taille et d'échelle. Case trop étroite pour le texte (Carré) : l'icône seule, avec « +N » dans son coin ; le joueur et le sort restent dans l'infobulle.

## [1.40.0] - 2026-11-22

### Ajouté

- Chiffre du bouclier : ce qui reste à absorber (« +1,2k »), tous boucliers comptés, même en combat ; il s'efface quand le dernier bouclier est cassé ou fini (chapitre Vie et portée, éteint au départ).
- Boucliers suivis sur les cases : Égide divine pour le prêtre, Veille de la Lumière et Serment de lumière pour le paladin.

## [1.39.1] - 2026-11-22

### Ajouté

- Variante « Sur un tank » : le « + » d'une ligne donne au même clic un autre sort ou un autre rang sur un tank (par exemple le rang le plus haut sur lui, un rang économe sur les autres). Toujours juste dans le cadre « Tanks » et les cadres par rôle, même en combat ; ailleurs, posée hors combat selon le rôle de chacun et reposée à la fin du combat.

## [1.39.0] - 2026-11-22

### Ajouté

- Variantes d'un raccourci : le « + » au bout d'une ligne (chapitre Sorts et raccourcis) lui donne un autre sort sur un ennemi (case Cible, Focalisation, allié sous Contrôle mental), en champ de bataille et en arène, ou hors combat. Chaque variante est une sous-ligne, réglable et retirable ; elles suivent le raccourci, l'infobulle « Mes clics » et les codes de partage.
- Aucun soin sur un ennemi (partie Comportement, coché au départ) : un raccourci sans variante « Sur un ennemi » ne fait rien sur un ennemi, au lieu d'envoyer votre soin. Cibler, Menu du joueur et Arrêter l'incantation marchent partout.

## [1.38.1] - 2026-11-22

### Amélioré

- Choix du rang activable : « Choisir le rang des sorts » (chapitre Sorts et raccourcis, éteint au départ). Éteint, tous vos raccourcis lancent le rang le plus haut ; les rangs déjà choisis sont gardés et reviennent si vous le rallumez.
- Rang adapté au niveau du joueur soigné : un rang choisi trop fort pour un joueur de bas niveau est remplacé, sur sa case, par le meilleur de vos rangs qu'il peut recevoir, jamais plus fort que celui choisi (réglage fin, allumé au départ). Calculé hors combat.

## [1.38.0] - 2026-11-22

### Ajouté

- Rang choisi sur chaque raccourci : dans la fenêtre de choix, un petit chiffre signale un sort à plusieurs rangs ; clic, le rang le plus haut (il suit vos nouveaux rangs) ; clic droit, la liste de ses rangs avec le niveau d'apprentissage, le coût en mana et la bulle du jeu. La ligne dit le rang (« Soins supérieurs, rang 1 »).

### Amélioré

- Un rang glissé depuis le grimoire reste ce rang ; le rang le plus haut devient « le plus haut ». Les macros « Lyo: » des barres et les codes de partage gardent le rang ; un rang inconnu de ce personnage est écrit en orange et lance le rang le plus haut.

## [1.37.1] - 2026-11-22

### Amélioré

- Buffs manquants sous les cadres : un bandeau fin, le même pour toutes les formes de cases, de la largeur d'une case (jamais trop étroit) : l'icône, puis le joueur (« Vous », un nom, « Groupe 3 ») et, dessous, « +N autres » ou le nom court du sort. Sa hauteur suit la taille du texte ; le nom complet est dans l'infobulle.
- Buffs dessinés par le jeu sur les cases : deux interrupteurs, « En combat » et « En champ de bataille et en arène » (tous deux allumés, comme avant). Rien n'apparaît sur un joueur qu'aucun de vos buffs ne concerne.

## [1.37.0] - 2026-11-22

### Ajouté

- Qui buffe qui : vos groupes de raid à buffer (Mes buffs), avec un bouton « Comme mes soins ».
- Paladin : grille « Bénédiction par joueur », une bénédiction par type de joueur (tanks, soigneurs, chaque classe), ou aucune.
- Plusieurs paladins : une bénédiction déjà posée par un autre paladin n'est jamais reprise, la suivante est proposée ; entente entre les paladins qui ont Lyorune, annoncée avant le combat.
- Répartir les buffs : le chef ou un assistant envoie à chacun ses groupes et la bénédiction qu'il pose en premier (/lyorune repartir buffs). /lyorune buffs dit qui buffe qui.

### Corrigé

- Les textes ne parlent plus de clé mythique : il n'y en a pas sur WoW Forever.

## [1.36.0] - 2026-11-22

### Ajouté

- Buffs en combat : là où le jeu cache les buffs (combat, champ de bataille, arène), il dessine vos buffs en bas à gauche des cases, en couleur s'ils sont posés, gris à bord rouge s'ils manquent (tous les rangs, même posés par un autre joueur).
- En combat, la touche « Poser le prochain buff manquant » relance votre buff unique (Bouclier de terre, Gardien de peur...) sur son porteur, par son nom.

### Amélioré

- Mes buffs : la description explique les buffs cachés par le jeu en champ de bataille et en arène.

## [1.35.0] - 2026-11-22

### Ajouté

- /lyorune buffs : pour chacun de vos buffs, lisible ici ou caché par le jeu, et la durée connue. Un message au début du match et une ligne dans l'infobulle disent ce que Lyorune sait.

### Corrigé

- Buffs manquants en champ de bataille et en arène : le jeu y cache les buffs, même hors combat, et le panneau restait vide. Lyorune lit les buffs que le jeu laisse lisibles, note ceux de chacun juste avant le match, retient les buffs que vous lancez pendant leur durée et les oublie à la mort (au cimetière, ils sont proposés de nouveau).

## [1.34.1] - 2026-11-22

### Ajouté

- /lyorune sorts : les sorts proposés, ceux de votre classe qui manquent et pourquoi (pas appris, autre spécialisation, passif), et ceux qui sont écartés.

### Amélioré

- Sorts et raccourcis propose tous vos soins et buffs, même sans cible : Feu intérieur, boucliers et armes du chaman, auras et Fureur vertueuse du paladin, Nova sacrée, Prière de soins, Tranquillité, totems de soins. Jamais un sort offensif. Même liste dans Mes macros.
- Buffs manquants sous les cadres : une seule case, comme une touche, qui passe au buff suivant après chaque sort (plus de cases en dessous) ; « + N » dans son coin dit combien il en reste ; icône deux fois plus petite.

## [1.34.0] - 2026-11-22

### Ajouté

- Buffs manquants collés sous vos cadres, à la forme de vos cases (Barre, Tuile, Carré, Bandeau), avec leur taille, leur thème, leur texture et leurs angles : le premier est celui que lance votre touche, puis jusqu'à 3 suivants cliquables. Ils suivent vos cadres, passent au-dessus s'ils sont trop bas, disparaissent en combat et quand tout est posé. Réglage « Emplacement des buffs manquants » : avec les cadres, ou où vous voulez (l'ancienne fenêtre).
- Options ouvertes sur le chapitre Joueurs et rien à poser : une case d'exemple montre où apparaîtront vos buffs manquants.

### Amélioré

- Un buff que vous venez de lancer n'est plus proposé pendant quelques secondes, le temps que le jeu le pose : la touche ne le relance pas sur le même joueur.

### Corrigé

- Un joueur hors de portée de votre sort ou hors de vue passe en fin de liste (la portée habituelle est cachée aux addons sur WoW Forever), et un joueur déjà en combat, dont le jeu cache les buffs, n'est plus proposé à tort.

## [1.33.7] - 2026-11-22

### Amélioré

- Mes buffs : la version simple et la version de groupe se cochent séparément. Seulement la version de groupe : des lignes « Groupe N » dès qu'un joueur du groupe n'a pas le buff ; seulement la version simple : un joueur à la fois, jamais de Prière. Toutes les lignes sont alignées, la version de groupe porte la mention « (groupe) ».
- Un buff est proposé à nouveau 2 minutes avant sa fin (réglage « Proposer à nouveau sous », qui passe de 0 à 2 pour ceux qui ne l'avaient pas changé), jamais avant le dernier quart d'un buff court.

### Corrigé

- Sans son composant, la version de groupe n'est plus proposée : le panneau propose la version simple.
- Un buff à une personne (Épines, Bouclier de terre, Gardien de peur, Serment de lumière) n'est plus proposé à un joueur mort ou déconnecté : il va au suivant (tank, sinon vous), et revient quand le joueur est relevé.
- Seul avec « Mon cadre quand je suis seul » décoché, le panneau des buffs manquants vous propose de nouveau vos propres buffs (il ne voyait plus votre case).

## [1.33.6] - 2026-11-22

### Amélioré

- Mes buffs : la version de groupe de chaque buff (Prière de robustesse, Prière d'Esprit, Prière de protection contre l'Ombre, Don du fauve, Illumination des arcanes) a sa propre ligne, en retrait sous le buff, avec ses cases JcE et JcJ. Décochée, le panneau ne propose que la version simple, joueur par joueur, sans dépenser de composant. Tout reste coché au départ.

## [1.33.5] - 2026-11-22

### Corrigé

- Prêtre : Forme d'ombre n'est plus proposée dans vos buffs. C'est un sort de prêtre Ombre (dégâts), et on ne peut plus soigner sous cette forme : un addon de soin n'a pas à la proposer.

## [1.33.4] - 2026-11-22

### Ajouté

- Prêtre : Forme d'ombre rejoint vos buffs sur vous (prêtre Ombre).
- Paladin : votre aura (Dévotion, Concentration, Châtiment, Sainteté, résistances) rejoint vos buffs sur vous, la dernière que vous avez lancée. Druide : Augure de clarté aussi, s'il se lance sur ce client (un sort passif n'est jamais proposé).

### Amélioré

- Buffs à une personne (Bouclier de terre, Épines, Gardien de peur, Serment de lumière) : choisissez leur porteur dans « Mes buffs », chacun le sien, sur la ligne « Sur : » sous le buff : Tank (au départ), Moi, ou Un joueur (son nom, ou le bouton « Ma cible »). Le panneau dit à qui il va ; joueur choisi absent : le tank, sans tank : vous. /lyorune porteur reste comme raccourci pour tous à la fois.
- Mes buffs : la version de groupe de chaque buff est écrite sur sa ligne (Mot de pouvoir : Robustesse + Prière de robustesse, Esprit divin + Prière d'Esprit, Protection contre l'Ombre + Prière de protection contre l'Ombre) : un seul réglage pour les deux.

## [1.33.3] - 2026-11-22

### Amélioré

- Mes buffs : tous les buffs sont actifs au départ, en JcE comme en JcJ (Protection contre l'Ombre, Fureur vertueuse et Gardien de peur compris). Décochez ce qui ne vous sert pas ; vos choix déjà faits restent les vôtres.

## [1.33.2] - 2026-11-22

### Corrigé

- Mes buffs (options, chapitre Joueurs), panneau et cases : chaque buff montre l'icône de votre grimoire, celle que le jeu donne au sort que vous connaissez, pour le prêtre, le paladin, le chaman et le druide. Les sorts de race d'une autre race (Toucher de faiblesse, Garde de l'ombre) ne sont plus proposés à un prêtre qui ne les a pas.

## [1.33.1] - 2026-11-22

### Amélioré

- Le réglage « Sort de groupe dès (joueurs sans le buff) » (anciennement « Version de groupe dès ») est expliqué par un exemple sous son nom.

### Corrigé

- Options, chapitre Joueurs, « Mes buffs » : les cases JcE et JcJ sont alignées sur les interrupteurs du dessus, et chaque titre de colonne est centré sur ses cases, dans les trois thèmes.

## [1.33.0] - 2026-11-22

### Ajouté

- Buffs complets des soigneurs : prêtre (Robustesse, Esprit divin pour les joueurs à mana, Protection contre l'Ombre, Feu intérieur et sorts de race sur vous), paladin (une bénédiction de vous par joueur : Rois pour le tank et le chasseur, Sagesse pour les joueurs à mana, Puissance pour les autres ; Fureur vertueuse au choix), chaman (Bouclier d'eau ou de foudre, enchantement de votre arme), druide (Marque du fauve). Gardien de peur et Serment de lumière rejoignent les buffs à poser sur une seule personne.
- Mes buffs (chapitre Joueurs) : choisissez les buffs à surveiller, une liste pour les donjons, raids et le monde (JcE), une autre pour les champs de bataille et l'arène (JcJ). Au départ, Protection contre l'Ombre ne compte qu'en JcJ ; Fureur vertueuse et Gardien de peur sont éteints.

### Amélioré

- Le panneau des buffs manquants montre tous les buffs qui manquent à chaque joueur, une ligne par buff, et plus seulement le premier. Nouveaux réglages : proposer à nouveau un buff qui finit dans moins de N minutes (pratique avant un boss), et le nombre de joueurs à partir duquel la version de groupe est proposée.

## [1.32.1] - 2026-11-22

### Corrigé

- Affaiblissements : ceux qu'aucun joueur ne peut retirer (souvent de type Magie chez un boss) n'apparaissaient nulle part chez un soigneur qui dissipe ce type ; et un affaiblissement qu'un autre joueur du raid pouvait retirer colorait votre case et sonnait comme si vous pouviez le dissiper. La rangée « à dissiper », le cadre coloré et le son ne montrent plus que ce que vous pouvez dissiper vous-même ; tous les autres affaiblissements vont dans la rangée suivante, sans trou ni doublon. Pour les quatre classes de soigneurs.
- Le voile rouge de vie basse ne clignote plus sans fin : il bat quelques secondes quand la vie change, puis reste fixe. Il ne couvre plus la case d'un joueur que le jeu ne connaît pas encore (vie maximale à 0, en chargement de champ de bataille).

## [1.32.0] - 2026-11-21

### Ajouté

- Répartition entre soigneurs (chapitre Joueurs, partie Mes joueurs) : vos groupes de raid et vos joueurs choisis (un tank, /lyorune pourmoi) portent un trait doré au bord gauche de leur case ; au choix, les autres s'estompent un peu. Marche même si vous êtes seul à avoir Lyorune.
- Le chef ou un assistant envoie qui soigne quoi à tous les soigneurs qui ont Lyorune (« Répartir les soigneurs... », /lyorune repartir), avant le combat : leurs repères suivent tout de suite, et le soigneur prévu s'affiche au survol d'une case. Pendant un combat de boss, le jeu bloque ces messages : l'envoi est refusé avec un message clair.

### Amélioré

- Guide du joueur et visite guidée : la répartition entre soigneurs.

### Corrigé

- Un message entre joueurs freiné par le jeu passait pour envoyé : Lyorune lit maintenant la réponse du jeu.

## [1.31.0] - 2026-11-21

### Ajouté

- Joueurs en bonne santé estompés (chapitre Vie et portée, éteint au départ) : au-dessus d'un seuil réglable (90 % au départ), leur vie, leur mana et leur nom pâlissent, ceux qui ont besoin de soins ressortent. Icônes, dissipation et menace restent nettes, la case survolée aussi.
- Compter mes clics (chapitre Sorts et raccourcis, éteint au départ) : à côté de chaque ligne, combien de fois vous l'avez utilisée, par personnage et par spécialisation ; une ligne jamais utilisée est grisée, un bouton remet les comptes à zéro.

## [1.30.0] - 2026-11-21

### Ajouté

- Animation du logo au choix (chapitre Fenêtre et aide) : Aurore, Sceau ou Souffle, aux couleurs des classes de soin, ou Aucune. Le cercle de runes qui tournait disparaît.

### Amélioré

- Règle des 5 secondes : éteinte au départ, à allumer dans la partie Mana ; son trait se pose juste au-dessus de la barre de mana, sans la cacher.

### Corrigé

- Règle des 5 secondes : la pêche et les sorts dont le jeu ne donne pas le coût ne lancent plus le trait.

## [1.29.0] - 2026-11-21

### Ajouté

- Jusqu'à 3 affaiblissements à dissiper par case, le plus important d'abord (chapitre Affaiblissements, 2 au départ).
- Vos sorts externes sur la case (Infusion de puissance, Innervation), et Âme affaiblie en gris à la dernière place de vos soins (chapitre Mes soins).
- Soigneur qui boit : l'icône de sa boisson à côté de sa mana basse, avec le temps qui reste (partie Mana).
- Liseré bleu doux au bord de l'écran quand votre mana baisse (sous 20 % au départ, réglable ou coupé, partie Mana).
- Règle des 5 secondes : après un sort payé en mana, un trait fin sur votre case se vide jusqu'au retour de la régénération.

### Amélioré

- Guide du joueur et visite guidée : ces nouveautés.

## [1.28.0] - 2026-11-21

### Ajouté

- Gros défensifs des joueurs sur leur case (chapitre Joueurs, partie Sur la case) : Mur protecteur, Bouclier divin, Bénédiction de protection, Écorce, Évasion, Bloc de glace..., posés par n'importe qui, avec un liseré bleu, visibles en combat, deux au plus.
- Joueurs étourdis, apeurés ou métamorphosés : l'icône du contrôle au centre de leur case, avec un liseré rouge, reconnue par le jeu même en combat (chapitre Affaiblissements, partie Importants).
- Raccourcis du jeu (Échap, Options, Raccourcis, AddOns, Lyorune) : ouvrir les options, afficher ou masquer les cadres, poser le prochain buff manquant, mode test. Aucune touche au départ. Aussi /lyorune cadres pour afficher ou masquer les cadres.

### Amélioré

- Les deux nouvelles icônes se placent et se dimensionnent dans « Placer les éléments de la case... », et se voient sur la case témoin et dans le mode test.
- Guide du joueur et visite guidée : les nouvelles icônes, les raccourcis du jeu, et le rang des sorts sur un joueur de bas niveau (le jeu choisit déjà le bon).

## [1.27.1] - 2026-11-21

### Corrigé

- Changer un réglage en combat ne provoque plus d'action refusée par le jeu : le sens des clics (dès l'appui ou au relâchement) attend la fin du combat.
- Les touches au survol lancent leur sort même quand « Lancer le sort dès l'appui » et le réglage « lancer à l'appui » du jeu ne vont pas dans le même sens.

## [1.27.0] - 2026-11-21

### Ajouté

- Taille de chaque icône dans « Placer les éléments de la case... » (chapitre Disposition) : « - » et « + » sous les flèches, ou la molette sur l'icône, de 50 à 200 % de sa taille d'origine, gardée pour chaque forme de case avec sa place et transmise par le partage de configuration. Une taille changée en combat s'applique dès la fin du combat.

### Amélioré

- Icônes à la mesure de chaque forme de case : en Tuile et en Carré, vos soins sur la durée en haut à gauche et les affaiblissements en bas à droite, à une taille tirée de la case (en Carré, une rangée trop longue passe à la ligne) ; en Barre, collés aux bords haut et bas de la barre de vie, côté droit, sans couvrir le nom ; en Bandeau, en bloc au bout de la case, le chiffre de vie rangé à leur gauche. Une rangée trop large rapetisse au lieu de sortir de la case. Les décalages de ces icônes (et du chiffre de vie en Bandeau) repartent une fois de zéro en Barre, Bandeau et Carré.
- Visite guidée et guide du joueur : la place des icônes selon la forme de case, et où régler leur taille.

### Corrigé

- Décompte en secondes des soins : les chiffres sont écrits à la taille de l'icône et ne débordent plus sur la voisine (ils se chevauchaient en Bandeau).

## [1.26.0] - 2026-11-20

### Ajouté

- Nouvelle fenêtre d'options, entièrement repensée et modernisée : onze chapitres rangés par tâche dans une barre latérale (Accueil, Disposition, Apparence, Vie et portée, Mes soins, Affaiblissements, Joueurs, Sorts et raccourcis, Alertes, Profils et partage, Fenêtre et aide), une page qui défile et se range par parties, et les réglages plus rares pliés sous « Réglages fins » pour garder l'essentiel sous les yeux.
- Case témoin à droite de la fenêtre : une fausse case agrandie montre chaque réglage en direct, sans fermer la fenêtre, avec un faux groupe de cinq dessous et les boutons du mode test (5, 10, 25, 40).
- Rune d'or à côté de chaque réglage que vous avez changé : son survol dit en mots la valeur d'installation, un clic la reprend. Dans la barre latérale, une pastille compte vos propres choix dans chaque chapitre.
- « Rétablir cette page » au bas de chaque chapitre, en deux clics : seule la page ouverte revient aux valeurs d'installation, vos listes, vos clics et vos profils restent tels quels.
- Au bas de la fenêtre, « Annuler mes changements » remet tout comme à l'ouverture de la fenêtre, en deux clics : réglages, clics, listes, textes d'annonce, joueurs épinglés et macros (une macro renommée ou supprimée retrouve son clic). « Enregistrer mes réglages » les garde sous un nom de profil.
- Accueil : votre profil actif, la liste de vos réglages changés, le tutoriel, l'assistant de départ et les nouveautés. La fenêtre s'ouvre sur l'Accueil à chaque connexion, puis sur le dernier chapitre utilisé.
- Effets magiques dans la fenêtre : une lumière de soin or et vert traverse l'en-tête, un cercle runique brille derrière le logo, la rune du chapitre ouvert s'allume et la case témoin s'illumine à chaque réglage changé. Jamais sur vos vraies cases de soin ; « Animations réduites » les coupe.
- Vos macros de Lyorune vont dans vos barres de sorts : glissez une macro de « Mes macros » sur une barre du jeu, hors combat. Lyorune en crée une copie « Lyo:Nom » dans /macro (onglet de votre personnage) qui soigne le joueur survolé, sinon votre cible ; elle suit chaque changement de texte ou de nom et part avec la macro. L'option « Créer une macro par sort de mes clics » vise de la même façon.

### Amélioré

- Recherche dans les noms des réglages et dans leurs explications, avec ou sans accents (« echelle » trouve « Échelle ») ; un clic sur un résultat ouvre le bon chapitre et fait clignoter le réglage. « Mode test » fait clignoter les boutons du mode test sous la case témoin, sans changer de chapitre.
- Réglages plus simples à manier : interrupteurs, choix côte à côte, nombres réglables au clavier ou à la molette (après un clic sur la valeur, ou avec Maj) ; la molette fait défiler la page sans changer un réglage au passage. Un réglage est grisé quand celui dont il dépend est coupé, et reste réglable.
- Fenêtres plus reposantes pour les yeux : gris très foncé au lieu du noir, texte blanc cassé, barre latérale d'un ton à part ; le contraste élevé reste très lisible sans noir ni blanc purs, et grise Thème et Texture des barres qu'il remplace (vos cases de soin ne changent pas).
- Les fenêtres s'adaptent à votre écran : une fenêtre trop grande est réduite pour tenir entière, une seule fenêtre s'ouvre à la fois à côté des options et ne les recouvre jamais (les options glissent sur le côté, ou s'effacent puis reviennent sur le même chapitre, au même endroit de la page).
- Le chapitre des clics s'appelle « Sorts et raccourcis » ; toutes ses lignes sont visibles, et ses boutons de bijou sont plus lisibles (icône d'emplacement du jeu, puis bordure d'or et icône de votre bijou) et n'apparaissent que si « Bijoux avec les sorts » est allumé.
- Guide du joueur et visite guidée refaits pour la nouvelle fenêtre, en français et en anglais : quatre cartes courtes la présentent zone par zone. Les cartes se posent à côté de vos cadres, jamais dessus ; lancée des options, la visite vous rend la fenêtre sur l'Accueil ; Échap l'arrête comme la croix ; vos cadres cachés sont remplacés le temps des cartes par le faux groupe du mode test ; ouvrir une autre fenêtre l'arrête proprement.
- Mes macros plus sûre et plus lisible : la macro ouverte est marquée dans chaque thème, la zone d'écriture défile, chaque zone garde sa place (texte entier en infobulle), « Enregistrer » affiche « Enregistrée », et l'assistant, l'import et le choix d'un sort s'ouvrent entiers par-dessus ; Échap ne ferme que la fenêtre du dessus.
- Mes macros : un sort écrit avec d'autres accents que dans votre grimoire est signalé avec sa bonne écriture, et « Corriger l'écriture » la reprend.
- Gestes sans retour à confirmer d'un second clic : supprimer une macro, « Tout remettre » du placement, « Vider le journal », « Reprendre les clics proposés pour ma classe ».
- Les fausses cases du mode test montrent les coins choisis ; mesure des performances avec les nombres à virgule en français et des textes qui ne se chevauchent plus.

### Corrigé

- Barre de mana bleue sous un guerrier, un voleur, un chasseur ou un druide en ours ou en félin : chaque joueur montre maintenant sa propre ressource aux couleurs du jeu (rage, énergie, focalisation), la barre change avec la forme du druide et elle est relue à la sortie du combat ; la teinte que vous choisissez s'applique à la mana. Mode test et case témoin compris.
- Annonce de mana remontée quand le jeu cache votre mana : avec un seuil bas, elle tardait ou ne partait jamais. Lyorune estime maintenant votre mana avec la régénération que le jeu donne hors combat, boisson comprise, et annonce dès que l'estimation atteint votre seuil, jamais trop tôt.
- Macros de plus de 255 caractères acceptées alors que le jeu ne les lance pas : la limite est maintenant de 255, un compteur l'affiche, une macro trop longue est signalée en rouge, et les bijoux ne sont plus ajoutés à un clic qui dépasserait.
- Placement des éléments : un élément poussé loin (nom, vie, icônes, marqueurs) pouvait sortir de la case, à l'écran comme dans l'exemple. Chaque décalage s'arrête maintenant au bord, selon la forme et la taille de vos cases : « Au bord de la case » s'affiche, le nom et le texte de vie rétrécissent près du bord, la couronne du chef reste dans la case, et un décalage ramené au bord retrouve sa place si vous agrandissez les cases.
- « /lyorune mesure » : erreur Lua (« iconSize ») et aucune mesure quand le mode test n'avait pas encore été ouvert dans la partie.
- Visite guidée : le verrou des cadres choisi avant la visite pouvait être perdu après un /reload ; les couleurs du bouclier et des soins en route citées par la visite sont maintenant celles de votre thème.
- Rapport de bug : un nom de joueur court abîmait le texte du rapport (il n'est plus remplacé que comme mot entier), et rappeler la fenêtre effaçait vos réponses. Journal des erreurs : titre traduit en anglais. Inscription runique coupée puis rallumée : elle reparaît sans /reload.
- Texture des barres : le clic s'arrêtait sur une texture en double quand d'autres textures étaient installées, il les parcourt maintenant toutes. Mes macros : un nom refusé (vide, trop long ou déjà pris) restait affiché dans le champ.

## [1.25.1] - 2026-11-20

### Amélioré

- Mode test : un bouton Fermer au bout du bandeau, plus besoin de commande.
- Mode test : le bandeau se déplace à la souris et emmène les vrais cadres avec lui (sauf si les cadres sont verrouillés).

### Corrigé

- Cases entièrement colorées (bleu, violet ou vert) quand un joueur avait un affaiblissement à dissiper : la vie reste visible sous un voile léger.
- Mode test : couleurs de classe teintées de rouge.

## [1.25.0] - 2026-11-19

### Ajouté

- Mana basse des soigneurs : une icône de boisson sur la case d'un soigneur à court de mana, même en combat (onglet Indicateurs).
- Bouclier au choix en bande ou à la suite de la vie, avec un trait lumineux quand il dépasse la vie manquante (onglet Apparence).

### Amélioré

- Nombre d'icônes au choix : de 1 à 6 soins, de 2 à 5 affaiblissements.
- Tous les rangs de vos soins sont reconnus en combat, même un rang inférieur lancé par macro.

### Corrigé

- Icônes de soins et d'affaiblissements de nouveau affichées, en combat comme hors combat, quelle que soit la taille du groupe.
- Le nom et la vie restent lisibles devant les icônes d'auras ; la grande icône d'affaiblissement suit de nouveau son placement.

## [1.24.0] - 2026-11-18

### Ajouté

- Annonce de mana remontée même quand le jeu cache votre mana (WoW Forever) : pendant que vous buvez, Lyorune note le moment où chacun de vos sorts redevient utilisable, en tire la vitesse de remontée et annonce quand votre mana atteint le seuil choisi.

### Amélioré

- Textes de l'interface relus en français et en anglais : vouvoiement partout, phrases plus claires, mêmes mots d'un écran à l'autre.

## [1.23.13] - 2026-11-18

### Ajouté

- Annonce et son de mana faible même quand le jeu cache votre mana (WoW Forever) : Lyorune prend dans votre grimoire le sort qui coûte à peu près votre seuil, et l'annonce part quand ce sort manque de mana, en combat aussi. Seuil approché ; l'onglet Alertes indique le sort choisi.

### Amélioré

- Un sort refusé en combat faute de mana déclenche aussi l'annonce de mana faible.
- Option « Masquer les cadres de groupe du jeu » retirée : Lyorune ne touche jamais aux cadres du jeu.

## [1.23.12] - 2026-11-18

### Amélioré

- Hauteur de la barre de mana réglable de 2 à 60 pixels (10 au plus auparavant) ; la barre de vie garde toujours au moins 10 pixels de la case.

## [1.23.11] - 2026-11-18

### Amélioré

- Profil prêt à l'emploi « Compact » : vos soins sur la durée restent en icônes (les barres fines ne s'affichent que si vous les choisissez).

## [1.23.10] - 2026-11-18

### Amélioré

- Journal d'erreurs plus précis : la pile d'appels est prise au moment de l'erreur, et chaque entrée dit où vous étiez (extérieur, donjon, raid...) et si le jeu cachait les auras.
- Le rapport de /lyorune bug indique aussi le lieu (extérieur, donjon, raid...).

## [1.23.9] - 2026-11-18

### Amélioré

- Journal d'erreurs plus complet : chaque événement des cases et chaque mise à jour régulière est surveillé par Lyorune lui-même, sans dépendre d'aucun autre addon.

### Corrigé

- En donjon, vos soins sur la durée, les affaiblissements et la dissipation s'affichent de nouveau sur les cases : le jeu y rend secret le détail des changements d'auras, ce qui provoquait des centaines d'erreurs.
- Annonces de mana et de résurrection dans un groupe trouvé par l'outil de recherche : envoyées sur le canal d'instance (elles étaient refusées).

## [1.23.8] - 2026-11-17

### Corrigé

- Mesure des performances : le marqueur de raid et la coche « Prêt ? » de votre personnage ne restent plus sur les cases du mode test ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).
- Assistant de départ : « Passer » ou la croix rendent la forme des cases d'avant ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).
- Visite guidée : les cadres verrouillés le redeviennent après l'étape « Placer les cadres » ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.7] - 2026-11-17

### Corrigé

- Coins de la case : la liste suit l'onglet Listes sans /reload, et le sort d'un coin reste affiché même retiré de la liste ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).
- « Reprendre les clics proposés » en 2e spécialisation remplace ses clics, sans effacer ceux de la 1re ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.6] - 2026-11-17

### Corrigé

- « Qui relève qui » : la liste ne se remplit plus pour toute la session quand des joueurs relevés quittent le groupe ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.5] - 2026-11-17

### Corrigé

- Barre ou anneau d'incantation : un sort refusé pendant l'incantation (clics répétés) ne les cache plus ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).
- La couronne du chef s'affiche dans le mode test et dans la fenêtre « Placer les éléments de la case ».
- Mes macros : effacer le mot avant « : » dans une condition ([:shift]) ne fait plus d'erreur.
- Importer de /macro : la fenêtre ne dit plus « aucune macro » quand des macros ont été créées depuis.

## [1.23.4] - 2026-11-17

### Corrigé

- « Son quand ma mana est faible » fonctionne aussi quand les annonces de mana sont décochées ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.3] - 2026-11-17

### Corrigé

- Un appel « Prêt ? » relancé moins de 5 secondes après le précédent garde ses réponses sur les cases.
- L'œil « hors de vue » ne reste plus sur une case quand le jeu la donne à un autre joueur.

## [1.23.2] - 2026-11-17

### Corrigé

- Fin du combat : si une modification remise à plus tard échoue, les autres (clics, disposition, profil) s'appliquent quand même ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).
- « Vider le journal » : /lyorune bug ne signale plus une erreur déjà effacée ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.1] - 2026-11-17

### Corrigé

- Mode test à 25 ou 40 joueurs : avec « Réduire les cases en grand raid », les cases rétrécissent comme dans un vrai raid ([#46](https://github.com/BellaHealFr/Lyorune/issues/46)).

## [1.23.0] - 2026-11-17

### Ajouté

- Copier une partie d'un profil (onglet Profils, bouton « Copier... ») : Cadres, Apparence, Indicateurs ou Soins, au choix, d'un profil vers un autre ; le reste du profil d'arrivée ne bouge pas ([#44](https://github.com/BellaHealFr/Lyorune/issues/44)).
- Profils automatiques en champ de bataille et en arène, pour chaque spécialisation ; sans choix, le profil prévu pour la taille du groupe s'applique ([#44](https://github.com/BellaHealFr/Lyorune/issues/44)).

## [1.22.0] - 2026-11-17

### Ajouté

- Buffs à poser sur une seule personne : tant que votre Bouclier de terre (chaman) ou vos Épines (druide) ne sont sur personne, le panneau des buffs manquants propose une ligne pour le tank, ou pour le joueur choisi avec /lyorune porteur ([#43](https://github.com/BellaHealFr/Lyorune/issues/43)).
- Recharge globale et incantation (onglet Soins) : une fine barre sous les cadres, ou un anneau autour du curseur, montre le temps de recharge global et votre incantation en cours, même en combat ([#43](https://github.com/BellaHealFr/Lyorune/issues/43)).

## [1.21.0] - 2026-11-17

### Ajouté

- Bijou avec le sort : sur chaque ligne de l'onglet Clics, deux petites icônes utilisent votre bijou du haut ou du bas juste avant le sort, sur un joueur vivant ([#42](https://github.com/BellaHealFr/Lyorune/issues/42)).
- Arrêter l'incantation : un clic ou une touche peut interrompre le sort en cours ([#42](https://github.com/BellaHealFr/Lyorune/issues/42)).
- Clic pris aussi par le jeu : si le « clic pour lancer » du jeu utilise la même combinaison qu'un clic de Lyorune, un message le dit et la ligne passe en orange ; Lyorune ne touche jamais aux raccourcis du jeu ([#42](https://github.com/BellaHealFr/Lyorune/issues/42)).

## [1.20.0] - 2026-11-17

### Ajouté

- Joueurs épinglés : un petit cadre « Épinglés » pour garder à part un 2e tank ou un joueur à surveiller ; on épingle depuis la case survolée (/lyorune epingler), sa cible ou la liste de l'onglet Listes ([#41](https://github.com/BellaHealFr/Lyorune/issues/41)).
- Signal du jeu sur une case : survolez-la et appuyez sur la touche de signal, le joueur est marqué pour tout le groupe ([#41](https://github.com/BellaHealFr/Lyorune/issues/41)).
- Couronne du chef de groupe et drapeau des assistants du raid sur les cases, à placer dans l'éditeur de placement ([#41](https://github.com/BellaHealFr/Lyorune/issues/41)).

### Amélioré

- L'avis de nouvelle version donne l'adresse de la page de cette version, où chaque nouveauté est décrite.

## [1.19.0] - 2026-11-17

### Ajouté

- Distance en trois paliers, même en donjon et en raid : à portée de soin, proche (case estompée), très loin (case encore plus estompée, empreintes au centre) ([#31](https://github.com/BellaHealFr/Lyorune/issues/31)).
- Soin refusé car le joueur est hors de vue : un œil apparaît 3 secondes au centre de sa case ([#31](https://github.com/BellaHealFr/Lyorune/issues/31)).

### Amélioré

- /lyorune position vérifie aussi le palier « très loin », en donjon et en combat.

## [1.18.0] - 2026-11-17

### Ajouté

- Mode performance pour les grands raids ou un ordinateur modeste : portée vérifiée une fois par seconde, icônes des soins et des affaiblissements regroupées, rien ne disparaît ([#30](https://github.com/BellaHealFr/Lyorune/issues/30)).
- Mesure des performances (onglet Aide ou /lyorune mesure) : Lyorune tourne sur un faux groupe de 5, 25 et 40 joueurs et se compare aux autres addons de soin chargés ([#30](https://github.com/BellaHealFr/Lyorune/issues/30)).

## [1.17.0] - 2026-11-17

### Ajouté

- Qui relève qui : quand un soigneur commence une résurrection, son nom remplace « Mort » sur la case, en vert, chez tous ceux qui ont Lyorune ; deux soigneurs ne relèvent plus le même joueur ([#29](https://github.com/BellaHealFr/Lyorune/issues/29)).
- Joueurs du groupe qui ont Lyorune, avec leur version : dans l'onglet Profils (au survol) et avec /lyorune groupe ([#29](https://github.com/BellaHealFr/Lyorune/issues/29)).
- Annuler l'import : la configuration d'avant le dernier import revient en un clic (onglet Profils) ou avec /lyorune annuler ([#29](https://github.com/BellaHealFr/Lyorune/issues/29)).

### Amélioré

- Un interrupteur général « Synchronisation entre joueurs » coupe tous les messages invisibles ; un joueur qui en envoie trop est ignoré un moment ([#29](https://github.com/BellaHealFr/Lyorune/issues/29)).

## [1.16.0] - 2026-11-17

### Ajouté

- Panneau des buffs manquants (onglet Soins) : hors combat, une petite fenêtre liste les joueurs sans votre buff de groupe ; un clic le leur lance, sans les cibler, et un groupe entier sans buff n'a qu'une ligne pour la version de groupe ([#27](https://github.com/BellaHealFr/Lyorune/issues/27)).
- Assistant de départ : au premier lancement, trois questions (rôle, taille de groupe, forme des cases sur vignettes) règlent Lyorune avant la visite guidée ; à revoir avec /lyorune assistant ou depuis l'onglet Aide ([#28](https://github.com/BellaHealFr/Lyorune/issues/28)).

## [1.15.0] - 2026-11-17

### Ajouté

- Rangement en grille (onglet Cadres) : tout le raid d'un seul bloc, sans trou entre les groupes, avec le nombre de cases par colonne au choix ([#26](https://github.com/BellaHealFr/Lyorune/issues/26)).
- Ordre dans chaque bloc : l'ordre du groupe, par nom, ou par classe puis par nom ; le jeu le tient à jour tout seul, même en combat ([#26](https://github.com/BellaHealFr/Lyorune/issues/26)).
- Chaque groupe garde sa place : en rangement par groupe, un groupe reste dans sa colonne même si le précédent est vide ([#26](https://github.com/BellaHealFr/Lyorune/issues/26)).

### Amélioré

- Le mode test montre la grille et l'ordre choisis ([#26](https://github.com/BellaHealFr/Lyorune/issues/26)).

## [1.14.0] - 2026-11-17

### Ajouté

- Mes profils (onglet Profils) : vos réglages d'apparence enregistrés sous un nom, chargés en un clic ; le profil en cours garde tout seul ce que vous y réglez. Clics, macros, listes et annonces n'en font pas partie ([#24](https://github.com/BellaHealFr/Lyorune/issues/24)).
- Profils automatiques : un profil pour 5, 10, 25 et 40 joueurs et pour chaque spécialisation, appliqué tout seul sans /reload, à la fin du combat si besoin ([#24](https://github.com/BellaHealFr/Lyorune/issues/24)).
- Cases de la cible, de la cible de la cible et de la focalisation, chacune avec son interrupteur (onglet Cadres), dans un petit cadre « Cible » déplaçable, avec vos clics ; un ennemi est en rouge ([#25](https://github.com/BellaHealFr/Lyorune/issues/25)).

## [1.13.0] - 2026-11-17

### Ajouté

- Onglet Clics : une seule liste pour la souris et le clavier, un raccourci par ligne, sans limite, avec toutes les combinaisons d'Alt, Ctrl et Maj ([#20](https://github.com/BellaHealFr/Lyorune/issues/20)).
- Bouton « Ajouter un clic ou une touche » : faites la combinaison voulue, puis choisissez le sort. Changer le raccourci d'une ligne échange les deux sorts s'il était déjà pris ([#20](https://github.com/BellaHealFr/Lyorune/issues/20)).
- Nouveau sort sans clic : un message, et le sort en haut de l'onglet Clics avec « Attribuer » (option « Signaler un nouveau sort sans clic ») ([#22](https://github.com/BellaHealFr/Lyorune/issues/22)).

## [1.12.0] - 2026-11-17

### Ajouté

- Échelle générale de tous les cadres, de 50 à 200 %, suivie par le mode test ([#18](https://github.com/BellaHealFr/Lyorune/issues/18)).
- Éditeur de placement (onglet Cadres) : sur une case d'exemple agrandie, glissez ou poussez au pixel près le nom, le texte de vie, les icônes de rôle, de marqueur et centrale, vos soins, les affaiblissements, le buff manquant et les auras privées ; chaque forme de case garde ses placements, partagés avec le code de configuration ([#18](https://github.com/BellaHealFr/Lyorune/issues/18)).

## [1.11.0] - 2026-11-17

### Ajouté

- Onglet Soins : vos soins sur la durée avec cercle, décompte en secondes, icône qui s'efface à la fin et charges, à combiner comme vous voulez ([#16](https://github.com/BellaHealFr/Lyorune/issues/16)).
- Coins de la case : un de vos sorts par coin, en petit carré de couleur qui se vide avec le temps, réglé pour chaque classe et reconnu même en combat ([#17](https://github.com/BellaHealFr/Lyorune/issues/17)).
- Barre fine de menace en haut de la vie : jaune, orange puis rouge ([#17](https://github.com/BellaHealFr/Lyorune/issues/17)).
- Pourcentage de mana écrit dans la barre de mana, lisible en combat ([#40](https://github.com/BellaHealFr/Lyorune/issues/40)).

### Corrigé

- Le texte de vie ne passe plus par-dessus la barre de mana en forme Tuile et Carré ([#40](https://github.com/BellaHealFr/Lyorune/issues/40)).

## [1.10.0] - 2026-11-17

### Ajouté

- Couleur de la barre de mana au choix (onglet Indicateurs) : bleu par défaut, bleu ciel, violet, turquoise ou blanc.
- Trois thèmes pour les fenêtres de Lyorune : Moderne (par défaut), Classique et MMORPG, changés en direct ; le contraste élevé s'y applique aussi ([#39](https://github.com/BellaHealFr/Lyorune/issues/39)).
- Inscription runique animée : les runes s'écrivent à l'ouverture, une lueur avec halo les parcourt, une vague de lumière au survol avant la traduction, couleurs selon le thème ([#33](https://github.com/BellaHealFr/Lyorune/issues/33)).
- Réglage « Animations réduites » : fondus courts seulement, runes et logo immobiles ([#39](https://github.com/BellaHealFr/Lyorune/issues/39)).
- Effets magiques (interrupteur dans Apparence) : cercle runique derrière le logo, particules de lumière dans l'en-tête, étincelle quand un réglage change, couleur du thème ([#39](https://github.com/BellaHealFr/Lyorune/issues/39)).

### Amélioré

- Fenêtres plus douces : ouverture en fondu, barre d'onglet qui glisse, survol lumineux, rune de confirmation, séparateurs runiques, logo dans l'en-tête ([#39](https://github.com/BellaHealFr/Lyorune/issues/39)).
- Visite guidée : les étapes glissent, une rune par étape, l'élément présenté est entouré de runes ([#39](https://github.com/BellaHealFr/Lyorune/issues/39)).
- Couleurs de l'interface accordées au bleu givre et à l'or du logo ([#19](https://github.com/BellaHealFr/Lyorune/issues/19)).

### Corrigé

- La barre de mana restait blanche au lieu de bleue.
- Le bord droit de certaines cases à cocher disparaissait selon l'échelle de l'interface : chaque trait de bordure garde au moins un pixel.
- Les fenêtres des macros, du rapport de bug, du journal et des nouveautés s'ouvrent à côté des options au lieu de les recouvrir.

## [1.9.0] - 2026-11-17

### Ajouté

- Forme des cases au choix : Barre, Tuile, Carré ou Bandeau, avec des vignettes dessinées en direct, un bouton « Revenir » et un bouton « Voir en vrai » ([#14](https://github.com/BellaHealFr/Lyorune/issues/14)).
- Angles des cases droits ou arrondis, pour toutes les formes et tous les thèmes ([#15](https://github.com/BellaHealFr/Lyorune/issues/15)).
- Fond et bordure par groupe, aux couleurs du thème ([#14](https://github.com/BellaHealFr/Lyorune/issues/14)).

### Amélioré

- Couleurs de classe plus vives par défaut, ou naturelles au choix ([#32](https://github.com/BellaHealFr/Lyorune/issues/32)).

## [1.8.1] - 2026-11-17

### Amélioré

- Contrôles de sécurité avant chaque publication : codes et messages abîmés, fonctions interdites, contenu de l'archive ([#38](https://github.com/BellaHealFr/Lyorune/issues/38)).

### Corrigé

- Configurations reçues : seulement d'un membre du groupe, de la guilde ou d'un ami, une par minute au plus, avec le royaume de l'expéditeur ; une fenêtre ouverte n'est plus remplacée et le bouton Importer attend deux secondes. Les phrases des annonces et les textures inconnues ne sont plus partagées ([#34](https://github.com/BellaHealFr/Lyorune/issues/34)).
- Avis de nouvelle version : il faut deux joueurs différents et un numéro vraisemblable ; le message cite la page officielle ([#35](https://github.com/BellaHealFr/Lyorune/issues/35)).
- Rapport de bug et journal d'erreurs : noms de personnages et de royaumes remplacés ([#36](https://github.com/BellaHealFr/Lyorune/issues/36)).
- Macros des barres de sorts : Lyorune ne touche plus qu'aux macros qu'il a créées, jamais à une macro du joueur nommée « Lyo: » ([#37](https://github.com/BellaHealFr/Lyorune/issues/37)).

## [1.8.0] - 2026-11-17

### Ajouté

- Auras privées des boss : le jeu les dessine lui-même sur la case, taille et place réglables ([#9](https://github.com/BellaHealFr/Lyorune/issues/9)).
- Absorption de soins : bande rouge sombre au bout de la vie, calculée par le jeu, juste en combat ([#10](https://github.com/BellaHealFr/Lyorune/issues/10)).
- Icônes d'invocation en cours et de joueur dans une autre phase ([#11](https://github.com/BellaHealFr/Lyorune/issues/11)).
- Infobulle au survol d'une case : la liste de vos clics et touches, hors combat ([#12](https://github.com/BellaHealFr/Lyorune/issues/12)).
- Contour lumineux pour un affaiblissement important, même en combat pour ceux des boss, et son pour ceux de votre liste ([#13](https://github.com/BellaHealFr/Lyorune/issues/13)).

## [1.7.0] - 2026-11-17

### Ajouté

- En raid, un cadre par groupe avec son numéro au-dessus (« Groupe 1 » à « Groupe 8 »), ou le nom du rôle en rangement par rôle ; réglage pour les masquer ([#6](https://github.com/BellaHealFr/Lyorune/issues/6)).
- Déplacement des cadres au choix : libre, verrouillé, ou en maintenant Alt, Ctrl ou Maj, par n'importe quelle étiquette de groupe ([#7](https://github.com/BellaHealFr/Lyorune/issues/7)).
- Position des cadres gardée pour chaque personnage ; un nouveau personnage part de la position par défaut ([#5](https://github.com/BellaHealFr/Lyorune/issues/5)).

### Amélioré

- Barre de mana affichée pour tous par défaut, hauteur réglable ([#8](https://github.com/BellaHealFr/Lyorune/issues/8)).
- Bouton de la mini-carte à la même taille que ceux des autres addons.

### Corrigé

- La couleur de dissipation ne cache plus le nom ni la vie : contour coloré et voile léger ([#4](https://github.com/BellaHealFr/Lyorune/issues/4)).

## [1.6.0] - 2026-11-17

### Ajouté

- Bibliothèque « Mes macros » : une macro écrite une fois, posée sur autant de clics et de touches que vous voulez ([#23](https://github.com/BellaHealFr/Lyorune/issues/23)).
- Assistant de macro à cases à cocher, import depuis /macro, glisser-déposer sur les cases.
- Vérification de la macro pendant la saisie, et aperçu du texte exact envoyé au jeu.
- Clics et touches propres à chaque spécialisation, qui changent tout seuls avec les talents ([#21](https://github.com/BellaHealFr/Lyorune/issues/21)).

### Amélioré

- Une commande de macro sans cible vise la case ; [@mouseover] marche tel quel.
- Vos anciennes macros sont rangées toutes seules dans la bibliothèque.

## [1.5.4] - 2026-11-17

### Ajouté

- Vos propres macros du jeu sur un clic : la fenêtre de choix d'un sort montre les macros que vous avez écrites dans /macro.

### Amélioré

- Les macros pour les barres de sorts ne sont plus créées d'office : cochez la case dans l'onglet Clics si vous les voulez. Celles créées par la 1.5.1 sont retirées.

## [1.5.3] - 2026-11-17

### Amélioré

- La fenêtre d'options est plus haute, pour que les macros des barres de sorts tiennent dans l'onglet Clics.
- Une erreur dans un onglet des options ne cache plus les autres réglages, et elle est notée au journal.

## [1.5.2] - 2026-11-17

### Corrigé

- Les cadres s'affichent de nouveau : le jeu refusait de créer les cases, seul comme en groupe.

## [1.5.1] - 2026-11-17

### Ajouté

- Macros pour vos barres de sorts : Lyorune crée et tient à jour une vraie macro du jeu pour chaque sort de vos clics. Onglet Clics : cliquez sur son icône puis déposez-la dans une barre.

### Amélioré

- Le rapport de /lyorune erreurs décrit maintenant l'état de chaque cadre.

## [1.5.0] - 2026-11-17

### Ajouté

- Macros : dans le choix d'un clic ou d'une touche au survol, le bouton « Macro... » propose trois modèles prêts (bijou puis soin, interrompre puis soigner, annonce puis soin) et une saisie libre.

### Amélioré

- Un code de configuration reçu d'un autre joueur ne peut contenir que des noms de sorts, jamais une commande.

## [1.4.2] - 2026-11-17

### Ajouté

- Réglage « Afficher les cadres » (onglet Cadres) : en permanence, ou seulement pendant les combats.
- La commande /lyorune diag décrit l'état de chaque cadre, pour comprendre un cadre resté vide.

### Amélioré

- L'affichage des cadres est confié au jeu lui-même : il reste fiable en plein combat.

### Corrigé

- Après le mode test, les vrais cadres reviennent dès le début du combat.
- Plus d'erreur quand on relâche la poignée d'un cadre pendant un combat.
- Les soins en route sont de nouveau accrochés au bout de la barre de vie.

## [1.4.1] - 2026-11-16

### Amélioré

- Lyorune parle anglais partout : visite guidée, nouveautés, messages du chat et noms des thèmes.
- Sur un jeu en anglais, les annonces proposées (mana, résurrection) sont en anglais dès l'installation.
- La fenêtre /lyorune bug donne le lien direct vers le formulaire de signalement, dans votre langue.

## [1.4.0] - 2026-11-16

### Ajouté

- Nouveau nom : Lyorune. Les commandes sont /lyorune et /lyo.
- Bouton sur la mini-carte : clic gauche pour les options, clic droit pour le mode test. Il se déplace et se désactive dans l'onglet Aide.
- Logo de Lyorune dans la liste des addons.
- Inscription runique animée au bas de la fenêtre d'options : passez la souris dessus pour la traduire.

## 1.3.0 - 2026-11-16

### Ajouté

- Signaler un bug en trois questions avec /lyorune bug : un rapport prêt à copier.
- Trois préréglages de transparence : discret, semi-transparent, bien visible.
- Diagnostic de position avec /lyorune position, en vue de la flèche de direction.

### Amélioré

- Changement de spécialisation ou de talents pris en compte sans /reload.
- Un joueur déconnecté reste visible avec la mention « Déco ».
- Notification d'erreur réglable, une seule par session.

## 1.2.0 - 2026-11-16

### Ajouté

- Mode test : un faux groupe de 5 à 40 joueurs pour régler l'apparence (/lyorune test).
- Cadres séparés pour les tanks et les familiers, ordre des rôles au choix.
- Barre de mana des soigneurs, alerte visuelle de vie basse, buffs de groupe manquants.
- Soins sur la durée en icônes ou en barres fines, affaiblissements importants en grand.
- Touches au survol, résurrection automatique sur le clic de soin.
- Listes personnelles : sorts à suivre, affaiblissements à ignorer ou à mettre en avant.
- Luminosité, opacité, contraste élevé, réduction automatique des cases en grand raid.
- Profils prêts à l'emploi, envoi direct de sa configuration à un joueur, tout réinitialiser.
- Traduction anglaise des options.
- Avertissement quand un membre du groupe a une version plus récente.

### Amélioré

- Options rangées en huit onglets, avec une recherche.

### Corrigé

- Votre propre case n'est plus estompée comme si vous étiez hors de portée.

## 1.1.0 - 2026-11-16

### Ajouté

- Cinq thèmes, annonces de mana et de résurrection, partage de configuration par code.
- Journal d'erreurs (/lyorune erreurs) et contrôle de compatibilité (/lyorune diag).

## 1.0.0 - 2026-11-16

### Ajouté

- Première version pour WoW Forever : cadres, clic-soin, soins en route, dissipation, tutoriel.

[1.87.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.87.0...v1.87.1
[1.87.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.86.0...v1.87.0
[1.86.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.85.2...v1.86.0
[1.85.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.85.1...v1.85.2
[1.85.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.85.0...v1.85.1
[1.85.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.84.0...v1.85.0
[1.84.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.83.0...v1.84.0
[1.83.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.82.0...v1.83.0
[1.82.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.81.0...v1.82.0
[1.81.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.80.0...v1.81.0
[1.80.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.79.0...v1.80.0
[1.79.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.78.0...v1.79.0
[1.78.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.77.0...v1.78.0
[1.77.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.76.0...v1.77.0
[1.76.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.75.3...v1.76.0
[1.75.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.75.2...v1.75.3
[1.75.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.75.1...v1.75.2
[1.75.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.75.0...v1.75.1
[1.75.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.74.0...v1.75.0
[1.74.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.73.0...v1.74.0
[1.73.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.72.0...v1.73.0
[1.72.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.71.1...v1.72.0
[1.71.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.71.0...v1.71.1
[1.71.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.70.1...v1.71.0
[1.70.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.70.0...v1.70.1
[1.70.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.69.1...v1.70.0
[1.69.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.69.0...v1.69.1
[1.69.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.68.1...v1.69.0
[1.68.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.68.0...v1.68.1
[1.68.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.67.3...v1.68.0
[1.67.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.67.2...v1.67.3
[1.67.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.67.1...v1.67.2
[1.67.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.67.0...v1.67.1
[1.67.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.66.0...v1.67.0
[1.66.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.65.4...v1.66.0
[1.65.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.65.3...v1.65.4
[1.65.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.65.2...v1.65.3
[1.65.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.65.1...v1.65.2
[1.65.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.65.0...v1.65.1
[1.65.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.64.0...v1.65.0
[1.64.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.63.2...v1.64.0
[1.63.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.63.1...v1.63.2
[1.63.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.63.0...v1.63.1
[1.63.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.62.0...v1.63.0
[1.62.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.61.0...v1.62.0
[1.61.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.60.2...v1.61.0
[1.60.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.60.1...v1.60.2
[1.60.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.60.0...v1.60.1
[1.60.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.5...v1.60.0
[1.59.5]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.4...v1.59.5
[1.59.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.3...v1.59.4
[1.59.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.2...v1.59.3
[1.59.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.1...v1.59.2
[1.59.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.59.0...v1.59.1
[1.59.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.58.0...v1.59.0
[1.58.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.57.0...v1.58.0
[1.57.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.56.1...v1.57.0
[1.56.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.56.0...v1.56.1
[1.56.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.55.3...v1.56.0
[1.55.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.55.2...v1.55.3
[1.55.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.55.1...v1.55.2
[1.55.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.55.0...v1.55.1
[1.55.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.54.0...v1.55.0
[1.54.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.53.0...v1.54.0
[1.53.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.51.1...v1.53.0
[1.51.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.51.0...v1.51.1
[1.51.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.50.2...v1.51.0
[1.50.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.50.1...v1.50.2
[1.50.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.50.0...v1.50.1
[1.50.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.49.0...v1.50.0
[1.49.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.48.1...v1.49.0
[1.48.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.48.0...v1.48.1
[1.48.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.47.0...v1.48.0
[1.47.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.5...v1.47.0
[1.46.5]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.4...v1.46.5
[1.46.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.3...v1.46.4
[1.46.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.2...v1.46.3
[1.46.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.1...v1.46.2
[1.46.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.46.0...v1.46.1
[1.46.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.45.0...v1.46.0
[1.45.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.44.1...v1.45.0
[1.44.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.44.0...v1.44.1
[1.44.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.43.1...v1.44.0
[1.43.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.43.0...v1.43.1
[1.43.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.42.1...v1.43.0
[1.42.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.42.0...v1.42.1
[1.42.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.41.1...v1.42.0
[1.41.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.41.0...v1.41.1
[1.41.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.40.1...v1.41.0
[1.40.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.40.0...v1.40.1
[1.40.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.39.1...v1.40.0
[1.39.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.39.0...v1.39.1
[1.39.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.38.1...v1.39.0
[1.38.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.38.0...v1.38.1
[1.38.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.37.1...v1.38.0
[1.37.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.37.0...v1.37.1
[1.37.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.36.0...v1.37.0
[1.36.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.35.0...v1.36.0
[1.35.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.34.1...v1.35.0
[1.34.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.34.0...v1.34.1
[1.34.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.7...v1.34.0
[1.33.7]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.6...v1.33.7
[1.33.6]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.5...v1.33.6
[1.33.5]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.4...v1.33.5
[1.33.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.3...v1.33.4
[1.33.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.2...v1.33.3
[1.33.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.1...v1.33.2
[1.33.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.33.0...v1.33.1
[1.33.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.32.1...v1.33.0
[1.32.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.32.0...v1.32.1
[1.32.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.31.0...v1.32.0
[1.31.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.30.0...v1.31.0
[1.30.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.29.0...v1.30.0
[1.29.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.28.0...v1.29.0
[1.28.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.27.1...v1.28.0
[1.27.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.27.0...v1.27.1
[1.27.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.26.0...v1.27.0
[1.26.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.25.1...v1.26.0
[1.25.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.25.0...v1.25.1
[1.25.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.24.0...v1.25.0
[1.24.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.13...v1.24.0
[1.23.13]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.12...v1.23.13
[1.23.12]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.11...v1.23.12
[1.23.11]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.10...v1.23.11
[1.23.10]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.9...v1.23.10
[1.23.9]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.8...v1.23.9
[1.23.8]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.7...v1.23.8
[1.23.7]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.6...v1.23.7
[1.23.6]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.5...v1.23.6
[1.23.5]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.4...v1.23.5
[1.23.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.3...v1.23.4
[1.23.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.2...v1.23.3
[1.23.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.1...v1.23.2
[1.23.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.23.0...v1.23.1
[1.23.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.22.0...v1.23.0
[1.22.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.21.0...v1.22.0
[1.21.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.20.0...v1.21.0
[1.20.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.19.0...v1.20.0
[1.19.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.18.0...v1.19.0
[1.18.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.17.0...v1.18.0
[1.17.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.16.0...v1.17.0
[1.16.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.15.0...v1.16.0
[1.15.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.14.0...v1.15.0
[1.14.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.13.0...v1.14.0
[1.13.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.12.0...v1.13.0
[1.12.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.11.0...v1.12.0
[1.11.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.10.0...v1.11.0
[1.10.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.9.0...v1.10.0
[1.9.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.8.1...v1.9.0
[1.8.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.8.0...v1.8.1
[1.8.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.7.0...v1.8.0
[1.7.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.5.4...v1.6.0
[1.5.4]: https://github.com/BellaHealFr/Lyorune/compare/v1.5.3...v1.5.4
[1.5.3]: https://github.com/BellaHealFr/Lyorune/compare/v1.5.2...v1.5.3
[1.5.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.5.1...v1.5.2
[1.5.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/BellaHealFr/Lyorune/compare/v1.4.2...v1.5.0
[1.4.2]: https://github.com/BellaHealFr/Lyorune/compare/v1.4.1...v1.4.2
[1.4.1]: https://github.com/BellaHealFr/Lyorune/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/BellaHealFr/Lyorune/releases/tag/v1.4.0
