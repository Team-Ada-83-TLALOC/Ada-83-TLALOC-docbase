# KALINDA — Lot 6h, suite : les blocs de la spécification et de `kalinda-files-impl.adb`

Suite de `KALINDA_LOT_6H.md`, qui explique chaque changement (6h.1 à 6h.9). Les blocs sont donnés dans l'ordre des fichiers. `KALINDA_LOT_6H_SUITE_2.md` donne la fin de `kalinda-files-impl.adb`, `_SUITE_3.md` et `_SUITE_4.md` ceux de `SYNC`, des B-arbres, du cache et des scripts.

## `src/api/kalinda.ads`

La règle de la casse, en commentaire avant `CREATE` (6h.1) :

`src/api/kalinda.ads`, ligne 1493 après le lot 6g. **Ancre :** `OPEN ( FILE :in out FILE_TYPE; ... — la ligne nouvelle se place avant procedure CREATE, après type FILE_MODE et la ligne vide`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                                                             --| LOT 6H : DANS UN DOSSIER, DEUX NOMS NE PEUVENT PAS ETRE EGAUX A LA CASSE PRES ; UN NOM EST TROUVE DANS TOUTE CASSE ET RENDU COMME IL A ETE ECRIT
```


La marque en `NATURAL` (6h.6) :

`src/api/kalinda.ads`, lignes 1500–1501 après le lot 6g. **Ancre :** `function INDEX ( FILE :FILE_TYPE ) return POSITIVE;`

Bloc à remplacer :
```ada
  function  INDEX                       ( FILE :FILE_TYPE )                                         return POSITIVE;  --| REND LA POSITION COURANTE SUR LE FICHIER
  procedure SET_INDEX                   ( FILE :FILE_TYPE; TO :POSITIVE );  --| IMPOSE LA POSITION COURANTE SUR LE FICHIER
```
Bloc à insérer :
```ada
  function  INDEX                       ( FILE :FILE_TYPE )                                         return NATURAL;  --| LA MARQUE : DECALAGE EN OCTETS DEPUIS LE DEBUT DU FICHIER, 0 AU DEBUT (LOT 6H : ETAIT POSITIVE, LE DEBUT ETAIT INACCESSIBLE)
  procedure SET_INDEX                   ( FILE :FILE_TYPE; TO :NATURAL );  --| POSE LA MARQUE ; AU-DELA DE LA FIN, LA PROCHAINE ECRITURE ALLONGE LE FICHIER
```


## `src/api_bdy/kalinda-files.adb`

Les deux corps de saut suivent la spécification :

`src/api_bdy/kalinda-files.adb`, lignes 265–269 après le lot 6g. **Ancre :** `function INDEX ( FILE :FILE_TYPE ) return POSITIVE is`

Bloc à remplacer :
```ada
function INDEX ( FILE :FILE_TYPE ) return POSITIVE is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_INDEX ( FILE :FILE_TYPE ) return POSITIVE;
```
Bloc à insérer :
```ada
function INDEX ( FILE :FILE_TYPE ) return NATURAL is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_INDEX ( FILE :FILE_TYPE ) return NATURAL;
```


`src/api_bdy/kalinda-files.adb`, lignes 276–280 après le lot 6g. **Ancre :** `procedure SET_INDEX ( FILE :FILE_TYPE; TO :POSITIVE ) is`

Bloc à remplacer :
```ada
procedure SET_INDEX ( FILE :FILE_TYPE; TO :POSITIVE ) is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_INDEX ( FILE :FILE_TYPE; TO :POSITIVE );
```
Bloc à insérer :
```ada
procedure SET_INDEX ( FILE :FILE_TYPE; TO :NATURAL ) is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_INDEX ( FILE :FILE_TYPE; TO :NATURAL );
```


## `src/impl_sys/kalinda-files-impl.adb`

### Les déclarations

`src/impl_sys/kalinda-files-impl.adb`, lignes 48–49 après le lot 6g. **Ancre :** `function INDEX ( FILE :FILE_TYPE ) return POSITIVE;`

Bloc à remplacer :
```ada
  function  INDEX                       ( FILE :FILE_TYPE )                                         return POSITIVE;  --| (21)
  procedure SET_INDEX                   ( FILE :FILE_TYPE; TO :POSITIVE );  --| (22)
