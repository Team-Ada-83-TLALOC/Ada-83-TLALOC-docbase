# KALINDA — Lot 6p : revue de `MENUS`

Base : ton commit `d50d4dc` (« revue CONTROLS ok », identique au lot 6o). Patch : `KALINDA_LOT_6P.patch` (`git diff -M --binary d50d4dc lot6p`), 9 fichiers (+2608 / −1271 lignes).

Le lot tient en cinq documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les blocs hors du corps de `MENUS` ;
- `KALINDA_LOT_6P_MODULE_1.md`, `_2.md` et `_3.md` : `kalinda-menus-impl.adb`, entier ;
- `KALINDA_LOT_6P_BANC.md` : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider.

**`kalinda-menus-impl.adb` est récrit en entier**, comme nous en étions convenus pour un module à l'occasion : le numéro du menu (ta décision 1) change la façon dont chaque routine désigne un menu, quatre routines étaient vides, et le format d'une ligne était relu à la main dans une dizaine d'endroits. Le fichier passe de 1450 à 1184 lignes. Les profils et la table des 31 entrées ne changent pas.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6P.patch`. Il réunit les deux commits de la branche `lot6p` : le banc et le scénario (qui se construisent aussi sur le lot 6o, pour montrer l'avant), puis le lot. `kalinda-menus-impl.adb` est en CRLF, `kalinda.ads` en LF.

**Reconstruis les applications** (Bonjour, Horloge, Dossiers) : la partie privée de `kalinda.ads` change (`MAX_LINES`, `ENABLINGS`, un champ de plus dans `MENU_INFO` et dans `MBAR_HEAD`). Elles ne lisent pas ces types, et leurs appels passent par la table du système ; mais leur version de la spécification ne serait plus celle du système. Le Bureau fait partie du système.

## Méthode

Celle des lots précédents. Lecture de `MENUS` (`kalinda-menus-impl.adb`) et de tous les appelants (le Bureau, l'IDE, Bonjour, Horloge, `SEGMENT_LOADER`, le noyau). Puis un banc (`scripts/essai_menus.sh`) qui tient la place du Bureau, en sept scènes : les menus et leurs lignes ; la barre ; les équivalents clavier et le titre allumé ; le menu allumé qui quitte la barre ; `MENU_SELECT` à la souris, où le script agit sur l'écran par `xdotool` et mesure le menu déroulé ; la zone serrée, où le bloc du menu ou celui de la barre est déplacé pendant chaque opération ; puis des opérations au hasard contre un modèle. Après chaque opération, le banc compare le système à son modèle, la barre à l'écran comprise.

Joué sur le lot 6o, le banc échoue dans **les sept scènes** (79 échecs pour une graine) ; deux scènes s'arrêtent sur une exception, et deux ne finissent pas : la 4 (`HILITE_MENU` tourne sans fin après `DELETE_MENU` du menu allumé) et la 5 (arrêt au geste 8, le menu du bord de l'écran). Puis la correction, les mutations (79, dont 79 vues), les bancs voisins et la régression complète.

Tes décisions sont appliquées : le numéro donné à `NEW_MENU` est gardé dans le menu et sert partout, les menus du système portant les numéros 1 et 2 ; la ligne 0 désigne le menu entier (31 lignes au plus) ; les ressources ne sont pas faites (`GET_MENU` rend `NO_MENU`, `ADD_RES_NAMES` ne fait rien, `GET_NEW_M_BAR` rend une barre neuve) ; une séparation est une ligne dont le texte commence par `#`.

## 6p.1 Ce que la revue a trouvé

S : la scène du banc qui le montre (`KALINDA_LOT_6P_BANC.md`) ; X : le scénario `choix`.

