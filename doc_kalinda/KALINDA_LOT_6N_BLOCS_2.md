# KALINDA — Lot 6n : les blocs (2/3)

Suite de `KALINDA_LOT_6N.md` (6n.4). Les numéros de ligne se rapportent à ton commit `01f52e2`.

## 6n.4 Les blocs (suite)

### `src/impl_sys/kalinda-windows-impl.adb` (suite)

`CLOSE_WINDOW` et `DISPOSE_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 712–785 de ton commit (74 lignes, voir le patch). **Ancre :** `procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is`

Bloc à insérer à la place :
```ada
procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is      --| LOT 6N : RETIRE LA FENETRE DE L'ECRAN ET
  W : constant WINDOW := THE_WINDOW;                         --| DE LA LISTE ET REND TOUT CE QU'ELLE
  use GLOBALES;                                              --| POSSEDE, SAUF SA FICHE (INSIDE MACINTOSH
begin                                                        --| I-283) ; ELLE NE FAISAIT RIEN. UNE
  if W = null or else not DANS_LA_LISTE( W ) then return; end if;  --| FENETRE DEJA FERMEE EST LAISSEE
  declare
    T         : constant NOYAU.TSK := W.all.all.O.OWNER;
    ANCIENNE  : constant WINDOW := ACTIVE_DE( T );
    EN_COURS  : constant BOOLEAN := W.all.all.O.PORT = GET_PORT;
    VUE       : constant BOOLEAN := W.all.all.O.VISIBLE;
    BROUILLEE : RGN_HDL := NEW_RGN;
    SUIVANTE  : WINDOW;
    P         : GRAF_PORT;
    R         : RGN_HDL;
    S         : STRING_HDL;
    F         : WINDOW;
  begin
    CONTROLS.KILL_CONTROLS ( W );                            --| SES CONTROLES
    if W = WIN_ACTIVATE then CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE := null; end if;  --| LES ACTIVATIONS EN ATTENTE QUI LA VISENT
    if W = WIN_DEACTIVE then CUR_TSK_DEACTIVE := NO_TSK; WIN_DEACTIVE := null; end if;
    if VUE then PARTIE_VISIBLE ( W, BROUILLEE ); end if;     --| CE QU'ELLE MONTRAIT, A REPEINDRE
    SUIVANTE := WINDOW( W.all.all.NEXT );
    DETACHE ( W );
    if VUE then
      PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
      PAINT_BEHIND ( SUIVANTE, BROUILLEE );                  --| LES FENETRES DE DERRIERE ET LE BUREAU
      TOUTES_VISIBILITES;
    end if;
    DISPOSE_RGN ( BROUILLEE );
    CHANGE_D_ACTIVE ( T, ANCIENNE, ANCIENNE /= W );          --| LA SUIVANTE ALLUMEE ET ACTIVEE
    P := W.all.all.O.PORT;         CLOSE_PORT ( P );         --| LE PORT, LES REGIONS, LE TITRE
    R := W.all.all.O.STRUC_RGN;    DISPOSE_RGN ( R );
    R := W.all.all.O.CONT_RGN;     DISPOSE_RGN ( R );
    R := W.all.all.O.UPDATE_RGN;   DISPOSE_RGN ( R );
    S := W.all.all.O.TITLE;
    if STRS."/="( S, null ) then STRS.DISPOS_HANDLE ( S ); end if;
    W.all.all.O.PORT := null; W.all.all.O.STRUC_RGN := null; W.all.all.O.CONT_RGN := null;
    W.all.all.O.UPDATE_RGN := null; W.all.all.O.TITLE := null; W.all.all.O.CONTROL_LIST := null;
    W.all.all.O.VISIBLE := FALSE; W.all.all.O.HILITED := FALSE;
    if EN_COURS then                                         --| LE PORT COURANT ETAIT LE SIEN : CELUI DE LA
      F := PREMIERE_VISIBLE( NOYAU.CUR_TSK );                --| FENETRE DE DEVANT, SINON CELUI DES
      if F /= null then SET_PORT ( F.all.all.O.PORT ); else SET_PORT ( PGFENETRES ); end if;  --| FENETRES (IL N'ETAIT PAS DONNE QUAND LA
    end if;                                                  --| FENETRE N'ETAIT PAS DEVANT)
  end;
end CLOSE_WINDOW;
--|#################################################################################################
--|       PROCEDURE DISPOSE_WINDOW
procedure DISPOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is    --| LOT 6N : CLOSE_WINDOW, PUIS LA FICHE (LE
  W : WINS.HDL := WINS.HDL( THE_WINDOW );                    --| TITRE N'ETAIT PAS RENDU ; UNE FENETRE
begin                                                        --| ABSENTE DE LA LISTE LEVAIT UNE EXCEPTION)
  if THE_WINDOW = null then return; end if;
  CLOSE_WINDOW ( THE_WINDOW );
  WINS.DISPOS_HANDLE ( W );
```


`SET_W_TITLE`, `GET_W_TITLE`, `SELECT_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 798–837 de ton commit (40 lignes, voir le patch). **Ancre :** `use STRS;`

Bloc à insérer à la place :
```ada
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  S         : STRING_HDL;
begin
  if THE_WINDOW = null then return; end if;
  S := THE_WINDOW.all.all.O.TITLE;
  if STRS."=" ( S, null ) then
    S := TOOL_UTILS.NEW_STRING ( TITLE );
  else
    TOOL_UTILS.SET_STRING ( S, TITLE );
  end if;
  THE_WINDOW.all.all.O.TITLE := S;
  if THE_WINDOW.all.all.O.VISIBLE then
    SET_PORT ( PGFENETRES );                                 --| LOT 6N : DANS LE PORT DES FENETRES (LA
    PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;              --| DECOUPE ETAIT POSEE DANS LE PORT COURANT,
    CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );            --| SOUVENT UNE FENETRE DU PROGRAMME)
    PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );  --| REPEINDRE LE CADRE DE FENETRE
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    SET_PORT ( SAVE_PORT );
  end if;
end SET_W_TITLE;
--|#################################################################################################
--|       FUNCTION GET_W_TITLE
procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING ) is  --| LOT 6N : COMPLETE A BLANC OU COUPE (UNE
  S : constant STRING_HDL := THE_WINDOW.all.all.O.TITLE;     --| CHAINE D'UNE AUTRE LONGUEUR QUE LE TITRE
  R : STRING( TITLE'RANGE ) := ( others => ' ' );            --| LEVAIT CONSTRAINT_ERROR)
  L : NATURAL := 0;
begin
  if STRS."/="( S, null ) then
    L := S.all.all.E;
    if L > TITLE'LENGTH then L := TITLE'LENGTH; end if;
    R( TITLE'FIRST .. TITLE'FIRST + L - 1 ) := STRING( S.all.all.T( 1 .. L ) );
  end if;
  TITLE := R;
end GET_W_TITLE;
--|#################################################################################################
--|       PROCEDURE SELECT_WINDOW
procedure SELECT_WINDOW ( THE_WINDOW :WINDOW ) is            --| LOT 6N : DEVANT, ALLUMEE ET ACTIVEE ;
  ANCIENNE : constant WINDOW := ACTIVE_DE( NOYAU.CUR_TSK );  --| L'ANCIENNE ETEINTE ET DESACTIVEE (SANS
begin                                                        --| FENETRE DEVANT, RIEN N'ETAIT FAIT)
  if THE_WINDOW = null then return; end if;
  BRING_TO_FRONT ( THE_WINDOW );
  if ANCIENNE /= THE_WINDOW then
    if ANCIENNE /= null then
      HILITE_WINDOW ( ANCIENNE, FALSE ); INDIQUE_DEACTIVE ( ANCIENNE );
    end if;
    if NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK then         --| EN ARRIERE-PLAN : DEVANT, SANS ALLUMAGE
      HILITE_WINDOW ( THE_WINDOW, TRUE ); INDIQUE_ACTIVATE ( THE_WINDOW );  --| (CHANGE_D_ACTIVE)
    end if;
  elsif not THE_WINDOW.all.all.O.HILITED and NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK then  --| DEJA DEVANT MAIS ETEINTE
    HILITE_WINDOW ( THE_WINDOW, TRUE ); INDIQUE_ACTIVATE ( THE_WINDOW );
```


`HIDE_WINDOW`, `SHOW_WINDOW`, `SHOW_HIDE`, `HILITE_WINDOW`, `BRING_TO_FRONT`, `SEND_BEHIND`, `FRONT_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 842–1076 de ton commit (235 lignes, voir le patch). **Ancre :** `procedure HIDE_WINDOW ( THE_WINDOW :WINDOW ) is`

Bloc à insérer à la place :
```ada
procedure HIDE_WINDOW ( THE_WINDOW :WINDOW ) is              --| LOT 6N : LA FENETRE RESTE DANS LA LISTE, A
begin                                                        --| SA PLACE (CACHEE DERRIERE UNE AUTRE, ELLE
  if THE_WINDOW = null or else not THE_WINDOW.all.all.O.VISIBLE  --| EN ETAIT RETIREE ET PERDUE) ; SI ELLE
     or else not DANS_LA_LISTE( THE_WINDOW ) then            --| ETAIT ACTIVE, ELLE EST DESACTIVEE ET LA
    return;                                                  --| PREMIERE VISIBLE DE DERRIERE (DE LA MEME
  end if;                                                    --| TACHE) EST ACTIVEE
  CACHE ( THE_WINDOW, TRUE );
end HIDE_WINDOW;
--|#################################################################################################
--|       PROCEDURE SHOW_WINDOW
procedure SHOW_WINDOW ( THE_WINDOW :WINDOW ) is              --| LOT 6N : A SA PLACE ; SI ELLE DEVIENT LA
  T        : NOYAU.TSK;                                      --| PREMIERE VISIBLE, L'ANCIENNE EST ETEINTE
  ANCIENNE : WINDOW;                                         --| ET DESACTIVEE, ELLE ALLUMEE ET ACTIVEE
begin
  if THE_WINDOW = null or else THE_WINDOW.all.all.O.VISIBLE
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;                                                  --| DEJA VISIBLE, TERMINER
  end if;
  T := THE_WINDOW.all.all.O.OWNER;
  ANCIENNE := ACTIVE_DE( T );
  MONTRE ( THE_WINDOW );
  CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
end SHOW_WINDOW;
--|#################################################################################################
--|       PROCEDURE SHOW_HIDE
procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN ) is  --| LOT 6N : SANS ALLUMAGE NI ACTIVATION
begin                                                        --| (INSIDE MACINTOSH I-285) ; CACHER PASSAIT
  if THE_WINDOW = null or else THE_WINDOW.all.all.O.VISIBLE = SHOW_FLAG  --| PAR HIDE_WINDOW
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;
  end if;
  if SHOW_FLAG then
    MONTRE ( THE_WINDOW );
  else
    CACHE ( THE_WINDOW, FALSE );
  end if;