```
Bloc à insérer :
```ada
  function  INDEX                       ( FILE :FILE_TYPE )                                         return NATURAL;  --| (21)
  procedure SET_INDEX                   ( FILE :FILE_TYPE; TO :NATURAL );  --| (22)
```


Le cache : `FLUSH` n'a plus de fichier, `OUBLIE` disparaît, la page porte son bloc du disque (6h.4) :

`src/impl_sys/kalinda-files-impl.adb`, lignes 245–246 après le lot 6g. **Ancre :** `procedure FLUSH ( CACHE :BLOC_CACHE; FIL :FILE_TYPE := (0,1) );`

Bloc à remplacer :
```ada
    procedure FLUSH                     ( CACHE :BLOC_CACHE; FIL :FILE_TYPE := (0,1) );  --| ECRITURE DE TOUTES LES PAGES MODIFIEES
    procedure OUBLIE                    ( CACHE :BLOC_CACHE; FIL :FILE_TYPE );  --| INVALIDATION DES PAGES D'UN FICHIER FERME
```
Bloc à insérer :
```ada
    procedure FLUSH                     ( CACHE :BLOC_CACHE );  --| ECRITURE DE TOUTES LES PAGES MODIFIEES (LOT 6H : LES PAGES
                                                             --| SONT REPEREES PAR LEUR BLOC DU DISQUE, PLUS PAR UN FICHIER)
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 261–262 après le lot 6g. **Ancre :** `FIL : FILE_TYPE;`

Bloc à remplacer :
```ada
                                FIL               : FILE_TYPE;  --| FICHIER DU BLOC CACHE
                                FLB               : FLOB;    --| NUMERO DE BLOC LOGIQUE CACHE
```
Bloc à insérer :
```ada
                                BLOC_DISQUE       : LOB;     --| LOT 6H : LE BLOC LOGIQUE DU DISQUE QUE PORTE LA PAGE
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 402 après le lot 6g. **Ancre :** `procedure SYNC_SET_INDEX ( FILE :FILE_TYPE; TO :POSITIVE );`

Bloc à remplacer :
```ada
    procedure SYNC_SET_INDEX            ( FILE :FILE_TYPE; TO :POSITIVE );
```
Bloc à insérer :
```ada
    procedure SYNC_SET_INDEX            ( FILE :FILE_TYPE; TO :NATURAL );
```


Les B-arbres : `BTRESERVE`, et la table des tiges à la taille de ses composants (6h.5) :

`src/impl_sys/kalinda-files-impl.adb`, ligne 438 après le lot 6g. **Ancre :** `procedure BTDELETE ( T :in out TREE; KEY :KEY_TYPE );`

Bloc à remplacer :
```ada
    procedure BTDELETE        ( T :in out TREE; KEY :KEY_TYPE );
```
Bloc à insérer :
```ada
    procedure BTDELETE        ( T :in out TREE; KEY :KEY_TYPE );
    procedure BTRESERVE       ( T :in out TREE; INSERTIONS :POSITIVE );  --| LOT 6H : ASSEZ DE NOEUDS POUR TANT D'INSERTIONS, SINON USE_ERROR
                                                             --| SANS AVOIR RIEN CHANGE A L'ARBRE
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 458 après le lot 6g. **Ancre :** `subtype STEMELTCOUNT is ELTCOUNT range 0 .. (512 - 8 ) / ( STEMELT'SIZE/STORAGE_UNIT );`

