# Lot 19 — `INTEGER` premier type entier de STANDARD ; `**` flottant à exposant négatif ; `LONG_INTEGER'IMAGE`

*24 novembre 2026. Relatif à l'état après le lot 18. Validé par l'utilisateur : la correction se limite à l'ordre de STANDARD, avec un commentaire (pas de garde dans `pre_fcns`).*

## Contenu

**1. `bin/_standrd.ads` : `INTEGER` déclaré avant `SHORT_INTEGER`.** La génération des opérateurs prédéfinis (`PRE_FCNS.GEN_PREDEFINED_OPERATORS`) prend le **premier** type entier qu'elle rencontre comme type de l'exposant de `"**"` et de l'opérande entier de `fixe * INTEGER`, `INTEGER * fixe` et `fixe / INTEGER` (LRM 4.5.5, 4.5.6). Elle le fait à chaque compilation, au chargement de STANDARD (`fix_with`), dans l'ordre de déclaration. Avec `SHORT_INTEGER` en tête, `INT ** N` (avec `N : INTEGER`) était rejeté par « DESACCORD DE TYPE » ; seuls les littéraux, universels, passaient. C'étaient les 82 rejets de cette clé au rapport du lot 18.

**2. `**` flottant à exposant négatif** (`CODE_DN_BLTN_OPERATOR_ID`). `FEXP` (les trois émetteurs et les macros fasmg) suppose `N >= 0` : avec `N < 0`, la boucle `dec` / `jnz` fait 2**64 tours, d'où un délai dépassé. Défaut ancien (`F ** (-3)` en littéral bouclait déjà), révélé par le point 1 : c45621a à k. L'expanseur calcule maintenant `1.0 / (A ** (-N))` quand `N < 0` (LRM 4.5.6), autour de `FEXP` ; les émetteurs ne changent pas.

**3. `LONG_INTEGER'IMAGE` sur 64 bits** (`bin/_standrd.adb`, `INTEGER_IMAGE`). La primitive cachée recevait la valeur sur 64 bits mais la rangeait dans un `INTEGER` (32 bits) : `LONG_INTEGER'IMAGE (2**32)` rendait `" 0"` dans **tout programme compilé par TLALOC**, et donc dans T2 lui-même. L'expanseur de T2 écrit les constantes de fixes par `LONG_INTEGER'IMAGE` (`CODE_STATIC_FIXED_VALUE`) : il émettait `LI 0` au lieu de `LI 4294967296`, d'où un SIGFPE à l'exécution de c45531i et c45531m compilés par T2 (PASSED avec T1m, qui utilise le `'IMAGE` de gnat). Défaut ancien (présent avec l'ancienne STANDARD), révélé par le point 1. `ITEM` et `N` passent en `LONG_INTEGER`.

À régénérer chez vous : `bin/ADA__LIB` (STANDARD change), comme après le lot 15.

## Mesures

| Compilateur | Lot 18 | Lot 19 | Perdus | TROU |
|---|---|---|---|---|
| T1m | 678 | **711** | 0 | 147 → 147 |
| T2 | 678 | **714** | 0 | 147 → 147 |

- Gagnés sur les deux : c38107b, c44003e, c45531a, c, d, e, g, h, i, k, l, m, c45534b, c45611a à c, c45614a à c, c45621a à k (ces 11 tests dépassaient le délai : c'était l'exposant négatif de `FEXP`), c59002a, cc3221a, cc3231a.
- **T2 a 3 PASSED de plus que T1m** (c45531o, c45531p, c45532o), mais **par hasard**. Leurs FINC contiennent des littéraux de fixes d'environ 10**28, au-delà de 64 bits. Le lexique de TARGET_CODE compilé par gnat (T1m) lève `CONSTRAINT_ERROR` (`target_code-lex.adb:301`, CODE_KO) ; compilé par TLALOC (T2), il enroule en silence : pas de contrôle de débordement, question [Q4]. Le chiffre de référence honnête est 711. Suite à donner : des valeurs de fixes hors 64 bits dans `CODE_STATIC_FIXED_VALUE` (réduction de la fraction, ou mise à l'échelle).

- Les autres tests débloqués avancent jusqu'à des défauts déjà recensés ou nouveaux : FAILED sur la multiplication des fixes (c45531b, f, j, n), plantages de génériques (cc32xx) et de types dérivés (c34002a…), à reprendre.
- Point fixe T2 = T3, refait après la correction du runtime (T2 lie STANDARD).
- Témoins : tous passent avec T1m et T2 (sauf `agg2`, `agg3`). Nouveaux : `long1` (`LONG_INTEGER'VALUE`, produit et `'IMAGE` au-delà de 2**32), `expo1` (exposant `INTEGER` variable et constant, type dérivé, flottant à exposant négatif, `CONSTRAINT_ERROR` sur exposant entier négatif, `fixe * INTEGER`, `INTEGER * fixe`, `fixe / INTEGER`).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `bin/_standrd.adb`

### INTEGER_IMAGE

**Ancre**

```ada

  end	WIDTH;
	-----


			-------------
```

**Bloc à remplacer**

```ada
  function		INTEGER_IMAGE	( ITEM :INTEGER )	return STRING
  is			-------------

    LEN	: INTEGER;

  begin
		-------------------
		INTEGER_IMAGE_WIDTH:
    declare
      N	: INTEGER := ITEM;
```

**Bloc à insérer à la place**

