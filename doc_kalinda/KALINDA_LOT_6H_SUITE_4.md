# KALINDA — Lot 6h, suite (4) : les blocs de `SYNC` (fin), des B-arbres, du cache et des scripts

Suite de `KALINDA_LOT_6H_SUITE_3.md`. Les sections 6h.1 à 6h.9 sont dans `KALINDA_LOT_6H.md`.

## `src/impl_sys/kalinda-files-impl-sync.adb` (suite)

### `SYNC_DELETE` d'un fichier ouvert (6h.3, 6h.8)

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 794–810 après le lot 6g. **Ancre :** `is`

Bloc à remplacer :
```ada
is                                                           --| DETRUIRE UN FICHIER OUVERT : LE FERMER PUIS LE DETRUIRE
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  declare
    FC                        : FCB                         renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
    FOLD            : constant FOLDER   := ( FILE.VOL, FC.IOWNER );  --| RELEVES AVANT LA FERMETURE, QUI REND LE FCB
    NAM                       : FILNAM            := FC.NAM;
  begin
    if NAM.LEN > 0 and then NAM.S( 1 ) = '#' then            --| PARTIE RESSOURCE OUVERTE SOUS "#NOM" : LE FICHIER EST NOM
      NAM.S( 1 .. 30 ) := NAM.S( 2 .. 31 );
      NAM.S( 31 )      := ' ';
      NAM.LEN          := NAM.LEN - 1;
    end if;
    SYNC_CLOSE ( FILE );                                     --| SANS REPRENDRE LE VERROU DU VOLUME (CLOSE LE REPRENAIT :
    SYNC_DELETE( FOLD, NAM, FILE_ELT );                      --| BLOCAGE ; LE FCB ETAIT LU APRES SA LIBERATION)
  end;
```
Bloc à insérer :
```ada
is                                                           --| DETRUIRE UN FICHIER OUVERT : LE FERMER PUIS LE DETRUIRE
  VT                          : VOLS.TABLE_ELEMENTS         renames VCB( FILE.VOL ).HVOL.all.all.T;
  FOLD              : constant FOLDER   := ( FILE.VOL, VT( FILE.IDX ).IOWNER );  --| RELEVES AVANT LA FERMETURE, QUI REND LE FCB
  NAM                         : constant FILNAM   := VT( FILE.IDX ).NAM;  --| LOT 6H : LE NOM DE L'ELEMENT OUVERT, TEL QUEL ("#NOM" PERDAIT
  IFIL                        : constant FIL_ID   := VT( FILE.IDX ).IFIL;  --| SON "#" : C'EST UN AUTRE ELEMENT, "NOM", QUI ETAIT DETRUIT)
  F                           : OFILE_NUMBER      := VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;
begin
  while F /= 0 loop                                          --| LOT 6H : UN AUTRE CHEMIN D'ACCES L'OUVRE : REFUS (fBsyErr)
    if F /= FILE.IDX and then VT( F ).IFIL = IFIL then       --| AVANT DE FERMER (LE FICHIER ETAIT FERME, PUIS LE REFUS
      raise IO_EXCEPTIONS.USE_ERROR;                         --| VENAIT)
    end if;
    F := VT( F ).NEXT;
  end loop;
  SYNC_CLOSE ( FILE );                                       --| SANS REPRENDRE LE VERROU DU VOLUME (CLOSE LE REPRENAIT :
  SYNC_DELETE( FOLD, NAM, FILE_ELT );                        --| BLOCAGE ; LE FCB ETAIT LU APRES SA LIBERATION)
```


### `ALLONGE`, `RACCOURCIT`, `SYNC_SET_INDEX` (6h.6)

`ALLONGE` et `RACCOURCIT` sont nouvelles ; `SYNC_SET_INDEX` (lignes 816 à 830) ne fait plus que poser la marque. Les trois, à la place de l'ancienne `SYNC_SET_INDEX` :

