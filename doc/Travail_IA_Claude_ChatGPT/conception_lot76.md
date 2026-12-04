# Lot 76 : noms d'unité de 255 caractères (note de conception)

*Suite du § 7.1 de `conception_lot73.md`. Six tests : c23003b/c/g/h/i/j.*

## 1. Le constat

Les six tests déclarent des unités de bibliothèque dont le nom a la longueur maximale d'une ligne, 255 caractères (`$BIG_ID1` … `$BIG_ID4`, avec `MAX_IN_LEN` = 255) :

- c23003b : paquetages et un corps de paquetage ;
- c23003c : procédures et fonctions ;
- c23003g et c23003h : paquetages et sous-programmes génériques ;
- c23003i et c23003j : instances de paquetages et de sous-programmes génériques.

Aucun ne déclare de sous-unité. Les programmes principaux ont des noms courts (`C23003B`…).

**Mesure.** J'ai produit les six tests avec la même règle de macros, mais `MAX_IN_LEN` = 249. Avec le T2 du lot 74, **les six passent** : compilation, BIND, CODE (TARGET_CODE) et exécution. Le frontal, l'expanseur, le lexer de TARGET_CODE et les noms LLIR de 255 caractères ne sont donc pas en cause. **Seuls les noms de fichiers le sont :**

| Compilateur | Échec | Cause |
|---|---|---|
| T1 (gnat) | CONSTRAINT_ERROR, `idl-idl_man.adb:354` | `STORE_SYM( "AAA…1.DCL" )` : un symbole porte sa longueur sur un octet, `CHARACTER'VAL( 259 )` |
| T2 | `include introuvable` (LEX_FAULT) | `AAA…1.FINC` fait 260 octets ; Linux limite un nom de fichier à 255 (NAME_MAX) |

Le T2 ne vérifie pas le `CHARACTER'VAL` et bute plus loin, sur l'inclusion. En fait, il n'écrit pas non plus le `.DCL` (§ 4 bis).

## 2. Proposition : une fonction unique `IDL.NOM_DE_FICHIER`

```ada
function  NOM_DE_FICHIER	( NOM :STRING )	return STRING;		--| lot 76 : base d'un nom de fichier de bibliotheque
```

**Règle.**

- Si `NOM'LENGTH <= 240`, elle rend `NOM` tel quel. C'est le cas de **toutes** les unités actuelles : aucun nom de fichier ne change, ni pour TLALOC ni pour la campagne.
- Sinon, elle rend les 234 premiers caractères, puis `'~'`, puis 5 caractères de hachage du nom entier : 240 caractères au total.

La fonction est **idempotente** (un résultat de 240 caractères se rend lui-même), ce qui permet de l'appliquer sans crainte à un nom déjà réduit.

**Bornes.**

- La plus longue extension, `.X86_64LFAS`, a 11 caractères : 240 + 11 = 251 ≤ 255.
- Pour `STORE_SYM`, le nom le plus long devient 240 + 4 = 244 ≤ 255.

**Hachage.** `H := ( H * 33 + CHARACTER'POS( C ) ) mod 33_554_393`, un nombre premier inférieur à 2**25. Le résultat s'écrit en 5 chiffres de base 32 (`0`..`9`, `A`..`V`).

- Les produits restent sous 2**31, donc gnat (T1, INTEGER sur 32 bits) et TLALOC calculent le même résultat.
- Deux noms longs ne coïncident que s'ils ont les mêmes 234 premiers caractères **et** le même hachage. Dans c23003b, `$BIG_ID1` et `$BIG_ID2` ne diffèrent que par leur dernier caractère : c'est le hachage qui les sépare.

**Séparateur.** `'~'`, retenu à la validation : il n'apparaît dans aucun identificateur, donc un nom réduit se reconnaît, et il ne peut pas coïncider avec un nom non réduit. Il passe sans difficulté dans un nom de fichier, dans une chaîne `include '…'` de fasmg comme de TARGET_CODE.LEX, et dans les scripts du harnais.

## 3. Sous-unités : une base définie de proche en proche

