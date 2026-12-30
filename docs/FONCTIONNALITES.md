# Toutes les fonctionnalités de Lyorune

Le détail de tout ce que Lyorune fait pour vous. Le résumé est dans le [README](../README.fr.md) ; pour apprendre à
tout régler pas à pas, voyez le [guide du joueur](TUTORIEL.md).

[English](FEATURES.en.md)

## Sommaire

- [Soigner d'un clic](#soigner-dun-clic)
- [Touches au survol](#touches-au-survol)
- [Tout voir d'un coup d'œil](#tout-voir-dun-coup-dœil)
- [Dissiper sans chercher](#dissiper-sans-chercher)
- [Relever sans changer de touche](#relever-sans-changer-de-touche)
- [À votre goût](#à-votre-goût)
- [Mode test](#mode-test)
- [Annonces](#annonces)
- [Profils et partage](#profils-et-partage)
- [Toujours sous la main](#toujours-sous-la-main)
- [Facile à régler](#facile-à-régler)
- [Les amis de Lyorune](#les-amis-de-lyorune)
- [Rien n'est obligatoire](#rien-nest-obligatoire)

## Soigner d'un clic

<img src="images/runes/s.png" alt="" width="40">

- Chaque bouton de souris, seul ou avec Maj, Ctrl, Alt, lance le sort de votre choix sur la case d'un joueur.
- Plus besoin de cibler : Alt + clic gauche cible quand même le joueur, Alt + clic droit ouvre son menu.
- Tous vos soins et buffs se choisissent, même sans cible (Feu intérieur, auras, totems), et `/lyorune sorts` dit
  pourquoi un sort manque.
- Chaque raccourci lance le rang le plus haut, ou, si vous l'allumez, le rang de votre choix (clic droit sur le sort :
  niveau et coût en mana de chaque rang), adapté au niveau du joueur soigné.

### Variantes

- Le « + » d'une ligne lui donne des variantes :
  - en champ de bataille ;
  - sur un tank (un gros rang sur lui, un rang économe ailleurs) ;
  - ou hors combat ;
- vos sorts sur un ennemi (case Cible ou Focalisation) ont leur côté, avec des raccourcis réservés aux ennemis et des sorts rangés par usage (attaquer, interrompre, contrôler, retirer un buff) ; une touche sans sort d'ennemi peut revenir à votre barre d'action ;
- et aucun soin ne part sur un ennemi par erreur.

### Petits plus

- Un bijou peut partir avec le sort.
- Un autre clic arrête l'incantation.
- Un clic peut aussi prendre la cible du joueur (Assister).
- Un compteur montre quels clics vous servent vraiment.
- Lyorune vous prévient si le « clic pour lancer » du jeu prend la même combinaison.
- La touche de signal du jeu sur une case marque le joueur pour tout le groupe.
- Vos macros s'écrivent une fois dans Mes macros, puis se posent sur un clic ou se glissent dans une barre de sorts
  du jeu.

## Touches au survol

<img src="images/runes/t.png" alt="" width="40">

- Une touche du clavier, un bouton de souris supplémentaire ou la molette lance un sort sur la case survolée.

## Tout voir d'un coup d'œil

<img src="images/runes/u.png" alt="" width="40">

### Vie et protections

- Vie, avec au choix son texte : vie manquante, pourcentage, vie et total (1400 / 2000) ou rien, lisible en combat.
- Soins en route, qui glissent en douceur : votre soin d'abord, celui des autres soigneurs ensuite, plus pâle.
- Votre soin se remplit pendant l'incantation, et un bref éclat montre où il vient de tomber.
- Alerte de gaspillage (ambre, puis cuivre) : la part qui sera perdue se voit sur la fin de la vie, même à pleine vie.
- Vos soins sur la durée sur la barre : ce qu'ils vont encore rendre, le prochain coup plus franc, même en combat ; votre Prière de guérison en attente.
- Boucliers (en bande ou à la suite de la vie, avec au choix ce qui reste à absorber, même en combat).
- Absorption de soins.
- Vie basse (la vie restante passe au rouge, en combat ; la bordure rouge reste celle de la menace).
- Sauvetage prêt : sous le seuil de vie basse, en combat, l'icône de votre sort d'urgence au centre de la case, seulement s'il est prêt ; couverte d'une icône grise si Âme affaiblie ou Longanimité l'empêche.
- Joueurs en bonne santé estompés pour que les blessés ressortent.

### Mana

- Mana.
- Mana basse des autres soigneurs et leur boisson quand ils boivent.
- Quand votre mana baisse, un liseré bleu doux borde l'écran.
- Après un sort payé en mana, un trait sur votre case compte les 5 secondes avant que la mana reparte.
- Pendant votre incantation, la mana que le sort va prendre (après un sort instantané, celle qu'il vient de prendre) : sur votre barre, en chiffres, ou les deux (au choix).

### Auras et état des joueurs

- Soins sur la durée et affaiblissements (dessinés par le jeu : visibles en plein combat, tous les rangs de vos
  sorts ; vos sorts externes comme Infusion de puissance et Innervation ; Âme affaiblie et Longanimité en gris au bout
  de vos soins, avec leurs secondes ; au choix, les soins sur la durée des autres soigneurs, bordés de gris, après les
  vôtres).
- Auras privées des boss.
- Gros défensifs des joueurs (Mur protecteur, Bouclier divin, Écorce...), et au choix qui les a posés : le sien en bleu, reçu d'un autre en or, le vôtre en vert.
- Joueurs étourdis, apeurés ou métamorphosés.
- Résurrection et invocation : en cours, reçue avec le temps qu'il reste pour accepter, coche verte quand le
  joueur se relève.
- Menace.
- Ma cible sur les cases : un contour autour de la case de ma cible (et de ma focalisation si je veux), fin ou épais,
  blanc, jaune ou rose.
- En champ de bataille, porteur du drapeau : un fanion à la place de la couronne.
- Allié sous Contrôle mental (au choix) : case violette et rayée avec un masque, message à l'écran, et ce que vos raccourcis lancent sur lui (rien, comme un ennemi, vos sorts choisis).
- En donjon et en raid, joueur frappé par ma cible (viseur aux quatre angles, qui suit ma cible ou ma focalisation), par la
  menace des barres de nom ennemies.
- Sort incanté sur moi (au choix) : le contour du jeu sur ma case pendant qu'un ennemi m'incante un sort, le nom du joueur visé
  sur les cases Cible et Focalisation, une teinte quand le jeu juge le sort important, et qui a coupé mon sort.
- Portée en trois paliers.
- Chef de groupe (jamais sur l'icône de rôle).
- Icônes de classe et des DPS au choix.
- Rôle d'après les talents : le druide garde le sien quelle que soit sa forme (Restauration : soigneur, Équilibre : DPS), partagé avec les autres joueurs qui ont Lyorune ; les autres classes, quand le jeu ne donne aucun rôle ; le tank principal désigné dans le raid compte comme tank ; `/lyorune role` dit ce que Lyorune sait.

### Incantation et recharges

- Temps de recharge global et incantation (barre ou anneau au curseur).
- Vos sorts à recharge dans une rangée sous les cadres (balayage et secondes du jeu, même en combat).
- Vos totems de chaman avec leur temps.
- Et, dessous, les gros sorts de vos alliés qui ont Lyorune (Renaissance, Innervation, Imposition des mains...).
- Et un trait qui se vide sur la case du joueur qui reçoit votre soin canalisé (Pénitence).

### Buffs manquants

- Hors combat, un panneau lance tous vos buffs manquants, pour toutes les classes sauf le voleur (bénédictions, Feu
  intérieur, boucliers et arme du chaman, armures du mage et du démoniste, Cri de guerre, aspects du chasseur, Bouclier de
  terre du tank, montré en temps réel avec ses charges et en gris
  dès qu'il tombe, même en combat), avec votre liste de buffs pour le JcE et une autre pour le JcJ.
- Ils suivent votre spécialisation, lue dans vos talents : bouclier, arme ou aura de départ, dernier lancé retenu et
  cases à cocher pour chacune, changés aussitôt avec elle, sans /reload.
- Et sur chaque case seulement vos buffs à reposer, en gris, la même rangée partout, hors combat, en combat, en donjon
  et en champ de bataille (un buff posé ne se montre pas ; il revient s'il manque ou finit bientôt, 75 secondes avant
  sa fin au départ).
- Hors combat, le prochain s'affiche sous vos cadres dans un bandeau fin, et un clic le pose.
- En combat et en champ de bataille, deux interrupteurs à part.
- Prêtre : Esprit divin pour les joueurs à mana, ou pour tout le monde (au choix).
- En combat, une touche relance votre buff unique sur son porteur.

### Qui buffe qui

- Vos groupes à buffer en raid.
- La bénédiction de chaque type de joueur.
- Et les paladins ne reprennent jamais la bénédiction d'un autre (entente entre ceux qui ont Lyorune).
- Paladin : une Bénédiction supérieure pour toute une classe qui attend la même (au choix) ; classe mélangée, les simples.
- La bénédiction supérieure d'un autre paladin est reconnue : la simple n'est pas proposée par-dessus.
- Le chef peut aussi répartir les buffs.

## Dissiper sans chercher

<img src="images/runes/d.png" alt="" width="40">

- La case se colore quand vous pouvez retirer une magie, une malédiction, une maladie ou un poison.
- Un petit badge du type (goutte de magie, crâne de malédiction...) se pose sur le coin de chaque affaiblissement à dissiper, et le liseré de chaque icône prend la
  couleur de son type.
- Jusqu'à 3 affaiblissements à dissiper par case, le plus important d'abord, avec leurs secondes restantes, même en
  combat.
- Contrôle à dissiper d'abord (au choix) : un contrôle que vous pouvez dissiper passe devant les autres au centre de la
  case, liseré à la couleur de son type, avec le badge du type si « Icône du type à dissiper » est coché.
- Perte de contrôle (au choix) : l'icône et les secondes restantes d'un joueur étourdi, apeuré, réduit au silence ou
  dont une école de sorts est verrouillée par une interruption (avec un cadenas), même en combat ; liseré rouge pour un
  soigneur (au choix). Une seule icône quand c'est aussi un contrôle.
- Survolez un affaiblissement de la case : la petite infobulle du jeu dit ce qu'il fait, même en combat ; le clic et
  les touches au survol partent toujours sur la case (Toujours, Hors combat ou Non). Au choix, toutes les icônes
  en ont une (soins sur la durée, défensifs, coins).
- Les autres affaiblissements au choix :
  - tous ;
  - seulement les utiles (ceux que le jeu montre sur ses cadres de raid, sans Déserteur ni Épuisement) ;
  - ou aucun.
- Les « Toujours montrés » : les affaiblissements utiles à un soigneur, même s'ils ne se dissipent pas, montrés dans
  les trois modes, en combat aussi, sans son ni contour. Au départ, pour toutes les classes : Âme affaiblie et
  Longanimité.
  - Une liste déroulante à cocher, qui propose aussi les affaiblissements déjà vus sur votre groupe.
  - Un champ pour filtrer la liste par nom ou numéro ; Entrée, ou Maj-clic sur un sort, en ajoute un jamais vu.
  - Les noms sont ceux de votre jeu, dans sa langue : vos choix restent les mêmes si vous changez de
    langue.
- Ceux de votre liste « À mettre en avant » toujours en tête (Maj-clic sur un sort pour l'y ajouter), et Lyorune vous
  dit s'il les reconnaît en combat.

## Relever sans changer de touche

<img src="images/runes/r.png" alt="" width="40">

- Sur un joueur mort, votre clic de soin lance votre résurrection. Personne ne reste au sol.
- Entre soigneurs : un trait doré marque les joueurs dont vous vous occupez, et le chef envoie la répartition à tous
  ceux qui ont Lyorune, avant le combat.

## À votre goût

<img src="images/runes/g.png" alt="" width="40">

- Cinq thèmes, contraste élevé, transparence, taille.
- Quatre formes de case qui se rangent seules selon leur hauteur, même étroites : Barre (texte en haut, une ou deux rangées d'icônes dessous), Bandeau (texte à gauche, une ou deux rangées au bout), Tuile (comme la Barre puis le Bandeau quand elle est basse), Carré (soins en haut, affaiblissements en bas, sur deux lignes quand la hauteur le permet). Icônes à 16 pixels, jamais moins, et nom d'au moins 8 lettres ; la taille minimale de chaque forme se calcule depuis la police, familiers compris. Sous la Hauteur, une phrase dit la disposition prise et dès quelle hauteur elle change.
- Icônes placées par défaut sans jamais se couvrir, vérifié pour chaque forme, chaque classe et chaque réglage : une zone par famille, une seule alerte au centre (le marqueur de raid dessous), aucune icône sur la ligne du nom ; sur une petite case, le moins utile part d'abord, dans un ordre fixe (ce que vous dissipez en dernier). L'éditeur de placement signale un élément qui en couvre un autre.
- Chaque élément de la case placé, agrandi, affiché ou masqué à votre idée (sa place profite alors aux autres).
- Placements propres à chaque personnage, copiables de l'un à l'autre et repris avec un profil ou un code de partage.
- Rangement par groupe ou par rôle.
- Cadre séparé pour les tanks.
- Familiers en face de leur maître.
- Joueurs épinglés à part.
- Cases de la cible, de sa cible, de la focalisation et de sa cible (avec les auras du joueur, en combat aussi ; un ennemi n'en montre pas) : un personnage non joueur amical (une escorte) se soigne aussi d'un clic, et la case d'un ennemi s'estompe quand il est hors de portée de votre sort.

## Mode test

<img src="images/runes/m.png" alt="" width="40">

- Un faux groupe de 5 à 40 joueurs pour tout régler tranquillement, sans déranger personne.
- Un groupe qui vit : dégâts, autres soigneurs, affaiblissements, portée, menace, défensifs, déconnecté, mana et
  boisson des autres soigneurs, une invocation de temps en temps.
- Vos clics lancent vos vrais sorts sur vous, et la fausse case réagit comme une vraie : soin en route puis vie qui
  remonte du montant de votre vrai soin, gaspillage, soins sur la durée sur la barre, coins, bouclier et Âme affaiblie,
  dissipation, variante « Sur un tank », trait de canalisation, résurrection de Leeroy jusqu'à la coche verte.
- Vos buffs manquants du faux groupe dans le bandeau des buffs : un clic les pose.

## Annonces

<img src="images/runes/a.png" alt="" width="40">

- Mana faible, mana remontée, résurrection, avec vos propres textes.
- Sur WoW Forever, où la mana est cachée aux addons, les annonces de mana faible et de mana remontée partent quand
  même toutes seules (seuil approché par le coût de vos sorts, remontée mesurée pendant que vous buvez).

## Profils et partage

<img src="images/runes/p.png" alt="" width="40">

- Trois préréglages en un clic, en haut de l'Accueil : Sobre (l'essentiel), Standard (le départ), Complet (cible,
  sorts incantés sur moi, pertes de contrôle...). « Revenir » rend mes réglages.
- Un profil par taille de groupe, champ de bataille et spécialisation, appliqué tout seul ; si je veux, un par taille
  de champ de bataille (10, 15, 40).
- Profil dès l'entrée en instance (au choix) : en raid et en champ de bataille, le profil de la taille prévue par
  l'instance dès l'entrée, au lieu de changer pendant que le groupe se remplit ; en groupe de raid seulement.
- Grands raids sur plusieurs rangées : 2 à 5 groupes par rangée, les suivants à la ligne (au choix).
- Cadre du groupe en raid seulement : caché seul et en groupe de cinq, de retour tout seul en raid (au choix).
- Un profil par taille de groupe préparé en un clic, à partir de mes réglages du moment, sans rien remplacer.
- Aperçu du profil prévu pour 5, 10, 20 ou 40 joueurs sur la miniature de l'Accueil, sans le charger (au choix).
- Copie d'une seule partie d'un profil à un autre.
- Envoyez votre configuration à un ami, par un code ou directement en jeu.

## Toujours sous la main

<img src="images/runes/b.png" alt="" width="40">

- Un bouton au bord de la mini-carte ouvre les options ou le mode test. Il se déplace, et se retire d'une case à
  cocher.
- Dans les raccourcis du jeu, des touches au choix ouvrent les options, masquent les cadres, posent le prochain buff
  manquant ou lancent le mode test.

## Facile à régler

<img src="images/runes/f.png" alt="" width="40">

- Une fenêtre d'options en quatorze chapitres, rangés par ce que vous regardez, avec une case témoin qui montre chaque réglage en direct pendant que vous
  le changez.
- Une fenêtre à votre taille : tirez son coin bas droit, de 75 à 115 % (double-clic : 100 %), retenue pour tous vos personnages.
- Une rune d'or marque ce que vous avez modifié (un clic le rétablit).
- Chaque partie montre tous ses réglages, les plus courants en premier.
- Une recherche retrouve n'importe quel réglage, jusque dans les explications.
- Neuf habillages pour ses fenêtres, choisis dans une liste : Moderne, Classique, MMORPG, Noël (forêt enneigée de
  nuit, guirlande, bonshommes de neige) et ceux des quatre classes de soin, druide, prêtre (Lumière ou Ombre), paladin et chaman, avec
  l'emblème de la classe ; « Ma classe » prend celui de votre personnage.
- Une lumière de soin or et vert l'éclaire, et s'éteint d'une case à cocher.

## Les amis de Lyorune

<img src="images/runes/w.png" alt="" width="40">

Un chapitre à part :

- Lyorune en chiffres (mises à jour, téléchargements, Discord).
- Le canal des soigneurs en français, en anglais, en allemand, en espagnol, en portugais, en coréen et en chinois (simplifié et traditionnel), pour échanger entre soigneurs sur vos façons de jouer et vos
  spécialisations (à rejoindre si vous le voulez).
- Talents de soin (prêtre, paladin, chaman, druide) : 20 builds pour la montée de niveau, le donjon, le raid et le JcJ, montrés sur
  mes trois arbres avec ce qu'il me reste à prendre. Un build suivi par spécialisation ; mes points se posent après ma confirmation, tous ou aucun.
- Votre carnet de soigneur (soins, résurrections et buffs réussis, par personnage, en tout et aujourd'hui, avec un
  bilan en sortant d'un donjon, gardé sur votre ordinateur).
- Un mot de l'auteur et un mur de remerciements.

## Rien n'est obligatoire

<img src="images/runes/n.png" alt="" width="40">

- Chaque élément a sa case à cocher : vous gardez seulement ce qui vous sert.

---

Lyorune ne modifie aucun cadre du jeu ni des autres addons : il fonctionne à côté d'ElvUI, de Clique ou de vos autres
addons d'interface.
