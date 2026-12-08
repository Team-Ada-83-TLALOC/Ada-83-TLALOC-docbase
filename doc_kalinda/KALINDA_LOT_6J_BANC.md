# KALINDA — Lot 6j, les essais : le banc, le vérificateur, les mutations, la démonstration, la régression

Suite de `KALINDA_LOT_6J.md` (lot refait : exceptions et noms). Les trois fichiers nouveaux sont dans le patch : `src/essais/essai_ressources.adb`, `scripts/essai_ressources.sh`, `scripts/verifie_ressources.py` ; `scripts/verifie_volume.py` reçoit un paramètre de plus, `scripts/essai_x11.sh` une ligne.

## 6j.8 Le banc : `scripts/essai_ressources.sh`

```
scripts/essai_ressources.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [TRACE]        (par défaut 20, 600, 1, 0)
```

Comme le banc de `FILES` : une exécution par graine, sous Xvfb (`:76`, ou `KALINDA_ECRAN`), sur une copie neuve de `FA.xz` ; sortie dans `/tmp/essai_ressources.txt` (ou `KALINDA_SORTIE`). `TRACE = 1` écrit chaque opération ; `KALINDA_GARDE=/chemin` garde l'image du volume et le récit d'une graine en échec. Deux minutes pour les 20 graines.

**Ce qu'il fait.** Trois fichiers de ressources (`R1`, `R2`, `R3`) à la racine du volume, quatre types (`AAAA`, `BBBB`, `CCCC` et `ICON`, que la « ROM » a aussi), des ID de 0 à 7 qui se heurtent d'un fichier à l'autre et avec ceux de la « ROM », **des noms** (voir plus bas). Dix-huit sortes d'opérations tirées au hasard :

| | Opération | |
|---|---|---|
| 0 | `CREATE_RES_FILE` | aussi d'un fichier qui existe (`USE_ERROR`) |
| 1 | `OPEN_RES_FILE` | d'un fichier absent (`NAME_ERROR`), déjà ouvert (le même `FILE_TYPE`, le courant inchangé) |
| 2 | `CLOSE_RES_FILE` | |
| 3 | `USE_RES_FILE` | un fichier ouvert, un fichier fermé (la « ROM »), un fichier de données (`RES_F_NOT_FOUND`) |
| 4 | `ADD_RESOURCE` | de 0 à 2 400 octets ; ID tiré, ou donné par `UNIQUE_ID` ; un nom tiré ; refusé si le courant est la « ROM » ou en lecture seule (`ADD_RES_FAILED`) ; une fois sur quarante, un nom de 256 à 300 caractères (`CONSTRAINT_ERROR`) ; puis une seconde fois (`ADD_RES_FAILED`) |
| 5 | `RMVE_RESOURCE` | refusé pour une ressource protégée, un fichier en lecture seule (`RMV_RES_FAILED`) |
| 6 | `GET_RESOURCE` | d'une ressource du modèle, ou d'un type et d'un ID tirés (absente, ou dans la « ROM ») |
| 7 | modification en mémoire | même taille ou `SET_HANDLE_SIZE` ; trois fois sur quatre suivie de `CHANGED_RESOURCE` (`RES_ATTR_ERR` pour une ressource protégée, un fichier en lecture seule) |
| 8 | `WRITE_RESOURCE` | |
| 9 | `UPDATE_RES_FILE` | aussi d'un fichier qui n'est pas de ressources (`RES_F_NOT_FOUND`) |
| 10 | `RELEASE_RESOURCE`, `DETACH_RESOURCE` | la seconde refusée pour une ressource modifiée (`RES_ATTR_ERR`) |
| 11 | `SET_RES_ATTRS`, `SET_RES_INFO` | purgeable, préchargée, protégée, verrouillée, zone du système ; `RES_CHANGED` ne doit pas être pris. `SET_RES_INFO` : un ID et un nom tirés, une fois sur quatre le même nom, une fois sur trente un nom trop long (`CONSTRAINT_ERROR`) ; `RES_ATTR_ERR` pour une ressource protégée, un fichier en lecture seule |
| 12 | `HPURGE` d'une ressource par le programme, ou purge de la zone (`MAX_MEM`) | |
| 13 | `SET_RES_LOAD( FALSE )` puis `GET_RESOURCE` ; `LOAD_RESOURCE` | |
| 14 | fermer, rouvrir, tout comparer | |
| 15 | appels à refuser | une poignée qui n'est pas une ressource et une poignée nulle données à chaque routine (`RES_NOT_FOUND`) ; un fichier de données et un fichier fermé (`RES_F_NOT_FOUND`) ; une ressource de la « ROM » que l'on tente de retirer, de modifier (`RMV_RES_FAILED`, `RES_ATTR_ERR`), de libérer (sans effet) ; des recherches par un nom vide, à blanc, trop long |
| 16 | `MAP_READ_ONLY` posé ou ôté | |
| 17 | `GET_NAMED_RESOURCE` | trois fois sur quatre le nom d'une ressource du modèle, dans une autre casse, avec des blancs de fin, parfois sous un autre type ; sinon un nom tiré |

Avant les opérations, le banc ouvre 300 fois un fichier de 2 400 octets tirés au hasard, puis 300 fois un fichier vide : `USE_ERROR` et `END_ERROR` à chaque fois, et les blocs de contrôle de `FILES` doivent être rendus (le volume en a 255).

