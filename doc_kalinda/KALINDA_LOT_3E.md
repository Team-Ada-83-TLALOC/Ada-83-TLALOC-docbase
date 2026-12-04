# KALINDA — Lot 3e : finitions du Finder

Base : lot 3d appliqué. Patch : `KALINDA_LOT_3E.patch`, 10 fichiers (+419 / −120 lignes).

Les numéros de ligne se rapportent à l'état après le lot 3d. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- CRLF : tous les fichiers touchés, sauf `kalinda-windows-impl.adb` (LF) ;
- ISO-8859-1 : `kalinda-windows-impl.adb`, `kalinda-draw-impl-std_procs.adb`, `finder_code-cleanup_cmds.adb`.

## Objet

| Domaine | Avant | Après |
|---|---|---|
| **Curseur pendant l'édition d'un nom** | caché à chaque clignotement où la souris était immobile : après un mouvement, il revenait puis disparaissait dès l'arrêt | caché une seule fois, si la souris n'a pas bougé depuis le clic ; il revient au premier mouvement et reste |
| **Titre des fenêtres** | la dernière lettre était parfois rognée : découpe de `centre - demi` à `centre + demi`, texte décalé de 1, largeur impaire | découpe à la largeur exacte du texte |
| **Icône grisée d'un dossier ouvert** par-dessus sa fenêtre | `STD_RGN` (remplissages de régions) ignorait une région de visibilité rectangulaire. Une fenêtre entièrement recouverte peignait donc par-dessus celles de devant | le cadre de la région de visibilité entre dans l'intersection, comme dans `STD_RECT` |
| Ligne renvoyée commençant par un blanc (« ␣autre. ») | la ligne suivante commençait une position avant le mot | elle commence au mot |
| **Poser sur le bureau** | sans effet | l'élément est rangé dans la racine de son volume, marqué `ON_DESK` avec son dossier d'origine (`AWAY_FROM`), et posé au point de dépôt |
| **Nom déjà pris à l'arrivée** (déplacement ou copie) | élément sauté sans rien dire | « Remplacer les éléments de même nom par ceux qui sont sélectionnés ? », posé une fois par dépôt ; Annuler arrête le dépôt |

![Dossier posé sur le bureau, rouvert, grisé à l'éjection ; « Remplacer ? »](KALINDA_LOT_3E_finder.png)

## Les éléments posés sur le bureau

Le Finder du Mac Plus laissait un élément posé sur le bureau dans son dossier, avec un drapeau. KALINDA le range dans la **racine de son volume**, marqué `ON_DESK`, ce qui suffit à ne plus le montrer dans aucune fenêtre (`MONTRE`, lot 2f). Le dossier d'où il vient est noté dans `AWAY_FROM`, pour un futur « Ranger » (Put Away).

Un élément du bureau peut maintenant être autre chose qu'un volume ou la Corbeille. Deux fonctions font la différence :
- **`EST_VOLUME`** : un élément du bureau qui est la racine d'un volume ;
- **`DOSSIER_DE`** : le dossier qui contient un élément. C'est celui de sa liste ; pour un élément posé sur le bureau, la racine de son volume ; `NO_FOLDER` pour un volume et pour la Corbeille.

Elles remplacent le test « liste du bureau, donc volume » partout où il était fait :
- ouverture ;
- Informations (« Lieu : Bureau ») ;
- renommage ;
- lieu enregistré, y compris celui de la fenêtre ;
- Eject et Initialize (les volumes seulement) ;
- dépôts.

**Au montage**, les éléments `ON_DESK` de la racine sont ajoutés au bureau, sauf la Corbeille (identificateur 2). **À l'éjection**, ils se grisent avec leur volume, et reprennent leur aspect au remontage. **Au démontage** (volume jeté), ils disparaissent.

Les déplacer vers une fenêtre, un dossier, un volume ou la Corbeille les sort du bureau : l'indicateur `ON_DESK` est retiré.

## Remplacer

La question est posée une fois par dépôt :
- **OK** : l'élément de même nom à l'arrivée est détruit (un dossier avec tout son contenu, un fichier avec sa partie `#NOM`), puis le dépôt se fait ;
- **Annuler** : le dépôt s'arrête là.

Le remplacement est refusé dans deux cas :
- l'élément à remplacer est un dossier qui a sa fenêtre ouverte ;
- c'est un dossier qui contient l'élément déplacé (`CONTIENT` remonte l'arborescence).

---

## 3e.1 Curseur (`kalinda-text_edit-impl.adb`)

`OBSCURCIR_AU_REPOS` est armé par le clic (`TE_CLICK`) et par l'activation (`TE_ACTIVATE`, nom d'un nouveau dossier). `TE_IDLE` cache le curseur une seule fois si la souris n'a pas bougé. Un mouvement désarme le drapeau, et le curseur reste visible jusqu'au clic suivant. La frappe le cache toujours (`TE_KEY`), comme `ObscureCursor`.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 102 après le lot 3d. **Ancre :** `CARET_DERN_MAJ : CALENDAR.TIME := CALENDAR.CLOCK;`

Bloc à remplacer :
```ada
  SOURIS_IMMOBILE   : POINT             := (0, 0);           --| LIEU DE LA SOURIS AU DERNIER CLIGNOTEMENT DU TRAIT
```
Bloc à insérer :
```ada
  SOURIS_IMMOBILE   : POINT             := (0, 0);           --| LIEU DE LA SOURIS AU DERNIER CLIGNOTEMENT DU TRAIT
  OBSCURCIR_AU_REPOS          : BOOLEAN           := FALSE;  --| CACHER LE CURSEUR AU PROCHAIN CLIGNOTEMENT SI LA SOURIS N'A
                                                             --| PAS BOUGE DEPUIS LE CLIC (UNE SEULE FOIS : IL CACHAIT LE
                                                             --| CURSEUR A CHAQUE ARRET, QUI NE SEMBLAIT PLUS REVENIR)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 974–977 après le lot 3d. **Ancre :** `TE_IDLE … if INTERVALLE > CARET_INTERVAL then`

Bloc à remplacer :
```ada
        if DRAW."="( EVENTS.GET_MOUSE, SOURIS_IMMOBILE ) then  --| SOURIS IMMOBILE DEPUIS LE CLIGNOTEMENT PRECEDENT : CACHER
          DRAW.OBSCURE_CURSOR;                               --| LE CURSEUR JUSQU'AU PROCHAIN MOUVEMENT (IL MASQUAIT LE TRAIT,
        end if;                                              --| ET LE TRAIT TRACE SOUS LUI ABIMAIT SA SAUVEGARDE)
        SOURIS_IMMOBILE := EVENTS.GET_MOUSE;
