# KALINDA — Démonstrateur 4 : une application construite hors de KALINDA

Base : lot 3f appliqué. Branche `demo4`. Patch : `KALINDA_DEMO_4.patch`, 37 fichiers, dont 26 nouveaux (correctif du 4 décembre compris).

C'est un **démonstrateur réduit**, pas encore un lot. Il ne cherche qu'à voir exactement ce que coûte le chargement d'une application compilée à part, avec GNAT, sur l'hôte Linux. Ce qu'il apprend décidera du lot 4a. On peut l'appliquer et le garder : il ne change rien au Bureau tant qu'aucun fichier APPL n'est ouvert.

Les numéros de ligne se rapportent à l'état après le lot 3f. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

## Ce qui a été vu

![Lancement, retour, relance, arrêt sur exception, reprise](KALINDA_DEMO_4_application.png)

Le scénario `application` (27e scénario du banc) :
1. construit l'application `bonjour`, puis la pose sur le volume ;
2. ouvre le volume, puis lance l'application par un double-clic sur son icône. Sa fenêtre s'ouvre, et la fenêtre du Bureau est désactivée derrière elle ;
3. un clic dans la fenêtre de l'application la termine normalement. Le Bureau reprend la main, avec sa fenêtre réactivée et ses barres de défilement ;
4. un second lancement affiche « lancement numéro 2 » : la bibliothèque est restée chargée, et son état aussi ;
5. la touche E lève `CONSTRAINT_ERROR` dans l'application. L'exception s'arrête dans la tâche de l'application, le Bureau retire la fenêtre restée ouverte et affiche « L'application Bonjour s'est arrêtée sur CONSTRAINT_ERROR. » ;
6. après OK, le Bureau continue normalement.

La console garde la trace des deux issues :
```
LANCEUR : Bonjour (/…/appli_x86_64_X11/libbonjour.so)
LANCEUR : Bonjour TERMINEE, FIN_NORMALE
LANCEUR : Bonjour (/…/appli_x86_64_X11/libbonjour.so)
LANCEUR : Bonjour TERMINEE, ARRET_SUR_CONSTRAINT_ERROR
```

## Les trois points de la discussion

**1. Le programme principal reste une procédure sans paramètre.** L'application ne reçoit pas l'adresse du dictionnaire : le chargeur l'écrit directement dans la variable `DISPATCH.BASE_TOC` de l'application, avant son élaboration. Côté application, `DISPATCH` superpose `ADRS_TOC` à cette adresse (`for ADRS_TOC use at BASE_TOC`). Les corps de `api_bdy` restent donc *exactement* ceux du système (`for JMP_TBL use at ADRS_TOC( N )`) : seul change le `dispatch.ads` qu'on met sur le chemin de compilation. `BONJOUR` est un programme Ada 83 ordinaire :
```ada
procedure BONJOUR is
  ...
begin
  W := NEW_WINDOW( CADRE, "Bonjour" );
  ...
```
C'est la séparation que le projet d'origine avait prévue : les corps `api_bdy` annoncent déjà `package body IMPL is separate` avec le commentaire « (OU RIEN EN VERSION INTERFACE APPLICATION) », et les scripts citaient un répertoire `src/impl_appl` qui n'existait pas. Il existe maintenant, et contient la version application de `DISPATCH` et seize corps `IMPL` vides.

**2. Ce qui attache à GNAT est circonscrit.** On le trouve à deux endroits seulement :
- les scripts de construction :
  - `-bargs -shared` pour le système ;
  - pour l'application, `-fPIC`, `gnatbind -n -LNOM`, `-shared -lgnat` et `-Bsymbolic` ;
- l'unité `CHARGEUR_HOTE` (Linux), qui connaît les noms de symboles de GNAT :
  - `dispatch__base_toc` ;
  - `NOMinit`, l'élaboration ;
  - `_ada_NOM`, le programme principal de bibliothèque.

`LANCEUR`, le Bureau, `DISPATCH` (version application), les corps `IMPL` vides et l'application n'ont rien de propre à GNAT, hormis `pragma INTERFACE( ADA, … )` avec `use at`, que le système employait déjà pour ses tables. Un autre compilateur ou un autre format n'exigera qu'un autre `CHARGEUR_HOTE`, avec la même spécification. Un exemple serait une ressource `CODE` produite par TLALOC.

