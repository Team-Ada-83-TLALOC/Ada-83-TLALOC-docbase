# Lot 80 : plantages de l'expanseur (intervalles nommés, préfixes tableau évalués, agrégats parenthésés…)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### IMAGE_DE_TABLE

**Ancre**

```ada
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "VAR FST, D" );								--| lot 29 : disposition
        PUT_LINE( "VAR LST, D" );								--| d'ENUMERATION_SUBTYPE
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, BASE ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
```

### COMPILE_ARRAY_TYPE_DIMENSION (intervalle entier nul)

**Ancre**

```ada

	EXPRESSIONS.CODE_EXP( RANGE_FIRST );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );
	EXPRESSIONS.CODE_EXP( RANGE_LAST );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );

```

**Bloc à remplacer**

```ada
	if  IS_STATIC  then
	  ARRAY_STATIC_SIZE := ( DI( SM_VALUE, RANGE_LAST ) + 1 - DI( SM_VALUE, RANGE_FIRST ) ) * ARRAY_STATIC_SIZE;
	end if;
```

**Bloc à insérer à la place**

```ada
	if  IS_STATIC  then									--| lot 80 : intervalle NUL (3 .. 1,
	  MULTIPLY_STATIC_DIMENSION( DI( SM_VALUE, RANGE_FIRST ), DI( SM_VALUE, RANGE_LAST ) );	--| c41104a) : longueur 0, et non
	end if;											--| negative (CONSTRAINT_ERROR)
```

### COMPILE_ARRAY_TYPE_DIMENSION (intervalle énuméré nul)

**Ancre**

```ada
	  IS_STATIC := FALSE;
	  EXPRESSIONS.CODE_EXP( RANGE_LAST );
	end if;
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );

	if  IS_STATIC  then
```

**Bloc à remplacer**

```ada
	  ARRAY_STATIC_SIZE := ( V_LST + 1 - V_FST ) * ARRAY_STATIC_SIZE;
```

**Bloc à insérer à la place**

```ada
	  MULTIPLY_STATIC_DIMENSION( V_FST, V_LST );							--| lot 80 : intervalle nul
```

### INSERER_COMP_LIST

**Ancre**

```ada
		    REGIONS_PATH( D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, COMP_TYPE_NAME ) ) );
		    PUT_LINE( COMP_TYPE_STR & ".use__info" );
		  end if;
		end;

	        else
```

**Bloc à remplacer**

```ada
		PUT( "USEINFO " & LVL_STR & ", " & COMP_ID_STR & ", " );
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, FULL_TYPE_VIEW( COMP_TYPE ) ) ) & ", " );	--| ACR (F) : niveau de la base
		REGIONS_PATH( COMP_TYPE_NAME );
		PUT_LINE( COMP_TYPE_STR & ".use__info" );
```

**Bloc à insérer à la place**

```ada
		declare
		  NIVEAU	: TREE	:= FULL_TYPE_VIEW( COMP_TYPE );					--| ACR (F) : niveau de la base
		begin
		  if  D( CD_LEVEL, NIVEAU ).PT = P  and then  D( CD_LEVEL, NIVEAU ).TY = DN_VIRGIN	--| lot 80 : sous-type ANONYME jamais
		  then										--| compile (C : E RANGE E2 .. E3,
		    NIVEAU := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, COMP_TYPE_NAME ) );			--| c37008a) : niveau du type nomme,
		  end if;										--| dont le patron est designe
		  PUT( "USEINFO " & LVL_STR & ", " & COMP_ID_STR & ", " );
		  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, NIVEAU ) ) & ", " );
		  REGIONS_PATH( COMP_TYPE_NAME );
		  PUT_LINE( COMP_TYPE_STR & ".use__info" );
		end;
```

### CODE_SUBTYPE_DECL (sous-type entier)

**Ancre**

```ada
    if  TYPE_SPEC.TY = DN_INTEGER  then
				---------------
				INTEGER_SUBTYPE:
      declare
        SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INT_RANGE		: TREE		:= D( SM_RANGE, TYPE_SPEC );
```

**Bloc à remplacer**

