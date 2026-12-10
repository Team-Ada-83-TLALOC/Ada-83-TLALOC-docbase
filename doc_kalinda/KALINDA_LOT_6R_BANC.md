# KALINDA — Lot 6r : le banc, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6R.md`.

## 6r.5 Le banc

`scripts/essai_outils.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]` (par défaut 10, 300, 1, 0 pour toutes les scènes ; −N : toutes sauf la scène N) construit le banc (`src/essais/essai_outils.adb`, le corps dans `banc_outils.adb`) et le lance une fois par graine sur un écran Xvfb (`:72`, ou `KALINDA_ECRAN`). Comme le Bureau, il appelle `NOYAU.GO` et devient le programme au premier plan. Il monte le volume, y crée un fichier de ressources et y range les siennes : une liste de cinq chaînes (la deuxième vide, la quatrième de 255 caractères), une liste dont la dernière chaîne annonce plus de caractères qu'il n'en reste, une chaîne seule, une liste de trois motifs, un motif, une icône sans symétrie au masque troué.

`TOOL_UTILS` n'a pas d'état : le banc ne tient pas le modèle d'un objet, il compare **le résultat de chaque routine à celui d'un modèle écrit à part**, qui ne l'appelle pas. Chaque appel est protégé : une exception est un échec, pas un arrêt. Les modèles sont eux-mêmes vérifiés sur quelques valeurs connues avant de servir.

Les neuf scènes :

