# KALINDA — Lot 4a : le Segment Loader

Base : démonstrateur 4 appliqué, correctif du 4 décembre compris. Patch : `KALINDA_LOT_4A.patch` (`git diff demo4 lot4a`, sans `FA.xz`), 20 fichiers (+550 / −203 lignes), dont 4 nouveaux et 2 supprimés.

Les numéros de ligne se rapportent à l'état après le démonstrateur 4. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

**`FA.xz` n'est pas dans le patch**, parce qu'un patch texte ne porte pas un fichier binaire. Après application du patch, il faut le réparer en place :
```
python3 scripts/repare_volume_lot0.py FA.xz
```
Fais de même sur tes copies de travail tirées de `FA.xz` (`python3 scripts/repare_volume_lot0.py FA`). Le script ne change que 3 octets et ne touche à rien si le défaut est absent (voir 4a.5).

## Objet

Le démonstrateur chargeait une application et l'exécutait dans une tâche Ada, mais elle partageait tout avec le Bureau. Ce lot en fait un vrai lancement de programme, sur le modèle du Segment Loader d'Inside Macintosh (II-53), avec les structures que le noyau de KALINDA avait prévues :

| | Démonstrateur 4 | Lot 4a |
|---|---|---|
| Interface | paquetage `LANCEUR` du Bureau | unité `SEGMENT_LOADER` du Toolbox (n° 18 de `DISPATCH`) : `LAUNCH`, `EXIT_TO_SHELL` |
| Tâche courante (`CUR_TSK`) | celle du Bureau | celle du programme : bloc de tâche déclaré au noyau, jeton Toolbox |
| Globales (port, dossier courant, ressources) | celles du Bureau | les siennes ; son dossier courant est celui du fichier APPL |
| Mémoire | la zone du Bureau | sa zone (384 Ko, prise dans la zone origine), rendue à sa fin |
| Fenêtres | toutes visibles de l'application ; nettoyage par le Bureau | `FRONT_WINDOW` et les mises à jour : les siennes seulement ; retirées par le Segment Loader |
| Fin | retour de la procédure principale | aussi `EXIT_TO_SHELL` |
| Bibliothèque | restait chargée (état conservé) | finalisée et déchargée : un nouveau lancement relit la bibliothèque, éventuellement reconstruite entre-temps |
| `FA.xz` | `Desktop` retiré par la pose | volume réparé ; blocs libres recomptés au montage |

![Lancement, fin normale, relance (lancement numéro 1 : la bibliothèque a été relue), EXIT_TO_SHELL, arrêt sur exception, reprise](KALINDA_LOT_4A_application.png)

La console du scénario `application` :
```
SEGMENT_LOADER : Bonjour (/…/appli_x86_64_X11/libbonjour.so)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
SEGMENT_LOADER : Bonjour (/…/appli_x86_64_X11/libbonjour.so)
SEGMENT_LOADER : Bonjour TERMINE, NORMAL_EXIT, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
SEGMENT_LOADER : Bonjour (/…/appli_x86_64_X11/libbonjour.so)
SEGMENT_LOADER : Bonjour TERMINE, CONSTRAINT_ERROR_RAISED, ZONE ORIGINE : 15560608 -> 15560640 OCTETS LIBRES
```
La zone origine retrouve sa place libre à chaque fin de programme : la zone du programme lui est rendue entière. Les 32 octets de plus tiennent au réarrangement des blocs, et ce sont 32 octets libres de plus, pas de moins.

## Comment un programme est lancé

```
  Bureau (tâche du système)                          tâche PROGRAMME (SEGMENT_LOADER)
  ─────────────────────────                          ──────────────────────────────────
  LAUNCH( NOM, DOSSIER )
    lit le chemin (fichier APPL)
    CHARGEUR_HOTE.CHARGE : dlopen,
      écrit DISPATCH.BASE_TOC
    zone : NEW_ZONE( 384 Ko ) dans ORIG_ZONE
    globales : port du WMgr, dossier du fichier
    NEW_PROG, DECLARE_TSK
    INTERACTIVE_TSK := T
    SET_CUR_TSK( T )         ── jeton ──►
    new PROGRAMME ; DEMARRE ───────────►       NOMinit, _ada_NOM
    FIN( R )   … attend …                      (ses appels Toolbox : CUR_TSK = T,
                                                 sa zone, ses globales, ses fenêtres)
                                               fin, EXIT_TO_SHELL ou exception
                                               NOMfinal
                             ◄───────────      accept FIN( R )
    retire ses fenêtres (FRONT_WINDOW)
    SET_CUR_TSK( Bureau )    ◄── jeton ──
    zone courante du Bureau
    DISPOSE_TSK, DISPOSE_PROG, zone rendue,
    globales libérées
    CHARGEUR_HOTE.DECHARGE : dlclose
  rend R
```

`LAUNCH` **revient** quand le programme se termine. C'est l'écart principal avec Inside Macintosh, où `Launch` ne revient pas : le Finder y est remplacé par l'application, puis relancé par `ExitToShell`. Ici, le Bureau reste résident et attend, comme l'appelant d'une procédure. Le comportement vu par l'utilisateur est le même, et le Bureau n'a pas à être relu.

Le jeton Toolbox du § 8 de l'état des lieux est ici réduit à sa forme la plus simple. Le Bureau attend, donc un seul programme appelle le Toolbox à la fois. Passer le jeton consiste à changer `CUR_TSK` (`SET_CUR_TSK`) et le flux interactif (`INTERACTIVE_TSK`). Pour des programmes concurrents, il faudra en plus le prendre et le rendre à chaque appel de `GET_NEXT_EVENT`.

## 4a.1 Le noyau : une tâche Ada déclarée, le jeton

Le noyau d'origine ne créait de tâches qu'avec une pile et un état processeur commutés par le micro-noyau (`NEW_TSK`). `DECLARE_TSK` ne réserve que le bloc de tâche : un programme lancé est une tâche Ada, que le runtime ordonnance, mais `CUR_TSK`, `GADR` et le propriétaire des fenêtres ont besoin de ce bloc. `SET_CUR_TSK` donne le jeton. Ces deux opérations sont visibles des applications, comme tout le Toolbox, mais réservées au système.

`DISPOSE_TSK` rend maintenant l'entrée des événements système que `ALLOCATION` attribue à chaque tâche. Avant, elle n'était jamais rendue, puisque son propriétaire vaut `NO_TSK`, et la table de 255 entrées se serait épuisée au fil des lancements.

