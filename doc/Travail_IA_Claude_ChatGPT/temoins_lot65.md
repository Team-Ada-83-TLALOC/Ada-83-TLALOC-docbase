# Témoins du lot 65 — instances copiées des paquetages génériques (lot C)

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… geninst5 geninst6 geninst7 geninst8`). Les **113 témoins** passent avec T1 et T2.

| Témoin | Sonde | Contenu |
|---|---|---|
| `geninst6` | g2 | paquetage générique sans formel, état dans le corps, instructions du corps ; deux instances, état propre à chacune |
| `geninst7` | g7 (corrigée) | instance d'une procédure générique dans le corps d'un paquetage générique, actuels `INTEGER` et `S2C` (sous-type nommé de `STRING`) |
| `geninst8` | g10 | 12.3.4 : sous-type d'indice d'un type tableau formel différent de celui de l'actuel → CONSTRAINT_ERROR ; gestionnaire du corps d'un paquetage instancié ; exception propre à chaque instance (`N1.E` ≠ `N2.E`) ; 3.9 : instanciation avant le corps → PROGRAM_ERROR |

Les sondes `g3` et `g7` étaient illégales (actuel `STRING (1 .. 3)` d'un type formel, 12.3.2) : corrigées avec un sous-type nommé. `g3` bute maintenant sur un défaut ordinaire de l'expanseur (`RETURN T (H + 1)`, composant d'un tableau de chaînes : TROU `CODE_RETURN`), hors génériques. `g2b` (générique de bibliothèque) attend le temps 2.

## geninst6.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST6 IS
     -- LOT 65 : INSTANCE COPIEE DE PAQUETAGE GENERIQUE ; PAQUETAGE GENERIQUE A ETAT DANS LE CORPS, DEUX INSTANCES (ETAT PROPRE A CHACUNE).
     GENERIC
     PACKAGE COMPTEUR IS
          PROCEDURE INCR;
          FUNCTION VALEUR RETURN INTEGER;
     END COMPTEUR;
     PACKAGE BODY COMPTEUR IS
          N : INTEGER := 0;
          PROCEDURE INCR IS BEGIN N := N + 1; END INCR;
          FUNCTION VALEUR RETURN INTEGER IS BEGIN RETURN N; END VALEUR;
     BEGIN
          N := 10;
     END COMPTEUR;
     PACKAGE C1 IS NEW COMPTEUR;
     PACKAGE C2 IS NEW COMPTEUR;
BEGIN
     TEST ("GENINST6", "GENERIQUE : ETAT PROPRE A CHAQUE INSTANCE DE PAQUETAGE");
     C1.INCR; C1.INCR; C2.INCR;
     IF C1.VALEUR /= 12 OR C2.VALEUR /= 11 THEN
          FAILED ("ETAT PARTAGE :" & INTEGER'IMAGE (C1.VALEUR) & INTEGER'IMAGE (C2.VALEUR));
     END IF;
     RESULT;
END GENINST6;
```

## geninst7.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST7 IS
     -- LOT 65 : INSTANCE COPIEE DE PAQUETAGE GENERIQUE ; INSTANCE DE SOUS-PROGRAMME DANS UN CORPS DE PAQUETAGE GENERIQUE.
     I, J : INTEGER;
     SUBTYPE S2C IS STRING (1 .. 2);
     S1, S2 : S2C;
     GENERIC
          TYPE T IS PRIVATE;
     PROCEDURE ECHANGE (A, B : IN OUT T);
     PROCEDURE ECHANGE (A, B : IN OUT T) IS
          C : T := A;
     BEGIN
          A := B; B := C;
     END ECHANGE;
     GENERIC
          TYPE T IS PRIVATE;
     PACKAGE ENV IS
          PROCEDURE ECH (A, B : IN OUT T);
     END ENV;
     PACKAGE BODY ENV IS
          PROCEDURE E IS NEW ECHANGE (T);
          PROCEDURE ECH (A, B : IN OUT T) IS BEGIN E (A, B); END ECH;
     END ENV;
     PACKAGE EI IS NEW ENV (INTEGER);
     PACKAGE ES IS NEW ENV (S2C);
BEGIN
     TEST ("GENINST7", "GENERIQUE : INSTANCE DANS UN CORPS GENERIQUE");
     I := 1; J := 2; S1 := "AB"; S2 := "CD";
     EI.ECH (I, J); ES.ECH (S1, S2);
     IF I /= 2 OR J /= 1 OR S1 /= "CD" OR S2 /= "AB" THEN FAILED ("VALEURS"); END IF;
     RESULT;
END GENINST7;
```

## geninst8.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST8 IS
     -- LOT 65 : CONTROLES A L'INSTANCIATION (LRM 12.3.4, 3.9), GESTIONNAIRE
     -- D'UN CORPS DE PAQUETAGE, EXCEPTION PROPRE A CHAQUE INSTANCE.
     SUBTYPE CI IS INTEGER RANGE 1 .. IDENT_INT (3);
     COMPTE : INTEGER := 0;

     GENERIC
          TYPE FT IS ARRAY (CI RANGE <>) OF INTEGER;
     PACKAGE P IS
          E : EXCEPTION;
          PROCEDURE LEVER;
     END P;

     PACKAGE BODY P IS
          PROCEDURE LEVER IS BEGIN RAISE E; END LEVER;
     BEGIN
          COMPTE := COMPTE + 1;
          IF COMPTE = 2 THEN
               RAISE CONSTRAINT_ERROR;
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => COMPTE := 10;
     END P;

BEGIN
     TEST ("GENINST8", "CONTROLES A L'INSTANCIATION, GESTIONNAIRE DE CORPS DE PAQUETAGE");

     FOR I IN 1 .. IDENT_INT (2) LOOP
          DECLARE
               SUBTYPE INT IS INTEGER RANGE I .. IDENT_INT (3);
               TYPE ARR IS ARRAY (INT RANGE <>) OF INTEGER;
          BEGIN
               DECLARE
                    PACKAGE NP IS NEW P (ARR);
               BEGIN
                    IF I /= 1 THEN
                         FAILED ("CONSTRAINT_ERROR NON LEVEE");
                    END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 1 THEN
                         FAILED ("CONSTRAINT_ERROR LEVEE A TORT");
                    END IF;
          END;
     END LOOP;

     DECLARE
          TYPE A3 IS ARRAY (CI RANGE <>) OF INTEGER;
          PACKAGE N1 IS NEW P (A3);
          PACKAGE N2 IS NEW P (A3);
     BEGIN
          IF COMPTE /= 11 THEN                -- 1 (NP), 10 (N1 : CE RATTRAPEE), 11 (N2)
               FAILED ("GESTIONNAIRE DU CORPS :" & INTEGER'IMAGE (COMPTE));
          END IF;
          BEGIN
               N1.LEVER;
               FAILED ("N1.E NON LEVEE");
          EXCEPTION
               WHEN N2.E => FAILED ("EXCEPTION PARTAGEE ENTRE INSTANCES");
               WHEN N1.E => NULL;
          END;
     END;

     BEGIN
          DECLARE
               GENERIC
               PROCEDURE G;
               PROCEDURE NG IS NEW G;         -- AVANT LE CORPS : PROGRAM_ERROR
               PROCEDURE G IS BEGIN NULL; END G;
          BEGIN
               FAILED ("PROGRAM_ERROR NON LEVEE");
          END;
     EXCEPTION
          WHEN PROGRAM_ERROR => NULL;
     END;
     RESULT;
END GENINST8;
```
