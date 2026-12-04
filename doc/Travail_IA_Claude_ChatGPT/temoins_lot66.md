# Témoins du lot 66 — contrôles d'intervalle manquants

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… geninst8 ctlreel1 ctlanon1 ctlcompat1 soustyp1`). Les **117 témoins** passent avec T1 et T2. Avec les compilateurs du lot 65, les quatre nouveaux échouent (contrôles absents).

| Témoin | Sonde | Contenu |
|---|---|---|
| `ctlreel1` | rc2, fl1, cc3125c | contrôles des sous-types flottants et fixes : conversion, affectation, paramètre, retour de fonction, initialisation d'objet, bornes dynamiques, `DIGITS` seul (pas de contrôle), `DURATION`, paramètre `in` d'une instance (12.3.1) |
| `ctlanon1` | rc4, c32001a | `X : T RANGE A .. B` (entier dynamique, flottant, fixe, énumération, constante, objet de paquetage, objet d'un niveau englobant) ; destinations composées (`R.C`, `T (I)`, `A.all`, `P.Q`), valeur intacte après l'exception ; `B1, B2 : INTEGER RANGE 1 .. BORNE` évalué pour chaque objet |
| `ctlcompat1` | rc5, c35711a, c35904a | compatibilité (3.3.2, 3.5.7, 3.5.9) : intervalle non nul hors de la marque (entier, flottant, fixe, objet anonyme), `DIGITS` plus grand, `DELTA` plus fin → CONSTRAINT_ERROR ; intervalles nuls et contraintes compatibles → rien |
| `soustyp1` | cc3222a, c35503p | `SUBTYPE SUB_T IS T` dans une instance copiée (bornes de l'actuel lues à son niveau, contrôlées) ; `SUBTYPE SI IS I` et `SI'FIRST`, `SI'LAST` dans deux instances |

`fltatt2` (lot 61) était faux : `PW` passait `FW'SAFE_LARGE` (2**1021 environ) comme paramètre de type `FW`, d'intervalle `-1.0E300 .. 1.0E300` ; le contrôle du paramètre lève CONSTRAINT_ERROR à juste titre. L'intervalle de `FW` passe à `-1.0E308 .. 1.0E308` (la base reste `LONG_FLOAT`).

## ctlreel1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLREEL1 IS
     -- LOT 66 : CONTROLES D'INTERVALLE DES SOUS-TYPES FLOTTANTS ET FIXES
     -- (LRM 3.5.7, 3.5.9) : CONVERSION, AFFECTATION, PARAMETRE, RETOUR,
     -- INITIALISATION, PARAMETRE IN D'UNE INSTANCE (12.3.1).
     TYPE F IS DIGITS 5 RANGE -1.0 .. 1.0;
     SUBTYPE SD IS FLOAT DIGITS 3;
     SUBTYPE SD2 IS F DIGITS 4 RANGE 0.0 .. 0.5;
     TYPE FX IS DELTA 0.125 RANGE -4.0 .. 4.0;
     SUBTYPE SFX IS FX RANGE -1.0 .. 2.0;
     N : INTEGER := IDENT_INT (3);
     SUBTYPE DYN IS FLOAT RANGE 0.0 .. FLOAT (N);
     X : F := 0.0;
     Y : SD := 1.0E10;
     Z : SD2 := 0.25;
     U : SFX := 0.0;
     V : DYN := 1.0;
     W : FX := 0.0;
     D : DURATION := 0.0;
     PROCEDURE P (A : SFX) IS BEGIN NULL; END P;
     FUNCTION G (A : FLOAT) RETURN DYN IS BEGIN RETURN A; END G;
     GENERIC
          GEN_F : IN SD2;
     PACKAGE GP IS
          COPIE : F := GEN_F;
     END GP;
