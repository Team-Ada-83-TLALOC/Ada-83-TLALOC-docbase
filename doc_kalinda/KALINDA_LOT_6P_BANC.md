# KALINDA — Lot 6p : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6P.md`.

## 6p.5 Le banc

`scripts/essai_menus.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]` (par défaut 10, 300, 1, et 0 pour toutes les scènes) construit le banc (`src/essais/essai_menus.adb`, le corps dans `banc_menus.adb`) et le lance une fois par graine sur un écran Xvfb (`:70`, ou `KALINDA_ECRAN`). Comme le Bureau, il appelle `NOYAU.GO` et devient le programme au premier plan. Le pointeur est rangé dans un coin de l'écran, pour ne pas fausser la lecture de la barre.

Le banc tient un **modèle** de six menus (numéro, titre, actif ou non, et pour chaque ligne : texte, actif, marque, icône, équivalent, style), de la barre (les menus qui y sont, dans l'ordre) et du menu allumé. Après chaque opération, `CONTROLE` compare le système au modèle :
- le port courant : il ne doit pas avoir changé ;
- pour chaque menu : `COUNT_M_ITEM` ; pour chaque ligne, `GET_ITEM`, `GET_ITEM_MARK`, `GET_ITEM_ICON`, `GET_ITEM_STYLE` ; les mêmes pour la ligne 0 et pour une ligne après la dernière, qui ne doivent rien rendre ;
- `GET_M_HDL` pour les numéros de −1 à 9 : le menu du modèle s'il est dans la barre, `NO_MENU` sinon et pour les numéros 1 et 2 ;
- `MENU_KEY`, dans les scènes qui s'en servent : pour chaque caractère, le premier menu de la barre dont une ligne qui peut se choisir porte cet équivalent, sans la casse ;
- **la barre à l'écran**, lue par `COPY_BITS`, contre la barre que le banc trace lui-même dans un plan en mémoire d'après son modèle : les titres à leur place, celui d'un menu inactif grisé, celui du menu allumé inversé. Les deux plans doivent être égaux au pixel près.

Quand une routine entière manque (`GET_ITEM` ou `GET_M_HDL` qui ne rendent rien), le banc le dit une fois par scène et ne compare plus ce qu'elle rend : les autres écarts restent visibles.

| | Scène | Ce qui est contrôlé |
|---|---|---|
| 1 | Les menus et leurs lignes | `APPEND_MENU` : cinq lignes, puis une avec icône, équivalent et deux styles ; un `#` ailleurs qu'en tête ; des lignes vides ; un caractère de commande en fin de chaîne ; une tranche de chaîne ; un titre et un texte de 300 caractères ; quarante lignes demandées. `SET_ITEM` plus long, plus court, une séparation, un texte vide, une ligne qui n'existe pas. Les marques, les icônes, les styles ; un menu nul ; `GET_MENU` ; la mémoire libre après vingt menus créés et détruits |
| 2 | La barre | `INSERT_MENU` à la fin, avant un numéro, avant un numéro absent, avant un menu du système, d'un menu déjà là, d'un numéro déjà là, de numéro 0 ou 1 ; `DELETE_MENU` d'un menu du système, d'un numéro absent ; `INSERT_MENU` et `DELETE_MENU` ne touchent pas l'écran ; `DISPOSE_MENU` d'un menu de la barre ; un menu inactif ; `CLEAR_MENU_BAR` ; la barre pleine (seize menus) ; `GET_NEW_M_BAR`, `SET_MENU_BAR`, `SET_MENU_BAR( NO_MBAR )` ; la mémoire après vingt menus passagers ; les deux menus du système refaits, leurs anciens blocs repris par d'autres menus |
| 3 | Les équivalents, le titre allumé | `MENU_KEY` : le premier menu qui a l'équivalent, la casse, l'allumage qui passe d'un menu à l'autre, une ligne inactive, une séparation, un menu inactif, le caractère nul, un caractère sans équivalent ; `HILITE_MENU` d'un numéro absent, du même numéro, de 0 ; `FLASH_MENU_BAR( 0 )` inverse toute la barre, `FLASH_MENU_BAR( 4 )` ce titre seul ; deux fois, l'écran revient |
| 4 | Le menu allumé quitte la barre | `DELETE_MENU` et `CLEAR_MENU_BAR` du menu allumé, qui est remis dans la barre : il n'est plus allumé ; puis `HILITE_MENU( 0 )` après `DELETE_MENU`, `CLEAR_MENU_BAR`, un changement de barre, `DISPOSE_MENU` du menu allumé |
| 5 | `MENU_SELECT` à la souris | le banc écrit des lignes `SONDE` et `ACTION`, le script agit par `xdotool` : treize gestes (ci-dessous) |
| 6 | La zone serrée | avant chacune de 132 opérations, la zone ne garde de libre que deux blocs d'un en-tête, de part et d'autre du bloc du menu ou de celui de la barre : la première allocation de l'opération le déplace (6p.1, les blocs relogeables). `APPEND_MENU`, `SET_ITEM`, marques et styles, `MENU_KEY`, `HILITE_MENU`, `INSERT_MENU`, `DRAW_MENU_BAR`, `DELETE_MENU`, `CALC_MENU_SIZE` |
| 7 | Au hasard | 300 opérations de dix-huit sortes sur six menus, contre le modèle ; les chaînes d'`APPEND_MENU` sont tirées dans un alphabet qui porte tous les caractères de commande ; arrêt au premier écart. Sur une graine paire, une opération sur trois se fait en zone serrée |

### La scène 5

Le banc pose cinq menus : `Fichier` (une ligne inactive, une séparation, une coche, deux lignes stylées), `Edition`, `Inactif` (rendu inactif par `DISABLE_ITEM( MENU, 0 )`), un menu de remplissage, et `Bord`, dont le titre touche le bord droit de l'écran et dont une ligne est bien plus large que le titre. Pour chaque geste, il écrit `ACTION N X0 Y0 X1 Y1 …` : le script enfonce le bouton en (X0, Y0), mène le pointeur aux points suivants, **prend une capture de l'écran** (le menu est déroulé), puis relâche. Les lignes `SONDE N X Y L H MIN MAX` donnent des rectangles de la capture et la part de noir qu'ils doivent avoir : une ligne allumée ou non, un titre allumé ou non, le bord du cadre du menu, un texte grisé. Au retour de `MENU_SELECT`, le banc contrôle ce qu'il rend, que l'écran sous la barre est rendu comme il était, le modèle (le titre du menu choisi reste allumé), puis que `HILITE_MENU( 0 )` éteint ce titre.

| | Geste | Attendu |
|---|---|---|
| 1 | du titre `Fichier` à la ligne 1 | (3, 1) ; la ligne 1 allumée, la 4 non, le titre allumé |
| 2 | à la ligne 2, inactive | (0, 0) ; la ligne ne s'allume pas, son texte est grisé |
| 3 | à la ligne 1, puis à la ligne 4 | (3, 4) ; la ligne quittée s'éteint |
| 4 | à la ligne 3, une séparation | (0, 0) |
| 5 | à la hauteur de la ligne 4, à droite du menu | (0, 0) ; rien d'allumé |
| 6 | du titre `Fichier` au titre `Edition`, puis à sa ligne 2, le titre `Bord` étant allumé avant le geste | (4, 2) ; le titre `Bord` éteint à l'entrée, `Fichier` éteint, `Edition` allumé |
| 7 | du titre `Inactif` à sa ligne 1 | (0, 0) ; le menu se déroule, ses lignes sont grisées, rien ne s'allume |
| 8 | du titre `Bord` à sa ligne 1 | (8, 1) ; le menu est ramené dans l'écran |
| 9 | du titre `Edition` à sa ligne 1, mise en gras | (4, 1) ; le menu s'est élargi |
| 10 | du titre `Edition` à sa ligne 2, au texte allongé par `SET_ITEM` | (4, 2) ; le menu s'est élargi |
| 11 | un clic sur le titre `Fichier` | (0, 0) |
| 12 | du titre `Fichier` à la barre, à droite des titres, et relâché là | (0, 0), au relâcher ; le menu s'est refermé |
| 13 | un clic dans la barre, à droite des titres | (0, 0), au relâcher |

Pour les deux derniers, le script passe le pointeur sur un titre quatre secondes après le relâcher : un `MENU_SELECT` qui ne revient pas au relâcher revient alors, et le banc le dit au lieu de s'arrêter.

### Avant et après

« Lot 6o » : le même banc joué sur ton commit (le banc seul appliqué), graine 1, scène par scène.

| | Scène | Lot 6o | Les premiers échecs |
|---|---|---|---|
| 1 | Les menus et leurs lignes | **20 échecs** | APPEND\_MENU, CINQ LIGNES : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>APPEND\_MENU, CINQ LIGNES : M1(3) LIGNE 5 : LE STYLE N'EST PAS CELUI ATTENDU<br>APPEND\_MENU, DES LIGNES VIDES : M1(3) A 9 LIGNE(S), ATTENDU 11<br>APPEND\_MENU, UN CARACTERE DE COMMANDE EN FIN DE CHAINE : EXCEPTION<br>SET\_ITEM, PLUS LONG : LE PORT COURANT A CHANGE |
| 2 | La barre | **9 échecs** | INSERT\_MENU, DEUX MENUS A LA FIN : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>INSERT\_MENU, DEUX MENUS A LA FIN : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE DANS LA SUITE)<br>INSERT\_MENU AVANT UN NUMERO QUI N'EST PAS DANS LA BARRE : A LA FIN : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (190,5), ALLUME 0)<br>EXCEPTION DANS LA SCENE |
| 3 | Les équivalents, le titre allumé | **27 échecs** | DEUX MENUS : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>DEUX MENUS : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE DANS LA SUITE)<br>MENU\_KEY o : SANS LA CASSE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1), ALLUME 3)<br>W, LIGNE INACTIVE : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0) |
| 4 | Le menu allumé quitte la barre | **ne finit pas** (2 échecs avant) | LE MENU 4 ALLUME : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>LE MENU 4 ALLUME : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE DANS LA SUITE) |
| 5 | `MENU_SELECT` à la souris | **ne finit pas** (15 échecs avant) | DISABLE\_ITEM( MENU, 0 ) : EXCEPTION<br>CINQ MENUS : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>CINQ MENUS : M1(3) LIGNE 6 : LE STYLE N'EST PAS CELUI ATTENDU<br>ACTION 5, MENU DEROULE : LE RECTANGLE (112,75) DE 93 x 16 A 84 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| 6 | La zone serrée | **5 échecs** | UN MENU DANS LA BARRE : M1(3) LIGNE 1 : GET\_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)<br>UN MENU DANS LA BARRE : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE DANS LA SUITE)<br>W : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0)<br>MENU\_KEY (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1), ALLUME 0)<br>EXCEPTION DANS LA SCENE |
| 7 | Au hasard | **1 échec** | OPERATION 6 (INSERT\_MENU M4(0) AVANT 1, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (99,3), ALLUME 0) |

