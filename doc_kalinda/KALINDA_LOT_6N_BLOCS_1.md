# KALINDA — Lot 6n : les blocs (1/3)

Suite de `KALINDA_LOT_6N.md` (6n.4). Les numéros de ligne se rapportent à ton commit `01f52e2`.

## 6n.4 Les blocs

### `src/impl_sys/kalinda-windows-impl.adb`

La table : l'entrée 43…

`src/impl_sys/kalinda-windows-impl.adb`, lignes 97–100 de ton commit. **Ancre :** `procedure INTERACTIVE_TSK_WINS_IN_FRONT;`

Bloc à remplacer :
```ada
  procedure INTERACTIVE_TSK_WINS_IN_FRONT;                   --| (42)


  WINDOWS_TOC                 :constant DISPATCH.TOC ( 0..42 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  procedure INTERACTIVE_TSK_WINS_IN_FRONT;                   --| (42)
  procedure DISPOSE_TASK_WINDOWS;                            --| (43) LOT 6N : INTERNE, POUR LE
                                                             --| SEGMENT_LOADER (HORS DE kalinda.ads)


  WINDOWS_TOC :constant DISPATCH.TOC ( 0..43 ) := (          --| TABLE DE SAUT
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 126–129 de ton commit. **Ancre :** `CALC_VIS'ADDRESS, CALC_VIS_BEHIND'ADDRESS,`

Bloc à remplacer :
```ada
                    -- 40  A  42
                    CALC_VIS'ADDRESS,             CALC_VIS_BEHIND'ADDRESS,
                    INTERACTIVE_TSK_WINS_IN_FRONT'ADDRESS
                    );
```
Bloc à insérer :
```ada
  -- 40 A 43
  CALC_VIS'ADDRESS, CALC_VIS_BEHIND'ADDRESS,
  INTERACTIVE_TSK_WINS_IN_FRONT'ADDRESS, DISPOSE_TASK_WINDOWS'ADDRESS
  );