```ada
          procedure                     ALLONGE                                 ( FILE :FILE_TYPE;
                                                                                  LEOF :LONG )
is                                                           --| LOT 6H : PORTER LA FIN LOGIQUE A LEOF, EN ALLOUANT CE QUI
  FC                          : FCB               renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );  --| MANQUE A LA FIN PHYSIQUE ; USE_ERROR, RIEN DE CHANGE, SI LE
begin                                                        --| VOLUME EST PLEIN
  if LEOF > FC.PEOF then
    declare
      PLUS                    : POSITIVE          := POSITIVE( LEOF - FC.PEOF );
    begin
      SYNC_ALLOCATE( FILE, PLUS, CONTIGUS=> TRUE );
    end;
  end if;
  FC.LEOF := LEOF;
  FC.FLAGS( FILECHANGED ) := TRUE;
  PARTAGE( FILE );

end       ALLONGE;
          -------

                                        ----------
          procedure                     RACCOURCIT                              ( FILE :FILE_TYPE;
                                                                                  LEOF :LONG )
is                                                           --| LOT 6H : RENDRE AU VOLUME LES BLOCS AU-DELA DE LEOF, ARRONDI
  FC                          : FCB               renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );  --| AU GROUPE D'ALLOCATION (COMME SetEOF ; SET_SIZE NE RENDAIT
  DVI                         : DSK_VOL_INFO      renames VCB( FILE.VOL ).DSK_INFO;  --| RIEN). LES TRIPLETS DE L'ARBRE DES EXTENSIONS SONT PRIS DU
  OCTETS_ALB                  : constant LONG     := LONG( DVI.INFO.LOB_IN_ALB ) * LONG( TYPES.DISK_BLOC'LENGTH );  --| DERNIER AU PREMIER, PUIS LE TRIPLET DU FCB
  GARDE                       : LONG              := ( LEOF + OCTETS_ALB - 1 ) / OCTETS_ALB;  --| BLOCS D'ALLOCATION GARDES

  procedure COUPE ( XTT :in out XTTRIPLE; DEBUT :LONG ) is   --| LE TRIPLET XTT COMMENCE APRES DEBUT BLOCS DU FICHIER :
    CUMUL                     : LONG              := DEBUT;  --| RENDRE CE QUI DEPASSE GARDE
    TAILLE                    : LONG;
  begin
    for I in IXT loop
      TAILLE := LONG( XTT( I ).SIZE );
      if TAILLE > 0 then
        if CUMUL >= GARDE then                               --| EXTENSION ENTIERE
          LIBERE_EXTENSION( FILE.VOL, XTT( I ) );
          XTT( I ) := ( 1, 0 );
        elsif CUMUL + TAILLE > GARDE then                    --| SA FIN
          LIBERE_EXTENSION( FILE.VOL, ( XTT( I ).STARTALB + ALB_SIZ( GARDE - CUMUL ), FALB_SIZ( CUMUL + TAILLE - GARDE ) ) );
          XTT( I ).SIZE := FALB_SIZ( GARDE - CUMUL );
        end if;
        CUMUL := CUMUL + TAILLE;
      end if;
    end loop;
  end COUPE;

begin
  if FC.ALLOC > 1 then
    GARDE := ( GARDE + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;
  if GARDE * OCTETS_ALB >= FC.PEOF then                      --| RIEN A RENDRE
    return;
  end if;
  loop                                                       --| LE DERNIER TRIPLET DU FICHIER DANS L'ARBRE, S'IL EN A
    declare
      TROUVEE                 : XTKEY;
      XTT                     : XTTRIPLE;
      DEBUT                   : LONG;
    begin
      XTTREES.BTFIND( DVI.XTTREE, ( FC.DATAFORK, FC.IFIL, FALB'LAST ), TROUVEE, XTT );
      exit when TROUVEE.DATAFORK /= FC.DATAFORK or TROUVEE.IFIL /= FC.IFIL;
      DEBUT := LONG( TROUVEE.XT0_STARTALBF ) - 1;
      COUPE( XTT, DEBUT );
      if DEBUT >= GARDE then                                 --| TOUT ENTIER AU-DELA : LE TRIPLET QUITTE L'ARBRE
        XTTREES.BTDELETE( DVI.XTTREE, TROUVEE );
      else                                                   --| IL PORTE LA NOUVELLE FIN : LES PRECEDENTS SONT GARDES
        XTTREES.BTMODIFY( DVI.XTTREE, TROUVEE, XTT );
        exit;
      end if;
    exception
      when XTTREES.LEAFNOTFOUND => exit;
    end;
  end loop;
  COUPE( FC.EXT, 0 );
  FC.PEOF := GARDE * OCTETS_ALB;
  FC.FLAGS( FILECHANGED ) := TRUE;

end       RACCOURCIT;
          ----------
                                        --------------
          procedure                     SYNC_SET_INDEX                          ( FILE :FILE_TYPE;
                                                                                  TO :NATURAL )
is                                                           --| LOT 6H : LA MARQUE EST POSEE, SANS PLUS. AU-DELA DE LA FIN,
begin                                                        --| SET_INDEX ALLOUAIT ( TO - FIN ) OCTETS A CHAQUE APPEL, SANS
  VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MARK := LONG( TO );  --| REGARDER LA FIN PHYSIQUE : L'ECRITURE QUI SUIT ALLOUE CE
                                                             --| QU'IL FAUT
end       SYNC_SET_INDEX;
```

