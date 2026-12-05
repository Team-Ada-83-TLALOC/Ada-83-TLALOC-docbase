# Lot 94 : ordre d'élaboration, homographes, dérivés de formels, contrôle de variante

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_INTEGER_DECL

**Ancre**

```ada
  is			-----------------

    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    INTEGER_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    INT_RANGE		: TREE		:= D( SM_RANGE, INTEGER_SPEC );
```

**Bloc à remplacer**

```ada
    EXP_FST		: TREE		:= D( AS_EXP1, INT_RANGE );
    EXP_LST		: TREE		:= D( AS_EXP2, INT_RANGE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( INTEGER_SPEC );

  begin
```

**Bloc à insérer à la place**

```ada
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR		: CHARACTER;

		-----------
    function	PARENT_DU_DERIVE	return TREE
    is		-----------
      NOM	: TREE;
    begin
      if  D( AS_TYPE_DEF, TYPE_DECL ).TY /= DN_DERIVED_DEF  then
        return  TREE_VOID;
      end if;
      NOM := D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
      if  NOM.TY = DN_SUBTYPE_INDICATION  then
        NOM := D( AS_NAME, NOM );
      end if;
      if  NOM.TY = DN_SELECTED  then
        NOM := D( AS_DESIGNATOR, NOM );
      end if;
      return  D( SM_DEFN, NOM );
    end	PARENT_DU_DERIVE;
	----------------

		-----------
    procedure	BORNE	( IS_LAST :BOOLEAN )
    is		-----------
	--| Lot 94 (LRM 3.4, 12.3, cc1227a) : TYPE D IS NEW FORM, FORM formel generique
	--| (RANGE <>) : la copie de l'instance n'a pas d'intervalle -- celui du sous-type
	--| parent FORM, lu dans son patron (SUBTYPE FORM IS <actuel> de l'instance).
      PARENT	: TREE;
      SPEC	: TREE;
      NIV	: INTEGER;
    begin
      if  INT_RANGE /= TREE_VOID  and then  INT_RANGE.TY = DN_RANGE  then
        if  IS_LAST  then
	EXPRESSIONS.CODE_EXP( D( AS_EXP2, INT_RANGE ) );
        else
	EXPRESSIONS.CODE_EXP( D( AS_EXP1, INT_RANGE ) );
        end if;
        return;
      end if;
      PARENT := PARENT_DU_DERIVE;
      if  PARENT = TREE_VOID  then
        CODI.TROU( "CODE_INTEGER_DECL type entier sans intervalle", TYPE_DECL );
        return;
      end if;
      SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT ) );
      NIV := DI( CD_LEVEL, SPEC );
      if  D( XD_SOURCE_NAME, SPEC ) /= PARENT  and then  NIVEAU_SOUS_TYPE( PARENT ) >= 0  then
        NIV := NIVEAU_SOUS_TYPE( PARENT );
      end if;
      PUT( tab & OPER_LOAD_STR( SPEC ) & tab & IMAGE( NIV ) & ", " );
      if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, PARENT ).TY = DN_PACKAGE_ID
        or else  CODI.DANS_PAQUETAGE
      then
        REGIONS_PATH( PARENT );
      end if;
      PUT( '_' & PRINT_NAME( D( LX_SYMREP, PARENT ) ) & '.' );
      if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;
    end	BORNE;
	-----

  begin
    if  ( INT_RANGE = TREE_VOID  or else  INT_RANGE.TY /= DN_RANGE )				--| lot 94 : derive d'un formel, copie
      and then  PARENT_DU_DERIVE /= TREE_VOID						--| d'instance -- representation de
    then										--| l'actuel (LRM 3.4, 12.3)
      declare
        P_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT_DU_DERIVE ) );
        P_BASE	: TREE	:= D( SM_BASE_TYPE, P_SPEC );
      begin
        if  P_BASE /= TREE_VOID  and then  D( CD_IMPL_SIZE, P_BASE ) /= TREE_VOID  then
	DI( CD_IMPL_SIZE, D( SM_BASE_TYPE, INTEGER_SPEC ), DI( CD_IMPL_SIZE, P_BASE ) );
	DI( CD_IMPL_SIZE, INTEGER_SPEC, DI( CD_IMPL_SIZE, P_BASE ) );
        end if;
      end;
    end if;
    SIZE_CHAR := OPER_SIZ_CHAR( INTEGER_SPEC );
```

### CODE_INTEGER_DECL

**Ancre**

```ada
    PUT_LINE( "VAR FST, " & SIZE_CHAR );
    PUT_LINE( "VAR LST, " & SIZE_CHAR );

    PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, INTEGER_SPEC ) ) );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron

```

**Bloc à remplacer**

```ada
    EXPRESSIONS.CODE_EXP( EXP_FST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

    EXPRESSIONS.CODE_EXP( EXP_LST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "end namespace" );

```

**Bloc à insérer à la place**

```ada
    BORNE( IS_LAST => FALSE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

    BORNE( IS_LAST => TRUE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "end namespace" );

    if  ( INT_RANGE = TREE_VOID  or else  INT_RANGE.TY /= DN_RANGE )				--| lot 94 : les lecteurs de SM_RANGE
      and then  PARENT_DU_DERIVE /= TREE_VOID						--| (bornes statiques, sinon patron) :
    then										--| intervalle de l'actuel
      declare
        P_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT_DU_DERIVE ) );
        BASE	: TREE	:= D( SM_BASE_TYPE, INTEGER_SPEC );
      begin
        D( SM_RANGE, INTEGER_SPEC, D( SM_RANGE, P_SPEC ) );
        if  BASE /= TREE_VOID  and then  BASE /= INTEGER_SPEC
	and then  ( D( SM_RANGE, BASE ) = TREE_VOID  or else  D( SM_RANGE, BASE ).TY /= DN_RANGE )
	and then  D( SM_BASE_TYPE, P_SPEC ) /= TREE_VOID
        then
	D( SM_RANGE, BASE, D( SM_RANGE, D( SM_BASE_TYPE, P_SPEC ) ) );
        end if;
      end;
    end if;

```

### CODE_RECORD_DECL — INSERE_LES_CHAMPS (UNE et DISCRS déplacées ici)

**Ancre**

```ada
    end	INSERE_LES_DISCRIMINANTS;
	------------------------

			-----------------
			INSERE_LES_CHAMPS:
    declare
```

**Bloc à insérer après l'ancre**