`src/api/kalinda.ads`, ligne 69 après le démonstrateur 4. **Ancre :** `procedure DISPOSE_TSK ( T :in out TSK );`

Bloc à remplacer :
```ada
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| DETRUIT UNE TACHE (DANGEREUX)
```
Bloc à insérer :
```ada
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| DETRUIT UNE TACHE (DANGEREUX)
  function  DECLARE_TSK                 ( P :PROG; GLOBS :ADDRESS )                                 return TSK;  --| DECLARE UNE TACHE ADA DU PROGRAMME P, SANS PILE DU MICRO-NOYAU
  procedure SET_CUR_TSK                 ( T :TSK );          --| DONNE LE JETON TOOLBOX A T : CUR_TSK LA DESIGNE (SYSTEME)
```

`src/api_bdy/kalinda-noyau.adb`, ligne 10 après le démonstrateur 4. **Ancre :** `subtype NOYAU_TOC is DISPATCH.TOC ( 0..21 );`

Bloc à remplacer :
```ada
  subtype NOYAU_TOC is DISPATCH.TOC ( 0..21 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE NOYAU
```
Bloc à insérer :
```ada
  subtype NOYAU_TOC is DISPATCH.TOC ( 0..23 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE NOYAU
```

`src/api_bdy/kalinda-noyau.adb`, ligne 283 après le démonstrateur 4. **Ancre :** `pragma INLINE( END_RDV );`

Bloc à remplacer :
```ada
pragma INLINE( END_RDV );
```
Bloc à insérer :
```ada
pragma INLINE( END_RDV );
--|#################################################################################################
--|                 FUNCTION DECLARE_TSK                              (22)
function DECLARE_TSK ( P :PROG; GLOBS :ADDRESS ) return TSK is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_DECLARE_TSK ( P :PROG; GLOBS :ADDRESS ) return TSK;
  pragma INTERFACE ( ADA, JMP_DECLARE_TSK ); for JMP_DECLARE_TSK use at JMP_TBL( 22 );

begin return JMP_DECLARE_TSK ( P, GLOBS ); end DECLARE_TSK;
pragma INLINE( DECLARE_TSK );
--|#################################################################################################
--|                 PROCEDURE SET_CUR_TSK                             (23)
procedure SET_CUR_TSK ( T :TSK ) is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_SET_CUR_TSK ( T :TSK );
  pragma INTERFACE ( ADA, JMP_SET_CUR_TSK ); for JMP_SET_CUR_TSK use at JMP_TBL( 23 );

begin JMP_SET_CUR_TSK ( T ); end SET_CUR_TSK;
pragma INLINE( SET_CUR_TSK );
```

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 82 après le démonstrateur 4. **Ancre :** `procedure DISPOSE_TSK ( T :in out TSK ); --| (11)`

Bloc à remplacer :
```ada
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| (11)
```
Bloc à insérer :
```ada
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| (11)
  function  DECLARE_TSK                 ( P :PROG; GLOBS :ADDRESS )                                 return TSK;  --| (22) LOT 4A
  procedure SET_CUR_TSK                 ( T :TSK );          --| (23) LOT 4A
```

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 100 après le démonstrateur 4. **Ancre :** `NOYAU_TOC : constant DISPATCH.TOC ( 0..21 ) := (`

Bloc à remplacer :
```ada
  NOYAU_TOC                   : constant DISPATCH.TOC ( 0..21 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  NOYAU_TOC                   : constant DISPATCH.TOC ( 0..23 ) := (  --| TABLE DE SAUT
```

`src/impl_sys/kalinda-noyau-impl.adb`, lignes 114–115 après le démonstrateur 4. **Ancre :** `ACTIVATE'ADDRESS, GET_TSK_INFO'ADDRESS`

Bloc à remplacer :
```ada
                              ACTIVATE'ADDRESS,                       GET_TSK_INFO'ADDRESS
                              );
```
Bloc à insérer :
```ada
                              ACTIVATE'ADDRESS,                       GET_TSK_INFO'ADDRESS,
                              -- 22 A 23
                              DECLARE_TSK'ADDRESS,                              SET_CUR_TSK'ADDRESS
                              );
```

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 512 après le démonstrateur 4. **Ancre :** `end GET_TSK_INFO;`

Bloc à remplacer :
```ada
end       GET_TSK_INFO;
```
Bloc à insérer :
```ada
end       GET_TSK_INFO;


--______________________________________________________________________________________________________________________

          function                      DECLARE_TSK                             ( P :PROG; GLOBS :SYSTEM.ADDRESS ) return TSK is  --| UNE TACHE ADA (LANCEE PAR LE SEGMENT LOADER) A UN BLOC
                                                             --| DE TACHE POUR CUR_TSK, GADR ET LE PROPRIETAIRE DES
  T                 : TSK               := ALLOCATION( FOR_PROG => P );  --| FENETRES, MAIS NI PILE NI ETAT PROCESSEUR : LE
begin                                                        --| MICRO-NOYAU NE LA COMMUTE PAS
  if T /= NO_TSK then
    TCB( T ).STATUS := RUNNING;
    TCB( T ).PRIORITY         := APPL_PRIORITY;
    TCB( T ).GLOBS  := GLOBS;
    if PCB( P ).FIRST_TSK = NO_TSK then
      PCB( P ).FIRST_TSK := T;
    end if;
  end if;
  return T;

end       DECLARE_TSK;


--______________________________________________________________________________________________________________________

          procedure                     SET_CUR_TSK                             ( T :TSK ) is  --| LE JETON TOOLBOX : TANT QU'UN SEUL PROGRAMME A LA FOIS
                                                             --| APPELLE LE TOOLBOX (LE BUREAU ATTEND L'APPLICATION),
begin                                                        --| CUR_TSK EST CELUI QUI DETIENT LE JETON
  if T = NO_TSK then
    raise NO_TSK_GIVEN;
  end if;
  CURRENT_TSK := T;

end       SET_CUR_TSK;
```

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 595 après le démonstrateur 4. **Ancre :** `DISPOSE_TSK … TCB(T).NEXT := FREE_TSK; FREE_TSK := T;`

