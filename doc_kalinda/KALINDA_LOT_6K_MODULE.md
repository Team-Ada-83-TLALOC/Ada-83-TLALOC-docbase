# KALINDA — Lot 6k, le module `SEGMENT_LOADER`

`src/impl_sys/kalinda-segment_loader-impl.adb` en entier, tel qu'il est après le lot 6k. Ce qui change est dit dans `KALINDA_LOT_6K.md` (6k.4) ; chaque changement porte un commentaire « LOT 6K » qui dit ce qui se passait avant. Les commentaires `--|` sont ramenés en colonne 61 pour la lecture ; dans le fichier ils sont en colonne 121, et les retraits sont des tabulations de 10.

Pour lire dans l'ordre : `FERME_TOUT` et la tâche `PROGRAMME` (la vie et la fin d'un programme), `LAUNCH` et sa procédure `RENONCE`, puis `LIS_TAILLE` et `SET_APP_MEMORY_SIZE`.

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
--
--        LOT 6K (REVUE) :
--          - A LA FIN D'UN PROGRAMME, CE QU'IL A LAISSE EST RENDU DANS SA TACHE (FERME_TOUT) : SES FENETRES, SES FICHIERS DE
--            RESSOURCES (TOUS, MIS A JOUR : RESOURCES.RSRC_ZONE_INIT), PUIS LES CHEMINS D'ACCES QU'IL A OUVERTS
--            (FILES.CLOSE_FILES_OF). CHAQUE ETAPE EST PROTEGEE A PART ; LA TACHE REND TOUJOURS LE JETON ;
--          - EXIT_TO_SHELL NOTE LA FIN (FIN_FORCEE) AVANT DE LEVER FIN_DEMANDEE : UN PROGRAMME QUI ARRETE L'EXCEPTION
--            (WHEN OTHERS) EST ARRETE A SON PROCHAIN GET_NEXT_EVENT ;
--          - LAUNCH NE LEVE PAS D'EXCEPTION ; S'IL NE LANCE PAS, IL REND CE QU'IL A PRIS (RENONCE : ZONE, BLOCS,
--            BIBLIOTHEQUE, DOCUMENTS EN ATTENTE) ET LAISSE AU BUREAU SA ZONE COURANTE ;
--          - LA TAILLE MEMOIRE (LIS_TAILLE, SET_APP_MEMORY_SIZE) EST LUE ET ECRITE SANS CHANGER LE FICHIER DE RESSOURCES
--            COURANT DE L'APPELANT, NI FERMER UN FICHIER QU'IL A OUVERT LUI-MEME ; ELLE NE CHANGE PAS TANT QUE LE PROGRAMME
--            EST EN COURS (USE_ERROR).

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
  procedure CANCEL_SHUTDOWN;                                 --| (10) LOT 5F

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..10 ) := (  --| TABLE DE SAUT
                                          LAUNCH'ADDRESS,             EXIT_TO_SHELL'ADDRESS,
                                          SET_APP_FILES'ADDRESS,      COUNT_APP_FILES'ADDRESS,
                                          GET_APP_FILES'ADDRESS,      CLR_APP_FILES'ADDRESS,
                                          APP_MEMORY_SIZE'ADDRESS,    SET_APP_MEMORY_SIZE'ADDRESS,
                                          SET_FRONT_PROGRAM'ADDRESS,  GET_EXITED'ADDRESS,
                                          CANCEL_SHUTDOWN'ADDRESS
                                          );

  type DOCUMENTS_REF                    is access APP_FILE_LIST;
  DOCS_A_DONNER                         : DOCUMENTS_REF               := null;  --| SET_APP_FILES : POUR LE PROCHAIN LAUNCH
  MESSAGE_A_DONNER            : APP_MESSAGE                 := APP_OPEN;

  FIN_DEMANDEE                          : exception;         --| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE

  task type PROGRAMME                   is                   --| UNE TACHE ADA PAR PROGRAMME LANCE ; SON NUMERO
    entry DEMARRE ( NUMERO :POSITIVE );                      --| EST CELUI DE SA FICHE
  end PROGRAMME;

  type PROGRAMME_REF                    is access PROGRAMME;

  type CHAINE                           is access STRING;    --| LE CHEMIN DE LA BIBLIOTHEQUE SUR L'HOTE (LOT 5B)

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
                                          CHEMIN  : CHAINE            := null;  --| UN SEUL EXEMPLAIRE PAR BIBLIOTHEQUE (LOT 5B)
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
  procedure LIBERE_CHAINE     is new UNCHECKED_DEALLOCATION( STRING, CHAINE );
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

  procedure FERME_TOUT ( T :TSK ) is                         --| LOT 6K : CE QUE LE PROGRAMME LAISSE A SA FIN, RENDU DANS SA
  begin                                                      --| TACHE (ELLE DETIENT LE JETON, CUR_TSK EST LE PROGRAMME).
    begin                                                    --| CHAQUE ETAPE A SON BLOC : L'ECHEC DE L'UNE N'EMPECHE PAS LES
      for K in 1 .. 64 loop                                  --| SUIVANTES (LE RETRAIT DES FENETRES ET LA FERMETURE DE LA PARTIE
        exit when FRONT_WINDOW = NO_WINDOW;                  --| RESSOURCES ETAIENT DANS LE MEME). SES FENETRES : FRONT_WINDOW NE
        declare                                              --| REND QUE CELLES DE LA TACHE COURANTE
          W                             : WINDOW            := FRONT_WINDOW;
        begin
          DISPOSE_WINDOW( W );
        end;
      end loop;
    exception
      when others => null;
    end;
    begin                                                    --| SES FICHIERS DE RESSOURCES, MIS A JOUR ET FERMES : SA PARTIE
      RESOURCES.RSRC_ZONE_INIT;                              --| RESSOURCES ET CEUX QU'IL A OUVERTS (SEULE LA PREMIERE ETAIT
    exception                                                --| FERMEE ; LES AUTRES RESTAIENT OUVERTS, LEURS AJOUTS PERDUS)
      when others => null;
    end;
    begin                                                    --| SES AUTRES FICHIERS (ILS RESTAIENT OUVERTS JUSQU'A L'ARRET :
      FILES.CLOSE_FILES_OF( T );                             --| NI SUPPRIMES NI RENOMMES, ET PAS REPORTES AU CATALOGUE)
    exception
      when others => null;
    end;
  end FERME_TOUT;


