# Lot 72 : macros ACVC, puis clauses d'adresse générales (note de conception, validée)

## 1. Objet

Ce lot finit la série C de l'ACVC « au plus près », avec les macros. Il se fait en deux temps.

- **Temps 1, fait et mesuré.** Le harnais substitue les macros ACVC. Il fournit aussi le paquet de support SPPRT13. Les 96 tests `NON_SUBSTITUE` deviennent lançables.
- **Temps 2, à valider.** Ce sont les défauts du compilateur que ces tests révèlent. La plus grosse catégorie est celle des clauses d'adresse générales : 35 tests cd5*. Je la propose pour le lot 72. Les petits défauts suivent au § 6 ; je propose de les traiter au lot 73.

## 2. Substitution des macros (harnais, hors dépôt)

### 2.1 Fichier de valeurs

Le fichier `acvc_campagne/macros_tlaloc.dfs` a le même format que `support/MACRO.DFS` : des commentaires `--`, puis `NOM <blancs> VALEUR`. Les valeurs sont prises dans `bin/system.ads`, `bin/_standrd.ads` et `bin/text_io.ads`, ou mesurées par une sonde (§ 2.4).

Comme MACROSUB (`support/getsubs.adb`, CALC_MAX_VALS), le harnais calcule à partir de `MAX_IN_LEN = 255` (le `MAX_STRING` de `par_phase/lex.ads`) :

- BIG_ID1..4, BIG_STRING1/2, BIG_INT_LIT, BIG_REAL_LIT ;
- MAX_LEN_INT_BASED_LITERAL, MAX_LEN_REAL_BASED_LITERAL ;
- MAX_STRING_LITERAL, BLANKS.

### 2.2 Valeurs propres à TLALOC

| Macro | Valeur | Justification |
|---|---|---|
| MAX_INT, MIN_INT | 2\*\*63-1, -2\*\*63 | SYSTEM |
| MAX_INT_PLUS_1 | 9_223_372_036_854_775_808 | |
| INTEGER_FIRST/LAST, INTEGER_LAST_PLUS_1 | ±2\*\*31 | STANDARD.INTEGER |
| DEFAULT_SYS_NAME = NEW_SYS_NAME = NAME_LIST | X86_64 | un seul littéral |
| DEFAULT_STOR_UNIT = NEW_STOR_UNIT | 8 | |
| DEFAULT_MEM_SIZE = NEW_MEM_SIZE | 281474976710655 | 2\*\*48-1 |
| MAX_DIGITS, MANTISSA_DOC | 15, 63 | |
| DELTA_DOC | 2.0\*\*(-63), écrit en décimal exact | |
| TICK | 0.00000000186264514923095703125 (2.0\*\*(-29)) | **à valider**, § 6.2 |
| NEG_BASED_INT | 16#FFFFFFFFFFFFFFFE# | bit de signe de MAX_INT |
| NAME, FLOAT_NAME, FIXED_NAME | NO_SUCH_TYPE_AVAILABLE, NO_SUCH_TYPE, NO_SUCH_FIXED_TYPE | pas d'autre type prédéfini |
| GREATER_THAN_FLOAT_BASE_LAST | 1.0E39 | FLOAT'BASE = FLOAT, range ±1.0E38 |
| GREATER_THAN_FLOAT_SAFE_LARGE | 5.0E37 | SAFE_LARGE = 4.25E37 |
| GREATER_THAN_SHORT_FLOAT_SAFE_LARGE | 5.0E37 | pas de SHORT_FLOAT : C45423B non applicable |
| GREATER/LESS_THAN_DURATION | ±75_000.0 | DURATION'BASE = DURATION : rien entre 'LAST et 'BASE'LAST |
| GREATER/LESS_THAN_DURATION_BASE_LAST/FIRST | ±34_359_738_368.0 | 2\*\*35 |
| ACC_SIZE, TASK_SIZE, ALIGNMENT | 64, 64, 4 | |
| INTERFACE_LANGUAGE | ASM | `INTERFACE_ARGUMENTS` de sem_phase |
| COUNT_LAST, FIELD_LAST | 2147483647 | |
| LINE/PAGE/FILE_TERMINATOR | ASCII.LF, ASCII.FF, ' ' | text_io.adb |
| FORM_STRING, FORM_STRING2 | "", "CANNOT_RESTRICT_FILE_CAPACITY" | |
| ILLEGAL_EXTERNAL_FILE_NAME1/2 | /NODIRECTORY/FILENAME, /NODIRECTORY/OTHER/FILENAME2 | répertoire inexistant |
| NAME_SPECIFICATION1..3 | X2120A, X2120B, X3119A | NAME(FILE) rend le nom donné (REPORT.LEGAL_FILE_NAME) |

