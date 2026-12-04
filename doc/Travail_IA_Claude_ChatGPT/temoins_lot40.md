# Témoins de non-régression — lot 40

Suite de `claude/temoins_lot39.md`, mêmes règles. Au lot 40, les 73 témoins de `tous_temoins.sh` passent avec T1 et
avec T2. `tous_temoins.sh` : ajouter `aggoth1 recoth1` en fin de liste (après `numio1`). `recoth1` a été ajouté
après coup (27 novembre) : il passe avec le T1 et le T2 du lot 40.

- aggoth1 (lot 40) : agrégats tableaux à choix nommés avec `others` (LRM 4.3.2).
  - Choix placés à leur indice : valeur, choix multiple `|`, intervalle, deux dimensions, chaîne, indice énuméré,
    bornes dynamiques du sous-type.
  - `others` évalué une fois par composant couvert (fonction compteur).
  - Choix hors des bornes : CONSTRAINT_ERROR.
  - Actuel qualifié par un sous-type contraint pour un formel non contraint.
  - Sans `others` en non-régression.

- recoth1 (après le lot 40) : agrégats de record avec `others` (LRM 4.3.1) : nommé, positionnel puis `others`, variante,
  discriminant couvert par `others`, record dynamique (option B) en initialisation et en affectation, allocateur,
  paramètre, égalité, et `others` évalué une fois par composant couvert. Il ne corrige rien : il fixe le
  comportement juste constaté.

## aggoth1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGOTH1 IS
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE A23 IS ARR (2 .. 3);
     SUBTYPE A15 IS ARR (1 .. 5);
     TYPE M IS ARRAY (1 .. 2, 1 .. 3) OF INTEGER;
     SUBTYPE S5 IS STRING (1 .. 5);
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     TYPE PAR_COULEUR IS ARRAY (COULEUR) OF INTEGER;
     N : INTEGER := 0;
     FUNCTION F RETURN INTEGER;
     X : A23 := A23'(3 => 5, OTHERS => 0);
     Y : A15 := A15'(4 => 4, 2 => 2, OTHERS => F);
     Z : A15 := A15'(5 => 50, 1 => 10, 2 .. 4 => 7);
     W : A15 := A15'(2 | 4 => 1, OTHERS => 0);
     V : A15 := A15'(2 .. 3 => 6, OTHERS => 0);
     MM : M := M'(2 => (3 => 1, OTHERS => 0), OTHERS => (2 => 5, OTHERS => 8));
     S : S5 := S5'(3 => 'X', OTHERS => '.');
     C : PAR_COULEUR := PAR_COULEUR'(VERT => 1, NOIR => 3, OTHERS => 0);
     FUNCTION F RETURN INTEGER IS BEGIN N := N + 1; RETURN 9; END F;
     FUNCTION SOMME (A : ARR) RETURN INTEGER IS
          R : INTEGER := 0;
     BEGIN
          FOR I IN A'RANGE LOOP R := R * 10 + A (I); END LOOP;
          RETURN R;
     END SOMME;
