# Lot 105 : attributs des types fixes (famille c35a*) ; 2 ** 0 à l'exécution

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### EMIT_TERME_SMALL (terme hors de 64 bits : LI 0)

**Ancre**

```ada
      V		: ENTIER_EXACT	:= LIRE( S );
    begin
      if  TIENT_64( V )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( V ) );
      elsif  EGAL( V, OPPOSE( EXACT( LONG_INTEGER'FIRST ) ) )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( LONG_INTEGER'FIRST ) ) );		--| 2**63 : motif non signe
```

**Bloc à remplacer**

```ada
      else
        TROU( "EMIT_FIXED_TYPE_INFO : terme de small au-dela de 2**63 (" & S & ")" );
      end if;
```

**Bloc à insérer à la place**

```ada
      else											--| lot 105 : small sous 2**(-64) (delta
        PUT_LINE( "; small hors de 64 bits : terme inconnu des generiques (" & S & ")" );	--| tres fin, bornes tres petites,
        PUT_LINE( tab & "LI" & tab & "0" );							--| c35a03c) : les attributs sont plies
      end if;											--| par le frontal, aucun generique ne lit
```


## `expander-expressions-appels.adb`

### CODE_DN_BLTN_OPERATOR_ID, 2 ** N (SHL ; LI 1 ; SHR)

**Ancre**

```ada
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FN );					-- N >= 0 : [A, N]
	      PUT_LINE( tab & "FEXP" );
	      PUT_LINE( FIN & ':' );
	    end;

	elsif  PRM_1.TY = DN_NUMERIC_LITERAL  and then  DI( SM_VALUE, PRM_1 ) = 2  then
```

**Bloc à remplacer**

```ada
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "SHL" );
```

**Bloc à insérer à la place**

```ada
	  PUT_LINE( tab & "SHL" );								--| lot 105 : 2 ** N = ( 2 SHL N ) SHR 1 ;
	  PUT_LINE( tab & "LI" & tab & "1" );							--| l'ancien 2 SHL ( N - 1 ) rendait 0
	  PUT_LINE( tab & "SHR" );								--| pour N = 0 (decalage de -1)
```


## `expander-expressions-attributs.adb`

### CODE_FOLDED_ATTRIBUTE (valeur hors de 64 bits : double exact)

**Ancre**

```ada
      elsif  EXP_TYPE /= TREE_VOID  and then  ( EXP_TYPE.TY = DN_FLOAT  or else  EXP_TYPE.TY = DN_UNIVERSAL_REAL )  then	-- rationnel, contexte FLOTTANT ou universel
	--| lot 45 : contexte universal_real (T'SMALL /= 2.0), code en flottant comme toute
	--| expression universal_real ; levait PROGRAM_ERROR (contexte non traite).
	-- A83041C : FLT := D'DELTA -- l'attribut fixed consomme en flottant.
	-- Meme idiome que CODE_SMALL (rationnel -> LONG_FLOAT -> LIF).
        declare											--| lot 92 : quotient calcule par la machine
```

**Bloc à remplacer**

```ada
	NV	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) );	--| (num, den en double, FDIV) -- arrondi
	DV	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) );	--| correct, et independant de l'image
        begin											--| 15 chiffres de FLOAT_IO, que T2
	PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NV ) );				--| n'imprime pas comme T1 au-dela
	PUT_LINE( tab & "CVTIF" );								--| (T'BASE'LARGE, c34004a)
	if  DV /= 1  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DV ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
```

**Bloc à insérer à la place**

```ada
	NV	: LONG_INTEGER;									--| (num, den en double, FDIV) -- arrondi
	DV	: LONG_INTEGER;									--| correct, et independant de l'image
	GRAND	: BOOLEAN	:= FALSE;							--| 15 chiffres de FLOAT_IO, que T2
        begin											--| n'imprime pas comme T1 au-dela
	begin											--| (T'BASE'LARGE, c34004a)
	  NV := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) );
	  DV := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) );
	exception
	  when CONSTRAINT_ERROR =>  GRAND := TRUE;						--| lot 105 : numerateur ou denominateur
	end;											--| hors de 64 bits (small 2**(-63),
	if  GRAND  then										--| c35a04b) : double exact le plus proche
	  FIXES.CODE_VALEUR_STATIQUE( VAL, TREE_VOID );
	else
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NV ) );
	  PUT_LINE( tab & "CVTIF" );
	  if  DV /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DV ) );
	    PUT_LINE( tab & "CVTIF" );
	    PUT_LINE( tab & "FDIV" );
	  end if;
```

