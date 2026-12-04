# Lot 81 : plantages de l'expanseur, vues partielles (suite)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL (ANTICIPATE_INCOMPLETE_LEVEL)

**Ancre**

```ada
      end if;

    elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then
				---------------------------
				ANTICIPATE_INCOMPLETE_LEVEL:
      declare
```

**Bloc à remplacer**

```ada
        FULL_TYPE_SPEC	: TREE	:= D( XD_FULL_TYPE_SPEC, TYPE_SPEC );
      begin
```

**Bloc à insérer à la place**

```ada
        FULL_TYPE_SPEC	: TREE	:= CODI.VUE_COMPLETE( D( XD_FULL_TYPE_SPEC, TYPE_SPEC ) );		--| lot 81 : completion par un type
      begin												--| derive d'un incomplet (c38102a)
```

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC

**Ancre**

```ada
    LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
    TOTAL_ELEMENTS		: NATURAL;

    BASE_TYPE		: TREE			:= D( SM_BASE_TYPE, TYPE_SPEC );
    COMP_TYPE		: TREE			:= D( SM_COMP_TYPE, BASE_TYPE );
  begin
```

**Bloc à remplacer**

```ada
    if  COMP_TYPE.TY = DN_PRIVATE  or  COMP_TYPE.TY = DN_L_PRIVATE  then
      COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
    end if;

```

**Bloc à insérer à la place**

```ada
    COMP_TYPE := CODI.VUE_COMPLETE( COMP_TYPE );							--| lot 81 : aussi composant d'un type
												--| d'abord incomplet (c38005a)
```

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC (indice entier)

**Ancre**

```ada
      IDX_TYPE		: TREE;
      SRC_RANGE		: TREE		:= TREE_VOID;
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR+1 );

    begin
      POP( IDX_TYPE_LIST, IDX_TYPE );
```

**Bloc à remplacer**

```ada
      if  HAS_RANGES  then
```

**Bloc à insérer à la place**

```ada
      IDX_TYPE := CODI.VUE_COMPLETE( IDX_TYPE );						--| lot 81 : indice d'un type d'abord
      if  HAS_RANGES  then										--| incomplet (ARRAY (X2) OF X3, c38102a)
```

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC (indice énuméré)

**Ancre**

```ada

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( SRC_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );

      elsif  IDX_TYPE.TY = DN_INTEGER  then
        declare
```

**Bloc à remplacer**

```ada
	IDX_RANGE		: TREE		:= D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
	IDX_RANGE		: TREE		:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### COMPILE_ARRAY_TYPE_DIMENSION (indice d'un type d'abord incomplet)

**Ancre**

```ada
	-- elles, par HAS_RANGES / CODE_DISCRETE_RANGE_BOUND).
	-- Les bornes vivent dans SM_RANGE du type_spec ; ce sont des
	-- litteraux (definissants ou used names) : STATIC_BOUND_VALUE
	-- rend leur SM_POS, coherent avec le LI SM_POS emis au runtime (lot 60)
	-- pour les litteraux d'enumeration.
        declare
```

**Bloc à remplacer**

```ada
	IDX_RANGE		: TREE		:= D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
	IDX_RANGE		: TREE		:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### INSERE_LES_DISCRIMINANTS (discriminant de type privé)

**Ancre**

```ada
	    DISCRIMINANT_TYPE_SPEC	: TREE		:= D( SM_OBJ_TYPE, DISCRIMINANT_ID );
	    DISCRIMINANT_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, DISCRIMINANT_TYPE_SPEC );
	    DISCRIMINANT_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DISCRIMINANT_ID ) );
	    DISCRIMINANT_TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, DISCRIMINANT_TYPE_NAME ) );
	  begin
	    PUT( "USEINFO " & LVL_STR & ", " & DISCRIMINANT_STR & ", " );
```

**Bloc à remplacer**

```ada
	    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DISCRIMINANT_TYPE_SPEC ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, DISCRIMINANT_TYPE_SPEC ) );
```

**Bloc à insérer à la place**

```ada
	    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, CODI.VUE_COMPLETE( DISCRIMINANT_TYPE_SPEC ) ) ) & ", " );	--| lot 81 : discriminant
	    REGIONS_PATH( D( XD_SOURCE_NAME, DISCRIMINANT_TYPE_SPEC ) );						--| de type prive (c74306a)
```