--______________________________________________________________________________________________________________________

  task body PROGRAMME is
    N                                   : NATURAL           := 0;
    R                                   : LAUNCH_RESULT               := NORMAL_EXIT;
    RF_PROG                             : FILE_TYPE;         --| SA PARTIE RESSOURCES, OUVERTE POUR LUI
    A_LE_JETON                          : BOOLEAN           := FALSE;
  begin
    accept DEMARRE ( NUMERO :POSITIVE ) do
      N := NUMERO;
    end DEMARRE;
    JETON.PRENDRE( FICHES( N ).T );                          --| LE BUREAU LE REND A SON PROCHAIN GET_NEXT_EVENT
    A_LE_JETON := TRUE;

    begin                                                    --| SA PARTIE RESSOURCES DEVIENT SON FICHIER DE
      RESOURCES.OPEN_RES_FILE( RF_PROG,                      --| RESSOURCES COURANT (DANS SES GLOBALES ; SA CARTE
                               FICHES( N ).NOM.S( 1 .. NATURAL( FICHES( N ).NOM.LEN ) ),  --| EST DANS SA ZONE)
                               FICHES( N ).DOSSIER );
    exception
      when others => null;                                   --| LOT 6K : PAS DE PARTIE RESSOURCES, OU ILLISIBLE, QUELLE QUE
    end;                                                     --| SOIT L'EXCEPTION (UNE EXCEPTION NON PREVUE TUAIT LA TACHE AVEC
                                                             --| LE JETON : PLUS RIEN NE TOURNAIT)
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

    FERME_TOUT( FICHES( N ).T );                             --| LOT 6K

    begin
      QUITTE( N, R );
    exception
      when others => null;
    end;
    JETON.RENDRE;                                            --| LE BUREAU LE RELEVERA (GET_EXITED)
  exception
    when others =>                                           --| LOT 6K : QUOI QU'IL ARRIVE, LE PROGRAMME EST FINI COMME LES
      if N /= 0 and then FICHES( N ).ETAT = EN_COURS then    --| AUTRES, SA FICHE MARQUEE TERMINEE ET LE JETON RENDU
        if A_LE_JETON then
          FERME_TOUT( FICHES( N ).T );
          begin
            QUITTE( N, OTHER_EXCEPTION_RAISED );
          exception
            when others => null;
          end;
        end if;
        FICHES( N ).RESULTAT := OTHER_EXCEPTION_RAISED;
        FICHES( N ).ETAT     := TERMINE;
        GLOBALES.PROGRAMMES( N ).T := NO_TSK;
      end if;
      if A_LE_JETON then
        JETON.RENDRE;
      end if;
  end PROGRAMME;


