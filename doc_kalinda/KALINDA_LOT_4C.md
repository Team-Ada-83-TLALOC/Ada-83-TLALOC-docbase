# KALINDA — Lot 4c : la base du Bureau

Base : lot 4b, avec ta version de `src/impl_sys/kalinda-resources-impl.adb` (dossier et corbeille redessinés). Patch : `KALINDA_LOT_4C.patch` (`git diff -M`), 24 fichiers (+1036 / −150 lignes), dont 3 déplacements vers `archives/` et 5 fichiers nouveaux.

Les numéros de ligne se rapportent à l'état après le lot 4b, ta version de `kalinda-resources-impl.adb` comprise. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les modules entiers sont `pose_appli.adb`, `bonjour.adb`, `pose_appli.sh` et les deux scripts nouveaux. `scripts/essai_x11.sh` (scénario `liasse`) n'est que dans le patch.

Le patch déplace des fichiers (`rename from` / `rename to`). `git apply` le fait, mais il doit être lancé **depuis la racine du dépôt** : depuis un sous-répertoire, il saute sans rien dire les fichiers situés hors de ce sous-répertoire.

## Objet

| | Lot 4b | Lot 4c |
|---|---|---|
| Icône d'une application et de ses documents | les icônes génériques | celles de sa liasse, copiées dans le fichier `Desktop` du volume |
| Pose | taille de zone | taille de zone et icônes PBM : l'application, puis un couple type / icône par type de document |
| Lire les informations | « Mémoire : 256 Ko » | un champ modifiable, écrit dans `'SIZE'` à la fermeture |
| Imprimer (menu Fichier) | inactif | les documents sélectionnés partent vers leur application avec `APP_PRINT` |
| Documents lâchés sur une application | rien | elle les ouvre, quel que soit leur créateur |
| Ranger ou renommer une application | sa partie ressources restait en arrière | `#NOM` suit |
| Resource Manager | `UNIQUE_ID` rendait 0, `RMVE_RESOURCE` faux | `UNIQUE_ID`, `RMVE_RESOURCE`, `CHANGED_RESOURCE` en service |
| Arrêt | les fichiers `Desktop` restaient ouverts | ils sont fermés avant l'écriture des volumes |

![Liasses, taille tapée, Imprimer, dépôt sur une application, rangement, copie sur un autre disque, redémarrage](KALINDA_LOT_4C_liasses.png)

La console du scénario `liasse` : quatre lancements avec la taille tapée, dont la dernière sous le nouveau nom.
```
POSE Bonjour -> /…/appli_x86_64_X11/libbonjour.so, 256 Ko, 2 icone(s)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE DE 320 KO, …         (double-clic)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE DE 320 KO, …         (Imprimer)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE DE 320 KO, …         (Lettre lâchée sur Bonjour)
SEGMENT_LOADER : Salut TERMINE, NORMAL_EXIT, ZONE DE 320 KO, …           (double-clic sur Lettre, après le renommage)
```

## Comment une icône arrive à l'écran

```
  pose_appli.sh … BJOR 256 bonjour.pbm TEXT bonjour_texte.pbm
      #Bonjour : 'SIZE' -1, 'ICON' 128 (APPL), 'ICON' 129 (TEXT),
                 'BNDL' 128 = ( BJOR, [ (APPL, 128), (TEXT, 129) ] )
      Bonjour  : FINFO.BUNDLE, pas INITED

  Bureau, à l'ouverture du dossier (REMPLIT_LISTE) ou en cherchant un créateur (TROUVE_CREATEUR)
      ENREGISTRE_LIASSE : lit la liasse et copie les icônes de #Bonjour,
          retire du Desktop une liasse BJOR précédente, ajoute les icônes
          sous des ID uniques (UNIQUE_ID) et la liasse renumérotée,
          UPDATE_RES_FILE( Desktop ), FINFO.INITED
      la table des icônes du volume sera relue

  Bureau, au tracé d'un élément (SET_ICON( FINFO, VOLUME ))
      fichier de type T et de créateur C : la table du volume
          (remplie depuis les 'BNDL' de son Desktop à la première demande)
      sinon : l'icône du système de l'ID de l'information, ou celle du genre
```

Inside Macintosh (III-10) sépare la liasse `'BNDL'`, les références de fichier `'FREF'` et les icônes `'ICN#'`. Ici, une seule ressource `BNDL_RES` donne la signature et la liste « type de fichier → icône ». Les icônes restent des `'ICON'` de KALINDA, qui portent déjà leur masque. Le Desktop du Macintosh notait aussi la place des applications (`'APPL'`) ; ce n'est pas encore le cas, et `TROUVE_CREATEUR` parcourt toujours les catalogues.

La table du Bureau est propre à chaque volume. Deux volumes peuvent donner le même ID à des icônes différentes, et `GET_RESOURCE` parcourt toute la chaîne des fichiers ouverts : chaque icône est donc lue avec `RESSOURCE_DE`, qui vérifie par `HOME_RES_FILE` qu'elle vient bien du Desktop voulu. Pour la même raison, `SET_ICON` ne prend plus un ID positif pour une icône du système : celles de la ROM ont des ID négatifs ou nul, celles des Desktop partent de 128.

## 4c.1 L'interface

L'indicateur `INITED` prend la place de `RIEN8` : la place du bit dans `FINFO` ne change pas, et les volumes existants restent lisibles.

`src/api/kalinda.ads`, ligne 1586 après le lot 4b. **Ancre :** `RIEN8, RIEN9, IS_OFF_LINE, MOUSE_IS_OVER,`

Bloc à remplacer :
```ada
                                        RIEN8,              RIEN9,              IS_OFF_LINE,        MOUSE_IS_OVER,  --| MIS A 1 SI L'ELEMENT EST HORS LIGNE MIS A 1 SI LA SOURIS EST AU DESSUS DE L'ELEMENT (TEMPORAIRE POUR LES DEPLACEMENTS)
```
Bloc à insérer :
```ada
                                        INITED,             RIEN9,              IS_OFF_LINE,        MOUSE_IS_OVER,  --| INITED : LIASSE (BUNDLE) DEJA ENREGISTREE DANS LE Desktop DU VOLUME (LOT 4C)
                                                             --| MIS A 1 SI L'ELEMENT EST HORS LIGNE MIS A 1 SI LA SOURIS EST AU DESSUS DE L'ELEMENT (TEMPORAIRE POUR LES DEPLACEMENTS)
```

`src/api/kalinda.ads`, ligne 1932 après le lot 4b. **Ancre :** `DEFAULT_APP_MEMORY : constant LONG := 384 * 1024; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  BNDL_RES_TYPE               : constant RES_TYPE := ( 'B', 'N', 'D', 'L' );  --| LA LIASSE (BUNDLE) D'UN PROGRAMME, DANS SA PARTIE
  BNDL_RES_ID                           : constant SHORT              := 128;  --| RESSOURCES : SA SIGNATURE (SON CREATEUR) ET, POUR
  MAX_FREFS                             : constant                    := 8;  --| CHAQUE TYPE DE FICHIER, L'ICONE ('ICON' DU MEME
  type FREF                             is record            --| FICHIER) QUE LE BUREAU MONTRE ; 'APPL' POUR LE
                                          F_TYPE            : OS_TYPE;  --| PROGRAMME LUI-MEME (LOT 4C). INSIDE MACINTOSH III-10
                                          ICON_ID           : SHORT;  --| SEPARE 'BNDL' ET 'FREF' ; ILS SONT REUNIS ICI
                                        end record;
  type FREF_LIST              is array ( 1 .. MAX_FREFS ) of FREF;
  type BNDL_RES                         is record
                                          SIGNATURE                   : OS_TYPE;
                                          NB_FREFS                    : SHORT;
                                          FREFS                       : FREF_LIST;
                                        end record;

```

`src/api/kalinda.ads`, ligne 1943 après le lot 4b. **Ancre :** `function APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG;`

Bloc à remplacer :
```ada
  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| LA TAILLE DE ZONE QUE LAUNCH DONNERA AU PROGRAMME
```
Bloc à insérer :
```ada
  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| LA TAILLE DE ZONE QUE LAUNCH DONNERA AU PROGRAMME
  procedure SET_APP_MEMORY_SIZE         ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );  --| L'ECRIT DANS SA RESSOURCE DE TAILLE (LOT 4C)
```


Les relais (entrée 7 de la table du Segment Loader) :

`src/api_bdy/kalinda-segment_loader.adb`, ligne 9 après le lot 4b. **Ancre :** `subtype SEGMENT_LOADER_TOC is DISPATCH.TOC ( 0..6 );`

Bloc à remplacer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..6 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```
Bloc à insérer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..7 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```

`src/api_bdy/kalinda-segment_loader.adb`, ligne 108 après le lot 4b. **Ancre :** `pragma INLINE( APP_MEMORY_SIZE ); (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

procedure SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );
  pragma INTERFACE ( ADA, JMP_SET_APP_MEMORY_SIZE ); for JMP_SET_APP_MEMORY_SIZE use at JMP_TBL( 7 );

begin JMP_SET_APP_MEMORY_SIZE ( NAME, FROM_FOLDER, SIZE ); end SET_APP_MEMORY_SIZE;
pragma INLINE( SET_APP_MEMORY_SIZE );


```


## 4c.2 Le Segment Loader : écrire la taille

`SET_APP_MEMORY_SIZE` ouvre la partie ressources de l'application, en la créant si besoin, et modifie ou ajoute `'SIZE'` −1. La taille minimale ne dépasse jamais la taille souhaitée. `CLOSE_RES_FILE` écrit le tout.

`src/impl_sys/kalinda-segment_loader-impl.adb`, lignes 37–43 après le lot 4b. **Ancre :** `function APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG;`

Bloc à remplacer :
```ada
  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| (6)

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..6 ) := (  --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS,
                                          SET_APP_FILES'ADDRESS,      COUNT_APP_FILES'ADDRESS,
                                          GET_APP_FILES'ADDRESS,      CLR_APP_FILES'ADDRESS,
                                          APP_MEMORY_SIZE'ADDRESS
```
Bloc à insérer :
```ada
  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| (6)
  procedure SET_APP_MEMORY_SIZE         ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );  --| (7)

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..7 ) := (  --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS,
                                          SET_APP_FILES'ADDRESS,      COUNT_APP_FILES'ADDRESS,
                                          GET_APP_FILES'ADDRESS,      CLR_APP_FILES'ADDRESS,
                                          APP_MEMORY_SIZE'ADDRESS,    SET_APP_MEMORY_SIZE'ADDRESS
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 395 après le lot 4b. **Ancre :** `end APP_MEMORY_SIZE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________
                                                             --| (7)
          procedure           SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ) is  --| LA TAILLE SOUHAITEE, ECRITE DANS LA RESSOURCE DE
                                                             --| TAILLE (CREEE, AVEC LA PARTIE RESSOURCES, S'IL LE
  RF                                    : FILE_TYPE;         --| FAUT) ; LA TAILLE MINIMALE NE LA DEPASSE PAS
  H                                     : MEMORY.HDL;        --| (LOT 4C : LIRE LES INFORMATIONS DU BUREAU)
begin
  begin
    RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
  exception
    when IO_EXCEPTIONS.NAME_ERROR =>
      RESOURCES.CREATE_RES_FILE( NAME, FROM_FOLDER );
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
  end;
  H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
  if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF then  --| LA SIENNE : MODIFIEE EN PLACE
    declare
      T                                 : constant TAILLES.HDL        := TAILLES.TO_HDL( H );
    begin
      T.all.all.O.PREFERRED_SIZE := SIZE;
      if T.all.all.O.MINIMUM_SIZE <= 0 or T.all.all.O.MINIMUM_SIZE > SIZE then
        T.all.all.O.MINIMUM_SIZE := SIZE;
      end if;
    end;
    RESOURCES.CHANGED_RESOURCE( H );
  else                                                       --| PAS ENCORE DE RESSOURCE DE TAILLE
    declare
      T                                 : constant TAILLES.HDL        := TAILLES.NEW_HANDLE;
    begin
      T.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => SIZE, MINIMUM_SIZE => SIZE );
      RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( T ), SIZE_RES_TYPE, SIZE_RES_ID, "" );
    end;
  end if;
  RESOURCES.CLOSE_RES_FILE( RF );                            --| ECRIT LA CARTE ET LA RESSOURCE

end       SET_APP_MEMORY_SIZE;


