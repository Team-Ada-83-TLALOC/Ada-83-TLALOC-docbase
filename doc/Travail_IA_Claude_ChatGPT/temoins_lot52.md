# Témoins de non-régression — lot 52

Suite de `claude/temoins_lot51.md`, mêmes règles. Au lot 52, les 93 témoins de `tous_temoins.sh` passent avec T1 et avec T2. `tous_temoins.sh` : ajouter `strfrm1 aggtt1` en fin de liste (après `cstr1`).

**strfrm1** (lot 52) : littéral chaîne actuel d'un formel de sous-type tableau contraint (`SUBTYPE STA1 IS STRING (IDENT_INT (11) .. 15)`, LRM 6.4.1, c43214b). La valeur est convertie au sous-type du formel :
- bornes 11 .. 15 dans le corps (au lot 51 : 1 .. 5) ;
- indexation juste ;
- CONSTRAINT_ERROR pour un littéral de longueur 4.

**aggtt1** (lot 52) : sous-agrégat d'un tableau de tableaux de composant contraint (`ARRAY (1 .. 2) OF T1 (2 .. 3)`, LRM 4.3.2, c43213a). Une expression de composant ne glisse pas : `(1 => (3 .. 4 => -1), 2 => (3 => -2, 4 => -3))` lève CONSTRAINT_ERROR. Au lot 51, les valeurs glissaient en silence. Les sous-agrégats justes, nommés dans le désordre, gardent leurs valeurs.

**Défaut vu en écrivant le témoin, préexistant, non corrigé** : `A (1) (2)` (indexation d'un composant tableau d'un tableau de tableaux) et l'agrégat positionnel `((5, 6), (7, IDENT_INT (8)))` font planter l'expanseur (`idl.adb:502`), au lot 51 comme au lot 52.

## strfrm1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE STRFRM1 IS
     SUBTYPE STA1 IS STRING (IDENT_INT (11) .. 15);
     PROCEDURE P (A : STA1; M : STRING) IS
     BEGIN
          IF A'FIRST /= 11 OR A'LAST /= 15 THEN FAILED ("BORNES " & M); END IF;
          IF A (11) /= 'A' OR A (15) /= 'E' OR A /= "ABCDE" THEN FAILED ("VALEURS " & M); END IF;
     END P;
BEGIN
     TEST ("STRFRM1", "LITTERAL CHAINE ACTUEL D'UN FORMEL TABLEAU CONTRAINT (LRM 6.4.1)");
     P ("ABCDE", "LITTERAL");
     BEGIN
          P ("ABCD", "COURT");
          FAILED ("PAS D'EXCEPTION, LONGUEUR 4");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END STRFRM1;
```

## aggtt1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGTT1 IS
     TYPE T1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE T2 IS ARRAY (1 .. 2) OF T1 (2 .. 3);
     A : T2;
BEGIN
     TEST ("AGGTT1", "SOUS-AGREGAT D'UN TABLEAU DE TABLEAUX : PAS DE GLISSEMENT (LRM 4.3.2)");
     BEGIN
          A := (1 => (3 .. 4 => -1), 2 => (3 => -2, 4 => -3));
          FAILED ("PAS D'EXCEPTION : NOMME 3 .. 4");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     A := (1 => (2 .. 3 => -1), 2 => (3 => -3, 2 => -2));
     IF A /= (1 => (2 => -1, 3 => -1), 2 => (2 => -2, 3 => -3)) THEN FAILED ("VALEURS NOMMEES"); END IF;
     RESULT;
END AGGTT1;
```