```ada
		---
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	  K	: NATURAL		:= 0;
	begin
	  if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	    return;
	  end if;
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	  while  not IS_EMPTY( IDX_S )  loop							--| lot 55 : chaque dimension
	    POP( IDX_S, IDX );
	    K := K + 1;
	    if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	      PUT_LINE( "VAR " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) & ", D" );
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
	      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
	    end if;
	  end loop;
	end	UNE;
		---

		------
	procedure	DISCRS	( COMP_ID :TREE )						--| composant record : expressions de
	is		------							--| contrainte sans discriminant
	  C	: TREE;
	  EXPS	: SEQ_TYPE;
	  DS	: SEQ_TYPE;
	  DD	: TREE;
	  IDS	: SEQ_TYPE;
	  DI_ID	: TREE;
	  EXP	: TREE;
	begin
	  if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	    return;
	  end if;
	  C := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	  if  C.TY /= DN_CONSTRAINED_RECORD  then
	    return;
	  end if;
	  EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  DS := LIST( D( SM_DISCRIMINANT_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) ) ) );
	  while  not IS_EMPTY( DS )  loop
	    POP( DS, DD );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DD ) );
	    while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( EXPS )  loop
	      POP( IDS, DI_ID );
	      POP( EXPS, EXP );
	      if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		declare
		  NOM	:constant STRING	:= "__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
						   & PRINT_NAME( D( LX_SYMREP, DI_ID ) );
		begin
		  PUT_LINE( "VAR " & NOM & ", Q" );
		  EXPRESSIONS.CODE_EXP( EXP );						--| controle a la creation de l'objet
		  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DI_ID ) ) & tab & LVL_STR & ", " & NOM );
		end;
	      end if;
	    end loop;
	  end loop;
	end	DISCRS;
		------
```

### CODE_RECORD_DECL — INSERE_LES_CHAMPS (appel par composant)

**Ancre**

```ada
		IS_STATIC := FALSE;
	        end if;


	      end		PROCESS_INSERT_ONE_COMPONENT;
			----------------------------
```

**Bloc à insérer après l'ancre**

```ada
	      if  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then					--| lot 94 : contraintes sans discriminant
	        UNE( COMP_ID, FALSE );							--| evaluees UNE fois, dans l'ordre des
	        UNE( COMP_ID, TRUE );							--| composants (LRM 3.7, c37010a) ; derive :
	        DISCRS( COMP_ID );							--| celles du parent
	      end if;
```

### CODE_RECORD_DECL — TRAITER_LES_CHAMPS (ELABORER_BORNES retirée)

**Ancre**

```ada
    end		TRAITER_LES_DISCRIMINANTS;
		-------------------------

			------------------
			TRAITER_LES_CHAMPS:
    declare
```

**Bloc à remplacer**

```ada
		---------------
      procedure	ELABORER_BORNES	( CL : TREE )
      is		---------------
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID	: TREE;
	VP	: TREE;
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;

		---
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	  K	: NATURAL		:= 0;
	begin
	  if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	    return;
	  end if;
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	  while  not IS_EMPTY( IDX_S )  loop							--| lot 55 : chaque dimension
	    POP( IDX_S, IDX );
	    K := K + 1;
	    if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	      PUT_LINE( "VAR " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) & ", D" );
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
	      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
	    end if;
	  end loop;
	end	UNE;
		---

		------
	procedure	DISCRS	( COMP_ID :TREE )						--| composant record : expressions de
	is		------							--| contrainte sans discriminant
	  C	: TREE;
	  EXPS	: SEQ_TYPE;
	  DS	: SEQ_TYPE;
	  DD	: TREE;
	  IDS	: SEQ_TYPE;
	  DI_ID	: TREE;
	  EXP	: TREE;
	begin
	  if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	    return;
	  end if;
	  C := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	  if  C.TY /= DN_CONSTRAINED_RECORD  then
	    return;
	  end if;
	  EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  DS := LIST( D( SM_DISCRIMINANT_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) ) ) );
	  while  not IS_EMPTY( DS )  loop
	    POP( DS, DD );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DD ) );
	    while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( EXPS )  loop
	      POP( IDS, DI_ID );
	      POP( EXPS, EXP );
	      if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		declare
		  NOM	:constant STRING	:= "__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
						   & PRINT_NAME( D( LX_SYMREP, DI_ID ) );
		begin
		  PUT_LINE( "VAR " & NOM & ", Q" );
		  EXPRESSIONS.CODE_EXP( EXP );						--| controle a la creation de l'objet
		  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DI_ID ) ) & tab & LVL_STR & ", " & NOM );
		end;
	      end if;
	    end loop;
	  end loop;
	end	DISCRS;
		------
      begin
	if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	  return;
	end if;
	DECL_S := LIST( D( AS_DECL_S, CL ) );
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  if  DECL.TY /= DN_NULL_COMP_DECL  then
	    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
	      UNE( ID, FALSE );
	      UNE( ID, TRUE );
	      DISCRS( ID );
	    end loop;
	  end if;
	end loop;
	VP := D( AS_VARIANT_PART, CL );
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      ELABORER_BORNES( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
      end	ELABORER_BORNES;
		---------------
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_RECORD_DECL — fin de TRAITER_LES_CHAMPS (appel retiré)

**Ancre**

```ada
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron
        if  not EST_DYNAMIQUE  then									--| pas de taille statique d'OBJET : un
	DI( CD_IMPL_SIZE, TYPE_SPEC, STATIC_SIZE );							--| lecteur non adapte leve bruyamment
        end if;
      end if;

```

**Bloc à remplacer**

```ada
      if  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then						--| lot 34 : bornes sans discriminant
	ELABORER_BORNES( D( SM_COMP_LIST, TYPE_SPEC ) );						--| evaluees UNE fois, ici (derive :
      end if;											--| celles du parent)
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR — record dynamique, valeur quelconque

**Ancre**

```ada
	    PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );
	    PUT_LINE( tab & "DROP" );
	  end if;
	else
	  declare
```

**Bloc à remplacer**

```ada
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );					-- @data source (regle n 112)
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| lot 86 (LRM 3.2.1, 3.7.2)
```

**Bloc à insérer à la place**

```ada
	    PRE		:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 94 : contrainte d'abord (c32001e)
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );					-- @data source (regle n 112)
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );	--| lot 86 (LRM 3.2.1, 3.7.2)
```

### COMPILE_RECORD_VAR — record dynamique, contrôle

**Ancre**

```ada
	  PUT_LINE( tab & "DROP" );
	end if;
	end;


        elsif  INIT_EXP /= TREE_VOID  then
```

**Bloc à insérer après l'ancre**

```ada
	declare
	  PRE	:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 94 : contrainte d'abord (c32001e)
	begin
```

### COMPILE_RECORD_VAR — record statique, valeur quelconque

**Ancre**

```ada
			--| nue : le La lisait un data comme un data_ptr, la VALEUR 32 bits
			--| du TREE devenait l adresse source du BLKMOV (T_TAIL =
			--| [DN_ROOT,P0,L0], puis CONSTRAINT_ERROR au check de gamme
			--| CUR_VP := T.PG dans DABS). Regle unique n 112 :
			--| CODE_COMPOSITE_DATA_ADDRESS discrimine le La par producteur.
	EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );	     -- @SRC = @data source
```