Le nom de fichier d'une sous-unité compose celui de ses parents : `P-S1-S2.SUB`. L'expanseur, qui inclut le `.FINC` d'une souche, part du nom de fichier de l'unité en cours (`XD_LIB_NAME` sans l'extension), pas de son nom logique. Pour que les deux côtés se rejoignent, la base se définit **de proche en proche** :

- base( U de bibliothèque ) = N( U ) ;
- base( S sous-unité de P ) = N( base( P ) & '-' & S ).

Ici, N désigne `NOM_DE_FICHIER`. Tant que les noms tiennent dans 240 caractères, c'est exactement le nom actuel. Aucun test ACVC n'exerce ce cas, mais la règle évite deux modèles. L'essai `sep1` le couvre (§ 7).

## 4. Sites à modifier

| Fichier | Site | Changement |
|---|---|---|
| `idl.ads`, `idl.adb` | après `GET_LIB_PREFIX` | `NOM_DE_FICHIER` |
| `idl-lib_phase.adb` | `MAKE_FILE_SYM` | `STORE_SYM( NOM_DE_FICHIER( PRI ) & SEC )` ; tous les `LOAD_UNIT( nom, ext )` y passent |
| `idl-lib_phase.adb` | `SECTION_NOM_SEGMENTE` (chemin d'un `separate`) | N appliqué à chaque niveau (§ 3) |
| `idl-lib_phase.adb` | `TREAT_SUBUNIT_PARENTS`, `MAJ_FILE_CHN` | idem ; `FILE_CHN` reçoit la base réduite |
| `expander-structures.adb` | inclusion des unités withées, directes et transitives | `include '<N( U )>.FINC'` ; le symbole de `if ~ definite U` reste le nom d'unité |
| `expander-structures.adb` | `.WFINC` des souches, `.FINC` d'une souche (sous-programme, paquetage) | `N( base & '-' & souche )` |
| `expander.adb` | BIND | chemin du `.X86_64LFAS` et `include '<N( U )>.FINC'` ; l'étiquette `CALL STANDARD., U_L1` garde le nom d'unité |
| `target_code.adb` | CODE | `N( U ) & FAS_EXT` en lecture, `N( U ) & EXE_EXT` en écriture |

Pas de changement :

- le `.FINC` et le `.WFINC` de l'unité compilée : `OPEN_OUTPUT_FILE` les dérive déjà du nom de fichier de bibliothèque, qui sera réduit ;
- WRITE_LIB : il écrit sous `XD_LIB_NAME` ;
- les `TW_FILENAME` : ils mémorisent le nom de fichier réduit, relu tel quel.

## 4 bis. Le runtime : tampons de noms de fichiers

Le prototype a révélé un second obstacle, propre au T2. Les paquetages d'E/S du runtime gardent le nom d'un fichier ouvert dans un tampon `FILE_NAME_BUFFER` de 256 caractères (`TEXT_IO`, `SEQUENTIAL_IO`, `DIRECT_IO`). Or ce nom comprend **le chemin** : `/tmp/multi_C23003B/ADA__LIB/` + 244 caractères font 272.

- `SEQUENTIAL_IO.CREATE` refuse un nom plus long que le tampon (NAME_ERROR). WRITE_LIB n'écrivait donc pas les `.DCL` et `.BDY` longs. Le pilote l'annonce par « cannot open », sur la ligne « ada83 compiling » que les scripts filtrent. Les c23003* passaient malgré tout, parce que toutes leurs unités sont dans une seule compilation.
- `TEXT_IO.CREATE` ne vérifie rien : `ETATS( S ).NAME( 1 .. NAME'LENGTH ) := NAME` déborde du tampon **sans lever CONSTRAINT_ERROR** (voir § 5). Le débordement tombait sur des champs réécrits juste après, d'où l'absence de symptôme.

**Proposition.**

- `FILE_NAME_BUFFER` passe à 1 024 caractères dans les trois paquetages. Pour TEXT_IO, cela fait 33 emplacements × 1 024 octets ; c'est sans conséquence pour la taille de TLALOC.
- `TEXT_IO.CREATE` et `OPEN` lèvent NAME_ERROR au-delà, comme `SEQUENTIAL_IO`.

Pour l'amorçage, ce texte du runtime se compile évidemment avec le T2 du lot 75.

## 5. Ce qui reste hors du lot

- Un **programme principal** de plus de 240 caractères aurait un exécutable `N( U ).x86exe`. Le harnais cherche `<u>.x86exe` : il faudrait qu'il applique la même règle. Aucun test ACVC ne le demande.
- `FILE_CHN` reste un `STRING( 1 .. 255 )`. Il reçoit maintenant la base réduite, soit 240 caractères au plus ; chaque étape se calcule dans un `declare`.
- **Défaut révélé, à traiter avec les contrôles :** une tranche en cible d'affectation n'est pas contrôlée. Avec `S : STRING (1 .. 4)`, `S (1 .. T'LENGTH) := T` pour `T'LENGTH = 6` écrit hors de `S` sans lever CONSTRAINT_ERROR (essai `sl1`, T2 du lot 75).

## 6. Amorçage et compatibilité

- Les noms de 240 caractères et moins ne changent pas : les bibliothèques et les `.FINC` existants restent valides, `TLALOC.X86_64LFAS` aussi.
- Le T2 du lot 75 compile ces sources sans rien leur demander de neuf (une fonction de chaînes et un `mod`).

## 7. Prototype de mesure (non livré)

J'ai écrit les §§ 2 à 4 bis tels quels pour mesurer. Le patch est mis de côté dans `proto76.patch` : 10 fichiers, +54 −23.

- Avec T1 (gnat), puis avec le T2 issu de l'autocompilation, **les six c23003 à 255 caractères passent**. Ils sont produits par la règle de macros du harnais. Les `.DCL`, `.BDY` et `.FINC` sont écrits sous des noms de 244 et 245 caractères (`AAA…A_KEGQ2.DCL`, avec `_` à ce stade).
- **Sous-unités.** L'essai `sep1` passe avec T1 et T2. C'est un paquetage de 245 caractères, avec une procédure séparée qui withe TEXT_IO et un paquetage séparé, withé par le principal. Les fichiers obtenus : base réduite `…SKKTM`, sous-unités `…8MOPG.SUB` / `.FINC` / `.WFINC`.
- Le point fixe T2 = T3 tient : 10 018 024 octets, soit +8 712 octets par rapport au lot 75.
- La campagne complète n'est pas encore passée : elle se fera après validation.

**Gain attendu : +6 sur T2 et sur T1** (c23003b/c/g/h/i/j). Ces six tests sont les « divergences T1/T2 anciennes » de la passation : elles disparaîtraient.

## 8. À valider

1. La fonction unique `IDL.NOM_DE_FICHIER` : seuil 240, 234 caractères + `'_'` + 5 de hachage, idempotente.
2. Le séparateur : `'_'` ou `'~'`.
3. La base des sous-unités de proche en proche (§ 3).
4. Les sites du § 4 ; le programme principal long laissé hors du lot (§ 5).
5. Les tampons du runtime à 1 024 caractères et le contrôle de longueur de `TEXT_IO.CREATE` / `OPEN` (§ 4 bis).

Après validation : campagnes T1 et T2, témoins `nomlong1` (c23003b réduit) et `sep1` (sous-unités), livraison.

**Validé par l'utilisateur** le 2 décembre 2026, avec le séparateur `~` plutôt que `_`, déjà employé dans les noms.

## 9. Réalisation (lot 76)

Commit local `6c38bcc0`, sur `925d3aab`. C'est le code du prototype, avec le séparateur `~`. S'ajoutent deux témoins :

- `nomlong1` : ses unités de 255 caractères sont compilées à part dans `nomlong1_0`, puis relues de la bibliothèque ;
- `sep1` : sous-unités d'un paquetage de 245 caractères.

### 9.1 Mesures

- **T1 : 1 377 → 1 383 PASSED (+6), 0 perdu** (`camp_76a`).
- **T2 : 1 377 → 1 383 PASSED (+6), 0 perdu** (`camp_76t2`).
- Les gagnés sont c23003b/c/g/h/i/j : COMPIL_PLANTE avec T1 et CODE_KO avec T2 jusqu'ici.
- Divergence T1/T2 restante : c36202c seul (gnat, `'VALUE` hors INTEGER).
- Les 137 témoins passent avec T1 et T2. `nomlong1` et `sep1` échouent avec le compilateur du lot 75.
- Point fixe T2 = T3 : 10 018 024 octets.
- `T_a` = `T_b` = T2t : le T2 du lot 75 compile ces sources, runtime compris, sans écart.
- fasmg assemble TLALOC entier : 10 027 424 octets, 21 passes.
- Fichiers obtenus par `nomlong1` : `N…N~3OGU0.DCL`, `N…N~3OGU1.BDY`, `F…F~0B4VQ.DCL` (244 et 245 caractères).