```


## 4c.3 Le Resource Manager

Ce sont trois routines qui n'avaient jamais servi :

- **`UNIQUE_ID`** rendait 0. Elle cherche maintenant, à partir de 128, un ID qu'aucune ressource de ce type ne porte dans les fichiers ouverts (Inside Macintosh I-121).
- **`CHANGED_RESOURCE`** ne marquait que la ressource. Or `UPDATE_RES_FILE` ne fait rien si la carte n'est pas marquée, si bien qu'une ressource modifiée n'était jamais écrite. Elle marque maintenant aussi la carte (`mapChanged`, I-123).
- **`RMVE_RESOURCE`** décalait les indices des types par rapport au numéro du type et non à celui de la référence retirée. Elle est réécrite comme `ADD_REF` : la carte est reconstruite à côté, en retirant la référence, et son type s'il n'en a plus d'autre.

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2589–2590 après le lot 4b. **Ancre :** `function UNIQUE_ID ( THE_TYPE :RES_TYPE ) return SHORT is`

Bloc à remplacer :
```ada
          function            UNIQUE_ID           ( THE_TYPE :RES_TYPE ) return SHORT is
begin
```
Bloc à insérer :
```ada
          function            UNIQUE_ID           ( THE_TYPE :RES_TYPE ) return SHORT is  --| UN ID QU'AUCUNE RESSOURCE DE CE TYPE NE PORTE DANS LES
                                                             --| FICHIERS OUVERTS (LOT 4C) ; A PARTIR DE 128, LES PLUS
  use MAPS;                                                  --| PETITS ETANT RESERVES AU SYSTEME (INSIDE MACINTOSH I-121)

  function PRIS ( ID :SHORT ) return BOOLEAN is
    HMAP            : MAPS.HDL          := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  begin
    while HMAP /= null loop
      declare
        I           : constant SHORT    := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
      begin
        if I > 0 then
          for R in HMAP.all.all.T( RES_IDX( I ) ).I_FIRST_REF .. HMAP.all.all.T( RES_IDX( I ) ).I_LAST_REF loop
            if HMAP.all.all.T( R ).ID = ID then
              return TRUE;
            end if;
          end loop;
        end if;
      end;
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
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2694 après le lot 4b. **Ancre :** `HMAP.all.all.T( R_INDEX ).ATTRS( RES_CHANGED ) := TRUE;`

Bloc à remplacer :
```ada
  HMAP.all.all.T( R_INDEX ).ATTRS( RES_CHANGED ) := TRUE;
```
Bloc à insérer :
```ada
  HMAP.all.all.T( R_INDEX ).ATTRS( RES_CHANGED ) := TRUE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;            --| SANS QUOI UPDATE_RES_FILE N'ECRIRAIT RIEN (LOT 4C ;
                                                             --| INSIDE MACINTOSH I-123 : resChanged ET mapChanged)
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2815–2843 après le lot 4b (29 lignes, voir le patch). **Ancre :** `procedure RMVE_RESOURCE ( THE_RESOURCE :HDL ) is`

Bloc à insérer à la place :
```ada
          procedure           RMVE_RESOURCE                 ( THE_RESOURCE :HDL ) is  --| RETIRE UNE RESSOURCE DE SA CARTE (LOT 4C) : SA
                                                             --| REFERENCE, ET SON TYPE S'IL N'EN A PLUS. LA CARTE EST
  HMAP              : MAPS.HDL;                              --| RECONSTRUITE A COTE COMME DANS ADD_REF. LA POIGNEE
  R_INDEX           : RES_IDX;                               --| N'EST PLUS UNE RESSOURCE (L'APPELANT LA LIBERE) ;
begin                                                        --| LA PLACE DE LA DONNEE DANS LE FICHIER N'EST PAS
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );          --| RECUPEREE (COMPACT_RES_FILE)
  declare
    N                         : constant NATURAL  := MAPS.GET_HANDLE_SIZE( HMAP );
    NT                        : constant NATURAL  := NATURAL( HMAP.all.all.E.FIRST_RES_REF ) - 1;  --| NOMBRE DE TYPES
    R                         : constant NATURAL  := NATURAL( R_INDEX );
    IT                        : NATURAL           := 0;      --| LE TYPE DE LA RESSOURCE
    RETRAIT                   : NATURAL           := 1;      --| 2 SI SON TYPE DISPARAIT AVEC ELLE
    ANCIEN                    : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );

    function DEBUT ( X :RES_IDX ) return RES_IDX is          --| NOUVEL INDICE D'UNE PREMIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) > R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end DEBUT;

    function FIN ( X :RES_IDX ) return RES_IDX is            --| NOUVEL INDICE D'UNE DERNIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) >= R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end FIN;

  begin
    MEMORY.H_CLR_R_BIT( THE_RESOURCE );
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := HMAP.all.all.T( RES_IDX( I ) );
    end loop;
    for I in 1 .. NT loop
      if R in NATURAL( ANCIEN( SHORT( I ) ).I_FIRST_REF ) .. NATURAL( ANCIEN( SHORT( I ) ).I_LAST_REF ) then
        IT := I;
      end if;
    end loop;
    if ANCIEN( SHORT( IT ) ).I_FIRST_REF = ANCIEN( SHORT( IT ) ).I_LAST_REF then
      RETRAIT := 2;
    end if;
    declare
      NOUVEAU                 : MAP_ELTS_ARRAY( 1 .. SHORT( N - RETRAIT ) );
      K                       : SHORT                       := 0;
    begin
      for I in 1 .. NT loop
        if RETRAIT = 1 or I /= IT then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
          NOUVEAU( K ).I_FIRST_REF := DEBUT( ANCIEN( SHORT( I ) ).I_FIRST_REF );
          NOUVEAU( K ).I_LAST_REF  := FIN( ANCIEN( SHORT( I ) ).I_LAST_REF );
        end if;
      end loop;
      HMAP.all.all.E.FIRST_RES_REF := K + 1;
      for I in NT + 1 .. N loop
        if I /= R then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
        end if;
      end loop;
      MAPS.SET_HANDLE_SIZE( HMAP, N - RETRAIT );
      for I in NOUVEAU'RANGE loop
        HMAP.all.all.T( RES_IDX( I ) ) := NOUVEAU( I );
      end loop;
    end;
```


## 4c.4 Le Bureau : les liasses et les icônes

Le paquetage `ICONS` gagne `ENREGISTRE_LIASSE` et `OUBLIE_VOLUME`, et `SET_ICON` reçoit le volume de l'élément. L'ébauche Pascal de lecture des liasses (`GETVERS`, `GETBNDL`), en commentaire depuis l'origine, est retirée.

`src/finder/finder_code.adb`, ligne 232 après le lot 4b. **Ancre :** `procedure SET_ICON ( DESK_INFO :FINFO; I :out ICON_HDL; ID :out SHORT );`

Bloc à remplacer :
```ada
  procedure SET_ICON          ( DESK_INFO :FINFO; I :out ICON_HDL; ID :out SHORT );
```
Bloc à insérer :
```ada
  procedure SET_ICON          ( DESK_INFO :FINFO; VOL :VOLUME; I :out ICON_HDL; ID :out SHORT );  --| L'ICONE D'UN ELEMENT DU VOLUME VOL (LOT 4C : CELLE
                                                             --| DU Desktop POUR UN TYPE ET UN CREATEUR CONNUS)
  procedure ENREGISTRE_LIASSE ( NOM :STRING; DOSSIER :FOLDER );  --| COPIE LA LIASSE D'UNE APPLICATION ET SES ICONES DANS
                                                             --| LE Desktop DE SON VOLUME, SI CE N'EST DEJA FAIT
  procedure OUBLIE_VOLUME     ( VOL :VOLUME );               --| AVANT DE FERMER SON Desktop
```

`src/finder/finder_code.adb`, lignes 239–240 après le lot 4b. **Ancre :** `-- PROCEDURE GETVERS ( CREATEUR :OS_TYPE; OBJET_VERS :OUT OBJET; INDEXE :BOOLEAN );`

Bloc à supprimer :
```ada
--  PROCEDURE GETVERS         ( CREATEUR :OS_TYPE; OBJET_VERS :OUT OBJET; INDEXE :BOOLEAN );
--  PROCEDURE GETBNDL         ( NOMMEE :STRING; OBJET_BNDL :OUT OBJET; INDEXE :BOOLEAN );
```


Dans `finder_code-icons.adb`, la table des icônes, `RESSOURCE_DE`, `CHARGE_VOLUME`, `OUBLIE_VOLUME`, `ICONE_DU_BUREAU`, `RETIRE_LIASSE`, `ENREGISTRE_LIASSE` et le nouveau `SET_ICON` remplacent l'ancien `SET_ICON` et son Pascal en commentaire :

`src/finder/finder_code-icons.adb`, lignes 9–59 après le lot 4b (51 lignes, voir le patch). **Ancre :** `PROCEDURE SET_ICON ( DESK_INFO :FINFO; I :OUT ICON_HDL; ID :OUT SHORT ) IS`

Bloc à insérer à la place :
```ada

--|#################################################################################################
--|       LE Desktop D'UN VOLUME (LOT 4C)
--|       UNE APPLICATION PORTE DANS SA PARTIE RESSOURCES UNE LIASSE 'BNDL' 128 : SA SIGNATURE (SON CREATEUR) ET, POUR
--|       CHAQUE TYPE DE FICHIER, L'ID D'UNE 'ICON' DU MEME FICHIER ('APPL' POUR ELLE-MEME). LE BUREAU COPIE LIASSE ET
--|       ICONES DANS LE FICHIER Desktop DU VOLUME, SOUS DES ID UNIQUES, ET MARQUE L'APPLICATION INITED. LES ICONES
--|       D'UN VOLUME SONT CHERCHEES DANS UNE TABLE REMPLIE DEPUIS SON Desktop A LA PREMIERE DEMANDE, ET OUBLIEE AVANT
--|       SA FERMETURE (CLOSE_RES_FILE LIBERE LES POIGNEES DES RESSOURCES).

USE SEGMENT_LOADER;

TYPE_ICON : CONSTANT RES_TYPE := ( 'I', 'C', 'O', 'N' );
PACKAGE LIASSES IS NEW MEMORY.HANDLES( BNDL_RES );
FUNCTION TO_ICON_HDL IS NEW UNCHECKED_CONVERSION( MEMORY.HDL, ICON_HDL );

TYPE ICONE_CONNUE IS RECORD
  VOL               : VOLUME;
  CREATEUR          : OS_TYPE;
  GENRE             : OS_TYPE;                               --| LE TYPE DE FICHIER
  ICONE             : ICON_HDL;
