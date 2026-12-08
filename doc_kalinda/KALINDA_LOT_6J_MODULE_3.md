# KALINDA — Lot 6j, le corps de `RESOURCES` (3) : modifications, mise à jour

Suite de `KALINDA_LOT_6J_MODULE_2.md`, mêmes conventions. De `MODIFIABLE` à `SET_RES_FILE_ATTRS` ; après ce texte vient le `begin` du corps du paquetage (la carte de la « ROM »).

```ada
--|#####################################################################################################################
                                        --        MODIFYING RESOURCES
--______________________________________________________________________________________________________________________
          function            MODIFIABLE          ( HMAP :MAPS.HDL ) return BOOLEAN is  --| UNE CARTE QUE L'ON PEUT CHANGER : NI LA "ROM", NI UN
begin                                                        --| FICHIER EN LECTURE SEULE (MAP_READ_ONLY)
  return HMAP /= null and then not EST_ROM( HMAP ) and then not HMAP.all.all.E.RF_ATTRS( MAP_READ_ONLY );
end       MODIFIABLE;
--______________________________________________________________________________________________________________________
          procedure           SET_RES_INFO        ( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING ) is  --| CHANGE L'ID ET LE NOM D'UNE RESSOURCE (LA ROUTINE ETAIT
  HMAP                          : MAPS.HDL;                  --| VIDE) ; UN NOM VIDE OU A BLANC LUI OTE LE SIEN. LE
  R                             : SHORT;                     --| NOUVEAU NOM EST RANGE A LA FIN DU BLOC, PUIS L'ANCIEN
  L                             : constant NATURAL            := SANS_BLANCS( NAME );  --| EN EST OTE : SI LA PLACE MANQUE (STORAGE_ERROR), RIEN
  ANCIEN, NOUVEAU               : LONG;                      --| N'EST CHANGE. REFUSE (RES_ATTR_ERR) POUR LA "ROM", UN
  MEME                          : BOOLEAN;                   --| FICHIER EN LECTURE SEULE, UNE RESSOURCE PROTEGEE
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_PROTECTED ) then
    raise RES_ATTR_ERR;
  end if;
  if L > MAX_NOM then
    raise CONSTRAINT_ERROR;
  end if;
  MEME := LONG_NOM( HMAP, R ) = L;                           --| LE MEME NOM, CARACTERE POUR CARACTERE : LE BLOC NE
  if MEME then                                               --| CHANGE PAS
    for K in 1 .. L loop
      if CAR_NOM( HMAP, R, K ) /= NAME( NAME'FIRST + K - 1 ) then
        MEME := FALSE;
      end if;
    end loop;
  end if;
  if not MEME then
    ANCIEN := HMAP.all.all.T( R ).OFS_IN_NAME;
    AJOUTE_NOM( HMAP, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ), NOUVEAU );
    HMAP.all.all.T( R ).OFS_IN_NAME := NOUVEAU;
    RETIRE_NOM( HMAP, ANCIEN );                              --| CORRIGE AUSSI LE DECALAGE DU NOUVEAU NOM
  end if;
  HMAP.all.all.T( R ).ID := THE_ID;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
end       SET_RES_INFO;
--______________________________________________________________________________________________________________________
          procedure           SET_RES_ATTRS       ( THE_RESOURCE :HDL; ATTRS :RES_ATTRS ) is  --| CHANGE LES ATTRIBUTS D'UNE RESSOURCE, SAUF RES_CHANGED
  HMAP                          : MAPS.HDL;                  --| (C'EST CHANGED_RESOURCE QUI LE POSE). ILS SERONT ECRITS
  R                             : SHORT;                     --| PAR UPDATE_RES_FILE, ET APPLIQUES A LA POIGNEE AU
  MODIFIEE                      : BOOLEAN;                   --| PROCHAIN CHARGEMENT. RES_ATTR_ERR POUR LA "ROM"
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) then
    raise RES_ATTR_ERR;
  end if;
  MODIFIEE := HMAP.all.all.T( R ).ATTRS( RES_CHANGED );
  HMAP.all.all.T( R ).ATTRS := ATTRS;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := MODIFIEE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
end       SET_RES_ATTRS;
--______________________________________________________________________________________________________________________
          procedure           CHANGED_RESOURCE    ( THE_RESOURCE :HDL ) is  --| LA RESSOURCE A ETE MODIFIEE EN MEMOIRE : ELLE SERA
  HMAP                          : MAPS.HDL;                  --| ECRITE PAR UPDATE_RES_FILE OU WRITE_RESOURCE. D'ICI LA
  R                             : SHORT;                     --| ELLE N'EST PLUS PURGEABLE : MEMORY N'AVERTIT PAS D'UNE
begin                                                        --| PURGE, ET LA RESSOURCE PURGEE ETAIT ECRITE AVEC UNE
  CHERCHE_REF( THE_RESOURCE, HMAP, R );                      --| TAILLE NULLE. RES_ATTR_ERR POUR LA "ROM", UNE RESSOURCE
  if HMAP = null then                                        --| PROTEGEE, UNE POIGNEE VIDE
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_PROTECTED )
     or else THE_RESOURCE.all = NULL_ADDRESS then
    raise RES_ATTR_ERR;
  end if;
  HNO_PURGE( THE_RESOURCE );
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := TRUE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED )   := TRUE;          --| (LOT 4C ; INSIDE MACINTOSH I-123)
end       CHANGED_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           ADD_REF             ( THE_MAP :MAPS.HDL; TYP :RES_TYPE; NAME :STRING;  --| AJOUTE UNE REFERENCE DE RESSOURCE DU TYPE TYP A LA CARTE.
                                                    R_INDEX :out SHORT ) is  --| UN TYPE NOUVEAU EST AJOUTE AUX TYPES, SA REFERENCE A
                                                             --| LA FIN ; SINON LA REFERENCE SUIT CELLES DE SON TYPE.
  N                             : constant NATURAL            := MAPS.GET_HANDLE_SIZE( THE_MAP );  --| SON NOM (DEJA SANS BLANCS DE FIN) EST RANGE A LA FIN
  NT                            : NATURAL                     := NATURAL( NB_TYPES( THE_MAP ) );  --| DU BLOC DES NOMS, ET SON DECALAGE NOTE DANS LA
  IT                            : NATURAL                     := 0;  --| REFERENCE (-1 SANS NOM), COMME EN 2009. LA CARTE EST
  AJOUT                         : NATURAL;                   --| RECONSTRUITE A COTE, PUIS RECOPIEE APRES RETAILLE (LE
  R                             : NATURAL;                   --| BLOC PEUT BOUGER) ; SI LA PLACE MANQUE (STORAGE_ERROR),
  OFS_NOM                       : LONG;                      --| LA CARTE ET LE BLOC DES NOMS SONT INTACTS
  NOUVELLE_REF                  : MAP_ELT                     := ( ELT_TYP => RES_REF, ID => 0, OFS_IN_NAME => -1,
                                                                   ATTRS => ( others => FALSE ), OFS_IN_DATA => 0, H => null );
begin
  AJOUTE_NOM( THE_MAP, NAME, OFS_NOM );
  NOUVELLE_REF.OFS_IN_NAME := OFS_NOM;
  for I in 1 .. NT loop
    if THE_MAP.all.all.T( SHORT( I ) ).R_TYP = TYP then
      IT := I;
    end if;
  end loop;
  if IT = 0 then AJOUT := 2; else AJOUT := 1; end if;
  declare
    ANCIEN                      : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    NOUVEAU                     : MAP_ELTS_ARRAY( 1 .. SHORT( N + AJOUT ) );
  begin
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := THE_MAP.all.all.T( I );
    end loop;
    if IT = 0 then                                           --| UN TYPE DE PLUS, APRES LES AUTRES : TOUTES LES
      for I in 1 .. NT loop                                  --| REFERENCES RECULENT D'UN RANG
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
        NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
      end loop;
      R := N + 2;
      NOUVEAU( SHORT( NT + 1 ) ) := ( ELT_TYP => RES_TYP, R_TYP => TYP,
                                      I_FIRST_REF => RES_IDX( R ), I_LAST_REF => RES_IDX( R ) );
      for I in NT + 1 .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      NT := NT + 1;
    else                                                     --| UNE REFERENCE DE PLUS APRES CELLES DE SON TYPE
      R := NATURAL( ANCIEN( SHORT( IT ) ).I_LAST_REF ) + 1;
      for I in 1 .. NT loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        if I = IT then
          NOUVEAU( SHORT( I ) ).I_LAST_REF := RES_IDX( R );
        elsif NATURAL( NOUVEAU( SHORT( I ) ).I_FIRST_REF ) >= R then
          NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
          NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
        end if;
      end loop;
      for I in NT + 1 .. R - 1 loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      for I in R .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
    end if;
    begin
      MAPS.SET_HANDLE_SIZE( THE_MAP, N + AJOUT );
    exception
      when others =>
        RETIRE_NOM( THE_MAP, OFS_NOM );                      --| LE NOM QUI VIENT D'ETRE RANGE EST LE DERNIER DU BLOC
        raise;
    end;
    for I in NOUVEAU'RANGE loop
      THE_MAP.all.all.T( I ) := NOUVEAU( I );
    end loop;
  end;
  THE_MAP.all.all.E.FIRST_RES_REF := SHORT( NT + 1 );
  THE_MAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  R_INDEX := SHORT( R );
end       ADD_REF;
--______________________________________________________________________________________________________________________
          procedure           ADD_RESOURCE        ( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is  --| LA POIGNEE DEVIENT UNE RESSOURCE DU FICHIER COURANT. SA
                                                             --| DONNEE EST ECRITE TOUT DE SUITE, A LA FIN DU FICHIER
  HMAP                          : constant MAPS.HDL           := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;  --| (UN VOLUME PLEIN SE VOIT ICI : USE_ERROR, ET RIEN
  L                             : constant NATURAL            := SANS_BLANCS( NAME );  --| N'EST CHANGE) ; LA CARTE ET LE NOM LE SERONT PAR
  R                             : SHORT;                     --| UPDATE_RES_FILE. REFUSE (ADD_RES_FAILED) : POIGNEE
  OFS, AVANT, TAILLE            : NATURAL;                   --| NULLE, VIDE OU DEJA RESSOURCE, FICHIER COURANT "ROM"
begin                                                        --| OU EN LECTURE SEULE. UN NOM DE PLUS DE 255 CARACTERES :
  if THE_DATA = null or else THE_DATA.all = NULL_ADDRESS or else IS_RESOURCE( THE_DATA )  --| CONSTRAINT_ERROR
     or else not MODIFIABLE( HMAP ) then
    raise ADD_RES_FAILED;
  end if;
  if L > MAX_NOM then
    raise CONSTRAINT_ERROR;
  end if;
  AVANT  := FILES.SIZE( HMAP.all.all.E.R_FILE );
  TAILLE := NATURAL( GET_HANDLE_SIZE( THE_DATA ) );
  AJOUTE_CORPS( HMAP, THE_DATA, TAILLE, OFS );
  begin
    ADD_REF( HMAP, THE_TYPE, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ), R );
  exception
    when others =>
      RAMENE( HMAP.all.all.E.R_FILE, AVANT );
      raise;
  end;
  HMAP.all.all.T( R ).ID          := THE_ID;
  HMAP.all.all.T( R ).H           := THE_DATA;
  HMAP.all.all.T( R ).OFS_IN_DATA := BITS24( OFS );
  H_SET_R_BIT( THE_DATA );
end       ADD_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           RMVE_RESOURCE       ( THE_RESOURCE :HDL ) is  --| RETIRE UNE RESSOURCE DE SA CARTE (LOT 4C) : SA
                                                             --| REFERENCE, SON NOM, SON TYPE S'IL N'EN A PLUS. LA POIGNEE
  HMAP                          : MAPS.HDL;                  --| N'EST PLUS UNE RESSOURCE (L'APPELANT LA LIBERE) ; LA
  R_INDEX                       : SHORT;                     --| PLACE DE LA DONNEE EST RENDUE PAR UPDATE_RES_FILE.
begin                                                        --| RMV_RES_FAILED POUR LA "ROM", UN FICHIER EN LECTURE
  CHERCHE_REF( THE_RESOURCE, HMAP, R_INDEX );                --| SEULE, UNE RESSOURCE PROTEGEE
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R_INDEX ).ATTRS( RES_PROTECTED ) then
    raise RMV_RES_FAILED;
  end if;
  declare
    N                           : constant NATURAL            := MAPS.GET_HANDLE_SIZE( HMAP );
    NT                          : constant NATURAL            := NATURAL( NB_TYPES( HMAP ) );
    R                           : constant NATURAL            := NATURAL( R_INDEX );
    IT                          : constant NATURAL            := NATURAL( TYPE_DE( HMAP, R_INDEX ) );
    OFS_NOM                     : constant LONG               := HMAP.all.all.T( R_INDEX ).OFS_IN_NAME;
    RETRAIT                     : NATURAL                     := 1;  --| 2 SI SON TYPE DISPARAIT AVEC ELLE
    ANCIEN                      : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    function  DEBUT             ( X :RES_IDX ) return RES_IDX is  --| NOUVEL INDICE D'UNE PREMIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) > R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end DEBUT;
    function  FIN               ( X :RES_IDX ) return RES_IDX is  --| NOUVEL INDICE D'UNE DERNIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) >= R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end FIN;
  begin
    MEMORY.H_CLR_R_BIT( THE_RESOURCE );
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := HMAP.all.all.T( I );
    end loop;
    if ANCIEN( SHORT( IT ) ).I_FIRST_REF = ANCIEN( SHORT( IT ) ).I_LAST_REF then
      RETRAIT := 2;
    end if;
    declare
      NOUVEAU                   : MAP_ELTS_ARRAY( 1 .. SHORT( N - RETRAIT ) );
      K                         : SHORT                       := 0;
    begin
      for I in 1 .. NT loop
        if RETRAIT = 1 or I /= IT then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
          NOUVEAU( K ).I_FIRST_REF := DEBUT( ANCIEN( SHORT( I ) ).I_FIRST_REF );
          NOUVEAU( K ).I_LAST_REF  := FIN( ANCIEN( SHORT( I ) ).I_LAST_REF );
        end if;
      end loop;
      if N = RETRAIT then                                    --| LA CARTE EST VIDE : COMME CELLE D'UN FICHIER NEUF (ON
        HMAP.all.all.E.FIRST_RES_REF := 2;                   --| POSAIT 1, ET UPDATE_RES_FILE LISAIT UN ELEMENT QUI
      else                                                   --| N'EXISTE PAS)
        HMAP.all.all.E.FIRST_RES_REF := K + 1;
      end if;
      for I in NT + 1 .. N loop
        if I /= R then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
        end if;
      end loop;
      MAPS.SET_HANDLE_SIZE( HMAP, N - RETRAIT );
      for I in NOUVEAU'RANGE loop
        HMAP.all.all.T( I ) := NOUVEAU( I );
      end loop;
    end;
    RETIRE_NOM( HMAP, OFS_NOM );                             --| PLUS AUCUNE REFERENCE NE DESIGNE SON NOM
    HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  end;
end       RMVE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           ECRIT_REF           ( HMAP :MAPS.HDL; R :SHORT ) is  --| ECRIT UNE RESSOURCE MODIFIEE : A SA PLACE SI ELLE
                                                             --| TIENT DANS L'ANCIENNE, SINON A LA FIN DU FICHIER. ELLE
  H                             : constant HDL                := HMAP.all.all.T( R ).H;  --| REDEVIENT PURGEABLE SI SON ATTRIBUT LE DIT. UNE POIGNEE
  TAILLE, OFS                   : NATURAL;                   --| VIDE N'EST PAS ECRITE (ELLE L'ETAIT, AVEC UNE TAILLE
begin                                                        --| NULLE), NI UNE RESSOURCE PROTEGEE
  if not HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) or HMAP.all.all.T( R ).ATTRS( RES_PROTECTED ) then
    return;
  end if;
  if H = null or else H.all = NULL_ADDRESS then
    return;
  end if;
  TAILLE := NATURAL( GET_HANDLE_SIZE( H ) );
  if TAILLE <= TAILLE_DISQUE( HMAP, R ) then
    ECRIT_CORPS( HMAP.all.all.E.R_FILE, NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ), H, TAILLE );
  else
    AJOUTE_CORPS( HMAP, H, TAILLE, OFS );
    HMAP.all.all.T( R ).OFS_IN_DATA := BITS24( OFS );
  end if;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED )   := TRUE;
  if HMAP.all.all.T( R ).ATTRS( RES_PURGEABLE ) then
    HPURGE( H );
  end if;
end       ECRIT_REF;
--______________________________________________________________________________________________________________________
          procedure           ECRIT_CARTE         ( HMAP :MAPS.HDL ) is  --| TASSE LES DONNEES ET ECRIT LA CARTE (COMPACT_RES_FILE
                                                             --| ETAIT VIDE). 1) LA TAILLE ET LA PLACE FINALE DE CHAQUE
  FILE                          : constant FILE_TYPE          := HMAP.all.all.E.R_FILE;  --| DONNEE, DANS L'ORDRE DU FICHIER ; SI LE FICHIER DOIT
  N                             : constant SHORT              := NB_ELTS( HMAP );  --| GRANDIR, IL LE FAIT MAINTENANT : UN VOLUME PLEIN LEVE
  NT                            : constant SHORT              := NB_TYPES( HMAP );  --| USE_ERROR AVANT QUE RIEN NE SOIT TOUCHE. 2) LES
  NR                            : constant SHORT              := N - NT;  --| DONNEES GLISSENT VERS LE BAS, LA CARTE EST ECRITE A
  AVANT                         : constant NATURAL            := FILES.SIZE( FILE );  --| LEUR SUITE, SANS ADRESSE NI INDICATEUR DE MEMOIRE,
  ORDRE                         : array ( SHORT range 1 .. NR ) of SHORT;  --| PUIS LES NOMS, LE POINTEUR, ET LE FICHIER EST COUPE
  TAILLES                       : array ( SHORT range 1 .. NR ) of NATURAL;
  POIGNEES                      : array ( SHORT range 1 .. NR ) of HDL;
  MODIFIEES                     : array ( SHORT range 1 .. NR ) of BOOLEAN;
  SUIVANTE                      : constant MAPS.HDL           := HMAP.all.all.NEXT;
  ATTRS                         : constant RES_FILE_ATTRS     := HMAP.all.all.E.RF_ATTRS;
  NOMS                          : constant HDL                := HMAP.all.all.E.NAMES;  --| LE BLOC DES NOMS EST ECRIT APRES LA CARTE
  TN                            : constant NATURAL            := NATURAL( HMAP.all.all.E.NAMES_SIZE );
  POS                           : NATURAL                     := PREMIERE_DONNEE;
  TOTAL                         : NATURAL;
  X                             : SHORT;
  J                             : SHORT;
  procedure RETABLIT is
  begin
    for I in SHORT range 1 .. NR loop
      HMAP.all.all.T( NT + I ).H := POIGNEES( I );
      HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED ) := MODIFIEES( I );
    end loop;
    HMAP.all.all.NEXT       := SUIVANTE;
    HMAP.all.all.E.R_FILE   := FILE;
    HMAP.all.all.E.RF_ATTRS := ATTRS;
    HMAP.all.all.E.NAMES    := NOMS;
    HUNLOCK( MAPS.TO_HDL( HMAP ) );
  end RETABLIT;
begin
  for I in SHORT range 1 .. NR loop                          --| LES REFERENCES, TRIEES PAR PLACE DANS LE FICHIER
    ORDRE( I ) := NT + I;
  end loop;
  for I in SHORT range 2 .. NR loop
    X := ORDRE( I );
    J := I;
    while J > 1 and then HMAP.all.all.T( ORDRE( J - 1 ) ).OFS_IN_DATA > HMAP.all.all.T( X ).OFS_IN_DATA loop
      ORDRE( J ) := ORDRE( J - 1 );
      J := J - 1;
    end loop;
    ORDRE( J ) := X;
  end loop;
  for I in SHORT range 1 .. NR loop
    TAILLES( I ) := TAILLE_DISQUE( HMAP, ORDRE( I ) );
    if NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ) < POS then  --| DEUX DONNEES QUI SE RECOUVRENT
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    POS := POS + OCTETS_LONG + TAILLES( I );
  end loop;
  TOTAL := POS + OCTETS_CARTE( N ) + TN;
  if TOTAL > AVANT then
    FILES.SET_SIZE( FILE, TOTAL );
  end if;
  POS := PREMIERE_DONNEE;
  for I in SHORT range 1 .. NR loop
    if NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ) /= POS then
      DEPLACE( FILE, NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ), POS, OCTETS_LONG + TAILLES( I ) );
      HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA := BITS24( POS );
    end if;
    POS := POS + OCTETS_LONG + TAILLES( I );
  end loop;
  HMAP.all.all.E.RH_COPY := ( IDX_DATA => 257, IDX_MAP => LONG( POS ), MAP_LAST => N, NAMES_LENGTH => LONG( TN ) );
  for I in SHORT range 1 .. NR loop                          --| L'IMAGE ECRITE N'A NI POIGNEE, NI CHAINAGE, NI
    POIGNEES( I )  := HMAP.all.all.T( NT + I ).H;            --| FICHIER, NI INDICATEUR DE MODIFICATION
    MODIFIEES( I ) := HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED );
    HMAP.all.all.T( NT + I ).H := null;
    HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED ) := FALSE;
  end loop;
  HMAP.all.all.NEXT     := null;
  HMAP.all.all.E.R_FILE := SYS_RES_FILE;
  HMAP.all.all.E.NAMES  := null;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_COMPACT ) := FALSE;
  HLOCK( MAPS.TO_HDL( HMAP ) );
  declare
    subtype A_MAP               is MAPS.OBJET( HMAP.all.all.PREMIER, HMAP.all.all.DERNIER );
    procedure OUTPUT_RES_MAP    is new FILES.OUTPUT( A_MAP );
  begin
    SET_INDEX( FILE, POS );
    OUTPUT_RES_MAP( FILE, HMAP.all.all );
  exception
    when others =>
      RETABLIT;
      raise;
  end;
  RETABLIT;
  if TN > 0 then
    ECRIT_NOMS( FILE, POS + OCTETS_CARTE( N ), NOMS, TN );
  end if;
  SET_INDEX( FILE, 257 );
  OUTPUT_LONG( FILE, RMAP );
  OUTPUT_LONG( FILE, LONG( POS ) );
  OUTPUT_LONG( FILE, LONG( N ) );
  if FILES.SIZE( FILE ) > TOTAL then
    FILES.SET_SIZE( FILE, TOTAL );
  end if;
end       ECRIT_CARTE;
--______________________________________________________________________________________________________________________
          procedure           UPDATE_RES_FILE     ( FILE :in out FILE_TYPE ) is  --| ECRIT LES RESSOURCES MODIFIEES ET LA CARTE, SI ELLE A
                                                             --| CHANGE, PUIS VIDE LES TAMPONS DU FICHIER. RIEN N'EST
  HMAP                          : constant MAPS.HDL           := CARTE_DE( FILE );  --| ECRIT POUR UN FICHIER EN LECTURE SEULE. SI L'ECRITURE
begin                                                        --| ECHOUE, LA CARTE RESTE "CHANGEE" : ON PEUT RECOMMENCER
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  if not HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) or HMAP.all.all.E.RF_ATTRS( MAP_READ_ONLY ) then
    return;
  end if;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    ECRIT_REF( HMAP, R );
  end loop;
  ECRIT_CARTE( HMAP );
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_COMPACT ) := FALSE;
  FILES.FLUSH_FILE( FILE );
end       UPDATE_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure           WRITE_RESOURCE      ( THE_RESOURCE :HDL ) is  --| ECRIT TOUT DE SUITE UNE RESSOURCE MODIFIEE
  HMAP                          : MAPS.HDL;
  R                             : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if MODIFIABLE( HMAP ) then
    ECRIT_REF( HMAP, R );
  end if;
end       WRITE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           SET_RES_PURGE       ( INSTALL :BOOLEAN ) is  --| SANS OBJET : UNE RESSOURCE MODIFIEE N'EST PAS
begin null;                                                  --| PURGEABLE TANT QU'ELLE N'EST PAS ECRITE
end       SET_RES_PURGE;                                     --| (CHANGED_RESOURCE)
--|#####################################################################################################################
                                        --        ADVANCED ROUTINES
--______________________________________________________________________________________________________________________
          function            GET_RES_FILE_ATTRS  ( FILE :FILE_TYPE ) return RES_FILE_ATTRS is
  HMAP                          : constant MAPS.HDL           := CARTE_DE( FILE );
begin
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  return HMAP.all.all.E.RF_ATTRS;
end       GET_RES_FILE_ATTRS;
--______________________________________________________________________________________________________________________
          procedure           SET_RES_FILE_ATTRS  ( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS ) is  --| ROM_FILE N'EST PAS UN ATTRIBUT QUE L'ON POSE
  HMAP                          : constant MAPS.HDL           := CARTE_DE( FILE );
begin
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  HMAP.all.all.E.RF_ATTRS := ATTRS;
  HMAP.all.all.E.RF_ATTRS( ROM_FILE ) := FALSE;
end       SET_RES_FILE_ATTRS;
--|#####################################################################################################################
```
