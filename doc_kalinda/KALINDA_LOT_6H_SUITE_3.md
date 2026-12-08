# KALINDA — Lot 6h, suite (3) : les blocs de `SYNC`, début

Suite de `KALINDA_LOT_6H_SUITE_2.md`. Les sections 6h.1 à 6h.9 sont dans `KALINDA_LOT_6H.md`.

## `src/impl_sys/kalinda-files-impl-sync.adb`

### `SYNC_ALLOCATE` (6h.5)

Réécrite en plusieurs endroits, elle est donnée entière (lignes 13 à 114 après le lot 6g) :

```ada
          procedure                     SYNC_ALLOCATE                           ( FILE     :FILE_TYPE;
                                                                                  SIZE     :in out POSITIVE;
                                                                                  CONTIGUS :BOOLEAN := TRUE )
is                                                           --| AJOUTER SIZE OCTETS AU FICHIER, PAR GROUPES DE FC.ALLOC BLOCS
  VO                          : VOLS.OBJET                  renames VCB( FILE.VOL ).HVOL.all.all;  --| D'ALLOCATION ("CLUMPS") ; EN SORTIE SIZE DONNE LES OCTETS
  FC                          : FCB                         renames VO.T( FILE.IDX );  --| ALLOUES (COMME Allocate). LA DERNIERE EXTENSION EST PROLONGEE
  DVI                         : DSK_VOL_INFO                renames VCB( FILE.VOL ).DSK_INFO;  --| TANT QUE LE BLOC SUIVANT EST LIBRE ; SINON UNE EXTENSION EST
  subtype BMAP                is BLOKMAP( 1 .. DVI.INFO.NBOFALB );  --| OUVERTE AU PREMIER BLOC LIBRE, DANS LE TRIPLET COURANT OU UN
  ABM                         : BMAP;                       for ABM use at VO.E.AMAP;  --| NOUVEAU TRIPLET DE L'ARBRE DES EXTENSIONS. CONTIGUS N'EST
  OCTETS_ALB                  : constant LONG               := LONG( DVI.INFO.LOB_IN_ALB ) * LONG( TYPES.DISK_BLOC'LENGTH );  --| PAS EXPLOITE
  REQUIS            : LONG                        := ( LONG( SIZE ) + OCTETS_ALB - 1 ) / OCTETS_ALB;  --| BLOCS D'ALLOCATION DEMANDES (C'ETAIT OCTETS / CLUMP)
  ALLOUES           : LONG                        := 0;
  NB_FALB           : constant FALB_SIZ := FALB_SIZ( FC.PEOF / OCTETS_ALB );  --| BLOCS D'ALLOCATION DEJA AU FICHIER
  TRIPLET           : XTTRIPLE                    := FC.EXT;  --| LE TRIPLET QUI PORTE LA DERNIERE EXTENSION :
  DANS_FCB                    : BOOLEAN           := TRUE;   --| CELUI DU FCB, OU UN TRIPLET DE L'ARBRE DE CLE CLE,
  CLE                         : XTKEY;                       --| A CREER SI NOUVEAU
  NOUVEAU           : BOOLEAN           := FALSE;
  IX                          : IXT                         := IXT'FIRST;  --| DERNIERE EXTENSION NON VIDE DU TRIPLET (OU LA PREMIERE)

  procedure RANGE_TRIPLET is                                 --| REPORTER LE TRIPLET COURANT A SA PLACE
  begin
    if DANS_FCB then
      FC.EXT := TRIPLET;
    elsif NOUVEAU then
      if TRIPLET( IXT'FIRST ).SIZE > 0 then                  --| LOT 6H : PAS DE TRIPLET VIDE DANS L'ARBRE
        XTTREES.BTADD ( DVI.XTTREE, CLE, TRIPLET );
      end if;
      NOUVEAU := FALSE;
    else
      XTTREES.BTMODIFY( DVI.XTTREE, CLE, TRIPLET );
    end if;
  end RANGE_TRIPLET;

  procedure ABANDON is                                       --| LOT 6H : PLUS DE PLACE EN COURS DE ROUTE (L'ARBRE DES
  begin                                                      --| EXTENSIONS A PRIS LES DERNIERS BLOCS, OU NE PEUT PLUS
    FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;               --| GRANDIR) : CE QUI EST ALLOUE RESTE AU FICHIER, TOUT EST
    if ALLOUES > 0 then                                      --| COHERENT, ET USE_ERROR (dskFulErr)
      FC.FLAGS( FILECHANGED ) := TRUE;
      PARTAGE( FILE );
    end if;
    raise IO_EXCEPTIONS.USE_ERROR;
  end ABANDON;

begin
  if FC.ALLOC > 1 then                                       --| ARRONDIR AU GROUPE
    REQUIS := ( REQUIS + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;
  if REQUIS > LONG( DVI.INFO.NBOFFREEALB ) then              --| LOT 6H : PAS ASSEZ DE BLOCS LIBRES POUR DES GROUPES ENTIERS :
    REQUIS := ( LONG( SIZE ) + OCTETS_ALB - 1 ) / OCTETS_ALB;  --| LE STRICT NECESSAIRE ; PAS ASSEZ POUR LUI : USE_ERROR SANS
    if REQUIS > LONG( DVI.INFO.NBOFFREEALB ) then            --| RIEN ALLOUER (L'ALLOCATION S'ARRETAIT EN ROUTE, LES BLOCS
      raise IO_EXCEPTIONS.USE_ERROR;                         --| PRIS N'ETANT PAS RETIRES DU COMPTE DES BLOCS LIBRES)
    end if;
  end if;

  declare                                                    --| OU EST LA FIN DU FICHIER ?
    CUMUL           : FALB_SIZ                    := 0;
  begin
    for I in IXT loop
      CUMUL := CUMUL + TRIPLET( I ).SIZE;
    end loop;
    if CUMUL < NB_FALB then                                  --| AU-DELA DU TRIPLET DU FCB : LE DERNIER TRIPLET DU FICHIER
      DANS_FCB := FALSE;
      XTTREES.BTFIND( DVI.XTTREE, ( FC.DATAFORK, FC.IFIL, FALB'LAST ), CLE, TRIPLET );
      if CLE.DATAFORK /= FC.DATAFORK or CLE.IFIL /= FC.IFIL then
        raise IO_EXCEPTIONS.DEVICE_ERROR;                    --| ARBRE DES EXTENSIONS INCOHERENT
      end if;
    end if;
  end;
  for I in IXT loop
    if TRIPLET( I ).SIZE > 0 then IX := I; end if;
  end loop;

  while ALLOUES < REQUIS loop
    declare
      B             : ALB_OFS           := TRIPLET( IX ).STARTALB + ALB_SIZ( TRIPLET( IX ).SIZE );  --| BLOC QUI SUIT LA DERNIERE EXTENSION
    begin
      if TRIPLET( IX ).SIZE > 0 and then B <= ABM'LAST and then not ABM( B ) then  --| LIBRE : PROLONGER
        TRIPLET( IX ).SIZE := TRIPLET( IX ).SIZE + 1;
      else                                                   --| SINON NOUVELLE EXTENSION AU PREMIER BLOC LIBRE
        if TRIPLET( IX ).SIZE > 0 then                       --| EMPLACEMENT SUIVANT, LA PREMIERE EXTENSION RESTANT EN TETE
          if IX < IXT'LAST then                              --| ("STARTALB = 1" PASSAIT POUR UNE ABSENCE : LE CATALOGUE,
            IX := IX + 1;                                    --| QUI COMMENCE AU BLOC 1, PERDAIT SA PREMIERE EXTENSION)
          else                                               --| TRIPLET PLEIN : LE RANGER, EN OUVRIR UN DANS L'ARBRE
            RANGE_TRIPLET;
            if FC.IFIL = ID_ARBRE_EXTENSIONS then            --| L'ARBRE DES EXTENSIONS NE PEUT DEPASSER SON TRIPLET :
              ABANDON;                                       --| SES BLOCS SUIVANTS SERAIENT DECRITS DANS LUI-MEME
            end if;
            begin                                            --| LOT 6H : LE NOEUD QUE POURRA DEMANDER LE NOUVEAU TRIPLET EST
              XTTREES.BTRESERVE( DVI.XTTREE, 1 );            --| RESERVE AVANT DE CHOISIR LE BLOC (L'ARBRE PEUT GRANDIR ICI,
            exception                                        --| PAS AU MILIEU D'UNE INSERTION)
              when IO_EXCEPTIONS.USE_ERROR => ABANDON;
            end;
            CLE      := ( FC.DATAFORK, FC.IFIL, FALB( NB_FALB + FALB_SIZ( ALLOUES ) + 1 ) );
            TRIPLET  := ( others=> ( 1, 0 ) );
            IX       := IXT'FIRST;
            DANS_FCB := FALSE;
            NOUVEAU  := TRUE;
          end if;
        end if;
        B := ABM'FIRST;
        while B <= ABM'LAST and then ABM( B ) loop
          B := B + 1;
        end loop;
        if B > ABM'LAST then
          RANGE_TRIPLET;
          ABANDON;                                           --| VOLUME PLEIN (dskFulErr)
        end if;
        TRIPLET( IX ) := ( B, 1 );
      end if;
      ABM( B ) := TRUE;                                      --| LE BLOC EST MARQUE OCCUPE ET RETIRE DU COMPTE DES BLOCS
      DVI.INFO.NBOFFREEALB := DVI.INFO.NBOFFREEALB - 1;      --| LIBRES (LOT 6H : UN A UN, LE COMPTE RESTE JUSTE SI L'ON
    end;                                                     --| S'ARRETE EN ROUTE)
    ALLOUES := ALLOUES + 1;
  end loop;

  RANGE_TRIPLET;
  FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;                 --| NOUVELLE FIN PHYSIQUE
  FC.FLAGS( FILECHANGED ) := TRUE;                           --| LOT 6H : A REPORTER AU CATALOGUE, ET CONNU DES AUTRES CHEMINS
  PARTAGE( FILE );                                           --| D'ACCES DU FICHIER
  SIZE := POSITIVE( ALLOUES * OCTETS_ALB );

end       SYNC_ALLOCATE;
```

