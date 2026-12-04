# Témoins de non-régression — lots 44 et 45

Suite de `claude/temoins_lot43.md`, mêmes règles. Au lot 45, les 80 témoins de `tous_temoins.sh` passent avec T1 et
avec T2. `tous_temoins.sh` : ajouter `cmpbool1 smallp1` en fin de liste (après `fxmd1`).

- **cmpbool1** (lot 44) : valeur entière d'un booléen issu d'une comparaison dont l'opérande gauche est négatif,
  entier ou flottant. Il lève PROGRAM_ERROR au lot 43. Il vérifie :
  - `BOOLEAN'IMAGE` et `BOOLEAN'POS` d'une comparaison ;
  - une comparaison en indice d'un tableau indexé par `BOOLEAN` ;
  - l'égalité de deux comparaisons.
- **smallp1** (lot 45) : small d'un delta puissance de 2 égal au delta (LRM 3.5.9(5)). Le compilateur du lot 44
  plante en le compilant : c'est le contexte `universal_real` de `D2'SMALL /= 2.0`, réglé dans le même lot. Il
  vérifie :
  - `'SMALL` pour `DELTA 2.0`, `DELTA 2.0**(-4)` et `DELTA 0.1` ;
  - le type de mantisse maximale `DELTA 2.0 RANGE ±2**64`, doublé jusqu'à 2**63 ;
  - des valeurs de `D16`.

  En l'écrivant, `X /= 2.0 ** SYSTEM.MAX_MANTISSA` a été refusé à juste titre : `2.0 ** N` n'est pas un opérande
  universel convertible (LRM 83 4.6(15)). Le témoin passe par un nombre nommé.

## cmpbool1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CMPBOOL1 IS
     TYPE TAB IS ARRAY (BOOLEAN) OF INTEGER;
     T : CONSTANT TAB := (FALSE => 10, TRUE => 20);
     I : INTEGER := IDENT_INT (-5);
     J : INTEGER := IDENT_INT (-7);
     X : FLOAT := FLOAT (IDENT_INT (-3)) / 2.0;
     Y : FLOAT := FLOAT (IDENT_INT (-9)) / 4.0;
     FUNCTION F (N : INTEGER) RETURN INTEGER IS
     BEGIN
          RETURN N - 1;
     END F;
BEGIN
     TEST ("CMPBOOL1", "VALEUR D'UN BOOLEEN ISSU D'UNE COMPARAISON (OPERANDE GAUCHE NEGATIF)");
     IF BOOLEAN'IMAGE (F (IDENT_INT (0)) <= 0) /= "TRUE" THEN FAILED ("IMAGE (F (0) <= 0)"); END IF;
     IF BOOLEAN'IMAGE (I < J) /= "FALSE" THEN FAILED ("IMAGE (I < J)"); END IF;
     IF BOOLEAN'POS (I > J) /= 1 THEN FAILED ("POS (I > J)"); END IF;
     IF BOOLEAN'POS (I = J) /= 0 THEN FAILED ("POS (I = J)"); END IF;
     IF T (I >= J) /= 20 OR T (I /= I) /= 10 THEN FAILED ("INDICE BOOLEEN ENTIER"); END IF;
     IF (I < 0) /= (J < 0) THEN FAILED ("EGALITE DE DEUX COMPARAISONS ENTIERES"); END IF;
     IF BOOLEAN'IMAGE (X < 0.0) /= "TRUE" THEN FAILED ("IMAGE (X < 0.0)"); END IF;
     IF BOOLEAN'POS (X <= Y) /= 0 OR BOOLEAN'POS (X > Y) /= 1 THEN FAILED ("POS FLOTTANT"); END IF;
     IF T (X = X) /= 20 OR T (X /= X) /= 10 OR T (X >= Y) /= 20 THEN FAILED ("INDICE BOOLEEN FLOTTANT"); END IF;
     IF (X < 0.0) /= (Y < 0.0) THEN FAILED ("EGALITE DE DEUX COMPARAISONS FLOTTANTES"); END IF;
     RESULT;
END CMPBOOL1;
```

## smallp1.ada

```ada
WITH REPORT; USE REPORT;
WITH SYSTEM;
PROCEDURE SMALLP1 IS
     TYPE D2  IS DELTA 2.0 RANGE -(2.0 ** (SYSTEM.MAX_MANTISSA + 1)) .. 2.0 ** (SYSTEM.MAX_MANTISSA + 1);
     TYPE D16 IS DELTA 2.0 ** (-4) RANGE -100.0 .. 100.0;
     TYPE D10 IS DELTA 0.1 RANGE -100.0 .. 100.0;
     P63 : CONSTANT := 2.0 ** SYSTEM.MAX_MANTISSA;
     X : D2 := 2.0;
     Y : D16 := D16'SMALL;
BEGIN
     TEST ("SMALLP1", "SMALL D'UN DELTA PUISSANCE DE 2 : LE DELTA LUI-MEME (LRM 3.5.9(5))");
     IF D2'SMALL /= 2.0 THEN FAILED ("D2'SMALL"); END IF;
     IF D16'SMALL /= 0.0625 THEN FAILED ("D16'SMALL"); END IF;
     IF D10'SMALL /= 0.0625 THEN FAILED ("D10'SMALL"); END IF;
     IF Y /= D16'DELTA THEN FAILED ("D16'SMALL /= D16'DELTA"); END IF;
     FOR I IN 1 .. SYSTEM.MAX_MANTISSA - 1 LOOP
          X := X * IDENT_INT (2);
     END LOOP;
     IF X /= P63 THEN FAILED ("D2 : 2**MAX_MANTISSA"); END IF;
     IF INTEGER (Y * 16) /= 1 OR INTEGER (D16 (Y * IDENT_INT (24))) /= 2 THEN FAILED ("D16 : VALEURS"); END IF;
     RESULT;
END SMALLP1;
```
