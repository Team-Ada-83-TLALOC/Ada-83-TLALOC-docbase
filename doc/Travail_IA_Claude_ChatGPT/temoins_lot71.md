# Témoins du lot 71 — runtime des fichiers

Ajoutés à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… enumgen1 unchk1 fixgen1 fichflt1 fichtmp1 txtdef1`). Les **132 témoins** passent avec T1 et T2 ; les trois nouveaux aussi avec le T2 assemblé par fasmg. Avec le compilateur et le runtime du lot 70, les trois lèvent une exception non rattrapée : STATUS_ERROR pour `fichflt1` et `fichtmp1` (fichier temporaire non créé), MODE_ERROR pour `txtdef1` (le `RESET` interdit passe, l'écriture suivante échoue).

| Témoin | Tests ACVC d'origine | Contenu |
|---|---|---|
| `fichflt1` | ce2201c, ce2201i, ce2401e | FLOAT sur 4 octets (taille du fichier mesurée par une instance de LONG_FLOAT), valeurs exactes en simple relues à l'identique (zéro, négatif, 2**120, dénormalisé 2**(−140)), 0.1 arrondi à la simple précision ; `DIGITS 5` en DIRECT_IO ; LONG_FLOAT sur 8 octets ; BOOLEAN sur un octet ; `RESET` vers OUT_FILE qui recommence le fichier |
| `fichtmp1` | ce2108a, ce2102b/l/m, ce2110c, ce2201k, ce2107h | fichier temporaire d'éléments d'accès (`ITEM'ADDRESS` d'un accès), détruit à `CLOSE` ; STATUS_ERROR (`CLOSE`, `DELETE` non ouvert, `CREATE` déjà ouvert) ; NAME_ERROR (`OPEN` d'un fichier absent) ; deux fichiers internes sur un même fichier externe ; MODE_ERROR (`WRITE` en IN_FILE, `END_OF_FILE` en OUT_FILE) |
| `txtdef1` | ce3102h | TEXT_IO : `RESET` du fichier de sortie, puis d'entrée, par défaut vers un autre mode : MODE_ERROR ; `RESET` sans changer de mode permis |

## fichflt1.ada

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHFLT1 IS
     -- LOT 71 : UN FLOTTANT SIMPLE (FLOAT) OCCUPE 4 OCTETS (IEEE SIMPLE) DANS UN
     -- FICHIER, UN LONG_FLOAT 8 ; BOOLEAN UN OCTET.  VALEURS RELUES EXACTEMENT
     -- (VALEURS EXACTES EN SIMPLE), DENORMALISE, NEGATIF, ZERO ; UNE VALEUR
     -- QUELCONQUE EST ARRONDIE A LA SIMPLE PRECISION ; FICHIER TEMPORAIRE.
     TYPE F5 IS DIGITS 5 RANGE -1.0E10 .. 1.0E10;
     PACKAGE SF IS NEW SEQUENTIAL_IO (FLOAT);
     PACKAGE DF IS NEW DIRECT_IO (F5);
     PACKAGE DL IS NEW DIRECT_IO (LONG_FLOAT);
     PACKAGE DB IS NEW DIRECT_IO (BOOLEAN);
     TYPE TABF IS ARRAY (1 .. 6) OF FLOAT;
     V : CONSTANT TABF := (0.0, 1.5, -3.25, 2.0 ** 120, 2.0 ** (-140), -1.0);
     S : SF.FILE_TYPE;
     D : DF.FILE_TYPE;
     L : DL.FILE_TYPE;
     B : DB.FILE_TYPE;
     X : FLOAT := 0.0;
     Y : F5;
     Z : LONG_FLOAT;
     Q : BOOLEAN;
BEGIN
     TEST ("FICHFLT1", "FLOAT SUR 4 OCTETS DANS LES FICHIERS");
     SF.CREATE (S, SF.OUT_FILE, "fichflt1_s.tmp");
     FOR I IN V'RANGE LOOP
          SF.WRITE (S, V (I));
     END LOOP;
     SF.CLOSE (S);
     DL.OPEN (L, DL.IN_FILE, "fichflt1_s.tmp");
     IF INTEGER (DL.SIZE (L)) /= 3 THEN FAILED ("TAILLE : 6 FLOAT /= 24 OCTETS"); END IF;
     DL.CLOSE (L);
     SF.OPEN (S, SF.IN_FILE, "fichflt1_s.tmp");
     FOR I IN V'RANGE LOOP
          SF.READ (S, X);
          IF X /= V (I) THEN FAILED ("FLOAT RELU" & INTEGER'IMAGE (I)); END IF;
     END LOOP;
     IF NOT SF.END_OF_FILE (S) THEN FAILED ("FIN DE FICHIER"); END IF;
     SF.RESET (S, SF.OUT_FILE);
     SF.WRITE (S, 0.1);
     SF.RESET (S, SF.IN_FILE);
     SF.READ (S, X);
     IF ABS (X - 0.1) > 0.1 * 2.0 ** (-23) THEN FAILED ("0.1 ARRONDI"); END IF;
     IF NOT SF.END_OF_FILE (S) THEN FAILED ("RESET OUT_FILE : ANCIEN CONTENU"); END IF;
     SF.DELETE (S);

     DF.CREATE (D);
     DF.WRITE (D, 2.5, 3);
     DF.WRITE (D, -7.0, 1);
     IF INTEGER (DF.SIZE (D)) /= 3 THEN FAILED ("DIRECT_IO F5 : SIZE"); END IF;
     DF.READ (D, Y, 3);
     IF Y /= 2.5 THEN FAILED ("DIRECT_IO F5 : READ 3"); END IF;
     DF.READ (D, Y, 1);
     IF Y /= -7.0 THEN FAILED ("DIRECT_IO F5 : READ 1"); END IF;
     DF.CLOSE (D);

     DL.CREATE (L);
     DL.WRITE (L, 1.0 / 3.0);
     DL.RESET (L);
     DL.READ (L, Z);
     IF Z /= 1.0 / 3.0 THEN FAILED ("LONG_FLOAT RELU"); END IF;
     DL.CLOSE (L);

     DB.CREATE (B);
     DB.WRITE (B, TRUE); DB.WRITE (B, FALSE); DB.WRITE (B, TRUE);
     IF INTEGER (DB.SIZE (B)) /= 3 THEN FAILED ("BOOLEAN : SIZE"); END IF;
     DB.READ (B, Q, 2);
     IF Q THEN FAILED ("BOOLEAN RELU"); END IF;
     DB.CLOSE (B);
     RESULT;
END FICHFLT1;
```

## fichtmp1.ada

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHTMP1 IS
     -- LOT 71 : SEQUENTIAL_IO ET DIRECT_IO.  FICHIERS TEMPORAIRES (NOM NUL),
     -- DETRUITS A LA FERMETURE ; STATUS_ERROR (DEJA OUVERT, NON OUVERT) ;
     -- NAME_ERROR (OUVERTURE IMPOSSIBLE) ; MODE_ERROR ; ELEMENT D'ACCES
     -- (ITEM'ADDRESS D'UN ACCES, LRM 13.7.2) ; DEUX FICHIERS INTERNES SUR UN
     -- MEME FICHIER EXTERNE.
     TYPE ACC IS ACCESS INTEGER;
     PACKAGE SA IS NEW SEQUENTIAL_IO (ACC);
     PACKAGE DI IS NEW DIRECT_IO (INTEGER);
     PACKAGE SI IS NEW SEQUENTIAL_IO (INTEGER);
     F, G : SA.FILE_TYPE;
     D, E : DI.FILE_TYPE;
     S : SI.FILE_TYPE;
     P : ACC := NEW INTEGER'(7);
     Q : ACC;
     N : INTEGER;
BEGIN
     TEST ("FICHTMP1", "SEQUENTIAL_IO ET DIRECT_IO : TEMPORAIRES, EXCEPTIONS");

     SA.CREATE (F);
     SA.WRITE (F, P);
     SA.WRITE (F, NULL);
     SA.RESET (F, SA.IN_FILE);
     SA.READ (F, Q);
     IF Q /= P OR ELSE Q.ALL /= 7 THEN FAILED ("ACCES RELU"); END IF;
     SA.READ (F, Q);
     IF Q /= NULL THEN FAILED ("NULL RELU"); END IF;
     DECLARE
          NOM : CONSTANT STRING := SA.NAME (F);
     BEGIN
          SA.CLOSE (F);
          BEGIN
               SA.OPEN (G, SA.IN_FILE, NOM);
               FAILED ("TEMPORAIRE NON DETRUIT A CLOSE");
               SA.CLOSE (G);
          EXCEPTION
               WHEN SA.NAME_ERROR => NULL;
          END;
     END;

     BEGIN
          SA.CLOSE (F);
          FAILED ("STATUS_ERROR ATTENDU : CLOSE");
     EXCEPTION
          WHEN SA.STATUS_ERROR => NULL;
     END;
     BEGIN
          DI.DELETE (D);
          FAILED ("STATUS_ERROR ATTENDU : DELETE");
     EXCEPTION
          WHEN DI.STATUS_ERROR => NULL;
     END;
     BEGIN
          DI.OPEN (D, DI.IN_FILE, "fichtmp1_absent.tmp");
          FAILED ("NAME_ERROR ATTENDU : OPEN");
     EXCEPTION
          WHEN DI.NAME_ERROR => NULL;
     END;

     DI.CREATE (D, DI.INOUT_FILE, "fichtmp1_d.tmp");
     BEGIN
          DI.CREATE (D);
          FAILED ("STATUS_ERROR ATTENDU : CREATE");
     EXCEPTION
          WHEN DI.STATUS_ERROR => NULL;
     END;
     DI.WRITE (D, 11, 2);
     DI.OPEN (E, DI.IN_FILE, "fichtmp1_d.tmp");
     DI.READ (E, N, 2);
     IF N /= 11 THEN FAILED ("DEUX FICHIERS INTERNES"); END IF;
     BEGIN
          DI.WRITE (E, 3);
          FAILED ("MODE_ERROR ATTENDU : WRITE EN IN_FILE");
     EXCEPTION
          WHEN DI.MODE_ERROR => NULL;
     END;
     DI.CLOSE (E);
     DI.DELETE (D);

     SI.CREATE (S, SI.OUT_FILE);
     BEGIN
          IF SI.END_OF_FILE (S) THEN NULL; END IF;
          FAILED ("MODE_ERROR ATTENDU : END_OF_FILE EN OUT_FILE");
     EXCEPTION
          WHEN SI.MODE_ERROR => NULL;
     END;
     SI.CLOSE (S);
     RESULT;
END FICHTMP1;
```

## txtdef1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE TXTDEF1 IS
     -- LOT 71 (AI-00048) : RESET NE CHANGE PAS LE MODE DU FICHIER DE SORTIE OU
     -- D'ENTREE PAR DEFAUT (MODE_ERROR) ; RESET SANS CHANGER DE MODE PERMIS.
     F : FILE_TYPE;
     S : STRING (1 .. 10);
     L : NATURAL;
BEGIN
     TEST ("TXTDEF1", "RESET D'UN FICHIER PAR DEFAUT");
     CREATE (F, OUT_FILE);
     SET_OUTPUT (F);
     BEGIN
          RESET (F, IN_FILE);
          SET_OUTPUT (STANDARD_OUTPUT);
          FAILED ("MODE_ERROR ATTENDU (SORTIE PAR DEFAUT)");
     EXCEPTION
          WHEN MODE_ERROR => NULL;
     END;
     RESET (F, OUT_FILE);
     PUT_LINE (F, "ABC");
     SET_OUTPUT (STANDARD_OUTPUT);
     RESET (F, IN_FILE);
     SET_INPUT (F);
     BEGIN
          RESET (F, OUT_FILE);
          FAILED ("MODE_ERROR ATTENDU (ENTREE PAR DEFAUT)");
     EXCEPTION
          WHEN MODE_ERROR => NULL;
     END;
     GET_LINE (S, L);
     IF S (1 .. L) /= "ABC" THEN FAILED ("LIGNE RELUE"); END IF;
     SET_INPUT (STANDARD_INPUT);
     CLOSE (F);
     RESULT;
END TXTDEF1;
```

