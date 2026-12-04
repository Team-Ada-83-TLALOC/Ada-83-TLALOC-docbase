# KALINDA — Lot 4b : les documents et leur application

Base : lot 4a appliqué. Patch : `KALINDA_LOT_4B.patch` (`git diff lot4a lot4b`), 11 fichiers (+699 / −184 lignes), dont 1 nouveau (`scripts/pose_document.sh`). Le patch ne contient pas de binaire : `FA.xz` est inchangé.

Les numéros de ligne se rapportent à l'état après le lot 4a. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les modules entiers sont ceux du Segment Loader (relais et implantation), de `pose_appli.adb`, de Bonjour et des deux scripts de pose. `scripts/essai_x11.sh` (le scénario `application`) n'est que dans le patch.

## Objet

Le lot 4a savait lancer un programme. Ce lot lui donne ce qui, sur le Macintosh, accompagne un lancement :

| | Lot 4a | Lot 4b |
|---|---|---|
| Double-clic sur un document | rien | le Bureau cherche l'application de même créateur sur les volumes montés et la lance ; à défaut, une alerte |
| Documents transmis | aucun | `SET_APP_FILES` (Bureau) ; `COUNT_APP_FILES`, `GET_APP_FILES`, `CLR_APP_FILES` (programme), comme `CountAppFiles` etc. d'Inside Macintosh (II-57) |
| Taille de zone | 384 Ko pour tous | ressource `'SIZE'` −1 de la partie ressources `#NOM` : taille souhaitée, sinon minimale, sinon pas de lancement (`NOT_ENOUGH_MEMORY`) ; 384 Ko sans ressource |
| Partie ressources du programme | ignorée | ouverte au lancement, après le changement de tâche : c'est le fichier de ressources courant du programme ; fermée à sa fin |
| Lire les informations | « Application » | « Mémoire : 256 Ko » pour une application ; « Document Bonjour » pour un document dont le créateur est trouvé |
| Resource Manager | lecture seulement (`ADD_RESOURCE` était un bouchon) | écriture : `ADD_RESOURCE`, `ADD_REF`, `WRITE_RES_BODY`, `UPDATE_RES_FILE` |
| Pose | une application | une application avec sa taille (`pose_appli.sh … 256`) ; un document (`pose_document.sh`) |

![Les documents ouverts par leur application, la mémoire dans les informations, l'alerte d'un document orphelin](KALINDA_LOT_4B_documents.png)

La console du scénario `application` (la zone est maintenant celle de la ressource de taille) :
```
POSE Bonjour -> /…/appli_x86_64_X11/libbonjour.so, 256 Ko
POSE Lettre -> document TEXT de BJOR
POSE Orphelin -> document TEXT de ZZZZ
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE DE 256 KO, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE DE 256 KO, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
SEGMENT_LOADER : Bonjour TERMINE, CONSTRAINT_ERROR_RAISED, ZONE DE 256 KO, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
```
Le premier lancement est celui du double-clic sur Lettre : Bonjour reçoit le document et en affiche la première ligne. Le deuxième est le double-clic sur Bonjour lui-même : « Aucun document. ». Le troisième s'arrête sur la touche E. Entre les deux derniers, le double-clic sur Orphelin, dont le créateur `ZZZZ` n'existe sur aucun volume, ne lance rien et affiche l'alerte.

## Le parcours d'un document

```
  Bureau : double-clic (TRAITE_FICHIER)                 SEGMENT_LOADER                  programme
  ─────────────────────────────────────                 ──────────────                  ─────────
  document de créateur C
    TROUVE_CREATEUR( C, son dossier )
      volume du document d'abord,
      puis les autres volumes montés ;
      parcours du catalogue, APPL de créateur C
    trouvée : NOM_A_LANCER, DOCUMENTS_A_OUVRIR(1)
    sinon   : DOCUMENT_ORPHELIN → alerte
  … fin de l'événement …
  LANCE_APPLICATION
    SET_APP_FILES( APP_OPEN, documents ) ──►  copie dans DOCS
    LAUNCH( NOM, DOSSIER )               ──►  LIS_TAILLE : #NOM, 'SIZE' -1
                                              zone de PREFERRED_SIZE
                                                (ou MINIMUM_SIZE)
                                              SET_CUR_TSK( T )
                                              OPEN_RES_FILE( #NOM ) ─────────►  COUNT_APP_FILES
                                                                                 GET_APP_FILES( I )
                                                                                 FILES.OPEN( F_NAME,
                                                                                   F_FOLDER ) …
                                                                                 CLR_APP_FILES( I )
                                              fin : CLOSE_RES_FILE,
                                              LIBERE_DOCS               ◄──────  fin
```

Un document sélectionné avec d'autres, de même créateur, s'ajoute à la liste (seize au plus). Une application double-cliquée part seule, sans document. Le dossier du document (`F_FOLDER`) tient lieu du numéro de volume (`vRefNum`) de l'`AppFile` d'origine : le programme ouvre le fichier avec `FILES.OPEN( …, FROM_FOLDER => F_FOLDER )`.

`TROUVE_CREATEUR` parcourt les catalogues plutôt que la base `BNDL`/`FREF` du fichier `Desktop`, qui n'est pas encore tenue à jour par la pose. Le parcours saute les corbeilles (dossier 2) et les parties ressources (`#NOM`), descend jusqu'à 16 niveaux et ignore les volumes hors ligne. L'ancien `TROUVE_CREATEUR` du lot 2, une procédure imbriquée restée à l'état d'ébauche Pascal, est retiré.

## 4b.1 SEGMENT_LOADER : documents et taille

L'interface s'ajoute à celle du lot 4a dans `KALINDA.SEGMENT_LOADER`. La table de saut passe de 2 à 7 entrées (0 à 6).

`src/api/kalinda.ads`, ligne 1914 après le lot 4a. **Ancre :** `STORAGE_ERROR_RAISED, TASKING_ERROR_RAISED, OTHER_EXCEPTION_RAISED );`

Bloc à remplacer :
```ada
                                             STORAGE_ERROR_RAISED, TASKING_ERROR_RAISED, OTHER_EXCEPTION_RAISED );
```
Bloc à insérer :
```ada
                                             STORAGE_ERROR_RAISED, TASKING_ERROR_RAISED, OTHER_EXCEPTION_RAISED );

  type APP_MESSAGE            is ( APP_OPEN, APP_PRINT );    --| CE QUE LE BUREAU DEMANDE DE FAIRE DES DOCUMENTS
  type APP_FILE               is record                      --| UN DOCUMENT TRANSMIS AU PROGRAMME (INSIDE MACINTOSH :
                                          F_FOLDER                    : FOLDER;  --| APPFILE ; LE DOSSIER TIENT LIEU DE VREFNUM)
                                          F_TYPE            : OS_TYPE;
                                          F_NAME            : FILNAM;
                                        end record;
  type APP_FILE_LIST                    is array ( POSITIVE range <> ) of APP_FILE;

  SIZE_RES_TYPE               : constant RES_TYPE := ( 'S', 'I', 'Z', 'E' );  --| LA RESSOURCE DE TAILLE D'UN PROGRAMME, DANS SA PARTIE
  SIZE_RES_ID                           : constant SHORT              := -1;  --| RESSOURCES ("#NOM")
  type SIZE_RES               is record
                                          FLAGS                       : SHORT;
                                          PREFERRED_SIZE    : LONG;  --| TAILLE DE ZONE SOUHAITEE, EN OCTETS
                                          MINIMUM_SIZE                : LONG;  --| TAILLE EN DESSOUS DE LAQUELLE IL NE SE LANCE PAS
                                        end record;
  DEFAULT_APP_MEMORY                    : constant LONG               := 384 * 1024;  --| SANS RESSOURCE DE TAILLE
```

`src/api/kalinda.ads`, ligne 1919 après le lot 4a. **Ancre :** `procedure EXIT_TO_SHELL;`

Bloc à remplacer :
```ada
  procedure EXIT_TO_SHELL;                                   --| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU
```
Bloc à insérer :
```ada
  procedure EXIT_TO_SHELL;                                   --| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU

  procedure SET_APP_FILES     ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );  --| LE BUREAU, AVANT LAUNCH : LES DOCUMENTS DU PROGRAMME
  procedure COUNT_APP_FILES   ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );  --| LE PROGRAMME : SES DOCUMENTS (INSIDE MACINTOSH II-57)
  procedure GET_APP_FILES     ( INDEX :POSITIVE; THE_FILE :out APP_FILE );
  procedure CLR_APP_FILES     ( INDEX :POSITIVE );           --| DOCUMENT TRAITE : SON F_TYPE EST MIS A ZERO

  function  APP_MEMORY_SIZE   ( NAME :STRING; FROM_FOLDER :FOLDER )             return LONG;  --| LA TAILLE DE ZONE QUE LAUNCH DONNERA AU PROGRAMME
```


Les relais, `src/api_bdy/kalinda-segment_loader.adb` (module entier) :

