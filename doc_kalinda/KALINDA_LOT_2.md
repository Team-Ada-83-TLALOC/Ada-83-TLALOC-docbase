# KALINDA — Lot 2 : volumes et dossiers dans le Finder

Base : lot 1 appliqué. Patch : `KALINDA_LOT_2.patch`, 11 fichiers (+296 / −91 lignes).

Les fichiers du Finder (`finder_code*.adb`) et `kalinda-files-impl.adb` ont des fins de ligne CRLF : le patch les conserve. Dans les blocs ci-dessous, les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans les sources, ils restent en colonne 121, en tabulations de 10.

## Objet

| Action | Avant | Après |
|---|---|---|
| Ouvrir le volume (double-clic ou File › Open) | `NAME_ERROR`, arrêt du système | fenêtre du volume ; icône grisée « ouverte » |
| Fermer (File › Close, case de fermeture), puis rouvrir | — | correct ; icône d'origine rétablie ; « Close » reste actif tant qu'il reste une fenêtre |
| Ouvrir un dossier | — | fenêtre qui liste son contenu |
| File › New Folder | `NAME_ERROR` | « Sans titre », puis « Sans titre 2 », … ; nom en édition |
| Arrêt puis relance sur le même `FA` | modifications perdues ; `CONSTRAINT_ERROR` au dessin de l'icône | dossiers relus du disque, avec leur icône et leur position |
| Corbeille ouverte puis fermée | l'icône restait grisée | icône rétablie |

## Une extension de l'interface FILES, à valider

**C'est la seule modification de l'interface publique (`kalinda.ads`).** FILES ne savait pas énumérer un dossier :
- le paramètre `INDEX` de `GET_CAT_INFO` était **ignoré** par l'implantation ;
- `CATINFO` ne portait pas le nom de l'élément.

Le lot fait deux choses :
- **`GET_CAT_INFO( CHEMIN, DOSSIER, INDEX )` avec `INDEX > 0` rend le N-ième élément du dossier désigné**, par ordre de nom, et lève `END_ERROR` au-delà du dernier. C'est la sémantique de `PBGetCatInfo` avec `ioFDirIndex`.
- **`CATINFO` reçoit un champ commun `NAME : FILNAM`**, l'équivalent du `ioNamePtr` du Mac. Les deux seuls agrégats `CATINFO` du système sont dans `SYNC_GET_CAT_INFO` ; personne d'autre n'en construit.

## Défauts corrigés

**FILES**
- **`ACCESS_FOLDER` était un bouchon** qui rendait `NO_FOLDER`.
- **`MOUNT` chaînait chaque volume sur lui-même** (`NEXT => LISTE_DES_VOLUMES`, après `LISTE_DES_VOLUMES := VOL`). `NEXT_VOL( V ) = V` faisait boucler à jamais tout parcours des volumes : `VOLNAMED` sur un nom inconnu, `LOOK_MOUNTED` au montage d'un second volume, et le vidage des volumes à l'arrêt.
- **Le B-arbre gardait sa liste de nœuds libres dans le champ `PREC` de la racine.** Ce champ n'existe que pour une racine *feuille*. Or le volume dépasse 5 enregistrements depuis la création de `Desktop` : sa racine est déjà une tige, et la première allocation de nœud levait `CONSTRAINT_ERROR`. Plus aucun fichier ni dossier ne pouvait être créé.
- **La scission d'une tige ne réécrivait pas le nœud scindé.**
- **`CREATE` acceptait un nom déjà pris**, ce qui mettait une clé en double dans le B-arbre.
- **`CREATE` et `GET_CAT_INFO` ne rendaient pas le verrou du volume sur exception.**
- **`RES_PHYLEN` recevait la longueur logique** de la partie ressource.

**Finder**
- **`BUILD_DIR_LIST` était inachevé** :
  - la valence était lue au mauvais endroit ;
  - la boucle relisait toujours le `FINFO` du dossier lui-même ;
  - aucun nom n'était renseigné ;
  - l'en-tête de la liste n'était pas initialisé.
- **La fenêtre recevait la liste *parente* comme liste à montrer**, et l'indice d'origine *du parent*.
- **`MAJ_WINDOW` restaurait le port *avant* de dessiner la liste**, si bien que les icônes partaient dans un autre port.
- **`ADD` n'écrivait pas le nom** : la ligne était en commentaire faute de compiler, et `TYPES.COPY` règle cette ambiguïté.
- **New Folder passait le chemin `"Sans titre:"`**, qui désigne un volume en syntaxe Mac.
- **`FIN_EDITION_NOM` activait les barres de défilement de la fenêtre de l'élément renommé** (nulle) au lieu de celle de la liste.
- **Shutdown n'écrivait pas les volumes** : le catalogue modifié restait en cache.
- **`SET_ICON` n'avait pas l'icône par défaut** du code Pascal d'origine.
- **L'en-tête de la liste Corbeille n'était pas initialisé.**

---

## 2.1 Interface FILES (`kalinda.ads`)

`src/api/kalinda.ads`, ligne 1620 après le lot 1. **Ancre :** `IPARENT : FOL_ID; (type CATINFO)`

Bloc à remplacer :
```ada
                                          IPARENT                     : FOL_ID;  --| IDENTIFICATEUR DU FOLDER PARENT
```
Bloc à insérer :
```ada
                                          IPARENT                     : FOL_ID;  --| IDENTIFICATEUR DU FOLDER PARENT
                                          NAME                        : FILNAM;  --| NOM DE L'ELEMENT (RENDU EN ACCES INDEXE COMME EN ACCES PAR NOM)
```

`src/api/kalinda.ads`, ligne 1642 après le lot 1. **Ancre :** `function  GET_CAT_INFO`

Bloc à remplacer :
```ada
  function  GET_CAT_INFO      ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; INDEX :NATURAL:= 0 )        return CATINFO;
```
Bloc à insérer :
```ada
  function  GET_CAT_INFO      ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; INDEX :NATURAL:= 0 )        return CATINFO;
                                                                                                                        --| INDEX > 0 : N-IEME ELEMENT (PAR ORDRE DE NOM) DU DOSSIER DESIGNE ; END_ERROR AU-DELA DU DERNIER
```


## 2.2 `FILES.IMPL` — `BTNEXT` (spécification), `MOUNT`, `CREATE`, `ACCESS_FOLDER`, `GET_CAT_INFO`

**`BTNEXT`.** Le B-arbre ne savait rendre que la plus grande clé inférieure ou égale (`BTFIND`). Il lui faut aussi la plus petite clé strictement supérieure pour parcourir un dossier, puisque les enfants d'un dossier F forment la plage contiguë (F, `DESK_REC`, \*).

`src/impl_sys/kalinda-files-impl.adb`, ligne 428 après le lot 1. **Ancre :** `procedure BTFIND (spécification du générique BTREES)`

Bloc à remplacer :
```ada
    procedure BTFIND          ( T :TREE; KEY :KEY_TYPE; TROUVEE :out KEY_TYPE; DATA :out NODEDATA );
```
Bloc à insérer :
```ada
    procedure BTFIND          ( T :TREE; KEY :KEY_TYPE; TROUVEE :out KEY_TYPE; DATA :out NODEDATA );
    procedure BTNEXT          ( T :TREE; KEY :KEY_TYPE; TROUVEE :out KEY_TYPE; DATA :out NODEDATA );  --| PLUS PETITE CLE STRICTEMENT SUPERIEURE A KEY
```

**Chaînage des volumes** dans `MOUNT`. L'agrégat est évalué avant l'affectation : `VCB( VOL ).NEXT` y vaut encore l'ancienne tête, posée deux lignes plus haut.

