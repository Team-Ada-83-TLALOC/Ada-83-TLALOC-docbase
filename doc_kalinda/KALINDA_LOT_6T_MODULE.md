# KALINDA — Lot 6t : les deux corps de `NOYAU`

Suite de `KALINDA_LOT_6T.md` (6t.4). Les deux fichiers tels qu'ils sont après le lot 6t, entiers.

## `src/impl_sys/kalinda-noyau-impl.adb`

Pour lire dans l'ordre : les règles (le commentaire « LOT 6T ») ; la table de sauts ; les globales du système ; la fiche d'une tâche, qui n'a plus que trois champs ; `EN_SERVICE`, par où passent toutes les routines ; puis les six routines dans l'ordre de la table ; enfin l'élaboration, qui fait la liste libre et pose la table.

```ada
with DISPATCH, KALINDA, GLOBALES;
use  KALINDA;

separate( KALINDA.NOYAU )
--============================================================================================================

                    package body                  IMPL                is

--============================================================================================================
--|       LOT 6T : LE MODULE EST RECRIT. LE MICRO-NOYAU D'ORIGINE (FILES DE TACHES PRETES, COMMUTATION, ENTREES,
--|       RENDEZ-VOUS, DELAIS, TACHES VBL, BLOCS PROGRAMMES) EST RETIRE : UN PROGRAMME EST UNE TACHE ADA LANCEE PAR
--|       SEGMENT_LOADER, ET LE PARTAGE DU TOOLBOX SE FAIT PAR LE JETON (JETON). NOYAU TIENT CE QUI RESTE :
--|       - LA TABLE DES TACHES (31), AVEC SA LISTE LIBRE. UNE "TACHE" (TSK) EST ICI UN PROGRAMME : LE BUREAU OU UN
--|         PROGRAMME LANCE. SA FICHE NE PORTE QUE L'ADRESSE DE SES GLOBALES, QU'IL A DES SA DECLARATION ET GARDE ;
--|       - LA TACHE COURANTE, CELLE QUI DETIENT LE JETON ;
--|       - LES GLOBALES DU SYSTEME, QUI NE SERVENT QU'A NO_TSK : LES APPELS FAITS AVANT GO.
--|       LES REGLES :
--|       - UNE TACHE EN SERVICE A TOUJOURS SES GLOBALES : UNE DECLARATION SANS GLOBALES EST REFUSEE ;
--|       - SE SERVIR D'UNE TACHE RENDUE EST UNE ERREUR DU SYSTEME, SIGNALEE PAR NO_TSK_GIVEN : GADR, SET_CUR_TSK
--|         (AUSSI POUR NO_TSK). RENDRE LA TACHE COURANTE EST SIGNALE DE MEME. RIEN N'EST CHANGE QUAND ELLE EST LEVEE ;
--|       - RENDRE UNE TACHE NULLE OU DEJA RENDUE NE FAIT RIEN.

  use SYSTEM, TYPES, MEMORY;

  procedure GO                          ( CODE, GLOBS :ADDRESS );  --| (0)
  function  DECLARE_TSK                 ( GLOBS :ADDRESS )                                return TSK;  --| (1)
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| (2)
  function  CUR_TSK                                                                       return TSK;  --| (3)
  procedure SET_CUR_TSK                 ( T :TSK );          --| (4)
  function  GADR                        ( T :TSK )                                        return ADDRESS;  --| (5)

  NOYAU_TOC                   : constant DISPATCH.TOC ( 0..5 ) := (  --| TABLE DE SAUT
                     0 => GO'ADDRESS,                        1 => DECLARE_TSK'ADDRESS,
                     2 => DISPOSE_TSK'ADDRESS,               3 => CUR_TSK'ADDRESS,
                     4 => SET_CUR_TSK'ADDRESS,               5 => GADR'ADDRESS
                    );

  SYSTEM_GLOBS                : GLOBALES.PROG_TASK_GLOBS    := (  --| LES GLOBALES DU SYSTEME : CELLES DES APPELS FAITS
                    CUR_ZONE            => MEMORY.GET_ZONE,  --| AVANT GO (GADR( NO_TSK )), PAS CELLES D'UNE
                    MEM_SIZE            => 128 * 1024,       --| TACHE
                    STK_SIZE            => 32 * 1024,
                    STK_LIMIT           => SYSTEM.NULL_ADDRESS,
                    CUR_FOLDER          => FILES.NO_FOLDER,
                    THE_PORT            => null,
                    RAND_SEED           => 1,
                    ACTIVE_TE_HDL       => null,
                    RES_GLOBS           => RESOURCES.DEFAULT_RES_GLOBS,
                    NEXT_INTERACTABLE   => NOYAU.NO_TSK,
                    VERS_ARRIERE_PLAN   => FALSE,
                    VERS_AVANT_PLAN     => FALSE,
                    ARRET_DEMANDE       => FALSE,
                    FIN_FORCEE          => FALSE,
                    DOCUMENTS_DONNES    => FALSE,
                    BARRE               => MENUS.NO_MBAR,
                    VOL_PROGRAMME       => FILES.NO_VOLUME,
                    EN_DIALOGUE         => 0,
                    DIALOGUES           => null,
                    MASQUE_EVENEMENTS   => KALINDA.EVENTS.EVERY_EVENT  --| (ELABOREES AVANT EVENTS)
                    );

  type TCB_REC                is record                      --| LA FICHE D'UNE TACHE
                                EN_SERVICE        : BOOLEAN           := FALSE;  --| DECLAREE, PAS ENCORE RENDUE
                                NEXT              : TSK               := NO_TSK;  --| LA SUIVANTE DE LA LISTE LIBRE
                                GLOBS             : ADDRESS           := NULL_ADDRESS;  --| SES GLOBALES, JAMAIS NULLES EN SERVICE
                              end record;
  type TCB_POOL               is array ( TSK_IDX ) of TCB_REC;

  TCB                         : TCB_POOL;
  FREE_TSK                    : TSK               := NO_TSK;  --| LES FICHES LIBRES
  CURRENT_TSK                 : TSK               := NO_TSK;  --| LA TACHE COURANTE ; NO_TSK AVANT GO
  PARTI                       : BOOLEAN           := FALSE;  --| GO A ETE APPELEE

                                                  ----------
          function                                EN_SERVICE                    ( T :TSK )
                                                                                return BOOLEAN is
begin
  return T /= NO_TSK and then TCB( T ).EN_SERVICE;
end       EN_SERVICE;
          ----------------------------------------------------------------------------------------------------

                                                  --
          procedure                               GO                            ( CODE, GLOBS :ADDRESS ) is  --| LE DEMARRAGE : LA TACHE DU BUREAU EST DECLAREE
                                                             --| AVEC SES GLOBALES ET DEVIENT COURANTE, PUIS
  T                 : TSK;                                   --| CODE EST APPELE ; GO REVIENT QUAND IL REVIENT.
begin                                                        --| UN SECOND GO NE FAIT RIEN. SANS GLOBALES, LE
  if PARTI then return; end if;                              --| BUREAU N'EST PAS LANCE : NO_TSK_GIVEN
  T := DECLARE_TSK( GLOBS );
  if T = NO_TSK then raise NO_TSK_GIVEN; end if;
  CURRENT_TSK := T;
  PARTI := TRUE;
  declare
    procedure EXE; pragma INTERFACE( ADA, EXE ); for EXE use at CODE;
  begin
    EXE;
  end;
end       GO;
          ----------------------------------------------------------------------------------------------------

                                                  -----------
          function                                DECLARE_TSK                   ( GLOBS :ADDRESS )  --| UNE FICHE POUR UN PROGRAMME, AVEC SES GLOBALES ;
                                                                                return TSK is  --| NO_TSK SI LA TABLE EST PLEINE, OU SANS GLOBALES

  T                 : constant TSK      := FREE_TSK;
begin
  if GLOBS = NULL_ADDRESS then return NO_TSK; end if;
  if T /= NO_TSK then
    FREE_TSK := TCB( T ).NEXT;
    TCB( T ) := ( EN_SERVICE => TRUE, NEXT => NO_TSK, GLOBS => GLOBS );
  end if;
  return T;
end       DECLARE_TSK;
          ----------------------------------------------------------------------------------------------------

                                                  -----------
          procedure                               DISPOSE_TSK                   ( T :in out TSK ) is  --| LA FICHE EST RENDUE ET T REVIENT A NO_TSK. UNE
begin                                                        --| TACHE NULLE OU DEJA RENDUE : RIEN N'EST RENDU
  if not EN_SERVICE( T ) then                                --| (RENDUE DEUX FOIS, LA FICHE ETAIT CHAINEE SUR
    T := NO_TSK;                                             --| ELLE-MEME ET DONNEE ENSUITE A DEUX PROGRAMMES).
    return;                                                  --| LA TACHE COURANTE N'EST PAS RENDUE : C'EST UNE
  end if;                                                    --| ERREUR DU SYSTEME, NO_TSK_GIVEN, ET T RESTE
  if T = CURRENT_TSK then raise NO_TSK_GIVEN; end if;
  TCB( T ) := ( EN_SERVICE => FALSE, NEXT => FREE_TSK, GLOBS => NULL_ADDRESS );
  FREE_TSK := T;
  T := NO_TSK;
end       DISPOSE_TSK;
          ----------------------------------------------------------------------------------------------------

                                                  -------
          function                                CUR_TSK                       return TSK is
begin
  return CURRENT_TSK;
end       CUR_TSK;
          ----------------------------------------------------------------------------------------------------

                                                  -----------
          procedure                               SET_CUR_TSK                   ( T :TSK ) is  --| LE JETON TOOLBOX : CUR_TSK EST CELUI QUI LE
begin                                                        --| DETIENT (APPELEE PAR JETON.PRENDRE). UNE TACHE
  if not EN_SERVICE( T ) then raise NO_TSK_GIVEN; end if;    --| NULLE OU RENDUE : NO_TSK_GIVEN, RIEN NE CHANGE
  CURRENT_TSK := T;
end       SET_CUR_TSK;
          ----------------------------------------------------------------------------------------------------

                                                  ----
          function                                GADR                          ( T :TSK )  --| LES GLOBALES DE T. POUR NO_TSK (AVANT GO),
                                                                                return ADDRESS is  --| CELLES DU SYSTEME. UNE TACHE RENDUE N'EN A
begin                                                        --| PLUS (ELLES SONT LIBEREES) : NO_TSK_GIVEN
  if T = NO_TSK then return SYSTEM_GLOBS'ADDRESS; end if;
  if not TCB( T ).EN_SERVICE then raise NO_TSK_GIVEN; end if;
  return TCB( T ).GLOBS;
end       GADR;
          ----------------------------------------------------------------------------------------------------

begin

  for T in TSK_IDX'FIRST .. TSK_IDX'LAST - 1 loop            --| LA LISTE LIBRE, LA PREMIERE FICHE EN TETE COMME
    TCB( T ).NEXT := T + 1;                                  --| AVANT LE LOT (LA TACHE DU BUREAU RESTE LA 1)
  end loop;
  FREE_TSK := TSK_IDX'FIRST;

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_NOYAU ) := NOYAU_TOC'ADDRESS;  --| PORTER L'ADRESSE DE TOC NOYAU DANS LA TABLE DES TOCS
  end if;

--============================================================================================================
end       IMPL;
```

