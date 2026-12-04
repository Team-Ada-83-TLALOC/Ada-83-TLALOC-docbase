# Témoins du lot 70 — retrait du modèle partagé des génériques (temps 2c)

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… fichgen1 tiogen1 genpaq1 enumgen1 unchk1 fixgen1`). Les **129 témoins** passent avec T1 et T2 ; les trois nouveaux passent aussi avec le T2 assemblé par fasmg (ainsi que `fichgen1`, `tiogen1`, `genpaq1`, `numio1`). Avec le compilateur du lot 69 : `enumgen1` passe (ENUMERATION_IO partagé, il sert ici de non-régression de la copie), l'expanseur plante sur `unchk1` (instance d'`UNCHECKED_CONVERSION` d'un énuméré vers un entier, et `UNCHECKED_DEALLOCATION`), `fixgen1` lève CONSTRAINT_ERROR au lieu de DATA_ERROR.

| Témoin | Tests ACVC d'origine | Contenu |
|---|---|---|
| `enumgen1` | ce3901a, ce3905a | ENUMERATION_IO par copie : sous-type contraint (DATA_ERROR hors du sous-type, ITEM intact), `LOWER_CASE`, littéral caractère, `BOOLEAN`, PUT sur chaîne cadré à gauche (LRM 14.3.9), instances dans un sous-programme interne |
| `unchk1` | cd3014c, cd1009m | `UNCHECKED_CONVERSION` d'un énuméré à clause de représentation vers un entier et vers un tableau (le code de la clause, pas la position, LRM 13.3), d'un entier vers l'énuméré, d'un record vers un tableau ; `UNCHECKED_DEALLOCATION` (`X := null`, l'objet désigné reste accessible par une autre valeur d'accès) |
| `fixgen1` | ce3804e | FIXED_IO.GET d'une valeur hors du sous-type : DATA_ERROR, ITEM intact ; bornes acceptées |

Témoin négatif (hors liste) : `corpsabs1.ada`, avec `corpsabs1_0.ada` compilé d'abord, instancie un générique de bibliothèque dont le corps n'est pas compilé. Diagnostic attendu, à la colonne de l'instance : `CORPS DU GENERIQUE ECHANGER NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)`.

## enumgen1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE ENUMGEN1 IS
     -- LOT 70 : TEXT_IO.ENUMERATION_IO PAR COPIE (IMAGES PAR ENUM'IMAGE).
     -- SOUS-TYPE CONTRAINT, MINUSCULES, LARGEUR, LITTERAL CARACTERE,
     -- INSTANCE DANS UN SOUS-PROGRAMME INTERNE, VALEUR HORS DU SOUS-TYPE ;
     -- PUT SUR CHAINE : CADRE A GAUCHE, BLANCS A DROITE (LRM 14.3.9).
     TYPE COULEUR IS (ROUGE, VERT, BLEU, JAUNE);
     SUBTYPE FROIDE IS COULEUR RANGE VERT .. BLEU;
     TYPE SIGNE IS ('+', '-', NEUTRE);
     S : STRING (1 .. 10);

     PROCEDURE INTERNE IS
          PACKAGE CIO IS NEW ENUMERATION_IO (COULEUR);
          PACKAGE FIO IS NEW ENUMERATION_IO (FROIDE);
          PACKAGE SIO IS NEW ENUMERATION_IO (SIGNE);
          PACKAGE BIO IS NEW ENUMERATION_IO (BOOLEAN);
          C : COULEUR := ROUGE;
          F : FROIDE := VERT;
          G : SIGNE := NEUTRE;
          B : BOOLEAN := FALSE;
          L : POSITIVE;
     BEGIN
          CIO.PUT (S, JAUNE);
          IF S /= "JAUNE     " THEN FAILED ("PUT JAUNE : " & S); END IF;
          CIO.PUT (S, BLEU, LOWER_CASE);
          IF S /= "bleu      " THEN FAILED ("PUT LOWER_CASE : " & S); END IF;
          CIO.GET ("  vert ", C, L);
          IF C /= VERT OR L /= 6 THEN FAILED ("GET vert"); END IF;
          FIO.GET ("BLEU", F, L);
          IF F /= BLEU THEN FAILED ("GET BLEU (FROIDE)"); END IF;
          BEGIN
               FIO.GET ("ROUGE", F, L);
               FAILED ("DATA_ERROR ATTENDU (FROIDE)");
          EXCEPTION
               WHEN DATA_ERROR =>
                    IF F /= BLEU THEN FAILED ("ITEM MODIFIE"); END IF;
          END;
          SIO.PUT (S, '-');
          IF S /= "'-'       " THEN FAILED ("PUT CARACTERE : " & S); END IF;
          SIO.GET ("'+'", G, L);
          IF G /= '+' OR L /= 3 THEN FAILED ("GET CARACTERE"); END IF;
          SIO.PUT (S, NEUTRE, LOWER_CASE);
          IF S /= "neutre    " THEN FAILED ("PUT neutre : " & S); END IF;
          BIO.GET ("True", B, L);
          IF NOT B THEN FAILED ("GET True"); END IF;
          BEGIN
               BIO.GET ("VRAI", B, L);
               FAILED ("DATA_ERROR ATTENDU (BOOLEAN)");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;
BEGIN
     TEST ("ENUMGEN1", "ENUMERATION_IO PAR COPIE");
     INTERNE;
     RESULT;
END ENUMGEN1;
```

