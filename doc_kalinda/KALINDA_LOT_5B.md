# KALINDA — Lot 5b : une barre par programme, un seul exemplaire, Éteindre avec des programmes ouverts

Base : lot 5a. Patch : `KALINDA_LOT_5B.patch` (`git diff -M lot5 lot5b`), 14 fichiers (+386 / −98 lignes), sans fichier nouveau.

Les numéros de ligne se rapportent à l'état après le lot 5a. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont donnés en entier : `bonjour.adb`, `horloge.adb` et, dans le Segment Loader, la fonction `LAUNCH`. Sont seulement dans le patch : `scripts/essai_x11.sh` (scénario `barres` ; l'étape « Éteindre refusé » de `multiprogramme` est retirée) et `doc/KALINDA_APPLICATIONS.md`.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5B.patch`.

## Objet

| | Lot 5a | Lot 5b |
|---|---|---|
| Barre des menus | celle du Bureau pour tous | chaque programme a la sienne ; l'écran montre celle du programme au premier plan |
| Relancer une application ouverte | elle passe devant, les documents sont perdus | elle passe devant et reçoit les documents (`OPEN_EVENT`) |
| Copie d'une application (même bibliothèque) | un second exemplaire, qui partagerait les variables | refusée : l'exemplaire qui tourne passe devant |
| Éteindre avec des programmes ouverts | refusé | leur fin est demandée (`STOP_EVENT`) ; après cinq secondes, le Bureau propose de forcer la fin de ceux qui restent ou de renoncer |
| Attente d'un événement | `GET_NEXT_EVENT`, un top au plus | aussi `WAIT_NEXT_EVENT( MASK, E, SLEEP, MOUSE_RGN )` |
| Horloge | `GET_NEXT_EVENT` | barre Fichier/Quitter (Commande-Q), `WAIT_NEXT_EVENT` (0,25 s), fin sur `STOP_EVENT` |
| Bonjour | — | barre Fichier/Quitter, documents par `OPEN_EVENT` ; il ignore exprès `STOP_EVENT` |

Comme convenu, une application ne tourne qu'en **un exemplaire**. Une application à plusieurs documents, comme un traitement de texte, les reçoit tous dans le même exemplaire.

![Barres de l'Horloge et de Bonjour, Quitter, l'Horloge derrière Bonjour, Lettre envoyée à Bonjour, copie de l'Horloge, Éteindre](KALINDA_LOT_5B_barres.png)

La console du scénario `barres` :
```
SEGMENT_LOADER : Horloge LANCE, ZONE DE 128 KO
SEGMENT_LOADER : Horloge TERMINE, NORMAL_EXIT, …                   (Fichier, Quitter)
SEGMENT_LOADER : Horloge LANCE, ZONE DE 128 KO
SEGMENT_LOADER : Bonjour LANCE, ZONE DE 256 KO
SEGMENT_LOADER : Bonjour : Bonjour DEJA LANCE, PASSE DEVANT        (double-clic sur Lettre)
SEGMENT_LOADER : Copie de Horloge : Horloge DEJA LANCE, PASSE DEVANT
SEGMENT_LOADER : Horloge TERMINE, NORMAL_EXIT, …                   (Éteindre : STOP_EVENT)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, …                   (Éteindre : fin imposée)
```
puis KALINDA s'arrête, code de sortie 0.

## 5b.1 Les globales

Quatre champs s'ajoutent aux globales de chaque tâche :
- `ARRET_DEMANDE` : une demande de fin à rendre (`STOP_EVENT`) ;
- `FIN_FORCEE` : la fin imposée par le Bureau ;
- `DOCUMENTS_DONNES` : des documents arrivés pendant que le programme tourne (`OPEN_EVENT`) ;
- `BARRE` : sa barre des menus.

Les tâches de `GLOBALES` partent de `NO_TSK`. `DRAW_MENU_BAR` peut en effet être appelé à l'élaboration, avant que le Bureau ne soit la tâche interactive.

`src/hide/globales.ads`, ligne 21 après le lot 5a. **Ancre :** `FINDER_TSK : NOYAU.TSK;`

Bloc à remplacer :
```ada
  FINDER_TSK                  : NOYAU.TSK;                   --| TACHE SPECIALE : CELLE DU BUREAU (OBLIGE DE METTRE CELA ICI : UTILISE PAR LE FINDER)
```
Bloc à insérer :
```ada
  FINDER_TSK                  : NOYAU.TSK         := NOYAU.NO_TSK;  --| TACHE SPECIALE : CELLE DU BUREAU (OBLIGE DE METTRE CELA ICI : UTILISE PAR LE FINDER)
```

`src/hide/globales.ads`, ligne 71 après le lot 5a. **Ancre :** `VERS_AVANT_PLAN : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
                                VERS_AVANT_PLAN   : BOOLEAN := FALSE;  --| PAR LE PROCHAIN GET_NEXT_EVENT DE LA TACHE (LOT 5A)
```
Bloc à insérer :
```ada
                                VERS_AVANT_PLAN   : BOOLEAN := FALSE;  --| PAR LE PROCHAIN GET_NEXT_EVENT DE LA TACHE (LOT 5A)
                                ARRET_DEMANDE     : BOOLEAN := FALSE;  --| LOT 5B : DEMANDE DE FIN A RENDRE (STOP_EVENT),
                                FIN_FORCEE        : BOOLEAN := FALSE;  --| FIN IMPOSEE AU PROCHAIN GET_NEXT_EVENT, DOCUMENTS
                                DOCUMENTS_DONNES  : BOOLEAN := FALSE;  --| ARRIVES PENDANT QU'IL TOURNE (OPEN_EVENT)
                                BARRE             : MENUS.MBAR        := MENUS.NO_MBAR;  --| SA BARRE DES MENUS (LOT 5B), MONTREE QUAND IL EST DEVANT
```


Les agrégats de globales du système, du Bureau et de l'IDE (celui des programmes est dans `LAUNCH`) :

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 38 après le lot 5a. **Ancre :** `VERS_AVANT_PLAN => FALSE`

Bloc à remplacer :
```ada
                                        VERS_AVANT_PLAN     => FALSE
```
Bloc à insérer :
```ada
                                        VERS_AVANT_PLAN     => FALSE,
                                        ARRET_DEMANDE       => FALSE,  --| LOT 5B
                                        FIN_FORCEE          => FALSE,
                                        DOCUMENTS_DONNES    => FALSE,
                                        BARRE               => MENUS.NO_MBAR
```

`src/finder/finder_code.adb`, ligne 43 après le lot 5a. **Ancre :** `VERS_AVANT_PLAN => FALSE`

Bloc à remplacer :
```ada
                              VERS_AVANT_PLAN     => FALSE
```
Bloc à insérer :
```ada
                              VERS_AVANT_PLAN     => FALSE,
                              ARRET_DEMANDE       => FALSE,  --| LOT 5B
                              FIN_FORCEE          => FALSE,
                              DOCUMENTS_DONNES    => FALSE,
                              BARRE               => MENUS.NO_MBAR
```

`src/ide/ide_code.adb`, ligne 49 après le lot 5a. **Ancre :** `VERS_AVANT_PLAN => FALSE`

Bloc à remplacer :
```ada
                              VERS_AVANT_PLAN     => FALSE
