# Lot 20 — conversion réel → entier arrondie (LRM 4.6)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source. Ordre : de haut en bas dans chaque fichier.

**Objet.** La conversion d'un flottant vers un type entier ou d'énumération tronquait (`CVTFI`, troncature vers zéro). LRM 4.6(7) exige l'arrondi au plus proche ; au milieu, l'un ou l'autre est admis. L'expanseur émet maintenant `CVTFIR`, qui existait déjà sur les trois cibles et sous fasmg (x86-64 `cvtsd2si`, AArch64 `fcvtns`, RISC-V `fcvt.l.d … rne` : au plus proche, pair en cas d'égalité). La conversion fixe → entier (`CVTXI`) arrondissait déjà.

**Effet de bord traité.** Dans le runtime, seul `FLOAT_IO.PUT` (version fichier) comptait sur la troncature pour extraire les chiffres. Recensement fait sur le code généré : 6 `CVTFI` dans TEXT_IO, dont 3 dans les `FLOOR_POS` (déjà écrits pour l'arrondi), 1 sur une partie entière exacte (`FIXED_IO.PUT`) et 2 dans `FLOAT_IO.PUT`. Ces 2 reçoivent un plancher explicite. Les sources de TLALOC compilées par gnat avaient déjà la sémantique d'arrondi : T2 rejoint T1m.


## `src/expander/expander-expressions.adb`

### CODE_CONVERSION, bloc INTEGER_TARGET

**Ancre**

```ada
        when DN_INTEGER | DN_ENUMERATION =>
				--------------
				INTEGER_TARGET:
	begin
	  if  SRC_TYPE.TY = DN_FLOAT  then								-- Verifier si la source est flottante (conversion float -> entier)
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "CVTFI" );								-- conversion double IEEE 754 -> entier (troncature)
```

**Bloc à insérer à la place**

```ada
	    PUT_LINE( tab & "CVTFIR" );								-- double -> entier ARRONDI au plus proche (LRM 4.6(7) ; mi-chemin :
										--| pair, admis par 4.6(7)) ; CVTFI tronquait (c46012a..k)
```


## `bin/text_io.adb`

### FLOAT_IO.PUT (FILE, ITEM, FORE, AFT, EXP) — commentaire

**Ancre**

```ada
      -- Arrondir la mantisse au nombre de chiffres demandes.
```

**Bloc à remplacer**

```ada
      -- L'extraction ulterieure des chiffres est volontairement tronquee.
```

**Bloc à insérer à la place**

```ada
      -- L'extraction ulterieure des chiffres est volontairement tronquee : floor(VAL), VAL >= 0.0,
      -- car la conversion Ada INTEGER(VAL) arrondit au plus proche (LRM 4.6(7)).
```

### FLOAT_IO.PUT — chiffre avant le point

**Ancre**

```ada
      -- Chiffre avant le point decimal
      DIGIT := INTEGER( VAL );
```

**Bloc à insérer après l'ancre**

```ada
      if  NUM( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;			-- floor
```

### FLOAT_IO.PUT — chiffres après le point

**Ancre**

```ada
      for  I in 1 .. AFT  loop
        DIGIT := INTEGER( VAL );
```

**Bloc à insérer après l'ancre**

```ada
        if  NUM( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;		-- floor
```


## Témoin

`arrfi1.ada` (à ajouter dans `tests_TLALOC/` et à `tous_temoins.sh`) : conversions de 1.4, 1.6, -1.4, -1.6, 0.49, 2.7 et 7.9, vers `INTEGER`, vers un type entier utilisateur et vers `LONG_INTEGER` ; aller-retour fichier de `FLOAT_IO.PUT` (5 formats, dont la retenue 9.96 → `1.0E+01`). Avant le lot : 6 échecs de conversion, sorties de `PUT` conformes. Après : PASSED.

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

## Validation

| | Référence (lot 19) | Lot 20 |
|---|---|---|
| T1m | 711 | **722** |
| T2 | 714 | **725** |

- Gagnés : c46012a..k (11), sur T1m comme sur T2. Perdus : 0 sur l'un et l'autre. TROU : 147 → 147. L'écart T2 − T1m reste celui des 3 enroulements connus (c45531o/p, c45532o).
- Témoins : les 46 de `tous_temoins.sh` et `arrfi1` passent, avec T1m et avec T2.
- Autocompilation : point fixe T2 = T3 (`cmp` identique). T2 grossit de 488 octets (les deux planchers dans les instances de `FLOAT_IO` liées à TLALOC).
- `bin/ADA__LIB` est à régénérer (TEXT_IO change ; STANDARD ne change pas).
