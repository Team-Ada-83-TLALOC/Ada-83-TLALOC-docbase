# KALINDA — Lot 6h, suite (2) : les blocs de `kalinda-files-impl.adb`, fin

Suite de `KALINDA_LOT_6H_SUITE.md`. Les sections 6h.1 à 6h.9 sont dans `KALINDA_LOT_6H.md`.

## `src/impl_sys/kalinda-files-impl.adb` (suite)

### `FLUSH_VOL`, `UNMOUNT`, `OFFLINE`, `EJECT` (6h.7)

`src/impl_sys/kalinda-files-impl.adb`, lignes 1006–1008 après le lot 6g. **Ancre :** `if VOL = NO_VOLUME then return; end if;`

Bloc à remplacer :
```ada
  if VOL = NO_VOLUME then return; end if;
  VCB( VOL ).VTSK.ATT;
  SYNC_FLUSH( VOL );
```
Bloc à insérer :
```ada
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;  --| LOT 6H : NI NUL NI DEMONTE
  VCB( VOL ).VTSK.ATT;
  begin
    if not VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then  --| LOT 6H : UN VOLUME EJECTE N'A RIEN A ECRIRE (SA CARTE EST
      SYNC_FLUSH( VOL );                                     --| RENDUE : C'EST UNE ZONE LIBEREE QUI PARTAIT SUR LE DISQUE DU
    end if;                                                  --| LECTEUR)
  exception
    when others => VCB( VOL ).VTSK.FIN;                      --| LOT 6H : NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1020–1022 après le lot 6g. **Ancre :** `if VOL = NO_VOLUME then return; end if;`

Bloc à remplacer :
```ada
  if VOL = NO_VOLUME then return; end if;
  VCB( VOL ).VTSK.ATT;
  SYNC_UNMOUNT( VOL );
