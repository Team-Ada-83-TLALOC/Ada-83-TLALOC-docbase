# Témoins du lot 58 — affectation à un composant tableau

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (avec `ctx2`, déjà au dépôt, qui échouait sur `_TABLE.size`). Les 100 témoins passent avec T1 et T2.

- `compsel1` : destination `R.C` (nommé, anonyme, 2-D, bornes élaborées), préfixes imbriqués, accès, sources fonction / tranche / littéral, CONSTRAINT_ERROR sur longueur fausse sans modifier la destination ;
- `compidx1` : destination `A (I)` d'un tableau de tableaux (sous-type nommé, anonyme, matrice), CONSTRAINT_ERROR littéral trop long ;
- `srccomp1` : source `R.C`, `A (I)`, `V (I).C`, `P.C`, `F.C`, `R.M` (2-D), glissement, CONSTRAINT_ERROR.

## compsel1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE COMPSEL1 IS
     TYPE TABLE IS ARRAY (1 .. 8) OF INTEGER;
     SUBTYPE S4 IS STRING (1 .. 4);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 3) OF INTEGER;
     TYPE R IS RECORD
          A : STRING (1 .. 4);
          B : S4;
          T : TABLE;
          M : MAT;
          N : STRING (IDENT_INT (3) .. IDENT_INT (5));
     END RECORD;
     TYPE ENV IS RECORD
          K : INTEGER;
          IN_R : R;
     END RECORD;
     TYPE VEC IS ARRAY (1 .. 3) OF R;
     TYPE AR IS ACCESS R;
     X  : R;
     E  : ENV;
     VR : VEC;
     P  : AR := NEW R;
     V  : TABLE := (OTHERS => IDENT_INT (4));
     W  : STRING (2 .. 5) := "ABCD";
     W5 : STRING (1 .. 5) := "ZYXWV";
     MM : MAT := ((1, 2, 3), (4, 5, 6));
     FUNCTION F RETURN STRING IS
     BEGIN
          RETURN IDENT_STR ("EFGH");
     END F;
