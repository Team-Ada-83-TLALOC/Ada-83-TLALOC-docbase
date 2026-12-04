# KALINDA — Lot 3d : dialogues et alertes en service, Initialize, défauts signalés

Base : lot 3c appliqué. Patch : `KALINDA_LOT_3D.patch`, 12 fichiers (+235 / −220 lignes).

Les numéros de ligne se rapportent à l'état après le lot 3c. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- LF : `kalinda-dialogs-impl.adb`, `kalinda-disk_init-impl.adb` ;
- CRLF : les autres ;
- ISO-8859-1 : `kalinda-files-impl.adb`, `kalinda-dialogs-impl.adb`, `finder_code-cleanup_cmds.adb`.

## Objet

Le gestionnaire de dialogues existait déjà en grande partie. Il n'était appelé nulle part, sauf par l'initialisation d'un disque illisible, et il ne marchait pas. Ce lot le met en service dans le Finder :
- Initialize ;
- l'alerte « nom déjà pris » ;
- l'alerte d'erreur système, qui remplace l'arrêt sur exception.

Les trois défauts que tu as signalés sont corrigés, et deux d'entre eux avaient une cause plus profonde qu'il n'y paraissait. La grille de rangement passe à 80 points.

| Domaine | Avant | Après |
|---|---|---|
| **Icône de disque brouillée** à l'insertion de FB | ① `DI_BADMOUNT` (disque illisible) détruisait l'icône rendue par `GET_ICON`, qui est la ressource `ICON` partagée : toutes les icônes de disque se traçaient ensuite dans une mémoire libérée. ② FB, copie de FA (même nom, même date), était pris pour FA déjà monté, et l'icône de FA était ajoutée une seconde fois au bureau | ① l'icône n'est plus détruite. ② une copie en ligne dans l'autre lecteur est un autre volume ; les éléments du bureau désignent leur volume par sa référence, et non plus par son nom |
| **`kalinda-text_edit-impl.adb:580`** (`CONSTRAINT_ERROR`) | `INSERTPOS_TOUCHEE` lisait le caractère qui suit la fin du texte quand le texte remplissait sa table | lecture bornée (`CAR_EN`) |
| **Le point d'insertion ne clignote pas** | `CARET_DERN_MAJ` n'était pas initialisé : 0, c'est-à-dire l'an 2150 pour GNAT. L'intervalle de `TE_IDLE` restait négatif | initialisé à l'horloge ; clignote aussi dans les champs de saisie des dialogues |
| Marges noires de part et d'autre d'un nom en édition (Nouveau dossier) | les 3 points de marge de la sélection n'étaient pas effacés | effacés |
| Textes des dialogues coupés au milieu des mots | `DEFAULT_WORD_BREAK` testait deux fois `'A'..'Z'` : chaque minuscule « cassait » | `'a'..'z'` |
| **Initialize** (menu Cleanup) | sans effet : il parcourait les « morceaux » de la liste du bureau, structure Pascal disparue. L'article n'était jamais autorisé pour un second disque | confirmation, nom, démontage, initialisation (`DISK_INIT.DI_ZERO`), remontage |
| Alertes | le stade 0 ne dessinait pas la boîte (`BOX_DRWN` faux) ; un retour au clavier bloquait l'alerte (`FLASH_OK_BUTTON` attendait un relâchement de bouton) ; `MODAL_DIALOG` lisait `HIT` sans valeur quand le filtre traitait l'événement | boîte dès la première fois ; retour = OK, bouton allumé 8 tops ; réponse du filtre prise en compte |
| Nom déjà pris | refus muet | alerte « Ce nom est déjà pris. Veuillez en choisir un autre. » |
| **Exception dans le Finder** | arrêt du système (message de GNAT) | alerte d'erreur système : OK reprend, Annuler arrête comme avant |
| Grille de rangement | 64 points | 80 points |

![Disque illisible puis initialisé, Initialize de FB, alerte « nom déjà pris »](KALINDA_LOT_3D_dialogues.png)

---

## 3d.1 Grille de rangement à 80 points (`finder_code-lists.adb`)

`src/finder/finder_code-lists.adb`, ligne 143 après le lot 3c. **Ancre :** `VGRID : constant SHORT := 50;`

Bloc à remplacer :
```ada
        HGRID                 : constant SHORT              := 64;
```
Bloc à insérer :
```ada
        HGRID       : constant SHORT              := 80;     --| PAS HORIZONTAL (ETAIT 64 : UN NOM COMME "Sans titre 2" LE
                                                             --| DEPASSAIT, ET LA PLACE SUIVANTE ETAIT SAUTEE)
```


## 3d.2 TextEdit (`kalinda-text_edit-impl.adb`)

**Clignotement.** `TE_IDLE` compare l'horloge à la date du dernier clignotement, qui n'était jamais initialisée.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 100 après le lot 3c. **Ancre :** `CARET_INTERVAL : DURATION := 0.5;`

Bloc à remplacer :
```ada
  CARET_DERN_MAJ              : CALENDAR.TIME;
```
Bloc à insérer :
```ada
  CARET_DERN_MAJ    : CALENDAR.TIME               := CALENDAR.CLOCK;  --| INITIALISE : NON INITIALISE (0, L'AN 2150 DE GNAT), L'INTERVALLE
                                                             --| DE TE_IDLE RESTAIT NEGATIF ET LE TRAIT NE CLIGNOTAIT JAMAIS
```

**Coupure des mots** (sert aussi au double-clic sur un mot) :

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 116 après le lot 3c. **Ancre :** `return not (`

Bloc à remplacer :
```ada
          (C in 'A'..'Z')                                    --| LES MINUSCULES
```
Bloc à insérer :
```ada
          (C in 'a'..'z')                                    --| LES MINUSCULES (ETAIT 'A'..'Z' : CHAQUE MINUSCULE CASSAIT, ET
                                                             --| LES TEXTES DES DIALOGUES ETAIENT COUPES AU MILIEU DES MOTS)
```

**Point d'insertion touché en fin de texte** (ligne 580) :
- `INSERTPOS_TOUCHEE` lit le caractère suivant par `CAR_EN` ;
- au-delà du texte, `CAR_EN` rend un retour, qui arrête la recherche sur la fin du texte, comme avant.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 547 après le lot 3c. **Ancre :** `TXT : STRS.OBJET renames TER.H_TEXT.all.all;`