**Bloc à remplacer**

```ada
	EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| lot 86 (LRM 3.2.1, 3.7.2) : objet contraint

	PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer à la place**

```ada
	EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );		--| lot 86 (LRM 3.2.1, 3.7.2) : objet contraint

	PUT_LINE( tab & "BLKMOV" );
	end;
```

### CODE_VC_NAME — ELABORER_ACCES_ANONYME, ELABORER_COMPOSANT_ANONYME (nouvelles)

**Ancre**

```ada
        end;

      end ELABORER_SOUS_TYPE_ANONYME;
	--------------------------


```

**Bloc à remplacer**

```ada
    begin
      TYPE_SPEC := CODI.FULL_TYPE_VIEW( TYPE_SPEC );

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;
      if  D( SM_OBJ_TYPE, VC_NAME ).TY = DN_CONSTRAINED_ACCESS					--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, VC_NAME ), ANONYME_SEUL => TRUE );		--| lot 88 : type BRUT (FULL_TYPE_VIEW
```

**Bloc à insérer à la place**

```ada
		-----------------------
      procedure	ELABORER_ACCES_ANONYME	( TABLEAU_FAIT :out BOOLEAN )
      is		-----------------------
	-- Lot 94 (LRM 3.2, 3.8, c32001d) : X : ACC (E) := ... ; la contrainte du designe
	-- est evaluee une fois, a l'elaboration de X, et rangee dans _X__sta (__D_<discr>) ;
	-- les controles (compatibilite, valeur initiale) la relisent.  A, B : ACC (E) :
	-- noeud partage, une evaluation par objet ; la note designe le dernier objet.
	-- Designe tableau, ACC (L .. R) a bornes non statiques : bornes rangees dans
	-- _X__sta (FST_k, LST_k), controlees ici (TABLEAU_FAIT : plus de
	-- CONTROLER_COMPATIBILITE), relues par CODE_ACCESS_CONSTRAINT_CHECK (c32107a G).
        T	: TREE		:= D( SM_OBJ_TYPE, VC_NAME );
        DES	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

		------
        procedure	BORNES_TABLEAU
        is		------
	  IDX_S	: SEQ_TYPE;
	  BASE_S	: SEQ_TYPE;
	  IDX	: TREE;
	  BI	: TREE;
	  RNG	: TREE;
	  K	: NATURAL	:= 0;
	  DYN	: BOOLEAN	:= FALSE;
        begin
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    RNG := D( SM_RANGE, CODI.FULL_TYPE_VIEW( IDX ) );
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
	      return;
	    end if;
	    if  CODI.VALEUR_OU_VIDE( D( AS_EXP1, RNG ) ) = TREE_VOID
	      or else  CODI.VALEUR_OU_VIDE( D( AS_EXP2, RNG ) ) = TREE_VOID
	    then
	      DYN := TRUE;
	    end if;
	  end loop;
	  if  not DYN  then
	    return;
	  end if;
	  PUT_LINE( NOM & " = '" & NOM & "'" );
	  PUT_LINE( "namespace " & NOM );
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    K := K + 1;
	    RNG := D( SM_RANGE, CODI.FULL_TYPE_VIEW( IDX ) );
	    PUT_LINE( "VAR FST_" & IMAGE( K ) & ", Q" );
	    PUT_LINE( "VAR LST_" & IMAGE( K ) & ", Q" );
	    EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
	    PUT_LINE( tab & "SQ" & tab & LVL_S & ", FST_" & IMAGE( K ) );
	    EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
	    PUT_LINE( tab & "SQ" & tab & LVL_S & ", LST_" & IMAGE( K ) );
	  end loop;
	  PUT_LINE( "end namespace" );
	  IDX_S  := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );					--| LRM 3.6.1 : intervalle non nul
	  BASE_S := LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, DES ) ) ) );	--| dans le sous-type d'indice
	  K := 0;
	  while  not IS_EMPTY( IDX_S )  and then  not IS_EMPTY( BASE_S )  loop
	    POP( IDX_S, IDX );
	    POP( BASE_S, BI );
	    K := K + 1;
	    BI := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BI ) );
	    if  DI( CD_IMPL_SIZE, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BI ) ) ) <= 32  then
	      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( BI, BI, "LQ", LVL_S & ", " & NOM & ".FST_" & IMAGE( K ),
					       LVL_S & ", " & NOM & ".LST_" & IMAGE( K ) );
	    end if;
	  end loop;
	  DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	  NOTER_SOUS_TYPE_ANONYME( T, VC_NAME );
	  TABLEAU_FAIT := TRUE;
        end	BORNES_TABLEAU;
		--------------

      begin
        TABLEAU_FAIT := FALSE;
        if  not CODI.CHECKS_ENABLED  then
	return;
        end if;
        DES := CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) );
        if  DES.TY = DN_CONSTRAINED_ARRAY  then
	BORNES_TABLEAU;
	return;
        end if;
        if  DES.TY /= DN_CONSTRAINED_RECORD  then
	return;
        end if;
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );
        PUT_LINE( "end namespace" );
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        NOTER_SOUS_TYPE_ANONYME( T, VC_NAME );
      end	ELABORER_ACCES_ANONYME;
	----------------------


		---------------------------
      procedure	ELABORER_COMPOSANT_ANONYME
      is		---------------------------
	-- Lot 94 (LRM 3.6.1, 3.2, c32107a C) : X : ARRAY (...) OF T RANGE L .. R ; le
	-- sous-type composant anonyme d'un tableau anonyme est elabore avec X, ses bornes
	-- rangees dans _X__sta (FST, LST), ou CODE_RANGE_CHECK les lit (meme modele
	-- que X : T RANGE L .. R, lot 66).  Ordre libre avec la contrainte d'indice.
        TD	: TREE;
        IND	: TREE;
        COMP	: TREE;
        RNG	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        C	: CHARACTER;
      begin
        if  not CODI.CHECKS_ENABLED  or else  OBJECT_DECL = TREE_VOID  then
	return;
        end if;
        TD := D( AS_TYPE_DEF, OBJECT_DECL );
        if  TD = TREE_VOID  or else  TD.TY /= DN_CONSTRAINED_ARRAY_DEF  then
	return;
        end if;
        IND := D( AS_SUBTYPE_INDICATION, TD );
        if  IND = TREE_VOID  or else  IND.TY /= DN_SUBTYPE_INDICATION
	or else  D( AS_CONSTRAINT, IND ) = TREE_VOID
	or else  ( D( AS_CONSTRAINT, IND ).TY /= DN_RANGE  and then  D( AS_CONSTRAINT, IND ).TY /= DN_RANGE_ATTRIBUTE )
        then
	return;
        end if;
        COMP := D( SM_COMP_TYPE, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) );
        if  COMP = TREE_VOID  or else  ( COMP.TY /= DN_INTEGER  and then  COMP.TY /= DN_ENUMERATION
				  and then  COMP.TY /= DN_FLOAT  and then  COMP.TY /= DN_FIXED )
        then
	return;
        end if;
        RNG := D( SM_RANGE, COMP );
        if  RNG = TREE_VOID  or else  ( RNG.TY /= DN_RANGE  and then  RNG.TY /= DN_RANGE_ATTRIBUTE )
	or else  D( SM_BASE_TYPE, COMP ) = COMP
        then
	return;
        end if;
        C := OPER_SIZ_CHAR( COMP );
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        PUT_LINE( "VAR FST, " & C );
        PUT_LINE( "VAR LST, " & C );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & 'S' & C & tab & LVL_S & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
        PUT_LINE( tab & 'S' & C & tab & LVL_S & ", LST" );
        PUT_LINE( "end namespace" );
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        DI( CD_LEVEL, COMP, INTEGER( CODI.CUR_LEVEL ) );
        NOTER_SOUS_TYPE_ANONYME( COMP, VC_NAME );
        declare										--| compatibilite avec la marque
	  MARQUE	: TREE	:= D( AS_NAME, IND );						--| (LRM 3.3.2)
        begin
	  if  MARQUE.TY = DN_SELECTED  then
	    MARQUE := D( AS_DESIGNATOR, MARQUE );
	  end if;
	  if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	    and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	  then
	    TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE( COMP,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	  end if;
        end;
      end	ELABORER_COMPOSANT_ANONYME;
	--------------------------


    begin
      TYPE_SPEC := CODI.FULL_TYPE_VIEW( TYPE_SPEC );

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;
      ELABORER_COMPOSANT_ANONYME;								--| lot 94
      if  D( SM_OBJ_TYPE, VC_NAME ).TY = DN_CONSTRAINED_ACCESS					--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        declare
	  FAIT	: BOOLEAN;
        begin
	  ELABORER_ACCES_ANONYME( FAIT );							--| lot 94
	  if  not FAIT  then
	    CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, VC_NAME ), ANONYME_SEUL => TRUE );	--| lot 88 : type BRUT (FULL_TYPE_VIEW
	  end if;
        end;
```

### CODE_INSTANCE_COPIEE

**Ancre**

```ada
    DB( CD_COMPILED, SOURCE_NAME, TRUE );

    CODE_CONTROLES_D_INSTANCIATION( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ), SOURCE_NAME );
    PUT( "namespace " & INSTANCE & "__A" );								--| cf. CODI.EST_DECLARATION_D_INSTANCE
    if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee : formels et actuels" ); end if;
    NEW_LINE;
