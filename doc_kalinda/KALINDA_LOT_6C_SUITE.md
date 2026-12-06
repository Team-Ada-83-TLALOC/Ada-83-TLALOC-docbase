# KALINDA — Lot 6c : revue de `DRAW` (2) — le tracé (suite)

Suite de `KALINDA_LOT_6C.md`. Mêmes conventions : numéros de ligne après le lot 6b, commentaires `--|` ramenés en colonne 61.

## 6c.5 Rectangles, ovales, rectangles arrondis, régions

`STD_RECT`, `STD_RRECT`, `STD_OVAL` et `STD_RGN` passent par le cœur commun. **Le cadre** est la forme moins la forme rentrée de la taille de la plume. Pour le rectangle arrondi rentré, les coins diminuent d'autant (deux fois la plume). Pour le rectangle, ce sont quatre côtés disjoints, chacun découpé : le OU exclusif n'inverse qu'une fois.

Avant, `FRAME_RECT` comparait la taille de la plume au rectangle **déjà découpé**. Un cadre dont on ne voyait qu'une partie devenait un rectangle plein.

Pendant `OPEN_RGN`, un cadre d'ovale, de rectangle arrondi ou de région ajoute sa forme à la région en construction, comme le fait le Macintosh. Le banc le vérifie.

Le bloc qui suit remplace `STD_LINE`, `STD_RECT`, `STD_RRECT` et `STD_OVAL`, de `procedure STD_LINE` (ligne 414 après le lot 6b) jusqu'à `end STD_OVAL;` (ligne 791). Il ajoute `TRACER_FORME`, commune à l'ovale et au rectangle arrondi :

