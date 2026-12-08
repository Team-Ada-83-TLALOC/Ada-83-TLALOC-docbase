# Témoins du lot 105

*6 décembre 2026. Lot 105 : attributs des types à virgule fixe (famille c35a*) ; 2 ** 0 à l'exécution.*

`tous_temoins.sh` : **193 / 203** avec T1 (`C=camp_105l`) et avec T2 (`C=camp_105lt2`). Les dix témoins qui ne passent pas sont les mêmes qu'au lot 104 (unités multiples, sans programme principal autonome).

## Nouveau témoin : `fixe105.ada`

Programme légal, auto-jugeant (`REPORT`), qui exerce chaque correction du lot :

- `2 ** IDENT_INT (0)`, `2 ** IDENT_INT (1)`, `2 ** IDENT_INT (10)` : le codage `2 SHL (N - 1)` rendait 0 pour N = 0 (§ 7 de la note) ;
- `'FORE` de `DELTA 0.25 RANGE -0.5 .. 0.5` (2), de `DELTA 0.1 RANGE -10_000.0 .. 10_000.0` (6), de `DELTA 1.0 / 1024.0 RANGE 0.0 .. 1.0` (2), et `'AFT` ;
- `T1 (STANDARD."*" (X1, X2))` et `T1 (STANDARD."/" (X1, X2))` : interception fixe × fixe avec un nom sélectionné ;
- `T'SMALL`, `T'LARGE` d'un formel `DELTA <>` dans une instance, et `T'SAFE_LARGE = T'BASE'SAFE_LARGE`, `T'SAFE_SMALL = T'BASE'SAFE_SMALL` (pliage dans la copie, `REPLIER_ATTRIBUT`) ;
- `ST'FIRST > -ST'LARGE` et `ST'LAST < ST'LARGE` pour un sous-type à borne dynamique de delta 2.0 ** (-63) ('LARGE en contexte fixe) ;
- `'MANTISSA` = 63 d'un type de delta 2.0 ** (-64) et de bornes ±0.5 (small sous 2 ** (-63)) ;
- un nombre nommé voisin de 2 ** 53, `((2.0 ** 62 - 1.0) + 2.0 ** 62) * PIXEL'SAFE_SMALL`, comparé à `PIXEL'SAFE_LARGE` (littéral flottant exact émis par T2).

Résultats : PASSED avec T1 et T2 du lot 105 ; avec le compilateur du lot 104, plantage à la compilation.
