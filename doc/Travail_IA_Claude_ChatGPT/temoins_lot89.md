# Témoins du lot 89 : qualification, « & » à composants non scalaires, paramètres tableau, agrégats contrôlés avant écriture

*Commit local `655ad44`, sur `e3455eb` (lot 88, appliqué par l'utilisateur). Note `conception_lot89.md`.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `qualif1` | `qualif1.ada` | `CONSTRAINT_ERROR` quand les bornes d'un agrégat qualifié diffèrent de celles du sous-type contraint. Six cas comptés : affectation, agrégat nul, deux dimensions, allocateur, actuel d'un appel, constante non contrainte. Septième cas : conversion `ACREC3 (R)` d'un accès dont le désigné a le mauvais discriminant. Les formes licites passent : `A := SARR'(1 .. 1 => 7)` glisse à l'affectation |
| `concat2` | `concat2.ada` | « & » à composants record (composant isolé à gauche, à droite, entre parenthèses) et tableau (`P1 & PAIRE'(3, 1)`). Bornes du résultat : deux nuls (`2 .. 0`), droit nul, gauche nul. `CONSTRAINT_ERROR` quand le résultat sort du sous-type d'indice `1 .. 10` |
| `paramtab1` | `paramtab1.ada` | `CONSTRAINT_ERROR` avant l'appel pour un objet tableau actuel aux bornes différentes de celles du formel contraint. Trois cas comptés : mode `in` à deux dimensions, mode `out`, mode `in` aux bornes différentes et de même longueur. Actuel aux mêmes bornes admis. `P (PETIT (M))` en mode `out` avec `M = 20` : pas d'exception, `M` vaut −10 au retour |
| `agrchk1` | `agrchk1.ada` | Agrégat dont un composant sort de son sous-type : `CONSTRAINT_ERROR` et cible intacte, pour un record et un tableau, à bornes statiques et dynamiques (quatre cas). Valeur par défaut `INTEGER RANGE 1 .. 10 := IDENT_INT (0)` : `CONSTRAINT_ERROR` |

Les quatre échouent avec le compilateur du lot 88 : `concat2` par SIGSEGV, les trois autres sont FAILED. Ils passent avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 168 témoins (164 + 4), T1 (`camp_89e`) et T2 (`camp_89et2`) | tous passent (167/177 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_88d`) | 1 517 → **1 537** (+20), 0 perdu |
| Campagne T2 (référence `camp_88dt2`) | 1 517 → **1 537** (+20), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 10 828 424 octets |
| Mêmes sources, deux compilateurs (T2 du lot 88) | `T_b` = T2t ; `T_a` (10 823 040) ≠ T2t, sans les contrôles neufs |
| fasmg `-p50` | 10 837 880 octets, 22 passes |

Gagnés : c32117a, c37008a, c45343a, c45345a, c45345c, c45345d, c45347a, c45347b, c45347c, c45347d, c46054a, c47007a, c48009e, c48009f, c52012a, c52012b, c61008a, c62009a, c64104c, c64105a.