### UNE

**Ancre**

```ada
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	  while  not IS_EMPTY( IDX_S )  loop							--| lot 55 : chaque dimension
	    POP( IDX_S, IDX );
	    K := K + 1;
	    if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	      PUT_LINE( "VAR " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) & ", D" );
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
```

**Bloc à insérer à la place**

```ada
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
```


## `expander-declarations.adb`

### FIRST_INDEX_RANGE

**Ancre**

```ada
	  raise PROGRAM_ERROR;
	end if;

	if  IDX.TY = DN_INDEX  then
	  return D( SM_RANGE, D( SM_TYPE_SPEC, IDX ) );
	else
```

**Bloc à remplacer**

```ada
	  return D( SM_RANGE, IDX );
```

**Bloc à insérer à la place**

```ada
	  return D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );
```

### BORNE_DISCR_OU_TYPE

**Ancre**

```ada
    begin
      if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, R ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	PUT_LINE( TYPE_INFO_STR( R ) & "." & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
      else
```

**Bloc à remplacer**

```ada
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
```

**Bloc à insérer à la place**

```ada
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### ADD_INDEX_DIMENSION

**Ancre**

```ada
      --
      -- In an unconstrained array, SM_INDEX_S may contain DN_INDEX nodes;
      -- their SM_TYPE_SPEC carries the range.  This is the shape seen in
      -- aggregates such as 1 .. LENGTH(...).
      if  INDEX_NODE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, INDEX_NODE );
```

**Bloc à remplacer**

```ada
        RNG      := D( SM_RANGE, IDX_TYPE );
      else
        RNG      := D( SM_RANGE, INDEX_NODE );
```

**Bloc à insérer à la place**

```ada
        RNG      := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );						--| lot 81 : aussi indice d'un type
												--| d'abord incomplet
      else
        RNG      := D( SM_RANGE, CODI.VUE_COMPLETE( INDEX_NODE ) );
```

### BORNE_INDICE

**Ancre**

```ada
      IDX_RANGE	: TREE;
      B		: TREE;
    begin
      if  IDX_TYPE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
```

**Bloc à remplacer**

```ada
      IDX_RANGE := D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_INDEX_SUBTYPE_FIRST

**Ancre**

```ada
	      FST		: TREE;
	    begin
	      POP( IDX_S, IDX_TYPE );
	      if  IDX_TYPE.TY = DN_INDEX  then							-- idiome ADD_INDEX_DIMENSION
	        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	      end if;
```

**Bloc à remplacer**

```ada
	      IDX_RANGE := D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
	      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### INDICE_FIRST

**Ancre**

```ada
	        IDX_RANGE	: TREE;
	        FST	: TREE;
	      begin
	        if  IDX_TYPE.TY = DN_INDEX  then
		IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	        end if;
```

**Bloc à remplacer**

```ada
	        IDX_RANGE := D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
	        IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### MIN_MAX

**Ancre**

```ada
		    IDX_TYPE	: TREE		:= IDX_NODE;
		    IDX_RANGE	: TREE;
		  begin
		    if  IDX_TYPE.TY = DN_INDEX  then
		      IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
		    end if;
```

**Bloc à remplacer**

```ada
		    IDX_RANGE := D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
		    IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```


## `expander-expressions-agregats.adb`

### CANONICAL_RECORD_AGGREGATE (discriminant lu par VALEUR_OU_VIDE)

**Ancre**

```ada
		  raise PROGRAM_ERROR;
		end if;

		POP( NORM_SEQ, COMP_EXP );

		declare
```

**Bloc à remplacer**

```ada
		  SV	: TREE	:= D( SM_VALUE, COMP_EXP );
```

**Bloc à insérer à la place**

```ada
		  SV	: TREE	:= CODI.VALEUR_OU_VIDE( COMP_EXP );					--| lot 81 : discriminant A (I) (c32001c)
```


## `expander-expressions-allocateurs.adb`

### ALLOUER_EN_TETE_CONTRAINT

**Ancre**

```ada
    while  not IS_EMPTY( IDX_S )  loop								-- bornes, une evaluation
      POP( IDX_S, IDX );
      NB := NB + 1;
      PUT_LINE( "VAR " & V( "F", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "L", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "S", NB ) & ", D" );
```

