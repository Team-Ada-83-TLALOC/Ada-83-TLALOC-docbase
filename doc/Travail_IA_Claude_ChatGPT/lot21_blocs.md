# Lot 21 — attributs du modèle flottant (LRM 3.5.7, 3.5.8)

Relatif au lot 20 (`lot21.patch` s'applique après `lot20.patch`). Note : `claude/conception_attributs_flottants.md`, étapes A et B, plus l'alignement du frontal.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source. Ordre : de haut en bas dans chaque fichier.

**Objet.** `'MANTISSA`, `'EMAX`, `'EPSILON`, `'SMALL`, `'LARGE` et `'SAFE_*` rendaient les valeurs **machine** IEEE (24 ou 53…) au lieu de celles du **modèle** Ada 83 (B = ⌈D·log₂10⌉ + 1, soit 18 pour `DIGITS 5`). Le frontal, de son côté, pliait des valeurs fausses dans les contextes statiques (`'EMAX` = 4·D, `'EPSILON` = 2^-B, `'SAFE_*` mal choisis, `'MACHINE_*` décalés).

**Valeurs retenues.** B = k + 1, k plus petit entier tel que 2^k ≥ 10^D ; EMAX = 4·B ; EPSILON = 2^(1−B) ; SMALL = 2^(−EMAX−1) ; LARGE = 2^EMAX·(1 − 2^−B). `SAFE_EMAX` est celui de la base : **125** pour `FLOAT` (IEEE simple), **1021** pour `LONG_FLOAT` (IEEE double). C'est la plus grande valeur pour laquelle `SAFE_SMALL` = 2^(−SAFE_EMAX−1) reste un nombre normal IEEE, et ce sont les valeurs de GNAT. La base est celle que choisit le frontal (précision **et** intervalle : `DIGITS 5 RANGE -1.0E300 .. 1.0E300` a pour base `LONG_FLOAT`). Les attributs `MACHINE_*` de l'expanseur ne changent pas ; le frontal s'y aligne (24/53, 128/1024, −125/−1021).

**Mécanisme.**
- **Type non formel** : `CODE_FLOAT_MODEL` émet des constantes calculées à la compilation par `UTILS.MODELE_FLOTTANT`. Les réels sont des littéraux de base 2 (`2#1.0#E-73`, `2#0.111…1#E+72`), convertis exactement par `FLOAT_IO.GET`.
- **Formel `DIGITS <>`** (corps générique partagé) : chaque bloc d'info flottant (types, dérivés, sous-types, `FLOAT` et `LONG_FLOAT` de STANDARD) porte après `LST` cinq entiers : `NB_DIGITS`, `MANTISSA`, `SAFE_EMAX`, `BASE_DIGITS`, `BASE_MANTISSA` (`EMIT_FLOAT_MODEL_INFO`). Leur disposition est celle de `FLOAT_USE_INFO` dans `_standrd.adb` (`DIGITS` est un mot réservé, d'où `NB_DIGITS`). Le corps générique lit ces champs par `GFP` / `T__u_ofs`, puis construit les réels par `FEXP` : par exemple `1.0 / 2.0 ** (B - 1)` pour `EPSILON`, et `2.0 ** (4B) - 2.0 ** (3B)` pour `LARGE`, exact. Ni branchement ni appel au runtime.
- `PARENT__u` des sous-types flottants (sans lecteur) se trouve décalé après les cinq champs.

