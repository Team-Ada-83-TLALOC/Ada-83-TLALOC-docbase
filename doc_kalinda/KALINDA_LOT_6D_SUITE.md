# KALINDA — Lot 6d : revue de `DRAW` (3) — polygones, arcs, reports (suite)

Suite de `KALINDA_LOT_6D.md`. Mêmes conventions : numéros de ligne après le lot 6c, commentaires `--|` ramenés en colonne 61.

## 6d.3 Les arcs et `PT_TO_ANGLE`

**Les angles.** Ils sont en degrés : 0 en haut, puis dans le sens des aiguilles d'une montre (90 à droite). Ils sont **rapportés au rectangle**, comme sur le Macintosh : l'angle de 45° va au coin haut droit, quelles que soient les proportions. En entiers, le centre d'un pixel est pris dans le carré que devient le rectangle. Avec `X = 2H + 1 − (L + R)` et `Y = 2V + 1 − (T + B)`, comme pour l'ovale, le point est `(X · hauteur, −Y · largeur)`, l'axe vers le haut.

**Les rayons.** La direction d'un angle entier vient d'une **table des sinus** de 0 à 90°, arrondis à 2⁻²⁴ (`SINUS`, dans la spécification de `DRAW_RGNS`), et de ses symétries. Les rayons à 0, 90, 180 et 270° sont exacts, et sinus et cosinus de 45° lisent la même case : la diagonale est exacte. Les calculs se font en `LONG_LONG`, sans virgule flottante ni bibliothèque mathématique.

**Le secteur.** Un secteur `[début, début + étendue[` va dans le sens des aiguilles ; une étendue négative va en sens inverse. Un point est dans le secteur s'il est sur le rayon de début ou après, et strictement avant le rayon de fin. On compare des produits vectoriels, puis des produits scalaires quand le point est sur la droite d'un rayon (`DANS_SECTEUR`). Les secteurs d'un degré `[a, a + 1[` couvrent ainsi le plan sans recouvrement, sauf le centre. Le pixel central, quand il existe (largeur et hauteur impaires), n'appartient qu'aux arcs de plus d'un demi-tour.

**L'arc.** C'est l'ovale (6c) dans le secteur. Une étendue nulle ne trace rien, une étendue de 360° ou plus trace l'ovale. Jusqu'à 180°, le secteur est convexe : sa région a un intervalle par ligne (`SECTEUR`), et l'arc est l'intersection. Au-delà, l'arc est l'ovale moins le secteur complémentaire. **Le cadre d'un arc** est l'anneau de l'ovale (la plume dedans) dans le secteur, sans les rayons. Comme le dit Inside Macintosh, un cadre d'arc **n'entre pas** dans la région en construction.

**`PT_TO_ANGLE`** rend l'angle `a` du secteur `[a, a + 1[` qui contient le point, rapporté au rectangle : c'est la troncature. Elle rend 0 pour le centre. Une largeur ou une hauteur nulle (ou négative) compte pour 1. Les arcs et `PT_TO_ANGLE` reposent ainsi sur les mêmes rayons : un point de l'arc `(R, a, 1)` a pour angle `a`.

Dans `DRAW_RGNS`, à la fin :