```


Le diamètre des coins ronds selon la variante, avant les procédures de définition :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 203 de ton commit. **Ancre :** `--|--------------------------------------------------------------------------------------- (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--|-------------------------------------------------------------------------------------------------
--| FUNCTION DIAMETRE
function DIAMETRE ( VAR_CODE :SHORT ) return SHORT is        --| LOT 6N : LE DIAMETRE DES COINS D'UNE
  type TABLE is array ( SHORT range 0 .. 7 ) of SHORT;       --| FENETRE A COINS RONDS (PROC_ID 16 A 23,
  D : constant TABLE := ( 16, 4, 6, 8, 10, 12, 20, 24 );     --| INSIDE MACINTOSH I-273, rDocProc)
begin
  return D( ( VAR_CODE - ROUND_CORNER ) mod 8 );
end DIAMETRE;
```


La déclaration du tracé à coins ronds :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 222 de ton commit. **Ancre :** `procedure STD_DRAW_CADRE; pragma INLINE(STD_DRAW_CADRE);`

Bloc à remplacer :
```ada
  procedure STD_DRAW_CADRE;             pragma INLINE(STD_DRAW_CADRE);
```
Bloc à insérer :
```ada
  procedure STD_DRAW_CADRE;             pragma INLINE(STD_DRAW_CADRE);
  procedure STD_DRAW_RONDE;                                  --| LOT 6N
```


Le titre d'une fenêtre document, relu dans la fiche :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 338 de ton commit. **Ancre :** `DRAW_TEXT ( NOM.T'ADDRESS, 0, NOM.E );`

Bloc à remplacer :
```ada
                  DRAW_TEXT   ( NOM.T'ADDRESS, 0, NOM.E );   --| DESSINER LE TITRE AVEC CETTE DECOUPE
```
Bloc à insérer :
```ada
  DRAW_TEXT ( FE.all.all.O.TITLE.all.all.T'ADDRESS, 0, FE.all.all.O.TITLE.all.all.E );  --| DESSINER LE TITRE AVEC CETTE DECOUPE (LOT 6N :
                                                             --| RELU APRES LES ALLOCATIONS, NOM POUVAIT
                                                             --| VISER UN BLOC DEPLACE)
```


Le cadre simple et le cadre ombré, autour du contenu :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 356–370 de ton commit. **Ancre :** `begin HIDE_CURSOR;`

Bloc à remplacer :
```ada
  begin HIDE_CURSOR;
    if VAR_CODE  = SIMPLE_FRAME then
      declare RGF   : RECT:= ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT-1, H=> 0), RPG.BOT_RIGHT+(2,2));  --| COORDONNEES DU RECTANGLE A HABILLER
      begin FRAME_RECT ( RGF ); end;                         --| ENCADRER LE RECTANGLE DE FENETRE

    elsif VAR_CODE  = SHADED_FRAME then
      declare
        RGF : RECT:= ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT-1, H=> 0), RPG.BOT_RIGHT+(2,2));  --| COORDONNEES DU RECTANGLE A HABILLER
      begin
        FRAME_RECT ( RGF );                                  --| ENCADRER LE RECTANGLE DE FENETRE
        MOVE_TO ( (V=> RGF.TOP_LEFT.V+1, H=> RGF.BOT_RIGHT.H) );  --| SURLIGNAGE DU COTE DROIT
        LINE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.BOT_RIGHT.H) );
        MOVE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.TOP_LEFT.H+1) );  --| SURLIGNAGE DU BAS
        LINE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.BOT_RIGHT.H) );
      end;
```
Bloc à insérer :
```ada
    RGF      : constant RECT := ( RPG.TOP_LEFT - (1,1), RPG.BOT_RIGHT + (1,1) );  --| LOT 6N : LE CADRE A LA PLACE DE LA
  begin HIDE_CURSOR;                                         --| STRUCTURE (IL PARTAIT DE 18 POINTS
    if VAR_CODE = SIMPLE_FRAME then                          --| PLUS HAUT ET SUR LA PREMIERE COLONNE DU
      FRAME_RECT ( RGF );                                    --| CONTENU : LES BORDS HAUT ET GAUCHE
                                                             --| MANQUAIENT)
    elsif VAR_CODE  = SHADED_FRAME then
      FRAME_RECT ( RGF );                                    --| CADRE PUIS OMBRE D'UN POINT A DROITE ET
      MOVE_TO ( (V=> RGF.TOP_LEFT.V+1, H=> RGF.BOT_RIGHT.H) );  --| EN BAS, DANS LA STRUCTURE
      LINE_TO ( RGF.BOT_RIGHT );
      MOVE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.TOP_LEFT.H+1) );
      LINE_TO ( RGF.BOT_RIGHT );
```


Le tracé à coins ronds, après `STD_DRAW_CADRE` :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 382 de ton commit. **Ancre :** `end STD_DRAW_CADRE;`

Bloc à remplacer :
```ada
  end STD_DRAW_CADRE;
```
Bloc à insérer :
```ada
  end STD_DRAW_CADRE;
                                                             --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
                                                             --| PROCEDURE STD_DRAW_RONDE
  procedure STD_DRAW_RONDE is                                --| LOT 6N : FENETRE A COINS RONDS : LE
    RGF      : constant RECT := ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT + (1,1) );  --| CONTOUR ARRONDI, UNE BARRE DE TITRE
    D        : constant SHORT := DIAMETRE( VAR_CODE );       --| NOIRE ET LE TITRE EN BLANC QUAND ELLE
    BARRE    : RGN_HDL := NEW_RGN;                           --| EST ACTIVE, BLANCHE ET LE TITRE EN NOIR
    HAUT     : RGN_HDL := NEW_RGN;                           --| SINON ; LA CASE DE FERMETURE COMME UNE
    STRUC    : constant RGN_HDL := FE.all.all.O.STRUC_RGN;   --| FENETRE DOCUMENT
    TITRE    : constant STRING_HDL := FE.all.all.O.TITLE;
    ALLUMEE  : constant BOOLEAN := FE.all.all.O.HILITED;
    MODE     : constant TRANSFER_MODE := PGFENETRES.all.all.O.TX_MODE;
  begin HIDE_CURSOR;
    RECT_RGN ( HAUT, ( RGF.TOP_LEFT, (V=> RPG.TOP_LEFT.V, H=> RGF.BOT_RIGHT.H) ) );
    SECT_RGN ( STRUC, HAUT, BARRE );                         --| LA BARRE DE TITRE, ARRONDIE EN HAUT
    if ALLUMEE then FILL_RGN ( BARRE, PAT_BLACK ); end if;
    FRAME_ROUND_RECT ( RGF, D, D );
    MOVE_TO ( RPG.TOP_LEFT + (V=> -1, H=> 0) );              --| TRAIT DU BAS DE LA BARRE DE TITRE
    LINE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );
    if STRS."/=" ( TITRE, null ) and then TITRE.all.all.E /= 0 then
      declare
        L : constant SHORT := TEXT_WIDTH ( TITRE.all.all.T'ADDRESS, 0, TITRE.all.all.E );
      begin
        MOVE_TO ( (V=> RGF.TOP_LEFT.V+13, H=> (RGF.TOP_LEFT.H + RGF.BOT_RIGHT.H) / 2 - L / 2) );
        if ALLUMEE then TEXT_MODE ( SRC_BIC ); else TEXT_MODE ( SRC_OR ); end if;
        DRAW_TEXT ( TITRE.all.all.T'ADDRESS, 0, TITRE.all.all.E );
        TEXT_MODE ( MODE );
      end;
    end if;
    if ALLUMEE and FE.all.all.O.GO_AWAY_FLAG then            --| LA CASE DE FERMETURE, BLANCHE
      declare
        RG : RECT := ( RGF.TOP_LEFT+(V=> 3, H=> 8), RGF.TOP_LEFT+(V=> 16, H=> 21) );
      begin
        FILL_RECT ( RG, PAT_WHITE ); INSET_RECT ( RG, (1,1) ); FRAME_RECT ( RG );
      end;
    end if;
    DISPOSE_RGN ( BARRE ); DISPOSE_RGN ( HAUT );
    SHOW_CURSOR;
  end STD_DRAW_RONDE;
```


Son appel dans `STD_DRAW_PROC` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 398–399 de ton commit. **Ancre :** `elsif (VAR_CODE = ROUND_CORNER) then`

Bloc à remplacer :
```ada
  elsif  (VAR_CODE = ROUND_CORNER)  then
    null;
```
Bloc à insérer :
```ada
  elsif (VAR_CODE >= ROUND_CORNER) then                      --| LOT 6N : COINS RONDS (16 A 23)
    if (ZF = WHOLE) then
      STD_DRAW_RONDE;
    elsif (ZF = IN_CLOSE) and then (WREC.GO_AWAY_FLAG) and then (WREC.HILITED) then
      STD_DRAW_GO_AWAY;
    end if;
```


`STD_HIT_PROC`, sans changement de port, et le point dans la structure ronde :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 415–466 de ton commit (52 lignes, voir le patch). **Ancre :** `function STD_HIT_PROC ( FE :WINDOW; PT :POINT ) return WIN_ZONE is`

Bloc à insérer à la place :
```ada
function STD_HIT_PROC ( FE :WINDOW; PT :POINT ) return WIN_ZONE is  --| LOT 6N : PAR LES REGIONS GLOBALES, POUR
  WREC     : WINDOW_REC renames FE.all.all.O;                --| TOUTES LES VARIANTES (POUR LES CADRES
  VAR_CODE : constant SHORT := SHORT(WREC.VAR_CODE);         --| SIMPLES ET D'ALERTE, LE PORT COURANT
  SRECT    : constant RECT := WREC.STRUC_RGN.all.all.E;      --| DEVENAIT CELUI DE LA FENETRE, POUR UN
begin                                                        --| TEST DANS SA REGION VISIBLE)
  if not PT_IN_RGN ( PT, WREC.STRUC_RGN ) then return IN_DESK; end if;  --| HORS DE LA STRUCTURE (COINS RONDS
                                                             --| COMPRIS) : BUREAU
  if VAR_CODE = DOCUMENT or VAR_CODE = DOCUMENT_NO_GROW or VAR_CODE >= ROUND_CORNER then
    if (PT.V - SRECT.TOP_LEFT.V < DRAG_BAR_HEIGHT) then      --| LE POINTE EST DANS LA BARRE DE TIRAGE
      if (WREC.GO_AWAY_FLAG) then                            --| S'IL Y A UNE CASE DE FERMETURE
        declare
          RG : RECT:= (SRECT.TOP_LEFT+(V=> 4, H=> 9), SRECT.TOP_LEFT+(V=> 15, H=> 20));  --| CALCULER LE RECTANGLE DE LA CASE DE FERMETURE
        begin
          if PT_IN_RECT ( PT, RG ) then return IN_CLOSE; end if;  --| LE POINTE EST DANS LA CASE DE FERMETURE
        end;
      end if;
      return IN_DRAG;                                        --| SINON DANS LA BARRE DE TRACTION
    end if;
    if (VAR_CODE = DOCUMENT) then
      declare D : POINT := SRECT.BOT_RIGHT - PT;             --| LA CASE DE RETAILLE D'ABORD : ELLE EST DANS LE CONTENU
      begin
        if (D.V <= (SCROLLER_WIDTH +1)) and (D.H <= (SCROLLER_WIDTH +1)) then  --| LES 16 x 16 POINTS DU COIN, TRAITS COMPRIS
          return IN_GROW;
        end if;
      end;
    end if;
  end if;
  if PT_IN_RGN ( PT, WREC.CONT_RGN ) then                    --| REGION DE CONTENU, GLOBALE COMME PT
    return IN_CONTENT;
```


`STD_CALC_PROC`, sans `renames` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 478–484 de ton commit. **Ancre :** `WREC : WINDOW_REC renames FE.all.all.O;`

Bloc à remplacer :
```ada
  WREC    : WINDOW_REC        renames FE.all.all.O;
  VAR_CODE          : SHORT   := SHORT(WREC.VAR_CODE);
  RPG     : RECT    := WREC.PORT.all.all.O.PORT_RECT;        --| RECTANGLE DU PORT EN COORDONNEES GLOBALES (INITIALISE EN COORDONNEES LOCALES)
  SRECT   : RECT;                                            --| RECTANGLE EXTERIEUR DE FENETRE;
  SAVE_PORT         : GRAF_PORT         := GET_PORT;
begin
  SET_PORT ( WREC.PORT );
```
Bloc à insérer :
```ada
  VAR_CODE  : constant SHORT := SHORT(FE.all.all.O.VAR_CODE);
  RPG       : RECT := FE.all.all.O.PORT.all.all.O.PORT_RECT;  --| RECTANGLE DU PORT EN COORDONNEES GLOBALES (INITIALISE EN COORDONNEES LOCALES)
  SRECT     : RECT;                                          --| RECTANGLE EXTERIEUR DE FENETRE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  REG       : RGN_HDL;
begin
  SET_PORT ( FE.all.all.O.PORT );
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 492–493 de ton commit. **Ancre :** `elsif VAR_CODE = ROUND_CORNER then`

Bloc à remplacer :
```ada
  elsif VAR_CODE = ROUND_CORNER then
    null;
```
Bloc à insérer :
```ada
  elsif VAR_CODE >= ROUND_CORNER then                        --| LOT 6N : COINS RONDS (LA STRUCTURE ETAIT
    SRECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1) );  --| UN RECTANGLE NON INITIALISE)
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 505–506 de ton commit. **Ancre :** `RECT_RGN ( WREC.CONT_RGN, RPG );`