1. **La virgule fixe.** `FIX_RATIO` sur tous les couples de seize valeurs au bord (−32768, −32767, −1, 0, 1, 32767…), sur les petites fractions (numérateurs de −40 à 40, dénominateurs de −12 à 12 : l'arrondi du dernier chiffre), puis au hasard ; `FIX_MUL` sur des cas choisis (1,5 × 2 ; 3/65536 × 0,5 et son opposé ; 181 × 181 et 182 × 182, de part et d'autre de la borne ; −2³¹ × −2³¹), sur des couples de 32 bits quelconques et sur des opérandes ordinaires (quelques dizaines) ; `FIX_ROUND` autour de chaque demie de −3 à 3, aux bornes, au hasard. Les modèles calculent sur `LONG_LONG`.
2. **Les bits et les entiers longs.** Un tableau de 48 octets entre deux octets de garde, et son double : `BIT_SET` et `BIT_CLR` d'un bit au hasard, puis de tous ; après chaque opération les deux tableaux sont comparés et `BIT_TST` est demandé pour les 384 bits. La numérotation est vérifiée à part sur quatre octets (le bit 0 est le poids faible du premier, le bit 31 le poids fort du quatrième) et sur un `LONG` (le bit N a le poids 2ᴺ). Les numéros négatifs. `BIT_AND`, `BIT_OR`, `BIT_XOR`, `BIT_NOT`, `HI_WORD`, `LO_WORD` contre un calcul bit à bit ; `BIT_SHIFT` pour tous les comptes de −70 à 70 et aux bornes ; `LONG_MUL` (le produit refait sur 64 bits, coupé en deux) ; `DELTA_POINT`.
3. **Les chaînes.** `NEW_STRING` (vide, une tranche vide, un caractère, une tranche, une chaîne qui ne commence pas à 1, 255 et 3000 caractères) ; `SET_STRING` (poignée nulle, plus long, plus court, 700 caractères, une tranche, une chaîne décalée, la chaîne vide, une poignée nulle et la chaîne vide ; la poignée ne change pas) ; pour chaque chaîne, la longueur en en-tête, la taille de la table et le texte ; `GET_STRING` présente et absente ; `GET_IND_STRING` pour les indices de −1 à 7, aux bornes, sur la liste absente, la liste coupée et la liste −1 de la « ROM » (ce qui suit la longueur rendue ne doit pas être écrit).
4. **`MUNGER`** contre un modèle qui tient le texte attendu dans une chaîne Ada : trente-cinq cas choisis (la recherche seule, depuis une position, à la fin du texte, une cible qui dépasse la fin, une tranche de la cible ; remplacer par plus long, plus court, une tranche ; supprimer ; insérer au début, au milieu, à la fin ; `L1 = 0` avec une cible ; une section, jusqu'à la fin, qui dépasse la fin ; au-delà de la fin ; le texte vide ; les tranches qui sortent de leur chaîne ; un début de cible repris ; 3000 caractères), puis au hasard sur un alphabet de trois lettres, des chaînes dont le premier indice va de 1 à 4, des tranches justes ou qui sortent, des positions dans le texte ou au-delà. Après chaque appel : la valeur rendue, la longueur, la taille de la table, le texte.
5. **`PACK_BITS` et `UNPACK_BITS`.** La suite de la note technique 1023 d'Apple (24 octets en 15), dans les deux sens ; un octet de tête 16#80# ; une suite et un paquet coupés par la taille demandée ; les tailles nulle et négative ; des tailles connues (1 octet : 2 ; 3 égaux : 2 ; 128 égaux : 2 ; 129 : 4 ; 127, 128, 129 différents : 128, 129, 131) ; puis au hasard, jusqu'à 2400 octets, des suites longues, courtes ou autour de 128 mêlées à des octets quelconques. Pour chaque essai : la source avancée de sa taille, la taille compactée sous le pire d'Inside Macintosh, **un décodeur du banc** qui doit retrouver la source exactement, puis `UNPACK_BITS`, ses deux pointeurs, les octets rendus ; des octets de garde autour des deux tampons doivent rester intacts.
6. **Les angles.** Des valeurs connues (0, 30, 45, 60, 90, 135, −45) ; l'angle pris modulo 180, de −400 à 400 et aux bornes ; la symétrie. Puis **contre `PT_TO_ANGLE`** (lot 6d, qui tronque) : pour chaque angle K de 1 à 89, un point pris sur la pente rendue, à 30 000 points du centre, doit être vu dans le secteur K − 1 trois points en deçà et dans le secteur K trois points au-delà. `ANGLE_FROM_SLOPE` : l'aller et retour de 1 à 179, les pentes nulle, infimes, extrêmes ; **le passage d'un degré au suivant**, cherché par dichotomie, doit se faire à la tangente du demi-degré — vérifiée par la formule de l'angle double, 2 m = t ( 1 − m² ), où t est la tangente de 2 K + 1 degrés rendue par `SLOPE_FROM_ANGLE` ; au hasard, l'angle est celui de `PT_TO_ANGLE` ou le suivant, et les deux signes se répondent.
7. **Les icônes, les motifs, les ressources.** Les ressources présentes et absentes ; `GET_IND_PATTERN` dans la liste du banc et celle de la « ROM », à leurs bords, sur une liste absente ; `SCREEN_RES` ; `PLOT_ICON` dans un plan en mémoire rempli de gris — à sa taille, au double, découpé — comparé pixel à pixel à ce que donnent les bits de l'icône (là où le masque vaut 1) ; l'icône du disque de la « ROM » ; une icône nulle ; une poignée qui n'est pas une ressource, puis vidée ; **à l'écran**, dans le port du gestionnaire de fenêtres ; **en zone serrée** (voir plus bas) ; l'icône purgée, qui doit être relue dans son fichier.
8. **Les chaînes en zone serrée.** La chaîne donnée à `NEW_STRING`, `SET_STRING` et `MUNGER` (la remplaçante, puis la cible et la remplaçante) est une vue posée sur le texte d'un bloc relogeable, que la première allocation de la routine déplace.
9. **`SHIELD_CURSOR`.** Voir plus bas.

### La zone serrée

Comme au lot 6q : le banc remplit la zone d'un bloc qui ne laisse presque rien ; la première allocation qui n'y tient pas appelle sa procédure de gain de place, qui rend ce bloc et **déplace le bloc visé** en l'agrandissant derrière un bloc posé là pour l'empêcher de grandir sur place. Ce lot ajoute un geste : **l'ancienne place du bloc est écrasée** (des octets 16#EE#). Sans cela ses données y restent le plus souvent, et une routine qui les lit encore là rend un résultat juste par chance. Les scènes 7 et 8 exigent que le bloc ait vraiment été déplacé.

La chaîne est donnée par une vue (`for VUE use at`) et non par la conversion `STRING( H.all.all.T( 1 .. N ) )` : avec cette conversion, GNAT passe à `NEW_STRING` une copie, et le défaut ne se voyait pas.

### La scène 9

Le banc écrit une ligne `ACTION N M X Y` ; le script amène le pointeur en (X, Y) par `xdotool`, et le banc attend que `GET_MOUSE` le dise. Il peint du blanc autour du pointeur et **lit l'écran par le pilote** (`VIDEO_DRVR.READ_LINES`) : le curseur est visible s'il y a du noir.

Elle essaie : un rectangle loin du curseur (il reste visible), autour de lui (caché) ; le décalage (`OFFSET_PT` amène le rectangle sur le curseur, ou l'en écarte) ; un rectangle collé à chaque côté de l'image du curseur (pas caché), puis qui la mord d'un point (caché) ; un rectangle vide ; après chaque appel, `SHOW_CURSOR` remontre le curseur ; `HIDE_CURSOR` puis `SHIELD_CURSOR` demandent deux `SHOW_CURSOR`, que le rectangle touche ou non ; enfin `SHIELD_CURSOR` au loin, puis le pointeur bouge : le curseur n'est ni à l'ancienne place ni à la nouvelle, et `SHOW_CURSOR` le fait revenir à la nouvelle.

### Avant et après

Le relevé du lot 6q est fait scène par scène, graine 1, 300 opérations.

| | Scène | Lot 6q | Les premiers échecs |
|---|---|---|---|
| 1 | La virgule fixe | **2542 échecs** | FIX\_RATIO(-32768,-32768) LEVE UNE EXCEPTION, ATTENDU 65536<br>FIX\_RATIO(-3,-7) REND 28086, ATTENDU 28087 |
| 2 | Les bits et les entiers longs | **5481 échecs** | AU DEPART : BIT\_TST DU BIT 0 REND TRUE<br>BIT\_TST NE NUMEROTE PAS LES BITS A PARTIR DU POIDS FAIBLE DU PREMIER OCTET<br>BIT\_TST SUR UN ENTIER LONG : LE BIT N N'EST PAS CELUI DE POIDS 2\*\*N<br>BIT\_SET ET BIT\_CLR SUR UN ENTIER LONG : IL VAUT 258<br>BIT\_SET DU BIT 130 : L'OCTET 16 VAUT 128, ATTENDU 132 |
| 3 | Les chaînes | **16 échecs** | SET\_STRING D'UNE TRANCHE LEVE UNE EXCEPTION<br>SET\_STRING D'UNE CHAINE QUI NE COMMENCE PAS A 1 LEVE UNE EXCEPTION<br>SET\_STRING D'UNE CHAINE VIDE LEVE UNE EXCEPTION<br>GET\_IND\_STRING(2000,-1) REND 2 CARACTERES, ATTENDU 0<br>GET\_IND\_STRING(2000,6) LEVE UNE EXCEPTION, ATTENDU "" |
| 4 | `MUNGER` | **542 échecs** | MUNGER D'UNE POIGNEE NULLE LEVE UNE EXCEPTION<br>MUNGER( "le chat et le chien",1, "le"(1..2),1,2, ""(1..0),1,0 ) : LA LONGUEUR EST 17, ATTENDU 19<br>MUNGER( "le chat et le chien",1, "chiens"(1..6),1,6, ""(1..0),1,0 ) LEVE UNE EXCEPTION, ATTENDU 0<br>MUNGER( "Voici donc LE rat LE chien !",7, "abc"(1..3),1,0, "bien "(1..5),1,5 ) LEVE UNE EXCEPTION, ATTENDU 12<br>MUNGER( "bien fin",3, ""(1..0),1,500, ""(1..0),1,0 ) LEVE UNE EXCEPTION, ATTENDU 3 |
| 5 | `PACK_BITS` et `UNPACK_BITS` | **316 échecs** | LA SUITE CONNUE : PACK\_BITS AVANCE LA SOURCE DE 2528, ATTENDU 24<br>LA SUITE CONNUE : UNPACK\_BITS AVANCE LA SOURCE DE 0 ET LA DESTINATION DE 0, ATTENDU 15 ET 24<br>PACK\_BITS DE -1 OCTET FAIT QUELQUE CHOSE |
| 6 | Les angles et les pentes | **2768 échecs** | SLOPE\_FROM\_ANGLE(45) REND 0, ATTENDU -65536<br>SLOPE\_FROM\_ANGLE(90) REND 0, ATTENDU LE PLUS PETIT FIXE<br>SLOPE\_FROM\_ANGLE(179) N'EST PAS L'OPPOSE DE SLOPE\_FROM\_ANGLE(1), NEGATIVE |
| 7 | Les icônes, les motifs, les ressources | **12 échecs** | GET\_IND\_PATTERN(2003,0) LEVE UNE EXCEPTION<br>UNE ICONE NULLE : PLOT\_ICON LEVE UNE EXCEPTION |
| 8 | Les chaînes en zone serrée | **13 échecs** | NEW\_STRING D'UNE CHAINE QUI BOUGE : LE TEXTE EST "V]dkry'.5<CJQX\_fmt!)07>ELSZahov#+29@GNU\"..., ATTENDU "(/6=DKRY`gnu#\*18?FMT[bipw%,3:AHOV]dkry'."...<br>SET\_STRING D'UNE CHAINE QUI BOUGE : LE TEXTE EST "????????????????????????????????????????"..., ATTENDU "(/6=DKRY`gnu#\*18?FMT[bipw%,3:AHOV]dkry'."...<br>MUNGER D'UNE CHAINE QUI BOUGE : LE TEXTE EST "debut =ELSZahov#\*18?GNU\cjqx%,3:AIPW^els"..., ATTENDU "debut ipw$+29AHOV]dkry&-4;CJQX\_fmt!(/6=E"...<br>MUNGER D'UNE CIBLE ET D'UNE REMPLACANTE QUI BOUGENT : LE TEXTE EST "(/6=DKRY`gnu#\*18?FMT[bipw%,3:AHOV]dkry'."..., ATTENDU "(/6=DKRY`gnu#\*18?FMT[bipw%,3:AHOV]dkry'."...<br>SET\_STRING D'UNE CHAINE QUI BOUGE : LE TEXTE EST "x???????????????????????????????????????"..., ATTENDU "(/6=DKRY`gnu#\*18?FMT[bipw%,3:AHOV]dkry'."... |
| 9 | `SHIELD_CURSOR` | **9 échecs** | SHIELD\_CURSOR, UN RECTANGLE AUTOUR DU CURSEUR : LE CURSEUR EST TRUE (VISIBLE)<br>APRES HIDE\_CURSOR ET SHIELD\_CURSOR, UN SEUL SHOW\_CURSOR REMONTRE LE CURSEUR<br>APRES HIDE\_CURSOR ET SHIELD\_CURSOR AU LOIN, UN SEUL SHOW\_CURSOR REMONTRE LE CURSEUR<br>SHIELD\_CURSOR AU LOIN, PUIS LA SOURIS BOUGE : LE CURSEUR N'EST PAS CACHE |

Soit 9 scènes sur 9 en échec, 11699 échecs.

Sur le lot 6q, les neuf scènes échouent. Les deux tiers des échecs sont des routines vides (les bits, les opérations logiques, les angles : chaque essai en compte un) ; le reste, ce sont les exceptions de `FIX_RATIO` et de `FIX_MUL`, les tranches de `SET_STRING`, les listes de `GET_IND_STRING` et de `GET_IND_PATTERN`, `MUNGER`, les pointeurs échangés de `PACK_BITS`, l'icône nulle ou vidée, les chaînes relues à l'ancienne place de leur bloc, et le curseur que `SHIELD_CURSOR` ne cache pas. Ce qui passait déjà : `NEW_STRING` et `SET_STRING` d'une chaîne entière, `GET_STRING`, `GET_IND_STRING` et `GET_IND_PATTERN` d'un indice juste, les ressources présentes et absentes, `SCREEN_RES`, et `PLOT_ICON` d'une icône présente — y compris en zone serrée (6r.1). Sur dix graines, les dix échouent (de 11 598 à 11 762 échecs).

Depuis le lot 6r : **0 échec sur 10 graines de 300 opérations**.

### Les bancs voisins

Joués sur le lot, à la suite (`tools/voisins6r.sh`) : ceux des modules qui appellent `TOOL_UTILS`, et celui du tracé, puisque le curseur de `DRAW` a une entrée de plus.

| Banc | Graines | Résultat |
|---|---|---|
| `essai_trace.sh` (`DRAW`) | 4 × 1000 opérations | 0 échec |
| `essai_dialogues.sh` (`PLOT_ICON`, les icônes des alertes) | 2 × 300, les huit scènes | 0 échec |
| `essai_controles.sh` (`NEW_STRING`, `SET_STRING` des titres) | 4 × 300 | 0 échec |
| `essai_fenetres.sh` (les titres) | 4 × 300 | 0 échec |
| `essai_menus.sh` | 4 × 300 | 0 échec |
| `essai_texte.sh` (`NEW_STRING`) | 5 × 600 | 0 échec |
| `essai_evenements.sh` | 3 × 2000 | 0 échec |

## 6r.6 Les mutations

`tools/mutations6r.py` remet un défaut à la fois dans une copie du dépôt et joue le banc ; une mutation est **vue** si le banc échoue. Chacune est jouée contre la scène qui doit la voir. Les mutations marquées « comme avant » remettent un défaut du lot 6q ; les neuf dernières (C3 à C11) sont dans `DRAW`.

| Mutation | Vue | Premier échec par scène |
|---|---|---|
| R1 FIX\_RATIO : le quotient est tronque (comme avant) | oui | S1 : FIX\_RATIO(-32768,-3) REND 715827882, ATTENDU 715827883 |
| R2 FIX\_RATIO : un denominateur nul et un numerateur negatif rendent -2\*\*31 | oui | S1 : FIX\_RATIO(-32768,0) REND -2147483648, ATTENDU -2147483647 |
| R3 FIX\_RATIO : un denominateur nul rend toujours le plus grand fixe | oui | S1 : FIX\_RATIO(-32768,0) REND 2147483647, ATTENDU -2147483647 |
| R4 FIX\_RATIO : le signe du denominateur est ignore | oui | S1 : FIX\_RATIO(-32768,-32768) REND -65536, ATTENDU 65536 |
| R5 BORNE : pas de borne positive | oui | S1 : FIX\_RATIO(-32768,-1) LEVE UNE EXCEPTION, ATTENDU 2147483647 |
| R6 BORNE : la borne negative est -16#7FFFFFFF# | oui | S1 : FIX\_RATIO(-32768,1) REND -2147483647, ATTENDU -2147483648 |
| R7 FIX\_MUL : le produit est tronque | oui | S1 : FIX\_MUL(3,32768) REND 1, ATTENDU 2 |
| R8 FIX\_MUL : la demie va vers zero | oui | S1 : FIX\_MUL(3,32768) REND 1, ATTENDU 2 |
| R9 FIX\_MUL : le signe du produit est perdu | oui | S1 : FIX\_MUL(-3,32768) REND 2, ATTENDU -2 |
| R10 FIX\_ROUND : 16#7FFF# au lieu de 16#8000# (comme avant) | oui | S1 : FIX\_ROUND(-163840) REND -3, ATTENDU -2 |
| R11 FIX\_ROUND : un negatif est tronque vers zero | oui | S1 : FIX\_ROUND(-196609) REND -2, ATTENDU -3 |
| R12 FIX\_ROUND : pas de borne a 32767 | oui | S1 : FIX\_ROUND(2147483647) LEVE UNE EXCEPTION, ATTENDU 32767 |
| S1 NEW\_STRING : une chaine vide a une poignee | oui | S3 : NEW\_STRING D'UNE CHAINE VIDE NE REND PAS UNE POIGNEE NULLE |
| S2 NEW\_STRING : la longueur n'est pas posee | oui | S3 : NEW\_STRING D'UN CARACTERE : LA LONGUEUR EST 0, ATTENDU 1 |
| S3 NEW\_STRING : la chaine donnee est lue apres l'allocation | oui | S8 : NEW\_STRING D'UNE CHAINE QUI BOUGE : LE TEXTE EST "V]dkry'.5<CJQX\_fmt!)07>ELSZahov#+29@GNU\"..., ATTENDU "(/6=DKRY |
| S4 SET\_STRING : la chaine donnee est lue apres l'allocation (comme avant) | oui | S8 : SET\_STRING D'UNE CHAINE QUI BOUGE : LE TEXTE EST "????????????????????????????????????????"..., ATTENDU "(/6=DKRY` |
| S5 SET\_STRING : une poignee nulle et une chaine vide creent une poignee (comme avant) | oui | S3 : SET\_STRING D'UNE CHAINE VIDE A UNE POIGNEE NULLE NE LA LAISSE PAS NULLE |
| S6 SET\_STRING : la table ne change pas de taille | oui | S3 : SET\_STRING LEVE UNE EXCEPTION |
| S7 SET\_STRING : la longueur n'est pas posee | oui | S3 : SET\_STRING D'UNE POIGNEE NULLE : LA LONGUEUR EST 1431193408, ATTENDU 7 |
| S8 GET\_STRING lit une liste | oui | S3 : GET\_STRING : LA POIGNEE EST NULLE |
| S9 GET\_IND\_STRING : la liste absente est lue (comme avant) | oui | S3 : GET\_IND\_STRING(2999,1) LEVE UNE EXCEPTION, ATTENDU "" |
| S10 GET\_IND\_STRING : un indice nul ou negatif rend la premiere chaine (comme avant) | oui | S3 : GET\_IND\_STRING(2000,-1) REND 2 CARACTERES, ATTENDU 0 |
| S11 GET\_IND\_STRING : la boucle sort de la liste (comme avant) | oui | S3 : GET\_IND\_STRING(2000,7) LEVE UNE EXCEPTION, ATTENDU "" |
| S12 GET\_IND\_STRING : l'indice qui suit la derniere chaine est lu | oui | S3 : GET\_IND\_STRING(2000,6) LEVE UNE EXCEPTION, ATTENDU "" |
| S13 GET\_IND\_STRING : une chaine coupee par la fin de la liste est lue en entier | oui | S3 : GET\_IND\_STRING(2001,2) LEVE UNE EXCEPTION, ATTENDU "cdef" |
| S14 GET\_IND\_STRING : une chaine de trop est passee | oui | S3 : GET\_IND\_STRING(2000,1) REND 0 CARACTERES, ATTENDU 2 |
| S15 GET\_IND\_STRING : la longueur n'est pas remise a zero | oui | S3 : GET\_IND\_STRING(2000,-1) REND 77 CARACTERES, ATTENDU 0 |
| M1 MUNGER d'une poignee nulle | oui | S4 : MUNGER D'UNE POIGNEE NULLE LEVE UNE EXCEPTION |
| M2 MUNGER : une position au-dela de la fin est acceptee | oui | S4 : MUNGER( "bi",4, ""(1..0),1,0, "trop loin"(1..9),1,9 ) LEVE UNE EXCEPTION, ATTENDU 0 |
| M3 MUNGER : la position qui suit la fin est refusee | oui | S4 : MUNGER( "Voici LE rat LE chien",22, ""(1..0),1,0, " !"(1..2),1,2 ) REND 0, ATTENDU 24 |
| M4 MUNGER : la tranche de la cible n'est pas controlee | oui | S4 : MUNGER( "abcabc",1, "abc"(1..3),2,3, "z"(1..1),1,1 ) LEVE UNE EXCEPTION, ATTENDU 0 |
| M5 MUNGER : la recherche lit au-dela de la fin (comme avant) | oui | S4 : MUNGER( "le chat et le chien",1, "chiens"(1..6),1,6, ""(1..0),1,0 ) LEVE UNE EXCEPTION, ATTENDU 0 |
| M6 MUNGER : la recherche s'arrete une place trop tot | oui | S4 : MUNGER( "le chat et le chien",1, "chien"(1..5),1,5, ""(1..0),1,0 ) REND 0, ATTENDU 15 |
| M7 MUNGER : la recherche part du debut | oui | S4 : MUNGER( "le chat et le chien",2, "le"(1..2),1,2, ""(1..0),1,0 ) REND 1, ATTENDU 12 |
| M8 MUNGER : seul le premier caractere de la cible est compare | oui | S4 : MUNGER( "le chat et le chien",1, "chien"(1..5),1,5, ""(1..0),1,0 ) REND 4, ATTENDU 15 |
| M9 MUNGER : la cible est lue au debut de STR1, pas en S1 | oui | S4 : MUNGER( "le chat et le chien",1, "xxchatxx"(1..8),3,4, ""(1..0),1,0 ) REND 0, ATTENDU 4 |
| M10 MUNGER : une cible absente est remplacee quand meme | oui | S4 : MUNGER( "a",2, "bcab"(2..5),2,4, "aa"(4..5),4,2 ) LEVE UNE EXCEPTION, ATTENDU 0 |
| M11 MUNGER : pas de simple recherche (comme avant) | oui | S4 : MUNGER( "le chat et le chien",1, "le"(1..2),1,2, ""(1..0),1,0 ) : LA LONGUEUR EST 17, ATTENDU 19 |
| M12 MUNGER : L1 negatif ne va pas jusqu'a la fin | oui | S4 : MUNGER( "bien donc LE rat LE chien !",6, ""(1..0),1,-1, "fin"(1..3),1,3 ) LEVE UNE EXCEPTION, ATTENDU 9 |
| M13 MUNGER : une section qui depasse la fin n'est pas coupee | oui | S4 : MUNGER( "bien fin",3, ""(1..0),1,500, ""(1..0),1,0 ) LEVE UNE EXCEPTION, ATTENDU 3 |
| M14 MUNGER : la tranche de la remplacante n'est pas controlee | oui | S4 : MUNGER( "abcabc",1, "abc"(1..3),1,3, "z"(1..1),1,2 ) LEVE UNE EXCEPTION, ATTENDU 0 |
| M15 MUNGER rend la place du remplacement, pas celle qui le suit | oui | S4 : MUNGER( "le chat et le chien",1, "chat"(1..4),1,4, "cheval"(1..6),1,6 ) REND 4, ATTENDU 10 |
| M16 MUNGER : la cible est jugee sur STR1 seul (comme avant) | oui | S4 : MUNGER( "abcabcabc",2, "acc"(4..6),7,-1, "cbaca"(3..7),3,5 ) LEVE UNE EXCEPTION, ATTENDU 7 |
| M17 REMPLACE : la remplacante est lue apres le changement de taille (comme avant) | oui | S8 : MUNGER D'UNE CHAINE QUI BOUGE : LE TEXTE EST "debut =ELSZahov#\*18?GNU\cjqx%,3:AIPW^els"..., ATTENDU "debut ipw$+29 |
| M18 REMPLACE : la suite n'est pas decalee | oui | S4 : MUNGER( "le chat et le chien",1, "chat"(1..4),1,4, "cheval"(1..6),1,6 ) : LE TEXTE EST "le chevalt le chien??", ATT |
| M19 REMPLACE : la table n'est pas raccourcie | oui | S4 : MUNGER( "le cheval et le chien",1, "cheval"(1..6),1,6, "rat"(1..3),1,3 ) : LA TABLE A 21 ELEMENTS A PARTIR DE 1, AT |
| M20 REMPLACE : la table n'est pas agrandie | oui | S4 : MUNGER( "le chat et le chien",1, "chat"(1..4),1,4, "cheval"(1..6),1,6 ) LEVE UNE EXCEPTION, ATTENDU 10 |
| M21 REMPLACE : la longueur n'est pas mise a jour | oui | S4 : MUNGER( "le chat et le chien",1, "chat"(1..4),1,4, "cheval"(1..6),1,6 ) : LA LONGUEUR EST 19, ATTENDU 21 |
| P1 PACK\_BITS : une suite d'octets egaux s'arrete a 127 | oui | S5 : 128 OCTETS EGAUX : PACK\_BITS REND 4 OCTETS, ATTENDU 2 |
| P2 PACK\_BITS : une suite d'octets egaux va jusqu'a 129 | oui | S5 : 129 OCTETS EGAUX : LES 2 OCTETS DE PACK\_BITS NE REDONNENT PAS LES 129 DE LA SOURCE |
| P3 PACK\_BITS : l'octet de tete d'une suite est faux d'un | oui | S5 : LA SUITE CONNUE : LES 15 OCTETS DE PACK\_BITS NE REDONNENT PAS LES 24 DE LA SOURCE |
| P4 PACK\_BITS : un paquet d'octets tels quels va jusqu'a 129 | oui | S5 : 129 OCTETS DIFFERENTS : LES 130 OCTETS DE PACK\_BITS NE REDONNENT PAS LES 129 DE LA SOURCE |
| P5 PACK\_BITS : un paquet ne s'arrete pas devant une suite de trois | oui | S5 : LA SUITE CONNUE N'EST PAS COMPACTEE COMME DANS LA NOTE TECHNIQUE (24 OCTETS, ATTENDU 15) |
| P6 PACK\_BITS : l'octet de tete d'un paquet est son nombre | oui | S5 : LA SUITE CONNUE : LES 15 OCTETS DE PACK\_BITS NE REDONNENT PAS LES 24 DE LA SOURCE |
| P7 PACK\_BITS : le pointeur de la source n'avance pas | oui | S5 : LA SUITE CONNUE : PACK\_BITS AVANCE LA SOURCE DE 0, ATTENDU 24 |
| P8 PACK\_BITS : le pointeur de la destination n'avance pas | oui | S5 : LA SUITE CONNUE : PACK\_BITS ECRIT HORS DE CE QU'IL REND (0 OCTETS) |
| P9 PACK\_BITS : une taille negative n'est pas refusee | oui | S5 : PACK\_BITS OU UNPACK\_BITS D'UNE TAILLE NULLE OU NEGATIVE LEVE UNE EXCEPTION |
| P10 PACK\_BITS : une suite de deux octets egaux est compactee | **non** |  |
| U1 UNPACK\_BITS : un paquet de T octets au lieu de T + 1 | oui | S5 : LA SUITE CONNUE : UNPACK\_BITS AVANCE LA SOURCE DE 25 ET LA DESTINATION DE 24, ATTENDU 15 ET 24 |
| U2 UNPACK\_BITS : une suite de 256 - T octets | oui | S5 : LA SUITE CONNUE : UNPACK\_BITS AVANCE LA SOURCE DE 19 ET LA DESTINATION DE 24, ATTENDU 15 ET 24 |
| U3 UNPACK\_BITS : l'octet de tete 16#80# est une suite | oui | S5 : UN OCTET DE TETE 16#80# : UNPACK\_BITS AVANCE LA SOURCE DE 2 ET LA DESTINATION DE 3, ATTENDU 3 ET 3 |
| U4 UNPACK\_BITS : un paquet n'est pas coupe a la taille demandee | oui | S5 : DES OCTETS TELS QUELS COUPES PAR LA TAILLE DEMANDEE : UNPACK\_BITS AVANCE LA SOURCE DE 5 ET LA DESTINATION DE 4, AT |
| U5 UNPACK\_BITS : une suite n'est pas coupee a la taille demandee | oui | S5 : UNE SUITE COUPEE PAR LA TAILLE DEMANDEE : UNPACK\_BITS AVANCE LA SOURCE DE 2 ET LA DESTINATION DE 3, ATTENDU 2 ET 2 |
| U6 UNPACK\_BITS : le pointeur de la source n'avance pas | oui | S5 : LA SUITE CONNUE : UNPACK\_BITS AVANCE LA SOURCE DE 0 ET LA DESTINATION DE 24, ATTENDU 15 ET 24 |
| U7 UNPACK\_BITS : le pointeur de la destination n'avance pas | oui | S5 : LA SUITE CONNUE : UNPACK\_BITS AVANCE LA SOURCE DE 15 ET LA DESTINATION DE 0, ATTENDU 15 ET 24 |
| B1 les bits d'un octet sont comptes depuis le poids fort (68000) | oui | S2 : AU DEPART : BIT\_TST DU BIT 2 REND TRUE |
| B2 l'octet du bit est mal place | oui | S2 : AU DEPART : BIT\_TST DU BIT 8 REND FALSE |
| B3 BIT\_TST d'un numero negatif | oui | S2 : UN NUMERO DE BIT NEGATIF LEVE UNE EXCEPTION |
| B4 BIT\_SET d'un numero negatif | oui | S2 : BIT\_SET D'UN NUMERO DE BIT NEGATIF : L'OCTET-1 VAUT 1, ATTENDU 0 |
| B5 BIT\_SET d'un bit deja mis l'ajoute encore | oui | S2 : BIT\_SET DU BIT 89 : L'OCTET 11 VAUT 201, ATTENDU 199 |
| B6 BIT\_CLR d'un numero negatif | oui | S2 : BIT\_CLR D'UN NUMERO DE BIT NEGATIF : L'OCTET-1 VAUT 254, ATTENDU 255 |
| B7 BIT\_CLR d'un bit deja ote le retranche encore | oui | S2 : BIT\_SET OU BIT\_CLR DU BIT 295 LEVE UNE EXCEPTION |
| B8 BIT\_AND fait un OU | oui | S2 : BIT\_AND(3855,255) REND 4095, ATTENDU 15 |
| B9 BIT\_OR fait un OU exclusif | oui | S2 : BIT\_OR(3855,255) REND 4080, ATTENDU 4095 |
| B10 BIT\_XOR fait un OU | oui | S2 : BIT\_XOR(3855,255) REND 4095, ATTENDU 4080 |
| B11 BIT\_NOT n'inverse pas | oui | S2 : BIT\_NOT(3855,255) REND 3855, ATTENDU -3856 |
| B12 BIT\_SHIFT : le compte est pris modulo 31 | oui | S2 : BIT\_SHIFT(-1,-70) REND 16777215, ATTENDU 67108863 |
| B13 BIT\_SHIFT : le compte n'est pas pris modulo 32 | oui | S2 : BIT\_SHIFT(1,-63) LEVE UNE EXCEPTION |
| B14 BIT\_SHIFT : le sens est inverse | oui | S2 : BIT\_SHIFT(1,-70) REND 64, ATTENDU 0 |
| B15 BIT\_SHIFT : a droite, le signe est garde | oui | S2 : BIT\_SHIFT(-1,-70) REND 0, ATTENDU 67108863 |
| B16 HI\_WORD rend le mot faible | oui | S2 : HI\_WORD(3855,255) REND 3855, ATTENDU 0 |
| B17 LO\_WORD rend un mot decale | oui | S2 : LO\_WORD(3855,255) REND 1927, ATTENDU 3855 |
| B18 LONG\_MUL : les deux moities sont echangees | oui | S2 : LONG\_MUL(1,1) REND (1,0), ATTENDU (0,1) |
| B19 LONG\_MUL : la moitie haute est tronquee vers zero | oui | S2 : LONG\_MUL(-1,1) REND (0,-1), ATTENDU (-1,-1) |
| B20 DELTA\_POINT : H a la place de V | oui | S2 : DELTA\_POINT((5,7),(2,3)) REND 196611, ATTENDU 262147 |
| B21 DELTA\_POINT : PTB - PTA pour H | oui | S2 : DELTA\_POINT((5,7),(2,3)) REND 327677, ATTENDU 262147 |
| B22 MOT : le signe du mot n'est pas rendu | oui | S2 : UNE OPERATION LOGIQUE SUR -1 ET 0 LEVE UNE EXCEPTION |
| B23 SIGNE : le signe des 32 bits n'est pas rendu | oui | S2 : BIT\_SHIFT(-1,-64) LEVE UNE EXCEPTION |
| A1 la tangente de 21 degres est fausse de 0,4 % | oui | S6 : SLOPE\_FROM\_ANGLE(21) REND -25257 : PT\_TO\_ANGLE VOIT LES ANGLES 21 ET 21 DE PART ET D'AUTRE DE CETTE PENTE, ATTE |
| A2 la tangente de 77 degres est fausse de 0,035 % | oui | S6 : SLOPE\_FROM\_ANGLE(77) REND -283968 : PT\_TO\_ANGLE VOIT LES ANGLES 77 ET 77 DE PART ET D'AUTRE DE CETTE PENTE, ATT |
| A3 la tangente de 19,5 degres est fausse de 1,3 % | oui | S6 : ANGLE\_FROM\_SLOPE PASSE DE 19 A 20 DEGRES A LA PENTE -23508, QUI N'EST PAS CELLE DU DEMI-DEGRE |
| A4 la tangente de 89,5 degres est fausse de 1,3 % | oui | S6 : ANGLE\_FROM\_SLOPE PASSE DE 89 A 90 DEGRES A LA PENTE -7609682, QUI N'EST PAS CELLE DU DEMI-DEGRE |
| A5 SLOPE\_FROM\_ANGLE : la pente est positive avant 90 degres | oui | S6 : SLOPE\_FROM\_ANGLE(45) REND 65536, ATTENDU -65536 |
| A6 SLOPE\_FROM\_ANGLE : l'angle est pris modulo 360 | oui | S6 : SLOPE\_FROM\_ANGLE LEVE UNE EXCEPTION |
| A7 SLOPE\_FROM\_ANGLE : 90 degres rend le plus grand fixe | oui | S6 : SLOPE\_FROM\_ANGLE(90) REND 2147483647, ATTENDU LE PLUS PETIT FIXE |
| A8 SLOPE\_FROM\_ANGLE : la pente est negative apres 90 degres | oui | S6 : SLOPE\_FROM\_ANGLE(135) REND -65536, ATTENDU 65536 |
| A9 ANGLE\_FROM\_SLOPE : une pente infime et negative rend 0 | oui | S6 : ANGLE\_FROM\_SLOPE D'UNE PENTE INFIME NE REND PAS 180 |
| A10 ANGLE\_FROM\_SLOPE : le signe est inverse | oui | S6 : ANGLE\_FROM\_SLOPE DE -1 ET DE 1 REND 135 ET 45, ATTENDU 45 ET 135 |
| A11 ANGLE\_FROM\_SLOPE : l'angle est tronque, pas arrondi | oui | S6 : ANGLE\_FROM\_SLOPE(0) REND 179, ATTENDU 180 |
| A12 ANGLE\_FROM\_SLOPE : jamais 90 | oui | S6 : ANGLE\_FROM\_SLOPE D'UNE PENTE EXTREME NE REND PAS 90 |
| I1 PLOT\_ICON d'une icone nulle (comme avant) | oui | S7 : UNE ICONE NULLE : PLOT\_ICON LEVE UNE EXCEPTION |
| I2 PLOT\_ICON : une icone purgee n'est pas relue | oui | S7 : L'ICONE DU BANC PURGEE : 326 PIXELS NE SONT PAS CEUX DE L'ICONE |
| I3 PLOT\_ICON : une icone vide est lue (comme avant) | oui | S7 : UNE ICONE VIDEE DE SES DONNEES : PLOT\_ICON LEVE UNE EXCEPTION |
| I4 PLOT\_ICON : le masque est le dessin | oui | S7 : L'ICONE DU BANC : 283 PIXELS NE SONT PAS CEUX DE L'ICONE |
| I5 PLOT\_ICON : COPY\_MASK recoit l'adresse du bloc de l'icone (comme avant) | **non** |  |
| I6 GET\_ICON lit un autre type | oui | S7 : GET\_ICON NE REND PAS L'ICONE DU BANC |
| I7 GET\_IND\_PATTERN : la liste absente est lue (comme avant) | oui | S7 : GET\_IND\_PATTERN(2999,1) LEVE UNE EXCEPTION |
| I8 GET\_IND\_PATTERN : l'indice 0 est accepte | oui | S7 : GET\_IND\_PATTERN(2003,0) LEVE UNE EXCEPTION |
| I9 GET\_IND\_PATTERN : l'indice qui suit le dernier est accepte | oui | S7 : GET\_IND\_PATTERN(2003,4) LEVE UNE EXCEPTION |
| I10 GET\_IND\_PATTERN : hors de la liste, le motif est noir | oui | S7 : GET\_IND\_PATTERN(2003,0) NE REND PAS LE MOTIF ATTENDU |
| I11 SCREEN\_RES rend 75 en vertical | oui | S7 : SCREEN\_RES REND 72 ET 75 |
| I12 GET\_PATTERN lit une liste | oui | S7 : GET\_PATTERN NE REND PAS LE MOTIF DU BANC |
| I13 GET\_CURSOR lit un autre type | oui | S7 : GET\_CURSOR NE REND PAS LES CURSEURS DE LA ROM |
| C1 SHIELD\_CURSOR ajoute le decalage | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE AMENE SUR LE CURSEUR PAR LE DECALAGE : LE CURSEUR EST TRUE (VISIBLE) |
| C2 SHIELD\_CURSOR ignore le decalage | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE AMENE SUR LE CURSEUR PAR LE DECALAGE : LE CURSEUR EST TRUE (VISIBLE) |
| C3 HIDE\_CURSOR\_IN cache toujours le curseur (c'est HIDE\_CURSOR) | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE LOIN DU CURSEUR : LE CURSEUR EST FALSE (VISIBLE) |
| C4 HIDE\_CURSOR\_IN ne cache jamais le curseur | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE AUTOUR DU CURSEUR : LE CURSEUR EST TRUE (VISIBLE) |
| C5 le curseur touche un rectangle colle a sa droite | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE CONTRE LE BORD DROIT DU CURSEUR : LE CURSEUR EST FALSE (VISIBLE) |
| C6 le curseur touche un rectangle colle a sa gauche | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE CONTRE LE BORD GAUCHE DU CURSEUR : LE CURSEUR EST FALSE (VISIBLE) |
| C7 le curseur touche un rectangle colle sous lui | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE CONTRE LE BAS DU CURSEUR : LE CURSEUR EST FALSE (VISIBLE) |
| C8 le curseur touche un rectangle colle au-dessus | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE CONTRE LE HAUT DU CURSEUR : LE CURSEUR EST FALSE (VISIBLE) |
| C9 un rectangle vide touche le curseur | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE VIDE : LE CURSEUR EST FALSE (VISIBLE) |
| C10 le niveau ne descend pas quand le curseur ne touche pas le rectangle | oui | S9 : APRES HIDE\_CURSOR ET SHIELD\_CURSOR, UN SEUL SHOW\_CURSOR REMONTRE LE CURSEUR |
| C11 la largeur visible du curseur n'est pas comptee | oui | S9 : SHIELD\_CURSOR, UN RECTANGLE QUI MORD LE BORD DROIT DU CURSEUR : LE CURSEUR EST TRUE (VISIBLE) |

**122 mutations sur 124 sont vues.**

Les deux mutations qui ne sont pas vues ne changent rien qu'un banc puisse voir :

- **I5** (`PLOT_ICON` donne à `COPY_MASK` l'adresse du bloc de l'icône, comme avant) : le moteur de `COPY_MASK` copie la source et le masque avant toute allocation dans la zone ; le bloc a beau être déplacé et son ancienne place écrasée, le tracé est juste. C'est le défaut annoncé par la préparation qui ne se reproduit pas (6r.1) ; la copie faite par `PLOT_ICON` est une précaution, pas une correction.
- **P10** (`PACK_BITS` compacte aussi une suite de deux octets égaux) : c'est un autre codage valable, que `UNPACK_BITS` et le décodeur du banc relisent, et qui tient sous le pire d'Inside Macintosh. Le banc ne fixe la forme compactée que par la suite de la note technique, qui n'a pas de suite de deux.

**S3** (`NEW_STRING` lit la chaîne donnée après l'allocation) n'était pas vue au premier passage : GNAT passait une copie de la conversion `STRING( H.all.all.T( 1 .. N ) )`. Le banc donne maintenant la chaîne par une vue posée sur le bloc ; S3, S4 et M17 ont été rejouées (`docs6r/mutations_reprises_1.txt`) et sont vues.

## 6r.7 La régression

Les 46 scénarios de `scripts/essai_x11.sh`, puis les six persistances et le banc du catalogue, sur le lot 6r : **aucun défaut**. 43 scénarios finissent système vivant, comme prévu ; `arret`, `barres` et `refus` finissent sur le code 0, volumes et fichiers de ressources cohérents ; les six persistances rendent un volume cohérent ; le catalogue : 0 échec. Il n'y a pas de nouveau scénario : rien de ce lot ne se voit dans le Bureau.

Les mêmes scénarios ont été joués sur le lot 6q (la base avec le banc), et les captures comparées une à une : **386 captures, 44 différentes**, toutes par l'heure des deux passages ou par la recompilation :

| Captures | Écart | |
|---|---|---|
| 29 | L'heure de l'accessoire Horloge : `barres` 10, `accessoires` 11, `multiprogramme` 8 | l'heure |
| 14 | Les dates et heures des fenêtres d'informations (`liasse` 6, `infos` 3, `application` 2, `lancements` 2, `commandes` 1), et dans celles de Bonjour la taille du fichier : 1259 octets au lieu de 1224 | l'heure ; Bonjour est recompilé avec l'interface du lot (le saut de `HIDE_CURSOR_IN`, 35 octets) |
| 1 | Le trait d'insertion d'une capture de `fichiers` | le clignotement |

Aucune autre capture ne diffère : les icônes du Bureau et des dialogues (`PLOT_ICON`), les titres des fenêtres et des contrôles (`NEW_STRING`, `SET_STRING`), le curseur.

Sur le lot 6q, quatre scénarios ont dû être rejoués seuls : les trois premiers (`bureau`, `menus`, `ouvrir`) avaient des captures noires, prises pendant que la machine construisait autre chose, et `double_clic` n'avait rien rendu, coupé par un arrêt de la session ; rejoués, leurs captures sont identiques à celles du lot 6r.

Le patch a été appliqué sur un arbre de travail neuf de `2a032e6` : il s'applique, donne le même arbre que le lot, le système s'y construit sans erreur et le banc y passe (deux graines, les neuf scènes).

## 6r.8 Points à valider

Rien ici ne bloque ; ce sont les choix faits pendant le lot, à garder ou à changer.

1. **L'arrondi de `FIX_RATIO` et de `FIX_MUL`** : au plus près, la demie s'éloignant de zéro (le Macintosh à 68000). L'autre choix connu est celui du PowerPC, la demie vers le haut (−1,5 unité donne −1 au lieu de −2).
2. **`FIX_RATIO` avec un dénominateur nul** rend 16#7FFFFFFF#, ou son opposé −16#7FFFFFFF# pour un numérateur négatif : c'est ce que faisait le lot 6q. Inside Macintosh (pour `FixDiv`) donne −2³¹ dans ce cas.
3. **`FIX_ROUND` est borné à 32767** pour un fixe au-delà de 32767,5 (il n'y a pas d'entier de 16 bits plus proche).
4. **Un numéro de bit négatif** ne fait rien, et `BIT_TST` rend faux. Sur le Macintosh il désigne un bit avant l'adresse donnée.
5. **`BIT_SHIFT` prend le compte modulo 32** (Inside Macintosh) : un compte de 32 ne décale pas, 33 décale de 1. La référence de TAHX fait d'un décalage trop grand une faute ; l'autre choix serait de rendre 0 à partir de 32.
6. **`LONG_MUL` et `INT_64_BIT`** : le type garde ses deux champs dans l'ordre d'Inside Macintosh, `HI_LONG` puis `LO_LONG`. En mémoire, sur une machine qui range le poids faible d'abord, ce n'est donc pas l'image d'un entier de 64 bits (il faudrait `LO_LONG` en premier). Les champs sont nommés, le résultat est sans ambiguïté ; à changer seulement si tu veux poser un `LONG_LONG` dessus.
7. **`DELTA_POINT`** : V dans le mot de poids fort, H dans le mot de poids faible, chaque différence prise modulo 65536 sans exception.
8. **`SET_STRING` et la chaîne vide** : une poignée nulle reste nulle (elle recevait un bloc vide) ; une poignée qui existe est gardée, avec une longueur 0.
9. **`MUNGER`** : la chaîne vide tient lieu du pointeur nul. Avec une cible, `STR2` vide demande la simple recherche — pour **supprimer** la cible il faut donc une `STR2` non vide et `L2 = 0`. Sans cible (`STR1` vide ou `L1 <= 0`), `L2 = 0` supprime la section, quelle que soit `STR2`. Les arguments faux (position trop loin, tranche qui sort de sa chaîne) rendent 0 sans exception ; une section trop longue est coupée à la fin.
10. **`PACK_BITS`** ne compacte que les suites de trois octets égaux et plus (une suite de deux reste telle quelle) et accepte jusqu'à 32767 octets. **`UNPACK_BITS`** : le paramètre renommé `DST_BYTES`, et la lecture qui s'arrête au milieu d'un paquet quand la taille demandée est atteinte.
11. **`SLOPE_FROM_ANGLE( 90 )` rend le plus petit fixe** (la pente est infinie ; le plus grand ferait aussi l'affaire). **`ANGLE_FROM_SLOPE` arrondit au degré le plus proche**, par une seconde table de 90 tangentes.
12. **`GET_IND_PATTERN` hors de la liste rend le motif blanc** (il faut bien donner une valeur au paramètre `out`).
13. **`PLOT_ICON` relit une icône purgée** (`LOAD_RESOURCE`) avant de la tracer.
14. **L'entrée `DRAW.HIDE_CURSOR_IN` (119)** : son nom, sa place dans `DRAW`, et le fait d'ajouter une entrée d'interface pour une routine que personne n'appelle encore. Sans elle, `SHIELD_CURSOR` ne pouvait être qu'un `HIDE_CURSOR` (le curseur effacé même loin du rectangle).
15. **Les chaînes données sont copiées sur la pile** (`NEW_STRING`, `SET_STRING`, la remplaçante de `MUNGER`) : une chaîne de N caractères demande N octets de pile le temps de l'appel.
16. **Les routines du volume IV** (`FIX_DIV`, `FRAC_MUL`, `FRAC_DIV`, `FIX_2_LONG`, `LONG_2_FIX`, `FIX_2_FRAC`…) : à ajouter à la spécification, ou non ? `FIXFRACDIV`, qui était en commentaire, est retiré avec le Pascal.
17. **`DIALOGS.CHAINE_DE`** peut redevenir un appel de `GET_IND_STRING` ; je ne l'ai pas fait pour ne pas toucher au lot 6q.

## Outils

`outils_claude_6s.tar.gz` contient `/home/claude/tools` : le banc et le corps écrits à plat (`ou6r/b1.adb` à `b3.adb`, `c0.adb`, `c1.adb`, `spec_tool_utils.txt`), `pose6r.sh` et `fix6r.py` qui les posent, `rejoue6r.sh`, `avant6r.sh`, `apres6r.sh`, `mutations6r.py`, `voisins6r.sh`, `regression_base6r.sh`, `compare6r.sh`, `enchaine6r.sh`, `doc6r.sh` et les modèles de ces textes, les relevés (`docs6r/`, avec le journal `NOTES_6R.md`), et `LISEZMOI.md`.
