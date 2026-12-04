# Lot 83 : plantages isolés, sous-types composants scalaires portés

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### ELABORER_PATRON

**Ancre**

```ada
  procedure		ELABORER_PATRON		( NOM :STRING;  T :TREE )
  is			---------------
	--| Lot 82 (conception_lot82.md) : le patron d'un sous-type tableau contraint ANONYME est elabore
	--| une fois, au point ou la LRM elabore la contrainte : declaration du porteur (type d'acces :
	--| _A__desig, LRM 3.8 ; type tableau : _T__comp, LRM 3.6) ou evaluation d'un allocateur (4.8).
	--| PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC pose CD_LEVEL et ferme l'espace.
```

**Bloc à remplacer**

```ada
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
    PUT_LINE( "namespace " & NOM );
    TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T );
```

**Bloc à insérer à la place**

```ada
	--| Lot 83 : sous-type composant SCALAIRE a intervalle ecrit (ARRAY (...) OF INTEGER RANGE
	--| L .. R) : patron _T__comp a bornes FST / LST, comme _X__sta d'un objet (lot 66) ; lu
	--| par le controle de gamme et la conversion vers un type tableau.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR	: CHARACTER;
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
    PUT_LINE( "namespace " & NOM );
    if  T.TY = DN_CONSTRAINED_ARRAY  then
      TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T );
    else
      SIZE_CHAR := OPER_SIZ_CHAR( T );
      PUT_LINE( "VAR use__info, Q" );
      PUT_LINE( "VAR SIZ__, D" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
      PUT_LINE( "VAR FST, " & SIZE_CHAR );
      PUT_LINE( "VAR LST, " & SIZE_CHAR );
      PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, D( SM_BASE_TYPE, T ) ) ) );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, T ), IS_LAST => FALSE );
      PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, T ), IS_LAST => TRUE );
      PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
      PUT_LINE( "end namespace" );
      DI( CD_LEVEL,    T, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, T, TRUE );
    end if;
```

### CODE_INIT_IMPLICITE -> INIT_UN

**Ancre**

```ada
	  PUT_LINE( "; CODE_INIT_IMPLICITE : composant composite d'un record represente non gere" );
	  raise PROGRAM_ERROR;
	end if;
	ADR_COMPOSANT( COMP_STR );
	EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );					-- l'adresse du champ est sur la pile, CODE_AGGREGATE la consomme

```

**Bloc à insérer après l'ancre**

```ada
        elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY							--| lot 83 : composant tableau contraint,
	and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )				--| defaut qui n'est pas un agregat
	and then  not ( D( CD_LEVEL, C_TYPE ).PT = P  and then  D( CD_LEVEL, C_TYPE ).TY = DN_VIRGIN )
	and then  ( SUFFIXE_PORTEUR( C_TYPE )'LENGTH > 0						--| patron propre : nomme, ou porte
		  or else  ( D( XD_SOURCE_NAME, C_TYPE ).TY in CLASS_TYPE_NAME
			   and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C_TYPE ) ) ) = C_TYPE ) )
        then											--| (C : A1 := X1, C : A2 := X (L .. R),
	declare										--| conversion) : copie controlee
	  N	:constant STRING	:= "__ICT" & NEW_LABEL;					--| (longueurs, LRM 3.2.1), comme
	begin										--| pour un objet
	  PUT_LINE( "VAR " & N & "_d, Q" );
	  PUT_LINE( "VAR " & N & "_i, Q" );
	  ADR_COMPOSANT( COMP_STR );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_d" );
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, C_TYPE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_TYPE ) );
	  PUT_LINE( TYPE_INFO_STR( C_TYPE ) & ".use__info" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_i" );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( FIELD_INIT, C_TYPE, N & "_d", N & "_i" );
	end;

```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_ARRAY_AGGREGATE_OPERAND -> OPERANDE_MULTIDIM

**Ancre**

```ada
		    I := I + 1;
		  end loop;
		end;
		INDICE_FIRST( IDX_NODE );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
```

**Bloc à remplacer**

```ada
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
```

**Bloc à insérer à la place**

```ada
		if  NB_POS = 0  then									--| lot 83 : "" : intervalle nul,
		  PUT_LINE( tab & "LI" & tab & "1" );							--| LAST = FIRST - 1 (c43214a ;
		  PUT_LINE( tab & "SUB" );								--| IMAGE de -1 levait)
		else
		  PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		  PUT_LINE( tab & "ADD" );
		end if;
```


## `expander-expressions-attributs.adb`

