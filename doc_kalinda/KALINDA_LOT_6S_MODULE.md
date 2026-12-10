# KALINDA — Lot 6s : `kalinda-devices-impl.adb`

Suite de `KALINDA_LOT_6S.md` (6s.4). `src/impl_sys/kalinda-devices-impl.adb` tel qu'il est après le lot 6s, entier.

Pour lire dans l'ordre : les règles (le commentaire « LOT 6S ») ; les deux fiches neuves, `PILOTE_LIBRE` et `PERIPH_LIBRE` ; les trois contrôles communs, `EN_SERVICE` pour un pilote, `EN_SERVICE` pour un périphérique et `PILOTE_OUVERT`, par où passent toutes les routines ; `RETIRE`, le seul endroit où un pilote quitte la liste et où des fiches sont rendues (`CLOSE_DRIVER` et l'échec de `OPEN_DRIVER` l'appellent) ; puis les routines dans l'ordre de la table ; enfin l'élaboration, qui fait les deux listes libres.

```ada
with UNCHECKED_CONVERSION;

separate( KALINDA.DEVICES )
--============================================================================================================

                    package body                  IMPL                is

--============================================================================================================
--|       LOT 6S : LE MODULE EST RECRIT. IL TIENT DEUX TABLES COMMUNES A TOUT LE SYSTEME, LES PILOTES (16) ET LES
--|       PERIPHERIQUES (32), CHACUNE AVEC SA LISTE LIBRE. LES REGLES :
--|       - UNE FICHE DE PILOTE EST EN SERVICE QUAND SON INDICATEUR CHARGE EST VRAI, UNE FICHE DE PERIPHERIQUE QUAND
--|         ELLE A UN PILOTE ; UNE FICHE RENDUE EST REMISE A NEUF ;
--|       - AUCUNE ROUTINE NE LEVE D'EXCEPTION : UN PILOTE OU UN PERIPHERIQUE NUL, HORS TABLE OU RENDU NE FAIT RIEN ET
--|         REND UN RESULTAT NUL ; UNE TABLE PLEINE, UNE RESSOURCE ABSENTE RENDENT NO_DRIVER OU NO_PERIPHERAL ;
--|       - UNE ROUTINE DU PILOTE N'EST APPELEE QUE SI ELLE EXISTE (ADRESSE NON NULLE) ET, SAUF CELLE D'OUVERTURE, QUE
--|         SI LE PILOTE EST OUVERT (INDICATEUR OPEN, QUE SA ROUTINE D'OUVERTURE POSE ET QUE CELLE DE FERMETURE OTE) ;
--|       - LES LECTURES ET LES ECRITURES (INPUT, OUTPUT, DANS LE CORPS DE SAUT) PRENNENT LE CODE DU PILOTE PAR L'ENTREE
--|         INTERNE 15, QUI REND UNE POIGNEE NULLE SI LE PERIPHERIQUE N'A PAS DE PILOTE OUVERT.

  use SYSTEM, TYPES, MEMORY;

--|       PARCOURS DES PILOTES (ILS SONT CHAINES. UN PILOTE PEUT GERER PLUSIEURS PERIPHERIQUES)

  function  FIRST_DRIVER                                                                  return DRIVER;  --| (0)
  function  NEXT_DRIVER                 ( OF_DRIVER: DRIVER)                              return DRIVER;  --| (1)

--|       OUVERTURE/FERMETURE DES PILOTES

  procedure OPEN_DRIVER                 ( THE_DRIVER :out DRIVER; ID :SHORT );  --| (2)
  procedure CLOSE_DRIVER                ( THE_DRIVER :in out DRIVER);  --| (3)

--|       CONTROLE/ETAT SUR LES PILOTES

  procedure CONTROL_DRIVER              ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );  --| (4)
  procedure STATUS_DRIVER               ( P :PERIPHERAL; STAT :ADDRESS );  --| (5)
  function  GET_FLAGS                   ( OF_DRIVER :DRIVER )                             return DRVR_FLAGS;  --| (6)
  procedure SET_FLAGS                   ( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS );  --| (7)

--|       PARCOURS DES PERIPHERIQUES

  function  NEW_PERIPHERAL              ( FOR_DRIVER :DRIVER )                            return PERIPHERAL;  --| (8)
  function  FIRST_PERIPHERAL            ( OF_DRIVER :DRIVER )                             return PERIPHERAL;  --| (9)
  function  NEXT_PERIPHERAL             ( TO :PERIPHERAL )                                return PERIPHERAL;  --| (10)
  procedure SET_NAME                    ( P :PERIPHERAL; NAME :STRING );  --| (11)
  procedure GET_NAME                    ( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL );  --| (12)

  function  GET_SPECIFICS               ( OF_PERIPHERAL :PERIPHERAL )                     return ADDRESS;  --| (13)
  procedure SET_SPECIFICS               ( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS );  --| (14)

--|       ENTREE INTERNE (INPUT ET OUTPUT DU CORPS DE SAUT)

  function  GET_DRVR_CODE               ( OF_PERIPHERAL :PERIPHERAL )                     return DRVRS.HDL;  --| (15)

--|       LOT 6S : TOUS LES PILOTES DES RESSOURCES

  procedure OPEN_ALL_DRIVERS;                                --| (16)

  DEVICES_TOC                 :constant DISPATCH.TOC ( 0..16 ) := (  --| TABLE DE SAUT
                     0 => FIRST_DRIVER'ADDRESS,              1 => NEXT_DRIVER'ADDRESS,
                     2 => OPEN_DRIVER'ADDRESS,               3 => CLOSE_DRIVER'ADDRESS,
                     4 => CONTROL_DRIVER'ADDRESS,            5 => STATUS_DRIVER'ADDRESS,
                     6 => GET_FLAGS'ADDRESS,                 7 => SET_FLAGS'ADDRESS,
                     8 => NEW_PERIPHERAL'ADDRESS,            9 => FIRST_PERIPHERAL'ADDRESS,
                    10 => NEXT_PERIPHERAL'ADDRESS,          11 => SET_NAME'ADDRESS,
                    12 => GET_NAME'ADDRESS,                 13 => GET_SPECIFICS'ADDRESS,
                    14 => SET_SPECIFICS'ADDRESS,            15 => GET_DRVR_CODE'ADDRESS,
                    16 => OPEN_ALL_DRIVERS'ADDRESS
                    );

  PILOTE_LIBRE                : constant DRIVER_ENTRY       := ( RES_ID => -1, NEXT => NO_DRIVER, CODE => null,  --| UNE FICHE DE PILOTE REMISE A NEUF
                                                                 EST => ( others => FALSE ), CAN => ( others => FALSE ),
                                                                 PERIPHERALS => NO_PERIPHERAL );
  PERIPH_LIBRE                : constant PERIPH_REC         := ( CONTROLLER => NO_DRIVER, NEXT => NO_PERIPHERAL,  --| UNE FICHE DE PERIPHERIQUE REMISE A NEUF
                                                                 NAME => ( 0, ( others => ' ' ) ), SPECIFICS => NULL_ADDRESS );

  DRV                         : DRVR_TABLE;
  PER                         : PERIPH_TABLE;

  DRIVER_LIST                 : DRIVER            := NO_DRIVER;  --| LES PILOTES EN SERVICE, LE DERNIER OUVERT EN TETE
  FREE_DRIVER                 : DRIVER            := NO_DRIVER;  --| LES FICHES LIBRES (CHAINEES PAR NEXT)
  FREE_PERIPH                 : PERIPHERAL        := NO_PERIPHERAL;

--|       LES CONTROLES COMMUNS

                                                  ----------
          function                                EN_SERVICE                    ( D :DRIVER )
                                                                                return BOOLEAN is
begin
  return D in DRIVER_IDX and then DRV( D ).EST( CHARGE );    --| (UN NUMERO HORS TABLE N'EST PAS UN INDICE)
end       EN_SERVICE;
          ----------------------------------------------------------------------------------------------------

                                                  ----------
          function                                EN_SERVICE                    ( P :PERIPHERAL )
                                                                                return BOOLEAN is
begin
  return P in PERIPHERAL_IDX and then PER( P ).CONTROLLER /= NO_DRIVER;
end       EN_SERVICE;
          ----------------------------------------------------------------------------------------------------

                                                  -------------
          function                                PILOTE_OUVERT                 ( P :PERIPHERAL )  --| LE PILOTE D'UN PERIPHERIQUE, S'IL EST OUVERT
                                                                                return DRIVER is  --| (NO_DRIVER SINON)
begin
  if EN_SERVICE( P ) and then DRV( PER( P ).CONTROLLER ).EST( OPEN ) then
    return PER( P ).CONTROLLER;
  end if;
  return NO_DRIVER;
end       PILOTE_OUVERT;
          ----------------------------------------------------------------------------------------------------

                                                  ------
          procedure                               RETIRE                        ( D :DRIVER ) is  --| LE PILOTE SORT DE LA LISTE ; SES PERIPHERIQUES ET
                                                             --| SA FICHE SONT REMIS A NEUF ET RENDUS, SON CODE
  AVANT             : DRIVER            := NO_DRIVER;        --| DEVERROUILLE ET RELACHE
  X                 : DRIVER            := DRIVER_LIST;
  P, SUIVANT        : PERIPHERAL;
  H                 : MEMORY.HDL        := DRVRS.TO_HDL( DRV( D ).CODE );
begin
  while X /= NO_DRIVER and then X /= D loop
    AVANT := X;
    X := DRV( X ).NEXT;
  end loop;
  if X = D then
    if AVANT = NO_DRIVER then
      DRIVER_LIST := DRV( D ).NEXT;
    else
      DRV( AVANT ).NEXT := DRV( D ).NEXT;
    end if;
  end if;

  P := DRV( D ).PERIPHERALS;
  while P /= NO_PERIPHERAL loop
    SUIVANT := PER( P ).NEXT;
    PER( P ) := PERIPH_LIBRE;
    PER( P ).NEXT := FREE_PERIPH;
    FREE_PERIPH := P;
    P := SUIVANT;
  end loop;

  DRV( D ) := PILOTE_LIBRE;
  DRV( D ).NEXT := FREE_DRIVER;
  FREE_DRIVER := D;

  if H /= null then                                          --| EN DERNIER : LES TABLES SONT JUSTES QUOI QUE
    begin                                                    --| REPONDE RESOURCES
      HUNLOCK( H );
      RESOURCES.RELEASE_RESOURCE( H );
    exception
      when others => null;
    end;
  end if;
end       RETIRE;
          ----------------------------------------------------------------------------------------------------

--|       PARCOURS DES PILOTES

                                                  ------------
          function                                FIRST_DRIVER                  return DRIVER is
begin
  return DRIVER_LIST;

end       FIRST_DRIVER;
          ----------------------------------------------------------------------------------------------------

                                                  -----------
          function                                NEXT_DRIVER                   ( OF_DRIVER: DRIVER)
                                                                                return DRIVER is
begin
  if not EN_SERVICE( OF_DRIVER ) then return NO_DRIVER; end if;
  return DRV( OF_DRIVER ).NEXT;
end       NEXT_DRIVER;
          ----------------------------------------------------------------------------------------------------

--|       OUVERTURE/FERMETURE DES PILOTES

                                                  -----------
          procedure                               OPEN_DRIVER                   ( THE_DRIVER :out DRIVER;  --| LE PILOTE DE LA RESSOURCE 'DRVR' ID. DEJA DANS
                                                                                  ID :SHORT ) is  --| LA LISTE, IL EST RENDU TEL QUEL. SINON SON CODE
                                                             --| EST VERROUILLE, SA FICHE PRISE, ET SA ROUTINE
  function TO_DRVR_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, DRVRS.HDL );  --| D'OUVERTURE APPELEE SI ELLE EXISTE : C'EST ELLE
  D                 : DRIVER            := DRIVER_LIST;      --| QUI POSE L'INDICATEUR OPEN ET CREE LES
  H                 : MEMORY.HDL;                            --| PERIPHERIQUES. NO_DRIVER : TABLE PLEINE,
  OUVERT            : BOOLEAN           := TRUE;             --| RESSOURCE ABSENTE, OU EXCEPTION DE LA ROUTINE
begin                                                        --| D'OUVERTURE (TOUT EST ALORS RENDU)
  while D /= NO_DRIVER and then DRV( D ).RES_ID /= ID loop
    D := DRV( D ).NEXT;
  end loop;
  if D /= NO_DRIVER then
    THE_DRIVER := D;
    return;
  end if;

  THE_DRIVER := NO_DRIVER;
  if FREE_DRIVER = NO_DRIVER then return; end if;
  H := RESOURCES.GET_RESOURCE( ( 'D', 'R', 'V', 'R' ), ID );
  if H = null then return; end if;

  D := FREE_DRIVER;
  FREE_DRIVER := DRV( D ).NEXT;
  HLOCK( H );                                                --| LES ROUTINES SONT APPELEES PAR LEUR ADRESSE
  DRV( D ) := ( RES_ID      => ID,
                NEXT        => DRIVER_LIST,
                CODE        => TO_DRVR_HDL( H ),
                EST         => ( CHARGE => TRUE, OPEN .. ACTIF => FALSE ),
                CAN         => TO_DRVR_HDL( H ).all.all.E.CAN,
                PERIPHERALS => NO_PERIPHERAL );
  DRIVER_LIST := D;

  if DRV( D ).CODE.all.all.E.DO_OPEN /= NULL_ADDRESS then
    declare
      procedure OPEN_DRVR ( DRVR :DRIVER );
      pragma INTERFACE ( ADA, OPEN_DRVR );
      for OPEN_DRVR use at DRV( D ).CODE.all.all.E.DO_OPEN;
    begin
      OPEN_DRVR( D );
    exception
      when others => OUVERT := FALSE;
    end;
  end if;

  if OUVERT then
    THE_DRIVER := D;
  else
    RETIRE( D );
  end if;
end       OPEN_DRIVER;
          ----------------------------------------------------------------------------------------------------

                                                  ------------
          procedure                               CLOSE_DRIVER                  ( THE_DRIVER :in out DRIVER )  --| LA ROUTINE DE FERMETURE EST APPELEE SI LE PILOTE
is                                                           --| EST OUVERT ; PUIS IL SORT DE LA LISTE, SES
  D                 : constant DRIVER   := THE_DRIVER;       --| PERIPHERIQUES SONT RENDUS, SON CODE RELACHE. LA
begin                                                        --| VARIABLE REVIENT A NO_DRIVER. LES NUMEROS DE
  THE_DRIVER := NO_DRIVER;                                   --| SES PERIPHERIQUES NE DESIGNENT PLUS RIEN ;
  if not EN_SERVICE( D ) then return; end if;                --| DEVICES NE SAIT PAS SI UN VOLUME S'EN SERVAIT

  if DRV( D ).EST( OPEN ) and then DRV( D ).CODE.all.all.E.DO_CLOSE /= NULL_ADDRESS then
    declare
      procedure CLOSE_DRVR ( DRVR :DRIVER );
      pragma INTERFACE ( ADA, CLOSE_DRVR );
      for CLOSE_DRVR use at DRV( D ).CODE.all.all.E.DO_CLOSE;
    begin
      CLOSE_DRVR( D );
    exception
      when others => null;
    end;
  end if;
  RETIRE( D );
end       CLOSE_DRIVER;
          ----------------------------------------------------------------------------------------------------

--|       CONTROLE/ETAT SUR LES PILOTES

                                                  --------------
          procedure                               CONTROL_DRIVER                ( P :PERIPHERAL; CMD :LONG;  --| SANS PILOTE OUVERT, OU SI LE PILOTE N'A PAS DE
                                                                                  PARAM :ADDRESS ) is  --| ROUTINE DE CONTROLE : RIEN
  D                 : constant DRIVER   := PILOTE_OUVERT( P );
begin
  if D = NO_DRIVER or else DRV( D ).CODE.all.all.E.DO_CONTROL = NULL_ADDRESS then return; end if;
  declare
    procedure CONTROL_DRVR ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );
    pragma INTERFACE ( ADA, CONTROL_DRVR );
    for CONTROL_DRVR use at DRV( D ).CODE.all.all.E.DO_CONTROL;
  begin
    CONTROL_DRVR( P, CMD, PARAM );
  end;
end       CONTROL_DRIVER;
          ----------------------------------------------------------------------------------------------------

                                                  -------------
          procedure                               STATUS_DRIVER                 ( P :PERIPHERAL;  --| DE MEME : CE QUE DESIGNE STAT N'EST ALORS PAS
                                                                                  STAT :ADDRESS ) is  --| TOUCHE
  D                 : constant DRIVER   := PILOTE_OUVERT( P );
begin
  if D = NO_DRIVER or else DRV( D ).CODE.all.all.E.DO_STATUS = NULL_ADDRESS then return; end if;
  declare
    procedure STATUS_DRVR ( P :PERIPHERAL; STAT :ADDRESS );
    pragma INTERFACE ( ADA, STATUS_DRVR );
    for STATUS_DRVR use at DRV( D ).CODE.all.all.E.DO_STATUS;
  begin
    STATUS_DRVR( P, STAT );
  end;
end       STATUS_DRIVER;
          ----------------------------------------------------------------------------------------------------

                                                  ---------
          function                                GET_FLAGS                     ( OF_DRIVER :DRIVER )
                                                                                return DRVR_FLAGS is
begin
  if not EN_SERVICE( OF_DRIVER ) then return ( others => FALSE ); end if;
  return DRV( OF_DRIVER ).EST;
end       GET_FLAGS;
          ----------------------------------------------------------------------------------------------------

                                                  ---------
          procedure                               SET_FLAGS                     ( OF_DRIVER :DRIVER;  --| CHARGE DIT QUE LA FICHE EST EN SERVICE : IL
                                                                                  FLAGS :DRVR_FLAGS ) is  --| N'EST PAS CHANGE
begin
  if not EN_SERVICE( OF_DRIVER ) then return; end if;
  DRV( OF_DRIVER ).EST := FLAGS;
  DRV( OF_DRIVER ).EST( CHARGE ) := TRUE;
end       SET_FLAGS;
          ----------------------------------------------------------------------------------------------------

--|       PARCOURS DES PERIPHERIQUES

                                                  --------------
          function                                NEW_PERIPHERAL                ( FOR_DRIVER :DRIVER )  --| UNE FICHE NEUVE, EN TETE DES PERIPHERIQUES DU
                                                                                return PERIPHERAL is  --| PILOTE ; NO_PERIPHERAL : TABLE PLEINE, PILOTE NUL
  P                 : PERIPHERAL;
begin
  if not EN_SERVICE( FOR_DRIVER ) or else FREE_PERIPH = NO_PERIPHERAL then return NO_PERIPHERAL; end if;
  P := FREE_PERIPH;
  FREE_PERIPH := PER( P ).NEXT;
  PER( P ) := PERIPH_LIBRE;
  PER( P ).CONTROLLER := FOR_DRIVER;
  PER( P ).NEXT := DRV( FOR_DRIVER ).PERIPHERALS;
  DRV( FOR_DRIVER ).PERIPHERALS := P;
  return P;
end       NEW_PERIPHERAL;
          ----------------------------------------------------------------------------------------------------

                                                  ----------------
          function                                FIRST_PERIPHERAL              ( OF_DRIVER :DRIVER )  --| LE DERNIER PERIPHERIQUE CREE PAR LE PILOTE
                                                                                return PERIPHERAL is  --| (C'ETAIT TOUJOURS NO_PERIPHERAL)
begin
  if not EN_SERVICE( OF_DRIVER ) then return NO_PERIPHERAL; end if;
  return DRV( OF_DRIVER ).PERIPHERALS;
end       FIRST_PERIPHERAL;
          ----------------------------------------------------------------------------------------------------

                                                  ---------------
          function                                NEXT_PERIPHERAL               ( TO :PERIPHERAL )  --| LE SUIVANT DU MEME PILOTE
                                                                                return PERIPHERAL is
begin
  if not EN_SERVICE( TO ) then return NO_PERIPHERAL; end if;
  return PER( TO ).NEXT;
end       NEXT_PERIPHERAL;
          ----------------------------------------------------------------------------------------------------

                                                  --------
          procedure                               SET_NAME                      ( P :PERIPHERAL;  --| 31 CARACTERES AU PLUS, LE RESTE EST COUPE
                                                                                  NAME :STRING ) is
  L                 : NATURAL           := NAME'LENGTH;
begin
  if not EN_SERVICE( P ) then return; end if;
  if L > 31 then
    L := 31;
  end if;
  PER( P ).NAME.LEN := UBYTE( L );
  PER( P ).NAME.S( 1 .. L ) := NAME( NAME'FIRST .. NAME'FIRST + L - 1 );
end       SET_NAME;
          ----------------------------------------------------------------------------------------------------

                                                  --------
          procedure                               GET_NAME                      ( P :PERIPHERAL;  --| LE NOM AU DEBUT DE NAME (COUPE S'IL N'Y TIENT
                                                                                  NAME :in out STRING;  --| PAS), LE RESTE DE NAME N'EST PAS TOUCHE ; LEN :
                                                                                  LEN :out NATURAL ) is  --| LE NOMBRE DE CARACTERES RENDUS (0 SANS
  L                 : NATURAL;                               --| PERIPHERIQUE)
begin
  LEN := 0;
  if not EN_SERVICE( P ) then return; end if;
  L := NATURAL( PER( P ).NAME.LEN );
  if L > NAME'LENGTH then L := NAME'LENGTH; end if;
  NAME( NAME'FIRST .. NAME'FIRST + L - 1 ) := PER( P ).NAME.S( 1 .. L );
  LEN := L;
end       GET_NAME;
          ----------------------------------------------------------------------------------------------------

                                                  -------------
          function                                GET_SPECIFICS                 ( OF_PERIPHERAL :PERIPHERAL )
                                                                                return ADDRESS is
begin
  if not EN_SERVICE( OF_PERIPHERAL ) then return NULL_ADDRESS; end if;
  return PER( OF_PERIPHERAL ).SPECIFICS;
end       GET_SPECIFICS;
          ----------------------------------------------------------------------------------------------------

                                                  -------------
          procedure                               SET_SPECIFICS                 ( OF_PERIPHERAL :PERIPHERAL;
                                                                                  SPECIFICS :ADDRESS ) is
begin
  if not EN_SERVICE( OF_PERIPHERAL ) then return; end if;
  PER( OF_PERIPHERAL ).SPECIFICS := SPECIFICS;
end       SET_SPECIFICS;
          ----------------------------------------------------------------------------------------------------

--|       ENTREE INTERNE

                                                  -------------
          function                                GET_DRVR_CODE                 ( OF_PERIPHERAL :PERIPHERAL )  --| LE CODE DU PILOTE OUVERT DU PERIPHERIQUE, POUR
                                                                                return DRVRS.HDL is  --| INPUT ET OUTPUT ; NUL S'IL N'Y EN A PAS
  D                 : constant DRIVER   := PILOTE_OUVERT( OF_PERIPHERAL );
begin
  if D = NO_DRIVER then return null; end if;
  return DRV( D ).CODE;
end       GET_DRVR_CODE;
          ----------------------------------------------------------------------------------------------------

--|       TOUS LES PILOTES

                                                  ----------------
          procedure                               OPEN_ALL_DRIVERS              is  --| OUVRE CHAQUE RESSOURCE 'DRVR' QUE VOIT LE
                                                             --| PROGRAMME COURANT (CELLES DE LA "ROM" POUR LE
  T                 : constant RES_TYPE := ( 'D', 'R', 'V', 'R' );  --| BUREAU, QUI L'APPELLE A SON DEMARRAGE). UN
  NB                : constant SHORT    := RESOURCES.COUNT_RESOURCES( T );  --| PILOTE DEJA OUVERT LE RESTE : LA ROUTINE PEUT
  H                 : MEMORY.HDL;                            --| ETRE RAPPELEE
  ID                : SHORT;
  RTYP              : RES_TYPE;
  NOM               : STRING( 1 .. 32 );
  D                 : DRIVER;
begin
  for I in SHORT range 1 .. NB loop
    H := RESOURCES.GET_IND_RESOURCE( T, I );
    if H /= null then
      RESOURCES.GET_RES_INFO( H, ID, RTYP, NOM );
      OPEN_DRIVER( D, ID );
    end if;
  end loop;
end       OPEN_ALL_DRIVERS;
          ----------------------------------------------------------------------------------------------------

begin

  for D in DRIVER_IDX loop                                   --| LES DEUX LISTES LIBRES : LA DERNIERE FICHE EN
    DRV( D ) := PILOTE_LIBRE;                                --| TETE, COMME AVANT LE LOT (LES NUMEROS DONNES
    DRV( D ).NEXT := D - 1;                                  --| NE CHANGENT PAS)
  end loop;
  FREE_DRIVER := DRIVER_IDX'LAST;

  for P in PERIPHERAL_IDX loop
    PER( P ) := PERIPH_LIBRE;
    PER( P ).NEXT := P - 1;
  end loop;
  FREE_PERIPH := PERIPHERAL_IDX'LAST;

  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DEVICES ) := DEVICES_TOC'ADDRESS;  --| PORTER L'ADRESSE DE TOC DEVICES DANS LA TABLE DES TOCS DU SYSTEME

--|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;
```