```
Bloc à insérer :
```ada
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_UNMOUNT( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1035–1037 après le lot 6g. **Ancre :** `if VOL = NO_VOLUME then return; end if;`

Bloc à remplacer :
```ada
  if VOL = NO_VOLUME then return; end if;
  VCB( VOL ).VTSK.ATT;
  SYNC_OFFLINE( VOL );
```
Bloc à insérer :
```ada
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_OFFLINE( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1049–1051 après le lot 6g. **Ancre :** `if VOL = NO_VOLUME then return; end if;`

Bloc à remplacer :
```ada
  if VOL = NO_VOLUME then return; end if;
  VCB( VOL ).VTSK.ATT;
  SYNC_EJECT( VOL );
```
Bloc à insérer :
```ada
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_EJECT( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


### `VOLNAMED`, `TRANSLATE` (6h.1)

`src/impl_sys/kalinda-files-impl.adb`, ligne 1127 après le lot 6g. **Ancre :** `if FN.LEN = NOM'LENGTH and then FN.S( 1 .. NATURAL( FN.LEN ) ) = NOM then`

Bloc à remplacer :
```ada
      if FN.LEN = NOM'LENGTH and then FN.S( 1 .. NATURAL( FN.LEN ) ) = NOM then
```
Bloc à insérer :
```ada
      if NOM'LENGTH <= 31 and then MEME_NOM( FN, COPY( NOM ) ) then  --| LOT 6H : A LA CASSE PRES, COMME LES NOMS D'ELEMENTS
```


L'ancien `TRANSLATE` devient `PARCOURT_CHEMIN` (son en-tête et son `end`), et refuse un volume éjecté nommé dans le chemin :

`src/impl_sys/kalinda-files-impl.adb`, ligne 1195 après le lot 6g. **Ancre :** `procedure TRANSLATE ( BASE :FOLDER;`

Bloc à remplacer :
```ada
          procedure                               TRANSLATE                               ( BASE :FOLDER;
```
Bloc à insérer :
```ada
          procedure                               PARCOURT_CHEMIN                         ( BASE :FOLDER;
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 1289 après le lot 6g. **Ancre :** `end if;`

Bloc à remplacer :
```ada
        end if;
```
Bloc à insérer :
```ada
        end if;
        EN_LIGNE( FOLLOW.VOL );                              --| LOT 6H : PAS UN VOLUME EJECTE
```


Le nouveau `TRANSLATE` le suit :

`src/impl_sys/kalinda-files-impl.adb`, ligne 1379 après le lot 6g. **Ancre :** `end TRANSLATE; (la dernière ligne de l'ancien corps)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

end       PARCOURT_CHEMIN;
          --------------------------------------------------------------------------------------------------------------

                                                  ---------
          procedure                               TRANSLATE                               ( BASE :FOLDER;
                                                                                            PATH_NAME :STRING;
                                                                                            FOLD :out FOLDER;
                                                                                            NAME :out FILNAM;
                                                                                            ELT_TYPE :out CAT_ELTTYPE )
is                                                           --| LOT 6H : LE CHEMIN EST PARCOURU PAR PARCOURT_CHEMIN (L'ANCIEN
  F                 : FOLDER;                                --| TRANSLATE), PUIS LE NOM EST CHERCHE A LA CASSE PRES ET RENDU
  N                 : FILNAM            := ( 0, ( others => ' ' ) );  --| COMME LE CATALOGUE L'ECRIT : TOUTES LES OPERATIONS PAR NOM
  T                 : CAT_ELTTYPE;                           --| PASSENT ICI. UN CHEMIN OU UN NOM VIDE : NAME_ERROR (CREATE
  TROUVE            : BOOLEAN;                               --| FAISAIT UN ELEMENT SANS NOM) ; UN VOLUME EJECTE : VOLOFFLINE
begin
  if PATH_NAME'LENGTH = 0 then
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  if BASE.VOL /= NO_VOLUME then
    EN_LIGNE( BASE.VOL );
  end if;
  PARCOURT_CHEMIN( BASE, PATH_NAME, F, N, T );
  EN_LIGNE( F.VOL );
  if N.LEN = 0 then
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  CHERCHE_NOM( F, N, TROUVE );
  FOLD     := F;
  NAME     := N;
  ELT_TYPE := T;

```


### Les opérations sur un fichier ouvert (6h.2, 6h.6, 6h.7, 6h.8)

Toutes prennent le même schéma : `CONTROLE_FICHIER`, `EN_LIGNE` si l'opération va au disque, le mode pour celles qui changent le fichier, puis le verrou et l'opération dans un bloc qui le rend.

`CLOSE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1472–1478 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_CLOSE( FILE );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );                                  --| LOT 6H : STATUS_ERROR (ETAIT CONSTRAINT_ERROR)
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_CLOSE( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`DELETE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1514–1521 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_DELETE( FILE );
  VCB( VOL ).VTSK.FIN;
  CATALOGUE_CHANGE;                                          --| LOT 5E : LE BUREAU RELIRA SES FENETRES
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_DELETE( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;
```


`INDEX` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1529–1539 après le lot 6g. **Ancre :** `return POSITIVE`

Bloc à remplacer :
```ada
                                                                                                    return POSITIVE
is
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC    : FCB     renames VCB(FILE.VOL).HVOL.all.all.T( FILE.IDX );
  begin
    return POSITIVE( FC.MARK );
  end;
```
Bloc à insérer :
```ada
                                                                                                    return NATURAL
is
begin
  CONTROLE_FICHIER( FILE );
  return NATURAL( VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MARK );  --| LOT 6H : 0 AU DEBUT DU FICHIER (POSITIVE LEVAIT
                                                             --| CONSTRAINT_ERROR)
```


`SET_INDEX` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1546–1556 après le lot 6g. **Ancre :** `TO :POSITIVE )`

Bloc à remplacer :
```ada
                                                                                                    TO :POSITIVE )

is
  VOL     :constant VOLUME    := FILE.VOL;
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_SET_INDEX( FILE, TO );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
                                                                                                    TO :NATURAL )

is
  VOL     :constant VOLUME    := FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_SET_INDEX( FILE, TO );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`SIZE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1567–1574 après le lot 6g. **Ancre :** `if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;`

Bloc à remplacer :
```ada
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC    : FCB     renames VCB(FILE.VOL).HVOL.all.all.T( FILE.IDX );
  begin
    return NATURAL( FC.LEOF );
  end;
```
Bloc à insérer :
```ada
  CONTROLE_FICHIER( FILE );
  return NATURAL( VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).LEOF );
```


`SET_SIZE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1586–1592 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_SET_SIZE( FILE, LEOF );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then  --| LOT 6H : UN CHEMIN EN LECTURE NE CHANGE PAS LE FICHIER
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_SET_SIZE( FILE, LEOF );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`MODE`, `NAME`, `FORM` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1603–1610 après le lot 6g. **Ancre :** `if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;`

Bloc à remplacer :
```ada
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC    : FCB     renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  begin
    return FC.MODE;
  end;
```
Bloc à insérer :
```ada
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MODE;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1621–1628 après le lot 6g. **Ancre :** `if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;`

Bloc à remplacer :
```ada
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC    : FCB     renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  begin
    return FC.NAME;
  end;
```
Bloc à insérer :
```ada
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).NAME;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1639–1646 après le lot 6g. **Ancre :** `if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;`

Bloc à remplacer :
```ada
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    FC    : FCB     renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  begin
    return FC.FORM;
  end;
```
Bloc à insérer :
```ada
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FORM;
```


`ALLOCATE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1669–1675 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_ALLOCATE( FILE, SIZE, CONTIGUS );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_ALLOCATE( FILE, SIZE, CONTIGUS );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`FLUSH_FILE` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1685–1691 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
  SYNC_FLUSH( FILE );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_FLUSH( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`FILE_INPUT`, `FILE_OUTPUT` :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1714–1721 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
--  SYNC_INPUT( FILE, SIZE, A'ADDRESS );
  SYNC_INPUT( FILE, SIZE, A );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_INPUT( FILE, SIZE, A );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


`src/impl_sys/kalinda-files-impl.adb`, lignes 1733–1740 après le lot 6g. **Ancre :** `begin`

Bloc à remplacer :
```ada
begin
  VCB( VOL ).VTSK.ATT;
--  SYNC_OUTPUT( FILE, SIZE, A'ADDRESS );
  SYNC_OUTPUT( FILE, SIZE, A );
  VCB( VOL ).VTSK.FIN;
exception
  when others => VCB( VOL ).VTSK.FIN;
    raise;
```
Bloc à insérer :
```ada
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then  --| LOT 6H : PAS D'ECRITURE PAR UN CHEMIN EN LECTURE
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_OUTPUT( FILE, SIZE, A );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
```


### `SET_F_INFO`, `SET_CAT_INFO` (6h.8)

`src/impl_sys/kalinda-files-impl.adb`, lignes 1917–1923 après le lot 6g. **Ancre :** `ELT_TYPE : CAT_ELTTYPE;`

Bloc à remplacer :
```ada
  ELT_TYPE          : CAT_ELTTYPE;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  CATTREES.BTMODIFY (         T         => VCB( FOLD.VOL ).DSK_INFO.CATTREE,
                              KEY       => ( DESK_REC, FOLD.ID, NAM ),
                              DATA      => ( DESK_REC, FI )
                    );
```
Bloc à insérer :
```ada
  ELT_TYPE          : CAT_ELTTYPE;
  CLETROUVEE        : KTKEY;
  ACTUEL            : KTLEAF;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  CATTREES.BTFIND(  T         => VCB( FOLD.VOL ).DSK_INFO.CATTREE,  --| LOT 6H : L'ENREGISTREMENT ACTUEL. FILES TIENT LE GENRE, LA
                    KEY       => ( DESK_REC, FOLD.ID, NAM ),  --| VALENCE ET L'IDENTIFICATEUR : ILS SONT GARDES (L'APPELANT
                    TROUVEE   => CLETROUVEE,                 --| ECRIVAIT LE FINFO ENTIER : UNE VALENCE LUE AVANT UNE
                    DATA      => ACTUEL                      --| CREATION, OU UN IDENTIFICATEUR FAUX, PASSAIENT AU CATALOGUE)
                    );
  if FI.ELTYP /= ACTUEL.DINFO.ELTYP then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  declare
    NOUVEAU         : KTLEAF            := ( DESK_REC, FI );
  begin
    NOUVEAU.DINFO.VALENCE := ACTUEL.DINFO.VALENCE;
    case FI.ELTYP is
      when FILE_ELT   => NOUVEAU.DINFO.IFIL := ACTUEL.DINFO.IFIL;
      when FOLDER_ELT => NOUVEAU.DINFO.IFOL := ACTUEL.DINFO.IFOL;
    end case;
    CATTREES.BTMODIFY (       T         => VCB( FOLD.VOL ).DSK_INFO.CATTREE,
                              KEY       => ( DESK_REC, FOLD.ID, NAM ),
                              DATA      => NOUVEAU
                      );
  end;
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 1976 après le lot 6g. **Ancre :** `VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;                                        --| LOT 6H : UN INDICATEUR A CHANGE, LE BUREAU RELIRA
```


### `GET_VOL_INFO` (6h.7)

Un volume démonté n'a plus de poignée (`SYNC_UNMOUNT` la rend) : il est dit hors ligne. Le Bureau appelle `GET_VOL_INFO` sur son volume de démarrage après l'avoir démonté.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1859 après le lot 6g. **Ancre :** `INFO.FLAGS( IS_OFFLINE ) := VCB( OFVOLUME ).HVOL.all.all.E.FLAGS( IS_OFFLINE );`

Bloc à remplacer :
```ada
  INFO.FLAGS( IS_OFFLINE ) := VCB( OFVOLUME ).HVOL.all.all.E.FLAGS( IS_OFFLINE );  --| UN VOLUME EJECTE PARAISSAIT EN LIGNE)
```
Bloc à insérer :
```ada
  INFO.FLAGS( IS_OFFLINE ) := VOLS."="( VCB( OFVOLUME ).HVOL, null )  --| LOT 6H : UN VOLUME DEMONTE (SA TABLE EST RENDUE) SE DIT HORS
                              or else VCB( OFVOLUME ).HVOL.all.all.E.FLAGS( IS_OFFLINE );  --| LIGNE : LE BUREAU INTERROGE ENCORE SON VOLUME DE DEMARRAGE
                                                             --| APRES L'AVOIR JETE
```

