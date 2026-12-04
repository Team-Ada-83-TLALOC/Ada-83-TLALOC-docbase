# KALINDA — Lot 2f : Corbeille réelle et dépôts entre listes

Base : lot 2e appliqué. Patch : `KALINDA_LOT_2F.patch`, 9 fichiers (+599 / −176 lignes).

Les numéros de ligne se rapportent à l'état après le lot 2e. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- `kalinda-files-impl-sync.adb` et `essai_catalogue.adb` : LF ;
- les autres : CRLF ;
- `kalinda-files-impl.adb` et `finder_code-cleanup_cmds.adb` : en ISO-8859-1.

Le patch conserve fins de ligne et codage.

## Objet

Au lot 2e, une icône ne se déplaçait que dans sa propre liste. Ce lot ajoute les dépôts du Finder du Mac Plus :
- **ranger** dans un dossier, dans un volume ou dans la fenêtre d'un autre dossier ;
- **jeter** à la Corbeille, et **remettre** un élément de la Corbeille dans un dossier ;
- **vider** la Corbeille.

Pendant le tirage, le dossier, le volume ou la Corbeille survolé s'inverse, comme sur le Macintosh.

| Domaine | Avant | Après |
|---|---|---|
| `FILES.CAT_MOVE` | corps vide | implanté, comme `CatMove` |
| Survol pendant un tirage | rien (traduction Pascal en commentaires) | la cible survolée est inversée, puis éteinte au lâcher |
| Lâcher sur un dossier, un volume ou une autre fenêtre | sans effet | l'élément change de dossier sur le disque ; les fenêtres ouvertes suivent |
| Lâcher sur la Corbeille | sans effet | l'élément passe dans la Corbeille de son volume |
| Fenêtre Corbeille | toujours vide, haute de 60 points, icônes placées hors vue | contenu réel du dossier Corbeille, fenêtre assez haute pour une rangée d'icônes |
| Vider la Corbeille | ne faisait rien, et l'article restait grisé | détruit le contenu en profondeur ; l'article est actif dès qu'il y a de quoi vider |

![Survol d'un dossier, survol de la Corbeille, fenêtre Corbeille](KALINDA_LOT_2F_depots.png)

## Comment c'est fait

**Le volume a déjà sa Corbeille.** `FORMAT` crée à la racine un dossier `CORBEILLE`, d'identificateur 2, marqué `ON_DESK` : la fenêtre du volume ne le montre pas. Le Finder le retrouve par `CORBEILLE_DE` (l'élément de la racine d'identificateur 2), sans changer l'interface de `FILES`. Jeter, c'est donc un `CAT_MOVE` vers ce dossier, et vider, c'est détruire son contenu avec `CAT_DELETE` (lot 2d).

**Une seule opération sur le disque, `CAT_MOVE`.**
- Pour un dossier, l'enregistrement bureau change de clé, car la clé porte le parent, et le lien remontant désigne le nouveau parent.
- Pour un fichier, les enregistrements bureau et fichier changent de clé ; les extensions, indexées par le seul numéro de fichier, ne bougent pas.
- Les valences de la source et de la destination sont tenues.
- Refus avec `USE_ERROR` :
  - un autre volume (ce serait une copie) ;
  - un nom déjà pris dans la destination ;
  - la racine ou la Corbeille ;
  - un dossier qu'on mettrait dans sa propre descendance (on remonte les liens de la destination jusqu'à la racine) ;
  - un fichier ouvert.
- Refus avec `NAME_ERROR` : un élément absent.

**Les listes ne rétrécissent pas.** Un élément parti ailleurs reste dans la liste de départ, `INVISIBLE` et désélectionné. Les indices ne bougent donc pas, ni l'origine des fenêtres filles (`ORIG_ELT_IDX`). La liste est reconstruite à la prochaine ouverture. `FIND_ELEMENT`, `DO_DRAW` et `CALC_BOX` ignoraient déjà les invisibles ; `SELECT_ALL` les ignore désormais. Si le dossier d'arrivée est ouvert, l'élément est ajouté à sa liste (`ADD`) et sa place est invalidée.

---

## 2f.1 `FILES.CAT_MOVE` (`kalinda-files-impl.adb`, `kalinda-files-impl-sync.adb`)

`src/impl_sys/kalinda-files-impl.adb`, ligne 399 après le lot 2e. **Ancre :** `procedure SYNC_RENAME ( FOLD :FOLDER; NAM :FILNAM; NOUVEAU :FILNAM );`

Bloc à remplacer :
```ada
    procedure SYNC_RENAME     ( FOLD :FOLDER; NAM :FILNAM; NOUVEAU :FILNAM );  --| CHANGE LE NOM D'UN ELEMENT DU DOSSIER FOLD
```
Bloc à insérer :
```ada
    procedure SYNC_RENAME     ( FOLD :FOLDER; NAM :FILNAM; NOUVEAU :FILNAM );  --| CHANGE LE NOM D'UN ELEMENT DU DOSSIER FOLD
    procedure SYNC_CAT_MOVE   ( FOLD :FOLDER; NAM :FILNAM; VERS :FOLDER );  --| DEPLACE L'ELEMENT NAM DE FOLD DANS LE DOSSIER VERS
```

**`CAT_MOVE`**, sur le modèle de `RENAME` : traduction du chemin, contrôle du volume, verrou rendu sur exception.

`src/impl_sys/kalinda-files-impl.adb`, lignes 1741–1744 après le lot 2e. **Ancre :** `CAT_MOVE … is / begin / null; / end CAT_MOVE;`

Bloc à remplacer :
```ada
is
begin
  null;
end       CAT_MOVE;
```
Bloc à insérer :
```ada
is
  FOLD              : FOLDER;
  NAM               : FILNAM;
  ELT_TYPE          : CAT_ELTTYPE;
begin
  TRANSLATE( FROMFOLDER, NOM, FOLD, NAM, ELT_TYPE );         --| DOSSIER CONTENANT L'ELEMENT ET SON NOM
  if TOFOLDER.VOL /= FOLD.VOL then                           --| LE DEPLACEMENT SE FAIT DANS UN MEME VOLUME (badMovErr) :
    raise IO_EXCEPTIONS.USE_ERROR;                           --| ENTRE VOLUMES, C'EST UNE COPIE
  end if;
  declare
    VOL   : constant VOLUME := FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_CAT_MOVE( FOLD, NAM, TOFOLDER );
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;                      --| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;

end       CAT_MOVE;
```

**`SYNC_CAT_MOVE`**, nouveau, placé après `SYNC_RENAME`.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 415 après le lot 2e. **Ancre :** `end SYNC_RENAME; / -----------`

