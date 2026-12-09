# KALINDA — Lot 6p : `kalinda-menus-impl.adb` (2/3)

Suite de `KALINDA_LOT_6P_MODULE_1.md` : les barres, puis les menus du système.

Pour lire dans l'ordre : `PLACE_TITRES` (la place de chaque titre, recalculée à chaque changement de la barre) ; `ACCORDE` (les menus du système du moment remis dans la barre) ; `BARRE_COURANTE` (celle du programme qui appelle) et `BARRE_AFFICHEE` (celle du programme au premier plan) ; `RANG` (la place d'un numéro dans une barre) ; `ALLUME` (le seul endroit où le menu allumé change, avec `RETIRE` et `CLEAR_MENU_BAR`) ; `TRACE_BARRE`. Les menus du système sont refaits par `DRAW_MENU_BAR` quand la liste des programmes ou celle des accessoires a changé.

```ada
--|       LES BARRES
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE PLACE_TITRES
procedure PLACE_TITRES ( B :MBAR ) is                        --| LE BORD GAUCHE DE CHAQUE TITRE ET LA DROITE DU
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| DERNIER. LES TITRES SONT MESURES D'ABORD, LA
  N         : constant MENU_ID   := B.all.all.E.LAST_MENU;   --| BARRE EST ECRITE ENSUITE
  LARGEURS  : array ( MENU_NUMBER ) of SHORT;
  G         : SHORT              := START_OFFSET;
begin
  SET_PORT( MENUS_PORT );
  for R in 1 .. N loop
    LARGEURS( R ) := STRING_WIDTH( TEXTE( B.all.all.T( R ).MNU, 0 ) ) + 2 * MENU_INTERVAL;
  end loop;
  SET_PORT( SAVE_PORT );
  for R in 1 .. N loop
    B.all.all.T( R ).MENU_LEFT := G;
    G := G + LARGEURS( R );
  end loop;
  B.all.all.E.RIGHT_LAST_MENU := G;
end PLACE_TITRES;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE ACCORDE
procedure ACCORDE ( B :MBAR ) is                             --| LES MENUS DU SYSTEME DU MOMENT DANS LA BARRE :
begin                                                        --| ELLE POUVAIT GARDER LA POIGNEE D'UN MENU REFAIT
  B.all.all.T( 1 ).MNU := MENU_PROGS;                        --| DEPUIS, DONC DETRUIT
  B.all.all.T( 2 ).MNU := MENU_SYSTEM;
  if B.all.all.E.PROG_MENU_VERSION /= VERSION_SYSTEME then
    B.all.all.E.PROG_MENU_VERSION := VERSION_SYSTEME;
    PLACE_TITRES( B );
  end if;
end ACCORDE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_MINIMALE
function BARRE_MINIMALE return MBAR is                       --| UNE BARRE NEUVE, AVEC LES DEUX MENUS DU SYSTEME
  B : constant MBAR := MBAR( MBARS.NEW_HANDLE( NATURAL( MAX_MENUS ) ) );
begin
  B.all.all := ( PREMIER => 1,
                 DERNIER => MAX_MENUS,
                 E       => ( LAST_MENU         => NB_SYSTEME,
                              RIGHT_LAST_MENU   => START_OFFSET,
                              PROG_MENU_VERSION => VERSION_SYSTEME,
                              HILITED           => 0 ),
                 NEXT    => null,
                 T       => ( others => ( MENU_LEFT => 0, MNU => null ) ) );
  B.all.all.T( 1 ).MNU := MENU_PROGS;
  B.all.all.T( 2 ).MNU := MENU_SYSTEM;
  PLACE_TITRES( B );
  return B;
end BARRE_MINIMALE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_COURANTE
function BARRE_COURANTE return MBAR is                       --| LA BARRE DE LA TACHE COURANTE, CREEE MINIMALE A
  A : constant ADDRESS := GADR( CUR_TSK );                   --| SA PREMIERE DEMANDE (DANS SA ZONE), ET ACCORDEE
  B : MBAR;
begin
  if A = NULL_ADDRESS then
    B := BARRE_INITIALE;
  else
    if GLOBALES.GLOBS( A ).all.BARRE = NO_MBAR then
      B := BARRE_MINIMALE;
      GLOBALES.GLOBS( A ).all.BARRE := B;
    end if;
    B := GLOBALES.GLOBS( A ).all.BARRE;
  end if;
  ACCORDE( B );
  return B;
end BARRE_COURANTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_AFFICHEE
function BARRE_AFFICHEE return MBAR is                       --| CELLE DU PROGRAMME AU PREMIER PLAN, SINON
  T : constant TSK := GLOBALES.INTERACTIVE_TSK;              --| CELLE DE L'APPELANT
  B : MBAR;
begin
  if T /= NO_TSK and then GADR( T ) /= NULL_ADDRESS and then GLOBALES.GLOBS( GADR( T ) ).all.BARRE /= NO_MBAR then
    B := GLOBALES.GLOBS( GADR( T ) ).all.BARRE;
    ACCORDE( B );
    return B;
  end if;
  return BARRE_COURANTE;
end BARRE_AFFICHEE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION RANG
function RANG ( B :MBAR; ID :MENU_ID ) return MENU_ID is     --| LA PLACE DANS LA BARRE DU MENU DE CE NUMERO
begin                                                        --| (0 : IL N'Y EST PAS)
  for R in 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU.all.all.E.ID = ID then return R; end if;
  end loop;
  return 0;
end RANG;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CADRE_TITRE
function CADRE_TITRE ( B :MBAR; R :MENU_ID ) return RECT is  --| LE RECTANGLE DU TITRE DE RANG R
  D : SHORT := B.all.all.E.RIGHT_LAST_MENU;
begin
  if R < B.all.all.E.LAST_MENU then D := B.all.all.T( R + 1 ).MENU_LEFT; end if;
  return ( ( V => 1, H => B.all.all.T( R ).MENU_LEFT ), ( V => MENU_BAR_HEIGHT - 1, H => D ) );
end CADRE_TITRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE INVERSE_TITRE
procedure INVERSE_TITRE ( B :MBAR; R :MENU_ID ) is           --| A L'ECRAN, SI CETTE BARRE EST CELLE QU'IL
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| MONTRE
begin
  if R = 0 or else B /= BARRE_AFFICHEE then return; end if;
  SET_PORT( MENUS_PORT );
  INVERT_RECT( CADRE_TITRE( B, R ) );
  SET_PORT( SAVE_PORT );
end INVERSE_TITRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE ALLUME
procedure ALLUME ( B :MBAR; ID :MENU_ID ) is                 --| LE MENU ALLUME DE LA BARRE DEVIENT CELUI DE CE
  ANCIEN  : constant MENU_ID := B.all.all.E.HILITED;         --| NUMERO ; AUCUN SI LE NUMERO N'EST PAS DANS LA
  NOUVEAU : MENU_ID          := ID;                          --| BARRE. L'ANCIEN TITRE EST ETEINT, LE NOUVEAU
begin                                                        --| ALLUME
  if RANG( B, ID ) = 0 then NOUVEAU := 0; end if;
  if NOUVEAU = ANCIEN then return; end if;
  INVERSE_TITRE( B, RANG( B, ANCIEN ) );
  INVERSE_TITRE( B, RANG( B, NOUVEAU ) );
  B.all.all.E.HILITED := NOUVEAU;
end ALLUME;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE RETIRE
procedure RETIRE ( B :MBAR; R :MENU_ID ) is                  --| LE MENU DE RANG R QUITTE LA BARRE ; S'IL ETAIT
begin                                                        --| ALLUME, PLUS AUCUN NE L'EST (L'ECRAN N'EST PAS
  if B.all.all.E.HILITED = B.all.all.T( R ).MNU.all.all.E.ID then B.all.all.E.HILITED := 0; end if;  --| TOUCHE : C'EST DRAW_MENU_BAR QUI TRACE)
  for I in R .. B.all.all.E.LAST_MENU - 1 loop
    B.all.all.T( I ).MNU := B.all.all.T( I + 1 ).MNU;
  end loop;
  B.all.all.E.LAST_MENU := B.all.all.E.LAST_MENU - 1;
  PLACE_TITRES( B );
end RETIRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BARRE
procedure TRACE_BARRE ( B :MBAR ) is                         --| LA BARRE, A L'ECRAN : LES TITRES, CELUI D'UN
  SAVE_PORT : constant GRAF_PORT := GET_PORT;                --| MENU INACTIF GRISE, CELUI DU MENU ALLUME
  MENU_RECT : RECT               := MENUS_PORT.all.all.O.PORT_RECT;  --| INVERSE
  N         : constant MENU_ID   := B.all.all.E.LAST_MENU;
begin
  MENU_RECT.BOT_RIGHT.V := MENU_BAR_HEIGHT - 1;
  SET_PORT( MENUS_PORT );
  PEN_NORMAL;
  FILL_RECT( MENU_RECT, PAT_WHITE );
  MOVE_TO( ( V => MENU_BAR_HEIGHT - 1, H => 0 ) );
  LINE_TO( MENU_RECT.BOT_RIGHT - ( V => 0, H => 1 ) );
  for R in 1 .. N loop
    declare
      S : constant STRING := TEXTE( B.all.all.T( R ).MNU, 0 );
    begin
      MOVE_TO( ( V => MENU_BAR_HEIGHT - 6, H => B.all.all.T( R ).MENU_LEFT + MENU_INTERVAL ) );
      DRAW_STRING( S );
    end;
    if not B.all.all.T( R ).MNU.all.all.E.ENABLED( 0 ) then
      PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );
      PAINT_RECT( CADRE_TITRE( B, R ) );
      PEN_NORMAL;
    end if;
  end loop;
  if RANG( B, B.all.all.E.HILITED ) /= 0 then
    INVERT_RECT( CADRE_TITRE( B, RANG( B, B.all.all.E.HILITED ) ) );
  end if;
  SET_PORT( SAVE_PORT );
end TRACE_BARRE;


--|---------------------------------------------------------------------------------------------------------------------
--|       LES MENUS DU SYSTEME
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE RECONSTRUIT_MENU_PROGS
procedure RECONSTRUIT_MENU_PROGS is                          --| LOT 5A. LE TITRE EST LE NOM, ENTRE GUILLEMETS,
  ANCIEN : MENS.HDL             := MENS.HDL( MENU_PROGS );   --| DU PROGRAMME AU PREMIER PLAN ; LES LIGNES SONT
  T      : NOYAU.TSK            := GLOBALES.INTERACTABLES;   --| LES AUTRES, DU PLUS RECEMMENT QUITTE AU PLUS
  Z      : constant MEMORY.ZONE := MEMORY.GET_ZONE;          --| ANCIEN. LE MENU VIT EN ZONE SYSTEME. LOT 6P :
                                                             --| UN NOM EST PRIS TEL QUEL (UN / Y DEVENAIT UN
  function NOM_DE ( P :NOYAU.TSK ) return STRING is          --| EQUIVALENT CLAVIER)
  begin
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
  MENU_PROGS := CREE_MENU( ID_PROGS, '"' & NOM_DE( GLOBALES.INTERACTIVE_TSK ) & '"' );
  while T /= NOYAU.NO_TSK loop
    AJOUTE_LIGNES( MENU_PROGS, NOM_DE( T ), TEL_QUEL => TRUE );
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  MEMORY.SET_ZONE( Z );
  if MENS."/="( ANCIEN, null ) then MENS.DISPOS_HANDLE( ANCIEN ); end if;
  VERSION_SYSTEME := VERSION_SYSTEME + 1;
exception
  when others =>
    MEMORY.SET_ZONE( Z );
    raise;
end RECONSTRUIT_MENU_PROGS;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE RECONSTRUIT_MENU_PLUME
procedure RECONSTRUIT_MENU_PLUME is                          --| LOT 5C. "Au sujet de KALINDA..." PUIS, S'IL Y
  ANCIEN : MENS.HDL             := MENS.HDL( MENU_SYSTEM );  --| EN A, UN TRAIT ET LES ACCESSOIRES DE BUREAU,
  Z      : constant MEMORY.ZONE := MEMORY.GET_ZONE;          --| LEURS NOMS PRIS TELS QUELS (LOT 6P). UN NOM
  L      : NATURAL;                                          --| VIDE GARDE SA LIGNE, POUR LA NUMEROTATION
begin
  MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
  MENU_SYSTEM := CREE_MENU( ID_PLUME, "" & PLUME );
  AJOUTE_LIGNES( MENU_SYSTEM, SYSTEM_MENU_STR, TEL_QUEL => TRUE );
  if GLOBALES.NB_ACCESSOIRES > 0 then
    AJOUTE_LIGNES( MENU_SYSTEM, "#", TEL_QUEL => TRUE );
    for I in 1 .. GLOBALES.NB_ACCESSOIRES loop
      L := NATURAL( GLOBALES.ACCESSOIRES( I ).LEN );
      if L > 0 and then GLOBALES.ACCESSOIRES( I ).S( 1 ) /= '#' then
        AJOUTE_LIGNES( MENU_SYSTEM, GLOBALES.ACCESSOIRES( I ).S( 1 .. L ), TEL_QUEL => TRUE );
      else
        AJOUTE_LIGNES( MENU_SYSTEM, "?", TEL_QUEL => TRUE );
        MENU_SYSTEM.all.all.E.ENABLED( NOMBRE( MENU_SYSTEM ) ) := FALSE;
      end if;
    end loop;
  end if;
  MEMORY.SET_ZONE( Z );
  if MENS."/="( ANCIEN, null ) then MENS.DISPOS_HANDLE( ANCIEN ); end if;
  VERSION_SYSTEME := VERSION_SYSTEME + 1;
exception
  when others =>
    MEMORY.SET_ZONE( Z );
    raise;
end RECONSTRUIT_MENU_PLUME;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE AU_SUJET_DE_KALINDA
procedure AU_SUJET_DE_KALINDA is                             --| LOT 5C. UNE NOTE, DANS LE PROGRAMME QUI A
  OUVERTS : NATURAL := 0;                                    --| CHOISI LA LIGNE : LES PROGRAMMES OUVERTS, LA
  INUTILE : DIALOGS.ITEM_ID;                                 --| MEMOIRE LIBRE DE LA ZONE ORIGINE

  function IMAGE ( N :NATURAL ) return STRING is
    I : constant STRING := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;

begin
  for I in GLOBALES.PROGRAMMES'RANGE loop
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
      OUVERTS := OUVERTS + 1;
    end if;
  end loop;
  DIALOGS.PARAM_TEXT( "KALINDA, syst" & E_GRAVE & "me " & E_AIGU & "crit en Ada 83 " & A_GRAVE & " la mani" & E_GRAVE & "re du Macintosh Plus. "
                      & "Applications ouvertes : " & IMAGE( OUVERTS ) & ". M" & E_AIGU & "moire libre : "
                      & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM( MEMORY.ORIG_ZONE ), 1024 ) ) ) & " Ko." );
  INUTILE := DIALOGS.NOTE_ALERT( -1 );
end AU_SUJET_DE_KALINDA;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE CHOISIT_AU_MENU_PROGS
procedure CHOISIT_AU_MENU_PROGS ( NUMERO :LINE_ID ) is       --| LE PROGRAMME CHOISI, LE NUMERO-IEME DE LA
  T : NOYAU.TSK := GLOBALES.INTERACTABLES;                   --| CHAINE INTERACTABLES, PASSE AU PREMIER PLAN
begin                                                        --| (LOT 5A)
  for I in 2 .. NUMERO loop
    exit when T = NOYAU.NO_TSK;
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  if T /= NOYAU.NO_TSK then
    SEGMENT_LOADER.SET_FRONT_PROGRAM( T );
  end if;
end CHOISIT_AU_MENU_PROGS;
```