Bloc à remplacer :
```ada
  TCB(T).NEXT := FREE_TSK; FREE_TSK := T;                    --| SIMPLE CHAINAGE DU LE BLOC LIBERE EN TETE DE LA FILE DES BLOCS LIBRES
```
Bloc à insérer :
```ada
  if TCB(T).EVENTS /= NO_NTRY then                           --| RENDRE L'ENTREE DES EVENEMENTS SYSTEME (ALLOUEE PAR
    NTB( TCB(T).EVENTS ).NEXT := FREE_NTRY; FREE_NTRY := TCB(T).EVENTS;  --| ALLOCATION ; DISPOSE_NTRY NE LA RENDAIT PAS : SON
    TCB(T).EVENTS := NO_NTRY;                                --| PROPRIETAIRE EST NO_TSK)
  end if;
  TCB(T).NEXT := FREE_TSK; FREE_TSK := T;                    --| SIMPLE CHAINAGE DU LE BLOC LIBERE EN TETE DE LA FILE DES BLOCS LIBRES
```


## 4a.2 L'unité SEGMENT_LOADER

Elle est câblée comme les autres unités du Toolbox :
- l'interface dans `kalinda.ads` ;
- les relais dans `api_bdy` ;
- l'implantation dans `impl_sys`, qui installe sa table au rang 18 de `DISPATCH` ;
- un corps vide dans `impl_appl`.

Le numéro 18 était déjà réservé (en commentaire) dans `DISPATCH`.

`src/hide/dispatch.ads`, ligne 39 après le démonstrateur 4. **Ancre :** `--NUMERO_UNITE_SEG_LOAD : CONSTANT := 18;`

Bloc à remplacer :
```ada
--NUMERO_UNITE_SEG_LOAD       : CONSTANT := 18;
```
Bloc à insérer :
```ada
  NUMERO_UNITE_SEG_LOAD       : constant := 18;
```

`src/impl_appl/dispatch.ads`, ligne 45 après le démonstrateur 4. **Ancre :** `--NUMERO_UNITE_SEG_LOAD : CONSTANT := 18;`

Bloc à remplacer :
```ada
--NUMERO_UNITE_SEG_LOAD       : CONSTANT := 18;
```
Bloc à insérer :
```ada
  NUMERO_UNITE_SEG_LOAD       : constant := 18;
```

`src/api/kalinda.ads`, ligne 1898 après le démonstrateur 4. **Ancre :** `end STANDARD_FILE; … -------------`

Bloc à remplacer :
```ada
          -------------
```
Bloc à insérer :
```ada
          -------------

--======================================================================================================================

                              package             SEGMENT_LOADER

--======================================================================================================================
is
  use TYPES, FILES;

  type LAUNCH_RESULT                    is ( NORMAL_EXIT,    --| FIN NORMALE OU PAR EXIT_TO_SHELL
                                             LOAD_FAILED,    --| FICHIER APPL OU CODE ILLISIBLE (RAISON DANS LA CONSOLE)
                                             NOT_ENOUGH_MEMORY,  --| PAS DE ZONE POUR LE PROGRAMME
                                             CONSTRAINT_ERROR_RAISED, PROGRAM_ERROR_RAISED,  --| ARRETE SUR UNE EXCEPTION NON TRAITEE
                                             STORAGE_ERROR_RAISED, TASKING_ERROR_RAISED, OTHER_EXCEPTION_RAISED );

  function  LAUNCH            ( NAME :STRING; FROM_FOLDER :FOLDER )             return LAUNCH_RESULT;  --| LANCE LE PROGRAMME DU FICHIER APPL NAME DANS SA TACHE, AVEC
                                                             --| SA ZONE ET SES GLOBALES, ET REND LA MAIN A SA FIN : LE BUREAU
                                                             --| RESTE RESIDENT (INSIDE MACINTOSH : LAUNCH NE REVIENT PAS)
  procedure EXIT_TO_SHELL;                                   --| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU


end       SEGMENT_LOADER;                                                                           pragma PAGE;
          --------------
```

`src/api_bdy/kalinda.adb`, ligne 23 après le démonstrateur 4. **Ancre :** `package body STANDARD_FILE is separate;`

Bloc à remplacer :
```ada
package body STANDARD_FILE    is separate;
```
Bloc à insérer :
```ada
package body STANDARD_FILE    is separate;
package body SEGMENT_LOADER   is separate;
```


Les relais, `src/api_bdy/kalinda-segment_loader.adb` (module entier) :

```ada
with DISPATCH;
separate( KALINDA )
--======================================================================================================================

                                        package body                            SEGMENT_LOADER                          is

--======================================================================================================================

  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..1 );                                             --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER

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


--|-------------------------------------------------------------------------------------------------
--|       IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;                                        --| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION)

--======================================================================================================================
end       SEGMENT_LOADER;
```

L'implantation, `src/impl_sys/kalinda-segment_loader-impl.adb` (module entier). Elle reprend `LANCEUR` du démonstrateur (la tâche `PROGRAMME`, la lecture du chemin), qui est retiré :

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

with TEXT_IO, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE;

separate( KALINDA.SEGMENT_LOADER )
--======================================================================================================================

                              package body                            IMPL                          is

--======================================================================================================================

  use TYPES, MEMORY, FILES, NOYAU, WINDOWS;

  function  LAUNCH            ( NAME :STRING; FROM_FOLDER :FOLDER )             return LAUNCH_RESULT;         --| (0)
  procedure EXIT_TO_SHELL;                                                                                              --| (1)

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..1 ) := (                                           --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS
                                          );

  TAILLE_ZONE                           : constant SBYTES   := 384 * 1024;                                    --| EN ATTENDANT LA RESSOURCE SIZE DU PROGRAMME

  FIN_DEMANDEE                          : exception;                                                                    --| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE
  EN_COURS                              : TSK                         := NO_TSK;                                        --| LA TACHE DU PROGRAMME LANCE

  task type PROGRAMME                   is                                                                              --| UNE TACHE ADA PAR PROGRAMME LANCE
    entry DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE );
    entry FIN ( RESULTAT :out LAUNCH_RESULT );
  end PROGRAMME;

  type PROGRAMME_REF                    is access PROGRAMME;

  procedure LIBERE            is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
  procedure LIS                         is new INPUT( CHARACTER );
  function  EN_ADRESSE                  is new UNCHECKED_CONVERSION( ZONE, SYSTEM.ADDRESS );        --| UNE ZONE EST UN BLOC FIXE DE SA ZONE MERE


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
        INIT;                                                                                                 --| ELABORATION
        PRINCIPAL;                                                                                  --| LE PROGRAMME
      exception
        when FIN_DEMANDEE     => null;                                                              --| EXIT_TO_SHELL
        when CONSTRAINT_ERROR => R := CONSTRAINT_ERROR_RAISED;
        when PROGRAM_ERROR    => R := PROGRAM_ERROR_RAISED;
        when STORAGE_ERROR    => R := STORAGE_ERROR_RAISED;
        when TASKING_ERROR    => R := TASKING_ERROR_RAISED;
        when others           => R := OTHER_EXCEPTION_RAISED;
      end;
      begin
        FINAL;                                                                                                --| FINALISATION ; CHEZ GNAT, LE RUNTIME COMMUN
      exception                                                                                               --| N'EST QUE DECOMPTE, PAS FINALISE
        when others => null;
      end;
    end;
    accept FIN ( RESULTAT :out LAUNCH_RESULT ) do
      RESULTAT := R;
    end FIN;
  end PROGRAMME;


