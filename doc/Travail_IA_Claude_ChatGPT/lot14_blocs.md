# Lot 14 — vue pleine dans CODE_SELECTED ; opérateur qui renomme une fonction

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### CODE_SELECTED.PROCESS_DESIGNATOR — fonction locale DESIG_TYPE (vue pleine)

**Ancre**

```ada

        DESIGNATOR		: TREE		:= D( AS_DESIGNATOR, SELECTED );
        DESIGNATOR_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DESIGNATOR ) );
        DESIGNATOR_DEFN	: TREE		:= D( SM_DEFN, DESIGNATOR );
        DESIGNATOR_LEVEL	: INTEGER;

```

**Bloc à remplacer**

```ada
      begin
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then

	if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR  or else  CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
```

**Bloc à insérer à la place**

```ada
		----------
        function	DESIG_TYPE	return TREE
        is		----------
		--| Vue pleine du type du designateur (lue a l'usage : un nom de
		--| sous-programme n'a pas de SM_EXP_TYPE). Composant de type
		--| PRIVE a vue pleine scalaire : VALEUR, comme les objets (lot 10).
        begin
	return  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, DESIGNATOR ) );
        end	DESIG_TYPE;
		----------

      begin
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then

	if  ( DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE ) )
```

### CODE_SELECTED.PROCESS_DESIGNATOR — variable de paquetage : DESIG_TYPE

**Ancre**

```ada
	-- segfault d'ADA_COMP au premier scalaire de package affecte.
	-- Symetrique des branches DN_COMPONENT_ID, qui testent IS_SOURCE.
	  PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );

```

**Bloc à remplacer**

```ada
	elsif  D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR  then
	  DESIGNATOR_LEVEL := DI( CD_LEVEL, DESIGNATOR_DEFN );
	  PUT( tab & OPER_LOAD_STR( D( SM_EXP_TYPE, DESIGNATOR ) ) & tab & IMAGE( DESIGNATOR_LEVEL ) & ", " );
```

**Bloc à insérer à la place**

```ada
	elsif  DESIG_TYPE.TY in CLASS_SCALAR  then
	  DESIGNATOR_LEVEL := DI( CD_LEVEL, DESIGNATOR_DEFN );
	  PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & IMAGE( DESIGNATOR_LEVEL ) & ", " );
```

### CODE_SELECTED.PROCESS_DESIGNATOR — composant, préfixe paramètre ou objet : DESIG_TYPE

**Ancre**

```ada
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    else
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    end if;

```

**Bloc à remplacer**

```ada
	    if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( D( SM_EXP_TYPE, DESIGNATOR ) ) );

	    else
	      PUT( tab & "LIVA " );
	    end	if;

	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
	    if	( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( D( SM_EXP_TYPE, DESIGNATOR ) ) );
```

**Bloc à insérer à la place**

```ada
	    if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );

	    else
	      PUT( tab & "LIVA " );
	    end	if;

	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
	    if	( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );
```

### CODE_SELECTED.PROCESS_DESIGNATOR — composant, préfixe calculé : DESIG_TYPE

**Ancre**

```ada
	    PUT_LINE( DESIGNATOR_STR );

	  end if;

	else
	    -- NAME est une expression composite resolue en adresse directe sur la pile
```

**Bloc à remplacer**

```ada
	  if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
		   or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
		   and  IS_SOURCE  then
	      -- Champ scalaire terminal : load direct depuis l'adresse en sommet de pile
	    PUT( tab & OPER_LOAD_STR( D( SM_EXP_TYPE, DESIGNATOR ) ) );
```

**Bloc à insérer à la place**

```ada
	  if  ( DESIG_TYPE.TY in CLASS_SCALAR
		   or else CODI.EST_ACCES( DESIG_TYPE ) )
		   and  IS_SOURCE  then
	      -- Champ scalaire terminal : load direct depuis l'adresse en sommet de pile
	    PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) );
```

### CODE_FUNCTION_CALL — opérateur dont l'origine est une fonction (RENAMES)

**Ancre**

```ada
      declare
        OP_DEFN	: TREE	:= D( SM_DEFN, NAME );
      begin
        if  OP_DEFN.TY = DN_OPERATOR_ID  then
	OP_DEFN := SUBPROGRAM_ORIGIN( OP_DEFN );						-- renames d'un predefini : viser l'origine (LRM 8.5)
        end if;
```

**Bloc à remplacer**

```ada
        if  OP_DEFN.TY = DN_OPERATOR_ID  then
```

**Bloc à insérer à la place**

```ada
        if  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| FUNCTION "+" ( .. ) RENAMES G : l'origine
```