**3. Le runtime.** Le système et l'application partagent le runtime GNAT en bibliothèque (`libgnat-13.so`) : un seul runtime dans le processus. C'est pour cela que l'exception de l'application peut être rattrapée par la tâche du système, et que l'application pourrait déclarer des tâches. Avec TLALOC, la même question se posera autrement. Ce qui, dans `_standrd.adb`, ne fait que calculer peut être lié dans chaque application. Ce qui tient un état partagé doit être un service du système, atteint par une table comme le Toolbox : le tas, les tâches, la pile secondaire si TLALOC en a une.

## Comment c'est fait

```
  Bureau (tâche du système)                         tâche PROGRAMME (LANCEUR)
  ─────────────────────────                         ─────────────────────────
  double-clic sur un fichier APPL
   └ LISTS : LANCEMENT_DEMANDE := TRUE
  fin du traitement de l'événement
   └ LANCE_APPLICATION
       désactive sa fenêtre de devant
       LANCEUR.LANCE( NOM, DOSSIER )
         lit le chemin (partie données)
         CHARGEUR_HOTE.CHARGE
           dlopen ; écrit BASE_TOC
         P := new PROGRAMME ; P.DEMARRE  ───────────►  NOMinit      (élaboration)
         P.FIN( R )   … attend …                      _ada_NOM     (l'application)
                                                        └ ses appels : api_bdy → ADRS_TOC
                                                          (celui du système) → impl_sys
                      ◄───────────────────────────  accept FIN : FIN_NORMALE ou l'exception
       retire les fenêtres laissées
       barre des menus, réactivation
       alerte si l'application s'est arrêtée sur exception
```

Le Bureau attend la fin de l'application, comme le Finder d'un Macintosh Plus sans MultiFinder. Il n'y a donc pas encore de concurrence dans le Toolbox, et le jeton (§ 8 de l'état des lieux) n'est pas nécessaire ici.

Le lancement est demandé par `LISTS` et fait par la boucle d'événements, une fois l'événement traité. On ne lance pas une application au milieu d'un parcours de liste, qui peut être déplacée.

## Ce que le démonstrateur a appris

1. **La solution tient.** Le système compilé une fois et l'application compilée à part partagent les tables sans adresse absolue et sans paramètre au programme principal. Le coût est une lecture de plus par appel dans l'application : l'adresse de `ADRS_TOC` y est elle-même une variable. Dans le système, rien ne change.
2. **La tâche de l'application partage les globales du Bureau.** `CUR_TSK` désigne toujours la tâche du Bureau, si bien que l'application tire dans le même jeu de globales (`THE_PORT`…) et dans la même zone mémoire. Ici, c'est sans danger, puisque le Bureau attend. Avec deux programmes vivants à la fois, il faudra le jeton et des globales par programme (`NOYAU.NEW_PROG( NOM, PROG_ZONE, GLOBS, MEM_SIZE )` existe déjà pour cela).
3. **L'application voit tous les événements.** Elle doit ignorer les mises à jour et les activations des fenêtres du Bureau. Le Bureau, lui, refait à son retour ce que feraient `EN_ARRIERE_PLAN` et `EN_AVANT_PLAN`. C'est précisément le rôle de ces deux événements une fois les programmes concurrents.
4. **La bibliothèque reste chargée.** `NOMinit` n'élabore qu'une fois (GNAT le garde par un indicateur), et l'état de l'application survit d'un lancement à l'autre (`COMPTEUR`). `NOMfinal` n'est pas appelé : chez GNAT, il finalise aussi le runtime, qui est partagé avec le système. Décharger une application proprement est une question pour le lot 4a.
5. **La taille.** `libbonjour.so` fait 484 Ko avec les informations de mise au point, 220 Ko sans. L'essentiel est `api_bdy` entier, c'est-à-dire les relais de tout le Toolbox, liés même quand l'application n'en emploie qu'une poignée. L'option `-ffunction-sections` avec `--gc-sections` ou un format propre à KALINDA n'en garderait que ce qui sert.
6. **Une exception ne se nomme pas en Ada 83.** On ne distingue que les exceptions prédéfinies. Une exception propre à l'application apparaît comme « une exception ».
7. **Un défaut ancien de `FA.xz`, révélé par le démonstrateur.** Le volume de référence date du lot 0, d'avant la correction du lot 2d qui marque occupé le premier bloc d'une extension. Dans sa carte, le bloc 45, premier bloc de la partie ressources de `Desktop`, est marqué libre. La première écriture d'un fichier de données sur ce volume prend donc le bloc 45 et détruit la carte des ressources de `Desktop`. Au montage suivant, `CONSTRAINT_ERROR` survient dans `OPEN_RES_FILE` (carte lue de 30 049 éléments).

   Une copie d'un document par Dupliquer sur un volume issu de `FA.xz` y serait exposée de la même façon. `pose_appli` contourne le défaut en retirant `Desktop`, que le Bureau recrée au montage et où il ne range encore rien. Il faudra régénérer `FA.xz`, ou écrire une vérification de volume qui reconstruit la carte à partir du catalogue.