```
Bloc à insérer :
```ada
                              VERS_AVANT_PLAN     => FALSE,
                              ARRET_DEMANDE       => FALSE,  --| LOT 5B
                              FIN_FORCEE          => FALSE,
                              DOCUMENTS_DONNES    => FALSE,
                              BARRE               => MENUS.NO_MBAR
```


## 5b.2 Une barre des menus par programme

Sur le Macintosh, la liste des menus est une globale basse que MultiFinder échange avec chaque application. Ici, c'est une globale de tâche, `BARRE`, dans le même esprit que la zone ou le port.

- **`MENU_LIST`** n'est plus une variable : c'est la fonction qui rend la barre de la tâche courante. Elle crée une barre minimale (menu des programmes et plume) à la première demande. Une barre **forcée** (`BARRE_FORCEE`) passe devant, le temps de construire une barre minimale ou d'en tracer une autre. Avant toute tâche, la barre initiale sert. `FIXE_MENU_LIST` range une barre dans les globales de la tâche courante : c'est ce que fait `SET_MENU_BAR`.
- **`DRAW_MENU_BAR`** trace la barre du programme au premier plan (`BARRE_AFFICHEE`), quel que soit l'appelant. Un programme derrière peut l'appeler sans rien abîmer. L'ancien corps devient `TRACE_BARRE`, qui trace la barre courante : `DRAW_MENU_BAR` la force.
- **Le menu des programmes** est toujours refait au tracé. `RECONSTRUIT_MENU_PROGS` ne touche plus à aucune barre : chacune remplace le sien à son prochain tracé, grâce au numéro de version qui existait déjà (`PROG_MENU_VERSION`). La barre de devant est retracée tout de suite, et une barre de derrière l'est quand son programme repasse devant (`SET_FRONT_PROGRAM`).
- **Les opérations sur les menus** (`INSERT_MENU`, `DELETE_MENU`, `MENU_SELECT`, `MENU_KEY`…) portent sur la barre de l'appelant. Seul le programme au premier plan reçoit clics et touches : c'est donc aussi la barre affichée.

`src/impl_sys/kalinda-menus-impl.adb`, ligne 105 après le lot 5a. **Ancre :** `MENU_LIST : MBAR := NO_MBAR;`

Bloc à remplacer :
```ada
  MENU_LIST                   : MBAR              := NO_MBAR;  --| LA BARRE DES MENUS COURANTE
```
Bloc à insérer :
```ada
  BARRE_INITIALE    : MBAR              := NO_MBAR;          --| LOT 5B : CHAQUE TACHE A SA BARRE (SA GLOBALE BARRE) ;
  BARRE_FORCEE                : MBAR              := NO_MBAR;  --| CELLE-CI SERT AVANT TOUTE TACHE, LA BARRE FORCEE LE
  function  MENU_LIST                                                 return MBAR;  --| TEMPS DE CONSTRUIRE OU DE TRACER UNE AUTRE BARRE.
  procedure FIXE_MENU_LIST    ( B :MBAR );                   --| MENU_LIST : LA BARRE DE LA TACHE COURANTE
  function  BARRE_AFFICHEE                                  return MBAR;  --| CELLE DU PROGRAMME AU PREMIER PLAN
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 268–273 après le lot 5a. **Ancre :** `GET_MINIMAL_BAR … SAVED_MBAR : MBAR := MENU_LIST;`

Bloc à remplacer :
```ada
    SAVED_MBAR      : MBAR    := MENU_LIST;                  --| GARER LA BARRE COURANTE POUR SE SERVIR D' INSERT
    MIN_BAR         : MBAR    := MBAR( MBARS.NEW_HANDLE( NATURAL(MAX_MENUS) ) );  --| CREER UNE NOUVELLE BARRE AVEC SES EMPLACEMENTS
  begin
    SYS_MENU_PROTECT := FALSE;                               --| DEPROTEGRER LE MENU SYSTEME POUR POUVOIR Y INSERER QUELQUECHOSE
    MENU_LIST        := MIN_BAR;                             --| METTRE UNE NOUVELLE MENU_LIST POUR LES INSERTIONS
    MENU_LIST.all.all := (
```
Bloc à insérer :
```ada
    SAVED_MBAR      : MBAR    := BARRE_FORCEE;               --| GARER LA BARRE FORCEE POUR SE SERVIR D' INSERT
    MIN_BAR         : MBAR    := MBAR( MBARS.NEW_HANDLE( NATURAL(MAX_MENUS) ) );  --| CREER UNE NOUVELLE BARRE AVEC SES EMPLACEMENTS
  begin
    SYS_MENU_PROTECT := FALSE;                               --| DEPROTEGRER LE MENU SYSTEME POUR POUVOIR Y INSERER QUELQUECHOSE
    BARRE_FORCEE     := MIN_BAR;                             --| METTRE UNE NOUVELLE MENU_LIST POUR LES INSERTIONS
    BARRE_FORCEE.all.all := (
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 289 après le lot 5a. **Ancre :** `GET_MINIMAL_BAR … MENU_LIST := SAVED_MBAR;`

Bloc à remplacer :
```ada
    MENU_LIST        := SAVED_MBAR;                          --| RESTAURER LA BARRE D'AVANT L'APPEL
```
Bloc à insérer :
```ada
    BARRE_FORCEE     := SAVED_MBAR;                          --| RESTAURER LA BARRE D'AVANT L'APPEL
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 296 après le lot 5a. **Ancre :** `end GET_MINIMAL_BAR; et sa ligne de tirets, puis la ligne vide qui suit`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  function MENU_LIST return MBAR is                          --| LOT 5B : LA BARRE DE LA TACHE COURANTE, CREEE
    A               : constant ADDRESS  := GADR( CUR_TSK );  --| MINIMALE A SA PREMIERE DEMANDE (DANS SA ZONE, QUI
  begin                                                      --| EST LA ZONE COURANTE DU DETENTEUR DU JETON)
    if BARRE_FORCEE /= NO_MBAR then
      return BARRE_FORCEE;
    elsif A = NULL_ADDRESS then
      return BARRE_INITIALE;
    end if;
    declare
      G             : constant GLOBALES.APROG_TASK_GLOBS    := GLOBALES.GLOBS( A );
    begin
      if G.all.BARRE = NO_MBAR then
        G.all.BARRE := GET_MINIMAL_BAR;
      end if;
      return G.all.BARRE;
    end;
  end MENU_LIST;


  procedure FIXE_MENU_LIST ( B :MBAR ) is
    A               : constant ADDRESS  := GADR( CUR_TSK );
  begin
    if A = NULL_ADDRESS then
      BARRE_INITIALE := B;
    else
      GLOBALES.GLOBS( A ).all.BARRE := B;
    end if;
  end FIXE_MENU_LIST;


  function BARRE_AFFICHEE return MBAR is                     --| LA BARRE DU PROGRAMME AU PREMIER PLAN, SINON CELLE
    T               : constant TSK                := GLOBALES.INTERACTIVE_TSK;  --| DE L'APPELANT
  begin
    if T /= NO_TSK and then GADR( T ) /= NULL_ADDRESS
       and then GLOBALES.GLOBS( GADR( T ) ).all.BARRE /= NO_MBAR then
      return GLOBALES.GLOBS( GADR( T ) ).all.BARRE;
    end if;
    return MENU_LIST;
  end BARRE_AFFICHEE;


