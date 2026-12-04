# Témoins du lot 90 : clauses de représentation

*Commit local `7661546`, sur `655ad44` (lot 89). Note `conception_lot90.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Ce qu'il vérifie |
|---|---|
| `repalig1` | Clause de record alignée : ordre changé et trous (`C AT 0`, `A AT 8`, `B AT 16`) sur un dérivé à clause propre ; `'POSITION`, `'FIRST_BIT`, `'LAST_BIT` ; agrégat, affectation de composants, égalité ; dérivé sans clause (`REC2`, disposition héritée) ; conversions `REC1 (R)`, `REC (R1)`, `REC (R2)` avec changement de représentation ; discriminant placé après un composant ; clause sur la vue complète d'un type privé |
| `taille1` | `'SIZE` donné dans la partie privée pour un type privé limité (5) et pour un type d'abord incomplet (3) ; conversion non contrôlée vers un type à `'SIZE` de 5 bits (signé : `16#19#` → −7, bits hauts ignorés) et de 3 bits (non signé : `16#FF#` → 7) |
| `collect1` | `'STORAGE_SIZE` d'un type d'accès : `STORAGE_ERROR` passé 64 octets, collection partagée par le dérivé ; 1 000 allocations sans clause |
| `geninst10` | Instances de `ECHO` dans la partie visible et dans la partie privée d'un paquetage générique ; deux instances du paquetage, chacune avec ses propres types et ses propres corps d'instance |

Avec le compilateur du lot 89, les quatre échouent :

| Témoin | Échec au lot 89 |
|---|---|
| `repalig1` | pas d'exécutable (TROU `at mod`) |
| `taille1` | `PAS D ATTRIBUT CD_IMPL_SIZE DANS [DN_L_PRIVATE]` |
| `collect1` | `PAS DE STORAGE_ERROR` |
| `geninst10` | `NOEUD INVALIDE EN COPIE GENERIQUE DN_SUBPROGRAM_BODY` |

Les quatre passent avec T1 et T2, et `gcc -gnat83 -gnatc` les accepte.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 172 témoins (168 + 4), T1 (`camp_90c`) et T2 (`camp_90ct2`) | tous passent (171/181 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_89e`) | 1 537 → **1 559** (+22), 0 perdu |
| Campagne T2 (référence `camp_89et2`) | 1 537 → **1 559** (+22), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 10 945 232 octets |
| Mêmes sources, deux compilateurs (T2 du lot 89) | `T_b` = T2t ; `T_a` ≠ T2t (un `SD` → `SQ`, `IDL-IDL_MAN`) |
| fasmg `-p50` | 10 954 808 octets, 22 passes |

Gagnés, sur T1 et T2 :

- c46051c ;
- cd1009a, cd1009h, cd1009i, cd1009n, cd1009o, cd1009p, cd1009q, cd1009x, cd1009y, cd1009z ;
- cd3014f, cd3015e, cd3015f, cd3015k ;
- cd4041a, cd4051a, cd4051b, cd4051c, cd4061a ;
- cd7204c, cd7205c.
