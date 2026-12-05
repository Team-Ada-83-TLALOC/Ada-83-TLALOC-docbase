# KALINDA — Lot 5e : Éjecter dans Standard File, le Bureau suit les enregistrements, et quelques corrections

Base : lot 5d. Patch : `KALINDA_LOT_5E.patch` (`git diff -M lot5d lot5e`), 17 fichiers (+406 / −87 lignes), sans fichier nouveau.

Les numéros de ligne se rapportent à l'état après le lot 5d. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont seulement dans le patch :
- `scripts/essai_x11.sh` : nouveau scénario `ejecter`, et les clics sur les alertes déplacées dans `initialiser`, `illisible` et `remplacer` ;
- `doc/KALINDA_APPLICATIONS.md` : Éjecter, items 1 à 9, filtre et événements nuls, le Bureau qui suit les enregistrements.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5E.patch`.

## Objet

Les quatre insuffisances relevées au lot 5d, et trois défauts trouvés en les traitant.

| | Lot 5d | Lot 5e |
|---|---|---|
| Éjecter dans Standard File | absent | bouton **Éjecter** : le Bureau ferme les fenêtres et le `Desktop` du volume, puis l'éjecte ; le dialogue suit les volumes (éjection, disque inséré) |
| Fenêtre du Bureau après un enregistrement | le document n'y paraissait qu'après fermeture et réouverture | le Bureau **relit ses fenêtres ouvertes** dès qu'un programme change le catalogue |
| Dialogue créé invisible, puis `SHOW_WINDOW` | tracé en partie | tracé en entier ; les modèles de Standard File sont de nouveau invisibles, montrés une fois placés |
| Alertes −1, −2, −3 (« Remplacer ? »…) | en haut à gauche (64, 80) | centrées, au tiers haut de l'écran : au-dessus du dialogue |
| `MODAL_DIALOG` | le filtre ne voyait pas les événements nuls | il les voit, comme le `filterProc` de `ModalDialog` |
| `GET_VOL_INFO` | un volume éjecté paraissait en ligne | l'état hors ligne est celui du volume monté |
| Touche Majuscule (X11) | un événement clavier de caractère nul | aucun événement, comme sur le Macintosh |
| Bonjour | traçait son texte sans effacer | efface la région à mettre à jour |

![Les deux volumes ouverts, Nouveau enregistré, le niveau Bureau, Archives choisi, éjecté, Nouveau dans la fenêtre du volume ; l'alerte Remplacer ? centrée](KALINDA_LOT_5E_ejecter.png)

La console du scénario `ejecter` :
```
SEGMENT_LOADER : Bonjour LANCE, ZONE DE 256 KO
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, …
```

## 5e.1 `SHOW_WINDOW` d'une fenêtre invisible

`SHOW_HIDE` posait sa découpe (`CLIP_RECT`, `CLIP_ABOVE`) dans le **port courant**, puis lisait celle du port du gestionnaire de fenêtres (`PGFENETRES`), restée d'une opération précédente. La région exposée était fausse, et la fenêtre n'était peinte qu'en partie. `PAINT_ONE` et `PAINT_BEHIND` passaient bien au port des fenêtres ; `SHOW_HIDE` le fait maintenant aussi. Au passage, le `renames` de l'enregistrement de la fenêtre, gardé à travers `NEW_RGN`, est retiré.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 912–927 après le lot 5d. **Ancre :** `WREC : WINDOW_REC renames THE_WINDOW.all.all.O;`

Bloc à remplacer :
```ada
  WREC              : WINDOW_REC        renames THE_WINDOW.all.all.O;
  CLOBBEREDRGN      : RGN_HDL;
begin
  if not SHOW_FLAG then                                      --| ON DEMANDE A CACHER LA FENETRE
    HIDE_WINDOW ( THE_WINDOW );                              --| CACHER LA FENETRE
  else                                                       --| ON DEMANDE A MONTRER LA FENETRE
    if not WREC.VISIBLE then                                 --| SI LA FENETRE N'EST PAS DEJA VISIBLE
      WREC.VISIBLE := TRUE;                                  --| INDIQUER QUE LA FENETRE EST VISIBLE
      CLIP_RECT  ( PGFENETRES.all.all.O.PORT_RECT );         --| METTRE LA DECOUPE AU PORT
      CLIP_ABOVE ( THE_WINDOW );                             --| METTRE LA DECOUPE AUTOUR DES FENETRES DU DESSUS
      CLOBBEREDRGN := NEW_RGN;                               --| CREER LA REGION PERTURBEE
      SECT_RGN        ( PGFENETRES.all.all.O.CLIP_RGN, WREC.STRUC_RGN, CLOBBEREDRGN );  --| CALCULER LA REGION DE STRUCTURE VISIBLE A DESSINER (REGION DE BROUILLAGE)
      CALC_VIS_BEHIND ( THE_WINDOW, CLOBBEREDRGN );          --| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETRE ET COMPRIS CELLE DE LA FENETRE
      PAINT_ONE       ( THE_WINDOW, CLOBBEREDRGN );          --| REPEINDRE LA FENETRE SUR LA REGION DE BROUILLAGE (MET EN MISE A JOUR LE CONTENU EXPOSE)
      DISPOSE_RGN     ( CLOBBEREDRGN );                      --| LIBERER LA REGION PERTURBEE
    end if;
```
Bloc à insérer :
```ada
procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN ) is
  CLOBBEREDRGN      : RGN_HDL;
  SAVE_PORT         : GRAF_PORT;
begin
  if not SHOW_FLAG then                                      --| ON DEMANDE A CACHER LA FENETRE
    HIDE_WINDOW ( THE_WINDOW );                              --| CACHER LA FENETRE
  elsif not THE_WINDOW.all.all.O.VISIBLE then                --| ON DEMANDE A MONTRER LA FENETRE QUI N'EST PAS DEJA VISIBLE
    CLOBBEREDRGN := NEW_RGN;                                 --| LOT 5E : ALLOUER D'ABORD (PLUS DE renames DE LA FENETRE
    THE_WINDOW.all.all.O.VISIBLE := TRUE;                    --| A TRAVERS L'ALLOCATION) ; INDIQUER QUE LA FENETRE EST VISIBLE
    SAVE_PORT := GET_PORT;                                   --| LOT 5E : LA DECOUPE SE CALCULE DANS LE PORT DU GESTIONNAIRE DE
    SET_PORT   ( PGFENETRES );                               --| FENETRES (ELLE ETAIT POSEE DANS LE PORT COURANT ET CELLE DU PORT
    CLIP_RECT  ( PGFENETRES.all.all.O.PORT_RECT );           --| DES FENETRES, PERIMEE, DONNAIT UNE REGION EXPOSEE FAUSSE : LA
    CLIP_ABOVE ( THE_WINDOW );                               --| FENETRE N'ETAIT TRACEE QU'EN PARTIE) ; DECOUPE HORS FENETRES DU DESSUS
    SECT_RGN        ( PGFENETRES.all.all.O.CLIP_RGN, THE_WINDOW.all.all.O.STRUC_RGN, CLOBBEREDRGN );  --| LA REGION DE STRUCTURE VISIBLE A DESSINER (REGION DE BROUILLAGE)
    CALC_VIS_BEHIND ( THE_WINDOW, CLOBBEREDRGN );            --| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETRE ET COMPRIS CELLE DE LA FENETRE
    PAINT_ONE       ( THE_WINDOW, CLOBBEREDRGN );            --| REPEINDRE LA FENETRE SUR LA REGION DE BROUILLAGE (MET EN MISE A JOUR LE CONTENU EXPOSE)
    DISPOSE_RGN     ( CLOBBEREDRGN );                        --| LIBERER LA REGION PERTURBEE
    SET_PORT   ( SAVE_PORT );