```ada
--|  PROCEDURE RAYON
PROCEDURE RAYON ( ANGLE :LONG; X, Y :OUT LONG_LONG ) IS      --| LOT 6D : LA DIRECTION DE L'ANGLE (DEGRES ; 0 EN HAUT, 90 A
  A                             : CONSTANT LONG               := ANGLE MOD 360;  --| DROITE), Y VERS LE HAUT : ( SIN, COS ) * 2**24, PAR LA TABLE
  Q                             : CONSTANT LONG               := A / 90;  --| ET SES SYMETRIES (EXACTES)
  K                             : CONSTANT SHORT              := SHORT( A MOD 90 );
  S                             : CONSTANT LONG_LONG          := LONG_LONG( SINUS( K ) );
  C                             : CONSTANT LONG_LONG          := LONG_LONG( SINUS( 90 - K ) );
BEGIN
  CASE Q IS
    WHEN 0      => X := S;  Y := C;
    WHEN 1      => X := C;  Y := -S;
    WHEN 2      => X := -S; Y := -C;
    WHEN OTHERS => X := -C; Y := S;
  END CASE;
END RAYON;
--|#############################################################################################################################################################
--|  FUNCTION DANS_SECTEUR
FUNCTION DANS_SECTEUR ( PX, PY, X1, Y1, X2, Y2 :LONG_LONG ) RETURN BOOLEAN IS  --| LOT 6D : LE POINT (PX, PY) EST-IL DANS LE SECTEUR QUI VA DU
  CW1                           : CONSTANT LONG_LONG          := Y1 * PX - X1 * PY;  --| RAYON 1 AU RAYON 2 DANS LE SENS DES AIGUILLES (AU PLUS UN
  D1                            : CONSTANT LONG_LONG          := X1 * PX + Y1 * PY;  --| DEMI-TOUR) ? LE RAYON 1 EN FAIT PARTIE, PAS LE RAYON 2 (ON
  CW2                           : CONSTANT LONG_LONG          := Y2 * PX - X2 * PY;  --| COMPARE LES PRODUITS VECTORIELS, PUIS LES PRODUITS SCALAIRES
  D2                            : CONSTANT LONG_LONG          := X2 * PX + Y2 * PY;  --| SUR LA DROITE D'UN RAYON). LE CENTRE N'EN FAIT PAS PARTIE
BEGIN
  RETURN ( CW1 > 0 OR ( CW1 = 0 AND D1 > 0 ) ) AND ( CW2 < 0 OR ( CW2 = 0 AND D2 < 0 ) );
END DANS_SECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE SECTEUR
PROCEDURE SECTEUR ( CADRE :RECT; DEBUT, ETENDUE :LONG; R :IN OUT RGN_HDL; VMIN, VMAX, HMIN, HMAX :SHORT ) IS
                                                             --| LOT 6D : LES PIXELS DE L'OVALE (LIGNES VMIN .. VMAX - 1,
                                                             --| COLONNES HMIN .. HMAX - 1) DONT LE CENTRE EST DANS LE SECTEUR
                                                             --| [DEBUT, DEBUT + ETENDUE[ (1 <= ETENDUE <= 180). LES ANGLES
                                                             --| SONT RAPPORTES AU RECTANGLE : 45 VA AU COIN HAUT DROIT. LE
                                                             --| SECTEUR EST CONVEXE : UN INTERVALLE PAR LIGNE
  L                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.H );
  T                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.V );
  RR                            : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.H );
  B                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.V );
  W                             : CONSTANT LONG_LONG          := RR - L;
  HT                            : CONSTANT LONG_LONG          := B - T;
  V1                            : SHORT                       := CADRE.TOP_LEFT.V;
  V2                            : SHORT                       := CADRE.BOT_RIGHT.V;
  X1, Y1, X2, Y2                : LONG_LONG;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  RAYON( DEBUT, X1, Y1 ); RAYON( DEBUT + ETENDUE, X2, Y2 );
  DECLARE
    GA, DA                      : TABLE_RANGEES( V1 .. V2 - 1 );
    G, D, PREM, DERN            : SHORT;
    TROUVE                      : BOOLEAN;
    PY                          : LONG_LONG;
  BEGIN
    FOR V IN GA'RANGE LOOP                                   --| LE CENTRE DU PIXEL (H, V), RAPPORTE AU CARRE : X = 2H + 1 -
      LIGNE_OVALE( CADRE, V, G, D );                         --| (L + R) FOIS LA HAUTEUR, Y = -(2V + 1 - (T + B)) FOIS LA
      IF G < HMIN THEN G := HMIN; END IF;                    --| LARGEUR
      IF D > HMAX THEN D := HMAX; END IF;
      PY := ( ( T + B ) - 1 - 2 * LONG_LONG( V ) ) * W;
      TROUVE := FALSE; PREM := 0; DERN := 0;
      FOR H IN G .. D - 1 LOOP
        IF DANS_SECTEUR( ( 2 * LONG_LONG( H ) + 1 - ( L + RR ) ) * HT, PY, X1, Y1, X2, Y2 ) THEN
          IF NOT TROUVE THEN PREM := H; TROUVE := TRUE; END IF;
          DERN := H;
        END IF;
      END LOOP;
      IF TROUVE THEN GA( V ) := PREM; DA( V ) := DERN + 1; ELSE GA( V ) := 0; DA( V ) := 0; END IF;
    END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END SECTEUR;
--|#############################################################################################################################################################
--|  FUNCTION ANGLE_DU_POINT
FUNCTION ANGLE_DU_POINT ( CADRE :RECT; PT :POINT ) RETURN SHORT IS  --| LOT 6D : PT_TO_ANGLE. L'ANGLE A (0 .. 359) DU SECTEUR [A, A + 1[
  L                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.H );  --| QUI CONTIENT LE POINT, RAPPORTE AU RECTANGLE (C'EST LA
  T                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.V );  --| TRONCATURE) ; 0 AU CENTRE. UNE LARGEUR OU UNE HAUTEUR NULLE
  RR                            : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.H );  --| OU NEGATIVE COMPTE POUR 1
  B                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.V );
  W                             : LONG_LONG                   := RR - L;
  HT                            : LONG_LONG                   := B - T;
  PX, PY, X1, Y1, X2, Y2        : LONG_LONG;
BEGIN
  IF W <= 0 THEN W := 1; END IF;
  IF HT <= 0 THEN HT := 1; END IF;
  PX := ( 2 * LONG_LONG( PT.H ) - ( L + RR ) ) * HT;
  PY := ( ( T + B ) - 2 * LONG_LONG( PT.V ) ) * W;
  IF PX = 0 AND PY = 0 THEN RETURN 0; END IF;
  RAYON( 0, X1, Y1 );
  FOR A IN 0 .. 359 LOOP
    RAYON( LONG( A ) + 1, X2, Y2 );
    IF DANS_SECTEUR( PX, PY, X1, Y1, X2, Y2 ) THEN RETURN SHORT( A ); END IF;
    X1 := X2; Y1 := Y2;
  END LOOP;
  RETURN 0;                                                  --| JAMAIS : LES 360 SECTEURS COUVRENT LE PLAN MOINS LE CENTRE
END ANGLE_DU_POINT;
```