**Bloc à remplacer**

```ada
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "F", NB ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "F", NB ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```

### ALLOUER_EN_TETE_COPIE

**Ancre**

```ada
        K	: NATURAL		:= 0;
      begin
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	CHAMP_SOURCE( "FST_" & IMAGE( K ) );
```

**Bloc à remplacer**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```

### ALLOUER_CONTRAINT_COPIE

**Ancre**

```ada
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );
    if  CODI.CHECKS_ENABLED  then
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        K := K + 1;
        CHAMP_SOURCE( "FST_" & IMAGE( K ) );
```

**Bloc à remplacer**

```ada
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```


## `expander-expressions-attributs.adb`

### CODE_CONSTRAINED

**Ancre**

```ada
      else
        TROU( "CODE_CONSTRAINED prefixe non traite", PREFIX_DEFN );						--| vague 2 (cat. D) : LI 0 mentait, conserve
        PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        return;
      end if;

```

**Bloc à remplacer**

```ada
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

```

**Bloc à insérer à la place**

```ada
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : aussi derive d'un prive
												--| hors paquetage (c34009a, c74207b)
```

### CODE_CONSTRAINED

**Ancre**

```ada
	      PUT_LINE( tab & "LI" & tab & "1" );					-- constante
	    end if;
	  end;

        when DN_CONSTRAINED_ARRAY
	   | DN_INTEGER
```

**Bloc à remplacer**

```ada
	   | DN_FLOAT
```

**Bloc à insérer à la place**

```ada
	   | DN_FLOAT  | DN_FIXED
```

### CODE_FIRST_LAST

**Ancre**

```ada
		( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
		  or else  TYPE_SPEC.TY = DN_FIXED )  then
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> TYPE_SPEC, IS_LAST=> IS_LAST );

	    else
	      declare
```

**Bloc à remplacer**

```ada
	        PREFIX_TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
```

**Bloc à insérer à la place**

```ada
	        PREFIX_TS	: TREE	:= CODI.VUE_COMPLETE( D( SM_TYPE_SPEC, PREFIX_DEFN ) );		--| lot 81 : T'FIRST, T prive (c83031c)
```

### CODE_FIRST_LAST

**Ancre**

```ada
		    NUM_DIM := DI( SM_VALUE, DIM_EXP );
		  end if;
		  for K in 1 .. NUM_DIM  loop			-- avancer jusqu'a la dimension
		    POP( IDX_S, IDX_TYPE );
		  end loop;
		  DIM := NUM_DIM;
```

**Bloc à remplacer**

```ada
		  TYPE_RANGE := D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
		  TYPE_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### CODE_LENGTH

**Ancre**

```ada
	    if  DIM_EXP /= TREE_VOID  then
	      NUM_DIM := DI( SM_VALUE, DIM_EXP );
	    end if;
	    for K in 1 .. NUM_DIM  loop
	      POP( IDX_S, IDX_TYPE );
	    end loop;
```

**Bloc à remplacer**

```ada
	    RNG	:= D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
	    RNG	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```

### CODE_SIZE (TYPE_SIZE)

**Ancre**

```ada
	  IDX_S := LIST( D( SM_INDEX_S, ARR ) );
	  while  STATIQUE  and then  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    if  IDX.TY = DN_INDEX  then
	      RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	    else
```

**Bloc à remplacer**

```ada
	      RNG := D( SM_RANGE, IDX );
```

**Bloc à insérer à la place**

```ada
	      RNG := D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );
```

### CODE_SIZE (indices statiques)

**Ancre**

```ada
			TYPE_SIZE:
      declare
        TYPE_NAME		: TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
```

**Bloc à remplacer**

```ada
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

```

**Bloc à insérer à la place**

```ada
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : prive, incomplet, derive d'un prive
												--| hors paquetage (c34009a, cd1009v)
```

### CODE_SMALL

**Ancre**

```ada


		----------
    procedure	CODE_SMALL
    is		----------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
```

**Bloc à remplacer**

```ada
      TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, PREFIX_DEFN );

    begin
        declare
	BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
	BASE_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_TYPE );
	BASE_SPEC		: TREE		:= D( SM_TYPE_SPEC, BASE_TYPE_NAME );
```

