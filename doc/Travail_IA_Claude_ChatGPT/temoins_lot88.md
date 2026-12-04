# Témoins du lot 88 : bornes des littéraux chaîne et de « & », contraintes d'accès anonymes, tranches, recouvrements

*Commit local `e3455eb`, sur `2b0276c` (lot 87, appliqué par l'utilisateur). Note `conception_lot88.md`.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `litborne1` | `litborne1.ada` | Bornes d'un littéral chaîne d'un type non contraint, `S'FIRST ..` (statique et dynamique) : en paramètre, en retour de fonction, en constante. Bornes de « & » : `"ABC" & STR2'(7 .. 8 => 'D')` vaut `2 .. 6` ; un opérande gauche nul donne l'opérande droit ; `S (3 .. 4) & "XY"` vaut `3 .. 6`. Trois `CONSTRAINT_ERROR` comptés : littéral trop long pour `S`, littéral nul à `S'FIRST` = `BASE'FIRST`, caractère hors du sous-type composant |
| `recouv1` | `recouv1.ada` | Agrégat qui lit sa cible (`A := (1, A (1), A (2), A (1))`). Tranches d'un même objet copiées en montant et en descendant. Tranche hors des bornes de son préfixe : `CONSTRAINT_ERROR`. Tranche nulle hors bornes admise |
| `acccontr1` | `acccontr1.ada` | `CONSTRAINT_ERROR` pour une contrainte d'accès anonyme hors du sous-type du discriminant ou de l'indice. Six cas comptés : objet `ACC (E)`, composant de tableau et de record, désigné `ACCESS ACC (E)`, allocateurs `NEW ACC (E)` et `NEW A_UA (1 .. 6)`. Valeurs licites admises |

Les trois échouent avec le compilateur du lot 87, et passent avec T1 et T2.

## Témoin récrit

`concat1` (lot 30) attendait des bornes `1 .. N` pour `S5 & "FG"` et `VIDE & S5`, et indexait `B (1 .. 5)` sur `S5 & INTEGER'IMAGE (I)`, alors que `S5` est `(3 .. 7)`. C'était de l'Ada erroné, comme les témoins récrits au lot 85 : la borne inférieure du résultat est celle de l'opérande gauche, et l'opérande droit si le gauche est nul (LRM 4.5.3). Il attend maintenant `3 .. 9`, `3`, puis `B (3 .. 7)`.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 164 témoins (161 + 3), T1 (`camp_88d`) et T2 (`camp_88dt2`) | tous passent (163/173 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_87c`) | 1 496 → **1 517** (+21), 0 perdu |
| Campagne T2 (référence `camp_87ct2`) | 1 496 → **1 517** (+21), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 10 720 168 octets |
| Mêmes sources, deux compilateurs (T2 du lot 87) | `T_b` = T2t ; `T_a` (10 624 696) ≠ T2t, expliqué dans la note § 8 |
| fasmg `-p50` | 10 729 624 octets, 22 passes |

Gagnés : c36204b, c36304a, c37210a, c37211e, c41204a, c42005a, c42006a, c42007a, c42007b, c42007c, c42007d, c42007e, c43205e, c45342a, c45344a, c48008b, c48008d, c52102a, c52102b, c52102c, c52102d.
