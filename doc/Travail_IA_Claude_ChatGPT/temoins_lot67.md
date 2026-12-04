# Témoins du lot 67 — restes du lot C (génériques locaux)

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… soustyp1 geninst9 fixe3 renom2`). Les **120 témoins** passent avec T1 et T2. Avec les compilateurs du lot 66, les trois nouveaux ne compilent pas ou échouent.

| Témoin | Tests ACVC d'origine | Contenu |
|---|---|---|
| `geninst9` | cc3601a, cc1220a, cc3208a, cc3504c, cc3234a | actuel attribut d'un sous-programme formel (`JOUR'SUCC`, `JOUR'IMAGE`) ; défauts `T'FIRST`, `T'LAST`, `T'SIZE` d'objets formels ; discriminants d'un privé formel (12.3.2) ; accès à accès contraint (12.3.5) ; objet formel tableau `in out` d'une instance de paquetage |
| `fixe3` | cc3407b, cc3504d, c35904b | `FIX (3)` et `FIX (1)` (littéral universel) ; sous-type fixe à borne dynamique `FIX (L)` et son contrôle ; contrôle d'instanciation sur un sous-type désigné fixe ; sous-type d'un formel `DELTA <>` dans une instance, contrôlé |
| `renom2` | c85005g, c85006g, c64104o, cc3606b | `XJ : INTEGER RENAMES J` (`J : INT`) contrôlé selon `INT` ; idem à travers un formel `in out` ; constante non statique `P.C` ; constante énumérée non statique en actuel ; formel `in out STRING` : bornes de l'objet renommé |

En écrivant `renom2`, un défaut hors génériques est apparu : `RETURN JOUR'POS (X)` dans une fonction à résultat INTEGER fait lever `CODE_RETURN : type de retour non gere` à l'expanseur (type universel). Le témoin l'évite ; noté dans la passation.

## geninst9.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST9 IS
     -- LOT 67 : RESTES DU LOT C.  ATTRIBUT ACTUEL D'UN SOUS-PROGRAMME FORMEL
     -- (12.3.6) ; DEFAUTS DES OBJETS FORMELS LISANT T'FIRST ; CONTROLES
     -- D'INSTANCIATION : DISCRIMINANTS D'UN PRIVE FORMEL (12.3.2), SOUS-TYPE
     -- DESIGNE CONTRAINT PAR DISCRIMINANT, ACCES A ACCES CONTRAINT (12.3.5) ;
     -- OBJET FORMEL TABLEAU D'UNE INSTANCE DE PAQUETAGE.
     TYPE JOUR IS (LUN, MAR, MER, JEU, VEN);
     SUBTYPE INT IS INTEGER RANGE 1 .. 3;
     TYPE REC (D : INTEGER) IS RECORD NULL; END RECORD;
     TYPE AR IS ACCESS REC;
     TYPE TAB IS ARRAY (1 .. 3) OF INTEGER;
     TYPE TT IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
     X : TT (1 .. 3) := (0, 0, 0);

     GENERIC
          TYPE E IS (<>);
          WITH FUNCTION SUIV (X : E) RETURN E;
          WITH FUNCTION IMG (X : E) RETURN STRING;
     FUNCTION APPLIQUER (X : E) RETURN STRING;
     FUNCTION APPLIQUER (X : E) RETURN STRING IS
     BEGIN
          RETURN IMG (SUIV (X));
     END APPLIQUER;
     FUNCTION F1 IS NEW APPLIQUER (JOUR, JOUR'SUCC, JOUR'IMAGE);

     GENERIC
          TYPE T IS RANGE <>;
          P1 : T := T'FIRST;
          P2 : T := T'LAST;
          P3 : INTEGER := T'SIZE;
     PACKAGE DEFAUTS IS
          V1 : T := P1;
          V2 : T := P2;
     END DEFAUTS;

     GENERIC
          TYPE P (D : INT) IS PRIVATE;
     PACKAGE DISCR IS END DISCR;

     GENERIC
          TYPE FA IS ACCESS AR (2);
     PACKAGE ACCACC IS END ACCACC;

     GENERIC
          TYPE FT IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
          OBJ : IN OUT FT;
     PACKAGE TABLEAU IS
          PROCEDURE METTRE;
     END TABLEAU;
     PACKAGE BODY TABLEAU IS
          PROCEDURE METTRE IS
          BEGIN
               OBJ := (7, 8, 9);
          END METTRE;
     END TABLEAU;