### `REPORTE_AU_CATALOGUE`, `SYNC_FLUSH` (6h.7)

`REPORTE_AU_CATALOGUE` est nouvelle ; `SYNC_FLUSH` d'un volume est réécrite (lignes 117 à 139, avec leurs quatre lignes de trace). Les deux, à la place de l'ancienne `SYNC_FLUSH` :

```ada
          procedure                     REPORTE_AU_CATALOGUE                    ( FILE :FILE_TYPE )
is                                                           --| LOT 6H : LES FINS ET LES EXTENSIONS D'UN FICHIER OUVERT ET
  VT                          : VOLS.TABLE_ELEMENTS         renames VCB( FILE.VOL ).HVOL.all.all.T;  --| MODIFIE PASSENT A SON ENREGISTREMENT FICHIER, ET SA DATE DE
  FC                          : FCB                         renames VT( FILE.IDX );  --| MODIFICATION A SON ENREGISTREMENT BUREAU. C'ETAIT LE SEUL
  DVI                         : DSK_VOL_INFO                renames VCB( FILE.VOL ).DSK_INFO;  --| FAIT DE CLOSE : UN ARRET AVEC UN FICHIER OUVERT PERDAIT SES
  CLE                         : constant KTKEY    := ( FILE_REC, FC.IOWNER, FC.IFIL );  --| BLOCS, MARQUES OCCUPES ET ABSENTS DU CATALOGUE
  KTL                         : KTLEAF;
  CLETROUVEE                  : KTKEY;
  F                           : OFILE_NUMBER      := VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;
begin
  if not FC.FLAGS( FILECHANGED ) then
    return;
  end if;
  CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, KTL );
  if FC.DATAFORK then
    KTL.DAT_LEOF := FC.LEOF; KTL.DAT_PEOF := FC.PEOF; KTL.DAT_XTT := FC.EXT;
  else
    KTL.RES_LEOF := FC.LEOF; KTL.RES_PEOF := FC.PEOF; KTL.RES_XTT := FC.EXT;
  end if;
  KTL.ALLOC := FC.ALLOC;
  CATTREES.BTMODIFY( DVI.CATTREE, CLE, KTL );
  declare
    CLE_BUREAU                : constant KTKEY    := ( DESK_REC, FC.IOWNER, FC.NAM );
    BUREAU                    : KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE_BUREAU, CLETROUVEE, BUREAU );
    BUREAU.DINFO.MODIF_DATE := CALENDAR.CLOCK;
    CATTREES.BTMODIFY( DVI.CATTREE, CLE_BUREAU, BUREAU );
  end;
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;
  while F /= 0 loop                                          --| REPORTE POUR TOUS SES CHEMINS D'ACCES
    if VT( F ).IFIL = FC.IFIL then
      VT( F ).FLAGS( FILECHANGED ) := FALSE;
    end if;
    F := VT( F ).NEXT;
  end loop;
exception
  when CATTREES.LEAFNOTFOUND =>                              --| LE FICHIER OUVERT N'EST PLUS AU CATALOGUE
    raise IO_EXCEPTIONS.DEVICE_ERROR;

end       REPORTE_AU_CATALOGUE;
          --------------------
                                        ----------
          procedure                     SYNC_FLUSH                              ( VOL :VOLUME )

is                                                           --| LOT 6H : D'ABORD LE CATALOGUE DES FICHIERS OUVERTS, PUIS
  subtype BKM                 is BLOKMAP( 1 .. VCB( VOL ).DSK_INFO.INFO.NBOFALB );  --| TOUTES LES PAGES MODIFIEES (CELLES DES FICHIERS OUVERTS
  procedure BLOKMAP_OUTPUT    is new DEVICES.OUTPUT( BKM );  --| N'ETAIENT PAS ECRITES), L'ENREGISTREMENT DE VOLUME ET LA
  VO                          : VOLS.OBJET                  renames VCB( VOL ).HVOL.all.all;  --| CARTE : LE DISQUE EST ALORS COHERENT
  F                           : OFILE_NUMBER                := VO.E.OPENFILES;
begin
  while F /= 0 loop
    if VO.T( F ).IFIL > ID_ARBRE_CATALOGUE then              --| PAS LES DEUX ARBRES, DONT L'EMPLACEMENT EST AVEC LE VOLUME
      REPORTE_AU_CATALOGUE( ( VOL, F ) );
    end if;
    F := VO.T( F ).NEXT;
  end loop;
  CACHES.FLUSH( VO.E.CACHE );
  DSK_VOL_INFO_OUTPUT( VO.E.PERIPH, 3, VCB( VOL ).DSK_INFO );
  declare
    ABM   : BKM; for ABM use at VO.E.AMAP;
  begin
    BLOKMAP_OUTPUT( VO.E.PERIPH, 4, ABM );
  end;

end       SYNC_FLUSH;
```