### MODELE_RAPPORT (ENTIERS_EXACTS) et RAPPORT_SMALLS (nouvelle)

**Ancre**

```ada
		--------------
    procedure	MODELE_RAPPORT	( SPEC :TREE;  R, MSN, MSD :out LONG_INTEGER )
    is		--------------
	--| Lot 92 (LRM 3.5.9) : small des nombres modeles du sous-type SPEC = MSN / MSD (la
	--| plus grande puissance de 2 <= son delta s'il a un delta propre, sinon le small
	--| d'implementation), et R = small modele / small d'implementation.  R = 0 si ce
```

**Bloc à remplacer**

```ada
	--| rapport n'est pas entier ou si les nombres sortent de LONG_INTEGER.
      IMPL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      ACC	: TREE		:= D( SM_ACCURACY, SPEC );
      B_ACC	: TREE		:= D( SM_ACCURACY, D( SM_BASE_TYPE, SPEC ) );
      I_N, I_D, AN, AD, P	: LONG_INTEGER;
      XN, XD		: LONG_INTEGER	:= 1;

      function  VAL	( N :TREE )	return LONG_INTEGER	is
        S	:constant STRING	:= PRINT_NUM( N );
      begin
        if  S'LENGTH > 18  then  raise CONSTRAINT_ERROR;  end if;
        return  LONG_INTEGER'VALUE( S );
      end	VAL;

    begin
      R := 0;  MSN := 1;  MSD := 1;				--| (Ada 83 : les out ne se relisent pas)
      if  IMPL = TREE_VOID  or else  ACC = TREE_VOID  or else  B_ACC = TREE_VOID  then  return;  end if;
      I_N := VAL( D( XD_NUMER, IMPL ) );  I_D := VAL( D( XD_DENOM, IMPL ) );
      AN  := VAL( D( XD_NUMER, ACC ) );   AD  := VAL( D( XD_DENOM, ACC ) );
      if  PRINT_NUM( D( XD_NUMER, ACC ) ) = PRINT_NUM( D( XD_NUMER, B_ACC ) )
        and then  PRINT_NUM( D( XD_DENOM, ACC ) ) = PRINT_NUM( D( XD_DENOM, B_ACC ) )
      then
        XN := I_N;  XD := I_D;							-- pas de delta propre
      elsif  AN >= AD  then
        P := 1;
        while  2 * P * AD <= AN  loop  P := 2 * P;  end loop;
        XN := P;
      else
        P := 1;
        while  AD > AN * P  loop  P := 2 * P;  end loop;
        XD := P;
      end if;
      MSN := XN;  MSD := XD;
      if  ( XN * I_D ) mod ( XD * I_N ) = 0  then
        R := ( XN * I_D ) / ( XD * I_N );
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR =>  R := 0;
    end	MODELE_RAPPORT;
	--------------


```

**Bloc à insérer à la place**

