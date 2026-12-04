# Lot 43 — Fixes : « * » et « / » exacts (LRM 4.5.5)

Un seul fichier change : `src/expander/expander-expressions.adb`. Le patch `lot43.patch` s'applique sur l'état du lot
42 (`patch -p1`). Note de conception : `claude/conception_fixes_statiques_mul_div.md`, lot 43. Nouveau témoin :
`fxmd1`.

## Ce qui change

Notations : `M / D` est le facteur de recadrage, réduit exactement par `ENTIERS_EXACTS` (lot 42).
`CVTIX (I, A, B)` vaut `trunc (I·A / B)`, calculé sur 128 bits.

1. **Constantes de recadrage exactes.**
   - `NX·NY·DT / (DX·DY·NT)` et les produits voisins ne passent plus par `LONG_INTEGER` : l'expanseur plantait par
     débordement pour des smalls de 2⁻³² à 2⁻⁴⁸ (c45532i/j/m/n).
   - Un diviseur de 2⁶³ ou plus est émis en facteurs par `EMIT_DIVISEUR_EXACT`, grâce à l'identité
     `trunc(trunc(x / a) / b) = trunc(x / (a·b))`.
   - Le cas qu'on ne peut pas réduire ainsi (multiplicateur ≥ 2⁶³, diviseur sans facteur 2) donne un TROU explicite.
2. **`FIX * FIX`** = `CVTIX (rX·M, rY, D)`.
   - Le produit des représentations passe sur 128 bits ; avant, un `MUL` 64 bits débordait en silence dès 2⁶³.
   - `M` vaut 1 pour des smalls binaires.
3. **`FIX / FIX`** = `CVTIX (rX, M, rY)`, puis `DIV D`.
   - `rX` n'est plus tronqué avant la division.
   - Le contrôle de division par zéro est gardé.
4. **`FIX * INT`, `FIX / INT`** et conversion fixe vers fixe : même code qu'avant, mais avec des constantes exactes.

## Résultats

- T1m : 922 → **928** (+6), 0 perdu.
  - Gagnés : c45532i, j, m, n, o, p.
  - c64103a ne plante plus à la compilation (small de 2⁻⁶³ dans une conversion fixe vers fixe) ; il échoue plus loin,
    sur un autre défaut (contrôle d'un paramètre).
- T2 : 922 → **928** (+6), mêmes gains ; 0 perdu par rapport au lot 41, c45532o compris.
- **T1m et T2 donnent de nouveau les mêmes PASSED** (928), ce qui n'était plus le cas depuis le lot 19.
- Les 78 témoins passent avec T1 et avec T2 (`fxmd1` compris ; il fait planter le compilateur du lot 42).
- Point fixe T2 = T3 : 8 991 512 octets (+22 120).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### Début du corps d'EXPRESSIONS : constante DEUX_PUISSANCE_62

**Ancre**

```ada
  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à insérer après l'ancre**

```ada
  DEUX_PUISSANCE_62	: constant LONG_INTEGER	:= 4_611_686_018_427_387_904;		--| lot 43 : facteur de 2**62 (diviseurs >= 2**63)

```

### GCD et EMIT_FIXED_RESCALE remplacés : nouveaux TERME_SMALL, EMIT_DIVISEUR_EXACT ; EMIT_FIXED_RESCALE exact

**Ancre**

```ada
  end	CODE_PARENTHESIZED;
	------------------


```

**Bloc à remplacer**

```ada
		---
  function	GCD	( A, B : LONG_INTEGER )	return LONG_INTEGER
  is		---
    X : LONG_INTEGER := abs A;
    Y : LONG_INTEGER := abs B;
    T : LONG_INTEGER;
  begin
    while  Y /= 0  loop
      T := Y;  Y := X mod Y;  X := T;
    end loop;
    return X;
  end	GCD;

		-----------------
  procedure	EMIT_FIXED_RESCALE  ( MULT, DIV : LONG_INTEGER )
  is		-----------------
	-- Multiplie la representation au sommet de pile par le rationnel
	-- MULT/DIV, REDUIT ici. Identite si 1/1. CVTIX (I.D.N) fait le
	-- produit en 128 bits intermediaires puis la division (troncature
	-- vers zero -- Q3). FORMULE UNIQUE, note v1.1 §1.
    G	: LONG_INTEGER	:= GCD( MULT, DIV );
    M	: LONG_INTEGER	:= MULT / G;
    D	: LONG_INTEGER	:= DIV  / G;
  begin
    if  M = 1  and then  D = 1  then
      return;								-- identite (cas TEQ)
    end if;
    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( M ) );		-- role DENOM = multiplicateur
    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( D ) );		-- role NUMER = diviseur
    PUT_LINE( tab & "CVTIX" );
