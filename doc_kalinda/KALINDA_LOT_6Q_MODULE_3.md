# KALINDA — Lot 6q : `kalinda-dialogs-impl.adb` (3/3)

Suite de `KALINDA_LOT_6Q_MODULE_2.md` : les alertes, les routines des items, l'élaboration.

Pour lire dans l'ordre : `ALERT_ICON`, la seule routine des alertes (les quatre autres lui donnent leur icône) ; `PARAM_TEXT` ; `GET_D_ITEM` et `SET_D_ITEM` ; `HIDE_D_ITEM` et `SHOW_D_ITEM` ; `GET_I_TEXT`, `SET_I_TEXT`, `SEL_I_TEXT`.

```ada
--|       INVOKING ALERTS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION ALERT_ICON
function ALERT_ICON ( ID :SHORT; FILTER :ADDRESS; THE_ICON :TOOL_UTILS.ICON_HDL ) return ITEM_ID is  --| L'ALERTE DE LA RESSOURCE 'DLOG' ID. SON STADE
  H                         : constant MEMORY.HDL         := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), ID );  --| (0 A 3) MONTE A CHAQUE APPEL DE SUITE DE LA MEME
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| ALERTE ; IL DONNE LE SON, DIT SI LA BOITE EST
  E                         : ETATS.HDL;                     --| MONTREE ET QUEL BOUTON EST CELUI PAR DEFAUT
  ST                        : STAGE;                         --| (BOLD_ITM : OK, SINON ANNULER). REND L'ITEM
  D                         : DIALOG                      := null;  --| TOUCHE ; 0 SANS BOITE OU SI LA RESSOURCE MANQUE
  ATTRS                     : HDL_ATTRS;                     --| (C'ETAIT CONSTRAINT_ERROR). LOT 6Q : L'ICONE ET
  R                         : ITEM_ID;                       --| LE CONTOUR DU BOUTON PAR DEFAUT SONT DANS LA
begin                                                        --| FICHE, DONC RETRACES A CHAQUE MISE A JOUR
  if H = null then return NO_ITEM_ID; end if;                --| (L'ICONE ETAIT TRACEE UNE FOIS ET PERDUE A LA
  E := ETAT_DU_PROGRAMME;                                    --| PREMIERE ; BOLD_ITM ETAIT IGNORE) ; LA FENETRE
  if E.all.all.O.ALERTE /= ID then                           --| EST MONTREE ; LE PORT COURANT EST RENDU
    E.all.all.O.ALERTE := ID;
    E.all.all.O.STADE := 0;
  elsif E.all.all.O.STADE < 3 then
    E.all.all.O.STADE := E.all.all.O.STADE + 1;
  end if;
  ST := TO_DLOG_HDL( H ).all.all.E.STAGES( STAGE_NUM( E.all.all.O.STADE ) );
  SONNE( SHORT( ST.SOUND ) );
  if not ST.BOX_DRWN then return NO_ITEM_ID; end if;
  ATTRS := H_GET_STATE( H );
  HNO_PURGE( H );
  D := NEW_DIALOG( TO_DLOG_HDL( H ) );
  H_SET_STATE( H, ATTRS );
  if D = null then
    SET_PORT( SAUVE );
    return NO_ITEM_ID;
  end if;
  D.all.all.E.ICONE := ICNS.TO_HDL( THE_ICON );
  D.all.all.E.CONTOUR := TRUE;
  if ST.BOLD_ITM then D.all.all.E.A_DEF_ITEM := 1; else D.all.all.E.A_DEF_ITEM := 2; end if;
  if not WINDOWS.VISIBLE( D.all.all.E.WIN ) then SHOW_WINDOW( D.all.all.E.WIN ); end if;
  R := MODAL_DIALOG( D, FILTER );
  DISPOSE_DIALOG( D );
  SET_PORT( SAUVE );
  return R;
exception
  when others =>
    if D /= null then DISPOSE_DIALOG( D ); end if;
    SET_PORT( SAUVE );
    raise;
end ALERT_ICON;

--|       FUNCTION ALERT
function ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is  --| SANS ICONE
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, null );
end ALERT;

--|       FUNCTION STOP_ALERT
function STOP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( ALERT_ICON_ID ) );
end STOP_ALERT;

--|       FUNCTION NOTE_ALERT
function NOTE_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( NOTE_ICON_ID ) );
end NOTE_ALERT;

--|       FUNCTION CAUTION_ALERT
function CAUTION_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( CAUTION_ICON_ID ) );
end CAUTION_ALERT;

--|       PROCEDURE COULD_ALERT
procedure COULD_ALERT ( ALERT_ID :SHORT ) is                 --| UNE ALERTE EST UNE RESSOURCE 'DLOG' (LOT 6Q :
begin                                                        --| NE FAISAIT RIEN)
  COULD_DIALOG( ALERT_ID );
end COULD_ALERT;

--|       PROCEDURE FREE_ALERT
procedure FREE_ALERT ( ALERT_ID :SHORT ) is
begin
  FREE_DIALOG( ALERT_ID );
end FREE_ALERT;

--|       FUNCTION GET_ALRT_STAGE
function GET_ALRT_STAGE return SHORT is                      --| LE STADE DE LA DERNIERE ALERTE DU PROGRAMME, -1
  E                         : constant ETATS.HDL          := ETAT_LU;  --| AVANT LA PREMIERE ET APRES RESET_ALRT_STAGE
begin
  if E = null then return -1; end if;
  return E.all.all.O.STADE;
end GET_ALRT_STAGE;

--|       PROCEDURE RESET_ALRT_STAGE
procedure RESET_ALRT_STAGE is                                --| LA PROCHAINE ALERTE SERA AU STADE 0
  E                         : constant ETATS.HDL          := ETAT_LU;
begin
  if E /= null then E.all.all.O.STADE := -1; end if;
end RESET_ALRT_STAGE;

--|---------------------------------------------------------------------------------------------------------------------
--|       MANIPULATING ITEMS IN DIALOGS AND ALERTS
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE PARAM_TEXT
procedure PARAM_TEXT ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" ) is  --| LES TEXTES QUI REMPLACENT ^0 A ^3 DANS LES
  E                         : constant ETATS.HDL          := ETAT_DU_PROGRAMME;  --| TEXTES FIXES DES DIALOGUES DU PROGRAMME, AU
                                                             --| TRACE (255 CARACTERES AU PLUS CHACUN)
  procedure POSE ( K :NATURAL; S :STRING ) is
    L                         : NATURAL                     := S'LENGTH;
  begin
    if L > 255 then L := 255; end if;
    E.all.all.O.PARAMS( K ).LEN := UBYTE( L );
    E.all.all.O.PARAMS( K ).S( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
  end POSE;

begin
  POSE( 0, PARAM0 ); POSE( 1, PARAM1 ); POSE( 2, PARAM2 ); POSE( 3, PARAM3 );
end PARAM_TEXT;

--|       PROCEDURE GET_D_ITEM
procedure GET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN; ITEM :out HDL;
      BOX :out RECT ) is                                     --| L'ITEM ; HORS DE LA TABLE OU DIALOGUE NUL : UN
  IT                        : ITEM_RECORD;                   --| ITEM UTILISATEUR INACTIF, SANS POIGNEE, DE
begin                                                        --| BOITE VIDE (C'ETAIT CONSTRAINT_ERROR)
  if not VALIDE( THE_DIALOG, ITEM_NO ) then
    ITEM_TYP := USER_ITEM; ENABLED := FALSE; ITEM := null; BOX := RECT_VIDE;
    return;
  end if;
  IT := THE_DIALOG.all.all.T( ITEM_NO );
  ITEM_TYP := IT.KIND; ENABLED := IT.ENABLED; ITEM := IT.H; BOX := IT.BOUNDS;
end GET_D_ITEM;

--|       PROCEDURE SET_D_ITEM
procedure SET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT ) is
  D                         : constant DIALOG             := THE_DIALOG;  --| L'ITEM EST REMPLACE (RIEN N'EST TRACE NI
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| RENDU). HORS DE LA TABLE : RIEN. LOT 6Q : SI
  TEH                       : TE_HDL;                        --| C'ETAIT LE CHAMP COURANT, L'EDITEUR REPREND SON
  SD, SF                    : NATURAL;                       --| TEXTE ET SA BOITE EN GARDANT LA SELECTION ;
  OUVERT                    : BOOLEAN;                       --| S'IL N'EST PLUS UN CHAMP VISIBLE, LE CHAMP
begin                                                        --| VISIBLE SUIVANT DEVIENT COURANT
  if not VALIDE( D, ITEM_NO ) then return; end if;
  D.all.all.T( ITEM_NO ) := ( KIND => ITEM_TYP, ENABLED => ENABLED, BOUNDS => BOX, H => ITEM );
  if D.all.all.E.EDIT_FIELD /= ITEM_NO then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  OUVERT := D.all.all.E.EDIT_OPEN;
  TEH := D.all.all.E.TEXT_H;
  if ITEM_TYP = EDIT_TEXT and then not CACHE( BOX ) and then TEH /= null then
    SD := TEH.all.all.E.SEL_START; SF := TEH.all.all.E.SEL_END;
    TE_DEACTIVATE( TEH );
    CHARGE_CHAMP( D, ITEM_NO, TOUT => FALSE );
    TEH := D.all.all.E.TEXT_H;
    TE_SET_SELECT( SD, SF, TEH );
    if OUVERT then TE_ACTIVATE( TEH ); end if;
  else
    CHAMP_COURANT( D, CHAMP_SUIVANT( D, ITEM_NO ), ACTIF => OUVERT );
  end if;
  SET_PORT( SAUVE );
end SET_D_ITEM;

--|       PROCEDURE HIDE_D_ITEM
procedure HIDE_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is  --| L'ITEM EST CACHE : SA BOITE DECALEE DE 16384,
  D                         : constant DIALOG             := THE_DIALOG;  --| SA PLACE EFFACEE ET A METTRE A JOUR (AVEC LE
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| CADRE D'UN CHAMP, LE CONTOUR D'UN BOUTON).
  IT                        : ITEM_RECORD;                   --| LOT 6Q : SON CONTROLE EST CACHE (IL RESTAIT, ET
  R                         : RECT;                          --| REPONDAIT) ; SI C'ETAIT LE CHAMP COURANT, LE
begin                                                        --| CHAMP VISIBLE SUIVANT LE DEVIENT (EDIT_FIELD
  if not VALIDE( D, THE_ITEM ) then return; end if;          --| DESIGNAIT ENCORE LE CHAMP CACHE)
  IT := D.all.all.T( THE_ITEM );
  if CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  R := IT.BOUNDS;
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;
  if IT.KIND = BUTTON then INSET_RECT( R, ( H => -4, V => -4 ) ); end if;
  OFFSET_RECT( IT.BOUNDS, ( H => LOIN, V => 0 ) );
  D.all.all.T( THE_ITEM ).BOUNDS := IT.BOUNDS;
  if EST_CONTROLE( IT.KIND ) and then IT.H /= null then HIDE_CONTROL( TO_CONTROL( IT.H ) ); end if;
  if D.all.all.E.EDIT_FIELD = THE_ITEM then
    CHAMP_COURANT( D, CHAMP_SUIVANT( D, THE_ITEM ), ACTIF => D.all.all.E.EDIT_OPEN );
  end if;
  ERASE_RECT( R );
  INVAL_RECT( R );
  SET_PORT( SAUVE );
end HIDE_D_ITEM;

--|       PROCEDURE SHOW_D_ITEM
procedure SHOW_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is  --| L'ITEM CACHE REVIENT : SA BOITE, SON CONTROLE,
  D                         : constant DIALOG             := THE_DIALOG;  --| ET SA PLACE EST A METTRE A JOUR (LOT 6Q : ELLE
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| ETAIT VALIDEE, L'ITEM NE REVENAIT PAS A
  IT                        : ITEM_RECORD;                   --| L'ECRAN). UN CHAMP DE SAISIE MONTRE DEVIENT LE
  R                         : RECT;                          --| CHAMP COURANT S'IL N'Y EN A PAS, OUVERT SI LA
begin                                                        --| FENETRE EST ACTIVE
  if not VALIDE( D, THE_ITEM ) then return; end if;
  IT := D.all.all.T( THE_ITEM );
  if not CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  OFFSET_RECT( IT.BOUNDS, ( H => -LOIN, V => 0 ) );
  D.all.all.T( THE_ITEM ).BOUNDS := IT.BOUNDS;
  R := IT.BOUNDS;
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;
  if IT.KIND = BUTTON then INSET_RECT( R, ( H => -4, V => -4 ) ); end if;
  if EST_CONTROLE( IT.KIND ) and then IT.H /= null then SHOW_CONTROL( TO_CONTROL( IT.H ) ); end if;
  INVAL_RECT( R );
  if IT.KIND = EDIT_TEXT and then D.all.all.E.EDIT_FIELD = 0 then
    CHAMP_COURANT( D, THE_ITEM, ACTIF => HILITED( D.all.all.E.WIN ) );
  end if;
  SET_PORT( SAUVE );
end SHOW_D_ITEM;

--|       PROCEDURE GET_I_TEXT
procedure GET_I_TEXT ( ITEM :HDL; TEXT :in out STR255 ) is   --| LE TEXTE D'UN ITEM, SES 255 PREMIERS CARACTERES
  S                         : constant STRING             := TEXTE_DE( TO_STRING_HDL( ITEM ) );  --| AU PLUS ; POIGNEE NULLE : VIDE (C'ETAIT
  L                         : NATURAL                     := S'LENGTH;  --| CONSTRAINT_ERROR DANS LES DEUX CAS)
begin
  if L > 255 then L := 255; end if;
  TEXT.LEN := UBYTE( L );
  TEXT.S( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
end GET_I_TEXT;

--|       PROCEDURE SET_I_TEXT
procedure SET_I_TEXT ( ITEM :HDL; TEXT :STRING ) is          --| LE TEXTE D'UN ITEM EST REMPLACE ET L'ITEM
  E                         : constant ETATS.HDL          := ETAT_LU;  --| RETRACE (INSIDE MACINTOSH). LOT 6Q : LE
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| DIALOGUE DE L'ITEM EST CHERCHE DANS LA LISTE DU
  D                         : DIALOG;                        --| PROGRAMME (RIEN N'ETAIT TRACE) ; SI C'EST LE
  TROUVE                    : ITEM_ID                     := NO_ITEM_ID;  --| CHAMP COURANT, L'EDITEUR REFAIT SES LIGNES, LE
  IT                        : ITEM_RECORD;                   --| POINT D'INSERTION VA A LA FIN (SES LONGUEURS
  TEH                       : TE_HDL;                        --| RESTAIENT CELLES DE L'ANCIEN TEXTE). POIGNEE
  AVANT                     : RGN_HDL;                       --| NULLE : RIEN
begin
  if ITEM = null then return; end if;
  POSE_TEXTE( TO_STRING_HDL( ITEM ), TEXT );
  if E = null then return; end if;
  D := E.all.all.O.LISTE;
  while D /= null loop
    for N in 1 .. NOMBRE( D ) loop
      IT := D.all.all.T( N );
      if IT.H = ITEM and then ( IT.KIND = STATIC_TEXT or IT.KIND = EDIT_TEXT ) then
        TROUVE := N;
        exit;
      end if;
    end loop;
    exit when TROUVE /= NO_ITEM_ID;
    D := D.all.all.NEXT;
  end loop;
  if D = null then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  if D.all.all.E.EDIT_FIELD = TROUVE and then D.all.all.E.TEXT_H /= null then
    TEH := D.all.all.E.TEXT_H;
    TE_SET_TEXT( TO_STRING_HDL( ITEM ), TEH );
    D.all.all.E.TEXT_H := TEH;
  end if;
  if WINDOWS.VISIBLE( D.all.all.E.WIN ) then
    AVANT := NEW_RGN;
    GET_CLIP( AVANT );
    TRACE_ITEM( D, TROUVE, AVANT );
    SET_CLIP( AVANT );
    DISPOSE_RGN( AVANT );
  end if;
  SET_PORT( SAUVE );
end SET_I_TEXT;

--|       PROCEDURE SEL_I_TEXT
procedure SEL_I_TEXT ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL ) is  --| LE CHAMP DE SAISIE ITEM_NO DEVIENT COURANT ET
  D                         : constant DIALOG             := THE_DIALOG;  --| S'OUVRE, AVEC CETTE SELECTION (RAMENEE AU
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| TEXTE). LOT 6Q : UN ITEM QUI N'EST PAS UN CHAMP
  IT                        : ITEM_RECORD;                   --| DE SAISIE VISIBLE : RIEN (L'EDITEUR PRENAIT LE
  TEH                       : TE_HDL;                        --| TEXTE D'UN BOUTON) ; L'EDITEUR PREND LA BOITE
begin                                                        --| DU CHAMP (IL GARDAIT CELLE DU PRECEDENT)
  if not VALIDE( D, ITEM_NO ) then return; end if;
  IT := D.all.all.T( ITEM_NO );
  if IT.KIND /= EDIT_TEXT or else CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  if D.all.all.E.EDIT_FIELD /= ITEM_NO or else D.all.all.E.TEXT_H = null then
    CHAMP_COURANT( D, ITEM_NO, ACTIF => FALSE, TOUT => FALSE );
  end if;
  TEH := D.all.all.E.TEXT_H;
  TE_SET_SELECT( STRT_SEL, END_SEL, TEH );
  if not D.all.all.E.EDIT_OPEN then
    TE_ACTIVATE( TEH );
    D.all.all.E.EDIT_OPEN := TRUE;
  end if;
  SET_PORT( SAUVE );
end SEL_I_TEXT;

--======================================================================================================================
begin
  STD_FILTER_PROC := STD_FILTER'ADDRESS;
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DIALOGS ) := DIALOGS_TOC'ADDRESS;
  end if;
--======================================================================================================================
end       IMPL;
```

Après `end IMPL;` vient la ligne de soulignement (`====`), dernière du fichier.
