# Témoins de non-régression — lot 50

Suite de `claude/temoins_lot49.md`, mêmes règles. Au lot 50, les 90 témoins de `tous_temoins.sh` passent avec T1 et avec T2. `tous_temoins.sh` : ajouter `privsc1 aggchk1 aggnom1 aggself1` en fin de liste (après `tabvar1`).

**privsc1** (lot 50) : type privé limité dont la vue complète est entière (c61010a). Il couvre :
- un formel `in out` lu dans le corps du paquetage ; au lot 49 on lisait l'adresse au lieu de la valeur ;
- un formel `in out` passé à un autre sous-programme, hors du paquetage ;
- un composant d'un tableau de ce type, `A1 (2)` ; au lot 49 c'était aussi l'adresse.

**aggchk1** (lot 50) : contrôles d'un agrégat de record (LRM 4.3, 4.3.1, c48009b). Il vérifie sept levées :
- discriminant hors de son sous-type, par allocateur qualifié, objet initialisé et agrégat qualifié en opérande ;
- composant scalaire hors de son sous-type ;
- sous-agrégat dont le discriminant sort de son sous-type ;
- sous-agrégat dont le discriminant diffère de la contrainte du composant (`B : T_REC (A)`).

Il vérifie aussi les valeurs d'agrégats justes.

**aggnom1** (lot 50) : agrégats tableaux tout nommés sans `others`, à choix multiples et dans le désordre (LRM 4.3.2, c37208a) :
- les bornes d'un agrégat opérande sont le plus petit et le plus grand choix ; au lot 49, on prenait le premier intervalle ;
- `AN'(5 => 1, 3 | 4 => 2)`, agrégat qualifié d'un type non contraint d'une autre forme que `T'(L .. H => X)`, faisait planter l'expanseur.

**aggself1** (lot 50) : agrégat affecté à l'objet qu'il lit, `R := (X => 1, Y => R.X)` (LRM 5.2, c52010a). La valeur est construite dans un temporaire, puis copiée. Le cas énuméré lève CONSTRAINT_ERROR si l'on écrit en place, depuis les contrôles de sous-type des composants.

