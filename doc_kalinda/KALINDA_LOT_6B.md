# KALINDA — Lot 6b : revue de `DRAW` (1) — les régions

Base : lot 6a. Patch : `KALINDA_LOT_6B.patch` (`git diff -M lot6a lot6b`), 6 fichiers (+921 / −215 lignes), dont deux fichiers nouveaux : le banc `scripts/essai_regions.sh` et son source `src/essais/essai_regions.adb`.

Les numéros de ligne se rapportent à l'état après le lot 6a. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. `FABRIQUER` (avec la nouvelle `NORMALISER`), `INSET_RGN`, `PT_IN_RGN` et `RECT_IN_RGN` sont données en entier, parce qu'elles sont réécrites. Sont seulement dans le patch : `.gitignore` (l'exécutable du banc), le script et le source du banc (décrits en 6b.8).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6B.patch`. Les trois sources de `DRAW` sont en CRLF ; les fichiers nouveaux sont en LF.

**Les applications n'ont pas à être reconstruites** : ni la spécification `kalinda.ads` ni la table de `DRAW` ne changent. Les corrections sont toutes dans l'implémentation, appelée par la table.

## Le plan de la revue de `DRAW`

`DRAW` compte 116 routines, réparties en trois corps séparés : `kalinda-draw-impl.adb` (2191 lignes), `draw_rgns` (le calcul des régions, 709 lignes) et `std_procs` (les procédures de tracé standard, 1073 lignes). L'inventaire de départ a trouvé :

- **des défauts** dans le calcul des régions. Ce sont eux que ce lot traite, parce que le gestionnaire de fenêtres s'appuie dessus : `SECT_RGN` y est appelé 46 fois, `RECT_RGN` 41 fois, `DIFF_RGN` 17 fois ;
- **des routines vides ou réduites à un squelette**, à compléter dans les lots suivants :
  - `STD_OVAL`, `STD_RRECT`, `STD_ARC` et `STD_POLY` ;
  - `FRAME_ROUND_RECT` et ses sœurs, qui ignorent la taille des coins, et `FRAME_ARC` et ses sœurs, qui ignorent les angles ;
  - `OPEN_POLY`, `CLOSE_POLY`, `KILL_POLY` et `OFFSET_POLY` ;
  - `MAP_PT`, `MAP_RECT`, `MAP_RGN`, `MAP_POLY` et `SCALE_PT` ;
  - `PT_TO_ANGLE` (0), `RANDOM` (0), `GET_PIXEL` (FALSE) et `STUFF_HEX` ;
  - dans `COPY_BITS`, la mise à l'échelle, le masque complexe et la copie de mémoire à mémoire ;
  - les images (`STD_GET_PIC`, `STD_PUT_PIC`, `STD_COMMENT`).

Le découpage proposé :

| Lot | Objet |
|---|---|
| **6b** (ce lot) | Les régions et les rectangles : un banc, et les corrections qu'il a dictées |
| 6c | Le tracé : `GET_PIXEL` (lire l'écran, pour pouvoir tester), cadres, lignes, plume et modes ; ovales, rectangles arrondis et arcs, construits comme des régions (comme sur le Macintosh) |
| 6d | Polygones ; `MAP_*`, `SCALE_PT` ; `PT_TO_ANGLE`, `RANDOM`, `STUFF_HEX` |
| 6e | Transferts de bits : `COPY_BITS` de mémoire à mémoire, mise à l'échelle, masque complexe, `COPY_MASK`, `SCROLL_RECT` |
| 6f | Texte, curseur, ports |

## Objet

Comme pour `MEMORY`, la revue commence par un **banc** (6b.8) : six régions et leur modèle, une grille de pixels. Des opérations sont tirées au hasard, et après chacune, chaque région est **décodée par le banc lui-même** et comparée à son modèle pixel par pixel ; sa forme est contrôlée. Avec le `DRAW` du lot 6a, les 30 graines jouées échouent toutes dès leurs premières opérations, et la 30e boucle sans fin. Avec ce lot, **200 graines et 600 000 opérations** passent, sur des régions qui vont jusqu'à 8 695 valeurs. Le banc exécute 99,8 % des lignes du calcul des régions (`draw_rgns`), reprise sur débordement comprise.

| | Lot 6a | Lot 6b |
|---|---|---|
| `CLOSE_RGN` dès qu'une coordonnée est négative | `CONSTRAINT_ERROR` (`DECOMPOSE`), ou lignes mélangées par le tri | correct : `POINT_2D` = V × 65536 + H, H signé |
| `CLOSE_RGN` : les points | lus jusqu'au bout de la table, au-delà du dernier collecté ; deux premiers points égaux : indice 0 | lus jusqu'au dernier ; doublons retirés par une pile |
| `CLOSE_RGN` sans point (cadre vide) | région vide, mais le collecteur restait alloué (**fuite**) et `RGN_SAVE` restait | collecteur libéré, `RGN_SAVE` remis à nul |
| La forme normale (rectangle sans données, vide en `((0,0),(0,0))`) | pas assurée par `CLOSE_RGN`, `INSET_RGN`, `OFFSET_RGN`, ni pour le vide | assurée partout (`NORMALISER`) |
| `XOR_RGN` | le résultat et le temporaire étaient intervertis ; deux lignes qui s'annulent laissaient une ligne vide | correct |
| Les tables de travail des opérations | 1024 valeurs, **débordement** au-delà | à la mesure des sources ; un débordement est repris avec la plus grande table, puis `STORAGE_ERROR` |
| `INSET_RGN` | écrivait dans la région qu'il lisait ; tables de 1024 ; échouait si une étape rendait la région vide ou rectangulaire | réécrit |
| `OFFSET_RGN` d'une région vide | déplaçait son cadre : `EQUAL_RGN` de deux vides devenait faux | sans effet |
| `PT_IN_RECT` | bord bas et bord droit dedans | dehors (Inside Macintosh) |
| `PT_IN_RGN` | lisait les segments dans la région au lieu du cumul : réponse fausse | parité des points d'inversion, sans table de travail |
| `RECT_IN_RGN` | les deux coins de la diagonale dans la région | vrai si un pixel du rectangle est dans la région (Inside Macintosh) |
| `PT_2_RECT` | `( PT1, PT2 )`, même retourné | le plus petit rectangle qui contient les deux points |
| `COPY_RGN`, `FABRIQUER`, `DEVELOPPE_EN_POINTS`, `AJOUTE_SEGMENT` | renommaient un bloc au travers d'une allocation qui pouvait le déplacer | renomment après l'allocation, ou copient |
| Le port graphique | relogeable, alors que `DRAW` le renomme partout | **verrouillé** à sa création, comme un GrafPort du Macintosh, qui ne bouge pas |
| `PAINT_RECT` et les autres verbes pendant `OPEN_RGN` | ajoutaient le contour à la région | seul `FRAME_RECT` l'ajoute (QuickDraw) |

![Le banc sur le lot 6a et sur le lot 6b ; des fenêtres qui se recouvrent pendant la régression](KALINDA_LOT_6B.png)

## 6b.1 Le format des régions, et la forme normale

Une région est faite d'un cadre `E` (le rectangle englobant) et d'une table `T` de valeurs `SHORT`. La table est une suite de lignes `V H1 H2 … M`, terminée par une marque finale `M` (`END_MARK` = −32768). Chaque ligne donne, à l'ordonnée `V`, les abscisses où le contenu **change** par rapport à la ligne précédente. Le contenu d'une ligne est le cumul de ces changements en OU exclusif : `[H1, H2[ ∪ [H3, H4[ …` inverse les pixels de la ligne courante. Autrement dit, les couples `(V, H)` sont des **points d'inversion** : le pixel `(h, v)` est dans la région si le nombre de points `(Vi, Hi)` tels que `Vi <= v` et `Hi <= h` est impair. C'est ce que `PT_IN_RGN` utilise maintenant (6b.5), et c'est l'astuce qu'emploie `INSET_RGN` pour transposer une région : on échange `H` et `V` dans chaque point.

**La forme normale**, que le banc exige après chaque opération :
- une région **vide** a le cadre `((0,0),(0,0))` et pas de données ;
- une région **rectangulaire** n'a pas de données (`T'LENGTH = 0`) : le cadre suffit. Ses données seraient les neuf valeurs `V1 G D M V2 G D M M` ;
- sinon, le cadre est **au plus juste**, les `V` croissent strictement, les `H` d'une ligne aussi et sont en nombre pair, et aucune ligne n'est vide.

`EQUAL_RGN` compare les cadres et les tables valeur par valeur : il n'est juste que sur des régions en forme normale. `NORMALISER`, nouvelle, ramène à la forme normale une région dont la table a une seule valeur (la marque finale : vide) ou neuf (un rectangle). `FABRIQUER` et `TRANSFEREREGION` l'appellent à la fin. Toutes les opérations passent par l'une ou l'autre, ou par `RECT_RGN`.

## 6b.2 Les points, et `CLOSE_RGN`

Entre `OPEN_RGN` et `CLOSE_RGN`, les tracés ajoutent des points d'inversion à un **collecteur** (`AJOUTE_SEGMENT`). Un point est rangé dans un `POINT_2D` (entier de 32 bits) pour pouvoir trier les points par `V`, puis par `H`.

**Le défaut.** `COMPOSE` rangeait `V × 65536 + H` avec un `H` signé, mais `DECOMPOSE` lisait `H` comme `P mod 65536`, ce qui donne 65535 pour `H = −1` et **déborde** du type `SHORT`. `TRIER` inversait le bit 15 avant de trier, ce qui aurait convenu à un `H` rangé sans signe, mais qui, avec un `H` signé, mélangeait les lignes voisines. Une région dont une coordonnée était négative était donc fausse, ou levait `CONSTRAINT_ERROR`. Or le Window Manager travaille en coordonnées locales, souvent négatives.

**La correction.** `V × 65536 + H`, avec `H` signé, est déjà dans l'ordre `(V, H)` des entiers (les plages de deux `V` voisins ne se recouvrent pas). `TRIER` trie directement. `H_PT` et `DECOMPOSE` rendent le `H` signé.

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 13–21 après le lot 6a. **Ancre :** `FUNCTION H_PT ( P :POINT_2D ) RETURN SHORT IS`

Bloc à remplacer :
```ada
FUNCTION H_PT ( P :POINT_2D ) RETURN SHORT IS
BEGIN
  RETURN SHORT( P MOD 65_536 );
END;
--|-------------------------------------------------------------------------------------------------------------------------------------------------------------
--|                 FUNCTION DECOMPOSE
FUNCTION DECOMPOSE ( P :POINT_2D ) RETURN POINT IS
BEGIN
  RETURN  ( V=>SHORT(P / 65_536), H=>SHORT(P MOD 65_536) );  --| RENDRE V OBTENU PAR DIVISION(DECALAGE ARITHMETIQUE), ET H PAR H_PT
```
Bloc à insérer :
```ada
FUNCTION H_PT ( P :POINT_2D ) RETURN SHORT IS                --| LOT 6B : LE H EST SIGNE (POINT_2D = V * 65536 + H)
BEGIN
  RETURN SHORT( ( P + 32_768 ) MOD 65_536 - 32_768 );
END;
--|-------------------------------------------------------------------------------------------------------------------------------------------------------------
--|                 FUNCTION DECOMPOSE
FUNCTION DECOMPOSE ( P :POINT_2D ) RETURN POINT IS
  H                             : CONSTANT SHORT              := H_PT( P );
BEGIN
  RETURN ( V => SHORT( ( P - POINT_2D( H ) ) / 65_536 ), H => H );  --| LOT 6B : LA DIVISION EST EXACTE, LE H SIGNE EST OTE AVANT
```

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 26–27 après le lot 6a. **Ancre :** `HAUT : POINT_2D := POINT_2D( C.V ) * 65_536;`

Bloc à remplacer :
```ada
  HAUT    : POINT_2D          := POINT_2D( C.V ) * 65_536;   --| NON SIGNE, POIDS FORTS
  BAS     : POINT_2D          := POINT_2D( C.H );            --| NON SIGNE POIDS FAIBLES
```
Bloc à insérer :
```ada
  HAUT                          : POINT_2D                    := POINT_2D( C.V ) * 65_536;  --| POIDS FORTS
  BAS                           : POINT_2D                    := POINT_2D( C.H );  --| LOT 6B : H SIGNE, AJOUTE ; L'ORDRE DES POINT_2D EST L'ORDRE (V, H)
```

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 37–39 après le lot 6a. **Ancre :** `TYPE BITS32 IS ARRAY (0..31) OF BOOLEAN; PRAGMA PACK ( BITS32 );`

Bloc à supprimer :
```ada
  TYPE BITS32       IS ARRAY (0..31) OF BOOLEAN; PRAGMA PACK ( BITS32 );
  FUNCTION TO_BITS32          IS NEW UNCHECKED_CONVERSION ( LONG, BITS32 );
  FUNCTION TO_POINT_2D        IS NEW UNCHECKED_CONVERSION ( BITS32, POINT_2D );
```


**`FABRIQUER`** construit la région à partir des points triés. Elle lisait les points jusqu'au **bout de la table** du collecteur, et non jusqu'au dernier point collecté (`E`) : le collecteur part de 32 places, et un cadre en remplit 4. Elle prenait les `H` deux par deux, et ne savait pas faire une région vide. Elle est réécrite : chaque ligne prend tous les `H` de son `V`, et zéro point donne la région vide. `NORMALISER` la précède dans le fichier. Le bloc, qui commence au tri, est donné entier :

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 68–122 après le lot 6a (55 lignes, voir le patch). **Ancre :** `dans TRIER, la première boucle FOR NP IN O.T'FIRST..O.E LOOP (celle qui suit le BEGIN de TRIER), jusqu'au END; de FABRIQUER`

Bloc à insérer à la place :
```ada
  IF O.E > O.T'FIRST THEN                                    --| LOT 6B : LE TRI DIRECT (V * 65536 + H, H SIGNE, EST DANS L'ORDRE (V, H)) ;
    TRI_TRANCHE( O.T'FIRST, O.E );                           --| ZERO OU UN POINT : RIEN A TRIER (ON SORTAIT DE LA TABLE)
  END IF;
END;
--|#############################################################################################################################################################
--|  PROCEDURE NORMALISER
PROCEDURE NORMALISER ( LA_REGION :IN OUT RGN_HDL ) IS        --| LOT 6B : LA FORME NORMALE. VIDE : CADRE ((0,0),(0,0)) ET
  VIDE, RECTANGLE               : BOOLEAN;                   --| PAS DE DONNEES ; RECTANGLE : PAS DE DONNEES. UNE REGION
BEGIN                                                        --| RECTANGULAIRE A DONNEES EN A NEUF : V1 G D M V2 G D M M
  IF RGNS."="( LA_REGION, NULL ) THEN RETURN; END IF;
  DECLARE
    O                           : RGNS.OBJET                  RENAMES LA_REGION.ALL.ALL;
  BEGIN
    VIDE := EMPTY_RECT( O.E ) OR ELSE O.T'LENGTH = 1;
    RECTANGLE := O.T'LENGTH = 9;
  END;
  IF VIDE OR RECTANGLE THEN
    RGNS.SET_HANDLE_SIZE( LA_REGION, 0 );
    IF VIDE THEN LA_REGION.ALL.ALL.E := ( ( 0, 0 ), ( 0, 0 ) ); END IF;
  END IF;
END NORMALISER;
--|#############################################################################################################################################################
--|       PROCEDURE FABRIQUER
PROCEDURE FABRIQUER ( LA_REGION :IN OUT RGN_HDL; C :COLLECTEUR ) IS  --| FABRIQUE LA REGION DEFINITIVE AU FORMAT V1 H1 H1' H2 H2' ... M V2 HH ... M M
  USE COLLECTEURS;                                           --| LOT 6B : LES POINTS SONT TRIES ET SANS DOUBLON ; ON LES LIT
  NQ                            : CONSTANT SHORT              := C.ALL.ALL.E - POSITIVE_SHORT'FIRST + 1;  --| JUSQU'AU DERNIER OCCUPE (E), CHAQUE LIGNE PRENANT TOUS LES H
  IQ                            : SHORT                       := POSITIVE_SHORT'FIRST;  --| DE SON V (UN NOMBRE PAIR). INDICE DANS LA REGION
  IP                            : SHORT                       := POSITIVE_SHORT'FIRST;  --| INDICE DANS LA TABLE T DES POINTS COLLECTES
  P                             : POINT;
  HAUT, BAS, CURV               : SHORT;
  G                             : SHORT                       := SHORT'LAST;
  D                             : SHORT                       := SHORT'FIRST;
BEGIN
  IF RGNS."="( LA_REGION, NULL ) THEN LA_REGION := NEW_RGN; END IF;
  IF NQ <= 0 THEN                                            --| AUCUN POINT : REGION VIDE
    RECT_RGN( LA_REGION, ( ( 0, 0 ), ( 0, 0 ) ) );
    RETURN;
  END IF;
  RGNS.SET_HANDLE_SIZE( LA_REGION, NATURAL( 2 * NQ + 1 ) );  --| AU PLUS : UN V ET UNE MARQUE PAR PAIRE DE POINTS, ET LA MARQUE FINALE
  DECLARE
    OS                          : RGNS.OBJET                  RENAMES LA_REGION.ALL.ALL;  --| RENOMMES APRES L'ALLOCATION (LE COLLECTEUR A PU BOUGER)
    OC                          : COLLECTEURS.OBJET           RENAMES C.ALL.ALL;
  BEGIN
    CURV := DECOMPOSE( OC.T( IP ) ).V; HAUT := CURV;
    LOOP
      OS.T( IQ ) := CURV; IQ := IQ + 1;                      --| LE V DE LA LIGNE
      LOOP
        P := DECOMPOSE( OC.T( IP ) );
        EXIT WHEN P.V /= CURV;
        OS.T( IQ ) := P.H; IQ := IQ + 1; IP := IP + 1;       --| SES H
        IF P.H < G THEN G := P.H; END IF;
        IF P.H > D THEN D := P.H; END IF;
        EXIT WHEN IP > OC.E;
      END LOOP;
      OS.T( IQ ) := END_MARK; IQ := IQ + 1;                  --| LA MARQUE DE FIN DE LIGNE
      BAS := CURV;
      EXIT WHEN IP > OC.E;
      CURV := P.V;
    END LOOP;
    OS.T( IQ ) := END_MARK;                                  --| LA MARQUE DE FIN DE REGION
    OS.E := ( ( V => HAUT, H => G ), ( V => BAS, H => D ) );  --| LE CADRE
  END;
  RGNS.SET_HANDLE_SIZE( LA_REGION, NATURAL( IQ ) );          --| REDUIRE LA POIGNEE AU NECESSAIRE
  NORMALISER( LA_REGION );
END FABRIQUER;
```


**`ELIMINER_LES_REDONDANTS`**, dans `CLOSE_RGN`, retire les points en double : deux segments bout à bout, ou deux cadres qui partagent un coin, s'annulent en OU exclusif. L'ancienne version reculait sur l'indice 0 quand les deux premiers points étaient égaux, et ne mettait pas à jour le nombre de points du collecteur. Les points triés passent maintenant dans une pile : un point égal au sommet l'efface.

**`CLOSE_RGN`** sans point (aucun cadre, ou seulement des cadres vides) rendait la région vide, mais sortait sans libérer le collecteur, et laissait `RGN_SAVE` : le port croyait encore une région ouverte. Le collecteur est maintenant pris au port, et `RGN_SAVE` est remis à nul avant tout le reste.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1279–1297 après le lot 6a. **Ancre :** `dans CLOSE_RGN : NB_POINTS : SHORT;`

Bloc à remplacer :
```ada
  NB_POINTS                   : SHORT;
  PORT              : GRAF_REC          renames GET_PORT.all.all.O;

  procedure ELIMINER_LES_REDONDANTS ( C :in out COLLECTEUR ) is  --| ELIMINATION DE POINTS IDENTIQUES (SEGMENTS BOUT A BOUT)
    NP1             : SHORT   := POSITIVE_SHORT'FIRST;
    NP2, NRECOPIE             : SHORT   := NP1+1;
    PT              : POINT_2D;                              --| TEMPORAIRE POUR EVITER UNE RELECTURE
  begin
    while NP2 <= C.all.all.E loop
      PT := C.all.all.T(NP2);                                --| LIRE LE POINT SUR L'INDICE DE PARCOURS
      if C.all.all.T(NP1) = PT then                          --| LE POINT SUIVANT EST IDENTIQUE AU PRECEDENT
        NRECOPIE := NP1; NP1 := NP1 - 1;                     --| LA RECOPIE SE FERA EN ECRASANT LE PREMIER DES DEUX IDENTIQUES (ELIMINE DEUX POINTS PAR PAIRE)
        NP2 := NP2 + 1;                                      --| GLISSER LE POINTEUR D'EXPLORATION AU SEGMENT SUIVANT
        NB_POINTS := NB_POINTS - 2;                          --| DEUX POINTS ONT DISPARU PAR REDUCTION
      else                                                   --| LES DEUX POINTS DIFFERENT
        if NRECOPIE /= NP2 then C.all.all.T(NRECOPIE) := PT; end if;  --| S'IL Y A UN TROU, LE COMBLER EN RAPPROCHANT LE SEG2
        NP1 := NP1 + 1; NRECOPIE := NP1 + 1; NP2 := NP2 + 1;  --| LES INDICES DE REECRITURE, DE RECOPIE ET D'EXPLORATION AVANCENT
      end if;
    end loop;
```
Bloc à insérer :
```ada
  NB_POINTS                   : SHORT;
  COLL                          : COLLECTEUR;                --| LOT 6B : LE COLLECTEUR, PRIS AU PORT
  PORT              : GRAF_REC          renames GET_PORT.all.all.O;

  procedure ELIMINER_LES_REDONDANTS ( C :in out COLLECTEUR ) is  --| ELIMINATION DE POINTS IDENTIQUES (SEGMENTS BOUT A BOUT)
    O                           : COLLECTEURS.OBJET           renames C.all.all;  --| LOT 6B : LES POINTS TRIES PASSENT DANS UNE PILE (LE DEBUT DE
    SOMMET                      : SHORT                       := O.T'FIRST - 1;  --| LA TABLE) ; UN POINT EGAL AU SOMMET L'EFFACE : UNE PAIRE DE
  begin                                                      --| POINTS EGAUX S'ANNULE (OU EXCLUSIF)
    for NP in O.T'FIRST .. O.E loop
      if SOMMET >= O.T'FIRST and then O.T( SOMMET ) = O.T( NP ) then
        SOMMET := SOMMET - 1;
      else
        SOMMET := SOMMET + 1; O.T( SOMMET ) := O.T( NP );
      end if;
    end loop;
    O.E := SOMMET;                                           --| LE DERNIER POINT OCCUPE
```

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1303–1312 après le lot 6a. **Ancre :** `dans CLOSE_RGN, le end if; qui suit if PORT.RGN_SAVE = null then … return;`

Bloc à remplacer :
```ada
  end if;
  SHOW_PEN;                                                  --| REMETTRE LA PLUME CACHEE AU COMMENCEMENT DE REGION
  NB_POINTS := PORT.RGN_SAVE.all.all.E;                      --| NOMBRE DE POINTS COLLECTES
  if NB_POINTS = 0 then RECT_RGN ( DST_RGN, ( (0,0),(0,0) )  );  --| PAS DE SEGMENT DANS LA COLLECTE, REGION VIDE, TERMINER
    return;
  end if;
  TRIER                     ( PORT.RGN_SAVE );
  ELIMINER_LES_REDONDANTS   ( PORT.RGN_SAVE );
  FABRIQUER                 ( DST_RGN, PORT.RGN_SAVE );
  COLLECTEURS.DISPOS_HANDLE ( PORT.RGN_SAVE );
```
Bloc à insérer :
```ada
  end if;
  COLL := PORT.RGN_SAVE; PORT.RGN_SAVE := null;              --| LOT 6B : LA REGION EST FERMEE (MEME SANS POINT)
  SHOW_PEN;                                                  --| REMETTRE LA PLUME CACHEE AU COMMENCEMENT DE REGION
  NB_POINTS := COLL.all.all.E;                               --| NOMBRE DE POINTS COLLECTES
  if NB_POINTS = 0 then RECT_RGN ( DST_RGN, ( (0,0),(0,0) )  );  --| PAS DE SEGMENT DANS LA COLLECTE, REGION VIDE
  else
    TRIER ( COLL );
    ELIMINER_LES_REDONDANTS ( COLL );
    FABRIQUER ( DST_RGN, COLL );
  end if;
  COLLECTEURS.DISPOS_HANDLE ( COLL );                        --| LOT 6B : LIBERE AUSSI SANS POINT (C'ETAIT UNE FUITE)
```


**`AJOUTE_SEGMENT`** renommait la table du collecteur, puis l'agrandissait si besoin, et écrivait dans l'ancienne place (voir 6b.6). Il n'y avait pas de conséquence tant qu'un collecteur ne dépassait pas 16 segments. C'est pourtant le cas d'une ligne oblique dans une région (une marche par ligne).

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 332–338 après le lot 6a. **Ancre :** `C : COLLECTEURS.OBJET RENAMES COLL.ALL.ALL;`

Bloc à remplacer :
```ada
  C       : COLLECTEURS.OBJET RENAMES COLL.ALL.ALL;          --| RACCOURCI A LA TABLE
  IL      : SHORT   := C.T'LAST;                             --| INDICE DE LA DERNIERE PLACE DISPONIBLE EN FIN DE TABLE
  ID      : SHORT   := C.E;                                  --| INDICE DU DERNIER POINT STOCKE
BEGIN
  IF ID >= IL THEN COLLECTEURS.SET_HANDLE_SIZE ( COLL, C.T'LENGTH + 64 ); END IF;  --| IL NE RESTE PLUS DE PLACE POUR AJOUTER DES POINTS, AJOUTER DE LA PLACE POUR 64 POINTS
  C.T(ID+1) := COMPOSE ( D ); C.T(ID+2):= COMPOSE( F );      --| MEMORISER LES POINTS DE DEBUT ET DE FIN DU SEGMENT
  C.E := ID+2;                                               --| METTRE A JOUR LE DERNIER INDICE OCCUPE
```
Bloc à insérer :
```ada
  IL                            : SHORT                       := COLL.ALL.ALL.T'LAST;  --| INDICE DE LA DERNIERE PLACE DISPONIBLE EN FIN DE TABLE
  ID                            : SHORT                       := COLL.ALL.ALL.E;  --| INDICE DU DERNIER POINT STOCKE
BEGIN
  IF ID + 2 > IL THEN COLLECTEURS.SET_HANDLE_SIZE ( COLL, COLL.ALL.ALL.T'LENGTH + 64 ); END IF;  --| LOT 6B : IL FAUT DEUX PLACES (C'ETAIT ID >= IL) ; 64 POINTS DE PLUS
  DECLARE
    C                           : COLLECTEURS.OBJET           RENAMES COLL.ALL.ALL;  --| LOT 6B : RENOMME APRES L'AGRANDISSEMENT, QUI A PU LE DEPLACER
  BEGIN
    C.T(ID+1) := COMPOSE ( D ); C.T(ID+2):= COMPOSE( F );    --| MEMORISER LES POINTS DE DEBUT ET DE FIN DU SEGMENT
    C.E := ID+2;                                             --| METTRE A JOUR LE DERNIER INDICE OCCUPE
  END;
```


**`STD_RECT`** ajoutait le contour du rectangle à la région en construction **pour tous les verbes**. Dans QuickDraw, seul le cadre (`FRAME_RECT`) y contribue ; `PAINT_RECT` dans une région ouverte ne change pas la région.

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 684 après le lot 6a. **Ancre :** `dans STD_RECT (après declare use COLLECTEURS;) : if PORT.RGN_SAVE /= null then`

Bloc à remplacer :
```ada
    if PORT.RGN_SAVE /= null then                            --| IL Y A UNE SAUVEGARDE DE REGION
```
Bloc à insérer :
```ada
    if PORT.RGN_SAVE /= null and VERB = VFRAME then          --| LOT 6B : IL Y A UNE SAUVEGARDE DE REGION, ET C'EST UN CADRE
```


## 6b.3 Les opérations ensemblistes

`SECT_RGN`, `UNION_RGN`, `DIFF_RGN` et `XOR_RGN` passent par `OPERATION_RGN`. Celle-ci traite d'abord les cas simples (régions identiques ou vides, cadres disjoints, deux rectangles), puis balaie les deux régions ligne par ligne avec des tables de travail.

**`XOR_RGN`.** `COEUR_XOR` recevait le résultat et le temporaire **intervertis** : le résultat était écrit dans le temporaire, et c'est l'autre table qui était recopiée dans la destination. De plus, deux lignes de même `V` qui s'annulent laissaient une ligne vide.

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 574–582 après le lot 6a. **Ancre :** `dans COEUR_XOR, la ligne SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1; qui suit IF (LAV = LBV) THEN`

Bloc à remplacer :
```ada
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
        XOR_SEGMENTS_LIGNE( SA, SB, STMP_1, LA, LB, POSITIVE_SHORT'FIRST );  --| METTRE A JOUR LE CUMUL SUR RGNB
        DECLARE SRC: SHORT:= POSITIVE_SHORT'FIRST;
        BEGIN                                                --| RECOPIER LA COMBINAISON LQTMP SUR LE RESULTAT LQB
          LOOP M := STMP_1.ALL.ALL.T(SRC); SC.ALL.ALL.T(IC):= M;
            SRC:= SRC + 1; IC:= IC + 1;
            EXIT WHEN (M = END_MARK);
          END LOOP;
        END;
```
Bloc à insérer :
```ada
        XOR_SEGMENTS_LIGNE( SA, SB, STMP_1, LA, LB, POSITIVE_SHORT'FIRST );  --| LE CHANGEMENT COMBINE DES DEUX LIGNES
        IF STMP_1.ALL.ALL.T( POSITIVE_SHORT'FIRST ) /= END_MARK THEN  --| LOT 6B : S'IL EST VIDE, PAS DE LIGNE
          SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
          DECLARE SRC: SHORT:= POSITIVE_SHORT'FIRST;
          BEGIN                                              --| RECOPIER LA COMBINAISON LQTMP SUR LE RESULTAT LQB
            LOOP M := STMP_1.ALL.ALL.T(SRC); SC.ALL.ALL.T(IC):= M;
              SRC:= SRC + 1; IC:= IC + 1;
              EXIT WHEN (M = END_MARK);
            END LOOP;
          END;
        END IF;
```

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, ligne 695 après le lot 6a. **Ancre :** `COEUR_XOR( RA, RB, SC, STMP_1, IC );`

Bloc à remplacer :
```ada
      COEUR_XOR( RA, RB, SC, STMP_1, IC );
```
Bloc à insérer :
```ada
      COEUR_XOR( RA, RB, STMP_1, SC, IC );                   --| LOT 6B : DANS L'ORDRE DES PARAMETRES (RESULTAT DANS SC)
```


**Les tables de travail** avaient 1024 valeurs, quelles que soient les régions : au-delà, `CONSTRAINT_ERROR`. Elles sont maintenant dimensionnées d'après les sources : 1024 + 4 × (taille de A + taille de B), dans la limite des indices sur 16 bits. Un cumul de ligne a au plus autant de valeurs que sa région. Le résultat, lui, n'a pas de borne simple : deux peignes croisés donnent un damier, dont la taille est le produit des leurs. Un débordement est donc rattrapé : les tables sont libérées, et l'opération est reprise une fois avec la plus grande table. Si elle déborde encore, la région serait trop grande (`rgnTooBigErr` sur le Macintosh) : `STORAGE_ERROR`, et la destination n'a pas changé. Le banc passe par cette reprise : un damier tiré au hasard a plusieurs milliers de valeurs.

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 676–682 après le lot 6a. **Ancre :** `TSOUSBLOCTRAVAIL : CONSTANT NATURAL:= 1024;`

Bloc à remplacer :
```ada
    TSOUSBLOCTRAVAIL          : CONSTANT NATURAL:= 1024;     --| TAILLE DE CHACUNE DES 5 TABLES DE TRAVAIL LIMITEE A 64KO
    SQA, SQB, STMP_1, STMP_2, SC: SEGMENTS        := RGNS.NEW_HANDLE( TSOUSBLOCTRAVAIL );  --| ALLOCATION DES TABLES DE TRAVAIL
    IC    : SHORT   := POSITIVE_SHORT'FIRST;                 --| INDICE SUR LE BLOC DE TRAVAIL RESULTAT, MIS AU DEBUT
    RA    : RGN_HDL := SRCRGNA;                              --| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    RB    : RGN_HDL := SRCRGNB;                              --| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    TAORIG          : LONG    := SRCRGNA.ALL.ALL.T'LENGTH;   --| TAILLE ORIGINALE DE SRCRGNA ( SI RECTANGULAIRE, IL Y AURA CREATION DE RA REGION TEMPORAIRE RECTANGULAIRE)
    TBORIG          : LONG    := SRCRGNB.ALL.ALL.T'LENGTH;   --| TAILLE ORIGINALE DE SRCRGNB ( SI RECTANGULAIRE, IL Y AURA CREATION DE RB REGION TEMPORAIRE RECTANGULAIRE)
```
Bloc à insérer :
```ada
    TAORIG                      : CONSTANT LONG               := SRCRGNA.ALL.ALL.T'LENGTH;  --| TAILLE ORIGINALE DE SRCRGNA ( SI RECTANGULAIRE, IL Y AURA CREATION DE RA REGION TEMPORAIRE RECTANGULAIRE)
    TBORIG                      : CONSTANT LONG               := SRCRGNB.ALL.ALL.T'LENGTH;  --| TAILLE ORIGINALE DE SRCRGNB ( SI RECTANGULAIRE, IL Y AURA CREATION DE RB REGION TEMPORAIRE RECTANGULAIRE)
    TMAX                        : CONSTANT LONG               := LONG( POSITIVE_SHORT'LAST ) - 1;  --| LOT 6B : LA PLUS GRANDE TABLE (INDICES SUR 16 BITS)
    TSOUSBLOCTRAVAIL            : LONG                        := 1024 + 4 * ( TAORIG + TBORIG );  --| LOT 6B : LES CUMULS ONT AU PLUS TAORIG + TBORIG VALEURS ;
  BEGIN                                                      --| LE RESULTAT EST PLUS PETIT EN PRATIQUE
    IF TSOUSBLOCTRAVAIL > TMAX THEN TSOUSBLOCTRAVAIL := TMAX; END IF;
  UNE_TENTATIVE:
  LOOP
  DECLARE
    SQA, SQB, STMP_1, STMP_2, SC: SEGMENTS := RGNS.NEW_HANDLE( NATURAL( TSOUSBLOCTRAVAIL ) );  --| ALLOCATION DES TABLES DE TRAVAIL
    IC    : SHORT   := POSITIVE_SHORT'FIRST;                 --| INDICE SUR LE BLOC DE TRAVAIL RESULTAT, MIS AU DEBUT
    RA    : RGN_HDL := SRCRGNA;                              --| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    RB    : RGN_HDL := SRCRGNB;                              --| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    PROCEDURE LIBERER ( T :IN OUT SEGMENTS ) IS              --| LOT 6B : UNE TABLE PEUT ETRE DEJA LIBEREE (POIGNEE NULLE)
    BEGIN
      IF RGNS."/="( T, NULL ) THEN DISPOSE_RGN( T ); END IF;
    END LIBERER;
```

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, ligne 705 après le lot 6a. **Ancre :** `IF (TBORIG = 0) THEN DISPOSE_RGN ( RB ); END IF;`

Bloc à remplacer :
```ada
    IF (TBORIG = 0) THEN DISPOSE_RGN (  RB ); END IF;        --| SI L'ON A ALLOUE UNE REGION A DONNEES RECTANGULAIRE, LA LIBERER
```
Bloc à insérer :
```ada
    IF (TBORIG = 0) THEN DISPOSE_RGN (  RB ); END IF;        --| SI L'ON A ALLOUE UNE REGION A DONNEES RECTANGULAIRE, LA LIBERER
    EXIT UNE_TENTATIVE;
  EXCEPTION
    WHEN CONSTRAINT_ERROR =>                                 --| LOT 6B : UNE TABLE DE TRAVAIL A DEBORDE : TOUT LIBERER, ET
      LIBERER( SQA ); LIBERER( SQB ); LIBERER( STMP_1 ); LIBERER( STMP_2 ); LIBERER( SC );  --| REPRENDRE AVEC LA PLUS GRANDE TABLE ; SI C'ETAIT DEJA ELLE,
      IF RGNS."/="( RA, SRCRGNA ) THEN LIBERER( RA ); END IF;  --| LA REGION EST TROP GRANDE (rgnTooBigErr) : STORAGE_ERROR.
      IF RGNS."/="( RB, SRCRGNB ) THEN LIBERER( RB ); END IF;  --| LA DESTINATION N'A PAS CHANGE
      IF TSOUSBLOCTRAVAIL >= TMAX THEN RAISE STORAGE_ERROR; END IF;
      TSOUSBLOCTRAVAIL := TMAX;
  END;
  END LOOP UNE_TENTATIVE;
```


**`TRANSFEREREGION`** recopie le résultat dans la destination. Elle reconnaissait le rectangle (neuf valeurs), mais une région vide gardait sa marque finale. Elle appelle maintenant `NORMALISER`.

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 364–367 après le lot 6a. **Ancre :** `IF TAILLEDST = 9 THEN`

Bloc à remplacer :
```ada

  IF TAILLEDST = 9 THEN                                      --| DANS LE CAS OÙ IL Y A JUSTE 9 VALEURS, C'EST UNE REGION RECTANGLE
    RGNS.SET_HANDLE_SIZE ( R, 0 );                           --| REDUIRE LA TABLE A 0, IL RESTE LE CADRE QUI PORTE LA MEME INFORMATION
  END IF;
```
Bloc à insérer :
```ada
  NORMALISER( R );                                           --| LOT 6B : NEUF VALEURS, C'EST UN RECTANGLE ; AUCUNE LIGNE, LA REGION VIDE
```


La destination peut être l'une des sources (`SECT_RGN( A, B, A )`) : le résultat est construit à part et recopié à la fin. Le banc le vérifie à chaque opération où il tire une destination égale à une source.

*Suite : `KALINDA_LOT_6B_SUITE.md` (6b.4 à 6b.9).*