```


Les modèles −4 et −5 redeviennent invisibles. Le dialogue est placé (`WHERE`) puis montré une seule fois, comme sur le Macintosh.

## 5e.2 Les alertes au milieu de l'écran

Les modèles −1, −2 et −3 (alerte, question OK/Annuler, question avec un nom) étaient en (64, 80). Ils passent en (325, 200)–(699, 308) : centrés, au tiers haut de l'écran, comme les alertes du Macintosh. « Remplacer ? » de Standard File tombe ainsi au-dessus du dialogue, et celles du Bureau ne couvrent plus la fenêtre du volume.

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1611 après le lot 5d. **Ancre :** `dans DLG_ST_OK => ( (DLOG -1) : la ligne BOUNDS`

Bloc à remplacer :
```ada
                              BOUNDS    => ( (H=>64, V=> 80) , (H=> 438, V=> 188) ),
```
Bloc à insérer :
```ada
                              BOUNDS    => ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),  --| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1648 après le lot 5d. **Ancre :** `dans DLG_ST_OK_CANCEL => ( (DLOG -2) : la ligne BOUNDS`

Bloc à remplacer :
```ada
                              BOUNDS    => ( (H=>64, V=> 80) , (H=> 438, V=> 188) ),
```
Bloc à insérer :
```ada
                              BOUNDS    => ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),  --| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1690 après le lot 5d. **Ancre :** `dans DLG_ST_ED_IC_OK => ( (DLOG -3) : la ligne BOUNDS`

Bloc à remplacer :
```ada
                              BOUNDS    => ( (H=>64, V=> 80) , (H=> 438, V=> 188) ),
```
Bloc à insérer :
```ada
                              BOUNDS    => ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),  --| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
```


## 5e.3 Éjecter

**Le principe.** Le dialogue ne peut pas éjecter lui-même : le Bureau doit d'abord fermer les fenêtres du volume et son fichier `Desktop`, ce que fait `EJECT_THROW_VOLUME`. Le bouton dépose donc une demande dans les globales, comme `ACCESSOIRE_DEMANDE` au lot 5c. Le Bureau l'exécute à son prochain événement, c'est-à-dire dès que le dialogue attend. Le dialogue voit ensuite le volume partir. Il compare la liste des volumes en ligne à chaque événement nul, ce qui lui montre aussi un disque inséré pendant qu'il est ouvert.

On n'éjecte ni le **volume de démarrage**, ni le volume du **fichier de l'application** : sa partie ressources y est ouverte, et `FILES.EJECT` ne vérifie pas les fichiers ouverts. Le premier est noté par le Bureau au premier montage (`VOLUME_DE_DEMARRAGE`), le second par le Segment Loader au lancement (`VOL_PROGRAMME`, dans les globales du programme).

### L'interface et les ressources

`EJECT_ITEM` est l'item 7 ; l'invite et le nom passent à 8 et 9. Ces numéros ne datent que du lot 5d, et Bonjour ne s'en sert pas.

`src/api/kalinda.ads`, lignes 1888–1889 après le lot 5d. **Ancre :** `PROMPT_ITEM : constant DIALOGS.ITEM_NUM := 7;`

Bloc à remplacer :
```ada
  PROMPT_ITEM                           : constant DIALOGS.ITEM_NUM   := 7;  --| SF_PUT_FILE SEULEMENT
  NAME_ITEM                             : constant DIALOGS.ITEM_NUM   := 8;
```
Bloc à insérer :
```ada
  EJECT_ITEM                            : constant DIALOGS.ITEM_NUM   := 7;  --| LOT 5E : EJECTER (PAR LE BUREAU)
  PROMPT_ITEM                           : constant DIALOGS.ITEM_NUM   := 8;  --| SF_PUT_FILE SEULEMENT
  NAME_ITEM                             : constant DIALOGS.ITEM_NUM   := 9;
```


Les deux modèles gagnent le bouton (sous Bureau), la STR# −2 la chaîne « Ejecter » (les polices n'ont pas de majuscules accentuées).

`src/impl_sys/kalinda-resources-impl.adb`, lignes 104–107 après le lot 5d. **Ancre :** `subtype TDLOG_SF_OPEN is DIALOGS.DLOGS.OBJET ( 1, 6 );`

Bloc à remplacer :
```ada
  subtype TDLOG_SF_OPEN                 is DIALOGS.DLOGS.OBJET  ( 1, 6 );  --| DLOG -4 : STANDARD FILE OPEN
  subtype TDLOG_SF_SAVE                 is DIALOGS.DLOGS.OBJET  ( 1, 8 );  --| DLOG -5 : STANDARD FILE SAVE
  subtype TSTRL_NO_1                    is TOOL_UTILS.STRS.OBJET(1,37);
  subtype TSTRL_NO_2                    is TOOL_UTILS.STRS.OBJET(1,48);
```
Bloc à insérer :
```ada
  subtype TDLOG_SF_OPEN                 is DIALOGS.DLOGS.OBJET  ( 1, 7 );  --| DLOG -4 : STANDARD FILE OPEN
  subtype TDLOG_SF_SAVE                 is DIALOGS.DLOGS.OBJET  ( 1, 9 );  --| DLOG -5 : STANDARD FILE SAVE
  subtype TSTRL_NO_1                    is TOOL_UTILS.STRS.OBJET(1,37);
  subtype TSTRL_NO_2                    is TOOL_UTILS.STRS.OBJET(1,56);
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1732–1734 après le lot 5d. **Ancre :** `DLG_SF_OPEN => (`