## Les fichiers

### Côté application (modules entiers)

`src/impl_appl/dispatch.ads` : la version application de `DISPATCH`. Les numéros d'unité sont repris à l'identique de `src/hide/dispatch.ads`.

`src/impl_appl/dispatch.ads` :
```ada
--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0         |
-- COPYRIGHT 2023   |      VINCENT.MORIN@UNIV-BREST.FR      |      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/       |

with SYSTEM;                                                                                                  --| POUR ADDRESS
--============================================================================================================

          package             DISPATCH            is                                                          --| TABLES DE DISPATCH, VERSION APPLICATION (src/impl_appl)

--============================================================================================================

  INSTALLER_LES_IMPL          :constant BOOLEAN := FALSE;                                                     --| VERSION APPLICATION : LES ROUTINES SONT CELLES DU SYSTEME DEJA CHARGE
          
  type TOC                    is array ( NATURAL range <> ) of SYSTEM.ADDRESS;                                --| TYPE TABLE D'ADRESSES DE ROUTINES SYSTEME (CHAQUE MODULE EN DECLARE UNE)
  type DICTOC                 is array ( 0..21 ) of SYSTEM.ADDRESS;                                           --| TYPE DICTIONAIRE DE TABLES D ADRESSES (UNE POUR LE SYSTEME)

                    -- LE DICTIONNAIRE N'EST PAS DANS L'APPLICATION : C'EST CELUI DU SYSTEME. LE CHARGEUR ECRIT SON ADRESSE
                    -- DANS BASE_TOC AVANT L'ELABORATION DE L'APPLICATION ; ADRS_TOC LE SUPERPOSE ALORS, ET LES CORPS DE
                    -- api_bdy (for JMP_TBL use at ADRS_TOC( N )) SONT LES MEMES QUE DANS LE SYSTEME. LE PROGRAMME PRINCIPAL
                    -- DE L'APPLICATION RESTE UNE PROCEDURE SANS PARAMETRE.

  BASE_TOC                    : SYSTEM.ADDRESS;                                                               --| ECRITE PAR LE CHARGEUR (PAS DE VALEUR INITIALE, QUI L'ECRASERAIT)
  ADRS_TOC                    : DICTOC;                                                   for ADRS_TOC use at BASE_TOC;

                    -- NUMEROS DES UNITES POUR INDEXER LES TABLES DE SAUT

  NUMERO_UNITE_MEMORY         : constant := 0;
  NUMERO_UNITE_NOYAU          : constant := 1;
  NUMERO_UNITE_RESOURCES      : constant := 2;
  NUMERO_UNITE_DRAW           : constant := 3;
  NUMERO_UNITE_FONTS          : constant := 4;
  NUMERO_UNITE_EVENTS         : constant := 5;
  NUMERO_UNITE_WINDOWS        : constant := 6;
  NUMERO_UNITE_CONTROLS       : constant := 7;
  NUMERO_UNITE_MENUS          : constant := 8;
  NUMERO_UNITE_TEXT_EDIT      : constant := 9;
  NUMERO_UNITE_DIALOGS        : constant := 10;
  NUMERO_UNITE_DESK           : constant := 11;
  NUMERO_UNITE_SCRAP          : constant := 12;
  NUMERO_UNITE_TOOL_UTILS     : constant := 13;
  NUMERO_UNITE_PACKS          : constant := 14;
  NUMERO_UNITE_BIN_DEC        : constant := 15;
--NUMERO_UNITE_INTL           : CONSTANT := 16;
  NUMERO_UNITE_STANDARD_FILE  : constant := 17;
--NUMERO_UNITE_SEG_LOAD       : CONSTANT := 18;
  NUMERO_UNITE_FILES          : constant := 19;
  NUMERO_UNITE_DEVICES        : constant := 20;
  NUMERO_UNITE_DISK_INIT      : constant := 21;

--|-------------------------------------------------------------------------------------------------
end DISPATCH;
```