**STANDARD change** (`_standrd.adb`, et l'info de `FLOAT` / `LONG_FLOAT`) : régénérer `bin/ADA__LIB`.


## `bin/_standrd.adb`

### Corps du paquetage : type `FLOAT_USE_INFO` (après `FIXED_USE_INFO`)

**Ancre**

```ada
  type FIXED_USE_INFO	is record
			  SIZ		: NATURAL;
			  FST, LST	: LONG_INTEGER;
			  NUMER, DENOM	: LONG_INTEGER;
			end record;

```

**Bloc à remplacer**

```ada

				-- EXCEPTIONS SERVICE

  EXCEPTIONS_TOP_CTX	: LONG_INTEGER;								-- PILIER 11 : sommet de la pile des contextes de reprise
  EXCEPTIONS_CURRENT	: LONG_INTEGER;								-- identite (@doublet STR) de l'exception en cours

```

**Bloc à insérer à la place**

```ada
  type FLOAT_USE_INFO	is record							-- info d'un type flottant (EMIT_FLOAT_MODEL_INFO) :
			  SIZ		: NATURAL;					-- grandeurs du MODELE (LRM 3.5.7, 3.5.8) lues par
			  FST, LST	: LONG_FLOAT;					-- un corps generique pour un formel DIGITS <>
			  NB_DIGITS, MANTISSA, SAFE_EMAX	: INTEGER;
			  BASE_DIGITS, BASE_MANTISSA	: INTEGER;
			end record;


				-- EXCEPTIONS SERVICE

  EXCEPTIONS_TOP_CTX	: LONG_INTEGER;								-- PILIER 11 : sommet de la pile des contextes de reprise
  EXCEPTIONS_CURRENT	: LONG_INTEGER;								-- identite (@doublet STR) de l'exception en cours

```


## `src/expander/expander-declarations-types_decls.adb`

### Nouvelle procédure `EMIT_FLOAT_MODEL_INFO` (avant `CODE_FLOAT_DECL`)

**Ancre**

```ada
    EMIT_FIXED_TYPE_INFO( TYPE_STR, LVL_STR, FIXED_SPEC );

  end	CODE_FIXED_DECL;
	---------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------------
  procedure		EMIT_FLOAT_MODEL_INFO	( LVL_STR :STRING; TYPE_SPEC :TREE )
  is			---------------------
	--| Suite du bloc d'info flottant, apres LST : les grandeurs entieres du MODELE (LRM 3.5.7, 3.5.8),
	--| calculees a la compilation (UTILS.MODELE_FLOTTANT) ; NB_DIGITS car DIGITS est reserve.  Un corps generique PARTAGE en deduit les
	--| attributs d'un formel DIGITS <> par T__u (CODE_ATTRIBUTE, STANDARD._FLOAT_USE_INFO).
	--| Disposition identique a FLOAT_USE_INFO de _standrd.adb : SIZ, FST, LST, puis ces cinq entiers.

			----
    procedure		CHMP		( NOM :STRING; QUOI :CHARACTER )
    is			----
    begin
      PUT_LINE( "VAR " & NOM & ", D" );
      PUT_LINE( tab & "LI" & tab & IMAGE( MODELE_FLOTTANT( TYPE_SPEC, QUOI ) ) );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & NOM );
    end	CHMP;
	----

  begin
    CHMP( "NB_DIGITS",	   'D' );
    CHMP( "MANTISSA",	   'B' );
    CHMP( "SAFE_EMAX",	   'S' );
    CHMP( "BASE_DIGITS",   'd' );
    CHMP( "BASE_MANTISSA", 'b' );
  end	EMIT_FLOAT_MODEL_INFO;
	---------------------


```

### `CODE_FLOAT_DECL`

**Ancre**

```ada

      EXPRESSIONS.CODE_EXP( EXP_FST );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", FST" );

      EXPRESSIONS.CODE_EXP( EXP_LST );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", LST" );
```

**Bloc à insérer après l'ancre**

```ada

      EMIT_FLOAT_MODEL_INFO( LVL_STR, FLOAT_SPEC );						-- DIGITS .. BASE_MANTISSA
```

### `CODE_SUBTYPE_DECL`, bloc `FLOAT_SUBTYPE`

**Ancre**

```ada
        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & "SQ" & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
        PUT_LINE( tab & "SQ" & tab & LVL_STR & ", LST" );

```

**Bloc à remplacer**

```ada
        PUT_LINE( "VAR PARENT__u, Q" );
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE( BASETYPE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );

```

**Bloc à insérer à la place**

```ada
        EMIT_FLOAT_MODEL_INFO( LVL_STR, TYPE_SPEC );						-- DIGITS .. BASE_MANTISSA, avant PARENT__u

        PUT_LINE( "VAR PARENT__u, Q" );
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE( BASETYPE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );

```


## `src/expander/expander-expressions.adb`

### `CODE_ATTRIBUTE` : nouvelles `FORMEL_FLOTTANT`, `EST_FLOTTANT_MODELE`, `CODE_FLOAT_MODEL` (après `CODE_FLOAT_LARGE`)

**Ancre**

```ada
      else
        PUSH_FLOAT_LITERAL( "1.7976931348623157E308" );
      end if;
    end	CODE_FLOAT_LARGE;
	----------------

```

**Bloc à insérer après l'ancre**

```ada
		---------------
    function	FORMEL_FLOTTANT	return TREE
    is		---------------						--| prefixe : formel DIGITS <> d'un corps generique
      PREFIX_DEFN	: TREE	:= D( SM_DEFN, PREFIX_NAME );			--| PARTAGE (T ou T'BASE) -> sa specification
      T		: TREE;
    begin
      if  not CODI.IN_GENERIC_BODY  or else  PREFIX_DEFN.TY not in CLASS_TYPE_NAME  then
        return  TREE_VOID;
      end if;
      T := D( SM_TYPE_SPEC, PREFIX_DEFN );
      if  T /= TREE_VOID  and then  T.TY = DN_FLOAT
        and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
      then
        return  T;
      end if;
      return  TREE_VOID;
    end	FORMEL_FLOTTANT;
	---------------

		------------------
    function	EST_FLOTTANT_MODELE	return BOOLEAN
    is		------------------						--| attributs du modele traitables : prefixe flottant
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| non formel a precision connue, ou formel DIGITS <>
    begin
      if  FORMEL_FLOTTANT /= TREE_VOID  then
        return  TRUE;
      end if;
      return  T /= TREE_VOID  and then  T.TY = DN_FLOAT
	and then  not IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
	and then  D( SM_ACCURACY, T ) /= TREE_VOID;
    end	EST_FLOTTANT_MODELE;
	------------------

		----------------
    procedure	CODE_FLOAT_MODEL	( QUOI : CHARACTER )
    is		----------------
      --| Attributs du MODELE (LRM 3.5.7, 3.5.8) d'un type flottant de precision D :
      --|   B = MANTISSA ; EMAX = 4 * B ; EPSILON = 2**(1-B) ; SMALL = 2**(-EMAX-1) ;
      --|   LARGE = 2**EMAX * (1 - 2**(-B)) = 2**(4B) - 2**(3B) ;
      --|   SAFE_EMAX (base), SAFE_SMALL = 2**(-SAFE_EMAX-1), SAFE_LARGE = 2**SAFE_EMAX - 2**(SAFE_EMAX - B de la base).
      --| QUOI : 'D' DIGITS, 'M' MANTISSA, 'E' EMAX, 'P' EPSILON, 'S' SMALL, 'L' LARGE,
      --|        'e' SAFE_EMAX, 's' SAFE_SMALL, 'l' SAFE_LARGE.
      --| Type non formel : valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2,
      --| convertis exactement par FLOAT_IO.GET (lot 7).
      --| Formel DIGITS <> : entiers lus dans l'info de l'actuel (STANDARD._FLOAT_USE_INFO, par T__u),
      --| reels construits par FEXP (2.0 ** N, N >= 0, exact pour une puissance de 2).
      F		: TREE		:= FORMEL_FLOTTANT;
      T		: TREE		:= PREFIX_TYPE_SPEC;

			-----
      function		EXPO		( E : INTEGER )	return STRING
      is			-----
      begin
        if  E < 0  then  return  "-" & IMAGE( -E );
        else  return  "+" & IMAGE( E );
        end if;
      end	EXPO;
	-----

			---------
      procedure		PUISSANCE	( E : INTEGER )						--| 2**E
      is			---------
      begin
        PUSH_FLOAT_LITERAL( "2#1.0#E" & EXPO( E ) );
      end	PUISSANCE;
	---------

			----------
      procedure		PLUS_GRAND	( NB_UNS, E : INTEGER )					--| 2**E * (1 - 2**(-NB_UNS))
      is			----------
        UNS	: STRING( 1 .. NB_UNS )	:= ( others => '1' );
      begin
        PUSH_FLOAT_LITERAL( "2#0." & UNS & "#E" & EXPO( E ) );
      end	PLUS_GRAND;
	----------

			-----
      procedure		CHAMP		( NOM : STRING )					--| formel : entier NOM de l'info de l'actuel
      is			-----
        TYPE_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, F ) ) );
      begin
        PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
        PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs, STANDARD._FLOAT_USE_INFO." & NOM );
      end	CHAMP;
	-----

			------
      procedure		OP		( MNEMO : STRING )
      is			------
      begin
        PUT_LINE( tab & MNEMO );
      end	OP;
	------

			---
      procedure		LI		( N : INTEGER )
      is			---
      begin
        PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
      end	LI;
	---

    begin
      if  F /= TREE_VOID  then
			---------------
			FORMEL_GENERIQUE:
        declare
	M	: constant STRING	:= "MANTISSA";
	BM	: constant STRING	:= "BASE_MANTISSA";
	MB	: constant BOOLEAN	:= PREFIX_HAS_BASE;
        begin
	case  QUOI  is
	when 'D' =>
	  if  MB  then  CHAMP( "BASE_DIGITS" );  else  CHAMP( "NB_DIGITS" );  end if;
	when 'M' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	when 'E' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );
	when 'P' =>										-- 1.0 / 2.0 ** (B - 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 1 );  OP( "SUB" );  OP( "FEXP" );  OP( "FDIV" );
	when 'S' =>										-- 1.0 / 2.0 ** (4 B + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'L' =>										-- 2.0 ** (4 B) - 2.0 ** (3 B)
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 3 );  OP( "MUL" );  OP( "FEXP" );  OP( "FSUB" );
	when 'e' =>
	  CHAMP( "SAFE_EMAX" );
	when 's' =>										-- 1.0 / 2.0 ** (SAFE_EMAX + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  CHAMP( "SAFE_EMAX" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'l' =>										-- 2.0 ** SE - 2.0 ** (SE - B de la base)
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  CHAMP( BM );  OP( "SUB" );
	  OP( "FEXP" );  OP( "FSUB" );
	when others =>
	  PUT_LINE( "; ANOMALIE CODE_FLOAT_MODEL : " & QUOI );
	  raise PROGRAM_ERROR;
	end case;
        end	FORMEL_GENERIQUE;
		---------------
        return;
      end if;

			--------------
			TYPE_NON_FORMEL:
      declare
        PREC	: INTEGER	:= MODELE_FLOTTANT( T, 'D' );
        B	: INTEGER	:= MODELE_FLOTTANT( T, 'B' );
        SE	: INTEGER	:= MODELE_FLOTTANT( T, 'S' );
        B_BASE	: INTEGER	:= MODELE_FLOTTANT( T, 'b' );
      begin
        case  QUOI  is
        when 'D' =>  LI( PREC );
        when 'M' =>  LI( B );
        when 'E' =>  LI( 4 * B );
        when 'P' =>  PUISSANCE( 1 - B );
        when 'S' =>  PUISSANCE( -( 4 * B ) - 1 );
        when 'L' =>  PLUS_GRAND( B, 4 * B );
        when 'e' =>  LI( SE );
        when 's' =>  PUISSANCE( -SE - 1 );
        when 'l' =>  PLUS_GRAND( B_BASE, SE );
        when others =>
	PUT_LINE( "; ANOMALIE CODE_FLOAT_MODEL : " & QUOI );
	raise PROGRAM_ERROR;
        end case;
      end	TYPE_NON_FORMEL;
		--------------
    end	CODE_FLOAT_MODEL;
	----------------

```

### `CODE_ATTRIBUTE`, aiguillage `'D` : `DIGITS` d'un formel

**Ancre**

```ada
      elsif  CHN_ATTR( 2 .. 3 ) = "OU"  then TROU( "CODE_ATTRIBUTE 'COUNT (tasking)" );	-- COUNT
      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'D' =>
      if  CHN_ATTR( 2 ) = 'E'  then CODE_FOLDED_ATTRIBUTE;				-- DELTA
```

**Bloc à insérer après l'ancre**

```ada
      elsif  FORMEL_FLOTTANT /= TREE_VOID  then				-- DIGITS d'un formel DIGITS <> (et 'BASE)
        CODE_FLOAT_MODEL( 'D' );						-- : celui de l'actuel, par T__u
```

### `CODE_ATTRIBUTE`, aiguillages `'E` (`EMAX`, `EPSILON`), `'L` (`LARGE`), `'M` (`MANTISSA`)

**Ancre**

```ada
	end;
        end if;
      end if;

    when  'E' =>
      if  CHN_ATTR( 2 ) = 'M'  then
```

**Bloc à remplacer**

```ada
        CODE_FLOAT_EMAX;										-- EMAX
      else
        CODE_FLOAT_EPSILON;										-- EPSILON
      end if;

    when  'F' =>
      if  CHN_ATTR( 2 ) = 'I'  then									-- FIRST
        CODE_FIRST_LAST( IS_LAST => FALSE );
      else CODE_FOLDED_ATTRIBUTE;									-- FORE
      end if;

    when  'I' => CODE_IMAGE;										-- IMAGE

    when  'L' =>
      if  CHN_ATTR( 2 .. 3 ) = "AR"  then
        CODE_FLOAT_LARGE;			-- LARGE
      elsif  CHN_ATTR( 2 .. 3 ) = "AS"  then
        if  CHN_ATTR'LENGTH = 4  then									-- LAST
	CODE_FIRST_LAST( IS_LAST => TRUE );
        else TROU( "CODE_ATTRIBUTE 'LAST_BIT (rep-clauses)" );						-- LAST_BIT
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "EN"  then CODE_LENGTH;							-- LENGTH

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'M' =>
      if  CHN_ATTR( 3 ) = 'N'  then
        CODE_FLOAT_MANTISSA;							-- MANTISSA
```

**Bloc à insérer à la place**

```ada
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'E' );						-- EMAX
        else CODE_FLOAT_EMAX;
        end if;
      else
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'P' );						-- EPSILON
        else CODE_FLOAT_EPSILON;
        end if;
      end if;

    when  'F' =>
      if  CHN_ATTR( 2 ) = 'I'  then									-- FIRST
        CODE_FIRST_LAST( IS_LAST => FALSE );
      else CODE_FOLDED_ATTRIBUTE;									-- FORE
      end if;

    when  'I' => CODE_IMAGE;										-- IMAGE

    when  'L' =>
      if  CHN_ATTR( 2 .. 3 ) = "AR"  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'L' );						-- LARGE
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "AS"  then
        if  CHN_ATTR'LENGTH = 4  then									-- LAST
	CODE_FIRST_LAST( IS_LAST => TRUE );
        else TROU( "CODE_ATTRIBUTE 'LAST_BIT (rep-clauses)" );						-- LAST_BIT
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "EN"  then CODE_LENGTH;							-- LENGTH

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'M' =>
      if  CHN_ATTR( 3 ) = 'N'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'M' );						-- MANTISSA
        else CODE_FLOAT_MANTISSA;
        end if;
```

### `CODE_ATTRIBUTE`, aiguillage `'S` : `SMALL`

**Ancre**

```ada
      if  CHN_ATTR( 2 ) = 'I'		then CODE_SIZE;				-- SIZE
      elsif  CHN_ATTR( 2 ) = 'M'	then					-- SMALL

        declare
	T	: TREE	:= PREFIX_TYPE_SPEC;
        begin
```

**Bloc à remplacer**

```ada
	if T /= TREE_VOID and then T.TY = DN_FLOAT then
	  CODE_FLOAT_SMALL;							-- FLOAT'SMALL
```

**Bloc à insérer à la place**

```ada
	if  EST_FLOTTANT_MODELE  then
	  CODE_FLOAT_MODEL( 'S' );						-- FLOAT'SMALL du modele
	elsif T /= TREE_VOID and then T.TY = DN_FLOAT then
	  CODE_FLOAT_SMALL;							-- FLOAT'SMALL (formel : valeur machine)
```

### `CODE_ATTRIBUTE`, aiguillage `'S` : `SAFE_EMAX`, `SAFE_LARGE`, `SAFE_SMALL`

**Ancre**

```ada
        -- appel, cf. 'POS).
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'SUCC : forme directe AS_EXP imprevue" );
        end if;
        PUT_LINE( tab & "INC" );
      elsif  CHN_ATTR( 6 ) = 'E'  then
```

**Bloc à remplacer**

```ada
        CODE_FLOAT_EMAX;							-- SAFE_EMAX
      elsif  CHN_ATTR( 6 ) = 'L'  then
        CODE_FLOAT_LARGE;							-- SAFE_LARGE
      elsif  CHN_ATTR( 6 ) = 'S'  then
        CODE_FLOAT_SMALL;							-- SAFE_SMALL
      end if;

    when  'T' =>	TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (rep/tasking)" );		-- TERMINATED

    when  'V' =>
      if  CHN_ATTR'LENGTH = 5  then CODE_VALUE;					-- VALUE
```

**Bloc à insérer à la place**

```ada
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'e' );						-- SAFE_EMAX
        else CODE_FLOAT_EMAX;
        end if;
      elsif  CHN_ATTR( 6 ) = 'L'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'l' );						-- SAFE_LARGE
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 6 ) = 'S'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 's' );						-- SAFE_SMALL
        else CODE_FLOAT_SMALL;
        end if;
      end if;

    when  'T' =>	TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (rep/tasking)" );		-- TERMINATED

    when  'V' =>
      if  CHN_ATTR'LENGTH = 5  then CODE_VALUE;					-- VALUE
```


## `src/expander/expander-utils.adb`

### Nouvelle fonction `MODELE_FLOTTANT` (après `FULL_TYPE_VIEW`)

**Ancre**

```ada
    end loop;

  end	FULL_TYPE_VIEW;
	--------------


```

**Bloc à remplacer**

```ada
			--^^^^^^^^^--
  function		  EST_ACCES		( T : TREE )	return BOOLEAN
  is			-----------
	-- Type d'acces, ou SOUS-TYPE d'acces contraint (meme representation :
	-- une adresse).  Les attributs de representation (CD_LEVEL, CD_IMPL_SIZE)
	-- vivent sur la base : passer par FULL_TYPE_VIEW pour les lire.
```

**Bloc à insérer à la place**

```ada
			--^^^^^^^^^^^^^^^--
  function		  MODELE_FLOTTANT		( T : TREE; QUOI : CHARACTER )	return INTEGER
  is			-------------------
    --| Grandeurs entieres du MODELE d'un type flottant T (LRM 3.5.7, 3.5.8), connues a la compilation :
    --|   'D' : DIGITS ;
    --|   'B' : MANTISSA = k + 1, k plus petit entier tel que 2**k >= 10**DIGITS (D * log2 10 n'est jamais entier) ;
    --|   'S' : SAFE_EMAX, celui de la base : 125 pour FLOAT (IEEE simple), 1021 pour LONG_FLOAT (IEEE double),
    --|         pour que SAFE_SMALL = 2**(-SAFE_EMAX-1) reste un nombre normal IEEE ;
    --|   'd', 'b' : DIGITS et MANTISSA du type de base (FLOAT ou LONG_FLOAT, choisi par le frontal).
    --| Precision absente (type derive d'un formel) : 0.
    BASE		: TREE		:= D( SM_BASE_TYPE, T );
    PREC		: INTEGER;
    PREC_BASE	: INTEGER;

			---------
    function		PRECISION		( S : TREE )	return INTEGER
    is			---------
      ACC	: TREE	:= D( SM_ACCURACY, S );
    begin
      if  ACC = TREE_VOID  then  return 0;
      elsif  ACC.PT = HI  then  return INTEGER( ACC.ABSS );
      else  return INTEGER'VALUE( PRINT_NUM( ACC ) );
      end if;
    end	PRECISION;
	---------

			--------
    function		MANTISSE		( P : INTEGER )	return INTEGER
    is			--------
      DIX	: LONG_INTEGER	:= 1;
      PUIS	: LONG_INTEGER	:= 1;
      K	: INTEGER		:= 0;
    begin
      if  P <= 0  then  return 0;  end if;
      for  I in 1 .. P  loop
        DIX := DIX * 10;
      end loop;
      while  PUIS < DIX  loop
        PUIS := PUIS * 2;
        K := K + 1;
      end loop;
      return  K + 1;
    end	MANTISSE;
	--------

  begin
    if  BASE = TREE_VOID  then  BASE := T;  end if;
    PREC      := PRECISION( T );
    PREC_BASE := PRECISION( BASE );
    case  QUOI  is
    when 'D' =>  return  PREC;
    when 'B' =>  return  MANTISSE( PREC );
    when 'd' =>  return  PREC_BASE;
    when 'b' =>  return  MANTISSE( PREC_BASE );
    when 'S' =>
      if  PREC_BASE = 0  then  return 0;
      elsif  PREC_BASE <= 6  then  return 125;
      else  return 1021;
      end if;
    when others =>
      PUT_LINE( "; ANOMALIE MODELE_FLOTTANT : " & QUOI );
      raise PROGRAM_ERROR;
    end case;
  end	MODELE_FLOTTANT;
	---------------


			--^^^^^^^^^--
  function		  EST_ACCES		( T : TREE )	return BOOLEAN
  is			-----------
	-- Type d'acces, ou SOUS-TYPE d'acces contraint (meme representation :
	-- une adresse).  Les attributs de representation (CD_LEVEL, CD_IMPL_SIZE)
	-- vivent sur la base : passer par FULL_TYPE_VIEW pour les lire.
```


## `src/expander/expander.adb`

### Spécification de `UTILS` : déclaration de `MODELE_FLOTTANT` (après `FULL_TYPE_VIEW`)

**Ancre**

```ada
    procedure INC_LEVEL;
    procedure DEC_LEVEL;

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
```

**Bloc à remplacer**

```ada
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
    function  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )		return BOOLEAN;			--| Q1b : designe de base = tableau NON contraint
    function  TABLEAU_DESIGNE		( ACC_TYPE : TREE )		return TREE;			--| Q1b : ce DN_ARRAY de base
    function  TAILLE_INFO_TABLEAU	( ARR : TREE )			return NATURAL;			--| Q1b : 4 + 12 n octets (bloc info a n dimensions)
    function  TAILLE_EN_TETE		( ARR : TREE )			return NATURAL;			--| Q1b : idem arrondi a 8 = @donnees - @info
    function  CODE_DATA_TYPE_OF	( EXP_OR_TYPE_SPEC :TREE )		return CHARACTER;
```

**Bloc à insérer à la place**

```ada
    function  MODELE_FLOTTANT	( T : TREE; QUOI : CHARACTER )	return INTEGER;			--| LRM 3.5.7/3.5.8 : 'D' DIGITS 'B' MANTISSA 'S' SAFE_EMAX 'd' 'b' de la base
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
    function  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )		return BOOLEAN;			--| Q1b : designe de base = tableau NON contraint
    function  TABLEAU_DESIGNE		( ACC_TYPE : TREE )		return TREE;			--| Q1b : ce DN_ARRAY de base
    function  TAILLE_INFO_TABLEAU	( ARR : TREE )			return NATURAL;			--| Q1b : 4 + 12 n octets (bloc info a n dimensions)
    function  TAILLE_EN_TETE		( ARR : TREE )			return NATURAL;			--| Q1b : idem arrondi a 8 = @donnees - @info
    function  CODE_DATA_TYPE_OF	( EXP_OR_TYPE_SPEC :TREE )		return CHARACTER;
```


## `src/sem_phase/idl-sem_phase-att_walk.adb` (fins de ligne CRLF, indentation locale en blancs)

### Nouvelles `IS_SHORT_FLOAT_BASE`, `GET_FLOAT_SAFE_EMAX` (après `GET_FLOAT_MANTISSA`)

**Ancre**

```ada
    RESULT : TREE;
  begin
    RESULT := U_VAL (BITS_IN_INTEGER_PART (U_REAL (10)**D (SM_ACCURACY, CONSTRAINT)) + 1);
    return RESULT;
  end GET_FLOAT_MANTISSA;

```

**Bloc à insérer après l'ancre**

```ada
  function IS_SHORT_FLOAT_BASE (TYPE_SPEC : TREE) return Boolean is
				-- BASE FLOAT (IEEE SIMPLE) OU LONG_FLOAT (IEEE DOUBLE), CHOISIE PAR DEF_WALK
  begin
    return D (SM_ACCURACY, GET_BASE_STRUCT (TYPE_SPEC)) <= PREDEFINED_FLOAT_ACCURACY;
  end IS_SHORT_FLOAT_BASE;

  function GET_FLOAT_SAFE_EMAX (TYPE_SPEC : TREE) return TREE is
				-- LRM 3.5.8 : CELUI DE LA BASE ; SAFE_SMALL = 2**(-SAFE_EMAX-1) RESTE UN NORMAL IEEE
  begin
    if IS_SHORT_FLOAT_BASE (TYPE_SPEC) then
      return U_VAL (125);
    else
      return U_VAL (1_021);
    end if;
  end GET_FLOAT_SAFE_EMAX;

```

### `CHECK_PREFIX_AND_ATTRIBUTE` : `EMAX`, `SAFE_EMAX`, `MACHINE_EMAX`, `MACHINE_EMIN`, `MACHINE_MANTISSA`

**Ancre**

```ada
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FLOAT then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  case WHICH_ATTRIBUTE is
	    when DIGITS_X =>
	      ATTRIBUTE_VALUE := D (SM_ACCURACY, PREFIX_SUBSTRUCT);
```

**Bloc à remplacer**

```ada
	    when EMAX =>
	      ATTRIBUTE_VALUE := U_VAL (4) * D (SM_ACCURACY, PREFIX_SUBSTRUCT);
	    when MACHINE_EMAX | SAFE_EMAX =>
						    -- ($$$ HARD WIRED VALUES FOR MACHINE ATTRIBUTES)
	      if PREFIX_TYPE = PREDEFINED_FLOAT then
	        ATTRIBUTE_VALUE := U_VAL (126);
	      else
	        ATTRIBUTE_VALUE := U_VAL (1_022);
	      end if;
	    when MACHINE_EMIN =>
	      if PREFIX_TYPE = PREDEFINED_FLOAT then
	        ATTRIBUTE_VALUE := U_VAL (-126);
	      else
	        ATTRIBUTE_VALUE := U_VAL (-1_022);
	      end if;
	    when MACHINE_MANTISSA =>
	      if PREFIX_TYPE = PREDEFINED_FLOAT then
	        ATTRIBUTE_VALUE := U_VAL (23);
	      else
	        ATTRIBUTE_VALUE := U_VAL (51);
```

**Bloc à insérer à la place**

```ada
	    when EMAX =>				-- LRM 3.5.7 : 4 * B
	      ATTRIBUTE_VALUE := U_VAL (4) * GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT);
	    when SAFE_EMAX =>
	      ATTRIBUTE_VALUE := GET_FLOAT_SAFE_EMAX (PREFIX_TYPE);
	    when MACHINE_EMAX =>			-- IEEE, MANTISSE DANS [0.5, 1) : VALEURS DE L'EXPANSEUR
	      if IS_SHORT_FLOAT_BASE (PREFIX_TYPE) then
	        ATTRIBUTE_VALUE := U_VAL (128);
	      else
	        ATTRIBUTE_VALUE := U_VAL (1_024);
	      end if;
	    when MACHINE_EMIN =>
	      if IS_SHORT_FLOAT_BASE (PREFIX_TYPE) then
	        ATTRIBUTE_VALUE := U_VAL (-125);
	      else
	        ATTRIBUTE_VALUE := U_VAL (-1_021);
	      end if;
	    when MACHINE_MANTISSA =>			-- BIT CACHE COMPRIS
	      if IS_SHORT_FLOAT_BASE (PREFIX_TYPE) then
	        ATTRIBUTE_VALUE := U_VAL (24);
	      else
	        ATTRIBUTE_VALUE := U_VAL (53);
```

### `CHECK_PREFIX_AND_ATTRIBUTE` : `EPSILON`

**Ancre**

```ada
        end if;
      when EPSILON =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FLOAT then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
```

**Bloc à remplacer**

```ada
	  ATTRIBUTE_VALUE := U_REAL (1) / (U_VAL (2)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT));
```

**Bloc à insérer à la place**

```ada
	  ATTRIBUTE_VALUE := U_REAL (2) / (U_VAL (2)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT));	-- LRM 3.5.7 : 2**(1-B)
```

### `CHECK_PREFIX_AND_ATTRIBUTE` : `SAFE_LARGE`, `SAFE_SMALL`

**Ancre**

```ada
	if not IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  null;
	elsif PREFIX_SUBSTRUCT.TY = DN_FLOAT then
	  case WHICH_ATTRIBUTE is
	    when LARGE =>
	      ATTRIBUTE_VALUE := (U_REAL (1) - U_REAL (1) / U_VAL (2)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT)) * U_VAL (16)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT);
```

**Bloc à remplacer**

```ada
	    when SAFE_LARGE =>
	      if GET_BASE_TYPE (PREFIX_TYPE) = PREDEFINED_INTEGER then
	        ATTRIBUTE_VALUE := (U_REAL (1) - U_REAL (1) / U_VAL (2)**U_VAL (23)) * U_VAL (2)**U_VAL (126);
	      else
	        ATTRIBUTE_VALUE := (U_REAL (1) - U_REAL (1) / U_VAL (2)**U_VAL (51)) * U_VAL (2)**U_VAL (1_022);
	      end if;
	    when SAFE_SMALL =>
	      if GET_BASE_TYPE (PREFIX_TYPE) = PREDEFINED_INTEGER then
	        ATTRIBUTE_VALUE := (U_REAL (1, 2)) / U_VAL (2)**U_VAL (126);
	      else
	        ATTRIBUTE_VALUE := (U_REAL (1, 2)) / U_VAL (2)**U_VAL (1_022);
	      end if;
```

**Bloc à insérer à la place**

```ada
	    when SAFE_LARGE =>			-- LRM 3.5.8 : 2**SAFE_EMAX * (1 - 2**(-B DE LA BASE))
	      ATTRIBUTE_VALUE := (U_REAL (1) - U_REAL (1) / U_VAL (2)**GET_FLOAT_MANTISSA (GET_BASE_STRUCT (PREFIX_TYPE)))
				 * U_VAL (2)**GET_FLOAT_SAFE_EMAX (PREFIX_TYPE);
	    when SAFE_SMALL =>			-- LRM 3.5.8 : 2**(-SAFE_EMAX-1)
	      ATTRIBUTE_VALUE := (U_REAL (1, 2)) / U_VAL (2)**GET_FLOAT_SAFE_EMAX (PREFIX_TYPE);
```


## Témoins

`fltatt1.ada` et `fltatt2.ada` (à ajouter dans `tests_TLALOC/` et à `tous_temoins.sh`).
- **fltatt1** : types non formels `DIGITS 5`, `DIGITS 15`, sous-type `DIGITS 3`, `FLOAT`, `LONG_FLOAT`, et `DIGITS 5 RANGE ±1.0E300` (base `LONG_FLOAT`). Chaque attribut est comparé à son littéral exact, `'BASE` compris, `MACHINE_*` en non-régression. S'y ajoute le pliage statique par le frontal : nombres nommés, bornes de types entiers (`RANGE 0 .. F5'EMAX`), `DIGITS F5'MANTISSA / 4`.
- **fltatt2** : les mêmes attributs, `'BASE` compris, dans une procédure générique à formel `DIGITS <>`, instanciée six fois.

Avant le lot : tous deux FAILED avec T1m. Après : PASSED avec T1m et T2.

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

## Validation

| | Lot 20 | Lot 21 |
|---|---|---|
| T1m | 722 | **745** |
| T2 | 725 | **748** |

- Gagnés, sur T1m comme sur T2 : c35705a..k (11), c35802a..k (11) et c24203b (littéral en base 16 comparé à `CHECK'LARGE`). Perdus : 0 sur l'un et l'autre. TROU : 147 → 147. L'écart T2 − T1m reste celui des 3 enroulements connus.
- Mesure intermédiaire (étape A seule, prototype) : +11 (c35705a..k), 0 perdu sur 315 tests ciblés.
- Témoins : les 47 de `tous_temoins.sh` (dont `arrfi1`), plus `fltatt1` et `fltatt2`, passent avec T1m et avec T2.
- Autocompilation : point fixe T2 = T3 (`cmp` identique). T2 grossit de 54 Ko (code ajouté à l'expanseur et au frontal).