## `src/api_bdy/kalinda-noyau.adb`

Les six corps de saut, sur le patron des autres paquetages. L'en-tête et la fin du fichier ne changent pas, sauf la taille de la table (`0..5`).

```ada
with DISPATCH;

separate( KALINDA )
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|                                     NOYAU
package body NOYAU is
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  subtype NOYAU_TOC is DISPATCH.TOC ( 0..5 );                --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE NOYAU


--|-------------------------------------------------------------------------------------------------
--|                 CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE NOYAU.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--  LOT 6T : SIX ROUTINES (LA GESTION DES TACHES A PRIORITES, DES ENTREES ET DES RENDEZ-VOUS EST RETIREE)

--|#################################################################################################
--|                 PROCEDURE GO                            (0)
procedure GO ( CODE, GLOBS :ADDRESS ) is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_GO ( CODE, GLOBS :ADDRESS );
  pragma INTERFACE ( ADA, JMP_GO ); for JMP_GO use at JMP_TBL( 0 );

begin JMP_GO ( CODE, GLOBS ); end GO;
pragma INLINE( GO );
--|#################################################################################################
--|                 FUNCTION DECLARE_TSK                              (1)
function DECLARE_TSK ( GLOBS :ADDRESS ) return TSK is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_DECLARE_TSK ( GLOBS :ADDRESS ) return TSK;
  pragma INTERFACE ( ADA, JMP_DECLARE_TSK ); for JMP_DECLARE_TSK use at JMP_TBL( 1 );

begin return JMP_DECLARE_TSK ( GLOBS ); end DECLARE_TSK;
pragma INLINE( DECLARE_TSK );
--|#################################################################################################
--|                 PROCEDURE DISPOSE_TSK                             (2)
procedure DISPOSE_TSK ( T :in out TSK ) is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_DISPOSE_TSK ( T :in out TSK );
  pragma INTERFACE ( ADA, JMP_DISPOSE_TSK ); for JMP_DISPOSE_TSK use at JMP_TBL( 2 );

begin JMP_DISPOSE_TSK ( T ); end DISPOSE_TSK;
pragma INLINE( DISPOSE_TSK );
--|#################################################################################################
--|                 FUNCTION CUR_TSK                        (3)
function CUR_TSK return TSK is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_CUR_TSK return TSK;
  pragma INTERFACE ( ADA, JMP_CUR_TSK ); for JMP_CUR_TSK use at JMP_TBL( 3 );

begin return JMP_CUR_TSK; end CUR_TSK;
pragma INLINE( CUR_TSK );
--|#################################################################################################
--|                 PROCEDURE SET_CUR_TSK                             (4)
procedure SET_CUR_TSK ( T :TSK ) is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_SET_CUR_TSK ( T :TSK );
  pragma INTERFACE ( ADA, JMP_SET_CUR_TSK ); for JMP_SET_CUR_TSK use at JMP_TBL( 4 );

begin JMP_SET_CUR_TSK ( T ); end SET_CUR_TSK;
pragma INLINE( SET_CUR_TSK );
--|#################################################################################################
--|                 FUNCTION GADR                           (5)
function GADR ( T :TSK ) return ADDRESS is

  JMP_TBL : NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_GADR ( T :TSK ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GADR ); for JMP_GADR use at JMP_TBL( 5 );

begin return JMP_GADR ( T ); end GADR;
pragma INLINE( GADR );





--|-------------------------------------------------------------------------------------------------
--|       IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;                               --| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end NOYAU;
```