### 2.3 Fonctionnement du harnais (`campagne_acvc.py`)

- `installe_sources` copie les fichiers d'un test dans son répertoire de travail. Un `.tst` y est écrit substitué, sous le nom `<radical>.ada`. Le rejeu T1 de localisation passe par le même chemin.
- Un test reste `NON_SUBSTITUE` seulement si une de ses macros n'a pas de valeur.
- **SPPRT13.** `prepare` compile deux paquets de plus dans la base :
  - `fcndecl.ada`, une copie de `fcndecl_tlaloc.ada`. C'est le paquet de support que l'ACVC laisse modifier par l'implémenteur ; il déclare six zones de 8 Kio.
  - `spprt13.ada`, le `spprt13sp.tst` substitué. Les macros VARIABLE_ADDRESS\* et ENTRY_ADDRESS\* valent `FCNDECL.ZONE_xxx'ADDRESS`.
- **Règle N/A, élargie.** Jusqu'ici, un test n'était classé `NA_REJET` que si **toutes** ses erreurs tombaient sur des lignes `-- N/A => ERROR`. Désormais il suffit d'une erreur sur une telle ligne : les erreurs qui suivent en sont la conséquence, par exemple un type inexistant réutilisé plus loin. Il en va de même pour une erreur qui nomme l'identificateur indéfini de $NAME, $FLOAT_NAME ou $FIXED_NAME (MACRO.DFS : « implementations which have no such types should use an undefined identifier »).
  - Tests reclassés : c35713b, c86006h (SHORT_FLOAT absent), c35404d, c35713d, c45231d, c45423b, c86006e, cd7101g.

### 2.4 Mesure (T1 du lot 71, campagne camp_72c)

**+36 PASSED, 0 perdu (1 296 → 1 332).**

- c23003a ;
- c24003a/b/c ;
- c35502d/f, c35503d/f ;
- c45242a, c45423a ;
- c96005c ;
- cd5014a/c/e/g/i/k/m/o ;
- cd7003a, cd7004a/d, cd7005b, cd7006b, cd7007c, cd7102b, cd7103b ;
- ce2102c/h, ce2103a/b, ce2120a/b, ce3002b/c, ce3119a.

## 3. Ce que les tests révèlent

| Catégorie | Tests | Nombre |
|---|---|---|
| A. Clause d'adresse générale (`for X use at <expression>`) | cd5003a/b/c/d/f/g/h/i, cd5011a/c/e/g/i/k/m/q/s, cd5012a/b/e/f/i/m, cd5013a/c/e/g/i/k/m/o, cd5014t/v/x/y/z | 35 |
| B. Unité de bibliothèque dont le nom fait 255 caractères | c23003b/c/g/h/i/j | 6 |
| C. Littéraux universels mal émis | c24201a, c45232a, cd7101b, cd7103d, cd7104b | 5 |
| D. TEXT_IO : CREATE/OPEN sur un répertoire inexistant lève USE_ERROR au lieu de NAME_ERROR | ce3102b, ce3107a | 2 |
| E. Comparaison de deux littéraux chaîne (`"ABC" = "ABC"` vaut FALSE) | ce2203a, ce2403a | 2 |
| F. `'BASE'FIRST` / `'BASE'LAST` d'un type prédéfini : plantage CD_LEVEL | c96005b | 1 |
| G. Clause de représentation de record avec bornes non repliées (`INTEGER'SIZE - 1`) | cd4041a | 1 |

Les 7 catégories font 52 tests au plus. cd5003e est un test de tasking.