```ada
        EXP_FST		: TREE		:= D( AS_EXP1, INT_RANGE );
        EXP_LST		: TREE		:= D( AS_EXP2, INT_RANGE );
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SUBTYPE_DECL (sous-type entier, bornes)

**Ancre**

```ada
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );

```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( INT_RANGE, IS_LAST => FALSE );		--| lot 80 : aussi X'RANGE
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( INT_RANGE, IS_LAST => TRUE );
```

### CODE_SUBTYPE_DECL (sous-type énuméré)

**Ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_ENUMERATION  then
				-------------------
				ENUMERATION_SUBTYPE:
      declare
        SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        ENUM_RANGE		: TREE		:= D( SM_RANGE, TYPE_SPEC );
```

**Bloc à remplacer**

```ada
        EXP_FST		: TREE		:= D( AS_EXP1, ENUM_RANGE );
        EXP_LST		: TREE		:= D( AS_EXP2, ENUM_RANGE );
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SUBTYPE_DECL (sous-type énuméré, bornes)

**Ancre**

```ada
			--| (L<taille> _S.FST) restent justes : poids faible en tete.
        PUT_LINE( "VAR FST, D" );
        PUT_LINE( "VAR LST, D" );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron

```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ENUM_RANGE, IS_LAST => FALSE );		--| lot 80 : aussi X'RANGE
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ENUM_RANGE, IS_LAST => TRUE );
```


## `expander-declarations.adb`

### UNCONSTRAINED_AGGREGATE_OBJECT

**Ancre**

```ada
				-- LST = FST + n - 1 (n statique).
				-----------------
				POSITIONAL_BOUNDS:
	declare
	  RNG	: TREE	:= FIRST_INDEX_RANGE;
	begin
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );			-- INDEX'FIRST
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );			-- INDEX'FIRST
```

### ELABORER_SOUS_TYPE_ANONYME

**Ancre**

```ada

        SIZE_CHAR := OPER_SIZ_CHAR( TYPE_SPEC );
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### ADD_DIMENSION_RANGE

**Ancre**

```ada
        PUT_LINE( "; CODE_ARRAY_AGGREGATE : plus de 8 dimensions" );
        raise PROGRAM_ERROR;
      end if;

      NB_DIMS := NB_DIMS + 1;

```

**Bloc à remplacer**

```ada
      if  RNG.TY = DN_RANGE_ATTRIBUTE  then							--| X'RANGE : l'attribut lui-meme ;
```

**Bloc à insérer à la place**

```ada
      if  RNG.TY = DN_RANGE_ATTRIBUTE  or else  RNG.TY = DN_DISCRETE_SUBTYPE  then			--| X'RANGE (lot 80 : ou sous-type discret) :
										--| l'intervalle lui-meme ;
```

### COMPUTE_DYNAMIC_DIMS

**Ancre**

```ada
      for  I  in  1 .. NB_DIMS  loop
        if  INFO_LOC'LENGTH > 0  then								--| lot 35 : bornes du bloc info
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( I ) );		--| anonyme (operande multidimensionnel)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( I ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
```

**Bloc à remplacer**

```ada
        elsif  DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE
```

**Bloc à insérer à la place**

```ada
        elsif  ( DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE  or else  DIM_TBL( I ).FST_EXP.TY = DN_DISCRETE_SUBTYPE )
```

### CODE_ARRAY_AGGREGATE : EMIT_ONE_COMP devient EMIT_ONE_COMP_NU

**Ancre**

```ada
	----------------

			-----------------
    procedure		EMIT_AGG_AT_DEPTH	( AGG :TREE; DEPTH :NATURAL );
			-----------------

```

**Bloc à remplacer**

```ada
			-------------
    procedure		EMIT_ONE_COMP	( COMP :TREE; DEPTH :NATURAL )
```

**Bloc à insérer à la place**

```ada
			----------------
    procedure		EMIT_ONE_COMP_NU	( COMP :TREE; DEPTH :NATURAL )
```

### EMIT_ONE_COMP (nouvelle enveloppe)

**Ancre**

```ada
        TROU( "agregat tableau : composante non geree", COMP );						--| vague 5 : composante non emise, donnees fausses
      end if;

      EMIT_ADVANCE_PTR( DEPTH );
      EMIT_INC_EMIS( DEPTH );

```

