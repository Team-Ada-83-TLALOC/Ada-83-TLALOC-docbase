# KALINDA — Lot 6l : revue de `FONTS`

Base : lot 6k, suite comprise (branche `lot6k_suite`). Patch : `KALINDA_LOT_6L.patch` (`git diff -M --binary lot6k_suite lot6l`), 13 fichiers (+1490 / −162 lignes).

Le lot tient en trois documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les blocs hors du module ;
- `KALINDA_LOT_6L_MODULE.md` : `src/impl_sys/kalinda-fonts-impl.adb` en entier (le module est récrit) ;
- `KALINDA_LOT_6L_BANC.md` : le banc, les mutations, l'avant et l'après, la régression, les points à valider.

Les numéros de ligne se rapportent à l'état après le lot 6k (suite). Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6L.patch`. `kalinda-fonts-impl.adb` et `kalinda-resources-impl.adb` sont en CRLF ; les autres fichiers touchés en LF.

**Les applications n'ont pas à être reconstruites** : dans `kalinda.ads`, seuls les commentaires de `FONTS` changent ; `FONT_REC` garde sa forme, les entrées de `FONTS` (0 à 4) leur numéro. `GLOBALES` gagne une variable, mais les applications ne voient pas `src/hide`.

## Méthode

Celle des lots précédents. Lecture de `FONTS` et de ce qui s'en sert (`DRAW` : `GLYPHE`, `STD_TEXT`, `STD_TX_MEAS`), puis un banc hors système (`scripts/essai_polices.sh`) en sept scènes, dont la dernière au hasard contre un modèle, et un vérificateur des polices de la « ROM » lues dans le source (`scripts/verifie_polices.py`). Le même banc, joué sur le lot 6k, montre l'état d'avant : **six scènes sur sept y échouent, et le vérificateur trouve 7 défauts** (2392 échecs comptés pour la graine 1). Puis une scène de plus au banc du chargeur (la police du fichier d'un programme, vue des autres), les mutations (30, dont 28 vues), les bancs voisins (`essai_ressources`, `essai_texte`, `essai_trace`, `essai_chargeur`) et la régression complète.

Les décisions de Vincent sont appliquées : le symbole manquant a sa propre case (253) ; les vrais noms des polices, comparés sans la casse, et le nom d'une famille apportée par un fichier ; Times et Courier gardent les numéros 5 et 6 ; `GET_F_NUM` d'un nom inconnu rend −1 ; une famille absente est remplacée par **Geneva de la taille la plus proche**, puis Chicago 12 ; les polices des fichiers sont prises en charge proprement.

## 6l.1 Ce que la revue a trouvé

La colonne « avant » est ce que fait le lot 6k. S : la scène du banc qui le montre (`KALINDA_LOT_6L_BANC.md`) ; C18 : la scène 18 du banc du chargeur ; V : le vérificateur des polices.