## 4. Proposition pour le lot 72 : clauses d'adresse générales (catégorie A)

### 4.1 État actuel

La seule forme traitée est le recouvrement `for X use at Y'ADDRESS`, avec Y dans le même cadre (C8, témoin addr_ov1).

- Scalaires : équation fasmg `X_disp = Y_disp`.
- Tableaux et records : partage de data_ptr.

Tout le reste échoue :

- entiers, tableaux et records : TROU ;
- FIXED, FLOAT, énumérations et accès : PROGRAM_ERROR.

### 4.2 Règle proposée, uniforme

**Un objet à clause d'adresse est désigné par une cellule-adresse.**

À la déclaration de X (le frontal a rempli `SM_ADDRESS` de X), l'expander émet :

```
VAR X_disp, Q
	<code de l'expression d'adresse>			-- valeur 64 bits
	SA	lvl, X_disp
```

Il n'y a pas d'allocation de la donnée.

- **Tableaux et records.** `X_disp` est déjà le data_ptr : c'est le chemin `OVERLAY_LVA` existant, où l'adresse calculée remplace `LVA Y_disp`. Les infos de type (`__u`) restent celles de la déclaration ordinaire.
- **Scalaires et accès.** On suit exactement le modèle des objets renommants, qui existe déjà : leur `_disp` porte une ADRESSE (lecture `LIx lvl, X_disp, 0`, écriture `SIx lvl, X_disp, 0`).
  - Un seul prédicat, `CODI.EST_INDIRECT( DEFN )`, vaut renommant **ou** `SM_ADDRESS /= TREE_VOID`.
  - Il remplace `DB( SM_RENAMES_OBJ, … )` aux sites d'accès :
    - expressions : CODE_VC_ID, CODE_OBJECT_ADDRESS (`'ADDRESS` = contenu de la cellule) ;
    - utils : LOAD_MEM ;
    - instructions : affectation.
  - SOUS_TYPE_CONTROLE et OVERLAY_TARGET restent propres aux renommages.
- **Initialisation.** Une valeur initiale, explicite ou implicite (accès à null), s'écrit **à travers** la cellule, après le calcul de l'adresse.
- **Autres unités.** `SM_ADDRESS` est écrit dans la bibliothèque. Une variable de paquetage à clause d'adresse (cd5003\*) est donc aussi lue indirectement depuis les autres unités, sans autre mécanisme.

Le recouvrement par équation fasmg disparaît. `Y'ADDRESS` n'est qu'un cas particulier d'expression, et le TROU « hors motif » n'a plus de raison d'être. C'est le même esprit que le lot 70 : un seul modèle.

### 4.3 Effets attendus

- **Code de TLALOC.** Trois clauses du compilateur lui-même (idl-print_nod.adb, idl-sem_phase-univ_ops.adb ×2) passent de l'équation à l'indirection. Le code de T2 change, mais doit rester correct. Les témoins addr_ov1 et test_address servent de garde-fous, avec le point fixe et « mêmes sources, deux compilateurs ».
- **Limite assumée.** L'expression d'adresse est évaluée à la déclaration de l'objet, pas au site de la clause. C'est la pratique usuelle, et la valeur initiale doit être écrite à la bonne adresse. Une expression qui nommerait un objet déclaré entre l'objet et la clause recevrait un TROU explicite.
- **Témoin.** `adrgen1` couvrirait chaque sorte :
  - entier, énumération, FLOAT, FIXED, accès, tableau, record ;
  - variable de paquetage lue depuis une autre unité ;
  - valeur initiale ;
  - `'ADDRESS` = adresse donnée ;
  - deux objets à la même adresse.

## 5. Pourquoi cet ordre

La règle « si l'ordre est indifférent, la catégorie qui couvre le plus de tests » désigne A : 35 tests, contre 6 au plus pour les autres catégories.

## 6. Pour le lot 73 : petits défauts (B à G)

### 6.1 C. Littéraux universels

Trois cas se présentent.

