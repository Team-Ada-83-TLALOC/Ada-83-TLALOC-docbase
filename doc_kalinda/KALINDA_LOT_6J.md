# KALINDA — Lot 6j : revue de `RESOURCES` (lot refait : exceptions et noms)

Base : lot 6i (le dépôt à jour, commit « fignolages DRAW », `3ab4b47`). Patch : `KALINDA_LOT_6J.patch` (`git diff -M --binary lot6i lot6j`), 11 fichiers (+3345 / −932 lignes).

**Ce lot remplace le lot 6j livré le 7 décembre 2026**, qui n'a pas été appliqué : son patch et ses cinq textes sont caducs. Il en reprend toute la revue, et y met les deux décisions de Vincent (`KALINDA_LOT_6K_PREPARATION.md`) :
- **des exceptions** à la place de `RES_ERROR` et de ses codes (6j.4) ;
- **les noms de ressources**, tenus comme dans la version Pascal de 2009 (6j.5).

Le lot tient en cinq documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les petits blocs ;
- `KALINDA_LOT_6J_MODULE_1.md` à `_3.md` : la partie récrite du corps de `RESOURCES`, en entier ;
- `KALINDA_LOT_6J_BANC.md` : le banc, le vérificateur, les mutations, la démonstration avant et après, la régression, les points à valider.

Les numéros de ligne se rapportent à l'état après le lot 6i. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6J.patch`. `kalinda-resources-impl.adb`, `kalinda-files.adb` et `kalinda-files-impl.adb` sont en CRLF ; `kalinda.ads`, le banc et les scripts en LF.

**Les applications sont à reconstruire** (`make_appli_x86_64_X11.sh`) : `kalinda.ads` change (une entrée dans `FILES`, des exceptions et des champs dans `RESOURCES`). Les entrées existantes gardent leur numéro ; `RESOURCES` n'en gagne pas.

**Le format du fichier de ressources change, sans compatibilité** (6j.3), comme convenu : la carte a un en-tête plus grand, et le bloc des noms la suit. Le seul fichier d'avant qui se lise encore est un fichier resté vide depuis sa création, parce qu'il n'a pas de pointeur de carte : c'est le cas du `#Desktop` que porte `FA.xz`, qui n'est donc pas à refaire.

## Méthode

Celle des lots 6a à 6h : lecture du module, un banc hors système qui l'exerce seul, au hasard, contre un modèle (`scripts/essai_ressources.sh`), un contrôle du fichier de ressources lu du dehors (`scripts/verifie_ressources.py`), la correction jusqu'à ce que le banc passe, des mutations pour vérifier que le banc voit les erreurs, puis la régression complète.

