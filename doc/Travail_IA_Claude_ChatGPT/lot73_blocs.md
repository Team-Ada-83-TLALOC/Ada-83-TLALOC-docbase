# Lot 73 : valeurs statiques, 'BASE, littéraux chaîne, with des sous-unités, NAME_ERROR

Note de conception : `claude/conception_lot73.md` (validée ; réalisation au § 9). Patch : `lot73.patch`, relatif au lot 72 (`d1d27eb8`). Témoins : `claude/temoins_lot73.md`.

**Contenu.**
- `FIXES.CODE_VALEUR_STATIQUE` : point d'émission unique d'une valeur statique — double le plus proche en base 2 (`CODE_VALEUR_FLOTTANTE`), entier hors du type de base → CONSTRAINT_ERROR, nombre nommé émis par sa valeur.
- Bornes statiques d'un type sans patron (`'BASE'FIRST` / `'BASE'LAST` d'un prédéfini).
- Comparaison de deux littéraux chaîne faite à la compilation.
- Annexe `<unité>.WFINC` des sous-unités (inclusions de leurs `with`), incluse en tête du `.FINC` du parent.
- `TEXT_IO.CREATE` : NAME_ERROR pour ENOENT, ENOTDIR, ENAMETOOLONG.

**Runtime.** `bin/text_io.adb` change : recompiler la bibliothèque prédéfinie.

**`TLALOC.X86_64LFAS` : à garder tel quel pour ce lot.** Ses inclusions ajoutées à la main (APPELS_SYSTEME, DIRECT_IO, GRMR_TBL, GRMR_OPS, LEX) deviennent inutiles avec les `.WFINC`. Vérifié : sans elles, le TLALOC du lot 73 se relie, et le compilateur obtenu se reproduit à l'identique ; `BIND TLALOC` produit alors le même fichier, aux lignes vides près. Mais l'amorçage passe par le T2 du lot 72, qui ne produit pas de `.WFINC` : il faut encore ces inclusions pour relier le premier compilateur. On pourra les retirer, ou reprendre `BIND TLALOC`, quand un T2 du lot 73 sera en place.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `text_io.adb`

### TEXT_IO.CREATE (NAME_ERROR selon errno)

**Ancre**

```ada
      return;
    end if;
    ERR_OR_ID := CREATE_SYSTEM_CALL( NAME );
    if  ERR_OR_ID >= 0  then
      RESET_BUFFER( ERR_OR_ID );
      INSTALLER( FILE, ERR_OR_ID, NAME, MODE );
```

**Bloc à remplacer**

```ada
    else
```

**Bloc à insérer à la place**

```ada
    elsif  ERR_OR_ID = -2  or else  ERR_OR_ID = -20  or else  ERR_OR_ID = -36  then			--| lot 73 : ENOENT, ENOTDIR, ENAMETOOLONG --
      raise NAME_ERROR;									--| le nom n'identifie pas de fichier externe
    else											--| (LRM 14.2.1(3)) ; repertoire inexistant
```


## `expander-expressions-appels.adb`

### COMPOSITE_OPERATORS (deux litteraux chaine compares a la compilation)

**Ancre**

