# Lyorune : notice de maintenance

Pour la personne qui corrige ou fait évoluer Lyorune. Aucune connaissance préalable du code n'est supposée.

## Les fichiers

| Fichier | Rôle |
|---|---|
| `Core.lua` | Réglages par défaut, événements (`Z:On`), actions remises à la fin du combat (`Z:Safe`), commandes `/lyorune` |
| `Log.lua` | Journal d'erreurs, contrôle de compatibilité avec la version du jeu |
| `Data.lua` | Tout ce qui dépend de la classe : dissipations, sorts suivis, clics proposés, résurrections |
| `UI.lua` | Boutons, cases à cocher, fenêtres (éléments natifs, aucune bibliothèque obligatoire) |
| `Themes.lua` | Les 5 thèmes, un bloc de réglages par thème |
| `Frames.lua` | Les cases des joueurs : vie, soins entrants, bouclier, portée, rôle, bordures |
| `Auras.lua` | Soins sur la durée, affaiblissements, signalement des dissipations |
| `Hots.lua` | Mémoire de mes soins sur la durée lancés (cible, montant appris par rang, durée), pour la barre de vie |
| `Clicks.lua` | Clic-soin : traduction des clics en attributs de bouton sécurisé |
| `Alerts.lua` | Annonces : mana faible, mana remontée, résurrection |
| `SpellNames.lua` | Sorts des raccourcis retenus par leur numéro : jeu passé dans une autre langue, code reçu d'une autre langue |
| `Share.lua` | Export et import de la configuration (code texte) |
| `Loader.lua` | Charge `Lyorune_Options` au premier besoin (options, nouveautés, assistant, visite), à la fin du combat si besoin |
| `Lyorune_Options/` | Second addon, chargé à la demande : `Options.lua` (fenêtre `/lyorune`), `Changes.lua` (nouveautés), `Wizard.lua` (assistant), `Tutorial.lua` (visite guidée) et `Runes.lua`. Il travaille sur la table globale `Lyorune` ; l'addon ne l'appelle que par une porte de `Loader.lua` ou après avoir vérifié que la fonction existe (contrôlé par les tests) |
| `Minimap.lua` | Bouton de la mini-carte (réglage `minimapButton`, place gardée dans `minimapAngle`) |
| `Lyorune_Options/Runes.lua` | Inscription runique animée au bas de la fenêtre d'options (réglage `showRunes`) |
| `Media/` | Images : `Logo.tga` (icône de l'addon), `Minimap.tga` (bouton), `Runes.tga` (grille de 24 runes, produite par `outils/runes.py`) |

## Corriger un bug signalé par un joueur

1. Le joueur tape `/lyorune erreurs`, clique sur « Tout sélectionner », copie (Ctrl+C) et envoie le texte.
   Le même journal se trouve dans `WTF\Account\<COMPTE>\SavedVariables\Lyorune.lua`, table `errors`.
2. Chaque entrée donne le message, la pile d'appels prise au moment de l'erreur (fichier et ligne), les versions
   de Lyorune et du jeu, la classe, l'état de combat, la taille du groupe, la zone et le lieu (extérieur, donjon,
   raid...), avec « auras secrètes » quand le jeu cache les auras aux addons.
   Sur son propre ordinateur, `python outils/erreurs.py` (`--pile` pour la pile complète) rassemble en une fois :
   le journal du jeu `Logs\General.log`, où le jeu écrit TOUTES les erreurs Lua même quand un autre addon a pris
   le gestionnaire d'erreurs, et le journal de Lyorune. Les erreurs du code protégé du jeu (clics, touches au
   survol) ne nomment aucun addon : elles sont montrées à part, car elles peuvent venir de Lyorune. Lire
   `General.log` avant de relancer le jeu : il est réécrit au lancement.
3. Les entrées « Action interdite en combat » désignent un appel protégé fait pendant un combat :
   il doit passer par `Z:Safe(clé, fonction)`, qui le remet à la fin du combat.
4. Après correction, lancer les tests (voir plus bas).

## Quand le jeu change de version

Le circuit « Interface du jeu » (`.github/workflows/interface.yml`, `outils/interface.py`) regarde chaque jour le numéro
d'interface de WoW Forever (serveur de versions de Blizzard, recoupé par WoWInterface ; repli : `outils/interface.txt`).
S'il change, il ouvre une demande de fusion qui fait l'étape 2 ci-dessous ; les étapes 1 et 3 restent à faire, et rien
n'est publié. Essai sans rien écrire : `python outils/interface.py --essai` (ou `--simuler 16100`).

1. En jeu, `/lyorune diag` nomme les fonctions du jeu qui ont disparu (liste `Z.requiredAPI` dans `Log.lua`).
2. Si tout est présent : mettre le nouveau numéro dans `## Interface:` de `Lyorune.toc`
   (plusieurs numéros séparés par des virgules sont acceptés) et dans `Z.testedInterface` de `Log.lua`.