```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 561–562 après le lot 5a. **Ancre :** `procedure DRAW_MENU_BAR`

Bloc à remplacer :
```ada
          procedure                     DRAW_MENU_BAR
  is                                    -------------
```
Bloc à insérer :
```ada
          procedure                     TRACE_BARRE          --| LOT 5B : LA BARRE COURANTE (FORCEE PAR
  is                                    -------------        --| DRAW_MENU_BAR)
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 569–572 après le lot 5a. **Ancre :** `if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then`

Bloc à supprimer :
```ada
    if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then       --| LES PROGRAMMES OU LE PREMIER PLAN ONT CHANGE (LOT 5A)
      VERSION_VUE := GLOBALES.VERSION_PROGRAMMES;
      RECONSTRUIT_MENU_PROGS;
    end if;
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 599 après le lot 5a. **Ancre :** `DRAW_MENU_BAR (devenu TRACE_BARRE) … SET_PORT( SAVE_PORT ); puis la ligne vide, juste avant end DRAW_MENU_BAR;`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  end     TRACE_BARRE;
          -------------


                                        -------------
          procedure                     DRAW_MENU_BAR        --| LOT 5B : L'ECRAN MONTRE LA BARRE DU PROGRAMME
  is                                    -------------        --| AU PREMIER PLAN, QUEL QUE SOIT L'APPELANT
  begin
    if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then       --| LES PROGRAMMES OU LE PREMIER PLAN ONT CHANGE (LOT 5A)
      VERSION_VUE := GLOBALES.VERSION_PROGRAMMES;
      RECONSTRUIT_MENU_PROGS;
    end if;
    BARRE_FORCEE := BARRE_AFFICHEE;
    TRACE_BARRE;                                             --| MET AUSSI A JOUR SON MENU DES PROGRAMMES
    BARRE_FORCEE := NO_MBAR;
  exception
    when others =>
      BARRE_FORCEE := NO_MBAR;
      raise;
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 649–653 après le lot 5a. **Ancre :** `GET_NEW_M_BAR … SAVED_MBAR : MBAR := MENU_LIST;`

Bloc à remplacer :
```ada
    SAVED_MBAR      : MBAR    := MENU_LIST;                  --| GARER LA BARRE ACTUELLE, POUR LA RESTITUER PLUS LOIN
    RETOURNEE       : MBAR;
--    BM  : MENUBAR := MENUBAR(RESOURCES.GETRESOURCE( NOM ));
  begin
    MENU_LIST := GET_MINIMAL_BAR;                            --| REMPLACER LE MENU_LIST PAR UNE BARRE MINIMALE
```
Bloc à insérer :
```ada

    RETOURNEE       : MBAR;
--    BM  : MENUBAR := MENUBAR(RESOURCES.GETRESOURCE( NOM ));
  begin
    RETOURNEE := GET_MINIMAL_BAR;                            --| UNE BARRE MINIMALE (LA RESSOURCE N'EST PAS ENCORE LUE)
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 659–660 après le lot 5a. **Ancre :** `RETOURNEE := MENU_LIST;`

Bloc à supprimer :
```ada
    RETOURNEE := MENU_LIST;                                  --| RENDRE LA BARRE CONSTITUEE
    MENU_LIST := SAVED_MBAR;                                 --| RESTAURER LA BARRE INITIALEMENT PRESENTE
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 679 après le lot 5a. **Ancre :** `if MB /= NO_MBAR then MENU_LIST := MB; end if;`

Bloc à remplacer :
```ada
    if  MB /= NO_MBAR  then  MENU_LIST := MB;  end if;
```
Bloc à insérer :
```ada
    if  MB /= NO_MBAR  then  FIXE_MENU_LIST( MB );  end if;
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 753–759 après le lot 5a. **Ancre :** `RECONSTRUIT_MENU_PROGS … RESET_MENU_WIDTH; puis SYS_MENU_PROTECT := FALSE;`

Bloc à remplacer :
```ada
  SYS_MENU_PROTECT := FALSE;                                 --| L'ANCIEN QUITTE LA BARRE, LE NOUVEAU PREND SA PLACE
  DELETE_MENU( GENRE_MENU_OBLIGE'POS( PROGS_MENU ) );
  INSERT_MENU( MENU_PROGS, 1 );                              --| EN TETE DE BARRE, A SA PLACE
  SYS_MENU_PROTECT := TRUE;
  DISPOSE_MENU( ANCIEN );
  PROG_MENU_VERSION := PROG_MENU_VERSION + 1;
  MENU_LIST.all.all.E.PROG_MENU_VERSION := PROG_MENU_VERSION;
```
Bloc à insérer :
```ada
  DISPOSE_MENU( ANCIEN );                                    --| LOT 5B : CHAQUE BARRE LE REMPLACE A SON PROCHAIN
  PROG_MENU_VERSION := PROG_MENU_VERSION + 1;                --| TRACE (PROG_MENU_VERSION)
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 1292 après le lot 5a. **Ancre :** `MENU_LIST := GET_MINIMAL_BAR;`

Bloc à remplacer :
```ada
  MENU_LIST := GET_MINIMAL_BAR;                              --| UNE PETITE BARRE DE MENUS SYSTEME QUE L'ON POURRA COPIER
```
Bloc à insérer :
```ada
  BARRE_INITIALE := GET_MINIMAL_BAR;                         --| UNE PETITE BARRE DE MENUS SYSTEME QUE L'ON POURRA COPIER
```


La barre du Bureau est construite à l'élaboration de `DESKMENUS`, avant que le Bureau n'ait ses globales : il la range dans les siennes au démarrage.

`src/finder/finder_code.adb`, ligne 1886 après le lot 5a. **Ancre :** `NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );`

Bloc à remplacer :
```ada
    NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );               --| NE PAS OUBLIER LES GLOBALES AVANT TOUT APPEL LES UTILISANT (POTENTIELLEMENT TOUT APPEL SYSTEME)
```
Bloc à insérer :
```ada
    NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );               --| NE PAS OUBLIER LES GLOBALES AVANT TOUT APPEL LES UTILISANT (POTENTIELLEMENT TOUT APPEL SYSTEME)
    SET_MENU_BAR( DESK_MBAR );                               --| SA BARRE DES MENUS EST DANS SES GLOBALES (LOT 5B)
```


Un programme reçoit sa barre minimale au lancement, prise dans sa zone (voir `LAUNCH` ci-dessous) : elle disparaît avec lui.

## 5b.3 Un seul exemplaire ; les documents d'un programme qui tourne

La fiche d'un programme note le chemin de sa bibliothèque sur l'hôte. `LAUNCH` lit d'abord ce chemin dans le fichier APPL. Si un programme en cours a le même chemin, que ce soit sous le même nom ou sous celui d'une copie, il passe devant au lieu d'être lancé une seconde fois. Les documents donnés par `SET_APP_FILES` remplacent alors ceux de sa fiche, et `DOCUMENTS_DONNES` lui vaudra un `OPEN_EVENT` ; il les lit par `COUNT_APP_FILES` et `GET_APP_FILES`, comme au démarrage. Les abandons de lancement passent par `LIBERE_DEMANDE`, qui rend aussi le chemin.

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 64 après le lot 5a. **Ancre :** `type PROGRAMME_REF is access PROGRAMME; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  type CHAINE                           is access STRING;    --| LE CHEMIN DE LA BIBLIOTHEQUE SUR L'HOTE (LOT 5B)

