# KALINDA — Lot 5h : la Corbeille pleine, Remettre en place, le presse-papiers, la position d'un dossier rangé fermé

Base : lot 5g. Patch : `KALINDA_LOT_5H.patch` (`git diff -M lot5g lot5h`), 10 fichiers (+362 / −73 lignes), sans fichier nouveau.

Les numéros de ligne se rapportent à l'état après le lot 5g. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont seulement dans le patch :
- `scripts/essai_x11.sh` : deux nouveaux scénarios, `remettre` et `ferme` (40 au total), et `Y_IMPRIMER` qui descend d'un article (224) ;
- la renumérotation des références de la carte de la ROM et les données de l'icône (5h.1).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5H.patch`. Les sources du Bureau, `kalinda-resources-impl.adb` et `kalinda.ads` sont en CRLF ; `kalinda-text_edit-impl.adb` est en LF.

**Les applications sont à reconstruire** : `ROM_MAP_HDL`, dans la spécification `kalinda.ads`, passe de 35 à 36 références (`make_appli_x86_64_X11.sh bonjour`, de même pour `horloge` et `dossiers` ; le banc le fait lui-même).

## Objet

| | Lot 5g | Lot 5h |
|---|---|---|
| Corbeille non vide | même icône que vide | **icône pleine** : le couvercle soulevé par une boule de papiers froissés ; « Vider la Corbeille » suit |
| Élément posé sur le bureau ou jeté | son dossier d'origine était noté (bureau seulement) mais ne servait pas | **Remettre en place** (⌘Y, menu Fichier) : il retourne dans son dossier d'origine ; l'origine est notée aussi à la Corbeille |
| Coller (menu Édition) | actif au hasard : `TAILLE` lue sans valeur | actif si le presse-papiers (le TEScrap) n'est pas vide |
| Fenêtre Presse-papiers | titre « Corbeille », longueur quelconque, `CONSTRAINT_ERROR` | « Presse-papiers », elle montre le texte copié |
| Dossier ouvert rangé dans un dossier fermé | sa fenêtre se fermait sans noter sa position | la position est notée : il se rouvre là où on l'avait mis |
| `TE_INSERT` d'une chaîne vide | `CONSTRAINT_ERROR` | sans effet, comme `TEInsert` |

![La Corbeille pleine ; Vide remis en place ; la fenêtre Corbeille, Partant remis ; le presse-papiers ; Partant rouvert à sa place](KALINDA_LOT_5H.png)

## 5h.1 La Corbeille pleine

**L'icône** est une ressource de plus dans la ROM, `'ICON'` −8 (`TOOL_UTILS.TRASH_FULL_ICON_ID`). Elle est tirée de la Corbeille de la ROM : le corps raccourci de quatre lignes, le couvercle de trois, et entre les deux une boule de papiers froissés sur cinq lignes. Le masque est la silhouette pleine, ligne par ligne.

![La Corbeille vide et pleine, à la taille réelle, agrandie quatre fois](KALINDA_LOT_5H_corbeille.png)

**Dans la ROM.**
- Les données vont **à la fin** du schéma, avant `MAP` (`T_27`, `ICON_TRASH_FULL`) : les positions des autres ressources ne bougent pas.
- La référence va **avec les autres icônes**, puisque les références d'un type sont contiguës (`I_FIRST_REF .. I_LAST_REF`). Elle prend la place 23. Les polices, pilotes, dialogues et listes de chaînes passent de 23..35 à 24..36, et les bornes des types suivent. `MAP_LAST` et `ROM_MAP_HDL` passent à 36.

`src/api/kalinda.ads`, ligne 755 après le lot 5g. **Ancre :** `NOTE_ICON_ID : constant SHORT := -7;`

Bloc à remplacer :
```ada
  NOTE_ICON_ID                          : constant SHORT    := -7;
```
Bloc à insérer :
```ada
  NOTE_ICON_ID                          : constant SHORT    := -7;
  TRASH_FULL_ICON_ID                    : constant SHORT    := -8;  --| LOT 5H : LA CORBEILLE PLEINE
```

`src/api/kalinda.ads`, ligne 1839 après le lot 5g. **Ancre :** `ROM_MAP_HDL : MAPS.HDL := MAPS.NEW_HANDLE( 35 );`

Bloc à remplacer :
```ada
  ROM_MAP_HDL                           : MAPS.HDL          := MAPS.NEW_HANDLE( 35 );  --| A MODIFIER LE NOMBRE SI L'ON AJOUTE DES RESSOURCES !
```
Bloc à insérer :
```ada
  ROM_MAP_HDL                           : MAPS.HDL          := MAPS.NEW_HANDLE( 36 );  --| A MODIFIER LE NOMBRE SI L'ON AJOUTE DES RESSOURCES !
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 164 après le lot 5g. **Ancre :** `le schéma SCHEMA_ROM_DATA : STRL_NO_2 : TSTRL_NO_2;`

Bloc à remplacer :
```ada
            STRL_NO_2         : TSTRL_NO_2;
