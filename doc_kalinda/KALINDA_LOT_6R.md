# KALINDA — Lot 6r : revue de `TOOL_UTILS`

Base : ton commit `2a032e6` (« revue DIALOGS ok », identique au lot 6q). Patch : `KALINDA_LOT_6R.patch` (`git diff -M --binary 2a032e6 lot6r`), 11 fichiers (+2682 / −715 lignes).

`src/impl_sys/kalinda-tool_utils-impl.adb` est récrit en entier (il est donné dans `KALINDA_LOT_6R_MODULE_1.md` et `_2.md`) : il n'en restait presque rien à garder, dix-sept routines étaient vides et le fichier portait encore cent lignes du Pascal de 2009. Le reste est petit : les routines du paquetage `TOOL_UTILS` de `kalinda.ads` (mêmes profils, commentés ; le troisième paramètre de `UNPACK_BITS` change de nom), et **une entrée de plus dans `DRAW`**, `HIDE_CURSOR_IN` (119), dont `SHIELD_CURSOR` a besoin.

Tes quatre décisions sont faites comme tu les as prises :

1. **Les dix-sept routines vides sont écrites**, selon Inside Macintosh : `BIT_TST`, `BIT_SET`, `BIT_CLR`, `BIT_AND`, `BIT_OR`, `BIT_XOR`, `BIT_NOT`, `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `LONG_MUL`, `PACK_BITS`, `UNPACK_BITS`, `SHIELD_CURSOR`, `DELTA_POINT`, `SLOPE_FROM_ANGLE`, `ANGLE_FROM_SLOPE`.
2. **Les bits sont numérotés comme dans TAHX** : le bit N est le bit N mod 8 de l'octet d'adresse `BYTE_PTR + N / 8`, le bit 0 d'un octet étant son bit de poids faible. C'est le bit de poids 2ᴺ d'un entier rangé poids faible d'abord, et c'est ce que faisait le Pascal de 2009.
3. **`NEW_STRING` d'une chaîne vide rend une poignée nulle** ; la règle est écrite dans la spécification.
4. **`MUNGER` garde la convention de KALINDA** : les positions comptent à partir de 1, 0 quand la cible n'est pas trouvée ; le profil ne change pas.

## Méthode

Comme aux lots 6n à 6q : lecture du module et de ses appelants, puis un banc qui tient la place du Bureau (`scripts/essai_outils.sh`, neuf scènes). Ici le banc ne tient pas l'état d'un objet : il compare **chaque routine à un modèle écrit à part**, qui ne se sert pas d'elle — la virgule fixe et les entiers longs contre un calcul sur 64 bits, les bits contre un tableau d'octets, les chaînes et `MUNGER` contre des chaînes Ada, `PACK_BITS` contre un décodeur du banc et la suite connue de la note technique 1023 d'Apple, les angles contre `PT_TO_ANGLE` (lot 6d) et la formule de l'angle double, les icônes contre leurs bits (dans un plan en mémoire, à l'écran, en zone serrée), `SHIELD_CURSOR` contre le curseur lu à l'écran pendant que le script déplace le pointeur.

Joué sur le lot 6q, le banc échoue dans **les neuf scènes** (11699 échecs pour une graine), et sur les dix graines. Puis la correction, les mutations (124, dont 122 vues), les bancs voisins, la régression complète (46 scénarios) et la comparaison de ses captures avec celles de la base.

## 6r.1 Ce que la revue a trouvé

La colonne de droite dit où le banc le montre sur le lot 6q (S1 à S9 : ses scènes). « Lecture » : le défaut se lit dans le source et ne peut pas être joué.

| | Défaut du lot 6q | Vu |
|---|---|---|
| 1 | **`FIX_RATIO` levait `CONSTRAINT_ERROR` dès qu'un argument valait −32768** (l'opposé est pris sur 16 bits), et **tronquait** le quotient : 2/3 donnait 43690 au lieu de 43691. | S1 |
| 2 | **`FIX_MUL` levait `CONSTRAINT_ERROR` pour des opérandes ordinaires** : ses produits partiels (`FA * FB`, `FA * EB + EA * FB`) sont calculés sur 32 bits et les dépassent dès que les deux parties fractionnaires sont grandes ; l'opposé de −2³¹ débordait aussi ; le résultat était tronqué, et le paramètre `DECALVIRGULE` de `FIX_FRAC_MUL` ne servait pas. | S1 |
| 3 | **`FIX_ROUND` ajoutait 16#7FFF# au lieu de 16#8000#** : 0,5 était arrondi à 0 (Inside Macintosh : 1), 1,5 à 1 ; l'opposé de −2³¹ débordait, et un fixe au-delà de 32767,5 aussi. | S1 |
| 4 | **`SET_STRING` écrivait aux indices de la chaîne reçue** (`T( A .. B )`) : pour une tranche ou une chaîne qui ne commence pas à 1, `CONSTRAINT_ERROR` ou un texte décalé. Relevé aux lots 6o et 6q, qui l'avaient contourné. | S3 |
| 5 | **`GET_IND_STRING` déréférençait une liste absente** ; un indice nul ou négatif rendait la première chaîne ; un indice au-delà de la liste mettait la longueur à 0 puis continuait, et lisait hors du bloc. | S3 |
| 6 | **`MUNGER`** : une poignée nulle ; la cible jugée « vide » sur `STR1 = ""` et non sur `L1` (avec `L1 = 0` et une chaîne, `L : NATURAL := L1 - 1` levait `CONSTRAINT_ERROR`) ; la comparaison lisait au-delà de la fin du texte ; aucune borne contrôlée (`START_POS`, `S1`, `S2`, `L2`, une section qui dépasse la fin) ; **la simple recherche ne pouvait pas être demandée** (elle était attendue pour `L2 < 0`, et `L2` est un `NATURAL`) ; une étiquette `<<TROUVE>>` sans emploi. | S4 |
| 7 | **`PACK_BITS` échangeait ses deux pointeurs** (« juste là pour éviter des warnings ») ; `UNPACK_BITS` était vide. | S5 |
| 8 | **`BIT_TST` rendait toujours vrai** ; `BIT_SET` et `BIT_CLR` étaient vides ; `BIT_AND`, `BIT_OR`, `BIT_XOR`, `BIT_NOT`, `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `DELTA_POINT`, `SLOPE_FROM_ANGLE`, `ANGLE_FROM_SLOPE` rendaient 0 ; `LONG_MUL` rendait (0, 0) ; `SHIELD_CURSOR` était vide. | S2, S6, S9 |
| 9 | **`PLOT_ICON` d'une icône nulle ou vidée de ses données levait `CONSTRAINT_ERROR`** ; une icône purgée n'était pas relue. | S7 |
| 10 | **`GET_IND_PATTERN` déréférençait une liste absente**, et levait `CONSTRAINT_ERROR` pour un indice hors de la liste. | S7 |
| 11 | **Une chaîne donnée en argument était relue après une allocation.** Si cette chaîne est elle-même dans un bloc relogeable (le texte d'une autre poignée), l'allocation peut déplacer le bloc : `NEW_STRING`, `SET_STRING` et `MUNGER` copiaient alors ce qui se trouve à son ancienne place. Trouvé par le banc, pas à la lecture. | S8 |
| 12 | **L'élaboration posait la table de saut sans le test `DISPATCH.INSTALLER_LES_IMPL`** que font les autres modules. | lecture |
| 13 | **Cent lignes du Pascal de 2009 en commentaire** à la fin du fichier, et `FIXFRACDIV` au milieu (état des lieux, § 4). | lecture |

Un défaut annoncé par la préparation **ne se reproduit pas** : `PLOT_ICON` donnait à `COPY_MASK` l'adresse des données de l'icône, un bloc relogeable non verrouillé. Le banc déplace bien ce bloc pendant le tracé et écrase son ancienne place : l'icône reste juste, parce que le moteur de `COPY_MASK` (lot 6e) copie la source et le masque avant toute allocation dans la zone. Le nouveau `PLOT_ICON` part quand même d'une copie de l'icône : il ne dépend plus de cet ordre.

## 6r.2 Les règles depuis le lot 6r

### La virgule fixe

- Tous les calculs passent par `LONG_LONG` (64 bits) : aucun résultat intermédiaire ne déborde, plus aucune exception.
- **`FIX_RATIO` et `FIX_MUL` arrondissent au plus près, la demie s'éloignant de zéro** (c'est le comportement du Macintosh à 68000 ; sur PowerPC la demie va vers le haut). Ils sont **bornés** : 16#7FFFFFFF# au plus, −2³¹ au moins. Un dénominateur nul rend le plus grand fixe du signe du numérateur (16#7FFFFFFF# ou son opposé, comme avant).
- **`FIX_ROUND` rend l'entier le plus proche, la demie vers le haut** (4,5 donne 5, −3,5 donne −3 : Inside Macintosh), borné à 32767.

