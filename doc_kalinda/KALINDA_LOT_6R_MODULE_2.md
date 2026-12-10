# KALINDA — Lot 6r : `kalinda-tool_utils-impl.adb` (2/2)

Suite de `KALINDA_LOT_6R_MODULE_1.md` : la fin de `src/impl_sys/kalinda-tool_utils-impl.adb` après le lot 6r.

Pour lire dans l'ordre : `OCTET_DU_BIT` et `POIDS_DU_BIT`, qui portent à elles deux ta décision sur la numérotation des bits (l'octet `N / 8`, le poids `2 ** ( N mod 8 )`) ; `BIT_TST`, `BIT_SET`, `BIT_CLR` ; les quatre opérations logiques, sur un tableau de 32 booléens posé sur le `LONG` ; `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `LONG_MUL`, par le calcul sur 64 bits ; `PLOT_ICON` (la copie de l'icône, l'icône purgée) ; `GET_IND_PATTERN` ; `SHIELD_CURSOR`, qui ramène son rectangle à l'écran et appelle `DRAW.HIDE_CURSOR_IN` ; `DELTA_POINT` ; `SLOPE_FROM_ANGLE` et `ANGLE_FROM_SLOPE`, qui lisent les deux tables du premier document ; l'élaboration, avec le test `INSTALLER_LES_IMPL`.

```ada
--|       BIT MANIPULATION
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION OCTET_DU_BIT
function OCTET_DU_BIT ( BYTE_PTR :PTR; BIT_NUM :LONG ) return A_OCTET is  --| L'OCTET QUI PORTE LE BIT : A L'ADRESSE BYTE_PTR + N / 8
begin
  return EN_OCTET( OFFSET_ADDRESS( BYTE_PTR, INT( BIT_NUM / 8 ) ) );
end OCTET_DU_BIT;

--|       FUNCTION POIDS_DU_BIT
function POIDS_DU_BIT ( BIT_NUM :LONG ) return UBYTE is      --| SON POIDS DANS CET OCTET : 2 ** ( N mod 8 ), LE BIT 0
begin                                                        --| ETANT LE BIT DE POIDS FAIBLE
  return 2 ** NATURAL( BIT_NUM mod 8 );
end POIDS_DU_BIT;

--|       FUNCTION BIT_TST
function BIT_TST ( BYTE_PTR :PTR; BIT_NUM :LONG ) return BOOLEAN is  --| LE BIT EST-IL A 1 ? (ELLE RENDAIT TOUJOURS VRAI.) UN
begin                                                        --| NUMERO NEGATIF REND FAUX
  if BIT_NUM < 0 then return FALSE; end if;
  return ( OCTET_DU_BIT( BYTE_PTR, BIT_NUM ).all / POIDS_DU_BIT( BIT_NUM ) ) mod 2 = 1;
end BIT_TST;

--|       PROCEDURE BIT_SET
procedure BIT_SET ( BYTE_PTR :PTR; BIT_NUM :LONG ) is        --| MET LE BIT A 1 (ELLE ETAIT VIDE). UN NUMERO NEGATIF NE
  O                         : A_OCTET;                       --| FAIT RIEN
begin
  if BIT_NUM < 0 or else BIT_TST( BYTE_PTR, BIT_NUM ) then return; end if;
  O := OCTET_DU_BIT( BYTE_PTR, BIT_NUM );
  O.all := O.all + POIDS_DU_BIT( BIT_NUM );
end BIT_SET;

--|       PROCEDURE BIT_CLR
procedure BIT_CLR ( BYTE_PTR :PTR; BIT_NUM :LONG ) is        --| MET LE BIT A 0 (ELLE ETAIT VIDE). UN NUMERO NEGATIF NE
  O                         : A_OCTET;                       --| FAIT RIEN
begin
  if BIT_NUM < 0 or else not BIT_TST( BYTE_PTR, BIT_NUM ) then return; end if;
  O := OCTET_DU_BIT( BYTE_PTR, BIT_NUM );
  O.all := O.all - POIDS_DU_BIT( BIT_NUM );
end BIT_CLR;

--|---------------------------------------------------------------------------------------------------------------------
--|       LOGICAL OPERATIONS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION BIT_AND
function BIT_AND ( VALUE1, VALUE2 :LONG ) return LONG is     --| LE ET DES 32 BITS (LES CINQ ROUTINES RENDAIENT 0)
begin
  return EN_LONG( EN_BITS( VALUE1 ) and EN_BITS( VALUE2 ) );
end BIT_AND;

