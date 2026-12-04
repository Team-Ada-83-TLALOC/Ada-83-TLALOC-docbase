# KALINDA — Lot 3b : second lecteur, copie entre volumes, éjection

Base : lot 3a appliqué. Patch : `KALINDA_LOT_3B.patch`, 10 fichiers (+318 / −145 lignes).

Les numéros de ligne se rapportent à l'état après le lot 3a. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- LF : `floppy_drvr.ads`, `floppy_drvr.adb`, `kalinda-files-impl-sync.adb` ;
- CRLF : les autres ;
- ISO-8859-1 : `kalinda-files-impl.adb`.

## Objet

Le Mac Plus a deux lecteurs de disquette, le lecteur interne et un lecteur externe. KALINDA en a maintenant deux aussi : `FLOPPY_A` et `FLOPPY_B`. À l'invite, « I NOM » met le disque NOM dans le premier lecteur libre.

Avec deux volumes, on peut éprouver :
- la **copie par tirage d'un volume à l'autre**, avec le module `COPIE_FICHIERS` du lot 3a ;
- l'**éjection** : le volume reste sur le bureau, son icône grisée, et on peut le réinsérer ;
- le **volume jeté à la Corbeille** : il est éjecté et démonté, et son icône disparaît.

Ta décision sur les parties ressources est notée dans l'état des lieux. Elles restent des fichiers à part, préfixés par `#`, à la manière des fichiers « point » de Linux, pour pouvoir côtoyer un jour un système de fichiers Linux.