La spécification de `DRAW_RGNS` reçoit les procédures nouvelles et la table des sinus :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 384 après le lot 6c. **Ancre :** `procedure AJOUTE_REGION ( R :RGN_HDL );`

Bloc à remplacer :
```ada
    procedure AJOUTE_REGION     ( R :RGN_HDL );              --| LOT 6C : AJOUTE R A LA REGION EN CONSTRUCTION (OPEN_RGN)
```
Bloc à insérer :
```ada
    procedure AJOUTE_REGION     ( R :RGN_HDL );              --| LOT 6C : AJOUTE R A LA REGION EN CONSTRUCTION (OPEN_RGN)
    procedure AJOUTE_POINTS     ( C :COLLECTEUR; D, F :POINT );  --| LOT 6D : DEUX POINTS D'INVERSION AU COLLECTEUR C
    function  NOUVEAU_COLLECTEUR return COLLECTEUR;          --| LOT 6D : UN COLLECTEUR VIDE
    procedure REGION_DU_COLLECTEUR ( C :in out COLLECTEUR; R :in out RGN_HDL );  --| LOT 6D : TRI, PAIRES EGALES ANNULEES, REGION ; C EST LIBERE
    procedure AJOUTE_ARETE      ( C :COLLECTEUR; A, B :POINT;  --| LOT 6D : L'ARETE A-B EN ESCALIER (CENTRES DES PIXELS), SES
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );  --| LIGNES RAMENEES A VMIN .. VMAX
    function  CADRE_DU_POLYGONE ( P :POLY_HDL ) return RECT;  --| LOT 6D : LE PLUS PETIT RECTANGLE DES POINTS (polyBBox)
    procedure AJOUTE_AU_POLYGONE ( P :POLY_HDL; DEPART, ARRIVEE :POINT );  --| LOT 6D : UNE LIGNE AU POLYGONE EN CONSTRUCTION (OPEN_POLY)
    procedure REGION_DU_POLYGONE ( P :POLY_HDL; R :in out RGN_HDL;  --| LOT 6D : L'INTERIEUR DU POLYGONE FERME (PARITE)
                                   VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    type TABLE_SINUS            is array ( SHORT range 0 .. 90 ) of LONG;  --| LOT 6D : SIN( K DEGRES ) * 2**24, ARRONDI
    SINUS                       : constant TABLE_SINUS        := (
                                         0,   292803,   585516,   878052,  1170319,  1462231,  1753697,  2044628,
                                   2334937,  2624535,  2913333,  3201244,  3488179,  3774052,  4058776,  4342263,
                                   4624427,  4905183,  5184445,  5462127,  5738146,  6012416,  6284856,  6555381,
                                   6823909,  7090358,  7354647,  7616697,  7876426,  8133756,  8388608,  8640905,
                                   8890570,  9137527,  9381700,  9623016,  9861400, 10096781, 10329086, 10558244,
                                  10784187, 11006844, 11226149, 11442034, 11654434, 11863283, 12068519, 12270079,
                                  12467901, 12661926, 12852093, 13038346, 13220627, 13398880, 13573053, 13743091,
                                  13908942, 14070557, 14227886, 14380881, 14529495, 14673684, 14813402, 14948609,
                                  15079262, 15205322, 15326749, 15443509, 15555564, 15662880, 15765426, 15863169,
                                  15956081, 16044131, 16127295, 16205546, 16278861, 16347217, 16410594, 16468971,
                                  16522332, 16570661, 16613941, 16652161, 16685309, 16713374, 16736348, 16754223,
                                  16766996, 16774661, 16777216 );
    procedure SECTEUR           ( CADRE :RECT; DEBUT, ETENDUE :LONG; R :in out RGN_HDL;  --| LOT 6D : L'OVALE DANS LE SECTEUR [DEBUT, DEBUT + ETENDUE[,
                                  VMIN, VMAX, HMIN, HMAX :SHORT );  --| 1 <= ETENDUE <= 180
    function  ANGLE_DU_POINT    ( CADRE :RECT; PT :POINT ) return SHORT;  --| LOT 6D : PT_TO_ANGLE
```


`STD_ARC` prend les angles :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 412 après le lot 6c. **Ancre :** `procedure STD_ARC ( VERB :GRAF_VERB; R: RECT );`

Bloc à remplacer :
```ada
    procedure STD_ARC                   ( VERB :GRAF_VERB; R: RECT );
```
Bloc à insérer :
```ada
    procedure STD_ARC           ( VERB :GRAF_VERB; R :RECT; START_ANGLE, ARC_ANGLE :SHORT );  --| LOT 6D : LES ANGLES (ILS ETAIENT PERDUS)
```


