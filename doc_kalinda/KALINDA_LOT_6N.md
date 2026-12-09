# KALINDA — Lot 6n : revue de `WINDOWS`

Base : ton commit `01f52e2` (« revue EVENTS ok », identique au lot 6m). Patch : `KALINDA_LOT_6N.patch` (`git diff -M --binary 01f52e2 lot6n`), 15 fichiers (+2113 / −755 lignes).

Le lot tient en cinq documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface ;
- `KALINDA_LOT_6N_BLOCS_1.md` à `_3.md` : les blocs (6n.4) ;
- `KALINDA_LOT_6N_BANC.md` : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider.

`WINDOWS` n'est pas récrit : la liste chaînée, les procédures de définition par variante, le calcul des régions visibles et le repeint par `PAINT_BEHIND` restent. Mais beaucoup de routines sont récrites entières (l'ordre, les fenêtres cachées, l'activation, la fermeture, la retaille) : elles sont données entières dans les blocs, l'en-tête compris. Les numéros de ligne se rapportent à l'état de ton commit. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6N.patch`. Il réunit les trois commits de la branche `lot6n` : le banc (qui se construit aussi sur le lot 6m, pour montrer l'avant), le lot, puis le guide des applications. `finder_code.adb` et `finder_code-lists.adb` sont en CRLF ; les autres fichiers touchés en LF.

**Les applications n'ont pas à être reconstruites** : dans `kalinda.ads`, seuls des commentaires changent. Le Bureau fait partie du système. L'entrée 43 de la table de `WINDOWS` est interne (pour le chargeur) et n'est pas dans l'interface.

## Méthode