Bloc à remplacer :
```ada
          -----------
```
Bloc à insérer :
```ada
          -----------


                                        -------------
          procedure                     SYNC_CAT_MOVE                           ( FOLD     :FOLDER;  --| COMME CatMove : L'ELEMENT NAM DU DOSSIER FOLD PASSE DANS
                                                                        NAM      :FILNAM;  --| LE DOSSIER VERS, DU MEME VOLUME. NAME_ERROR SI L'ELEMENT
                                                                        VERS     :FOLDER )  --| N'EXISTE PAS ; USE_ERROR SI LE NOM EST DEJA PRIS DANS VERS,
is                                                           --| POUR LA RACINE ET LA CORBEILLE, POUR UN DOSSIER QUE L'ON
  DVI               : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;  --| METTRAIT DANS LUI-MEME OU SA DESCENDANCE (badMovErr), ET
  ANCIENNE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);  --| POUR UN FICHIER OUVERT (fBsyErr)
  NOUVELLE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> VERS.ID, NAM=> NAM);
  BUREAU  : KTLEAF;
  CLETROUVEE        : KTKEY;
begin
  if VERS.ID = FOLD.ID then                                  --| DEJA DANS LE DOSSIER DE DESTINATION
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  declare
    AUTRE : KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, NOUVELLE, CLETROUVEE, AUTRE );  --| LE NOM EST-IL DEJA PRIS DANS LA DESTINATION ?
    raise IO_EXCEPTIONS.USE_ERROR;
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => null;
  end;

  if BUREAU.DINFO.ELTYP = FOLDER_ELT then                    --| DOSSIER : NI LA RACINE NI LA CORBEILLE, ET PAS DANS SA
    declare                                                  --| PROPRE DESCENDANCE : ON REMONTE DE VERS A LA RACINE PAR
      IFOL          : constant FOL_ID   := BUREAU.DINFO.IFOL;  --| LES LIENS REMONTANTS SANS RENCONTRER LE DOSSIER DEPLACE
      ID  : FOL_ID            := VERS.ID;
      LIEN          : KTLEAF;
    begin
      if IFOL <= 2 then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      loop
        if ID = IFOL then
          raise IO_EXCEPTIONS.USE_ERROR;
        end if;
        exit when ID <= 1;
        CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> ID), CLETROUVEE, LIEN );
        ID := LIEN.IUP_OWNER;
      end loop;
      CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
      CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );
      CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> IFOL),  --| LE LIEN REMONTANT DESIGNE LE NOUVEAU PARENT
                         (LTYPE=> UP_LNK, IUP_OWNER=> VERS.ID, NAM=> NAM) );
    end;
  else                                                       --| FICHIER : FERME, SES ENREGISTREMENTS BUREAU ET FICHIER
    declare                                                  --| CHANGENT DE CLE (LA CLE PORTE LE DOSSIER PARENT) ; SES
      IFIL          : constant FIL_ID   := BUREAU.DINFO.IFIL;  --| EXTENSIONS, INDEXEES PAR LE SEUL NUMERO DE FICHIER, RESTENT
      VT  : VOLS.TABLE_ELEMENTS         renames VCB( FOLD.VOL ).HVOL.all.all.T;
      F             : OFILE_NUMBER      := VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
      FICHIER       : KTLEAF;
    begin
      while F /= 0 loop
        if VT( F ).IFIL = IFIL then
          raise IO_EXCEPTIONS.USE_ERROR;
        end if;
        F := VT( F ).NEXT;
      end loop;
      CATTREES.BTFIND  ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL), CLETROUVEE, FICHIER );
      CATTREES.BTDELETE( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL) );
      CATTREES.BTADD   ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> VERS.ID, IFIL=> IFIL), FICHIER );
      CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
      CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );
    end;
  end if;

  MAJ_VALENCE( FOLD, -1 );                                   --| UN ELEMENT DE MOINS A LA SOURCE,
  MAJ_VALENCE( VERS, +1 );                                   --| UN DE PLUS A LA DESTINATION
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;                     --| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );                                    --| MAJ DU VOLUME

end       SYNC_CAT_MOVE;
          -------------
```


## 2f.2 Banc du catalogue (`src/essais/essai_catalogue.adb`)

Trois auxiliaires s'ajoutent :
- `CORBEILLE` ;
- `DEPLACE` et `REFUS_DEPL` ;
- `VIDE`, la destruction en profondeur, avec le même algorithme que le Finder.

`src/essais/essai_catalogue.adb`, ligne 148 après le lot 2e. **Ancre :** `---------------------------------------------------------- (avant PREMIERE SESSION)`

Bloc à remplacer :
```ada
                                        ----------------------------------------------------------
```
Bloc à insérer :
```ada
  function CORBEILLE return FOLDER is                        --| LE DOSSIER CORBEILLE DU VOLUME : L'ELEMENT DE LA RACINE
    I     : POSITIVE := 1;                                   --| QUI PORTE L'IDENTIFICATEUR 2 (VOIR FORMAT)
  begin
    loop
      declare
        CI          : CATINFO := GET_CAT_INFO( ":", RACINE, I );
      begin
        if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 then
          return ACCESS_FOLDER( ":" & TEXTE( CI.NAME ), RACINE );
        end if;
      end;
      I := I + 1;
    end loop;
  end CORBEILLE;


  procedure DEPLACE ( CHEMIN :STRING; VERS :STRING ) is      --| DEPLACER UN ELEMENT DE LA RACINE DANS LE DOSSIER VERS
  begin
    CAT_MOVE( CHEMIN, RACINE, ACCESS_FOLDER( VERS, RACINE ) );
  end DEPLACE;


  procedure REFUS_DEPL ( CHEMIN, VERS :STRING; ATTENDUE :STRING; LIBELLE :STRING ) is  --| LE DEPLACEMENT DOIT ETRE REFUSE
  begin
    DEPLACE( CHEMIN, VERS );
    CONTROLE( FALSE, LIBELLE & " : accepte" );
  exception
    when IO_EXCEPTIONS.USE_ERROR  => CONTROLE( ATTENDUE = "USE",  LIBELLE & " : USE_ERROR" );
    when IO_EXCEPTIONS.NAME_ERROR => CONTROLE( ATTENDUE = "NAME", LIBELLE & " : NAME_ERROR" );
  end REFUS_DEPL;


  procedure VIDE ( F :FOLDER ) is                            --| DETRUIRE TOUT LE CONTENU D'UN DOSSIER, EN PROFONDEUR
  begin                                                      --| (COMME LE FINDER VIDE LA CORBEILLE) : LE PREMIER ELEMENT,
    loop                                                     --| TANT QU'IL Y EN A UN
      declare
        CI          : CATINFO;
        D : FOLDER := F;
      begin
        begin
          CI := GET_CAT_INFO( ":", F, 1 );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FOLDER_ELT then
          VIDE( ACCESS_FOLDER( ":" & TEXTE( CI.NAME ), F ) );
        end if;
        CAT_DELETE( ":" & TEXTE( CI.NAME ), D );
      end;
    end loop;
  end VIDE;


                                        ----------------------------------------------------------
```

**Phase 6B**, dans la première session :
1. N est rangé dans M, puis le fichier G dans M:N.
2. Cinq refus : dans sa descendance, dans lui-même, un absent, un nom pris, un fichier ouvert.
3. M est jeté à la Corbeille, et le déplacement de la Corbeille elle-même est refusé.

L'arborescence M:N:G est laissée dans la Corbeille.

`src/essais/essai_catalogue.adb`, ligne 232 après le lot 2e. **Ancre :** `DETRUIT( ":P" );`

