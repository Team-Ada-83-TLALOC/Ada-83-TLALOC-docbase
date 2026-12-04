# Témoins du lot 84 : contrôles absents, premières grappes

*Commit local `4c19f79`, sur `0926198` (lot 83, appliqué par l'utilisateur). Note `conception_lot84.md` ; parties C, D, E à valider.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `ctrl1` | `ctrl1.ada` | Paquetage générique à type formel privé `T` et objets formels `C, D : T`, instancié avec un tableau contraint ; `NEW INTEGER'(7)` pour `ACCESS INTEGER RANGE IDENT_INT (2) .. IDENT_INT (6)` : `CONSTRAINT_ERROR`, et `4` accepté ; `NEW CA13` pour `ACCESS UA (2 .. 4)` : `CONSTRAINT_ERROR`, et `NEW CA24'(7, 8, 9)` accepté ; fonction qui finit sans `RETURN` : `PROGRAM_ERROR`, et handler qui finit sans `RETURN` : `PROGRAM_ERROR` propagée après le handler ; `Y := (1, 2)` pour `Y : UA (IDENT_INT (5) .. IDENT_INT (7))` : `CONSTRAINT_ERROR`, et `(1, 2, 3)` accepté ; composant `COULEUR RANGE ROUGE .. VERT` : `BLEU` refusé |

Le témoin plante avec le compilateur du lot 83 (objet formel) et passe avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 155 témoins (154 + 1), T1 (`camp_84h`) et T2 (`camp_84ht2`) | tous passent (154/164 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_83h`) | 1 452 → **1 466** (+14), 0 perdu |
| Campagne T2 (référence `camp_83t2`) | 1 452 → **1 466** (+14), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| « NOT RAISED » | 60 → 49 |
| Plantages et TROU de l'expanseur | 31 → 30 ; 11 hors chapitre 13 |
| Point fixe T2 = T3 | 10 255 712 octets |
| Mêmes sources, deux compilateurs (T2 du lot 83) | `T_b` = T2t ; `T_a` (10 222 744) ≠ T2t : sans les levées de fin de fonction (1 161 sites) |
| fasmg `-p50` | 10 265 072 octets, 22 passes |

Gagnés : c32112a, c32112b, c34005c, c34005f, c34005l, c34005o, c48007c, c48009a, c48009h, c52013a, c65003a, c65003b, c74409b, cc3128a.