--|       FUNCTION BIT_OR
function BIT_OR ( VALUE1, VALUE2 :LONG ) return LONG is      --| LEUR OU
begin
  return EN_LONG( EN_BITS( VALUE1 ) or EN_BITS( VALUE2 ) );
end BIT_OR;

--|       FUNCTION BIT_XOR
function BIT_XOR ( VALUE1, VALUE2 :LONG ) return LONG is     --| LEUR OU EXCLUSIF
begin
  return EN_LONG( EN_BITS( VALUE1 ) xor EN_BITS( VALUE2 ) );
end BIT_XOR;

--|       FUNCTION BIT_NOT
function BIT_NOT ( VALUE :LONG ) return LONG is              --| LES 32 BITS INVERSES
begin
  return EN_LONG( not EN_BITS( VALUE ) );
end BIT_NOT;

--|       FUNCTION BIT_SHIFT
function BIT_SHIFT ( VALUE :LONG; COUNT :SHORT ) return LONG is  --| LES 32 BITS DECALES VERS LES POIDS FORTS SI COUNT EST
  N                         : constant NATURAL            := ( abs INTEGER( COUNT ) ) mod 32;  --| POSITIF, VERS LES POIDS FAIBLES S'IL EST NEGATIF, DE
  U                         : constant LONG_LONG          := NON_SIGNE( VALUE );  --| abs COUNT mod 32 POSITIONS (INSIDE MACINTOSH) ; DES
begin                                                        --| ZEROS ENTRENT, LE SIGNE N'EST PAS PROPAGE. LE CALCUL
  if COUNT >= 0 then return SIGNE( U * 2 ** N ); end if;     --| EST FAIT SUR 64 BITS
  return SIGNE( U / 2 ** N );
end BIT_SHIFT;

--|---------------------------------------------------------------------------------------------------------------------
--|       OTHER OPERATIONS ON LONG INTEGERS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION HI_WORD
function HI_WORD ( X :LONG ) return SHORT is                 --| LES 16 BITS DE POIDS FORT DE LA VALEUR (ELLE RENDAIT 0)
begin
  return MOT( NON_SIGNE( X ) / DEUX_16 );
end HI_WORD;

--|       FUNCTION LO_WORD
function LO_WORD ( X :LONG ) return SHORT is                 --| SES 16 BITS DE POIDS FAIBLE
begin
  return MOT( NON_SIGNE( X ) );
end LO_WORD;

--|       PROCEDURE LONG_MUL
procedure LONG_MUL ( A, B :LONG; DEST :out INT_64_BIT ) is   --| LE PRODUIT SUR 64 BITS (ELLE RENDAIT 0) : HI_LONG EN
  P                         : constant LONG_LONG          := LONG_LONG( A ) * LONG_LONG( B );  --| PORTE LES 32 BITS DE POIDS FORT, AVEC LE SIGNE, ET
  BAS                       : constant LONG_LONG          := P mod DEUX_32;  --| LO_LONG LES 32 BITS DE POIDS FAIBLE
begin
  DEST := ( HI_LONG => LONG( ( P - BAS ) / DEUX_32 ), LO_LONG => SIGNE( BAS ) );
end LONG_MUL;

--|---------------------------------------------------------------------------------------------------------------------
--|       GRAPHIC UTILITIES
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE SCREEN_RES
procedure SCREEN_RES ( SCRN_H_RES, SCRN_V_RES :out SHORT ) is  --| LES POINTS PAR POUCE DE L'ECRAN
begin
  SCRN_H_RES := 72;
  SCRN_V_RES := 72;
end SCREEN_RES;

--|       FUNCTION GET_ICON
function GET_ICON ( ICON_ID :SHORT ) return ICON_HDL is      --| LA RESSOURCE 'ICON' ; NULLE SI ELLE MANQUE
begin
  return ICNS.TO_HDL( RESOURCES.GET_RESOURCE( ( 'I', 'C', 'O', 'N' ), ICON_ID ) );
end GET_ICON;