end SHOW_HIDE;
--|#################################################################################################
--|       PROCEDURE HILITE_WINDOW
procedure HILITE_WINDOW ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN ) is
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
begin
  if THE_WINDOW = null then return; end if;                  --| LOT 6N : AVANT TOUT ACCES (LE renames DE
  if THE_WINDOW.all.all.O.HILITED = F_HILITE then return; end if;  --| LA FICHE LE PRECEDAIT)
  THE_WINDOW.all.all.O.HILITED := F_HILITE;
  SET_PORT ( PGFENETRES );
  PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;                --| NE PAS EFFACER LE CONTENU, NE PAS AJOUTER DE REGION DE MISE A JOUR
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );
  PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );   --| REPEINDRE LE CADRE DE FENETRE
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;                  --| RESTAURER LES BANNIERES PAR DEFAUT
  SET_PORT ( SAVE_PORT );
end HILITE_WINDOW;
--|#################################################################################################
--|       PROCEDURE BRING_TO_FRONT
procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW ) is           --| LOT 6N : L'ORDRE ET LE TRACE SEULEMENT, NI
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| ALLUMAGE NI ACTIVATION (INSIDE MACINTOSH
  COUVERTE  : RGN_HDL;                                       --| I-286 ; UNE ACTIVATION ETAIT SIGNALEE)
