# KALINDA — Lot 6s : revue de `DEVICES`

Base : ton arbre après le lot 6r (dans le dépôt de la session, la branche `lot6r`, `80f69e2` ; `origin/main` était encore à `2a032e6` quand le lot a été fait). Patch : `KALINDA_LOT_6S.patch` (`git diff -M --binary lot6r lot6s`, à appliquer après `KALINDA_LOT_6R.patch`), 17 fichiers, en deux commits (le banc, puis le lot) ; le second seul : 13 fichiers (+516 / −330 lignes).

Ce document : ce que la revue a trouvé (6s.1), les règles (6s.2), l'interface (6s.3), les blocs (6s.4). Le module entier est dans `KALINDA_LOT_6S_MODULE.md` ; le banc, les mutations, l'avant et l'après, la régression et les points à valider dans `KALINDA_LOT_6S_BANC.md`. La lecture préalable et tes décisions sont dans `KALINDA_LOT_6S_PREPARATION.md`.

## Tes décisions

1. Les refus : des résultats nuls, sans exception ; les quatre noms de la spécification deviennent des constantes.
2. Une routine absente d'un pilote n'est pas appelée ; les propriétés `CAN` de la « ROM » disent les routines présentes.
3. Une lecture ou une écriture impossible lève `IO_EXCEPTIONS.DEVICE_ERROR`.
4. `CLOSE_DRIVER` remet à neuf les fiches rendues ; il ne regarde pas si un volume se sert du pilote.
5. Le périmètre : `DEVICES` seul, et l'accord des profils et des commentaires de lecture et d'écriture.
6. Une routine d'ouverture de tous les pilotes.
7. `IN_RAM` et `ACTIF` gardés.
8. L'icône de « Remplacer ? » corrigée.

**Sur le point 6, l'élaboration de `DEVICES` ne peut pas ouvrir les pilotes** comme tu le suggérais, pour deux raisons que le code impose :
- le corps de `DEVICES` est élaboré avant ceux de `RESOURCES` et de `DRAW` (l'ordre des `separate` de `kalinda.adb` : `NOYAU`, `DEVICES`, `FILES`, `RESOURCES`, `DRAW`…). À ce moment leurs tables de sauts ne sont pas posées : `GET_RESOURCE` partirait à une adresse nulle ;
- l'ouverture de la souris appelle `DRAW.INIT_CURSOR`, et celle de tout pilote verrouille une poignée : il faut une tâche courante et ses globales, que `NOYAU.GO` ne donne qu'au démarrage du Bureau.

La routine `OPEN_ALL_DRIVERS` est donc dans `DEVICES`, et le Bureau l'appelle une fois, à l'endroit où il avait sa boucle. Elle peut être rappelée sans dommage. Si tu veux qu'elle soit appelée par le système plutôt que par le Bureau, le bon endroit serait `NOYAU.GO`, juste avant de lancer le programme : c'est une question pour la revue de `NOYAU`.

## Méthode

Celle des lots précédents : un banc sans Bureau, `scripts/essai_pilotes.sh`, qui pose vingt pilotes d'essai dans un fichier de ressources et tient un modèle des deux tables ; le même banc joué sur la base donne l'avant. Joué sur le lot 6r, il échoue dans **les six scènes** (195 échecs pour une graine), et quatre d'entre elles ne finissent pas. Puis la correction, les mutations (58, dont 57 vues), les bancs voisins et la régression complète.

## 6s.1 Ce que la revue a trouvé

Treize défauts à la lecture (`KALINDA_LOT_6S_PREPARATION.md`, § 3), que le banc confirme tous sauf le dernier, hors du module :

1. **Aucun refus n'était signalé** : les quatre « exceptions » étaient des variables sans valeur, tous les `raise` en commentaire, et chaque routine continuait après son contrôle.
2. **`CLOSE_DRIVER` cassait les listes** quand le pilote fermé n'était pas le dernier ouvert : sa fiche gardait son chaînage dans la liste des pilotes en service et devenait la tête de la liste libre. Au banc, la deuxième ouverture qui suit rend la liste circulaire (« 40 pilotes dans la liste », le parcours du banc s'arrêtant à 40), puis `OPEN_DRIVER` ne revient plus.
3. `CLOSE_DRIVER` d'un pilote nul ou déjà fermé : `CONSTRAINT_ERROR`.
4. `CLOSE_DRIVER` laissait les fiches des périphériques rendus telles quelles : un numéro périmé gardait son nom, ses données et son pilote.
5. `OPEN_DRIVER` d'une ressource absente : `CONSTRAINT_ERROR`, après avoir pris une fiche ; table pleine : le paramètre `out` n'était pas affecté ; une routine d'ouverture qui lève une exception laissait le pilote dans la liste, avec ses périphériques.
6. **`FIRST_PERIPHERAL` rendait toujours `NO_PERIPHERAL`.**
7. `NEW_PERIPHERAL` table pleine : `CONSTRAINT_ERROR` ; la fiche reprise gardait les données de l'ancienne.
8. **Une routine absente d'un pilote était appelée à l'adresse nulle** : `CONTROL_DRIVER` sur la souris, `INPUT` sur le clavier arrêtent le système (au banc, les scènes 3 et 6 ne finissent pas).
9. Un pilote ou un périphérique nul donné à presque toute routine : `CONSTRAINT_ERROR` (dix routines au banc, et les quatre appels par un périphérique nul).
10. Un pilote fermé restait appelable.
11. Le profil de lecture et d'écriture différait entre le corps de saut (`LONG`, « en octets ») et le pilote (`POSITIVE`, « `POS` en blocs »).
12. `SET_FLAGS` laissait effacer `CHARGE`.
13. Dans le pilote de disquette de l'hôte (hors du lot) : `FLOPPY_STATUS` vide, `STATUS_ERROR` pour un lecteur vide, `CMD_FORMAT` sans effet.