```
Bloc à insérer :
```ada
            STRL_NO_2         : TSTRL_NO_2;
            T_27              : LONG;
            ICON_TRASH_FULL   : TOOL_UTILS.ICON;             --| LOT 5H : LA CORBEILLE PLEINE
```

Les données de l'icône (`T_27 => …`, `ICON_TRASH_FULL => ( D => …, MSK => … )`, 72 lignes de `N` et `O`) sont insérées dans `ROM_DATA` juste avant `MAP => 0`, ligne 1902 : elles ne sont que dans le patch. Le dessin, en `#` pour `N` :

```
....########################....
...###.....................##...
....########################....
.......####.......#####.........
.....##....#..#.##.....##..##...
....#..##...##.#...##....##..#..
...#.....#..#...#.#..#..#..#..#.
....#..##..#.....#....##..#..#..
....########################....
....###.#..#....#..........#....
....####...#....#..........#....
....###.#..#....#..........#....
....####...#....#..........#....
....###.#..#....#..........#....
....####...#....#..........#....
....###.#..#....#..........#....
....########################....
....########################....
.....###.#..#...#.........#.....
.....####...#...#.........#.....
.....###.#..#...#.........#.....
.....####...#...#.........#.....
.....###.#..#...#.........#.....
.....####...#...#.........#.....
......###.#..#..#........#......
......####...#..#........#......
......###.#..#..#........#......
......####################......
.......##################.......
.......####..#..#.......#.......
.......##.#..#..#.......#.......
........################........
```
`src/impl_sys/kalinda-resources-impl.adb`, ligne 3057 après le lot 5g. **Ancre :** `RH_COPY : MAP_LAST => 35`