BEGIN
     TEST ("CTLREEL1", "CONTROLES D'INTERVALLE DES SOUS-TYPES REELS");
     Y := SD (IDENT_INT (-7));
     IF Y /= -7.0 THEN FAILED ("SD SANS INTERVALLE"); END IF;
     BEGIN X := F (IDENT_INT (2)); FAILED ("F"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     X := F (IDENT_INT (1));
     BEGIN Z := SD2 (X); FAILED ("SD2"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF Z /= 0.25 THEN FAILED ("SD2 ALTERE"); END IF;
     BEGIN U := SFX (IDENT_INT (3)); FAILED ("SFX"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     U := SFX (IDENT_INT (-1)); IF U /= -1.0 THEN FAILED ("SFX2"); END IF;
     W := 3.0;
     BEGIN P (W); FAILED ("P"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     W := -1.0; P (W);
     BEGIN V := DYN (IDENT_INT (4)); FAILED ("DYN"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     V := DYN (IDENT_INT (3));
     BEGIN V := G (-0.5); FAILED ("G"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     V := G (2.5);
     D := DURATION (IDENT_INT (5));
     IF D /= 5.0 THEN FAILED ("DURATION"); END IF;
     DECLARE
          PACKAGE I1 IS NEW GP (0.5);
     BEGIN
          IF I1.COPIE /= 0.5 THEN FAILED ("INSTANCE I1"); END IF;
     END;
     BEGIN
          DECLARE
               PACKAGE I2 IS NEW GP (F (IDENT_INT (-1)));
          BEGIN
               FAILED ("INSTANCE I2");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          B : SFX := SFX (IDENT_INT (2));
     BEGIN
          BEGIN
               DECLARE
                    C : SFX := B + SFX (IDENT_INT (1));
               BEGIN
                    FAILED ("INITIALISATION FIXE");
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;
     RESULT;
END CTLREEL1;
```

## ctlanon1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLANON1 IS
     -- LOT 66 : SOUS-TYPES ANONYMES DES OBJETS (X : T RANGE A .. B, LRM 3.3.1,
     -- 3.3.2) ET DESTINATIONS COMPOSEES (COMPOSANT, ELEMENT, OBJET DESIGNE,
     -- NOM DEVELOPPE ; LRM 5.2).
     TYPE FIXED IS DELTA 0.25 RANGE 0.0 .. 10.0;
     TYPE DAY IS (MON, TUE, WED, THU, FRI);
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 5;
     TYPE REC IS RECORD
          C : PETIT := 1;
     END RECORD;
     TYPE TAB IS ARRAY (1 .. 3) OF PETIT;
     TYPE ACC IS ACCESS PETIT;
     COMPTE : INTEGER := 0;
     N : INTEGER := IDENT_INT (5);
     I : INTEGER RANGE 1 .. N := 3;
     F : FLOAT RANGE 0.0 .. 100.0 := 50.0;
     X : FIXED RANGE 0.0 .. 5.0 := 1.0;
     D : DAY RANGE TUE .. THU := WED;
     R : REC;
     T : TAB := (1, 2, 3);
     A : ACC := NEW PETIT'(2);
     PACKAGE P IS
          Q : INTEGER RANGE 0 .. 9 := 1;
     END P;
     FUNCTION BORNE RETURN INTEGER IS
     BEGIN
          COMPTE := COMPTE + 1;
          RETURN COMPTE;
     END BORNE;
     PROCEDURE MODIFIER IS
     BEGIN
          I := IDENT_INT (6);
     END MODIFIER;
BEGIN
     TEST ("CTLANON1", "SOUS-TYPES ANONYMES ET DESTINATIONS COMPOSEES");
     BEGIN I := IDENT_INT (6); FAILED ("I"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     I := IDENT_INT (5);
     BEGIN F := 100.5; FAILED ("F"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF F /= 50.0 THEN FAILED ("F ALTERE"); END IF;
     BEGIN X := 5.25; FAILED ("X"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     X := 5.0;
     BEGIN D := DAY'VAL (IDENT_INT (4)); FAILED ("D"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     D := DAY'VAL (IDENT_INT (3));
     BEGIN P.Q := IDENT_INT (10); FAILED ("Q"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN MODIFIER; FAILED ("MODIFIER"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN R.C := IDENT_INT (6); FAILED ("R.C"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN T (2) := IDENT_INT (0); FAILED ("T (2)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN A.ALL := IDENT_INT (9); FAILED ("A.ALL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF R.C /= 1 OR T (2) /= 2 OR A.ALL /= 2 THEN FAILED ("VALEURS ALTEREES"); END IF;
     DECLARE
          -- CONTRAINTE EVALUEE POUR CHAQUE OBJET (LRM 3.2) : 1 .. 1 PUIS 1 .. 2
          B1, B2 : INTEGER RANGE 1 .. BORNE := IDENT_INT (COMPTE);
     BEGIN
          IF B1 /= 1 OR B2 /= 2 THEN FAILED ("B1 B2"); END IF;
     END;
     BEGIN
          DECLARE
               C : CONSTANT INTEGER RANGE 1 .. 3 := IDENT_INT (4);
          BEGIN
               FAILED ("C");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END CTLANON1;
```

## ctlcompat1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLCOMPAT1 IS
     -- LOT 66 : COMPATIBILITE D'UNE CONTRAINTE AVEC LA MARQUE (LRM 3.3.2,
     -- 3.5.7, 3.5.9) : INTERVALLE NON NUL HORS DE LA MARQUE, DIGITS PLUS
     -- GRAND, DELTA PLUS FIN.  UN INTERVALLE NUL EST TOUJOURS COMPATIBLE.
     TYPE INT IS RANGE 1 .. 10;
     TYPE FL IS DIGITS 4 RANGE -1.0 .. 10.0;
     TYPE FIX IS DELTA 0.5 RANGE -3.0 .. 3.0;
     PROCEDURE ESSAI (NOM : STRING; LEVEE : BOOLEAN) IS
     BEGIN
          IF NOT LEVEE THEN FAILED (NOM); END IF;
     END ESSAI;
BEGIN
     TEST ("CTLCOMPAT1", "COMPATIBILITE DES CONTRAINTES SCALAIRES");
     BEGIN
          DECLARE SUBTYPE S IS INT RANGE 0 .. INT (IDENT_INT (5)); BEGIN ESSAI ("INT", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FL RANGE -2.0 .. 5.0; BEGIN ESSAI ("FL", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FIX RANGE -1.0 .. 3.5; BEGIN ESSAI ("FIX", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FL DIGITS 5; BEGIN ESSAI ("DIGITS", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FIX DELTA 0.25; BEGIN ESSAI ("DELTA", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE X : INT RANGE 5 .. INT (IDENT_INT (11)) := 5; BEGIN ESSAI ("OBJET", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               SUBTYPE S1 IS FL RANGE 20.0 .. -5.0;
               SUBTYPE S2 IS INT RANGE 11 .. INT (IDENT_INT (1));
               SUBTYPE S3 IS FL DIGITS 3 RANGE 0.0 .. 5.0;
               SUBTYPE S4 IS FIX DELTA 1.0 RANGE 0.0 .. 2.0;
          BEGIN
               NULL;
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("COMPATIBLES");
     END;
     RESULT;
END CTLCOMPAT1;
```

## soustyp1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE SOUSTYP1 IS
     -- LOT 66 : SUBTYPE S IS T SANS CONTRAINTE (SCALAIRE) -- LE NOEUD DE
     -- SOUS-TYPE EST CELUI DE T ET GARDE LE NIVEAU DE T ; S'FIRST LIT LE
     -- PATRON _S A SON NIVEAU.  CAS D'UNE INSTANCE COPIEE (SUB_T IS T).
     TYPE FLT IS DIGITS 5 RANGE 0.0 .. 10.0;
     TYPE INT IS RANGE -6 .. 6;
     SUBTYPE NOINT IS INT RANGE INT (IDENT_INT (1)) .. INT (IDENT_INT (-1));
     OBJ : FLT := 1.0;
     GENERIC
          TYPE T IS DIGITS <>;
     PACKAGE P IS
          SUBTYPE SUB_T IS T;
          VAR : SUB_T;
     END P;
     GENERIC
          TYPE I IS (<>);
     PROCEDURE R;
     PROCEDURE R IS
          SUBTYPE SI IS I;
     BEGIN
          IF SI'FIRST /= SI'VAL (IDENT_INT (1)) OR SI'LAST /= SI'VAL (IDENT_INT (-1)) THEN
               FAILED ("SI'FIRST, SI'LAST");
          END IF;
     END R;
     PROCEDURE R1 IS NEW R (NOINT);
     PROCEDURE R2 IS NEW R (NOINT);
BEGIN
     TEST ("SOUSTYP1", "SOUS-TYPE SANS CONTRAINTE D'UN SCALAIRE");
     DECLARE
          PACKAGE P1 IS NEW P (FLT);
          USE P1;
     BEGIN
          VAR := SUB_T'(1.0);
          OBJ := OBJ + VAR;
          IF OBJ NOT IN SUB_T THEN FAILED ("SUB_T"); END IF;
          BEGIN
               VAR := SUB_T (IDENT_INT (11));
               FAILED ("SUB_T NON CONTROLE");
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;
     OBJ := 10.0;
     R1;
     R2;
     RESULT;
END SOUSTYP1;
```