```

**Bloc à insérer à la place**

```ada
		-----------
  function	TERME_SMALL	( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT
  is		-----------
	--| Lot 43 : numerateur ou denominateur exact d'un small (2**63 compris).
  begin
    if  NUMERATEUR  then
      return ENTIERS_EXACTS.LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) );
    else
      return ENTIERS_EXACTS.LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) );
    end if;
  end	TERME_SMALL;

		--------------------
  procedure	EMIT_DIVISEUR_EXACT	( DIVISEUR :ENTIERS_EXACTS.ENTIER_EXACT )
  is		--------------------
	--| Lot 43 : pile x -> trunc( x / DIVISEUR ), DIVISEUR > 0. Un diviseur de 2**63 ou plus
	--| est emis en facteurs (puissances de 2 d'abord) par l'identite
	--|   trunc( trunc( x / a ) / b ) = trunc( x / (a.b) )	(a, b > 0 entiers).
    use ENTIERS_EXACTS;
    RESTE_A_DIVISER	: ENTIER_EXACT	:= DIVISEUR;
    FACTEUR		: ENTIER_EXACT;
  begin
    while  not TIENT_64( RESTE_A_DIVISER )  loop
      FACTEUR := PGCD( RESTE_A_DIVISER, EXACT( DEUX_PUISSANCE_62 ) );
      if  EGAL( FACTEUR, EXACT( 1 ) )  then
        TROU( "EMIT_DIVISEUR_EXACT : diviseur de recadrage >= 2**63 sans facteur 2 (" & IMAGE_EXACTE( DIVISEUR ) & ")" );
      end if;
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( FACTEUR ) );
      PUT_LINE( tab & "DIV" );
      RESTE_A_DIVISER := QUOTIENT( RESTE_A_DIVISER, FACTEUR );
    end loop;
    if  not EGAL( RESTE_A_DIVISER, EXACT( 1 ) )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( RESTE_A_DIVISER ) );
      PUT_LINE( tab & "DIV" );
    end if;
  end	EMIT_DIVISEUR_EXACT;

		-----------------
  procedure	EMIT_FIXED_RESCALE  ( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT )
  is		-----------------
	-- Multiplie la representation au sommet de pile par le rationnel
	-- MULT/DIV, REDUIT ici. Identite si 1/1. CVTIX (I.D.N) fait le
	-- produit en 128 bits intermediaires puis la division (troncature
	-- vers zero -- Q3). FORMULE UNIQUE, note v1.1 §1.
	--| Lot 43 : MULT et DIV exacts (ENTIERS_EXACTS), plus de debordement des produits de
	--| smalls dans l'expanseur ; DIV >= 2**63 en facteurs (EMIT_DIVISEUR_EXACT).
    use ENTIERS_EXACTS;
    G	: ENTIER_EXACT	:= PGCD( MULT, DIV );
    M	: ENTIER_EXACT	:= QUOTIENT( MULT, G );
    DV	: ENTIER_EXACT	:= QUOTIENT( DIV, G );
  begin
    if  EGAL( M, EXACT( 1 ) )  and then  EGAL( DV, EXACT( 1 ) )  then
      return;								-- identite (cas TEQ)
    end if;
    if  not TIENT_64( M )  then
      TROU( "EMIT_FIXED_RESCALE : multiplicateur de recadrage >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
    end if;
    if  TIENT_64( DV )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );			-- role DENOM = multiplicateur
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( DV ) );			-- role NUMER = diviseur
      PUT_LINE( tab & "CVTIX" );
    else
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "CVTIX" );
      EMIT_DIVISEUR_EXACT( DV );
    end if;
```

### CODE_FIXED_MUL_DIV_CONVERSION : termes exacts des smalls (déclarations)

**Ancre**

```ada
    PRM_S : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, FUNCTION_CALL ) );
    PRM_1, PRM_2	: TREE;

```

**Bloc à remplacer**

```ada
    TS	: TREE		:= D( CD_IMPL_SMALL, TARGET_TYPE );
    NT	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TS ) ) );
    DT	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TS ) ) );

    NX, DX, NY, DY  : LONG_INTEGER;