```ada
procedure STD_ARC ( VERB :GRAF_VERB; R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. LE SECTEUR DE L'OVALE ; LE CADRE
  THE_PORT                      : GRAF_PORT                   := GET_PORT;  --| EST L'ANNEAU DE L'OVALE (LA PLUME DEDANS) DANS LE SECTEUR. UN
  PORT                          : GRAF_REC                    renames THE_PORT.all.all.O;  --| ARC N'ENTRE PAS DANS LA REGION EN CONSTRUCTION (INSIDE
  DEBUT                         : LONG                        := LONG( START_ANGLE );  --| MACINTOSH). UNE ETENDUE NEGATIVE VA EN SENS INVERSE, UNE
  ETENDUE                       : LONG                        := LONG( ARC_ANGLE );  --| ETENDUE NULLE NE TRACE RIEN, 360 OU PLUS TRACE L'OVALE
  MO                            : PATTERN;
  MODE                          : TRANSFER_MODE;
  C, INT                        : RECT;
  FORME, AUTRE                  : RGN_HDL;
begin
  if EMPTY_RECT( R ) or ETENDUE = 0 then return; end if;
  if PORT.PN_VIS < 0 then return; end if;
  if VERB = VFRAME and PLUME_NULLE then return; end if;
  CHOISIR( VERB, MO, MODE );
  C := CADRE_DE_TRACE( R );
  if EMPTY_RECT( C ) then return; end if;
  if ETENDUE < 0 then DEBUT := DEBUT + ETENDUE; ETENDUE := -ETENDUE; end if;
  DEBUT := DEBUT mod 360;
  FORME := NEW_RGN; OVALE( R, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );  --| SEULES LES LIGNES VISIBLES
  if VERB = VFRAME then
    INT := R; INSET_RECT( INT, PORT.PN_STATE.PN_SIZE );
    if not EMPTY_RECT( INT ) then
      AUTRE := NEW_RGN; OVALE( INT, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V );
      DIFF_RGN( FORME, AUTRE, FORME ); DISPOSE_RGN( AUTRE );
    end if;
  end if;
  if ETENDUE < 360 then
    AUTRE := NEW_RGN;
    if ETENDUE <= 180 then                                   --| UN SECTEUR CONVEXE : L'INTERSECTION
      SECTEUR( R, DEBUT, ETENDUE, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V, C.TOP_LEFT.H, C.BOT_RIGHT.H );
      SECT_RGN( FORME, AUTRE, FORME );
    else                                                     --| PLUS D'UN DEMI-TOUR : MOINS LE SECTEUR COMPLEMENTAIRE
      SECTEUR( R, DEBUT + ETENDUE, 360 - ETENDUE, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V, C.TOP_LEFT.H, C.BOT_RIGHT.H );
      DIFF_RGN( FORME, AUTRE, FORME );
    end if;
    DISPOSE_RGN( AUTRE );
  end if;
  TRACER_RGN( FORME, MO, MODE );
  DISPOSE_RGN( FORME );
end       STD_ARC;
```

Les cinq verbes passent les angles, qu'ils perdaient :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1233 après le lot 6c. **Ancre :** `STD_PROCS.STD_ARC ( VFRAME, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_ARC ( VFRAME, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_ARC( VFRAME, R, START_ANGLE, ARC_ANGLE );    --| LOT 6D : LES ANGLES SUIVENT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1239 après le lot 6c. **Ancre :** `STD_PROCS.STD_ARC ( VPAINT, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_ARC ( VPAINT, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_ARC( VPAINT, R, START_ANGLE, ARC_ANGLE );    --| LOT 6D : LES ANGLES SUIVENT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1245 après le lot 6c. **Ancre :** `STD_PROCS.STD_ARC ( VERASE, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_ARC ( VERASE, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_ARC( VERASE, R, START_ANGLE, ARC_ANGLE );    --| LOT 6D : LES ANGLES SUIVENT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1251 après le lot 6c. **Ancre :** `STD_PROCS.STD_ARC ( VINVERT, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_ARC ( VINVERT, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_ARC( VINVERT, R, START_ANGLE, ARC_ANGLE );   --| LOT 6D : LES ANGLES SUIVENT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1259 après le lot 6c. **Ancre :** `STD_PROCS.STD_ARC ( VFILL, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_ARC ( VFILL, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_ARC( VFILL, R, START_ANGLE, ARC_ANGLE );     --| LOT 6D : LES ANGLES SUIVENT
```


`PT_TO_ANGLE` est remplacée de `procedure PT_TO_ANGLE` (ligne 1075) jusqu'au `end;` qui suit (le Pascal en commentaire disparaît) :

```ada
procedure PT_TO_ANGLE ( R : RECT; PT : POINT; ANGLE :out SHORT ) is  --| LOT 6D : C'ETAIT UN BOUCHON (LE PASCAL EN COMMENTAIRE). L'ANGLE
begin                                                        --| DU POINT, RAPPORTE AU RECTANGLE, TRONQUE
  ANGLE := ANGLE_DU_POINT( R, PT );
