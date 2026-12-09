# KALINDA — Lot 6p : `kalinda-menus-impl.adb` (3/3)

Suite de `KALINDA_LOT_6P_MODULE_2.md` : les routines de l'interface, dans l'ordre de la spécification, puis l'élaboration. Les commentaires disent, entre parenthèses, ce que faisait l'ancienne routine quand c'était un défaut.

```ada
--|       INITIALIZATION AND ALLOCATION
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       FUNCTION NEW_MENU
function NEW_MENU ( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU is  --| LOT 6P : LE NUMERO EST GARDE DANS LE MENU (IL
begin                                                        --| ETAIT IGNORE). LE MENU N'EST PAS DANS LA BARRE
  return CREE_MENU( NUMBER, ENTITLED );
end NEW_MENU;
--|#####################################################################################################################
--|       FUNCTION GET_MENU
function GET_MENU ( RESOURCE_ID :SHORT ) return MENU is      --| LOT 6P : PAS FAIT (PAS DE RESSOURCE 'MENU') :
begin                                                        --| NO_MENU. ELLE PRENAIT LA RESSOURCE TELLE QUELLE
  return NO_MENU;                                            --| POUR UN MENU
end GET_MENU;
--|#####################################################################################################################
--|       PROCEDURE DISPOSE_MENU
procedure DISPOSE_MENU ( THE_MENU :in out MENU ) is          --| LOT 6P : LE MENU QUITTE D'ABORD LA BARRE
  B : MBAR;                                                  --| COURANTE (ELLE GARDAIT SA POIGNEE), PUIS IL EST
  H : MENS.HDL := MENS.HDL( THE_MENU );                      --| RENDU ET L'ARGUMENT REVIENT A NO_MENU. LES
begin                                                        --| MENUS DU SYSTEME NE SE DETRUISENT PAS
  if THE_MENU = NO_MENU or THE_MENU = MENU_PROGS or THE_MENU = MENU_SYSTEM then return; end if;
  B := BARRE_COURANTE;
  for R in NB_SYSTEME + 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU = THE_MENU then
      RETIRE( B, R );
      exit;
    end if;
  end loop;
  MENS.DISPOS_HANDLE( H );
  THE_MENU := NO_MENU;
end DISPOSE_MENU;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       FORMING THE MENUS
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE APPEND_MENU
procedure APPEND_MENU ( TO_MENU :in out MENU; DATA :STRING ) is  --| LES LIGNES QUE DATA DECRIT (AJOUTE_LIGNES)
begin
  if TO_MENU = NO_MENU then return; end if;
  AJOUTE_LIGNES( TO_MENU, DATA, TEL_QUEL => FALSE );
end APPEND_MENU;
--|#####################################################################################################################
--|       PROCEDURE ADD_RES_NAMES
procedure ADD_RES_NAMES ( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID ) is  --| PAS FAIT
begin
  null;
end ADD_RES_NAMES;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       FORMING THE MENU BAR
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE INSERT_MENU
procedure INSERT_MENU ( THE_MENU :MENU; BEFORE :MENU_ID ) is  --| LOT 6P : AVANT LE MENU DE NUMERO BEFORE ; A LA
  B  : MBAR;                                                 --| FIN SI CE NUMERO N'EST PAS DANS LA BARRE ;
  ID : MENU_ID;                                              --| APRES LES MENUS DU SYSTEME SI C'EST L'UN
  P  : MENU_ID;                                              --| D'EUX. RIEN SI LE MENU OU SON NUMERO Y SONT
begin                                                        --| DEJA, SI SON NUMERO EST 0, SI LA BARRE EST
  if THE_MENU = NO_MENU then return; end if;                 --| PLEINE. L'ECRAN N'EST PAS TOUCHE
  B := BARRE_COURANTE;
  ID := THE_MENU.all.all.E.ID;
  if ID = 0 or else RANG( B, ID ) /= 0 or else B.all.all.E.LAST_MENU >= MAX_MENUS then return; end if;
  for R in 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU = THE_MENU then return; end if;
  end loop;
  P := RANG( B, BEFORE );
  if P = 0 then
    P := B.all.all.E.LAST_MENU + 1;
  elsif P <= NB_SYSTEME then
    P := NB_SYSTEME + 1;
  end if;
  for R in reverse P .. B.all.all.E.LAST_MENU loop
    B.all.all.T( R + 1 ).MNU := B.all.all.T( R ).MNU;
  end loop;
  B.all.all.T( P ).MNU := THE_MENU;
  B.all.all.E.LAST_MENU := B.all.all.E.LAST_MENU + 1;
  PLACE_TITRES( B );
end INSERT_MENU;
--|#####################################################################################################################
--|       PROCEDURE DRAW_MENU_BAR
procedure DRAW_MENU_BAR is                                   --| L'ECRAN MONTRE LA BARRE DU PROGRAMME AU
begin                                                        --| PREMIER PLAN, QUEL QUE SOIT L'APPELANT (LOT 5B)
  if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then         --| LES PROGRAMMES OU LE PREMIER PLAN ONT CHANGE
    VERSION_VUE := GLOBALES.VERSION_PROGRAMMES;
    RECONSTRUIT_MENU_PROGS;
  end if;
  if GLOBALES.VERSION_ACCESSOIRES /= ACCESSOIRES_VUS then    --| LES ACCESSOIRES ONT CHANGE (LOT 5C)
    ACCESSOIRES_VUS := GLOBALES.VERSION_ACCESSOIRES;
    RECONSTRUIT_MENU_PLUME;
  end if;
  TRACE_BARRE( BARRE_AFFICHEE );
end DRAW_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE DELETE_MENU
procedure DELETE_MENU ( OF_ID :MENU_ID ) is                  --| LOT 6P : LE MENU DE CE NUMERO QUITTE LA BARRE
  B : constant MBAR    := BARRE_COURANTE;                    --| (C'ETAIT CELUI DE CETTE PLACE). RIEN POUR UN
  R : constant MENU_ID := RANG( B, OF_ID );                  --| MENU DU SYSTEME OU UN NUMERO ABSENT
begin
  if R > NB_SYSTEME then RETIRE( B, R ); end if;
end DELETE_MENU;
--|#####################################################################################################################
--|       PROCEDURE CLEAR_MENU_BAR
procedure CLEAR_MENU_BAR is                                  --| IL NE RESTE QUE LES MENUS DU SYSTEME
  B : constant MBAR := BARRE_COURANTE;
begin
  if B.all.all.E.HILITED /= ID_PROGS and B.all.all.E.HILITED /= ID_PLUME then B.all.all.E.HILITED := 0; end if;
  B.all.all.E.LAST_MENU := NB_SYSTEME;
  PLACE_TITRES( B );
end CLEAR_MENU_BAR;
--|#####################################################################################################################
--|       FUNCTION GET_NEW_M_BAR
function GET_NEW_M_BAR ( MENU_BAR_ID :SHORT ) return MBAR is  --| UNE BARRE NEUVE, AVEC LES MENUS DU SYSTEME (LA
begin                                                        --| RESSOURCE 'MBAR' N'EST PAS LUE)
  return BARRE_MINIMALE;
end GET_NEW_M_BAR;
--|#####################################################################################################################
--|       FUNCTION GET_MENU_BAR
function GET_MENU_BAR return MBAR is                         --| LA BARRE DU PROGRAMME, ELLE-MEME (PAS UNE COPIE)
begin
  return BARRE_COURANTE;
end GET_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE SET_MENU_BAR
procedure SET_MENU_BAR ( MB :MBAR ) is                       --| MB DEVIENT LA BARRE DU PROGRAMME ; NO_MBAR : RIEN
  A : constant ADDRESS := GADR( CUR_TSK );
begin
  if MB = NO_MBAR then return; end if;
  if A = NULL_ADDRESS then
    BARRE_INITIALE := MB;
  else
    GLOBALES.GLOBS( A ).all.BARRE := MB;
  end if;
end SET_MENU_BAR;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       CHOOSING FROM A MENU
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       FUNCTION MENU_SELECT
function MENU_SELECT ( START_PT :POINT ) return COORD is     --| LOT 6P. SUIT LA SOURIS TANT QUE LE BOUTON EST
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| ENFONCE : LE MENU DU TITRE SOUS LE POINTEUR EST
  B         : constant MBAR      := BARRE_COURANTE;          --| DEROULE, LA LIGNE SOUS LE POINTEUR ALLUMEE. AU
  ECRAN     : constant RECT      := MENUS_PORT.all.all.O.PORT_RECT;  --| RELACHER SUR UNE LIGNE ACTIVE, REND LE NUMERO
  PT        : POINT              := START_PT;                --| DU MENU ET LA LIGNE, LE TITRE RESTANT ALLUME ;
  R         : MENU_ID;                                       --| SINON (0, 0). HORS DES TITRES, ELLE ATTEND LE
  NOLI      : LINE_ID            := 0;                       --| RELACHER (ELLE TOURNAIT SANS FIN, BOUTON LEVE,
  LACHE     : BOOLEAN            := FALSE;                   --| JUSQU'AU PASSAGE DU POINTEUR SUR UN TITRE).
  RESULTAT  : COORD              := ( 0, 0 );                --| START_PT EST EN COORDONNEES GLOBALES

  function RANG_EN ( P :POINT ) return MENU_ID is            --| LE RANG DU TITRE SOUS P (0 : AUCUN)
  begin
    if P.V < 0 or P.V >= MENU_BAR_HEIGHT then return 0; end if;
    for I in 1 .. B.all.all.E.LAST_MENU loop
      if P.H >= CADRE_TITRE( B, I ).TOP_LEFT.H and P.H < CADRE_TITRE( B, I ).BOT_RIGHT.H then return I; end if;
    end loop;
    return 0;
  end RANG_EN;

begin
  if B /= BARRE_AFFICHEE then return ( 0, 0 ); end if;       --| LA BARRE A L'ECRAN N'EST PAS CELLE DE L'APPELANT
  ALLUME( B, 0 );
  GLOBALES.CARET_MENU_STOPPED := TRUE;
  SET_PORT( MENUS_PORT );
  PEN_NORMAL;

  loop
    R := RANG_EN( PT );
    if R = 0 then                                            --| HORS DES TITRES : ATTENDRE
      exit when not EVENTS.WAIT_MOUSE_UP;
      delay 0.01;
      PT := EVENTS.GET_MOUSE;
    else
      declare
        M      : constant MENU      := B.all.all.T( R ).MNU;
        INFO   : constant MENU_INFO := M.all.all.E;
        TITRE  : constant RECT      := CADRE_TITRE( B, R );
        LARGE  : constant SHORT     := INFO.WIDTH + 3;
        HAUT   : constant SHORT     := INFO.HEIGHT + 2;
        GAUCHE : SHORT              := TITRE.TOP_LEFT.H;
        CADRE  : RECT;
        ICI    : constant RECT      := ( ( 0, 0 ), ( V => HAUT, H => LARGE ) );
        SAVE   : BITS_PLANE( 0 .. HAUT - 1, 0 .. LARGE - 1 );  --| L'ECRAN SOUS LE MENU
        SAVE_BITS : DRAW.BIT_MAP := ( SAVE'ADDRESS, ( LARGE + 7 ) / 8, ICI );

        procedure MPROC ( A :ACTION_MENU; ME :MENU; CADRE :RECT; HIT_PT :POINT; WHICH_ITEM :in out LINE_ID );
        pragma INTERFACE ( ADA, MPROC ); for MPROC use at INFO.MENU_PROC;

      begin
        if GAUCHE + LARGE > ECRAN.BOT_RIGHT.H then GAUCHE := ECRAN.BOT_RIGHT.H - LARGE; end if;  --| LE MENU RESTE DANS L'ECRAN
        if GAUCHE < ECRAN.TOP_LEFT.H then GAUCHE := ECRAN.TOP_LEFT.H; end if;
        CADRE := ( ( V => MENU_BAR_HEIGHT, H => GAUCHE ), ( V => MENU_BAR_HEIGHT + HAUT, H => GAUCHE + LARGE ) );
        INVERT_RECT( TITRE );
        if INFO.HEIGHT /= 0 then
          COPY_BITS( GLOBALES.SCREEN_BITMAP, SAVE_BITS, CADRE, ICI, SRC_COPY, null );
          MPROC( OP_DRAW, M, CADRE, PT, NOLI );
        end if;
        NOLI := 0;
        loop
          LACHE := not EVENTS.WAIT_MOUSE_UP;
          exit when LACHE;
          PT := EVENTS.GET_MOUSE;
          if INFO.HEIGHT /= 0 then MPROC( OP_SELECT, M, CADRE, PT, NOLI ); end if;  --| ALLUME LA LIGNE SOUS LE POINTEUR, ETEINT L'AUTRE
          exit when PT.V < MENU_BAR_HEIGHT and then RANG_EN( PT ) /= R;  --| UN AUTRE TITRE, OU PLUS DE TITRE
          delay 0.005;
        end loop;
        if LACHE and NOLI /= 0 then                          --| LA LIGNE CHOISIE CLIGNOTE
          for I in 1 .. 2 * NB_FLASHES loop
            INVERT_RECT( ( ( V => CADRE.TOP_LEFT.V + ( SHORT( NOLI ) - 1 ) * MENU_LINE_HEIGHT, H => CADRE.TOP_LEFT.H + 1 ),
                           ( V => CADRE.TOP_LEFT.V + SHORT( NOLI ) * MENU_LINE_HEIGHT,         H => CADRE.BOT_RIGHT.H - 2 ) ) );
            delay 0.04;
          end loop;
          RESULTAT := ( INFO.ID, NOLI );
        end if;
        if INFO.HEIGHT /= 0 then
          COPY_BITS( SAVE_BITS, GLOBALES.SCREEN_BITMAP, ICI, CADRE, SRC_COPY, null );  --| L'ECRAN SOUS LE MENU EST RENDU
        end if;
        if RESULTAT.MI = 0 or RESULTAT.MI = ID_PROGS or RESULTAT.MI = ID_PLUME then
          INVERT_RECT( TITRE );                              --| LE TITRE S'ETEINT, SAUF CELUI D'UN CHOIX
        end if;
        NOLI := 0;
      end;
      exit when LACHE;
    end if;
  end loop;

  SET_PORT( SAVE_PORT );
  GLOBALES.CARET_MENU_STOPPED := FALSE;
  if RESULTAT.MI = ID_PROGS then                             --| LES MENUS DU SYSTEME SONT SERVIS ICI : POUR
    CHOISIT_AU_MENU_PROGS( RESULTAT.LI );                    --| L'APPELANT IL NE S'EST RIEN PASSE
    RESULTAT := ( 0, 0 );
  elsif RESULTAT.MI = ID_PLUME then
    if RESULTAT.LI = 1 then
      AU_SUJET_DE_KALINDA;
    elsif RESULTAT.LI >= 3 and then NATURAL( RESULTAT.LI ) - 2 <= GLOBALES.NB_ACCESSOIRES then
      GLOBALES.ACCESSOIRE_DEMANDE := NATURAL( RESULTAT.LI ) - 2;  --| LE BUREAU LE LANCERA (LOT 5C)
    end if;
    RESULTAT := ( 0, 0 );
  elsif RESULTAT.MI /= 0 then
    B.all.all.E.HILITED := RESULTAT.MI;                      --| SON TITRE EST RESTE ALLUME
  end if;
  return RESULTAT;
exception
  when others =>
    SET_PORT( SAVE_PORT );
    GLOBALES.CARET_MENU_STOPPED := FALSE;
    raise;
end MENU_SELECT;
--|#####################################################################################################################
--|       FUNCTION MENU_KEY
function MENU_KEY ( CH :CHAR ) return COORD is               --| LE MENU ET LA LIGNE DONT CH EST L'EQUIVALENT
  B : constant MBAR := BARRE_COURANTE;                       --| CLAVIER, SANS LA CASSE (LOT 6M) ; LE TITRE DU
  M : MENU;                                                  --| MENU EST ALLUME. LOT 6P : LE NUMERO DU MENU ;
                                                             --| UNE LIGNE OU UN MENU INACTIFS, UNE SEPARATION
  function CAPITALE ( C :CHAR ) return CHAR is               --| NE REPONDENT PAS ; LE CARACTERE NUL NON PLUS
  begin                                                      --| (IL REPONDAIT POUR TOUTE LIGNE SANS EQUIVALENT)
    if C in 'a' .. 'z' then
      return CHAR'VAL( CHAR'POS( C ) - 32 );
    end if;
    return C;
  end CAPITALE;

begin
  if CH = ASCII.NUL then return ( 0, 0 ); end if;
  for R in NB_SYSTEME + 1 .. B.all.all.E.LAST_MENU loop
    M := B.all.all.T( R ).MNU;
    for J in 1 .. NOMBRE( M ) loop
      if CHOISISSABLE( M, J ) and then CAPITALE( INDICATEUR( M, J, 1 ) ) = CAPITALE( CH ) then
        ALLUME( B, M.all.all.E.ID );
        return ( M.all.all.E.ID, J );
      end if;
    end loop;
  end loop;
  return ( 0, 0 );
end MENU_KEY;
--|#####################################################################################################################
--|       PROCEDURE HILITE_MENU
procedure HILITE_MENU ( OF_ID :MENU_ID ) is                  --| LOT 6P : ALLUME LE TITRE DU MENU DE CE NUMERO
                                                             --| ET ETEINT CELUI QUI L'ETAIT ; 0 OU UN NUMERO
                                                             --| ABSENT : ETEINT. LE MENU ALLUME EST NOTE DANS
begin                                                        --| LA BARRE (UNE VARIABLE COMMUNE A TOUS LES
  ALLUME( BARRE_COURANTE, OF_ID );                           --| PROGRAMMES LE NOTAIT : LA ROUTINE TOURNAIT SANS
end HILITE_MENU;                                             --| FIN QUAND CE MENU N'ETAIT PLUS DANS LA BARRE)
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       CONTROLLING THE APPEARANCE OF ITEMS
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE SET_ITEM
procedure SET_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING ) is  --| LOT 6P : FAIT. LE TEXTE DE LA LIGNE, SANS
  S  : constant STRING( 1 .. ITEM_STRING'LENGTH ) := ITEM_STRING;  --| CARACTERES DE COMMANDE ; UN TEXTE VIDE OU UNE
  L  : NATURAL := S'LENGTH;                                  --| LIGNE QUI N'EXISTE PAS : RIEN
  IC : NATURAL;
begin
  if L = 0 or else not EXISTE( IN_MENU, ITEM ) then return; end if;
  if L > 255 then L := 255; end if;
  IC := DEBUT( IN_MENU, ITEM );
  declare
    NEUFS : MENS.TABLE_ELEMENTS( 0 .. L );
  begin
    NEUFS( 0 ) := CHAR'VAL( L );
    for K in 1 .. L loop NEUFS( K ) := S( K ); end loop;
    REMPLACE( IN_MENU, IC, CHAR'POS( IN_MENU.all.all.T( IC ) ) + 1, NEUFS );
  end;
  CALCULE( IN_MENU );
end SET_ITEM;
--|#####################################################################################################################
--|       PROCEDURE GET_ITEM
procedure GET_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 ) is  --| LOT 6P : FAIT. LEN = 0 POUR UNE LIGNE QUI
begin                                                        --| N'EXISTE PAS
  ITEM_STRING.LEN := 0;
  if not EXISTE( IN_MENU, ITEM ) then return; end if;
  declare
    S : constant STRING := TEXTE( IN_MENU, ITEM );
  begin
    ITEM_STRING.S( 1 .. S'LENGTH ) := S;
    ITEM_STRING.LEN := UBYTE( S'LENGTH );
  end;
end GET_ITEM;
--|#####################################################################################################################
--|       PROCEDURE DISABLE_ITEM
procedure DISABLE_ITEM ( IN_MENU :MENU; ITEM :LINE_ID ) is   --| LOT 6P : LA LIGNE 0 EST LE MENU ENTIER (SON
begin                                                        --| TITRE SERA GRISE PAR DRAW_MENU_BAR) ; UNE
  if IN_MENU = NO_MENU then return; end if;                  --| LIGNE QUI N'EXISTE PAS : RIEN
  if ITEM = 0 or else EXISTE( IN_MENU, ITEM ) then IN_MENU.all.all.E.ENABLED( ITEM ) := FALSE; end if;
end DISABLE_ITEM;
--|#####################################################################################################################
--|       PROCEDURE ENABLE_ITEM
procedure ENABLE_ITEM ( IN_MENU :MENU; ITEM :LINE_ID ) is
begin
  if IN_MENU = NO_MENU then return; end if;
  if ITEM = 0 or else EXISTE( IN_MENU, ITEM ) then IN_MENU.all.all.E.ENABLED( ITEM ) := TRUE; end if;
end ENABLE_ITEM;
--|#####################################################################################################################
--|       PROCEDURE CHECK_ITEM
procedure CHECK_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN ) is  --| LA COCHE, OU PAS DE MARQUE
begin
  if CHECKED then
    FIXE_INDICATEUR( IN_MENU, ITEM, 2, COCHE );
  else
    FIXE_INDICATEUR( IN_MENU, ITEM, 2, ASCII.NUL );
  end if;
end CHECK_ITEM;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_MARK
procedure SET_ITEM_MARK ( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR ) is
begin
  FIXE_INDICATEUR( IN_MENU, ITEM, 2, MARK_CHAR );
end SET_ITEM_MARK;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_MARK
function GET_ITEM_MARK ( IN_MENU :MENU; ITEM :LINE_ID ) return CHAR is
begin
  if not EXISTE( IN_MENU, ITEM ) then return ASCII.NUL; end if;
  return INDICATEUR( IN_MENU, ITEM, 2 );
end GET_ITEM_MARK;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_ICON
procedure SET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE ) is  --| L'ICONE EST GARDEE, PAS TRACEE
begin
  FIXE_INDICATEUR( IN_MENU, ITEM, 0, CHAR'VAL( ICON ) );
end SET_ITEM_ICON;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_ICON
function GET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID ) return UBYTE is
begin
  if not EXISTE( IN_MENU, ITEM ) then return 0; end if;
  return CHAR'POS( INDICATEUR( IN_MENU, ITEM, 0 ) );
end GET_ITEM_ICON;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_STYLE
procedure SET_ITEM_STYLE ( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE ) is  --| LOT 6P : LE STYLE EST TRACE, ET COMPTE DANS LA
begin                                                        --| LARGEUR DU MENU
  if not EXISTE( IN_MENU, ITEM ) then return; end if;
  FIXE_INDICATEUR( IN_MENU, ITEM, 3, EN_CHAR( CH_STYLE ) );
  CALCULE( IN_MENU );
end SET_ITEM_STYLE;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_STYLE
function GET_ITEM_STYLE ( IN_MENU :MENU; ITEM :LINE_ID ) return STYLE is  --| SANS STYLE POUR UNE LIGNE QUI N'EXISTE PAS
begin                                                        --| (ELLE LISAIT LA TABLE N'IMPORTE OU)
  if not EXISTE( IN_MENU, ITEM ) then return SANS_STYLE; end if;
  return EN_STYLE( INDICATEUR( IN_MENU, ITEM, 3 ) );
end GET_ITEM_STYLE;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       MISCELLANEOUS ROUTINES
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE CALC_MENU_SIZE
procedure CALC_MENU_SIZE ( THE_MENU :MENU ) is               --| LOT 6P : FAIT (LE MODULE LE FAIT LUI-MEME APRES
begin                                                        --| CHAQUE CHANGEMENT)
  if THE_MENU /= NO_MENU then CALCULE( THE_MENU ); end if;
end CALC_MENU_SIZE;
--|#####################################################################################################################
--|       FUNCTION COUNT_M_ITEM
function COUNT_M_ITEM ( THE_MENU :MENU ) return SHORT is
begin
  if THE_MENU = NO_MENU then return 0; end if;
  return SHORT( NOMBRE( THE_MENU ) );
end COUNT_M_ITEM;
--|#####################################################################################################################
--|       FUNCTION GET_M_HDL
function GET_M_HDL ( M :MENU_ID ) return MENU is             --| LOT 6P : FAIT. LE MENU DE CE NUMERO DANS LA
  B : constant MBAR    := BARRE_COURANTE;                    --| BARRE DU PROGRAMME ; NO_MENU S'IL N'Y EST PAS,
  R : constant MENU_ID := RANG( B, M );                      --| ET POUR LES MENUS DU SYSTEME
begin
  if R > NB_SYSTEME then return B.all.all.T( R ).MNU; end if;
  return NO_MENU;
end GET_M_HDL;
--|#####################################################################################################################
--|       PROCEDURE FLASH_MENU_BAR
procedure FLASH_MENU_BAR ( M :MENU_ID ) is                   --| INVERSE LE TITRE DU MENU DE CE NUMERO ; TOUTE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| LA BARRE POUR 0 OU UN NUMERO ABSENT (INSIDE
  B         : constant MBAR      := BARRE_COURANTE;          --| MACINTOSH I-361). LE MENU ALLUME NE CHANGE PAS
  TOUTE     : RECT               := MENUS_PORT.all.all.O.PORT_RECT;
begin
  if B /= BARRE_AFFICHEE then return; end if;
  if RANG( B, M ) /= 0 then
    INVERSE_TITRE( B, RANG( B, M ) );
  else
    TOUTE.BOT_RIGHT.V := MENU_BAR_HEIGHT - 1;
    SET_PORT( MENUS_PORT );
    INVERT_RECT( TOUTE );
    SET_PORT( SAVE_PORT );
  end if;
end FLASH_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE SET_MENU_FLASH
procedure SET_MENU_FLASH ( COUNT :SHORT ) is                 --| LE NOMBRE DE CLIGNOTEMENTS DE LA LIGNE CHOISIE
begin
  if COUNT < 0 then NB_FLASHES := 0; else NB_FLASHES := COUNT; end if;
end SET_MENU_FLASH;
--|#####################################################################################################################


begin
  OPEN_PORT( MENUS_PORT );                                   --| LE PORT DU GESTIONNAIRE DES MENUS
  MENU_PROGS  := CREE_MENU( ID_PROGS, '"' & "Bureau" & '"' );  --| LES DEUX MENUS DU SYSTEME (LE BUREAU S'APPELAIT
  MENU_SYSTEM := CREE_MENU( ID_PLUME, "" & PLUME );          --| "Finder", NOM DEPOSE PAR APPLE)
  AJOUTE_LIGNES( MENU_SYSTEM, SYSTEM_MENU_STR, TEL_QUEL => TRUE );
  BARRE_INITIALE := BARRE_MINIMALE;                          --| LA BARRE D'AVANT TOUTE TACHE

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_MENUS ) := MENUS_TOC'ADDRESS;  --| PORTER L'ADRESSE DE TOC MENUS DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end       IMPL;
```

Après `end IMPL;` vient la ligne de soulignement (`----`), dernière du fichier.