Bloc à remplacer :
```ada
  RECT_RGN ( WREC.CONT_RGN, RPG );                           --| METTRE LA REGION DE CONTENU AU CADREPORT GLOBALISE
  RECT_RGN ( WREC.STRUC_RGN, SRECT );                        --| ET LA REGION DE STRUCTURE A CE RECTANGLE EXTERIEUR
```
Bloc à insérer :
```ada
  REG := FE.all.all.O.CONT_RGN;
  RECT_RGN ( REG, RPG );                                     --| METTRE LA REGION DE CONTENU AU CADREPORT GLOBALISE
  REG := FE.all.all.O.STRUC_RGN;
  if VAR_CODE >= ROUND_CORNER then                           --| LE RECTANGLE ARRONDI, ENREGISTRE DANS LE
    if REG.all.all.E /= SRECT then                           --| PORT DES FENETRES, SEULEMENT QUAND LE CADRE
    declare                                                  --| CHANGE : L'ENREGISTREMENT ALLOUE, ET LE
      RR : RGN_HDL := NEW_RGN;                               --| CALCUL EST APPELE PAR CLIP_ABOVE AU MILIEU
    begin                                                    --| D'AUTRES ROUTINES
      SET_PORT ( PGFENETRES );
      OPEN_RGN;
      FRAME_ROUND_RECT ( SRECT, DIAMETRE( VAR_CODE ), DIAMETRE( VAR_CODE ) );
      CLOSE_RGN ( RR );
      SET_PORT ( SAVE_PORT );
      COPY_RGN ( RR, REG );
      DISPOSE_RGN ( RR );
    end;
    end if;
  else
    RECT_RGN ( REG, SRECT );                                 --| ET LA REGION DE STRUCTURE A CE RECTANGLE EXTERIEUR
  end if;
```