Bloc à remplacer :
```ada
    DETRUIT( ":P" );
```
Bloc à insérer :
```ada
    DETRUIT( ":P" );

    TEXT_IO.PUT_LINE( "PHASE 6B : DEPLACEMENTS (CAT_MOVE)" );
    CREATE( ":M:", RACINE );
    CREATE( ":N:", RACINE );
    CREATE( ":G",  RACINE );
    DEPLACE( ":N", ":M" );
    CONTROLE( VALENCE( ":M" ) = 1, "dossier N deplace dans M : valence de M" );
    CONTROLE( VALENCE( ":M:N" ) = 0, "dossier N retrouve sous M" );
    REFUS( ":N", "NAME", "N n'est plus a la racine" );
    DEPLACE( ":G", ":M:N" );
    CONTROLE( VALENCE( ":M:N" ) = 1, "fichier G deplace dans M:N : valence de N" );
    CONTROLE( PREMIER_BLOC( ":M:N:G" ) >= 0, "fichier G retrouve sous M:N" );
    REFUS_DEPL( ":M", ":M:N", "USE", "deplacement de M dans sa descendance" );
    REFUS_DEPL( ":M", ":M", "USE", "deplacement de M dans lui-meme" );
    REFUS_DEPL( ":Z", ":M", "NAME", "deplacement d'un element absent" );
    CREATE( ":H:", RACINE );
    CREATE( ":M:H:", RACINE );
    REFUS_DEPL( ":H", ":M", "USE", "deplacement sur un nom deja pris" );
    DETRUIT( ":M:H" );
    DETRUIT( ":H" );
    CREATE( ":K", RACINE );
    declare
      FK  : FILE_TYPE;
    begin
      OPEN( FK, INOUT_FILE, ":K", "", RACINE );
      REFUS_DEPL( ":K", ":M", "USE", "deplacement d'un fichier ouvert" );
      CLOSE( FK );
    end;
    DETRUIT( ":K" );
    declare
      T   : constant FOLDER   := CORBEILLE;
      V   : NATURAL;
    begin
      V := NATURAL( GET_CAT_INFO( ":", T ).VALENCE );
      CAT_MOVE( ":M", RACINE, T );
      CONTROLE( NATURAL( GET_CAT_INFO( ":", T ).VALENCE ) = V + 1, "M jete a la Corbeille : valence de la Corbeille" );
      CONTROLE( NATURAL( GET_CAT_INFO( ":M:N", T ).VALENCE ) = 1, "M:N:G retrouve dans la Corbeille" );
      CREATE( ":X:", RACINE );
      begin
        CAT_MOVE( ":", T, ACCESS_FOLDER( ":X", RACINE ) );
        CONTROLE( FALSE, "deplacement de la Corbeille : accepte" );
      exception
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => CONTROLE( TRUE, "deplacement de la Corbeille refuse" );
      end;
      DETRUIT( ":X" );
    end;
```

**Seconde session** : après relance, M:N:G est relu dans la Corbeille, qui est ensuite vidée.

`src/essais/essai_catalogue.adb`, ligne 256 après le lot 2e. **Ancre :** `VERIFIE( 'E', E, "tout nettoye" );`

Bloc à remplacer :
```ada
    VERIFIE( 'E', E, "tout nettoye" );
```
Bloc à insérer :
```ada
    CONTROLE( VALENCE( ":" ) >= 0, "racine relue" );         --| LA CORBEILLE LAISSEE PAR LA PREMIERE SESSION, RELUE
    declare
      T   : FOLDER  := CORBEILLE;
    begin
      CONTROLE( NATURAL( GET_CAT_INFO( ":M:N", T ).VALENCE ) = 1, "Corbeille relue apres relance : M:N:G" );
      VIDE( T );                                             --| LA VIDER COMME LE FINDER
      begin
        declare
          CI        : CATINFO := GET_CAT_INFO( ":", T, 1 );
        begin
          CONTROLE( FALSE, "Corbeille videe : il reste " & TEXTE( CI.NAME ) );
        end;
      exception
        when IO_EXCEPTIONS.END_ERROR => CONTROLE( TRUE, "Corbeille videe" );
      end;
    end;
    VERIFIE( 'E', E, "tout nettoye" );
```


## 2f.3 Listes du Finder (`finder_code.adb`, `finder_code-lists.adb`)

**Spécification de `LISTS`** : trois fonctions publiques.

`src/finder/finder_code.adb`, ligne 331 après le lot 2e. **Ancre :** `procedure DRAG … OFFSETVECT :out POINT; DRAGOK :out BOOLEAN );`

Bloc à remplacer :
```ada
                                          OFFSETVECT :out POINT; DRAGOK :out BOOLEAN );
```
Bloc à insérer :
```ada
                                          OFFSETVECT :out POINT; DRAGOK :out BOOLEAN );
  function  CIBLE_DEPOT                                                                   return FELT_REF;  --| ELEMENT SUR LEQUEL LE DERNIER TIRAGE A ETE LACHE (LST NUL SI AUCUN)
  function  CORBEILLE_DE                ( VOL :VOLUME )                                   return FOLDER;  --| DOSSIER CORBEILLE D'UN VOLUME (NAME_ERROR S'IL N'EN A PAS)
  function  LISTE_OUVERTE     ( EL :FELT_REF )                                  return FLIST;  --| LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER (null SI FERME)
```

**`CORBEILLE_DE`** et **`LISTE_OUVERTE`**, après `LIST_OF`.

`src/finder/finder_code-lists.adb`, ligne 543 après le lot 2e. **Ancre :** `end LIST_OF;`

Bloc à remplacer :
```ada
end       LIST_OF;
```
Bloc à insérer :
```ada
end       LIST_OF;




          function                      CORBEILLE_DE                  ( VOL :VOLUME )
                                                                      return FOLDER  --| LE DOSSIER CORBEILLE D'UN VOLUME : L'ELEMENT DE SA RACINE
is                                                           --| QUI PORTE L'IDENTIFICATEUR 2 (VOIR FILES.FORMAT) ;
  RACINE  : constant FOLDER   := ROOT_FOLDER( VOL );         --| NAME_ERROR S'IL N'Y EN A PAS
  I                 : POSITIVE                    := 1;
begin
  loop
    declare
      CI  : CATINFO := GET_CAT_INFO( ":", RACINE, I );
    begin
      if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 then
        return ACCESS_FOLDER( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), RACINE );
      end if;
    end;
    I := I + 1;
  end loop;
exception
  when IO_EXCEPTIONS.END_ERROR => raise IO_EXCEPTIONS.NAME_ERROR;
end       CORBEILLE_DE;




          function                      LISTE_OUVERTE                 ( EL :FELT_REF )
                                                                      return FLIST  --| LA LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER, UN VOLUME
is                                                           --| OU LA CORBEILLE ; null S'IL N'EST PAS OUVERT
  FI                : FINFO             renames EL.LST.all.all.T( EL.IDX ).INFO;
begin
  if FI.ELTYP = FOLDER_ELT and then FI.FLAGS( OPENED ) and then FI.WIN /= NO_WINDOW then
    return LIST_OF( FI.WIN );
  end if;
  return null;
end       LISTE_OUVERTE;
```

