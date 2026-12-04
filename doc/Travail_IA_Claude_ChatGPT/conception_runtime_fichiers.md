# Runtime des fichiers (SEQUENTIAL_IO, DIRECT_IO, TEXT_IO) : note de conception

*1er décembre 2026, après le lot 70 (1 265 PASSED sur T1 et T2). Lot 71. Note validée le 1er décembre avec une remarque (un FLOAT occupe 4 octets dans un fichier, § 3) ; réalisation au § 8.*

## 1. Constat

Sur la campagne du lot 70, les tests ce* qui n'aboutissent pas se répartissent ainsi :

| Verdict | Tests | Remarque |
|---|---:|---|
| EXEC_EXCEPTION | 17 | surtout STATUS_ERROR |
| FAILED | 15 | |
| NON_APPLICABLE | 22 | légitimes : le mode demandé est permis (`CREATE WITH MODE IN_FILE ALLOWED`…), COUNT'LAST trop grand pour ce3413b |
| NON_SUBSTITUE | 14 | macros ACVC (`$NAME`, `$ILLEGAL_EXTERNAL_FILE_NAME1`…) non substituées par le harnais (§ 6) |
| RETIRE | 17 | retirés de l'ACVC |

Les « environ 80 » de la passation comptaient tout cela. Il y a **32 échecs réels**.

## 2. Causes

1. **Taille d'un élément.** SEQUENTIAL_IO et DIRECT_IO lisent et écrivent `ELEMENT_TYPE'SIZE / 8` octets. C'est 0 octet pour BOOLEAN (`'SIZE` = 1), et 4 octets pour FLOAT, alors qu'un FLOAT est rangé en double (8 octets) : la valeur relue est fausse (ce2201c, ce2201i, ce2401e, ce2107g).
2. **Fichiers temporaires** (CREATE avec un nom nul, LRM 14.2.1(3)). L'appel système refuse le nom vide. `CREATE` n'ouvre rien et ne lève rien, et l'opération suivante lève STATUS_ERROR. C'est la famille la plus nombreuse : ce2107c/d/h/l, ce2108a/c, ce2109a/b, ce2204c/d, ce2404b, ce2407b, ce2409b, ce2410b. TEXT_IO les gère depuis le lot 37 ; SEQUENTIAL_IO et DIRECT_IO, non.
3. **Exceptions manquantes.**
   - `CREATE` et `OPEN` qui échouent n'ouvrent rien, sans lever NAME_ERROR (ce2110c : `OPEN` d'un fichier détruit « réussit »).
   - DIRECT_IO ne lève pas STATUS_ERROR sur un fichier déjà ouvert ; `CLOSE` et `DELETE` ne la lèvent pas sur un fichier non ouvert (ce2102b/l/m).
