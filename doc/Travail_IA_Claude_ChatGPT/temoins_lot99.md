# Témoins du lot 99

*5 décembre 2026. Lot 99 : usage des types privés formels (LRM 12.3.2, AI-00037), correspondance des composants et des désignés au niveau du sous-type (12.3.4, 12.3.5), `others` hors d'un contexte contraint (4.3.2), renommage d'un formel tableau non contraint (expanseur).*

## Résultats

`tous_temoins.sh` : **189 / 199** avec T1 (`C=camp_99m`) et **189 / 199** avec T2 (`C=camp_99mt2`). Les dix sans verdict REPORT sont ceux des lots précédents (`array_test1…3`, `mini_sc`, `mini_u4u5`, `multiunit_test`, `retpkg1`, `sublvl_test`, `test_ren0`, `visel_test`).

## Témoin modifié : `aggoth1.ada`

Deux agrégats `AD'(5 => 5, 7 => 7, OTHERS => 0)` et `AD'(5 => 5, OTHERS => 0)` portaient sur un sous-type à bornes dynamiques, `ARR (IDENT_INT (4) .. IDENT_INT (7))`. Avec `others` et d'autres choix, la contrainte d'indice doit être statique (LRM 4.3.2 ; b43201b C), et le lot 99 les refuse. Les sous-types deviennent `ARR (4 .. 7)` et `ARR (1 .. 3)`. Le placement des choix nommés et la levée de CONSTRAINT_ERROR pour le choix 5 hors de `1 .. 3` sont toujours éprouvés. Le témoin passe avec le T1 du lot 98 comme avec celui du lot 99.

## Nouveau témoin : `legal99.ada`

Programme légal que les contrôles du lot 99 doivent accepter. Il passe avec le T1 du lot 99. Le lot 98 le refuse : il exigeait à tort un corps pour `EXTERNE`, et refusait à tort `RETURN (VERT => 2, OTHERS => 1)`.

- **Formels privés (12.3.2).** `UTILISE` emploie son formel `T` pour une variable, un allocateur `NEW T`, un composant d'article et de tableau, et comme parent du type privé `PRIV.PT`. Il est instancié avec `INTEGER`, `CREC` (contraint), `DREC` (discriminant par défaut, AI-00037) et `TAB3` (tableau contraint). `CONSTANTE`, dont le formel ne sert qu'à une constante et au résultat, est instanciée avec `TAB` et `STRING`, non contraints. `EX.INTERNE`, générique déclaré dans l'instance `EX` d'`EXTERNE`, est instancié avec `DREC`. `EXTERNE` n'exige pas de corps.
- **Sous-types (12.3.4, 12.3.5).** `CORRESPOND (CREC, ACREC, ATAB3)` : composant `CREC` contraint des deux côtés, désigné `TAB3` contraint des deux côtés.
- **`others` (4.3.2).**
  - Objet : `(10, OTHERS => 0)`, `(OTHERS => 4)`.
  - Affectation : `(1, 20, OTHERS => 1)`.
  - Paramètre à choix nommés : `SOMME ((3 => 5, OTHERS => 2))`.
  - Qualification : `TAB3'(OTHERS => 1)`.
  - Résultat à choix nommés : `RETURN (VERT => 2, OTHERS => 1)`.
  - Choix nul seul : `VIDE : CONSTANT TAB := (1 .. 0 => 0)`.
- **Renommage (expanseur).** `MARQUE (T : IN OUT TAB)` renomme `T` et écrit `R (R'LAST) := R'FIRST + R'LENGTH`.

En chemin, le témoin a rencontré quatre défauts anciens de l'expanseur, présents au lot 98, qu'il évite (`conception_lot99.md` § 8). Il s'agit d'un agrégat ou d'un allocateur qualifié nommant l'objet formel dans la spécification d'une instance, de `NEW T'(X)` d'un type composite, de `RETURN A (1)` d'un tableau formel de composites, et de STORAGE_ERROR sur un article mutable à discriminant `INTEGER`. Le discriminant de `DREC` est donc de sous-type `PETIT` (0 .. 10).
