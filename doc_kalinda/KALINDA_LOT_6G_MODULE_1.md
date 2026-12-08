# KALINDA — Lot 6g, le corps de `TEXT_EDIT` (1) : en-tête, conventions, outils

`src/impl_sys/kalinda-text_edit-impl.adb` après le lot 6g, en entier, en deux documents (la suite dans `KALINDA_LOT_6G_MODULE_2.md`). Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier, ils sont en colonne 121, avec des tabulations de 10. L'en-tête (jusqu'à la table de saut) est celui du lot 6f, inchangé. Ce document va jusqu'à `COPIER` ; le second donne les 27 routines de l'interface.

```ada
--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12


with UNCHECKED_CONVERSION;
with CALENDAR, KALINDA, GLOBALES;
use  KALINDA.NOYAU, KALINDA;

separate( KALINDA.TEXT_EDIT )

--======================================================================================================================

                    package body                            IMPL

--======================================================================================================================
is

                              --  I N I T I A L I Z A T I O N   A N D   A L L O C A T I O N

  function  TE_NEW                      ( DEST_RECT, VIEW_RECT :RECT )                              return TE_HDL;  --| (0)
  procedure TE_DISPOSE                  ( HTE :in out TE_HDL );  --| (1)

                              --  A C C E S S I N G   T H E   T E X T   O F   A N   E D I T   R E C O R D

  procedure TE_SET_TEXT                 ( TEXT :STRING_HDL; HTE :in out TE_HDL );  --| (2)
  function  TE_GET_TEXT                 ( HTE :TE_HDL )                                             return STRING_HDL;  --| (3)

                              -- I N S E R T I O N   P O I N T   A N D   S E L E C T I O N   R A N G E

  procedure TE_IDLE                     ( HTE :TE_HDL );     --| (4)
  procedure TE_CLICK                    ( PT :POINT; EXTEND :BOOLEAN; TEH :TE_HDL );  --| (5)
  procedure TE_SET_SELECT               ( SEL_START, SEL_END :NATURAL; TEH :TE_HDL );  --| (6)
  procedure TE_ACTIVATE                 ( TEH :TE_HDL );     --| (7)
  procedure TE_DEACTIVATE               ( TEH :TE_HDL );     --| (8)

                              -- E D I T I N G

  procedure TE_KEY                      ( KEY :CHAR; TEH :in out TE_HDL );  --| (9)
  procedure TE_CUT                      ( TEH :in out TE_HDL );  --| (10)
  procedure TE_COPY                     ( TEH :TE_HDL );     --| (11)
  procedure TE_PASTE                    ( TEH :in out TE_HDL );  --| (12)
  procedure TE_DELETE                   ( TEH :in out TE_HDL );  --| (13)
  procedure TE_INSERT                   ( TEXT :STRING; TEH :in out TE_HDL );  --| (14)

                              -- T E X T   D I S P L A Y   A N D   S C R O L L I N G

  procedure TE_SET_JUST                 ( JUST :JUSTIFICATION;  TEH :TE_HDL );  --| (15)
  procedure TE_UPDATE                   ( R_UPDATE :RECT; TEH :TE_HDL );  --| (16)
  procedure TEXT_BOX                    ( TEXT :STRING; BOX :RECT; JUST :JUSTIFICATION );  --| (17)
  procedure TE_SCROLL                   ( DH, DV :SHORT; TEH :TE_HDL );  --| (18)

                              -- S C R A P   H A N D L I N G

  procedure TE_FROM_SCRAP;                                   --| (19)
  procedure TE_TO_SCRAP;                                     --| (20)
  function  TE_SCRAP_HDL                                                                            return HDL;  --| (21)
  function  TE_GET_SCRAP_LENGTH                                                                     return LONG;  --| (22)
  procedure TE_SET_SCRAP_LENGTH         ( LENGTH :LONG );    --| (23)

                              -- A D V A N C E D   R O U T I N E S

  procedure SET_WORD_BREAK              ( W_BRK_PROC :ADDRESS; TEH :TE_HDL );  --| (24)
  procedure SET_CLICK_LOOP              ( CLICK_PROC :ADDRESS; TEH :TE_HDL );  --| (25)
  procedure TE_CAL_TEXT                 ( TEH :in out TE_HDL );  --| (26)



  TEXT_EDIT_TOC               :constant DISPATCH.TOC ( 0..26 ) := (  --| TABLE DE SAUT
                                        -- 0  A  7
                    TE_NEW'ADDRESS,               TE_DISPOSE'ADDRESS,
                    TE_SET_TEXT'ADDRESS,          TE_GET_TEXT'ADDRESS,
                    TE_IDLE'ADDRESS,              TE_CLICK'ADDRESS,
                    TE_SET_SELECT'ADDRESS,        TE_ACTIVATE'ADDRESS,
                                        -- 8  A  15
                    TE_DEACTIVATE'ADDRESS,        TE_KEY'ADDRESS,
                    TE_CUT'ADDRESS,               TE_COPY'ADDRESS,
                    TE_PASTE'ADDRESS,             TE_DELETE'ADDRESS,
                    TE_INSERT'ADDRESS,            TE_SET_JUST'ADDRESS,
                                        -- 16  A  23
                    TE_UPDATE'ADDRESS,            TEXT_BOX'ADDRESS,
                    TE_SCROLL'ADDRESS,            TE_FROM_SCRAP'ADDRESS,
                    TE_TO_SCRAP'ADDRESS,          TE_SCRAP_HDL'ADDRESS,
                    TE_GET_SCRAP_LENGTH'ADDRESS,  TE_SET_SCRAP_LENGTH'ADDRESS,
                                        -- 24  A  26
                    SET_WORD_BREAK'ADDRESS,       SET_CLICK_LOOP'ADDRESS,
                    TE_CAL_TEXT'ADDRESS
                    );




  use EVENTS;

--| LOT 6G : CORPS RECRIT. LES CONVENTIONS SONT CELLES D'INSIDE MACINTOSH :
--|  - UNE POSITION EST UN TRAIT D'INSERTION, DE 0 A LA LONGUEUR E DU TEXTE ; LE CARACTERE D'INDICE I (0 A E - 1) EST
--|    TXT.T( I + 1 ) ;
--|  - LA TABLE DES DEBUTS DE LIGNE A NLINES + 1 ENTREES : T( 1 ) = 0, T( I ) LE DEBUT DE LA LIGNE I, T( NLINES + 1 ) = E.
--|    UN RETOUR TERMINE SA LIGNE ; APRES UN RETOUR FINAL VIENT UNE LIGNE VIDE (LE POINT D'INSERTION Y VA) ;
--|  - LA LIGNE SE COUPE APRES LE DERNIER MOT QUI TIENT DANS LA LARGEUR DU DEST_RECT : LA COUPURE SUIT UNE SUITE DE
--|    CARACTERES CASSANTS (WORD_BREAK) ; LES BLANCS EN FIN DE LIGNE PEUVENT DEPASSER ; UN MOT PLUS LONG QUE LA LIGNE
--|    EST COUPE AU CARACTERE. AVEC CR_ONLY /= 0, LA LIGNE NE SE COUPE QU'AU RETOUR ;
--|  - LA LIGNE I OCCUPE LA BANDE DEST_RECT.TOP + ( I - 1 ) * LINE_HEIGHT ; SA BASE EST A FONT_ASCENT SOUS LE HAUT ; ELLE
--|    COMMENCE A DEST_RECT.LEFT PLUS LE DECALAGE DE LA JUSTIFICATION (LES BLANCS ET LE RETOUR DE FIN NE COMPTENT PAS) ;
--|    LE RETOUR N'EST PAS TRACE ET N'A PAS DE LARGEUR ;
--|  - LE TEXTE EST MESURE ET TRACE DANS IN_PORT AVEC LA POLICE, LE STYLE, LA TAILLE ET LE MODE DE L'EDITEUR (PRIS AU
--|    PORT PAR TE_NEW), SANS SPACE_EXTRA ; LE PORT LES RETROUVE ENSUITE ;
--|  - TOUT EST DECOUPE PAR LE VIEW_RECT ; LA SELECTION N'EST MONTREE (INVERSEE, OU LE TRAIT D'INSERTION) QUE SI
--|    L'EDITEUR EST ACTIF ; CARET_STATE DIT SI LE TRAIT EST TRACE.
--| UNE MODIFICATION DU TEXTE PASSE PAR REMPLACER : LA SELECTION EST ETEINTE, LE TEXTE ET LES LIGNES SONT REFAITS, LES
--| LIGNES QUI ONT CHANGE (OU BOUGE) SONT RETRACEES, PUIS LA NOUVELLE SELECTION EST RALLUMEE.

  CARET_INTERVAL                : DURATION                    := 0.5;
  CARET_DERN_MAJ                : CALENDAR.TIME               := CALENDAR.CLOCK;  --| INITIALISE : NON INITIALISE (0, L'AN 2150 DE GNAT), L'INTERVALLE
                                                             --| DE TE_IDLE RESTAIT NEGATIF ET LE TRAIT NE CLIGNOTAIT JAMAIS
  SOURIS_IMMOBILE               : POINT                       := (0, 0);  --| LIEU DE LA SOURIS AU DERNIER CLIGNOTEMENT DU TRAIT
  OBSCURCIR_AU_REPOS            : BOOLEAN                     := FALSE;  --| CACHER LE CURSEUR AU PROCHAIN CLIGNOTEMENT SI LA SOURIS N'A
                                                             --| PAS BOUGE DEPUIS LE CLIC (UNE SEULE FOIS : IL CACHAIT LE
                                                             --| CURSEUR A CHAQUE ARRET, QUI NE SEMBLAIT PLUS REVENIR)

  TE_SCRAP                      : STRS.HDL                    := STRS.NEW_HANDLE( 256 );  --| LE TESCRAP (SA LONGUEUR EST MISE A 0 A L'ELABORATION)

  type LARGEURS                 is array ( CHARACTER ) of SHORT;
  type CONTEXTE                 is record                    --| LOT 6G : CE QU'UNE OPERATION CHANGE ET REND EN SORTANT : LE PORT
                                    PORT_AVANT    : GRAF_PORT;  --| COURANT, LE TEXTE DU PORT DE L'EDITEUR, L'ETAT DES POIGNEES DE
                                    FONT, SIZE    : SHORT;   --| L'EDITEUR ET DE SON TEXTE (VERROUILLEES PENDANT L'OPERATION) ;
                                    FACE          : STYLE;   --| ET LES LARGEURS DES CARACTERES DANS LA POLICE DE L'EDITEUR
                                    MODE          : TRANSFER_MODE;
                                    EXTRA         : FIXED;
                                    ETAT_TE       : MEMORY.HDL_ATTRS;
                                    ETAT_TEXTE    : MEMORY.HDL_ATTRS;
                                    LARG          : LARGEURS;
                                  end record;
  type DEBUTS                   is array ( POSITIVE range <> ) of NATURAL;  --| UNE COPIE DES DEBUTS DE LIGNE



                                        ------------------
          function                      DEFAULT_WORD_BREAK            ( TEXTE             :STRING_HDL;
                                                                        POSITION          :INSERT_POS )
                                                                      return BOOLEAN
                                        ------------------
  is
    C     : CHAR    :=  TEXTE.all.all.T( POSITION +1 );
  begin
    return not (                                             --| NE CASSENT PAS
          (C in 'a'..'z')                                    --| LES MINUSCULES (ETAIT 'A'..'Z' : CHAQUE MINUSCULE CASSAIT, ET
                                                             --| LES TEXTES DES DIALOGUES ETAIENT COUPES AU MILIEU DES MOTS)
          or else (C in 'A'..'Z')                            --| LES MAJUSCULES
          or else (C in '0'..'9')                            --| LES CHIFFRES
          or else (C = '_')                                  --| LE BLANC SOULIGNE
          or else (C = '.')                                  --| LE POINT
          or else (C = ''')                                  --| LOT 5F : L'APOSTROPHE ("par l'" PUIS "application" A LA LIGNE)
          or else (C >= CHARACTER'VAL( 192 ))                --| LES LETTRES ACCENTUEES (ISO 8859-1 ; LES TEXTES DES DIALOGUES
                                                             --| SONT MAINTENANT ACCENTUES, ET "s" & E_AIGU & "lectionnes"
                                                             --| SE SERAIT COUPE APRES LE s)
          );
  end     DEFAULT_WORD_BREAK;
          ------------------


                                        -----------------
          procedure                     DEFAULT_HIGH_HOOK             ( TEH :TE_HDL; RECT_EXERGUE :RECT )
  is                                    -----------------
  begin  INVERT_RECT( RECT_EXERGUE );

  end     DEFAULT_HIGH_HOOK;
          -----------------


                                        ------------------
          procedure                     DEFAULT_CARET_HOOK            ( TEH :TE_HDL; RECTTIRET :RECT )
                                        ------------------
  is
    R               : RECT              := RECTTIRET;        --| LOT 6G : LA DECOUPE EST CELLE DE L'APPELANT (DEJA REDUITE AU
  begin                                                      --| VIEW_RECT) ; ELLE ETAIT REMPLACEE PAR LE VIEW_RECT, ET UN TRAIT
    OFFSET_RECT( R, TEH.all.all.E.IN_PORT.all.all.O.PN_STATE.PN_LOC );  --| RETRACE PAR TE_UPDATE DEBORDAIT DE LA ZONE A METTRE A JOUR
    INVERT_RECT( R );

  end     DEFAULT_CARET_HOOK;
          ------------------


--| ---------------------------------------------------------------------------------------------------------------------
--|       LOT 6G : LES OUTILS
--| ---------------------------------------------------------------------------------------------------------------------

  procedure ENTRER ( TEH :TE_HDL; C :out CONTEXTE ) is       --| PASSER AU PORT DE L'EDITEUR, Y METTRE SON TEXTE, VERROUILLER
    X                           : CONTEXTE;                  --| L'EDITEUR ET SON TEXTE, MESURER LES CARACTERES
  begin
    X.PORT_AVANT := GET_PORT;
    X.ETAT_TE := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );
    X.ETAT_TEXTE := MEMORY.H_GET_STATE( STRS.TO_HDL( TEH.all.all.E.H_TEXT ) );
    MEMORY.HLOCK( STRS.TO_HDL( TEH.all.all.E.H_TEXT ) );
    declare
      TER                       : TE_REC                      renames TEH.all.all.E;
      P                         : constant GRAF_PORT          := TER.IN_PORT;
    begin
      SET_PORT( P );
      X.FONT  := P.all.all.O.TX_FONT;
      X.FACE  := P.all.all.O.TX_FACE;
      X.SIZE  := P.all.all.O.TX_SIZE;
      X.MODE  := P.all.all.O.TX_MODE;
      X.EXTRA := P.all.all.O.SP_EXTRA;
      TEXT_FONT( TER.TX_FONT ); TEXT_FACE( TER.TX_FACE ); TEXT_SIZE( TER.TX_SIZE ); TEXT_MODE( TER.TX_MODE );
      SPACE_EXTRA( 0 );
      TER.CARET_BUSY := TRUE;                                --| LE TRAIT NE CLIGNOTE PAS PENDANT L'OPERATION
    end;
    for CH in CHARACTER loop
      X.LARG( CH ) := CHAR_WIDTH( CH );
    end loop;
    X.LARG( ASCII.CR ) := 0;                                 --| LE RETOUR N'A PAS DE LARGEUR (IL N'EST PAS TRACE)
    C := X;
  end ENTRER;


  procedure SORTIR ( TEH :TE_HDL; C :CONTEXTE ) is           --| RENDRE AU PORT SON TEXTE, AUX POIGNEES LEUR ETAT, ET LE PORT
  begin                                                      --| COURANT D'AVANT
    TEH.all.all.E.CARET_BUSY := FALSE;
    TEXT_FONT( C.FONT ); TEXT_FACE( C.FACE ); TEXT_SIZE( C.SIZE ); TEXT_MODE( C.MODE ); SPACE_EXTRA( C.EXTRA );
    MEMORY.H_SET_STATE( STRS.TO_HDL( TEH.all.all.E.H_TEXT ), C.ETAT_TEXTE );
    MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), C.ETAT_TE );
    SET_PORT( C.PORT_AVANT );
  end SORTIR;


  procedure RESTREINDRE ( R :RECT; SAUVE :out RGN_HDL ) is   --| DECOUPE := DECOUPE INTER R ; SAUVE REND L'ANCIENNE
    ANCIENNE                    : RGN_HDL                     := NEW_RGN;
    TEMP                        : RGN_HDL                     := NEW_RGN;
  begin
    GET_CLIP( ANCIENNE );
    RECT_RGN( TEMP, R );
    SECT_RGN( ANCIENNE, TEMP, TEMP );
    SET_CLIP( TEMP );
    DISPOSE_RGN( TEMP );
    SAUVE := ANCIENNE;
  end RESTREINDRE;


  procedure RETABLIR ( SAUVE :in out RGN_HDL ) is
  begin
    SET_CLIP( SAUVE );
    DISPOSE_RGN( SAUVE );
  end RETABLIR;


  function  CASSANT ( TEH :TE_HDL; I :NATURAL ) return BOOLEAN is  --| LE CARACTERE D'INDICE I (I < E) EST-IL CASSANT ? (ROUTINE
    function WB ( TEXTE :STRING_HDL; POSITION :INSERT_POS ) return BOOLEAN;  --| WORD_BREAK DE L'EDITEUR)
    pragma INTERFACE( ADA, WB );
    for WB use at TEH.all.all.E.WORD_BREAK;
  begin
    return WB( TEH.all.all.E.H_TEXT, I );
  end CASSANT;


  function  FIN_DE_LIGNE ( TEH :TE_HDL; C :CONTEXTE; S :NATURAL ) return NATURAL is  --| LA FIN DE LA LIGNE QUI COMMENCE EN S
    TER                         : TE_REC                      renames TEH.all.all.E;
    E                           : constant NATURAL            := TER.H_TEXT.all.all.E;
    TXT                         : STRS.TABLE_ELEMENTS         renames TER.H_TEXT.all.all.T;
    LARGE                       : constant INTEGER            := INTEGER( TER.DEST_RECT.BOT_RIGHT.H - TER.DEST_RECT.TOP_LEFT.H );
    X                           : INTEGER                     := 0;  --| LARGEUR DE S A I
    COUPE                       : NATURAL                     := S;  --| DERNIERE COUPURE POSSIBLE (APRES UNE SUITE DE CASSANTS)
    CI, CS                      : BOOLEAN                     := FALSE;  --| CASSANTS EN I ET EN I + 1
    CAR                         : CHAR;
  begin
    if S >= E then
      return E;
    end if;
    if TER.CR_ONLY = 0 then
      CS := CASSANT( TEH, S );
    end if;
    for I in S .. E - 1 loop
      CAR := TXT( I + 1 );
      if CAR = ASCII.CR then                                 --| LE RETOUR TERMINE LA LIGNE
        return I + 1;
      end if;
      if TER.CR_ONLY = 0 then
        if CAR /= ' ' and then X + INTEGER( C.LARG( CAR ) ) > LARGE then  --| LE CARACTERE NE TIENT PAS (UN BLANC PEUT DEPASSER)
          if COUPE > S then
            return COUPE;                                    --| APRES LE DERNIER MOT QUI TIENT
          elsif I > S then
            return I;                                        --| UN MOT PLUS LONG QUE LA LIGNE : AU CARACTERE
          else
            return I + 1;                                    --| AU MOINS UN CARACTERE PAR LIGNE
          end if;
        end if;
        X  := X + INTEGER( C.LARG( CAR ) );
        CI := CS;
        CS := I + 1 < E and then CASSANT( TEH, I + 1 );
        if CI and not CS then
          COUPE := I + 1;
        end if;
      end if;
    end loop;
    return E;
  end FIN_DE_LIGNE;


  procedure AGRANDIR_TABLE ( TEH :TE_HDL; N :NATURAL ) is    --| LA TABLE DES LIGNES PORTEE A N ENTREES (LA POIGNEE EST
  begin                                                      --| DEVERROUILLEE LE TEMPS DE LA RETAILLE : ELLE PEUT BOUGER)
    MEMORY.HUNLOCK( TE_RECS.TO_HDL( TEH ) );
    TE_RECS.SET_HANDLE_SIZE( TEH, N );
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );
  end AGRANDIR_TABLE;


  procedure RETAILLER_TEXTE ( TEH :TE_HDL; N :NATURAL ) is   --| LE TEXTE PORTE A N CARACTERES DE PLACE
    H                           : constant STRING_HDL         := TEH.all.all.E.H_TEXT;
  begin
    MEMORY.HUNLOCK( STRS.TO_HDL( H ) );
    STRS.SET_HANDLE_SIZE( H, N );
    MEMORY.HLOCK( STRS.TO_HDL( H ) );
  end RETAILLER_TEXTE;


  procedure CALCULER_LIGNES ( TEH :TE_HDL; C :CONTEXTE ) is  --| LA TABLE DES DEBUTS DE LIGNE, REFAITE DU DEBUT
    E                           : constant NATURAL            := TEH.all.all.E.H_TEXT.all.all.E;
    N                           : POSITIVE                    := 1;
    S, F                        : NATURAL                     := 0;

    procedure POSER ( I :POSITIVE; V :NATURAL ) is
    begin
      if I > TE_RECS.GET_HANDLE_SIZE( TEH ) then
        AGRANDIR_TABLE( TEH, I + 128 );
      end if;
      TEH.all.all.T( I ) := V;
    end POSER;

  begin
    POSER( 1, 0 );
    loop
      F := FIN_DE_LIGNE( TEH, C, S );
      exit when F >= E;
      N := N + 1;
      POSER( N, F );
      S := F;
    end loop;
    if E > 0 and then TEH.all.all.E.H_TEXT.all.all.T( E ) = ASCII.CR then  --| APRES UN RETOUR FINAL, UNE LIGNE VIDE
      N := N + 1;
      POSER( N, E );
    end if;
    POSER( N + 1, E );
    TEH.all.all.E.NLINES := N;
  end CALCULER_LIGNES;


  function  LIGNE_DE ( TEH :TE_HDL; P :NATURAL ) return POSITIVE is  --| LA LIGNE DE LA POSITION P : LA DERNIERE QUI COMMENCE AVANT
    BAS                         : POSITIVE                    := 1;  --| OU EN P (LE DEBUT D'UNE LIGNE EST SUR CETTE LIGNE)
    HAUT                        : POSITIVE                    := TEH.all.all.E.NLINES;
    M                           : POSITIVE;
  begin
    while BAS < HAUT loop
      M := ( BAS + HAUT + 1 ) / 2;
      if TEH.all.all.T( M ) <= P then
        BAS := M;
      else
        HAUT := M - 1;
      end if;
    end loop;
    return BAS;
  end LIGNE_DE;


  function  LARGEUR ( TEH :TE_HDL; C :CONTEXTE; A, B :NATURAL ) return INTEGER is  --| LA LARGEUR DES CARACTERES DE A A B
    TXT                         : STRS.TABLE_ELEMENTS         renames TEH.all.all.E.H_TEXT.all.all.T;
    L                           : INTEGER                     := 0;
  begin
    for I in A + 1 .. B loop
      L := L + INTEGER( C.LARG( TXT( I ) ) );
    end loop;
    return L;
  end LARGEUR;


  function  DECALAGE ( TEH :TE_HDL; C :CONTEXTE; I :POSITIVE ) return INTEGER is  --| LE DECALAGE DE LA LIGNE I PAR LA
    TER                         : TE_REC                      renames TEH.all.all.E;  --| JUSTIFICATION ; SES BLANCS ET SON RETOUR DE FIN NE COMPTENT PAS
    TXT                         : STRS.TABLE_ELEMENTS         renames TER.H_TEXT.all.all.T;
    S                           : constant NATURAL            := TEH.all.all.T( I );
    F                           : NATURAL                     := TEH.all.all.T( I + 1 );
    RESTE                       : INTEGER;
  begin
    if TER.JUST = LEFT_JUST then
      return 0;
    end if;
    while F > S and then ( TXT( F ) = ' ' or TXT( F ) = ASCII.CR ) loop
      F := F - 1;
    end loop;
    RESTE := INTEGER( TER.DEST_RECT.BOT_RIGHT.H - TER.DEST_RECT.TOP_LEFT.H ) - LARGEUR( TEH, C, S, F );
    if TER.JUST = CENTER_JUST then
      return RESTE / 2;
    end if;
    return RESTE;
  end DECALAGE;


  function  BORNE ( X :INTEGER ) return SHORT is             --| UNE COORDONNEE RAMENEE AUX SHORT
  begin
    if X > 32_000 then
      return 32_000;
    elsif X < -32_000 then
      return -32_000;
    end if;
    return SHORT( X );
  end BORNE;


  function  HAUT_DE ( TEH :TE_HDL; I :POSITIVE ) return INTEGER is  --| LE HAUT DE LA BANDE DE LA LIGNE I
  begin
    return INTEGER( TEH.all.all.E.DEST_RECT.TOP_LEFT.V ) + ( I - 1 ) * INTEGER( TEH.all.all.E.LINE_HEIGHT );
  end HAUT_DE;


  function  X_DE ( TEH :TE_HDL; C :CONTEXTE; P :NATURAL ) return SHORT is  --| L'ABSCISSE DE LA POSITION P, RAMENEE ENTRE LES BORDS DU
    I                           : constant POSITIVE           := LIGNE_DE( TEH, P );  --| DEST_RECT : LES BLANCS DE FIN DE LIGNE PEUVENT DEPASSER A
    GAUCHE                      : constant INTEGER            := INTEGER( TEH.all.all.E.DEST_RECT.TOP_LEFT.H );  --| DROITE ; UNE LIGNE TROP LARGE (CR_ONLY, UN CARACTERE TROP
    DROITE                      : constant INTEGER            := INTEGER( TEH.all.all.E.DEST_RECT.BOT_RIGHT.H );  --| LARGE) JUSTIFIEE A DROITE OU AU CENTRE COMMENCE A GAUCHE.
    X                           : INTEGER;                   --| AINSI LES PLAGES EN EXERGUE SE COMPOSENT (6G.3)
  begin
    X := GAUCHE + DECALAGE( TEH, C, I ) + LARGEUR( TEH, C, TEH.all.all.T( I ), P );
    if X > DROITE then
      X := DROITE;
    elsif X < GAUCHE then
      X := GAUCHE;
    end if;
    return BORNE( X );
  end X_DE;


  function  POSITION_DU_POINT ( TEH :TE_HDL; C :CONTEXTE; PT :POINT ) return NATURAL is  --| LA POSITION LA PLUS PROCHE DU POINT :
    TER                         : TE_REC                      renames TEH.all.all.E;  --| AU-DESSUS DU TEXTE 0, AU-DESSOUS LA FIN ; DANS UNE LIGNE, AVANT
    TXT                         : STRS.TABLE_ELEMENTS         renames TER.H_TEXT.all.all.T;  --| LE CARACTERE DONT LA MOITIE GAUCHE CONTIENT LE POINT ; AU PLUS
    DV                          : constant INTEGER            := INTEGER( PT.V ) - INTEGER( TER.DEST_RECT.TOP_LEFT.V );  --| AVANT LE RETOUR DE FIN DE LIGNE
    I                           : POSITIVE;
    S, F                        : NATURAL;
    X, W                        : INTEGER;
  begin
    if DV < 0 then
      return 0;
    end if;
    if DV / INTEGER( TER.LINE_HEIGHT ) + 1 > TER.NLINES then
      return TER.H_TEXT.all.all.E;
    end if;
    I := DV / INTEGER( TER.LINE_HEIGHT ) + 1;
    S := TEH.all.all.T( I );
    F := TEH.all.all.T( I + 1 );
    if F > S and then TXT( F ) = ASCII.CR then
      F := F - 1;
    end if;
    X := INTEGER( TER.DEST_RECT.TOP_LEFT.H ) + DECALAGE( TEH, C, I );
    for P in S .. F - 1 loop
      W := INTEGER( C.LARG( TXT( P + 1 ) ) );
      if INTEGER( PT.H ) < X + W / 2 then
        return P;
      end if;
      X := X + W;
    end loop;
    return F;
  end POSITION_DU_POINT;


  procedure TRACER_LIGNES ( TEH :TE_HDL; C :CONTEXTE; PREMIERE, DERNIERE :POSITIVE ) is  --| EFFACER LES BANDES DES LIGNES PREMIERE
    TER                         : TE_REC                      renames TEH.all.all.E;  --| A DERNIERE (DANS LE VIEW_RECT) ET TRACER LEUR TEXTE ; LES LIGNES
    VUE                         : constant RECT               := TER.VIEW_RECT;  --| AU-DELA DE NLINES SONT SEULEMENT EFFACEES
    LH                          : constant INTEGER            := INTEGER( TER.LINE_HEIGHT );
    SAUVE                       : RGN_HDL;
    HAUT                        : INTEGER;
    S, F                        : NATURAL;
  begin
    RESTREINDRE( VUE, SAUVE );
    for I in PREMIERE .. DERNIERE loop
      HAUT := HAUT_DE( TEH, I );
      exit when HAUT >= INTEGER( VUE.BOT_RIGHT.V );
      if HAUT + LH > INTEGER( VUE.TOP_LEFT.V ) then
        ERASE_RECT( ( ( V => SHORT( HAUT ), H => VUE.TOP_LEFT.H ), ( V => BORNE( HAUT + LH ), H => VUE.BOT_RIGHT.H ) ) );
        if I <= TER.NLINES then
          S := TEH.all.all.T( I );
          F := TEH.all.all.T( I + 1 );
          if F > S and then TER.H_TEXT.all.all.T( F ) = ASCII.CR then
            F := F - 1;
          end if;
          if F > S then
            MOVE_TO( ( H => BORNE( INTEGER( TER.DEST_RECT.TOP_LEFT.H ) + DECALAGE( TEH, C, I ) ),
                       V => BORNE( HAUT + INTEGER( TER.FONT_ASCENT ) ) ) );
            DRAW_TEXT( TER.H_TEXT.all.all.T( 1 )'ADDRESS, S, F - S );
          end if;
        end if;
      end if;
    end loop;
    RETABLIR( SAUVE );
  end TRACER_LIGNES;


  procedure INVERSER_PLAGE ( TEH :TE_HDL; C :CONTEXTE; A, B :NATURAL ) is  --| METTRE EN EXERGUE (HIGH_HOOK) LA PLAGE A .. B : SUR SA
    TER                         : TE_REC                      renames TEH.all.all.E;  --| PREMIERE LIGNE DEPUIS A (DEPUIS LE BORD GAUCHE SI A COMMENCE LA
    LH                          : constant INTEGER            := INTEGER( TER.LINE_HEIGHT );  --| LIGNE), SUR LA DERNIERE JUSQU'A B (JUSQU'AU BORD DROIT SI B
    LA                          : POSITIVE;                  --| COMMENCE LA LIGNE SUIVANTE : LA PLAGE S'ARRETE ALORS A LA LIGNE
    LB                          : POSITIVE;                  --| D'AVANT), ENTRE LES DEUX D'UN BORD A L'AUTRE DU DEST_RECT. AINSI
    JUSQU_AU_BORD               : BOOLEAN                     := FALSE;  --| INVERSER A .. M PUIS M .. B INVERSE A .. B : LE CHANGEMENT DE
    SAUVE                       : RGN_HDL;                   --| SELECTION S'INVERSE PAR DIFFERENCE
    HAUT                        : INTEGER;
    G, D                        : SHORT;
    AHPROC                      : constant ADDRESS            := TER.HIGH_HOOK;
    procedure HPROC ( TEH :TE_HDL; R :RECT );
    pragma INTERFACE( ADA, HPROC );
    for HPROC use at AHPROC;
  begin
    if A >= B then
      return;
    end if;
    LA := LIGNE_DE( TEH, A );
    LB := LIGNE_DE( TEH, B );
    if LB > LA and then TEH.all.all.T( LB ) = B then
      LB := LB - 1;
      JUSQU_AU_BORD := TRUE;
    end if;
    RESTREINDRE( TER.VIEW_RECT, SAUVE );
    for I in LA .. LB loop
      HAUT := HAUT_DE( TEH, I );
      exit when HAUT >= INTEGER( TER.VIEW_RECT.BOT_RIGHT.V );
      if HAUT + LH > INTEGER( TER.VIEW_RECT.TOP_LEFT.V ) then
        G := TER.DEST_RECT.TOP_LEFT.H;
        D := TER.DEST_RECT.BOT_RIGHT.H;
        if I = LA and then A /= TEH.all.all.T( LA ) then
          G := X_DE( TEH, C, A );
        end if;
        if I = LB and then not JUSQU_AU_BORD then
          D := X_DE( TEH, C, B );
        end if;
        if G < D then
          HPROC( TEH, ( ( V => SHORT( HAUT ), H => G ), ( V => BORNE( HAUT + LH ), H => D ) ) );
        end if;
      end if;
    end loop;
    RETABLIR( SAUVE );
  end INVERSER_PLAGE;


  procedure INVERSER_TRAIT ( TEH :TE_HDL; C :CONTEXTE ) is   --| TRACER (INVERSER) LE TRAIT D'INSERTION EN SEL_START : LA PLUME
    TER                         : TE_REC                      renames TEH.all.all.E;  --| EN HAUT A GAUCHE, PUIS CARET_HOOK, DANS LE VIEW_RECT
    HAUT                        : constant INTEGER            := HAUT_DE( TEH, LIGNE_DE( TEH, TER.SEL_START ) );
    SAUVE                       : RGN_HDL;
    procedure CARET_HOOK ( TEH :TE_HDL; RECTTIRET :RECT );
    pragma INTERFACE( ADA, CARET_HOOK );
    for CARET_HOOK use at TER.CARET_HOOK;
  begin
    if HAUT >= INTEGER( TER.VIEW_RECT.BOT_RIGHT.V ) or HAUT + INTEGER( TER.LINE_HEIGHT ) <= INTEGER( TER.VIEW_RECT.TOP_LEFT.V ) then
      return;
    end if;
    RESTREINDRE( TER.VIEW_RECT, SAUVE );
    MOVE_TO( ( H => X_DE( TEH, C, TER.SEL_START ), V => SHORT( HAUT ) ) );
    CARET_HOOK( TEH, ( ( 0, 0 ), ( H => 1, V => TER.LINE_HEIGHT ) ) );
    RETABLIR( SAUVE );
  end INVERSER_TRAIT;


  procedure CACHER_MARQUES ( TEH :TE_HDL; C :CONTEXTE ) is   --| ETEINDRE LA SELECTION, OU LE TRAIT S'IL EST TRACE
    TER                         : TE_REC                      renames TEH.all.all.E;
  begin
    if not TER.ACTIVE then
      return;
    end if;
    if TER.SEL_START < TER.SEL_END then
      INVERSER_PLAGE( TEH, C, TER.SEL_START, TER.SEL_END );
    elsif TER.CARET_STATE then
      INVERSER_TRAIT( TEH, C );
      TER.CARET_STATE := FALSE;
    end if;
  end CACHER_MARQUES;


  procedure MONTRER_MARQUES ( TEH :TE_HDL; C :CONTEXTE ) is  --| ALLUMER LA SELECTION, OU LE TRAIT (ET LE TENIR ALLUME UN
    TER                         : TE_REC                      renames TEH.all.all.E;  --| INTERVALLE : IL RESTE VISIBLE PENDANT LA FRAPPE)
  begin
    if not TER.ACTIVE then
      return;
    end if;
    if TER.SEL_START < TER.SEL_END then
      INVERSER_PLAGE( TEH, C, TER.SEL_START, TER.SEL_END );
    else
      if not TER.CARET_STATE then
        INVERSER_TRAIT( TEH, C );
        TER.CARET_STATE := TRUE;
      end if;
      CARET_DERN_MAJ := CALENDAR.CLOCK;
    end if;
  end MONTRER_MARQUES;


  procedure CHANGER_SELECTION ( TEH :TE_HDL; C :CONTEXTE; NS, NE :NATURAL ) is  --| PASSER A LA SELECTION NS .. NE ; L'ECRAN
    TER                         : TE_REC                      renames TEH.all.all.E;  --| CHANGE PAR DIFFERENCE
    OS                          : constant NATURAL            := TER.SEL_START;
    OE                          : constant NATURAL            := TER.SEL_END;

    procedure ENTRE ( P, Q :NATURAL ) is
    begin
      if P < Q then
        INVERSER_PLAGE( TEH, C, P, Q );
      else
        INVERSER_PLAGE( TEH, C, Q, P );
      end if;
    end ENTRE;

  begin
    if TER.ACTIVE then
      if OS = OE then
        if TER.CARET_STATE then
          INVERSER_TRAIT( TEH, C );
          TER.CARET_STATE := FALSE;
        end if;
        INVERSER_PLAGE( TEH, C, NS, NE );
      elsif NS = NE then
        INVERSER_PLAGE( TEH, C, OS, OE );
      else
        ENTRE( OS, NS );
        ENTRE( OE, NE );
      end if;
    end if;
    TER.SEL_START := NS;
    TER.SEL_END   := NE;
    if NS = NE then
      MONTRER_MARQUES( TEH, C );
    end if;
  end CHANGER_SELECTION;


  procedure REMPLACER ( TEH :TE_HDL; A, B :NATURAL; TEXTE :STRING; NS, NE :NATURAL ) is  --| LE TEXTE A .. B REMPLACE PAR TEXTE, PUIS
    C                           : CONTEXTE;                  --| LA SELECTION NS .. NE (TE_KEY, TE_CUT, TE_PASTE, TE_DELETE,
  begin                                                      --| TE_INSERT)
    ENTRER( TEH, C );
    CACHER_MARQUES( TEH, C );
    declare
      ON                        : constant POSITIVE           := TEH.all.all.E.NLINES;
      ANCIENNES                 : DEBUTS( 1 .. ON + 1 );     --| LES DEBUTS DE LIGNE D'AVANT
      L                         : constant NATURAL            := TEXTE'LENGTH;
      OLD_E                     : constant NATURAL            := TEH.all.all.E.H_TEXT.all.all.E;
      NEW_E                     : constant NATURAL            := OLD_E - ( B - A ) + L;
      DELTA_L                   : constant INTEGER            := L - ( B - A );
      BN                        : constant NATURAL            := A + L;  --| LA FIN DU TEXTE NOUVEAU
      PHYS                      : constant NATURAL            := STRS.GET_HANDLE_SIZE( TEH.all.all.E.H_TEXT );
      NN                        : POSITIVE;
      PREMIERE                  : POSITIVE;
      DERNIERE                  : NATURAL;
    begin
      for I in ANCIENNES'RANGE loop
        ANCIENNES( I ) := TEH.all.all.T( I );
      end loop;
      if PHYS < NEW_E or else PHYS > NEW_E + 1024 then       --| TROP PETIT, OU EXCESSIVEMENT GRAND
        RETAILLER_TEXTE( TEH, NEW_E + 256 );
      end if;
      declare
        TT                      : STRS.TABLE_ELEMENTS         renames TEH.all.all.E.H_TEXT.all.all.T;
      begin
        TT( A + L + 1 .. NEW_E ) := TT( B + 1 .. OLD_E );    --| LA SUITE A SA NOUVELLE PLACE
        TT( A + 1 .. A + L )     := STRS.TABLE_ELEMENTS( TEXTE );  --| PUIS LE TEXTE NOUVEAU
      end;
      TEH.all.all.E.H_TEXT.all.all.E := NEW_E;
      TEH.all.all.E.TE_LENGTH        := NEW_E;
      CALCULER_LIGNES( TEH, C );
      NN := TEH.all.all.E.NLINES;
      PREMIERE := 1;                                         --| LES LIGNES D'AVANT LE CHANGEMENT, INTACTES
      while PREMIERE <= NN and then PREMIERE <= ON and then TEH.all.all.T( PREMIERE + 1 ) <= A
            and then TEH.all.all.T( PREMIERE ) = ANCIENNES( PREMIERE )
            and then TEH.all.all.T( PREMIERE + 1 ) = ANCIENNES( PREMIERE + 1 ) loop
        PREMIERE := PREMIERE + 1;
      end loop;
      if NN = ON then                                        --| LES LIGNES D'APRES, INTACTES ET A LEUR PLACE
        DERNIERE := NN;
        while DERNIERE >= PREMIERE and then TEH.all.all.T( DERNIERE ) >= BN
              and then TEH.all.all.T( DERNIERE ) = ANCIENNES( DERNIERE ) + DELTA_L
              and then TEH.all.all.T( DERNIERE + 1 ) = ANCIENNES( DERNIERE + 1 ) + DELTA_L loop
          DERNIERE := DERNIERE - 1;
        end loop;
      elsif NN > ON then                                     --| LE NOMBRE DE LIGNES A CHANGE : TOUT CE QUI SUIT A BOUGE
        DERNIERE := NN;
      else
        DERNIERE := ON;                                      --| LES LIGNES EN TROP SONT EFFACEES
      end if;
      if DERNIERE >= PREMIERE then
        TRACER_LIGNES( TEH, C, PREMIERE, DERNIERE );
      end if;
    end;
    TEH.all.all.E.SEL_START := NS;
    TEH.all.all.E.SEL_END   := NE;
    MONTRER_MARQUES( TEH, C );
    SORTIR( TEH, C );
  end REMPLACER;


  procedure COPIER ( TEH :TE_HDL ) is                        --| LA SELECTION DANS LE TESCRAP
    SS                          : constant NATURAL            := TEH.all.all.E.SEL_START;
    SE                          : constant NATURAL            := TEH.all.all.E.SEL_END;
    L                           : constant NATURAL            := SE - SS;
  begin
    if STRS.GET_HANDLE_SIZE( TE_SCRAP ) < L or else STRS.GET_HANDLE_SIZE( TE_SCRAP ) > L + 1024 then
      STRS.SET_HANDLE_SIZE( TE_SCRAP, L + 256 );             --| (LA TAILLE PHYSIQUE : C'ETAIT LA LONGUEUR LOGIQUE)
    end if;
    TE_SCRAP.all.all.T( 1 .. L ) := TEH.all.all.E.H_TEXT.all.all.T( SS + 1 .. SE );
    TE_SCRAP.all.all.E := L;
  end COPIER;
```