Bloc à remplacer :
```ada
    TXT             : STRS.OBJET        renames  TER.H_TEXT.all.all;
```
Bloc à insérer :
```ada
    TXT             : STRS.OBJET        renames  TER.H_TEXT.all.all;

    function CAR_EN ( I :INSERT_POS ) return CHARACTER is    --| LE CARACTERE QUI SUIT LA POSITION I ; UN RETOUR AU-DELA DU
    begin                                                    --| TEXTE (T( I + 1 ) LEVAIT CONSTRAINT_ERROR QUAND LE TEXTE
      if I < TXT.E then                                      --| REMPLISSAIT SA TABLE)
        return TXT.T( I + 1 );
      end if;
      return ASCII.CR;
    end CAR_EN;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 562 après le lot 3c. **Ancre :** `IC : INSERT_POS := ICARDEBUTLGN;`

Bloc à remplacer :
```ada
      C                       : CHARACTER         := TXT.T( IC +1 );
```
Bloc à insérer :
```ada
      C             : CHARACTER                   := CAR_EN( IC );
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 580 après le lot 3c. **Ancre :** `IC := IC + 1;`

Bloc à remplacer :
```ada
          C  := TXT.T( IC +1 );
```
Bloc à insérer :
```ada
          C  := CAR_EN( IC );
```


## 3d.3 Les volumes du bureau désignés par leur référence

**`FILES.MOUNT`** reconnaît un volume déjà connu à son nom et à sa date de création. C'est juste pour un disque éjecté que l'on réinsère. En revanche, un volume **en ligne dans l'autre lecteur** avec le même nom et la même date est une copie du disque : il est monté comme un autre volume. C'est le cas du banc, où FB est une copie de FA.

`src/impl_sys/kalinda-files-impl.adb`, lignes 922–925 après le lot 3c. **Ancre :** `MOUNT … then`

Bloc à remplacer :
```ada
        if VCB( V_PARCOURS ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then  --| VOLUME EJECTE QUE L'ON REINSERE : IL ETAIT RENDU TEL QUEL,
          REMET_EN_LIGNE( V_PARCOURS );                      --| ARBRES FERMES ET CARTOGRAPHIE RENDUE
        end if;
        return V_PARCOURS;                                   --| RETOURNER LE VOLUME TROUVE
```
Bloc à insérer :
```ada
        if VCB( V_PARCOURS ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then  --| VOLUME EJECTE QUE L'ON REINSERE : IL ETAIT RENDU TEL QUEL,
          REMET_EN_LIGNE( V_PARCOURS );                      --| ARBRES FERMES ET CARTOGRAPHIE RENDUE
          return V_PARCOURS;
        elsif DEVICES."="( VCB( V_PARCOURS ).PERIPH, PER ) then  --| LE MEME DISQUE, DEJA MONTE DANS CE LECTEUR
          return V_PARCOURS;
        end if;                                              --| EN LIGNE DANS L'AUTRE LECTEUR : C'EST UNE COPIE DU DISQUE
                                                             --| (MEME NOM, MEME DATE), MONTEE COMME UN AUTRE VOLUME ; ELLE
                                                             --| ETAIT CONFONDUE AVEC L'ORIGINAL, DONT L'ICONE ETAIT AJOUTEE
                                                             --| UNE SECONDE FOIS AU BUREAU
```

**Le Finder** retrouvait le volume d'un élément du bureau par son nom (`VOLNAMED`, chemins `"NOM:"`). Deux disques nommés tous deux « SANS TITRE » se confondaient alors. Deux tableaux sont introduits :
- `VOLUMES_DU_BUREAU` donne le volume de chaque élément du bureau ;
- `PERIPHERIQUES` donne le lecteur de chaque volume monté, pour Initialize.

Les chemins `"NOM:"` deviennent `":"` dans `ROOT_FOLDER` du volume.

Le premier volume monté est celui de démarrage. Le test sur `NEXT_VOL` dépendait de l'ordre de la liste des volumes.

`src/finder/finder_code.adb`, ligne 451 après le lot 3c. **Ancre :** `BOOT_VOL : VOLUME := NO_VOLUME;`

Bloc à remplacer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
```
Bloc à insérer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
  VOLUMES_DU_BUREAU           : array( FELT_IDX ) of VOLUME := ( others => NO_VOLUME );  --| LE VOLUME DE CHAQUE ELEMENT DU BUREAU (VOLNAMED CONFONDAIT
                                                             --| DEUX DISQUES DE MEME NOM : "SANS TITRE" ET "SANS TITRE")
  PERIPHERIQUES     : array( VOLUME ) of PERIPHERAL         := ( others => NO_PERIPHERAL );  --| LE LECTEUR DE CHAQUE VOLUME MONTE (POUR INITIALIZE)
```

`src/finder/finder_code.adb`, ligne 476 après le lot 3c. **Ancre :** `POST_MOUNT … begin`

Bloc à remplacer :
```ada
  if NEXT_VOL( FIRST_VOLUME ) = NO_VOLUME then BOOT_VOL := VOL; end if;  --| UN SEUL VOLUME, CELUI DE BOOT
```
Bloc à insérer :
```ada
  if BOOT_VOL = NO_VOLUME then BOOT_VOL := VOL; end if;      --| LE PREMIER VOLUME MONTE EST CELUI DE DEMARRAGE (LE TEST DE
                                                             --| NEXT_VOL DEPENDAIT DE L'ORDRE DE LA LISTE DES VOLUMES)
```

`src/finder/finder_code.adb`, lignes 478–495 après le lot 3c. **Ancre :** `POST_MOUNT … if NEXT_VOL( FIRST_VOLUME ) = NO_VOLUME then BOOT_VOL := VOL; end if;`