```ada
with DISPATCH;
separate( KALINDA )
--======================================================================================================================

                                        package body                            SEGMENT_LOADER                          is

--======================================================================================================================

  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..6 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER

--|-------------------------------------------------------------------------------------------------
--|                           CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE SEGMENT_LOADER VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--______________________________________________________________________________________________________________________

function LAUNCH ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  function JMP_LAUNCH ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT;
  pragma INTERFACE ( ADA, JMP_LAUNCH ); for JMP_LAUNCH use at JMP_TBL( 0 );

begin return JMP_LAUNCH ( NAME, FROM_FOLDER ); end LAUNCH;
pragma INLINE( LAUNCH );


--______________________________________________________________________________________________________________________

procedure EXIT_TO_SHELL is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_EXIT_TO_SHELL;
  pragma INTERFACE ( ADA, JMP_EXIT_TO_SHELL ); for JMP_EXIT_TO_SHELL use at JMP_TBL( 1 );

begin JMP_EXIT_TO_SHELL; end EXIT_TO_SHELL;
pragma INLINE( EXIT_TO_SHELL );


--______________________________________________________________________________________________________________________

procedure SET_APP_FILES ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_APP_FILES ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );
  pragma INTERFACE ( ADA, JMP_SET_APP_FILES ); for JMP_SET_APP_FILES use at JMP_TBL( 2 );

begin JMP_SET_APP_FILES ( MESSAGE, DOCUMENTS ); end SET_APP_FILES;
pragma INLINE( SET_APP_FILES );


--______________________________________________________________________________________________________________________

procedure COUNT_APP_FILES ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_COUNT_APP_FILES ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );
  pragma INTERFACE ( ADA, JMP_COUNT_APP_FILES ); for JMP_COUNT_APP_FILES use at JMP_TBL( 3 );

begin JMP_COUNT_APP_FILES ( MESSAGE, COUNT ); end COUNT_APP_FILES;
pragma INLINE( COUNT_APP_FILES );


--______________________________________________________________________________________________________________________

procedure GET_APP_FILES ( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_GET_APP_FILES ( INDEX :POSITIVE; THE_FILE :out APP_FILE );
  pragma INTERFACE ( ADA, JMP_GET_APP_FILES ); for JMP_GET_APP_FILES use at JMP_TBL( 4 );

begin JMP_GET_APP_FILES ( INDEX, THE_FILE ); end GET_APP_FILES;
pragma INLINE( GET_APP_FILES );


--______________________________________________________________________________________________________________________

procedure CLR_APP_FILES ( INDEX :POSITIVE ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_CLR_APP_FILES ( INDEX :POSITIVE );
  pragma INTERFACE ( ADA, JMP_CLR_APP_FILES ); for JMP_CLR_APP_FILES use at JMP_TBL( 5 );

begin JMP_CLR_APP_FILES ( INDEX ); end CLR_APP_FILES;
pragma INLINE( CLR_APP_FILES );


--______________________________________________________________________________________________________________________

function APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  function JMP_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG;
  pragma INTERFACE ( ADA, JMP_APP_MEMORY_SIZE ); for JMP_APP_MEMORY_SIZE use at JMP_TBL( 6 );

begin return JMP_APP_MEMORY_SIZE ( NAME, FROM_FOLDER ); end APP_MEMORY_SIZE;
pragma INLINE( APP_MEMORY_SIZE );


--|-------------------------------------------------------------------------------------------------
--|       IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;                               --| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION)

--======================================================================================================================
end       SEGMENT_LOADER;
```

L'implantation, `src/impl_sys/kalinda-segment_loader-impl.adb` (module entier). Points à lire :

- `LIS_TAILLE` ouvre la partie ressources du programme, cherche `'SIZE'` −1 et vérifie avec `HOME_RES_FILE` que la ressource trouvée est bien celle de ce fichier : `GET_RESOURCE` cherche aussi dans les fichiers ouverts avant lui. Sans partie ressources (`NAME_ERROR`, `USE_ERROR`, `END_ERROR`), ou sans ressource, la taille est `DEFAULT_APP_MEMORY`.
- `LAUNCH` essaie la zone souhaitée, puis la minimale. Si aucune ne tient dans la zone origine, le résultat est `NOT_ENOUGH_MEMORY` et rien n'est lancé. `MEM_SIZE` de la tâche reçoit la taille obtenue.
- La partie ressources est ouverte **après** `SET_CUR_TSK` : elle se chaîne ainsi aux cartes des globales du programme, pas à celles du Bureau. Elle est fermée avant que le jeton ne revienne au Bureau, si le programme ne l'a pas déjà fermée.
- Les documents (`DOCS`) sont copiés par `SET_APP_FILES` et libérés à la fin du lancement, qu'ils aient été lus ou non. `GET_APP_FILES` et `CLR_APP_FILES` lèvent `CONSTRAINT_ERROR` hors de la liste. `CLR_APP_FILES` met `F_TYPE` à zéro, comme `ClrAppFiles`.
- `APP_MEMORY_SIZE` rend la taille que `LAUNCH` demanderait : c'est ce qu'affiche le Bureau.

```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        SEGMENT_LOADER                LANCEMENT DES PROGRAMMES (LOT 4A ; INSIDE MACINTOSH II-53, "THE SEGMENT LOADER")
--
--        UN PROGRAMME EST LANCE DEPUIS UN FICHIER DE TYPE APPL. SA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE, DE LA
--        BIBLIOTHEQUE QUI LE CONTIENT (appli_x86_64_X11/libNOM.so) ; NOM EST SON PROGRAMME PRINCIPAL. LAUNCH :
--          - LE CHARGE PAR CHARGEUR_HOTE, QUI ECRIT DANS LA BIBLIOTHEQUE L'ADRESSE DES TABLES DU SYSTEME ;
--          - LUI DONNE UNE ZONE (PRISE DANS LA ZONE ORIGINE), UN BLOC PROGRAMME ET UN BLOC DE TACHE DU NOYAU, ET SES
--            GLOBALES (PORT, DOSSIER COURANT, RESSOURCES...) ;
--          - LUI PASSE LE JETON TOOLBOX (CUR_TSK) ET LE FLUX INTERACTIF, PUIS L'EXECUTE DANS UNE TACHE ADA ;
--          - A SA FIN (NORMALE, PAR EXIT_TO_SHELL OU SUR EXCEPTION) : RETIRE SES FENETRES, REND LE JETON A L'APPELANT,
--            RAMENE LA ZONE COURANTE, LIBERE ZONE, BLOCS ET GLOBALES, FINALISE ET DECHARGE LA BIBLIOTHEQUE.
--        L'APPELANT (LE BUREAU) ATTEND : UN SEUL PROGRAMME A LA FOIS APPELLE LE TOOLBOX.
--
--        LOT 4B : LA TAILLE DE LA ZONE VIENT DE LA RESSOURCE DE TAILLE (SIZE -1) DE LA PARTIE RESSOURCES DU PROGRAMME,
--        "#NOM", QUI EST OUVERTE PENDANT TOUTE SA VIE COMME SON FICHIER DE RESSOURCES COURANT ; LES DOCUMENTS DONNES PAR
--        SET_APP_FILES AVANT LAUNCH LUI SONT TRANSMIS (COUNT_APP_FILES, GET_APP_FILES, CLR_APP_FILES).

with TEXT_IO, IO_EXCEPTIONS, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE;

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

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..6 ) := (  --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS,
                                          SET_APP_FILES'ADDRESS,      COUNT_APP_FILES'ADDRESS,
                                          GET_APP_FILES'ADDRESS,      CLR_APP_FILES'ADDRESS,
                                          APP_MEMORY_SIZE'ADDRESS
                                          );

  type DOCUMENTS_REF                    is access APP_FILE_LIST;
  DOCS                                  : DOCUMENTS_REF               := null;  --| LES DOCUMENTS DU PROGRAMME (SET_APP_FILES)
  MESSAGE_DOCS                          : APP_MESSAGE                 := APP_OPEN;

  FIN_DEMANDEE                          : exception;         --| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE
  EN_COURS                              : TSK                         := NO_TSK;  --| LA TACHE DU PROGRAMME LANCE

  task type PROGRAMME                   is                   --| UNE TACHE ADA PAR PROGRAMME LANCE
    entry DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE );
    entry FIN ( RESULTAT :out LAUNCH_RESULT );
  end PROGRAMME;

  type PROGRAMME_REF                    is access PROGRAMME;

  procedure LIBERE            is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
  procedure LIBERE_DOCS                 is new UNCHECKED_DEALLOCATION( APP_FILE_LIST, DOCUMENTS_REF );
  package   TAILLES           is new HANDLES( SIZE_RES );    --| LA RESSOURCE DE TAILLE, TYPEE
  procedure LIS                         is new INPUT( CHARACTER );
  function  EN_ADRESSE                  is new UNCHECKED_CONVERSION( ZONE, SYSTEM.ADDRESS );  --| UNE ZONE EST UN BLOC FIXE DE SA ZONE MERE


--______________________________________________________________________________________________________________________

  task body PROGRAMME is
    ENTREES                             : CHARGEUR_HOTE.POINTS_D_ENTREE;
    R                                   : LAUNCH_RESULT               := NORMAL_EXIT;
  begin
    accept DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE ) do
      ENTREES := E;
    end DEMARRE;
    declare
      procedure INIT;                                                           pragma INTERFACE( ADA, INIT );
                                                                                for INIT use at ENTREES.INIT;
      procedure PRINCIPAL;                                            pragma INTERFACE( ADA, PRINCIPAL );
                                                                                for PRINCIPAL use at ENTREES.PRINCIPAL;
      procedure FINAL;                                                          pragma INTERFACE( ADA, FINAL );
                                                                                for FINAL use at ENTREES.FINAL;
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
    accept FIN ( RESULTAT :out LAUNCH_RESULT ) do
      RESULTAT := R;
    end FIN;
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

  APPELANT                              : constant TSK                := CUR_TSK;
  INTERACTIVE_AVANT           : constant TSK                := GLOBALES.INTERACTIVE_TSK;
  ZONE_APPELANTE              : constant ZONE               := GET_ZONE;
  LIBRE_AVANT                           : constant SBYTES   := FREE_MEM( ORIG_ZONE );
  E                                     : CHARGEUR_HOTE.POINTS_D_ENTREE;
  Z                                     : ZONE;
  G                                     : GLOBALES.APROG_TASK_GLOBS;
  P                                     : PROG;
  T                                     : TSK;
  TACHE                                 : PROGRAMME_REF;
  R                                     : LAUNCH_RESULT;
  PREFEREE, MINIMALE, TAILLE  : LONG;
  RF_PROG                     : FILE_TYPE;                   --| SA PARTIE RESSOURCES, OUVERTE POUR LUI
  RES_OUVERTE                           : BOOLEAN           := FALSE;
begin
  if EN_COURS /= NO_TSK then                                 --| UN SEUL PROGRAMME A LA FOIS (LE BUREAU
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, UN PROGRAMME EST DEJA LANCE" );  --| ATTEND) : PAS DE LANCEMENT DEPUIS UN
    return LOAD_FAILED;                                      --| PROGRAMME LANCE
  end if;

  declare                                                    --| LE FICHIER APPL ILLISIBLE PROPAGE
    CHEMIN                              : constant STRING   := CHEMIN_HOTE( NAME, FROM_FOLDER );  --| NAME_ERROR, USE_ERROR OU END_ERROR
  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CHEMIN & ")" );
    E := CHARGEUR_HOTE.CHARGE( CHEMIN, PRINCIPAL_DE( CHEMIN ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      return LOAD_FAILED;
  end;

  LIS_TAILLE( NAME, FROM_FOLDER, PREFEREE, MINIMALE );       --| LA TAILLE DE SA ZONE
  SET_ZONE( ORIG_ZONE );                                     --| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin                                                      --| ORIGINE ; ELLE DEVIENT LA ZONE COURANTE.
    TAILLE := PREFEREE;                                      --| LA TAILLE SOUHAITEE, SINON LA TAILLE
    NEW_ZONE( SBYTES( TAILLE ) );                            --| MINIMALE
  exception
    when others =>
      begin
        TAILLE := MINIMALE;
        NEW_ZONE( SBYTES( TAILLE ) );
      exception
        when others =>
          SET_ZONE( ZONE_APPELANTE );
          CHARGEUR_HOTE.DECHARGE( E );
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;

  G := new GLOBALES.PROG_TASK_GLOBS'(                        --| SES GLOBALES
          CUR_ZONE            => Z,
          MEM_SIZE            => SBYTES( TAILLE ),
          STK_SIZE            => 0,
          STK_LIMIT           => SYSTEM.NULL_ADDRESS,
          ACTIVE_TE_HDL                 => null,
          CUR_FOLDER                    => FROM_FOLDER,      --| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
          THE_PORT            => GET_W_MGR_PORT,             --| COMME APRES INIT_WINDOWS
          RES_GLOBS           => RESOURCES.DEFAULT_RES_GLOBS,
          INFOAPPLITACHE                => 0,
          NEXT_INTERACTABLE   => NO_TSK
          );
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );  --| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );                      --| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then                          --| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    SET_ZONE( ZONE_APPELANTE );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    return NOT_ENOUGH_MEMORY;
  end if;

  EN_COURS := T;
  GLOBALES.INTERACTIVE_TSK := T;                             --| LE FLUX INTERACTIF ET LE JETON TOOLBOX
  SET_CUR_TSK( T );                                          --| PASSENT AU PROGRAMME ; L'APPELANT ATTEND
  begin                                                      --| SA PARTIE RESSOURCES DEVIENT SON FICHIER
    RESOURCES.OPEN_RES_FILE( RF_PROG, NAME, FROM_FOLDER );   --| DE RESSOURCES COURANT (DANS SES GLOBALES ;
    RES_OUVERTE := TRUE;                                     --| SA CARTE EST DANS SA ZONE)
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;
  end;
  begin
    TACHE := new PROGRAMME;
    TACHE.DEMARRE( E );
    TACHE.FIN( R );
    while not TACHE'TERMINATED loop
      delay 0.01;
    end loop;
    for K in 1 .. 64 loop                                    --| SES FENETRES RESTEES OUVERTES : FRONT_WINDOW
      exit when FRONT_WINDOW = NO_WINDOW;                    --| NE REND QUE CELLES DE LA TACHE COURANTE
      declare
        W                     : WINDOW            := FRONT_WINDOW;
      begin
        DISPOSE_WINDOW( W );
      end;
    end loop;
  exception
    when others =>
      R := OTHER_EXCEPTION_RAISED;
  end;
  if RES_OUVERTE and then IS_OPEN( RF_PROG ) then            --| SAUF SI LE PROGRAMME L'A FERMEE LUI-MEME
    begin
      RESOURCES.CLOSE_RES_FILE( RF_PROG );
    exception
      when others => null;
    end;
  end if;
  SET_CUR_TSK( APPELANT );                                   --| LE JETON REVIENT A L'APPELANT
  GLOBALES.INTERACTIVE_TSK := INTERACTIVE_AVANT;
  EN_COURS := NO_TSK;

  SET_ZONE( ZONE_APPELANTE );                                --| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
  DISPOSE_TSK( T );                                          --| ZONE EST RENDU AVEC ELLE
  DISPOSE_PROG( P );
  DISPOS_PTR( EN_ADRESSE( Z ) );
  LIBERE( G );
  LIBERE_DOCS( DOCS );
  CHARGEUR_HOTE.DECHARGE( E );

  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " TERMINE, " & LAUNCH_RESULT'IMAGE( R )
                        & ", ZONE DE" & LONG'IMAGE( TAILLE / 1024 ) & " KO, ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_AVANT ) & " ->" & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) )
                        & " OCTETS LIBRES" );
  return R;

end       LAUNCH;


--______________________________________________________________________________________________________________________
                                                             --| (1)
          procedure           EXIT_TO_SHELL                 is

begin
  if EN_COURS /= NO_TSK and then CUR_TSK = EN_COURS then     --| SANS EFFET HORS D'UN PROGRAMME LANCE
    raise FIN_DEMANDEE;                                      --| ARRETEE PAR LA TACHE DU PROGRAMME, APRES
  end if;                                                    --| SES PROPRES TRAITE-EXCEPTIONS EVENTUELS

end       EXIT_TO_SHELL;


--______________________________________________________________________________________________________________________
                                                             --| (2)
          procedure           SET_APP_FILES                 ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

begin                                                        --| LE BUREAU, AVANT LAUNCH ; LA LISTE EST
  LIBERE_DOCS( DOCS );                                       --| RECOPIEE, INDICEE A PARTIR DE 1
  MESSAGE_DOCS := MESSAGE;
  if DOCUMENTS'LENGTH > 0 then
    DOCS := new APP_FILE_LIST( 1 .. DOCUMENTS'LENGTH );
    DOCS.all := DOCUMENTS;
  end if;

end       SET_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (3)
          procedure           COUNT_APP_FILES               ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

begin
  MESSAGE := MESSAGE_DOCS;
  if DOCS = null then
    COUNT := 0;
  else
    COUNT := DOCS'LENGTH;
  end if;

end       COUNT_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (4)
          procedure           GET_APP_FILES                 ( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

begin
  if DOCS = null or else INDEX > DOCS'LAST then
    raise CONSTRAINT_ERROR;
  end if;
  THE_FILE := DOCS( INDEX );

end       GET_APP_FILES;


--______________________________________________________________________________________________________________________
                                                             --| (5)
          procedure           CLR_APP_FILES                 ( INDEX :POSITIVE ) is

begin                                                        --| INSIDE MACINTOSH : LE TYPE DU DOCUMENT
  if DOCS /= null and then INDEX <= DOCS'LAST then           --| TRAITE EST MIS A ZERO
    DOCS( INDEX ).F_TYPE := ( others => ASCII.NUL );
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


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;  --| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end       IMPL;                                              --| DANS LA TABLE DES TOCS DU SYSTEME
```