| | Défaut | Avant | Depuis le lot 6p |
|---|---|---|---|
| 1 | **Le numéro donné à `NEW_MENU` était ignoré** | un menu était désigné par sa **place dans la barre** : `MENU_SELECT` et `MENU_KEY` rendaient la place, `DELETE_MENU` et `HILITE_MENU` la prenaient. Insérer un menu avant un autre changeait donc le numéro de tous les suivants. Rien ne le montrait : le Bureau, l'IDE, Bonjour et Horloge donnent à leurs menus les numéros 3, 4, 5, dans l'ordre, et les mettent à la fin (S2, S3, S5, S7) | le numéro est gardé dans le menu et sert partout (décision 1) |
| 2 | **Quatre routines étaient vides** | `GET_M_HDL` rendait toujours `NO_MENU` ; `SET_ITEM` ne faisait rien ; `GET_ITEM` ne rendait rien ; `CALC_MENU_SIZE` ne faisait rien (S1, S2) | faites |
| 3 | **`APPEND_MENU` lisait mal sa chaîne** | une tranche de chaîne (`X( 3 .. 9 )`) levait `CONSTRAINT_ERROR` (les bornes de la chaîne reçue) ; un caractère de commande en fin de chaîne (`"Copier/"`) aussi ; un titre ou un texte de plus de 255 caractères aussi ; une ligne vide (`"A;;B"`) finissait le menu : les lignes suivantes étaient rangées après la fin et perdues ; `^` rangeait comme icône le code du caractère suivant, quel qu'il soit, et `<` rangeait comme style le code de la lettre (66 pour `B`) ; un `#` n'importe où dans le texte faisait de la ligne une séparation ; la trente-troisième ligne levait une exception (S1, S7) | la chaîne est ramenée à des bornes qui partent de 1 ; un caractère de commande en fin de chaîne est ignoré ; `^` ne prend qu'un chiffre de 1 à 9 ; un texte est coupé à 255 caractères ; une ligne vide est ignorée ; une séparation commence par `#` (décision 4) ; les lignes au-delà de 31 sont perdues |
| 4 | **Un menu entier ne pouvait pas être rendu inactif** | `DISABLE_ITEM( MENU, 0 )` levait `CONSTRAINT_ERROR` (S2, S5) | la ligne 0 est le menu entier : son titre est grisé, ses lignes aussi, rien ne s'y choisit (décision 2) |
| 5 | **`DISPOSE_MENU` laissait le menu dans la barre** | la barre gardait la poignée d'un bloc rendu : le tracé suivant lisait un bloc libre (S2) | le menu quitte la barre, est rendu, et l'argument revient à `NO_MENU` |
| 6 | **`INSERT_MENU` ne protégeait pas les menus du système** | le test portait sur une variable pas encore calculée : une application pouvait insérer un menu avant celui des programmes ou celui de la plume ; `BEFORE` était une place (S2) | `BEFORE` est un numéro ; avant un menu du système, le menu se met juste après eux ; rien si le numéro du menu est 0, ou déjà dans la barre, ou si la barre est pleine |
| 7 | **`MENU_SELECT` ne revenait pas** | un clic dans la barre hors des titres, ou le bouton relâché là : la boucle ne regardait le bouton que sous un titre. Le programme ne répondait plus **jusqu'à ce que le pointeur repasse sur un titre**, bouton levé (S5, X) | hors des titres, `MENU_SELECT` attend le relâcher et rend (0, 0) |
| 8 | **Le pointeur à côté du menu choisissait une ligne** | la définition du menu ne regardait que la hauteur du pointeur : relâcher à droite ou à gauche du menu déroulé choisissait la ligne de cette hauteur (S5, X : `Fermer` est choisi, la fenêtre se ferme) | une ligne n'est touchée que si le pointeur est dans le cadre du menu |
| 9 | **Un menu large sortait de l'écran** | le menu se déroulait sous son titre, même près du bord droit (S5) | il est ramené dans l'écran |
| 10 | **`MENU_KEY` répondait pour une ligne inactive, et pour le caractère nul** | une ligne sans équivalent porte le caractère nul : `MENU_KEY( NUL )` rendait la première ligne sans équivalent (S3, S6, S7) | seulement une ligne qui peut se choisir ; (0, 0) pour le caractère nul |
| 11 | **`HILITE_MENU` ne finissait pas** | quand le menu allumé avait quitté la barre (`DELETE_MENU`, `CLEAR_MENU_BAR`), la recherche de son titre tournait sans fin (S4) | un menu qui quitte la barre n'est plus allumé |
| 12 | **Le menu allumé était commun à tous les programmes** | une seule variable (`MENU_ID_HILITED`) pour toutes les barres : le titre allumé d'un programme était éteint, ou cherché, dans la barre d'un autre | le numéro du menu allumé est dans la barre (`MBAR_HEAD.HILITED`) |
| 13 | **Une barre gardait un menu du système refait** | les deux menus du système sont refaits quand un programme est lancé ou quitté, ou qu'un accessoire change ; l'ancien bloc est rendu. La barre d'un programme qui n'était pas devant gardait l'ancienne poignée jusqu'à son tracé suivant (S2) | toute lecture d'une barre l'accorde d'abord : les menus du système du moment y sont remis |
| 14 | **Une exception laissait le port des menus au programme** | `APPEND_MENU` passe dans le port des menus pour mesurer ses textes ; les exceptions du défaut 3 en sortaient sans rendre le port courant (S1) | plus d'exception ; toutes les routines rendent le port courant |
| 15 | **Les noms des accessoires passaient par `APPEND_MENU`** | un accessoire nommé `Notes/N` ou `(Calcul` voyait son nom lu comme des commandes | les noms des programmes et des accessoires sont pris tels quels ; un nom qui commence par `#` devient `?`, inactif |
| 16 | Un menu nul | la plupart des routines levaient `CONSTRAINT_ERROR` (S1) | ne font rien, ou rendent 0, le caractère nul, une chaîne vide |