BEGIN
     TEST ("GENINST9", "RESTES DU LOT C : ATTRIBUTS ACTUELS, DEFAUTS, CONTROLES");
     IF F1 (MAR) /= "MER" THEN FAILED ("ATTRIBUT ACTUEL : " & F1 (MAR)); END IF;
     DECLARE
          TYPE PETIT IS RANGE -5 .. 7;
          PACKAGE D1 IS NEW DEFAUTS (PETIT);
     BEGIN
          IF D1.V1 /= -5 OR D1.V2 /= 7 THEN FAILED ("DEFAUTS T'FIRST, T'LAST"); END IF;
     END;
     FOR I IN 2 .. 4 LOOP
          DECLARE
               SUBTYPE INT1 IS INTEGER RANGE 1 .. I;
               TYPE REC1 (D : INT1) IS RECORD NULL; END RECORD;
          BEGIN
               DECLARE
                    PACKAGE N IS NEW DISCR (REC1);
               BEGIN
                    IF I /= 3 THEN FAILED ("DISCRIMINANTS : PAS D'EXCEPTION" & INTEGER'IMAGE (I)); END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 3 THEN FAILED ("DISCRIMINANTS : EXCEPTION A TORT"); END IF;
          END;
     END LOOP;
     FOR I IN 1 .. 3 LOOP
          BEGIN
               DECLARE
                    TYPE AAR IS ACCESS AR (IDENT_INT (I));
                    PACKAGE N IS NEW ACCACC (AAR);
               BEGIN
                    IF I /= 2 THEN FAILED ("ACCES A ACCES : PAS D'EXCEPTION" & INTEGER'IMAGE (I)); END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 2 THEN FAILED ("ACCES A ACCES : EXCEPTION A TORT"); END IF;
          END;
     END LOOP;
     DECLARE
          PACKAGE TB IS NEW TABLEAU (TT, X);
     BEGIN
          TB.METTRE;
          IF X /= (7, 8, 9) THEN FAILED ("OBJET FORMEL TABLEAU"); END IF;
     END;
     RESULT;
END GENINST9;
```

## fixe3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE FIXE3 IS
     -- LOT 67 : FIXES.  CONVERSION D'UN ENTIER STATIQUE (FIX (3), LITTERAL
     -- UNIVERSEL) ; SOUS-TYPE A BORNE DYNAMIQUE (FIX (L)) ; SOUS-TYPE D'UN
     -- FORMEL DELTA <> DANS UNE INSTANCE (TAILLE ET SMALL DE L'ACTUEL) ;
     -- CONTROLE D'INSTANCIATION SUR LE SOUS-TYPE DESIGNE FIXE.
     TYPE FIX IS DELTA 0.125 RANGE 0.0 .. 5.0;
     L : INTEGER := IDENT_INT (2);
     V : FIX := FIX (3);
     SUBTYPE SFIX IS FIX RANGE FIX (L) .. FIX (3);
     SUBTYPE FX IS FIX RANGE 2.0 .. 3.0;
     TYPE AF IS ACCESS SFIX;
     GENERIC
          TYPE A IS ACCESS FX;
     PACKAGE PF IS END PF;
     GENERIC
          TYPE F IS DELTA <>;
     FUNCTION MOITIE (X : F) RETURN F;
     FUNCTION MOITIE (X : F) RETURN F IS
          SUBTYPE SF IS F RANGE 0.0 .. 2.0;
          Y : SF := X / 2;
     BEGIN
          RETURN Y;
     END MOITIE;
     FUNCTION M IS NEW MOITIE (FIX);
BEGIN
     TEST ("FIXE3", "FIXES : CONVERSIONS STATIQUES, BORNES DYNAMIQUES, INSTANCES");
     IF V /= 3.0 THEN FAILED ("FIX (3)"); END IF;
     V := FIX (1);
     IF V /= 1.0 THEN FAILED ("FIX (1)"); END IF;
     IF SFIX'FIRST /= 2.0 OR SFIX'LAST /= 3.0 THEN FAILED ("BORNES DE SFIX"); END IF;
     BEGIN
          V := SFIX (FIX (L - 1));
          FAILED ("SFIX NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          PACKAGE P1 IS NEW PF (AF);
     BEGIN
          NULL;
     EXCEPTION
          WHEN OTHERS => FAILED ("EXCEPTION DANS P1");
     END;
     IF M (3.0) /= 1.5 THEN FAILED ("MOITIE"); END IF;
     BEGIN
          V := M (5.0);
          FAILED ("SF NON CONTROLE DANS L'INSTANCE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
EXCEPTION
     WHEN CONSTRAINT_ERROR => FAILED ("CONSTRAINT_ERROR A TORT"); RESULT;
END FIXE3;
```

## renom2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RENOM2 IS
     -- LOT 67 : RENOMMAGES ET CONSTANTES.  L'OBJET RENOMMANT A LE SOUS-TYPE DE
     -- L'OBJET RENOMME (8.5), AUSSI POUR UN FORMEL IN OUT ; CONSTANTE NON
     -- STATIQUE D'UN PAQUETAGE LUE PAR NOM DEVELOPPE ; CONSTANTE ENUMEREE NON
     -- STATIQUE EN ACTUEL ; FORMEL IN OUT COMPOSITE (CHEMIN DU RENOMMAGE).
     SUBTYPE INT IS INTEGER RANGE -100 .. 100;
     TYPE JOUR IS (LUN, MAR, MER);
     J : INT := 5;
     XJ : INTEGER RENAMES J;
     DG : INT := 0;
     CH : STRING (1 .. 3) := "ABC";
     PACKAGE P IS
          C : CONSTANT INTEGER := IDENT_INT (42);
          E : CONSTANT JOUR := JOUR'VAL (IDENT_INT (2));
     END P;
     GENERIC
          G : IN OUT INTEGER;
     PROCEDURE GEN;
     PROCEDURE GEN IS
          XG : INTEGER RENAMES G;
     BEGIN
          XG := IDENT_INT (INTEGER'LAST);
          FAILED ("XG NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END GEN;
     PROCEDURE PG IS NEW GEN (DG);
     PROCEDURE VERIF (X : JOUR) IS
     BEGIN
          IF X /= MER THEN FAILED ("P.E EN ACTUEL"); END IF;
     END VERIF;
     GENERIC
          S : IN OUT STRING;
     PROCEDURE REMPLIR;
     PROCEDURE REMPLIR IS
     BEGIN
          S := "XYZ";
          IF S /= "XYZ" THEN FAILED ("S DANS L'INSTANCE"); END IF;
     END REMPLIR;
     PROCEDURE R IS NEW REMPLIR (CH);
BEGIN
     TEST ("RENOM2", "RENOMMAGES, CONSTANTES NON STATIQUES");
     BEGIN
          XJ := IDENT_INT (INTEGER'LAST);
          FAILED ("XJ NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF J /= 5 THEN FAILED ("J ALTERE"); END IF;
     PG;
     IF P.C /= 42 THEN FAILED ("P.C"); END IF;
     VERIF (P.E);
     R;
     IF CH /= "XYZ" THEN FAILED ("CH"); END IF;
     RESULT;
END RENOM2;
```