**`BUILD_DIR_LIST`** est scindé. La partie qui énumère le dossier et remplit la liste devient `REMPLIT_LISTE( DIR_FOLDER, PARENT_LIST, DIR_IDX, BUILT_LIST )`, partagée avec la Corbeille. `BUILD_DIR_LIST` ne garde que la recherche du dossier ouvert. Le corps de l'énumération (lignes 981 à 1019) est inchangé.

`src/finder/finder_code-lists.adb`, lignes 956–980 après le lot 2e. **Ancre :** `procedure BUILD_DIR_LIST ( PARENT_LIST :FLIST;`

Bloc à remplacer :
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
```
Bloc à insérer :
```ada
    procedure                 REMPLIT_LISTE                 ( DIR_FOLDER        :FOLDER;  --| CONSTRUIT LA LISTE DES ELEMENTS MONTRES DU DOSSIER DIR_FOLDER,
                                                              PARENT_LIST       :FLIST;  --| OUVERT DEPUIS L'ELEMENT DIR_IDX DE PARENT_LIST (PARTIE
                                                              DIR_IDX           :FELT_IDX;  --| COMMUNE A BUILD_DIR_LIST ET A BUILD_TRASH_LIST)
                                                              BUILT_LIST        :in out FLIST )
                              --------------
    is
      NB_TOTAL      : NATURAL           := 0;                --| NOMBRE D'ELEMENTS DU DOSSIER
      NB_MONTRES    : NATURAL           := 0;                --| NOMBRE D'ELEMENTS A MONTRER DANS LA FENETRE

      function MONTRE ( CI :CATINFO ) return BOOLEAN is      --| ELEMENT NI INVISIBLE NI POSE SUR LE BUREAU (CORBEILLE ...)
        F : FINFOFLAGS;
      begin
        if CI.ELTTYPE = FOLDER_ELT then F := CI.FOL_ATTRIBS; else F := CI.FIL_ATTRIBS; end if;
        return not F( INVISIBLE ) and not F( ON_DESK );
      end MONTRE;

    begin
```

`src/finder/finder_code-lists.adb`, ligne 1020 après le lot 2e. **Ancre :** `end BUILD_DIR_LIST;`

Bloc à remplacer :
```ada
    end   BUILD_DIR_LIST;
```
Bloc à insérer :
```ada
    end   REMPLIT_LISTE;
          --------------


                              --------------
    procedure                 BUILD_DIR_LIST                ( PARENT_LIST       :FLIST;  --| CONSTRUIT LA LISTE DES ELEMENTS D'UN DOSSIER OU D'UN VOLUME
                                                              DIR_IDX           :FELT_IDX;
                                                              BUILT_LIST        :in out FLIST )
                              --------------
    is
      DIR_NAME      :constant STRING    := PARENT_LIST.all.all.T( DIR_IDX ).NAME.S(  --| NOM DE L'ELEMENT OUVERT
                                                            1 .. NATURAL( PARENT_LIST.all.all.T( DIR_IDX ).NAME.LEN ) );
      PARENT_FOLD   : constant FOLDER   := PARENT_LIST.all.all.E.FOLD;  --| DOSSIER DE LA LISTE PARENTE (NO_FOLDER POUR LE BUREAU)
      DIR_FOLDER    : FOLDER;                                --| LE DOSSIER OUVERT
    begin
      if PARENT_FOLD = NO_FOLDER then                        --| ELEMENT DU BUREAU : UN VOLUME, DESIGNE PAR SON NOM
        DIR_FOLDER := ROOT_FOLDER( VOLNAMED( DIR_NAME ) );
      else
        DIR_FOLDER := ACCESS_FOLDER( ":" & DIR_NAME, PARENT_FOLD );  --| DOSSIER DESIGNE PAR SON NOM DANS LE DOSSIER PARENT
      end if;
      REMPLIT_LISTE( DIR_FOLDER, PARENT_LIST, DIR_IDX, BUILT_LIST );
    end   BUILD_DIR_LIST;
```

**`BUILD_TRASH_LIST`** montre le dossier Corbeille du premier volume monté qui en a un. La liste est reconstruite à chaque ouverture.

`src/finder/finder_code-lists.adb`, lignes 1025–1040 après le lot 2e. **Ancre :** `procedure BUILD_TRASH_LIST ( WRECT :RECT )`

Bloc à remplacer :
```ada
    procedure                 BUILD_TRASH_LIST              ( WRECT :RECT )
    is                        ----------------
    begin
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

    end   BUILD_TRASH_LIST;
```
Bloc à insérer :
```ada
    procedure                 BUILD_TRASH_LIST              ( WRECT :RECT )
    is                        ----------------               --| LA FENETRE CORBEILLE MONTRE LE DOSSIER CORBEILLE DU PREMIER
      T             : FOLDER            := NO_FOLDER;        --| VOLUME MONTE QUI EN A UN. LA LISTE EST RECONSTRUITE A CHAQUE
      V             : VOLUME            := FIRST_VOLUME;     --| OUVERTURE (ELLE ETAIT TOUJOURS VIDE)
    begin
      while V /= NO_VOLUME and T = NO_FOLDER loop
        begin
          T := CORBEILLE_DE( V );
        exception
          when IO_EXCEPTIONS.NAME_ERROR => V := NEXT_VOL( V );  --| VOLUME SANS CORBEILLE
        end;
      end loop;
      if T /= NO_FOLDER then
        REMPLIT_LISTE( T, DESKTOP_LIST, FELT_IDX'FIRST, TRASH_LIST );  --| LA CORBEILLE EST LE PREMIER ELEMENT DU BUREAU
      else
        TRASH_LIST := FLISTS.NEW_HANDLE( 0 );
        TRASH_LIST.all.all.E := (       MODIFIED  => FALSE,  --| ENTETE : COMME POUR BUILD_DIR_LIST
                                                  FOLD                => NO_FOLDER,
                                                  EDIT_NAME => null,
                                                  ORIG_ELT_IDX        => FELT_IDX'FIRST,
                                                  DRAW_PORT => null,
                                                  BOX                 => ((0,0),(0,0))
                                                  );
        TRASH_LIST.all.all.NEXT := DESKTOP_LIST;             --| LISTE PARENTE : POUR MONTRER LA CORBEILLE FERMEE A LA FERMETURE
      end if;

    end   BUILD_TRASH_LIST;
```

**Ouverture de la Corbeille** : la fenêtre est agrandie. Les icônes sont placées en coordonnées de la liste ; elles l'étaient en coordonnées globales, donc hors de la vue.

`src/finder/finder_code-lists.adb`, ligne 1218 après le lot 2e. **Ancre :** `TRAITE_FOLDER … WRECT.TOP_LEFT := (V=>400, H=>50);`

Bloc à remplacer :
```ada
                  WRECT.TOP_LEFT := (V=>400, H=>50); WRECT.BOT_RIGHT := (V=>460, H=>600);
```
Bloc à insérer :
```ada
                  WRECT.TOP_LEFT := (V=>420, H=>420); WRECT.BOT_RIGHT := (V=>650, H=>840);  --| ASSEZ HAUTE POUR UNE RANGEE D'ICONES (60 POINTS N'Y SUFFISAIENT PAS)
