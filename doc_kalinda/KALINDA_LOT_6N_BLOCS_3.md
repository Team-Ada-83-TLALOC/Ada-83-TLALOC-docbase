# KALINDA — Lot 6n : les blocs (3/3)

Suite de `KALINDA_LOT_6N.md` (6n.4). Les numéros de ligne se rapportent à ton commit `01f52e2`.

## 6n.4 Les blocs (fin)

### `src/impl_sys/kalinda-windows-impl.adb` (fin)

`SIZE_WINDOW` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1331–1390 de ton commit (60 lignes, voir le patch). **Ancre :** `SAVE_PORT : GRAF_PORT := GET_PORT;`

Bloc à insérer à la place :
```ada
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  VAR_CODE  : SHORT;
  RP        : RECT;
begin
  if THE_WINDOW = null then return; end if;
  VAR_CODE := SHORT( THE_WINDOW.all.all.O.VAR_CODE );
  RP := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT;
  if RP.BOT_RIGHT - RP.TOP_LEFT = WIDTH_HEIGHT then return; end if;  --| RIEN A FAIRE SI L'ON NE CHANGE PAS LES DIMENSIONS
  SET_PORT ( THE_WINDOW.all.all.O.PORT );                    --| LOT 6N : LES INVALIDATIONS DANS LE PORT DE
  if VAR_CODE = DOCUMENT and F_UPDATE then                   --| LA FENETRE (ELLES SE FAISAIENT DANS LE
    INVAL_RECT ( ( ( V=> RP.TOP_LEFT.V, H=> RP.BOT_RIGHT.H - SCROLLER_WIDTH - 1 ), RP.BOT_RIGHT ) );  --| PORT COURANT, PEUT-ETRE CELUI D'UNE AUTRE
    INVAL_RECT ( ( ( H=> RP.TOP_LEFT.H, V=> RP.BOT_RIGHT.V - SCROLLER_WIDTH - 1 ), RP.BOT_RIGHT ) );  --| FENETRE) : LES BARRES ET LA CASE DE RETAILLE
  end if;
  SAVE_OLD  ( THE_WINDOW );                                  --| CONSERVER STRUCRGN ET CONTRGN D'AVANT MODIFICATION
  PORT_SIZE ( WIDTH_HEIGHT );                                --| RETAILLER LE PORT
  SET_PORT  ( SAVE_PORT );
  CALL_CALC ( THE_WINDOW );                                  --| RECALCULER LES REGIONS DE LA FENETRE
  if not THE_WINDOW.all.all.O.VISIBLE then                   --| CACHEE : RIEN A DESSINER
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
    return;
  end if;
  declare
    INTACTE    : RGN_HDL := NEW_RGN;                         --| LA PARTIE INTACTE, EN COORDONNEES GLOBALES
    COMPLEMENT : RGN_HDL := NEW_RGN;                         --| LE COMPLEMENT DE MISE A JOUR
    BROUILLEE  : RGN_HDL := NEW_RGN;
    AVANT      : RGN_HDL := NEW_RGN;                         --| LA MISE A JOUR D'AVANT (F_UPDATE FAUX)
    MAJ        : RGN_HDL := THE_WINDOW.all.all.O.UPDATE_RGN;
    CONT       : RGN_HDL := THE_WINDOW.all.all.O.CONT_RGN;
    STRUC      : RGN_HDL := THE_WINDOW.all.all.O.STRUC_RGN;
  begin
    COPY_RGN ( MAJ, AVANT );
    if (VAR_CODE = DOCUMENT) then                            --| LES BARRES ET LA CASE NE SONT PAS INTACTES :
      CONT.all.all.E.BOT_RIGHT := CONT.all.all.E.BOT_RIGHT - (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);  --| LE CONT_RGN, UN RECTANGLE, REDUIT POUR LE CALCUL
    end if;
    SECT_RGN ( CONT, OLDCONTENT, INTACTE );                  --| SI L'ON AGRANDIT, C'EST OLDCONTENT, SI L'ON RETRECIT C'EST CONTRGN
    if (VAR_CODE = DOCUMENT) then
      CONT.all.all.E.BOT_RIGHT := CONT.all.all.E.BOT_RIGHT + (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);
    end if;
    DIFF_RGN ( CONT, INTACTE, COMPLEMENT );                  --| LE NOUVEAU CONTENU MOINS LA PARTIE INTACTE
    DIFF_RGN ( INTACTE, MAJ, INTACTE );                      --| MOINS CE QUI EST DEJA EN MISE A JOUR
    UNION_RGN ( MAJ, COMPLEMENT, MAJ );                      --| MISE A JOUR AUGMENTEE DU COMPLEMENT
    UNION_RGN ( OLDSTRUCTURE, STRUC, BROUILLEE );            --| LA REUNION DES STRUCTURES
    DIFF_RGN ( BROUILLEE, INTACTE, BROUILLEE );              --| MOINS LA PARTIE INTACTE
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    PAINT_BEHIND ( THE_WINDOW, BROUILLEE );
    CALC_VIS_BEHIND ( THE_WINDOW, BROUILLEE );
    if not F_UPDATE then                                     --| LOT 6N : F_UPDATE FAUX, LA MISE A JOUR DE
      SECT_RGN ( AVANT, CONT, MAJ );                         --| LA FENETRE N'EST PAS AUGMENTEE (INSIDE
    end if;                                                  --| MACINTOSH I-290 ; F_UPDATE ETAIT IGNORE)
    DISPOSE_RGN ( INTACTE ); DISPOSE_RGN ( COMPLEMENT ); DISPOSE_RGN ( BROUILLEE ); DISPOSE_RGN ( AVANT );
  end;
```