Bloc à remplacer :
```ada
    subtype STEMELTCOUNT      is ELTCOUNT range 0 .. (512 - 8 ) / ( STEMELT'SIZE/STORAGE_UNIT );
```
Bloc à insérer :
```ada
    type PAIRE_DE_TIGES       is array ( 1 .. 2 ) of STEMELT;  --| LOT 6H : LA PLACE D'UNE TIGE DANS LA TABLE EST CELLE D'UN
                                                             --| COMPOSANT, ALIGNEMENT COMPRIS (16 OCTETS POUR L'ARBRE DES
                                                             --| EXTENSIONS, QUAND STEMELT'SIZE EN DIT 12 : LA TABLE DE 42
                                                             --| TIGES FAISAIT 672 OCTETS, PLUS QUE LE BLOC)
    subtype STEMELTCOUNT      is ELTCOUNT range 0 .. (512 - 8 ) / ( PAIRE_DE_TIGES'SIZE / 2 / STORAGE_UNIT );
```


### Les blocs de contrôle (6h.2)

`ALLOCENQUEUEFCB` : plus de renommage à travers l'agrandissement de la table, la limite des 255 blocs, le bloc pris remis à zéro.

`src/impl_sys/kalinda-files-impl.adb`, lignes 499–510 après le lot 6g. **Ancre :** `VO : VOLS.OBJET renames VCB( VOL ).HVOL.all.all;`

Bloc à remplacer :
```ada
  VO                : VOLS.OBJET                  renames VCB( VOL ).HVOL.all.all;
  VH                : VOL_HDR                     renames VO.E;  --| PAR COMMODITE
  VT                : VOLS.TABLE_ELEMENTS         renames VO.T;
  IDX               : OFILE;
begin
  if VH.FREE_FCB_IDX /= 0 then                               --| IL EXISTE UN BLOC DEJA ALLOUE ET DISPONIBLE
    declare
      VT            : VOLS.TABLE_ELEMENTS         renames VO.T;
    begin
      IDX := VH.FREE_FCB_IDX;
      VH.FREE_FCB_IDX := VT( IDX ).NEXT;
    end;
```
Bloc à insérer :
```ada
is
  IDX               : OFILE;
begin
  if VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX /= 0 then        --| IL EXISTE UN BLOC DEJA ALLOUE ET DISPONIBLE
    IDX := VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX;
    VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX := VCB( VOL ).HVOL.all.all.T( IDX ).NEXT;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 515–519 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
    begin
      IDX := OFILE( TVOL );                                  --| CONSERVER L'INDEX DU NOUVEAU BLOC FCB
      VOLS.SET_HANDLE_SIZE( VCB( VOL ).HVOL, TVOL );         --| AGRANDIR LA TABLE DES FCB
    end;
  end if;
```
Bloc à insérer :
```ada
    begin
      if TVOL > MAX_OFILES then                              --| LOT 6H : TROP DE FICHIERS OUVERTS (tmfoErr), ET NON
        raise IO_EXCEPTIONS.USE_ERROR;                       --| CONSTRAINT_ERROR
      end if;
      IDX := OFILE( TVOL );                                  --| CONSERVER L'INDEX DU NOUVEAU BLOC FCB
      VOLS.SET_HANDLE_SIZE( VCB( VOL ).HVOL, TVOL );         --| AGRANDIR LA TABLE DES FCB (ELLE PEUT CHANGER DE PLACE : PAS
    end;                                                     --| DE RENOMMAGE A TRAVERS CET APPEL)
  end if;
  VCB( VOL ).HVOL.all.all.T( IDX ).NEXT  := 0;
  VCB( VOL ).HVOL.all.all.T( IDX ).FLAGS := ( others => FALSE );
```


`DEQUEUE_FREE_FCB` devient `LIBERE_FCB` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 527–551 après le lot 6g. **Ancre :** `procedure DEQUEUE_FREE_FCB ( F :in out FILE_TYPE )`

