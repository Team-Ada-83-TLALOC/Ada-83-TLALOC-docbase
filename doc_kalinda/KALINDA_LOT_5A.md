# KALINDA — Lot 5a : plusieurs programmes à la fois

Base : lot 4c. Patch : `KALINDA_LOT_5A.patch` (`git diff -M lot4c lot5`), 19 fichiers (+830 / −424 lignes), dont 4 fichiers nouveaux (`jeton.ads`, `jeton.adb`, `horloge.adb`, `horloge.pbm`).

Les numéros de ligne se rapportent à l'état après le lot 4c. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les modules entiers sont `jeton.ads`, `jeton.adb`, `kalinda-segment_loader-impl.adb` (réécrit) et `horloge.adb`. Sont seulement dans le patch : `scripts/essai_x11.sh` (pose de l'Horloge, scénario `multiprogramme`) et `doc/KALINDA_APPLICATIONS.md` (nouveau paragraphe 6, « Plusieurs applications à la fois »).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5A.patch`.

## Objet

Le modèle choisi est celui de MultiFinder (1987) : **coopératif**. Chaque programme garde sa tâche Ada, mais une seule tâche à la fois est dans la Toolbox. Elle cède la place quand elle demande un événement et qu'il n'y en a pas pour elle.

| | Lot 4c | Lot 5a |
|---|---|---|
| `LAUNCH` | revient à la fin de l'application ; le Bureau attend | revient aussitôt : l'application passe devant, le Bureau continue derrière |
| Programmes ouverts | le Bureau et une application | le Bureau et jusqu'à 8 applications |
| Arrière-plan | — | les programmes derrière reçoivent les événements nuls et les mises à jour : l'Horloge avance |
| Changer de premier plan | — | clic dans une fenêtre d'un autre programme, ou dans le bureau ; menu des programmes |
| Menu des programmes | `"Bureau"`, sans ligne | titre : le programme devant ; lignes : les autres, du plus récemment quitté au plus ancien |
| Fin d'une application | le Bureau reprend la main, et une alerte signale l'exception | relevée par le Bureau après chaque événement (`GET_EXITED`) ; le programme quitté le plus récemment revient devant |
| Éteindre | arrêt | refusé tant qu'un programme est ouvert |
| Démonstration | Bonjour | Bonjour et **Horloge** |

![Horloge lancée, Bureau devant, menu des programmes, Éteindre refusé, trois programmes, fin de l'Horloge, exception dans Bonjour](KALINDA_LOT_5A_multiprogramme.png)

La console du scénario `multiprogramme`. L'Horloge, lancée la première, finit avant Bonjour, qui s'arrête sur l'exception voulue (touche E) :
```
SEGMENT_LOADER : Horloge LANCE, ZONE DE 128 KO
SEGMENT_LOADER : Bonjour LANCE, ZONE DE 256 KO
SEGMENT_LOADER : Horloge TERMINE, NORMAL_EXIT, ZONE DE 128 KO, …
SEGMENT_LOADER : Bonjour TERMINE, CONSTRAINT_ERROR_RAISED, ZONE DE 256 KO, …
```

## Le déroulement

```
  Bureau (tient le jeton)                  Horloge (sa tâche PROGRAMME)
  double-clic -> LAUNCH
      fiche, zone, globales, tâche  ---->  DEMARRE ; JETON.PRENDRE (attend)
      SET_FRONT_PROGRAM( Horloge )
      retour : NORMAL_EXIT
  GET_NEXT_EVENT : rien pour le Bureau
      JETON.RENDRE  ------------------->   prend le jeton : INIT, PRINCIPAL
      attente (un top au plus)             NEW_WINDOW, GET_NEXT_EVENT : rien
                                           JETON.RENDRE, attente
      JETON.PRENDRE  <-----------------
  ...                                      ... (événement nul : l'heure)
                                           fin de PRINCIPAL : FINAL, fenêtres,
                                           QUITTE (premier plan rendu), RENDRE
  après l'événement : GET_EXITED
      zone, globales, tâche, bibliothèque libérées ; alerte si exception
```

`JETON.PRENDRE( T )` fait de `T` la tâche courante du noyau (`SET_CUR_TSK`) et rétablit sa zone, notée dans ses globales. `JETON.RENDRE` y range la zone courante. Ainsi chaque programme retrouve, à chaque reprise, sa zone, ses globales, son port et son fichier de ressources.

Il n'y a pas de préemption. Un programme qui calcule longtemps sans appeler `GET_NEXT_EVENT`, ou qui fait `delay`, arrête tous les autres. C'était aussi le cas sous MultiFinder. `WAIT_NEXT_EVENT`, qui laisse dire combien de temps on veut dormir, viendra au lot 5b.

## 5a.1 Le jeton

Le gardien est une tâche Ada qui part « tenu par le Bureau » : il attend d'abord `LIBERER`, puis alterne `DEMANDER` et `LIBERER`. Les alternatives `terminate` laissent finir le système à l'arrêt.

`src/hide/jeton.ads` (module entier) :

```ada
--        JETON                         LE JETON TOOLBOX (LOT 5A)
--
--        PLUSIEURS PROGRAMMES TOURNENT, CHACUN DANS SA TACHE ADA, MAIS LE TOOLBOX N'EST PAS REENTRANT : SES GLOBALES
--        (CUR_TSK, LA ZONE COURANTE, LES GLOBALES PAR TACHE) DESIGNENT UN SEUL PROGRAMME A LA FOIS. SEUL LE DETENTEUR DU
--        JETON APPELLE LE TOOLBOX. LE JETON EST RENDU DANS GET_NEXT_EVENT QUAND IL N'Y A RIEN A TRAITER, ET REPRIS
--        AVANT D'EN REVENIR : C'EST LE PARTAGE COOPERATIF DE MULTIFINDER. LES DEMANDES SONT SERVIES DANS L'ORDRE.
--        AU DEMARRAGE, LE BUREAU LE DETIENT SANS L'AVOIR DEMANDE : LE PREMIER APPEL ATTENDU EST RENDRE.

with KALINDA;

                    package                       JETON                         is

  procedure PRENDRE           ( T :KALINDA.NOYAU.TSK );      --| ATTENDRE LE JETON, PUIS CUR_TSK := T ET LA ZONE
                                                             --| COURANTE DE T
  procedure RENDRE;                                          --| NOTER LA ZONE COURANTE DE CUR_TSK, RENDRE LE JETON

end                 JETON;
```

`src/hide/jeton.adb` (module entier) :

```ada
--        JETON                         LE JETON TOOLBOX (LOT 5A) : UNE TACHE GARDIENNE, DEMANDES SERVIES DANS L'ORDRE D'ARRIVEE

with KALINDA, MEMORY, GLOBALES;
use  KALINDA;

                    package body                  JETON                         is

  task GARDIEN is
    entry DEMANDER;
    entry LIBERER;
  end GARDIEN;

  task body GARDIEN is                                       --| PRIS AU DEPART (PAR LE BUREAU) : D'ABORD LIBERER,
  begin                                                      --| PUIS DEMANDER ET LIBERER TOUR A TOUR ; TERMINABLE
    loop                                                     --| A L'ARRET DU SYSTEME
      select
        accept LIBERER;
      or
        terminate;
      end select;
      select
        accept DEMANDER;
      or
        terminate;
      end select;
    end loop;
  end GARDIEN;


  procedure PRENDRE ( T :KALINDA.NOYAU.TSK ) is
    use MEMORY;
  begin
    GARDIEN.DEMANDER;
    NOYAU.SET_CUR_TSK( T );
    if GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.CUR_ZONE /= NO_ZONE then  --| LA ZONE OU IL ALLOUE
      SET_ZONE( GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.CUR_ZONE );
    end if;
  end PRENDRE;


  procedure RENDRE is
  begin
    GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.CUR_ZONE := MEMORY.GET_ZONE;
    GARDIEN.LIBERER;
  end RENDRE;

end                 JETON;
```

## 5a.2 L'interface et les globales

Le Segment Loader gagne deux routines, entrées 8 et 9 de sa table. `SET_FRONT_PROGRAM` sert au Bureau, aux menus et aux événements ; `GET_EXITED` au Bureau.

`src/api/kalinda.ads`, lignes 1949–1950 après le lot 4c. **Ancre :** `--| SA ZONE ET SES GLOBALES, ET REND LA MAIN A SA FIN : LE BUREAU`

Bloc à remplacer :
```ada
                                                             --| SA ZONE ET SES GLOBALES, ET REND LA MAIN A SA FIN : LE BUREAU
                                                             --| RESTE RESIDENT (INSIDE MACINTOSH : LAUNCH NE REVIENT PAS)
```
Bloc à insérer :
```ada
                                                             --| SA ZONE ET SES GLOBALES, ET LE MET AU PREMIER PLAN ; REVIENT
                                                             --| AUSSITOT (LOT 5A, COMME LE _Launch DE MULTIFINDER) : NORMAL_EXIT
                                                             --| VEUT DIRE LANCE ; UN PROGRAMME DEJA LANCE PASSE AU PREMIER PLAN
```

`src/api/kalinda.ads`, ligne 1960 après le lot 4c. **Ancre :** `procedure SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ); (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure SET_FRONT_PROGRAM ( T :NOYAU.TSK );              --| LOT 5A : LE PROGRAMME DE LA TACHE T (OU LE BUREAU)
                                                             --| PASSE AU PREMIER PLAN : SES FENETRES DEVANT, LE MENU
                                                             --| DES PROGRAMMES REFAIT
  procedure GET_EXITED                  ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );  --| LE BUREAU RELEVE UN PROGRAMME TERMINE : IL EST LIBERE
                                                             --| (ZONE, BLOCS, BIBLIOTHEQUE) ; RESULT DIT COMMENT IL A FINI