3. Si une fonction manque : c'est le seul endroit à adapter. Les appels sont regroupés en tête de
   `Frames.lua` et `Auras.lua`. Toute nouvelle fonction du jeu utilisée doit être ajoutée à `Z.requiredAPI` si Lyorune ne peut pas
   s'en passer (une absente bloque le démarrage), ou à `Z.optionalAPI` si son appel est protégé et qu'une seule fonction
   de Lyorune s'éteint sans elle (une absente est seulement nommée par `/lyorune diag`).
4. Les événements inconnus du client sont ignorés automatiquement (`Z:On` et la liste `unitEvents`).

## Quand le jeu change de build

Un nouveau build peut changer l'API sans changer le numéro d'interface. Le circuit « Impact de l'API du jeu »
(`.github/workflows/impact-api.yml`) lance chaque jour `outils/impact_api.py` et ouvre une demande par build qui touche
Lyorune (élément, changement, fichier:ligne), ou une demande si une de ses sources ne suit plus le jeu. Rien sinon.

1. `python outils/impact_api.py` (ou `--depuis 71037`, le dernier build essayé) : liste ce qui touche Lyorune.
2. Corriger chaque ligne signalée, puis essayer en jeu : la documentation ne dit pas tout (valeurs secrètes en donjon,
   boutons sécurisés).
3. En jeu, `/lyorune diag`, puis `python outils/erreurs.py` pour relire les erreurs.

## Valeurs secrètes

En combat, le client rend secrètes certaines valeurs (vie, auras, parfois les noms de sorts).
Une valeur secrète peut être donnée à une fonction d'affichage (`SetValue`, `SetText`, `SetVertexColor`...),
mais ni comparée ni utilisée dans un calcul. Avant tout `if` ou calcul sur une valeur venue du jeu,
tester `Z.IsSecret(valeur)`. Pour colorer selon une valeur secrète, utiliser une courbe
(`C_CurveUtil.CreateColorCurve`), comme `healthCurve` dans `Frames.lua`.
- « Est-ce moi ? », « est-ce le même joueur ? » : `Z.IsMe(unité)` et `Z.SameUnit(a, b)` (Comm.lua), jamais `UnitIsUnit` seul, dont
  la réponse peut être secrète en instance.