Soit 7 scènes sur 7 en échec, 79 échecs.

Sur le lot 6o, `GET_ITEM` et `GET_M_HDL` ne rendent rien : le banc le dit une fois par scène, puis ne compare plus ce qu'elles rendent. Les scènes 2 et 6 s'arrêtent sur une exception ; la scène 4 ne finit pas (`HILITE_MENU( 0 )` après `DELETE_MENU` du menu allumé tourne sans fin : le script l'arrête au bout de cinq minutes) ; la scène 5 s'arrête au geste 8, celui du menu du bord. Dans la scène 5, le geste 5 montre la ligne `Quitter` allumée alors que le pointeur est à droite du menu (84 centièmes de noir), le geste 7 la ligne d'un menu qu'on n'a pas pu rendre inactif allumée et son texte non grisé, au geste 8 le menu du bord ne paraît pas à l'écran, et le banc s'arrête. « Le style n'est pas celui attendu » : `<B` rangeait le code de la lettre B, pas le style gras. Sur dix graines, la scène 7 s'arrête entre les opérations 5 et 15.

Depuis le lot 6p : **0 échec sur 10 graines de 300 opérations**. Sur ces graines, 1320 opérations se sont faites en zone serrée, et le bloc du menu ou de la barre a été déplacé pendant 1080 d'entre elles (les autres n'allouent rien).

### Le scénario `choix`