```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 74 après le lot 5a. **Ancre :** `DOSSIER : FOLDER;`

Bloc à remplacer :
```ada
                                          DOSSIER : FOLDER;
```
Bloc à insérer :
```ada
                                          DOSSIER : FOLDER;
                                          CHEMIN  : CHAINE            := null;  --| UN SEUL EXEMPLAIRE PAR BIBLIOTHEQUE (LOT 5B)
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 86 après le lot 5a. **Ancre :** `procedure LIBERE_TACHE is new UNCHECKED_DEALLOCATION( PROGRAMME, PROGRAMME_REF );`

Bloc à remplacer :
```ada
  procedure LIBERE_TACHE      is new UNCHECKED_DEALLOCATION( PROGRAMME, PROGRAMME_REF );
```
Bloc à insérer :
```ada
  procedure LIBERE_TACHE      is new UNCHECKED_DEALLOCATION( PROGRAMME, PROGRAMME_REF );
  procedure LIBERE_CHAINE     is new UNCHECKED_DEALLOCATION( STRING, CHAINE );
```


La fonction `LAUNCH` entière, lignes 300–417 après le lot 5a. **Ancre :** de `function LAUNCH ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is` jusqu'à `end LAUNCH;`, à remplacer par :

```ada
          function            LAUNCH                        ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is

  ZONE_APPELANTE              : constant ZONE               := GET_ZONE;
  LIBRE_AVANT                           : constant SBYTES   := FREE_MEM( ORIG_ZONE );
  N                                     : NATURAL           := 0;
  E                                     : CHARGEUR_HOTE.POINTS_D_ENTREE;
  Z                                     : ZONE;
  G                                     : GLOBALES.APROG_TASK_GLOBS;
  P                                     : PROG;
  T                                     : TSK;
  PREFEREE, MINIMALE, TAILLE  : LONG;
  NOM                                   : FILNAM;
  BARRE                                 : MENUS.MBAR;
  CH                                    : CHAINE;

  procedure LIBERE_DEMANDE is                                --| LANCEMENT REFUSE : LES DOCUMENTS ET LE CHEMIN
  begin
    LIBERE_DOCS( DOCS_A_DONNER );
    LIBERE_CHAINE( CH );
  end LIBERE_DEMANDE;

begin
  CH := new STRING'( CHEMIN_HOTE( NAME, FROM_FOLDER ) );     --| LE FICHIER APPL ILLISIBLE PROPAGE NAME_ERROR,
  for I in FICHES'RANGE loop                                 --| USE_ERROR OU END_ERROR
    if FICHES( I ).ETAT = EN_COURS and then FICHES( I ).CHEMIN.all = CH.all then  --| LOT 5B : UN SEUL EXEMPLAIRE PAR BIBLIOTHEQUE ; LE
      TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " : "   --| PROGRAMME QUI LA TIENT PASSE DEVANT ET RECOIT
                        & FICHES( I ).NOM.S( 1 .. NATURAL( FICHES( I ).NOM.LEN ) )  --| LES DOCUMENTS (OPEN_EVENT)
                        & " DEJA LANCE, PASSE DEVANT" );
      LIBERE_CHAINE( CH );
      if DOCS_A_DONNER /= null then
        LIBERE_DOCS( FICHES( I ).DOCS );
        FICHES( I ).DOCS    := DOCS_A_DONNER;
        FICHES( I ).MESSAGE := MESSAGE_A_DONNER;
        FICHES( I ).G.all.DOCUMENTS_DONNES := TRUE;
        DOCS_A_DONNER := null;
      end if;
      MESSAGE_A_DONNER := APP_OPEN;
      SET_FRONT_PROGRAM( FICHES( I ).T );
      return NORMAL_EXIT;
    end if;
  end loop;
  for I in FICHES'RANGE loop
    if FICHES( I ).ETAT = LIBRE then
      N := I;
      exit;
    end if;
  end loop;
  if N = 0 or NAME'LENGTH > NOM.S'LENGTH then                --| PLUS DE FICHE LIBRE
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, TROP DE PROGRAMMES" );
    LIBERE_DEMANDE;
    return NOT_ENOUGH_MEMORY;
  end if;

  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CH.all & ")" );
    E := CHARGEUR_HOTE.CHARGE( CH.all, PRINCIPAL_DE( CH.all ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      LIBERE_DEMANDE;
      return LOAD_FAILED;
  end;

  LIS_TAILLE( NAME, FROM_FOLDER, PREFEREE, MINIMALE );       --| LA TAILLE DE SA ZONE
  SET_ZONE( ORIG_ZONE );                                     --| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin                                                      --| ORIGINE : LA SOUHAITEE, SINON LA MINIMALE ;
    TAILLE := PREFEREE;                                      --| NEW_ZONE LA REND COURANTE, LA ZONE DE
    NEW_ZONE( SBYTES( TAILLE ) );                            --| L'APPELANT EST RAMENEE AUSSITOT
  exception
    when others =>
      begin
        TAILLE := MINIMALE;
        NEW_ZONE( SBYTES( TAILLE ) );
      exception
        when others =>
          SET_ZONE( ZONE_APPELANTE );
          CHARGEUR_HOTE.DECHARGE( E );
          LIBERE_DEMANDE;
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;
  BARRE := MENUS.GET_NEW_M_BAR( 0 );                         --| SA BARRE DES MENUS MINIMALE, DANS SA ZONE (LOT 5B)
  SET_ZONE( ZONE_APPELANTE );

  G := new GLOBALES.PROG_TASK_GLOBS'(                        --| SES GLOBALES ; JETON.PRENDRE LUI DONNERA SA ZONE
          CUR_ZONE            => Z,
          MEM_SIZE            => SBYTES( TAILLE ),
          STK_SIZE            => 0,
          STK_LIMIT           => SYSTEM.NULL_ADDRESS,
          ACTIVE_TE_HDL                 => null,
          CUR_FOLDER                    => FROM_FOLDER,      --| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
          THE_PORT            => GET_W_MGR_PORT,             --| COMME APRES INIT_WINDOWS
          RES_GLOBS           => RESOURCES.DEFAULT_RES_GLOBS,
          INFOAPPLITACHE                => 0,
          NEXT_INTERACTABLE   => NO_TSK,
          VERS_ARRIERE_PLAN   => FALSE,
          VERS_AVANT_PLAN               => FALSE,
          ARRET_DEMANDE                 => FALSE,
          FIN_FORCEE                    => FALSE,
          DOCUMENTS_DONNES    => FALSE,
          BARRE                         => BARRE
          );
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );  --| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );                      --| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then                          --| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    LIBERE_DEMANDE;
    return NOT_ENOUGH_MEMORY;
  end if;

  NOM.LEN := UBYTE( NAME'LENGTH );
  NOM.S( 1 .. NAME'LENGTH ) := NAME;
  FICHES( N ) := ( ETAT                 => EN_COURS,
                       T                => T,
                       P                => P,
                       G                => G,
                       Z                => Z,
                       E                => E,
                       NOM              => NOM,
                       DOSSIER          => FROM_FOLDER,
                       CHEMIN => CH,
                       TAILLE => TAILLE,
                       LIBRE_AVANT      => LIBRE_AVANT,
                       DOCS             => DOCS_A_DONNER,    --| SES DOCUMENTS LUI APPARTIENNENT DESORMAIS
                       MESSAGE          => MESSAGE_A_DONNER,
                       TACHE  => null,
                       RESULTAT         => NORMAL_EXIT );
  DOCS_A_DONNER    := null;
  MESSAGE_A_DONNER := APP_OPEN;
  GLOBALES.PROGRAMMES( N ) := ( T => T, NOM => NOM );

  FICHES( N ).TACHE := new PROGRAMME;
  FICHES( N ).TACHE.DEMARRE( N );                            --| ELLE ATTEND LE JETON
  SET_FRONT_PROGRAM( T );                                    --| LE NOUVEAU PROGRAMME PASSE DEVANT, LE BUREAU
  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " LANCE, ZONE DE" & LONG'IMAGE( TAILLE / 1024 ) & " KO" );  --| DERRIERE
  return NORMAL_EXIT;

end       LAUNCH;
```