### Les bits et les entiers longs

- `BIT_TST`, `BIT_SET`, `BIT_CLR` : ta décision 2. Un numéro de bit négatif ne fait rien, et `BIT_TST` rend faux.
- `BIT_AND`, `BIT_OR`, `BIT_XOR`, `BIT_NOT` portent sur les 32 bits de la valeur (un tableau de 32 booléens posé sur le `LONG`).
- **`BIT_SHIFT`** décale vers les poids forts si le compte est positif, vers les poids faibles s'il est négatif, de `abs COUNT mod 32` positions (Inside Macintosh) ; des zéros entrent, le signe n'est pas propagé. Le calcul est fait sur 64 bits.
- `HI_WORD` et `LO_WORD` : les 16 bits de poids fort et de poids faible de la valeur, sans égard à l'ordre des octets.
- **`LONG_MUL`** : le produit sur 64 bits ; `HI_LONG` en porte les 32 bits de poids fort (et le signe), `LO_LONG` les 32 bits de poids faible.
- **`DELTA_POINT`** rend `PTA - PTB` : la différence des V dans les 16 bits de poids fort, celle des H dans les 16 bits de poids faible, chacune modulo 65536. C'est l'image en mémoire d'un `POINT` de KALINDA (H puis V, poids faible d'abord).