Le corps de `RESOURCES` a deux parties : les données et la table de la « ROM » (2 200 lignes, où ne changent que l'en-tête et les décalages de nom) et les routines (1 130 lignes avant le lot, 1 590 après). Presque toutes les routines avaient un défaut ; elles sont récrites d'un seul tenant, comme le corps de `TEXT_EDIT` au lot 6g. `ADD_REF` et le cœur de `RMVE_RESOURCE` (lot 4c) sont repris, avec le nom en plus.

## 6j.1 Ce que la revue a trouvé

La colonne « avant » est ce que fait le lot 6i ; les lignes marquées D sont montrées par la démonstration (`KALINDA_LOT_6J_BANC.md`, et la planche).

| | Défaut | Avant | Depuis le lot 6j |
|---|---|---|---|
| 1 D | **Une ressource purgeable modifiée pouvait être perdue.** `MEMORY` n'avertit pas d'une purge ; `CHANGED_RESOURCE` laissait la poignée purgeable | purgée avant sa mise à jour, elle était écrite avec une taille nulle : `CONSTRAINT_ERROR` à la fermeture, et la ressource illisible ensuite | `CHANGED_RESOURCE` rend la poignée non purgeable ; l'écriture lui rend son état si l'attribut `RES_PURGEABLE` le dit. Une poignée vide n'est jamais écrite |
| 2 D | Une ressource purgée n'était pas rechargée dans sa poignée | `GET_RESOURCE` allouait une autre poignée (celle du programme restait vide, l'ancienne était perdue) ; `LOAD_RESOURCE` ne faisait rien | la poignée du programme est regarnie ; `LOAD_RESOURCE` charge |
| 3 D | Retirer la dernière ressource d'un fichier | `UPDATE_RES_FILE` et `CLOSE_RES_FILE` levaient `CONSTRAINT_ERROR` (lecture d'un élément qui n'existe pas) ; la ressource revenait à la réouverture | la carte vide est celle d'un fichier neuf |
| 4 D | `OPEN_RES_FILE` d'un fichier déjà ouvert | deux cartes pour un fichier : les ressources comptées deux fois, deux mises à jour qui s'écrasent | le `FILE_TYPE` déjà ouvert est rendu, le fichier courant ne change pas (`OpenResFile`) |
| 5 D | Un fichier qui n'a pas la forme d'un fichier de ressources | la carte était lue sans contrôle (`STORAGE_ERROR`, ou pire) et le fichier restait ouvert : un bloc de contrôle perdu à chaque essai | `USE_ERROR` (ou `END_ERROR` s'il est trop court), le fichier refermé, rien de changé |
| 6 D | Une poignée qui n'est pas une ressource, un fichier qui n'est pas un fichier de ressources ouvert | les paramètres de sortie des recherches n'étaient pas rendus : `CONSTRAINT_ERROR` ; une poignée nulle désignait la première ressource pas encore chargée | la routine ne fait rien et lève `RES_NOT_FOUND` ou `RES_F_NOT_FOUND` (6j.4) |
| 7 D | **Un volume plein détruisait le fichier.** `ADD_RESOURCE` écrivait la donnée à la place de la carte, qui n'était récrite qu'à la mise à jour | `ADD_RESOURCE` refusé laissait une référence sans donnée ; la fermeture échouait, le fichier restait ouvert et n'était plus lisible (`END_ERROR`) | la carte du fichier reste valide jusqu'à ce que la nouvelle soit écrite (6j.3) ; une opération refusée faute de place ne change rien |
| 8 D | Une ressource de taille nulle | `CONSTRAINT_ERROR` (`FILES` n'écrit pas zéro octet), la carte déjà modifiée | écrite et relue |
| 9 | La carte, bloc relogeable, était passée par référence à des routines qui allouent (`LOAD_RES_BODY( HMAP, HMAP.all.all.T( IR ) )`) | la poignée de la ressource chargée pouvait être rangée à l'ancienne adresse de la carte | les routines internes reçoivent la carte et un indice ; un bloc est verrouillé le temps d'une lecture ou d'une écriture |
| 10 | La carte de la « ROM » est commune à tous les programmes, mais ses poignées étaient prises dans la zone du programme qui demandait la ressource le premier | après la fin de ce programme, la carte gardait une poignée de sa zone détruite | toujours dans la zone du système |
| 11 D | **Les noms de ressources n'étaient pas tenus** : `ADD_RESOURCE` ignorait le nom, `GET_RES_INFO` ne le rendait pas, `SET_RES_INFO` était vide | `GET_NAMED_RESOURCE` rendait la première ressource du type dans la « ROM », quel que soit le nom | les noms sont rangés dans un bloc de chaînes à la suite de la carte, et cherchés sans la casse (6j.5) |
| 12 | `SET_RES_INFO`, `SET_RES_PURGE`, `COMPACT_RES_FILE` étaient vides | l'ID ne changeait pas ; la place d'une ressource retirée ou qui avait grandi n'était jamais rendue | `SET_RES_INFO` change l'ID et le nom ; `UPDATE_RES_FILE` tasse le fichier ; `SET_RES_PURGE` reste vide, sans objet (défaut 1) |
| 13 | `COUNT_TYPES` et `GET_IND_TYPE` partaient du fichier courant, `COUNT_RESOURCES` du plus récent | des comptes qui ne se correspondaient pas ; `GET_IND_TYPE` hors de l'intervalle ne rendait rien ; une liste allouée pour compter | tous les fichiers ouverts, sans allocation ; quatre caractères nuls hors de l'intervalle |
| 14 | `SIZE_RESOURCE` | 0 pour une ressource purgée ; lecture d'un fichier pour une ressource de la « ROM » | la taille du fichier, ou de la « ROM » |
| 15 | Les attributs `RES_LOCKED`, `RES_PURGEABLE` n'étaient appliqués qu'au préchargement ; `RES_SYS_HEAP` seulement à la « ROM » ; une ressource préchargée n'était pas marquée ressource ; `RES_PROTECTED` et `MAP_READ_ONLY` n'étaient pas lus | | appliqués à chaque chargement ; une ressource protégée, un fichier en lecture seule et la « ROM » ne se modifient pas |
| 16 | La carte était écrite avec ses adresses (poignées, chaînage), le fichier ouvert et les indicateurs de modification | des octets différents d'une session à l'autre pour un même contenu | une image sans adresse ; `scripts/verifie_ressources.py` le contrôle |
| 17 | `CLOSE_RES_FILE` d'un fichier fermé cherchait la carte dont le fichier était « fermé » | selon la mémoire, celle de la « ROM » (le champ n'était pas initialisé) | la carte de la « ROM » n'est jamais rendue pour un fichier : `RES_F_NOT_FOUND` |

Ce qui n'était **pas** un défaut : `RELEASE_RESOURCE` annulait bien la poignée dans la carte (le paramètre `in out` de `DISPOS_HANDLE` était l'élément de la carte lui-même). `ADD_REF`, `RMVE_RESOURCE` et `UNIQUE_ID` (lot 4c) étaient justes, au cas de la carte vide près.