```ada
        declare
	PRM1_TYPE : TREE := D( SM_EXP_TYPE, PRM_1 );
        begin
	if  PRM1_TYPE = TREE_VOID  or else  PRM1_TYPE.TY = DN_VOID  then					-- litteral/agregat : regarder l'autre operande
	  PRM1_TYPE := D( SM_EXP_TYPE, PRM_2 );
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if  ( PRM1_TYPE = TREE_VOID  or else  PRM1_TYPE.TY = DN_VOID )
	  and then  PRM_1.TY = DN_STRING_LITERAL  and then  PRM_2.TY = DN_STRING_LITERAL
	then
			--| Lot 73 : deux litteraux chaine ( "ABC" = "ABC", ce2203a ) -- le
			--| frontal ne leur donne pas de type ; la comparaison, sur des valeurs
			--| connues, est faite a la compilation (ordre des positions des
			--| caracteres, LRM 4.5.2).  Avant : comparaison de deux ADRESSES.
	  declare
		----------
	    function	TEXTE	( LIT :TREE )	return STRING
	    is		----------
	      CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LIT ) );
	      RES	: STRING( 1 .. CHN'LENGTH );
	      N	: NATURAL		:= 0;
	      K	: POSITIVE	:= CHN'FIRST + 1;
	    begin
	      while  K <= CHN'LAST - 1  loop
	        N := N + 1;
	        RES( N ) := CHN( K );
	        if  CHN( K ) = '"'  then  K := K + 1;  end if;					--| guillemet double
	        K := K + 1;
	      end loop;
	      return  RES( 1 .. N );
	    end	TEXTE;
		-----
	  begin
	   declare
	    G		:constant STRING	:= TEXTE( PRM_1 );
	    DR		:constant STRING	:= TEXTE( PRM_2 );
	    VRAI		: BOOLEAN;
	   begin
	    if     OP_STR = """="""   then  VRAI := G = DR;
	    elsif  OP_STR = """/="""  then  VRAI := G /= DR;
	    elsif  OP_STR = """<"""   then  VRAI := G < DR;
	    elsif  OP_STR = """<="""  then  VRAI := G <= DR;
	    elsif  OP_STR = """>"""   then  VRAI := G > DR;
	    elsif  OP_STR = """>="""  then  VRAI := G >= DR;
	    else
	      TROU( "COMPOSITE_OPERATORS : operateur sur deux litteraux chaine", PRM_1 );
	      VRAI := FALSE;
	    end if;
	    if  VRAI  then  PUT_LINE( tab & "LI" & tab & "1" );
	    else  PUT_LINE( tab & "LI" & tab & "0" );
	    end if;
	   end;
	  end;
	  return;
	end if;
```


## `expander-expressions-attributs.adb`

### CODE_SCALAR_SUBTYPE_FIRST_LAST

**Ancre**

```ada


		------------------------------
    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN )
    is		------------------------------
      SUBTYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID ) );
```

**Bloc à remplacer**

```ada
      TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );

    begin
```

**Bloc à insérer à la place**

```ada
      NIV		: TREE		:= D( CD_LEVEL, TYPE_SPEC );
      TYPE_LVL	: INTEGER;

    begin
      if  not ( ( NIV.PT = HI  and then  NIV.NOTY = DN_NUM_VAL )					--| lot 73 : type sans patron (base d'un
	      or else  ( NIV.PT = P  and then  NIV.TY = DN_NUM_VAL ) )				--| predefini : DURATION'BASE, FLOAT'BASE) --
        and then  D( SM_RANGE, TYPE_SPEC ) /= TREE_VOID						--| bornes statiques du frontal (LRM 3.5)
        and then  D( SM_RANGE, TYPE_SPEC ).TY = DN_RANGE
      then
        declare
	BORNE	: TREE;
        begin
	if  IS_LAST  then  BORNE := D( AS_EXP2, D( SM_RANGE, TYPE_SPEC ) );
	else  BORNE := D( AS_EXP1, D( SM_RANGE, TYPE_SPEC ) );
	end if;
	if  D( SM_VALUE, BORNE ) /= TREE_VOID  then
	  FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, BORNE ), TYPE_SPEC );
	  return;
	end if;
        end;
      end if;
      TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );

```


## `expander-expressions-fixes.adb`

### CODE_VALEUR_FLOTTANTE et CODE_VALEUR_STATIQUE (nouvelles procedures, fin de FIXES)

**Ancre**

```ada

  end	CODE_FIXED_MUL_DIV_CONVERSION;
	-----------------------------


	-----
```

**Bloc à insérer après l'ancre**