```ada
	--| rapport n'est pas entier ou ne tient pas en 64 bits.
	--| Lot 105 : calcul exact (ENTIERS_EXACTS) ; un small de 2**(-63) ou moins (c35a03b)
	--| ne tient pas en LONG_INTEGER : MSN = MSD = 0 dit que le small modele n'est pas
	--| representable, R reste exact.
      use ENTIERS_EXACTS;
      IMPL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      ACC	: TREE		:= D( SM_ACCURACY, SPEC );
      B_ACC	: TREE		:= D( SM_ACCURACY, D( SM_BASE_TYPE, SPEC ) );
      I_N, I_D, AN, AD, P, XN, XD, DEUX, NUM, DEN	: ENTIER_EXACT;

      function  ENT	( N :TREE )	return ENTIER_EXACT	is
      begin
        return  LIRE( PRINT_NUM( N ) );
      end	ENT;

      function  INFERIEUR_OU_EGAL	( A, B :ENTIER_EXACT )	return BOOLEAN	is		--| A <= B, A et B positifs
      begin
        return  EGAL( A, B )  or else  ( QUOTIENT( A, B ).LONG = 0  and then  not EGAL( A, B ) );
      end	INFERIEUR_OU_EGAL;

    begin
      R := 0;  MSN := 1;  MSD := 1;				--| (Ada 83 : les out ne se relisent pas)
      if  IMPL = TREE_VOID  or else  ACC = TREE_VOID  or else  B_ACC = TREE_VOID  then  return;  end if;
      I_N := ENT( D( XD_NUMER, IMPL ) );  I_D := ENT( D( XD_DENOM, IMPL ) );
      AN  := ENT( D( XD_NUMER, ACC ) );   AD  := ENT( D( XD_DENOM, ACC ) );
      DEUX := EXACT( 2 );
      XN := EXACT( 1 );  XD := EXACT( 1 );
      if  PRINT_NUM( D( XD_NUMER, ACC ) ) = PRINT_NUM( D( XD_NUMER, B_ACC ) )
        and then  PRINT_NUM( D( XD_DENOM, ACC ) ) = PRINT_NUM( D( XD_DENOM, B_ACC ) )
      then
        XN := I_N;  XD := I_D;							-- pas de delta propre
      elsif  INFERIEUR_OU_EGAL( AD, AN )  then
        P := EXACT( 1 );
        while  INFERIEUR_OU_EGAL( PRODUIT( PRODUIT( DEUX, P ), AD ), AN )  loop  P := PRODUIT( DEUX, P );  end loop;
        XN := P;
      else
        P := EXACT( 1 );
        while  not INFERIEUR_OU_EGAL( AD, PRODUIT( AN, P ) )  loop  P := PRODUIT( DEUX, P );  end loop;
        XD := P;
      end if;
      if  TIENT_64( XN )  and then  TIENT_64( XD )  then
        MSN := VALEUR_64( XN );  MSD := VALEUR_64( XD );
      else
        MSN := 0;  MSD := 0;
      end if;
      NUM := PRODUIT( XN, I_D );
      DEN := PRODUIT( XD, I_N );
      if  EST_NUL( RESTE( NUM, DEN ) )  and then  TIENT_64( QUOTIENT( NUM, DEN ) )  then
        R := VALEUR_64( QUOTIENT( NUM, DEN ) );
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR | TROP_GRAND =>  R := 0;
    end	MODELE_RAPPORT;
	--------------


		--------------
    procedure	RAPPORT_SMALLS	( S1, S2 :TREE;  K :out LONG_INTEGER;  INVERSE :out BOOLEAN )
    is		--------------
	--| Lot 105 : S1 / S2 = K (INVERSE faux) ou 1 / K (INVERSE vrai), K entier de 64 bits ;
	--| K = 0 si le rapport n'est ni l'un ni l'autre.
      use ENTIERS_EXACTS;
      NUM, DEN	: ENTIER_EXACT;
    begin
      K := 0;  INVERSE := FALSE;
      if  S1 = TREE_VOID  or else  S2 = TREE_VOID  then  return;  end if;
      NUM := PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, S1 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, S2 ) ) ) );
      DEN := PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, S1 ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, S2 ) ) ) );
      if  EST_NUL( RESTE( NUM, DEN ) )  and then  TIENT_64( QUOTIENT( NUM, DEN ) )  then
        K := VALEUR_64( QUOTIENT( NUM, DEN ) );
      elsif  EST_NUL( RESTE( DEN, NUM ) )  and then  TIENT_64( QUOTIENT( DEN, NUM ) )  then
        K := VALEUR_64( QUOTIENT( DEN, NUM ) );  INVERSE := TRUE;
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR | TROP_GRAND =>  K := 0;
    end	RAPPORT_SMALLS;
	--------------


```

### MANTISSE_DYNAMIQUE ('LARGE dans un contexte fixe)

**Ancre**

```ada
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "BRA" & tab & L_BCL );
      PUT_LINE( L_SORT & ':' );
      if  LARGE  then
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
        PUT_LINE( tab & "DEC" );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSN ) );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSD ) );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "FDIV" );
        PUT_LINE( tab & "FMUL" );
```

**Bloc à insérer à la place**