### `SYNC_OUTPUT`, `SYNC_SET_SIZE` (6h.6)

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 902–903 après le lot 6g. **Ancre :** `if NEW_MARK > NATURAL( FC.LEOF ) then SYNC_SET_SIZE( FILE, NEW_MARK );`

Bloc à remplacer :
```ada
  if NEW_MARK > NATURAL( FC.LEOF ) then SYNC_SET_SIZE( FILE, NEW_MARK );
  end if;
```
Bloc à insérer :
```ada
  if NEW_MARK > NATURAL( FC.LEOF ) then                      --| LOT 6H : ALLONGER D'ABORD ; SI LE VOLUME EST PLEIN, USE_ERROR
    ALLONGE( FILE, LONG( NEW_MARK ) );                       --| SANS AVOIR RIEN ECRIT (SET_SIZE RAMENERAIT ICI LES MARQUES
  end if;                                                    --| DES AUTRES CHEMINS D'ACCES)
  FC.FLAGS( FILECHANGED ) := TRUE;
```


`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 929–945 après le lot 6g. **Ancre :** `is`

Bloc à remplacer :
```ada
is
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC                        : FCB               renames VCB(FILE.VOL).HVOL.all.all.T( FILE.IDX );
    PASTEND                   : INTEGER           := LEOF - INTEGER( FC.PEOF );
  begin
    if PASTEND > 0 then                                      --| ACCROISSEMENT
      if LEOF > NATURAL( FC.PEOF ) then                      --| SI LA FIN LOGIQUE PASSE LA FIN PHYSIQUE, AGRANDISSEMENT DU FICHIER
        SYNC_ALLOCATE( FILE, PASTEND, CONTIGUS=> TRUE );     --| ALLOUER POUR LE SUPPLEMENT
      end if;
    end if;

    FC.LEOF:= LONG( LEOF );                                  --| CHANGER LA FIN LOGIQUE
  end;
```
Bloc à insérer :
```ada
is                                                           --| LOT 6H : ALLONGER ALLOUE CE QUI MANQUE ; RACCOURCIR REND LES
  VT                          : VOLS.TABLE_ELEMENTS         renames VCB( FILE.VOL ).HVOL.all.all.T;  --| BLOCS AU VOLUME ; LES MARQUES DE TOUS LES CHEMINS D'ACCES DU
  F                           : OFILE_NUMBER      := VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;  --| FICHIER QUI DEPASSENT LA NOUVELLE FIN Y SONT RAMENEES