end;
```

## 6d.4 Les reports

- **`MAP_PT`** reporte un point du rectangle source sur le rectangle destination : `D1 + plancher( (X − S1)(D2 − D1) / (S2 − S1) )`, en `LONG_LONG`. La partie entière est prise par défaut, y compris pour les nombres négatifs. Une destination retournée (bas avant haut) est un miroir. Une source sans largeur (ou sans hauteur) ne donne qu'une translation.
- **`MAP_RECT`** reporte les deux coins, sans les remettre à l'endroit (comme sur le Macintosh).
- **`MAP_RGN`** reporte chaque point d'inversion de la région. Inside Macintosh dit que `MapRgn` applique `MapPt` à tous les points de la région. La région est ensuite refaite par le collecteur : des points devenus égaux s'annulent, et la forme normale est tenue. Une région rectangulaire, qui n'a pas de données, est reportée par ses coins, puis remise à l'endroit : c'est ce que donnent ses quatre points d'inversion. Le banc a trouvé ce cas, d'abord oublié : la destination retournée donnait une région vide.
- **`MAP_POLY`** reporte chaque point et le cadre.
- **`SCALE_PT`** multiplie une largeur et une hauteur par les rapports des rectangles (partie entière), avec au moins (1, 1) (Inside Macintosh). Une source sans largeur laisse la largeur.

Les reports remplacent les bouchons des lignes 2195 à 2216. Deux fonctions nouvelles les précèdent : `PLANCHER` (la partie entière par défaut d'un quotient) et `PROPORTION`.

```ada
function PLANCHER ( A, B :LONG_LONG ) return LONG_LONG is    --| LOT 6D : LA PARTIE ENTIERE (PAR DEFAUT) DE A / B, B NON NUL
  Q                             : LONG_LONG                   := A / B;
begin
  if A rem B /= 0 and ( ( A < 0 ) /= ( B < 0 ) ) then Q := Q - 1; end if;
  return Q;
end;
```

```ada
function PROPORTION ( X, S1, S2, D1, D2 :SHORT ) return SHORT is  --| LOT 6D : X, DE [S1, S2], REPORTE SUR [D1, D2] :
  DS                            : constant LONG_LONG          := LONG_LONG( S2 ) - LONG_LONG( S1 );  --| D1 + PLANCHER( (X - S1) (D2 - D1) / (S2 - S1) ). UNE SOURCE
  DD                            : constant LONG_LONG          := LONG_LONG( D2 ) - LONG_LONG( D1 );  --| SANS LARGEUR NE DONNE QU'UNE TRANSLATION
  DX                            : constant LONG_LONG          := LONG_LONG( X ) - LONG_LONG( S1 );
begin
  if DS = 0 then return SHORT( LONG_LONG( D1 ) + DX ); end if;
  return SHORT( LONG_LONG( D1 ) + PLANCHER( DX * DD, DS ) );