| | Défaut | Avant | Depuis le lot 6l |
|---|---|---|---|
| 1 | **Le cache des polices était commun à tous les programmes et jamais invalidé** | la police choisie par un programme dans son fichier servait aux autres (C18) ; à la fermeture du fichier, **le cache gardait la poignée détruite** : le choix suivant de la même famille et taille rendait un bloc qui n'existe plus (exception dans le Bureau, C18 ; S6, S7) ; une police libérée, détachée ou changée d'ID restait choisie | le choix est gardé pour un programme, une famille, une taille, et tant que les ressources n'ont pas changé : `GLOBALES.VERSION_RESSOURCES`, augmenté par `RESOURCES` à chaque ouverture, fermeture, choix du fichier courant, ajout, retrait, changement d'ID, libération, détachement |
| 2 | **Une police purgée était rendue vide** | `FM_SWAP_FONT` rendait la poignée telle quelle : `DRAW` lisait un bloc vide (exception au tracé) ; avec `SET_RES_LOAD( FALSE )`, `GET_RESOURCE` rendait une poignée vide (S6) | la police rendue est toujours chargée : une police vide est relue dans sa poignée (`LOAD_RESOURCE`) |
| 3 | **Une police d'un fichier était prise telle quelle** | une ressource `'FONT'` trop courte, à la table des emplacements fausse ou à l'en-tête absurde faisait lire `DRAW` hors du bloc (S6) | une police n'est prise que bien formée (`VALIDE`) : discriminants plausibles, taille du bloc, mesures, table des emplacements croissante et dans l'image, largeurs, symbole manquant présent ; sinon elle est ignorée |
| 4 | **Une famille absente donnait Chicago 12** | quelle que soit la taille (S3, S7) | Geneva de la taille la plus proche (la règle du Macintosh), puis Chicago 12 (décision) |
| 5 | Les tailles d'une famille étaient essayées une à une | jusqu'à 253 `GET_RESOURCE` pour une famille absente, à chaque premier choix | relevées par `COUNT_RESOURCES` et `GET_IND_RESOURCE`, puis essayées de la plus proche à la plus lointaine (la plus petite à distance égale) |
| 6 | **`GET_FONT_NAME` levait `CONSTRAINT_ERROR`** dans tout tampon qui n'avait pas la longueur exacte du nom (S1) | et les noms étaient ceux des énumérés (`"SYSTEM_FONT"`, `"NEWYORK"`…) | le nom de la police (`Chicago`, `Geneva`, `New York`, `Monaco`, `Times`, `Courier`), ou celui de la ressource de taille 0 de la famille, qui passe avant ; le tampon est complété à blanc, ou le nom coupé ; à blanc pour une famille sans nom |
| 7 | `GET_F_NUM` comparait à la lettre | `"geneva"`, `"Geneva  "` : −1 (S1) ; les familles d'un fichier, inconnues | sans la casse ni les blancs de fin ; une ressource `'FONT'` de taille 0 portant ce nom donne sa famille ; −1 pour un nom inconnu (décision) |
| 8 | **`REAL_FONT` répondait toujours oui** | (S2, S6, S7) | vrai si la taille exacte existe, bien formée, sans substitution |
| 9 | **`SET_FONT_LOCK` ne faisait rien** | (S6) | la dernière police choisie par le programme, si elle vient d'un fichier : non purgeable (`TRUE`), purgeable à nouveau (`FALSE`) si sa ressource l'est et n'est pas modifiée ; une police de la « ROM » n'est jamais touchée |
| 10 | **Le symbole manquant était collé au ü** | dans les trois polices de la « ROM », le dernier caractère (252) portait le dessin du ü **et** celui du rectangle : un caractère absent était tracé « ü□ », débordant de son avance jusqu'à 15 colonnes, et le ü aussi (S5, V) | le ü reste en 252 ; le rectangle passe en 253, le nouveau dernier caractère ; `FONT_REC` ne change pas, seules les données |
| 11 | Monaco 9 était déclarée proportionnelle | toutes ses avances valent 6 (V) | `LARGEURFIXE` |
| 12 | Les largeurs de rectangle (`F_RECT_WIDTH`) ne couvraient pas le dessin du dernier caractère | (V) | justes une fois le symbole séparé |
| 13 | `FIRST_FMO`, la tête de la liste du cache, n'était pas initialisée | sans effet (la variable valait 0 au chargement) | initialisée |

Ce qui n'était **pas** un défaut :
- le calcul du style (gras, italique, contour, ombre, étendu, condensé) et des mesures, revu au lot 6f : la scène 4 passe sur les deux lots ; il est gardé tel quel ;
- `DRAW` ne verrouille pas la police qu'il compose : la composition du texte (`STD_TEXT`, `STD_TX_MEAS`) n'alloue rien dans les zones de `MEMORY`, la police ne peut donc ni bouger ni être purgée entre `FM_SWAP_FONT` et la fin du tracé ;
- le caractère 106 (`j`) de Chicago a un décalage de −1 : c'est un crénage voulu, que `DRAW` sait tracer (`KERN_MAX`).

## 6l.2 Les règles depuis le lot 6l

**Une police** est une ressource `'FONT'` d'ID famille × 128 + taille (famille 0 à 255, taille 1 à 127), cherchée comme par `GET_RESOURCE` : du fichier de ressources courant du programme vers les fichiers ouverts avant lui, puis la « ROM ». La « ROM » a Chicago 12 (0), Geneva 9 (3) et Monaco 9 (4). La famille 1 est la police d'application, Geneva ; une taille nulle ou négative est la taille du système, 12 ; une taille au-delà de 127 est 127.