**La question de la passation** (« une ressource purgeable modifiée peut-elle être perdue ? ») : oui, c'est le défaut 1. Il n'y a pas besoin de la procédure d'avertissement de purge de `MEMORY` pour le corriger.

## 6j.2 Les règles depuis le lot 6j

**La carte** (`MAPS.OBJET`) d'un fichier de ressources :
- `T( 1 .. NT )` sont les types, `T( NT + 1 .. N )` les références ; `NT = E.FIRST_RES_REF - 1`. Une carte vide a `N = 0` et `E.FIRST_RES_REF = 2`, comme celle d'un fichier neuf : on passe par `NB_TYPES` et `NB_ELTS`, jamais par `T'LAST` ;
- les références d'un type sont contiguës (`I_FIRST_REF .. I_LAST_REF`), dans l'ordre des types ; un type nouveau va après les autres, une ressource nouvelle après celles de son type ;
- c'est un bloc relogeable qui n'est pas verrouillé : on ne garde ni renommage ni référence à un de ses éléments à travers un appel qui alloue. Les routines internes reçoivent `( HMAP, R )` ;
- les cartes d'un programme sont chaînées de la plus récente (`TOP_MAP`) à celle de la « ROM », commune à tous.

**Les recherches** :
- `GET_RESOURCE` et `GET_NAMED_RESOURCE` cherchent du fichier courant vers la « ROM » ; `COUNT_RESOURCES`, `GET_IND_RESOURCE`, `COUNT_TYPES`, `GET_IND_TYPE` et `UNIQUE_ID` portent sur tous les fichiers ouverts, du plus récent à la « ROM » ;
- **une recherche qui ne trouve rien rend `null`** (`GET_RESOURCE`, `GET_IND_RESOURCE`, `GET_NAMED_RESOURCE`) : le Bureau, le chargeur et les autres modules s'en servent, à 29 endroits, pour savoir si une ressource existe. C'est le seul cas où un échec ne lève pas d'exception ;
- une routine qui reçoit une poignée la cherche dans toutes les cartes du programme (`CHERCHE_REF`) ;
- `USE_RES_FILE` d'un fichier fermé choisit la « ROM » ; `CUR_RES_FILE` rend alors un fichier fermé. C'est ce que fait le Bureau pour remettre le fichier courant d'avant, et ce n'est pas une erreur.

**Le chargement** :
- `SET_RES_LOAD( FALSE )` : `GET_RESOURCE` rend une poignée vide (elle rendait `null`), que `LOAD_RESOURCE` garnira ;
- une ressource de la « ROM » n'est pas libérée par `RELEASE_RESOURCE` : sa poignée sert à tous les programmes. L'appel est sans effet, et ce n'est pas une erreur (`DEVICES.CLOSE_DRIVER` le fait pour un pilote) ;
- `RELEASE_RESOURCE` perd les modifications non écrites ; `DETACH_RESOURCE` refuse une ressource modifiée (`DetachResource`).

**Les erreurs** :
- ce sont des **exceptions** (6j.4). Une opération refusée ne change rien : la carte, le fichier et la poignée sont comme avant ;
- les exceptions de `FILES` (`USE_ERROR` pour un volume plein, `NAME_ERROR` pour un fichier absent) et `STORAGE_ERROR` sont propagées, et l'opération est défaite de même ;
- `OPEN_RES_FILE` d'un fichier qui n'a pas la forme d'un fichier de ressources lève `USE_ERROR` (`END_ERROR` s'il est trop court). Ce sont les exceptions que le chargeur de segments attend déjà d'un programme sans partie ressources ;
- `CLOSE_RES_FILE` ferme toujours un fichier de ressources. Si la mise à jour échoue, le fichier est fermé dans l'état de sa dernière mise à jour et l'exception est propagée. **La variable de l'appelant garde alors son ancienne valeur** (un paramètre `in out` copié n'est pas rendu quand une exception sort) : elle ne désigne plus un fichier ouvert, et `FILES` la refuse (`STATUS_ERROR`).

## 6j.3 Le fichier, et sa mise à jour

**Le format.** L'en-tête à l'octet 0, le pointeur de carte à l'octet 257 (« RMAP », l'octet de la carte, son nombre d'éléments), les données à partir de l'octet 269, chacune précédée de sa taille, puis la carte, puis **le bloc des noms**, qui finit le fichier. C'est la disposition de 2009. Trois choses changent par rapport au lot 4b :
- l'en-tête de la carte porte le bloc des noms (`NAMES`, `NAMES_SIZE`) et l'en-tête de fichier la taille de ce bloc dans le fichier (`NAMES_LENGTH`) : avec la disposition de GNAT, l'en-tête passe de 32 à 56 octets ; un élément garde 32 octets, `OFS_IN_NAME` y devient un `LONG` ;
- le bloc des noms suit la carte ;
- **un fichier neuf a un pointeur**, et sa carte vide est à l'octet 269 (elle était à l'octet 257, sans pointeur). Un fichier sans pointeur est lu comme un fichier vide, sans lire sa carte : c'est un fichier d'avant ce lot resté vide.

**L'ordre des écritures.** Avant, une donnée ajoutée était écrite **à la place de la carte**, qui n'était récrite plus loin qu'à la mise à jour : entre les deux, le pointeur désignait des données. Une exception dans l'intervalle (un volume plein) laissait un fichier illisible.

Depuis le lot 6j :
- **une donnée nouvelle, ou qui a grandi, est écrite à la fin du fichier**, après la carte et les noms qui y sont. Le fichier reste lisible avec son ancienne carte ;
- **`UPDATE_RES_FILE`** écrit d'abord les ressources modifiées (à leur place si elles y tiennent, sinon à la fin), puis `ECRIT_CARTE` :
  1. calcule la place finale de chaque donnée, dans l'ordre du fichier, et la taille finale. Si le fichier doit grandir, il le fait à ce moment (`SET_SIZE`) : **c'est le seul endroit où un volume plein peut l'arrêter**, et rien n'a encore été touché ;
  2. fait glisser les données vers le bas pour fermer les trous (ceux des ressources retirées ou déplacées, l'ancienne carte et ses noms), écrit la carte à leur suite, puis les noms, puis le pointeur, et coupe le fichier.

  Après une mise à jour, le fichier n'a donc pas de trou : `269 + les données + la carte + les noms` est sa taille. C'est ce que `COMPACT_RES_FILE`, resté vide, devait faire ; l'indicateur `MAP_COMPACT` n'a plus d'emploi.
- **La carte écrite est une image sans adresse** : poignées, chaînage et bloc des noms nuls, fichier fermé, indicateurs `RES_CHANGED` et `MAP_CHANGED` à faux. Elle est écrite en une fois, depuis le bloc verrouillé, puis ces champs sont remis.
- Si `CLOSE_RES_FILE` ne peut pas mettre à jour, ce qui avait été ajouté après la carte et les noms du fichier est rendu au volume.

## 6j.4 Les exceptions

`RESOURCES` déclare cinq exceptions, qui portent les noms des codes de `ResError` (Inside Macintosh I-138). Il n'y a ni fonction `RES_ERROR`, ni code, ni champ dans les globales de ressources.

| Exception | Levée quand | Par |
|---|---|---|
| `RES_NOT_FOUND` | la poignée donnée n'est pas une ressource du programme (ou elle est nulle) | `LOAD_RESOURCE`, `RELEASE_RESOURCE`, `DETACH_RESOURCE`, `HOME_RES_FILE`, `GET_RES_INFO`, `GET_RES_ATTRS`, `SIZE_RESOURCE`, `SET_RES_INFO`, `SET_RES_ATTRS`, `CHANGED_RESOURCE`, `RMVE_RESOURCE`, `WRITE_RESOURCE` |
| `RES_F_NOT_FOUND` | le fichier donné n'est pas un fichier de ressources ouvert par le programme | `CLOSE_RES_FILE`, `UPDATE_RES_FILE`, `GET_RES_FILE_ATTRS`, `SET_RES_FILE_ATTRS` ; `USE_RES_FILE` d'un fichier **ouvert** qui n'en est pas un |
| `ADD_RES_FAILED` | la poignée est nulle, vide ou déjà une ressource ; le fichier courant est la « ROM » ou en lecture seule | `ADD_RESOURCE` |
| `RMV_RES_FAILED` | la ressource est dans la « ROM », dans un fichier en lecture seule, ou protégée | `RMVE_RESOURCE` |
| `RES_ATTR_ERR` | un attribut interdit l'opération : la « ROM », un fichier en lecture seule (`MAP_READ_ONLY`), une ressource protégée (`RES_PROTECTED`) | `CHANGED_RESOURCE` (aussi pour une poignée vide), `SET_RES_INFO`, `SET_RES_ATTRS` (une ressource protégée garde ses attributs modifiables, pour pouvoir lever la protection) ; `DETACH_RESOURCE` d'une ressource modifiée et pas encore écrite |

S'y ajoute `CONSTRAINT_ERROR` pour un nom de plus de 255 caractères (`ADD_RESOURCE`, `SET_RES_INFO`).

Ce qui **n'est pas** une erreur, et ne lève rien : une recherche qui ne trouve rien (`null`), `USE_RES_FILE` d'un fichier fermé (la « ROM »), `RELEASE_RESOURCE` d'une ressource de la « ROM », `WRITE_RESOURCE` d'une ressource qui n'est pas modifiée, ou d'un fichier en lecture seule (rien n'est écrit).

**Les appelants du système** ont été relus un à un (les 29 recherches, et les appels par poignée ou par fichier du Bureau, du chargeur et de `DEVICES`) : aucun ne comptait sur le silence d'un refus, et aucun n'a eu à changer. Les fermetures du Bureau et du chargeur sont gardées par `IS_OPEN` ; `HOME_RES_FILE` n'est appelée que sur une poignée que `GET_RESOURCE` vient de rendre non nulle ; le chargeur rattrape déjà `NAME_ERROR`, `USE_ERROR` et `END_ERROR` autour de `OPEN_RES_FILE`.

**Une limite de l'hôte, pour les applications.** Une application est une bibliothèque liée avec sa propre copie de `kalinda.ads` : ses exceptions `RESOURCES.RES_NOT_FOUND`… ne sont pas celles du système. Une exception de `RESOURCES` levée par le système traverse bien la table de saut, mais dans une application elle n'est rattrapée que par `when others`, pas par son nom (essai fait à part, sur un programme construit comme `make_appli`). C'est déjà le cas de `FILES.VOLOFFLINE` ; les exceptions de `IO_EXCEPTIONS` et les exceptions prédéfinies passent, parce que le runtime GNAT est partagé. Le Bureau, le chargeur et les bancs, liés au système, les rattrapent par leur nom. Décision de Vincent (7 décembre 2026) : on l'accepte pour l'instant, c'est une particularité de l'hôte à régler avec TLALOC ; le guide des applications le dit.

## 6j.5 Les noms

Le modèle est la version Pascal de 2009 (`Resources_Corps.p`) : la cartographie y finit par un bloc de chaînes de style Pascal, `AddRef` y range le nom et note son décalage dans la référence, `GetNamedResource` y cherche.

**En mémoire.** La carte d'Ada est une table d'éléments (`MEMORY.TABLES`) : elle ne peut pas porter d'octets libres à sa suite. Le bloc des noms est donc une seconde poignée, attachée à la carte :
- `E.NAMES` (une `MEMORY.HDL`, `null` si le bloc est vide) et `E.NAMES_SIZE` (ses octets) ;
- le bloc est une suite de chaînes : un octet de longueur, puis les caractères ;
- `T( R ).OFS_IN_NAME` est le rang dans le bloc de l'octet de longueur du nom de la référence `R`, à partir de 0, ou −1 si elle n'a pas de nom ;
- **chaque chaîne du bloc appartient à une référence et une seule**. Un nom retiré est ôté du bloc, les suivants glissent à sa place, et leurs décalages sont corrigés (`RETIRE_NOM`). En 2009, `RmveResource` laissait le nom : le bloc ne faisait que grandir.

**Les règles**, décidées le 7 décembre 2026 :
- un nom est rangé **sans ses blancs de fin** (`GET_RES_INFO` le rend complété à blanc : l'appelant ne pourrait pas les distinguer) ;
- un nom vide ou tout à blanc veut dire **« pas de nom »** ; `SET_RES_INFO` avec un tel nom ôte le sien à la ressource ;
- **255 caractères au plus** ; au-delà, `CONSTRAINT_ERROR`, et rien n'est changé ;
- les noms se comparent **sans la casse**, lettres accentuées du Latin-1 comprises : c'est la règle des noms de fichiers depuis le lot 6h (en 2009 : `RelString( …, 0, 1 )`) ;
- deux ressources peuvent porter le même nom : `GET_NAMED_RESOURCE` rend **la première**, dans l'ordre de la recherche (le fichier courant d'abord, puis l'ordre de la carte) ;
- les ressources de la « ROM » n'ont pas de nom (leur table portait `OFS_IN_NAME => 0`, qui désignerait le premier nom d'un bloc : elle porte −1).

**Les routines** :
- `ADD_REF` reprend son paramètre `NAME` : le nom est rangé à la fin du bloc, puis la référence est ajoutée ; si la carte ne peut pas grandir, le nom est retiré ;
- `RMVE_RESOURCE` ôte le nom avec la référence ;
- `SET_RES_INFO` range le nouveau nom à la fin, puis ôte l'ancien : si la place manque (`STORAGE_ERROR`), rien n'est changé. Le même nom, caractère pour caractère, ne touche pas au bloc. (La routine de 2009 avait deux défauts : le sens de la copie quand les longueurs étaient égales, et la taille de ce qui suit le nom.)
- `GET_RES_INFO` rend le nom complété à blanc, **coupé s'il est plus long que le paramètre** ;
- `GET_NAMED_RESOURCE` cherche comme `GET_RESOURCE`, du fichier courant vers la « ROM » ; un nom vide, à blanc ou de plus de 255 caractères ne trouve rien ;
- à l'ouverture, le bloc est lu et contrôlé (`VALIDE`) : des chaînes non vides qui le remplissent exactement, chacune désignée une fois ; sinon `USE_ERROR`.

## 6j.6 L'interface

| Entrée | Numéro | Rôle |
|---|---|---|
| `FILES.SAME_FILE( F1, F2 ) return BOOLEAN` | 44 | vrai si les deux chemins d'accès, ouverts, sont sur la même partie du même fichier |

`SAME_FILE` est ce qu'il faut à `OPEN_RES_FILE` pour reconnaître un fichier déjà ouvert : un `FILE_TYPE` désigne un chemin d'accès, et deux chemins sur un même fichier sont différents. `FILES` seul connaît l'identificateur du fichier.

`RESOURCES` garde ses 32 entrées (0 à 31) et leurs profils. Sa spécification gagne les cinq exceptions ; sa partie privée, les champs des noms.

## 6j.7 Les blocs

### `src/api/kalinda.ads`

`SAME_FILE` dans `FILES` :

`src/api/kalinda.ads`, ligne 1515 après le lot 6i. **Ancre :** `function VOLOF ( FILE :FILE_TYPE ) return VOLUME;`

Bloc à remplacer :
```ada
  function  VOLOF                       ( FILE :FILE_TYPE )                                         return VOLUME;  --| DONNE LE VOLUME SUR LEQUEL EST LE FICHIER ACCEDE