Bloc à remplacer :
```ada
      DLG_SF_OPEN => (                                       --| DLOG -4 : STANDARD FILE, OUVRIR (LOT 5D)
          PREMIER => 1,
          DERNIER => 6,
```
Bloc à insérer :
```ada
      DLG_SF_OPEN => (                                       --| DLOG -4 : STANDARD FILE, OUVRIR (LOTS 5D, 5E)
          PREMIER => 1,
          DERNIER => 7,
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1740 après le lot 5d. **Ancre :** `dans DLG_SF_OPEN => ( : VISIBLE => TRUE,`

Bloc à remplacer :
```ada
                              VISIBLE   => TRUE,             --| VISIBLE
```
Bloc à insérer :
```ada
                              VISIBLE   => FALSE,            --| MONTRE PAR STANDARD_FILE UNE FOIS PLACE (LOT 5E)
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1786 après le lot 5d. **Ancre :** `dans DLG_SF_OPEN, item 6=> (CHAINE 3 "BUREAU") : sa ligne BOUNDS, dernier item`

Bloc à remplacer :
```ada
                              BOUNDS    => ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
```
Bloc à insérer :
```ada
                              BOUNDS    => ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
                              ),
                       7=> (
                              KIND      => BUTTON,
                              ENABLED   => TRUE,
                              ID        => 7,                --| CHAINE 7 "EJECTER" (LOT 5E)
                              BOUNDS    => ( (H=> 362, V=> 76) , (H=> 454, V=> 96) )
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1792–1794 après le lot 5d. **Ancre :** `DLG_SF_SAVE => (`

Bloc à remplacer :
```ada
      DLG_SF_SAVE => (                                       --| DLOG -5 : STANDARD FILE, ENREGISTRER (LOT 5D)
          PREMIER => 1,
          DERNIER => 8,
```
Bloc à insérer :
```ada
      DLG_SF_SAVE => (                                       --| DLOG -5 : STANDARD FILE, ENREGISTRER (LOTS 5D, 5E)
          PREMIER => 1,
          DERNIER => 9,
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1800 après le lot 5d. **Ancre :** `dans DLG_SF_SAVE => ( : VISIBLE => TRUE,`

Bloc à remplacer :
```ada
                              VISIBLE   => TRUE,             --| VISIBLE
```
Bloc à insérer :
```ada
                              VISIBLE   => FALSE,            --| MONTRE PAR STANDARD_FILE UNE FOIS PLACE (LOT 5E)
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1848 après le lot 5d. **Ancre :** `dans DLG_SF_SAVE : 7=> ( (L'INVITE)`

Bloc à remplacer :
```ada
                       7=> (
```
Bloc à insérer :
```ada
                       7=> (
                              KIND      => BUTTON,
                              ENABLED   => TRUE,
                              ID        => 7,                --| CHAINE 7 "EJECTER" (LOT 5E)
                              BOUNDS    => ( (H=> 362, V=> 76) , (H=> 454, V=> 96) )
                              ),
                       8=> (
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1854 après le lot 5d. **Ancre :** `dans DLG_SF_SAVE : 8=> ( (LE NOM)`

Bloc à remplacer :
```ada
                       8=> (
```
Bloc à insérer :
```ada
                       9=> (
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1879–1880 après le lot 5d. **Ancre :** `STRL_NO_2 => ( : DERNIER => 48, et E => 48,`

Bloc à remplacer :
```ada
          DERNIER => 48,
          E => 48,
```
Bloc à insérer :
```ada
          DERNIER => 56,
          E => 56,
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1887 après le lot 5d. **Ancre :** `STRL_NO_2 : la derniere chaine, CHAR'VAL(10), 'S', 'a', 'n', 's' ...`

Bloc à remplacer :
```ada
                    CHAR'VAL(10), 'S', 'a', 'n', 's', ' ', 't', 'i', 't', 'r', 'e'
```
Bloc à insérer :
```ada
                    CHAR'VAL(10), 'S', 'a', 'n', 's', ' ', 't', 'i', 't', 'r', 'e',
                    CHAR'VAL(7), 'E', 'j', 'e', 'c', 't', 'e', 'r'
```


### Les globales

La demande d'éjection, le volume de démarrage, la version du catalogue (5e.4) ; et, dans les globales d'un programme, le volume de son fichier.

`src/hide/globales.ads`, ligne 46 après le lot 5d. **Ancre :** `ACCESSOIRE_DEMANDE : NATURAL := 0; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  VOLUME_DE_DEMARRAGE                   : FILES.VOLUME                := FILES.NO_VOLUME;  --| LOT 5E : NOTE PAR LE BUREAU AU PREMIER MONTAGE
  EJECTION_DEMANDEE           : FILES.VOLUME                := FILES.NO_VOLUME;  --| LOT 5E : UN VOLUME A EJECTER (BOUTON EJECTER DE
                                                             --| STANDARD FILE) ; LE BUREAU FERME SES FENETRES ET
                                                             --| SON Desktop, PUIS L'EJECTE
  VERSION_CATALOGUE           : NATURAL           := 0;      --| LOT 5E : CHANGE QUAND UN PROGRAMME AUTRE QUE LE
                                                             --| BUREAU CREE, DETRUIT, RENOMME, DEPLACE UN ELEMENT
                                                             --| OU EN CHANGE LES INFORMATIONS : LE BUREAU RELIT
                                                             --| ALORS SES FENETRES OUVERTES

```

`src/hide/globales.ads`, ligne 83 après le lot 5d. **Ancre :** `BARRE : MENUS.MBAR := MENUS.NO_MBAR;`

Bloc à remplacer :
```ada
                                BARRE             : MENUS.MBAR        := MENUS.NO_MBAR;  --| SA BARRE DES MENUS (LOT 5B), MONTREE QUAND IL EST DEVANT
```
Bloc à insérer :
```ada
                                BARRE             : MENUS.MBAR        := MENUS.NO_MBAR;  --| SA BARRE DES MENUS (LOT 5B), MONTREE QUAND IL EST DEVANT
    VOL_PROGRAMME             : FILES.VOLUME      := FILES.NO_VOLUME;  --| LOT 5E : LE VOLUME DU FICHIER DU PROGRAMME (SA PARTIE
                                                             --| RESSOURCES Y EST OUVERTE : STANDARD FILE NE L'EJECTE PAS)
```


Les quatre agrégats qui construisent des globales de programme reçoivent le nouveau champ : celles du système, du Bureau, de l'IDE, et celles qu'écrit le Segment Loader au lancement.

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 42 après le lot 5d. **Ancre :** `SYSTEM_GLOBS : BARRE => MENUS.NO_MBAR`

Bloc à remplacer :
```ada
                                        BARRE               => MENUS.NO_MBAR
```
Bloc à insérer :
```ada
                                        BARRE               => MENUS.NO_MBAR,
                                        VOL_PROGRAMME       => FILES.NO_VOLUME
```

`src/finder/finder_code.adb`, ligne 47 après le lot 5d. **Ancre :** `FINDER_GLOBS : BARRE => MENUS.NO_MBAR`

Bloc à remplacer :
```ada
                              BARRE               => MENUS.NO_MBAR
```
Bloc à insérer :
```ada
                              BARRE               => MENUS.NO_MBAR,
                              VOL_PROGRAMME       => FILES.NO_VOLUME
```

`src/ide/ide_code.adb`, ligne 53 après le lot 5d. **Ancre :** `les globales de l'IDE : BARRE => MENUS.NO_MBAR`

Bloc à remplacer :
```ada
                              BARRE               => MENUS.NO_MBAR
```
Bloc à insérer :
```ada
                              BARRE               => MENUS.NO_MBAR,
                              VOL_PROGRAMME       => FILES.NO_VOLUME
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 404 après le lot 5d. **Ancre :** `les globales du programme lance : BARRE => BARRE`

Bloc à remplacer :
```ada
          BARRE                         => BARRE
```
Bloc à insérer :
```ada
          BARRE                         => BARRE,
          VOL_PROGRAMME       => FILES.PARVOL( FROM_FOLDER )
```

`src/finder/finder_code.adb`, ligne 645 après le lot 5d. **Ancre :** `if BOOT_VOL = NO_VOLUME then BOOT_VOL := VOL; end if;`

Bloc à remplacer :
```ada
  if BOOT_VOL = NO_VOLUME then BOOT_VOL := VOL; end if;      --| LE PREMIER VOLUME MONTE EST CELUI DE DEMARRAGE (LE TEST DE
```
Bloc à insérer :
```ada
  if BOOT_VOL = NO_VOLUME then BOOT_VOL := VOL; GLOBALES.VOLUME_DE_DEMARRAGE := VOL; end if;  --| LE PREMIER VOLUME MONTE EST CELUI DE DEMARRAGE (LE TEST DE
```


### `MODAL_DIALOG` passe les événements nuls au filtre

C'est ce que fait `ModalDialog` dans *Inside Macintosh* (Dialog Manager) : le `filterProc` reçoit tous les événements. Le filtre standard les ignore, et seul Standard File en passe un autre. Un événement nul que le filtre ne traite pas n'est pas donné à `DIALOG_SELECT`.

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 441–461 après le lot 5d. **Ancre :** `if EVT.WHAT = NULL_EVENT then`

Bloc à remplacer :
```ada
    if EVT.WHAT = NULL_EVENT then                            --| RIEN : LE TRAIT D'INSERTION DU CHAMP DE SAISIE CLIGNOTE
      if D.all.all.E.EDIT_OPEN then
        TE_IDLE( D.all.all.E.TEXT_H );
      end if;
    else
      declare
        procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :out EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
        pragma INTERFACE ( ADA, MY_FILTER );
        for MY_FILTER use at FILTER;
        GOT         : BOOLEAN;
        HIT         : BOOLEAN                     := FALSE;  --| ETAIT LU SANS VALEUR QUAND LE FILTRE TRAITAIT L'EVENEMENT
      begin
        MY_FILTER ( D, EVT, I_HIT, GOT );                    --| APPELER LE FILTRE
        if GOT then                                          --| LE FILTRE A TRAITE L'EVENEMENT (RETOUR : OK) : C'EST LA
          HIT := TRUE;                                       --| REPONSE (INSIDE MACINTOSH, ModalDialog)
        else                                                 --| SINON LE TRAITEMENT STANDARD
          DIALOG_SELECT ( EVT, D, I_HIT, HIT );
        end if;
        exit when HIT;                                       --| SORTIE SEULEMENT QUAND ON A QUELQUE CHOSE DECLARE TOUCHE
      end;
    end if;
```
Bloc à insérer :
```ada
    if EVT.WHAT = NULL_EVENT and then D.all.all.E.EDIT_OPEN then  --| RIEN : LE TRAIT D'INSERTION DU CHAMP DE SAISIE CLIGNOTE
      TE_IDLE( D.all.all.E.TEXT_H );
    end if;
    declare
      procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
      pragma INTERFACE ( ADA, MY_FILTER );
      for MY_FILTER use at FILTER;
      GOT : BOOLEAN;
      HIT : BOOLEAN                     := FALSE;            --| ETAIT LU SANS VALEUR QUAND LE FILTRE TRAITAIT L'EVENEMENT
    begin
      MY_FILTER ( D, EVT, I_HIT, GOT );                      --| LOT 5E : LE FILTRE RECOIT AUSSI LES EVENEMENTS NULS
      if GOT then                                            --| (INSIDE MACINTOSH, ModalDialog : STANDARD FILE Y SUIT
        HIT := TRUE;                                         --| LES VOLUMES) ; LE FILTRE A TRAITE L'EVENEMENT : C'EST
      elsif EVT.WHAT /= NULL_EVENT then                      --| LA REPONSE ; SINON LE TRAITEMENT STANDARD
        DIALOG_SELECT ( EVT, D, I_HIT, HIT );
      end if;
      exit when HIT;                                         --| SORTIE SEULEMENT QUAND ON A QUELQUE CHOSE DECLARE TOUCHE
    end;
```


### Standard File

Le contexte gagne l'état du bouton, la liste des volumes en ligne, le volume dont l'éjection est demandée et celui du programme. `RELEVE_VOLUMES`, `SUIT_VOLUMES` et `VOLUME_A_EJECTER` se placent avant `FILTRE`, qui appelle `SUIT_VOLUMES` sur un événement nul.

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 8 après le lot 5d. **Ancre :** `-- PROPOSE, LE FILTRE DES FICHIERS ET LES PROCEDURES DE L'APPLICATION (DLG_HOOK, FILTER_PR`

Bloc à remplacer :
```ada
--        PROPOSE, LE FILTRE DES FICHIERS ET LES PROCEDURES DE L'APPLICATION (DLG_HOOK, FILTER_PROC).
```
Bloc à insérer :
```ada
--        PROPOSE, LE FILTRE DES FICHIERS ET LES PROCEDURES DE L'APPLICATION (DLG_HOOK, FILTER_PROC).
--        LOT 5E : LE BOUTON EJECTER (LE BUREAU EJECTE, APRES AVOIR FERME LES FENETRES DU VOLUME) ; LES VOLUMES SONT
--        SUIVIS SUR LES EVENEMENTS NULS (EJECTION, DISQUE INSERE) ; LES MODELES SONT INVISIBLES, MONTRES UNE FOIS PLACES.
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 99 après le lot 5d. **Ancre :** `type FENETRES is array ( 1 .. 8 ) of WINDOW;`

Bloc à remplacer :
```ada
  type FENETRES               is array ( 1 .. 8 ) of WINDOW;
```
Bloc à insérer :
```ada
  type FENETRES               is array ( 1 .. 8 ) of WINDOW;
  type VOLUMES                is array ( 1 .. 8 ) of VOLUME;  --| LOT 5E : LES VOLUMES EN LIGNE, POUR VOIR UNE
                                                             --| EJECTION OU UNE INSERTION PENDANT LE DIALOGUE
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 123 après le lot 5d. **Ancre :** `NB_AUTRES : NATURAL;`

Bloc à remplacer :
```ada
                                NB_AUTRES         : NATURAL;
```
Bloc à insérer :
```ada
                                NB_AUTRES         : NATURAL;
                                EJECT_ACTIF       : BOOLEAN;  --| LOT 5E : LE BOUTON EJECTER ; LES VOLUMES EN LIGNE
                                EN_LIGNE          : VOLUMES;  --| AU DERNIER RELEVE ; LE VOLUME DONT L'EJECTION EST
                                NB_EN_LIGNE       : NATURAL;  --| DEMANDEE AU BUREAU ; CELUI DU PROGRAMME (JAMAIS
                                EJECTION          : VOLUME;  --| EJECTE : SA PARTIE RESSOURCES EST OUVERTE)
                                VOL_PROGRAMME     : VOLUME;
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 671 après le lot 5d. **Ancre :** `end AUTRE_FENETRE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure RELEVE_VOLUMES ( C :A_CONTEXTE; VUS :out VOLUMES; NB :out NATURAL ) is  --| LOT 5E : LES VOLUMES EN LIGNE, DANS L'ORDRE DE FILES
    V               : VOLUME            := FIRST_VOLUME;
    N               : NATURAL           := 0;
  begin
    VUS := ( others => NO_VOLUME );
    while V /= NO_VOLUME loop
      if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) and N < VUS'LAST then
        N := N + 1;
        VUS( N ) := V;
      end if;
      V := NEXT_VOL( V );
    end loop;
    NB := N;
  end RELEVE_VOLUMES;

  procedure SUIT_VOLUMES ( C :A_CONTEXTE; GOT :out BOOLEAN ) is  --| LOT 5E : SUR UN EVENEMENT NUL. UN VOLUME EJECTE
    VUS             : VOLUMES;                               --| (PAR LE BUREAU, A LA DEMANDE DU BOUTON EJECTER)
    NB              : NATURAL;                               --| OU MONTE (DISQUE INSERE, LE BUREAU LE MONTE) :
  begin                                                      --| RELIRE ; LE DOSSIER MONTRE A DISPARU AVEC SON
    GOT := FALSE;                                            --| VOLUME : REVENIR AU BUREAU
    RELEVE_VOLUMES( C, VUS, NB );
    if NB = C.NB_EN_LIGNE and then VUS = C.EN_LIGNE then
      return;
    end if;
    C.EN_LIGNE    := VUS;
    C.NB_EN_LIGNE := NB;
    C.EJECTION    := NO_VOLUME;
    if C.COURANT = NO_FOLDER or else GET_VOL_INFO( PARVOL( C.COURANT ) ).FLAGS( IS_OFFLINE ) then
      ALLER( C, NO_FOLDER );
    end if;
    GOT := TRUE;                                             --| LA BOUCLE DU DIALOGUE MET LES BOUTONS A JOUR
  end SUIT_VOLUMES;

  function VOLUME_A_EJECTER ( C :A_CONTEXTE ) return VOLUME is  --| LOT 5E : AU BUREAU, LE VOLUME CHOISI DANS LA LISTE
    V               : VOLUME            := NO_VOLUME;        --| DES DOSSIERS ; AILLEURS, CELUI DU DOSSIER MONTRE.
  begin                                                      --| JAMAIS LE VOLUME DE DEMARRAGE NI CELUI DU PROGRAMME,
    if C.COURANT = NO_FOLDER then                            --| NI UN VOLUME DONT L'EJECTION EST EN COURS
      if C.L( FOLDERS_ITEM ).CHOIX /= 0 then
        V := PARVOL( C.L( FOLDERS_ITEM ).T( C.L( FOLDERS_ITEM ).CHOIX ).LIEU );
      end if;
    else
      V := PARVOL( C.COURANT );
    end if;
    if ( V = GLOBALES.VOLUME_DE_DEMARRAGE or V = C.VOL_PROGRAMME or V = C.EJECTION )
       or else GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
      return NO_VOLUME;
    end if;
    return V;
  exception
    when others => return NO_VOLUME;
  end VOLUME_A_EJECTER;

```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 702 après le lot 5d. **Ancre :** `fin de FILTRE : end if; avant when others => null;`

Bloc à remplacer :
```ada
        end if;
```
Bloc à insérer :
```ada
        end if;
      when NULL_EVENT                   => SUIT_VOLUMES( C, GOT );  --| LOT 5E : MODAL_DIALOG PASSE LES EVENEMENTS NULS
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 714 après le lot 5d. **Ancre :** `ACTIF : BOOLEAN;`

Bloc à remplacer :
```ada
    ACTIF           : BOOLEAN;                               --| BUREAU : SAUF AU BUREAU
```
Bloc à insérer :
```ada
    ACTIF           : BOOLEAN;                               --| BUREAU : SAUF AU BUREAU
    EJECTABLE                 : constant BOOLEAN  := VOLUME_A_EJECTER( C ) /= NO_VOLUME;  --| EJECTER : UN VOLUME QUE L'ON PEUT EJECTER (LOT 5E)
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 745 après le lot 5d. **Ancre :** `fin de MAJ_BOUTONS : C.BUREAU_ACTIF := BUREAU; end if;`

Bloc à remplacer :
```ada
    end if;
```
Bloc à insérer :
```ada
    end if;
    if EJECTABLE /= C.EJECT_ACTIF then
      if EJECTABLE then
        HILITE_CONTROL( BOUTON( C, EJECT_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, EJECT_ITEM ), INACTIVE );
      end if;
      C.EJECT_ACTIF := EJECTABLE;
    end if;
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 850 après le lot 5d. **Ancre :** `C.BUREAU_ACTIF := TRUE;`

Bloc à remplacer :
```ada
    C.BUREAU_ACTIF    := TRUE;
```
Bloc à insérer :
```ada
    C.BUREAU_ACTIF    := TRUE;
    C.EJECT_ACTIF     := TRUE;                               --| LOT 5E
    C.EJECTION        := NO_VOLUME;
    C.VOL_PROGRAMME   := G.all.VOL_PROGRAMME;
    RELEVE_VOLUMES( C, C.EN_LIGNE, C.NB_EN_LIGNE );
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 960 après le lot 5d. **Ancre :** `elsif ITEM = DESKTOP_ITEM then ALLER( C, NO_FOLDER );`

Bloc à remplacer :
```ada
        ALLER( C, NO_FOLDER );
```
Bloc à insérer :
```ada
        ALLER( C, NO_FOLDER );
      elsif ITEM = EJECT_ITEM and then VOLUME_A_EJECTER( C ) /= NO_VOLUME then  --| LOT 5E : LE BUREAU EJECTE (IL FERME D'ABORD LES
        C.EJECTION := VOLUME_A_EJECTER( C );                 --| FENETRES ET LE Desktop DU VOLUME) QUAND LE
        GLOBALES.EJECTION_DEMANDEE := C.EJECTION;            --| DIALOGUE ATTEND UN EVENEMENT ; SUIT_VOLUMES VOIT
        ALLER( C, NO_FOLDER );                               --| ENSUITE LE VOLUME PARTIR
```


### Le Bureau

Dans la boucle des événements, après les accessoires : la demande d'éjection, puis la relecture des fenêtres (5e.4).

`src/finder/finder_code.adb`, ligne 2221 après le lot 5d. **Ancre :** `GLOBALES.ACCESSOIRE_DEMANDE := 0; end if; (avant if LANCEMENT_DEMANDE then)`

Bloc à remplacer :
```ada
      end if;
```
Bloc à insérer :
```ada
      end if;
      if GLOBALES.EJECTION_DEMANDEE /= NO_VOLUME then        --| LOT 5E : EJECTER DEMANDE PAR STANDARD FILE, DANS UN
        declare                                              --| PROGRAMME : FERMER LES FENETRES ET LE Desktop DU
          V                   : constant VOLUME   := GLOBALES.EJECTION_DEMANDEE;  --| VOLUME PUIS L'EJECTER, COMME LE MENU (SAUF LE VOLUME
        begin                                                --| DE DEMARRAGE)
          GLOBALES.EJECTION_DEMANDEE := NO_VOLUME;
          if V /= BOOT_VOL and then not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
            MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
          end if;
        end;
      end if;
      if GLOBALES.VERSION_CATALOGUE /= VERSION_CATALOGUE_VUE then  --| LOT 5E : UN PROGRAMME A CHANGE LE CATALOGUE (UN
        VERSION_CATALOGUE_VUE := GLOBALES.VERSION_CATALOGUE;  --| DOCUMENT ENREGISTRE...) : RELIRE LES FENETRES
        LISTS.RELIT_FENETRES;                                --| OUVERTES
      end if;
```


`EJECT_THROW_VOLUME` cherchait les fenêtres du volume dans la **liste des fenêtres**, et appelait `TYPE_OF` sur chacune. Ce n'est plus sûr depuis que les programmes ont leurs fenêtres : `TYPE_OF` lit la constante de référence comme une information du Bureau. Or celle de Bonjour est nulle, et celle du dialogue de Standard File désigne son contexte. Les fenêtres sont maintenant cherchées dans les **listes du Bureau**, de l'élément ouvert à sa fenêtre puis à sa liste (`FENETRE_DU_VOLUME`, plus bas). Les fenêtres filles sont rendues d'abord : on ne ferme jamais un dossier dont une sous-fenêtre reste ouverte.

`src/finder/finder_code-moves.adb`, lignes 17–31 après le lot 5d. **Ancre :** `FERMETURES:`

Bloc à remplacer :
```ada
  FERMETURES:
  loop                                                       --| UNE FENETRE PAR TOUR : FERMER CHANGE LA LISTE DES FENETRES
    declare
      F             : WINDOW  := FRONT_WINDOW;
    begin
      while F /= NO_WINDOW
            and then not ( TYPE_OF( F ) = FOLDER_WIN
                           and then LIST_OF( F ).all.all.E.FOLD /= NO_FOLDER
                           and then PARVOL( LIST_OF( F ).all.all.E.FOLD ) = VOL ) loop
        F := NEXT_OF( F );
      end loop;
      exit FERMETURES when F = NO_WINDOW;
      EXEC_FERMETURE( F, TRUE );
    end;
  end loop FERMETURES;
```
Bloc à insérer :
```ada
  FERMETURES:                                                --| LOT 5E : LES FENETRES DU VOLUME SONT CHERCHEES DANS
    loop                                                     --| LES LISTES DU BUREAU (UNE FENETRE DE PROGRAMME N'A PAS
      declare                                                --| D'INFORMATION BUREAU : EJECTER DEPUIS STANDARD FILE)
        F           : WINDOW            := FENETRE_DU_VOLUME( VOL );
      begin
        exit FERMETURES when F = NO_WINDOW;
        EXEC_FERMETURE( F, TRUE );                           --| UNE FENETRE PAR TOUR : FERMER CHANGE LES LISTES
      end;
    end loop FERMETURES;
```


## 5e.4 Le Bureau suit les enregistrements

**FILES** compte les changements du catalogue faits par un programme autre que le Bureau : création, destruction, renommage, déplacement, `SET_F_INFO`. Ses propres changements, le Bureau les tient déjà à jour dans ses listes.

`src/impl_sys/kalinda-files-impl.adb`, ligne 2 après le lot 5d. **Ancre :** `with UNCHECKED_CONVERSION, IO_EXCEPTIONS;`

Bloc à remplacer :
```ada
with UNCHECKED_CONVERSION, IO_EXCEPTIONS;
```
Bloc à insérer :
```ada
with UNCHECKED_CONVERSION, IO_EXCEPTIONS;
with GLOBALES;
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1379 après le lot 5d. **Ancre :** `end TRANSLATE; puis la ligne de tirets`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                                                  ----------------
          procedure                               CATALOGUE_CHANGE  --| LOT 5E : UN PROGRAMME AUTRE QUE LE BUREAU A CHANGE
                                                  ----------------
is                                                           --| LE CATALOGUE ; LE BUREAU LE VOIT A LA VERSION ET
begin                                                        --| RELIT SES FENETRES OUVERTES (SES PROPRES CHANGEMENTS,
  if NOYAU."/="( NOYAU.CUR_TSK, GLOBALES.FINDER_TSK ) then   --| IL LES TIENT A JOUR LUI-MEME)
    if GLOBALES.VERSION_CATALOGUE = NATURAL'LAST then
      GLOBALES.VERSION_CATALOGUE := 0;
    else
      GLOBALES.VERSION_CATALOGUE := GLOBALES.VERSION_CATALOGUE + 1;
    end if;
  end if;
end       CATALOGUE_CHANGE;
          --------------------------------------------------------------------------------------------------------------


```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1404 après le lot 5d. **Ancre :** `CREATE : SYNC_CREATE( FOLD, NAM, ELT_TYPE ); VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;                                        --| LOT 5E : LE BUREAU RELIRA SES FENETRES
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1472 après le lot 5d. **Ancre :** `CAT_DELETE : SYNC_DELETE( FOLD, NAM, ELT_TYPE ); VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;                                        --| LOT 5E : LE BUREAU RELIRA SES FENETRES
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1490 après le lot 5d. **Ancre :** `DELETE : SYNC_DELETE( FILE ); VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
  VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
  VCB( VOL ).VTSK.FIN;
  CATALOGUE_CHANGE;                                          --| LOT 5E : LE BUREAU RELIRA SES FENETRES
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1778 après le lot 5d. **Ancre :** `RENAME : SYNC_RENAME( ... ); VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;                                        --| LOT 5E : LE BUREAU RELIRA SES FENETRES
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1806 après le lot 5d. **Ancre :** `CAT_MOVE : SYNC_CAT_MOVE( FOLD, NAM, TOFOLDER ); VCB( VOL ).VTSK.FIN;`

Bloc à remplacer :
```ada
    VCB( VOL ).VTSK.FIN;
```
Bloc à insérer :
```ada
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;                                        --| LOT 5E : LE BUREAU RELIRA SES FENETRES
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1888 après le lot 5d. **Ancre :** `SET_F_INFO : la fin de l'appel CATTREES.BTMODIFY ( ... );`

Bloc à remplacer :
```ada
                    );
```
Bloc à insérer :
```ada
                    );
  CATALOGUE_CHANGE;                                          --| LOT 5E : TYPE, CREATEUR, LIEU : LE BUREAU RELIRA
```


**Le Bureau** compare la version à la dernière relue, après chaque événement : le bloc de la boucle est en 5e.3. `RELIT_FENETRES` parcourt les fenêtres de dossier ouvertes, toujours par les listes, et compare chacune à son dossier.
- Un élément disparu devient **invisible** : les indices ne bougent pas, comme après un déplacement.
- Un élément nouveau est **ajouté** (`ADD`), placé s'il n'a pas de lieu, sa liasse enregistrée si c'est une application.
- Un type ou un créateur changé est repris, pour l'icône.
- L'englobant et les barres sont recalculés.

Les régions changées sont invalidées, et le Bureau les retrace à sa mise à jour, même en arrière-plan.

`src/finder/finder_code.adb`, ligne 343 après le lot 5d. **Ancre :** `function LISTE_OUVERTE ( EL :FELT_REF ) return FLIST;`

Bloc à remplacer :
```ada
  function  LISTE_OUVERTE     ( EL :FELT_REF )                                  return FLIST;  --| LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER (null SI FERME)
```
Bloc à insérer :
```ada
  function  LISTE_OUVERTE     ( EL :FELT_REF )                                  return FLIST;  --| LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER (null SI FERME)
  function  FENETRE_DU_VOLUME           ( VOL :VOLUME )                                   return WINDOW;  --| LOT 5E : UNE FENETRE DE DOSSIER OUVERTE SUR LE VOLUME VOL
  procedure RELIT_FENETRES;                                  --| LOT 5E : LES FENETRES OUVERTES SUIVENT LE CATALOGUE CHANGE
                                                             --| PAR UN PROGRAMME (GLOBALES.VERSION_CATALOGUE)
```

`src/finder/finder_code.adb`, ligne 1784 après le lot 5d. **Ancre :** `SCRAPSTR : constant STRING := "Presse-papier";`

Bloc à remplacer :
```ada
  SCRAPSTR          : constant STRING   := "Presse-papier";
```
Bloc à insérer :
```ada
  SCRAPSTR          : constant STRING   := "Presse-papier";
  VERSION_CATALOGUE_VUE       : NATURAL                     := 0;  --| LOT 5E : LA DERNIERE VERSION DU CATALOGUE RELUE
```

`src/finder/finder_code-lists.adb`, ligne 607 après le lot 5d. **Ancre :** `end LISTE_OUVERTE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          function                      FENETRE_DU_VOLUME   ( VOL :VOLUME )
          return WINDOW                                      --| LOT 5E : UNE FENETRE DE DOSSIER OUVERTE SUR VOL. LE
is                                                           --| PARCOURS SUIT LES LISTES DU BUREAU (ELEMENT OUVERT,
  function DANS ( L :FLIST ) return WINDOW is                --| SA FENETRE, SA LISTE...) ET NON LA LISTE DES
    W               : WINDOW;                                --| FENETRES : CELLES DES PROGRAMMES N'ONT PAS
  begin                                                      --| D'INFORMATION BUREAU (TYPE_OF LIRAIT N'IMPORTE QUOI)
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
        W := L.all.all.T( N ).INFO.WIN;
        declare
          LF        : constant FLIST    := LIST_OF( W );
          FILLE     : constant WINDOW   := DANS( LF );       --| D'ABORD LES FENETRES FILLES : LA FERMETURE D'UNE
        begin                                                --| FENETRE NE DOIT PAS LAISSER UNE FILLE OUVERTE
          if FILLE /= NO_WINDOW then
            return FILLE;
          elsif LF.all.all.E.FOLD /= NO_FOLDER and then PARVOL( LF.all.all.E.FOLD ) = VOL then
            return W;
          end if;
        end;
      end if;
    end loop;
    return NO_WINDOW;
  end DANS;
begin
  return DANS( DESKTOP_LIST );
end       FENETRE_DU_VOLUME;




          procedure                     RELIT_FENETRES       --| LOT 5E : UN PROGRAMME A CHANGE LE CATALOGUE
is                                                           --| (GLOBALES.VERSION_CATALOGUE) : CHAQUE FENETRE DE
  SAVE_PORT         : constant GRAF_PORT          := GET_PORT;  --| DOSSIER OUVERTE EST COMPAREE A SON DOSSIER. UN
  procedure RELIT ( L :FLIST; W :WINDOW ) is                 --| ELEMENT DISPARU DEVIENT INVISIBLE (LES INDICES NE
    FOLD  : constant FOLDER   := L.all.all.E.FOLD;           --| BOUGENT PAS, COMME APRES UN DEPLACEMENT) ; UN
    CHANGE          : BOOLEAN           := FALSE;            --| NOUVEAU EST AJOUTE, PLACE S'IL N'A PAS DE LIEU ;
    I               : POSITIVE                    := 1;      --| UN TYPE OU UN CREATEUR CHANGE EST REPRIS (ICONE)
    CI              : CATINFO;

    function MONTRE ( C :CATINFO ) return BOOLEAN is         --| COMME REMPLIT_LISTE : NI INVISIBLE, NI POSE SUR
      F             : FINFOFLAGS;                            --| LE BUREAU, NI PARTIE RESSOURCES "#NOM"
    begin
      if C.ELTTYPE = FOLDER_ELT then F := C.FOL_ATTRIBS; else F := C.FIL_ATTRIBS; end if;
      return not F( INVISIBLE ) and not F( ON_DESK )
             and not ( C.NAME.LEN > 0 and then C.NAME.S( 1 ) = '#' );
    end MONTRE;

    procedure INVALIDE ( N :FELT_IDX ) is                    --| LA PLACE DE L'ELEMENT SERA RETRACEE
      RGN : RGN_HDL;
    begin
      SET_PORT( L.all.all.E.DRAW_PORT );
      RGN := BOUNDARY( (L, N) );
      OFFSET_RGN( RGN, L.all.all.T( N ).INFO.ICON_LOCUS );
      INVAL_RGN( RGN );
      DISPOSE_RGN( RGN );
    end INVALIDE;

  begin
    for N in L.all.all.T'RANGE loop                          --| 1. LES ELEMENTS MONTRES : DISPARUS OU CHANGES
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then not L.all.all.T( N ).INFO.FLAGS( OPENED ) then
        declare
          NOM       : constant STRING   := L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) );
          FI        : FINFO;
        begin
          GET_F_INFO( ":" & NOM, FOLD, FI );
          if FI.ELTYP = FILE_ELT and then L.all.all.T( N ).INFO.ELTYP = FILE_ELT  --| FINFO EST A VARIANTE : TYPE ET CREATEUR, POUR UN
             and then ( FI.FILETYPE /= L.all.all.T( N ).INFO.FILETYPE  --| FICHIER SEULEMENT
                        or FI.CREATOR /= L.all.all.T( N ).INFO.CREATOR ) then
            L.all.all.T( N ).INFO.FILETYPE := FI.FILETYPE;
            L.all.all.T( N ).INFO.CREATOR  := FI.CREATOR;
            INVALIDE( N );
            CHANGE := TRUE;
          end if;
        exception
          when IO_EXCEPTIONS.NAME_ERROR =>
            INVALIDE( N );
            L.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;
            L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
            CHANGE := TRUE;
        end;
      end if;
    end loop;

    loop                                                     --| 2. LES ELEMENTS DU DOSSIER ABSENTS DE LA LISTE
      begin
        CI := GET_CAT_INFO( ":", FOLD, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      if MONTRE( CI ) then
        declare
          NOM       : constant STRING   := CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
          TROUVE    : BOOLEAN           := FALSE;
          FI        : FINFO;
          NOUVEL    : FELT_REF;
        begin
          for N in L.all.all.T'RANGE loop
            if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE )
               and then L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) ) = NOM then
              TROUVE := TRUE;
              exit;
            end if;
          end loop;
          if not TROUVE then
            if CI.ELTTYPE = FILE_ELT then                    --| UNE APPLICATION A LIASSE : DANS LE Desktop (LOT 4C)
              ICONS.ENREGISTRE_LIASSE( NOM, FOLD );
            end if;
            GET_F_INFO( ":" & NOM, FOLD, FI );
            FI.FLAGS( SELECTED )      := FALSE;
            FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
            ADD( FI, NOM, L, NOUVEL );
            if FI.ICON_LOCUS = (0, 0) or FI.ICON_LOCUS = (-32768, -32768) then  --| PAS DE LIEU : UNE PLACE LIBRE, NOTEE AU CATALOGUE
              L.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=   --| A LA FERMETURE (MODIFIED)
                NEW_LOC_IN_LIST( L, NOUVEL.IDX, ZONE_ICONES( L.all.all.E.DRAW_PORT.all.all.O.PORT_RECT ) );
              L.all.all.E.MODIFIED := TRUE;
            end if;
            INVALIDE( NOUVEL.IDX );
            CHANGE := TRUE;
          end if;
        end;
      end if;
      I := I + 1;
    end loop;

    if CHANGE then                                           --| L'ENGLOBANT ET LES BARRES
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( W );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;  --| DOSSIER DISPARU OU VOLUME ILLISIBLE : LA FENETRE
  end RELIT;                                                 --| RESTE TELLE QUELLE

  procedure PARCOURS ( L :FLIST ) is
  begin
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
        declare
          W         : constant WINDOW   := L.all.all.T( N ).INFO.WIN;
          LF        : constant FLIST    := LIST_OF( W );
        begin
          if LF.all.all.E.FOLD /= NO_FOLDER and then not GET_VOL_INFO( PARVOL( LF.all.all.E.FOLD ) ).FLAGS( IS_OFFLINE ) then
            RELIT( LF, W );
          end if;
          PARCOURS( LF );
        end;
      end if;
    end loop;
  end PARCOURS;

begin
  PARCOURS( DESKTOP_LIST );
  SET_PORT( SAVE_PORT );
end       RELIT_FENETRES;




```


## 5e.5 Trois défauts trouvés en chemin

**`GET_VOL_INFO`** rendait l'information lue sur le disque, sans l'état hors ligne, qui est tenu dans le volume monté. Un volume éjecté paraissait en ligne pour tout le monde : pour Standard File, qui le gardait dans sa liste, et pour le Bureau dans `MAJ_ACCESSOIRES`.

`src/impl_sys/kalinda-files-impl.adb`, lignes 1827–1828 après le lot 5d. **Ancre :** `function GET_VOL_INFO : begin return VCB( OFVOLUME ).DSK_INFO.INFO;`

Bloc à remplacer :
```ada
begin
  return VCB( OFVOLUME ).DSK_INFO.INFO;
```
Bloc à insérer :
```ada
  INFO    : VOL_INFO          := VCB( OFVOLUME ).DSK_INFO.INFO;  --| LOT 5E : L'ETAT HORS LIGNE EST CELUI DU VOLUME MONTE
begin                                                        --| (L'INFORMATION LUE SUR LE DISQUE NE LE PORTAIT PAS :
  INFO.FLAGS( IS_OFFLINE ) := VCB( OFVOLUME ).HVOL.all.all.E.FLAGS( IS_OFFLINE );  --| UN VOLUME EJECTE PARAISSAIT EN LIGNE)
  return INFO;
```


**Les touches sans caractère.** Sous X11, Majuscule, Contrôle ou Option envoyaient un `KEY_DOWN` de caractère nul. Sur le Macintosh, une touche de modification ne produit aucun événement. L'état des modificateurs, lui, est toujours suivi.

`src/x86_64_X11/x11_input.adb`, ligne 178 après le lot 5d. **Ancre :** `if KEYBOARD_ACTIVE and KEY >= 0 and KEY <= 255 then`

Bloc à remplacer :
```ada
            if KEYBOARD_ACTIVE and KEY >= 0 and KEY <= 255 then
```
Bloc à insérer :
```ada
            if KEYBOARD_ACTIVE and KEY >= 0 and KEY <= 255 and CH /= 0 then     -- LOT 5E : PAS D'EVENEMENT POUR UNE TOUCHE SANS CARACTERE
                                                                -- (MAJUSCULE, CONTROLE, OPTION... : COMME SUR LE MACINTOSH ; UN NUL S'INSERAIT DANS LES NOMS)
```


**Bonjour** traçait son texte sans effacer : après un enregistrement, « Document : Nouveau » s'écrivait par-dessus « Aucun document. ». Il efface maintenant la région à mettre à jour avant de tracer, comme le fait une application Macintosh.

`src/appli/bonjour.adb`, ligne 239 après le lot 5d. **Ancre :** `BEGIN_UPDATE( W ); puis DESSINE;`

Bloc à remplacer :
```ada
        DESSINE;
```
Bloc à insérer :
```ada
        ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );      --| LOT 5E : EFFACER AVANT DE TRACER (LIMITE A LA
        DESSINE;                                             --| REGION A METTRE A JOUR) : LE TEXTE CHANGE
```


## Essais

| Essai | Résultat |
|---|---|
| `ejecter` (nouveau) | FB inséré et renommé « Archives » ; ses fenêtres et celle de SANS TITRE ouvertes ; Bonjour lancé. Enregistrer « Nouveau » dans SANS TITRE, dont la fenêtre est ouverte derrière. Ouvrir, Bureau : les deux volumes, Éjecter inactif sur SANS TITRE (démarrage). Archives choisi : Éjecter actif ; un clic, et le Bureau ferme sa fenêtre, grise son icône, l'éjecte ; la liste du dialogue n'a plus qu'un volume. Après Quitter, la fenêtre de SANS TITRE montre « Nouveau », sans avoir été refermée |
| dialogues Ouvrir et Enregistrer créés invisibles | tracés en entier |
| `initialiser`, `illisible`, `remplacer`, `fichiers` | alertes centrées ; « Remplacer ? » de Standard File au-dessus du dialogue |
| les 33 scénarios | vivants ; `arret` et `barres` : code 0. À la première passe, `fichiers` a montré une `CONSTRAINT_ERROR` du Bureau dans `RELIT_FENETRES` : `FINFO` est un enregistrement à variante, et le type était comparé pour un dossier (Papiers). Après correction, `fichiers`, `ejecter` et les cinq autres scénarios qui lancent des applications ont été rejoués : aucune exception du système (seulement les arrêts voulus de Bonjour sur la touche E) |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec |
| cibles | X11, framebuffer, IDE, Bonjour et Horloge construits |

## Ce qui reste

- Une fenêtre du Bureau n'est relue que pour les changements faits par un programme. Un dossier dont la fenêtre est ouverte, détruit par un programme, reste affiché.
- Standard File ne relit pas la liste des fichiers quand un autre programme, en arrière-plan, en crée un pendant que le dialogue est ouvert : il ne suit que les volumes.
- Le volume d'une application qui tourne ne s'éjecte pas depuis Standard File ; depuis le Bureau, rien ne l'empêche encore.
- Une application ne peut toujours pas **refuser** l'arrêt (l'« Annuler » d'un dialogue « Enregistrer ? »).