```ada

			------------------------
  procedure		CODE_VALEUR_FLOTTANTE	( VALUE :TREE )
  is			------------------------
	--| Lot 73 (LRM 4.9, 4.10) : valeur statique reelle (rationnel exact N/D du
	--| frontal) dans un flottant : double IEEE le plus proche (arrondi au pair),
	--| calcule EXACTEMENT par ENTIERS_EXACTS, emis en litteral de base 2
	--| ( LIF 2#1.bbb#E+e ), converti exactement par FLOAT_IO.GET (lot 7).
	--| On cherche s tel que q = N.2**s / D tienne dans 2**52 .. 2**53 - 1 ;
	--| la valeur est alors (q / 2**52) . 2**(52 - s).
    use ENTIERS_EXACTS;
    N		: ENTIER_EXACT	:= LIRE( PRINT_NUM( D( XD_NUMER, VALUE ) ) );
    DN		: ENTIER_EXACT	:= LIRE( PRINT_NUM( D( XD_DENOM, VALUE ) ) );
    NEGATIVE	: BOOLEAN		:= N.NEGATIF;
    DEUX_52	: constant LONG_INTEGER	:= 4_503_599_627_370_496;
    S		: INTEGER;
    NUM, DEN	: ENTIER_EXACT;
    Q, R2	: ENTIER_EXACT;
    QV		: LONG_INTEGER	:= 0;

		----------
    function	PUISSANCE_2	( K :NATURAL )	return ENTIER_EXACT
    is		----------
      P		: ENTIER_EXACT	:= EXACT( 1 );
      RESTE_K	: NATURAL		:= K;
    begin
      while  RESTE_K >= 30  loop
        P := PRODUIT( P, EXACT( 2 ** 30 ) );
        RESTE_K := RESTE_K - 30;
      end loop;
      return  PRODUIT( P, EXACT( 2 ** RESTE_K ) );
    end	PUISSANCE_2;
	----------

		-------
    procedure	FRACTION
    is		-------
    begin
      if  S >= 0  then
        NUM := PRODUIT( N, PUISSANCE_2( S ) );
        DEN := DN;
      else
        NUM := N;
        DEN := PRODUIT( DN, PUISSANCE_2( -S ) );
      end if;
      Q := QUOTIENT( NUM, DEN );
    end	FRACTION;
	--------

		-----
    function	EXPO	( E :INTEGER )	return STRING
    is		-----
    begin
      if  E < 0  then  return  "-" & IMAGE( -E );
      else  return  "+" & IMAGE( E );
      end if;
    end	EXPO;
	-----

  begin
    if  EST_NUL( N )  then
      PUT_LINE( tab & "LIF" & tab & "0.0" );
      return;
    end if;
    if  NEGATIVE  then  N := OPPOSE( N );  end if;
    if  DN.NEGATIF  then  DN := OPPOSE( DN );  NEGATIVE := not NEGATIVE;  end if;

    S := 52 + ( IMAGE_EXACTE( DN )'LENGTH - IMAGE_EXACTE( N )'LENGTH ) * 3322 / 1000;
    for  ESSAI  in 1 .. 64  loop
      FRACTION;
      if  not TIENT_64( Q )  then
        S := S - 8;
      else
        QV := VALEUR_64( Q );
        if  QV >= 2 * DEUX_52  then
	S := S - 1;
        elsif  QV = 0  then
	S := S + 8;
        elsif  QV < DEUX_52  then
	S := S + 1;
        else
	exit;
        end if;
      end if;
    end loop;

    R2 := PRODUIT( RESTE( NUM, DEN ), EXACT( 2 ) );						--| arrondi au plus proche, au pair
    if  VALEUR_64( QUOTIENT( R2, DEN ) ) >= 1  then
      if  not EGAL( R2, DEN )  or else  QV mod 2 = 1  then
        QV := QV + 1;
      end if;
    end if;
    if  QV = 2 * DEUX_52  then
      QV := DEUX_52;
      S := S - 1;
    end if;

    if  52 - S > 1023  or else  52 - S < -1022  then
      TROU( "CODE_VALEUR_FLOTTANTE : hors des doubles normalises" );
    end if;

    declare
      BITS	: STRING( 1 .. 52 );
      M	: LONG_INTEGER	:= QV - DEUX_52;
      DERNIER	: NATURAL		:= 1;
    begin
      for  K  in reverse BITS'RANGE  loop
        BITS( K ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + INTEGER( M mod 2 ) );
        M := M / 2;
      end loop;
      for  K  in BITS'RANGE  loop
        if  BITS( K ) = '1'  then  DERNIER := K;  end if;
      end loop;
      PUT_LINE( tab & "LIF" & tab & "2#1." & BITS( 1 .. DERNIER ) & "#E" & EXPO( 52 - S ) );
    end;
    if  NEGATIVE  then
      PUT_LINE( tab & "FNEG" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_VALEUR_FLOTTANTE : valeur statique de plus de 160 chiffres" );

  end	CODE_VALEUR_FLOTTANTE;
	------------------------


			--------------------
  procedure		CODE_VALEUR_STATIQUE	( VALUE, CIBLE :TREE )
  is			--------------------
	--| Lot 73 (LRM 4.9, 4.10) : point d'emission unique d'une valeur statique (SM_VALUE)
	--| dans le type CIBLE -- litteral, nombre nomme, constante statique :
	--|   . CIBLE fixe, valeur reelle : representation exacte (lot 42) ;
	--|   . valeur reelle sinon : double le plus proche (CODE_VALEUR_FLOTTANTE) ;
	--|   . valeur entiere : LI si elle tient dans 64 bits, sinon CONSTRAINT_ERROR
	--|     (hors du type de base, LRM 4.10, 11.1 ; NUMERIC_ERROR admis aussi).
    use ENTIERS_EXACTS;
    T		: TREE		:= CIBLE;
    E		: ENTIER_EXACT;

		------------
    function	DANS_LA_BASE	( V :LONG_INTEGER )	return BOOLEAN
    is		------------
		--| Cible entiere : V dans l'intervalle (statique) du type de BASE, sinon
		--| la conversion implicite leve CONSTRAINT_ERROR (2_147_483_648 in INTEGER).
      BASE	: TREE;
      R		: TREE;
      B1, B2	: ENTIER_EXACT;
    begin
      if  T = TREE_VOID  or else  T.TY /= DN_INTEGER  then
        return  TRUE;
      end if;
      BASE := D( SM_BASE_TYPE, T );
      if  BASE = TREE_VOID  or else  BASE = TREE_NIL  then
        BASE := T;
      end if;
      R := D( SM_RANGE, BASE );
      if  R = TREE_VOID  or else  R.TY /= DN_RANGE
        or else  D( SM_VALUE, D( AS_EXP1, R ) ) = TREE_VOID  or else  D( SM_VALUE, D( AS_EXP2, R ) ) = TREE_VOID
      then
        return  TRUE;
      end if;
      B1 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP1, R ) ) ) );
      B2 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP2, R ) ) ) );
      if  not TIENT_64( B1 )  or else  not TIENT_64( B2 )  then
        return  TRUE;
      end if;
      return  V >= VALEUR_64( B1 )  and then  V <= VALEUR_64( B2 );
    end	DANS_LA_BASE;
	------------

  begin
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  VALUE.PT /= HI  and then  VALUE.TY = DN_REAL_VAL  then
      if  T /= TREE_VOID  and then  T.TY = DN_FIXED  then
        CODE_STATIC_FIXED_VALUE( VALUE, T );
      else
        CODE_VALEUR_FLOTTANTE( VALUE );
      end if;
      return;
    end if;

    E := LIRE( PRINT_NUM( VALUE ) );
    if  TIENT_64( E )  and then  DANS_LA_BASE( VALEUR_64( E ) )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( E ) );
    else
      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| hors du type de base
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_VALEUR_STATIQUE : valeur statique de plus de 160 chiffres" );

  end	CODE_VALEUR_STATIQUE;
	--------------------

```