Bloc à remplacer :
```ada
  CHERCHE_HORS_LIGNE:                                        --| UN VOLUME EJECTE GARDE SON ELEMENT DU BUREAU, GRISE : ON LE
  declare                                                    --| RETROUVE PAR SON NOM (LE RANG DANS LA LISTE DES VOLUMES SE
    NOM             : FILNAM;                                --| TROMPAIT DES QU'UN VOLUME AVAIT ETE DEMONTE, ET L'INDICATEUR
  begin                                                      --| HORS LIGNE LU DANS GET_VOL_INFO N'ETAIT JAMAIS MIS)
    NAME_OF_VOL( VOL, NOM );
    for N in DESKTOP_LIST.all.all.T'RANGE loop
      declare
        FLE         : FLIST_ELT         renames DESKTOP_LIST.all.all.T( N );
      begin
        if N /= FELT_IDX'FIRST and then FLE.INFO.FLAGS( IS_OFF_LINE ) and then not FLE.INFO.FLAGS( INVISIBLE )
           and then FLE.NAME.S( 1 .. NATURAL( FLE.NAME.LEN ) ) = NOM.S( 1 .. NATURAL( NOM.LEN ) ) then
          ELT_IDX := N;
          REMONTE := TRUE;
          exit;
        end if;
      end;
    end loop;
  end CHERCHE_HORS_LIGNE;
```
Bloc à insérer :
```ada
  CHERCHE_HORS_LIGNE:                                        --| UN VOLUME EJECTE GARDE SON ELEMENT DU BUREAU, GRISE, ET SON
  for N in DESKTOP_LIST.all.all.T'RANGE loop                 --| NUMERO DE VOLUME : MOUNT REND LE MEME A SA REINSERTION
    if VOLUMES_DU_BUREAU( N ) = VOL and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE )
       and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
      ELT_IDX := N;
      REMONTE := TRUE;
      exit;
    end if;
  end loop CHERCHE_HORS_LIGNE;
```

`src/finder/finder_code.adb`, ligne 517 après le lot 3c. **Ancre :** `POST_MOUNT … end NEW_MOUNT_PLACE_ICON;`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  VOLUMES_DU_BUREAU( ELT_IDX ) := VOL;                       --| L'ELEMENT DESIGNE LE VOLUME
```

`src/finder/finder_code.adb`, lignes 745–749 après le lot 3c. **Ancre :** `EXEC_FERMETURE … OFFSET_RECT( R, - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );`

Bloc à remplacer :
```ada
            if ORIG_LST.all.all.E.FOLD = NO_FOLDER then      --| VOLUME DU BUREAU : "NOM:"
              GET_F_INFO( NOM & ':', NO_FOLDER, FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( NOM & ':', NO_FOLDER, FI );
```
Bloc à insérer :
```ada
            if ORIG_LST.all.all.E.FOLD = NO_FOLDER then      --| VOLUME DU BUREAU : ":" DANS SA RACINE
              GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
```

`src/finder/finder_code.adb`, ligne 1738 après le lot 3c. **Ancre :** `DISK_EVENT … end if;`

Bloc à remplacer :
```ada
          if VOL /= NO_VOLUME then POST_MOUNT( VOL ); end if;  --| SI LE MONTAGE A MARCHE SUIVRE LES OPERATIONS BUREAU
```
Bloc à insérer :
```ada
          if VOL /= NO_VOLUME then                           --| SI LE MONTAGE A MARCHE SUIVRE LES OPERATIONS BUREAU
            PERIPHERIQUES( VOL ) := P;                       --| EN NOTANT LE LECTEUR
            POST_MOUNT( VOL );
          end if;
```

**Initialize au menu.** L'article est autorisé pour un volume du bureau autre que celui de démarrage. `PARVOL` du bureau rendait toujours `NO_VOLUME`, donc l'article était toujours autorisé. Dans une fenêtre, l'article est interdit : il porte sur les disques sélectionnés du bureau.

`src/finder/finder_code.adb`, ligne 993 après le lot 3c. **Ancre :** `TRAITE_CLIC … if DINFO.ICON_ID = TOOL_UTILS.DISK_ICON_ID then … end if;`

Bloc à remplacer :
```ada
          if FILES."/=" ( PARVOL ( LE.LST.all.all.E.FOLD ), BOOT_VOL ) then  --| LE VOLUME CHOISI N'EST PAS CELUI DE DEMARRAGE
```
Bloc à insérer :
```ada
          if VOLUMES_DU_BUREAU( LE.IDX ) /= NO_VOLUME        --| UN VOLUME DU BUREAU, AUTRE QUE CELUI DE DEMARRAGE (PARVOL DU
             and then VOLUMES_DU_BUREAU( LE.IDX ) /= BOOT_VOL then  --| BUREAU RENDAIT TOUJOURS NO_VOLUME)
```

`src/finder/finder_code.adb`, lignes 1128–1132 après le lot 3c. **Ancre :** `TRAITE_FENETRE_DOSSIER … end if;`

Bloc à remplacer :
```ada
    if FILES."/=" ( FILES.PARVOL( LISTE_CONCERNEE.all.all.E.FOLD ), BOOT_VOL ) then  --| LE VOLUME CHOISI N'EST PAS CELUI DE DEMARRAGE
      ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  --| ON PEUT LE FORMATTER
    else
      DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  --| SINON ON NE PEUT PAS LE FORMATTER
    end if;
```
Bloc à insérer :
```ada
    DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  --| INITIALIZE PORTE SUR LES DISQUES SELECTIONNES DU BUREAU
```

**`MOVES`** : éjection et dépôts.

`src/finder/finder_code-moves.adb`, ligne 14 après le lot 3c. **Ancre :** `EJECT_THROW_VOLUME … V : FILES.VOLUME := VOL;`

Bloc à remplacer :
```ada
  NOM               : FILNAM;                                --| LIBERE LE LECTEUR), PUIS FILES.UNMOUNT ; 4. SON ICONE :
```
Bloc à insérer :
```ada
                                                             --| LIBERE LE LECTEUR), PUIS FILES.UNMOUNT ; 4. SON ICONE :