--______________________________________________________________________________________________________________________

  function CHEMIN_HOTE ( NOM :STRING; DOSSIER :FOLDER ) return STRING is                  --| LA PARTIE DONNEES DU FICHIER APPL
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

  function PRINCIPAL_DE ( CHEMIN :STRING ) return STRING is                               --| .../libNOM.so -> nom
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
begin
  if EN_COURS /= NO_TSK then                                                                                  --| UN SEUL PROGRAMME A LA FOIS (LE BUREAU
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, UN PROGRAMME EST DEJA LANCE" );                  --| ATTEND) : PAS DE LANCEMENT DEPUIS UN
    return LOAD_FAILED;                                                                                                 --| PROGRAMME LANCE
  end if;

  declare                                                                                                     --| LE FICHIER APPL ILLISIBLE PROPAGE
    CHEMIN                              : constant STRING   := CHEMIN_HOTE( NAME, FROM_FOLDER );              --| NAME_ERROR, USE_ERROR OU END_ERROR
  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CHEMIN & ")" );
    E := CHARGEUR_HOTE.CHARGE( CHEMIN, PRINCIPAL_DE( CHEMIN ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      return LOAD_FAILED;
  end;

  SET_ZONE( ORIG_ZONE );                                                                                      --| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin                                                                                                                 --| ORIGINE ; ELLE DEVIENT LA ZONE COURANTE
    NEW_ZONE( TAILLE_ZONE );
    Z := GET_ZONE;
  exception
    when others =>
      SET_ZONE( ZONE_APPELANTE );
      CHARGEUR_HOTE.DECHARGE( E );
      return NOT_ENOUGH_MEMORY;
  end;

  G := new GLOBALES.PROG_TASK_GLOBS'(                                                                         --| SES GLOBALES
          CUR_ZONE            => Z,
          MEM_SIZE            => TAILLE_ZONE,
          STK_SIZE            => 0,
          STK_LIMIT           => SYSTEM.NULL_ADDRESS,
          ACTIVE_TE_HDL                 => null,
          CUR_FOLDER                    => FROM_FOLDER,                                                                 --| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
          THE_PORT            => GET_W_MGR_PORT,                                                    --| COMME APRES INIT_WINDOWS
          RES_GLOBS           => RESOURCES.DEFAULT_RES_GLOBS,
          INFOAPPLITACHE                => 0,
          NEXT_INTERACTABLE   => NO_TSK
          );
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, TAILLE_ZONE );                                             --| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );                                                             --| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then                                                                           --| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    SET_ZONE( ZONE_APPELANTE );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    return NOT_ENOUGH_MEMORY;
  end if;

  EN_COURS := T;
  GLOBALES.INTERACTIVE_TSK := T;                                                                              --| LE FLUX INTERACTIF ET LE JETON TOOLBOX
  SET_CUR_TSK( T );                                                                                           --| PASSENT AU PROGRAMME ; L'APPELANT ATTEND
  begin
    TACHE := new PROGRAMME;
    TACHE.DEMARRE( E );
    TACHE.FIN( R );
    while not TACHE'TERMINATED loop
      delay 0.01;
    end loop;
    for K in 1 .. 64 loop                                                                                     --| SES FENETRES RESTEES OUVERTES : FRONT_WINDOW
      exit when FRONT_WINDOW = NO_WINDOW;                                                                     --| NE REND QUE CELLES DE LA TACHE COURANTE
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
  SET_CUR_TSK( APPELANT );                                                                                    --| LE JETON REVIENT A L'APPELANT
  GLOBALES.INTERACTIVE_TSK := INTERACTIVE_AVANT;
  EN_COURS := NO_TSK;

  SET_ZONE( ZONE_APPELANTE );                                                                                 --| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
  DISPOSE_TSK( T );                                                                                           --| ZONE EST RENDU AVEC ELLE
  DISPOSE_PROG( P );
  DISPOS_PTR( EN_ADRESSE( Z ) );
  LIBERE( G );
  CHARGEUR_HOTE.DECHARGE( E );

  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " TERMINE, " & LAUNCH_RESULT'IMAGE( R )
                        & ", ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_AVANT ) & " ->" & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) )
                        & " OCTETS LIBRES" );
  return R;

end       LAUNCH;


--______________________________________________________________________________________________________________________
                                                                                                    --| (1)
          procedure           EXIT_TO_SHELL                 is

begin
  if EN_COURS /= NO_TSK and then CUR_TSK = EN_COURS then                                            --| SANS EFFET HORS D'UN PROGRAMME LANCE
    raise FIN_DEMANDEE;                                                                                                 --| ARRETEE PAR LA TACHE DU PROGRAMME, APRES
  end if;                                                                                                     --| SES PROPRES TRAITE-EXCEPTIONS EVENTUELS

end       EXIT_TO_SHELL;


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;                --| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end       IMPL;                                                                                                         --| DANS LA TABLE DES TOCS DU SYSTEME
```

Le corps vide de la version application, `src/impl_appl/kalinda-segment_loader-impl.adb` :

```ada
--        IMPLANTATION SEGMENT_LOADER, VERSION APPLICATION : VIDE. LES ROUTINES SONT CELLES DU SYSTEME CHARGE, ATTEINTES PAR
--        LES TABLES DE SAUT (DISPATCH.ADRS_TOC, SUPERPOSE A DISPATCH.BASE_TOC). VOIR src/impl_appl/dispatch.ads.

separate( KALINDA.SEGMENT_LOADER )

          package body        IMPL      is