`GET_EXITED` rend le chemin :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 587 après le lot 5a. **Ancre :** `LIBERE_TACHE( F.TACHE );`

Bloc à remplacer :
```ada
        LIBERE_TACHE( F.TACHE );
```
Bloc à insérer :
```ada
        LIBERE_TACHE( F.TACHE );
        LIBERE_CHAINE( F.CHEMIN );
```


## 5b.4 Les événements

- **`STOP_EVENT`** : la demande de fin (`ARRET_DEMANDE`), le *Quit* que le Finder de System 7 adresse aux applications à l'arrêt.
- **`OPEN_EVENT`** : des documents pour le programme qui tourne (`DOCUMENTS_DONNES`).

Ces deux genres d'événements existaient dans `EVENT_TYPE` sans avoir jamais servi. Comme les passages de plan, ils viennent des globales de la tâche et non de la file, et un programme en arrière-plan les reçoit.

- **La fin imposée** (`FIN_FORCEE`) se fait au début de `GET_NEXT_EVENT` et de `WAIT_NEXT_EVENT` : `FIN_IMPOSEE` y appelle `EXIT_TO_SHELL`. Le programme est alors dans le Toolbox, avec le jeton, à un endroit sûr. L'exception remonte jusqu'à sa tâche, qui le termine normalement : fenêtres, partie ressources, premier plan, jeton.
- **`WAIT_NEXT_EVENT( MASK, E, SLEEP, MOUSE_RGN )`** (Inside Macintosh VI, `WaitNextEvent`) est l'entrée 16 de la table d'`EVENTS`. Tant qu'il n'y a rien, le jeton reste aux autres programmes, et un regard est porté à chaque top. L'événement nul n'est rendu qu'au bout de `SLEEP`, une `DURATION`. Quand `MOUSE_RGN` est donnée, la sortie de la souris hors de la région rend `MOUSE_MOVE`. `SLEEP` est en secondes et non en tops : c'est le type naturel d'Ada.

`src/api/kalinda.ads`, ligne 659 après le lot 5a. **Ancre :** `procedure EVENT_AVAIL ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );`

Bloc à remplacer :
```ada
  procedure EVENT_AVAIL                 ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
```
Bloc à insérer :
```ada
  procedure EVENT_AVAIL                 ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
  procedure WAIT_NEXT_EVENT   ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;  --| LOT 5B (INSIDE MACINTOSH VI, WaitNextEvent) : ATTENDRE
                                          SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null );  --| SANS TENIR LE JETON, AU PLUS SLEEP ; MOUSE_MOVE QUAND
                                                             --| LA SOURIS EST HORS DE MOUSE_RGN
```


Le relais :

`src/api_bdy/kalinda-events.adb`, ligne 9 après le lot 5a. **Ancre :** `subtype EVENTS_TOC is DISPATCH.TOC ( 0..15 );`

Bloc à remplacer :
```ada
  subtype EVENTS_TOC          is DISPATCH.TOC ( 0..15 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE EVENTS
```
Bloc à insérer :
```ada
  subtype EVENTS_TOC          is DISPATCH.TOC ( 0..16 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE EVENTS
```

`src/api_bdy/kalinda-events.adb`, ligne 247 après le lot 5a. **Ancre :** `pragma INLINE( SET_EVENT_MASK );`

Bloc à remplacer :
```ada
pragma INLINE( SET_EVENT_MASK );
```
Bloc à insérer :
```ada
pragma INLINE( SET_EVENT_MASK );
--|#################################################################################################
--|                 PROCEDURE WAIT_NEXT_EVENT               (16)                                                                  --| LOT 5B
procedure WAIT_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD; SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null ) is

  JMP_TBL : EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_WAIT_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD; SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL );
  pragma INTERFACE ( ADA, JMP_WAIT_NEXT_EVENT ); for JMP_WAIT_NEXT_EVENT use at JMP_TBL( 16 );

begin JMP_WAIT_NEXT_EVENT ( MASK, THE_EVENT, SLEEP, MOUSE_RGN ); end WAIT_NEXT_EVENT;
pragma INLINE( WAIT_NEXT_EVENT );
```


L'implantation :

`src/impl_sys/kalinda-events-impl.adb`, lignes 49–52 après le lot 5a. **Ancre :** `procedure SET_EVENT_MASK ( M :EVENT_MASK );`

Bloc à remplacer :
```ada
  procedure SET_EVENT_MASK              ( M :EVENT_MASK );   --| (15)


  EVENTS_TOC                  : constant DISPATCH.TOC ( 0..15 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  procedure SET_EVENT_MASK              ( M :EVENT_MASK );   --| (15)
  procedure WAIT_NEXT_EVENT             ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;  --| (16) LOT 5B
                                          SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null );


  EVENTS_TOC                  : constant DISPATCH.TOC ( 0..16 ) := (  --| TABLE DE SAUT
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 62 après le lot 5a. **Ancre :** `OS_EVENT_AVAIL'ADDRESS, SET_EVENT_MASK'ADDRESS`

Bloc à remplacer :
```ada
                              OS_EVENT_AVAIL'ADDRESS,       SET_EVENT_MASK'ADDRESS
```
Bloc à insérer :
```ada
                              OS_EVENT_AVAIL'ADDRESS,       SET_EVENT_MASK'ADDRESS,
                              -- 16
                              WAIT_NEXT_EVENT'ADDRESS
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 408 après le lot 5a. **Ancre :** `RETIRE_OU_DISPO_APPLICATION … le return; de la branche EN_AVANT_PLAN (G.all.VERS_AVANT_PLAN := FALSE;)`