END RECORD;
CONNUES             : ARRAY( 1 .. 64 ) OF ICONE_CONNUE;
NB_CONNUES          : NATURAL                     := 0;
CHARGE              : ARRAY( VOLUME ) OF BOOLEAN  := ( OTHERS => FALSE );  --| LA TABLE CONTIENT LES ICONES DU Desktop DE CE VOLUME
--|#################################################################################################
--|       FUNCTION RESSOURCE_DE
FUNCTION RESSOURCE_DE ( RF :FILES.FILE_TYPE; GENRE :RES_TYPE; ID :SHORT ) RETURN MEMORY.HDL IS  --| UNE RESSOURCE DE CE FICHIER-LA, PAS D'UN AUTRE
  AVANT             : CONSTANT FILES.FILE_TYPE    := RESOURCES.CUR_RES_FILE;  --| DE LA CHAINE (null SI ELLE N'Y EST PAS)
  H                 : MEMORY.HDL;
BEGIN
  RESOURCES.USE_RES_FILE( RF );
  H := RESOURCES.GET_RESOURCE( GENRE, ID );
  RESOURCES.USE_RES_FILE( AVANT );
  IF H /= NULL AND THEN RESOURCES.HOME_RES_FILE( H ) = RF THEN
    RETURN H;
  END IF;
  RETURN NULL;
END RESSOURCE_DE;
--|#################################################################################################
--|       PROCEDURE CHARGE_VOLUME
PROCEDURE CHARGE_VOLUME ( VOL :VOLUME ) IS                   --| LES ICONES DES LIASSES DU Desktop DU VOLUME
BEGIN                                                        --| ENTRENT DANS LA TABLE
  CHARGE( VOL ) := TRUE;
  IF NOT FILES.IS_OPEN( DESKTOPS( VOL ) ) THEN
    RETURN;
  END IF;
  FOR I IN 1 .. RESOURCES.COUNT_RESOURCES( BNDL_RES_TYPE ) LOOP
    DECLARE
      H             : CONSTANT MEMORY.HDL         := RESOURCES.GET_IND_RESOURCE( BNDL_RES_TYPE, RESOURCES.RES_IDX( I ) );
    BEGIN
      IF H /= NULL AND THEN RESOURCES.HOME_RES_FILE( H ) = DESKTOPS( VOL ) THEN
        DECLARE
          L         : CONSTANT BNDL_RES := LIASSES.TO_HDL( H ).ALL.ALL.O;  --| COPIE : LES CHARGEMENTS PEUVENT DEPLACER LE BLOC
          IC        : MEMORY.HDL;
        BEGIN
          FOR F IN 1 .. NATURAL( L.NB_FREFS ) LOOP
            IC := RESSOURCE_DE( DESKTOPS( VOL ), TYPE_ICON, L.FREFS( F ).ICON_ID );
            IF IC /= NULL AND NB_CONNUES < CONNUES'LAST THEN
              NB_CONNUES := NB_CONNUES + 1;
              CONNUES( NB_CONNUES ) := ( VOL, L.SIGNATURE, L.FREFS( F ).F_TYPE, TO_ICON_HDL( IC ) );
            END IF;
          END LOOP;
        END;
      END IF;
    END;
  END LOOP;
END CHARGE_VOLUME;
--|#################################################################################################
--|       PROCEDURE OUBLIE_VOLUME
PROCEDURE OUBLIE_VOLUME ( VOL :VOLUME ) IS
  K                 : NATURAL           := 0;
BEGIN
  FOR I IN 1 .. NB_CONNUES LOOP
    IF CONNUES( I ).VOL /= VOL THEN
      K := K + 1;
      CONNUES( K ) := CONNUES( I );
    END IF;
  END LOOP;
  NB_CONNUES := K;
  CHARGE( VOL ) := FALSE;
END OUBLIE_VOLUME;
--|#################################################################################################
--|       FUNCTION ICONE_DU_BUREAU
FUNCTION ICONE_DU_BUREAU ( VOL :VOLUME; CREATEUR, GENRE :OS_TYPE ) RETURN ICON_HDL IS
BEGIN
  IF VOL = NO_VOLUME THEN
    RETURN NULL;
  END IF;
  IF NOT CHARGE( VOL ) THEN
    CHARGE_VOLUME( VOL );
  END IF;
  FOR I IN 1 .. NB_CONNUES LOOP
    IF CONNUES( I ).VOL = VOL AND THEN CONNUES( I ).CREATEUR = CREATEUR AND THEN CONNUES( I ).GENRE = GENRE THEN
      RETURN CONNUES( I ).ICONE;
    END IF;
  END LOOP;
  RETURN NULL;
END ICONE_DU_BUREAU;
--|#################################################################################################
--|       PROCEDURE RETIRE_LIASSE
PROCEDURE RETIRE_LIASSE ( VOL :VOLUME; SIGNATURE :OS_TYPE ) IS  --| RETIRE DU Desktop LA LIASSE DE CETTE SIGNATURE ET
  TROUVEE : MEMORY.HDL;                                      --| SES ICONES (UNE APPLICATION REPOSEE OU COPIEE Y
BEGIN                                                        --| REMPLACE LA PRECEDENTE)
  LOOP
    TROUVEE := NULL;
    FOR I IN 1 .. RESOURCES.COUNT_RESOURCES( BNDL_RES_TYPE ) LOOP
      DECLARE
        H : CONSTANT MEMORY.HDL         := RESOURCES.GET_IND_RESOURCE( BNDL_RES_TYPE, RESOURCES.RES_IDX( I ) );
      BEGIN
        IF H /= NULL AND THEN RESOURCES.HOME_RES_FILE( H ) = DESKTOPS( VOL )
           AND THEN LIASSES.TO_HDL( H ).ALL.ALL.O.SIGNATURE = SIGNATURE THEN
          TROUVEE := H;
        END IF;
      END;
      EXIT WHEN TROUVEE /= NULL;
    END LOOP;
    EXIT WHEN TROUVEE = NULL;
    DECLARE
      L             : CONSTANT BNDL_RES := LIASSES.TO_HDL( TROUVEE ).ALL.ALL.O;
      IC  : MEMORY.HDL;
    BEGIN
      FOR F IN 1 .. NATURAL( L.NB_FREFS ) LOOP
        IC := RESSOURCE_DE( DESKTOPS( VOL ), TYPE_ICON, L.FREFS( F ).ICON_ID );
        IF IC /= NULL THEN
          RESOURCES.RMVE_RESOURCE( IC );
          MEMORY.DISPOS_HANDLE( IC );
        END IF;
      END LOOP;
    END;
    RESOURCES.RMVE_RESOURCE( TROUVEE );
    MEMORY.DISPOS_HANDLE( TROUVEE );
  END LOOP;
END RETIRE_LIASSE;
--|#################################################################################################
--|       PROCEDURE ENREGISTRE_LIASSE
PROCEDURE ENREGISTRE_LIASSE ( NOM :STRING; DOSSIER :FOLDER ) IS  --| UNE APPLICATION MARQUEE BUNDLE ET PAS ENCORE INITED :
  VOL               : CONSTANT VOLUME   := PARVOL( DOSSIER );  --| SA LIASSE ET SES ICONES SONT COPIEES DANS LE Desktop
  FI                : FINFO;                                 --| DE SON VOLUME (LA PRECEDENTE DE MEME SIGNATURE EST
  RF                : FILES.FILE_TYPE;                       --| RETIREE), PUIS ELLE EST MARQUEE INITED
  L                 : BNDL_RES;
  COPIES  : ARRAY( 1 .. MAX_FREFS ) OF ICON_HDL   := ( OTHERS => NULL );
  TROUVEE : BOOLEAN           := FALSE;
BEGIN
  IF VOL = NO_VOLUME OR ELSE NOT FILES.IS_OPEN( DESKTOPS( VOL ) ) THEN
    RETURN;
  END IF;
  GET_F_INFO( ":" & NOM, DOSSIER, FI );
  IF FI.ELTYP /= FILE_ELT OR ELSE FI.FILETYPE /= ( 'A', 'P', 'P', 'L' )
     OR ELSE NOT FI.FLAGS( BUNDLE ) OR ELSE FI.FLAGS( INITED ) THEN
    RETURN;
  END IF;

  RESOURCES.OPEN_RES_FILE( RF, NOM, DOSSIER );               --| LIRE LA LIASSE ET COPIER LES ICONES : LA
  DECLARE                                                    --| FERMETURE LIBERE LES RESSOURCES LUES
    HB              : CONSTANT MEMORY.HDL         := RESSOURCE_DE( RF, BNDL_RES_TYPE, BNDL_RES_ID );
    IC              : MEMORY.HDL;
  BEGIN
    IF HB /= NULL THEN
      TROUVEE := TRUE;
      L := LIASSES.TO_HDL( HB ).ALL.ALL.O;
      IF L.NB_FREFS > MAX_FREFS THEN
        L.NB_FREFS := MAX_FREFS;
      END IF;
      FOR F IN 1 .. NATURAL( L.NB_FREFS ) LOOP
        IC := RESSOURCE_DE( RF, TYPE_ICON, L.FREFS( F ).ICON_ID );
        IF IC /= NULL THEN
          COPIES( F ) := ICNS.NEW_HANDLE;
          COPIES( F ).ALL.ALL.O := TO_ICON_HDL( IC ).ALL.ALL.O;
        END IF;
      END LOOP;
    END IF;
  END;
  RESOURCES.CLOSE_RES_FILE( RF );

  IF TROUVEE THEN
    OUBLIE_VOLUME( VOL );                                    --| LA TABLE SERA RELUE
    RETIRE_LIASSE( VOL, L.SIGNATURE );
    DECLARE
      AVANT         : CONSTANT FILES.FILE_TYPE    := RESOURCES.CUR_RES_FILE;
      NL  : CONSTANT LIASSES.HDL        := LIASSES.NEW_HANDLE;
    BEGIN
      RESOURCES.USE_RES_FILE( DESKTOPS( VOL ) );             --| ADD_RESOURCE AJOUTE AU FICHIER COURANT
      FOR F IN 1 .. NATURAL( L.NB_FREFS ) LOOP
        IF COPIES( F ) /= NULL THEN
          L.FREFS( F ).ICON_ID := RESOURCES.UNIQUE_ID( TYPE_ICON );
          RESOURCES.ADD_RESOURCE( ICNS.TO_HDL( COPIES( F ) ), TYPE_ICON, L.FREFS( F ).ICON_ID, "" );
        ELSE
          L.FREFS( F ).ICON_ID := 0;
        END IF;
      END LOOP;
      NL.ALL.ALL.O := L;
      RESOURCES.ADD_RESOURCE( LIASSES.TO_HDL( NL ), BNDL_RES_TYPE, RESOURCES.UNIQUE_ID( BNDL_RES_TYPE ), "" );
      RESOURCES.UPDATE_RES_FILE( DESKTOPS( VOL ) );
      RESOURCES.USE_RES_FILE( AVANT );
    END;
  END IF;

  FI.FLAGS( INITED ) := TRUE;                                --| MEME SANS LIASSE LISIBLE : ON NE RECOMMENCERA PAS
  SET_F_INFO( ":" & NOM, DOSSIER, FI );
EXCEPTION
  WHEN IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => NULL;  --| PAS DE PARTIE RESSOURCES LISIBLE
END ENREGISTRE_LIASSE;
--|#################################################################################################
--|       PROCEDURE SET_ICON
PROCEDURE SET_ICON ( DESK_INFO :FINFO; VOL :VOLUME; I :OUT ICON_HDL; ID :OUT SHORT ) IS
  ICN_ID  : SHORT             := DESK_INFO.ICON_ID;          --| ID DEMANDE PAR L'INFORMATION BUREAU
  RES_ICN : ICON_HDL          := NULL;
BEGIN
  IF DESK_INFO.ELTYP = FILE_ELT THEN                         --| UN FICHIER DONT LE Desktop CONNAIT LE TYPE ET LE
    RES_ICN := ICONE_DU_BUREAU( VOL, DESK_INFO.CREATOR, DESK_INFO.FILETYPE );  --| CREATEUR (LOT 4C) : SON ICONE, SANS CHANGER L'ID
    IF RES_ICN /= NULL THEN                                  --| DE L'INFORMATION (QUI DESIGNE LES ICONES DU SYSTEME)
      I  := RES_ICN;
      ID := ICN_ID;
      RETURN;
    END IF;
  END IF;
  RES_ICN := TO_ICON_HDL( RESOURCES.GET_RESOURCE( TYPE_ICON, ICN_ID ) );  --| ALLER CHERCHER LA RESSOURCE
  IF RES_ICN = NULL OR ELSE ICN_ID > 0 THEN                  --| ICONE ABSENTE (PAR EXEMPLE -32768 DONNE PAR FILES A
    IF DESK_INFO.ELTYP = FOLDER_ELT THEN ICN_ID := TOOL_UTILS.FOLDER_ICON_ID;  --| LA CREATION), OU ID POSITIF D'UNE ICONE DE Desktop
    ELSIF DESK_INFO.FILETYPE = ('A','P','P','L') THEN ICN_ID := TOOL_UTILS.APPL_ICON_ID;  --| QUE L'ON NE PRENDRA PAS POUR UNE AUTRE : L'ICONE PAR
    ELSE ICN_ID := TOOL_UTILS.FILE_ICON_ID;                  --| DEFAUT SELON LE GENRE
    END IF;
    RES_ICN := TO_ICON_HDL( RESOURCES.GET_RESOURCE( TYPE_ICON, ICN_ID ) );
  END IF;
  I := RES_ICN;                                              --| RETOURNER L'OBJET COMME OBJET "ICON"
  ID := ICN_ID;                                              --| RENDRE L'ID EMPLOYE (DO_DRAW REPORTE UN CHANGEMENT DANS L'INFO)
```


Le Pascal de `GETVERS` et `GETBNDL`, en fin de fichier, est retiré :

`src/finder/finder_code-icons.adb`, lignes 227–259 après le lot 4b. **Ancre :** `--|#######################################################################################`

Bloc à supprimer :
```ada
--|#################################################################################################
--|       PROCEDURE GETVERS
--PROCEDURE GETVERS (CREATEUR: TYPAGE; OBJET_VERS:OUT OBJET; INDEXE: BOOLEAN) IS
--  OV    : OBJET;
--BEGIN
--NULL;
--  IF (INDEXE) THEN OV:= RESSOURCED_ID( CREATEUR, 1 );                         --| PRENDRE LE VERS PAR INDICE 1
--  ELSE OV:= RESSOURCED_ID( CREATEUR), 0 );                          --| SINON PRENDRE PAR ID 0
--  END IF;
--  IF (OV /= NIL) THEN
--    IF NOT VRAI( OV, ESTORDONNE ) THEN                              --| SI LA VERS N'A PAS DEJÀ ETE CHARGE ET N'EST PAS EN ORDRE PROCESSEUR
--      PERMUTERESSOURCEVERS( OV );
--      VRAI( OV, ESTORDONNE );                                       --| INDIQUER LA MISE EN ORDRE PROCESSEUR
--    END IF;
--  OBJET_VERS:= OV;
--END;
--|#################################################################################################
--|       PROCEDURE GETBNDL
--PROCEDURE GETBNDL (NOMMEE: CHN; OBJET_BNDL:OUT OBJET; INDEXE: BOOLEAN) IS
--  OB    : OBJET;
--  VAR ANBFREFS: AZ16; AOT: ARESTYPE;
--BEGIN
--NULL;
--  IF (INDEXE) THEN OB:= RESSOURCED_ID( "BNDL", 1 )                            --| PRENDRE LE BNDL PAR INDICE 1
--  ELSE OB:= RESSOURCED_ID( "BNDL", ID );                            --| ALLER CHERCHER LE BNDL DEMANDE PAR ID
--  IF (BNDL_HDL <> NIL) THEN
--    IF NOT VRAI( OB, ESTORDONNE ) THEN                              --| SI LE BNDL N'A PAS DEJÀ ETE CHARGE ET N'EST PAS EN ORDRE PROCESSEUR
--      PERMUTERESSOURCEBNDL( OB );
--      VRAI( OB, ESTORDONNE );                                       --| INDIQUER LA MISE EN ORDRE PROCESSEUR
--    END IF;
--  OBJET_BNDL:= OB;
--END;

```