`INVAL_RGN` et `VALID_RGN`, par une poignée locale :

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1431 de ton commit. **Ancre :** `UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );`

Bloc à remplacer :
```ada
        UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );  --| ACCUMULER DANS LA REGION DE MISE A JOUR, GLOBALE
```
Bloc à insérer :
```ada
        declare
          MAJ : RGN_HDL := WP.all.all.O.UPDATE_RGN;          --| LOT 6N : PAR UNE COPIE DE LA POIGNEE
        begin
          UNION_RGN ( TEMPRGN, MAJ, MAJ );                   --| ACCUMULER DANS LA REGION DE MISE A JOUR, GLOBALE
        end;
```


`src/impl_sys/kalinda-windows-impl.adb`, ligne 1467 de ton commit. **Ancre :** `DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );`

Bloc à remplacer :
```ada
        DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );  --| LA RETIRER DE LA REGION DE MISE A JOUR, GLOBALE
```
Bloc à insérer :
```ada
        declare
          MAJ : RGN_HDL := W.all.all.O.UPDATE_RGN;           --| LOT 6N : PAR UNE COPIE DE LA POIGNEE
        begin
          DIFF_RGN ( MAJ, TEMPRGN, MAJ );                    --| LA RETIRER DE LA REGION DE MISE A JOUR, GLOBALE
        end;
```


`PIN_RECT` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1539–1545 de ton commit. **Ancre :** `function PIN_RECT ( R :RECT; PT :POINT ) return POINT is`

