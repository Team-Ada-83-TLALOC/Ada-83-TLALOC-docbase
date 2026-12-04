# Lot 49 — compatibilité des contraintes de records statiques (LRM 3.7.2), égalité avec un agrégat de record dérivé, place des composants records contraints

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL — branche DN_CONSTRAINED_ACCESS (désigné anonyme)

**Ancre**

```ada
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DES, LIST( D( SM_NORMALIZED_DSCRMT_S, DES ) ),
					     SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DROP" );
```

**Bloc à insérer après l'ancre**

```ada
	else											--| lot 49 : designe record STATIQUE
	  DECLARATIONS.CONTROLER_COMPATIBILITE( DES, ACCES => TYPE_SPEC, ANONYME_SEUL => TRUE );
```

### COMPILE_ARRAY_TYPE_DIMENSION — composant record statique contraint

**Ancre**

```ada
	PUT_LINE( "VAR _FST_" & DIM_NBR_STR & ", D" );
	PUT_LINE( "VAR _LST_" & DIM_NBR_STR & ", D" );

```

**Bloc à insérer après l'ancre**

```ada
	if  ELEMENT_SIZ > 0  and then  not CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then		--| lot 49 : composant record STATIQUE
	  DECLARATIONS.CONTROLER_COMPATIBILITE( COMP_TYPE, ANONYME_SEUL => TRUE );			--| contraint (LRM 3.6.1, 3.7.2)
	end if;

```

### CTL_LISTE

**Ancre**

```ada
	    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
```

**Bloc à remplacer**

```ada
	      if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
```

**Bloc à insérer à la place**

```ada
	      if  EST_DYNAMIQUE
		and then  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
```

### CTL_LISTE

**Ancre**

```ada
					   LIST( D( SM_NORMALIZED_DSCRMT_S, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) ),
					   SUR_LE_TAS => FALSE );
		PUT_LINE( tab & "DROP" );
```

**Bloc à insérer après l'ancre**

```ada
	      elsif  ID.TY = DN_COMPONENT_ID						--| lot 49 : composant record STATIQUE
		and then  not CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )			--| a contrainte fixe (LRM 3.7.2)
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ).TY = DN_CONSTRAINED_RECORD
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, ID ), COMP_ID => ID, OWNER => TYPE_SPEC,
						      ANONYME_SEUL => TRUE );
```

### CODE_RECORD_DECL — bloc CONTROLER_COMPOSANTS_RECORDS

**Ancre**

```ada
      end	CTL_LISTE;
		---------
    begin
```

**Bloc à remplacer**

```ada
      if  EST_DYNAMIQUE  then
	CTL_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );
```

**Bloc à insérer à la place**

```ada
      if  EST_DYNAMIQUE  or else  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then			--| lot 49 : aussi les records statiques
	CTL_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );						--| (derive : controles du parent)
```

### CODE_CONSTRAINED_RECORD_DECL

**Ancre**

```ada
    DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) ),
				       SUR_LE_TAS => FALSE );
    PUT_LINE( tab & "DROP" );
```

**Bloc à remplacer**

```ada
  end if;

  end	CODE_CONSTRAINED_RECORD_DECL;
```

**Bloc à insérer à la place**

```ada
  elsif  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME	--| lot 49 : record STATIQUE (LRM 3.7.2),
  then												--| composants a contrainte dependante
    DECLARATIONS.CONTROLER_COMPATIBILITE( TYPE_SPEC );
  end if;

  end	CODE_CONSTRAINED_RECORD_DECL;
```


## `expander-declarations.adb`

### Nouveau, avant INIT_RECORD_A : COMPOSANT_A_CONTRAINTE_DEPENDANTE, A_CONTRAINTE_DEPENDANTE ; en-tête d'INIT_RECORD_A

**Ancre**

```ada
	---------------------


```

**Bloc à remplacer**

```ada
			-------------
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  COMP_ID, OWNER :TREE := TREE_VOID )				--| lot 34 : composant d'un record
```

**Bloc à insérer à la place**

