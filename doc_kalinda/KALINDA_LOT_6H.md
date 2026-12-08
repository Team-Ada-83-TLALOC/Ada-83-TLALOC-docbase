# KALINDA — Lot 6h : revue de `FILES`

Base : lot 6g (commit « revue de TEXT_EDIT faite », `8266d60`). Patch : `KALINDA_LOT_6H.patch` (`git diff -M --binary lot6g lot6h`), 13 fichiers (+2846 / −472 lignes).

Ce lot est en six documents :
- celui-ci : l'objet, les défauts trouvés et les règles nouvelles (6h.1 à 6h.9) ;
- `KALINDA_LOT_6H_SUITE.md` et `_SUITE_2.md` : les blocs de `kalinda.ads`, de `kalinda-files.adb` et de `kalinda-files-impl.adb` ;
- `KALINDA_LOT_6H_SUITE_3.md` et `_SUITE_4.md` : les blocs de `kalinda-files-impl-sync.adb`, `-btrees.adb`, `-caches.adb` et des scripts ;
- `KALINDA_LOT_6H_BANC.md` : le vérificateur de volume, le banc `essai_fichiers`, la régression, ce qui reste et les points à valider.

Les numéros de ligne se rapportent à l'état après le lot 6g. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6H.patch`. `kalinda-files-impl.adb` et `kalinda-files.adb` sont en CRLF, les autres sources en LF.

**Les applications sont à reconstruire** (`make_appli_x86_64_X11.sh`) : dans `kalinda.ads`, `INDEX` rend un `NATURAL` et `SET_INDEX` en prend un (6h.6). La table de saut de `FILES` ne change pas.

**Les volumes existants restent lisibles** : le format du disque ne change pas, et `FA.xz` est le même. Au montage, la valence de la Corbeille est recomptée (6h.9).

## Le plan de la revue

| Lot | Objet |
|---|---|
| 6a | `MEMORY` |
| 6b à 6f | `DRAW` : régions, tracé, polygones et arcs, transferts, texte, polices, curseur, ports |
| 6g | `TEXT_EDIT` |
| **6h** (ce lot) | `FILES` |

## Objet

`FILES` avait été corrigé au fil des lots 2 à 5, défaut après défaut, quand le Bureau butait dessus. Cette revue le reprend en entier, avec un banc qui l'exerce au hasard contre un modèle et un programme qui contrôle l'image du volume. La casse des noms est réglée comme convenu : **les noms ne distinguent plus la casse, sans changer le format du disque**.

Les défauts les plus graves n'apparaissaient qu'à la longue ou dans des cas que le Bureau évite :
- un bloc de contrôle de fichier n'était jamais rendu : la **256e ouverture** depuis le montage d'un volume levait `CONSTRAINT_ERROR` ;
- un volume dont le **catalogue** avait grandi au-delà de trois extensions **ne se remontait plus** ;
- deux chemins d'accès ouverts sur le même fichier gardaient chacun leur fin et leurs extensions : le dernier fermé écrasait au catalogue ce que l'autre avait alloué ;
- `SET_F_INFO` écrivait la valence et l'identificateur que l'appelant avait lus plus tôt ;
- sur un volume plein, une allocation ou une insertion au catalogue s'arrêtait en route.