| Domaine | Avant | Après |
|---|---|---|
| Lecteurs de disquette | un seul (`FLOPPY_A`) | deux ; l'événement disque porte le numéro du lecteur, comme sur le Macintosh |
| Invite « DISK (I(nsert) nom > » | `GET_LINE` bloquant : un lecteur libre empêchait l'arrêt du système | interrogation sans attente (`poll`) ; l'arrêt se fait même avec un lecteur libre |
| Tirer un élément vers un autre volume | sans effet | copie (l'original reste), dans la racine ou dans le dossier visé, fenêtre d'arrivée tenue à jour |
| Eject (menu Cleanup, ⌘E) | ne faisait rien | ferme les fenêtres du volume, l'éjecte, icône grisée |
| Réinsérer un volume éjecté | le volume était rendu hors ligne (arbres fermés, cartographie rendue) | remis en ligne, icône normale |
| Volume tiré sur la Corbeille | sans effet | éjecté et démonté, icône retirée |

![Survol du disque B, copie dans B, A éjecté puis réinséré](KALINDA_LOT_3B_volumes.png)

## Trois défauts rencontrés en route

1. **`RESOURCES.OPEN_RES_FILE`** lisait sur le disque la cartographie entière, y compris son champ `R_FILE` : le fichier de la création, pas le fichier ouvert. Sur une copie du volume, ou après un remontage, `CLOSE_RES_FILE` ne retrouvait plus la cartographie et levait `CONSTRAINT_ERROR`. C'est la fermeture du fichier `Desktop` avant éjection qui l'a révélé.
2. **`FILES`** :
   - `UNMOUNT` laissait dans la liste des volumes un volume déjà hors ligne ;
   - `OFFLINE`, appelé deux fois, libérait deux fois la cartographie ;
   - `MOUNT` d'un volume connu mais éjecté le rendait tel quel, arbres fermés.
3. **`POST_MOUNT`** :
   - il retrouvait l'icône d'un volume remonté par son rang dans la liste des volumes, ce qui était faux dès qu'un volume avait été démonté ;
   - il testait un indicateur hors ligne (celui de `GET_VOL_INFO`) que rien ne met ;
   - au remontage, il rouvrait les fichiers `System` et `Finder`, absents des disquettes.

---

## 3b.1 Pilote disquette (`src/hide/floppy_drvr.ads`, `src/x86_64_linux/floppy_drvr.adb`)

**Spécification** : la commande d'éjection (code 7, celui d'Inside Macintosh) et le second lecteur.

`src/hide/floppy_drvr.ads`, ligne 11 après le lot 3a. **Ancre :** `CMD_FORMAT : constant := 16#4D#;`

Bloc à remplacer :
```ada
  CMD_FORMAT                            : constant          := 16#4D#;  --| COMMANDE FORMATTAGE
```
Bloc à insérer :
```ada
  CMD_FORMAT                            : constant          := 16#4D#;  --| COMMANDE FORMATTAGE
  CMD_EJECT                             : constant          := 7;  --| COMMANDE D'EJECTION (csCode 7 D'INSIDE MACINTOSH)
```

`src/hide/floppy_drvr.ads`, ligne 17 après le lot 3a. **Ancre :** `FLOPPY_A : DEVICES.PERIPHERAL;`

Bloc à remplacer :
```ada
  FLOPPY_A                              : DEVICES.PERIPHERAL;  --| LECTEUR FLOPPY
```
Bloc à insérer :
```ada
  FLOPPY_A                              : DEVICES.PERIPHERAL;  --| LECTEUR INTERNE
  FLOPPY_B                              : DEVICES.PERIPHERAL;  --| LECTEUR EXTERNE (LE MAC PLUS EN A DEUX)
```

**État par lecteur.** Un fichier Linux et un indicateur d'insertion par lecteur. `NUMERO` donne le lecteur d'un périphérique. Le type `POLLFD` sert à interroger l'entrée standard.

`src/x86_64_linux/floppy_drvr.adb`, lignes 13–16 après le lot 3a. **Ancre :** `FDISK_A : BLOC_IO.FILE_TYPE;`

Bloc à remplacer :
```ada
  FDISK_A                     : BLOC_IO.FILE_TYPE;
  FLOPPY_CAPACITY             : constant POSITIVE_COUNT     := 100 * 1024 * 1024 / 512;

  DISK_INSERTED               : BOOLEAN := FALSE;
```
Bloc à insérer :
```ada
  type LECTEUR                is range 1 .. 2;               --| 1 : FLOPPY_A, 2 : FLOPPY_B
  FDISK                       : array( LECTEUR ) of BLOC_IO.FILE_TYPE;  --| LE FICHIER LINUX DU DISQUE INSERE DANS CHAQUE LECTEUR
  FLOPPY_CAPACITY             : constant POSITIVE_COUNT     := 100 * 1024 * 1024 / 512;

  DISK_INSERTED               : array( LECTEUR ) of BOOLEAN := ( others=> FALSE );

  type POLLFD                 is record                      --| INTERROGATION SANS ATTENTE DE L'ENTREE STANDARD (poll DE
                                          FD                : INTEGER;  --| LINUX) : L'INVITE NE BLOQUE PLUS LA TACHE DANS GET_LINE, QUI
                                          ATTENDUS          : SHORT_INTEGER;  --| EMPECHAIT L'ARRET DU SYSTEME TANT QU'UN LECTEUR ETAIT LIBRE
                                          RENDUS  : SHORT_INTEGER;
                                        end record;
  for POLLFD use record
    FD              at 0 range 0 .. 31;
    ATTENDUS        at 4 range 0 .. 15;
    RENDUS          at 6 range 0 .. 15;
  end record;

  function NUMERO ( P :PERIPHERAL ) return LECTEUR is        --| LE LECTEUR D'UN PERIPHERIQUE
  begin
    if P = FLOPPY_B then return 2; end if;
    return 1;
  end NUMERO;
```

**`ENTREE_PRETE`** appelle `poll` sans attendre, par un `pragma INTERFACE( C, POLL )` en Ada 83. Il ne vaut que pour Linux, comme le répertoire `x86_64_linux` qui le porte.

`src/x86_64_linux/floppy_drvr.adb`, ligne 18 après le lot 3a. **Ancre :** `task DETECTE_INSERTION_EJECTION;`

Bloc à remplacer :
```ada
  task DETECTE_INSERTION_EJECTION;
```
Bloc à insérer :
```ada
  function POLL ( FDS :ADDRESS; NFDS :LONG_INTEGER; TIMEOUT :INTEGER ) return INTEGER;
  pragma INTERFACE( C, POLL );

  function ENTREE_PRETE return BOOLEAN is                    --| UNE LIGNE (OU LA FIN) ATTEND SUR L'ENTREE STANDARD
    P               : POLLFD  := ( FD => 0, ATTENDUS => 1, RENDUS => 0 );  --| POLLIN
  begin
    return POLL( P'ADDRESS, 1, 0 ) > 0;
  end ENTREE_PRETE;

  task DETECTE_INSERTION_EJECTION;
```

**La tâche d'insertion.**
- **Invite :** elle l'affiche tant qu'un lecteur est libre.
- **Lecture :** elle ne lit une ligne que si une ligne attend, et s'arrête si l'entrée est fermée.
- **Insertion :** elle met le disque dans le premier lecteur libre et poste `DISK_EVENT` avec le numéro du lecteur.

`src/x86_64_linux/floppy_drvr.adb`, lignes 23–41 après le lot 3a. **Ancre :** `DETECTE_INSERTION_EJECTION … I_DEB, I_FIN : NATURAL;`

Bloc à remplacer :
```ada
    I_DEB, I_FIN    : NATURAL;
  begin
    loop
      if not DISK_INSERTED then
        PUT( "DISK (I(nsert) nom > " ) ; GET_LINE( COMMANDE, L_LUE );
        if COMMANDE( 1 ) = 'i' or COMMANDE( 1 ) = 'I' then
          I_DEB := 2;     while COMMANDE( I_DEB ) = ' ' loop I_DEB := I_DEB + 1; end loop;
          I_FIN := I_DEB; while I_FIN < L_LUE and then COMMANDE( I_FIN ) /= ' ' loop I_FIN := I_FIN + 1; end loop;
          begin
            BLOC_IO.OPEN( FDISK_A, INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
          exception
            when BLOC_IO.NAME_ERROR =>
              BLOC_IO.CREATE( FDISK_A, INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
              BLOC_IO.WRITE( FDISK_A, (others=>16#FF#), FLOPPY_CAPACITY );  --| ALLONGER LE FICHIER A SA TAILLE
          end;
          DISK_INSERTED := TRUE;
          EVENTS.POST_EVENT( DISK_EVENT, 0, null );
        end if;
      end if;
```
Bloc à insérer :
```ada
    I_DEB, I_FIN    : NATURAL;
    INVITE          : BOOLEAN := FALSE;                      --| L'INVITE EST AFFICHEE
    FIN_ENTREE      : BOOLEAN := FALSE;                      --| L'ENTREE STANDARD EST FERMEE : PLUS D'INSERTION
  begin
    loop
      if ( not DISK_INSERTED( 1 ) or not DISK_INSERTED( 2 ) ) and not FIN_ENTREE then  --| UN LECTEUR AU MOINS EST LIBRE : "I NOM" INSERE LE FICHIER
        if not INVITE then                                   --| NOM DANS LE PREMIER LECTEUR LIBRE ; L'EVENEMENT DISQUE PORTE
          PUT( "DISK (I(nsert) nom > " );                    --| LE NUMERO DU LECTEUR, COMME SUR LE MACINTOSH
          INVITE := TRUE;
        end if;
        if ENTREE_PRETE then                                 --| LIRE SEULEMENT SI UNE LIGNE ATTEND
          INVITE := FALSE;
          begin
            GET_LINE( COMMANDE, L_LUE );
          exception
            when TEXT_IO.END_ERROR => FIN_ENTREE := TRUE; L_LUE := 0;
          end;
          if L_LUE > 1 and then ( COMMANDE( 1 ) = 'i' or COMMANDE( 1 ) = 'I' ) then
            I_DEB := 2;     while I_DEB < L_LUE and then COMMANDE( I_DEB ) = ' ' loop I_DEB := I_DEB + 1; end loop;
            I_FIN := I_DEB; while I_FIN < L_LUE and then COMMANDE( I_FIN ) /= ' ' loop I_FIN := I_FIN + 1; end loop;
            declare
              D     : LECTEUR := 1;
            begin
              if DISK_INSERTED( 1 ) then D := 2; end if;
              begin
                BLOC_IO.OPEN( FDISK( D ), INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
              exception
                when BLOC_IO.NAME_ERROR =>
                  BLOC_IO.CREATE( FDISK( D ), INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
                  BLOC_IO.WRITE( FDISK( D ), (others=>16#FF#), FLOPPY_CAPACITY );  --| ALLONGER LE FICHIER A SA TAILLE
              end;
              DISK_INSERTED( D ) := TRUE;
              EVENTS.POST_EVENT( DISK_EVENT, LONG( D ), null );
            end;
          end if;
        end if;
      end if;
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 43 après le lot 3a. **Ancre :** `DETECTE_INSERTION_EJECTION … delay( 1.0 );`

Bloc à remplacer :
```ada
      delay( 1.0 );
```
Bloc à insérer :
```ada
      delay( 0.2 );                                          --| ATTENTE COURTE : L'ENTREE EST INTERROGEE SANS BLOQUER
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 45 après le lot 3a. **Ancre :** `DETECTE_INSERTION_EJECTION … BLOC_IO.CLOSE( FDISK_A );`

Bloc à remplacer :
```ada
    BLOC_IO.CLOSE( FDISK_A );
```
Bloc à insérer :
```ada
    for D in LECTEUR loop
      if BLOC_IO.IS_OPEN( FDISK( D ) ) then BLOC_IO.CLOSE( FDISK( D ) ); end if;
    end loop;
```

**Ouverture et fermeture** : un périphérique par lecteur.

`src/x86_64_linux/floppy_drvr.adb`, lignes 56–57 après le lot 3a. **Ancre :** `FLOPPY_OPEN … FLOPPY_A := NEW_PERIPHERAL( PIL );`

Bloc à remplacer :
```ada
  FLOPPY_A := NEW_PERIPHERAL( PIL );                         --| ALLOUER UN PERIPHERIQUE LECTEUR FLOPPY_A POUR LE PILOTE
  SET_NAME( FLOPPY_A, "FLOPPY_A" );                          --| LE NOMMER
```
Bloc à insérer :
```ada
  FLOPPY_A := NEW_PERIPHERAL( PIL );                         --| UN PERIPHERIQUE PAR LECTEUR POUR LE MEME PILOTE
  SET_NAME( FLOPPY_A, "FLOPPY_A" );
  FLOPPY_B := NEW_PERIPHERAL( PIL );
  SET_NAME( FLOPPY_B, "FLOPPY_B" );
```

`src/x86_64_linux/floppy_drvr.adb`, lignes 72–76 après le lot 3a. **Ancre :** `FLOPPY_CLOSE … BLOC_IO.CLOSE( FDISK_A );`

Bloc à remplacer :
```ada
  begin
    BLOC_IO.CLOSE( FDISK_A );
  exception
    when NAME_ERROR => null;
  end;
```
Bloc à insérer :
```ada
  for D in LECTEUR loop
    if BLOC_IO.IS_OPEN( FDISK( D ) ) then BLOC_IO.CLOSE( FDISK( D ) ); end if;
  end loop;
```

**`FLOPPY_CONTROL`** : l'éjection ferme le fichier du disque et libère le lecteur ; l'invite revient.

`src/x86_64_linux/floppy_drvr.adb`, ligne 99 après le lot 3a. **Ancre :** `FLOPPY_CONTROL … null;`

Bloc à remplacer :
```ada
  null;
```
Bloc à insérer :
```ada
  if CMD = CMD_EJECT then                                    --| EJECTION : LE FICHIER DU DISQUE EST FERME ET LE LECTEUR
    declare                                                  --| LIBERE ; L'INVITE "DISK (I(nsert) nom >" REVIENT
      D   : constant LECTEUR  := NUMERO( P );
    begin
      if DISK_INSERTED( D ) then
        BLOC_IO.CLOSE( FDISK( D ) );
        DISK_INSERTED( D ) := FALSE;
      end if;
    end;
  end if;
```

**Lectures et écritures** : dans le lecteur du périphérique.

`src/x86_64_linux/floppy_drvr.adb`, ligne 120 après le lot 3a. **Ancre :** `FLOPPY_READ … BLOC_IO.READ( FDISK_A, BLK_DST, POSITION );`

Bloc à remplacer :
```ada
      BLOC_IO.READ( FDISK_A, BLK_DST, POSITION );
```
Bloc à insérer :
```ada
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_DST, POSITION );
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 133 après le lot 3a. **Ancre :** `FLOPPY_READ … BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );`

Bloc à remplacer :
```ada
      BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );         --| LIRE LE BLOC DISQUE AU TAMPON