`src/impl_sys/kalinda-files-impl.adb`, ligne 909 après le lot 1. **Ancre :** `VCB( VOL ) := (   NEXT`

Bloc à remplacer :
```ada
    VCB( VOL ) := (   NEXT              => LISTE_DES_VOLUMES,  --| CHAINAGE DU VCB
```
Bloc à insérer :
```ada
    VCB( VOL ) := (   NEXT              => VCB( VOL ).NEXT,  --| CHAINAGE DU VCB : L'ANCIENNE TETE (ETAIT LISTE_DES_VOLUMES, SOIT VOL LUI-MEME)
```

**`CREATE` refuse un nom déjà pris** (`USE_ERROR`), comme le Mac (`dupFNErr`). Il rend aussi le verrou du volume sur exception :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1317–1320 après le lot 1. **Ancre :** `procedure CREATE … VCB( VOL ).VTSK.ATT;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.ATT;
    SYNC_CREATE( FOLD, NAM, ELT_TYPE );
    VCB( VOL ).VTSK.FIN;
  end;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.ATT;
    declare
      CLETROUVEE    : KTKEY;
      CL_1                    : KTLEAF;
    begin
      CATTREES.BTFIND( VCB( VOL ).DSK_INFO.CATTREE, (DESK_REC, FOLD.ID, NAM), CLETROUVEE, CL_1 );  --| CHERCHER UN ELEMENT DE CE NOM DANS LE DOSSIER
      raise IO_EXCEPTIONS.USE_ERROR;                         --| IL EXISTE DEJA : LE B-ARBRE NE DOIT PAS RECEVOIR DE CLE EN DOUBLE
    exception
      when CATTREES.LEAFNOTFOUND => null;                    --| NOM LIBRE
    end;
    SYNC_CREATE( FOLD, NAM, ELT_TYPE );
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;                      --| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;
```

**`ACCESS_FOLDER`.** C'était un bouchon (`return NO_FOLDER;`). Désormais il rend le dossier désigné par le chemin :

`src/impl_sys/kalinda-files-impl.adb`, lignes 1642–1646 après le lot 1. **Ancre :** `function ACCESS_FOLDER … is`

Bloc à remplacer :
```ada
is
begin
  return NO_FOLDER;

end       ACCESS_FOLDER;
```
Bloc à insérer :
```ada
is
  FOLD              : FOLDER;
  NAM                         : FILNAM;
  ELT_TYPE                    : CAT_ELTTYPE;
  CLETROUVEE                  : KTKEY;
  CL_1              : KTLEAF;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );  --| DOSSIER CONTENANT L'ELEMENT DESIGNE, ET SON NOM
  CATTREES.BTFIND(  T                   => VCB( FOLD.VOL ).DSK_INFO.CATTREE,  --| SON ENREGISTREMENT BUREAU
                              KEY                 => (DESK_REC, FOLD.ID, NAM),
                              TROUVEE   => CLETROUVEE,
                              DATA                => CL_1
                              );
  if CL_1.DINFO.ELTYP /= FOLDER_ELT then                     --| L'ELEMENT DESIGNE N'EST PAS UN DOSSIER
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  return ( FOLD.VOL, CL_1.DINFO.IFOL );                      --| LE DOSSIER LUI-MEME

exception
  when CATTREES.LEAFNOTFOUND =>                              --| ELEMENT INEXISTANT
    raise IO_EXCEPTIONS.NAME_ERROR;

end       ACCESS_FOLDER;
```

**`GET_CAT_INFO`** rend le verrou du volume sur exception, comme le faisait déjà `SET_CAT_INFO`. Ce point devient nécessaire : l'énumération se termine par `END_ERROR`.

`src/impl_sys/kalinda-files-impl.adb`, lignes 1766–1767 après le lot 1. **Ancre :** `function GET_CAT_INFO … VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
  end;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;                      --| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;
```


## 2.3 `FILES.IMPL.BTREES` — allocation des nœuds, scission de tige, `BTNEXT`

**`GET_BT_NODE`.** On abandonne le recyclage des nœuds, dont la tête de liste était rangée dans `ROOT_NODE.PREC`. Ce champ est invalide pour une racine tige, et la tête mise à jour n'était même pas réécrite. Un nœud neuf est toujours pris après la fin logique du fichier arbre.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 76–103 après le lot 1. **Ancre :** `procedure GET_BT_NODE … is`

Bloc à remplacer :
```ada
   is                                                        --| DONNE LE No D'UN NOEUD LIBRE (RECYCLE OU
    FC              : FCB               renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );
    ROOT_NODE       : NODE              := NODE_INPUT( F, FLOB( TR.BTROOT ) );  --| PRENDRE LE NOEUD RACINE DONT LE CHAMP NEXT CONTIENT UN No DE BLOC LIBRE (LES LIBRES SONT CHAINES PAR CE CHAMP)
    FREE_NODEPTR    : NODEPTR           := ROOT_NODE.PREC;   --| CHAMP "PREC" DE LA RACINE UTILISE COMME DEBUT DE LISTE DES RECYCLES

  begin
    if FREE_NODEPTR /= 0 then                                --| IL Y A UN NOEUD RECYCLE DISPONIBLE
      declare
        FN          : NODE    := NODE_INPUT( F, FLOB( FREE_NODEPTR ) );  --| RAMENER LE BLOC RECYCLE
      begin
        ROOT_NODE.PREC := FN.NEXT;                           --| NUMERO DU SUIVANT RECYCLE (OU 0) DANS LE NEXT DE LA RACINE
        TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;                --| UN AUTRE BLOC EST UTILISE
        NN             := FREE_NODEPTR;                      --| No DU BLOC PRIS
      end;
    else                                                     --| PAS DE NOEUD LIBERE, PRENDRE APRES LA FIN LOGIQUE
      if TR.NBUSEDBLOCS >= TR.NBBLOCS then                   --| IL NE RESTE PLUS DE BLOCS LIBRE
        declare
          SIZE      : LONG    := TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;  --| TAILLE D'UN NOUVEAU BLOC
        begin
          SYNC_ALLOCATE( F, POSITIVE( SIZE ) );              --| DEMANDE UN NOUVEAU BLOC
          TR.NBBLOCS:= FLOB_OFS( FC.PEOF / SIZE );           --| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
        end;
    end if;

    FC.LEOF        := FC.LEOF + TYPES.DISK_BLOC'LENGTH;      --| REPOSITIONNER LA FIN LOGIQUE
    TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;                    --| UN NOUVEAU BLOC UTILISE
    NN             := NODENUM( TR.NBUSEDBLOCS );             --| CE DERNIER DONNE SON NUMERO
    end if;
```
Bloc à insérer :
```ada
   is                                                        --| DONNE LE No D'UN NOEUD NEUF, PRIS APRES LA FIN LOGIQUE DU FICHIER ARBRE
    FC              : FCB               renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );

  begin                                                      --| LES NOEUDS LIBERES NE SONT PAS RECYCLES (VOIR DEL_BT_NODE)
    if TR.NBUSEDBLOCS >= TR.NBBLOCS then                     --| IL NE RESTE PLUS DE BLOCS LIBRE
      declare
        SIZE        : LONG    := TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;  --| TAILLE D'UN NOUVEAU BLOC
      begin
        SYNC_ALLOCATE( F, POSITIVE( SIZE ) );                --| DEMANDE UN NOUVEAU BLOC
        TR.NBBLOCS:= FLOB_OFS( FC.PEOF / SIZE );             --| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
      end;
    end if;

    FC.LEOF        := FC.LEOF + TYPES.DISK_BLOC'LENGTH;      --| REPOSITIONNER LA FIN LOGIQUE
    TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;                    --| UN NOUVEAU BLOC UTILISE
    NN             := NODENUM( TR.NBUSEDBLOCS );             --| CE DERNIER DONNE SON NUMERO
```

