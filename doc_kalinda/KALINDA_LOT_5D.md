# KALINDA — Lot 5d : Standard File, les dialogues Ouvrir et Enregistrer

Base : lot 5c. Patch : `KALINDA_LOT_5D.patch` (`git diff -M lot5c lot5d`), 9 fichiers (+1367 / −265 lignes), sans fichier nouveau.

Les numéros de ligne se rapportent à l'état après le lot 5c. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Le module `src/impl_sys/kalinda-standard_file-impl.adb` est donné **en entier**, comme convenu. Sont seulement dans le patch : `scripts/essai_x11.sh` (scénario `fichiers`) et `doc/KALINDA_APPLICATIONS.md` (nouvelle section 9, « Ouvrir et enregistrer : Standard File »).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5D.patch`.

## Objet

| | Lot 5c | Lot 5d |
|---|---|---|
| `SF_GET_FILE`, `SF_PUT_FILE` | corps vides | les dialogues **Ouvrir** et **Enregistrer** : chemin déroulant, une liste de dossiers et une liste de fichiers, bouton Bureau, « Remplacer ? » |
| `SF_REPLY` | celui du Macintosh (`V_REF_NUM`, `VERSION`, `COPY`…) | `GOOD`, `REPLACING`, `F_FOLDER`, `F_TYPE`, `F_NAME` : le dossier tient lieu de volume et de répertoire |
| Bonjour | lit le document qu'on lui donne | Fichier : **Ouvrir...** (⌘O), **Enregistrer sous...** (⌘S) |
| `MEMORY`, recherche d'un trou | s'arrêtait au premier trou libre de chaque passe, même trop petit, puis compactait | continue jusqu'au premier trou assez grand |
| `MEMORY`, compaction | gain aléatoire (variable non initialisée) ; chambre laissée avec une en-tête « prise » | gain juste ; la chambre est un bloc libre complet |
| `FILES`, chemin `"::"` | récursion sans fin (`STORAGE_ERROR`) ; `":"` final relu depuis la base | le dossier parent, par le lien remontant ; `NAME_ERROR` à la racine |
| `DRAW_DIALOG` | `renames` de l'édition de texte, nulle dans un dialogue sans texte | accès direct, seulement quand il y a du texte |

![Ouvrir à la racine, le chemin déroulé depuis Papiers, la Lettre ouverte, Enregistrer, le nom tapé, Remplacer ?, Reponse listée, le niveau Bureau, le volume relu](KALINDA_LOT_5D_fichiers.png)

## 5d.1 Le source Pascal de 2009

Le module reprend l'organisation de `StandardFile_Pack3_Corps.p` (CodeWarrior, 2009) : un enregistrement de travail propre à chaque appel, des items utilisateur pour les listes et l'en-tête, un filtre du Dialog Manager qui traite tout ce que celui-ci ne sait pas faire. Les différences sont voulues :

| Pascal (2009) | Ada (lot 5d) |
|---|---|
| `aGetPutTemporaires` | `CONTEXTE`, retrouvé depuis la fenêtre par `GET_W_REF_CON` : le filtre et les items n'ont pas d'autre paramètre |
| une liste mêlant sous-répertoires et fichiers | **deux listes** : `FOLDERS_ITEM` et `FILES_ITEM`, chacune avec sa barre |
| `ListeRepertoiresChemin`, `TraceMenuUpDir`, `FiltreUpList` | `RELEVE` (le chemin et les listes), `TRACE_CHEMIN`, `MENU_CHEMIN` |
| `ListesSousRepertoiresEtFichiers` | `EXAMINE`, qui garde à part ce qui est posé sur le bureau |
| `TraceListeReps`, `TraceListeFiles` | `TRACE_LISTE`, une procédure pour les deux |
| `FiltreNameList`, `OpenSubDirProc`, `OpenFileProc` | `CLIC_LISTE` (double-clic) puis la boucle de `DIALOGUE` |
| `PutGetFilterProc` | `FILTRE` : filtre de l'application d'abord, puis souris, clavier, mises à jour des autres fenêtres |
| `PutGetPrepare`, `PutGetTermine` | `DIALOGUE`, et `NOM_ACCEPTE` pour Enregistrer |
| volume et répertoire (`VolId`, `DirId`) | un `FOLDER` de `FILES` ; le **Bureau** (`NO_FOLDER`) liste les volumes en ligne et ce qui est posé |
| `FileFilter` rend vrai pour **cacher** | `FILE_FILTER` rend vrai pour **montrer** |

## 5d.2 L'interface

`SF_REPLY` ne garde que ce qui sert à KALINDA. `F_FOLDER` et `F_NAME` se passent tels quels à `FILES` (`":" & F_NAME`, `F_FOLDER`), comme ceux d'`APP_FILE`. Les numéros d'items sont publics, pour un dialogue propre (`SFP_`) qui garderait les mêmes.

`src/api/kalinda.ads`, lignes 1872–1882 après le lot 5c. **Ancre :** `type SF_REPLY is record`

Bloc à remplacer :
```ada
  type SF_REPLY               is record
                                GOOD              : BOOLEAN;
                                COPY              : BOOLEAN;
                                F_TYPE            : OS_TYPE;
                                V_REF_NUM         : SHORT;
                                VERSION           : SHORT;
                                F_NAME            : STRING( 1..64 );
                              end record;

  type SF_TYPE_LIST           is array ( 0 .. 3 ) of OS_TYPE;

```
Bloc à insérer :
```ada
  type SF_REPLY               is record                      --| LOT 5D : LA REPONSE MODERNISEE, COMME APP_FILE : LE
                                GOOD              : BOOLEAN;  --| DOSSIER TIENT LIEU DE VOLUME ET DE REPERTOIRE.
                                REPLACING         : BOOLEAN;  --| GOOD : FAUX SI ANNULE. REPLACING (SF_PUT_FILE) : LE
                                F_FOLDER          : FILES.FOLDER;  --| NOM DESIGNE UN FICHIER EXISTANT, QUE L'UTILISATEUR A
                                F_TYPE  : OS_TYPE;           --| ACCEPTE DE REMPLACER (F_TYPE EST ALORS LE SIEN ;
                                F_NAME  : FILNAM;            --| SINON DES BLANCS)
                              end record;

  type SF_TYPE_LIST           is array ( 0 .. 3 ) of OS_TYPE;  --| NUM_TYPES < 0 : TOUS LES TYPES

  OPEN_ITEM                             : constant DIALOGS.ITEM_NUM   := 1;  --| LES ITEMS DES DIALOGUES -4 (OUVRIR) ET -5
  CANCEL_ITEM                           : constant DIALOGS.ITEM_NUM   := 2;  --| (ENREGISTRER) ; UN DIALOGUE PROPRE (SFP_, DLG_ID)
  PATH_ITEM                             : constant DIALOGS.ITEM_NUM   := 3;  --| LES REPREND AUX MEMES NUMEROS ET PEUT EN AJOUTER
  FOLDERS_ITEM                : constant DIALOGS.ITEM_NUM   := 4;  --| APRES. OPEN_ITEM ENREGISTRE DANS SF_PUT_FILE
  FILES_ITEM                            : constant DIALOGS.ITEM_NUM   := 5;
  DESKTOP_ITEM                : constant DIALOGS.ITEM_NUM   := 6;
  PROMPT_ITEM                           : constant DIALOGS.ITEM_NUM   := 7;  --| SF_PUT_FILE SEULEMENT
  NAME_ITEM                             : constant DIALOGS.ITEM_NUM   := 8;
```

`src/api/kalinda.ads`, lignes 1894–1900 après le lot 5c. **Ancre :** `-- DLG_HOOK FUNCTION`

Bloc à remplacer :
```ada
                    -- DLG_HOOK FUNCTION

  -- FUNCTION  MY_DLG         ( ITERM :SHORT; THE_DIALOG :DIALOG )    RETURN SHORT;

                    -- FILE_FILTER FUNCTION

  -- FUNCTION  MY_FILE_FILTER ( PARAM_BLOC :PARM_BLK_PTR )            RETURN BOOLEAN;
```
Bloc à insérer :
```ada
                    -- WHERE : COIN HAUT GAUCHE DU DIALOGUE (COORDONNEES GLOBALES), (0,0) : PLACE DU MODELE. PROMPT : L'INVITE DE
                    -- SF_PUT_FILE (IGNOREE PAR SF_GET_FILE, COMME SUR LE MACINTOSH). ORIG_NAME : LE NOM PROPOSE. NULL_ADDRESS
                    -- POUR LES PROCEDURES FACULTATIVES. DLG_ID 0 : LE DIALOGUE STANDARD. LE DOSSIER DE DEPART EST LE DOSSIER
                    -- COURANT DU PROGRAMME (CELUI DE SON FICHIER APPL AU LANCEMENT) ; UNE REPONSE GOOD LE REMPLACE.

                    -- DLG_HOOK FUNCTION : APPELEE APRES CHAQUE ITEM RENDU PAR MODAL_DIALOG ; ELLE REND L'ITEM A TRAITER

  -- FUNCTION  MY_DLG         ( ITEM :DIALOGS.ITEM_NUM; THE_DIALOG :DIALOGS.DIALOG )      RETURN DIALOGS.ITEM_NUM;

                    -- FILE_FILTER FUNCTION : VRAI POUR MONTRER LE FICHIER (APRES LE FILTRE DES TYPES)

  -- FUNCTION  MY_FILE_FILTER ( NAME :FILNAM; INFO :FILES.FINFO; FOLDER :FILES.FOLDER )   RETURN BOOLEAN;

                    -- FILTER_PROC (SFP_) : APPELE AVANT LE FILTRE DU DIALOGUE, MEME PROFIL QUE CELUI DE MODAL_DIALOG

  -- PROCEDURE MY_FILTER      ( D :DIALOGS.DIALOG; EVT :EVENTS.EVENT_RECORD; ITEM_HIT :out DIALOGS.ITEM_ID;
  --                            GOT :out BOOLEAN );
```


## 5d.3 Les ressources

Le DLOG −4 (Ouvrir) a six items, le DLOG −5 (Enregistrer) en a huit : les six mêmes, l'invite et le nom. Les deux sont visibles dès leur création : un dialogue créé invisible puis montré par `SHOW_WINDOW` n'était tracé qu'en partie (voir « Ce qui reste »). La STR# −2 porte les titres des boutons.

`src/impl_sys/kalinda-resources-impl.adb`, lignes 104–107 après le lot 5c. **Ancre :** `subtype TDLOG_SF_OPEN is DIALOGS.DLOGS.OBJET ( 1, 7 );`