## 4b.2 Le Resource Manager écrit

La pose doit écrire la ressource de taille dans `#Bonjour`. Or l'écriture n'avait jamais servi : `ADD_RESOURCE` levait `CONSTRAINT_ERROR` et `ADD_REF` n'était qu'une ébauche. Trois défauts sont apparus en la mettant en service.

**Le pointeur de carte.** Le fichier commence par un en-tête (`IDX_DATA`, `IDX_MAP`, `MAP_LAST`) écrit par `CREATE_RES_FILE`, puis vient la carte à l'octet 257. Quand on ajoute des données, la carte doit être réécrite après elles, et l'en-tête doit dire où. Mais l'en-tête est à l'octet 0, et `SET_INDEX` (paramètre `POSITIVE`) ne peut pas y revenir : la marque de `FILES` compte depuis 0, et `SET_INDEX( FILE, 1 )` écrit au deuxième octet. La pose le montrait avec des valeurs décalées d'un octet (`IDX_DATA 65793`, soit 257 × 256 + 1, et `MAP_LAST 512`). Plutôt que de changer la convention de `FILES`, dont dépendent les lots précédents, `UPDATE_RES_FILE` écrit un **pointeur** à l'octet 257 : la marque `"RMAP"`, la position de la carte et sa taille. `OPEN_RES_FILE` le lit s'il est là. Sinon, c'est-à-dire pour un fichier jamais mis à jour, ce qui couvre tous les fichiers existants, la carte est toujours à 257, comme avant. Les données ajoutées vont alors en fin de fichier, et jamais sur les 12 octets du pointeur.

**Le corps des ressources.** `LOAD_RES_BODY` lisait dans un bloc `MEMORY.HANDLES( B_ARRAY )`, où `B_ARRAY` est un tableau d'octets de taille dynamique. Dans `HANDLES.OBJET`, le contenu `O` est déclaré avant `NEXT`. GNAT range pourtant une composante de taille dynamique **après** les composantes fixes : dans cette instance, `O` est donc à l'octet 8, alors qu'il est à l'octet 0 pour une instance de type fixe comme `HANDLES( SIZE_RES )`. Relue par le Segment Loader, la ressource avait ses huit premiers octets décalés (`PREFERRED_SIZE` lu à 0 au premier lancement, puis à 8128 Ko avec ce qui traînait dans le bloc). La lecture (`LOAD_RES_BODY`) et l'écriture (`ECRIT_CORPS`) prennent maintenant les octets à l'adresse du bloc (`for B use at H.all`), sans passer par une instance de `HANDLES`. C'est aussi plus près du Macintosh, où le corps d'une ressource est le bloc lui-même.

**Les poignées lues avec la carte.** La carte écrite sur le disque contient les poignées des ressources chargées au moment de l'écriture, qui n'ont plus de sens à la lecture. `OPEN_RES_FILE` les remet à `null` : les ressources sont rechargées à la demande.

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1903 après le lot 4a. **Ancre :** `SYS_RES_FILE : FILES.FILE_TYPE;`

Bloc à remplacer :
```ada
  SYS_RES_FILE      : FILES.FILE_TYPE;                       --| INITIALISE PAR DEFAUT
```
Bloc à insérer :
```ada
  SYS_RES_FILE      : FILES.FILE_TYPE;                       --| INITIALISE PAR DEFAUT
  RMAP                        : constant LONG     := 16#524D4150#;  --| MARQUE "RMAP" DU POINTEUR DE CARTE (LOT 4B)
```

`src/impl_sys/kalinda-resources-impl.adb`, lignes 1993–1998 après le lot 4a. **Ancre :** `LOAD_RES_BODY … package B_ARRAYS is new MEMORY.HANDLES ( B_ARRAY );`