Les seize corps `IMPL` vides, tous sur ce modèle (`kalinda-controls-impl.adb` … `kalinda-windows-impl.adb`, `memory-impl.adb`) :

`src/impl_appl/kalinda-menus-impl.adb` :
```ada
--        IMPLANTATION MENUS, VERSION APPLICATION : VIDE. LES ROUTINES SONT CELLES DU SYSTEME CHARGE, ATTEINTES PAR
--        LES TABLES DE SAUT (DISPATCH.ADRS_TOC, SUPERPOSE A DISPATCH.BASE_TOC). VOIR src/impl_appl/dispatch.ads.

separate( KALINDA.MENUS )

          package body        IMPL      is
end       IMPL;
```

`src/appli/bonjour.adb` et `src/appli/compteur.ads` : l'application de démonstration.

`src/appli/bonjour.adb` :
```ada
--        BONJOUR                       APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--        UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--        SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--        UN CLIC DANS LA FENETRE OU SA CASE DE FERMETURE : FIN NORMALE. LA TOUCHE E : EXCEPTION NON TRAITEE.

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

          procedure           BONJOUR                       is

  use DRAW, WINDOWS, EVENTS;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 250 ) );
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
    LIGNE(  72, "Clic dans la fen" & E_CIRC & "tre : fin normale." );
    LIGNE(  90, "Touche E : exception non trait" & E_AIGU & "e." );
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
            FINI := TRACK_GO_AWAY( W, E.WHERE );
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

`src/appli/compteur.ads` :
```ada
--        COMPTEUR            ETAT DE L'APPLICATION BONJOUR QUI SURVIT D'UN LANCEMENT A L'AUTRE TANT QUE LA BIBLIOTHEQUE
--                                      RESTE CHARGEE (LE DEMONSTRATEUR NE LA DECHARGE PAS)

          package             COMPTEUR            is

  LANCEMENTS                            : NATURAL           := 0;

end       COMPTEUR;
```

`make_appli_x86_64_X11.sh` : la construction d'une application.

`make_appli_x86_64_X11.sh` :
```bash
#!/bin/bash
#         MAKE_APPLI_X86_64_X11.SH      CONSTRUCTION D'UNE APPLICATION KALINDA EN BIBLIOTHEQUE PARTAGEE DE L'HOTE (DEMONSTRATEUR 4)
#
#         USAGE               ./make_appli_x86_64_X11.sh NOM        (src/appli/NOM.adb, PROCEDURE PRINCIPALE SANS PARAMETRE)
#         PRODUIT             appli_x86_64_X11/libNOM.so
#
#         L'APPLICATION EST COMPILEE AVEC L'INTERFACE DE KALINDA (src/api, src/api_bdy) ET LA VERSION APPLICATION DE
#         L'IMPLANTATION (src/impl_appl : DISPATCH A BASE ECRITE PAR LE CHARGEUR, CORPS IMPL VIDES), JAMAIS AVEC
#         src/hide NI src/impl_sys. LES PARTICULARITES DE GNAT SONT ICI ET DANS CHARGEUR_HOTE, NULLE PART AILLEURS :
#           -fPIC                CODE INDEPENDANT DE LA POSITION
#           gnatbind -n -LNOM    PAS DE PROGRAMME PRINCIPAL ; ELABORATION ET FINALISATION DANS NOMinit ET NOMfinal
#           -shared, -lgnat      LE RUNTIME GNAT PARTAGE AVEC LE SYSTEME (UN SEUL RUNTIME DANS LE PROCESSUS)
#           -Bsymbolic           LES REFERENCES INTERNES DE LA BIBLIOTHEQUE RESTENT LES SIENNES

set -e
NOM=$(echo "${1:?NOM DE L APPLICATION}" | tr A-Z a-z)
RACINE=$(cd "$(dirname "$0")" && pwd)
OBJ=$RACINE/build_appli_x86_64_X11/$NOM
mkdir -p "$OBJ" "$RACINE/appli_x86_64_X11"
cd "$OBJ"

