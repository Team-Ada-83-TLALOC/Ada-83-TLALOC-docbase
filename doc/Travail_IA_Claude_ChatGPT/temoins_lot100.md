# Témoins du lot 100

*6 décembre 2026. Lot 100 : contraintes sur une marque et attributs de tableau (LRM 3.3.2, 3.8), types incomplets (3.8.1), parent dérivé dans une partie visible (3.4), attributs sur une vue privée et `T'CONSTRAINED` (7.4.2) ; trois défauts d'instance de l'expanseur.*

## Résultats

`tous_temoins.sh` : **190 / 200** avec T1 (`C=camp_100i`) et **190 / 200** avec T2 (`C=camp_100it2`). Les dix sans verdict REPORT sont ceux des lots précédents (`array_test1…3`, `mini_sc`, `mini_u4u5`, `multiunit_test`, `retpkg1`, `sublvl_test`, `test_ren0`, `visel_test`). Aucun témoin existant n'est modifié.

## Nouveau témoin : `legal100.ada`

Programme légal que les contrôles du lot 100 doivent accepter, et qui exerce les corrections de l'expanseur. Il passe avec le T1 du lot 100. Avec celui du lot 99, l'expanseur s'arrête sur `NEW T'(X)` d'un article contraint et sur `RETURN A (1)`.

- **Contraintes (3.3.2, 3.8).** `SUBTYPE ATAB3 IS ATAB (1 .. 3)` et `PR : AREC (3)` : accès non contraints à des désignés non contraints, contraints une fois.
- **Attributs d'un objet accès (3.8).** `PA'FIRST`, `PA'LAST`, `PA'LENGTH`, `PA'RANGE` (`PA` objet de type accès : déréférencement implicite permis).
- **Incomplets (3.8.1).** `LISTES.CELLULE` est complétée dans la partie visible. `LISTES.CACHE`, déclaré incomplet dans la partie privée, est complété dans le corps.
- **Dérivés (3.4).** `DNUM IS NEW NUM` dans la partie visible (`NUM` déclaré hors du paquetage), `DDNUM IS NEW DNUM` dans la partie privée.
- **`T'CONSTRAINED` (7.4.2).** `PT'CONSTRAINED`, `PT` formel privé, instancié avec `CREC` : TRUE.
- **Instances (expanseur).** `UTILISE` déclare `B : BOITE := (C => X)` (composant d'un type formel) et `P : ACC_T := NEW T'(X)`, instancié avec `INTEGER`, `CREC`, `DREC` et `TAB3`.
- **Résultat composant (expanseur).** `RETURN A (1)` et `RETURN E.C`, de sous-type `TAB3`.

Le témoin écrit d'abord comportait trois erreurs, toutes justement refusées par TLALOC :
- `NUM` déclaré dans la partie visible de `LISTES`, ce qui interdit `DNUM IS NEW NUM` à cet endroit ;
- `NEW TAB'(4, 5, 6)` pour `ATAB3` : les bornes de l'agrégat partent de `INTEGER'FIRST`, d'où CONSTRAINT_ERROR ; le témoin emploie maintenant des choix nommés `1 .. 3` ;
- des objets déclarés après un corps.

**Défaut révélé, non corrigé.** `PT'CONSTRAINED` instancié avec `DREC` (article à discriminant par défaut, sous-type non contraint) rend TRUE, alors que le LRM 7.4.2 attend FALSE. Le témoin ne vérifie que l'instance `CREC` (`conception_lot100.md` § 6).