**Le choix** (`FM_SWAP_FONT`, et donc tout tracé de texte) : la taille exacte de la famille ; sinon la taille la plus proche de la famille (la plus petite à distance égale), parmi celles que le programme voit ; sinon Geneva de la taille la plus proche ; sinon Chicago 12, qui est toujours là. Pas de mise à l'échelle. Une police mal formée est ignorée, comme si elle n'existait pas. La police rendue est chargée.

**Le nom d'une famille** est celui de sa ressource `'FONT'` de taille 0 (ID famille × 128 ; son contenu ne sert pas), s'il y en a une que le programme voit ; sinon celui de la table : 0 `Chicago`, 1 et 3 `Geneva`, 2 `New York`, 4 `Monaco`, 5 `Times`, 6 `Courier`. `GET_F_NUM` cherche d'abord une ressource `'FONT'` de ce nom dont l'ID est un multiple de 128, puis la table (sauf 1, qui est un alias), sans la casse ni les blancs de fin.

**Le cache** garde au plus 16 choix, du plus récent au plus ancien. Une entrée vaut pour une tâche, une famille, une taille demandées, et pour une valeur de `GLOBALES.VERSION_RESSOURCES`. À chaque usage, la police gardée est rechargée si elle a été purgée, et contrôlée ; si elle ne convient plus, le choix est refait.

**Le verrou** (`SET_FONT_LOCK`) porte sur la dernière police choisie par la tâche qui l'appelle. Il n'agit que sur une police d'un fichier ouvert, encore une ressource `'FONT'` ; la « ROM » n'est jamais purgeable.

## 6l.3 L'interface