**Les blocs relogeables.** L'ancien corps tenait des renommages (`renames`) d'un menu ou d'une barre à travers des mesures de texte. Elles n'allouent pas, et la scène 6 du banc (la zone serrée, où le bloc du menu ou de la barre est déplacé pendant chaque opération) ne montre pas de défaut de ce genre sur le lot 6o. Le nouveau corps n'en tient aucun, pour ne pas dépendre de ce que les routines appelées allouent ou non, et la scène 6 le garde.

**Le style d'une ligne** (`<B`, `SET_ITEM_STYLE`) était rangé mais jamais tracé ; il l'est, et compte dans la largeur du menu. **L'icône** (`^1` à `^9`, `SET_ITEM_ICON`) est rangée et rendue par `GET_ITEM_ICON`, mais toujours pas tracée (6p.8, point 5).

Ce qui est juste et ne change pas : le format d'un menu (le titre, puis par ligne une longueur, le texte et quatre caractères) ; le dessin du menu déroulé et de la barre, au pixel près pour un menu sans style ni menu inactif (la régression compare les captures, 6p.7) ; l'écran sous le menu, gardé et rendu ; le clignotement de la ligne choisie ; les menus du système servis dans `MENU_SELECT` (changer de programme, « Au sujet de KALINDA », un accessoire) ; une barre par programme, celle du programme au premier plan étant seule tracée.

## 6p.2 Les règles depuis le lot 6p

**Le numéro.** Un menu est désigné par le numéro donné à `NEW_MENU`. Les numéros 1 et 2 sont ceux des menus du système (les programmes, la plume) ; 0 veut dire « aucun ». Une barre ne porte pas deux menus du même numéro, ni un menu de numéro 0. `MENU_SELECT` et `MENU_KEY` rendent ce numéro ; `HILITE_MENU`, `DELETE_MENU`, `GET_M_HDL`, `FLASH_MENU_BAR` et le `BEFORE` d'`INSERT_MENU` le prennent.

**Les lignes.** 31 au plus, numérotées de 1. La ligne 0 est le menu entier pour `DISABLE_ITEM` et `ENABLE_ITEM`. Une ligne peut se choisir si elle existe, si le menu est actif, si elle est active et si ce n'est pas une séparation ; c'est la même règle pour `MENU_SELECT` et pour `MENU_KEY`. Une ligne qui n'existe pas : les procédures ne font rien, les fonctions rendent 0, le caractère nul, un style vide, une chaîne vide.

**La barre.** `INSERT_MENU`, `DELETE_MENU`, `CLEAR_MENU_BAR`, `DISPOSE_MENU`, `SET_MENU_BAR`, `DISABLE_ITEM( MENU, 0 )` ne touchent pas l'écran : c'est `DRAW_MENU_BAR` qui trace (Inside Macintosh I-353). `HILITE_MENU`, `MENU_KEY` et `MENU_SELECT` inversent un titre à l'écran, et seulement si la barre du programme qui appelle est celle qui est affichée.