| | Lot 6g | Lot 6h |
|---|---|---|
| Casse des noms | « Lettre » et « LETTRE » sont deux éléments | un seul : trouvé dans toute casse, rendu comme il a été écrit ; un nom égal à la casse près est refusé (6h.1) |
| Blocs de contrôle (FCB) | jamais rendus : 255 ouvertures par montage ; deux chaînes perdues par ouverture | rendus à la fermeture et repris ; au-delà de 255 fichiers ouverts, `USE_ERROR` (6h.2) |
| Fichier qui n'est pas ouvert | `CONSTRAINT_ERROR` (`CLOSE`, lecture, écriture…) ou sans contrôle | `STATUS_ERROR` partout (6h.2) |
| `OPEN` refusé | le bloc de contrôle pris d'avance était perdu pour le volume | rien n'est pris avant d'avoir trouvé le fichier (6h.2) |
| Deux chemins d'accès sur un fichier | chacun sa fin, ses extensions et ses pages de cache | un seul état partagé, un seul cache (6h.3, 6h.4) |
| Cache | pages repérées par le bloc de contrôle ; une page reprise pouvait passer pour le bloc demandé | pages repérées par le bloc du disque (6h.4) |
| Volume plein | allocation arrêtée en route, compte des blocs libres faux ; insertion au catalogue à moitié faite | `USE_ERROR` avant de rien changer (6h.5) |
| Montage | le catalogue ouvert avant l'arbre des extensions : échec si le catalogue a plus de trois extensions | l'arbre des extensions d'abord (6h.5) |
| Tige de l'arbre des extensions | table de 42 tiges, 672 octets : plus que le bloc | 31 tiges, 502 octets avec l'en-tête (6h.5) |
| Marque | `INDEX` lève `CONSTRAINT_ERROR` au début du fichier ; `SET_INDEX` ne peut pas y revenir, et alloue des blocs au-delà de la fin | de 0 à la fin ; au-delà, rien n'est alloué avant l'écriture (6h.6) |
| `SET_SIZE` plus court | les blocs restent au fichier, la marque reste au-delà de la fin | les blocs sont rendus au volume, les marques ramenées à la fin (6h.6) |
| `FLUSH_VOL` | n'écrit ni les pages des fichiers ouverts ni leur catalogue | écrit tout : le disque est cohérent (6h.7) |
| `CLOSE` | le catalogue changé reste en cache | un fichier modifié fait écrire le volume ; sa date de modification est posée (6h.7) |
| `UNMOUNT` | le cache (67 Ko), la table des blocs de contrôle et une tâche perdus à chaque fois | rendus ; une seule tâche par numéro de volume (6h.7) |
| Volume éjecté | les opérations lisaient ou écrivaient le disque présent dans le lecteur ; `FLUSH_VOL` y écrivait une carte déjà libérée | `VOLOFFLINE` ; `FLUSH_VOL` ne fait rien (6h.7) |
| Exception sous le verrou du volume | le verrou restait pris (`FLUSH_VOL`, `UNMOUNT`, `OFFLINE`, `EJECT`) | toujours rendu (6h.7) |
| Écriture par un chemin `IN_FILE` | acceptée | `MODE_ERROR` (6h.8) |
| `SET_F_INFO` | écrit tout le `FINFO`, valence et identificateur compris | garde le genre, la valence et l'identificateur du catalogue (6h.8) |
| `SET_CAT_INFO` | pour un dossier : `CONSTRAINT_ERROR` ; pour un fichier : écrit les longueurs sans les extensions | les indicateurs, rien d'autre (6h.8) |
| `RENAME` d'un fichier ouvert | le bloc de contrôle garde l'ancien nom : `DELETE` ne trouve plus le fichier | le nom suit (6h.8) |
| `RENAME` avec ou sans « # » de tête | accepté : le contenu ne se voit plus | `NAME_ERROR` pour un fichier (6h.8) |
| `DELETE` d'un fichier ouvert sous « #NOM » | détruit l'élément « NOM » | détruit l'élément ouvert (6h.8) |
| `CREATE`, `CAT_MOVE` vers un dossier détruit | élément orphelin, puis `LEAFNOTFOUND` | `NAME_ERROR` (6h.9) |
| `CREATE( "" )` | crée un élément sans nom | `NAME_ERROR` (6h.9) |
| Corbeille vide | valence 1 | valence 0 ; recomptée au montage (6h.9) |
| Console | 4 lignes à chaque écriture du volume, 5 à chaque montage | plus rien |