```

`src/finder/finder_code-lists.adb`, ligne 1224 après le lot 2e. **Ancre :** `TRAITE_FOLDER … PLACELESNONPLACES( TRASH_LIST, WRECT );`

Bloc à remplacer :
```ada
                  PLACELESNONPLACES( TRASH_LIST, WRECT );
```
Bloc à insérer :
```ada
                  PLACELESNONPLACES( TRASH_LIST, WPORTRECT );  --| EN COORDONNEES DE LA LISTE (WRECT EST GLOBAL : PLACES HORS VUE)
```

**`SELECT_ALL`** ignore les éléments invisibles.

`src/finder/finder_code-lists.adb`, ligne 1311 après le lot 2e. **Ancre :** `SELECT_ALL … DO_SELECT ( (IN_LIST, NELT) );`

Bloc à remplacer :
```ada
    DO_SELECT ( (IN_LIST, NELT) );
```
Bloc à insérer :
```ada
    if not IN_LIST.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then  --| UN ELEMENT RETIRE DE LA LISTE (DEPLACE AILLEURS) RESTE
      DO_SELECT ( (IN_LIST, NELT) );                         --| INVISIBLE ET N'EST PAS SELECTIONNE
    end if;
```


## 2f.4 Cibles de dépôt (`finder_code-lists.adb`)

**`MET_EN_EVIDENCE`** est nouveau, placé avant `DRAG`. Il inverse ou éteint une cible dans le port de sa liste, sous la découpe de la partie visible :
- pour le bureau, hors des fenêtres (`CLIP_ABOVE`) ;
- pour une fenêtre, sa zone d'icônes.

Pendant le tirage, le port du gestionnaire est découpé sur tout l'écran ; sans cette découpe, l'inversion d'une icône du bureau passerait sur les fenêtres.

`src/finder/finder_code-lists.adb`, ligne 1349 après le lot 2e. **Ancre :** `(ligne vide avant DRAG)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          procedure                     MET_EN_EVIDENCE               ( EL :FELT_REF; ALLUME :BOOLEAN )
is                                                           --| ALLUMER OU ETEINDRE UNE CIBLE DE DEPOT PENDANT UN TIRAGE :
  SAVE_PORT         : GRAF_PORT         := GET_PORT;         --| L'INVERSER DANS LE PORT DE SA LISTE, SOUS LA DECOUPE DE LA
  SAVE_CLIP         : RGN_HDL := NEW_RGN;                    --| PARTIE VISIBLE : LE BUREAU HORS DES FENETRES, OU LA ZONE DES
  P                 : GRAF_PORT         := GET_W_MGR_PORT;   --| ICONES D'UNE FENETRE (LE PORT DU GESTIONNAIRE EST DECOUPE
begin                                                        --| SUR TOUT L'ECRAN PENDANT LE TIRAGE)
  if EL.LST /= DESKTOP_LIST then P := EL.LST.all.all.E.DRAW_PORT; end if;
  SET_PORT( P );
  GET_CLIP( SAVE_CLIP );
  if EL.LST = DESKTOP_LIST then
    CLIP_RECT( P.all.all.O.PORT_RECT );
    CLIP_ABOVE( NO_WINDOW );
  else
    CLIP_RECT( ZONE_ICONES( P.all.all.O.PORT_RECT ) );
  end if;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( MOUSE_IS_OVER ) := ALLUME;
  DO_INVERT( EL );
  SET_CLIP( SAVE_CLIP );
  DISPOSE_RGN( SAVE_CLIP );
  SET_PORT( SAVE_PORT );
end       MET_EN_EVIDENCE;
```

**`DRAG`** efface la cible au départ. Après `DRAG_GRAY_RGN`, il éteint la cible, qui reste mémorisée pour le dépôt. **`CIBLE_DEPOT`** la rend.

`src/finder/finder_code-lists.adb`, ligne 1359 après le lot 2e. **Ancre :** `DRAG … DRAGOK := FALSE;`

Bloc à remplacer :
```ada
  DRAGOK := FALSE;                                           --| VALEUR RENDUE SI LE DEPLACEMENT N'EST PAS A PRENDRE EN COMPTE
```
Bloc à insérer :
```ada
  DRAGOK := FALSE;                                           --| VALEUR RENDUE SI LE DEPLACEMENT N'EST PAS A PRENDRE EN COMPTE
  DROPELT := (null, 1);                                      --| PAS ENCORE DE CIBLE DE DEPOT
