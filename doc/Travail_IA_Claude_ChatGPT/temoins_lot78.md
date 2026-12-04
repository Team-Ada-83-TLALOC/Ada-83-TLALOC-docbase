# Témoins du lot 78 : fin des génériques

*Commit local `3aa62c4`, sur `0be575c` (lot 77, livré). Note `conception_lot78.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `gensep3` | `gensep3.ada` | corps générique à sous-unités, dans la même compilation (ca3011a) ; la sous-unité paquetage a sa propre souche (sous-sous-unité) |
| `gensep4` | `gensep4_0.ada`, `gensep4_1.ada`, `gensep4.ada` | les mêmes, compilés à part : chargement des `.SUB` de proche en proche et greffe |
| `gensep5` | `gensep5.ada` | instance faite avant la sous-unité du corps générique, dans la même compilation : l'instanciation attend le corps complet |
| `genord1` | `genord1.ada` | actuels explicites évalués d'abord, puis défauts des formels objets dans l'ordre des formels (LRM 12.3, cc3123b) ; formel `STRING` à défaut ; formel fonction de défaut `"&"`, et `P.S` en opérande (cc1307a) |
| `genact1` | `genact1.ada` | discriminants d'un type formel privé (cc1204a) ; contraintes d'un formel `in out` prises à l'actuel (cc1111a) ; paramètre `in out` d'un sous-programme formel, actuel renommant (cc3606b) ; composant d'un sous-type contraint de type privé (cc3407d) |

Les cinq échouent avec le compilateur du lot 77 et passent avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 148 témoins (143 + 5), T1 (`camp_78f`) et T2 (`camp_78ft2`) | tous passent |
| Campagne T1 (référence `camp_77h`) | 1 406 → **1 416** (+10), 0 perdu |
| Campagne T2 (référence `camp_77g2`) | 1 406 → **1 416** (+10), 0 perdu |
| Divergence T1/T2 | c36202c seul, comme aux lots 76 et 77 (non PASSED des deux côtés) |
| Point fixe T2 = T3 | 10 088 624 octets |
| Mêmes sources, deux compilateurs (T2 du lot 77) | `T_b` = T2t ; `T_a` ≠ T2t par `TLALOC.FINC` seul, expliqué (note, § 5) |
| fasmg `-p50` | 10 097 944 octets, 21 passes |

Gagnés, sur T1 et T2 :

- ca3011a : corps générique à sous-unités ;
- cc1204a, cc1111a, cc3606b, cc3123b : correspondances formel / actuel ;
- cc1307a : `P.S` en opérande ;
- cc3407d : composant de type privé contraint ;
- c32107c, c64104n, c64104o : actuel `in out` renommant ou à clause d'adresse, hors génériques.

Autres verdicts changés, sans PASSED en jeu :

- ca2009c (FAILED) et ca2009f (COMPIL_ERREUR) → `NA_REJET`, par la règle du harnais ;
- c37211b : COMPIL_PLANTE → FAILED ; c37211c : COMPIL_PLANTE → CODE_KO ;
- cc3128a : CODE_KO → FAILED (contrôle de valeur d'accès, note § 6).

## Essais non retenus comme témoins

- `gio1`, `gio2`, `inout1`, `inout2`, `gdef2` … `gdef6`, `andthen1` : couverts par les nouveaux témoins.
- `gin1` : contrôle des discriminants à l'initialisation d'un objet contraint. Il échoue aujourd'hui, hors génériques aussi (note, § 6).
- `accsel1`, `accsel2` : `X.H.A (I)`, prochain lot.
