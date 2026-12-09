# KALINDA — Lot 6n : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6N.md`.

## 6n.5 Le banc

`scripts/essai_fenetres.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]` (par défaut 10, 300, 1, et 0 pour toutes les scènes) construit le banc (`src/essais/essai_fenetres.adb`, le corps dans `banc_fenetres.adb`) et le lance une fois par graine sur un écran Xvfb (`:72`, ou `KALINDA_ECRAN`). Comme le Bureau, il appelle `NOYAU.GO` et devient le programme au premier plan, avec sa barre des menus. Le pointeur est rangé dans un coin de l'écran, pour ne pas fausser la lecture des points.

Le banc tient un **modèle** de ses fenêtres : leur ordre, laquelle est visible, laquelle est allumée, leurs rectangles. Après chaque opération, `CONTROLE` compare le système au modèle :
- les activations et désactivations reçues (par `GET_NEXT_EVENT`, dans l'ordre) ;
- `HILITED` de chaque fenêtre, `FRONT_WINDOW`, l'ordre de la liste (par `NEXT_OF` à partir de la première) ;
- la région visible de chaque fenêtre, comparée par `EQUAL_RGN` à celle que le modèle calcule ;
- `FIND_WINDOW` en des points choisis (titre, contenu, case de fermeture, bureau) ;
- l'écran par `GET_PIXEL` : le contenu de chaque fenêtre est peint en noir lors de ses mises à jour, la barre de titre d'une fenêtre active a ses rayures et sa rangée blanche, le bureau son gris en damier.

| | Scène | Ce qui est contrôlé |
|---|---|---|
| 1 | Les fenêtres cachées | quatre fenêtres ; cacher celle du milieu, la montrer ; cacher l'active (la suivante passe devant elle) ; `SELECT_WINDOW` devant des fenêtres cachées ; montrer, cacher, détruire une cachée |
| 2 | L'ordre | `NEW_WINDOW` derrière une autre ; `SEND_BEHIND` derrière une fenêtre, au fond (`NO_WINDOW`), derrière elle-même, derrière une cachée ; `BRING_TO_FRONT` sans activation ; `SELECT_WINDOW` ; `MOVE_WINDOW` devant, et d'une cachée (aucune mise à jour pour les autres) ; `SIZE_WINDOW` plus petite et plus grande |
| 3 | Les ports, la découpe, le stylo, le titre, `PIN_RECT`, la mémoire | le port courant et sa découpe après `SET_W_TITLE`, `FIND_WINDOW`, `DISPOSE_WINDOW` ; `SIZE_WINDOW` d'une fenêtre avec le port d'une autre, assez grande pour que les invalidations s'y voient : la taille des deux ports, aucune mise à jour pour l'autre ; `GET_W_TITLE` dans des chaînes de toutes longueurs ; `HILITE_WINDOW( NO_WINDOW )` ; `PIN_RECT` aux bords ; `SIZE_WINDOW` sans mise à jour ; 20 fenêtres créées et détruites : la mémoire libre revient |
| 4 | Les cadres | une fenêtre de chaque variante (document, alerte, simple, ombrée, coins ronds) : chaque bord de la région de structure est tracé, les coins ronds sont hors de la structure, gris à l'écran et hors de `FIND_WINDOW` ; la barre noire d'une fenêtre ronde active |
| 5 | `CLOSE_WINDOW` | fermer l'active (la suivante est activée), une fenêtre de derrière, la même deux fois ; puis `DISPOSE_WINDOW` des fiches |
| 6 | Les glissements | le banc écrit `ACTION N`, le script agit par `xdotool` : `GROW_WINDOW` en tirant au-delà du maximum puis en revenant (la taille suit la souris), le stylo de la fenêtre après la retaille ; `DRAG_WINDOW` de 50 points ; `TRACK_GO_AWAY` relâché dedans puis dehors |
| 7 | Au hasard | 300 opérations (créer devant ou derrière, visible ou non, détruire, fermer, cacher, montrer, choisir, avancer, reculer, déplacer, retailler) contre le modèle ; arrêt au premier écart |

Le banc n'affiche que les dix premiers échecs d'une scène et leur compte. Une scène qui échoue laisse des fenêtres : la scène suivante commence par détruire celles qui restent.

### Avant et après

« Lot 6m » : le même banc joué sur ton commit (le banc seul appliqué), graine 1. Les deux autres graines jouées donnent les mêmes comptes, à un échec près dans la scène 5 (sur la graine 1 seule, un point de l'écran n'est pas le gris du bureau quand F1 est créée).

| | Scène | Lot 6m | Les échecs |
|---|---|---|---|
| 1 | Les fenêtres cachées | **9 échecs** | F2 (AU MILIEU) CACHEE : LA LISTE : APRES F3, F1 AU LIEU DE F2<br>F2 MONTREE (A SA PLACE) : LA LISTE : APRES F3, F1 AU LIEU DE F2<br>F4 (ACTIVE) CACHEE : F3 PASSE DEVANT : ACTIVATIONS : ACTIVATION DE F3 AU LIEU DE DESACTIVATION DE F4 PUIS ACTIVATION DE F3<br>F3 (ACTIVE) CACHEE : F2 PASSE DEVANT : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE DESACTIVATION DE F3 PUIS ACTIVATION DE F2<br>SELECT\_WINDOW( F1 ), F3 ET F4 CACHEES : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F2 PUIS ACTIVATION DE F1<br>F4 MONTREE (DERRIERE F1 ET F2) : LA LISTE : APRES F1, F3 AU LIEU DE F2<br>F1 (ACTIVE) CACHEE : ACTIVATIONS : ACTIVATION DE F4 AU LIEU DE DESACTIVATION DE F1 PUIS ACTIVATION DE F2<br>F3 MONTREE : F2 HILITED FALSE (LA FENETRE ACTIVE EST F2)<br>EXCEPTION DANS LA SCENE |
| 2 | L'ordre | **15 échecs** | SEND\_BEHIND( F3 (ACTIVE), F1 ) : F2 HILITED FALSE (LA FENETRE ACTIVE EST F2)<br>SEND\_BEHIND( F2 (ACTIVE), NO\_WINDOW ) : AU FOND : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F2 PUIS ACTIVATION DE F4<br>SEND\_BEHIND( F4, F4 ) : RIEN : F4 HILITED FALSE (LA FENETRE ACTIVE EST F4)<br>SEND\_BEHIND( F1, F3 ) : F4 HILITED FALSE (LA FENETRE ACTIVE EST F4)<br>BRING\_TO\_FRONT( F2 ) : NI ALLUMAGE NI ACTIVATION (F2 EST LA PREMIERE VISIBLE, F4 RESTE ALLUMEE) : F4 HILITED FALSE (LA FENETRE ACTIVE EST F4)<br>SELECT\_WINDOW( F3 ) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F4 PUIS ACTIVATION DE F3<br>F4 CACHEE : LA LISTE : APRES F3, AUCUNE AU LIEU DE F2<br>SEND\_BEHIND( F3 (ACTIVE), F4 (CACHEE) ) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F3 PUIS ACTIVATION DE F2<br>MOVE\_WINDOW( F1, DEVANT ) : ACTIVATIONS : DESACTIVATION DE F3 PUIS ACTIVATION DE F1 AU LIEU DE DESACTIVATION DE F2 PUIS ACTIVATION DE F1<br>MOVE\_WINDOW( F4 (CACHEE) ) : 1 MISE(S) A JOUR (SA PLACE A ETE BLANCHIE ET REPEINTE) |
| 3 | Les ports, la mémoire | **9 échecs** | SET\_W\_TITLE : LA DECOUPE DU PORT COURANT (UNE AUTRE FENETRE) A CHANGE<br>GET\_W\_TITLE DANS UNE CHAINE QUI N'A PAS LA LONGUEUR DU TITRE : EXCEPTION<br>FIND\_WINDOW SUR UNE ALERTE : LE PORT COURANT EST DEVENU CELUI DE L'ALERTE<br>HILITE\_WINDOW( NO\_WINDOW ) : EXCEPTION<br>PIN\_RECT( (10,10)-(20,20), (20,25) ) : (20,19) AU LIEU DE (19,19)<br>SIZE\_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : UNE MISE A JOUR POUR L'AUTRE, QUI N'A PAS BOUGE<br>SIZE\_WINDOW( F2, F\_UPDATE => FALSE ) : UNE MISE A JOUR POUR F2<br>DISPOSE\_WINDOW DE LA FENETRE DU PORT COURANT (DERRIERE) : LE PORT N'EST PAS CELUI DE LA FENETRE DE DEVANT<br>20 FENETRES CREEES ET DETRUITES : 4256 OCTETS PERDUS |
| 4 | Les cadres | **10 échecs** | SIMPLE : LE BORD HAUT DE LA STRUCTURE (160,329) N'EST PAS TRACE<br>SIMPLE : LE BORD GAUCHE DE LA STRUCTURE (39,400) N'EST PAS TRACE<br>SIMPLE : LE BORD BAS DE LA STRUCTURE (160,470) N'EST PAS TRACE<br>SIMPLE : LE BORD DROIT DE LA STRUCTURE (280,400) N'EST PAS TRACE<br>OMBRE : LE BORD HAUT DE LA STRUCTURE (480,329) N'EST PAS TRACE<br>OMBRE : LE BORD GAUCHE DE LA STRUCTURE (359,400) N'EST PAS TRACE<br>RONDE : LE COIN (679,311) EST DANS LA STRUCTURE (LES COINS NE SONT PAS RONDS)<br>RONDE : LE COIN (679,311) N'EST PAS LE GRIS DU BUREAU<br>RONDE : LA BARRE DE TITRE DE LA FENETRE ACTIVE N'EST PAS NOIRE<br>RONDE : FIND\_WINDOW AU COIN (679,311) REND LA FENETRE |
| 5 | `CLOSE_WINDOW` | **4 échecs** | NOUVELLE F1 : L'ECRAN EN (324,135) : PAS LE GRIS DU BUREAU<br>F3 (ACTIVE) FERMEE : ACTIVATIONS : RIEN AU LIEU DE ACTIVATION DE F2<br>F1 (DERRIERE) FERMEE : F2 HILITED FALSE (LA FENETRE ACTIVE EST F2)<br>F1 FERMEE DEUX FOIS : F2 HILITED FALSE (LA FENETRE ACTIVE EST F2) |
| 6 | Les glissements | **2 échecs** | GROW\_WINDOW, LA SOURIS AU-DELA DU MAXIMUM PUIS RAMENEE : (100,80) AU LIEU DE (238,158) (LA TAILLE NE SUIT PLUS LA SOURIS)<br>GROW\_WINDOW : LE STYLO DE LA FENETRE A CHANGE |
| 7 | Au hasard | **1 échec** | OPERATION 1 (NEW\_WINDOW F1 DERRIERE AUCUNE VISIBLE TRUE) : L'ECRAN EN (543,268) : PAS LE GRIS DU BUREAU |

Soit 7 scènes sur 7 en échec, 50 échecs.

La scène 7 seule, sur dix graines, sur le lot 6m : **10 graines sur 10 en échec**, aux opérations 5, 2, 1, 2, 4, 1, 10, 12, 1, 7 (sur une graine, la destruction des fenêtres à la fin lève en plus une exception) :
```
OPERATION 5 (CLOSE_WINDOW F1) : FRONT_WINDOW REND F99 AU LIEU DE AUCUNE
OPERATION 2 (HIDE_WINDOW F1) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F1
OPERATION 1 (NEW_WINDOW F1 DERRIERE AUCUNE VISIBLE FALSE) : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE RIEN
OPERATION 2 (NEW_WINDOW F2 DERRIERE AUCUNE VISIBLE FALSE) : ACTIVATIONS : DESACTIVATION DE F1 PUIS ACTIVATION DE F2 AU LIEU DE RIEN
OPERATION 4 (HIDE_WINDOW F1) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F1
OPERATION 1 (NEW_WINDOW F1 DERRIERE AUCUNE VISIBLE FALSE) : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE RIEN
OPERATION 10 (HIDE_WINDOW F2) : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE DESACTIVATION DE F2 PUIS ACTIVATION DE F1
OPERATION 12 (HIDE_WINDOW F3) : LA LISTE : APRES F1, F2 AU LIEU DE F3
EN DETRUISANT LES FENETRES A LA FIN : EXCEPTION
OPERATION 1 (NEW_WINDOW F1 DERRIERE AUCUNE VISIBLE FALSE) : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE RIEN
OPERATION 7 (NEW_WINDOW F3 DERRIERE F1 VISIBLE FALSE) : FIND_WINDOW(612,394) : F3 IN_CONTENT AU LIEU DE AUCUNE IN_DESK
```

Depuis le lot 6n : **0 échec sur 10 graines de 300 opérations**.

### La scène 20 du banc du chargeur

Le banc du chargeur (`scripts/essai_chargeur.sh`, qui tient la place du Bureau et lance les éprouvettes) gagne une scène : les fenêtres cachées d'un programme sont rendues à sa fin. L'éprouvette reçoit la commande `CACH` : elle ouvre deux fenêtres cachées, puis finit normalement. Le banc regarde alors la liste des fenêtres : il ne doit y rester que la sienne.

Elle passe aussi sur le lot 6m : `FRONT_WINDOW` y rendait les fenêtres cachées, et `FERME_TOUT` les trouvait par lui. Elle garde le lot 6n de la régression que ferait la correction du défaut 3 seule : la mutation N29 (`FERME_TOUT` par `FRONT_WINDOW`, comme avant) la fait échouer (6n.6).

Les vingt scènes passent sur le lot 6n.

### Le scénario `fenetres`

Un scénario de plus dans `scripts/essai_x11.sh` (43 en tout) : le disque est inséré et ouvert, un dossier est créé (Commande-N) et ouvert ; sa fenêtre est tirée à l'écart (capture 1), un clic ramène celle du disque devant (capture 2), puis un double clic sur l'icône du dossier, déjà ouvert, doit ramener sa fenêtre devant, allumée et active (capture 3). Les captures sont sur la planche `KALINDA_LOT_6N.png` : sur le lot 6m, à la troisième, la fenêtre du dossier vient devant **sans être activée** (sa barre de titre reste blanche) et celle du disque reste allumée ; sur le lot 6n, la fenêtre du dossier est active.

### Les bancs voisins

Joués sur le lot 6n (`voisins6n.sh`) : `essai_evenements.sh` (10 graines de 2000 opérations), `essai_texte.sh` (10 graines de 600), `essai_trace.sh` (10 graines de 1000), `essai_polices.sh` (10 graines de 400, et les polices de la « ROM »), `essai_ressources.sh` (20 graines de 600), `essai_fichiers.sh` (20 graines de 600), `essai_regions.sh` (20 graines de 2000), `essai_catalogue.sh` (64 puis 11 contrôles), `essai_chargeur.sh` (les 20 scènes) : **aucun échec**.

Le banc des événements ouvre deux fenêtres et les active par `SELECT_WINDOW` ; celui de `TEXT_EDIT` dessine dans une fenêtre : ils passent sans changement.

## 6n.6 Les mutations

`mutations6n.py` fausse le lot d'une façon à la fois, dans une copie du dépôt, et rejoue le banc (deux graines de 300 opérations ; la scène 20 du chargeur pour la mutation de `FERME_TOUT`). Elles portent sur `WINDOWS` et le chargeur ; plusieurs remettent le défaut d'avant (« comme avant »).

| Mutation | Vue | Premier échec par scène |
|---|---|---|
| N1 FRONT\_WINDOW : une fenetre cachee est rendue (comme avant) | oui | S1 : EXCEPTION DANS LA SCENE<br>S2 : BRING\_TO\_FRONT( F2 ) : NI ALLUMAGE NI ACTIVATION (F2 EST LA PREMIERE VISIBLE, F4 RESTE ALLUMEE) : L'ECR<br>S7 : OPERATION 3 (HIDE\_WINDOW F1) : EXCEPTION |
| N2 FIND\_WINDOW : une fenetre cachee est touchee (comme avant) | oui | S1 : F2 (AU MILIEU) CACHEE : FIND\_WINDOW(200,130) : F2 IN\_DRAG AU LIEU DE F1 IN\_CONTENT<br>S2 : F4 CACHEE : FIND\_WINDOW(250,375) : F4 IN\_CONTENT AU LIEU DE AUCUNE IN\_DESK<br>S7 : OPERATION 3 (NEW\_WINDOW F1 DERRIERE AUCUNE VISIBLE FALSE) : FIND\_WINDOW |
| N3 CALC\_VIS : une fenetre cachee retire sa place (comme avant) | oui | S1 : F2 (AU MILIEU) CACHEE : LA REGION VISIBLE DE F1 (VISIBLE TRUE)<br>S2 : SEND\_BEHIND( F3 (ACTIVE), F4 (CACHEE) ) : LA REGION VISIBLE DE F3 (VISIBLE TRUE)<br>S7 : OPERATION 48 (HIDE\_WINDOW F1) : LA REGION VISIBLE DE F4 (VISIBLE TRUE) |
| N4 HIDE\_WINDOW : la fenetre est retiree de la liste (comme avant) | oui | S1 : F2 (AU MILIEU) CACHEE : LA LISTE : APRES F3, F1 AU LIEU DE F2<br>S2 : F4 CACHEE : LA LISTE : APRES F2, F1 AU LIEU DE F4<br>S7 : OPERATION 132 (HIDE\_WINDOW F1) : LA LISTE : APRES F4, F3 AU LIEU DE F1 |
| N5 HIDE\_WINDOW : la suivante ne passe pas devant | oui | S1 : F4 (ACTIVE) CACHEE : F3 PASSE DEVANT : LA LISTE : APRES F3, F2 AU LIEU DE F4<br>S7 : OPERATION 62 (HIDE\_WINDOW F4) : LA LISTE : APRES F5, F1 AU LIEU DE F4 |
| N6 HIDE\_WINDOW : ni desactivation ni activation | oui | S1 : F4 (ACTIVE) CACHEE : F3 PASSE DEVANT : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F4 PUIS ACTIVATION <br>S7 : OPERATION 3 (HIDE\_WINDOW F1) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F1 |
| N7 SEND\_BEHIND( W, NO\_WINDOW ) devant (comme avant) | oui | S2 : SEND\_BEHIND( F2 (ACTIVE), NO\_WINDOW ) : AU FOND : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F2 PUI<br>S7 : OPERATION 88 (SEND\_BEHIND F2, AUCUNE) : FRONT\_WINDOW REND F2 AU LIEU DE F1 |
| N8 SEND\_BEHIND : ni desactivation ni activation | oui | S2 : SEND\_BEHIND( F3 (ACTIVE), F1 ) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F3 PUIS ACTIVATION DE F2<br>S7 : OPERATION 6 (SEND\_BEHIND F1, F3) : ACTIVATIONS : RIEN AU LIEU DE DESACTIVATION DE F1 PUIS ACTIVATION DE  |
| N9 SEND\_BEHIND : ce qu'elle decouvre n'est pas repeint | oui | S2 : SEND\_BEHIND( F1, F3 ) : L'ECRAN EN (262,185) (LES RAYURES DE F3) EST TRUE AU LIEU DE FALSE (VRAI : NOIR)<br>S7 : OPERATION 259 (SEND\_BEHIND F4, AUCUNE) : L'ECRAN EN (499,279) (LE CONTENU DE F3) EST FALSE AU LIEU DE TR |
| N10 BRING\_TO\_FRONT : une activation (comme avant) | oui | S2 : BRING\_TO\_FRONT( F2 ) : NI ALLUMAGE NI ACTIVATION (F2 EST LA PREMIERE VISIBLE, F4 RESTE ALLUMEE) : ACTIV<br>S7 : OPERATION 38 (BRING\_TO\_FRONT F1) : ACTIVATIONS : ACTIVATION DE F1 AU LIEU DE RIEN |
| N11 SELECT\_WINDOW : l'ancienne est la premiere visible, pas l'allumee | oui | S2 : SELECT\_WINDOW( F3 ) : ACTIVATIONS : DESACTIVATION DE F2 PUIS ACTIVATION DE F3 AU LIEU DE DESACTIVATION D<br>S7 : OPERATION 74 (SELECT\_WINDOW F3) : ACTIVATIONS : DESACTIVATION DE F1 PUIS ACTIVATION DE F3 AU LIEU DE RIE |
| N12 NEW\_WINDOW : BEHIND ignore, toujours devant | oui | S2 : NOUVELLE F4 DERRIERE F2 : ACTIVATIONS : DESACTIVATION DE F3 PUIS ACTIVATION DE F4 AU LIEU DE RIEN<br>S7 : OPERATION 11 (NEW\_WINDOW F3 DERRIERE F1 VISIBLE TRUE) : ACTIVATIONS : DESACTIVATION DE F2 PUIS ACTIVATIO |
| N13 CLOSE\_WINDOW ne fait rien (comme avant) | oui | S1 : EXCEPTION DANS LA SCENE<br>S2 : EXCEPTION DANS LA SCENE<br>S3 : EXCEPTION DANS LA SCENE |
| N14 CLOSE\_WINDOW : ce qu'elle montrait n'est pas repeint | oui | S1 : F2 (ACTIVE) DETRUITE : L'ECRAN EN (398,144) : PAS LE GRIS DU BUREAU<br>S2 : NOUVELLE F1 : L'ECRAN EN (328,295) : PAS LE GRIS DU BUREAU<br>S5 : NOUVELLE F1 : L'ECRAN EN (395,294) : PAS LE GRIS DU BUREAU |
| N15 CLOSE\_WINDOW : le titre n'est pas rendu (comme avant) | oui | S3 : 20 FENETRES CREEES ET DETRUITES : 2976 OCTETS PERDUS |
| N16 CLOSE\_WINDOW : le port courant n'est pas remplace | oui | S3 : DISPOSE\_WINDOW DE LA FENETRE DU PORT COURANT (DERRIERE) : LE PORT N'EST PAS CELUI DE LA FENETRE DE DEVAN |
| N17 STD\_GROW\_PROC : le stylo de la fenetre change (comme avant) | oui | S3 : GROW\_WINDOW : LE STYLO DE LA FENETRE A CHANGE (MODE 2 AU LIEU DE 0)<br>S6 : GROW\_WINDOW : LE STYLO DE LA FENETRE A CHANGE |
| N18 GROW\_WINDOW : la taille cumulee pas a pas | oui | S6 : GROW\_WINDOW, LA SOURIS AU-DELA DU MAXIMUM PUIS RAMENEE : (238,200) AU LIEU DE (238,158) (LA TAILLE NE SU |
| N19 SIZE\_WINDOW : tout dans le port courant (les invalidations et la retaille) | oui | S3 : SIZE\_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : F2 MESURE (240,140)<br>S7 : OPERATION 18 (CLOSE\_WINDOW F1) : L'ECRAN EN (281,373) : PAS LE GRIS DU BUREAU |
| N20 SIZE\_WINDOW : F\_UPDATE ignore (comme avant) | oui | S3 : SIZE\_WINDOW( F2, F\_UPDATE => FALSE ) : UNE MISE A JOUR POUR F2 |
| N21 SET\_W\_TITLE : la decoupe du port courant (comme avant) | oui | S3 : SET\_W\_TITLE : LA DECOUPE DU PORT COURANT (UNE AUTRE FENETRE) A CHANGE |
| N22 GET\_W\_TITLE : la longueur n'est pas bornee | oui | S3 : GET\_W\_TITLE DANS UNE CHAINE QUI N'A PAS LA LONGUEUR DU TITRE : EXCEPTION |
| N23 STD\_HIT\_PROC : le port de la fenetre devient courant (comme avant) | oui | S3 : FIND\_WINDOW SUR UNE ALERTE : LE PORT COURANT EST DEVENU CELUI DE L'ALERTE |
| N24 HILITE\_WINDOW( NO\_WINDOW ) (comme avant) | oui | S3 : HILITE\_WINDOW( NO\_WINDOW ) : EXCEPTION |
| N25 PIN\_RECT : le bord droit dedans (comme avant) | oui | S3 : PIN\_RECT( (10,10)-(20,20), (20,25) ) : (20,19) AU LIEU DE (19,19) |
| N26 STD\_DRAW\_CADRE : le cadre sur le contenu (comme avant) | oui | S4 : SIMPLE : LE BORD HAUT DE LA STRUCTURE (160,329) N'EST PAS TRACE |
| N27 NEW\_WINDOW : 16 donne une fenetre document (comme avant) | oui | S4 : RONDE : LE COIN (679,311) EST DANS LA STRUCTURE (LES COINS NE SONT PAS RONDS) |
| N28 STD\_CALC\_PROC : la structure ronde jamais calculee | oui | S4 : RONDE : LE BORD HAUT DE LA STRUCTURE (0,0) N'EST PAS TRACE<br>S5 : NOUVELLE F3 : L'ECRAN EN (812,416) : PAS LE GRIS DU BUREAU<br>S7 : OPERATION 4 (MOVE\_WINDOW F2 EN (556,381) DEVANT TRUE) : L'ECRAN EN (893,371) : PAS LE GRIS DU BUREAU |
| N29 FERME\_TOUT : par FRONT\_WINDOW (les cachees restent) | oui (chargeur, scène 20) | S20 : UNE FENETRE CACHEE DU PROGRAMME EST RESTEE DANS LA LISTE (SA ZONE EST RENDUE) |
| N30 MOVE\_WINDOW : une fenetre cachee est dessinee (comme avant) | oui | S2 : MOVE\_WINDOW( F4 (CACHEE) ) : 2 MISE(S) A JOUR (SA PLACE A ETE BLANCHIE ET REPEINTE) |
| N31 MOVE\_WINDOW : la mise a jour decalee du coin (comme avant) | **non** |  |
| N32 DRAG\_WINDOW : la fenetre n'est pas choisie | oui | S6 : DRAG\_WINDOW : LA FENETRE TIREE N'EST PAS CHOISIE |
| N33 CHANGE\_D\_ACTIVE : l'ancienne n'est pas desactivee | oui | S1 : NOUVELLE F2 : ACTIVATIONS : ACTIVATION DE F2 AU LIEU DE DESACTIVATION DE F1 PUIS ACTIVATION DE F2<br>S2 : NOUVELLE F2 : ACTIVATIONS : ACTIVATION DE F2 AU LIEU DE DESACTIVATION DE F1 PUIS ACTIVATION DE F2<br>S5 : NOUVELLE F2 : ACTIVATIONS : ACTIV |
| N34 CLOSE\_WINDOW : ni allumage ni activation de la suivante | oui | S1 : F2 (ACTIVE) DETRUITE : ACTIVATIONS : RIEN AU LIEU DE ACTIVATION DE F3<br>S5 : F3 (ACTIVE) FERMEE : ACTIVATIONS : RIEN AU LIEU DE ACTIVATION DE F2<br>S7 : OPERATION 12 (DISPOSE\_WINDOW F3) : ACTIVATIONS : RIEN AU LIEU DE ACTIVATION DE F1 |
| N35 SIZE\_WINDOW : les invalidations dans le port courant (comme avant) | oui | S3 : SIZE\_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : UNE MISE A JOUR POUR L'AUTRE, QUI N'A PAS BOUGE |

**34 mutations sur 35 sont vues.**

**N31 n'est pas vue, et ne peut guère l'être.** Elle remet le décalage d'avant de la mise à jour d'une fenêtre déplacée (de son coin au lieu du déplacement). Mais un déplacement repeint tout le contenu de la fenêtre à sa nouvelle place, qui entre en entier dans la mise à jour, et une fenêtre cachée sera repeinte en entier quand on la montrera : la mise à jour mal décalée est toujours recouverte. Il n'en reste qu'une région en trop, hors de la fenêtre, que `BEGIN_UPDATE` découpe. La correction est gardée pour la justesse de la région.

**N19 et N30 n'étaient pas vues** par la première version du banc, qui appelait `SIZE_WINDOW` avec le port de la fenêtre courant (scènes 2 et 7, comme une application), ou avec celui d'une fenêtre trop petite pour que les barres de l'autre, en coordonnées locales, y tombent (scène 3) ; et qui ne comptait pas les mises à jour après le déplacement d'une fenêtre cachée (le contrôle suivant les servait toutes). Le banc a maintenant une quatrième fenêtre, assez grande, derrière l'alerte de la scène 3, et regarde la taille des deux ports ; et la scène 2 compte les mises à jour après `MOVE_WINDOW` d'une fenêtre cachée. La première version de N19 ôtait aussi le `SET_PORT` qui précède la retaille du port (ce n'était pas « comme avant ») ; N35 remet exactement le défaut d'avant, les invalidations seules dans le port courant. Les trente-cinq mutations ont été rejouées avec le banc renforcé, sur le lot avant sa dernière retouche (6n.7) : ce sont les lignes ci-dessus ; les tableaux de 6n.5 viennent du même banc.

**N29** (`FERME_TOUT` par `FRONT_WINDOW`) n'est vue que par la scène 20 du chargeur : c'est sa raison d'être.

**La règle du premier plan** (6n.1, défaut 20) n'a pas de mutation ici : le banc des fenêtres est seul, au premier plan, et le banc du chargeur ne regarde pas l'allumage. C'est le scénario `dossiers` de la régression qui la montre (6n.7) : sans elle, deux fenêtres sont allumées à l'écran.

## 6n.7 La régression

Sur le lot 6n : les **43 scénarios** à l'écran (`tout.sh`) restent vivants ou finissent sur le code 0 (`arret`, `barres`, `refus`), leurs volumes et fichiers de ressources sont cohérents ; les six persistances et le catalogue (64 puis 11 contrôles) passent. Aucune exception dans les consoles, hors celle que Bonjour déclenche exprès sur la touche E (`application`, `multiprogramme`).

**Les captures** : les 364 captures des 43 scénarios, comparées point à point à celles de ton commit avec le banc seul (`/tmp/base6n`, sa propre régression ; `compare6n.sh`). 44 diffèrent :
- 29 par le cadran de l'Horloge (`accessoires`, `barres`, `multiprogramme`) ;
- 14 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`, `commandes`) : les dates et heures, et la taille du fichier d'une application ;
- **1 par le lot : la dernière capture du scénario `fenetres`** (la planche).

**La première régression du lot en montrait une de plus**, dans le scénario `dossiers` : l'application d'essai, au premier plan, détruit un dossier dont la fenêtre est ouverte ; le Bureau, en arrière-plan, ferme cette fenêtre, et allumait alors la fenêtre suivante. Deux fenêtres étaient allumées à l'écran, celle de l'application et celle du disque. C'est le défaut 20 de 6n.1 : depuis la règle du premier plan, la capture est de nouveau identique à celle de ton commit. Le banc, les vingt scènes du chargeur et la régression du clone ont été rejoués après cette correction ; les trente-cinq mutations aussi, avant la dernière retouche (la même règle pour une fenêtre créée par `NEW_WINDOW`), qui ne change rien pour le banc, seul au premier plan.

Aucun autre écran ne change : les scénarios qui ouvrent, ferment, tirent, retaillent ou font défiler des fenêtres (`fenetre`, `dossier`, `position`, `retaille`, `defilement`, `ouverts`, `ferme`, `liste`…) donnent les mêmes images. Les cadres simple et ombré et les coins ronds n'y paraissent pas : ni le Bureau ni les applications ne s'en servent.

## 6n.8 Points à valider

1. **Un programme en arrière-plan qui appelle `SELECT_WINDOW` met sa fenêtre devant toutes**, au-dessus de celles du programme au premier plan (comme avant), mais ne l'allume plus (6n.1, défaut 20). Avec MultiFinder, une fenêtre d'un programme en arrière-plan reste derrière celles du programme au premier plan. Faut-il que `SELECT_WINDOW`, `BRING_TO_FRONT` et `NEW_WINDOW` d'un programme qui n'est pas devant placent sa fenêtre derrière les fenêtres du programme au premier plan ?
2. **`GROW_WINDOW` rend la taille même inchangée.** Inside Macintosh rend 0 quand la souris revient au point de départ ; tous les appelants de KALINDA (le Bureau, Bonjour) appellent `SIZE_WINDOW` avec le résultat sans le tester. Je l'ai laissé et documenté.
3. **`NEW_WINDOW` et `SELECT_WINDOW` rendent courant le port de la fenêtre** (comme avant ; le Macintosh ne le fait pas). Les applications comptent dessus.
4. **`DISPOSE_WINDOW` ne met pas son argument à `NO_WINDOW`**, bien qu'il soit `in out` (le Macintosh ne le fait pas non plus) : un appelant qui réutilise la poignée après coup vise une fiche rendue.
5. **L'entrée interne 43 de `WINDOWS`** (`DISPOSE_TASK_WINDOWS`) n'est appelée que par le chargeur, par la table, comme le fait déjà `INTERACTIVE_TSK_WINS_IN_FRONT` (42). Elle n'est pas dans `kalinda.ads`.
6. **`GET_NEW_WINDOW` et `SET_WINDOW_PIC` / `GET_WINDOW_PIC` ne sont pas faits** (décision) : il faudrait les ressources `'WIND'` et les images (`PICTURE`).
7. **Il reste des `renames` de fiche** dans `WINDOWS` : `STD_DRAW_PROC` (`WREC`, et `NOM` pour le titre) et `STD_HIT_PROC` (`WREC`). Je n'y ai pas vu d'allocation entre le `renames` et son dernier usage, mais la règle des blocs relogeables (6n.1) demanderait de les ôter ; le reste du système (`CONTROLS`, `DIALOGS`, `MENUS`) n'a pas été regardé sous cet angle.
8. **Après `BRING_TO_FRONT`, la fenêtre allumée n'est pas la première** (décision : comme Inside Macintosh). `SELECT_WINDOW` éteint alors l'allumée, où qu'elle soit, et non la première visible : c'est ma lecture d'Inside Macintosh, qui parle de « la fenêtre précédemment active » et non de la première.
9. **Le cadre d'une alerte** (`ALERT_FRAME`) n'est pas touché : KALINDA trace un cadre épais de 2 points contre le contenu, et un trait fin 3 points plus loin (la structure dépasse le contenu de 5 points). Il me semble différer un peu de celui du Macintosh par les épaisseurs et les écarts ; à comparer à une capture du Macintosh Plus avant d'y toucher.

Restent ouverts : les points du lot 6l (6l.8), les points 2 et 5 à 8 du lot 6k (6k.9), les neuf du lot 6j (6j.14).

## Outils

`outils_claude_6o.tar.gz` : les outils de la session, dont `fix6n_banc.py`, `fix6n.py` et `fix6n_guide.py` (le banc, le lot et le guide, rejouables depuis ton commit `01f52e2`), `fe6n/` (le banc écrit en blancs et son script), `mutations6n.py`, `voisins6n.sh`, `regression_base6n.sh`, `compare6n.sh`, `enchaine6n.sh`, `planche6n.sh`, `doc6n.sh`, `split6n.py` et les modèles des deux textes.