--______________________________________________________________________________________________________________________

  function CHEMIN_HOTE ( NOM :STRING; DOSSIER :FOLDER ) return STRING is  --| LA PARTIE DONNEES DU FICHIER APPL. LOT 6K : LE FICHIER EST
    CHEMIN_MAX                          : constant                    := 1024;  --| REFERME SI SA LECTURE ECHOUE (IL RESTAIT OUVERT) ; LA CHAINE
    F                                   : FILE_TYPE;
    S                                   : STRING( 1 .. CHEMIN_MAX );  --| EST BORNEE (ELLE AVAIT LA TAILLE DU FICHIER, SUR LA PILE)
    L                                   : NATURAL           := 0;
    N                                   : NATURAL;
  begin
    OPEN( F, IN_FILE, ":" & NOM, "", DOSSIER );
    begin
      N := SIZE( F );
      if N > CHEMIN_MAX then
        N := CHEMIN_MAX;
      end if;
      for I in 1 .. N loop
        LIS( F, S( I ) );
        exit when S( I ) = ASCII.LF or S( I ) = ASCII.NUL;
        L := I;
      end loop;
    exception
      when others =>
        CLOSE( F );
        raise;
    end;
    CLOSE( F );
    return S( 1 .. L );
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

  function  MEME_NOM ( A, B :STRING ) return BOOLEAN is      --| LOT 6K : DEUX NOMS DE FICHIER, A LA CASSE PRES (LOT 6H)
    function MAJ ( C :CHARACTER ) return CHARACTER is
    begin
      if C in 'a' .. 'z' then
        return CHARACTER'VAL( CHARACTER'POS( C ) - 32 );
      end if;
      return C;
    end MAJ;
  begin
    if A'LENGTH /= B'LENGTH then
      return FALSE;
    end if;
    for I in A'RANGE loop
      if MAJ( A( I ) ) /= MAJ( B( B'FIRST + ( I - A'FIRST ) ) ) then
        return FALSE;
      end if;
    end loop;
    return TRUE;
  end MEME_NOM;


