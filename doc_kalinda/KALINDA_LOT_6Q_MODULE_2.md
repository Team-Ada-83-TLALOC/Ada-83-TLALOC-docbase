# KALINDA — Lot 6q : `kalinda-dialogs-impl.adb` (2/3)

Suite de `KALINDA_LOT_6Q_MODULE_1.md` : le tracé, puis les événements.

Pour lire dans l'ordre : `TRACE_ITEM` (un item, dans sa boîte) et `TRACE` (tout le dialogue : c'est `DRAW_DIALOG` et `UPDATE_DIALOG`, et l'icône et le contour d'une alerte) ; `BOUTON_ACTIF` et `STD_FILTER`, le clavier du filtre standard ; `DIALOG_SELECT`, événement par événement (le clic, la frappe et Tab, la mise à jour, l'activation) ; `MODAL_DIALOG`, la boucle, dont la partie du lot 5f (les autres fenêtres du programme) est reprise telle quelle.

```ada
--|       LE TRACE
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE TRACE_ITEM
procedure TRACE_ITEM ( D :DIALOG; N :ITEM_NUM; DECOUPE :RGN_HDL ) is  --| L'ITEM N, DANS SA BOITE INTER DECOUPE (LE PORT
  IT                        : constant ITEM_RECORD        := D.all.all.T( N );  --| DU DIALOGUE EST COURANT ; SA DECOUPE EST
  R                         : RECT                        := IT.BOUNDS;  --| CHANGEE, L'APPELANT LA REMET). UN TEXTE FIXE :
  ZONE                      : RGN_HDL;                       --| TEXT_BOX, LES ^0 A ^3 REMPLACES ; UN CHAMP DE
  ADR                       : ADDRESS;                       --| SAISIE : SON CADRE A 3 POINTS DE LA BOITE, PUIS
begin                                                        --| L'EDITEUR S'IL EST LE CHAMP COURANT (AVEC SA
  if CACHE( R ) or EST_CONTROLE( IT.KIND ) or IT.KIND = PICT_ITEM then return; end if;  --| SELECTION), SINON TEXT_BOX ; UNE ICONE ; UN
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;  --| ITEM UTILISATEUR : SA PROCEDURE. LES CONTROLES
  ZONE := NEW_RGN;                                           --| SONT TRACES PAR DRAW_CONTROLS ; UNE IMAGE NE
  RECT_RGN( ZONE, R );                                       --| L'EST PAS (PAS DE DRAW_PICTURE)
  SECT_RGN( DECOUPE, ZONE, ZONE );
  SET_CLIP( ZONE );
  DISPOSE_RGN( ZONE );
  case IT.KIND is
    when STATIC_TEXT =>
      TEXT_BOX( SUBSTITUE( TEXTE_DE( TO_STRING_HDL( IT.H ) ) ), IT.BOUNDS, LEFT_JUST );
    when EDIT_TEXT =>
      PEN_NORMAL;
      FRAME_RECT( R );
      if D.all.all.E.EDIT_FIELD = N and then D.all.all.E.TEXT_H /= null then
        TE_UPDATE( IT.BOUNDS, D.all.all.E.TEXT_H );
      else
        TEXT_BOX( TEXTE_DE( TO_STRING_HDL( IT.H ) ), IT.BOUNDS, LEFT_JUST );
      end if;
    when ICON_ITEM =>
      if IT.H /= null then PLOT_ICON( IT.BOUNDS, TO_ICON_HDL( IT.H ) ); end if;
    when USER_ITEM =>
      if IT.H /= null then
        ADR := IT.H.all;
        if ADR /= NULL_ADDRESS then
          declare
            procedure MY_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );
            pragma INTERFACE( ADA, MY_ITEM );
            for MY_ITEM use at ADR;
          begin
            MY_ITEM( D.all.all.E.WIN, N );
          end;
        end if;
      end if;
    when others => null;
  end case;
end TRACE_ITEM;

--|       PROCEDURE TRACE
procedure TRACE ( D :DIALOG; LIMITE :RGN_HDL ) is            --| LE DIALOGUE (S'IL EST VISIBLE), DANS LA DECOUPE
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| DE SON PORT INTER LIMITE (NULLE : PAS DE
  W                         : WINDOW;                        --| LIMITE) : LES CONTROLES, LES ITEMS, PUIS POUR
  PLUME                     : PEN_STATE;                     --| UNE ALERTE SON ICONE ET LE CONTOUR DE SON BOUTON
  AVANT, DECOUPE            : RGN_HDL;                       --| PAR DEFAUT (3 POINTS D'EPAISSEUR, A 4 POINTS DU
  IT                        : ITEM_RECORD;                   --| BOUTON). LOT 6Q : LE PORT COURANT, LA DECOUPE
  A                         : SHORT;                         --| ET LA PLUME DU PORT DU DIALOGUE SONT RENDUS (LE
  R                         : RECT;                          --| PORT COURANT ETAIT SUPPOSE ETRE CELUI DU
begin                                                        --| DIALOGUE ; LE CADRE D'UN CHAMP REMPLACAIT LA
  if D = null then return; end if;                           --| DECOUPE)
  W := D.all.all.E.WIN;
  if W = NO_WINDOW or else not WINDOWS.VISIBLE( W ) then return; end if;
  SET_PORT( PORT_OF( W ) );
  PLUME := GET_PEN_STATE;
  AVANT := NEW_RGN; DECOUPE := NEW_RGN;
  GET_CLIP( AVANT );
  if LIMITE = null then COPY_RGN( AVANT, DECOUPE ); else SECT_RGN( AVANT, LIMITE, DECOUPE ); end if;
  SET_CLIP( DECOUPE );
  CONTROLS.DRAW_CONTROLS( W );
  for N in 1 .. NOMBRE( D ) loop
    TRACE_ITEM( D, N, DECOUPE );
  end loop;
  SET_CLIP( DECOUPE );
  if D.all.all.E.ICONE /= null then PLOT_ICON( LIEU_ICONE, TO_ICON_HDL( D.all.all.E.ICONE ) ); end if;
  A := D.all.all.E.A_DEF_ITEM;
  if D.all.all.E.CONTOUR and then A >= 1 and then VALIDE( D, ITEM_ID( A ) ) then
    IT := D.all.all.T( ITEM_ID( A ) );
    if IT.KIND = BUTTON and then not CACHE( IT.BOUNDS ) then
      R := IT.BOUNDS;
      INSET_RECT( R, ( H => -4, V => -4 ) );
      PEN_NORMAL;
      PEN_SIZE( 3, 3 );
      FRAME_ROUND_RECT( R, 16, 16 );
    end if;
  end if;
  SET_CLIP( AVANT );
  DISPOSE_RGN( AVANT ); DISPOSE_RGN( DECOUPE );
  SET_PEN_STATE( PLUME );
  SET_PORT( SAUVE );
end TRACE;

--|       PROCEDURE DRAW_DIALOG
procedure DRAW_DIALOG ( THE_DIALOG :DIALOG ) is              --| TOUT LE DIALOGUE, DANS LA DECOUPE DE SON PORT
begin
  TRACE( THE_DIALOG, null );
end DRAW_DIALOG;

--|       PROCEDURE UPDATE_DIALOG
procedure UPDATE_DIALOG ( THE_DIALOG :DIALOG; RGN_UPDATE :RGN_HDL ) is  --| DANS LA REGION SEULEMENT (LOT 6Q : LA DECOUPE
begin                                                        --| DU PORT N'ETAIT JAMAIS RENDUE)
  TRACE( THE_DIALOG, RGN_UPDATE );
end UPDATE_DIALOG;

--|---------------------------------------------------------------------------------------------------------------------
--|       HANDLING DIALOG EVENTS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION FIND_D_ITEM
function FIND_D_ITEM ( PT :POINT; DANS :DIALOG ) return ITEM_ID is  --| LE PREMIER ITEM DONT LA BOITE CONTIENT PT (EN
begin                                                        --| COORDONNEES DU DIALOGUE), 0 S'IL N'Y EN A PAS ;
  for N in 1 .. NOMBRE( DANS ) loop                          --| UN ITEM CACHE N'EST PAS TROUVE
    if PT_IN_RECT( PT, DANS.all.all.T( N ).BOUNDS ) then return N; end if;
  end loop;
  return NO_ITEM_ID;
end FIND_D_ITEM;

--|       FUNCTION BOUTON_ACTIF
function BOUTON_ACTIF ( D :DIALOG; N :ITEM_ID ) return BOOLEAN is  --| N EST UN BOUTON VISIBLE, L'ITEM EST ACTIF ET LE
  IT                        : ITEM_RECORD;                   --| CONTROLE N'EST PAS GRISE
  PART                      : CONTROL_PART;
begin
  if not VALIDE( D, N ) then return FALSE; end if;
  IT := D.all.all.T( N );
  if IT.KIND /= BUTTON or else not IT.ENABLED or else IT.H = null or else CACHE( IT.BOUNDS ) then return FALSE; end if;
  PART := TEST_CONTROL( TO_CONTROL( IT.H ), ( H => ( IT.BOUNDS.TOP_LEFT.H + IT.BOUNDS.BOT_RIGHT.H ) / 2,
    V => ( IT.BOUNDS.TOP_LEFT.V + IT.BOUNDS.BOT_RIGHT.V ) / 2 ) );
  return PART /= NOTHING and PART /= INACTIVE;
end BOUTON_ACTIF;

--|       PROCEDURE STD_FILTER
procedure STD_FILTER ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is  --| LE FILTRE STANDARD (STD_FILTER_PROC). LOT 6Q :
  C                         : CHARACTER;                     --| RETOUR ET ENTREE VALENT LE BOUTON PAR DEFAUT
  CIBLE                     : ITEM_ID;                       --| (A_DEF_ITEM), ECHAP ET COMMANDE-POINT L'ITEM 2,
  CT                        : CONTROL;                       --| SI C'EST UN BOUTON ACTIF : IL S'ALLUME UN
begin                                                        --| INSTANT ET SON NUMERO EST RENDU. SINON LA
  ITEM_HIT := NO_ITEM_ID;                                    --| TOUCHE EST AVALEE (GOT, AVEC L'ITEM 0) : ELLE
  GOT := FALSE;                                              --| N'EST PAS FRAPPEE DANS LE CHAMP DE SAISIE.
  if D = null or else ( EVT.WHAT /= KEY_DOWN and EVT.WHAT /= AUTO_KEY ) then return; end if;  --| (RETOUR RENDAIT L'ITEM 1 SANS REGARDER SI
  C := CHARACTER'VAL( EVT.VALUE mod 256 );                   --| C'ETAIT UN BOUTON, NI S'IL ETAIT ACTIF)
  if C = ASCII.CR or C = ASCII.ETX then
    if D.all.all.E.A_DEF_ITEM < 1 then CIBLE := NO_ITEM_ID; else CIBLE := ITEM_ID( D.all.all.E.A_DEF_ITEM ); end if;
  elsif C = ASCII.ESC or ( C = '.' and EVT.MODIF( ALT ) ) then
    CIBLE := CANCEL;
  else
    return;
  end if;
  GOT := TRUE;
  if EVT.WHAT = KEY_DOWN and then BOUTON_ACTIF( D, CIBLE ) then
    CT := TO_CONTROL( D.all.all.T( CIBLE ).H );
    HILITE_CONTROL( CT, BUTTON_OR_BOX );
    delay 0.13;
    HILITE_CONTROL( CT, NOTHING );
    ITEM_HIT := CIBLE;
  end if;
end STD_FILTER;

--|       FUNCTION IS_DIALOG_EVENT
function IS_DIALOG_EVENT ( THE_EVENT :EVENT_RECORD ) return BOOLEAN is  --| L'EVENEMENT REGARDE UN DIALOGUE : LA MISE A JOUR
  W, DEVANT                 : WINDOW;                        --| OU L'ACTIVATION D'UNE FENETRE DE DIALOGUE ; UN
  PART                      : WIN_ZONE;                      --| CLIC DANS LE CONTENU DU DIALOGUE DE DEVANT ; LE
begin                                                        --| RESTE (LE CLAVIER, L'EVENEMENT NUL) QUAND LA
  case THE_EVENT.WHAT is                                     --| FENETRE DE DEVANT EST UN DIALOGUE. LOT 6Q : LA
    when UPDATE_EVENT | ACTIVATE_EVENT =>                    --| MISE A JOUR ET LA DESACTIVATION D'UN DIALOGUE
      W := TO_WINDOW( THE_EVENT.MESSAGE );                   --| QUI N'EST PAS DEVANT N'EN ETAIENT PAS
      return W /= NO_WINDOW and then WINDOWS.GET_W_KIND( W ) = DIALOG_KIND;
    when MOUSE_DOWN =>
      DEVANT := FRONT_WINDOW;
      if DEVANT = NO_WINDOW or else WINDOWS.GET_W_KIND( DEVANT ) /= DIALOG_KIND then return FALSE; end if;
      FIND_WINDOW( THE_EVENT.WHERE, W, PART );
      return W = DEVANT and PART = IN_CONTENT;
    when others =>
      DEVANT := FRONT_WINDOW;
      return DEVANT /= NO_WINDOW and then WINDOWS.GET_W_KIND( DEVANT ) = DIALOG_KIND;
  end case;
end IS_DIALOG_EVENT;

--|       PROCEDURE DIALOG_SELECT
procedure DIALOG_SELECT ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG; ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN ) is
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| UN EVENEMENT DU DIALOGUE. HIT : L'ITEM ITEM_HIT
  D                         : constant DIALOG             := THE_DIALOG;  --| EST TOUCHE ET IL EST ACTIF (ENABLED). LE PORT
  W, TOUCHEE                : WINDOW;                        --| COURANT EST RENDU (LOT 6Q : LE POINT DU CLIC
  PART                      : WIN_ZONE;                      --| ETAIT RAMENE AU PORT COURANT, QUEL QU'IL SOIT,
  PT                        : POINT;                         --| ET LA DECOUPE DE CE PORT REDUITE A LA BOITE DE
  N                         : ITEM_ID;                       --| L'ITEM SANS ETRE RENDUE)
  IT                        : ITEM_RECORD;
  TEH                       : TE_HDL;
  C                         : CHARACTER;
begin
  HIT := FALSE;
  ITEM_HIT := NO_ITEM_ID;
  if D = null then return; end if;
  W := D.all.all.E.WIN;
  case THE_EVENT.WHAT is

    when MOUSE_DOWN =>                                       --| UN CLIC DANS LE CONTENU DU DIALOGUE (AILLEURS :
      FIND_WINDOW( THE_EVENT.WHERE, TOUCHEE, PART );         --| RIEN ; LE SON EST L'AFFAIRE DE MODAL_DIALOG)
      if TOUCHEE /= W or PART /= IN_CONTENT then return; end if;
      SET_PORT( PORT_OF( W ) );
      PT := GLOBAL_TO_LOCAL( THE_EVENT.WHERE );
      N := FIND_D_ITEM( PT, D );
      if N /= NO_ITEM_ID then
        IT := D.all.all.T( N );
        if IT.KIND = EDIT_TEXT then                          --| UN CHAMP DE SAISIE : IL DEVIENT COURANT ET
          if D.all.all.E.EDIT_FIELD /= N then                --| S'OUVRE, LE CLIC Y POSE LE POINT D'INSERTION
            CHAMP_COURANT( D, N, ACTIF => TRUE, TOUT => FALSE );
          elsif not D.all.all.E.EDIT_OPEN then
            TE_ACTIVATE( D.all.all.E.TEXT_H );
            D.all.all.E.EDIT_OPEN := TRUE;
          end if;
          TE_CLICK( PT, THE_EVENT.MODIF( MAJUSCULE ), D.all.all.E.TEXT_H );
          ITEM_HIT := N;
          HIT := IT.ENABLED;
        elsif EST_CONTROLE( IT.KIND ) then                   --| UN CONTROLE : SUIVI SI L'ITEM EST ACTIF (IL
          if IT.ENABLED and then IT.H /= null then           --| L'ETAIT TOUJOURS), TOUCHE SI LE BOUTON DE LA
            if TRACK_CONTROL( TO_CONTROL( IT.H ), PT ) /= NOTHING then  --| SOURIS Y EST RELACHE
              ITEM_HIT := N;
              HIT := TRUE;
            end if;
          end if;
        else                                                 --| UN AUTRE ITEM (IL RENDAIT L'ITEM 0). LOT 6Q :
          ITEM_HIT := N;                                     --| LE CHAMP COURANT RESTE OUVERT APRES UN CLIC
          HIT := IT.ENABLED;                                 --| SUR UN AUTRE ITEM (IL ETAIT FERME, ET LA FRAPPE
        end if;                                              --| PERDUE JUSQU'AU PROCHAIN CLIC DANS UN CHAMP)
      end if;
      SET_PORT( SAUVE );

    when KEY_DOWN | AUTO_KEY =>                              --| LA FRAPPE VA AU CHAMP COURANT S'IL EST OUVERT.
      if THE_EVENT.MODIF( ALT ) or else not D.all.all.E.EDIT_OPEN or else D.all.all.E.EDIT_FIELD = 0 then  --| LOT 6Q : UNE TOUCHE AVEC COMMANDE N'EST PAS
        return;                                              --| FRAPPEE ; TAB PASSE AU CHAMP VISIBLE SUIVANT,
      end if;                                                --| TOUT SELECTIONNE ; UNE AUTRE TOUCHE EST RENDUE
      SET_PORT( PORT_OF( W ) );                              --| (HIT) SI LE CHAMP EST ACTIF (ELLE NE L'ETAIT
      C := CHARACTER'VAL( THE_EVENT.VALUE mod 256 );         --| JAMAIS) ; LA TOUCHE REPETEE (AUTO_KEY) COMPTE
      if C = ASCII.HT then
        N := CHAMP_SUIVANT( D, D.all.all.E.EDIT_FIELD );
        if N = NO_ITEM_ID then
          TEH := D.all.all.E.TEXT_H;
          TE_SET_SELECT( 0, TEH.all.all.E.TE_LENGTH, TEH );
        else
          CHAMP_COURANT( D, N, ACTIF => TRUE );
        end if;
      else
        TEH := D.all.all.E.TEXT_H;
        TE_KEY( C, TEH );
        D.all.all.E.TEXT_H := TEH;
        ITEM_HIT := D.all.all.E.EDIT_FIELD;
        HIT := D.all.all.T( D.all.all.E.EDIT_FIELD ).ENABLED;
      end if;
      SET_PORT( SAUVE );

    when UPDATE_EVENT =>                                     --| LA MISE A JOUR DE SA FENETRE
      if TO_WINDOW( THE_EVENT.MESSAGE ) = W then
        WINDOWS.BEGIN_UPDATE( W );
        TRACE( D, null );
        WINDOWS.END_UPDATE( W );
      end if;

    when ACTIVATE_EVENT =>                                   --| L'ACTIVATION DE SA FENETRE OUVRE LE CHAMP
      if TO_WINDOW( THE_EVENT.MESSAGE ) = W then             --| COURANT, SA DESACTIVATION LE FERME (LOT 6Q :
        SET_PORT( PORT_OF( W ) );                            --| CELLE D'UNE AUTRE FENETRE LE FAISAIT AUSSI)
        TEH := D.all.all.E.TEXT_H;
        if THE_EVENT.MODIF( ACTIVATION ) then
          if D.all.all.E.EDIT_FIELD /= 0 and then TEH /= null then
            TE_ACTIVATE( TEH );
            D.all.all.E.EDIT_OPEN := TRUE;
          end if;
        elsif D.all.all.E.EDIT_OPEN then
          if TEH /= null then TE_DEACTIVATE( TEH ); end if;
          D.all.all.E.EDIT_OPEN := FALSE;
        end if;
        SET_PORT( SAUVE );
      end if;

    when EN_ARRIERE_PLAN =>
      if FRONT_WINDOW /= NO_WINDOW then HILITE_WINDOW( FRONT_WINDOW, FALSE ); end if;
    when EN_AVANT_PLAN =>
      if FRONT_WINDOW /= NO_WINDOW then HILITE_WINDOW( FRONT_WINDOW, TRUE ); end if;
    when others => null;
  end case;
end DIALOG_SELECT;

--|       FUNCTION MODAL_DIALOG
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is  --| LA BOUCLE D'UN DIALOGUE MODAL : REND LE NUMERO
  EVT                       : EVENT_RECORD;                  --| DE L'ITEM ACTIF TOUCHE (0 POUR UN DIALOGUE NUL).
  I_HIT                     : ITEM_ID                     := NO_ITEM_ID;  --| CHAQUE EVENEMENT PASSE D'ABORD PAR LE FILTRE ;
  FILTER                    : ADDRESS                     := FILTER_PROC;  --| S'IL LE TRAITE (GOT) AVEC UN ITEM, CET ITEM EST
  G                         : constant GLOBALES.APROG_TASK_GLOBS := GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );  --| RENDU ; AVEC L'ITEM 0, L'EVENEMENT EST TRAITE ET
  AUTRES                    : array ( 1 .. 8 ) of WINDOW;    --| LA BOUCLE CONTINUE (LOT 6Q : IL ETAIT RENDU, ET
  NB_AUTRES                 : NATURAL                     := 0;  --| LEVAIT CONSTRAINT_ERROR). SINON : UN CLIC HORS
  W                         : WINDOW;                        --| DU DIALOGUE FAIT LE SON 1 ; LE RESTE VA A
                                                             --| DIALOG_SELECT (LOT 6Q : LA TOUCHE REPETEE AUSSI).
  procedure NOTE_AUTRE ( W :WINDOW ) is                      --| LOT 5F : LE PROGRAMME EST DANS UN DIALOGUE
    VIDE                      : BOOLEAN;                     --| (EN_DIALOGUE) ; LA MISE A JOUR D'UNE AUTRE DE
  begin                                                      --| SES FENETRES EST VIDEE (ELLE REVIENDRAIT SANS
    if W = NO_WINDOW then return; end if;                    --| CESSE) ET LA FENETRE NOTEE : ELLE SERA RETRACEE
    BEGIN_UPDATE( W );                                       --| A LA FIN DU DIALOGUE
    VIDE := EMPTY_RGN( PORT_OF( W ).all.all.O.VIS_RGN );
    END_UPDATE( W );
    if VIDE then return; end if;
    for I in 1 .. NB_AUTRES loop
      if AUTRES( I ) = W then return; end if;
    end loop;
    if NB_AUTRES < AUTRES'LAST then
      NB_AUTRES := NB_AUTRES + 1;
      AUTRES( NB_AUTRES ) := W;
    end if;
  end NOTE_AUTRE;

  procedure RETRACE_AUTRES is
    SAUVE                     : constant GRAF_PORT          := GET_PORT;
  begin
    for I in 1 .. NB_AUTRES loop
      SET_PORT( PORT_OF( AUTRES( I ) ) );
      INVAL_RECT( GET_PORT.all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
  end RETRACE_AUTRES;

begin
  if D = null then return NO_ITEM_ID; end if;
  if FILTER = NULL_ADDRESS then FILTER := STD_FILTER_PROC; end if;
  W := D.all.all.E.WIN;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE + 1;
  loop
    GET_NEXT_EVENT( EVERY_EVENT - KEY_UP - DISK_EVENT, EVT );
    if EVT.WHAT = NULL_EVENT and then D.all.all.E.EDIT_OPEN then  --| LE TRAIT D'INSERTION CLIGNOTE
      TE_IDLE( D.all.all.E.TEXT_H );
    end if;
    declare
      procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
      pragma INTERFACE( ADA, MY_FILTER );
      for MY_FILTER use at FILTER;
      GOT                       : BOOLEAN;
      HIT                       : BOOLEAN                     := FALSE;
    begin
      MY_FILTER( D, EVT, I_HIT, GOT );
      if GOT then
        HIT := I_HIT /= NO_ITEM_ID;
      elsif EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) /= W then
        NOTE_AUTRE( TO_WINDOW( EVT.MESSAGE ) );
      elsif EVT.WHAT = MOUSE_DOWN and then not PT_IN_RGN( EVT.WHERE, WINDOWS.GET_W_STRUC_RGN( W ) ) then
        SONNE( 1 );
      elsif EVT.WHAT /= NULL_EVENT then
        DIALOG_SELECT( EVT, D, I_HIT, HIT );
      end if;
      exit when HIT;
    end;
  end loop;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
  RETRACE_AUTRES;
  return I_HIT;
exception
  when others =>
    G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
    RETRACE_AUTRES;
    raise;
end MODAL_DIALOG;

--|       PROCEDURE DLG_CUT
procedure DLG_CUT ( THE_DIALOG :DIALOG ) is                  --| COUPER, COPIER, COLLER, EFFACER DANS LE CHAMP
  TEH                       : TE_HDL;                        --| COURANT ; SANS CHAMP COURANT : RIEN
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_CUT( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_CUT;

--|       PROCEDURE DLG_COPY
procedure DLG_COPY ( THE_DIALOG :DIALOG ) is
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TE_COPY( THE_DIALOG.all.all.E.TEXT_H );
end DLG_COPY;

--|       PROCEDURE DLG_PASTE
procedure DLG_PASTE ( THE_DIALOG :DIALOG ) is
  TEH                       : TE_HDL;
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_PASTE( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_PASTE;

--|       PROCEDURE DLG_DELETE
procedure DLG_DELETE ( THE_DIALOG :DIALOG ) is
  TEH                       : TE_HDL;
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_DELETE( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_DELETE;
```