Aucun n'avait de symptôme : personne n'appelle `CLOSE_DRIVER` ni les parcours, et les appelants ne donnent que des arguments valides.

## 6s.2 Les règles depuis le lot 6s

- **Une fiche de pilote est en service quand son indicateur `CHARGE` est vrai**, une fiche de périphérique quand elle a un pilote. Une fiche rendue est remise à neuf (`PILOTE_LIBRE`, `PERIPH_LIBRE`) : un numéro périmé ne désigne plus rien. `CHARGE` appartient à `DEVICES` : `SET_FLAGS` ne le change pas.
- **Aucune routine ne lève d'exception.** Un pilote ou un périphérique nul, hors table ou rendu ne fait rien et donne `NO_DRIVER`, `NO_PERIPHERAL`, `NULL_ADDRESS`, des indicateurs faux, une longueur 0. Tous les contrôles passent par `EN_SERVICE` (deux fonctions) et `PILOTE_OUVERT`.
- **`OPEN_DRIVER`** rend un pilote déjà dans la liste tel quel. Sinon il prend la ressource, puis une fiche, verrouille le code et appelle la routine d'ouverture si elle existe. C'est elle qui pose `OPEN` (comme avant le lot) et crée les périphériques. Il rend `NO_DRIVER` si la table est pleine, si la ressource manque, ou si la routine d'ouverture lève une exception : dans ce dernier cas tout ce qu'elle a créé est rendu.
- **`CLOSE_DRIVER`** appelle la routine de fermeture si le pilote est ouvert, puis `RETIRE` : le pilote sort de la liste, ses périphériques et sa fiche sont remis à neuf et rendus, son code est déverrouillé et relâché. La variable revient à `NO_DRIVER`. Une exception de la routine de fermeture n'empêche pas la fermeture.
- **Une routine du pilote n'est appelée que si elle existe et, sauf celle d'ouverture, que si le pilote est ouvert.** `CONTROL_DRIVER` et `STATUS_DRIVER` ne font rien sinon (ce que désigne `STAT` n'est pas touché).
- **`INPUT` et `OUTPUT`** lèvent `IO_EXCEPTIONS.DEVICE_ERROR` si le périphérique n'a pas de pilote ouvert ou si ce pilote n'a pas la routine. `POS` est un numéro de bloc à partir de 1 ; le pilote reçoit la taille du bloc en octets. Une exception du pilote sort telle quelle.
- **Les parcours** : `FIRST_DRIVER` rend le dernier pilote ouvert, `FIRST_PERIPHERAL` le dernier périphérique créé par le pilote, `NEXT_PERIPHERAL` le suivant du même pilote.
- **Les numéros donnés ne changent pas** : les listes libres sont dans le même ordre qu'avant le lot (la dernière fiche de chaque table est donnée la première).

## 6s.3 L'interface

- **`DEVICES.OPEN_ALL_DRIVERS`** (entrée 16) : ouvre toutes les ressources `'DRVR'` que voit le programme courant. Le Bureau l'appelle à son démarrage.
- **`DIALOGS.SET_DIALOG_ICON( THE_DIALOG, THE_ICON )`** (entrée 33) : donne une icône à un dialogue. Elle est notée dans la fiche, comme celle d'une alerte depuis le lot 6q, et tracée avec le dialogue à chaque fois, de (20, 10) à (52, 42). Si le dialogue est déjà à l'écran, la place de l'icône est marquée à retracer. L'icône n'est pas rendue avec le dialogue.
- Les quatre noms `TOO_MANY_DRIVERS`, `TOO_MANY_PERIPHERALS`, `NO_SUCH_DRIVER`, `NOT_OPEN` sont des constantes (−29, −26, −21, −28). Aucune routine ne les rend : voir 6s.8.
- Les profils des autres routines ne changent pas. **Les applications sont à reconstruire** (deux tables de sauts grandissent, et `INPUT` et `OUTPUT` sont dans le corps de saut) ; celles qui n'appellent ni l'une ni l'autre des deux entrées nouvelles marchent sans cela.
- **Les sept dialogues qui traçaient leur icône eux-mêmes** après `DRAW_DIALOG` la donnent maintenant au dialogue : quatre dans le Bureau (l'erreur système, la demande de confirmation de `finder_code.adb`, « Remplacer les éléments », « Initialiser »), deux dans `DISK_INIT`, un dans Standard File (« Remplacer ? »). L'icône est à la même place ; elle revient après une mise à jour.

## 6s.4 Les blocs

### `src/impl_sys/kalinda-devices-impl.adb`

Le fichier entier est donné dans `KALINDA_LOT_6S_MODULE.md`. Il remplace celui du lot 6r (335 lignes, 441 maintenant).

### `src/api/kalinda.ads`

Le paquetage `DEVICES`, de `type DRVR_FLAG` aux quatre codes (les règles en tête, un commentaire par routine, `OPEN_ALL_DRIVERS`, les constantes) :

`src/api/kalinda.ads`, lignes 138–169 du lot 6r (32 lignes, voir le patch). **Ancre :** `type DRVR_FLAG is ( CHARGE, OPEN, IN_RAM, ACTIF );`

Bloc à insérer à la place :
```ada
                    --  LOT 6S. LES REGLES DU PAQUETAGE :
                    --  - AUCUNE ROUTINE NE LEVE D'EXCEPTION, SAUF INPUT ET OUTPUT (IO_EXCEPTIONS.DEVICE_ERROR) : UN PILOTE OU UN
                    --    PERIPHERIQUE NUL, OU QUI A ETE RENDU, NE FAIT RIEN ET DONNE UN RESULTAT NUL ;
                    --  - UNE ROUTINE QU'UN PILOTE N'A PAS (ADRESSE NULLE DANS SON EN-TETE) N'EST PAS APPELEE ; SAUF CELLE
                    --    D'OUVERTURE, AUCUNE N'EST APPELEE TANT QUE LE PILOTE N'EST PAS OUVERT.

  type DRVR_FLAG                        is ( CHARGE, OPEN, IN_RAM, ACTIF );  --| CARACTERES DU DRIVER. CHARGE : LA FICHE EST EN
                                                             --| SERVICE (TENU PAR DEVICES) ; OPEN : POSE PAR LA
                                                             --| ROUTINE D'OUVERTURE DU PILOTE, OTE PAR CELLE DE
                                                             --| FERMETURE ; IN_RAM, ACTIF : SANS EMPLOI
  type DRVR_FLAGS                       is array ( DRVR_FLAG ) of BOOLEAN;  --| MASQUE DES CARACTERES D'UN DRIVER

                    --  PARCOURS DES PILOTES (ILS SONT CHAINES. UN PILOTE PEUT GERER PLUSIEURS PERIPHERIQUES)

  function  FIRST_DRIVER                                                                            return DRIVER;  --| LE DERNIER OUVERT ; NO_DRIVER S'IL N'Y EN A PAS
  function  NEXT_DRIVER                 ( OF_DRIVER: DRIVER)                                        return DRIVER;  --| NO_DRIVER APRES LE DERNIER

                    --  OUVERTURE/FERMETURE DES PILOTES

  procedure OPEN_DRIVER                 ( THE_DRIVER :out DRIVER; ID :SHORT );  --| LE PILOTE DE LA RESSOURCE 'DRVR' ID ; DEJA OUVERT,
                                                             --| IL EST RENDU TEL QUEL. NO_DRIVER : RESSOURCE
                                                             --| ABSENTE, TABLE PLEINE (16 PILOTES), OU ROUTINE
                                                             --| D'OUVERTURE QUI LEVE UNE EXCEPTION
  procedure CLOSE_DRIVER                ( THE_DRIVER :in out DRIVER);  --| SES PERIPHERIQUES SONT RENDUS (LEURS NUMEROS NE
                                                             --| DESIGNENT PLUS RIEN), LA VARIABLE REVIENT A
                                                             --| NO_DRIVER. DEVICES NE SAIT PAS SI UN VOLUME MONTE
                                                             --| SE SERT DU PILOTE : A L'APPELANT D'Y VEILLER
  procedure OPEN_ALL_DRIVERS;                                --| LOT 6S : OUVRE TOUS LES PILOTES DES RESSOURCES
                                                             --| 'DRVR' (LE BUREAU L'APPELLE A SON DEMARRAGE) ;
                                                             --| CEUX QUI SONT OUVERTS LE RESTENT

                    --  CONTROLE/ETAT SUR LES PILOTES

  procedure CONTROL_DRIVER              ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );  --| RIEN SI LE PILOTE N'A PAS DE ROUTINE DE CONTROLE
  procedure STATUS_DRIVER               ( P :PERIPHERAL; STAT :ADDRESS );  --| DE MEME : CE QUE DESIGNE STAT N'EST PAS TOUCHE
  function  GET_FLAGS                   ( OF_DRIVER :DRIVER )                                       return DRVR_FLAGS;
  procedure SET_FLAGS                   ( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS );  --| CHARGE N'EST PAS CHANGE

                    --  PARCOURS DES PERIPHERIQUES

  function  NEW_PERIPHERAL              ( FOR_DRIVER :DRIVER )                                      return PERIPHERAL;  --| NO_PERIPHERAL : TABLE PLEINE (32 PERIPHERIQUES)
  function  FIRST_PERIPHERAL            ( OF_DRIVER :DRIVER )                                       return PERIPHERAL;  --| LE DERNIER CREE PAR CE PILOTE
  function  NEXT_PERIPHERAL             ( TO :PERIPHERAL )                                          return PERIPHERAL;  --| LE SUIVANT DU MEME PILOTE
  procedure SET_NAME                    ( P :PERIPHERAL; NAME :STRING);  --| 31 CARACTERES AU PLUS, LE RESTE EST COUPE
  procedure GET_NAME                    ( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL );  --| LE NOM AU DEBUT DE NAME, LEN CARACTERES
  function  GET_SPECIFICS               ( OF_PERIPHERAL :PERIPHERAL )                               return ADDRESS;  --| NULL_ADDRESS POUR UN PERIPHERIQUE NEUF
  procedure SET_SPECIFICS               ( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS );

                    --  LECTURE/ECRITURE AUX PERIPHERIQUES : POS EST UN NUMERO DE BLOC DU PERIPHERIQUE, A PARTIR DE 1 ; LE PILOTE
                    --  RECOIT LA TAILLE DE BLOC EN OCTETS. IO_EXCEPTIONS.DEVICE_ERROR SI LE PERIPHERIQUE N'A PAS DE PILOTE OUVERT
                    --  OU SI CE PILOTE N'A PAS LA ROUTINE ; UNE EXCEPTION DU PILOTE SORT TELLE QUELLE
```


Les deux génériques `INPUT` et `OUTPUT` qui suivent ne changent pas. Puis la ligne des quatre codes :

`src/api/kalinda.ads`, lignes 179–180 du lot 6r. **Ancre :** `TOO_MANY_DRIVERS, TOO_MANY_PERIPHERALS, NO_SUCH_DRIVER, NOT_OPEN :EXCEPTION_CODE;`

Bloc à remplacer :
```ada

  TOO_MANY_DRIVERS, TOO_MANY_PERIPHERALS, NO_SUCH_DRIVER, NOT_OPEN :EXCEPTION_CODE;
```
Bloc à insérer :
```ada
  TOO_MANY_DRIVERS                      : constant EXCEPTION_CODE               := -29;  --| unitTblFullErr. LOT 6S : CES QUATRE NOMS ETAIENT
  TOO_MANY_PERIPHERALS                  : constant EXCEPTION_CODE               := -26;  --| dInstErr       DES VARIABLES SANS VALEUR ; CE SONT
  NO_SUCH_DRIVER                        : constant EXCEPTION_CODE               := -21;  --| badUnitErr     LES CODES D'INSIDE MACINTOSH, GARDES
  NOT_OPEN                              : constant EXCEPTION_CODE               := -28;  --| notOpenErr     POUR MEMOIRE (AUCUNE ROUTINE NE LES REND)
```


Dans le paquetage `DIALOGS`, après `RESET_ALRT_STAGE` :

`src/api/kalinda.ads`, ligne 1535 du lot 6r. **Ancre :** `procedure RESET_ALRT_STAGE;`

Bloc à remplacer :
```ada
  procedure RESET_ALRT_STAGE;
```
Bloc à insérer :
```ada
  procedure RESET_ALRT_STAGE;
  procedure SET_DIALOG_ICON             ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );  --| LOT 6S : L'ICONE DU DIALOGUE, TRACEE AVEC LUI A
                                                             --| CHAQUE FOIS, EN HAUT A GAUCHE (DE 20, 10 A 52,
                                                             --| 42) COMME CELLE D'UNE ALERTE ; NULLE : AUCUNE.
                                                             --| L'ICONE N'EST PAS RENDUE AVEC LE DIALOGUE
```


### `src/api_bdy/kalinda-devices.adb`

`src/api_bdy/kalinda-devices.adb`, ligne 5 du lot 6r. **Ancre :** `with UNCHECKED_CONVERSION;`

Bloc à remplacer :
```ada
with  UNCHECKED_CONVERSION;
```
Bloc à insérer :
```ada
with  UNCHECKED_CONVERSION, IO_EXCEPTIONS;
```


`src/api_bdy/kalinda-devices.adb`, ligne 13 du lot 6r. **Ancre :** `subtype DEVICES_TOC is DISPATCH.TOC ( 0..15 );`

Bloc à remplacer :
```ada
  subtype DEVICES_TOC         is DISPATCH.TOC ( 0..15 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DEVICES
```
Bloc à insérer :
```ada
  subtype DEVICES_TOC         is DISPATCH.TOC ( 0..16 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DEVICES
```


Après le saut de `GET_DRVR_CODE` :

`src/api_bdy/kalinda-devices.adb`, ligne 215 du lot 6r. **Ancre :** `pragma INLINE( GET_DRVR_CODE );`

Bloc à remplacer :
```ada
pragma INLINE( GET_DRVR_CODE );
```
Bloc à insérer :
```ada
pragma INLINE( GET_DRVR_CODE );
--|#################################################################################################
--|                 PROCEDURE OPEN_ALL_DRIVERS              (16)        LOT 6S
procedure OPEN_ALL_DRIVERS is

  JMP_TBL : DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_OPEN_ALL_DRIVERS;
  pragma INTERFACE ( ADA, JMP_OPEN_ALL_DRIVERS ); for JMP_OPEN_ALL_DRIVERS use at JMP_TBL( 16 );

begin JMP_OPEN_ALL_DRIVERS; end OPEN_ALL_DRIVERS;
pragma INLINE( OPEN_ALL_DRIVERS );
```


`INPUT` et `OUTPUT` :

`src/api_bdy/kalinda-devices.adb`, lignes 224–246 du lot 6r. **Ancre :** `function INPUT ( P :PERIPHERAL; POS :POSITIVE ) return BLOC is`

Bloc à remplacer :
```ada
function INPUT ( P :PERIPHERAL; POS :POSITIVE ) return BLOC is
  B       : BLOC;
begin
  declare
    procedure READ_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :LONG );  --| POS ET COUNT SONT EN OCTETS
    pragma INTERFACE ( ADA, READ_DRVR );
    for READ_DRVR use at GET_DRVR_CODE( P ).all.all.E.DO_READ;
  begin
    READ_DRVR ( P, B'ADDRESS, LONG(POS), (B'SIZE + STORAGE_UNIT-1) / STORAGE_UNIT );
  end;
  return B;
end;
--|#################################################################################################
--|       PROCEDURE OUTPUT
procedure OUTPUT ( P :PERIPHERAL; POS :POSITIVE; B :BLOC ) is
begin
  declare
    procedure WRITE_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :LONG );
    pragma INTERFACE ( ADA, WRITE_DRVR );
    for WRITE_DRVR use at GET_DRVR_CODE( P ).all.all.E.DO_WRITE;
  begin
    WRITE_DRVR ( P, B'ADDRESS, LONG(POS), (B'SIZE + STORAGE_UNIT-1) / STORAGE_UNIT );
  end;
```
Bloc à insérer :
```ada
function INPUT ( P :PERIPHERAL; POS :POSITIVE ) return BLOC is  --| LOT 6S : POS EST UN NUMERO DE BLOC DU PERIPHERIQUE, A PARTIR DE 1 (CE
  B         : BLOC;                                          --| QU'ATTEND LE PILOTE ; LE COMMENTAIRE DISAIT "EN OCTETS"), LA TAILLE
  CODE      : constant DRVRS.HDL        := GET_DRVR_CODE( P );  --| PASSEE AU PILOTE EST CELLE DE BLOC, EN OCTETS. SANS PILOTE OUVERT
  TAILLE    : constant NATURAL          := ( B'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;  --| (PERIPHERIQUE NUL OU RENDU, PILOTE FERME) OU SANS ROUTINE DE LECTURE :
begin                                                        --| IO_EXCEPTIONS.DEVICE_ERROR (C'ETAIT UN APPEL A L'ADRESSE NULLE). UNE
  if DRVRS."="( CODE, null ) or else CODE.all.all.E.DO_READ = NULL_ADDRESS then  --| EXCEPTION DU PILOTE SORT TELLE QUELLE
    raise IO_EXCEPTIONS.DEVICE_ERROR;
  end if;
  if TAILLE > 0 then
    declare
      procedure READ_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );
      pragma INTERFACE ( ADA, READ_DRVR );
      for READ_DRVR use at CODE.all.all.E.DO_READ;
    begin
      READ_DRVR ( P, B'ADDRESS, POS, TAILLE );
    end;
  end if;
  return B;
end;
--|#################################################################################################
--|       PROCEDURE OUTPUT
procedure OUTPUT ( P :PERIPHERAL; POS :POSITIVE; B :BLOC ) is  --| LOT 6S : COMME INPUT, AVEC LA ROUTINE D'ECRITURE
  CODE      : constant DRVRS.HDL        := GET_DRVR_CODE( P );
  TAILLE    : constant NATURAL          := ( B'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;
begin
  if DRVRS."="( CODE, null ) or else CODE.all.all.E.DO_WRITE = NULL_ADDRESS then
    raise IO_EXCEPTIONS.DEVICE_ERROR;
  end if;
  if TAILLE > 0 then
    declare
      procedure WRITE_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );
      pragma INTERFACE ( ADA, WRITE_DRVR );
      for WRITE_DRVR use at CODE.all.all.E.DO_WRITE;
    begin
      WRITE_DRVR ( P, B'ADDRESS, POS, TAILLE );
    end;
  end if;
```


### `src/api_bdy/kalinda-dialogs.adb`

`src/api_bdy/kalinda-dialogs.adb`, ligne 11 du lot 6r. **Ancre :** `subtype DIALOGS_TOC is DISPATCH.TOC ( 0..32 );`

Bloc à remplacer :
```ada
  subtype DIALOGS_TOC         is DISPATCH.TOC ( 0..32 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DIALOGS
```
Bloc à insérer :
```ada
  subtype DIALOGS_TOC         is DISPATCH.TOC ( 0..33 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DIALOGS
```


`src/api_bdy/kalinda-dialogs.adb`, ligne 408 du lot 6r. **Ancre :** `pragma INLINE( RESET_ALRT_STAGE );`

Bloc à remplacer :
```ada
pragma INLINE( RESET_ALRT_STAGE );
```
Bloc à insérer :
```ada
pragma INLINE( RESET_ALRT_STAGE );
--|#################################################################################################
--|                 PROCEDURE SET_DIALOG_ICON               (33)        LOT 6S
procedure SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL ) is

  JMP_TBL : DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );
  pragma INTERFACE ( ADA, JMP_SET_DIALOG_ICON ); for JMP_SET_DIALOG_ICON use at JMP_TBL( 33 );

begin JMP_SET_DIALOG_ICON ( THE_DIALOG, THE_ICON ); end SET_DIALOG_ICON;
pragma INLINE( SET_DIALOG_ICON );
```


### `src/impl_sys/kalinda-dialogs-impl.adb`

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 65–68 du lot 6r. **Ancre :** `procedure RESET_ALRT_STAGE;`

Bloc à remplacer :
```ada
  procedure RESET_ALRT_STAGE;                                --| (32)


  DIALOGS_TOC                 : constant DISPATCH.TOC ( 0..32 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  procedure RESET_ALRT_STAGE;                                --| (32)
  procedure SET_DIALOG_ICON             ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );  --| (33) LOT 6S


  DIALOGS_TOC                 : constant DISPATCH.TOC ( 0..33 ) := (  --| TABLE DE SAUT
```


`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 89–90 du lot 6r. **Ancre :** `RESET_ALRT_STAGE'ADDRESS`

Bloc à remplacer :
```ada
                              -- 32  A  32
                              RESET_ALRT_STAGE'ADDRESS
```
Bloc à insérer :
```ada
                              -- 32  A  33
                              RESET_ALRT_STAGE'ADDRESS,     SET_DIALOG_ICON'ADDRESS
```


`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 1049 du lot 6r. **Ancre :** `end RESET_ALRT_STAGE; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--|       PROCEDURE SET_DIALOG_ICON
procedure SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL ) is  --| LOT 6S : L'ICONE EST NOTEE DANS LA FICHE, COMME
  SAUVE                     : constant GRAF_PORT          := GET_PORT;  --| CELLE D'UNE ALERTE (LOT 6Q) : LE TRACE DU DIALOGUE
begin                                                        --| LA RETRACE. LE BUREAU, DISK_INIT ET STANDARD FILE
  if THE_DIALOG = null then return; end if;                  --| LA TRACAIENT EUX-MEMES APRES DRAW_DIALOG : ELLE
  THE_DIALOG.all.all.E.ICONE := ICNS.TO_HDL( THE_ICON );     --| ETAIT PERDUE A LA PREMIERE MISE A JOUR. SI LE
  if WINDOWS.VISIBLE( THE_DIALOG.all.all.E.WIN ) then        --| DIALOGUE EST DEJA A L'ECRAN, SA PLACE EST A
    SET_PORT( PORT_OF( THE_DIALOG.all.all.E.WIN ) );         --| RETRACER ; LE PORT COURANT EST RENDU
    INVAL_RECT( LIEU_ICONE );
    SET_PORT( SAUVE );
  end if;
end SET_DIALOG_ICON;

```


### `src/impl_sys/kalinda-resources-impl.adb`

Les propriétés des trois pilotes de la « ROM » (souris, clavier, disquette) :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1567 du lot 6r. **Ancre :** `CAN => (others=> FALSE),`

Bloc à remplacer :
```ada
                    CAN       => (others=> FALSE),
```
Bloc à insérer :
```ada
                    CAN       => DEVICES.DRVR_CAPS'( DEVICES.STATE => TRUE, others => FALSE ),  --| LOT 6S
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1583 du lot 6r. **Ancre :** `CAN => (others=> FALSE),`

Bloc à remplacer :
```ada
                    CAN       => (others=> FALSE),
```
Bloc à insérer :
```ada
                    CAN       => DEVICES.DRVR_CAPS'( DEVICES.STATE => TRUE, others => FALSE ),  --| LOT 6S
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 1599 du lot 6r. **Ancre :** `CAN => (others=> FALSE),`

Bloc à remplacer :
```ada
                    CAN       => (others=> FALSE),
```
Bloc à insérer :
```ada
                    CAN       => DEVICES.DRVR_CAPS'( DEVICES.READ .. DEVICES.STATE => TRUE, others => FALSE ),  --| LOT 6S
```


### `src/finder/finder_code.adb`

L'ouverture des pilotes :

`src/finder/finder_code.adb`, lignes 2130–2145 du lot 6r. **Ancre :** `declare`

Bloc à remplacer :
```ada
  declare                                                    --| ON MET ENPLACE LES PILOTES ICI LE NOYAU ETANT DEMARRE LORS DE NOYAU.GO / FINDER
    NB_DRIVERS      : SHORT             := RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );  --| COMPTER LES PILOTES
    DRVR            : DEVICES.DRIVER;
    RES_H           : MEMORY.HDL;
    ID              : SHORT;
    RTYP            : TYPES.RES_TYPE;
    NAME            : STRING( 1 .. 32 );
  begin

    for I in 1..NB_DRIVERS loop                              --| POUR CHAQUE PILOTE
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );  --| CHERCHER SA RESSOURCE
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );       --| PRENDRE SON ID
      DEVICES.OPEN_DRIVER( DRVR, ID );                       --| OUVRIR LE PILOTE
    end loop;

  end;