```
Bloc à insérer :
```ada
  function  VOLOF                       ( FILE :FILE_TYPE )                                         return VOLUME;  --| DONNE LE VOLUME SUR LEQUEL EST LE FICHIER ACCEDE
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| LOT 6J : VRAI SI LES DEUX CHEMINS D'ACCES, OUVERTS, SONT SUR LA MEME PARTIE DU MEME FICHIER
```


Les exceptions de `RESOURCES` :

`src/api/kalinda.ads`, ligne 1719 après le lot 6i. **Ancre :** `subtype RES_IDX is SHORT range 1..SHORT'LAST; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                    --  LOT 6J : LES EXCEPTIONS DE RESOURCES (LES CODES DE ResError, INSIDE MACINTOSH I-138). UNE OPERATION REFUSEE NE CHANGE RIEN

  RES_NOT_FOUND                         : exception;         --| resNotFound : LA POIGNEE DONNEE N'EST PAS UNE RESSOURCE
  RES_F_NOT_FOUND                       : exception;         --| resFNotFound : LE FICHIER DONNE N'EST PAS UN FICHIER DE RESSOURCES OUVERT PAR LE PROGRAMME
  ADD_RES_FAILED                        : exception;         --| addResFailed : ADD_RESOURCE REFUSE (POIGNEE NULLE, VIDE OU DEJA RESSOURCE ; FICHIER COURANT "ROM" OU EN LECTURE SEULE)
  RMV_RES_FAILED                        : exception;         --| rmvResFailed : RMVE_RESOURCE REFUSE ("ROM", FICHIER EN LECTURE SEULE, RESSOURCE PROTEGEE)
  RES_ATTR_ERR                          : exception;         --| resAttrErr : UN ATTRIBUT INTERDIT L'OPERATION