Bloc à remplacer :
```ada
                    MAP_LAST  => 35
```
Bloc à insérer :
```ada
                    MAP_LAST  => 36
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 3204 après le lot 5g. **Ancre :** `la carte : 23 => ( ELT_TYP => RES_REF, (LA POLICE CHICAGO 12)`

Bloc à remplacer :
```ada
         23 => (    ELT_TYP   => RES_REF,                    --| LA POLICE CHICAGO 12 (N° 0)
```
Bloc à insérer :
```ada
         23 => (    ELT_TYP   => RES_REF,                    --| LOT 5H : L'ICONE CORBEILLE PLEINE
                              ID        => TOOL_UTILS.TRASH_FULL_ICON_ID,
                              OFS_IN_NAME         => 0,
                              ATTRS     => (others=>FALSE),
                              OFS_IN_DATA         => ROM_DATA.T_27'POSITION,
                              H         => null
                              ),
         24 => (    ELT_TYP   => RES_REF,                    --| LA POLICE CHICAGO 12 (N° 0)
```


Les bornes des types, lignes 3078–3098 : `'ICON'` va de 15 à **23** ; `'FONT'` de **24 à 26** ; `'DRVR'` de **27 à 29** ; `'DLOG'` de **30 à 34** ; `'STR#'` de **35 à 36**. Les références 23 à 35 (Chicago 12 … `STR#` −2) prennent le numéro suivant, sans autre changement.

**Dans le Bureau.**
- La globale `CORBEILLE_PLEINE` est tenue par `MOVES.SUIT_CORBEILLE`. La Corbeille est pleine si celle d'un volume en ligne a un élément.
- `SUIT_CORBEILLE` est appelée après un clic, une touche, un montage ou un retour au premier plan (là où le Bureau relit déjà ses accessoires). Elle l'est aussi après un changement du catalogue par un programme, et après une éjection demandée par Standard File.
- Quand l'état change, l'icône du bureau est invalidée deux fois, l'ancienne puis la nouvelle, parce que leurs masques diffèrent. « Vider la Corbeille » est activé ou grisé en même temps.
- `SET_ICON` donne l'icône pleine, mais rend l'identificateur de la Corbeille (−3). C'est lui qui désigne la Corbeille partout dans le Bureau, et `DO_DRAW` reporte l'identificateur rendu dans l'information.

`src/finder/finder_code.adb`, ligne 468 après le lot 5g. **Ancre :** `BOOT_VOL : VOLUME := NO_VOLUME; (la globale vient avant VOLUMES_DU_BUREAU)`

Bloc à remplacer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
```
Bloc à insérer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
  CORBEILLE_PLEINE            : BOOLEAN                     := FALSE;  --| LOT 5H : UNE CORBEILLE DE VOLUME N'EST PAS VIDE
```

`src/finder/finder_code-icons.adb`, ligne 224 après le lot 5g. **Ancre :** `SET_ICON : END IF; (fin du cas du fichier), avant RES_ICN := TO_ICON_HDL( RESOURCES.GET_RESOURCE( TYPE_ICON, ICN_ID ) );`

Bloc à remplacer :
```ada
  END IF;
```
Bloc à insérer :
```ada
  END IF;
  IF ICN_ID = TOOL_UTILS.TRASH_ICON_ID AND CORBEILLE_PLEINE THEN  --| LOT 5H : LA CORBEILLE PLEINE ; L'ID RENDU RESTE
    RES_ICN := TO_ICON_HDL( RESOURCES.GET_RESOURCE( TYPE_ICON, TOOL_UTILS.TRASH_FULL_ICON_ID ) );  --| CELUI DE LA CORBEILLE, QUI LA DESIGNE PARTOUT
    IF RES_ICN /= NULL THEN
      I  := RES_ICN;
      ID := ICN_ID;
      RETURN;
    END IF;
  END IF;
```

`src/finder/finder_code.adb`, ligne 2284 après le lot 5g. **Ancre :** `la boucle : MAJ_ACCESSOIRES;`

Bloc à remplacer :
```ada
          MAJ_ACCESSOIRES;
```
Bloc à insérer :
```ada
          MAJ_ACCESSOIRES;
          MOVES.SUIT_CORBEILLE;                              --| LOT 5H : PLEINE OU VIDE
```

`src/finder/finder_code.adb`, ligne 2303 après le lot 5g. **Ancre :** `EJECTION_DEMANDEE : MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );`

Bloc à remplacer :
```ada
            MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
```
Bloc à insérer :
```ada
            MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
            MOVES.SUIT_CORBEILLE;
```

`src/finder/finder_code.adb`, ligne 2309 après le lot 5g. **Ancre :** `LISTS.RELIT_FENETRES;`

Bloc à remplacer :
```ada
        LISTS.RELIT_FENETRES;                                --| OUVERTES
```
Bloc à insérer :
```ada
        LISTS.RELIT_FENETRES;                                --| OUVERTES
        MOVES.SUIT_CORBEILLE;                                --| LOT 5H : UN PROGRAMME A PU JETER OU VIDER
```

`src/finder/finder_code-moves.adb`, ligne 458 après le lot 5g. **Ancre :** `end DEPLACE_ELEMENTS; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada


procedure                     SUIT_CORBEILLE                 --| LOT 5H : APRES CE QUI A PU REMPLIR OU VIDER UNE
is                                                           --| CORBEILLE (DEPOT, VIDER, MONTAGE, EJECTION, PROGRAMME) :
  PLEINE  : BOOLEAN           := FALSE;                      --| PLEINE SI CELLE D'UN VOLUME EN LIGNE N'EST PAS VIDE.
  V                 : VOLUME            := FIRST_VOLUME;     --| QUAND CELA CHANGE, L'ICONE DU BUREAU EST RETRACEE
  SAVE_PORT         : constant GRAF_PORT          := GET_PORT;  --| (SET_ICON) ET VIDER LA CORBEILLE SUIT
  procedure INVALIDE_CORBEILLE is
    RGN             : RGN_HDL;
  begin
    for N in DESKTOP_LIST.all.all.T'RANGE loop
      if DESKTOP_LIST.all.all.T( N ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID
         and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
        RGN := BOUNDARY( (DESKTOP_LIST, N) );
        OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
        INVAL_RGN( RGN );
        DISPOSE_RGN( RGN );
      end if;
    end loop;
  end INVALIDE_CORBEILLE;
begin
  while V /= NO_VOLUME and not PLEINE loop
    if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
      begin
        declare
          C         : constant CATINFO  := GET_CAT_INFO( ":", CORBEILLE_DE( V ), 1 );  --| END_ERROR : CORBEILLE VIDE
        begin
          PLEINE := TRUE;
        end;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
      end;
    end if;
    V := NEXT_VOL( V );
  end loop;
  if PLEINE = CORBEILLE_PLEINE then
    return;
  end if;
  SET_PORT( GET_W_MGR_PORT );
  INVALIDE_CORBEILLE;                                        --| L'ANCIENNE ICONE, PUIS LA NOUVELLE (LEURS MASQUES
  CORBEILLE_PLEINE := PLEINE;                                --| DIFFERENT)
  INVALIDE_CORBEILLE;
  if PLEINE then
    ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
  else
    DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
  end if;
  SET_PORT( SAVE_PORT );
end       SUIT_CORBEILLE;

```


## 5h.2 Remettre en place

**Le principe** (le « Put Away » du Finder). Un élément posé sur le bureau retient déjà son dossier d'origine, depuis le lot 3e (`AWAY_FROM`). Remettre en place le fait revenir dans ce dossier, ou à la racine si le dossier n'existe plus. Il revient aussi dans la fenêtre du dossier, si elle est ouverte. L'article est dans le menu Fichier, sous Dupliquer, avec ⌘Y. `DO_SELECT` l'active pour un élément posé sur le bureau ou pour un élément de la fenêtre Corbeille.

**À la Corbeille aussi.** `TRANSFERE_UN` note maintenant l'origine d'un élément jeté à la Corbeille, comme pour un élément posé sur le bureau. Un élément déjà posé ou déjà jeté garde la sienne. Les éléments jetés avant ce lot n'ont pas d'origine notée : ils reviennent à la racine.

**La mise en œuvre** passe par `DEPLACE_ELEMENTS`, avec un paramètre `A_L_ORIGINE` qui vaut `FALSE` par défaut. Chaque élément retenu est confié à `TRANSFERE_UN`, comme pour un dépôt. Le nom pris (« Remplacer ? »), le dossier ouvert (lot 5g) et la partie ressources `#NOM` sont donc traités de la même façon.

**Retrouver le dossier d'origine.** `FILES` n'ouvre un dossier que par un chemin, et `FOLDER` est privé. `DOSSIER_D_ID` cherche donc le dossier dans l'arbre du volume par son identificateur, sur 32 niveaux au plus et hors de la Corbeille.

`LISTE_DU_DOSSIER`, la liste de la fenêtre ouverte sur un dossier, devient publique. Au lot 5g, elle était locale à `RELIT_FENETRES`.

`src/finder/finder_code.adb`, ligne 66 après le lot 5g. **Ancre :** `ELT_MENU_FICHIER : FM_SEPA4, INFO, DUPLIQUER,`

Bloc à remplacer :
```ada
                                   FM_SEPA4, INFO, DUPLIQUER,
```
Bloc à insérer :
```ada
                                   FM_SEPA4, INFO, DUPLIQUER, REMETTRE,  --| LOT 5H : REMETTRE (PUT AWAY)
```

`src/finder/finder_code-deskmenus.adb`, ligne 17 après le lot 5g. **Ancre :** `CHN_MENU_FICHIER : & "Dupliquer" & "/D(;"`

Bloc à remplacer :
```ada
          &         "Dupliquer"         & "/D(;"
```
Bloc à insérer :
```ada
          &         "Dupliquer"         & "/D(;"
          &         "Remettre en place" & "/Y(;"
```

`src/finder/finder_code.adb`, ligne 1767 après le lot 5g. **Ancre :** `EXEC_COMMANDE, MENU_FICHIER : when DUPLIQUER => MOVES.DUPLIQUE_ELEMENTS;`

Bloc à remplacer :
```ada
       when DUPLIQUER                   => MOVES.DUPLIQUE_ELEMENTS;
```
Bloc à insérer :
```ada
       when DUPLIQUER                   => MOVES.DUPLIQUE_ELEMENTS;
       when REMETTRE                    => MOVES.DEPLACE_ELEMENTS( NO_WINDOW, NO_WINDOW, (0, 0), (0, 0), A_L_ORIGINE => TRUE );  --| LOT 5H
```

`src/finder/finder_code.adb`, ligne 349 après le lot 5g. **Ancre :** `LISTS : function FENETRE_FEUILLE ( W :WINDOW ) return WINDOW;`

Bloc à remplacer :
```ada
  function  FENETRE_FEUILLE   ( W :WINDOW )                                     return WINDOW;  --| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W
```
Bloc à insérer :
```ada
  function  FENETRE_FEUILLE   ( W :WINDOW )                                     return WINDOW;  --| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W
  function  LISTE_DU_DOSSIER  ( FOLD :FOLDER; SAUF :WINDOW := NO_WINDOW )       return FLIST;  --| LOT 5H : LA LISTE DE LA FENETRE OUVERTE SUR FOLD
```

`src/finder/finder_code.adb`, ligne 821 après le lot 5g. **Ancre :** `MOVES : procedure DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT );`

Bloc à remplacer :
```ada
  procedure DEPLACE_ELEMENTS            ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT );
```
Bloc à insérer :
```ada
  procedure DEPLACE_ELEMENTS            ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT;  --| LOT 5H : A_L_ORIGINE, REMETTRE (PUT AWAY) LES
                                                    A_L_ORIGINE :BOOLEAN := FALSE );  --| ELEMENTS SELECTIONNES DANS LEUR DOSSIER D'ORIGINE
  procedure SUIT_CORBEILLE;                                  --| LOT 5H : L'ICONE DE LA CORBEILLE, VIDE OU PLEINE
```

`src/finder/finder_code-lists.adb`, ligne 378 après le lot 5g. **Ancre :** `DO_SELECT : la fin du if ... DUPLIQUER ... end if;`

Bloc à remplacer :
```ada
    end if;
```
Bloc à insérer :
```ada
    end if;
    if THE_ELEMENT.LST = TRASH_LIST                          --| LOT 5H : REMETTRE (PUT AWAY), POUR UN ELEMENT POSE SUR
       or else ( THE_ELEMENT.LST = DESKTOP_LIST and then FI.FLAGS( ON_DESK )  --| LE BUREAU OU JETE A LA CORBEILLE
                 and then FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID ) then
      MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( REMETTRE ) );
    end if;
```

`src/finder/finder_code-lists.adb`, ligne 728 après le lot 5g. **Ancre :** `end REATTACHE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          function                      LISTE_DU_DOSSIER    ( FOLD :FOLDER; SAUF :WINDOW := NO_WINDOW )
          return FLIST                                       --| LOT 5G (DANS RELIT_FENETRES), PUBLIQUE AU LOT 5H : LA
is                                                           --| LISTE DE LA FENETRE OUVERTE SUR FOLD, HORS DE LA
  function DANS ( L :FLIST ) return FLIST is                 --| FENETRE SAUF ET DE SES FILLES ; null SI LE BUREAU NE
    R               : FLIST;                                 --| MONTRE PAS CE DOSSIER
  begin
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null
         and then L.all.all.T( N ).INFO.WIN /= SAUF then
        if LIST_OF( L.all.all.T( N ).INFO.WIN ).all.all.E.FOLD = FOLD then
          return LIST_OF( L.all.all.T( N ).INFO.WIN );
        end if;
        R := DANS( LIST_OF( L.all.all.T( N ).INFO.WIN ) );
        if R /= null then
          return R;
        end if;
      end if;
    end loop;
    return null;
  end DANS;
begin
  return DANS( DESKTOP_LIST );
end       LISTE_DU_DOSSIER;




```

`src/finder/finder_code-lists.adb`, lignes 913–934 après le lot 5g. **Ancre :** `RELIT_FENETRES : function LISTE_DU_DOSSIER ( FOLD :FOLDER; SAUF :WINDOW ) return FLIST is ... end LISTE_DU_DOSSIER; et la ligne vide`

Bloc à supprimer :
```ada
  function LISTE_DU_DOSSIER ( FOLD :FOLDER; SAUF :WINDOW ) return FLIST is  --| LOT 5G : LA LISTE DE LA FENETRE OUVERTE SUR FOLD,
    function DANS ( L :FLIST ) return FLIST is               --| HORS DE LA FENETRE SAUF ET DE SES FILLES ; null SI
      R             : FLIST;                                 --| LE BUREAU NE MONTRE PAS CE DOSSIER
    begin
      for N in L.all.all.T'RANGE loop
        if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null
           and then L.all.all.T( N ).INFO.WIN /= SAUF then
          if LIST_OF( L.all.all.T( N ).INFO.WIN ).all.all.E.FOLD = FOLD then
            return LIST_OF( L.all.all.T( N ).INFO.WIN );
          end if;
          R := DANS( LIST_OF( L.all.all.T( N ).INFO.WIN ) );
          if R /= null then
            return R;
          end if;
        end if;
      end loop;
      return null;
    end DANS;
  begin
    return DANS( DESKTOP_LIST );
  end LISTE_DU_DOSSIER;

```

`src/finder/finder_code-moves.adb`, ligne 65 après le lot 5g. **Ancre :** `procedure DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )`

Bloc à remplacer :
```ada
procedure                     DEPLACE_ELEMENTS    ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )  --| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
```
Bloc à insérer :
```ada
procedure                     DEPLACE_ELEMENTS    ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT;  --| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
                                                              A_L_ORIGINE :BOOLEAN := FALSE )  --| LOT 5H : A_L_ORIGINE, REMETTRE EN PLACE (PUT AWAY)
```

`src/finder/finder_code-moves.adb`, ligne 231 après le lot 5g. **Ancre :** `TRANSFERE_UN : OUVERT : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
    OUVERT                              : BOOLEAN                     := FALSE;  --| LOT 5G : UN DOSSIER OUVERT QUI GARDE SA FENETRE
```
Bloc à insérer :
```ada
    OUVERT                              : BOOLEAN                     := FALSE;  --| LOT 5G : UN DOSSIER OUVERT QUI GARDE SA FENETRE

    function VERS_LA_CORBEILLE return BOOLEAN is             --| LOT 5H : VERS EST LA CORBEILLE DE SON VOLUME
    begin
      return VERS = CORBEILLE_DE( PARVOL( VERS ) );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => return FALSE;
    end VERS_LA_CORBEILLE;

```

`src/finder/finder_code-moves.adb`, lignes 306–307 après le lot 5g. **Ancre :** `TRANSFERE_UN : if AU_BUREAU then`

Bloc à remplacer :
```ada
    if AU_BUREAU then                                        --| LE DOSSIER D'ORIGINE (POUR LE RANGER PLUS TARD, COMME LE
      begin                                                  --| "PUT AWAY" DU FINDER)
```
Bloc à insérer :
```ada
    if ( AU_BUREAU or else VERS_LA_CORBEILLE )               --| LE DOSSIER D'ORIGINE, POUR LE REMETTRE EN PLACE (LE
       and then LS /= TRASH_LIST                             --| "PUT AWAY" DU FINDER) ; LOT 5H : AUSSI A LA CORBEILLE.
       and then not ( LS = DESKTOP_LIST and then LS.all.all.T( NELT ).INFO.FLAGS( ON_DESK ) ) then  --| UN ELEMENT DEJA POSE OU JETE GARDE LE SIEN
      begin
```

`src/finder/finder_code-moves.adb`, ligne 372 après le lot 5g. **Ancre :** `end TRANSFERE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  function DOSSIER_D_ID ( VOL :VOLUME; ID :FOL_ID ) return FOLDER is  --| LOT 5H : LE DOSSIER D'IDENTIFICATEUR ID SUR VOL, CHERCHE
    RACINE          : constant FOLDER   := ROOT_FOLDER( VOL );  --| DANS L'ARBRE (FILES N'A PAS D'ACCES PAR IDENTIFICATEUR),
                                                             --| HORS DE LA CORBEILLE ; LA RACINE S'IL N'EXISTE PLUS
    function CHERCHE ( F :FOLDER; PROFONDEUR :NATURAL ) return FOLDER is
      I             : POSITIVE          := 1;
      CI  : CATINFO;
      R             : FOLDER;
    begin
      loop
        begin
          CI := GET_CAT_INFO( ":", F, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL /= 2 then  --| PAS DANS LA CORBEILLE
          declare
            SOUS    : constant FOLDER   := ACCESS_FOLDER( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), F );
          begin
            if CI.IFOL = ID then
              return SOUS;
            end if;
            if PROFONDEUR < 32 then
              R := CHERCHE( SOUS, PROFONDEUR + 1 );
              if R /= NO_FOLDER then
                return R;
              end if;
            end if;
          end;
        end if;
        I := I + 1;
      end loop;
      return NO_FOLDER;
    end CHERCHE;

  begin
    if ID > 2 then                                           --| 1 : LA RACINE ; 2 : LA CORBEILLE ; 0 : INCONNU
      declare
        R : constant FOLDER   := CHERCHE( RACINE, 0 );
      begin
        if R /= NO_FOLDER then
          return R;
        end if;
      end;
    end if;
    return RACINE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => return RACINE;
  end DOSSIER_D_ID;

```

`src/finder/finder_code-moves.adb`, ligne 378 après le lot 5g. **Ancre :** `le corps de DEPLACE_ELEMENTS : if CIBLE.LST /= null then`

Bloc à remplacer :
```ada
  if CIBLE.LST /= null then                                  --| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
```
Bloc à insérer :
```ada
  if A_L_ORIGINE then                                        --| LOT 5H : REMETTRE EN PLACE (PUT AWAY). CHAQUE ELEMENT
    for NELT in LS.all.all.T'RANGE loop                      --| SELECTIONNE, POSE SUR LE BUREAU OU JETE A LA CORBEILLE,
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )         --| RETOURNE DANS SON DOSSIER D'ORIGINE (AWAY_FROM), OU A
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )  --| LA RACINE S'IL N'EXISTE PLUS ; DANS LA FENETRE DE CE
         and then ( LS = TRASH_LIST                          --| DOSSIER SI ELLE EST OUVERTE. COMME UN DEPOT : NOM PRIS
                    or else ( LS = DESKTOP_LIST and then LS.all.all.T( NELT ).INFO.FLAGS( ON_DESK )  --| (REMPLACER ?), DOSSIER OUVERT, PARTIE RESSOURCES
                              and then not EST_VOLUME( (LS, NELT) )
                              and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID ) ) then
        begin
          declare
            DE                : constant FOLDER   := DOSSIER_DE( (LS, NELT) );
            VERS    : constant FOLDER   := DOSSIER_D_ID( PARVOL( DE ), LS.all.all.T( NELT ).INFO.AWAY_FROM );
            LV                : constant FLIST    := LISTE_DU_DOSSIER( VERS );
          begin
            TRANSFERE_UN( NELT, VERS, LV, FALSE, FALSE );
            RECADRE( LV );
          end;
        exception
          when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;  --| SON VOLUME OU SON DOSSIER EST ILLISIBLE
        end;
      end if;
    end loop;

  elsif CIBLE.LST /= null then                               --| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
```


## 5h.3 Le presse-papiers

**`TAILLE`.** Les deux avertissements de GNAT (« read but never assigned ») étaient de vrais défauts. Le Pascal lisait la taille du presse-papiers par `GET_SCRAP`, resté en commentaire, faute de Scrap Manager. Deux conséquences :
- `POSITIONNE_LE_MENU_EDITION` activait « Coller » au hasard ;
- `MAJ_CLIP` donnait cette valeur comme longueur au texte de la fenêtre Presse-papiers.

Le TEScrap tient lieu de presse-papiers (`TE_GET_SCRAP_LENGTH`, `TE_SCRAP_HDL`). Dans la fenêtre, son texte est copié dans la poignée de l'éditeur, puis `TE_SET_TEXT` refait la longueur, la sélection et les lignes. La fenêtre portait aussi le titre de la Corbeille, et laissait une trace `put_line` dans la console.

**Deux défauts de TextEdit, trouvés en chemin.**
- `TE_INSERT` d'une chaîne vide levait `CONSTRAINT_ERROR` (`LINSERT : POSITIVE`). C'est corrigé : rien à insérer, comme `TEInsert`.
- `TE_INSERT` sur un éditeur neuf échoue dans le recalcul des lignes (`RECALCUL_TEXTE_CONTRAINT` : `RECAL_BACK - DELTAL` négatif). Il est contourné ici par `TE_SET_TEXT`, et reste pour la revue de `TEXT_EDIT`.

`NOMS` (`MAJ_ACCESSOIRES`), l'autre avertissement, est un faux positif : seuls les éléments `1 .. NB`, déjà écrits, sont lus.

`src/finder/finder_code-edit_cmds.adb`, lignes 30–33 après le lot 5g. **Ancre :** `POSITIONNE_LE_MENU_EDITION : N : MEMORY.HDL := null;`

Bloc à remplacer :
```ada
    N     : MEMORY.HDL        := null;                       --| POUR LES DONNEES EVENTUELLES DU PRESSE PAPIER
    OFFSET, TAILLE  : NATURAL;                               --| TAILLE DU PRESSE PAPIER
  begin
--    GET_SCRAP ( N, "TEXT", TAILLE );                                                    --| VOIR SI LE PRESSE PAPIER N'EST PAS VIDE DE TEXTE
```
Bloc à insérer :
```ada
    TAILLE          : constant NATURAL  := NATURAL( TE_GET_SCRAP_LENGTH );  --| LOT 5H : LE PRESSE-PAPIERS EST LE TESCRAP (IL N'Y A
  begin                                                      --| PAS DE SCRAP MANAGER : GET_SCRAP ETAIT EN COMMENTAIRE,
                                                             --| ET TAILLE ETAIT LUE SANS VALEUR : COLLER ACTIF AU HASARD)
```

`src/finder/finder_code-edit_cmds.adb`, lignes 290–295 après le lot 5g. **Ancre :** `MAJ_CLIP : use WINDOWS, TOOL_UTILS; -- SCRAP;`

Bloc à remplacer :
```ada
  use WINDOWS, TOOL_UTILS; -- SCRAP;
  OFFSET, TAILLE    : NATURAL;
  H       : MEMORY.HDL        := null;
begin
--  GET_SCRAP ( H, ('T','E','X','T'), TAILLE );
  if TAILLE > 0 then
```
Bloc à insérer :
```ada
  use WINDOWS, TOOL_UTILS;
  TAILLE  : constant NATURAL  := NATURAL( TE_GET_SCRAP_LENGTH );  --| LOT 5H : LE TESCRAP TIENT LIEU DE PRESSE-PAPIERS (TAILLE
begin                                                        --| ETAIT LUE SANS VALEUR : LA FENETRE PRESSE-PAPIERS
  if TAILLE > 0 then                                         --| RECEVAIT UNE LONGUEUR DE TEXTE QUELCONQUE)
```

`src/finder/finder_code-edit_cmds.adb`, lignes 317–320 après le lot 5g. **Ancre :** `MAJ_CLIP : H := STRS.TO_HDL( EDITEUR.all.all.E.H_TEXT );`

Bloc à remplacer :
```ada
      H := STRS.TO_HDL( EDITEUR.all.all.E.H_TEXT );
--      GET_SCRAP ( H, ('T','E','X','T'), TAILLE );         --| MODIFIER LA POIGNEE TEXTE DU TEREC
      EDITEUR.all.all.E.TE_LENGTH := TAILLE;
      TE_CAL_TEXT ( EDITEUR );                               --| RECALCULER LES DEBUTS DE LIGNE
```
Bloc à insérer :
```ada
      declare                                                --| LOT 5H : LE TEXTE DU TESCRAP, COPIE DANS LA POIGNEE
        SCRAP       : constant STRING_HDL         := STRS.TO_HDL( TE_SCRAP_HDL );  --| DE L'EDITEUR (COMME L'AURAIT FAIT GET_SCRAP), PUIS
        TEXTE       : constant STRING   := STRING( SCRAP.all.all.T( 1 .. TAILLE ) );  --| TE_SET_TEXT (LONGUEUR, SELECTION, LIGNES). TE_INSERT
        H_TEXTE     : constant STRING_HDL         := EDITEUR.all.all.E.H_TEXT;  --| SUR UN EDITEUR NEUF ECHOUE DANS LE RECALCUL DES
      begin                                                  --| LIGNES (A VOIR A LA REVUE DE TEXT_EDIT)
        if STRS.GET_HANDLE_SIZE( H_TEXTE ) < TAILLE then
          STRS.SET_HANDLE_SIZE( H_TEXTE, TAILLE );
        end if;
        H_TEXTE.all.all.T( 1 .. TAILLE ) := STRS.TABLE_ELEMENTS( TEXTE );
        H_TEXTE.all.all.E := TAILLE;
        TE_SET_TEXT( H_TEXTE, EDITEUR );
      end;
```

`src/finder/finder_code-edit_cmds.adb`, ligne 412 après le lot 5g. **Ancre :** `TRAITE_CMD_MONTRE_PRESSE_PAPIER : put_line( "montre_press_papier" );`

Bloc à supprimer :
```ada
put_line( "montre_press_papier" );
```

`src/finder/finder_code-edit_cmds.adb`, ligne 426 après le lot 5g. **Ancre :** `FEN_CLIP := NEW_WINDOW ( RECTFEN_CLIP, TRASH_STR, PROC_ID=> DOCUMENT );`

Bloc à remplacer :
```ada
      FEN_CLIP := NEW_WINDOW ( RECTFEN_CLIP, TRASH_STR, PROC_ID=> DOCUMENT );
```
Bloc à insérer :
```ada
      FEN_CLIP := NEW_WINDOW ( RECTFEN_CLIP, "Presse-papiers", PROC_ID=> DOCUMENT );  --| LOT 5H : SON TITRE (C'ETAIT CELUI DE LA CORBEILLE)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1672 après le lot 5g. **Ancre :** `TE_INSERT : LINSERT : POSITIVE := TEXT'LENGTH;`

Bloc à remplacer :
```ada
    LINSERT                   : POSITIVE          := TEXT'LENGTH;  --| LONGUEUR INSEREE PAR L'OPERATION
```
Bloc à insérer :
```ada
    LINSERT                   : NATURAL := TEXT'LENGTH;      --| LONGUEUR INSEREE PAR L'OPERATION
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1677 après le lot 5g. **Ancre :** `TE_INSERT : begin, avant MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada
  begin
    if LINSERT = 0 then                                      --| LOT 5H : RIEN A INSERER (COMME TEINSERT) ; UN TEXTE VIDE
      return;                                                --| LEVAIT CONSTRAINT_ERROR (LINSERT ETAIT POSITIVE)
    end if;
```


## 5h.4 La position d'un dossier rangé dans un dossier fermé

Quand un dossier ouvert est rangé dans un dossier que le Bureau ne montre pas, ses fenêtres se ferment (lot 5g) après le déplacement. `EXEC_FERMETURE` notait alors la position de la fenêtre par l'élément d'origine, dans l'ancien dossier, et échouait (`NAME_ERROR`). Il cherche maintenant le dossier par lui-même : son nom (`GET_CAT_INFO` de son propre dossier) dans son nouveau parent (`"::"`). C'est vrai pour le Bureau comme pour un programme. Un dossier détruit n'a plus rien à noter.

`src/finder/finder_code.adb`, ligne 996 après le lot 5g. **Ancre :** `EXEC_FERMETURE : when IO_EXCEPTIONS.NAME_ERROR => null; (L'ORIGINE A ETE DEPLACEE)`

Bloc à remplacer :
```ada
            when IO_EXCEPTIONS.NAME_ERROR => null;           --| L'ORIGINE A ETE DEPLACEE (JETEE PAR EXEMPLE) : RIEN A NOTER
```
Bloc à insérer :
```ada
            when IO_EXCEPTIONS.NAME_ERROR =>                 --| LOT 5H : L'ORIGINE A ETE DEPLACEE (UN DOSSIER OUVERT
              if LDF.all.all.E.FOLD /= NO_FOLDER then        --| RANGE DANS UN DOSSIER FERME) : LE DOSSIER EST CHERCHE
                begin                                        --| PAR LUI-MEME, DANS SON NOUVEAU PARENT. DETRUIT (JETE
                  declare                                    --| PUIS VIDE), RIEN A NOTER
                    CI_ICI    : constant CATINFO  := GET_CAT_INFO( ":", LDF.all.all.E.FOLD );
                    PARENT    : constant FOLDER   := ACCESS_FOLDER( "::", LDF.all.all.E.FOLD );
                    NOM_ICI   : constant STRING   := CI_ICI.NAME.S( 1 .. NATURAL( CI_ICI.NAME.LEN ) );
                  begin
                    GET_F_INFO( ':' & NOM_ICI, PARENT, FI );
                    FI.WIN_PORT_RECT := R;
                    FI.SCROLL_POS    := DEFIL;
                    SET_F_INFO( ':' & NOM_ICI, PARENT, FI );
                  end;
                exception
                  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
                end;
              end if;
```


## 5h.5 Essais

- **`remettre`** :
  - Vide est posé sur le bureau et Partant jeté : la Corbeille devient pleine ;
  - Vide est remis en place, dans la fenêtre du volume ;
  - dans la fenêtre Corbeille, Partant est remis en place : la Corbeille redevient vide ;
  - un nouveau dossier est créé, son nom est copié, et le presse-papiers montre « Sans titre ».
- **`ferme`** : la fenêtre de Partant est déplacée, puis Partant, ouvert, est lâché sur Ancien, fermé. Rouvert, il reprend sa place.

**Régression** :
- les 40 scénarios : `arret`, `barres` et `refus` finissent sur le code 0, les autres restent vivants ;
- dans les consoles, aucune exception, sauf celles que Bonjour déclenche exprès (touche E) ;
- les douze sessions de `persistance2` à `persistance7` finissent sur le code 0 ;
- `essai_catalogue.sh` donne « BILAN 0 ECHEC(S) ».