```
Bloc à insérer :
```ada
  DEVICES.OPEN_ALL_DRIVERS;                                  --| LES PILOTES SONT OUVERTS ICI, LE NOYAU ETANT DEMARRE PAR NOYAU.GO (LOT 6S :
                                                             --| LA BOUCLE SUR LES RESSOURCES 'DRVR' EST DANS DEVICES)
```


Les deux dialogues :

`src/finder/finder_code.adb`, lignes 1862–1864 du lot 6r. **Ancre :** `DLG := DIALOGS.GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.DRAW_DIALOG( DLG );
    PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), STOP );
```
Bloc à insérer :
```ada
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.SET_DIALOG_ICON( DLG, STOP );                    --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DIALOGS.DRAW_DIALOG( DLG );
```


`src/finder/finder_code.adb`, lignes 2077–2079 du lot 6r. **Ancre :** `DLG := DIALOGS.GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
        DLG := DIALOGS.GET_NEW_DIALOG( -2 );
        DIALOGS.DRAW_DIALOG( DLG );
        PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
```
Bloc à insérer :
```ada
        DLG := DIALOGS.GET_NEW_DIALOG( -2 );
        DIALOGS.SET_DIALOG_ICON( DLG, GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );  --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
        DIALOGS.DRAW_DIALOG( DLG );
