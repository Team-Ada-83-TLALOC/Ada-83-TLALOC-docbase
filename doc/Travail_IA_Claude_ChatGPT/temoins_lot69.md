# Témoins du lot 69 — runtime générique par copie (temps 2b)

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… genbib1 genbib2 memenom1 fichgen1 tiogen1 genpaq1`). Les **126 témoins** passent avec T1 et T2 (et `fichgen1`, `tiogen1`, `genpaq1`, `numio1` avec le T2 assemblé par fasmg). Avec le compilateur du lot 68, `fichgen1` plante à la compilation, `tiogen1` lève CONSTRAINT_ERROR à l'exécution et l'unité préalable de `genpaq1` plante à la compilation. `genpaq1` a une unité préalable, `genpaq1_0.ada`, compilée d'abord par `temoin.sh` (convention du lot 68).

| Témoin | Tests ACVC d'origine | Contenu |
|---|---|---|
| `fichgen1` | ce2102a, ce2201f, ce2401f | SEQUENTIAL_IO au niveau du programme principal, DIRECT_IO dans un sous-programme interne (le code machine des anciens corps figeait le niveau statique) ; élément privé à vue pleine scalaire (`ITEM'ADDRESS`) ; `WRITE` à un index, `SIZE`, `SET_INDEX`, `END_OF_FILE`, `DELETE` |
| `tiogen1` | ce3804a, ce3806c/f, ce3801a | FLOAT_IO d'un sous-type `RANGE -3.0 .. 3.0` (calculs internes hors du sous-type) ; DATA_ERROR hors du sous-type ; `DIGITS 3` relu comme le littéral ; `DEFAULT_FORE`, `DEFAULT_AFT` d'un fixe ; INTEGER_IO de NATURAL ; instances dans un sous-programme interne |
| `genpaq1` (+ `_0`) | c83024e | générique déclaré dans un paquetage de bibliothèque compilé à part ; le corps copié appelle un sous-programme propre au corps du paquetage et en modifie une variable, partagée par deux instances |

## fichgen1.ada

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHGEN1 IS
     -- LOT 69 : SEQUENTIAL_IO ET DIRECT_IO PAR COPIE.  INSTANCES A DEUX
     -- PROFONDEURS (LE CODE MACHINE DES ANCIENS CORPS FIGEAIT LE NIVEAU
     -- STATIQUE) ; ELEMENT PRIVE A VUE PLEINE SCALAIRE (ITEM'ADDRESS).
     PACKAGE PKG IS
          TYPE PRIV IS PRIVATE;
          FUNCTION FAIRE (X : INTEGER) RETURN PRIV;
          FUNCTION VAL (P : PRIV) RETURN INTEGER;
     PRIVATE
          TYPE PRIV IS NEW INTEGER;
     END PKG;
     PACKAGE SEQ IS NEW SEQUENTIAL_IO (INTEGER);
     F : SEQ.FILE_TYPE;
     V : INTEGER := 0;

     PACKAGE BODY PKG IS
          FUNCTION FAIRE (X : INTEGER) RETURN PRIV IS
          BEGIN
               RETURN PRIV (X);
          END FAIRE;
          FUNCTION VAL (P : PRIV) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (P);
          END VAL;
     END PKG;

     PROCEDURE INTERNE IS
          PACKAGE DIR IS NEW DIRECT_IO (PKG.PRIV);
          D : DIR.FILE_TYPE;
          P : PKG.PRIV := PKG.FAIRE (0);
     BEGIN
          DIR.CREATE (D, DIR.INOUT_FILE, "fichgen1_d.tmp");
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (11)), 1);
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (33)), 3);
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (22)), 2);
          IF INTEGER (DIR.SIZE (D)) /= 3 THEN FAILED ("DIRECT_IO : SIZE"); END IF;
          DIR.READ (D, P, 2);
          IF PKG.VAL (P) /= 22 THEN FAILED ("DIRECT_IO : READ 2"); END IF;
          DIR.SET_INDEX (D, 3);
          DIR.READ (D, P);
          IF PKG.VAL (P) /= 33 THEN FAILED ("DIRECT_IO : READ 3"); END IF;
          IF NOT DIR.END_OF_FILE (D) THEN FAILED ("DIRECT_IO : END_OF_FILE"); END IF;
          DIR.DELETE (D);
     END INTERNE;