begin
  if LONG( LEOF ) < VT( FILE.IDX ).LEOF then
    RACCOURCIT( FILE, LONG( LEOF ) );
  end if;
  ALLONGE( FILE, LONG( LEOF ) );                             --| POSE LA FIN LOGIQUE ET LA FAIT CONNAITRE AUX AUTRES CHEMINS
  while F /= 0 loop
    if VT( F ).IFIL = VT( FILE.IDX ).IFIL and then VT( F ).MARK > LONG( LEOF ) then
      VT( F ).MARK := LONG( LEOF );
    end if;
    F := VT( F ).NEXT;
  end loop;
```


### `SYNC_SET_CAT_INFO` (6h.8)

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 1044–1085 après le lot 6g (42 lignes, voir le patch). **Ancre :** `is`

Bloc à insérer à la place :
```ada
is                                                           --| LOT 6H : SEULS LES INDICATEURS SONT ECRITS. LES LONGUEURS,
  DVI               : DSK_VOL_INFO      renames VCB( FOLD.VOL ).DSK_INFO;  --| LA VALENCE ET LES IDENTIFICATEURS SONT TENUS PAR FILES (LES
  CLE               : constant KTKEY    := ( DESK_REC, FOLD.ID, NAM );  --| ECRIRE DEFAISAIT LE CATALOGUE). POUR UN DOSSIER, LA CLE
  CL_1              : KTLEAF;                                --| ETAIT CELLE D'UN ENREGISTREMENT FICHIER, AVEC L'IDENTIFICATEUR
  CLETROUVEE        : KTKEY;                                 --| DE FICHIER D'UN DOSSIER : CONSTRAINT_ERROR
begin
  CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, CL_1 );
  if CI.ELTTYPE = FILE_ELT then
    if CL_1.DINFO.ELTYP /= FILE_ELT then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CL_1.DINFO.FLAGS := CI.FIL_ATTRIBS;
  else
    if CL_1.DINFO.ELTYP /= FOLDER_ELT then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CL_1.DINFO.FLAGS   := CI.FOL_ATTRIBS;
  end if;
  CATTREES.BTMODIFY( DVI.CATTREE, CLE, CL_1 );
exception
  when CATTREES.LEAFNOTFOUND =>                              --| ELEMENT ABSENT : NAME_ERROR, COMME GET_CAT_INFO
    raise IO_EXCEPTIONS.NAME_ERROR;

```


## `src/impl_sys/kalinda-files-impl-btrees.adb`

`BTOPEN` contrôle la taille d'un nœud, et marque son bloc de contrôle ouvert :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 49 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada
  begin
    if NODE'SIZE > TYPES.DISK_BLOC'SIZE then                 --| LOT 6H : UN NOEUD DOIT TENIR DANS UN BLOC (CELUI DE L'ARBRE
      raise INTERNALEXCEPTION;                               --| DES EXTENSIONS FAISAIT 678 OCTETS : SA FIN N'ETAIT PAS ECRITE)
    end if;
```


`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 57 après le lot 6g. **Ancre :** `FLAGS => (others=> FALSE),`

Bloc à remplacer :
```ada
          FLAGS               => (others=> FALSE),           --| PAS DE CARACTERE SPECIAL
```
Bloc à insérer :
```ada
          FLAGS               => ( OPENED => TRUE, others => FALSE ),  --| OUVERT (LOT 6H : UN BLOC DE CONTROLE EN SERVICE LE DIT)
```


`BTFLUSH` et `BTCLOSE` :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 82 après le lot 6g. **Ancre :** `CACHES.FLUSH( CACHE => C, FIL => T.FIL );`

Bloc à remplacer :
```ada
    CACHES.FLUSH( CACHE => C, FIL => T.FIL );
```
Bloc à insérer :
```ada
    CACHES.FLUSH( CACHE => C );                              --| LOT 6H : TOUTES LES PAGES (ELLES NE SONT PLUS A UN FICHIER)