Bloc à remplacer :
```ada
function PIN_RECT ( R :RECT; PT :POINT ) return POINT is
  CONFINE           : POINT   := PT;
begin
  if  (PT.H < R.TOP_LEFT.H)   then  CONFINE.H:= R.TOP_LEFT.H;       end if;
  if  (PT.H > R.BOT_RIGHT.H)  then  CONFINE.H:= R.BOT_RIGHT.H - 1;  end if;
  if  (PT.V < R.TOP_LEFT.V)   then  CONFINE.V:= R.TOP_LEFT.V;       end if;
  if  (PT.V > R.BOT_RIGHT.V)  then  CONFINE.V:= R.BOT_RIGHT.V - 1;  end if;
```
Bloc à insérer :
```ada
function PIN_RECT ( R :RECT; PT :POINT ) return POINT is     --| LOT 6N : LE POINT LE PLUS PROCHE DANS R ;
  CONFINE : POINT := PT;                                     --| LES BORDS DROIT ET BAS SONT DEHORS (UN
begin                                                        --| POINT SUR CES BORDS RESTAIT DEHORS)
  if  (PT.H < R.TOP_LEFT.H)   then  CONFINE.H:= R.TOP_LEFT.H;       end if;
  if (PT.H >= R.BOT_RIGHT.H) then CONFINE.H:= R.BOT_RIGHT.H - 1; end if;
  if  (PT.V < R.TOP_LEFT.V)   then  CONFINE.V:= R.TOP_LEFT.V;       end if;
  if (PT.V >= R.BOT_RIGHT.V) then CONFINE.V:= R.BOT_RIGHT.V - 1; end if;
```


`CHECK_UPDATE`, une mise à jour encore nulle :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1632–1633 de ton commit. **Ancre :** `if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK`

Bloc à remplacer :
```ada
    if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK  --| LES FENETRES DE LA TACHE COURANTE SEULEMENT (COMME
       and then not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then  --| FRONT_WINDOW) : UNE APPLICATION NE VOIT PAS CELLES DU BUREAU
```
Bloc à insérer :
```ada
  if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK  --| LES FENETRES DE LA TACHE COURANTE SEULEMENT (COMME
     and then RGNS."/="( WP.all.all.O.UPDATE_RGN, null )     --| FRONT_WINDOW) : UNE APPLICATION NE VOIT PAS CELLES DU BUREAU
     and then not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then
```


`SAVE_OLD` et `DRAW_NEW`, sans `renames` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1683–1692 de ton commit. **Ancre :** `procedure SAVE_OLD( THE_WINDOW :WINDOW ) is`

Bloc à remplacer :
```ada
procedure SAVE_OLD( THE_WINDOW :WINDOW ) is
  WREC              : WINDOW_REC        renames THE_WINDOW.all.all.O;
begin
  COPY_RGN ( WREC.STRUC_RGN, OLDSTRUCTURE ); COPY_RGN ( WREC.CONT_RGN, OLDCONTENT );  --| SAUVEGARDER STRUCRGN ET CONTRGN
end SAVE_OLD;
--|#################################################################################################
--|       PROCEDURE DRAW_NEW
procedure DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN ) is
  SAVE_PORT                   : GRAF_PORT         := GET_PORT ;
  WREC              : WINDOW_REC        renames THE_WINDOW.all.all.O;
```
Bloc à insérer :
```ada
procedure SAVE_OLD( THE_WINDOW :WINDOW ) is                  --| LOT 6N : SANS renames (LA PREMIERE COPIE
begin                                                        --| PEUT ALLOUER)
  COPY_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, OLDSTRUCTURE );  --| SAUVEGARDER STRUCRGN ET CONTRGN
  COPY_RGN ( THE_WINDOW.all.all.O.CONT_RGN, OLDCONTENT );
end SAVE_OLD;
--|#################################################################################################
--|       PROCEDURE DRAW_NEW
procedure DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN ) is  --| LOT 6N : SANS renames DE LA FICHE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  MAJ       : RGN_HDL;
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 1697–1698 de ton commit. **Ancre :** `UNION_RGN ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );`

Bloc à remplacer :
```ada
      UNION_RGN   ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );  --| STRUCTURES ANCIENNE ET NOUVELLE, GLOBALES COMME LA MISE A JOUR
      UNION_RGN   ( TEMPRGN_1, WREC.UPDATE_RGN, WREC.UPDATE_RGN );
```
Bloc à insérer :
```ada
      UNION_RGN   ( OLDSTRUCTURE, THE_WINDOW.all.all.O.STRUC_RGN, TEMPRGN_1 );  --| STRUCTURES ANCIENNE ET NOUVELLE, GLOBALES COMME LA MISE A JOUR
      MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;
      UNION_RGN   ( TEMPRGN_1, MAJ, MAJ );