```


### `src/finder/finder_code-moves.adb` et `finder_code-cleanup_cmds.adb`

`src/finder/finder_code-moves.adb`, lignes 216–218 du lot 6r. **Ancre :** `DLG := DIALOGS.GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.DRAW_DIALOG( DLG );
    PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), ICN );
```
Bloc à insérer :
```ada
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.SET_DIALOG_ICON( DLG, ICN );                     --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DIALOGS.DRAW_DIALOG( DLG );
```


`src/finder/finder_code-cleanup_cmds.adb`, lignes 148–150 du lot 6r. **Ancre :** `DLG := GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
  DLG := GET_NEW_DIALOG( -2 );                               --| TEXTE, OK, ANNULER
  DRAW_DIALOG( DLG );
  PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), ICN_DSK );  --| L'ICONE DU DISQUE
```
Bloc à insérer :
```ada
  DLG := GET_NEW_DIALOG( -2 );                               --| TEXTE, OK, ANNULER
  SET_DIALOG_ICON( DLG, ICN_DSK );                           --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
  DRAW_DIALOG( DLG );
```


### `src/impl_sys/kalinda-disk_init-impl.adb`

`src/impl_sys/kalinda-disk_init-impl.adb`, lignes 59–61 du lot 6r. **Ancre :** `DLG := GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
  DLG := GET_NEW_DIALOG( -2 );                               --| DIALOGUE TEXTE EDIT OK
  DRAW_DIALOG( DLG );                                        --| DESSINER LE DIALOGUE
  PLOT_ICON  ( ( (H=> 20, V=> 10) , (H=> 52, V=> 42) ), ICN_DSK );  --| AJOUTER L ICONE DISQUE
