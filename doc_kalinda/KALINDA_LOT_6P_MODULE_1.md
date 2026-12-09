# KALINDA — Lot 6p : `kalinda-menus-impl.adb` (1/3)

Suite de `KALINDA_LOT_6P.md` (6p.4). `src/impl_sys/kalinda-menus-impl.adb` tel qu'il est après le lot 6p, entier, en trois documents : ici l'en-tête, les déclarations, les règles du module, la table d'un menu et la définition standard ; puis les barres et les menus du système (`_2`) ; puis les routines de l'interface et l'élaboration (`_3`). Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier ils sont en colonne 121.

Pour lire dans l'ordre : les règles (le commentaire « LOT 6P ») ; les fonctions de table (`NOMBRE`, `DEBUT`, `TEXTE`, `INDICATEUR`), qui sont les seules à connaître le format d'un menu ; `CHOISISSABLE`, la règle commune à `MENU_SELECT` et à `MENU_KEY` ; `REMPLACE`, la seule à retailler un menu ; `AJOUTE_LIGNES`, qui lit la chaîne d'`APPEND_MENU` ; puis `STD_MENU_PROC`, qui trace le menu déroulé et dit quelle ligne est touchée.

```ada
--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA, GLOBALES;

separate( KALINDA.MENUS )
--======================================================================================================================

                    package body                            IMPL

--======================================================================================================================
is

  use SYSTEM, TYPES, NOYAU, DRAW;

                              --  I N I T I A L I Z A T I O N    A N D    A L L O C A T I O N

  function  NEW_MENU                    ( NUMBER :MENU_ID; ENTITLED :STRING )                       return MENU;  --| (0)
  function  GET_MENU                    ( RESOURCE_ID :SHORT )                                      return MENU;  --| (1)
  procedure DISPOSE_MENU                ( THE_MENU :in out MENU );  --| (2)

                              --  F O R M I N G    T H E    M E N U S

  procedure APPEND_MENU                 ( TO_MENU :in out MENU; DATA :STRING );  --| (3)
  procedure ADD_RES_NAMES               ( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );  --| (4)

                              --  F O R M I N G    T H E    M E N U    B A R

  procedure INSERT_MENU                 ( THE_MENU :MENU; BEFORE :MENU_ID );  --| (5)
  procedure DRAW_MENU_BAR;                                   --| (6)
  procedure DELETE_MENU                 ( OF_ID :MENU_ID );  --| (7)
  procedure CLEAR_MENU_BAR;                                  --| (8)
  function  GET_NEW_M_BAR               ( MENU_BAR_ID :SHORT )                                      return MBAR;  --| (9)
  function  GET_MENU_BAR                                                                            return MBAR;  --| (10)
  procedure SET_MENU_BAR                ( MB :MBAR );        --| (11)

                              --  C H O O S I N G    F R O M    A    M E N U

  function  MENU_SELECT                 ( START_PT :POINT )                                         return COORD;  --| (12)
  function  MENU_KEY                    ( CH :CHAR )                                                return COORD;  --| (13)
  procedure HILITE_MENU                 ( OF_ID :MENU_ID );  --| (14)

                              --  C O N T R O L L I N G    T H E    A P P E A R A N C E    O F    I T E M S

  procedure SET_ITEM                    ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );  --| (15)
  procedure GET_ITEM                    ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );  --| (16)
  procedure DISABLE_ITEM                ( IN_MENU :MENU; ITEM :LINE_ID );  --| (17)
  procedure ENABLE_ITEM                 ( IN_MENU :MENU; ITEM :LINE_ID );  --| (18)
  procedure CHECK_ITEM                  ( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN );  --| (19)
  procedure SET_ITEM_MARK               ( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR );  --| (20)
  function  GET_ITEM_MARK               ( IN_MENU :MENU; ITEM :LINE_ID )                            return CHAR;  --| (21)
  procedure SET_ITEM_ICON               ( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE );  --| (22)
  function  GET_ITEM_ICON               ( IN_MENU :MENU; ITEM :LINE_ID )                            return UBYTE;  --| (23)
  procedure SET_ITEM_STYLE              ( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE );  --| (24)
  function  GET_ITEM_STYLE              ( IN_MENU :MENU; ITEM :LINE_ID )                            return STYLE;  --| (25)

                              --  M I S C E L L A N E O U S    R O U T I N E S

  procedure CALC_MENU_SIZE              ( THE_MENU :MENU );  --| (26)
  function  COUNT_M_ITEM                ( THE_MENU :MENU )                                          return SHORT;  --| (27)
  function  GET_M_HDL                   ( M :MENU_ID )                                              return MENU;  --| (28)
  procedure FLASH_MENU_BAR              ( M :MENU_ID );      --| (29)
  procedure SET_MENU_FLASH              ( COUNT :SHORT );    --| (30)


  MENUS_TOC                   :constant DISPATCH.TOC ( 0..30 ) := (  --| TABLE DE SAUT
                              --  0  A  7
                              NEW_MENU'ADDRESS,             GET_MENU'ADDRESS,
                              DISPOSE_MENU'ADDRESS,         APPEND_MENU'ADDRESS,
                              ADD_RES_NAMES'ADDRESS,        INSERT_MENU'ADDRESS,
                              DRAW_MENU_BAR'ADDRESS,        DELETE_MENU'ADDRESS,
                              --  8  A  15
                              CLEAR_MENU_BAR'ADDRESS,       GET_NEW_M_BAR'ADDRESS,
                              GET_MENU_BAR'ADDRESS,         SET_MENU_BAR'ADDRESS,
                              MENU_SELECT'ADDRESS,          MENU_KEY'ADDRESS,
                              HILITE_MENU'ADDRESS,          SET_ITEM'ADDRESS,
                              -- 16  A  23
                              GET_ITEM'ADDRESS,             DISABLE_ITEM'ADDRESS,
                              ENABLE_ITEM'ADDRESS,          CHECK_ITEM'ADDRESS,
                              SET_ITEM_MARK'ADDRESS,        GET_ITEM_MARK'ADDRESS,
                              SET_ITEM_ICON'ADDRESS,        GET_ITEM_ICON'ADDRESS,
                              -- 24  A  30
                              SET_ITEM_STYLE'ADDRESS,       GET_ITEM_STYLE'ADDRESS,
                              CALC_MENU_SIZE'ADDRESS,       COUNT_M_ITEM'ADDRESS,
                              GET_M_HDL'ADDRESS,            FLASH_MENU_BAR'ADDRESS,
                              SET_MENU_FLASH'ADDRESS
                              );

--|---------------------------------------------------------------------------------------------------------------------
--|       LOT 6P. LES REGLES DU MODULE.
--|
--|       UN MENU EST UN BLOC RELOGEABLE : SA FICHE (NUMERO, LARGEUR, HAUTEUR, LIGNES ACTIVES, DEFINITION) PUIS UNE TABLE
--|       DE CARACTERES : LA LONGUEUR DU TITRE ET LE TITRE, PUIS POUR CHAQUE LIGNE LA LONGUEUR DU TEXTE, LE TEXTE ET QUATRE
--|       CARACTERES (ICONE, EQUIVALENT CLAVIER, MARQUE, STYLE), ENFIN UNE LONGUEUR NULLE. LE BIT 0 DES LIGNES ACTIVES EST
--|       CELUI DU MENU ENTIER ; UN MENU A 31 LIGNES AU PLUS. UNE LIGNE DONT LE TEXTE COMMENCE PAR # EST UNE SEPARATION.
--|
--|       UNE BARRE EST UN BLOC RELOGEABLE AUSSI : SES MENUS DE GAUCHE A DROITE, CHACUN AVEC LE BORD GAUCHE DE SON TITRE, ET
--|       LE NUMERO DU MENU ALLUME. SES DEUX PREMIERS MENUS SONT CEUX DU SYSTEME (LES PROGRAMMES, NUMERO 1 ; LA PLUME,
--|       NUMERO 2), REFAITS QUAND LES PROGRAMMES OU LES ACCESSOIRES CHANGENT : TOUTE ROUTINE QUI LIT UNE BARRE COMMENCE PAR
--|       L'ACCORDER (ACCORDE), CE QUI Y REMET LES MENUS DU SYSTEME DU MOMENT. CHAQUE PROGRAMME A SA BARRE ; L'ECRAN MONTRE
--|       CELLE DU PROGRAMME AU PREMIER PLAN, ET UNE ROUTINE NE TRACE QUE SI LA BARRE QU'ELLE TOUCHE EST CELLE-LA.
--|
--|       UN MENU EST DESIGNE PAR SON NUMERO, CELUI DONNE A NEW_MENU (INSIDE MACINTOSH) ; IL NE L'ETAIT QUE PAR SA PLACE
--|       DANS LA BARRE.
--|
--|       AUCUNE ROUTINE NE GARDE UN RENOMMAGE D'UN MENU OU D'UNE BARRE A TRAVERS UN APPEL QUI PEUT ALLOUER (UNE MESURE DE
--|       TEXTE, UN TRACE, UNE RETAILLE) : CE QUI EST LU L'EST PAR M.all.all OU DANS UNE COPIE, CE QUI EST ECRIT L'EST APRES.
--|---------------------------------------------------------------------------------------------------------------------

  CMD                         : constant CHAR     := CHARACTER'VAL( 17 );
  COCHE                       : constant CHAR     := CHARACTER'VAL( 18 );
  DIAMANT                     : constant CHAR     := CHARACTER'VAL( 19 );
  PLUME                       : constant CHAR     := CHARACTER'VAL( 20 );  --| LA PLUME DE KALINDA (LA POMME D'APPLE EST UNE MARQUE)

  MENU_BAR_HEIGHT             : SHORT   renames WINDOWS.MBAR_HEIGHT;

  ID_PROGS                    : constant MENU_ID  := 1;      --| LES NUMEROS DES DEUX MENUS DU SYSTEME
  ID_PLUME                    : constant MENU_ID  := 2;
  NB_SYSTEME                  : constant MENU_ID  := 2;      --| ILS SONT LES DEUX PREMIERS DE TOUTE BARRE

  MENU_INTERVAL               : constant SHORT    := 8;      --| DE PART ET D'AUTRE D'UN TITRE ; APRES LE TEXTE D'UNE LIGNE
  START_OFFSET                : constant SHORT    := 7;      --| AVANT LE PREMIER TITRE
  EQUIV_WIDTH                 : constant SHORT    := 28;     --| LA PLACE D'UN EQUIVALENT CLAVIER

  BARRE_INITIALE              : MBAR              := NO_MBAR;  --| LA BARRE D'AVANT TOUTE TACHE
  MENUS_PORT                  : GRAF_PORT;                   --| LE PORT DU GESTIONNAIRE : TOUT L'ECRAN, POLICE DU SYSTEME
  MENU_PROGS, MENU_SYSTEM     : MENU;                        --| LES DEUX MENUS DU SYSTEME, EN ZONE SYSTEME
  VERSION_SYSTEME             : NATURAL           := 0;      --| AUGMENTE QUAND L'UN D'EUX EST REFAIT
  VERSION_VUE                 : NATURAL           := 0;      --| GLOBALES.VERSION_PROGRAMMES A LA DERNIERE RECONSTRUCTION
  ACCESSOIRES_VUS             : NATURAL           := 0;      --| GLOBALES.VERSION_ACCESSOIRES, DE MEME
  NB_FLASHES                  : SHORT             := 3;      --| CLIGNOTEMENTS DE LA LIGNE CHOISIE

  type ACTION_MENU            is ( OP_DRAW, OP_SELECT, OP_CALC );  --| LES MESSAGES DE LA DEFINITION D'UN MENU

  SYSTEM_MENU_STR             : constant STRING   := "Au sujet de KALINDA...";

  function  EN_CHAR           is new UNCHECKED_CONVERSION( DRAW.STYLE, CHAR );
  function  EN_STYLE          is new UNCHECKED_CONVERSION( CHAR, DRAW.STYLE );
  SANS_STYLE                  : constant STYLE    := ( others => FALSE );


--|---------------------------------------------------------------------------------------------------------------------
--|       LA TABLE D'UN MENU
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NOMBRE
function NOMBRE ( M :MENU ) return LINE_ID is                --| LE NOMBRE DE LIGNES
  IC : NATURAL := CHAR'POS( M.all.all.T( 0 ) ) + 1;
  L  : NATURAL;
  N  : LINE_ID := 0;
begin
  loop
    L := CHAR'POS( M.all.all.T( IC ) );
    exit when L = 0;
    N := N + 1;
    IC := IC + L + 5;
  end loop;
  return N;
end NOMBRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION DEBUT
function DEBUT ( M :MENU; J :LINE_ID ) return NATURAL is     --| L'INDICE DE LA LONGUEUR DE LA LIGNE J ; POUR
  IC : NATURAL := CHAR'POS( M.all.all.T( 0 ) ) + 1;          --| J AU-DELA DE LA DERNIERE, CELUI DE LA
  L  : NATURAL;                                              --| LONGUEUR NULLE QUI TERMINE LA TABLE
  N  : LINE_ID := 1;
begin
  loop
    L := CHAR'POS( M.all.all.T( IC ) );
    exit when L = 0 or N >= J;
    N := N + 1;
    IC := IC + L + 5;
  end loop;
  return IC;
end DEBUT;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION EXISTE
function EXISTE ( M :MENU; J :LINE_ID ) return BOOLEAN is
begin
  return M /= NO_MENU and then J >= 1 and then J <= NOMBRE( M );
end EXISTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION TEXTE
function TEXTE ( M :MENU; J :LINE_ID ) return STRING is      --| LE TEXTE DE LA LIGNE J (0 : LE TITRE), RECOPIE
  IC : NATURAL := 0;
begin
  if J > 0 then IC := DEBUT( M, J ); end if;
  declare
    S : STRING( 1 .. CHAR'POS( M.all.all.T( IC ) ) );
  begin
    for K in S'RANGE loop S( K ) := M.all.all.T( IC + K ); end loop;
    return S;
  end;
end TEXTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION INDICATEUR
function INDICATEUR ( M :MENU; J :LINE_ID; LEQUEL :NATURAL ) return CHAR is  --| 0 : L'ICONE, 1 : L'EQUIVALENT, 2 : LA MARQUE,
  IC : constant NATURAL := DEBUT( M, J );                    --| 3 : LE STYLE
begin
  return M.all.all.T( IC + CHAR'POS( M.all.all.T( IC ) ) + 1 + LEQUEL );
end INDICATEUR;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE FIXE_INDICATEUR
procedure FIXE_INDICATEUR ( M :MENU; J :LINE_ID; LEQUEL :NATURAL; C :CHAR ) is
  IC : NATURAL;
begin
  if not EXISTE( M, J ) then return; end if;
  IC := DEBUT( M, J );
  M.all.all.T( IC + CHAR'POS( M.all.all.T( IC ) ) + 1 + LEQUEL ) := C;
end FIXE_INDICATEUR;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION SEPARATION
function SEPARATION ( M :MENU; J :LINE_ID ) return BOOLEAN is  --| LE TEXTE COMMENCE PAR #
begin
  return M.all.all.T( DEBUT( M, J ) + 1 ) = '#';
end SEPARATION;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CHOISISSABLE
function CHOISISSABLE ( M :MENU; J :LINE_ID ) return BOOLEAN is  --| LE MENU ET LA LIGNE SONT ACTIFS, ET LA LIGNE
begin                                                        --| N'EST PAS UNE SEPARATION
  return EXISTE( M, J ) and then M.all.all.E.ENABLED( 0 ) and then M.all.all.E.ENABLED( J ) and then not SEPARATION( M, J );
end CHOISISSABLE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE REMPLACE
procedure REMPLACE ( M :MENU; OU, ANCIENS :NATURAL; NEUFS :MENS.TABLE_ELEMENTS ) is  --| DANS LA TABLE, LES ANCIENS ELEMENTS A PARTIR
  VIEUX  : constant MENS.TABLE_ELEMENTS := M.all.all.T;      --| DE OU SONT REMPLACES PAR NEUFS. LA TABLE EST
  TAILLE : constant NATURAL := DEBUT( M, LINE_ID'LAST ) + 1;  --| RECOPIEE AVANT LA RETAILLE, ET RECRITE APRES
begin                                                        --| (LE BLOC PEUT AVOIR BOUGE)
  MENS.SET_HANDLE_SIZE( MENS.HDL( M ), TAILLE - ANCIENS + NEUFS'LENGTH );
  for I in 0 .. OU - 1 loop M.all.all.T( I ) := VIEUX( I ); end loop;
  for I in NEUFS'RANGE loop M.all.all.T( OU + I - NEUFS'FIRST ) := NEUFS( I ); end loop;
  for I in OU + ANCIENS .. TAILLE - 1 loop M.all.all.T( I - ANCIENS + NEUFS'LENGTH ) := VIEUX( I ); end loop;
end REMPLACE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE CALCULE
procedure CALCULE ( M :MENU ) is                             --| LA LARGEUR ET LA HAUTEUR DU MENU DEROULE,
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| EN POLICE DU SYSTEME : LA PLACE DE LA MARQUE,
  N         : constant LINE_ID   := NOMBRE( M );             --| LE TEXTE DANS SON STYLE, UNE MARGE, ET LA
  W, WL     : SHORT              := 0;                       --| PLACE D'UN EQUIVALENT CLAVIER S'IL Y EN A UN
begin
  SET_PORT( MENUS_PORT );
  for J in 1 .. N loop
    WL := MARK_WIDTH + MENU_INTERVAL;
    if not SEPARATION( M, J ) then
      declare
        S : constant STRING := TEXTE( M, J );
        F : constant STYLE  := EN_STYLE( INDICATEUR( M, J, 3 ) );
      begin
        TEXT_FACE( F );
        WL := WL + STRING_WIDTH( S );
        TEXT_FACE( SANS_STYLE );
      end;
      if INDICATEUR( M, J, 1 ) /= ASCII.NUL then WL := WL + EQUIV_WIDTH; end if;
    end if;
    if WL > W then W := WL; end if;
  end loop;
  SET_PORT( SAVE_PORT );
  M.all.all.E.WIDTH  := W;
  M.all.all.E.HEIGHT := SHORT( N ) * MENU_LINE_HEIGHT;
end CALCULE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE AJOUTE_LIGNES
procedure AJOUTE_LIGNES ( M :MENU; DATA :STRING; TEL_QUEL :BOOLEAN ) is  --| LES LIGNES DECRITES PAR DATA, A LA FIN DU MENU.
  D      : constant STRING( 1 .. DATA'LENGTH ) := DATA;      --| ; OU RETOUR : FIN DE LIGNE ; ^C : ICONE (DE 1
  NEUFS  : MENS.TABLE_ELEMENTS( 0 .. 5 * ( DATA'LENGTH + 1 ) );  --| A 9) ; !C : MARQUE ; <C : STYLE (B, I, U, O OU
  POS    : NATURAL := 0;                                     --| S) ; /C : EQUIVALENT CLAVIER ; ( : LIGNE
  N0     : constant LINE_ID := NOMBRE( M );                  --| INACTIVE. UN DE CES CARACTERES EN FIN DE DATA,
  N      : LINE_ID := N0;                                    --| SANS LE SUIVANT, EST IGNORE. UNE LIGNE SANS
  INACTIVES : array ( LINE_ID range 1 .. MAX_LINES ) of BOOLEAN := ( others => FALSE );  --| TEXTE N'EST PAS CREEE ; AU-DELA DE MAX_LINES,
  T      : STRING( 1 .. 255 );                               --| LES LIGNES SONT PERDUES. TEL_QUEL : DATA EST
  L      : NATURAL := 0;                                     --| LE TEXTE D'UNE SEULE LIGNE, SANS COMMANDES
  ICONE, EQUIV, MARQUE : CHAR := ASCII.NUL;                  --| (LES NOMS DES PROGRAMMES ET DES ACCESSOIRES)
  FACE   : STYLE := SANS_STYLE;
  INACTIVE : BOOLEAN := FALSE;
  I      : NATURAL := 1;
  C      : CHAR;

  procedure RANGE_LA is
  begin
    if L > 0 and N < MAX_LINES then
      N := N + 1;
      INACTIVES( N ) := INACTIVE;
      NEUFS( POS ) := CHAR'VAL( L );
      for K in 1 .. L loop NEUFS( POS + K ) := T( K ); end loop;
      NEUFS( POS + L + 1 ) := ICONE;
      NEUFS( POS + L + 2 ) := EQUIV;
      NEUFS( POS + L + 3 ) := MARQUE;
      NEUFS( POS + L + 4 ) := EN_CHAR( FACE );
      POS := POS + L + 5;
    end if;
    L := 0; ICONE := ASCII.NUL; EQUIV := ASCII.NUL; MARQUE := ASCII.NUL; FACE := SANS_STYLE; INACTIVE := FALSE;
  end RANGE_LA;

  procedure GARDE ( C :CHAR ) is
  begin
    if L < 255 then L := L + 1; T( L ) := C; end if;
  end GARDE;

begin
  while I <= D'LAST loop
    C := D( I );
    if TEL_QUEL then
      GARDE( C );
    elsif C = ';' or C = ASCII.CR then
      RANGE_LA;
    elsif C = '(' then
      INACTIVE := TRUE;
    elsif C = '^' or C = '!' or C = '<' or C = '/' then
      if I < D'LAST then
        I := I + 1;
        case C is
          when '^' => if D( I ) in '1' .. '9' then ICONE := CHAR'VAL( CHAR'POS( D( I ) ) - CHAR'POS( '0' ) ); end if;
          when '!' => MARQUE := D( I );
          when '/' => EQUIV := D( I );
          when others =>
            case D( I ) is
              when 'B' | 'b' => FACE( BOLD ) := TRUE;
              when 'I' | 'i' => FACE( ITALIC ) := TRUE;
              when 'U' | 'u' => FACE( UNDERLINE ) := TRUE;
              when 'O' | 'o' => FACE( OUTLINE ) := TRUE;
              when 'S' | 's' => FACE( SHADOW ) := TRUE;
              when others => null;
            end case;
        end case;
      end if;
    else
      GARDE( C );
    end if;
    I := I + 1;
  end loop;
  RANGE_LA;
  if N = N0 then return; end if;
  REMPLACE( M, DEBUT( M, LINE_ID'LAST ), 0, NEUFS( 0 .. POS - 1 ) );
  for J in N0 + 1 .. N loop M.all.all.E.ENABLED( J ) := not INACTIVES( J ); end loop;
  CALCULE( M );
end AJOUTE_LIGNES;

--|---------------------------------------------------------------------------------------------------------------------
--|       LA DEFINITION STANDARD D'UN MENU
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE STD_MENU_PROC
procedure STD_MENU_PROC ( A :ACTION_MENU; ME :MENU; CADRE :RECT; PTTOUCHE :POINT; TOUCHEE :in out LINE_ID ) is  --| OP_DRAW : LE MENU DEROULE, DANS CADRE.
                                                             --| OP_SELECT : LA LIGNE SOUS PTTOUCHE S'ALLUME,
  function HAUT_DE ( J :LINE_ID ) return SHORT is            --| TOUCHEE (LA LIGNE ALLUMEE, 0 SI AUCUNE) EST
  begin                                                      --| ETEINTE ET MISE A JOUR. LE PORT COURANT EST
    return CADRE.TOP_LEFT.V + ( SHORT( J ) - 1 ) * MENU_LINE_HEIGHT;  --| CELUI DU GESTIONNAIRE
  end HAUT_DE;

  procedure INVERSE ( J :LINE_ID ) is
  begin
    INVERT_RECT( ( ( V => HAUT_DE( J ),                    H => CADRE.TOP_LEFT.H + 1 ),
                   ( V => HAUT_DE( J ) + MENU_LINE_HEIGHT, H => CADRE.BOT_RIGHT.H - 2 ) ) );
  end INVERSE;

begin
  if A = OP_DRAW then
    declare
      MENU_RECT : RECT             := CADRE;
      N         : constant LINE_ID := NOMBRE( ME );
      ENTIER    : constant BOOLEAN := ME.all.all.E.ENABLED( 0 );
      STRBASE   : SHORT;
    begin
      MENU_RECT.TOP_LEFT.H := MENU_RECT.TOP_LEFT.H + 1;      --| LE FOND, DANS LE CADRE (SIMPLE A GAUCHE,
      MENU_RECT.BOT_RIGHT  := MENU_RECT.BOT_RIGHT - ( 2, 2 );  --| DOUBLE A DROITE ET EN BAS)
      ERASE_RECT( MENU_RECT );
      INSET_RECT( MENU_RECT, ( -1, -1 ) );
      FRAME_RECT( MENU_RECT );
      MOVE_TO( ( V => CADRE.TOP_LEFT.V + 2,       H => MENU_RECT.BOT_RIGHT.H ) );
      LINE_TO( ( V => MENU_RECT.BOT_RIGHT.V - 1,  H => MENU_RECT.BOT_RIGHT.H ) );
      MOVE_TO( ( V => MENU_RECT.BOT_RIGHT.V,      H => MENU_RECT.TOP_LEFT.H + 3 ) );
      LINE_TO( MENU_RECT.BOT_RIGHT );
      for J in 1 .. N loop
        STRBASE := HAUT_DE( J ) + MENU_LINE_HEIGHT - 4;      --| LA LIGNE DE BASE DU TEXTE
        if SEPARATION( ME, J ) then
          MOVE_TO( ( V => STRBASE - 5, H => MENU_RECT.TOP_LEFT.H ) );
          LINE( DV => 0, DH => MENU_RECT.BOT_RIGHT.H - MENU_RECT.TOP_LEFT.H );
        else
          declare
            S     : constant STRING := TEXTE( ME, J );       --| TOUT EST RECOPIE AVANT DE TRACER
            F     : constant STYLE  := EN_STYLE( INDICATEUR( ME, J, 3 ) );
            EQUIV : constant CHAR   := INDICATEUR( ME, J, 1 );
            MARK  : constant CHAR   := INDICATEUR( ME, J, 2 );
          begin
            MOVE_TO( ( V => STRBASE, H => MENU_RECT.TOP_LEFT.H + MARK_WIDTH ) );
            TEXT_FACE( F );
            DRAW_STRING( S );
            TEXT_FACE( SANS_STYLE );
            if MARK /= ASCII.NUL then
              MOVE_TO( ( V => STRBASE, H => MENU_RECT.TOP_LEFT.H + 3 ) );
              DRAW_CHAR( MARK );
            end if;
            if EQUIV /= ASCII.NUL then
              MOVE_TO( ( V => STRBASE, H => MENU_RECT.BOT_RIGHT.H - EQUIV_WIDTH ) );
              DRAW_CHAR( CMD ); DRAW_CHAR( EQUIV );
            end if;
          end;
          if not ENTIER or else not ME.all.all.E.ENABLED( J ) then  --| UNE LIGNE INACTIVE, OU TOUTES CELLES D'UN
            PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );        --| MENU INACTIF : GRISEE
            PAINT_RECT( ( ( V => HAUT_DE( J ),                    H => MENU_RECT.TOP_LEFT.H + 1 ),
                          ( V => HAUT_DE( J ) + MENU_LINE_HEIGHT, H => MENU_RECT.BOT_RIGHT.H - 2 ) ) );
            PEN_NORMAL;
          end if;
        end if;
      end loop;
    end;

  elsif A = OP_SELECT then
    declare
      NITEM : LINE_ID := 0;
    begin
      if PT_IN_RECT( PTTOUCHE, CADRE ) then                  --| LE POINTEUR DOIT ETRE DANS LE MENU (IL
        NITEM := LINE_ID( ( PTTOUCHE.V - CADRE.TOP_LEFT.V ) / MENU_LINE_HEIGHT + 1 );  --| SUFFISAIT QU'IL SOIT A LA HAUTEUR D'UNE LIGNE)
        if not CHOISISSABLE( ME, NITEM ) then NITEM := 0; end if;
      end if;
      if NITEM /= TOUCHEE then
        if TOUCHEE /= 0 then INVERSE( TOUCHEE ); end if;
        if NITEM /= 0 then INVERSE( NITEM ); end if;
        TOUCHEE := NITEM;
      end if;
    end;
  end if;
end STD_MENU_PROC;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CREE_MENU
function CREE_MENU ( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU is  --| UN MENU SANS LIGNES, ACTIF. LE TITRE EST
  E  : constant STRING( 1 .. ENTITLED'LENGTH ) := ENTITLED;  --| RAMENE A DES BORNES QUI PARTENT DE 1 (IL ETAIT
  L  : NATURAL := E'LENGTH;                                  --| ECRIT AVEC LES BORNES DE LA CHAINE RECUE) ET
  M  : MENU;                                                 --| COUPE A 255 CARACTERES
begin
  if L > 255 then L := 255; end if;
  M := MENU( MENS.NEW_HANDLE( L + 2 ) );
  M.all.all.E := ( ID        => NUMBER,
                   WIDTH     => 0,
                   HEIGHT    => 0,
                   ENABLED   => ( others => TRUE ),
                   MENU_PROC => STD_MENU_PROC'ADDRESS );
  M.all.all.T( 0 ) := CHAR'VAL( L );
  for K in 1 .. L loop M.all.all.T( K ) := E( K ); end loop;
  M.all.all.T( L + 1 ) := ASCII.NUL;
  return M;
end CREE_MENU;
```