`STD_GROW_PROC`, le stylo gardé :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 516–545 de ton commit (30 lignes, voir le patch). **Ancre :** `procedure STD_GROW_PROC ( FE :WINDOW ) is`

Bloc à insérer à la place :
```ada
procedure STD_GROW_PROC ( FE :WINDOW ) is                    --| LOT 6N : LE CONTOUR SE TRACE AVEC LE STYLO
  VAR_CODE  : constant SHORT := SHORT(FE.all.all.O.VAR_CODE);  --| DU PORT DES FENETRES, GARDE ET RENDU (LE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| STYLO DE LA FENETRE RESTAIT EN GRIS ET
  RPG       : RECT := FE.all.all.O.PORT.all.all.O.PORT_RECT;  --| EN OU EXCLUSIF APRES UNE RETAILLE)
  PENS      : PEN_STATE;
begin
  if  (VAR_CODE  /= DOCUMENT)  then  return;  end if;        --| NE S'APPLIQUE QU'A FENDOCUMENT
  SET_PORT( FE.all.all.O.PORT );                             --| AU PORT FENETRE POUR LE LOCAL_TO_GLOBAL
  RPG := ( LOCAL_TO_GLOBAL ( RPG.TOP_LEFT ), LOCAL_TO_GLOBAL ( RPG.BOT_RIGHT ) );
  SET_PORT ( PGFENETRES );                                   --| AU PORT FENETRES POUR LE TRACE DE CONTOUR
  PENS := GET_PEN_STATE;
  PEN_PAT ( GLOBALES.DRAG_PATTERN ); PEN_MODE ( SRC_XOR ); PEN_SIZE ( 1, 1 );  --| TRACE EN INVERSION GRISE DE TAILLE 1
  declare
    RFG  : RECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1));  --| RECTANGLE ENGLOBANT DE FENETRE EN COORDONNEES GLOBALES
    HTMP : SHORT := RPG.BOT_RIGHT.H - SCROLLER_WIDTH -1;
    VTMP : SHORT := RPG.BOT_RIGHT.V - SCROLLER_WIDTH -1;
  begin
    FRAME_RECT ( RFG );                                      --| ENCADRER LE RECTANGLE DE FENETRE
    MOVE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.TOP_LEFT.H) );  --| TRAIT DU BAS DE LA BARRE DE TIRAGE
    LINE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );
    MOVE_TO ( (V=> RPG.TOP_LEFT.V, H=> HTMP) );              --| DIVISION DE DEFILEMENT COTE DROIT
    LINE_TO ( (V=> RPG.BOT_RIGHT.V-1, H=> HTMP) );
    MOVE_TO ( (V=> VTMP, H=> RPG.TOP_LEFT.H) );              --| DIVISION DE DEFILEMENT EN BAS
    LINE_TO ( (V=> VTMP, H=> RPG.BOT_RIGHT.H-1) );
  end;
  SET_PEN_STATE ( PENS );
  SET_PORT ( SAVE_PORT );
```