```
Bloc à insérer :
```ada
        if DRAW."="( EVENTS.GET_MOUSE, SOURIS_IMMOBILE ) then  --| SOURIS IMMOBILE DEPUIS LE CLIC : CACHER LE CURSEUR JUSQU'AU
          if OBSCURCIR_AU_REPOS then                         --| PROCHAIN MOUVEMENT (IL MASQUAIT LE TRAIT, ET LE TRAIT TRACE
            DRAW.OBSCURE_CURSOR;                             --| SOUS LUI ABIMAIT SA SAUVEGARDE)
            OBSCURCIR_AU_REPOS := FALSE;
          end if;
        else
          OBSCURCIR_AU_REPOS := FALSE;                       --| LA SOURIS A BOUGE : LE CURSEUR RESTE VISIBLE
        end if;
        SOURIS_IMMOBILE := EVENTS.GET_MOUSE;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1190 après le lot 3d. **Ancre :** `TE_CLICK … end if;`

Bloc à remplacer :
```ada
        TER.CARET_BUSY := FALSE;                             --| INDIQUER AU CARETBLINK QUE LE TRAIT PEUT A NOUVEAU CLIGNOTER      }
```
Bloc à insérer :
```ada
        TER.CARET_BUSY := FALSE;                             --| INDIQUER AU CARETBLINK QUE LE TRAIT PEUT A NOUVEAU CLIGNOTER      }
        OBSCURCIR_AU_REPOS := TRUE;                          --| LE CLIC EST FINI : CACHER LE CURSEUR SI LA SOURIS NE BOUGE
        SOURIS_IMMOBILE    := EVENTS.GET_MOUSE;              --| PLUS D'ICI LE PROCHAIN CLIGNOTEMENT
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1256 après le lot 3d. **Ancre :** `TE_ACTIVATE … GLOBALES.GLOBS ( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL := TEH;`

Bloc à remplacer :
```ada
      TER.ACTIVE := TRUE;                                    --| ACTIVER LE TE_REC
```
Bloc à insérer :
```ada
      TER.ACTIVE := TRUE;                                    --| ACTIVER LE TE_REC
      OBSCURCIR_AU_REPOS := TRUE;                            --| DE MEME A L'ACTIVATION (NOUVEAU DOSSIER : NOM EN EDITION)
      SOURIS_IMMOBILE    := EVENTS.GET_MOUSE;
```


## 3e.2 Titre des fenêtres (`kalinda-windows-impl.adb`)

`src/impl_sys/kalinda-windows-impl.adb`, lignes 315–327 après le lot 3d. **Ancre :** `STD_DRAW_PROC … TRACE_TITRE … end if;`

Bloc à remplacer :
```ada
                declare
                  DEMILARGEURTITRE      : SHORT   := LARGEURTITRE / 2;
                  DEMISOUSTITRE         : SHORT   := DEMILARGEURTITRE + 5;
                  CENTREBARRETRACTION   : SHORT   := (RGF.BOT_RIGHT.H + RGF.TOP_LEFT.H) / 2;
                begin
                  RECTTITRESTRICT := (
          ( V=> RGF.TOP_LEFT.V+1 , H=> CENTREBARRETRACTION - DEMISOUSTITRE ),
          ( V=> RGF.TOP_LEFT.V+DRAG_BAR_HEIGHT-1 , H=> CENTREBARRETRACTION + DEMISOUSTITRE )
          );
                  FILL_RECT  ( RECTTITRESTRICT, PAT_WHITE );  --| EFFACER LA ZONE DE TITRE
                  INSET_RECT ( RECTTITRESTRICT, (V=> 0, H=> 5) );  --| CONTRACTER SUR LE TEXTE STRICTEMENT
                  MOVE_TO    ( (V=> RGF.TOP_LEFT.V+13, H=> CENTREBARRETRACTION-DEMILARGEURTITRE+1) );  --| POINT DE DEPART DE LA LIGNE DE BASE DU TEXTE (+1 POUR TENIR COMPTE DU RECUL EN CHICAGO)
                end;
```
Bloc à insérer :
```ada
                declare
                  DEMILARGEURTITRE      : SHORT   := LARGEURTITRE / 2;  --| LE TEXTE VA DE GAUCHE + 1 A GAUCHE + 1 + LARGEURTITRE ; LA
                  CENTREBARRETRACTION   : SHORT   := (RGF.BOT_RIGHT.H + RGF.TOP_LEFT.H) / 2;  --| DECOUPE ALLAIT DE CENTRE - DEMI A CENTRE + DEMI : POUR UNE
                  GAUCHE      : SHORT             := CENTREBARRETRACTION - DEMILARGEURTITRE;  --| LARGEUR IMPAIRE ET AVEC LE DECALAGE DE 1, LA DERNIERE LETTRE
                begin                                        --| PERDAIT UNE OU DEUX COLONNES
                  RECTTITRESTRICT := (
          ( V=> RGF.TOP_LEFT.V+1 , H=> GAUCHE - 5 ),
          ( V=> RGF.TOP_LEFT.V+DRAG_BAR_HEIGHT-1 , H=> GAUCHE + LARGEURTITRE + 1 + 5 )
          );
                  FILL_RECT  ( RECTTITRESTRICT, PAT_WHITE );  --| EFFACER LA ZONE DE TITRE
                  INSET_RECT ( RECTTITRESTRICT, (V=> 0, H=> 5) );  --| CONTRACTER SUR LE TEXTE STRICTEMENT
                  MOVE_TO    ( (V=> RGF.TOP_LEFT.V+13, H=> GAUCHE+1) );  --| POINT DE DEPART DE LA LIGNE DE BASE DU TEXTE
                end;
```


## 3e.3 QuickDraw : remplissage d'une région (`kalinda-draw-impl-std_procs.adb`)

C'était la vraie cause de l'icône grisée tracée par-dessus la fenêtre du dossier :
- à l'ouverture, la fenêtre parente, maintenant recouverte, est redessinée ;
- sa région de visibilité est vide, mais rectangulaire (`T'LENGTH = 0`) ;
- `STD_RGN` ne l'intersectait qu'avec la découpe et le rectangle du port ;
- l'icône grisée (`FILL_RGN`) était donc peinte à l'écran.

`STD_RECT` faisait déjà l'intersection. Tout remplissage de région d'une fenêtre recouverte était concerné.

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 866 après le lot 3d. **Ancre :** `STD_RGN … if PORT.PN_VIS < 0 then return; end if;`

Bloc à remplacer :
```ada
  INTER_RECT := N_RECT_INTERSECT( (PORT.PORT_BITS.BOUNDS, RGD.all.all.E, PORT.PORT_RECT, RGN.all.all.E) );
```
Bloc à insérer :
```ada
  INTER_RECT := N_RECT_INTERSECT( (PORT.PORT_BITS.BOUNDS, RGV.all.all.E, RGD.all.all.E, PORT.PORT_RECT, RGN.all.all.E) );  --| AVEC LE CADRE DE LA REGION DE VISIBILITE : UNE VISRGN
                                                             --| RECTANGULAIRE (T'LENGTH = 0) ETAIT IGNOREE, ET UNE FENETRE
                                                             --| ENTIEREMENT RECOUVERTE REMPLISSAIT SES REGIONS PAR-DESSUS
                                                             --| CELLES DE DEVANT (L'ICONE GRISEE D'UN DOSSIER OUVERT, COMME
                                                             --| STD_RECT LE FAISAIT DEJA)
```


## 3e.4 TextEdit : début des lignes renvoyées (`kalinda-text_edit-impl.adb`)

La convention d'origine (la ligne commence une position avant son premier caractère) est gardée pour un retour demandé et pour un mot trop long : `INSERTPOS_TOUCHEE` compte dessus pour le retour. Un mot simplement renvoyé à la ligne commence la ligne.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 419 après le lot 3d. **Ancre :** `RECALCUL_TEXTE_CONTRAINT … NEXTDEBUTMOT : INSERT_POS := CURCARPOS;`

Bloc à remplacer :
```ada
            LONGUEURPOTENTIELLE         : SHORT             := LONGCUMULEE + LONGMOT;  --| CALCULER LA LONGUEUR POTENTIELLEMENT OCCUPEE AVEC LE MOT DETECTE EN PLUS
```
Bloc à insérer :
```ada
            LONGUEURPOTENTIELLE         : SHORT             := LONGCUMULEE + LONGMOT;  --| CALCULER LA LONGUEUR POTENTIELLEMENT OCCUPEE AVEC LE MOT DETECTE EN PLUS
            DEBUT_LIGNE                 : INSERT_POS;        --| DEBUT DE LA LIGNE SUIVANTE (POSITION D'INSERTION)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 443–447 après le lot 3d. **Ancre :** `RECALCUL_TEXTE_CONTRAINT … IDLS := IDLS + 1;`

Bloc à remplacer :
```ada
              if  CASSE_FORCE > 0  then
                CURDEBUTMOT := CASSE_FORCE;
                CASSE_FORCE := 0;
              else
                if  (TEH.all.all.T(IDLS)+1 = CURDEBUTMOT)  and  (CURDEBUTMOT >= IPOS_START)  then
```
Bloc à insérer :
```ada
              if  CASSE_FORCE > 0  then                      --| RETOUR DEMANDE OU MOT TROP LONG : LA LIGNE SUIVANTE
                CURDEBUTMOT := CASSE_FORCE;                  --| COMMENCE AVANT LE CARACTERE DE RUPTURE (CONVENTION D'ORIGINE,
                CASSE_FORCE := 0;                            --| SUR LAQUELLE COMPTE INSERTPOS_TOUCHEE POUR LE RETOUR)
                DEBUT_LIGNE := CURDEBUTMOT - 1;
              else                                           --| UN MOT QUI NE PASSE PAS : LA LIGNE SUIVANTE COMMENCE AU MOT.
                DEBUT_LIGNE := CURDEBUTMOT;                  --| ELLE COMMENCAIT UNE POSITION AVANT, AVEC LE BLANC QUI TERMINE
                if  (TEH.all.all.T(IDLS) = CURDEBUTMOT)  and  (CURDEBUTMOT >= IPOS_START)  then  --| LE MOT PRECEDENT (" autre." DANS LES DIALOGUES)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 475 après le lot 3d. **Ancre :** `RECALCUL_TEXTE_CONTRAINT … end if;`

Bloc à remplacer :
```ada
              TEH.all.all.T( IDL ) := CURDEBUTMOT -1;        --| LE DEBUT DE LIGNE SUIVANTE COMMENCE DONC AU TRAIT D'INSERTION AVANT LE DEBUT DU MOT
```
Bloc à insérer :
```ada
              TEH.all.all.T( IDL ) := DEBUT_LIGNE;           --| LE DEBUT DE LIGNE SUIVANTE
```


## 3e.5 Finder : `EST_VOLUME`, `DOSSIER_DE`, montage (`finder_code.adb`)

`src/finder/finder_code.adb`, ligne 462 après le lot 3d. **Ancre :** `MUPTIME : CALENDAR.TIME;`

Bloc à remplacer :
```ada
  MUPLOC                                : POINT;
```
Bloc à insérer :
```ada
  MUPLOC                                : POINT;


          function                      EST_VOLUME                    ( EL :FELT_REF )
                                                                      return BOOLEAN
is                                                           --| UN ELEMENT DU BUREAU QUI EST UN VOLUME (SON DOSSIER RACINE) ;
begin                                                        --| LA CORBEILLE DU BUREAU A AUSSI IFOL = 1
  return EL.LST = DESKTOP_LIST
         and then EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID
         and then EL.LST.all.all.T( EL.IDX ).INFO.ELTYP = FOLDER_ELT
         and then EL.LST.all.all.T( EL.IDX ).INFO.IFOL = 1;
end       EST_VOLUME;


          function                      DOSSIER_DE                    ( EL :FELT_REF )
                                                                      return FOLDER
is                                                           --| LE DOSSIER QUI CONTIENT L'ELEMENT : CELUI DE SA LISTE ; POUR UN
begin                                                        --| ELEMENT POSE SUR LE BUREAU, LA RACINE DE SON VOLUME ; NO_FOLDER
  if EL.LST /= DESKTOP_LIST then                             --| POUR UN VOLUME ET POUR LA CORBEILLE DU BUREAU
    return EL.LST.all.all.E.FOLD;
  elsif EST_VOLUME( EL ) or else VOLUMES_DU_BUREAU( EL.IDX ) = NO_VOLUME then
    return NO_FOLDER;
  end if;
  return ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) );
end       DOSSIER_DE;
```

**`POST_MOUNT`** : l'élément remonté est celui du volume, et non un de ses éléments posés. Ceux-ci sont remis en ligne, ou lus dans la racine au premier montage.

`src/finder/finder_code.adb`, lignes 484–485 après le lot 3d. **Ancre :** `POST_MOUNT … CHERCHE_HORS_LIGNE … for N in DESKTOP_LIST.all.all.T'RANGE loop`

Bloc à remplacer :
```ada
    if VOLUMES_DU_BUREAU( N ) = VOL and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE )
       and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
```
Bloc à insérer :
```ada
    if VOLUMES_DU_BUREAU( N ) = VOL and then EST_VOLUME( (DESKTOP_LIST, N) )
       and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE )  --| L'ELEMENT DU VOLUME (PAS UN DE SES ELEMENTS POSES SUR LE
       and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then  --| BUREAU)
```

`src/finder/finder_code.adb`, ligne 513 après le lot 3d. **Ancre :** `POST_MOUNT … end NEW_MOUNT_PLACE_ICON; end if;`

Bloc à remplacer :
```ada
  VOLUMES_DU_BUREAU( ELT_IDX ) := VOL;                       --| L'ELEMENT DESIGNE LE VOLUME
```
Bloc à insérer :
```ada
  VOLUMES_DU_BUREAU( ELT_IDX ) := VOL;                       --| L'ELEMENT DESIGNE LE VOLUME

  POSES_SUR_LE_BUREAU:                                       --| LES ELEMENTS DU VOLUME POSES SUR LE BUREAU : REMIS EN LIGNE
  declare                                                    --| AU REMONTAGE ; LUS DANS LA RACINE (MARQUE ON_DESK) AU MONTAGE
    SAVE_PORT       : constant GRAF_PORT          := GET_PORT;
    RACINE          : constant FOLDER             := ROOT_FOLDER( VOL );
    I               : POSITIVE                    := 1;

    procedure INVALIDE ( N :FELT_IDX ) is
      RGN           : RGN_HDL                     := LISTS.BOUNDARY( (DESKTOP_LIST, N) );
    begin
      OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
      INVAL_RGN( RGN );
      DISPOSE_RGN( RGN );
    end INVALIDE;

  begin
    SET_PORT( GET_W_MGR_PORT );
    if REMONTE then
      for N in DESKTOP_LIST.all.all.T'RANGE loop
        if VOLUMES_DU_BUREAU( N ) = VOL and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) then
          DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) := FALSE;
          INVALIDE( N );
        end if;
      end loop;
    else
      loop
        declare
          CI        : CATINFO;
          F         : FINFOFLAGS;
        begin
          begin
            CI := GET_CAT_INFO( ":", RACINE, I );
          exception
            when IO_EXCEPTIONS.END_ERROR => exit;
          end;
          if CI.ELTTYPE = FOLDER_ELT then F := CI.FOL_ATTRIBS; else F := CI.FIL_ATTRIBS; end if;
          if F( ON_DESK ) and then not F( INVISIBLE )        --| LA CORBEILLE (IFOL = 2) EST AUSSI ON_DESK
             and then not ( CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 ) then
            declare
              NOM   : constant STRING             := CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
              FI    : FINFO;
              NOUVEL          : FELT_REF;
            begin
              GET_F_INFO( ":" & NOM, RACINE, FI );
              FI.FLAGS( SELECTED )      := FALSE;            --| AUCUN INDICATEUR PASSAGER
              FI.FLAGS( OPENED )        := FALSE;
              FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
              FI.FLAGS( INFO_OPEN )     := FALSE;
              FI.FLAGS( IS_OFF_LINE )   := FALSE;
              if FI.ELTYP = FOLDER_ELT then
                FI.WIN := NO_WINDOW;
              end if;
              LISTS.ADD( FI, NOM, DESKTOP_LIST, NOUVEL );
              VOLUMES_DU_BUREAU( NOUVEL.IDX ) := VOL;
              INVALIDE( NOUVEL.IDX );
            end;
          end if;
        end;
        I := I + 1;
      end loop;
    end if;
    SET_PORT( SAVE_PORT );
  end POSES_SUR_LE_BUREAU;
```

**Fermeture d'une fenêtre** (rectangle enregistré) et **article Initialize** :

`src/finder/finder_code.adb`, lignes 741–750 après le lot 3d. **Ancre :** `EXEC_FERMETURE … OFFSET_RECT( R, - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );`

Bloc à remplacer :
```ada
            if ORIG_LST.all.all.E.FOLD = NO_FOLDER then      --| VOLUME DU BUREAU : ":" DANS SA RACINE
              GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
            else                                             --| DOSSIER : ":NOM" DANS LE DOSSIER PARENT
              GET_F_INFO( ':' & NOM, ORIG_LST.all.all.E.FOLD, FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ':' & NOM, ORIG_LST.all.all.E.FOLD, FI );
```
Bloc à insérer :
```ada
            if EST_VOLUME( (ORIG_LST, ORIG_IDX) ) then       --| VOLUME DU BUREAU : ":" DANS SA RACINE
              GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
            else                                             --| DOSSIER : ":NOM" DANS LE DOSSIER QUI LE CONTIENT (LA RACINE
              GET_F_INFO( ':' & NOM, DOSSIER_DE( (ORIG_LST, ORIG_IDX) ), FI );  --| POUR UN DOSSIER POSE SUR LE BUREAU)
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ':' & NOM, DOSSIER_DE( (ORIG_LST, ORIG_IDX) ), FI );
```

`src/finder/finder_code.adb`, ligne 989 après le lot 3d. **Ancre :** `TRAITE_CLIC … end if;`

Bloc à remplacer :
```ada
          if VOLUMES_DU_BUREAU( LE.IDX ) /= NO_VOLUME        --| UN VOLUME DU BUREAU, AUTRE QUE CELUI DE DEMARRAGE (PARVOL DU
```
Bloc à insérer :
```ada
          if EST_VOLUME( LE ) and then VOLUMES_DU_BUREAU( LE.IDX ) /= NO_VOLUME  --| UN VOLUME DU BUREAU, AUTRE QUE CELUI DE DEMARRAGE (PARVOL DU
```


## 3e.6 `MOVES` : éjection et dépôts (`finder_code-moves.adb`)

`EJECT_THROW_VOLUME` traite tous les éléments du volume, et non plus le premier trouvé.

`src/finder/finder_code-moves.adb`, ligne 60 après le lot 3d. **Ancre :** `EJECT_THROW_VOLUME … end if;`

Bloc à remplacer :
```ada
      exit;
```
Bloc à insérer :
```ada
                                                             --| TOUS LES ELEMENTS DU VOLUME : LE SIEN ET CEUX POSES SUR LE
                                                             --| BUREAU (GRISES A L'EJECTION, RETIRES AU DEMONTAGE)
```

**`DEPLACE_ELEMENTS`** est réécrit en entier ; il regroupe trop de changements pour des blocs séparés. Ses parties :

| Partie | Rôle |
|---|---|
| `PORT_DE`, `FENETRE_DE`, `INVALIDE`, `RECADRE` | inchangés |
| `ENREGISTRE_LIEU` | par `EST_VOLUME` et `DOSSIER_DE` |
| `DETRUIT` | élément détruit, en profondeur pour un dossier, avec la partie `#NOM` d'un fichier |
| `CONTIENT` | un dossier est-il un ascendant d'un autre (borne de 64 niveaux ; dans le doute : oui) |
| `RETIRE`, `OUVERT_DANS` | l'élément remplacé quitte la fenêtre ouverte ; un dossier ouvert n'est pas remplacé |
| `DEMANDE_REMPLACER` | le dialogue -2 avec l'icône d'avertissement |
| `TRANSFERE_UN` | un élément : conflit de nom et Remplacer, déplacement ou copie, `ON_DESK` et `AWAY_FROM` posés ou retirés, ajout à la liste d'arrivée (le bureau compris), lieu enregistré |
| `TRANSFERE` | les éléments sélectionnés, sauf les volumes et la Corbeille |

Le corps traite cinq cas : la Corbeille (un volume y est éjecté et démonté, un élément va dans la Corbeille de son volume), un volume, un dossier (d'une fenêtre ou du bureau), le bureau vide (poser) et une autre fenêtre. Le menu Vider la Corbeille est autorisé si une corbeille n'est pas vide.

`src/finder/finder_code-moves.adb`, lignes 66–239 (174 lignes, voir le patch). **Ancre :** `end EJECT_THROW_VOLUME;`

Bloc à insérer à la place :
```ada
procedure                     DEPLACE_ELEMENTS    ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )  --| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
is                                                           --| DANS LE PORT D'ARRIVEE (LE PORT COURANT)
  LS                : FLIST                       := CUR_LIST;  --| LISTE DE DEPART : CELLE QUE DRAG A PARCOURUE
  LD                : FLIST                       := null;   --| LISTE D'ARRIVEE : BUREAU OU FENETRE DOSSIER
  D                 : constant POINT              := OFFSETPT - HITPOINT;  --| DECALAGE DE DEPOT
  CIBLE             : constant FELT_REF           := CIBLE_DEPOT;  --| DOSSIER, VOLUME OU CORBEILLE SOUS LE POINT DE DEPOT
  SAVE_PORT         : GRAF_PORT                   := GET_PORT;
  DEPLACES          : BOOLEAN                     := FALSE;  --| QUELQUE CHOSE EST PARTI (POUR LE MENU VIDER LA CORBEILLE)
  DEMANDE           : BOOLEAN                     := FALSE;  --| "REMPLACER ?" N'EST POSE QU'UNE FOIS PAR DEPOT
  REMPLACER         : BOOLEAN                     := FALSE;  --| SA REPONSE
  ANNULE            : BOOLEAN                     := FALSE;  --| ANNULER : LE DEPOT S'ARRETE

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

  procedure ENREGISTRE_LIEU ( EL :FELT_REF ) is              --| REPORTER LE NOUVEAU LIEU DANS LE CATALOGUE (FDLOCATION) :
    FOLD            : constant FOLDER             := DOSSIER_DE( EL );  --| ":" DANS SA RACINE POUR UN VOLUME, ":NOM" DANS SON DOSSIER
    LIEU            : constant POINT              := EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS;  --| SINON (LA RACINE POUR UN ELEMENT POSE SUR LE BUREAU)
    NOM             : constant STRING             := EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    FI              : FINFO;
  begin
    if EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then  --| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      return;
    end if;
    if EST_VOLUME( EL ) then
      GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
    else
      GET_F_INFO( ':' & NOM, FOLD, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ':' & NOM, FOLD, FI );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;                   --| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
  end ENREGISTRE_LIEU;

  procedure DETRUIT ( NOM :STRING; DANS :FOLDER ) is         --| DETRUIRE UN ELEMENT ET, POUR UN DOSSIER, TOUT SON CONTENU ;
    CI              : constant CATINFO            := GET_CAT_INFO( ":" & NOM, DANS );  --| POUR UN FICHIER, AUSSI SA PARTIE RESSOURCES "#NOM"
    F               : FOLDER                      := DANS;
  begin
    if CI.ELTTYPE = FOLDER_ELT then
      declare
        CONTENU     : constant FOLDER             := ACCESS_FOLDER( ":" & NOM, DANS );
      begin
        loop
          declare
            C       : CATINFO;
          begin
            begin
              C := GET_CAT_INFO( ":", CONTENU, 1 );          --| TOUJOURS LE PREMIER : LE PRECEDENT VIENT D'ETRE DETRUIT
            exception
              when IO_EXCEPTIONS.END_ERROR => exit;
            end;
            DETRUIT( C.NAME.S( 1 .. NATURAL( C.NAME.LEN ) ), CONTENU );
          end;
        end loop;
      end;
    else
      begin
        CAT_DELETE( ":#" & NOM, F );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;               --| PAS DE PARTIE RESSOURCES
      end;
    end if;
    F := DANS;
    CAT_DELETE( ":" & NOM, F );
  end DETRUIT;

  function CONTIENT ( ID :FOL_ID; F :FOLDER ) return BOOLEAN is  --| LE DOSSIER D'IDENTIFICATEUR ID EST-IL F OU UN DE SES
    X               : FOLDER                      := F;      --| ASCENDANTS ? (REMPLACER UN DOSSIER QUI CONTIENT L'ELEMENT
  begin                                                      --| DEPLACE DETRUIRAIT CET ELEMENT)
    for PROFONDEUR in 1 .. 64 loop                           --| BORNE : UN CHEMIN QUI NE REMONTERAIT PAS
      declare
        CI          : constant CATINFO            := GET_CAT_INFO( ":", X );  --| LE DOSSIER LUI-MEME, DANS SON PARENT
      begin
        if CI.IFOL = ID then
          return TRUE;
        end if;
        if CI.IFOL = 1 then
          return FALSE;
        end if;
        X := ACCESS_FOLDER( "::", X );
      end;
    end loop;
    return TRUE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => return TRUE;  --| DANS LE DOUTE, NE PAS REMPLACER
  end CONTIENT;

  procedure RETIRE ( LV :FLIST; NOM :STRING ) is             --| L'ELEMENT REMPLACE QUITTE LA FENETRE OUVERTE SUR LE DOSSIER
  begin
    if LV = null then
      return;
    end if;
    for N in LV.all.all.T'RANGE loop
      if not LV.all.all.T( N ).INFO.FLAGS( INVISIBLE )
         and then LV.all.all.T( N ).NAME.S( 1 .. NATURAL( LV.all.all.T( N ).NAME.LEN ) ) = NOM then
        INVALIDE( (LV, N) );
        LV.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;
        LV.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
      end if;
    end loop;
  end RETIRE;

  function OUVERT_DANS ( LV :FLIST; NOM :STRING ) return BOOLEAN is  --| L'ELEMENT DE CE NOM A UNE FENETRE OUVERTE
  begin
    if LV /= null then
      for N in LV.all.all.T'RANGE loop
        if not LV.all.all.T( N ).INFO.FLAGS( INVISIBLE )
           and then LV.all.all.T( N ).NAME.S( 1 .. NATURAL( LV.all.all.T( N ).NAME.LEN ) ) = NOM then
          return LV.all.all.T( N ).INFO.FLAGS( OPENED );
        end if;
      end loop;
    end if;
    return FALSE;
  end OUVERT_DANS;

  function DEMANDE_REMPLACER return BOOLEAN is               --| COMME LE FINDER : "REMPLACER LES ELEMENTS DE MEME NOM ?"
    ICN             : constant ICON_HDL           := GET_ICON( TOOL_UTILS.CAUTION_ICON_ID );
    DLG             : DIALOGS.DIALOG;
    ITEM            : DIALOGS.ITEM_NUM;
  begin
    DIALOGS.PARAM_TEXT( "Remplacer les elements de meme nom par ceux qui sont selectionnes ?" );
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.DRAW_DIALOG( DLG );
    PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), ICN );
    ITEM := DIALOGS.MODAL_DIALOG( DLG );
    DIALOGS.DISPOSE_DIALOG( DLG );
    return DIALOGS."="( ITEM, DIALOGS.OK );
  end DEMANDE_REMPLACER;

  procedure TRANSFERE_UN ( NELT :FELT_IDX; VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is  --| UN ELEMENT DE LS DANS LE DOSSIER VERS : DEPLACE (CAT_MOVE),
    DE              : constant FOLDER             := DOSSIER_DE( (LS, NELT) );  --| OU COPIE D'UN VOLUME A L'AUTRE (L'ORIGINAL RESTE). LV : LA
    NOM             : constant STRING             := LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
    COPIER          : constant BOOLEAN            := PARVOL( DE ) /= PARVOL( VERS );  --| LISTE OUVERTE SUR VERS (OU null) ; PLACER : AU POINT DE
    SUR_PLACE       : constant BOOLEAN            := DE = VERS;  --| DEPOT ; AU_BUREAU : POSE SUR LE BUREAU (RANGE DANS LA RACINE
    FI              : FINFO;                                 --| DE SON VOLUME, MARQUE ON_DESK, SON DOSSIER D'ORIGINE NOTE)
    NOUVEL          : FELT_REF;
  begin
    if ANNULE
       or else ( SUR_PLACE and then LS /= DESKTOP_LIST and then not AU_BUREAU )  --| DEJA DANS CE DOSSIER : RIEN A FAIRE
       or else ( LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) and then not COPIER ) then  --| UN DOSSIER OUVERT NE SE DEPLACE PAS (IL PEUT ETRE COPIE)
      return;
    end if;

    if not SUR_PLACE then
      NOM_PRIS:
      declare
        CI          : CATINFO;
      begin
        CI := GET_CAT_INFO( ":" & NOM, VERS );               --| NAME_ERROR : LE NOM EST LIBRE A L'ARRIVEE
        if not DEMANDE then
          DEMANDE   := TRUE;
          REMPLACER := DEMANDE_REMPLACER;
          ANNULE    := not REMPLACER;
        end if;
        if not REMPLACER
           or else OUVERT_DANS( LV, NOM )                    --| PAS UN DOSSIER QUI A SA FENETRE,
           or else ( CI.ELTTYPE = FOLDER_ELT and then not COPIER and then CONTIENT( CI.IFOL, DE ) ) then  --| NI UN DOSSIER QUI CONTIENT L'ELEMENT
          return;
        end if;
        DETRUIT( NOM, VERS );
        RETIRE( LV, NOM );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;
      end NOM_PRIS;
    end if;

    if COPIER then
      COPIE_FICHIERS.COPIE( NOM, DE, NOM, VERS );
    else
      if not SUR_PLACE then
        CAT_MOVE( ":" & NOM, DE, VERS );                     --| LE DEPLACEMENT SUR LE DISQUE D'ABORD
      end if;
      INVALIDE( (LS, NELT) );                                --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
      LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
      LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
      if LS = DESKTOP_LIST then
        VOLUMES_DU_BUREAU( NELT ) := NO_VOLUME;
      end if;
    end if;
    GET_F_INFO( ":" & NOM, VERS, FI );
    FI.FLAGS( SELECTED )      := FALSE;
    FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
    FI.FLAGS( ON_DESK )       := AU_BUREAU;
    if AU_BUREAU then                                        --| LE DOSSIER D'ORIGINE (POUR LE RANGER PLUS TARD, COMME LE
      begin                                                  --| "PUT AWAY" DU FINDER)
        FI.AWAY_FROM := GET_CAT_INFO( ":", DE ).IFOL;
      exception
        when IO_EXCEPTIONS.NAME_ERROR => FI.AWAY_FROM := 1;
      end;
    end if;
    if PLACER then
      FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
    else
      FI.ICON_LOCUS := (0, 0);                               --| PLACE LIBRE CHOISIE A L'OUVERTURE DU DOSSIER
    end if;
    if LV /= null then                                       --| LE DOSSIER EST OUVERT (OU LE BUREAU) : L'Y AJOUTER
      ADD( FI, NOM, LV, NOUVEL );
      if LV = DESKTOP_LIST then
        VOLUMES_DU_BUREAU( NOUVEL.IDX ) := PARVOL( VERS );
      end if;
      if not PLACER then
        LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=
          NEW_LOC_IN_LIST( LV, NOUVEL.IDX, ZONE_ICONES( PORT_DE( LV ).all.all.O.PORT_RECT ) );
        FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
      end if;
      INVALIDE( NOUVEL );
    end if;
    SET_F_INFO( ":" & NOM, VERS, FI );                       --| LE LIEU DANS LE DOSSIER D'ARRIVEE
    DEPLACES := TRUE;
  exception
    when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => null;  --| REFUSE PAR FILES (DOSSIER DANS SA PROPRE DESCENDANCE,
  end TRANSFERE_UN;                                          --| FICHIER OUVERT) : L'ELEMENT RESTE A SA PLACE

  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is  --| LES ELEMENTS SELECTIONNES DE LS (NI VOLUMES NI CORBEILLE)
  begin                                                      --| VERS LE DOSSIER VERS. PAS DE renames SUR LES ELEMENTS : LES
    for NELT in LS.all.all.T'RANGE loop                      --| ALLOCATIONS PEUVENT DEPLACER LES BLOCS DES LISTES
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
         and then not EST_VOLUME( (LS, NELT) )
         and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
        TRANSFERE_UN( NELT, VERS, LV, PLACER, AU_BUREAU );
      end if;
    end loop;
  end TRANSFERE;

begin
  if LS = null then
    return;
  end if;

  if CIBLE.LST /= null then                                  --| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
    declare                                                  --| OUVERTS, DANS UNE FENETRE OU SUR LE BUREAU)
      NOM           : constant STRING             := CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.S( 1 .. NATURAL( CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.LEN ) );
      LV            : constant FLIST              := LISTE_OUVERTE( CIBLE );
    begin
      if CIBLE.LST = DESKTOP_LIST and then CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
        for NELT in LS.all.all.T'RANGE loop                  --| LA CORBEILLE : CHAQUE ELEMENT VA DANS CELLE DE SON VOLUME ;
          if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )     --| UN VOLUME DU BUREAU EST EJECTE ET DEMONTE (SON ICONE
             and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )  --| DISPARAIT)
             and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
            if EST_VOLUME( (LS, NELT) ) then
              EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => TRUE );
            else
              begin
                TRANSFERE_UN( NELT, CORBEILLE_DE( PARVOL( DOSSIER_DE( (LS, NELT) ) ) ), LV, FALSE, FALSE );
              exception
                when IO_EXCEPTIONS.NAME_ERROR => null;       --| VOLUME SANS CORBEILLE
              end;
            end if;
          end if;
        end loop;
      elsif EST_VOLUME( CIBLE ) then
        TRANSFERE( ROOT_FOLDER( VOLUMES_DU_BUREAU( CIBLE.IDX ) ), LV, FALSE, FALSE );  --| SUR UN VOLUME : DANS SA RACINE
      else
        TRANSFERE( ACCESS_FOLDER( ":" & NOM, DOSSIER_DE( CIBLE ) ), LV, FALSE, FALSE );  --| SUR UN DOSSIER (D'UNE FENETRE OU POSE SUR LE BUREAU)
      end if;
      RECADRE( LV );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;                 --| DOSSIER INTROUVABLE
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

    elsif LD = DESKTOP_LIST then                             --| POSER SUR LE BUREAU LES ELEMENTS D'UNE FENETRE : ILS SONT
      TRANSFERE( ROOT_FOLDER( PARVOL( LS.all.all.E.FOLD ) ), DESKTOP_LIST, TRUE, TRUE );  --| RANGES DANS LA RACINE DE LEUR VOLUME, MARQUES ON_DESK

    elsif LD /= null then                                    --| DANS LA FENETRE D'UN AUTRE DOSSIER (OU DE LA CORBEILLE) :
      TRANSFERE( LD.all.all.E.FOLD, LD, TRUE, FALSE );       --| LES ELEMENTS Y SONT POSES AU POINT DE DEPOT
    end if;
  end if;

  RECADRE( LS );
  RECADRE( LD );
  if DEPLACES then
    declare
      V             : VOLUME                      := FIRST_VOLUME;
    begin
      while V /= NO_VOLUME loop                              --| IL Y A PEUT-ETRE DE QUOI VIDER LA CORBEILLE
        begin
          declare
            C       : constant CATINFO            := GET_CAT_INFO( ":", CORBEILLE_DE( V ), 1 );  --| END_ERROR : CORBEILLE VIDE
          begin
            ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
          end;
        exception
          when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
        end;
        V := NEXT_VOL( V );
      end loop;
    end;
  end if;
  SET_PORT( SAVE_PORT );
end       DEPLACE_ELEMENTS;
```


## 3e.7 Ouverture, Informations, renommage, Eject, Initialize

`src/finder/finder_code-lists.adb`, ligne 1079 après le lot 3d. **Ancre :** `BUILD_DIR_LIST … DIR_NAME : constant STRING := …`

Bloc à remplacer :
```ada
      PARENT_FOLD   : constant FOLDER   := PARENT_LIST.all.all.E.FOLD;  --| DOSSIER DE LA LISTE PARENTE (NO_FOLDER POUR LE BUREAU)
```
Bloc à insérer :
```ada
      PARENT_FOLD   : constant FOLDER             := DOSSIER_DE( (PARENT_LIST, DIR_IDX) );  --| DOSSIER QUI CONTIENT L'ELEMENT OUVERT (NO_FOLDER : UN VOLUME)
```

`src/finder/finder_code-lists.adb`, ligne 1831 après le lot 3d. **Ancre :** `OUVRE_INFO … NOM : constant STRING := FLE.NAME.S( 1 .. NATURAL( FLE.NAME.LEN ) );`

Bloc à remplacer :
```ada
    FOLD            : constant FOLDER             := EL.LST.all.all.E.FOLD;  --| NO_FOLDER POUR LE BUREAU
```
Bloc à insérer :
```ada
    FOLD            : constant FOLDER             := DOSSIER_DE( EL );  --| NO_FOLDER POUR UN VOLUME DU BUREAU
```

`src/finder/finder_code-lists.adb`, ligne 1899 après le lot 3d. **Ancre :** `OUVRE_INFO … end;`

Bloc à remplacer :
```ada
      CHN_LIEU := CADRE( LIEU_DE( FOLD ), 64 );
```
Bloc à insérer :
```ada
      if EL.LST /= DESKTOP_LIST then                         --| UN ELEMENT POSE SUR LE BUREAU : "Bureau"
        CHN_LIEU := CADRE( LIEU_DE( FOLD ), 64 );
      end if;
```

`src/finder/finder_code-edit_cmds.adb`, lignes 206–209 après le lot 3d. **Ancre :** `FIN_EDITION_NOM … begin`

Bloc à remplacer :
```ada
        if FI.ICON_ID = TOOL_UTILS.DISK_ICON_ID then
          FILES.RENAME( ":", NEW_NAME, ROOT_FOLDER( VOLUMES_DU_BUREAU( ELT_EN_EDITION.IDX ) ) );  --| UN VOLUME : ":" DANS SA RACINE
        else
          FILES.RENAME( ':' & NOM, NEW_NAME, ELT_EN_EDITION.LST.all.all.E.FOLD );  --| UN ELEMENT PAR ":NOM" DANS LE DOSSIER DE SA LISTE
```
Bloc à insérer :
```ada
        if EST_VOLUME( ELT_EN_EDITION ) then
          FILES.RENAME( ":", NEW_NAME, ROOT_FOLDER( VOLUMES_DU_BUREAU( ELT_EN_EDITION.IDX ) ) );  --| UN VOLUME : ":" DANS SA RACINE
        else
          FILES.RENAME( ':' & NOM, NEW_NAME, DOSSIER_DE( ELT_EN_EDITION ) );  --| UN ELEMENT PAR ":NOM" DANS SON DOSSIER
```

`src/finder/finder_code-cleanup_cmds.adb`, lignes 99–100 après le lot 3d. **Ancre :** `TRAITE_CMD_EJECTER … begin`

Bloc à remplacer :
```ada
        if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE ) and then not FI.FLAGS( IS_OFF_LINE )
           and then FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
```
Bloc à insérer :
```ada
        if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE ) and then not FI.FLAGS( IS_OFF_LINE )
           and then EST_VOLUME( (DESKTOP_LIST, NELT) ) then  --| LES VOLUMES SEULEMENT (PAS LES ELEMENTS POSES SUR LE BUREAU)
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 189 après le lot 3d. **Ancre :** `TRAITE_CMD_INITIALISER … begin`

Bloc à remplacer :
```ada
      if V /= NO_VOLUME and then V /= BOOT_VOL
```
Bloc à insérer :
```ada
      if V /= NO_VOLUME and then V /= BOOT_VOL and then EST_VOLUME( (DESKTOP_LIST, NELT) )
```


## 3e.8 Banc d'essai (`scripts/essai_x11.sh`)

- **`bureau_pose`** : un dossier tiré d'une fenêtre sur le bureau, la fenêtre fermée, le dossier rouvert. Puis le volume est éjecté (le dossier se grise) et réinséré ; la fenêtre du volume ne montre pas le dossier ; enfin il est remis dans la fenêtre.
- **`remplacer`** : « Sans titre » est tiré sur « Sans titre 2 », qui contient déjà un « Sans titre » : la question est posée, OK remplace.
- Les deux scénarios sont ajoutés à la liste du `README.md`.
- Hors dépôt, un sixième essai de persistance : un dossier posé sur le bureau y est retrouvé à sa place après l'arrêt, et la fenêtre du volume ne le montre pas.

## Essais

| Essai | Résultat |
|---|---|
| les 26 scénarios du Finder (dont `bureau_pose`, `remplacer`) | vivants, sans exception ni alerte d'erreur système ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis (le résumé en compte 63 : l'invite disquette partage une ligne avec un « OK ») ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f et 3e | codes 0 ; le dossier posé sur le bureau est retrouvé à sa place |
| icône grisée par-dessus la fenêtre (persistance du lot 2f) | disparue |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3e appliqués | sources, scripts et documents identiques à ma branche |

## Ce qui n'est pas fait

- **La Corbeille pleine** (icône bombée). Il faut une ressource `ICON` de plus dans la ROM, dont la cartographie (indices et compte) serait à reprendre ; et une icône dessinée pour KALINDA, pas copiée de celle d'Apple.
- **La fenêtre Corbeille sur tous les volumes.** Une liste n'a qu'un dossier (`FOLD`). Il faudrait, comme pour le bureau, le dossier de chaque élément.
- **« Ranger » (Put Away)** : `AWAY_FROM` est noté, la commande n'existe pas encore.
- **Le remplacement est définitif**, comme sur le Macintosh : l'élément remplacé ne passe pas par la Corbeille.