### `SYNC_UNMOUNT` (6h.7)

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 201 après le lot 6g. **Ancre :** `end if;`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  CACHES.DESTROY( VCB( VOL ).HVOL.all.all.E.CACHE );         --| LOT 6H : LE CACHE (67 KO) ET LA TABLE DES BLOCS DE CONTROLE
  VOLS.DISPOS_HANDLE( VCB( VOL ).HVOL );                     --| SONT RENDUS (ILS RESTAIENT ALLOUES A CHAQUE DEMONTAGE) ; LA
  VCB( VOL ).HVOL := null;                                   --| POIGNEE NULLE DIT LE NUMERO DE VOLUME LIBRE
```


### `SYNC_CREATE` (6h.5, 6h.9)

Les quatre lignes de trace en commentaire laissent la place aux deux contrôles :

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 273–276 après le lot 6g. **Ancre :** `--put_line( "SYNC_CREATE nbofalb " & ALB_OFS'image( VCB( FOLD.VOL ).DSK_INFO.INFO.NBOFALB `

Bloc à remplacer :
```ada
--put_line( "SYNC_CREATE nbofalb " & ALB_OFS'image( VCB( FOLD.VOL ).DSK_INFO.INFO.NBOFALB ) );
--put_line( "SYNC_CREATE blokmap size " & natural'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'size ) );
--put_line( "SYNC_CREATE blokmap first " & ALB_OFS'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'first ) );
--put_line( "SYNC_CREATE blokmap last " & ALB_OFS'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'last ) );
```
Bloc à insérer :
```ada
    declare                                                  --| LOT 6H : LE DOSSIER PARENT EXISTE-T-IL ENCORE ? (UNE
      LIEN          : KTLEAF;                                --| REFERENCE GARDEE APRES SA DESTRUCTION FAISAIT UN ELEMENT
      CLETROUVEE    : KTKEY;                                 --| ORPHELIN, PUIS LEAFNOTFOUND)
    begin
      CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> FOLD.ID), CLETROUVEE, LIEN );
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
    end;
    CATTREES.BTRESERVE( DVI.CATTREE, 2 );                    --| LOT 6H : DEUX INSERTIONS VONT SUIVRE ; SI LE VOLUME EST PLEIN,
                                                             --| USE_ERROR ICI, AVANT D'AVOIR RIEN CHANGE
```


### `SYNC_RENAME` (6h.1, 6h.5, 6h.8)

Donnée entière (lignes 379 à 417) :

```ada
          procedure                     SYNC_RENAME                             ( FOLD     :FOLDER;
                                                                        NAM      :FILNAM;
                                                                        NOUVEAU :FILNAM )
is                                                           --| LA CLE DE L'ENREGISTREMENT BUREAU CHANGE : SUPPRESSION PUIS
  DVI               : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;  --| INSERTION
  ANCIENNE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);
  NOUVELLE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NOUVEAU);
  BUREAU  : KTLEAF;
  CLETROUVEE        : KTKEY;
  PRIS              : FILNAM            := NOUVEAU;
  TROUVE            : BOOLEAN;
begin
  if NOUVELLE = ANCIENNE then                                --| NOM INCHANGE
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );  --| L'ELEMENT A RENOMMER
  exception
    when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  if BUREAU.DINFO.ELTYP = FILE_ELT and then ( NAM.S( 1 ) = '#' ) /= ( NOUVEAU.S( 1 ) = '#' ) then  --| LOT 6H : LE "#" DE TETE DIT QUELLE PARTIE (DONNEES OU
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| RESSOURCES) PORTE LE CONTENU : LE POSER OU L'OTER FAISAIT
  end if;                                                    --| PARAITRE LE FICHIER VIDE
  CHERCHE_NOM( FOLD, PRIS, TROUVE );                         --| LE NOUVEAU NOM EST-IL DEJA PRIS ? (LOT 6H : A LA CASSE PRES ;
  if TROUVE and then not MEME_NOM( PRIS, NAM ) then          --| S'IL N'EST PRIS QUE PAR L'ELEMENT LUI-MEME, C'EST SA CASSE
    raise IO_EXCEPTIONS.USE_ERROR;                           --| QUE L'ON CHANGE)
  end if;
  CATTREES.BTRESERVE( DVI.CATTREE, 1 );                      --| LOT 6H : L'INSERTION AURA SES NOEUDS
  CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
  CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );        --| MEME ENREGISTREMENT BUREAU SOUS LA NOUVELLE CLE
  if BUREAU.DINFO.ELTYP = FOLDER_ELT then                    --| LE LIEN REMONTANT D'UN DOSSIER PORTE SON NOM
    CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> BUREAU.DINFO.IFOL),
                               (LTYPE=> UP_LNK, IUP_OWNER=> FOLD.ID, NAM=> NOUVEAU) );
    if BUREAU.DINFO.IFOL = 1 then                            --| RACINE : C'EST AUSSI LE NOM DU VOLUME
      DVI.NOM := NOUVEAU;
    end if;
  else                                                       --| LOT 6H : UN FICHIER OUVERT SUIT SON NOM (LE BLOC DE CONTROLE
    declare                                                  --| GARDAIT L'ANCIEN : DELETE NE TROUVAIT PLUS LE FICHIER)
      VT            : VOLS.TABLE_ELEMENTS         renames VCB( FOLD.VOL ).HVOL.all.all.T;
      F             : OFILE_NUMBER                := VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
    begin
      while F /= 0 loop
        if VT( F ).IFIL = BUREAU.DINFO.IFIL then
          VT( F ).NAM := NOUVEAU;
        end if;
        F := VT( F ).NEXT;
      end loop;
    end;
  end if;
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;                     --| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );                                    --| MAJ DU VOLUME

end       SYNC_RENAME;
```

### `SYNC_CAT_MOVE` (6h.1, 6h.5, 6h.9)

Le nom pris à la casse près, et la destination qui doit exister :

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 440–446 après le lot 6g. **Ancre :** `declare`

Bloc à remplacer :
```ada
  declare
    AUTRE : KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, NOUVELLE, CLETROUVEE, AUTRE );  --| LE NOM EST-IL DEJA PRIS DANS LA DESTINATION ?
    raise IO_EXCEPTIONS.USE_ERROR;
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => null;
```
Bloc à insérer :
```ada
  declare                                                    --| LE NOM EST-IL DEJA PRIS DANS LA DESTINATION ? (LOT 6H : A LA
    PRIS  : FILNAM  := NAM;                                  --| CASSE PRES)
    TROUVE          : BOOLEAN;
    LIEN  : KTLEAF;
  begin
    CHERCHE_NOM( VERS, PRIS, TROUVE );
    if TROUVE then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    begin                                                    --| LOT 6H : LA DESTINATION EXISTE-T-ELLE ENCORE ? (SINON
      CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> VERS.ID), CLETROUVEE, LIEN );  --| L'ELEMENT PARTAIT DANS UN DOSSIER DETRUIT)
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
    end;
```


Les nœuds réservés avant le déplacement d'un dossier, puis d'un fichier :

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 465 après le lot 6g. **Ancre :** `end loop;`

Bloc à remplacer :
```ada
      end loop;
```
Bloc à insérer :
```ada
      end loop;
      CATTREES.BTRESERVE( DVI.CATTREE, 1 );                  --| LOT 6H
```


`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 484 après le lot 6g. **Ancre :** `CATTREES.BTFIND ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL), CLETR`

Bloc à remplacer :
```ada
      CATTREES.BTFIND  ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL), CLETROUVEE, FICHIER );