**Bloc à insérer à la place**

```ada
      TYPE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PREFIX_DEFN ) );	--| lot 81 : T'SMALL, T d'abord
												--| incomplet ou prive (c38102e)
    begin
        declare
	BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
	BASE_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_TYPE );
	BASE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BASE_TYPE_NAME ) );
```

### CODE_ATTRIBUTE (préfixe appel d'accès à tableau)

**Ancre**

```ada
      end if;

    end	CODE_PREFIXE_TABLEAU_EVALUE;
	---------------------------

  begin
```

**Bloc à remplacer**

```ada
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL  then
```

**Bloc à insérer à la place**

```ada
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID					--| lot 81 : F (X)'FIRST, F rendant un acces
    then												--| a un tableau (Q1b, c34007d) : chemin general
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED (désigné contraint)

**Ancre**

```ada
	PUT_LINE( tab & "CEQ" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_EXP( EXP );
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	PUT_LINE( tab & "DUP" );
```

**Bloc à remplacer**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
```

**Bloc à insérer à la place**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
```

### CODE_INDEXED (indices)

**Ancre**

```ada
      end;
    end if;


    declare
      ARRAY_DEFN		: TREE			:= D( SM_DEFN, NAME );
```

**Bloc à remplacer**

```ada
      EXP_TYPE		: TREE			:= D( SM_EXP_TYPE, NAME );
      EXP_TYPE_NAME		: TREE			:= D( XD_SOURCE_NAME, EXP_TYPE );
```

**Bloc à insérer à la place**

```ada
      EXP_TYPE		: TREE			:= CODI.VUE_COMPLETE( D( SM_EXP_TYPE, NAME ) );	--| lot 81 : prive dont la vue
      EXP_TYPE_NAME		: TREE			:= D( XD_SOURCE_NAME, EXP_TYPE );			--| complete est un tableau (cd5011s)
```


## `expander-expressions-composites.adb`

### COMPOSANT_MULTIDIM

**Ancre**

```ada
	      end if;
	      POP( IDX_S, IDX );
	      if  not IS_EMPTY( IDX_S )  then
	        return  TRUE;
	      end if;
	      declare										--| lot 55 : une dimension, bornes non
```

**Bloc à remplacer**

```ada
	        RNG	: TREE	:= D( SM_RANGE, IDX );						--| re-emissibles (-3, variable : c43204e)
```

**Bloc à insérer à la place**

```ada
	        RNG	: TREE	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );						--| re-emissibles (-3, variable : c43204e)
```

### CODE_ARRAY_OPERAND (indices)

**Ancre**

```ada
	        if  not IS_EMPTY( IDX_LIST )  then							-- style BRUYANT (piege n 53)
		PUT_LINE( "; CODE_ARRAY_OPERAND : composant tableau inline multi-dimensions non gere" );
		raise PROGRAM_ERROR;
	        end if;

	        declare
```

**Bloc à remplacer**

```ada
		IDX_RANGE : TREE	:= D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
		IDX_RANGE : TREE	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
```


## `expander-expressions-controles.adb`

### BORNE

**Ancre**

```ada
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & INF );
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	BORNE( "FST_" & IMAGE( K ) );
```

**Bloc à remplacer**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION

**Ancre**

```ada
	-- AVANT de coder la source, sinon garde F-A. Critere IDENTIQUE a
	-- celui de la garde (operandes DN_FIXED) : interception >= garde
	-- par construction. NB : SM_EXP_TYPE ABSENT sur le FUNCTION_CALL
	-- ne se teste PAS (sentinelle VOID/NIL incertaine -- lecon F-3).
      if  FULL_TYPE_VIEW( TARGET_TYPE ).TY = DN_FIXED
      and then  SRC_EXP.TY = DN_FUNCTION_CALL
```

**Bloc à insérer après l'ancre**

```ada
      and then  D( AS_NAME, SRC_EXP ).TY in CLASS_DESIGNATOR				--| lot 81 : pas T'SUCC (X) (c34002a)
```

### TEST_BORNES

**Ancre**

```ada
  begin
    PUT_LINE( tab & "LI" & tab & "1" );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      BORNE( "FST_" & IMAGE( K ) );
