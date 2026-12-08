# Témoins du lot 106

*6 décembre 2026. Lot 106 : clauses de représentation (familles cd1*, cd2*, bd1* à bd5*).*

`tous_temoins.sh` : **194 / 204** avec T1 (`C=camp_106l`) et avec T2 (`C=camp_106lt2`). Les dix témoins qui ne passent pas sont les mêmes qu'aux lots précédents (unités multiples, sans programme principal autonome).

## Nouveau témoin : `legal106.ada`

Programme légal, auto-jugeant (`REPORT`), que les contrôles neufs du frontal doivent accepter et qui exerce les corrections de l'expanseur :

- clauses après des occurrences non forçantes : sous-type `CLAIRE IS COULEUR RANGE ROUGE .. BLEU` (littéraux, pas de nom de type dans une expression), composant d'un tableau, spécification de sous-programme sans valeur par défaut ;
- tailles minimales légales : énumération représentée sur 3 bits (valeurs 1 à 7), entier `0 .. 127` sur 7 bits, fixe `DELTA 2.0 ** (-4) RANGE 0.0 .. 8.0` sur 7 bits (borne supérieure à un small au-delà du champ), accès sur 64 bits, avec `STORAGE_SIZE` ;
- clause d'énumération dans la partie privée pour un type de la partie visible ;
- `DERIVE'SIZE = 7`, `DERIVE` dérivé d'un type privé, à clause propre ;
- `R.N'SIZE`, composant à sous-type anonyme `INTEGER RANGE 0 .. 127` ;
- `AP (1)'FIRST`, `AP (2)'LAST`, `AP (2)'LENGTH`, composants d'un tableau d'accès à `STRING` ;
- `2 ** N`, N = 0 et 3.

Résultats : PASSED avec T1 et T2 du lot 106 ; avec le compilateur du lot 105, plantage de l'expanseur (`A (I)'FIRST`).

Les contrôles d'illégalité (occurrences forçantes, préfixes, doublons, tailles, recouvrements) sont couverts par les tests B de l'ACVC eux-mêmes (42 gagnés, § 1 de la note).