1. **Nombre nommé réel** (`SYSTEM.TICK`, `SYSTEM.FINE_DELTA`). Il est émis par `LI PRINT_NUM(SM_VALUE)`, ce qui donne le rationnel `1/ 1` ou `1/09223372036854775808` : LEX_FAULT. Il faut émettre `LIF` avec l'image décimale du rationnel, calculée avec les ENTIERS_EXACTS.
2. **Valeur entière statique hors 64 bits convertie vers un type entier** (`LI 18446744073709551614`, `LI 9223372036854775808`). Il faut émettre la levée de CONSTRAINT_ERROR. LRM 4.10 et 11.1 : NUMERIC_ERROR ou CONSTRAINT_ERROR sont tous deux acceptés par les tests.
3. **Expression statique universelle** (`MIN_VAL : constant := -9223372036854775808`, puis `SYSTEM.MIN_INT /= MIN_VAL`). Il faut émettre la valeur repliée (`SM_VALUE`) plutôt que le code des opérandes. Aujourd'hui on obtient `LI 9223372036854775808 ; NEG`.

Un seul point d'émission, `CODE_VALEUR_STATIQUE( VALEUR, TYPE_CIBLE )`, servirait au littéral, au nombre nommé, à la constante statique et à la racine d'une expression statique.

### 6.2 SYSTEM.TICK

`TICK := 1.0**(-6)` vaut 1.0 ; l'intention était sans doute 10.0\*\*(-6). Mais CALENDAR.CLOCK lit `clock_gettime` (nanosecondes), et TIME est un DURATION : la granularité réelle de l'horloge est `DURATION'SMALL = 2.0**(-29)` ≈ 1,86 ns.

Je propose `TICK : constant := 2.0**(-29);`. C'est la valeur mise dans macros_tlaloc.dfs. **À valider** : tu peux préférer 1.0E-6 ou 1.0E-9.

### 6.3 Les autres

- **D. TEXT_IO.** CREATE/OPEN : ENOENT, ENOTDIR et ENAMETOOLONG donnent NAME_ERROR, les autres échecs USE_ERROR (LRM 14.2.1), comme SEQUENTIAL_IO et DIRECT_IO depuis le lot 71.
- **E. Deux littéraux chaîne.** Quand les deux opérandes d'un opérateur prédéfini n'ont pas de SM_EXP_TYPE, COMPOSITE_OPERATORS se rabat sur la comparaison scalaire et compare deux adresses (`LCA … LCA … CNE`). Il faut prendre le type du paramètre de l'opérateur.
- **F. `'BASE` d'un type prédéfini.** `_duration` (et FLOAT'BASE) n'a pas de patron, donc pas de CD_LEVEL. Il faut émettre les bornes statiques.
- **B. Noms longs.** Un nom de fichier Linux est limité à 255 octets, et `STORE_SYM` à 255 caractères (octet de longueur). Il faudrait une fonction unique NOM_DE_FICHIER( unité ) : au-delà de 240 caractères, un préfixe et un hachage. Les sites sont lib_phase (.DCL/.BDY/.SUB), l'expander (.FINC), target_code (.X86_64LFAS, exécutable) et BIND. C'est plus large ; il faut d'abord mesurer jusqu'où vont les identifiants de 255 caractères en aval (lexer de TARGET_CODE, fasmg).
- **G (cd4041a).** Cela relève du chantier des clauses de représentation (PACK, cd1009\*, cd4051\*).

## 7. À valider

1. La règle uniforme du § 4.2 pour le lot 72 : cellule-adresse, prédicat EST_INDIRECT, fin de l'équation fasmg.
2. FCNDECL modifié par le harnais (§ 2.3), et la règle N/A élargie.
3. La valeur de SYSTEM.TICK (§ 6.2).

**Validé par l'utilisateur** le 1er décembre 2026 : points 1, 2 et 3 du § 7.

## 8. Réalisation (lot 72)

Commit local `d1d27eb8`, sur `7a81ec91`.

### 8.1 Le code

**Prédicat.** `CODI.EST_INDIRECT (DEFN)` vaut vrai pour un `CLASS_VC_NAME` qui est renommant (`SM_RENAMES_OBJ`) ou qui a une clause d'adresse (`SM_ADDRESS /= TREE_VOID`). Il remplace `DB (SM_RENAMES_OBJ, …)` à ces sites :