```
Bloc à insérer :
```ada
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );  --| LIRE LE BLOC DISQUE AU TAMPON
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 157 après le lot 3a. **Ancre :** `FLOPPY_WRITE … BLOC_IO.WRITE( FDISK_A, BLK_SRC, POSITION );`

Bloc à remplacer :
```ada
      BLOC_IO.WRITE( FDISK_A, BLK_SRC, POSITION );           --| ECRIRE LE BLOC DISQUE AU FICHIER
```
Bloc à insérer :
```ada
      BLOC_IO.WRITE( FDISK( NUMERO( P ) ), BLK_SRC, POSITION );  --| ECRIRE LE BLOC DISQUE AU FICHIER
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 170 après le lot 3a. **Ancre :** `FLOPPY_WRITE … BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );`

Bloc à remplacer :
```ada
      BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );         --| LIRE LE BLOC DISQUE AU TAMPON
```
Bloc à insérer :
```ada
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );  --| LIRE LE BLOC DISQUE AU TAMPON
```

`src/x86_64_linux/floppy_drvr.adb`, ligne 172 après le lot 3a. **Ancre :** `FLOPPY_WRITE … BLOC_IO.WRITE( FDISK_A, BLK_TAMPON, POSITION );`

Bloc à remplacer :
```ada
      BLOC_IO.WRITE( FDISK_A, BLK_TAMPON, POSITION );        --| ECRIRE LE BLOC DISQUE AU FICHIER