```


Les relais :

`src/api_bdy/kalinda-segment_loader.adb`, ligne 9 après le lot 4c. **Ancre :** `subtype SEGMENT_LOADER_TOC is DISPATCH.TOC ( 0..7 );`

Bloc à remplacer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..7 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```
Bloc à insérer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..9 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```

`src/api_bdy/kalinda-segment_loader.adb`, ligne 121 après le lot 4c. **Ancre :** `pragma INLINE( SET_APP_MEMORY_SIZE ); (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

procedure SET_FRONT_PROGRAM ( T :NOYAU.TSK ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_FRONT_PROGRAM ( T :NOYAU.TSK );
  pragma INTERFACE ( ADA, JMP_SET_FRONT_PROGRAM ); for JMP_SET_FRONT_PROGRAM use at JMP_TBL( 8 );

begin JMP_SET_FRONT_PROGRAM ( T ); end SET_FRONT_PROGRAM;
pragma INLINE( SET_FRONT_PROGRAM );


--______________________________________________________________________________________________________________________

procedure GET_EXITED ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_GET_EXITED ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );
  pragma INTERFACE ( ADA, JMP_GET_EXITED ); for JMP_GET_EXITED use at JMP_TBL( 9 );

begin JMP_GET_EXITED ( NAME, RESULT, FOUND ); end GET_EXITED;
pragma INLINE( GET_EXITED );


```


`GLOBALES` tient la table des programmes lancés, lue par le menu des programmes et par Éteindre, et le numéro de version qui fait refaire ce menu. Les globales de chaque tâche notent un passage d'un plan à l'autre à signaler.

`src/hide/globales.ads`, ligne 30 après le lot 4c. **Ancre :** `CARET_MENU_STOPPED :BOOLEAN; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  NB_PROGRAMMES_MAX           : constant                    := 8;  --| LES PROGRAMMES LANCES (LOT 5A), TENUS PAR LE SEGMENT
  type PROGRAMME_CONNU                  is record            --| LOADER, LUS PAR LE MENU DES PROGRAMMES ; LE BUREAU
                                          T                 : NOYAU.TSK         := NOYAU.NO_TSK;  --| (FINDER_TSK) N'Y EST PAS
                                          NOM               : TYPES.FILNAM;
                                        end record;
  PROGRAMMES                            : array( 1 .. NB_PROGRAMMES_MAX ) of PROGRAMME_CONNU;
  VERSION_PROGRAMMES                    : NATURAL           := 0;  --| CHANGE A CHAQUE LANCEMENT, FIN OU COMMUTATION

```

`src/hide/globales.ads`, ligne 61 après le lot 4c. **Ancre :** `NEXT_INTERACTABLE : NOYAU.TSK := NOYAU.NO_TSK;`

Bloc à remplacer :
```ada
                                NEXT_INTERACTABLE : NOYAU.TSK         := NOYAU.NO_TSK;
```
Bloc à insérer :
```ada
                                NEXT_INTERACTABLE : NOYAU.TSK         := NOYAU.NO_TSK;
                                VERS_ARRIERE_PLAN : BOOLEAN := FALSE;  --| PASSAGE EN ARRIERE OU EN AVANT PLAN A SIGNALER
                                VERS_AVANT_PLAN   : BOOLEAN := FALSE;  --| PAR LE PROCHAIN GET_NEXT_EVENT DE LA TACHE (LOT 5A)
```


Les deux champs nouveaux sont ajoutés aux agrégats de globales, celui du système, celui du Bureau et celui de l'IDE :

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 36 après le lot 4c. **Ancre :** `NEXT_INTERACTABLE => NOYAU.NO_TSK`

Bloc à remplacer :
```ada
                                        NEXT_INTERACTABLE   => NOYAU.NO_TSK
```
Bloc à insérer :
```ada
                                        NEXT_INTERACTABLE   => NOYAU.NO_TSK,
                                        VERS_ARRIERE_PLAN   => FALSE,  --| LOT 5A
                                        VERS_AVANT_PLAN     => FALSE
```

`src/finder/finder_code.adb`, ligne 41 après le lot 4c. **Ancre :** `NEXT_INTERACTABLE => NOYAU.NO_TSK`

Bloc à remplacer :
```ada
                              NEXT_INTERACTABLE   => NOYAU.NO_TSK
```
Bloc à insérer :
```ada
                              NEXT_INTERACTABLE   => NOYAU.NO_TSK,
                              VERS_ARRIERE_PLAN   => FALSE,  --| LOT 5A
                              VERS_AVANT_PLAN     => FALSE
```

`src/ide/ide_code.adb`, ligne 47 après le lot 4c. **Ancre :** `NEXT_INTERACTABLE => NOYAU.NO_TSK`

Bloc à remplacer :
```ada
                              NEXT_INTERACTABLE   => NOYAU.NO_TSK
```
Bloc à insérer :
```ada
                              NEXT_INTERACTABLE   => NOYAU.NO_TSK,
                              VERS_ARRIERE_PLAN   => FALSE,  --| LOT 5A
                              VERS_AVANT_PLAN     => FALSE
```


## 5a.3 Le Segment Loader

Le module est réécrit. Une **fiche** par programme lancé (`FICHES`, 8 au plus) note :
- son état (`LIBRE`, `EN_COURS`, `TERMINE`) ;
- sa tâche du noyau, son bloc programme, ses globales, sa zone et ses points d'entrée ;
- son nom et son dossier ;
- sa taille et la place libre avant lui ;
- ses documents et son message ;
- sa tâche Ada et son résultat.

- **`LAUNCH`** commence par chercher le programme parmi les fiches en cours. S'il est déjà lancé, il passe devant et les documents sont ignorés. Sinon, `LAUNCH` charge la bibliothèque, prend la zone dans la zone origine (la taille souhaitée, sinon la minimale) et crée les globales, la tâche du noyau, le bloc programme et la tâche Ada `PROGRAMME`. Puis il lui donne son numéro de fiche (`DEMARRE`), la met au premier plan et revient avec `NORMAL_EXIT`. Les échecs (`LOAD_FAILED`, `NOT_ENOUGH_MEMORY`) restent immédiats.
- **La tâche `PROGRAMME`** attend le jeton, ouvre la partie ressources `#Nom`, puis appelle `INIT`, `PRINCIPAL` et `FINAL`. Les exceptions sont traduites en résultat, et `EXIT_TO_SHELL` lève `FIN_DEMANDEE`, attrapée ici. Ensuite elle ferme les fenêtres oubliées et la partie ressources, appelle `QUITTE` et rend le jeton.
- **`QUITTE`** marque la fiche `TERMINE` et retire le programme de la table. S'il était devant, le programme le plus récemment quitté (ou le Bureau) passe devant ; sinon il quitte la chaîne de l'arrière-plan et le menu est refait.
- **`SET_FRONT_PROGRAM`** retire de la chaîne de l'arrière-plan (`INTERACTABLES`) le nouveau et l'ancien programme du premier plan, puis remet l'ancien en tête s'il vit encore. Les deux passages sont notés dans les globales des deux tâches. Les fenêtres du nouveau passent devant, et le menu des programmes est refait au tracé de la barre.
- **`GET_EXITED`** est appelé par le Bureau, qui tient le jeton. Pour une fiche `TERMINE` dont la tâche Ada est finie, il libère tout : tâche du noyau, bloc programme, zone, globales, documents, tâche Ada, bibliothèque. Il écrit la trace de la console et rend le nom et le résultat.

`CHEMIN_HOTE`, `PRINCIPAL_DE`, `LIS_TAILLE`, `APP_MEMORY_SIZE` et `SET_APP_MEMORY_SIZE` sont inchangés.

`src/impl_sys/kalinda-segment_loader-impl.adb` (module entier) :

```ada
--        1           2           3           4             5           6           7           8             9           10          11          12
--
--        SEGMENT_LOADER                LANCEMENT DES PROGRAMMES (LOT 4A ; INSIDE MACINTOSH II-53, "THE SEGMENT LOADER")
--
--        UN PROGRAMME EST LANCE DEPUIS UN FICHIER DE TYPE APPL. SA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE, DE LA
--        BIBLIOTHEQUE QUI LE CONTIENT (appli_x86_64_X11/libNOM.so) ; NOM EST SON PROGRAMME PRINCIPAL.
--
--        LOT 4B : LA TAILLE DE LA ZONE VIENT DE LA RESSOURCE DE TAILLE (SIZE -1) DE LA PARTIE RESSOURCES DU PROGRAMME,
--        "#NOM", QUI EST OUVERTE PENDANT TOUTE SA VIE COMME SON FICHIER DE RESSOURCES COURANT ; LES DOCUMENTS DONNES PAR
--        SET_APP_FILES AVANT LAUNCH LUI SONT TRANSMIS (COUNT_APP_FILES, GET_APP_FILES, CLR_APP_FILES).
--
--        LOT 5A : PLUSIEURS PROGRAMMES A LA FOIS, COMME AVEC MULTIFINDER. LAUNCH, APPELE PAR LE BUREAU :
--          - CHARGE LA BIBLIOTHEQUE (CHARGEUR_HOTE), PREND SA ZONE DANS LA ZONE ORIGINE, LUI DONNE UN BLOC PROGRAMME, UN
--            BLOC DE TACHE ET SES GLOBALES, LE NOTE DANS UNE FICHE ET DANS GLOBALES.PROGRAMMES ;
--          - DEMARRE SA TACHE ADA, LE MET AU PREMIER PLAN (SET_FRONT_PROGRAM) ET REVIENT AUSSITOT.
--        LA TACHE DU PROGRAMME ATTEND LE JETON TOOLBOX (JETON), OUVRE SA PARTIE RESSOURCES ET EXECUTE LE PROGRAMME ; IL REND
--        LE JETON CHAQUE FOIS QUE GET_NEXT_EVENT N'A RIEN POUR LUI. A SA FIN (NORMALE, PAR EXIT_TO_SHELL OU SUR EXCEPTION),
--        ELLE RETIRE SES FENETRES, FERME SA PARTIE RESSOURCES, PASSE LE PREMIER PLAN AU PROGRAMME SUIVANT S'IL L'AVAIT,
--        MARQUE SA FICHE TERMINEE ET REND LE JETON. LE BUREAU RELEVE ENSUITE LES PROGRAMMES TERMINES (GET_EXITED) : SA
--        ZONE, SES BLOCS ET SES GLOBALES SONT RENDUS ET SA BIBLIOTHEQUE DECHARGEE, DANS LE CONTEXTE DU BUREAU.

with TEXT_IO, IO_EXCEPTIONS, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE, JETON;

separate( KALINDA.SEGMENT_LOADER )
--======================================================================================================================

                              package body                            IMPL                          is

--======================================================================================================================

  use TYPES, MEMORY, FILES, NOYAU, WINDOWS;

  function  LAUNCH            ( NAME :STRING; FROM_FOLDER :FOLDER )             return LAUNCH_RESULT;  --| (0)
  procedure EXIT_TO_SHELL;                                   --| (1)
  procedure SET_APP_FILES     ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );  --| (2)
  procedure COUNT_APP_FILES   ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );  --| (3)
  procedure GET_APP_FILES     ( INDEX :POSITIVE; THE_FILE :out APP_FILE );  --| (4)
  procedure CLR_APP_FILES     ( INDEX :POSITIVE );           --| (5)
  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| (6)
  procedure SET_APP_MEMORY_SIZE         ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );  --| (7)
  procedure SET_FRONT_PROGRAM ( T :TSK );                    --| (8)
  procedure GET_EXITED                  ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );  --| (9)

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..9 ) := (  --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS,
                                          SET_APP_FILES'ADDRESS,      COUNT_APP_FILES'ADDRESS,
                                          GET_APP_FILES'ADDRESS,      CLR_APP_FILES'ADDRESS,
                                          APP_MEMORY_SIZE'ADDRESS,    SET_APP_MEMORY_SIZE'ADDRESS,
                                          SET_FRONT_PROGRAM'ADDRESS,  GET_EXITED'ADDRESS
                                          );

  type DOCUMENTS_REF                    is access APP_FILE_LIST;
  DOCS_A_DONNER                         : DOCUMENTS_REF               := null;  --| SET_APP_FILES : POUR LE PROCHAIN LAUNCH
  MESSAGE_A_DONNER            : APP_MESSAGE                 := APP_OPEN;

  FIN_DEMANDEE                          : exception;         --| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE

  task type PROGRAMME                   is                   --| UNE TACHE ADA PAR PROGRAMME LANCE ; SON NUMERO
    entry DEMARRE ( NUMERO :POSITIVE );                      --| EST CELUI DE SA FICHE
  end PROGRAMME;

  type PROGRAMME_REF                    is access PROGRAMME;

  type ETAT_PROGRAMME                   is ( LIBRE, EN_COURS, TERMINE );
  type FICHE                            is record            --| UN PROGRAMME LANCE (LOT 5A ; LE MEME NUMERO DANS
                                          ETAT              : ETAT_PROGRAMME    := LIBRE;  --| GLOBALES.PROGRAMMES)
                                          T                 : TSK                         := NO_TSK;
                                          P                 : PROG;
                                          G                 : GLOBALES.APROG_TASK_GLOBS;
                                          Z                 : ZONE;
                                          E                 : CHARGEUR_HOTE.POINTS_D_ENTREE;
                                          NOM               : FILNAM;
                                          DOSSIER : FOLDER;
                                          TAILLE  : LONG;
                                          LIBRE_AVANT       : SBYTES;  --| ZONE ORIGINE AVANT LE LANCEMENT (TRACE)
                                          DOCS              : DOCUMENTS_REF;
                                          MESSAGE : APP_MESSAGE;
                                          TACHE             : PROGRAMME_REF;
                                          RESULTAT          : LAUNCH_RESULT;
                                        end record;
  FICHES                      : array( 1 .. GLOBALES.NB_PROGRAMMES_MAX ) of FICHE;

  procedure LIBERE            is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
  procedure LIBERE_DOCS                 is new UNCHECKED_DEALLOCATION( APP_FILE_LIST, DOCUMENTS_REF );
  procedure LIBERE_TACHE      is new UNCHECKED_DEALLOCATION( PROGRAMME, PROGRAMME_REF );
  package   TAILLES           is new HANDLES( SIZE_RES );    --| LA RESSOURCE DE TAILLE, TYPEE
  procedure LIS                         is new INPUT( CHARACTER );
  function  EN_ADRESSE                  is new UNCHECKED_CONVERSION( ZONE, SYSTEM.ADDRESS );  --| UNE ZONE EST UN BLOC FIXE DE SA ZONE MERE


--______________________________________________________________________________________________________________________

  function FICHE_DE ( T :TSK ) return NATURAL is             --| LA FICHE D'UN PROGRAMME EN COURS (0 SI T N'EN EST
  begin                                                      --| PAS UN : LE BUREAU, PAR EXEMPLE)
    for N in FICHES'RANGE loop
      if FICHES( N ).ETAT = EN_COURS and then FICHES( N ).T = T then
        return N;
      end if;
    end loop;
    return 0;
  end FICHE_DE;


  procedure RETIRE_DE_LA_CHAINE ( T :TSK ) is                --| T QUITTE LA CHAINE DES PROGRAMMES EN ARRIERE-PLAN
    PREC                      : TSK                         := NO_TSK;  --| (INTERACTABLES, DU PLUS RECEMMENT QUITTE AU PLUS
    L                                   : TSK                         := GLOBALES.INTERACTABLES;  --| ANCIEN)
  begin
    while L /= NO_TSK loop
      if L = T then
        if PREC = NO_TSK then
          GLOBALES.INTERACTABLES := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
        else
          GLOBALES.GLOBS( GADR( PREC ) ).all.NEXT_INTERACTABLE := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
        end if;
        GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE := NO_TSK;
        return;
      end if;
      PREC := L;
      L := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
    end loop;
  end RETIRE_DE_LA_CHAINE;


  procedure QUITTE ( N :POSITIVE; R :LAUNCH_RESULT ) is      --| FIN DU PROGRAMME DE LA FICHE N, DANS SA TACHE ET
    T                                   : constant TSK                := FICHES( N ).T;  --| AVEC LE JETON : IL SORT DES PROGRAMMES CONNUS ;
  begin                                                      --| S'IL ETAIT AU PREMIER PLAN, LE PLUS RECEMMENT
    FICHES( N ).RESULTAT := R;                               --| QUITTE (OU LE BUREAU) Y PASSE
    FICHES( N ).ETAT     := TERMINE;
    GLOBALES.PROGRAMMES( N ).T := NO_TSK;
    if GLOBALES.INTERACTIVE_TSK = T then
      if GLOBALES.INTERACTABLES /= NO_TSK then
        SET_FRONT_PROGRAM( GLOBALES.INTERACTABLES );
      else
        SET_FRONT_PROGRAM( GLOBALES.FINDER_TSK );
      end if;
    else
      RETIRE_DE_LA_CHAINE( T );
      GLOBALES.VERSION_PROGRAMMES := GLOBALES.VERSION_PROGRAMMES + 1;
      MENUS.DRAW_MENU_BAR;
    end if;
  end QUITTE;


--______________________________________________________________________________________________________________________

  task body PROGRAMME is
    N                                   : POSITIVE;
    R                                   : LAUNCH_RESULT               := NORMAL_EXIT;
    RF_PROG                             : FILE_TYPE;         --| SA PARTIE RESSOURCES, OUVERTE POUR LUI
    RES_OUVERTE                         : BOOLEAN           := FALSE;
  begin
    accept DEMARRE ( NUMERO :POSITIVE ) do
      N := NUMERO;
    end DEMARRE;
    JETON.PRENDRE( FICHES( N ).T );                          --| LE BUREAU LE REND A SON PROCHAIN GET_NEXT_EVENT

    begin                                                    --| SA PARTIE RESSOURCES DEVIENT SON FICHIER DE
      RESOURCES.OPEN_RES_FILE( RF_PROG,                      --| RESSOURCES COURANT (DANS SES GLOBALES ; SA CARTE
                               FICHES( N ).NOM.S( 1 .. NATURAL( FICHES( N ).NOM.LEN ) ),  --| EST DANS SA ZONE)
                               FICHES( N ).DOSSIER );
      RES_OUVERTE := TRUE;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;
    end;

    declare
      procedure INIT;                                                           pragma INTERFACE( ADA, INIT );
                                                                                for INIT use at FICHES( N ).E.INIT;
      procedure PRINCIPAL;                                            pragma INTERFACE( ADA, PRINCIPAL );
                                                                                for PRINCIPAL use at FICHES( N ).E.PRINCIPAL;
      procedure FINAL;                                                          pragma INTERFACE( ADA, FINAL );
                                                                                for FINAL use at FICHES( N ).E.FINAL;
    begin
      begin
        INIT;                                                --| ELABORATION
        PRINCIPAL;                                           --| LE PROGRAMME
      exception
        when FIN_DEMANDEE     => null;                       --| EXIT_TO_SHELL
        when CONSTRAINT_ERROR => R := CONSTRAINT_ERROR_RAISED;
        when PROGRAM_ERROR    => R := PROGRAM_ERROR_RAISED;
        when STORAGE_ERROR    => R := STORAGE_ERROR_RAISED;
        when TASKING_ERROR    => R := TASKING_ERROR_RAISED;
        when others           => R := OTHER_EXCEPTION_RAISED;
      end;
      begin
        FINAL;                                               --| FINALISATION ; CHEZ GNAT, LE RUNTIME COMMUN
      exception                                              --| N'EST QUE DECOMPTE, PAS FINALISE
        when others => null;
      end;
    end;

    begin                                                    --| SES FENETRES RESTEES OUVERTES : FRONT_WINDOW NE
      for K in 1 .. 64 loop                                  --| REND QUE CELLES DE LA TACHE COURANTE ; SA PARTIE
        exit when FRONT_WINDOW = NO_WINDOW;                  --| RESSOURCES, SAUF S'IL L'A FERMEE LUI-MEME
        declare
          W                             : WINDOW            := FRONT_WINDOW;
        begin
          DISPOSE_WINDOW( W );
        end;
      end loop;
      if RES_OUVERTE and then IS_OPEN( RF_PROG ) then
        RESOURCES.CLOSE_RES_FILE( RF_PROG );
      end if;
    exception
      when others => null;
    end;

    begin
      QUITTE( N, R );
    exception
      when others => null;
    end;
    JETON.RENDRE;                                            --| LE BUREAU LE RELEVERA (GET_EXITED)
  end PROGRAMME;


--______________________________________________________________________________________________________________________

  function CHEMIN_HOTE ( NOM :STRING; DOSSIER :FOLDER ) return STRING is  --| LA PARTIE DONNEES DU FICHIER APPL
    F                                   : FILE_TYPE;
  begin
    OPEN( F, IN_FILE, ":" & NOM, "", DOSSIER );
    declare
      S                                 : STRING( 1 .. SIZE( F ) );
      L                                 : NATURAL           := 0;
    begin
      for I in S'RANGE loop
        LIS( F, S( I ) );
        exit when S( I ) = ASCII.LF or S( I ) = ASCII.NUL;
        L := I;
      end loop;
      CLOSE( F );
      return S( 1 .. L );
    end;
  end CHEMIN_HOTE;


--______________________________________________________________________________________________________________________

  function PRINCIPAL_DE ( CHEMIN :STRING ) return STRING is  --| .../libNOM.so -> nom
    D                                   : NATURAL           := CHEMIN'FIRST;
    F                                   : NATURAL           := CHEMIN'LAST;
  begin
    for I in CHEMIN'RANGE loop
      if CHEMIN( I ) = '/' then D := I + 1; end if;
    end loop;
    if F - D + 1 > 3 and then CHEMIN( F - 2 .. F ) = ".so" then F := F - 3; end if;
    if F - D + 1 > 3 and then CHEMIN( D .. D + 2 ) = "lib" then D := D + 3; end if;
    declare
      N                                 : STRING( 1 .. F - D + 1 )    := CHEMIN( D .. F );
    begin
      for I in N'RANGE loop
        if N( I ) in 'A' .. 'Z' then
          N( I ) := CHARACTER'VAL( CHARACTER'POS( N( I ) ) + 32 );
        end if;
      end loop;
      return N;
    end;
  end PRINCIPAL_DE;


--______________________________________________________________________________________________________________________

  procedure LIS_TAILLE ( NAME :STRING; FROM_FOLDER :FOLDER; PREFEREE, MINIMALE :out LONG ) is  --| LA RESSOURCE DE TAILLE DE LA PARTIE RESSOURCES
    RF                                  : FILE_TYPE;         --| DU PROGRAMME ; DEFAULT_APP_MEMORY SANS ELLE
    H                                   : MEMORY.HDL;
    P, M                      : LONG                        := DEFAULT_APP_MEMORY;
  begin
    begin
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR =>  --| PAS DE PARTIE RESSOURCES
        PREFEREE := P; MINIMALE := M;
        return;
    end;
    H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
    if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF then  --| LA SIENNE (LA RECHERCHE CONTINUE SINON DANS
      declare                                                --| LES AUTRES FICHIERS OUVERTS)
        S                     : constant SIZE_RES := TAILLES.TO_HDL( H ).all.all.O;
      begin
        if S.PREFERRED_SIZE > 0 then
          P := S.PREFERRED_SIZE;
        end if;
        if S.MINIMUM_SIZE > 0 and S.MINIMUM_SIZE <= P then
          M := S.MINIMUM_SIZE;
        else
          M := P;
        end if;
      end;
    end if;
    RESOURCES.CLOSE_RES_FILE( RF );
    PREFEREE := P; MINIMALE := M;
  end LIS_TAILLE;



--______________________________________________________________________________________________________________________
                                                             --| (0)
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
begin
  for I in FICHES'RANGE loop                                 --| DEJA LANCE : IL PASSE AU PREMIER PLAN (LES
    if FICHES( I ).ETAT = EN_COURS                           --| DOCUMENTS SONT IGNORES)
       and then FICHES( I ).NOM.S( 1 .. NATURAL( FICHES( I ).NOM.LEN ) ) = NAME
       and then FICHES( I ).DOSSIER = FROM_FOLDER then
      LIBERE_DOCS( DOCS_A_DONNER );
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
    LIBERE_DOCS( DOCS_A_DONNER );
    return NOT_ENOUGH_MEMORY;
  end if;

  declare                                                    --| LE FICHIER APPL ILLISIBLE PROPAGE
    CHEMIN                              : constant STRING   := CHEMIN_HOTE( NAME, FROM_FOLDER );  --| NAME_ERROR, USE_ERROR OU END_ERROR
  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CHEMIN & ")" );
    E := CHARGEUR_HOTE.CHARGE( CHEMIN, PRINCIPAL_DE( CHEMIN ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      LIBERE_DOCS( DOCS_A_DONNER );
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
          LIBERE_DOCS( DOCS_A_DONNER );
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;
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
          VERS_AVANT_PLAN               => FALSE
          );
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );  --| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );                      --| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then                          --| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    LIBERE_DOCS( DOCS_A_DONNER );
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


--______________________________________________________________________________________________________________________
                                                             --| (1)
          procedure           EXIT_TO_SHELL                 is

begin
  if FICHE_DE( CUR_TSK ) /= 0 then                           --| SANS EFFET HORS D'UN PROGRAMME LANCE
    raise FIN_DEMANDEE;                                      --| ARRETEE PAR LA TACHE DU PROGRAMME, APRES
  end if;                                                    --| SES PROPRES TRAITE-EXCEPTIONS EVENTUELS

end       EXIT_TO_SHELL;


--______________________________________________________________________________________________________________________
                                                             --| (2)
          procedure           SET_APP_FILES                 ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

begin                                                        --| LE BUREAU, AVANT LAUNCH ; LA LISTE EST
  LIBERE_DOCS( DOCS_A_DONNER );                              --| RECOPIEE, INDICEE A PARTIR DE 1
  MESSAGE_A_DONNER := MESSAGE;
  if DOCUMENTS'LENGTH > 0 then
    DOCS_A_DONNER := new APP_FILE_LIST( 1 .. DOCUMENTS'LENGTH );
    DOCS_A_DONNER.all := DOCUMENTS;
  end if;

end       SET_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (3)
          procedure           COUNT_APP_FILES               ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

  N                                     : constant NATURAL  := FICHE_DE( CUR_TSK );  --| LES DOCUMENTS DU PROGRAMME APPELANT (LOT 5A :
begin                                                        --| CHACUN LES SIENS)
  MESSAGE := APP_OPEN;
  COUNT   := 0;
  if N /= 0 then
    MESSAGE := FICHES( N ).MESSAGE;
    if FICHES( N ).DOCS /= null then
      COUNT := FICHES( N ).DOCS'LENGTH;
    end if;
  end if;

end       COUNT_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (4)
          procedure           GET_APP_FILES                 ( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

  N                                     : constant NATURAL  := FICHE_DE( CUR_TSK );
begin
  if N = 0 or else FICHES( N ).DOCS = null or else INDEX > FICHES( N ).DOCS'LAST then
    raise CONSTRAINT_ERROR;
  end if;
  THE_FILE := FICHES( N ).DOCS( INDEX );

end       GET_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (5)
          procedure           CLR_APP_FILES                 ( INDEX :POSITIVE ) is

  N                                     : constant NATURAL  := FICHE_DE( CUR_TSK );  --| INSIDE MACINTOSH : LE TYPE DU DOCUMENT
begin                                                        --| TRAITE EST MIS A ZERO
  if N /= 0 and then FICHES( N ).DOCS /= null and then INDEX <= FICHES( N ).DOCS'LAST then
    FICHES( N ).DOCS( INDEX ).F_TYPE := ( others => ASCII.NUL );
  end if;

end       CLR_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (6)
          function            APP_MEMORY_SIZE               ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG is

  P, M                                  : LONG;
begin
  LIS_TAILLE( NAME, FROM_FOLDER, P, M );
  return P;

end       APP_MEMORY_SIZE;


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



--______________________________________________________________________________________________________________________
                                                             --| (8)
          procedure           SET_FRONT_PROGRAM   ( T :TSK ) is

  ANCIEN                      : constant TSK                := GLOBALES.INTERACTIVE_TSK;  --| LOT 5A. L'ANCIEN PREMIER PLAN PASSE EN TETE DE LA
begin                                                        --| CHAINE DES PROGRAMMES EN ARRIERE-PLAN (S'IL VIT
  if T = NO_TSK or else T = ANCIEN                           --| ENCORE) ; CHACUN RECEVRA SON EVENEMENT DE PASSAGE
     or else ( T /= GLOBALES.FINDER_TSK and then FICHE_DE( T ) = 0 ) then  --| (EN_ARRIERE_PLAN, EN_AVANT_PLAN). LES FENETRES DE
    return;                                                  --| T PASSENT DEVANT, LE MENU DES PROGRAMMES EST REFAIT
  end if;
  RETIRE_DE_LA_CHAINE( T );
  RETIRE_DE_LA_CHAINE( ANCIEN );                             --| (JAMAIS DEUX FOIS DANS LA CHAINE)
  if ANCIEN /= NO_TSK and then ( ANCIEN = GLOBALES.FINDER_TSK or else FICHE_DE( ANCIEN ) /= 0 ) then
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.NEXT_INTERACTABLE := GLOBALES.INTERACTABLES;
    GLOBALES.INTERACTABLES := ANCIEN;
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.VERS_ARRIERE_PLAN := TRUE;
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.VERS_AVANT_PLAN   := FALSE;
  end if;
  GLOBALES.INTERACTIVE_TSK := T;
  GLOBALES.GLOBS( GADR( T ) ).all.VERS_AVANT_PLAN   := TRUE;
  GLOBALES.GLOBS( GADR( T ) ).all.VERS_ARRIERE_PLAN := FALSE;
  WINDOWS.INTERACTIVE_TSK_WINS_IN_FRONT;
  GLOBALES.VERSION_PROGRAMMES := GLOBALES.VERSION_PROGRAMMES + 1;
  MENUS.DRAW_MENU_BAR;

end       SET_FRONT_PROGRAM;


--______________________________________________________________________________________________________________________
                                                             --| (9)
          procedure           GET_EXITED                    ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN ) is

begin                                                        --| LOT 5A. APPELE PAR LE BUREAU APRES CHAQUE
  FOUND := FALSE;                                            --| EVENEMENT : UN PROGRAMME TERMINE DONT LA TACHE
  for N in FICHES'RANGE loop                                 --| EST FINIE EST LIBERE ICI, DANS LE CONTEXTE DU
    if FICHES( N ).ETAT = TERMINE and then FICHES( N ).TACHE.all'TERMINATED then  --| BUREAU, QUI DETIENT LE JETON
      declare
        F                     : FICHE                       renames FICHES( N );
      begin
        DISPOSE_TSK( F.T );
        DISPOSE_PROG( F.P );
        DISPOS_PTR( EN_ADRESSE( F.Z ) );                     --| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
        LIBERE( F.G );                                       --| ZONE EST RENDU AVEC ELLE
        LIBERE_DOCS( F.DOCS );
        LIBERE_TACHE( F.TACHE );
        CHARGEUR_HOTE.DECHARGE( F.E );
        TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & F.NOM.S( 1 .. NATURAL( F.NOM.LEN ) ) & " TERMINE, "
                          & LAUNCH_RESULT'IMAGE( F.RESULTAT ) & ", ZONE DE" & LONG'IMAGE( F.TAILLE / 1024 )
                          & " KO, ZONE ORIGINE :" & SBYTES'IMAGE( F.LIBRE_AVANT ) & " ->"
                          & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) ) & " OCTETS LIBRES" );
        NAME   := F.NOM;
        RESULT := F.RESULTAT;
        FOUND  := TRUE;
        F.ETAT := LIBRE;
        F.T    := NO_TSK;
      end;
      return;
    end if;
  end loop;

end       GET_EXITED;


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;  --| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end       IMPL;                                              --| DANS LA TABLE DES TOCS DU SYSTEME
```

## 5a.4 Les événements

Il y a quatre changements dans `kalinda-events-impl.adb`.

1. **Passages de plan.** Un passage noté dans les globales de la tâche courante est rendu comme `EN_ARRIERE_PLAN` ou `EN_AVANT_PLAN` (les *suspend* et *resume* de MultiFinder). L'ancien code les faisait passer par la file d'événements, avec `START_EVENT` et une commutation faite par la tâche qui les retirait.
2. **Activations.** Elles vont à la tâche de la fenêtre (la tâche courante), qu'elle soit devant ou derrière.
3. **La file système.** Le masque d'un programme en arrière-plan est restreint aux événements non interactifs : le masque calculé existait, mais il n'était pas employé. Les événements disque sont pour le Bureau seul. `EVENT_AVAIL` n'explore plus que par `OS_EVENT_AVAIL` : il retirait l'événement, comme `GET_NEXT_EVENT`. Enfin, un clic dans la fenêtre d'un autre programme, ou dans le bureau pour un programme, fait passer ce programme (ou le Bureau) devant, et il est consommé, comme sous MultiFinder.
4. **L'attente.** Quand il n'y a rien, `GET_NEXT_EVENT` rend le jeton le temps de l'attente, puis le reprend.

`src/impl_sys/kalinda-events-impl.adb`, ligne 5 après le lot 4c. **Ancre :** `with GLOBALES, MOUSE_DRVR, ASM_CODE;`

Bloc à remplacer :
```ada
with GLOBALES, MOUSE_DRVR, ASM_CODE;
```
Bloc à insérer :
```ada
with GLOBALES, MOUSE_DRVR, ASM_CODE, JETON;
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 393 après le lot 4c. **Ancre :** `E := NIL_EVENT; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  declare                                                    --| PASSAGE EN ARRIERE PLAN OU EN AVANT PLAN NOTE PAR
    G               : constant GLOBALES.APROG_TASK_GLOBS    := GLOBALES.GLOBS( GADR( NOYAU.CUR_TSK ) );  --| SET_FRONT_PROGRAM (LOT 5A : LES SUSPEND ET RESUME
  begin                                                      --| DE MULTIFINDER)
    if G.all.VERS_ARRIERE_PLAN and then EN_ARRIERE_PLAN / M then
      E := ( EN_ARRIERE_PLAN, 0, null, T, PT, CUR_MODIFIERS );
      if GET then
        G.all.VERS_ARRIERE_PLAN := FALSE;
      end if;
      return;
    elsif G.all.VERS_AVANT_PLAN and then EN_AVANT_PLAN / M then
      E := ( EN_AVANT_PLAN, 0, null, T, PT, CUR_MODIFIERS );
      if GET then
        G.all.VERS_AVANT_PLAN := FALSE;
      end if;
      return;
    end if;
  end;

```

`src/impl_sys/kalinda-events-impl.adb`, ligne 398 après le lot 4c. **Ancre :** `if CUR_TSK_DEACTIVE = INTERACTIVE_TSK then`

Bloc à remplacer :
```ada
    if CUR_TSK_DEACTIVE = INTERACTIVE_TSK then               --| S'IL Y A UNE DESACTIVATION ELLE EST PRIORITAIRE
```
Bloc à insérer :
```ada
    if CUR_TSK_DEACTIVE = NOYAU.CUR_TSK then                 --| S'IL Y A UNE DESACTIVATION ELLE EST PRIORITAIRE ; ELLE VA A LA TACHE DE LA FENETRE, INTERACTIVE OU NON (LOT 5A)
```

`src/impl_sys/kalinda-events-impl.adb`, ligne 416 après le lot 4c. **Ancre :** `elsif CUR_TSK_ACTIVATE = INTERACTIVE_TSK then`

Bloc à remplacer :
```ada
    elsif CUR_TSK_ACTIVATE = INTERACTIVE_TSK then            --| S'IL Y A UNE ACTIVATION ELLE EST SECONDAIREMENT PRIORITAIRE
```
Bloc à insérer :
```ada
    elsif CUR_TSK_ACTIVATE = NOYAU.CUR_TSK then              --| S'IL Y A UNE ACTIVATION ELLE EST SECONDAIREMENT PRIORITAIRE
```

`src/impl_sys/kalinda-events-impl.adb`, lignes 448–467 après le lot 4c. **Ancre :** `RETIRE_OU_DISPO_APPLICATION … declare M_SPECIFIC : EVENT_MASK := M; (le bloc de la file système)`

Bloc à remplacer :
```ada
  declare
    M_SPECIFIC      : EVENT_MASK        := M;
  begin
    if NOYAU.CUR_TSK /= INTERACTIVE_TSK then
      M_SPECIFIC := NON_INTERACTIVES;
    end if;
    GET_OS_EVENT( M, E );                                    --| EXPLORATION OU RETRAIT (ATTENTE POSSIBLE)
    if E.WHAT /= NULL_EVENT then

--| EVENEMENTS INTERNES

      if E.WHAT = START_EVENT then                           --| LA TACHE QUI PREND CE MESSAGE S'EST VU DONNER LE FLUX INTERACTIF PAR _LAUNCH
        INTERACTIVE_TSK := CANDIDATE_INTERACTIVE;            --| LA TACHE INTERACTIVE (LA PRESENTE) EST RETIREE DU FLUX INTERACTIF ET REMPLACEE PAR LA CANDIDATE DONNEE PAR _FINDWINDOW OU ORDRE DE COMMUTATION
      elsif E.WHAT = EN_ARRIERE_PLAN then                    --| L'ELEMENT PRIS EST UN MESSAGE DE PASSAGE EN ARRIERE PLAN (POSTE PAR _FINDWINDOW OU PAR LE MENU PROGRAMME)
        GLOBALES.GLOBS( GADR( INTERACTIVE_TSK ) ).all.NEXT_INTERACTABLE := INTERACTABLES;
        INTERACTABLES := INTERACTIVE_TSK;
        INTERACTIVE_TSK := CANDIDATE_INTERACTIVE;            --| LA TACHE INTERACTIVE (LA PRESENTE) EST RETIREE DU FLUX INTERACTIF ET REMPLACEE PAR LA CANDIDATE DONNEE PAR _FINDWINDOW OU ORDRE DE COMMUTATION
      elsif E.WHAT = EN_AVANT_PLAN then                      --| LA TACHE QUI PREND CE MESSAGE S'EST VU DONNER LE FLUX INTERACTIF
        INTERACTIVE_TSK := CANDIDATE_INTERACTIVE;            --| LA TACHE INTERACTIVE (LA PRESENTE) EST RETIREE DU FLUX INTERACTIF ET REMPLACEE PAR LA CANDIDATE DONNEE PAR _FINDWINDOW OU ORDRE DE COMMUTATION
        WINDOWS.INTERACTIVE_TSK_WINS_IN_FRONT;
```
Bloc à insérer :
```ada
  declare                                                    --| LOT 5A : UN PROGRAMME EN ARRIERE-PLAN NE PREND NI
    M_SPECIFIC      : EVENT_MASK        := M;                --| LA SOURIS NI LE CLAVIER (LE MASQUE CALCULE N'ETAIT PAS
  begin                                                      --| EMPLOYE) ; LES DISQUES SONT POUR LE BUREAU SEUL. LES
    if NOYAU.CUR_TSK /= INTERACTIVE_TSK then                 --| PASSAGES D'UN PLAN A L'AUTRE NE SONT PLUS DES
      M_SPECIFIC := M_SPECIFIC and NON_INTERACTIVES;         --| MESSAGES DE LA FILE : SET_FRONT_PROGRAM LES NOTE
    end if;                                                  --| DANS LES GLOBALES DES TACHES (PLUS HAUT)
    if NOYAU.CUR_TSK /= FINDER_TSK then
      M_SPECIFIC( DISK_EVENT ) := FALSE;
    end if;
    if GET then                                              --| RETRAIT POUR GET_NEXT_EVENT, EXPLORATION SEULE POUR
      GET_OS_EVENT( M_SPECIFIC, E );                         --| EVENT_AVAIL (L'EVENEMENT ETAIT RETIRE DANS LES DEUX
    else                                                     --| CAS)
      OS_EVENT_AVAIL( M_SPECIFIC, E );
    end if;
    if E.WHAT /= NULL_EVENT then
      if GET and then E.WHAT = MOUSE_DOWN then               --| UN CLIC DANS LA FENETRE D'UN AUTRE PROGRAMME, OU (POUR
        declare                                              --| UN PROGRAMME) DANS LE BUREAU : CELUI-CI PASSE AU
          W                   : WINDOWS.WINDOW;              --| PREMIER PLAN, ET LE CLIC EST CONSOMME, COMME DANS
          P                   : WINDOWS.WIN_ZONE;            --| MULTIFINDER (FIND_WINDOW NOTE LA CANDIDATE)
        begin
          WINDOWS.FIND_WINDOW( E.WHERE, W, P );
          if P = WINDOWS.IN_SYS_WIN or else ( P = WINDOWS.IN_DESK and NOYAU.CUR_TSK /= FINDER_TSK ) then
            SEGMENT_LOADER.SET_FRONT_PROGRAM( CANDIDATE_INTERACTIVE );
            E := NIL_EVENT;
          end if;
        end;