**`DEL_BT_NODE`.** Il ne touche plus la racine et ne décrémente plus `NBUSEDBLOCS`. Les numéros de nœuds neufs valant `NBUSEDBLOCS`, une décrémentation ferait réattribuer un numéro encore utilisé.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 144–154 après le lot 1. **Ancre :** `procedure DEL_BT_NODE … declare`

Bloc à remplacer :
```ada
    declare
      ROOT_NODE               : NODE              := NODE_INPUT( F, FLOB( TR.BTROOT ) );  --| PRENDRE LE NOEUD RACINE DONT LE CHAMP NEXT CONTIENT UN No DE BLOC LIBRE (LES LIBRES SONT CHAINES PAR CE CHAMP)
      FREE_NODEPTR            : NODEPTR           := ROOT_NODE.PREC;  --| CHAMP "NEXT" DE LA RACINE
      FN                      : NODE( FREE );                --| UN NOEUD LIBRE PROPREMENT INITIALISE
    begin
      FN.NEXT        := FREE_NODEPTR;                        --| LE METTRE EN TETE DE LISTE DES RECYCLES
      ROOT_NODE.PREC := NN;                                  --| LA RACINE POINTE LE RECYCLE
      TR.NBUSEDBLOCS := TR.NBUSEDBLOCS - 1;                  --| UN BLOC DE MOINS UTILISE
      NODE_OUTPUT( F, FLOB( NN ), FN );                      --| SORTIR LE BLOC RECYCLE
      NODE_OUTPUT( F, FLOB( TR.BTROOT ), ROOT_NODE );        --| REECRIRE LA RACINE
    end;
```
Bloc à insérer :
```ada
    declare
      FN                      : NODE( FREE );                --| UN NOEUD LIBRE PROPREMENT INITIALISE
    begin
      FN.NEXT := 0;
      NODE_OUTPUT( F, FLOB( NN ), FN );                      --| LE BLOC EST MARQUE LIBRE MAIS N'EST PAS RECYCLE : LES NUMEROS
    end;                                                     --| DE NOEUDS NEUFS SUIVENT NBUSEDBLOCS (VOIR GET_BT_NODE)
```

**Scission d'une tige.** Le nœud scindé n'était pas réécrit :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 203 après le lot 1. **Ancre :** `DESCENTE_INSERTION, cas STEM sans place`

Bloc à remplacer :
```ada
              N.NUMELT := N.NUMELT - NCOPY;                  --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
```
Bloc à insérer :
```ada
              N.NUMELT := N.NUMELT - NCOPY;                  --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              NODE_OUTPUT( TR.FIL, FLOB( NN ), N );          --| REECRIRE LE NOEUD TIGE SCINDE
```

**`BTNEXT`.** Il descend comme `BTFIND`, puis parcourt la feuille et, au besoin, les feuilles suivantes par leur chaînage `NEXT`. Ce chaînage n'est pas suivi quand l'arbre se réduit à sa racine.

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 317 après le lot 1. **Ancre :** `end BTFIND;`

Bloc à remplacer :
```ada
  end     BTFIND;
```
Bloc à insérer :
```ada
  end     BTFIND;

          procedure                     BTNEXT                        ( T       :TREE;
                                                                        KEY     :KEY_TYPE;
                                                                        TROUVEE :out KEY_TYPE;
                                                                        DATA    :out NODEDATA )
  is                                                         --| PLUS PETITE CLE STRICTEMENT SUPERIEURE A KEY, LEAFNOTFOUND S'IL N'Y EN A PAS
    N               : NODE              := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );  --| LE NOEUD RACINE
    RACINE_FEUILLE  : constant BOOLEAN  := N.KIND = LEAF;    --| ARBRE REDUIT A SA RACINE : PAS DE FEUILLE VOISINE
    NT              : ELTCOUNT;
  begin
STEM_DESCENT:
    while N.KIND = STEM loop                                 --| DESCENTE COMME POUR BTFIND
      NT := 1;                                               --| A DEFAUT LA PREMIERE TIGE (CLE INFERIEURE A TOUTES)
SEARCH_INFEQ:
      for I in reverse 1..N.NUMELT loop
        if N.PTR( I ).KEY <= KEY then                        --| PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE
          NT := I;
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
      N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );
    end loop STEM_DESCENT;
SEARCH_LEAVES:
    loop                                                     --| PARCOURS MONTANT DE LA FEUILLE, PUIS DES FEUILLES SUIVANTES
      for I in 1..N.NUMELT loop
        if not ( N.REC( I ).KEY <= KEY ) then                --| PREMIERE CLE STRICTEMENT SUPERIEURE
          TROUVEE := N.REC( I ).KEY;
          DATA    := N.REC( I ).DAT;
          return;
        end if;
      end loop;
      exit SEARCH_LEAVES when RACINE_FEUILLE or else N.NEXT = NONODE;
      N := NODE_INPUT( T.FIL, FLOB( N.NEXT ) );              --| FEUILLE SUIVANTE (CHAINAGE NEXT DES FEUILLES)
    end loop SEARCH_LEAVES;

    raise LEAFNOTFOUND;                                      --| AUCUNE CLE SUPERIEURE DANS L'ARBRE

  end     BTNEXT;
```


## 2.4 `FILES.IMPL.SYNC` — `SYNC_GET_CAT_INFO` indexé

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 779–823 après le lot 1. **Ancre :** `procedure SYNC_GET_CAT_INFO … is`