```

`src/finder/finder_code-moves.adb`, ligne 17 après le lot 3c. **Ancre :** `EJECT_THROW_VOLUME … begin`

Bloc à remplacer :
```ada
  NAME_OF_VOL( VOL, NOM );
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```

`src/finder/finder_code-moves.adb`, lignes 45–48 après le lot 3c. **Ancre :** `EJECT_THROW_VOLUME … SET_PORT( GET_W_MGR_PORT );`

Bloc à remplacer :
```ada
  for N in DESKTOP_LIST.all.all.T'RANGE loop
    if N /= FELT_IDX'FIRST and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE )
       and then DESKTOP_LIST.all.all.T( N ).NAME.S( 1 .. NATURAL( DESKTOP_LIST.all.all.T( N ).NAME.LEN ) )
                = NOM.S( 1 .. NATURAL( NOM.LEN ) ) then
```
Bloc à insérer :
```ada
  for N in DESKTOP_LIST.all.all.T'RANGE loop                 --| L'ELEMENT DU VOLUME, PAR SA REFERENCE
    if VOLUMES_DU_BUREAU( N ) = VOL and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
```

`src/finder/finder_code-moves.adb`, ligne 58 après le lot 3c. **Ancre :** `EJECT_THROW_VOLUME … FLAGS( SELECTED ) := FALSE;`

Bloc à remplacer :
```ada
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
```
Bloc à insérer :
```ada
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
        VOLUMES_DU_BUREAU( N ) := NO_VOLUME;                 --| LE NUMERO POURRA SERVIR A UN AUTRE DISQUE
```

`src/finder/finder_code-moves.adb`, lignes 114–117 après le lot 3c. **Ancre :** `ENREGISTRE_LIEU … end if;`

Bloc à remplacer :
```ada
    if FOLD = NO_FOLDER then
      GET_F_INFO( NOM & ':', NO_FOLDER, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( NOM & ':', NO_FOLDER, FI );
```
Bloc à insérer :
```ada
    if FOLD = NO_FOLDER then                                 --| UN VOLUME : ":" DANS SA RACINE
      GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
```

`src/finder/finder_code-moves.adb`, lignes 204–205 après le lot 3c. **Ancre :** `DEPLACE_ELEMENTS … and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then`

Bloc à remplacer :
```ada
                EJECT_THROW_VOLUME( VOLNAMED( LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) ) ),
                                    EJECT => TRUE, UNMOUNT => TRUE );
```
Bloc à insérer :
```ada
                EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => TRUE );
```

`src/finder/finder_code-moves.adb`, ligne 210 après le lot 3c. **Ancre :** `DEPLACE_ELEMENTS … else`

Bloc à remplacer :
```ada
          TRANSFERE( ROOT_FOLDER( VOLNAMED( NOM ) ), LV, FALSE );  --| SUR UN VOLUME : DANS SA RACINE
```
Bloc à insérer :
```ada
          TRANSFERE( ROOT_FOLDER( VOLUMES_DU_BUREAU( CIBLE.IDX ) ), LV, FALSE );  --| SUR UN VOLUME : DANS SA RACINE
```

**Eject**, **ouverture d'un volume**, **Informations** et **renommage d'un volume** :

`src/finder/finder_code-cleanup_cmds.adb`, lignes 101–103 après le lot 3c. **Ancre :** `TRAITE_CMD_EJECTER … and then FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then`

Bloc à remplacer :
```ada
          MOVES.EJECT_THROW_VOLUME( VOLNAMED( DESKTOP_LIST.all.all.T( NELT ).NAME.S(
                                      1 .. NATURAL( DESKTOP_LIST.all.all.T( NELT ).NAME.LEN ) ) ),
                                    EJECT => TRUE, UNMOUNT => FALSE );
```
Bloc à insérer :
```ada
          MOVES.EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => FALSE );
```

`src/finder/finder_code-lists.adb`, ligne 1082 après le lot 3c. **Ancre :** `BUILD_DIR_LIST … if PARENT_FOLD = NO_FOLDER then`

Bloc à remplacer :
```ada
        DIR_FOLDER := ROOT_FOLDER( VOLNAMED( DIR_NAME ) );
```
Bloc à insérer :
```ada
        DIR_FOLDER := ROOT_FOLDER( VOLUMES_DU_BUREAU( DIR_IDX ) );
```

`src/finder/finder_code-lists.adb`, ligne 1854 après le lot 3c. **Ancre :** `OUVRE_INFO … elsif FOLD = NO_FOLDER then … declare`

Bloc à remplacer :
```ada
        V           : constant VOLUME             := VOLNAMED( NOM );
```
Bloc à insérer :
```ada
        V           : constant VOLUME             := VOLUMES_DU_BUREAU( EL.IDX );  --| LE VOLUME DE L'ELEMENT DU BUREAU
```

`src/finder/finder_code-edit_cmds.adb`, ligne 200 après le lot 3c. **Ancre :** `FIN_EDITION_NOM … if FI.ICON_ID = TOOL_UTILS.DISK_ICON_ID then`

Bloc à remplacer :
```ada
          FILES.RENAME( NOM & ':', NEW_NAME, NO_FOLDER );    --| UN VOLUME SE DESIGNE PAR "NOM:"
```
Bloc à insérer :
```ada
          FILES.RENAME( ":", NEW_NAME, ROOT_FOLDER( VOLUMES_DU_BUREAU( ELT_EN_EDITION.IDX ) ) );  --| UN VOLUME : ":" DANS SA RACINE
```


## 3d.4 Initialize (`finder_code-cleanup_cmds.adb`)

`FORMATTAGE` reprend le déroulement de `DI_BADMOUNT` :
1. confirmation (dialogue -2, icône du disque) ;
2. nom du volume (dialogue -3 ; un nom vide donne « Sans titre », un nom long est coupé à 27 caractères comme dans Inside Macintosh) ;
3. `EJECT_THROW_VOLUME` sans éjection : les fenêtres et le fichier `Desktop` sont fermés, le volume démonté, et le disque reste dans le lecteur ;
4. `DISK_INIT.DI_ZERO` sur le lecteur noté au montage ;
5. remontage et `POST_MOUNT`.

`TRAITE_CMD_INITIALISER` prend les volumes sélectionnés du bureau, sauf celui de démarrage et les volumes éjectés.

`src/finder/finder_code-cleanup_cmds.adb`, lignes 123–172 après le lot 3c. **Ancre :** `TRAITE_CMD_RANGER … --_____`

Bloc à remplacer :
```ada
          procedure                     FORMATTAGE                              (VOL: VOLUME) is

  ATTN_EFFACE_STR             : constant STRING   := "Toutes les donnees seront effacees, voulez vous initialiser ?";  --| MESSAGE
  DLG                         : DIALOG;                      --| POUR LES DIALOGUES
  ITEM_HIT                    : ITEM_NUM          := CANCEL;
  ICN_DSK                     : ICON_HDL          := GET_ICON ( TOOL_UTILS.DISK_ICON_ID );