```


`src/impl_sys/kalinda-windows-impl.adb`, ligne 1704 de ton commit. **Ancre :** `FILL_RGN ( WREC.STRUC_RGN, PAT_WHITE );`

Bloc à remplacer :
```ada
  FILL_RGN      ( WREC.STRUC_RGN, PAT_WHITE );
```
Bloc à insérer :
```ada
  FILL_RGN      ( THE_WINDOW.all.all.O.STRUC_RGN, PAT_WHITE );
```


`PAINT_ONE` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1710–1716 de ton commit. **Ancre :** `procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is`

Bloc à remplacer :
```ada
procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is
  SAVE_PORT                   : GRAF_PORT         := GET_PORT ;  --| SAUVER LE PORT COURANT
  RGNTOERASE                  : RGN_HDL;
  CLIPPGF           : RGN_HDL := PGFENETRES.all.all.O.CLIP_RGN;
  WREC              : WINDOW_REC        renames THE_WINDOW.all.all.O;
begin
  if not WREC.VISIBLE then                                   --| RIEN A FAIRE SI LA FENETRE EST INVISIBLE
```
Bloc à insérer :
```ada
procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is  --| LOT 6N : SANS renames DE LA FICHE (CLIP_ABOVE
  SAVE_PORT  : constant GRAF_PORT := GET_PORT;               --| CALCULE LES FENETRES DE DEVANT, CE QUI PEUT
  RGNTOERASE : RGN_HDL;                                      --| ALLOUER)
  CLIPPGF           : RGN_HDL := PGFENETRES.all.all.O.CLIP_RGN;
  MAJ        : RGN_HDL;
begin
  if not THE_WINDOW.all.all.O.VISIBLE then                   --| RIEN A FAIRE SI LA FENETRE EST INVISIBLE
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 1721–1733 de ton commit. **Ancre :** `SECT_RGN ( WREC.STRUC_RGN, CLIPPGF, CLIPPGF );`

Bloc à remplacer :
```ada
  SECT_RGN  ( WREC.STRUC_RGN, CLIPPGF, CLIPPGF );            --| REDUCTION A LA REGION DE STRUCTURE
  SECT_RGN  ( CLOBBERED_RGN, CLIPPGF, CLIPPGF );             --| REDUCTION A LA REGION DE BROUILLAGE
  RGNTOERASE := NEW_RGN;
  DIFF_RGN  ( CLIPPGF, WREC.CONT_RGN, RGNTOERASE );          --| RGN_HDL A EFFACER : LE CLIP REDUIT SAUF LE CONTENU ACTUEL
  FILL_RGN  ( RGNTOERASE, PAT_WHITE );                       --| EFFACER CELLE CI
  DISPOSE_RGN ( RGNTOERASE );                                --| SE DEBARRASSER DE LA REGION A EFFACER

  CALL_DRAW ( THE_WINDOW, WHOLE );                           --| TRACER LE CADRE DE FENETRE
  SECT_RGN  ( WREC.CONT_RGN, CLIPPGF, CLIPPGF );             --| REDUIRE A L'INTERSECTION DU CONTENU
  if PAINT_WHITE then FILL_RGN ( CLIPPGF, PAT_WHITE ); end if;  --| EFFACER LE CONTENU MONTRE SI LA BANNIERE L'AUTORISE
  if SAVE_UPDATE then                                        --| SI LA BANNIERE DE SAUVEGARDE DES REGIONS A METTRE A JOUR EST VRAIE
    if WREC.UPDATE_RGN = null then WREC.UPDATE_RGN := NEW_RGN; end if;  --| ALLOUER UNE UPDATERGN S'IL N'Y EN A PAS
    UNION_RGN ( CLIPPGF, WREC.UPDATE_RGN, WREC.UPDATE_RGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU (TOUT EST GLOBAL)
```
Bloc à insérer :
```ada
  SECT_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, CLIPPGF, CLIPPGF );  --| REDUCTION A LA REGION DE STRUCTURE
  SECT_RGN  ( CLOBBERED_RGN, CLIPPGF, CLIPPGF );             --| REDUCTION A LA REGION DE BROUILLAGE
  RGNTOERASE := NEW_RGN;
  DIFF_RGN ( CLIPPGF, THE_WINDOW.all.all.O.CONT_RGN, RGNTOERASE );  --| A EFFACER : LE CLIP REDUIT SAUF LE CONTENU
  FILL_RGN  ( RGNTOERASE, PAT_WHITE );                       --| EFFACER CELLE CI
  DISPOSE_RGN ( RGNTOERASE );
  CALL_DRAW ( THE_WINDOW, WHOLE );                           --| TRACER LE CADRE DE FENETRE
  SECT_RGN ( THE_WINDOW.all.all.O.CONT_RGN, CLIPPGF, CLIPPGF );  --| REDUIRE A L'INTERSECTION DU CONTENU
  if PAINT_WHITE then FILL_RGN ( CLIPPGF, PAT_WHITE ); end if;  --| EFFACER LE CONTENU MONTRE SI LA BANNIERE L'AUTORISE
  if SAVE_UPDATE then                                        --| LA REGION EXPOSEE DU CONTENU EN MISE A JOUR
    MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;                  --| (TOUT EST GLOBAL)
    UNION_RGN ( CLIPPGF, MAJ, MAJ );
```