Celle des lots précédents. Lecture de `WINDOWS` (`kalinda-windows-impl.adb`), de ses procédures de définition et de tous les appelants (le Bureau, `DIALOGS`, `MENUS`, le chargeur, Bonjour, l'Horloge, les accessoires). Puis un banc (`scripts/essai_fenetres.sh`) qui tient la place du Bureau, en sept scènes : les fenêtres cachées, l'ordre, les ports et la mémoire, les cadres, `CLOSE_WINDOW`, les glissements (le script agit à la souris de l'écran Xvfb par `xdotool`), et 300 opérations au hasard contre un modèle de la liste. Après chaque opération, le banc contrôle tout ce qui se voit : les activations reçues, l'allumage, `FRONT_WINDOW`, l'ordre de la liste, chaque région visible, `FIND_WINDOW`, et l'écran lui-même (le contenu, la barre de titre, le gris du bureau). Une scène de plus au banc du chargeur (les fenêtres cachées d'un programme rendues à sa fin), et un scénario de la régression, `fenetres`, où le Bureau rouvre un dossier déjà ouvert.

Joué sur le lot 6m, le banc échoue dans **les sept scènes** (50 échecs pour une graine), et la scène 7 jouée seule s'arrête, sur chacune de dix graines, avant la treizième opération. Puis la correction, les mutations (35, dont 34 vues), les bancs voisins et la régression complète.

Tes décisions sont appliquées : `SEND_BEHIND( W, NO_WINDOW )` met W derrière toutes ; `BRING_TO_FRONT` ne fait que l'ordre, comme sur le Macintosh, et le Bureau passe à `SELECT_WINDOW` ; une fenêtre cachée est ignorée partout ; `CLOSE_WINDOW` et `ROUND_CORNER` sont faits (pas `WINDOW_PIC` ni `GET_NEW_WINDOW`).

## 6n.1 Ce que la revue a trouvé

S : la scène du banc qui le montre (`KALINDA_LOT_6N_BANC.md`) ; C20 : la scène 20 du banc du chargeur ; X : le scénario `fenetres`.

| | Défaut | Avant | Depuis le lot 6n |
|---|---|---|---|
| 1 | **`HIDE_WINDOW` d'une fenêtre qui n'était pas devant la sortait de la liste** | la liste était recousue sans elle, mais la fenêtre gardait son lien : `SHOW_WINDOW` ne la remettait pas à sa place, et les enchaînements suivants perdaient des fenêtres. Cachée en tête, c'est la première visible de la liste, de n'importe quel programme, qui passait devant tout (S1, S2, S7) | la fenêtre reste à sa place ; `SHOW_WINDOW` la montre à cette place (Inside Macintosh I-283) |
| 2 | **`SEND_BEHIND` de la première fenêtre perdait des fenêtres**, et `SEND_BEHIND( W, NO_WINDOW )` ne faisait rien | la liste était recousue de travers (S2, S7) | la fenêtre est détachée puis rattachée derrière l'autre, ou au fond pour `NO_WINDOW` (décision) ; ce qu'elle découvre est repeint |
| 3 | **Les fenêtres cachées comptaient** | `FRONT_WINDOW` rendait une fenêtre cachée, `FIND_WINDOW` la touchait, et sa place était retirée de la région visible des fenêtres de derrière (S1, S2, S7) | ignorées partout (décision) ; `FRONT_WINDOW` est la première fenêtre **visible** du programme |
| 4 | **Les activations manquaient ou étaient en trop** | `HIDE_WINDOW` de la fenêtre active ne la désactivait pas et activait la mauvaise ; `SELECT_WINDOW` derrière des fenêtres cachées n'activait rien ; `SEND_BEHIND` de la fenêtre active ne changeait rien ; `CLOSE_WINDOW` et `DISPOSE_WINDOW` de la fenêtre active n'activaient pas la suivante ; une fenêtre créée cachée était activée ; `BRING_TO_FRONT` activait (S1, S2, S5, S7, X) | une seule règle : après une opération, si la première fenêtre visible du programme n'est plus celle qui était allumée, l'ancienne est éteinte et désactivée, la nouvelle allumée et activée (6n.2) ; `BRING_TO_FRONT` et `SHOW_HIDE` n'activent rien |
| 5 | **`CLOSE_WINDOW` ne faisait rien** | (S5) | la fenêtre est retirée de l'écran et de la liste, ses régions, son titre et son port sont rendus, sa fiche reste |
| 6 | **`DISPOSE_WINDOW` perdait de la mémoire et laissait un port faux** | le titre n'était jamais rendu (4256 octets perdus pour 20 fenêtres) ; détruire la fenêtre du port courant laissait un port détruit (S3) | `DISPOSE_WINDOW` = `CLOSE_WINDOW` puis la fiche ; si son port était courant, celui de la première fenêtre visible du programme (ou celui du gestionnaire) le devient |
| 7 | **Le stylo de la fenêtre restait en `SRC_XOR` après une retaille** | `STD_GROW_PROC` changeait le stylo du port des fenêtres sans le rendre (S6) | le stylo est gardé et rendu |
| 8 | **`GROW_WINDOW` ne suivait plus la souris après la borne** | la taille cumulait les déplacements bornés : la souris ramenée en deçà du maximum, la taille restait fausse (S6) | taille = taille de départ + (souris − `START_PT`), bornée par `SIZE_RECT` |
| 9 | **`SET_W_TITLE` écrasait la découpe du port courant** | il dessinait dans le port courant, qui pouvait être celui d'une autre fenêtre (S3) | il dessine dans le port du gestionnaire |
| 10 | **`FIND_WINDOW` changeait le port courant** | la procédure de définition `STD_HIT_PROC` faisait `SET_PORT` (S3) | aucun changement de port |
| 11 | **`SIZE_WINDOW` invalidait dans le port courant et ignorait `F_UPDATE`** | (S3) | dans le port de la fenêtre ; `F_UPDATE` faux n'ajoute rien à la mise à jour |
| 12 | **`GET_W_TITLE` levait `CONSTRAINT_ERROR`** | dès que la chaîne n'avait pas la longueur du titre (S3) | complété à blanc, ou coupé |
| 13 | **`HILITE_WINDOW( NO_WINDOW )` levait une exception** | le `renames` de la fiche précédait le test (S3) | ne fait rien |
| 14 | **`PIN_RECT` rendait un point sur le bord droit ou bas** | qui est dehors (S3) | le point rendu est dans le rectangle |
| 15 | **Les cadres simple et ombré étaient décalés** | le cadre était tracé sur le contenu, au lieu d'un point autour (S4) | le cadre suit la région de structure |
| 16 | **`ROUND_CORNER` n'existait pas** | le code 16 était pris pour une fenêtre document (S4) | `PROC_ID` 16 à 23 : coins ronds, barre de titre noire et titre en blanc quand la fenêtre est active, comme les accessoires du Macintosh |
| 17 | **Une fenêtre cachée était dessinée par `MOVE_WINDOW`**, et sa mise à jour décalée de travers | (S2, S7) | une fenêtre cachée est déplacée sans être dessinée ; la mise à jour suit le déplacement |
| 18 | **La fin d'un programme dépendait de `FRONT_WINDOW`** | `FERME_TOUT` du chargeur rendait les fenêtres du programme par `FRONT_WINDOW`, qui rendait aussi les cachées ; maintenant qu'il les ignore (défaut 3), elles seraient restées dans la liste après la fin du programme (C20, mutation N29) | une entrée interne de `WINDOWS` (43, `DISPOSE_TASK_WINDOWS`) rend toutes les fenêtres du programme, cachées comprises |
| 19 | **Une allocation pouvait corrompre une fiche** | voir la règle « blocs relogeables » plus bas | une poignée copiée avant tout appel qui peut allouer |
| 20 | **Un programme en arrière-plan allumait sa fenêtre** | trouvé par la régression, après les corrections 4 et 5 : dans le scénario `dossiers`, l'application d'essai, devant, détruit un dossier dont le Bureau ferme la fenêtre ; le Bureau allumait alors la fenêtre suivante, et deux fenêtres étaient allumées à l'écran. Avant le lot, `DISPOSE_WINDOW` n'activait rien, et le défaut ne se voyait pas par ce chemin (il était déjà dans `SELECT_WINDOW`) | `CHANGE_D_ACTIVE`, `SELECT_WINDOW` et `NEW_WINDOW` n'allument et n'activent que pour le programme au premier plan |
| 21 | Le Bureau | `BRING_TO_FRONT` d'une fenêtre déjà ouverte et avant une retaille : la fenêtre venait devant sans être activée (X) | `SELECT_WINDOW` |

**Les blocs relogeables.** Une fiche de fenêtre est un bloc relogeable : toute allocation (`NEW_RGN`, une région qui grandit dans `COPY_RGN`, `UNION_RGN`, `OPEN_RGN`…) peut la déplacer. Deux formes du même défaut étaient dans `WINDOWS` :
- un `renames FE.all.all.O` tenu à travers une allocation désigne l'ancienne place. Le calcul des coins ronds, qui alloue, l'a montré : **une erreur de segmentation dans `LOCALIZE`** ;
- un champ de fiche passé en `in out` (`UNION_RGN( T, W.all.all.O.UPDATE_RGN, W.all.all.O.UPDATE_RGN )`) est recopié, au retour, **à l'ancienne adresse**, et écrase ce qui s'y trouve désormais.

La règle depuis le lot 6n : dans une routine qui peut allouer, pas de `renames` de la fiche ; la poignée se copie dans une variable locale avant l'appel (`MAJ := W.all.all.O.UPDATE_RGN; UNION_RGN( T, MAJ, MAJ )`). Il en reste ailleurs dans `WINDOWS` (6n.8, point 7).

Ce qui est juste et ne change pas : la liste unique de toutes les fenêtres de tous les programmes ; `CALC_VIS_BEHIND`, `PAINT_BEHIND` et `CLIP_ABOVE` ; les mises à jour (`INVAL_*`, `VALID_*`, `BEGIN_UPDATE`, `END_UPDATE`, `CHECK_UPDATE`) ; `TRACK_GO_AWAY` ; `DRAG_GRAY_RGN` ; `DRAW_GROW_ICON` ; les fenêtres d'un programme qui passent devant avec lui (`INTERACTIVE_TSK_WINS_IN_FRONT`).

## 6n.2 Les règles depuis le lot 6n

**La liste** tient toutes les fenêtres, visibles ou cachées, de tous les programmes, de devant vers le fond. Une fenêtre cachée y garde sa place ; elle est ignorée par `FRONT_WINDOW`, `FIND_WINDOW` et le calcul des régions visibles.

**La fenêtre active** d'un programme est sa première fenêtre visible : elle est allumée (`HILITED`), les autres éteintes. **Seul le programme au premier plan a une fenêtre allumée** : en arrière-plan, ses fenêtres restent éteintes, et `INTERACTIVE_TSK_WINS_IN_FRONT` allume et active la première visible quand il revient devant. Après `NEW_WINDOW` (visible), `SELECT_WINDOW`, `HIDE_WINDOW`, `SHOW_WINDOW`, `SEND_BEHIND`, `CLOSE_WINDOW`, `DISPOSE_WINDOW` et `MOVE_WINDOW( …, FRONT => TRUE )`, si la première fenêtre visible n'est plus celle qui était allumée, l'ancienne est éteinte et reçoit une désactivation, la nouvelle est allumée et reçoit une activation (Inside Macintosh I-281 à I-286) si le programme est au premier plan. `BRING_TO_FRONT` et `SHOW_HIDE` ne font que l'ordre et l'affichage : après eux, la fenêtre allumée peut ne plus être la première ; le `SELECT_WINDOW` suivant éteint celle qui l'est.

**Cacher** (`HIDE_WINDOW`) la fenêtre active : la suivante visible du même programme passe juste devant elle, puis devient active. Ainsi `SHOW_WINDOW` remet la fenêtre à sa place, derrière.

**L'ordre** : `BRING_TO_FRONT` met devant toutes ; `SEND_BEHIND( W, B )` derrière B, et au fond si B est `NO_WINDOW` ; `NEW_WINDOW` devant, ou derrière `BEHIND`.

**Les ports** : `NEW_WINDOW` et `SELECT_WINDOW` rendent courant le port de la fenêtre (comme avant) ; `CLOSE_WINDOW` et `DISPOSE_WINDOW` de la fenêtre dont le port est courant y mettent celui de la première fenêtre visible du programme, sinon celui du gestionnaire ; aucune autre routine ne change le port courant. Le dessin des cadres et des titres se fait dans le port du gestionnaire.

**La fin d'un programme** : toutes ses fenêtres, cachées comprises, sont rendues.

## 6n.3 L'interface

| Routine | | |
|---|---|---|
| `NEW_WINDOW` | 1 | `PROC_ID` 16 à 23 : coins ronds ; derrière `BEHIND` ; une fenêtre cachée n'est pas activée |
| `CLOSE_WINDOW` | 3 | fait : retirée et rendue, sauf la fiche |
| `DISPOSE_WINDOW` | 4 | `CLOSE_WINDOW` puis la fiche ; l'argument n'est pas mis à `NO_WINDOW` |
| `GET_W_TITLE` | 6 | complété à blanc ou coupé |
| `SELECT_WINDOW`, `HIDE_WINDOW`, `SHOW_WINDOW` | 7 à 9 | 6n.2 |
| `SHOW_HIDE` | 10 | sans allumage ni activation |
| `BRING_TO_FRONT` | 12 | l'ordre seul |
| `SEND_BEHIND` | 13 | `NO_WINDOW` : au fond |
| `FRONT_WINDOW`, `FIND_WINDOW` | 14, 17 | les fenêtres visibles seules |
| `GROW_WINDOW` | 22 | la taille même inchangée (Inside Macintosh : 0) |
| `SIZE_WINDOW` | 23 | `F_UPDATE` respecté |
| `PIN_RECT` | | dans le rectangle |
| `DISPOSE_TASK_WINDOWS` | 43 | interne, pour le chargeur |

Les profils ne changent pas. `GET_NEW_WINDOW` (il n'y a pas de ressource `'WIND'`) et `SET_WINDOW_PIC` / `GET_WINDOW_PIC` ne sont pas faits.

## 6n.4 Les blocs

Dans `KALINDA_LOT_6N_BLOCS_1.md` (la table, les procédures de définition, les fonctions internes et `NEW_WINDOW`), `_2.md` (de `CLOSE_WINDOW` à `GROW_WINDOW`) et `_3.md` (de `SIZE_WINDOW` à la fin de `WINDOWS`, `FERME_TOUT`, le Bureau, `kalinda.ads`).

### Le banc, le scénario et le guide

Dans le patch, premier commit :
- `src/essais/banc_fenetres.ad[sb]`, `src/essais/essai_fenetres.adb`, `scripts/essai_fenetres.sh` : le banc (nouveau) ;
- `src/essais/eprouvette_corps.adb` : la commande `CACH` (deux fenêtres cachées) ; `src/essais/banc_chargeur.adb` : la scène 20 ; `scripts/essai_chargeur.sh` : 20 scènes ;
- `scripts/essai_x11.sh` : le scénario `fenetres` (43 scénarios) ;
- `.gitignore` : `essai_fenetres_x86_64_X11`.

Troisième commit : `doc/KALINDA_APPLICATIONS.md` gagne un paragraphe « Fenêtres » (la fenêtre active, `SELECT_WINDOW` et `BRING_TO_FRONT`, les fenêtres cachées, `CLOSE_WINDOW` et `DISPOSE_WINDOW`, `GROW_WINDOW`, les coins ronds, la fin du programme).

La suite : `KALINDA_LOT_6N_BANC.md`.
