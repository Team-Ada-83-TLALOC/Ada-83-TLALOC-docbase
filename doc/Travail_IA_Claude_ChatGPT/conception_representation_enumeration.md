# Note de conception — clauses de représentation d'énumération (LRM 13.3)

*30 novembre 2026. Lot 60, prototype mesuré, soumis à validation.*

## 1. Constat

`FOR T USE (A => 10, B => 20, …)` levait un TROU à la clause (« machinerie ordinale non auditée, n° 117-bis ») : **15 tests**, la famille de TROU la plus nombreuse après le lot 59 (c35502i/j/m/n, c35507i/j/m, c46051b, cd3014a/b, cd3015a/b/g/l, cd3021a).

Le frontal pose sur chaque littéral `SM_POS` (sa position) et `SM_REP` (son code, `SM_POS` par défaut). L'expanseur émettait **`SM_REP`** comme valeur d'un littéral (`LI SM_REP` en une quinzaine de sites : littéraux, bornes statiques, agrégats, table des littéraux de `'IMAGE`). Or :

- les **valeurs statiques du frontal** sont des positions : `SM_VALUE` d'un littéral vaut `SM_POS` (`expreso.adb:72`, `fix_pre.adb:412`), comme les choix de `CASE`, les bornes pliées, `T'POS`/`T'VAL` statiques ;
- la machinerie ordinale de l'expanseur suppose valeur = position : `'POS`/`'VAL` identité, `'SUCC`/`'PRED` par `INC`/`DEC`, indexation et `'LENGTH` par différence de valeurs, boucles `FOR`.

Avec une clause (codes ≠ positions), les deux conventions se mélangeaient : code faux. D'où le TROU.

## 2. Deux modèles possibles

1. **Modèle des codes** : la valeur à l'exécution est le code ; il faut traduire code ↔ position dans `'POS`, `'VAL`, `'SUCC`, `'PRED`, l'indexation, `'LENGTH`, les boucles, `CASE`, `'IMAGE`/`'VALUE`, et faire émettre des codes à toutes les valeurs statiques du frontal. Beaucoup de sites, des tables de traduction à l'exécution.
2. **Modèle des positions** (proposé) : la valeur à l'exécution est **la position**, partout. La sémantique d'Ada ne dépend que des positions (13.3 impose des codes croissants : l'ordre est le même). Le code n'est observable que par une conversion non contrôlée (`UNCHECKED_CONVERSION`) ou un interfaçage — aucun des 15 tests n'en fait.

## 3. Proposition

- L'expanseur émet **`SM_POS`** partout où il émettait `SM_REP` (16 sites, remplacement mécanique). Sans clause, `SM_REP = SM_POS` : **aucun changement de code généré** pour un programme sans clause d'énumération.
- La clause elle-même ne produit rien (`null` intentionnel, comme les clauses de longueur).
- Conséquences, toutes cohérentes :
  - garde de représentation des sous-programmes dérivés (lot 11) : pour une énumération, plus de changement de représentation à convertir (les positions sont identiques) ;
  - `IS_UNSIGNED_TYPE` : une position est toujours ≥ 0 ;
  - table des littéraux (`'IMAGE`) : positions.
- **Limite connue** : `UNCHECKED_CONVERSION` d'un énuméré à clause vers un entier rendrait la position, pas le code. À traiter le jour où un test l'exige, par une traduction position → code aux seules frontières (conversion non contrôlée, composant d'un record représenté).

## 4. Défauts voisins corrigés dans le même lot (révélés par ces tests)

- **Appartenance** (LRM 4.5.2) : `X IN T` (marque = type de base) n'évaluait pas `X` — `NEWCHAR'SUCC (IDENT (B)) IN NEWCHAR` ne levait pas CONSTRAINT_ERROR (c35507i) ; les autres formes scalaires (`X IN S`, `X IN A .. B`) évaluaient `X` **deux fois** (effets de bord doublés). Désormais une seule évaluation, rangée dans une cellule (`__MBS<n>`).
- **Appartenance d'un flottant** : comparaison `CGE` sur les bits au lieu de `FCGE` ; marque flottante ou fixe refusée (`raise PROGRAM_ERROR`, « marque non scalaire » : c34003a, c38102b/c, cc3222a, cc3223a, cc3232a, cc3233a plantaient).
- **`X'LENGTH`, `X` objet de sous-type tableau anonyme** (`T : ARRAY (COULEUR) OF …`) : symbole `_T.LST_1` introuvable ; déplacements désormais numériques dans l'info (`DESC_FST`/`DESC_LST`, disposition d'un patron, comme le lot 55).

## 5. Mesure du prototype

- Campagne T1 : 1 021 → **1 037** (+16 : c35502i, c35502m, c35507i, c35507m, c35712a, c45242b, c45252b, c45253a, c46051b, cd3014a/b, cd3015a/b/g/l, cd3021a), 0 perdu, TROU 63 → 48.
- Restent c35502j/n, c35507j : génériques (`idl.adb:502`, famille CD_LEVEL), à reprendre avec les génériques.
- Point fixe T2 = T3 : 9 845 560 octets (plus petit qu'au lot 59 : l'appartenance n'évalue plus deux fois son opérande).

## 6. Question de validation

Le modèle des positions (2.2), avec la limite de la conversion non contrôlée, et les trois corrections voisines dans le même lot : d'accord ?