`PAINT_BEHIND` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1766–1769 de ton commit. **Ancre :** `declare TEMPRGN : RGN_HDL := NEW_RGN;`

Bloc à remplacer :
```ada
          declare TEMPRGN     : RGN_HDL := NEW_RGN;
          begin
            SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, WP.all.all.O.CONT_RGN, TEMPRGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU
            UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN,  WP.all.all.O.UPDATE_RGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU
```
Bloc à insérer :
```ada
          declare TEMPRGN     : RGN_HDL := NEW_RGN;
                  MAJ                   : RGN_HDL;
          begin
            SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, WP.all.all.O.CONT_RGN, TEMPRGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU
            MAJ := WP.all.all.O.UPDATE_RGN;                  --| LOT 6N : PAR UNE COPIE DE LA POIGNEE (UNE
            UNION_RGN ( TEMPRGN, MAJ, MAJ );                 --| ALLOCATION PEUT DEPLACER LA FICHE)
```


`CALC_VIS` :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1788–1811 de ton commit. **Ancre :** `procedure CALC_VIS ( THE_WINDOW :WINDOW ) is`

Bloc à remplacer :
```ada
procedure CALC_VIS ( THE_WINDOW :WINDOW ) is
begin
  declare
    WREC            : WINDOW_REC        renames THE_WINDOW.all.all.O;
    RP              : RECT    :=  WREC.PORT.all.all.O.PORT_RECT;
    VIS             : RGN_HDL := WREC.PORT.all.all.O.VIS_RGN;
  begin
    if not WREC.VISIBLE then                                 --| SI LA FENETRE EST INVISIBLE, REGION DE VISIBILITE VIDE
      SET_EMPTY_RGN ( VIS );
      return;
    end if;
    RECT_RGN ( VIS, RP );                                    --| METTRE LA REGION DE VISIBILITE AU RECTANGLE DU PORT
    declare
      WP            : WINS.HDL          := WIN_LIST;         --| POINTER LE DEBUT DE LA LISTE DES FENETRES
    begin
      while (WP /= null) and then (WINDOW(WP) /= THE_WINDOW) loop  --| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER
        CALL_CALC ( WINDOW(WP) );                            --| CALCULER LES REGIONS DE LA FENETRE
        LOCALIZE  ( WP.all.all.O.STRUC_RGN, WREC.PORT );     --| METTRE LA REGION DE STRUCTURE EN COORDONNEES LOCALES DE LA FENETRE
        DIFF_RGN  ( VIS, WP.all.all.O.STRUC_RGN, VIS );      --| RETIRER DU RGN_HDLDEVISIBILITE FENETRAGE
        GLOBALIZE ( WP.all.all.O.STRUC_RGN, WREC.PORT );     --| REMETTRE LA REGION DE STRUCTURE EN COORDONNEES GLOBALES
        WP := WP.all.all.NEXT;                               --| SINON PASSER A LA FENETRE SUIVANTE
      end loop;
    end;
  end;
```
Bloc à insérer :
```ada
procedure CALC_VIS ( THE_WINDOW :WINDOW ) is                 --| LOT 6N : SANS renames DE LA FICHE (LE
  VIS : RGN_HDL;                                             --| CALCUL DES FENETRES DE DEVANT PEUT
  S   : RGN_HDL;                                             --| ALLOUER, ET LA FICHE BOUGER) ; UNE FENETRE
  WP  : WINS.HDL := WIN_LIST;                                --| CACHEE NE RETIRE RIEN
begin
  VIS := THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN;
  if not THE_WINDOW.all.all.O.VISIBLE then                   --| SI LA FENETRE EST INVISIBLE, REGION DE VISIBILITE VIDE
    SET_EMPTY_RGN ( VIS );
    return;
  end if;
  RECT_RGN ( VIS, THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT );  --| METTRE LA REGION DE VISIBILITE AU RECTANGLE DU PORT
  while (WP /= null) and then (WINDOW(WP) /= THE_WINDOW) loop  --| JUSQU'A LA FENETRE DONNEE
    if WP.all.all.O.VISIBLE then
      CALL_CALC ( WINDOW(WP) );                              --| CALCULER LES REGIONS DE LA FENETRE
      S := WP.all.all.O.STRUC_RGN;
      LOCALIZE ( S, THE_WINDOW.all.all.O.PORT );             --| LA STRUCTURE EN COORDONNEES LOCALES DE LA FENETRE
      DIFF_RGN ( VIS, S, VIS );                              --| RETIREE DE LA REGION VISIBLE
      GLOBALIZE ( S, THE_WINDOW.all.all.O.PORT );            --| REMISE EN COORDONNEES GLOBALES
    end if;
    WP := WP.all.all.NEXT;                                   --| PASSER A LA FENETRE SUIVANTE
  end loop;
```