```
Bloc à insérer :
```ada
  DLG := GET_NEW_DIALOG( -2 );                               --| DIALOGUE TEXTE EDIT OK
  SET_DIALOG_ICON( DLG, ICN_DSK );                           --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
  DRAW_DIALOG( DLG );                                        --| DESSINER LE DIALOGUE
```


`src/impl_sys/kalinda-disk_init-impl.adb`, lignes 68–70 du lot 6r. **Ancre :** `DLG := GET_NEW_DIALOG( -3 );`

Bloc à remplacer :
```ada
    DLG := GET_NEW_DIALOG( -3 );                             --| DIALOGUE TEXTE EDIT OK
    DRAW_DIALOG( DLG );                                      --| DESSINER LE DIALOGUE
    PLOT_ICON  ( ( (H=> 20, V=> 10) , (H=> 52, V=> 42) ), ICN_DSK );  --| AJOUTER L ICONE DISQUE
```
Bloc à insérer :
```ada
    DLG := GET_NEW_DIALOG( -3 );                             --| DIALOGUE TEXTE EDIT OK
    SET_DIALOG_ICON( DLG, ICN_DSK );                         --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DRAW_DIALOG( DLG );                                      --| DESSINER LE DIALOGUE
```


### `src/impl_sys/kalinda-standard_file-impl.adb`

`src/impl_sys/kalinda-standard_file-impl.adb`, lignes 889–891 du lot 6r. **Ancre :** `DLG := GET_NEW_DIALOG( -2 );`

Bloc à remplacer :
```ada
    DLG := GET_NEW_DIALOG( -2 );
    DRAW_DIALOG( DLG );
    TOOL_UTILS.PLOT_ICON( ( ( H=> 20, V=> 10 ), ( H=> 52, V=> 42 ) ), TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
```
Bloc à insérer :
```ada
    DLG := GET_NEW_DIALOG( -2 );
    SET_DIALOG_ICON( DLG, TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );  --| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DRAW_DIALOG( DLG );
```


### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : un paragraphe « Les pilotes et l'icône d'un dialogue (lot 6s) » avant « Limites actuelles ».

### Le banc

Dans le patch : `src/essais/banc_pilotes.adb`, `banc_pilotes.ads`, `essai_pilotes.adb`, `scripts/essai_pilotes.sh`, la ligne `/essai_pilotes_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6S_BANC.md`.

## Ce qui n'est pas fait

- **Les pilotes de l'hôte** (souris, clavier, disquette) ne sont pas revus : `FLOPPY_STATUS` est vide, une lecture dans un lecteur vide laisse sortir `STATUS_ERROR`, `CMD_FORMAT` n'est pas traité.
- **Les bancs** gardent leur boucle d'ouverture des pilotes (elle fait la même chose que `OPEN_ALL_DRIVERS`, et le banc de `DEVICES` doit se construire sur le lot 6r pour donner l'avant).
- **L'IDE** (`src/ide`) n'a pas été reconstruit ; il a la même boucle d'ouverture que le Bureau avait (`ide_code.adb`, ligne 198), qui marche toujours.
- **`DEVICES` ne sait pas si un volume monté se sert d'un pilote qu'on ferme** : c'est dit dans la spécification.
- **Personne n'appelle encore `CLOSE_DRIVER`** dans le système.