Bloc à remplacer :
```ada
          procedure                               DEQUEUE_FREE_FCB                        ( F :in out FILE_TYPE )

is
  VO                : VOLS.OBJET                  renames VCB( F.VOL ).HVOL.all.all;
  VH                : VOL_HDR                     renames VO.E;
  VT                : VOLS.TABLE_ELEMENTS         renames VO.T;
  I                 : OFILE_NUMBER                := VH.OPENFILES;
  P                 : OFILE_NUMBER                := 0;
begin
  while I /= 0 loop
    if I /= F.IDX then
      P := I;
      I := VT(I).NEXT;
    else
      if P = 0 then
        VH.OPENFILES := VT(F.IDX).NEXT;
      else
        VT(P).NEXT:= VT(F.IDX).NEXT;
      end if;
      return;
    end if;
  end loop;
--  RAISE INTERNALEXCEPTION;

end       DEQUEUE_FREE_FCB;
```
Bloc à insérer :
```ada
          procedure                               LIBERE_FCB                              ( F :FILE_TYPE )

is                                                           --| LOT 6H : LE BLOC QUITTE LA LISTE DES FICHIERS OUVERTS ET
  VO                : VOLS.OBJET                  renames VCB( F.VOL ).HVOL.all.all;  --| REJOINT CELLE DES BLOCS LIBRES, OU ALLOCENQUEUEFCB LE
  VH                : VOL_HDR                     renames VO.E;  --| REPRENDRA (DEQUEUE_FREE_FCB LE SORTAIT SEULEMENT DE LA
  VT                : VOLS.TABLE_ELEMENTS         renames VO.T;  --| PREMIERE : LA TABLE GRANDISSAIT A CHAQUE OUVERTURE, JUSQU'A
  I                 : OFILE_NUMBER                := VH.OPENFILES;  --| CONSTRAINT_ERROR A LA 256E)
  P                 : OFILE_NUMBER                := 0;
begin
  while I /= 0 loop
    if I = F.IDX then
      if P = 0 then
        VH.OPENFILES := VT( I ).NEXT;
      else
        VT( P ).NEXT := VT( I ).NEXT;
      end if;
      exit;
    end if;
    P := I;
    I := VT( I ).NEXT;
  end loop;
  VT( F.IDX ).FLAGS := ( others => FALSE );                  --| PLUS OUVERT : CONTROLE_FICHIER REFUSERA UNE COPIE DE F
  VT( F.IDX ).NEXT  := VH.FREE_FCB_IDX;
  VH.FREE_FCB_IDX   := F.IDX;

end       LIBERE_FCB;
```


### Les services communs (6h.1, 6h.2, 6h.3, 6h.7)

Six sous-programmes nouveaux, placés après l'instanciation des deux arbres et avant `PRINTTREES` : `MAJUSCULE`, `MEME_NOM`, `CHERCHE_NOM`, `CONTROLE_FICHIER`, `EN_LIGNE`, `PARTAGE`.