```

`src/finder/finder_code-lists.adb`, ligne 1415 après le lot 2e. **Ancre :** `DRAG … OV := DRAG_GRAY_RGN(`

Bloc à remplacer :
```ada
    OV := DRAG_GRAY_RGN( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
```
Bloc à insérer :
```ada
    OV := DRAG_GRAY_RGN( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
    if DROPELT.LST /= null then                              --| ETEINDRE LA CIBLE, QUI RESTE MEMORISEE POUR LE DEPOT
      MET_EN_EVIDENCE( DROPELT, FALSE );
    end if;
```

`src/finder/finder_code-lists.adb`, ligne 1422 après le lot 2e. **Ancre :** `end DRAG;`

Bloc à remplacer :
```ada
end       DRAG;
```
Bloc à insérer :
```ada
end       DRAG;




          function                      CIBLE_DEPOT
                                                                      return FELT_REF  --| L'ELEMENT SUR LEQUEL LE DERNIER TIRAGE A ETE LACHE
is
begin
  return DROPELT;
end       CIBLE_DEPOT;
```

**`TRACK_LIST_OVER_ELT`** est la traduction de la version Pascal, qui était en commentaires.
1. Il prend la liste sous la souris : le bureau, ou une fenêtre dossier.
2. Il cherche l'élément sous la souris, dans les coordonnées de cette liste.
3. Seuls les éléments dossier (dossiers, volumes, Corbeille) peuvent être cibles, et pas un élément tiré, invisible ou hors ligne.
4. Quand la cible change, l'ancienne est éteinte et la nouvelle allumée.

`src/finder/finder_code-lists.adb`, lignes 1446–1506 après le lot 2e (61 lignes, voir le patch). **Ancre :** `--| PROCEDURE TRACK_LIST_OVER_ELT`

Bloc à insérer à la place :
```ada
--|       PROCEDURE TRACK_LIST_OVER_ELT
procedure TRACK_LIST_OVER_ELT is                             --| ACTION DE DRAG_GRAY_RGN PENDANT UN TIRAGE : LE DOSSIER, LE
  MOUSEPT : POINT             := EVENTS.GET_MOUSE;           --| VOLUME OU LA CORBEILLE SOUS LA SOURIS DEVIENT LA CIBLE DU
  OU                : WIN_ZONE;                              --| DEPOT ET EST INVERSE ; L'ANCIENNE CIBLE EST ETEINTE. UN
  F                 : WINDOW;                                --| ELEMENT TIRE (SELECTIONNE), INVISIBLE OU HORS LIGNE N'EST
  LISTE   : FLIST             := null;                       --| PAS UNE CIBLE (TRADUCTION DE LA VERSION PASCAL, QUI ETAIT
  EL                : FELT_REF          := (null, 1);        --| EN COMMENTAIRE)
  DANS_NOM          : BOOLEAN;
  SAVE_PORT         : GRAF_PORT         := GET_PORT;
begin
  FIND_WINDOW( MOUSEPT, F, OU );                             --| LA LISTE SOUS LA SOURIS : LE BUREAU OU UNE FENETRE DOSSIER
  if OU = IN_DESK then
    LISTE := DESKTOP_LIST;
  elsif OU = IN_CONTENT and then TYPE_OF( F ) = FOLDER_WIN then
    LISTE := LIST_OF( F );
  end if;
  if LISTE /= null then
    if LISTE = DESKTOP_LIST then
      SET_PORT( GET_W_MGR_PORT );
    else
      SET_PORT( LISTE.all.all.E.DRAW_PORT );
    end if;
    FIND_ELEMENT( GLOBAL_TO_LOCAL( MOUSEPT ), LISTE, DANS_NOM, EL );  --| L'ELEMENT SOUS LA SOURIS, EN COORDONNEES DE SA LISTE
    SET_PORT( SAVE_PORT );
    if EL.LST /= null then
      declare
        FI          : FINFO             renames EL.LST.all.all.T( EL.IDX ).INFO;
      begin
        if FI.ELTYP /= FOLDER_ELT or else FI.FLAGS( SELECTED )
           or else FI.FLAGS( INVISIBLE ) or else FI.FLAGS( IS_OFF_LINE ) then
          EL := (null, 1);
        end if;
      end;
    end if;
  end if;
  if EL /= DROPELT then                                      --| LA CIBLE CHANGE
    if DROPELT.LST /= null then
      MET_EN_EVIDENCE( DROPELT, FALSE );
    end if;
    DROPELT := EL;
    if DROPELT.LST /= null then
      MET_EN_EVIDENCE( DROPELT, TRUE );
    end if;
  end if;
end TRACK_LIST_OVER_ELT;
```


## 2f.5 Dépôts (`finder_code-moves.adb`)

**`DEPLACE_ELEMENTS`** est réécrit.
- **Lâcher sur une cible :**
  - sur la Corbeille, chaque élément va dans la Corbeille de son volume ;
  - sur un volume, dans sa racine ;
  - sur un dossier, dans ce dossier.

  L'élément est mis à une place libre si le dossier est ouvert, sinon placé à son ouverture.
- **Lâcher sans cible :**
  - dans la même liste : déplacement des icônes, comme au lot 2e ;
  - dans la fenêtre d'un autre dossier, ou de la Corbeille : transfert, et les éléments y sont posés au point de dépôt.
- **Ne bougent pas :**
  - les volumes du bureau (ce serait une copie ou une éjection) ;
  - un dossier dont la fenêtre est ouverte ;
  - un dépôt vers un autre volume (ce serait une copie, lot 3) ;
  - un élément refusé par `FILES`.
- **Corbeille :** l'article « Empty trash... » s'active dès qu'un élément y entre.

`TRANSFERE` fait le travail commun, dans cet ordre :
1. `CAT_MOVE` ;
2. invalidation de la place quittée ;
3. élément rendu invisible dans la liste de départ ;
4. lieu dans le dossier d'arrivée ;
5. ajout à la fenêtre d'arrivée si elle est ouverte ;
6. lieu écrit au catalogue ;
7. englobant et barres des deux fenêtres recalculés.

`src/finder/finder_code-moves.adb`, lignes 21–80 après le lot 2e (60 lignes, voir le patch). **Ancre :** `procedure DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )`

Bloc à insérer à la place :
```ada
procedure                     DEPLACE_ELEMENTS    ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )  --| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
is                                                           --| DANS LE PORT D'ARRIVEE (LE PORT COURANT)
  LS                : FLIST             := CUR_LIST;         --| LISTE DE DEPART : CELLE QUE DRAG A PARCOURUE
  LD                : FLIST             := null;             --| LISTE D'ARRIVEE : BUREAU OU FENETRE DOSSIER
  D                 : constant POINT    := OFFSETPT - HITPOINT;  --| DECALAGE DE DEPOT
  CIBLE   : constant FELT_REF := CIBLE_DEPOT;                --| DOSSIER, VOLUME OU CORBEILLE SOUS LE POINT DE DEPOT
  SAVE_PORT         : GRAF_PORT         := GET_PORT;

  function PORT_DE ( L :FLIST ) return GRAF_PORT is          --| LE BUREAU EST TRACE DANS LE PORT DU GESTIONNAIRE
  begin
    if L = DESKTOP_LIST then return GET_W_MGR_PORT; end if;
    return L.all.all.E.DRAW_PORT;
  end PORT_DE;

  function FENETRE_DE ( L :FLIST ) return WINDOW is          --| LA FENETRE D'UNE LISTE : CELLE DE SON ELEMENT ORIGINE
  begin
    return L.all.all.NEXT.all.all.T( L.all.all.E.ORIG_ELT_IDX ).INFO.WIN;
  end FENETRE_DE;

  procedure INVALIDE ( EL :FELT_REF ) is                     --| LA PLACE DE L'ELEMENT SERA RETRACEE A LA MISE A JOUR
    RGN             : RGN_HDL;
  begin
    SET_PORT( PORT_DE( EL.LST ) );
    RGN := BOUNDARY( EL );
    OFFSET_RGN( RGN, EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS );
    INVAL_RGN( RGN );
    DISPOSE_RGN( RGN );
  end INVALIDE;

  procedure RECADRE ( L :FLIST ) is                          --| L'ENGLOBANT ET LES BARRES DE LA FENETRE D'UNE LISTE
  begin
    if L /= null and then L /= DESKTOP_LIST then
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( FENETRE_DE( L ) );
    end if;
  end RECADRE;

  procedure ENREGISTRE_LIEU ( EL :FELT_REF ) is              --| REPORTER LE NOUVEAU LIEU DANS LE CATALOGUE (FDLOCATION),
    FOLD  : constant FOLDER   := EL.LST.all.all.E.FOLD;      --| COMME LA FERMETURE DE FENETRE : "NOM:" POUR UN VOLUME DU
    LIEU  : constant POINT    := EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS;  --| BUREAU, ":NOM" DANS LE DOSSIER DE LA LISTE SINON
    NOM             : constant STRING   := EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    FI              : FINFO;
  begin
    if EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then  --| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      return;
    end if;
    if FOLD = NO_FOLDER then
      GET_F_INFO( NOM & ':', NO_FOLDER, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( NOM & ':', NO_FOLDER, FI );
    else
      GET_F_INFO( ':' & NOM, FOLD, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ':' & NOM, FOLD, FI );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;                   --| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
  end ENREGISTRE_LIEU;

  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER :BOOLEAN ) is  --| PASSER LES ELEMENTS SELECTIONNES DE LS DANS LE DOSSIER VERS
    DEPLACES        : BOOLEAN := FALSE;                      --| (CAT_MOVE). LV : LA LISTE OUVERTE SUR VERS, OU null. PLACER :
  begin                                                      --| GARDER LA DISPOSITION AU POINT DE DEPOT, SINON PLACE LIBRE
    if LS = DESKTOP_LIST or else LS.all.all.E.FOLD = VERS then  --| LES VOLUMES DU BUREAU NE SE DEPLACENT PAS (COPIE OU EJECTION,
      return;                                                --| PLUS TARD) ; DEJA DANS CE DOSSIER : RIEN A FAIRE
    end if;
    if PARVOL( LS.all.all.E.FOLD ) /= PARVOL( VERS ) then    --| D'UN VOLUME A UN AUTRE, C'EST UNE COPIE (LOT 3)
      return;
    end if;
    for NELT in LS.all.all.T'RANGE loop                      --| PAS DE renames SUR LES ELEMENTS : LES ALLOCATIONS PEUVENT
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )         --| DEPLACER LES BLOCS DES LISTES. UN DOSSIER OUVERT (FENETRE
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )  --| AFFICHEE) N'EST PAS DEPLACE
         and then not LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) then
        declare
          NOM                 : constant STRING   := LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
          FI                  : FINFO;
          NOUVEL    : FELT_REF;
        begin
          CAT_MOVE( ":" & NOM, LS.all.all.E.FOLD, VERS );    --| LE DEPLACEMENT SUR LE DISQUE D'ABORD
          INVALIDE( (LS, NELT) );                            --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
          LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
          LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
          GET_F_INFO( ":" & NOM, VERS, FI );
          FI.FLAGS( SELECTED )      := FALSE;
          FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
          if PLACER then
            FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
          else
            FI.ICON_LOCUS := (0, 0);                         --| PLACE LIBRE CHOISIE A L'OUVERTURE DU DOSSIER
          end if;
          if LV /= null then                                 --| LE DOSSIER EST OUVERT : L'AJOUTER A SA FENETRE
            ADD( FI, NOM, LV, NOUVEL );
            if not PLACER then
              LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=
                NEW_LOC_IN_LIST( LV, NOUVEL.IDX, ZONE_ICONES( PORT_DE( LV ).all.all.O.PORT_RECT ) );
              FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
            end if;
            INVALIDE( NOUVEL );
          end if;
          SET_F_INFO( ":" & NOM, VERS, FI );                 --| LE LIEU DANS LE DOSSIER D'ARRIVEE
          DEPLACES := TRUE;
        exception
          when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => null;  --| REFUSE PAR FILES (NOM DEJA PRIS, DOSSIER DANS SA PROPRE
        end;                                                 --| DESCENDANCE, FICHIER OUVERT) : L'ELEMENT RESTE A SA PLACE
      end if;
    end loop;
    RECADRE( LS );
    RECADRE( LV );
    if DEPLACES and then VERS = CORBEILLE_DE( PARVOL( VERS ) ) then  --| IL Y A DE QUOI VIDER LA CORBEILLE
      ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;                   --| VOLUME SANS CORBEILLE
  end TRANSFERE;