```ada
procedure STD_LINE ( NEW_PT :POINT ) is                      --| LOT 6C : RECRITE
  THE_PORT                              : GRAF_PORT         := GET_PORT;
  PORT                          : GRAF_REC                    renames THE_PORT.all.all.O;  --| LE PORT EST VERROUILLE (LOT 6B)
  P0                            : constant POINT              := PORT.PN_STATE.PN_LOC;
  PW                            : constant SHORT              := PORT.PN_STATE.PN_SIZE.H;
  PH                            : constant SHORT              := PORT.PN_STATE.PN_SIZE.V;
  A, B                          : POINT;                     --| LES BOUTS, A EN HAUT (A GAUCHE SI LA LIGNE EST HORIZONTALE)
  H0, V0, DH, DV                : SHORT;
  C                             : RECT;
begin
  V0 := P0.V; H0 := P0.H;                                    --| LA REGION EN CONSTRUCTION : COMME AVANT
  if V0 > NEW_PT.V then V0 := NEW_PT.V; H0 := NEW_PT.H; DH := P0.H - NEW_PT.H; else DH := NEW_PT.H - P0.H; end if;
  DV := abs( NEW_PT.V - P0.V );
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) then SAVE_IN_RGN ( PORT, DH, DV, H0, V0, NEW_PT ); end if;
  if PORT.PN_VIS < 0 or PLUME_NULLE then PORT.PN_STATE.PN_LOC := NEW_PT; return; end if;

  if P0.V < NEW_PT.V or ( P0.V = NEW_PT.V and P0.H <= NEW_PT.H ) then A := P0; B := NEW_PT; else A := NEW_PT; B := P0; end if;
  if A.H <= B.H then C := ( ( V => A.V, H => A.H ), ( V => B.V + PH, H => B.H + PW ) );
  else C := ( ( V => A.V, H => B.H ), ( V => B.V + PH, H => A.H + PW ) ); end if;
  C := CADRE_DE_TRACE( C );                                  --| SEULES LES LIGNES VISIBLES SONT CONSTRUITES
  if EMPTY_RECT( C ) then PORT.PN_STATE.PN_LOC := NEW_PT; return; end if;

  declare
    VL1                         : SHORT                       := C.TOP_LEFT.V - PH + 1;  --| LES LIGNES DU SEGMENT QUI TOUCHENT LES LIGNES VISIBLES
    VL2                         : SHORT                       := C.BOT_RIGHT.V - 1;
  begin
    if VL1 < A.V then VL1 := A.V; end if;
    if VL2 > B.V then VL2 := B.V; end if;
    declare
      HMIN, HMAX                : TABLE_RANGEES( VL1 .. VL2 ) := ( others => 0 );  --| LES PIXELS DU SEGMENT SUR CHAQUE LIGNE : HMIN .. HMAX
      VU                        : array ( VL1 .. VL2 ) of BOOLEAN := ( others => FALSE );
      GA, DA                    : TABLE_RANGEES( C.TOP_LEFT.V .. C.BOT_RIGHT.V - 1 );
      X                         : SHORT                       := A.H;
      Y                         : SHORT                       := A.V;
      SX                        : SHORT                       := 1;
      DX                        : constant LONG               := abs( LONG( B.H ) - LONG( A.H ) );
      DY                        : constant LONG               := -( LONG( B.V ) - LONG( A.V ) );
      ERR, E2                   : LONG;
      LO, HI                    : SHORT;
      FORME                     : RGN_HDL;
    begin
      if B.H < A.H then SX := -1; end if;
      ERR := DX + DY;
      loop                                                   --| BRESENHAM
        if Y >= VL1 and Y <= VL2 then
          if not VU( Y ) then HMIN( Y ) := X; HMAX( Y ) := X; VU( Y ) := TRUE;
          elsif X < HMIN( Y ) then HMIN( Y ) := X;
          elsif X > HMAX( Y ) then HMAX( Y ) := X; end if;
        end if;
        exit when X = B.H and Y = B.V;
        E2 := 2 * ERR;
        if E2 >= DY then ERR := ERR + DY; X := X + SX; end if;
        if E2 <= DX then ERR := ERR + DX; Y := Y + 1; end if;
      end loop;
      for R in GA'RANGE loop                                 --| LA LIGNE R : LA PLUME POSEE SUR LES PIXELS DES
        GA( R ) := SHORT'LAST; DA( R ) := SHORT'FIRST;       --| LIGNES R - PH + 1 .. R
        LO := R - PH + 1; if LO < VL1 then LO := VL1; end if;
        HI := R; if HI > VL2 then HI := VL2; end if;
        for VV in LO .. HI loop
          if VU( VV ) then
            if HMIN( VV ) < GA( R ) then GA( R ) := HMIN( VV ); end if;
            if HMAX( VV ) + PW > DA( R ) then DA( R ) := HMAX( VV ) + PW; end if;
          end if;
        end loop;
        if DA( R ) <= GA( R ) then GA( R ) := 0; DA( R ) := 0; end if;
      end loop;
      FORME := NEW_RGN;
      REGION_DE_RANGEES( FORME, GA, DA );
      TRACER_RGN( FORME, PORT.PN_STATE.PN_PAT, PORT.PN_STATE.PN_MODE );
      DISPOSE_RGN( FORME );
    end;
  end;
  PORT.PN_STATE.PN_LOC := NEW_PT;
end       STD_LINE;  ---------------------------------------------------------------------------------------------------


procedure STD_RECT ( VERB :GRAF_VERB; R :RECT ) is           --| LOT 6C : RECRITE
  THE_PORT                              : GRAF_PORT         := GET_PORT;
  PORT                                  : GRAF_REC          renames THE_PORT.all.all.O;
  MO                                    : PATTERN;
  MODE                          : TRANSFER_MODE;
  I                             : RECT;
begin
  if EMPTY_RECT( R ) then  return; end if;
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then  --| LOT 6B : IL Y A UNE SAUVEGARDE DE REGION, ET C'EST UN CADRE
    AJOUTE_SEGMENT( R.TOP_LEFT, ( V => R.TOP_LEFT.V, H => R.BOT_RIGHT.H ) );
    AJOUTE_SEGMENT( ( V => R.BOT_RIGHT.V, H => R.TOP_LEFT.H ), R.BOT_RIGHT );
  end if;
  if PORT.PN_VIS < 0 then return; end if;                    --| LA PLUME N'EST PAS VISIBLE, TERMINER
  CHOISIR( VERB, MO, MODE );
  if VERB /= VFRAME then TRACER_RECT( R, MO, MODE ); return; end if;
  if PLUME_NULLE then return; end if;
  I := R; INSET_RECT( I, PORT.PN_STATE.PN_SIZE );            --| L'INTERIEUR DU CADRE
  if EMPTY_RECT( I ) then TRACER_RECT( R, MO, MODE ); return; end if;  --| LA PLUME REMPLIT TOUT
  TRACER_RECT( ( R.TOP_LEFT, ( V => I.TOP_LEFT.V, H => R.BOT_RIGHT.H ) ), MO, MODE );  --| QUATRE COTES DISJOINTS : HAUT, BAS,
  TRACER_RECT( ( ( V => I.BOT_RIGHT.V, H => R.TOP_LEFT.H ), R.BOT_RIGHT ), MO, MODE );  --| GAUCHE, DROITE (L'OU EXCLUSIF N'INVERSE
  TRACER_RECT( ( ( V => I.TOP_LEFT.V, H => R.TOP_LEFT.H ), ( V => I.BOT_RIGHT.V, H => I.TOP_LEFT.H ) ), MO, MODE );  --| QU'UNE FOIS)
  TRACER_RECT( ( ( V => I.TOP_LEFT.V, H => I.BOT_RIGHT.H ), ( V => I.BOT_RIGHT.V, H => R.BOT_RIGHT.H ) ), MO, MODE );
end       STD_RECT;
  --------------------------------------------------------------------------------------------------------------

  procedure TRACER_FORME        ( VERB :GRAF_VERB; R :RECT; OVALE_SEUL :BOOLEAN; OW, OH :SHORT ) is  --| LOT 6C : L'OVALE OU LE RECTANGLE ARRONDI
    THE_PORT                    : GRAF_PORT                   := GET_PORT;
    PORT                        : GRAF_REC                    renames THE_PORT.all.all.O;
    PW                          : constant SHORT              := PORT.PN_STATE.PN_SIZE.H;
    PH                          : constant SHORT              := PORT.PN_STATE.PN_SIZE.V;
    MO                          : PATTERN;
    MODE                        : TRANSFER_MODE;
    C, INT                      : RECT;
    FORME, DEDANS               : RGN_HDL;
    procedure CONSTRUIRE ( Q :RECT; L, H :SHORT; X :in out RGN_HDL; VMIN, VMAX :SHORT ) is
    begin
      if OVALE_SEUL then OVALE( Q, X, VMIN, VMAX ); else RECT_ARRONDI( Q, L, H, X, VMIN, VMAX ); end if;
    end CONSTRUIRE;
  begin
    if EMPTY_RECT( R ) then return; end if;
    if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then  --| SA FORME VA A LA REGION EN CONSTRUCTION
      FORME := NEW_RGN; CONSTRUIRE( R, OW, OH, FORME, SHORT'FIRST, SHORT'LAST );
      AJOUTE_REGION( FORME ); DISPOSE_RGN( FORME );
    end if;
    if PORT.PN_VIS < 0 then return; end if;
    if VERB = VFRAME and PLUME_NULLE then return; end if;
    CHOISIR( VERB, MO, MODE );
    C := CADRE_DE_TRACE( R );
    if EMPTY_RECT( C ) then return; end if;
    FORME := NEW_RGN; CONSTRUIRE( R, OW, OH, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );  --| SEULES LES LIGNES VISIBLES
    if VERB = VFRAME then
      INT := R; INSET_RECT( INT, PORT.PN_STATE.PN_SIZE );
      if not EMPTY_RECT( INT ) then                          --| MOINS LA FORME RENTREE DE LA PLUME (COINS
        DEDANS := NEW_RGN; CONSTRUIRE( INT, OW - 2 * PW, OH - 2 * PH, DEDANS, C.TOP_LEFT.V, C.BOT_RIGHT.V );  --| DIMINUES D'AUTANT)
        DIFF_RGN( FORME, DEDANS, FORME ); DISPOSE_RGN( DEDANS );
      end if;
    end if;
    TRACER_RGN( FORME, MO, MODE );
    DISPOSE_RGN( FORME );
  end TRACER_FORME;

  ---------
          procedure                               STD_RRECT                               ( VERB    :GRAF_VERB; R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin
  TRACER_FORME( VERB, R, FALSE, OVAL_WIDTH, OVAL_HEIGHT );   --| LOT 6C : C'ETAIT UN BOUCHON
end       STD_RRECT;
  --------------------------------------------------------------------------------------------------------------

  --------
          procedure                               STD_OVAL                                ( VERB    :GRAF_VERB; R :RECT ) is
begin
  TRACER_FORME( VERB, R, TRUE, 0, 0 );                       --| LOT 6C : C'ETAIT UNE EBAUCHE QUI NE TRACAIT RIEN
end       STD_OVAL;
```

