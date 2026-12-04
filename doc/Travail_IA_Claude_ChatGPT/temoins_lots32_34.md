# Témoins de non-régression — lots 32 à 34

Suite de `claude/temoins.md`, mêmes règles : chaque témoin s'auto-vérifie avec REPORT, l'unité porte le nom du
fichier. Les trois témoins ci-dessous passent au lot 34, avec T1n comme avec T2, ainsi que les 65 de `temoins.md`
(sauf `agg2` et `agg3`, défaut connu). `tous_temoins.sh` les inclut : ajouter `recdyn4 sub2 elabd1` en fin de liste.

**Piège (26 novembre).** Passer les témoins avec T2 en utilisant `C=` d'une campagne T1 (`camp_n`) fait échouer
tous les témoins au COMPILE (CONSTRAINT_ERROR) : le `diana.bin` du `tlaloc_bin` a été écrit par le T1 gnat et T2 ne
sait pas le lire. Toujours prendre `C=` de la campagne T2 pour T2. Autre piège : `camp_mod` a une base antérieure au
lot 30 (« symbole introuvable : STANDARD.CONCAT_STRING_L8.elab ») ; prendre la base de la campagne du lot courant.

- recdyn4 (lot 32) : composant record dynamique **mutable** dans un record. Défauts, `'CONSTRAINED` (FALSE pour un
  composant mutable, TRUE pour un composant contraint), affectation qui change les discriminants du composant,
  copie et égalité de l'englobant, agrégat, contrôle d'un composant contraint, défaut de discriminant évalué à la
  création de l'objet et non au type.
- sub2 (lot 33) : `SUBTYPE S IS R` sans contrainte (sélection des composants par `S`, sous-type contraint de `S`,
  affectation), `TYPE DR IS NEW R` à discriminants hérités, `T (1)'CONSTRAINED` (FALSE) et `P.ALL'CONSTRAINED`
  (TRUE).
- elabd1 (lot 34) : bornes et contraintes sans discriminant évaluées une fois au type (`ARR (D .. F (5))`,
  `REC (D, F (3))`) ; variante absente non contrôlée (objet, tableau, composant, égalité) ; compatibilité contrôlée à
  l'élaboration d'un sous-type et d'un type d'accès ; affectation contrôlée d'un record statique contraint (objet,
  `P.ALL`, paramètre `out`), sans modification en cas d'échec.

## recdyn4.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RECDYN4 IS
     SUBTYPE SM IS INTEGER RANGE 0 .. 10;
     TYPE MUT (D : SM := 2) IS
          RECORD
               N : INTEGER := 7;
               S : STRING (1 .. D) := (1 .. D => 'M');
          END RECORD;
     TYPE ENC IS
          RECORD
               A : INTEGER := 1;
               B : MUT;
               C : CHARACTER := 'C';
          END RECORD;
     TYPE ENC2 (L : SM) IS
          RECORD
               E : MUT;
               F : MUT (L);
               G : INTEGER := 9;
          END RECORD;
     X, Y : ENC;
     Z : ENC2 (3);
     NB : INTEGER := 0;
     FUNCTION F (V : INTEGER) RETURN INTEGER IS BEGIN NB := NB + 1; RETURN V; END F;
