# KALINDA — Lot 6o : la partie récrite de `CONTROLS` (1/2)

Suite de `KALINDA_LOT_6O.md` (6o.4). `src/impl_sys/kalinda-controls-impl.adb` tel qu'il est après le lot 6o : le type `THUMBCONSTRAINTS`, la géométrie de la barre et la définition standard. Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier ils sont en colonne 121.

## Le type, les constantes et la géométrie de la barre

Ce morceau remplace les lignes 243 à 299 de ton commit `3980ae5` (du type `THUMBCONSTRAINTS` aux deux lignes vides qui suivent `RECT_CURSEUR`). Les fonctions de géométrie prennent maintenant un cadre ou une copie de la fiche, jamais un renommage ; `LONGUEUR` est nouvelle.

```ada
  type THUMBCONSTRAINTS       is record
                                LIMIT, SLOP         : RECT;
                                AXIS                : WINDOWS.CONSTRAINT;
                              end record;

  use CTRLS;

  COTE_CASE                   : constant SHORT    := 12;     --| COTE DE LA CASE A COCHER ET DU ROND
  RETRAIT_TITRE               : constant SHORT    := 16;     --| DU BORD GAUCHE AU TITRE D'UNE CASE OU D'UN ROND
  ABANDON                     : constant POINT    := ( H => -32768, V => -32768 );  --| CE QUE REND DRAG_GRAY_RGN HORS DU CADRE SLOP


--|-------------------------------------------------------------------------------------------------
--|       LOT 6O. LA FICHE D'UN CONTROLE EST UN BLOC RELOGEABLE : UNE ALLOCATION (NEW_RGN, GET_CLIP, UNE REGION QUI GRANDIT,
--|       UNE POLICE CHARGEE ...) PEUT LA DEPLACER. AUCUNE ROUTINE NE GARDE DONC UN RENOMMAGE DE LA FICHE A TRAVERS UN APPEL :
--|       CE QUI EST LU L'EST DANS UNE COPIE (K), PRISE AVANT ; CE QUI EST ECRIT L'EST PAR C.all.all.O, APRES.
--|-------------------------------------------------------------------------------------------------

--|-------------------------------------------------------------------------------------------------
--|       GEOMETRIE DE LA BARRE DE DEFILEMENT STANDARD, COMMUNE AU TRACE, AU TEST, AU CALCUL DES REGIONS ET AU TIRAGE DU
--|       CURSEUR. LE CURSEUR EST UN CARRE DE SCROLLER_WIDTH DONT LES TRAITS DE BORD SE CONFONDENT AVEC CEUX DE LA BARRE ET
--|       DES FLECHES.
--|-------------------------------------------------------------------------------------------------

--|       FUNCTION VERTICALE
function VERTICALE ( B :RECT ) return BOOLEAN is
begin
  return B.BOT_RIGHT.V - B.TOP_LEFT.V > B.BOT_RIGHT.H - B.TOP_LEFT.H;
end VERTICALE;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION LONGUEUR
function LONGUEUR ( B :RECT ) return SHORT is                --| DANS LE SENS DE LA BARRE
begin
  if VERTICALE( B ) then return B.BOT_RIGHT.V - B.TOP_LEFT.V; end if;
  return B.BOT_RIGHT.H - B.TOP_LEFT.H;
end LONGUEUR;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION COURSE
function COURSE ( B :RECT ) return SHORT is                  --| PIXELS DONT LE CURSEUR PEUT SE DEPLACER :
  D : SHORT := LONGUEUR( B ) - 3*SCROLLER_WIDTH + 2;         --| DEUX FLECHES ET LE CURSEUR, QUI PARTAGENT
begin                                                        --| DEUX TRAITS
  if D < 0 then D := 0; end if;
  return D;
end COURSE;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION POSITION_CURSEUR
function POSITION_CURSEUR ( K :CONTROL_REC ) return SHORT is  --| DECALAGE DU CURSEUR DANS SA COURSE, SELON
  AMPLITUDE : constant LONG := LONG( K.MAX ) - LONG( K.MIN );  --| LA VALEUR
begin
  if AMPLITUDE <= 0 then return 0; end if;                   --| PAS DE COURSE UTILE : LE CURSEUR EN TETE
  return SHORT( ( LONG( K.VAL ) - LONG( K.MIN ) ) * LONG( COURSE( K.BOUNDS ) ) / AMPLITUDE );
end POSITION_CURSEUR;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION VALEUR_EN
function VALEUR_EN ( K :CONTROL_REC; P :SHORT ) return SHORT is  --| VALEUR POUR UN DECALAGE DU CURSEUR (ARRONDI)
  D : constant LONG := LONG( COURSE( K.BOUNDS ) );
begin
  if D = 0 then return K.MIN; end if;
  return SHORT( LONG( K.MIN ) + ( LONG( P ) * ( LONG( K.MAX ) - LONG( K.MIN ) ) + D / 2 ) / D );
end VALEUR_EN;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION RECT_CURSEUR
function RECT_CURSEUR ( K :CONTROL_REC ) return RECT is      --| LE CURSEUR, EN COORDONNEES LOCALES DU PORT ;
  B : constant RECT := K.BOUNDS;                             --| SON TRAIT DE TETE, A LA POSITION 0, EST SUR
  P : SHORT;                                                 --| CELUI DE LA PREMIERE FLECHE
begin
  if VERTICALE( B ) then
    P := B.TOP_LEFT.V + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( K );
    return ( TOP_LEFT => ( H => B.TOP_LEFT.H, V => P ), BOT_RIGHT => ( H => B.BOT_RIGHT.H, V => P + SCROLLER_WIDTH ) );
  end if;
  P := B.TOP_LEFT.H + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( K );
  return ( TOP_LEFT => ( H => P, V => B.TOP_LEFT.V ), BOT_RIGHT => ( H => P + SCROLLER_WIDTH, V => B.BOT_RIGHT.V ) );
end RECT_CURSEUR;
```