--______________________________________________________________________________________________________________________

  procedure LIS_TAILLE ( NAME :STRING; FROM_FOLDER :FOLDER; PREFEREE, MINIMALE :out LONG ) is  --| LA RESSOURCE DE TAILLE DE LA PARTIE RESSOURCES
    AVANT                               : constant FILE_TYPE          := RESOURCES.CUR_RES_FILE;  --| DU PROGRAMME ; DEFAULT_APP_MEMORY SANS ELLE.
    RF                                  : FILE_TYPE;         --| LOT 6K : AUCUNE EXCEPTION N'EN SORT ; L'APPELANT
    OUVERTE                             : BOOLEAN           := FALSE;  --| GARDE SON FICHIER DE RESSOURCES COURANT ; SI
    DEJA                                : BOOLEAN           := FALSE;  --| C'EST LUI QUI AVAIT OUVERT CETTE PARTIE
    H                                   : MEMORY.HDL;        --| RESSOURCES, ELLE LUI RESTE OUVERTE (DEPUIS LE
    P, M                      : LONG                        := DEFAULT_APP_MEMORY;  --| LOT 6J, OPEN_RES_FILE REND ALORS SON FICHIER :
  begin                                                      --| LE FERMER ICI LE LUI FERMAIT)
    begin
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
      OUVERTE := TRUE;
      DEJA    := RESOURCES.CUR_RES_FILE = AVANT;             --| UN FICHIER QUI VIENT D'ETRE OUVERT EST LE COURANT
      RESOURCES.USE_RES_FILE( RF );
      H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
      if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF  --| LA SIENNE (LA RECHERCHE CONTINUE SINON DANS
         and then GET_HANDLE_SIZE( H ) >= TAILLES.OBJET'SIZE / SYSTEM.STORAGE_UNIT then  --| LES AUTRES FICHIERS OUVERTS), ET ENTIERE
        declare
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
    exception
      when others =>                                         --| PAS DE PARTIE RESSOURCES, OU ILLISIBLE
        P := DEFAULT_APP_MEMORY; M := DEFAULT_APP_MEMORY;
    end;
    begin
      if OUVERTE and not DEJA then
        RESOURCES.CLOSE_RES_FILE( RF );
      end if;
    exception
      when others => null;
    end;
    begin
      RESOURCES.USE_RES_FILE( AVANT );
    exception
      when others => null;
    end;
    PREFEREE := P; MINIMALE := M;
  end LIS_TAILLE;



--______________________________________________________________________________________________________________________
                                                             --| (0)
          function            LAUNCH                        ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is

  ZONE_APPELANTE              : constant ZONE               := GET_ZONE;
  LIBRE_AVANT                           : constant SBYTES   := FREE_MEM( ORIG_ZONE );
  N                                     : NATURAL           := 0;
  E                                     : CHARGEUR_HOTE.POINTS_D_ENTREE;
  Z                                     : ZONE              := NO_ZONE;
  G                                     : GLOBALES.APROG_TASK_GLOBS;
  P                                     : PROG              := NO_PROG;
  T                                     : TSK               := NO_TSK;
  PREFEREE, MINIMALE, TAILLE  : LONG;
  NOM                                   : FILNAM;
  BARRE                                 : MENUS.MBAR;
  CH                                    : CHAINE;
  CHARGEE                               : BOOLEAN           := FALSE;  --| LA BIBLIOTHEQUE EST CHARGEE
  FICHE_PRISE                           : BOOLEAN           := FALSE;  --| LA FICHE N EST REMPLIE
  PARTI                                 : BOOLEAN           := FALSE;  --| LA TACHE DU PROGRAMME A DEMARRE

  procedure RENONCE is                                       --| LOT 6K : LANCEMENT ABANDONNE, A QUELQUE ETAPE QUE CE SOIT.
  begin                                                      --| TOUT CE QUI A ETE PRIS EST RENDU : LA ZONE DU BUREAU REDEVIENT
    SET_ZONE( ZONE_APPELANTE );                              --| COURANTE, LA FICHE EST LIBRE, LES BLOCS DE TACHE ET DE
    if FICHE_PRISE then                                      --| PROGRAMME, LA ZONE, LES GLOBALES ET LA BIBLIOTHEQUE SONT
      if FICHES( N ).TACHE /= null then                      --| RENDUS, LES DOCUMENTS DE SET_APP_FILES OUBLIES (ILS ALLAIENT
        abort FICHES( N ).TACHE.all;                         --| AU PROGRAMME LANCE ENSUITE) ET LE CHEMIN LIBERE
      end if;
      LIBERE_DOCS( FICHES( N ).DOCS );
      FICHES( N ).CHEMIN := null;                            --| C'EST CH, LIBERE PLUS BAS
      FICHES( N ).ETAT   := LIBRE;
      FICHES( N ).T      := NO_TSK;
      GLOBALES.PROGRAMMES( N ).T := NO_TSK;
    end if;
    DISPOSE_TSK( T );
    DISPOSE_PROG( P ); P := NO_PROG;
    if Z /= NO_ZONE then
      DISPOS_PTR( EN_ADRESSE( Z ) );
      Z := NO_ZONE;
    end if;
    if GLOBALES."/="( G, null ) then
      LIBERE( G );
    end if;
    if CHARGEE then
      CHARGEE := FALSE;
      CHARGEUR_HOTE.DECHARGE( E );
    end if;
    LIBERE_DOCS( DOCS_A_DONNER );
    MESSAGE_A_DONNER := APP_OPEN;
    LIBERE_CHAINE( CH );
  end RENONCE;

begin
  begin
    CH := new STRING'( CHEMIN_HOTE( NAME, FROM_FOLDER ) );   --| LA BIBLIOTHEQUE DU PROGRAMME, SUR L'HOTE
  exception
    when others =>                                           --| LOT 6K : PAS DE FICHIER, OU ILLISIBLE (NAME_ERROR SORTAIT,
      TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " : FICHIER ABSENT OU ILLISIBLE" );  --| LES DOCUMENTS RESTAIENT EN ATTENTE)
      RENONCE;
      return LOAD_FAILED;
  end;
  for I in FICHES'RANGE loop                                 --| DEJA LANCE : IL PASSE DEVANT ET RECOIT LES DOCUMENTS
    if FICHES( I ).ETAT = EN_COURS and then FICHES( I ).CHEMIN.all = CH.all then  --| (OPEN_EVENT A SON PROCHAIN GET_NEXT_EVENT)
      TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " : "
                        & FICHES( I ).NOM.S( 1 .. NATURAL( FICHES( I ).NOM.LEN ) )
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
  if N = 0 or NAME'LENGTH > NOM.S'LENGTH then
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, TROP DE PROGRAMMES" );
    RENONCE;
    return NOT_ENOUGH_MEMORY;
  end if;

  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CH.all & ")" );
    E := CHARGEUR_HOTE.CHARGE( CH.all, PRINCIPAL_DE( CH.all ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      RENONCE;
      return LOAD_FAILED;
  end;
  CHARGEE := TRUE;

  LIS_TAILLE( NAME, FROM_FOLDER, PREFEREE, MINIMALE );
  SET_ZONE( ORIG_ZONE );                                     --| SA ZONE, PRISE DANS LA ZONE ORIGINE
  begin
    TAILLE := PREFEREE;
    NEW_ZONE( SBYTES( TAILLE ) );
  exception
    when others =>
      begin
        TAILLE := MINIMALE;
        NEW_ZONE( SBYTES( TAILLE ) );
      exception
        when others =>
          RENONCE;
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;
  BARRE := MENUS.GET_NEW_M_BAR( 0 );                         --| SA BARRE DES MENUS, DANS SA ZONE (LOT 6K : SI ELLE N'Y TIENT
  SET_ZONE( ZONE_APPELANTE );                                --| PAS, LE TRAITE-EXCEPTIONS DE LA FIN REND TOUT ; L'EXCEPTION
                                                             --| SORTAIT, LA ZONE DU PROGRAMME RESTAIT CELLE DU BUREAU)
  G := new GLOBALES.PROG_TASK_GLOBS'(                        --| SES GLOBALES ; JETON.PRENDRE LUI DONNERA SA ZONE
          CUR_ZONE            => Z,
          MEM_SIZE            => SBYTES( TAILLE ),
          STK_SIZE            => 0,
          STK_LIMIT           => SYSTEM.NULL_ADDRESS,
          ACTIVE_TE_HDL                 => null,
          CUR_FOLDER                    => FROM_FOLDER,
          THE_PORT            => GET_W_MGR_PORT,
          RAND_SEED           => 1,
          RES_GLOBS           => RESOURCES.DEFAULT_RES_GLOBS,
          INFOAPPLITACHE                => 0,
          NEXT_INTERACTABLE   => NO_TSK,
          VERS_ARRIERE_PLAN   => FALSE,
          VERS_AVANT_PLAN               => FALSE,
          ARRET_DEMANDE                 => FALSE,
          FIN_FORCEE                    => FALSE,
          DOCUMENTS_DONNES    => FALSE,
          BARRE                         => BARRE,
          VOL_PROGRAMME       => FILES.PARVOL( FROM_FOLDER ),
          EN_DIALOGUE         => 0
          );
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );  --| SON BLOC PROGRAMME, SA ZONE DONNEE
  if P /= NO_PROG then                                       --| LOT 6K : SANS BLOC PROGRAMME, PAS DE BLOC DE TACHE
    T := DECLARE_TSK( P, G.all'ADDRESS );                    --| (DECLARE_TSK( NO_PROG ) LEVAIT CONSTRAINT_ERROR)
  end if;
  if P = NO_PROG or T = NO_TSK then
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, PLUS DE BLOC DE PROGRAMME OU DE TACHE" );
    RENONCE;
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
                       DOCS             => DOCS_A_DONNER,
                       MESSAGE          => MESSAGE_A_DONNER,
                       TACHE  => null,
                       RESULTAT         => NORMAL_EXIT );
  FICHE_PRISE      := TRUE;
  DOCS_A_DONNER    := null;
  MESSAGE_A_DONNER := APP_OPEN;
  GLOBALES.PROGRAMMES( N ) := ( T => T, NOM => NOM );

  FICHES( N ).TACHE := new PROGRAMME;                        --| SA TACHE ADA ; ELLE ATTEND LE JETON
  FICHES( N ).TACHE.DEMARRE( N );
  PARTI := TRUE;
  SET_FRONT_PROGRAM( T );
  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " LANCE, ZONE DE" & LONG'IMAGE( TAILLE / 1024 ) & " KO" );
  return NORMAL_EXIT;

