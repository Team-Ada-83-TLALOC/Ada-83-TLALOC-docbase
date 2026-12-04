# Lot 85 : accès avant élaboration

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_SUBPROG_ENTRY_DECL (EMETTRE_DRAPEAU, nouvelle procédure locale ; spécification recodée)

**Ancre**

```ada
    SOURCE_NAME			: TREE	:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );

    SAVE_NO_SUB_PARAM		: BOOLEAN := CODI.NO_SUBP_PARAMS;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;
    IS_AN_INSTANTIATION		: BOOLEAN := D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_INSTANTIATION;

```

**Bloc à remplacer**

```ada
  begin
    if  CODI.DEBUG  then PUT( tab50 & "; sub program entry decl" ); end if;
    NEW_LINE;

    if  not (SOURCE_NAME.TY in CLASS_SUBPROG_NAME)  then
      PUT_LINE( "ANOMALIE : EXPANDER.DECLARATIONS.CODE_SUBPROG_ENTRY_DECL ; SOURCE_NAME.TY pas dans CLASS_SUBPROG_NAME" );
      raise PROGRAM_ERROR;
    else
      if  CODI.IN_SPEC_UNIT
      then DB( CD_COMPILED, SOURCE_NAME, TRUE );
      else
        if  DB( CD_COMPILED, SOURCE_NAME )  then
	return;
```

**Bloc à insérer à la place**

```ada
		---------------
    procedure	EMETTRE_DRAPEAU								--| lot 85 (LRM 3.9) : drapeau d'elaboration
    is		---------------								--| du corps, a 0 jusqu'a son elaboration
      DRAPEAU	:constant STRING	:= DRAPEAU_ELABORATION( SOURCE_NAME );
    begin
      if  DRAPEAU'LENGTH > 0  and then  SAVE_OUTPUT_CODE
        and then  D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY /= DN_RENAMES_UNIT
      then
        PUT_LINE( "VAR " & DRAPEAU & ", D" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DRAPEAU );
      end if;
    end	EMETTRE_DRAPEAU;
	---------------

  begin
    if  CODI.DEBUG  then PUT( tab50 & "; sub program entry decl" ); end if;
    NEW_LINE;

    if  not (SOURCE_NAME.TY in CLASS_SUBPROG_NAME)  then
      PUT_LINE( "ANOMALIE : EXPANDER.DECLARATIONS.CODE_SUBPROG_ENTRY_DECL ; SOURCE_NAME.TY pas dans CLASS_SUBPROG_NAME" );
      raise PROGRAM_ERROR;
    else
      if  CODI.IN_SPEC_UNIT
      then DB( CD_COMPILED, SOURCE_NAME, TRUE );
      else
        if  DB( CD_COMPILED, SOURCE_NAME )  then
	EMETTRE_DRAPEAU;										--| lot 85 : specification de bibliotheque
	return;											--| recodee par l'unite du corps
```

### CODE_SUBPROG_ENTRY_DECL (après DEC_LEVEL)

**Ancre**

```ada
      CODE_HEADER( D( AS_HEADER, SUBPROG_ENTRY_DECL ) );
      CODI.OUTPUT_CODE := TRUE;
      CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    end;
    DEC_LEVEL;

```

**Bloc à insérer après l'ancre**

```ada
    EMETTRE_DRAPEAU;

```


## `expander-structures.adb`

### STRUCTURES (variable DECL_A_VERIFIER)

**Ancre**

```ada
				----------
	package body		STRUCTURES
				----------
is

  THE_COMPILATION_UNIT	: TREE;
```

**Bloc à insérer après l'ancre**

```ada
  DECL_A_VERIFIER		: TREE		:= TREE_VOID;					--| lot 85 : declaration dont le corps propre teste le
											--| drapeau d'elaboration (pose par CODE_SUBPROGRAM_BODY,
											--| lu et efface en tete de CODE_BLOCK_BODY)
```

### CODE_SUBPROGRAM_BODY (drapeau à 1)

**Ancre**

```ada
    if  DECL_ID.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( DECL_ID );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
      DEFINIR_UNITE_SANS_CODE( DECL_ID );								--| lot 70 : un corps generique n'est jamais
      return;											--| code, seules ses instances (copies)
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  DECL_ID /= SOURCE_NAME  and then  ENCLOSING_BODY /= TREE_VOID					--| hors corps propre d'une sous-unite
      and then  DRAPEAU_ELABORATION( DECL_ID )'LENGTH > 0						--| (la souche a pose le drapeau)
    then												--| lot 85 (LRM 3.9) : le corps est elabore
      declare											--| ici : drapeau de la declaration a 1
        NIV	:constant INTEGER	:= INTEGER( CODI.CUR_LEVEL );				--| niveau de la region : celui de la
											--| declaration (meme region ou corps de
											--| paquetage au meme niveau)
      begin
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT( tab & "SD" & tab & IMAGE( NIV ) & ", " );
        if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, DECL_ID ).TY = DN_PACKAGE_ID  then
	REGIONS_PATH( DECL_ID );
        end if;
        PUT_LINE( DRAPEAU_ELABORATION( DECL_ID ) );
      end;
    end if;

```

### CODE_SUBPROGRAM_BODY (DECL_A_VERIFIER)

**Ancre**

```ada
        PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
      end if;


      DECLARATIONS.CODE_HEADER( D( SM_SPEC, SOURCE_NAME ) );

```

**Bloc à insérer après l'ancre**