Bloc à remplacer :
```ada
is
  CL_1              : KTLEAF;
  CLETROUVEE        : KTKEY;
begin
  CATTREES.BTFIND (     T               => VCB(FOLD.VOL).DSK_INFO.CATTREE,  --| CHERCHER PAR NOM DE FICHIER LE DESK INFO
                        KEY             => (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
                        TROUVEE         => CLETROUVEE,
                        DATA            => CL_1
                        );

  if CL_1.DINFO.ELTYP = FILE_ELT then                        --| LE KTLEAF DESKREC INDIQUE UN FICHIER
    declare
      CL_2          : KTLEAF;
    begin
      CATTREES.BTFIND (       T         => VCB(FOLD.VOL).DSK_INFO.CATTREE,  --| CHERCHER PAR L'ID FICHIER LE KTLEAF FILEREC
                              KEY       => (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> CL_1.DINFO.IFIL),
                              TROUVEE   => CLETROUVEE,
                              DATA      => CL_2
                              );
                                                                                                                        --| PORTER LES INFORMATIONS DEMANDEES DANS LE CAT INFO
      CI := (       ELTTYPE             => FILE_ELT,
                    IPARENT             => FOLD.ID,
                    FIL_ATTRIBS         => CL_1.DINFO.FLAGS,
                    ACCESSNB            => 0,
                    IFIL                => CL_1.DINFO.IFIL,
                    DAT_ALB1            => CL_2.DAT_XTT ( 1 ).STARTALB,
                    DAT_LOGLEN          => CL_2.DAT_LEOF,
                    DAT_PHYLEN          => CL_2.DAT_PEOF,
                    RES_ALB1            => CL_2.RES_XTT ( 1 ).STARTALB,
                    RES_LOGLEN          => CL_2.RES_LEOF,
                    RES_PHYLEN          => CL_2.RES_LEOF,
                    ALLOC               => CL_2.ALLOC
          );
    end;

  else                                                       --| LE DESK REC INDIQUE UN DOSSIER
    CI := (         ELTTYPE             => FOLDER_ELT,       --| PORTER LES INFORMATIONS DEMANDEES
                    IPARENT             => FOLD.ID,
                    IFOL                => CL_1.DINFO.IFOL,
                    FOL_ATTRIBS         => CL_1.DINFO.FLAGS,
                    VALENCE             => CL_1.DINFO.VALENCE
          );
  end if;

end       SYNC_GET_CAT_INFO;
```
Bloc à insérer :
```ada
is
  CL_1              : KTLEAF;
  CLETROUVEE        : KTKEY;
  F                 : FOLDER            := FOLD;             --| DOSSIER CONTENANT L'ELEMENT RENDU
  N                 : FILNAM            := NAM;              --| NOM DE L'ELEMENT RENDU
begin
  if INDEX > 0 then                                          --| ACCES INDEXE : FOLD ET NAM DESIGNENT LE DOSSIER EXPLORE
    CATTREES.BTFIND (         T                   => VCB(FOLD.VOL).DSK_INFO.CATTREE,
                              KEY                 => (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
                              TROUVEE   => CLETROUVEE,
                              DATA                => CL_1
                              );
    if CL_1.DINFO.ELTYP /= FOLDER_ELT then                   --| SEUL UN DOSSIER A DES ELEMENTS
      raise IO_EXCEPTIONS.NAME_ERROR;
    end if;
    F := ( FOLD.VOL, CL_1.DINFO.IFOL );                      --| LE DOSSIER EXPLORE
    declare
      CLE : KTKEY   := (KEY_TYPE=> DESK_REC, IOWNER=> F.ID, NAM=> (0, (others=> ' ')));  --| NOM VIDE : AVANT TOUT ELEMENT DU DOSSIER
    begin
      for I in 1 .. INDEX loop                               --| LES ELEMENTS D'UN DOSSIER SONT CONTIGUS, CLASSES PAR NOM
        CATTREES.BTNEXT( VCB(F.VOL).DSK_INFO.CATTREE, CLE, CLETROUVEE, CL_1 );
        if CLETROUVEE.KEY_TYPE /= DESK_REC or else CLETROUVEE.IOWNER /= F.ID then
          raise IO_EXCEPTIONS.END_ERROR;                     --| PLUS D'ELEMENT DANS CE DOSSIER
        end if;
        CLE := CLETROUVEE;
      end loop;
      N := CLE.NAM;                                          --| CL_1 CONTIENT L'ENREGISTREMENT BUREAU DE L'ELEMENT
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.END_ERROR;  --| FIN DU CATALOGUE
    end;
  else
    CATTREES.BTFIND (         T                   => VCB(FOLD.VOL).DSK_INFO.CATTREE,  --| CHERCHER PAR NOM DE FICHIER LE DESK INFO
                              KEY                 => (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
                              TROUVEE   => CLETROUVEE,
                              DATA                => CL_1
                              );
  end if;

  if CL_1.DINFO.ELTYP = FILE_ELT then                        --| LE KTLEAF DESKREC INDIQUE UN FICHIER
    declare
      CL_2          : KTLEAF;
    begin
      CATTREES.BTFIND (       T         => VCB(F.VOL).DSK_INFO.CATTREE,  --| CHERCHER PAR L'ID FICHIER LE KTLEAF FILEREC
                              KEY       => (KEY_TYPE=> FILE_REC, IOWNER=> F.ID, IFIL=> CL_1.DINFO.IFIL),
                              TROUVEE   => CLETROUVEE,
                              DATA      => CL_2
                              );
                                                                                                                        --| PORTER LES INFORMATIONS DEMANDEES DANS LE CAT INFO
      CI := (       ELTTYPE             => FILE_ELT,
                    IPARENT             => F.ID,
                    NAME                => N,
                    FIL_ATTRIBS         => CL_1.DINFO.FLAGS,
                    ACCESSNB            => 0,
                    IFIL                => CL_1.DINFO.IFIL,
                    DAT_ALB1            => CL_2.DAT_XTT ( 1 ).STARTALB,
                    DAT_LOGLEN          => CL_2.DAT_LEOF,
                    DAT_PHYLEN          => CL_2.DAT_PEOF,
                    RES_ALB1            => CL_2.RES_XTT ( 1 ).STARTALB,
                    RES_LOGLEN          => CL_2.RES_LEOF,
                    RES_PHYLEN          => CL_2.RES_PEOF,    --| LONGUEUR PHYSIQUE (ETAIT RES_LEOF)
                    ALLOC               => CL_2.ALLOC
          );
    end;

  else                                                       --| LE DESK REC INDIQUE UN DOSSIER
    CI := (         ELTTYPE             => FOLDER_ELT,       --| PORTER LES INFORMATIONS DEMANDEES
                    IPARENT             => F.ID,
                    NAME                => N,
                    IFOL                => CL_1.DINFO.IFOL,
                    FOL_ATTRIBS         => CL_1.DINFO.FLAGS,
                    VALENCE             => CL_1.DINFO.VALENCE
          );
  end if;

end       SYNC_GET_CAT_INFO;
```


## 2.5 Finder `LISTS` — ouverture d'un volume ou d'un dossier