![FILES au lot 6g et au lot 6h (programme demo6h), le vérificateur de volume, le banc essai_fichiers](KALINDA_LOT_6H.png)

## 6h.1 La casse des noms

**La règle.** Dans un dossier, deux noms ne peuvent pas être égaux à la casse près. Un nom donné dans n'importe quelle casse désigne l'élément, et `FILES` rend toujours le nom tel qu'il a été écrit à la création ou au dernier `RENAME` (`GET_CAT_INFO`, l'énumération). C'est ce que faisait HFS.

- `MAJUSCULE` donne la majuscule d'une lettre, lettres accentuées du Latin-1 comprises (codes 224 à 254, sauf 247) : « été » et « ÉTÉ » sont le même nom. Les accents, eux, comptent : « ete » est un autre nom.
- `MEME_NOM` compare deux noms à la casse près.
- `CHERCHE_NOM` cherche un nom dans un dossier. Elle essaie d'abord la clé exacte, par le B-arbre, comme avant. Si elle manque, elle parcourt les éléments du dossier (`BTNEXT`) et compare à la casse près. Le nom trouvé remplace le nom demandé.

**Le format ne change pas.** Les clés du catalogue restent classées par code de caractère : un volume ancien se lit tel quel, et l'énumération d'un dossier reste dans l'ordre des codes (les majuscules avant les minuscules). Le prix est le parcours du dossier quand la clé exacte manque, donc à chaque création : quelques dizaines de `BTNEXT` pour un dossier ordinaire.

**Un volume ancien** peut porter deux noms égaux à la casse près. Ils restent tous deux accessibles par leur nom exact, que `CHERCHE_NOM` essaie d'abord. `verifie_volume.py` les signale (6h.10).

**Où la règle s'applique.**
- `TRANSLATE` : c'est par elle que passent toutes les opérations par nom. L'ancien corps devient `PARCOURT_CHEMIN` ; `TRANSLATE` l'appelle, puis passe le nom final à `CHERCHE_NOM`. Les dossiers intermédiaires d'un chemin y passent aussi, par `GET_CAT_INFO`.
- `CREATE` : son contrôle « le nom existe-t-il ? » reçoit le nom déjà ramené à celui de l'élément existant, et lève `USE_ERROR`.
- `RENAME` : le nouveau nom est cherché à la casse près. S'il n'est pris que par l'élément lui-même, c'est sa casse que l'on change, et c'est permis.
- `CAT_MOVE` : le nom est cherché à la casse près dans le dossier d'arrivée.
- `VOLNAMED` : le nom d'un volume aussi (« disque_1:Lettre »).

**`TRANSLATE` contrôle aussi** ce que chaque opération supposait : un chemin vide ou un nom vide lève `NAME_ERROR` (`CREATE( "" )` créait un élément sans nom), un volume qui n'est pas monté aussi, un volume éjecté lève `VOLOFFLINE` (6h.7).

## 6h.2 Les blocs de contrôle de fichier

Chaque fichier ouvert a un bloc de contrôle (FCB) dans une table attachée au volume. `ALLOCENQUEUEFCB` savait reprendre un bloc de la liste libre (`FREE_FCB_IDX`), mais rien n'y mettait jamais un bloc : `DEQUEUE_FREE_FCB` le sortait seulement de la liste des fichiers ouverts. La table grandissait donc d'un bloc par ouverture, deux par montage pour les arbres, et à la 256e l'indice sortait de son type : `CONSTRAINT_ERROR`. Une session un peu longue y arrivait.

