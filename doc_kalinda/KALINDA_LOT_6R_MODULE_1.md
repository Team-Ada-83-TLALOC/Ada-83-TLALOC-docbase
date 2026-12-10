# KALINDA — Lot 6r : `kalinda-tool_utils-impl.adb` (1/2)

Suite de `KALINDA_LOT_6R.md` (6r.4). `src/impl_sys/kalinda-tool_utils-impl.adb` tel qu'il est après le lot 6r, entier, en deux documents : ici l'en-tête, les déclarations, les règles du module, les tables des tangentes, la virgule fixe, les chaînes, `MUNGER`, `PACK_BITS` et `UNPACK_BITS` ; puis, dans `KALINDA_LOT_6R_MODULE_2.md`, les bits, les entiers longs, les icônes et les motifs, le curseur, les angles et l'élaboration. Il remplace celui de ton commit `2a032e6`. Les tabulations sont développées (10 colonnes) et les commentaires `--|` ramenés près du code pour la lecture ; le fichier lui-même est dans le patch.

Pour lire dans l'ordre : les règles (le commentaire « LOT 6R ») ; `NON_SIGNE`, `SIGNE` et `MOT`, qui passent des 32 bits d'un `LONG` à un calcul sur 64 bits et retour — toutes les routines de bits et d'entiers s'en servent ; `BORNE`, le seul endroit où un fixe est borné ; `FIX_RATIO`, `FIX_MUL`, `FIX_ROUND` ; les chaînes (`NEW_STRING`, `SET_STRING`, `GET_IND_STRING`), qui copient la chaîne reçue avant d'allouer ; `REMPLACE`, la seule à changer la taille d'une chaîne pour `MUNGER`, puis `MUNGER`, dont le commentaire de droite donne toute la règle ; `PACK_BITS` (deux tableaux posés sur les adresses reçues) et `UNPACK_BITS` (un octet à la fois, par `LIT` et `ECRIT`).