4. **RESET vers OUT_FILE** (SEQUENTIAL_IO) : l'écriture doit recommencer au début du fichier, sans que l'ancien contenu survive au-delà (LRM 14.2.1(15)). TEXT_IO le fait déjà, en fermant puis recréant le fichier.
5. **Expanseur : `X'ADDRESS` d'un objet ou d'un paramètre de type accès.** Il rendait l'adresse de l'objet désigné (déréférence), et non celle de la variable (LRM 13.7.2). Avec un accès nul, c'était une segmentation. `READ` et `WRITE` d'un élément d'accès passent par `ITEM'ADDRESS` (ce2201k, ce2401b).
6. **TEXT_IO : `RESET` du fichier d'entrée ou de sortie par défaut** vers un autre mode doit lever MODE_ERROR (AI-00048, ce3102h).
7. **Harnais : tests en paire.** ce2108b lit le fichier laissé par ce2108a, ce2108d celui de ce2108c, et de même e/f, g/h, ce3112a/b, ce3112c/d. Le harnais exécutait chaque test dans son propre répertoire, et dans un ordre quelconque.

## 3. Proposition

- **Taille d'un élément** (`OCTETS`, dans chaque corps) : la cellule d'un élément, c'est-à-dire le pas d'un tableau de deux éléments (`PAIRE'SIZE / 2`), quand elle ne dépasse pas un mot de 64 bits ; au-delà, `ELEMENT_TYPE'SIZE` arrondi à l'octet.
  - Le pas suffirait seul pour les petits éléments : 1 octet pour BOOLEAN, 8 pour FLOAT, inchangé pour CHARACTER, INTEGER et les accès.
  - Pour les grands, il ajouterait le remplissage d'alignement final. Le format des fichiers de TLALOC changerait alors : `parse.bin` (21 328 octets) est lu comme un seul GRMR_TBL_RECORD. La règle laisse ces formats inchangés (SECTOR, tables de la grammaire, DIANA_TABLE_TYPE).
- **Fichiers temporaires** : `APPELS_SYSTEME.NOM_TEMPORAIRE` engendre un nom libre (`TLALOC_TMPF_<n>.tmp`) dans le répertoire courant.
  - Le compteur est commun à toutes les instances (il est hors des corps copiés), et un nom déjà pris par un fichier existant est sauté.
  - Le préfixe est distinct de celui de TEXT_IO, dont le compteur est à part.
  - Le fichier temporaire est détruit à `CLOSE` (et par `DELETE`).
- **Exceptions** (LRM 14.2.1) :
  - STATUS_ERROR sur un fichier déjà ouvert (`CREATE`, `OPEN`) et sur un fichier non ouvert (toutes les autres opérations, `CLOSE` et `DELETE` compris) ;
  - NAME_ERROR quand le fichier externe ne peut être créé ou ouvert, ou que le nom dépasse 256 caractères ;
  - USE_ERROR sur une écriture incomplète.
- **RESET** de SEQUENTIAL_IO vers OUT_FILE : fermer puis recréer le fichier, comme TEXT_IO. DIRECT_IO garde son contenu et revient à l'index 1.
- **Partie privée** des deux spécifications : `NAME_LEN` devient NATURAL (initialisé à 0), et le champ `IS_TEMP` s'ajoute.
- **Expanseur** (`CODE_OBJECT_ADDRESS`) : un objet ou un paramètre de type accès est une cellule, comme un scalaire. `'ADDRESS` rend donc l'adresse de la cellule, sans déréférence.
- **TEXT_IO.RESET** : MODE_ERROR si le fichier est le fichier de sortie par défaut et que le mode demandé n'est pas OUT_FILE, ou le fichier d'entrée par défaut et que le mode n'est pas IN_FILE.
- **Harnais** (`campagne_acvc.py`, hors dépôt) :
  - table `SUITES` des paires ;
  - le premier test d'une paire est lancé, puis le second est exécuté dans le répertoire de travail du premier, dans le même travail du pool ;
  - les autres tests ne changent pas.

**Format de livraison :** les corps de SEQUENTIAL_IO et de DIRECT_IO réécrits en modules entiers, comme au lot 69 ; le reste par ancres et blocs.

**Amorçage :** le T2 du lot 70 compile ce runtime. Il n'emploie que des constructions déjà compilées par copie (tableau d'un type formel, `'SIZE`). Les fichiers de TLALOC gardent leur format (§ 3, premier point).

## 4. Mesure du prototype

- Campagne T1 : 1 265 → **1 296** PASSED (+31), **0 perdu**.
  - Gagnés : ce2102b/l/m, ce2107c/d/g/h/l, ce2108a à ce2108d, ce2108f, ce2108h, ce2109a/b, ce2110c, ce2201c/i/k, ce2204c/d, ce2401b/e, ce2404b, ce2407b, ce2409b, ce2410b, ce3102h, ce3112b/d.
  - Parmi les ce*, ne reste en échec que ce3208a.
- Autocompilation : point fixe T2 = T3, 9 932 160 octets. TLALOC lit et écrit ses fichiers (pages DIANA, tables, exécutable) avec ce runtime.

## 5. Ce qui reste hors du lot

- **ce3208a** : un fichier fermé puis rouvert sous le même FILE_TYPE devrait rester le fichier de sortie par défaut, et lever MODE_ERROR s'il est rouvert en IN_FILE. Dans TEXT_IO, un FILE_TYPE n'est qu'un numéro d'entrée (SLOT) dans la table des états ; `CLOSE` libère cette entrée, et les copies (CURRENT_OUTPUT) gardent un numéro fermé. Suivre l'identité du fichier interne à travers `CLOSE` et `OPEN` demanderait de réserver l'entrée tant qu'une copie la désigne. Un seul test, pour une règle discutée.
- Destruction, à la fin du programme principal, d'un fichier temporaire resté ouvert : aucun test ne l'exige (ils ferment leurs fichiers). Il faudrait un point de sortie du programme dans le runtime.