```

**Bloc à remplacer**

```ada
    CODE_DECLARATIONS_D_INSTANCE( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
```

**Bloc à insérer à la place**

```ada
    CODI.OUVRIR_PAQUETAGE;									--| lot 94 : formels homographes
    CODE_DECLARATIONS_D_INSTANCE( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
    CODI.FERMER_PAQUETAGE;
```

### CODE_PACKAGE_DECL — ouverture du namespace

**Ancre**

```ada
    if  INSTANCE_COPIEE  then
      CODE_CONTROLES_D_INSTANCIATION( UNIT_KIND, PACK_ID );
    end if;
    if  CAS_NORMAL  then
      PUT_LINE( PACK_NAME & " = '" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
```

**Bloc à insérer après l'ancre**

```ada
      CODI.OUVRIR_PAQUETAGE;									--| lot 94
```

### CODE_PACKAGE_DECL — fermeture du namespace

**Ancre**

```ada
        PUT_LINE( "; EXC_LBL" & tab & EXC_LBL );
      end;
    end if;

    if  CAS_NORMAL  then
      PUT_LINE( "end namespace" );
```

**Bloc à insérer après l'ancre**

```ada
      CODI.FERMER_PAQUETAGE;
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_ARRAY_AGGREGATE_OPERAND — CHOIX_DE_L_INTERVALLE (nouvelle)

**Ancre**

```ada
	      end;
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	    end	OPERANDE_MULTIDIM;
		-----------------

```

**Bloc à insérer après l'ancre**

```ada
		-----------------
	    function	CHOIX_DE_L_INTERVALLE	return TREE
	    is		-----------------
	    -- Lot 94 (LRM 4.3.2, c32001e) : une dimension, choix intervalle unique dont
	    -- l'intervalle EST celui de l'agregat (RNG) -- deja evalue pour le bloc info ;
	    -- le remplissage le relit (contexte CHOIX) au lieu de le reevaluer.
	      SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH	: TREE;
	    begin
	      if  RNG = TREE_VOID  or else  NB_CHOIX /= 1  or else  NB_POSITIONNELS /= 0  or else  BORNES_DU_CONTEXTE  then
	        return  TREE_VOID;
	      end if;
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY = DN_CHOICE_RANGE  and then  D( AS_DISCRETE_RANGE, CH ) = RNG  then
		    return  CH;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  TREE_VOID;
	    end	CHOIX_DE_L_INTERVALLE;
		---------------------

```

### CODE_ARRAY_AGGREGATE_OPERAND — COUNT

**Ancre**

```ada
	      -- LST_1, en gardant une copie pour COUNT
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );

	      -- COUNT = LST - FST + 1
```

**Bloc à remplacer**

```ada
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
```

**Bloc à insérer à la place**

```ada
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );			--| lot 94 : FST evalue une fois
```

### CODE_ARRAY_AGGREGATE_OPERAND — remplissage avec contexte

**Ancre**

```ada
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_pas" );
	      CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGG, CTX_TYPE, ANON & "_disp",
				      ANON & "_info._FST_1", ANON & "_info._LST_1", ANON & "_pas" );
```

**Bloc à insérer après l'ancre**

```ada
	    elsif  CHOIX_DE_L_INTERVALLE /= TREE_VOID  then					--| lot 94 : bornes relues dans le
	      declare										--| bloc info (une seule evaluation)
	        INFO	:constant STRING		:= ANON & "_info";
	        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	      begin
	        C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
	        C.INFO_LEN := INFO'LENGTH;
	        C.CHOIX( 1 ) := CHOIX_DE_L_INTERVALLE;
	        PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	        CODE_AGGREGATE_CTX( AGG, AGG_TYPE, TREE_VOID, C );
	      end;
```


## `expander-expressions-attributs.adb`

### CODE_FOLDED_ATTRIBUTE

**Ancre**

```ada
	-- le prefixe designe l'actuel, que sem n'a pas replie dans la copie.
	declare
	  DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
	  SPEC	: TREE	:= TREE_VOID;
	begin
	  if  DEFN.TY = DN_TYPE_ID  or else  DEFN.TY = DN_SUBTYPE_ID  then
```

**Bloc à remplacer**

```ada
	    SPEC := D( SM_TYPE_SPEC, DEFN );
```

**Bloc à insérer à la place**

```ada
	    SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DEFN ) );				--| lot 94 : incomplet (c38102e)
```

### CODE_FLOAT_MODEL

**Ancre**

```ada
      --|   LARGE = 2**EMAX * (1 - 2**(-B)) = 2**(4B) - 2**(3B) ;
      --|   SAFE_EMAX (base), SAFE_SMALL = 2**(-SAFE_EMAX-1), SAFE_LARGE = 2**SAFE_EMAX - 2**(SAFE_EMAX - B de la base).
      --| QUOI : 'D' DIGITS, 'M' MANTISSA, 'E' EMAX, 'P' EPSILON, 'S' SMALL, 'L' LARGE,
      --|        'e' SAFE_EMAX, 's' SAFE_SMALL, 'l' SAFE_LARGE.
      --| Valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2, convertis
      --| exactement par FLOAT_IO.GET (lot 7).  Lot 70 : plus de formel DIGITS <> (corps partage), une
```

**Bloc à remplacer**

```ada
      --| instance copiee voit l'actuel.
      T		: TREE		:= PREFIX_TYPE_SPEC;
```

**Bloc à insérer à la place**

```ada
      --| instance copiee voit l'actuel.  Lot 94 : vue complete (T incomplet puis derive, c38102e).
      T		: TREE		:= FULL_TYPE_VIEW( PREFIX_TYPE_SPEC );
```

### CODE_SMALL

**Ancre**

```ada
    procedure	CODE_SMALL
    is		----------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PREFIX_DEFN ) );	--| lot 81 : T'SMALL, T d'abord
												--| incomplet ou prive (c38102e)
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  TYPE_SPEC.TY = DN_FLOAT  then								--| lot 94 : flottant non plie (derive
        CODE_FLOAT_MODEL( 'S' );								--| d'un formel, c38102e) : 2**(-EMAX-1)
        return;
      end if;
```


## `expander-expressions-controles.adb`

### PROPRIETAIRE

**Ancre**

```ada
    is			-----------
	-- Entite dont l'espace de nom porte les valeurs elaborees de C : le
	-- sous-type (ou type derive) NOMME qui le designe ; sinon, le type ou
	-- sous-type d'acces ACCES dont C est le designe anonyme ; sinon VIDE.
      N		: TREE	:= D( XD_SOURCE_NAME, C );
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  ACCES /= TREE_VOID  and then  OBJET_DU_SOUS_TYPE_ANONYME( ACCES ) /= TREE_VOID  then	--| lot 94 : X : ACC (E), valeurs
        return  OBJET_DU_SOUS_TYPE_ANONYME( ACCES );						--| dans _X__sta (c32001d)
      end if;
```

### CODE_VALEUR_DISCRIMINANT

**Ancre**

```ada
    PROPRIO := PROPRIETAIRE( C, ACCES );
    if  not TROUVE  or else  E /= EXP  or else  PROPRIO = TREE_VOID  then
      CODE_EXP( EXP );
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  PROPRIO.TY = DN_VARIABLE_ID  or else  PROPRIO.TY = DN_CONSTANT_ID  then			--| lot 94 : objet a acces contraint
      PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab
	   & IMAGE( DI( CD_LEVEL, PROPRIO ) ) & ", " );
      if  DI( CD_LEVEL, PROPRIO ) /= INTEGER( CODI.CUR_LEVEL )
        or else  D( XD_REGION, PROPRIO ).TY = DN_PACKAGE_ID  or else  CODI.DANS_PAQUETAGE
      then
        REGIONS_PATH( PROPRIO );
      end if;
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, PROPRIO ) ) & "__sta.__D_" & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      return;
    end if;
```

### CODE_ACCESS_CONSTRAINT_CHECK — CONTRAINTE (nouvelle)

**Ancre**

```ada
        begin
	PUT( tab & "LID" & tab & LVL & ", " & INF & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
        end	BORNE;

```

**Bloc à insérer après l'ancre**

```ada
        procedure	CONTRAINTE	( IDX :TREE;  K :NATURAL;  IS_LAST :BOOLEAN )
        is										--| lot 94 : X : ACC (L .. R), bornes
	  OBJ	: TREE	:= OBJET_DU_SOUS_TYPE_ANONYME( TYPE_SPEC );			--| rangees a l'elaboration de X
        begin										--| (_X__sta, c32107a G)
	  if  OBJ = TREE_VOID  then
	    CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
	    return;
	  end if;
	  PUT( tab & "LQ" & tab & IMAGE( DI( CD_LEVEL, OBJ ) ) & ", " );
	  if  DI( CD_LEVEL, OBJ ) /= INTEGER( CODI.CUR_LEVEL )
	    or else  D( XD_REGION, OBJ ).TY = DN_PACKAGE_ID  or else  CODI.DANS_PAQUETAGE
	  then
	    REGIONS_PATH( OBJ );
	  end if;
	  PUT( '_' & PRINT_NAME( D( LX_SYMREP, OBJ ) ) & "__sta." );
	  if  IS_LAST  then  PUT( "LST_" );  else  PUT( "FST_" );  end if;
	  PUT_LINE( IMAGE( K ) );
        end	CONTRAINTE;

```

### CODE_ACCESS_CONSTRAINT_CHECK — appels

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
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
```

**Bloc à insérer à la place**

```ada
	CONTRAINTE( IDX, K, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CONTRAINTE( IDX, K, IS_LAST => TRUE );
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION

**Ancre**

```ada
      if  TARGET_TYPE.TY in CLASS_TYPE_SPEC  then
        case  TARGET_TYPE.TY  is
        when DN_INTEGER | DN_ENUMERATION =>
				--------------
				INTEGER_TARGET:
	begin
```

**Bloc à remplacer**

```ada
	  if  SRC_TYPE.TY = DN_FLOAT  then								-- Verifier si la source est flottante (conversion float -> entier)
```

**Bloc à insérer à la place**

```ada
	  if  SRC_TYPE.TY = DN_FLOAT  or else  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then			-- Verifier si la source est flottante (conversion float -> entier) ;
												--| lot 94 : litteral reel non plie (copie d'instance, cc1227a)
```


## `expander-expressions.adb`

### CONTROLE_ACCES_NUL — suivie de VARIANTE_A_CONTROLER, CONTROLE_VARIANTE (nouvelles)

**Ancre**

```ada
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end if;
  end	CONTROLE_ACCES_NUL;
	-----------------

```

**Bloc à insérer après l'ancre**

```ada

			-------------------
  function		VARIANTE_A_CONTROLER	( COMP_ID :TREE;  EMETTRE :BOOLEAN )	return BOOLEAN
  is			-------------------
	--| Lot 94 (LRM 4.1.3, 3.7.1, c41304b) : R.C, C composant d'une partie variante -- C
	--| doit exister dans R : chaque variante qui l'englobe est active (discriminant
	--| parmi ses choix), sinon CONSTRAINT_ERROR.  @donnees de R au sommet, il y reste.
	--| Choix non statiques (impossible, LRM 3.7.3) ou record represente : rien.
    MAX_NIV	: constant	:= 8;
    VP_T	: array( 1 .. MAX_NIV ) of TREE;
    VAR_T	: array( 1 .. MAX_NIV ) of TREE;
    N		: NATURAL	:= 0;
    BASE	: TREE;
    REGION	: TREE;

		-------
    function	CHERCHER	( CL :TREE )	return BOOLEAN			--| chemin des variantes jusqu'a COMP_ID
    is		-------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      VP	: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return  FALSE;
      end if;
      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  ID = COMP_ID  then
	      return  TRUE;
	    end if;
	  end loop;
        end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  or else  N >= MAX_NIV  then
        return  FALSE;
      end if;
      VAR_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( VAR_S )  loop
        POP( VAR_S, VAR_E );
        if  VAR_E.TY = DN_VARIANT  then
	  N := N + 1;
	  VP_T( N ) := VP;
	  VAR_T( N ) := VAR_E;
	  if  CHERCHER( D( AS_COMP_LIST, VAR_E ) )  then
	    return  TRUE;
	  end if;
	  N := N - 1;
        end if;
      end loop;
      return  FALSE;
    end	CHERCHER;
	--------

		-------
    function	STATIQUE	( VP :TREE )	return BOOLEAN			--| tous les choix lisibles
    is		-------
      VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
      VAR_E	: TREE;
      CS	: SEQ_TYPE;
      CH	: TREE;
      LO, HI	: INTEGER;
      OK	: BOOLEAN;
    begin
      while  not IS_EMPTY( VAR_S )  loop
        POP( VAR_S, VAR_E );
        if  VAR_E.TY = DN_VARIANT  then
	  CS := LIST( D( AS_CHOICE_S, VAR_E ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, CH );
	    if  CH.TY /= DN_CHOICE_OTHERS  then
	      BORNES_CHOIX( CH, LO, HI, OK );
	      if  not OK  then
	        return  FALSE;
	      end if;
	    end if;
	  end loop;
        end if;
      end loop;
      return  TRUE;
    end	STATIQUE;
	--------

  begin
    if  not CODI.CHECKS_ENABLED  or else  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    REGION := D( XD_REGION, COMP_ID );
    if  REGION = TREE_VOID  or else  REGION.TY not in CLASS_TYPE_NAME  then
      return  FALSE;
    end if;
    BASE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, REGION ) );
    while  BASE /= TREE_VOID  and then  BASE.TY = DN_CONSTRAINED_RECORD  loop
      BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE ) );
    end loop;
    if  BASE = TREE_VOID  or else  BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )  then
      return  FALSE;
    end if;
    if  not CHERCHER( D( SM_COMP_LIST, BASE ) )  or else  N = 0  then
      return  FALSE;
    end if;
    for  K  in  1 .. N  loop
      if  not STATIQUE( VP_T( K ) )  then
        return  FALSE;
      end if;
    end loop;
    if  not EMETTRE  then
      return  TRUE;
    end if;
    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      OBJ	:constant STRING	:= "__VCK" & LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR " & OBJ & ", Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
      for  K  in  1 .. N  loop
        DECLARATIONS.CODE_TEST_VARIANTE( VP_T( K ), VAR_T( K ), BASE, LVL, OBJ );
        PUT_LINE( tab & "BF" & tab & "STANDARD.ce_raise_" );
      end loop;
    end;
    return  TRUE;
  end	VARIANTE_A_CONTROLER;
	--------------------


			-----------------
  procedure		CONTROLE_VARIANTE	( COMP_ID :TREE )
  is			-----------------
    FAIT	: BOOLEAN;
  begin
    FAIT := VARIANTE_A_CONTROLER( COMP_ID, EMETTRE => TRUE );
  end	CONTROLE_VARIANTE;
	-----------------

```

### CODE_SELECTED — PROCESS_DESIGNATOR, paramètre

**Ancre**

```ada
	  return;
	end if;

	if  NAME.TY = DN_USED_OBJECT_ID  then

	  if  D( SM_DEFN, NAME ).TY	in  CLASS_PARAM_NAME  then
```

**Bloc à insérer après l'ancre**

```ada
	    if  not CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )		--| lot 94 : P.C, C dans une variante
	      and then  VARIANTE_A_CONTROLER( DESIGNATOR_DEFN, EMETTRE => FALSE )			--| (LRM 4.1.3, c41304b)
	    then
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_ofs" );
	      PUT_LINE( tab & "LA" & tab & "-1, 0" );
	      CONTROLE_VARIANTE( DESIGNATOR_DEFN );
	      PUT_LINE( tab & "DROP" );
	    end if;
```

### CODE_SELECTED — PROCESS_DESIGNATOR, objet d'accès

**Ancre**

```ada
	    and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )
	  then										--| lot 86 : P.C, P objet d'acces :
	    PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );	--| valeur de P, controlee non nulle
	    REGIONS_PATH( D( SM_DEFN, NAME ) );						--| (LRM 4.1.3), puis le composant
	    PUT_LINE( PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_disp" );
	    CONTROLE_ACCES_NUL;
```

**Bloc à remplacer**

```ada
	    if	( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & ", " );
	    else
	      PUT( tab & "LVA" & tab & ", " );
	    end	if;
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
```

**Bloc à insérer à la place**

```ada
	    CONTROLE_VARIANTE( DESIGNATOR_DEFN );						--| lot 94
	    if	( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & ", " );
	    else
	      PUT( tab & "LVA" & tab & ", " );
	    end	if;
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
	    if  VARIANTE_A_CONTROLER( DESIGNATOR_DEFN, EMETTRE => FALSE )  then			--| lot 94 : R.C, C dans une variante
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );		--| (LRM 4.1.3, c41304b)
	      REGIONS_PATH( D( SM_DEFN, NAME ) );
	      PUT_LINE( PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_disp" );
	      CONTROLE_VARIANTE( DESIGNATOR_DEFN );
	      PUT_LINE( tab & "DROP" );
	    end if;
```

### CODE_SELECTED — PROCESS_DESIGNATOR, objet et expression

**Ancre**

```ada
	    PUT_LINE( DESIGNATOR_STR );

	  end if;

	else
	    -- NAME est une expression composite resolue en adresse directe sur la pile
```

**Bloc à insérer après l'ancre**

```ada
	  CONTROLE_VARIANTE( DESIGNATOR_DEFN );							--| lot 94 (LRM 4.1.3)
```


## `expander-structures.adb`

### CODE_PACKAGE_BODY

**Ancre**

```ada
      end;

    else
      if  CAS_NORMAL  then
	PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
	PUT( "namespace " & PACK_NAME );
```

**Bloc à insérer après l'ancre**

```ada
	CODI.OUVRIR_PAQUETAGE;									--| lot 94
```

### CODE_PACKAGE_BODY

**Ancre**

```ada
      end if;
      ENCLOSING_BODY := PACKAGE_BODY;
      CODE_BLOCK_BODY( PACK_BODY, IS_PACK_BODY=> TRUE );

      if  CAS_NORMAL  then
	PUT( "end namespace " );
```

**Bloc à insérer après l'ancre**

```ada
	CODI.FERMER_PAQUETAGE;
```


## `expander-utils.adb`

### INC_LEVEL

**Ancre**

```ada

			--^^^^^^^^^--
  procedure		  INC_LEVEL
  is			-------------
  begin
    CUR_LEVEL := CUR_LEVEL + 1;
```

**Bloc à insérer après l'ancre**

```ada
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := 0;
```

### DEC_LEVEL — suivie de OUVRIR_PAQUETAGE, FERMER_PAQUETAGE, DANS_PAQUETAGE (nouvelles)

**Ancre**

```ada
    CUR_LEVEL := CUR_LEVEL - 1;

  end	DEC_LEVEL;
	---------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^^^^--
  procedure		  OUVRIR_PAQUETAGE
  is			----------------
  begin
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := PAQUETAGES_OUVERTS( CUR_LEVEL ) + 1;
  end	OUVRIR_PAQUETAGE;
	----------------


			--^^^^^^^^^^^^^^^^--
  procedure		  FERMER_PAQUETAGE
  is			----------------
  begin
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := PAQUETAGES_OUVERTS( CUR_LEVEL ) - 1;
  end	FERMER_PAQUETAGE;
	----------------


			--^^^^^^^^^^^^^^--
  function		  DANS_PAQUETAGE	return BOOLEAN
  is			--------------
  begin
    return  PAQUETAGES_OUVERTS( CUR_LEVEL ) > 0;
  end	DANS_PAQUETAGE;
	--------------


```

### LOAD_MEM

**Ancre**

```ada
        if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );

	begin
	  PUT( tab & OPER_LOAD_STR( OBJ_TYPE ) & ' ' & IMAGE( DEFN_LVL ) & ',' & tab );
```

**Bloc à remplacer**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID
```

**Bloc à insérer à la place**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE
```

### LOAD_MEM

**Ancre**

```ada

        else											-- variable non scalaire
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	begin
	  PUT( tab & "LVA " & IMAGE( DEFN_LVL ) & ',' & tab );
```

**Bloc à remplacer**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID
```

**Bloc à insérer à la place**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE
```

### STORE

**Ancre**

```ada
      PUT( tab & "SI" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL ) & ',' & tab );		--| de la donnee (clause d'adresse,
      REGIONS_PATH( DEST_DEFN );										--| renommant) : ecriture a travers
      PUT_LINE( DEST_DEFN_STR & "_disp, 0" );

    else
      PUT( tab & "S" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL ) & ',' & tab );
```

**Bloc à remplacer**

```ada
      if  STORE_LEVEL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEST_DEFN ).TY = DN_PACKAGE_ID  then
```

**Bloc à insérer à la place**

```ada
      if  STORE_LEVEL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEST_DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE  then
```


## `expander.adb`

### spécification de CODI — PAQUETAGES_OUVERTS

**Ancre**

```ada

			-- GENERICS MANAGEMENT : lot 70, plus de modele partage (instances copiees)

    IN_SPEC_UNIT			: BOOLEAN			:= FALSE;

    CUR_LEVEL			: LEVEL_NUM;							--| NIVEAU D'IMBRICATION COURANT
```

**Bloc à insérer après l'ancre**

```ada
    PAQUETAGES_OUVERTS		: array( LEVEL_NUM ) of NATURAL	:= ( others => 0 );		--| lot 94 : namespaces de paquetage ouverts
											--| au niveau courant (LRM 8.3, c83024a)
```

### spécification de CODI — OUVRIR_PAQUETAGE, FERMER_PAQUETAGE, DANS_PAQUETAGE

**Ancre**

```ada
    function  NEW_LABEL						return LABEL_TYPE;
    function  NEW_LABEL						return STRING;
    function  LABEL_STR		( LBL : LABEL_TYPE )		return STRING;

    procedure INC_LEVEL;
    procedure DEC_LEVEL;
```

**Bloc à insérer après l'ancre**

```ada
    procedure OUVRIR_PAQUETAGE;								--| lot 94 : un nom simple, dans un namespace
    procedure FERMER_PAQUETAGE;								--| de paquetage, peut y etre cache par un
    function  DANS_PAQUETAGE					return BOOLEAN;		--| homographe declare plus loin : chemin
```

### spécification de DECLARATIONS — CODE_TEST_VARIANTE exportée

**Ancre**

```ada
												--| lot 49 : CONTROLES_SEULS, contraintes seules (LRM 3.7.2)
    function  A_PATRON_CONTRAINTE	( T :TREE )		return BOOLEAN;				--| lot 51 : record statique a discriminants par
												--| defaut -- son patron porte _CONTR (LRM 3.7.4)
    procedure CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE );					--| lot 51 : patron de cadre d'un sous-type contraint
												--| anonyme de T (SIZ__, _CONTR = 1)
    procedure COMPATIBILITES_DIFFEREES	( BASE :TREE );						--| lot 91
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_TEST_VARIANTE	( VP, VAR_E, BASE :TREE;  OBJ_LVL_STR, OBJ_VAR :STRING );		--| lot 94 : exportee (CONTROLE_VARIANTE)
```

### CODE_OBJECT

**Ancre**

```ada
  begin
    case OBJECT.TY is
    when DN_VARIABLE_ID =>
      PUT( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab );
      if  DI( CD_LEVEL, OBJECT ) /= INTEGER( CODI.CUR_LEVEL )					--| lot 67 : chemin (objet d'un paquetage,
        or else  D( XD_REGION, OBJECT ).TY = DN_PACKAGE_ID					--| d'une instance : cc3234a)
```

**Bloc à insérer après l'ancre**

```ada
        or else  CODI.DANS_PAQUETAGE							--| lot 94
```


## `idl-sem_phase-att_walk.adb`

### CHECK_PREFIX_AND_ATTRIBUTE — 'AFT

**Ancre**

```ada
	PREFIX_ERROR := True;
        end if;
      when AFT | FORE =>
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_FIXED then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
	if IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
```

**Bloc à remplacer**

```ada
	  if WHICH_ATTRIBUTE = AFT then
	    if GET_FIXED_SMALL (PREFIX_SUBSTRUCT) >= U_REAL (1, 10) then
	      ATTRIBUTE_VALUE := U_VAL (2);
	    else
	      ATTRIBUTE_VALUE := U_VAL (1 + DIGITS_IN_INTEGER_PART (U_REAL (1) / GET_FIXED_SMALL (PREFIX_SUBSTRUCT)));
	    end if;
```

**Bloc à insérer à la place**

```ada
	  if WHICH_ATTRIBUTE = AFT then							--| LOT 94 (LRM 3.5.10) : PLUS PETIT N >= 1
	    declare									--| TEL QUE 10**N * T'DELTA >= 1 (DELTA,
	      N : Integer := 1;								--| PAS SMALL : 2 ET NON 4 POUR
	    begin									--| DELTA 0.01)
	      while U_VAL (10) ** U_VAL (N) * D (SM_ACCURACY, PREFIX_SUBSTRUCT) < U_REAL (1) loop
	        N := N + 1;
	      end loop;
	      ATTRIBUTE_VALUE := U_VAL (N);
	    end;
```


## `idl-sem_phase-gen_subs.adb`

### COMPLETER_DERIVE_DE_FORMEL (nouvelle)

**Ancre**

```ada
    end if;

  end	COMPLETER_SCALAIRE;
	------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------------
	procedure		COMPLETER_DERIVE_DE_FORMEL	( TYPE_DECL :TREE )
  is			--------------------------
		--| LOT 94 (LRM 3.4, 12.3, c38102e) : TYPE D IS NEW FORM, FORM FORMEL GENERIQUE
		--| DISCRET, FLOTTANT OU FIXE.  A L'ANALYSE, D N'A NI INTERVALLE, NI PRECISION,
		--| NI LITTERAUX, NI TAILLE : SEUL L'ACTUEL LES CONNAIT.  DANS LA COPIE, LE
		--| NOM DU PARENT DESIGNE L'ACTUEL : SES ATTRIBUTS COMPLETENT CE QUI MANQUE A
		--| D ET A SA BASE.  ENTIER : L'EXPANSEUR LIT LES BORNES DANS LE PATRON DU
		--| FORMEL (CODE_INTEGER_DECL), SEULES LES TAILLES SONT POSEES ICI.
    NOM		: TREE;
    SPEC	: TREE;
    PSPEC	: TREE;

    function  VIDE ( T :TREE ) return BOOLEAN is
    begin
      return  T = TREE_VOID  or else  T = TREE_NIL;
    end VIDE;

    procedure  COMPLETER ( N, P :TREE ) is
    begin
      if  VIDE( N )  or else  VIDE( P )  or else  N.TY /= P.TY  then
        return;
      end if;
      if  N.TY /= DN_INTEGER  and then  VIDE( D( SM_RANGE, N ) )  and then  not VIDE( D( SM_RANGE, P ) )  then
        D( SM_RANGE, N, D( SM_RANGE, P ) );
      end if;
      if  ( N.TY = DN_FLOAT  or else  N.TY = DN_FIXED )
        and then  VIDE( D( SM_ACCURACY, N ) )  and then  not VIDE( D( SM_ACCURACY, P ) )
      then
        D( SM_ACCURACY, N, D( SM_ACCURACY, P ) );
      end if;
      if  N.TY = DN_FIXED  and then  VIDE( D( CD_IMPL_SMALL, N ) )  and then  not VIDE( D( CD_IMPL_SMALL, P ) )  then
        D( CD_IMPL_SMALL, N, D( CD_IMPL_SMALL, P ) );
      end if;
      if  N.TY = DN_ENUMERATION  and then  not VIDE( D( SM_LITERAL_S, P ) )
        and then  ( VIDE( D( SM_LITERAL_S, N ) )  or else  IS_EMPTY( LIST( D( SM_LITERAL_S, N ) ) ) )
      then
        D( SM_LITERAL_S, N, D( SM_LITERAL_S, P ) );
      end if;
      if  ( VIDE( D( CD_IMPL_SIZE, N ) )  or else  ( D( CD_IMPL_SIZE, N ).PT = HI  and then  DI( CD_IMPL_SIZE, N ) <= 0 ) )
        and then  D( CD_IMPL_SIZE, P ).PT = HI  and then  DI( CD_IMPL_SIZE, P ) > 0
      then
        DI( CD_IMPL_SIZE, N, DI( CD_IMPL_SIZE, P ) );
      end if;
    end COMPLETER;

  begin
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY /= DN_DERIVED_DEF  then
      return;
    end if;
    SPEC := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, TYPE_DECL ) );
    if  not VIDE( SPEC )  and then  SPEC.TY = DN_INCOMPLETE  then					--| TYPE D ; ... TYPE D IS NEW FORM
      SPEC := D( XD_FULL_TYPE_SPEC, SPEC );
    end if;
    if  VIDE( SPEC )  or else  ( SPEC.TY /= DN_INTEGER  and then  SPEC.TY /= DN_ENUMERATION
			     and then  SPEC.TY /= DN_FLOAT  and then  SPEC.TY /= DN_FIXED )
    then
      return;
    end if;
    NOM := D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
    if  NOM.TY = DN_SUBTYPE_INDICATION  then
      NOM := D( AS_NAME, NOM );
    end if;
    if  NOM.TY = DN_SELECTED  then
      NOM := D( AS_DESIGNATOR, NOM );
    end if;
    if  NOM.TY /= DN_USED_NAME_ID  and then  NOM.TY /= DN_USED_OBJECT_ID  then
      return;
    end if;
    if  VIDE( D( SM_DEFN, NOM ) )  or else  D( SM_DEFN, NOM ).TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    PSPEC := D( SM_TYPE_SPEC, D( SM_DEFN, NOM ) );
    if  VIDE( PSPEC )  or else  PSPEC.TY /= SPEC.TY  then
      return;
    end if;
    COMPLETER( SPEC, PSPEC );
    if  D( SM_BASE_TYPE, SPEC ) /= SPEC  then
      COMPLETER( D( SM_BASE_TYPE, SPEC ), D( SM_BASE_TYPE, PSPEC ) );
    end if;
  end	COMPLETER_DERIVE_DE_FORMEL;
	--------------------------


```

### SUBSTITUTE — copie forcée d'un nœud propre au corps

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
      if  NODE.TY = DN_TYPE_DECL  then									--| LOT 94 : TYPE D IS NEW FORM
	COMPLETER_DERIVE_DE_FORMEL( NODE );
      end if;
```

### SUBSTITUTE — DN_TYPE_DECL

**Ancre**

```ada
	  while not IS_EMPTY( DERIVED_ID_LIST ) loop
	    POP( DERIVED_ID_LIST, DERIVED_ID );
	    REPLACE_SOURCE_NAME( DERIVED_ID, NODE_HASH, H );
	  end loop;
	end if;
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
```

**Bloc à insérer après l'ancre**

```ada
	COMPLETER_DERIVE_DE_FORMEL( NODE );							--| LOT 94
```