Bloc à remplacer :
```ada
      return;
```
Bloc à insérer :
```ada
      return;
    elsif G.all.ARRET_DEMANDE and then STOP_EVENT / M then   --| LOT 5B : LA DEMANDE DE FIN (LE "QUIT" QUE
      E := ( STOP_EVENT, 0, null, T, PT, CUR_MODIFIERS );    --| MULTIFINDER FAISAIT A L'ARRET), ET DES
      if GET then                                            --| DOCUMENTS DONNES AU PROGRAMME QUI TOURNE
        G.all.ARRET_DEMANDE := FALSE;                        --| DEJA (COUNT_APP_FILES LES REND)
      end if;
      return;
    elsif G.all.DOCUMENTS_DONNES and then OPEN_EVENT / M then
      E := ( OPEN_EVENT, 0, null, T, PT, CUR_MODIFIERS );
      if GET then
        G.all.DOCUMENTS_DONNES := FALSE;
      end if;
      return;
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 504 après le lot 5a. **Ancre :** `end RETIRE_OU_DISPO_APPLICATION; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

  procedure FIN_IMPOSEE is                                   --| LOT 5B : LE BUREAU A IMPOSE LA FIN DU PROGRAMME
  begin                                                      --| (ETEINDRE, DEMANDE RESTEE SANS EFFET) : ELLE SE
    if GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.FIN_FORCEE then  --| FAIT ICI, AVEC LE JETON, COMME PAR EXIT_TO_SHELL
      SEGMENT_LOADER.EXIT_TO_SHELL;
    end if;
  end FIN_IMPOSEE;

```

`src/impl_sys/kalinda-events-impl.adb`, ligne 510 après le lot 5a. **Ancre :** `GET_NEXT_EVENT … E : EVENT_RECORD; … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  FIN_IMPOSEE;
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 537 après le lot 5a. **Ancre :** `end EVENT_AVAIL; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________
                                                             --| (16)
          procedure           WAIT_NEXT_EVENT               ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;
                                                              SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null ) is

  T       : constant NOYAU.TSK          := NOYAU.CUR_TSK;    --| LOT 5B. COMME GET_NEXT_EVENT, MAIS L'EVENEMENT
  FIN     : constant CALENDAR.TIME      := CALENDAR."+"( CALENDAR.CLOCK, SLEEP );  --| NUL N'EST RENDU QU'AU BOUT DE SLEEP : D'ICI LA,
  E       : EVENT_RECORD;                                    --| LE JETON RESTE AUX AUTRES (UN REGARD PAR TOP).
begin                                                        --| LA SOURIS HORS DE MOUSE_RGN : MOUSE_MOVE
  loop
    FIN_IMPOSEE;
    RETIRE_OU_DISPO_APPLICATION( MASK, E, TRUE );
    exit when E.WHAT /= NULL_EVENT;
    if DRAW.RGNS."/="( MOUSE_RGN, null ) and then MOUSE_MOVE / MASK then
      declare
        P : constant DRAW.POINT         := GET_MOUSE;
      begin
        if not DRAW.PT_IN_RGN( P, MOUSE_RGN ) then
          E := ( MOUSE_MOVE, 0, null, CALENDAR.CLOCK, P, GLOBALES.CUR_MODIFIERS );
          exit;
        end if;
      end;
    end if;
    exit when CALENDAR.">="( CALENDAR.CLOCK, FIN );
    JETON.RENDRE;
    select
      EXCLUSIVITE.ATTENDRE;
    or
      delay ATTENTE_AU_REPOS;
    end select;
    JETON.PRENDRE( T );
  end loop;
  THE_EVENT := E;

end       WAIT_NEXT_EVENT;

```


## 5b.5 Éteindre avec des programmes ouverts

`TRAITE_CMD_ETEINDRE` ne refuse plus. S'il reste des programmes, il leur demande leur fin, note l'heure et rend la main au Bureau. Après chaque événement, `VERIFIE_ARRET` regarde où on en est :
- s'il ne reste plus de programme, il éteint ;
- si l'un d'eux tourne encore au bout de `ATTENTE_ARRET` (cinq secondes), une alerte le nomme : « Bonjour ne s'est pas terminé. OK : forcer sa fin. Annuler : ne pas éteindre. » OK impose la fin de tous ceux qui restent, et l'attente reprend. Annuler retire les demandes.

Pendant l'attente, le Bureau et les programmes continuent de tourner : une application peut, par exemple, demander s'il faut enregistrer un document.

`src/finder/finder_code.adb`, ligne 468 après le lot 5a. **Ancre :** `MUPLOC : POINT; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  ARRET_EN_ATTENTE            : BOOLEAN           := FALSE;  --| LOT 5B : ETEINDRE ATTEND LA FIN DES PROGRAMMES,
  DEBUT_ATTENTE                         : CALENDAR.TIME;     --| A QUI LA FIN EST DEMANDEE DEPUIS DEBUT_ATTENTE
  ATTENTE_ARRET                         : constant DURATION := 5.0;
```

`src/finder/finder_code.adb`, ligne 1865 après le lot 5a. **Ancre :** `end RELEVE_PROGRAMMES_TERMINES; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure VERIFIE_ARRET is                                 --| LOT 5B : ETEINDRE A DEMANDE LEUR FIN AUX PROGRAMMES
    use CALENDAR;                                            --| (STOP_EVENT). QUAND IL N'Y EN A PLUS, L'ARRET SE
    RESTANT         : NATURAL := 0;                          --| FAIT ; S'IL EN RESTE APRES ATTENTE_ARRET, LE PREMIER
    ITEM  : DIALOGS.ITEM_NUM;                                --| EST NOMME : OK IMPOSE LA FIN DE CEUX QUI RESTENT,
    DLG             : DIALOGS.DIALOG;                        --| ANNULER RENONCE A ETEINDRE
  begin
    for I in GLOBALES.PROGRAMMES'RANGE loop
      if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
        RESTANT := I;
      end if;
    end loop;
    if RESTANT = 0 then
      ARRET_EN_ATTENTE := FALSE;
      CLEANUP_CMDS.TRAITE_CMD_ETEINDRE;
    elsif CALENDAR.CLOCK - DEBUT_ATTENTE > ATTENTE_ARRET then
      DIALOGS.PARAM_TEXT( GLOBALES.PROGRAMMES( RESTANT ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( RESTANT ).NOM.LEN ) )
                          & " ne s'est pas termin" & E_AIGU & ". OK : forcer sa fin. Annuler : ne pas " & E_AIGU & "teindre." );
      SET_PORT( GET_W_MGR_PORT );
      DLG := DIALOGS.GET_NEW_DIALOG( -2 );
      DIALOGS.DRAW_DIALOG( DLG );
      PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
      ITEM := DIALOGS.MODAL_DIALOG( DLG );
      DIALOGS.DISPOSE_DIALOG( DLG );
      for I in GLOBALES.PROGRAMMES'RANGE loop
        if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
          if DIALOGS."="( ITEM, DIALOGS.OK ) then
            GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.FIN_FORCEE := TRUE;
          else
            GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.ARRET_DEMANDE := FALSE;
          end if;
        end if;
      end loop;
      ARRET_EN_ATTENTE := DIALOGS."="( ITEM, DIALOGS.OK );
      DEBUT_ATTENTE    := CALENDAR.CLOCK;
    end if;
  end VERIFIE_ARRET;


```

`src/finder/finder_code.adb`, ligne 2088 après le lot 5a. **Ancre :** `RELEVE_PROGRAMMES_TERMINES;`