Les fonctions internes de la liste et de l'activation (`PREMIERE_VISIBLE`, `ACTIVE_DE`, `DANS_LA_LISTE`, `PRECEDENTE_DE`, `DERNIERE`, `DETACHE`, `ATTACHE`, `PARTIE_VISIBLE`, `TOUTES_VISIBILITES`, `CHANGE_D_ACTIVE`, qui n'allume que pour le programme au premier plan, `CACHE`, `MONTRE`, `DISPOSE_TASK_WINDOWS`), puis `NEW_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 593–701 de ton commit (109 lignes, voir le patch). **Ancre :** `function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING;`

Bloc à insérer à la place :
```ada
use WINS;

--|-------------------------------------------------------------------------------------------------
--| LOT 6N : FONCTIONS INTERNES DE LA LISTE. UNE FENETRE CACHEE RESTE DANS LA LISTE, A SA PLACE, MAIS
--| ELLE EST IGNOREE PARTOUT : FRONT_WINDOW, FIND_WINDOW, LES REGIONS VISIBLES, LES DECOUPES.
function PREMIERE_VISIBLE ( T :NOYAU.TSK ) return WINDOW is  --| LA PREMIERE FENETRE VISIBLE DE LA TACHE T
  FE : WINS.HDL := WIN_LIST;                                 --| (CELLE QUI DOIT ETRE ALLUMEE ET ACTIVE)
begin
  while FE /= null loop
    if FE.all.all.O.VISIBLE and then FE.all.all.O.OWNER = T then
      return WINDOW( FE );
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  return null;
end PREMIERE_VISIBLE;

function ACTIVE_DE ( T :NOYAU.TSK ) return WINDOW is         --| LA FENETRE ALLUMEE DE LA TACHE T (LA
  FE : WINS.HDL := WIN_LIST;                                 --| PREMIERE ; APRES BRING_TO_FRONT, CE N'EST
begin                                                        --| PLUS FORCEMENT LA PREMIERE VISIBLE)
  while FE /= null loop
    if FE.all.all.O.HILITED and then FE.all.all.O.OWNER = T then
      return WINDOW( FE );
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  return null;
end ACTIVE_DE;

function DANS_LA_LISTE ( W :WINDOW ) return BOOLEAN is
  FE : WINS.HDL := WIN_LIST;
begin
  while FE /= null loop
    if WINDOW( FE ) = W then return TRUE; end if;
    FE := FE.all.all.NEXT;
  end loop;
  return FALSE;
end DANS_LA_LISTE;

function PRECEDENTE_DE ( W :WINDOW ) return WINDOW is        --| CELLE QUI PRECEDE W (NULL : W EST EN TETE)
  FE : WINS.HDL := WIN_LIST;
begin
  if WINDOW( FE ) = W then return null; end if;
  while FE.all.all.NEXT /= WINS.HDL( W ) loop
    FE := FE.all.all.NEXT;
  end loop;
  return WINDOW( FE );
end PRECEDENTE_DE;

function DERNIERE return WINDOW is
  FE : WINS.HDL := WIN_LIST;
begin
  if FE = null then return null; end if;
  while FE.all.all.NEXT /= null loop
    FE := FE.all.all.NEXT;
  end loop;
  return WINDOW( FE );
end DERNIERE;