BEGIN
     TEST ("AGGOTH1", "AGREGATS : CHOIX NOMMES AVEC OTHERS, PLACES A LEUR INDICE (LRM 4.3.2)");
     IF X /= (0, 5) THEN FAILED ("X"); END IF;
     IF Y /= (9, 2, 9, 4, 9) THEN FAILED ("Y"); END IF;
     IF N /= 3 THEN FAILED ("OTHERS EVALUE" & INTEGER'IMAGE (N) & " FOIS AU LIEU DE 3"); END IF;
     IF Z /= (10, 7, 7, 7, 50) THEN FAILED ("Z : SANS OTHERS"); END IF;
     IF W /= (0, 1, 0, 1, 0) THEN FAILED ("W : CHOIX MULTIPLE"); END IF;
     IF V /= (0, 6, 6, 0, 0) THEN FAILED ("V : INTERVALLE"); END IF;
     IF MM /= ((8, 5, 8), (0, 0, 1)) THEN FAILED ("MM : DEUX DIMENSIONS"); END IF;
     IF S /= "..X.." THEN FAILED ("S : CHAINE"); END IF;
     IF C /= (0, 1, 0, 3) THEN FAILED ("C : INDICE ENUMERE"); END IF;
     IF SOMME (A15'(3 => 3, OTHERS => 1)) /= 11311 THEN FAILED ("OPERANDE"); END IF;
     DECLARE
          SUBTYPE AD IS ARR (IDENT_INT (4) .. IDENT_INT (7));
          D : AD := AD'(5 => 5, 7 => 7, OTHERS => 0);
     BEGIN
          IF D /= (0, 5, 0, 7) THEN FAILED ("D : BORNES DYNAMIQUES"); END IF;
     END;
     BEGIN
          DECLARE
               SUBTYPE AD IS ARR (IDENT_INT (1) .. IDENT_INT (3));
               D : AD := AD'(5 => 5, OTHERS => 0);
          BEGIN
               FAILED ("PAS DE CONSTRAINT_ERROR (CHOIX HORS DES BORNES)");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END AGGOTH1;
```

## recoth1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RECOTH1 IS
     SUBTYPE SM IS INTEGER RANGE 0 .. 10;
     TYPE R3 IS RECORD A, B, C : INTEGER; D : BOOLEAN; END RECORD;
     TYPE V (K : INTEGER := 1) IS RECORD
          P : INTEGER;
          CASE K IS
               WHEN 1 => Q : INTEGER;
               WHEN OTHERS => S : CHARACTER;
          END CASE;
     END RECORD;
     TYPE DYN (L : SM := 2) IS RECORD
          A, B : INTEGER;
          T : STRING (1 .. L);
     END RECORD;
     TYPE R IS RECORD A, B : INTEGER; C : FLOAT; END RECORD;
     TYPE AR IS ACCESS R;
     N : INTEGER := 0;
     X : R3 := (A => 1, D => TRUE, OTHERS => 0);
     Y : R3 := (2, D => FALSE, OTHERS => 5);
     Z : R3;
     W : V := (K => 1, OTHERS => 4);
     W1 : V := (OTHERS => 1);
     D : DYN := (L => 3, T => "ABC", OTHERS => 7);
     E : DYN (2);
     P : AR := NEW R'(C => 1.5, OTHERS => 6);
     FUNCTION F RETURN INTEGER IS BEGIN N := N + 1; RETURN 9; END F;
     PROCEDURE PR (X : R) IS BEGIN IF X.A /= 8 OR X.B /= 8 THEN FAILED ("PARAMETRE"); END IF; END PR;
BEGIN
     TEST ("RECOTH1", "AGREGATS DE RECORD AVEC OTHERS (LRM 4.3.1)");
     IF X /= (1, 0, 0, TRUE) THEN FAILED ("X"); END IF;
     IF Y /= (2, 5, 5, FALSE) THEN FAILED ("Y : POSITIONNEL ET OTHERS"); END IF;
     Z := (B => 7, D => TRUE, OTHERS => F);
     IF Z /= (9, 7, 9, TRUE) THEN FAILED ("Z"); END IF;
     IF N /= 2 THEN FAILED ("OTHERS EVALUE" & INTEGER'IMAGE (N) & " FOIS AU LIEU DE 2"); END IF;
     IF W.P /= 4 OR W.Q /= 4 THEN FAILED ("W : VARIANTE"); END IF;
     IF W1.K /= 1 OR W1.P /= 1 OR W1.Q /= 1 THEN FAILED ("W1 : DISCRIMINANT PAR OTHERS"); END IF;
     IF D.L /= 3 OR D.A /= 7 OR D.B /= 7 OR D.T /= "ABC" THEN FAILED ("D : RECORD DYNAMIQUE"); END IF;
     E := (L => 2, T => "XY", OTHERS => IDENT_INT (4));
     IF E.A /= 4 OR E.B /= 4 OR E.T /= "XY" THEN FAILED ("E : AFFECTATION"); END IF;
     IF P.A /= 6 OR P.B /= 6 OR P.C /= 1.5 THEN FAILED ("P : ALLOCATEUR"); END IF;
     PR ((C => 0.0, OTHERS => 8));
     IF R'(C => 2.0, OTHERS => 1) /= (1, 1, 2.0) THEN FAILED ("EGALITE"); END IF;
     RESULT;
END RECOTH1;
```
