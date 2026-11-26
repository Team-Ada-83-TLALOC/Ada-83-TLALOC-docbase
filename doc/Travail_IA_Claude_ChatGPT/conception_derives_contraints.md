# Note de conception — énumération dérivée à contrainte (LRM 3.4)

*24 novembre 2026, après le lot 16. Suffixe `__base` validé par l'utilisateur le 24 novembre ; reste le prototype (vérification des sites de `'IMAGE`, `'VALUE`…).*

## 1. Constat

Pour `TYPE T IS NEW P RANGE A .. B;` (ou `NEW S` avec `S` sous-type contraint de `P`), l'analyse (`def_walk`) construit **deux** nœuds :
- la base dérivée anonyme, copie de l'ancêtre : `SM_IS_ANONYMOUS`, `XD_SOURCE_NAME = T` ;
- le sous-type de cette base, porté par `SM_TYPE_SPEC (T)`, lui aussi avec `XD_SOURCE_NAME = T`, et `SM_RANGE` = la contrainte.

L'expanseur ne compile que le second (`CODE_TYPE_DECL` sur `SM_TYPE_SPEC (T)`) :
- **entier** (`CODE_INTEGER_DECL`) : `_T` reçoit `VAR FST, LST`, élaborées depuis `SM_RANGE` : correct ;
- **tableau** : `_T` reçoit `_FST_n`, `_LST_n` élaborés : correct (lot 16 : `T'FIRST` les lit) ;
- **énumération** (`CODE_ENUMERATION_DECL`) : `_T` reçoit seulement la **table des littéraux** (`BEGIN_BLOC_DEF … END_BLOC_DEF`). Ses `FST` et `LST` sont alors des **étiquettes** de cette table, qui valent le plus petit et le plus grand littéral de l'ancêtre, et non la contrainte.

Conséquences, vues sur le témoin `derfst0` (déclarations seules) :
- le contrôle d'élaboration de `X : T := E3` émet `ULB 1, _T.FST`, c'est-à-dire une lecture dans le cadre à l'offset d'une étiquette : l'exécutable plante (SIGSEGV) ;
- `T'FIRST` et `T'LAST` n'ont pas de valeur statique : ils levaient `PROGRAM_ERROR` (`PRINT_NUM`) et lèvent depuis le lot 16 un `TROU` explicite.

Tests : c34001a, c34001c, c34001d, c34001f, c35508o (TROU depuis le lot 16) ; probablement d'autres EXEC_PLANTE de la section 3.4/3.5 à recenser.

## 2. Proposition

Dans `CODE_ENUMERATION_DECL`, quand `SM_TYPE_SPEC (T)` est un sous-type contraint d'une base dérivée anonyme (`D (SM_BASE_TYPE, TYPE_SPEC) /= TYPE_SPEC`, base `SM_IS_ANONYMOUS`) :

1. émettre la table des littéraux dans un espace **`_T__base`**, et poser `CD_LEVEL` / `CD_COMPILED` sur la base anonyme ;
2. émettre `_T` comme un sous-type d'énumération (même patron que `ENUMERATION_SUBTYPE` de `CODE_SUBTYPE_DECL`) : `use__info`, `SIZ__`, `VAR FST, LST` élaborées depuis `SM_RANGE`, `PARENT__u` vers `_T__base.use__info` ;
3. étendre la convention unique de nommage `TYPE_INFO_STR` : un nœud **anonyme** dont le nom (`XD_SOURCE_NAME`) désigne un **autre** nœud par `SM_TYPE_SPEC` est une base dérivée ; son espace est `'_' & nom & "__base"`.

Le point 3 suppose que `'IMAGE`, `'VALUE`, `'POS`, `'SUCC`… trouvent la table par la base (`SM_BASE_TYPE`) et `TYPE_INFO_STR`. C'est à vérifier par un prototype avant de livrer : si un site fabrique le nom à la main (`'_' & PRINT_NAME (…)`, piège n° 99), il faut l'aligner.

## 3. Questions de validation

1. ~~Suffixe~~ : `__base` **validé**. Aucune collision : un identificateur Ada 83 ne peut pas contenir deux soulignés consécutifs, et aucun nom fabriqué par l'expanseur ne finit par `__base` (recensement des suffixes `"__…"` du 24 novembre).
2. Faut-il appliquer la même règle aux dérivés **flottants** et **fixes** contraints dynamiquement, à recenser d'abord ?
