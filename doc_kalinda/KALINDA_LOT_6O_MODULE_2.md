# KALINDA — Lot 6o : la partie récrite de `CONTROLS` (2/2)

Suite de `KALINDA_LOT_6O_MODULE_1.md` : les routines de l'interface, dans l'ordre de la spécification. Elles finissent le remplacement des lignes 385 à 1358 de ton commit `3980ae5` ; après `NEXT_OF` vient l'élaboration, inchangée (`begin`, `HLOCK`, la table des décalages, l'inscription de la table des sauts).

Les commentaires disent, entre parenthèses, ce que faisait l'ancienne routine quand c'était un défaut.

```ada
--|       INITIALIZATION AND ALLOCATION
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       FUNCTION NEW_CONTROL
function NEW_CONTROL ( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :VARIANT;  --| LOT 6O : EN TETE DE LA LISTE DE LA FENETRE,
                       VISIBLE :BOOLEAN := TRUE;             --| TRACE S'IL EST VISIBLE. NO_WINDOW : REND UN
                       VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;  --| CONTROLE NUL. LE TITRE EST ALLOUE AVANT LA
                       REF_CON :MEMORY.HDL := null ) return CONTROL is  --| FICHE (IL L'ETAIT PENDANT QU'ON LA
  C : CTRLS.HDL;                                             --| REMPLISSAIT) ; UN TITRE VIDE N'A PAS DE
  T : STRING_HDL;                                            --| POIGNEE
  V : SHORT := VALUE;
begin
  if THE_WINDOW = NO_WINDOW then return null; end if;
  if V > MAX then V := MAX; end if;                          --| LA VALEUR DANS SES BORNES
  if V < MIN then V := MIN; end if;
  T := TOOL_UTILS.NEW_STRING( TITLE );
  C := CTRLS.NEW_HANDLE;
  C.all.all := (
                    NEXT => CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( THE_WINDOW ) ),
                    O    =>   (
                              FAMILY    => 0,
                              VAR_CODE  => PROC_ID,
                              VISIBLE   => VISIBLE,
                              HILITE    => NOTHING,
                              OWNER     => THE_WINDOW,
                              BOUNDS    => BOUNDS_RECT,
                              DEF_PROC  => STANDARD_CDEF_HDL,
                              DATA      => null,
                              ACTION    => NULL_ADDRESS,
                              REF_CON   => REF_CON,
                              VAL       => V,
                              MIN       => MIN,
                              MAX       => MAX,
                              TITLE     => T
                              )
                    );
  CALL_INIT( CONTROL( C ) );
  SET_CONTROL_LIST_OF( THE_WINDOW, CONTROL( C ) );           --| CHAINAGE
  CALL_DRAW( CONTROL( C ), WHOLE );                          --| TRACE, S'IL EST VISIBLE
  return CONTROL( C );
end NEW_CONTROL;
--|#################################################################################################
--|       FUNCTION GET_NEW_CONTROL
function GET_NEW_CONTROL ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW ) return CONTROL is  --| LOT 6O : PAS FAIT (PAS DE RESSOURCE 'CNTL') :
begin                                                        --| REND UN CONTROLE NUL. ELLE RENDAIT LA
  return null;                                               --| POIGNEE D'UNE RESSOURCE COMME UN CONTROLE
end GET_NEW_CONTROL;
--|#################################################################################################
--|       PROCEDURE DISPOSE_CONTROL
procedure DISPOSE_CONTROL ( THE_CONTROL :in out CONTROL ) is  --| LOT 6O : LE CONTROLE EST CACHE, RETIRE DE
  C    : CTRLS.HDL := CTRLS.HDL( THE_CONTROL );              --| LA LISTE DE SA FENETRE ET RENDU (LA FICHE
  W    : WINDOW;                                             --| ET LE TITRE NE L'ETAIENT PAS, ET C'ETAIT UN
  P, Q : CTRLS.HDL;                                          --| AUTRE CONTROLE QUI QUITTAIT LA LISTE) ;
  T    : STRING_HDL;                                         --| L'ARGUMENT EST REMIS A NUL. UN CONTROLE NUL :
begin                                                        --| RIEN
  if C = null then return; end if;
  HIDE_CONTROL( THE_CONTROL );
  W := C.all.all.O.OWNER;
  if W /= NO_WINDOW then
    P := null;
    Q := CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( W ) );
    while Q /= null and then Q /= C loop
      P := Q; Q := Q.all.all.NEXT;
    end loop;
    if Q = C then
      if P = null then
        SET_CONTROL_LIST_OF( W, CONTROL( C.all.all.NEXT ) );  --| LE PREMIER DE LA LISTE
      else
        P.all.all.NEXT := C.all.all.NEXT;                    --| SINON LE CONTOURNER
      end if;
    end if;
  end if;
  CALL_FINAL( THE_CONTROL );                                 --| CE QUE LA DEFINITION A A RENDRE
  T := C.all.all.O.TITLE;
  if STRS."/="( T, null ) then STRS.DISPOS_HANDLE( T ); end if;
  CTRLS.DISPOS_HANDLE( C );
  THE_CONTROL := null;
end DISPOSE_CONTROL;
--|#################################################################################################
--|       PROCEDURE KILL_CONTROLS
procedure KILL_CONTROLS ( OF_WINDOW :WINDOW ) is             --| LOT 6O : TOUS LES CONTROLES DE LA FENETRE,
  C : CONTROL;                                               --| DEPUIS LA TETE DE LA LISTE (LE DERNIER
begin                                                        --| RESTAIT DANS LA LISTE, SANS ETRE RENDU)
  if OF_WINDOW = NO_WINDOW then return; end if;
  loop
    C := CONTROLS.CONTROL_LIST_OF( OF_WINDOW );
    exit when C = null;
    DISPOSE_CONTROL( C );
  end loop;
end KILL_CONTROLS;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL DISPLAY
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_C_TITLE
procedure SET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :STRING ) is  --| LOT 6O : LE CONTROLE EST RETRACE (INSIDE
  S : constant STRING( 1 .. TITLE'LENGTH ) := TITLE;         --| MACINTOSH I-321). LA POIGNEE DU TITRE PASSE
  T : STRING_HDL;                                            --| PAR UNE VARIABLE LOCALE : SET_STRING ALLOUE,
begin                                                        --| ET LE CHAMP DE LA FICHE ETAIT PASSE EN
  if THE_CONTROL = null then return; end if;                 --| in out. UN TITRE VIDE REND LA POIGNEE
  T := THE_CONTROL.all.all.O.TITLE;
  if S'LENGTH = 0 then
    if STRS."/="( T, null ) then STRS.DISPOS_HANDLE( T ); end if;
    T := null;
  else
    TOOL_UTILS.SET_STRING( T, S );
  end if;
  THE_CONTROL.all.all.O.TITLE := T;
  CALL_DRAW( THE_CONTROL, WHOLE );
end SET_C_TITLE;
--|#################################################################################################
--|       PROCEDURE GET_C_TITLE
procedure GET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :in out STR255 ) is  --| LOT 6O : LEN ET LES LEN PREMIERS CARACTERES
  T : STRING_HDL;                                            --| DE S ; UN TITRE VIDE REND LEN = 0 (IL
  L : NATURAL := 0;                                          --| LEVAIT CONSTRAINT_ERROR)
begin
  TITLE.LEN := 0;
  if THE_CONTROL = null then return; end if;
  T := THE_CONTROL.all.all.O.TITLE;
  if STRS."="( T, null ) then return; end if;
  L := T.all.all.E;
  if L > 255 then L := 255; end if;
  TITLE.S( 1 .. L ) := STRING( T.all.all.T( 1 .. L ) );
  TITLE.LEN := UBYTE( L );
end GET_C_TITLE;
--|#################################################################################################
--|       PROCEDURE HIDE_CONTROL
procedure HIDE_CONTROL ( THE_CONTROL :CONTROL ) is           --| LOT 6O : SA PLACE EST EFFACEE AU MOTIF DU
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| FOND ET AJOUTEE A LA MISE A JOUR DE SA
  RG        : RGN_HDL;                                       --| FENETRE (LA FICHE, RENOMMEE A TRAVERS
begin                                                        --| NEW_RGN, POUVAIT RESTER VISIBLE)
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return; end if;
  SET_PORT( PORT_OF( THE_CONTROL.all.all.O.OWNER ) );
  RG := NEW_RGN;
  CALL_CALC( THE_CONTROL, WHOLE, RG );
  ERASE_RGN( RG );
  INVAL_RGN( RG );
  DISPOSE_RGN( RG );
  THE_CONTROL.all.all.O.VISIBLE := FALSE;
  SET_PORT( SAVE_PORT );
end HIDE_CONTROL;
--|#################################################################################################
--|       PROCEDURE SHOW_CONTROL
procedure SHOW_CONTROL ( THE_CONTROL :CONTROL ) is
begin
  if THE_CONTROL = null or else THE_CONTROL.all.all.O.VISIBLE then return; end if;
  THE_CONTROL.all.all.O.VISIBLE := TRUE;
  CALL_DRAW( THE_CONTROL, WHOLE );
end SHOW_CONTROL;
--|#################################################################################################
--|       PROCEDURE DRAW_CONTROLS
procedure DRAW_CONTROLS ( OF_WINDOW :WINDOW ) is             --| LES CONTROLES VISIBLES, DU DERNIER CREE AU
  C : CONTROL;                                               --| PREMIER : LE PREMIER CREE EST DEVANT (INSIDE
begin                                                        --| MACINTOSH I-322)
  if OF_WINDOW = NO_WINDOW then return; end if;
  C := CONTROLS.CONTROL_LIST_OF( OF_WINDOW );
  while C /= null loop
    CALL_DRAW( C, WHOLE );
    C := NEXT_OF( C );
  end loop;
end DRAW_CONTROLS;
--|#################################################################################################
--|       PROCEDURE HILITE_CONTROL
procedure HILITE_CONTROL ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE ) is  --| LOT 6O : RIEN SI L'ETAT NE CHANGE PAS
  ANCIEN : CONTROL_PART;                                     --| (INSIDE MACINTOSH I-322 ; LE CONTROLE ETAIT
begin                                                        --| RETRACE A CHAQUE APPEL). SINON L'ANCIENNE
  if THE_CONTROL = null then return; end if;                 --| PARTIE EST RETRACEE ETEINTE ET LA NOUVELLE
  ANCIEN := THE_CONTROL.all.all.O.HILITE;                    --| ALLUMEE (UNE FLECHE RESTAIT ALLUMEE QUAND
  if ANCIEN = PART then return; end if;                      --| L'EXERGUE PASSAIT A UNE AUTRE PARTIE) ; LE
  THE_CONTROL.all.all.O.HILITE := PART;                      --| CONTROLE ENTIER QUAND IL DEVIENT INACTIF OU
  if ANCIEN = INACTIVE or PART = INACTIVE or ANCIEN = WHOLE or PART = WHOLE then  --| CESSE DE L'ETRE
    CALL_DRAW( THE_CONTROL, WHOLE );
  else
    if ANCIEN /= NOTHING then CALL_DRAW( THE_CONTROL, ANCIEN ); end if;
    if PART   /= NOTHING then CALL_DRAW( THE_CONTROL, PART );   end if;
  end if;
end HILITE_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       MOUSE LOCATION
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE FIND_CONTROL
procedure FIND_CONTROL ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;  --| LOT 6O : LE PREMIER CONTROLE VISIBLE DE LA
                         WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART ) is  --| LISTE QUI CONTIENT LE POINT, ET SA PARTIE
  C  : CONTROL;                                              --| (INACTIVE S'IL EST INACTIF). RIEN DANS UNE
  ZC : CONTROL_PART;                                         --| FENETRE CACHEE (INSIDE MACINTOSH I-323) OU
begin                                                        --| NULLE
  WHICH_CONTROL := null; PART := NOTHING;
  if THE_WINDOW = NO_WINDOW or else not WINDOWS.VISIBLE( THE_WINDOW ) then return; end if;
  C := CONTROLS.CONTROL_LIST_OF( THE_WINDOW );
  while C /= null loop
    ZC := TEST_CONTROL( C, LOCAL_POINT );
    if ZC /= NOTHING then
      WHICH_CONTROL := C; PART := ZC;
      return;
    end if;
    C := NEXT_OF( C );
  end loop;
end FIND_CONTROL;
--|#################################################################################################
--|       FUNCTION TRACK_CONTROL
function TRACK_CONTROL ( THE_CONTROL :CONTROL; START_PT : POINT;  --| LOT 6O : UN CONTROLE NUL, CACHE OU INACTIF
                         ACTION_PROC :ADDRESS:= NULL_ADDRESS ) return CONTROL_PART is  --| N'EST PAS SUIVI : NOTHING (ELLE RENDAIT
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| INACTIVE, QUE DIALOGS PRENAIT POUR UN CLIC).
  PORT      : GRAF_PORT;                                     --| START_PT EST EN COORDONNEES LOCALES DE LA
  ACTION    : ADDRESS            := ACTION_PROC;             --| FENETRE DU CONTROLE, DONT LE PORT EST REPRIS
  PARTIE    : CONTROL_PART;                                  --| APRES CHAQUE APPEL DE L'ACTION (ELLE PEUT
  RESULTAT  : CONTROL_PART       := NOTHING;                 --| L'AVOIR CHANGE) ; LE PORT COURANT EST RENDU
  CADENCE   : constant DURATION  := 1.0 / 30.0;              --| INTERVALLE ENTRE DEUX ACTIONS
  procedure ETEINT is                                        --| ETEINDRE LA PARTIE, SI L'ACTION N'A PAS
  begin                                                      --| CHANGE L'ETAT DU CONTROLE
    if THE_CONTROL.all.all.O.HILITE = PARTIE then HILITE_CONTROL( THE_CONTROL, NOTHING ); end if;
  end ETEINT;
begin
  if THE_CONTROL = null then return NOTHING; end if;
  if not THE_CONTROL.all.all.O.VISIBLE or THE_CONTROL.all.all.O.HILITE = INACTIVE then return NOTHING; end if;
  PORT := PORT_OF( THE_CONTROL.all.all.O.OWNER );
  SET_PORT( PORT );
  if ACTION = NULL_ADDRESS then ACTION := THE_CONTROL.all.all.O.ACTION; end if;  --| A DEFAUT, L'ACTION DU CONTROLE
  PARTIE := CALL_TEST( THE_CONTROL, START_PT );

  if PARTIE = THUMB then                                     --| TIRER LE CURSEUR : thumbCntl, calcCRgns,
    declare                                                  --| DRAG_GRAY_RGN, PUIS posCntl QUI FIXE LA
      TC          : THUMBCONSTRAINTS;                        --| VALEUR
      B           : constant RECT    := THE_CONTROL.all.all.O.BOUNDS;
      SAVE_PAT    : constant PATTERN := GLOBALES.DRAG_PATTERN;
      RG, CL, DEC : RGN_HDL;
      DECALAGE    : POINT;
    begin
      CALL_THUMB( THE_CONTROL, START_PT, TC );
      RG := NEW_RGN; CALL_CALC( THE_CONTROL, THUMB, RG );
      DEC := NEW_RGN; GET_CLIP( DEC );
      CL := NEW_RGN; RECT_RGN( CL, B ); SECT_RGN( CL, DEC, CL ); SET_CLIP( CL ); DISPOSE_RGN( CL );  --| LE CONTOUR GRIS RESTE DANS LA BARRE
      GLOBALES.DRAG_PATTERN := PAT_LTGRAY;
      DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, TC.LIMIT, TC.SLOP, TC.AXIS, NULL_ADDRESS );
      GLOBALES.DRAG_PATTERN := SAVE_PAT;
      SET_CLIP( DEC ); DISPOSE_RGN( DEC );
      DISPOSE_RGN( RG );
      if DECALAGE /= ABANDON then                            --| RELACHE DANS LE CADRE SLOP
        if DECALAGE /= ( H => 0, V => 0 ) then CALL_POSITION( THE_CONTROL, DECALAGE ); end if;
        RESULTAT := THUMB;
      end if;
    end;

  elsif PARTIE /= NOTHING and PARTIE /= INACTIVE then        --| BOUTON, FLECHE OU PAGE : ALLUMER, AGIR TANT
    declare                                                  --| QUE LE POINTEUR RESTE SUR LA PARTIE ET QUE
      PT     : POINT;                                        --| LE BOUTON DE LA SOURIS EST ENFONCE
      DEDANS : BOOLEAN := TRUE;                              --| LE POINTEUR EST SUR LA PARTIE DE DEPART
    begin
      HILITE_CONTROL( THE_CONTROL, PARTIE );
      loop
        if DEDANS and ACTION /= NULL_ADDRESS then
          CALL_ACTION( THE_CONTROL, PARTIE, ACTION );
          SET_PORT( PORT );
        end if;
        delay CADENCE;
        exit when not EVENTS.WAIT_MOUSE_UP;                  --| SORTIR AU RELACHE DU BOUTON
        PT := GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE );
        if ( CALL_TEST( THE_CONTROL, PT ) = PARTIE ) /= DEDANS then  --| ENTREE OU SORTIE DE LA PARTIE
          DEDANS := not DEDANS;
          if DEDANS then HILITE_CONTROL( THE_CONTROL, PARTIE ); else ETEINT; end if;
        end if;
      end loop;
      if DEDANS then
        ETEINT;
        RESULTAT := PARTIE;
      end if;
    end;
  end if;

  SET_PORT( SAVE_PORT );
  return RESULTAT;
end TRACK_CONTROL;
--|#################################################################################################
--|       FUNCTION TEST_CONTROL
function TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART is  --| LA PARTIE D'UN CONTROLE VISIBLE EN CE POINT
begin                                                        --| (INACTIVE S'IL EST INACTIF) ; NOTHING POUR
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return NOTHING; end if;  --| UN CONTROLE NUL OU CACHE
  return CALL_TEST( THE_CONTROL, LOCAL_POINT );
end TEST_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL MOVEMENT AND SIZING
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE MOVE_CONTROL
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT ) is  --| LE COIN HAUT GAUCHE EST AMENE EN
  VISIBLE : BOOLEAN;                                         --| NEW_TOP_LEFT ; UN CONTROLE VISIBLE EST CACHE
  B       : RECT;                                            --| PUIS REMONTRE (LOT 6O : LE CADRE EST LU ET
begin                                                        --| ECRIT APRES HIDE_CONTROL, QUI ALLOUE)
  if THE_CONTROL = null then return; end if;
  VISIBLE := THE_CONTROL.all.all.O.VISIBLE;
  if VISIBLE then HIDE_CONTROL( THE_CONTROL ); end if;
  B := THE_CONTROL.all.all.O.BOUNDS;
  THE_CONTROL.all.all.O.BOUNDS := ( NEW_TOP_LEFT, NEW_TOP_LEFT + ( B.BOT_RIGHT - B.TOP_LEFT ) );
  if VISIBLE then SHOW_CONTROL( THE_CONTROL ); end if;
end MOVE_CONTROL;
--|#################################################################################################
--|       PROCEDURE DRAG_CONTROL
procedure DRAG_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT;  --| LOT 6O : DANS LE PORT DE LA FENETRE DU
                         LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT ) is  --| CONTROLE (START_PT ET LES CADRES SONT DANS
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| SES COORDONNEES), LE PORT COURANT RENDU
  RG        : RGN_HDL;
  DECALAGE  : POINT;
begin
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return; end if;
  SET_PORT( PORT_OF( THE_CONTROL.all.all.O.OWNER ) );
  CALL_DRAG( THE_CONTROL, WHOLE );                           --| LA DEFINITION STANDARD N'EN FAIT RIEN
  RG := NEW_RGN;
  CALL_CALC( THE_CONTROL, WHOLE, RG );
  DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, LIMIT_RECT, SLOP_RECT, AXE, NULL_ADDRESS );
  DISPOSE_RGN( RG );
  if DECALAGE /= ABANDON and DECALAGE /= ( H => 0, V => 0 ) then
    MOVE_CONTROL( THE_CONTROL, THE_CONTROL.all.all.O.BOUNDS.TOP_LEFT + DECALAGE );
  end if;
  SET_PORT( SAVE_PORT );
end DRAG_CONTROL;
--|#################################################################################################
--|       PROCEDURE SIZE_CONTROL
procedure SIZE_CONTROL ( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT ) is  --| COMME MOVE_CONTROL
  VISIBLE : BOOLEAN;
begin
  if THE_CONTROL = null then return; end if;
  VISIBLE := THE_CONTROL.all.all.O.VISIBLE;
  if VISIBLE then HIDE_CONTROL( THE_CONTROL ); end if;
  THE_CONTROL.all.all.O.BOUNDS.BOT_RIGHT := THE_CONTROL.all.all.O.BOUNDS.TOP_LEFT + POINT'( H => WIDTH, V => HEIGHT );
  if VISIBLE then SHOW_CONTROL( THE_CONTROL ); end if;
end SIZE_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL SETTING AND RANGE
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_CTL_VALUE
procedure SET_CTL_VALUE ( OF_CONTROL :CONTROL; TO :SHORT ) is  --| LA VALEUR, RAMENEE DANS MIN .. MAX ; SI ELLE
  V : SHORT := TO;                                           --| CHANGE, L'INDICATEUR EST RETRACE
begin
  if OF_CONTROL = null then return; end if;
  if V > OF_CONTROL.all.all.O.MAX then V := OF_CONTROL.all.all.O.MAX; end if;
  if V < OF_CONTROL.all.all.O.MIN then V := OF_CONTROL.all.all.O.MIN; end if;
  if V /= OF_CONTROL.all.all.O.VAL then
    OF_CONTROL.all.all.O.VAL := V;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_VALUE;
--|#################################################################################################
--|       FUNCTION GET_CTL_VALUE
function GET_CTL_VALUE ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.VAL;
end GET_CTL_VALUE;
--|#################################################################################################
--|       PROCEDURE SET_CTL_MIN
procedure SET_CTL_MIN ( OF_CONTROL :CONTROL; TO :SHORT ) is  --| LE MINIMUM, AU PLUS LE MAXIMUM ; LA VALEUR
  M : SHORT := TO;                                           --| EST REMONTEE AU BESOIN
begin
  if OF_CONTROL = null then return; end if;
  if M > OF_CONTROL.all.all.O.MAX then M := OF_CONTROL.all.all.O.MAX; end if;
  if M /= OF_CONTROL.all.all.O.MIN then
    OF_CONTROL.all.all.O.MIN := M;
    if OF_CONTROL.all.all.O.VAL < M then OF_CONTROL.all.all.O.VAL := M; end if;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_MIN;
--|#################################################################################################
--|       FUNCTION GET_CTL_MIN
function GET_CTL_MIN ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.MIN;
end GET_CTL_MIN;
--|#################################################################################################
--|       PROCEDURE SET_CTL_MAX
procedure SET_CTL_MAX ( OF_CONTROL :CONTROL; TO :SHORT ) is  --| LE MAXIMUM, AU MOINS LE MINIMUM ; LA VALEUR
  M : SHORT := TO;                                           --| EST BAISSEE AU BESOIN
begin
  if OF_CONTROL = null then return; end if;
  if M < OF_CONTROL.all.all.O.MIN then M := OF_CONTROL.all.all.O.MIN; end if;
  if M /= OF_CONTROL.all.all.O.MAX then
    OF_CONTROL.all.all.O.MAX := M;
    if OF_CONTROL.all.all.O.VAL > M then OF_CONTROL.all.all.O.VAL := M; end if;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_MAX;
--|#################################################################################################
--|       FUNCTION GET_CTL_MAX
function GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.MAX;
end GET_CTL_MAX;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       MISCELLANEOUS ROUTINES
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_C_REF_CON
procedure SET_C_REF_CON ( THE_CONTROL :CONTROL; DATA :MEMORY.HDL ) is  --| LA REFERENCE DE L'APPLICATION
begin
  if THE_CONTROL = null then return; end if;
  THE_CONTROL.all.all.O.REF_CON := DATA;
end SET_C_REF_CON;
--|#################################################################################################
--|       FUNCTION GET_C_REF_CON
function GET_C_REF_CON ( THE_CONTROL :CONTROL ) return MEMORY.HDL is
begin
  if THE_CONTROL = null then return null; end if;
  return THE_CONTROL.all.all.O.REF_CON;
end GET_C_REF_CON;
--|#################################################################################################
--|       PROCEDURE SET_CTL_ACTION
procedure SET_CTL_ACTION ( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS ) is  --| L'ACTION QUE TRACK_CONTROL APPELLE QUAND ON
begin                                                        --| NE LUI EN DONNE PAS
  if THE_CONTROL = null then return; end if;
  THE_CONTROL.all.all.O.ACTION := ACTION_PROC;
end SET_CTL_ACTION;
--|#################################################################################################
--|       FUNCTION GET_CTL_ACTION
function GET_CTL_ACTION ( THE_CONTROL :CONTROL ) return ADDRESS is
begin
  if THE_CONTROL = null then return NULL_ADDRESS; end if;
  return THE_CONTROL.all.all.O.ACTION;
end GET_CTL_ACTION;
--|#################################################################################################
--|       FUNCTION NEXT_OF
function NEXT_OF ( THE_CONTROL :CONTROL ) return CONTROL is  --| LE SUIVANT DANS LA LISTE DE LA FENETRE
begin
  if THE_CONTROL = null then return null; end if;
  return CONTROL( CTRLS.HDL( THE_CONTROL ).all.all.NEXT );
end NEXT_OF;
```