`src/impl_sys/kalinda-files-impl.adb`, après la ligne 697 après le lot 6g. **Ancre :** `ID_FICHIER => ID_ARBRE_CATALOGUE` puis `);` (la fin de l'instanciation de `CATTREES`, puis la ligne vide). Bloc à insérer :

```ada
          function                                MAJUSCULE                               ( C :CHARACTER )
                                                                                          return CHARACTER
is                                                           --| LOT 6H : LA MAJUSCULE D'UNE LETTRE, LETTRES ACCENTUEES DU
  K                 : constant NATURAL            := CHARACTER'POS( C );  --| LATIN-1 COMPRISES, POUR COMPARER DEUX NOMS SANS LA CASSE
begin
  if ( K >= 97 and K <= 122 ) or ( K >= 224 and K <= 254 and K /= 247 ) then
    return CHARACTER'VAL( K - 32 );
  end if;
  return C;

end       MAJUSCULE;
          --------------------------------------------------------------------------------------------------------------

                                                  --------
          function                                MEME_NOM                                ( A, B :FILNAM )
                                                                                          return BOOLEAN
is                                                           --| LOT 6H : DEUX NOMS EGAUX A LA CASSE PRES (HFS NE LA
begin                                                        --| DISTINGUAIT PAS)
  if A.LEN /= B.LEN then
    return FALSE;
  end if;
  for IC in 1 .. NATURAL( A.LEN ) loop
    if MAJUSCULE( A.S( IC ) ) /= MAJUSCULE( B.S( IC ) ) then
      return FALSE;
    end if;
  end loop;
  return TRUE;

end       MEME_NOM;
          --------------------------------------------------------------------------------------------------------------

                                                  -----------
          procedure                               CHERCHE_NOM                             ( FOLD   :FOLDER;
                                                                                            NOM    :in out FILNAM;
                                                                                            TROUVE :out BOOLEAN )
is                                                           --| LOT 6H : L'ELEMENT DE CE NOM DANS LE DOSSIER FOLD, A LA
  CLE               : KTKEY                       := ( KEY_TYPE => DESK_REC, IOWNER => FOLD.ID, NAM => NOM );  --| CASSE PRES ; NOM REVIENT TEL QUE LE CATALOGUE L'ECRIT. LA
  TROUVEE           : KTKEY;                                 --| CLE EXACTE EST ESSAYEE D'ABORD ; A DEFAUT LE DOSSIER EST
  KTL               : KTLEAF;                                --| PARCOURU (L'ORDRE DES CLES RESTE CELUI DES CODES : LES
begin                                                        --| VOLUMES EXISTANTS NE CHANGENT PAS)
  TROUVE := FALSE;
  begin
    CATTREES.BTFIND( VCB( FOLD.VOL ).DSK_INFO.CATTREE, CLE, TROUVEE, KTL );
    TROUVE := TRUE;
    return;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  CLE := ( KEY_TYPE => DESK_REC, IOWNER => FOLD.ID, NAM => ( 0, ( others => ' ' ) ) );  --| NOM VIDE : AVANT TOUT ELEMENT DU DOSSIER
  loop
    CATTREES.BTNEXT( VCB( FOLD.VOL ).DSK_INFO.CATTREE, CLE, TROUVEE, KTL );
    exit when TROUVEE.KEY_TYPE /= DESK_REC or else TROUVEE.IOWNER /= FOLD.ID;
    if MEME_NOM( TROUVEE.NAM, NOM ) then
      NOM    := TROUVEE.NAM;
      TROUVE := TRUE;
      return;
    end if;
    CLE := TROUVEE;
  end loop;
exception
  when CATTREES.LEAFNOTFOUND => null;                        --| FIN DU CATALOGUE

end       CHERCHE_NOM;
          --------------------------------------------------------------------------------------------------------------

                                                  ----------------
          procedure                               CONTROLE_FICHIER                        ( FILE :FILE_TYPE )
is                                                           --| LOT 6H : STATUS_ERROR SI FILE N'EST PAS UN FICHIER OUVERT
begin                                                        --| (VOLUME NUL OU DEMONTE, BLOC DE CONTROLE RENDU) ; L'INDICE
  if FILE.VOL = NO_VOLUME or else VOLS."="( VCB( FILE.VOL ).HVOL, null ) then  --| DU VOLUME NUL LEVAIT CONSTRAINT_ERROR
    raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  if NATURAL( FILE.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( FILE.VOL ).HVOL )
     or else not VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FLAGS( OPENED ) then
    raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

end       CONTROLE_FICHIER;
          --------------------------------------------------------------------------------------------------------------

                                                  --------
          procedure                               EN_LIGNE                                ( VOL :VOLUME )
is                                                           --| LOT 6H : NAME_ERROR SI LE VOLUME N'EST PAS MONTE, VOLOFFLINE
begin                                                        --| S'IL EST EJECTE : SES ARBRES SONT FERMES ET SA CARTE RENDUE,
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then  --| TOUT ACCES LIRAIT OU ECRIRAIT LE DISQUE QUI SE TROUVE DANS
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| LE LECTEUR
  end if;
  if VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then
    raise VOLOFFLINE;
  end if;

end       EN_LIGNE;
          --------------------------------------------------------------------------------------------------------------

                                                  -------
          procedure                               PARTAGE                                 ( FILE :FILE_TYPE )
is                                                           --| LOT 6H : LES AUTRES CHEMINS D'ACCES OUVERTS SUR LE MEME
  VT                : VOLS.TABLE_ELEMENTS         renames VCB( FILE.VOL ).HVOL.all.all.T;  --| FICHIER PRENNENT SES FINS, SES EXTENSIONS ET SON ETAT
  F                 : OFILE_NUMBER                := VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;  --| MODIFIE (CHACUN GARDAIT LES SIENS : LE DERNIER FERME
begin                                                        --| ECRASAIT AU CATALOGUE CE QUE L'AUTRE AVAIT ALLOUE)
  while F /= 0 loop
    if F /= FILE.IDX and then VT( F ).IFIL = VT( FILE.IDX ).IFIL then
      VT( F ).LEOF                 := VT( FILE.IDX ).LEOF;
      VT( F ).PEOF                 := VT( FILE.IDX ).PEOF;
      VT( F ).EXT                  := VT( FILE.IDX ).EXT;
      VT( F ).ALLOC                := VT( FILE.IDX ).ALLOC;
      VT( F ).FLAGS( FILECHANGED ) := VT( FILE.IDX ).FLAGS( FILECHANGED );
    end if;
    F := VT( F ).NEXT;
  end loop;

end       PARTAGE;
```

### `FORMAT`, `MOUNT` (6h.5, 6h.7, 6h.9)

`src/impl_sys/kalinda-files-impl.adb`, ligne 842 après le lot 6g. **Ancre :** `VALENCE => 1,`

Bloc à remplacer :
```ada
                                                            VALENCE             => 1,
```
Bloc à insérer :
```ada
                                                            VALENCE             => 0,  --| LOT 6H : VIDE (ETAIT 1 ; MOUNT RECOMPTE)
```


`RECOMPTE_CORBEILLE`, nouvelle, avant `MOUNT` :

`src/impl_sys/kalinda-files-impl.adb`, ligne 884 après le lot 6g. **Ancre :** `end FORMAT; puis sa règle de tirets et la ligne vide — le bloc se place avant la règle ----- qui précède function MOUNT`

Bloc à remplacer :
```ada
                                                  -----
```
Bloc à insérer :
```ada
                                                  -----
          procedure                               RECOMPTE_CORBEILLE                      ( VOL :VOLUME )
                                                  ------------------
is                                                           --| LOT 6H : FORMAT DONNAIT A LA CORBEILLE VIDE UNE VALENCE DE
  DVI               : DSK_VOL_INFO                renames VCB( VOL ).DSK_INFO;  --| 1, QUE TOUS LES VOLUMES PORTENT : ELLE EST RECOMPTEE AU
  CLE               : KTKEY                       := ( KEY_TYPE => DESK_REC, IOWNER => 2, NAM => ( 0, ( others => ' ' ) ) );  --| MONTAGE
  TROUVEE           : KTKEY;
  LIEN, BUREAU      : KTLEAF;
  CONTENU           : KTLEAF;
  N                 : NATURAL                     := 0;
begin
  begin
    loop
      CATTREES.BTNEXT( DVI.CATTREE, CLE, TROUVEE, CONTENU );
      exit when TROUVEE.KEY_TYPE /= DESK_REC or else TROUVEE.IOWNER /= 2;
      N   := N + 1;
      CLE := TROUVEE;
    end loop;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  if N > 255 then
    N := 255;
  end if;
  CATTREES.BTFIND( DVI.CATTREE, ( KEY_TYPE => UP_LNK, IOWNER => 2 ), TROUVEE, LIEN );  --| LE LIEN REMONTANT DE LA CORBEILLE : SON NOM
  CLE := ( KEY_TYPE => DESK_REC, IOWNER => LIEN.IUP_OWNER, NAM => LIEN.NAM );
  CATTREES.BTFIND( DVI.CATTREE, CLE, TROUVEE, BUREAU );
  if NATURAL( BUREAU.DINFO.VALENCE ) /= N then
    BUREAU.DINFO.VALENCE := UBYTE( N );
    CATTREES.BTMODIFY( DVI.CATTREE, CLE, BUREAU );
  end if;
exception
  when CATTREES.LEAFNOTFOUND => null;                        --| PAS DE CORBEILLE SUR CE VOLUME

end       RECOMPTE_CORBEILLE;
          --------------------------------------------------------------------------------------------------------------

                                                  -----
```


Dans `REMET_EN_LIGNE` (un volume éjecté que l'on réinsère), l'arbre des extensions est ouvert le premier :

`src/impl_sys/kalinda-files-impl.adb`, lignes 906–908 après le lot 6g. **Ancre :** `end;`

Bloc à remplacer :
```ada
    end;
    CATTREES.BTOPEN( VCB( V ).DSK_INFO.CATTREE, V );
    XTTREES.BTOPEN ( VCB( V ).DSK_INFO.XTTREE, V );
```
Bloc à insérer :
```ada
    end;
    XTTREES.BTOPEN ( VCB( V ).DSK_INFO.XTTREE, V );          --| LOT 6H : L'ARBRE DES EXTENSIONS D'ABORD (VOIR PLUS BAS)
```


La tâche du volume est gardée d'un montage à l'autre :

`src/impl_sys/kalinda-files-impl.adb`, ligne 944 après le lot 6g. **Ancre :** `LISTE_DES_VOLUMES := VOL;`

Bloc à remplacer :
```ada
  LISTE_DES_VOLUMES := VOL;
```
Bloc à insérer :
```ada
  LISTE_DES_VOLUMES := VOL;
  if VCB( VOL ).VTSK = null then
    VCB( VOL ).VTSK := new SEMAPHORE;
  end if;
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 950 après le lot 6g. **Ancre :** `VTSK => new SEMAPHORE`

Bloc à remplacer :
```ada
                      VTSK              => new SEMAPHORE
```
Bloc à insérer :
```ada
                      VTSK              => VCB( VOL ).VTSK   --| LOT 6H : LA TACHE DU NUMERO DE VOLUME, GARDEE D'UN MONTAGE
                                                             --| A L'AUTRE (CHAQUE MONTAGE EN CREAIT UNE, JAMAIS FINIE)
```


Les traces sont retirées :

`src/impl_sys/kalinda-files-impl.adb`, ligne 957 après le lot 6g. **Ancre :** `text_io.put_line( "MOUNT DVI.INFO.NBOFALB " & ALB_OFS'IMAGE( DVI.INFO.NBOFALB ) );`

Bloc à supprimer :
```ada
text_io.put_line( "MOUNT DVI.INFO.NBOFALB " & ALB_OFS'IMAGE( DVI.INFO.NBOFALB ) );
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 974–976 après le lot 6g. **Ancre :** `text_io.put_line( "MOUNT amap size " & natural'image( MAP'size ) );`

Bloc à supprimer :
```ada
text_io.put_line( "MOUNT amap size " & natural'image( MAP'size ) );
text_io.put_line( "MOUNT amap first " & ALB_OFS'image( MAP'first ) );
text_io.put_line( "MOUNT amap last " & ALB_OFS'image( MAP'last ) );
```


La dernière trace, l'ordre d'ouverture des arbres et la Corbeille :

`src/impl_sys/kalinda-files-impl.adb`, lignes 990–994 après le lot 6g. **Ancre :** `text_io.put_line( "MOUNT amap bmap'size " & INTEGER'IMAGE( BMAP'size ) );`

Bloc à remplacer :
```ada
text_io.put_line( "MOUNT amap bmap'size " & INTEGER'IMAGE( BMAP'size ) );

  end;
  CATTREES.BTOPEN( VCB( VOL ).DSK_INFO.CATTREE, VOL );       --| OUVRIR LES ARBRES
  XTTREES.BTOPEN ( VCB( VOL ).DSK_INFO.XTTREE, VOL );
```
Bloc à insérer :
```ada
    end;

  end;
  XTTREES.BTOPEN ( VCB( VOL ).DSK_INFO.XTTREE, VOL );        --| OUVRIR LES ARBRES. LOT 6H : CELUI DES EXTENSIONS D'ABORD, LE
  CATTREES.BTOPEN( VCB( VOL ).DSK_INFO.CATTREE, VOL );       --| CATALOGUE Y CHERCHE SES BLOCS AU-DELA DE SON TRIPLET (DANS
                                                             --| L'AUTRE ORDRE, UN CATALOGUE DE PLUS DE TROIS EXTENSIONS
                                                             --| EMPECHAIT DE MONTER LE VOLUME)
  RECOMPTE_CORBEILLE( VOL );                                 --| LOT 6H
```