procedure DETACHE ( W :WINDOW ) is                           --| RETIRE W DE LA LISTE (ELLE Y EST)
  P : constant WINDOW := PRECEDENTE_DE( W );
begin
  if P = null then
    WIN_LIST := W.all.all.NEXT;
  else
    P.all.all.NEXT := W.all.all.NEXT;
  end if;
  W.all.all.NEXT := null;
end DETACHE;

procedure ATTACHE ( W :WINDOW; APRES :WINDOW ) is            --| MET W DERRIERE APRES (NULL : EN TETE)
begin
  if APRES = null then
    W.all.all.NEXT := WIN_LIST; WIN_LIST := WINS.HDL( W );
  else
    W.all.all.NEXT := APRES.all.all.NEXT; APRES.all.all.NEXT := WINS.HDL( W );
  end if;
end ATTACHE;

procedure PARTIE_VISIBLE ( W :WINDOW; R :in out RGN_HDL ) is  --| R : LA STRUCTURE DE W HORS DES FENETRES
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| VISIBLES DE DEVANT (GLOBALE)
begin
  SET_PORT ( PGFENETRES );
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT ); CLIP_ABOVE ( W );
  SECT_RGN ( W.all.all.O.STRUC_RGN, PGFENETRES.all.all.O.CLIP_RGN, R );
  SET_PORT ( SAVE_PORT );
end PARTIE_VISIBLE;

procedure TOUTES_VISIBILITES is                              --| LES REGIONS VISIBLES DE TOUTES LES FENETRES
begin
  CALC_VIS_BEHIND ( WINDOW( WIN_LIST ), null );
end TOUTES_VISIBILITES;

procedure CHANGE_D_ACTIVE ( T :NOYAU.TSK; ANCIENNE :WINDOW; ANCIENNE_EXISTE :BOOLEAN ) is  --| APRES UNE OPERATION : SI LA PREMIERE
  NOUVELLE : constant WINDOW := PREMIERE_VISIBLE( T );       --| FENETRE VISIBLE DE T N'EST PAS L'ANCIENNE
begin                                                        --| FENETRE ALLUMEE (ACTIVE_DE, PRISE AVANT
  if NOUVELLE = ANCIENNE then return; end if;                --| L'OPERATION), ETEINDRE ET DESACTIVER
  if ANCIENNE /= null and ANCIENNE_EXISTE then               --| L'ANCIENNE (SI ELLE EST ENCORE DANS LA
                                                             --| LISTE), ALLUMER ET ACTIVER LA NOUVELLE
                                                             --| (INSIDE MACINTOSH I-281 A I-285)
    HILITE_WINDOW ( ANCIENNE, FALSE ); INDIQUE_DEACTIVE ( ANCIENNE );
  end if;
  if NOUVELLE /= null and then T = GLOBALES.INTERACTIVE_TSK then  --| UN PROGRAMME EN ARRIERE-PLAN N'ALLUME
    HILITE_WINDOW ( NOUVELLE, TRUE ); INDIQUE_ACTIVATE ( NOUVELLE );  --| RIEN : SA FENETRE DE DEVANT LE SERA
  end if;                                                    --| QUAND IL REVIENDRA DEVANT
end CHANGE_D_ACTIVE;

procedure CACHE ( W :WINDOW; ACTIVER :BOOLEAN ) is           --| CACHER W ; AVEC ACTIVER (HIDE_WINDOW), SI
  T         : constant NOYAU.TSK := W.all.all.O.OWNER;       --| ELLE ETAIT LA FENETRE ACTIVE, ELLE EST
  ANCIENNE  : constant WINDOW := ACTIVE_DE( T );             --| ETEINTE ET DESACTIVEE, ET LA PREMIERE
  EN_TETE   : constant BOOLEAN := PREMIERE_VISIBLE( T ) = W;
  NOUVELLE  : WINDOW := null;                                --| VISIBLE DE DERRIERE PASSE DEVANT ELLE, ET
  BROUILLEE : RGN_HDL := NEW_RGN;                            --| EST ALLUMEE ET ACTIVEE (INSIDE MACINTOSH
  DEBUT     : WINDOW := W;                                   --| I-283). SANS ACTIVER (SHOW_HIDE), NI
  VIS       : RGN_HDL;                                       --| ALLUMAGE NI ACTIVATION
  use GLOBALES;