SRCS="-I$RACINE/src/appli -I$RACINE/src/impl_appl -I$RACINE/src/api -I$RACINE/src/api_bdy"
gnatmake -q -c -a -gnat83 -g -fPIC $SRCS -D "$OBJ" "$RACINE/src/appli/$NOM.adb"
gnatbind -n -L$NOM -shared -I- $SRCS -aO"$OBJ" $NOM.ali
gcc -c -fPIC -g b~$NOM.adb
gcc -shared -Wl,-Bsymbolic -o "$RACINE/appli_x86_64_X11/lib$NOM.so" *.o -lgnat
echo "APPLICATION  $RACINE/appli_x86_64_X11/lib$NOM.so"
```

### Côté système (modules entiers)

`src/x86_64_linux/chargeur_hote.ads` et `.adb` : le chargement par `dlopen`. L'unité est dans `x86_64_linux` pour servir aux deux cibles Linux.

`src/x86_64_linux/chargeur_hote.ads` :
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
                                        end record;

  CHARGEMENT_IMPOSSIBLE                 : exception;                                                                    --| LA RAISON EST ECRITE DANS LA CONSOLE

  function CHARGE ( CHEMIN :STRING; NOM :STRING; BASE_TOC :SYSTEM.ADDRESS ) return POINTS_D_ENTREE;
                                                                                                    --| OUVRE LA BIBLIOTHEQUE CHEMIN, ECRIT BASE_TOC
                                                                                                    --| (ADRESSE DU DICTIONNAIRE DES TABLES DU SYSTEME)
                                                                                                    --| DANS SON DISPATCH.BASE_TOC, ET REND LES POINTS
                                                                                                    --| D'ENTREE DU PROGRAMME PRINCIPAL NOM

--======================================================================================================================
end       CHARGEUR_HOTE;
```

`src/x86_64_linux/chargeur_hote.adb` :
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
    return E;
  end CHARGE;

--======================================================================================================================
end       CHARGEUR_HOTE;
```

`src/finder/lanceur.ads` et `.adb` : une tâche par programme, et l'issue du lancement.

`src/finder/lanceur.ads` :
```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        LANCEUR                       LANCEMENT D'UNE APPLICATION DANS SA PROPRE TACHE ADA (DEMONSTRATEUR 4)
--
--        UN FICHIER DE TYPE APPL DONNE DANS SA PARTIE DONNEES LE CHEMIN, SUR L'HOTE, DE LA BIBLIOTHEQUE QUI CONTIENT
--        L'APPLICATION (appli_x86_64_X11/libNOM.so) ; NOM EST SON PROGRAMME PRINCIPAL. LE LANCEUR LA CHARGE PAR
--        CHARGEUR_HOTE, CREE UNE TACHE QUI L'ELABORE ET L'EXECUTE, ET ATTEND SA FIN : LE BUREAU EST SUSPENDU PENDANT CE
--        TEMPS, COMME SUR LE MACINTOSH PLUS SANS MULTIFINDER. UNE EXCEPTION DE L'APPLICATION S'ARRETE DANS SA TACHE.
--
--        CE MODULE PREFIGURE LE SEGMENT LOADER (UNITE 18 DE DISPATCH) : LAUNCH, EXIT_TO_SHELL.