- Le jeu refuse une valeur secrète en second argument de `SetValue` (l'animation) : seulement en premier.
- Pour montrer ou cacher selon un booléen secret (soin qui dépasse la vie, par exemple) : `SetAlphaFromBoolean`.
- Un cadre rogné (`SetClipsChildren`) dont un bord suit une valeur secrète ne s'affiche plus du tout : couper avec
  un masque porté par la barre elle-même (`LostMask` dans `Frames.lua`, vu en jeu le 28 novembre 2026).

## Ajouter une classe

Tout se fait dans `Data.lua` (mode d'emploi en tête du fichier). Aucun autre fichier n'est à modifier.

## Ajouter un thème

Copier un bloc dans `Themes.lua`, changer `id`, `name` et les valeurs. Il apparaît seul dans les options.

## Ajouter un réglage

1. Valeur par défaut dans `Z.defaults` (`Core.lua`).
2. Élément dans `Options.lua` (`UI.Check`, `UI.Stepper` ou `UI.Cycle`).
3. Règle d'import dans la table `shared` de `Share.lua` si le réglage doit se partager.

## Tests

Les tests font tourner le vrai code dans un faux client, hors du jeu :

```
pip install lupa
python tests/run.py .
```

Chaque ligne doit commencer par `OK`. Les tests ne remplacent pas un essai en jeu : ils ne connaissent
ni les valeurs secrètes ni le comportement réel des boutons sécurisés.

## Cohabitation avec les autres addons

Lyorune ne modifie, ne masque et ne déplace aucun cadre du jeu ou d'un autre addon. Il ne crée que des
cadres nommés `Lyorune...` et trois variables globales : `Lyorune`, `LyoruneDB`, `Lyorune_OnAddonCompartmentClick`.
Les cases s'inscrivent dans `ClickCastFrames` (Clique) et les textures de LibSharedMedia sont proposées si présentes.

## Ajouter une langue

1. `Core.lua` : une ligne dans `Z.languages` (code du jeu, nom, fin du nom du canal, libellé de sa case, virgule décimale), le réglage `channelXX` dans `Z.defaults` et `Z.notInProfile`, les annonces dans `Z.announceTexts`. La détection de la langue du jeu, le choix dans les options et le canal suivent cette liste.
2. `Locales/<code>.lua` : tous les textes de l'interface, avec les mots du client du jeu dans cette langue ; les nouveautés des versions peuvent manquer (elles s'écrivent en anglais). Ajoutez le fichier au `.toc`, avec `Notes-<code>` et `Category-<code>` dans les deux `.toc`.
3. Le canal : sa case, son exemple et son bonjour dans `Options.lua` (`channelXX`, `ILL.CHANNEL`), et l'exemple de la vignette de langue (`ILL.LANG_SAMPLE`).
4. `python outils/longueurs.py <code> --police friz.ttf` (`--police-langue` : une autre police pour la traduction, si `friz.ttf` n'a pas ses lettres) : les textes qui sortent de leur place. Raccourcissez la traduction, ou élargissez l'élément s'il suit son texte.
5. Les tests suivent `Z.languages` : clés, formats (`%s`, `%d`), couleurs, mots entre accolades, réglage, case et exemple du canal. Ajoutez le mot « Mort » de la langue à l'étape « langues ».
6. À prévoir selon la langue : un second code du jeu (champ `also` de `Z.languages`, comme esMX pour l'espagnol), les lettres accentuées de la recherche (`PLAIN` dans `Core.lua`), la police du jeu qui a ses lettres (champ `font` de `Z.languages`, comme `2002.TTF` pour le coréen et `ARKai_T.ttf` pour les deux chinois : `Z.FontFor` la met alors partout, titres et cases compris).
7. Les guides, les deux README, `docs/plateformes`, le site et la description du dépôt.

## Ajouts de la version 1.2

| Fichier | Rôle |
|---|---|
| `Locales/enUS.lua`, `Locales/deDE.lua`, `Locales/esES.lua`, `Locales/ptBR.lua`, `Locales/koKR.lua`, `Locales/zhCN.lua`, `Locales/zhTW.lua` | Une traduction par langue (clé = texte français du code) ; un texte absent d'une autre langue que l'anglais s'écrit en anglais |
| `Changes.lua` | Nouveautés par version, affichées en jeu ; source de `CHANGELOG.md` |
| `Comm.lua` | Messages entre joueurs : version, envoi de configuration |
| `Preview.lua` | Mode test (faux groupe) |

Les réglages sont décrits une seule fois dans `Core.lua` (`Z.defaults`, `Z.limits`, `Z.choices`) :
la fenêtre d'options, le partage et la réinitialisation s'appuient dessus.

Outils :

| Commande | Rôle |
|---|---|
| `python outils/publier.py 1.4.0 --nouveau "..." --ameliore "..." --corrige "..."` | Tests, numéro de version, `Changes.lua`, `CHANGELOG.md`, archive dans `dist/` (détails dans `docs/PUBLICATION.md`) |
| `python outils/etiquettes.py` | Crée sur GitHub les étiquettes de `.github/labels.yml` |
| `python outils/longueurs.py deDE --police friz.ttf` | Textes d'une langue trop longs pour leur place, dans toutes les fenêtres de Lyorune |
| `python outils/telechargements.py` | Téléchargements par version sur GitHub |
| `python outils/interface.py --essai` | Numéro d'interface de WoW Forever d'après Blizzard et WoWInterface, comparé à `Lyorune.toc` |
| `python outils/impact_api.py` (`--depuis 71037`, `--tout`) | Ce que chaque build de WoW Forever change dans l'API du jeu et qui touche Lyorune, avec le fichier et la ligne |
| `python outils/site.py github` (ou `cloudflare`) | Fabrique le site de présentation (voir `docs/DEPLOIEMENT.md`) ; `python tests/site.py` le vérifie |
| `python outils/images_partage.py` | Redessine les images de partage du site (1200 sur 630, une par langue) |
| `outils\tester.bat`, `outils\installer.bat` | Tests, copie dans le dossier AddOns |
| `.github/workflows/` | Tests à chaque envoi sur GitHub, publication à chaque étiquette `v1.3.0`, numéro d'interface du jeu chaque jour |

Le travail restant est suivi dans `docs/FEUILLE_DE_ROUTE.md`.

## Code de création d'une case : jamais d'attribut « _ »

Le code `CONFIG_SNIPPET` de `Frames.lua` est exécuté par le jeu pour chaque nouvelle case. Dans ce code, le jeu refuse
`self:SetAttribute` sur tout attribut dont le nom commence par `_` (erreur « Invalid attribute name »), et la case
n'est alors jamais créée : le cadre reste vide, sans aucune erreur au nom de Lyorune (défaut des versions 1.2 à 1.5.1).
Les attributs `_onenter` et `_onleave` passent par `_initialAttributeNames` et `_initialAttribute-...` sur l'en-tête.
Un test le contrôle. En cas de cadre vide, lire la table `frameState` du fichier `SavedVariables\Lyorune.lua`.