- **`LIBERE_FCB`** remplace `DEQUEUE_FREE_FCB` : le bloc quitte la liste des fichiers ouverts, ses indicateurs sont remis à zéro et il rejoint la liste libre. `CLOSE` et la fermeture d'un arbre l'appellent.
- **`ALLOCENQUEUEFCB`** lève `USE_ERROR` s'il faudrait un 256e bloc (trop de fichiers ouverts à la fois).
- **L'indicateur `OPENED`** du bloc dit qu'il est en service. **`CONTROLE_FICHIER`** s'y fie : un `FILE_TYPE` de volume nul, d'un volume démonté ou dont le bloc a été rendu lève `STATUS_ERROR`. Toutes les opérations sur un fichier ouvert commencent par là. Avant, `CLOSE`, `SET_SIZE`, les lectures et les écritures d'un fichier fermé levaient `CONSTRAINT_ERROR` (l'indice du volume nul).
- **`SYNC_OPEN`** est remis dans l'ordre : le fichier est cherché d'abord, sans rien prendre. Avant, le bloc était pris en premier ; sur un refus il sortait de la liste des fichiers ouverts sans revenir dans celle des blocs libres : chaque ouverture manquée en perdait un, jusqu'à l'épuisement de la table (vérifié : `IS_OPEN` répondait bien faux après le refus, seul le bloc était perdu).
- **Les deux chaînes** d'un fichier ouvert (son nom complet et ses options, rendus par `NAME` et `FORM`) n'étaient jamais libérées. Elles sont maintenant allouées dans la zone du système, avant de toucher à la table des blocs de contrôle (une allocation peut la déplacer), et rendues par `CLOSE`.

Les blocs étant repris, une page de cache ne peut plus être repérée par son bloc de contrôle : c'est l'objet de 6h.4.

## 6h.3 Plusieurs chemins d'accès sur un fichier

Rien n'empêche d'ouvrir deux fois le même fichier, et `OPEN_RES_FILE` ne regarde pas si le fichier de ressources l'est déjà. Chaque bloc de contrôle gardait sa fin logique, sa fin physique et son triplet d'extensions, lus au catalogue à l'ouverture et réécrits à la fermeture. Si l'un des chemins allongeait le fichier, l'autre, fermé après lui, remettait au catalogue l'ancienne fin et les anciennes extensions : les blocs alloués restaient marqués occupés sans appartenir à personne, et la fin du fichier était perdue.

**La règle** : tous les chemins d'accès d'un fichier voient le même état.
- `PARTAGE` recopie la fin logique, la fin physique, les extensions et l'état « modifié » d'un bloc de contrôle dans les autres blocs ouverts sur le même fichier. `SYNC_ALLOCATE`, `ALLONGE` et `SYNC_SET_SIZE` l'appellent.
- `SYNC_OPEN` prend l'état d'un chemin déjà ouvert plutôt que celui du catalogue, qui n'est peut-être pas à jour.
- La marque reste propre à chaque chemin.
- Le cache est commun (6h.4) : ce qu'un chemin écrit, l'autre le lit.

Un chemin `IN_FILE` ne peut pas écrire (6h.8). Détruire ou déplacer un fichier ouvert reste refusé (`USE_ERROR`) ; `DELETE( FILE )` est refusé si un autre chemin l'ouvre, et le fichier reste alors ouvert (il était fermé avant le refus).

## 6h.4 Le cache

Une page du cache était repérée par le fichier ouvert (son bloc de contrôle) et le numéro du bloc dans le fichier. Trois défauts en venaient :
- deux chemins sur un même fichier avaient chacun leurs pages pour le même bloc du disque ;
- il fallait oublier les pages d'un fichier à sa fermeture (`OUBLIE`), faute de quoi le fichier suivant à reprendre le bloc de contrôle lisait les blocs du premier ;
- `GETNEWPAGE` validait la page qu'il reprenait avant qu'elle soit remplie. Elle portait encore son ancienne identité, et la recherche faite juste après pouvait la prendre pour le bloc demandé. Tant que les blocs de contrôle n'étaient pas repris, le cas était rare ; avec 6h.2 il devenait courant.

