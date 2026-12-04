# Témoins du lot 81 : plantages de l'expanseur, vues partielles

*Commit local `62424c4`, sur `82eb9f0` (lot 80, appliqué par l'utilisateur). Note `conception_lot81.md`, à valider.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `plant2` | `plant2.ada` | `DP'SIZE`, `DP` dérivé d'un privé hors du paquetage ; `S'FIRST`, `S'LAST` d'un privé scalaire dans le corps ; record à discriminant de type privé ; `ARRAY (X2) OF X1`, `X1` et `X2` d'abord incomplets, et `TX'LENGTH` ; `K IN PK.PETIT` ; `FLOAT (INTEGER'SUCC (K))` ; discriminant d'agrégat `A (IDENT_INT (1)) - 1` |

Le témoin plante avec le compilateur du lot 80 (`idl.adb:406`) et passe avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 152 témoins (151 + 1), T1 (`camp_81g`) et T2 (`camp_81t2`) | tous passent (151/161 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_80i`) | 1 434 → **1 443** (+9), 0 perdu |
| Campagne T2 (référence `camp_80t2`) | 1 434 → **1 443** (+9), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Plantages et TROU de l'expanseur | 58 → 42 (T1), 41 (T2) ; 22 hors chapitre 13 |
| Point fixe T2 = T3 | 10 105 496 octets |
| Mêmes sources, deux compilateurs (T2 du lot 80) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 114 856 octets, 22 passes |

Gagnés, sur T1 et T2 : c34009a, c34009g, c38102a, c74207b, c74306a, c83031c, cd1009v, cd5011s, cd7202a.