```
Bloc à insérer :
```ada
      BLOC_IO.WRITE( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );  --| ECRIRE LE BLOC DISQUE AU FICHIER
```


## 3b.2 `FILES` : éjection, démontage, remise en ligne

**`SYNC_UNMOUNT`** : le volume quitte toujours la liste des volumes ; la mise hors ligne ne se fait que s'il est en ligne.

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 189–201 après le lot 3a. **Ancre :** `SYNC_UNMOUNT … if not VCB(VOL).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then`

Bloc à remplacer :
```ada
  if not VCB(VOL).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then
    declare
      PREC          : VOLUME;
    begin
      FINDVOL ( VOL, PREC );
      if PREC /= NO_VOLUME then
        VCB( PREC ).NEXT := VCB( VOL ).NEXT;
      else
        LISTE_DES_VOLUMES := VCB( VOL ).NEXT;
      end if;
    end;
    OFFLINEBODY( VOL );
  end if;
```
Bloc à insérer :
```ada
  declare                                                    --| LE VOLUME QUITTE TOUJOURS LA LISTE DES VOLUMES (HORS LIGNE,
    PREC  : VOLUME;                                          --| IL Y RESTAIT : UN VOLUME EJECTE PUIS DEMONTE ETAIT ENCORE
  begin                                                      --| TROUVE PAR VOLNAMED ET MOUNT)
    FINDVOL ( VOL, PREC );
    if PREC /= NO_VOLUME then
      VCB( PREC ).NEXT := VCB( VOL ).NEXT;
    else
      LISTE_DES_VOLUMES := VCB( VOL ).NEXT;
    end if;
  end;
  if not VCB(VOL).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then    --| LA MISE HORS LIGNE N'EST FAITE QU'UNE FOIS
    OFFLINEBODY( VOL );
  end if;
```

**`SYNC_OFFLINE`** ne s'exécute qu'une fois ; **`SYNC_EJECT`** demande l'éjection au pilote (`CONTROL_DRIVER`, code 7, comme `Eject`).

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 213 après le lot 3a. **Ancre :** `SYNC_OFFLINE … OFFLINEBODY( VOL );`

Bloc à remplacer :
```ada
  OFFLINEBODY( VOL );
