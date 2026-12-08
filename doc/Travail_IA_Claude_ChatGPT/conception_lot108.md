# Lot 108 : série A, C isolés, c4a*

*7 décembre 2026. Dernier point du plan accepté par l'utilisateur : tests C isolés, série A (a74106a, a74205e), c4a* en dernier. Hors périmètre, convenu : système de bibliothèque, reprise d'erreur sophistiquée, tasking.*

## 1. Bilan

| Série | Avant (lot 107) | Après |
|---|---|---|
| C, T1 | 1 869 | **1 879** (+10, 0 perdu) |
| C, T2 | 1 869 | **1 879** (+10, 0 perdu) |
| A | 112 | **116** (+4, 0 perdu) ; ae2101c/h passent en `NA_REJET` |
| B | 1 146 + 27 | 1 146 + 27, verdicts identiques |

Gagnés en C : c35106a, c38102e, c46014a, c4a010a, c4a012a, c4a012b, c4a013a, c55b08a, c87b50a, ce3208a. c36202c passe d'un plantage du compilateur à un échec à l'exécution (§ 6).
Gagnés en A : a39005g, a74106a, a74205e, ad1a01b.

## 2. Série A

- **a74106a** : un type privé complété peut servir de préfixe à `__base` ; `TYPE_INFO_STR` accepte aussi `DN_PRIVATE_TYPE_ID` et `DN_L_PRIVATE_TYPE_ID`.
- **a74205e** : une tranche d'un tableau contraint vu par une vue privée ; `CODE_SLICE` teste `FULL_TYPE_VIEW` du type du préfixe.
- **ad1a01b, c35106a** (énumération de plus de 256 littéraux, ou à clause de représentation) : dans le runtime (`_standrd.adb`), `ENUM_IMAGE`, `ENUM_VALUE` et `ENUM_WIDTH` prennent la position comme rang dans la table, et non plus l'octet `REP` ; `CODE_ENUM_LITERAL_S` émet `db REP mod 256`.
- **a39005g** (article à clause de représentation, sans clause `'SIZE`) :
  - la taille vient des composants (`REPRESENTED_RECORD_SIZE_BITS`), et non de `REPRESENTATION_SIZE_BITS`, qui n'a plus d'appelant ;
  - `SM_SIZE` et `CD_IMPL_SIZE` ne sont lus que s'ils portent un entier. Sinon, `DI` écrivait son diagnostic dans le `.FINC`, et l'assembleur échouait (`LEX_FAULT`).
- **ae2101c/h** : `SEQUENTIAL_IO` ou `DIRECT_IO` instancié avec un type non contraint (tableau non contraint, article à discriminants sans valeur par défaut) faisait planter l'expanseur. C'est désormais une **restriction d'implémentation** signalée à l'instanciation (`INSTANT.RESTRICTION_ES`). Les lignes `N/A => ERROR` sont refusées, d'où `NA_REJET`.

## 3. Valeurs statiques hors d'INTEGER (LRM 3.6.1, 4.6, 5.5)

- **Nombre nommé en contexte entier** : `RESOLVE_EXP` lui donne le type du contexte, comme à un littéral (avant : seulement en contexte fixe). Un paramètre actuel nombre nommé passe par `CODE_USED_OBJECT_ID`, qui contrôle la valeur dans le type de base (`CODE_VALEUR_STATIQUE`). Avant, l'expression d'initialisation du nombre était codée telle quelle (c46014a : `IDENT_INT (MAX_INT)`).
- **Boucle `for` sur INTEGER** : une borne statique non représentable sur 32 bits lève `CONSTRAINT_ERROR`, que l'intervalle soit nul ou non (`INSTRUCTIONS.HORS_32_BITS`, c55b08a). `PRINT_NUM` peut écrire des zéros de tête : ils sont sautés (un premier essai perdait c55b05a).