end;
```

```ada
procedure SCALE_PT ( PT :in out POINT; SRC_RECT, DST_RECT : RECT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. LA LARGEUR ET LA HAUTEUR PT
  function ECHELLE ( X, S1, S2, D1, D2 :SHORT ) return SHORT is  --| MULTIPLIEES PAR LES RAPPORTS DES LARGEURS ET DES HAUTEURS
    DS                          : constant LONG_LONG          := LONG_LONG( S2 ) - LONG_LONG( S1 );  --| (PARTIE ENTIERE), AU MOINS (1, 1) (INSIDE MACINTOSH) ; UNE
    R                           : LONG_LONG                   := LONG_LONG( X );  --| SOURCE SANS LARGEUR NE CHANGE PAS LA LARGEUR
  begin
    if DS /= 0 then R := PLANCHER( LONG_LONG( X ) * ( LONG_LONG( D2 ) - LONG_LONG( D1 ) ), DS ); end if;
    if R < 1 then R := 1; end if;
    return SHORT( R );
  end ECHELLE;
begin
  PT.H := ECHELLE( PT.H, SRC_RECT.TOP_LEFT.H, SRC_RECT.BOT_RIGHT.H, DST_RECT.TOP_LEFT.H, DST_RECT.BOT_RIGHT.H );
  PT.V := ECHELLE( PT.V, SRC_RECT.TOP_LEFT.V, SRC_RECT.BOT_RIGHT.V, DST_RECT.TOP_LEFT.V, DST_RECT.BOT_RIGHT.V );
end;
```

```ada
procedure MAP_PT ( PT :in out POINT; SRC_RECT, DST_RECT : RECT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. LE POINT, DE LA SOURCE REPORTE
begin                                                        --| SUR LA DESTINATION (PROPORTION)
  PT.H := PROPORTION( PT.H, SRC_RECT.TOP_LEFT.H, SRC_RECT.BOT_RIGHT.H, DST_RECT.TOP_LEFT.H, DST_RECT.BOT_RIGHT.H );
  PT.V := PROPORTION( PT.V, SRC_RECT.TOP_LEFT.V, SRC_RECT.BOT_RIGHT.V, DST_RECT.TOP_LEFT.V, DST_RECT.BOT_RIGHT.V );
end;
```

```ada
procedure MAP_RECT ( R :in out RECT; SRC_RECT, DST_RECT : RECT) is  --| LOT 6D : C'ETAIT UN BOUCHON. SES DEUX COINS
begin
  MAP_PT( R.TOP_LEFT, SRC_RECT, DST_RECT );
  MAP_PT( R.BOT_RIGHT, SRC_RECT, DST_RECT );
end;
```

```ada
procedure MAP_RGN ( RGN :in out RGN_HDL; SRC_RECT, DST_RECT : RECT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. CHAQUE POINT D'INVERSION REPORTE
  C                             : COLLECTEUR;                --| (INSIDE MACINTOSH : MAP_PT SUR TOUS LES POINTS DE LA REGION),
  E                             : RECT;                      --| PUIS LA REGION REFAITE : DES POINTS CONFONDUS S'ANNULENT
  Q                             : POINT;
begin
  if RGNS."="( RGN, null ) or else EMPTY_RGN( RGN ) then return; end if;
  if RGN.all.all.T'LENGTH = 0 then                           --| UN RECTANGLE (SANS DONNEES) : SES COINS REPORTES, REMIS A
    E := RGN.all.all.E; MAP_RECT( E, SRC_RECT, DST_RECT );   --| L'ENDROIT (UNE DESTINATION RETOURNEE EST UN MIROIR)
    if E.TOP_LEFT.H > E.BOT_RIGHT.H then Q.H := E.TOP_LEFT.H; E.TOP_LEFT.H := E.BOT_RIGHT.H; E.BOT_RIGHT.H := Q.H; end if;
    if E.TOP_LEFT.V > E.BOT_RIGHT.V then Q.V := E.TOP_LEFT.V; E.TOP_LEFT.V := E.BOT_RIGHT.V; E.BOT_RIGHT.V := Q.V; end if;
    RECT_RGN( RGN, E );
    return;
  end if;
  DEVELOPPE_EN_POINTS( RGN, C );
  for K in C.all.all.T'FIRST .. C.all.all.E loop
    Q := DECOMPOSE( C.all.all.T( K ) ); MAP_PT( Q, SRC_RECT, DST_RECT ); C.all.all.T( K ) := COMPOSE( Q );
  end loop;
  REGION_DU_COLLECTEUR( C, RGN );
end;
```

```ada
procedure MAP_POLY ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT : RECT ) is  --| LOT 6D : C'ETAIT UN BOUCHON. CHAQUE POINT ET LE CADRE
  Q                             : POINT;
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  for K in POLY.all.all.T'RANGE loop
    Q := POLY.all.all.T( K ); MAP_PT( Q, SRC_RECT, DST_RECT ); POLY.all.all.T( K ) := Q;
  end loop;
  MAP_RECT( POLY.all.all.E, SRC_RECT, DST_RECT );
end;
```

## 6d.5 `RANDOM` et `STUFF_HEX`

**`RANDOM`** rend un entier de −32 767 à 32 767 (Inside Macintosh). Le résultat dépend de la seule graine `randSeed`, que `InitGraf` met à 1. Le générateur est celui de Lehmer, qu'on prête à QuickDraw : la graine devient `graine × 16 807 modulo 2³¹ − 1`, et le résultat est son mot bas, signé ; −32 768 donne 0. La graine est une **globale de programme** (`RAND_SEED`, dans `GLOBALES.PROG_TASK_GLOBS`), comme `randSeed` est une globale de QuickDraw dans chaque application. Elle part de 1 dans les quatre agrégats qui créent les globales : noyau, Bureau, IDE, Segment Loader.

Sur le Macintosh, une application écrit `randSeed` (par exemple avec l'heure) pour ne pas tirer toujours la même suite. Ici, l'interface n'y donne pas accès : voir « Points à valider ».

**`STUFF_HEX`** écrit à l'adresse donnée les octets d'une chaîne de chiffres hexadécimaux, majuscules ou minuscules, deux chiffres par octet. Un dernier chiffre seul est ignoré. Un caractère qui n'est pas un chiffre hexadécimal lève `CONSTRAINT_ERROR`, avant toute écriture.

```ada
function RANDOM return SHORT is                              --| LOT 6D : C'ETAIT UN BOUCHON (0). LA GRAINE DU PROGRAMME (randSeed,
  G                             : constant APROG_TASK_GLOBS   := GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );  --| 1 AU DEPART) DEVIENT GRAINE * 16 807 MODULO 2**31 - 1
  S                             : LONG_LONG;                 --| (LEHMER) ; LE RESULTAT EST SON MOT BAS, SIGNE, -32 768 DONNANT
  BAS                           : LONG_LONG;                 --| 0 : DE -32 767 A 32 767 (INSIDE MACINTOSH)
begin
  S := ( LONG_LONG( G.all.RAND_SEED ) * 16_807 ) mod 2_147_483_647;
  G.all.RAND_SEED := LONG( S );
  BAS := S mod 65_536;
  if BAS >= 32_768 then BAS := BAS - 65_536; end if;
  if BAS = -32_768 then return 0; end if;
  return SHORT( BAS );
end;
```

```ada
procedure STUFF_HEX ( THING_PTR : PTR; S : STRING ) is       --| LOT 6D : C'ETAIT UN BOUCHON. LES PAIRES DE CHIFFRES
  N                             : constant NATURAL            := S'LENGTH / 2;  --| HEXADECIMAUX DE S, OCTET PAR OCTET, A L'ADRESSE DONNEE (UN
  function CHIFFRE ( C :CHARACTER ) return NATURAL is        --| DERNIER CHIFFRE SEUL EST IGNORE). UN CARACTERE QUI N'EST PAS
  begin                                                      --| UN CHIFFRE HEXADECIMAL LEVE CONSTRAINT_ERROR, AVANT TOUTE
    case C is                                                --| ECRITURE
      when '0' .. '9' => return CHARACTER'POS( C ) - CHARACTER'POS( '0' );
      when 'A' .. 'F' => return CHARACTER'POS( C ) - CHARACTER'POS( 'A' ) + 10;
      when 'a' .. 'f' => return CHARACTER'POS( C ) - CHARACTER'POS( 'a' ) + 10;
      when others     => raise CONSTRAINT_ERROR;
    end case;
  end CHIFFRE;