**Bloc à insérer après l'ancre**

```ada
    end	EMIT_ONE_COMP_NU;
	----------------

			-------------
    procedure		EMIT_ONE_COMP	( COMP :TREE; DEPTH :NATURAL )
    is			-------------
	--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b, c74302b) : le sous-agregat
	--| lui-meme, ecrit en place comme un sous-agregat nu ; par CODE_EXP, il n'avait ni type de
	--| contexte ni destination.  Les autres composants parentheses sont inchanges.
    begin
      EMIT_ONE_COMP_NU( CODI.AGREGAT_NU( COMP ), DEPTH );
```

### CODE_ARRAY_AGGREGATE (tranche cible nommée)

**Ancre**

```ada
			--| de la TRANCHE (RM83 4.3.2), pas celle du type tableau : remplir
			--| aux bornes du type ecrasait la queue du tableau + (bas_tranche -
			--| FST_type) octets au-dela (cellule LINK -> UNLINK segfault).
			--| Dimension 1 seule (tranches 1-dim, RM83 4.1.2) ; dims aplaties
			--| suivantes inchangees.  Bornes de tranche re-evaluees ici (2e fois
			--| apres CODE_SLICE) : pures dans le corpus.
```

**Bloc à remplacer**

```ada
    if  DST_SLICE_RANGE /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
    if  DST_SLICE_RANGE /= TREE_VOID
      and then  ( DST_SLICE_RANGE.TY = DN_RANGE_ATTRIBUTE  or else  DST_SLICE_RANGE.TY = DN_DISCRETE_SUBTYPE )
    then											--| lot 80 : tranche A (X'RANGE) ou A (S) :
      DIM_TBL( 1 ).FST_EXP := DST_SLICE_RANGE;							--| l'intervalle lui-meme, lu par
      DIM_TBL( 1 ).LST_EXP := DST_SLICE_RANGE;							--| CODE_DISCRETE_RANGE_BOUND
    elsif  DST_SLICE_RANGE /= TREE_VOID  then
```


## `expander-expressions-agregats.adb`

### CANONICAL_RECORD_AGGREGATE : EMIT_ONE_COMPONENT devient EMIT_ONE_COMPONENT_NU

**Ancre**

```ada
	DISCR_CNT		: NATURAL		:= 0;
	COMP_EXP		: TREE;
	EST_DYN		: BOOLEAN		:= CODI.EST_RECORD_DYNAMIQUE( EFFECTIVE_TYPE );			--| option B : destination a descripteurs
	REC_VAR		:constant STRING	:= "__RECAGG" & NEW_LABEL;					--| @record de destination (si EST_DYN)

			------------------
```

**Bloc à remplacer**

```ada
	procedure		EMIT_ONE_COMPONENT  ( COMP_ID : TREE; COMP_EXP : TREE )
```

**Bloc à insérer à la place**

```ada
	procedure		EMIT_ONE_COMPONENT_NU  ( COMP_ID : TREE; COMP_EXP : TREE )
```

### EMIT_ONE_COMPONENT (nouvelle enveloppe)

**Ancre**

```ada
	  else
	    CODE_EXP( COMP_EXP );
	    CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) );					--| lot 50 (LRM 4.3) : sous-type du composant
	    PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );					--| (discriminant compris)
	  end if;

```

**Bloc à insérer après l'ancre**

```ada
	end	EMIT_ONE_COMPONENT_NU;
		---------------------

			------------------
	procedure		EMIT_ONE_COMPONENT  ( COMP_ID : TREE; COMP_EXP : TREE )
	is		------------------
		--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b) : le sous-agregat
		--| lui-meme, comme un composant agregat nu (type de contexte, destination).
	begin
	  EMIT_ONE_COMPONENT_NU( COMP_ID, CODI.AGREGAT_NU( COMP_EXP ) );
```

### CODE_ARRAY_AGGREGATE_DYNAMIC

**Ancre**