`STD_RGN` est remplacée de `procedure STD_RGN` (ligne 815) à `end STD_RGN;` (ligne 896) :

```ada
procedure STD_RGN ( VERB :GRAF_VERB; RGN :RGN_HDL ) is       --| LOT 6C : RECRITE
  THE_PORT                    : GRAF_PORT                   := GET_PORT;
  PORT                        : GRAF_REC                    renames THE_PORT.all.all.O;
  MO                          : PATTERN;
  MODE                          : TRANSFER_MODE;
  F                             : RGN_HDL;
begin
  if EMPTY_RGN( RGN ) then  return; end if;
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then AJOUTE_REGION( RGN ); end if;  --| LA REGION VA A LA REGION EN CONSTRUCTION
  if PORT.PN_VIS < 0 then return; end if;                    --| LA PLUME N'EST PAS VISIBLE, TERMINER
  CHOISIR( VERB, MO, MODE );
  if VERB /= VFRAME then TRACER_RGN( RGN, MO, MODE ); return; end if;
  if PLUME_NULLE then return; end if;
  F := NEW_RGN; COPY_RGN( RGN, F );                          --| LE CADRE : LA REGION MOINS LA REGION
  INSET_RGN( F, PORT.PN_STATE.PN_SIZE );                     --| RENTREE DE LA PLUME
  DIFF_RGN( RGN, F, F );
  TRACER_RGN( F, MO, MODE );
  DISPOSE_RGN( F );
end       STD_RGN;
```