`INTERACTIVE_TSK_WINS_IN_FRONT` : l'ancienne fenêtre active est la première visible :

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1827–1833 de ton commit. **Ancre :** `ANCIENNE : constant WINS.HDL := WIN_LIST;`

Bloc à remplacer :
```ada
  ANCIENNE          : constant WINS.HDL := WIN_LIST;         --| EST ETEINTE ET DESACTIVEE (POUR SA TACHE), LA
  LES_SIENNES       : array( 1 .. 64 ) of WINS.HDL;          --| NOUVELLE ALLUMEE ET ACTIVEE (TRADUCTION DU PASCAL
  N                 : NATURAL           := 0;                --| QUI ETAIT EN COMMENTAIRE)
  FE                : WINS.HDL                    := WIN_LIST;
begin
  while FE /= null and N < LES_SIENNES'LAST loop
    if FE.all.all.O.OWNER = T and then FE.all.all.O.VISIBLE then
```
Bloc à insérer :
```ada
  ANCIENNE : WINS.HDL := WIN_LIST;                           --| EST ETEINTE ET DESACTIVEE (POUR SA TACHE), LA
  LES_SIENNES       : array( 1 .. 64 ) of WINS.HDL;          --| NOUVELLE ALLUMEE ET ACTIVEE (TRADUCTION DU PASCAL
  N                 : NATURAL           := 0;                --| QUI ETAIT EN COMMENTAIRE)
  FE                : WINS.HDL                    := WIN_LIST;
begin
  while ANCIENNE /= null and then not ANCIENNE.all.all.O.VISIBLE loop  --| LOT 6N : L'ANCIENNE FENETRE DE DEVANT EST
    ANCIENNE := ANCIENNE.all.all.NEXT;                       --| LA PREMIERE VISIBLE
  end loop;
  while FE /= null and N < LES_SIENNES'LAST loop
  if FE.all.all.O.OWNER = T and then FE.all.all.O.VISIBLE then
```