```
Bloc à insérer :
```ada
  if not VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then  --| UNE SEULE FOIS : LES ARBRES SONT FERMES ET LA CARTOGRAPHIE
    OFFLINEBODY( VOL );                                      --| RENDUE (DEUX FOIS, C'ETAIT UNE DOUBLE LIBERATION)
  end if;
```

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 224 après le lot 3a. **Ancre :** `SYNC_EJECT … --| COMMANDES D EJECTION A METTRE DEPEND DU MATERIEL`

Bloc à remplacer :
```ada
--|       COMMANDES D EJECTION A METTRE DEPEND DU MATERIEL
```
Bloc à insérer :
```ada
  DEVICES.CONTROL_DRIVER( VCB( VOL ).PERIPH, 7, NULL_ADDRESS );  --| EJECTER PAR LE PILOTE (csCode 7, COMME Eject D'INSIDE
                                                             --| MACINTOSH) : LE LECTEUR EST LIBERE
```

**`MOUNT`** reconnaît un volume déjà connu à sa date de création et à son nom. S'il est hors ligne, `REMET_EN_LIGNE` :
- prend le nouveau périphérique, car le disque peut revenir dans l'autre lecteur ;
- repart d'un cache neuf, puisque ses pages étaient repérées par des FCB que d'autres fichiers ont pu reprendre ;
- relit la cartographie et rouvre les deux arbres.

`src/impl_sys/kalinda-files-impl.adb`, ligne 890 après le lot 3a. **Ancre :** `MOUNT … VOL : VOLUME;`

Bloc à remplacer :
```ada
  VOL               : VOLUME;
```
Bloc à insérer :
```ada
  VOL               : VOLUME;

  procedure REMET_EN_LIGNE ( V :VOLUME ) is                  --| UN VOLUME EJECTE (HORS LIGNE) EST REINSERE, PEUT-ETRE DANS
    subtype BMAP is BLOKMAP( 1 .. VCB( V ).DSK_INFO.INFO.NBOFALB );  --| L'AUTRE LECTEUR : RELIRE SA CARTOGRAPHIE, ROUVRIR SES ARBRES,
    function MAP_INPUT is new DEVICES.INPUT( BMAP );         --| REPARTIR D'UN CACHE NEUF (SES PAGES SONT REPEREES PAR DES
  begin                                                      --| FCB QUE D'AUTRES FICHIERS ONT PU REPRENDRE)
    VCB( V ).PERIPH                 := PER;
    VCB( V ).HVOL.all.all.E.PERIPH  := PER;
    CACHES.DESTROY( VCB( V ).HVOL.all.all.E.CACHE );
    VCB( V ).HVOL.all.all.E.CACHE   := CACHES.NEWCACHE( V );
    VCB( V ).HVOL.all.all.E.AMAP    := MEMORY.NEW_PTR( BMAP'SIZE );
    declare
      MAP : BMAP;   for MAP use at VCB( V ).HVOL.all.all.E.AMAP;
    begin
      MAP := MAP_INPUT( PER, 4 );
    end;
    CATTREES.BTOPEN( VCB( V ).DSK_INFO.CATTREE, V );
    XTTREES.BTOPEN ( VCB( V ).DSK_INFO.XTTREE, V );
    VCB( V ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) := FALSE;
  end REMET_EN_LIGNE;
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 903 après le lot 3a. **Ancre :** `MOUNT … return V_PARCOURS;`

Bloc à remplacer :
```ada
        return V_PARCOURS;                                   --| RETOURNER LE VOLUME TROUVE
```
Bloc à insérer :
```ada
        if VCB( V_PARCOURS ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then  --| VOLUME EJECTE QUE L'ON REINSERE : IL ETAIT RENDU TEL QUEL,
          REMET_EN_LIGNE( V_PARCOURS );                      --| ARBRES FERMES ET CARTOGRAPHIE RENDUE
        end if;
        return V_PARCOURS;                                   --| RETOURNER LE VOLUME TROUVE
```


## 3b.3 `RESOURCES` : la cartographie désigne son fichier

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2030 après le lot 3a. **Ancre :** `OPEN_RES_FILE … end LECTURE_CARTO;`

Bloc à remplacer :
```ada
      end LECTURE_CARTO;
```
Bloc à insérer :
```ada
      end LECTURE_CARTO;
      HMAP.all.all.E.R_FILE := FILE;                         --| LE FICHIER OUVERT (LE CHAMP LU SUR LE DISQUE EST CELUI DE LA
                                                             --| CREATION : SUR UNE COPIE DU VOLUME OU APRES UN REMONTAGE, IL
                                                             --| DESIGNAIT UN AUTRE FICHIER, ET CLOSE_RES_FILE NE TROUVAIT PAS
                                                             --| LA CARTOGRAPHIE)
```


## 3b.4 Finder : montage, remontage, fichier Desktop

**Déclarations** :
- `DESKTOPS` garde le fichier `Desktop` ouvert sur chaque volume, pour le fermer avant l'éjection ;
- `EXEC_FERMETURE` est déclarée avant les sous-unités, pour que `MOVES` puisse fermer les fenêtres d'un volume.

`src/finder/finder_code.adb`, ligne 450 après le lot 3a. **Ancre :** `BOOT_VOL : VOLUME := NO_VOLUME;`

Bloc à remplacer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
```
Bloc à insérer :
```ada
  BOOT_VOL                              : VOLUME                      := NO_VOLUME;
  DESKTOPS                              : array( VOLUME ) of FILES.FILE_TYPE;  --| FICHIER RESSOURCES "Desktop" OUVERT SUR CHAQUE VOLUME MONTE
                                                             --| (A FERMER AVANT D'EJECTER LE VOLUME)

  procedure EXEC_FERMETURE    ( F :in out WINDOW; DIRECT :BOOLEAN;  --| DECLAREE ICI POUR MOVES (EJECTION : FERMER LES FENETRES
                                          INIT_LOC :POINT := (0,0) );  --| DU VOLUME)
```

**`POST_MOUNT`** : un volume éjecté puis réinséré est retrouvé par son nom, parmi les icônes grisées. Son icône reprend son aspect ; sinon, une icône est ajoutée comme avant. Le fichier `Desktop` est ouvert dans les deux cas et noté dans `DESKTOPS`. L'élément sélectionné est celui du volume monté.

`src/finder/finder_code.adb`, ligne 466 après le lot 3a. **Ancre :** `POST_MOUNT … ELT_IDX : FELT_IDX := DESKTOP_LIST.all.all.T'LAST;`

Bloc à remplacer :
```ada
  ELT_IDX                     : FELT_IDX                    := DESKTOP_LIST.all.all.T'LAST;
```
Bloc à insérer :
```ada
  ELT_IDX                     : FELT_IDX                    := DESKTOP_LIST.all.all.T'LAST;
  REMONTE           : BOOLEAN                     := FALSE;  --| VOLUME EJECTE QUE L'ON REINSERE (SON ICONE EST GRISEE)
```

`src/finder/finder_code.adb`, lignes 469–541 après le lot 3a (73 lignes, voir le patch). **Ancre :** `POST_MOUNT … FIND_IDX:`

Bloc à insérer à la place :
```ada
  if NEXT_VOL( FIRST_VOLUME ) = NO_VOLUME then BOOT_VOL := VOL; end if;  --| UN SEUL VOLUME, CELUI DE BOOT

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

  if REMONTE then
    DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.FLAGS( IS_OFF_LINE ) := FALSE;  --| L'ICONE REPREND SON ASPECT (C'ETAIT ON_LINE DE TOUTE LA LISTE,
  else                                                       --| ET LA REOUVERTURE DES FICHIERS System ET Finder)
    NEW_MOUNT_PLACE_ICON:
    declare
      NEW_SIZE      : NATURAL := FLISTS.GET_HANDLE_SIZE( DESKTOP_LIST ) + 1;  --| LA LISTE BUREAU VA AUGMENTER D'UNE UNITE
    begin
      FLISTS.SET_HANDLE_SIZE( DESKTOP_LIST, NEW_SIZE );      --| AJOUTER UNE PLACE DANS LA LISTE BUREAU POUR LE NOUVEL ELEMENT
      declare
        T : FLISTS.TABLE_ELEMENTS       renames DESKTOP_LIST.all.all.T;  --| ACCEDER A LA TABLE DES ELEMENTS DE LISTE
        FLE         : FLIST_ELT                   renames T( T'LAST );  --| LE DERNIER EST CELUI AJOUTE
      begin
        NAME_OF_VOL( VOL, FLE.NAME );                        --| RECOPIER LE NOM DU VOLUME MONTE DANS L'ELEMENT
        GET_F_INFO( ":", ROOT_FOLDER( VOL ), FLE.INFO );     --| ALLER CHERCHER L'INFORMATION DU DOSSIER RACINE
        FLE.INFO.WIN := NO_WINDOW;                           --| PAS DE FENETRE OUVERTE INITIALEMENT
        FLE.INFO.ICON_LOCUS := NEW_LOC_IN_LIST( DESKTOP_LIST, FELT_IDX( NEW_SIZE ),  --| CHOISIR UN NOUVEL EMPLACEMENT POUR L'ICONE
                                                GET_W_MGR_PORT.all.all.O.PORT_RECT );
        ELT_IDX := T'LAST;
      end;
    end NEW_MOUNT_PLACE_ICON;
  end if;
  RGNELT := LISTS.BOUNDARY( (DESKTOP_LIST, ELT_IDX) );       --| LA REGION DE L'ICONE, POUR L'INVALIDATION DE MISE A JOUR
  OFFSET_RGN( RGNELT, DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.ICON_LOCUS );

  OPEN_DESKTOP:                                              --| LE FICHIER RESSOURCES Desktop DU VOLUME, NOTE DANS DESKTOPS
  declare                                                    --| POUR ETRE FERME A L'EJECTION ; IL EST REOUVERT AU REMONTAGE
    RF              : FILES.FILE_TYPE;
  begin
    begin
      RESOURCES.OPEN_RES_FILE( RF, DESKTOP_STR, ROOT_FOLDER( VOL ) );
    exception
      when IO_EXCEPTIONS.NAME_ERROR =>                       --| LE FICHIER N'EXISTE PAS : LE CREER, INVISIBLE
        RESOURCES.CREATE_RES_FILE( DESKTOP_STR, ROOT_FOLDER( VOL ) );
        declare
          FI        : FINFO;
        begin
          GET_F_INFO( '#' & DESKTOP_STR, ROOT_FOLDER( VOL ), FI );
          FI.FLAGS( INVISIBLE ) := TRUE;
          SET_F_INFO( '#' & DESKTOP_STR, ROOT_FOLDER( VOL ), FI );
        end;
        FILES.FLUSH_VOL( VOL );                              --| ECRIRE LE VOLUME POUR EVITER DE VOIR APPARAITRE L'ELEMENT
        RESOURCES.OPEN_RES_FILE( RF, DESKTOP_STR, ROOT_FOLDER( VOL ) );
    end;
    DESKTOPS( VOL ) := RF;
  end OPEN_DESKTOP;
```

`src/finder/finder_code.adb`, ligne 550 après le lot 3a. **Ancre :** `POST_MOUNT … DESKTOP_LIST.all.all.T(DESKTOP_LIST.all.all.T'LAST).INFO.FLAGS( SELECTED ) := TRUE;`

Bloc à remplacer :
```ada
    DESKTOP_LIST.all.all.T(DESKTOP_LIST.all.all.T'LAST).INFO.FLAGS( SELECTED ) := TRUE;  --| MENTIONNER COMME SELECTIONNE L'ELEMENT MONTE
```
Bloc à insérer :
```ada
    DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.FLAGS( SELECTED ) := TRUE;  --| MENTIONNER COMME SELECTIONNE L'ELEMENT MONTE (OU REMONTE)
```

**Événement disque** : le volume est monté sur le lecteur que donne l'événement.

`src/finder/finder_code.adb`, lignes 1745–1749 après le lot 3a. **Ancre :** `DISK_EVENT … VOL : VOLUME := MOUNT( FLOPPY_DRVR.FLOPPY_A );`

Bloc à remplacer :
```ada
          VOL       : VOLUME  := MOUNT( FLOPPY_DRVR.FLOPPY_A );  --| TENTATIVE DE MONTAGE DU VOLUME
        begin
          if VOL = NO_VOLUME then                            --| PAS DE VOLUME RENDU DONC ERREUR AU MONTAGE
            DISK_INIT.DI_BADMOUNT ( ( 50, 50 ), FLOPPY_DRVR.FLOPPY_A );  --| ALLER PROPOSER L INITIALISATION DE LA PARTITION
            VOL := MOUNT( FLOPPY_DRVR.FLOPPY_A );            --| RETENTER LE MONTAGE S IL Y A EU INITIALISATION
```
Bloc à insérer :
```ada
          P         : PERIPHERAL        := FLOPPY_DRVR.FLOPPY_A;  --| LE LECTEUR EST DONNE PAR L'EVENEMENT (1 OU 2)
          VOL       : VOLUME;
        begin
          if EVT.VALUE = 2 then P := FLOPPY_DRVR.FLOPPY_B; end if;
          VOL := MOUNT( P );                                 --| TENTATIVE DE MONTAGE DU VOLUME
          if VOL = NO_VOLUME then                            --| PAS DE VOLUME RENDU DONC ERREUR AU MONTAGE
            DISK_INIT.DI_BADMOUNT ( ( 50, 50 ), P );         --| ALLER PROPOSER L INITIALISATION DE LA PARTITION
            VOL := MOUNT( P );                               --| RETENTER LE MONTAGE S IL Y A EU INITIALISATION
```


## 3b.5 Éjection et copie entre volumes (`finder_code-moves.adb`, `finder_code-cleanup_cmds.adb`)

**`EJECT_THROW_VOLUME`** était un bouchon. Dans l'ordre :
1. il ferme les fenêtres du volume, qui enregistrent leur position ;
2. il ferme son fichier `Desktop` ;
3. il appelle `FILES.EJECT`, puis `FILES.UNMOUNT` s'il faut démonter ;
4. il grise l'icône (éjection), ou la rend invisible (volume jeté).

`src/finder/finder_code-moves.adb`, lignes 11–14 après le lot 3a. **Ancre :** `PROCEDURE EJECT_THROW_VOLUME ( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN ) IS`

Bloc à remplacer :
```ada
PROCEDURE EJECT_THROW_VOLUME ( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN ) IS
BEGIN
  NULL;
END;
```
Bloc à insérer :
```ada
procedure                     EJECT_THROW_VOLUME  ( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN )  --| EJECTER (EJECT) OU JETER (EJECT ET UNMOUNT) UN VOLUME :
is                                                           --| 1. FERMER SES FENETRES (ELLES ENREGISTRENT LEUR POSITION) ;
  V                 : FILES.VOLUME      := VOL;              --| 2. FERMER SON FICHIER Desktop ; 3. FILES.EJECT (LE PILOTE
  NOM               : FILNAM;                                --| LIBERE LE LECTEUR), PUIS FILES.UNMOUNT ; 4. SON ICONE :
  SAVE_PORT         : GRAF_PORT         := GET_PORT;         --| GRISEE (EJECTE, ON PEUT LE REINSERER) OU RETIREE (JETE)
begin
  NAME_OF_VOL( VOL, NOM );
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

  if FILES.IS_OPEN( DESKTOPS( VOL ) ) then
    RESOURCES.CLOSE_RES_FILE( DESKTOPS( VOL ) );
  end if;
  if EJECT then
    FILES.EJECT( VOL );
  end if;
  if UNMOUNT then
    FILES.UNMOUNT( V );
  end if;

  SET_PORT( GET_W_MGR_PORT );
  for N in DESKTOP_LIST.all.all.T'RANGE loop
    if N /= FELT_IDX'FIRST and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE )
       and then DESKTOP_LIST.all.all.T( N ).NAME.S( 1 .. NATURAL( DESKTOP_LIST.all.all.T( N ).NAME.LEN ) )
                = NOM.S( 1 .. NATURAL( NOM.LEN ) ) then
      declare
        RGN         : RGN_HDL := BOUNDARY( (DESKTOP_LIST, N) );
      begin
        OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
        INVAL_RGN( RGN );
        DISPOSE_RGN( RGN );
      end;
      if UNMOUNT then
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;  --| L'ELEMENT RESTE, INVISIBLE (LES INDICES NE BOUGENT PAS)
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
      else
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) := TRUE;
      end if;
      exit;
    end if;
  end loop;
  SET_PORT( SAVE_PORT );
end       EJECT_THROW_VOLUME;
```

**`TRANSFERE`** : d'un volume à l'autre, c'est une copie, `COPIE_FICHIERS.COPIE`. L'original reste, et un dossier ouvert peut être copié. Dans le même volume, c'est toujours `CAT_MOVE`.

`src/finder/finder_code-moves.adb`, ligne 81 après le lot 3a. **Ancre :** `TRANSFERE … DEPLACES : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
    DEPLACES        : BOOLEAN := FALSE;                      --| (CAT_MOVE). LV : LA LISTE OUVERTE SUR VERS, OU null. PLACER :
```
Bloc à insérer :
```ada
    DEPLACES        : BOOLEAN := FALSE;                      --| (CAT_MOVE). LV : LA LISTE OUVERTE SUR VERS, OU null. PLACER :
    COPIER          : BOOLEAN;                               --| D'UN VOLUME A UN AUTRE : COPIE (COPIE_FICHIERS), L'ORIGINAL RESTE
```

`src/finder/finder_code-moves.adb`, lignes 86–88 après le lot 3a. **Ancre :** `TRANSFERE … if PARVOL( LS.all.all.E.FOLD ) /= PARVOL( VERS ) then`

Bloc à remplacer :
```ada
    if PARVOL( LS.all.all.E.FOLD ) /= PARVOL( VERS ) then    --| D'UN VOLUME A UN AUTRE, C'EST UNE COPIE (LOT 3)
      return;
    end if;
```
Bloc à insérer :
```ada
    COPIER := PARVOL( LS.all.all.E.FOLD ) /= PARVOL( VERS );
```

`src/finder/finder_code-moves.adb`, ligne 92 après le lot 3a. **Ancre :** `TRANSFERE … and then not LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) then`

Bloc à remplacer :
```ada
         and then not LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) then
```
Bloc à insérer :
```ada
         and then ( COPIER or else not LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) ) then  --| (UN DOSSIER OUVERT PEUT ETRE COPIE)
```

`src/finder/finder_code-moves.adb`, lignes 98–101 après le lot 3a. **Ancre :** `TRANSFERE … CAT_MOVE( ":" & NOM, LS.all.all.E.FOLD, VERS );`

Bloc à remplacer :
```ada
          CAT_MOVE( ":" & NOM, LS.all.all.E.FOLD, VERS );    --| LE DEPLACEMENT SUR LE DISQUE D'ABORD
          INVALIDE( (LS, NELT) );                            --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
          LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
          LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
```
Bloc à insérer :
```ada
          if COPIER then
            COPIE_FICHIERS.COPIE( NOM, LS.all.all.E.FOLD, NOM, VERS );  --| MEME NOM ; USE_ERROR S'IL EST PRIS A L'ARRIVEE
          else
            CAT_MOVE( ":" & NOM, LS.all.all.E.FOLD, VERS );  --| LE DEPLACEMENT SUR LE DISQUE D'ABORD
            INVALIDE( (LS, NELT) );                          --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
            LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
            LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
          end if;
```

**Volumes jetés à la Corbeille** : éjectés et démontés.

`src/finder/finder_code-moves.adb`, ligne 149 après le lot 3a. **Ancre :** `DEPLACE_ELEMENTS … end if; (branche de la Corbeille)`

Bloc à remplacer :
```ada
          end if;
```
Bloc à insérer :
```ada
          else                                               --| DES VOLUMES DU BUREAU JETES A LA CORBEILLE : EJECTES ET
            for NELT in LS.all.all.T'RANGE loop              --| DEMONTES (LEUR ICONE DISPARAIT)
              if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
                 and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
                 and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
                EJECT_THROW_VOLUME( VOLNAMED( LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) ) ),
                                    EJECT => TRUE, UNMOUNT => TRUE );
              end if;
            end loop;
          end if;
```

**`TRAITE_CMD_EJECTER`** traduit la version Pascal, qui était en commentaires :
- s'il y a une fenêtre frontale active, c'est son volume qui est éjecté ;
- sinon, ce sont les volumes sélectionnés sur le bureau.

Les volumes éjectés restent sur le bureau, grisés.

`src/finder/finder_code-cleanup_cmds.adb`, lignes 88–106 après le lot 3a. **Ancre :** `procedure TRAITE_CMD_EJECTER is`

Bloc à remplacer :
```ada
procedure TRAITE_CMD_EJECTER is
-- FW     : WINDOW  := FRONTWINDOW;
begin null;
      --| EJECTION DU VOLUME DE LA FENÃTRE FRONTALE
         -- IF FW /= NO_WINDOW AND THEN HILITED(FW) AND THEN TYPEOF( FW ) = FOLDERWIN THEN                    --| S'IL Y A UNE FRONTALE ACTIVE POUR UN REPERTOIRE
            -- MOVES.EJECTTHROWVOLUME( PARVOL( LISTOF( FW ).SEC.FOLD ), EJECT=> TRUE, UNMOUNT=> FALSE );      --| EJECTER, SANS LE DEMONTER, LE VOLUME ASSOCIE Ã LA FENÃTRE
         -- END IF;
      --| EJECTION DES VOLUMES SELECTIONNES SUR LE BUREAU
         -- DECLARE
            -- SL   : SECTION := DESKTOPLIST.SEC;                     --| POINTER LES MORCEAUX DE LA LISTE BUREAU
         -- BEGIN
            -- WHILE SL.FOLD /= NOFOLDER LOOP                                   --| PARCOURIR TOUS LES VOLUMES MONTES (QUI ONT LEUR PROPRE MORCEAU)
               -- IF SL.DFOLD.O.T(1).DI.FLAGS(SELECTED) THEN                              --| S'IL EST SELECTIONNE
                  -- MOVES.EJECTTHROWVOLUME( PARVOL( SL.FOLD ), EJECT=> TRUE, UNMOUNT=> FALSE );    --| SIMPLEMENT EJECTER LE VOLUME
               -- END IF;
               -- SL:= SL.NEXT;                                                 --| PASSER AU MORCEAU SUIVANT
            -- END LOOP;
         -- END;
end TRAITE_CMD_EJECTER;
```
Bloc à insérer :
```ada
procedure TRAITE_CMD_EJECTER is                              --| EJECT (MENU RANGEMENT) : LE VOLUME DE LA FENETRE FRONTALE S'IL
  FW                : WINDOW  := FRONT_WINDOW;               --| Y EN A UNE ACTIVE, SINON LES VOLUMES SELECTIONNES SUR LE
begin                                                        --| BUREAU ; ILS RESTENT SUR LE BUREAU, GRISES (VERSION PASCAL,
  if FW /= NO_WINDOW and then HILITED( FW ) and then TYPE_OF( FW ) = FOLDER_WIN  --| QUI ETAIT EN COMMENTAIRE)
     and then LIST_OF( FW ).all.all.E.FOLD /= NO_FOLDER then
    MOVES.EJECT_THROW_VOLUME( PARVOL( LIST_OF( FW ).all.all.E.FOLD ), EJECT => TRUE, UNMOUNT => FALSE );
  else
    for NELT in DESKTOP_LIST.all.all.T'RANGE loop
      declare
        FI          : FINFO             renames DESKTOP_LIST.all.all.T( NELT ).INFO;
      begin
        if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE ) and then not FI.FLAGS( IS_OFF_LINE )
           and then FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
          MOVES.EJECT_THROW_VOLUME( VOLNAMED( DESKTOP_LIST.all.all.T( NELT ).NAME.S(
                                      1 .. NATURAL( DESKTOP_LIST.all.all.T( NELT ).NAME.LEN ) ) ),
                                    EJECT => TRUE, UNMOUNT => FALSE );
        end if;
      end;
    end loop;
  end if;
  DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );  --| PLUS RIEN A EJECTER DANS LA SELECTION
end TRAITE_CMD_EJECTER;
```


## 3b.6 Banc d'essai (`scripts/essai_x11.sh`, `README.md`)

- **Second disque :** le banc prépare un disque `FB`, copie de `FA`, et la primitive `inserer_b` l'insère (« I FB »).
- **Constante** `Y_EJECTER` pour l'article Eject.
- **Nouveau scénario `deux_volumes`**, dans l'ordre :
  1. le volume A est renommé « DisqueA », pour que les deux volumes n'aient pas le même nom ;
  2. B est inséré ;
  3. un dossier de A est tiré sur B, avec capture du survol : il est copié ;
  4. B ouvert montre la copie ;
  5. B est fermé puis jeté à la Corbeille ;
  6. A est sélectionné puis éjecté par le menu, sa fenêtre ouverte, et son icône se grise ;
  7. A est réinséré et rouvert : son contenu est intact.

---

## Validation

| Essai | Résultat |
|---|---|
| les 18 scénarios du Finder (dont `deux_volumes`) | vivants, sans exception ; `arret` code 0 (il ne se terminait plus avec l'invite bloquante) |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f | codes 0 |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3b appliqués | sources, scripts et documents identiques à ma branche |

## Choix à valider

- **Eject laisse l'icône grisée et le volume connu** (comme le Finder du Mac Plus) ; seul le volume jeté à la Corbeille est démonté.
- **Le Finder retrouve un volume par son nom** (`VOLNAMED`, et l'icône du bureau). Deux volumes de même nom se confondraient : le banc renomme donc A avant d'insérer B. Le Macintosh distingue les volumes par leur numéro de référence ; KALINDA pourrait faire de même en gardant le `VOLUME` dans l'élément du bureau, mais cela touche `FINFO`.
- **`poll` par `pragma INTERFACE( C, … )`**, en Ada 83 pur, mais propre à Linux. Il est confiné au pilote Linux.

## Limites connues

- **Un volume entier tiré sur un autre volume ou dans un dossier** ne fait rien : le Finder le copierait dans un dossier à son nom.
- **Copie sur un nom déjà pris à l'arrivée :** l'élément est sauté, sans dialogue « Remplacer ? ».
- **Fenêtres d'un volume éjecté :** elles sont fermées ; le Finder du Mac Plus les gardait, et demandait le disque au besoin.
- **Invite :** si deux lignes arrivent ensemble, la seconde reste dans le tampon de `TEXT_IO` jusqu'à la ligne suivante ; le banc les envoie séparément.
- **Copie entre volumes :** le banc la vérifie à l'écran (fenêtre de B), pas octet par octet ; le moteur est le même que celui de la phase 6C du catalogue.