```ada
    -- Pour STRING'(1..COMPL=>'0'), SM_DISCRETE_RANGE de l'agrégat
    -- donne la range (AS_EXP1=1, AS_EXP2=COMPL).
    declare
      DR : TREE := D( SM_DISCRETE_RANGE, AGG );
    begin
      if DR /= TREE_VOID then
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DR ) );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._FST_1" );
        CODE_EXP( D( AS_EXP2, DR ) );
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DR, IS_LAST => FALSE );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._FST_1" );
        CODE_DISCRETE_RANGE_BOUND( DR, IS_LAST => TRUE );
```


## `expander-expressions-attributs.adb`

### CODE_SIZE

**Ancre**

```ada
	-----------


		---------
    procedure	CODE_SIZE
    is		---------
```

**Bloc à remplacer**

```ada
      PREFIX_DEFN		: TREE	:= D( SM_DEFN, PREFIX_NAME );
      TYPE_SPEC		: TREE;
    begin
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
```

**Bloc à insérer à la place**

```ada
      PREFIX_DEFN		: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE;
    begin
      if  PREFIX_NAME.TY = DN_INDEXED  then							--| lot 80 : A (I)'SIZE, taille du sous-type
        TYPE_SPEC := D( SM_EXP_TYPE, PREFIX_NAME );						--| du composant (comme un objet de ce type) ;
        if  D( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ).PT = P					--| sous-type composant ANONYME sans patron
          and then  D( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ).TY = DN_VIRGIN			--| (STRING (3 .. 5)) : sa taille statique,
        then											--| celle d'un composant (COMP_SIZE_BITS)
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE_BITS( TYPE_SPEC ) ) );
          return;
        end if;

      elsif  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
```

### CODE_PREFIXE_TABLEAU_EVALUE (nouvelle, après CODE_FUNCTION_PREFIX_ATTRIBUTE)

**Ancre**

```ada
        raise PROGRAM_ERROR;
      end if;

    end	CODE_FUNCTION_PREFIX_ATTRIBUTE;
	------------------------------

```

**Bloc à insérer après l'ancre**

```ada
		---------------------------
    procedure	CODE_PREFIXE_TABLEAU_EVALUE
    is		---------------------------
	--| Lot 80 (dette D10, volet indexe / tranche) : A (I)'FIRST, A (I)'LAST, A (I)'LENGTH, S (L .. H)'LENGTH --
	--| prefixe de type tableau qui n'est ni un objet nomme ni un appel (tableau de tableaux, tranche).  Le
	--| prefixe est EVALUE (RM83 4.1.4) comme un operande : CODE_ARRAY_OPERAND laisse le doublet { donnees,
	--| info } ; les bornes sont lues dans l'info, a la disposition d'un descripteur (DESC_FST, DESC_LST),
	--| comme pour F (X)'RANGE (CODE_RANGE_ATTRIBUTE_BOUND).
      ARR	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, PREFIX_NAME ) );
      ANON	:constant STRING	:= "__PTE" & NEW_LABEL;
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
      DIM_K	: INTEGER		:= 1;
      NDIM	: NATURAL		:= 0;
      IDX_S	: SEQ_TYPE;
      IDX	: TREE;

      procedure	CHAMP	( OFS :NATURAL )
      is
      begin
        PUT_LINE( tab & "LID " & LVL_STR & ", " & ANON & "_inf," & INTEGER'IMAGE( OFS ) );
      end	CHAMP;
    begin
      if  ARR.TY /= DN_ARRAY  and then  ARR.TY /= DN_CONSTRAINED_ARRAY  then
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche non tableau, attribut " & CHN_ATTR );
        raise PROGRAM_ERROR;
      end if;

      IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;
      if  DIM_EXP /= TREE_VOID  then
        DIM_K := DI( SM_VALUE, DIM_EXP );
      end if;

      CODE_ARRAY_OPERAND( PREFIX_NAME, ANON, ARR );						-- @doublet du prefixe evalue
      PUT_LINE( tab & "LA" & tab & "-1, 8" );							-- @info
      PUT_LINE( "VAR" & tab & ANON & "_inf, Q" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );

      if	   CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'I'  then				-- FIRST
        CHAMP( CODI.DESC_FST( DIM_K, NDIM ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'A'  then				-- LAST
        CHAMP( CODI.DESC_LST( DIM_K, NDIM ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'E'  then				-- LENGTH
        CHAMP( CODI.DESC_LST( DIM_K, NDIM ) );
        CHAMP( CODI.DESC_FST( DIM_K, NDIM ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );

      else
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche, attribut " & CHN_ATTR & " non gere (D10)" );
        raise PROGRAM_ERROR;
      end if;

    end	CODE_PREFIXE_TABLEAU_EVALUE;
	---------------------------

```