```

**Bloc à remplacer**

```ada
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      BORNE( "LST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      BORNE( "LST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```

### CODE_TYPE_MEMBERSHIP

**Ancre**

```ada

	-- LRM 4.5.2, forme X in MARQUE : pour un scalaire, FST <= X <= LST du sous-type designe.
	-- MIROIR de CODE_RANGE_MEMBERSHIP. SEMANTIQUE, pas un check : PAS de garde CHECKS_ENABLED.
	-- Piege n 80 sans objet : la marque est un NOM, jamais un sous-type anonyme.
    EXP	: TREE	:= D( AS_EXP,  TYPE_MEMBERSHIP );
    OP	: TREE	:= D( AS_MEMBERSHIP_OP, TYPE_MEMBERSHIP );
```

**Bloc à remplacer**

```ada
    TS	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, TYPE_MEMBERSHIP ) ) );
```

**Bloc à insérer à la place**

```ada
    TS	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, CODI.LAST_OF_SELECTED( D( AS_NAME, TYPE_MEMBERSHIP ) ) ) );	--| lot 81 : X IN P.T (cd7202a)
```


## `expander-expressions.adb`

### NOM_ETENDU_D_OBJET

**Ancre**

```ada
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );								-- FIRST(tranche)
        POP( IDX_S, IDX );
```

**Bloc à remplacer**

```ada
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );				-- FIRST(prefixe)
```

**Bloc à insérer à la place**

```ada
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );				-- FIRST(prefixe)
```


## `expander-utils.adb`

### VALEUR_OU_VIDE (nouvelle, après AGREGAT_NU)

**Ancre**

```ada

  end	AGREGAT_NU;
	----------


			--^^^^^^^^^^^^^^^--
```

**Bloc à insérer après l'ancre**

```ada
  function		  VALEUR_OU_VIDE		( E : TREE )	return TREE
  is			------------------
	--| Lot 81 : SM_VALUE (valeur statique) n'existe que sur certains noeuds d'expression (diana_NODES :
	--| used_char, used_object_id, attribute, selected, function_call, short_circuit, numeric_literal,
	--| null_access, range_membership, type_membership, conversion, qualified, parenthesized).  Pour un
	--| autre noeud (indexed, slice, all, agregat, litteral chaine, allocateur...), D leverait
	--| PROGRAM_ERROR : TREE_VOID, la valeur n'est pas statique.
  begin
    case  E.TY  is
    when  DN_USED_CHAR | DN_USED_OBJECT_ID | DN_ATTRIBUTE | DN_SELECTED | DN_FUNCTION_CALL
	| DN_SHORT_CIRCUIT | DN_NUMERIC_LITERAL | DN_NULL_ACCESS | DN_RANGE_MEMBERSHIP
	| DN_TYPE_MEMBERSHIP | DN_CONVERSION | DN_QUALIFIED | DN_PARENTHESIZED =>
      return  D( SM_VALUE, E );
    when  others =>
      return  TREE_VOID;
    end case;

  end	VALEUR_OU_VIDE;
	--------------


			--^^^^^^^^^^^^^^^--
```

### BORNE_ELABOREE

**Ancre**

```ada
    end if;
    T := D( SM_OBJ_TYPE, COMP_ID );
    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    for  J  in  1 .. K  loop									--| lot 55 : dimension K
      POP( IDX_S, IDX );
    end loop;
```

**Bloc à remplacer**

```ada
    RNG := D( SM_RANGE, IDX );
```

**Bloc à insérer à la place**

```ada
    RNG := D( SM_RANGE, VUE_COMPLETE( IDX ) );
```

### EST_COMPOSANT_DISCR

**Ancre**

```ada
    end if;

    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      if  ( IDX.TY = DN_INTEGER  or else  IDX.TY = DN_ENUMERATION )
```

**Bloc à remplacer**

```ada
      and then  CONTIENT_DISCRIMINANT( D( SM_RANGE, IDX ) )
```

**Bloc à insérer à la place**

```ada
      and then  CONTIENT_DISCRIMINANT( D( SM_RANGE, VUE_COMPLETE( IDX ) ) )
```


## `expander.adb`

### Spécification d'UTILS : VALEUR_OU_VIDE

**Ancre**

```ada

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
```

**Bloc à insérer après l'ancre**

```ada
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
```