```ada
        declare											--| lot 105 : LARGE dans un contexte fixe
	CONTEXTE	: TREE		:= D( SM_EXP_TYPE, ATTRIBUTE );			--| ('FIRST > -T'LARGE, c35a07a) : en
	K		: LONG_INTEGER	:= 0;						--| smalls du contexte, (2**B - 1) * R
	INVERSE	: BOOLEAN		:= FALSE;					--| multiplie par le rapport des smalls
        begin
	if  CONTEXTE /= TREE_VOID  then
	  CONTEXTE := FULL_TYPE_VIEW( CONTEXTE );
	end if;
	if  CONTEXTE /= TREE_VOID  and then  CONTEXTE.TY = DN_FIXED  then
	  RAPPORT_SMALLS( D( CD_IMPL_SMALL, SPEC ), D( CD_IMPL_SMALL, CONTEXTE ), K, INVERSE );
	end if;
	if  K > 0  then
	  PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
	  PUT_LINE( tab & "DEC" );
	  if  R /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
	    PUT_LINE( tab & "MUL" );
	  end if;
	  if  K /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( K ) );
	    if  INVERSE  then  PUT_LINE( tab & "DIV" );  else  PUT_LINE( tab & "MUL" );  end if;
	  end if;
	elsif  MSN /= 0  then
	  PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSN ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSD ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	  PUT_LINE( tab & "FMUL" );
	else											--| small modele hors de 64 bits :
	  PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );					--| (2**B - 1) * R smalls d'implementation
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
	  PUT_LINE( tab & "MUL" );
	  PUT_LINE( tab & "CVTIF" );
	  FIXES.CODE_VALEUR_STATIQUE( D( CD_IMPL_SMALL, SPEC ), TREE_VOID );
	  PUT_LINE( tab & "FMUL" );
	end if;
        end;
```

### CODE_SMALL (contexte fixe ; debordement)

**Ancre**

```ada
      end if;
        declare
	BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
	BASE_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_TYPE );
	BASE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BASE_TYPE_NAME ) );
	SMALL_VAL		: TREE		:= D( CD_IMPL_SMALL, BASE_SPEC );
```

**Bloc à remplacer**

```ada

	NUM_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
	DEN_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	REAL_SMALL	: LONG_FLOAT	:= LONG_FLOAT( NUM_PART ) / LONG_FLOAT( DEN_PART );
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
```

**Bloc à insérer à la place**

```ada
	CONTEXTE		: TREE		:= D( SM_EXP_TYPE, ATTRIBUTE );

	NUM_PART		: LONG_INTEGER;
	DEN_PART		: LONG_INTEGER;
	REAL_SMALL	: LONG_FLOAT;
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
	if  CONTEXTE /= TREE_VOID  then
	  CONTEXTE := FULL_TYPE_VIEW( CONTEXTE );
	end if;
	if  CONTEXTE /= TREE_VOID  and then  CONTEXTE.TY = DN_FIXED  then				--| lot 105 : contexte fixe (X : T :=
	  FIXES.CODE_STATIC_FIXED_VALUE( SMALL_VAL, CONTEXTE );					--| T'SMALL dans une instance, c35a04n) :
	  return;										--| valeur en smalls de T, pas en flottant
	end if;
	begin
	  NUM_PART := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
	  DEN_PART := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	exception
	  when CONSTRAINT_ERROR =>								--| lot 105 : small 2**(-63) ou moins :
	    FIXES.CODE_VALEUR_STATIQUE( SMALL_VAL, TREE_VOID );					--| double exact
	    return;
	end;
	REAL_SMALL := LONG_FLOAT( NUM_PART ) / LONG_FLOAT( DEN_PART );
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION, interception F-D (STANDARD."*")

**Ancre**

```ada
	-- AVANT de coder la source, sinon garde F-A. Critere IDENTIQUE a
	-- celui de la garde (operandes DN_FIXED) : interception >= garde
	-- par construction. NB : SM_EXP_TYPE ABSENT sur le FUNCTION_CALL
	-- ne se teste PAS (sentinelle VOID/NIL incertaine -- lecon F-3).
      if  FULL_TYPE_VIEW( TARGET_TYPE ).TY = DN_FIXED
      and then  SRC_EXP.TY = DN_FUNCTION_CALL
```

**Bloc à remplacer**

```ada
      and then  D( AS_NAME, SRC_EXP ).TY in CLASS_DESIGNATOR				--| lot 81 : pas T'SUCC (X) (c34002a)
      and then  D( SM_DEFN, D( AS_NAME, SRC_EXP ) ).TY = DN_BLTN_OPERATOR_ID	-- pas un "*" utilisateur
      then
        declare
	OP	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, SRC_EXP ) ) );