### `src/impl_sys/kalinda-segment_loader-impl.adb` : `FERME_TOUT`

`src/impl_sys/kalinda-segment_loader-impl.adb`, lignes 168–175 de ton commit. **Ancre :** `for K in 1 .. 64 loop`

Bloc à remplacer :
```ada
      for K in 1 .. 64 loop                                  --| SUIVANTES (LE RETRAIT DES FENETRES ET LA FERMETURE DE LA PARTIE
        exit when FRONT_WINDOW = NO_WINDOW;                  --| RESSOURCES ETAIENT DANS LE MEME). SES FENETRES : FRONT_WINDOW NE
        declare                                              --| REND QUE CELLES DE LA TACHE COURANTE
          W                             : WINDOW            := FRONT_WINDOW;
        begin
          DISPOSE_WINDOW( W );
        end;
      end loop;
```
Bloc à insérer :
```ada
      declare                                                --| SUIVANTES (LE RETRAIT DES FENETRES ET LA FERMETURE DE LA PARTIE
                                                             --| RESSOURCES ETAIENT DANS LE MEME). SES FENETRES, CACHEES
        JMP_TBL : DISPATCH.TOC( 0 .. 43 ); for JMP_TBL use at DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_WINDOWS );  --| COMPRISES : LOT 6N, L'ENTREE INTERNE 43 DE
        procedure DISPOSE_TASK_WINDOWS;                      --| WINDOWS (FRONT_WINDOW NE REND PLUS LES
        pragma INTERFACE( ADA, DISPOSE_TASK_WINDOWS ); for DISPOSE_TASK_WINDOWS use at JMP_TBL( 43 );  --| FENETRES CACHEES)
      begin
        DISPOSE_TASK_WINDOWS;
      end;
```


### Le Bureau

`src/finder/finder_code.adb` (`RETAILLE`) :

`src/finder/finder_code.adb`, ligne 1701 de ton commit. **Ancre :** `BRING_TO_FRONT( F );`

Bloc à remplacer :
```ada
  BRING_TO_FRONT( F );                                       --| AMENER LA FENETRE DEVANT ET L'HILITE AU BESOIN
```
Bloc à insérer :
```ada
  SELECT_WINDOW( F );                                        --| LOT 6N : DEVANT, ALLUMEE ET ACTIVEE (BRING_TO_FRONT NE LE FAIT PLUS)
```


`src/finder/finder_code-lists.adb` (un dossier déjà ouvert) :

`src/finder/finder_code-lists.adb`, ligne 1707 de ton commit. **Ancre :** `else BRING_TO_FRONT( DII.WIN );`

Bloc à remplacer :
```ada
            else BRING_TO_FRONT( DII.WIN );                  --| L'ELEMENT EST DEJA OUVERT AMENER LA FENETRE EN PREMIER PLAN
```
Bloc à insérer :
```ada
            else SELECT_WINDOW( DII.WIN );                   --| L'ELEMENT EST DEJA OUVERT : SA FENETRE DEVANT, ALLUMEE ET ACTIVEE (LOT 6N)
```


### `src/api/kalinda.ads` : les commentaires de `WINDOWS`

`src/api/kalinda.ads`, ligne 854 de ton commit. **Ancre :** `ROUND_CORNER : constant SHORT := 16;`

Bloc à remplacer :
```ada
  ROUND_CORNER                          : constant SHORT    := 16;
```
Bloc à insérer :
```ada
  ROUND_CORNER : constant SHORT := 16;                       --| LOT 6N : 16 A 23, COINS RONDS (DIAMETRES 16, 4, 6, 8, 10, 12, 20, 24)
```


`src/api/kalinda.ads`, lignes 871–875 de ton commit. **Ancre :** `function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;`