BEGIN
     TEST ("FICHGEN1", "SEQUENTIAL_IO ET DIRECT_IO PAR COPIE");
     SEQ.CREATE (F, SEQ.OUT_FILE, "fichgen1_s.tmp");
     FOR I IN 1 .. 3 LOOP
          SEQ.WRITE (F, IDENT_INT (I * 10));
     END LOOP;
     SEQ.CLOSE (F);
     SEQ.OPEN (F, SEQ.IN_FILE, "fichgen1_s.tmp");
     FOR I IN 1 .. 3 LOOP
          SEQ.READ (F, V);
          IF V /= I * 10 THEN FAILED ("SEQUENTIAL_IO : READ" & INTEGER'IMAGE (I)); END IF;
     END LOOP;
     IF NOT SEQ.END_OF_FILE (F) THEN FAILED ("SEQUENTIAL_IO : END_OF_FILE"); END IF;
     SEQ.DELETE (F);
     INTERNE;
     RESULT;
END FICHGEN1;
```

## tiogen1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE TIOGEN1 IS
     -- LOT 69 : GENERIQUES DE TEXT_IO PAR COPIE.  SOUS-TYPES CONTRAINTS
     -- (LES CALCULS INTERNES DE FLOAT_IO SORTAIENT DU SOUS-TYPE NUM) ;
     -- FLOTTANT DE 3 CHIFFRES RELU EXACTEMENT ; DEFAUTS FORE ET AFT D'UN
     -- FIXE ; INSTANCES DANS UN SOUS-PROGRAMME INTERNE.
     TYPE FL IS NEW FLOAT RANGE -3.0 .. 3.0;
     TYPE F3 IS DIGITS 3;
     TYPE FX IS DELTA 0.125 RANGE -10.0 .. 10.0;
     S : STRING (1 .. 20);

     PROCEDURE INTERNE IS
          PACKAGE FIO IS NEW FLOAT_IO (FL);
          PACKAGE F3IO IS NEW FLOAT_IO (F3);
          PACKAGE XIO IS NEW FIXED_IO (FX);
          PACKAGE IIO IS NEW INTEGER_IO (NATURAL);
          X : FL := 0.0;
          Y : F3 := 0.0;
          V : F3 := -1.225;
          L : POSITIVE;
          N : NATURAL := 0;
     BEGIN
          FIO.GET ("-3.0", X, L);
          IF X /= -3.0 THEN FAILED ("FLOAT_IO : GET -3.0"); END IF;
          FIO.PUT (S, X, 2, 0);
          IF S (S'LAST - 4 .. S'LAST) /= "-3.00" THEN FAILED ("FLOAT_IO : PUT " & S); END IF;
          BEGIN
               FIO.GET ("5.0", X, L);
               FAILED ("FLOAT_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
          F3IO.GET ("-1_2.2_5E-1", Y, L);
          IF Y /= V THEN FAILED ("FLOAT_IO : DIGITS 3 RELU"); END IF;
          IF XIO.DEFAULT_FORE /= 3 OR XIO.DEFAULT_AFT /= 1 THEN FAILED ("FIXED_IO : FORE, AFT"); END IF;
          XIO.PUT (S, 2.25);
          IF S (S'LAST - 2 .. S'LAST) /= "2.2" AND S (S'LAST - 2 .. S'LAST) /= "2.3" THEN
               FAILED ("FIXED_IO : PUT " & S);
          END IF;
          IIO.GET (" 17", N, L);
          IF N /= 17 THEN FAILED ("INTEGER_IO : GET"); END IF;
          BEGIN
               IIO.GET ("-1", N, L);
               FAILED ("INTEGER_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;

BEGIN
     TEST ("TIOGEN1", "GENERIQUES DE TEXT_IO PAR COPIE");
     INTERNE;
     RESULT;
END TIOGEN1;
```

## genpaq1_0.ada

```ada
PACKAGE GENPAQ1_P IS
     -- LOT 69 : GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, COMPILE
     -- A PART : L'INSTANCE COPIE SON CORPS, PRIS DANS LE .BDY DU PAQUETAGE ;
     -- LE CORPS COPIE APPELLE UN SOUS-PROGRAMME PROPRE AU CORPS DU PAQUETAGE
     -- ET LIT UNE DE SES VARIABLES (PARTAGEES PAR TOUTES LES INSTANCES).
     COMPTE : INTEGER := 0;
     GENERIC
          TYPE T IS RANGE <>;
          PAS : T;
     PACKAGE COMPTEUR IS
          PROCEDURE AVANCER;
          FUNCTION VALEUR RETURN T;
     END COMPTEUR;
END GENPAQ1_P;

PACKAGE BODY GENPAQ1_P IS
     APPELS : INTEGER := 0;
     PROCEDURE NOTER IS
     BEGIN
          APPELS := APPELS + 1;
          COMPTE := APPELS;
     END NOTER;
     PACKAGE BODY COMPTEUR IS
          V : T := 0;
          PROCEDURE AVANCER IS
          BEGIN
               V := V + PAS;
               NOTER;
          END AVANCER;
          FUNCTION VALEUR RETURN T IS
          BEGIN
               RETURN V;
          END VALEUR;
     END COMPTEUR;
END GENPAQ1_P;
```

## genpaq1.ada

```ada
WITH REPORT; USE REPORT;
WITH GENPAQ1_P;
PROCEDURE GENPAQ1 IS
     TYPE PETIT IS RANGE 0 .. 100;
     PACKAGE C1 IS NEW GENPAQ1_P.COMPTEUR (PETIT, 5);
     PACKAGE C2 IS NEW GENPAQ1_P.COMPTEUR (INTEGER, 7);
BEGIN
     TEST ("GENPAQ1", "GENERIQUE D'UN PAQUETAGE DE BIBLIOTHEQUE COMPILE A PART");
     C1.AVANCER; C1.AVANCER; C2.AVANCER;
     IF C1.VALEUR /= 10 OR C2.VALEUR /= 7 THEN FAILED ("VALEURS"); END IF;
     IF GENPAQ1_P.COMPTE /= 3 THEN FAILED ("ETAT DU CORPS DU PAQUETAGE"); END IF;
     RESULT;
END GENPAQ1;
```