end       IMPL;
```

Quelques points de l'implantation :
- **`EXIT_TO_SHELL` lève une exception propre au Segment Loader**, que la tâche du programme arrête. Elle traverse le code de l'application, comme les exceptions du démonstrateur. Un traite-exception `when others` de l'application l'arrêterait aussi : en Ada, c'est la seule façon de quitter depuis une profondeur quelconque sans l'aide du programme.
- **La finalisation (`NOMfinal`) est sûre.** On l'a vérifié dans `libgnat-13.so` : `__gnat_runtime_finalize` ne fait que décrémenter un compteur d'initialisations. Le runtime commun n'est donc pas finalisé.
- **Une bibliothèque qui laisserait tourner ses propres tâches ne pourrait pas être déchargée sans danger.** Ce n'est pas vérifié aujourd'hui ; une application doit terminer ses tâches avant de rendre la main.
- **Pas de lancement depuis un programme lancé** : `LAUNCH` le refuse (trace dans la console) et rend `LOAD_FAILED`.

## 4a.3 Le chargeur hôte : décharger

`POINTS_D_ENTREE` garde la bibliothèque, et `DECHARGE` la ferme (`dlclose`). Les deux fichiers, en entier :

```ada
--        CHARGEUR_HOTE                 CHARGEMENT D'UNE APPLICATION CONSTRUITE HORS DE KALINDA (DEMONSTRATEUR 4)
--
--        VERSION LINUX : L'APPLICATION EST UNE BIBLIOTHEQUE PARTAGEE DE L'HOTE (make_appli_x86_64_X11.sh), OUVERTE PAR
--        dlopen. C'EST LA SEULE UNITE DU SYSTEME QUI CONNAISSE LES CONVENTIONS DE GNAT POUR LES NOMS DE SYMBOLES ; UN
--        AUTRE COMPILATEUR (TLALOC) OU UN AUTRE FORMAT (RESSOURCE CODE) AURA SON PROPRE CHARGEUR AVEC LA MEME SPECIFICATION.

with SYSTEM;
--======================================================================================================================

          package                       CHARGEUR_HOTE                 is

--======================================================================================================================

  type POINTS_D_ENTREE                  is record
                                          INIT                        : SYSTEM.ADDRESS;                                 --| ELABORATION DE L'APPLICATION
                                          PRINCIPAL                   : SYSTEM.ADDRESS;                                 --| SON PROGRAMME PRINCIPAL, SANS PARAMETRE
                                          FINAL                       : SYSTEM.ADDRESS;                                 --| SA FINALISATION
                                          BIBLIOTHEQUE                : SYSTEM.ADDRESS;                                 --| POUR LA DECHARGER (dlclose)
                                        end record;

  CHARGEMENT_IMPOSSIBLE                 : exception;                                                                    --| LA RAISON EST ECRITE DANS LA CONSOLE

  function CHARGE ( CHEMIN :STRING; NOM :STRING; BASE_TOC :SYSTEM.ADDRESS ) return POINTS_D_ENTREE;
                                                                                                    --| OUVRE LA BIBLIOTHEQUE CHEMIN, ECRIT BASE_TOC
                                                                                                    --| (ADRESSE DU DICTIONNAIRE DES TABLES DU SYSTEME)
                                                                                                    --| DANS SON DISPATCH.BASE_TOC, ET REND LES POINTS
                                                                                                    --| D'ENTREE DU PROGRAMME PRINCIPAL NOM

  procedure DECHARGE ( E :POINTS_D_ENTREE );                                                        --| APRES LA FINALISATION (E.FINAL) : LA BIBLIOTHEQUE
                                                                                                    --| EST RETIREE DU PROCESSUS ; UN NOUVEAU LANCEMENT
                                                                                                    --| LA RELIT (ELLE A PU ETRE RECONSTRUITE ENTRE-TEMPS)

--======================================================================================================================
end       CHARGEUR_HOTE;
```

```ada
with TEXT_IO, UNCHECKED_CONVERSION;
--======================================================================================================================
                                                                                                    --| VERSION LINUX
          package body                  CHARGEUR_HOTE                 is