BEGIN
     TEST ("COMPSEL1", "AFFECTATION A UN COMPOSANT TABLEAU SELECTE");
     X.A := W;
     X.B := F;
     X.T := V;
     X.M := MM;
     X.N := W5 (2 .. 4);
     IF X.A /= "ABCD" OR X.B /= "EFGH" OR X.T (8) /= 4
        OR X.M (2, 3) /= 6 OR X.N /= "YXW" THEN
          FAILED ("X");
     END IF;
     E.IN_R.A := "IJKL";
     E.IN_R.M := X.M;
     VR (2).B := X.A;
     P.A := X.B;
     P.ALL.N := "123";
     IF E.IN_R.A /= "IJKL" OR E.IN_R.M (1, 2) /= 2 OR VR (2).B /= "ABCD"
        OR P.A /= "EFGH" OR P.N /= "123" THEN
          FAILED ("IMBRIQUES");
     END IF;
     BEGIN
          X.A := W5;
          FAILED ("PAS DE CONSTRAINT_ERROR (A)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          X.N := W5 (IDENT_INT (1) .. IDENT_INT (4));
          FAILED ("PAS DE CONSTRAINT_ERROR (N)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF X.A /= "ABCD" OR X.N /= "YXW" THEN
          FAILED ("DESTINATION MODIFIEE");
     END IF;
     RESULT;
END COMPSEL1;
```

## compidx1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE COMPIDX1 IS
     SUBTYPE S3 IS STRING (1 .. 3);
     TYPE TN IS ARRAY (1 .. 4) OF S3;
     TYPE TA IS ARRAY (1 .. 4) OF STRING (2 .. 4);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 2) OF INTEGER;
     TYPE TM IS ARRAY (BOOLEAN) OF MAT;
     TYPE R IS RECORD
          K : INTEGER;
          V : TN;
     END RECORD;
     XN : TN;
     XA : TA;
     XM : TM;
     XR : R;
     W  : STRING (5 .. 7) := "ABC";
     W4 : STRING (1 .. 4) := "WXYZ";
     M  : MAT := ((1, 2), (3, 4));
     FUNCTION F RETURN STRING IS
     BEGIN
          RETURN IDENT_STR ("DEF");
     END F;
BEGIN
     TEST ("COMPIDX1", "AFFECTATION A UN ELEMENT TABLEAU D'UN TABLEAU DE TABLEAUX");
     XN (1) := W;
     XN (2) := F;
     XN (3) := "GHI";
     XN (4) := W4 (2 .. 4);
     XA (IDENT_INT (1)) := W;
     XA (2) := "JKL";
     XM (TRUE) := M;
     XR.V (3) := XN (2);
     IF XN (1) /= "ABC" OR XN (2) /= "DEF" OR XN (3) /= "GHI" OR XN (4) /= "XYZ"
        OR XA (1) /= "ABC" OR XA (2) /= "JKL" OR XM (TRUE) (2, 1) /= 3
        OR XR.V (3) /= "DEF" THEN
          FAILED ("VALEURS");
     END IF;
     BEGIN
          XN (1) := W4;
          FAILED ("PAS DE CONSTRAINT_ERROR (TN)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          XA (2) := "ABCD";
          FAILED ("PAS DE CONSTRAINT_ERROR (TA)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF XN (1) /= "ABC" OR XA (2) /= "JKL" THEN
          FAILED ("DESTINATION MODIFIEE");
     END IF;
     RESULT;
END COMPIDX1;
```

## srccomp1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE SRCCOMP1 IS
     SUBTYPE S3 IS STRING (1 .. 3);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 2) OF INTEGER;
     TYPE R IS RECORD
          A : STRING (1 .. 4);
          B : S3;
          M : MAT;
     END RECORD;
     TYPE TN IS ARRAY (1 .. 3) OF S3;
     TYPE TA IS ARRAY (1 .. 3) OF STRING (2 .. 5);
     TYPE VEC IS ARRAY (1 .. 2) OF R;
     TYPE AR IS ACCESS R;
     X  : STRING (1 .. 3) := "ABC";
     X4 : STRING (11 .. 14);
     MM : MAT;
     Y  : R := (A => "WXYZ", B => "DEF", M => ((1, 2), (3, 4)));
     XN : TN := ("GHI", "JKL", "MNO");
     XA : TA := ("PQRS", "TUVW", "1234");
     VR : VEC := (OTHERS => Y);
     P  : AR := NEW R'(Y);
     FUNCTION F RETURN R IS
     BEGIN
          RETURN Y;
     END F;
BEGIN
     TEST ("SRCCOMP1", "COPIE D'UN COMPOSANT TABLEAU EN LIGNE");
     BEGIN
          X := Y.A;
          FAILED ("PAS DE CONSTRAINT_ERROR (Y.A)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          X := XA (2);
          FAILED ("PAS DE CONSTRAINT_ERROR (XA (2))");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF X /= "ABC" THEN FAILED ("X MODIFIE"); END IF;
     X := Y.B;
     IF X /= "DEF" THEN FAILED ("Y.B"); END IF;
     X := XN (IDENT_INT (2));
     IF X /= "JKL" THEN FAILED ("XN (2)"); END IF;
     X4 := XA (3);
     IF X4 /= "1234" THEN FAILED ("XA (3)"); END IF;
     X4 := VR (2).A;
     IF X4 /= "WXYZ" THEN FAILED ("VR (2).A"); END IF;
     X := P.B;
     IF X /= "DEF" THEN FAILED ("P.B"); END IF;
     MM := Y.M;
     IF MM (2, 1) /= 3 THEN FAILED ("Y.M"); END IF;
     X4 := F.A;
     IF X4 /= "WXYZ" THEN FAILED ("F.A"); END IF;
     RESULT;
END SRCCOMP1;
```


## Outil de validation : deux_compilateurs.sh (lot 58)

« Mêmes sources, deux compilateurs » par la voie d'amorçage de l'utilisateur (à ranger avec les scripts de `scripts_session_complements.md`).

```bash
#!/bin/bash
# deux_compilateurs.sh <T2_ancien.x86exe> <T2t_reference> [racine] : memes sources compilees par
# l'ancien T2 (-> T2a), puis T2a se compile (-> T3a) ; cmp T3a avec le T2t de la voie T1
R=/home/claude; T2O=$(readlink -f $1); REF=$(readlink -f $2); A=${3:-/tmp/deuxroot}
rm -rf $A; mkdir -p $A; cp -r $R/tlaloc/bin $R/tlaloc/src $A/; cd $A/bin; ulimit -s 1048576
cp $T2O T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
for etape in a b; do
  cp $R/tlaloc/bin/ADA__LIB/ADA__LIB.CTL ADA__LIB/
  AdaC="T2 COMPILE " bash $R/outils/compile_seul.sh $A/bin
  cp $R/tlaloc/bin/ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/; rm -f ADA__LIB/TLALOC.x86exe
  ./T2.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_$etape.log 2>&1
  [ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE $etape ECHOUE"; tail -3 code_$etape.log; exit 1; }
  mv ADA__LIB/TLALOC.x86exe T_$etape.exe; cp T_$etape.exe T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
done
ls -l T_a.exe T_b.exe $REF | awk '{print $5, $9}'
cmp T_b.exe $REF && echo "MEMES SOURCES, DEUX COMPILATEURS : OK (T3a = T2t)"
```