```

**Bloc à insérer à la place**

```ada
      and then  FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ).TY in CLASS_DESIGNATOR		--| lot 81 : pas T'SUCC (X) (c34002a)
      and then  D( SM_DEFN, FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ) ).TY = DN_BLTN_OPERATOR_ID	-- pas un "*" utilisateur
      then											--| lot 105 : STANDARD."*" (X, Y) (c35a08b)
        declare
	OP	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ) ) );
```


## `expander-expressions-fixes.adb`

### NOM_OPERATEUR (nouvelle)

**Ancre**

```ada

  DEUX_PUISSANCE_62	: constant LONG_INTEGER	:= 4_611_686_018_427_387_904;		--| lot 43 : facteur de 2**62 (diviseurs >= 2**63)



			--------------------
```

**Bloc à insérer après l'ancre**

```ada
		-------------
  function	NOM_OPERATEUR	( NOM :TREE )		return TREE
  is		-------------
	--| Lot 105 : le designateur d'un appel prefixe STANDARD."*" (X, Y) (c35a08b).
  begin
    if  NOM.TY = DN_SELECTED  then
      return D( AS_DESIGNATOR, NOM );
    end if;
    return NOM;
  end	NOM_OPERATEUR;
	-------------


```

### CODE_FIXED_MUL_DIV_CONVERSION (NOM_OPERATEUR)

**Ancre**

```ada
	-- dumps F-0/F-1). Elision FIX.INT integree (ex F-B) : l'idiome
	-- impose par sem est T( A * T(N) ) ; l'operande DN_CONVERSION->FIXED
	-- d'un INTEGER est code NU (rA * N exact, meme small, zero perte).

    TARGET_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, CONVERSION ) );
    FUNCTION_CALL	: TREE		:= D( AS_EXP, CONVERSION );
```

**Bloc à remplacer**

```ada
    OP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, FUNCTION_CALL ) ) );
```

**Bloc à insérer à la place**

```ada
    OP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, NOM_OPERATEUR( D( AS_NAME, FUNCTION_CALL ) ) ) );
```


## `expander-expressions.adb`

### FIXES : specification de NOM_OPERATEUR

**Ancre**

```ada
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;
    procedure CODE_FIXED_MUL_DIV_CONVERSION ( CONVERSION : TREE );
    procedure EMIT_FIXED_RESCALE	( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT );
    function  TERME_SMALL		( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT;
    procedure CODE_VALEUR_STATIQUE	( VALUE, CIBLE :TREE );						--| lot 73 : valeur statique dans le type CIBLE
```

**Bloc à insérer après l'ancre**

```ada
    function  NOM_OPERATEUR		( NOM :TREE )			return TREE;		--| lot 105 : STANDARD."*" -> "*"
```


## `idl-sem_phase-att_walk.adb`

### CHECK_PREFIX_AND_ATTRIBUTE, 'FORE (plus grande borne)

**Ancre**

```ada
	      while U_VAL (10) ** U_VAL (N) * D (SM_ACCURACY, PREFIX_SUBSTRUCT) < U_REAL (1) loop
	        N := N + 1;
	      end loop;
	      ATTRIBUTE_VALUE := U_VAL (N);
	    end;
	  else -- FORE
```

**Bloc à remplacer**

```ada
	    ATTRIBUTE_VALUE := U_VAL (1 + DIGITS_IN_INTEGER_PART (GET_FIXED_BOUND (PREFIX_SUBSTRUCT)));
```

**Bloc à insérer à la place**

```ada
	    declare									--| LOT 105 (LRM 3.5.10) : SIGNE PLUS LES
	      L	: TREE	:= GET_STATIC_VALUE (D (AS_EXP1, D (SM_RANGE, PREFIX_SUBSTRUCT)));	--| CHIFFRES DE LA PARTIE ENTIERE DE LA
	      R	: TREE	:= GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, PREFIX_SUBSTRUCT)));	--| PLUS GRANDE BORNE, AU MOINS UN ("0") :
	      N	: Integer	:= 1;							--| 2 POUR -0.5 .. 0.5, 6 POUR
	    begin									--| -10_000.0 .. 10_000.0 (c35a05a)
	      if L < U_REAL (0) then L := -L; end if;
	      if R < U_REAL (0) then R := -R; end if;
	      if L > R then R := L; end if;
	      while R >= U_REAL (10) loop
	        R := R / U_VAL (10);
	        N := N + 1;
	      end loop;
	      ATTRIBUTE_VALUE := U_VAL (1 + N);
	    end;