## privsc1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE PRIVSC1 IS
     PACKAGE PKG IS
          TYPE ITYPE IS LIMITED PRIVATE;
          PROCEDURE LOOK (X : IN ITYPE; V : INTEGER; M : STRING);
          PROCEDURE LOOK_IO (X : IN OUT ITYPE; V : INTEGER; M : STRING);
          PROCEDURE SET_I (X : IN OUT ITYPE; V : INTEGER);
     PRIVATE
          TYPE ITYPE IS NEW INTEGER RANGE 0 .. 99;
     END PKG;
     USE PKG;
     I1 : ITYPE;
     TYPE ATYPE IS ARRAY (1 .. 3) OF ITYPE;
     A1 : ATYPE;
     PACKAGE BODY PKG IS
          PROCEDURE LOOK (X : IN ITYPE; V : INTEGER; M : STRING) IS
          BEGIN
               IF INTEGER (X) /= V THEN FAILED ("IN " & M & INTEGER'IMAGE (INTEGER (X))); END IF;
          END LOOK;
          PROCEDURE LOOK_IO (X : IN OUT ITYPE; V : INTEGER; M : STRING) IS
          BEGIN
               IF INTEGER (X) /= V THEN FAILED ("IO " & M & INTEGER'IMAGE (INTEGER (X))); END IF;
          END LOOK_IO;
          PROCEDURE SET_I (X : IN OUT ITYPE; V : INTEGER) IS
          BEGIN
               X := ITYPE (IDENT_INT (V));
          END SET_I;
     BEGIN
          I1 := ITYPE (IDENT_INT (2));
          FOR I IN A1'RANGE LOOP A1 (I) := ITYPE (3 + IDENT_INT (I)); END LOOP;
     END PKG;
     PROCEDURE CHK_IO (X : IN OUT ITYPE; OV, NV : INTEGER; M : STRING) IS
     BEGIN
          LOOK_IO (X, OV, M & " A");
          SET_I (X, NV);
          LOOK_IO (X, NV, M & " B");
          LOOK (X, NV, M & " C");
     END CHK_IO;
     PROCEDURE CHK_A (X : IN ATYPE; V : INTEGER; M : STRING) IS
     BEGIN
          FOR I IN X'RANGE LOOP LOOK (X (I), V + I, M & INTEGER'IMAGE (I)); END LOOP;
     END CHK_A;
BEGIN
     TEST ("PRIVSC1", "PARAMETRES DE TYPE PRIVE SCALAIRE");
     LOOK (I1, 2, "DIRECT");
     LOOK_IO (I1, 2, "DIRECT IO");
     LOOK (A1 (2), 5, "A1 (2)");
     CHK_IO (I1, 2, 3, "CHK_IO");
     LOOK (I1, 3, "APRES");
     CHK_A (A1, 3, "CHK_A");
     RESULT;
END PRIVSC1;
```

## aggchk1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGCHK1 IS
     SUBTYPE I1_7 IS INTEGER RANGE IDENT_INT (1) .. IDENT_INT (7);
     SUBTYPE I2_9 IS INTEGER RANGE IDENT_INT (2) .. IDENT_INT (9);
     SUBTYPE I1_10 IS INTEGER RANGE IDENT_INT (1) .. IDENT_INT (10);
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 9;
     TYPE TB (A : I1_7) IS RECORD R : PETIT; END RECORD;
     TYPE REC (A : I2_9) IS RECORD NULL; END RECORD;
     TYPE T_REC (C : I1_10) IS RECORD D : REC (C); END RECORD;
     TYPE T_RR (A : I1_10) IS RECORD B : T_REC (A); END RECORD;
     TYPE ATB IS ACCESS TB;
     TYPE ATR IS ACCESS T_RR;
     VB : ATB;
     VR : ATR;
     COMPTE : INTEGER := 0;
BEGIN
     TEST ("AGGCHK1", "AGREGATS DE RECORDS : SOUS-TYPES DES COMPOSANTS ET CONTRAINTES (LRM 4.3, 4.3.1)");
     BEGIN VB := NEW TB'(A => IDENT_INT (0), R => 1); FAILED ("DISCRIMINANT 0"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN VB := NEW TB'(A => 8, R => 1); FAILED ("DISCRIMINANT 8"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN DECLARE X : TB := (A => IDENT_INT (0), R => 1); BEGIN FAILED ("OBJET"); END; EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN IF TB'(IDENT_INT (8), 1) = TB'(8, 1) THEN FAILED ("QUALIFIE"); END IF; FAILED ("QUALIFIE 2"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN VB := NEW TB'(A => 3, R => IDENT_INT (10)); FAILED ("COMPOSANT 10"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN VR := NEW T_RR'(1, (1, (A => 1))); FAILED ("SOUS-AGREGAT A => 1"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN VR := NEW T_RR'(IDENT_INT (3), (IDENT_INT (4), (A => 4))); FAILED ("CONTRAINTE 3 /= 4"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     IF COMPTE /= 7 THEN FAILED ("EXCEPTIONS :" & INTEGER'IMAGE (COMPTE)); END IF;
     BEGIN
          VB := NEW TB'(A => IDENT_INT (7), R => 9);
          VR := NEW T_RR'(IDENT_INT (3), (IDENT_INT (3), (A => 3)));
          IF VB.R /= 9 OR VR.B.D.A /= 3 THEN FAILED ("VALEURS"); END IF;
     EXCEPTION WHEN OTHERS => FAILED ("EXCEPTION INATTENDUE");
     END;
     RESULT;
END AGGCHK1;
```

## aggnom1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGNOM1 IS
     TYPE A10 IS ARRAY (INTEGER RANGE 1 .. 10) OF INTEGER;
     TYPE AN IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     X : A10 := (1 .. 2 | 4 .. 10 => 7, 3 => 5);
     Y : A10;
     PROCEDURE P (V : AN; F, L : INTEGER; M : STRING) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES " & M & INTEGER'IMAGE (V'FIRST) & INTEGER'IMAGE (V'LAST)); END IF;
     END P;
BEGIN
     TEST ("AGGNOM1", "AGREGATS NOMMES SANS OTHERS, CHOIX DANS LE DESORDRE (LRM 4.3.2)");
     IF X (3) /= 5 OR X (1) /= 7 OR X (10) /= 7 OR X (4) /= 7 THEN FAILED ("X"); END IF;
     Y := (10 => 1, 1 .. 9 => 2);
     IF Y (10) /= 1 OR Y (1) /= 2 OR Y (9) /= 2 THEN FAILED ("Y"); END IF;
     IF X /= (1 .. 2 | 4 .. 10 => 7, 3 => 5) THEN FAILED ("X /= AGG"); END IF;
     IF X /= (3 => 5, 4 .. 10 | 1 .. 2 => 7) THEN FAILED ("X /= AGG 2"); END IF;
     P ((5 => 1, 3 .. 4 => 2), 3, 5, "AN");
     P (AN'(5 => 1, 3 | 4 => 2), 3, 5, "AN QUAL");
     IF AN'(5 => 1, 3 | 4 => 2) /= (2, 2, 1) THEN FAILED ("AN VALEURS"); END IF;
     RESULT;
END AGGNOM1;
```

## aggself1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGSELF1 IS
     TYPE REC IS RECORD X, Y : INTEGER; END RECORD;
     TYPE SUB_ENUM IS (AA, BB, CC, DD);
     SUBTYPE S3 IS SUB_ENUM RANGE AA .. CC;
     TYPE RE IS RECORD X, Y : S3; END RECORD;
     TYPE R2 IS RECORD A : REC; B : INTEGER; END RECORD;
     R : REC;
     E : RE;
     Z : R2;
BEGIN
     TEST ("AGGSELF1", "AGREGAT AFFECTE A L'OBJET QU'IL LIT : SEMANTIQUE DE COPIE (LRM 5.2)");
     R := (5, 8);
     R := (X => 1, Y => R.X);
     IF R /= (1, 5) THEN FAILED ("1"); END IF;
     R := (R.Y + 1, R.X + 1);
     IF R /= (6, 2) THEN FAILED ("2"); END IF;
     E := (AA, BB);
     E := (S3'SUCC (E.Y), S3'SUCC (E.X));
     IF E /= (CC, BB) THEN FAILED ("3"); END IF;
     Z := ((1, 2), 3);
     Z := ((Z.B, Z.A.X), Z.A.Y);
     IF Z /= ((3, 1), 2) THEN FAILED ("4"); END IF;
     RESULT;
END AGGSELF1;
```