--======================================================================================================================

  type MOT                              is range -2**63 .. 2**63 - 1;
  function VALEUR             is new UNCHECKED_CONVERSION( SYSTEM.ADDRESS, MOT );

  RTLD_NOW                              : constant INTEGER  := 2;

  function DLOPEN ( FICHIER :SYSTEM.ADDRESS; MODE :INTEGER ) return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLOPEN );
  function DLSYM ( BIBLIOTHEQUE :SYSTEM.ADDRESS; SYMBOLE :SYSTEM.ADDRESS ) return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLSYM );
  function DLERROR return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLERROR );
  function DLCLOSE ( BIBLIOTHEQUE :SYSTEM.ADDRESS ) return INTEGER;
  pragma INTERFACE( C, DLCLOSE );


  function NULLE ( A :SYSTEM.ADDRESS ) return BOOLEAN is
  begin
    return VALEUR( A ) = 0;
  end NULLE;


  procedure ECHEC ( QUOI :STRING ) is                                                               --| RAISON DONNEE PAR dlerror DANS LA CONSOLE
    A                                   : constant SYSTEM.ADDRESS := DLERROR;
  begin
    if NULLE( A ) then
      TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : " & QUOI );
    else
      declare
        C                     : STRING( 1 .. 200 );                                                 for C use at A;
        L                     : NATURAL           := 0;
      begin
        while L < C'LAST and then C( L + 1 ) /= ASCII.NUL loop
          L := L + 1;
        end loop;
        TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : " & QUOI & " : " & C( 1 .. L ) );
      end;
    end if;
    raise CHARGEMENT_IMPOSSIBLE;
  end ECHEC;


  function CHARGE ( CHEMIN :STRING; NOM :STRING; BASE_TOC :SYSTEM.ADDRESS ) return POINTS_D_ENTREE is
    C_CHEMIN                            : constant STRING   := CHEMIN & ASCII.NUL;
    BIBLIOTHEQUE              : SYSTEM.ADDRESS;
    E                                   : POINTS_D_ENTREE;

    function SYMBOLE ( S :STRING ) return SYSTEM.ADDRESS is                               --| CONVENTIONS DE NOMMAGE DE GNAT
      C_S                     : constant STRING   := S & ASCII.NUL;
      A                                 : constant SYSTEM.ADDRESS := DLSYM( BIBLIOTHEQUE, C_S'ADDRESS );
    begin
      if NULLE( A ) then
        ECHEC( "symbole " & S & " absent de " & CHEMIN );
      end if;
      return A;
    end SYMBOLE;

  begin
    BIBLIOTHEQUE := DLOPEN( C_CHEMIN'ADDRESS, RTLD_NOW );
    if NULLE( BIBLIOTHEQUE ) then
      ECHEC( "ouverture de " & CHEMIN );
    end if;
    declare
      BASE                              : SYSTEM.ADDRESS;                                 for BASE use at SYMBOLE( "dispatch__base_toc" );
    begin
      BASE := BASE_TOC;                                                                                       --| AVANT L'ELABORATION DE L'APPLICATION
    end;
    E.INIT      := SYMBOLE( NOM & "init" );                                                         --| gnatbind -n -LNOM
    E.PRINCIPAL := SYMBOLE( "_ada_" & NOM );                                                        --| PROGRAMME PRINCIPAL DE BIBLIOTHEQUE
    E.FINAL     := SYMBOLE( NOM & "final" );
    E.BIBLIOTHEQUE := BIBLIOTHEQUE;
    return E;
  end CHARGE;


  procedure DECHARGE ( E :POINTS_D_ENTREE ) is
  begin
    if DLCLOSE( E.BIBLIOTHEQUE ) /= 0 then
      TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : dlclose a echoue" );
    end if;
  end DECHARGE;

--======================================================================================================================
end       CHARGEUR_HOTE;
```

## 4a.4 Les fenêtres : chacun ses mises à jour

`FRONT_WINDOW` et `FIND_WINDOW` ne considéraient déjà que les fenêtres de la tâche courante, mais `CHECK_UPDATE` rendait la première fenêtre à mettre à jour, quelle qu'elle soit. Une application aurait pu recevoir sans fin la mise à jour d'une fenêtre du Bureau, qu'elle ne sait pas dessiner. Ces mises à jour attendent maintenant le retour du Bureau, et le fond du bureau est l'affaire du Bureau seul.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1649 après le démonstrateur 4. **Ancre :** `CHECK_UPDATE … if WP.all.all.O.VISIBLE and not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then`

Bloc à remplacer :
```ada
    if WP.all.all.O.VISIBLE and not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then
```
Bloc à insérer :
```ada
    if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK  --| LES FENETRES DE LA TACHE COURANTE SEULEMENT (COMME
       and then not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then  --| FRONT_WINDOW) : UNE APPLICATION NE VOIT PAS CELLES DU BUREAU
```

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1665 après le démonstrateur 4. **Ancre :** `CHECK_UPDATE … if not EMPTY_RGN ( DESK_UPDATE ) then`

Bloc à remplacer :
```ada
  if not EMPTY_RGN ( DESK_UPDATE ) then                      --| S'IL Y A UNE REGION DE MISE A JOUR POUR LE BUREAU
```
Bloc à insérer :
```ada
  if NOYAU.CUR_TSK = GLOBALES.FINDER_TSK and then not EMPTY_RGN ( DESK_UPDATE ) then  --| LE FOND DU BUREAU EST L'AFFAIRE DU BUREAU
```


## 4a.5 Les volumes : `FA.xz` réparé, blocs libres recomptés

Le défaut trouvé par le démonstrateur (le bloc 45, premier bloc de `Desktop`, marqué libre) est réparé dans `FA.xz` par `scripts/repare_volume_lot0.py`. Le script reconnaît le défaut exact (blocs 1 à 44 occupés, 45 libre, 46 à 109 occupés), marque le bloc 45 et recompte les blocs libres. Ce volume en annonçait 2832 libres, il en a 2767. Le contournement de `pose_appli`, qui retirait `Desktop`, n'a plus lieu d'être.

```python
#!/usr/bin/env python3
#         REPARE_VOLUME_LOT0.PY     REPARATION DES VOLUMES ISSUS DU FA.xz DU LOT 0 (LOT 4A)
#
#         LE VOLUME DE REFERENCE DU LOT 0 EST ANTERIEUR A LA CORRECTION DU LOT 2D QUI MARQUE OCCUPE LE PREMIER BLOC
#         D'UNE EXTENSION : SA CARTE D'ALLOCATION DONNE LIBRE LE BLOC 45, PREMIER BLOC DE LA PARTIE RESSOURCES DE
#         Desktop (BLOCS 45 A 109). LA PREMIERE ECRITURE D'UN FICHIER LE REPRENAIT ET DETRUISAIT Desktop.
#
#         LE SCRIPT RECONNAIT CE DEFAUT (BLOCS 1 A 44 OCCUPES, 45 LIBRE, 46 A 109 OCCUPES), MARQUE LE BLOC 45 OCCUPE
#         ET RECOMPTE LES BLOCS LIBRES. IL NE TOUCHE A RIEN D'AUTRE, ET A RIEN SI LE DEFAUT N'Y EST PAS.
#
#         USAGE       scripts/repare_volume_lot0.py FA          (VOLUME BRUT)
#                     scripts/repare_volume_lot0.py FA.xz       (VOLUME COMPRIME, RECOMPRIME SUR PLACE)
#
#         FORMAT      BLOC 3 (OCTET 1024) : INFORMATIONS DU VOLUME, SIGNATURE "MV" ; NBOFALB EN 1070, NBOFFREEALB EN 1072
#                     (16 BITS, PETIT BOUTIEN). BLOC 4 (OCTET 1536) : CARTE, UN BIT PAR BLOC D'ALLOCATION, LE BLOC 1
#                     DANS LE BIT DE POIDS FAIBLE DU PREMIER OCTET.

import lzma, struct, sys

def bit(carte, b):
          return (carte[(b - 1) // 8] >> ((b - 1) % 8)) & 1

def repare(v):
          if v[1024:1026] != b"MV":
                    return v, "PAS UN VOLUME KALINDA (SIGNATURE MV ABSENTE)"
          nbofalb, libres = struct.unpack_from("<HH", v, 1070)
          carte = bytearray(v[1536:1536 + (nbofalb + 7) // 8])
          defaut = all(bit(carte, b) for b in range(1, 45)) and not bit(carte, 45) and all(bit(carte, b) for b in range(46, 110))
          if defaut:
                    carte[44 // 8] |= 1 << (44 % 8)
          occupes = sum(bit(carte, b) for b in range(1, nbofalb + 1))
          v = bytearray(v)
          v[1536:1536 + len(carte)] = carte
          struct.pack_into("<H", v, 1072, nbofalb - occupes)
          etat = ("BLOC 45 MARQUE OCCUPE" if defaut else "BLOC 45 SANS DEFAUT") + \
                 ", BLOCS LIBRES %d (LE VOLUME EN ANNONCAIT %d)" % (nbofalb - occupes, libres)
          return bytes(v), etat

def main(chemin):
          comprime = chemin.endswith(".xz")
          v = lzma.open(chemin).read() if comprime else open(chemin, "rb").read()
          v2, etat = repare(v)
          if v2 != v:
                    if comprime:
                              with lzma.open(chemin, "wb", preset=9) as f:
                                        f.write(v2)
                    else:
                              open(chemin, "r+b").write(v2)
          print(chemin + " : " + etat)

if __name__ == "__main__":
          if len(sys.argv) != 2:
                    sys.exit("USAGE : repare_volume_lot0.py VOLUME|VOLUME.xz")
          main(sys.argv[1])
```

Pour tout volume, le montage recompte aussi les blocs libres sur la carte et corrige le compte du volume s'il diffère. La console le signale (« MOUNT blocs libres recomptes 2768 (le volume en annoncait 2832) » sur l'ancien `FA.xz`).

`src/impl_sys/kalinda-files-impl.adb`, ligne 975 après le démonstrateur 4. **Ancre :** `MOUNT … text_io.put_line( "MOUNT amap last " … );`

Bloc à remplacer :
```ada
text_io.put_line( "MOUNT amap last " & ALB_OFS'image( MAP'last ) );
```
Bloc à insérer :
```ada
text_io.put_line( "MOUNT amap last " & ALB_OFS'image( MAP'last ) );
      declare                                                --| LE COMPTE DES BLOCS LIBRES EST RECALCULE SUR LA CARTE :
        LIBRES      : ALB_SIZ := 0;                          --| LES VOLUMES ANTERIEURS AU LOT 2D NE LE TENAIENT PAS
      begin
        for B in MAP'RANGE loop
          if not MAP( B ) then LIBRES := LIBRES + 1; end if;
        end loop;
        if LIBRES /= VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB then
          TEXT_IO.PUT_LINE( "MOUNT blocs libres recomptes " & ALB_SIZ'IMAGE( LIBRES )
                          & " (le volume en annoncait " & ALB_SIZ'IMAGE( VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB ) & ")" );
          VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB := LIBRES;
        end if;
      end;
```


`src/essais/pose_appli.adb` : le bloc qui retirait `Desktop` disparaît, et l'en-tête renvoie au script de réparation.

## 4a.6 Le Bureau

`LANCE_APPLICATION` appelle `SEGMENT_LOADER.LAUNCH` et n'a plus à retirer les fenêtres de l'application. Il signale aussi le manque de mémoire. `with LANCEUR` disparaît, et les fichiers `lanceur.ads` et `lanceur.adb` sont supprimés.

`src/finder/finder_code.adb`, ligne 10 après le démonstrateur 4. **Ancre :** `with LANCEUR;`

Bloc à remplacer :
```ada
with      LANCEUR;                                           --| LANCEMENT D'UNE APPLICATION DANS SA TACHE (DEMONSTRATEUR 4)
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```

`src/finder/finder_code.adb`, lignes 1662–1713 après le démonstrateur 4. **Ancre :** `procedure LANCE_APPLICATION is … end LANCE_APPLICATION;`

Bloc à remplacer :
```ada
  procedure LANCE_APPLICATION is                             --| LE BUREAU PASSE A L'ARRIERE-PLAN LE TEMPS DE L'APPLICATION,
    NOM                       : constant STRING             := NOM_A_LANCER.S( 1 .. NATURAL( NOM_A_LANCER.LEN ) );  --| QUI TOURNE DANS SA TACHE (LANCEUR) ; IL REPREND LA MAIN A
    AVANT           : constant WINDOW             := FRONT_WINDOW;  --| SA FIN, MEME SUR EXCEPTION
    PORT            : constant GRAF_PORT                    := GET_PORT;
    R                         : LANCEUR.ISSUE;
  begin
    LANCEMENT_DEMANDE := FALSE;
    if FINDER_GLOBS.ACTIVE_TE_HDL /= null then               --| COMME EN_ARRIERE_PLAN
      TE_DEACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );
    end if;
    if AVANT /= NO_WINDOW then
      DESACTIVER( AVANT );
    end if;
    begin
      R := LANCEUR.LANCE( NOM, DOSSIER_A_LANCER );
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR =>  --| FICHIER APPL ILLISIBLE
        R := LANCEUR.CHARGEMENT_IMPOSSIBLE;
    end;

    for K in 1 .. 32 loop                                    --| LES FENETRES LAISSEES PAR L'APPLICATION (ARRETEE SUR
      exit when FRONT_WINDOW = AVANT or FRONT_WINDOW = NO_WINDOW;  --| EXCEPTION) SONT DEVANT CELLES DU BUREAU
      declare
        W           : WINDOW            := FRONT_WINDOW;
      begin
        DISPOSE_WINDOW( W );
      end;
    end loop;

    SET_PORT( PORT );                                        --| COMME EN_AVANT_PLAN
    SET_MENU_BAR( DESK_MBAR );
    DRAW_MENU_BAR;
    if FRONT_WINDOW /= NO_WINDOW then
      ACTIVER( FRONT_WINDOW );
    end if;
    if FINDER_GLOBS.ACTIVE_TE_HDL /= null then
      TE_ACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );
    end if;

    if LANCEUR."/="( R, LANCEUR.FIN_NORMALE ) then
      if LANCEUR."="( R, LANCEUR.CHARGEMENT_IMPOSSIBLE ) then
        DIALOGS.PARAM_TEXT( "L'application " & NOM & " n'a pas pu " & E_CIRC & "tre charg" & E_AIGU & "e (voir la console)." );
      else
        DIALOGS.PARAM_TEXT( "L'application " & NOM & " s'est arr" & E_CIRC & "t" & E_AIGU & "e sur " & LANCEUR.NOM_EXCEPTION( R ) & "." );
      end if;
      declare
        INUTILE     : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
    end if;
  end LANCE_APPLICATION;
```
Bloc à insérer :
```ada
  procedure LANCE_APPLICATION is                             --| LE BUREAU PASSE A L'ARRIERE-PLAN LE TEMPS DE L'APPLICATION,
    NOM                       : constant STRING             := NOM_A_LANCER.S( 1 .. NATURAL( NOM_A_LANCER.LEN ) );  --| LANCEE PAR LE SEGMENT LOADER DANS SA TACHE, AVEC SA ZONE ET
    AVANT           : constant WINDOW             := FRONT_WINDOW;  --| SES GLOBALES ; IL REPREND LA MAIN A SA FIN, MEME SUR
    PORT            : constant GRAF_PORT                    := GET_PORT;  --| EXCEPTION
    R                         : SEGMENT_LOADER.LAUNCH_RESULT;
    use SEGMENT_LOADER;

    function NOM_EXCEPTION return STRING is
    begin
      case R is
      when CONSTRAINT_ERROR_RAISED => return "CONSTRAINT_ERROR";
      when PROGRAM_ERROR_RAISED    => return "PROGRAM_ERROR";
      when STORAGE_ERROR_RAISED    => return "STORAGE_ERROR";
      when TASKING_ERROR_RAISED    => return "TASKING_ERROR";
      when others                  => return "une exception";
      end case;
    end NOM_EXCEPTION;

  begin
    LANCEMENT_DEMANDE := FALSE;
    if FINDER_GLOBS.ACTIVE_TE_HDL /= null then               --| COMME EN_ARRIERE_PLAN
      TE_DEACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );
    end if;
    if AVANT /= NO_WINDOW then
      DESACTIVER( AVANT );
    end if;
    begin
      R := LAUNCH( NOM, DOSSIER_A_LANCER );                  --| LES FENETRES LAISSEES PAR L'APPLICATION SONT
    exception                                                --| RETIREES PAR LE SEGMENT LOADER
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR =>  --| FICHIER APPL ILLISIBLE
        R := LOAD_FAILED;
    end;

    SET_PORT( PORT );                                        --| COMME EN_AVANT_PLAN
    SET_MENU_BAR( DESK_MBAR );
    DRAW_MENU_BAR;
    if FRONT_WINDOW /= NO_WINDOW then
      ACTIVER( FRONT_WINDOW );
    end if;
    if FINDER_GLOBS.ACTIVE_TE_HDL /= null then
      TE_ACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );
    end if;

    case R is
    when NORMAL_EXIT =>
      return;
    when LOAD_FAILED =>
      DIALOGS.PARAM_TEXT( "L'application " & NOM & " n'a pas pu " & E_CIRC & "tre charg" & E_AIGU & "e (voir la console)." );
    when NOT_ENOUGH_MEMORY =>
      DIALOGS.PARAM_TEXT( "Pas assez de m" & E_AIGU & "moire pour lancer l'application " & NOM & "." );
    when others =>
      DIALOGS.PARAM_TEXT( "L'application " & NOM & " s'est arr" & E_CIRC & "t" & E_AIGU & "e sur " & NOM_EXCEPTION & "." );
    end case;
    declare
      INUTILE       : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
    begin
      null;
    end;
  end LANCE_APPLICATION;
```


## 4a.7 Bonjour et le scénario

Bonjour affiche la place libre de **sa** zone (380 Ko sur 384), et sa case de fermeture appelle `EXIT_TO_SHELL`. Le scénario `application` enchaîne cinq étapes :
1. lancement et fin par un clic ;
2. relance, qui affiche « lancement numéro 1 » : la bibliothèque a bien été déchargée puis relue ;
3. fin par la case de fermeture (`EXIT_TO_SHELL`) ;
4. nouvelle relance, puis la touche E (`CONSTRAINT_ERROR`) ;
5. alerte et reprise du Bureau.

```ada
--        BONJOUR                       APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--        UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--        SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--        UN CLIC DANS LA FENETRE : FIN NORMALE. SA CASE DE FERMETURE : EXIT_TO_SHELL. LA TOUCHE E : EXCEPTION NON TRAITEE.
--        DEPUIS LE LOT 4A, LE PROGRAMME A SA PROPRE ZONE ; LA BIBLIOTHEQUE EST DECHARGEE A SA FIN (LANCEMENT NUMERO 1 A
--        CHAQUE FOIS).

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

          procedure           BONJOUR                       is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 270 ) );
  W                                     : WINDOW;
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;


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
  end DESSINE;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE                          is array ( 1 .. 3 ) of NATURAL;
    T                                   : TABLE                       := ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;                                                                      --| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  W := NEW_WINDOW( CADRE, "Bonjour" );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then                                                                      --| LES MISES A JOUR DES FENETRES DU BUREAU
        BEGIN_UPDATE( W );                                                                                    --| ATTENDRONT LE RETOUR AU BUREAU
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
            if TRACK_GO_AWAY( W, E.WHERE ) then                                                     --| LE SEGMENT LOADER FERMERA LA FENETRE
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