```

**Bloc à insérer à la place**

```ada
    use ENTIERS_EXACTS;
    TS	: TREE		:= D( CD_IMPL_SMALL, TARGET_TYPE );
    NT	: ENTIER_EXACT	:= TERME_SMALL( TS, NUMERATEUR => TRUE );			--| lot 43 : termes exacts
    DT	: ENTIER_EXACT	:= TERME_SMALL( TS, NUMERATEUR => FALSE );

    NX, DX, NY, DY  : ENTIER_EXACT;
```

### CODE_FIXED_MUL_DIV_CONVERSION, SMALL_OF : termes exacts

**Ancre**

```ada
    end	INTEGER_OPERAND;

		-----------
```

**Bloc à remplacer**

```ada
    procedure	SMALL_OF  ( PRM : TREE;  N, D_OUT : out LONG_INTEGER )
    is		-----------
      SP  : TREE	:= D( CD_IMPL_SMALL, FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM ) ) );
    begin
      N	  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SP ) ) );
      D_OUT := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SP ) ) );
```

**Bloc à insérer à la place**

```ada
    procedure	SMALL_OF  ( PRM : TREE;  N, D_OUT : out ENTIER_EXACT )
    is		-----------
      SP  : TREE	:= D( CD_IMPL_SMALL, FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM ) ) );
    begin
      N	  := TERME_SMALL( SP, NUMERATEUR => TRUE );
      D_OUT := TERME_SMALL( SP, NUMERATEUR => FALSE );
```

### CODE_FIXED_MUL_DIV_CONVERSION : « * » (FIX * INT, INT * FIX, FIX * FIX sur 128 bits)

**Ancre**

```ada
        CODE_EXP( PRM_1 );						-- rX
        CODE_EXP( INT_2 );						-- K nu
        PUT_LINE( tab & "MUL" );					-- rX.K : exact en small source
```

**Bloc à remplacer**

```ada
        EMIT_FIXED_RESCALE( NX * DT, DX * NT );				-- source -> cible (souvent identite)

      elsif  INT_1 /= TREE_VOID  then					-- INT * FIX (symetrie)
        SMALL_OF( PRM_2, NY, DY );
        CODE_EXP( PRM_2 );
        CODE_EXP( INT_1 );
        PUT_LINE( tab & "MUL" );
        EMIT_FIXED_RESCALE( NY * DT, DY * NT );

      else								-- FIX * FIX
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        CODE_EXP( PRM_1 );						-- rX
        CODE_EXP( PRM_2 );						-- rY
        PUT_LINE( tab & "MUL" );					-- rX.rY (64 bits -- dette overflow P2)
        EMIT_FIXED_RESCALE( NX * NY * DT, DX * DY * NT );
```

**Bloc à insérer à la place**

```ada
        EMIT_FIXED_RESCALE( PRODUIT( NX, DT ), PRODUIT( DX, NT ) );	-- source -> cible (souvent identite)

      elsif  INT_1 /= TREE_VOID  then					-- INT * FIX (symetrie)
        SMALL_OF( PRM_2, NY, DY );
        CODE_EXP( PRM_2 );
        CODE_EXP( INT_1 );
        PUT_LINE( tab & "MUL" );
        EMIT_FIXED_RESCALE( PRODUIT( NY, DT ), PRODUIT( DY, NT ) );

      else								-- FIX * FIX
	--| Lot 43 (LRM 4.5.5) : rep = trunc( rX.rY.M / D ), M / D = NX.NY.DT / (DX.DY.NT)
	--| reduit exactement. Produit rX.M.rY sur 128 bits par CVTIX (plus de MUL 64 bits
	--| avant recadrage), puis D en facteurs si D >= 2**63.
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        declare
	NUM	: ENTIER_EXACT	:= PRODUIT( PRODUIT( NX, NY ), DT );
	DEN	: ENTIER_EXACT	:= PRODUIT( PRODUIT( DX, DY ), NT );
	G	: ENTIER_EXACT	:= PGCD( NUM, DEN );
	M	: ENTIER_EXACT	:= QUOTIENT( NUM, G );
	DV	: ENTIER_EXACT	:= QUOTIENT( DEN, G );
	D1	: ENTIER_EXACT	:= DV;
        begin
	if  not TIENT_64( M )  then
	  TROU( "FIX * FIX : multiplicateur >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
	end if;
	if  not TIENT_64( D1 )  then						-- premier facteur de D : sa part
	  D1 := PGCD( DV, EXACT( DEUX_PUISSANCE_62 ) );					-- en puissance de 2 (EMIT_DIVISEUR_EXACT
	end if;									-- fait le reste)
	CODE_EXP( PRM_1 );							-- rX
	if  not EGAL( M, EXACT( 1 ) )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
	  PUT_LINE( tab & "MUL" );						-- rX.M (M = 1 pour des smalls binaires)
	end if;
	CODE_EXP( PRM_2 );							-- rY
	PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( D1 ) );
	PUT_LINE( tab & "CVTIX" );						-- trunc( rX.M.rY / D1 ), 128 bits
	EMIT_DIVISEUR_EXACT( QUOTIENT( DV, D1 ) );
        end;
