# KALINDA — Lot 6i : trois entrées dans `DRAW` (`EQUAL_RECT`, `SET_RAND_SEED`, `GET_RAND_SEED`)

Base : lot 6h (`KALINDA_LOT_6H.patch` appliqué sur le commit « revue de TEXT_EDIT faite », `8266d60`). Patch : `KALINDA_LOT_6I.patch` (`git diff -M --binary lot6h lot6i`), 5 fichiers (+116 / −4 lignes).

Les numéros de ligne se rapportent à l'état après le lot 6h. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6I.patch`. `kalinda-draw.adb` et `kalinda-draw-impl.adb` sont en CRLF, `kalinda.ads` et le banc en LF.

**Les applications sont à reconstruire** (`make_appli_x86_64_X11.sh`), comme après le lot 6h : `kalinda.ads` change. Les entrées existantes de la table de `DRAW` gardent leur numéro ; les trois nouvelles sont ajoutées à la fin (116 à 118).

## Objet

Ces trois entrées étaient en attente depuis les lots 6b et 6d, pour ne changer la table de `DRAW` qu'une fois. Le lot 6h oblige déjà à reconstruire les applications : c'est le moment.

| Entrée | Numéro | Rôle |
|---|---|---|
| `EQUAL_RECT( RECT1, RECT2 ) return BOOLEAN` | 116 | vrai si les quatre côtés sont les mêmes |
| `SET_RAND_SEED( SEED :LONG )` | 117 | pose la graine de `RANDOM` du programme courant |
| `GET_RAND_SEED return LONG` | 118 | rend cette graine |

## 6i.1 `EQUAL_RECT`

Comme `EqualRect` du Macintosh, elle compare les côtés, pas les pixels : deux rectangles vides de côtés différents ne sont pas égaux. C'est aussi ce que fait l'égalité prédéfinie de `RECT` ; l'entrée existe pour qu'une application écrite d'après Inside Macintosh la trouve.

## 6i.2 La graine de `RANDOM`

Depuis le lot 6d, `RANDOM` est le générateur de Lehmer (graine × 16 807 modulo 2³¹ − 1), et la graine est une globale de programme (`RAND_SEED`), qui vaut 1 au lancement. Une application tirait donc toujours la même suite, sans pouvoir la changer : sur le Macintosh elle écrit elle-même la variable `randSeed`, mais dans KALINDA une variable de l'interface serait une copie propre à l'application, que le système ne lit pas. Il faut deux entrées.

- **`SET_RAND_SEED`** pose la graine. Le générateur demande une graine de 1 à 2³¹ − 2 : la valeur donnée est prise modulo 2³¹ − 1 (une valeur négative y est ramenée), et 0, d'où `RANDOM` ne sortirait plus, devient 1.
- **`GET_RAND_SEED`** rend la graine courante. La reposer plus tard redonne la même suite : c'est le moyen de rejouer un tirage.

Chaque programme a sa graine ; celle du Bureau n'est pas touchée par une application.

## 6i.3 Les blocs

### `src/api/kalinda.ads`

`src/api/kalinda.ads`, ligne 431 après le lot 6h. **Ancre :** `function EMPTY_RECT ( R :RECT ) return BOOLEAN;`

Bloc à remplacer :
```ada
  function  EMPTY_RECT                  ( R :RECT )                                                 return BOOLEAN;  --| VRAI SI RECTANGLE VIDE
```
Bloc à insérer :
```ada
  function  EMPTY_RECT                  ( R :RECT )                                                 return BOOLEAN;  --| VRAI SI RECTANGLE VIDE
  function  EQUAL_RECT                  ( RECT1, RECT2 :RECT )                                      return BOOLEAN;  --| LOT 6I : VRAI SI LES QUATRE COTES SONT LES MEMES (DEUX RECTANGLES VIDES DE COTES DIFFERENTS NE SONT PAS EGAUX)
```


`src/api/kalinda.ads`, ligne 528 après le lot 6h. **Ancre :** `function RANDOM return SHORT;`

Bloc à remplacer :
```ada
  function  RANDOM                                                                                  return SHORT;  --| ENTIER UNIFORMEMENT DISTRIBUE
```
Bloc à insérer :
```ada
  function  RANDOM                                                                                  return SHORT;  --| ENTIER UNIFORMEMENT DISTRIBUE
  procedure SET_RAND_SEED               ( SEED :LONG );      --| LOT 6I : POSE LA GRAINE DE RANDOM DU PROGRAMME (randSeed ; 1 AU LANCEMENT), RAMENEE DANS 1 .. 2**31 - 2
  function  GET_RAND_SEED                                                                           return LONG;  --| LOT 6I : LA GRAINE COURANTE : LA REPOSER REDONNE LA MEME SUITE
```


### `src/api_bdy/kalinda-draw.adb`

La table passe de 116 à 119 entrées, et les trois corps de saut s'ajoutent après `MAP_POLY` :

`src/api_bdy/kalinda-draw.adb`, ligne 11 après le lot 6h. **Ancre :** `subtype DRAW_TOC is DISPATCH.TOC ( 0..115 );`