begin
  if W = WIN_ACTIVATE then CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE := null; end if;  --| UNE ACTIVATION EN ATTENTE EST RETIREE
  PARTIE_VISIBLE ( W, BROUILLEE );
  W.all.all.O.VISIBLE := FALSE;
  if ACTIVER then W.all.all.O.HILITED := FALSE; end if;
  VIS := W.all.all.O.PORT.all.all.O.VIS_RGN;
  SET_EMPTY_RGN ( VIS );                                     --| PLUS RIEN N'EST VISIBLE
  if ACTIVER and EN_TETE then                                --| ELLE ETAIT LA PREMIERE VISIBLE
    NOUVELLE := PREMIERE_VISIBLE( T );
    if NOUVELLE /= null then
      DETACHE ( NOUVELLE ); ATTACHE ( NOUVELLE, PRECEDENTE_DE( W ) );  --| JUSTE DEVANT LA FENETRE CACHEE
      DEBUT := NOUVELLE;
    end if;
  end if;
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_BEHIND ( DEBUT, BROUILLEE );                         --| REPEINDRE CE QUI ETAIT SOUS LA FENETRE
  TOUTES_VISIBILITES;
  DISPOSE_RGN ( BROUILLEE );
  if ACTIVER then
    CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
  end if;
end CACHE;

procedure MONTRE ( W :WINDOW ) is                            --| MONTRER W, A SA PLACE DANS LA LISTE, SANS
  BROUILLEE : RGN_HDL := NEW_RGN;                            --| ALLUMAGE NI ACTIVATION
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
begin
  W.all.all.O.VISIBLE := TRUE;
  SET_PORT ( PGFENETRES );                                   --| LOT 5E : LA DECOUPE SE CALCULE DANS LE PORT
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );              --| DU GESTIONNAIRE DE FENETRES
  CLIP_ABOVE ( W );                                          --| DECOUPE HORS FENETRES DU DESSUS
  SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, W.all.all.O.STRUC_RGN, BROUILLEE );  --| LA REGION DE STRUCTURE VISIBLE A DESSINER
  CALC_VIS_BEHIND ( W, BROUILLEE );                          --| LES REGIONS VISIBLES DE LA FENETRE ET DE DERRIERE
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_ONE ( W, BROUILLEE );                                --| LA FENETRE ; SON CONTENU EXPOSE EN MISE A JOUR
  DISPOSE_RGN ( BROUILLEE );
  SET_PORT ( SAVE_PORT );
end MONTRE;

--|-------------------------------------------------------------------------------------------------
--| PROCEDURE DISPOSE_TASK_WINDOWS
procedure DISPOSE_TASK_WINDOWS is                            --| (43) LOT 6N : TOUTES LES FENETRES DE LA
  FE : WINS.HDL;                                             --| TACHE COURANTE, CACHEES COMPRISES (POUR
  W  : WINDOW;                                               --| LE SEGMENT_LOADER, A LA FIN D'UN
begin                                                        --| PROGRAMME : FRONT_WINDOW NE REND PLUS LES
  loop                                                       --| FENETRES CACHEES)
    FE := WIN_LIST;
    while FE /= null and then FE.all.all.O.OWNER /= NOYAU.CUR_TSK loop
      FE := FE.all.all.NEXT;
    end loop;
    exit when FE = null;
    W := WINDOW( FE );
    DISPOSE_WINDOW ( W );
  end loop;
end DISPOSE_TASK_WINDOWS;
--  FUNCTION  "="             ( W1, W2 :WINS.HDL)           RETURN BOOLEAN      RENAMES WINS."=";

--|#################################################################################################
--|       FUNCTION NEW_WINDOW
function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING;
                     VISIBLE : BOOLEAN := TRUE;
                     PROC_ID : SHORT := 0;
                     BEHIND : WINDOW := NO_WINDOW;
                     GO_AWAY_FLAG : BOOLEAN := TRUE;
                     REF_CON : MEMORY.HDL := null
                   ) return WINDOW is
  STRUC    : RGN_HDL := NEW_RGN;                             --| LOT 6N : TOUT CE QUI S'ALLOUE, AVANT LA
  CONT     : RGN_HDL := NEW_RGN;                             --| FICHE (UN renames DE LA FICHE A TRAVERS
  MAJ      : RGN_HDL := NEW_RGN;                             --| UNE ALLOCATION PEUT VISER UN BLOC
  NOM      : STRING_HDL := TOOL_UTILS.NEW_STRING( TITLE );   --| DEPLACE) ; LA REGION DE MISE A JOUR
  P        : GRAF_PORT;                                      --| EXISTE TOUJOURS
  ANCIENNE : constant WINDOW := ACTIVE_DE( NOYAU.CUR_TSK );
  W        : WINS.HDL;
  CODE     : SBYTE;