```ada
			-----------------------------------
  function		COMPOSANT_A_CONTRAINTE_DEPENDANTE	( COMP_ID :TREE )		return BOOLEAN
  is			-----------------------------------
	--| Lot 49 (LRM 3.7.2) : composant de sous-type record contraint dont une expression
	--| de la contrainte reference un discriminant de l'englobant (C1 : REC (D3, F1)) :
	--| sa compatibilite depend des discriminants de l'objet.
    CT			: TREE;
    EXP_S		: SEQ_TYPE;
    EXP			: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
      return  FALSE;
    end if;
    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    if  CT.TY /= DN_CONSTRAINED_RECORD  then
      return  FALSE;
    end if;
    EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, CT ) );
    while  not IS_EMPTY( EXP_S )  loop
      POP( EXP_S, EXP );
      if  CODI.CONTIENT_DISCRIMINANT( EXP )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	COMPOSANT_A_CONTRAINTE_DEPENDANTE;
	---------------------------------


			-----------------------
  function		A_CONTRAINTE_DEPENDANTE	( REC_BASE :TREE )		return BOOLEAN
  is			-----------------------
	--| Lot 49 : un composant du record REC_BASE, variantes comprises, a une contrainte
	--| qui depend d'un discriminant (COMPOSANT_A_CONTRAINTE_DEPENDANTE).

		-----
    function	LISTE	( CL :TREE )		return BOOLEAN
    is		-----
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
      V_S	: SEQ_TYPE;
      V_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return  FALSE;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	declare
	  I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	  I	: TREE;
	begin
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  COMPOSANT_A_CONTRAINTE_DEPENDANTE( I )  then
	      return  TRUE;
	    end if;
	  end loop;
	end;
        end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return  FALSE;
      end if;
      V_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( V_S )  loop
        POP( V_S, V_E );
        if  V_E.TY = DN_VARIANT  and then  LISTE( D( AS_COMP_LIST, V_E ) )  then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    end	LISTE;
	-----

  begin
    if  REC_BASE.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    return  LISTE( D( SM_COMP_LIST, REC_BASE ) );
  end	A_CONTRAINTE_DEPENDANTE;
	-----------------------


			-------------
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  COMP_ID, OWNER :TREE := TREE_VOID;				--| lot 34 : composant d'un record
					  CONTROLES_SEULS :BOOLEAN := FALSE )				--| lot 49 : contraintes seules
```

### INIT_RECORD_A

**Ancre**

```ada
      end;
    end loop;

```

**Bloc à remplacer**

```ada
    if  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
```

**Bloc à insérer à la place**

```ada
    if  CONTROLES_SEULS  then									--| lot 49 : ses composants a contrainte
      CODE_INIT_IMPLICITE( C_TYPE, OBJ_VAR, CONTROLES_SEULS => TRUE );				--| dependante, sans valeur par defaut
    elsif  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
```

### CODE_INIT_IMPLICITE — en-tête

**Ancre**

```ada


			------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING )
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  CONTROLES_SEULS :BOOLEAN := FALSE )
```

### CODE_INIT_IMPLICITE

**Ancre**

```ada
	--     discriminants (contrainte, ou defauts), puis ses propres valeurs implicites.
	-- L'objet record courant (lecture d'un discriminant dans un defaut) est OBJ_VAR
	-- pendant le parcours ; celui de l'appelant est restaure en sortie.
```

**Bloc à insérer après l'ancre**

```ada
	-- Lot 49, CONTROLES_SEULS (objet d'essai de CONTROLER_COMPATIBILITE, LRM 3.7.2) :
	-- aucune valeur par defaut n'est evaluee ; seuls les composants a contrainte
	-- dependante recoivent leurs discriminants, controles, recursivement ; variante
	-- choisie seule, comme pour un objet.
```

### INIT_UN

**Ancre**

```ada
      COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
      C_TYPE	: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
    begin
```

**Bloc à remplacer**

```ada
      if  EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then						--| lot 31 : objet composant deja pose
```

**Bloc à insérer à la place**

```ada
      if  CONTROLES_SEULS  then									--| lot 49 : contraintes seules
	if  COMPOSANT_A_CONTRAINTE_DEPENDANTE( COMP_ID )  then
	  declare
	    C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & C_OBJ & ", Q" );
	    ADR_COMPOSANT( COMP_STR );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	    INIT_RECORD_A( C_TYPE, C_OBJ, COMP_ID, RACINE_DISPOSITION( REC_BASE ), CONTROLES_SEULS => TRUE );
	  end;
	end if;

      elsif  EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then						--| lot 31 : objet composant deja pose
```

### CODE_INIT_IMPLICITE

**Ancre**

```ada
    if  REC_BASE.TY = DN_CONSTRAINED_RECORD  then						-- base PRIVEE possible (derive d'un prive)
      REC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, REC_BASE ) );
    end if;
```

**Bloc à remplacer**

```ada
    if  REC_BASE.TY /= DN_RECORD  or else  not A_INIT_IMPLICITE( REC_BASE )  then
```

**Bloc à insérer à la place**

