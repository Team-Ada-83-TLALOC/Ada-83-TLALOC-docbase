# KALINDA — Lot 6m : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6M.md`.

## 6m.5 Le banc

`scripts/essai_evenements.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]` (par défaut 10, 2000, 1) construit le banc (`src/essais/essai_evenements.adb`, le corps dans `banc_evenements.adb`) et le lance une fois par graine sur un écran Xvfb (`:73`, ou `KALINDA_ECRAN`), comme le Bureau : il appelle `NOYAU.GO` et devient le programme au premier plan. Le banc ouvre deux fenêtres pour la scène de l'activation et n'en dessine rien d'autre.

| | Scène | Ce qui est contrôlé |
|---|---|---|
| 1 | La file | l'ordre ; le retrait au milieu par masque (`GET_OS_EVENT`), l'exploration (`OS_EVENT_AVAIL`, `EVENT_AVAIL`), `FLUSH_EVENTS` et son masque d'arrêt ; la valeur, l'heure croissante |
| 2 | La file pleine | 25 frappes : restent 6 à 25 ; des `MOUSE_MOVE` et `AUTO_KEY` mêlés aux frappes : c'est le plus ancien d'eux qui part ; une file sans eux : le plus ancien |
| 3 | Le bouton | rien de posté : `BUTTON`, `STILL_DOWN`, `WAIT_MOUSE_UP` faux ; un `MOUSE_DOWN` qui attend, retiré ; le `MOUSE_UP` qui attend, retiré par `WAIT_MOUSE_UP` ; le double clic ; un masque sans `MOUSE_UP` ; une file pleine de frappes après le `MOUSE_UP` |
| 4 | Les genres réservés | `POST_EVENT` de `NULL_EVENT`, des passages de plan, `UPDATE_EVENT`, `ACTIVATE_EVENT`, `START_EVENT`, `STOP_EVENT`, `OPEN_EVENT` : rien dans la file ; `DYN_EVENT` y entre |
| 5 | L'activation | deux fenêtres, `SELECT_WINDOW` : la désactivation de l'une puis l'activation de l'autre, `ACTIVATION` vrai dans la seconde seulement, et dans aucune frappe qui suit ; `EVENT_AVAIL` la voit sans la retirer |
| 6 | Le masque | `SET_EVENT_MASK` filtre ce qui est posté (et non ce qui est lu) ; `KEY_UP` ; la souris masquée : le bouton suivi quand même |
| 7 | Au hasard | `POST_EVENT`, `GET_OS_EVENT`, `OS_EVENT_AVAIL`, `FLUSH_EVENTS`, `SET_EVENT_MASK`, `BUTTON`, `STILL_DOWN`, `WAIT_MOUSE_UP`, contre un modèle de la file à 20 places et du bouton ; arrêt au premier écart |
| 8 | Le pilote X11 | le banc écrit `ACTION N`, le script le lit et agit par `xdotool` : Commande-Q (`ALT`), Majuscule-A, `b` seul (aucune touche, pas d'`ACTIVATION`), `a` tenu (`GET_KEYS`, code 38), Commande-clic (`MODIF`, la globale que lisent `DRAG_WINDOW` et `TE_KEY`, `BUTTON` pendant le clic), relâché (`WAIT_MOUSE_UP`) |
| 9 | `MENU_KEY` | une barre de deux menus (« Un » : Alpha/A, Beta, Gamma/G ; « Deux » : Delta/D, un trait, Epsilon/E, Zeta/Z) : A, a, g, D, e, z, et Q qui n'est nulle part |

Le banc n'affiche que les dix premiers échecs d'une scène et leur compte.

### Avant et après

« Lot 6l » : le même banc joué sur ton commit (le banc seul appliqué), graine 1. Les deux autres graines jouées donnent les mêmes comptes.

| | Scène | Lot 6l | Les échecs |
|---|---|---|---|
| 1 | La file | bien |  |
| 2 | La file pleine | **2 échecs** | 25 FRAPPES : KEY\_DOWN 1 AU LIEU DE KEY\_DOWN 6<br>UN AUTO\_KEY EN TETE PUIS 21 FRAPPES : KEY\_DOWN 1 AU LIEU DE KEY\_DOWN 2 |
| 3 | Le bouton | **9 échecs** | RIEN DE POSTE, BOUTON RELACHE : STILL\_DOWN VRAI (UNE BOUCLE DE GLISSEMENT NE FINIRAIT PAS)<br>RIEN DE POSTE, BOUTON RELACHE : WAIT\_MOUSE\_UP VRAI<br>APRES UN MOUSE\_DOWN : BUTTON FAUX<br>LE MOUSE\_DOWN ATTEND ENCORE : STILL\_DOWN VRAI<br>DOUBLE CLIC, BOUTON DE NOUVEAU ENFONCE : BUTTON FAUX<br>MASQUE SANS MOUSE\_UP, BOUTON RELACHE : STILL\_DOWN VRAI<br>MASQUE SANS MOUSE\_UP, BOUTON RELACHE : WAIT\_MOUSE\_UP VRAI<br>FILE PLEINE DE FRAPPES : LE MOUSE\_UP EST PERDU<br>FILE PLEINE DE FRAPPES, BOUTON RELACHE : STILL\_DOWN VRAI |
| 4 | Les genres réservés | **7 échecs** | POST\_EVENT( EN\_ARRIERE\_PLAN ) : LA FILE PORTE EN\_ARRIERE\_PLAN 7<br>POST\_EVENT( EN\_AVANT\_PLAN ) : LA FILE PORTE EN\_AVANT\_PLAN 7<br>POST\_EVENT( UPDATE\_EVENT ) : LA FILE PORTE UPDATE\_EVENT 7<br>POST\_EVENT( ACTIVATE\_EVENT ) : LA FILE PORTE ACTIVATE\_EVENT 7<br>POST\_EVENT( START\_EVENT ) : LA FILE PORTE START\_EVENT 7<br>POST\_EVENT( STOP\_EVENT ) : LA FILE PORTE STOP\_EVENT 7<br>POST\_EVENT( OPEN\_EVENT ) : LA FILE PORTE OPEN\_EVENT 7 |
| 5 | L'activation | **1 échec** | LA FRAPPE APRES L'ACTIVATION PORTE LE BIT ACTIVATION |
| 6 | Le masque | **1 échec** | LE MOUSE\_DOWN MASQUE : BUTTON FAUX |
| 7 | Au hasard | **1 échec** | OPERATION 21 : WAIT\_MOUSE\_UP TRUE |
| 8 | Le pilote X11 | **8 échecs** | COMMANDE-Q : 'q', CTRL FALSE, ALT FALSE, MAJUSCULE FALSE (LA TOUCHE COMMANDE EST ALT)<br>MAJUSCULE-A : 'A', CTRL FALSE, ALT FALSE, MAJUSCULE FALSE<br>B SEUL : LE BIT ACTIVATION<br>A TENU : GET\_KEYS NE MONTRE PAS LA TOUCHE 38<br>COMMANDE-CLIC : CTRL FALSE, ALT FALSE, MAJUSCULE FALSE<br>COMMANDE-CLIC : LA GLOBALE QUE LISENT DRAG\_WINDOW ET TE\_KEY N'A PAS ALT<br>COMMANDE-CLIC, BOUTON TENU : BUTTON FAUX<br>BOUTON RELACHE : WAIT\_MOUSE\_UP VRAI |
| 9 | `MENU_KEY` | **6 échecs** | MENU\_KEY( 'A' ) : ( 3, 2 ) AU LIEU DE ( 3, 1 )<br>MENU\_KEY( 'g' ) : ( 0, 8 ) AU LIEU DE ( 3, 3 )<br>MENU\_KEY( 'D' ) : ( 4, 5 ) AU LIEU DE ( 4, 1 )<br>MENU\_KEY( 'e' ) : ( 0, 8 ) AU LIEU DE ( 4, 3 )<br>MENU\_KEY( 'z' ) : ( 0, 8 ) AU LIEU DE ( 4, 4 )<br>MENU\_KEY( 'Q' ) : ( 0, 8 ) AU LIEU DE ( 0, 0 ) |

Soit 8 scènes sur 9 en échec, 35 échecs.

Depuis le lot 6m : **0 échec sur 10 graines de 2000 opérations**.

### La scène 19 du banc du chargeur

Le banc du chargeur (`scripts/essai_chargeur.sh`, qui tient la place du Bureau et lance les éprouvettes) gagne une scène : le masque est propre à chaque programme. L'éprouvette reçoit la commande `MASQ` : elle pose `SET_EVENT_MASK( EVERY_EVENT - KEY_DOWN - KEY_UP - AUTO_KEY )` et reste en cours, au premier plan. Le banc poste une frappe et regarde si elle entre dans la file :
- l'éprouvette devant : non (son masque) ;
- après `SET_EVENT_MASK( EVERY_EVENT )` du banc, qui est le Bureau, l'éprouvette toujours devant : **non** ;
- le banc ramené au premier plan : oui ; après la fin de l'éprouvette : oui.

Sur le lot 6l :
```
  ECHEC L'EPROUVETTE DEVANT, APRES SET_EVENT_MASK( EVERY_EVENT ) DU BUREAU : LA FRAPPE EST POSTEE
```
Le masque était commun : celui du Bureau remplaçait celui de l'éprouvette.

Les dix-neuf scènes passent sur le lot 6m.

### Le scénario `commandes`

Un scénario de plus dans `scripts/essai_x11.sh` (42 en tout) : le disque est inséré et ouvert, puis Commande-N, un clic dans le vide et un clic sur le nouveau dossier, Commande-I, Commande-W et Commande-A. Les captures sont sur la planche `KALINDA_LOT_6M.png` : sur le lot 6l, rien ne se passe ; sur le lot 6m, chaque commande fait ce que dit son menu.

### Les bancs voisins

Joués sur le lot 6m : `essai_texte.sh` (10 graines de 600 opérations), `essai_trace.sh` (6 graines de 1000), `essai_polices.sh` (3 graines de 400), `essai_ressources.sh` (6 graines de 600), `essai_fichiers.sh` (6 graines de 600), `essai_regions.sh`, `essai_chargeur.sh` (les 19 scènes) : **aucun échec**.

Le banc de `TEXT_EDIT` (lot 6e) appelait `TE_CLICK` avec une boucle de suivi (`SET_CLICK_LOOP`) sans avoir enfoncé le bouton. Sur le lot 6l, `WAIT_MOUSE_UP` rendait vrai tant qu'aucun `MOUSE_UP` n'attendait, et la boucle était appelée. Sur le lot 6m, il regarde le bouton, qui est relâché : `TE_CLICK` s'arrête au premier tour, comme sur un Macintosh, et le banc échouait (« `CLICK_LOOP` appelée 0 fois »). Il poste maintenant un `MOUSE_DOWN` et le retire avant le suivi, comme après un vrai clic.

## 6m.6 Les mutations

`mutations6m.py` fausse le lot d'une façon à la fois, dans une copie du dépôt, et rejoue le banc (deux graines de 300 opérations ; la scène 19 du chargeur pour la mutation qui demande deux programmes). Elles portent sur `EVENTS`, le pilote clavier X11 et `MENU_KEY` ; plusieurs remettent le défaut d'avant (« comme avant »).

| Mutation | Vue | Premier échec par scène |
|---|---|---|
| M1 ETAT\_DES\_MODIFICATIONS : aucune touche | oui | S8 : COMMANDE-Q : 'q', CTRL FALSE, ALT FALSE, MAJUSCULE FALSE (LA TOUCHE COMMANDE EST ALT) |
| M2 X11 : KEYBOARD\_MODIFIERS ne lit pas le pilote | oui | S8 : COMMANDE-Q : 'q', CTRL FALSE, ALT FALSE, MAJUSCULE FALSE (LA TOUCHE COMMANDE EST ALT) |
| M3 ACTIVATION : pas pose dans l'activation | oui | S5 : SELECT\_WINDOW( UN ) : PUIS L'ACTIVATION DE UN<br>ACTIVATE\_EVENT 0 ACTIVATION FALSE |
| M4 ACTIVATION : pose dans la desactivation | oui | S5 : SELECT\_WINDOW( UN ) : D'ABORD LA DESACTIVATION DE DEUX<br>ACTIVATE\_EVENT 0 ACTIVATION TRUE |
| M5 ACTIVATION : reste dans la globale (comme avant) | **non** |  |
| M6 POST\_EVENT : la globale des modifications n'est plus tenue | oui | S8 : COMMANDE-CLIC : LA GLOBALE QUE LISENT DRAG\_WINDOW ET TE\_KEY N'A PAS ALT |
| M7 BOUTON : le MOUSE\_DOWN ne l'enfonce pas | oui | S3 : APRES UN MOUSE\_DOWN : BUTTON FAUX<br>S7 : OPERATION 47 : BUTTON FALSE<br>S8 : COMMANDE-CLIC, BOUTON TENU : BUTTON FAUX |
| M8 BOUTON : le MOUSE\_UP ne le relache pas | oui | S3 : RIEN DE POSTE : BUTTON VRAI<br>S6 : LE MOUSE\_UP MASQUE : BUTTON VRAI<br>S7 : OPERATION 127 : BUTTON TRUE |
| M9 BOUTON : suivi seulement si l'evenement est poste | oui | S6 : LE MOUSE\_DOWN MASQUE : BUTTON FAUX |
| M10 POST\_EVENT : tous les genres entrent dans la file | oui | S4 : POST\_EVENT( EN\_ARRIERE\_PLAN ) : LA FILE PORTE EN\_ARRIERE\_PLAN 7<br>S7 : OPERATION 63, GET\_OS\_EVENT : AUTO\_KEY 1012 AU LIEU DE AUTO\_KEY 1010 |
| M11 POST\_EVENT : DYN\_EVENT refuse | oui | S1 : APRES FLUSH\_EVENTS ARRETE PAR DYN\_EVENT, 1 : NULL\_EVENT 0 AU LIEU DE DYN\_EVENT 5<br>S6 : MASQUE MOUSE\_DOWN ET DYN\_EVENT, 2 : NULL\_EVENT 0 AU LIEU DE DYN\_EVENT 4<br>S7 : OPERATION 16, OS\_EVENT\_AVAIL : MOUSE\_DOWN 1003 AU LIEU DE DYN\_EVENT 1002 |
| M12 POST\_EVENT : le masque n'est pas regarde | oui | S6 : MASQUE MOUSE\_DOWN ET DYN\_EVENT, 1 : KEY\_DOWN 1 AU LIEU DE MOUSE\_DOWN 2<br>S7 : OPERATION 63, GET\_OS\_EVENT : AUTO\_KEY 1012 AU LIEU DE AUTO\_KEY 1010 |
| M13 MASQUE\_POUR : souris et clavier filtres par le programme qui poste | oui (chargeur, scène 19) | S19 : L'EPROUVETTE DEVANT, SON MASQUE SANS LE CLAVIER : LA FRAPPE EST POSTEE |
| M14 MASQUE\_DE : toujours le masque par defaut | oui | S6 : MASQUE MOUSE\_DOWN ET DYN\_EVENT, 1 : KEY\_DOWN 1 AU LIEU DE MOUSE\_DOWN 2<br>S7 : OPERATION 109, OS\_EVENT\_AVAIL : NULL\_EVENT 0 AU LIEU DE KEY\_UP 1056<br>S8 : A RELACHE : PAS DE KEY\_UP EN DIX SECONDES |
| M15 SET\_EVENT\_MASK : sans effet | oui | S1 : OS\_EVENT\_AVAIL( EVERY\_EVENT ) : NULL\_EVENT 0 AU LIEU DE KEY\_DOWN 1<br>S2 : 25 FRAPPES : NULL\_EVENT 0 AU LIEU DE KEY\_DOWN 6<br>S3 : LE MOUSE\_DOWN ATTEND ENCORE : STILL\_DOWN VRAI |
| M16 FILE PLEINE : rien n'est recycle | oui | S2 : UN MOUSE\_MOVE AU MILIEU : KEY\_DOWN 2 AU LIEU DE KEY\_DOWN 1<br>S7 : OPERATION 81, OS\_EVENT\_AVAIL : KEY\_DOWN 1017 AU LIEU DE DYN\_EVENT 1016 |
| M17 FILE PLEINE : le nouveau est perdu (comme avant) | oui | S2 : 25 FRAPPES : KEY\_DOWN 1 AU LIEU DE KEY\_DOWN 6<br>S3 : FILE PLEINE DE FRAPPES : LE MOUSE\_UP EST PERDU<br>S7 : OPERATION 275, GET\_OS\_EVENT : KEY\_UP 1090 AU LIEU DE MOUSE\_DOWN 1103 |
| M18 FILE PLEINE : la fin de file n'est pas corrigee | oui | S7 : OPERATION 275, GET\_OS\_EVENT : MOUSE\_DOWN 1109 AU LIEU DE MOUSE\_DOWN 1103 |
| M19 STILL\_DOWN : le bouton n'est pas regarde (comme avant) | oui | S3 : RIEN DE POSTE, BOUTON RELACHE : STILL\_DOWN VRAI (UNE BOUCLE DE GLISSEMENT NE FINIRAIT PAS)<br>S7 : OPERATION 154 : STILL\_DOWN TRUE |
| M20 STILL\_DOWN : un MOUSE\_DOWN en attente ne compte pas | oui | S3 : LE MOUSE\_DOWN ATTEND ENCORE : STILL\_DOWN VRAI<br>S7 : OPERATION 35 : WAIT\_MOUSE\_UP TRUE |
| M21 WAIT\_MOUSE\_UP : le MOUSE\_UP n'est pas retire | oui | S3 : WAIT\_MOUSE\_UP N'A PAS RETIRE LE MOUSE\_UP : MOUSE\_UP 2<br>S7 : OPERATION 39, OS\_EVENT\_AVAIL : MOUSE\_UP 1004 AU LIEU DE MOUSE\_DOWN 1005<br>S8 : BOUTON RELACHE : WAIT\_MOUSE\_UP N'A PAS RETIRE LE MOUSE\_UP |
| M22 GET\_KEYS : le pilote n'est pas lu | oui | S8 : A TENU : GET\_KEYS NE MONTRE PAS LA TOUCHE 38 |
| M23 X11 : KEYBOARD\_PERIPHERAL pas note a l'ouverture | oui | S8 : A TENU : GET\_KEYS NE MONTRE PAS LA TOUCHE 38 |
| M24 MENU\_KEY : sensible a la casse (comme avant) | oui | S9 : MENU\_KEY( 'g' ) : ( 0, 0 ) AU LIEU DE ( 3, 3 ) |
| M25 MENU\_KEY : les lignes comptees d'un menu a l'autre (comme avant) | oui | S9 : MENU\_KEY( 'A' ) : ( 3, 2 ) AU LIEU DE ( 3, 1 ) |
| M26 MENU\_KEY : rien trouve rend le compte des lignes | oui | S9 : MENU\_KEY( 'Q' ) : ( 0, 4 ) AU LIEU DE ( 0, 0 ) |
| M27 CAPITALE : sans effet | oui | S9 : MENU\_KEY( 'g' ) : ( 0, 0 ) AU LIEU DE ( 3, 3 ) |

**26 mutations sur 27 sont vues.**

**M5 n'est pas vue, et ne peut guère l'être.** Elle remet le défaut d'avant pour la seule globale : `GLOBALES.CUR_MODIFIERS( ACTIVATION )` reste vrai après une activation. Mais les événements prennent maintenant l'état des touches au pilote, pas dans la globale, et `POST_EVENT` récrit la globale au postage suivant ; ceux qui la lisent (`DRAG_WINDOW`, `TE_KEY`) n'en regardent que `ALT` et `MAJUSCULE`. Le bit resterait vrai, sans effet, jusqu'à la frappe ou au mouvement suivant.

**M9 n'était pas vue** par la première version du banc : la scène 6 masquait le `MOUSE_UP`, jamais le `MOUSE_DOWN`. La règle (« un `MOUSE_DOWN` enfonce le bouton, que le masque le laisse entrer ou non ») n'était donc contrôlée qu'à moitié. Le banc poste maintenant aussi un `MOUSE_DOWN` puis un `MOUSE_UP` sous un masque sans la souris ; la ligne de M9 ci-dessus vient de ce banc, comme les tableaux de 6m.5 (rejoués sur les deux lots).

**M18** (la fin de la file n'est pas corrigée quand l'événement recyclé est le dernier) n'est vue que par le hasard, sur une graine de deux : il faut que la file soit pleine et que le plus récent soit le seul `MOUSE_MOVE` ou `AUTO_KEY`. Sur les dix graines de 2000 opérations, elle le serait plus souvent ; je ne l'ai pas ajoutée aux scènes fixes.

M2 (le pilote X11 ne donne aucune touche) ne se construisait pas dans sa première écriture (`CTRL` et `ACTIVATION` ne sont pas visibles dans le pilote sans `EVENTS.`) ; qualifiée, elle est vue comme M1.

## 6m.7 La régression

Sur le lot 6m : les **42 scénarios** à l'écran (`tout.sh`) restent vivants ou finissent sur le code 0 (`arret`, `barres`, `refus`), leurs volumes et fichiers de ressources sont cohérents ; les six persistances et le catalogue (64 puis 11 contrôles) passent. Aucune exception dans les consoles, hors celle que Bonjour déclenche exprès sur la touche E (`application`, `multiprogramme`).

**Les captures** : les 361 captures des 42 scénarios, comparées point à point à celles de ton commit avec le banc seul (`/tmp/base6m`, sa propre régression ; `compare6m.sh`). 47 diffèrent :
- 29 par le cadran de l'Horloge (`accessoires`, `barres`, `multiprogramme`) ;
- 14 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`) : les dates et heures, et la taille du fichier d'une application, qui contient le chemin de sa bibliothèque sur l'hôte ;
- 1 par le trait d'insertion (`fichiers`, le nom tapé) ;
- **4 par le lot : le scénario `commandes`** (Commande-N, I, W, A), où rien ne se passait (la planche).

Aucun autre écran ne change : les scénarios qui glissent une fenêtre, une icône, un ascenseur ou un menu le font avec de vrais clics, dont le `MOUSE_UP` arrivait déjà ; ils montrent que le bouton suivi et les nouveaux `STILL_DOWN` et `WAIT_MOUSE_UP` ne cassent aucun glissement.

## 6m.8 Points à valider

1. **`GET_MOUSE` rend des coordonnées globales.** Inside Macintosh les veut locales au port courant ; tous les appelants de KALINDA (le Bureau, `TRACK_BOX`, `DRAG_GRAY_RGN`, `TE_CLICK`, Standard File…) comptent sur le global et convertissent eux-mêmes. Je l'ai laissé et documenté ; le changer toucherait tous ces appelants.
2. **`GET_KEYS` rend les codes de touche X11** (décision). Une application qui teste une touche par `GET_KEYS` dépend donc du clavier de l'hôte ; `VALUE / 256` d'une frappe donne le même code, ce qui permet de l'apprendre à l'usage. La cible à tampon d'image n'a pas de clavier : `GET_KEYS` y rend une carte vide.
3. **`MENU_KEY` est corrigé hors de la revue de `EVENTS`**, parce que le défaut restait caché tant que les touches de modification n'arrivaient pas. Ce qui reste pour la revue de `MENUS` : `MENU_KEY` ne regarde pas si l'article ou le menu est désactivé (le Macintosh, si), et le numéro de menu rendu est la place du menu dans la barre, alors que le Macintosh rend son ID. C'est ce qu'attend le Bureau, qui passe le résultat de `MENU_KEY` et celui de `MENU_SELECT` à la même routine (`EXEC_COMMANDE`) ; la revue de `MENUS` dira lequel suivre.
4. **Le masque de `DYN_EVENT` est celui du programme qui le poste.** `DYN_EVENT` est propre à KALINDA ; un programme qui le poste pour un autre devrait-il passer par le masque du destinataire ? Personne ne le fait aujourd'hui.
5. **Les globales du système** (`kalinda-noyau-impl.adb`) prennent `EVERY_EVENT` pour masque, et non le masque par défaut (sans `KEY_UP`) : elles sont élaborées avant `EVENTS`, et ne servent qu'avant le lancement du Bureau. Si une tâche du système devait un jour lire des événements à son compte, il faudrait y revenir.
6. **Le double clic** reste à la charge de l'application, comme sur le Macintosh (`GET_DBL_TIME`, 0,3 s ici, et la distance) ; `EVENTS` ne le marque pas.
7. **`STILL_DOWN` et `WAIT_MOUSE_UP` attendent un bouton enfoncé** : une application qui suit un clic qu'elle a simulé elle-même (`POST_EVENT( MOUSE_DOWN … )` puis une boucle de glissement) doit avoir posté ce `MOUSE_DOWN`, comme le fait maintenant le banc de `TEXT_EDIT` (6m.5).

Restent ouverts : les points du lot 6l (6l.8), les points 2 et 5 à 8 du lot 6k (6k.9), les neuf du lot 6j (6j.14).

## Outils

`outils_claude_6n.tar.gz` : les outils de la session, dont `fix6m_banc.py` et `fix6m.py` (le banc et le lot, rejouables depuis ton commit `f8564f0`), `ev6m/` (le banc écrit en blancs et son script), `mutations6m.py`, `regression_base6m.sh`, `compare6m.sh`, `enchaine6m.sh`, `planche6m.sh`, `doc6m.sh` et les modèles des deux textes.