```


Le décalage du nom dans une référence, la taille du bloc des noms dans l'en-tête de fichier, le bloc des noms dans l'en-tête de la carte :

`src/api/kalinda.ads`, ligne 1806 après le lot 6i. **Ancre :** `OFS_IN_NAME : SHORT;`

Bloc à remplacer :
```ada
                                            OFS_IN_NAME     : SHORT;  --| L'INDICE DE L'OCTET DE LONGUEUR DE LA CHAINE
```
Bloc à insérer :
```ada
                                            OFS_IN_NAME     : LONG;  --| LOT 6J : LE RANG, DANS LE BLOC DES NOMS, DE L'OCTET DE LONGUEUR DU NOM (A PARTIR DE 0) ; -1 SANS NOM
```


`src/api/kalinda.ads`, ligne 1820 après le lot 6i. **Ancre :** `MAP_LAST : SHORT;`

Bloc à remplacer :
```ada
                                          MAP_LAST          : SHORT;  --| PERMET DE RELIRE LE MAPS.OBJET
```
Bloc à insérer :
```ada
                                          MAP_LAST          : SHORT;  --| PERMET DE RELIRE LE MAPS.OBJET
                                          NAMES_LENGTH      : LONG;  --| LOT 6J : LES OCTETS DU BLOC DES NOMS DANS LE FICHIER, A LA SUITE DE LA CARTE