### CODE_ATTRIBUTE -> CODE_FOLDED_ATTRIBUTE

**Ancre**

```ada
	    if  CHN_ATTR( 1 ) = 'A'  then							-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( SPEC ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then			-- FORE
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
	      return;
```

**Bloc à remplacer**

```ada
	    end if;
	  end if;
	end;
        PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem" );
        raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
	    elsif  CHN_ATTR = "DELTA"  then								--| lot 83 : T'DELTA, T a bornes
	      if  PREFIX_HAS_BASE  then								--| dynamiques : non statique pour
	        SPEC := D( SM_BASE_TYPE, SPEC );							--| sem (LRM 4.9), mais connu ici
	      end if;
	      VAL := D( SM_ACCURACY, SPEC );
	    end if;
	  end if;
	end;
        if  VAL = TREE_VOID  then
          PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem" );
          raise PROGRAM_ERROR;
        end if;
```


## `expander-expressions-controles.adb`

### CODE_RANGE_CHECK

**Ancre**

```ada
    -- Le PREMIER sous-type d'un type a intervalle propre (TYPE INT IS RANGE 1 .. 100)
    -- partage son XD_SOURCE_NAME avec sa base anonyme, mais il EST le sous-type
    -- designe par ce nom (SM_TYPE_SPEC du nom) : bornes _INT.FST/LST elaborees,
    -- controle du. Seul le sous-type vraiment anonyme est elide.
    ANONYME := OBJET_DU_SOUS_TYPE_ANONYME( TYPE_SPEC );

```

**Bloc à insérer après l'ancre**

```ada
    if  SUFFIXE_PORTEUR( TYPE_SPEC )'LENGTH > 0							--| lot 83 : composant scalaire porte
      and then  D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN	--| (_T__comp) mais patron non elabore
    then												--| (porteur formel generique...) :
      return;											--| elision, comme avant le lot 83
    end if;

```


## `expander-expressions-conversions.adb`

### CONTROLE_CONVERSION_TABLEAU -> A_SON_INFO

**Ancre**

```ada

			----------
    function		A_SON_INFO	( S :TREE )	return BOOLEAN				--| bornes elaborees dans _S.FST / _S.LST :
    is			----------								--| ni sous-type anonyme (piege n 80), ni base
    begin
      if  S = D( SM_BASE_TYPE, S )  then  return  FALSE;  end if;
```

**Bloc à remplacer**

```ada
      return  not ( D( XD_SOURCE_NAME, S ) = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, S ) )
		and then  ( D( XD_SOURCE_NAME, S ).TY not in CLASS_TYPE_NAME
			  or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) /= S ) );
    end	A_SON_INFO;
	----------

```

**Bloc à insérer à la place**

```ada
      if  D( CD_LEVEL, S ).PT = P  and then  D( CD_LEVEL, S ).TY = DN_VIRGIN  then  return  FALSE;  end if;	--| lot 83
      return  not ( D( XD_SOURCE_NAME, S ) = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, S ) )
		and then  ( D( XD_SOURCE_NAME, S ).TY not in CLASS_TYPE_NAME
			  or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) /= S ) );
    end	A_SON_INFO;
	----------

			--------------
    function		MEME_PRECISION	( S, T :TREE )	return BOOLEAN				--| lot 83 : DIGITS (flottants) ou DELTA
    is			--------------								--| (fixes) egaux
      use ENTIERS_EXACTS;
      ACC_S	: TREE	:= D( SM_ACCURACY, S );
      ACC_T	: TREE	:= D( SM_ACCURACY, T );
    begin
      if  S.TY = DN_FLOAT  then
        return  MODELE_FLOTTANT( S, 'D' ) = MODELE_FLOTTANT( T, 'D' );
      end if;
      if  ACC_S = ACC_T  then  return  TRUE;  end if;
      if  ACC_S = TREE_VOID  or else  ACC_T = TREE_VOID  then  return  FALSE;  end if;
      return  EGAL( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, ACC_S ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, ACC_T ) ) ) ),
		  PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, ACC_T ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, ACC_S ) ) ) ) );
    end	MEME_PRECISION;
	--------------

			-----------------
    function		MEME_BORNE_REELLE	( E1, E2 :TREE )	return BOOLEAN				--| lot 83 : bornes reelles statiques egales
    is			-----------------
      use ENTIERS_EXACTS;
      V1, V2	: TREE;
    begin
      if  E1 = TREE_VOID  or else  E2 = TREE_VOID
        or else  E1.TY not in CLASS_EXP  or else  E2.TY not in CLASS_EXP
        or else  E1.TY = DN_USED_NAME_ID  or else  E2.TY = DN_USED_NAME_ID
        or else  E1.TY = DN_USED_OP  or else  E2.TY = DN_USED_OP
      then
        return  FALSE;
      end if;
      V1 := D( SM_VALUE, E1 );  V2 := D( SM_VALUE, E2 );
      if  V1 = TREE_VOID  or else  V2 = TREE_VOID  or else  V1.PT = HI  or else  V2.PT = HI
        or else  V1.TY /= DN_REAL_VAL  or else  V2.TY /= DN_REAL_VAL
      then
        return  FALSE;
      end if;
      return  EGAL( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, V1 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, V2 ) ) ) ),
		  PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, V2 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, V1 ) ) ) ) );
    end	MEME_BORNE_REELLE;
	-----------------

```