--|       PROCEDURE PLOT_ICON
procedure PLOT_ICON ( THE_RECT :RECT; THE_ICON :ICON_HDL ) is  --| TRACE L'ICONE DANS LE RECTANGLE DU PORT COURANT, LA OU
  PORT                      : constant GRAF_PORT          := GET_PORT;  --| SON MASQUE VAUT 1. UNE ICONE NULLE N'EST PAS TRACEE
  H                         : constant MEMORY.HDL         := ICNS.TO_HDL( THE_ICON );  --| (C'ETAIT CONSTRAINT_ERROR) ; UNE ICONE PURGEE EST RELUE
  COPIE                     : ICON;                          --| SI C'EST UNE RESSOURCE, SINON ELLE N'EST PAS TRACEE.
  PLAN                      : BIT_MAP;                       --| LE TRACE PART D'UNE COPIE DE L'ICONE ET DU PLAN DU
begin                                                        --| PORT : COPY_MASK RECEVAIT L'ADRESSE DES DONNEES DE DEUX
  if THE_ICON = null or PORT = null then return; end if;     --| BLOCS RELOGEABLES
  if H.all = NULL_ADDRESS then
    begin
      RESOURCES.LOAD_RESOURCE( H );
    exception
      when others => null;                                   --| CE N'EST PAS UNE RESSOURCE
    end;
    if H.all = NULL_ADDRESS then return; end if;
  end if;
  COPIE := THE_ICON.all.all.O;
  PLAN := PORT.all.all.O.PORT_BITS;
  COPY_MASK( SRC_BITS => ( COPIE.D'ADDRESS, COTE_ICONE / 8, CADRE_ICONE ), MSK_BITS => ( COPIE.MSK'ADDRESS, COTE_ICONE / 8, CADRE_ICONE ),
    DST_BITS => PLAN, SRC_RECT => CADRE_ICONE, MSK_RECT => CADRE_ICONE, DST_RECT => THE_RECT );
end PLOT_ICON;

--|       FUNCTION GET_PATTERN
function GET_PATTERN ( PAT_ID :SHORT ) return PAT_HDL is     --| LA RESSOURCE 'PAT ' ; NULLE SI ELLE MANQUE
begin
  return TO_PAT_HDL( RESOURCES.GET_RESOURCE( ( 'P', 'A', 'T', ' ' ), PAT_ID ) );
end GET_PATTERN;

--|       PROCEDURE GET_IND_PATTERN
procedure GET_IND_PATTERN ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT ) is  --| LE MOTIF INDEX (A PARTIR DE 1) DE LA LISTE 'PAT#' ; LE
  H                         : constant MEMORY.HDL         := RESOURCES.GET_RESOURCE( ( 'P', 'A', 'T', '#' ), PAT_LIST_ID );  --| MOTIF BLANC SI LA LISTE MANQUE OU SI L'INDICE EN SORT