begin
  if THE_WINDOW = null or else WINDOW( WIN_LIST ) = THE_WINDOW
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;                                                  --| ABSENTE, OU DEJA EN TETE : RIEN A FAIRE
  end if;
  COUVERTE := NEW_RGN;
  if THE_WINDOW.all.all.O.VISIBLE then                       --| LA PARTIE COUVERTE PAR LES FENETRES DE
    PARTIE_VISIBLE ( THE_WINDOW, COUVERTE );                 --| DEVANT, A REDESSINER
    DIFF_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, COUVERTE, COUVERTE );
  end if;
  DETACHE ( THE_WINDOW ); ATTACHE ( THE_WINDOW, null );
  if THE_WINDOW.all.all.O.VISIBLE then
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    PAINT_ONE ( THE_WINDOW, COUVERTE );                      --| REPEINDRE CE QU'IL FAUT DE LA FENETRE
    TOUTES_VISIBILITES;
  end if;
  DISPOSE_RGN ( COUVERTE );
  SET_PORT ( SAVE_PORT );
end BRING_TO_FRONT;
--|#################################################################################################
--|       PROCEDURE SEND_BEHIND
procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW ) is  --| LOT 6N : NO_WINDOW : AU FOND (ELLE ETAIT
  T         : NOYAU.TSK;                                     --| AMENEE DEVANT) ; LA FENETRE DE DEVANT
  ANCIENNE  : WINDOW;                                        --| RECULEE N'ETAIT PAS RETIREE DE LA TETE DE
  VUE       : BOOLEAN;                                       --| LA LISTE (DES FENETRES ETAIENT PERDUES) ;
  SUIVANTE  : WINDOW;                                        --| SI LA PREMIERE VISIBLE CHANGE, L'ANCIENNE
  APRES_QUI : WINDOW := BEHIND_WINDOW;                       --| EST ETEINTE ET DESACTIVEE, LA NOUVELLE
  AVANT, APRES, DIFF : RGN_HDL;                              --| ALLUMEE ET ACTIVEE (INSIDE MACINTOSH I-286)