```


`src/api/kalinda.ads`, ligne 1829 après le lot 6i. **Ancre :** `FIRST_RES_REF : SHORT;`

Bloc à remplacer :
```ada
                                          FIRST_RES_REF     : SHORT;  --| INDICE MAP_ELTS DU PREMIER RES_REF (APRES LES RES_TYP NORMALEMENT)
```
Bloc à insérer :
```ada
                                          FIRST_RES_REF     : SHORT;  --| INDICE MAP_ELTS DU PREMIER RES_REF (APRES LES RES_TYP NORMALEMENT)
                                          NAMES             : MEMORY.HDL;  --| LOT 6J : LE BLOC DES NOMS, DES CHAINES DE STYLE PASCAL A LA SUITE (NULL S'IL EST VIDE)
                                          NAMES_SIZE        : LONG;  --| LOT 6J : SES OCTETS
```


Les globales de ressources d'un programme ne changent pas.

### `src/api_bdy/kalinda-files.adb`

`src/api_bdy/kalinda-files.adb`, ligne 8 après le lot 6i. **Ancre :** `subtype FILES_TOC is DISPATCH.TOC ( 0..43 );`

Bloc à remplacer :
```ada
  subtype FILES_TOC is DISPATCH.TOC ( 0..43 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FILES
```
Bloc à insérer :
```ada
  subtype FILES_TOC is DISPATCH.TOC ( 0..44 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FILES
```


`src/api_bdy/kalinda-files.adb`, ligne 540 après le lot 6i. **Ancre :** `pragma INLINE( SET_CAT_INFO );`

Bloc à remplacer :
```ada
pragma INLINE( SET_CAT_INFO );
```
Bloc à insérer :
```ada
pragma INLINE( SET_CAT_INFO );
--|#################################################################################################
--|                 FUNCTION SAME_FILE                      (44)
function SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_SAME_FILE ); for JMP_SAME_FILE use at JMP_TBL( 44 );

begin return JMP_SAME_FILE ( F1, F2 ); end SAME_FILE;
pragma INLINE( SAME_FILE );
```


### `src/impl_sys/kalinda-files-impl.adb`

`src/impl_sys/kalinda-files-impl.adb`, lignes 78–81 après le lot 6i. **Ancre :** `THE_CATINFO :CATINFO );`

Bloc à remplacer :
```ada
                                          THE_CATINFO :CATINFO );


  FILES_TOC                   :constant DISPATCH.TOC ( 0..43 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
                                          THE_CATINFO :CATINFO );
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| (44) LOT 6J


  FILES_TOC                   :constant DISPATCH.TOC ( 0..44 ) := (  --| TABLE DE SAUT
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 110 après le lot 6i. **Ancre :** `GET_CAT_INFO'ADDRESS, SET_CAT_INFO'ADDRESS`

Bloc à remplacer :
```ada
                              GET_CAT_INFO'ADDRESS,                   SET_CAT_INFO'ADDRESS
```
Bloc à insérer :
```ada
                              GET_CAT_INFO'ADDRESS,                   SET_CAT_INFO'ADDRESS,
                                                  -- 44 (LOT 6J)
                              SAME_FILE'ADDRESS
```


`SAME_FILE`, après `VOLOF` :

`src/impl_sys/kalinda-files-impl.adb`, ligne 1918 après le lot 6i. **Ancre :** `------------------------------------------------------------------------------------------ (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                                                  ---------
          function                                SAME_FILE                               ( F1, F2 :FILE_TYPE )
                                                                                          return BOOLEAN
is                                                           --| LOT 6J : DEUX CHEMINS D'ACCES OUVERTS SUR LA MEME PARTIE
begin                                                        --| (DONNEES OU RESSOURCES) DU MEME FICHIER. FAUX SI L'UN DES
  if F1.VOL = NO_VOLUME or else F1.VOL /= F2.VOL or else VOLS."="( VCB( F1.VOL ).HVOL, null ) then  --| DEUX N'EST PAS OUVERT. OPEN_RES_FILE S'EN SERT POUR NE PAS
    return FALSE;                                            --| OUVRIR DEUX FOIS UN FICHIER DE RESSOURCES
  end if;
  if NATURAL( F1.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( F1.VOL ).HVOL )
     or else NATURAL( F2.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( F1.VOL ).HVOL ) then
    return FALSE;
  end if;
  return VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).FLAGS( OPENED )
     and then VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).FLAGS( OPENED )
     and then VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).IFIL = VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).IFIL
     and then VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).DATAFORK = VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).DATAFORK;

end       SAME_FILE;
          --------------------------------------------------------------------------------------------------------------


```


### `src/impl_sys/kalinda-resources-impl.adb`

Le début du corps, et l'en-tête de la « ROM » :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 1 après le lot 6i. **Ancre :** `with SYSTEM, UNCHECKED_CONVERSION;`

Bloc à remplacer :
```ada
with SYSTEM, UNCHECKED_CONVERSION;
```
Bloc à insérer :
```ada
with SYSTEM, UNCHECKED_CONVERSION, IO_EXCEPTIONS;
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 171 après le lot 6i. **Ancre :** `ROM_HEADER : constant RES_FILE_HEADER := ( IDX_DATA => 100, IDX_MAP => 100, MAP_LAST => 2 `

Bloc à remplacer :
```ada
  ROM_HEADER        : constant RES_FILE_HEADER    := ( IDX_DATA => 100, IDX_MAP => 100, MAP_LAST => 2 );
```
Bloc à insérer :
```ada
  ROM_HEADER        : constant RES_FILE_HEADER    := ( IDX_DATA => 100, IDX_MAP => 100, MAP_LAST => 2, NAMES_LENGTH => 0 );
```


**Les routines** : tout ce qui est entre la ligne `--  INITIALIZATION` qui suit la constante `RMAP` (ligne 1989 après le lot 6i) et le `begin` du corps du paquetage (ligne 3125) est remplacé par le texte des documents `KALINDA_LOT_6J_MODULE_1.md` à `_3.md`. Les données de la « ROM », avant, ne changent pas.

Dans l'initialisation du paquetage (la carte de la « ROM ») : la taille du bloc des noms dans la copie d'en-tête ; un fichier fermé (le champ n'était pas initialisé) et un bloc des noms vide ;

`src/impl_sys/kalinda-resources-impl.adb`, ligne 3130 après le lot 6i. **Ancre :** `MAP_LAST => 36`

Bloc à remplacer :
```ada
                    MAP_LAST  => 36
```
Bloc à insérer :
```ada
                    MAP_LAST  => 36,
                    NAMES_LENGTH        => 0
```


`src/impl_sys/kalinda-resources-impl.adb`, ligne 3135 après le lot 6i. **Ancre :** `ROM_MAP_HDL.all.all.NEXT := null;`

Bloc à remplacer :
```ada
  ROM_MAP_HDL.all.all.NEXT    := null;
```
Bloc à insérer :
```ada
  ROM_MAP_HDL.all.all.NEXT    := null;
  ROM_MAP_HDL.all.all.E.R_FILE := SYS_RES_FILE;              --| LOT 6J : UN FICHIER FERME (LE CHAMP N'ETAIT PAS INITIALISE)
  ROM_MAP_HDL.all.all.E.NAMES := null;                       --| LOT 6J : LES RESSOURCES DE LA "ROM" N'ONT PAS DE NOM
  ROM_MAP_HDL.all.all.E.NAMES_SIZE := 0;
```


et, dans chacune des 28 références de la table, `OFS_IN_NAME => 0,` devient `OFS_IN_NAME => -1,` (lignes 3181 à 3371 après le lot 6i, de sept en sept) ; la première :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 3181 après le lot 6i. **Ancre :** `OFS_IN_NAME => 0,`

Bloc à remplacer :
```ada
                    OFS_IN_NAME         => 0,
```
Bloc à insérer :
```ada
                    OFS_IN_NAME         => -1,
```


### Les scripts

- `scripts/essai_ressources.sh`, `scripts/verifie_ressources.py`, `src/essais/essai_ressources.adb` : le banc et le vérificateur (nouveaux) ;
- `scripts/verifie_volume.py` : il peut rendre le contenu des fichiers au vérificateur des ressources (`recolte`) ;
- `scripts/essai_x11.sh` : un scénario qui finit sur le code 0 écrit une ligne `RESSOURCES` après la ligne `VOLUME` ;
- `.gitignore` : `essai_ressources_x86_64_X11`.

### `doc/KALINDA_APPLICATIONS.md`

Un paragraphe « Ressources » est ajouté à la section 1 (dans le patch) : les recherches, les exceptions et la limite de l'hôte, les noms, ce qui est refusé, la règle de la ressource modifiée, la mise à jour.

La suite : `KALINDA_LOT_6J_MODULE_1.md` (le corps), `KALINDA_LOT_6J_BANC.md` (les essais et les points à valider).
