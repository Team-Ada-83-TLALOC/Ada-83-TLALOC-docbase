# Témoins du lot 94

Deux témoins neufs, dans `tests_TLALOC/`. Les deux ont été vérifiés avec gnat (`-gnat83 -gnatc`).

## ordre94.ada

Ordre et unicité des évaluations de contraintes (LRM 3.2, 3.6.1, 3.7, 4.3.2) :
- contraintes de composants de record évaluées dans l'ordre des composants (c37010a) ;
- `L1, L2 : LINK (G) := NEW CELL'(DER, F)` : une évaluation de la contrainte par objet, avant la valeur initiale (c32001d) ;
- `C1, C2 : CELL (G) := INIT (…)` : record initialisé par un appel (c32001e) ;
- `A1 : ARRAY (1 .. 3) OF INTEGER RANGE 1 .. F * 10` : sous-type composant anonyme évalué une fois, et contrôlé à l'affectation (c32107a C) ;
- `A1 : ACCA (1 .. G) := NEW ARR (1 .. DER)` : bornes d'un accès à tableau relues, pas réévaluées (c32107a G) ;
- `NEW VECTOR'(1 .. F => F)` : la borne du choix est évaluée une fois, et l'expression une fois par composant.

Avec le lot 93 : échoue (« ORDRE DES COMPOSANTS »), puis CONSTRAINT_ERROR non rattrapée.

## divers94.ada

- Défaut `X : IN INTEGER := A` d'un formel générique, suivi d'un formel `A` : c'est l'objet `A` englobant (c83024a).
- Paquetage dont un objet `B : INTEGER := A` précède la déclaration de `Q.A` (LRM 8.3).
- Types dérivés de formels génériques entier, flottant et fixe, avec deux instances (actuels `PETIT` et `INTEGER`) : `'FIRST`, `'LAST`, conversion d'un littéral réel, `'MANTISSA`, `'SMALL`, `'AFT`, `'FORE` (cc1227a, c38102e).
- `T_FIXED'AFT` pour `DELTA 0.01` : 2 (LRM 3.5.10).
- Composant absent de la variante courante : CONSTRAINT_ERROR pour un objet, une cible d'affectation, un objet d'accès, un appel de fonction et un paramètre ; un composant présent se lit normalement (c41304b).

Avec le lot 93 : l'expanseur plante (type dérivé d'un formel).

## Résultat

195 témoins. Avec T1 comme avec T2, 185 / 195 passent ; les 10 autres sont, comme avant, les fichiers sans verdict REPORT (voir `temoins_lot77.md`).