begin
  if THE_WINDOW = null or else THE_WINDOW = BEHIND_WINDOW or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;
  end if;
  if BEHIND_WINDOW = null then
    if THE_WINDOW.all.all.NEXT = null then return; end if;   --| DEJA AU FOND
    APRES_QUI := DERNIERE;
  else
    if not DANS_LA_LISTE( BEHIND_WINDOW ) then return; end if;
    if BEHIND_WINDOW.all.all.NEXT = WINS.HDL( THE_WINDOW ) then return; end if;  --| DEJA DERRIERE
  end if;
  T := THE_WINDOW.all.all.O.OWNER;
  ANCIENNE := ACTIVE_DE( T );
  VUE := THE_WINDOW.all.all.O.VISIBLE;
  SUIVANTE := WINDOW( THE_WINDOW.all.all.NEXT );
  AVANT := NEW_RGN; APRES := NEW_RGN; DIFF := NEW_RGN;
  if VUE then PARTIE_VISIBLE ( THE_WINDOW, AVANT ); end if;  --| SA PARTIE VISIBLE AVANT
  DETACHE ( THE_WINDOW ); ATTACHE ( THE_WINDOW, APRES_QUI );
  if VUE then
    PARTIE_VISIBLE ( THE_WINDOW, APRES );                    --| ET APRES
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    DIFF_RGN ( APRES, AVANT, DIFF );                         --| CE QU'ELLE MONTRE DE PLUS (AVANCEE)
    PAINT_ONE ( THE_WINDOW, DIFF );
    DIFF_RGN ( AVANT, APRES, DIFF );                         --| CE QU'ELLE DECOUVRE (RECULEE)
    PAINT_BEHIND ( SUIVANTE, DIFF );
    TOUTES_VISIBILITES;
  end if;
  DISPOSE_RGN ( AVANT ); DISPOSE_RGN ( APRES ); DISPOSE_RGN ( DIFF );
  CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
end SEND_BEHIND;
--|#################################################################################################
--|       FUNCTION FRONT_WINDOW
function FRONT_WINDOW return WINDOW is                       --| LOT 6N : LA PREMIERE FENETRE VISIBLE DE LA
begin                                                        --| TACHE COURANTE (UNE FENETRE CACHEE ETAIT
  return PREMIERE_VISIBLE( NOYAU.CUR_TSK );                  --| RENDUE ; INSIDE MACINTOSH I-286)