```
Bloc à insérer :
```ada
      CATTREES.BTFIND  ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL), CLETROUVEE, FICHIER );
      CATTREES.BTRESERVE( DVI.CATTREE, 2 );                  --| LOT 6H
```


### `SYNC_OPEN`, `SYNC_FLUSH` d'un fichier, `SYNC_CLOSE` (6h.2, 6h.3, 6h.7)

Les trois sont réécrites (lignes 502 à 657) :

```ada
          procedure                     SYNC_OPEN                               ( FILE     :in out FILE_TYPE;
                                                                                  MODE     :FILE_MODE;
                                                                                  NAME     :STRING;
                                                                                  FORM     :STRING;
                                                                                  FOLD     :FOLDER;
                                                                                  NAM      :FILNAM;
                                                                                  ELT_TYPE :CAT_ELTTYPE )
is                                                           --| LOT 6H : L'ORDRE EST REFAIT. LE FICHIER EST CHERCHE D'ABORD,
  VR                          : VCB_REC           renames VCB( FOLD.VOL );  --| SANS RIEN PRENDRE (LE BLOC DE CONTROLE PRIS EN PREMIER RESTAIT
  DATAFORK                    : constant BOOLEAN  := not ( NAM.LEN > 0 and then NAM.S( 1 ) = '#' );  --| PERDU POUR LE VOLUME SUR UN REFUS) ; LES DEUX
  CLETROUVEE                  : KTKEY;                       --| CHAINES SONT ALLOUEES AVANT DE TOUCHER A LA TABLE DES BLOCS
  KTL                         : KTLEAF;                      --| DE CONTROLE, QU'UNE ALLOCATION PEUT DEPLACER, ET DANS LA
  IFIL                        : FIL_ID;                      --| ZONE DU SYSTEME (ELLES VIVENT AUTANT QUE LE FICHIER OUVERT)
  LEOF, PEOF                  : LONG;
  XT                          : XTTRIPLE;
  ALLOC                       : ALB_SIZ           := VR.DSK_INFO.INFO.ALLOCATION;  --| LE CLUMP DU VOLUME
  CHANGE                      : BOOLEAN           := FALSE;
  JUMEAU                      : OFILE_NUMBER      := VR.HVOL.all.all.E.OPENFILES;
  HN, HF                      : TOOL_UTILS.STRING_HDL;
  F                           : FILE_TYPE;