exception
  when others =>                                             --| LOT 6K : AUCUNE EXCEPTION NE SORT DE LAUNCH. UN PROGRAMME
    if PARTI then                                            --| PARTI LE RESTE ; SINON TOUT EST RENDU
      return NORMAL_EXIT;
    end if;
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, PAS ASSEZ DE MEMOIRE" );
    RENONCE;
    return NOT_ENOUGH_MEMORY;

end       LAUNCH;


--______________________________________________________________________________________________________________________
                                                             --| (1)
          procedure           EXIT_TO_SHELL                 is

  N                                     : constant NATURAL  := FICHE_DE( CUR_TSK );
begin
  if N /= 0 then                                             --| SANS EFFET HORS D'UN PROGRAMME LANCE
    FICHES( N ).G.all.FIN_FORCEE := TRUE;                    --| LOT 6K : SI LE PROGRAMME ARRETE L'EXCEPTION (WHEN OTHERS),
    raise FIN_DEMANDEE;                                      --| SON PROCHAIN GET_NEXT_EVENT LA RELEVE (EVENTS, FIN_IMPOSEE) :
  end if;                                                    --| IL CONTINUAIT COMME SI DE RIEN N'ETAIT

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
          procedure           SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ) is

  AVANT                                 : constant FILE_TYPE          := RESOURCES.CUR_RES_FILE;  --| LOT 6K : COMME LIS_TAILLE, L'APPELANT GARDE SON FICHIER DE
  RF                                    : FILE_TYPE;         --| RESSOURCES COURANT, ET LA PARTIE RESSOURCES QU'IL AURAIT
  OUVERTE                               : BOOLEAN           := FALSE;  --| OUVERTE LUI-MEME (ELLE EST ALORS MISE A JOUR, PAS FERMEE)
  DEJA                                  : BOOLEAN           := FALSE;
  H                                     : MEMORY.HDL;
  FI                                    : FINFO;

  procedure REMET is
  begin
    RESOURCES.USE_RES_FILE( AVANT );
  exception
    when others => null;
  end REMET;

