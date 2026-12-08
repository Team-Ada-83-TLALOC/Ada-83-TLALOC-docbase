# KALINDA — Lot 6l, le module `FONTS`

`src/impl_sys/kalinda-fonts-impl.adb` en entier, tel qu'il est après le lot 6l. Le module est récrit : ce qui change est dit dans `KALINDA_LOT_6L.md` (6l.1 et 6l.4), et l'en-tête du fichier dit ce que faisait l'ancien. Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier ils sont en colonne 121, et les retraits sont des tabulations de 10.

Pour lire dans l'ordre : `FM_SWAP_FONT` (le cache, puis le style), `TROUVE` et `PROCHE` (le choix), `PRETE` et `VALIDE` (la police rendue), puis les noms (`GET_FONT_NAME`, `GET_F_NUM`), `REAL_FONT` et `SET_FONT_LOCK`.

```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        KALINDA.FONTS.IMPL            LE GESTIONNAIRE DES POLICES (INSIDE MACINTOSH I-215, "THE FONT MANAGER")
--
--        LOT 6L (REVUE ; LE MODULE EST RECRIT, FM_SWAP_FONT GARDE LE CALCUL DU STYLE DU LOT 6F) :
--          - UNE POLICE EST UNE RESSOURCE 'FONT' D'ID FAMILLE * 128 + TAILLE (FAMILLE 0 .. 255, TAILLE 1 .. 127),
--            CHERCHEE COMME GET_RESOURCE, DU FICHIER DE RESSOURCES COURANT DU PROGRAMME VERS LA "ROM". LA "ROM" A
--            CHICAGO 12 (0), GENEVA 9 (3) ET MONACO 9 (4). UNE RESSOURCE 'FONT' DE TAILLE 0 (ID FAMILLE * 128) DIT LE NOM
--            DE SA FAMILLE (SON NOM DE RESSOURCE) ;
--          - LA FAMILLE 1 EST LA POLICE D'APPLICATION, GENEVA (3) ; UNE TAILLE NULLE OU NEGATIVE EST CELLE DU SYSTEME
--            (12), UNE TAILLE AU-DELA DE 127 EST 127 ;
--          - LE CHOIX (FM_SWAP_FONT) : LA TAILLE EXACTE, SINON LA PLUS PROCHE DE LA FAMILLE (LA PLUS PETITE A DISTANCE
--            EGALE), SINON GENEVA DE LA TAILLE LA PLUS PROCHE (REGLE DU MACINTOSH ; LE LOT 6F DONNAIT CHICAGO 12), SINON
--            CHICAGO 12. PAS DE MISE A L'ECHELLE. LES TAILLES D'UNE FAMILLE SONT RELEVEES PAR COUNT_RESOURCES ET
--            GET_IND_RESOURCE (ON LES ESSAYAIT UNE A UNE, JUSQU'A 253 GET_RESOURCE) ;
--          - UNE POLICE N'EST PRISE QUE SI ELLE EST BIEN FORMEE (VALIDE : CE QUE DRAW LIT DOIT TENIR DANS LE BLOC), ET
--            ELLE EST RENDUE CHARGEE (UNE POLICE PURGEE EST RELUE DANS SA POIGNEE). DRAW NE LA LIT QUE PENDANT LA
--            COMPOSITION DU TEXTE, QUI N'ALLOUE PAS DANS LES ZONES : ELLE NE PEUT NI BOUGER NI ETRE PURGEE ENTRE-TEMPS ;
--          - LE CACHE GARDE LE CHOIX POUR UN PROGRAMME (SA TACHE), UNE FAMILLE ET UNE TAILLE, TANT QUE LES RESSOURCES
--            N'ONT PAS CHANGE (GLOBALES.VERSION_RESSOURCES, QUE RESOURCES AUGMENTE A CHAQUE OUVERTURE, FERMETURE, CHOIX
--            DU FICHIER COURANT, AJOUT, RETRAIT, CHANGEMENT D'ID, LIBERATION, DETACHEMENT). IL ETAIT COMMUN A TOUS LES
--            PROGRAMMES ET JAMAIS INVALIDE : LA POLICE D'UN FICHIER FERME Y RESTAIT, POIGNEE DETRUITE, ET SERVAIT AUX
--            AUTRES PROGRAMMES ;
--          - LES NOMS SONT CEUX DES POLICES (Chicago, Geneva, New York, Monaco, Times, Courier ; LES NUMEROS 5 ET 6 DE
--            TIMES ET COURIER SONT GARDES), OU CELUI DE LA RESSOURCE DE TAILLE 0 DE LA FAMILLE, QUI PASSE AVANT ;
--            GET_FONT_NAME REMPLIT LE TAMPON DE L'APPELANT, COMPLETE A BLANC OU COUPE (IL LEVAIT CONSTRAINT_ERROR SAUF
--            POUR UN TAMPON DE LA LONGUEUR EXACTE) ; GET_F_NUM COMPARE SANS LA CASSE NI LES BLANCS DE FIN, ET REND -1
--            POUR UN NOM INCONNU ;
--          - REAL_FONT DIT SI LA TAILLE EXACTE EXISTE (ELLE REPONDAIT TOUJOURS OUI) ; SET_FONT_LOCK REND LA DERNIERE
--            POLICE CHOISIE PAR LE PROGRAMME NON PURGEABLE, OU PURGEABLE SI SA RESSOURCE L'EST ET N'EST PAS MODIFIEE
--            (ELLE NE FAISAIT RIEN) ; UNE POLICE DE LA "ROM" N'EST JAMAIS TOUCHEE.

with UNCHECKED_CONVERSION;
with GLOBALES;
--======================================================================================================================

separate( KALINDA.FONTS )

                              package body                            IMPL                          is

--======================================================================================================================

  use SYSTEM, TYPES, DRAW;

  procedure GET_FONT_NAME       ( FONT_NUM :SHORT; THE_NAME :out STRING );  --| (0)
  procedure GET_F_NUM           ( FONT_NAME :STRING; THE_NUM :out SHORT );  --| (1)
  function  REAL_FONT           ( FONT_NUM :SHORT; SIZE :SHORT )                return BOOLEAN;  --| (2)
  procedure SET_FONT_LOCK       ( LOCK_FLAG :BOOLEAN );      --| (3)
  function  FM_SWAP_FONT        ( IN_REC :FM_INPUT )                            return FM_OUT_PTR;  --| (4)

  FONTS_TOC                     : constant DISPATCH.TOC ( 0..4 ) := (  --| TABLE DE SAUT
                                  GET_FONT_NAME'ADDRESS,      GET_F_NUM'ADDRESS,
                                  REAL_FONT'ADDRESS,          SET_FONT_LOCK'ADDRESS,
                                  FM_SWAP_FONT'ADDRESS
                                  );

  function  TO_FM_OUT_PTR       is new UNCHECKED_CONVERSION( ADDRESS, FM_OUT_PTR );
  function  EN_POLICE           is new UNCHECKED_CONVERSION( MEMORY.HDL, FONT_HDL );
  function  EN_POIGNEE          is new UNCHECKED_CONVERSION( FONT_HDL, MEMORY.HDL );

  FONT_T                        : constant RES_TYPE           := ( 'F', 'O', 'N', 'T' );
  SYSTEME                       : constant SHORT              := 0;  --| CHICAGO
  APPLICATION                   : constant SHORT              := 3;  --| GENEVA, LA POLICE D'APPLICATION
  TAILLE_SYSTEME                : constant SHORT              := 12;

  type NOM_DE_FAMILLE           is record
                                    LONGUEUR                  : NATURAL;
                                    TEXTE                     : STRING( 1 .. 8 );
                                  end record;
  NOMS                          : constant array ( SHORT range 0 .. 6 ) of NOM_DE_FAMILLE := (  --| LES NUMEROS DE STANDARD_FONT
                                  ( 7, "Chicago " ), ( 6, "Geneva  " ), ( 8, "New York" ), ( 6, "Geneva  " ),
                                  ( 6, "Monaco  " ), ( 5, "Times   " ), ( 7, "Courier " ) );

  MAX_BUF_FNT                   : constant                    := 16;  --| CHOIX GARDES
  type FMO_IDX                  is range 0 .. MAX_BUF_FNT;   --| 0 : AUCUNE PAGE
  subtype FMO_NB                is FMO_IDX range 1 .. FMO_IDX'LAST;
  type FM_BUFF_REC              is record                    --| UNE PAGE DU CACHE
                                    NEXT                      : FMO_IDX;  --| LA SUIVANTE, PLUS ANCIENNE (OU LIBRE)
                                    TACHE                     : NOYAU.TSK;  --| LE PROGRAMME QUI A DEMANDE
                                    FAMILY                    : SHORT;  --| LA DEMANDE
                                    SIZE                      : SHORT;
                                    VERSION                   : NATURAL;  --| GLOBALES.VERSION_RESSOURCES AU CHOIX
                                    BLK                       : FM_OUTPUT;  --| CE QUI EST RENDU
                                  end record;
  FMO                           : array ( FMO_NB ) of FM_BUFF_REC;
  FREE_FMO                      : FMO_IDX                     := 0;  --| LA PREMIERE PAGE LIBRE
  FIRST_FMO                     : FMO_IDX                     := 0;  --| LA PLUS RECEMMENT UTILISEE (N'ETAIT PAS
                                                             --| INITIALISEE)
  type DERNIERE_POLICE          is record                    --| LA DERNIERE POLICE CHOISIE PAR CHAQUE
                                    TACHE                     : NOYAU.TSK               := NOYAU.NO_TSK;  --| PROGRAMME (SET_FONT_LOCK) ; UNE PLACE PAR
                                    H                         : MEMORY.HDL              := null;  --| TACHE POSSIBLE (MAX_TSK + 1 = 32, CACHE
                                  end record;                --| DANS LA PARTIE PRIVEE DU NOYAU)
  DERNIERES                     : array ( 0 .. 31 ) of DERNIERE_POLICE;

--|#####################################################################################################################
                                        --        OUTILS INTERNES
--______________________________________________________________________________________________________________________
          function            PLACE_DE            ( T :NOYAU.TSK ) return NATURAL is  --| LA PLACE DE T DANS DERNIERES : LA SIENNE,
  LIBRE                         : NATURAL                     := 0;  --| SINON UNE LIBRE, SINON LA PREMIERE
begin
  for K in DERNIERES'RANGE loop
    if NOYAU."="( DERNIERES( K ).TACHE, T ) then
      return K;
    end if;
    if NOYAU."="( DERNIERES( K ).TACHE, NOYAU.NO_TSK ) and LIBRE = 0 then
      LIBRE := K;
    end if;
  end loop;
  return LIBRE;
end       PLACE_DE;
--______________________________________________________________________________________________________________________
          function            MAJ                 ( C :CHARACTER ) return CHARACTER is
begin
  if C in 'a' .. 'z' then
    return CHARACTER'VAL( CHARACTER'POS( C ) - 32 );
  end if;
  return C;
end       MAJ;
--______________________________________________________________________________________________________________________
          function            SANS_BLANCS         ( S :STRING ) return NATURAL is  --| LA LONGUEUR DE S SANS SES BLANCS DE FIN
  L                             : NATURAL                     := S'LENGTH;
begin
  while L > 0 and then S( S'FIRST + L - 1 ) = ' ' loop
    L := L - 1;
  end loop;
  return L;
end       SANS_BLANCS;
--______________________________________________________________________________________________________________________
          function            MEMES               ( A, B :STRING ) return BOOLEAN is  --| DEUX NOMS, A LA CASSE PRES
begin
  if A'LENGTH /= B'LENGTH then
    return FALSE;
  end if;
  for I in A'RANGE loop
    if MAJ( A( I ) ) /= MAJ( B( B'FIRST + ( I - A'FIRST ) ) ) then
      return FALSE;
    end if;
  end loop;
  return TRUE;
end       MEMES;
--______________________________________________________________________________________________________________________
          procedure           REMPLIT             ( DEST :out STRING; SOURCE :STRING ) is  --| COPIE COMPLETEE A BLANC, OU COUPEE
begin
  for I in DEST'RANGE loop
    if I - DEST'FIRST < SOURCE'LENGTH then
      DEST( I ) := SOURCE( SOURCE'FIRST + ( I - DEST'FIRST ) );
    else
      DEST( I ) := ' ';
    end if;
  end loop;
end       REMPLIT;
--______________________________________________________________________________________________________________________
          function            VALIDE              ( H :MEMORY.HDL ) return BOOLEAN is  --| UNE POLICE CHARGEE DONT TOUT CE QUE DRAW
                                                             --| LIT (GLYPHE, STD_TEXT, STD_TX_MEAS) TIENT
  subtype PLUS_PETITE           is FONT_REC( ASCII.NUL, ASCII.NUL, 0, 0 );  --| DANS LE BLOC : LES DISCRIMINANTS, PUIS LA
begin                                                        --| TAILLE QU'ILS DONNENT, LES MESURES (UN
  if MEMORY."="( H, null ) or else H.all = NULL_ADDRESS then  --| OCTET SIGNE DANS FM_OUTPUT), LA TABLE DES
    return FALSE;                                            --| EMPLACEMENTS (CROISSANTE, DANS L'IMAGE),
  end if;                                                    --| LES LARGEURS, ET LE SYMBOLE MANQUANT (LE
  if LONG( MEMORY.GET_HANDLE_SIZE( H ) ) * LONG( STORAGE_UNIT ) < LONG( PLUS_PETITE'SIZE ) then  --| DERNIER CARACTERE). UNE POLICE D'UN
    return FALSE;                                            --| FICHIER ETAIT PRISE TELLE QUELLE ; MAL
  end if;                                                    --| FORMEE, ELLE FAISAIT LIRE DRAW HORS DU BLOC
  declare
    FR                          : FONT_REC                    renames EN_POLICE( H ).all.all;
  begin
    if FR.FIRST_CHAR > FR.LAST_CHAR or FR.COL < 1 or FR.COL > 8192 or FR.F_RECT_HEIGHT < 1 or FR.F_RECT_HEIGHT > 127 then
      return FALSE;
    end if;
    if LONG( FR'SIZE ) > LONG( MEMORY.GET_HANDLE_SIZE( H ) ) * LONG( STORAGE_UNIT ) then
      return FALSE;
    end if;
    if FR.ASCENT < 0 or FR.ASCENT > 127 or FR.DESCENT < 0 or FR.DESCENT > 127 or FR.LEADING < 0 or FR.LEADING > 127
       or FR.WID_MAX < 0 or FR.WID_MAX > 120 then
      return FALSE;
    end if;
    for C in FR.FIRST_CHAR .. FR.LAST_CHAR loop
      if FR.LOC_TABLE( C ) < 0 or FR.LOC_TABLE( C ) > FR.COL then
        return FALSE;
      end if;
      if C > FR.FIRST_CHAR and then FR.LOC_TABLE( C ) < FR.LOC_TABLE( CHARACTER'PRED( C ) ) then
        return FALSE;
      end if;
      if not ( FR.OW_TABLE( C ).OFFSET = -1 and FR.OW_TABLE( C ).WIDTH = -1 ) and then FR.OW_TABLE( C ).WIDTH < 0 then
        return FALSE;
      end if;
    end loop;
    return FR.OW_TABLE( FR.LAST_CHAR ).WIDTH >= 0;
  end;
exception
  when others =>
    return FALSE;
end       VALIDE;
--______________________________________________________________________________________________________________________
          function            PRETE               ( H :MEMORY.HDL ) return MEMORY.HDL is  --| LA POLICE H CHARGEE (RELUE SI ELLE A ETE
begin                                                        --| PURGEE, OU SI LE PROGRAMME A DEMANDE
  if MEMORY."="( H, null ) then                              --| SET_RES_LOAD( FALSE )) ET BIEN FORMEE ;
    return null;                                             --| NULL SINON
  end if;
  if H.all = NULL_ADDRESS then
    RESOURCES.LOAD_RESOURCE( H );
  end if;
  if VALIDE( H ) then
    return H;
  end if;
  return null;
exception
  when others =>
    return null;
end       PRETE;
--______________________________________________________________________________________________________________________
          function            ESSAI               ( F, S :SHORT ) return MEMORY.HDL is  --| LA POLICE (F, S) VISIBLE DU PROGRAMME,
begin                                                        --| PRETE ; NULL SINON
  if F < 0 or F > 255 or S < 1 or S > 127 then
    return null;
  end if;
  return PRETE( RESOURCES.GET_RESOURCE( FONT_T, F * 128 + S ) );
exception
  when others =>
    return null;
end       ESSAI;
--______________________________________________________________________________________________________________________
          function            PROCHE              ( F, S :SHORT ) return MEMORY.HDL is  --| LA TAILLE S DE LA FAMILLE F, SINON LA PLUS
                                                             --| PROCHE (LA PLUS PETITE A DISTANCE EGALE) ;
  TAILLES                       : array ( SHORT range 1 .. 127 ) of BOOLEAN := ( others => FALSE );  --| NULL SI LA FAMILLE N'A AUCUNE POLICE
  N, ID                         : SHORT;                     --| PRETE. LES TAILLES SONT RELEVEES DANS
  T                             : RES_TYPE;                  --| TOUS LES FICHIERS OUVERTS (GET_IND_RESOURCE)
  NOM                           : STRING( 1 .. 1 );          --| ET ESSAYEES PAR GET_RESOURCE : SEULES
  H                             : MEMORY.HDL;                --| COMPTENT CELLES QUE LE PROGRAMME VOIT
  VU                            : BOOLEAN                     := FALSE;
begin
  H := ESSAI( F, S );
  if MEMORY."/="( H, null ) then
    return H;
  end if;
  begin
    N := RESOURCES.COUNT_RESOURCES( FONT_T );
    for I in 1 .. N loop
      H := RESOURCES.GET_IND_RESOURCE( FONT_T, I );
      if MEMORY."/="( H, null ) then
        RESOURCES.GET_RES_INFO( H, ID, T, NOM );
        if ID >= 0 and then ID / 128 = F and then ID mod 128 > 0 then
          TAILLES( ID mod 128 ) := TRUE;
          VU := TRUE;
        end if;
      end if;
    end loop;
  exception
    when others => null;
  end;
  if VU then
    for D in SHORT range 1 .. 126 loop
      if S - D in TAILLES'RANGE and then TAILLES( S - D ) then
        H := ESSAI( F, S - D );
        if MEMORY."/="( H, null ) then return H; end if;
      end if;
      if S + D in TAILLES'RANGE and then TAILLES( S + D ) then
        H := ESSAI( F, S + D );
        if MEMORY."/="( H, null ) then return H; end if;
      end if;
    end loop;
  end if;
  return null;
end       PROCHE;
--______________________________________________________________________________________________________________________
          function            TROUVE              ( FAMILLE, TAILLE :SHORT ) return MEMORY.HDL is  --| LE CHOIX : LA FAMILLE, SINON GENEVA, SINON
                                                             --| CHICAGO 12 (TOUJOURS DANS LA "ROM")
  F                             : SHORT                       := FAMILLE;
  S                             : SHORT                       := TAILLE;
  H                             : MEMORY.HDL;
begin
  if F = 1 then F := APPLICATION; end if;
  if S <= 0 then S := TAILLE_SYSTEME; elsif S > 127 then S := 127; end if;
  H := PROCHE( F, S );
  if MEMORY."="( H, null ) and F /= APPLICATION then
    H := PROCHE( APPLICATION, S );
  end if;
  if MEMORY."="( H, null ) then
    H := ESSAI( SYSTEME, TAILLE_SYSTEME );
  end if;
  return H;
end       TROUVE;
--|#####################################################################################################################
                                        --        GETTING FONT INFORMATION
--______________________________________________________________________________________________________________________
          procedure           GET_FONT_NAME       ( FONT_NUM :SHORT; THE_NAME :out STRING ) is  --| LE NOM DE LA FAMILLE : CELUI DE SA
                                                             --| RESSOURCE DE TAILLE 0, SINON CELUI DE LA
  NOM                           : STRING( 1 .. 255 );        --| TABLE ; "" (A BLANC) SI ELLE N'EN A PAS
  L                             : NATURAL                     := 0;
  H                             : MEMORY.HDL;
  ID                            : SHORT;
  T                             : RES_TYPE;
begin
  if FONT_NUM >= 0 and FONT_NUM <= 255 then
    begin
      H := RESOURCES.GET_RESOURCE( FONT_T, FONT_NUM * 128 );
      if MEMORY."/="( H, null ) then
        RESOURCES.GET_RES_INFO( H, ID, T, NOM );
        L := SANS_BLANCS( NOM );
      end if;
    exception
      when others => L := 0;
    end;
  end if;
  if L = 0 and FONT_NUM in NOMS'RANGE then
    L := NOMS( FONT_NUM ).LONGUEUR;
    NOM( 1 .. L ) := NOMS( FONT_NUM ).TEXTE( 1 .. L );
  end if;
  REMPLIT( THE_NAME, NOM( 1 .. L ) );
end       GET_FONT_NAME;
--______________________________________________________________________________________________________________________
          procedure           GET_F_NUM           ( FONT_NAME :STRING; THE_NUM :out SHORT ) is  --| LE NUMERO DE LA FAMILLE DE CE NOM (SANS
                                                             --| LA CASSE NI LES BLANCS DE FIN) : UNE
  L                             : constant NATURAL            := SANS_BLANCS( FONT_NAME );  --| RESSOURCE DE TAILLE 0 DE CE NOM, SINON
  N                             : SHORT                       := -1;  --| LA TABLE ; -1 SI AUCUNE
  H                             : MEMORY.HDL;
  ID                            : SHORT;
  T                             : RES_TYPE;
  NOM                           : STRING( 1 .. 1 );
begin
  if L > 0 and L <= 255 then
    declare
      CHERCHE                   : STRING( 1 .. L )            := FONT_NAME( FONT_NAME'FIRST .. FONT_NAME'FIRST + L - 1 );
    begin
      begin
        H := RESOURCES.GET_NAMED_RESOURCE( FONT_T, CHERCHE );
        if MEMORY."/="( H, null ) then
          RESOURCES.GET_RES_INFO( H, ID, T, NOM );
          if ID >= 0 and then ID mod 128 = 0 then
            N := ID / 128;
          end if;
        end if;
      exception
        when others => null;
      end;
      if N < 0 then
        for F in NOMS'RANGE loop
          if F /= 1 and then MEMES( CHERCHE, NOMS( F ).TEXTE( 1 .. NOMS( F ).LONGUEUR ) ) then
            N := F;
            exit;
          end if;
        end loop;
      end if;
    end;
  end if;
  THE_NUM := N;
end       GET_F_NUM;
--______________________________________________________________________________________________________________________
          function            REAL_FONT           ( FONT_NUM :SHORT; SIZE :SHORT ) return BOOLEAN is  --| LA TAILLE EXISTE-T-ELLE, SANS SUBSTITUTION ?
  F                             : SHORT                       := FONT_NUM;
  S                             : SHORT                       := SIZE;
begin
  if F = 1 then F := APPLICATION; end if;
  if S <= 0 then S := TAILLE_SYSTEME; end if;
  return MEMORY."/="( ESSAI( F, S ), null );
end       REAL_FONT;
--|#####################################################################################################################
                                        --        KEEPING FONTS IN MEMORY
--______________________________________________________________________________________________________________________
          procedure           SET_FONT_LOCK       ( LOCK_FLAG :BOOLEAN ) is  --| LA DERNIERE POLICE CHOISIE PAR LE
                                                             --| PROGRAMME, SI ELLE VIENT D'UN FICHIER :
  K                             : constant NATURAL            := PLACE_DE( NOYAU.CUR_TSK );  --| NON PURGEABLE ; OU PURGEABLE, SI SA
  H                             : MEMORY.HDL                  := null;
  A                             : RESOURCES.RES_ATTRS;       --| RESSOURCE L'EST ET N'EST PAS MODIFIEE.
  ID                            : SHORT;                     --| LA POIGNEE DOIT ETRE ENCORE UNE RESSOURCE
  T                             : RES_TYPE;                  --| 'FONT' D'UN FICHIER OUVERT (SON FICHIER A
  NOM                           : STRING( 1 .. 1 );          --| PU ETRE FERME, ET LA POIGNEE REPRISE)
begin
  if NOYAU."="( DERNIERES( K ).TACHE, NOYAU.CUR_TSK ) then
    H := DERNIERES( K ).H;
  end if;
  if MEMORY."="( H, null ) or else not FILES.IS_OPEN( RESOURCES.HOME_RES_FILE( H ) ) then
    return;
  end if;
  RESOURCES.GET_RES_INFO( H, ID, T, NOM );
  if T /= FONT_T then
    return;
  end if;
  if LOCK_FLAG then
    MEMORY.HNO_PURGE( H );
  else
    A := RESOURCES.GET_RES_ATTRS( H );
    if A( RESOURCES.RES_PURGEABLE ) and not A( RESOURCES.RES_CHANGED ) then
      MEMORY.HPURGE( H );
    end if;
  end if;
exception
  when others => null;                                       --| PLUS UNE RESSOURCE DU PROGRAMME
end       SET_FONT_LOCK;
--|#####################################################################################################################
                                        --        ADVANCED ROUTINE
--______________________________________________________________________________________________________________________
          function            FM_SWAP_FONT        ( IN_REC :FM_INPUT ) return FM_OUT_PTR is  --| LA POLICE CHOISIE ET LES MESURES DU STYLE
                                                             --| (LOT 6F : GRAS 1, ITALIQUE 1, CONTOUR 1,
  T                             : constant NOYAU.TSK          := NOYAU.CUR_TSK;  --| OMBRE 2, ETENDU +1, CONDENSE -1 ; EXTRA
  V                             : constant NATURAL            := GLOBALES.VERSION_RESSOURCES;  --| EN EST LA SOMME). LE CHOIX EST GARDE POUR
  I                             : FMO_IDX                     := FIRST_FMO;  --| CE PROGRAMME TANT QUE LES RESSOURCES NE
  P                             : FMO_IDX                     := 0;  --| CHANGENT PAS ; LA POLICE RENDUE EST
  H                             : MEMORY.HDL;                --| CHARGEE
  GRAS, OMBRE, LARGEUR, PENTE   : SBYTE                       := 0;
begin
  while I /= 0 and then ( FMO( I ).FAMILY /= IN_REC.FAMILY or FMO( I ).SIZE /= IN_REC.SIZE
                          or NOYAU."/="( FMO( I ).TACHE, T ) or FMO( I ).VERSION /= V ) loop
    P := I;
    I := FMO( I ).NEXT;
  end loop;
  if I = 0 then                                              --| PAS DANS LE CACHE : UNE PAGE LIBRE, OU LA
    if FREE_FMO /= 0 then                                    --| PLUS ANCIENNE
      I := FREE_FMO;
      FREE_FMO := FMO( I ).NEXT;
    else
      I := FIRST_FMO;
      P := 0;
      while FMO( I ).NEXT /= 0 loop
        P := I;
        I := FMO( I ).NEXT;
      end loop;
      if P = 0 then FIRST_FMO := 0; else FMO( P ).NEXT := 0; end if;
    end if;
    FMO( I ).NEXT    := FIRST_FMO;
    FIRST_FMO        := I;
    FMO( I ).TACHE   := T;
    FMO( I ).FAMILY  := IN_REC.FAMILY;
    FMO( I ).SIZE    := IN_REC.SIZE;
    FMO( I ).VERSION := V;
    H := TROUVE( IN_REC.FAMILY, IN_REC.SIZE );
  else
    if P /= 0 then                                           --| EN TETE : LA PLUS RECEMMENT UTILISEE
      FMO( P ).NEXT := FMO( I ).NEXT;
      FMO( I ).NEXT := FIRST_FMO;
      FIRST_FMO     := I;
    end if;
    H := PRETE( EN_POIGNEE( FMO( I ).BLK.FNT_HDL ) );        --| RELUE SI ELLE A ETE PURGEE
    if MEMORY."="( H, null ) then
      H := TROUVE( IN_REC.FAMILY, IN_REC.SIZE );
    end if;
  end if;
  FMO( I ).BLK.FNT_HDL := EN_POLICE( H );
  DERNIERES( PLACE_DE( T ) ) := ( TACHE => T, H => H );
  if IN_REC.FACE( BOLD ) then GRAS := 1; end if;
  if IN_REC.FACE( ITALIC ) then PENTE := 1; end if;
  if IN_REC.FACE( SHADOW ) then OMBRE := 2; elsif IN_REC.FACE( OUTLINE ) then OMBRE := 1; end if;
  if IN_REC.FACE( EXTEND ) then LARGEUR := LARGEUR + 1; end if;
  if IN_REC.FACE( CONDENSE ) then LARGEUR := LARGEUR - 1; end if;
  declare
    FR                          : FONT_REC                    renames FMO( I ).BLK.FNT_HDL.all.all;
  begin
    FMO( I ).BLK := ( FNT_HDL   => FMO( I ).BLK.FNT_HDL,
                      BOLD      => GRAS,
                      ITALIC    => PENTE,
                      UL_OFFSET => 1,
                      UL_SHADOW => 1,
                      UL_THICK  => 1,
                      SHADOW    => OMBRE,
                      EXTRA     => GRAS + OMBRE + LARGEUR,
                      ASCENT    => SBYTE( FR.ASCENT ),
                      DESCENT   => SBYTE( FR.DESCENT ),
                      WID_MAX   => SBYTE( FR.WID_MAX ) + GRAS + OMBRE + LARGEUR,
                      LEADING   => SBYTE( FR.LEADING ),
                      UNUSED    => 0,
                      NUMER     => IN_REC.NUMER,
                      DENOM     => IN_REC.DENOM );
  end;
  return TO_FM_OUT_PTR( FMO( I ).BLK'ADDRESS );
end       FM_SWAP_FONT;

--======================================================================================================================
begin
  for I in FMO'RANGE loop
    FMO( I ).NEXT := I - 1;
  end loop;
  FREE_FMO := FMO'LAST;
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_FONTS ) := FONTS_TOC'ADDRESS;
end       IMPL;
```
