# Témoins du lot 96

*5 décembre 2026. Lot 96 : déclarations d'opérateurs (LRM 6.7), variable exigée (5.2, 6.4.1, 12.3.1), types limités (7.4.2, 7.4.4). Tout est dans le frontal.*

## Résultats

`tous_temoins.sh` : **186 / 196** avec T1 (`C=camp_96m`) et avec T2 (`C=camp_96mt2b`). Les dix sans verdict REPORT sont ceux du lot 95 : `array_test1/2/3`, `mini_sc`, `mini_u4u5`, `multiunit_test`, `retpkg1`, `sublvl_test`, `test_ren0`, `visel_test`.

## Nouveau témoin

### `legal96.ada`

Programme légal que les contrôles du lot 96 doivent accepter. Il passe avec le T1 du lot 95 comme avec celui du lot 96.

- **Opérateurs (6.7).** `"="` d'un privé limité, `"="` d'un article à composant limité, `"="` par renommage d'un `"="`, formel `WITH FUNCTION "=" … IS <>` sur un privé limité formel (instances avec `LP` et `INTEGER`), instance `FUNCTION "=" IS NEW TOUJOURS (LQ)` dans la partie privée (après la déclaration complète : LRM 7.4.1), `"+"` binaire, `"-"` unaire et binaire, `"ABS"`, `"NOT"`, `"and"` en minuscules.
- **Variables (5.2, 6.4.1, 12.3.1).** Variable, paramètres `out` et `in out`, renommage d'une variable et d'un tableau, composant, tranche, déréférence implicite d'un paramètre `in` d'accès (`P.X := …`, `T (1) := …`), déréférence du résultat d'une fonction (`PTR.X := …`, `PTR.ALL := …`), objets génériques `in out` : variable, composant indexé, renommage, composant par déréférence implicite (`GLOBAL.X`).
- **Types limités (7.4.2, 7.4.4).** Paramètres `out` d'un privé limité dans la partie visible, dans un paquetage interne et dans la partie privée de celui-ci (c74401e) ; tableau d'un privé limité comparé dans le corps du paquetage ; article affecté dans le corps ; `"="` explicite, dans le corps de `PL`, pour un tableau du paquetage interne (c74409b).

Ada 83 : un renommage est une déclaration de base, placée avant le premier corps. TLALOC refuse à juste titre un renommage après un corps (`ERREUR DE SYNTAXE - RENAMES`).

## Témoins récrits

`der4`, `neq1`, `neq2` et `geninst5` étaient illégaux en Ada 83 : `"="` explicite pour un article non limité, `"="` formel sur un privé non limité (LRM 6.7 ; b67001e, b67001f). Ils sont récrits sans changer ce qu'ils vérifient :
- `der4`, `neq1`, `neq2` : `T` devient privé limité (type complet : l'article), avec `METTRE (X : OUT T; A, B : INTEGER)` pour remplacer les agrégats et `CHAMP_A` pour lire un composant ; `X := +X` devient `CHAMP_A (+X)` ;
- `geninst5` : `TYPE T IS LIMITED PRIVATE` pour le générique `DIFFERENT`.

Les quatre passent avec les T1 des lots 95 et 96, et avec le T2 du lot 96.

## Essai (non livré comme témoin)

### `convout1.ada` : conversion d'une variable en actuel `out` et `in out`

```ada
WITH REPORT; USE REPORT;
PROCEDURE CONVOUT1 IS
     TYPE NOUVEL_ENTIER IS NEW INTEGER;
     N : NOUVEL_ENTIER := 0;
     PROCEDURE SORTIE (X : OUT INTEGER) IS
     BEGIN
          X := 5;
     END SORTIE;
     PROCEDURE INCR (X : IN OUT INTEGER) IS
     BEGIN
          X := X + 1;
     END INCR;
BEGIN
     TEST ("CONVOUT1", "CONVERSION D'UNE VARIABLE EN ACTUEL OUT ET IN OUT");
     SORTIE (INTEGER (N));
     INCR (INTEGER (N));
     IF N /= 6 THEN
          FAILED ("N =" & NOUVEL_ENTIER'IMAGE (N));
     END IF;
     RESULT;
END CONVOUT1;
```

Légal (LRM 6.4.1). Le code produit plante (signal 11) avec le T1 du lot 95 comme avec celui du lot 96 : défaut de l'expanseur, antérieur au lot (note, § 10). À reprendre avec c64103a/b.