```ada
    if  REC_BASE.TY /= DN_RECORD  then
      return;
    end if;
    if  CONTROLES_SEULS  then
      if  not A_CONTRAINTE_DEPENDANTE( REC_BASE )  then
        return;
      end if;
    elsif  not A_INIT_IMPLICITE( REC_BASE )  then
```

### Nouveau, après CODE_INIT_IMPLICITE : CONTROLER_COMPATIBILITE

**Ancre**

```ada
  end	CODE_INIT_IMPLICITE;
	------------------

```

**Bloc à remplacer**

```ada
	------------
end	DECLARATIONS;
	------------
```

**Bloc à insérer à la place**

```ada

			-----------------------
  procedure		CONTROLER_COMPATIBILITE	( T :TREE;  ACCES, COMP_ID, OWNER :TREE := TREE_VOID;
						  ANONYME_SEUL :BOOLEAN := FALSE )
  is			-----------------------
	--| Lot 49 (LRM 3.7.2) : une contrainte de discriminants est compatible si chaque
	--| valeur appartient au sous-type de son discriminant ET si chaque sous-type de
	--| composant qui depend d'un discriminant est compatible, valeurs substituees.  Le
	--| controle se fait a l'ELABORATION de l'indication de sous-type T (record contraint
	--| de base STATIQUE ; les records dynamiques ont l'objet d'essai du lot 34) : objet
	--| d'essai de cadre, discriminants poses depuis la contrainte (valeurs elaborees du
	--| proprietaire, d'ACCES, ou du composant COMP_ID de OWNER), puis CODE_INIT_IMPLICITE
	--| en mode CONTROLES_SEULS (aucune valeur par defaut evaluee ; variante choisie).
	--| Rien n'est emis si aucun composant n'a de contrainte dependante.  ANONYME_SEUL :
	--| sous-type nomme deja controle a sa propre elaboration.
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_TYPE		: TREE		:= FULL_TYPE_VIEW( T );
    C_BASE		: TREE;
    NOM			: TREE;
    EXP_S		: SEQ_TYPE;
    EXP			: TREE;
    DECL_S		: SEQ_TYPE;
    DECL		: TREE;
  begin
    if  C_TYPE.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    C_BASE := BASE_RECORD( C_TYPE );
    if  C_BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  EST_RECORD_DYNAMIQUE( C_BASE )  or else  not A_CONTRAINTE_DEPENDANTE( C_BASE )
    then
      return;
    end if;
    NOM := RACINE_DISPOSITION( C_BASE );							--| taille encore inconnue (composant de
    if  D( CD_IMPL_SIZE, NOM ) = TREE_VOID  or else  DI( CD_IMPL_SIZE, NOM ) <= 0  then		--| type prive non complete) : controle
      return;											--| non fait (c37214a, c37216a)
    end if;
    if  ANONYME_SEUL  then
      NOM := D( XD_SOURCE_NAME, C_TYPE );
      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
    end if;

    declare
      ESSAI		:constant STRING	:= "__ESSAI" & NEW_LABEL;
    begin
      PUT( "VAR " & ESSAI & "__dat, " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".size" );
      PUT_LINE( "VAR " & ESSAI & ", Q" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & ESSAI & "__dat" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ESSAI );

      EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
      DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        declare
	ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	ID	: TREE;
        begin
	while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	  POP( ID_S, ID );
	  POP( EXP_S, EXP );
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & ESSAI );					-- @essai.discriminant
	  PUT( tab & "LI" & tab );
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
	  PUT_LINE( TYPE_INFO_STR( C_BASE ) & "." & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  PUT_LINE( tab & "ADD" );
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then		--| valeur elaboree au type englobant
	    PUT( tab & CODI.OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab
	         & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, ACCES, ID, EXP );			--| valeur elaboree du proprietaire
	  end if;
	  EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
	end loop;
        end;
      end loop;

      CODE_INIT_IMPLICITE( C_TYPE, ESSAI, CONTROLES_SEULS => TRUE );
    end;
  end	CONTROLER_COMPATIBILITE;
	-----------------------

	------------
end	DECLARATIONS;
	------------
```


## `expander-expressions.adb`

### COMP_SIZE_BITS — nouvelle fonction locale TAILLE_BASE

**Ancre**

```ada
    function	COMP_SIZE_BITS	( T : TREE )	return INTEGER
    is		--------------
      E	: TREE	:= CODI.FULL_TYPE_VIEW( T );
```

**Bloc à insérer après l'ancre**