Le banc travaille dans une zone à lui. **Une graine multiple de 4 la prend petite** (10 à 22 Ko) : les allocations échouent (`STORAGE_ERROR`), la mémoire se compacte et se purge d'elle-même, les cartes bougent. **Une graine multiple de 5 remplit d'abord le volume** d'un lest (il reste 6 à 60 blocs) : `USE_ERROR`.

**Les noms tirés** : sept fois sur vingt pas de nom ; dix fois sur vingt un mot d'une réserve de six (« Alpha », « beta », « GAMMA 12 », « Un nom », « x », « Delta ») dans une casse tirée lettre par lettre, pour qu'il y ait des doubles et des noms égaux à la casse près ; sinon de 1 à 255 caractères quelconques (codes 32 à 255), une fois sur vingt 255 exactement. Le nom est donné à `KALINDA` suivi de 0 à 3 blancs, qui ne doivent pas compter.

**Le modèle** tient, pour chaque fichier, s'il existe, s'il est ouvert, son rang d'ouverture et la liste de ses types dans l'ordre de sa carte ; pour chaque ressource son fichier, son type, son ID, son nom, ses attributs, son contenu sur le disque et en mémoire, sa poignée si le programme la détient, et l'état attendu de cette poignée (vide, modifiée, purgeable, verrouillée).

**Les contrôles.**
- Chaque appel est fait dans un bloc qui note son issue : aucune exception, ou laquelle. Un appel à refuser doit lever **son** exception (`RES_NOT_FOUND`, `RES_F_NOT_FOUND`, `ADD_RES_FAILED`, `RMV_RES_FAILED`, `RES_ATTR_ERR`, `CONSTRAINT_ERROR` pour un nom trop long) ; un appel qui doit aboutir n'en lève aucune ; une exception de `RESOURCES` qui n'était pas attendue est un échec.
- **Les noms** : `GET_NAMED_RESOURCE` doit rendre la poignée de la première ressource du type qui porte le nom à la casse près, du fichier courant aux suivants et dans l'ordre de la carte (ou `null`) ; `GET_RES_INFO` est appelée avec un tampon de 0, 4, 40, 255 ou 300 caractères, et doit rendre le nom coupé ou complété à blanc.
- Après chaque opération, les purges sont constatées : seule une poignée purgeable, ni verrouillée ni modifiée, peut être vide.
- Toutes les 25 opérations, après une réouverture et à la fin, tout est comparé : le fichier courant ; pour chaque ressource détenue `GET_RES_INFO`, `GET_RES_ATTRS`, `HOME_RES_FILE`, `SIZE_RESOURCE` (aussi d'une poignée vide), `IS_RESOURCE`, l'état de la poignée, le contenu ; `COUNT_TYPES` et chaque `GET_IND_TYPE`, dans l'ordre, et au-delà du dernier ; pour chaque type `COUNT_RESOURCES` et chaque `GET_IND_RESOURCE` (la poignée que le programme détient, ou une nouvelle ; son contenu ; celles de la « ROM » à la suite, les mêmes qu'au départ).
- Une opération refusée faute de place (`USE_ERROR` sur un volume lesté, `STORAGE_ERROR` dans une petite zone) ne doit rien changer : le modèle ne bouge pas, et les comparaisons suivantes le vérifient.
- Si c'est la mise à jour d'une fermeture qui est refusée, le fichier est fermé dans l'état de sa dernière mise à jour, que le modèle ne suit pas : le banc le rouvre (il doit s'ouvrir) et **refait le modèle d'après lui** (« resynchronisations » du bilan).
- À la fin, les fichiers sont fermés, rouverts et comparés encore ; puis le banc écrit une ligne `ATTENDU fichier type ID taille somme nom` par ressource (le nom en hexadécimal, ou « - »).

## 6j.9 Le vérificateur : `scripts/verifie_ressources.py`

```
scripts/verifie_ressources.py IMAGE [-v] [-l] [-s] [-a FICHIER]
```

Il lit l'image du volume **sans passer par KALINDA** : le catalogue et les extensions par `verifie_volume.py` (dont `verifie` reçoit un dictionnaire `recolte` à remplir du contenu de chaque partie de fichier), puis chaque fichier dont le nom commence par « # » :
- l'en-tête et le pointeur de carte (un fichier sans pointeur est un fichier vide d'avant le lot : une remarque, et il n'est pas lu plus loin) ; les bornes de la carte ; les types puis les références, celles de chaque type contiguës et dans l'ordre des types, aucun type en double ni sans référence ;
- chaque donnée entre l'octet 269 et la carte, sans recouvrement ;
- **le bloc des noms**, à la suite de la carte : des chaînes qui le remplissent exactement, aucune vide ni finie par un blanc, chacune désignée par une référence et une seule ; une référence sans nom porte −1 ;
- ce que le lot 6j garantit après une mise à jour : pas de trou, la carte à la suite des données, les noms à la suite de la carte et à la fin du fichier, une carte sans adresse (poignées, chaînage, bloc des noms), sans fichier, sans indicateur de modification. Ce sont des remarques ; avec `-s`, des défauts ;
- avec `-a`, les lignes `ATTENDU` du banc : chaque fichier doit contenir exactement ces ressources (type, ID, taille, somme du contenu, nom). Une ligne `LACHE` désigne un fichier dont la dernière mise à jour a été refusée : il doit être lisible, mais peut garder des trous.