Bloc à remplacer :
```ada
  function  NEW_WINDOW                  ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;
                                          PROC_ID :SHORT:= 0; BEHIND :WINDOW:= NO_WINDOW;
                                          GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null )return WINDOW;
  function  GET_NEW_WINDOW              ( WINDOW_ID :SHORT; BEHIND :WINDOW )                        return WINDOW;
  procedure CLOSE_WINDOW                ( THE_WINDOW :in out WINDOW );
```
Bloc à insérer :
```ada
  function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;  --| BEHIND NO_WINDOW : DEVANT ; LE PORT DE LA FENETRE DEVIENT COURANT
                                          PROC_ID :SHORT:= 0; BEHIND :WINDOW:= NO_WINDOW;
                                          GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null )return WINDOW;
  function GET_NEW_WINDOW ( WINDOW_ID :SHORT; BEHIND :WINDOW ) return WINDOW;  --| PAS FAIT (PAS DE RESSOURCE 'WIND') : REND NO_WINDOW
  procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW );      --| LOT 6N : RETIREE ET RENDUE, SAUF SA FICHE ; DISPOSE_WINDOW ENSUITE
```


`src/api/kalinda.ads`, lignes 881–890 de ton commit. **Ancre :** `procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING );`

Bloc à remplacer :
```ada
  procedure GET_W_TITLE                 ( THE_WINDOW :WINDOW; TITLE :out STRING );
  procedure SELECT_WINDOW               ( THE_WINDOW :WINDOW );
  procedure HIDE_WINDOW                 ( THE_WINDOW :WINDOW );
  procedure SHOW_WINDOW                 ( THE_WINDOW :WINDOW );
  procedure SHOW_HIDE                   ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN );
  procedure HILITE_WINDOW               ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN );
  function  HILITED                     ( THE_WINDOW :WINDOW )                                      return BOOLEAN;  --| POUR DIALOGS ENTRE AUTRES
  procedure BRING_TO_FRONT              ( THE_WINDOW :WINDOW );
  procedure SEND_BEHIND                 ( THE_WINDOW, BEHIND_WINDOW :WINDOW );
  function  FRONT_WINDOW                                                                            return WINDOW;
```
Bloc à insérer :
```ada
  procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING );  --| LOT 6N : COMPLETE A BLANC OU COUPE
  procedure SELECT_WINDOW               ( THE_WINDOW :WINDOW );
  procedure HIDE_WINDOW                 ( THE_WINDOW :WINDOW );
  procedure SHOW_WINDOW                 ( THE_WINDOW :WINDOW );
  procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN );  --| SANS ALLUMAGE NI ACTIVATION
  procedure HILITE_WINDOW               ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN );
  function  HILITED                     ( THE_WINDOW :WINDOW )                                      return BOOLEAN;  --| POUR DIALOGS ENTRE AUTRES
  procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW );           --| LOT 6N : L'ORDRE SEUL (SELECT_WINDOW ALLUME ET ACTIVE)
  procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW );  --| LOT 6N : BEHIND_WINDOW NO_WINDOW : AU FOND
  function FRONT_WINDOW return WINDOW;                       --| LOT 6N : LA PREMIERE FENETRE VISIBLE DU PROGRAMME (UNE FENETRE CACHEE EST IGNOREE PARTOUT)
```


`src/api/kalinda.ads`, lignes 902–903 de ton commit. **Ancre :** `function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT`

Bloc à remplacer :
```ada
  function  GROW_WINDOW                 ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT )    return POINT;
  procedure SIZE_WINDOW                 ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN );
```
Bloc à insérer :
```ada
  function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT;  --| LA TAILLE (H, V), MEME INCHANGEE (INSIDE MACINTOSH : 0) ; SIZE_RECT : (MINIMUM, MAXIMUM)
  procedure SIZE_WINDOW ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN );  --| LOT 6N : F_UPDATE FAUX, LA MISE A JOUR N'EST PAS AUGMENTEE
```