```ada
      if  CODI.CHECKS_ENABLED
        and then  DECL_ID /= SOURCE_NAME  and then  SAVE_ENCLOSING /= TREE_VOID			--| lot 85 : test d'entree, meme regle
        and then  DRAPEAU_ELABORATION( DECL_ID )'LENGTH > 0						--| que la pose du drapeau
      then
        DECL_A_VERIFIER := DECL_ID;
      end if;
```

### CODE_BLOCK_BODY -> LEVER_PROGRAM_ERROR

**Ancre**

```ada
	---------------------

		-------------------
    procedure	LEVER_PROGRAM_ERROR
    is		-------------------
    begin
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LCA" & tab & "STANDARD.PROGRAM_ERROR__exc.data_ptr" );
      PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
      PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
```

**Bloc à insérer à la place**

```ada
      PUT_LINE( tab & "BRA" & tab & "STANDARD.pe_raise_" );						--| lot 85 : trampoline unique
```

### CODE_BLOCK_BODY (test d'entrée)

**Ancre**

```ada
    then  PUT( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    end if;

    if  CODI.DEBUG  then PUT( tab50 & ";    BODY ELAB" ); end if;
    NEW_LINE;

```

**Bloc à insérer après l'ancre**

```ada
    if  DECL_A_VERIFIER /= TREE_VOID  then								--| lot 85 (LRM 3.9) : appel avant l'elaboration
      declare											--| du corps : PROGRAM_ERROR, levee a l'entree,
        DECL	:constant TREE	:= DECL_A_VERIFIER;						--| avant tout handler du corps
        NIV	:constant INTEGER	:= INTEGER( CODI.CUR_LEVEL ) - 1;			--| region englobante du corps (CD_LEVEL
											--| d'une copie d'instance peut etre celui
											--| du generique de bibliotheque)
      begin
        PUT( tab & "LD" & tab & IMAGE( NIV ) & ", " );
        if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, DECL ).TY = DN_PACKAGE_ID  then
	REGIONS_PATH( DECL );
        end if;
        PUT_LINE( DRAPEAU_ELABORATION( DECL ) );
        PUT_LINE( tab & "BF" & tab & "STANDARD.pe_raise_" );
      end;
      DECL_A_VERIFIER := TREE_VOID;
    end if;

```


## `expander-utils.adb`

### DRAPEAU_ELABORATION (nouvelle fonction, avant SUFFIXE_PORTEUR)

**Ancre**

```ada
    end if;

  end	TYPE_INFO_STR;
	-------------


```

**Bloc à insérer après l'ancre**

```ada
			-----------------------
  function		  DRAPEAU_ELABORATION		( DECL : TREE )	return STRING
  is			-----------------------
	--| Lot 85 (LRM 3.9, conception_lot85.md) : un sous-programme dont la declaration precede le
	--| corps, hors unite de bibliotheque, a un drapeau d'elaboration : cellule pose a 0 a la
	--| declaration, a 1 a l'elaboration du corps, testee a l'entree du corps (PROGRAM_ERROR si 0).
	--| Rend son nom, sinon "".  Meme regle a la declaration et au corps.
    REGION	: TREE;
  begin
    if  DECL = TREE_VOID  or else  DECL.TY not in CLASS_SUBPROG_NAME
      or else  ( D( CD_LABEL, DECL ).PT = P  and then  D( CD_LABEL, DECL ).TY = DN_VIRGIN )
    then
      return  "";
    end if;
    if  D( SM_UNIT_DESC, DECL ).TY = DN_INSTANTIATION						--| instance (corps copie, sans declaration
      or else  D( SM_UNIT_DESC, DECL ).TY = DN_RENAMES_UNIT						--| codee) ; renommage (pas de corps)
    then
      return  "";
    end if;
    REGION := D( XD_REGION, DECL );
    if  REGION = TREE_VOID
      or else  ( REGION.TY = DN_PACKAGE_ID
	       and then  ( PRINT_NAME( D( LX_SYMREP, REGION ) ) = "STANDARD"
		         or else  PRINT_NAME( D( LX_SYMREP, REGION ) ) = "_STANDRD" ) )
    then
      return  "";											--| sous-programme de bibliotheque
    end if;
    return  LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, DECL ) ) ) & '_'
	  & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, DECL ) ) ) & "__elab";
  end	  DRAPEAU_ELABORATION;
	-----------------------


```


## `expander.adb`

### spécification de CODI

**Ancre**

```ada
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
    function  SUFFIXE_PORTEUR		( T : TREE )			return STRING;			--| lot 82 : "__desig", "__comp" ou ""
```

**Bloc à insérer après l'ancre**

```ada
    function  DRAPEAU_ELABORATION	( DECL : TREE )			return STRING;			--| lot 85 : "<SOUS-PROG>_Ln__elab" ou "" (LRM 3.9)
```

### CREATE_FAS_MAIN_FILE (trampoline pe_raise_)

**Ancre**

```ada
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
	PUT_LINE( "ne_raise_:" );									-- NUMERIC_ERROR (utilise a partir de E-E)
	PUT_LINE( tab & "LCA" & tab & "NUMERIC_ERROR__exc.data_ptr" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
```

**Bloc à insérer après l'ancre**

```ada
	PUT_LINE( "pe_raise_:" );									--| lot 85 : PROGRAM_ERROR (fin de fonction,
	PUT_LINE( tab & "LCA" & tab & "PROGRAM_ERROR__exc.data_ptr" );					--| LRM 6.5 ; acces avant elaboration,
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );					--| LRM 3.9)
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
```