begin                                                        --| (C'ETAIT CONSTRAINT_ERROR)
  THE_PATTERN := PAT_WHITE;
  if H = null or else H.all = NULL_ADDRESS then return; end if;
  if INDEX >= 1 and then INDEX <= EN_PAT_LIST( H.all ).all.NB_OF_PATS then
    THE_PATTERN := EN_PAT_LIST( H.all ).all.PATS( INDEX );
  end if;
end GET_IND_PATTERN;

--|       FUNCTION GET_CURSOR
function GET_CURSOR ( CURSOR_ID :SHORT ) return CURS_HDL is  --| LA RESSOURCE 'CURS' ; NULLE SI ELLE MANQUE
begin
  return TO_CURS_HDL( RESOURCES.GET_RESOURCE( ( 'C', 'U', 'R', 'S' ), CURSOR_ID ) );
end GET_CURSOR;

--|       PROCEDURE SHIELD_CURSOR
procedure SHIELD_CURSOR ( SHIELD_RECT :RECT; OFFSET_PT :POINT ) is  --| PROTEGE UN RECTANGLE DU CURSEUR (ShieldCursor ;
  function ECRAN ( X, DECALAGE :SHORT ) return SHORT is      --| ELLE ETAIT VIDE). LE RECTANGLE EST RAMENE A L'ECRAN EN
    V                         : LONG                        := LONG( X ) - LONG( DECALAGE );  --| LUI RETRANCHANT OFFSET_PT : ( 0, 0 ) S'IL EST DEJA EN
  begin                                                      --| COORDONNEES D'ECRAN, LE COIN DE PORT_BITS.BOUNDS S'IL
    if V > LONG( SHORT'LAST ) then V := LONG( SHORT'LAST ); end if;  --| EST EN COORDONNEES DU PORT (COMME LOCAL_TO_GLOBAL). LE
    if V < LONG( SHORT'FIRST ) then V := LONG( SHORT'FIRST ); end if;  --| CURSEUR DESCEND D'UN NIVEAU, COMME AVEC HIDE_CURSOR ; IL
    return SHORT( V );                                       --| N'EST EFFACE TOUT DE SUITE QUE S'IL TOUCHE LE
  end ECRAN;                                                 --| RECTANGLE, SINON AU PREMIER MOUVEMENT DE LA SOURIS.
begin                                                        --| SHOW_CURSOR LE REMONTE
  HIDE_CURSOR_IN( ( ( H => ECRAN( SHIELD_RECT.TOP_LEFT.H, OFFSET_PT.H ), V => ECRAN( SHIELD_RECT.TOP_LEFT.V, OFFSET_PT.V ) ),
    ( H => ECRAN( SHIELD_RECT.BOT_RIGHT.H, OFFSET_PT.H ), V => ECRAN( SHIELD_RECT.BOT_RIGHT.V, OFFSET_PT.V ) ) ) );
end SHIELD_CURSOR;

--|       FUNCTION GET_PICTURE
function GET_PICTURE ( PIC_ID :SHORT ) return PIC_HDL is     --| LA RESSOURCE 'PICT' ; NULLE SI ELLE MANQUE
begin
  return TO_PIC_HDL( RESOURCES.GET_RESOURCE( ( 'P', 'I', 'C', 'T' ), PIC_ID ) );
end GET_PICTURE;

--|---------------------------------------------------------------------------------------------------------------------
--|       MISCELLANEOUS UTILITIES
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION DELTA_POINT
function DELTA_POINT ( PTA, PTB :POINT ) return LONG is      --| PTA - PTB (ELLE RENDAIT 0) : LA DIFFERENCE DES V DANS
begin                                                        --| LES 16 BITS DE POIDS FORT, CELLE DES H DANS LES 16 BITS
  return SIGNE( ( ( LONG_LONG( PTA.V ) - LONG_LONG( PTB.V ) ) mod DEUX_16 ) * DEUX_16  --| DE POIDS FAIBLE, CHACUNE MODULO 65536 (C'EST L'IMAGE
    + ( LONG_LONG( PTA.H ) - LONG_LONG( PTB.H ) ) mod DEUX_16 );  --| D'UN POINT : H PUIS V, POIDS FAIBLE D'ABORD)
end DELTA_POINT;

--|       FUNCTION SLOPE_FROM_ANGLE
function SLOPE_FROM_ANGLE ( ANGLE :SHORT ) return FIXED is   --| LA PENTE DH / DV D'UNE DROITE D'ANGLE DONNE (ELLE
  A                         : constant SHORT              := ANGLE mod 180;  --| RENDAIT 0). L'ANGLE EST EN DEGRES, 0 EN HAUT, 90 A
begin                                                        --| DROITE, PRIS MODULO 180 ; V CROIT VERS LE BAS : LA
  if A = 0 then return 0; end if;                            --| PENTE EST L'OPPOSE DE LA TANGENTE, NEGATIVE DE 1 A 89
  if A < 90 then return FIXED( -TANGENTE( A ) ); end if;     --| DEGRES, POSITIVE DE 91 A 179. A 90 DEGRES ELLE EST
  if A = 90 then return FIXED'FIRST; end if;                 --| INFINIE : LE PLUS PETIT FIXE
  return FIXED( TANGENTE( 180 - A ) );
end SLOPE_FROM_ANGLE;

--|       FUNCTION ANGLE_FROM_SLOPE
function ANGLE_FROM_SLOPE ( SLOPE :FIXED ) return SHORT is   --| L'ANGLE, DE 1 A 180, D'UNE DROITE DE PENTE DONNEE (ELLE
  GRANDEUR                  : constant LONG_LONG          := abs LONG_LONG( SLOPE );  --| RENDAIT 0), AU DEGRE LE PLUS PROCHE : L'ECART A LA
  K                         : SHORT                       := 0;  --| VERTICALE EST LE NOMBRE DE DEMI-DEGRES DONT LA TANGENTE
begin                                                        --| NE DEPASSE PAS LA GRANDEUR DE LA PENTE. UNE PENTE NULLE
  while K < 90 and then GRANDEUR >= LONG_LONG( TANGENTE_DEMI( K ) ) loop  --| (OU A MOINS D'UN DEMI-DEGRE DE LA VERTICALE) REND 180,
    K := K + 1;                                              --| JAMAIS 0
  end loop;
  if K = 0 then return 180; end if;
  if SLOPE < 0 then return K; end if;
  return 180 - K;
end ANGLE_FROM_SLOPE;

--======================================================================================================================
begin
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_TOOL_UTILS ) := TOOL_UTILS_TOC'ADDRESS;
  end if;
--======================================================================================================================
end       IMPL;
```