Bloc à remplacer :
```ada
  subtype TDLOG_SF_OPEN                 is DIALOGS.DLOGS.OBJET  ( 1, 7 );  --| DLOG -4 : STANDARD FILE OPEN
  subtype TDLOG_SF_SAVE                 is DIALOGS.DLOGS.OBJET  ( 1, 8 );  --| DLOG -5 : STANDARD FILE SAVE
  subtype TSTRL_NO_1                    is TOOL_UTILS.STRS.OBJET(1,37);
  subtype TSTRL_NO_2                    is TOOL_UTILS.STRS.OBJET(1,42);
```
Bloc à insérer :
```ada
  subtype TDLOG_SF_OPEN                 is DIALOGS.DLOGS.OBJET  ( 1, 6 );  --| DLOG -4 : STANDARD FILE OPEN
  subtype TDLOG_SF_SAVE                 is DIALOGS.DLOGS.OBJET  ( 1, 8 );  --| DLOG -5 : STANDARD FILE SAVE
  subtype TSTRL_NO_1                    is TOOL_UTILS.STRS.OBJET(1,37);
  subtype TSTRL_NO_2                    is TOOL_UTILS.STRS.OBJET(1,48);
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1732–1738 après le lot 5c. **Ancre :** `DLG_SF_OPEN => (`

Bloc à remplacer :
```ada
      DLG_SF_OPEN => (                                       --| DLOG STANDARD_FILE OPEN
          PREMIER => 1,
          DERNIER => 7,
                    E => (
                              TITLE_IDX => 0,                --| INDIQUE UN DIALOGUE MODAL SANS TITRE
                              STRS_ID   => -2,               --| LA STR# CONTENANT LES CHAINES STANDARD
                              BOUNDS    => ( (H=>50, V=> 30) , (H=> 398, V=> 230) ),
```
Bloc à insérer :
```ada
      DLG_SF_OPEN => (                                       --| DLOG -4 : STANDARD FILE, OUVRIR (LOT 5D)
          PREMIER => 1,
          DERNIER => 6,
                    E => (
                              TITLE_IDX => 0,                --| INDIQUE UN DIALOGUE MODAL SANS TITRE
                              STRS_ID   => -2,               --| LA STR# CONTENANT LES CHAINES DU STANDARD FILE
                              BOUNDS    => ( (H=> 277, V=> 150) , (H=> 747, V=> 440) ),
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1755–1756 après le lot 5c. **Ancre :** `dans DLG_SF_OPEN, item 1=> : ID => 1, et son BOUNDS`

Bloc à remplacer :
```ada
                              ID        => 1,                --| INDICE 1 DANS LA STR# -1 CHAINE "OUVRIR"
                              BOUNDS    => ( (H=> 256, V=> 138) , (H=> 336,V=> 156) )
```
Bloc à insérer :
```ada
                              ID        => 1,                --| CHAINE 1 "OUVRIR"
                              BOUNDS    => ( (H=> 362, V=> 214) , (H=> 454, V=> 234) )
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1761–1798 après le lot 5c (38 lignes, voir le patch). **Ancre :** `dans DLG_SF_OPEN, item 2=> : de ID => 2, à la fin des items`

Bloc à insérer à la place :
```ada
                              ID        => 2,                --| CHAINE 2 "ANNULER"
                              BOUNDS    => ( (H=> 362, V=> 246) , (H=> 454, V=> 266) )
                              ),
                       3=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LE CHEMIN (MENU DE REMONTEE), TRACE PAR STANDARD_FILE
                              BOUNDS    => ( (H=> 16, V=> 12) , (H=> 340, V=> 32) )
                              ),
                       4=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LES DOSSIERS, 8 LIGNES (BARRE DE DEFILEMENT A DROITE)
                              BOUNDS    => ( (H=> 16, V=> 44) , (H=> 160, V=> 174) )
                              ),
                       5=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LES FICHIERS, 14 LIGNES (BARRE A DROITE)
                              BOUNDS    => ( (H=> 190, V=> 44) , (H=> 334, V=> 270) )
                              ),
                       6=> (
                              KIND      => BUTTON,
                              ENABLED   => TRUE,
                              ID        => 3,                --| CHAINE 3 "BUREAU"
                              BOUNDS    => ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
                              )
                    )
          ),

  T_24    => ( TDLOG_SF_SAVE'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_SF_SAVE => (                                       --| DLOG -5 : STANDARD FILE, ENREGISTRER (LOT 5D)
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1803–1804 après le lot 5c. **Ancre :** `dans DLG_SF_SAVE => ( : STRS_ID => -2, et BOUNDS`

Bloc à remplacer :
```ada
                              STRS_ID   => -2,               --| LA STR# CONTENANT LES CHAINES STANDARD
                              BOUNDS    => ( (H=>50, V=> 30) , (H=> 398, V=> 230) ),
```
Bloc à insérer :
```ada
                              STRS_ID   => -2,               --| LA STR# CONTENANT LES CHAINES DU STANDARD FILE
                              BOUNDS    => ( (H=> 277, V=> 150) , (H=> 747, V=> 440) ),
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1821–1822 après le lot 5c. **Ancre :** `dans DLG_SF_SAVE, item 1=> : ID => 1, et son BOUNDS`

Bloc à remplacer :
```ada
                              ID        => 1,                --| INDICE 1 DANS LA STR# -2 CHAINE "OUVRIR"
                              BOUNDS    => ( (H=> 256, V=> 138) , (H=> 336,V=> 156) )
```
Bloc à insérer :
```ada
                              ID        => 4,                --| CHAINE 4 "ENREGISTRER"
                              BOUNDS    => ( (H=> 362, V=> 214) , (H=> 454, V=> 234) )
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1827–1867 après le lot 5c (41 lignes, voir le patch). **Ancre :** `dans DLG_SF_SAVE, item 2=> : de ID => 2, à la fin des items`

Bloc à insérer à la place :
```ada
                              ID        => 2,                --| CHAINE 2 "ANNULER"
                              BOUNDS    => ( (H=> 362, V=> 246) , (H=> 454, V=> 266) )
                              ),
                       3=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LE CHEMIN (MENU DE REMONTEE), TRACE PAR STANDARD_FILE
                              BOUNDS    => ( (H=> 16, V=> 12) , (H=> 340, V=> 32) )
                              ),
                       4=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LES DOSSIERS, 8 LIGNES (BARRE DE DEFILEMENT A DROITE)
                              BOUNDS    => ( (H=> 16, V=> 44) , (H=> 160, V=> 174) )
                              ),
                       5=> (
                              KIND      => USER_ITEM,
                              ENABLED   => FALSE,
                              ID        => 0,                --| LES FICHIERS, 14 LIGNES (BARRE A DROITE)
                              BOUNDS    => ( (H=> 190, V=> 44) , (H=> 334, V=> 270) )
                              ),
                       6=> (
                              KIND      => BUTTON,
                              ENABLED   => TRUE,
                              ID        => 3,                --| CHAINE 3 "BUREAU"
                              BOUNDS    => ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
                              ),
                       7=> (
                              KIND      => STATIC_TEXT,
                              ENABLED   => FALSE,
                              ID        => 5,                --| CHAINE 5 "^0" : L'INVITE (PARAM_TEXT)
                              BOUNDS    => ( (H=> 16, V=> 186) , (H=> 176, V=> 222) )
                              ),
                       8=> (
                              KIND      => EDIT_TEXT,
                              ENABLED   => TRUE,
                              ID        => 6,                --| CHAINE 6 "SANS TITRE", REMPLACEE PAR ORIG_NAME
                              BOUNDS    => ( (H=> 19, V=> 236) , (H=> 173, V=> 252) )
                              )
                    )
          ),

```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1884–1891 après le lot 5c. **Ancre :** `STRL_NO_2 => ( : de DERNIER => 42, à la fin de la chaîne`

Bloc à remplacer :
```ada
          DERNIER => 42,
          E => 42,
          NEXT => null,
          T => (    CHAR'VAL(6), 'O','U','V','R','I','R',
                    CHAR'VAL(7), 'A','N','N','U','L','E','R',
                    CHAR'VAL(7), 'E','J','E','C','T','E','R',
                    CHAR'VAL(7), 'L','E','C','T','E','U','R',
                    CHAR'VAL(10), 'S','A','N','S',' ','T','I','T','R','E'
```
Bloc à insérer :
```ada
          DERNIER => 48,
          E => 48,
          NEXT => null,
          T => (    CHAR'VAL(6), 'O', 'u', 'v', 'r', 'i', 'r',
                    CHAR'VAL(7), 'A', 'n', 'n', 'u', 'l', 'e', 'r',
                    CHAR'VAL(6), 'B', 'u', 'r', 'e', 'a', 'u',
                    CHAR'VAL(11), 'E', 'n', 'r', 'e', 'g', 'i', 's', 't', 'r', 'e', 'r',
                    CHAR'VAL(2), '^', '0',
                    CHAR'VAL(10), 'S', 'a', 'n', 's', ' ', 't', 'i', 't', 'r', 'e'
```


## 5d.4 Le module `kalinda-standard_file-impl.adb`

Il remplace entièrement le corps vide du lot 5c. Dans l'ordre du fichier :

- **Le contexte.** Un `CONTEXTE` par appel, variable locale de `DIALOGUE` : sur la pile, il ne bouge pas quand la mémoire est compactée. Il garde le dialogue, les deux listes (160 noms chacune), le chemin (16 niveaux), les métriques de la police et l'état des boutons. La fenêtre du dialogue le désigne par sa constante de référence.
- **Les tracés.** L'en-tête (`TRACE_CHEMIN`) montre le nom du dossier courant, encadré avec une ombre et un triangle, comme un menu déroulant. Les listes (`TRACE_LISTE`) sont des items utilisateur que `DRAW_DIALOG` appelle à chaque mise à jour. Dans Enregistrer, la liste des fichiers est grisée : elle montre ce qui existe, on n'y choisit rien.
- **Le relevé.** `RELEVE` construit le chemin en remontant par `"::"` jusqu'à la racine du volume, ou jusqu'à un dossier posé sur le bureau. Il y ajoute « Bureau » et remplit les deux listes. Au niveau Bureau, les dossiers sont les volumes en ligne et les dossiers posés ; les fichiers sont ceux qui sont posés. `EXAMINE` écarte les éléments invisibles, les parties ressources `#Nom` et la Corbeille, puis applique le filtre des types et `FILE_FILTER`.
- **La souris.** `CLIC` reçoit tout clic qui n'est pas sur un bouton ou sur le nom. L'en-tête déroule le chemin, suivi tant que le bouton reste enfoncé (`MENU_CHEMIN`). Une barre de défilement est suivie par `TRACK_CONTROL` ou tirée par son curseur. Dans une liste, un clic choisit et un double-clic ouvre. Choisir un dossier désélectionne le fichier, et inversement.
- **Le clavier.** Retour et Entrée valent le bouton par défaut s'il est actif. Dans Enregistrer, les autres touches vont au nom : ni `:`, ni plus de 31 caractères.
- **Les autres fenêtres** du programme. Une mise à jour qui leur arrive pendant le dialogue est vidée (sinon elle reviendrait sans cesse, l'application ne la traitant pas). Elles sont invalidées de nouveau à la fin, pour que l'application les retrace.
- **La boucle.** `DIALOGUE` tourne sur `MODAL_DIALOG` avec `FILTRE`, puis appelle le `DLG_HOOK` de l'application s'il y en a un. « Ouvrir » sur un dossier y entre. Sur un fichier, il le rend (Ouvrir). Avec un nom accepté par `NOM_ACCEPTE`, il le rend aussi (Enregistrer), après « Remplacer ? » pour un fichier existant. À la fin, le dossier de la réponse devient le **dossier courant** du programme.

```ada
--        Vincent MORIN       Universite de Bretagne Occidentale      2018-2026 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        STANDARD FILE (LOT 5D) : LES DIALOGUES D'OUVERTURE ET D'ENREGISTREMENT. D'APRES LE PASCAL DE 2009
--        (StandardFile_Pack3_Corps.p) : DEUX LISTES, LES SOUS-DOSSIERS ET LES FICHIERS, SOUS UN EN-TETE QUI DONNE LE
--        DOSSIER COURANT ET DEROULE LE CHEMIN JUSQU'AU BUREAU. CE QUE LE PASCAL N'AVAIT PAS : LA REMONTEE PAR LE CHEMIN,
--        LE DEFILEMENT DES LISTES, LE NIVEAU BUREAU (VOLUMES ET ELEMENTS POSES), "REMPLACER ?", L'INVITE ET LE NOM
--        PROPOSE, LE FILTRE DES FICHIERS ET LES PROCEDURES DE L'APPLICATION (DLG_HOOK, FILTER_PROC).
--
--        LE CONTEXTE D'UN DIALOGUE EST UNE VARIABLE LOCALE DE L'APPEL (PILE DE LA TACHE DU PROGRAMME) : SON ADRESSE EST
--        DANS LE REF_CON DE LA FENETRE, OU LA RETROUVENT LE FILTRE, LE TRACE DES ITEMS ET LE SUIVI DES BARRES. PLUSIEURS
--        PROGRAMMES PEUVENT AINSI AVOIR CHACUN LEUR DIALOGUE OUVERT.


with UNCHECKED_CONVERSION, CALENDAR, IO_EXCEPTIONS;
with GLOBALES;

separate( KALINDA.STANDARD_FILE )

--======================================================================================================================

                    package body                  IMPL

--======================================================================================================================
is

  use WINDOWS, CONTROLS, DIALOGS, EVENTS, FILES;


  procedure  SF_PUT_FILE      ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          ORIG_NAME         :STRING;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY
                                        );
  procedure  SFP_PUT_FILE     ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          ORIG_NAME         :STRING;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY;
                                          DLG_ID            :SHORT;
                                          FILTER_PROC       :ADDRESS
                                        );
  procedure  SF_GET_FILE      ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          FILE_FILTER       :ADDRESS;
                                          NUM_TYPES         :SHORT;
                                          TYPE_LIST         :SF_TYPE_LIST;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY
                                        );
  procedure  SFP_GET_FILE     ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          FILE_FILTER       :ADDRESS;
                                          NUM_TYPES         :SHORT;
                                          TYPE_LIST         :SF_TYPE_LIST;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY;
                                          DLG_ID            :SHORT;
                                          FILTER_PROC       :ADDRESS
                                        );


  STANDARD_FILE_TOC :constant DISPATCH.TOC ( 0 .. 3 ) := (   --| TABLE DE SAUT
                    --        0         A         3
                              SF_PUT_FILE'ADDRESS,          SFP_PUT_FILE'ADDRESS,
                              SF_GET_FILE'ADDRESS,          SFP_GET_FILE'ADDRESS
                                        );


--|---------------------------------------------------------------------------------------------------------------------
--|       LE CONTEXTE D'UN DIALOGUE

  MAX_CHEMIN                  : constant                    := 16;  --| PROFONDEUR MONTREE PAR LE MENU DU CHEMIN
  MAX_ELEMENTS                : constant                    := 160;  --| ELEMENTS D'UNE LISTE (LES SUIVANTS NE SONT PAS
  MARGE                       : constant SHORT    := 6;      --| MONTRES)
  LARGEUR_BARRE               : constant SHORT    := 16;
  BLANCS            : constant OS_TYPE  := ( others => ' ' );

  type ENTREE                 is record                      --| UN ELEMENT DE LISTE OU DU CHEMIN : SON NOM, ET
                                NOM               : FILNAM;  --| POUR UN DOSSIER, LE DOSSIER LUI-MEME (NO_FOLDER :
                                LIEU              : FOLDER;  --| LE BUREAU) ; POUR UN FICHIER, LE DOSSIER QUI LE
                                GENRE             : OS_TYPE;  --| CONTIENT ET SON TYPE
                              end record;
  type ENTREES                is array ( POSITIVE range <> ) of ENTREE;

  type LISTE                  is record                      --| UNE LISTE AFFICHEE : SES ELEMENTS, LE PREMIER
                                T                 : ENTREES( 1 .. MAX_ELEMENTS );  --| MONTRE (HAUT + 1), L'ELEMENT CHOISI (0 : AUCUN),
                                NB                : NATURAL           := 0;  --| SA BOITE ET SA BARRE DE DEFILEMENT (EN LIGNES)
                                HAUT              : NATURAL           := 0;
                                CHOIX             : NATURAL           := 0;
                                VISIBLES          : NATURAL           := 1;
                                BOITE             : RECT;
                                BARRE             : CONTROL;
                              end record;
  subtype NUM_LISTE is ITEM_NUM range FOLDERS_ITEM .. FILES_ITEM;
  type LES_LISTES   is array ( NUM_LISTE ) of LISTE;

  type FENETRES               is array ( 1 .. 8 ) of WINDOW;

  type CONTEXTE               is record
                                D                 : DIALOG;
                                ENREGISTRER       : BOOLEAN;  --| SF_PUT_FILE
                                NB_TYPES          : SHORT;   --| LE FILTRE DE SF_GET_FILE
                                TYPES_VUS         : SF_TYPE_LIST;
                                FILTRE_FICHIERS   : ADDRESS;
                                FILTRE_APPLI      : ADDRESS;  --| FILTER_PROC DE SFP_
                                COURANT           : FOLDER;  --| LE DOSSIER MONTRE (NO_FOLDER : LE BUREAU)
                                CHEMIN            : ENTREES( 1 .. MAX_CHEMIN );  --| DU DOSSIER COURANT (1) AU BUREAU (NB_CHEMIN)
                                NB_CHEMIN         : NATURAL;
                                BOITE_CHEMIN      : RECT;    --| L'ITEM ; RECT_CHEMIN : L'EN-TETE QUI Y EST TRACE
                                RECT_CHEMIN       : RECT;
                                L                 : LES_LISTES;
                                LIGNE, HAMPE      : SHORT;   --| HAUTEUR D'UNE LIGNE, HAMPE DE LA POLICE
                                CLIC_TEMPS        : CALENDAR.TIME;  --| LE CLIC PRECEDENT, POUR LE DOUBLE CLIC
                                CLIC_LIEU         : POINT;
                                CLIC_LISTE        : ITEM_NUM;
                                CLIC_INDICE       : NATURAL;
                                OK_ACTIF          : BOOLEAN;  --| ETAT DES BOUTONS ; OK_OUVRE : LE BOUTON
                                OK_OUVRE          : BOOLEAN;  --| D'ENREGISTREMENT DIT "OUVRIR" (UN DOSSIER EST
                                BUREAU_ACTIF      : BOOLEAN;  --| CHOISI)
                                AUTRES            : FENETRES;  --| FENETRES DU PROGRAMME A RETRACER A LA FIN
                                NB_AUTRES         : NATURAL;
                              end record;
  type A_CONTEXTE   is access CONTEXTE;

  function VERS_HDL is new UNCHECKED_CONVERSION ( ADDRESS, MEMORY.HDL );
  function VERS_CONTEXTE      is new UNCHECKED_CONVERSION ( MEMORY.HDL, A_CONTEXTE );
  function VERS_CONTROLE      is new UNCHECKED_CONVERSION ( MEMORY.HDL, CONTROL );
  function VERS_FENETRE       is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );

  ADR_TRACE                   : ADDRESS;                     --| LA PROCEDURE DE TRACE DES ITEMS UTILISATEUR : LE
                                                             --| DIALOG MANAGER L'APPELLE PAR H.all


  function CONTEXTE_DE ( W :WINDOW ) return A_CONTEXTE is
  begin
    return VERS_CONTEXTE( GET_W_REF_CON( W ) );
  end CONTEXTE_DE;

  function NOM_DE ( N :FILNAM ) return STRING is
  begin
    return N.S( 1 .. NATURAL( N.LEN ) );
  end NOM_DE;

  function EN_FILNAM ( S :STRING ) return FILNAM is
    N               : FILNAM;
    LG              : NATURAL           := S'LENGTH;
  begin
    if LG > N.S'LENGTH then LG := N.S'LENGTH; end if;
    N.S := ( others => ' ' );
    N.S( 1 .. LG ) := S( S'FIRST .. S'FIRST + LG - 1 );
    N.LEN := UBYTE( LG );
    return N;
  end EN_FILNAM;

  procedure PRENDS_PORT ( C :A_CONTEXTE ) is                 --| LE PORT DU DIALOGUE, SANS DECOUPE (LE DIALOG
    P               : constant GRAF_PORT          := PORT_OF( C.D.all.all.E.WIN );  --| MANAGER LAISSE CELLE DU DERNIER ITEM TOUCHE)
  begin
    SET_PORT( P );
    CLIP_RECT( P.all.all.O.PORT_RECT );
  end PRENDS_PORT;

  function BOUTON ( C :A_CONTEXTE; I :ITEM_NUM ) return CONTROL is
    TYP             : ITEM_TYPE;
    EN              : BOOLEAN;
    H               : MEMORY.HDL;
    B               : RECT;
  begin
    GET_D_ITEM( C.D, I, TYP, EN, H, B );
    return VERS_CONTROLE( H );
  end BOUTON;


--|---------------------------------------------------------------------------------------------------------------------
--|       TRACES

  function LIGNE_DE ( C :A_CONTEXTE; B :RECT; RANG :NATURAL ) return RECT is  --| LE RECTANGLE DE LA LIGNE RANG (0 EN HAUT) DANS
    HAUT            : constant SHORT    := B.TOP_LEFT.V + 1 + SHORT( RANG ) * C.LIGNE;  --| LA BOITE B
  begin
    return ( TOP_LEFT=> ( H=> B.TOP_LEFT.H + 1, V=> HAUT ),
               BOT_RIGHT=> ( H=> B.BOT_RIGHT.H - 1, V=> HAUT + C.LIGNE ) );
  end LIGNE_DE;

  procedure OMBRE ( R :RECT ) is                             --| CADRE ET OMBRE PORTEE, COMME UN MENU DEROULANT
  begin
    FRAME_RECT( R );
    MOVE_TO( ( H=> R.BOT_RIGHT.H, V=> R.TOP_LEFT.V + 2 ) );
    LINE_TO( ( H=> R.BOT_RIGHT.H, V=> R.BOT_RIGHT.V ) );
    LINE_TO( ( H=> R.TOP_LEFT.H + 2, V=> R.BOT_RIGHT.V ) );
  end OMBRE;

  procedure TRACE_CHEMIN ( C :A_CONTEXTE ) is                --| L'EN-TETE : LE NOM DU DOSSIER COURANT, ENCADRE
    B               : constant RECT               := C.BOITE_CHEMIN;  --| ET OMBRE, AVEC UN TRIANGLE : IL DEROULE LE CHEMIN
    NOM             : constant STRING   := NOM_DE( C.CHEMIN( 1 ).NOM );
    R               : RECT;
    X               : SHORT;
  begin
    ERASE_RECT( B );
    R.TOP_LEFT  := B.TOP_LEFT;
    R.BOT_RIGHT := ( H=> B.TOP_LEFT.H + STRING_WIDTH( NOM ) + 3 * MARGE + 8,
                         V=> B.TOP_LEFT.V + C.LIGNE + 2 );
    if R.BOT_RIGHT.H > B.BOT_RIGHT.H - 1 then
      R.BOT_RIGHT.H := B.BOT_RIGHT.H - 1;
    end if;
    OMBRE( R );
    MOVE_TO( ( H=> R.TOP_LEFT.H + MARGE, V=> R.TOP_LEFT.V + 1 + C.HAMPE ) );
    DRAW_STRING( NOM );
    X := R.BOT_RIGHT.H - MARGE - 8;
    for K in 0 .. 3 loop
      MOVE_TO( ( H=> X + SHORT( K ), V=> R.TOP_LEFT.V + C.LIGNE / 2 - 1 + SHORT( K ) ) );
      LINE( 6 - 2 * SHORT( K ), 0 );
    end loop;
    C.RECT_CHEMIN := R;
  end TRACE_CHEMIN;

  procedure TRACE_LISTE ( C :A_CONTEXTE; K :NUM_LISTE ) is   --| LES NOMS VISIBLES, LE CHOISI EN INVERSE ; LES
    LS              : LISTE renames C.L( K );                --| FICHIERS D'UN ENREGISTREMENT SONT GRISES
    B               : constant RECT               := LS.BOITE;
    R               : RECT                        := B;
    N               : NATURAL;
  begin
    ERASE_RECT( B );
    FRAME_RECT( B );
    for RANG in 0 .. LS.VISIBLES - 1 loop
      N := LS.HAUT + RANG + 1;
      exit when N > LS.NB;
      MOVE_TO( ( H=> B.TOP_LEFT.H + MARGE, V=> B.TOP_LEFT.V + 1 + SHORT( RANG ) * C.LIGNE + C.HAMPE ) );
      DRAW_STRING( NOM_DE( LS.T( N ).NOM ) );
      if N = LS.CHOIX then
        INVERT_RECT( LIGNE_DE( C, B, RANG ) );
      end if;
    end loop;
    if K = FILES_ITEM and C.ENREGISTRER then
      INSET_RECT( R, ( H=> 1, V=> 1 ) );
      PEN_MODE( SRC_BIC );
      PEN_PAT( PAT_GRAY );
      PAINT_RECT( R );
      PEN_NORMAL;
    end if;
  end TRACE_LISTE;

  procedure TRACE_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM ) is  --| APPELEE PAR DRAW_DIALOG (MISE A JOUR), DECOUPE
    C               : constant A_CONTEXTE         := CONTEXTE_DE( THE_WINDOW );  --| SUR L'ITEM DEJA POSEE
  begin
    if ITEM_NO = PATH_ITEM then
      TRACE_CHEMIN( C );
    elsif ITEM_NO in NUM_LISTE then
      TRACE_LISTE( C, ITEM_NO );
    end if;
  end TRACE_ITEM;

  procedure REDESSINE_LISTE ( C :A_CONTEXTE; K :NUM_LISTE ) is  --| TRACE IMMEDIAT, HORS MISE A JOUR
  begin
    PRENDS_PORT( C );
    CLIP_RECT( C.L( K ).BOITE );
    TRACE_LISTE( C, K );
    PRENDS_PORT( C );
  end REDESSINE_LISTE;


--|---------------------------------------------------------------------------------------------------------------------
--|       LE RELEVE D'UN DOSSIER

  procedure AJOUTE ( LS :in out LISTE; NOM :FILNAM; LIEU :FOLDER; GENRE :OS_TYPE ) is
  begin
    if LS.NB < LS.T'LAST then
      LS.NB := LS.NB + 1;
      LS.T( LS.NB ) := ( NOM, LIEU, GENRE );
    end if;
  end AJOUTE;

  function MONTRE_FICHIER ( C :A_CONTEXTE; NOM :FILNAM; FI :FINFO; LIEU :FOLDER ) return BOOLEAN is  --| LES TYPES DEMANDES (NUM_TYPES < 0 : TOUS), PUIS
    TROUVE                    : BOOLEAN           := FALSE;  --| LE FILTRE DE L'APPLICATION (VRAI : MONTRER)
  begin
    if C.NB_TYPES >= 0 then
      for K in C.TYPES_VUS'RANGE loop
        exit when K >= INTEGER( C.NB_TYPES );
        if FI.FILETYPE = C.TYPES_VUS( K ) then
          TROUVE := TRUE;
        end if;
      end loop;
      if not TROUVE then
        return FALSE;
      end if;
    end if;
    if C.FILTRE_FICHIERS /= NULL_ADDRESS then
      declare
        function FILTRE ( NAME :FILNAM; INFO :FINFO; DOSSIER :FOLDER ) return BOOLEAN;
        pragma INTERFACE( ADA, FILTRE );
        for FILTRE use at C.FILTRE_FICHIERS;
      begin
        return FILTRE( NOM, FI, LIEU );
      end;
    end if;
    return TRUE;
  end MONTRE_FICHIER;

  procedure EXAMINE ( C :A_CONTEXTE; F :FOLDER; RACINE, BUREAU :BOOLEAN ) is  --| LES ELEMENTS DU DOSSIER F (ORDRE DES NOMS). SONT
    I               : POSITIVE                    := 1;      --| ECARTES : INVISIBLES, CORBEILLE, PARTIES "#NOM" ;
    CI              : CATINFO;                               --| DANS UNE RACINE, LES ELEMENTS POSES SUR LE BUREAU,
                                                             --| QUI SONT LES SEULS RETENUS AU NIVEAU BUREAU
    function GARDE ( POSE :BOOLEAN ) return BOOLEAN is
    begin
      return ( BUREAU and POSE ) or ( not BUREAU and not ( RACINE and POSE ) );
    end GARDE;

  begin
    loop
      begin
        CI := GET_CAT_INFO( ":", F, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      declare
        NOM                   : constant STRING   := NOM_DE( CI.NAME );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
          if not CI.FOL_ATTRIBS( INVISIBLE ) and CI.IFOL /= 2 and GARDE( CI.FOL_ATTRIBS( ON_DESK ) ) then
            begin
              AJOUTE( C.L( FOLDERS_ITEM ), CI.NAME, ACCESS_FOLDER( ":" & NOM, F ), BLANCS );
            exception
              when IO_EXCEPTIONS.NAME_ERROR => null;
            end;
          end if;
        elsif NOM'LENGTH > 0 and then NOM( NOM'FIRST ) /= '#'
              and then not CI.FIL_ATTRIBS( INVISIBLE ) and then GARDE( CI.FIL_ATTRIBS( ON_DESK ) ) then
          declare
            FI                : FINFO;
          begin
            GET_F_INFO( ":" & NOM, F, FI );
            if C.ENREGISTRER or else MONTRE_FICHIER( C, CI.NAME, FI, F ) then
              AJOUTE( C.L( FILES_ITEM ), CI.NAME, F, FI.FILETYPE );
            end if;
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
        end if;
      end;
      I := I + 1;
    end loop;
  end EXAMINE;

  procedure RELEVE ( C :A_CONTEXTE ) is                      --| LE CHEMIN ET LES DEUX LISTES DU DOSSIER COURANT ;
    V               : VOLUME;                                --| AU BUREAU : LES VOLUMES EN LIGNE, PUIS LES
    N               : FILNAM;                                --| ELEMENTS POSES SUR LE BUREAU
    RACINE                    : BOOLEAN           := FALSE;
  begin
    for K in NUM_LISTE loop
      C.L( K ).NB    := 0;
      C.L( K ).HAUT  := 0;
      C.L( K ).CHOIX := 0;
    end loop;
    C.NB_CHEMIN   := 0;
    C.CLIC_INDICE := 0;
    if C.COURANT = NO_FOLDER then
      V := FIRST_VOLUME;
      while V /= NO_VOLUME loop
        if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
          NAME_OF_VOL( V, N );
          AJOUTE( C.L( FOLDERS_ITEM ), N, ROOT_FOLDER( V ), BLANCS );
        end if;
        V := NEXT_VOL( V );
      end loop;
      V := FIRST_VOLUME;
      while V /= NO_VOLUME loop
        if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
          EXAMINE( C, ROOT_FOLDER( V ), TRUE, TRUE );
        end if;
        V := NEXT_VOL( V );
      end loop;
    else
      declare                                                --| LE CHEMIN : CHAQUE DOSSIER PUIS SON PARENT, JUSQU'A
        X           : FOLDER            := C.COURANT;        --| LA RACINE OU A UN DOSSIER POSE SUR LE BUREAU
      begin
        while C.NB_CHEMIN < MAX_CHEMIN - 1 loop
          declare
            CI                : constant CATINFO  := GET_CAT_INFO( ":", X );
          begin
            N := CI.NAME;
            if CI.IFOL = 1 then
              NAME_OF_VOL( PARVOL( X ), N );
            end if;
            if C.NB_CHEMIN = 0 then
              RACINE := ( CI.IFOL = 1 );
            end if;
            C.NB_CHEMIN := C.NB_CHEMIN + 1;
            C.CHEMIN( C.NB_CHEMIN ) := ( N, X, BLANCS );
            exit when CI.IFOL = 1 or else CI.FOL_ATTRIBS( ON_DESK );
          end;
          X := ACCESS_FOLDER( "::", X );
        end loop;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
      end;
      EXAMINE( C, C.COURANT, RACINE, FALSE );
    end if;
    C.NB_CHEMIN := C.NB_CHEMIN + 1;
    C.CHEMIN( C.NB_CHEMIN ) := ( EN_FILNAM( "Bureau" ), NO_FOLDER, BLANCS );
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR | IO_EXCEPTIONS.USE_ERROR =>  --| VOLUME DEVENU ILLISIBLE : CE QUI A ETE RELEVE
      C.NB_CHEMIN := C.NB_CHEMIN + 1;
      C.CHEMIN( C.NB_CHEMIN ) := ( EN_FILNAM( "Bureau" ), NO_FOLDER, BLANCS );
  end RELEVE;

  procedure REGLE_BARRE ( LS :in out LISTE ) is              --| BORNES ET VALEUR (EN LIGNES) ; INACTIVE SI TOUT
    MAXI            : NATURAL           := 0;                --| EST VISIBLE
  begin
    if LS.NB > LS.VISIBLES then
      MAXI := LS.NB - LS.VISIBLES;
    end if;
    if LS.HAUT > MAXI then
      LS.HAUT := MAXI;
    end if;
    SET_CTL_MAX( LS.BARRE, SHORT( MAXI ) );
    SET_CTL_VALUE( LS.BARRE, SHORT( LS.HAUT ) );
    if MAXI = 0 then
      HILITE_CONTROL( LS.BARRE, INACTIVE );
    else
      HILITE_CONTROL( LS.BARRE, NOTHING );
    end if;
  end REGLE_BARRE;

  procedure ALLER ( C :A_CONTEXTE; F :FOLDER ) is            --| MONTRER LE DOSSIER F (NO_FOLDER : LE BUREAU) ;
  begin                                                      --| L'EN-TETE ET LES LISTES SE RETRACENT A LA MISE A
    C.COURANT := F;                                          --| JOUR SUIVANTE
    RELEVE( C );
    PRENDS_PORT( C );
    for K in NUM_LISTE loop
      REGLE_BARRE( C.L( K ) );
      INVAL_RECT( C.L( K ).BOITE );
    end loop;
    INVAL_RECT( C.BOITE_CHEMIN );
  end ALLER;


--|---------------------------------------------------------------------------------------------------------------------
--|       LES ACTIONS DE LA SOURIS

  procedure ACTION_BARRE ( BARRE :CONTROL; ZC :CONTROL_PART ) is  --| ACTION DE TRACK_CONTROL : UNE LIGNE PAR FLECHE,
    C               : constant A_CONTEXTE         := CONTEXTE_DE( WINDOW_OF( BARRE ) );  --| UNE PAGE (MOINS UNE LIGNE) PAR CLIC DANS LA BARRE
    K               : NUM_LISTE                   := FOLDERS_ITEM;
    PAS             : INTEGER           := 0;
    NOUVEAU                   : INTEGER;
  begin
    if BARRE = C.L( FILES_ITEM ).BARRE then
      K := FILES_ITEM;
    end if;
    case ZC is
      when UP_ARROW => PAS := -1;
      when DOWN_ARROW         => PAS := 1;
      when PAGE_UP  => PAS := 1 - C.L( K ).VISIBLES;
      when PAGE_DOWN          => PAS := C.L( K ).VISIBLES - 1;
      when others   => null;
    end case;
    NOUVEAU := C.L( K ).HAUT + PAS;
    if NOUVEAU > INTEGER( GET_CTL_MAX( BARRE ) ) then
      NOUVEAU := INTEGER( GET_CTL_MAX( BARRE ) );
    end if;
    if NOUVEAU < 0 then
      NOUVEAU := 0;
    end if;
    if NOUVEAU /= C.L( K ).HAUT then
      C.L( K ).HAUT := NOUVEAU;
      SET_CTL_VALUE( BARRE, SHORT( NOUVEAU ) );
      REDESSINE_LISTE( C, K );
    end if;
  end ACTION_BARRE;

  procedure SUIT_BARRE ( C :A_CONTEXTE; K :NUM_LISTE; P :POINT ) is  --| LE CURSEUR TIRE DONNE DIRECTEMENT LA PREMIERE
  begin                                                      --| LIGNE MONTREE
    if TRACK_CONTROL( C.L( K ).BARRE, P, ACTION_BARRE'ADDRESS ) = THUMB then
      C.L( K ).HAUT := NATURAL( GET_CTL_VALUE( C.L( K ).BARRE ) );
      REDESSINE_LISTE( C, K );
    end if;
  end SUIT_BARRE;

  function CLIC_LISTE ( C :A_CONTEXTE; K :NUM_LISTE; P :POINT; EVT :EVENT_RECORD ) return BOOLEAN is  --| CHOISIR LA LIGNE TOUCHEE (SOUS LA DERNIERE :
    LS              : LISTE renames C.L( K );                --| AUCUNE) ; UN SEUL CHOIX DANS LES DEUX LISTES.
    RANG            : constant INTEGER  := INTEGER( ( P.V - LS.BOITE.TOP_LEFT.V - 1 ) / C.LIGNE );  --| VRAI POUR UN DOUBLE CLIC (MEME LIGNE, MOINS DE 4
    N               : NATURAL           := 0;                --| POINTS ET DU DELAI DE DOUBLE CLIC)
    AUTRE           : NUM_LISTE                   := FOLDERS_ITEM;
    DOUBLE                    : BOOLEAN;
  begin
    if K = FOLDERS_ITEM then
      AUTRE := FILES_ITEM;
    end if;
    if RANG >= 0 and RANG < LS.VISIBLES and LS.HAUT + RANG + 1 <= LS.NB then
      N := LS.HAUT + RANG + 1;
    end if;
    DOUBLE := N /= 0 and then C.CLIC_LISTE = K and then C.CLIC_INDICE = N
              and then CALENDAR."-"( EVT.TIME, C.CLIC_TEMPS ) <= GET_DBL_TIME
              and then abs( EVT.WHERE.H - C.CLIC_LIEU.H ) < 4 and then abs( EVT.WHERE.V - C.CLIC_LIEU.V ) < 4;
    C.CLIC_TEMPS  := EVT.TIME;
    C.CLIC_LIEU   := EVT.WHERE;
    C.CLIC_LISTE  := K;
    C.CLIC_INDICE := N;
    if C.L( AUTRE ).CHOIX /= 0 then
      C.L( AUTRE ).CHOIX := 0;
      REDESSINE_LISTE( C, AUTRE );
    end if;
    if LS.CHOIX /= N then
      LS.CHOIX := N;
      REDESSINE_LISTE( C, K );
    end if;
    if DOUBLE then
      C.CLIC_INDICE := 0;
    end if;
    return DOUBLE;
  end CLIC_LISTE;

  procedure MENU_CHEMIN ( C :A_CONTEXTE ) is                 --| L'EN-TETE DEROULE LE CHEMIN (LE DOSSIER COURANT
    P               : constant GRAF_PORT          := PORT_OF( C.D.all.all.E.WIN );  --| EN HAUT, LE BUREAU EN BAS), SUIVI TANT QUE LE
    R               : RECT;                                  --| BOUTON EST ENFONCE ; RELACHE SUR UN AUTRE DOSSIER :
    INTERIEUR                 : RECT;                        --| Y ALLER. LE MENU EST TRACE DANS LE DIALOGUE, QUI
    LARGEUR                   : SHORT                       := C.RECT_CHEMIN.BOT_RIGHT.H - C.RECT_CHEMIN.TOP_LEFT.H;  --| EST RETRACE ENSUITE
    MONTRES                   : NATURAL           := C.NB_CHEMIN;
    CHOIX, VU                 : NATURAL           := 0;
    M               : POINT;
  begin
    PRENDS_PORT( C );
    for K in 1 .. C.NB_CHEMIN loop
      if STRING_WIDTH( NOM_DE( C.CHEMIN( K ).NOM ) ) + 3 * MARGE + 8 > LARGEUR then
        LARGEUR := STRING_WIDTH( NOM_DE( C.CHEMIN( K ).NOM ) ) + 3 * MARGE + 8;
      end if;
    end loop;
    while MONTRES > 1
          and then C.RECT_CHEMIN.TOP_LEFT.V + SHORT( MONTRES ) * C.LIGNE + 4 > P.all.all.O.PORT_RECT.BOT_RIGHT.V loop
      MONTRES := MONTRES - 1;
    end loop;
    R.TOP_LEFT  := C.RECT_CHEMIN.TOP_LEFT;
    R.BOT_RIGHT := ( H=> R.TOP_LEFT.H + LARGEUR, V=> R.TOP_LEFT.V + SHORT( MONTRES ) * C.LIGNE + 2 );
    INTERIEUR := R;
    INSET_RECT( INTERIEUR, ( H=> 1, V=> 1 ) );
    ERASE_RECT( ( TOP_LEFT=> R.TOP_LEFT, BOT_RIGHT=> ( H=> R.BOT_RIGHT.H + 1, V=> R.BOT_RIGHT.V + 1 ) ) );
    OMBRE( R );
    for K in 1 .. MONTRES loop
      MOVE_TO( ( H=> R.TOP_LEFT.H + MARGE, V=> R.TOP_LEFT.V + 1 + SHORT( K - 1 ) * C.LIGNE + C.HAMPE ) );
      DRAW_STRING( NOM_DE( C.CHEMIN( K ).NOM ) );
    end loop;
    loop
      M  := GLOBAL_TO_LOCAL( GET_MOUSE );
      VU := 0;
      if PT_IN_RECT( M, INTERIEUR ) then
        VU := NATURAL( ( M.V - INTERIEUR.TOP_LEFT.V ) / C.LIGNE ) + 1;
        if VU > MONTRES then
          VU := 0;
        end if;
      end if;
      if VU /= CHOIX then
        if CHOIX /= 0 then
          INVERT_RECT( LIGNE_DE( C, R, CHOIX - 1 ) );
        end if;
        if VU /= 0 then
          INVERT_RECT( LIGNE_DE( C, R, VU - 1 ) );
        end if;
        CHOIX := VU;
      end if;
      exit when not STILL_DOWN;
      delay 0.02;
    end loop;
    ERASE_RECT( ( TOP_LEFT=> R.TOP_LEFT, BOT_RIGHT=> ( H=> R.BOT_RIGHT.H + 1, V=> R.BOT_RIGHT.V + 1 ) ) );  --| EFFACER LE MENU ET SON OMBRE
    INVAL_RECT( P.all.all.O.PORT_RECT );
    if CHOIX > 1 then
      ALLER( C, C.CHEMIN( CHOIX ).LIEU );
    end if;
  end MENU_CHEMIN;

  procedure CLIC ( C :A_CONTEXTE; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is  --| LES CLICS QUE LE DIALOG MANAGER NE TRAITE PAS :
    P               : POINT;                                 --| EN-TETE, BARRES, LISTES. LES BOUTONS ET LE NOM
    CTL             : CONTROL;                               --| LUI RESTENT
    ZC              : CONTROL_PART;
  begin
    ITEM_HIT := PATH_ITEM;
    GOT      := FALSE;
    PRENDS_PORT( C );
    P := GLOBAL_TO_LOCAL( EVT.WHERE );
    if PT_IN_RECT( P, C.RECT_CHEMIN ) then
      MENU_CHEMIN( C );
      GOT := TRUE;
      return;
    end if;
    FIND_CONTROL( P, C.D.all.all.E.WIN, CTL, ZC );
    if ZC /= NOTHING then
      for K in NUM_LISTE loop
        if CTL = C.L( K ).BARRE then
          if ZC /= INACTIVE then
            SUIT_BARRE( C, K, P );
          end if;
          ITEM_HIT := K;
          GOT      := TRUE;
          return;
        end if;
      end loop;
    end if;
    for K in NUM_LISTE loop
      if PT_IN_RECT( P, C.L( K ).BOITE ) then
        ITEM_HIT := K;
        GOT      := TRUE;
        if K = FOLDERS_ITEM or not C.ENREGISTRER then
          if CLIC_LISTE( C, K, P, EVT ) then
            if K = FOLDERS_ITEM then
              ALLER( C, C.L( K ).T( C.L( K ).CHOIX ).LIEU );
            else
              ITEM_HIT := OPEN_ITEM;
            end if;
          end if;
        end if;
        return;
      end if;
    end loop;
  end CLIC;

  procedure CLIGNE_OK ( C :A_CONTEXTE ) is
  begin
    HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), BUTTON_OR_BOX );
    delay 0.1;
    HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), NOTHING );
  end CLIGNE_OK;

  procedure TOUCHE ( C :A_CONTEXTE; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is  --| RETOUR OU ENTREE : LE BOUTON PAR DEFAUT S'IL EST
    CAR             : constant CHARACTER          := CHARACTER'VAL( EVT.VALUE mod 256 );  --| ACTIF. LE NOM (ENREGISTRER) : PAS DE ":", 31
    TEH             : TEXT_EDIT.TE_HDL  := C.D.all.all.E.TEXT_H;  --| CARACTERES AU PLUS ; LA FRAPPE OTE LE CHOIX D'UN
  begin                                                      --| DOSSIER
    ITEM_HIT := PATH_ITEM;
    GOT      := TRUE;
    if CAR = ASCII.CR or CAR = ASCII.ETX then
      if C.OK_ACTIF then
        PRENDS_PORT( C );
        CLIGNE_OK( C );
        ITEM_HIT := OPEN_ITEM;
      end if;
      return;
    end if;
    if not C.ENREGISTRER or EVT.MODIF( ALT ) or CAR = ':' then
      return;
    end if;
    ITEM_HIT := NAME_ITEM;
    declare
      TER           : TEXT_EDIT.TE_REC renames C.D.all.all.E.TEXT_H.all.all.E;
    begin
      if CHARACTER'POS( CAR ) >= 32 and CAR /= ASCII.DEL
         and NATURAL( TER.TE_LENGTH ) - ( NATURAL( TER.SEL_END ) - NATURAL( TER.SEL_START ) ) >= 31 then
        return;
      end if;
    end;
    PRENDS_PORT( C );                                        --| COMME DIALOG_SELECT, MAIS AUSSI POUR LA
    TEXT_EDIT.TE_KEY( CHAR( CAR ), TEH );                    --| REPETITION (AUTO_KEY)
    if C.L( FOLDERS_ITEM ).CHOIX /= 0 then
      C.L( FOLDERS_ITEM ).CHOIX := 0;
      REDESSINE_LISTE( C, FOLDERS_ITEM );
    end if;
  end TOUCHE;

  procedure AUTRE_FENETRE ( C :A_CONTEXTE; W :WINDOW ) is    --| LA MISE A JOUR D'UNE AUTRE FENETRE DU PROGRAMME
  begin                                                      --| EST VIDEE (SINON ELLE REVIENDRAIT SANS CESSE) ET
    if W /= NO_WINDOW then                                   --| LA FENETRE SERA RETRACEE A LA FIN DU DIALOGUE
      BEGIN_UPDATE( W );
      END_UPDATE( W );
      for K in 1 .. C.NB_AUTRES loop
        if C.AUTRES( K ) = W then
          return;
        end if;
      end loop;
      if C.NB_AUTRES < C.AUTRES'LAST then
        C.NB_AUTRES := C.NB_AUTRES + 1;
        C.AUTRES( C.NB_AUTRES ) := W;
      end if;
    end if;
  end AUTRE_FENETRE;

  procedure FILTRE ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is  --| LE FILTRE DE MODAL_DIALOG : CELUI DE
    C               : constant A_CONTEXTE         := CONTEXTE_DE( D.all.all.E.WIN );  --| L'APPLICATION (SFP_) D'ABORD. UN EVENEMENT TRAITE
  begin                                                      --| REND UN ITEM : LA BOUCLE DU DIALOGUE MET ALORS LES
    ITEM_HIT := PATH_ITEM;                                   --| BOUTONS A JOUR
    GOT      := FALSE;
    if C.FILTRE_APPLI /= NULL_ADDRESS then
      declare
        procedure FILTRE_APPLI ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
        pragma INTERFACE( ADA, FILTRE_APPLI );
        for FILTRE_APPLI use at C.FILTRE_APPLI;
        I           : ITEM_ID;
        G           : BOOLEAN;
      begin
        FILTRE_APPLI( D, EVT, I, G );
        if G then
          if I /= NO_ITEM_ID then
            ITEM_HIT := I;
          end if;
          GOT := TRUE;
          return;
        end if;
      end;
    end if;
    case EVT.WHAT is
      when MOUSE_DOWN                   => CLIC( C, EVT, ITEM_HIT, GOT );
      when KEY_DOWN | AUTO_KEY          => TOUCHE( C, EVT, ITEM_HIT, GOT );
      when UPDATE_EVENT       =>
        if VERS_FENETRE( EVT.MESSAGE ) /= D.all.all.E.WIN then
          AUTRE_FENETRE( C, VERS_FENETRE( EVT.MESSAGE ) );
          GOT := TRUE;
        end if;
      when others             => null;
    end case;
  end FILTRE;


--|---------------------------------------------------------------------------------------------------------------------
--|       BOUTONS ET VALIDATION

  procedure MAJ_BOUTONS ( C :A_CONTEXTE ) is                 --| OUVRIR : UN DOSSIER OU UN FICHIER CHOISI.
    OUVRE           : constant BOOLEAN  := C.L( FOLDERS_ITEM ).CHOIX /= 0;  --| ENREGISTRER : UN DOSSIER CHOISI (LE BOUTON DIT
    BUREAU                    : constant BOOLEAN  := C.COURANT /= NO_FOLDER;  --| ALORS "OUVRIR"), OU UN NOM DANS UN DOSSIER.
    ACTIF           : BOOLEAN;                               --| BUREAU : SAUF AU BUREAU
  begin
    if C.ENREGISTRER then
      ACTIF := OUVRE or ( C.COURANT /= NO_FOLDER and C.D.all.all.E.TEXT_H.all.all.E.TE_LENGTH > 0 );
    else
      ACTIF := OUVRE or C.L( FILES_ITEM ).CHOIX /= 0;
    end if;
    PRENDS_PORT( C );
    if C.ENREGISTRER and ( OUVRE /= C.OK_OUVRE ) then
      if OUVRE then
        SET_C_TITLE( BOUTON( C, OPEN_ITEM ), "Ouvrir" );
      else
        SET_C_TITLE( BOUTON( C, OPEN_ITEM ), "Enregistrer" );
      end if;
      C.OK_OUVRE := OUVRE;
    end if;
    if ACTIF /= C.OK_ACTIF then
      if ACTIF then
        HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), INACTIVE );
      end if;
      C.OK_ACTIF := ACTIF;
    end if;
    if BUREAU /= C.BUREAU_ACTIF then
      if BUREAU then
        HILITE_CONTROL( BOUTON( C, DESKTOP_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, DESKTOP_ITEM ), INACTIVE );
      end if;
      C.BUREAU_ACTIF := BUREAU;
    end if;
  end MAJ_BOUTONS;

  procedure AVERTIT ( TEXTE :STRING ) is
    INUTILE                   : ITEM_ID;
  begin
    PARAM_TEXT( TEXTE );
    INUTILE := CAUTION_ALERT( -1 );
  end AVERTIT;

  function REMPLACER ( NOM :STRING ) return BOOLEAN is       --| COMME LE BUREAU (DEMANDE_REMPLACER) : LE
    DLG             : DIALOG;                                --| DIALOGUE -2, OK ET ANNULER, ICONE ATTENTION
    ITEM            : ITEM_NUM;
  begin
    PARAM_TEXT( "Un fichier """ & NOM & """ existe d" & E_AIGU & "j" & A_GRAVE & " dans ce dossier. Le remplacer ?" );
    DLG := GET_NEW_DIALOG( -2 );
    DRAW_DIALOG( DLG );
    TOOL_UTILS.PLOT_ICON( ( ( H=> 20, V=> 10 ), ( H=> 52, V=> 42 ) ), TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
    ITEM := MODAL_DIALOG( DLG );
    DISPOSE_DIALOG( DLG );
    return ITEM = OK;
  end REMPLACER;

  procedure NOM_ACCEPTE ( C :A_CONTEXTE; R :in out SF_REPLY; BON :out BOOLEAN ) is  --| LE NOM TAPE : NI "#" EN TETE (PARTIE RESSOURCES),
    TXT             : TOOL_UTILS.STRS.OBJET renames TEXT_EDIT.TE_GET_TEXT( C.D.all.all.E.TEXT_H ).all.all;  --| NI ":" ; UN DOSSIER DE CE NOM EST REFUSE, UN
    NOM             : constant STRING   := STRING( TXT.T( 1 .. TXT.E ) );  --| FICHIER EST REMPLACE SI L'UTILISATEUR LE VEUT
    CI              : CATINFO;
  begin
    BON := FALSE;
    if NOM'LENGTH = 0 then
      return;
    end if;
    if NOM( NOM'FIRST ) = '#' then
      AVERTIT( "Un nom ne peut pas commencer par #." );
      return;
    end if;
    for K in NOM'RANGE loop
      if NOM( K ) = ':' then
        AVERTIT( "Un nom ne peut pas contenir de deux-points." );
        return;
      end if;
    end loop;
    R.REPLACING := FALSE;
    R.F_TYPE    := BLANCS;
    begin
      CI := GET_CAT_INFO( ":" & NOM, C.COURANT );
      if CI.ELTTYPE = FOLDER_ELT then
        AVERTIT( """" & NOM & """ est un dossier : choisissez un autre nom." );
        return;
      end if;
      if not REMPLACER( NOM ) then
        return;
      end if;
      declare
        FI                    : FINFO;
      begin
        GET_F_INFO( ":" & NOM, C.COURANT, FI );
        R.F_TYPE := FI.FILETYPE;
      end;
      R.REPLACING := TRUE;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;                 --| LE NOM EST LIBRE
    end;
    R.F_FOLDER := C.COURANT;
    R.F_NAME   := EN_FILNAM( NOM );
    BON := TRUE;
  end NOM_ACCEPTE;


--|---------------------------------------------------------------------------------------------------------------------
--|       LE DIALOGUE

  procedure DIALOGUE ( ENREGISTRER :BOOLEAN; WHERE :POINT; PROMPT, ORIG_NAME :STRING;
                           FILE_FILTER :ADDRESS; NUM_TYPES :SHORT; TYPE_LIST :SF_TYPE_LIST;
                           DLG_HOOK :ADDRESS; DLG_ID :SHORT; FILTER_PROC :ADDRESS; REPLY :out SF_REPLY ) is
    CTX             : CONTEXTE;
    C               : constant A_CONTEXTE         := VERS_CONTEXTE( VERS_HDL( CTX'ADDRESS ) );
    G               : constant GLOBALES.APROG_TASK_GLOBS := GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );
    SAUVE           : constant GRAF_PORT          := GET_PORT;
    ID              : SHORT                       := DLG_ID;
    R               : SF_REPLY                    := ( GOOD => FALSE, REPLACING => FALSE, F_FOLDER => NO_FOLDER,
                                                                 F_TYPE => BLANCS, F_NAME => EN_FILNAM( "" ) );
    W               : WINDOW;
    F               : FOLDER;
    ITEM            : ITEM_NUM;
  begin
    if ID = 0 then
      if ENREGISTRER then ID := -5; else ID := -4; end if;
    end if;
    if ENREGISTRER then
      PARAM_TEXT( PROMPT );
    end if;
    C.D              := GET_NEW_DIALOG( ID );                --| LES ITEMS UTILISATEUR SE TRACERONT A LA MISE A JOUR
    C.ENREGISTRER     := ENREGISTRER;
    C.NB_TYPES        := NUM_TYPES;
    C.TYPES_VUS       := TYPE_LIST;
    C.FILTRE_FICHIERS := FILE_FILTER;
    C.FILTRE_APPLI    := FILTER_PROC;
    C.CLIC_LISTE      := PATH_ITEM;
    C.CLIC_INDICE     := 0;
    C.CLIC_TEMPS      := CALENDAR.CLOCK;
    C.CLIC_LIEU       := ( H=> 0, V=> 0 );
    C.NB_AUTRES       := 0;
    C.OK_ACTIF        := TRUE;
    C.OK_OUVRE        := FALSE;
    C.BUREAU_ACTIF    := TRUE;
    W := C.D.all.all.E.WIN;
    SET_W_REF_CON( W, VERS_HDL( CTX'ADDRESS ) );
    PRENDS_PORT( C );
    declare
      FI            : constant FONT_INFO          := GET_FONT_INFO;
    begin
      C.HAMPE := FI.ASCENT;
      C.LIGNE := FI.ASCENT + FI.DESCENT + FI.LEADING;
      if C.LIGNE < 12 then
        C.LIGNE := 12;
      end if;
    end;

    for I in PATH_ITEM .. FILES_ITEM loop                    --| L'EN-TETE ET LES LISTES : TRACES PAR TRACE_ITEM ;
      declare                                                --| UNE BARRE DE DEFILEMENT A DROITE DE CHAQUE LISTE
        TYP                   : ITEM_TYPE;
        EN                    : BOOLEAN;
        H           : MEMORY.HDL;
        B           : RECT;
      begin
        GET_D_ITEM( C.D, I, TYP, EN, H, B );
        SET_D_ITEM( C.D, I, USER_ITEM, FALSE, VERS_HDL( ADR_TRACE'ADDRESS ), B );
        if I = PATH_ITEM then
          C.BOITE_CHEMIN := B;
          C.RECT_CHEMIN  := B;
        else
          C.L( I ).BOITE    := B;
          C.L( I ).VISIBLES := NATURAL( ( B.BOT_RIGHT.V - B.TOP_LEFT.V - 2 ) / C.LIGNE );
          C.L( I ).BARRE    := NEW_CONTROL( W, ( TOP_LEFT  => ( H=> B.BOT_RIGHT.H - 1, V=> B.TOP_LEFT.V ),
                                                                      BOT_RIGHT => ( H=> B.BOT_RIGHT.H - 1 + LARGEUR_BARRE,
                                                                                       V=> B.BOT_RIGHT.V ) ),
                                                              "", SCROLL_BAR, TRUE, 0, 0, 0 );
        end if;
      end;
    end loop;

    F := G.all.CUR_FOLDER;                                   --| LE DOSSIER COURANT DU PROGRAMME, S'IL EST TOUJOURS
    begin                                                    --| LISIBLE ; SINON LE BUREAU
      if F /= NO_FOLDER then
        if GET_VOL_INFO( PARVOL( F ) ).FLAGS( IS_OFFLINE ) then
          F := NO_FOLDER;
        else
          declare
            CI                : constant CATINFO  := GET_CAT_INFO( ":", F );
          begin
            null;
          end;
        end if;
      end if;
    exception
      when others => F := NO_FOLDER;
    end;
    ALLER( C, F );

    if WHERE.H /= 0 or WHERE.V /= 0 then
      MOVE_WINDOW( W, WHERE, TRUE );
    end if;
    if ENREGISTRER then                                      --| LE NOM PROPOSE, SELECTIONNE
      declare
        TYP                   : ITEM_TYPE;
        EN                    : BOOLEAN;
        H           : MEMORY.HDL;
        B           : RECT;
        NOM                   : constant FILNAM   := EN_FILNAM( ORIG_NAME );
      begin
        GET_D_ITEM( C.D, NAME_ITEM, TYP, EN, H, B );
        SET_I_TEXT( H, NOM_DE( NOM ) );
        SEL_I_TEXT( C.D, NAME_ITEM, 0, NATURAL( NOM.LEN ) );
      end;
    end if;
    if not VISIBLE( W ) then                                 --| UN MODELE PROPRE (SFP_) PEUT ETRE INVISIBLE
      SHOW_WINDOW( W );
    end if;
    MAJ_BOUTONS( C );

    loop
      ITEM := MODAL_DIALOG( C.D, FILTRE'ADDRESS );
      if DLG_HOOK /= NULL_ADDRESS then
        declare
          function HOOK ( ITEM :ITEM_NUM; THE_DIALOG :DIALOG ) return ITEM_NUM;
          pragma INTERFACE( ADA, HOOK );
          for HOOK use at DLG_HOOK;
        begin
          ITEM := HOOK( ITEM, C.D );
        end;
      end if;
      exit when ITEM = CANCEL_ITEM;
      if ITEM = OPEN_ITEM and C.OK_ACTIF then
        if C.L( FOLDERS_ITEM ).CHOIX /= 0 then               --| UN DOSSIER CHOISI : Y ENTRER
          ALLER( C, C.L( FOLDERS_ITEM ).T( C.L( FOLDERS_ITEM ).CHOIX ).LIEU );
        elsif ENREGISTRER then
          declare
            BON               : BOOLEAN;
          begin
            NOM_ACCEPTE( C, R, BON );
            if BON then
              R.GOOD := TRUE;
              exit;
            end if;
          end;
        else
          R := ( GOOD      => TRUE,
                 REPLACING => FALSE,
                 F_FOLDER  => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).LIEU,
                 F_TYPE    => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).GENRE,
                 F_NAME    => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).NOM );
          exit;
        end if;
      elsif ITEM = DESKTOP_ITEM then
        ALLER( C, NO_FOLDER );
      end if;
      MAJ_BOUTONS( C );
    end loop;

    DISPOSE_DIALOG( C.D );                                   --| FENETRE, BARRES ET EDITEUR
    for K in 1 .. C.NB_AUTRES loop
      SET_PORT( PORT_OF( C.AUTRES( K ) ) );
      INVAL_RECT( PORT_OF( C.AUTRES( K ) ).all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
    if R.GOOD then                                           --| LE DOSSIER DE LA REPONSE DEVIENT LE DOSSIER
      G.all.CUR_FOLDER := R.F_FOLDER;                        --| COURANT DU PROGRAMME
    end if;
    REPLY := R;
  end DIALOGUE;


  -----------
  procedure  SF_PUT_FILE      ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          ORIG_NAME         :STRING;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY )
  -----------
is
begin
  DIALOGUE( TRUE, WHERE, PROMPT, ORIG_NAME, NULL_ADDRESS, -1, ( others => BLANCS ),
              DLG_HOOK, 0, NULL_ADDRESS, REPLY );
end  SF_PUT_FILE;
  -----------


  ------------
  procedure  SFP_PUT_FILE     ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          ORIG_NAME         :STRING;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY;
                                          DLG_ID            :SHORT;
                                          FILTER_PROC       :ADDRESS )
  ------------
is
begin
  DIALOGUE( TRUE, WHERE, PROMPT, ORIG_NAME, NULL_ADDRESS, -1, ( others => BLANCS ),
              DLG_HOOK, DLG_ID, FILTER_PROC, REPLY );
end  SFP_PUT_FILE;
  ------------


  -----------
  procedure  SF_GET_FILE      ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          FILE_FILTER       :ADDRESS;
                                          NUM_TYPES         :SHORT;
                                          TYPE_LIST         :SF_TYPE_LIST;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY )
  -----------
is
begin
  DIALOGUE( FALSE, WHERE, PROMPT, "", FILE_FILTER, NUM_TYPES, TYPE_LIST,
              DLG_HOOK, 0, NULL_ADDRESS, REPLY );
end  SF_GET_FILE;
  -----------


  ------------
  procedure  SFP_GET_FILE     ( WHERE             :POINT;
                                          PROMPT            :STRING;
                                          FILE_FILTER       :ADDRESS;
                                          NUM_TYPES         :SHORT;
                                          TYPE_LIST         :SF_TYPE_LIST;
                                          DLG_HOOK          :ADDRESS;
                                          REPLY             :out SF_REPLY;
                                          DLG_ID            :SHORT;
                                          FILTER_PROC       :ADDRESS )
  ------------
is
begin
  DIALOGUE( FALSE, WHERE, PROMPT, "", FILE_FILTER, NUM_TYPES, TYPE_LIST,
              DLG_HOOK, DLG_ID, FILTER_PROC, REPLY );
end  SFP_GET_FILE;
  ------------


begin
 ADR_TRACE := TRACE_ITEM'ADDRESS;
 if DISPATCH.INSTALLER_LES_IMPL then
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_STANDARD_FILE ) := STANDARD_FILE_TOC'ADDRESS;
 end if;
--======================================================================================================================
end  IMPL;
```

## 5d.5 MEMORY : la recherche d'un trou et la compaction

Les dialogues de Standard File allouent beaucoup de petits blocs (régions, listes, textes), puis un plus gros (16 576 bits). Au troisième dialogue, Ouvrir ou Enregistrer, l'allocateur s'arrêtait sur une erreur d'indice dans `ALLOCATION_DE_BLOC`, alors que la zone de Bonjour avait plus de 240 Ko libres. Il y avait trois défauts.

**La recherche d'un trou.** `TROU_DE_BLOCS_LIBRES` mesurait le premier trou libre rencontré, à partir de `IALLOC`, puis à partir du début, et abandonnait s'il était trop petit. Il ne regardait jamais les trous suivants, même un trou de plus de 250 Ko. Chaque petit trou laissé par une libération envoyait donc l'allocation à la compaction. La recherche continue maintenant jusqu'au premier trou assez grand.

`src/impl_sys/memory-impl.adb`, lignes 332–348 après le lot 5c. **Ancre :** `CHERCHE_LIBRE: puis la boucle, jusqu'à goto FIN; end if; (avant <<FIN_TENTATIVE>>)`

Bloc à remplacer :
```ada
      loop                                                   --| VOYONS SI LE BLOC EST LIBRE (AVEC PREPARATION AU CAS OÙ, ET CONTROLE SI ON PASSE LA FIN DE ZONE
        if B >= Z.all.EZ.ILIMIT then
          goto FIN_TENTATIVE; end if;                        --| SI LE BLOC COURANT EST PASSE AU DELA DU BLOC DE FIN DE ZONE FIN DE L'ESSAI
        TAILLE := BLK(B).PHY_HSIZE;                          --| LA TAILLE DU TROU SERA CELLE DE BAS SI LE BLOC EST EFFECTIVEMENT LIBRE
        exit when BLK(B).TYP = FREE_BLK;                     --| SI LE COURANT EST LIBRE
        B:= B + TAILLE;                                      --| SI LE COURANT EST NON LIBRE, PASSER AU BLOC SUIVANT ET REESSAYER
      end loop CHERCHE_LIBRE;
CUMUL_TROUS:
      loop                                                   --| BOUCLER POUR CUMULER LES LIBRES CONSECUTIFS
        F := B + TAILLE;                                     --| INDICE DU BLOC ANTICIPE DANS FRONT
        exit when (BLK(F).TYP /= FREE_BLK) or (F >= Z.all.EZ.ILIMIT);  --| LE BLOC SUIVANT EST NON LIBRE OU DEPASSE LA FIN DE ZONE, LE TROU NE VA PAS PLUS LOIN
        TAILLE := TAILLE + BLK(F).PHY_HSIZE;                 --| LE BLOC SUIVANT EST LIBRE, ACCROITRE LA TAILLE REPEREE, TRAITER LE BLOC LIBRE SUIVANT
      end loop CUMUL_TROUS;

      BLK(B).PHY_HSIZE:= TAILLE;                             --| RETAILLER LE BLOC BASE DU TROU
      if TAILLE > REQUIS then
        goto FIN; end if;                                    --| ON A TROUVE ASSEZ DE PLACE, ESSAI REUSSI
```
Bloc à insérer :
```ada
      loop                                                   --| LOT 5D : PARCOURIR LES BLOCS, MESURER CHAQUE TROU LIBRE RENCONTRE, S'ARRETER AU PREMIER ASSEZ GRAND
        if B >= Z.all.EZ.ILIMIT then
          goto FIN_TENTATIVE; end if;                        --| SI LE BLOC COURANT EST PASSE AU DELA DU BLOC DE FIN DE ZONE FIN DE L'ESSAI
        TAILLE := BLK(B).PHY_HSIZE;                          --| LA TAILLE DU TROU SERA CELLE DE BAS SI LE BLOC EST EFFECTIVEMENT LIBRE
        if BLK(B).TYP = FREE_BLK then                        --| LE COURANT EST LIBRE
CUMUL_TROUS:
          loop                                               --| BOUCLER POUR CUMULER LES LIBRES CONSECUTIFS
            F := B + TAILLE;                                 --| INDICE DU BLOC ANTICIPE DANS FRONT
            exit when F >= Z.all.EZ.ILIMIT or else BLK(F).TYP /= FREE_BLK;  --| LE BLOC SUIVANT DEPASSE LA FIN DE ZONE OU EST NON LIBRE, LE TROU NE VA PAS PLUS LOIN
            TAILLE := TAILLE + BLK(F).PHY_HSIZE;             --| LE BLOC SUIVANT EST LIBRE, ACCROITRE LA TAILLE REPEREE, TRAITER LE BLOC LIBRE SUIVANT
          end loop CUMUL_TROUS;
          BLK(B).PHY_HSIZE:= TAILLE;                         --| RETAILLER LE BLOC BASE DU TROU
          if TAILLE > REQUIS then
            goto FIN; end if;                                --| ON A TROUVE ASSEZ DE PLACE, ESSAI REUSSI
        end if;                                              --| TROU TROP PETIT OU BLOC PRIS : CONTINUER APRES LUI
        B:= B + TAILLE;                                      --| PASSER AU BLOC SUIVANT ET REESSAYER
      end loop CHERCHE_LIBRE;
```


**Le gain de la compaction.** `MAX_CHAMBER` n'était pas initialisé. Le gain rendu par `GAIN_PAR_COMPACTION` valait ce qui traînait là, ici les bits bas de l'adresse de la zone. `DECOUPEBLK` découpait alors un bloc d'une taille insensée.

`src/impl_sys/memory-impl.adb`, ligne 194 après le lot 5c. **Ancre :** `CUR_BLK_SIZE, MAX_CHAMBER, CHAMBER_SIZE :SHDRS;`

Bloc à remplacer :
```ada
  CUR_BLK_SIZE, MAX_CHAMBER, CHAMBER_SIZE         :SHDRS;
```
Bloc à insérer :
```ada
  CUR_BLK_SIZE, CHAMBER_SIZE  :SHDRS;
  MAX_CHAMBER                 :SHDRS    := 0;                --| LOT 5D : INITIALISE (SINON GAIN ALEATOIRE A LA PREMIERE COMPACTION REELLE)
```


**La chambre après compaction.** Une fois les blocs mobiles descendus, la place libérée au-dessus d'eux (la chambre) commence à `GND`. Seule sa taille y était écrite. Or `GND` tombe alors sur l'ancienne en-tête d'un bloc descendu, toujours marquée relogeable, ou au milieu de ses données. La chambre restait donc « prise ». À la compaction suivante, elle était déplacée à son tour, et le pointeur maître du bloc déjà descendu était réécrit avec une mauvaise adresse. L'en-tête libre est maintenant écrite en entier.

`src/impl_sys/memory-impl.adb`, ligne 200 après le lot 5c. **Ancre :** `if REAL_COMPACT then BLK(GND).PHY_HSIZE:= CHAMBER_SIZE; end if;`

Bloc à remplacer :
```ada
    if REAL_COMPACT then BLK(GND).PHY_HSIZE:= CHAMBER_SIZE; end if;  --| EN CAS DE COMPACTION EFFECTIVE, LA CHAMBRE HAUTE CHANGE DE TAILLE (ELLE CUMULE L'ESPACE LIBERE PAR LA COMPACTION VERS LE BAS)
```
Bloc à insérer :
```ada
    if REAL_COMPACT then                                     --| EN CAS DE COMPACTION EFFECTIVE, LA CHAMBRE HAUTE CHANGE DE TAILLE (ELLE CUMULE L'ESPACE LIBERE PAR LA COMPACTION VERS LE BAS)
      BLK(GND):= (                                           --| LOT 5D : UN EN-TETE LIBRE COMPLET. APRES UN DEPLACEMENT, GND TOMBE SUR L'ANCIENNE EN-TETE DU BLOC
                              TYP                 => FREE_BLK,  --| DESCENDU (RELOGEABLE) OU DANS SES DONNEES ; SEULE LA TAILLE Y ETAIT ECRITE : LA CHAMBRE RESTAIT
                              PHY_HSIZE           => CHAMBER_SIZE,  --| "PRISE" ET LA COMPACTION SUIVANTE LA DEPLACAIT EN RECRIVANT LE POINTEUR MAITRE DU BLOC DESCENDU
                              ATTRS               => (others => FALSE),
                              ESPACE_VIDE         => 0,
                              Z                   => null,
                              H_NEXT_FREE         => null,
                              ADATA               => NULL_ADDRESS
                              );
    end if;
```


Les deux défauts de la compaction ont été vérifiés par une application d'essai (non livrée). Elle alloue 120 blocs, en libère un sur deux, verrouille celui du milieu et appelle `MAX_MEM`. 59 blocs sont déplacés et les 15 000 valeurs sont intactes ; 150 blocs sont ensuite alloués et vérifiés. Le bloc du milieu est déverrouillé et deux blocs sur trois sont libérés. Une seconde compaction laisse alors 136 896 octets contigus sur 137 920 libres, sans valeur perdue. Avant la correction, la seconde compaction rendait un plus grand bloc nul, puis une `CONSTRAINT_ERROR`.

## 5d.6 FILES : le dossier parent

Standard File remonte le chemin par `ACCESS_FOLDER("::", F)`. Dans `TRANSLATE`, `"::"` appelait `GET_CAT_INFO("::")`, qui rappelait `TRANSLATE` sans fin : `STORAGE_ERROR`. Le parent est maintenant lu directement par le lien remontant du catalogue. À la racine, qui n'a pas de parent, `NAME_ERROR` est levée. Le `":"` final, qui suit `"::"`, partait de la base au lieu du dossier atteint.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1313 après le lot 5c. **Ancre :** `if PARTEND = PATH_NAME'LAST-1 then`

Bloc à remplacer :
```ada
      if PARTEND = PATH_NAME'LAST-1 then                     --| IL N'Y A NORMALEMENT PLUS QU'UN ":" EN FIN (CHEMIN DE DOSSIER)
```
Bloc à insérer :
```ada
        if PARTSTART = 0 or else PARTEND = PATH_NAME'LAST-1 then  --| IL N'Y A NORMALEMENT PLUS QU'UN ":" EN FIN (CHEMIN DE DOSSIER),
                                                             --| OU LE ":" FINAL APRES "::" (LOT 5D)
```

`src/impl_sys/kalinda-files-impl.adb`, lignes 1318–1320 après le lot 5c. **Ancre :** `RECHERCHE : KTKEY := (KEY_TYPE=>UP_LNK, IOWNER=>BASE.ID);`

Bloc à remplacer :
```ada
            RECHERCHE         : KTKEY   := (KEY_TYPE=>UP_LNK, IOWNER=>BASE.ID);
          begin
            CATTREES.BTFIND(  T         => VCB( BASE.VOL ).DSK_INFO.CATTREE,  --| ALLER CHERCHER LE LIEN REMONTANT (POUR L'ID DE PARENT)
```
Bloc à insérer :
```ada
          RECHERCHE : KTKEY := (KEY_TYPE=>UP_LNK, IOWNER=>FOLLOW.ID);  --| LOT 5D : LE DOSSIER ATTEINT (BASE AVANT, CE QUI
                                                             --| FAUSSAIT "::")
          begin
          CATTREES.BTFIND( T => VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,  --| ALLER CHERCHER LE LIEN REMONTANT (POUR L'ID DE PARENT)
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1326 après le lot 5c. **Ancre :** `FOLLOW := (BASE.VOL, KTL.IUP_OWNER);`

Bloc à remplacer :
```ada
            FOLLOW := (BASE.VOL, KTL.IUP_OWNER);
```
Bloc à insérer :
```ada
          FOLLOW := (FOLLOW.VOL, KTL.IUP_OWNER);
```

`src/impl_sys/kalinda-files-impl.adb`, lignes 1354–1358 après le lot 5c. **Ancre :** `when UPPART => : le declare de GET_CAT_INFO ( "::", FOLLOW )`

Bloc à remplacer :
```ada
      declare
        CI : CATINFO := GET_CAT_INFO ( "::", FOLLOW );       --| FAIRE UN GETCATINFO POUR OBTENIR LE FOLDER PARENT
      begin
        FOLLOW.ID := CI.IFOL;                                --| ALTERER LA BASE DE RECHERCHE
      end;
```
Bloc à insérer :
```ada
          if FOLLOW.ID = 1 then                              --| LOT 5D : LA RACINE N'A PAS DE PARENT. LE PARENT
            raise IO_EXCEPTIONS.NAME_ERROR;                  --| EST DONNE PAR LE LIEN REMONTANT (GET_CAT_INFO("::")
          end if;                                            --| RAPPELAIT TRANSLATE SANS FIN : STORAGE_ERROR)
          declare
            KTL               : KTLEAF;
            CLETROUVEE        : KTKEY;
          begin
            CATTREES.BTFIND(  T         => VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,
                                        KEY       => (KEY_TYPE=>UP_LNK, IOWNER=>FOLLOW.ID),
                                        TROUVEE => CLETROUVEE,
                                        DATA      => KTL
                                        );
            FOLLOW.ID := KTL.IUP_OWNER;                      --| ALTERER LA BASE DE RECHERCHE
          end;
```


## 5d.7 DIALOGS : un dialogue sans texte

`DRAW_DIALOG` renommait l'enregistrement d'édition de texte du dialogue dès sa déclaration. Le dialogue Ouvrir n'a aucun texte éditable : la poignée est nulle, et le `renames` faisait une erreur d'accès. Le renommage est remplacé par l'accès direct, dans les branches qui ne servent que s'il y a un texte. C'est aussi la règle du projet : pas de `renames` du contenu d'une poignée à travers des allocations.

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 673 après le lot 5c. **Ancre :** `TER : TE_REC renames D.TEXT_H.all.all.E;`

Bloc à remplacer :
```ada
  TER               : TE_REC  renames D.TEXT_H.all.all.E;
```
Bloc à insérer :
```ada
                                                             --| LOT 5D : PLUS DE renames DE D.TEXT_H.all.all.E,
                                                             --| NUL DANS UN DIALOGUE SANS TEXTE (STANDARD FILE)
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 706–720 après le lot 5c. **Ancre :** `SAVEVIEW := TER.VIEW_RECT; (première occurrence)`

Bloc à remplacer :
```ada
            SAVEVIEW := TER.VIEW_RECT;                       --| GARER LES RECTANGLES CARACTERISTIQUES
            SAVEDEST := TER.DEST_RECT;
            SAVE_SEL_START := TER.SEL_START;
            SAVE_SEL_END := TER.SEL_END;
          end if;
          TE_SET_TEXT ( TO_STRING_HDL ( T(NI).H ), D.TEXT_H );  --| REMPLACER LE TEXTE DANS LE TE_REC
          TER.VIEW_RECT := BOX;                              --| REPLACER LES RECTANGLES CARACTERITIQUES
          TER.DEST_RECT := BOX;
        else                                                 --| L'ITEM TRACE EST CELUI EN ACTIVITE
          if  STRS."/="( SAVETEXT, null )  then
            TE_SET_TEXT ( SAVETEXT, D.TEXT_H );              --| REMETTRE LE TEXTE DU CHAMP ACTIF
            TER.VIEW_RECT := SAVEVIEW;                       --| REMETTRE LES RECTANGLES CARACTERITIQUES DU CHAMP ACTIF
            TER.DEST_RECT := SAVEDEST;
            TER.SEL_START := SAVE_SEL_START;
            TER.SEL_END := SAVE_SEL_END;
```
Bloc à insérer :
```ada
            SAVEVIEW := D.TEXT_H.all.all.E.VIEW_RECT;        --| GARER LES RECTANGLES CARACTERISTIQUES
            SAVEDEST := D.TEXT_H.all.all.E.DEST_RECT;
            SAVE_SEL_START := D.TEXT_H.all.all.E.SEL_START;
            SAVE_SEL_END := D.TEXT_H.all.all.E.SEL_END;
          end if;
          TE_SET_TEXT ( TO_STRING_HDL ( T(NI).H ), D.TEXT_H );  --| REMPLACER LE TEXTE DANS LE TE_REC
          D.TEXT_H.all.all.E.VIEW_RECT := BOX;               --| REPLACER LES RECTANGLES CARACTERITIQUES
          D.TEXT_H.all.all.E.DEST_RECT := BOX;
        else                                                 --| L'ITEM TRACE EST CELUI EN ACTIVITE
          if  STRS."/="( SAVETEXT, null )  then
            TE_SET_TEXT ( SAVETEXT, D.TEXT_H );              --| REMETTRE LE TEXTE DU CHAMP ACTIF
            D.TEXT_H.all.all.E.VIEW_RECT := SAVEVIEW;        --| REMETTRE LES RECTANGLES CARACTERITIQUES DU CHAMP ACTIF
            D.TEXT_H.all.all.E.DEST_RECT := SAVEDEST;
            D.TEXT_H.all.all.E.SEL_START := SAVE_SEL_START;
            D.TEXT_H.all.all.E.SEL_END := SAVE_SEL_END;
```

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 726 après le lot 5c. **Ancre :** `RCADRE : RECT := TER.VIEW_RECT;`

Bloc à remplacer :
```ada
            RCADRE  : RECT    := TER.VIEW_RECT;              --| PRENDRE LE RECTANGLE D'AFFICHAGE
```
Bloc à insérer :
```ada
            RCADRE  : RECT    := D.TEXT_H.all.all.E.VIEW_RECT;  --| PRENDRE LE RECTANGLE D'AFFICHAGE
```

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 734 après le lot 5c. **Ancre :** `TE_UPDATE ( TER.VIEW_RECT, D.TEXT_H );`

Bloc à remplacer :
```ada
        TE_UPDATE  ( TER.VIEW_RECT, D.TEXT_H );              --| L'AFFICHER
```
Bloc à insérer :
```ada
        TE_UPDATE  ( D.TEXT_H.all.all.E.VIEW_RECT, D.TEXT_H );  --| L'AFFICHER
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 756–759 après le lot 5c. **Ancre :** `TE_SET_TEXT ( SAVETEXT, D.TEXT_H ); puis les quatre lignes TER.`

Bloc à remplacer :
```ada
    TER.VIEW_RECT := SAVEVIEW;                               --| AINSI QUE LES RECTANGLES CARACTERISTIQUES
    TER.DEST_RECT := SAVEDEST;
    TER.SEL_START := SAVE_SEL_START;
    TER.SEL_END := SAVE_SEL_END;
```
Bloc à insérer :
```ada
    D.TEXT_H.all.all.E.VIEW_RECT := SAVEVIEW;                --| AINSI QUE LES RECTANGLES CARACTERISTIQUES
    D.TEXT_H.all.all.E.DEST_RECT := SAVEDEST;
    D.TEXT_H.all.all.E.SEL_START := SAVE_SEL_START;
    D.TEXT_H.all.all.E.SEL_END := SAVE_SEL_END;
```


## 5d.8 Bonjour

Le menu Fichier gagne « Ouvrir... » et « Enregistrer sous... ». Ouvrir lit la première ligne d'un document TEXT. Enregistrer écrit la ligne du document courant, ou une salutation, dans un document TEXT de Bonjour (créateur `BJOR`). Le nom proposé est « Salutation », ou « Copie de » suivi du nom du document. Un fichier remplacé est d'abord détruit.

`src/appli/bonjour.adb`, lignes 15–17 après le lot 5c. **Ancre :** `with UNCHECKED_CONVERSION;`

Bloc à remplacer :
```ada
--        UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).

with UNCHECKED_CONVERSION;
```
Bloc à insérer :
```ada
--        UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).
--        LOT 5D : FICHIER, OUVRIR... (SF_GET_FILE, DOCUMENTS TEXT) ET ENREGISTRER SOUS... (SF_PUT_FILE) : LA LIGNE
--        DU DOCUMENT (OU UNE LIGNE DE SALUTATION) EST ECRITE DANS UN DOCUMENT TEXT DE BONJOUR (CREATEUR BJOR).

with UNCHECKED_CONVERSION, SYSTEM;
```

`src/appli/bonjour.adb`, ligne 27 après le lot 5c. **Ancre :** `CADRE : constant RECT := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 320`

Bloc à remplacer :
```ada
  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 320 ) );
```
Bloc à insérer :
```ada
  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 338 ) );
```

`src/appli/bonjour.adb`, ligne 37 après le lot 5c. **Ancre :** `procedure LIS is new FILES.INPUT( CHARACTER );`

Bloc à remplacer :
```ada
  procedure LIS                         is new FILES.INPUT( CHARACTER );
```
Bloc à insérer :
```ada
  procedure LIS                         is new FILES.INPUT( CHARACTER );
  procedure ECRIS             is new FILES.OUTPUT( CHARACTER );
```

`src/appli/bonjour.adb`, lignes 64–95 après le lot 5c (32 lignes, voir le patch). **Ancre :** `LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e." );`

Bloc à insérer à la place :
```ada
    LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e." );
    LIGNE( 162, "Commande-O : ouvrir, Commande-S : enregistrer." );
    if NB_DOCS = 0 then
      LIGNE( 192, "Aucun document." );
    else
      LIGNE( 192, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 210, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_FICHIER ( NOM :FILNAM; DOSSIER :FILES.FOLDER ) is  --| LA PREMIERE LIGNE D'UN DOCUMENT (LOT 5D : COMMUNE
    F                         : FILES.FILE_TYPE;             --| AUX DOCUMENTS RECUS ET A OUVRIR...)
    C                         : CHARACTER;
  begin
    DOC_NOM      := NOM;
    DOC_LONGUEUR := 0;
    FILES.OPEN( F, FILES.IN_FILE, ":" & NOM.S( 1 .. NATURAL( NOM.LEN ) ), "", DOSSIER );
    while DOC_LONGUEUR < DOC_TEXTE'LAST and DOC_LONGUEUR < FILES.SIZE( F ) loop
      LIS( F, C );
      exit when C = ASCII.LF;
      DOC_LONGUEUR := DOC_LONGUEUR + 1;
      DOC_TEXTE( DOC_LONGUEUR ) := C;
    end loop;
    FILES.CLOSE( F );
  end LIS_FICHIER;


  procedure OUVRIR is                                        --| LOT 5D : LE DIALOGUE STANDARD D'OUVERTURE, LES
    use STANDARD_FILE;                                       --| DOCUMENTS TEXT SEULEMENT
    REPONSE                   : SF_REPLY;
  begin
    SF_GET_FILE( ( H=> 0, V=> 0 ), "", SYSTEM.NULL_ADDRESS, 1, ( others => "TEXT" ), SYSTEM.NULL_ADDRESS, REPONSE );
    if REPONSE.GOOD then
      LIS_FICHIER( REPONSE.F_NAME, REPONSE.F_FOLDER );
      NB_DOCS := 1;
    end if;
  end OUVRIR;


  procedure ENREGISTRER is                                   --| LOT 5D : LE DIALOGUE STANDARD D'ENREGISTREMENT ;
    use STANDARD_FILE;                                       --| UN FICHIER REMPLACE EST D'ABORD DETRUIT, PUIS LE
    REPONSE                   : SF_REPLY;                    --| DOCUMENT EST ECRIT (TYPE TEXT, CREATEUR BJOR)
    SALUT           : constant STRING   := "Bonjour de Kalinda.";
  begin
    if NB_DOCS = 0 then
      SF_PUT_FILE( ( H=> 0, V=> 0 ), "Enregistrer le texte sous :", "Salutation", SYSTEM.NULL_ADDRESS, REPONSE );
    else
      SF_PUT_FILE( ( H=> 0, V=> 0 ), "Enregistrer le texte sous :",
                   "Copie de " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) ), SYSTEM.NULL_ADDRESS, REPONSE );
    end if;
    if not REPONSE.GOOD then
      return;
    end if;
    if NB_DOCS = 0 then
      DOC_TEXTE( 1 .. SALUT'LENGTH ) := SALUT;
      DOC_LONGUEUR := SALUT'LENGTH;
    end if;
    declare
      NOM           : constant STRING   := ":" & REPONSE.F_NAME.S( 1 .. NATURAL( REPONSE.F_NAME.LEN ) );
      DOSSIER       : FILES.FOLDER                := REPONSE.F_FOLDER;
      F             : FILES.FILE_TYPE;
      FI            : FILES.FINFO;
    begin
      if REPONSE.REPLACING then
        FILES.CAT_DELETE( NOM, DOSSIER );
      end if;
      FILES.CREATE( NOM, DOSSIER );
      FILES.OPEN( F, FILES.OUT_FILE, NOM, "", DOSSIER );
      for I in 1 .. DOC_LONGUEUR loop
        ECRIS( F, DOC_TEXTE( I ) );
      end loop;
      ECRIS( F, ASCII.LF );
      FILES.CLOSE( F );
      FILES.GET_F_INFO( NOM, DOSSIER, FI );
      FI.FILETYPE := "TEXT";
      FI.CREATOR  := "BJOR";
      FILES.SET_F_INFO( NOM, DOSSIER, FI );
      FILES.FLUSH_VOL( FILES.PARVOL( DOSSIER ) );
    end;
    DOC_NOM := REPONSE.F_NAME;
    NB_DOCS := 1;
  end ENREGISTRER;


  procedure LIS_DOCUMENTS is                                 --| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE                             : APP_MESSAGE       renames MESSAGE_RECU;  --| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC                                 : APP_FILE;          --| MARQUES TRAITES
  begin
    COUNT_APP_FILES( MESSAGE, NB_DOCS );
    for I in 1 .. NB_DOCS loop
      GET_APP_FILES( I, DOC );
        if I = 1 then
          LIS_FICHIER( DOC.F_NAME, DOC.F_FOLDER );
        end if;
```

`src/appli/bonjour.adb`, lignes 101–107 après le lot 5c. **Ancre :** `procedure COMMANDE ( C :MENUS.COORD ) is`

Bloc à remplacer :
```ada
  procedure COMMANDE ( C :MENUS.COORD ) is                   --| FICHIER, QUITTER : FIN NORMALE
    use MENUS;
  begin
    if C.MI = MENU_FICHIER and C.LI = 1 then
      FINI := TRUE;
    end if;
    HILITE_MENU( 0 );
```
Bloc à insérer :
```ada
  procedure COMMANDE ( C :MENUS.COORD ) is                   --| FICHIER : OUVRIR..., ENREGISTRER SOUS... (LOT 5D),
    use MENUS;                                               --| QUITTER (FIN NORMALE)
  begin
    HILITE_MENU( 0 );
    if C.MI = MENU_FICHIER then
      case C.LI is
        when 1 => OUVRIR;
        when 2 => ENREGISTRER;
        when 4 => FINI := TRUE;
        when others => null;
      end case;
      if not FINI then
        SET_PORT( PORT_OF( W ) );
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
      end if;
    end if;
```

`src/appli/bonjour.adb`, ligne 151 après le lot 5c. **Ancre :** `MENUS.APPEND_MENU( FICHIER, "Quitter/Q" );`

Bloc à remplacer :
```ada
  MENUS.APPEND_MENU( FICHIER, "Quitter/Q" );
```
Bloc à insérer :
```ada
  MENUS.APPEND_MENU( FICHIER, "Ouvrir.../O;Enregistrer sous.../S;#;Quitter/Q" );
```


## Essais

| Essai | Résultat |
|---|---|
| `fichiers` (nouveau) | une Note posée dans `Papiers`. Ouvrir à la racine ; double-clic sur `Papiers` ; le chemin déroulé y remonte ; `Lettre` choisie et ouverte. Enregistrer propose « Copie de Lettre », « Reponse » tapé est écrit. Un second Enregistrer sous le même nom demande « Remplacer ? », et OK remplace. Ouvrir liste `Reponse` ; le bouton Bureau montre le volume ; Annuler, Quitter. Le volume refermé et rouvert montre `Reponse` avec l'icône des documents de Bonjour |
| Ouvrir puis Annuler, six fois de suite | sans erreur, sans compaction (le défaut de MEMORY apparaissait au troisième) |
| compaction (application d'essai) | voir 5d.5 |
| les 32 scénarios | vivants, sans exception du système (seulement les arrêts voulus de Bonjour sur la touche E) ; `arret` et `barres` : code 0 |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec |
| cibles | X11, framebuffer, IDE, Bonjour et Horloge construits |

## Ce qui reste

- Pas de bouton « Éjecter » : un volume s'éjecte depuis le Bureau.
- Une fenêtre du Bureau déjà ouverte ne montre pas un fichier qu'une application vient d'y enregistrer ; il faut la refermer et la rouvrir.
- `SHOW_WINDOW` d'un dialogue créé invisible ne le trace qu'en partie ; la cause, dans le Window Manager, reste à trouver. Les modèles de Standard File sont donc visibles dès leur création.
- L'alerte « Remplacer ? » est placée d'après son modèle, en haut à gauche, et non au-dessus du dialogue.
- Une application ne peut toujours pas **refuser** l'arrêt (l'« Annuler » d'un dialogue « Enregistrer ? »).