Bloc à remplacer :
```ada
  subtype DRAW_TOC            is DISPATCH.TOC ( 0..115 );    --| MODELE DE LA TABLE DES SAUTS POUR L UNITE DRAW
```
Bloc à insérer :
```ada
  subtype DRAW_TOC              is DISPATCH.TOC ( 0..118 );  --| MODELE DE LA TABLE DES SAUTS POUR L UNITE DRAW
```


`src/api_bdy/kalinda-draw.adb`, ligne 1380 après le lot 6h. **Ancre :** `--|#######################################################################################`

Bloc à remplacer :
```ada
--|#################################################################################################
```
Bloc à insérer :
```ada
--|#################################################################################################
--|                 FUNCTION EQUAL_RECT                     (116)
function EQUAL_RECT ( RECT1, RECT2 :RECT ) return BOOLEAN is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_EQUAL_RECT ( RECT1, RECT2 :RECT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_EQUAL_RECT ); for JMP_EQUAL_RECT use at JMP_TBL( 116 );

begin return JMP_EQUAL_RECT ( RECT1, RECT2 ); end EQUAL_RECT;
pragma INLINE( EQUAL_RECT );
--|#################################################################################################
--|                 PROCEDURE SET_RAND_SEED                 (117)
procedure SET_RAND_SEED ( SEED :LONG ) is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_RAND_SEED ( SEED :LONG );
  pragma INTERFACE ( ADA, JMP_SET_RAND_SEED ); for JMP_SET_RAND_SEED use at JMP_TBL( 117 );

begin JMP_SET_RAND_SEED ( SEED ); end SET_RAND_SEED;
pragma INLINE( SET_RAND_SEED );
--|#################################################################################################
--|                 FUNCTION GET_RAND_SEED                  (118)
function GET_RAND_SEED return LONG is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_RAND_SEED return LONG;
  pragma INTERFACE ( ADA, JMP_GET_RAND_SEED ); for JMP_GET_RAND_SEED use at JMP_TBL( 118 );

begin return JMP_GET_RAND_SEED; end GET_RAND_SEED;
pragma INLINE( GET_RAND_SEED );
--|#################################################################################################
```


### `src/impl_sys/kalinda-draw-impl.adb`

Les déclarations numérotées et la taille de la table :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 186–189 après le lot 6h. **Ancre :** `procedure MAP_POLY ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );`

Bloc à remplacer :
```ada
  procedure MAP_POLY                    ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );  --| (115)


  DRAW_TOC                    :constant DISPATCH.TOC ( 0..115 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  procedure MAP_POLY                    ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );  --| (115)
  function  EQUAL_RECT                  ( RECT1, RECT2 :RECT )                                      return BOOLEAN;  --| (116) LOT 6I
  procedure SET_RAND_SEED               ( SEED :LONG );      --| (117) LOT 6I
  function  GET_RAND_SEED                                                                           return LONG;  --| (118) LOT 6I


  DRAW_TOC                    :constant DISPATCH.TOC ( 0..118 ) := (  --| TABLE DE SAUT
```


La fin de la table :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 300 après le lot 6h. **Ancre :** `IMPL.MAP_RGN'ADDRESS, IMPL.MAP_POLY'ADDRESS`

Bloc à remplacer :
```ada
                    IMPL.MAP_RGN'ADDRESS,                   IMPL.MAP_POLY'ADDRESS
```
Bloc à insérer :
```ada
                    IMPL.MAP_RGN'ADDRESS,                   IMPL.MAP_POLY'ADDRESS,

                                        --  LOT 6I                                                                      (116 .. 118)

                    IMPL.EQUAL_RECT'ADDRESS,                IMPL.SET_RAND_SEED'ADDRESS,
                    IMPL.GET_RAND_SEED'ADDRESS
```


`EQUAL_RECT`, après `EMPTY_RECT` :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1101 après le lot 6h. **Ancre :** `end;`

Bloc à remplacer :
```ada
end;
```
Bloc à insérer :
```ada
end;
--|#################################################################################################
--|       FUNCTION EQUAL_RECT
function EQUAL_RECT ( RECT1, RECT2 :RECT ) return BOOLEAN is  --| LOT 6I : LES QUATRE COTES SONT COMPARES (EqualRect) : DEUX
begin                                                        --| RECTANGLES VIDES DE COTES DIFFERENTS NE SONT PAS EGAUX
  return RECT1.TOP_LEFT.V  = RECT2.TOP_LEFT.V  and then RECT1.TOP_LEFT.H  = RECT2.TOP_LEFT.H
     and then RECT1.BOT_RIGHT.V = RECT2.BOT_RIGHT.V and then RECT1.BOT_RIGHT.H = RECT2.BOT_RIGHT.H;
end;
```


`SET_RAND_SEED` et `GET_RAND_SEED`, après `RANDOM` :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1878 après le lot 6h. **Ancre :** `--|#######################################################################################`