`ENREGISTRE_LIASSE` est appelée pour chaque fichier d'un dossier dont on construit la liste, avant d'en lire l'information. Elle ne fait rien pour un fichier qui n'est pas une application à liasse, ou qui est déjà `INITED`. Elle est aussi appelée par `TROUVE_CREATEUR` quand il trouve l'application.

`src/finder/finder_code-lists.adb`, ligne 1059 après le lot 4b. **Ancre :** `REMPLIT_LISTE … if MONTRE( CI ) then (dans la boucle qui remplit la liste)`

Bloc à remplacer :
```ada
            if MONTRE( CI ) then
```
Bloc à insérer :
```ada
            if MONTRE( CI ) then
              if CI.ELTTYPE = FILE_ELT then                  --| UNE APPLICATION A LIASSE PAS ENCORE ENREGISTREE :
                ICONS.ENREGISTRE_LIASSE( CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), DIR_FOLDER );  --| DANS LE Desktop DU VOLUME (LOT 4C)
              end if;
```

`src/finder/finder_code.adb`, ligne 533 après le lot 4b. **Ancre :** `T := TRUE; N := CI.NAME; D := F;`

Bloc à remplacer :
```ada
              T := TRUE; N := CI.NAME; D := F;
```
Bloc à insérer :
```ada
              T := TRUE; N := CI.NAME; D := F;
              ICONS.ENREGISTRE_LIASSE( NOM_EL, F );          --| SA LIASSE DANS LE Desktop DE SON VOLUME (LOT 4C)
```


Chaque appel de `SET_ICON` donne le volume de l'élément (`VOLUME_DE`). Pour un élément du bureau, c'est celui que note `VOLUMES_DU_BUREAU`. Pour une fenêtre Informations détachée de sa liste, il n'y en a pas. `FIND_ELEMENT`, le test de clic, lisait l'icône directement par l'ID de l'information : il passe maintenant aussi par `SET_ICON`, et travaille sur une copie de l'information, puisque `SET_ICON` peut charger des ressources et déplacer la liste.

`src/finder/finder_code-lists.adb`, lignes 20–24 après le lot 4b. **Ancre :** `MEMOIRE_STR : constant STRING := "M" & E_AIGU & "moire :";`

Bloc à remplacer :
```ada
  MEMOIRE_STR       : constant STRING             := "M" & E_AIGU & "moire :";

  procedure TRACK_LIST_OVER_ELT;


```
Bloc à insérer :
```ada
  MEMOIRE_STR       : constant STRING             := "M" & E_AIGU & "moire :";
  CHAMP_MEMOIRE     : constant RECT               := ( TOP_LEFT  => ( V => 136, H => 86 ),  --| LE CHAMP DE TAILLE MEMOIRE D'UNE APPLICATION, SUR LA
                                                       BOT_RIGHT => ( V => 149, H => 118 ) );  --| LIGNE DE BASE 146 DE LA RUBRIQUE (LOT 4C)

  procedure TRACK_LIST_OVER_ELT;


  function VOLUME_DE ( LST :FLIST; IDX :FELT_IDX ) return VOLUME is  --| LE VOLUME D'UN ELEMENT : CELUI DU DOSSIER DE SA
  begin                                                      --| LISTE ; POUR LE BUREAU, CELUI QUE NOTE
    if LST = null then                                       --| (UNE FENETRE INFORMATION DETACHEE DE SA LISTE)
      return NO_VOLUME;
    elsif LST = DESKTOP_LIST then                            --| VOLUMES_DU_BUREAU (LOT 4C : LE Desktop OU SONT SES
      return VOLUMES_DU_BUREAU( IDX );                       --| ICONES)
    elsif LST.all.all.E.FOLD = NO_FOLDER then
      return NO_VOLUME;
    end if;
    return PARVOL( LST.all.all.E.FOLD );
  end VOLUME_DE;


```

`src/finder/finder_code-lists.adb`, ligne 67 après le lot 4b. **Ancre :** `ICONS.SET_ICON( T(IDX).INFO, ICN, INUTILE );`

Bloc à remplacer :
```ada
                ICONS.SET_ICON( T(IDX).INFO, ICN, INUTILE );  --| PRENDRE L ICONE
```
Bloc à insérer :
```ada
                ICONS.SET_ICON( T(IDX).INFO, VOLUME_DE( LB, IDX ), ICN, INUTILE );  --| PRENDRE L ICONE
```

`src/finder/finder_code-lists.adb`, lignes 223–230 après le lot 4b. **Ancre :** `FI : FINFO renames IN_LIST.all.all.T(NELT).INFO;`

Bloc à remplacer :
```ada
      FI            : FINFO             renames IN_LIST.all.all.T(NELT).INFO;
      BASECHN       : POINT;
      RNOM          : RECT;
      function TO_ICON_HDL              is new UNCHECKED_CONVERSION ( MEMORY.HDL, ICON_HDL );
      ICN           : ICON_HDL          := TO_ICON_HDL ( GET_RESOURCE ( ('I','C','O','N'), FI.ICON_ID ) );

    begin
      if not FI.FLAGS( INVISIBLE ) then
```
Bloc à insérer :
```ada
      FI            : constant FINFO    := IN_LIST.all.all.T(NELT).INFO;  --| COPIE : SET_ICON PEUT CHARGER DES RESSOURCES
      BASECHN       : POINT;
      RNOM          : RECT;
      ICN           : ICON_HDL;                              --| L'ICONE MONTREE (LOT 4C : CELLE DU Desktop POUR UN
      INUTILE       : SHORT;                                 --| FICHIER A LIASSE, QUE SON ICON_ID NE DESIGNE PAS)

    begin
      if not FI.FLAGS( INVISIBLE ) then
        ICONS.SET_ICON( FI, VOLUME_DE( IN_LIST, NELT ), ICN, INUTILE );
```

`src/finder/finder_code-lists.adb`, ligne 294 après le lot 4b. **Ancre :** `SET_ICON( FLE.INFO, IC, INUTILE );`

Bloc à remplacer :
```ada
      SET_ICON( FLE.INFO, IC, INUTILE );
```
Bloc à insérer :
```ada
      SET_ICON( FLE.INFO, VOLUME_DE( OF_ELEMENT.LST, OF_ELEMENT.IDX ), IC, INUTILE );
```

`src/finder/finder_code-lists.adb`, ligne 379 après le lot 4b. **Ancre :** `ICONS.SET_ICON( FLE.INFO, ICN, ICNID );`

Bloc à remplacer :
```ada
  ICONS.SET_ICON( FLE.INFO, ICN, ICNID );                    --| CHERCHER L'ICONE MENTIONNEE DANS L'FINFO
```
Bloc à insérer :
```ada
  ICONS.SET_ICON( FLE.INFO, VOLUME_DE( THE_ELEMENT.LST, THE_ELEMENT.IDX ), ICN, ICNID );  --| CHERCHER L'ICONE MENTIONNEE DANS L'FINFO
```

`src/finder/finder_code-lists.adb`, ligne 1686 après le lot 4b. **Ancre :** `ICONS.SET_ICON( FI, IC, INUTILE );`

Bloc à remplacer :
```ada
  ICONS.SET_ICON( FI, IC, INUTILE );
```
Bloc à insérer :
```ada
  ICONS.SET_ICON( FI, VOLUME_DE( WI.all.all.O.ORIGIN_LIST, WI.all.all.O.INFO_ORIGIN_INDEX ), IC, INUTILE );
```


Une copie d'application doit être enregistrée dans le Desktop de son volume : `COPIE_FICHIERS` lui retire `INITED`.

`src/finder/copie_fichiers.adb`, ligne 66 après le lot 4b. **Ancre :** `FD.FLAGS( MOUSE_IS_OVER ) := FALSE;`

Bloc à remplacer :
```ada
  FD.FLAGS( MOUSE_IS_OVER ) := FALSE;
```
Bloc à insérer :
```ada
  FD.FLAGS( MOUSE_IS_OVER ) := FALSE;
  FD.FLAGS( INITED )          := FALSE;                      --| UNE APPLICATION COPIEE EST A ENREGISTRER DANS LE
                                                             --| Desktop DE SON VOLUME (LOT 4C)
```


Le Desktop est fermé avant l'éjection, ce qui était déjà le cas, et maintenant aussi à l'arrêt : seule la fermeture d'un fichier reporte sa longueur et ses extensions dans le catalogue. Sans elle, les liasses ajoutées pendant la session étaient perdues au redémarrage, alors que les applications restaient marquées `INITED`. Avant la fermeture, la table des icônes du volume est oubliée, puisque `CLOSE_RES_FILE` libère les poignées des ressources.

`src/finder/finder_code-moves.adb`, ligne 33 après le lot 4b. **Ancre :** `if FILES.IS_OPEN( DESKTOPS( VOL ) ) then`

Bloc à remplacer :
```ada
  if FILES.IS_OPEN( DESKTOPS( VOL ) ) then
```
Bloc à insérer :
```ada
  if FILES.IS_OPEN( DESKTOPS( VOL ) ) then
    ICONS.OUBLIE_VOLUME( VOL );                              --| SES ICONES DE Desktop (LOT 4C)
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 241 après le lot 4b. **Ancre :** `while V /= FILES.NO_VOLUME loop`

Bloc à remplacer :
```ada
    while V /= FILES.NO_VOLUME loop                          --| ECRIRE LES TAMPONS DE TOUS LES VOLUMES MONTES :
```
Bloc à insérer :
```ada
    while V /= FILES.NO_VOLUME loop                          --| ECRIRE LES TAMPONS DE TOUS LES VOLUMES MONTES :
      if FILES.IS_OPEN( DESKTOPS( V ) ) then                 --| SON Desktop EST FERME : SA CARTE ET SA LONGUEUR
        ICONS.OUBLIE_VOLUME( V );                            --| DANS LE CATALOGUE (QUE SEUL CLOSE ECRIT) NE SE
        RESOURCES.CLOSE_RES_FILE( DESKTOPS( V ) );           --| PERDENT PAS (LOT 4C : LES LIASSES)
      end if;
```


## 4c.5 Le Bureau : la partie ressources suit

`src/finder/finder_code-moves.adb`, ligne 266 après le lot 4b. **Ancre :** `CAT_MOVE( ":" & NOM, DE, VERS );`

Bloc à remplacer :
```ada
        CAT_MOVE( ":" & NOM, DE, VERS );                     --| LE DEPLACEMENT SUR LE DISQUE D'ABORD
```
Bloc à insérer :
```ada
        CAT_MOVE( ":" & NOM, DE, VERS );                     --| LE DEPLACEMENT SUR LE DISQUE D'ABORD,
        if LS.all.all.T( NELT ).INFO.ELTYP = FILE_ELT then   --| PUIS CELUI DE SA PARTIE RESSOURCES "#NOM"
          begin                                              --| S'IL EN A UNE (LOT 4C)
            CAT_MOVE( ":#" & NOM, DE, VERS );
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
        end if;
```


Au renommage, le nom de la partie ressources (`"#"` et le nom) doit tenir dans 31 caractères. Un fichier qui a une partie ressources ne prend donc pas un nom de plus de 30 caractères.

`src/finder/finder_code-edit_cmds.adb`, ligne 209 après le lot 4b. **Ancre :** `FILES.RENAME( ':' & NOM, NEW_NAME, DOSSIER_DE( ELT_EN_EDITION ) );`

Bloc à remplacer :
```ada
          FILES.RENAME( ':' & NOM, NEW_NAME, DOSSIER_DE( ELT_EN_EDITION ) );  --| UN ELEMENT PAR ":NOM" DANS SON DOSSIER