`-l` liste les ressources, avec leur nom. Sur le `FA` d'un scénario : `scripts/verifie_ressources.py FA -v -l` montre le `Desktop` et les parties ressources des applications. La disposition de la carte est celle que GNAT 13 donne aux types de `RESOURCES` sur x86_64 (56 octets d'en-tête, 32 octets par élément) ; comme le format du volume, elle attend des clauses de représentation.

## 6j.10 La campagne

`100 800 1` puis `40 2500 101` : **140 graines, 180 000 opérations, sans échec** (35 graines dans une petite zone, 28 sur un volume presque plein, 7 les deux à la fois ; deux minutes sur la machine de cette session).

| Opération | Nombre | | Opération | Nombre |
|---|---|---|---|---|
| `CREATE_RES_FILE` | 7 164 | | `WRITE_RESOURCE` | 7 281 |
| `OPEN_RES_FILE` | 14 335 | | `UPDATE_RES_FILE` | 9 134 |
| `CLOSE_RES_FILE` | 7 238 | | `RELEASE_RESOURCE`, `DETACH_RESOURCE` | 7 292 |
| `USE_RES_FILE` | 10 784 | | `SET_RES_ATTRS`, `SET_RES_INFO` | 10 896 |
| `ADD_RESOURCE` | 26 847 | | `HPURGE`, purge de la zone | 14 175 |
| `RMVE_RESOURCE` | 9 005 | | `SET_RES_LOAD`, `LOAD_RESOURCE` | 5 415 |
| `GET_RESOURCE` | 11 007 | | fermer, rouvrir, comparer | 5 359 |
| `GET_NAMED_RESOURCE` | 8 885 | | appels à refuser (une trentaine chacun) | 3 565 |
| modification en mémoire | 18 015 | | `MAP_READ_ONLY` | 3 603 |

- 140 243 refus attendus, chacun avec son exception ;
- 1 286 opérations refusées par un volume plein et 4 927 par une zone pleine, sans rien changer ;
- 14 012 poignées purgées, toutes purgeables, aucune d'une ressource modifiée ;
- 141 fermetures dont la mise à jour a été refusée : le fichier s'est rouvert à chaque fois ;
- 10 744 comparaisons complètes ; 5,5 Mo de ressources ajoutées ;
- à la fin, **418 fichiers de ressources, 5 753 ressources et 2,6 Mo de données relus du dehors** par `verifie_ressources.py` et trouvés tels que le banc les attendait, noms compris ; les 140 volumes sont cohérents (`verifie_volume.py`).

**Ce que le banc avait trouvé dans le code récrit**, au premier lot 6j, avant de passer :
- `CLOSE_RES_FILE` dont la mise à jour échoue : le banc attendait que la variable du fichier soit « fermée ». Elle ne peut pas l'être (le paramètre `in out` n'est pas recopié quand une exception sort) : c'est le banc qui avait tort, et la règle est écrite (6j.2) ;
- après une telle fermeture, les données ajoutées après la carte restaient dans le fichier : le vérificateur a vu « 845 octets après la carte ». `CLOSE_RES_FILE` les rend maintenant ;
- une ressource récrite plus petite à sa place par `WRITE_RESOURCE`, puis une fermeture refusée : le fichier garde un trou. Il est lisible, et la prochaine mise à jour le tasse : le banc le signale au vérificateur (`LACHE`).
- **une ouverture refusée pendant un préchargement** (`STORAGE_ERROR` dans une petite zone, graines 80, 96, 100, 132 et 136) : la carte était retirée de la chaîne, mais le fichier courant devenait le plus récent au lieu de rester celui d'avant. `OPEN_RES_FILE` le remet.

Et dans le banc lui-même : il attendait d'une resynchronisation plus de place que le modèle n'en avait (graines 110 et 140), et il y chargeait, sans le noter, la première ressource du fichier suivant (graine 120).

**À la reprise du lot** (les exceptions et les noms), le corps et le banc étendus ont passé la campagne du premier coup. C'est aux mutations que le banc a été pris en défaut (6j.11), et à la relecture du patch qu'un fichier sans pointeur de carte a dû devenir une simple remarque du vérificateur : le `#Desktop` de `FA.xz` en est un.

## 6j.11 Les mutations

`mutations6j.py` fausse le corps d'une façon à la fois, dans une copie du dépôt, et joue le banc (12 graines de 300 opérations par mutant, dont trois dans une petite zone et deux sur un volume presque plein).