### CONTROLE_CONVERSION_TABLEAU -> CONTROLE_COMPOSANTS, et MEME_PRECISION, MEME_BORNE_REELLE (nouvelles fonctions)

**Ancre**

```ada
	CHARGER_BORNE( CS, IS_LAST => TRUE );   CHARGER_BORNE( CT, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  ( CS.TY = DN_FLOAT  or else  CS.TY = DN_FIXED )  and then  CS.TY = CT.TY  then		--| lot 83 : LRM 4.6, reels : meme DIGITS ou
        if  not MEME_PRECISION( CS, CT )  then								--| meme DELTA (statiques, LRM 3.5.7, 3.5.9),
	PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );						--| puis meme intervalle
	return;
        end if;
        if  D( SM_RANGE, CS ) = D( SM_RANGE, CT )
	or else  ( MEME_BORNE_REELLE( D( AS_EXP1, D( SM_RANGE, CS ) ), D( AS_EXP1, D( SM_RANGE, CT ) ) )
		 and then  MEME_BORNE_REELLE( D( AS_EXP2, D( SM_RANGE, CS ) ), D( AS_EXP2, D( SM_RANGE, CT ) ) ) )
        then
	return;
        end if;
        if  A_SON_INFO( CS )  and then  A_SON_INFO( CT )  then
	CHARGER_BORNE( CS, IS_LAST => FALSE );  CHARGER_BORNE( CT, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHARGER_BORNE( CS, IS_LAST => TRUE );   CHARGER_BORNE( CT, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
      end if;

```

### CONTROLE_CONVERSION_TABLEAU (corps)

**Ancre**

```ada

  begin
    if  SRC_BASE.TY = DN_CONSTRAINED_ARRAY  then
      SRC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SRC_BASE ) );
    end if;

```

**Bloc à remplacer**

```ada
    if  TGT.TY = DN_CONSTRAINED_ARRAY  then
      CIBLE_CONTRAINTE;
      return;
    end if;

    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
```

**Bloc à insérer à la place**

```ada
    if  ( SRC_EXP.TY = DN_SELECTED  or else  SRC_EXP.TY = DN_INDEXED )					--| lot 83 : composant tableau (R.C, A (I)) :
      and then  not DOUBLET_GARANTI									--| CODE_EXP a laisse @donnees ; doublet
      and then  INFO_COMPOSANT_DISPONIBLE( SRC_EXP )							--| { donnees, info du composant } dans le
    then													--| cadre (motif des actuels selectes)
      declare
        ANON	:constant STRING	:= "__CVC" & NEW_LABEL;
      begin
        PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
        PUT_LINE( "VAR" & tab & ANON & "__u, Q" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );
        CODE_INFO_COMPOSANT( SRC_EXP, ANON );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );
        PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );
      end;
    end if;

    if  TGT.TY = DN_CONSTRAINED_ARRAY  then
      CIBLE_CONTRAINTE;
      return;
    end if;

    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL
      and then  not ( ( SRC_EXP.TY = DN_SELECTED  or else  SRC_EXP.TY = DN_INDEXED )			--| lot 83 : doublet fabrique ci-dessus
		  and then  INFO_COMPOSANT_DISPONIBLE( SRC_EXP ) )
    then
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL -> INVERSE_RECURSE_ON_PARAMETERS (actuel constante)

**Ancre**

```ada
	  DEFN		: TREE	:= D( SM_DEFN, ACT_PRM );
	  EXP_TYPE	: TREE	:= D( SM_EXP_TYPE, ACT_PRM );
	  DEFN_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	begin
	  if  DEFN.TY = DN_CONSTANT_ID  then

```

**Bloc à remplacer**

```ada
	    EXP_TYPE := CODI.VUE_COMPLETE( EXP_TYPE );							-- n 81 ter : vue privee -> vue complete