begin
  if ( PROC_ID / 16 ) mod 16 = 1 then                        --| LOT 6N : 16 A 23, COINS RONDS (16 MOD 16
    CODE := SBYTE( ROUND_CORNER + PROC_ID mod 8 );           --| DONNAIT UNE FENETRE DOCUMENT)
  else
    CODE := SBYTE( PROC_ID mod 16 );
  end if;
  OPEN_PORT ( P );                                           --| OUVRE LE PORT DE LA FENETRE ET REND CE PORT COURANT
  PORT_SIZE ( (BOUNDS_RECT.BOT_RIGHT - BOUNDS_RECT.TOP_LEFT) );  --| RETAILLER LE PORT SUIVANT LA FENETRE DEMANDEE
  MOVE_PORT_TO ( BOUNDS_RECT.TOP_LEFT );                     --| DEPLACER LE PORT A L'EMPLACEMENT DE LA FENETRE
  SET_ORIGIN ( (0,0) );                                      --| METTRE LE TOP_LEFT A (0,0)
  W := WINS.NEW_HANDLE;
  W.all.all.O := (
    PORT         => P,
    KIND         => 0,
    VAR_CODE     => CODE,
    VISIBLE      => VISIBLE,
    HILITED      => FALSE,
    GO_AWAY_FLAG => GO_AWAY_FLAG,
    SPARE_FLAG   => FALSE,
    STRUC_RGN    => STRUC,
    CONT_RGN     => CONT,
    UPDATE_RGN   => MAJ,
    DEF_PROC     => STANDARD_WDEF_HDL,
    DATA_HDL     => null,
    TITLE        => NOM,
    TITLE_WIDTH  => 0,
    CONTROL_LIST => null,
    WINDOW_PIC   => null,
    REF_CON      => REF_CON,
    OWNER        => NOYAU.CUR_TSK
    );
  W.all.all.NEXT := null;
  if BEHIND = null then                                      --| DEVANT TOUTES LES AUTRES
    ATTACHE ( WINDOW(W), null );
  elsif DANS_LA_LISTE( BEHIND ) then                         --| DERRIERE BEHIND
    ATTACHE ( WINDOW(W), BEHIND );
  else                                                       --| BEHIND INCONNUE : AU FOND
    ATTACHE ( WINDOW(W), DERNIERE );
  end if;
  W.all.all.O.HILITED := VISIBLE and then PREMIERE_VISIBLE( NOYAU.CUR_TSK ) = WINDOW(W)  --| ALLUMEE D'EMBLEE SI ELLE DEVIENT LA
                         and then NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK;  --| (ET SI SON PROGRAMME EST DEVANT)
                                                             --| PREMIERE VISIBLE (CACHEE, ELLE NE CHANGE
  CALL_CALC ( WINDOW(W) );                                   --| RIEN A L'ACTIVATION)
  if VISIBLE then
    declare
      SAVE_PORT : constant GRAF_PORT := GET_PORT;
      SAVE_CLIP : RGN_HDL;
      VIS       : RGN_HDL;
    begin
      SET_PORT ( PGFENETRES );
      GET_CLIP ( SAVE_CLIP );
      CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );          --| LA DECOUPE DU GESTIONNAIRE DES FENETRES
      CLIP_ABOVE ( WINDOW(W) );                              --| HORS DES FENETRES DE DEVANT
      OFFSET_RGN ( STRUC, PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );  --| LA STRUC_RGN EN LOCAL DU PORT FENETRES
      FILL_RGN ( STRUC, PAT_WHITE );                         --| EFFACER EN BLANC TOUTE LA STRUCTURE
      OFFSET_RGN ( STRUC, - PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );  --| REMETTRE EN GLOBAL
      PEN_MODE ( SRC_COPY );
      CALL_DRAW ( WINDOW(W), WHOLE );                        --| DESSINER LE CADRE
      SET_CLIP ( SAVE_CLIP );                                --| RESTITUER LE CLIP
      DISPOSE_RGN ( SAVE_CLIP );                             --| LOT 6N : LA COPIE DONNEE PAR GET_CLIP
      CALC_VIS_BEHIND ( WINDOW(W), STRUC );                  --| LES REGIONS VISIBLES DERRIERE LA FENETRE, LA SIENNE COMPRISE
      VIS := P.all.all.O.VIS_RGN;
      COPY_RGN ( VIS, MAJ );                                 --| LA REGION VISIBLE EST A METTRE A JOUR
      OFFSET_RGN ( MAJ, - P.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );  --| EN COORDONNEES GLOBALES
      SET_PORT( SAVE_PORT );                                 --| RESTAURER LE PORT (CELUI DE LA FENETRE)
    end;
    CHANGE_D_ACTIVE ( NOYAU.CUR_TSK, ANCIENNE, TRUE );       --| L'ANCIENNE ETEINTE ET DESACTIVEE, LA
  else                                                       --| NOUVELLE ACTIVEE (SI ELLE EST DEVANT)
    declare
      VIS : RGN_HDL := P.all.all.O.VIS_RGN;
    begin
      SET_EMPTY_RGN ( VIS );                                 --| CACHEE : REGION VISIBLE VIDE
    end;
  end if;
```