begin
  begin
    CATTREES.BTFIND(          T         => VR.DSK_INFO.CATTREE,
                              KEY       => (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
                              TROUVEE   => CLETROUVEE,
                              DATA      => KTL
                   );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>     --| ELEMENT ABSENT
      raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  if KTL.DINFO.ELTYP /= FILE_ELT then                        --| VERIFIER QUE LE NOM DESIGNE BIEN UN FICHIER SINON ERREUR
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  IFIL := KTL.DINFO.IFIL;

  while JUMEAU /= 0 loop                                     --| LE FICHIER EST-IL DEJA OUVERT ?
    exit when VR.HVOL.all.all.T( JUMEAU ).IFIL = IFIL;
    JUMEAU := VR.HVOL.all.all.T( JUMEAU ).NEXT;
  end loop;
  if JUMEAU /= 0 then                                        --| OUI : SON ETAT EST CELUI DU CHEMIN DEJA OUVERT (LE CATALOGUE
    LEOF   := VR.HVOL.all.all.T( JUMEAU ).LEOF;              --| N'EST PEUT-ETRE PAS A JOUR)
    PEOF   := VR.HVOL.all.all.T( JUMEAU ).PEOF;
    XT     := VR.HVOL.all.all.T( JUMEAU ).EXT;
    ALLOC  := VR.HVOL.all.all.T( JUMEAU ).ALLOC;
    CHANGE := VR.HVOL.all.all.T( JUMEAU ).FLAGS( FILECHANGED );
  else
    begin
      CATTREES.BTFIND(        T         => VR.DSK_INFO.CATTREE,  --| PUIS CHERCHER LE FILE REC
                              KEY       => (FILE_REC, FOLD.ID, IFIL),
                              TROUVEE   => CLETROUVEE,
                              DATA      => KTL
                     );
    exception
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>   --| CATALOGUE INCOHERENT
        raise IO_EXCEPTIONS.DEVICE_ERROR;
    end;
    if DATAFORK then                                         --| PARTIE DATA
      LEOF := KTL.DAT_LEOF;                                  --| PRENDRE LES FINS LOGIQUE, PHYSIQUE ET TRIPLET EXTENSION
      PEOF := KTL.DAT_PEOF;
      XT   := KTL.DAT_XTT;
    else                                                     --| PARTIE RESOURCE
      LEOF := KTL.RES_LEOF;
      PEOF := KTL.RES_PEOF;
      XT   := KTL.RES_XTT;
    end if;
  end if;

  declare
    Z                         : constant MEMORY.ZONE        := MEMORY.GET_ZONE;
  begin
    MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
    begin
      HN := TOOL_UTILS.NEW_STRING( NAME );                   --| NOM DE FICHIER COMPLET AVEC CHEMIN
      HF := TOOL_UTILS.NEW_STRING( FORM );                   --| OPTIONS EVENTUELLES
      F  := ALLOCENQUEUEFCB( FOLD.VOL );                     --| USE_ERROR S'IL Y A TROP DE FICHIERS OUVERTS
    exception
      when others =>
        if not TOOL_UTILS.STRS."="( HN, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HN ); end if;
        if not TOOL_UTILS.STRS."="( HF, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HF ); end if;
        MEMORY.SET_ZONE( Z );
        raise;
    end;
    MEMORY.SET_ZONE( Z );
  end;

  VR.HVOL.all.all.T( F.IDX ) := (                            --| REMPLIR LE FCB
                        NEXT            => VR.HVOL.all.all.E.OPENFILES,  --| POUR LE CHAINAGE
                        VOL             => F.VOL,            --| VOLUME SUPPORT
                        DATAFORK        => DATAFORK,         --| NATURE DATA OU RESOURCE
                        IOWNER          => FOLD.ID,          --| ID DU PARENT
                        IFIL            => IFIL,             --| ID DE FICHIER
                        FLAGS           => ( OPENED => TRUE, FILECHANGED => CHANGE, others => FALSE ),  --| OUVERT (LOT 6H : CONTROLE_FICHIER S'Y FIE)
                        NAM             => NAM,              --| LE NOM SIMPLE
                        LEOF            => LEOF,             --| FIN LOGIQUE
                        PEOF            => PEOF,             --| FIN PHYSIQUE
                        MARK            => 0,                --| MARQUE AU DEBUT
                        ALLOC           => ALLOC,            --| NOMBRE DE BLOCS PRIS A CHAQUE ALLOCATION
                        EXT             => XT,               --| LE TRIPLET INITIAL D'EXTENSIONS
                        SHARED_STATUS   => NO,
                        MODE            => MODE,             --| MODE D'OUVERTURE ADA
                        NAME            => HN,
                        FORM            => HF
                        );
  VR.HVOL.all.all.E.OPENFILES := F.IDX;
  FILE := F;                                                 --| FILE N'EST CHANGE QUE SI L'OUVERTURE A REUSSI

end       SYNC_OPEN;
          ---------


                                        ----------
          procedure                     SYNC_FLUSH                              ( FILE :FILE_TYPE )
is                                                           --| LOT 6H : LES PAGES NE SONT PLUS REPEREES PAR LEUR FICHIER ;
begin                                                        --| ECRIRE UN FICHIER, C'EST ECRIRE LE VOLUME, QUI RESTE AINSI
  SYNC_FLUSH( FILE.VOL );                                    --| COHERENT SUR LE DISQUE (CATALOGUE ET CARTE COMPRIS)

end       SYNC_FLUSH;
          ----------


                                        ----------
          procedure                     SYNC_CLOSE                              ( FILE :in out FILE_TYPE )

is                                                           --| LOT 6H : UN FICHIER MODIFIE EST REPORTE AU CATALOGUE ET LE
  HN                          : TOOL_UTILS.STRING_HDL       := VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).NAME;  --| VOLUME ECRIT (SYNC_FLUSH) ; UN FICHIER SEULEMENT LU NE FAIT
  HF                          : TOOL_UTILS.STRING_HDL       := VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FORM;  --| RIEN ECRIRE. LE BLOC DE CONTROLE EST RENDU (IL NE L'ETAIT
begin                                                        --| PAS), SES DEUX CHAINES AUSSI (ELLES RESTAIENT ALLOUEES)
  if VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FLAGS( FILECHANGED ) then
    SYNC_FLUSH( FILE.VOL );
  end if;
  LIBERE_FCB( FILE );
  if not TOOL_UTILS.STRS."="( HN, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HN ); end if;
  if not TOOL_UTILS.STRS."="( HF, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HF ); end if;
  FILE.VOL := 0;

end       SYNC_CLOSE;
```