### Les chaînes

- Une chaîne est un bloc relogeable : sa longueur en en-tête (`E`), ses caractères dans la table à partir de l'indice 1, et la table a la taille de la chaîne.
- **Une chaîne donnée en argument est copiée avant toute allocation** (`NEW_STRING`, `SET_STRING`, la remplaçante de `MUNGER`).
- `NEW_STRING` d'une chaîne vide rend une poignée nulle (ta décision 3). `SET_STRING` suit : une poignée nulle et une chaîne vide, elle reste nulle ; une poignée qui existe est gardée, même pour une chaîne vide (longueur 0).
- `GET_STRING`, `GET_ICON`, `GET_PATTERN`, `GET_CURSOR`, `GET_PICTURE` rendent une poignée nulle si la ressource manque (c'était déjà le cas).
- **`GET_IND_STRING`** rend une chaîne vide si la liste manque ou si l'indice en sort ; une chaîne que la fin de la liste coupe est rendue coupée.

### `MUNGER`

Ta décision 4, et pour le reste Inside Macintosh (`Munger`), **la chaîne vide tenant lieu du pointeur nul du Macintosh** :

- **avec une cible**, `STR1( S1 .. S1 + L1 - 1 )` (`STR1` non vide et `L1 > 0`) : sa première place à partir de `START_POS` est cherchée ; absente, `MUNGER` rend 0. Si `STR2` est vide, c'est une **simple recherche** : `MUNGER` rend cette place. Sinon la cible est remplacée par `STR2( S2 .. S2 + L2 - 1 )` ; `L2 = 0` la supprime ;
- **sans cible** (`STR1` vide, ou `L1 <= 0`) : la section de `L1` caractères à partir de `START_POS` est remplacée de même ; `L1 < 0`, elle va jusqu'à la fin ; `L1 = 0`, c'est une insertion ; une section qui dépasse la fin est coupée à la fin ;
- `MUNGER` rend la position qui suit le remplacement ;
- il ne fait rien et rend 0 pour une poignée nulle, une position au-delà de la fin plus un (`START_POS = longueur + 1` ajoute à la fin), une tranche qui sort de sa chaîne.

`S1` et `S2` sont des indices de `STR1` et de `STR2`, pas des rangs : pour une chaîne qui ne commence pas à 1, le premier caractère est en `STR1'FIRST`.

### `PACK_BITS` et `UNPACK_BITS`

- Le format est celui du Macintosh : un octet de tête T < 128 annonce T + 1 octets tels quels ; T > 128, l'octet suivant répété 257 − T fois ; 128 ne veut rien dire et est sauté.
- **`PACK_BITS`** compacte une suite de 3 à 128 octets égaux en deux octets, et recopie les autres par paquets de 1 à 128. `SRC_BYTES` va jusqu'à 32767 (le Macintosh Plus s'arrêtait à 127). Au pire, `N + ( N + 127 ) / 128` octets sont écrits. Les deux pointeurs sont avancés.
- **`UNPACK_BITS`** : son troisième paramètre est la taille **décompactée** (`dstBytes` d'Inside Macintosh) ; il s'appelle maintenant `DST_BYTES`. La lecture s'arrête dès que ces octets sont rendus, même au milieu d'un paquet. Les deux pointeurs sont avancés de ce qui a été lu et écrit.
- Une taille nulle ou négative ne fait rien.

### Les angles

- **`SLOPE_FROM_ANGLE`** rend la pente `DH / DV` d'une droite d'angle donné : l'angle en degrés, 0 en haut, 90 à droite, pris modulo 180 ; V croît vers le bas, la pente est donc l'opposé de la tangente (45 donne −1, 135 donne 1). Elle est lue dans une table de 90 tangentes en virgule fixe. À 90 degrés elle est infinie : le plus petit fixe.
- **`ANGLE_FROM_SLOPE`** rend l'angle, de 1 à 180, **au degré le plus proche** (Inside Macintosh ne promet qu'un degré près) : une seconde table donne la tangente des demi-degrés. Une pente nulle rend 180, jamais 0. `ANGLE_FROM_SLOPE( SLOPE_FROM_ANGLE( X ) )` rend X pour X de 1 à 179.

### Les icônes, les motifs, le curseur