Un scénario de plus dans `scripts/essai_x11.sh` (45 en tout). Le volume est ouvert ; le menu `Fichier` est déroulé, le pointeur descend à la hauteur de `Fermer` puis part à droite, hors du menu, et le bouton est relâché là : rien ne doit être choisi. Puis un clic dans la barre, à droite des titres, et un clic sur la corbeille : elle doit être sélectionnée.

Sur le lot 6o, `Fermer` reste allumé alors que le pointeur est loin du menu, et **la fenêtre se ferme** au relâcher (6p.1, défaut 8) ; après le clic dans la barre, **le clic sur la corbeille n'est pas vu** : il ne l'est qu'une fois le pointeur repassé sur un titre (défaut 7). Sur le lot 6p, rien n'est choisi, la fenêtre reste, et la corbeille est sélectionnée au clic.

### La planche

`KALINDA_LOT_6P.png`, en quatre rangées, le lot 6o au-dessus du lot 6p. En haut, trois gestes de la scène 5 du banc (le pointeur à côté du menu, où l'on voit aussi les deux lignes stylées ; le menu inactif ; le menu du bord) ; en bas, les quatre captures du scénario `choix`.

### Les bancs voisins

Joués sur le lot 6p (`voisins6p.sh`) : `essai_evenements.sh` (3 graines de 2000 opérations), `essai_fenetres.sh` et `essai_controles.sh` (4 graines de 300), `essai_chargeur.sh` (les 20 scènes), `essai_texte.sh` (5 graines de 600) : **aucun échec**.

Le banc des événements appelle `MENU_KEY` (sa scène 9, les équivalents clavier) : il donne à ses menus des numéros qui sont aussi leur place, et passe sans changement. Celui du chargeur lance et finit des programmes, ce qui refait le menu des programmes et crée une barre par programme. Les bancs du tracé, des polices, de `RESOURCES`, de `FILES`, des régions et de `MEMORY` n'ont pas été rejoués : le lot ne touche à rien de ce qu'ils éprouvent.

## 6p.6 Les mutations

`mutations6p.py` fausse le lot d'une façon à la fois, dans une copie du dépôt, et rejoue le banc (une graine paire de 150 opérations : toutes les scènes, dont une partie de la scène au hasard en zone serrée). Beaucoup remettent le défaut d'avant (« comme avant »). Les lignes « ACTION … » sont les sondes de la scène 5 : le script les écrit à la fin de la graine, et elles paraissent ici sous S7.

| Mutation | Vue | Premier échec par scène |
|---|---|---|
| P1 NEW\_MENU : le numero donne n'est pas garde (comme avant) | oui | S2 : INSERT\_MENU, DEUX MENUS A LA FIN : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE<br>S3 : DEUX MENUS : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (119,5), ALLUME 0)<br>S4 : LE MENU 4 ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PR |
| P2 APPEND\_MENU : les bornes de la chaine recue (comme avant) | oui | S1 : NEW\_MENU ET APPEND\_MENU D'UNE TRANCHE DE CHAINE : EXCEPTION |
| P3 APPEND\_MENU : un caractere de commande en fin de chaine (comme avant) | oui | S1 : APPEND\_MENU, UN CARACTERE DE COMMANDE EN FIN DE CHAINE : EXCEPTION<br>S7 : OPERATION 35 (SORTE 1 SUR M3(3) LIGNE 4, NUMERO 0) : EXCEPTION |
| P4 APPEND\_MENU : une ligne vide est rangee (comme avant : elle finit le menu) | oui | S1 : APPEND\_MENU, DES LIGNES VIDES : M1(3) A 9 LIGNE(S), ATTENDU 11<br>S7 : OPERATION 30 (APPEND\_MENU M3(3) ";^(##<aCc^a<(aI;B;y</ ^bB") : M3(3) A 0 LIGNE(S), ATTENDU 3 |
| P5 APPEND\_MENU : pas de borne au nombre de lignes | oui | S1 : QUARANTE LIGNES DEMANDEES (31 AU PLUS) : EXCEPTION |
| P6 APPEND\_MENU : pas de borne a la longueur d'un texte | oui | S1 : UN TITRE ET UNE LIGNE DE 300 CARACTERES : EXCEPTION |
| P7 APPEND\_MENU : la parenthese ne rend pas la ligne inactive | oui | S3 : W, LIGNE INACTIVE : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0)<br>S5 : DU TITRE Fichier A LA LIGNE 2, INACTIVE : MENU\_SELECT REND (3,2), ATTENDU (0,0)<br>S7 : ACTION 2, MENU DEROULE : LE RECTANGLE (112,39) DE 93 x 16 A 89 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P8 APPEND\_MENU : l'icone n'est pas gardee | oui | S1 : APPEND\_MENU, UNE LIGNE DE PLUS (ICONE, EQUIVALENT, DEUX STYLES) : M1(3) LIGNE 6 : ICONE 0, ATTENDU 3<br>S7 : OPERATION 51 (APPEND\_MENU M3(3) ";!1;#1c;(^1ubuOcXycB#(!;aa") : M3(3) LIGNE 6 : ICONE 0, ATTENDU 1 |
| P9 APPEND\_MENU : la marque n'est pas gardee | oui | S1 : APPEND\_MENU, CINQ LIGNES : M1(3) LIGNE 5 : MARQUE 0, ATTENDU 18<br>S5 : CINQ MENUS : M1(3) LIGNE 5 : MARQUE 0, ATTENDU 18<br>S7 : OPERATION 25 (APPEND\_MENU M6(0) "B(!;XbB/AXd^B!u/c#I(Iy;") : M6(0) LIGNE 1 : MARQUE 0, ATTENDU 117 |
| P10 APPEND\_MENU : l'equivalent n'est pas garde | oui | S3 : O : MENU\_KEY( 79 ) REND (0,0), ATTENDU (3,1)<br>S5 : DU TITRE Bord A SA LIGNE 1, LE MENU RAMENE DANS L'ECRAN : MENU\_SELECT REND (0,0), ATTENDU (8,1)<br>S6 : W : MENU\_KEY( 87 ) REND (0,0), ATTENDU (3,2) |
| P11 APPEND\_MENU : le style souligne n'est pas garde | oui | S1 : APPEND\_MENU, UNE LIGNE DE PLUS (ICONE, EQUIVALENT, DEUX STYLES) : M1(3) LIGNE 6 : LE STYLE N'EST PAS CELUI ATTENDU |
| P12 APPEND\_MENU : les lignes ajoutees gardent l'etat des places | oui | S3 : W, LIGNE INACTIVE : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0)<br>S5 : DU TITRE Fichier A LA LIGNE 2, INACTIVE : MENU\_SELECT REND (3,2), ATTENDU (0,0)<br>S7 : ACTION 2, MENU DEROULE : LE RECTANGLE (112,39) DE 93 x 16 A 89 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P13 APPEND\_MENU : la taille du menu n'est pas recalculee | oui | S5 : DU TITRE Fichier A LA LIGNE 1 : MENU\_SELECT REND (0,0), ATTENDU (3,1)<br>S7 : ACTION 1, MENU DEROULE : LE RECTANGLE (112,21) DE 93 x 16 A 50 CENTIEMES DE NOIR, ATTENDU DE 60 A 100 |
| P14 CALCULE : la place de l'equivalent n'est pas comptee | oui | S5 : DU TITRE Bord A SA LIGNE 1, LE MENU RAMENE DANS L'ECRAN : MENU\_SELECT REND (0,0), ATTENDU (8,1)<br>S7 : ACTION 7, MENU DEROULE : LE RECTANGLE (673,22) DE 1 x 18 A 50 CENTIEMES DE NOIR, ATTENDU DE 90 A 100 |
| P15 CALCULE : le style n'est pas compte dans la largeur | oui | S7 : ACTION 9, MENU DEROULE : LE RECTANGLE (244,24) DE 1 x 18 A 50 CENTIEMES DE NOIR, ATTENDU DE 90 A 100 |
| P16 CALCULE : le port courant n'est pas rendu | oui | S1 : APPEND\_MENU, CINQ LIGNES : LE PORT COURANT A CHANGE<br>S2 : INSERT\_MENU, DEUX MENUS A LA FIN : LE PORT COURANT A CHANGE<br>S3 : DEUX MENUS : LE PORT COURANT A CHANGE |
| P17 SEPARATION : le # cherche au deuxieme caractere | oui | S3 : X, SEPARATION : MENU\_KEY( 88 ) REND (3,3), ATTENDU (0,0)<br>S5 : DU TITRE Fichier A LA LIGNE 3, UNE SEPARATION : MENU\_SELECT REND (3,3), ATTENDU (0,0)<br>S7 : ACTION 3, MENU DEROULE : LE RECTANGLE (112,57) DE 93 x 16 A 97 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P18 CHOISISSABLE : une ligne d'un menu inactif se choisit | oui | S3 : O, PREMIER MENU INACTIF : MENU\_KEY( 79 ) REND (3,1), ATTENDU (4,2)<br>S5 : DU TITRE Inactif A SA LIGNE 1 : MENU\_SELECT REND (7,1), ATTENDU (0,0)<br>S7 : ACTION 6, MENU DEROULE : LE RECTANGLE (233,21) DE 40 x 16 A 90 CENTIEMES DE NOIR, ATTENDU DE 0 A 50 |
| P19 CHOISISSABLE : une ligne inactive se choisit | oui | S3 : W, LIGNE INACTIVE : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0)<br>S5 : DU TITRE Fichier A LA LIGNE 2, INACTIVE : MENU\_SELECT REND (3,2), ATTENDU (0,0)<br>S6 : W : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0) |
| P20 CHOISISSABLE : une separation se choisit | oui | S3 : X, SEPARATION : MENU\_KEY( 88 ) REND (3,3), ATTENDU (0,0)<br>S5 : DU TITRE Fichier A LA LIGNE 3, UNE SEPARATION : MENU\_SELECT REND (3,3), ATTENDU (0,0)<br>S7 : ACTION 3, MENU DEROULE : LE RECTANGLE (112,57) DE 93 x 16 A 93 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P21 STD\_MENU\_PROC : le pointeur a cote du menu choisit la ligne de sa hauteur (comme avant) | oui | S5 : DU TITRE Fichier A LA HAUTEUR DE LA LIGNE 4, A DROITE DU MENU : MENU\_SELECT REND (3,4), ATTENDU (0,0)<br>S7 : ACTION 4, MENU DEROULE : LE RECTANGLE (112,75) DE 93 x 16 A 84 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P22 STD\_MENU\_PROC : une ligne inactive n'est pas grisee | oui | S7 : ACTION 2, MENU DEROULE : LE RECTANGLE (142,43) DE 28 x 10 A 32 CENTIEMES DE NOIR, ATTENDU DE 8 A 23 |
| P23 STD\_MENU\_PROC : les lignes d'un menu inactif ne sont pas grisees | oui | S7 : ACTION 7, MENU DEROULE : LE RECTANGLE (245,43) DE 44 x 10 A 35 CENTIEMES DE NOIR, ATTENDU DE 8 A 23 |
| P24 STD\_MENU\_PROC : la ligne quittee reste inversee | oui | S7 : ACTION 3, MENU DEROULE : LE RECTANGLE (112,21) DE 93 x 16 A 85 CENTIEMES DE NOIR, ATTENDU DE 0 A 40 |
| P25 STD\_MENU\_PROC : la ligne touchee n'est pas inversee | oui | S7 : ACTION 1, MENU DEROULE : LE RECTANGLE (112,21) DE 93 x 16 A 16 CENTIEMES DE NOIR, ATTENDU DE 60 A 100 |
| P26 PLACE\_TITRES : le port courant n'est pas rendu | oui | S1 : NEW\_MENU : LE PORT COURANT A CHANGE<br>S2 : LA BARRE MINIMALE : LE PORT COURANT A CHANGE<br>S3 : DEUX MENUS : LE PORT COURANT A CHANGE |
| P27 ACCORDE : les menus du systeme ne sont pas remis dans la barre | oui | S2 : LES MENUS DU SYSTEME REFAITS : EXCEPTION<br>S3 : EXCEPTION DANS LA SCENE<br>S4 : EXCEPTION DANS LA SCENE |
| P28 ALLUME : un numero qui n'est pas dans la barre est note | oui | S7 : OPERATION 73 (INSERT\_MENU M3(3) AVANT 1, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER  |
| P29 ALLUME : l'ancien titre n'est pas eteint | oui | S3 : MENU\_KEY c : L'ALLUMAGE PASSE AU SECOND MENU : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERE<br>S6 : HILITE\_MENU( 0 ) (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1),<br>S7 : OPERATION 45 (HILITE\_MENU 4) : LA B |
| P30 ALLUME : le nouveau titre n'est pas allume | oui | S3 : MENU\_KEY O : LE PREMIER MENU QUI A L'EQUIVALENT, SON TITRE ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (<br>S4 : LE MENU 4 ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (170,1), ALLUME 4)<br>S6 : HILITE\_MENU( 4 ) (ZONE SERRE |
| P31 INVERSE\_TITRE : le port courant n'est pas rendu | oui | S3 : MENU\_KEY O : LE PREMIER MENU QUI A L'EQUIVALENT, SON TITRE ALLUME : LE PORT COURANT A CHANGE<br>S4 : LE MENU 4 ALLUME : LE PORT COURANT A CHANGE<br>S5 : DU TITRE Fichier A LA LIGNE 2, INACTIVE : LE PORT COURANT A CHANGE |
| P32 CADRE\_TITRE : le cadre va jusqu'au bout des titres | oui | S3 : MENU\_KEY O : LE PREMIER MENU QUI A L'EQUIVALENT, SON TITRE ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (<br>S5 : DU TITRE Fichier A LA LIGNE 1 : MENU\_SELECT REND (0,0), ATTENDU (3,1)<br>S6 : HILITE\_MENU( 4 ) (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE D |
| P33 RETIRE : le menu allume qui quitte la barre reste note (comme avant : HILITE\_MENU ne finissait pas) | oui | S4 : LE MENU ALLUME OTE DE LA BARRE, PUIS REMIS : IL N'EST PLUS ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (P |
| P34 RETIRE : les titres ne sont pas replaces | oui | S2 : PUIS DRAW\_MENU\_BAR : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (180,5), ALLUME 0)<br>S6 : MENU\_KEY (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (170,1), ALLUME <br>S7 : OPERATION 36 (DISPOSE\_MENU M4, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N' |
| P35 TRACE\_BARRE : le titre d'un menu inactif n'est pas grise | oui | S2 : UN MENU INACTIF : SON TITRE GRISE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (119,5<br>S5 : CINQ MENUS : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (241,5), ALLUME 0) |
| P36 TRACE\_BARRE : le titre allume n'est pas inverse | oui | S3 : DRAW\_MENU\_BAR GARDE LE MENU ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (11<br>S6 : DRAW\_MENU\_BAR (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1), A<br>S7 : OPERATION 15 (INSERT\_MENU M1(5) AVANT 5, DRAW\_ME |
| P37 TRACE\_BARRE : le port courant n'est pas rendu | oui | S2 : LA BARRE MINIMALE : LE PORT COURANT A CHANGE<br>S3 : DEUX MENUS : LE PORT COURANT A CHANGE<br>S4 : LE MENU 4 ALLUME : LE PORT COURANT A CHANGE |
| P38 DISPOSE\_MENU : le menu reste dans la barre (comme avant) | oui | S2 : DISPOSE\_MENU D'UN MENU DE LA BARRE : EXCEPTION<br>S3 : EXCEPTION DANS LA SCENE<br>S4 : EXCEPTION DANS LA SCENE |
| P39 DISPOSE\_MENU : l'argument n'est pas remis a NO\_MENU | oui | S1 : DISPOSE\_MENU( M1(3) ) N'A PAS REMIS SON ARGUMENT A NO\_MENU<br>S2 : DISPOSE\_MENU( M4(4) ) N'A PAS REMIS SON ARGUMENT A NO\_MENU<br>S4 : DISPOSE\_MENU( M1(3) ) N'A PAS REMIS SON ARGUMENT A NO\_MENU |
| P40 DISPOSE\_MENU : le bloc n'est pas rendu | oui | S1 : VINGT MENUS CREES ET DETRUITS : 4256 OCTETS PERDUS<br>S2 : VINGT MENUS MIS DANS LA BARRE PUIS DETRUITS : 2560 OCTETS PERDUS |
| P41 APPEND\_MENU( NO\_MENU ) leve une exception | oui | S1 : LES ROUTINES LEVENT UNE EXCEPTION POUR NO\_MENU |
| P42 INSERT\_MENU : un menu de numero 0 est accepte | oui | S2 : INSERT\_MENU D'UN MENU DE NUMERO 0 : GET\_M\_HDL( 0 ) NE REND PAS LE MENU ATTENDU (3 MENU(S) DANS LA BARRE DU MODEL<br>S7 : OPERATION 48 (INSERT\_MENU M6(0) AVANT 3, DRAW\_MENU\_BAR) : GET\_M\_HDL( 0 ) NE REND PAS LE MENU ATTENDU (1 MENU(S |
| P43 INSERT\_MENU : un numero deja dans la barre est accepte | oui | S2 : INSERT\_MENU D'UN NUMERO DEJA DANS LA BARRE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT<br>S7 : OPERATION 24 (INSERT\_MENU M2(5) AVANT 3, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER  |
| P44 INSERT\_MENU : une barre pleine deborde | oui | S2 : EXCEPTION DANS LA SCENE |
| P45 INSERT\_MENU : toujours a la fin (comme avant) | oui | S2 : INSERT\_MENU AVANT LE MENU 4 : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (190,5), AL<br>S6 : INSERT\_MENU, DRAW\_MENU\_BAR (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT<br>S7 : OPERATION 136 (INSERT\_MENU M3(3) AVANT 1, |
| P46 INSERT\_MENU : avant un menu du systeme | oui | S2 : INSERT\_MENU AVANT UN MENU DU SYSTEME : LE PREMIER APRES EUX : GET\_M\_HDL( 5 ) REND NO\_MENU POUR UN MENU DE LA BA<br>S7 : OPERATION 73 (INSERT\_MENU M3(3) AVANT 1, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER  |
| P47 INSERT\_MENU : les titres ne sont pas replaces | oui | S2 : INSERT\_MENU, DEUX MENUS A LA FIN : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (9,5),<br>S3 : DEUX MENUS : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (9,5), ALLUME 0)<br>S4 : LE MENU 4 ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIE |
| P48 DELETE\_MENU : un menu du systeme est retire | oui | S2 : DELETE\_MENU D'UN MENU DU SYSTEME, D'UN NUMERO ABSENT : GET\_M\_HDL( 3 ) REND NO\_MENU POUR UN MENU DE LA BARRE (CE<br>S7 : OPERATION 46 (DELETE\_MENU 2, DRAW\_MENU\_BAR) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFER |
| P49 CLEAR\_MENU\_BAR : le menu allume reste note | oui | S4 : CLEAR\_MENU\_BAR, PUIS LE MENU QUI ETAIT ALLUME REMIS : IL N'EST PLUS ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE D |
| P50 SET\_MENU\_BAR( NO\_MBAR ) est accepte | oui | S2 : SET\_MENU\_BAR( NO\_MBAR ) A CHANGE LA BARRE COURANTE |
| P51 MENU\_SELECT : hors des titres, le bouton leve n'est pas vu (comme avant) | oui | S5 : DU TITRE Fichier A LA BARRE, A DROITE DES TITRES, ET RELACHE LA : MENU\_SELECT N'EST REVENU QU'AU PASSAGE DU POINTE |
| P52 MENU\_SELECT : le menu n'est pas ramene dans l'ecran (comme avant) | oui | S5 : DU TITRE Bord A SA LIGNE 1, LE MENU RAMENE DANS L'ECRAN : MENU\_SELECT REND (0,0), ATTENDU (8,1)<br>S7 : ACTION 7, MENU DEROULE : LE RECTANGLE (673,22) DE 1 x 18 A 50 CENTIEMES DE NOIR, ATTENDU DE 90 A 100 |
| P53 MENU\_SELECT : le titre reste allume quand rien n'est choisi | oui | S5 : DU TITRE Fichier A LA LIGNE 2, INACTIVE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN <br>S7 : ACTION 5, MENU DEROULE : LE RECTANGLE (111,2) DE 58 x 16 A 84 CENTIEMES DE NOIR, ATTENDU DE 0 A 45 |
| P54 MENU\_SELECT : le titre est eteint meme apres un choix | oui | S5 : DU TITRE Fichier A LA LIGNE 1 : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1), A |
| P55 MENU\_SELECT : le menu choisi n'est pas note comme allume | oui | S5 : DU TITRE Fichier A LA LIGNE 1, PUIS HILITE\_MENU( 0 ) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL |
| P56 MENU\_SELECT : l'ecran sous le menu n'est pas rendu | oui | S5 : DU TITRE Fichier A LA LIGNE 1 : L'ECRAN SOUS LA BARRE N'EST PAS RENDU COMME IL ETAIT<br>S7 : ACTION 9, MENU DEROULE : LE RECTANGLE (112,111) DE 93 x 16 A 15 CENTIEMES DE NOIR, ATTENDU DE 30 A 70 |
| P57 MENU\_SELECT : le port courant n'est pas rendu | oui | S5 : DU TITRE Fichier A LA LIGNE 1 : LE PORT COURANT A CHANGE |
| P58 MENU\_SELECT : le titre deja allume n'est pas eteint a l'entree | oui | S5 : DU TITRE Fichier AU TITRE Edition, PUIS A SA LIGNE 2 : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL <br>S7 : ACTION 6, MENU DEROULE : LE RECTANGLE (931,2) DE 44 x 16 A 83 CENTIEMES DE NOIR, ATTENDU DE 0 A 45 |
| P59 MENU\_SELECT : rend la place dans la barre, pas le numero (comme avant) | oui | S5 : DU TITRE Bord A SA LIGNE 1, LE MENU RAMENE DANS L'ECRAN : MENU\_SELECT REND (7,1), ATTENDU (8,1) |
| P60 MENU\_SELECT : le menu n'est pas trace | oui | S7 : ACTION 1, MENU DEROULE : LE RECTANGLE (112,21) DE 93 x 16 A 51 CENTIEMES DE NOIR, ATTENDU DE 60 A 100 |
| P61 MENU\_KEY : une ligne inactive repond (comme avant) | oui | S3 : W, LIGNE INACTIVE : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0)<br>S6 : W : MENU\_KEY( 87 ) REND (3,2), ATTENDU (0,0) |
| P62 MENU\_KEY : le caractere nul repond (comme avant) | oui | S3 : NUL : MENU\_KEY( 0 ) REND (3,5), ATTENDU (0,0) |
| P63 MENU\_KEY : la casse compte | oui | S3 : o : MENU\_KEY( 111 ) REND (0,0), ATTENDU (3,1)<br>S7 : OPERATION 101 (MENU\_KEY) : MENU\_KEY( 99 ) REND (0,0), ATTENDU (5,2) |
| P64 MENU\_KEY : le titre n'est pas allume | oui | S3 : MENU\_KEY O : LE PREMIER MENU QUI A L'EQUIVALENT, SON TITRE ALLUME : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (<br>S6 : MENU\_KEY (ZONE SERREE) : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (110,1), ALLUME <br>S7 : OPERATION 101 (MENU\_KE |
| P65 SET\_ITEM : un texte vide est accepte (il finirait le menu) | oui | S1 : SET\_ITEM HORS DES LIGNES, D'UN TEXTE VIDE, D'UNE TRANCHE : M1(3) A 2 LIGNE(S), ATTENDU 15 |
| P66 SET\_ITEM : la taille du menu n'est pas recalculee | oui | S5 : DU TITRE Edition A SA LIGNE 2, AU TEXTE ALLONGE : LE MENU S'ELARGIT : L'ECRAN SOUS LA BARRE N'EST PAS RENDU COMME I<br>S7 : ACTION 10, MENU DEROULE : LE RECTANGLE (423,24) DE 1 x 18 A 50 CENTIEMES DE NOIR, ATTENDU DE 90 A 100 |
| P67 SET\_ITEM : les bornes de la chaine recue | oui | S1 : SET\_ITEM HORS DES LIGNES, D'UN TEXTE VIDE, D'UNE TRANCHE : EXCEPTION |
| P68 GET\_ITEM d'une ligne qui n'existe pas ne rend pas une chaine vide | oui | S1 : GET\_ITEM D'UNE LIGNE QUI N'EXISTE PAS NE REND PAS UNE CHAINE VIDE |
| P69 DISABLE\_ITEM( MENU, 0 ) ne fait rien | oui | S2 : UN MENU INACTIF : SON TITRE GRISE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (119,5<br>S3 : O, PREMIER MENU INACTIF : MENU\_KEY( 79 ) REND (3,1), ATTENDU (4,2)<br>S5 : CINQ MENUS : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (241,5), ALLUME 0) |
| P70 ENABLE\_ITEM d'une ligne qui n'existe pas | oui | S1 : ENABLE\_ITEM ET DISABLE\_ITEM DE LA LIGNE 0 ET HORS DES LIGNES : EXCEPTION<br>S7 : OPERATION 113 (SORTE 4 SUR M1(3) LIGNE-1, NUMERO 3) : EXCEPTION |
| P71 CHECK\_ITEM pose une autre marque | oui | S1 : LES MARQUES, LES ICONES, LES STYLES : M1(3) LIGNE 2 : MARQUE 19, ATTENDU 18 |
| P72 CHECK\_ITEM( FALSE ) n'ote pas la marque | oui | S1 : LES MARQUES, LES ICONES, LES STYLES : M1(3) LIGNE 5 : MARQUE 18, ATTENDU 0 |
| P73 SET\_ITEM\_STYLE : la taille du menu n'est pas recalculee | oui | S7 : ACTION 9, MENU DEROULE : LE RECTANGLE (244,24) DE 1 x 18 A 50 CENTIEMES DE NOIR, ATTENDU DE 90 A 100 |
| P74 GET\_ITEM\_MARK d'une ligne qui n'existe pas | oui | S1 : LES MARQUES, LES ICONES, LES STYLES HORS DES LIGNES : EXCEPTION |
| P75 SET\_ITEM\_MARK, SET\_ITEM\_ICON d'une ligne qui n'existe pas | oui | S1 : LES MARQUES, LES ICONES, LES STYLES HORS DES LIGNES : EXCEPTION<br>S7 : OPERATION 12 (SORTE 5 SUR M6(0) LIGNE 0, NUMERO 6) : EXCEPTION |
| P76 COUNT\_M\_ITEM( NO\_MENU ) leve une exception | oui | S1 : LES ROUTINES LEVENT UNE EXCEPTION POUR NO\_MENU |
| P77 GET\_M\_HDL rend un menu du systeme | oui | S1 : NEW\_MENU : GET\_M\_HDL( 1 ) NE REND PAS LE MENU ATTENDU (0 MENU(S) DANS LA BARRE DU MODELE)<br>S2 : LA BARRE MINIMALE : GET\_M\_HDL( 1 ) NE REND PAS LE MENU ATTENDU (0 MENU(S) DANS LA BARRE DU MODELE)<br>S3 : DEUX MENUS : GET\_M\_HDL( 1 ) NE REND PAS LE MENU ATTENDU (2 MENU(S) DANS LA BARRE DU MODELE) |
| P78 FLASH\_MENU\_BAR : le port courant n'est pas rendu | oui | S3 : FLASH\_MENU\_BAR( 0 ) DEUX FOIS : LE PORT COURANT A CHANGE<br>S7 : OPERATION 11 (FLASH\_MENU\_BAR 0 DEUX FOIS, CALC\_MENU\_SIZE) : LE PORT COURANT A CHANGE |
| P79 FLASH\_MENU\_BAR : toute la barre, meme pour un menu qui y est | oui | S3 : FLASH\_MENU\_BAR( 4 ) : CE TITRE SEUL EST INVERSE : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIF |

**79 mutations sur 79 sont vues.**

**Douze mutations n'étaient pas vues** par la première version du banc ; il a été complété, et rejouées elles le sont toutes :
- **P15, P66 et P73** (la largeur du menu après un style ou un `SET_ITEM`) : rien ne mesurait un menu dont la ligne la plus large était stylée ou venait d'être allongée. Deux gestes de plus à la scène 5 (9 et 10), avec une sonde sur le bord droit du cadre.
- **P22 et P23** (le texte d'une ligne inactive, ou d'un menu inactif, n'est pas grisé) : les sondes ne regardaient que si la ligne s'allumait. Deux sondes de plus, sur le texte lui-même (16 centièmes de noir quand il est grisé, 32 quand il ne l'est pas).
- **P24** (la ligne quittée reste inversée) : aucun geste ne passait d'une ligne à une autre. Le geste 3.
- **P27** (les menus du système refaits ne sont pas remis dans la barre) : le banc ne les faisait pas refaire. La scène 2 le fait, puis crée deux menus qui reprennent les blocs rendus : la barre lue ensuite est fausse, ou une exception est levée.
- **P33 et P49** (le menu allumé qui quitte la barre reste noté) : la scène 4 éteignait toujours par `HILITE_MENU( 0 )` après le retrait. Elle remet maintenant le menu dans la barre sans éteindre : son titre ne doit pas être inversé.
- **P55** (le menu choisi par `MENU_SELECT` n'est pas noté comme allumé) : le banc rallumait lui-même le menu rendu avant d'éteindre, ce qui cachait le défaut. Il appelle maintenant `HILITE_MENU( 0 )` et contrôle que le titre s'éteint.
- **P58** (un titre déjà allumé n'est pas éteint à l'entrée de `MENU_SELECT`) : aucun geste ne partait d'une barre où un titre était allumé. Le geste 6.
- **P79** (`FLASH_MENU_BAR` d'un menu de la barre inverse toute la barre) : le banc ne contrôlait que « quelque chose est inversé ». Il compare maintenant l'écran à la barre dont ce menu serait allumé.

**P62** (le caractère nul) n'était pas vue pour une autre raison : `MENU_KEY` avait deux gardes pour le même cas, le test à l'entrée et un test dans la boucle. Le second est ôté du module ; la mutation ôte le premier, et elle est vue.

Les soixante-cinq autres ont été jouées avant ces compléments du banc, qui ne font qu'ajouter des contrôles ; elles n'ont pas été rejouées (P61 l'a été : son ancre a changé avec P62).

**P27** fait échouer aussi toutes les scènes qui suivent : la barre initiale garde la poignée d'un bloc repris par un autre menu. **P40** (le bloc du menu n'est pas rendu) est vue par la mémoire libre de la scène 1 (4256 octets perdus en vingt menus).

## 6p.7 La régression

Sur le lot 6p : les **45 scénarios** à l'écran (`tout.sh`) restent vivants ou finissent sur le code 0 (`arret`, `barres`, `refus`), leurs volumes et fichiers de ressources sont cohérents ; les six persistances et le catalogue (64 puis 11 contrôles) passent. Aucune exception dans les consoles, hors celle que Bonjour déclenche exprès sur la touche E (`application`, `multiprogramme`). Les applications ont été reconstruites avec la nouvelle spécification.

L'environnement de la session a redémarré pendant le dernier scénario du lot (`choix`) : il a été rejoué seul, puis les persistances, le catalogue et la comparaison (`fin_tout6p.sh`).

**Les captures** : les 377 captures des 45 scénarios, comparées point à point à celles de ton commit avec le banc seul (`/tmp/base6p`, sa propre régression ; `compare6p.sh`). 48 diffèrent :
- 29 par le cadran de l'Horloge (`accessoires`, `barres`, `multiprogramme`) ;
- 14 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`, `commandes`) : les dates et heures, et la taille du fichier d'une application ;
- 1 par le point d'insertion, qui clignote (`fichiers`) ;
- **4 par le scénario `choix`** : `Fermer` allumé alors que le pointeur est à côté du menu, puis la fenêtre fermée, sur ton commit ; rien d'allumé et la fenêtre toujours là sur le lot 6p ; la corbeille sélectionnée au clic (la planche).

**Aucun autre écran ne change.** Tous les scénarios qui déroulent un menu ou passent par un équivalent clavier (`menus`, `edition`, `multiprogramme`, `accessoires`, `barres`, `commandes`, `ranger`…), ceux qui changent de programme par le menu des programmes, ceux qui ouvrent un accessoire par la plume, donnent les mêmes images au pixel près : la barre, les titres, le menu déroulé, la ligne allumée, les lignes grisées, les équivalents, les coches n'ont pas bougé d'un point.

## 6p.8 Points à valider

1. **`INSERT_MENU` avant un menu du système** met le menu juste après eux (à la troisième place), au lieu de refuser. Les deux menus du système restent ainsi toujours les premiers.
2. **Une ligne vide est ignorée** par `APPEND_MENU` (`"A;;B"` donne deux lignes), et `SET_ITEM` refuse un texte vide : une ligne de longueur nulle est la fin du menu dans le format. Sur le Macintosh, une ligne vide est une ligne blanche ; on peut l'écrire par un blanc (`"A; ;B"`).
3. **`GET_M_HDL` rend `NO_MENU` pour les numéros 1 et 2** : une application ne peut pas toucher aux menus du système. De même `DELETE_MENU` les laisse, et `DISPOSE_MENU` ne les rend pas.
4. **`GET_MENU_BAR` rend la barre elle-même**, pas une copie comme sur le Macintosh : `SET_MENU_BAR` d'une barre rendue par `GET_NEW_M_BAR` puis retour à la première marche (le banc le fait), mais on ne peut pas « sauver » une barre, la modifier et la restaurer. Je l'ai laissé ainsi : aucun appelant ne s'en sert, et une copie demanderait de dire qui la rend.
5. **L'icône d'une ligne** (`^1` à `^9`, `SET_ITEM_ICON`) est gardée et rendue par `GET_ITEM_ICON`, mais n'est pas tracée, et ne compte pas dans la taille du menu. Il n'y a pas de ressource `'ICON'` à tracer (décision 3).
6. **`FLASH_MENU_BAR`** inverse le titre du numéro donné, ou toute la barre si ce numéro n'y est pas (0 par exemple) ; l'appeler deux fois rend l'écran. Il ne note pas le menu comme allumé. Aucun appelant.
7. **`MENU_SELECT` appelé par un programme qui n'est pas au premier plan** rend (0, 0) sans rien tracer ; `HILITE_MENU` et `MENU_KEY` y notent le menu allumé dans la barre du programme sans toucher l'écran, et `DRAW_MENU_BAR` le montrera quand le programme passera devant.
8. **Le titre reste allumé après un choix**, y compris un choix par `MENU_KEY` ; c'est à l'application de l'éteindre (`HILITE_MENU( 0 )`). Le Bureau, Bonjour et Horloge le font. Pour un choix dans un menu du système, `MENU_SELECT` l'éteint lui-même, puisqu'il sert le choix et rend (0, 0).
9. **Un menu inactif se déroule quand même**, ses lignes grisées, et rien ne s'y choisit ; c'est ce que fait le Macintosh.
10. **Les noms des accessoires et des programmes** sont pris tels quels dans les deux menus du système. Un nom qui commence par `#` serait une séparation : il est remplacé par `?`, inactif.
11. **La partie privée de `kalinda.ads` change** : je propose de reconstruire les applications, par prudence. `MAX_LINES` passe de 32 à 31 : l'indicateur d'activité reste sur 32 bits (la ligne 0 et 31 lignes).
12. **Le texte d'une ligne est coupé à 255 caractères**, le titre aussi, sans le dire.
13. **L'IDE** (`src/ide`) donne à ses menus les numéros 3, 4 et 5 dans l'ordre, comme le Bureau : rien n'y change. Je ne l'ai pas reconstruit (cible `linux_fb`).
14. **Les accessoires** : l'accessoire choisi dans le menu de la plume est toujours noté dans `GLOBALES.ACCESSOIRE_DEMANDE` par `MENU_SELECT`, qui rend (0, 0) ; c'est le Bureau qui le lance. Je n'y ai pas touché.

Les douze points du lot 6o (6o.8) restent ouverts : ton message disait le lot compilé et commité, sans parler d'eux. Dis-moi s'ils sont validés.

## Outils

`outils_claude_6q.tar.gz` : les outils de la session, dont `fix6p_banc.py` et `fix6p.py` (le banc et le lot, rejouables depuis ton commit `d50d4dc`), `me6p/` (le banc et le corps de `MENUS` écrits en blancs, le script du banc, le scénario, les changements de la spécification et du guide), `mutations6p.py`, `voisins6p.sh`, `regression_base6p.sh`, `compare6p.sh`, `enchaine6p.sh`, `planche6p.sh`, `doc6p.sh` et les modèles des textes.