begin
  for I in FICHES'RANGE loop                                 --| LOT 6K : LA TAILLE D'UN PROGRAMME EN COURS NE CHANGE PAS
    if FICHES( I ).ETAT = EN_COURS and then FICHES( I ).DOSSIER = FROM_FOLDER  --| (LE PROGRAMME A SA PARTIE RESSOURCES OUVERTE : IL Y AURAIT
       and then MEME_NOM( FICHES( I ).NOM.S( 1 .. NATURAL( FICHES( I ).NOM.LEN ) ), NAME ) then  --| DEUX CARTES DU MEME FICHIER, ET LA SIENNE, ECRITE A SA FIN,
      raise IO_EXCEPTIONS.USE_ERROR;                         --| EFFACERAIT LE CHANGEMENT)
    end if;
  end loop;
  GET_F_INFO( ":" & NAME, FROM_FOLDER, FI );                 --| NAME_ERROR SI LE FICHIER N'EXISTE PAS (UNE PARTIE RESSOURCES
                                                             --| ETAIT CREEE POUR UN FICHIER QUI N'EXISTAIT PAS)
  begin
    begin
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
    exception
      when IO_EXCEPTIONS.NAME_ERROR =>                       --| PAS ENCORE DE PARTIE RESSOURCES
        RESOURCES.CREATE_RES_FILE( NAME, FROM_FOLDER );
        RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
    end;
    OUVERTE := TRUE;
    DEJA    := RESOURCES.CUR_RES_FILE = AVANT;
    RESOURCES.USE_RES_FILE( RF );
    H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
    if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF
       and then GET_HANDLE_SIZE( H ) >= TAILLES.OBJET'SIZE / SYSTEM.STORAGE_UNIT then
      declare
        T                                 : constant TAILLES.HDL        := TAILLES.TO_HDL( H );
      begin
        T.all.all.O.PREFERRED_SIZE := SIZE;
        if T.all.all.O.MINIMUM_SIZE <= 0 or T.all.all.O.MINIMUM_SIZE > SIZE then
          T.all.all.O.MINIMUM_SIZE := SIZE;
        end if;
      end;
      RESOURCES.CHANGED_RESOURCE( H );
    else
      if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF then  --| UNE RESSOURCE DE TAILLE TRONQUEE EST REMPLACEE
        RESOURCES.RMVE_RESOURCE( H );
      end if;
      declare
        T                                 : TAILLES.HDL                 := TAILLES.NEW_HANDLE;
      begin
        T.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => SIZE, MINIMUM_SIZE => SIZE );
        RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( T ), SIZE_RES_TYPE, SIZE_RES_ID, "" );
      exception
        when others =>
          TAILLES.DISPOS_HANDLE( T );
          raise;
      end;
    end if;
    if DEJA then
      RESOURCES.UPDATE_RES_FILE( RF );
    else
      OUVERTE := FALSE;                                      --| MEME SI SA MISE A JOUR ECHOUE, LE FICHIER EST FERME
      RESOURCES.CLOSE_RES_FILE( RF );
    end if;
  exception
    when others =>
      if OUVERTE and not DEJA then
        begin
          RESOURCES.CLOSE_RES_FILE( RF );
        exception
          when others => null;
        end;
      end if;
      REMET;
      raise;
  end;
  REMET;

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
        LIBERE_CHAINE( F.CHEMIN );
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


--______________________________________________________________________________________________________________________
                                                             --| (10)
          procedure           CANCEL_SHUTDOWN               is  --| LOT 5F. LE PROGRAMME A RECU STOP_EVENT (ETEINDRE) ET
                                                             --| REFUSE DE SE TERMINER : L'UTILISATEUR A ANNULE SA
begin                                                        --| QUESTION ("ENREGISTRER ?"...). LE BUREAU RENONCE A
  GLOBALES.ARRET_REFUSE := TRUE;                             --| ETEINDRE ; HORS D'UN ETEINDRE, L'APPEL EST SANS EFFET
end       CANCEL_SHUTDOWN;


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;  --| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end       IMPL;                                              --| DANS LA TABLE DES TOCS DU SYSTEME
```