Bloc à remplacer :
```ada
--|#################################################################################################
```
Bloc à insérer :
```ada
--|#################################################################################################
--|       PROCEDURE SET_RAND_SEED
procedure SET_RAND_SEED ( SEED :LONG ) is                    --| LOT 6I : LA GRAINE DE RANDOM DU PROGRAMME COURANT (randSeed,
  G                             : constant APROG_TASK_GLOBS   := GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );  --| QU'UNE APPLICATION DU MACINTOSH ECRIVAIT ELLE-MEME). LE
  S                             : LONG_LONG                   := LONG_LONG( SEED ) mod 2_147_483_647;  --| GENERATEUR DE LEHMER VEUT UNE GRAINE DE 1 A 2**31 - 2 : ELLE
begin                                                        --| EST PRISE MODULO 2**31 - 1, ET 0 (D'OU RANDOM NE SORTIRAIT
  if S = 0 then S := 1; end if;                              --| PLUS) DEVIENT 1
  G.all.RAND_SEED := LONG( S );
end;
--|#################################################################################################
--|       FUNCTION GET_RAND_SEED
function GET_RAND_SEED return LONG is                        --| LOT 6I : LA GRAINE COURANTE ; LA REPOSER PAR SET_RAND_SEED
begin                                                        --| REDONNE LA MEME SUITE
  return GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.RAND_SEED;
end;
--|#################################################################################################
```


### `doc/KALINDA_APPLICATIONS.md`

Un paragraphe « Hasard » est ajouté à la section 1, après « Mémoire » (dans le patch) : `RANDOM`, la graine qui vaut 1 au lancement, `SET_RAND_SEED` pour varier la suite, `GET_RAND_SEED` pour la rejouer, `EQUAL_RECT`.

## 6i.4 Le banc et la régression

**Le banc** `scripts/essai_trace.sh` garde ses 27 sortes d'opérations ; celle de `RANDOM` (lot 6d) est étendue (`src/essais/essai_trace.adb`, dans le patch) :
- avant chaque tirage, `GET_RAND_SEED` doit rendre la graine que le modèle attend ;
- une fois sur trois, `SET_RAND_SEED` pose une graine tirée au hasard, dont 0, 1, 2³¹ − 2, 2³¹ − 1, −2³¹ et des valeurs négatives ; la graine relue et la suite de `RANDOM` doivent être celles du modèle ;
- `EQUAL_RECT` est comparée à la comparaison des quatre côtés, sur un rectangle tiré au hasard et sa copie, parfois décalée d'un pixel sur un côté, dans les deux sens de l'appel.

12 graines de 600 opérations passent, comme le banc des régions (`essai_regions.sh`).

**Trois mutations** (`mutations6i.py`), sur 4 graines de 300 opérations :

| Mutation | Vue | Premier écart |
|---|---|---|
| M1 SET\_RAND\_SEED : la graine 0 gardee | oui, 4 graines sur 4 | GRAINE 1 OPERATION 242 : SET\_RAND\_SEED 2147483647 |
| M2 SET\_RAND\_SEED : la graine pas ramenee modulo 2\*\*31 - 1 | oui, 4 graines sur 4 | GRAINE 1 OPERATION 82 : SET\_RAND\_SEED-2147483648 |
| M3 EQUAL\_RECT : le cote droit pas compare | oui, 3 graines sur 4 | GRAINE 2 OPERATION 281 : EQUAL\_RECT, ATTENDU FALSE |

**La régression.** Les applications reconstruites, les 40 scénarios (37 « VIVANT », `arret`, `barres` et `refus` sortis par le code 0, leurs volumes cohérents), les persistances 2 à 7 et `essai_catalogue.sh` (64 puis 11 contrôles) passent ; la seule exception aux consoles est le `CONSTRAINT_ERROR` voulu de Bonjour. Les 347 captures, comparées à celles du lot 6h, ne diffèrent que par l'heure de l'Horloge (29) et les dates des fenêtres d'informations (11). La session a été interrompue pendant la régression : les huit derniers scénarios, les persistances et le catalogue ont été rejoués ensuite.

## 6i.5 Points à valider

1. **Une graine hors de 1 à 2³¹ − 2** est ramenée dans cet intervalle (modulo 2³¹ − 1, et 0 devient 1) plutôt que refusée par `CONSTRAINT_ERROR`. `GET_RAND_SEED` rend donc la graine ramenée, pas toujours celle qu'on a posée.
2. **Les noms** `SET_RAND_SEED` et `GET_RAND_SEED` : Inside Macintosh n'a pas de routine pour cela (la variable `randSeed`), ils sont donc de KALINDA.

**Rappel.** Les quatre points du lot 6e (fin de `KALINDA_LOT_6E_SUITE.md`) n'ont pas été validés expressément : la découpe de `COPY_BITS` par le `PORT_RECT`, la règle de mise à l'échelle, `COPY_MASK` qui met à l'échelle alors que `kalinda.ads` dit « sans dilatation », le motif calé sur le coin du plan. Si `COPY_MASK` doit rester comme il est, le commentaire de `kalinda.ads` est à corriger ; je le ferai avec le lot suivant.

**Étape suivante** : la revue de `RESOURCES` (lot 6j).