## `expander-expressions.adb`

### Specification interne de FIXES (CODE_VALEUR_STATIQUE)

**Ancre**

```ada

    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;
    procedure CODE_FIXED_MUL_DIV_CONVERSION ( CONVERSION : TREE );
    procedure EMIT_FIXED_RESCALE	( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT );
    function  TERME_SMALL		( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT;
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_VALEUR_STATIQUE	( VALUE, CIBLE :TREE );						--| lot 73 : valeur statique dans le type CIBLE
```

### CODE_USED_OBJECT_ID

**Ancre**

```ada
      LOAD_MEM( DEFN );

    when DN_NUMBER_ID			=>
      if  VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ) /= TREE_VOID  then	--| lot 42 : nombre nomme reel en contexte
        CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ),	--| fixe (SM_EXP_TYPE = type du contexte,
			   FULL_TYPE_VIEW( D( SM_EXP_TYPE, USED_OBJECT_ID ) ) );			--| pose par RESOLVE_EXP comme pour un
```

**Bloc à remplacer**

```ada
      else											--| litteral)
```

**Bloc à insérer à la place**

```ada
      elsif  D( SM_VALUE, USED_OBJECT_ID ) /= TREE_VOID  then						--| lot 73 : valeur statique du nombre
        FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, USED_OBJECT_ID ), D( SM_EXP_TYPE, USED_OBJECT_ID ) );	--| nomme (LRM 3.2.2), pas le code de son
      else											--| expression (- 2**63, reels universels)
```

