# KALINDA — Lot 6j, le corps de `RESOURCES` (2) : fichiers, recherches, informations

Suite de `KALINDA_LOT_6J_MODULE_1.md`, mêmes conventions. De `CREATE_RES_FILE` à `SIZE_RESOURCE`.

```ada
--|#####################################################################################################################
                                        --        OPENING AND CLOSING RESOURCE FILES
--______________________________________________________________________________________________________________________
          procedure           CREATE_RES_FILE     ( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER ) is  --| CREE UN FICHIER DE RESSOURCES VIDE : L'EN-TETE, LE
                                                             --| POINTEUR DE CARTE, UNE CARTE VIDE A L'OCTET 269 (LA
  RF                            : FILE_TYPE;                 --| CARTE ETAIT A L'OCTET 257, SANS POINTEUR). SI SON
  F_NAME                        : STRING( 1 .. FILE_NAME'LENGTH + 1 );  --| ECRITURE ECHOUE (VOLUME PLEIN), LE FICHIER EST DETRUIT
  RF_H                          : constant RES_FILE_HEADER    := ( IDX_DATA => 257, IDX_MAP => PREMIERE_DONNEE,  --| F_NAME : VARIABLE INTERMEDIAIRE POUR EVITER UN APPEL
                                                                   MAP_LAST => 0, NAMES_LENGTH => 0 );  --| SYSTEM_CONCAT DU COMPILATEUR
  DOSSIER                       : FOLDER                      := IN_FOLDER;
begin
  F_NAME( 1 ) := '#'; F_NAME( 2 .. F_NAME'LAST ) := FILE_NAME;  --| LE "#" DESIGNE LA PARTIE RESSOURCES
  FILES.CREATE( F_NAME, IN_FOLDER );
  begin
    FILES.OPEN( RF, INOUT_FILE, F_NAME, FROM_FOLDER => IN_FOLDER );
    OUTPUT_RES_FILE_HEADER( RF, RF_H );                      --| LE CONTENU COMMENCE APRES 256 OCTETS
    FILES.SET_INDEX( RF, 257 );
    OUTPUT_LONG( RF, RMAP );
    OUTPUT_LONG( RF, PREMIERE_DONNEE );
    OUTPUT_LONG( RF, 0 );
    declare
      subtype A_MAP             is MAPS.OBJET( 2, 1 );       --| CARTE VIDE (BORNES INVERSEES)
      procedure OUTPUT_RES_MAP  is new FILES.OUTPUT( A_MAP );
      AM                        : A_MAP;
    begin
      AM.E.RH_COPY       := RF_H;
      AM.E.R_FILE        := SYS_RES_FILE;                    --| UN FICHIER FERME (LE CHAMP N'ETAIT PAS INITIALISE)
      AM.E.RF_ATTRS      := ( others => FALSE );
      AM.E.FIRST_RES_REF := 2;
      AM.E.NAMES         := null;
      AM.E.NAMES_SIZE    := 0;
      AM.NEXT            := null;
      OUTPUT_RES_MAP( RF, AM );
    end;
    FILES.CLOSE( RF );
  exception
    when others =>
      begin
        if FILES.IS_OPEN( RF ) then
          FILES.CLOSE( RF );
        end if;
        FILES.CAT_DELETE( F_NAME, DOSSIER );
      exception
        when others => null;
      end;
      raise;
  end;
end       CREATE_RES_FILE;
--______________________________________________________________________________________________________________________
          function            VALIDE              ( HMAP :MAPS.HDL; FIN :NATURAL ) return BOOLEAN is  --| LA CARTE LUE A-T-ELLE LA FORME D'UNE CARTE : LES TYPES
                                                             --| PUIS LES REFERENCES, CELLES DE CHAQUE TYPE CONTIGUES
  N                             : constant SHORT              := NB_ELTS( HMAP );  --| ET A LA SUITE, LES DONNEES DANS LE FICHIER ; ET LE
  TN                            : constant LONG               := HMAP.all.all.E.NAMES_SIZE;  --| BLOC DES NOMS (DEJA LU) : UNE SUITE DE CHAINES QUI LE
  NT                            : SHORT;                     --| REMPLIT, CHACUNE DESIGNEE PAR UNE REFERENCE ET UNE
  SUIVANTE                      : SHORT;                     --| SEULE
  K                             : LONG                        := 0;
  NB                            : NATURAL;
begin
  if N = 0 then
    return TN = 0;
  end if;
  NT := HMAP.all.all.E.FIRST_RES_REF - 1;
  if NT < 1 or NT >= N then
    return FALSE;
  end if;
  SUIVANTE := NT + 1;
  for I in SHORT range 1 .. NT loop
    if HMAP.all.all.T( I ).ELT_TYP /= RES_TYP
       or else HMAP.all.all.T( I ).I_FIRST_REF /= SUIVANTE
       or else HMAP.all.all.T( I ).I_LAST_REF < SUIVANTE
       or else HMAP.all.all.T( I ).I_LAST_REF > N then
      return FALSE;
    end if;
    SUIVANTE := HMAP.all.all.T( I ).I_LAST_REF + 1;
  end loop;
  if SUIVANTE /= N + 1 then
    return FALSE;
  end if;
  for R in SHORT range NT + 1 .. N loop
    if HMAP.all.all.T( R ).ELT_TYP /= RES_REF
       or else NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ) < PREMIERE_DONNEE
       or else NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ) + OCTETS_LONG > FIN
       or else HMAP.all.all.T( R ).OFS_IN_NAME < -1
       or else HMAP.all.all.T( R ).OFS_IN_NAME >= TN then
      return FALSE;
    end if;
  end loop;
  while K < TN loop                                          --| CHAQUE CHAINE DU BLOC : NON VIDE, DANS LE BLOC, ET
    if OCTET_NOM( HMAP, K ) = 0 or else K + LONG( OCTET_NOM( HMAP, K ) ) >= TN then  --| DESIGNEE UNE FOIS
      return FALSE;
    end if;
    NB := 0;
    for R in SHORT range NT + 1 .. N loop
      if HMAP.all.all.T( R ).OFS_IN_NAME = K then
        NB := NB + 1;
      end if;
    end loop;
    if NB /= 1 then
      return FALSE;
    end if;
    K := K + LONG( OCTET_NOM( HMAP, K ) ) + 1;
  end loop;
  for R in SHORT range NT + 1 .. N loop                      --| ET CHAQUE DECALAGE EST LE DEBUT D'UNE CHAINE
    if HMAP.all.all.T( R ).OFS_IN_NAME >= 0 then
      K := 0;
      while K < HMAP.all.all.T( R ).OFS_IN_NAME loop
        K := K + LONG( OCTET_NOM( HMAP, K ) ) + 1;
      end loop;
      if K /= HMAP.all.all.T( R ).OFS_IN_NAME then
        return FALSE;
      end if;
    end if;
  end loop;
  return TRUE;
exception
  when CONSTRAINT_ERROR =>
    return FALSE;
end       VALIDE;
--______________________________________________________________________________________________________________________
          procedure           FERME_CARTE         ( HMAP :MAPS.HDL ) is  --| LIBERE LES POIGNEES DES RESSOURCES D'UNE CARTE ET SON
                                                             --| BLOC DES NOMS, LA RETIRE DE LA CHAINE DU PROGRAMME ET
                                                             --| LA DETRUIT
  AGLOBS                        : constant APROG_TASK_GLOBS   := GLOBS( GADR( CUR_TSK ) );
  PREC                          : MAPS.HDL                    := AGLOBS.all.RES_GLOBS.TOP_MAP;
  LA                            : MAPS.HDL                    := HMAP;
  H                             : HDL;
begin
  H := HMAP.all.all.E.NAMES;                                 --| LE BLOC DES NOMS
  HMAP.all.all.E.NAMES      := null;
  HMAP.all.all.E.NAMES_SIZE := 0;
  if H /= null then
    DISPOS_HANDLE( H );
  end if;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    H := HMAP.all.all.T( R ).H;
    HMAP.all.all.T( R ).H := null;
    if H /= null then
      begin
        DISPOS_HANDLE( H );
      exception
        when CONSTRAINT_ERROR => null;                       --| UNE POIGNEE QUE LE PROGRAMME A DEJA DETRUITE
      end;
    end if;
  end loop;
  if PREC = HMAP then
    AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP.all.all.NEXT;
  else
    while PREC /= null and then PREC.all.all.NEXT /= HMAP loop
      PREC := PREC.all.all.NEXT;
    end loop;
    if PREC /= null then
      PREC.all.all.NEXT := HMAP.all.all.NEXT;
    end if;
  end if;
  if AGLOBS.all.RES_GLOBS.CUR_MAP = HMAP then                --| LE FICHIER COURANT DEVIENT CELUI OUVERT AVANT LUI
    AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP.all.all.NEXT;
  end if;
  MAPS.DISPOS_HANDLE( LA );
end       FERME_CARTE;
--______________________________________________________________________________________________________________________
          procedure           OPEN_RES_FILE       ( FILE :in out FILE_TYPE; FILE_NAME :STRING;  --| OUVRE UN FICHIER DE RESSOURCES, QUI DEVIENT LE FICHIER
                                                    IN_FOLDER :FOLDER := NO_FOLDER ) is  --| COURANT. S'IL EST DEJA OUVERT PAR LE PROGRAMME, SON
                                                             --| FILE_TYPE EST RENDU ET LE FICHIER COURANT NE CHANGE
  type BORNES                   is record                    --| PAS (OpenResFile ; ON AVAIT DEUX CARTES POUR UN MEME
                                    PREMIER, DERNIER          : SHORT;  --| FICHIER). EN CAS D'ECHEC, LE FICHIER EST REFERME ET
                                  end record;                --| FILE N'EST PAS TOUCHE : NAME_ERROR S'IL N'EXISTE PAS,
  procedure INPUT_BORNES        is new FILES.INPUT( BORNES );  --| END_ERROR S'IL EST TROP COURT, USE_ERROR S'IL N'A PAS
  AGLOBS                        : constant APROG_TASK_GLOBS   := GLOBS( GADR( CUR_TSK ) );  --| LA FORME D'UN FICHIER DE RESSOURCES
  F                             : FILE_TYPE;
  F_NAME                        : STRING( 1 .. FILE_NAME'LENGTH + 1 );
  RF_H                          : RES_FILE_HEADER;
  MARQUE, IDX, NB, TN           : LONG;
  B                             : BORNES;
  FIN                           : NATURAL;
  HMAP                          : MAPS.HDL                    := AGLOBS.all.RES_GLOBS.TOP_MAP;
  NOMS                          : HDL;
  COURANTE                      : constant MAPS.HDL           := AGLOBS.all.RES_GLOBS.CUR_MAP;
  CHAINEE                       : BOOLEAN                     := FALSE;
begin
  F_NAME( 1 ) := '#'; F_NAME( 2 .. F_NAME'LAST ) := FILE_NAME;
  FILES.OPEN( F, INOUT_FILE, F_NAME, FROM_FOLDER => IN_FOLDER );
  while HMAP /= null loop                                    --| DEJA OUVERT ?
    if not EST_ROM( HMAP ) and then FILES.SAME_FILE( HMAP.all.all.E.R_FILE, F ) then
      FILES.CLOSE( F );
      FILE := HMAP.all.all.E.R_FILE;
      return;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  begin
    FIN := FILES.SIZE( F );
    INPUT_RES_FILE_HEADER( F, RF_H );
    if RF_H.IDX_DATA /= 257 then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    FILES.SET_INDEX( F, 257 );                               --| LA CARTE EST OU LE DIT LE POINTEUR "RMAP"
    INPUT_LONG( F, MARQUE );
    if MARQUE /= RMAP then                                   --| SANS POINTEUR : UN FICHIER D'AVANT CE LOT, RESTE VIDE
      HMAP := MAPS.NEW_HANDLE( 0 );                          --| DEPUIS SA CREATION (CELUI DU VOLUME FA.xz). SA CARTE,
      IDX := 257; NB := 0; TN := 0;                          --| D'UNE AUTRE DISPOSITION, N'EST PAS LUE
      HMAP.all.all.E.RF_ATTRS   := ( others => FALSE );
      HMAP.all.all.E.NAMES      := null;
      HMAP.all.all.E.NAMES_SIZE := 0;
    else
      INPUT_LONG( F, IDX );
      INPUT_LONG( F, NB );
      if NB < 0 or else NB > LONG( SHORT'LAST ) or else IDX < PREMIERE_DONNEE or else IDX > LONG( FIN )
         or else IDX + LONG( OCTETS_CARTE( SHORT( NB ) ) ) > LONG( FIN ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      FILES.SET_INDEX( F, NATURAL( IDX ) );                  --| LES BORNES ECRITES EN TETE DE LA CARTE DOIVENT ETRE
      INPUT_BORNES( F, B );                                  --| CELLES DU BLOC QUI VA LA RECEVOIR
      if ( NB = 0 and ( B.PREMIER /= 2 or B.DERNIER /= 1 ) )
         or ( NB > 0 and ( B.PREMIER /= 1 or LONG( B.DERNIER ) /= NB ) ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      HMAP := MAPS.NEW_HANDLE( NATURAL( NB ) );
      FILES.SET_INDEX( F, NATURAL( IDX ) );
      declare
        subtype A_MAP           is MAPS.OBJET( HMAP.all.all.PREMIER, HMAP.all.all.DERNIER );
        procedure INPUT_RES_MAP is new FILES.INPUT( A_MAP );
      begin
        HLOCK( MAPS.TO_HDL( HMAP ) );
        INPUT_RES_MAP( F, HMAP.all.all );
        HUNLOCK( MAPS.TO_HDL( HMAP ) );
      end;
      TN := HMAP.all.all.E.NAMES_SIZE;                       --| LE BLOC DES NOMS SUIT LA CARTE ; LA POIGNEE ECRITE
      HMAP.all.all.E.NAMES      := null;                     --| DANS LA CARTE N'A PAS DE SENS
      HMAP.all.all.E.NAMES_SIZE := 0;
      if TN < 0 or else TN > LONG( MAX_FICHIER )
         or else IDX + LONG( OCTETS_CARTE( SHORT( NB ) ) ) + TN > LONG( FIN ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      if TN > 0 then
        NOMS := NEW_HANDLE( TN * SYSTEM.STORAGE_UNIT );
        HMAP.all.all.E.NAMES      := NOMS;
        HMAP.all.all.E.NAMES_SIZE := TN;
        LIT_NOMS( F, NATURAL( IDX ) + OCTETS_CARTE( SHORT( NB ) ), NOMS, NATURAL( TN ) );
      end if;
    end if;
    if NB = 0 then
      HMAP.all.all.E.FIRST_RES_REF := 2;
    end if;
    if not VALIDE( HMAP, FIN ) then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop  --| CE QUI N'A DE SENS QU'EN MEMOIRE
      HMAP.all.all.T( R ).H := null;
      HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
    end loop;
    HMAP.all.all.E.R_FILE   := F;
    HMAP.all.all.E.RH_COPY  := ( IDX_DATA => 257, IDX_MAP => IDX, MAP_LAST => SHORT( NB ), NAMES_LENGTH => TN );
    HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
    HMAP.all.all.E.RF_ATTRS( ROM_FILE )    := FALSE;
    HMAP.all.all.NEXT := AGLOBS.all.RES_GLOBS.TOP_MAP;
    AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP;
    AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;
    CHAINEE := TRUE;
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop  --| LES RESSOURCES A PRECHARGER
      if HMAP.all.all.T( R ).ATTRS( RES_PRELOAD ) then
        CHARGE( HMAP, R );
      end if;
    end loop;
  exception
    when others =>
      if CHAINEE then                                        --| UN PRECHARGEMENT A ECHOUE : LA CARTE QUITTE LA CHAINE,
        FERME_CARTE( HMAP );                                 --| ET LE FICHIER COURANT REDEVIENT CELUI D'AVANT
        AGLOBS.all.RES_GLOBS.CUR_MAP := COURANTE;
      elsif HMAP /= null then
        if NOMS /= null then
          DISPOS_HANDLE( NOMS );
        end if;
        MAPS.DISPOS_HANDLE( HMAP );
      end if;
      FILES.CLOSE( F );
      raise;
  end;
  FILE := F;
end       OPEN_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure           CLOSE_RES_FILE      ( FILE :in out FILE_TYPE ) is  --| MET LE FICHIER A JOUR, LIBERE SES RESSOURCES ET LE
                                                             --| FERME. SI LA MISE A JOUR ECHOUE, IL EST FERME QUAND
  HMAP                          : constant MAPS.HDL           := CARTE_DE( FILE );  --| MEME (IL RESTE LISIBLE, DANS SON ETAT D'AVANT) ET
begin                                                        --| L'EXCEPTION EST PROPAGEE (LA VARIABLE DE L'APPELANT,
  if HMAP = null then                                        --| COPIEE, GARDE ALORS SON ANCIENNE VALEUR, QUI NE DESIGNE
    raise RES_F_NOT_FOUND;                                   --| PLUS UN FICHIER OUVERT)
  end if;
  begin
    UPDATE_RES_FILE( FILE );
  exception
    when others =>                                           --| CE QUI A ETE AJOUTE APRES LA CARTE DU FICHIER, ET
      RAMENE( FILE, NATURAL( HMAP.all.all.E.RH_COPY.IDX_MAP )  --| QU'ELLE NE CONNAIT PAS, EST RENDU
                    + OCTETS_CARTE( HMAP.all.all.E.RH_COPY.MAP_LAST )
                    + NATURAL( HMAP.all.all.E.RH_COPY.NAMES_LENGTH ) );
      FERME_CARTE( HMAP );
      FILES.CLOSE( FILE );
      raise;
  end;
  FERME_CARTE( HMAP );
  FILES.CLOSE( FILE );
end       CLOSE_RES_FILE;
--|#####################################################################################################################
                                        --        SETTING THE CURRENT RESOURCE FILE
--______________________________________________________________________________________________________________________
          function            CUR_RES_FILE        return FILE_TYPE is  --| LE FICHIER COURANT ; UN FICHIER FERME SI C'EST LA "ROM"
begin
  return GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP.all.all.E.R_FILE;
end       CUR_RES_FILE;
--______________________________________________________________________________________________________________________
          function            HOME_RES_FILE       ( THE_RESOURCE :HDL ) return FILE_TYPE is  --| LE FICHIER D'UNE RESSOURCE ; UN FICHIER FERME POUR LA
                                                             --| "ROM" ; RES_NOT_FOUND SI CE N'EST PAS UNE RESSOURCE
  HMAP                          : MAPS.HDL;
  R                             : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  return HMAP.all.all.E.R_FILE;
end       HOME_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure           USE_RES_FILE        ( FILE :FILE_TYPE ) is  --| CHOISIT LE FICHIER COURANT, D'OU PARTENT LES RECHERCHES
                                                             --| DE GET_RESOURCE ; UN FICHIER FERME CHOISIT LA "ROM",
                                                             --| UN FICHIER OUVERT QUI N'EST PAS UN FICHIER DE
                                                             --| RESSOURCES DU PROGRAMME LEVE RES_F_NOT_FOUND
  AGLOBS                        : constant APROG_TASK_GLOBS   := GLOBS( GADR( CUR_TSK ) );
  HMAP                          : MAPS.HDL                    := AGLOBS.all.RES_GLOBS.TOP_MAP;
begin
  while HMAP /= null loop
    if ( EST_ROM( HMAP ) and not FILES.IS_OPEN( FILE ) )
       or else ( not EST_ROM( HMAP ) and then HMAP.all.all.E.R_FILE = FILE ) then
      AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;
      return;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  raise RES_F_NOT_FOUND;
end       USE_RES_FILE;
--|#####################################################################################################################
                                        --        GETTING RESOURCE TYPES
--______________________________________________________________________________________________________________________
          procedure           PARCOURS_TYPES      ( STOP :SHORT; NB_TYPES_VUS :out SHORT; THE_TYPE :out RES_TYPE ) is  --| COMPTE LES TYPES DISTINCTS DE TOUS LES FICHIERS OUVERTS
                                                             --| (ON PARTAIT DU FICHIER COURANT), OU S'ARRETE AU STOP-
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;  --| IEME. UN TYPE EST COMPTE LA PREMIERE FOIS QU'IL EST
  NBT                           : SHORT                       := 0;  --| RENCONTRE, SANS LISTE ALLOUEE
  function  DEJA_VU             ( JUSQUA :MAPS.HDL; I :SHORT ) return BOOLEAN is
    M                           : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  begin
    while M /= JUSQUA loop
      if IDX_OF_RES_TYPE( M, JUSQUA.all.all.T( I ).R_TYP ) /= 0 then
        return TRUE;
      end if;
      M := M.all.all.NEXT;
    end loop;
    for K in SHORT range 1 .. I - 1 loop
      if JUSQUA.all.all.T( K ).R_TYP = JUSQUA.all.all.T( I ).R_TYP then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end DEJA_VU;
begin
  THE_TYPE := PAS_DE_TYPE;
  NB_TYPES_VUS := 0;
  while HMAP /= null loop
    for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
      if not DEJA_VU( HMAP, I ) then
        NBT := NBT + 1;
        if NBT = STOP then
          THE_TYPE := HMAP.all.all.T( I ).R_TYP;
          NB_TYPES_VUS := NBT;
          return;
        end if;
      end if;
    end loop;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  NB_TYPES_VUS := NBT;
end       PARCOURS_TYPES;
--______________________________________________________________________________________________________________________
          function            COUNT_TYPES         return SHORT is
  NB                            : SHORT;
  THE_TYPE                      : RES_TYPE;
begin
  PARCOURS_TYPES( SHORT'LAST, NB, THE_TYPE );
  return NB;
end       COUNT_TYPES;
--______________________________________________________________________________________________________________________
          procedure           GET_IND_TYPE        ( THE_TYPE :out RES_TYPE; INDEX :SHORT ) is  --| LE TYPE DE RANG INDEX ; QUATRE CARACTERES NULS HORS
  NB                            : SHORT;                     --| DE 1 .. COUNT_TYPES (LE PARAMETRE N'ETAIT PAS RENDU)
  RT                            : RES_TYPE                    := PAS_DE_TYPE;
begin
  if INDEX >= 1 then
    PARCOURS_TYPES( INDEX, NB, RT );
  end if;
  THE_TYPE := RT;
end       GET_IND_TYPE;
--|#####################################################################################################################
                                        --        GETTING AND DISPOSING OF RESOURCES
--______________________________________________________________________________________________________________________
          procedure           SET_RES_LOAD        ( LOAD :BOOLEAN ) is
begin
  GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD := LOAD;
end       SET_RES_LOAD;
--______________________________________________________________________________________________________________________
          function            COUNT_RESOURCES     ( THE_TYPE :RES_TYPE ) return SHORT is  --| LES RESSOURCES DU TYPE DANS TOUS LES FICHIERS OUVERTS
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  NB_RES                        : SHORT                       := 0;
  I                             : SHORT;
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      NB_RES := NB_RES + ( HMAP.all.all.T( I ).I_LAST_REF - HMAP.all.all.T( I ).I_FIRST_REF + 1 );
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return NB_RES;
end       COUNT_RESOURCES;
--______________________________________________________________________________________________________________________
          function            GET_RESOURCE        ( THE_TYPE :RES_TYPE; THE_ID :SHORT ) return HDL is  --| LA RESSOURCE DE CE TYPE ET DE CET ID, CHERCHEE DU
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;  --| FICHIER COURANT VERS LA "ROM" ; NULL SI ELLE N'EXISTE
  I                             : SHORT;                     --| PAS
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
        if HMAP.all.all.T( R ).ID = THE_ID then
          return AMENE( HMAP, R );
        end if;
      end loop;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end       GET_RESOURCE;
--______________________________________________________________________________________________________________________
          function            GET_IND_RESOURCE    ( THE_TYPE :RES_TYPE; INDEX :RES_IDX ) return HDL is  --| LA RESSOURCE DE RANG INDEX PARMI CELLES DU TYPE, DANS
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;  --| TOUS LES FICHIERS OUVERTS (1 .. COUNT_RESOURCES)
  NB_SEEN                       : SHORT                       := 0;
  I, NB                         : SHORT;
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      NB := HMAP.all.all.T( I ).I_LAST_REF - HMAP.all.all.T( I ).I_FIRST_REF + 1;
      if NB_SEEN + NB >= INDEX then
        return AMENE( HMAP, HMAP.all.all.T( I ).I_FIRST_REF + ( INDEX - NB_SEEN - 1 ) );
      end if;
      NB_SEEN := NB_SEEN + NB;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end       GET_IND_RESOURCE;
--______________________________________________________________________________________________________________________
          function            GET_NAMED_RESOURCE  ( THE_TYPE :RES_TYPE; NAME :STRING ) return HDL is  --| LA PREMIERE RESSOURCE DE CE TYPE QUI PORTE CE NOM (SANS
  HMAP                          : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;  --| SES BLANCS DE FIN, A LA CASSE PRES), CHERCHEE DU FICHIER
  L                             : constant NATURAL            := SANS_BLANCS( NAME );  --| COURANT VERS LA "ROM", DONT LES RESSOURCES N'ONT PAS DE
  I                             : SHORT;                     --| NOM ; NULL SI ELLE N'EXISTE PAS, OU POUR UN NOM VIDE
begin                                                        --| (ON RENDAIT LA PREMIERE RESSOURCE DU TYPE DANS LA "ROM")
  if L = 0 or L > MAX_NOM then
    return null;
  end if;
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
        if PORTE_LE_NOM( HMAP, R, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ) ) then
          return AMENE( HMAP, R );
        end if;
      end loop;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end       GET_NAMED_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           LOAD_RESOURCE       ( THE_RESOURCE :HDL ) is  --| GARNIT UNE POIGNEE DE RESSOURCE VIDE (PURGEE, OU
  HMAP                          : MAPS.HDL;                  --| OBTENUE SANS CHARGEMENT), QUOI QUE DISE SET_RES_LOAD
  R                             : SHORT;                     --| (ELLE NE CHARGEAIT QUE SI LA POIGNEE ETAIT NULLE)
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  CHARGE( HMAP, R );
end       LOAD_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           RELEASE_RESOURCE    ( THE_RESOURCE :HDL ) is  --| LIBERE LA POIGNEE D'UNE RESSOURCE, QUI SERA RELUE A
  HMAP                          : MAPS.HDL;                  --| LA PROCHAINE DEMANDE (LA CARTE GARDAIT LA POIGNEE
  R                             : SHORT;                     --| DETRUITE). SES MODIFICATIONS NON ECRITES SONT PERDUES.
  H                             : HDL                         := THE_RESOURCE;  --| UNE RESSOURCE DE LA "ROM" N'EST PAS LIBEREE : SA
begin                                                        --| POIGNEE SERT A TOUS LES PROGRAMMES
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if EST_ROM( HMAP ) then
    return;
  end if;
  HMAP.all.all.T( R ).H := null;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
  DISPOS_HANDLE( H );
end       RELEASE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure           DETACH_RESOURCE     ( THE_RESOURCE :HDL ) is  --| LA POIGNEE N'EST PLUS UNE RESSOURCE : ELLE EST AU
  HMAP                          : MAPS.HDL;                  --| PROGRAMME, ET LA RESSOURCE SERA RELUE A LA PROCHAINE
  R                             : SHORT;                     --| DEMANDE. REFUSE SI LA RESSOURCE EST MODIFIEE ET PAS
begin                                                        --| ENCORE ECRITE (DetachResource) : RES_ATTR_ERR
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) then
    raise RES_ATTR_ERR;
  end if;
  H_CLR_R_BIT( THE_RESOURCE );
  HMAP.all.all.T( R ).H := null;
end       DETACH_RESOURCE;
--|#####################################################################################################################
                                        --        GETTING RESOURCE INFORMATION
--______________________________________________________________________________________________________________________
          function            UNIQUE_ID           ( THE_TYPE :RES_TYPE ) return SHORT is  --| UN ID QU'AUCUNE RESSOURCE DE CE TYPE NE PORTE DANS LES
                                                             --| FICHIERS OUVERTS (LOT 4C) ; A PARTIR DE 128, LES PLUS
  function  PRIS                ( ID :SHORT ) return BOOLEAN is  --| PETITS ETANT RESERVES AU SYSTEME (INSIDE MACINTOSH I-121)
    HMAP                        : MAPS.HDL                    := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
    I                           : SHORT;
  begin
    while HMAP /= null loop
      I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
      if I > 0 then
        for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
          if HMAP.all.all.T( R ).ID = ID then
            return TRUE;
          end if;
        end loop;
      end if;
      HMAP := HMAP.all.all.NEXT;
    end loop;
    return FALSE;
  end PRIS;
begin
  for ID in SHORT range 128 .. SHORT'LAST loop
    if not PRIS( ID ) then
      return ID;
    end if;
  end loop;
  return 0;
end       UNIQUE_ID;
--______________________________________________________________________________________________________________________
          procedure           GET_RES_INFO        ( THE_RESOURCE :HDL; THE_ID :out SHORT;  --| L'ID, LE TYPE ET LE NOM D'UNE RESSOURCE. LE NOM EST
                                                    THE_TYPE :out RES_TYPE; NAME :out STRING ) is  --| COMPLETE A BLANC (TOUT A BLANC SI ELLE N'EN A PAS),
  HMAP                          : MAPS.HDL;                  --| COUPE S'IL EST PLUS LONG QUE NAME
  R, I                          : SHORT;
  L                             : NATURAL;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  THE_ID   := HMAP.all.all.T( R ).ID;
  THE_TYPE := PAS_DE_TYPE;
  I := TYPE_DE( HMAP, R );
  if I > 0 then
    THE_TYPE := HMAP.all.all.T( I ).R_TYP;
  end if;
  NAME := ( others => ' ' );
  L := LONG_NOM( HMAP, R );
  if L > NAME'LENGTH then
    L := NAME'LENGTH;
  end if;
  for K in 1 .. L loop
    NAME( NAME'FIRST + K - 1 ) := CAR_NOM( HMAP, R, K );
  end loop;
end       GET_RES_INFO;
--______________________________________________________________________________________________________________________
          function            GET_RES_ATTRS       ( THE_RESOURCE :HDL ) return RES_ATTRS is
  HMAP                          : MAPS.HDL;
  R                             : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  return HMAP.all.all.T( R ).ATTRS;
end       GET_RES_ATTRS;
--______________________________________________________________________________________________________________________
          function            SIZE_RESOURCE       ( THE_RESOURCE :HDL ) return NATURAL_LONG is  --| LA TAILLE D'UNE RESSOURCE : CELLE DE SON BLOC SI ELLE
  HMAP                          : MAPS.HDL;                  --| EST CHARGEE, SINON CELLE DU FICHIER OU DE LA "ROM" (UNE
  R                             : SHORT;                     --| RESSOURCE PURGEE AVAIT UNE TAILLE NULLE, ET ON LISAIT
begin                                                        --| LE FICHIER POUR UNE RESSOURCE DE LA "ROM")
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if THE_RESOURCE.all /= NULL_ADDRESS then
    return NATURAL_LONG( GET_HANDLE_SIZE( THE_RESOURCE ) );
  end if;
  if EST_ROM( HMAP ) then
    declare
      LONGUEUR                  : LONG;
                                  for LONGUEUR use at OFFSET_ADDRESS( ROM_DATA'ADDRESS, INT( HMAP.all.all.T( R ).OFS_IN_DATA ) );
    begin
      return NATURAL_LONG( LONGUEUR );
    end;
  end if;
  return NATURAL_LONG( TAILLE_DISQUE( HMAP, R ) );
end       SIZE_RESOURCE;
```