begin

  PARAM_TEXT( ATTN_EFFACE_STR );                             --| CHAINE MESSAGE
  DLG := GET_NEW_DIALOG( -2 );                               --| DIALOGUE TEXTE EDIT OK
  DRAW_DIALOG( DLG );                                        --| DESSINER LE DIALOGUE
  PLOT_ICON  ( ( (H=> 20, V=> 10) , (H=> 52, V=> 42) ), ICN_DSK );  --| AJOUTER L ICONE DISQUE
  ITEM_HIT := MODAL_DIALOG( DLG );                           --| PISTER LA REPONSE
  DISPOSE_DIALOG      ( DLG );                               --| FINI AVEC CE DIALOGUE
  ICNS.DISPOS_HANDLE  ( ICN_DSK );                           --| FINI AVEC L ICONE

  if ITEM_HIT = CANCEL then return; end if;


--  PARAM_TEXT( STR_HDL.all.all.T, "", "", "" );                                                                        --| LA METTRE EN PARAMÃTRE ^0
--  D := GET_NEW_DIALOG( "CAUTIONFORMAT" );                           --| DIALOGUE DE CONFIRMATION
--  ITEM_HIT := MODAL_DIALOG;                                                                                           --| GERER LE DIALOGUE
--  DISPOSE_DIALOG( D );                                              --| ENLEVER LE DIALOGUE
         -- IF ITEM_HIT = OK THEN                                     --| ANNULATION
            -- IF VOL /= NOVOLUME THEN MOVES.EJECTTHROWVOLUME( VOL, EJECT =>FALSE, UNMOUNT =>TRUE ); END IF;  --| SI LE VOLUME ETAIT DEJÃ MONTE, DEMONTER SANS EJECTION
            -- PACKS.DISKINIT.DIZERO( STREAMFILEACCESS( VOLPERIPHERAL( VOL ) ) );
            -- POSTMOUNT( VOL );
         -- END IF;
end;


--______________________________________________________________________________________________________________________

          procedure                     TRAITE_CMD_INITIALISER                            is

  FL      : FLIST   := DESKTOP_LIST;
begin
  while PARVOL( FL.all.all.E.FOLD ) /= NO_VOLUME loop        --| PARCOURIR TOUS LES VOLUMES MONTES (QUI ONT LEUR PROPRE MORCEAU)
    declare
      FI            : FINFO;
    begin
      GET_F_INFO( "", FL.all.all.E.FOLD, FI );
      if FI.FLAGS( SELECTED ) then
        FORMATTAGE( PARVOL( FL.all.all.E.FOLD ) );           --| S'IL EST SELECTIONNE, DEMANDER SI L'ON VEUT FORMATTER LE VOLUME
      end if;
    end;
    FL:= FL.all.all.NEXT;                                    --| PASSER AU MORCEAU SUIVANT
   end loop;

end       TRAITE_CMD_INITIALISER;
```
Bloc à insérer :
```ada
          procedure                     FORMATTAGE                              ( VOL :VOLUME )
is                                                           --| INITIALISER UN VOLUME MONTE (INITIALIZE) : CONFIRMATION, PUIS
  P                 : constant PERIPHERAL         := PERIPHERIQUES( VOL );  --| NOM ; LE VOLUME EST ALORS DEMONTE (SES FENETRES FERMEES), LE
  NOM_VOL           : FILNAM;                                --| DISQUE INITIALISE PAR DISK_INIT, PUIS REMONTE
  DLG               : DIALOG;
  ITEM_HIT          : ITEM_NUM;
  ICN_DSK           : ICON_HDL                    := GET_ICON( TOOL_UTILS.DISK_ICON_ID );  --| UNE RESSOURCE PARTAGEE : NE PAS LA DETRUIRE
  NOUVEAU           : STR255;