| Mutation | Vue | Premier écart |
|---|---|---|
| M1 CHANGED\_RESOURCE : la ressource modifiee reste purgeable | oui, 8 graine(s) sur 12 | GRAINE 2 OPERATION 253 : PURGE DE LA ZONE (MAX\_MEM) ; RESSOURCE AAAA 5 DE R2 PURGEE ALORS QU'ELLE N'ETAIT PAS PURGEABLE (MODIFIEE : TRUE) |
| M2 ECRIT\_REF : la ressource ecrite ne redevient pas purgeable | oui, 2 graine(s) sur 12 | GRAINE 5 OPERATION 250 : TOUT VERIFIER ; ETAT DE LA POIGNEE DE BBBB 4 DE R3 : PURGEABLE FALSE, VERROUILLEE FALSE ; ATTENDU TRUE, FALSE |
| M3 CHARGE\_FICHIER : une autre poignee pour une ressource purgee | oui, 10 graine(s) sur 12 | GRAINE 2 OPERATION 175 : TOUT VERIFIER ; GET\_IND\_RESOURCE 3 BBBB 1 DE R2 : CE N'EST PAS LA POIGNEE QUE LE PROGRAMME DETIENT |
| M4 RELEASE\_RESOURCE : la carte garde la poignee detruite | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 150 : TOUT VERIFIER ; EXCEPTION INATTENDUE : CONTRAINTE\_E |
| M5 CHERCHE\_REF : une poignee nulle designe une ressource non chargee | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 8 : APPELS A REFUSER : POIGNEE NULLE ; LOAD\_RESOURCE( NULL ) : BIEN, ATTENDU PAS\_RES\_E |
| M6 CARTE\_DE : un fichier ferme designe la ROM | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 8 : APPELS A REFUSER : FICHIER QUI N'EST PAS DE RESSOURCES, FICHIER FERME ; EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M7 OPEN\_RES\_FILE : un fichier deja ouvert est ouvert encore | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 101 : OPEN\_RES\_FILE R1 ; OPEN\_RES\_FILE D'UN FICHIER DEJA OUVERT : UN AUTRE FILE\_TYPE |
| M8 OPEN\_RES\_FILE : le fichier refuse reste ouvert | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 0 : UN FICHIER DE DONNEES, ET UN FICHIER QUI N'A PAS LA FORME D'UN FICHIER DE RESSOURCES OUVERT 300 FOIS ; OPEN\_RES\_FILE D'UN FIC |
| M9 ADD\_RESOURCE : une ressource peut etre ajoutee deux fois | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 91 : ADD\_RESOURCE AAAA 2 DE 52 OCTETS, NOM DE 5 CARACTERES, COURANT 1 ; ADD\_RESOURCE D'UNE RESSOURCE : BIEN, ATTENDU AJOUT\_E |
| M10 ECRIT\_CARTE : la place n'est pas reservee avant de tasser | oui, 1 graine(s) sur 40 | GRAINE 30 OPERATION 267 : CLOSE\_RES\_FILE PUIS OPEN\_RES\_FILE R1 ; EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M11 ECRIT\_CARTE : les donnees ne sont pas tassees | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 118 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M12 ECRIT\_CARTE : le fichier n'est pas coupe | oui, 12 graine(s) sur 12 | DEFAUT    1:#R1 : 3660 octet(s) apres les noms ; DEFAUT    1:#R3 : 586 octet(s) apres les noms |
| M13 ECRIT\_CARTE : les poignees sont ecrites dans le fichier | oui, 12 graine(s) sur 12 | DEFAUT    - : AAAA 5 : poignee non nulle (0x5618bba1dc40) ; DEFAUT    - : BBBB 1 : poignee non nulle (0x5618bba1dc60) |
| M14 GET\_RESOURCE : cherche depuis le fichier le plus recent | oui, 10 graine(s) sur 12 | GRAINE 1 OPERATION 224 : GET\_RESOURCE CCCC 0, COURANT 0 ; GET\_RESOURCE CCCC 0 : TROUVEE, ELLE N'EXISTE PAS |
| M15 GET\_IND\_RESOURCE : compte depuis le fichier courant | oui, 8 graine(s) sur 12 | GRAINE 1 OPERATION 225 : TOUT VERIFIER ; GET\_IND\_RESOURCE 1 CCCC 0 DE R3 : POIGNEE NULLE |
| M16 PARCOURS\_TYPES : un type de deux fichiers compte deux fois | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 100 : TOUT VERIFIER ; GET\_IND\_TYPE 6 : ICON, ATTENDU FONT (ROM) |
| M17 USE\_RES\_FILE : un fichier ferme ne choisit pas la ROM | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 18 : USE\_RES\_FILE D'UN FICHIER FERME (LA ROM) ; EXCEPTION DE RESOURCES INATTENDUE |
| M18 DETACH\_RESOURCE : accepte une ressource modifiee | oui, 3 graine(s) sur 12 | GRAINE 3 OPERATION 74 : DETACH\_RESOURCE ICON 1 DE R2 ; DETACH\_RESOURCE D'UNE RESSOURCE MODIFIEE : BIEN, ATTENDU ATTR\_E |
| M19 SET\_RES\_ATTRS : RES\_CHANGED peut etre pose | oui, 10 graine(s) sur 12 | GRAINE 2 OPERATION 150 : TOUT VERIFIER ; GET\_RES\_ATTRS BBBB 1 DE R2 |
| M20 RMVE\_RESOURCE : retire une ressource protegee | oui, 2 graine(s) sur 12 | GRAINE 8 OPERATION 78 : RMVE\_RESOURCE ICON 4 DE R2 ; RMVE\_RESOURCE (LECTURE SEULE OU PROTEGEE) : BIEN, ATTENDU RETRAIT\_E |
| M21 CHARGE\_FICHIER : RES\_LOCKED n'est pas applique | oui, 4 graine(s) sur 12 | GRAINE 2 OPERATION 175 : TOUT VERIFIER ; ETAT DE LA POIGNEE DE BBBB 3 DE R2 : PURGEABLE FALSE, VERROUILLEE FALSE ; ATTENDU FALSE, TRUE |
| M22 CLOSE\_RES\_FILE : le fichier reste ouvert si la mise a jour echoue | oui, 1 graine(s) sur 40 | GRAINE 30 OPERATION 267 : COMPARAISON APRES REOUVERTURE DE R1 ; ETAT DE LA POIGNEE DE AAAA 5 DE R1 : PURGEABLE FALSE, VERROUILLEE FALSE ; ATTENDU TRUE |
| M23 SIZE\_RESOURCE : taille nulle pour une ressource purgee | oui, 10 graine(s) sur 12 | GRAINE 2 OPERATION 175 : TOUT VERIFIER ; SIZE\_RESOURCE BBBB 1 DE R2 : 0, ATTENDU 1906 |
| M24 LOAD\_RESOURCE : ne charge pas | oui, 5 graine(s) sur 12 | GRAINE 4 OPERATION 185 : LOAD\_RESOURCE BBBB 3 DE R1 (VIDE : TRUE) ; LOAD\_RESOURCE BBBB 3 DE R1 : POIGNEE VIDE |
| M25 ECRIT\_REF : ecrit en place une ressource qui a grandi | oui, 11 graine(s) sur 12 | GRAINE 1 OPERATION 181 : CLOSE\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M26 AMENE : charge malgre SET\_RES\_LOAD( FALSE ) | oui, 4 graine(s) sur 12 | GRAINE 2 OPERATION 299 : SET\_RES\_LOAD( FALSE ) ET GET\_RESOURCE BBBB 5 ; GET\_RESOURCE BBBB 5 DE R2 : CHARGEE MALGRE SET\_RES\_LOAD( FALSE ) |
| M27 ADD\_REF : le nom n'est pas range | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 100 : TOUT VERIFIER ; GET\_RES\_INFO AAAA 2 DE R1 : LE NOM DIFFERE AU CARACTERE 1 (NOM DE 5 CARACTERES, TAMPON DE 40) |
| M28 RETIRE\_NOM : les decalages des noms suivants ne sont pas corriges | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 112 : GET\_NAMED\_RESOURCE AAAA, NOM DE 5 CARACTERES, COURANT 1 ; GET\_NAMED\_RESOURCE AAAA 128 DE R1 : POIGNEE NULLE |
| M29 PORTE\_LE\_NOM : la comparaison distingue la casse | oui, 10 graine(s) sur 12 | GRAINE 1 OPERATION 135 : GET\_NAMED\_RESOURCE AAAA, NOM DE 4 CARACTERES, COURANT 1 ; GET\_NAMED\_RESOURCE AAAA 6 DE R1 : POIGNEE NULLE |
| M30 ECRIT\_CARTE : le bloc des noms n'est pas ecrit | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 118 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M31 RMVE\_RESOURCE : le nom reste dans le bloc (comme en 2009) | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 118 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M32 SANS\_BLANCS : les blancs de fin sont gardes | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 112 : GET\_NAMED\_RESOURCE AAAA, NOM DE 5 CARACTERES, COURANT 1 ; GET\_NAMED\_RESOURCE AAAA 128 DE R1 : POIGNEE NULLE |
| M33 SET\_RES\_INFO : l'ancien nom reste dans le bloc | oui, 11 graine(s) sur 12 | GRAINE 1 OPERATION 118 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M34 GET\_NAMED\_RESOURCE : cherche depuis le fichier le plus recent | oui, 5 graine(s) sur 12 | GRAINE 2 OPERATION 32 : GET\_NAMED\_RESOURCE BBBB, NOM DE 5 CARACTERES, COURANT 0 ; GET\_NAMED\_RESOURCE BBBB : TROUVEE, AUCUNE RESSOURCE NE PORTE CE  |
| M35 GET\_RES\_INFO : le nom n'est pas complete a blanc | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 100 : TOUT VERIFIER ; GET\_RES\_INFO AAAA 2 DE R1 : LE NOM DIFFERE AU CARACTERE 6 (NOM DE 5 CARACTERES, TAMPON DE 40) |
| M36 OPEN\_RES\_FILE : le bloc des noms n'est pas lu | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 118 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M37 ADD\_REF : le nom reste si la carte ne peut pas grandir | oui, 14 graine(s) sur 140 | GRAINE 24 OPERATION 783 : OPEN\_RES\_FILE R1 ; EXCEPTION INATTENDUE : USAGE\_E |
| M38 CLOSE\_RES\_FILE : la fin rendue apres un echec oublie les noms | oui, 1 graine(s) sur 40 | GRAINE 30 OPERATION 267 : CLOSE\_RES\_FILE PUIS OPEN\_RES\_FILE R1 ; EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M39 SET\_RES\_INFO : le nom n'est pas change | oui, 11 graine(s) sur 12 | GRAINE 1 OPERATION 135 : GET\_NAMED\_RESOURCE AAAA, NOM DE 4 CARACTERES, COURANT 1 ; GET\_NAMED\_RESOURCE AAAA 6 DE R1 : POIGNEE NULLE |
| M40 USE\_RES\_FILE : un fichier qui n'est pas de ressources est accepte en silence | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 34 : USE\_RES\_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES ; USE\_RES\_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES : BIEN, ATTE |
| M41 ADD\_RESOURCE : le refus ne leve pas d'exception | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 1 : ADD\_RESOURCE CCCC 2 DE 106 OCTETS, NOM DE 5 CARACTERES, COURANT 0 ; ADD\_RESOURCE (ROM OU LECTURE SEULE) : BIEN, ATTENDU AJOUT |
| M42 CHANGED\_RESOURCE : accepte une ressource protegee | oui, 3 graine(s) sur 12 | GRAINE 8 OPERATION 143 : MODIFICATION DE CCCC 0 DE R2 : 514 -> 445 OCTETS ; CHANGED\_RESOURCE (LECTURE SEULE OU PROTEGEE) : BIEN, ATTENDU ATTR\_E |
| M43 SIZE\_RESOURCE : rend 0 pour une poignee qui n'est pas une ressource | oui, 12 graine(s) sur 12 | GRAINE 1 OPERATION 8 : APPELS A REFUSER : POIGNEE QUI N'EST PAS UNE RESSOURCE ; SIZE\_RESOURCE : BIEN, ATTENDU PAS\_RES\_E |
| M44 ADD\_RESOURCE : un nom de plus de 255 caracteres est coupe | **non** |  |

