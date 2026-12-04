# Témoins du lot 64 — instances copiées des sous-programmes génériques (lot B)

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… gencorps1 geninst1 geninst2 geninst3 geninst4 geninst5`). Ce sont les sondes `essais/gen/g1`, `g4`, `g5`, `g6` et la nouvelle `g9`, renommées. Les **110 témoins** passent avec T1 et T2.

| Témoin | Sonde | Contenu |
|---|---|---|
| `geninst1` | g1 | `RANGE <>`, objet `in`, sous-type du formel dans le corps (`T'FIRST`), actuels `PETIT` et `INTEGER` |
| `geninst2` | g4 | `(<>)`, fonctions formelles par défaut (`IS <>` : le `"<"` prédéfini) et nommées |
| `geninst3` | g5 | type tableau formel, opérateur formel prédéfini (`"+"` d'`INTEGER` et de `FLOAT`) |
| `geninst4` | g6 | objet `in out`, type d'accès formel, instance locale à une procédure |
| `geninst5` | g9 | actuel `in` évalué une seule fois (12.3), appel récursif de l'instance par le nom du générique, `"/="` implicite d'un `"="` formel (prédéfini et utilisateur), `"<" => ">"` et littéral actuel d'une fonction formelle |

`gencorps1` (lot 63) passe maintenant par la copie compilée.

Les sondes `g2`, `g3`, `g7` (paquetages génériques) attendent le lot C ; `g3` et `g7` étaient illégales (actuel `STRING (1 .. 3)` : un type formel prend une marque de type, LRM 12.3.2) et seront corrigées avec un sous-type nommé.

## geninst1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST1 IS
     -- LOT 64 : INSTANCE COPIEE D'UN SOUS-PROGRAMME GENERIQUE ; TYPE RANGE <>, OBJET IN, SOUS-TYPE DU FORMEL DANS LE CORPS.
     TYPE PETIT IS RANGE 0 .. 100;
     GENERIC
          TYPE T IS RANGE <>;
          X : IN T;
     FUNCTION SUCC_SAT (V : T) RETURN T;
     FUNCTION SUCC_SAT (V : T) RETURN T IS
          SUBTYPE ST IS T RANGE T'FIRST .. X;
          L : ST := ST'LAST;
     BEGIN
          IF V >= L THEN RETURN L; END IF;
          RETURN V + 1;
     END SUCC_SAT;
     FUNCTION S1 IS NEW SUCC_SAT (PETIT, 10);
     FUNCTION S2 IS NEW SUCC_SAT (INTEGER, IDENT_INT (5));
BEGIN
     TEST ("GENINST1", "GENERIQUE : TYPE RANGE <>, OBJET IN, SOUS-TYPE DU FORMEL");
     IF S1 (3) /= 4 OR S1 (10) /= 10 OR S2 (7) /= 5 OR S2 (-3) /= -2 THEN
          FAILED ("VALEURS");
     END IF;
     RESULT;
END GENINST1;
```

## geninst2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST2 IS
     -- LOT 64 : INSTANCE COPIEE D'UN SOUS-PROGRAMME GENERIQUE ; TYPE (<>), SOUS-PROGRAMMES FORMELS PAR DEFAUT (PREDEFINI) ET NOMMES.
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     GENERIC
          TYPE T IS (<>);
          WITH FUNCTION IMAGE (X : T) RETURN STRING IS <>;
          WITH FUNCTION "<" (A, B : T) RETURN BOOLEAN IS <>;
     FUNCTION PLUS_GRAND (A, B : T) RETURN STRING;
     FUNCTION PLUS_GRAND (A, B : T) RETURN STRING IS
     BEGIN
          IF A < B THEN RETURN IMAGE (B) & T'IMAGE (T'SUCC (T'FIRST)); END IF;
          RETURN IMAGE (A) & T'IMAGE (T'SUCC (T'FIRST));
     END PLUS_GRAND;
     FUNCTION IMAGE (C : COULEUR) RETURN STRING IS BEGIN RETURN COULEUR'IMAGE (C); END;
     FUNCTION INVERSE (A, B : COULEUR) RETURN BOOLEAN IS BEGIN RETURN A > B; END;
     FUNCTION PG IS NEW PLUS_GRAND (COULEUR);
     FUNCTION PGI IS NEW PLUS_GRAND (COULEUR, "<" => INVERSE);
BEGIN
     TEST ("GENINST2", "GENERIQUE : TYPE (<>), SOUS-PROGRAMMES FORMELS PAR DEFAUT ET NOMMES");
     IF PG (ROUGE, BLEU) /= "BLEUVERT" OR PGI (ROUGE, BLEU) /= "ROUGEVERT" THEN
          FAILED ("VALEURS : " & PG (ROUGE, BLEU) & " " & PGI (ROUGE, BLEU));
     END IF;
     RESULT;
END GENINST2;
```

## geninst3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST3 IS
     -- LOT 64 : INSTANCE COPIEE D'UN SOUS-PROGRAMME GENERIQUE ; TYPE TABLEAU FORMEL, OPERATEUR FORMEL PREDEFINI.
     TYPE VI IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE VF IS ARRAY (CHARACTER RANGE <>) OF FLOAT;
     GENERIC
          TYPE INDICE IS (<>);
          TYPE ELEM IS PRIVATE;
          TYPE TAB IS ARRAY (INDICE RANGE <>) OF ELEM;
          WITH FUNCTION "+" (A, B : ELEM) RETURN ELEM;
     FUNCTION SOMME (V : TAB; ZERO : ELEM) RETURN ELEM;
     FUNCTION SOMME (V : TAB; ZERO : ELEM) RETURN ELEM IS
          S : ELEM := ZERO;
     BEGIN
          FOR I IN V'RANGE LOOP
               S := S + V (I);
          END LOOP;
          RETURN S;
     END SOMME;
     FUNCTION SI IS NEW SOMME (INTEGER, INTEGER, VI, "+");
     FUNCTION SF IS NEW SOMME (CHARACTER, FLOAT, VF, "+");
BEGIN
     TEST ("GENINST3", "GENERIQUE : TYPE TABLEAU FORMEL, OPERATEUR FORMEL");
     IF SI ((1, 2, 3, 4), 0) /= 10 OR SF (('A' => 1.5, 'B' => 2.5), 0.0) /= 4.0 THEN
          FAILED ("VALEURS");
     END IF;
     RESULT;
END GENINST3;
```

## geninst4.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST4 IS
     -- LOT 64 : INSTANCE COPIEE D'UN SOUS-PROGRAMME GENERIQUE ; OBJET IN OUT, TYPE D'ACCES FORMEL, INSTANCE LOCALE.
     TYPE AI IS ACCESS INTEGER;
     V : INTEGER := 1;
     GENERIC
          X : IN OUT INTEGER;
          TYPE ACC IS ACCESS INTEGER;
     PROCEDURE MAJ (P : ACC);
     PROCEDURE MAJ (P : ACC) IS
     BEGIN
          X := X + P.ALL;
     END MAJ;
     PROCEDURE M IS NEW MAJ (V, AI);
     PROCEDURE LOCAL IS
          W : INTEGER := 100;
          PROCEDURE ML IS NEW MAJ (W, AI);
     BEGIN
          ML (NEW INTEGER'(5));
          IF W /= 105 THEN FAILED ("LOCAL"); END IF;
     END LOCAL;
BEGIN
     TEST ("GENINST4", "GENERIQUE : OBJET IN OUT, TYPE ACCES FORMEL, INSTANCE LOCALE");
     M (NEW INTEGER'(41));
     IF V /= 42 THEN FAILED ("IN OUT :" & INTEGER'IMAGE (V)); END IF;
     LOCAL;
     RESULT;
END GENINST4;
```

## geninst5.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST5 IS
     -- LOT 64 : INSTANCES COPIEES DE SOUS-PROGRAMMES GENERIQUES.
     COMPTE : INTEGER := 0;
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     FUNCTION SUIVANT RETURN INTEGER IS
     BEGIN
          COMPTE := COMPTE + 1;
          RETURN COMPTE;
     END SUIVANT;

     GENERIC
          N : INTEGER;                      -- EVALUE UNE FOIS (12.3)
     FUNCTION VALEUR RETURN INTEGER;
     FUNCTION VALEUR RETURN INTEGER IS
     BEGIN
          RETURN N;
     END VALEUR;

     GENERIC
          TYPE T IS (<>);
     FUNCTION FACT (X : T) RETURN INTEGER;  -- APPEL RECURSIF DE L'INSTANCE
     FUNCTION FACT (X : T) RETURN INTEGER IS
     BEGIN
          IF X = T'FIRST THEN
               RETURN 1;
          END IF;
          RETURN (T'POS (X) + 1) * FACT (T'PRED (X));
     END FACT;

     GENERIC
          TYPE T IS PRIVATE;
          WITH FUNCTION "=" (A, B : T) RETURN BOOLEAN IS <>;
     FUNCTION DIFFERENT (A, B : T) RETURN BOOLEAN;
     FUNCTION DIFFERENT (A, B : T) RETURN BOOLEAN IS
     BEGIN
          RETURN A /= B;                    -- "/=" IMPLICITE DU "=" FORMEL
     END DIFFERENT;

     GENERIC
          TYPE T IS (<>);
          WITH FUNCTION AVANT (A, B : T) RETURN BOOLEAN;
          WITH FUNCTION DEFAUT RETURN T;
     FUNCTION MINI (A, B : T) RETURN T;
     FUNCTION MINI (A, B : T) RETURN T IS
     BEGIN
          IF A = B THEN RETURN DEFAUT; END IF;
          IF AVANT (A, B) THEN RETURN A; END IF;
          RETURN B;
     END MINI;

     FUNCTION V1 IS NEW VALEUR (SUIVANT);
     FUNCTION F1 IS NEW FACT (INTEGER);
     FUNCTION F2 IS NEW FACT (COULEUR);
     FUNCTION D1 IS NEW DIFFERENT (INTEGER);
     FUNCTION EGAUX (A, B : INTEGER) RETURN BOOLEAN IS
     BEGIN
          RETURN A MOD 10 = B MOD 10;
     END EGAUX;
     FUNCTION D2 IS NEW DIFFERENT (INTEGER, EGAUX);
     FUNCTION M1 IS NEW MINI (COULEUR, "<", VERT);
     FUNCTION M2 IS NEW MINI (COULEUR, ">", ROUGE);
BEGIN
     TEST ("GENINST5", "INSTANCES COPIEES : EVALUATION, RECURSION, ""/="", FORMELS PREDEFINIS");
     IF V1 /= 1 OR V1 /= 1 OR COMPTE /= 1 THEN
          FAILED ("OBJET IN EVALUE A L'INSTANCIATION");
     END IF;
     IF F2 (BLEU) /= 6 OR F1 (INTEGER'FIRST) /= 1 THEN
          FAILED ("RECURSION");
     END IF;
     IF NOT D1 (1, 2) OR D1 (3, 3) OR D2 (13, 3) OR NOT D2 (13, 4) THEN
          FAILED ("""/="" IMPLICITE");
     END IF;
     IF M1 (BLEU, ROUGE) /= ROUGE OR M2 (BLEU, ROUGE) /= BLEU
        OR M1 (BLEU, BLEU) /= VERT OR M2 (VERT, VERT) /= ROUGE THEN
          FAILED ("FORMELS PREDEFINIS");
     END IF;
     RESULT;
END GENINST5;
```