### CODE_ATTRIBUTE (préfixe indexé ou tranche)

**Ancre**

```ada
      and then  CHN_ATTR = "ADDRESS"
    then											--| lot 72 : A (I)'ADDRESS, A (L .. H)'ADDRESS
      CODE_ADDRESS;										--| (LRM 13.7.2 : adresse de tout objet)
      return;
    end if;

```

**Bloc à remplacer**

```ada
    if  PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE  then
      PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche non gere (D10)" );
      raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
    if  PREFIX_NAME.TY = DN_INDEXED  and then  CHN_ATTR = "SIZE"  then				--| lot 80 : A (I)'SIZE ; le prefixe
      CODE_EXP( PREFIX_NAME );									--| est evalue (RM83 4.1.4 : index,
      PUT_LINE( tab & "DROP" );									--| controle ; c41403a)
      CODE_SIZE;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE  then			--| lot 80 : A (I)'FIRST, S (L .. H)'LENGTH...
      CODE_PREFIXE_TABLEAU_EVALUE;
      return;
```


## `expander-expressions-composites.adb`

### INFO_LOCALE

**Ancre**

```ada
		PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
		PUT_LINE( tab & "DIV" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		PUT_LINE( tab & "LI" & tab & "1" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        else
```

**Bloc à remplacer**

```ada
		CODE_EXP( D( AS_EXP1, RNG ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		CODE_EXP( D( AS_EXP2, RNG ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		CODE_EXP( D( AS_EXP2, RNG ) );						-- SIZ = longueur x COMP_SIZ
		CODE_EXP( D( AS_EXP1, RNG ) );
```

**Bloc à insérer à la place**

```ada
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );						-- SIZ = longueur x COMP_SIZ
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
```

### CODE_ARRAY_OPERAND (paramètre E_BRUT, AGREGAT_NU)

**Ancre**

```ada
	    end case;
	  end	CODE_INFO_COMPOSANT;
		-------------------


			------------------
```

**Bloc à remplacer**

```ada
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
```

**Bloc à insérer à la place**

```ada
	  procedure	CODE_ARRAY_OPERAND ( E_BRUT : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
	    E	: constant TREE	:= CODI.AGREGAT_NU( E_BRUT );					--| lot 80 : ((agregat)) = agregat
```


## `expander-expressions-conversions.adb`

### CODE_QUALIFIED (UN_SEUL_INTERVALLE)

**Ancre**

```ada

      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );							-- E-D5 : gamme du sous-type qualifie (4.7)

    else
      if  SRC_EXP.TY = DN_AGGREGATE  then
        declare
```

**Bloc à remplacer**

```ada
	AGG_TYPE : TREE := D( SM_EXP_TYPE, QUALIFIED );
```

**Bloc à insérer à la place**

```ada
	AGG_TYPE : TREE := CODI.VUE_COMPLETE( D( SM_EXP_TYPE, QUALIFIED ) );				--| lot 80 : T'(...), T prive (c47002d)
```

### CODE_QUALIFIED (vue complète du type)

**Ancre**

```ada
	    PUT_LINE( "  VAR _LST_1, D" );
	    PUT_LINE( "end namespace" );
	    PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	    PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );

	    -- ---- Calculer et stocker FST_1 ----
```

**Bloc à remplacer**

```ada
	    CODE_EXP( D( AS_EXP1, RNG ) );	         -- 1 (statique mais on le génère)
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._FST_1" );

	    -- ---- Calculer et stocker LST_1 = COMPL ----
	    CODE_EXP( D( AS_EXP2, RNG ) );	         -- COMPL (dynamique)
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._LST_1" );

	    -- ---- COUNT = LST_1 - FST_1 + 1 (LST encore en pile) ----
	    CODE_EXP( D( AS_EXP1, RNG ) );	         -- FST_1
```