```
Bloc à insérer :
```ada
          declare
            D                           : constant FOLDER   := DOSSIER_DE( ELT_EN_EDITION );
            RESSOURCES                  : BOOLEAN           := FALSE;  --| UN FICHIER QUI A UNE PARTIE RESSOURCES "#NOM" : ELLE
          begin                                              --| PREND LE NOUVEAU NOM AVEC LUI (LOT 4C) ; "#" ET LE
            if FI.ELTYP = FILE_ELT then                      --| NOUVEAU NOM DOIVENT TENIR DANS UN FILNAM
              begin
                RESSOURCES := GET_CAT_INFO( ":#" & NOM, D ).ELTTYPE = FILE_ELT;
              exception
                when IO_EXCEPTIONS.NAME_ERROR => null;
              end;
            end if;
            if RESSOURCES and NEW_NAME'LENGTH > 30 then
              raise IO_EXCEPTIONS.NAME_ERROR;
            end if;
            FILES.RENAME( ':' & NOM, NEW_NAME, D );          --| UN ELEMENT PAR ":NOM" DANS SON DOSSIER
            if RESSOURCES then
              FILES.RENAME( ":#" & NOM, '#' & NEW_NAME, D );
            end if;
          end;
```


## 4c.6 Imprimer et le dépôt sur une application

`IMPRIME_ELEMENTS` prépare le lancement comme un double-clic, avec le message `APP_PRINT` : le lancement a lieu après l'événement. Les documents d'un autre créateur que le premier sont laissés, et un créateur introuvable donne la même alerte qu'à l'ouverture. L'article Imprimer suit l'article Ouvrir : actif quand un élément est sélectionné.

`src/finder/finder_code.adb`, ligne 471 après le lot 4b. **Ancre :** `NOM_ORPHELIN : FILNAM;`

Bloc à remplacer :
```ada
  NOM_ORPHELIN                          : FILNAM;            --| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
```
Bloc à insérer :
```ada
  NOM_ORPHELIN                          : FILNAM;            --| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
  MESSAGE_A_TRANSMETTRE                 : SEGMENT_LOADER.APP_MESSAGE  := SEGMENT_LOADER.APP_OPEN;  --| APP_PRINT POUR IMPRIMER (LOT 4C)
```

`src/finder/finder_code.adb`, ligne 566 après le lot 4b. **Ancre :** `end TROUVE_CREATEUR; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

          procedure                     IMPRIME_ELEMENTS    ( IN_LIST :FLIST )  --| IMPRIMER (LOT 4C) : LES DOCUMENTS SELECTIONNES
                                                             --| PARTENT VERS L'APPLICATION DU PREMIER, AVEC LE
is                                                           --| MESSAGE APP_PRINT ; CEUX D'UN AUTRE CREATEUR, LES
begin                                                        --| APPLICATIONS ET LES DOSSIERS SONT LAISSES. LE
  if IN_LIST = null then                                     --| LANCEMENT A LIEU APRES L'EVENEMENT, COMME POUR
    return;                                                  --| UN DOUBLE-CLIC
  end if;
  NB_DOCUMENTS := 0;
  for N in IN_LIST.all.all.T'RANGE loop
    declare
      FI            : constant FINFO    := IN_LIST.all.all.T( N ).INFO;  --| COPIE : TROUVE_CREATEUR PEUT DEPLACER LA LISTE
    begin
      if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE )
         and then FI.ELTYP = FILE_ELT and then FI.FILETYPE /= "APPL" then
        declare
          ICI                 : constant FOLDER                       := DOSSIER_DE( ( IN_LIST, N ) );
          CE_FICHIER          : constant SEGMENT_LOADER.APP_FILE      := ( ICI, FI.FILETYPE, IN_LIST.all.all.T( N ).NAME );
          TROUVE    : BOOLEAN;
          NOM_APPLI : FILNAM;
          DOSSIER_APPLI       : FOLDER;
        begin
          if NB_DOCUMENTS = 0 then
            TROUVE_CREATEUR( FI.CREATOR, ICI, TROUVE, NOM_APPLI, DOSSIER_APPLI );
            if TROUVE then
              NOM_A_LANCER      := NOM_APPLI;
              DOSSIER_A_LANCER  := DOSSIER_APPLI;
              CREATEUR_A_LANCER := FI.CREATOR;
              NB_DOCUMENTS      := 1;
              DOCUMENTS_A_OUVRIR( 1 ) := CE_FICHIER;
            elsif not DOCUMENT_ORPHELIN then
              DOCUMENT_ORPHELIN := TRUE;
              NOM_ORPHELIN      := CE_FICHIER.F_NAME;
            end if;
          elsif FI.CREATOR = CREATEUR_A_LANCER and NB_DOCUMENTS < DOCUMENTS_A_OUVRIR'LAST then
            NB_DOCUMENTS := NB_DOCUMENTS + 1;
            DOCUMENTS_A_OUVRIR( NB_DOCUMENTS ) := CE_FICHIER;
          end if;
        end;
      end if;
    end;
  end loop;
  if NB_DOCUMENTS > 0 then
    MESSAGE_A_TRANSMETTRE := SEGMENT_LOADER.APP_PRINT;
    LANCEMENT_DEMANDE     := TRUE;
  end if;
end       IMPRIME_ELEMENTS;


```

`src/finder/finder_code.adb`, ligne 1147 après le lot 4b. **Ancre :** `ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );`

Bloc à remplacer :
```ada
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| UN ELEMENT SELECTIONNE EST SUSCEPTIBLE D'ETRE OUVERT
```
Bloc à insérer :
```ada
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| UN ELEMENT SELECTIONNE EST SUSCEPTIBLE D'ETRE OUVERT
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( IMPRIMER ) );  --| OU D'ETRE IMPRIME, S'IL EST UN DOCUMENT (LOT 4C)
```

`src/finder/finder_code.adb`, ligne 1266 après le lot 4b. **Ancre :** `DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );`

Bloc à remplacer :
```ada
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| AUCUN ELEMENT SELECTIONNE N'EST SUSCEPTIBLE D'ETRE OUVERT
```
Bloc à insérer :
```ada
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| AUCUN ELEMENT SELECTIONNE N'EST SUSCEPTIBLE D'ETRE OUVERT
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( IMPRIMER ) );
```

`src/finder/finder_code.adb`, ligne 1663 après le lot 4b. **Ancre :** `when IMPRIMER => null;`

Bloc à remplacer :
```ada
       when IMPRIMER                    => null;
```
Bloc à insérer :
```ada
       when IMPRIMER                    => IMPRIME_ELEMENTS( CUR_LIST );  --| LOT 4C
```

`src/finder/finder_code.adb`, ligne 1762 après le lot 4b. **Ancre :** `SET_APP_FILES( APP_OPEN, DOCUMENTS_A_OUVRIR( 1 .. NB_DOCUMENTS ) );`

Bloc à remplacer :
```ada
      SET_APP_FILES( APP_OPEN, DOCUMENTS_A_OUVRIR( 1 .. NB_DOCUMENTS ) );  --| LES DOCUMENTS OUVERTS AVEC ELLE (AUCUN SI L'ON A
```
Bloc à insérer :
```ada
      SET_APP_FILES( MESSAGE_A_TRANSMETTRE, DOCUMENTS_A_OUVRIR( 1 .. NB_DOCUMENTS ) );  --| LES DOCUMENTS OUVERTS, OU A IMPRIMER (LOT 4C),
      MESSAGE_A_TRANSMETTRE := APP_OPEN;                     --| AVEC ELLE (AUCUN SI L'ON A
```


Pendant un tirage, une application devient une cible comme un dossier (`TRACK_LIST_OVER_ELT`). Les documents lâchés sur elle partent avec elle, quel que soit leur créateur, et rien ne bouge (`OUVRE_AVEC`). C'est le geste du Finder de System 7 ; celui du Macintosh Plus ne l'avait pas.

`src/finder/finder_code-lists.adb`, ligne 1560 après le lot 4b. **Ancre :** `if FI.ELTYP /= FOLDER_ELT or else FI.FLAGS( SELECTED )`

Bloc à remplacer :
```ada
        if FI.ELTYP /= FOLDER_ELT or else FI.FLAGS( SELECTED )
```
Bloc à insérer :
```ada
        if ( FI.ELTYP /= FOLDER_ELT and then not ( FI.ELTYP = FILE_ELT and then FI.FILETYPE = "APPL" ) )  --| UNE APPLICATION EST AUSSI UNE CIBLE : ELLE OUVRIRA
           or else FI.FLAGS( SELECTED )                      --| LES DOCUMENTS LACHES SUR ELLE (LOT 4C)
```

`src/finder/finder_code-moves.adb`, ligne 309 après le lot 4b. **Ancre :** `procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is`

Bloc à remplacer :
```ada
  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is  --| LES ELEMENTS SELECTIONNES DE LS (NI VOLUMES NI CORBEILLE)
```
Bloc à insérer :
```ada
  procedure OUVRE_AVEC ( APPLI :FELT_REF ) is                --| DES DOCUMENTS LACHES SUR UNE APPLICATION : ELLE EST
    NB              : NATURAL           := 0;                --| LANCEE AVEC EUX, QUEL QUE SOIT LEUR CREATEUR, APRES
  begin                                                      --| L'EVENEMENT ; RIEN NE BOUGE. LES DOSSIERS ET LES
    for NELT in LS.all.all.T'RANGE loop                      --| APPLICATIONS TIRES AVEC EUX SONT IGNORES (LOT 4C)
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
         and then LS.all.all.T( NELT ).INFO.ELTYP = FILE_ELT
         and then LS.all.all.T( NELT ).INFO.FILETYPE /= "APPL"
         and then NB < DOCUMENTS_A_OUVRIR'LAST then
        NB := NB + 1;
        DOCUMENTS_A_OUVRIR( NB ) := ( DOSSIER_DE( (LS, NELT) ), LS.all.all.T( NELT ).INFO.FILETYPE, LS.all.all.T( NELT ).NAME );
      end if;
    end loop;
    if NB > 0 then
      NB_DOCUMENTS      := NB;
      NOM_A_LANCER      := APPLI.LST.all.all.T( APPLI.IDX ).NAME;
      DOSSIER_A_LANCER  := DOSSIER_DE( APPLI );
      CREATEUR_A_LANCER := APPLI.LST.all.all.T( APPLI.IDX ).INFO.CREATOR;
      LANCEMENT_DEMANDE := TRUE;
    end if;
  end OUVRE_AVEC;

  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is
```

`src/finder/finder_code-moves.adb`, ligne 331 après le lot 4b. **Ancre :** `if CIBLE.LST = DESKTOP_LIST and then CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_`

Bloc à remplacer :
```ada
      if CIBLE.LST = DESKTOP_LIST and then CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
```
Bloc à insérer :
```ada
      if CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ELTYP = FILE_ELT then  --| UNE APPLICATION (TRACK_LIST_OVER_ELT)
        OUVRE_AVEC( CIBLE );
      elsif CIBLE.LST = DESKTOP_LIST and then CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
```


## 4c.7 La taille mémoire dans Lire les informations

Les fenêtres Informations avaient déjà, depuis l'origine, la place d'un éditeur de taille (`HEAP_SIZE_TEXT`) : son activation au clic, sa mise à jour et sa libération à la fermeture. Il ne manquait que sa création, son tracé et son enregistrement.

- **Création** : à l'ouverture des informations d'une application, un `TE_REC` en Geneva 9 contient les chiffres de la taille.
- **Tracé** : l'étiquette, un cadre, puis « Ko ». Le tracé de l'origine, qui n'avait jamais servi et aurait doublé l'étiquette, est retiré.
- **Clavier** : seulement des chiffres, l'effacement et les flèches. Un clic dans le champ termine une édition de nom en cours.
- **Enregistrement** : à la fermeture de la fenêtre, ou quand la fenêtre du dossier se ferme avant elle, `ENREGISTRE_MEMOIRE` écrit la nouvelle taille par `SET_APP_MEMORY_SIZE`. Un texte vide, non numérique ou sous 16 Ko est ignoré.

`src/finder/finder_code.adb`, ligne 356 après le lot 4b. **Ancre :** `procedure INFO_FERMEE ( FOR_WINDOW :WINDOW );`

Bloc à remplacer :
```ada
  procedure INFO_FERMEE                 ( FOR_WINDOW :WINDOW );  --| LA FENETRE INFORMATION SE FERME : REARMER SON ELEMENT
```
Bloc à insérer :
```ada
  procedure INFO_FERMEE                 ( FOR_WINDOW :WINDOW );  --| LA FENETRE INFORMATION SE FERME : REARMER SON ELEMENT
  procedure ENREGISTRE_MEMOIRE          ( FOR_WINDOW :WINDOW );  --| ET SI C'EST UNE APPLICATION, SA TAILLE MEMOIRE (LOT 4C)
```

`src/finder/finder_code-lists.adb`, ligne 1926 après le lot 4b. **Ancre :** `OUVRE_INFO … DATEMODIF => FLE.INFO.MODIF_DATE ); (fin de l'agrégat de l'information)`

Bloc à remplacer :
```ada
          );
