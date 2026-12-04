# Témoins du lot 83 : plantages isolés, sous-types composants scalaires

*Commit local `0926198`, sur `4316f45` (lot 82, appliqué par l'utilisateur). Note `conception_lot83.md` ; partie B à valider.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `plant3` | `plant3.ada` | `T'DELTA`, `T` fixe à bornes dynamiques, et `T'BASE'DELTA` d'un dérivé ; `RETURN LEFT - RIGHT` dans le corps d'un opérateur d'un privé ; `G (PRIV (CONS))`, `CONS` constante différée, `PRIV` dérivé d'un privé ; `(5 .. 6 => "")` à deux dimensions ; `I : INTEGER := F (D)` dans un record à discriminant ; `C1 : TA := X1` en composant ; composant `INTEGER RANGE L .. R` : `CONSTRAINT_ERROR` à l'affectation hors bornes, pas dedans ; conversions `UA (U1)` (mêmes composants), `UB (U1)` (composants différents : `CONSTRAINT_ERROR`), `F3 (G1)` (`DIGITS` différents : `CONSTRAINT_ERROR`) ; `UA (RC1.C8)` et `A4 (RC1.C8)`, composant sélecté vers une cible non contrainte puis contrainte |

Le témoin plante avec le compilateur du lot 82 et passe avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 154 témoins (153 + 1), T1 (`camp_83h`) et T2 (`camp_83t2`) | tous passent (153/163 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_82i`) | 1 448 → **1 452** (+4), 0 perdu |
| Campagne T2 (référence `camp_82it2`) | 1 448 → **1 452** (+4), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Plantages et TROU de l'expanseur | 37 → 31 (T1) ; 12 hors chapitre 13 |
| Point fixe T2 = T3 | 10 196 784 octets |
| Mêmes sources, deux compilateurs (T2 du lot 82) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 206 144 octets, 22 passes |

Gagnés : c37007a, c43214a, c74302b, c83031a.