| Routine | Entrée | |
|---|---|---|
| `FONTS.GET_FONT_NAME` | 0 | le nom de la police ou de la ressource de taille 0, complété à blanc ou coupé ; ne lève plus d'exception |
| `FONTS.GET_F_NUM` | 1 | sans la casse ni les blancs de fin ; les familles des fichiers ; −1 pour un nom inconnu |
| `FONTS.REAL_FONT` | 2 | vrai si la taille exacte existe |
| `FONTS.SET_FONT_LOCK` | 3 | agit (la dernière police de la tâche, si elle vient d'un fichier) |
| `FONTS.FM_SWAP_FONT` | 4 | Geneva de la taille la plus proche pour une famille absente ; police chargée et bien formée ; choix propre à chaque programme |
| `GLOBALES.VERSION_RESSOURCES` | | nouvelle variable du système |

Les profils ne changent pas. Les polices de la « ROM » ont un caractère de plus (0 à 253).

## 6l.4 Les blocs

### `src/api/kalinda.ads`

Les commentaires des cinq routines de `FONTS` (les profils ne changent pas) :

`src/api/kalinda.ads`, lignes 609–619 après le lot 6k (suite). **Ancre :** `procedure GET_FONT_NAME ( FONT_NUM :SHORT; THE_NAME :out STRING );`

Bloc à remplacer :
```ada
  procedure GET_FONT_NAME               ( FONT_NUM :SHORT; THE_NAME :out STRING );
  procedure GET_F_NUM                   ( FONT_NAME :STRING; THE_NUM :out SHORT );
  function  REAL_FONT                   ( FONT_NUM :SHORT; SIZE :SHORT )                            return BOOLEAN;

                    --  KEEPING FONTS IN MEMORY

  procedure SET_FONT_LOCK               ( LOCK_FLAG :BOOLEAN );

                    --  ADVANCED ROUTINES

  function  FM_SWAP_FONT                ( IN_REC :FM_INPUT )                                        return FM_OUT_PTR;
```
Bloc à insérer :
```ada
  procedure GET_FONT_NAME               ( FONT_NUM :SHORT; THE_NAME :out STRING );  --| LOT 6L : LE NOM DE LA FAMILLE (Chicago, Geneva, New York, Monaco, Times, Courier, OU LE NOM DE SA RESSOURCE 'FONT' DE TAILLE 0), COMPLETE A BLANC OU COUPE ; A BLANC SI ELLE N'EN A PAS
  procedure GET_F_NUM                   ( FONT_NAME :STRING; THE_NUM :out SHORT );  --| LOT 6L : LE NUMERO DE LA FAMILLE DE CE NOM, SANS LA CASSE NI LES BLANCS DE FIN ; -1 SI AUCUNE
  function  REAL_FONT                   ( FONT_NUM :SHORT; SIZE :SHORT )                            return BOOLEAN;  --| LOT 6L : VRAI SI LA TAILLE EXISTE, SANS SUBSTITUTION

                    --  KEEPING FONTS IN MEMORY

  procedure SET_FONT_LOCK               ( LOCK_FLAG :BOOLEAN );  --| LOT 6L : LA DERNIERE POLICE CHOISIE, SI ELLE VIENT D'UN FICHIER, NON PURGEABLE (OU PURGEABLE SI SA RESSOURCE L'EST)

                    --  ADVANCED ROUTINES

  function  FM_SWAP_FONT                ( IN_REC :FM_INPUT )                                        return FM_OUT_PTR;  --| LOT 6L : LA TAILLE EXACTE, SINON LA PLUS PROCHE DE LA FAMILLE, SINON GENEVA DE LA TAILLE LA PLUS PROCHE, SINON CHICAGO 12 ; LA POLICE RENDUE EST CHARGEE ET BIEN FORMEE
```


### `src/hide/globales.ads`

`src/hide/globales.ads`, ligne 38 après le lot 6k (suite). **Ancre :** `VERSION_PROGRAMMES : NATURAL := 0;`

Bloc à remplacer :
```ada
  VERSION_PROGRAMMES                    : NATURAL           := 0;  --| CHANGE A CHAQUE LANCEMENT, FIN OU COMMUTATION
```
Bloc à insérer :
```ada
  VERSION_PROGRAMMES                    : NATURAL           := 0;  --| CHANGE A CHAQUE LANCEMENT, FIN OU COMMUTATION
  VERSION_RESSOURCES                    : NATURAL           := 0;  --| LOT 6L : CHANGE A CHAQUE OUVERTURE, FERMETURE OU CHOIX D'UN FICHIER DE RESSOURCES, A CHAQUE AJOUT, RETRAIT, CHANGEMENT D'ID, LIBERATION OU DETACHEMENT D'UNE RESSOURCE (RESOURCES) ; FONTS Y GARDE SON CACHE
```


### `src/impl_sys/kalinda-resources-impl.adb`

**Les polices de la « ROM ».** Les trois sous-types prennent un caractère de plus :

`src/impl_sys/kalinda-resources-impl.adb`, lignes 98–100 après le lot 6k (suite). **Ancre :** `subtype TFONT_REC_CHICAGO_12 is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 645, 15 );`

Bloc à remplacer :
```ada
  subtype TFONT_REC_CHICAGO_12          is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 645, 15 );
  subtype TFONT_REC_GENEVA_9            is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 460, 12 );
  subtype TFONT_REC_MONACO_9            is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 478, 11 );
```
Bloc à insérer :
```ada
  subtype TFONT_REC_CHICAGO_12          is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 645, 15 );  --| LOT 6L : 253 EST LE SYMBOLE MANQUANT (IL ETAIT COLLE AU U TREMA 252)
  subtype TFONT_REC_GENEVA_9            is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 460, 12 );
  subtype TFONT_REC_MONACO_9            is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 478, 11 );
```


Chicago 12 : le dernier caractère, la fin de la table des emplacements (le symbole commence en colonne 636), la fin de la table des décalages et avances (décalage 1, avance 10) :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 985 après le lot 6k (suite). **Ancre :** `LAST_CHAR => CHAR'VAL( 252 ),`

Bloc à remplacer :
```ada
      LAST_CHAR     => CHAR'VAL( 252 ),
```
Bloc à insérer :
```ada
      LAST_CHAR     => CHAR'VAL( 253 ),
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1223 après le lot 6k (suite). **Ancre :** `601, 601, 601, 601, 601, 607, 617, 617, 617, 617, 623, 623, 629`

Bloc à remplacer :
```ada
      601,   601,   601,   601,   601,   607,   617,   617,   617,   617,   623,   623,   629
```
Bloc à insérer :
```ada
      601,   601,   601,   601,   601,   607,   617,   617,   617,   617,   623,   623,   629,   636
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1241 après le lot 6k (suite). **Ancre :** `( -1, -1),( -1, -1),( -1, -1),( -1, -1),( 1, 8),( 1, 12),( -1, -1),( -1, -1),( -1, -1),( 1`

Bloc à remplacer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  1,  8),(  1, 12),( -1, -1),( -1, -1),( -1, -1),(  1,  8),( -1, -1),(  1,  8),(  1,  8)
```
Bloc à insérer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  1,  8),(  1, 12),( -1, -1),( -1, -1),( -1, -1),(  1,  8),( -1, -1),(  1,  8),(  1,  8),(  1, 10)
```


