# KALINDA — Lot 6d : revue de `DRAW` (3) — polygones, arcs, reports

Base : lot 6c. Patch : `KALINDA_LOT_6D.patch` (`git diff -M lot6c lot6d`), 9 fichiers (+1048 / −239 lignes).

Les numéros de ligne se rapportent à l'état après le lot 6c. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les routines nouvelles ou réécrites sont données en entier, avec ce qu'elles remplacent. Le banc (`src/essais/essai_trace.adb`, décrit en 6d.7) est seulement dans le patch.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6D.patch`. Les sources de `DRAW`, `kalinda-noyau-impl.adb`, `finder_code.adb` et `ide_code.adb` sont en CRLF ; `globales.ads`, `kalinda-segment_loader-impl.adb` et le banc sont en LF.

**Les applications n'ont pas à être reconstruites** : ni la spécification `kalinda.ads` ni la table de `DRAW` ne changent. La graine de `RANDOM` est une globale de programme (`GLOBALES`), que seul le système connaît.

## Le plan de la revue de `DRAW`

| Lot | Objet |
|---|---|
| 6b | Les régions et les rectangles |
| 6c | Le tracé : `GET_PIXEL`, rectangles, régions, lignes, plume, motifs, modes, découpe ; ovales et rectangles arrondis |
| **6d** (ce lot) | Polygones, lignes obliques dans une région, arcs, `PT_TO_ANGLE` ; `MAP_*`, `SCALE_PT`, `RANDOM`, `STUFF_HEX` |
| 6e | Transferts de bits (`COPY_BITS`, `COPY_MASK`) ; le tracé dans un plan en mémoire ; `SCROLL_RECT` |
| 6f | Texte, curseur, ports |

## Objet

Ce lot termine le dessin des formes. Presque tout ce qu'il touche était un bouchon : `OPEN_POLY` rendait `null`, les arcs et les polygones ne traçaient rien, `PT_TO_ANGLE` et `RANDOM` rendaient 0, les `MAP_*` ne faisaient rien. Personne ne s'en servait encore dans le système : aucun écran des scénarios ne change, tout est prouvé au banc.

| | Lot 6c | Lot 6d |
|---|---|---|
| Lignes obliques dans une région (`OPEN_RGN`) | `SAVE_IN_RGN` calculait en `FIXED`, qui est un entier : des escaliers faux | des arêtes en escalier exactes, au centre des pixels (6d.1) |
| Polygones | `OPEN_POLY` rendait `null` ; `CLOSE_POLY`, `KILL_POLY`, `OFFSET_POLY` et `STD_POLY` étaient vides | enregistrés par les lignes, déplacés, tracés (6d.2) |
| `FILL_POLY` | posait le motif sur une **copie** du port | sur le port |
| Arcs | `STD_ARC` vide, et les angles perdus en chemin | tracés (6d.3) |
| `PT_TO_ANGLE` | 0 (le Pascal restait en commentaire) | l'angle du point, rapporté au rectangle (6d.3) |
| `MAP_PT`, `MAP_RECT`, `MAP_RGN`, `MAP_POLY`, `SCALE_PT` | vides | les reports (6d.4) |
| `RANDOM` | 0 | le générateur de Lehmer, une graine par programme (6d.5) |
| `STUFF_HEX` | vide | écrit les octets (6d.5) |
| Collecteur d'une région en construction | grandissait de 64 points à la fois | grandit de moitié ; au-delà de 32 767 points, `STORAGE_ERROR` |

Avec le lot 6c, toute forme devient une région en coordonnées locales, tracée par le cœur commun (`CADRE_DE_TRACE`, `RESTREINDRE`, `CHOISIR`, `REMPLIR_*`). Ce lot ajoute deux constructeurs de régions : par **arêtes** (le polygone) et par **secteur** (l'arc). Le reste vient du lot 6c.

![Les formes du lot 6d (programme demo6d), le banc essai_trace étendu, la zone du banc pendant une graine](KALINDA_LOT_6D.png)

## 6d.1 Les régions faites de lignes

**La définition.** Une ligne `A`–`B` enregistrée dans une région (pendant `OPEN_RGN`), ou une arête de polygone, est une arête dont les bouts sont aux coins des pixels. Sur chaque ligne de pixels `V` qu'elle traverse, elle laisse à sa droite les pixels dont le **centre** est à droite de l'arête, ou dessus. En entiers, elle coupe la ligne des centres `V + 1/2` en `H( V )`. Les pixels à sa droite sont alors ceux de `H >= X( V )`, avec `X( V ) = plafond( H( V ) − 1/2 )`. Une région fermée par des arêtes contient les pixels laissés à droite par un nombre impair d'arêtes : c'est la règle de parité, déjà celle des régions.

C'est la règle « haut-gauche » : un rectangle tracé par quatre lignes donne exactement le rectangle, et deux polygones qui partagent une arête ne partagent aucun pixel. Le Macintosh suit une règle de ce genre ; au pixel près, la sienne n'est pas documentée.

**Les points d'inversion.** Une arête est un escalier : sur la ligne `V`, ses points d'inversion sont `(V, X( V − 1 ))` et `(V, X( V ))`, plus les bouts. Deux points égaux s'annulent : une arête verticale ne laisse que ses bouts, qui s'annulent à leur tour. Une ligne horizontale donne ses deux bouts, comme avant. Les régions faites de rectangles et de lignes droites sont donc les mêmes qu'au lot 6c.

`AJOUTE_ARETE` reçoit aussi une bande de lignes `VMIN .. VMAX`. Les points qui tombent hors de la bande y sont ramenés ; au-dessus de la bande, ils s'annulent deux à deux. La région est alors juste dans la bande, et seulement là : le tracé d'un polygone qui déborde largement de l'écran ne calcule que ses lignes visibles.

**Le collecteur.** `AJOUTE_SEGMENT` écrivait au collecteur du port. `AJOUTE_POINTS` reçoit le collecteur en paramètre, si bien qu'un polygone peut construire sa région sans toucher à une région en cours de construction. Le collecteur grandit de moitié, et non plus de 64 points. Au-delà de 32 767 points (la borne de ses indices), il lève `STORAGE_ERROR`. `REGION_DU_COLLECTEUR` fait le reste : le tri, l'annulation des points égaux (c'était `ELIMINER_LES_REDONDANTS`, local à `CLOSE_RGN`) et la fabrication. `CLOSE_RGN` l'appelle.

`SAVE_IN_RGN`, qui calculait en `FIXED`, est retirée.

Les procédures nouvelles de `DRAW_RGNS` sont toutes à la fin de `kalinda-draw-impl-draw_rgns.adb`, avant `END DRAW_RGNS;` (après la ligne 926, le séparateur qui suit `END AJOUTE_REGION;`). Elles sont données ici dans l'ordre du fichier, en quatre morceaux : les collecteurs et les arêtes ici, les polygones en 6d.2, les secteurs en 6d.3.

```ada
--|  PROCEDURE AJOUTE_POINTS
PROCEDURE AJOUTE_POINTS ( C :COLLECTEUR; D, F :POINT ) IS    --| LOT 6D : DEUX POINTS D'INVERSION AU COLLECTEUR C. PLEIN, IL
  ID                            : CONSTANT LONG               := LONG( C.ALL.ALL.E );  --| GRANDIT DE MOITIE (C'ETAIT DE 64 POINTS) ; AU-DELA DE 32 767
  NL                            : LONG;                      --| POINTS, STORAGE_ERROR
BEGIN
  IF ID + 2 > LONG( C.ALL.ALL.T'LENGTH ) THEN
    NL := LONG( C.ALL.ALL.T'LENGTH ) + LONG( C.ALL.ALL.T'LENGTH ) / 2 + 64;
    IF NL > LONG( POSITIVE_SHORT'LAST ) THEN NL := LONG( POSITIVE_SHORT'LAST ); END IF;
    IF ID + 2 > NL THEN RAISE STORAGE_ERROR; END IF;
    COLLECTEURS.SET_HANDLE_SIZE( C, NATURAL( NL ) );
  END IF;
  DECLARE
    O                           : COLLECTEURS.OBJET           RENAMES C.ALL.ALL;  --| RENOMME APRES L'AGRANDISSEMENT
  BEGIN
    O.T( SHORT( ID + 1 ) ) := COMPOSE( D ); O.T( SHORT( ID + 2 ) ) := COMPOSE( F );
    O.E := SHORT( ID + 2 );
  END;
END AJOUTE_POINTS;
--|#############################################################################################################################################################
--|  FUNCTION NOUVEAU_COLLECTEUR
FUNCTION NOUVEAU_COLLECTEUR RETURN COLLECTEUR IS             --| LOT 6D : UN COLLECTEUR VIDE (32 PLACES)
  C                             : COLLECTEUR                  := COLLECTEURS.NEW_HANDLE( 32 );
BEGIN
  C.ALL.ALL.E := 0;
  RETURN C;
END NOUVEAU_COLLECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE REGION_DU_COLLECTEUR
PROCEDURE REGION_DU_COLLECTEUR ( C :IN OUT COLLECTEUR; R :IN OUT RGN_HDL ) IS  --| LOT 6D : LES POINTS TRIES, LES PAIRES DE POINTS EGAUX
                                                             --| ANNULEES (OU EXCLUSIF), LA REGION FABRIQUEE ; LE COLLECTEUR
  PROCEDURE ELIMINER_LES_REDONDANTS IS                       --| EST LIBERE. C'ETAIT DANS CLOSE_RGN : LES POINTS TRIES PASSENT
    O                           : COLLECTEURS.OBJET           RENAMES C.ALL.ALL;  --| DANS UNE PILE, UN POINT EGAL AU SOMMET L'EFFACE
    SOMMET                      : SHORT                       := O.T'FIRST - 1;
  BEGIN
    FOR NP IN O.T'FIRST .. O.E LOOP
      IF SOMMET >= O.T'FIRST AND THEN O.T( SOMMET ) = O.T( NP ) THEN
        SOMMET := SOMMET - 1;
      ELSE
        SOMMET := SOMMET + 1; O.T( SOMMET ) := O.T( NP );
      END IF;
    END LOOP;
    O.E := SOMMET;
  END ELIMINER_LES_REDONDANTS;
BEGIN
  TRIER( C );
  ELIMINER_LES_REDONDANTS;
  IF C.ALL.ALL.E > 16_383 THEN                               --| FABRIQUER PREND 2 * E + 1 VALEURS (rgnTooBigErr)
    COLLECTEURS.DISPOS_HANDLE( C ); RAISE STORAGE_ERROR;
  END IF;
  FABRIQUER( R, C );
  COLLECTEURS.DISPOS_HANDLE( C );
END REGION_DU_COLLECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_ARETE
PROCEDURE AJOUTE_ARETE ( C :COLLECTEUR; A, B :POINT; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS
                                                             --| LOT 6D : L'ARETE A-B, AUX COINS DES PIXELS, EN ESCALIER. SUR
                                                             --| LA LIGNE V, ELLE LAISSE A SA DROITE LES PIXELS DONT LE CENTRE
                                                             --| EST A DROITE DE L'ARETE OU DESSUS : H >= X( V ), AVEC
                                                             --| X( V ) = PLAFOND( H( V + 1/2 ) - 1/2 ). SES POINTS
                                                             --| D'INVERSION : (V, X( V - 1 )) ET (V, X( V )), PUIS LES BOUTS.
                                                             --| LES LIGNES HORS DE VMIN .. VMAX Y SONT RAMENEES : LA REGION
                                                             --| EST JUSTE DANS LA BANDE (LE TRACE N'A BESOIN QUE D'ELLE)
  HT, BS                        : POINT;                     --| LE BOUT HAUT, LE BOUT BAS
  N                             : LONG_LONG;                 --| LA HAUTEUR DE L'ARETE
  R0, R1, XP, X                 : SHORT;
  FUNCTION BORNE ( V :SHORT ) RETURN SHORT IS
  BEGIN
    IF V < VMIN THEN RETURN VMIN; ELSIF V > VMAX THEN RETURN VMAX; END IF;
    RETURN V;
  END BORNE;
  FUNCTION COLONNE ( V :SHORT ) RETURN SHORT IS              --| X( V ) EN ENTIERS : PLAFOND( NUM / DEN )
    NUM                         : CONSTANT LONG_LONG          := 2 * N * LONG_LONG( HT.H )
                                                                 + ( LONG_LONG( BS.H ) - LONG_LONG( HT.H ) ) * ( 2 * ( LONG_LONG( V ) - LONG_LONG( HT.V ) ) + 1 ) - N;
    DEN                         : CONSTANT LONG_LONG          := 2 * N;
  BEGIN
    IF NUM >= 0 THEN RETURN SHORT( ( NUM + DEN - 1 ) / DEN ); END IF;
    RETURN SHORT( -( ( -NUM ) / DEN ) );
  END COLONNE;
BEGIN
  IF A.V = B.V THEN                                          --| HORIZONTALE : SES DEUX BOUTS
    AJOUTE_POINTS( C, ( V => BORNE( A.V ), H => A.H ), ( V => BORNE( B.V ), H => B.H ) );
    RETURN;
  END IF;
  IF A.V < B.V THEN HT := A; BS := B; ELSE HT := B; BS := A; END IF;
  N := LONG_LONG( BS.V ) - LONG_LONG( HT.V );
  R0 := HT.V; IF R0 < VMIN THEN R0 := VMIN; END IF;
  R1 := BS.V; IF R1 > VMAX THEN R1 := VMAX; END IF;
  IF R0 >= R1 THEN                                           --| AUCUNE LIGNE DANS LA BANDE : LES BOUTS, RAMENES
    AJOUTE_POINTS( C, ( V => BORNE( HT.V ), H => HT.H ), ( V => BORNE( BS.V ), H => BS.H ) );
    RETURN;
  END IF;
  XP := HT.H;                                                --| EN HAUT : DU BOUT A X( R0 ) (LES LIGNES AU-DESSUS DE LA BANDE
  FOR V IN R0 .. R1 - 1 LOOP                                 --| S'Y ANNULENT DEUX A DEUX)
    X := COLONNE( V );
    IF X /= XP THEN AJOUTE_POINTS( C, ( V => V, H => XP ), ( V => V, H => X ) ); END IF;
    XP := X;
  END LOOP;
  IF XP /= BS.H THEN AJOUTE_POINTS( C, ( V => R1, H => XP ), ( V => R1, H => BS.H ) ); END IF;
END AJOUTE_ARETE;
```

`AJOUTE_SEGMENT` (lignes 336 à 351) passe par `AJOUTE_POINTS` :

`src/impl_sys/kalinda-draw-impl-draw_rgns.adb`, lignes 336–351 après le lot 6c. **Ancre :** `PROCEDURE AJOUTE_SEGMENT ( D, F :POINT ) IS`

Bloc à remplacer :
```ada
PROCEDURE AJOUTE_SEGMENT ( D, F :POINT ) IS
  USE COLLECTEURS;
  THE_PORT          : GRAF_PORT         := GET_PORT;
  PORT    : GRAF_REC          RENAMES THE_PORT.ALL.ALL.O;
  COLL    : COLLECTEUR        := PORT.RGN_SAVE;              --| EN COLLECTION, LE RGN_SAVE EST EN FAIT UN COLLECTEUR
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
END;
```
Bloc à insérer :
```ada
PROCEDURE AJOUTE_SEGMENT ( D, F :POINT ) IS                  --| LOT 6D : AU COLLECTEUR DE LA REGION EN CONSTRUCTION, PAR
BEGIN                                                        --| AJOUTE_POINTS
  AJOUTE_POINTS( GET_PORT.ALL.ALL.O.RGN_SAVE, D, F );
END AJOUTE_SEGMENT;
```


`CLOSE_RGN` est remplacée de `procedure CLOSE_RGN` (ligne 1287) à `end CLOSE_RGN;` (ligne 1321) :

```ada
procedure CLOSE_RGN ( DST_RGN :in out RGN_HDL ) is
  COLL                          : COLLECTEUR;                --| LOT 6B : LE COLLECTEUR, PRIS AU PORT
  PORT              : GRAF_REC          renames GET_PORT.all.all.O;
begin
  if COLLECTEURS."="( PORT.RGN_SAVE, null ) then             --| PAS DE REGION EN CONSTITUTION, TERMINER
    return;
  end if;
  COLL := PORT.RGN_SAVE; PORT.RGN_SAVE := null;              --| LOT 6B : LA REGION EST FERMEE (MEME SANS POINT)
  SHOW_PEN;                                                  --| REMETTRE LA PLUME CACHEE AU COMMENCEMENT DE REGION
  REGION_DU_COLLECTEUR( COLL, DST_RGN );                     --| LOT 6D : TRI, PAIRES ANNULEES, FABRICATION ET LIBERATION
end CLOSE_RGN;
```

Dans `STD_LINE`, les variables de `SAVE_IN_RGN` disparaissent ; l'arête va à la région en construction, et la ligne au polygone en construction (6d.2) :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 407–414 après le lot 6c. **Ancre :** `A, B : POINT;`

Bloc à remplacer :
```ada
  A, B                          : POINT;                     --| LES BOUTS, A EN HAUT (A GAUCHE SI LA LIGNE EST HORIZONTALE)
  H0, V0, DH, DV                : SHORT;
  C                             : RECT;
begin
  V0 := P0.V; H0 := P0.H;                                    --| LA REGION EN CONSTRUCTION : COMME AVANT
  if V0 > NEW_PT.V then V0 := NEW_PT.V; H0 := NEW_PT.H; DH := P0.H - NEW_PT.H; else DH := NEW_PT.H - P0.H; end if;
  DV := abs( NEW_PT.V - P0.V );
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) then SAVE_IN_RGN ( PORT, DH, DV, H0, V0, NEW_PT ); end if;
```
Bloc à insérer :
```ada
  A, B                          : POINT;                     --| LES BOUTS, A EN HAUT (A GAUCHE SI LA LIGNE EST HORIZONTALE)
  C                             : RECT;
begin
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) then AJOUTE_ARETE( PORT.RGN_SAVE, P0, NEW_PT ); end if;  --| LOT 6D : LA REGION EN CONSTRUCTION, L'ARETE EN ESCALIER
  if POLYGONS."/="( PORT.POLY_SAVE, null ) then AJOUTE_AU_POLYGONE( PORT.POLY_SAVE, P0, NEW_PT ); end if;  --| LOT 6D : LE POLYGONE EN CONSTRUCTION
```


`SAVE_IN_RGN` est retirée (de `procedure SAVE_IN_RGN`, ligne 366, à `end SAVE_IN_RGN;`, ligne 398) :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 366–398 après le lot 6c (33 lignes, voir le patch). **Ancre :** `procedure SAVE_IN_RGN ( PORT :GRAF_REC;`

Bloc à insérer à la place :
```ada
--| LOT 6D : SAVE_IN_RGN EST RETIREE (ELLE CALCULAIT EN FIXED, QUI EST UN ENTIER) : STD_LINE DONNE L'ARETE A AJOUTE_ARETE
```


## 6d.2 Les polygones

**L'enregistrement.** `OPEN_POLY` rend un polygone sans point, le note dans le port (`POLY_SAVE`) et cache la plume (Inside Macintosh). Chaque ligne tracée ensuite (`LINE_TO`, `LINE`) ajoute au polygone son point de départ, s'il n'est pas déjà le dernier point, puis son point d'arrivée. Un `MOVE_TO` au milieu ne coupe donc pas le polygone : la ligne suivante part d'un nouveau point. `CLOSE_POLY` arrête l'enregistrement, calcule le cadre (`polyBBox`, le plus petit rectangle qui contient les points) et remontre la plume.

`KILL_POLY` libère le polygone et rend une poignée nulle. S'il était en construction, l'enregistrement s'arrête et la plume revient. `OFFSET_POLY` déplace les points et le cadre.

**Le tracé.**
- **Le cadre** (`FRAME_POLY`) rejoue les lignes, d'un point au suivant, avec la plume (Inside Macintosh). Comme sur le Macintosh, le polygone n'est pas refermé. En mode OU exclusif, un sommet est donc inversé deux fois. Pendant `OPEN_RGN`, ces lignes entrent dans la région ; pendant `OPEN_POLY`, dans le polygone. La plume revient ensuite à sa place.
- **Les autres verbes** remplissent la région du polygone **fermé** (du dernier point au premier). Inside Macintosh le dit : ces procédures passent par une région temporaire. `REGION_DU_POLYGONE` la construit par ses arêtes (6d.1), sur les seules lignes visibles.

`FILL_POLY` posait son motif sur une copie du port (`PORT : GRAF_REC := ...` au lieu de `renames`) : le remplissage gardait l'ancien motif.

`UNPROTECTED_FILL_CONVEX_POLYGON`, du Pascal en commentaire sur une centaine de lignes, est retirée.

Dans `DRAW_RGNS`, après `AJOUTE_ARETE` :

```ada
--|  FUNCTION CADRE_DU_POLYGONE
FUNCTION CADRE_DU_POLYGONE ( P :POLY_HDL ) RETURN RECT IS    --| LOT 6D : LE PLUS PETIT RECTANGLE QUI CONTIENT LES POINTS
  E                             : RECT;                      --| ((0,0),(0,0) S'IL N'Y EN A PAS)
  Q                             : POINT;
BEGIN
  IF POLYGONS."="( P, NULL ) OR ELSE P.ALL.ALL.T'LENGTH = 0 THEN RETURN ( ( 0, 0 ), ( 0, 0 ) ); END IF;
  Q := P.ALL.ALL.T( P.ALL.ALL.T'FIRST );
  E := ( Q, Q );
  FOR K IN P.ALL.ALL.T'RANGE LOOP
    Q := P.ALL.ALL.T( K );
    IF Q.V < E.TOP_LEFT.V THEN E.TOP_LEFT.V := Q.V; END IF;
    IF Q.H < E.TOP_LEFT.H THEN E.TOP_LEFT.H := Q.H; END IF;
    IF Q.V > E.BOT_RIGHT.V THEN E.BOT_RIGHT.V := Q.V; END IF;
    IF Q.H > E.BOT_RIGHT.H THEN E.BOT_RIGHT.H := Q.H; END IF;
  END LOOP;
  RETURN E;
END CADRE_DU_POLYGONE;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_AU_POLYGONE
PROCEDURE AJOUTE_AU_POLYGONE ( P :POLY_HDL; DEPART, ARRIVEE :POINT ) IS  --| LOT 6D : LA LIGNE DEPART-ARRIVEE AU POLYGONE EN CONSTRUCTION :
  N                             : CONSTANT NATURAL            := P.ALL.ALL.T'LENGTH;  --| LE DEPART S'IL N'EST PAS DEJA SON DERNIER POINT, PUIS
  D                             : CONSTANT POINT              := DEPART;  --| L'ARRIVEE (COPIES : LE POLYGONE PEUT BOUGER)
  A                             : CONSTANT POINT              := ARRIVEE;
  AVEC_DEPART                   : BOOLEAN                     := TRUE;
  DERNIER                       : POINT;
BEGIN
  IF N > 0 THEN
    DERNIER := P.ALL.ALL.T( P.ALL.ALL.T'LAST );
    AVEC_DEPART := DERNIER.V /= D.V OR DERNIER.H /= D.H;
  END IF;
  IF AVEC_DEPART THEN
    POLYGONS.SET_HANDLE_SIZE( P, N + 2 );
    P.ALL.ALL.T( P.ALL.ALL.T'LAST - 1 ) := D;
  ELSE
    POLYGONS.SET_HANDLE_SIZE( P, N + 1 );
  END IF;
  P.ALL.ALL.T( P.ALL.ALL.T'LAST ) := A;
END AJOUTE_AU_POLYGONE;
--|#############################################################################################################################################################
--|  PROCEDURE REGION_DU_POLYGONE
PROCEDURE REGION_DU_POLYGONE ( P :POLY_HDL; R :IN OUT RGN_HDL; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS
                                                             --| LOT 6D : L'INTERIEUR DU POLYGONE FERME (DU DERNIER POINT AU
  C                             : COLLECTEUR                  := NOUVEAU_COLLECTEUR;  --| PREMIER), PAR LA PARITE : SES ARETES EN ESCALIER, LIGNES
  PREMIER, DERNIER              : SHORT;                     --| VMIN .. VMAX - 1
  PA, PB                        : POINT;
BEGIN
  IF POLYGONS."/="( P, NULL ) AND THEN P.ALL.ALL.T'LENGTH > 0 THEN
    PREMIER := P.ALL.ALL.T'FIRST; DERNIER := P.ALL.ALL.T'LAST;
    FOR K IN PREMIER .. DERNIER LOOP
      PA := P.ALL.ALL.T( K );                                --| COPIES : LE COLLECTEUR QUI GRANDIT PEUT DEPLACER LE POLYGONE
      IF K < DERNIER THEN PB := P.ALL.ALL.T( K + 1 ); ELSE PB := P.ALL.ALL.T( PREMIER ); END IF;
      AJOUTE_ARETE( C, PA, PB, VMIN, VMAX );
    END LOOP;
  END IF;
  REGION_DU_COLLECTEUR( C, R );
END REGION_DU_POLYGONE;
```

`OPEN_POLY`, `CLOSE_POLY`, `KILL_POLY` et `OFFSET_POLY` remplacent les bouchons des lignes 2063 à 2077 :

```ada
function OPEN_POLY return POLY_HDL is                        --| LOT 6D : C'ETAIT UN BOUCHON (NULL). UN POLYGONE SANS POINT,
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| ENREGISTRE PAR LES LIGNES ; LA PLUME EST CACHEE
  P                             : POLY_HDL                    := POLYGONS.NEW_HANDLE( 0 );
begin
  P.all.all.E := ( ( 0, 0 ), ( 0, 0 ) );
  PORT.POLY_SAVE := P;
  HIDE_PEN;
  return P;
end;
```

```ada
procedure CLOSE_POLY is                                      --| LOT 6D : C'ETAIT UN BOUCHON. FIN DE L'ENREGISTREMENT, LE CADRE
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| (polyBBox) EST CALCULE, LA PLUME REVIENT
  P                             : POLY_HDL;
begin
  if POLYGONS."="( PORT.POLY_SAVE, null ) then return; end if;
  P := PORT.POLY_SAVE; PORT.POLY_SAVE := null;
  SHOW_PEN;
  P.all.all.E := CADRE_DU_POLYGONE( P );
end;
```

```ada
procedure KILL_POLY ( POLY :in out POLY_HDL ) is             --| LOT 6D : C'ETAIT UN BOUCHON. LE POLYGONE EST LIBERE ; S'IL
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| ETAIT EN CONSTRUCTION, L'ENREGISTREMENT S'ARRETE ET LA PLUME
begin                                                        --| REVIENT
  if POLYGONS."="( POLY, null ) then return; end if;
  if POLYGONS."="( PORT.POLY_SAVE, POLY ) then PORT.POLY_SAVE := null; SHOW_PEN; end if;
  POLYGONS.DISPOS_HANDLE( POLY );
  POLY := null;
end;
```

```ada
procedure OFFSET_POLY ( POLY :in out POLY_HDL ; DH, DV :SHORT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. LES POINTS ET LE CADRE
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  declare
    O                           : POLYGONS.OBJET              renames POLY.all.all;
  begin
    for K in O.T'RANGE loop
      O.T( K ).H := O.T( K ).H + DH; O.T( K ).V := O.T( K ).V + DV;
    end loop;
    OFFSET_RECT( O.E, ( V => DV, H => DH ) );
  end;
end;
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 2111 après le lot 6c. **Ancre :** `PORT :GRAF_REC := GET_PORT.all.all.O;`

Bloc à remplacer :
```ada
  PORT    :GRAF_REC := GET_PORT.all.all.O;
```
Bloc à insérer :
```ada
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| LOT 6D : C'ETAIT UNE COPIE DU PORT : LE MOTIF N'Y ALLAIT PAS
```


`STD_POLY` est remplacée de `procedure STD_POLY` à `end STD_POLY;` (lignes 563 à 567 après le lot 6c) :

```ada
procedure STD_POLY ( VERB :GRAF_VERB; POLY :POLY_HDL ) is    --| LOT 6D : C'ETAIT UN BOUCHON. LE CADRE REJOUE LES LIGNES DU
  THE_PORT                      : GRAF_PORT                   := GET_PORT;  --| POLYGONE AVEC LA PLUME (ELLE REVIENT ENSUITE A SA PLACE) ; LES
  PORT                          : GRAF_REC                    renames THE_PORT.all.all.O;  --| AUTRES VERBES REMPLISSENT LA REGION DU POLYGONE FERME (INSIDE
  MO                            : PATTERN;                   --| MACINTOSH : UNE REGION TEMPORAIRE)
  MODE                          : TRANSFER_MODE;
  C                             : RECT;
  DEPART, Q                     : POINT;
  FORME                         : RGN_HDL;
  PREMIER, DERNIER              : SHORT;
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  if POLY.all.all.T'LENGTH < 2 then return; end if;
  PREMIER := POLY.all.all.T'FIRST; DERNIER := POLY.all.all.T'LAST;
  if VERB = VFRAME then
    DEPART := PORT.PN_STATE.PN_LOC;
    PORT.PN_STATE.PN_LOC := POLY.all.all.T( PREMIER );
    for K in PREMIER + 1 .. DERNIER loop
      Q := POLY.all.all.T( K );                              --| UNE COPIE : LE TRACE ALLOUE, LE POLYGONE PEUT BOUGER
      STD_LINE( Q );
    end loop;
    PORT.PN_STATE.PN_LOC := DEPART;
    return;
  end if;
  if PORT.PN_VIS < 0 then return; end if;
  CHOISIR( VERB, MO, MODE );
  C := CADRE_DE_TRACE( CADRE_DU_POLYGONE( POLY ) );
  if EMPTY_RECT( C ) then return; end if;
  FORME := NEW_RGN;
  REGION_DU_POLYGONE( POLY, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );  --| SEULES LES LIGNES VISIBLES
  TRACER_RGN( FORME, MO, MODE );
  DISPOSE_RGN( FORME );
end       STD_POLY;
```

`UNPROTECTED_FILL_CONVEX_POLYGON` est retirée, de son titre (ligne 254) à `end UNPROTECTED_FILL_CONVEX_POLYGON;` (ligne 355) :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 254–355 après le lot 6c (102 lignes, voir le patch). **Ancre :** `procedure UNPROTECTED_FILL_CONVEX_POLYGON ( POLY: POLY_HDL; M: PATTERN ) is`

Bloc à insérer à la place :
```ada
--| LOT 6D : UNPROTECTED_FILL_CONVEX_POLYGON (DU PASCAL EN COMMENTAIRE) EST RETIREE : LES POLYGONES PASSENT PAR UNE REGION
```

*Suite : `KALINDA_LOT_6D_SUITE.md` (6d.3 à 6d.8, les restes et les points à valider).*