Bloc à remplacer :
```ada
      package B_ARRAYS                  is new MEMORY.HANDLES ( B_ARRAY );  --| GESTION DE BLOCS MOBILES
      procedure INPUT_B_ARRAY           is new FILES.INPUT ( B_ARRAY );  --| PROCEDURE DE LECTURE
      H                                 : B_ARRAYS.HDL                := B_ARRAYS.NEW_HANDLE;  --| ALLOCATION DU BLOC RESSOURCE
    begin
      INPUT_B_ARRAY( FILE, H.all.all.O  );                   --| LECTURE DU BLOC RESSOURCE
      THE_REF.H :=  B_ARRAYS.TO_HDL( H );                    --| POIGNEE NON TYPEE DANS LE RES_REF
```
Bloc à insérer :
```ada
      procedure INPUT_B_ARRAY           is new FILES.INPUT ( B_ARRAY );  --| PROCEDURE DE LECTURE
      H                                 : constant HDL                := MEMORY.NEW_HANDLE( LONG( SIZE ) * 8 );  --| BLOC RESSOURCE NON TYPE DE LA TAILLE LUE
      B                                 : B_ARRAY;           --| SES OCTETS, A L'ADRESSE DU BLOC : UN BLOC TYPE
                                          for B use at H.all;  --| (HANDLES) A SON CONTENU O EN TETE, MAIS GNAT RANGE
    begin                                                    --| UN COMPOSANT DE TAILLE DYNAMIQUE (B_ARRAY) APRES NEXT :
      INPUT_B_ARRAY( FILE, B );                              --| LIRE DANS UN B_ARRAYS.HANDLES DECALAIT LES DONNEES
      THE_REF.H := H;                                        --| POIGNEE NON TYPEE DANS LE RES_REF
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2016 après le lot 4a. **Ancre :** `OPEN_RES_FILE … INPUT_RES_FILE_HEADER( FILE, RF_H );`

Bloc à remplacer :
```ada
    INPUT_RES_FILE_HEADER( FILE, RF_H );                     --| LIRE L ENTETE
```
Bloc à insérer :
```ada
    INPUT_RES_FILE_HEADER( FILE, RF_H );                     --| LIRE L ENTETE
    FILES.SET_INDEX( FILE, 257 );                            --| LA CARTE EST OU L'INDIQUE LE POINTEUR "RMAP" ECRIT PAR
    declare                                                  --| UPDATE_RES_FILE A L'OCTET 257 (L'ENTETE, A L'OCTET 0, NE
      MARQUE, IDX, NB         : LONG;                        --| PEUT PAS ETRE RECRIT : SET_INDEX N'Y RAMENE PAS) ;
    begin                                                    --| SANS POINTEUR (FICHIER JAMAIS MIS A JOUR), LA CARTE
      INPUT_LONG( FILE, MARQUE );                            --| EST A L'OCTET 257
      if MARQUE = RMAP then
        INPUT_LONG( FILE, IDX );
        INPUT_LONG( FILE, NB );
        RF_H.IDX_MAP  := IDX;
        RF_H.MAP_LAST := SHORT( NB );
      else
        RF_H.IDX_MAP  := 257;
      end if;
    end;
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2023 après le lot 4a. **Ancre :** `OPEN_RES_FILE … FILES.SET_INDEX( FILE, 257 );`

Bloc à remplacer :
```ada
      FILES.SET_INDEX( FILE, 257 );                          --| SE PLACER SUR LE DEBUT DE LA PARTIE SIGNIFICATIVE, OCTET 257
```
Bloc à insérer :
```ada
      FILES.SET_INDEX( FILE, NATURAL( RF_H.IDX_MAP ) );      --| SE PLACER SUR LA CARTE
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2035 après le lot 4a. **Ancre :** `OPEN_RES_FILE … --| LA CARTOGRAPHIE)`

Bloc à remplacer :
```ada
                                                             --| LA CARTOGRAPHIE)
```
Bloc à insérer :
```ada
                                                             --| LA CARTOGRAPHIE)
      for IR in HMAP.all.all.E.FIRST_RES_REF .. HMAP.all.all.T'LAST loop  --| LES POIGNEES ECRITES AVEC LA CARTE N'ONT PLUS DE SENS :
        HMAP.all.all.T( IR ).H := null;                      --| LES RESSOURCES SERONT CHARGEES A LA DEMANDE
        HMAP.all.all.T( IR ).ATTRS( RES_CHANGED ) := FALSE;
      end loop;
      HMAP.all.all.E.RH_COPY := RF_H;                        --| LA COPIE D'ENTETE LUE AVEC LA CARTE PEUT ETRE ANCIENNE
      if RF_H.IDX_MAP = 257 then                             --| SANS POINTEUR, LES DONNEES AJOUTEES IRONT EN FIN DE
        HMAP.all.all.E.RH_COPY.IDX_MAP := LONG( FILES.SIZE( FILE ) );  --| FICHIER, APRES LA CARTE ET LES DONNEES EXISTANTES
      end if;
      if HMAP.all.all.E.RH_COPY.IDX_MAP < 269 then           --| ET JAMAIS SUR LE POINTEUR (257 + 3 LONG)
        HMAP.all.all.E.RH_COPY.IDX_MAP := 269;
      end if;
```


`ADD_REF` ajoute une référence, et son type s'il est nouveau. Les types sont en tête de la table (`1 .. FIRST_RES_REF − 1`), chacun avec l'intervalle de ses références. La carte est donc reconstruite dans un tableau de travail, puis recopiée dans le bloc retaillé. `ECRIT_CORPS` est la procédure d'écriture commune.

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2674–2678 après le lot 4a. **Ancre :** `procedure ADD_REF … end ADD_REF;`

Bloc à remplacer :
```ada
          procedure           ADD_REF             ( THE_MAP :MAPS.HDL; TYP :RES_TYPE; NAME :STRING; R_INDEX :out RES_IDX ) is

begin
  R_INDEX := 1;
end       ADD_REF;
```
Bloc à insérer :
```ada
          procedure           ECRIT_CORPS                   ( HMAP :MAPS.HDL; OFS :LONG; THE_RESOURCE :HDL; TAILLE :NATURAL ) is  --| ECRIT UNE RESSOURCE A OFS : SA TAILLE (LONG) PUIS
                                                             --| SES OCTETS, COMME LES LIT LOAD_RES_BODY
  subtype B_ARRAY             is UBYTE_ARRAY( 1 .. TAILLE );
  procedure OUTPUT_B_ARRAY    is new FILES.OUTPUT( B_ARRAY );
  B                 : B_ARRAY;                               --| LES OCTETS DU BLOC, PRIS A SON ADRESSE (VOIR
                      for B use at THE_RESOURCE.all;         --| LOAD_RES_BODY)
begin
  SET_INDEX( HMAP.all.all.E.R_FILE, NATURAL( OFS ) );
  OUTPUT_LONG( HMAP.all.all.E.R_FILE, LONG( TAILLE ) );
  OUTPUT_B_ARRAY( HMAP.all.all.E.R_FILE, B );
end       ECRIT_CORPS;


          procedure           ADD_REF             ( THE_MAP :MAPS.HDL; TYP :RES_TYPE; NAME :STRING; R_INDEX :out RES_IDX ) is  --| AJOUTE UNE REFERENCE DE RESSOURCE DU TYPE TYP A LA CARTE :
                                                             --| LES TYPES SONT EN TETE (1 .. FIRST_RES_REF - 1), CHACUN
  N                 : constant NATURAL  := MAPS.GET_HANDLE_SIZE( THE_MAP );  --| DESIGNANT SES REFERENCES, CONTIGUES (I_FIRST_REF ..
  NT                : NATURAL           := 0;                --| I_LAST_REF). UN TYPE NOUVEAU EST AJOUTE AUX TYPES, SA
  IT                : NATURAL           := 0;                --| REFERENCE A LA FIN ; SINON LA REFERENCE SUIT CELLES DE
  AJOUT             : NATURAL;                               --| SON TYPE. LA CARTE EST RECONSTRUITE A COTE, PUIS RECOPIEE
  R                 : NATURAL;                               --| APRES RETAILLE (LE BLOC PEUT BOUGER)
  NOUVELLE_REF      : constant MAP_ELT  := ( ELT_TYP => RES_REF, ID => 0, OFS_IN_NAME => -1,
                                                       ATTRS => ( others => FALSE ), OFS_IN_DATA => 0, H => null );
begin
  if N > 0 then
    NT := NATURAL( THE_MAP.all.all.E.FIRST_RES_REF ) - 1;
  end if;
  for I in 1 .. NT loop
    if THE_MAP.all.all.T( RES_IDX( I ) ).R_TYP = TYP then
      IT := I;
    end if;
  end loop;
  if IT = 0 then AJOUT := 2; else AJOUT := 1; end if;
  declare
    ANCIEN          : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    NOUVEAU         : MAP_ELTS_ARRAY( 1 .. SHORT( N + AJOUT ) );
  begin
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := THE_MAP.all.all.T( RES_IDX( I ) );
    end loop;
    if IT = 0 then                                           --| UN TYPE DE PLUS, APRES LES AUTRES : TOUTES LES
      for I in 1 .. NT loop                                  --| REFERENCES RECULENT D'UN RANG
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
        NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
      end loop;
      R := N + 2;
      NOUVEAU( SHORT( NT + 1 ) ) := ( ELT_TYP => RES_TYP, R_TYP => TYP,
                                    I_FIRST_REF => RES_IDX( R ), I_LAST_REF => RES_IDX( R ) );
      for I in NT + 1 .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      NT := NT + 1;
    else                                                     --| UNE REFERENCE DE PLUS APRES CELLES DE SON TYPE
      R := NATURAL( ANCIEN( SHORT( IT ) ).I_LAST_REF ) + 1;
      for I in 1 .. NT loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        if I = IT then
          NOUVEAU( SHORT( I ) ).I_LAST_REF := RES_IDX( R );
        elsif NATURAL( NOUVEAU( SHORT( I ) ).I_FIRST_REF ) >= R then
          NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
          NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
        end if;
      end loop;
      for I in NT + 1 .. R - 1 loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      for I in R .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
    end if;
    MAPS.SET_HANDLE_SIZE( THE_MAP, N + AJOUT );
    for I in NOUVEAU'RANGE loop
      THE_MAP.all.all.T( RES_IDX( I ) ) := NOUVEAU( I );
    end loop;
  end;
  THE_MAP.all.all.E.FIRST_RES_REF := SHORT( NT + 1 );
  THE_MAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  R_INDEX := RES_IDX( R );