Bloc à remplacer :
```ada
      RELEVE_PROGRAMMES_TERMINES;                            --| LES PROGRAMMES FINIS (LOT 5A)
```
Bloc à insérer :
```ada
      RELEVE_PROGRAMMES_TERMINES;                            --| LES PROGRAMMES FINIS (LOT 5A)
      if ARRET_EN_ATTENTE then                               --| ETEINDRE, EN ATTENTE DE LEUR FIN (LOT 5B)
        VERIFIE_ARRET;
      end if;
```

`src/finder/finder_code-cleanup_cmds.adb`, lignes 227–238 après le lot 5a. **Ancre :** `for I in GLOBALES.PROGRAMMES'RANGE loop`

Bloc à remplacer :
```ada
  for I in GLOBALES.PROGRAMMES'RANGE loop                    --| LOT 5A : PAS D'ARRET TANT QU'UN PROGRAMME TOURNE
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then       --| (LE LOT 5B LEUR DEMANDERA DE SE TERMINER)
      DIALOGS.PARAM_TEXT( "Quittez d'abord " & GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) )
                          & " avant d'" & E_AIGU & "teindre." );
      declare
        INUTILE     : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
      return;
    end if;
  end loop;
```
Bloc à insérer :
```ada
  for I in GLOBALES.PROGRAMMES'RANGE loop                    --| LOT 5B : DES PROGRAMMES TOURNENT ENCORE : LEUR
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then       --| FIN LEUR EST DEMANDEE (STOP_EVENT) ; LE BUREAU
      GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.ARRET_DEMANDE := TRUE;  --| ATTEND QU'ILS AIENT FINI (VERIFIE_ARRET) ET
      ARRET_EN_ATTENTE := TRUE;                              --| ETEINDRA ALORS
    end if;
  end loop;
  if ARRET_EN_ATTENTE then
    DEBUT_ATTENTE := CALENDAR.CLOCK;
    return;
  end if;
```


## 5b.6 Horloge et Bonjour

Les deux applications ont leur barre : Fichier, Quitter, avec Commande-Q. `MENU_SELECT` et `MENU_KEY` rendent la position du menu dans la barre (3 pour Fichier, après le menu des programmes et la plume). L'Horloge attend par `WAIT_NEXT_EVENT`, un quart de seconde au plus, et se termine sur `STOP_EVENT`.

Bonjour reçoit par `OPEN_EVENT` les documents ouverts pendant qu'il tourne. Il les affiche, ou il les imprime avec `APP_PRINT` : l'impression devient la procédure `IMPRIME`. Il **ignore exprès** `STOP_EVENT`, comme une application écrite avant ce lot : il montre ainsi la fin imposée par le Bureau. Une application ordinaire fait comme l'Horloge.

`src/appli/horloge.adb` (module entier) :

```ada
--        1           2           3           4             5           6           7           8             9           10          11          12
--
--        HORLOGE                       APPLICATION DE DEMONSTRATION DU MULTIPROGRAMME (LOT 5A)
--
--        UNE PETITE FENETRE QUI AFFICHE L'HEURE ET SE REDESSINE CHAQUE SECONDE, MEME EN ARRIERE-PLAN. ELLE NE FAIT
--        QU'APPELER GET_NEXT_EVENT : QUAND ELLE N'A RIEN A TRAITER, CELUI-CI REND LE JETON TOOLBOX AUX AUTRES PROGRAMMES,
--        ATTEND AU PLUS UN TOP ET LUI RAPPORTE UN EVENEMENT NUL. A CHAQUE CHANGEMENT DE SECONDE, ELLE INVALIDE SON CONTENU
--        ET LE TRACE A LA MISE A JOUR SUIVANTE (UNE FENETRE EN ARRIERE-PLAN RECOIT SES MISES A JOUR COMME LES AUTRES).
--        CASE DE FERMETURE : FIN. BARRE DE TITRE : LA DEPLACER. BARRE DES MENUS : LE MENU DES PROGRAMMES.
--
--        LOT 5B : ELLE A SA BARRE DES MENUS (FICHIER : QUITTER, COMMANDE-Q) ; ELLE ATTEND PAR WAIT_NEXT_EVENT, UN QUART
--        DE SECONDE AU PLUS, SANS TENIR LE JETON ; ELLE SE TERMINE SUR LA DEMANDE DE FIN DU BUREAU (STOP_EVENT, ETEINDRE).

with UNCHECKED_CONVERSION;
with CALENDAR, TYPES, MEMORY, KALINDA;
use  TYPES, KALINDA;

                    procedure           HORLOGE                       is

  use DRAW, WINDOWS, EVENTS;

  function TO_WINDOW                              is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                           : constant RECT               := ( TOP_LEFT=> ( H=> 700, V=> 420 ), BOT_RIGHT=> ( H=> 860, V=> 470 ) );
  LIMITE                                : constant RECT               := ( TOP_LEFT=> ( H=> 4, V=> 24 ), BOT_RIGHT=> ( H=> 1020, V=> 764 ) );
  W                                               : WINDOW;
  E                                               : EVENT_RECORD;
  FINI                                            : BOOLEAN           := FALSE;
  AFFICHEE                                        : INTEGER           := -1;  --| LA SECONDE DU DERNIER TRACE
  FICHIER                               : MENUS.MENU;
  MENU_FICHIER                          : constant MENUS.MENU_ID      := 3;  --| APRES LE MENU DES PROGRAMMES ET LA PLUME


  function SECONDE return INTEGER is                         --| LA SECONDE DU JOUR, D'APRES L'HORLOGE DU TOOLBOX
  begin
    return INTEGER( CALENDAR.SECONDS( EVENTS.CLOCK ) - 0.5 ) mod 86_400;
  end SECONDE;


  function DEUX ( N :INTEGER ) return STRING is              --| 7 -> "07"
    I                                             : constant STRING   := INTEGER'IMAGE( 100 + N );
  begin
    return I( I'LAST - 1 .. I'LAST );
  end DEUX;


  procedure COMMANDE ( C :MENUS.COORD ) is                   --| FICHIER, QUITTER
    use MENUS;
  begin
    if C.MI = MENU_FICHIER and C.LI = 1 then
      FINI := TRUE;
    end if;
    HILITE_MENU( 0 );
  end COMMANDE;


  procedure DESSINE is
    S                                             : constant INTEGER  := SECONDE;
  begin
    AFFICHEE := S;
    ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    MOVE_TO( ( H=> 52, V=> 30 ) );
    DRAW_STRING( DEUX( S / 3600 ) & ":" & DEUX( ( S / 60 ) mod 60 ) & ":" & DEUX( S mod 60 ) );
  end DESSINE;


begin
  FICHIER := MENUS.NEW_MENU( MENU_FICHIER, "Fichier" );
  MENUS.APPEND_MENU( FICHIER, "Quitter/Q" );
  MENUS.INSERT_MENU( FICHIER, MENUS.THE_END );
  MENUS.DRAW_MENU_BAR;
  W := NEW_WINDOW( CADRE, "Horloge" );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    WAIT_NEXT_EVENT( EVERY_EVENT, E, 0.25 );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then
        BEGIN_UPDATE( W );
        DESSINE;
        END_UPDATE( W );
      end if;
    when NULL_EVENT =>                                       --| RIEN D'AUTRE A FAIRE : UNE NOUVELLE SECONDE
      if SECONDE /= AFFICHEE then                            --| FERA TRACER L'HEURE A LA MISE A JOUR
        SET_PORT( PORT_OF( W ) );
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
        AFFICHEE := SECONDE;
      end if;
    when MOUSE_DOWN =>
      declare
        F                               : WINDOW;
        LIEU                                      : WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if LIEU = IN_MENU then                               --| SA BARRE (LE MENU DES PROGRAMMES EST TRAITE PAR
          COMMANDE( MENUS.MENU_SELECT( E.WHERE ) );          --| LE SYSTEME)
        elsif F = W then
          if LIEU = IN_CLOSE then
            FINI := TRACK_GO_AWAY( W, E.WHERE );
          elsif LIEU = IN_DRAG then
            DRAG_WINDOW( W, E.WHERE, LIMITE );
          end if;
        end if;
      end;
    when KEY_DOWN =>
      if E.MODIF( ALT ) then                                 --| LA TOUCHE COMMANDE
        COMMANDE( MENUS.MENU_KEY( CHAR'VAL( E.VALUE mod 256 ) ) );
      end if;
    when STOP_EVENT =>                                       --| LE BUREAU DEMANDE LA FIN (ETEINDRE)
      FINI := TRUE;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end HORLOGE;
```