```


`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 93 après le lot 6g. **Ancre :** `DEQUEUE_FREE_FCB( T.FIL );`

Bloc à remplacer :
```ada
    DEQUEUE_FREE_FCB( T.FIL );
```
Bloc à insérer :
```ada
    LIBERE_FCB( T.FIL );                                     --| LOT 6H : LE BLOC DE CONTROLE EST RENDU
```


`BTRESERVE`, nouvelle, avant `LIBERE_NOEUD` (6h.5) :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 137 après le lot 6g. **Ancre :** `end GET_BT_NODE; puis la ligne vide`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          procedure                     BTRESERVE                     ( T          :in out TREE;
                                                                        INSERTIONS :POSITIVE )
  is                                                         --| LOT 6H : ASSEZ DE NOEUDS POUR TANT D'INSERTIONS (CHACUNE
    BLOC            : constant LONG     := TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;  --| PEUT SCINDER UN NOEUD PAR NIVEAU ET HAUSSER LA RACINE), EN
    N               : NODE              := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );  --| AGRANDISSANT LE FICHIER DE L'ARBRE AU BESOIN. SI LE VOLUME EST
    HAUTEUR         : NATURAL           := 1;                --| PLEIN, USE_ERROR, ET L'ARBRE N'A PAS CHANGE : UNE INSERTION
    BESOIN, LIBRES  : FLOB_SIZ;                              --| QUI MANQUAIT DE PLACE APRES AVOIR SCINDE UNE FEUILLE LAISSAIT
  begin                                                      --| CELLE-CI HORS DE L'ARBRE
    while N.KIND = STEM and then N.NUMELT > 0 loop
      HAUTEUR := HAUTEUR + 1;
      N       := NODE_INPUT( T.FIL, FLOB( N.PTR( 1 ).DAT ) );
    end loop;
    BESOIN := FLOB_SIZ( INSERTIONS * ( HAUTEUR + 1 ) );
    LIBRES := T.NBBLOCS - T.NBUSEDBLOCS;                     --| LES BLOCS PAS ENCORE UTILISES,
    if LIBRES < BESOIN then                                  --| PUIS LES NOEUDS LIBERES
      for I in 1 .. T.NBUSEDBLOCS loop
        N := NODE_INPUT( T.FIL, FLOB( I ) );
        if N.KIND = FREE then
          LIBRES := LIBRES + 1;
          exit when LIBRES >= BESOIN;
        end if;
      end loop;
    end if;
    if LIBRES < BESOIN then
      declare
        FC          : FCB               renames VCB( T.FIL.VOL ).HVOL.all.all.T( T.FIL.IDX );
        DEMANDE     : POSITIVE          := POSITIVE( LONG( BESOIN - LIBRES ) * BLOC );
      begin
        SYNC_ALLOCATE( T.FIL, DEMANDE );
        T.NBBLOCS := FLOB_OFS( FC.PEOF / BLOC );
        T.XTT     := FC.EXT;
      end;
    end if;

  end     BTRESERVE;

```


## `src/impl_sys/kalinda-files-impl-caches.adb`

La traduction d'un bloc de fichier refuse ce qui est au-delà de la fin physique (6h.4) :

`src/impl_sys/kalinda-files-impl-caches.adb`, ligne 84 après le lot 6g. **Ancre :** `NDABLK := XTT( IX-1 ).STARTALB + ALB_SIZ( XTT( IX-1 ).SIZE );`

Bloc à remplacer :
```ada
        NDABLK    := XTT( IX-1 ).STARTALB + ALB_SIZ( XTT( IX-1 ).SIZE );  --| LE NUMERO DU DERNIER ABLOC EST DONNE (JAMAIS DE TRIPLET TOUT VIDE)