Geneva 9 (le symbole en colonne 453, décalage 0, avance 7) :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1247 après le lot 6k (suite). **Ancre :** `LAST_CHAR => CHAR'VAL( 252 ),`

Bloc à remplacer :
```ada
      LAST_CHAR     => CHAR'VAL( 252 ),
```
Bloc à insérer :
```ada
      LAST_CHAR     => CHAR'VAL( 253 ),
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1383 après le lot 6k (suite). **Ancre :** `430, 430, 430, 430, 430, 434, 441, 441, 441, 441, 445, 445, 449`

Bloc à remplacer :
```ada
      430,   430,   430,   430,   430,   434,   441,   441,   441,   441,   445,   445,   449
```
Bloc à insérer :
```ada
      430,   430,   430,   430,   430,   434,   441,   441,   441,   441,   445,   445,   449,   453
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1401 après le lot 6k (suite). **Ancre :** `( -1, -1),( -1, -1),( -1, -1),( -1, -1),( 0, 5),( 0, 8),( -1, -1),( -1, -1),( -1, -1),( 0,`

Bloc à remplacer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  5),(  0,  8),( -1, -1),( -1, -1),( -1, -1),(  0,  5),( -1, -1),(  0,  5),(  0,  5)
```
Bloc à insérer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  5),(  0,  8),( -1, -1),( -1, -1),( -1, -1),(  0,  5),( -1, -1),(  0,  5),(  0,  5),(  0,  7)
```


Monaco 9 (le symbole en colonne 473, décalage 1, avance 6 ; la police est à largeur fixe) :

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1408–1411 après le lot 6k (suite). **Ancre :** `LAST_CHAR => CHAR'VAL( 252 ),`

Bloc à remplacer :
```ada
      LAST_CHAR     => CHAR'VAL( 252 ),
      COL           =>  478,
      F_RECT_HEIGHT =>  11,
      FNT_TYPE      => FONTS.PROPORTIONNELLE,
```
Bloc à insérer :
```ada
      LAST_CHAR     => CHAR'VAL( 253 ),
      COL           =>  478,
      F_RECT_HEIGHT =>  11,
      FNT_TYPE      => FONTS.LARGEURFIXE,
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1536 après le lot 6k (suite). **Ancre :** `447, 447, 447, 447, 447, 452, 457, 457, 457, 457, 462, 462, 467`

Bloc à remplacer :
```ada
      447,   447,   447,   447,   447,   452,   457,   457,   457,   457,   462,   462,   467
```
Bloc à insérer :
```ada
      447,   447,   447,   447,   447,   452,   457,   457,   457,   457,   462,   462,   467,   473
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1554 après le lot 6k (suite). **Ancre :** `( -1, -1),( -1, -1),( -1, -1),( -1, -1),( 0, 6),( 0, 6),( -1, -1),( -1, -1),( -1, -1),( 0,`

Bloc à remplacer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),(  0,  6),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),(  0,  6),(  0,  6)
```
Bloc à insérer :
```ada
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),(  0,  6),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),(  0,  6),(  0,  6),(  1,  6)
```


Les images ne changent pas : le dessin du ü et celui du rectangle étaient déjà côte à côte ; la table des emplacements les sépare.

**Le compteur.** `CHANGEMENT`, après `EST_ROM` :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2076 après le lot 6k (suite). **Ancre :** `end EST_ROM;`

Bloc à remplacer :
```ada
end       EST_ROM;
```
Bloc à insérer :
```ada
end       EST_ROM;
--______________________________________________________________________________________________________________________
          procedure           CHANGEMENT          is         --| LOT 6L : LES RESSOURCES QU'UN PROGRAMME