**Bloc à insérer à la place**

```ada
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );	         -- 1 (statique mais on le génère)
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._FST_1" );

	    -- ---- Calculer et stocker LST_1 = COMPL ----
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );	         -- COMPL (dynamique)
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._LST_1" );

	    -- ---- COUNT = LST_1 - FST_1 + 1 (LST encore en pile) ----
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );	         -- FST_1
```


## `expander-expressions.adb`

### Spécification de COMPOSITES : CODE_ARRAY_OPERAND

**Ancre**

```ada

			----------
  package			COMPOSITES
			----------
  is

```

**Bloc à remplacer**

```ada
    procedure CODE_ARRAY_OPERAND	( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
```

**Bloc à insérer à la place**

```ada
    procedure CODE_ARRAY_OPERAND	( E_BRUT : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
```

### CODE_SLICE (1)

**Ancre**

```ada
        ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( NAME );
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );				-- @donnees en sommet
        VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.2 : tranche NON vide
```

**Bloc à remplacer**

```ada
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );						-- dans les bornes du prefixe
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & VIDE );
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "FST_1" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "LST_1" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end if;
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
```

**Bloc à insérer à la place**

```ada
	CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );						-- dans les bornes du prefixe
	CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & VIDE );
	CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	CHAMP_EN_TETE( INF, ARR, "FST_1" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	CHAMP_EN_TETE( INF, ARR, "LST_1" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end if;
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
```

### CODE_SLICE (2)

**Ancre**

```ada
      begin
        PUT_LINE( "VAR " & DESC & ", Q" );
        CODE_SELECTED( NAME, IS_SOURCE => FALSE );						-- @descripteur
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
        CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );			-- @data du composant
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );						-- FIRST(tranche)
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );						-- FIRST(tranche)
```

### CODE_SLICE (3)

**Ancre**

```ada
        if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );								-- FIRST(tranche)
```

### CODE_SLICE (4)

**Ancre**

```ada
	  declare
	    PFX_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );
	    PFX_NAME	: TREE	:= D( XD_SOURCE_NAME, PFX_TYPE );
	    IS_ANON	: BOOLEAN	:= D( SM_TYPE_SPEC, PFX_NAME ) /= PFX_TYPE;
	    TYPE_LVL	: INTEGER	:= DI( CD_LEVEL, PFX_TYPE );
	  begin
```

**Bloc à remplacer**

```ada
	    CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );				-- FIRST(tranche)
```

**Bloc à insérer à la place**

```ada
	    CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );				-- FIRST(tranche)
```

### CODE_SLICE (5)

**Ancre**

```ada
	PUT_LINE( DEFN_STR & "_disp" );

        end if;

        -- Offset de la borne inférieure de la slice :
        -- @data + (FIRST(slice) - FIRST(prefix)) * component_size
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
```

### CODE_SLICE (6)

**Ancre**

```ada
        PREFIX_ARRAY_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );
        PREFIX_IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, PREFIX_ARRAY_TYPE ) );
        PREFIX_IDX_TYPE	: TREE;
      begin
        CODE_OBJECT_ADDRESS( NAME );									-- @data du prefixe (la regle)

```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- borne basse de la tranche
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );								-- borne basse de la tranche
```

### CODE_SLICE (7)

**Ancre**

```ada
      begin
        PUT_LINE( "VAR " & PFX & ", Q" );
        CODE_ARRAY_OPERAND( NAME, PFX & "_op", FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) );		-- @doublet du prefixe
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 0" );								-- @donnees du prefixe
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );								-- FIRST(tranche)
```

### CODE_SLICE (8)

**Ancre**

```ada
    else
      TROU( "CODE_SLICE forme de nom", NAME );								--| vague 5 : adresse de base absente ;
												--| reste : .all vers designe NON contraint (Q1b)
    end if;

    if  IS_DESTINATION  then										-- Taille pour un BLKMOV
```

**Bloc à remplacer**

```ada
      CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
      CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