```
Bloc à insérer :
```ada
        NDABLK    := 1;                                      --| LOT 6H : SANS VALEUR ( XTT( IX-1 ) LEVAIT CONSTRAINT_ERROR
                                                             --| POUR UN FICHIER SANS BLOC)
```


`src/impl_sys/kalinda-files-impl-caches.adb`, lignes 118–120 après le lot 6g. **Ancre :** `if SITUE or not CONTINUER then`

Bloc à remplacer :
```ada
    if SITUE or not CONTINUER then                           --| ARRET SI BLOC TROUVE OU AU DELA DE LA FIN DE FICHIER
      return;
    end if;
```
Bloc à insérer :
```ada
    if SITUE then                                            --| TROUVE DANS LE TRIPLET DU FCB
      return;
    end if;
    if not CONTINUER then                                    --| LOT 6H : AU-DELA DE LA FIN PHYSIQUE : LE BLOC N'EXISTE PAS
      raise IO_EXCEPTIONS.DEVICE_ERROR;                      --| (UN NUMERO SANS VALEUR ETAIT RENDU, ET LE BLOC LU OU ECRIT)
    end if;
```


`src/impl_sys/kalinda-files-impl-caches.adb`, ligne 134 après le lot 6g. **Ancre :** `FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );`

Bloc à remplacer :
```ada
      FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );  --| TROUVER LE DABLOC
```
Bloc à insérer :
```ada
      FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );  --| TROUVER LE DABLOC
      if not SITUE then                                      --| LOT 6H
        raise IO_EXCEPTIONS.DEVICE_ERROR;
      end if;