**État de la poignée de liste** (voir la fin d'`OPEN_ELEMENTS`) :

`src/finder/finder_code-lists.adb`, ligne 905 après le lot 1. **Ancre :** `procedure OPEN_ELEMENTS … SAVE_PORT`

Bloc à remplacer :
```ada
          SAVE_PORT           : GRAF_PORT         := GET_PORT;
```
Bloc à insérer :
```ada
          SAVE_PORT           : GRAF_PORT         := GET_PORT;
          ETAT_LISTE          : constant HDL_ATTRS          := H_GET_STATE( FLISTS.TO_HDL( IN_LIST ) );  --| ETAT DE LA POIGNEE DE LA LISTE A L'ENTREE
```

**`BUILD_DIR_LIST` réécrit.**
- Le dossier ouvert est la racine du volume pour un élément du bureau, désigné par son nom. Sinon, c'est `ACCESS_FOLDER( ":" & NOM, dossier parent )`.
- On compte d'abord les éléments jusqu'à `END_ERROR`, puisque la valence n'est pas tenue par FILES.
- On ne montre ni les éléments invisibles (`#Desktop`) ni ceux posés sur le bureau (`CORBEILLE`).
- L'en-tête est rempli, et `NEXT` pointe la liste parente.
- Le paramètre `WRECT`, inutilisé, disparaît.

`src/finder/finder_code-lists.adb`, lignes 909–930 après le lot 1. **Ancre :** `procedure BUILD_DIR_LIST`

Bloc à remplacer :
```ada
    procedure                 BUILD_DIR_LIST                ( PARENT_LIST       :FLIST;
                                                              DIR_IDX           :FELT_IDX;
                                                              BUILT_LIST        :in out FLIST;
                                                              WRECT             :RECT )
                              --------------
    is
      DIR_ELT       : FLIST_ELT         renames PARENT_LIST.all.all.T( DIR_IDX );
      PARENT_HDR    : FLIST_HDR         renames PARENT_LIST.all.all.E;
      PARENT_CI     : CATINFO           := GET_CAT_INFO( ":",  PARENT_HDR.FOLD, NATURAL( DIR_IDX ) );
      DIR_NAME      :constant STRING    := DIR_ELT.NAME.S( 1 .. POSITIVE( DIR_ELT.NAME.LEN ) );
      DIR_FOLDER    : FOLDER            := ACCESS_FOLDER( ":" & DIR_NAME, PARENT_HDR.FOLD );
    begin
      BUILT_LIST := FLISTS.NEW_HANDLE( NATURAL( PARENT_CI.VALENCE ) );
      for N in BUILT_LIST.all.all.T'RANGE loop
        declare
          ECI                 : CATINFO           := GET_CAT_INFO( ":",  DIR_FOLDER, NATURAL( N ) );
        begin
          GET_F_INFO( ":", DIR_FOLDER, BUILT_LIST.all.all.T( N ).INFO );
        end;
      end loop;

    end   BUILD_DIR_LIST;
```
Bloc à insérer :
```ada
    procedure                 BUILD_DIR_LIST                ( PARENT_LIST       :FLIST;  --| CONSTRUIT LA LISTE DES ELEMENTS D'UN DOSSIER OU D'UN VOLUME
                                                              DIR_IDX           :FELT_IDX;
                                                              BUILT_LIST        :in out FLIST )
                              --------------
    is
      DIR_NAME      :constant STRING    := PARENT_LIST.all.all.T( DIR_IDX ).NAME.S(  --| NOM DE L'ELEMENT OUVERT
                                                            1 .. NATURAL( PARENT_LIST.all.all.T( DIR_IDX ).NAME.LEN ) );
      PARENT_FOLD   : constant FOLDER   := PARENT_LIST.all.all.E.FOLD;  --| DOSSIER DE LA LISTE PARENTE (NO_FOLDER POUR LE BUREAU)
      DIR_FOLDER    : FOLDER;                                --| LE DOSSIER OUVERT
      NB_TOTAL      : NATURAL           := 0;                --| NOMBRE D'ELEMENTS DU DOSSIER
      NB_MONTRES    : NATURAL           := 0;                --| NOMBRE D'ELEMENTS A MONTRER DANS LA FENETRE

      function MONTRE ( CI :CATINFO ) return BOOLEAN is      --| ELEMENT NI INVISIBLE NI POSE SUR LE BUREAU (CORBEILLE ...)
        F : FINFOFLAGS;
      begin
        if CI.ELTTYPE = FOLDER_ELT then F := CI.FOL_ATTRIBS; else F := CI.FIL_ATTRIBS; end if;
        return not F( INVISIBLE ) and not F( ON_DESK );
      end MONTRE;

    begin
      if PARENT_FOLD = NO_FOLDER then                        --| ELEMENT DU BUREAU : UN VOLUME, DESIGNE PAR SON NOM
        DIR_FOLDER := ROOT_FOLDER( VOLNAMED( DIR_NAME ) );
      else
        DIR_FOLDER := ACCESS_FOLDER( ":" & DIR_NAME, PARENT_FOLD );  --| DOSSIER DESIGNE PAR SON NOM DANS LE DOSSIER PARENT
      end if;
COMPTE:
      loop                                                   --| LA VALENCE N'EST PAS TENUE A JOUR PAR FILES : ON COMPTE
        declare
          CI        : CATINFO;
        begin
          CI := GET_CAT_INFO( ":", DIR_FOLDER, NB_TOTAL + 1 );
          NB_TOTAL := NB_TOTAL + 1;
          if MONTRE( CI ) then NB_MONTRES := NB_MONTRES + 1; end if;
        exception
          when IO_EXCEPTIONS.END_ERROR => exit COMPTE;       --| PLUS D'ELEMENT
        end;
      end loop COMPTE;

      BUILT_LIST := FLISTS.NEW_HANDLE( NB_MONTRES );
      BUILT_LIST.all.all.E := (         MODIFIED  => FALSE,  --| ENTETE DE LA LISTE CONSTRUITE
                                        FOLD                => DIR_FOLDER,  --| LE DOSSIER DONT LES ELEMENTS SONT LISTES
                                        EDIT_NAME => null,
                                        ORIG_ELT_IDX        => DIR_IDX,  --| L'ELEMENT OUVERT DANS LA LISTE PARENTE
                                        DRAW_PORT => null,   --| DONNE PAR CREE_FENETRE
                                        BOX                 => ((0,0),(0,0))
                                        );
      BUILT_LIST.all.all.NEXT := PARENT_LIST;                --| NEXT POINTE LA LISTE PARENTE (VOIR FLISTS)
      declare
        J : NATURAL           := 0;                          --| RANG DANS LA LISTE CONSTRUITE
      begin
        for N in 1 .. NB_TOTAL loop
          declare
            CI      : CATINFO           := GET_CAT_INFO( ":", DIR_FOLDER, N );
            FI      : FINFO;
          begin
            if MONTRE( CI ) then
              GET_F_INFO( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), DIR_FOLDER, FI );  --| INFORMATION BUREAU DE L'ELEMENT
              J := J + 1;
              BUILT_LIST.all.all.T( FELT_IDX( J ) ) := ( INFO => FI, NAME => CI.NAME );
            end if;
          end;
        end loop;
      end;

    end   BUILD_DIR_LIST;
```

**`BUILD_TRASH_LIST`.** L'en-tête est rempli de la même façon. C'est lui qui permet à la fermeture de rétablir l'icône de la Corbeille.

`src/finder/finder_code-lists.adb`, lignes 938–940 après le lot 1. **Ancre :** `procedure BUILD_TRASH_LIST`

Bloc à remplacer :
```ada
      if TRASH_LIST = null then
        TRASH_LIST := FLISTS.NEW_HANDLE( 0 );
      end if;
```
Bloc à insérer :
```ada
      if TRASH_LIST = null then
        TRASH_LIST := FLISTS.NEW_HANDLE( 0 );
        TRASH_LIST.all.all.E := (       MODIFIED  => FALSE,  --| ENTETE : COMME POUR BUILD_DIR_LIST
                                                  FOLD                => NO_FOLDER,
                                                  EDIT_NAME => null,
                                                  ORIG_ELT_IDX        => FELT_IDX'FIRST,  --| LA CORBEILLE EST LE PREMIER ELEMENT DU BUREAU
                                                  DRAW_PORT => null,
                                                  BOX                 => ((0,0),(0,0))
                                                  );
        TRASH_LIST.all.all.NEXT := DESKTOP_LIST;             --| LISTE PARENTE : POUR MONTRER LA CORBEILLE FERMEE A LA FERMETURE
      end if;
```

**`PLACELESNONPLACES`.** FILES crée les éléments en `(0,0)` (`FORMAT`, `SYNC_CREATE`) : on considère aussi ces éléments comme non placés.

`src/finder/finder_code-lists.adb`, ligne 953 après le lot 1. **Ancre :** `procedure PLACELESNONPLACES`

Bloc à remplacer :
```ada
        if FLO.T(  NELT ).INFO.ICON_LOCUS = (-32768, -32768) then
```
Bloc à insérer :
```ada
        if FLO.T( NELT ).INFO.ICON_LOCUS = (-32768, -32768)  --| MARQUE "NON PLACE" DU FINDER
        or FLO.T( NELT ).INFO.ICON_LOCUS = (0, 0) then       --| POSITION INITIALE DONNEE PAR FILES (FORMAT, CREATE)
```

**`CREE_FENETRE`.** La fenêtre montre la liste construite :

`src/finder/finder_code-lists.adb`, ligne 1016 après le lot 1. **Ancre :** `procedure CREE_FENETRE`

Bloc à remplacer :
```ada
      WI.all.all.O       := ( FOLDER_WIN, HLISTORIGINE );
```
Bloc à insérer :
```ada
      WI.all.all.O       := ( FOLDER_WIN, LBDEFENETRE );     --| LA FENETRE MONTRE LA LISTE CONSTRUITE (ET NON LA LISTE PARENTE)
```

**`TRAITE_FOLDER`.** Il porte maintenant :
- un rectangle par défaut quand le catalogue n'en donne pas d'utilisable ;
- le placement des icônes ;
- le bon indice d'origine (`NELT`) ;
- le menu calculé sur la liste de la fenêtre.

`src/finder/finder_code-lists.adb`, ligne 1129 après le lot 1. **Ancre :** `TRAITE_FOLDER … LB : FLIST;`

Bloc à remplacer :
```ada
                LB            : FLIST;
```
Bloc à insérer :
```ada
                LB            : FLIST;
                FENETRE_PAR_DEFAUT      : constant RECT     := ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) );  --| SI LE CATALOGUE N'EN DONNE PAS
```

`src/finder/finder_code-lists.adb`, lignes 1141–1146 après le lot 1. **Ancre :** `TRAITE_FOLDER … else (cas dossier ou volume)`

Bloc à remplacer :
```ada
               else
                  BUILD_DIR_LIST( DL, NELT, LB, DII.WIN_PORT_RECT );
                  WRECT := DII.WIN_PORT_RECT;
                end if;
                SHOW_OPENED ( (DL,NELT) );                   --| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
                CREE_FENETRE( DL, WRECT, DL.all.all.T( NELT ), DL.all.all.E.ORIG_ELT_IDX, LB );  --| CREER UNE FENETRE POUR L'AFFICHAGE DU FOLDER
```
Bloc à insérer :
```ada
               else
                  BUILD_DIR_LIST( DL, NELT, LB );
                  WRECT := DII.WIN_PORT_RECT;
                  if WRECT.BOT_RIGHT.H - WRECT.TOP_LEFT.H < 100
                  or WRECT.BOT_RIGHT.V - WRECT.TOP_LEFT.V < 60 then  --| RECTANGLE ABSENT OU DEGENERE AU CATALOGUE
                    WRECT := FENETRE_PAR_DEFAUT;
                  end if;
                  WPORTRECT := WRECT;
                  OFFSET_RECT( WPORTRECT, DII.SCROLL_POS - WRECT.TOP_LEFT );  --| COORDONNEES DE LA LISTE, COMME POUR LA CORBEILLE
                  PLACELESNONPLACES( LB, WPORTRECT );        --| PLACER LES ICONES QUI N'ONT PAS DE POSITION
                end if;
                SHOW_OPENED ( (DL,NELT) );                   --| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
                CREE_FENETRE( DL, WRECT, DL.all.all.T( NELT ), NELT, LB );  --| CREER LA FENETRE ; NELT EST L'ELEMENT ORIGINE DANS DL
```

`src/finder/finder_code-lists.adb`, ligne 1149 après le lot 1. **Ancre :** `TRAITE_FOLDER … if DL.all.all.T'LENGTH /= 0`

Bloc à remplacer :
```ada
                if DL.all.all.T'LENGTH /= 0 then             --| SI LISTE NON VIDE
```
Bloc à insérer :
```ada
                if LB.all.all.T'LENGTH /= 0 then             --| SI LA LISTE DE LA FENETRE N'EST PAS VIDE
```

**Élément déjà ouvert.** Sa fenêtre est ramenée devant, et sa liste devient la liste courante, comme dans `CREE_FENETRE` :

`src/finder/finder_code-lists.adb`, ligne 1157 après le lot 1. **Ancre :** `else BRING_TO_FRONT( DII.WIN );`

Bloc à remplacer :
```ada
            else BRING_TO_FRONT( DII.WIN );                  --| L'ELEMENT EST DEJA OUVERT AMENER LA FENETRE EN PREMIER PLAN
```
Bloc à insérer :
```ada
            else BRING_TO_FRONT( DII.WIN );                  --| L'ELEMENT EST DEJA OUVERT AMENER LA FENETRE EN PREMIER PLAN
              LISTS.CUR_LIST := LIST_OF( DII.WIN );          --| SA LISTE DEVIENT LA LISTE COURANTE (COMME DANS CREE_FENETRE)
```

**Corps d'`OPEN_ELEMENTS`.** La liste est verrouillée pendant l'ouverture, parce que ses éléments sont passés par référence (`DII`, `POUR_EL`) pendant que `NEW_WINDOW` et `NEW_HANDLE` allouent. On restaure ensuite l'état d'origine de la poignée, à la manière de `HGetState` / `HSetState`.

`src/finder/finder_code-lists.adb`, lignes 1170–1175 après le lot 1. **Ancre :** `begin (corps d'OPEN_ELEMENTS)`

Bloc à remplacer :
```ada
begin
  SET_PORT( IN_LIST.all.all.E.DRAW_PORT );
  TRAITE_UN_MORCEAU( IN_LIST );
  SET_PORT( SAVE_PORT );

end       OPEN_ELEMENTS;
```
Bloc à insérer :
```ada
begin
  SET_PORT( IN_LIST.all.all.E.DRAW_PORT );
  HLOCK( FLISTS.TO_HDL( IN_LIST ) );                         --| LA LISTE NE DOIT PAS BOUGER : SES ELEMENTS SONT PASSES PAR REFERENCE
  TRAITE_UN_MORCEAU( IN_LIST );
  H_SET_STATE( FLISTS.TO_HDL( IN_LIST ), ETAT_LISTE );       --| RETABLIR L'ETAT DE LA POIGNEE
  SET_PORT( SAVE_PORT );

exception
  when others =>
    H_SET_STATE( FLISTS.TO_HDL( IN_LIST ), ETAT_LISTE );
    SET_PORT( SAVE_PORT );
    raise;

end       OPEN_ELEMENTS;
```

**`ADD` écrit le nom.** Sans qualification, `COPY` désigne le paquetage `FINDER_CODE.COPY`, ce qui explique la mise en commentaire.

`src/finder/finder_code-lists.adb`, ligne 1229 après le lot 1. **Ancre :** `procedure ADD`

Bloc à remplacer :
```ada
--      TO.all.all.T( INSERT ).NAME := COPY( NAME );                                                          --| ECRIRE LE NOM
```
Bloc à insérer :
```ada
      TO.all.all.T( INSERT ).NAME := TYPES.COPY( NAME );     --| ECRIRE LE NOM (TYPES.COPY : COPY SEUL DESIGNE LE PAQUETAGE FINDER_CODE.COPY)
```


## 2.6 Finder `FINDER_CODE` — New Folder, fermeture, mise à jour

**`CREE_NOUVEAU_DOSSIER`.**
- On prend le premier nom libre, avec le chemin relatif `":NOM:"`. C'est la traduction de la boucle laissée en commentaire.
- Ce nom sert ensuite partout, à la place de `DIR_SANS_TITRE_STR`.

`src/finder/finder_code.adb`, lignes 633–678 après le lot 1. **Ancre :** `procedure CREE_NOUVEAU_DOSSIER … procedure CREATION_INITIALE`

Bloc à remplacer :
```ada
  procedure CREATION_INITIALE is
  begin null;
    FILES.CREATE ( DIR_SANS_TITRE_STR & ':', IN_FOLD );
--GET_EXCEPTION;
--  WHEN_IF ( USE_ERROR );
--    DECLARE INDEX : POSITIVE          := 1;
--    BEGIN
--      LOOP
--        BEGIN
--          CREATE ( DIR_SANS_TITRE_STR & POSITIVE'IMAGE( INDEX ), CUR_LIST.FOLD );
--          EXIT;
--        EXCEPTION
--          WHEN USE_ERROR => INDEX:= INDEX + 1;                      --| INDICE DE POSTFIXATION AUGMENTE
--        END;
--      END LOOP;
--    END;
  end CREATION_INITIALE;

begin
  SET_PORT( CUR_LIST.all.all.E.DRAW_PORT );
  CREATION_INITIALE;                                         --| ON CHERCHE A CREER UN DOSSIER DU TYPE "DOSSIER SANS TITRE NN"
  DESELECT_ALL( CUR_LIST );                                  --| S'IL Y A DES SELECTIONS DANS LA LISTE COURANTE ON ENLEVE TOUT

  declare
    use CALENDAR, FILES;
    LE                        : FELT_REF;
    FI                        : FINFO;
  begin
    GET_F_INFO( DIR_SANS_TITRE_STR, IN_FOLD, FI );
    FI.ICON_ID := TOOL_UTILS.FOLDER_ICON_ID;                 --| ID D'ICONE REPERTOIR DANS LE FINFO
    ADD( FI, DIR_SANS_TITRE_STR, CUR_LIST, LE );             --| AJOUTER L'ELEMENT A LA LISTE DES ELEMENTS EN COURS (OBTENIR UNE REF)
    declare                                                  --| OBTENIR UN LIEU POUR CETTE NOUVELLE REF
      PORT                    : GRAF_PORT         renames CUR_LIST.all.all.E.DRAW_PORT;
      ICN_LOC                 : POINT             := NEW_LOC_IN_LIST( CUR_LIST, LE.IDX, PORT.all.all.O.PORT_RECT );
    begin
      FI.ICON_LOCUS := ICN_LOC;                              --| NOUVEAU LIEU DANS LE FINFO POUR LE SYSTEME DE FICHIERS
      CUR_LIST.all.all.T( LE.IDX ).INFO.ICON_LOCUS := ICN_LOC;  --| ET DANS LE FINFO DE LISTE
    end;
    SET_F_INFO( DIR_SANS_TITRE_STR, IN_FOLD, FI );           --| METTRE LE FINFO DU SYSTEME FICHIER
    CALC_BOX ( CUR_LIST );                                   --| RECALCULER L'ENGLOBANT DE LA LISTE QUI A PU CHANGER
    DO_SELECT( LE );                                         --| LE SELECTIONNER
    DO_DRAW  ( LE );                                         --| ET LE DESSINER
    if (ACTIVE_TE_HDL /= null) and (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then  --| IL Y A UN NOM EN EDITION
      FIN_EDITION_NOM;                                       --| TERMINER L'EDITION DE CE NOM LA
    end if;
    ACTIVER_EDITION_NOM_ELEMENT( LE );                       --| COMMENCER L'EDITION DE CE NOM CI
```
Bloc à insérer :
```ada
  function NOM_NUMERO ( N :POSITIVE ) return STRING is       --| "Sans titre", PUIS "Sans titre 2", "Sans titre 3" ...
  begin
    if N = 1 then return DIR_SANS_TITRE_STR;
    else return DIR_SANS_TITRE_STR & POSITIVE'IMAGE( N );
    end if;
  end NOM_NUMERO;

  function CREATION_INITIALE return STRING is                --| CREE LE DOSSIER SOUS LE PREMIER NOM LIBRE ET REND CE NOM
    N               : POSITIVE          := 1;
  begin
    loop
      begin
        FILES.CREATE( ':' & NOM_NUMERO( N ) & ':', IN_FOLD );  --| ":NOM:" DOSSIER RELATIF ("NOM:" SERAIT UN VOLUME)
        return NOM_NUMERO( N );
      exception
        when IO_EXCEPTIONS.USE_ERROR => N := N + 1;          --| NOM DEJA PRIS : INDICE DE POSTFIXATION AUGMENTE
      end;
    end loop;
  end CREATION_INITIALE;

begin
  SET_PORT( CUR_LIST.all.all.E.DRAW_PORT );
  DESELECT_ALL( CUR_LIST );                                  --| S'IL Y A DES SELECTIONS DANS LA LISTE COURANTE ON ENLEVE TOUT

  declare
    use CALENDAR, FILES;
    NOM                       : constant STRING   := CREATION_INITIALE;  --| ON CREE UN DOSSIER "Sans titre NN"
    LE                        : FELT_REF;
    FI                        : FINFO;
  begin
    GET_F_INFO( NOM, IN_FOLD, FI );
    FI.ICON_ID := TOOL_UTILS.FOLDER_ICON_ID;                 --| ID D'ICONE REPERTOIR DANS LE FINFO
    ADD( FI, NOM, CUR_LIST, LE );                            --| AJOUTER L'ELEMENT A LA LISTE DES ELEMENTS EN COURS (OBTENIR UNE REF)
    declare                                                  --| OBTENIR UN LIEU POUR CETTE NOUVELLE REF
      PORT                    : GRAF_PORT         renames CUR_LIST.all.all.E.DRAW_PORT;
      ICN_LOC                 : POINT             := NEW_LOC_IN_LIST( CUR_LIST, LE.IDX, PORT.all.all.O.PORT_RECT );
    begin
      FI.ICON_LOCUS := ICN_LOC;                              --| NOUVEAU LIEU DANS LE FINFO POUR LE SYSTEME DE FICHIERS
      CUR_LIST.all.all.T( LE.IDX ).INFO.ICON_LOCUS := ICN_LOC;  --| ET DANS LE FINFO DE LISTE
    end;
    SET_F_INFO( NOM, IN_FOLD, FI );                          --| METTRE LE FINFO DU SYSTEME FICHIER
    CALC_BOX ( CUR_LIST );                                   --| RECALCULER L'ENGLOBANT DE LA LISTE QUI A PU CHANGER
    DO_SELECT( LE );                                         --| LE SELECTIONNER
    DO_DRAW  ( LE );                                         --| ET LE DESSINER
    if (ACTIVE_TE_HDL /= null) and (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then  --| IL Y A UN NOM EN EDITION
      FIN_EDITION_NOM;                                       --| TERMINER L'EDITION DE CE NOM LA
    end if;
    ACTIVER_EDITION_NOM_ELEMENT( LE );                       --| COMMENCER L'EDITION DE CE NOM CI
```

**`EXEC_FERMETURE`.** S'il reste une fenêtre, « Close » reste actif :

`src/finder/finder_code.adb`, ligne 782 après le lot 1. **Ancre :** `EXEC_FERMETURE … else (IL Y A ENCORE UNE FENETRE)`

Bloc à remplacer :
```ada
    else                                                     --| IN Y A ENCORE UNE FENETRE
```
Bloc à insérer :
```ada
    else                                                     --| IN Y A ENCORE UNE FENETRE
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) );  --| IL RESTE UNE FENETRE A FERMER
```

**`MAJ_WINDOW`.** La liste est dessinée dans le port de la fenêtre, et le port antérieur n'est restauré qu'après :

`src/finder/finder_code.adb`, lignes 1324–1325 après le lot 1. **Ancre :** `MAJ_WINDOW … SET_PORT ( SAVE_PORT );`

Bloc à remplacer :
```ada
          SET_PORT ( SAVE_PORT );                            --| RESTAURER LE PORT ANTERIEUR, ON A FINI DE MANIPULER LA DECOUPE
          DO_DRAW  ( LIST_OF( F ) );                         --| DESSINER LA LISTE DANS LE CLIP REDUIT
```
Bloc à insérer :
```ada
          DO_DRAW  ( LIST_OF( F ) );                         --| DESSINER LA LISTE DANS LE CLIP REDUIT, DANS LE PORT DE LA FENETRE
```

`src/finder/finder_code.adb`, ligne 1333 après le lot 1. **Ancre :** `MAJ_WINDOW … END_UPDATE( F );`

Bloc à remplacer :
```ada
          END_UPDATE( F );                                   --| FIN DE CUMUL MISE A JOUR FENETRE
```
Bloc à insérer :
```ada
          END_UPDATE( F );                                   --| FIN DE CUMUL MISE A JOUR FENETRE
          SET_PORT ( SAVE_PORT );                            --| RESTAURER LE PORT ANTERIEUR APRES LE TRACE (ETAIT AVANT DO_DRAW)
```


## 2.7 Finder — édition du nom, icônes, arrêt

**`FIN_EDITION_NOM` (`EDIT_CMDS`).** Les barres à mettre à jour sont celles de la fenêtre de la liste. On les retrouve par l'élément d'origine `(CUR_LIST.NEXT, CUR_LIST.E.ORIG_ELT_IDX)`, comme le fait la fermeture.

`src/finder/finder_code-edit_cmds.adb`, ligne 188 après le lot 1. **Ancre :** `ACTIVATE_SCROLLERS ( FI.WIN );`

Bloc à remplacer :
```ada
      ACTIVATE_SCROLLERS ( FI.WIN );                         --| ACTIVE LES BARRES EN CONSEQUENCE
```
Bloc à insérer :
```ada
      declare
        ORIG        : constant FELT_REF := ( CUR_LIST.all.all.NEXT, CUR_LIST.all.all.E.ORIG_ELT_IDX );  --| ELEMENT ORIGINE DE LA LISTE, DANS LA LISTE PARENTE
      begin
        ACTIVATE_SCROLLERS ( ORIG.LST.all.all.T( ORIG.IDX ).INFO.WIN );  --| BARRES DE LA FENETRE QUI MONTRE LA LISTE (FI.WIN EST CELLE DE L'ELEMENT RENOMME)
      end;
```

**`SET_ICON` (`ICONS`).** Quand la ressource manque, il prend l'icône par défaut selon le genre. C'est l'intention du repli Pascal resté en commentaire juste en dessous, que je n'ai pas touché.

`src/finder/finder_code-icons.adb`, lignes 14–19 après le lot 1. **Ancre :** `procedure SET_ICON`

Bloc à remplacer :
```ada
  RES_ICN : ICON_HDL          := TO_ICON_HDL (               --| ALLER CHERCHER LA RESSOURCE
          RESOURCES.GET_RESOURCE ( ('I','C','O','N') , DESK_INFO.ICON_ID )
          );
BEGIN
  I := RES_ICN;                                              --| RETOURNER L'OBJET COMME OBJET "ICON"
  ID := DESK_INFO.ICON_ID;                                   --| RENDRE LE NOM
```
Bloc à insérer :
```ada
  ICN_ID  : SHORT             := DESK_INFO.ICON_ID;          --| ID DEMANDE PAR L'INFORMATION BUREAU
  RES_ICN : ICON_HDL          := TO_ICON_HDL( RESOURCES.GET_RESOURCE( ('I','C','O','N'), ICN_ID ) );  --| ALLER CHERCHER LA RESSOURCE
BEGIN
  IF RES_ICN = NULL THEN                                     --| ICONE ABSENTE (PAR EXEMPLE -32768 DONNE PAR FILES A LA CREATION) :
    IF DESK_INFO.ELTYP = FOLDER_ELT THEN ICN_ID := TOOL_UTILS.FOLDER_ICON_ID;  --| ICONE PAR DEFAUT SELON LE GENRE
    ELSIF DESK_INFO.FILETYPE = ('A','P','P','L') THEN ICN_ID := TOOL_UTILS.APPL_ICON_ID;
    ELSE ICN_ID := TOOL_UTILS.FILE_ICON_ID;
    END IF;
    RES_ICN := TO_ICON_HDL( RESOURCES.GET_RESOURCE( ('I','C','O','N'), ICN_ID ) );
  END IF;
  I := RES_ICN;                                              --| RETOURNER L'OBJET COMME OBJET "ICON"
  ID := ICN_ID;                                              --| RENDRE L'ID EMPLOYE (DO_DRAW REPORTE UN CHANGEMENT DANS L'INFORMATION BUREAU)
```

**`TRAITE_CMD_ETEINDRE` (`CLEANUP_CMDS`).** Les volumes montés sont écrits avant l'arrêt machine :

`src/finder/finder_code-cleanup_cmds.adb`, ligne 211 après le lot 1. **Ancre :** `procedure TRAITE_CMD_ETEINDRE`

Bloc à remplacer :
```ada
  ASM_CODE.SLIT;
```
Bloc à insérer :
```ada
  declare
    V               : FILES.VOLUME      := FILES.FIRST_VOLUME;
  begin
    while V /= FILES.NO_VOLUME loop                          --| ECRIRE LES TAMPONS DE TOUS LES VOLUMES MONTES :
      FILES.FLUSH_VOL( V );                                  --| LE CATALOGUE EST MODIFIE EN CACHE (SET_F_INFO ...)
      V := FILES.NEXT_VOL( V );
    end loop;
  end;
  ASM_CODE.SLIT;
```


## 2.8 Banc d'essai

`scripts/essai_x11.sh` reçoit trois scénarios, et `README.md` les mentionne :

| Scénario | Ce qu'il fait |
|---|---|
| `fenetre` | ouvrir le volume, File › Close, rouvrir, case de fermeture |
| `dossier` | New Folder, fin d'édition, ouvrir le dossier, tout fermer, rouvrir le volume, second New Folder |
| `corbeille` | ouvrir puis fermer la Corbeille |

Les positions utiles sont relevées dans des constantes : `Y_NEW_FOLDER`, `Y_OPEN`, `Y_CLOSE`, Corbeille, première icône d'une fenêtre.

---

## Validation

J'ai appliqué la chaîne complète sur un clone neuf de `main` : lot 0 avec son ménage, lot 1, puis lot 2. Le résultat est identique à ma branche, et les deux cibles se construisent.

| Scénario | Résultat |
|---|---|
| `bureau` | vivant, CPU au repos 1 % |
| `menus`, `ouvrir`, `double_clic`, `fenetre`, `corbeille` | vivant |
| `dossier` | vivant ; « Sans titre » puis « Sans titre 2 » |
| `arret` | terminé, code 0 |
| **persistance**, en deux sessions sur le même `FA` | session 1 : deux New Folder, puis Shutdown (code 0) ; session 2 : le volume montre les deux dossiers relus du disque, avec icône et position (code 0) |

## Limites connues (pour la suite)

- **Le renommage n'est pas écrit sur disque.** Le Finder met à jour le nom affiché, mais `FILES.RENAME` est encore un bouchon, comme `CAT_MOVE`. À la relance, le dossier reprend son nom de création.
- **La valence d'un dossier n'est pas tenue à jour par `SYNC_CREATE`.** Le Finder compte les éléments au lieu de s'y fier.
- **B-arbre.**
  - Les nœuds libérés ne sont pas recyclés ; la fuite est bornée.
  - À la scission d'une feuille, le `PREC` de la feuille suivante n'est pas mis à jour ; ce champ n'est lu nulle part.
  - Si une clé cherchée est plus petite que la première clé d'une tige, `BTFIND` ne trouve aucune tige et boucle. Cela n'arrive pas avec les clés du catalogue, qui commencent par `(0, UP_LNK)`.
  - Une revue complète du B-arbre mériterait son propre lot.
- **Rectangles de fenêtre.**
  - Toutes les fenêtres de dossier s'ouvrent au même rectangle par défaut.
  - Le rectangle stocké pour la racine par `FORMAT`, `((300,50),(350,400))`, semble écrit en (V, H) alors que `POINT` vaut (H, V).
  - La position des fenêtres n'est pas sauvegardée à la fermeture.
- **La Corbeille s'ouvre vide.** Elle ne montre pas encore le contenu du dossier `CORBEILLE` du volume.
- **Le défilement (barres) n'a pas été exercé.**