### CODE_SELECTED (constante statique scalaire P.C)

**Ancre**

```ada
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR & "_disp" );

	  elsif  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
	  or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) )
	  then
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( SM_VALUE, DESIGNATOR ) ) );
```

**Bloc à insérer à la place**

```ada
	    FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, DESIGNATOR ),						--| lot 73 : P.C statique reelle
				    FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) );		--| ou hors 64 bits
```

### CODE_SELECTED (nombre nomme P.N)

**Ancre**

```ada

        elsif  DESIGNATOR_DEFN.TY = DN_NUMBER_ID  or  DESIGNATOR_DEFN.TY = DN_ENUMERATION_ID  then
	if  not IS_SOURCE  then									-- pas d'objet, pas d'adresse (n 96)
	  PUT_LINE( "; CODE_SELECTED : adresse d'un nombre nomme / litteral d'enumeration" );
	  raise PROGRAM_ERROR;
	end if;
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( SM_VALUE, DESIGNATOR ) )	);
```

**Bloc à insérer à la place**

```ada
	FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, DESIGNATOR ), D( SM_EXP_TYPE, DESIGNATOR ) );		--| lot 73 : SYSTEM.TICK, SYSTEM.MIN_INT
```

### CODE_NUMERIC_LITERAL

**Ancre**

```ada

    if  VAL.PT = HI  and then  VAl.NOTY = DN_NUM_VAL							-- Valuer entiere courte
    then
      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, NUMERIC_LITERAL ) ) );

    elsif  VAL.TY = DN_NUM_VAL  then									-- Valeur entiere longue INTEGER
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( VAL ) );
```

**Bloc à insérer à la place**

```ada
      FIXES.CODE_VALEUR_STATIQUE( VAL, NUM_LIT_TYPE );							--| lot 73 : hors 64 bits -> CONSTRAINT_ERROR
```


## `expander-structures.adb`

### Declarations anticipees et CODE_COMPILATION_UNIT (annexe .WFINC)

**Ancre**

```ada
  THE_COMPILATION_UNIT	: TREE;

  package CODI	renames EXPANDER.UTILS;
  use CODI;

  procedure CODE_TRANS_WITH_INCLUDES ( COMPILATION_UNIT :TREE );
```

**Bloc à remplacer**

```ada

			--^^^^^^^^^^^^^^^^^^^^^--
  procedure		  CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE )
  is			-------------------------

    UNIT_ALL_DECL		: TREE	:= D( AS_ALL_DECL, COMPILATION_UNIT );
  begin
    CODI.CUR_LEVEL	    := 0;
    CODI.ENCLOSING_BODY := TREE_VOID;
    THE_COMPILATION_UNIT := COMPILATION_UNIT;

    CODE_WITH_CONTEXT( D( AS_CONTEXT_ELEM_S, COMPILATION_UNIT ),
			EMIT_INCLUDES => UNIT_ALL_DECL.TY /= DN_SUBUNIT );
    if  UNIT_ALL_DECL.TY /= DN_SUBUNIT  then
      CODE_TRANS_WITH_INCLUDES( COMPILATION_UNIT );
```

**Bloc à insérer à la place**