**Le menu allumé.** Après un choix, `MENU_SELECT` et `MENU_KEY` laissent le titre allumé ; l'application l'éteint par `HILITE_MENU( 0 )` quand elle a fini. Un menu qui quitte la barre n'est plus allumé. `DRAW_MENU_BAR` retrace le titre allumé inversé.

**Les blocs.** Un menu et une barre sont des blocs relogeables. Aucune routine ne garde un renommage de l'un ou de l'autre à travers un appel qui peut allouer (une mesure de texte, un tracé, une retaille) : ce qui est lu l'est par `M.all.all`, ou dans une copie.

**Le port.** Toutes les routines rendent le port courant ; les mesures et les tracés se font dans le port des menus.

## 6p.3 L'interface

| Routine | | |
|---|---|---|
| `NEW_MENU` | 0 | le numéro est gardé ; un titre de plus de 255 caractères est coupé |
| `GET_MENU` | 1 | pas fait : `NO_MENU` |
| `DISPOSE_MENU` | 2 | le menu quitte la barre ; l'argument revient à `NO_MENU` |
| `APPEND_MENU` | 3 | une ligne vide est ignorée ; 31 lignes au plus ; `#` en tête : séparation |
| `ADD_RES_NAMES` | 4 | pas fait |
| `INSERT_MENU` | 5 | `BEFORE` est un numéro ; rien si le numéro du menu est 0 ou déjà dans la barre |
| `DRAW_MENU_BAR` | 6 | le titre d'un menu inactif grisé, le titre allumé inversé |
| `DELETE_MENU` | 7 | par numéro ; les menus du système restent |
| `CLEAR_MENU_BAR` | 8 | il ne reste que les menus du système |
| `GET_NEW_M_BAR` | 9 | une barre neuve, avec les deux menus du système (la ressource n'est pas lue) |
| `GET_MENU_BAR` | 10 | la barre du programme elle-même |
| `SET_MENU_BAR` | 11 | rien pour `NO_MBAR` |
| `MENU_SELECT` | 12 | le numéro du menu ; (0, 0) hors des titres, à côté du menu, sur une ligne qui ne se choisit pas |
| `MENU_KEY` | 13 | le numéro du menu ; les lignes qui peuvent se choisir, sans la casse |
| `HILITE_MENU` | 14 | par numéro ; un numéro qui n'est pas dans la barre éteint |
| `SET_ITEM` | 15 | fait : le texte tel quel ; rien pour un texte vide |
| `GET_ITEM` | 16 | fait : `LEN` et les `LEN` premiers caractères de `S` |
| `DISABLE_ITEM`, `ENABLE_ITEM` | 17, 18 | la ligne 0 : le menu entier |
| `CHECK_ITEM` à `GET_ITEM_STYLE` | 19 à 25 | une ligne qui n'existe pas : rien, ou 0 ; `SET_ITEM_STYLE` recalcule la largeur |
| `CALC_MENU_SIZE` | 26 | fait (les autres routines tiennent déjà la taille à jour) |
| `COUNT_M_ITEM` | 27 | 0 pour un menu nul |
| `GET_M_HDL` | 28 | fait : le menu de ce numéro dans la barre du programme ; `NO_MENU` pour les menus du système |
| `FLASH_MENU_BAR` | 29 | inverse le titre de ce numéro ; toute la barre s'il n'y est pas |
| `SET_MENU_FLASH` | 30 | un compte négatif vaut 0 |

Les profils ne changent pas.

## 6p.4 Les blocs

### `src/impl_sys/kalinda-menus-impl.adb`

Le fichier entier est donné dans `KALINDA_LOT_6P_MODULE_1.md` (l'en-tête, les règles, la table d'un menu, la définition standard), `_2.md` (les barres, les menus du système) et `_3.md` (les routines de l'interface, l'élaboration). Il remplace celui de ton commit `d50d4dc`.

### `src/api/kalinda.ads`

Les types des numéros :

`src/api/kalinda.ads`, lignes 1128–1129 de ton commit. **Ancre :** `type MENU_ID is new SHORT;`

Bloc à remplacer :
```ada
  type MENU_ID                          is new SHORT;        --| NUMERO DE MENU
  type LINE_ID                          is new SHORT;        --| NUMERO DE LIGNE (0 EST LA LIGNE DE LA BARRE)
```
Bloc à insérer :
```ada
  type MENU_ID                          is new SHORT;        --| NUMERO DE MENU : CELUI DONNE A NEW_MENU (LOT 6P) ;
                                                             --| 1 ET 2 SONT LES MENUS DU SYSTEME, 0 : AUCUN
  type LINE_ID                          is new SHORT;        --| NUMERO DE LIGNE (0 : LE MENU ENTIER, SON TITRE)
```


Les commentaires des routines (les profils sont les mêmes) :

`src/api/kalinda.ads`, lignes 1139–1169 de ton commit (31 lignes, voir le patch). **Ancre :** `function NEW_MENU ( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU;`

Bloc à insérer à la place :
```ada
  function  NEW_MENU                    ( NUMBER :MENU_ID; ENTITLED :STRING )                       return MENU;  --| UN MENU SANS LIGNES, HORS DE LA BARRE
  function  GET_MENU                    ( RESOURCE_ID :SHORT )                                      return MENU;  --| PAS FAIT (PAS DE RESSOURCE 'MENU') : NO_MENU
  procedure DISPOSE_MENU                ( THE_MENU :in out MENU );  --| LOT 6P : QUITTE LA BARRE, EST RENDU ; L'ARGUMENT
                                                             --| REVIENT A NO_MENU

                    --  FORMING THE MENUS

  procedure APPEND_MENU                 ( TO_MENU :in out MENU; DATA :STRING );  --| DES LIGNES, SEPAREES PAR ; OU RETOUR. ^C : ICONE
                                                             --| (1 A 9) ; !C : MARQUE ; <C : STYLE (B, I, U, O,
                                                             --| S) ; /C : EQUIVALENT CLAVIER ; ( : LIGNE
                                                             --| INACTIVE ; UN TEXTE QUI COMMENCE PAR # : UNE
                                                             --| SEPARATION. 31 LIGNES AU PLUS (LOT 6P)
  procedure ADD_RES_NAMES               ( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );  --| PAS FAIT

                    --  FORMING THE MENU BAR

  procedure INSERT_MENU                 ( THE_MENU :MENU; BEFORE :MENU_ID );  --| AVANT LE MENU DE NUMERO BEFORE, SINON A LA FIN ;
                                                             --| RIEN SI LE NUMERO DU MENU EST 0 OU DEJA DANS LA
                                                             --| BARRE. L'ECRAN N'EST PAS TOUCHE
  procedure DRAW_MENU_BAR;                                   --| LA BARRE DU PROGRAMME AU PREMIER PLAN
  procedure DELETE_MENU                 ( OF_ID :MENU_ID );  --| LE MENU DE CE NUMERO QUITTE LA BARRE
  procedure CLEAR_MENU_BAR;                                  --| IL NE RESTE QUE LES MENUS DU SYSTEME
  function  GET_NEW_M_BAR               ( MENU_BAR_ID :SHORT )                                      return MBAR;  --| UNE BARRE NEUVE (LA RESSOURCE N'EST PAS LUE)
  function  GET_MENU_BAR                                                                            return MBAR;  --| LA BARRE DU PROGRAMME ELLE-MEME, PAS UNE COPIE
  procedure SET_MENU_BAR                ( MB :MBAR );        --| MB DEVIENT LA BARRE DU PROGRAMME

                    --  CHOOSING FROM A MENU

  function  MENU_SELECT                 ( START_PT :POINT )                                         return COORD;  --| LE NUMERO DU MENU ET LA LIGNE CHOISIE, SON TITRE
                                                             --| RESTANT ALLUME ; SINON (0, 0)
  function  MENU_KEY                    ( CH :CHAR )                                                return COORD;  --| DE MEME, POUR UN EQUIVALENT CLAVIER (SANS LA CASSE)
  procedure HILITE_MENU                 ( OF_ID :MENU_ID );  --| ALLUME CE TITRE, ETEINT L'ANCIEN ; 0 : ETEINT

                    --  CONTROLLING THE APPEARANCE OF ITEMS

  procedure SET_ITEM                    ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );  --| LE TEXTE D'UNE LIGNE, SANS CARACTERES DE COMMANDE
  procedure GET_ITEM                    ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );
  procedure DISABLE_ITEM                ( IN_MENU :MENU; ITEM :LINE_ID );  --| LA LIGNE 0 : LE MENU ENTIER (LOT 6P), SON TITRE
  procedure ENABLE_ITEM                 ( IN_MENU :MENU; ITEM :LINE_ID );  --| GRISE AU PROCHAIN DRAW_MENU_BAR
```


`src/api/kalinda.ads`, lignes 1182–1183 de ton commit. **Ancre :** `function GET_M_HDL ( M :MENU_ID ) return MENU;`

Bloc à remplacer :
```ada
  function  GET_M_HDL                   ( M :MENU_ID )                                              return MENU;
  procedure FLASH_MENU_BAR              ( M :MENU_ID );
```
Bloc à insérer :
```ada
  function  GET_M_HDL                   ( M :MENU_ID )                                              return MENU;  --| LE MENU DE CE NUMERO DANS LA BARRE DU PROGRAMME ;
                                                             --| NO_MENU S'IL N'Y EST PAS, ET POUR CEUX DU SYSTEME
  procedure FLASH_MENU_BAR              ( M :MENU_ID );      --| INVERSE CE TITRE ; TOUTE LA BARRE POUR 0
```


La partie privée : 31 lignes et la ligne 0, le numéro dans le menu, le menu allumé dans la barre.

`src/api/kalinda.ads`, lignes 1201–1206 de ton commit. **Ancre :** `MAX_LINES : constant LINE_ID := 32;`

Bloc à remplacer :
```ada
  MAX_LINES                             : constant LINE_ID  := 32;

  type ENABLINGS                        is array ( 1..MAX_LINES ) of BOOLEAN;
                                                  pragma PACK ( ENABLINGS ); for ENABLINGS'SIZE use 32;

  type MENU_INFO                        is record            --| TYPE POUR L'ENTETE DU MENU
```
Bloc à insérer :
```ada
  MAX_LINES                             : constant LINE_ID  := 31;  --| LOT 6P : 31 LIGNES, ET LA LIGNE 0 POUR LE MENU

  type ENABLINGS                        is array ( LINE_ID range 0..MAX_LINES ) of BOOLEAN;
                                                  pragma PACK ( ENABLINGS ); for ENABLINGS'SIZE use 32;

  type MENU_INFO                        is record            --| TYPE POUR L'ENTETE DU MENU
                                          ID      : MENU_ID;  --| LOT 6P : LE NUMERO DONNE A NEW_MENU
```


`src/api/kalinda.ads`, ligne 1229 de ton commit. **Ancre :** `PROG_MENU_VERSION : NATURAL;`

Bloc à remplacer :
```ada
                                          PROG_MENU_VERSION : NATURAL;  --| UTILISE PAR DRAWMENUBAR POUR SAVOIR SI LE MENU PROGRAMME A CHANGE
```
Bloc à insérer :
```ada
                                          PROG_MENU_VERSION : NATURAL;  --| LA VERSION DES MENUS DU SYSTEME QUE LA BARRE PORTE
                                          HILITED           : MENU_ID;  --| LOT 6P : LE NUMERO DU MENU ALLUME (0 : AUCUN)
```


### Le banc et le scénario

Dans le patch (premier commit) : `src/essais/banc_menus.adb`, `banc_menus.ads`, `essai_menus.adb`, `scripts/essai_menus.sh`, le scénario `choix` de `scripts/essai_x11.sh`, la ligne `/essai_menus_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6P_BANC.md`.

### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : le numéro du menu dans le paragraphe de la barre des menus, un paragraphe « Menus » (le numéro, la ligne 0, le titre qui reste allumé, `DRAW_MENU_BAR` qui trace, les caractères de commande d'`APPEND_MENU`), et les noms des accessoires pris tels quels.