```

**Bloc à insérer à la place**

```ada
	    EXP_TYPE := CODI.FULL_TYPE_VIEW( EXP_TYPE );							--| lot 83 : FULL_TYPE_VIEW suit aussi SM_DERIVED
												--| (PRIV IS NEW SP, SP prive : c74302b)							-- n 81 ter : vue privee -> vue complete
```

### CODE_PROCEDURE_CALL -> INVERSE_RECURSE_ON_PARAMETERS (actuel discriminant)

**Ancre**

```ada
	  elsif  DEFN.TY = DN_COMPONENT_ID  then							-- Appel avec une composante
			--| Vague 3, DECOUVERTE : ce site emettait un "LI " SANS
			--| OPERANDE -- ligne FINC cassee, erreur d'assemblage
			--| differee au lieu d'un signal au site.
	    CODI.TROU( "INVERSE_RECURSE_ON_PARAMETERS actuel DN_COMPONENT_ID (LI sans operande)", DEFN );

```

**Bloc à insérer après l'ancre**

```ada
	  elsif  DEFN.TY = DN_DISCRIMINANT_ID  and then  FRM_PRM_ID.TY = DN_IN_ID  then			--| lot 83 : F (D) dans la valeur par defaut
	    EXPRESSIONS.CODE_EXP( ACT_PRM );								--| d'un composant (c32117a) : lu dans l'objet
												--| record courant (option B, CODE_USED_OBJECT_ID)
```

### CODE_RETURN -> STORE_FUNCTION_RESULT

**Ancre**

```ada
        begin
	if  CODI.DEBUG  then
	  PUT_LINE( "; CODE_RETURN : EXPR TYPE = " & NODE_NAME'IMAGE( EXPR_TYPE.TY )
		& "  VUE COMPLETE = " & NODE_NAME'IMAGE( FULL_TYPE.TY ));
	end if;

```

**Bloc à remplacer**

```ada
	if  FULL_TYPE.TY = DN_UNIVERSAL_INTEGER  or  FULL_TYPE.TY = DN_UNIVERSAL_REAL  then
```

**Bloc à insérer à la place**

```ada
	if  FULL_TYPE.TY = DN_UNIVERSAL_INTEGER  or  FULL_TYPE.TY = DN_UNIVERSAL_REAL
	  or  FULL_TYPE.TY = DN_ANY_INTEGER  or  FULL_TYPE.TY = DN_ANY_REAL				--| lot 83 : operateur predefini d'une vue
	then													--| complete, type laisse indetermine (c83031a)
```


## `expander-utils.adb`

### SUFFIXE_PORTEUR

**Ancre**

```ada
	--| de la contrainte) : designe d'un type d'acces A -> "__desig" ; composant d'un type tableau T
	--| -> "__comp".  Le patron _A__desig / _T__comp est elabore a la declaration du porteur.  Tout
	--| autre noeud : "" (nom ordinaire).
    SRC		: TREE;
    S		: TREE;
  begin
```

**Bloc à remplacer**

```ada
    if  T.TY /= DN_CONSTRAINED_ARRAY  then
```

**Bloc à insérer à la place**

```ada
    if  T.TY /= DN_CONSTRAINED_ARRAY								--| lot 83 : aussi le composant scalaire
      and then  T.TY /= DN_INTEGER  and then  T.TY /= DN_FLOAT  and then  T.TY /= DN_FIXED		--| a intervalle ecrit (frontal, GET_SUBSTRUCT)
    then
```


## `idl-sem_phase-att_walk.adb`

### CHECK_PREFIX_AND_ATTRIBUTE (SPEC_DU_PREFIXE, nouvelle fonction)

**Ancre**

```ada
    ATTRIBUTE_ID	 : TREE	       := D (SM_DEFN, USED_NAME_ID);
    PREFIX_ERROR	 : Boolean       := False;
    WHICH_ATTRIBUTE  : DEFINED_ATTRIBUTES;
    WHICH_SUBSCRIPT  : Integer       := 1;
    PREFIX_BASE	 : constant TREE := GET_BASE_TYPE (PREFIX_TYPE);
    PREFIX_SUBSTRUCT : TREE;