```ada
  procedure INCLURE_ANNEXES_DES_SOUCHES ( UNIT_BODY :TREE );							--| lot 73

			--^^^^^^^^^^^^^^^^^^^^^--
  procedure		  CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE )
  is			-------------------------

    UNIT_ALL_DECL		: TREE	:= D( AS_ALL_DECL, COMPILATION_UNIT );
  begin
    CODI.CUR_LEVEL	    := 0;
    CODI.ENCLOSING_BODY := TREE_VOID;
    THE_COMPILATION_UNIT := COMPILATION_UNIT;

    if  UNIT_ALL_DECL.TY = DN_SUBUNIT  then
			--| Lot 73 : le FINC d'une sous-unite est inclus DANS le corps de son parent
			--| (namespace imbrique) : les inclusions de ses with n'y ont pas leur place.
			--| Elles vont dans l'annexe <unite>.WFINC, que l'unite parente inclut a son
			--| niveau bibliotheque (INCLURE_ANNEXES_DES_SOUCHES), avec celles des souches
			--| de la sous-unite elle-meme.
      CODI.OUVRIR_ANNEXE( ".WFINC" );
      CODE_WITH_CONTEXT( D( AS_CONTEXT_ELEM_S, COMPILATION_UNIT ), EMIT_INCLUDES => TRUE );
      INCLURE_ANNEXES_DES_SOUCHES( D( AS_SUBUNIT_BODY, UNIT_ALL_DECL ) );
      CODI.FERMER_ANNEXE;
    else
      CODE_WITH_CONTEXT( D( AS_CONTEXT_ELEM_S, COMPILATION_UNIT ), EMIT_INCLUDES => TRUE );
      CODE_TRANS_WITH_INCLUDES( COMPILATION_UNIT );
      INCLURE_ANNEXES_DES_SOUCHES( UNIT_ALL_DECL );
```

### CODE_WITH_CONTEXT, INSERT_WITHED_UNIT (annexe d'une sous-unite)

**Ancre**

```ada
    CONTEXT_ELEM		: TREE;
		------------------
    procedure	INSERT_WITHED_UNIT  ( DEFN :TREE )
    is
    begin
      if  EMIT_INCLUDES
```

**Bloc à remplacer**

```ada
        and then  D( SM_FIRST, D( AS_SOURCE_NAME, D( AS_ALL_DECL, THE_COMPILATION_UNIT ) ) ) /= DEFN	--| lot 68 : corps qui withe sa
```

**Bloc à insérer à la place**

```ada
        and then  ( D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY = DN_SUBUNIT					--| lot 73 : annexe d'une sous-unite
	        or else  D( SM_FIRST, D( AS_SOURCE_NAME, D( AS_ALL_DECL, THE_COMPILATION_UNIT ) ) ) /= DEFN )	--| lot 68 : corps qui withe sa
```

### INCLURE_ANNEXES_DES_SOUCHES (nouvelle procedure)

**Ancre**

```ada
    end loop;

  end	CODE_WITH_CONTEXT;
	-----------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------------------
  procedure		INCLURE_ANNEXES_DES_SOUCHES	( UNIT_BODY :TREE )
  is			---------------------------
		--| Lot 73 (LRM 10.2) : pour chaque souche ( is separate ) de la partie declarative
		--| de l'unite, inclure l'annexe <unite>-<souche>.WFINC ecrite a la compilation de
		--| la sous-unite : ses with sont inclus au niveau bibliotheque, AVANT
		--| l'elaboration de l'unite (un corps de paquetage separe s'elabore avec elle).
    BODY_PART	: TREE;
    ITEM_SEQ	: SEQ_TYPE;
    ITEM		: TREE;
    UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
    PREFIXE		:constant STRING	:= UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 );
  begin
    if  UNIT_BODY.TY /= DN_SUBPROGRAM_BODY  and then  UNIT_BODY.TY /= DN_PACKAGE_BODY  then
      return;
    end if;
    BODY_PART := D( AS_BODY, UNIT_BODY );
    if  BODY_PART.TY /= DN_BLOCK_BODY  then
      return;
    end if;
    ITEM_SEQ := LIST( D( AS_ITEM_S, BODY_PART ) );
    while  not IS_EMPTY( ITEM_SEQ )  loop
      POP( ITEM_SEQ, ITEM );
      if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
        and then  D( AS_BODY, ITEM ).TY = DN_STUB
      then
        declare
	NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) );
        begin
	if  ITEM.TY = DN_SUBPROGRAM_BODY  then
	  PUT_LINE( "include '" & PREFIXE & '-' & LETTERED_SUBNAME( NOM ) & ".WFINC'" );
	else
	  PUT_LINE( "include '" & PREFIXE & '-' & NOM & ".WFINC'" );
	end if;
        end;
      end if;
    end loop;
  end	INCLURE_ANNEXES_DES_SOUCHES;
	---------------------------


```


## `expander-utils.adb`

### Variables du corps de UTILS (FA, NOM_UNITE)

**Ancre**