```
Bloc à insérer :
```ada
          );
      if CHN_MEMOIRE( 1 ) /= ' ' then                        --| UNE APPLICATION : SA TAILLE MEMOIRE EST UN CHAMP
        declare                                              --| MODIFIABLE (LOT 4C), ENREGISTRE A LA FERMETURE
          SAVE_PORT : constant GRAF_PORT          := GET_PORT;  --| (ENREGISTRE_MEMOIRE)
          N                   : NATURAL           := 0;
          T                   : TE_HDL;
        begin
          while N < CHN_MEMOIRE'LAST and then CHN_MEMOIRE( N + 1 ) in '0' .. '9' loop  --| LES CHIFFRES DE "256 Ko"
            N := N + 1;
          end loop;
          SET_PORT( PORT_OF( NW ) );
          POLICE_DES_NOMS;                                   --| LE TEXTE DU CHAMP EN GENEVA 9, COMME LES RUBRIQUES
          T := TEXT_EDIT.TE_NEW( CHAMP_MEMOIRE, CHAMP_MEMOIRE );
          TEXT_EDIT.TE_SET_TEXT( NEW_STRING( CHN_MEMOIRE( 1 .. N ) ), T );
          SET_EDIT_OF( NW, T );
          SET_PORT( SAVE_PORT );
        end;
      end if;
```

`src/finder/finder_code-lists.adb`, lignes 1701–1708 après le lot 4b. **Ancre :** `RUBRIQUE( MEMOIRE_STR, MEMOIRE );`

Bloc à remplacer :
```ada
    RUBRIQUE( MEMOIRE_STR, MEMOIRE );
  end if;

  if EDITEUR /= null then                                    --| SI L'ON A UN EXECUTABLE : SA TAILLE MEMOIRE ENCADREE
    V := V + 6;
    RUBRIQUE( MEMOIRE_STR, "" );
    declare RTAILLEMEM        : RECT    := EDITEUR.all.all.E.DEST_RECT;
    begin INSET_RECT( RTAILLEMEM, (-3, -3) ); FRAME_RECT( RTAILLEMEM ); end;
```
Bloc à insérer :
```ada
    if EDITEUR /= null then                                  --| LE CHAMP MODIFIABLE (LOT 4C) : L'ETIQUETTE, UN CADRE,
      MOVE_TO( ( H => COLONNE - STRING_WIDTH( MEMOIRE_STR ), V => V ) );  --| PUIS "Ko" ; LE TEXTE EST TRACE PAR TE_UPDATE
      DRAW_STRING( MEMOIRE_STR );
      declare
        CADRE_CHAMP : RECT                        := CHAMP_MEMOIRE;
      begin
        INSET_RECT( CADRE_CHAMP, ( V => -2, H => -3 ) );
        FRAME_RECT( CADRE_CHAMP );
      end;
      MOVE_TO( ( H => CHAMP_MEMOIRE.BOT_RIGHT.H + 6, V => V ) );
      DRAW_STRING( "Ko" );
    else
      RUBRIQUE( MEMOIRE_STR, MEMOIRE );
    end if;
```

`src/finder/finder_code-lists.adb`, ligne 1729 après le lot 4b. **Ancre :** `end INFO_FERMEE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          procedure                     ENREGISTRE_MEMOIRE  ( FOR_WINDOW :WINDOW )
is                                                           --| A LA FERMETURE DES INFORMATIONS D'UNE APPLICATION
  WI                : constant WIN_INFO           := INFO( FOR_WINDOW );  --| (LOT 4C) : LA TAILLE TAPEE, EN KO, SI ELLE A
  EDITEUR : constant TE_HDL             := WI.all.all.O.HEAP_SIZE_TEXT;  --| CHANGE, VA DANS SA RESSOURCE DE TAILLE. UN TEXTE
  KO                : LONG                        := 0;      --| VIDE, NON NUMERIQUE OU SOUS 16 KO EST IGNORE
begin
  if EDITEUR = null or else WI.all.all.O.ORIGIN_LIST = null then
    return;
  end if;
  declare
    H               : constant STRING_HDL         := TEXT_EDIT.TE_GET_TEXT( EDITEUR );
  begin
    if H.all.all.E = 0 or H.all.all.E > 5 then
      return;
    end if;
    for I in 1 .. H.all.all.E loop
      if H.all.all.T( I ) not in '0' .. '9' then
        return;
      end if;
      KO := KO * 10 + LONG( CHARACTER'POS( H.all.all.T( I ) ) - CHARACTER'POS( '0' ) );
    end loop;
  end;
  if KO < 16 then
    return;
  end if;
  declare
    EL              : constant FELT_REF           := ( WI.all.all.O.ORIGIN_LIST, WI.all.all.O.INFO_ORIGIN_INDEX );
    NOM             : constant STRING             := EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    D               : constant FOLDER             := DOSSIER_DE( EL );
  begin
    if KO * 1024 /= SEGMENT_LOADER.APP_MEMORY_SIZE( NOM, D ) then
      SEGMENT_LOADER.SET_APP_MEMORY_SIZE( NOM, D, KO * 1024 );
    end if;
  end;
exception
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| APPLICATION DISPARUE OU ILLISIBLE
end       ENREGISTRE_MEMOIRE;




```

`src/finder/finder_code-lists.adb`, lignes 873–879 après le lot 4b. **Ancre :** `DISPOSE … DETACHE_INFOS … declare WIR : WIN_INFO_REC renames INFO( F_PARCOURS ).all.all.O;`

Bloc à remplacer :
```ada
          declare
            WIR     : WIN_INFO_REC                renames INFO( F_PARCOURS ).all.all.O;
          begin
            if WIR.ORIGIN_LIST = THE_LIST then
              WIR.ORIGIN_LIST := null;
            end if;
          end;
```
Bloc à insérer :
```ada
          if INFO( F_PARCOURS ).all.all.O.ORIGIN_LIST = THE_LIST then
            ENREGISTRE_MEMOIRE( F_PARCOURS );                --| LA TAILLE TAPEE, TANT QUE L'ELEMENT EST CONNU (LOT 4C)
            INFO( F_PARCOURS ).all.all.O.ORIGIN_LIST := null;
          end if;
```

`src/finder/finder_code.adb`, ligne 936 après le lot 4b. **Ancre :** `EXEC_FERMETURE … EDIT_TAILLE_TAS : TE_HDL := EDIT_OF( F ); … begin`

Bloc à remplacer :
```ada
      begin
```
Bloc à insérer :
```ada
      begin
        LISTS.ENREGISTRE_MEMOIRE( F );                       --| LA TAILLE TAPEE (LOT 4C)
```

`src/finder/finder_code.adb`, lignes 1364–1365 après le lot 4b. **Ancre :** `if PT_IN_RECT( PT_INITIAL, EDITEUR.all.all.E.DEST_RECT ) then`

Bloc à remplacer :
```ada
              if PT_IN_RECT( PT_INITIAL, EDITEUR.all.all.E.DEST_RECT ) then
                TE_ACTIVATE( EDITEUR );
```
Bloc à insérer :
```ada
              if PT_IN_RECT( PT_INITIAL, EDITEUR.all.all.E.DEST_RECT ) then
                if ACTIVE_TE_HDL /= null and then GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE then  --| UN NOM EN EDITION SE TERMINE (LOT 4C)
                  EDIT_CMDS.FIN_EDITION_NOM;
                end if;
                TE_ACTIVATE( EDITEUR );
                GENRE_D_ACTIVE_TE_HDL := EDITEUR_INFO;       --| LES TOUCHES IRONT AU CHAMP (LOT 4C)