`src/appli/bonjour.adb` (module entier) :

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
--        LOT 5B : SA BARRE DES MENUS (FICHIER : QUITTER, COMMANDE-Q). DES DOCUMENTS DONNES PENDANT QU'IL TOURNE ARRIVENT
--        PAR OPEN_EVENT (IL N'Y A QU'UN EXEMPLAIRE D'UNE APPLICATION) : IL LES LIT, OU LES IMPRIME. LA DEMANDE DE FIN
--        DU BUREAU (STOP_EVENT, ETEINDRE) EST VOLONTAIREMENT IGNOREE : LE BUREAU DOIT ALORS IMPOSER SA FIN, COMME POUR
--        UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).

with UNCHECKED_CONVERSION;
with CALENDAR, TYPES, MEMORY, KALINDA, COMPTEUR;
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
  FICHIER                     : MENUS.MENU;
  MENU_FICHIER                          : constant MENUS.MENU_ID      := 3;  --| APRES LE MENU DES PROGRAMMES ET LA PLUME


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
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre ou Commande-Q : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e." );
    if NB_DOCS = 0 then
      LIGNE( 174, "Aucun document." );
    else
      LIGNE( 174, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 192, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_DOCUMENTS is                                 --| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE                             : APP_MESSAGE       renames MESSAGE_RECU;  --| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC                                 : APP_FILE;          --| MARQUES TRAITES
    F                                   : FILES.FILE_TYPE;
    C                                   : CHARACTER;
  begin
    DOC_LONGUEUR := 0;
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


  procedure COMMANDE ( C :MENUS.COORD ) is                   --| FICHIER, QUITTER : FIN NORMALE
    use MENUS;
  begin
    if C.MI = MENU_FICHIER and C.LI = 1 then
      FINI := TRUE;
    end if;
    HILITE_MENU( 0 );
  end COMMANDE;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE                          is array ( 1 .. 3 ) of NATURAL;
    T                                   : TABLE                       := ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;                     --| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


  procedure IMPRIME is                                       --| IMPRIMER : MONTRER DEUX SECONDES CE QUI SERAIT
    WI                        : WINDOW;                      --| IMPRIME ; LA
  begin
    WI := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );  --| BOUCLE D'EVENEMENTS LAISSE TOURNER LES AUTRES
    SET_PORT( PORT_OF( WI ) );                               --| PROGRAMMES PENDANT L'ATTENTE (LOT 5A ; UN delay
    declare                                                  --| GARDERAIT LE JETON TOOLBOX)
      FIN                     : constant CALENDAR.TIME      := CALENDAR."+"( EVENTS.TICK_COUNT, 2.0 );
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, E );
        if E.WHAT = UPDATE_EVENT and then TO_WINDOW( E.MESSAGE ) = WI then
          BEGIN_UPDATE( WI );
          LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                     & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
          LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
          END_UPDATE( WI );
        end if;
        exit when CALENDAR.">="( EVENTS.TICK_COUNT, FIN );
      end loop;
    end;
    DISPOSE_WINDOW( WI );
  end IMPRIME;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  LIS_DOCUMENTS;
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then           --| IMPRIMER, PUIS FINIR
    IMPRIME;
    return;
  end if;
  FICHIER := MENUS.NEW_MENU( MENU_FICHIER, "Fichier" );
  MENUS.APPEND_MENU( FICHIER, "Quitter/Q" );
  MENUS.INSERT_MENU( FICHIER, MENUS.THE_END );
  MENUS.DRAW_MENU_BAR;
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
        if LIEU = IN_MENU then                               --| SA BARRE (LE MENU DES PROGRAMMES EST TRAITE PAR
          COMMANDE( MENUS.MENU_SELECT( E.WHERE ) );          --| LE SYSTEME)
        elsif F = W then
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
      if E.MODIF( ALT ) then                                 --| LA TOUCHE COMMANDE
        COMMANDE( MENUS.MENU_KEY( CHAR'VAL( E.VALUE mod 256 ) ) );
      elsif E.VALUE mod 256 = CHARACTER'POS( 'e' ) or E.VALUE mod 256 = CHARACTER'POS( 'E' ) then
        EXCEPTION_VOLONTAIRE( E.VALUE );
      end if;
    when OPEN_EVENT =>                                       --| DES DOCUMENTS ARRIVENT (LOT 5B)
      LIS_DOCUMENTS;
      if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then
        IMPRIME;
      end if;
      SET_PORT( PORT_OF( W ) );
      INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    when others =>                                           --| STOP_EVENT COMPRIS (VOIR L'EN-TETE)
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end BONJOUR;
```

## Essais

| Essai | Résultat |
|---|---|
| les 30 scénarios, dont le nouveau `barres` | vivants, sans exception du système (seulement les arrêts voulus de Bonjour sur la touche E) ; `arret` et `barres` : code 0 |
| `barres` | barres de l'Horloge et de Bonjour ; Fichier, Quitter ; l'Horloge avance derrière Bonjour (`WAIT_NEXT_EVENT`) ; Lettre ouverte pendant que Bonjour tourne : il la reçoit ; une copie de l'Horloge ramène l'Horloge ; Éteindre : l'Horloge finit, la fin de Bonjour est forcée après l'alerte, puis arrêt |
| `multiprogramme`, `application`, `liasse`, `menus` | inchangés (la barre de Bonjour remplace celle du Bureau quand il est devant) |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec |
| cibles | X11, framebuffer, IDE, Bonjour et Horloge construits |

## Ce qui reste

- Une application ne peut pas encore **refuser** l'arrêt : sur le Macintosh, un « Annuler » dans son dialogue « Enregistrer ? » annulait Éteindre. Ici, le Bureau le propose seulement au bout de cinq secondes.
- La plume (« Au sujet de KALINDA... ») ne fait rien depuis une application : il n'y a pas d'accessoires de bureau.
- Dupliquer a posé « Copie de Horloge » à la place d'Orphelin, par-dessus son icône. Ce placement est à revoir.
- Les icônes de Bonjour et de l'Horloge sont à redessiner.
