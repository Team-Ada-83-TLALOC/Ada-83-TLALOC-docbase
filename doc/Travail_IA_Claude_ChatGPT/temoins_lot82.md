# Témoins du lot 82 : patrons des sous-types anonymes

*Commit local `4316f45`, sur `62424c4` (lot 81). Note `conception_lot82.md`, validée le 3 décembre.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `anon1` | `anon1.ada` | Dans un bloc `DECLARE`, des bornes dynamiques comptées par une fonction `F` (chaque appel incrémente un compteur) : types d'accès `ACC1`, `ACC2`, `ACCD` à désigné anonyme contraint (`_ACC1__desig`…) ; tableau `MAT` à composant `STRING (F (3) .. 5)` et `NC` à composant `STRING (1 .. F (2))` (`__comp`) ; allocateur `NEW ARR1 (F (4) .. F (6))` (patron local) ; `G'FIRST`, `G'LAST`, `G'RANGE`, `G` fonction rendant un accès à un tableau contraint ; type privé dont la vue complète est un accès contraint |

Le compteur vérifie que chaque contrainte est élaborée une fois, à sa déclaration. Le témoin échoue avec le compilateur du lot 81 et passe avec T1 et T2. `G'RANGE` y est employé une seule fois, le préfixe étant encore évalué deux fois (défaut connu).

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 153 témoins (152 + 1), T1 (`camp_82i`) et T2 (`camp_82it2`) | tous passent (152/162 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_81g`) | 1 443 → **1 448** (+5), 0 perdu |
| Campagne T2 (référence `camp_81t2`) | 1 443 → **1 448** (+5), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Plantages et TROU de l'expanseur | 42 → 37 (T1) ; 18 hors chapitre 13 |
| Point fixe T2 = T3 | 10 145 608 octets |
| Mêmes sources, deux compilateurs (T2 du lot 81) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 154 968 octets, 22 passes |

Gagnés : c38002a, c38002b, c38201a, c41104a, c43214f.
