# KALINDA — Lot 6j, le corps de `RESOURCES` (1) : conventions, outils internes, chargement

La partie récrite de `src/impl_sys/kalinda-resources-impl.adb`, en entier, en trois documents : elle remplace tout ce qui est entre la ligne `--  INITIALIZATION` qui suit la constante `RMAP` et le `begin` du corps du paquetage. Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier, ils sont en colonne 121, avec des tabulations de 10. Ce document va jusqu'à `AMENE` (avec les outils des noms) ; le deuxième donne l'ouverture, la fermeture, les recherches et les informations ; le troisième les modifications et la mise à jour.

```ada
                                                  --  INITIALIZATION

--|#####################################################################################################################
--|
--|       LOT 6J : REVUE DE RESOURCES. CE QUI SUIT, JUSQU'A LA TABLE DE LA "ROM", A ETE RECRIT.
--|
--|       LA CARTE (MAPS.OBJET) D'UN FICHIER DE RESSOURCES
--|         - T( 1 .. NT ) : LES TYPES ; T( NT + 1 .. N ) : LES REFERENCES. NT = E.FIRST_RES_REF - 1 (0 SI N = 0, OU
--|           E.FIRST_RES_REF VAUT 2). LES REFERENCES D'UN TYPE SONT CONTIGUES (I_FIRST_REF .. I_LAST_REF), DANS L'ORDRE
--|           DES TYPES ; UN TYPE SANS REFERENCE N'EXISTE QUE DANS LA "ROM".
--|         - LA CARTE EST UN BLOC RELOGEABLE QUI N'EST PAS VERROUILLE : ON NE GARDE NI RENOMMAGE NI REFERENCE A UN DE
--|           SES ELEMENTS A TRAVERS UN APPEL QUI ALLOUE. LES ROUTINES INTERNES RECOIVENT LA CARTE ET UN INDICE.
--|         - LES CARTES D'UN PROGRAMME SONT CHAINEES DE LA PLUS RECENTE (TOP_MAP) A CELLE DE LA "ROM", QUI EST
--|           COMMUNE A TOUS LES PROGRAMMES : SES POIGNEES SONT DANS LA ZONE DU SYSTEME.
--|
--|       LE FICHIER
--|         - OCTET 0 : RES_FILE_HEADER (IDX_DATA = 257 LE RECONNAIT) ; OCTET 257 : LE POINTEUR DE CARTE, TROIS LONG
--|           ("RMAP", L'OCTET DE LA CARTE, SON NOMBRE D'ELEMENTS) ; A PARTIR DE L'OCTET 269 : LES DONNEES, CHACUNE
--|           PRECEDEE DE SA TAILLE (LONG) ; PUIS LA CARTE, IMAGE DU BLOC SANS SES ADRESSES ; PUIS LE BLOC DES NOMS, QUI
--|           FINIT LE FICHIER. UN FICHIER SANS POINTEUR (CEUX D'AVANT CE LOT, QUAND ILS ETAIENT NEUFS) EST VIDE.
--|         - UNE DONNEE NOUVELLE, OU QUI A GRANDI, EST ECRITE A LA FIN DU FICHIER, APRES LES NOMS : LE FICHIER RESTE
--|           LISIBLE AVEC SON ANCIENNE CARTE TANT QUE UPDATE_RES_FILE N'A PAS ABOUTI. UPDATE_RES_FILE RESERVE D'ABORD
--|           LA PLACE QUI MANQUE (LE SEUL MOMENT OU LE VOLUME PEUT ETRE PLEIN), PUIS TASSE LES DONNEES VERS LE BAS,
--|           ECRIT LA CARTE A LEUR SUITE, LES NOMS, LE POINTEUR, ET COUPE LE FICHIER : APRES ELLE, PLUS DE TROU.
--|
--|       LES NOMS (COMME DANS LA VERSION PASCAL DE 2009, Resources_Corps.p)
--|         - LE BLOC DES NOMS (E.NAMES, E.NAMES_SIZE OCTETS ; NULL S'IL EST VIDE) EST UNE SUITE DE CHAINES DE STYLE
--|           PASCAL : UN OCTET DE LONGUEUR, PUIS LES CARACTERES. C'EST UNE POIGNEE A PART, ATTACHEE A LA CARTE (LA
--|           CARTE EST UNE TABLE D'ELEMENTS, ELLE NE PEUT PAS PORTER D'OCTETS LIBRES A SA SUITE).
--|         - T( R ).OFS_IN_NAME EST LE RANG DANS CE BLOC DE L'OCTET DE LONGUEUR DU NOM DE LA REFERENCE R (A PARTIR DE
--|           0), OU -1 SI ELLE N'A PAS DE NOM. CHAQUE NOM DU BLOC APPARTIENT A UNE REFERENCE ET UNE SEULE : UN NOM
--|           RETIRE EST OTE DU BLOC, ET LES DECALAGES DES NOMS QUI LE SUIVAIENT SONT CORRIGES.
--|         - UN NOM EST RANGE SANS SES BLANCS DE FIN, 255 CARACTERES AU PLUS (CONSTRAINT_ERROR AU-DELA) ; UN NOM VIDE
--|           OU TOUT A BLANC VEUT DIRE "PAS DE NOM". LES NOMS SE COMPARENT SANS LA CASSE, COMME CEUX DES FICHIERS
--|           (LOT 6H) ; DEUX RESSOURCES PEUVENT PORTER LE MEME : LA RECHERCHE REND LA PREMIERE.
--|
--|       LES ERREURS
--|         - CE SONT DES EXCEPTIONS, DECLAREES DANS LA SPECIFICATION : RES_NOT_FOUND (LA POIGNEE DONNEE N'EST PAS UNE
--|           RESSOURCE), RES_F_NOT_FOUND (LE FICHIER DONNE N'EST PAS UN FICHIER DE RESSOURCES OUVERT PAR LE
--|           PROGRAMME), ADD_RES_FAILED, RMV_RES_FAILED, RES_ATTR_ERR (UN ATTRIBUT INTERDIT L'OPERATION). UNE
--|           OPERATION REFUSEE NE CHANGE RIEN.
--|         - SEULES LES RECHERCHES (GET_RESOURCE, GET_IND_RESOURCE, GET_NAMED_RESOURCE) RENDENT NULL POUR UNE
--|           RESSOURCE QUI N'EXISTE PAS : LE SYSTEME S'EN SERT POUR SAVOIR SI ELLE EXISTE.
--|         - LES EXCEPTIONS DE FILES (USE_ERROR POUR UN VOLUME PLEIN) ET STORAGE_ERROR SONT PROPAGEES, L'OPERATION
--|           DEFAITE. UN FICHIER QUI N'A PAS LA FORME D'UN FICHIER DE RESSOURCES : USE_ERROR A L'OUVERTURE.
--|         - UNE RESSOURCE MODIFIEE (CHANGED_RESOURCE) N'EST PLUS PURGEABLE JUSQU'A SON ECRITURE : ELLE NE PEUT PAS
--|           ETRE PERDUE. UNE POIGNEE VIDE N'EST JAMAIS ECRITE.
--|
--|#####################################################################################################################

  function  "="                 ( A, B :MAPS.HDL ) return BOOLEAN renames MAPS."=";

  PREMIERE_DONNEE               : constant                    := 269;  --| 257 + LE POINTEUR DE CARTE (3 LONG)
  OCTETS_LONG                   : constant                    := LONG'SIZE / SYSTEM.STORAGE_UNIT;
  MAX_FICHIER                   : constant                    := 2**24 - 1;  --| OFS_IN_DATA TIENT SUR 24 BITS
  MAX_NOM                       : constant                    := 255;  --| UN OCTET DE LONGUEUR
  PAS_DE_TYPE                   : constant RES_TYPE           := ( others => CHAR'VAL( 0 ) );

  procedure OUTPUT_RES_FILE_HEADER is new FILES.OUTPUT ( RES_FILE_HEADER );
  procedure OUTPUT_LONG            is new FILES.OUTPUT ( LONG );
  procedure INPUT_RES_FILE_HEADER  is new FILES.INPUT  ( RES_FILE_HEADER );
  procedure INPUT_LONG             is new FILES.INPUT  ( LONG );

--______________________________________________________________________________________________________________________
          function            INIT_RESOURCES                return SHORT is
begin
  return 0;
end;
--______________________________________________________________________________________________________________________
          procedure           RSRC_ZONE_INIT                is
begin null;
end;
--|#####################################################################################################################
                                        --        OUTILS INTERNES
--______________________________________________________________________________________________________________________
          function            NB_ELTS             ( HMAP :MAPS.HDL ) return SHORT is  --| ELEMENTS DE LA CARTE (TYPES ET REFERENCES)
begin
  return SHORT( MAPS.GET_HANDLE_SIZE( HMAP ) );
end       NB_ELTS;
--______________________________________________________________________________________________________________________
          function            NB_TYPES            ( HMAP :MAPS.HDL ) return SHORT is  --| TYPES DE LA CARTE : T( 1 .. NB_TYPES )
begin
  if MAPS.GET_HANDLE_SIZE( HMAP ) = 0 then
    return 0;
  end if;
  return HMAP.all.all.E.FIRST_RES_REF - 1;
end       NB_TYPES;
--______________________________________________________________________________________________________________________
          function            EST_ROM             ( HMAP :MAPS.HDL ) return BOOLEAN is
begin
  return HMAP.all.all.E.RF_ATTRS( ROM_FILE );
end       EST_ROM;
--______________________________________________________________________________________________________________________
          function            OCTETS_CARTE        ( N :SHORT ) return NATURAL is  --| TAILLE DANS LE FICHIER D'UNE CARTE DE N ELEMENTS
  subtype VIDE                  is MAPS.OBJET( 2, 1 );
  subtype UNITE                 is MAPS.OBJET( 1, 1 );
begin
  return ( VIDE'SIZE + NATURAL( N ) * ( UNITE'SIZE - VIDE'SIZE ) ) / SYSTEM.STORAGE_UNIT;
end       OCTETS_CARTE;
--______________________________________________________________________________________________________________________
          function            IDX_OF_RES_TYPE     ( HMAP :MAPS.HDL; THE_TYPE :RES_TYPE ) return SHORT is  --| L'INDICE DU TYPE DANS LA CARTE, OU 0
begin
  for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
    if HMAP.all.all.T( I ).R_TYP = THE_TYPE then
      return I;
    end if;
  end loop;
  return 0;
end       IDX_OF_RES_TYPE;
--______________________________________________________________________________________________________________________
          function            TYPE_DE             ( HMAP :MAPS.HDL; R :SHORT ) return SHORT is  --| L'INDICE DU TYPE DE LA REFERENCE R, OU 0
begin
  for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
    if R >= HMAP.all.all.T( I ).I_FIRST_REF and R <= HMAP.all.all.T( I ).I_LAST_REF then
      return I;
    end if;
  end loop;
  return 0;
end       TYPE_DE;
--______________________________________________________________________________________________________________________
          procedure           CHERCHE_REF         ( THE_RESOURCE :HDL; THE_MAP :out MAPS.HDL; R_INDEX :out SHORT ) is  --| LA CARTE ET LA REFERENCE D'UNE POIGNEE DE RESSOURCE,
                                                             --| DANS TOUTES LES CARTES DU PROGRAMME ; NULL ET 0 SI
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;  --| CE N'EN EST PAS UNE (ON TROUVAIT, POUR UNE POIGNEE
begin                                                        --| NULLE, LA PREMIERE RESSOURCE PAS ENCORE CHARGEE, ET
  THE_MAP := null; R_INDEX := 0;                             --| LES PARAMETRES N'ETAIENT PAS RENDUS SINON)
  if THE_RESOURCE = null then
    return;
  end if;
  while HMAP /= null loop
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
      if HMAP.all.all.T( R ).H = THE_RESOURCE then
        THE_MAP := HMAP; R_INDEX := R;
        return;
      end if;
    end loop;
    HMAP := HMAP.all.all.NEXT;
  end loop;
end       CHERCHE_REF;
--______________________________________________________________________________________________________________________
          function            CARTE_DE            ( FILE :FILE_TYPE ) return MAPS.HDL is  --| LA CARTE DU FICHIER DE RESSOURCES OUVERT FILE, OU
                                                             --| NULL. LA CARTE DE LA "ROM" N'A PAS DE FICHIER : ELLE
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;  --| N'EST JAMAIS RENDUE (UN FICHIER FERME LA DESIGNAIT,
begin                                                        --| ET CLOSE_RES_FILE LA DETRUISAIT)
  while HMAP /= null loop
    if not EST_ROM( HMAP ) and then HMAP.all.all.E.R_FILE = FILE then
      return HMAP;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end       CARTE_DE;
--______________________________________________________________________________________________________________________
          function            TAILLE_DISQUE       ( HMAP :MAPS.HDL; R :SHORT ) return NATURAL is  --| LA TAILLE ECRITE DEVANT LA DONNEE DE LA REFERENCE R ;
                                                             --| USE_ERROR SI ELLE SORT DU FICHIER
  FILE                          : constant FILE_TYPE          := HMAP.all.all.E.R_FILE;
  OFS                           : constant NATURAL            := NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA );
  FIN                           : constant NATURAL            := FILES.SIZE( FILE );
  T                             : LONG;
begin
  if OFS < PREMIERE_DONNEE or OFS + OCTETS_LONG > FIN then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  SET_INDEX( FILE, OFS );
  INPUT_LONG( FILE, T );
  if T < 0 or else LONG( OFS ) + OCTETS_LONG + T > LONG( FIN ) then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  return NATURAL( T );
end       TAILLE_DISQUE;
--______________________________________________________________________________________________________________________
          procedure           LIT_CORPS           ( FILE :FILE_TYPE; OFS :NATURAL; H :HDL; TAILLE :NATURAL ) is  --| LES OCTETS D'UNE DONNEE, LUS DANS LE BLOC DE H, QUI
                                                             --| EST VERROUILLE LE TEMPS DE LA LECTURE
  subtype B_ARRAY               is UBYTE_ARRAY( 1 .. TAILLE );
  procedure INPUT_B_ARRAY       is new FILES.INPUT( B_ARRAY );
  ETAT                          : constant HDL_ATTRS          := H_GET_STATE( H );
begin
  if TAILLE = 0 then
    return;
  end if;
  HLOCK( H );
  declare
    B                           : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OFS + OCTETS_LONG );
    INPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end       LIT_CORPS;
--______________________________________________________________________________________________________________________
          procedure           ECRIT_CORPS         ( FILE :FILE_TYPE; OFS :NATURAL; H :HDL; TAILLE :NATURAL ) is  --| ECRIT UNE DONNEE A OFS : SA TAILLE (LONG) PUIS SES
                                                             --| OCTETS (AUCUN POUR UNE TAILLE NULLE : FILES N'ECRIT
  subtype B_ARRAY               is UBYTE_ARRAY( 1 .. TAILLE );  --| PAS ZERO OCTET)
  procedure OUTPUT_B_ARRAY      is new FILES.OUTPUT( B_ARRAY );
  ETAT                          : constant HDL_ATTRS          := H_GET_STATE( H );
begin
  SET_INDEX( FILE, OFS );
  OUTPUT_LONG( FILE, LONG( TAILLE ) );
  if TAILLE = 0 then
    return;
  end if;
  HLOCK( H );
  declare
    B                           : B_ARRAY;
                                  for B use at H.all;
  begin
    OUTPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end       ECRIT_CORPS;
--______________________________________________________________________________________________________________________
          procedure           RAMENE              ( FILE :FILE_TYPE; FIN :NATURAL ) is  --| RAMENE LA FIN DU FICHIER APRES UN AJOUT MANQUE
begin
  if FILES.SIZE( FILE ) > FIN then
    FILES.SET_SIZE( FILE, FIN );
  end if;
exception
  when others => null;
end       RAMENE;
--______________________________________________________________________________________________________________________
          procedure           AJOUTE_CORPS        ( HMAP :MAPS.HDL; H :HDL; TAILLE :NATURAL; OFS :out NATURAL ) is  --| ECRIT UNE DONNEE A LA FIN DU FICHIER, APRES LA CARTE
                                                             --| QUI Y EST (ELLE RESTE VALIDE) ; REND SA PLACE. SI
  FILE                          : constant FILE_TYPE          := HMAP.all.all.E.R_FILE;  --| L'ECRITURE ECHOUE, LE FICHIER GARDE SA FIN
  AVANT                         : constant NATURAL            := FILES.SIZE( FILE );
  OU                            : NATURAL                     := AVANT;
begin
  if OU < PREMIERE_DONNEE then
    OU := PREMIERE_DONNEE;
  end if;
  if OU + OCTETS_LONG + TAILLE > MAX_FICHIER then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  begin
    ECRIT_CORPS( FILE, OU, H, TAILLE );
  exception
    when others =>
      RAMENE( FILE, AVANT );
      raise;
  end;
  OFS := OU;
end       AJOUTE_CORPS;
--______________________________________________________________________________________________________________________
          procedure           DEPLACE             ( FILE :FILE_TYPE; DE, VERS, NB :NATURAL ) is  --| RECOPIE NB OCTETS DE DE A VERS (VERS < DE), PAR
                                                             --| MORCEAUX, DU DEBUT A LA FIN
  FAIT                          : NATURAL                     := 0;
  K                             : NATURAL;
begin
  while FAIT < NB loop
    K := NB - FAIT;
    if K > 512 then
      K := 512;
    end if;
    declare
      subtype MORCEAU           is UBYTE_ARRAY( 1 .. K );
      procedure LIT             is new FILES.INPUT( MORCEAU );
      procedure ECRIT           is new FILES.OUTPUT( MORCEAU );
      B                         : MORCEAU;
    begin
      SET_INDEX( FILE, DE + FAIT );
      LIT( FILE, B );
      SET_INDEX( FILE, VERS + FAIT );
      ECRIT( FILE, B );
    end;
    FAIT := FAIT + K;
  end loop;
end       DEPLACE;
--|#####################################################################################################################
                                        --        LES NOMS
--______________________________________________________________________________________________________________________
          function            MAJUSCULE           ( C :CHARACTER ) return CHARACTER is  --| LA MAJUSCULE D'UNE LETTRE, LETTRES ACCENTUEES DU
  K                             : constant NATURAL            := CHARACTER'POS( C );  --| LATIN-1 COMPRISES (LA REGLE DE FILES, LOT 6H)
begin
  if ( K >= 97 and K <= 122 ) or ( K >= 224 and K <= 254 and K /= 247 ) then
    return CHARACTER'VAL( K - 32 );
  end if;
  return C;
end       MAJUSCULE;
--______________________________________________________________________________________________________________________
          function            SANS_BLANCS         ( NAME :STRING ) return NATURAL is  --| LA LONGUEUR DU NOM SANS SES BLANCS DE FIN
  L                             : NATURAL                     := NAME'LENGTH;
begin
  while L > 0 and then NAME( NAME'FIRST + L - 1 ) = ' ' loop
    L := L - 1;
  end loop;
  return L;
end       SANS_BLANCS;
--______________________________________________________________________________________________________________________
          function            OCTET_NOM           ( HMAP :MAPS.HDL; K :LONG ) return NATURAL is  --| L'OCTET DE RANG K (A PARTIR DE 0) DU BLOC DES NOMS
  B                             : UBYTE;
                                  for B use at OFFSET_ADDRESS( HMAP.all.all.E.NAMES.all, INT( K ) );
begin
  return NATURAL( B );
end       OCTET_NOM;
--______________________________________________________________________________________________________________________
          function            LONG_NOM            ( HMAP :MAPS.HDL; R :SHORT ) return NATURAL is  --| LA LONGUEUR DU NOM DE LA REFERENCE R ; 0 SI ELLE N'A
begin                                                        --| PAS DE NOM
  if HMAP.all.all.T( R ).OFS_IN_NAME < 0 or else HMAP.all.all.E.NAMES = null then
    return 0;
  end if;
  return OCTET_NOM( HMAP, HMAP.all.all.T( R ).OFS_IN_NAME );
end       LONG_NOM;
--______________________________________________________________________________________________________________________
          function            CAR_NOM             ( HMAP :MAPS.HDL; R :SHORT; I :NATURAL ) return CHARACTER is  --| LE I-EME CARACTERE DU NOM DE LA REFERENCE R
begin
  return CHARACTER'VAL( OCTET_NOM( HMAP, HMAP.all.all.T( R ).OFS_IN_NAME + LONG( I ) ) );
end       CAR_NOM;
--______________________________________________________________________________________________________________________
          function            PORTE_LE_NOM        ( HMAP :MAPS.HDL; R :SHORT; NAME :STRING ) return BOOLEAN is  --| LA REFERENCE R PORTE-T-ELLE CE NOM (DEJA SANS BLANCS
begin                                                        --| DE FIN, NON VIDE), A LA CASSE PRES
  if LONG_NOM( HMAP, R ) /= NAME'LENGTH then
    return FALSE;
  end if;
  for I in 1 .. NAME'LENGTH loop
    if MAJUSCULE( CAR_NOM( HMAP, R, I ) ) /= MAJUSCULE( NAME( NAME'FIRST + I - 1 ) ) then
      return FALSE;
    end if;
  end loop;
  return TRUE;
end       PORTE_LE_NOM;
--______________________________________________________________________________________________________________________
          procedure           AJOUTE_NOM          ( HMAP :MAPS.HDL; NAME :STRING; OFS :out LONG ) is  --| RANGE UN NOM (DEJA SANS BLANCS DE FIN) A LA FIN DU
                                                             --| BLOC DES NOMS, ET REND SON DECALAGE ; -1 POUR UN NOM
  L                             : constant NATURAL            := NAME'LENGTH;  --| VIDE. LE BLOC EST ALLOUE AU PREMIER NOM. SI LA PLACE
  AVANT                         : constant NATURAL            := NATURAL( HMAP.all.all.E.NAMES_SIZE );  --| MANQUE (STORAGE_ERROR), RIEN N'EST CHANGE
  H                             : HDL                         := HMAP.all.all.E.NAMES;
begin
  if L = 0 then
    OFS := -1;
    return;
  end if;
  if H = null then
    H := NEW_HANDLE( LONG( L + 1 ) * SYSTEM.STORAGE_UNIT );
    HMAP.all.all.E.NAMES := H;                               --| LA CARTE A PU BOUGER PENDANT L'ALLOCATION
  else
    SET_HANDLE_SIZE( H, LONG( AVANT + L + 1 ) * SYSTEM.STORAGE_UNIT );
  end if;
  declare
    B                           : UBYTE_ARRAY( 0 .. L );
                                  for B use at OFFSET_ADDRESS( H.all, INT( AVANT ) );
  begin
    B( 0 ) := UBYTE( L );
    for I in 1 .. L loop
      B( I ) := UBYTE( CHARACTER'POS( NAME( NAME'FIRST + I - 1 ) ) );
    end loop;
  end;
  HMAP.all.all.E.NAMES_SIZE := LONG( AVANT + L + 1 );
  OFS := LONG( AVANT );
end       AJOUTE_NOM;
--______________________________________________________________________________________________________________________
          procedure           RETIRE_NOM          ( HMAP :MAPS.HDL; OFS :LONG ) is  --| OTE DU BLOC LE NOM RANGE A OFS (PLUS AUCUNE REFERENCE
                                                             --| NE DOIT LE DESIGNER) : LES NOMS QUI LE SUIVENT
  TOTAL                         : constant NATURAL            := NATURAL( HMAP.all.all.E.NAMES_SIZE );  --| GLISSENT A SA PLACE, ET LES DECALAGES DES REFERENCES
  H                             : HDL                         := HMAP.all.all.E.NAMES;  --| QUI LES PORTENT SONT CORRIGES (LA VERSION DE 2009 NE
  L                             : NATURAL;                   --| RETIRAIT PAS LE NOM D'UNE RESSOURCE RETIREE : LE BLOC
begin                                                        --| NE FAISAIT QUE GRANDIR). SANS EFFET POUR OFS = -1
  if OFS < 0 or else H = null then
    return;
  end if;
  L := OCTET_NOM( HMAP, OFS ) + 1;
  declare
    B                           : UBYTE_ARRAY( 0 .. TOTAL - 1 );
                                  for B use at H.all;
  begin
    for I in NATURAL( OFS ) .. TOTAL - L - 1 loop
      B( I ) := B( I + L );
    end loop;
  end;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    if HMAP.all.all.T( R ).OFS_IN_NAME > OFS then
      HMAP.all.all.T( R ).OFS_IN_NAME := HMAP.all.all.T( R ).OFS_IN_NAME - LONG( L );
    end if;
  end loop;
  HMAP.all.all.E.NAMES_SIZE := LONG( TOTAL - L );
  begin                                                      --| LE BLOC EST RENDU S'IL EST VIDE, RACCOURCI SINON ;
    if TOTAL = L then                                        --| S'IL NE PEUT PAS L'ETRE, IL GARDE DES OCTETS EN TROP
      HMAP.all.all.E.NAMES := null;                          --| QUE NAMES_SIZE NE COMPTE PAS
      DISPOS_HANDLE( H );
    else
      SET_HANDLE_SIZE( H, LONG( TOTAL - L ) * SYSTEM.STORAGE_UNIT );
    end if;
  exception
    when others => null;
  end;
end       RETIRE_NOM;
--______________________________________________________________________________________________________________________
          procedure           LIT_NOMS            ( FILE :FILE_TYPE; OU :NATURAL; H :HDL; TAILLE :NATURAL ) is  --| LIT LE BLOC DES NOMS (TAILLE > 0) DANS LE BLOC DE H,
                                                             --| VERROUILLE LE TEMPS DE LA LECTURE
  subtype B_ARRAY               is UBYTE_ARRAY( 1 .. TAILLE );
  procedure INPUT_B_ARRAY       is new FILES.INPUT( B_ARRAY );
  ETAT                          : constant HDL_ATTRS          := H_GET_STATE( H );
begin
  HLOCK( H );
  declare
    B                           : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OU );
    INPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end       LIT_NOMS;
--______________________________________________________________________________________________________________________
          procedure           ECRIT_NOMS          ( FILE :FILE_TYPE; OU :NATURAL; H :HDL; TAILLE :NATURAL ) is  --| ECRIT LE BLOC DES NOMS (TAILLE > 0) A OU
  subtype B_ARRAY               is UBYTE_ARRAY( 1 .. TAILLE );
  procedure OUTPUT_B_ARRAY      is new FILES.OUTPUT( B_ARRAY );
  ETAT                          : constant HDL_ATTRS          := H_GET_STATE( H );
begin
  HLOCK( H );
  declare
    B                           : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OU );
    OUTPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end       ECRIT_NOMS;
--|#####################################################################################################################
                                        --        CHARGEMENT
--______________________________________________________________________________________________________________________
          procedure           CHARGE_ROM          ( HMAP :MAPS.HDL; R :SHORT ) is  --| UNE RESSOURCE DE LA "ROM" : SA POIGNEE DESIGNE LES
                                                             --| DONNEES LA OU ELLES SONT. ELLE EST TOUJOURS PRISE
  Z                             : constant ZONE               := GET_ZONE;  --| DANS LA ZONE DU SYSTEME : LA CARTE DE LA "ROM" SERT
  H                             : HDL                         := HMAP.all.all.T( R ).H;  --| A TOUS LES PROGRAMMES, ET UNE POIGNEE PRISE DANS LA
  FLAGS                         : HDL_ATTRS;                 --| ZONE D'UNE APPLICATION Y RESTAIT APRES SA FIN
begin
  if H = null then
    SET_ZONE( SYSTEM_ZONE );
    begin
      H := NEW_EMPTY_HANDLE;
    exception
      when others =>
        SET_ZONE( Z );
        raise;
    end;
    SET_ZONE( Z );
    HMAP.all.all.T( R ).H := H;
  end if;
  H.all := OFFSET_ADDRESS( ROM_DATA'ADDRESS, INT( HMAP.all.all.T( R ).OFS_IN_DATA ) + OCTETS_LONG );
  FLAGS := H_GET_STATE( H );
  FLAGS( INROM )    := TRUE;                                 --| CE N'EST PAS UN BLOC DU TAS
  FLAGS( RESOURCE ) := TRUE;
  H_SET_STATE( H, FLAGS );
end       CHARGE_ROM;
--______________________________________________________________________________________________________________________
          procedure           CHARGE_FICHIER      ( HMAP :MAPS.HDL; R :SHORT ) is  --| LIT UNE RESSOURCE DE SON FICHIER. UNE POIGNEE VIDE
                                                             --| (RESSOURCE PURGEE, OU DEMANDEE SANS CHARGEMENT) EST
  FILE                          : constant FILE_TYPE          := HMAP.all.all.E.R_FILE;  --| REGARNIE : C'EST CELLE QUE LE PROGRAMME DETIENT (ON
  OFS                           : constant NATURAL            := NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA );  --| EN ALLOUAIT UNE AUTRE). LES ATTRIBUTS RES_LOCKED,
  ATTRS                         : constant RES_ATTRS          := HMAP.all.all.T( R ).ATTRS;  --| RES_PURGEABLE ET RES_SYS_HEAP SONT APPLIQUES A
  ANCIENNE                      : constant HDL                := HMAP.all.all.T( R ).H;  --| CHAQUE CHARGEMENT
  TAILLE                        : constant NATURAL            := TAILLE_DISQUE( HMAP, R );
  Z                             : constant ZONE               := GET_ZONE;
  H                             : HDL                         := ANCIENNE;
begin
  if ATTRS( RES_SYS_HEAP ) then
    SET_ZONE( SYSTEM_ZONE );
  end if;
  begin
    if H = null then
      H := NEW_HANDLE( LONG( TAILLE ) * SYSTEM.STORAGE_UNIT );
    else
      SET_HANDLE_SIZE( H, LONG( TAILLE ) * SYSTEM.STORAGE_UNIT );  --| GARNIT UNE POIGNEE VIDE EN GARDANT SES ATTRIBUTS (LOT 6A)
    end if;
  exception
    when others =>
      SET_ZONE( Z );
      raise;
  end;
  SET_ZONE( Z );
  begin
    LIT_CORPS( FILE, OFS, H, TAILLE );
  exception
    when others =>
      if ANCIENNE = null then
        DISPOS_HANDLE( H );
      else
        EMPTY_HANDLE( H );
      end if;
      raise;
  end;
  HMAP.all.all.T( R ).H := H;                                --| LA CARTE A PU BOUGER PENDANT L'ALLOCATION
  H_SET_R_BIT( H );
  if ATTRS( RES_LOCKED ) then
    HLOCK( H );
  end if;
  if ATTRS( RES_PURGEABLE ) and not ATTRS( RES_CHANGED ) then
    HPURGE( H );
  end if;
end       CHARGE_FICHIER;
--______________________________________________________________________________________________________________________
          procedure           CHARGE              ( HMAP :MAPS.HDL; R :SHORT ) is  --| CHARGE LA RESSOURCE SI ELLE NE L'EST PAS
begin
  if HMAP.all.all.T( R ).H /= null and then HMAP.all.all.T( R ).H.all /= NULL_ADDRESS then
    return;
  end if;
  if EST_ROM( HMAP ) then
    CHARGE_ROM( HMAP, R );
  else
    CHARGE_FICHIER( HMAP, R );
  end if;
end       CHARGE;
--______________________________________________________________________________________________________________________
          function            AMENE               ( HMAP :MAPS.HDL; R :SHORT ) return HDL is  --| LA POIGNEE DE LA REFERENCE R, CHARGEE SI SET_RES_LOAD
                                                             --| LE PERMET ; SINON UNE POIGNEE VIDE, QUE LOAD_RESOURCE
  Z                             : constant ZONE               := GET_ZONE;  --| GARNIRA (ON RENDAIT NULL)
  H                             : HDL;
begin
  if GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD then
    CHARGE( HMAP, R );
  elsif HMAP.all.all.T( R ).H = null then
    if EST_ROM( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_SYS_HEAP ) then
      SET_ZONE( SYSTEM_ZONE );
    end if;
    begin
      H := NEW_EMPTY_HANDLE;
    exception
      when others =>
        SET_ZONE( Z );
        raise;
    end;
    SET_ZONE( Z );
    H_SET_R_BIT( H );
    HMAP.all.all.T( R ).H := H;
  end if;
  return HMAP.all.all.T( R ).H;
end       AMENE;
```