begin
  if LS = null then
    return;
  end if;

  if CIBLE.LST /= null then                                  --| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
    declare                                                  --| OUVERTS)
      NOM           : constant STRING   := CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.S( 1 .. NATURAL( CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.LEN ) );
      LV            : constant FLIST    := LISTE_OUVERTE( CIBLE );
    begin
      if CIBLE.LST = DESKTOP_LIST then
        if CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
          if LS /= DESKTOP_LIST then                         --| CHAQUE ELEMENT VA DANS LA CORBEILLE DE SON VOLUME
            TRANSFERE( CORBEILLE_DE( PARVOL( LS.all.all.E.FOLD ) ), LV, FALSE );
          end if;
        else
          TRANSFERE( ROOT_FOLDER( VOLNAMED( NOM ) ), LV, FALSE );  --| SUR UN VOLUME : DANS SA RACINE
        end if;
      else
        TRANSFERE( ACCESS_FOLDER( ":" & NOM, CIBLE.LST.all.all.E.FOLD ), LV, FALSE );
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;                 --| CORBEILLE OU DOSSIER INTROUVABLE
    end;

  else
    if WFINALE = NO_WINDOW then
      LD := DESKTOP_LIST;
    elsif TYPE_OF( WFINALE ) = FOLDER_WIN then
      LD := LIST_OF( WFINALE );
    end if;

    if LD = LS then                                          --| DANS LA MEME LISTE : LES ICONES CHANGENT DE PLACE
      for NELT in LS.all.all.T'RANGE loop
        if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED ) and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
          INVALIDE( (LS, NELT) );                            --| PLACE QUITTEE
          LS.all.all.T( NELT ).INFO.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
          INVALIDE( (LS, NELT) );                            --| PLACE OCCUPEE
          ENREGISTRE_LIEU( (LS, NELT) );
        end if;
      end loop;
      RECADRE( LS );

    elsif LD /= null and then LD /= DESKTOP_LIST then        --| DANS LA FENETRE D'UN AUTRE DOSSIER (OU DE LA CORBEILLE) :
      TRANSFERE( LD.all.all.E.FOLD, LD, TRUE );              --| LES ELEMENTS Y SONT POSES AU POINT DE DEPOT
    end if;                                                  --| (POSER SUR LE BUREAU UN ELEMENT D'UNE FENETRE : PLUS TARD)
  end if;
  SET_PORT( SAVE_PORT );
end       DEPLACE_ELEMENTS;
```


## 2f.6 Vider la Corbeille, menu, fermeture

**`TRAITE_CMD_VIDE_CORBEILLE`** traduit la version Pascal, qui était en commentaires.
- Pour chaque volume monté, `VIDE` détruit le contenu de sa Corbeille en profondeur : les dossiers sont vidés avant d'être détruits. Il détruit toujours le I-ème élément, et I ne croît que pour sauter un élément indestructible, un fichier ouvert par exemple.
- Si la fenêtre Corbeille est ouverte, les éléments détruits y deviennent invisibles.
- L'article est grisé s'il ne reste rien.
- Je n'ai pas repris la demande de confirmation par dialogue de la version Pascal (voir les limites).

`src/finder/finder_code-cleanup_cmds.adb`, lignes 15–95 après le lot 2e (81 lignes, voir le patch). **Ancre :** `procedure TRAITE_CMD_VIDE_CORBEILLE is`

Bloc à insérer à la place :
```ada
procedure TRAITE_CMD_VIDE_CORBEILLE is                       --| DETRUIRE LE CONTENU DES CORBEILLES DE TOUS LES VOLUMES
  V                 : VOLUME  := FIRST_VOLUME;               --| MONTES ; UN ELEMENT QUI NE PEUT L'ETRE (FICHIER OUVERT) EST
  RESTE   : BOOLEAN := FALSE;                                --| LAISSE. PUIS RETIRER DE LA FENETRE CORBEILLE, SI ELLE EST
                                                             --| OUVERTE, LES ELEMENTS DETRUITS
  procedure VIDE ( F :FOLDER ) is                            --| DETRUIRE LE CONTENU D'UN DOSSIER EN PROFONDEUR (C'ETAIT
    I               : POSITIVE          := 1;                --| DELTREE, EN COMMENTAIRE) : TOUJOURS LE I-EME ELEMENT, I NE
  begin                                                      --| CROISSANT QUE POUR SAUTER UN ELEMENT INDESTRUCTIBLE
    loop
      declare
        CI          : CATINFO;
        D : FOLDER            := F;
      begin
        begin
          CI := GET_CAT_INFO( ":", F, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        declare
          NOM       : constant STRING   := ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
        begin
          if CI.ELTTYPE = FOLDER_ELT then
            VIDE( ACCESS_FOLDER( NOM, F ) );
          end if;
          CAT_DELETE( NOM, D );
        end;
      exception
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>
          I := I + 1;
          RESTE := TRUE;
      end;
    end loop;
  end VIDE;

begin
  while V /= NO_VOLUME loop
    begin
      VIDE( CORBEILLE_DE( V ) );
      FLUSH_VOL( V );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;                 --| VOLUME SANS CORBEILLE
    end;
    V := NEXT_VOL( V );
  end loop;

  declare
    LC              : constant FLIST    := LISTE_OUVERTE( (DESKTOP_LIST, FELT_IDX'FIRST) );  --| LA CORBEILLE EST LE PREMIER ELEMENT DU BUREAU
    SAVE_PORT       : GRAF_PORT         := GET_PORT;
  begin
    if LC /= null then
      for NELT in LC.all.all.T'RANGE loop
        declare
          CI        : CATINFO;
        begin
          CI := GET_CAT_INFO( ":" & LC.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LC.all.all.T( NELT ).NAME.LEN ) ), LC.all.all.E.FOLD );
        exception
          when IO_EXCEPTIONS.NAME_ERROR =>                   --| DETRUIT : RETIRE DE LA FENETRE
            LC.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;
            LC.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;
        end;
      end loop;
      SET_PORT( LC.all.all.E.DRAW_PORT );
      INVAL_RECT( ZONE_ICONES( LC.all.all.E.DRAW_PORT.all.all.O.PORT_RECT ) );
      SET_PORT( SAVE_PORT );
      CALC_BOX( LC );
      ACTIVATE_SCROLLERS( DESKTOP_LIST.all.all.T( FELT_IDX'FIRST ).INFO.WIN );
    end if;
  end;
  if not RESTE then
    DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( VIDE_CORBEILLE ) );  --| PLUS RIEN A VIDER
  end if;
end TRAITE_CMD_VIDE_CORBEILLE;
```

**`POST_MOUNT`** : un volume monté avec une Corbeille non vide active l'article.

`src/finder/finder_code.adb`, ligne 552 après le lot 2e. **Ancre :** `POST_MOUNT … if VOL /= BOOT_VOL then ENABLE_ITEM`

Bloc à remplacer :
```ada
    if VOL /= BOOT_VOL then ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  end if;  --| AUTORISER LE FORMATTAGE POUR UN VOLUME AUTRE QUE CELUI DE DEMARRAGE
```
Bloc à insérer :
```ada
    if VOL /= BOOT_VOL then ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  end if;  --| AUTORISER LE FORMATTAGE POUR UN VOLUME AUTRE QUE CELUI DE DEMARRAGE
    begin                                                    --| UNE CORBEILLE NON VIDE SUR LE VOLUME MONTE : ON PEUT LA VIDER
      declare
        CI          : CATINFO := GET_CAT_INFO( ":", CORBEILLE_DE( VOL ), 1 );
      begin
        ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
      end;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
    end;
```

**`EXEC_FERMETURE`** : si le dossier d'origine d'une fenêtre a été déplacé, par exemple jeté pendant que la fenêtre d'un de ses sous-dossiers restait ouverte, l'enregistrement de la position est simplement omis. Sans cela, `GET_F_INFO` levait `NAME_ERROR`.

`src/finder/finder_code.adb`, ligne 761 après le lot 2e. **Ancre :** `EXEC_FERMETURE … end; (fin du bloc qui mémorise rectangle et défilement)`

Bloc à remplacer :
```ada
          end;
```
Bloc à insérer :
```ada
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;           --| L'ORIGINE A ETE DEPLACEE (JETEE PAR EXEMPLE) : RIEN A NOTER
          end;
```


## 2f.7 Banc d'essai (`scripts/essai_x11.sh`, `README.md`)

- **Nouvelle primitive `tirer_vu`** : elle tire et capture avant de lâcher, pour voir la mise en évidence.
- **Nouveau scénario `depots`**, dans l'ordre :
  1. deux dossiers ;
  2. le premier tiré sur le second, avec capture du survol ;
  3. le second ouvert, qui contient le premier ;
  4. le premier jeté à la Corbeille, avec capture du survol ;
  5. la Corbeille ouverte ;
  6. l'élément remis dans la fenêtre du dossier, puis jeté de nouveau ;
  7. la Corbeille vidée.

---

## Validation

| Essai | Résultat |
|---|---|
| les 16 scénarios du Finder (dont `depots`) | vivants, sans exception ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 48 contrôles réussis (dont 13 pour la phase 6B) ; session 2 : 11 ; aucun échec |
| persistance des lots 2b, 2c, 2e | codes 0 |
| persistance des dépôts (nouvel essai, deux sessions) | après relance, le volume ne montre que le second dossier ; celui-ci contient le premier ; la Corbeille contient le troisième, l'article « Empty trash... » est actif et la vide |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 2f appliqués | sources, scripts et documents identiques à ma branche |

## Choix à valider

- **Un élément déplacé reste invisible dans sa liste de départ** jusqu'à la prochaine ouverture, au lieu d'en être retiré. C'est ce qui garde justes les indices et les origines des fenêtres filles. Le prix est quelques entrées mortes, jamais plus de 255 par liste.
- **La fenêtre Corbeille montre la Corbeille d'un seul volume**, le premier monté qui en a une. Une liste du Finder n'a qu'un dossier (`FOLD`). La version Pascal avait des « sections », une par volume. Jeter et vider, en revanche, traitent chaque volume.
- **Pas de dialogue de confirmation** pour vider la Corbeille, alors que la version Pascal en prévoyait un : les dialogues de KALINDA n'ont pas encore été éprouvés.

## Limites connues

- **D'un volume à l'autre**, déposer devrait copier : rien ne se passe pour l'instant (lot 3, module `COPY`).
- **Un dossier dont la fenêtre est ouverte** ne se déplace pas. Le Finder le permet ; il faudrait réattacher sa liste à son nouveau parent.
- **Poser sur le bureau** un élément d'une fenêtre ne fait rien (Finder 6 : l'élément va sur le bureau, `fdPutAway`).
- **Volumes :** jeter un volume à la Corbeille ne l'éjecte pas.
- **Fenêtre de destination :** après un dépôt dans une autre fenêtre, celle-ci passe parfois au premier plan.
- **Icône de la Corbeille :** elle ne change pas quand la Corbeille est pleine (pas d'icône « pleine » dans les ressources).
- **Notées à ta demande, pour plus tard :**
  - la touche Suppr insère un caractère dans le nom édité ;
  - le trait d'insertion devra clignoter, curseur caché tant qu'il est immobile.