BEGIN
     TEST ("RECDYN4", "COMPOSANT RECORD DYNAMIQUE MUTABLE DANS UN RECORD");
     IF X.B.D /= 2 OR X.B.S /= "MM" OR X.B.N /= 7 OR X.A /= 1 OR X.C /= 'C' THEN FAILED ("X : DEFAUTS"); END IF;
     IF X.B'CONSTRAINED THEN FAILED ("X.B'CONSTRAINED"); END IF;
     X.B := (5, 3, "ABCDE");
     IF X.B.D /= 5 OR X.B.S /= "ABCDE" OR X.B.N /= 3 OR X.C /= 'C' THEN FAILED ("X.B := (5, ...)"); END IF;
     Y := X;
     IF Y /= X OR Y.B.S /= "ABCDE" THEN FAILED ("Y := X"); END IF;
     Y.B := (1, 0, "Z");
     IF Y = X OR Y.B.D /= 1 OR Y.B.S /= "Z" THEN FAILED ("Y.B := (1, ...)"); END IF;
     X := (4, (10, 8, (1 .. 10 => 'T')), 'K');
     IF X.A /= 4 OR X.B.D /= 10 OR X.B.S (10) /= 'T' OR X.C /= 'K' THEN FAILED ("X := AGREGAT"); END IF;
     IF X /= (4, (10, 8, (1 .. 10 => 'T')), 'K') THEN FAILED ("X /= AGREGAT"); END IF;
     IF Z.E.D /= 2 OR Z.F.D /= 3 OR Z.F.S /= "MMM" OR Z.G /= 9 THEN FAILED ("Z"); END IF;
     IF NOT Z.F'CONSTRAINED OR Z.E'CONSTRAINED THEN FAILED ("Z'CONSTRAINED"); END IF;
     Z.E := (0, 1, "");
     IF Z.E.D /= 0 OR Z.F.S /= "MMM" OR Z.G /= 9 THEN FAILED ("Z.E := (0, ...)"); END IF;
     BEGIN Z.F := (2, 1, "AB"); FAILED ("Z.F : PAS DE CONSTRAINT_ERROR"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN
          DECLARE
               TYPE M2 (D : SM := F (11)) IS RECORD S : STRING (1 .. D); END RECORD;
               TYPE E2 IS RECORD B : M2; END RECORD;
          BEGIN
               IF NB /= 0 THEN FAILED ("DEFAUT EVALUE AU TYPE"); END IF;
               DECLARE
                    V : E2;
               BEGIN
                    FAILED ("V : PAS DE CONSTRAINT_ERROR");
               END;
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF NB /= 1 THEN FAILED ("DEFAUT EVALUE" & INTEGER'IMAGE (NB) & " FOIS"); END IF;
     RESULT;
END RECDYN4;
```

## sub2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE SUB2 IS
     TYPE R (D : INTEGER := 1) IS RECORD V : INTEGER := 4; END RECORD;
     TYPE DR IS NEW R;
     TYPE TR IS ARRAY (1 .. 2) OF R;
     TYPE AR IS ACCESS R;
BEGIN
     TEST ("SUB2", "SOUS-TYPE NON CONTRAINT, DISCRIMINANTS HERITES, " &
                   "'CONSTRAINED INDEXE ET DESIGNE");
     DECLARE
          X : R;
     BEGIN
          IF X.V /= 4 THEN FAILED ("X"); END IF;
     END;
     DECLARE
          SUBTYPE S IS R;
          Y : S;
          Z : S (IDENT_INT (3));
     BEGIN
          IF Y.V /= 4 OR Y.D /= 1 THEN FAILED ("Y"); END IF;
          IF Z.D /= 3 OR NOT Z'CONSTRAINED THEN FAILED ("Z"); END IF;
          Y := (2, 5);
          IF Y.D /= 2 OR Y.V /= 5 THEN FAILED ("Y AFFECTE"); END IF;
     END;
     DECLARE
          W : DR;
          W2 : DR (IDENT_INT (7));
     BEGIN
          IF W.D /= 1 OR W.V /= 4 THEN FAILED ("W"); END IF;
          IF W2.D /= 7 THEN FAILED ("W2"); END IF;
          W := (8, 9);
          IF W.D /= 8 OR W.V /= 9 THEN FAILED ("W AFFECTE"); END IF;
     END;
     DECLARE
          T : TR;
          P : AR := NEW R (IDENT_INT (5));
     BEGIN
          IF T (1)'CONSTRAINED THEN FAILED ("T(1)'CONSTRAINED"); END IF;
          IF NOT P.ALL'CONSTRAINED THEN FAILED ("P.ALL'CONSTRAINED"); END IF;
     END;
     RESULT;
END SUB2;
```

## elabd1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ELABD1 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE ARR IS ARRAY (SM RANGE <>) OF INTEGER;
     TYPE REC (D1, D2 : SM) IS RECORD NULL; END RECORD;
     NB : INTEGER := 0;
     FUNCTION F (V : INTEGER) RETURN INTEGER IS BEGIN NB := NB + 1; RETURN V; END F;
BEGIN
     TEST ("ELABD1", "BORNES ET CONTRAINTES SANS DISCRIMINANT EVALUEES AU TYPE ; VARIANTES ABSENTES");
     DECLARE
          TYPE CONS (D : SM := 2) IS RECORD A : ARR (D .. F (5)); B : REC (D, F (3)); END RECORD;
          X, Y : CONS;
          Z : CONS (4);
     BEGIN
          IF NB /= 2 THEN FAILED ("EVALUATIONS AU TYPE :" & INTEGER'IMAGE (NB)); END IF;
          IF X.A'FIRST /= 2 OR X.A'LAST /= 5 OR X.B.D2 /= 3 OR Z.A'LENGTH /= 2 OR Z.B.D1 /= 4 THEN FAILED ("VALEURS"); END IF;
          X := (4, (4 .. 5 => 1), (4, 3));
          IF X.A'FIRST /= 4 OR X.A /= (1, 1) OR X.B.D2 /= 3 THEN FAILED ("X := AGREGAT"); END IF;
     END;
     IF NB /= 2 THEN FAILED ("REEVALUATION :" & INTEGER'IMAGE (NB)); END IF;
     DECLARE
          TYPE CV (D : INTEGER := 11) IS
               RECORD
                    CASE D IS
                         WHEN 1 .. 5 => A : ARR (D .. F (8));
                         WHEN OTHERS => C : INTEGER := 0;
                    END CASE;
               END RECORD;
          TYPE TV IS ARRAY (1 .. 3) OF CV;
          TYPE EN IS RECORD E : CV; END RECORD;
          V : CV (11);
          T : TV;
          W : EN;
     BEGIN
          IF V.C /= 0 OR T (2).C /= 0 OR W.E.C /= 0 THEN FAILED ("VARIANTE ABSENTE : VALEURS"); END IF;
          IF T /= (1 .. 3 => (11, 0)) THEN FAILED ("T /= AGREGAT"); END IF;
          IF W /= (E => (11, 0)) THEN FAILED ("W /= AGREGAT"); END IF;
     EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("VARIANTE ABSENTE CONTROLEE");
     END;
     BEGIN
          DECLARE
               TYPE CC (D : INTEGER) IS RECORD A : ARR (F (0) .. D); END RECORD;
               SUBTYPE S1 IS CC (1);
          BEGIN
               FAILED ("SOUS-TYPE : PAS DE CONSTRAINT_ERROR");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               TYPE CC (D : INTEGER) IS RECORD A : ARR (F (0) .. D); END RECORD;
               TYPE AC IS ACCESS CC (1);
          BEGIN
               FAILED ("TYPE D'ACCES : PAS DE CONSTRAINT_ERROR");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          TYPE RD (D : INTEGER) IS RECORD V : INTEGER := 0; END RECORD;
          TYPE ARD IS ACCESS RD;
          R : RD (5) := (5, 1);
          P : ARD := NEW RD'(5, 2);
          PROCEDURE Q (X : OUT RD) IS BEGIN X := (6, 3); END Q;
     BEGIN
          BEGIN R := (4, 1); FAILED ("R := (4, 1)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          BEGIN P.ALL := (4, 1); FAILED ("P.ALL := (4, 1)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          BEGIN Q (R); FAILED ("Q (R)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          IF R /= (5, 1) OR P.ALL /= (5, 2) THEN FAILED ("MODIFIE MALGRE LE CONTROLE"); END IF;
          R := (5, 7);
          IF R.V /= 7 THEN FAILED ("R := (5, 7)"); END IF;
     END;
     RESULT;
END ELABD1;
```