## 6. Piste suivante : substitution des macros ACVC

96 tests de la campagne ne sont pas lancés, faute de substitution des macros : 14 ce*, environ 50 cd* (cd5* surtout), des c2*, c3*, c4*… La suite fournit `support/MACRO.DFS` (les noms et leur rôle) et `macrosub.ada`. Il faudrait :
- un fichier de valeurs propre à TLALOC (`$MAX_INT`, `$NAME`, `$BIG_ID1`…) ;
- la substitution par le harnais, au moment de copier le test.

Lot à part, qui ne touche pas au compilateur ; il fera aussi apparaître de nouveaux échecs.

## 7. Questions de validation

1. Les causes 1 à 6 et leurs corrections, dont la règle de taille d'un élément (cellule jusqu'à un mot, `'SIZE` arrondi au-delà) : d'accord ?
2. Corps de SEQUENTIAL_IO et de DIRECT_IO livrés en modules entiers, le reste par ancres : d'accord ?
3. Le harnais exécute les paires dans un même répertoire (modification de `campagne_acvc.py`, hors dépôt) : d'accord ?
4. Ensuite : la substitution des macros ACVC (§ 6), ou une autre direction ?

## 8. Réalisation (lot 71)

*Patch `lot71/lot71.patch` sur `68a0b16b`, blocs `lot71/lot71_blocs.md` (corps de SEQUENTIAL_IO et DIRECT_IO en modules entiers), témoins `claude/temoins_lot71.md`. 1 265 → **1 296** PASSED sur T1 et T2 (+31, 0 perdu), 132 témoins, point fixe 9 945 992 octets, `T_a` = `T_b` = T2t (le lot ne change pas le code produit de TLALOC), fasmg 9 955 352 octets en 21 passes. Commit local `7a81ec91`.*

- **Remarque de validation : un FLOAT occupe 4 octets dans un fichier.** Le choix du prototype (8 octets, la cellule) est remplacé. Un élément est un « flottant simple » quand `ELEMENT_TYPE'SIZE` = 32 et que sa cellule fait 64 bits (`EST_SIMPLE`). Mesuré sur FLOAT, `DIGITS` 5 ou 6, un dérivé de FLOAT : seuls ces types ont cette signature ; les fixes, `DURATION`, `DIGITS` 15, les entiers et les records ont `'SIZE` égal à la cellule, ou une cellule de 32 bits.
  - À l'écriture, le double est lu à l'adresse de l'élément (`APPELS_SYSTEME.LIRE_DOUBLE`), converti en motif IEEE simple (`EN_SIMPLE`, arrondi au plus proche, dénormalisés, infini hors étendue) et écrit sur 4 octets.
  - À la lecture, le motif est converti en double, exactement (`DE_SIMPLE` ; infini ou NaN : DATA_ERROR), puis rangé à l'adresse de l'élément (`ECRIRE_DOUBLE`).
  - Lecture et rangement à une adresse passent par les instructions indirectes `LIQ` et `SIQ`. MACHINE_CODE les admet désormais dans `ASM_OP_2` (`ASM_OPCODE_2` couvre `LVA` .. `SIA`).
  - Conséquence, voulue : un FLOAT qui n'est pas un nombre du modèle est relu arrondi à la simple précision, car TLALOC le calcule et le garde en double.
  - Limite : un type d'une autre sorte dont la clause de taille ferait `'SIZE` = 32 avec une cellule de 64 bits serait pris pour un flottant simple.
- Le reste comme au § 3 ; mesure inchangée (1 296 avec le FLOAT sur 4 comme sur 8 octets).
- Clauses d'adresse : vues en passant, elles ne sont gérées que pour superposer un entier à une variable du même cadre (`for X use at Y'ADDRESS`) ; flottant et fixe : `raise PROGRAM_ERROR` dans l'expanseur. C'est sans effet sur ce lot.