```


`FIND_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1113 de ton commit. **Ancre :** `LIEU := CALL_HIT ( WINDOW(FE), THE_PT );`

Bloc à remplacer :
```ada
    LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
```
Bloc à insérer :
```ada
    if FE.all.all.O.VISIBLE then                             --| LOT 6N : UNE FENETRE CACHEE EST IGNOREE
      LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
    else
      LIEU := IN_DESK;
    end if;
```


`MOVE_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1180–1212 de ton commit (33 lignes, voir le patch). **Ancre :** `WREC : WINDOW_REC renames THE_WINDOW.all.all.O;`

Bloc à insérer à la place :
```ada
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  ORIGINE   : POINT;                                         --| ORIGINE LOCALE, QUI PORTE LE DEFILEMENT DU CONTENU
  ANCIEN_HG : POINT;
  MAJ       : RGN_HDL;
  BROUILLEE : RGN_HDL;
begin
  if THE_WINDOW = null then return; end if;
  if FRONT then SELECT_WINDOW ( THE_WINDOW ); end if;
  SAVE_OLD     ( THE_WINDOW );                               --| CONSERVER LA STRUCTURE ET LE CONTENU AVANT DEPLACEMENT
  SET_PORT ( THE_WINDOW.all.all.O.PORT );                    --| PASSER AU PORT FENETRE
  ORIGINE := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT.TOP_LEFT;
  ANCIEN_HG := LOCAL_TO_GLOBAL ( ORIGINE );
  MOVE_PORT_TO ( PT_GLOBAL );                                --| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
  SET_ORIGIN ( ORIGINE );                                    --| LA RETABLIR (UNE FENETRE DEFILEE GARDE SA POSITION)
  MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;
  OFFSET_RGN ( MAJ, PT_GLOBAL - ANCIEN_HG );                 --| LOT 6N : LA MISE A JOUR, GLOBALE, SUIT LA
  SET_PORT ( SAVE_PORT );                                    --| FENETRE (ELLE ETAIT DECALEE DU COIN, PAS
  CALL_CALC ( THE_WINDOW );                                  --| DU DEPLACEMENT)
  if not THE_WINDOW.all.all.O.VISIBLE then                   --| LOT 6N : UNE FENETRE CACHEE N'EST PAS
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );  --| DESSINEE (SA PLACE ETAIT BLANCHIE ET
    return;                                                  --| REPEINTE)
  end if;
  BROUILLEE := NEW_RGN;
  UNION_RGN ( OLDSTRUCTURE, THE_WINDOW.all.all.O.STRUC_RGN, BROUILLEE );  --| L'ANCIENNE STRUCTURE PLUS LA NOUVELLE
  SET_PORT ( PGFENETRES );
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );              --| REMETTRE LE CLIP AU MAX
  CLIP_ABOVE ( THE_WINDOW );                                 --| ENLEVER LES REGIONS DE FENETRES COUVRANTES
  FILL_RGN ( BROUILLEE, PAT_WHITE );                         --| BLANCHIR LA REGION BROUILLEE
  SET_PORT ( SAVE_PORT );
  SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_BEHIND ( THE_WINDOW, BROUILLEE );                    --| REPEINDRE LA FENETRE ET AU DESSOUS
  CALC_VIS_BEHIND ( THE_WINDOW, BROUILLEE );                 --| RECALCULER LA VISIBILITE
  DISPOSE_RGN ( BROUILLEE );
```


`DRAG_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1217–1249 de ton commit (33 lignes, voir le patch). **Ancre :** `SAVE_PORT : GRAF_PORT := GET_PORT;`