```


De `WRITEBACK` à `OUTPUT` (lignes 165 à 351), tout est repris pour des pages repérées par leur bloc du disque ; `OUBLIE` disparaît. `NEWCACHE`, les trois opérateurs, `FLOB_TO_LOB` et `DESTROY` ne changent pas.

```ada
          procedure                     WRITEBACK                               ( C  :BLOC_CACHE;
                                                                                  CP :CACHE_PAGE )
  is
    CD              : CACHE_DESC                  renames C.all.O;

    procedure DISK_BLOC_OUTPUT is new DEVICES.OUTPUT( TYPES.DISK_BLOC );

  begin
    DISK_BLOC_OUTPUT ( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( CD.PAG( CP ).BLOC_DISQUE ), CD.PAG( CP ).BLK );  --| LOT 6H : LA PAGE PORTE SON BLOC DU DISQUE

  end     WRITEBACK;




          function                      GETNEWPAGE                              ( C :BLOC_CACHE )
                                                                                return CACHE_PAGE
  is
    CD              : CACHE_DESC                  renames C.all.O;
    N               : CACHE_PAGE                  := CD.OLD;  --| PRENDRE LA QUEUE
  begin
    if N /= CD.RECENT then                                   --| LA QUEUE PASSE EN TETE (PREMIER ENTRE, PREMIER SORTI). LE
      CD.OLD                  := CACHE_PAGE( CD.PAG( N ).IPREC );  --| CHAINAGE N'ETAIT TENU QUE D'UN COTE : APRES 126 PAGES
      CD.PAG( CD.OLD ).INEXT  := 0;                          --| NEUVES, LA QUEUE ATTEIGNAIT LA PAGE 1, DE PRECEDENT 0 :
      CD.PAG( N ).IPREC       := 0;                          --| CACHE_PAGE( 0 ) LEVAIT CONSTRAINT_ERROR
      CD.PAG( N ).INEXT       := PAGE_INDEX( CD.RECENT );
      CD.PAG( CD.RECENT ).IPREC := PAGE_INDEX( N );
      CD.RECENT               := N;
    end if;

    if not CD.PAG( N ).INVALID and then CD.PAG( N ).MODIFIED then  --| LA PAGE CHASSEE EST ECRITE SI ELLE EST MODIFIEE
      WRITEBACK( C, N );
    end if;
    CD.PAG( N ).INVALID  := TRUE;                            --| LOT 6H : RENDUE INVALIDE ; C'EST A L'APPELANT DE LA VALIDER
    CD.PAG( N ).MODIFIED := FALSE;                           --| UNE FOIS REMPLIE (VALIDEE ICI AVEC SON ANCIENNE IDENTITE,
                                                             --| ELLE POUVAIT ETRE PRISE POUR LE BLOC DEMANDE)
    return N;

  end     GETNEWPAGE;




          function                      CHERCHE                                 ( C   :BLOC_CACHE;
                                                                                  B :LOB )
                                                                                return PAGE_INDEX
  is                                                         --| PAGE VALIDE QUI PORTE LE BLOC B DU DISQUE, 0 S'IL N'Y EN A PAS
    CD              : CACHE_DESC                  renames C.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).BLOC_DISQUE = B then
        return PAGE_INDEX( N );
      end if;
    end loop;
    return 0;

  end     CHERCHE;




          function                      GETPAGE                                 ( C   :BLOC_CACHE;
                                                                                  B :LOB )
                                                                                return CACHE_PAGE
  is                                                         --| LOT 6H : LA PAGE DU BLOC B DU DISQUE, LU S'IL N'Y EST PAS.
    CD              : CACHE_DESC                  renames C.all.O;  --| LA TRADUCTION DU BLOC DE FICHIER EST FAITE AVANT, PAR
    P               : constant PAGE_INDEX         := CHERCHE( C, B );  --| L'APPELANT : PLUS D'APPEL IMBRIQUE ICI
    function DISK_BLOC_INPUT is new DEVICES.INPUT ( TYPES.DISK_BLOC );
  begin
    if P /= 0 then
      return CACHE_PAGE( P );
    end if;
    declare
      N             : constant CACHE_PAGE         := GETNEWPAGE( C );
    begin
      CD.PAG( N ).BLK         := DISK_BLOC_INPUT( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( B ) );
      CD.PAG( N ).BLOC_DISQUE := B;
      CD.PAG( N ).MODIFIED := FALSE;
      CD.PAG( N ).INVALID  := FALSE;
      return N;
    end;

  end     GETPAGE;
                                                                                                    pragma PAGE;



          procedure                     FLUSH                                   ( CACHE :BLOC_CACHE )
  is
    CD              : CACHE_DESC                  renames CACHE.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).MODIFIED then  --| TOUTES LES PAGES MODIFIEES
        WRITEBACK( CACHE, N );
        CD.PAG( N ).MODIFIED := FALSE;                       --| ECRITE : PLUS A ECRIRE
      end if;
    end loop;

  end     FLUSH;








          function                      INPUT                                   ( FIL :FILE_TYPE;
                                                                                  POS :FLOB )
                                                                                return BLOC
  is
    CACHE           : BLOC_CACHE        := VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    B               : constant LOB      := FLOB_TO_LOB( FIL, POS );  --| LOT 6H : LE BLOC DU DISQUE D'ABORD (CETTE TRADUCTION PEUT
    CP              : CACHE_PAGE;                            --| LIRE L'ARBRE DES EXTENSIONS PAR CE MEME CACHE)
    function TOBLOC is new UNCHECKED_CONVERSION( TYPES.DISK_BLOC, BLOC );  --| DANGEREUX !! A VOIR
  begin
    CP := GETPAGE( CACHE, B );
    return TOBLOC( CACHE.all.O.PAG( CP ).BLK );

  end     INPUT;




          procedure                     OUTPUT                                  ( FIL :FILE_TYPE;
                                                                                  POS :FLOB;
                                                                                  B   :BLOC )
  is
    CACHE           : BLOC_CACHE         := VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    CD              : CACHE_DESC        renames CACHE.all.O;
    LB              : constant LOB      := FLOB_TO_LOB( FIL, POS );  --| LOT 6H : LE BLOC DU DISQUE
    P               : PAGE_INDEX        := CHERCHE( CACHE, LB );
    function TO_DISK_BLOC is new UNCHECKED_CONVERSION( BLOC, TYPES.DISK_BLOC );
  begin
    if P = 0 then
      P := PAGE_INDEX( GETNEWPAGE( CACHE ) );
    end if;
    CD.PAG( CACHE_PAGE( P ) ).BLK      := TO_DISK_BLOC( B );
    CD.PAG( CACHE_PAGE( P ) ).BLOC_DISQUE := LB;
    CD.PAG( CACHE_PAGE( P ) ).INVALID  := FALSE;
    CD.PAG( CACHE_PAGE( P ) ).MODIFIED := TRUE;

  end     OUTPUT;