**La taille des coins** du rectangle arrondi suit maintenant jusqu'à `STD_RRECT`. Elle était perdue dans `FRAME_ROUND_RECT` et ses sœurs :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 403 après le lot 6b. **Ancre :** `procedure STD_RRECT ( VERB :GRAF_VERB; R :RECT );`

Bloc à remplacer :
```ada
    procedure STD_RRECT                 ( VERB :GRAF_VERB; R :RECT );
```
Bloc à insérer :
```ada
    procedure STD_RRECT         ( VERB :GRAF_VERB; R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );  --| LOT 6C : LA TAILLE DES COINS
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1187 après le lot 6b. **Ancre :** `STD_PROCS.STD_RRECT( VFRAME, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_RRECT( VFRAME, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_RRECT( VFRAME, R, OVAL_WIDTH, OVAL_HEIGHT );  --| LOT 6C : LA TAILLE DES COINS SUIT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1193 après le lot 6b. **Ancre :** `STD_PROCS.STD_RRECT( VPAINT, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_RRECT( VPAINT, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_RRECT( VPAINT, R, OVAL_WIDTH, OVAL_HEIGHT );  --| LOT 6C : LA TAILLE DES COINS SUIT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1199 après le lot 6b. **Ancre :** `STD_PROCS.STD_RRECT( VERASE, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_RRECT( VERASE, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_RRECT( VERASE, R, OVAL_WIDTH, OVAL_HEIGHT );  --| LOT 6C : LA TAILLE DES COINS SUIT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1205 après le lot 6b. **Ancre :** `STD_PROCS.STD_RRECT( VINVERT, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_RRECT( VINVERT, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_RRECT( VINVERT, R, OVAL_WIDTH, OVAL_HEIGHT );  --| LOT 6C : LA TAILLE DES COINS SUIT
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1213 après le lot 6b. **Ancre :** `STD_PROCS.STD_RRECT( VFILL, R );`

Bloc à remplacer :
```ada
  STD_PROCS.STD_RRECT( VFILL, R );
```
Bloc à insérer :
```ada
  STD_PROCS.STD_RRECT( VFILL, R, OVAL_WIDTH, OVAL_HEIGHT );  --| LOT 6C : LA TAILLE DES COINS SUIT
```


## 6c.6 Le pilote vidéo

Dans `SERV_WRITE_PAT_LINES`, le mode `NOT_SRC_BIC` lisait le motif en `P( IL, IK )`, sans le modulo 8. Hors du premier carré de 8 × 8 de l'écran, c'était un `CONSTRAINT_ERROR`, rattrapé par le serveur et transmis à l'appelant.

`src/hide/video_drvr.adb`, ligne 452 après le lot 6b. **Ancre :** `if not P( IL, IK ) then PIX_BLANC; else INC_X; end if;`

Bloc à remplacer :
```ada
        if not P( IL, IK ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI NON SRC
```
Bloc à insérer :
```ada
          if not P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI NON SRC (LOT 6C : LE MODULO 8 MANQUAIT)
```


## 6c.7 Ce qui reste de l'ancien tracé

Le motif reste aligné sur l'écran (`MOTIF( V mod 8, H mod 8 )` en coordonnées de l'écran), comme le faisait le pilote. Un motif ne bouge donc pas avec l'origine du port. Sur le Macintosh, il est aligné sur le plan du port.

**Tout tracé va à l'écran**, quel que soit le plan du port : `REMPLIR_RECT` et `REMPLIR_RGN` écrivent par le pilote vidéo, en retranchant le coin du plan. Un plan en mémoire peut être lu (`GET_PIXEL`), mais pas encore dessiné. C'est l'objet du lot 6e, avec `COPY_BITS`.

## 6c.8 Le banc `essai_trace`

`scripts/essai_trace.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]` construit `src/essais/essai_trace.adb` avec les sources de la cible X11 et le joue sous Xvfb. Par défaut, il joue 10 graines de 1000 opérations, en une vingtaine de minutes ; le code de sortie est 0 si aucune n'échoue. Comme pour le banc des régions, les paramètres passent par le fichier `ESSAI_TRACE.PARAM`, et le script arrête le programme après son bilan.

**Le modèle.** Le banc ouvre un port sur tout l'écran et cache le curseur. Il trace dans une zone de 160 × 120 pixels, et garde le modèle d'une aire de 208 × 168 pixels qui l'entoure. La découpe reste toujours dans la zone : le tour de l'aire, lu au départ, ne doit jamais changer. La visibilité peut, elle, déborder.

Les formes du modèle sont calculées indépendamment de `DRAW` :
- **le rectangle** : `L <= H < R`, `T <= V < B` ;
- **l'ovale** : le test du centre, pixel par pixel ;
- **le rectangle arrondi** : les bouts des lignes de l'ovale des coins, cherchés pixel par pixel, puis la promenade ;
- **la région** : sa grille. Elle est construite par union, OU exclusif et différence de rectangles, dont le lot 6b a établi la justesse ;
- **la ligne** : Bresenham et la plume ;
- **le cadre** : la forme moins la forme rentrée. Pour une région, l'érosion des lignes puis des colonnes.

Chaque pixel touché reçoit `MODE( ancien, MOTIF( V mod 8, H mod 8 ) )`, s'il est dans la découpe et dans la visibilité.

**Les opérations** :
- les cinq verbes sur les quatre formes (avec parfois un rectangle vide) ;
- des lignes, par `LINE_TO` ou `LINE`, parfois une suite de lignes ;
- la plume : taille de 0 à 5, mode parmi les huit, motif noir, blanc, gris, gris clair ou quelconque, pour la plume, le fond et le remplissage ;
- la découpe : un rectangle de la zone, ou une région quelconque de la zone (`CLIP_RECT`, `SET_CLIP`) ;
- la visibilité : tout l'écran, ou une région quelconque qui peut déborder de la zone ;
- la plume cachée : `HIDE_PEN`, tracés, `SHOW_PEN` ; rien ne doit changer ;
- de un à trois cadres (rectangle, ovale, rectangle arrondi, région) pendant `OPEN_RGN` ; la région fermée doit être le OU exclusif des formes ;
- un ovale qui déborde largement de l'écran (jusqu'à −500 et 1500).

Au début de chaque graine, `GET_PIXEL` est aussi vérifié sur un plan en mémoire.

**Le contrôle.** Après chaque tracé, le banc relit tout le rectangle de la forme, élargi d'un pixel, puis 150 pixels pris au hasard dans l'aire. De temps en temps, et à la fin de chaque graine, il relit toute l'aire.

**La sensibilité.** Le banc a été vérifié en faussant l'ovale de `DRAW` d'un pixel : les trois graines jouées échouent dès leurs premières opérations.

**Les résultats.**

| | Lot 6b (+ `GET_PIXEL`) | Lot 6c |
|---|---|---|
| Graines | 30 jouées, toutes en échec | 12 sur 12 |
| Opérations | — | 7 200 |
| Pixels relus | — | 42 millions |

Sur le lot 6b, les 20 premiers échecs affichés se répartissent ainsi :
- 9 ovales et rectangles arrondis qui ne sont pas tracés ;
- 8 régions construites pendant `OPEN_RGN` sans leurs cadres d'ovale, de rectangle arrondi ou de région ;
- 3 lignes fausses, et un `CONSTRAINT_ERROR` dans `LINE_TO`.

**La couverture** (gcov, 4 graines de 300 opérations) : toutes les lignes des routines nouvelles ou réécrites sont exécutées, dans `draw_rgns` comme dans `std_procs`, et les huit modes du pilote aussi. Les deux enveloppes `UNPROTECTED_FILL_RECT` et `UNPROTECTED_FILL_RGN` ne sont pas exécutées : elles ne servent plus qu'à `SCROLL_RECT`.

Le banc des régions du lot 6b passe toujours (20 graines de 2000 opérations).

## 6c.9 Régression

`tout.sh` sur le système du lot 6c :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`), une de chaque, comme au lot 6b.

**Les captures ont été comparées pixel à pixel à celles de la régression du lot 6b** : 347 captures. 305 sont identiques. Les 42 autres ne diffèrent que par l'heure de l'Horloge, les dates des fenêtres d'information et le clignotement du point d'insertion. Le nouveau tracé des rectangles, des régions et des lignes redonne donc exactement les écrans d'avant : menus, fenêtres, icônes, barres de défilement, boutons, dialogues.

Les cases d'option (`RADIO_BUTTON`) du gestionnaire des contrôles sont tracées par `FRAME_OVAL` et `FILL_OVAL`, qui ne traçaient rien avant ce lot. Aucun scénario n'en montre.

## Restes, pour les lots suivants

- **6d** : les arcs et `PT_TO_ANGLE` ; les lignes obliques dans une région (`SAVE_IN_RGN` calcule encore en `FIXED`) ; les polygones.
- **6e** : le tracé dans un plan en mémoire (tout va à l'écran) ; dans `SCROLL_RECT`, le test qui décide de déplacer la région visible est inversé (`if EMPTY_RGN(...) then` déplace quand elle est vide), et l'effacement prend le mode de la plume au lieu de la copie.
- **6f** : `MOVE_PORT_TO` change le `PORT_RECT` au lieu du cadre du plan.
- Le motif est aligné sur l'écran, et non sur le plan du port.
- Les ovales plus grands que 32 767 pixels ne sont pas pris en charge (les coordonnées sont des `SHORT`).
- `EQUAL_RECT` (`EqualRect`) manque toujours dans l'interface : l'ajouter changerait la table de `DRAW`.