begin
  if N = 0 then return; end if;
  declare
    VALEURS                     : UBYTE_ARRAY( 0 .. N - 1 );
  begin
    for K in VALEURS'RANGE loop
      VALEURS( K ) := UBYTE( 16 * CHIFFRE( S( S'FIRST + 2 * K ) ) + CHIFFRE( S( S'FIRST + 2 * K + 1 ) ) );
    end loop;
    declare
      DEST                      : UBYTE_ARRAY( 0 .. N - 1 );
      for DEST use at THING_PTR;
    begin
      DEST := VALEURS;
    end;
  end;
end;
```

La globale, puis l'un des quatre agrégats (les trois autres sont pareils, dans `kalinda-segment_loader-impl.adb`, `finder_code.adb` et `ide_code.adb`) :

`src/hide/globales.ads`, ligne 83 après le lot 6c. **Ancre :** `THE_PORT : DRAW.GRAF_PORT := null;`

Bloc à remplacer :
```ada
                                THE_PORT          : DRAW.GRAF_PORT    := null;  --| PORT GRAPHIQUE COURANT DU PROGRAMME
```
Bloc à insérer :
```ada
                                THE_PORT          : DRAW.GRAF_PORT    := null;  --| PORT GRAPHIQUE COURANT DU PROGRAMME
                                RAND_SEED         : LONG              := 1;  --| LOT 6D : GRAINE DE RANDOM (randSeed), 1 COMME APRES INIT_GRAF
```

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 26 après le lot 6c. **Ancre :** `THE_PORT => null,`

Bloc à remplacer :
```ada
                                        THE_PORT  => null,   --| PORT GRAPHIQUE COURANT DU PROGRAMME
```
Bloc à insérer :
```ada
                                        THE_PORT  => null,   --| PORT GRAPHIQUE COURANT DU PROGRAMME
                                        RAND_SEED => 1,      --| LOT 6D : GRAINE DE RANDOM
```


## 6d.6 Ce qui n'a pas changé

Le tracé reste celui du lot 6c : tout va à l'écran (le plan en mémoire est pour le lot 6e), et le motif est aligné sur l'écran.

## 6d.7 Le banc `essai_trace`, étendu

Le banc du lot 6c (`scripts/essai_trace.sh`) tire maintenant 18 sortes d'opérations au lieu de 12. Les six nouvelles :

- **les polygones** : de 3 à 7 points, parfois très loin de l'écran (jusqu'à −2 000 et 2 500), enregistrés par `LINE_TO` et `LINE`, avec parfois un `MOVE_TO` au milieu et parfois un retour au départ. Le banc vérifie les points enregistrés et le cadre. Il applique parfois `OFFSET_POLY` ou `MAP_POLY`, vérifie de nouveau, puis tire l'un des cinq verbes ; à la fin, `KILL_POLY` ;
- **les régions de lignes obliques** : un polygone fermé, enregistré pendant `OPEN_RGN` par `LINE_TO`, par `LINE` ou par `FRAME_POLY`. Il est parfois accompagné d'un cadre de rectangle, qui doit entrer en OU exclusif, ou d'un cadre d'arc et de peintures, qui ne doivent rien ajouter ;
- **les arcs** : les cinq verbes, avec des angles quelconques, des multiples de 45° ou de 180°, une étendue nulle, sur des rectangles quelconques, sur des carrés (les rayons passent alors par des centres de pixels) ou sur des rectangles qui débordent largement de l'écran ;
- **`PT_TO_ANGLE`** : vingt points au hasard, puis les neuf points remarquables d'un rectangle (milieux et coins : 0, 45, 90… 315 ; le centre : 0) ;
- **les reports** : `MAP_PT`, `SCALE_PT`, `MAP_RECT`, puis `MAP_RGN` d'une région tirée au hasard, avec des destinations parfois retournées et des sources parfois sans largeur ;
- **`RANDOM` et `STUFF_HEX`** : la suite de `RANDOM`, comparée au générateur du banc, d'une opération et d'une graine à l'autre ; `STUFF_HEX` dans une table gardée, avec des chiffres des deux casses, des longueurs impaires et parfois un caractère interdit.

**Le modèle, indépendant de `DRAW`.**
- **Le polygone**, pixel par pixel : le pixel est dedans si un nombre impair d'arêtes passent à gauche de son centre, ou dessus. `DRAW`, lui, construit les escaliers et les points d'inversion.
- **L'arc** : le banc calcule sa propre table des sinus (série de Taylor), puis classe le centre de chaque pixel dans un secteur d'un degré. Il prend d'abord le quadrant du point, puis compte les rayons que le point a passés. `DRAW`, lui, construit des intervalles par ligne, et un complémentaire au-delà d'un demi-tour.
- **`MAP_RGN`** : le banc lit lui-même les points d'inversion de la région, les reporte, puis compte, pour chaque pixel, la parité des points en haut à gauche.

**Les résultats.**

| | Lot 6d |
|---|---|
| Graines | 12 sur 12, puis 3 sur 3 après les derniers ajouts au banc |
| Opérations | 7 200, de 18 sortes (environ 400 de chaque) |
| Pixels relus | 46 millions |

Le banc des régions du lot 6b passe toujours (20 graines de 2 000 opérations).

**La sensibilité.** Le code de `DRAW` a été faussé d'une façon à la fois, et le banc rejoué sur deux ou trois graines courtes :

| Mutation | Vue par le banc |
|---|---|
| L'escalier arrondi par défaut au lieu de par excès | oui, dès les opérations 8 et 11 (régions de lignes) |
| L'arête de fermeture du polygone oubliée | oui (`FILL_POLY`, opérations 69 et 85) |
| `MAP_PT` tronque au lieu de prendre la partie entière | oui (opérations 2 et 19) |
| `RANDOM` multiplie par 16 805 | oui, au premier appel |
| `STUFF_HEX` inverse les deux chiffres d'un octet | oui |
| Le rayon de fin d'un secteur en fait partie | oui (`PT_TO_ANGLE`, dans les trois graines) |
| Un pixel de moins par ligne de secteur | d'abord dans une graine sur trois seulement ; après le renforcement des arcs, dans les deux graines qui y sont arrivées |
| Le rayon de début compte aussi la demi-droite opposée | sans effet : le test du rayon de fin exclut déjà ces points (mutation équivalente) |
| Le sinus de 45° faussé d'une unité | sans effet : sinus et cosinus de 45° lisent la même case, la diagonale reste exacte (mutation équivalente) |

La mutation de l'intervalle a montré que les arcs étaient peu éprouvés. La zone devient souvent presque blanche, si bien qu'effacer ou peindre en blanc ne change rien. Et les rayons ne passent par des centres de pixels que sur des carrés, avec des angles multiples de 45°. Le banc tire donc maintenant des carrés et ces angles une fois sur trois, et l'inversion, qui change toujours les pixels, une fois sur deux.

Pendant ces essais, le banc a trouvé un vrai défaut : `MAP_RGN` d'une région rectangulaire vers une destination retournée donnait une région vide. Il est corrigé (6d.4).

**La couverture** (gcov, 4 graines de 300 opérations) : toutes les lignes des routines nouvelles ou réécrites sont exécutées, dans `draw_rgns`, `std_procs` et l'implémentation. Il manque deux gardes : la région de plus de 16 383 points, et le dernier `RETURN 0` d'`ANGLE_DU_POINT`, qu'on n'atteint pas (les 360 secteurs couvrent le plan). Deux cas ont été ajoutés au banc après une première mesure : des arêtes à gauche de l'abscisse 0 (le plafond d'un quotient négatif) et `CLOSE_RGN` sans région ouverte.

## 6d.8 Régression

`tout.sh` sur le système du lot 6d :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`), une de chaque.