```

`src/finder/finder_code.adb`, ligne 1944 après le lot 4b. **Ancre :** `TEXT_EDIT.TE_KEY( CHAR'VAL( EVT.VALUE mod 256 ), FINDER_GLOBS.ACTIVE_TE_HDL );`

Bloc à remplacer :
```ada
              TEXT_EDIT.TE_KEY( CHAR'VAL( EVT.VALUE mod 256 ), FINDER_GLOBS.ACTIVE_TE_HDL );  --| SI C'EST UN EDITEUR DE CHAMP INFO, TRAITER NORMALEMENT
```
Bloc à insérer :
```ada
              declare                                        --| LE CHAMP DE TAILLE MEMOIRE : DES CHIFFRES, L'EFFACEMENT
                C   : constant CHAR     := CHAR'VAL( EVT.VALUE mod 256 );  --| ET LES FLECHES (LOT 4C)
              begin
                if C in '0' .. '9' or else CHAR'POS( C ) = 8 or else CHAR'POS( C ) = 127
                   or else CHAR'POS( C ) in 28 .. 31 then
                  TEXT_EDIT.TE_KEY( C, FINDER_GLOBS.ACTIVE_TE_HDL );
                end if;
              end;
```


## 4c.8 La pose et Bonjour

`scripts/icone_pbm.py` lit une icône PBM 32 × 32, en texte (P1, ce que sort GIMP en « ASCII ») ou en binaire (P4). Il en sort 32 lignes de 0 et de 1 pour l'image, puis 32 pour le masque. Le masque est soit lu dans un second PBM, soit calculé comme la silhouette pleine. `pose_appli.sh` les passe à `pose_appli`, qui écrit les `'ICON'` 128.., la liasse `'BNDL'` 128 et l'indicateur `BUNDLE`.

```python
#!/usr/bin/env python3
#         ICONE_PBM.PY      UNE ICONE 32 x 32 EN PBM (P1 TEXTE OU P4 BINAIRE) -> 64 LIGNES DE 32 CARACTERES 0/1 (LOT 4C)
#
#         USAGE       scripts/icone_pbm.py ICONE.pbm [MASQUE.pbm]
#         SORTIE      32 LIGNES POUR L'IMAGE, PUIS 32 POUR LE MASQUE (1 = NOIR), CE QUE LIT pose_appli
#         LE MASQUE EST LU DANS MASQUE.pbm S'IL EST DONNE ; SINON IL EST CALCULE : TOUT CE QUI N'EST PAS ATTEINT
#         DEPUIS LE BORD EN PASSANT PAR DES PIXELS BLANCS (LA SILHOUETTE PLEINE DE L'ICONE).

import sys

def lit_pbm(chemin):
          donnees = open(chemin, "rb").read()
          mots, i = [], 0
          def mot():
                    nonlocal i
                    while i < len(donnees):
                              c = donnees[i:i + 1]
                              if c == b"#":
                                        while i < len(donnees) and donnees[i:i + 1] not in (b"\n", b"\r"):
                                                  i += 1
                              elif c.isspace():
                                        i += 1
                              else:
                                        break
                    debut = i
                    while i < len(donnees) and not donnees[i:i + 1].isspace() and donnees[i:i + 1] != b"#":
                              i += 1
                    return donnees[debut:i]
          magique = mot()
          largeur, hauteur = int(mot()), int(mot())
          if (largeur, hauteur) != (32, 32):
                    sys.exit(f"{chemin} : {largeur} x {hauteur}, IL FAUT 32 x 32")
          if magique == b"P1":
                    bits = []
                    while len(bits) < 32 * 32:
                              while i < len(donnees) and donnees[i:i + 1] not in (b"0", b"1"):
                                        if donnees[i:i + 1] == b"#":
                                                  while i < len(donnees) and donnees[i:i + 1] not in (b"\n", b"\r"):
                                                            i += 1
                                        else:
                                                  i += 1
                              if i >= len(donnees):
                                        sys.exit(f"{chemin} : DONNEES INCOMPLETES")
                              bits.append(donnees[i:i + 1] == b"1")
                              i += 1
          elif magique == b"P4":
                    i += 1                                                                  # UN SEUL BLANC APRES LA HAUTEUR
                    octets = donnees[i:i + 32 * 4]
                    if len(octets) < 128:
                              sys.exit(f"{chemin} : DONNEES INCOMPLETES")
                    bits = [bool(octets[l * 4 + c // 8] >> (7 - c % 8) & 1) for l in range(32) for c in range(32)]
          else:
                    sys.exit(f"{chemin} : PAS UN PBM (P1 OU P4)")
          return [bits[l * 32:(l + 1) * 32] for l in range(32)]

def masque_plein(image):
          dehors = [[False] * 32 for _ in range(32)]
          pile = [(l, c) for l in range(32) for c in range(32) if (l in (0, 31) or c in (0, 31)) and not image[l][c]]
          while pile:
                    l, c = pile.pop()
                    if dehors[l][c] or image[l][c]:
                              continue
                    dehors[l][c] = True
                    for dl, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                              if 0 <= l + dl < 32 and 0 <= c + dc < 32:
                                        pile.append((l + dl, c + dc))
          return [[not dehors[l][c] for c in range(32)] for l in range(32)]

if len(sys.argv) not in (2, 3):
          sys.exit("USAGE : icone_pbm.py ICONE.pbm [MASQUE.pbm]")
image = lit_pbm(sys.argv[1])
masque = lit_pbm(sys.argv[2]) if len(sys.argv) == 3 else masque_plein(image)
for plan in (image, masque):
          for ligne in plan:
                    print("".join("1" if b else "0" for b in ligne))
```

`scripts/pose_appli.sh` (module entier) :

```bash
#!/bin/bash
#         POSE_APPLI.SH     POSE D'UNE APPLICATION SUR UN VOLUME KALINDA (DEMONSTRATEUR 4)
#
#         CREE A LA RACINE DU VOLUME UN FICHIER DE TYPE APPL DONT LA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE,
#         DE LA BIBLIOTHEQUE DE L'APPLICATION (make_appli_x86_64_X11.sh). LE BUREAU LA LANCE PAR UN DOUBLE-CLIC.
#
#         USAGE       scripts/pose_appli.sh VOLUME NOM BIBLIOTHEQUE [CREATEUR [TAILLE_KO [ICONE.pbm [TYPE ICONE.pbm]...]]]
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256
#                     scripts/pose_appli.sh --document VOLUME NOM TYPE CREATEUR TEXTE    (OU scripts/pose_document.sh)
#                     ex. scripts/pose_document.sh FA Lettre TEXT BJOR "Bonjour de la lettre"
#         LA TAILLE (384 KO PAR DEFAUT) VA DANS LA RESSOURCE DE TAILLE DE L'APPLICATION (LOT 4B).
#         ICONES      (LOT 4C) ICONE.pbm EST CELLE DE L'APPLICATION ; CHAQUE COUPLE TYPE ICONE.pbm DONNE CELLE DE SES
#                     DOCUMENTS DE CE TYPE. PBM 32 x 32 (P1 OU P4) ; LE MASQUE EST LA SILHOUETTE PLEINE (icone_pbm.py).
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256 \
#                           src/appli/bonjour.pbm TEXT src/appli/bonjour_texte.pbm
#         ECRAN       Xvfb S'IL EST INSTALLE (SUR UN NUMERO D'ECRAN LIBRE), SINON L'ECRAN DE LA SESSION ($DISPLAY) :
#                     UNE FENETRE KALINDA S'Y OUVRE LE TEMPS DE LA POSE. KALINDA_ECRAN=:N IMPOSE UN ECRAN.
#         PREALABLE   LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" = "--document" ]; then
          shift
          VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; TYPE_DOC=${3:?TYPE}; CREATEUR=${4:?CREATEUR}; TEXTE=${5:-}
          LIGNES=$(printf 'DOCU\n%s\n%s\n%s\n%s' "$NOM" "$TYPE_DOC" "$CREATEUR" "$TEXTE")
else
          VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; BIBLIOTHEQUE=$(readlink -f "${3:?BIBLIOTHEQUE}")
          CREATEUR=${4:-????}; TAILLE=${5:-384}
          LIGNES=$(printf 'APPL\n%s\n%s\n%s\n%s' "$NOM" "$BIBLIOTHEQUE" "$CREATEUR" "$TAILLE")
          shift $(( $# < 5 ? $# : 5 ))
          ICONES=""; NB=0                                                                                               #| LES ICONES : CELLE DE L'APPLICATION (TYPE APPL),
          if [ $# -gt 0 ]; then                                                                                         #| PUIS UN COUPLE TYPE ICONE PAR TYPE DE DOCUMENT
                    set -- APPL "$@"
                    while [ $# -ge 2 ]; do
                              PLANS=$(python3 "$RACINE/scripts/icone_pbm.py" "$2") || exit 2
                              ICONES=$(printf '%s\n%s\n%s' "$ICONES" "$1" "$PLANS"); NB=$((NB + 1)); shift 2
                    done
                    [ $# -eq 0 ] || { echo "ICONE SANS TYPE OU TYPE SANS ICONE : $1"; exit 2; }
          fi
          LIGNES=$(printf '%s\n%s%s' "$LIGNES" "$NB" "$ICONES")
fi
TRAVAIL=$(mktemp -d)

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -q -a -D ../build_x86_64_X11 -o ../pose_appli_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
          ../src/essais/pose_appli.adb -largs kalinda_x11.o -lX11 -pthread > "$TRAVAIL/construction.txt" 2>&1 \
          || { cat "$TRAVAIL/construction.txt"; exit 2; }

XPID=
trap '[ -n "$XPID" ] && kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
if [ -n "${KALINDA_ECRAN:-}" ]; then
          export DISPLAY=$KALINDA_ECRAN
elif command -v Xvfb >/dev/null 2>&1; then
          N=79
          while [ -e /tmp/.X11-unix/X$N ] || [ -e /tmp/.X$N-lock ]; do N=$((N + 1)); done
          Xvfb :$N -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
          for I in $(seq 1 50); do [ -e /tmp/.X11-unix/X$N ] && break; sleep 0.1; done
          if [ -e /tmp/.X11-unix/X$N ]; then
                    export DISPLAY=:$N
          else
                    kill $XPID 2>/dev/null; XPID=
                    echo "Xvfb N'A PAS DEMARRE SUR :$N, ESSAI SUR L'ECRAN DE LA SESSION"
          fi
fi
[ -n "${DISPLAY:-}" ] || { echo "PAS D'ECRAN : INSTALLER xvfb, OU LANCER DEPUIS LA SESSION GRAPHIQUE"; exit 2; }
ln -s "$VOLUME" "$TRAVAIL/FA"
( cd "$TRAVAIL" && printf 'I FA\n%s\n' "$LIGNES" | timeout 120 "$RACINE/pose_appli_x86_64_X11" ) \
          > "$TRAVAIL/pose.txt" 2>&1
grep -E '^(POSE|ECHEC|raised|KALINDA)' "$TRAVAIL/pose.txt"
grep -q '^POSE ' "$TRAVAIL/pose.txt"
```

`src/essais/pose_appli.adb` (module entier) :

```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        POSE_APPLI                    POSE D'UNE APPLICATION OU D'UN DOCUMENT SUR UN VOLUME KALINDA, SANS BUREAU (DEMONSTRATEUR 4,
--                                      LOT 4B)
--
--        LANCE PAR scripts/pose_appli.sh. L'ENTREE STANDARD DONNE "I FA" (INSERTION DU VOLUME), PUIS :
--          APPL, LE NOM DU FICHIER A CREER A LA RACINE, LE CHEMIN SUR L'HOTE DE LA BIBLIOTHEQUE DE L'APPLICATION, SON
--          CREATEUR (4 LETTRES) ET SA TAILLE MEMOIRE EN KO. LE FICHIER EST DE TYPE APPL ; SA PARTIE DONNEES CONTIENT LE
--          CHEMIN (C'EST CE QUE LIT LE SEGMENT LOADER), SA PARTIE RESSOURCES "#NOM" LA RESSOURCE DE TAILLE (SIZE -1) ;
--          SUIVENT LE NOMBRE D'ICONES, PUIS POUR CHACUNE UN TYPE DE FICHIER (APPL POUR L'APPLICATION) ET 64 LIGNES DE 32
--          CARACTERES 0/1, L'IMAGE PUIS LE MASQUE (scripts/icone_pbm.py) : ELLES DEVIENNENT LES 'ICON' 128.. ET LA LIASSE
--          'BNDL' 128 DE LA PARTIE RESSOURCES, ET LE FICHIER EST MARQUE BUNDLE (LOT 4C) ;
--        OU :
--          DOCU, LE NOM DU DOCUMENT, SON TYPE, SON CREATEUR ET UNE LIGNE DE TEXTE, SON CONTENU.
--        UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.
--
--        UN VOLUME ISSU DU FA.xz DU LOT 0 DOIT D'ABORD ETRE REPARE (scripts/repare_volume_lot0.py) : SA CARTE DONNAIT
--        LIBRE LE PREMIER BLOC DE Desktop, QUE LA POSE AURAIT ECRASE.

with TEXT_IO, IO_EXCEPTIONS;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

          procedure           POSE_APPLI                    is

  use FILES, EVENTS;

  procedure ECRIT is new OUTPUT( CHARACTER );

  VOL                                   : VOLUME;
  RACINE                      : FOLDER;
  MODE                                  : STRING( 1 .. 8 );
  NOM, CHEMIN, CREATEUR, TAILLE         : STRING( 1 .. 200 );
  LM, LN, LC, LR, LT                    : NATURAL;
  package TAILLES             is new MEMORY.HANDLES( SEGMENT_LOADER.SIZE_RES );
  package LIASSES             is new MEMORY.HANDLES( SEGMENT_LOADER.BNDL_RES );
  F                                     : FILE_TYPE;
  FI                                    : FINFO;
  ICONES                      : NATURAL           := 0;

begin
  ASM_CODE.ALIT;

  declare                                                    --| OUVRIR LES PILOTES, COMME LE BUREAU
    NB_DRIVERS                          : SHORT                       := RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );
    DRVR                      : DEVICES.DRIVER;
    RES_H                     : MEMORY.HDL;
    ID                                  : SHORT;
    RTYP                      : TYPES.RES_TYPE;
    NAME                      : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;

  declare                                                    --| ATTENDRE L'INSERTION DU VOLUME
    E                                   : EVENTS.EVENT_RECORD;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, E );
      exit when E.WHAT = EVENTS.DISK_EVENT;
      delay 0.1;
    end loop;
  end;

  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );

  TEXT_IO.GET_LINE( MODE, LM );                              --| APPL OU DOCU
  TEXT_IO.GET_LINE( NOM, LN );
  TEXT_IO.GET_LINE( CHEMIN, LC );                            --| CHEMIN, OU TYPE DU DOCUMENT
  TEXT_IO.GET_LINE( CREATEUR, LR );
  TEXT_IO.GET_LINE( TAILLE, LT );                            --| TAILLE EN KO, OU TEXTE DU DOCUMENT

  for PARTIE in 1 .. 2 loop                                  --| UN FICHIER DE MEME NOM, ET SA PARTIE
    declare                                                  --| RESSOURCES, SONT REMPLACES
      R                                 : FOLDER            := RACINE;
    begin
      if PARTIE = 1 then
        CAT_DELETE( ":" & NOM( 1 .. LN ), R );
      else
        CAT_DELETE( ":#" & NOM( 1 .. LN ), R );
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;
    end;
  end loop;

  if MODE( 1 .. LM ) = "DOCU" then                           --| UN DOCUMENT : SON TEXTE, SON TYPE, SON
    CREATE( ":" & NOM( 1 .. LN ), RACINE );                  --| CREATEUR
    OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
    for I in 1 .. LT loop
      ECRIT( F, TAILLE( I ) );
    end loop;
    ECRIT( F, ASCII.LF );
    CLOSE( F );
    GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    for I in 1 .. 4 loop
      if I <= LC then FI.FILETYPE( I ) := CHEMIN( I ); else FI.FILETYPE( I ) := ' '; end if;
      if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
    end loop;
    SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    FLUSH_VOL( VOL );
    TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> document " & CHEMIN( 1 .. LC ) & " de " & CREATEUR( 1 .. LR ) );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    return;
  end if;

  CREATE( ":" & NOM( 1 .. LN ), RACINE );
  OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
  for I in 1 .. LC loop
    ECRIT( F, CHEMIN( I ) );
  end loop;
  ECRIT( F, ASCII.LF );
  CLOSE( F );

  GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
  FI.FILETYPE := ( 'A', 'P', 'P', 'L' );
  for I in 1 .. 4 loop
    if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
  end loop;
  SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );

  declare                                                    --| SA PARTIE RESSOURCES : LA RESSOURCE DE TAILLE
    KO                                  : constant LONG               := LONG'VALUE( TAILLE( 1 .. LT ) );
    RF                                  : FILE_TYPE;
    H                                   : TAILLES.HDL                 := TAILLES.NEW_HANDLE;
  begin
    H.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => KO * 1024, MINIMUM_SIZE => KO * 1024 );
    RESOURCES.CREATE_RES_FILE( NOM( 1 .. LN ), RACINE );
    RESOURCES.OPEN_RES_FILE( RF, NOM( 1 .. LN ), RACINE );
    RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( H ), SEGMENT_LOADER.SIZE_RES_TYPE, SEGMENT_LOADER.SIZE_RES_ID, "" );

    declare                                                  --| SES ICONES ET SA LIASSE (LOT 4C)
      LIGNE                             : STRING( 1 .. 200 );
      LL                      : NATURAL;
      NB                      : NATURAL;
      LIASSE                            : constant LIASSES.HDL        := LIASSES.NEW_HANDLE;
    begin
      TEXT_IO.GET_LINE( LIGNE, LL );
      NB := NATURAL'VALUE( LIGNE( 1 .. LL ) );
      if NB > SEGMENT_LOADER.MAX_FREFS then
        NB := SEGMENT_LOADER.MAX_FREFS;
      end if;
      LIASSE.all.all.O.SIGNATURE := FI.CREATOR;
      LIASSE.all.all.O.NB_FREFS  := SHORT( NB );
      for N in 1 .. NB loop
        TEXT_IO.GET_LINE( LIGNE, LL );                       --| LE TYPE DE FICHIER DE L'ICONE
        for I in 1 .. 4 loop
          if I <= LL then
            LIASSE.all.all.O.FREFS( N ).F_TYPE( I ) := LIGNE( I );
          else
            LIASSE.all.all.O.FREFS( N ).F_TYPE( I ) := ' ';
          end if;
        end loop;
        LIASSE.all.all.O.FREFS( N ).ICON_ID := SHORT( 127 + N );
        declare
          IC                            : constant TOOL_UTILS.ICON_HDL          := TOOL_UTILS.ICNS.NEW_HANDLE;
        begin
          for PLAN in 1 .. 2 loop                            --| L'IMAGE, PUIS LE MASQUE
            for L in SHORT range 0 .. TOOL_UTILS.COTE_ICONE - 1 loop
              TEXT_IO.GET_LINE( LIGNE, LL );
              for C in SHORT range 0 .. TOOL_UTILS.COTE_ICONE - 1 loop
                if PLAN = 1 then
                  IC.all.all.O.D( L, C )   := LIGNE( POSITIVE( C + 1 ) ) = '1';
                else
                  IC.all.all.O.MSK( L, C ) := LIGNE( POSITIVE( C + 1 ) ) = '1';
                end if;
              end loop;
            end loop;
          end loop;
          RESOURCES.ADD_RESOURCE( TOOL_UTILS.ICNS.TO_HDL( IC ), ( 'I', 'C', 'O', 'N' ), SHORT( 127 + N ), "" );
        end;
      end loop;
      if NB > 0 then
        RESOURCES.ADD_RESOURCE( LIASSES.TO_HDL( LIASSE ), SEGMENT_LOADER.BNDL_RES_TYPE, SEGMENT_LOADER.BNDL_RES_ID, "" );
        FI.FLAGS( BUNDLE ) := TRUE;                          --| LE BUREAU L'ENREGISTRERA DANS LE Desktop DU
        FI.FLAGS( INITED ) := FALSE;                         --| VOLUME
        SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
      end if;
      ICONES := NB;
    end;
    RESOURCES.CLOSE_RES_FILE( RF );
  end;
  FLUSH_VOL( VOL );

  TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> " & CHEMIN( 1 .. LC ) & ", " & TAILLE( 1 .. LT ) & " Ko,"
                    & NATURAL'IMAGE( ICONES ) & " icone(s)" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end POSE_APPLI;
```

Les icônes de Bonjour, `src/appli/bonjour.pbm` (une bulle « Bj ») et `src/appli/bonjour_texte.pbm` (une page avec une petite bulle), sont **provisoires**, pour l'essai : à redessiner comme les autres. Avec `APP_PRINT`, Bonjour montre deux secondes ce qu'il imprimerait, puis se termine.

```ada
--        BONJOUR                       APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--        UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--        SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--        UN CLIC DANS LA FENETRE : FIN NORMALE. SA CASE DE FERMETURE : EXIT_TO_SHELL. LA TOUCHE E : EXCEPTION NON TRAITEE.
--        DEPUIS LE LOT 4A, LE PROGRAMME A SA PROPRE ZONE ; LA BIBLIOTHEQUE EST DECHARGEE A SA FIN (LANCEMENT NUMERO 1 A
--        CHAQUE FOIS). LOT 4B : SA TAILLE MEMOIRE VIENT DE SA RESSOURCE DE TAILLE ; OUVERT PAR UN DOCUMENT (CREATEUR
--        BJOR), IL AFFICHE LE NOM ET LA PREMIERE LIGNE DU DOCUMENT RECU (COUNT_APP_FILES, GET_APP_FILES).
--        LOT 4C : SES ICONES (src/appli/bonjour.pbm, bonjour_texte.pbm) SONT POSEES AVEC LUI ; AVEC LE MESSAGE
--        APP_PRINT (Imprimer du Bureau), IL MONTRE DEUX SECONDES CE QU'IL IMPRIMERAIT ET SE TERMINE, SANS
--        ATTENDRE L'UTILISATEUR (IL N'Y A PAS ENCORE DE GESTIONNAIRE D'IMPRESSION).

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

          procedure           BONJOUR                       is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 320 ) );
  W                                     : WINDOW;
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;
  NB_DOCS                     : NATURAL           := 0;
  MESSAGE_RECU                : APP_MESSAGE                 := APP_OPEN;
  DOC_NOM                     : FILNAM;
  DOC_TEXTE                             : STRING( 1 .. 50 ) := ( others => ' ' );
  DOC_LONGUEUR                          : NATURAL           := 0;

  procedure LIS                         is new FILES.INPUT( CHARACTER );


  function IMAGE ( N :NATURAL ) return STRING is
    I                                   : constant STRING   := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 16, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    LIGNE(  24, "Bonjour ! Je suis une application charg" & E_AIGU & "e" );
    LIGNE(  42, "depuis l'h" & O_CIRC & "te, lancement num" & E_AIGU & "ro " & IMAGE( COMPTEUR.LANCEMENTS ) & "." );
    LIGNE(  60, "Ma zone : " & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM, 1024 ) ) ) & " Ko libres." );
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    if NB_DOCS = 0 then
      LIGNE( 156, "Aucun document." );
    else
      LIGNE( 156, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 174, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_DOCUMENTS is                                 --| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE                             : APP_MESSAGE       renames MESSAGE_RECU;  --| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC                                 : APP_FILE;          --| MARQUES TRAITES
    F                                   : FILES.FILE_TYPE;
    C                                   : CHARACTER;
  begin
    COUNT_APP_FILES( MESSAGE, NB_DOCS );
    for I in 1 .. NB_DOCS loop
      GET_APP_FILES( I, DOC );
      if I = 1 then
        DOC_NOM := DOC.F_NAME;
        FILES.OPEN( F, FILES.IN_FILE, ":" & DOC.F_NAME.S( 1 .. NATURAL( DOC.F_NAME.LEN ) ), "", DOC.F_FOLDER );
        while DOC_LONGUEUR < DOC_TEXTE'LAST and DOC_LONGUEUR < FILES.SIZE( F ) loop
          LIS( F, C );
          exit when C = ASCII.LF;
          DOC_LONGUEUR := DOC_LONGUEUR + 1;
          DOC_TEXTE( DOC_LONGUEUR ) := C;
        end loop;
        FILES.CLOSE( F );
      end if;
      CLR_APP_FILES( I );
    end loop;
  end LIS_DOCUMENTS;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE                          is array ( 1 .. 3 ) of NATURAL;
    T                                   : TABLE                       := ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;                     --| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  LIS_DOCUMENTS;
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then           --| IMPRIMER : MONTRER, ATTENDRE, FINIR
    W := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );
    SET_PORT( PORT_OF( W ) );
    LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
               & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
    LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    delay 2.0;
    DISPOSE_WINDOW( W );
    return;
  end if;
  W := NEW_WINDOW( CADRE, "Bonjour" );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then                     --| LES MISES A JOUR DES FENETRES DU BUREAU
        BEGIN_UPDATE( W );                                   --| ATTENDRONT LE RETOUR AU BUREAU
        DESSINE;
        END_UPDATE( W );
      end if;
    when MOUSE_DOWN =>
      declare
        F                     : WINDOW;
        LIEU                            : WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if F = W then
          if LIEU = IN_CLOSE then
            if TRACK_GO_AWAY( W, E.WHERE ) then              --| LE SEGMENT LOADER FERMERA LA FENETRE
              EXIT_TO_SHELL;
            end if;
          elsif LIEU = IN_CONTENT then
            FINI := TRUE;
          end if;
        end if;
      end;
    when KEY_DOWN =>
      if E.VALUE mod 256 = CHARACTER'POS( 'e' ) or E.VALUE mod 256 = CHARACTER'POS( 'E' ) then
        EXCEPTION_VOLONTAIRE( E.VALUE );
      end if;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end BONJOUR;
```

## 4c.9 Rangement

- **`archives/`** reçoit, par `git mv`, `test_kalinda.adb` et `make_test.sh` (ils visaient `build_linux` et `src/linux_dep`, qui n'existent plus) et `repare_volume_lot0.py` (réparation faite). Rien n'est détruit.
- **`scripts/menage_essais.sh`** ne garde, dans `essais/`, que la dernière sortie de chaque scénario. Lancé sans argument, il montre seulement ce qu'il retirerait ; avec `--retirer`, il le retire.
- **`doc/KALINDA_APPLICATIONS.md`** est le mode d'emploi pour écrire, construire et poser une application. `doc/KALINDA_TREE.md` est mis à jour.

```bash
#!/bin/bash
#         MENAGE_ESSAIS.SH  NE GARDE DANS essais/ QUE LA DERNIERE SORTIE DE CHAQUE SCENARIO (LOT 4C)
#
#         USAGE       scripts/menage_essais.sh            (MONTRE CE QUI SERAIT RETIRE)
#                     scripts/menage_essais.sh --retirer  (LE RETIRE)
#         LES SORTIES SONT NOMMEES AAAAMMJJ_HHMMSS_SCENARIO : L'ORDRE ALPHABETIQUE EST L'ORDRE CHRONOLOGIQUE.

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
cd "$RACINE/essais" 2>/dev/null || { echo "PAS DE REPERTOIRE essais/"; exit 0; }

declare -A VU
N=0
for D in $(ls -d [0-9]*_[0-9]*_* 2>/dev/null | sort -r); do
          SCENARIO=${D#*_*_}
          if [ -n "${VU[$SCENARIO]:-}" ]; then
                    N=$((N + 1))
                    if [ "${1:-}" = --retirer ]; then rm -rf -- "$D"; else echo "A RETIRER  $D"; fi
          else
                    VU[$SCENARIO]=1
          fi
done
if [ "${1:-}" = --retirer ]; then echo "$N SORTIE(S) RETIREE(S), ${#VU[@]} GARDEE(S)"
else echo "$N SORTIE(S) A RETIRER, ${#VU[@]} A GARDER (RELANCER AVEC --retirer)"; fi
```

## Essais

| Essai | Résultat |
|---|---|
| les 28 scénarios, dont le nouveau `liasse` | vivants, sans exception dans les consoles (sauf l'arrêt voulu de `application` sur la touche E) ; `arret` code 0 |
| `liasse` | icônes de la liasse ; 320 Ko tapés, relus, puis utilisés au lancement ; Imprimer ; dépôt sur l'application ; renommage en Salut ; rangement dans un dossier (toujours 320 Ko) ; copie sur le second disque, avec la liasse enregistrée dans son Desktop |
| persistance des lots 2b à 3e | codes 0 |
| nouvel essai de persistance | une application posée avec ses icônes et sa taille tapée : après l'arrêt et un redémarrage, l'icône de son document et ses 320 Ko sont relus du disque |
| `scripts/essai_catalogue.sh` | 0 échec ; les mêmes 64 contrôles (le résumé en compte 63 : une ligne OK collée à l'invite) et 11 |
| cibles | X11, framebuffer et Bonjour construits |

Deux défauts ont été trouvés et corrigés en route. Le test de clic lisait l'icône sans passer par `SET_ICON` (`CONSTRAINT_ERROR` au premier double-clic sur un document à liasse). Le Desktop n'était pas fermé à l'arrêt (liasses perdues au redémarrage).

## Ce qui reste

- **Le Desktop ne note pas encore la place des applications** (`'APPL'` du Finder) : la recherche d'un créateur parcourt toujours les catalogues.
- **Le Desktop n'est écrit sur le disque qu'à l'éjection ou à l'arrêt.** Une session interrompue autrement perd les liasses de la session, mais les applications restent `INITED`. Il faudrait le fermer et le rouvrir après chaque enregistrement, ou reconstruire le Desktop comme le Finder le faisait avec Commande-Option au montage.
- `COMPACT_RES_FILE` : la place des ressources retirées ou déplacées n'est pas récupérée.
- Pas de masque dessiné à part dans `pose_appli.sh`, même si `icone_pbm.py` l'accepte.
- **Le menu des programmes et la concurrence** (lot 5).