- `LOAD_MEM` ;
- `CODE_VC_ID` (un accès indirect est désormais lu par `LIQ`, comme dans `LOAD_MEM`) ;
- `CODE_OBJECT_ADDRESS` ;
- `COPIE_PAR_VALEUR` ;
- `MANAGE_RENAMES` de l'affectation.

`SOUS_TYPE_CONTROLE` et la cible d'un recouvrement restent propres aux renommages.

**Sites ajoutés.**

- `STORE` : écriture `SIx lvl, X_disp, 0`.
- `CODE_SELECTED`, nom développé `P.V` (V scalaire ou accès indirect) : source `LIx … _disp, 0`, destination `LA … _disp`.
- `CODE_SELECTED`, déréférence `PTR.C` (PTR accès indirect) : `LA lvl, PTR_disp`, puis `LIVA` / `LIx , 0, C`, comme un formel `in` d'accès.
- Actuel `out` / `in out` d'un objet indirect : `LA lvl, X_disp`, c'est-à-dire l'adresse de la donnée.

**Déclarations (`CODE_VC_NAME`).**

- `OVERLAY_TARGET` est remplacé par `CELLULE_ADRESSE`.
- Scalaires (entier, énuméré, booléen, caractère, fixe, flottant) et accès : cellule, puis valeur initiale par `CODI.STORE`, à travers la cellule. Un accès reçoit `null` implicite.
- Tableaux : `PAR_ADRESSE`, data_ptr = adresse. La valeur initiale s'écrit à travers : agrégat, agrégat qualifié, sinon `CODE_COPIE_TABLEAU` (longueurs contrôlées). Un objet non contraint donne un TROU.
- Records : cellule data_ptr et `__u`, sans `__dat`. Les valeurs initiales et implicites s'écrivent à travers. Un record dynamique (option B) donne un TROU.
- L'équation fasmg et les trois TROU « overlay hors motif » disparaissent, ainsi que les PROGRAM_ERROR des fixes, flottants, énumérés et accès.

**En passant.**

- `A (I)'ADDRESS` et `A (L .. H)'ADDRESS` : `CODE_ATTRIBUTE`, LRM 13.7.2.
- `SYSTEM.TICK := 2.0**(-29)`.
- Renommants : le passage en actuel `out`, `P.V` et `PTR.C` corrigent aussi des défauts anciens des renommages (c74401d, c85007e gagnés).

### 8.2 Mesures

- **T1 et T2 : 1 332 → 1 364 PASSED** (+32, 0 perdu), campagnes `camp_72e` (T1) et `camp_72t2b` (T2).
  - 30 cd5* gagnés ; c74401d et c85007e en plus.
  - cc1111a passe de EXEC_PLANTE à FAILED.
- TROU 28 → 10.
- Témoins : 133 passent avec T1 et T2, dont `adrgen1`. L'oracle `bin/addr_ov1` donne 27 OK.
- Point fixe T2 = T3 : 9 942 688 octets (lot 71 : 9 945 992).
- `T_a` = `T_b` = T2t : le code de TLALOC est inchangé. Les trois clauses de TLALOC donnent le même code : `LVA Y_disp` pour la cible scalaire de print_nod ; `LA -ofs ; LA , 0` pour le paramètre d'univ_ops.
- fasmg assemble TLALOC entier : 9 952 048 octets, 21 passes.

### 8.3 Ce qui reste parmi les cd5* (hors tasking)

| Test | Cause | Rapport aux clauses d'adresse |
|---|---|---|
| cd5003c, cd5003d, cd5003h | BIND ne suit pas les `with` d'une sous-unité (`SPPRT13` absent du lien : `VARIABLE_ADDRESS_disp` introuvable) | aucun |
| cd5003f | une fonction rendant un tableau dans une instance d'un générique de bibliothèque écrit un mauvais dernier composant ; même défaut sans clause d'adresse | aucun |
| cd5003i | sous-unité d'un générique (non fait, § 7.3 de la note du temps 2) | aucun |
| cd5011s | indexation d'un formel de type privé limité dont la vue complète est un tableau (`CODE_INDEXED`, `idl.adb:406`) | aucun |