- **`PLOT_ICON`** : une icône nulle n'est pas tracée ; une icône purgée est relue si c'est une ressource, sinon elle n'est pas tracée. Le tracé part d'une copie de l'icône et du plan du port.
- **`GET_IND_PATTERN`** rend le motif blanc si la liste manque ou si l'indice en sort.
- **`SHIELD_CURSOR`** (`ShieldCursor` d'Inside Macintosh) : le rectangle est ramené à l'écran en lui retranchant `OFFSET_PT` — (0, 0) s'il est déjà en coordonnées d'écran, le coin de `PORT_BITS.BOUNDS` s'il est en coordonnées du port. Le curseur descend d'un niveau, comme avec `HIDE_CURSOR` ; il n'est effacé tout de suite que si son image touche le rectangle, sinon il reste visible tant que la souris ne bouge pas, et il est effacé à son premier mouvement. `SHOW_CURSOR` le remonte.

### Rien ne casse

Une poignée nulle, une ressource absente, un indice hors d'une liste, un numéro de bit ou une taille négatifs ne font rien (c'était `CONSTRAINT_ERROR`, ou une lecture hors du bloc).

## 6r.3 L'interface

- **Les profils de `TOOL_UTILS` ne changent pas**, sauf le nom du troisième paramètre de `UNPACK_BITS` (`SRC_BYTES` devient `DST_BYTES`). Aucun appelant ne le nomme. Chaque routine a maintenant son commentaire dans la spécification, et les règles du paquetage y sont en tête.
- **`DRAW` reçoit une entrée, `HIDE_CURSOR_IN( R :RECT )` (119)** : elle descend le curseur comme `HIDE_CURSOR`, mais ne l'efface tout de suite que s'il touche R (coordonnées d'écran). `SHIELD_CURSOR` ne pouvait pas s'écrire sans elle : le niveau du curseur et la place de son image sont dans `DRAW`, et `HIDE_CURSOR` efface toujours. La table de `DRAW` passe de 119 à 120 entrées ; les applications sont à reconstruire avec le système, comme après chaque lot.
- `SET_STRING` d'une poignée nulle et d'une chaîne vide laisse la poignée nulle (elle créait un bloc vide). Ses trois appelants (`WINDOWS`, `CONTROLS`) ne donnent jamais ce cas.

## 6r.4 Les blocs

### `src/impl_sys/kalinda-tool_utils-impl.adb`

Le fichier entier est donné dans `KALINDA_LOT_6R_MODULE_1.md` (l'en-tête, les règles, les tables, la virgule fixe, les chaînes, `MUNGER`, `PACK_BITS` et `UNPACK_BITS`) et `_2.md` (les bits, les entiers longs, les icônes et les motifs, le curseur, les angles, l'élaboration). Il remplace celui de ton commit `2a032e6`.

### `src/api/kalinda.ads`

Dans le paquetage `DRAW`, après `OBSCURE_CURSOR` :

`src/api/kalinda.ads`, ligne 388 de ton commit. **Ancre :** `procedure OBSCURE_CURSOR;`

Bloc à remplacer :
```ada
  procedure OBSCURE_CURSOR;                                  --| EFFACE TEMPORAIREMENT LE CURSEUR (REAPPARAIT AU BOUGE SOURIS)
```
Bloc à insérer :
```ada
  procedure OBSCURE_CURSOR;                                  --| EFFACE TEMPORAIREMENT LE CURSEUR (REAPPARAIT AU BOUGE SOURIS)
  procedure HIDE_CURSOR_IN              ( R :RECT );         --| LOT 6R : DESCEND LE CURSEUR COMME HIDE_CURSOR, MAIS NE L'EFFACE TOUT DE SUITE QUE S'IL TOUCHE R (COORDONNEES D'ECRAN) ; SINON IL RESTE VISIBLE JUSQU'AU PREMIER MOUVEMENT DE LA SOURIS (SHIELD_CURSOR)
```


Dans le paquetage `TOOL_UTILS`, les routines (les types et les constantes qui les précèdent ne changent pas, ni les cinq numéros de motif qui les suivent) :

`src/api/kalinda.ads`, lignes 767–823 de ton commit (57 lignes, voir le patch). **Ancre :** `function FIX_RATIO ( NUMER, DENOM :SHORT ) return FIXED;`

Bloc à insérer à la place :
```ada
                    --  LOT 6R. LES REGLES DU PAQUETAGE (INSIDE MACINTOSH I-465, "THE TOOLBOX UTILITIES") :
                    --  - LES BITS SONT NUMEROTES COMME DANS TAHX : LE BIT N EST LE BIT N mod 8 DE L'OCTET D'ADRESSE
                    --    BYTE_PTR + N / 8, LE BIT 0 D'UN OCTET ETANT SON BIT DE POIDS FAIBLE (LE 68000 COMPTE DANS L'AUTRE SENS) ;
                    --  - UNE CHAINE VIDE N'A PAS DE POIGNEE : NEW_STRING REND UNE POIGNEE NULLE ;
                    --  - UNE POIGNEE NULLE, UNE RESSOURCE ABSENTE, UN INDICE HORS D'UNE LISTE, UN NUMERO DE BIT OU UNE
                    --    TAILLE NEGATIFS NE FONT RIEN.

                    --  FIXED POINT ARITHMETIC

  function FIX_RATIO                    ( NUMER, DENOM :SHORT )                                     return FIXED;  --| NUMER / DENOM, ARRONDI AU PLUS PRES (LA DEMIE
                                                             --| S'ELOIGNE DE ZERO) ; DENOM = 0 : LE PLUS GRAND
                                                             --| FIXE, DU SIGNE DE NUMER
  function FIX_MUL                      ( A, B :FIXED )                                             return FIXED;  --| A * B, ARRONDI DE MEME, BORNE A 16#7FFFFFFF#
                                                             --| ET A -2**31
  function FIX_ROUND                    ( X :FIXED )                                                return SHORT;  --| L'ENTIER LE PLUS PROCHE, LA DEMIE VERS LE HAUT
                                                             --| (4,5 : 5 ; -3,5 : -3), BORNE A 32767

                    --  STRING MANIPULATION

  function  NEW_STRING                  ( THE_STRING :STRING )                                      return STRING_HDL;  --| UNE POIGNEE NEUVE ; NULLE POUR UNE CHAINE VIDE
  procedure SET_STRING                  ( H :in out STRING_HDL; THE_STRING :STRING );  --| LA CHAINE DE H DEVIENT THE_STRING ; H NULLE EST
                                                             --| CREEE, SAUF POUR UNE CHAINE VIDE (ELLE RESTE
                                                             --| NULLE) ; H NON NULLE EST GARDEE
  function  GET_STRING                  ( STRING_ID :SHORT )                                        return STRING_HDL;  --| LA RESSOURCE 'STR ' ; NULLE SI ELLE MANQUE
  procedure GET_IND_STRING              ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 );  --| LA CHAINE INDEX (A PARTIR DE 1) DE LA LISTE
                                                             --| 'STR#' ; VIDE SI LA LISTE MANQUE OU SI
                                                             --| L'INDICE EN SORT

                    --  BYTE MANIPULATION

  function  MUNGER                      ( STR :STRING_HDL; START_POS :POSITIVE;  --| CHERCHE, REMPLACE, INSERE OU SUPPRIME DANS LA
                                          STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;  --| CHAINE DE STR A PARTIR DE LA POSITION START_POS
                                          STR2 :STRING; S2 :POSITIVE; L2 :NATURAL )                 return NATURAL;  --| (LA PREMIERE EST 1). UNE CHAINE VIDE TIENT LIEU
                                                             --| DU POINTEUR NUL DU MACINTOSH.
                                                             --| AVEC UNE CIBLE, STR1( S1 .. S1 + L1 - 1 ) (STR1
                                                             --| NON VIDE ET L1 > 0) : ELLE EST CHERCHEE ;
                                                             --| ABSENTE, MUNGER REND 0. STR2 VIDE : SIMPLE
                                                             --| RECHERCHE, MUNGER REND SA PLACE. SINON ELLE EST
                                                             --| REMPLACEE PAR STR2( S2 .. S2 + L2 - 1 ) (L2 =
                                                             --| 0 : SUPPRIMEE).
                                                             --| SANS CIBLE : LA SECTION DE L1 CARACTERES A
                                                             --| PARTIR DE START_POS (L1 < 0 : JUSQU'A LA FIN ;
                                                             --| L1 = 0 : INSERTION) EST REMPLACEE DE MEME.
                                                             --| MUNGER REND LA POSITION QUI SUIT LE
                                                             --| REMPLACEMENT ; 0, SANS RIEN FAIRE, POUR UNE
                                                             --| POIGNEE NULLE, START_POS AU-DELA DE LA FIN PLUS
                                                             --| UN, UNE TRANCHE QUI SORT DE SA CHAINE
  procedure PACK_BITS                   ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );  --| COMPACTE SRC_BYTES OCTETS (PackBits) ; AU PIRE
                                                             --| N + ( N + 127 ) / 128 OCTETS ECRITS ; LES DEUX
                                                             --| POINTEURS SONT AVANCES
  procedure UNPACK_BITS                 ( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT );  --| REND DST_BYTES OCTETS (LA TAILLE DECOMPACTEE)
                                                             --| D'UNE SUITE COMPACTEE ; LES DEUX POINTEURS
                                                             --| SONT AVANCES

                    --  BIT MANIPULATION

  function  BIT_TST                     ( BYTE_PTR :PTR; BIT_NUM :LONG )                            return BOOLEAN;  --| LE BIT BIT_NUM EST-IL A 1 ? (NEGATIF : FAUX)
  procedure BIT_SET                     ( BYTE_PTR :PTR; BIT_NUM :LONG );  --| LE MET A 1
  procedure BIT_CLR                     ( BYTE_PTR :PTR; BIT_NUM :LONG );  --| LE MET A 0

                    --  LOGICAL OPERATIONS

  function  BIT_AND                     ( VALUE1, VALUE2 :LONG )                                    return LONG;  --| SUR LES 32 BITS DES VALEURS
  function  BIT_OR                      ( VALUE1, VALUE2 :LONG )                                    return LONG;
  function  BIT_XOR                     ( VALUE1, VALUE2 :LONG )                                    return LONG;
  function  BIT_NOT                     ( VALUE :LONG )                                             return LONG;
  function  BIT_SHIFT                   ( VALUE :LONG; COUNT :SHORT )                               return LONG;  --| VERS LES POIDS FORTS SI COUNT > 0, FAIBLES SI
                                                             --| COUNT < 0, DE abs COUNT mod 32 POSITIONS ; DES
                                                             --| ZEROS ENTRENT

                    --  OTHER OPERATIONS ON LONG INTEGERS

  function  HI_WORD                     ( X :LONG )                                                 return SHORT;  --| LES 16 BITS DE POIDS FORT DE LA VALEUR
  function  LO_WORD                     ( X :LONG )                                                 return SHORT;  --| SES 16 BITS DE POIDS FAIBLE
  procedure LONG_MUL                    ( A, B :LONG; DEST :out INT_64_BIT );  --| LE PRODUIT SUR 64 BITS : HI_LONG LES 32 BITS DE
                                                             --| POIDS FORT (ET LE SIGNE), LO_LONG LES AUTRES

                    --  GRAPHIC UTILITIES

  procedure SCREEN_RES                  ( SCRN_H_RES, SCRN_V_RES :out SHORT );  --| LES POINTS PAR POUCE DE L'ECRAN (72)
  function  GET_ICON                    ( ICON_ID :SHORT )                                          return ICON_HDL;  --| LA RESSOURCE 'ICON' ; NULLE SI ELLE MANQUE
  procedure PLOT_ICON                   ( THE_RECT :RECT; THE_ICON :ICON_HDL );  --| L'ICONE DANS LE RECTANGLE DU PORT COURANT, LA
                                                             --| OU SON MASQUE VAUT 1 ; NULLE : RIEN
  function  GET_PATTERN                 ( PAT_ID :SHORT )                                           return PAT_HDL;  --| LA RESSOURCE 'PAT ' ; NULLE SI ELLE MANQUE
  procedure GET_IND_PATTERN             ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT );  --| LE MOTIF INDEX (A PARTIR DE 1) DE LA LISTE
                                                             --| 'PAT#' ; BLANC SI LA LISTE MANQUE OU SI
                                                             --| L'INDICE EN SORT
  function  GET_CURSOR                  ( CURSOR_ID :SHORT )                                        return CURS_HDL;  --| LA RESSOURCE 'CURS' ; NULLE SI ELLE MANQUE
  procedure SHIELD_CURSOR               ( SHIELD_RECT :RECT; OFFSET_PT :POINT );  --| LE CURSEUR DESCEND D'UN NIVEAU (SHOW_CURSOR LE
                                                             --| REMONTE) ; IL EST EFFACE S'IL TOUCHE LE
                                                             --| RECTANGLE, SINON AU PREMIER MOUVEMENT DE LA
                                                             --| SOURIS. OFFSET_PT EST RETRANCHE DU RECTANGLE :
                                                             --| ( 0, 0 ) S'IL EST EN COORDONNEES D'ECRAN, LE
                                                             --| COIN DE PORT_BITS.BOUNDS S'IL EST EN
                                                             --| COORDONNEES DU PORT
  function  GET_PICTURE                 ( PIC_ID :SHORT )                                           return PIC_HDL;  --| LA RESSOURCE 'PICT' ; NULLE SI ELLE MANQUE

                    --  MISCELLANEOUS UTILITIES

  function  DELTA_POINT                 ( PTA, PTB :POINT )                                         return LONG;  --| PTA - PTB : LA DIFFERENCE DES V EN POIDS FORT,
                                                             --| CELLE DES H EN POIDS FAIBLE (16 BITS CHACUNE)
  function  SLOPE_FROM_ANGLE            ( ANGLE :SHORT )                                            return FIXED;  --| LA PENTE DH / DV D'UNE DROITE D'ANGLE DONNE
                                                             --| (DEGRES, 0 EN HAUT, 90 A DROITE, MODULO 180 ;
                                                             --| V VERS LE BAS : 45 DONNE -1) ; 90 : LE PLUS
                                                             --| PETIT FIXE
  function  ANGLE_FROM_SLOPE            ( SLOPE :FIXED )                                            return SHORT;  --| L'ANGLE, DE 1 A 180, AU DEGRE LE PLUS PROCHE ;
                                                             --| UNE PENTE NULLE REND 180
```


### `src/api_bdy/kalinda-tool_utils.adb`

`src/api_bdy/kalinda-tool_utils.adb`, lignes 135–142 de ton commit. **Ancre :** `procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is`

Bloc à remplacer :
```ada
procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is

  JMP_TBL : TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );
  pragma INTERFACE ( ADA, JMP_UNPACK_BITS ); for JMP_UNPACK_BITS use at JMP_TBL( 9 );

begin JMP_UNPACK_BITS ( SRC_PTR, DST_PTR, SRC_BYTES ); end UNPACK_BITS;
```
Bloc à insérer :
```ada
procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT ) is

  JMP_TBL : TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT );
  pragma INTERFACE ( ADA, JMP_UNPACK_BITS ); for JMP_UNPACK_BITS use at JMP_TBL( 9 );

begin JMP_UNPACK_BITS ( SRC_PTR, DST_PTR, DST_BYTES ); end UNPACK_BITS;
```


### `src/api_bdy/kalinda-draw.adb`

La table :

`src/api_bdy/kalinda-draw.adb`, ligne 11 de ton commit. **Ancre :** `subtype DRAW_TOC is DISPATCH.TOC ( 0..118 );`

Bloc à remplacer :
```ada
  subtype DRAW_TOC              is DISPATCH.TOC ( 0..118 );  --| MODELE DE LA TABLE DES SAUTS POUR L UNITE DRAW
```
Bloc à insérer :
```ada
  subtype DRAW_TOC              is DISPATCH.TOC ( 0..119 );  --| MODELE DE LA TABLE DES SAUTS POUR L UNITE DRAW
```


Le saut, après celui de `GET_RAND_SEED` :

`src/api_bdy/kalinda-draw.adb`, ligne 1413 de ton commit. **Ancre :** `--|#######################################################################################`

Bloc à remplacer :
```ada
--|#################################################################################################
```
Bloc à insérer :
```ada
--|#################################################################################################
--|                 PROCEDURE HIDE_CURSOR_IN                (119)
procedure HIDE_CURSOR_IN ( R :RECT ) is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_HIDE_CURSOR_IN ( R :RECT );
  pragma INTERFACE ( ADA, JMP_HIDE_CURSOR_IN ); for JMP_HIDE_CURSOR_IN use at JMP_TBL( 119 );

begin JMP_HIDE_CURSOR_IN ( R ); end HIDE_CURSOR_IN;
pragma INLINE( HIDE_CURSOR_IN );
--|#################################################################################################
```


### `src/impl_sys/kalinda-draw-impl.adb`

La déclaration et la taille de la table :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 189–192 de ton commit. **Ancre :** `function GET_RAND_SEED return LONG;`

Bloc à remplacer :
```ada
  function  GET_RAND_SEED                                                                           return LONG;  --| (118) LOT 6I


  DRAW_TOC                    :constant DISPATCH.TOC ( 0..118 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  function  GET_RAND_SEED                                                                           return LONG;  --| (118) LOT 6I
  procedure HIDE_CURSOR_IN              ( R :RECT );         --| (119) LOT 6R


  DRAW_TOC                    :constant DISPATCH.TOC ( 0..119 ) := (  --| TABLE DE SAUT
```


La fin de la table :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 308 de ton commit. **Ancre :** `IMPL.GET_RAND_SEED'ADDRESS`

Bloc à remplacer :
```ada
                    IMPL.GET_RAND_SEED'ADDRESS
```
Bloc à insérer :
```ada
                    IMPL.GET_RAND_SEED'ADDRESS,

                                        --  LOT 6R                                                                      (119 .. 119)

                    IMPL.HIDE_CURSOR_IN'ADDRESS
```


`OBSCURCIR_OU_HIDE_CURSOR` reçoit deux paramètres, avec des valeurs par défaut : ses deux appelants (`HIDE_CURSOR`, `OBSCURE_CURSOR`) ne changent pas.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 693–700 de ton commit. **Ancre :** `procedure OBSCURCIR_OU_HIDE_CURSOR ( CACHER :BOOLEAN ) is`

Bloc à remplacer :
```ada
          procedure                     OBSCURCIR_OU_HIDE_CURSOR      ( CACHER :BOOLEAN ) is

  NH, NV            : SHORT;
  CSI, CSE          : POINT;
begin
  CURSOR_ACCESS.LOCK;                                        --| LE CURSEUR EST OCCUPE
  if CACHER then CURSOR_LEVEL := CURSOR_LEVEL-1; end if;     --| SON NIVEAU EST DESCENDU
  if CURSOR_VISIBLE then                                     --| LE CURSEUR EST VISIBLE ET PEUT ETRE CACHE
```
Bloc à insérer :
```ada
          procedure                     OBSCURCIR_OU_HIDE_CURSOR      ( CACHER :BOOLEAN; PARTOUT :BOOLEAN := TRUE;
                                                                        ZONE :RECT := ( ( 0, 0 ), ( 0, 0 ) ) ) is  --| LOT 6R : PARTOUT FAUX (HIDE_CURSOR_IN), LE CURSEUR N'EST
                                                             --| EFFACE QUE SI SON IMAGE A L'ECRAN TOUCHE ZONE (COORDONNEES
  NH, NV              : SHORT;                               --| D'ECRAN). SON NIVEAU DESCEND DANS LES DEUX CAS : RESTE
  CSI, CSE  : POINT;                                         --| VISIBLE, IL SERA EFFACE AU PREMIER MOUVEMENT DE LA SOURIS
  TOUCHE              : BOOLEAN                     := PARTOUT;  --| (LE PILOTE LE CACHE PUIS LE MONTRE) ET NE REVIENDRA QU'AU
begin                                                        --| SHOW_CURSOR QUI REMET LE NIVEAU A ZERO
  CURSOR_ACCESS.LOCK;                                        --| LE CURSEUR EST OCCUPE
  if CACHER then CURSOR_LEVEL := CURSOR_LEVEL-1; end if;     --| SON NIVEAU EST DESCENDU
  if CURSOR_VISIBLE and not PARTOUT then                     --| LOT 6R : L'IMAGE DU CURSEUR OCCUPE, A PARTIR DE
    NH := CURSOR_RECT.BOT_RIGHT.H - CURSOR_RECT.TOP_LEFT.H;  --| CURSOR_LOC, LA PARTIE DE SES 16 x 16 POINTS QUI TIENT
    NV := CURSOR_RECT.BOT_RIGHT.V - CURSOR_RECT.TOP_LEFT.V;  --| DANS L'ECRAN
    TOUCHE := ZONE.TOP_LEFT.H < ZONE.BOT_RIGHT.H and then ZONE.TOP_LEFT.V < ZONE.BOT_RIGHT.V
          and then ZONE.TOP_LEFT.H < CURSOR_LOC.H + NH and then ZONE.BOT_RIGHT.H > CURSOR_LOC.H
          and then ZONE.TOP_LEFT.V < CURSOR_LOC.V + NV and then ZONE.BOT_RIGHT.V > CURSOR_LOC.V;
  end if;
  if CURSOR_VISIBLE and TOUCHE then                          --| LE CURSEUR EST VISIBLE ET PEUT ETRE CACHE
```


`HIDE_CURSOR_IN`, après `HIDE_CURSOR` :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 731 de ton commit. **Ancre :** `end HIDE_CURSOR; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

          procedure                     HIDE_CURSOR_IN      ( R :RECT ) is  --| LOT 6R : LE CURSEUR DESCEND D'UN NIVEAU, ET N'EST EFFACE
                                                             --| TOUT DE SUITE QUE S'IL TOUCHE R (COORDONNEES D'ECRAN) ;
begin                                                        --| C'EST LE MOTEUR DE TOOL_UTILS.SHIELD_CURSOR
  OBSCURCIR_OU_HIDE_CURSOR( CACHER => TRUE, PARTOUT => FALSE, ZONE => R );

end       HIDE_CURSOR_IN;

```


### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : un paragraphe « Les outils (`TOOL_UTILS`, lot 6r) » après celui des règles des dialogues.

### Le banc

Dans le patch (premier commit) : `src/essais/banc_outils.adb`, `banc_outils.ads`, `essai_outils.adb`, `scripts/essai_outils.sh`, la ligne `/essai_outils_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6R_BANC.md`.

## Ce qui n'est pas fait

- **Les routines du volume IV** d'Inside Macintosh (`FIX_DIV`, `FRAC_MUL`, `FRAC_DIV`, `FIX_2_LONG`, `LONG_2_FIX`…) ne sont pas ajoutées : la spécification ne les a pas. Voir 6r.8.
- **`DIALOGS` garde sa propre lecture des listes de chaînes** (`CHAINE_DE`, lot 6q) : elle pourrait redevenir un appel de `GET_IND_STRING`, qui fait maintenant la même chose. Ce n'est pas le module.
- **Personne n'appelle encore `SHIELD_CURSOR`** : `DRAW` cache le curseur à chaque tracé à l'écran, où qu'il soit.
- **`SCREEN_RES`** rend toujours 72 et 72.
- **`GET_PICTURE`** rend la ressource, mais KALINDA ne sait pas tracer une image (pas de `DRAW_PICTURE`, lot 6q).
- **L'IDE** (`src/ide`) n'a pas été reconstruit avec le lot ; aucune de ses lignes n'est touchée.

La suite est dans `KALINDA_LOT_6R_BANC.md` : le banc (6r.5), les mutations (6r.6), la régression (6r.7) et les points à valider (6r.8).
