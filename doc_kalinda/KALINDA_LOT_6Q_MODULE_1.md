# KALINDA — Lot 6q : `kalinda-dialogs-impl.adb` (1/3)

Suite de `KALINDA_LOT_6Q.md` (6q.4). `src/impl_sys/kalinda-dialogs-impl.adb` tel qu'il est après le lot 6q, entier, en trois documents : ici l'en-tête, les déclarations, les règles du module, l'état du programme, les textes, le champ de saisie courant, la création et la destruction ; puis le tracé et les événements (`_2`) ; puis les alertes, les items et l'élaboration (`_3`). Les commentaires `--|` sont ramenés en colonne 61 pour tenir dans la page ; dans le fichier ils sont en colonne 121.

Pour lire dans l'ordre : les règles (le commentaire « LOT 6Q ») ; `ETAT_DU_PROGRAMME`, l'état des dialogues d'un programme, créé au premier besoin ; `CHAINE_DE`, `NOUVEAU_TEXTE`, `POSE_TEXTE`, `TEXTE_DE`, les seules à toucher une poignée de texte ; `SUBSTITUE`, les `^0` à `^3` remplacés au tracé ; `CHARGE_CHAMP` et `CHAMP_COURANT`, les seules à changer le champ de saisie courant et à donner un texte à l'éditeur ; puis `DISPOSE_DIALOG` et `NEW_DIALOG`.