begin
  if P = NO_PERIPHERAL then
    return;
  end if;
  NAME_OF_VOL( VOL, NOM_VOL );
  PARAM_TEXT( "Toutes les donnees du volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) )
              & """ seront effacees. Voulez-vous l'initialiser ?" );
  DLG := GET_NEW_DIALOG( -2 );                               --| TEXTE, OK, ANNULER
  DRAW_DIALOG( DLG );
  PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), ICN_DSK );  --| L'ICONE DU DISQUE
  ITEM_HIT := MODAL_DIALOG( DLG );
  DISPOSE_DIALOG( DLG );
  if ITEM_HIT /= OK then
    return;
  end if;

  PARAM_TEXT( "Nom du volume initialise :" );
  DLG := GET_NEW_DIALOG( -3 );                               --| ICONE, TEXTE, CHAMP DE SAISIE, OK
  DRAW_DIALOG( DLG );
  ITEM_HIT := MODAL_DIALOG( DLG );
  declare
    TYP             : ITEM_TYPE;
    ACTIF           : BOOLEAN;
    H               : MEMORY.HDL;
    BOITE           : RECT;
  begin
    GET_D_ITEM( DLG, 2, TYP, ACTIF, H, BOITE );              --| LE CHAMP DE SAISIE
    GET_I_TEXT( H, NOUVEAU );
  end;
  DISPOSE_DIALOG( DLG );
  if NOUVEAU.LEN = 0 then                                    --| UN NOM VIDE : LE NOM PAR DEFAUT
    NOUVEAU.S( 1 .. 10 ) := "Sans titre";
    NOUVEAU.LEN := 10;
  elsif NOUVEAU.LEN > 27 then                                --| 27 CARACTERES POUR UN VOLUME (INSIDE MACINTOSH)
    NOUVEAU.LEN := 27;
  end if;

  MOVES.EJECT_THROW_VOLUME( VOL, EJECT => FALSE, UNMOUNT => TRUE );  --| FENETRES FERMEES, Desktop FERME, VOLUME DEMONTE (LE DISQUE
  DISK_INIT.DI_ZERO( P, NOUVEAU.S( 1 .. NATURAL( NOUVEAU.LEN ) ) );  --| RESTE DANS LE LECTEUR), PUIS INITIALISE
  declare
    V               : constant VOLUME             := MOUNT( P );
  begin
    if V /= NO_VOLUME then
      PERIPHERIQUES( V ) := P;
      POST_MOUNT( V );
    end if;
  end;

end       FORMATTAGE;


--______________________________________________________________________________________________________________________

          procedure                     TRAITE_CMD_INITIALISER
is                                                           --| LES VOLUMES SELECTIONNES DU BUREAU, SAUF CELUI DE DEMARRAGE
begin                                                        --| (LE REMONTAGE AJOUTE UN ELEMENT AU BUREAU, HORS DE LA BOUCLE)
  for NELT in DESKTOP_LIST.all.all.T'RANGE loop
    declare
      V             : constant VOLUME             := VOLUMES_DU_BUREAU( NELT );
    begin
      if V /= NO_VOLUME and then V /= BOOT_VOL
         and then DESKTOP_LIST.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not DESKTOP_LIST.all.all.T( NELT ).INFO.FLAGS( IS_OFF_LINE ) then
        FORMATTAGE( V );
      end if;
    end;
  end loop;

end       TRAITE_CMD_INITIALISER;
```


## 3d.5 L'icône du disque est une ressource partagée (`kalinda-disk_init-impl.adb`)

`GET_ICON` rend la ressource `ICON` elle-même, comme `GetIcon` sur le Macintosh. La détruire après le dialogue libérait la mémoire que le bureau et les dialogues continuaient à tracer. C'est l'icône brouillée à l'insertion d'un disque neuf.

`src/impl_sys/kalinda-disk_init-impl.adb`, ligne 54 après le lot 3c. **Ancre :** `DI_BADMOUNT … ITEM : ITEM_NUM;`

Bloc à remplacer :
```ada
  ICN_DSK           : ICON_HDL          := GET_ICON ( TOOL_UTILS.DISK_ICON_ID );
```
Bloc à insérer :
```ada
  ICN_DSK           : ICON_HDL                    := GET_ICON ( TOOL_UTILS.DISK_ICON_ID );  --| LA RESSOURCE ICON PARTAGEE : NE PAS LA DETRUIRE (LA DETRUIRE
                                                             --| BROUILLAIT ENSUITE TOUTES LES ICONES DE DISQUE)
```

`src/impl_sys/kalinda-disk_init-impl.adb`, ligne 83 après le lot 3c. **Ancre :** `DI_BADMOUNT … end if;`

Bloc à remplacer :
```ada
  ICNS.DISPOS_HANDLE( ICN_DSK );                             --| FINI AVEC L ICONE
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```


## 3d.6 Dialogues et alertes (`kalinda-dialogs-impl.adb`, `kalinda-resources-impl.adb`, `finder_code-edit_cmds.adb`)

**`FLASH_OK_BUTTON`** : `WAIT_MOUSE_UP` ne rend jamais faux après un retour tapé au clavier.

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 412–414 après le lot 3c. **Ancre :** `FLASH_OK_BUTTON … HILITE_CONTROL ( C, CONTROLS.BUTTON_OR_BOX );`

Bloc à remplacer :
```ada
      while EVENTS.WAIT_MOUSE_UP loop
null; --        DELAY ( 0.1 );                               --| ATTENDRE UN DIXIEME DE SECONDE ENVIRON
      end loop;
```
Bloc à insérer :
```ada
      delay 0.13;                                            --| 8 TOPS COMME LE MACINTOSH (LA BOUCLE SUR WAIT_MOUSE_UP NE
                                                             --| SE TERMINAIT PAS POUR UN RETOUR AU CLAVIER : L'ALERTE
                                                             --| RESTAIT BLOQUEE, LE BOUTON OK ALLUME)
```

**`MODAL_DIALOG`** :
- sans événement, le point d'insertion du champ de saisie clignote ;
- quand le filtre traite l'événement, c'est la réponse : avec le filtre standard, un retour vaut OK.

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 441 après le lot 3c. **Ancre :** `MODAL_DIALOG … GET_NEXT_EVENT ( EVERY_EVENT - KEY_UP - DISK_EVENT, EVT );`

Bloc à remplacer :
```ada
    if EVT.WHAT /= NULL_EVENT then
```
Bloc à insérer :
```ada
    if EVT.WHAT = NULL_EVENT then                            --| RIEN : LE TRAIT D'INSERTION DU CHAMP DE SAISIE CLIGNOTE
      if D.all.all.E.EDIT_OPEN then
        TE_IDLE( D.all.all.E.TEXT_H );
      end if;
    else
```

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 446 après le lot 3c. **Ancre :** `MODAL_DIALOG … for MY_FILTER use at FILTER;`

Bloc à remplacer :
```ada
        GOT, HIT    : BOOLEAN;
```
Bloc à insérer :
```ada
        GOT         : BOOLEAN;
        HIT         : BOOLEAN                     := FALSE;  --| ETAIT LU SANS VALEUR QUAND LE FILTRE TRAITAIT L'EVENEMENT
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 449–451 après le lot 3c. **Ancre :** `MODAL_DIALOG … MY_FILTER ( D, EVT, I_HIT, GOT );`

Bloc à remplacer :
```ada
        if not GOT then                                      --| SI L'EVENEMENT N'A PAS ETE TRAITE
          DIALOG_SELECT ( EVT, D, I_HIT, HIT );              --| CONTINUER LE TRAITEMENT STANDARD
        end if;
```
Bloc à insérer :
```ada
        if GOT then                                          --| LE FILTRE A TRAITE L'EVENEMENT (RETOUR : OK) : C'EST LA
          HIT := TRUE;                                       --| REPONSE (INSIDE MACINTOSH, ModalDialog)
        else                                                 --| SINON LE TRAITEMENT STANDARD
          DIALOG_SELECT ( EVT, D, I_HIT, HIT );
        end if;
```

**Alerte -1** (texte, OK) : au stade 0, elle ne faisait que biper.

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1616 après le lot 3c. **Ancre :** `DLG_ST_OK … STAGES => (`

Bloc à remplacer :
```ada
                              0=> (TRUE, FALSE, 1),
```
Bloc à insérer :
```ada
                              0=> (TRUE, TRUE, 1),           --| LA BOITE DES LA PREMIERE FOIS (AU STADE 0, L'ALERTE NE FAISAIT
                                                             --| QUE BIPER : "CE NOM EST DEJA PRIS" RESTAIT MUET)
```

**Nom déjà pris.** `RENAME` lève `USE_ERROR` (`dupFNErr`). L'ancien nom est rétabli, puis une alerte le dit, comme le Finder du Macintosh.

`src/finder/finder_code-edit_cmds.adb`, ligne 186 après le lot 3c. **Ancre :** `FIN_EDITION_NOM … FI : FINFO renames FLE.INFO;`

Bloc à remplacer :
```ada
    ANCIEN_NOM      : FILNAM            := FLE.NAME;         --| CONSERVER L'ANCIEN NOM POUR LE RENOMMAGE
```
Bloc à insérer :
```ada
    ANCIEN_NOM      : FILNAM            := FLE.NAME;         --| CONSERVER L'ANCIEN NOM POUR LE RENOMMAGE
    NOM_PRIS        : BOOLEAN                     := FALSE;  --| REFUS POUR UN NOM DEJA PRIS : UNE ALERTE LE DIT
```

`src/finder/finder_code-edit_cmds.adb`, lignes 205–206 après le lot 3c. **Ancre :** `FIN_EDITION_NOM … exception`

Bloc à remplacer :
```ada
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>  --| NOM DEJA PRIS OU INCORRECT :
          ACCEPTE := FALSE;                                  --| L'ANCIEN NOM EST CONSERVE
```
Bloc à insérer :
```ada
        when IO_EXCEPTIONS.USE_ERROR =>                      --| NOM DEJA PRIS (dupFNErr) :
          ACCEPTE  := FALSE;                                 --| L'ANCIEN NOM EST CONSERVE
          NOM_PRIS := TRUE;
        when IO_EXCEPTIONS.NAME_ERROR =>                     --| NOM INCORRECT
          ACCEPTE := FALSE;
```

`src/finder/finder_code-edit_cmds.adb`, ligne 234 après le lot 3c. **Ancre :** `FIN_EDITION_NOM … SET_W_TITLE ( FI.WIN, NEW_NAME );`

Bloc à remplacer :
```ada
    end if;
```
Bloc à insérer :
```ada
    end if;
    if NOM_PRIS then                                         --| COMME LE FINDER : "CE NOM EST DEJA PRIS..."
      DIALOGS.PARAM_TEXT( "Ce nom est deja pris. Veuillez en choisir un autre." );
      declare
        INUTILE     : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
    end if;
```


## 3d.7 Erreur système (`finder_code.adb`, `kalinda-dialogs-impl.adb`)

Le traitement d'un événement est un bloc avec traite-exception, en Ada 83. Une exception y affiche l'alerte d'erreur système, l'équivalent du « Sorry, a system error occurred » du Macintosh, avec l'icône stop et le nom de l'exception :
- **OK** reprend la boucle d'événements ;
- **Annuler** relève l'exception, qui remonte à `SYSTEME` comme avant (arrêt, message de GNAT).

Le nom est celui de l'exception prédéfinie : Ada 83 ne donne pas le nom d'une exception quelconque. La console garde une trace (`FINDER : EXCEPTION …`). L'essai a été fait avec un `raise` temporaire dans Clean window : l'alerte s'affiche, OK reprend, et un nouveau dossier se crée ensuite normalement.

`src/finder/finder_code.adb`, ligne 1554 après le lot 3c. **Ancre :** `FINDER … SCRAPSTR : constant STRING := "Presse-papier";`

Bloc à remplacer :
```ada
  SCRAPSTR          : constant STRING   := "Presse-papier";
```
Bloc à insérer :
```ada
  SCRAPSTR          : constant STRING   := "Presse-papier";

  function REPRISE ( NOM :STRING ) return BOOLEAN is         --| UNE EXCEPTION A INTERROMPU LE TRAITEMENT D'UN EVENEMENT : COMME
    STOP            : constant ICON_HDL           := GET_ICON( TOOL_UTILS.ALERT_ICON_ID );  --| LE "SORRY, A SYSTEM ERROR OCCURRED" DU MACINTOSH, UNE ALERTE
    DLG             : DIALOGS.DIALOG;                        --| PROPOSE DE REPRENDRE (OK) OU D'ARRETER (ANNULER, L'EXCEPTION
    ITEM            : DIALOGS.ITEM_NUM;                      --| REMONTE ALORS JUSQU'A SYSTEME COMME AVANT)
  begin
    PUT_LINE( "FINDER : EXCEPTION " & NOM );                 --| TRACE DANS LA CONSOLE
    GLOBALES.CARET_MENU_STOPPED := FALSE;                    --| L'EXCEPTION A PU SURVENIR DANS UN MENU
    HILITE_MENU( 0 );
    SET_PORT( GET_W_MGR_PORT );
    DIALOGS.PARAM_TEXT( "Une erreur systeme s'est produite (" & NOM & "). OK : reprendre ; Annuler : arreter." );
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.DRAW_DIALOG( DLG );
    PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), STOP );
    ITEM := DIALOGS.MODAL_DIALOG( DLG );
    DIALOGS.DISPOSE_DIALOG( DLG );
    SET_PORT( GET_W_MGR_PORT );
    return DIALOGS."="( ITEM, DIALOGS.OK );
  end REPRISE;
```

`src/finder/finder_code.adb`, ligne 1606 après le lot 3c. **Ancre :** `FINDER … GET_NEXT_EVENT( EVERY_EVENT - KEY_UP, EVT );`

Bloc à remplacer :
```ada
      case EVT.WHAT is                                       --| SUIVANT CE QUI SE TROUVE
```
Bloc à insérer :
```ada
      TRAITEMENT:                                            --| LE TRAITEMENT D'UN EVENEMENT ; UNE EXCEPTION L'INTERROMPT
      begin                                                  --| SANS ARRETER LE FINDER SI L'ON CHOISIT DE REPRENDRE
      case EVT.WHAT is                                       --| SUIVANT CE QUI SE TROUVE
```

`src/finder/finder_code.adb`, ligne 1746 après le lot 3c. **Ancre :** `FINDER … when others => null;`

Bloc à remplacer :
```ada
      end case;
```
Bloc à insérer :
```ada
      end case;

      exception
        when CONSTRAINT_ERROR =>        if not REPRISE( "CONSTRAINT_ERROR" ) then raise; end if;
        when PROGRAM_ERROR =>           if not REPRISE( "PROGRAM_ERROR" )    then raise; end if;
        when STORAGE_ERROR =>           if not REPRISE( "STORAGE_ERROR" )    then raise; end if;
        when TASKING_ERROR =>           if not REPRISE( "TASKING_ERROR" )    then raise; end if;
        when others =>                  if not REPRISE( "EXCEPTION" )        then raise; end if;
      end TRAITEMENT;
```

Le détournement des `__gnat_rcheck_*` en assembleur, désactivé dans le gestionnaire de dialogues, est retiré.

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 994–1103 (110 lignes, voir le patch). **Ancre :** `RESET_ALRT_STAGE … end;`

Bloc à insérer à la place :
```ada
--|       LE DETOURNEMENT DES __gnat_rcheck_* ET DE __gnat_raise_exception (PROPRE A GNAT, EN
--|       ASSEMBLEUR, DESACTIVE) EST RETIRE : LE FINDER TRAITE LUI-MEME LES EXCEPTIONS DE SA BOUCLE
--|       D'EVENEMENTS PAR UNE ALERTE (LOT 3D, FINDER_CODE.REPRISE), EN ADA 83.
```


## 3d.8 Édition d'un nom : marges effacées (`finder_code-edit_cmds.adb`)

`src/finder/finder_code-edit_cmds.adb`, ligne 89 après le lot 3c. **Ancre :** `ACTIVER_EDITION_NOM_ELEMENT … RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + LARGEUR_EDITION;`

Bloc à remplacer :
```ada
  ACTIVE_TE_HDL    := TE_NEW ( RNOM, RCADRE );               --| COUPAIT LE TEXTE SAISI, QUI PASSAIT HORS DE LA VUE)
```
Bloc à insérer :
```ada
  ACTIVE_TE_HDL    := TE_NEW ( RNOM, RCADRE );               --| COUPAIT LE TEXTE SAISI, QUI PASSAIT HORS DE LA VUE)
  declare
    MARGES          : RECT                        := RCADRE;  --| LE NOM ET LES MARGES DE 3 POINTS DE SA SELECTION (BOUNDARY) :
  begin                                                      --| L'EDITEUR N'EFFACE QUE LE NOM, ET LES MARGES D'UN NOM
    INSET_RECT( MARGES, ( V => 0, H => -3 ) );               --| SELECTIONNE (NOUVEAU DOSSIER) RESTAIENT NOIRES DE PART ET
    ERASE_RECT( MARGES );                                    --| D'AUTRE DU TEXTE SAISI
  end;
```


## 3d.9 Banc d'essai (`scripts/essai_x11.sh`)

Nouveaux scénarios :
- **`copie_fb`** : FA puis sa copie FB ; un dossier créé dans FB n'apparaît pas dans FA ;
- **`clignotement`** : six captures espacées de 0,3 s pendant l'édition d'un nom ; le trait d'insertion change ;
- **`initialiser`** : Initialize de FB, confirmation, nom « Neuf », volume remonté et ouvert ;
- **`illisible`** : un disque vierge FC est inséré ; le Finder propose de l'initialiser, puis le nomme « Vierge » ; les deux icônes de disque restent intactes.

Scénarios modifiés :
- **`renommer`** : l'alerte « nom déjà pris » se ferme par un retour ;
- **`depots`** et **`ranger`** : le second dossier est en (193, 102) avec la grille de 80 points.

Constante `Y_INITIALISER`, et les scénarios ajoutés à la liste du `README.md`.

## Essais

| Essai | Résultat |
|---|---|
| les 24 scénarios du Finder (dont `copie_fb`, `clignotement`, `initialiser`, `illisible`) | vivants, sans exception ni alerte d'erreur système dans les consoles ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; le résumé en annonce 63, parce que l'invite disquette s'est imprimée sur la même ligne qu'un « OK » ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f | codes 0 |
| alerte d'erreur système | essayée avec un `raise` temporaire (retiré) : alerte, reprise, Finder fonctionnel |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3d appliqués | sources, scripts et documents identiques à ma branche |

## Choix à valider

- **Erreur système : reprendre.** Le Macintosh proposait Restart, et Resume pour les erreurs bénignes. Ici, OK reprend toujours. L'état peut être incohérent (une poignée restée verrouillée, une édition interrompue), mais pour le développement l'alerte et la trace valent mieux qu'un arrêt. Annuler garde l'arrêt.
- **Une copie de disque en ligne est un autre volume.** Une copie éjectée puis réinsérée reprend le volume de l'original éjecté, qui a le même nom et la même date. Le Macintosh distinguait de même les disques par leur date de création.
- **Initialize n'éjecte pas** le disque : il reste dans le lecteur, initialisé et remonté.

## Ce qui reste

- **Retour à la ligne des textes statiques** : la ligne suivante commence par le blanc qui sépare les mots (« … Veuillez en choisir un / ␣autre. »). Le Macintosh le laisse en fin de ligne.
- **L'icône grisée d'un dossier** peut être tracée par-dessus sa fenêtre quand celle-ci recouvre exactement la fenêtre parente (vu au lot 3c ; toujours là).
- **Find, Page Setup et Print**, vides ; le lancement d'applications.
- **Les alertes ne savent pas** qui les a provoquées : pas de `PARAM_TEXT` du nom, l'alerte ne cite pas le dossier.
- **Le gestionnaire de dialogues** : `DLG_CUT`, `DLG_COPY` et `DLG_PASTE` ne sont pas éprouvés ; les dialogues non modaux ne sont pas employés.
