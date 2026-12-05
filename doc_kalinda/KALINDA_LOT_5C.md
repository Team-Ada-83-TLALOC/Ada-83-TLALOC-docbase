# KALINDA — Lot 5c : les accessoires de bureau dans la plume, et quelques fignolages

Base : lot 5b. Patch : `KALINDA_LOT_5C.patch` (`git diff -M lot5b lot5c`), 11 fichiers (+298 / −25 lignes), sans fichier nouveau.

Les numéros de ligne se rapportent à l'état après le lot 5b. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont seulement dans le patch : `scripts/essai_x11.sh` (scénario `accessoires`), `scripts/pose_appli.sh` (variable `KALINDA_DOSSIER`) et `doc/KALINDA_APPLICATIONS.md` (nouvelle section 7, « Les accessoires de bureau »).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5C.patch`.

## Objet

| | Lot 5b | Lot 5c |
|---|---|---|
| Menu plume | « Au sujet de KALINDA... », sans effet | « Au sujet de KALINDA... » montre une note dans tout programme ; suivent un trait et les **accessoires de bureau** |
| Accessoires de bureau | — | les applications du dossier **`Accessoires`** à la racine du volume de démarrage ; choisies dans n'importe quel programme, le Bureau les lance |
| Séparation `#` en fin de libellé de menu | ligne mal formée (erreur d'indice au comptage suivant) | ligne complète, comme les autres |
| Titre d'une fenêtre de derrière | tracé hors de la découpe en vigueur : il pouvait passer par-dessus une fenêtre de devant | tracé dans la découpe |
| Dupliquer | copie posée d'après le catalogue, (0,0) + 16 pour une icône jamais déplacée : par-dessus une autre icône | copie à 16 points de l'original, là où il est montré |
| Ranger une application qui tourne | sa partie données partait seule, l'icône restait : fichier coupé en deux | refusé, rien ne bouge |
| Horloge, Bonjour | fenêtres avec case de retaille (sans effet) | sans case de retaille |
| `pose_appli.sh` | à la racine seulement | `KALINDA_DOSSIER=Accessoires` pose dans ce dossier, créé s'il manque |

Sur le Macintosh, les accessoires de bureau étaient des pilotes (`DRVR`), que le menu pomme ouvrait dans l'application courante. Dans KALINDA, plusieurs programmes tournent déjà côte à côte : **un accessoire est une application ordinaire**, rangée dans un dossier convenu. Rien n'est à écrire de particulier pour en faire un ; l'Horloge en devient un simplement en étant posée dans `Accessoires`.

![Plume du Bureau, Horloge lancée, Au sujet de KALINDA dans l'Horloge, Bonjour qui tourne reste en place, deux accessoires, le dossier Accessoires](KALINDA_LOT_5C_accessoires.png)

La console du scénario `accessoires` :
```
SEGMENT_LOADER : Horloge LANCE, ZONE DE 128 KO                     (plume du Bureau)
SEGMENT_LOADER : Horloge TERMINE, NORMAL_EXIT, …                   (Fichier, Quitter)
SEGMENT_LOADER : Bonjour LANCE, ZONE DE 256 KO                     (double-clic)
SEGMENT_LOADER : Horloge LANCE, ZONE DE 128 KO                     (plume de Bonjour)
SEGMENT_LOADER : Horloge : Horloge DEJA LANCE, PASSE DEVANT        (plume de l'Horloge)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, …                   (clic dans sa fenêtre, avant de le ranger)
```

## 5c.1 Les globales

La liste des accessoires est commune à tous les programmes : le Bureau l'écrit, les menus la lisent. `ACCESSOIRE_DEMANDE` porte le choix fait dans un programme jusqu'au Bureau.

`src/hide/globales.ads`, ligne 38 après le lot 5b. **Ancre :** `VERSION_PROGRAMMES : NATURAL := 0; (le bloc s'insère dans la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  NB_ACCESSOIRES_MAX                    : constant          := 12;  --| LES ACCESSOIRES DE BUREAU (LOT 5C) : LES APPLICATIONS
  type LISTE_ACCESSOIRES                is array( 1 .. NB_ACCESSOIRES_MAX ) of TYPES.FILNAM;  --| DU DOSSIER "Accessoires" DU VOLUME DE DEMARRAGE,
  ACCESSOIRES                           : LISTE_ACCESSOIRES;
  NB_ACCESSOIRES                        : NATURAL           := 0;  --| RELEVEES PAR LE BUREAU ET MONTREES PAR LE MENU
  DOSSIER_ACCESSOIRES                   : FILES.FOLDER      := FILES.NO_FOLDER;  --| PLUME ; LE CHOIX D'UN ACCESSOIRE, DANS N'IMPORTE
  VERSION_ACCESSOIRES                   : NATURAL           := 0;  --| QUEL PROGRAMME, EST NOTE DANS ACCESSOIRE_DEMANDE,
  ACCESSOIRE_DEMANDE                    : NATURAL           := 0;  --| ET LE BUREAU LE LANCE

```


## 5c.2 Le menu plume

Le menu plume (`MENU_SYSTEM`) est partagé par toutes les barres, comme le menu des programmes. Il est donc refait de la même manière : un menu neuf en zone système, quand la version des accessoires a changé ; chaque barre prend le nouveau à son prochain tracé, en remplaçant sa deuxième position.

`src/impl_sys/kalinda-menus-impl.adb`, ligne 102 après le lot 5b. **Ancre :** `procedure RECONSTRUIT_MENU_PROGS;`

Bloc à remplacer :
```ada
  procedure RECONSTRUIT_MENU_PROGS;                          --| LOT 5A : LE MENU DES PROGRAMMES, REFAIT DEPUIS LA TABLE
```
Bloc à insérer :
```ada
  procedure RECONSTRUIT_MENU_PROGS;                          --| LOT 5A : LE MENU DES PROGRAMMES, REFAIT DEPUIS LA TABLE
  procedure RECONSTRUIT_MENU_PLUME;                          --| LOT 5C : LE MENU PLUME ET SES ACCESSOIRES
  procedure AU_SUJET_DE_KALINDA;                             --| LOT 5C : SON PREMIER ITEM, DANS TOUT PROGRAMME
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 125 après le lot 5b. **Ancre :** `VERSION_VUE : NATURAL := 0;`

Bloc à remplacer :
```ada
  VERSION_VUE                           : NATURAL           := 0;  --| GLOBALES.VERSION_PROGRAMMES A LA DERNIERE RECONSTRUCTION
```
Bloc à insérer :
```ada
  VERSION_VUE                           : NATURAL           := 0;  --| GLOBALES.VERSION_PROGRAMMES A LA DERNIERE RECONSTRUCTION
  ACCESSOIRES_VUS                       : NATURAL                     := 0;  --| GLOBALES.VERSION_ACCESSOIRES, DE MEME (LOT 5C)
```


Dans `TRACE_BARRE`, l'échange des menus partagés :

`src/impl_sys/kalinda-menus-impl.adb`, ligne 617 après le lot 5b. **Ancre :** `INSERT_MENU( MENU_PROGS, 1 );`

Bloc à remplacer :
```ada
      INSERT_MENU( MENU_PROGS, 1 );                          --| REINSERER LE MENU PROGRAMME MODIFE
```
Bloc à insérer :
```ada
      INSERT_MENU( MENU_PROGS, 1 );                          --| REINSERER LE MENU PROGRAMME MODIFE
      DELETE_MENU( 2 );                                      --| DE MEME LE MENU PLUME, QUI CHANGE AVEC LES
      if MBH.LAST_MENU >= 2 then                             --| ACCESSOIRES (LOT 5C) : TOUJOURS EN SECONDE PLACE
        INSERT_MENU( MENU_SYSTEM, 2 );
      else
        INSERT_MENU( MENU_SYSTEM, THE_END );
      end if;
```


Dans `DRAW_MENU_BAR` :

`src/impl_sys/kalinda-menus-impl.adb`, ligne 652 après le lot 5b. **Ancre :** `end if;`

Bloc à remplacer :
```ada
    end if;
```
Bloc à insérer :
```ada
    end if;
    if GLOBALES.VERSION_ACCESSOIRES /= ACCESSOIRES_VUS then  --| LES ACCESSOIRES ONT CHANGE (LOT 5C)
      ACCESSOIRES_VUS := GLOBALES.VERSION_ACCESSOIRES;
      RECONSTRUIT_MENU_PLUME;
    end if;
```


Les deux procédures nouvelles, après `RECONSTRUIT_MENU_PROGS`. Un nom d'accessoire qui contient un caractère de commande des menus donnerait un libellé mal lu : il est remplacé par une ligne « ? » inactive, pour garder la numérotation. « Au sujet de KALINDA... » est une note (alerte −1) tracée dans le programme qui a choisi l'item : le nombre d'applications ouvertes (le Bureau n'en est pas une) et la mémoire libre de la zone origine.

`src/impl_sys/kalinda-menus-impl.adb`, ligne 815 après le lot 5b. **Ancre :** `end RECONSTRUIT_MENU_PROGS; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--|---------------------------------------------------------------------------------------------------------------------

          procedure                     RECONSTRUIT_MENU_PLUME  --| LOT 5C. "Au sujet de KALINDA..." PUIS, S'IL Y EN
  is                                    ----------------------  --| A, UN TRAIT ET LES ACCESSOIRES DE BUREAU. COMME LE
                                                             --| MENU DES PROGRAMMES : UN MENU NEUF EN ZONE SYSTEME,
  ANCIEN                                : MENU                        := MENU_SYSTEM;  --| QUE CHAQUE BARRE PREND A SON PROCHAIN TRACE
  Z                                     : constant MEMORY.ZONE        := MEMORY.GET_ZONE;  --| (PROG_MENU_VERSION). UN NOM QUI CONTIENT UN
  NOM                                   : STRING( 1 .. 63 );  --| CARACTERE DE COMMANDE DES MENUS (; / ( # ^ ! <)
  L                                     : NATURAL;           --| EST REMPLACE PAR UN ITEM INACTIF, POUR GARDER
  BON                                   : BOOLEAN;           --| LA NUMEROTATION
begin
  MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
  MENU_SYSTEM := NEW_MENU( GENRE_MENU_OBLIGE'POS( SYSTEM_MENU ), SYSTEM_STR );
  APPEND_MENU( MENU_SYSTEM, SYSTEM_MENU_STR );
  if GLOBALES.NB_ACCESSOIRES > 0 then
    APPEND_MENU( MENU_SYSTEM, "#" );
    for I in 1 .. GLOBALES.NB_ACCESSOIRES loop
      L := NATURAL( GLOBALES.ACCESSOIRES( I ).LEN );
      NOM( 1 .. L ) := GLOBALES.ACCESSOIRES( I ).S( 1 .. L );
      BON := L > 0;
      for K in 1 .. L loop
        case NOM( K ) is
          when ';' | '/' | '(' | '#' | '^' | '!' | '<' => BON := FALSE;
          when others => null;
        end case;
      end loop;
      if BON then
        APPEND_MENU( MENU_SYSTEM, NOM( 1 .. L ) );
      else
        APPEND_MENU( MENU_SYSTEM, "?(" );
      end if;
    end loop;
  end if;
  MEMORY.SET_ZONE( Z );
  DISPOSE_MENU( ANCIEN );
  PROG_MENU_VERSION := PROG_MENU_VERSION + 1;

end       RECONSTRUIT_MENU_PLUME;


--|---------------------------------------------------------------------------------------------------------------------

          procedure                     AU_SUJET_DE_KALINDA  --| LOT 5C. UNE NOTE, DANS LE PROGRAMME QUI A CHOISI
  is                                    -------------------  --| L'ITEM : LES PROGRAMMES OUVERTS, LA MEMOIRE LIBRE
                                                             --| DE LA ZONE ORIGINE
  OUVERTS                               : NATURAL                     := 0;
  INUTILE                               : DIALOGS.ITEM_ID;

  function IMAGE ( N :NATURAL ) return STRING is
    I                                   : constant STRING             := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;

begin
  for I in GLOBALES.PROGRAMMES'RANGE loop
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
      OUVERTS := OUVERTS + 1;
    end if;
  end loop;
  DIALOGS.PARAM_TEXT( "KALINDA, syst" & E_GRAVE & "me " & E_AIGU & "crit en Ada 83 " & A_GRAVE & " la mani" & E_GRAVE & "re du Macintosh Plus. "
                      & "Applications ouvertes : " & IMAGE( OUVERTS ) & ". M" & E_AIGU & "moire libre : "
                      & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM( MEMORY.ORIG_ZONE ), 1024 ) ) ) & " Ko." );
  INUTILE := DIALOGS.NOTE_ALERT( -1 );

end       AU_SUJET_DE_KALINDA;


```


Dans `MENU_SELECT`, la plume est traitée comme le menu des programmes : le choix est fait ici et l'appelant reçoit `(0, 0)`. Un accessoire choisi est seulement noté ; le Bureau, qui tourne derrière, le lance à son prochain événement (nul au besoin).

`src/impl_sys/kalinda-menus-impl.adb`, ligne 990 après le lot 5b. **Ancre :** `end if;`

Bloc à remplacer :
```ada
    end if;
```
Bloc à insérer :
```ada
    end if;
    if  IMT = 2  then                                        --| LE MENU PLUME AUSSI (LOT 5C) : AU SUJET DE KALINDA,
      HILITE_MENU( 0 );                                      --| OU UN ACCESSOIRE, QUE LE BUREAU LANCERA
      if  NOLI = 1  then
        AU_SUJET_DE_KALINDA;
      elsif  NOLI >= 3  and then  NATURAL( NOLI ) - 2 <= GLOBALES.NB_ACCESSOIRES  then
        GLOBALES.ACCESSOIRE_DEMANDE := NATURAL( NOLI ) - 2;
      end if;
      IMT := 0;
    end if;
```


### La séparation en fin de libellé

`APPEND_MENU( M, "#" )` ajoutait une séparation sans ses quatre octets d'indicateurs (icône, équivalent, marque, style). La table du menu était alors mal formée, et `COUNT_M_ITEM` sortait des bornes à l'ajout suivant. Le cas ne s'était pas présenté, car le Bureau met toujours une ligne après ses traits (`"#;"`). Désormais la séparation est une ligne complète, que le libellé s'arrête sur elle ou non.

`src/impl_sys/kalinda-menus-impl.adb`, lignes 450–455 après le lot 5b. **Ancre :** `if IC >= DATA'LAST then`

Bloc à remplacer :
```ada
                if  IC >= DATA'LAST  then
                  ME.all.all.T( IITEMLEN ) := CHAR'VAL( ITEMLENGTH );
                  IITEMLEN   := I_INSERTION;
                  ITEMLENGTH := 0;
                  exit PROCESS_CAR;
                end if;
```
Bloc à insérer :
```ada
                exit PROCESS_CAR when IC > DATA'LAST;        --| FIN DU LIBELLE : LA SEPARATION EST LA DERNIERE
                                                             --| LIGNE, ET A SES INDICATEURS COMME LES AUTRES (LOT 5C)
```


## 5c.3 Le Bureau relève le dossier Accessoires

`MAJ_ACCESSOIRES` cherche le dossier `Accessoires` à la racine du volume de démarrage et en lit les applications, par ordre alphabétique (douze au plus). Si la liste a changé, il met à jour les globales et retrace la barre (`DRAW_MENU_BAR` refait alors la plume). Le relevé se fait après le montage du volume, et après chaque clic, chaque touche ou retour au premier plan du Bureau : ce sont les seuls moments où le contenu du dossier peut changer.

`src/finder/finder_code.adb`, ligne 1854 après le lot 5b. **Ancre :** `end LANCE_APPLICATION; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure MAJ_ACCESSOIRES is                               --| LOT 5C : LES APPLICATIONS DU DOSSIER "Accessoires"
    RACINE                              : FOLDER;            --| A LA RACINE DU VOLUME DE DEMARRAGE SONT LES
    DOSSIER                             : FOLDER                      := NO_FOLDER;  --| ACCESSOIRES DE BUREAU, MONTRES PAR ORDRE ALPHA-
    NOMS                                : GLOBALES.LISTE_ACCESSOIRES;  --| BETIQUE AU MENU PLUME DE TOUS LES PROGRAMMES ; SI
    NB                                  : NATURAL                     := 0;  --| LA LISTE A CHANGE, LES GLOBALES SONT MISES A JOUR
    I                                   : POSITIVE                    := 1;  --| ET LA BARRE RETRACEE (LE MENU EST REFAIT PAR
    CI                                  : CATINFO;           --| DRAW_MENU_BAR)
    CHANGE                              : BOOLEAN;

    function NOM_DE ( N :FILNAM ) return STRING is
    begin
      return N.S( 1 .. NATURAL( N.LEN ) );
    end NOM_DE;

  begin
    if BOOT_VOL = NO_VOLUME or else GET_VOL_INFO( BOOT_VOL ).FLAGS( IS_OFFLINE ) then
      return;
    end if;
    RACINE := ROOT_FOLDER( BOOT_VOL );
    loop                                                     --| LE DOSSIER, S'IL EXISTE
      begin
        CI := GET_CAT_INFO( ":", RACINE, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      if CI.ELTTYPE = FOLDER_ELT and then NOM_DE( CI.NAME ) = "Accessoires" then
        DOSSIER := ACCESS_FOLDER( ":Accessoires", RACINE );
        exit;
      end if;
      I := I + 1;
    end loop;

    if DOSSIER /= NO_FOLDER then                             --| SES APPLICATIONS (NI SOUS-DOSSIERS, NI PARTIES
      I := 1;                                                --| RESSOURCES)
      loop
        begin
          CI := GET_CAT_INFO( ":", DOSSIER, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FILE_ELT and then CI.NAME.LEN > 0 and then CI.NAME.S( 1 ) /= '#' then
          declare
            FI                          : FINFO;
            J                           : NATURAL;
          begin
            GET_F_INFO( ":" & NOM_DE( CI.NAME ), DOSSIER, FI );
            if FI.FILETYPE = "APPL" and NB < NOMS'LAST then  --| INSERTION A SA PLACE ALPHABETIQUE
              J := NB;
              while J > 0 and then NOM_DE( NOMS( J ) ) > NOM_DE( CI.NAME ) loop
                NOMS( J + 1 ) := NOMS( J );
                J := J - 1;
              end loop;
              NOMS( J + 1 ) := CI.NAME;
              NB := NB + 1;
            end if;
          end;
        end if;
        I := I + 1;
      end loop;
    end if;

    CHANGE := NB /= GLOBALES.NB_ACCESSOIRES;
    for K in 1 .. NB loop
      exit when CHANGE;
      CHANGE := NOM_DE( NOMS( K ) ) /= NOM_DE( GLOBALES.ACCESSOIRES( K ) );
    end loop;
    GLOBALES.DOSSIER_ACCESSOIRES := DOSSIER;                 --| (LE DOSSIER PEUT AVOIR ETE RECREE)
    if CHANGE then
      GLOBALES.ACCESSOIRES( 1 .. NB ) := NOMS( 1 .. NB );
      GLOBALES.NB_ACCESSOIRES := NB;
      GLOBALES.VERSION_ACCESSOIRES := GLOBALES.VERSION_ACCESSOIRES + 1;
      DRAW_MENU_BAR;
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;  --| VOLUME ILLISIBLE : LISTE INCHANGEE
  end MAJ_ACCESSOIRES;


```


Dans la boucle du Bureau, après le traitement de l'événement :

`src/finder/finder_code.adb`, ligne 2128 après le lot 5b. **Ancre :** `end case;`

Bloc à remplacer :
```ada
      end case;
```
Bloc à insérer :
```ada
      end case;
      case EVT.WHAT is                                       --| LES ACCESSOIRES, APRES CE QUI A PU CHANGER LE
        when MOUSE_DOWN | KEY_DOWN | AUTO_KEY | DISK_EVENT | EN_AVANT_PLAN =>  --| DOSSIER Accessoires (LOT 5C)
          MAJ_ACCESSOIRES;
        when others =>
          null;
      end case;
      if GLOBALES.ACCESSOIRE_DEMANDE /= 0 and not LANCEMENT_DEMANDE then  --| UN ACCESSOIRE CHOISI AU MENU PLUME, DANS
        if GLOBALES.ACCESSOIRE_DEMANDE <= GLOBALES.NB_ACCESSOIRES then  --| N'IMPORTE QUEL PROGRAMME : LE LANCER COMME
          NOM_A_LANCER      := GLOBALES.ACCESSOIRES( GLOBALES.ACCESSOIRE_DEMANDE );  --| UNE APPLICATION OUVERTE (S'IL TOURNE DEJA,
          DOSSIER_A_LANCER  := GLOBALES.DOSSIER_ACCESSOIRES;  --| LAUNCH LE MET AU PREMIER PLAN)
          NB_DOCUMENTS      := 0;
          LANCEMENT_DEMANDE := TRUE;
        end if;
        GLOBALES.ACCESSOIRE_DEMANDE := 0;
      end if;
```


## 5c.4 Fignolages

### Le titre d'une fenêtre de derrière

Le WDEF trace le titre avec une découpe réduite à la zone du titre, **à la place** de la découpe en vigueur. Quand le gestionnaire de fenêtres retrace une fenêtre de derrière (après la fermeture d'une fenêtre, par `PAINT_BEHIND`), la découpe ne couvre que la partie découverte. Le titre, lui, était tracé en entier, y compris sur les fenêtres de devant. Il l'est maintenant dans l'intersection des deux découpes.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 334 après le lot 5b. **Ancre :** `RECT_RGN ( RG_TITRE, RECTTITRESTRICT );`

Bloc à remplacer :
```ada
                  RECT_RGN    ( RG_TITRE, RECTTITRESTRICT );  --| FAIRE UNE REGION DE TITRE
```
Bloc à insérer :
```ada
                  RECT_RGN    ( RG_TITRE, RECTTITRESTRICT );  --| FAIRE UNE REGION DE TITRE
                  SECT_RGN    ( RG_TITRE, SAVE_CLIP, RG_TITRE );  --| DANS LA DECOUPE EN VIGUEUR : UNE FENETRE DE
                                                             --| DEVANT N'EST PAS RECOUVERTE PAR LE TITRE (LOT 5C)
```


### Dupliquer

Une icône jamais déplacée a le lieu (0,0) au catalogue : c'est la liste qui lui choisit une place à l'ouverture du dossier. La copie partait de ce (0,0). Elle part désormais du lieu montré, comme sur le Macintosh : 16 points en bas à droite de l'original.

`src/finder/finder_code-moves.adb`, ligne 481 après le lot 5b. **Ancre :** `FI.ICON_LOCUS := FI.ICON_LOCUS + DECALAGE;`

Bloc à remplacer :
```ada
            FI.ICON_LOCUS := FI.ICON_LOCUS + DECALAGE;
```
Bloc à insérer :
```ada
            FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + DECALAGE;  --| LA OU L'ORIGINAL EST MONTRE (LE CATALOGUE
                                                             --| A (0,0) POUR UNE ICONE NON PLACEE) (LOT 5C)
```


### Ranger une application qui tourne

La partie ressources d'une application qui tourne est ouverte, et `FILES` refuse de déplacer un fichier ouvert (`USE_ERROR`). Le Bureau déplaçait d'abord la partie données, puis la partie ressources. Le refus de la seconde laissait l'application coupée en deux, son icône restant affichée là où elle n'était plus. Désormais, la partie ressources passe la première : si elle est refusée, rien n'a bougé et l'icône reste à sa place, comme pour tout refus. Si c'est la partie données qui est refusée ensuite, la partie ressources revient.

`src/finder/finder_code-moves.adb`, ligne 232 après le lot 5b. **Ancre :** `NOUVEL : FELT_REF;`

Bloc à remplacer :
```ada
    NOUVEL          : FELT_REF;
```
Bloc à insérer :
```ada
    NOUVEL          : FELT_REF;
    RESSOURCES_PARTIES                  : BOOLEAN                     := FALSE;  --| "#NOM" DEJA DEPLACEE (LOT 5C)
```

`src/finder/finder_code-moves.adb`, lignes 267–274 après le lot 5b. **Ancre :** `CAT_MOVE( ":" & NOM, DE, VERS );`

Bloc à remplacer :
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
Bloc à insérer :
```ada
        if LS.all.all.T( NELT ).INFO.ELTYP = FILE_ELT then   --| LE DEPLACEMENT SUR LE DISQUE D'ABORD : CELUI DE
          begin                                              --| SA PARTIE RESSOURCES "#NOM" S'IL EN A UNE (LOT 4C),
            CAT_MOVE( ":#" & NOM, DE, VERS );                --| EN PREMIER (LOT 5C) : OUVERTE PAR UNE APPLICATION
            RESSOURCES_PARTIES := TRUE;
          exception                                          --| QUI TOURNE, ELLE EST REFUSEE (USE_ERROR) ET RIEN
            when IO_EXCEPTIONS.NAME_ERROR => null;           --| N'A BOUGE ; AVANT, LA PARTIE DONNEES PARTAIT SEULE
          end;
        end if;
        begin                                                --| PUIS LE FICHIER LUI-MEME ; S'IL EST REFUSE, SA
          CAT_MOVE( ":" & NOM, DE, VERS );                   --| PARTIE RESSOURCES REVIENT
        exception
          when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>
            if RESSOURCES_PARTIES then
              CAT_MOVE( ":#" & NOM, VERS, DE );
            end if;
            raise;
        end;
```


### Horloge et Bonjour

Leurs fenêtres n'ont plus de case de retaille, dont elles ne faisaient rien. Une fenêtre `DOCUMENT` trace avec son cadre les séparations des barres de défilement. L'Horloge les recouvrait en se retraçant, mais pas pendant l'alerte « Au sujet de KALINDA... », qui les laissait voir.

`src/appli/horloge.adb`, ligne 12 après le lot 5b. **Ancre :** `-- DE SECONDE AU PLUS, SANS TENIR LE JETON ; ELLE SE TERMINE SUR LA DEMANDE DE FIN DU BURE`

Bloc à remplacer :
```ada
--        DE SECONDE AU PLUS, SANS TENIR LE JETON ; ELLE SE TERMINE SUR LA DEMANDE DE FIN DU BUREAU (STOP_EVENT, ETEINDRE).
```
Bloc à insérer :
```ada
--        DE SECONDE AU PLUS, SANS TENIR LE JETON ; ELLE SE TERMINE SUR LA DEMANDE DE FIN DU BUREAU (STOP_EVENT, ETEINDRE).
--
--        LOT 5C : RANGEE DANS LE DOSSIER Accessoires, ELLE EST UN ACCESSOIRE DE BUREAU (MENU PLUME). SA FENETRE N'A PAS
--        DE CASE DE RETAILLE.
```

`src/appli/horloge.adb`, ligne 72 après le lot 5b. **Ancre :** `W := NEW_WINDOW( CADRE, "Horloge" );`

Bloc à remplacer :
```ada
  W := NEW_WINDOW( CADRE, "Horloge" );
```
Bloc à insérer :
```ada
  W := NEW_WINDOW( CADRE, "Horloge", PROC_ID => DOCUMENT_NO_GROW );  --| SANS CASE DE RETAILLE (LOT 5C)
```

`src/appli/bonjour.adb`, ligne 154 après le lot 5b. **Ancre :** `W := NEW_WINDOW( CADRE, "Bonjour" );`

Bloc à remplacer :
```ada
  W := NEW_WINDOW( CADRE, "Bonjour" );
```
Bloc à insérer :
```ada
  W := NEW_WINDOW( CADRE, "Bonjour", PROC_ID => DOCUMENT_NO_GROW );  --| SANS CASE DE RETAILLE (LOT 5C)
```


## 5c.5 Poser dans un dossier

La première ligne lue par `pose_appli` peut porter un dossier : `APPL:Accessoires` ou `DOCU:Accessoires`. Le dossier est cherché à la racine et créé s'il manque. `pose_appli.sh` la forme à partir de la variable `KALINDA_DOSSIER` :

```
KALINDA_DOSSIER=Accessoires scripts/pose_appli.sh FA Horloge appli_x86_64_X11/libhorloge.so HORL 128 \
        src/appli/horloge.pbm
```

`src/essais/pose_appli.adb`, ligne 15 après le lot 5b. **Ancre :** `-- UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.`

Bloc à remplacer :
```ada
--        UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.
```
Bloc à insérer :
```ada
--        UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.
--        APPL:DOSSIER OU DOCU:DOSSIER POSE LE FICHIER DANS CE DOSSIER DE LA RACINE, CREE S'IL MANQUE (LOT 5C : LES
--        ACCESSOIRES DE BUREAU SONT LES APPLICATIONS DU DOSSIER Accessoires).
```

`src/essais/pose_appli.adb`, ligne 32 après le lot 5b. **Ancre :** `MODE : STRING( 1 .. 8 );`

Bloc à remplacer :
```ada
  MODE                                  : STRING( 1 .. 8 );
```
Bloc à insérer :
```ada
  MODE                                  : STRING( 1 .. 64 );
```

`src/essais/pose_appli.adb`, ligne 77 après le lot 5b. **Ancre :** `TEXT_IO.GET_LINE( TAILLE, LT ); (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  for I in 1 .. LM loop                                      --| APPL:DOSSIER OU DOCU:DOSSIER (LOT 5C) : LE FICHIER
    if MODE( I ) = ':' then                                  --| VA DANS CE DOSSIER DE LA RACINE, CREE S'IL MANQUE
      declare                                                --| (EX. Accessoires)
        DOSSIER               : constant STRING   := MODE( I + 1 .. LM );
      begin
        begin
          RACINE := ACCESS_FOLDER( ":" & DOSSIER, RACINE );
        exception
          when others =>                                     --| PAS DE TEL DOSSIER
            CREATE( ":" & DOSSIER & ":", RACINE );
            RACINE := ACCESS_FOLDER( ":" & DOSSIER, RACINE );
            TEXT_IO.PUT_LINE( "DOSSIER " & DOSSIER & " CREE" );
        end;
        LM := I - 1;
      end;
      exit;
    end if;
  end loop;

```


## Essais

| Essai | Résultat |
|---|---|
| les 31 scénarios, dont le nouveau `accessoires` | vivants, sans exception du système (seulement les arrêts voulus de Bonjour sur la touche E) ; `arret` et `barres` : code 0 |
| `accessoires` | l'Horloge posée dans `Accessoires` ; « Au sujet de KALINDA... » depuis le Bureau ; l'Horloge lancée par la plume du Bureau, quittée, relancée par la plume de Bonjour ; « Au sujet » dans l'Horloge (deux applications ouvertes) ; la plume de l'Horloge la garde devant, seule ; Bonjour qui tourne reste en place quand on le tire sur `Accessoires` ; quitté, il y est rangé et la plume montre deux accessoires |
| `dupliquer`, `barres` | la copie à 16 points de l'original |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec |
| cibles | X11, framebuffer, IDE, Bonjour et Horloge construits |

## Ce qui reste

- Standard File (`SF_GET_FILE`, `SF_PUT_FILE`) : les dialogues d'ouverture et d'enregistrement, quand les sources Pascal seront retrouvées.
- Une application qui tourne ne peut pas être rangée ; sur le Macintosh, elle pouvait l'être sur le même volume. Il faudrait que `FILES` sache déplacer un fichier ouvert sans le fermer.
- Le dossier `Accessoires` est lu sur le volume de démarrage seulement.
- Une application ne peut toujours pas **refuser** l'arrêt (l'« Annuler » d'un dialogue « Enregistrer ? »).