**Pour développer une application.** Puisque la bibliothèque est relue à chaque lancement, on peut corriger `src/appli/NOM.adb`, relancer `make_appli_x86_64_X11.sh NOM` **sans quitter KALINDA**, puis double-cliquer à nouveau sur l'application.

## Essais

| Essai | Résultat |
|---|---|
| les 27 scénarios du Bureau | vivants, sans exception dans les consoles ; `arret` code 0 ; `application` : fin normale, relance avec la bibliothèque relue, `EXIT_TO_SHELL`, arrêt sur `CONSTRAINT_ERROR`, zone rendue |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f et 3e | codes 0 |
| construction des deux cibles Linux (X11, fb) | sans erreur |
| `scripts/repare_volume_lot0.py FA.xz`, deux fois | « BLOC 45 MARQUE OCCUPE, BLOCS LIBRES 2767 (LE VOLUME EN ANNONCAIT 2832) », puis « SANS DEFAUT » ; 3 octets changés |
| clone de `demo4`, patch appliqué, script de réparation sur `FA.xz` | arbre identique à ma branche `lot4a`, volume compris |

## Ce qui reste (lot 4b et suivants)

- **Les documents** : un double-clic sur un document lance son créateur (`TROUVE_CREATEUR`, BNDL et FREF du fichier `Desktop`), avec `COUNT_APP_FILES` et `GET_APP_FILES`.
- **La taille mémoire** : une ressource de taille, affichée dans la case « Mémoire » des Informations.
- **La partie ressources du programme** (`#NOM`), ouverte au lancement comme son fichier de ressources courant.
- **Le menu des programmes** et des programmes concurrents : le jeton pris et rendu dans `GET_NEXT_EVENT`, `EN_ARRIERE_PLAN` et `EN_AVANT_PLAN`.
- **La pose sans écran** : la pose demande toujours un écran X11, parce que le pilote vidéo s'ouvre dès son élaboration ; on ne peut pas l'éviter en n'ouvrant que le pilote disquette. Xvfb reste la solution.
