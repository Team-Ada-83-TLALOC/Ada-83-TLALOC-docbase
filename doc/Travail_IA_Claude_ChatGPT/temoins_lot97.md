# Témoins du lot 97

*5 décembre 2026. Lot 97 : conformité (LRM 6.3.1), renommages (8.5, 12.3.6), sous-composants dépendant d'un discriminant (8.5, 12.3.1), choix d'agrégat (4.3.2), types incomplets (3.8.1). Tout est dans le frontal.*

## Résultats

`tous_temoins.sh` : **187 / 197** avec T1 (`C=camp_97n`) et avec T2 (`C=camp_97nt2`). Les dix sans verdict REPORT sont ceux des lots précédents.

## Nouveau témoin : `legal97.ada`

Programme légal que les contrôles du lot 97 doivent accepter. Il passe avec le T1 du lot 96 comme avec celui du lot 97.

- **Conformité (6.3.1).** `PROC_A (X : P.S := P.V; Y : IN INTEGER := 16#10#)` et son corps `(X : S := V; Y : IN INTEGER := 16)` ; défauts identiques avec attribut, opérateur, agrégat qualifié ; `1E2` contre `100` ; discriminants d'un privé (`PRIV (D : INTEGER := 1)`) et d'un incomplet (`NOEUD (N : INTEGER := 0)`) répétés à l'identique.
- **Conversion en actuel `out` (6.4.1).** `SORTIE (PETIT (N))`, la marque du formel.
- **Renommages (8.5).** Constante, composant d'une constante, composant non dépendant (`V1.FIXE`) d'une variable non contrainte, composant de variante d'une variable contrainte (`V2.VAR`, `V2 : ART1`), composant désigné par un accès (`L1.VALEUR`), sous-programme renommé avec les mêmes modes (`AUTRE_SORTIE`).
- **Objet générique `in out` (12.3.1).** `V1.FIXE`, `V2.VAR`.
- **Agrégats (4.3.2).** `(1 .. 2 => 1, 3 => 2, 4 .. 6 => 3)`, `(6 | 5 => 4, 1 .. 4 => 0)`, `TAB'(2 => 7, OTHERS => 0)`, agrégat à deux dimensions à choix énumérés.
- **Incomplet (3.8.1).** Type accès avant la déclaration complète, allocateur contraint ensuite.

Notes d'Ada 83 : un agrégat nommé avec `others` en valeur initiale d'un objet est refusé par TLALOC hors d'une qualification (règle du frontal, antérieure) ; le témoin qualifie l'agrégat.