begin                                                        --| VOIT VONT PEUT-ETRE CHANGER (FONTS GARDE
  if GLOBALES.VERSION_RESSOURCES = NATURAL'LAST then         --| SON CACHE TANT QUE LE COMPTE NE BOUGE PAS)
    GLOBALES.VERSION_RESSOURCES := 0;
  else
    GLOBALES.VERSION_RESSOURCES := GLOBALES.VERSION_RESSOURCES + 1;
  end if;
end       CHANGEMENT;
```


puis son appel, en tête de huit routines :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2654 après le lot 6k (suite). **Ancre :** `begin (celui de FERME_CARTE)`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 2706 après le lot 6k (suite). **Ancre :** `begin (celui de OPEN_RES_FILE)`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 2883 après le lot 6k (suite). **Ancre :** `begin (celui de USE_RES_FILE)`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3050 après le lot 6k (suite). **Ancre :** `begin (celui de RELEASE_RESOURCE)`

Bloc à remplacer :
```ada
begin                                                        --| POIGNEE SERT A TOUS LES PROGRAMMES
```
Bloc à insérer :
```ada
begin                                                        --| POIGNEE SERT A TOUS LES PROGRAMMES
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3066 après le lot 6k (suite). **Ancre :** `begin (celui de DETACH_RESOURCE)`

Bloc à remplacer :
```ada
begin                                                        --| ENCORE ECRITE (DetachResource) : RES_ATTR_ERR
```
Bloc à insérer :
```ada
begin                                                        --| ENCORE ECRITE (DetachResource) : RES_ATTR_ERR
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3180 après le lot 6k (suite). **Ancre :** `begin (celui de SET_RES_INFO)`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3326 après le lot 6k (suite). **Ancre :** `begin (celui de ADD_RESOURCE)`

Bloc à remplacer :
```ada
begin                                                        --| OU EN LECTURE SEULE. UN NOM DE PLUS DE 255 CARACTERES :
```
Bloc à insérer :
```ada
begin                                                        --| OU EN LECTURE SEULE. UN NOM DE PLUS DE 255 CARACTERES :
  CHANGEMENT;                                                --| LOT 6L
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3354 après le lot 6k (suite). **Ancre :** `begin (celui de RMVE_RESOURCE)`

Bloc à remplacer :
```ada
begin                                                        --| RMV_RES_FAILED POUR LA "ROM", UN FICHIER EN LECTURE
```
Bloc à insérer :
```ada
begin                                                        --| RMV_RES_FAILED POUR LA "ROM", UN FICHIER EN LECTURE
  CHANGEMENT;                                                --| LOT 6L
```


`FERME_CARTE` sert à `CLOSE_RES_FILE` et à `RSRC_ZONE_INIT` (la fin d'un programme) ; `RMVE_RESOURCE` et `ADD_RESOURCE` couvrent aussi l'ajout ou le retrait d'une police. Le compte peut monter pour rien (une ouverture qui échoue) : il ne coûte alors qu'un nouveau choix.

### `src/impl_sys/kalinda-fonts-impl.adb`

En entier dans `KALINDA_LOT_6L_MODULE.md`. Dans l'ordre du texte :
- l'en-tête : ce que fait le module, et ce qu'il faisait ;
- les déclarations : `NOMS` (les noms de la table), la page du cache avec sa tâche et sa version, `DERNIERES` (la dernière police de chaque tâche) ;
- les outils : `PLACE_DE`, `MAJ`, `SANS_BLANCS`, `MEMES`, `REMPLIT`, `VALIDE`, `PRETE`, `ESSAI`, `PROCHE`, `TROUVE` ;
- les cinq routines de la table de saut ; `FM_SWAP_FONT` garde le calcul du style du lot 6f ;
- l'élaboration : la liste libre du cache, `FIRST_FMO` à 0, la table de saut.

### Le banc et les scripts

- `src/essais/essai_polices.adb` : le banc (nouveau) ;
- `scripts/essai_polices.sh` : construit le banc, passe le vérificateur, joue les graines (nouveau) ;
- `scripts/verifie_polices.py` : le vérificateur des polices de la « ROM » (nouveau) ;
- `src/essais/eprouvette_corps.adb` : la commande `POLI nom` ; `src/essais/banc_chargeur.adb` : la scène 18 et la fonction `POLICE` ; `scripts/essai_chargeur.sh` : 18 scènes ;
- `src/essais/essai_trace.adb` : le modèle de choix de police du banc du tracé suit la nouvelle règle (Geneva avant Chicago) ;
- `.gitignore` : `essai_polices_x86_64_X11`.

### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : un paragraphe sur les polices (ressources `'FONT'`, le choix, les noms, le verrou), et une limite (trois polices dans la « ROM », pas de mise à l'échelle).

La suite : `KALINDA_LOT_6L_MODULE.md` (le module), `KALINDA_LOT_6L_BANC.md` (les essais et les points à valider).