## 4. Réels (LRM 4.5.5, 4.10, 11.1)

- **Division flottante par zéro** : `NUMERIC_ERROR`, puisque `'MACHINE_OVERFLOWS` vaut vrai (`CONTROLES.CODE_FLOAT_ZERO_DIVIDE_CHECK`, même idiome `DUP` que le contrôle entier). Le contrôle porte sur `"/"` et sur `A ** (-N)` (c4a012a, c4a012b, c4a013a).
- **Comparaison statique de réels universels** : la valeur pliée exactement par le frontal (rationnels) est émise. Avant, le calcul était refait en double à l'exécution (`0.1 * 0.1 /= 0.01`, c4a010a).

## 5. Divers

- **c38102e** : attribut d'un type incomplet complété par un dérivé flottant ; `PREFIX_TYPE_SPEC` prend la vue complète (`'MANTISSA` rendait 53).
- **c87b50a** : `P.F`, où `F` renomme un littéral d'énumération, se code par la position du littéral (comme l'appel direct). Avant, l'appel de procédure plantait.
- **ce3208a** (AI-00048) : `TEXT_IO.CLOSE` d'un fichier qui est l'entrée ou la sortie par défaut lui laisse son `SLOT` fermé, comme aux copies. `OPEN` de ce fichier dans l'autre sens lève `MODE_ERROR`.
- **c36202c** : `'LENGTH` d'une marque de tableau à bornes 64 bits (`MAX_INT .. MIN_INT`) se calcule en `LONG_INTEGER`. Avant, `DI` plantait. Le test échoue encore sur l'objet : les bornes d'un objet tableau sont rangées sur 32 bits.

## 6. Restent

- **Indices 64 bits** (bornes d'objet tableau sur 32 bits) : c36202c, c41106a, c43215a, c52103x, c52104x.
- **Clause de représentation générale** (plus de 64 bits, décalages non nuls) : cd1c04e ; agrégat d'un article représenté à champ de plus de 30 bits.
- **`PRAGMA PACK`** : cda201a.
- **Instances** : cc1224a (`_FARR1.use__info` d'un formel tableau contraint dans une instance), c83027c (discriminant homonyme dans une instance).
- **Résolution** : c87b37f (préférence sans conversion implicite, LRM 4.6(15)), c87b35b.
- **Autres** :
  - c4a011a (précision `MAX_DIGITS`) et c4a013b (valeur statique de plus de 160 chiffres) ;
  - c45524a ;
  - c37213l, c64103a, cb1010b (plantages à l'exécution) ;
  - c32001b, c36204a, c46043a (trous de l'expanseur).

## 7. Validation (contre la référence du lot 107)

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_108f`) | 1 879 PASSED, 0 perdu |
| Série C, T2 (`camp_108t2`) | 1 879 PASSED, 0 perdu |
| Divergence T1/T2 | aucune |
| Série A (`camp_108e`) | 116, 0 perdu |
| Série B (`camp_108d`) | 1 146 + 27, `compare_b.py` : critère tenu, 0 transition |
| Témoins | voir `temoins_lot108.md` (+ `legal108`) |
| Point fixe T2 = T3 | 12 176 600 octets |
| Deux compilateurs | `T_b` = T2t ; `T_a` (sources du lot 108 compilées par le T2 du lot 107) fait 736 octets de moins : ce compilateur n'émet pas les nouveaux contrôles (division flottante, nombre nommé en paramètre) |
| fasmg `-p50` | 12 186 656 octets, 23 passes |

Le runtime a changé (`_standrd.adb`, `text_io.adb`) : toute campagne doit être refaite par `prepare`.

## 8. Suite

Le plan convenu (A, B, C hors bibliothèque, reprise d'erreur et tasking) est parcouru. Les restes du § 6 sont des chantiers plus larges qu'un test isolé : indices 64 bits, représentation générale des articles, `PACK`, résolution avec préférence universelle.