```

### REPLIER_ATTRIBUT (nouvelle)

**Ancre**

```ada
        --	, ATTRIBUTE_ID );
        --
        --  -- STORE THE RESOLVED PREFIX
        --  D ( AS_NAME, EXP, PREFIX);
        --END WALK_ATTRIBUTE_FUNCTION;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 105 : DANS LA COPIE D'UNE INSTANCE, UN ATTRIBUT DU MODELE D'UN TYPE FIXE (MANTISSA, LARGE, SMALL,
      --|	SAFE_SMALL, SAFE_LARGE, FORE, AFT, DELTA) DONT LE PREFIXE, FORMEL DANS LE GENERIQUE, DESIGNE MAINTENANT
      --|	UN ACTUEL STATIQUE, EST PLIE COMME HORS GENERIQUE (LRM 12.3 ; c35a04n, c35a06n).  L'EXPANSEUR N'A PAS
      --|	A LE CALCULER (64 BITS, FLOTTANT DANS UN CONTEXTE FIXE).
  procedure REPLIER_ATTRIBUT (ATTRIBUTE_NODE : TREE) is
    PREFIX		: constant TREE	:= D (AS_NAME, ATTRIBUTE_NODE);
    ATTRIBUTE_ID	: TREE;
    PREFIX_ID	: TREE		:= TREE_VOID;
    PREFIX_TYPE	: TREE;
    SUBTYPE_OUT	: TREE;
    VALEUR		: TREE;
    PARAMETER	: TREE		:= TREE_VOID;
    PARAM_TYPESET	: TYPESET_TYPE	:= EMPTY_TYPESET;
  begin
    if ATTRIBUTE_NODE.PT /= P or else ATTRIBUTE_NODE.TY /= DN_ATTRIBUTE or else D (SM_VALUE, ATTRIBUTE_NODE) /= TREE_VOID then
      return;
    end if;
    ATTRIBUTE_ID := D (SM_DEFN, D (AS_USED_NAME_ID, ATTRIBUTE_NODE));
    if ATTRIBUTE_ID.PT /= P or else ATTRIBUTE_ID = TREE_VOID or else not A_ATTRIBUT (XD_POS, ATTRIBUTE_ID) then
      return;
    end if;
    case DEFINED_ATTRIBUTES'VAL (DI (XD_POS, ATTRIBUTE_ID)) is
      when MANTISSA | LARGE | SMALL | SAFE_SMALL | SAFE_LARGE | FORE | AFT | DELTA_X =>
        null;
      when others =>
        return;
    end case;
    declare
      NOM	: TREE	:= PREFIX;
    begin
      if NOM.PT = P and then NOM.TY = DN_ATTRIBUTE then						--| T'BASE'A : NOM DE T
        NOM := D (AS_NAME, NOM);
      end if;
      if NOM.PT = P and then NOM.TY = DN_SELECTED then
        PREFIX_ID := D (SM_DEFN, D (AS_DESIGNATOR, NOM));
      elsif NOM.PT = P and then ( NOM.TY = DN_USED_NAME_ID or else NOM.TY = DN_USED_OBJECT_ID ) then
        PREFIX_ID := D (SM_DEFN, NOM);
      end if;
    end;
    if PREFIX_ID.PT /= P or else PREFIX_ID.TY not in CLASS_TYPE_NAME then
      return;
    end if;
    PREFIX_TYPE := D (SM_TYPE_SPEC, PREFIX_ID);
    if PREFIX.TY = DN_ATTRIBUTE then								--| T'BASE : LE TYPE DE BASE
      PREFIX_TYPE := GET_BASE_TYPE (PREFIX_TYPE);							--| (SPEC_DU_PREFIXE)
    end if;
    if PREFIX_TYPE.PT /= P or else GET_BASE_STRUCT (PREFIX_TYPE).TY /= DN_FIXED then	--| BORNES DYNAMIQUES : CHECK NE PLIE
      return;										--| QUE CE QUI NE DEPEND QUE DU DELTA
    end if;										--| ET DE LA BASE (SMALL, SAFE_*)
    CHECK_PREFIX_AND_ATTRIBUTE (ATTRIBUTE_NODE, PREFIX_ID, PREFIX_TYPE, SUBTYPE_OUT, VALEUR, PARAMETER, PARAM_TYPESET, IS_FUNCTION => False);
    if VALEUR /= TREE_VOID then
      D (SM_VALUE, ATTRIBUTE_NODE, VALEUR);
    end if;
  end REPLIER_ATTRIBUT;