```

**Bloc à insérer à la place**

```ada
      CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
      CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
```

### CODE_SLICE (9)

**Ancre**

```ada

        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL )  & ", " & ANON_NAME & "_disp" );
        PUT_LINE( tab & "LVA" &  tab & IMAGE( CODI.CUR_LEVEL )  & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL )  & ", " & ANON_NAME & "__u" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );							-- En bits
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", COMP_SIZ" );
```

**Bloc à remplacer**

```ada
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _FST_1" );
        CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _FST_1" );
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS (agrégat actuel d'un formel contraint)

**Ancre**

```ada
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY
	    and then  QUALIFIE  and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY
	  then												--| point 2 : agregat qualifie par un
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| sous-type contraint : contrainte
				      CODI.FULL_TYPE_VIEW( TYPE_SPEC ),				--| applicable (others, LRM 4.3.2)
				      CONTRAINTE_APPLICABLE => TRUE );
```

**Bloc à insérer après l'ancre**

```ada
	  elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY		--| lot 80 : formel CONTRAINT, agregat
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_ARRAY					--| type par la base ANONYME du type
	    and then  D( SM_TYPE_SPEC, TYPE_NAME ) /= TYPE_SPEC						--| tableau contraint (jamais compilee :
	  then												--| c61008a, c74302b) : contrainte du
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| formel applicable (LRM 4.3.2)
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ),
				      CONTRAINTE_APPLICABLE => TRUE );
```

### CODE_RETURN

**Ancre**

```ada
  begin
    declare
      EXP			: TREE		:= D( AS_EXP, ADA_RETURN );
      BLOCK_BODY		: TREE		:= D( AS_BODY, CODI.ENCLOSING_BODY );
      ENCLOSING_LEVEL	: INTEGER		:= DI( CD_LEVEL, BLOCK_BODY );
    begin
```

**Bloc à insérer après l'ancre**

```ada
      EXP := CODI.AGREGAT_NU( EXP );									--| lot 80 : RETURN ((agregat)) (c74302b)
```

### CODE_ASSIGN

**Ancre**

```ada

				-----------
  procedure			CODE_ASSIGN		( ASSIGN :TREE )
  is				-----------

    DST_NAME	: TREE	:= D( AS_NAME, ASSIGN );							-- DESTINATION DONT ON VEUT L ADRESSE POUR Y METTRE LA SOURCE
```

**Bloc à remplacer**

```ada
    SRC_EXP	: TREE	:= D( AS_EXP, ASSIGN );							-- EXPRESSION SOURCE A AFFECTER
```

**Bloc à insérer à la place**

```ada
    SRC_EXP	: TREE	:= CODI.AGREGAT_NU( D( AS_EXP, ASSIGN ) );					-- EXPRESSION SOURCE A AFFECTER (lot 80 : ((agregat)))
```


## `expander-utils.adb`

### AGREGAT_NU (nouvelle, après VUE_COMPLETE)

**Ancre**

```ada
    end loop;

  end	VUE_COMPLETE;
	------------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^--
  function		  AGREGAT_NU		( E : TREE )	return TREE
  is			--------------
	--| Lot 80 : un agregat entre parentheses (X := ((1, 2, 3)), RETURN ((E3, V)), composant
	--| ((5, 10, 15)) d'un agregat) est l'agregat lui-meme (LRM 4.4 : la valeur de l'expression
	--| parenthesee est celle de l'expression) ; il doit etre code comme un agregat nu, avec son
	--| type de contexte et sa destination.  Toute autre expression est rendue inchangee.
    R : TREE := E;
  begin
    while  R /= TREE_VOID  and then  R.TY = DN_PARENTHESIZED  loop
      R := D( AS_EXP, R );
    end loop;
    if  R /= TREE_VOID  and then  R.TY = DN_AGGREGATE  then
      return R;
    end if;
    return E;

  end	AGREGAT_NU;
	----------


```


## `expander.adb`

### Spécification d'UTILS : AGREGAT_NU

**Ancre**

```ada
    procedure DEC_LEVEL;

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
```

**Bloc à insérer après l'ancre**

```ada
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
```