```ada
					-----
	package body			UTILS
is					-----

  INT_LABEL	: LABEL_TYPE	:= 1;
  FS		: FILE_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
  FA		: FILE_TYPE;										--| lot 73 : fichier annexe (OUVRIR_ANNEXE)
  NOM_UNITE	: STRING( 1 .. 512 );									--| lot 73 : nom du FINC sans .FINC
  NOM_UNITE_LEN	: NATURAL		:= 0;
```

### OPEN_OUTPUT_FILE

**Ancre**

```ada
			--^^^^^^^^^^^^^^^^--
  procedure		  OPEN_OUTPUT_FILE		( FILE_NAME :STRING )
  is			--------------------

  begin
    CREATE ( FS, OUT_FILE, FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 ) & ".FINC" );				-- FASM INCLUDE
```

**Bloc à insérer après l'ancre**

```ada
    NOM_UNITE_LEN := FILE_NAME'LENGTH - 4;
    NOM_UNITE( 1 .. NOM_UNITE_LEN ) := FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 );
```

### OUVRIR_ANNEXE, FERMER_ANNEXE (nouvelles procedures)

**Ancre**

```ada
    CLOSE ( FS );

  end	CLOSE_OUTPUT_FILE;
	-----------------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^--
  procedure		  OUVRIR_ANNEXE		( SUFFIXE :STRING )
  is			-----------------
		--| Lot 73 : fichier annexe de l'unite en cours, <unite><SUFFIXE>, a cote de son
		--| FINC ; la sortie y est dirigee jusqu'a FERMER_ANNEXE.
  begin
    CREATE( FA, OUT_FILE, NOM_UNITE( 1 .. NOM_UNITE_LEN ) & SUFFIXE );
    SET_OUTPUT( FA );
  end	OUVRIR_ANNEXE;
	-------------


			--^^^^^^^^^^^^^--
  procedure		  FERMER_ANNEXE
  is			-----------------
  begin
    SET_OUTPUT( FS );
    CLOSE( FA );
  end	FERMER_ANNEXE;
	-------------


```


## `expander.adb`

### Specification de CODI (OUVRIR_ANNEXE, FERMER_ANNEXE)

**Ancre**

```ada
    LOOP_OP_GT_LT			: LOOP_CODE;							--| DE MEME

    TYPE_SYMREP			: TREE;								--| UTILISE POUR LES OBJECT_DECL VAR CONST

    procedure OPEN_OUTPUT_FILE	( FILE_NAME :STRING );
    procedure CLOSE_OUTPUT_FILE;
```

**Bloc à insérer après l'ancre**

```ada
    procedure OUVRIR_ANNEXE		( SUFFIXE :STRING );							--| lot 73 : <unite>.WFINC (with des sous-unites)
    procedure FERMER_ANNEXE;
```


## `vstat1.ada`

### Temoin vstat1 (fichier nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH SYSTEM;
WITH TEXT_IO;
PROCEDURE VSTAT1 IS
     -- LOT 73 : VALEURS STATIQUES UNIVERSELLES (NOMBRES NOMMES REELS EN
     -- DOUBLE LE PLUS PROCHE, ENTIERS HORS DU TYPE DE BASE, NOMBRES NOMMES
     -- EMIS PAR LEUR VALEUR), 'BASE'FIRST / 'BASE'LAST D'UN PREDEFINI,
     -- COMPARAISON DE DEUX LITTERAUX CHAINE, WITH D'UNE SOUS-UNITE,
     -- TEXT_IO.CREATE DANS UN REPERTOIRE INEXISTANT.
     TIERS     : CONSTANT := 1.0 / 3.0;
     PETIT     : CONSTANT := 2.0 ** (-63);
     MIN_VAL   : CONSTANT := -9_223_372_036_854_775_808;
     MASQUE    : CONSTANT := 2 ** 5 - 1;
     L         : LONG_FLOAT;
     LI        : LONG_INTEGER;
     B         : BOOLEAN;

     PACKAGE P IS
          C : CONSTANT FLOAT := 0.1;
     END P;

     PACKAGE CORPS_SEPARE IS
          VU : INTEGER := 0;
     END CORPS_SEPARE;
     PACKAGE BODY CORPS_SEPARE IS SEPARATE;

     FUNCTION GRAND RETURN BOOLEAN IS
     BEGIN
          RETURN 2_147_483_648 IN INTEGER;
     END GRAND;

