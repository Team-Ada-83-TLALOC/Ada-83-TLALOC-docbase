# Témoins du lot 85 : accès avant élaboration

*Commit local `b6f283d`, sur `4c19f79` (lot 84, appliqué par l'utilisateur). Note `conception_lot85.md`, à valider.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `abe1` | `abe1.ada` | `PROGRAM_ERROR` si l'appel précède le corps : `V : INTEGER := F (1)` dans un bloc ; procédure appelée par un corps de paquetage intérieur, qui appelle une fonction dont le corps vient plus loin (l'exception est rattrapée dans la procédure) ; valeur par défaut d'un paramètre `A : INTEGER := H`. Pas d'exception après l'élaboration (`P.G`), ni pour un paquetage générique instancié (`NG.DOUBLE`). Trois exceptions sont comptées |

Le témoin échoue avec le compilateur du lot 84 (aucune exception) et passe avec T1 et T2.

## Témoins corrigés

`hom1`, `hom2`, `hom3`, `priv1`, `privpar1`, `aggoth1` appelaient une fonction avant l'élaboration de son corps : c'est de l'Ada erroné (LRM 3.9), qui lève désormais. Ils appellent maintenant après l'élaboration (`conception_lot85.md` § 4). Ils passent avec les lots 84 et 85.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 156 témoins (155 + 1), T1 (`camp_85g`) et T2 (`camp_85gt2`) | tous passent (155/165 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_84h`) | 1 466 → **1 471** (+5), 0 perdu |
| Campagne T2 (référence `camp_84ht2`) | 1 466 → **1 471** (+5), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| « NOT RAISED » | 49 → 44 |
| Point fixe T2 = T3 | 10 362 896 octets |
| Mêmes sources, deux compilateurs (T2 du lot 84) | `T_b` = T2t ; `T_a` (10 276 536) ≠ T2t : sans drapeaux d'élaboration |
| fasmg `-p50` | 10 372 256 octets, 22 passes |

Gagnés : c39006a, c39006b, c39006c, c39006d, c39006g.