Viennent ensuite, inchangés, les neuf appels de la définition (`CALL_INIT` à `CALL_ACTION`, lignes 300 à 384 de ton commit).

## La définition standard

Ce morceau et le document suivant remplacent les lignes 385 à 1358 de ton commit (de `STD_INIT_PROC` aux lignes vides qui précèdent le `begin` de l'élaboration).

Pour lire dans l'ordre : `STD_DRAW_PROC` (le port, le stylo, la découpe), qui appelle `TRACE_BARRE` (et `TRACE_FLECHE`) ou `TRACE_BOUTON` (et `TRACE_TITRE`) ; puis les autres messages, `STD_TEST_PROC`, `STD_CALC_PROC`, `STD_POSITION_PROC` et `STD_THUMB_PROC`.

```ada
--|       LA DEFINITION STANDARD : BOUTON, CASE A COCHER, ROND, BARRE DE DEFILEMENT
--|-------------------------------------------------------------------------------------------------

--|       PROCEDURE STD_INIT_PROC
procedure STD_INIT_PROC ( C :CONTROL ) is                    --| MESSAGE initCntl : RIEN. LE CURSEUR D'UNE
begin                                                        --| BARRE EST CALCULE QUAND IL LE FAUT
  null;                                                      --| (RECT_CURSEUR) : IL N'Y A PLUS DE REGION
end STD_INIT_PROC;                                           --| GARDEE DANS DATA
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_FINAL_PROC
procedure STD_FINAL_PROC ( C :CONTROL ) is                   --| MESSAGE dispCntl : RIEN A RENDRE
begin
  null;
end STD_FINAL_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_FLECHE
procedure TRACE_FLECHE ( K :CONTROL_REC; SECONDE :BOOLEAN ) is  --| UNE FLECHE DE LA BARRE, ALLUMEE SI ELLE EST
  VERT  : constant BOOLEAN := VERTICALE( K.BOUNDS );         --| LA PARTIE EN EXERGUE
  COTE  : constant POINT   := ( H => SCROLLER_WIDTH, V => SCROLLER_WIDTH );
  CARRE : constant RECT    := ( ( H => 0, V => 0 ), COTE );
  LOC   : POINT            := K.BOUNDS.TOP_LEFT;
  BITS  : ADDRESS;
begin
  if SECONDE then
    LOC := K.BOUNDS.BOT_RIGHT - COTE;
    if K.HILITE = DOWN_ARROW then
      if VERT then BITS := HILITED_DOWN_ARROW_BITS'ADDRESS; else BITS := HILITED_RIGHT_ARROW_BITS'ADDRESS; end if;
    else
      if VERT then BITS := DOWN_ARROW_BITS'ADDRESS; else BITS := RIGHT_ARROW_BITS'ADDRESS; end if;
    end if;
  else
    if K.HILITE = UP_ARROW then
      if VERT then BITS := HILITED_UP_ARROW_BITS'ADDRESS; else BITS := HILITED_LEFT_ARROW_BITS'ADDRESS; end if;
    else
      if VERT then BITS := UP_ARROW_BITS'ADDRESS; else BITS := LEFT_ARROW_BITS'ADDRESS; end if;
    end if;
  end if;
  COPY_BITS( SRC_BITS => ( BITS, 2, CARRE ), DST_BITS => GET_PORT.all.all.O.PORT_BITS,
             SRC_RECT => CARRE, DST_RECT => ( LOC, LOC + COTE ), MODE => SRC_COPY, MASK => null );
end TRACE_FLECHE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BARRE
procedure TRACE_BARRE ( K :CONTROL_REC; CP :CONTROL_PART ) is  --| LA BARRE, OU LA SEULE PARTIE CP : UNE
  B         : constant RECT := K.BOUNDS;                     --| FLECHE, OU LA GLISSIERE ET SON CURSEUR
  GLISSIERE : RECT          := B;                            --| (THUMB)
  T         : RECT;
begin
  if CP = PAGE_UP or CP = PAGE_DOWN then return; end if;     --| CES PARTIES NE S'ALLUMENT PAS
  if CP = UP_ARROW   then TRACE_FLECHE( K, FALSE ); return; end if;
  if CP = DOWN_ARROW then TRACE_FLECHE( K, TRUE );  return; end if;
  if VERTICALE( B ) then                                     --| LA GLISSIERE, TRAITS COMPRIS : ILS SE
    GLISSIERE.TOP_LEFT.V  := B.TOP_LEFT.V  + SCROLLER_WIDTH - 1;  --| CONFONDENT AVEC CEUX DES FLECHES
    GLISSIERE.BOT_RIGHT.V := B.BOT_RIGHT.V - SCROLLER_WIDTH + 1;
  else
    GLISSIERE.TOP_LEFT.H  := B.TOP_LEFT.H  + SCROLLER_WIDTH - 1;
    GLISSIERE.BOT_RIGHT.H := B.BOT_RIGHT.H - SCROLLER_WIDTH + 1;
  end if;
  if CP /= THUMB then
    TRACE_FLECHE( K, FALSE ); TRACE_FLECHE( K, TRUE );
    if LONGUEUR( GLISSIERE ) >= 2 then FRAME_RECT( GLISSIERE ); end if;
  end if;
  if LONGUEUR( GLISSIERE ) < 3 then return; end if;          --| BARRE TROP COURTE : PAS DE GLISSIERE
  INSET_RECT( GLISSIERE, ( H => 1, V => 1 ) );
  if K.HILITE = INACTIVE then                                --| BARRE INACTIVE : GLISSIERE BLANCHE, SANS
    FILL_RECT( GLISSIERE, PAT_WHITE );                       --| CURSEUR
  else
    FILL_RECT( GLISSIERE, PAT_LTGRAY );
    if LONGUEUR( B ) >= 3*SCROLLER_WIDTH - 2 then            --| LE CURSEUR, S'IL A SA PLACE
      T := RECT_CURSEUR( K );
      FILL_RECT( T, PAT_WHITE ); FRAME_RECT( T );
    end if;
  end if;
end TRACE_BARRE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_TITRE
procedure TRACE_TITRE ( K :CONTROL_REC; OU :RECT; CENTRE :BOOLEAN ) is  --| LE TITRE, DECOUPE PAR OU : CENTRE (BOUTON)
  PORT            : constant GRAF_PORT := GET_PORT;          --| OU A GAUCHE (CASE, ROND). EN POLICE DU
  T               : STR255;                                  --| SYSTEME, QUELLE QUE SOIT CELLE DU PORT,
  L               : NATURAL            := 0;                 --| QUI EST RENDUE (LA LARGEUR ETAIT MESUREE
  POLICE, TAILLE  : SHORT;                                   --| DANS LA POLICE DU PORT, LE TITRE TRACE DANS
  FACE            : STYLE;                                   --| CELLE DU SYSTEME, QUI RESTAIT AU PORT)
  MODE            : TRANSFER_MODE;
  LARGEUR, DEPART : SHORT;
  FI              : FONT_INFO;
  DECOUPE, RG     : RGN_HDL;
begin
  if STRS."="( K.TITLE, null ) or else OU.BOT_RIGHT.H <= OU.TOP_LEFT.H or else OU.BOT_RIGHT.V <= OU.TOP_LEFT.V then
    return;                                                  --| SANS TITRE (IL LEVAIT CONSTRAINT_ERROR), OU
  end if;                                                    --| SANS PLACE
  L := K.TITLE.all.all.E;                                    --| LE TITRE EST RECOPIE AVANT TOUTE ALLOCATION
  if L > 255 then L := 255; end if;
  if L = 0 then return; end if;
  T.S( 1 .. L ) := STRING( K.TITLE.all.all.T( 1 .. L ) );
  POLICE := PORT.all.all.O.TX_FONT; TAILLE := PORT.all.all.O.TX_SIZE;
  FACE   := PORT.all.all.O.TX_FACE; MODE   := PORT.all.all.O.TX_MODE;
  TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT ) ); TEXT_SIZE( 0 );
  TEXT_FACE( ( others => FALSE ) );                          TEXT_MODE( SRC_OR );
  LARGEUR := STRING_WIDTH( T.S( 1 .. L ) );
  FI      := GET_FONT_INFO;
  if CENTRE and LARGEUR < OU.BOT_RIGHT.H - OU.TOP_LEFT.H then
    DEPART := ( OU.TOP_LEFT.H + OU.BOT_RIGHT.H ) / 2 - LARGEUR / 2;
  else
    DEPART := OU.TOP_LEFT.H;                                 --| TROP LONG : DEPUIS LA GAUCHE, ET COUPE
  end if;
  DECOUPE := NEW_RGN; GET_CLIP( DECOUPE );
  RG := NEW_RGN; RECT_RGN( RG, OU ); SECT_RGN( RG, DECOUPE, RG ); SET_CLIP( RG ); DISPOSE_RGN( RG );
  MOVE_TO( ( H => DEPART, V => ( OU.TOP_LEFT.V + OU.BOT_RIGHT.V + FI.ASCENT - FI.DESCENT ) / 2 ) );
  DRAW_STRING( T.S( 1 .. L ) );
  SET_CLIP( DECOUPE ); DISPOSE_RGN( DECOUPE );
  TEXT_FONT( POLICE ); TEXT_SIZE( TAILLE ); TEXT_FACE( FACE ); TEXT_MODE( MODE );
end TRACE_TITRE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BOUTON
procedure TRACE_BOUTON ( K :CONTROL_REC ) is                 --| UN BOUTON, UNE CASE A COCHER OU UN ROND
  B     : constant RECT  := K.BOUNDS;
  UN    : constant POINT := ( H => 1, V => 1 );
  BOITE : constant RECT  := ( B.TOP_LEFT, B.TOP_LEFT + POINT'( H => COTE_CASE, V => COTE_CASE ) );
  R     : RECT;
begin
  ERASE_RECT( B );
  case K.VAR_CODE is
    when PUSH_BUTTON =>
      FRAME_RECT( B );
      R := B; INSET_RECT( R, ( H => 3, V => 3 ) );
      TRACE_TITRE( K, R, TRUE );
      if K.HILITE = BUTTON_OR_BOX then INVERT_RECT( B ); end if;  --| EN EXERGUE : INVERSE

    when CHECK_BOX =>
      FRAME_RECT( BOITE );
      if K.VAL /= 0 then                                     --| LA CROIX, DANS LE CADRE (ELLE EN DEPASSAIT
        MOVE_TO( BOITE.TOP_LEFT + UN );                      --| D'UN PIXEL)
        LINE_TO( BOITE.BOT_RIGHT - UN - UN );
        MOVE_TO( ( H => BOITE.BOT_RIGHT.H - 2, V => BOITE.TOP_LEFT.V + 1 ) );
        LINE_TO( ( H => BOITE.TOP_LEFT.H + 1,  V => BOITE.BOT_RIGHT.V - 2 ) );
      end if;
      if K.HILITE = BUTTON_OR_BOX then                       --| EN EXERGUE : LE CADRE EPAISSI
        R := BOITE; INSET_RECT( R, UN ); FRAME_RECT( R );
      end if;
      TRACE_TITRE( K, ( ( H => B.TOP_LEFT.H + RETRAIT_TITRE, V => B.TOP_LEFT.V ), B.BOT_RIGHT ), FALSE );

    when RADIO_BUTTON =>
      FRAME_OVAL( BOITE );
      if K.VAL /= 0 then                                     --| LE POINT
        R := BOITE; INSET_RECT( R, ( H => 3, V => 3 ) ); FILL_OVAL( R, PAT_BLACK );
      end if;
      if K.HILITE = BUTTON_OR_BOX then                       --| EN EXERGUE : LE CERCLE EPAISSI (IL ETAIT
        R := BOITE; INSET_RECT( R, UN ); FRAME_OVAL( R );    --| TRACE DANS LE POINT QUAND LE ROND ETAIT
      end if;                                                --| MARQUE)
      TRACE_TITRE( K, ( ( H => B.TOP_LEFT.H + RETRAIT_TITRE, V => B.TOP_LEFT.V ), B.BOT_RIGHT ), FALSE );

    when SCROLL_BAR =>
      null;
  end case;
  if K.HILITE = INACTIVE then                                --| INACTIF : GRISE, UN PIXEL SUR DEUX EFFACE ;
    PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );                --| LA MARQUE D'UNE CASE OU D'UN ROND RESTE
    PAINT_RECT( B );                                         --| (ELLE N'ETAIT PAS TRACEE)
    PEN_NORMAL;
  end if;
end TRACE_BOUTON;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_DRAW_PROC
procedure STD_DRAW_PROC ( C :CONTROL; CP :CONTROL_PART ) is  --| MESSAGE drawCntl : LE CONTROLE (CP WHOLE,
  K           : constant CONTROL_REC := C.all.all.O;         --| NOTHING, INACTIVE ...) OU UNE PARTIE D'UNE
  SAVE_PORT   : constant GRAF_PORT   := GET_PORT;            --| BARRE (UNE FLECHE, THUMB). DANS LE PORT DE
  ETAT        : PEN_STATE;                                   --| SA FENETRE, AVEC UN STYLO ORDINAIRE, DANS
  DECOUPE, RG : RGN_HDL;                                     --| SON CADRE ET DANS LA DECOUPE DU PORT ; LE
begin                                                        --| PORT COURANT, LE STYLO ET LA DECOUPE SONT
  SET_PORT( PORT_OF( K.OWNER ) );                            --| RENDUS (LA DECOUPE ETAIT LUE DANS LE PORT
  ETAT := GET_PEN_STATE;                                     --| COURANT ET RENDUE A CELUI DE LA FENETRE, ET
  PEN_NORMAL;                                                --| CELLE DU PORT ETAIT IGNOREE POUR UN BOUTON)
  DECOUPE := NEW_RGN; GET_CLIP( DECOUPE );
  RG := NEW_RGN; RECT_RGN( RG, K.BOUNDS ); SECT_RGN( RG, DECOUPE, RG ); SET_CLIP( RG ); DISPOSE_RGN( RG );
  if K.VAR_CODE = SCROLL_BAR then
    TRACE_BARRE( K, CP );
  else
    TRACE_BOUTON( K );
  end if;
  SET_CLIP( DECOUPE ); DISPOSE_RGN( DECOUPE );
  SET_PEN_STATE( ETAT );
  SET_PORT( SAVE_PORT );
end STD_DRAW_PROC;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION STD_TEST_PROC
function STD_TEST_PROC ( C :CONTROL; PT :POINT ) return CONTROL_PART is  --| MESSAGE testCntl : LA PARTIE EN PT ;
  K : constant CONTROL_REC := C.all.all.O;                   --| INACTIVE POUR UN CONTROLE INACTIF
  B : constant RECT        := K.BOUNDS;
  T : RECT;
begin
  if not PT_IN_RECT( PT, B ) then return NOTHING; end if;
  if K.HILITE = INACTIVE then return INACTIVE; end if;
  if K.VAR_CODE /= SCROLL_BAR then return BUTTON_OR_BOX; end if;
  T := RECT_CURSEUR( K );
  if VERTICALE( B ) then
    if    PT.V < B.TOP_LEFT.V + SCROLLER_WIDTH  then return UP_ARROW;
    elsif PT.V < T.TOP_LEFT.V                   then return PAGE_UP;
    elsif PT.V < T.BOT_RIGHT.V                  then return THUMB;
    elsif PT.V < B.BOT_RIGHT.V - SCROLLER_WIDTH then return PAGE_DOWN;
    else                                             return DOWN_ARROW;
    end if;
  end if;
  if    PT.H < B.TOP_LEFT.H + SCROLLER_WIDTH  then return UP_ARROW;
  elsif PT.H < T.TOP_LEFT.H                   then return PAGE_UP;
  elsif PT.H < T.BOT_RIGHT.H                  then return THUMB;
  elsif PT.H < B.BOT_RIGHT.H - SCROLLER_WIDTH then return PAGE_DOWN;
  else                                             return DOWN_ARROW;
  end if;
end STD_TEST_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_CALC_PROC
procedure STD_CALC_PROC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL ) is  --| MESSAGE calcCRgns : LA REGION DU CONTROLE
  K : constant CONTROL_REC := C.all.all.O;                   --| OU DU SEUL CURSEUR
begin
  if K.VAR_CODE = SCROLL_BAR and CP = THUMB then
    RECT_RGN( RG, RECT_CURSEUR( K ) );
  else
    RECT_RGN( RG, K.BOUNDS );
  end if;
end STD_CALC_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_DRAG_PROC
procedure STD_DRAG_PROC ( C :CONTROL; CP :CONTROL_PART ) is  --| MESSAGE dragCntl : RIEN, LE TIRAGE DE
begin                                                        --| DRAG_CONTROL CONVIENT
  null;
end STD_DRAG_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_POSITION_PROC
procedure STD_POSITION_PROC ( C :CONTROL; OFFSET :POINT ) is  --| MESSAGE posCntl : APRES LE TIRAGE DU
  K : constant CONTROL_REC := C.all.all.O;                   --| CURSEUR, EN DEDUIRE LA VALEUR ET LE RETRACER
  P : SHORT;
begin
  if K.VAR_CODE /= SCROLL_BAR then return; end if;
  if VERTICALE( K.BOUNDS ) then
    P := POSITION_CURSEUR( K ) + OFFSET.V;
  else
    P := POSITION_CURSEUR( K ) + OFFSET.H;
  end if;
  if P < 0 then P := 0; end if;                              --| RESTER DANS LA COURSE
  if P > COURSE( K.BOUNDS ) then P := COURSE( K.BOUNDS ); end if;
  C.all.all.O.VAL := VALEUR_EN( K, P );
  CALL_DRAW( C, THUMB );
end STD_POSITION_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_THUMB_PROC
procedure STD_THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS ) is  --| MESSAGE thumbCntl : LES LIMITES DU TIRAGE
  K     : constant CONTROL_REC := C.all.all.O;               --| DU CURSEUR. LIMIT : LE POINTEUR, DONC LE
  B     : constant RECT        := K.BOUNDS;                  --| CURSEUR, RESTE DANS LA COURSE. SLOP : HORS
  AVANT : constant SHORT       := POSITION_CURSEUR( K );     --| DE CE CADRE LE TIRAGE EST ABANDONNE ; IL
  APRES : constant SHORT       := COURSE( B ) - AVANT;       --| DEBORDE DE DEUX LARGEURS SUR LES COTES,
  ECART : constant SHORT       := 2*SCROLLER_WIDTH;          --| SANS LIMITE DANS LE SENS DE LA BARRE
  LOIN  : constant SHORT       := 16384;
begin
  if VERTICALE( B ) then
    TC.LIMIT := ( TOP_LEFT  => ( H => B.TOP_LEFT.H,          V => STARTPT.V - AVANT ),
                  BOT_RIGHT => ( H => B.BOT_RIGHT.H,         V => STARTPT.V + APRES + 1 ) );
    TC.SLOP  := ( TOP_LEFT  => ( H => B.TOP_LEFT.H - ECART,  V => -LOIN ),
                  BOT_RIGHT => ( H => B.BOT_RIGHT.H + ECART, V => LOIN ) );
    TC.AXIS  := V_AXIS_ONLY;
  else
    TC.LIMIT := ( TOP_LEFT  => ( H => STARTPT.H - AVANT,     V => B.TOP_LEFT.V ),
                  BOT_RIGHT => ( H => STARTPT.H + APRES + 1, V => B.BOT_RIGHT.V ) );
    TC.SLOP  := ( TOP_LEFT  => ( H => -LOIN,                 V => B.TOP_LEFT.V - ECART ),
                  BOT_RIGHT => ( H => LOIN,                  V => B.BOT_RIGHT.V + ECART ) );
    TC.AXIS  := H_AXIS_ONLY;
  end if;
end STD_THUMB_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_TRACK_PROC
procedure STD_TRACK_PROC ( C :CONTROL; CP :CONTROL_PART ) is  --| ACTION PROPRE A LA DEFINITION (autoTrack) :
begin                                                        --| LA DEFINITION STANDARD N'EN A PAS
  null;
end STD_TRACK_PROC;
```