Les 347 captures des scénarios ont été comparées pixel à pixel à celles du lot 6c : 41 diffèrent, et seulement par l'heure de l'Horloge, les dates des fenêtres d'information et le clignotement du point d'insertion. Les régions de rectangles et de lignes droites du Bureau sont donc inchangées, comme le veut la règle des arêtes (6d.1).

La démonstration `demo6d` (dans les outils, hors dépôt) dessine les formes de la planche. Elle affiche aussi `PT_TO_ANGLE` du coin haut droit d'un rectangle de 300 × 100, soit 45, et les deux premiers `RANDOM` d'un programme : 16 807 et 15 089.

## Restes, pour les lots suivants

- **6e** : les transferts de bits ; le tracé dans un plan en mémoire (tout va à l'écran) ; `SCROLL_RECT` (le test inversé sur la région visible, l'effacement dans le mode de la plume).
- **6f** : `MOVE_PORT_TO` change le `PORT_RECT` au lieu du cadre du plan.
- Le motif est aligné sur l'écran, et non sur le plan du port.
- Une région enregistrée (`OPEN_RGN`) a au plus 16 383 points d'inversion : une grande forme oblique enregistrée sans bande peut lever `STORAGE_ERROR`. Le Macintosh limite aussi les régions, à 32 Ko.
- `EQUAL_RECT` manque toujours dans l'interface.

## Points à valider

1. **La règle des pixels** des polygones et des régions de lignes (le centre du pixel, la règle « haut-gauche »), et celle des arcs (les angles rapportés au rectangle par une table, le secteur demi-ouvert, le pixel central réservé aux arcs de plus d'un demi-tour).
2. **`PT_TO_ANGLE`** tronque (l'angle du secteur `[a, a + 1[`). L'arrondi au plus proche est possible, mais les arcs et `PT_TO_ANGLE` ne parleraient plus des mêmes secteurs.
3. **`FRAME_POLY`** remet la plume à sa place, comme les cadres des autres formes. Le Macintosh la laisse peut-être au dernier point ; Inside Macintosh ne le dit pas.
4. **La graine de `RANDOM`** : une application ne peut pas encore la changer. Il faudrait une entrée d'interface (par exemple `SET_RAND_SEED` et `GET_RAND_SEED`), donc une table de `DRAW` plus longue et des applications reconstruites. On peut le faire avec `EQUAL_RECT`, en une seule fois.
