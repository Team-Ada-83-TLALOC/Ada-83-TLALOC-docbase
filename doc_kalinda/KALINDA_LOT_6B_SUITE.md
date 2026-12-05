# KALINDA — Lot 6b : revue de `DRAW` (1) — les régions (suite)

Suite de `KALINDA_LOT_6B.md`. Mêmes conventions : numéros de ligne après le lot 6a, commentaires `--|` ramenés en colonne 61.

## 6b.4 `INSET_RGN`, `OFFSET_RGN`

**`INSET_RGN`** contracte une région (ou la dilate, si le déplacement est négatif). L'algorithme est bon, et il est gardé :
1. contracter chaque ligne, en H ;
2. transposer la région (échanger H et V dans chaque point d'inversion) ;
3. contracter de nouveau chaque ligne, cette fois de la quantité prévue en V ;
4. transposer de nouveau.

Mais l'ancienne version présentait plusieurs défauts :
- elle écrivait les lignes contractées **dans la région qu'elle était en train de lire**, alors qu'une ligne contractée peut avoir plus de changements que l'originale ;
- ses quatre tables avaient 1024 valeurs ;
- une étape qui rendait la région vide ou rectangulaire (sans données) faisait échouer la suivante.

Elle est réécrite :
- `PASSE` contracte les lignes dans une table à part, agrandie au besoin, et rend la région en forme normale ;
- `TRANSPOSER` échange H et V. Pour un rectangle, il échange simplement les coordonnées du cadre ;
- une région vide n'est pas touchée.

Toute la procédure est remplacée : dans `kalinda-draw-impl.adb`, de `procedure INSET_RGN` (ligne 1404 après le lot 6a) jusqu'au `end;` qui précède `--|  PROCEDURE SECT_RGN` (ligne 1485), par :

```ada
procedure INSET_RGN ( RGN :in out RGN_HDL; DH_DV : POINT ) is  --| LOT 6B : RECRIT. LES LIGNES SONT CONTRACTEES (OU DILATEES)
  use RGNS;                                                  --| EN H, LA REGION EST TRANSPOSEE (H ET V ECHANGES), SES LIGNES
  UN                            : constant SHORT              := POSITIVE_SHORT'FIRST;  --| SONT CONTRACTEES EN V, ET ELLE EST TRANSPOSEE A NOUVEAU
  TMAX                          : constant LONG               := LONG( POSITIVE_SHORT'LAST ) - 1;  --| LA PLUS GRANDE TABLE

  function  LONGUEUR            ( S :SEGMENTS ) return LONG is  --| LE NOMBRE DE H D'UNE LIGNE RANGEE AU DEBUT DE S
    N                           : SHORT                       := UN;
  begin
    while S.all.all.T( N ) /= END_MARK loop N := N + 1; end loop;
    return LONG( N - UN );
  end LONGUEUR;

  procedure PASSE               ( D :SHORT ) is              --| CONTRACTER LES LIGNES DE D DE CHAQUE COTE (DILATER SI D < 0)
  begin
    if EMPTY_RGN( RGN ) then return; end if;
    if RGN.all.all.T'LENGTH = 0 then                         --| UN RECTANGLE : INSET_RECT LE MET A ((0,0),(0,0)) S'IL DEVIENT VIDE
      INSET_RECT( RGN.all.all.E, ( H => D, V => 0 ) );
      return;
    end if;
    declare
      TA                        : constant NATURAL            := RGN.all.all.T'LENGTH;  --| UNE LIGNE, CUMULEE OU CONTRACTEE, A MOINS DE TA VALEURS
      CQ, CT, CP, CC            : SEGMENTS                    := RGNS.NEW_HANDLE( TA );  --| CUMUL, TEMPORAIRE, CONTRACTEE PRECEDENTE, CONTRACTEE
      CR                        : SEGMENTS                    := RGNS.NEW_HANDLE( TA );  --| LE RESULTAT, AGRANDI AU BESOIN
      LA                        : SHORT                       := UN;  --| INDICE DANS LA REGION
      IR                        : SHORT                       := UN;  --| INDICE DANS LE RESULTAT
      DST                       : SHORT;
      V                         : SHORT;
      ECHANGE                   : SEGMENTS;
      BESOIN, TAILLE            : LONG;
    begin
      CQ.all.all.T( UN ) := END_MARK; CP.all.all.T( UN ) := END_MARK;  --| CUMUL ET CONTRACTEE PRECEDENTE VIDES
      loop
        V := RGN.all.all.T( LA );
        exit when V = END_MARK;                              --| FIN DE LA REGION
        LA := LA + 1;
        XOR_ACCU( RGN, CQ, CT, LA, UN, UN );                 --| LA LIGNE COURANTE DE LA REGION (LA PASSE A LA SUIVANTE)
        CONTRACTE_SEGMENTS( CQ, CC, D, UN, UN );             --| CONTRACTEE
        BESOIN := LONG( IR ) + LONGUEUR( CP ) + LONGUEUR( CC ) + 3;  --| LE CHANGEMENT A AU PLUS LES H DES DEUX LIGNES, PLUS LE V,
        if BESOIN > LONG( CR.all.all.T'LAST ) then           --| LA MARQUE DE LIGNE ET LA MARQUE FINALE
          if BESOIN > TMAX then raise STORAGE_ERROR; end if;  --| REGION TROP GRANDE (rgnTooBigErr)
          TAILLE := 2 * LONG( CR.all.all.T'LAST );
          if TAILLE < BESOIN then TAILLE := BESOIN; end if;
          if TAILLE > TMAX then TAILLE := TMAX; end if;
          RGNS.SET_HANDLE_SIZE( CR, NATURAL( TAILLE ) );
        end if;
        CR.all.all.T( IR ) := V; DST := IR + 1;
        XOR_SEGMENTS_LIGNE_LR( CP, CC, CR, UN, UN, DST );    --| LE CHANGEMENT EN V, SUIVI DE SA MARQUE
        if DST /= IR + 2 then IR := DST; end if;             --| UN CHANGEMENT VIDE N'EST PAS GARDE
        ECHANGE := CP; CP := CC; CC := ECHANGE;              --| LA CONTRACTEE DEVIENT LA PRECEDENTE
      end loop;
      CR.all.all.T( IR ) := END_MARK;
      TRANSFEREREGION( CR, IR, RGN );                        --| CADRE ET FORME NORMALE
      DISPOSE_RGN( CQ ); DISPOSE_RGN( CT ); DISPOSE_RGN( CP ); DISPOSE_RGN( CC ); DISPOSE_RGN( CR );
    end;
  end PASSE;

  procedure TRANSPOSER is                                    --| ECHANGER H ET V
  begin
    if EMPTY_RGN( RGN ) then return; end if;
    if RGN.all.all.T'LENGTH = 0 then
      declare
        E                       : RECT                        renames RGN.all.all.E;
      begin
        E := ( ( H => E.TOP_LEFT.V, V => E.TOP_LEFT.H ), ( H => E.BOT_RIGHT.V, V => E.BOT_RIGHT.H ) );
      end;
      return;
    end if;
    declare
      POINTS                    : COLLECTEUR;                --| LES POINTS D'INVERSION DE LA REGION
      C                         : POINT;
    begin
      DEVELOPPE_EN_POINTS( RGN, POINTS );
      for NP in POINTS.all.all.T'FIRST .. POINTS.all.all.E loop
        C := DECOMPOSE( POINTS.all.all.T( NP ) );
        POINTS.all.all.T( NP ) := COMPOSE( ( V => C.H, H => C.V ) );  --| TRANSPOSES
      end loop;
      TRIER( POINTS );
      FABRIQUER( RGN, POINTS );                              --| LA REGION TRANSPOSEE (DISTINCTS, LES POINTS N'ONT PAS DE DOUBLON)
      COLLECTEURS.DISPOS_HANDLE( POINTS );
    end;
  end TRANSPOSER;

begin
  if EMPTY_RGN( RGN ) then                                   --| POIGNEE NULLE OU REGION VIDE : RIEN A FAIRE
    return;
  end if;
  if RGN.all.all.T'LENGTH = 0 then                           --| UN RECTANGLE
    INSET_RECT( RGN.all.all.E, DH_DV );
    return;
  end if;
  PASSE( DH_DV.H );                                          --| LES LIGNES
  TRANSPOSER;
  PASSE( DH_DV.V );                                          --| LES COLONNES
  TRANSPOSER;
end INSET_RGN;
```

**`OFFSET_RGN`** déplaçait le cadre d'une région vide : elle n'était plus en forme normale, et n'était plus égale (`EQUAL_RGN`) à une autre région vide. Elle n'est plus touchée.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1370–1371 après le lot 6a. **Ancre :** `dans OFFSET_RGN : if RGN = null then`

Bloc à remplacer :
```ada
  if RGN = null then                                         --| EN CAS DE POIGNEE NIL, ON NE FAIT RIEN
    return;
```
Bloc à insérer :
```ada
  if EMPTY_RGN( RGN ) then                                   --| LOT 6B : POIGNEE NULLE OU REGION VIDE (QUI GARDE SON CADRE
    return;                                                  --| ((0,0),(0,0))), ON NE FAIT RIEN
```


## 6b.5 Les questions : `PT_IN_RECT`, `PT_IN_RGN`, `RECT_IN_RGN`, `PT_2_RECT`

**`PT_IN_RECT`.** Sur le Macintosh, un point désigne le coin haut gauche d'un pixel, et le rectangle `(left, top, right, bottom)` contient les pixels `left <= h < right` et `top <= v < bottom` (Inside Macintosh I-175). `PT_IN_RECT` comptait aussi le bord droit et le bord bas. Elle est appelée 15 fois hors de `DRAW` : `FIND_WINDOW` (case de fermeture), les contrôles, Standard File, les dialogues, TextEdit, le Finder et l'IDE. Pour eux, la différence porte sur la dernière colonne et la dernière ligne de chaque zone.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1053–1055 après le lot 6a. **Ancre :** `dans PT_IN_RECT : return not (`

Bloc à remplacer :
```ada
  return not (
    (PT.V < R.TOP_LEFT.V) or else (PT.V > R.BOT_RIGHT.V) or else (PT.H < R.TOP_LEFT.H) or else (PT.H > R.BOT_RIGHT.H)
  );
```
Bloc à insérer :
```ada
  return PT.V >= R.TOP_LEFT.V and then PT.V < R.BOT_RIGHT.V and then PT.H >= R.TOP_LEFT.H and then PT.H < R.BOT_RIGHT.H;  --| LOT 6B : LE BORD BAS ET LE BORD DROIT SONT DEHORS
```


**`PT_IN_RGN`** devait, pour chaque ligne de la région, tenir le cumul des lignes précédentes, puis chercher le point dans ce cumul. Elle cherchait en fait **dans la région elle-même**, à l'indice du cumul : la réponse était fausse dès que la région n'était pas rectangulaire. Elle comptait aussi la fin d'un segment dedans. Elle compte maintenant la parité des points d'inversion au-dessus et à gauche du pixel (6b.1). Elle n'alloue plus de table de travail.

**`RECT_IN_RGN`** testait les deux coins de la diagonale (« SIMPLIFIE »). Inside Macintosh : vrai si **un pixel** du rectangle est dans la région. Un cadre disjoint donne faux, une région rectangulaire donne vrai ; sinon, l'intersection est calculée et testée.

Les deux fonctions sont remplacées ensemble : dans `kalinda-draw-impl.adb`, de `function PT_IN_RGN` (ligne 1512 après le lot 6a) jusqu'au `end;` de `RECT_IN_RGN` (ligne 1562), en gardant entre elles les deux lignes de commentaire, par :

```ada
function PT_IN_RGN ( PT : POINT; RGN : RGN_HDL ) return BOOLEAN is  --| LOT 6B : LE PIXEL (H, V) EST DANS LA REGION SI LES POINTS
  DEDANS                        : BOOLEAN                     := FALSE;  --| D'INVERSION (VI, HI) TELS QUE VI <= V ET HI <= H SONT EN
begin                                                        --| NOMBRE IMPAIR. PAS DE TABLE DE TRAVAIL
  if EMPTY_RGN ( RGN ) then                                  --| ON NE PEUT ETRE DANS UNE REGION INEXISTANTE OU VIDE
    return FALSE;
  end if;
  if not PT_IN_RECT ( PT, RGN.all.all.E ) then               --| SI LE POINT N'EST PAS DANS LE RECTANGLE ENGLOBANT, TERMINER
    return FALSE;
  end if;
  if RGN.all.all.T'LENGTH = 0 then                           --| ON EST DANS L'ENGLOBANT, SI LA REGION EST RECTANGULAIRE, RENDRE VRAI
    return TRUE;
  end if;
  declare
    T                           : RGNS.TABLE_ELEMENTS         renames RGN.all.all.T;
    I                           : SHORT                       := T'FIRST;
    M                           : SHORT;
  begin
    loop
      M := T( I ); I := I + 1;                               --| LE V DE LA LIGNE, OU LA MARQUE DE FIN DE REGION
      exit when M = END_MARK or else M > PT.V;               --| LES LIGNES SOUS LE POINT NE COMPTENT PAS
      loop
        M := T( I ); I := I + 1;
        exit when M = END_MARK;
        if M <= PT.H then DEDANS := not DEDANS; end if;      --| UN POINT D'INVERSION A GAUCHE DU PIXEL (OU SUR LUI)
      end loop;
    end loop;
  end;
  return DEDANS;
end;
```
```ada
--|#################################################################################################
--|  FUNCTION RECT_IN_RGN
```
```ada
function RECT_IN_RGN ( R : RECT; RGN : RGN_HDL ) return BOOLEAN is  --| LOT 6B : VRAI SI LE RECTANGLE ET LA REGION ONT UN PIXEL
  INTER                         : RECT;                      --| COMMUN (C'ETAIT LES DEUX COINS DE LA DIAGONALE)
  TMP                           : RGN_HDL;
  REPONSE                       : BOOLEAN;
begin
  if EMPTY_RECT( R ) or else EMPTY_RGN( RGN ) then return FALSE; end if;
  INTER := N_RECT_INTERSECT( ( R, RGN.all.all.E ) );
  if EMPTY_RECT( INTER ) then return FALSE; end if;          --| HORS DU CADRE
  if RGN.all.all.T'LENGTH = 0 then return TRUE; end if;      --| UNE REGION RECTANGULAIRE : LE CADRE SUFFIT
  TMP := NEW_RGN;
  RECT_RGN( TMP, INTER );
  SECT_RGN( TMP, RGN, TMP );                                 --| L'INTERSECTION EST-ELLE VIDE ?
  REPONSE := not EMPTY_RGN( TMP );
  DISPOSE_RGN( TMP );
  return REPONSE;
end;
```

**`PT_2_RECT`** rendait `( PT1, PT2 )`, qui est un rectangle vide si `PT2` est au-dessus ou à gauche de `PT1`. Inside Macintosh : le plus petit rectangle qui contient les deux points.

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1061 après le lot 6a. **Ancre :** `DST_RECT := ( PT1, PT2 );`

Bloc à remplacer :
```ada
  DST_RECT := ( PT1, PT2 );
```
Bloc à insérer :
```ada
  DST_RECT := ( PT1, PT2 );                                  --| LOT 6B : NORMALISE (C'ETAIT ( PT1, PT2 ))
  if PT2.H < PT1.H then DST_RECT.TOP_LEFT.H := PT2.H; DST_RECT.BOT_RIGHT.H := PT1.H; end if;
  if PT2.V < PT1.V then DST_RECT.TOP_LEFT.V := PT2.V; DST_RECT.BOT_RIGHT.V := PT1.V; end if;
```


## 6b.6 Les blocs qui bougent

Une région, un collecteur et un port sont des **poignées relogeables** : une allocation (`NEW_HANDLE`, `SET_HANDLE_SIZE`) peut compacter la zone et les déplacer (lot 6a). Un `renames X.all.all` désigne l'ancienne place. Le banc l'a montré sur `COPY_RGN`, qui renommait le cadre de la source, agrandissait la destination, puis copiait ce cadre : de temps en temps, `((0,0),(0,0))` au lieu du vrai cadre.

Corrigés dans ce lot :
- **`COPY_RGN`** copie le cadre au lieu de le renommer ;
- **`FABRIQUER`** et **`DEVELOPPE_EN_POINTS`** renomment le collecteur et la région après l'allocation ;
- **`AJOUTE_SEGMENT`** renomme le collecteur après l'agrandissement (6b.2).

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1329 après le lot 6a. **Ancre :** `CADRE : RECT renames SRC_RGN.all.all.E;`

Bloc à remplacer :
```ada
    CADRE           : RECT    renames SRC_RGN.all.all.E;     --| LE CADRE DE LA REGION SOURCE
```
Bloc à insérer :
```ada
    CADRE                       : constant RECT               := SRC_RGN.all.all.E;  --| LOT 6B : COPIE (UN RENOMMAGE SUIVAIT LA SOURCE DEPLACEE PAR LE
                                                             --| SET_HANDLE_SIZE DE LA DESTINATION)
```

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, ligne 305 après le lot 6a. **Ancre :** `TMPO : COLLECTEURS.OBJET RENAMES TEMP.ALL.ALL;`

Bloc à remplacer :
```ada
    TMPO  : COLLECTEURS.OBJET RENAMES TEMP.ALL.ALL;
```
Bloc à insérer :
```ada
    TMPO  : COLLECTEURS.OBJET RENAMES TEMP.ALL.ALL;
    SA                          : RGNS.OBJET                  RENAMES LA_REGION.ALL.ALL;  --| LOT 6B : RENOMMEE A NOUVEAU, L'ALLOCATION A PU LA DEPLACER
```


**Le port.** `DRAW` renomme le port courant dans presque toutes ses routines (`PORT : GRAF_REC renames GET_PORT.all.all.O`, 37 fois), et en garde le renommage au travers d'allocations, par exemple `NEW_RGN` dans `STD_RECT`. Sur le Macintosh, un GrafPort est un **bloc fixe** : il ne bouge jamais. `INIT_PORT` **verrouille** donc le port qu'il alloue. Cela corrige d'un coup tous ces renommages, sans toucher aux 37 routines. `CLOSE_PORT` le libère comme avant : `DISPOS_HANDLE` accepte une poignée verrouillée.

`src/impl_sys/kalinda-draw-impl.adb`, ligne 441 après le lot 6a. **Ancre :** `PORT := GRAF_PORTS.NEW_HANDLE;`

Bloc à remplacer :
```ada
    PORT := GRAF_PORTS.NEW_HANDLE;                           --| EN ALLOUER UN
```
Bloc à insérer :
```ada
    PORT := GRAF_PORTS.NEW_HANDLE;                           --| EN ALLOUER UN
    MEMORY.HLOCK( GRAF_PORTS.TO_HDL( PORT ) );               --| LOT 6B : VERROUILLE, IL NE BOUGERA PAS (DRAW LE RENOMME)
```


Restent deux renommages du même genre, hors des régions, qui seront revus dans leur lot : `TRANSFERT_RGN_MASQUE_NON_PROTEGE` (6e) et la police (`FONT_REC renames …FNT_HDL.all.all`, 6f).

## 6b.7 La spécification de `DRAW_RGNS`

`NORMALISER` et `TRANSFEREREGION` passent dans la spécification du paquetage `DRAW_RGNS`, pour `INSET_RGN`.

`src/impl_sys/kalinda-draw-impl.adb`, ligne 375 après le lot 6a. **Ancre :** `procedure DEVELOPPE_EN_POINTS ( LA_REGION :RGN_HDL; C :out COLLECTEUR );`

Bloc à remplacer :
```ada
  procedure DEVELOPPE_EN_POINTS         ( LA_REGION :RGN_HDL; C :out COLLECTEUR );  --| OPERATION INVERSE UTILE AU RETRECISSEMENT DE REGION
```
Bloc à insérer :
```ada
    procedure DEVELOPPE_EN_POINTS ( LA_REGION :RGN_HDL; C :out COLLECTEUR );  --| OPERATION INVERSE UTILE AU RETRECISSEMENT DE REGION
    procedure NORMALISER        ( LA_REGION :in out RGN_HDL );  --| LOT 6B : RECTANGLE ET REGION VIDE SANS DONNEES, VIDE EN ((0,0),(0,0))
    procedure TRANSFEREREGION   ( S :SEGMENTS; IFIN :SHORT; R :in out RGN_HDL );  --| LOT 6B : COPIE S( 1 .. IFIN ) DANS R, CADRE ET FORME NORMALE
```


## 6b.8 Le banc `essai_regions`

`scripts/essai_regions.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]` construit `src/essais/essai_regions.adb` avec les sources de la cible X11, puis le joue sous Xvfb. Le banc est en Ada 83, comme le système. Il appelle `DRAW` par la table, comme une application. Par défaut, il joue 20 graines de 2000 opérations ; le code de sortie est 0 si aucune n'échoue.

**Le modèle.** Six régions, et pour chacune une grille de 128 × 128 pixels (de −32 à 95). Les opérations sont tirées au hasard (Park et Miller, graine fixe : une graine rejoue la même suite) :
- `RECT_RGN`, avec parfois un rectangle vide ou retourné ;
- `SET_EMPTY_RGN` ;
- `COPY_RGN`, parfois au travers d'une poignée nulle, que `COPY_RGN` alloue ;
- `SECT_RGN`, `UNION_RGN`, `DIFF_RGN`, `XOR_RGN`, dont la destination peut être l'une des sources, et les deux sources la même région ;
- `OFFSET_RGN` ;
- `INSET_RGN` de −3 à 3. Le modèle est une érosion (ou une dilatation) des lignes, puis des colonnes ;
- `OPEN_RGN`, un à quatre `FRAME_RECT`, `CLOSE_RGN`. Le modèle est le OU exclusif des rectangles ;
- `OPEN_RGN`, un chemin fermé en escalier de `LINE_TO` horizontaux et verticaux, `CLOSE_RGN`. Les sommets sont les points d'inversion ;
- un **damier** : des bandes verticales réunies par `UNION_RGN`, en OU exclusif avec des bandes horizontales ;
- des questions : `EMPTY_RGN`, `EQUAL_RGN`, `PT_IN_RGN` (40 points, la moitié au bord du cadre), `RECT_IN_RGN`, `PT_IN_RECT`, `SECT_RECT`, `UNION_RECT`, `PT_2_RECT` et `EMPTY_RECT`.

**Le contrôle.** Après chaque opération, chaque région est décodée par le banc lui-même, sans `DRAW` : lecture des lignes, cumul en OU exclusif. Elle est ensuite comparée à son modèle pixel par pixel. Le décodage vérifie la forme normale (6b.1) : `V` croissants, `H` croissants et en nombre pair, marques de fin, aucune ligne vide, région refermée, longueur exacte, cadre au plus juste, rectangle et vide sans données. En fin de graine, les régions sont détruites : la place libre (`FREE_MEM`) doit être revenue à sa valeur. Le banc alloue d'abord 200 poignées et les rend, pour que les pointeurs maîtres soient déjà là.

**Deux contraintes de l'environnement.** Le banc lit ses paramètres dans le fichier `ESSAI_REGIONS.PARAM`, et non sur l'entrée standard : celle-ci appartient à la tâche du lecteur de disquettes, qui l'interroge en permanence (« DISK (I(nsert) nom > »). De plus, la tâche `X11_INPUT.LISTEN` ne s'arrête qu'après une première entrée de la souris ou du clavier (`STARTED`). Le programme ne se termine donc pas seul : le script l'arrête quand il a écrit son bilan.

**Les résultats.**

| | Lot 6a | Lot 6b |
|---|---|---|
| Graines | 30 jouées, toutes en échec (la 30e boucle sans fin) | 200 sur 200 |
| Premier échec | entre la 1re et la 6e opération | — |
| Opérations | — | 600 000 |
| Plus grande région | — | 8 695 valeurs |

Sur le lot 6a, les premiers échecs se répartissent ainsi :
- 11 `CONSTRAINT_ERROR`, tous dans `CLOSE_RGN` (cadres et chemins) ;
- 6 damiers faux (`UNION_RGN` puis `XOR_RGN` : lignes à nombre impair de `H`, longueurs, pixels) ;
- 5 régions vides déplacées par `OFFSET_RGN` ;
- 5 `PT_2_RECT` ;
- 2 `INSET_RGN`.

La couverture (gcov, 30 graines de 2000 opérations) : 99,8 % des lignes de `draw_rgns`. La seule ligne jamais exécutée est un `RETURN` de `COEUR_XOR` qui ne peut pas l'être : dans la branche des lignes de même `V`, `LBV` ne vaut jamais 32767 quand la région A finit. Dans `kalinda-draw-impl.adb`, toutes les lignes des routines de régions et de rectangles sont exécutées, sauf `PT_TO_ANGLE` (encore vide, lot 6d), la sortie de `CLOSE_RGN` quand aucune région n'est ouverte, et `EMPTY_RGN` d'une poignée nulle.

## 6b.9 Régression

`tout.sh` sur le système du lot 6b :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`). Les clics des scénarios sur les cases de fermeture, les barres de défilement, les listes de Standard File et les icônes ne sont pas gênés par le nouveau `PT_IN_RECT`. Les scénarios qui ouvrent, déplacent et recouvrent beaucoup de fenêtres (`ouverts`, `fichiers`, `multiprogramme`, `retaille`) se tracent normalement sur les captures.

## Restes, pour les lots suivants

- **6c** : `FRAME_RGN` et `STD_RGN` pendant `OPEN_RGN` n'ajoutent pas le contour de la région. Les lignes obliques dans une région (`SAVE_IN_RGN`) ne sont pas encore au banc : il faudra un modèle de la marche de Bresenham.
- `EQUAL_RECT` (`EqualRect`) manque dans l'interface. L'ajouter changerait la table de `DRAW`, et obligerait à reconstruire les applications.
- `UNION_RECT` garde la conduite du Macintosh : un rectangle vide n'est pas ignoré.
- La tâche `X11_INPUT.LISTEN` ne s'arrête pas si le système s'arrête avant toute entrée : sans conséquence pour le bureau, gênant pour un banc.