```

### CODE_FIXED_MUL_DIV_CONVERSION : « / » (FIX / INT, FIX / FIX sans pré-troncature)

**Ancre**

```ada
      if  INT_2 /= TREE_VOID  then					-- FIX / INT (elision)
        SMALL_OF( PRM_1, NX, DX );
        CODE_EXP( PRM_1 );
```

**Bloc à remplacer**

```ada
        EMIT_FIXED_RESCALE( NX * DT, DX * NT );				-- pre-scale (Q4)
        CODE_EXP( INT_2 );
        EMIT_ZERO_CHECK;
        PUT_LINE( tab & "DIV" );					-- troncature (Q3)

      else								-- FIX / FIX
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        CODE_EXP( PRM_1 );
        EMIT_FIXED_RESCALE( NX * DY * DT, DX * NY * NT );		-- pre-multiplication (Q4)
        CODE_EXP( PRM_2 );
        EMIT_ZERO_CHECK;
        PUT_LINE( tab & "DIV" );
```

**Bloc à insérer à la place**

```ada
        EMIT_FIXED_RESCALE( PRODUIT( NX, DT ), PRODUIT( DX, NT ) );	-- pre-scale : exact par l'identite
        CODE_EXP( INT_2 );						-- trunc( trunc( a/b ) / K ) = trunc( a/(b.K) )
        EMIT_ZERO_CHECK;
        PUT_LINE( tab & "DIV" );					-- troncature (Q3)

      else								-- FIX / FIX
	--| Lot 43 (LRM 4.5.5) : rep = trunc( rX.M / (rY.D) ), M / D = NX.DY.DT / (DX.NY.NT)
	--| reduit exactement : CVTIX( rX, M, rY ) = trunc( rX.M / rY ) sur 128 bits, puis
	--| division par D (meme identite). Plus de pre-troncature de rX.
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        declare
	NUM	: ENTIER_EXACT	:= PRODUIT( PRODUIT( NX, DY ), DT );
	DEN	: ENTIER_EXACT	:= PRODUIT( PRODUIT( DX, NY ), NT );
	G	: ENTIER_EXACT	:= PGCD( NUM, DEN );
	M	: ENTIER_EXACT	:= QUOTIENT( NUM, G );
	DV	: ENTIER_EXACT	:= QUOTIENT( DEN, G );
        begin
	if  not TIENT_64( M )  then
	  TROU( "FIX / FIX : multiplicateur >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
	end if;
	CODE_EXP( PRM_1 );							-- rX
	PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
	CODE_EXP( PRM_2 );							-- rY
	EMIT_ZERO_CHECK;
	PUT_LINE( tab & "CVTIX" );						-- trunc( rX.M / rY ), 128 bits
	EMIT_DIVISEUR_EXACT( DV );
        end;
```

### CODE_CONVERSION, FIXED_TARGET : conversion fixe vers fixe, termes exacts

**Ancre**

```ada

	    elsif  SRC_TYPE.TY = DN_FIXED  and then  TARGET_TYPE /= SRC_TYPE  then
	      declare							-- rX deja empile
```

**Bloc à remplacer**

```ada
	        SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	        NS	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SS ) ) );
	        DS	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SS ) ) );
	        NT	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
	        DT	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );
	      begin
	        EMIT_FIXED_RESCALE( NS * DT, DS * NT );							-- identite si rationnels reduits egaux
```

**Bloc à insérer à la place**

```ada
	        use ENTIERS_EXACTS;
	        SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	      begin										--| lot 43 : termes exacts
	        EMIT_FIXED_RESCALE( PRODUIT( TERME_SMALL( SS, TRUE ), TERME_SMALL( TARGET_SMALL, FALSE ) ),
			    PRODUIT( TERME_SMALL( SS, FALSE ), TERME_SMALL( TARGET_SMALL, TRUE ) ) );	-- identite si rationnels reduits egaux
```