with KALINDA;
use  KALINDA;

          package                       LANCEUR                       is

  type ISSUE                            is ( FIN_NORMALE, CHARGEMENT_IMPOSSIBLE,
                                             ARRET_SUR_CONSTRAINT_ERROR, ARRET_SUR_PROGRAM_ERROR,
                                             ARRET_SUR_STORAGE_ERROR, ARRET_SUR_TASKING_ERROR, ARRET_SUR_AUTRE_EXCEPTION );

  function LANCE ( NOM :STRING; DOSSIER :FILES.FOLDER ) return ISSUE;                     --| LANCER L'APPLICATION DU FICHIER NOM ET ATTENDRE
                                                                                                    --| SA FIN (NAME_ERROR, USE_ERROR SI LE FICHIER
                                                                                                    --| N'EST PAS LISIBLE)
  function NOM_EXCEPTION ( I :ISSUE ) return STRING;                                      --| "CONSTRAINT_ERROR"... POUR UN MESSAGE

end       LANCEUR;
```

`src/finder/lanceur.adb` :
```ada
with TEXT_IO, SYSTEM;
with DISPATCH, CHARGEUR_HOTE;
--======================================================================================================================

          package body                  LANCEUR                       is

--======================================================================================================================

  use FILES;

  task type PROGRAMME                   is                                                                              --| UNE TACHE PAR PROGRAMME LANCE
    entry DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE );
    entry FIN ( RESULTAT :out ISSUE );
  end PROGRAMME;

  type PROGRAMME_REF                    is access PROGRAMME;

  procedure LIS is new INPUT( CHARACTER );                                                          --| LECTURE D'UN CARACTERE


  task body PROGRAMME is
    ENTREES                             : CHARGEUR_HOTE.POINTS_D_ENTREE;
    R                                   : ISSUE                       := FIN_NORMALE;
  begin
    accept DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE ) do
      ENTREES := E;
    end DEMARRE;
    declare
      procedure INIT;                                                                     pragma INTERFACE( ADA, INIT );
                                                                                          for INIT use at ENTREES.INIT;
      procedure PRINCIPAL;                                                      pragma INTERFACE( ADA, PRINCIPAL );
                                                                                          for PRINCIPAL use at ENTREES.PRINCIPAL;
    begin
      INIT;                                                                                                   --| ELABORATION (UNE SEULE FOIS : LA BIBLIOTHEQUE
      PRINCIPAL;                                                                                    --| RESTE CHARGEE, LANCER A NOUVEAU N'ELABORE PAS)
    exception
      when CONSTRAINT_ERROR => R := ARRET_SUR_CONSTRAINT_ERROR;
      when PROGRAM_ERROR    => R := ARRET_SUR_PROGRAM_ERROR;
      when STORAGE_ERROR    => R := ARRET_SUR_STORAGE_ERROR;
      when TASKING_ERROR    => R := ARRET_SUR_TASKING_ERROR;
      when others           => R := ARRET_SUR_AUTRE_EXCEPTION;
    end;
    accept FIN ( RESULTAT :out ISSUE ) do
      RESULTAT := R;
    end FIN;
  end PROGRAMME;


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


  function LANCE ( NOM :STRING; DOSSIER :FOLDER ) return ISSUE is
    CHEMIN                              : constant STRING   := CHEMIN_HOTE( NOM, DOSSIER );
    P                                   : PROGRAMME_REF;
    R                                   : ISSUE;
  begin
    TEXT_IO.PUT_LINE( "LANCEUR : " & NOM & " (" & CHEMIN & ")" );
    begin
      P := new PROGRAMME;
      P.DEMARRE( CHARGEUR_HOTE.CHARGE( CHEMIN, PRINCIPAL_DE( CHEMIN ), DISPATCH.ADRS_TOC'ADDRESS ) );
    exception
      when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
        abort P.all;
        return CHARGEMENT_IMPOSSIBLE;
    end;
    P.FIN( R );
    TEXT_IO.PUT_LINE( "LANCEUR : " & NOM & " TERMINEE, " & ISSUE'IMAGE( R ) );
    return R;
  end LANCE;


  function NOM_EXCEPTION ( I :ISSUE ) return STRING is
  begin
    case I is
    when ARRET_SUR_CONSTRAINT_ERROR => return "CONSTRAINT_ERROR";
    when ARRET_SUR_PROGRAM_ERROR    => return "PROGRAM_ERROR";
    when ARRET_SUR_STORAGE_ERROR    => return "STORAGE_ERROR";
    when ARRET_SUR_TASKING_ERROR    => return "TASKING_ERROR";
    when others                     => return "une exception";
    end case;
  end NOM_EXCEPTION;

--======================================================================================================================
end       LANCEUR;
```

### Côté système (ancres et blocs)

`src/finder/finder_code.adb`, ligne 9 après le lot 3f. **Ancre :** `with COPIE_FICHIERS;`

Bloc à remplacer :
```ada
with      COPIE_FICHIERS;                                    --| COPIE D'UN FICHIER OU D'UN DOSSIER (DUPLIQUER)
```
Bloc à insérer :
```ada
with      COPIE_FICHIERS;                                    --| COPIE D'UN FICHIER OU D'UN DOSSIER (DUPLIQUER)
with      LANCEUR;                                           --| LANCEMENT D'UNE APPLICATION DANS SA TACHE (DEMONSTRATEUR 4)
```

`src/finder/finder_code.adb`, ligne 462 après le lot 3f. **Ancre :** `MUPLOC : POINT;`

Bloc à remplacer :
```ada
  MUPLOC                                : POINT;
```
Bloc à insérer :
```ada
  MUPLOC                                : POINT;

  LANCEMENT_DEMANDE           : BOOLEAN           := FALSE;  --| UNE APPLICATION A ETE OUVERTE (LISTS) : ELLE EST LANCEE
  NOM_A_LANCER                          : FILNAM;            --| APRES LE TRAITEMENT DE L'EVENEMENT, HORS DES LISTES
  DOSSIER_A_LANCER            : FOLDER;                      --| (QUI PEUVENT ETRE DEPLACEES)
```

`src/finder/finder_code.adb`, ligne 1654 après le lot 3f. **Ancre :** `end REPRISE;`

Bloc à remplacer :
```ada
  end REPRISE;
```
Bloc à insérer :
```ada
  end REPRISE;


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

`src/finder/finder_code.adb`, ligne 1851 après le lot 3f. **Ancre :** `end case; (BOUCLE D'EVENEMENTS, FIN DE TRAITEMENT)`

Bloc à remplacer :
```ada
      end case;
```
Bloc à insérer :
```ada
      end case;
      if LANCEMENT_DEMANDE then                              --| UNE APPLICATION OUVERTE PENDANT CET EVENEMENT
        LANCE_APPLICATION;
      end if;
```

`src/finder/finder_code-lists.adb`, lignes 1276–1277 après le lot 3f. **Ancre :** `TRAITE_FICHIER … null; (SI C'EST UN PROGRAMME)`

Bloc à remplacer :
```ada
                    null;
           --     LAUNCH( SL.FOLD, DL.DFOLD.O.T(NELT).NAME, AB );                                                       --| LE LANCER
```
Bloc à insérer :
```ada
                      LANCEMENT_DEMANDE := TRUE;             --| LE BUREAU LA LANCERA (LANCE_APPLICATION) UNE
                      NOM_A_LANCER      := DL.all.all.T( NELT ).NAME;  --| FOIS L'EVENEMENT TRAITE
                      DOSSIER_A_LANCER  := DOSSIER_DE( ( LST=> DL, IDX=> NELT ) );
```


### Scripts

- **`make_x86_64_linux_X11.sh`**, **`make_x86_64_linux_fb.sh`** : `-bargs -shared` (runtime GNAT partagé) et `-ldl`.
- **Tous les scripts de construction du système** (X11, fb, IDE, banc du catalogue, cibles nues, `make_test.sh`) : `-aI…/src/impl_appl` est retiré. Il précédait `impl_sys` et `hide` dans le chemin, et le système aurait pris les corps vides et le `DISPATCH` de l'application.
- **`scripts/pose_appli.sh`** et **`src/essais/pose_appli.adb`** : poser une application sur un volume, sans Bureau, comme `essai_catalogue`. Usage :

  `scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR`
- **`scripts/essai_x11.sh`** : le scénario `application`.
- **`.gitignore`** : `appli_x86_64_X11/` et `pose_appli_x86_64_X11`.

## Essayer chez toi

```
./make_x86_64_linux_X11.sh
./make_appli_x86_64_X11.sh bonjour
scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR
```

Deux précautions :
- **quitter KALINDA avant la pose**, qui écrit sur le volume ;
- la pose **retire le fichier `Desktop`** du volume, et le Bureau le recrée au montage (voir « Ce que le démonstrateur a appris », point 7). Il n'y range rien aujourd'hui.

Reposer une application de même nom la remplace.

Lance ensuite KALINDA comme d'habitude (`I FA`), ouvre le volume et double-clique sur Bonjour. Pour la boucle de développement, on modifie `src/appli/bonjour.adb`, on relance `make_appli…` et on relance KALINDA : le fichier APPL désigne la bibliothèque sur l'hôte, il n'y a pas à le reposer.

## Correctif du 4 décembre 2026 (`KALINDA_DEMO_4_CORRECTIF.patch`)

Chez Vincent, la pose échouait avec « KALINDA: cannot open DISPLAY ». Le script lançait `Xvfb` sur `:79` sans vérifier qu'il avait démarré, alors que `Xvfb` peut ne pas être installé ou `:79` être pris. Le script corrigé fonctionne ainsi :
- si `Xvfb` est installé, il le lance sur le premier numéro d'écran libre à partir de 79, et attend que l'écran existe ;
- sinon, il prend l'écran de la session (`$DISPLAY`) : une fenêtre KALINDA y apparaît le temps de la pose ;
- s'il n'y a aucun écran, il le dit et s'arrête ;
- `KALINDA_ECRAN=:N` impose un écran.

Les trois cas sont éprouvés : `Xvfb` présent avec `:79` déjà pris, `Xvfb` absent avec un écran de session, aucun écran. Le script affiche maintenant le résultat de la pose (`POSE …` ou l'exception) et rend un code non nul en cas d'échec.

Deuxième défaut : reposer une application de même nom levait `USE_ERROR` (le fichier existe). L'ancien fichier est maintenant retiré d'abord. Un volume posé deux fois se monte et l'application se lance.

Le patch complet `KALINDA_DEMO_4.patch` (`git diff lot3f demo4`) inclut le correctif. `KALINDA_DEMO_4_CORRECTIF.patch` ne porte que lui, pour qui a déjà appliqué le premier.

`scripts/pose_appli.sh`, corrigé :
```bash
#!/bin/bash
#         POSE_APPLI.SH     POSE D'UNE APPLICATION SUR UN VOLUME KALINDA (DEMONSTRATEUR 4)
#
#         CREE A LA RACINE DU VOLUME UN FICHIER DE TYPE APPL DONT LA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE,
#         DE LA BIBLIOTHEQUE DE L'APPLICATION (make_appli_x86_64_X11.sh). LE BUREAU LA LANCE PAR UN DOUBLE-CLIC.
#
#         USAGE       scripts/pose_appli.sh VOLUME NOM BIBLIOTHEQUE [CREATEUR]
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR
#         ECRAN       Xvfb S'IL EST INSTALLE (SUR UN NUMERO D'ECRAN LIBRE), SINON L'ECRAN DE LA SESSION ($DISPLAY) :
#                     UNE FENETRE KALINDA S'Y OUVRE LE TEMPS DE LA POSE. KALINDA_ECRAN=:N IMPOSE UN ECRAN.
#         PREALABLE   LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; BIBLIOTHEQUE=$(readlink -f "${3:?BIBLIOTHEQUE}"); CREATEUR=${4:-????}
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
( cd "$TRAVAIL" && printf 'I FA\n%s\n%s\n%s\n' "$NOM" "$BIBLIOTHEQUE" "$CREATEUR" | timeout 120 "$RACINE/pose_appli_x86_64_X11" ) \
          > "$TRAVAIL/pose.txt" 2>&1
grep -E '^(POSE|ECHEC|raised|KALINDA)' "$TRAVAIL/pose.txt"
grep -q '^POSE ' "$TRAVAIL/pose.txt"
```

`src/essais/pose_appli.adb`, après la lecture des trois lignes. **Ancre :** `CREATE( ":" & NOM( 1 .. LN ), RACINE );`

Bloc à insérer avant l'ancre :
```ada
  declare                                                    --| UNE APPLICATION DE MEME NOM EST REMPLACEE
    R                             : FOLDER            := RACINE;
  begin
    CAT_DELETE( ":" & NOM( 1 .. LN ), R );
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;
  end;
```

## Essais

| Essai | Résultat |
|---|---|
| les 27 scénarios du Bureau, dont `application` | vivants, sans exception dans les consoles ; `arret` code 0 ; `application` : fin normale, relance, arrêt sur `CONSTRAINT_ERROR` rattrapé, Bureau intact |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f et 3e | codes 0 |
| construction des deux cibles Linux (X11, fb), système lié au runtime GNAT partagé | sans erreur |
| application Bonjour (`make_appli_x86_64_X11.sh bonjour`) | `libbonjour.so`, symboles `bonjourinit`, `_ada_bonjour`, `dispatch__base_toc` présents |

## Pour le lot 4a

- Le Segment Loader en unité 18 de `DISPATCH` : `LAUNCH`, `EXIT_TO_SHELL`, avec `LANCEUR` pour corps.
- Les globales et la zone mémoire de chaque programme (`NEW_PROG`).
- Le jeton Toolbox, si l'on veut que le Bureau continue de vivre derrière l'application.
- Le déchargement : finaliser l'application sans finaliser le runtime commun.
- La réparation de `FA.xz`.
- Côté TLALOC : quels services de `_standrd.adb` et du runtime passeraient par une table du système.