```ada
--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA;
use  KALINDA;

separate( KALINDA.TOOL_UTILS )
--======================================================================================================================
                    package body                            IMPL                          is

--======================================================================================================================
  use SYSTEM, TYPES, MEMORY, DRAW;

                                        -- FIXED POINT ARITHMETIC

  function  FIX_RATIO                   ( NUMER, DENOM :SHORT )                                     return FIXED;  --| (0)
  function  FIX_MUL                     ( A, B :FIXED )                                             return FIXED;  --| (1)
  function  FIX_ROUND                   ( X :FIXED )                                                return SHORT;  --| (2)

                                        -- STRING MANIPULATION

  function  NEW_STRING                  ( THE_STRING :STRING )                                      return STRING_HDL;  --| (3)
  procedure SET_STRING                  ( H :in out STRING_HDL; THE_STRING :STRING );  --| (4)
  function  GET_STRING                  ( STRING_ID :SHORT )                                        return STRING_HDL;  --| (5)
  procedure GET_IND_STRING              ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 );  --| (6)

                                        -- BYTE MANIPULATION

  function  MUNGER                      ( STR :STRING_HDL; START_POS :POSITIVE;  --| (7)
                                          STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;
                                          STR2 :STRING; S2 :POSITIVE; L2 :NATURAL )                 return NATURAL;
  procedure PACK_BITS                   ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );  --| (8)
  procedure UNPACK_BITS                 ( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT );  --| (9)

                                        -- BIT MANIPULATION

  function  BIT_TST                     ( BYTE_PTR :PTR; BIT_NUM :LONG )                            return BOOLEAN;  --| (10)
  procedure BIT_SET                     ( BYTE_PTR :PTR; BIT_NUM :LONG );  --| (11)
  procedure BIT_CLR                     ( BYTE_PTR :PTR; BIT_NUM :LONG );  --| (12)

                                        -- LOGICAL OPERATIONS

  function  BIT_AND                     ( VALUE1, VALUE2 :LONG )                                    return LONG;  --| (13)
  function  BIT_OR                      ( VALUE1, VALUE2 :LONG )                                    return LONG;  --| (14)
  function  BIT_XOR                     ( VALUE1, VALUE2 :LONG )                                    return LONG;  --| (15)
  function  BIT_NOT                     ( VALUE :LONG )                                             return LONG;  --| (16)
  function  BIT_SHIFT                   ( VALUE :LONG; COUNT :SHORT )                               return LONG;  --| (17)

                                        -- OTHER OPERATIONS ON LONG INTEGERS

  function  HI_WORD                     ( X :LONG )                                                 return SHORT;  --| (18)
  function  LO_WORD                     ( X :LONG )                                                 return SHORT;  --| (19)
  procedure LONG_MUL                    ( A, B :LONG; DEST :out INT_64_BIT );  --| (20)

                                        -- GRAPHIC UTILITIES

  procedure SCREEN_RES                  ( SCRN_H_RES, SCRN_V_RES :out SHORT );  --| (21)
  function  GET_ICON                    ( ICON_ID :SHORT )                                          return ICON_HDL;  --| (22)
  procedure PLOT_ICON                   ( THE_RECT :RECT; THE_ICON :ICON_HDL );  --| (23)
  function  GET_PATTERN                 ( PAT_ID :SHORT )                                           return PAT_HDL;  --| (24)
  procedure GET_IND_PATTERN             ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT );  --| (25)
  function  GET_CURSOR                  ( CURSOR_ID :SHORT )                                        return CURS_HDL;  --| (26)
  procedure SHIELD_CURSOR               ( SHIELD_RECT :RECT; OFFSET_PT :POINT );  --| (27)
  function  GET_PICTURE                 ( PIC_ID :SHORT )                                           return PIC_HDL;  --| (28)

                                        -- MISCELLANEOUS UTILITIES

  function  DELTA_POINT                 ( PTA, PTB :POINT )                                         return LONG;  --| (29)
  function  SLOPE_FROM_ANGLE            ( ANGLE :SHORT )                                            return FIXED;  --| (30)
  function  ANGLE_FROM_SLOPE            ( SLOPE :FIXED )                                            return SHORT;  --| (31)


  TOOL_UTILS_TOC              : constant DISPATCH.TOC ( 0..31 ) := (  --| TABLE DE SAUT
                              -- 0  A  7
                              FIX_RATIO'ADDRESS,            FIX_MUL'ADDRESS,
                              FIX_ROUND'ADDRESS,            NEW_STRING'ADDRESS,
                              SET_STRING'ADDRESS,           GET_STRING'ADDRESS,
                              GET_IND_STRING'ADDRESS,       MUNGER'ADDRESS,
                              -- 8  A  15
                              PACK_BITS'ADDRESS,            UNPACK_BITS'ADDRESS,
                              BIT_TST'ADDRESS,              BIT_SET'ADDRESS,
                              BIT_CLR'ADDRESS,              BIT_AND'ADDRESS,
                              BIT_OR'ADDRESS,               BIT_XOR'ADDRESS,
                              -- 16  A  23
                              BIT_NOT'ADDRESS,              BIT_SHIFT'ADDRESS,
                              HI_WORD'ADDRESS,              LO_WORD'ADDRESS,
                              LONG_MUL'ADDRESS,             SCREEN_RES'ADDRESS,
                              GET_ICON'ADDRESS,             PLOT_ICON'ADDRESS,
                              -- 24  A  31
                              GET_PATTERN'ADDRESS,          GET_IND_PATTERN'ADDRESS,
                              GET_CURSOR'ADDRESS,           SHIELD_CURSOR'ADDRESS,
                              GET_PICTURE'ADDRESS,          DELTA_POINT'ADDRESS,
                              SLOPE_FROM_ANGLE'ADDRESS,     ANGLE_FROM_SLOPE'ADDRESS
                              );



--|---------------------------------------------------------------------------------------------------------------------
--|       LOT 6R. LES REGLES DU MODULE (INSIDE MACINTOSH I-465, "THE TOOLBOX UTILITIES").
--|
--|       LA VIRGULE FIXE. UN FIXED EST UN ENTIER DE 32 BITS QUI VAUT 65536 FOIS LE NOMBRE. LES CALCULS PASSENT PAR LONG_LONG
--|       (64 BITS) : AUCUN RESULTAT INTERMEDIAIRE NE DEBORDE. LE QUOTIENT (FIX_RATIO) ET LE PRODUIT (FIX_MUL) SONT
--|       ARRONDIS AU PLUS PRES, LA DEMIE S'ELOIGNANT DE ZERO, ET BORNES A 16#7FFFFFFF# ET -2**31 ; FIX_ROUND ARRONDIT LA
--|       DEMIE VERS LE HAUT (4,5 DONNE 5, -3,5 DONNE -3).
--|
--|       LES BITS SONT NUMEROTES COMME DANS TAHX, PAS COMME SUR LE 68000 : LE BIT N D'UNE SUITE D'OCTETS EST LE BIT
--|       N mod 8 DE L'OCTET D'ADRESSE BYTE_PTR + N / 8, LE BIT 0 D'UN OCTET ETANT SON BIT DE POIDS FAIBLE. C'EST LE BIT
--|       DE POIDS 2**N D'UN ENTIER RANGE POIDS FAIBLE D'ABORD. LES OPERATIONS LOGIQUES ET LE DECALAGE PORTENT SUR LES 32
--|       BITS DE LA VALEUR, SANS EGARD A SON SIGNE NI A L'ORDRE DES OCTETS EN MEMOIRE.
--|
--|       UNE CHAINE EST UN BLOC RELOGEABLE : SA LONGUEUR EN ENTETE (E) ET SES CARACTERES DANS LA TABLE, A PARTIR DE
--|       L'INDICE 1 ; LA TABLE A LA TAILLE DE LA CHAINE. UNE CHAINE DONNEE EN ARGUMENT EST COPIEE AVANT TOUTE
--|       ALLOCATION : ELLE PEUT ETRE ELLE-MEME DANS UN BLOC RELOGEABLE, QUE L'ALLOCATION DEPLACE (SET_STRING ET MUNGER
--|       LISAIENT ALORS L'ANCIENNE PLACE DU BLOC). UNE CHAINE VIDE N'A PAS DE POIGNEE : NEW_STRING REND NUL.
--|
--|       UNE POIGNEE NULLE, UNE RESSOURCE ABSENTE, UN INDICE HORS D'UNE LISTE, UN NUMERO DE BIT NEGATIF, UNE TAILLE
--|       NEGATIVE NE FONT RIEN (C'ETAIT CONSTRAINT_ERROR OU UNE LECTURE HORS DU BLOC).
--|---------------------------------------------------------------------------------------------------------------------

DEUX_16                   : constant LONG_LONG          := 65536;
DEUX_31                   : constant LONG_LONG          := 2147483648;
DEUX_32                   : constant LONG_LONG          := 4294967296;
CADRE_ICONE               : constant RECT               := ( ( H => 0, V => 0 ), ( H => COTE_ICONE, V => COTE_ICONE ) );

type BITS_32 is array ( 0 .. 31 ) of BOOLEAN;                --| LES 32 BITS D'UN LONG, POUR LES OPERATIONS
pragma PACK( BITS_32 );                                      --| LOGIQUES
for BITS_32'SIZE use 32;
type A_OCTET is access UBYTE;                                --| UN OCTET A UNE ADRESSE
type A_PAT_LIST is access PAT_LIST;

type TANGENTES is array ( SHORT range 0 .. 89 ) of LONG;
TANGENTE                  : constant TANGENTES          := (  --| 65536 FOIS LA TANGENTE DE K DEGRES, ARRONDIE AU PLUS PRES
     0, 1144, 2289, 3435, 4583, 5734,
     6888, 8047, 9210, 10380, 11556, 12739,
     13930, 15130, 16340, 17560, 18792, 20036,
     21294, 22566, 23853, 25157, 26478, 27818,
     29179, 30560, 31964, 33392, 34846, 36327,
     37837, 39378, 40951, 42560, 44205, 45889,
     47615, 49385, 51202, 53070, 54991, 56970,
     59009, 61113, 63287, 65536, 67865, 70279,
     72785, 75391, 78103, 80930, 83882, 86969,
     90203, 93595, 97161, 100917, 104880, 109070,
     113512, 118230, 123255, 128622, 134369, 140542,
     147196, 154393, 162207, 170727, 180059, 190330,
     201699, 214359, 228551, 244584, 262851, 283868,
     308323, 337153, 371673, 413778, 466313, 533748,
     623533, 749080, 937208, 1250501, 1876705, 3754555 );
TANGENTE_DEMI             : constant TANGENTES          := (  --| 65536 FOIS LA TANGENTE DE K + 1/2 DEGRES : LA PENTE OU
                                                             --| ANGLE_FROM_SLOPE PASSE DU DEGRE K AU SUIVANT
     572, 1716, 2861, 4008, 5158, 6310,
     7467, 8628, 9794, 10967, 12146, 13333,
     14529, 15734, 16949, 18175, 19413, 20663,
     21928, 23208, 24503, 25815, 27146, 28496,
     29866, 31259, 32675, 34116, 35583, 37078,
     38604, 40161, 41751, 43377, 45042, 46746,
     48494, 50288, 52130, 54024, 55973, 57981,
     60053, 62191, 64402, 66690, 69061, 71520,
     74075, 76733, 79502, 82390, 85408, 88567,
     91878, 95355, 99014, 102871, 106945, 111258,
     115834, 120702, 125893, 131445, 137399, 143806,
     150722, 158218, 166373, 175284, 185068, 195866,
     207854, 221246, 236315, 253409, 272977, 295614,
     322120, 353601, 391628, 438512, 497795, 575202,
     680617, 832714, 1071504, 1501021, 2502719, 7509682 );

function EN_BITS is new UNCHECKED_CONVERSION( LONG, BITS_32 );
function EN_LONG is new UNCHECKED_CONVERSION( BITS_32, LONG );
function EN_OCTET is new UNCHECKED_CONVERSION( ADDRESS, A_OCTET );
function EN_PAT_LIST is new UNCHECKED_CONVERSION( PTR, A_PAT_LIST );
function TO_STRING_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, STRING_HDL );
function TO_PAT_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, PAT_HDL );
function TO_CURS_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, CURS_HDL );
function TO_PIC_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, PIC_HDL );

--|---------------------------------------------------------------------------------------------------------------------
--|       LES 32 BITS D'UN LONG, AVEC ET SANS SIGNE
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NON_SIGNE
function NON_SIGNE ( X :LONG ) return LONG_LONG is           --| LES 32 BITS DE X, LUS SANS SIGNE (0 .. 2**32 - 1)
begin
  return LONG_LONG( X ) mod DEUX_32;
end NON_SIGNE;

--|       FUNCTION SIGNE
function SIGNE ( U :LONG_LONG ) return LONG is               --| LES 32 BITS DE POIDS FAIBLE DE U, LUS AVEC SIGNE
  V                         : constant LONG_LONG          := U mod DEUX_32;
begin
  if V >= DEUX_31 then return LONG( V - DEUX_32 ); end if;
  return LONG( V );
end SIGNE;

--|       FUNCTION MOT
function MOT ( U :LONG_LONG ) return SHORT is                --| LES 16 BITS DE POIDS FAIBLE DE U, LUS AVEC SIGNE
  V                         : constant LONG_LONG          := U mod DEUX_16;
begin
  if V >= DEUX_16 / 2 then return SHORT( V - DEUX_16 ); end if;
  return SHORT( V );
end MOT;

--|---------------------------------------------------------------------------------------------------------------------
--|       FIXED POINT ARITHMETIC
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION BORNE
function BORNE ( GRANDEUR :LONG_LONG; NEGATIF :BOOLEAN ) return FIXED is  --| LE FIXE DE CETTE GRANDEUR ET DE CE SIGNE, BORNE AU
begin                                                        --| PLUS GRAND (16#7FFFFFFF#) OU AU PLUS PETIT (-2**31)
  if NEGATIF then
    if GRANDEUR >= DEUX_31 then return FIXED'FIRST; end if;
    return FIXED( -GRANDEUR );
  end if;
  if GRANDEUR >= DEUX_31 then return FIXED'LAST; end if;
  return FIXED( GRANDEUR );
end BORNE;

--|       FUNCTION FIX_RATIO
function FIX_RATIO ( NUMER, DENOM :SHORT ) return FIXED is   --| NUMER / DENOM EN VIRGULE FIXE, ARRONDI AU PLUS PRES
  N                         : constant LONG_LONG          := abs LONG_LONG( NUMER );  --| (IL ETAIT TRONQUE), LA DEMIE S'ELOIGNANT DE ZERO. LES
  D                         : constant LONG_LONG          := abs LONG_LONG( DENOM );  --| GRANDEURS SONT PRISES SUR 64 BITS (L'OPPOSE DE -32768
begin                                                        --| LEVAIT CONSTRAINT_ERROR). UN DENOMINATEUR NUL REND LE
  if DENOM = 0 then                                          --| PLUS GRAND FIXE, DU SIGNE DU NUMERATEUR ; -32768 / -1
    if NUMER < 0 then return -FIXED'LAST; end if;            --| EST BORNE AU PLUS GRAND FIXE
    return FIXED'LAST;
  end if;
  return BORNE( ( 2 * N * DEUX_16 + D ) / ( 2 * D ), ( NUMER < 0 ) /= ( DENOM < 0 ) );
end FIX_RATIO;

--|       FUNCTION FIX_MUL
function FIX_MUL ( A, B :FIXED ) return FIXED is             --| A * B EN VIRGULE FIXE : LE PRODUIT SUR 64 BITS, DIVISE
  P                         : constant LONG_LONG          := LONG_LONG( A ) * LONG_LONG( B );  --| PAR 65536, ARRONDI AU PLUS PRES (LA DEMIE S'ELOIGNANT DE
begin                                                        --| ZERO) ET BORNE (LES PRODUITS PARTIELS SUR 32 BITS
  return BORNE( ( abs P + DEUX_16 / 2 ) / DEUX_16, P < 0 );  --| LEVAIENT CONSTRAINT_ERROR POUR DES OPERANDES ORDINAIRES)
end FIX_MUL;

--|       FUNCTION FIX_ROUND
function FIX_ROUND ( X :FIXED ) return SHORT is              --| L'ENTIER LE PLUS PROCHE, LA DEMIE VERS LE HAUT : 0,5
  Y                         : constant LONG_LONG          := LONG_LONG( X ) + DEUX_16 / 2;  --| DONNE 1 (C'ETAIT 0), -3,5 DONNE -3. C'EST LA PARTIE
  Q                         : LONG_LONG;                     --| ENTIERE, VERS LE BAS, DE X + 1/2 ; ELLE EST BORNEE A
begin                                                        --| 32767 (LES FIXES AU-DELA DE 32767,5)
  if Y >= 0 then Q := Y / DEUX_16; else Q := -( ( DEUX_16 - 1 - Y ) / DEUX_16 ); end if;
  if Q > LONG_LONG( SHORT'LAST ) then Q := LONG_LONG( SHORT'LAST ); end if;
  return SHORT( Q );
end FIX_ROUND;

--|---------------------------------------------------------------------------------------------------------------------
--|       STRING MANIPULATION
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NEW_STRING
function NEW_STRING ( THE_STRING :STRING ) return STRING_HDL is  --| UNE POIGNEE NEUVE POUR LA CHAINE ; NULLE POUR UNE
  COPIE                     : constant STRING( 1 .. THE_STRING'LENGTH ) := THE_STRING;  --| CHAINE VIDE (WINDOWS ET CONTROLS EN DEPENDENT : UN TITRE
  H                         : STRING_HDL;                    --| VIDE A UNE POIGNEE NULLE). LA CHAINE EST COPIEE AVANT
begin                                                        --| L'ALLOCATION, QUI PEUT DEPLACER LE BLOC OU ELLE EST
  if COPIE'LENGTH = 0 then return null; end if;
  H := STRS.NEW_HANDLE( COPIE'LENGTH );
  H.all.all.E := COPIE'LENGTH;
  H.all.all.T( 1 .. COPIE'LENGTH ) := STRS.TABLE_ELEMENTS( COPIE );
  return H;
end NEW_STRING;

--|       PROCEDURE SET_STRING
procedure SET_STRING ( H :in out STRING_HDL; THE_STRING :STRING ) is  --| LA CHAINE DE LA POIGNEE DEVIENT THE_STRING, ECRITE A
  COPIE                     : constant STRING( 1 .. THE_STRING'LENGTH ) := THE_STRING;  --| PARTIR DE L'INDICE 1 (ELLE L'ETAIT AUX INDICES DE LA
begin                                                        --| CHAINE RECUE : UNE TRANCHE LEVAIT CONSTRAINT_ERROR). UNE
  if H = null then                                           --| POIGNEE NULLE EST CREEE, SAUF POUR UNE CHAINE VIDE (ELLE
    if COPIE'LENGTH = 0 then return; end if;                 --| RESTE NULLE, COMME AVEC NEW_STRING) ; UNE POIGNEE QUI
    H := STRS.NEW_HANDLE( COPIE'LENGTH );                    --| EXISTE EST GARDEE, MEME POUR UNE CHAINE VIDE
  else
    STRS.SET_HANDLE_SIZE( H, COPIE'LENGTH );
  end if;
  H.all.all.E := COPIE'LENGTH;
  H.all.all.T( 1 .. COPIE'LENGTH ) := STRS.TABLE_ELEMENTS( COPIE );
end SET_STRING;

--|       FUNCTION GET_STRING
function GET_STRING ( STRING_ID :SHORT ) return STRING_HDL is  --| LA RESSOURCE 'STR ' ; NULLE SI ELLE MANQUE
begin
  return TO_STRING_HDL( RESOURCES.GET_RESOURCE( ( 'S', 'T', 'R', ' ' ), STRING_ID ) );
end GET_STRING;

--|       PROCEDURE GET_IND_STRING
procedure GET_IND_STRING ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 ) is  --| LA CHAINE INDEX (A PARTIR DE 1) DE LA LISTE 'STR#' :
  H                         : constant STRING_HDL         := TO_STRING_HDL( RESOURCES.GET_RESOURCE( ( 'S', 'T', 'R', '#' ), STR_LIST_ID ) );  --| DES CHAINES A LA SUITE, CHACUNE PRECEDEE DE SA
  FIN, L                    : NATURAL;                       --| LONGUEUR. ELLE EST VIDE SI LA LISTE MANQUE OU SI
  LIEU                      : NATURAL                     := 1;  --| L'INDICE EN SORT (LA POIGNEE NULLE ETAIT DEREFERENCEE,
begin                                                        --| ET LA LECTURE CONTINUAIT AU-DELA DE LA LISTE) ; UNE
  THE_STR.LEN := 0;                                          --| CHAINE QUE LA FIN DE LA LISTE COUPE EST RENDUE COUPEE
  if H = null or INDEX < 1 then return; end if;
  FIN := H.all.all.E;
  if FIN > STRS.GET_HANDLE_SIZE( H ) then FIN := STRS.GET_HANDLE_SIZE( H ); end if;
  for N in 2 .. INDEX loop                                   --| PASSER LES INDEX - 1 PREMIERES
    if LIEU > FIN then return; end if;
    LIEU := LIEU + CHAR'POS( H.all.all.T( LIEU ) ) + 1;
  end loop;
  if LIEU > FIN then return; end if;
  L := CHAR'POS( H.all.all.T( LIEU ) );
  if LIEU + L > FIN then L := FIN - LIEU; end if;
  THE_STR.LEN := UBYTE( L );
  THE_STR.S( 1 .. L ) := STRING( H.all.all.T( LIEU + 1 .. LIEU + L ) );
end GET_IND_STRING;

--|---------------------------------------------------------------------------------------------------------------------
--|       BYTE MANIPULATION
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE REMPLACE
procedure REMPLACE ( H :STRING_HDL; LH :NATURAL; LIEU :POSITIVE; N :NATURAL; PAR :STRING ) is  --| DANS LA CHAINE DE H, LONGUE DE LH, LES N CARACTERES A
  P                         : constant STRING( 1 .. PAR'LENGTH ) := PAR;  --| PARTIR DE LIEU SONT REMPLACES PAR LA CHAINE PAR, COPIEE
  NEUVE                     : constant NATURAL            := LH - N + PAR'LENGTH;  --| AVANT LE CHANGEMENT DE TAILLE (ELLE PEUT ETRE DANS UN
begin                                                        --| BLOC QUI BOUGE). LA SUITE EST DECALEE, LA TABLE PREND LA
  if NEUVE > STRS.GET_HANDLE_SIZE( H ) then STRS.SET_HANDLE_SIZE( H, NEUVE ); end if;  --| NOUVELLE LONGUEUR : AGRANDIE AVANT LE DECALAGE,
  if P'LENGTH /= N then                                      --| RACCOURCIE APRES
    H.all.all.T( LIEU + P'LENGTH .. NEUVE ) := H.all.all.T( LIEU + N .. LH );
  end if;
  H.all.all.T( LIEU .. LIEU + P'LENGTH - 1 ) := STRS.TABLE_ELEMENTS( P );
  if NEUVE /= STRS.GET_HANDLE_SIZE( H ) then STRS.SET_HANDLE_SIZE( H, NEUVE ); end if;
  H.all.all.E := NEUVE;
end REMPLACE;

--|       FUNCTION MUNGER
function MUNGER ( STR :STRING_HDL; START_POS :POSITIVE;      --| CHERCHE, REMPLACE, INSERE OU SUPPRIME DANS LA CHAINE DE
      STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;               --| STR, A PARTIR DE LA POSITION START_POS (LA PREMIERE EST
      STR2 :STRING; S2 :POSITIVE; L2 :NATURAL ) return NATURAL is  --| 1). UNE CHAINE VIDE TIENT LIEU DU POINTEUR NUL DU
  CIBLE                     : constant BOOLEAN            := STR1'LENGTH > 0 and L1 > 0;  --| MACINTOSH.
  LH                        : NATURAL;                       --| - AVEC UNE CIBLE, STR1( S1 .. S1 + L1 - 1 ) (STR1 NON
  LIEU                      : NATURAL                     := 0;  --| VIDE ET L1 > 0) : SA PREMIERE PLACE A PARTIR DE START_POS
  N                         : NATURAL;                       --| EST CHERCHEE ; ABSENTE, MUNGER REND 0. SI STR2 EST VIDE,
  EGALES                    : BOOLEAN;                       --| C'EST UNE SIMPLE RECHERCHE : MUNGER REND CETTE PLACE.
begin                                                        --| SINON LA CIBLE EST REMPLACEE PAR STR2( S2 .. S2 + L2 - 1 )
  if STR = null then return 0; end if;                       --| (L2 = 0 : SUPPRIMEE).
  LH := STR.all.all.E;                                       --| - SANS CIBLE : LA SECTION DE L1 CARACTERES A PARTIR DE
  if LH > STRS.GET_HANDLE_SIZE( STR ) then LH := STRS.GET_HANDLE_SIZE( STR ); end if;  --| START_POS (L1 < 0 : JUSQU'A LA FIN ; L1 = 0 : RIEN, C'EST
  if START_POS > LH + 1 then return 0; end if;               --| UNE INSERTION) EST REMPLACEE DE MEME ; UNE SECTION QUI
  if CIBLE then                                              --| DEPASSE LA FIN EST COUPEE A LA FIN.
    if S1 < STR1'FIRST or else L1 > STR1'LAST - S1 + 1 then return 0; end if;  --| MUNGER REND LA POSITION QUI SUIT LE REMPLACEMENT. IL NE
    for I in START_POS .. LH - L1 + 1 loop                   --| FAIT RIEN ET REND 0 POUR UNE POIGNEE NULLE, UNE POSITION
      EGALES := TRUE;                                        --| AU-DELA DE LA FIN PLUS UN, UNE TRANCHE QUI SORT DE SA
      for K in 0 .. L1 - 1 loop                              --| CHAINE.
        if STR.all.all.T( I + K ) /= STR1( S1 + K ) then EGALES := FALSE; exit; end if;  --| (LE MODELE VIDE ETAIT JUGE SUR STR1 SEUL, ET L1 = 0
      end loop;                                              --| AVEC UNE CIBLE LEVAIT CONSTRAINT_ERROR ; LA COMPARAISON
      if EGALES then LIEU := I; exit; end if;                --| LISAIT AU-DELA DE LA FIN ; AUCUNE BORNE N'ETAIT
    end loop;                                                --| CONTROLEE ; LA SIMPLE RECHERCHE, L2 < 0, NE POUVAIT PAS
    if LIEU = 0 then return 0; end if;                       --| ETRE DEMANDEE)
    if STR2'LENGTH = 0 then return LIEU; end if;
    N := L1;
  else
    LIEU := START_POS;
    if L1 < 0 or else L1 > LH - START_POS + 1 then N := LH - START_POS + 1; else N := L1; end if;
  end if;
  if L2 > 0 and then ( S2 < STR2'FIRST or else L2 > STR2'LAST - S2 + 1 ) then return 0; end if;
  REMPLACE( STR, LH, LIEU, N, STR2( S2 .. S2 + L2 - 1 ) );
  return LIEU + L2;
end MUNGER;

--|       PROCEDURE PACK_BITS
procedure PACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is  --| COMPACTE SRC_BYTES OCTETS (PackBits). UNE SUITE DE 3 A
begin                                                        --| 128 OCTETS EGAUX DEVIENT DEUX OCTETS : 257 MOINS LEUR
  if SRC_BYTES <= 0 then return; end if;                     --| NOMBRE, PUIS L'OCTET ; LES AUTRES SONT RECOPIES PAR
  declare                                                    --| PAQUETS DE 1 A 128, CHACUN PRECEDE DE SON NOMBRE MOINS
    N                         : constant NATURAL            := NATURAL( SRC_BYTES );  --| UN. AU PIRE, N + ( N + 127 ) / 128 OCTETS. LES DEUX
    A_SOURCE                  : constant ADDRESS            := SRC_PTR;  --| POINTEURS SONT AVANCES DE CE QUI A ETE LU ET ECRIT (LA
    A_PAQUET                  : constant ADDRESS            := DST_PTR;  --| ROUTINE NE FAISAIT QU'ECHANGER SES POINTEURS). UNE
    S                         : UBYTE_ARRAY( 1 .. N );       --| TAILLE NULLE OU NEGATIVE NE FAIT RIEN
    for S use at A_SOURCE;
    D                         : UBYTE_ARRAY( 1 .. N + ( N + 127 ) / 128 );
    for D use at A_PAQUET;
    I                         : NATURAL                     := 1;  --| LE PREMIER OCTET A COMPACTER
    J                         : NATURAL                     := 0;  --| LE DERNIER OCTET ECRIT
    K                         : NATURAL;
  begin
    while I <= N loop
      K := I;                                                --| LA SUITE D'OCTETS EGAUX QUI COMMENCE EN I
      while K < N and then K - I < 127 and then S( K + 1 ) = S( I ) loop K := K + 1; end loop;
      if K - I >= 2 then
        D( J + 1 ) := UBYTE( 256 - ( K - I ) );
        D( J + 2 ) := S( I );
        J := J + 2;
      else
        K := I;                                              --| DES OCTETS TELS QUELS, JUSQU'A UNE SUITE DE TROIS
        loop
          exit when K = N or else K - I = 127;
          exit when K + 3 <= N and then S( K + 1 ) = S( K + 2 ) and then S( K + 2 ) = S( K + 3 );
          K := K + 1;
        end loop;
        D( J + 1 ) := UBYTE( K - I );
        D( J + 2 .. J + 2 + K - I ) := S( I .. K );
        J := J + 2 + K - I;
      end if;
      I := K + 1;
    end loop;
    SRC_PTR := OFFSET_ADDRESS( SRC_PTR, INT( N ) );
    DST_PTR := OFFSET_ADDRESS( DST_PTR, INT( J ) );
  end;
end PACK_BITS;

--|       PROCEDURE UNPACK_BITS
procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT ) is  --| REND DST_BYTES OCTETS A PARTIR D'UNE SUITE COMPACTEE
  RESTE                     : INTEGER                     := INTEGER( DST_BYTES );  --| PAR PACK_BITS (UnpackBits : LE TROISIEME PARAMETRE EST
  TETE, K                   : INTEGER;                       --| LA TAILLE DECOMPACTEE). UN OCTET DE TETE T < 128 : LES
  B                         : UBYTE;                         --| T + 1 OCTETS SUIVANTS TELS QUELS ; T > 128 : L'OCTET
  procedure LIT ( O :out UBYTE ) is                          --| SUIVANT 257 - T FOIS ; 128 : RIEN. LA LECTURE S'ARRETE
  begin                                                      --| DES QUE DST_BYTES OCTETS SONT RENDUS, MEME AU MILIEU
    O := EN_OCTET( SRC_PTR ).all;                            --| D'UN PAQUET ; LES DEUX POINTEURS SONT AVANCES DE CE QUI A
    SRC_PTR := OFFSET_ADDRESS( SRC_PTR, 1 );                 --| ETE LU ET ECRIT (LA ROUTINE ETAIT VIDE)
  end LIT;
  procedure ECRIT ( O :UBYTE ) is
  begin
    EN_OCTET( DST_PTR ).all := O;
    DST_PTR := OFFSET_ADDRESS( DST_PTR, 1 );
  end ECRIT;
begin
  while RESTE > 0 loop
    LIT( B );
    TETE := INTEGER( B );
    if TETE < 128 then
      K := TETE + 1;
      if K > RESTE then K := RESTE; end if;
      for I in 1 .. K loop LIT( B ); ECRIT( B ); end loop;
      RESTE := RESTE - K;
    elsif TETE > 128 then
      K := 257 - TETE;
      if K > RESTE then K := RESTE; end if;
      LIT( B );
      for I in 1 .. K loop ECRIT( B ); end loop;
      RESTE := RESTE - K;
    end if;
  end loop;
end UNPACK_BITS;
```

La suite est dans `KALINDA_LOT_6R_MODULE_2.md`.