```ada
--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA, ASM_CODE, GLOBALES;
use  KALINDA;

separate( KALINDA.DIALOGS )
--======================================================================================================================
                    package body                            IMPL                          is

--======================================================================================================================
  use SYSTEM, TYPES, MEMORY, DRAW, EVENTS, TOOL_UTILS, WINDOWS, CONTROLS, TEXT_EDIT;

                                        -- INITIALIZATION

  procedure ERROR_SOUND                 ( SOUND_PROC :ADDRESS );  --| (0)
  procedure SET_DA_FONT                 ( FONT_NUM :SHORT );  --| (1)

                                        -- CREATING AND DISPOSING OF DIALOGS

  function  NEW_DIALOG                  ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW )        return DIALOG;  --| (2)
  function  GET_NEW_DIALOG              ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW )           return DIALOG;  --| (3)
  procedure DISPOSE_DIALOG              ( THE_DIALOG :in out DIALOG );  --| (4)
  procedure COULD_DIALOG                ( DIALOG_ID :SHORT );  --| (5)
  procedure FREE_DIALOG                 ( DIALOG_ID :SHORT );  --| (6)

                                        -- HANDLING DIALOG EVENTS

  function  MODAL_DIALOG                ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )      return ITEM_ID;  --| (7)
  function  IS_DIALOG_EVENT             ( THE_EVENT :EVENT_RECORD )                                 return BOOLEAN;  --| (8)
  function  FIND_D_ITEM                 ( PT :POINT; DANS :DIALOG )                                 return ITEM_ID;  --| (9)
  procedure DIALOG_SELECT               ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;  --| (10)
                                          ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );
  procedure DLG_CUT                     ( THE_DIALOG :DIALOG );  --| (11)
  procedure DLG_COPY                    ( THE_DIALOG :DIALOG );  --| (12)
  procedure DLG_PASTE                   ( THE_DIALOG :DIALOG );  --| (13)
  procedure DLG_DELETE                  ( THE_DIALOG :DIALOG );  --| (14)
  procedure DRAW_DIALOG                 ( THE_DIALOG :DIALOG );  --| (15)
  procedure UPDATE_DIALOG               ( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL );  --| (16)

                                        -- INVOKING ALERTS

  function  ALERT                       ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;  --| (17)
  function  STOP_ALERT                  ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;  --| (18)
  function  NOTE_ALERT                  ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;  --| (19)
  function  CAUTION_ALERT               ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;  --| (20)
  procedure COULD_ALERT                 ( ALERT_ID :SHORT );  --| (21)
  procedure FREE_ALERT                  ( ALERT_ID :SHORT );  --| (22)

                                        -- MANIPULATING ITEMS IN DIALOGS AND ALERTS

  procedure PARAM_TEXT                  ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" );  --| (23)
  procedure GET_D_ITEM                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;  --| (24)
                                          ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;
                                          ITEM :out HDL; BOX :out RECT );
  procedure SET_D_ITEM                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;  --| (25)
                                          ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT );
  procedure HIDE_D_ITEM                 ( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM );  --| (26)
  procedure SHOW_D_ITEM                 ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM );  --| (27)
  procedure GET_I_TEXT                  ( ITEM :HDL; TEXT :in out STR255 );  --| (28)
  procedure SET_I_TEXT                  ( ITEM :HDL; TEXT : STRING );  --| (29)
  procedure SEL_I_TEXT                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL );  --| (30)
  function  GET_ALRT_STAGE                                                                          return SHORT;  --| (31)
  procedure RESET_ALRT_STAGE;                                --| (32)


  DIALOGS_TOC                 : constant DISPATCH.TOC ( 0..32 ) := (  --| TABLE DE SAUT
                              -- 0  A  7
                              ERROR_SOUND'ADDRESS,          SET_DA_FONT'ADDRESS,
                              NEW_DIALOG'ADDRESS,           GET_NEW_DIALOG'ADDRESS,
                              DISPOSE_DIALOG'ADDRESS,       COULD_DIALOG'ADDRESS,
                              FREE_DIALOG'ADDRESS,          MODAL_DIALOG'ADDRESS,
                              -- 8  A  15
                              IS_DIALOG_EVENT'ADDRESS,      FIND_D_ITEM'ADDRESS,
                              DIALOG_SELECT'ADDRESS,        DLG_CUT'ADDRESS,
                              DLG_COPY'ADDRESS,             DLG_PASTE'ADDRESS,
                              DLG_DELETE'ADDRESS,           DRAW_DIALOG'ADDRESS,
                              -- 16  A  23
                              UPDATE_DIALOG'ADDRESS,        ALERT'ADDRESS,
                              STOP_ALERT'ADDRESS,           NOTE_ALERT'ADDRESS,
                              CAUTION_ALERT'ADDRESS,        COULD_ALERT'ADDRESS,
                              FREE_ALERT'ADDRESS,           PARAM_TEXT'ADDRESS,
                              -- 24  A  31
                              GET_D_ITEM'ADDRESS,           SET_D_ITEM'ADDRESS,
                              HIDE_D_ITEM'ADDRESS,          SHOW_D_ITEM'ADDRESS,
                              GET_I_TEXT'ADDRESS,           SET_I_TEXT'ADDRESS,
                              SEL_I_TEXT'ADDRESS,           GET_ALRT_STAGE'ADDRESS,
                              -- 32  A  32
                              RESET_ALRT_STAGE'ADDRESS
                              );



--|---------------------------------------------------------------------------------------------------------------------
--|       LOT 6Q. LES REGLES DU MODULE.
--|
--|       UN DIALOGUE EST UN BLOC RELOGEABLE : SA FICHE (LA FENETRE, L'EDITEUR DU CHAMP DE SAISIE COURANT, LE NUMERO DE CE
--|       CHAMP, S'IL EST OUVERT, LE BOUTON PAR DEFAUT, L'ICONE ET LE CONTOUR D'UNE ALERTE) PUIS LA TABLE DE SES ITEMS
--|       (GENRE, ACTIF OU NON, BOITE, POIGNEE). LA POIGNEE D'UN ITEM EST SON CONTROLE (BUTTON, CHECK, RADIO,
--|       USER_CONTROL), SON TEXTE (STATIC_TEXT, EDIT_TEXT : UNE POIGNEE PAR ITEM, JAMAIS NULLE A LA CREATION), SON ICONE
--|       OU SON IMAGE (RESSOURCES), OU L'ADRESSE D'UNE VARIABLE QUI PORTE CELLE DE SA PROCEDURE (USER_ITEM). AUCUNE
--|       ROUTINE NE GARDE UN RENOMMAGE DE LA FICHE OU DE LA TABLE A TRAVERS UNE ALLOCATION : ELLES SONT RELUES PAR LA
--|       POIGNEE (LE BLOC BOUGEAIT SOUS LES RENOMMAGES DE NEW_DIALOG, DISPOSE_DIALOG, DIALOG_SELECT, DRAW_DIALOG...).
--|
--|       UN SEUL EDITEUR PAR DIALOGUE (TEXT_H) : IL NE SERT QU'AU CHAMP DE SAISIE COURANT (EDIT_FIELD), DONT IL PARTAGE
--|       LE TEXTE (SON H_TEXT EST LA POIGNEE DE L'ITEM) ET LA BOITE. EDIT_OPEN DIT QUE CET EDITEUR EST ACTIF (LA SELECTION
--|       OU LE TRAIT D'INSERTION SE VOIENT, LA FRAPPE Y VA). LES TEXTES FIXES ET LES AUTRES CHAMPS SONT TRACES PAR
--|       TEXT_BOX (L'EDITEUR UNIQUE CHANGEAIT DE TEXTE A CHAQUE TRACE, ET LE CHAMP PERDAIT SA SELECTION). UN ITEM CACHE
--|       (HIDE_D_ITEM) A SA BOITE DECALEE DE 16384 VERS LA DROITE.
--|
--|       CHAQUE PROGRAMME A SON ETAT (UN BLOC DE SA ZONE, CREE AU PREMIER BESOIN, DONT LA POIGNEE EST DANS SES GLOBALES) :
--|       LES QUATRE TEXTES DE PARAM_TEXT, LE STADE ET LE NUMERO DE SA DERNIERE ALERTE, SA PROCEDURE DE SON, LA POLICE DE
--|       SES DIALOGUES ET LA LISTE DE SES DIALOGUES (ILS ETAIENT COMMUNS A TOUS LES PROGRAMMES : L'ADRESSE DE LA
--|       PROCEDURE DE SON D'UN PROGRAMME FINI RESTAIT APPELEE).
--|
--|       UNE ROUTINE REND LE PORT COURANT ET LA DECOUPE DU PORT DU DIALOGUE COMME ELLE LES A TROUVES, SAUF NEW_DIALOG
--|       QUI LAISSE COURANT LE PORT DU DIALOGUE (COMME NEW_WINDOW). UN DIALOGUE NUL, UN ITEM HORS DE LA TABLE, UNE
--|       RESSOURCE ABSENTE NE FONT RIEN (C'ETAIT CONSTRAINT_ERROR).
--|---------------------------------------------------------------------------------------------------------------------

type TEXTES_PARAM is array ( 0 .. 3 ) of STR255;
type ETAT is record                                          --| L'ETAT DES DIALOGUES D'UN PROGRAMME
  PARAMS                    : TEXTES_PARAM;                  --| LES ^0 A ^3 (PARAM_TEXT)
  STADE                     : SHORT;                         --| LE STADE DE LA DERNIERE ALERTE, -1 AVANT
  ALERTE                    : SHORT;                         --| SON NUMERO
  SON_FIXE                  : BOOLEAN;                       --| ERROR_SOUND A ETE APPELEE
  SON                       : ADDRESS;                       --| LA PROCEDURE DE SON (NULLE : LE SILENCE)
  POLICE                    : SHORT;                         --| LA POLICE DES DIALOGUES (SET_DA_FONT)
  LISTE                     : DIALOG;                        --| SES DIALOGUES, CHAINES PAR LE CHAMP NEXT
end record;
package ETATS is new MEMORY.HANDLES( ETAT );

LOIN                      : constant SHORT              := 16384;  --| LE DECALAGE D'UN ITEM CACHE
LIEU_ICONE                : constant RECT               := ( ( H => 20, V => 10 ), ( H => 52, V => 42 ) );  --| L'ICONE D'UNE ALERTE
RECT_VIDE                 : constant RECT               := ( ( H => 0, V => 0 ), ( H => 0, V => 0 ) );

function "=" ( A, B :TE_HDL ) return BOOLEAN renames TE_RECS."=";
function "=" ( A, B :RGN_HDL ) return BOOLEAN renames RGNS."=";
function "=" ( A, B :ICON_HDL ) return BOOLEAN renames ICNS."=";
function "=" ( A, B :DLOGS.HDL ) return BOOLEAN renames DLOGS."=";
function "=" ( A, B :ETATS.HDL ) return BOOLEAN renames ETATS."=";

function TO_STRING_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, STRING_HDL );
function TO_CONTROL is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROLS.CONTROL );
function TO_HDL is new UNCHECKED_CONVERSION( CONTROLS.CONTROL, MEMORY.HDL );
function TO_ICON_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, TOOL_UTILS.ICON_HDL );
function TO_DLOG_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, DLOGS.HDL );
function TO_WINDOW is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

--|---------------------------------------------------------------------------------------------------------------------
--|       L'ETAT DU PROGRAMME
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION ETAT_LU
function ETAT_LU return ETATS.HDL is                         --| L'ETAT DU PROGRAMME COURANT, NUL S'IL N'A
begin                                                        --| ENCORE RIEN DEMANDE
  return ETATS.TO_HDL( GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.DIALOGUES );
end ETAT_LU;

--|       FUNCTION ETAT_DU_PROGRAMME
function ETAT_DU_PROGRAMME return ETATS.HDL is               --| LE MEME, CREE AU BESOIN (UNE ALLOCATION : LES
  E                         : ETATS.HDL                   := ETAT_LU;  --| BLOCS PEUVENT BOUGER)
begin
  if E = null then
    E := ETATS.NEW_HANDLE;
    E.all.all.O := ( PARAMS => ( others => ( 0, ( others => ' ' ) ) ), STADE => -1, ALERTE => SHORT'FIRST, SON_FIXE => FALSE,
      SON => NULL_ADDRESS, POLICE => FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT ), LISTE => null );
    GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.DIALOGUES := ETATS.TO_HDL( E );
  end if;
  return E;
end ETAT_DU_PROGRAMME;

--|       PROCEDURE STD_SOUND_PROC
procedure STD_SOUND_PROC ( SOUND_NO :SHORT ) is              --| LE SON STANDARD : AUTANT DE BIPS QUE LE
begin                                                        --| NUMERO (0 A 3)
  for N in 1 .. SOUND_NO loop
    exit when N > 3;
    ASM_CODE.BIP( FREQ => 700, MSEC => 400 );
    ASM_CODE.WAIT( 300 );
  end loop;
end STD_SOUND_PROC;

--|       PROCEDURE SONNE
procedure SONNE ( SOUND_NO :SHORT ) is                       --| LA PROCEDURE DE SON DU PROGRAMME ; APRES
  E                         : constant ETATS.HDL          := ETAT_LU;  --| ERROR_SOUND( NULL_ADDRESS ), LE SILENCE
  ADR                       : ADDRESS;                       --| (INSIDE MACINTOSH ; C'ETAIT UN SAUT A
begin                                                        --| L'ADRESSE NULLE)
  if E = null or else not E.all.all.O.SON_FIXE then
    STD_SOUND_PROC( SOUND_NO );
    return;
  end if;
  ADR := E.all.all.O.SON;
  if ADR /= NULL_ADDRESS then
    declare
      procedure MY_SOUND ( SOUND_NO :SHORT );
      pragma INTERFACE( ADA, MY_SOUND );
      for MY_SOUND use at ADR;
    begin
      MY_SOUND( SOUND_NO );
    end;
  end if;
end SONNE;

--|---------------------------------------------------------------------------------------------------------------------
--|       INITIALIZATION
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE ERROR_SOUND
procedure ERROR_SOUND ( SOUND_PROC :ADDRESS ) is             --| LA PROCEDURE DE SON DU PROGRAMME ; NULLE : LE
  E                         : constant ETATS.HDL          := ETAT_DU_PROGRAMME;  --| SILENCE
begin
  E.all.all.O.SON_FIXE := TRUE;
  E.all.all.O.SON := SOUND_PROC;
end ERROR_SOUND;

--|       PROCEDURE SET_DA_FONT
procedure SET_DA_FONT ( FONT_NUM :SHORT ) is                 --| LA POLICE DES DIALOGUES CREES ENSUITE PAR LE
  E                         : constant ETATS.HDL          := ETAT_DU_PROGRAMME;  --| PROGRAMME
begin
  E.all.all.O.POLICE := FONT_NUM;
end SET_DA_FONT;

--|---------------------------------------------------------------------------------------------------------------------
--|       LES ITEMS ET LES TEXTES
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NOMBRE
function NOMBRE ( D :DIALOG ) return ITEM_ID is              --| LE NOMBRE D'ITEMS (0 POUR UN DIALOGUE NUL)
begin
  if D = null then return 0; end if;
  return ITEM_ID( D.all.all.T'LENGTH );
end NOMBRE;

--|       FUNCTION VALIDE
function VALIDE ( D :DIALOG; N :ITEM_ID ) return BOOLEAN is  --| N EST UN ITEM DU DIALOGUE
begin
  return N >= 1 and then N <= NOMBRE( D );
end VALIDE;

--|       FUNCTION CACHE
function CACHE ( B :RECT ) return BOOLEAN is                 --| LA BOITE D'UN ITEM CACHE
begin
  return B.TOP_LEFT.H >= LOIN / 2;
end CACHE;

--|       FUNCTION EST_CONTROLE
function EST_CONTROLE ( K :ITEM_TYPE ) return BOOLEAN is
begin
  return K = BUTTON or K = CHECK or K = RADIO or K = USER_CONTROL;
end EST_CONTROLE;

--|       PROCEDURE CHAINE_DE
procedure CHAINE_DE ( LISTE :SHORT; INDEX :SHORT; S :in out STR255 ) is  --| LA CHAINE INDEX DE LA STR# LISTE ; VIDE SI LA
  H                         : constant STRING_HDL         := TO_STRING_HDL( RESOURCES.GET_RESOURCE( ( 'S', 'T', 'R', '#' ), LISTE ) );  --| LISTE MANQUE OU SI L'INDICE EN SORT
  FIN                       : NATURAL;                       --| (GET_IND_STRING DEREFERENCAIT UNE POIGNEE
  IC                        : NATURAL                     := 1;  --| NULLE, OU LISAIT AU-DELA DE LA LISTE)
  L                         : NATURAL;
begin
  S.LEN := 0;
  if H = null or INDEX < 1 then return; end if;
  FIN := H.all.all.E;
  if FIN > H.all.all.T'LAST then FIN := H.all.all.T'LAST; end if;
  for N in 2 .. INDEX loop
    if IC > FIN then return; end if;
    IC := IC + CHAR'POS( H.all.all.T( IC ) ) + 1;
  end loop;
  if IC > FIN then return; end if;
  L := CHAR'POS( H.all.all.T( IC ) );
  if IC + L > FIN then L := FIN - IC; end if;
  S.LEN := UBYTE( L );
  S.S( 1 .. L ) := STRING( H.all.all.T( IC + 1 .. IC + L ) );
end CHAINE_DE;

--|       FUNCTION NOUVEAU_TEXTE
function NOUVEAU_TEXTE ( S :STRING ) return STRING_HDL is    --| UNE POIGNEE DE TEXTE, JAMAIS NULLE (NEW_STRING
  H                         : STRING_HDL;                    --| REND NUL POUR UNE CHAINE VIDE)
begin
  if S'LENGTH < 8 then H := STRS.NEW_HANDLE( 8 ); else H := STRS.NEW_HANDLE( S'LENGTH ); end if;
  H.all.all.E := S'LENGTH;
  H.all.all.T( 1 .. S'LENGTH ) := STRS.TABLE_ELEMENTS( S );
  return H;
end NOUVEAU_TEXTE;

--|       PROCEDURE POSE_TEXTE
procedure POSE_TEXTE ( H :STRING_HDL; S :STRING ) is         --| LE TEXTE DE LA POIGNEE DEVIENT S (SET_STRING
begin                                                        --| ECRIVAIT AUX INDICES DE S, PAS A PARTIR DE 1)
  if STRS.GET_HANDLE_SIZE( H ) < S'LENGTH then STRS.SET_HANDLE_SIZE( H, S'LENGTH ); end if;
  H.all.all.E := S'LENGTH;
  H.all.all.T( 1 .. S'LENGTH ) := STRS.TABLE_ELEMENTS( S );
end POSE_TEXTE;

--|       FUNCTION TEXTE_DE
function TEXTE_DE ( H :STRING_HDL ) return STRING is         --| UNE COPIE DU TEXTE
  L                         : NATURAL;
begin
  if H = null then return ""; end if;
  L := H.all.all.E;
  if L > H.all.all.T'LENGTH then L := H.all.all.T'LENGTH; end if;
  return STRING( H.all.all.T( 1 .. L ) );
end TEXTE_DE;

--|       FUNCTION SUBSTITUE
function SUBSTITUE ( S :STRING ) return STRING is            --| LOT 6Q : LES ^0 A ^3 REMPLACES PAR LES TEXTES
  E                         : constant ETATS.HDL          := ETAT_LU;  --| DE PARAM_TEXT, TOUTES LES OCCURRENCES, EN UNE
  P                         : TEXTES_PARAM;                  --| PASSE (UN PARAMETRE N'EST PAS RELU). ILS LE
  T                         : constant STRING( 1 .. S'LENGTH ) := S;  --| SONT AU TRACE (INSIDE MACINTOSH) : ILS
  N                         : NATURAL                     := 0;  --| L'ETAIENT UNE FOIS, A LA CREATION DU DIALOGUE,
  I                         : NATURAL                     := 1;  --| ET SEULE LA PREMIERE OCCURRENCE

  function PARAM_EN ( I :NATURAL ) return BOOLEAN is         --| "^" SUIVI DE 0 A 3 EN T( I )
  begin
    return T( I ) = '^' and then I < T'LAST and then T( I + 1 ) in '0' .. '3';
  end PARAM_EN;

  function RANG ( I :NATURAL ) return NATURAL is
  begin
    return CHARACTER'POS( T( I + 1 ) ) - CHARACTER'POS( '0' );
  end RANG;

begin
  if E = null then return S; end if;
  P := E.all.all.O.PARAMS;
  while I <= T'LAST loop                                     --| LA LONGUEUR D'ABORD
    if PARAM_EN( I ) then
      N := N + NATURAL( P( RANG( I ) ).LEN ); I := I + 2;
    else
      N := N + 1; I := I + 1;
    end if;
  end loop;
  declare
    R                         : STRING( 1 .. N );
    K                         : NATURAL                     := 0;
    L                         : NATURAL;
  begin
    I := 1;
    while I <= T'LAST loop
      if PARAM_EN( I ) then
        L := NATURAL( P( RANG( I ) ).LEN );
        R( K + 1 .. K + L ) := P( RANG( I ) ).S( 1 .. L );
        K := K + L; I := I + 2;
      else
        K := K + 1; R( K ) := T( I ); I := I + 1;
      end if;
    end loop;
    return R;
  end;
end SUBSTITUE;

--|---------------------------------------------------------------------------------------------------------------------
--|       LE CHAMP DE SAISIE COURANT
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE CHARGE_CHAMP
procedure CHARGE_CHAMP ( D :DIALOG; N :ITEM_NUM; TOUT :BOOLEAN ) is  --| L'EDITEUR (CREE AU BESOIN, DANS LE PORT DU
  IT                        : constant ITEM_RECORD        := D.all.all.T( N );  --| DIALOGUE, QUI EST COURANT) PREND LE TEXTE ET LA
  TEH                       : TE_HDL                      := D.all.all.E.TEXT_H;  --| BOITE DU CHAMP N, QUI DEVIENT COURANT ; TOUT :
  VIDE                      : STRING_HDL                  := null;  --| TOUT SON TEXTE EST SELECTIONNE, SINON LE POINT
begin                                                        --| D'INSERTION EST A LA FIN
  if TEH = null then
    TEH := TE_NEW( IT.BOUNDS, IT.BOUNDS );
    VIDE := TE_GET_TEXT( TEH );                              --| LA POIGNEE DE TEXTE DE TE_NEW SERA RENDUE
  end if;                                                    --| (ELLE ETAIT PERDUE)
  TEH.all.all.E.DEST_RECT := IT.BOUNDS;
  TEH.all.all.E.VIEW_RECT := IT.BOUNDS;
  TEH.all.all.E.CLICK_LOC := -1;                             --| PAS DE CLIC PRECEDENT DANS CE CHAMP (UN CLIC
  TE_SET_TEXT( TO_STRING_HDL( IT.H ), TEH );                 --| SUIVANT VITE CELUI D'UN AUTRE CHAMP ETAIT DOUBLE)
  if VIDE /= null and then VIDE /= TE_GET_TEXT( TEH ) then STRS.DISPOS_HANDLE( VIDE ); end if;
  if TOUT then TE_SET_SELECT( 0, TEH.all.all.E.TE_LENGTH, TEH ); end if;
  D.all.all.T( N ).H := STRS.TO_HDL( TE_GET_TEXT( TEH ) );   --| (UN ITEM SANS TEXTE REPREND CELUI DE L'EDITEUR)
  D.all.all.E.TEXT_H := TEH;
  D.all.all.E.EDIT_FIELD := N;
end CHARGE_CHAMP;

--|       PROCEDURE CHAMP_COURANT
procedure CHAMP_COURANT ( D :DIALOG; N :ITEM_ID; ACTIF :BOOLEAN; TOUT :BOOLEAN := TRUE ) is  --| LE CHAMP COURANT DEVIENT N (0 : AUCUN) :
  TEH                       : constant TE_HDL             := D.all.all.E.TEXT_H;  --| L'ANCIEN EST ETEINT, N EST CHARGE ET, SI ACTIF,
begin                                                        --| OUVERT. LE PORT DU DIALOGUE EST COURANT
  if TEH /= null then TE_DEACTIVATE( TEH ); end if;
  D.all.all.E.EDIT_FIELD := N;
  D.all.all.E.EDIT_OPEN := FALSE;
  if N = 0 then return; end if;
  CHARGE_CHAMP( D, N, TOUT );
  if ACTIF then
    TE_ACTIVATE( D.all.all.E.TEXT_H );
    D.all.all.E.EDIT_OPEN := TRUE;
  end if;
end CHAMP_COURANT;

--|       FUNCTION CHAMP_SUIVANT
function CHAMP_SUIVANT ( D :DIALOG; APRES :ITEM_ID ) return ITEM_ID is  --| LE CHAMP DE SAISIE VISIBLE QUI SUIT APRES, EN
  NB                        : constant ITEM_ID            := NOMBRE( D );  --| REVENANT AU DEBUT ; 0 S'IL N'Y EN A PAS D'AUTRE
  K                         : ITEM_ID                     := APRES;
begin
  for I in 1 .. NB loop
    K := K mod NB + 1;
    if K /= APRES and then D.all.all.T( K ).KIND = EDIT_TEXT and then not CACHE( D.all.all.T( K ).BOUNDS ) then return K; end if;
  end loop;
  return 0;
end CHAMP_SUIVANT;

--|---------------------------------------------------------------------------------------------------------------------
--|       CREATING AND DISPOSING OF DIALOGS
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE DISPOSE_DIALOG
procedure DISPOSE_DIALOG ( THE_DIALOG :in out DIALOG ) is    --| LE DIALOGUE EST RETIRE DE LA LISTE DU PROGRAMME ;
  E                         : constant ETATS.HDL          := ETAT_LU;  --| SON EDITEUR, SA FENETRE (ET SES CONTROLES), LES
  D                         : DIALOG                      := THE_DIALOG;  --| TEXTES DE SES ITEMS STATIC_TEXT ET EDIT_TEXT ET
  P                         : DIALOG;                        --| SON BLOC SONT RENDUS ; L'ARGUMENT REVIENT NUL.
  TEH                       : TE_HDL;                        --| UN DIALOGUE NUL : RIEN. LOT 6Q : UN TEXTE N'EST
  W                         : WINDOW;                        --| RENDU QU'UNE FOIS (DEUX ITEMS PEUVENT PARTAGER
  IT, AUTRE                 : ITEM_RECORD;                   --| UNE POIGNEE) ; LES ICONES ET LES IMAGES SONT DES
  DEJA                      : BOOLEAN;                       --| RESSOURCES, ELLES RESTENT
begin
  if D = null then return; end if;
  if E /= null then
    if E.all.all.O.LISTE = D then
      E.all.all.O.LISTE := D.all.all.NEXT;
    else
      P := E.all.all.O.LISTE;
      while P /= null loop
        if P.all.all.NEXT = D then
          P.all.all.NEXT := D.all.all.NEXT;
          exit;
        end if;
        P := P.all.all.NEXT;
      end loop;
    end if;
  end if;
  TEH := D.all.all.E.TEXT_H;
  if TEH /= null then TE_DISPOSE( TEH ); end if;             --| LE TEXTE DE L'EDITEUR EST CELUI D'UN ITEM
  W := D.all.all.E.WIN;
  if W /= NO_WINDOW then DISPOSE_WINDOW( W ); end if;
  for N in 1 .. NOMBRE( D ) loop
    IT := D.all.all.T( N );
    if ( IT.KIND = STATIC_TEXT or IT.KIND = EDIT_TEXT ) and then IT.H /= null then
      DEJA := FALSE;
      for K in 1 .. N - 1 loop
        AUTRE := D.all.all.T( K );
        if ( AUTRE.KIND = STATIC_TEXT or AUTRE.KIND = EDIT_TEXT ) and then AUTRE.H = IT.H then DEJA := TRUE; end if;
      end loop;
      if not DEJA then MEMORY.DISPOS_HANDLE( IT.H ); end if;
    end if;
  end loop;
  DIALOGS_HDLS.DISPOS_HANDLE( D );
  THE_DIALOG := null;
end DISPOSE_DIALOG;

--|       FUNCTION NEW_DIALOG
function NEW_DIALOG ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is  --| LE DIALOGUE DU MODELE : SA FENETRE (CADRE
  E                         : ETATS.HDL;                     --| D'ALERTE SANS TITRE SI TITLE_IDX <= 0), SES
  D                         : DIALOG                      := null;  --| ITEMS, SES TEXTES (LES CHAINES DE LA LISTE
  W                         : WINDOW;                        --| STRS_ID). LE PREMIER CHAMP DE SAISIE EST LE
  TM                        : DIALOG_TEMPLATE;               --| CHAMP COURANT, TOUT SELECTIONNE ; IL S'OUVRIRA
  IM                        : ITEM_TEMPLATE;                 --| A L'ACTIVATION DE LA FENETRE. LE PORT DU
  NBI                       : ITEM_ID;                       --| DIALOGUE DEVIENT COURANT, AVEC LA POLICE DES
  S                         : STR255;                        --| DIALOGUES (LOT 6Q : ELLE ETAIT POSEE APRES LA
  H                         : MEMORY.HDL;                    --| CREATION DE L'EDITEUR, QUI GARDAIT L'ANCIENNE).
  PREMIER                   : ITEM_ID                     := 0;  --| UN MODELE NUL : UN DIALOGUE NUL. LE MODELE ET LE
begin                                                        --| DIALOGUE SONT RELUS PAR LEUR POIGNEE APRES
  if TEMPLATE = null then return null; end if;               --| CHAQUE ALLOCATION
  E := ETAT_DU_PROGRAMME;
  TM := TEMPLATE.all.all.E;
  NBI := ITEM_ID( TEMPLATE.all.all.T'LENGTH );
  D := DIALOGS_HDLS.NEW_HANDLE( NATURAL( NBI ) );
  D.all.all.E := ( WIN => NO_WINDOW, TEXT_H => null, EDIT_FIELD => 0, EDIT_OPEN => FALSE, A_DEF_ITEM => 1, ICONE => null,
    CONTOUR => FALSE );
  D.all.all.NEXT := null;
  for N in 1 .. NBI loop                                     --| UNE TABLE SAINE AVANT LA PREMIERE ALLOCATION
    D.all.all.T( N ) := ( KIND => USER_ITEM, ENABLED => FALSE, BOUNDS => RECT_VIDE, H => null );
  end loop;
  S.LEN := 0;
  if TM.TITLE_IDX > 0 then
    CHAINE_DE( TM.STRS_ID, TM.TITLE_IDX, S );
    W := NEW_WINDOW( TM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), TM.VISIBLE, TM.PROC_ID, BEHIND, TM.GO_AWAY, TM.REF_CON );
  else
    W := NEW_WINDOW( TM.BOUNDS, "", TM.VISIBLE, ALERT_FRAME, BEHIND, FALSE, TM.REF_CON );
  end if;
  if W = NO_WINDOW then
    DIALOGS_HDLS.DISPOS_HANDLE( D );
    return null;
  end if;
  D.all.all.E.WIN := W;
  WINDOWS.SET_W_KIND( W, DIALOG_KIND );
  SET_PORT( PORT_OF( W ) );
  TEXT_FONT( E.all.all.O.POLICE );
  for N in 1 .. NBI loop
    IM := TEMPLATE.all.all.T( N );
    H := null;
    case IM.KIND is
      when BUTTON | CHECK | RADIO =>
        CHAINE_DE( TM.STRS_ID, IM.ID, S );
        if IM.KIND = BUTTON then
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => PUSH_BUTTON ) );
        elsif IM.KIND = CHECK then
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => CHECK_BOX ) );
        else
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => RADIO_BUTTON ) );
        end if;
      when USER_CONTROL =>
        H := TO_HDL( GET_NEW_CONTROL( IM.ID, W ) );
      when STATIC_TEXT | EDIT_TEXT =>
        CHAINE_DE( TM.STRS_ID, IM.ID, S );
        H := STRS.TO_HDL( NOUVEAU_TEXTE( S.S( 1 .. NATURAL( S.LEN ) ) ) );
        if IM.KIND = EDIT_TEXT and PREMIER = 0 then PREMIER := N; end if;
      when ICON_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'I', 'C', 'O', 'N' ), IM.ID );
      when PICT_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'P', 'I', 'C', 'T' ), IM.ID );
      when USER_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'C', 'D', 'E', 'F' ), IM.ID );
    end case;
    D.all.all.T( N ) := ( KIND => IM.KIND, ENABLED => IM.ENABLED, BOUNDS => IM.BOUNDS, H => H );
  end loop;
  if PREMIER /= 0 then CHARGE_CHAMP( D, PREMIER, TOUT => TRUE ); end if;
  D.all.all.NEXT := E.all.all.O.LISTE;                       --| DANS LA LISTE DU PROGRAMME (SET_I_TEXT Y
  E.all.all.O.LISTE := D;                                    --| RETROUVE LE DIALOGUE D'UN TEXTE)
  return D;
exception
  when others =>                                             --| LA PLACE MANQUE : CE QUI EST FAIT EST RENDU
    if D /= null then DISPOSE_DIALOG( D ); end if;
    raise;
end NEW_DIALOG;

--|       FUNCTION GET_NEW_DIALOG
function GET_NEW_DIALOG ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is  --| LE DIALOGUE DE LA RESSOURCE 'DLOG' ; ABSENTE :
  H                         : constant MEMORY.HDL         := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );  --| UN DIALOGUE NUL. LE MODELE N'EST PAS PURGE
  ATTRS                     : HDL_ATTRS;                     --| PENDANT LA CREATION
  D                         : DIALOG;
begin
  if H = null then return null; end if;
  ATTRS := H_GET_STATE( H );
  HNO_PURGE( H );
  D := NEW_DIALOG( TO_DLOG_HDL( H ), BEHIND );
  H_SET_STATE( H, ATTRS );
  return D;
exception
  when others =>
    H_SET_STATE( H, ATTRS );
    raise;
end GET_NEW_DIALOG;

--|       PROCEDURE COULD_DIALOG
procedure COULD_DIALOG ( DIALOG_ID :SHORT ) is               --| LE MODELE N'EST PLUS PURGEABLE ; ABSENT : RIEN
  H                         : constant MEMORY.HDL         := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );
begin
  if H /= null then MEMORY.HNO_PURGE( H ); end if;
end COULD_DIALOG;

--|       PROCEDURE FREE_DIALOG
procedure FREE_DIALOG ( DIALOG_ID :SHORT ) is                --| LE MODELE REDEVIENT PURGEABLE ; ABSENT : RIEN
  H                         : constant MEMORY.HDL         := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );
begin
  if H /= null then MEMORY.HPURGE( H ); end if;
end FREE_DIALOG;
```