```

`src/impl_sys/kalinda-events-impl.adb`, lignes 488–493 après le lot 4c. **Ancre :** `GET_NEXT_EVENT … RETIRE_OU_DISPO_APPLICATION( MASK, E, TRUE );`

Bloc à remplacer :
```ada
  if E.WHAT = NULL_EVENT then                                --| RIEN A TRAITER :
    select
      EXCLUSIVITE.ATTENDRE;                                  --| ATTENDRE QU'UN EVENEMENT SOIT POSTE,
    or
      delay ATTENTE_AU_REPOS;                                --| AU PLUS UN TOP (TACHES DE FOND DE L'APPLICATION : TE_IDLE ...)
    end select;
```
Bloc à insérer :
```ada
  if E.WHAT = NULL_EVENT then                                --| RIEN A TRAITER : LE JETON TOOLBOX EST RENDU LE
    declare                                                  --| TEMPS DE L'ATTENTE, LES AUTRES PROGRAMMES TOURNENT,
      T             : constant NOYAU.TSK          := NOYAU.CUR_TSK;  --| PUIS REPRIS (LOT 5A)
    begin
      JETON.RENDRE;
      select
        EXCLUSIVITE.ATTENDRE;                                --| ATTENDRE QU'UN EVENEMENT SOIT POSTE,
      or
        delay ATTENTE_AU_REPOS;                              --| AU PLUS UN TOP (TACHES DE FOND DE L'APPLICATION : TE_IDLE ...)
      end select;
      JETON.PRENDRE( T );
    end;
```


## 5a.5 Les fenêtres

`FIND_WINDOW` ne commute plus. Il rend `IN_SYS_WIN` pour un point dans la fenêtre d'une autre tâche, et note cette tâche comme candidate (`CANDIDATE_INTERACTIVE`). Pour un programme, un point dans le bureau désigne le Bureau. La commutation est faite par `GET_NEXT_EVENT` sur un vrai clic : le Bureau appelle aussi `FIND_WINDOW` pendant un tirage, où il ne faut rien changer. `COMMUTE_PAR_TSK`, qui cherchait le rang du programme pour un appel au menu des programmes resté en commentaire, est retiré.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1096–1117 après le lot 4c. **Ancre :** `procedure COMMUTE_PAR_TSK ( COMMUTE_TSK :TSK ) is`

Bloc à remplacer :
```ada
--|       PROCEDURE COMMUTE_PAR_TSK
procedure COMMUTE_PAR_TSK ( COMMUTE_TSK :TSK ) is
  NUMORDRE                    : SHORT   := 1;
  LT                : NOYAU.TSK         := GLOBALES.INTERACTABLES;
begin
  if COMMUTE_TSK /= GLOBALES.CANDIDATE_INTERACTIVE then
    while LT /= COMMUTE_TSK loop                             --| PARCOURIR LA LISTE JUSQU'A TROUVER
      NUMORDRE := NUMORDRE + 1;
      LT := GLOBALES.GLOBS( GADR( LT ) ).NEXT_INTERACTABLE;
    end loop;
--MENUS.COMMUTE_PAR_NUMERO_AU_MENU_PROG( COMMUTE_TSK, NUMORDRE );                                             --| FAIRE LA COMMUTATION COMME SI L'ON AVAIT CHOISI AU MENU PROGRAMME
  end if;
end;
--|#################################################################################################
--|       PROCEDURE FIND_WINDOW
procedure FIND_WINDOW ( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE ) is
  FE                : WINS.HDL          := WIN_LIST;
  COMMUTE_TSK                 : NOYAU.TSK;
  LIEU              : WIN_ZONE;
  use GLOBALES;
begin
  if THE_PT.V <= MBAR_HEIGHT+1 then                          --| DANS LES 20 PREMIERES LIGNES : INMENUBAR
```
Bloc à insérer :
```ada
--|       PROCEDURE FIND_WINDOW
procedure FIND_WINDOW ( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE ) is  --| LOT 5A : UN POINT DANS LA FENETRE D'UNE AUTRE TACHE
  FE                : WINS.HDL          := WIN_LIST;         --| REND IN_SYS_WIN, ET LE BUREAU (POUR UN PROGRAMME)
  LIEU              : WIN_ZONE;                              --| IN_DESK ; CETTE TACHE, OU LE BUREAU, DEVIENT LA
  use GLOBALES;                                              --| CANDIDATE_INTERACTIVE. LA COMMUTATION EST FAITE PAR
begin                                                        --| GET_NEXT_EVENT SUR UN VRAI CLIC : PAS ICI, CAR LE
  if THE_PT.V <= MBAR_HEIGHT+1 then                          --| BUREAU APPELLE AUSSI FIND_WINDOW PENDANT UN TIRAGE
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1122–1145 après le lot 4c. **Ancre :** `FIND_WINDOW … WHICH_WINDOW := null;`

Bloc à remplacer :
```ada
  WHICH_WINDOW := null;                                      --| SI LE POINT N'EST DANS AUCUNE FENETRE, ON REND NULL
  PART := IN_DESK;                                           --| HYPOTHESE : LE POINT EST DANS LE BUREAU (SUREMENT VRAI SI PAS DE FENETRE)
  while FE /= null loop
    LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
    PART := LIEU;
    if LIEU /= IN_DESK then                                  --| LE POINT TOMBE DANS LA FENETRE
      if  FE.all.all.O.OWNER = NOYAU.CUR_TSK  then           --| SI LA FENETRE APPARTIENT A LA TACHE COURANTE
        WHICH_WINDOW := WINDOW(FE);                          --| RENDRE LA FENETRE ET TERMINER
        return;
      else                                                   --| C'EST UNE AUTRE TACHE QUI S'OCCUPE DE LA FENETRE
        COMMUTE_TSK := FE.all.all.O.OWNER;                   --| ON DOIT LA CHERCHER DANS LA LISTE DES TACHES QUI PEUVENT INTERAGIR
        goto  COMMUTATIONSURCLIQUE;
      end if;
    else
      FE:= FE.all.all.NEXT;                                  --| LE POINT N'EST PAS DANS CETTE FENETRE, PASSER A LA SUIVANTE
    end if;
  end loop;
--| ON A CLIQUE DANS LE BUREAU
  if  NOYAU.CUR_TSK = FINDER_TSK  then                       --| SI LE FINDER EST DEJA ACTIF
    return;                                                  --| RIEN A FAIRE QUE DE DIRE QUE L'ON EST DANS LE BUREAU
  end if;
  COMMUTE_TSK := FINDER_TSK;                                 --| SINON COMMUTER AU FINDER
<<COMMUTATIONSURCLIQUE>>                                     --| IL FAUT COMMUTER SUITE A UN CLIQUE CONCERNANT UNE AUTRE TACHE QUE CELLE ACTIVE
  COMMUTE_PAR_TSK( COMMUTE_TSK );
```
Bloc à insérer :
```ada
  WHICH_WINDOW := null;                                      --| SI LE POINT N'EST DANS AUCUNE FENETRE, ON REND NULL
  PART := IN_DESK;                                           --| HYPOTHESE : LE POINT EST DANS LE BUREAU
  while FE /= null loop
    LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
    if LIEU /= IN_DESK then                                  --| LE POINT TOMBE DANS LA FENETRE
      if  FE.all.all.O.OWNER = NOYAU.CUR_TSK  then           --| SI LA FENETRE APPARTIENT A LA TACHE COURANTE
        WHICH_WINDOW := WINDOW(FE);                          --| RENDRE LA FENETRE ET TERMINER
        PART := LIEU;
      else                                                   --| C'EST UNE AUTRE TACHE QUI S'OCCUPE DE LA FENETRE
        CANDIDATE_INTERACTIVE := FE.all.all.O.OWNER;
        PART := IN_SYS_WIN;
      end if;
      return;
    end if;
    FE:= FE.all.all.NEXT;                                    --| LE POINT N'EST PAS DANS CETTE FENETRE, PASSER A LA SUIVANTE
  end loop;
  if  NOYAU.CUR_TSK /= FINDER_TSK  then                      --| UN PROGRAMME A CLIQUE DANS LE BUREAU : LE BUREAU
    CANDIDATE_INTERACTIVE := FINDER_TSK;                     --| EST CANDIDAT
```


`INTERACTIVE_TSK_WINS_IN_FRONT`, en Pascal en commentaire depuis l'origine, est traduite. Les fenêtres visibles de la tâche au premier plan passent devant, dans leur ordre. L'ancienne fenêtre de devant est éteinte et désactivée, la nouvelle allumée et activée.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1842–1857 après le lot 4c. **Ancre :** `procedure INTERACTIVE_TSK_WINS_IN_FRONT is`

Bloc à remplacer :
```ada
 procedure INTERACTIVE_TSK_WINS_IN_FRONT is
-- FE_PARCOURS      : WINDOW  := WIN_LIST;
-- FE_RAMENEE       : WINDOW  := NULL;
begin null;
-- WHILE (FE_PARCOURS /= NULL) LOOP                                                                 --| POUR TOUTE LA LISTE
-- IF FE_PARCOURS.ALL.ALL.OWNER = LATACHEINTERACTIVE THEN                                                     --| SI LA FENETRE APPARTIENT A LA TACHE CONCERNEE
-- SENDBEHIND( FE_PARCOURS, FE_RAMENEE );                                                           --| METTRE LA FENETRE TROUVEE DERRIERE L'ANCIENNE TROUVEE (OU EN TETE SI -1)
-- FE_RAMENEE:= FE_PARCOURS;                                                              --| METTRE A JOUR LA RAMENEE POUR METTRE LA SUIVANTE DERRIERE
-- END IF;
-- FE_PARCOURS:= FE_PARCOURS.NEXT;                                                                  --| PASSER A LA FENETRE SUIVANTE
-- END LOOP;
-- IF WIN_LIST.ALL.ALL.OWNER = LATACHEINTERACTIVE THEN                                                        --| SI LA NOUVELLE TETE APPARTIENT A LA TACHE
-- HILITE( WIN_LIST, TRUE );                                                              --| ALLUMER LA TACHE DE TETE
-- ELSE HILITE( WIN_LIST, FALSE );                                                                  --| SINON L'ETEINDRE CAR ON CHANGE DE TACHE INTERACTIVE
-- END IF;
end;
```
Bloc à insérer :
```ada
procedure INTERACTIVE_TSK_WINS_IN_FRONT is                   --| LOT 5A : LES FENETRES (VISIBLES) DE LA TACHE INTERACTIVE
  T                 : constant NOYAU.TSK          := GLOBALES.INTERACTIVE_TSK;  --| PASSENT DEVANT, DANS LEUR ORDRE ; L'ANCIENNE FRONTALE
  ANCIENNE          : constant WINS.HDL := WIN_LIST;         --| EST ETEINTE ET DESACTIVEE (POUR SA TACHE), LA
  LES_SIENNES       : array( 1 .. 64 ) of WINS.HDL;          --| NOUVELLE ALLUMEE ET ACTIVEE (TRADUCTION DU PASCAL
  N                 : NATURAL           := 0;                --| QUI ETAIT EN COMMENTAIRE)
  FE                : WINS.HDL                    := WIN_LIST;
begin
  while FE /= null and N < LES_SIENNES'LAST loop
    if FE.all.all.O.OWNER = T and then FE.all.all.O.VISIBLE then
      N := N + 1;
      LES_SIENNES( N ) := FE;
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  if ANCIENNE /= null and then ANCIENNE.all.all.O.OWNER /= T then
    HILITE_WINDOW( WINDOW( ANCIENNE ), FALSE );
    INDIQUE_DEACTIVE( WINDOW( ANCIENNE ) );
  end if;
  for I in reverse 1 .. N loop
    BRING_TO_FRONT( WINDOW( LES_SIENNES( I ) ) );
  end loop;
  if N > 0 then
    HILITE_WINDOW( WINDOW( LES_SIENNES( 1 ) ), TRUE );
    INDIQUE_ACTIVATE( WINDOW( LES_SIENNES( 1 ) ) );
  end if;
end INTERACTIVE_TSK_WINS_IN_FRONT;
```


Son relais appelait l'entrée 41 (`CHECK_UPDATE`) au lieu de la 42. Il n'avait jamais servi.

`src/api_bdy/kalinda-windows.adb`, ligne 522 après le lot 4c. **Ancre :** `pragma INTERFACE ( ADA, JMP_INTERACTIVE_TSK_WINS_IN_FRONT ); for JMP_INTERACTIVE_TSK_WINS_`

Bloc à remplacer :
```ada
  pragma INTERFACE ( ADA, JMP_INTERACTIVE_TSK_WINS_IN_FRONT ); for JMP_INTERACTIVE_TSK_WINS_IN_FRONT use at JMP_TBL( 41 );
```
Bloc à insérer :
```ada
  pragma INTERFACE ( ADA, JMP_INTERACTIVE_TSK_WINS_IN_FRONT ); for JMP_INTERACTIVE_TSK_WINS_IN_FRONT use at JMP_TBL( 42 );
```


## 5a.6 Le menu des programmes

Les routines Pascal d'ajout, de retrait et de commutation au menu des programmes sont remplacées par deux routines :
- **`RECONSTRUIT_MENU_PROGS`** refait le menu entier depuis la table et la chaîne de l'arrière-plan. `DRAW_MENU_BAR` l'appelle quand la version des programmes a changé. Le menu est pris dans la **zone système**, car l'appel peut venir de la tâche d'un programme qui finit, dont la zone va être rendue.
- **`CHOISIT_AU_MENU_PROGS`** fait passer devant le programme choisi. `MENU_SELECT` l'appelle pour le premier menu de la barre.

`src/impl_sys/kalinda-menus-impl.adb`, lignes 102–104 après le lot 4c. **Ancre :** `procedure AJOUTE_AU_MENU_PROGS ( TID :NOYAU.TSK );`

Bloc à remplacer :
```ada
  procedure AJOUTE_AU_MENU_PROGS                  ( TID :NOYAU.TSK );
  procedure COMMUTE_PAR_NUMERO_AU_MENU_PROG       ( ANCIENNE :NOYAU.TSK; NUMERO_NEW_TASK :LINE_ID );
  procedure ENLEVE_DU_MENU_PROGS                  ( NOL :LINE_ID );
```
Bloc à insérer :
```ada
  procedure RECONSTRUIT_MENU_PROGS;                          --| LOT 5A : LE MENU DES PROGRAMMES, REFAIT DEPUIS LA TABLE
  procedure CHOISIT_AU_MENU_PROGS       ( NUMERO :LINE_ID );  --| DES PROGRAMMES ; LE CHOIX D'UN ITEM
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 121 après le lot 4c. **Ancre :** `PROG_MENU_VERSION : NATURAL;`

Bloc à remplacer :
```ada
  PROG_MENU_VERSION           : NATURAL;                     --| NUMERO DE VERSION DU MENU PROGRAMME (SERT A SAVOIR S'IL A CHANGE)
```
Bloc à insérer :
```ada
  PROG_MENU_VERSION           : NATURAL;                     --| NUMERO DE VERSION DU MENU PROGRAMME (SERT A SAVOIR S'IL A CHANGE)
  VERSION_VUE                           : NATURAL           := 0;  --| GLOBALES.VERSION_PROGRAMMES A LA DERNIERE RECONSTRUCTION
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 565–569 après le lot 4c. **Ancre :** `DRAW_MENU_BAR … begin`

Bloc à remplacer :
```ada
 begin
    if  MBH.PROG_MENU_VERSION /= PROG_MENU_VERSION  then     --| S'IL Y A DESACCORD ENTRE LES VERSIONS DE MENU PROGRAMME
      SYS_MENU_PROTECT := FALSE;                             --| DEPROTEGER LES MENUS OBLIGATOIRES
      DELETE_MENU( 1 );                                      --| RETIRER LE MENU PROGRAMME
      INSERT_MENU( MENU_PROGS, 2 );                          --| REINSERER LE MENU PROGRAMME MODIFE
```
Bloc à insérer :
```ada
 begin
    if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then       --| LES PROGRAMMES OU LE PREMIER PLAN ONT CHANGE (LOT 5A)
      VERSION_VUE := GLOBALES.VERSION_PROGRAMMES;
      RECONSTRUIT_MENU_PROGS;
    end if;
    if  MBH.PROG_MENU_VERSION /= PROG_MENU_VERSION  then     --| S'IL Y A DESACCORD ENTRE LES VERSIONS DE MENU PROGRAMME
      SYS_MENU_PROTECT := FALSE;                             --| DEPROTEGER LES MENUS OBLIGATOIRES
      DELETE_MENU( 1 );                                      --| RETIRER LE MENU PROGRAMME
      INSERT_MENU( MENU_PROGS, 1 );                          --| REINSERER LE MENU PROGRAMME MODIFE
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 714–784 après le lot 4c (71 lignes, voir le patch). **Ancre :** `procedure COMMUTE_PAR_NUMERO_AU_MENU_PROG ( ANCIENNE :NOYAU.TSK; NUMERO_NEW_TASK :LINE_ID `

Bloc à insérer à la place :
```ada
          procedure           RECONSTRUIT_MENU_PROGS                  is  --| LOT 5A. LE TITRE EST LE NOM, ENTRE GUILLEMETS, DU
                                                             --| PROGRAMME AU PREMIER PLAN ; LES ITEMS SONT LES AUTRES,
  ANCIEN                      : MENU                        := MENU_PROGS;  --| DU PLUS RECEMMENT QUITTE AU PLUS ANCIEN (LA CHAINE
  T                                     : NOYAU.TSK                   := GLOBALES.INTERACTABLES;  --| INTERACTABLES). LE BUREAU S'APPELLE "Bureau" ; LES
                                                             --| AUTRES PROGRAMMES SONT DANS GLOBALES.PROGRAMMES.
  Z                                     : constant MEMORY.ZONE        := MEMORY.GET_ZONE;  --| LE MENU VIT EN ZONE SYSTEME : L'APPEL PEUT VENIR DE LA
                                                             --| TACHE D'UN PROGRAMME DONT LA ZONE SERA RENDUE
  function NOM_DE ( P :NOYAU.TSK ) return STRING is          --| LE MENU EST REMPLACE DANS LA BARRE PAR DRAW_MENU_BAR
  begin                                                      --| (PROG_MENU_VERSION), L'ANCIEN EST RENDU ENSUITE
    if P = GLOBALES.FINDER_TSK then
      return "Bureau";
    end if;
    for I in GLOBALES.PROGRAMMES'RANGE loop
      if GLOBALES.PROGRAMMES( I ).T = P then
        return GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) );
      end if;
    end loop;
    return "?";
  end NOM_DE;

begin
  MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
  MENU_PROGS := NEW_MENU( GENRE_MENU_OBLIGE'POS( PROGS_MENU ), '"' & NOM_DE( GLOBALES.INTERACTIVE_TSK ) & '"' );
  while T /= NOYAU.NO_TSK loop
    APPEND_MENU( MENU_PROGS, NOM_DE( T ) );
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  MEMORY.SET_ZONE( Z );
  RESET_MENU_WIDTH;
  SYS_MENU_PROTECT := FALSE;                                 --| L'ANCIEN QUITTE LA BARRE, LE NOUVEAU PREND SA PLACE
  DELETE_MENU( GENRE_MENU_OBLIGE'POS( PROGS_MENU ) );
  INSERT_MENU( MENU_PROGS, 1 );                              --| EN TETE DE BARRE, A SA PLACE
  SYS_MENU_PROTECT := TRUE;
  DISPOSE_MENU( ANCIEN );
  PROG_MENU_VERSION := PROG_MENU_VERSION + 1;
  MENU_LIST.all.all.E.PROG_MENU_VERSION := PROG_MENU_VERSION;

end       RECONSTRUIT_MENU_PROGS;


--|---------------------------------------------------------------------------------------------------------------------

          procedure           CHOISIT_AU_MENU_PROGS                   ( NUMERO :LINE_ID ) is  --| LE PROGRAMME CHOISI, LE NUMERO-IEME DE LA CHAINE
                                                             --| INTERACTABLES, PASSE AU PREMIER PLAN (LOT 5A)
  T                                     : NOYAU.TSK                   := GLOBALES.INTERACTABLES;
begin
  for I in 2 .. NUMERO loop
    exit when T = NOYAU.NO_TSK;
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  if T /= NOYAU.NO_TSK then
    SEGMENT_LOADER.SET_FRONT_PROGRAM( T );
  end if;

end       CHOISIT_AU_MENU_PROGS;
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 941 après le lot 4c. **Ancre :** `COMMUTE_PAR_NUMERO_AU_MENU_PROG( NOYAU.CUR_TSK, NOLI );`

Bloc à remplacer :
```ada
        COMMUTE_PAR_NUMERO_AU_MENU_PROG( NOYAU.CUR_TSK, NOLI );  --| SI L'ON A CHOISI UN PROGRAMME, ON Y COMMUTE
```
Bloc à insérer :
```ada
        CHOISIT_AU_MENU_PROGS( NOLI );                       --| SI L'ON A CHOISI UN PROGRAMME, ON Y COMMUTE (LOT 5A)
```


En fin de module, supprimer les lignes 1288–1383 : l'ancien `AJOUTE_AU_MENU_PROGS` et `ENLEVE_DU_MENU_PROGS` en Pascal, depuis le cartouche `--|  PROCEDURE AJOUTE_AU_MENU_PROGS` jusqu'au `end;` qui suit `-- PROG_MENU_VERSION:= PROG_MENU_VERSION + 1;`. Le `begin` d'initialisation du paquetage reste.

`INSERT_MENU` n'avait jamais servi à insérer au milieu de la barre. Sa boucle de décalage était écrite à l'envers (`reverse LAST_MENU..AVANT`, vide), si bien que le menu inséré écrasait celui qui était à sa place. De plus, la largeur des titres et des lignes était mesurée dans le port de l'appelant et non dans celui des menus. Depuis Bonjour, en Geneva, le menu sortait trop étroit et sa surbrillance trop courte.

`src/impl_sys/kalinda-menus-impl.adb`, lignes 534–538 après le lot 4c. **Ancre :** `DROITEDEBARRE : SHORT := MBH.RIGHT_LAST_MENU;`

Bloc à remplacer :
```ada
        DROITEDEBARRE         : SHORT             := MBH.RIGHT_LAST_MENU;  --| COORDONNEE DROITE EXTREME DES MENUS INSERES
      begin
        for IC in 1..L loop                                  --| MESURER LE TITRE
          LARGEURINSEREE := LARGEURINSEREE + CHAR_WIDTH ( THE_MENU.all.all.T(IC) );
        end loop;
```
Bloc à insérer :
```ada
        DROITEDEBARRE         : SHORT             := MBH.RIGHT_LAST_MENU;  --| COORDONNEE DROITE EXTREME DES MENUS INSERES
        SAVE_PORT   : GRAF_PORT         := GET_PORT;         --| LE TITRE SE MESURE DANS LA POLICE DES MENUS (LOT 5A)
      begin
        SET_PORT( MENUS_PORT );
        for IC in 1..L loop                                  --| MESURER LE TITRE
          LARGEURINSEREE := LARGEURINSEREE + CHAR_WIDTH ( THE_MENU.all.all.T(IC) );
        end loop;
        SET_PORT( SAVE_PORT );
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 543 après le lot 4c. **Ancre :** `for IM in reverse LAST_MENU..AVANT loop`

Bloc à remplacer :
```ada
          for IM in reverse LAST_MENU..AVANT loop            --| POUR TOUS LES MENURECS DERRIERE ET COMPRIS CELUI AVANT LEQUEL ON INSERE
```
Bloc à insérer :
```ada
          for IM in reverse AVANT..LAST_MENU loop            --| POUR TOUS LES MENURECS DERRIERE ET COMPRIS CELUI AVANT LEQUEL ON INSERE
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 690–691 après le lot 4c. **Ancre :** `WIDMAX : SHORT := 0;`

Bloc à remplacer :
```ada
    WIDMAX          : SHORT                       := 0;      --| PLUS GRANDE LARGEUR DU MENU
  begin
```
Bloc à insérer :
```ada
    WIDMAX          : SHORT                       := 0;      --| PLUS GRANDE LARGEUR DU MENU
    SAVE_PORT       : GRAF_PORT         := GET_PORT;         --| LES LARGEURS SONT CELLES DE LA POLICE DES MENUS (LOT 5A :
  begin
    SET_PORT( MENUS_PORT );                                  --| LE PORT COURANT ETAIT CELUI DE L'APPELANT)
```

`src/impl_sys/kalinda-menus-impl.adb`, ligne 706 après le lot 4c. **Ancre :** `MENU_PROGS.all.all.E.WIDTH := WIDMAX;`

Bloc à remplacer :
```ada
    MENU_PROGS.all.all.E.WIDTH := WIDMAX;                    --| LE MENU A LA LARGEUR DE SON PLUS LARGE ELEMENT
```
Bloc à insérer :
```ada
    MENU_PROGS.all.all.E.WIDTH := WIDMAX;                    --| LE MENU A LA LARGEUR DE SON PLUS LARGE ELEMENT
    SET_PORT( SAVE_PORT );
```


## 5a.7 Le Bureau

`LANCE_APPLICATION` ne fait plus que lancer. Il ne signale que les échecs du lancement. Le passage du Bureau en arrière-plan et son retour sont faits par `SET_FRONT_PROGRAM`. `RELEVE_PROGRAMMES_TERMINES`, appelé après chaque événement, libère les programmes finis et signale ceux qui se sont arrêtés sur une exception.

`src/finder/finder_code.adb`, lignes 1797–1822 après le lot 4c (26 lignes, voir le patch). **Ancre :** `procedure LANCE_APPLICATION is`

Bloc à insérer à la place :
```ada
  function NOM_EXCEPTION ( R :SEGMENT_LOADER.LAUNCH_RESULT ) return STRING is
    use SEGMENT_LOADER;
  begin
    case R is
    when CONSTRAINT_ERROR_RAISED => return "CONSTRAINT_ERROR";
    when PROGRAM_ERROR_RAISED    => return "PROGRAM_ERROR";
    when STORAGE_ERROR_RAISED    => return "STORAGE_ERROR";
    when TASKING_ERROR_RAISED    => return "TASKING_ERROR";
    when others                  => return "une exception";
    end case;
  end NOM_EXCEPTION;


  procedure ALERTE is
    INUTILE         : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
  begin
    null;
  end ALERTE;


  procedure LANCE_APPLICATION is                             --| LOT 5A : LAUNCH MET L'APPLICATION AU PREMIER PLAN
    NOM                       : constant STRING             := NOM_A_LANCER.S( 1 .. NATURAL( NOM_A_LANCER.LEN ) );  --| ET REVIENT AUSSITOT ; LE BUREAU CONTINUE, EN
    R                         : SEGMENT_LOADER.LAUNCH_RESULT;  --| ARRIERE-PLAN (SET_FRONT_PROGRAM LUI ENVOIE
    use SEGMENT_LOADER;                                      --| EN_ARRIERE_PLAN). SEULS LES ECHECS DU LANCEMENT
  begin                                                      --| SONT SIGNALES ICI ; LA FIN DU PROGRAMME L'EST PAR
    LANCEMENT_DEMANDE := FALSE;                              --| RELEVE_PROGRAMMES_TERMINES
```

`src/finder/finder_code.adb`, lignes 1827–1828 après le lot 4c. **Ancre :** `R := LAUNCH( NOM, DOSSIER_A_LANCER );`

Bloc à remplacer :
```ada
      R := LAUNCH( NOM, DOSSIER_A_LANCER );                  --| LES FENETRES LAISSEES PAR L'APPLICATION SONT
    exception                                                --| RETIREES PAR LE SEGMENT LOADER
```
Bloc à insérer :
```ada
      R := LAUNCH( NOM, DOSSIER_A_LANCER );
    exception
```

`src/finder/finder_code.adb`, lignes 1833–1860 après le lot 4c (28 lignes, voir le patch). **Ancre :** `LANCE_APPLICATION … SET_PORT( PORT ); (après le bloc qui appelle LAUNCH)`

Bloc à insérer à la place :
```ada

    case R is
    when LOAD_FAILED =>
      DIALOGS.PARAM_TEXT( "L'application " & NOM & " n'a pas pu " & E_CIRC & "tre charg" & E_AIGU & "e (voir la console)." );
      ALERTE;
    when NOT_ENOUGH_MEMORY =>
      DIALOGS.PARAM_TEXT( "Pas assez de m" & E_AIGU & "moire pour lancer l'application " & NOM & "." );
      ALERTE;
    when others =>
      null;
    end case;
  end LANCE_APPLICATION;


  procedure RELEVE_PROGRAMMES_TERMINES is                    --| LOT 5A : APRES CHAQUE EVENEMENT, LES PROGRAMMES
    NOM                       : FILNAM;                      --| TERMINES SONT LIBERES (GET_EXITED) ; CEUX QUI SE
    R                         : SEGMENT_LOADER.LAUNCH_RESULT;  --| SONT ARRETES SUR UNE EXCEPTION SONT SIGNALES
    TROUVE                    : BOOLEAN;
    use SEGMENT_LOADER;
  begin
    loop
      GET_EXITED( NOM, R, TROUVE );
      exit when not TROUVE;
      if R /= NORMAL_EXIT then
        DIALOGS.PARAM_TEXT( "L'application " & NOM.S( 1 .. NATURAL( NOM.LEN ) ) & " s'est arr" & E_CIRC & "t" & E_AIGU
                            & "e sur " & NOM_EXCEPTION( R ) & "." );
        ALERTE;
      end if;
    end loop;
  end RELEVE_PROGRAMMES_TERMINES;


```

`src/finder/finder_code.adb`, ligne 2080 après le lot 4c. **Ancre :** `FINDER … le end if; qui suit le traitement de LANCEMENT_DEMANDE et des orphelins`

Bloc à remplacer :
```ada
      end if;
```
Bloc à insérer :
```ada
      end if;
      RELEVE_PROGRAMMES_TERMINES;                            --| LES PROGRAMMES FINIS (LOT 5A)
```


La chaîne de l'arrière-plan ne contient plus le Bureau au départ. Il y était en même temps que devant, ce qui la refermait sur elle-même au premier lancement.

`src/finder/finder_code.adb`, ligne 1880 après le lot 4c. **Ancre :** `GLOBALES.INTERACTABLES := T;`

Bloc à remplacer :
```ada
    GLOBALES.INTERACTABLES    :=  T;                         --| C EST UNE DES TACHE AVEC LESQUELLES ON PEUT INTERAGIR
```
Bloc à insérer :
```ada
    GLOBALES.INTERACTABLES    :=  NOYAU.NO_TSK;              --| LOT 5A : LA CHAINE NE TIENT QUE LES PROGRAMMES EN ARRIERE-PLAN
```


Un clic dans la fenêtre d'un autre programme a déjà fait la commutation : le Bureau n'a rien à faire.

`src/finder/finder_code.adb`, ligne 1971 après le lot 4c. **Ancre :** `if LIEU = IN_MENU then`

Bloc à remplacer :
```ada
            if LIEU = IN_MENU then                           --| BARRE DE MENUS TOUCHEE
```
Bloc à insérer :
```ada
            if LIEU = IN_SYS_WIN then                        --| LA FENETRE D'UN AUTRE PROGRAMME (LOT 5A) : RIEN,
              null;                                          --| GET_NEXT_EVENT A DEJA COMMUTE
            elsif LIEU = IN_MENU then
```


Éteindre est refusé tant qu'un programme est ouvert. Le lot 5b leur demandera de se terminer.

`src/finder/finder_code-cleanup_cmds.adb`, ligne 226 après le lot 4c. **Ancre :** `TRAITE_CMD_ETEINDRE … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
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


## 5a.8 Horloge et Bonjour

L'Horloge est une petite fenêtre qui affiche l'heure. Elle ne fait rien d'autre qu'appeler `GET_NEXT_EVENT`. Sur un événement nul, si la seconde a changé, elle invalide son contenu, et l'heure est tracée à la mise à jour. Comme mises à jour et événements nuls arrivent aussi en arrière-plan, elle avance derrière les autres programmes. Sa case de fermeture la termine, et sa barre de titre la déplace.

Elle est posée par `essai_x11.sh` avec le créateur `HORL` et 128 Ko. Son icône, `src/appli/horloge.pbm`, est **provisoire**, comme celles de Bonjour.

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


  function SECONDE return INTEGER is                         --| LA SECONDE DU JOUR, D'APRES L'HORLOGE DU TOOLBOX
  begin
    return INTEGER( CALENDAR.SECONDS( EVENTS.CLOCK ) - 0.5 ) mod 86_400;
  end SECONDE;


  function DEUX ( N :INTEGER ) return STRING is              --| 7 -> "07"
    I                                             : constant STRING   := INTEGER'IMAGE( 100 + N );
  begin
    return I( I'LAST - 1 .. I'LAST );
  end DEUX;


  procedure DESSINE is
    S                                             : constant INTEGER  := SECONDE;
  begin
    AFFICHEE := S;
    ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    MOVE_TO( ( H=> 52, V=> 30 ) );
    DRAW_STRING( DEUX( S / 3600 ) & ":" & DEUX( ( S / 60 ) mod 60 ) & ":" & DEUX( S mod 60 ) );
  end DESSINE;


begin
  W := NEW_WINDOW( CADRE, "Horloge" );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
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
        if LIEU = IN_MENU then                               --| LE MENU DES PROGRAMMES (TRAITE PAR LE SYSTEME)
          declare
            CHOIX                       : constant MENUS.COORD        := MENUS.MENU_SELECT( E.WHERE );
          begin
            MENUS.HILITE_MENU( 0 );
          end;
        elsif F = W then
          if LIEU = IN_CLOSE then
            FINI := TRACK_GO_AWAY( W, E.WHERE );
          elsif LIEU = IN_DRAG then
            DRAG_WINDOW( W, E.WHERE, LIMITE );
          end if;
        end if;
      end;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end HORLOGE;
```

Bonjour passe le clic dans la barre à `MENU_SELECT`, pour le menu des programmes. Pour l'impression, il n'attend plus par `delay`, qui garderait le jeton : il tourne deux secondes sur `GET_NEXT_EVENT`, en traçant sur les mises à jour.

`src/appli/bonjour.adb`, ligne 14 après le lot 4c. **Ancre :** `with TYPES, MEMORY, KALINDA, COMPTEUR;`

Bloc à remplacer :
```ada
with TYPES, MEMORY, KALINDA, COMPTEUR;
```
Bloc à insérer :
```ada
with CALENDAR, TYPES, MEMORY, KALINDA, COMPTEUR;
```

`src/appli/bonjour.adb`, lignes 104–110 après le lot 4c. **Ancre :** `if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then`

Bloc à remplacer :
```ada
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then           --| IMPRIMER : MONTRER, ATTENDRE, FINIR
    W := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );
    SET_PORT( PORT_OF( W ) );
    LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
               & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
    LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    delay 2.0;
```
Bloc à insérer :
```ada
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then           --| IMPRIMER : MONTRER DEUX SECONDES, PUIS FINIR ; LA
    W := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );  --| BOUCLE D'EVENEMENTS LAISSE TOURNER LES AUTRES
    SET_PORT( PORT_OF( W ) );                                --| PROGRAMMES PENDANT L'ATTENTE (LOT 5A ; UN delay
    declare                                                  --| GARDERAIT LE JETON TOOLBOX)
      FIN                     : constant CALENDAR.TIME      := CALENDAR."+"( EVENTS.TICK_COUNT, 2.0 );
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, E );
        if E.WHAT = UPDATE_EVENT and then TO_WINDOW( E.MESSAGE ) = W then
          BEGIN_UPDATE( W );
          LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                     & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
          LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
          END_UPDATE( W );
        end if;
        exit when CALENDAR.">="( EVENTS.TICK_COUNT, FIN );
      end loop;
    end;
```

`src/appli/bonjour.adb`, ligne 132 après le lot 4c. **Ancre :** `if F = W then`

Bloc à remplacer :
```ada
        if F = W then
```
Bloc à insérer :
```ada
        if LIEU = IN_MENU then                               --| LA BARRE DES MENUS : BONJOUR N'A PAS DE MENU, MAIS
          declare                                            --| CELUI DES PROGRAMMES PERMET D'EN CHANGER (LOT 5A ;
            CHOIX             : constant MENUS.COORD        := MENUS.MENU_SELECT( E.WHERE );  --| LE SYSTEME TRAITE CE CHOIX)
          begin
            MENUS.HILITE_MENU( 0 );
          end;
        elsif F = W then
```


## Essais

| Essai | Résultat |
|---|---|
| les 29 scénarios, dont le nouveau `multiprogramme` | vivants, sans exception du système (seulement les arrêts voulus de Bonjour sur la touche E) ; `arret` code 0 |
| `multiprogramme` | l'Horloge passe devant ; un clic rend la main au Bureau, l'Horloge avance derrière ; le menu des programmes la ramène ; Éteindre est refusé ; Bonjour lancé, trois programmes ; depuis Bonjour, le menu montre « Bureau » et « Horloge » ; fermer l'Horloge ramène Bonjour ; l'exception de Bonjour est signalée par le Bureau |
| `application`, `liasse` | inchangés : un document ouvert par Bonjour, `EXIT_TO_SHELL`, créateur introuvable, exception ; liasse, taille tapée, Imprimer, dépôt sur l'application, renommage |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec ; 64 et 11 contrôles |
| cibles | X11, framebuffer, IDE, Bonjour et Horloge construits |

Quatre défauts ont été trouvés en route et corrigés :
- la chaîne de l'arrière-plan bouclait sur le Bureau (`CONSTRAINT_ERROR` dans `APPEND_MENU`, menu de 33 lignes) ;
- le menu des programmes était pris dans la zone du programme qui finissait (`CONSTRAINT_ERROR` au lancement suivant) ;
- `INSERT_MENU` écrasait un menu de la barre ;
- le relais de `INTERACTIVE_TSK_WINS_IN_FRONT` appelait la mauvaise entrée (`STORAGE_ERROR`).

## Ce qui reste (lot 5b)

- **Une barre des menus par programme** : la barre reste celle du Bureau, sauf le titre du menu des programmes.
- **Éteindre avec des programmes ouverts** : leur demander de se terminer, puis éteindre.
- **`WAIT_NEXT_EVENT`** : dormir plus d'un top sans tenir le jeton.
- Deux copies d'une application qui désignent la même bibliothèque partageraient ses variables (l'hôte ne la charge qu'une fois) : à refuser, ou à faire passer devant.
- Les icônes de Bonjour et de l'Horloge sont à redessiner.