Bloc à insérer à la place :
```ada
  SAVE_PORT   : constant GRAF_PORT := GET_PORT;
  CONTOUR     : RGN_HDL;
  OFFSETPOINT                 : POINT;
begin
  if not GLOBALES.CUR_MODIFIERS( ALT ) then                  --| AVEC COMMANDE, ELLE N'EST PAS CHOISIE
    SELECT_WINDOW ( THE_WINDOW );
  end if;
  SET_PORT ( PGFENETRES );                                   --| AU PORT DU GESTIONNAIRE DES FENETRES
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );
  CONTOUR := NEW_RGN;                                        --| LOT 6N : ALLOUE AVANT DE LIRE LA FICHE
  COPY_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, CONTOUR );      --| LE CONTOUR DE LA FENETRE A TIRER
  OFFSETPOINT := DRAG_GRAY_RGN ( CONTOUR, GLOBAL_TO_LOCAL ( START_PT ), BOUNDS_RECT, BOUNDS_RECT, NO_CONSTRAINT, NULL_ADDRESS );
  DISPOSE_RGN ( CONTOUR );
  if OFFSETPOINT /= (-32768,-32768) and then ( (OFFSETPOINT.H /= 0) or (OFFSETPOINT.V /= 0) ) then
    declare
      HG_GLOBAL : POINT;
    begin
      SET_PORT ( THE_WINDOW.all.all.O.PORT );                --| LIEU GLOBAL DU POINT HAUT GAUCHE DE LA FENETRE
      HG_GLOBAL := LOCAL_TO_GLOBAL ( THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT.TOP_LEFT );
      SET_PORT ( PGFENETRES );
      MOVE_WINDOW ( THE_WINDOW, HG_GLOBAL+OFFSETPOINT, FALSE );
    end;
```


`GROW_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1255–1310 de ton commit (56 lignes, voir le patch). **Ancre :** `function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT`

Bloc à insérer à la place :
```ada
function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT is  --| LOT 6N : LA TAILLE EST CELLE DU DEPART
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| PLUS LE DEPLACEMENT DE LA SOURIS DEPUIS
  RPG       : constant RECT := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT;  --| START_PT, BORNEE PAR SIZE_RECT (INSIDE
  DEPART    : constant POINT := RPG.BOT_RIGHT - RPG.TOP_LEFT;  --| MACINTOSH I-289). ELLE ETAIT CUMULEE PAS
  ACTUELLE  : POINT := DEPART;                               --| A PAS ET BORNEE A CHAQUE PAS : UNE SOURIS
  VOULUE    : POINT;                                         --| PASSEE AU-DELA DU MAXIMUM NE RETROUVAIT
  P         : POINT;                                         --| PLUS LE COIN DE LA FENETRE. ELLE EST
                                                             --| RENDUE MEME SI ELLE NE CHANGE PAS (ECART)
  function BORNE ( X, MIN, MAX :SHORT ) return SHORT is
  begin
    if X > MAX then return MAX; end if;
    if X < MIN then return MIN; end if;
    return X;
  end BORNE;
begin
  CALL_GROW ( THE_WINDOW  );                                 --| TRACER LE CONTOUR DE CROISSANCE
  loop
    P := GET_MOUSE;                                          --| SUIVRE LA SOURIS
    VOULUE := ( V=> BORNE( DEPART.V + P.V - START_PT.V, SIZE_RECT.TOP_LEFT.V, SIZE_RECT.BOT_RIGHT.V ),
                H=> BORNE( DEPART.H + P.H - START_PT.H, SIZE_RECT.TOP_LEFT.H, SIZE_RECT.BOT_RIGHT.H ) );
    if VOULUE /= ACTUELLE then
      CALL_GROW ( THE_WINDOW );                              --| EFFACER LE CONTOUR DE CROISSANCE
      SET_PORT ( THE_WINDOW.all.all.O.PORT ); PORT_SIZE ( VOULUE ); SET_PORT ( SAVE_PORT );  --| LA TAILLE DU PORT, JUSTE POUR LE CONTOUR
      CALL_GROW ( THE_WINDOW );                              --| RETRACER LE CONTOUR DE CROISSANCE
      ACTUELLE := VOULUE;
    end if;
    exit when  (not EVENTS.WAIT_MOUSE_UP);                   --| CONTINUER SI LE BOUTON EST TOUJOURS PRESSE
  end loop;
  CALL_GROW ( THE_WINDOW );                                  --| EFFACER LE CONTOUR DE CROISSANCE
  SET_PORT ( THE_WINDOW.all.all.O.PORT ); PORT_SIZE ( DEPART );  --| RESTITUER LA TAILLE INITIALE DU PORT
  SET_PORT      ( SAVE_PORT );                               --| RESTAURER LE PORT COURANT
  return ACTUELLE;
```