BEGIN
     TEST ("VSTAT1", "VALEURS STATIQUES, 'BASE, LITTERAUX CHAINE, " &
                     "WITH D'UNE SOUS-UNITE (LOT 73)");

     L := LONG_FLOAT (SYSTEM.TICK);
     IF L /= 2.0 ** (-29) THEN
          FAILED ("SYSTEM.TICK");
     END IF;
     L := LONG_FLOAT (SYSTEM.FINE_DELTA);
     IF L /= PETIT OR ELSE L * 2.0 ** 63 /= 1.0 THEN
          FAILED ("SYSTEM.FINE_DELTA OU NOMBRE NOMME 2.0 ** (-63)");
     END IF;
     L := TIERS;
     IF ABS (L * 3.0 - 1.0) > 1.0E-15 THEN
          FAILED ("NOMBRE NOMME REEL 1/3");
     END IF;
     L := -TIERS;
     IF L >= 0.0 THEN
          FAILED ("NOMBRE NOMME REEL NEGATIF");
     END IF;
     IF P.C /= 0.1 THEN
          FAILED ("CONSTANTE REELLE STATIQUE PAR NOM DEVELOPPE");
     END IF;

     LI := MIN_VAL;
     IF LI /= LONG_INTEGER'FIRST OR ELSE SYSTEM.MIN_INT /= MIN_VAL THEN
          FAILED ("NOMBRE NOMME -2**63");
     END IF;
     IF IDENT_INT (MASQUE) /= 31 THEN
          FAILED ("NOMBRE NOMME 2**5 - 1");
     END IF;

     BEGIN
          B := GRAND;
          FAILED ("2_147_483_648 IN INTEGER SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR =>
               NULL;
     END;

     IF DURATION'BASE'FIRST > DURATION'FIRST OR ELSE
        FLOAT'BASE'LAST < FLOAT'LAST THEN
          FAILED ("'BASE'FIRST / 'BASE'LAST D'UN PREDEFINI");
     END IF;

     IF NOT ("ABC" = "ABC") OR ELSE "ABC" /= "ABC" OR ELSE
        NOT ("ABC" < "ABD") OR ELSE "B" <= "AZ" OR ELSE
        NOT ("A""B" = "A""B") THEN
          FAILED ("COMPARAISON DE DEUX LITTERAUX CHAINE");
     END IF;

     IF CORPS_SEPARE.VU /= 21 THEN
          FAILED ("WITH D'UNE SOUS-UNITE : VU =" &
                  INTEGER'IMAGE (CORPS_SEPARE.VU));
     END IF;

     DECLARE
          F : TEXT_IO.FILE_TYPE;
     BEGIN
          TEXT_IO.CREATE (F, TEXT_IO.OUT_FILE, "/REPERTOIRE_ABSENT/F");
          FAILED ("CREATE DANS UN REPERTOIRE INEXISTANT");
     EXCEPTION
          WHEN TEXT_IO.NAME_ERROR =>
               NULL;
          WHEN OTHERS =>
               FAILED ("CREATE : AUTRE EXCEPTION QUE NAME_ERROR");
     END;

     RESULT;
END VSTAT1;

WITH VSTAT1_0;
SEPARATE (VSTAT1)
PACKAGE BODY CORPS_SEPARE IS
BEGIN
     VU := VSTAT1_0.SUIVANT;
END CORPS_SEPARE;
```


## `vstat1_0.ada`

### Unite prealable vstat1_0 (fichier nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
PACKAGE VSTAT1_0 IS
     -- LOT 73 : UNITE WITHEE PAR LA SEULE SOUS-UNITE DU TEMOIN VSTAT1 ;
     -- SON ELABORATION DOIT PRECEDER CELLE DU CORPS SEPARE QUI L'EMPLOIE.
     COMPTEUR : INTEGER := 10;
     FUNCTION SUIVANT RETURN INTEGER;
END VSTAT1_0;

PACKAGE BODY VSTAT1_0 IS
     FUNCTION SUIVANT RETURN INTEGER IS
     BEGIN
          COMPTEUR := COMPTEUR + 1;
          RETURN COMPTEUR;
     END SUIVANT;
BEGIN
     COMPTEUR := 20;
END VSTAT1_0;
```