**Les pages sont maintenant repérées par le bloc logique du disque** (`BLOC_DISQUE`).
- `INPUT` et `OUTPUT` traduisent d'abord le bloc du fichier en bloc du disque (`FLOB_TO_LOB`). Cette traduction peut lire l'arbre des extensions par le même cache ; elle est finie avant que l'on touche aux pages. Il n'y a donc plus d'appel imbriqué dans `GETPAGE`, et le code qui s'en gardait disparaît.
- `GETNEWPAGE` rend la page invalide ; l'appelant la valide une fois remplie.
- `OUBLIE` disparaît. `FLUSH` écrit toutes les pages modifiées : une page n'est plus à un fichier.
- La traduction refuse un bloc au-delà de la fin physique (`DEVICE_ERROR`). Elle rendait un numéro sans valeur, et levait `CONSTRAINT_ERROR` pour un fichier sans bloc.

Le coût : la traduction se fait à chaque accès, et non plus seulement quand la page manque. Elle parcourt le triplet du bloc de contrôle ; au-delà de trois extensions, elle cherche dans l'arbre des extensions.

## 6h.5 L'allocation, le volume plein, les arbres

**`SYNC_ALLOCATE`.**
- Elle contrôle d'abord le nombre de blocs libres. S'il n'y en a pas assez pour des groupes entiers (4 blocs pour un fichier, 22 pour un arbre), elle se contente du strict nécessaire ; s'il n'y en a pas assez pour lui, `USE_ERROR`, sans rien allouer. Avant, elle allouait ce qu'elle trouvait puis levait l'exception, sans retirer les blocs pris du compte des blocs libres.
- Chaque bloc pris est retiré du compte au moment où il est marqué.
- Avant d'ouvrir un nouveau triplet dans l'arbre des extensions, elle y réserve un nœud (`BTRESERVE`) : l'arbre grandit à ce moment, pas au milieu d'une insertion. Si cela échoue (cas rare : l'arbre des extensions ne peut pas dépasser son propre triplet), `ABANDON` laisse au fichier ce qui est alloué, tout reste cohérent, et `USE_ERROR`.
- Un triplet vide n'est plus ajouté à l'arbre.

**`BTRESERVE`** (B-arbres) assure qu'il reste assez de nœuds pour un nombre d'insertions : chacune peut scinder un nœud par niveau et hausser la racine. Elle compte les blocs du fichier de l'arbre pas encore utilisés, puis les nœuds libérés, et agrandit le fichier s'il le faut. Sur un volume plein, elle lève `USE_ERROR` et l'arbre n'a pas changé. `SYNC_CREATE`, `SYNC_RENAME` et `SYNC_CAT_MOVE` l'appellent avant leur première modification. Avant, une insertion qui manquait de place après avoir scindé une feuille laissait la moitié de la feuille hors de l'arbre.

**La table des tiges.** `STEMELTCOUNT` divisait la place d'un bloc par `STEMELT'SIZE`. Pour l'arbre des extensions, GNAT donne à ce type 96 bits de valeur, mais 128 bits à chaque composant de la table (la clé est alignée sur 8 octets). La table comptait donc 42 tiges de 16 octets, soit 672 octets : un nœud tige ne tenait pas dans son bloc de 512 octets, et ses tiges au-delà de la 31e n'étaient pas écrites. Il fallait plus de 31 feuilles dans l'arbre des extensions pour le voir ; le banc n'y arrive pas. La taille est maintenant celle d'un composant, prise sur un tableau de deux tiges : 31 tiges pour l'arbre des extensions, 11 pour le catalogue (inchangé). La place des tiges dans le bloc ne change pas. `BTOPEN` lève `INTERNALEXCEPTION` si un nœud dépasse un bloc.

**L'ordre au montage.** `MOUNT` ouvrait l'arbre du catalogue, puis celui des extensions. Or ouvrir le catalogue le fait parcourir (`REPARE_PREC`), et ses blocs au-delà de son triplet se cherchent dans l'arbre des extensions, pas encore ouvert. Un volume dont le catalogue avait plus de trois extensions ne se montait plus. L'arbre des extensions, qui ne dépasse jamais son triplet, est maintenant ouvert le premier. Le banc a trouvé ce défaut (6h.11).

## 6h.6 La marque et la taille

**La marque** est un décalage en octets depuis le début du fichier : 0 au début, `SIZE` à la fin. `INDEX` et `SET_INDEX` étaient déclarés en `POSITIVE` : `INDEX` levait `CONSTRAINT_ERROR` sur un fichier qu'on venait d'ouvrir, et `SET_INDEX` ne pouvait pas revenir au début (une note de `OPEN_RES_FILE` le relevait). Ils sont en `NATURAL`. Les appels existants, qui passent tous des valeurs positives, ne changent pas de sens.

**Au-delà de la fin**, `SET_INDEX` pose la marque sans rien allouer ; `RESOURCES` s'en sert pour un fichier neuf. L'écriture qui suit allonge le fichier (`ALLONGE`) ; les octets du trou sont indéfinis. Avant, chaque `SET_INDEX` au-delà de la fin allouait `TO − fin` octets de plus, sans regarder la fin physique.

**`SET_SIZE`.**
- Plus long : `ALLONGE` alloue ce qui manque à la fin physique. Sur un volume plein, `USE_ERROR`, rien n'a changé.
- Plus court : `RACCOURCIT` rend au volume les blocs au-delà de la nouvelle fin, arrondie au groupe d'allocation, comme `SetEOF`. Elle prend les triplets de l'arbre des extensions du dernier au premier : un triplet tout entier au-delà de la fin quitte l'arbre, celui qui porte la nouvelle fin est coupé ; puis elle coupe le triplet du bloc de contrôle.
- Les marques de tous les chemins d'accès du fichier qui dépassent la nouvelle fin y sont ramenées.

Une écriture n'appelle plus `SET_SIZE` mais `ALLONGE` : elle n'a pas à ramener les marques des autres chemins.

## 6h.7 Le volume : `FLUSH_VOL`, `CLOSE`, `UNMOUNT`, l'éjection

**`REPORTE_AU_CATALOGUE`** porte la fin logique, la fin physique et les extensions d'un fichier ouvert et modifié dans son enregistrement fichier, et la date dans son enregistrement bureau (la date de modification d'un fichier n'était jamais posée). C'était le seul fait de `CLOSE`.

**`FLUSH_VOL`** (`SYNC_FLUSH`) écrit maintenant, dans l'ordre : le catalogue de tous les fichiers ouverts et modifiés, toutes les pages modifiées du cache, l'enregistrement de volume, la carte des blocs. Avant, elle n'écrivait que les pages des deux arbres : après un `FLUSH_VOL`, un arrêt avec un fichier ouvert laissait sur le disque des blocs marqués occupés et absents du catalogue. Le banc finit une graine sur trois ainsi, fichiers ouverts, et l'image doit être cohérente.

**`CLOSE`** d'un fichier modifié écrit le volume (`SYNC_FLUSH`), puis rend le bloc de contrôle. Avant, le catalogue changé restait en cache, et la carte n'était pas écrite. `CLOSE` d'un fichier seulement lu n'écrit rien. `FLUSH_FILE` écrit le volume aussi.

**`UNMOUNT`** rend le cache et la table des blocs de contrôle ; la poignée nulle dit que le numéro de volume est libre. La tâche qui sert de verrou au volume est gardée d'un montage à l'autre (`MOUNT` en créait une à chaque fois, jamais finie).

**Un volume éjecté** a ses arbres fermés et sa carte rendue. Les opérations n'en tenaient pas compte : elles lisaient par des arbres fermés, donc le disque présent dans le lecteur, et `FLUSH_VOL` écrivait sur ce disque une carte déjà libérée. **`EN_LIGNE`** lève maintenant `VOLOFFLINE` (l'exception existait dans la spécification, jamais levée) ; `TRANSLATE` et les opérations sur un fichier ouvert l'appellent. `FLUSH_VOL` d'un volume éjecté ne fait rien. Le Bureau et Standard File regardent déjà `IS_OFFLINE` avant d'aller sur un volume.

**Le verrou du volume.** `FLUSH_VOL`, `UNMOUNT`, `OFFLINE` et `EJECT` n'avaient pas de traitement d'exception : une erreur du pilote laissait le volume verrouillé, et l'appel suivant attendait sans fin. Les opérations sur un fichier ouvert avaient un traitement qui rendait le verrou même quand il n'était pas pris. Toutes suivent maintenant le même schéma : les contrôles, le verrou, l'opération dans un bloc qui le rend.

## 6h.8 Les informations, les noms, les modes

**`SET_F_INFO`** écrivait le `FINFO` de l'appelant en entier. Or ce `FINFO` vient d'un `GET_F_INFO` plus ancien : une valence lue avant une création dans le dossier, écrite après, défaisait le compte. Et un identificateur faux passait au catalogue. `SET_F_INFO` relit maintenant l'enregistrement et garde ce que `FILES` tient : le genre, la valence, l'identificateur. Un `FINFO` de l'autre genre lève `USE_ERROR`.

**`SET_CAT_INFO`** écrit les indicateurs, rien d'autre. Pour un dossier, elle cherchait un enregistrement fichier avec l'identificateur de fichier d'un dossier : `CONSTRAINT_ERROR`. Pour un fichier, elle écrivait les longueurs données sans toucher aux extensions.

**`RENAME`.**
- Les chemins d'accès ouverts sur le fichier prennent le nouveau nom. Le bloc de contrôle gardait l'ancien : `DELETE( FILE )` ne trouvait plus le fichier.
- Le « # » de tête dit quelle partie de l'enregistrement fichier porte le contenu (ressources avec, données sans). Renommer « Lettre » en « #Lettre », ou l'inverse, faisait paraître le fichier vide. Pour un fichier, c'est maintenant `NAME_ERROR`. Le Bureau renomme « NOM » et « #NOM » séparément, et n'est pas concerné.

**`DELETE( FILE )`** retirait le « # » du nom d'un fichier ouvert sous « #NOM », et détruisait donc l'élément « NOM », un autre fichier. Elle détruit l'élément ouvert.

**Les modes.** Une écriture, `SET_SIZE` ou `ALLOCATE` par un chemin `IN_FILE` lève `MODE_ERROR`. La lecture par un chemin `OUT_FILE` reste permise.

## 6h.9 Les dossiers

- **Un dossier détruit.** `CREATE( ":x", D )` ou `CAT_MOVE` vers `D`, quand `D` est la référence d'un dossier détruit depuis, inséraient l'élément puis levaient `LEAFNOTFOUND` en mettant à jour la valence : l'élément restait, sans parent. `SYNC_CREATE` et `SYNC_CAT_MOVE` cherchent d'abord le lien remontant du dossier : `NAME_ERROR`.
- **La Corbeille.** `FORMAT` lui donnait une valence de 1 alors qu'elle est vide ; tous les volumes existants ont donc une Corbeille dont la valence dépasse de 1 son contenu. `FORMAT` écrit 0, et `MOUNT` recompte (`RECOMPTE_CORBEILLE`). Le Bureau ne se sert pas de la valence, il compte lui-même.
- **Les traces.** Les neuf lignes écrites sur la console à chaque montage et à chaque écriture du volume sont retirées (`MOUNT amap…`, `SYNC_FLUSH blokmap…`). Le message d'un compte de blocs libres recompté au montage reste.

Les blocs sont dans `KALINDA_LOT_6H_SUITE.md` à `KALINDA_LOT_6H_SUITE_4.md`.