end       ADD_REF;
```


`ADD_RESOURCE` écrit la donnée tout de suite, à la place de la carte, qui recule d'autant et sera réécrite par `UPDATE_RES_FILE` ou `CLOSE_RES_FILE`.

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2683–2709 après le lot 4a. **Ancre :** `procedure ADD_RESOURCE … end ADD_RESOURCE;`

Bloc à remplacer :
```ada
          procedure           ADD_RESOURCE

          ( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is

  R_INDEX           : RES_IDX;
  HMAP              : MAPS.HDL          := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;
begin
  if THE_DATA = null or IS_RESOURCE( THE_DATA ) then
    return;
  end if;
  ADD_REF( HMAP, THE_TYPE, NAME, R_INDEX );

  declare
    ELT             : MAP_ELT           renames HMAP.all.all.T( R_INDEX );
    MH              : MAP_HEADER        renames HMAP.all.all.E;
  begin
    ELT.ID := THE_ID;
    ELT.ATTRS( RES_CHANGED ) := TRUE;
    H_SET_R_BIT( THE_DATA );
    ELT.H := THE_DATA;

    ELT.OFS_IN_DATA := BITS24( MH.RH_COPY.IDX_MAP );
    MH.RH_COPY.IDX_MAP := MH.RH_COPY.IDX_MAP + LONG( GET_HANDLE_SIZE( THE_DATA ) )
                                             + LONG'SIZE / SYSTEM.STORAGE_UNIT;
  end;

end       ADD_RESOURCE;
```
Bloc à insérer :
```ada
          procedure           ADD_RESOURCE

          ( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is

  R_INDEX           : RES_IDX;
  HMAP              : MAPS.HDL          := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;
begin
  if THE_DATA = null or IS_RESOURCE( THE_DATA ) then
    return;
  end if;
  ADD_REF( HMAP, THE_TYPE, NAME, R_INDEX );
  declare                                                    --| LA DONNEE EST ECRITE TOUT DE SUITE A LA FIN DES
    TAILLE          : constant NATURAL  := NATURAL( GET_HANDLE_SIZE( THE_DATA ) );  --| DONNEES, A LA PLACE DE LA CARTE, QUI RECULE D'AUTANT
    OFS             : constant LONG               := HMAP.all.all.E.RH_COPY.IDX_MAP;  --| ET SERA RECRITE PAR UPDATE_RES_FILE (OU CLOSE_RES_FILE)
  begin
    HMAP.all.all.T( R_INDEX ).ID          := THE_ID;
    HMAP.all.all.T( R_INDEX ).H           := THE_DATA;
    HMAP.all.all.T( R_INDEX ).OFS_IN_DATA := BITS24( OFS );
    H_SET_R_BIT( THE_DATA );
    HMAP.all.all.E.RH_COPY.IDX_MAP := OFS + LONG'SIZE / SYSTEM.STORAGE_UNIT + LONG( TAILLE );
    ECRIT_CORPS( HMAP, OFS, THE_DATA, TAILLE );
  end;

end       ADD_RESOURCE;
```


`WRITE_RES_BODY` réécrit une ressource modifiée à sa place si elle y tient, sinon en fin de données. La place qu'elle quitte n'est pas récupérée : ce sera le travail de `COMPACT_RES_FILE`.

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2758–2791 après le lot 4a. **Ancre :** `procedure WRITE_RES_BODY … end WRITE_RES_BODY;`

Bloc à remplacer :
```ada
          procedure           WRITE_RES_BODY                ( HMAP :MAPS.HDL; ELT :in out MAP_ELT; THE_RESOURCE :HDL ) is

begin
  if not ELT.ATTRS( RES_CHANGED ) then
    return;
  end if;
--  IF ELT.ATTRS(RES_PROTECTED) THEN RAISE ADD_RES_FAILED; END IF;
  declare
    OLD_SIZE        : NATURAL;
  begin
    if ELT.OFS_IN_DATA = 0 then                              --| LA RESSOURCE N'EXISTAIT PAS
      SET_INDEX( HMAP.all.all.E.R_FILE, NATURAL( HMAP.all.all.E.RH_COPY.IDX_MAP ) );
      OLD_SIZE :=  NATURAL( GET_HANDLE_SIZE( ELT.H ) );
    else
      declare
      begin
        SET_INDEX( HMAP.all.all.E.R_FILE, NATURAL( ELT.OFS_IN_DATA) );
        LIRE_RES_SIZE( HMAP, ELT, OLD_SIZE );
      end;
    end if;

    declare
      subtype B_ARRAY                   is UBYTE_ARRAY( 1 .. OLD_SIZE );
      package B_ARRAYS                  is new MEMORY.HANDLES( B_ARRAY );
      procedure OUTPUT_B_ARRAY          is new FILES.OUTPUT( B_ARRAY );
      function TO_B_ARRAY_HDL           is new UNCHECKED_CONVERSION( HDL, B_ARRAYS.HDL );
      H             : B_ARRAYS.HDL      := TO_B_ARRAY_HDL ( THE_RESOURCE );
    begin
      OUTPUT_B_ARRAY( HMAP.all.all.E.R_FILE, H.all.all.O  );
    end;
  end;
  ELT.ATTRS( RES_CHANGED ) := FALSE;

end       WRITE_RES_BODY;
```
Bloc à insérer :
```ada
          procedure           WRITE_RES_BODY                ( HMAP :MAPS.HDL; ELT :in out MAP_ELT; THE_RESOURCE :HDL ) is  --| RECRIT UNE RESSOURCE MODIFIEE : A SA PLACE SI ELLE
                                                             --| TIENT DANS L'ANCIENNE, SINON A LA FIN DES DONNEES (LA
  TAILLE, ANCIENNE  : NATURAL;                               --| PLACE QU'ELLE QUITTE N'EST PAS RECUPEREE)
begin
  if not ELT.ATTRS( RES_CHANGED ) or THE_RESOURCE = null then
    return;
  end if;
  TAILLE := NATURAL( GET_HANDLE_SIZE( THE_RESOURCE ) );
  LIRE_RES_SIZE( HMAP, ELT, ANCIENNE );
  if TAILLE > ANCIENNE then
    ELT.OFS_IN_DATA := BITS24( HMAP.all.all.E.RH_COPY.IDX_MAP );
    HMAP.all.all.E.RH_COPY.IDX_MAP := HMAP.all.all.E.RH_COPY.IDX_MAP + LONG'SIZE / SYSTEM.STORAGE_UNIT + LONG( TAILLE );
  end if;
  ECRIT_CORPS( HMAP, LONG( ELT.OFS_IN_DATA ), THE_RESOURCE, TAILLE );
  ELT.ATTRS( RES_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;

end       WRITE_RES_BODY;
```

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2814 après le lot 4a. **Ancre :** `UPDATE_RES_FILE … HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;`

Bloc à remplacer :
```ada
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
```
Bloc à insérer :
```ada
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RH_COPY.MAP_LAST := SHORT( MAPS.GET_HANDLE_SIZE( HMAP ) );  --| LE POINTEUR DE CARTE A L'OCTET 257 : OU EST LA CARTE ET
  SET_INDEX ( FILE, 257 );                                   --| COMBIEN D'ELEMENTS ELLE A (OPEN_RES_FILE LE RELIT)
  OUTPUT_LONG( FILE, RMAP );
  OUTPUT_LONG( FILE, HMAP.all.all.E.RH_COPY.IDX_MAP );
  OUTPUT_LONG( FILE, LONG( HMAP.all.all.E.RH_COPY.MAP_LAST ) );
```


## 4b.3 Le Bureau

### Les documents au double-clic

`src/finder/finder_code.adb`, ligne 466 après le lot 4a. **Ancre :** `DOSSIER_A_LANCER : FOLDER;`

Bloc à remplacer :
```ada
  DOSSIER_A_LANCER            : FOLDER;                      --| (QUI PEUVENT ETRE DEPLACEES)
```
Bloc à insérer :
```ada
  DOSSIER_A_LANCER            : FOLDER;                      --| (QUI PEUVENT ETRE DEPLACEES)
  CREATEUR_A_LANCER           : OS_TYPE;                     --| LE CREATEUR DES DOCUMENTS OUVERTS AVEC ELLE
  DOCUMENTS_A_OUVRIR                    : SEGMENT_LOADER.APP_FILE_LIST( 1 .. 16 );  --| (LOT 4B)
  NB_DOCUMENTS                          : NATURAL           := 0;
  DOCUMENT_ORPHELIN           : BOOLEAN           := FALSE;  --| UN DOCUMENT DONT LE CREATEUR EST INTROUVABLE :
  NOM_ORPHELIN                          : FILNAM;            --| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
```

`src/finder/finder_code.adb`, ligne 490 après le lot 4a. **Ancre :** `end DOSSIER_DE;`

Bloc à remplacer :
```ada
end       DOSSIER_DE;
```
Bloc à insérer :
```ada
end       DOSSIER_DE;


          procedure                     TROUVE_CREATEUR               ( CREATEUR          :OS_TYPE;  --| CHERCHE L'APPLICATION DE SIGNATURE CREATEUR : DANS LE
                                                                        PRES_DE :FOLDER;  --| VOLUME DU DOSSIER PRES_DE, PUIS DANS LES AUTRES VOLUMES
                                                                        TROUVE  :out BOOLEAN;  --| EN LIGNE ; CORBEILLES EXCLUES. LE FINDER D'ORIGINE
                                                                        NOM               :out FILNAM;  --| LISAIT LE FICHIER Desktop DE CHAQUE VOLUME (LISTE
                                                                        DOSSIER :out FOLDER )  --| 'APPL') ; ICI LE CATALOGUE EST PARCOURU (DISQUETTES)
is
  T                 : BOOLEAN           := FALSE;            --| LES PARAMETRES out NE SONT PAS LISIBLES EN ADA 83
  N                 : FILNAM;
  D                 : FOLDER;
  PREMIER : VOLUME            := NO_VOLUME;
  V                 : VOLUME;

  procedure CHERCHE ( F :FOLDER; PROFONDEUR :NATURAL ) is
    I               : POSITIVE                    := 1;
    CI              : CATINFO;
  begin
    while not T loop
      begin
        CI := GET_CAT_INFO( ":", F, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => return;
      end;
      declare
        NOM_EL      : constant STRING   := CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
          if CI.IFOL /= 2 and PROFONDEUR < 16 then           --| PAS LA CORBEILLE
            CHERCHE( ACCESS_FOLDER( ":" & NOM_EL, F ), PROFONDEUR + 1 );
          end if;
        elsif NOM_EL'LENGTH > 0 and then NOM_EL( NOM_EL'FIRST ) /= '#' then  --| PAS LES PARTIES RESSOURCES
          declare
            FI      : FINFO;
          begin
            GET_F_INFO( ":" & NOM_EL, F, FI );
            if FI.ELTYP = FILE_ELT and then FI.FILETYPE = "APPL" and then FI.CREATOR = CREATEUR then
              T := TRUE; N := CI.NAME; D := F;
            end if;
          end;
        end if;
      end;
      I := I + 1;
    end loop;
  end CHERCHE;

  procedure CHERCHE_VOLUME ( VOL :VOLUME ) is
  begin
    if not T and then not GET_VOL_INFO( VOL ).FLAGS( IS_OFFLINE ) then
      CHERCHE( ROOT_FOLDER( VOL ), 0 );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| VOLUME ILLISIBLE : LE SUIVANT
  end CHERCHE_VOLUME;

begin
  if PRES_DE /= NO_FOLDER then
    PREMIER := PARVOL( PRES_DE );
    CHERCHE_VOLUME( PREMIER );
  end if;
  V := FIRST_VOLUME;
  while not T and V /= NO_VOLUME loop
    if V /= PREMIER then
      CHERCHE_VOLUME( V );
    end if;
    V := NEXT_VOL( V );
  end loop;
  TROUVE := T; NOM := N; DOSSIER := D;
end       TROUVE_CREATEUR;
```

`src/finder/finder_code.adb`, ligne 1688 après le lot 4a. **Ancre :** `LANCE_APPLICATION … R := LAUNCH( NOM, DOSSIER_A_LANCER );`

Bloc à remplacer :
```ada
      R := LAUNCH( NOM, DOSSIER_A_LANCER );                  --| LES FENETRES LAISSEES PAR L'APPLICATION SONT
```
Bloc à insérer :
```ada
      SET_APP_FILES( APP_OPEN, DOCUMENTS_A_OUVRIR( 1 .. NB_DOCUMENTS ) );  --| LES DOCUMENTS OUVERTS AVEC ELLE (AUCUN SI L'ON A
      NB_DOCUMENTS := 0;                                     --| OUVERT L'APPLICATION ELLE-MEME)
      R := LAUNCH( NOM, DOSSIER_A_LANCER );                  --| LES FENETRES LAISSEES PAR L'APPLICATION SONT
```


L'alerte est donnée une fois l'événement traité, comme le lancement, et pas au milieu du double-clic :

`src/finder/finder_code.adb`, ligne 1719 après le lot 4a. **Ancre :** `end LANCE_APPLICATION;`

Bloc à remplacer :
```ada
  end LANCE_APPLICATION;
```
Bloc à insérer :
```ada
  end LANCE_APPLICATION;


  procedure SIGNALE_ORPHELIN is                              --| UN DOCUMENT DONT AUCUN VOLUME MONTE NE CONTIENT
    NOM                       : constant STRING             := NOM_ORPHELIN.S( 1 .. NATURAL( NOM_ORPHELIN.LEN ) );  --| LE CREATEUR
  begin
    DOCUMENT_ORPHELIN := FALSE;
    DIALOGS.PARAM_TEXT( "Impossible d'ouvrir le document """ & NOM & """ : son application est introuvable." );
    declare
      INUTILE       : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
    begin
      null;
    end;
  end SIGNALE_ORPHELIN;
```

`src/finder/finder_code.adb`, lignes 1917–1919 après le lot 4a. **Ancre :** `if LANCEMENT_DEMANDE then … end if;`

Bloc à remplacer :
```ada
      if LANCEMENT_DEMANDE then                              --| UNE APPLICATION OUVERTE PENDANT CET EVENEMENT
        LANCE_APPLICATION;
      end if;
```
Bloc à insérer :
```ada
      if LANCEMENT_DEMANDE then                              --| UNE APPLICATION OUVERTE PENDANT CET EVENEMENT
        LANCE_APPLICATION;
      elsif DOCUMENT_ORPHELIN then                           --| OU UN DOCUMENT SANS SON APPLICATION
        SIGNALE_ORPHELIN;
      end if;
```


Dans `finder_code-lists.adb`, l'ébauche imbriquée est retirée :

`src/finder/finder_code-lists.adb`, lignes 1193–1232 (40 lignes, voir le patch). **Ancre :** `-------------- … (TROUVE_CREATEUR imbriqué, ébauche Pascal)`

Bloc à insérer à la place :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```


Le traitement d'un fichier double-cliqué, qui ne savait lancer qu'une application, distingue maintenant document et application :

`src/finder/finder_code-lists.adb`, lignes 1250–1281 (32 lignes, voir le patch). **Ancre :** `TRAITE_FICHIER … declare … end TRAITE_FICHIER;`

Bloc à insérer à la place :
```ada
            declare
              ICI             : constant FOLDER   := DOSSIER_DE( ( LST=> DL, IDX=> NELT ) );  --| LE DOSSIER DE L'ELEMENT
              CE_FICHIER      : constant SEGMENT_LOADER.APP_FILE      := ( ICI, DII.FILETYPE, DL.all.all.T( NELT ).NAME );
              TROUVE          : BOOLEAN;
              NOM_APPLI       : FILNAM;
              DOSSIER_APPLI   : FOLDER;
            begin
              if DII.FILETYPE /= "APPL" then                 --| UN DOCUMENT : LANCER SON CREATEUR, QUI LE RECEVRA
                if LANCEMENT_DEMANDE then                    --| UNE APPLICATION EST DEJA DEMANDEE (SELECTION
                  if DII.CREATOR = CREATEUR_A_LANCER and NB_DOCUMENTS < DOCUMENTS_A_OUVRIR'LAST then  --| MULTIPLE) : LE DOCUMENT S'AJOUTE AUX SIENS S'IL
                    NB_DOCUMENTS := NB_DOCUMENTS + 1;        --| A LE MEME CREATEUR
                    DOCUMENTS_A_OUVRIR( NB_DOCUMENTS ) := CE_FICHIER;
                  end if;
                else
                  TROUVE_CREATEUR( DII.CREATOR, ICI, TROUVE, NOM_APPLI, DOSSIER_APPLI );
                  if TROUVE then
                    LANCEMENT_DEMANDE := TRUE;               --| LE BUREAU LA LANCERA (LANCE_APPLICATION) UNE
                    NOM_A_LANCER      := NOM_APPLI;          --| FOIS L'EVENEMENT TRAITE
                    DOSSIER_A_LANCER  := DOSSIER_APPLI;
                    CREATEUR_A_LANCER := DII.CREATOR;
                    NB_DOCUMENTS      := 1;
                    DOCUMENTS_A_OUVRIR( 1 ) := CE_FICHIER;
                  elsif not DOCUMENT_ORPHELIN then           --| ALERTE APRES L'EVENEMENT (SIGNALE_ORPHELIN)
                    DOCUMENT_ORPHELIN := TRUE;
                    NOM_ORPHELIN      := DL.all.all.T( NELT ).NAME;
                  end if;
                end if;
              elsif not DII.FLAGS ( OPENED ) then            --| UNE APPLICATION : LA LANCER SEULE
                LANCEMENT_DEMANDE := TRUE;
                NOM_A_LANCER      := DL.all.all.T( NELT ).NAME;
                DOSSIER_A_LANCER  := ICI;
                NB_DOCUMENTS      := 0;
              end if;
            end     TRAITE_FICHIER;
```


### Les parties ressources ne sont pas des éléments

La partie ressources `#NOM` est un fichier du catalogue. Dans une fenêtre, elle apparaissait comme un élément (« #Bonjour »). Elle fait partie de son fichier, comme dans `TREEINFO` et dans les tailles des informations :

`src/finder/finder_code-lists.adb`, ligne 1024 après le lot 4a. **Ancre :** `return not F( INVISIBLE ) and not F( ON_DESK );`

Bloc à remplacer :
```ada
        return not F( INVISIBLE ) and not F( ON_DESK );
```
Bloc à insérer :
```ada
        return not F( INVISIBLE ) and not F( ON_DESK )       --| NI LA PARTIE RESSOURCES "#NOM" D'UN FICHIER, QUI FAIT
               and not ( CI.NAME.LEN > 0 and then CI.NAME.S( 1 ) = '#' );  --| PARTIE DU FICHIER (COMME DANS TREEINFO)
```


### Le placement des icônes

En posant trois fichiers, toutes les icônes se plaçaient en (0, 0). `PLACELESNONPLACES` gardait un `renames` sur un élément de la liste pendant que `NEW_LOC_IN_LIST` allouait. Le bloc de la liste pouvait alors être déplacé, et la position s'écrivait dans l'ancien bloc. C'est la règle déjà rencontrée : pas de `renames` d'un bloc à travers une allocation. La position est maintenant calculée puis affectée par indice.

`src/finder/finder_code-lists.adb`, lignes 1124–1145 (22 lignes, voir le patch). **Ancre :** `procedure PLACELESNONPLACES … end PLACELESNONPLACES;`

Bloc à insérer à la place :
```ada
    procedure                 PLACELESNONPLACES             ( FL :FLIST; WRECT :in out RECT )
                              -----------------
    is                                                       --| PLUS DE renames DU BLOC DE LA LISTE : NEW_LOC_IN_LIST
      OUVERTURE     : RECT;                                  --| ALLOUE DES REGIONS, LE BLOC PEUT BOUGER, ET LA PLACE
    begin                                                    --| ETAIT ECRITE A L'ANCIENNE ADRESSE (PLUSIEURS ELEMENTS
      if FL = DESKTOP_LIST then                              --| NON PLACES RESTAIENT EN (0, 0)). L'OUVERTURE EST
        OUVERTURE := GET_W_MGR_PORT.all.all.O.PORT_RECT;     --| CALCULEE UNE FOIS (ELLE RETRECISSAIT A CHAQUE ELEMENT)
      else
        OUVERTURE := WRECT;
        OUVERTURE.BOT_RIGHT.H := OUVERTURE.BOT_RIGHT.H - SCROLLER_WIDTH + 1;
        OUVERTURE.BOT_RIGHT.V := OUVERTURE.BOT_RIGHT.V - SCROLLER_WIDTH + 1;
      end if;
      for NELT in FL.all.all.T'range loop
        if FL.all.all.T( NELT ).INFO.ICON_LOCUS = (-32768, -32768)  --| MARQUE "NON PLACE" DU FINDER
        or FL.all.all.T( NELT ).INFO.ICON_LOCUS = (0, 0) then  --| POSITION INITIALE DONNEE PAR FILES (FORMAT, CREATE)
          declare
            LIEU    : constant POINT    := NEW_LOC_IN_LIST( FL, NELT, OUVERTURE );
          begin
            FL.all.all.T( NELT ).INFO.ICON_LOCUS := LIEU;
            FL.all.all.E.MODIFIED := TRUE;
          end;
        end if;
      end loop;
      WRECT := OUVERTURE;

    end   PLACELESNONPLACES;
```


### Lire les informations

`src/finder/finder_code-lists.adb`, ligne 1702 après le lot 4a. **Ancre :** `EDITEUR : constant TE_HDL := WI.all.all.O.HEAP_SIZE_TEXT;`

Bloc à remplacer :
```ada
  EDITEUR           : constant TE_HDL             := WI.all.all.O.HEAP_SIZE_TEXT;  --| TAILLE MEMOIRE D'UNE APPLICATION (null SINON)
```
Bloc à insérer :
```ada
  EDITEUR           : constant TE_HDL             := WI.all.all.O.HEAP_SIZE_TEXT;  --| TAILLE MEMOIRE D'UNE APPLICATION (null SINON)
  MEMOIRE : constant STRING             := SANS_BLANCS( WI.all.all.O.CHN_TAILLE_TAS_SOUHAITE );  --| TAILLE DE ZONE D'UNE APPLICATION (LOT 4B)
```

`src/finder/finder_code-lists.adb`, ligne 1729 après le lot 4a. **Ancre :** `RUBRIQUE( MODIFIE_LE_STR, MODIFIE );`

Bloc à remplacer :
```ada
  RUBRIQUE( MODIFIE_LE_STR, MODIFIE );
```
Bloc à insérer :
```ada
  RUBRIQUE( MODIFIE_LE_STR, MODIFIE );

  if MEMOIRE /= "" then                                      --| APPLICATION : SA TAILLE MEMOIRE
    V := V + 6;
    RUBRIQUE( MEMOIRE_STR, MEMOIRE );
  end if;
```

`src/finder/finder_code-lists.adb`, ligne 1837 après le lot 4a. **Ancre :** `CHN_LIEU : STRING( 1 .. 64 ) := CADRE( "Bureau", 64 );`

Bloc à remplacer :
```ada
    CHN_LIEU        : STRING( 1 .. 64 )           := CADRE( "Bureau", 64 );
```
Bloc à insérer :
```ada
    CHN_LIEU        : STRING( 1 .. 64 )           := CADRE( "Bureau", 64 );
    CHN_MEMOIRE     : STRING( 1 .. 32 )           := ( others => ' ' );  --| TAILLE DE ZONE D'UNE APPLICATION
```

`src/finder/finder_code-lists.adb`, lignes 1891–1894 après le lot 4a. **Ancre :** `if FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.FILETYPE = "APPL" then`

Bloc à remplacer :
```ada
          if FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.FILETYPE = "APPL" then
            CHN_GENRE := CADRE( "Application", 64 );
          elsif FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.CREATOR( 1 ) > ' ' then  --| LE CREATEUR EN ATTENDANT DE TROUVER SON NOM
            CHN_GENRE := CADRE( "Document " & STRING( FLE.INFO.CREATOR ), 64 );  --| (TROUVE_CREATEUR, AVEC LE LANCEMENT)
```
Bloc à insérer :
```ada
          if FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.FILETYPE = "APPL" then
            CHN_GENRE := CADRE( "Application", 64 );
            CHN_MEMOIRE := CADRE( IMAGE_DE( SEGMENT_LOADER.APP_MEMORY_SIZE( NOM, FOLD ) / 1024 ) & " Ko", 32 );  --| SA RESSOURCE DE TAILLE
          elsif FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.CREATOR( 1 ) > ' ' then  --| LE NOM DE SON APPLICATION, SINON SON CREATEUR
            declare
              TROUVE          : BOOLEAN;
              NOM_APPLI       : FILNAM;
              DOSSIER_APPLI   : FOLDER;
            begin
              TROUVE_CREATEUR( FLE.INFO.CREATOR, FOLD, TROUVE, NOM_APPLI, DOSSIER_APPLI );
              if TROUVE then
                CHN_GENRE := CADRE( "Document " & NOM_APPLI.S( 1 .. NATURAL( NOM_APPLI.LEN ) ), 64 );
              else
                CHN_GENRE := CADRE( "Document " & STRING( FLE.INFO.CREATOR ), 64 );
              end if;
            end;
```


La fenêtre d'une application a une ligne de plus, pour la mémoire :

`src/finder/finder_code-lists.adb`, lignes 1908–1909 après le lot 4a. **Ancre :** `D : constant SHORT := SHORT( 20 * ( DECALAGE_INFO mod 8 ) );`

Bloc à remplacer :
```ada
      D             : constant SHORT              := SHORT( 20 * ( DECALAGE_INFO mod 8 ) );
      NW            : WINDOW                      := NEW_WINDOW( ( ( H => 40 + D, V => 60 + D ), ( H => 330 + D, V => 200 + D ) ),
```
Bloc à insérer :
```ada
      D             : constant SHORT              := SHORT( 20 * ( DECALAGE_INFO mod 8 ) );
      M             : constant SHORT              := SHORT( 20 * BOOLEAN'POS( CHN_MEMOIRE( 1 ) /= ' ' ) );  --| UNE LIGNE DE PLUS POUR LA MEMOIRE D'UNE APPLICATION
      NW            : WINDOW                      := NEW_WINDOW( ( ( H => 40 + D, V => 60 + D ), ( H => 330 + D, V => 200 + D + M ) ),
```

`src/finder/finder_code-lists.adb`, ligne 1935 après le lot 4a. **Ancre :** `CHN_TAILLE_TAS_SOUHAITE => ( others => ' ' ),`

Bloc à remplacer :
```ada
          CHN_TAILLE_TAS_SOUHAITE                 => ( others => ' ' ),
```
Bloc à insérer :
```ada
          CHN_TAILLE_TAS_SOUHAITE                 => CHN_MEMOIRE,
```


Inside Macintosh rend la taille modifiable dans cette fenêtre. Ici, elle est affichée seulement : la modifier demandera d'écrire la ressource depuis le Bureau, ce que le Resource Manager sait maintenant faire.

## 4b.4 La pose

`pose_appli.sh` prend une taille de zone en Ko (384 par défaut) et crée la partie ressources `#NOM` avec la ressource `'SIZE'` −1. Le même programme pose un document : un fichier texte d'une ligne, avec son type et son créateur. `pose_document.sh` n'est qu'un raccourci pour ce mode. Dans les deux cas, ce qui existait sous ce nom, données et ressources, est d'abord supprimé.

```
scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256
scripts/pose_document.sh FA Lettre TEXT BJOR "Chère Kalinda, ceci est une lettre."
```

`src/essais/pose_appli.adb` (module entier) :

```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        POSE_APPLI                    POSE D'UNE APPLICATION OU D'UN DOCUMENT SUR UN VOLUME KALINDA, SANS BUREAU (DEMONSTRATEUR 4,
--                                      LOT 4B)
--
--        LANCE PAR scripts/pose_appli.sh. L'ENTREE STANDARD DONNE "I FA" (INSERTION DU VOLUME), PUIS :
--          APPL, LE NOM DU FICHIER A CREER A LA RACINE, LE CHEMIN SUR L'HOTE DE LA BIBLIOTHEQUE DE L'APPLICATION, SON
--          CREATEUR (4 LETTRES) ET SA TAILLE MEMOIRE EN KO. LE FICHIER EST DE TYPE APPL ; SA PARTIE DONNEES CONTIENT LE
--          CHEMIN (C'EST CE QUE LIT LE SEGMENT LOADER), SA PARTIE RESSOURCES "#NOM" LA RESSOURCE DE TAILLE (SIZE -1) ;
--        OU :
--          DOCU, LE NOM DU DOCUMENT, SON TYPE, SON CREATEUR ET UNE LIGNE DE TEXTE, SON CONTENU.
--        UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.
--
--        UN VOLUME ISSU DU FA.xz DU LOT 0 DOIT D'ABORD ETRE REPARE (scripts/repare_volume_lot0.py) : SA CARTE DONNAIT
--        LIBRE LE PREMIER BLOC DE Desktop, QUE LA POSE AURAIT ECRASE.

with TEXT_IO, IO_EXCEPTIONS;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

          procedure           POSE_APPLI                    is

  use FILES, EVENTS;

  procedure ECRIT is new OUTPUT( CHARACTER );

  VOL                                   : VOLUME;
  RACINE                      : FOLDER;
  MODE                                  : STRING( 1 .. 8 );
  NOM, CHEMIN, CREATEUR, TAILLE         : STRING( 1 .. 200 );
  LM, LN, LC, LR, LT                    : NATURAL;
  package TAILLES             is new MEMORY.HANDLES( SEGMENT_LOADER.SIZE_RES );
  F                                     : FILE_TYPE;
  FI                                    : FINFO;

begin
  ASM_CODE.ALIT;

  declare                                                    --| OUVRIR LES PILOTES, COMME LE BUREAU
    NB_DRIVERS                          : SHORT                       := RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );
    DRVR                      : DEVICES.DRIVER;
    RES_H                     : MEMORY.HDL;
    ID                                  : SHORT;
    RTYP                      : TYPES.RES_TYPE;
    NAME                      : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;

  declare                                                    --| ATTENDRE L'INSERTION DU VOLUME
    E                                   : EVENTS.EVENT_RECORD;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, E );
      exit when E.WHAT = EVENTS.DISK_EVENT;
      delay 0.1;
    end loop;
  end;

  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );

  TEXT_IO.GET_LINE( MODE, LM );                              --| APPL OU DOCU
  TEXT_IO.GET_LINE( NOM, LN );
  TEXT_IO.GET_LINE( CHEMIN, LC );                            --| CHEMIN, OU TYPE DU DOCUMENT
  TEXT_IO.GET_LINE( CREATEUR, LR );
  TEXT_IO.GET_LINE( TAILLE, LT );                            --| TAILLE EN KO, OU TEXTE DU DOCUMENT

  for PARTIE in 1 .. 2 loop                                  --| UN FICHIER DE MEME NOM, ET SA PARTIE
    declare                                                  --| RESSOURCES, SONT REMPLACES
      R                                 : FOLDER            := RACINE;
    begin
      if PARTIE = 1 then
        CAT_DELETE( ":" & NOM( 1 .. LN ), R );
      else
        CAT_DELETE( ":#" & NOM( 1 .. LN ), R );
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;
    end;
  end loop;

  if MODE( 1 .. LM ) = "DOCU" then                           --| UN DOCUMENT : SON TEXTE, SON TYPE, SON
    CREATE( ":" & NOM( 1 .. LN ), RACINE );                  --| CREATEUR
    OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
    for I in 1 .. LT loop
      ECRIT( F, TAILLE( I ) );
    end loop;
    ECRIT( F, ASCII.LF );
    CLOSE( F );
    GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    for I in 1 .. 4 loop
      if I <= LC then FI.FILETYPE( I ) := CHEMIN( I ); else FI.FILETYPE( I ) := ' '; end if;
      if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
    end loop;
    SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    FLUSH_VOL( VOL );
    TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> document " & CHEMIN( 1 .. LC ) & " de " & CREATEUR( 1 .. LR ) );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    return;
  end if;

  CREATE( ":" & NOM( 1 .. LN ), RACINE );
  OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
  for I in 1 .. LC loop
    ECRIT( F, CHEMIN( I ) );
  end loop;
  ECRIT( F, ASCII.LF );
  CLOSE( F );

  GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
  FI.FILETYPE := ( 'A', 'P', 'P', 'L' );
  for I in 1 .. 4 loop
    if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
  end loop;
  SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );

  declare                                                    --| SA PARTIE RESSOURCES : LA RESSOURCE DE TAILLE
    KO                                  : constant LONG               := LONG'VALUE( TAILLE( 1 .. LT ) );
    RF                                  : FILE_TYPE;
    H                                   : TAILLES.HDL                 := TAILLES.NEW_HANDLE;
  begin
    H.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => KO * 1024, MINIMUM_SIZE => KO * 1024 );
    RESOURCES.CREATE_RES_FILE( NOM( 1 .. LN ), RACINE );
    RESOURCES.OPEN_RES_FILE( RF, NOM( 1 .. LN ), RACINE );
    RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( H ), SEGMENT_LOADER.SIZE_RES_TYPE, SEGMENT_LOADER.SIZE_RES_ID, "" );
    RESOURCES.CLOSE_RES_FILE( RF );
  end;
  FLUSH_VOL( VOL );

  TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> " & CHEMIN( 1 .. LC ) & ", " & TAILLE( 1 .. LT ) & " Ko" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end POSE_APPLI;
```

`scripts/pose_appli.sh` (module entier) :

```bash
#!/bin/bash
#         POSE_APPLI.SH     POSE D'UNE APPLICATION SUR UN VOLUME KALINDA (DEMONSTRATEUR 4)
#
#         CREE A LA RACINE DU VOLUME UN FICHIER DE TYPE APPL DONT LA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE,
#         DE LA BIBLIOTHEQUE DE L'APPLICATION (make_appli_x86_64_X11.sh). LE BUREAU LA LANCE PAR UN DOUBLE-CLIC.
#
#         USAGE       scripts/pose_appli.sh VOLUME NOM BIBLIOTHEQUE [CREATEUR [TAILLE_KO]]
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256
#                     scripts/pose_appli.sh --document VOLUME NOM TYPE CREATEUR TEXTE    (OU scripts/pose_document.sh)
#                     ex. scripts/pose_document.sh FA Lettre TEXT BJOR "Bonjour de la lettre"
#         LA TAILLE (384 KO PAR DEFAUT) VA DANS LA RESSOURCE DE TAILLE DE L'APPLICATION (LOT 4B).
#         ECRAN       Xvfb S'IL EST INSTALLE (SUR UN NUMERO D'ECRAN LIBRE), SINON L'ECRAN DE LA SESSION ($DISPLAY) :
#                     UNE FENETRE KALINDA S'Y OUVRE LE TEMPS DE LA POSE. KALINDA_ECRAN=:N IMPOSE UN ECRAN.
#         PREALABLE   LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" = "--document" ]; then
          shift
          VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; TYPE_DOC=${3:?TYPE}; CREATEUR=${4:?CREATEUR}; TEXTE=${5:-}
          LIGNES=$(printf 'DOCU\n%s\n%s\n%s\n%s' "$NOM" "$TYPE_DOC" "$CREATEUR" "$TEXTE")
else
          VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; BIBLIOTHEQUE=$(readlink -f "${3:?BIBLIOTHEQUE}")
          CREATEUR=${4:-????}; TAILLE=${5:-384}
          LIGNES=$(printf 'APPL\n%s\n%s\n%s\n%s' "$NOM" "$BIBLIOTHEQUE" "$CREATEUR" "$TAILLE")
fi
TRAVAIL=$(mktemp -d)

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -q -a -D ../build_x86_64_X11 -o ../pose_appli_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
          ../src/essais/pose_appli.adb -largs kalinda_x11.o -lX11 -pthread > "$TRAVAIL/construction.txt" 2>&1 \
          || { cat "$TRAVAIL/construction.txt"; exit 2; }

XPID=
trap '[ -n "$XPID" ] && kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
if [ -n "${KALINDA_ECRAN:-}" ]; then
          export DISPLAY=$KALINDA_ECRAN
elif command -v Xvfb >/dev/null 2>&1; then
          N=79
          while [ -e /tmp/.X11-unix/X$N ] || [ -e /tmp/.X$N-lock ]; do N=$((N + 1)); done
          Xvfb :$N -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
          for I in $(seq 1 50); do [ -e /tmp/.X11-unix/X$N ] && break; sleep 0.1; done
          if [ -e /tmp/.X11-unix/X$N ]; then
                    export DISPLAY=:$N
          else
                    kill $XPID 2>/dev/null; XPID=
                    echo "Xvfb N'A PAS DEMARRE SUR :$N, ESSAI SUR L'ECRAN DE LA SESSION"
          fi
fi
[ -n "${DISPLAY:-}" ] || { echo "PAS D'ECRAN : INSTALLER xvfb, OU LANCER DEPUIS LA SESSION GRAPHIQUE"; exit 2; }
ln -s "$VOLUME" "$TRAVAIL/FA"
( cd "$TRAVAIL" && printf 'I FA\n%s\n' "$LIGNES" | timeout 120 "$RACINE/pose_appli_x86_64_X11" ) \
          > "$TRAVAIL/pose.txt" 2>&1
grep -E '^(POSE|ECHEC|raised|KALINDA)' "$TRAVAIL/pose.txt"
grep -q '^POSE ' "$TRAVAIL/pose.txt"
```

`scripts/pose_document.sh` (nouveau) :

```bash
#!/bin/bash
#         POSE_DOCUMENT.SH  POSE D'UN DOCUMENT SUR UN VOLUME KALINDA (LOT 4B)
#
#         USAGE       scripts/pose_document.sh VOLUME NOM TYPE CREATEUR TEXTE
#                     ex. scripts/pose_document.sh FA Lettre TEXT BJOR "Bonjour de la lettre"
#         LE DOCUMENT CONTIENT LA LIGNE TEXTE ; SON CREATEUR DESIGNE L'APPLICATION QUE LE BUREAU LANCERA POUR L'OUVRIR.

exec "$(dirname "$0")/pose_appli.sh" --document "$@"
```

## 4b.5 Bonjour lit ses documents

Au démarrage, Bonjour appelle `COUNT_APP_FILES`. S'il a des documents, il lit la première ligne du premier, puis les marque tous traités (`CLR_APP_FILES`). Sa fenêtre affiche le nom du document, leur nombre et la ligne lue. La fenêtre gagne 50 points de hauteur pour ces deux lignes.

```ada
--        BONJOUR                       APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--        UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--        SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--        UN CLIC DANS LA FENETRE : FIN NORMALE. SA CASE DE FERMETURE : EXIT_TO_SHELL. LA TOUCHE E : EXCEPTION NON TRAITEE.
--        DEPUIS LE LOT 4A, LE PROGRAMME A SA PROPRE ZONE ; LA BIBLIOTHEQUE EST DECHARGEE A SA FIN (LANCEMENT NUMERO 1 A
--        CHAQUE FOIS). LOT 4B : SA TAILLE MEMOIRE VIENT DE SA RESSOURCE DE TAILLE ; OUVERT PAR UN DOCUMENT (CREATEUR
--        BJOR), IL AFFICHE LE NOM ET LA PREMIERE LIGNE DU DOCUMENT RECU (COUNT_APP_FILES, GET_APP_FILES).

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

          procedure           BONJOUR                       is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 320 ) );
  W                                     : WINDOW;
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;
  NB_DOCS                     : NATURAL           := 0;
  DOC_NOM                     : FILNAM;
  DOC_TEXTE                             : STRING( 1 .. 50 ) := ( others => ' ' );
  DOC_LONGUEUR                          : NATURAL           := 0;

  procedure LIS                         is new FILES.INPUT( CHARACTER );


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
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    if NB_DOCS = 0 then
      LIGNE( 156, "Aucun document." );
    else
      LIGNE( 156, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 174, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_DOCUMENTS is                                 --| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE                             : APP_MESSAGE;       --| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC                                 : APP_FILE;          --| MARQUES TRAITES
    F                                   : FILES.FILE_TYPE;
    C                                   : CHARACTER;
  begin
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


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE                          is array ( 1 .. 3 ) of NATURAL;
    T                                   : TABLE                       := ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;                     --| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  LIS_DOCUMENTS;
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
        if F = W then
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
      if E.VALUE mod 256 = CHARACTER'POS( 'e' ) or E.VALUE mod 256 = CHARACTER'POS( 'E' ) then
        EXCEPTION_VOLONTAIRE( E.VALUE );
      end if;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end BONJOUR;
```

Le scénario `application` de `scripts/essai_x11.sh` pose Bonjour (256 Ko), Lettre (`TEXT`, `BJOR`) et Orphelin (`TEXT`, `ZZZZ`). Il ouvre ensuite Lettre, puis Bonjour seul, lit les informations des deux, ouvre Orphelin (alerte) et termine par la touche E.

## Essais

| Essai | Résultat |
|---|---|
| les 27 scénarios du Bureau | vivants, sans exception dans les consoles ; `arret` code 0 ; `application` : document transmis, zone de 256 Ko, Mémoire 256 Ko, « Document Bonjour », alerte de l'orphelin, arrêt sur `CONSTRAINT_ERROR` (attendu) |
| `scripts/essai_catalogue.sh` | 0 échec ; session 1 : les mêmes 64 contrôles qu'au lot 4a (le résumé en compte 63, parce qu'une ligne « OK » est collée à l'invite `DISK`) ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f et 3e | codes 0 |
| relecture d'une ressource écrite | `'SIZE'` relue 262144 / 262144 après fermeture et réouverture de `#Bonjour` |
| cibles | X11, framebuffer et application Bonjour construits |

## Ce qui reste (lot 4c et suivants)

- **Le menu des programmes** et les programmes concurrents : le jeton pris et rendu dans `GET_NEXT_EVENT`.
- **La base du Bureau** (`BNDL`, `FREF` dans `Desktop`) : les icônes propres des applications et de leurs documents, et une recherche du créateur sans parcourir les catalogues.
- **Imprimer** (`APP_PRINT`) depuis le menu Fichier, et l'ouverture d'un document glissé sur l'icône d'une application.
- **La taille mémoire modifiable** dans Lire les informations, écrite dans `'SIZE'`.
- **`COMPACT_RES_FILE`**, pour récupérer la place des ressources déplacées.
- **Les icônes redessinées** (corbeille, dossier) : à intégrer dès que tu envoies les fichiers PBM.