```


## `idl-sem_phase-def_walk.adb`

### COMPUTE_IMPL_SMALL (small sous 2 ** (-63))

**Ancre**

```ada
			COMPUTE_IMPL_SMALL:
        declare
	TEST_SMALL	: TREE;
	use UNIV_OPS, UARITH;
        begin
	TYPE_IMPL_SMALL := U_REAL( U_VAL( 1 ) , POWER_MAX_MANTISSA );
```

**Bloc à insérer après l'ancre**

```ada
	while  not ( TYPE_IMPL_SMALL <= ACCURACY )  loop							-- LOT 105 : DELTA SOUS 2**(-63) (BORNES
	  TYPE_IMPL_SMALL := TYPE_IMPL_SMALL / U_VAL( 2 );						-- DE MODULE INFERIEUR A 1, c35a03b) :
	end loop;												-- SMALL <= DELTA MALGRE TOUT
```


## `idl-sem_phase-gen_subs.adb`

### SUBSTITUTE (REPLIER_ATTRIBUT sur la copie)

**Ancre**

```ada
	GREFFER( NODE, NODE_HASH, H );								--| PORTE LE BLOC DE SA SOUS-UNITE, PROPRE LUI
	return;										--| AUSSI AU CORPS (INTERVALLES AUTRES)
      end if;
      REPLACE_NODE( NODE, NODE_HASH );									--| COPIE INSCRITE AVANT LES ATTRIBUTS (CYCLES, REFERENCES AVANT)
      SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
      COMPLETER_SCALAIRE( NODE );
```

**Bloc à insérer après l'ancre**

```ada
      if  NODE.TY = DN_ATTRIBUTE  then									--| LOT 105 : ATTRIBUT D'UN FIXE ACTUEL
	ATT_WALK.REPLIER_ATTRIBUT( NODE );								--| STATIQUE, PLIE DANS LA COPIE
      end if;
```


## `idl-sem_phase.adb`

### ATT_WALK : specification de REPLIER_ATTRIBUT

**Ancre**

```ada
    use SET_UTIL;

    procedure EVAL_ATTRIBUTE		( EXP :TREE; TYPESET :out TYPESET_TYPE;
				  IS_SUBTYPE :out BOOLEAN; IS_FUNCTION : BOOLEAN := FALSE );
    function  RESOLVE_ATTRIBUTE	( EXP :TREE )		return TREE;
    function  EVAL_ATTRIBUTE_IDENTIFIER ( ATTRIBUTE_NODE :TREE )	return TREE;
```

**Bloc à insérer après l'ancre**

```ada
    procedure REPLIER_ATTRIBUT		( ATTRIBUTE_NODE :TREE );				--| LOT 105 : COPIE D'INSTANCE
