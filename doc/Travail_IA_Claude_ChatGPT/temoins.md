# Témoins de non-régression (expanseur)

Chaque témoin s'auto-vérifie avec REPORT. Tous passent au lot 31 (avec T1m et avec T2), sauf agg2 et agg3 (bogue connu : glissement d'un agrégat nommé vers un composant contraint).
Recréer chaque fichier sous son nom (l'unité doit porter le nom du fichier). Presque tous sont dans `tests_TLALOC/` du dépôt ; n'y manquent que agg2, agg3, sub1, arrfi1 (lot 20), fltatt1 et fltatt2 (lot 21), convnc1 (lot 22), convc1 (lot 23), eqvar1 (lot 24), defvar1 et defvar2 (lot 25), defarr1 (lot 26), tabdyn1 et tabdyn2 (lot 27), tabdyn3 (lot 28), concat1 (lot 29), bornes1 (lot 30), recdyn1, recdyn2, recdyn3 (lot 31).
Lancement groupé : `tous_temoins.sh` (voir `passation.md`, section 3), avec `EXTRA="…"` pour en ajouter.

- reel1 et reel2 (lot 7) : littéraux réels basés et soulignés, dans le source et par `FLOAT_IO.GET` depuis une chaîne.
- vsub1 (lot 8) : `V_SUB` à opérandes égaux. Le défaut dépend du contenu résiduel de la pile : ce témoin le révélait avec le T2 du lot 7, mais une variante (constantes ajoutées) ne le révélait plus. Ne pas le « simplifier ».
- cdif1 (lot 9) : constante différée de type privé entier.
- priv1 (lot 10) : type privé dérivé hors de son paquetage (`TYPE D IS NEW P.T`), objets chargés et affectés.
- der1, der4 (lot 11) : appels de sous-programmes dérivés (fonction, record, `in out`, défaut, opérateurs, double dérivation) ; der4 vérifie aussi le `"/="` dérivé (lot 12).
- neq1, neq2 (lot 12) : `"/="` implicite d'un `"="` utilisateur, direct, dérivé, renommé, en forme d'appel `P."/="`.
- privpar1 (lot 14) : composant de type privé scalaire passé en paramètre `in` ; l'appelant passait l'adresse au lieu de la valeur.
- prmin1 (lot 13) : contrôle des paramètres `in` contre le premier sous-type d'un type à intervalle propre (`TYPE INT IS RANGE 1 .. 100`).
- hom1, hom2 : dérivé caché par un homographe explicite (déclaration, défaut de composant). Ils passaient déjà ; ce sont des témoins de non-régression.
- hom3 (lot 14) : opérateur déclaré par renommage d'une fonction (`FUNCTION "+" (…) RETURN QT RENAMES G`).
- hom4, gen1 (lot 15) : instances de fonctions génériques, avec et sans paramètre ; hom4 cache en plus un dérivé.
- aggfrm1 (lot 16) : agrégat `(ARR'RANGE => 10)` affecté à un formel `in out` tableau non contraint (famille c64109).
- strsub1 (lot 16) : `SUBTYPE STR IS STRING;` puis objets `STR (5 .. 9)` (famille c36205).
- accsub1 (lot 16) : allocateur dont le désigné est un sous-type d'accès contraint (`NEW CA_UR'(…)`, c48009c/g).
- allarr1 (lot 16) : `P.ALL := C`, tranche, littéral, sur un tableau contraint désigné (c41303b/j).
- derfst2 (lot 16) : `'FIRST` / `'LAST` de types dérivés tableau (1 et 2 dimensions) et entier à contrainte dynamique.
- copie1 (lot 17) : scalaires et accès `out` / `in out` par copie : actuel intact si l'appelé lève, contrôles à l'entrée (formel) et au retour (actuel), composants, propagation d'un `out`, privé, accès.
- copie2 (lot 17) : composants de composants en actuels `out` / `in out` (forme de c41301a).
- eqtrou1 (lot 17) : égalité de records à trous d'alignement ; `SALIR` remplit d'abord la pile de -1 pour rendre le défaut déterministe. Ne pas retirer `SALIR`.
- derenum1 (lot 18) : énumération dérivée contrainte (élaboration, `'FIRST`, `'IMAGE`, `'SUCC`, appartenance, contrôles) et `'BASE'FIRST` ; dérivé non contraint et sous-type ordinaire en non-régression.
- long1 (lot 19) : `LONG_INTEGER'VALUE`, produit et `'IMAGE` au-delà de 2**32 (`INTEGER_IMAGE` tronquait à 32 bits).
- expo1 (lot 19) : exposant de type `INTEGER` (variable, constante), type dérivé, flottant à exposant négatif, `CONSTRAINT_ERROR` sur exposant entier négatif, opérations fixe / `INTEGER`.
- arrfi1 (lot 20) : conversion réel → entier arrondie au plus proche (vers `INTEGER`, un type entier utilisateur, `LONG_INTEGER`) ; aller-retour fichier de `FLOAT_IO.PUT`, dont l'extraction des chiffres dépendait de la troncature.
- fltatt1 (lot 21) : attributs du modèle flottant (LRM 3.5.7, 3.5.8) de types non formels (`DIGITS 5`, `DIGITS 15`, sous-type `DIGITS 3`, `FLOAT`, `LONG_FLOAT`, `DIGITS 5 RANGE ±1.0E300` à base `LONG_FLOAT`), contre leurs littéraux exacts, `'BASE` compris, `MACHINE_*` en non-régression ; pliage statique par le frontal (nombres nommés, bornes de types entiers, `DIGITS F5'MANTISSA / 4`).
- fltatt2 (lot 21) : les mêmes attributs pour un formel `DIGITS <>` d'une procédure générique instanciée six fois (lecture de l'info de l'actuel par `T__u`).
- convnc1 (lot 22) : conversion vers un type tableau non contraint. Bornes hors du sous-type d'indice (1 et 2 dimensions), dimension nulle sautée, opérande nul, contraintes de composants statiques et dynamiques, indice énuméré dérivé, bornes conservées ; opérandes appel de fonction, paramètre formel, type dérivé.
- convc1 (lot 23) : conversion vers un sous-type tableau contraint. Glissement (statique, dynamique, base anonyme), longueurs différentes (1 et 2 dimensions), nul contre non nul, deux nuls admis, composants, appel de fonction, affectation, actuel `in out` qui modifie l'objet converti.

- eqvar1 (lot 24) : égalité de records à variantes (LRM 4.5.2), dynamiques (composant `STRING (1 .. D)`, variante en intervalle, variante imbriquée, `others => null`, discriminant dynamique) et statiques (choix en intervalle, champ tableau contraint).
- defvar1 (lot 25) : valeurs par défaut des composants de la variante choisie (simple, intervalle, imbriquée, `others`, discriminants dynamiques, composant tableau).
- defvar2 (lot 25) : valeurs implicites des composants records (deux niveaux, contrainte par un discriminant englobant, discriminants par défaut) et des objets alloués (`new R`, `new R (N)`, record dynamique).
- defarr1 (lot 26) : valeurs implicites des composants de tableaux : records à défauts, à discriminants par défaut (variante), sous-type contraint dynamique, tableau de tableaux, deux dimensions, bornes dynamiques, composant tableau d'un record, `new A`, accès nuls.
- tabdyn1 (lot 27) : tableaux de records dynamiques : composants contraints (statique, dynamique) et mutables, indexation, sélection, `A (I) := R`, `R := A (I)`, contrôle de discriminant, `new TC`.
- tabdyn2 (lot 27) : moment des contrôles : composant contraint au type tableau, composant non contraint à l'objet ; composant mutable réaffecté avec une autre longueur.
- tabdyn3 (lot 28) : égalité de tableaux de records dynamiques (contraints, mutables à queue différente), agrégats nommés, positionnels, `others`, glissement, contrôles de longueur et de discriminant.
- concat1 (lot 29) : concaténations hors ligne (bornes du résultat, caractère et chaîne, chaînes vides, chaîne de `&`, récursion, boucle) ; `ENUMERATION_IO` instancié avec un sous-type (`GET` d'une image hors du sous-type : `DATA_ERROR`).
- bornes1 (lot 30) : objet tableau contraint initialisé ou affecté (LRM 3.2.1, 5.2.1) : bornes de l'objet (littéral, borne dynamique, constante, sous-type nommé, objet, tranche, appel avec glissement), CONSTRAINT_ERROR sur longueurs différentes (initialisation et affectation : littéral, objet, tranche, appel, formel), deux dimensions, tableaux vides de dimensions différentes ; variable non contrainte initialisée par un littéral (copie propre, deux appels).
- recdyn1 (lot 31) : composant record dynamique contraint par un discriminant englobant et par une contrainte fixe : disposition, sélection, paramètre, copie, égalité, agrégat, `R.B := X` contrôlé, imbrication à deux niveaux, allocateur, contrôle de gamme du discriminant du composant.
- recdyn2 (lot 31) : défaut d'un composant record dynamique, composant dans une variante, `TYPE N IS NEW R (3)` (record statique) et `TYPE NC IS NEW CONS (4)` (record dynamique), résultat de fonction, contrôle de la contrainte fixe à l'élaboration du type englobant (évaluation unique).
- recdyn3 (lot 31) : tableau d'englobants, composant passé en `in out`, `'CONSTRAINED`, égalité de composants, affectation d'un élément.

## acc1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACC1 IS
     TYPE REC (D : INTEGER := 1) IS RECORD V : INTEGER := 7; END RECORD;
     TYPE ACC IS ACCESS REC;
     SUBTYPE ACC3 IS ACC (3);
     X : ACC (3);
     Y : ACC3 := NEW REC'(3, 9);
     Z : ACC;
     FUNCTION F (P : ACC3) RETURN INTEGER IS BEGIN RETURN P.V; END F;
     FUNCTION G (B : BOOLEAN) RETURN ACC3 IS
     BEGIN
          IF B THEN RETURN NEW REC'(3, 1); ELSE RETURN NEW REC'(4, 1); END IF;
     END G;
BEGIN
     TEST ("ACC1", "SOUS-TYPES D'ACCES CONTRAINTS");
     IF X /= NULL THEN FAILED ("X NON NUL"); END IF;
     IF Y.D /= 3 OR Y.V /= 9 THEN FAILED ("Y"); END IF;
     X := NEW REC (3);
     IF X.D /= 3 THEN FAILED ("X"); END IF;
     IF F (Y) /= 9 THEN FAILED ("F"); END IF;
     Z := NEW REC'(4, 2);
     BEGIN X := Z; FAILED ("AFFECTATION NON CONTROLEE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN IF F (Z) = 2 THEN FAILED ("PARAMETRE NON CONTROLE 1"); END IF; FAILED ("PARAMETRE NON CONTROLE");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN X := ACC3 (Z); FAILED ("CONVERSION NON CONTROLEE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN X := G (FALSE); FAILED ("RETOUR NON CONTROLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN
          DECLARE W : ACC3 := Z; BEGIN FAILED ("INIT NON CONTROLEE"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     X := NULL; Z := NULL; X := Z;
     X := G (TRUE);
     IF X.D /= 3 THEN FAILED ("G"); END IF;
     RESULT;
END ACC1;
```

## acc3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACC3 IS
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 10;
     TYPE AI IS ACCESS PETIT;
     TYPE R IS RECORD A, B : INTEGER; END RECORD;
     TYPE AR IS ACCESS R;
     TYPE AAR IS ACCESS AR;
     TYPE T IS ARRAY (1 .. 3) OF INTEGER;
     TYPE ATAB IS ACCESS T;
     X : AI := NEW PETIT'(IDENT_INT (7));
     V : R := (1, 2);
     Y : AR := NEW R'(V);
     Z : AAR := NEW AR'(NEW R'(3, 4));
     W : T := (5, 6, 7);
     U : ATAB := NEW T'(W);
BEGIN
     TEST ("ACC3", "ALLOCATEURS QUALIFIES NON AGREGATS");
     IF X.ALL /= 7 THEN FAILED ("X"); END IF;
     IF Y.B /= 2 THEN FAILED ("Y"); END IF;
     Y := Z.ALL;
     IF Y.A /= 3 THEN FAILED ("Z"); END IF;
     IF U (3) /= 7 THEN FAILED ("U"); END IF;
     BEGIN X := NEW PETIT'(IDENT_INT (11)); FAILED ("PAS DE CONTROLE");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     RESULT;
END ACC3;
```

## acct1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACCT1 IS
     TYPE AS IS ACCESS STRING;
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE AA IS ACCESS ARR;
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE AM IS ACCESS M;
     X : AS := NEW STRING'("BONJOUR");
     Y : AS;
     A : AA := NEW ARR (IDENT_INT (3) .. IDENT_INT (7));
     B : AA;
     P : AM := NEW M (1 .. 2, IDENT_INT (5) .. 7);
     S : STRING (1 .. 4) := "ABCD";
     N : INTEGER := 0;
     FUNCTION F (K : INTEGER) RETURN STRING IS
     BEGIN
          RETURN (1 .. K => 'Z');
     END F;
BEGIN
     TEST ("ACCT1", "ACCES A TABLEAU NON CONTRAINT : ALLOCATEURS, LECTURES");
     IF X'FIRST /= 1 OR X'LAST /= 7 OR X'LENGTH /= 7 THEN FAILED ("X BORNES"); END IF;
     IF X (4) /= 'J' OR X.ALL (7) /= 'R' THEN FAILED ("X (I)"); END IF;
     IF X (2 .. 3) /= "ON" THEN FAILED ("X (L .. H)"); END IF;
     X (1) := 'b';
     IF X (1) /= 'b' THEN FAILED ("X (1) :="); END IF;
     IF A'FIRST /= 3 OR A'LAST /= 7 OR A.ALL'LENGTH /= 5 THEN FAILED ("A BORNES"); END IF;
     FOR I IN A'RANGE LOOP A (I) := I * 10; END LOOP;
     FOR I IN A.ALL'RANGE LOOP N := N + A (I); END LOOP;
     IF N /= 250 THEN FAILED ("A SOMME"); END IF;
     IF P'FIRST (2) /= 5 OR P'LAST (2) /= 7 OR P'LAST /= 2 OR P'LENGTH (2) /= 3 THEN FAILED ("P BORNES"); END IF;
     FOR I IN 1 .. 2 LOOP FOR J IN 5 .. 7 LOOP P (I, J) := 10 * I + J; END LOOP; END LOOP;
     IF P (2, 6) /= 26 OR P (1, 7) /= 17 THEN FAILED ("P (I, J)"); END IF;
     Y := NEW STRING'(S);
     IF Y'LAST /= 4 OR Y (3) /= 'C' THEN FAILED ("Y COPIE OBJET"); END IF;
     Y := NEW STRING'(S (2 .. 3));
     IF Y'FIRST /= 2 OR Y (3) /= 'C' THEN FAILED ("Y COPIE TRANCHE"); END IF;
     Y := NEW STRING'(F (IDENT_INT (3)));
     IF Y'LENGTH /= 3 OR Y (2) /= 'Z' THEN FAILED ("Y COPIE APPEL"); END IF;
     Y := NEW STRING'(S & "EF");
     IF Y'LENGTH /= 6 OR Y (6) /= 'F' THEN FAILED ("Y CONCATENATION"); END IF;
     B := NEW ARR'(1, 2, 3);
     IF B'LAST - B'FIRST /= 2 OR B (B'LAST) /= 3 THEN FAILED ("B AGREGAT"); END IF;
     B := NEW ARR'(5 .. 6 => 9);
     IF B'FIRST /= 5 OR B (6) /= 9 THEN FAILED ("B AGREGAT NOMME"); END IF;
     BEGIN IF X (IDENT_INT (8)) = 'A' THEN NULL; END IF; FAILED ("INDICE NON CONTROLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     Y := NULL;
     BEGIN N := Y'LENGTH; FAILED ("NULL NON CONTROLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     RESULT;
END ACCT1;
```

## acct2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACCT2 IS
     TYPE AS IS ACCESS STRING;
     X : AS := NEW STRING'("BONJOUR");
     Y : AS := NEW STRING'("BON");
     Z : AS;
     PROCEDURE P (S : STRING; L : INTEGER) IS
     BEGIN
          IF S'LENGTH /= L THEN FAILED ("PARAMETRE S'LENGTH"); END IF;
     END P;
     PROCEDURE Q (S : IN OUT STRING) IS
     BEGIN
          S (S'FIRST) := 'b';
     END Q;
BEGIN
     TEST ("ACCT2", "ACCES A TABLEAU NON CONTRAINT : X.ALL OBJET ENTIER");
     IF "-> " & X.ALL /= "-> BONJOUR" THEN FAILED ("CONCATENATION"); END IF;
     IF X.ALL (1 .. 3) /= Y.ALL THEN FAILED ("EGALITE TRANCHE"); END IF;
     IF X.ALL = Y.ALL THEN FAILED ("EGALITE"); END IF;
     P (X.ALL, 7);
     P (Y.ALL, 3);
     Q (X.ALL);
     IF X (1) /= 'b' THEN FAILED ("IN OUT"); END IF;
     X.ALL := "ABCDEFG";
     IF X (7) /= 'G' THEN FAILED ("AFFECTATION"); END IF;
     X.ALL (1 .. 3) := Y.ALL;
     IF X.ALL /= "BONDEFG" THEN FAILED ("AFFECTATION TRANCHE"); END IF;
     BEGIN X.ALL := "ABC"; FAILED ("LONGUEUR NON CONTROLEE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     Z := NEW STRING'(X.ALL & Y.ALL);
     IF Z'LENGTH /= 10 OR Z (10) /= 'N' THEN FAILED ("COPIE"); END IF;
     RESULT;
END ACCT2;
```

## acct3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACCT3 IS
     TYPE AS IS ACCESS STRING;
     SUBTYPE AS5 IS AS (1 .. 5);
     X : AS5 := NEW STRING'("ABCDE");
     Y : AS := NEW STRING'("ABC");
     Z : AS (2 .. 3) := NEW STRING (2 .. 3);
     FUNCTION F (S : AS5) RETURN CHARACTER IS BEGIN RETURN S (5); END F;
BEGIN
     TEST ("ACCT3", "SOUS-TYPE D'ACCES CONTRAINT A DESIGNE TABLEAU");
     IF F (X) /= 'E' THEN FAILED ("F"); END IF;
     BEGIN X := Y; FAILED ("AFFECTATION NON CONTROLEE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN IF F (Y) = 'C' THEN NULL; END IF; FAILED ("PARAMETRE NON CONTROLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN X := NEW STRING'("ABCDEF"); FAILED ("ALLOCATEUR NON CONTROLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN Z := NEW STRING (1 .. 2); FAILED ("BORNES NON CONTROLEES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     Y := NEW STRING'("VWXYZ");
     X := AS5 (Y);
     X := NULL; Y := NULL; X := Y;
     Z (3) := 'Q';
     IF Z.ALL (3) /= 'Q' THEN FAILED ("Z"); END IF;
     RESULT;
END ACCT3;
```

## agg2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGG2 IS
     TYPE SUBINT IS RANGE 1 .. 10;
     TYPE OTHER_ARRAY IS ARRAY(SUBINT RANGE <>) OF INTEGER;
     TYPE REC (D : SUBINT := 4) IS RECORD
          ARR_VAR : OTHER_ARRAY(2..D);
     END RECORD;
     B : REC;
BEGIN
     TEST ("AGG2", "AFFECTATION D'AGREGAT A UN OBJET MUTABLE");
     BEGIN
          B := (D => 4, ARR_VAR => (1 => 1, 2 => 2, 3 => 3));
          FAILED ("PAS D'EXCEPTION 1");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     B := (D => 3, ARR_VAR => (5, 6));
     IF B.D /= 3 OR B.ARR_VAR (3) /= 6 THEN FAILED ("B"); END IF;
     B := (D => 5, ARR_VAR => (2 .. 5 => 9));
     IF B.ARR_VAR'LAST /= 5 OR B.ARR_VAR (4) /= 9 THEN FAILED ("B2"); END IF;
     RESULT;
END AGG2;
```

## agg3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGG3 IS
     TYPE SUBINT IS RANGE 1 .. 10;
     TYPE OTHER_ARRAY IS ARRAY(SUBINT RANGE <>) OF INTEGER;
     SUBTYPE OA IS OTHER_ARRAY(2..4);
     TYPE ARR IS ARRAY(1..1) OF OA;
     TYPE R IS RECORD C : OA; END RECORD;
     A : ARR; X : R; Y : OA;
BEGIN
     TEST ("AGG3", "BORNES D'AGREGAT NOMME");
     BEGIN A := (1 => (1 => 1, 2 => 2, 3 => 3)); FAILED ("1"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN X := (C => (1 => 1, 2 => 2, 3 => 3)); FAILED ("2"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN Y := (1 => 1, 2 => 2, 3 => 3); COMMENT ("3 GLISSEMENT OK"); EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("3"); END;
     RESULT;
END AGG3;
```

## dflt1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DFLT1 IS
     TYPE R (P : POSITIVE) IS RECORD NULL; END RECORD;
BEGIN
     TEST ("DFLT1", "CONTROLES DES DEFAUTS");
     DECLARE
          SUBTYPE SMALL IS INTEGER RANGE -5 .. 5;
          TYPE REC IS RECORD B : SMALL := IDENT_INT(-10); END RECORD;
     BEGIN
          DECLARE X : REC; BEGIN FAILED ("PAS D'EXCEPTION (B)"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          TYPE REC2 (D : INTEGER := IDENT_INT (-1)) IS RECORD A : R (P => D); END RECORD;
     BEGIN
          DECLARE R2 : REC2; BEGIN FAILED ("PAS D'EXCEPTION R2"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          TYPE REC3 (D : INTEGER := 4) IS RECORD A : R (P => D); END RECORD;
          R3 : REC3;
     BEGIN
          IF R3.A.P /= 4 THEN FAILED ("R3.A.P FAUX"); END IF;
     END;
     RESULT;
END DFLT1;
```

## discr1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR1 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT) IS
          RECORD
               B : INTEGER;
               A : STRING (1 .. N);
               C : CHARACTER;
          END RECORD;
     X : REC (3);
     Y : REC (IDENT_INT (5));
BEGIN
     TEST ("DISCR1", "COMPOSANT DEPENDANT D'UN DISCRIMINANT");
     X.B := 7;
     X.C := 'K';
     X.A (1) := 'A';
     X.A (2) := 'B';
     X.A (3) := 'C';
     IF X.N /= 3 OR X.B /= 7 OR X.C /= 'K' THEN
          FAILED ("X : CHAMPS STATIQUES");
     END IF;
     IF X.A (1) /= 'A' OR X.A (2) /= 'B' OR X.A (3) /= 'C' THEN
          FAILED ("X : COMPOSANT DYNAMIQUE");
     END IF;
     FOR I IN 1 .. 5 LOOP
          Y.A (I) := 'Z';
     END LOOP;
     Y.A (2) := 'Q';
     IF Y.N /= 5 OR Y.A (2) /= 'Q' OR Y.A (5) /= 'Z' THEN
          FAILED ("Y");
     END IF;
     BEGIN
          Y.A (IDENT_INT (6)) := 'X';
          FAILED ("CONSTRAINT_ERROR NON LEVEE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END DISCR1;
```

## discr2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR2 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT) IS
          RECORD
               A : STRING (1 .. N);
               C : CHARACTER;
          END RECORD;
     X : REC (3);
     Y : REC (IDENT_INT (4));
     K : INTEGER := 0;
     FUNCTION LONG (S : STRING) RETURN INTEGER IS
     BEGIN
          RETURN S'LENGTH;
     END LONG;
BEGIN
     TEST ("DISCR2", "ACCES AU COMPOSANT DYNAMIQUE ENTIER");
     IF X.A'FIRST /= 1 OR X.A'LAST /= 3 OR X.A'LENGTH /= 3 THEN
          FAILED ("ATTRIBUTS DE X.A");
     END IF;
     IF Y.A'LAST /= 4 OR Y.A'LENGTH /= IDENT_INT (4) THEN
          FAILED ("ATTRIBUTS DE Y.A");
     END IF;
     FOR I IN Y.A'RANGE LOOP
          Y.A (I) := 'P';
          K := K + 1;
     END LOOP;
     IF K /= 4 THEN
          FAILED ("BOUCLE SUR Y.A'RANGE");
     END IF;
     X.A := "ABC";
     X.C := 'Z';
     IF X.A /= "ABC" OR X.C /= 'Z' THEN
          FAILED ("AFFECTATION / EGALITE DE X.A");
     END IF;
     IF X.A (2 .. 3) /= "BC" THEN
          FAILED ("TRANCHE DE X.A");
     END IF;
     IF LONG (Y.A) /= 4 THEN
          FAILED ("PARAMETRE Y.A");
     END IF;
     RESULT;
END DISCR2;
```

## discr3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR3 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT) IS
          RECORD
               B : INTEGER;
               A : STRING (1 .. N);
               C : CHARACTER;
          END RECORD;
     X : REC (3) := (3, 7, "ABC", 'K');
     Y : REC (IDENT_INT (4)) := (N => 4, B => 1, A => (OTHERS => 'Z'), C => 'L');
     K : CONSTANT REC := (2, 5, "PQ", 'M');
     Z : REC (3) := X;
BEGIN
     TEST ("DISCR3", "OBJETS DYNAMIQUES INITIALISES");
     IF X.N /= 3 OR X.B /= 7 OR X.A /= "ABC" OR X.C /= 'K' THEN
          FAILED ("X");
     END IF;
     IF Y.N /= 4 OR Y.B /= 1 OR Y.A /= "ZZZZ" OR Y.C /= 'L' THEN
          FAILED ("Y");
     END IF;
     IF K.N /= 2 OR K.B /= 5 OR K.A /= "PQ" OR K.C /= 'M' OR K.A'LAST /= 2 THEN
          FAILED ("K");
     END IF;
     IF Z.A /= "ABC" OR Z.C /= 'K' THEN
          FAILED ("Z");
     END IF;
     RESULT;
END DISCR3;
```

## discr4.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR4 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT) IS
          RECORD
               B : INTEGER;
               A : STRING (1 .. N);
               C : CHARACTER;
          END RECORD;
     TYPE A_REC IS ACCESS REC;
     X : REC (3) := (3, 7, "ABC", 'K');
     Y : REC (IDENT_INT (3));
     P : A_REC;
     Q : A_REC;
BEGIN
     TEST ("DISCR4", "AFFECTATION, EGALITE, ALLOCATEURS");
     Y := X;
     IF Y /= X OR Y.A /= "ABC" OR Y.C /= 'K' THEN
          FAILED ("Y := X");
     END IF;
     Y := (3, 8, "XYZ", 'M');
     IF Y = X OR Y.A /= "XYZ" OR Y.B /= 8 THEN
          FAILED ("Y := AGREGAT");
     END IF;
     Y.A (2) := 'B';
     IF Y = (3, 8, "XBZ", 'M') THEN
          NULL;
     ELSE
          FAILED ("EGALITE AVEC AGREGAT");
     END IF;
     P := NEW REC (IDENT_INT (4));
     P.A := "PQRS";
     P.B := 1;
     IF P.N /= 4 OR P.A /= "PQRS" OR P.A'LAST /= 4 THEN
          FAILED ("NEW REC (4)");
     END IF;
     Q := NEW REC'(2, 9, "UV", 'W');
     IF Q.N /= 2 OR Q.A /= "UV" OR Q.C /= 'W' THEN
          FAILED ("NEW REC'(AGREGAT)");
     END IF;
     Q.ALL := (2, 3, "AB", 'C');
     IF Q.A /= "AB" OR Q.B /= 3 THEN
          FAILED ("Q.ALL := AGREGAT");
     END IF;
     RESULT;
END DISCR4;
```

## discr5.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR5 IS
     TYPE REC (N : INTEGER) IS
          RECORD
               B : INTEGER;
               A : STRING (1 .. N);
          END RECORD;
     X : REC (IDENT_INT (3)) := (3, 1, "ABC");
     Y : REC (IDENT_INT (2)) := (2, 2, "PQ");
BEGIN
     TEST ("DISCR5", "CONTROLE DES DISCRIMINANTS");
     BEGIN
          X := Y;
          FAILED ("X := Y : CONSTRAINT_ERROR NON LEVEE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          X := (IDENT_INT (2), 5, "ZZ");
          FAILED ("X := AGREGAT : CONSTRAINT_ERROR NON LEVEE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF X.A /= "ABC" OR X.B /= 1 THEN
          FAILED ("X MODIFIE MALGRE LE CONTROLE");
     END IF;
     RESULT;
END DISCR5;
```

## discr6.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR6 IS
     TYPE REC (N : INTEGER) IS
          RECORD
               B : INTEGER;
               A : STRING (1 .. N);
          END RECORD;
BEGIN
     TEST ("DISCR6", "DISCRIMINANT D'AGREGAT PAR APPEL");
     COMMENT ("ETAPE 1");
     DECLARE
          X : REC (IDENT_INT (3)) := (IDENT_INT (3), 1, "ABC");
     BEGIN
          COMMENT ("ETAPE 2");
          IF X.A /= "ABC" THEN FAILED ("X"); END IF;
     END;
     RESULT;
END DISCR6;
```

## discr7.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR7 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT := 2) IS
          RECORD
               B : INTEGER := 5;
               A : STRING (1 .. N);
          END RECORD;
     X : REC;
     Y : REC (4) := (4, 1, "WXYZ");
     Z : REC := (3, 2, "ABC");
     PROCEDURE P (R : IN OUT REC) IS
     BEGIN
          R := (1, 9, "Q");
     END P;
BEGIN
     TEST ("DISCR7", "OBJETS NON CONTRAINTS (TAILLE MAX)");
     IF X.N /= 2 OR X.B /= 5 OR X.A'LENGTH /= 2 OR X'CONSTRAINED THEN
          FAILED ("X PAR DEFAUT");
     END IF;
     X := Y;
     IF X.N /= 4 OR X.A /= "WXYZ" OR X.B /= 1 THEN
          FAILED ("X := Y");
     END IF;
     X := (6, 3, "ABCDEF");
     IF X.N /= 6 OR X.A /= "ABCDEF" OR X.A'LAST /= 6 OR X.B /= 3 THEN
          FAILED ("X := AGREGAT (6)");
     END IF;
     IF Z.N /= 3 OR Z.A /= "ABC" THEN
          FAILED ("Z INITIALISE");
     END IF;
     P (Z);
     IF Z.N /= 1 OR Z.A /= "Q" OR Z.B /= 9 THEN
          FAILED ("P (Z) MUTABLE");
     END IF;
     BEGIN
          P (Y);
          FAILED ("P (Y) : CONSTRAINT_ERROR NON LEVEE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          TYPE GROS (L : NATURAL := 0) IS
               RECORD
                    S : STRING (1 .. L);
               END RECORD;
     BEGIN
          DECLARE
               G : GROS;
          BEGIN
               FAILED ("STORAGE_ERROR NON LEVEE");
          END;
     EXCEPTION
          WHEN STORAGE_ERROR => NULL;
     END;
     RESULT;
END DISCR7;
```

## discr8.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR8 IS
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE REC (N : INT := 2) IS
          RECORD
               B : INTEGER := 5;
               A : STRING (1 .. N);
          END RECORD;
     X : REC;
     Y : REC (3);
     CX, CY : BOOLEAN;
     FUNCTION CONTRAINT_IN (R : REC) RETURN BOOLEAN IS
     BEGIN
          RETURN R'CONSTRAINED;               -- FORMEL IN : TOUJOURS TRUE (LRM 3.7.4)
     END CONTRAINT_IN;
     PROCEDURE CONTRAINT_IO (R : IN OUT REC; C : OUT BOOLEAN) IS
     BEGIN
          C := R'CONSTRAINED;                 -- FORMEL IN OUT : CELUI DE L'ACTUEL
     END CONTRAINT_IO;
     FUNCTION F (L : INT) RETURN REC IS
          V : REC (L);
     BEGIN
          FOR I IN 1 .. L LOOP
               V.A (I) := CHARACTER'VAL (CHARACTER'POS ('A') + I - 1);
          END LOOP;
          V.B := L;
          RETURN V;
     END F;
BEGIN
     TEST ("DISCR8", "'CONSTRAINED DE FORMEL, RESULTAT DE FONCTION");
     CONTRAINT_IO (X, CX);
     CONTRAINT_IO (Y, CY);
     IF CX OR NOT CY OR NOT CONTRAINT_IN (X) THEN
          FAILED ("'CONSTRAINED DU FORMEL");
     END IF;
     X := F (IDENT_INT (4));
     IF X.N /= 4 OR X.A /= "ABCD" OR X.B /= 4 THEN
          FAILED ("X := F (4)");
     END IF;
     IF F (2) /= (2, 2, "AB") THEN
          FAILED ("F (2) = AGREGAT");
     END IF;
     RESULT;
END DISCR8;
```

## discr9.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DISCR9 IS
     SUBTYPE INT IS INTEGER RANGE 0..10;
     TYPE REC (N : INT := 0) IS RECORD A : STRING (1..N); END RECORD;
     SUBTYPE SREC IS REC(N=>3);
     TYPE S (K : INTEGER) IS RECORD V : INTEGER; END RECORD;
     SUBTYPE S5 IS S (5);
     TYPE TAB IS ARRAY (1 .. 2) OF S5;
     T : TAB := (OTHERS => (5, 7));
     NB : INTEGER := 0;
     PROCEDURE P1 (R : IN SREC) IS BEGIN NB := NB + R.N; END P1;
     PROCEDURE P2 (R : IN OUT SREC) IS BEGIN NB := NB + 1; END P2;
     PROCEDURE P3 (R : OUT SREC) IS BEGIN NB := NB + 1; END P3;
     PROCEDURE Q (X : IN S5) IS BEGIN NB := NB + X.V; END Q;
     PROCEDURE PASSE (R : IN REC) IS BEGIN P1 (R); END PASSE;
BEGIN
     TEST ("DISCR9", "CONTROLE DES DISCRIMINANTS DES PARAMETRES");
     BEGIN P1 ((2,"AA")); FAILED ("A"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P1 ((IDENT_INT(2), "AA")); FAILED ("B"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     DECLARE R : REC := (IDENT_INT(2), "AA");
     BEGIN P1 (R); FAILED ("C"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     DECLARE R : REC := (IDENT_INT(2), "AA");
     BEGIN P2 (R); FAILED ("D"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     DECLARE R : REC;
     BEGIN P3 (R); FAILED ("E"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PASSE ((1, "X")); FAILED ("F"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     NB := 0;
     DECLARE R : REC := (3, "ABC"); R3 : SREC;
     BEGIN P1 (R); P2 (R); P3 (R); P1 ((3, "XYZ")); P2 (R3); PASSE (R);
          Q (T (1)); Q ((5, 10)); Q (T (IDENT_INT (2)));
     EXCEPTION WHEN OTHERS => FAILED ("EXCEPTION INATTENDUE");
     END;
     IF NB /= 3 + 1 + 1 + 3 + 1 + 3 + 7 + 10 + 7 THEN FAILED ("NB =" & INTEGER'IMAGE (NB)); END IF;
     RESULT;
END DISCR9;
```

## elab1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ELAB1 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE R (D : SM := 1) IS RECORD V : INTEGER := 0; END RECORD;
     TYPE AR IS ACCESS R;
     NB : INTEGER := 0;
     FUNCTION F (X : INTEGER) RETURN INTEGER IS
     BEGIN
          NB := NB + 1;
          RETURN X;
     END F;
BEGIN
     TEST ("ELAB1", "CONTRAINTES ELABOREES UNE FOIS, CONTROLEES A L'ELABORATION");
     DECLARE
          SUBTYPE S IS R (F (3));
          SUBTYPE A3 IS AR (F (3));
          TYPE T IS ACCESS R (F (3));
          X, Y : S;
          P : A3 := NEW R (3);
          Q : T := NEW R'(3, 0);
          Z : AR := NEW S;
     BEGIN
          IF NB /= 3 THEN FAILED ("EVALUATIONS A L'ELABORATION :" & INTEGER'IMAGE (NB)); END IF;
          IF X.D /= 3 OR Y.D /= 3 OR Z.D /= 3 THEN FAILED ("VALEURS"); END IF;
          IF NOT (P IN A3) OR NOT (X IN S) THEN FAILED ("APPARTENANCE"); END IF;
          P := NEW R (3);
          IF NB /= 3 THEN FAILED ("REEVALUATION :" & INTEGER'IMAGE (NB)); END IF;
     END;
     BEGIN
          DECLARE
               SUBTYPE S0 IS R (F (0));
          BEGIN
               FAILED ("SOUS-TYPE : PAS D'EXCEPTION");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               TYPE T11 IS ACCESS R (F (11));
          BEGIN
               FAILED ("TYPE D'ACCES : PAS D'EXCEPTION");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               SUBTYPE A11 IS AR (11);
          BEGIN
               FAILED ("SOUS-TYPE D'ACCES : PAS D'EXCEPTION");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END ELAB1;
```

## elab2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ELAB2 IS
     TYPE ARR IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
     NB : INTEGER := 0;
     FUNCTION F (X : INTEGER) RETURN INTEGER IS
     BEGIN
          NB := NB + 1;
          RETURN X;
     END F;
     PROCEDURE P (V : ARR; L : INTEGER) IS
     BEGIN
          IF V'LENGTH /= L OR V (V'LAST) /= L THEN FAILED ("PARAMETRE"); END IF;
     END P;
BEGIN
     TEST ("ELAB2", "COMPOSANTS A BORNES NON STATIQUES ELABOREES AU TYPE");
     DECLARE
          SUBTYPE S IS ARR (1 .. F (3));
          TYPE R IS RECORD
               A : S;
               B : INTEGER := 7;
               C : ARR (1 .. F (2));
               E : CHARACTER := 'E';
          END RECORD;
          X, Y : R;
          Z : R := ((1, 2, 3), 8, (4, 5), 'Z');
     BEGIN
          IF NB /= 2 THEN FAILED ("EVALUATIONS :" & INTEGER'IMAGE (NB)); END IF;
          IF X.A'LAST /= 3 OR X.C'LAST /= 2 OR X.B /= 7 OR X.E /= 'E' THEN FAILED ("X"); END IF;
          X.A := (7, 8, 3);
          X.C := (1, 2);
          Y := X;
          IF Y.A (2) /= 8 OR Y.C (2) /= 2 OR Y /= X THEN FAILED ("Y"); END IF;
          IF Z.A (3) /= 3 OR Z.C (1) /= 4 OR Z.B /= 8 OR Z.E /= 'Z' THEN FAILED ("Z"); END IF;
          P (Z.A, 3);
          P (Y.C, 2);
          IF NB /= 2 THEN FAILED ("REEVALUATION :" & INTEGER'IMAGE (NB)); END IF;
     END;
     RESULT;
END ELAB2;
```

## morc1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE MORC1 IS
     TYPE R (D : INTEGER := 1) IS RECORD V : INTEGER := 0; END RECORD;
     SUBTYPE R3 IS R (3);
     TYPE AR IS ACCESS R;
     SUBTYPE AR3 IS AR (3);
     TYPE AAR IS ACCESS AR;
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE A25 IS ARR (2 .. 5);
     TYPE AS IS ACCESS STRING;
     SUBTYPE AS4 IS AS (1 .. 4);
     TYPE TAR IS ARRAY (1 .. 2) OF AR;
     X : R := (3, 7);
     Y : R := (4, 8);
     P : AR := NEW R'(3, 1);
     Q : AR := NEW R'(5, 2);
     Z : AAR := NEW AR'(NEW R'(3, 4));
     T : TAR := (NEW R'(1, 10), NEW R'(2, 20));
     A : ARR (2 .. 5) := (OTHERS => 0);
     B : ARR (1 .. 4) := (OTHERS => 0);
     S : AS := NEW STRING'("ABCD");
     N : INTEGER := 0;
     FUNCTION F RETURN AR IS BEGIN RETURN Q; END F;
     PROCEDURE PT (V : ARR; F, L : INTEGER) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES DE L'AGREGAT" & INTEGER'IMAGE (V'FIRST)); END IF;
     END PT;
BEGIN
     TEST ("MORC1", "APPARTENANCE NON SCALAIRE, DEREFERENCES, AGREGAT EN PARAMETRE");
     IF NOT (X IN R3) OR Y IN R3 OR NOT (Y IN R) THEN FAILED ("RECORD"); END IF;
     IF NOT (P IN AR3) OR Q IN AR3 OR NOT (NULL IN AR3) THEN FAILED ("ACCES CONTRAINT"); END IF;
     IF NOT (A IN A25) OR B IN A25 THEN FAILED ("TABLEAU"); END IF;
     IF NOT (S IN AS4) OR S NOT IN AS THEN FAILED ("ACCES TABLEAU"); END IF;
     IF Z.ALL.V /= 4 OR Z.ALL.D /= 3 THEN FAILED ("Z.ALL.V"); END IF;
     IF T (2).V /= 20 THEN FAILED ("T (2).V"); END IF;
     IF F.V /= 2 THEN FAILED ("F.V"); END IF;
     PT ((5 .. 6 => 9), 5, 6);
     PT ((1, 2, 3), INTEGER'FIRST, INTEGER'FIRST + 2);
     PT ((3 => 1, 4 => 2), 3, 4);
     RESULT;
END MORC1;
```

## sub1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE SUB1 IS
     TYPE S (K : INTEGER) IS RECORD V : INTEGER; END RECORD;
     SUBTYPE S5 IS S (5);
     X : S5;
BEGIN
     TEST ("SUB1", "OBJET DE SOUS-TYPE CONTRAINT NOMME");
     IF X.K /= 5 THEN FAILED ("K"); END IF;
     RESULT;
END SUB1;
```

## reel1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE REEL1 IS
     A, B, C, D : FLOAT;
BEGIN
     TEST ("REEL1", "LITTERAUX REELS");
     A := 16#F.FF#E+2;
     B := 4095.0;
     C := 1.2E2;
     D := 120.0;
     IF A /= B THEN FAILED ("A /= B"); END IF;
     IF C /= D THEN FAILED ("C /= D"); END IF;
     IF A /= 4095.0 THEN FAILED ("A /= 4095.0"); END IF;
     RESULT;
END REEL1;
```

## reel2.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE REEL2 IS
     PACKAGE FIO IS NEW FLOAT_IO (LONG_FLOAT);
     V : LONG_FLOAT; L : POSITIVE;
     A : LONG_FLOAT := 16#F.FF#E+2;
     PROCEDURE T (S : STRING; X : LONG_FLOAT; N : POSITIVE) IS
     BEGIN
          FIO.GET (S, V, L);
          IF V /= X OR L /= N THEN FAILED ("GET " & S); END IF;
     EXCEPTION WHEN OTHERS => FAILED ("EXCEPTION " & S);
     END T;
     PROCEDURE E (S : STRING) IS
     BEGIN
          FIO.GET (S, V, L);
          FAILED ("PAS DE DATA_ERROR " & S);
     EXCEPTION WHEN DATA_ERROR => NULL;
               WHEN OTHERS => FAILED ("AUTRE EXCEPTION " & S);
     END E;
BEGIN
     TEST ("REEL2", "FLOAT_IO.GET : LITTERAUX BASES ET SOULIGNES");
     IF A /= 4095.0 THEN FAILED ("LITTERAL BASE DU SOURCE"); END IF;
     T ("16#F.FF#E+2", 4095.0, 11);
     T ("16#f.ff#e+2", 4095.0, 11);
     T ("16:A.8:", 10.5, 7);
     T (" +2#1.0#E-1 ", 0.5, 11);
     T ("2#1.1#E1", 3.0, 8);
     T ("8#7.7#", 7.875, 6);
     T ("1_000.5", 1000.5, 7);
     T ("2_5E1", 250.0, 5);
     T ("1.0E1_0", 1.0E10, 7);
     T ("1__0.0", 1.0, 1);
     T ("10#1.5#E1", 15.0, 9);
     T ("3#0.1#", 1.0 / LONG_FLOAT (IDENT_INT (3)), 6);
     T ("-16#0.8#", -0.5, 8);
     E ("17#1.0#"); E ("16#F.F"); E ("2#1.2#"); E ("5.0E400");
     RESULT;
END REEL2;
```

## vsub1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE VSUB1 IS
     TYPE SARR IS ARRAY (1 .. 3) OF FLOAT;
     F1 : SARR := (OTHERS => 1.0);
     B : BOOLEAN;
BEGIN
     TEST ("VSUB1", "ARITHMETIQUE UNIVERSELLE : SOUSTRACTION DE VALEURS EGALES");
     B := F1 /= (1 .. 3 => 6.5) OR TRUE;
     IF NOT B THEN FAILED ("B"); END IF;
     IF F1 /= (1 .. 3 => 1.0) THEN FAILED ("F1"); END IF;
     RESULT;
END VSUB1;
```

## cdif1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CDIF1 IS
     PACKAGE P IS
          TYPE T IS PRIVATE;
          C : CONSTANT T;
          FUNCTION F (X : T) RETURN INTEGER;
     PRIVATE
          TYPE T IS RANGE 1 .. 10;
          C : CONSTANT T := 7;
     END P;
     USE P;
     V : T := C;
     PACKAGE BODY P IS
          FUNCTION F (X : T) RETURN INTEGER IS BEGIN RETURN INTEGER (X); END F;
     END P;
BEGIN
     TEST ("CDIF1", "CONSTANTE DIFFEREE");
     IF F (C) /= 7 OR F (V) /= 7 THEN FAILED ("C"); END IF;
     RESULT;
END CDIF1;
```

## priv1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE PRIV1 IS
     PACKAGE P IS
          TYPE T IS PRIVATE;
          FUNCTION MK (I : INTEGER) RETURN T;
          FUNCTION VAL (X : T) RETURN INTEGER;
     PRIVATE
          TYPE T IS RANGE 0 .. 100;
     END P;
     TYPE D IS NEW P.T;
     X : D := D (P.MK (IDENT_INT (7)));
     Y : D;
     PACKAGE BODY P IS
          FUNCTION MK (I : INTEGER) RETURN T IS BEGIN RETURN T (I); END MK;
          FUNCTION VAL (X : T) RETURN INTEGER IS BEGIN RETURN INTEGER (X); END VAL;
     END P;
BEGIN
     TEST ("PRIV1", "TYPE PRIVE DERIVE HORS DE SON PAQUETAGE : OBJETS");
     Y := X;
     IF P.VAL (P.T (Y)) /= 7 THEN FAILED ("Y := X"); END IF;
     RESULT;
END PRIV1;
```

## privpar1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE PRIVPAR1 IS
     PACKAGE P IS
          TYPE T IS PRIVATE;
          FUNCTION MK (I : INTEGER) RETURN T;
          FUNCTION VAL (X : T) RETURN INTEGER;
     PRIVATE
          TYPE T IS RANGE 0 .. 100;
     END P;
     TYPE R IS RECORD C : P.T := P.MK (3); END RECORD;
     Z : R;
     PACKAGE BODY P IS
          FUNCTION MK (I : INTEGER) RETURN T IS BEGIN RETURN T (I); END MK;
          FUNCTION VAL (X : T) RETURN INTEGER IS BEGIN RETURN INTEGER (X); END VAL;
     END P;
BEGIN
     TEST ("PRIVPAR1", "COMPOSANT DE TYPE PRIVE SCALAIRE PASSE EN PARAMETRE IN");
     IF P.VAL (Z.C) /= 3 THEN FAILED ("ADRESSE PASSEE AU LIEU DE LA VALEUR"); END IF;
     RESULT;
END PRIVPAR1;
```

## der1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DER1 IS
     PACKAGE P IS
          TYPE T IS RANGE 0 .. 100;
          FUNCTION MK (I : INTEGER) RETURN T;
     END P;
     TYPE D IS NEW P.T;
     X : D;
     PACKAGE BODY P IS
          FUNCTION MK (I : INTEGER) RETURN T IS BEGIN RETURN T (I); END MK;
     END P;
BEGIN
     TEST ("DER1", "SOUS-PROGRAMME DERIVE, TYPE PUBLIC, DERIVATION HORS DU PAQUETAGE");
     X := MK (IDENT_INT (7));
     IF X /= 7 THEN FAILED ("MK"); END IF;
     RESULT;
END DER1;
```

## der4.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DER4 IS
     PACKAGE P IS
          TYPE T IS RECORD A, B : INTEGER; END RECORD;
          FUNCTION "=" (L, R : T) RETURN BOOLEAN;
          PROCEDURE INC (X : IN OUT T; N : INTEGER := 1);
          FUNCTION "+" (X : T) RETURN T;
     END P;
     TYPE D IS NEW P.T;
     TYPE E IS NEW D;
     X : D := (1, 2);
     Y : E := (5, 0);
     PACKAGE BODY P IS
          FUNCTION "=" (L, R : T) RETURN BOOLEAN IS BEGIN RETURN L.A = R.A; END "=";
          PROCEDURE INC (X : IN OUT T; N : INTEGER := 1) IS BEGIN X.A := X.A + N; END INC;
          FUNCTION "+" (X : T) RETURN T IS BEGIN RETURN (X.A * 10, X.B); END "+";
     END P;
BEGIN
     TEST ("DER4", "SOUS-PROGRAMMES DERIVES : RECORD, IN OUT, DEFAUT, OPERATEURS, '=' ET '/=', DOUBLE DERIVATION");
     INC (X); INC (X, 3);
     IF X.A /= 5 THEN FAILED ("INC"); END IF;
     IF NOT (X = (5, 99)) OR X /= (5, 77) THEN FAILED ("= ET /= DERIVES"); END IF;
     X := +X;
     IF X.A /= 50 THEN FAILED ("+"); END IF;
     INC (Y, 2);
     IF Y.A /= 7 OR Y /= (7, 1) THEN FAILED ("E : DOUBLE DERIVATION"); END IF;
     RESULT;
END DER4;
```

## neq1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE NEQ1 IS
     PACKAGE P IS
          TYPE T IS RECORD A, B : INTEGER; END RECORD;
          FUNCTION "=" (L, R : T) RETURN BOOLEAN;
     END P;
     USE P;
     X : T := (1, 2);
     PACKAGE BODY P IS
          FUNCTION "=" (L, R : T) RETURN BOOLEAN IS BEGIN RETURN L.A = R.A; END "=";
     END P;
BEGIN
     TEST ("NEQ1", "'/=' IMPLICITE D'UN '=' UTILISATEUR");
     IF NOT (X = (1, 99)) OR X /= (1, 77) THEN FAILED ("= ET /="); END IF;
     RESULT;
END NEQ1;
```

## neq2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE NEQ2 IS
     PACKAGE P IS
          TYPE T IS RECORD A, B : INTEGER; END RECORD;
          FUNCTION "=" (L, R : T) RETURN BOOLEAN;
     END P;
     TYPE D IS NEW P.T;
     FUNCTION DIFF (L, R : P.T) RETURN BOOLEAN RENAMES P."/=";
     X : D := (1, 2);
     Y : P.T := (3, 4);
     PACKAGE BODY P IS
          FUNCTION "=" (L, R : T) RETURN BOOLEAN IS BEGIN RETURN L.A = R.A; END "=";
     END P;
BEGIN
     TEST ("NEQ2", "'/=' IMPLICITE : DERIVE, RENOMME, FORME D'APPEL");
     IF X /= (1, 99) OR NOT (X /= (2, 2)) THEN FAILED ("/= DERIVE"); END IF;
     IF DIFF (Y, (3, 0)) OR NOT DIFF (Y, (4, 4)) THEN FAILED ("/= RENOMME"); END IF;
     IF P."/=" (Y, (3, 7)) THEN FAILED ("P.""/="" EN FORME D'APPEL"); END IF;
     RESULT;
END NEQ2;
```

## prmin1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE PRMIN1 IS
     TYPE INT IS RANGE 1 .. 100;
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 10;
     N : INTEGER := 0;
     A : INT := 51;
     PROCEDURE P (X : INT) IS BEGIN N := N + 1; END P;
     PROCEDURE Q (X : PETIT) IS BEGIN N := N + 1; END Q;
     FUNCTION "+" (L, R : INT) RETURN INT IS BEGIN RETURN L; END "+";
     FUNCTION F (X : INT) RETURN INT IS BEGIN RETURN X; END F;
BEGIN
     TEST ("PRMIN1", "CONTROLE DES PARAMETRES IN SCALAIRES A L'APPEL");
     BEGIN P (INT (IDENT_INT (0))); FAILED ("P CONVERSION"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (0); FAILED ("P LITTERAL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN Q (IDENT_INT (11)); FAILED ("Q"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN A := A + 0; FAILED ("A + 0"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN A := F (0); FAILED ("F (0)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF N /= 0 THEN FAILED ("CORPS EXECUTE"); END IF;
     RESULT;
END PRMIN1;
```

## hom1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE HOM1 IS
     PACKAGE P IS
          TYPE T IS RANGE -100 .. 100;
          FUNCTION F RETURN T;
     END P;
     USE P;
     PACKAGE BODY P IS
          FUNCTION F RETURN T IS BEGIN RETURN T (IDENT_INT (1)); END F;
     END P;
BEGIN
     TEST ("HOM1", "DERIVE CACHE PAR UN HOMOGRAPHE EXPLICITE");
     DECLARE
          PACKAGE Q IS
               TYPE QT IS NEW T;
               X : QT := F;
               FUNCTION F RETURN QT;
               Y : QT := F;
          PRIVATE
               TYPE QS IS NEW QT;
          END Q;
          USE Q;
          W : QT := F;
          PACKAGE BODY Q IS
               FUNCTION F RETURN QT IS BEGIN RETURN QT (IDENT_INT (2)); END F;
               PACKAGE R IS
                    Z : QS := F;
               END R;
          BEGIN
               IF X /= 1 THEN FAILED ("X : DERIVE AVANT L'HOMOGRAPHE"); END IF;
               IF Y /= 2 THEN FAILED ("Y : HOMOGRAPHE DANS LA PARTIE VISIBLE"); END IF;
               IF R.Z /= 2 THEN FAILED ("Z : DERIVE DE L'HOMOGRAPHE"); END IF;
          END Q;
     BEGIN
          IF W /= 2 THEN FAILED ("W : HOMOGRAPHE VU PAR USE"); END IF;
     END;
     RESULT;
END HOM1;
```

## hom2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE HOM2 IS
     PACKAGE P IS
          TYPE T IS RANGE -100 .. 100;
          FUNCTION F RETURN T;
     END P;
     USE P;
     PACKAGE BODY P IS
          FUNCTION F RETURN T IS BEGIN RETURN T (IDENT_INT (1)); END F;
     END P;
BEGIN
     TEST ("HOM2", "DEFAUT DE COMPOSANT : HOMOGRAPHE EXPLICITE");
     DECLARE
          PACKAGE Q IS
               TYPE QT IS NEW T;
               FUNCTION F RETURN QT;
               TYPE QR IS RECORD C : QT := F; END RECORD;
               V : QT := F;
          END Q;
          USE Q;
          Y : QR;
          PACKAGE BODY Q IS
               FUNCTION F RETURN QT IS BEGIN RETURN QT (IDENT_INT (2)); END F;
          END Q;
     BEGIN
          IF V /= 2 THEN FAILED ("V"); END IF;
          IF Y.C /= 2 THEN FAILED ("Y.C =" & QT'IMAGE (Y.C)); END IF;
     END;
     RESULT;
END HOM2;
```

## hom3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE HOM3 IS
     PACKAGE P IS
          TYPE T IS RANGE -100 .. 100;
          FUNCTION "+" (X : T) RETURN T;
     END P;
     USE P;
     PACKAGE BODY P IS
          FUNCTION "+" (X : T) RETURN T IS BEGIN RETURN X - T (IDENT_INT (-1)); END "+";
     END P;
BEGIN
     TEST ("HOM3", "DERIVE CACHE PAR UN RENOMMAGE");
     DECLARE
          PACKAGE Q IS
               TYPE QT IS NEW T;
               X : QT := +0;
               FUNCTION G (X : QT) RETURN QT;
               FUNCTION "+" (Y : QT) RETURN QT RENAMES G;
               V : QT := +0;
          END Q;
          USE Q;
          PACKAGE BODY Q IS
               FUNCTION G (X : QT) RETURN QT IS BEGIN RETURN X - QT (IDENT_INT (-2)); END G;
          END Q;
     BEGIN
          IF X /= 1 THEN FAILED ("X =" & QT'IMAGE (X)); END IF;
          IF V /= 2 THEN FAILED ("V =" & QT'IMAGE (V)); END IF;
     END;
     RESULT;
END HOM3;
```

## hom4.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE HOM4 IS
     PACKAGE P IS
          TYPE T IS RANGE -100 .. 100;
          FUNCTION F RETURN T;
     END P;
     USE P;
     PACKAGE BODY P IS
          FUNCTION F RETURN T IS BEGIN RETURN T (IDENT_INT (1)); END F;
     END P;
BEGIN
     TEST ("HOM4", "DERIVE CACHE PAR UNE INSTANCIATION");
     DECLARE
          GENERIC
               TYPE T IS RANGE <>;
          FUNCTION G RETURN T;
          FUNCTION G RETURN T IS BEGIN RETURN T (IDENT_INT (2)); END G;
          PACKAGE Q IS
               TYPE QT IS NEW T;
               X : QT := F;
               FUNCTION F IS NEW G (QT);
               W : QT := F;
          END Q;
          USE Q;
     BEGIN
          IF X /= 1 THEN FAILED ("X"); END IF;
          IF W /= 2 THEN FAILED ("W =" & QT'IMAGE (W)); END IF;
     END;
     RESULT;
END HOM4;
```

## gen1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GEN1 IS
     GENERIC
          TYPE T IS RANGE <>;
     FUNCTION G RETURN T;
     GENERIC
          TYPE T IS RANGE <>;
     FUNCTION G2 (X : T) RETURN T;
     TYPE QT IS RANGE -100 .. 100;
     FUNCTION G RETURN T IS BEGIN RETURN T (IDENT_INT (2)); END G;
     FUNCTION G2 (X : T) RETURN T IS BEGIN RETURN X + T (IDENT_INT (3)); END G2;
     FUNCTION F IS NEW G (QT);
     FUNCTION F2 IS NEW G2 (QT);
BEGIN
     TEST ("GEN1", "INSTANCES DE FONCTIONS GENERIQUES");
     IF F /= 2 THEN FAILED ("F =" & QT'IMAGE (F)); END IF;
     IF F2 (4) /= 7 THEN FAILED ("F2 =" & QT'IMAGE (F2 (4))); END IF;
     RESULT;
END GEN1;
```

## aggfrm1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGGFRM1 IS
     TYPE ARR_T IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     A : ARR_T (IDENT_INT (3) .. 5) := (OTHERS => 0);
     PROCEDURE P2 (ARR : IN OUT ARR_T) IS
     BEGIN
          ARR := (ARR'RANGE => 10);
     END P2;
BEGIN
     TEST ("AGGFRM1", "AGREGAT ARR'RANGE AFFECTE A UN FORMEL NON CONTRAINT");
     P2 (A);
     IF A /= (10, 10, 10) THEN FAILED ("A"); END IF;
     RESULT;
END AGGFRM1;
```

## strsub1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE STRSUB1 IS
     SUBTYPE STR IS STRING;
     ALF : CONSTANT STR (IDENT_INT (1) .. IDENT_INT (5)) := "ABCDE";
     ARF : STR (5 .. 9) := ALF;
BEGIN
     TEST ("STRSUB1", "SOUS-TYPE NON CONTRAINT RENOMMANT STRING");
     IF ARF'FIRST /= 5 OR ARF (9) /= 'E' OR ALF'LAST /= 5 THEN FAILED ("ARF"); END IF;
     RESULT;
END STRSUB1;
```

## accsub1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ACCSUB1 IS
     TYPE UR (A : INTEGER) IS RECORD NULL; END RECORD;
     TYPE A_UR IS ACCESS UR;
     SUBTYPE CA_UR IS A_UR (2);
     TYPE A_CA_UR IS ACCESS CA_UR;
     V : A_CA_UR;
BEGIN
     TEST ("ACCSUB1", "ALLOCATEUR D'UN SOUS-TYPE D'ACCES CONTRAINT");
     V := NEW CA_UR'(NEW UR'(A => IDENT_INT (2)));
     IF V.ALL.A /= 2 THEN FAILED ("V"); END IF;
     BEGIN
          V := NEW CA_UR'(NEW UR'(A => IDENT_INT (3)));
          FAILED ("PAS DE CONSTRAINT_ERROR");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END ACCSUB1;
```

## allarr1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE ALLARR1 IS
     TYPE ARR IS ARRAY (1 .. 3) OF INTEGER;
     SUBTYPE STR4 IS STRING (1 .. 4);
     TYPE ACC_ARR IS ACCESS ARR;
     TYPE ACC_STR IS ACCESS STR4;
     C : CONSTANT ARR := (7, 8, 9);
     S : STRING (1 .. 6) := "ABCDEF";
     P : ACC_ARR := NEW ARR'(0, 0, 0);
     Q : ACC_STR := NEW STR4'("WXYZ");
BEGIN
     TEST ("ALLARR1", "AFFECTATION A X.ALL TABLEAU CONTRAINT, SOURCE NON AGREGAT");
     P.ALL := C;
     IF P.ALL /= (7, 8, 9) THEN FAILED ("P.ALL := C"); END IF;
     Q.ALL := S (2 .. 5);
     IF Q.ALL /= "BCDE" THEN FAILED ("Q.ALL := TRANCHE"); END IF;
     Q.ALL := "PQRS";
     IF Q (4) /= 'S' THEN FAILED ("Q.ALL := LITTERAL"); END IF;
     RESULT;
END ALLARR1;
```

## derfst2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DERFST2 IS
     TYPE PARENT IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE T IS NEW PARENT (IDENT_INT (5) .. IDENT_INT (7));
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE TM IS NEW M (1 .. IDENT_INT (2), IDENT_INT (3) .. 6);
     TYPE I IS NEW INTEGER RANGE IDENT_INT (2) .. IDENT_INT (9);
     TYPE J IS RANGE 1 .. 10;
BEGIN
     TEST ("DERFST2", "'FIRST / 'LAST DE TYPES DERIVES A CONTRAINTE DYNAMIQUE");
     IF T'FIRST /= 5 OR T'LAST /= 7 THEN FAILED ("T"); END IF;
     IF TM'FIRST (2) /= 3 OR TM'LAST (2) /= 6 OR TM'LAST /= 2 THEN FAILED ("TM"); END IF;
     IF I'FIRST /= 2 OR I'LAST /= 9 THEN FAILED ("I"); END IF;
     IF J'FIRST /= 1 OR J'LAST /= 10 THEN FAILED ("J"); END IF;
     RESULT;
END DERFST2;
```

## copie1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE COPIE1 IS
     SUBTYPE DIGIT IS INTEGER RANGE 0 .. 9;
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 5;
     TYPE TAB IS ARRAY (1 .. 3) OF INTEGER;
     TYPE REC IS RECORD A, B : INTEGER; END RECORD;
     TYPE AI IS ACCESS INTEGER;
     PACKAGE P IS
          TYPE T IS PRIVATE;
          FUNCTION MK (I : INTEGER) RETURN T;
          FUNCTION VAL (X : T) RETURN INTEGER;
     PRIVATE
          TYPE T IS NEW INTEGER;
     END P;
     USE P;
     I : INTEGER := 0;
     S : PETIT := 1;
     V : TAB := (1, 2, 3);
     R : REC := (4, 5);
     X : T;
     Q : AI := NEW INTEGER'(7);
     E : EXCEPTION;
     PACKAGE BODY P IS
          FUNCTION MK (I : INTEGER) RETURN T IS BEGIN RETURN T (I); END MK;
          FUNCTION VAL (X : T) RETURN INTEGER IS BEGIN RETURN INTEGER (X); END VAL;
     END P;
     PROCEDURE ALIAS (PO : OUT INTEGER; PIO : IN OUT INTEGER) IS
     BEGIN
          PO := 10; PIO := PIO + 100; I := I + 1;
          IF PIO /= 100 THEN FAILED ("PIO VOIT LA GLOBALE"); END IF;
          RAISE E;
     END ALIAS;
     PROCEDURE INC (PIO : IN OUT INTEGER) IS BEGIN PIO := PIO + 1; END INC;
     PROCEDURE SET (PO : OUT INTEGER; N : INTEGER) IS BEGIN PO := N; END SET;
     PROCEDURE PD (PIO : IN OUT DIGIT) IS BEGIN NULL; END PD;
     PROCEDURE RELAIS (PO : OUT INTEGER) IS BEGIN SET (PO, 42); END RELAIS;
     PROCEDURE PT (PIO : IN OUT T) IS BEGIN PIO := MK (VAL (PIO) + 1); END PT;
     PROCEDURE PA (PIO : IN OUT AI) IS BEGIN PIO := NEW INTEGER'(PIO.ALL + 1); END PA;
BEGIN
     TEST ("COPIE1", "SCALAIRES ET ACCES OUT / IN OUT PAR COPIE (LRM 6.2, 6.4.1)");
     BEGIN ALIAS (I, I); FAILED ("PAS D'EXCEPTION");
     EXCEPTION WHEN E => IF I /= 1 THEN FAILED ("ACTUEL MODIFIE MALGRE L'EXCEPTION :" & INTEGER'IMAGE (I)); END IF;
     END;
     INC (I); IF I /= 2 THEN FAILED ("INC"); END IF;
     INC (V (2)); INC (R.B); IF V (2) /= 3 OR R.B /= 6 THEN FAILED ("COMPOSANTS"); END IF;
     RELAIS (I); IF I /= 42 THEN FAILED ("RELAIS"); END IF;
     I := IDENT_INT (10);
     BEGIN PD (I); FAILED ("PAS DE CONTROLE A L'ENTREE");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN SET (S, IDENT_INT (6)); FAILED ("PAS DE CONTROLE AU RETOUR");
     EXCEPTION WHEN CONSTRAINT_ERROR => IF S /= 1 THEN FAILED ("S MODIFIE"); END IF;
     END;
     SET (S, 5); IF S /= 5 THEN FAILED ("SET S"); END IF;
     X := MK (3); PT (X); IF VAL (X) /= 4 THEN FAILED ("PRIVE"); END IF;
     PA (Q); IF Q.ALL /= 8 THEN FAILED ("ACCES"); END IF;
     RESULT;
END COPIE1;
```

## copie2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE COPIE2 IS
     TYPE T1 IS RECORD A : INTEGER; B, C : BOOLEAN; END RECORD;
     TYPE T5 IS RECORD I : INTEGER; J : T1; END RECORD;
     PROCEDURE P1 (X : IN BOOLEAN; Y : IN OUT INTEGER; Z : OUT BOOLEAN) IS
     BEGIN
          IF NOT X OR Y /= 1 THEN FAILED ("ENTREE"); END IF;
          Y := 10; Z := TRUE;
     END P1;
BEGIN
     TEST ("COPIE2", "COMPOSANT DE COMPOSANT EN ACTUEL OUT / IN OUT");
     DECLARE
          X5 : T5 := (I => 5, J => (1, TRUE, FALSE));
     BEGIN
     X5 := (I => 5, J => (A=>1, B=>TRUE, C=>FALSE));
     P1 (X5.J.B, X5.J.A, X5.J.C);
     IF X5 /= (5, (10, TRUE, TRUE)) THEN FAILED ("EGALITE GLOBALE"); END IF;
     IF X5.I /= 5 THEN FAILED ("I =" & INTEGER'IMAGE (X5.I)); END IF;
     IF X5.J.A /= 10 THEN FAILED ("A =" & INTEGER'IMAGE (X5.J.A)); END IF;
     IF NOT X5.J.C THEN FAILED ("C"); END IF;
     END;
     RESULT;
END COPIE2;
```

## eqtrou1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE EQTROU1 IS
     TYPE T1 IS RECORD A : INTEGER; B, C : BOOLEAN; END RECORD;
     TYPE T5 IS RECORD I : INTEGER; J : T1; END RECORD;
     TYPE V3 IS ARRAY (1 .. 3) OF CHARACTER;
     TYPE T6 IS RECORD C : CHARACTER; F : FLOAT; V : V3; P : T5; END RECORD;
     PROCEDURE SALIR IS
          G : ARRAY (1 .. 64) OF INTEGER := (OTHERS => -1);
     BEGIN
          IF G (IDENT_INT (3)) /= -1 THEN FAILED ("G"); END IF;
     END SALIR;
     PROCEDURE ESSAI IS
          X : T5;
          Y : T6;
     BEGIN
          X := (I => 5, J => (1, TRUE, FALSE));
          IF X /= (5, (1, TRUE, FALSE)) THEN FAILED ("X /= AGREGAT EGAL"); END IF;
          IF X = (5, (1, TRUE, TRUE)) THEN FAILED ("X = AGREGAT DIFFERENT"); END IF;
          Y := ('A', 2.5, "XYZ", X);
          IF Y /= ('A', 2.5, "XYZ", (5, (1, TRUE, FALSE))) THEN FAILED ("Y /= AGREGAT EGAL"); END IF;
          IF Y = ('A', 2.5, "XYW", X) THEN FAILED ("Y = AGREGAT DIFFERENT (V)"); END IF;
          IF Y = ('B', 2.5, "XYZ", X) THEN FAILED ("Y = AGREGAT DIFFERENT (C)"); END IF;
     END ESSAI;
BEGIN
     TEST ("EQTROU1", "EGALITE DE RECORDS A REMPLISSAGE D'ALIGNEMENT NON INITIALISE");
     SALIR;
     ESSAI;
     RESULT;
END EQTROU1;
```

## derenum1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DERENUM1 IS
     TYPE PARENT IS (E1, E2, E3, 'A', E4, E5, E6);
     SUBTYPE SUBPARENT IS PARENT RANGE
               PARENT'VAL (IDENT_INT (PARENT'POS (E2))) ..
               PARENT'VAL (IDENT_INT (PARENT'POS (E5)));
     TYPE T IS NEW SUBPARENT RANGE
               PARENT'VAL (IDENT_INT (PARENT'POS (E3))) ..
               PARENT'VAL (IDENT_INT (PARENT'POS (E4)));
     TYPE U IS NEW PARENT;
     SUBTYPE S IS PARENT RANGE E2 .. E5;
     TYPE B IS NEW BOOLEAN RANGE FALSE .. FALSE;
     TYPE I IS NEW INTEGER RANGE IDENT_INT (2) .. IDENT_INT (9);
     X : T := E3;
     Y : U := E6;
     Z : S := E2;
     W : B := FALSE;
BEGIN
     TEST ("DERENUM1", "ENUMERATION DERIVEE CONTRAINTE");
     IF T'FIRST /= E3 OR T'LAST /= E4 THEN FAILED ("T'FIRST / T'LAST"); END IF;
     IF T'IMAGE (X) /= "E3" OR T'IMAGE (T'LAST) /= "E4" THEN FAILED ("T'IMAGE"); END IF;
     IF U'IMAGE (Y) /= "E6" OR S'IMAGE (Z) /= "E2" THEN FAILED ("U, S'IMAGE"); END IF;
     IF NOT (X IN T) OR T'POS (X) /= 2 THEN FAILED ("APPARTENANCE / POS"); END IF;
     X := T'SUCC (X);
     IF X /= 'A' THEN FAILED ("SUCC"); END IF;
     BEGIN
          X := T (Y);
          FAILED ("PAS DE CONTROLE SUR X := E6");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF B'LAST /= FALSE OR B'IMAGE (W) /= "FALSE" THEN FAILED ("B"); END IF;
     BEGIN
          W := B (IDENT_BOOL (TRUE));
          FAILED ("PAS DE CONTROLE SUR W");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF T'BASE'FIRST /= E1 OR T'BASE'LAST /= E6 THEN FAILED ("T'BASE"); END IF;
     IF S'BASE'FIRST /= E1 OR S'BASE'LAST /= E6 THEN FAILED ("S'BASE"); END IF;
     IF INTEGER (I'BASE'FIRST) /= INTEGER'FIRST OR I'FIRST /= 2 THEN FAILED ("I'BASE"); END IF;
     RESULT;
END DERENUM1;
```

## expo1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE EXPO1 IS
     TYPE T IS RANGE -1000 .. 1000;
     TYPE FIX IS DELTA 0.25 RANGE -100.0 .. 100.0;
     N : INTEGER := IDENT_INT (3);
     E : CONSTANT INTEGER := 2;
     I : INTEGER := IDENT_INT (2);
     X : T := 2;
     F : FLOAT := 2.0;
     A : FIX := 1.5;
BEGIN
     TEST ("EXPO1", "EXPOSANT ET OPERANDE ENTIER DE TYPE INTEGER (LRM 4.5.5, 4.5.6)");
     IF I ** N /= 8 OR I ** E /= 4 THEN FAILED ("INTEGER ** INTEGER"); END IF;
     IF X ** N /= 8 THEN FAILED ("T ** INTEGER"); END IF;
     IF F ** N /= 8.0 OR F ** (-N) /= 0.125 THEN FAILED ("FLOAT ** INTEGER"); END IF;
     BEGIN
          I := I ** (-N);
          FAILED ("PAS D'EXCEPTION POUR UN EXPOSANT NEGATIF");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF A * N /= 4.5 OR N * A /= 4.5 OR A / N /= 0.5 THEN FAILED ("FIXE ET INTEGER"); END IF;
     RESULT;
END EXPO1;
```

## long1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE LONG1 IS
     S : CONSTANT STRING := "4294967296";
     A : LONG_INTEGER := LONG_INTEGER'VALUE (S);
     B : LONG_INTEGER := 4294967296;
     C : LONG_INTEGER := LONG_INTEGER (IDENT_INT (65536));
BEGIN
     TEST ("LONG1", "LONG_INTEGER 64 BITS : 'VALUE, PRODUIT, 'IMAGE");
     IF A /= B THEN FAILED ("'VALUE"); END IF;
     IF C * C /= B THEN FAILED ("PRODUIT"); END IF;
     IF LONG_INTEGER'IMAGE (B) /= " 4294967296" THEN FAILED ("'IMAGE : " & LONG_INTEGER'IMAGE (B)); END IF;
     IF LONG_INTEGER'IMAGE (A * 1) /= " 4294967296" THEN FAILED ("'IMAGE (A * 1) : " & LONG_INTEGER'IMAGE (A * 1)); END IF;
     RESULT;
END LONG1;
```

## arrfi1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE ARRFI1 IS
     TYPE FT IS DIGITS 6;
     TYPE LT IS RANGE -1_000_000 .. 1_000_000;
     PACKAGE FIO IS NEW FLOAT_IO (FT);
     F : FILE_TYPE;
     S : STRING (1 .. 40);
     L : NATURAL;
     PROCEDURE V (X : FT; I : INTEGER; MSG : STRING) IS
     BEGIN
          IF INTEGER (X) /= I THEN
               FAILED ("INTEGER (" & MSG & ") =" & INTEGER'IMAGE (INTEGER (X)));
          END IF;
     END V;
     PROCEDURE LIGNE (ATTENDU : STRING) IS
     BEGIN
          GET_LINE (F, S, L);
          IF S (1 .. L) /= ATTENDU THEN
               FAILED ("FLOAT_IO.PUT : '" & S (1 .. L) & "' AU LIEU DE '" & ATTENDU & "'");
          END IF;
     END LIGNE;
BEGIN
     TEST ("ARRFI1", "CONVERSION REEL -> ENTIER ARRONDIE (LRM 4.6), FLOAT_IO.PUT");
     V (1.4, 1, "1.4");      V (1.6, 2, "1.6");
     V (-1.4, -1, "-1.4");   V (-1.6, -2, "-1.6");
     V (0.49, 0, "0.49");    V (2.7, 3, "2.7");
     V (FT (IDENT_INT (7)) + 0.9, 8, "7.9");
     IF LT (FT (IDENT_INT (-7)) - 0.6) /= -8 THEN FAILED ("LT"); END IF;
     IF LONG_INTEGER (LONG_FLOAT (IDENT_INT (3)) / 4.0) /= 1 THEN FAILED ("LONG_INTEGER"); END IF;
     CREATE (F, OUT_FILE, "arrfi1.tmp");
     FIO.PUT (F, 4.7, 2, 3, 2);      NEW_LINE (F);
     FIO.PUT (F, -0.0625, 2, 2, 2);  NEW_LINE (F);
     FIO.PUT (F, 9.96, 2, 1, 2);     NEW_LINE (F);
     FIO.PUT (F, 123.456, 3, 4, 3);  NEW_LINE (F);
     FIO.PUT (F, 0.0, 2, 2, 2);      NEW_LINE (F);
     RESET (F, IN_FILE);
     LIGNE (" 4.700E+00");
     LIGNE ("-6.25E-02");
     LIGNE (" 1.0E+01");
     LIGNE ("  1.2346E+002");
     LIGNE (" 0.00E+00");
     DELETE (F);
     RESULT;
END ARRFI1;
```

## fltatt1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE FLTATT1 IS
     TYPE F5 IS DIGITS 5;
     TYPE F15 IS DIGITS 15;
     SUBTYPE S3 IS F5 DIGITS 3;
     TYPE FW IS DIGITS 5 RANGE -1.0E300 .. 1.0E300;
     TYPE R1 IS RANGE 0 .. F5'EMAX;
     TYPE R2 IS RANGE 0 .. F5'SAFE_EMAX;
     TYPE R3 IS RANGE 0 .. FLOAT'MACHINE_MANTISSA;
     TYPE R4 IS RANGE 0 .. FW'SAFE_EMAX;
     TYPE G IS DIGITS F5'MANTISSA / 4;
     M5   : CONSTANT := F5'MANTISSA;
     E5   : CONSTANT := F5'EMAX;
     EP5  : CONSTANT := F5'EPSILON;
     SE5  : CONSTANT := F5'SAFE_EMAX;
     SE15 : CONSTANT := F15'SAFE_EMAX;
     SS5  : CONSTANT := F5'SAFE_SMALL;
     MM   : CONSTANT := FLOAT'MACHINE_MANTISSA;
     ME   : CONSTANT := LONG_FLOAT'MACHINE_EMAX;
BEGIN
     TEST ("FLTATT1", "ATTRIBUTS DU MODELE FLOTTANT (LRM 3.5.7, 3.5.8), TYPES NON FORMELS");
     IF F5'DIGITS /= 5 OR F5'MANTISSA /= 18 OR F5'EMAX /= 72 THEN FAILED ("F5 : ENTIERS"); END IF;
     IF F5'EPSILON /= 16#0.8#E-4 OR F5'SMALL /= 16#0.8#E-18 OR F5'LARGE /= 16#0.FFFFC#E18 THEN
          FAILED ("F5 : REELS");
     END IF;
     IF F5'SAFE_EMAX /= 125 OR F5'SAFE_SMALL /= 2#1.0#E-126 OR F5'SAFE_LARGE /= 2#0.111111111111111111111#E125 THEN
          FAILED ("F5 : NOMBRES SURS");
     END IF;
     IF F5'BASE'DIGITS /= 6 OR F5'BASE'MANTISSA /= 21 OR F5'BASE'EMAX /= 84 OR F5'BASE'EPSILON /= 2#1.0#E-20 THEN
          FAILED ("F5'BASE");
     END IF;
     IF F15'DIGITS /= 15 OR F15'MANTISSA /= 51 OR F15'EMAX /= 204 OR F15'SAFE_EMAX /= 1021 THEN
          FAILED ("F15 : ENTIERS");
     END IF;
     IF F15'EPSILON /= 2#1.0#E-50 OR F15'SMALL /= 2#1.0#E-205 OR F15'LARGE /= 2#0.111111111111111111111111111111111111111111111111111#E204 THEN
          FAILED ("F15 : REELS");
     END IF;
     IF F15'SAFE_SMALL /= 2#1.0#E-1022 OR F15'SAFE_LARGE /= 2#0.111111111111111111111111111111111111111111111111111#E1021 THEN FAILED ("F15 : NOMBRES SURS"); END IF;
     IF S3'DIGITS /= 3 OR S3'MANTISSA /= 11 OR S3'EMAX /= 44 OR S3'EPSILON /= 2#1.0#E-10 OR S3'BASE'DIGITS /= 6 THEN
          FAILED ("S3");
     END IF;
     IF FLOAT'MANTISSA /= 21 OR LONG_FLOAT'MANTISSA /= 51 THEN FAILED ("FLOAT, LONG_FLOAT"); END IF;
     IF FLOAT'MACHINE_MANTISSA /= 24 OR FLOAT'MACHINE_EMAX /= 128 OR LONG_FLOAT'MACHINE_MANTISSA /= 53
        OR LONG_FLOAT'MACHINE_EMAX /= 1024 OR LONG_FLOAT'MACHINE_EMIN /= -1021 THEN
          FAILED ("MACHINE_*");
     END IF;
     IF M5 /= 18 OR E5 /= 72 OR EP5 /= 2#1.0#E-17 OR SE5 /= 125 OR SE15 /= 1021 OR SS5 /= 2#1.0#E-126 THEN
          FAILED ("PLIAGE STATIQUE : MODELE");
     END IF;
     IF MM /= 24 OR ME /= 1024 THEN FAILED ("PLIAGE STATIQUE : MACHINE_*"); END IF;
     IF R1'LAST /= 72 OR R2'LAST /= 125 OR R3'LAST /= 24 OR R4'LAST /= 1021 OR G'DIGITS /= 4 THEN
          FAILED ("PLIAGE STATIQUE : BORNES ET PRECISION");
     END IF;
     IF FW'MANTISSA /= 18 OR FW'BASE'DIGITS /= 15 OR FW'SAFE_EMAX /= 1021 OR FW'SAFE_SMALL /= 2#1.0#E-1022 THEN
          FAILED ("FW : BASE LONG_FLOAT");
     END IF;
     RESULT;
END FLTATT1;
```

## fltatt2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE FLTATT2 IS
     TYPE F5 IS DIGITS 5;
     TYPE F15 IS DIGITS 15;
     SUBTYPE S3 IS F5 DIGITS 3;
     TYPE FW IS DIGITS 5 RANGE -1.0E300 .. 1.0E300;
     GENERIC
          TYPE T IS DIGITS <>;
     PROCEDURE P (NOM : STRING; D, B, SE, BD, BB : INTEGER; EPS, SM, LG, SSM, SLG, BEPS : T);
     PROCEDURE P (NOM : STRING; D, B, SE, BD, BB : INTEGER; EPS, SM, LG, SSM, SLG, BEPS : T) IS
     BEGIN
          IF T'DIGITS /= D OR T'MANTISSA /= B OR T'EMAX /= 4 * B THEN FAILED (NOM & " : ENTIERS"); END IF;
          IF T'EPSILON /= EPS OR T'SMALL /= SM OR T'LARGE /= LG THEN FAILED (NOM & " : REELS"); END IF;
          IF T'SAFE_EMAX /= SE OR T'SAFE_SMALL /= SSM OR T'SAFE_LARGE /= SLG THEN FAILED (NOM & " : SURS"); END IF;
          IF T'BASE'DIGITS /= BD OR T'BASE'MANTISSA /= BB OR T'BASE'EMAX /= 4 * BB OR T'BASE'EPSILON /= BEPS
             OR T'BASE'SAFE_EMAX /= SE THEN
               FAILED (NOM & " : 'BASE");
          END IF;
     END P;
     PROCEDURE P5 IS NEW P (F5);
     PROCEDURE P15 IS NEW P (F15);
     PROCEDURE P3 IS NEW P (S3);
     PROCEDURE PF IS NEW P (FLOAT);
     PROCEDURE PL IS NEW P (LONG_FLOAT);
     PROCEDURE PW IS NEW P (FW);
BEGIN
     TEST ("FLTATT2", "ATTRIBUTS DU MODELE FLOTTANT D'UN FORMEL DIGITS <>");
     P5 ("F5", 5, 18, 125, 6, 21, 16#0.8#E-4, 16#0.8#E-18, 16#0.FFFFC#E18, 2#1.0#E-126, 2#0.111111111111111111111#E125, 2#1.0#E-20);
     P15 ("F15", 15, 51, 1021, 15, 51, 2#1.0#E-50, 2#1.0#E-205, 2#0.111111111111111111111111111111111111111111111111111#E204, 2#1.0#E-1022, 2#0.111111111111111111111111111111111111111111111111111#E1021, 2#1.0#E-50);
     P3 ("S3", 3, 11, 125, 6, 21, 2#1.0#E-10, 2#1.0#E-45, 2#0.11111111111#E44, 2#1.0#E-126, 2#0.111111111111111111111#E125, 2#1.0#E-20);
     PF ("FLOAT", 6, 21, 125, 6, 21, 2#1.0#E-20, 2#1.0#E-85, 2#0.111111111111111111111#E84, 2#1.0#E-126, 2#0.111111111111111111111#E125, 2#1.0#E-20);
     PL ("LONG_FLOAT", 15, 51, 1021, 15, 51, 2#1.0#E-50, 2#1.0#E-205, 2#0.111111111111111111111111111111111111111111111111111#E204, 2#1.0#E-1022, 2#0.111111111111111111111111111111111111111111111111111#E1021, 2#1.0#E-50);
     PW ("FW", 5, 18, 1021, 15, 51, 16#0.8#E-4, 16#0.8#E-18, 2#0.111111111111111111#E72, 2#1.0#E-1022, 2#0.111111111111111111111111111111111111111111111111111#E1021, 2#1.0#E-50);
     RESULT;
END FLTATT2;
```

## convnc1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CONVNC1 IS
     SUBTYPE SUBINT IS INTEGER RANGE IDENT_INT (0) .. IDENT_INT (9);
     SUBTYPE NOINT IS INTEGER RANGE IDENT_INT (1) .. IDENT_INT (0);
     SUBTYPE C1 IS INTEGER RANGE -8 .. 0;
     SUBTYPE C2 IS INTEGER RANGE -8 .. 1;
     SUBTYPE D1 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D2 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D3 IS INTEGER RANGE -8 .. IDENT_INT (2);
     TYPE ARR1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE ARR2 IS ARRAY (SUBINT RANGE <>) OF INTEGER;
     TYPE DER IS NEW ARR1;
     TYPE M1 IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE M2 IS ARRAY (SUBINT RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE M3 IS ARRAY (SUBINT RANGE <>, NOINT RANGE <>) OF INTEGER;
     TYPE TC1 IS ARRAY (INTEGER RANGE <>) OF C1;
     TYPE TC2 IS ARRAY (INTEGER RANGE <>) OF C2;
     TYPE TD1 IS ARRAY (INTEGER RANGE <>) OF D1;
     TYPE TD2 IS ARRAY (INTEGER RANGE <>) OF D2;
     TYPE TD3 IS ARRAY (INTEGER RANGE <>) OF D3;
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     TYPE COUL2 IS NEW COULEUR;
     SUBTYPE CLAIR IS COUL2 RANGE ROUGE .. BLEU;
     TYPE TCOUL IS ARRAY (COULEUR RANGE <>) OF INTEGER;
     TYPE TCLAIR IS ARRAY (CLAIR RANGE <>) OF INTEGER;
     A : ARR1 (IDENT_INT (1) .. IDENT_INT (10)) := (OTHERS => 0);
     B : ARR1 (IDENT_INT (3) .. IDENT_INT (5)) := (7, 8, 9);
     Z : ARR1 (IDENT_INT (10) .. IDENT_INT (9));
     MA : M1 (IDENT_INT (1) .. IDENT_INT (10), 1 .. 1) := (OTHERS => (OTHERS => 0));
     MN : M1 (IDENT_INT (1) .. IDENT_INT (10), IDENT_INT (1) .. IDENT_INT (0));
     MB : M1 (2 .. 3, 5 .. 6) := ((1, 2), (3, 4));
     XC1 : TC1 (1 .. 2) := (0, -1);
     XD1 : TD1 (1 .. 2) := (0, 1);
     CA : TCOUL (VERT .. NOIR) := (1, 2, 3);
     CB : TCOUL (ROUGE .. VERT) := (4, 5);
     N : INTEGER := 0;
     PROCEDURE P2 (V : ARR2; F, L, X : INTEGER) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES ARR2" & INTEGER'IMAGE (V'FIRST)); END IF;
          IF V'LENGTH > 0 AND THEN V (V'FIRST + 1) /= X THEN FAILED ("VALEUR ARR2"); END IF;
          N := N + 1;
     END P2;
     PROCEDURE PM (V : M2) IS BEGIN N := N + 1; END PM;
     PROCEDURE PM3 (V : M3) IS BEGIN N := N + 1; END PM3;
     PROCEDURE PD (V : DER) IS
     BEGIN
          IF V'FIRST /= 3 OR V (5) /= 9 THEN FAILED ("DER"); END IF;
          N := N + 1;
     END PD;
     PROCEDURE PTC2 (V : TC2) IS BEGIN N := N + 1; END PTC2;
     PROCEDURE PTD2 (V : TD2) IS BEGIN IF V (2) /= 1 THEN FAILED ("TD2"); END IF; N := N + 1; END PTD2;
     PROCEDURE PTD3 (V : TD3) IS BEGIN N := N + 1; END PTD3;
     PROCEDURE PCL (V : TCLAIR; F : CLAIR) IS
     BEGIN
          IF V'FIRST /= F THEN FAILED ("TCLAIR BORNES"); END IF;
          N := N + 1;
     END PCL;
     FUNCTION F (L : INTEGER) RETURN ARR1 IS
          R : ARR1 (IDENT_INT (L) .. IDENT_INT (L + 2)) := (11, 12, 13);
     BEGIN
          RETURN R;
     END F;
     PROCEDURE RELAIS (V : ARR1) IS
     BEGIN
          P2 (ARR2 (V), 3, 5, 8);
     END RELAIS;
     PROCEDURE ERREUR (MSG : STRING) IS BEGIN FAILED ("PAS DE CONSTRAINT_ERROR : " & MSG); END ERREUR;
BEGIN
     TEST ("CONVNC1", "CONVERSION VERS UN TYPE TABLEAU NON CONTRAINT (LRM 4.6, AI83-00313)");
     BEGIN P2 (ARR2 (A), 1, 10, 0); ERREUR ("1 DIMENSION"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M2 (MA)); ERREUR ("2 DIMENSIONS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M2 (MN)); ERREUR ("DIMENSION NULLE, L'AUTRE HORS BORNES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM3 (M3 (MN)); ERREUR ("M3"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTC2 (TC2 (XC1)); ERREUR ("COMPOSANTS STATIQUES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTD3 (TD3 (XD1)); ERREUR ("COMPOSANTS DYNAMIQUES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PCL (TCLAIR (CA), VERT); ERREUR ("INDICE ENUMERE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF N /= 0 THEN FAILED ("CORPS EXECUTE SANS CONTROLE"); END IF;
     P2 (ARR2 (B), 3, 5, 8);
     P2 (ARR2 (Z), 10, 9, 0);
     P2 (ARR2 (F (IDENT_INT (4))), 4, 6, 12);
     RELAIS (B);
     PD (DER (B));
     PTD2 (TD2 (XD1));
     PM (M2 (MB));
     PCL (TCLAIR (CB), ROUGE);
     IF N /= 8 THEN FAILED ("CONVERSIONS LICITES :" & INTEGER'IMAGE (N)); END IF;
     RESULT;
END CONVNC1;
```

## convc1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE CONVC1 IS
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE A10 IS ARR (10 .. 12);
     SUBTYPE AD IS ARR (IDENT_INT (5) .. 7);
     SUBTYPE A0 IS ARR (5 .. 4);
     TYPE CT IS ARRAY (1 .. 3) OF INTEGER;
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     SUBTYPE M23 IS M (1 .. 2, 4 .. 6);
     SUBTYPE M03 IS M (1 .. 0, 1 .. 3);
     SUBTYPE C1 IS INTEGER RANGE -8 .. 0;
     SUBTYPE C2 IS INTEGER RANGE -8 .. 1;
     SUBTYPE D1 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D2 IS INTEGER RANGE -8 .. IDENT_INT (1);
     TYPE TC1 IS ARRAY (1 .. 2) OF C1;
     TYPE TC2 IS ARRAY (1 .. 2) OF C2;
     TYPE TD1 IS ARRAY (1 .. 2) OF D1;
     TYPE TD2 IS ARRAY (1 .. 2) OF D2;
     X : ARR (1 .. 3) := (7, 8, 9);
     X4 : ARR (1 .. 4) := (OTHERS => 0);
     X0 : ARR (IDENT_INT (1) .. IDENT_INT (0));
     MX : M (2 .. 3, 1 .. 3) := ((1, 2, 3), (4, 5, 6));
     MY : M (1 .. 2, 1 .. 2) := ((1, 2), (3, 4));
     MN : M (1 .. 0, 1 .. 5);
     XC1 : TC1 := (0, -1);
     XD1 : TD1 := (0, 1);
     Y : A10;
     N : INTEGER := 0;
     PROCEDURE P (V : ARR; F, L : INTEGER) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES" & INTEGER'IMAGE (V'FIRST)); END IF;
          IF V'LENGTH = 3 AND THEN V (F) /= 7 AND THEN V (F) /= 11 THEN FAILED ("VALEUR" & INTEGER'IMAGE (V (F))); END IF;
          N := N + 1;
     END P;
     PROCEDURE Q (V : CT) IS BEGIN IF V'FIRST /= 1 OR V (3) /= 9 THEN FAILED ("CT"); END IF; N := N + 1; END Q;
     PROCEDURE PM (V : M; F1, F2 : INTEGER) IS
     BEGIN
          IF V'FIRST (1) /= F1 OR V'FIRST (2) /= F2 THEN FAILED ("BORNES M"); END IF;
          IF V'LENGTH (1) > 0 AND THEN V (F1 + 1, F2 + 2) /= 6 THEN FAILED ("VALEUR M"); END IF;
          N := N + 1;
     END PM;
     PROCEDURE PTC2 (V : TC2) IS BEGIN N := N + 1; END PTC2;
     PROCEDURE PTD2 (V : TD2) IS BEGIN IF V (2) /= 1 THEN FAILED ("TD2"); END IF; N := N + 1; END PTD2;
     PROCEDURE INC (V : IN OUT A10) IS
     BEGIN
          IF V'FIRST /= 10 THEN FAILED ("IN OUT BORNES"); END IF;
          V (11) := V (11) + 100;
          N := N + 1;
     END INC;
     FUNCTION F RETURN ARR IS
          R : ARR (IDENT_INT (21) .. IDENT_INT (23)) := (11, 12, 13);
     BEGIN
          RETURN R;
     END F;
     PROCEDURE ERREUR (MSG : STRING) IS BEGIN FAILED ("PAS DE CONSTRAINT_ERROR : " & MSG); END ERREUR;
BEGIN
     TEST ("CONVC1", "CONVERSION VERS UN SOUS-TYPE TABLEAU CONTRAINT (LRM 4.6) : GLISSEMENT ET CONTROLES");
     BEGIN P (A10 (X4), 10, 12); ERREUR ("LONGUEUR"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (AD (X4), 5, 7); ERREUR ("LONGUEUR, SOUS-TYPE DYNAMIQUE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M23 (MY), 1, 4); ERREUR ("LONGUEUR 2 DIMENSIONS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (A0 (X), 5, 4); ERREUR ("CIBLE NULLE, OPERANDE NON NUL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (A10 (X0), 10, 12); ERREUR ("OPERANDE NUL, CIBLE NON NULLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTC2 (TC2 (XC1)); ERREUR ("COMPOSANTS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF N /= 0 THEN FAILED ("CORPS EXECUTE SANS CONTROLE"); END IF;
     P (A10 (X), 10, 12);
     P (AD (X), 5, 7);
     P (A10 (F), 10, 12);
     Q (CT (X));
     PM (M23 (MX), 1, 4);
     P (A0 (X0), 5, 4);
     PM (M03 (MN), 1, 1);
     PTD2 (TD2 (XD1));
     Y := A10 (X);
     IF Y (10) /= 7 OR Y (12) /= 9 THEN FAILED ("AFFECTATION"); END IF;
     INC (A10 (X));
     IF X (2) /= 108 THEN FAILED ("IN OUT : X (2) =" & INTEGER'IMAGE (X (2))); END IF;
     IF N /= 9 THEN FAILED ("CONVERSIONS LICITES :" & INTEGER'IMAGE (N)); END IF;
     RESULT;
END CONVC1;
```

## eqvar1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE EQVAR1 IS
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE R (D : PETIT := 2; E : INTEGER := 1) IS
          RECORD
               C : CHARACTER := 'C';
               CASE E IS
                    WHEN 1 =>
                         S1 : STRING (1 .. D) := (1 .. D => 'X');
                    WHEN 2 .. 4 =>
                         S2 : INTEGER := 0;
                         CASE D IS
                              WHEN 0 | 1 => T1 : BOOLEAN := TRUE;
                              WHEN OTHERS => T2 : STRING (1 .. D) := (1 .. D => 'Y');
                         END CASE;
                    WHEN OTHERS =>
                         NULL;
               END CASE;
          END RECORD;
     TYPE V3 IS ARRAY (1 .. 3) OF INTEGER;
     TYPE S (K : INTEGER := 0) IS
          RECORD
               CASE K IS
                    WHEN 0 .. 9 => A : V3 := (1, 2, 3);
                    WHEN OTHERS => B : CHARACTER := 'B';
               END CASE;
          END RECORD;
     X1 : R (3, 1) := (3, 1, 'C', "ABC");
     Y1 : R (3, 1) := (3, 1, 'C', "ABC");
     Z1 : R (IDENT_INT (3), 1) := (3, 1, 'C', "ABD");
     X2 : R (4, 3) := (4, 3, 'C', 7, "WXYZ");
     Y2 : R (4, 3);
     X3 : R (1, 2) := (1, 2, 'C', 5, FALSE);
     X4 : R (5, 9);
     Y4 : R (5, 9);
     M  : R;
     SA : S (5) := (5, (4, 5, 6));
     SB : S (5) := (5, (4, 5, 6));
     SC : S (12) := (12, 'Q');
BEGIN
     TEST ("EQVAR1", "EGALITE DE RECORDS A VARIANTES, DYNAMIQUES ET STATIQUES (LRM 4.5.2)");
     IF X1 /= Y1 THEN FAILED ("X1 /= Y1"); END IF;
     IF X1 = Z1 THEN FAILED ("X1 = Z1"); END IF;
     IF X1 /= (3, 1, 'C', "ABC") THEN FAILED ("X1 /= AGREGAT"); END IF;
     Y2 := (4, 3, 'C', 7, "WXYZ");
     IF X2 /= Y2 THEN FAILED ("X2 /= Y2 (INTERVALLE, VARIANTE IMBRIQUEE)"); END IF;
     Y2.T2 (IDENT_INT (2)) := 'Q';
     IF X2 = Y2 THEN FAILED ("X2 = Y2 APRES MODIFICATION DE T2"); END IF;
     IF X3 /= (1, 2, 'C', 5, FALSE) OR X3 = (1, 2, 'C', 5, TRUE) THEN FAILED ("X3 : T1"); END IF;
     IF X4 /= Y4 THEN FAILED ("X4 /= Y4 (OTHERS => NULL)"); END IF;
     Y4.C := 'D';
     IF X4 = Y4 THEN FAILED ("X4 = Y4 APRES MODIFICATION DE C"); END IF;
     M := X2;
     IF M /= X2 OR M = X1 THEN FAILED ("M := X2"); END IF;
     M := (3, 1, 'C', "ABC");
     IF M /= X1 OR M = Z1 THEN FAILED ("M := AGREGAT"); END IF;
     IF SA /= SB THEN FAILED ("SA /= SB (CHAMP TABLEAU)"); END IF;
     SB.A (IDENT_INT (3)) := 0;
     IF SA = SB THEN FAILED ("SA = SB APRES MODIFICATION"); END IF;
     IF SC /= (12, 'Q') OR SC = (12, 'R') THEN FAILED ("SC"); END IF;
     RESULT;
END EQVAR1;
```

## defvar1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DEFVAR1 IS
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE R (D : PETIT := 2; E : INTEGER := 1) IS
          RECORD
               C : CHARACTER := 'C';
               CASE E IS
                    WHEN 1 =>
                         S1 : STRING (1 .. D) := (1 .. D => 'X');
                    WHEN 2 .. 4 =>
                         S2 : INTEGER := 7;
                         CASE D IS
                              WHEN 0 | 1 => T1 : BOOLEAN := TRUE;
                              WHEN OTHERS => T2 : STRING (1 .. D) := (1 .. D => 'Y');
                         END CASE;
                    WHEN OTHERS =>
                         N : INTEGER := 99;
               END CASE;
          END RECORD;
     TYPE V3 IS ARRAY (1 .. 3) OF INTEGER;
     TYPE S (K : INTEGER := 0) IS
          RECORD
               CASE K IS
                    WHEN 0 .. 9 => A : V3 := (1, 2, 3);
                    WHEN OTHERS => B : CHARACTER := 'B';
               END CASE;
          END RECORD;
     M  : R;
     P  : R (IDENT_INT (3), IDENT_INT (1));
     Q  : R (IDENT_INT (4), 3);
     Q1 : R (1, IDENT_INT (2));
     W  : R (5, IDENT_INT (9));
     SA : S;
     SB : S (IDENT_INT (12));
BEGIN
     TEST ("DEFVAR1", "VALEURS PAR DEFAUT DES COMPOSANTS DE VARIANTE (LRM 3.7.2)");
     IF M.C /= 'C' OR M.S1 /= "XX" THEN FAILED ("M : S1 /= ""XX"""); END IF;
     IF P.S1 /= "XXX" THEN FAILED ("P : S1 /= ""XXX"""); END IF;
     IF Q.S2 /= 7 OR Q.T2 /= "YYYY" THEN FAILED ("Q : VARIANTE IMBRIQUEE T2"); END IF;
     IF Q1.S2 /= 7 OR NOT Q1.T1 THEN FAILED ("Q1 : VARIANTE IMBRIQUEE T1"); END IF;
     IF W.N /= 99 THEN FAILED ("W : OTHERS => N /= 99"); END IF;
     IF SA.A /= (1, 2, 3) THEN FAILED ("SA : A /= (1, 2, 3)"); END IF;
     IF SB.B /= 'B' THEN FAILED ("SB : B /= 'B'"); END IF;
     RESULT;
END DEFVAR1;
```

## defvar2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DEFVAR2 IS
     TYPE R (E : INTEGER := 1) IS
          RECORD
               C : CHARACTER := 'C';
               CASE E IS
                    WHEN 1 => N : INTEGER := 5;
                    WHEN 2 .. 5 => M : INTEGER := 6;
                    WHEN OTHERS => NULL;
               END CASE;
          END RECORD;
     TYPE SANS IS
          RECORD
               I : INTEGER := 11;
          END RECORD;
     TYPE O (K : INTEGER := 3) IS
          RECORD
               X : R;
               Y : R (K);
               Z : SANS;
          END RECORD;
     TYPE DEUX IS
          RECORD
               P : O;
               Q : O (1);
          END RECORD;
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE DYN (L : PETIT := 2) IS
          RECORD
               S : STRING (1 .. L) := (1 .. L => 'D');
               T : INTEGER := 7;
          END RECORD;
     TYPE AR IS ACCESS R;
     TYPE AO IS ACCESS O;
     TYPE AD IS ACCESS DYN;
     V : O;
     W : DEUX;
     P1 : AR := NEW R;
     P2 : AR := NEW R (IDENT_INT (4));
     P3 : AO := NEW O (IDENT_INT (2));
     P4 : AD := NEW DYN (IDENT_INT (3));
     P5 : AD := NEW DYN;
BEGIN
     TEST ("DEFVAR2", "VALEURS IMPLICITES DES COMPOSANTS RECORDS ET DES OBJETS ALLOUES (LRM 3.2.1, 4.8)");
     IF V.X.E /= 1 OR V.X.C /= 'C' OR V.X.N /= 5 THEN FAILED ("V.X"); END IF;
     IF V.Y.E /= 3 OR V.Y.C /= 'C' OR V.Y.M /= 6 THEN FAILED ("V.Y (CONTRAINTE PAR K)"); END IF;
     IF V.Z.I /= 11 THEN FAILED ("V.Z"); END IF;
     IF W.P.K /= 3 OR W.P.Y.M /= 6 OR W.P.X.N /= 5 OR W.P.Z.I /= 11 THEN FAILED ("W.P"); END IF;
     IF W.Q.K /= 1 OR W.Q.Y.N /= 5 THEN FAILED ("W.Q"); END IF;
     IF P1.C /= 'C' OR P1.N /= 5 THEN FAILED ("P1 : NEW R"); END IF;
     IF P2.E /= 4 OR P2.M /= 6 THEN FAILED ("P2 : NEW R (4)"); END IF;
     IF P3.K /= 2 OR P3.Y.M /= 6 OR P3.X.N /= 5 OR P3.Z.I /= 11 THEN FAILED ("P3 : NEW O (2)"); END IF;
     IF P4.S /= "DDD" OR P4.T /= 7 THEN FAILED ("P4 : NEW DYN (3)"); END IF;
     IF P5.S /= "DD" OR P5.T /= 7 THEN FAILED ("P5 : NEW DYN"); END IF;
     RESULT;
END DEFVAR2;
```

## defarr1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE DEFARR1 IS
     TYPE R IS RECORD C : CHARACTER := 'C'; N : INTEGER := 5; END RECORD;
     TYPE V (E : INTEGER := 1) IS
          RECORD
               CASE E IS
                    WHEN 1 => M : INTEGER := 6;
                    WHEN OTHERS => Q : CHARACTER := 'Q';
               END CASE;
          END RECORD;
     SUBTYPE V3 IS V (IDENT_INT (3));
     TYPE A IS ARRAY (1 .. 3) OF R;
     TYPE AV IS ARRAY (1 .. 2) OF V;
     TYPE AV3 IS ARRAY (1 .. 2) OF V3;
     TYPE AA IS ARRAY (1 .. 2) OF A;
     TYPE M IS ARRAY (1 .. 2, 1 .. 3) OF R;
     TYPE ACC IS ACCESS INTEGER;
     TYPE TACC IS ARRAY (1 .. 2) OF ACC;
     TYPE ENC IS RECORD X : INTEGER := 1; T : A; END RECORD;
     TYPE PA IS ACCESS A;
     X1 : A;
     X2 : AV;
     X3 : AV3;
     X4 : AA;
     X5 : M;
     X6 : TACC;
     X7 : ENC;
     X8 : ARRAY (IDENT_INT (1) .. IDENT_INT (4)) OF R;
     P  : PA := NEW A;
BEGIN
     TEST ("DEFARR1", "VALEURS IMPLICITES DES COMPOSANTS DE TABLEAUX (LRM 3.2.1, 4.8)");
     IF X1 (1).C /= 'C' OR X1 (3).N /= 5 THEN FAILED ("X1"); END IF;
     IF X2 (1).E /= 1 OR X2 (2).M /= 6 THEN FAILED ("X2 : DISCRIMINANTS PAR DEFAUT"); END IF;
     IF X3 (1).E /= 3 OR X3 (2).Q /= 'Q' THEN FAILED ("X3 : SOUS-TYPE CONTRAINT"); END IF;
     IF X4 (2) (3).N /= 5 OR X4 (1) (1).C /= 'C' THEN FAILED ("X4 : TABLEAU DE TABLEAUX"); END IF;
     IF X5 (2, 3).N /= 5 OR X5 (1, 2).C /= 'C' THEN FAILED ("X5 : DEUX DIMENSIONS"); END IF;
     IF X6 (1) /= NULL OR X6 (2) /= NULL THEN FAILED ("X6 : ACCES NULS"); END IF;
     IF X7.X /= 1 OR X7.T (3).N /= 5 THEN FAILED ("X7 : COMPOSANT TABLEAU"); END IF;
     IF X8 (4).N /= 5 OR X8 (1).C /= 'C' THEN FAILED ("X8 : BORNES DYNAMIQUES"); END IF;
     IF P (2).N /= 5 OR P (3).C /= 'C' THEN FAILED ("P : NEW A"); END IF;
     RESULT;
END DEFARR1;
```

## tabdyn1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE TABDYN1 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE MY_ARR IS ARRAY (SM RANGE <>) OF INTEGER;
     TYPE CONS (D : INTEGER) IS
          RECORD
               N : INTEGER := 7;
               S : STRING (1 .. D);
          END RECORD;
     TYPE MUT (L : SM := 2) IS
          RECORD
               T : STRING (1 .. L) := (1 .. L => 'M');
               K : INTEGER := 3;
          END RECORD;
     TYPE TC IS ARRAY (1 .. 4) OF CONS (3);
     TYPE TCD IS ARRAY (1 .. 3) OF CONS (IDENT_INT (2));
     TYPE TM IS ARRAY (1 .. 3) OF MUT;
     TYPE PTC IS ACCESS TC;
     A : TC;
     B : TCD;
     M : TM;
     P : PTC := NEW TC;
     R : CONS (3);
     N : INTEGER := 0;
BEGIN
     TEST ("TABDYN1", "TABLEAUX DE RECORDS DYNAMIQUES : OBJETS, INDEXATION, SELECTION, AFFECTATION");
     IF A (1).D /= 3 OR A (4).D /= 3 OR A (2).N /= 7 OR A (3).S'LENGTH /= 3 THEN FAILED ("A : GABARIT"); END IF;
     A (2).S := "XYZ";
     A (3).S (2) := 'Q';
     IF A (2).S /= "XYZ" OR A (3).S (2) /= 'Q' OR A (1).N /= 7 THEN FAILED ("A : SELECTION"); END IF;
     R.N := 9;  R.S := "RST";
     A (4) := R;
     IF A (4).N /= 9 OR A (4).S /= "RST" OR A (2).S /= "XYZ" THEN FAILED ("A (4) := R"); END IF;
     R := A (2);
     IF R.S /= "XYZ" THEN FAILED ("R := A (2)"); END IF;
     IF B (3).D /= 2 OR B (1).S'LAST /= 2 THEN FAILED ("B : CONTRAINTE DYNAMIQUE"); END IF;
     IF M (1).L /= 2 OR M (2).T /= "MM" OR M (3).K /= 3 THEN FAILED ("M : DEFAUTS"); END IF;
     M (2) := (5, "ABCDE", 4);
     IF M (2).L /= 5 OR M (2).T /= "ABCDE" OR M (3).T /= "MM" OR M (1).K /= 3 THEN FAILED ("M (2) := AGREGAT"); END IF;
     IF P (2).D /= 3 OR P (4).N /= 7 THEN FAILED ("P : NEW TC"); END IF;
     FOR I IN A'RANGE LOOP N := N + A (I).S'LENGTH; END LOOP;
     IF N /= 12 THEN FAILED ("BOUCLE"); END IF;
     BEGIN
          A (1) := (4, 1, "ABCD");
          FAILED ("PAS DE CONSTRAINT_ERROR");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               TYPE TX IS ARRAY (1 .. 2) OF CONS (IDENT_INT (11));
               SUBTYPE S2 IS INTEGER RANGE 1 .. 2;
          BEGIN
               NULL;
          END;
     EXCEPTION WHEN OTHERS => FAILED ("CONS (11) : EXCEPTION INATTENDUE");
     END;
     RESULT;
END TABDYN1;
```

## tabdyn2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE TABDYN2 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE MY_ARR IS ARRAY (SM RANGE <>) OF INTEGER;
     NB : INTEGER := 0;
     FUNCTION F (X : INTEGER) RETURN INTEGER IS
     BEGIN
          NB := NB + 1;
          RETURN X;
     END F;
BEGIN
     TEST ("TABDYN2", "TABLEAUX DE RECORDS DYNAMIQUES : MOMENT DES CONTROLES (LRM 3.6.1, 3.7.2)");
     DECLARE
          TYPE CONS (D : INTEGER) IS RECORD C : MY_ARR (D .. 5); END RECORD;
     BEGIN
          BEGIN
               DECLARE
                    TYPE TA IS ARRAY (1 .. 3) OF CONS (IDENT_INT (0));
               BEGIN
                    FAILED ("CONTRAINT : PAS DE CONTROLE AU TYPE");
               END;
          EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
          END;
          DECLARE
               TYPE TB IS ARRAY (1 .. 3) OF CONS (IDENT_INT (2));
               X : TB;
          BEGIN
               IF X (3).C'FIRST /= 2 OR X (1).C'LENGTH /= 4 THEN FAILED ("TB"); END IF;
          END;
     END;
     DECLARE
          TYPE MUT (D : INTEGER := IDENT_INT (0)) IS RECORD C : MY_ARR (D .. 5); END RECORD;
          TYPE TM IS ARRAY (1 .. 2) OF MUT;
     BEGIN
          BEGIN
               DECLARE
                    Y : TM;
               BEGIN
                    FAILED ("NON CONTRAINT : PAS DE CONTROLE A L'OBJET");
               END;
          EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
          END;
     EXCEPTION WHEN OTHERS => FAILED ("NON CONTRAINT : CONTROLE AU TYPE (TROP TOT)");
     END;
     DECLARE
          TYPE MUT2 (D : SM := F (3)) IS RECORD C : MY_ARR (1 .. D); END RECORD;
          TYPE TM2 IS ARRAY (1 .. 4) OF MUT2;
          Z : TM2;
     BEGIN
          IF Z (4).D /= 3 OR Z (2).C'LAST /= 3 THEN FAILED ("Z"); END IF;
          Z (2) := (10, (1 .. 10 => 1));
          IF Z (2).C'LAST /= 10 OR Z (3).D /= 3 OR Z (2).C (10) /= 1 THEN FAILED ("Z (2) MUTABLE"); END IF;
     END;
     RESULT;
END TABDYN2;
```

## tabdyn3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE TABDYN3 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE CONS (D : INTEGER) IS
          RECORD
               N : INTEGER := 7;
               S : STRING (1 .. D);
          END RECORD;
     SUBTYPE SUBINT IS INTEGER RANGE 1 .. 5;
     TYPE REC (DISC : SUBINT := 1) IS
          RECORD
               COMP : STRING (IDENT_INT (3) .. DISC);
          END RECORD;
     TYPE TC IS ARRAY (1 .. 3) OF CONS (2);
     TYPE TR IS ARRAY (1 .. 3) OF REC;
     A, B : TC;
     C : TC := (OTHERS => (2, 4, "OO"));
     R1, R2 : TR;
     E : CONS (2) := (2, 9, "EE");
BEGIN
     TEST ("TABDYN3", "TABLEAUX DE RECORDS DYNAMIQUES : EGALITE, AGREGATS");
     IF A /= B THEN FAILED ("A /= B (DEFAUTS)"); END IF;
     A (2).S := "XY";
     IF A = B THEN FAILED ("A = B APRES MODIFICATION"); END IF;
     B (2).S := "XY";
     IF A /= B THEN FAILED ("A /= B APRES MODIFICATION"); END IF;
     IF C (3).S /= "OO" OR C (1).N /= 4 THEN FAILED ("C : OTHERS"); END IF;
     A := (1 => (2, 1, "AA"), 2 => E, 3 => (2, 3, "CC"));
     IF A (1).S /= "AA" OR A (2).N /= 9 OR A (3).S /= "CC" THEN FAILED ("A : NOMME"); END IF;
     B := ((2, 1, "AA"), E, (2, 3, "CC"));
     IF A /= B THEN FAILED ("B : POSITIONNEL"); END IF;
     IF B /= ((2, 1, "AA"), (2, 9, "EE"), (2, 3, "CC")) THEN FAILED ("B /= AGREGAT"); END IF;
     IF B = (1 .. 3 => (2, 1, "AA")) THEN FAILED ("B = AGREGAT DIFFERENT"); END IF;
     B := (2 .. 4 => (2, 5, "GG"));
     IF B (1).S /= "GG" OR B (3).N /= 5 THEN FAILED ("B : GLISSEMENT"); END IF;
     BEGIN
          B := (1 .. 2 => (2, 5, "GG"));
          FAILED ("LONGUEUR : PAS DE CONSTRAINT_ERROR");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          B := (OTHERS => (IDENT_INT (3), 5, "GGG"));
          FAILED ("DISCRIMINANT : PAS DE CONSTRAINT_ERROR");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF R1 /= R2 THEN FAILED ("R1 /= R2 (NULS)"); END IF;
     R1 (2) := (5, "ABC");
     IF R1 = R2 THEN FAILED ("R1 = R2"); END IF;
     R2 (2) := (5, "ABD");
     IF R1 = R2 THEN FAILED ("R1 = R2 (DERNIER)"); END IF;
     R2 (2) := (4, "AB");
     IF R1 = R2 THEN FAILED ("R1 = R2 (LONGUEURS)"); END IF;
     R1 (2) := (4, "AB");
     IF R1 /= R2 THEN FAILED ("R1 /= R2 (MUTABLES, QUEUE DIFFERENTE)"); END IF;
     R1 := (OTHERS => (5, "XYZ"));
     IF R1 (3).DISC /= 5 OR R1 (1).COMP /= "XYZ" THEN FAILED ("R1 : OTHERS MUTABLE"); END IF;
     RESULT;
END TABDYN3;
```

## concat1.ada

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE CONCAT1 IS
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     SUBTYPE CLAIR IS COULEUR RANGE VERT .. BLEU;
     S5 : STRING (3 .. 7) := "ABCDE";
     VIDE : STRING (5 .. 4);
     C : CHARACTER := 'Z';
     X : CLAIR := VERT;
     L : POSITIVE;
     FUNCTION F (N : NATURAL) RETURN STRING IS
     BEGIN
          IF N = 0 THEN RETURN ""; END IF;
          RETURN F (N - 1) & CHARACTER'VAL (CHARACTER'POS ('0') + N);
     END F;
     PACKAGE CIO IS NEW ENUMERATION_IO (CLAIR);
BEGIN
     TEST ("CONCAT1", "CONCATENATION HORS LIGNE (STANDARD.CONCAT_STRING), ENUMERATION_IO D'UN SOUS-TYPE");
     DECLARE
          R : CONSTANT STRING := S5 & "FG";
     BEGIN
          IF R'FIRST /= 1 OR R'LAST /= 7 OR R /= "ABCDEFG" THEN FAILED ("S5 & ""FG"""); END IF;
     END;
     IF C & S5 /= "ZABCDE" OR S5 & C /= "ABCDEZ" OR C & C /= "ZZ" THEN FAILED ("CARACTERES"); END IF;
     DECLARE
          V2 : CONSTANT STRING := VIDE & S5;
     BEGIN
          IF VIDE & VIDE /= "" OR V2'LENGTH /= 5 OR V2'FIRST /= 1 OR S5 & VIDE /= "ABCDE" THEN FAILED ("CHAINES VIDES"); END IF;
     END;
     IF "A" & "B" & "C" & S5 /= "ABCABCDE" THEN FAILED ("CHAINE DE CONCATENATIONS"); END IF;
     IF F (IDENT_INT (5)) /= "12345" THEN FAILED ("RECURSION : " & F (5)); END IF;
     FOR I IN 1 .. 200 LOOP
          DECLARE
               B : CONSTANT STRING := S5 & INTEGER'IMAGE (I);
          BEGIN
               IF B'LENGTH /= 5 + INTEGER'IMAGE (I)'LENGTH OR B (1 .. 5) /= "ABCDE" THEN FAILED ("BOUCLE"); END IF;
          END;
     END LOOP;
     CIO.GET ("BLEU", X, L);
     IF X /= BLEU OR L /= 4 THEN FAILED ("GET BLEU"); END IF;
     BEGIN
          CIO.GET ("NOIR", X, L);
          FAILED ("GET NOIR : PAS DE DATA_ERROR");
     EXCEPTION
          WHEN DATA_ERROR => NULL;
          WHEN OTHERS => FAILED ("GET NOIR : AUTRE EXCEPTION");
     END;
     IF X /= BLEU THEN FAILED ("X MODIFIE"); END IF;
     RESULT;
END CONCAT1;
```

## bornes1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE BORNES1 IS
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     SUBTYPE ST IS STRING (3 .. 7);
     T3 : STRING (1 .. IDENT_INT (3)) := "ABC";
     T5 : STRING (1 .. 5) := "ABCDE";
     S5 : STRING (3 .. 7) := "ABCDE";
     S6 : STRING (IDENT_INT (3) .. 7) := "ABCDE";
     C8 : CONSTANT STRING (3 .. 7) := "ABCDE";
     S9 : ST := "ABCDE";
     S10 : STRING (2 .. 6) := T5;
     S11 : STRING (4 .. 6) := T5 (IDENT_INT (2) .. 4);
     A1 : ARR (5 .. 7) := (1, 2, 3);
     B1 : ARR (IDENT_INT (11) .. 13) := A1;
     N : INTEGER := 0;
     FUNCTION F (L : INTEGER) RETURN STRING IS BEGIN RETURN T5 (1 .. L); END F;
     PROCEDURE P IS
          S : STRING := "ABC";
          K : CONSTANT STRING := "XYZ";
     BEGIN
          IF S /= "ABC" OR K /= "XYZ" OR S'FIRST /= 1 THEN FAILED ("LITTERAL MODIFIE"); END IF;
          S (1) := 'Z';
          N := N + 1;
     END P;
     PROCEDURE Q (X : IN OUT STRING) IS BEGIN X := "PQR"; END Q;
     PROCEDURE CE (NOM : STRING) IS BEGIN FAILED ("PAS DE CONSTRAINT_ERROR : " & NOM); END CE;
BEGIN
     TEST ("BORNES1", "OBJET TABLEAU CONTRAINT INITIALISE OU AFFECTE : BORNES, LONGUEURS (LRM 3.2.1, 5.2.1)");
     IF S5'FIRST /= 3 OR S5'LAST /= 7 OR S5 (3) /= 'A' OR S5 (7) /= 'E' THEN FAILED ("S5"); END IF;
     IF S6'FIRST /= 3 OR S6 (7) /= 'E' THEN FAILED ("S6 : BORNE DYNAMIQUE"); END IF;
     IF C8'FIRST /= 3 OR C8 (3) /= 'A' OR C8 (7) /= 'E' THEN FAILED ("C8 : CONSTANTE"); END IF;
     IF S9'FIRST /= 3 OR S9 (5) /= 'C' THEN FAILED ("S9 : SOUS-TYPE NOMME"); END IF;
     IF S10'FIRST /= 2 OR S10 (2) /= 'A' OR S10 (6) /= 'E' THEN FAILED ("S10 : OBJET"); END IF;
     IF S11'FIRST /= 4 OR S11 /= "BCD" THEN FAILED ("S11 : TRANCHE"); END IF;
     IF B1'FIRST /= 11 OR B1 (13) /= 3 THEN FAILED ("B1 : TABLEAU D'ENTIERS"); END IF;
     P; P;
     IF N /= 2 THEN FAILED ("P"); END IF;
     DECLARE S : STRING (2 .. 6) := F (5);
     BEGIN IF S'FIRST /= 2 OR S (2) /= 'A' OR S (6) /= 'E' THEN FAILED ("APPEL : GLISSEMENT"); END IF;
     END;
     BEGIN DECLARE S : STRING (1 .. 5) := "ABC"; BEGIN CE ("INIT LITTERAL"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN DECLARE S : STRING (1 .. IDENT_INT (5)) := "ABC"; BEGIN CE ("INIT LITTERAL, BORNE DYNAMIQUE"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN DECLARE S : STRING (1 .. 5) := T3; BEGIN CE ("INIT OBJET"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN DECLARE S : STRING (1 .. 5) := T5 (1 .. IDENT_INT (3)); BEGIN CE ("INIT TRANCHE"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN DECLARE S : STRING (1 .. 5) := F (3); BEGIN CE ("INIT APPEL"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     DECLARE
          S : STRING (1 .. 5) := "-----";
          MA : M (1 .. 2, 1 .. 3) := ((1, 2, 3), (4, 5, 6));
          MB : M (1 .. 3, 1 .. 2) := ((1, 2), (3, 4), (5, 6));
          MC : M (5 .. 6, 0 .. 2);
          N1 : M (1 .. 0, 1 .. 3);
          N2 : M (1 .. 0, 1 .. IDENT_INT (4));
     BEGIN
          BEGIN S := T3; CE ("AFFECTATION OBJET"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          BEGIN S := F (3); CE ("AFFECTATION APPEL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          BEGIN S := T5 (1 .. IDENT_INT (3)); CE ("AFFECTATION TRANCHE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          BEGIN Q (S); CE ("AFFECTATION FORMEL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          IF S /= "-----" THEN FAILED ("S MODIFIE MALGRE LES CONTROLES"); END IF;
          S := F (5);
          IF S /= "ABCDE" THEN FAILED ("S := F (5)"); END IF;
          Q (S (2 .. 4));
          IF S /= "APQRE" THEN FAILED ("Q (TRANCHE)"); END IF;
          BEGIN MA := MB; CE ("2 DIMENSIONS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
          MC := MA;
          IF MC (5, 0) /= 1 OR MC (6, 2) /= 6 THEN FAILED ("MC := MA : GLISSEMENT"); END IF;
          N1 := N2;
     EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("CONSTRAINT_ERROR INATTENDUE");
     END;
     RESULT;
END BORNES1;
```

## recdyn1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RECDYN1 IS
     SUBTYPE SM IS INTEGER RANGE 0 .. 10;
     TYPE CONS (D : SM) IS
          RECORD
               N : INTEGER := 7;
               S : STRING (1 .. D);
          END RECORD;
     TYPE ENC (L : SM) IS
          RECORD
               A : INTEGER := 1;
               B : CONS (L);
               C : CHARACTER := 'C';
               E : CONS (2);
               F : INTEGER := 9;
          END RECORD;
     TYPE ENC2 (K : SM) IS
          RECORD
               G : ENC (K);
               H : INTEGER := 4;
          END RECORD;
     TYPE ENC3 (L : INTEGER) IS
          RECORD
               B : CONS (L);
          END RECORD;
     TYPE AE IS ACCESS ENC;
     X : ENC (3);
     Y : ENC (IDENT_INT (3));
     Z : ENC (IDENT_INT (4));
     W : ENC2 (2);
     P : AE := NEW ENC (IDENT_INT (5));
     FUNCTION LONG (R : CONS) RETURN INTEGER IS BEGIN RETURN R.S'LENGTH; END LONG;
BEGIN
     TEST ("RECDYN1", "COMPOSANT RECORD DYNAMIQUE CONTRAINT DANS UN RECORD");
     IF X.A /= 1 OR X.B.D /= 3 OR X.B.N /= 7 OR X.B.S'LENGTH /= 3 OR X.C /= 'C' THEN FAILED ("X : B"); END IF;
     IF X.E.D /= 2 OR X.E.N /= 7 OR X.E.S'LAST /= 2 OR X.F /= 9 THEN FAILED ("X : E"); END IF;
     X.B.S := "ABC";  X.E.S := "XY";  X.B.N := 8;
     IF X.B.S /= "ABC" OR X.E.S /= "XY" OR X.B.N /= 8 OR X.F /= 9 OR X.C /= 'C' THEN FAILED ("X : SELECTION"); END IF;
     IF LONG (X.B) /= 3 OR LONG (X.E) /= 2 THEN FAILED ("PARAMETRE"); END IF;
     IF Z.B.D /= 4 OR Z.B.S'LENGTH /= 4 OR Z.F /= 9 THEN FAILED ("Z"); END IF;
     Y := X;
     IF Y.B.S /= "ABC" OR Y.E.S /= "XY" OR Y.B.N /= 8 THEN FAILED ("Y := X"); END IF;
     IF Y /= X THEN FAILED ("Y /= X"); END IF;
     Y.E.S (1) := 'Q';
     IF Y = X THEN FAILED ("Y = X APRES MODIFICATION"); END IF;
     Y := (3, 2, (3, 5, "PQR"), 'D', (2, 6, "MN"), 8);
     IF Y.A /= 2 OR Y.B.S /= "PQR" OR Y.B.N /= 5 OR Y.C /= 'D' OR Y.E.S /= "MN" OR Y.F /= 8 THEN FAILED ("Y := AGREGAT"); END IF;
     IF Y /= (3, 2, (3, 5, "PQR"), 'D', (2, 6, "MN"), 8) THEN FAILED ("Y /= AGREGAT"); END IF;
     X.B := (3, 1, "LMN");
     IF X.B.S /= "LMN" OR X.B.N /= 1 OR X.E.S /= "XY" THEN FAILED ("X.B := AGREGAT"); END IF;
     BEGIN Z.B := X.B; FAILED ("Z.B := X.B : PAS DE CONSTRAINT_ERROR"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF W.G.L /= 2 OR W.G.B.S'LENGTH /= 2 OR W.H /= 4 OR W.G.E.N /= 7 THEN FAILED ("W : IMBRICATION"); END IF;
     W.G.B.S := "QR";
     IF W.G.B.S /= "QR" OR W.G.F /= 9 THEN FAILED ("W.G.B.S"); END IF;
     IF P.B.S'LENGTH /= 5 OR P.E.N /= 7 OR P.F /= 9 THEN FAILED ("P : ALLOCATEUR"); END IF;
     BEGIN
          DECLARE V : ENC3 (IDENT_INT (11)); BEGIN FAILED ("V : PAS DE CONSTRAINT_ERROR"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END RECDYN1;
```

## recdyn2.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RECDYN2 IS
     SUBTYPE SM IS INTEGER RANGE 1 .. 10;
     TYPE ARR IS ARRAY (SM RANGE <>) OF INTEGER;
     TYPE CONS (D : SM) IS
          RECORD
               S : STRING (1 .. D);
          END RECORD;
     TYPE DEF (L : SM) IS
          RECORD
               B : CONS (L) := (L, (1 .. L => 'D'));
               K : INTEGER := 5;
          END RECORD;
     TYPE VAR (V : SM) IS
          RECORD
               CASE V IS
                    WHEN 1 .. 3 => P : CONS (V);
                    WHEN OTHERS => Q : INTEGER := 0;
               END CASE;
          END RECORD;
     TYPE R (D : INTEGER) IS RECORD V : INTEGER := 4; END RECORD;
     TYPE N IS NEW R (3);
     TYPE NC IS NEW CONS (4);
     NB : INTEGER := 0;
     X : DEF (3);
     Y : VAR (2);
     Z : VAR (7);
     U : N;
     W : NC;
     FUNCTION F (X : INTEGER) RETURN INTEGER IS BEGIN NB := NB + 1; RETURN X; END F;
     FUNCTION MK (L : SM) RETURN DEF IS
          T : DEF (L);
     BEGIN
          T.K := L;
          RETURN T;
     END MK;
BEGIN
     TEST ("RECDYN2", "COMPOSANT RECORD DYNAMIQUE : DEFAUT, VARIANTE, DERIVES, CONTROLE AU TYPE");
     IF X.B.S /= "DDD" OR X.K /= 5 THEN FAILED ("X : DEFAUT DU COMPOSANT"); END IF;
     IF Y.P.D /= 2 OR Y.P.S'LENGTH /= 2 THEN FAILED ("Y : VARIANTE"); END IF;
     Y.P.S := "YZ";
     IF Y.P.S /= "YZ" THEN FAILED ("Y.P.S"); END IF;
     IF Z.Q /= 0 THEN FAILED ("Z : AUTRE VARIANTE"); END IF;
     IF U.D /= 3 OR U.V /= 4 THEN FAILED ("U : DERIVE STATIQUE"); END IF;
     W.S := "ABCD";
     IF W.D /= 4 OR W.S /= "ABCD" THEN FAILED ("W : DERIVE DYNAMIQUE"); END IF;
     DECLARE
          M : DEF := MK (IDENT_INT (4));
     BEGIN
          IF M.L /= 4 OR M.B.S /= "DDDD" OR M.K /= 4 THEN FAILED ("M : RESULTAT DE FONCTION"); END IF;
     END;
     BEGIN
          DECLARE
               TYPE CA (D : INTEGER) IS RECORD A : ARR (F (0) .. D); END RECORD;
               TYPE ENC IS RECORD C : CA (1); END RECORD;
          BEGIN
               FAILED ("PAS DE CONSTRAINT_ERROR A L'ELABORATION DE ENC");
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF NB /= 1 THEN FAILED ("F EVALUEE" & INTEGER'IMAGE (NB) & " FOIS"); END IF;
     RESULT;
END RECDYN2;
```

## recdyn3.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE RECDYN3 IS
     SUBTYPE SM IS INTEGER RANGE 0 .. 10;
     TYPE CONS (D : SM) IS RECORD S : STRING (1 .. D); END RECORD;
     TYPE ENC (L : SM) IS RECORD A : INTEGER := 1; B : CONS (L); END RECORD;
     TYPE TE IS ARRAY (1 .. 3) OF ENC (2);
     T : TE;
     X : ENC (2);
     PROCEDURE P (C : IN OUT CONS) IS BEGIN C.S (1) := 'P'; END P;
BEGIN
     TEST ("RECDYN3", "TABLEAU, IN OUT, 'CONSTRAINED");
     T (2).B.S := "UV";
     IF T (2).B.S /= "UV" OR T (3).B.D /= 2 OR T (1).A /= 1 THEN FAILED ("T"); END IF;
     X := T (2);
     IF X.B.S /= "UV" THEN FAILED ("X := T (2)"); END IF;
     P (X.B);
     IF X.B.S /= "PV" THEN FAILED ("IN OUT"); END IF;
     IF NOT X.B'CONSTRAINED THEN FAILED ("'CONSTRAINED"); END IF;
     IF T (2).B = X.B THEN FAILED ("EGALITE DE COMPOSANTS"); END IF;
     T (2) := X;
     IF T (2) /= X OR T (2).B.S /= "PV" THEN FAILED ("T (2) := X"); END IF;
     RESULT;
END RECDYN3;
```