```ada

		-----------
      function	TAILLE_BASE	( C : TREE )	return INTEGER				--| lot 49 : taille statique de la
      is		-----------								--| base d'un record contraint, 0 sinon
        B	: TREE	:= C;
      begin
        while  B.TY = DN_CONSTRAINED_RECORD  loop
	B := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
        end loop;
        if  B.TY /= DN_RECORD  or else  D( CD_IMPL_SIZE, B ) = TREE_VOID  then
	return  0;
        end if;
        return  DI( CD_IMPL_SIZE, B );
      end	TAILLE_BASE;
		-----------
```

### COMP_SIZE_BITS

**Ancre**

```ada
      elsif  E.TY = DN_FLOAT  then
        return CODI.ADDR_SIZE * CODI.STORAGE_UNIT;

```

**Bloc à insérer après l'ancre**

```ada
      elsif  E.TY = DN_CONSTRAINED_RECORD  and then  TAILLE_BASE( E ) > 0  then
			--| Lot 49 : composant record contraint -- la place est celle de
			--| la BASE (disposition additive, toutes variantes ; meme regle que
			--| TYPE_SIZE_BITS de l'elaboration des tableaux, _COMP_SIZ).  La
			--| taille du sous-type contraint a variantes valait 1 octet : pas
			--| d'agregat faux (tableau de CONS (-6), c37213e).
        return  ( ( TAILLE_BASE( E ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;

```

### CODE_RECORD_EQUALITY — OPERAND_DATA_ADDRESS (temporaire d'un agrégat de record dérivé)

**Ancre**

```ada
	ANON		:constant STRING	:= ANONYMOUS_NAME_AT( E );
	LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	REC_TYPE		: TREE		:= FULL_TYPE_VIEW( CONTEXT_TYPE );
```

**Bloc à remplacer**

```ada
	SIZE_BITS		: INTEGER		:= 0;
        begin
	if  REC_TYPE.TY = DN_CONSTRAINED_RECORD  then
	  REC_TYPE := D( SM_BASE_TYPE, REC_TYPE );
	end if;
	if  D( CD_IMPL_SIZE, REC_TYPE ) /= TREE_VOID  then
	  SIZE_BITS := DI( CD_IMPL_SIZE, REC_TYPE );
	end if;
	if  SIZE_BITS <= 0  then
	  TROU( "CODE_RECORD_EQUALITY operande agregat : taille non statique", REC_TYPE );
	end if;
```

**Bloc à insérer à la place**

```ada
	SIZE_REC		: TREE;
	SIZE_BITS		: INTEGER		:= 0;
        begin
	if  REC_TYPE.TY = DN_CONSTRAINED_RECORD  then
	  REC_TYPE := D( SM_BASE_TYPE, REC_TYPE );
	end if;
	SIZE_REC := REC_TYPE;
	loop
	  if  D( CD_IMPL_SIZE, SIZE_REC ) /= TREE_VOID  then
	    SIZE_BITS := DI( CD_IMPL_SIZE, SIZE_REC );
	  end if;
	  exit when  SIZE_BITS > 0  or else  SIZE_REC.TY /= DN_RECORD
		or else  D( SM_DERIVED, SIZE_REC ) = TREE_VOID;
			--| lot 49 : TYPE N IS NEW R (C) -- le record derive n'a pas de disposition
			--| propre (LRM 3.4 : representation du parent, cf. RACINE_DERIVEE) ;
			--| la taille statique est celle de l'ancetre qui la porte.
	  SIZE_REC := FULL_TYPE_VIEW( D( SM_DERIVED, SIZE_REC ) );
	  if  SIZE_REC.TY = DN_CONSTRAINED_RECORD  then
	    SIZE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SIZE_REC ) );
	  end if;
	end loop;
	if  SIZE_BITS <= 0  then
	  TROU( "CODE_RECORD_EQUALITY operande agregat : taille non statique", REC_TYPE );
	end if;
```


## `expander.adb`

### Spécification de DECLARATIONS

**Ancre**

```ada
												--| dynamiques poses en place (objet + OFS)
    function  A_COMPOSANTS_RECORDS	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 31 : record a composant record dynamique
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
```

**Bloc à remplacer**

```ada
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
```

**Bloc à insérer à la place**

```ada
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING;
				  CONTROLES_SEULS :BOOLEAN := FALSE );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses) ;
												--| lot 49 : CONTROLES_SEULS, contraintes seules (LRM 3.7.2)
    procedure CONTROLER_COMPATIBILITE	( T :TREE;  ACCES, COMP_ID, OWNER :TREE := TREE_VOID;
				  ANONYME_SEUL :BOOLEAN := FALSE );				--| lot 49 : compatibilite d'une contrainte de record
												--| STATIQUE a l'elaboration (objet d'essai, LRM 3.7.2)
```