```

## `scripts/essai_catalogue.sh`

L'invite du lecteur de disquettes pouvait précéder un « OK » sur sa ligne, qui n'était alors pas compté (le banc est plus rapide sans les traces) :

`scripts/essai_catalogue.sh`, ligne 34 après le lot 6g. **Ancre :** `echo "SESSION $S ($SESSION) : CODE $?" >> "$SORTIE/resume.txt"`

Bloc à remplacer :
```ada
          echo "SESSION $S ($SESSION) : CODE $?" >> "$SORTIE/resume.txt"
```
Bloc à insérer :
```ada
          echo "SESSION $S ($SESSION) : CODE $?" >> "$SORTIE/resume.txt"
          sed -i 's/DISK (I(nsert) nom > //g' "$SORTIE/session$S.txt"                       # L'INVITE DU LECTEUR PEUT PRECEDER UN "OK" SUR SA LIGNE
```


## `scripts/pose_appli.sh`

La même invite précédait la ligne « POSE » que les scénarios attendent :

`scripts/pose_appli.sh`, ligne 72 après le lot 6g. **Ancre :** `> "$TRAVAIL/pose.txt" 2>&1`

Bloc à remplacer :
```ada
          > "$TRAVAIL/pose.txt" 2>&1
```
Bloc à insérer :
```ada
          > "$TRAVAIL/pose.txt" 2>&1
sed -i 's/DISK (I(nsert) nom > //g' "$TRAVAIL/pose.txt"                                             #| L'INVITE DU LECTEUR PEUT PRECEDER "POSE" SUR SA LIGNE (LOT 6H)
```


## `scripts/essai_x11.sh`

Le volume d'un scénario sorti par le code 0 passe par `verifie_volume.py` (ligne « VOLUME ») :

`scripts/essai_x11.sh`, ligne 694 après le lot 6g. **Ancre :** `else wait $KPID 2>/dev/null; echo "KALINDA TERMINE, CODE DE SORTIE $?"; fi`

Bloc à remplacer :
```ada
          else wait $KPID 2>/dev/null; echo "KALINDA      TERMINE, CODE DE SORTIE $?"; fi
```
Bloc à insérer :
```ada
          else wait $KPID 2>/dev/null; CODE=$?; echo "KALINDA      TERMINE, CODE DE SORTIE $CODE"
                    if [ $CODE = 0 ] && command -v python3 >/dev/null; then                         #| LOT 6H : UN ARRET PROPRE DOIT LAISSER UN VOLUME COHERENT
                              echo "VOLUME       $(python3 "$RACINE/scripts/verifie_volume.py" "$TRAVAIL/FA" | tail -1 | sed "s|$TRAVAIL/||")"
                    fi
          fi
```


## `.gitignore`

`.gitignore`, ligne 17 après le lot 6g. **Ancre :** `/essai_texte_x86_64_X11`

Bloc à remplacer :
```ada
/essai_texte_x86_64_X11
```
Bloc à insérer :
```ada
/essai_texte_x86_64_X11
/essai_fichiers_x86_64_X11
```


Les fichiers nouveaux (`scripts/essai_fichiers.sh`, `scripts/verifie_volume.py`, `src/essais/essai_fichiers.adb`) sont dans le patch ; `KALINDA_LOT_6H_BANC.md` les décrit.