```


## `tests_TLALOC/fixe105.ada`

### Nouveau temoin (tests_TLALOC/fixe105.ada, fichier entier)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- FIXE105 : lot 105.
--   Attributs des types fixes et operations associees (famille c35a) :
--   2 ** N a l'execution pour N = 0 (decalage), 'FORE d'apres la plus
--   grande borne (LRM 3.5.10), STANDARD."*" et STANDARD."/" en notation
--   prefixee dans une conversion, 'SMALL, 'LARGE, 'SAFE_LARGE et
--   'BASE'SAFE_LARGE d'un type formel (instance), 'LARGE d'un sous-type
--   a bornes dynamiques compare a 'FIRST (contexte fixe), 'MANTISSA d'un
--   type dont le delta est 2.0 ** (-64) (small sous 2 ** (-63)), nombre
--   nomme reel voisin de 2 ** 53 (litteral flottant exact).
WITH REPORT; USE REPORT;
PROCEDURE FIXE105 IS

     MM : CONSTANT := 63;

     TYPE QUART  IS DELTA 0.25  RANGE -0.5 .. 0.5;
     TYPE DIXIEME IS DELTA 0.1  RANGE -10_000.0 .. 10_000.0;
     TYPE PIXEL  IS DELTA 1.0 / 1024.0 RANGE 0.0 .. 1.0;
     TYPE T1     IS DELTA 2.0 ** (-4) RANGE -100.0 .. 100.0;
     TYPE FIN_MM IS DELTA 2.0 ** (-(MM+1)) RANGE -(2.0 ** (-1)) .. 2.0 ** (-1);
     TYPE BORD   IS DELTA 2.0 ** (-MM) RANGE -1.0 .. 1.0;

     SUBTYPE ST_BORD IS BORD DELTA 2.0 ** (-MM)
          RANGE BORD (-0.25) .. IDENT_INT (1) * BORD (0.25);

     X1 : T1 := 6.0;
     X2 : T1 := 2.0;
     X3 : T1;

     BASE_MANT  : CONSTANT := PIXEL'BASE'MANTISSA;
     SAFE_LARGE : CONSTANT := ( (2.0 ** (BASE_MANT - 1) - 1.0) +
                                2.0 ** (BASE_MANT - 1) ) * PIXEL'SAFE_SMALL;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION SM RETURN T;
     FUNCTION SM RETURN T IS
     BEGIN
          RETURN IDENT_INT (1) * T'SMALL;
     END SM;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION LG RETURN T;
     FUNCTION LG RETURN T IS
     BEGIN
          RETURN IDENT_INT (1) * T'LARGE;
     END LG;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION SURS RETURN BOOLEAN;
     FUNCTION SURS RETURN BOOLEAN IS
     BEGIN
          RETURN T'SAFE_LARGE = T'BASE'SAFE_LARGE
             AND T'SAFE_SMALL = T'BASE'SAFE_SMALL;
     END SURS;

     FUNCTION SM_Q IS NEW SM (QUART);
     FUNCTION LG_Q IS NEW LG (QUART);
     FUNCTION SURS_P IS NEW SURS (PIXEL);
     FUNCTION SURS_D IS NEW SURS (DIXIEME);

BEGIN
     TEST ("FIXE105", "ATTRIBUTS DES TYPES FIXES, LOT 105");

     IF 2 ** IDENT_INT (0) /= 1 OR 2 ** IDENT_INT (1) /= 2
        OR 2 ** IDENT_INT (10) /= 1024 THEN
          FAILED ("2 ** N");
     END IF;

     IF QUART'FORE /= 2 OR DIXIEME'FORE /= 6 OR PIXEL'FORE /= 2 THEN
          FAILED ("'FORE");
     END IF;
     IF QUART'AFT /= 1 OR PIXEL'AFT /= 4 THEN
          FAILED ("'AFT");
     END IF;

     X3 := T1 (STANDARD."*" (X1, X2));
     IF X3 /= 12.0 THEN
          FAILED ("STANDARD.""*""");
     END IF;
     X3 := T1 (STANDARD."/" (X1, X2));
     IF X3 /= 3.0 THEN
          FAILED ("STANDARD.""/""");
     END IF;

     IF SM_Q /= 0.25 THEN
          FAILED ("'SMALL GENERIQUE");
     END IF;
     IF LG_Q /= 0.25 THEN
          FAILED ("'LARGE GENERIQUE");
     END IF;
     IF NOT SURS_P OR NOT SURS_D THEN
          FAILED ("'SAFE_LARGE GENERIQUE");
     END IF;

     IF ST_BORD'FIRST > -ST_BORD'LARGE OR ST_BORD'LAST < ST_BORD'LARGE THEN
          FAILED ("'LARGE DYNAMIQUE");
     END IF;

     IF FIN_MM'MANTISSA /= MM THEN
          FAILED ("'MANTISSA =" & INTEGER'IMAGE (FIN_MM'MANTISSA));
     END IF;

     IF PIXEL'SAFE_LARGE /= SAFE_LARGE THEN
          FAILED ("NOMBRE NOMME VOISIN DE 2 ** 53");
     END IF;

     RESULT;
END FIXE105;
```