```ada
  function		INTEGER_IMAGE	( ITEM :LONG_INTEGER )	return STRING
  is			-------------
			--| ITEM et N en LONG_INTEGER : la valeur arrive sur 64 bits pour tout
			--| type entier ; en INTEGER, LONG_INTEGER'IMAGE (2**32) rendait " 0",
			--| y compris dans T2 (constantes de fixes de CODE_STATIC_FIXED_VALUE).

    LEN	: INTEGER;

  begin
		-------------------
		INTEGER_IMAGE_WIDTH:
    declare
      N	: LONG_INTEGER := ITEM;
```

### INTEGER_IMAGE

**Ancre**

```ada

    end	INTEGER_IMAGE_WIDTH;
	-------------------
    declare
      BUF : STRING (1 .. LEN);
      POS : INTEGER := LEN;
```

**Bloc à remplacer**

```ada
      N	: INTEGER := ITEM;
```

**Bloc à insérer à la place**

```ada
      N	: LONG_INTEGER := ITEM;
```

### INTEGER_IMAGE

**Ancre**

```ada
    -- On travaille en n�gatif pour �viter le cas INTEGER'FIRST.
        if N > 0 then
	N := -N;
        end if;

        while N /= 0 loop
```

**Bloc à remplacer**

```ada
	DIG := -(N rem 10);
	BUF(POS) := CHARACTER'VAL(CHARACTER'POS('0') + DIG);
	POS := POS - 1;
	N := N / 10;
        end loop;
      end if;

```

**Bloc à insérer à la place**

```ada
	DIG := INTEGER (-(N rem 10));
	BUF(POS) := CHARACTER'VAL(CHARACTER'POS('0') + DIG);
	POS := POS - 1;
	N := N / 10;
        end loop;
      end if;

```


## `bin/_standrd.ads`

### package STANDARD (ordre des types entiers)

**Ancre**

```ada
					--------
  package					STANDARD
  is					--------

    type BOOLEAN			is (FALSE, TRUE);

```

**Bloc à remplacer**

```ada
    type SHORT_INTEGER		is range -2**15 .. 2**15-1;
    type INTEGER			is range -2**31 .. 2**31-1;
--    type LONG_INTEGER		is range -2**63 .. 2**63-1;
    type LONG_INTEGER		is range -16#7FFFFFFFFFFFFFFF# - 1 .. 16#7FFFFFFFFFFFFFFF#;			--| Evitement de debordement

    type FLOAT			is digits  6 range -1.0E38 .. 1.0E38;
    type LONG_FLOAT			is digits 15 range -1.0E308 .. 1.0E308;

```

**Bloc à insérer à la place**

```ada
--| INTEGER doit etre le PREMIER type entier de STANDARD : la generation des operateurs
--| predefinis (PRE_FCNS) le prend pour l'exposant de "**" et l'operande entier de
--| fixe * INTEGER (LRM 4.5.5, 4.5.6) ; SHORT_INTEGER en tete rendait INT ** N illegal.
    type INTEGER			is range -2**31 .. 2**31-1;
    type SHORT_INTEGER		is range -2**15 .. 2**15-1;
--    type LONG_INTEGER		is range -2**63 .. 2**63-1;
    type LONG_INTEGER		is range -16#7FFFFFFFFFFFFFFF# - 1 .. 16#7FFFFFFFFFFFFFFF#;			--| Evitement de debordement

    type FLOAT			is digits  6 range -1.0E38 .. 1.0E38;
    type LONG_FLOAT			is digits 15 range -1.0E308 .. 1.0E308;

```


## `expander-expressions.adb`

### CODE_DN_BLTN_OPERATOR_ID ("**" flottant, exposant négatif)

**Ancre**

```ada
	if IS_FLOAT then PUT_LINE( tab & "FCGE" ); else PUT_LINE( tab & "CGE" ); end if;
        elsif OP_STR = """<=""" then
	if IS_FLOAT then PUT_LINE( tab & "FCLE" ); else PUT_LINE( tab & "CLE" ); end if;

	elsif OP_STR = """**""" then
	  if  IS_FLOAT  then
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "FEXP" );
```

**Bloc à insérer à la place**

```ada
			--| LRM 4.5.6 : A ** N, N < 0  =  1.0 / (A ** (-N)).  FEXP (les trois
			--| emetteurs et les macros fasmg) suppose N >= 0 : boucle de 2**64 tours
			--| sinon (F ** (-3) : delai depasse).  Pile [A, N].
	    declare
	      FN	:constant STRING	:= "FEXPN_" & NEW_LABEL;
	      FX	:constant STRING	:= "FEXPX_" & NEW_LABEL;
	      POSITIF	:constant STRING	:= NEW_LABEL;
	      FIN	:constant STRING	:= NEW_LABEL;
	      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    begin
	      PUT_LINE( "VAR" & tab & FN & ", Q" );
	      PUT_LINE( "VAR" & tab & FX & ", Q" );
	      PUT_LINE( tab & "SQ  " & LVL_STR & ", " & FN );					-- depiler N ; reste [A]
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FN );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BF" & tab & POSITIF );
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FN );					-- N < 0 : [A, -N]
	      PUT_LINE( tab & "NEG" );
	      PUT_LINE( tab & "FEXP" );								-- [A ** (-N)]
	      PUT_LINE( tab & "SQ  " & LVL_STR & ", " & FX );
	      PUT_LINE( tab & "LIF" & tab & "1.0" );
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FX );
	      PUT_LINE( tab & "FDIV" );								-- [1.0 / (A ** (-N))]
	      PUT_LINE( tab & "BRA" & tab & FIN );
	      PUT_LINE( POSITIF & ':' );
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FN );					-- N >= 0 : [A, N]
	      PUT_LINE( tab & "FEXP" );
	      PUT_LINE( FIN & ':' );
	    end;
```