```

**Bloc à insérer après l'ancre**

```ada

    function SPEC_DU_PREFIXE return TREE is								--| LOT 83 : T'BASE'A (c34004a/c) : A EST CELUI DU
    begin											--| TYPE DE BASE ; PREFIX_ID RESTE T, PREFIX_TYPE
      if D (AS_NAME, ATTRIBUTE_NODE).TY = DN_ATTRIBUTE then					--| EST SA BASE (WALK_ATTRIBUTE_PREFIX, 'BASE)
        return PREFIX_TYPE;
      end if;
      return D (SM_TYPE_SPEC, PREFIX_ID);
    end SPEC_DU_PREFIXE;

```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
         and then PREFIX_ID /= TREE_VOID
        then
	PREFIX_ERROR := True;
        end if;
      when AFT | FORE =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FIXED then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
        if PREFIX_ID.TY /= DN_ENTRY_ID then
	PREFIX_ERROR := True;
        end if;
      when DELTA_X =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FIXED then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  ATTRIBUTE_VALUE := D (SM_ACCURACY, PREFIX_SUBSTRUCT);
	end if;
        else
	PREFIX_ERROR := True;
        end if;
      when DIGITS_X | EMAX | MACHINE_EMAX | MACHINE_EMIN | MACHINE_MANTISSA | MACHINE_RADIX | SAFE_EMAX =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FLOAT then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  ATTRIBUTE_VALUE := D (SM_ACCURACY, PREFIX_SUBSTRUCT);
	end if;
        else
	PREFIX_ERROR := True;
        end if;
      when DIGITS_X | EMAX | MACHINE_EMAX | MACHINE_EMIN | MACHINE_MANTISSA | MACHINE_RADIX | SAFE_EMAX =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FLOAT then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
	null;
        else
	PREFIX_ERROR := True;
        end if;
      when MANTISSA =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY in CLASS_REAL then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
        else
	PREFIX_ERROR := True;
        end if;
      when EPSILON =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FLOAT then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  ATTRIBUTE_VALUE := U_REAL (2) / (U_VAL (2)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT));	-- LRM 3.5.7 : 2**(1-B)
	end if;
        else
	PREFIX_ERROR := True;
        end if;
      when LARGE | SAFE_LARGE | SAFE_SMALL | SMALL =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY in CLASS_REAL then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
	  ATTRIBUTE_VALUE := U_REAL (2) / (U_VAL (2)**GET_FLOAT_MANTISSA (PREFIX_SUBSTRUCT));	-- LRM 3.5.7 : 2**(1-B)
	end if;
        else
	PREFIX_ERROR := True;
        end if;
      when LARGE | SAFE_LARGE | SAFE_SMALL | SMALL =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY in CLASS_REAL then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
	null;
        else
	PREFIX_ERROR := True;
        end if;
      when SIZE =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

### CHECK_PREFIX_AND_ATTRIBUTE

**Ancre**

```ada
	ATTRIBUTE_SUBTYPE := D (SM_TYPE_SPEC, PREFIX_ID);
        else
	PREFIX_ERROR := True;
        end if;
      when WIDTH =>
        if IS_DISCRETE_TYPE (GET_BASE_TYPE (PREFIX_ID)) then
```

**Bloc à remplacer**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (D (SM_TYPE_SPEC, PREFIX_ID));
```

**Bloc à insérer à la place**

```ada
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```


## `idl-sem_phase-def_walk.adb`

### GET_SUBSTRUCT (when DN_CONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
        begin
	COMP_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
```

**Bloc à remplacer**

```ada
	if  COMP_TYPE /= TREE_VOID  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
```

**Bloc à insérer à la place**

```ada
	if  COMP_TYPE /= TREE_VOID
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	  and then  ( COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
		      or else  ( ( COMP_TYPE.TY = DN_INTEGER  or else  COMP_TYPE.TY = DN_FLOAT		--| LOT 83 : SCALAIRE A INTERVALLE
				 or else  COMP_TYPE.TY = DN_FIXED )					--| ECRIT (_ID__comp.FST / .LST)
			     and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ).TY = DN_RANGE ) )
```

### GET_SUBSTRUCT (when DN_UNCONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
				-- EVALUATE COMPONENT TYPE
	COMP_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
```

**Bloc à remplacer**

```ada
	if  COMP_TYPE /= TREE_VOID  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
```

**Bloc à insérer à la place**

```ada
	if  COMP_TYPE /= TREE_VOID
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	  and then  ( COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
		      or else  ( ( COMP_TYPE.TY = DN_INTEGER  or else  COMP_TYPE.TY = DN_FLOAT		--| LOT 83 : SCALAIRE A INTERVALLE
				 or else  COMP_TYPE.TY = DN_FIXED )					--| ECRIT (_ID__comp.FST / .LST)
			     and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ).TY = DN_RANGE ) )
```