## unchk1.ada

```ada
WITH REPORT; USE REPORT;
WITH UNCHECKED_CONVERSION;
WITH UNCHECKED_DEALLOCATION;
PROCEDURE UNCHK1 IS
     -- LOT 70 : UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION, SEULES
     -- INSTANCES QUI NE SONT PAS DES COPIES (CORPS FABRIQUES PAR
     -- L'EXPANSEUR).  SCALAIRE VERS COMPOSITE ET VERS SCALAIRE ; ENUMERE
     -- A CLAUSE DE REPRESENTATION : LE CODE DE LA CLAUSE, PAS LA POSITION
     -- (LRM 13.3) ; DESALLOCATION : X := NULL (LRM 13.10.1).
     TYPE HUE IS (RED, BLUE, YELLOW);
     FOR HUE USE (RED => 8, BLUE => 16, YELLOW => 32);
     TYPE OCTET IS RANGE 0 .. 255;
     FOR OCTET'SIZE USE 8;
     FOR HUE'SIZE USE 8;
     TYPE BITS IS ARRAY (1 .. 1) OF OCTET;
     TYPE REC IS RECORD A, B : INTEGER; END RECORD;
     TYPE ACC IS ACCESS REC;
     TYPE TAB IS ARRAY (1 .. 2) OF INTEGER;

     FUNCTION VERS_OCTET IS NEW UNCHECKED_CONVERSION (HUE, OCTET);
     FUNCTION VERS_HUE IS NEW UNCHECKED_CONVERSION (OCTET, HUE);
     FUNCTION VERS_BITS IS NEW UNCHECKED_CONVERSION (HUE, BITS);
     FUNCTION VERS_TAB IS NEW UNCHECKED_CONVERSION (REC, TAB);
     PROCEDURE LIBERER IS NEW UNCHECKED_DEALLOCATION (REC, ACC);

     H : HUE := HUE'VAL (IDENT_INT (1));
     P : ACC := NEW REC'(3, 4);
     Q : ACC := P;
     T : TAB;
BEGIN
     TEST ("UNCHK1", "UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION");
     IF VERS_OCTET (H) /= 16 THEN FAILED ("CODE DE BLUE"); END IF;
     IF VERS_OCTET (YELLOW) /= 32 THEN FAILED ("CODE DE YELLOW"); END IF;
     IF VERS_HUE (OCTET (IDENT_INT (8))) /= RED THEN FAILED ("HUE DU CODE 8"); END IF;
     IF VERS_BITS (YELLOW) (1) /= 32 THEN FAILED ("BITS DE YELLOW"); END IF;
     T := VERS_TAB (P.ALL);
     IF T /= (3, 4) THEN FAILED ("RECORD VERS TABLEAU"); END IF;
     LIBERER (P);
     IF P /= NULL THEN FAILED ("P NON NUL"); END IF;
     IF Q = NULL OR ELSE Q.A /= 3 THEN FAILED ("Q MODIFIE"); END IF;
     RESULT;
END UNCHK1;
```

## fixgen1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE FIXGEN1 IS
     -- LOT 70 : FIXED_IO.GET D'UNE VALEUR HORS DU SOUS-TYPE NUM : DATA_ERROR
     -- (LRM 14.3.8), ITEM INTACT ; BORNES ACCEPTEES.
     TYPE FX IS DELTA 0.001 RANGE 1.0 .. 3.0;
     PACKAGE FX_IO IS NEW FIXED_IO (FX);
     X : FX := 2.0;
     L : POSITIVE;
BEGIN
     TEST ("FIXGEN1", "FIXED_IO, VALEUR HORS DU SOUS-TYPE");
     FX_IO.GET ("1.25", X, L);
     IF X /= 1.25 THEN FAILED ("GET 1.25"); END IF;
     BEGIN
          FX_IO.GET ("-7.5", X, L);
          FAILED ("DATA_ERROR ATTENDU - 1");
     EXCEPTION
          WHEN DATA_ERROR =>
               IF X /= 1.25 THEN FAILED ("ITEM MODIFIE - 1"); END IF;
     END;
     BEGIN
          FX_IO.GET ("3.5", X, L);
          FAILED ("DATA_ERROR ATTENDU - 2");
     EXCEPTION
          WHEN DATA_ERROR => NULL;
     END;
     FX_IO.GET ("3.0", X, L);
     IF X /= 3.0 THEN FAILED ("GET 3.0"); END IF;
     FX_IO.GET ("1.0", X, L);
     IF X /= 1.0 THEN FAILED ("GET 1.0"); END IF;
     RESULT;
END FIXGEN1;
```

## corpsabs1_0.ada

```ada
GENERIC
     TYPE T IS PRIVATE;
PROCEDURE ECHANGER (A, B : IN OUT T);
```

## corpsabs1.ada

```ada
WITH ECHANGER;
PROCEDURE CORPSABS1 IS
     -- LOT 70 (TEMOIN NEGATIF) : LE CORPS D'ECHANGER N'EST PAS COMPILE.  PLUS
     -- DE MODELE PARTAGE : L'INSTANCIATION EST REFUSEE (LRM 10.3).
     PROCEDURE ECHANGER_ENTIERS IS NEW ECHANGER (INTEGER);
     X, Y : INTEGER := 1;
BEGIN
     ECHANGER_ENTIERS (X, Y);
END CORPSABS1;
```