43 mutations sur 44 sont vues ; M1 à M26 sont celles du premier lot 6j, M27 à M39 portent sur les noms, M40 à M44 sur les exceptions.

**Quatre mutations ne sont vues qu'avec plus de graines**, parce qu'il leur faut un refus faute de place à un moment précis :
- M10, M22 et M38 : un volume plein au moment où une fermeture doit mettre à jour (`NB=40 OPS=400` : la graine 30, une sur quarante) ;
- M37 : une zone pleine au moment où la carte doit grandir, juste après que le nom a été rangé (`NB=140 OPS=800`, la première moitié de la campagne : 14 graines sur 140). Le nom orphelin est vu à la réouverture du fichier (`USE_ERROR` : une chaîne du bloc qu'aucune référence ne désigne).

**M44 est équivalente** : sans le contrôle des 255 caractères dans `ADD_RESOURCE`, c'est la conversion de la longueur en un octet, dans `AJOUTE_NOM`, qui lève la même `CONSTRAINT_ERROR`, avant que le bloc des noms n'ait changé ; `ADD_RESOURCE` ramène le fichier comme pour toute exception.

**Les mutations ont montré un défaut du banc refait.** M20 et M42 (une ressource protégée que l'on retire, ou que l'on déclare modifiée) échappaient d'abord : en ajoutant les noms, j'avais rendu `SET_RES_ATTRS` trop rare au profit de `SET_RES_INFO`, et presque aucune ressource n'était protégée. Le tirage est revenu à une fois sur deux, et les deux sont vues.

Au premier lot 6j, six mutations avaient d'abord échappé (M1, M2, M10, M22, M23, M24), et avaient montré ce que le tirage n'éprouvait pas :
- M1, M2 et M24 : presque aucune poignée n'était purgeable, donc presque aucune purgée. Le banc rend lui-même des poignées purgeables (`HPURGE`, comme le fait une application), pose l'attribut plus souvent, et `LOAD_RESOURCE` choisit de préférence une poignée vide ;
- M23 : la comparaison par rang rechargeait les poignées vides avant que `SIZE_RESOURCE` ne les voie. Les ressources détenues sont comparées d'abord.

## 6j.12 La démonstration : avant et après

`demo6j.adb` fait les mêmes appels sur un volume neuf, une exécution par scène, avec les sources du lot 6i puis celles du lot 6j (`demo6j.sh`). C'est la planche `KALINDA_LOT_6J.png`. La neuvième scène est celle des noms ; dans la sixième, les exceptions de `RESOURCES` sont nommées quand l'arbre les déclare.

| Appel | Lot 6i | Lot 6j |
|---|---|---|
| **1. Une ressource purgeable modifiee, puis une purge** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 (200 octets 65)` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `CLOSE_RES_FILE` |   |   |
| `OPEN_RES_FILE` |   |   |
| `GET_RESOURCE` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `HPURGE, octets 66, CHANGED_RESOURCE, purge` | poignee vide | 200 octets, le premier vaut 66 |
| `CLOSE_RES_FILE` | CONSTRAINT_ERROR |   |
| `OPEN_RES_FILE` |   |   |
| `GET_RESOURCE` | CONSTRAINT_ERROR | 200 octets, le premier vaut 66 |
| **2. Une ressource purgee, redemandee** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 (200 octets 65)` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `CLOSE_RES_FILE` |   |   |
| `OPEN_RES_FILE` |   |   |
| `GET_RESOURCE` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `HPURGE, purge` | poignee vide | poignee vide |
| `LOAD_RESOURCE` | poignee vide | 200 octets, le premier vaut 65 |
| `GET_RESOURCE` | une autre poignee ; celle du programme : poignee vide | la meme poignee : 200 octets, le premier vaut 65 |
| **3. La derniere ressource d'un fichier retiree** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 (200 octets 65)` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `UPDATE_RES_FILE` |   |   |
| `RMVE_RESOURCE` |   |   |
| `UPDATE_RES_FILE` | CONSTRAINT_ERROR |   |
| `CLOSE_RES_FILE` | CONSTRAINT_ERROR |   |
| `OPEN_RES_FILE` |   |   |
| `COUNT_RESOURCES` | 1 ressource(s) AAAA | 0 ressource(s) AAAA |
| **4. Un fichier de ressources ouvert deux fois** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 (200 octets 65)` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `UPDATE_RES_FILE` |   |   |
| `OPEN_RES_FILE du meme fichier` | un deuxieme chemin d'acces, une deuxieme carte | le meme fichier ouvert |
| `COUNT_RESOURCES` | 2 ressource(s) AAAA | 1 ressource(s) AAAA |
| **5. Un fichier qui n'a pas la forme d'un fichier de ressources** | | |
| `OPEN_RES_FILE 300 fois` | STORAGE_ERROR | 0 ouverture(s) acceptee(s) sur 300 |
| `CREATE_RES_FILE, OPEN_RES_FILE d'un vrai` |   |   |
| **6. Ce qui n'est pas une ressource, pas un fichier de ressources** | | |
| `GET_NAMED_RESOURCE( ICON, Inconnue )` | 256 octets, le premier vaut 254 | poignee nulle |
| `GET_IND_TYPE( 999 )` | autre chose | quatre caracteres nuls |
| `HOME_RES_FILE d'une poignee quelconque` | CONSTRAINT_ERROR | RES_NOT_FOUND |
| `GET_RESOURCE( ICON, disque )` | 256 octets, le premier vaut 254 | 256 octets, le premier vaut 254 |
| `CLOSE_RES_FILE d'un fichier ferme` | CONSTRAINT_ERROR | RES_F_NOT_FOUND |
| `GET_RESOURCE( ICON, disque )` | 256 octets, le premier vaut 254 | 256 octets, le premier vaut 254 |
| **7. Un volume plein** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 (200 octets 65)` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `UPDATE_RES_FILE` |   |   |
| `le volume est rempli` | 0 blocs libres | 0 blocs libres |
| `ADD_RESOURCE AAAA 2 (2400 octets)` | USE_ERROR | USE_ERROR |
| `CLOSE_RES_FILE` | USE_ERROR |   |
| `OPEN_RES_FILE` | END_ERROR |   |
| `COUNT_RESOURCES` | 2 ressource(s) AAAA | 1 ressource(s) AAAA |
| `GET_RESOURCE AAAA 1` | 200 octets, le premier vaut 65 | 200 octets, le premier vaut 65 |
| `GET_RESOURCE AAAA 2` | 2400 octets, le premier vaut 67 | poignee nulle |
| **8. Une ressource de taille nulle** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 3 (0 octet)` | CONSTRAINT_ERROR |   |
| `CLOSE_RES_FILE` |   |   |
| `OPEN_RES_FILE` |   |   |
| `COUNT_RESOURCES` | 1 ressource(s) AAAA | 1 ressource(s) AAAA |
| `GET_RESOURCE AAAA 3` | CONSTRAINT_ERROR | 0 octet |
| **9. Les noms** | | |
| `CREATE_RES_FILE, OPEN_RES_FILE` |   |   |
| `ADD_RESOURCE AAAA 1 "Bonjour", AAAA 2 "Salut"` |   |   |
| `CLOSE_RES_FILE` |   |   |
| `OPEN_RES_FILE` |   |   |
| `GET_NAMED_RESOURCE( AAAA, "SALUT  " )` | poignee nulle | AAAA 2, nom "Salut     " |
| `GET_RES_INFO de AAAA 1` | AAAA 1, nom "          " | AAAA 1, nom "Bonjour   " |
| `SET_RES_INFO( AAAA 1, 7, "Adieu" )` |   |   |
| `CLOSE_RES_FILE` |   |   |
| `OPEN_RES_FILE` |   |   |
| `GET_NAMED_RESOURCE( AAAA, "bonjour" )` | poignee nulle | poignee nulle |
| `GET_NAMED_RESOURCE( AAAA, "ADIEU" )` | poignee nulle | AAAA 7, nom "Adieu     " |
| `ADD_RESOURCE d'un nom de 256 caracteres` | accepte | CONSTRAINT_ERROR |

## 6j.13 La régression

Les applications reconstruites, sur les sources finales :
- **les 40 scénarios** : 37 « VIVANT » ; `arret`, `barres` et `refus` sortis par le code 0, leurs volumes cohérents ;
- **les persistances 2 à 7** : deux sessions chacune, code 0, volumes cohérents ; `essai_catalogue.sh` : 64 puis 11 contrôles ;
- la seule exception aux consoles est le `CONSTRAINT_ERROR` voulu de Bonjour (`application`, `multiprogramme`) : **aucune exception de `RESOURCES` n'est levée dans le Bureau, le chargeur ou les autres modules** ;
- **une ligne `RESSOURCES` de plus** : `essai_x11.sh`, pour un scénario qui finit sur le code 0, et les persistances passent le volume à `verifie_ressources.py -s` après `verifie_volume.py`. Le `Desktop` (avec les icônes et la liasse de Bonjour, relues à la seconde session de `persistance7`) et les parties ressources des applications posées sont cohérents, tassés et sans adresse ;
- **le `#Desktop` vide de `FA.xz`**, d'avant le lot, s'ouvre : il est lu comme un fichier vide, et récrit au nouveau format à sa première mise à jour (`liasse`, `persistance7`).

Les 347 captures ont été comparées pixel à pixel à celles du lot 6i (sa régression refaite sur une copie de la base). 44 diffèrent :
- l'heure de l'Horloge (29 : `accessoires`, `barres`, `multiprogramme`) ;
- les dates des fenêtres d'informations (11 : `infos`, `liasse`, `application`), et dans celles de Bonjour **sa taille : 1 259 octets au lieu de 1 220**. 35 octets sont le chemin de sa bibliothèque, plus long dans le clone que dans la copie de la base ; les 4 autres viennent de sa partie ressources : l'en-tête de la carte a 24 octets de plus, et le trou de 20 octets que laissait la première donnée d'un fichier neuf (de l'octet 269 à l'octet 288) n'y est plus ;
- **la mémoire libre de la fenêtre « À propos »** (3 : `menus`) : 15 193 Ko au lieu de 15 194. Les en-têtes des cartes (celle de la « ROM », celle du `Desktop`) ont chacun 24 octets de plus : assez pour passer sous un kilo-octet rond ;
- le trait d'insertion d'un champ de texte, pris à un autre instant de son clignotement (1 : `fichiers`, 16 pixels).

Les icônes des applications et de leurs documents, lues dans le `Desktop`, sont les mêmes au pixel près.

Le banc de `FILES` passe aussi (`essai_fichiers.sh`, 20 graines de 600 opérations) : `FILES` n'a reçu que `SAME_FILE`.

## 6j.14 Points à valider

Les décisions déjà prises (7 décembre 2026) sont dans le lot : les noms, les exceptions, `USE_ERROR` pour un fichier qui n'a pas la forme d'un fichier de ressources, `FILES.SAME_FILE`, les recherches qui rendent `null`, le format changé sans compatibilité, les blancs de fin, le nom vide, les 255 caractères, le premier des doubles, la limite de l'hôte pour les applications.

Restent à valider, les quatre premiers depuis le premier lot 6j :

1. **`SET_RES_ATTRS` et `SET_RES_INFO` marquent la carte à écrire.** Sur le Macintosh il faut appeler `ChangedResource` ensuite, ce qui récrit aussi la donnée.
2. **`UPDATE_RES_FILE` tasse toujours le fichier** et vide ses tampons (`FLUSH_FILE`). `MAP_COMPACT` n'est plus lu.
3. **`RELEASE_RESOURCE` d'une ressource de la « ROM » ne fait rien** et ne lève rien (sa poignée est commune) ; `DEVICES.CLOSE_DRIVER` l'appelle pour un pilote.
4. **`SET_RES_LOAD( FALSE )` fait rendre une poignée vide** par `GET_RESOURCE` (elle rendait `null`), comme sur le Macintosh. Personne ne s'en sert encore.
5. **`GET_RES_INFO` coupe sans erreur un nom plus long que le paramètre `NAME`.** L'autre choix serait `CONSTRAINT_ERROR` ; le Bureau donne aujourd'hui 32 caractères pour le nom d'un pilote.
6. **L'ordre des refus** : `ADD_RESOURCE` lève `ADD_RES_FAILED` avant de regarder le nom ; `SET_RES_INFO` lève `RES_NOT_FOUND`, puis `RES_ATTR_ERR`, puis `CONSTRAINT_ERROR` pour un nom trop long.
7. **`SET_RES_ATTRS` d'une ressource protégée est accepté** (il faut bien pouvoir lever la protection) ; `SET_RES_INFO` et `CHANGED_RESOURCE` lèvent `RES_ATTR_ERR`.
8. **`WRITE_RESOURCE` d'une ressource d'un fichier en lecture seule, ou de la « ROM », ne fait rien et ne lève rien** (comme d'une ressource qui n'est pas modifiée). `RES_ATTR_ERR` serait plus sévère.
9. **`OFS_IN_NAME` passe de `SHORT` à `LONG`**, pour qu'un fichier puisse porter plus de 32 Ko de noms ; un élément de la carte garde 32 octets.

## 6j.15 Ce qui reste

- **Une application ne rattrape pas une exception de `RESOURCES` par son nom** (6j.4) : à régler avec le chargeur de TLALOC, comme `FILES.VOLOFFLINE`.
- **Le format du fichier de ressources dépend de GNAT**, comme celui du volume : la carte est l'image d'un `MAPS.OBJET` (56 octets d'en-tête, 32 par élément, dont 8 pour une poignée qui n'a pas de sens sur le disque). À reprendre avec les clauses de représentation du volume.
- Deux programmes qui ouvrent le même fichier de ressources ont chacun leur carte : sans danger en lecture, pas en écriture. Rien ne l'empêche.
- Les fichiers de ressources qu'une application a ouverts et pas fermés ne le sont pas à sa fin (seule sa partie ressources l'est, par le chargeur) : leurs chemins d'accès restent pris.
- `ROM_MAP_HDL` est déclaré dans la spécification avec son allocation (`MAPS.NEW_HANDLE( 36 )`) : chaque application, qui a sa copie de la spécification, alloue à son lancement une carte de 36 éléments qui ne sert pas. À déplacer dans le corps.
- `PROG_MAP` (globales de ressources) n'est lu nulle part ; `INIT_RESOURCES` et `RSRC_ZONE_INIT` sont vides ; `MAP_COMPACT` n'a plus d'emploi.
- La procédure d'avertissement de purge de `MEMORY` n'est toujours appelée par personne ; `RESOURCES` n'en a plus besoin.
- `ECRIT_CARTE` garde quatre tableaux sur la pile (15 octets par ressource) et `ADD_REF` deux copies de la carte : à revoir si un fichier devait porter des milliers de ressources. `UNIQUE_ID` relit les cartes pour chaque ID essayé ; `VALIDE` et `RETIRE_NOM` parcourent les références pour chaque nom.
- Une erreur du disque (`DEVICE_ERROR`) pendant que `UPDATE_RES_FILE` tasse laisse le fichier à moitié tassé ; un volume plein, non.
- Après une exception de `CLOSE_RES_FILE`, la variable de l'appelant n'est pas remise à « fermé » (6j.2).
