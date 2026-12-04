# Lot 78 : fin des génériques (greffe des sous-unités, correspondances formel/actuel)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### CHARGER_SOUS_UNITES (remplace la version du lot 77)

**Ancre**

```ada
      end loop;
      return FALSE;
    end	GENERIQUE_MENTIONNE;
	-------------------

			-------------------
```

**Bloc à remplacer**

```ada
    procedure		CHARGER_SOUS_UNITES	( NOM :STRING; CORPS :TREE )
    is
--|	LOT 77 : CORPS D'UN GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, ECRIT EN SOUS-UNITE (IS SEPARATE) : LA
--|	COPIE EST CELLE DU CORPS PROPRE DE LA SOUS-UNITE, CHARGEE DE SON .SUB COMME LE .BDY DU PAQUETAGE ; ELLE ENTRE
--|	AUSSI DANS LA FERMETURE DES WITH (GEN_SUBS.NOTER_CORPS_CHARGES).  SANS .SUB : PAS DE CORPS, REFUS (LRM 10.3)
      ALL_DECL	: TREE		:= D( AS_ALL_DECL, CORPS );
      RESTE	: SEQ_TYPE;
      ITEM	: TREE;
      SOUS	: TREE;
    begin
      if  ALL_DECL.TY /= DN_PACKAGE_BODY  or else  D( AS_BODY, ALL_DECL ).TY /= DN_BLOCK_BODY  then
        return;
      end if;
      RESTE := LIST( D( AS_ITEM_S, D( AS_BODY, ALL_DECL ) ) );
      while  not IS_EMPTY( RESTE )  loop
        POP( RESTE, ITEM );
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
          and then  D( AS_BODY, ITEM ).TY = DN_STUB
          and then  D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
        then
	  begin
	    SOUS := LOAD_UNIT( NOM_DE_FICHIER( NOM ) & '-' & PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) ), ".SUB" );
	  exception
	    when NAME_ERROR =>									--| SOUS-UNITE PERIMEE
	      SOUS := TREE_VOID;
	  end;
	  if  SOUS /= TREE_VOID  and then  EST_DANS( SOUS, LOADED_UNIT_LIST )
	    and then  not EST_DANS( SOUS, CORPS_GENERIQUES_CHARGES )
	  then
	    CORPS_GENERIQUES_CHARGES := APPEND( CORPS_GENERIQUES_CHARGES, SOUS );
	    INTEGRER_EN_FERMETURE_DES_WITH( SOUS );
	  end if;
```

**Bloc à insérer à la place**

```ada
    procedure		CHARGER_SOUS_UNITES	( BASE :STRING; CORPS :TREE; TOUTES :BOOLEAN )
    is
--|	LOT 77 : CORPS D'UN GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, ECRIT EN SOUS-UNITE (IS SEPARATE) : LA
--|	COPIE EST CELLE DU CORPS PROPRE DE LA SOUS-UNITE, CHARGEE DE SON .SUB COMME LE .BDY DU PAQUETAGE ; ELLE ENTRE
--|	AUSSI DANS LA FERMETURE DES WITH (GEN_SUBS.NOTER_CORPS_CHARGES).  SANS .SUB : PAS DE CORPS, REFUS (LRM 10.3)
--|	LOT 78 : DANS LE CORPS D'UNE UNITE GENERIQUE (TOUTES), CHAQUE SOUCHE EST CHARGEE : LA COPIE Y GREFFE LE CORPS DE
--|	SA SOUS-UNITE (GEN_SUBS, GREFFES) ; DE PROCHE EN PROCHE POUR LES SOUCHES D'UNE SOUS-UNITE.  BASE EST LA BASE,
--|	DEJA REDUITE, DES NOMS DE FICHIERS DE L'UNITE (IDL.NOM_DE_FICHIER)
      ALL_DECL	: TREE		:= D( AS_ALL_DECL, CORPS );
      RESTE	: SEQ_TYPE;
      ITEM	: TREE;
      SOUS	: TREE;
    begin
      if  ALL_DECL.TY = DN_SUBUNIT  then
        ALL_DECL := D( AS_SUBUNIT_BODY, ALL_DECL );
      end if;
      if  ( ALL_DECL.TY /= DN_PACKAGE_BODY  and then  ALL_DECL.TY /= DN_SUBPROGRAM_BODY )
        or else  D( AS_BODY, ALL_DECL ).TY /= DN_BLOCK_BODY
      then
        return;
      end if;
      RESTE := LIST( D( AS_ITEM_S, D( AS_BODY, ALL_DECL ) ) );
      while  not IS_EMPTY( RESTE )  loop
        POP( RESTE, ITEM );
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
          and then  D( AS_BODY, ITEM ).TY = DN_STUB
          and then  ( TOUTES  or else  D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID )
        then
	  declare
	    NOM_SOUS	:constant STRING	:= BASE & '-' & PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) );
	  begin
	    begin
	      SOUS := LOAD_UNIT( NOM_SOUS, ".SUB" );
	    exception
	      when NAME_ERROR =>									--| SOUS-UNITE PERIMEE
	        SOUS := TREE_VOID;
	    end;
	    if  SOUS /= TREE_VOID  and then  EST_DANS( SOUS, LOADED_UNIT_LIST )
	      and then  not EST_DANS( SOUS, CORPS_GENERIQUES_CHARGES )
	    then
	      CORPS_GENERIQUES_CHARGES := APPEND( CORPS_GENERIQUES_CHARGES, SOUS );
	      INTEGRER_EN_FERMETURE_DES_WITH( SOUS );
	      CHARGER_SOUS_UNITES( NOM_DE_FICHIER( NOM_SOUS ), SOUS, TRUE );				--| LOT 78
	    end if;
	  end;
```

### CHARGER_CORPS (appel de CHARGER_SOUS_UNITES)

**Ancre**

```ada
      end if;

      if  not EST_DANS( CORPS, CORPS_GENERIQUES_CHARGES )  then
        CORPS_GENERIQUES_CHARGES := APPEND( CORPS_GENERIQUES_CHARGES, CORPS );
      end if;
      INTEGRER_EN_FERMETURE_DES_WITH( CORPS );
```

**Bloc à remplacer**

```ada
      CHARGER_SOUS_UNITES( NOM, CORPS );								--| LOT 77
```

**Bloc à insérer à la place**

```ada
      CHARGER_SOUS_UNITES( NOM_DE_FICHIER( NOM ), CORPS,						--| LOT 77 ; LOT 78 : TOUTES LES SOUCHES
			   GENERIC_DECL.TY = DN_GENERIC_DECL );					--| D'UNE UNITE GENERIQUE
```


## `expander-declarations-types_decls.adb`

### TYPE_SIZE_BITS

**Ancre**

```ada

        elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
          return  CONSTRAINED_ARRAY_SIZE_BITS( TS );

        elsif  TS.TY = DN_RECORD  or else  TS.TY = DN_CONSTRAINED_RECORD  then
          if  TS.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à remplacer**

```ada
            TS := D( SM_BASE_TYPE, TS );
```

**Bloc à insérer à la place**

```ada
            TS := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );					--| lot 78 : sous-type contraint d'un type
          end if;										--| prive (cc3407d)
          if  TS.TY /= DN_RECORD  then
            return  0;
```


## `expander-declarations.adb`

### CODE_RENAMES_OBJ_DECL

**Ancre**

```ada
	    PUT_LINE( "VAR " & SRC_STR & "_disp, Q" );

	    EXPRESSIONS.CODE_OBJECT_ADDRESS( NAME );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );

	  -- Pour les composites non-tranches, on garde le doublet TLALOC habituel.
```

**Bloc à remplacer**

```ada
	    if  SRC_TYPE.TY = DN_ARRAY								--| lot 67 (LRM 8.5, 12.1.1) : renommage
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| d'un tableau a type marque non contraint
```

**Bloc à insérer à la place**

```ada
	    if  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| lot 67 (LRM 8.5, 12.1.1) : renommage
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| d'un tableau (lot 78 : contraint aussi)
```

### CODE_DECLARATIONS_D_INSTANCE

**Ancre**

```ada

  end	CODE_CONTROLES_D_INSTANCIATION;
	------------------------------


			----------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_DECLARATIONS_D_INSTANCE	( DECL_S :TREE )
  is			----------------------------
		--| SM_DECL_S d'une instance copiee (formels -> actuels).  SUBTYPE T IS ACTUEL : sans
		--| contrainte, T designe le sous-type actuel lui-meme (noeud partage ; le frontal fait
		--| d'ailleurs designer l'actuel par le formel dans la copie) : rien a elaborer, et les CD_*
		--| de l'actuel ne doivent pas etre ecrases.
    DECLS	: SEQ_TYPE	:= LIST( DECL_S );
    DECL	: TREE;
  begin
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_SUBTYPE_DECL
        and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
        and then  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ).TY not in CLASS_SCALAR			--| lot 67 : scalaire compile (patron _T des
      then												--| defauts T'FIRST, cc1220a) : le CD_LEVEL de
											--| l'actuel est rendu (lot 66, PARTAGE)
        null;
      else
        CODE_DECL( DECL );
      end if;
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_DECLARATIONS_D_INSTANCE	( UNIT_KIND :TREE )
  is			----------------------------
		--| SM_DECL_S d'une instance copiee (formels -> actuels).  SUBTYPE T IS ACTUEL : sans
		--| contrainte, T designe le sous-type actuel lui-meme (noeud partage ; le frontal fait
		--| d'ailleurs designer l'actuel par le formel dans la copie) : rien a elaborer, et les CD_*
		--| de l'actuel ne doivent pas etre ecrases.
		--| Lot 78 (LRM 12.3) : les actuels explicites sont evalues d'abord, puis les defauts des
		--| formels objets, dans l'ordre des formels (cc3123b) : deux passes.
    DECLS	: SEQ_TYPE;
    DECL	: TREE;

		----------
    function	EST_DEFAUT	( CHERCHEE :TREE )	return BOOLEAN
    is		----------
    -- Formels et declarations vont dans le meme ordre (CODE_CONTROLES_D_INSTANCIATION).  Une
    -- constante prise au defaut a pour expression celle du defaut du formel (meme position source).
      MODELE	: TREE		:= D( AS_NAME, UNIT_KIND );
      FORMELS	: SEQ_TYPE;
      RESTE	: SEQ_TYPE	:= LIST( D( SM_DECL_S, UNIT_KIND ) );
      FORMEL	: TREE;
      NOMS	: SEQ_TYPE;
      NOM	: TREE;
      X	: TREE;
    begin
      while  MODELE.TY = DN_SELECTED  loop
        MODELE := D( AS_DESIGNATOR, MODELE );
      end loop;
      FORMELS := LIST( D( SM_GENERIC_PARAM_S, D( SM_DEFN, MODELE ) ) );
      while  not IS_EMPTY( FORMELS )  and then  not IS_EMPTY( RESTE )  loop
        POP( FORMELS, FORMEL );
        if  FORMEL.TY = DN_IN  or else  FORMEL.TY = DN_IN_OUT  or else  FORMEL.TY = DN_OUT  then
	  NOMS := LIST( D( AS_SOURCE_NAME_S, FORMEL ) );
	  while  not IS_EMPTY( NOMS )  and then  not IS_EMPTY( RESTE )  loop
	    POP( NOMS, NOM );
	    POP( RESTE, X );
	    if  X = CHERCHEE  then
	      return  FORMEL.TY = DN_IN  and then  X.TY = DN_CONSTANT_DECL
		and then  D( SM_INIT_EXP, NOM ) /= TREE_VOID  and then  D( SM_INIT_EXP, NOM ).TY in CLASS_EXP
		and then  D( AS_EXP, X ) /= TREE_VOID  and then  D( AS_EXP, X ).TY in CLASS_EXP
		and then  D( LX_SRCPOS, D( AS_EXP, X ) ) = D( LX_SRCPOS, D( SM_INIT_EXP, NOM ) );
	    end if;
	  end loop;
        elsif  FORMEL.TY = DN_TYPE_DECL  or else  FORMEL.TY = DN_SUBPROG_ENTRY_DECL  then
	  POP( RESTE, X );
	  if  X = CHERCHEE  then
	    return  FALSE;
	  end if;
        end if;
      end loop;
      return  FALSE;
    end	EST_DEFAUT;
		----------

  begin
    for  PASSE_DES_DEFAUTS in BOOLEAN  loop
      DECLS := LIST( D( SM_DECL_S, UNIT_KIND ) );
      while  not IS_EMPTY( DECLS )  loop
        POP( DECLS, DECL );
        if  EST_DEFAUT( DECL ) /= PASSE_DES_DEFAUTS  then
	  null;
        elsif  DECL.TY = DN_SUBTYPE_DECL
	  and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
	  and then  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ).TY not in CLASS_SCALAR			--| lot 67 : scalaire compile (patron _T des
        then											--| defauts T'FIRST, cc1220a) : le CD_LEVEL de
											--| l'actuel est rendu (lot 66, PARTAGE)
	  null;
        else
	  CODE_DECL( DECL );
        end if;
      end loop;
```

### CODE_INSTANCE_COPIEE (appel de CODE_DECLARATIONS_D_INSTANCE)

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
    CODE_DECLARATIONS_D_INSTANCE( D( SM_DECL_S, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) ) );
```

**Bloc à insérer à la place**

```ada
    CODE_DECLARATIONS_D_INSTANCE( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
```

### CODE_PACKAGE_DECL (appel de CODE_DECLARATIONS_D_INSTANCE)

**Ancre**

```ada
      PUT_LINE( PACK_NAME & " = '" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
    end if;
    if  INSTANCE_COPIEE  then										--| lot 65 : paquetage ordinaire (LRM 12.3)
      if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee de paquetage generique" ); end if;
      NEW_LINE;
```

**Bloc à remplacer**

```ada
      CODE_DECLARATIONS_D_INSTANCE( D( SM_DECL_S, UNIT_KIND ) );
```

**Bloc à insérer à la place**

```ada
      CODE_DECLARATIONS_D_INSTANCE( UNIT_KIND );
```


## `expander-expressions-composites.adb`

### CODE_ARRAY_OPERAND (P.S en opérande)

**Ancre**

```ada
		and then  not ( RE_EMISSIBLE( D( AS_EXP1, RNG ) )  and then  RE_EMISSIBLE( D( AS_EXP2, RNG ) ) );
	      end;
	    end	COMPOSANT_MULTIDIM;
		------------------

	  begin
```

**Bloc à remplacer**

```ada
	    if  PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
	    if  E.TY = DN_SELECTED									--| lot 78 : P.S, objet S d'un paquetage par nom
	      and then  ( D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_VARIABLE_ID				--| developpe : le prefixe ne designe qu'une
		      or else  D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_CONSTANT_ID )			--| unite ; operande comme S seul (@doublet)
	      and then  D( SM_EXP_TYPE, E ) /= TREE_VOID							--| (cc1307a) ; tableau seulement
	      and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ).TY not in CLASS_SCALAR
	    then
	      CODE_ARRAY_OPERAND( D( AS_DESIGNATOR, E ), ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );

	    elsif  PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) /= TREE_VOID  then
```


## `expander-instructions.adb`

### COPIE_PAR_VALEUR

**Ancre**

```ada
      then
        return FALSE;
      end if;
      if  ACT.TY = DN_USED_OBJECT_ID  then
        DEFN := D( SM_DEFN, ACT );
        if  DEFN.TY = DN_VARIABLE_ID  then
```

**Bloc à remplacer**

```ada
	return  not CODI.EST_INDIRECT( DEFN );								--| lot 72 : ni renommant, ni clause d'adresse
```

**Bloc à insérer à la place**

```ada
	return  TRUE;										--| lot 78 : renommant et clause d'adresse aussi
											--| (l'adresse empilee est celle de l'objet)
```


## `expander-structures.adb`

### CODE_COMPILATION_UNIT

**Ancre**

```ada
			--| compilait un cran trop haut et son LINK ecrasait le display du
			--| parent -- segfault ENUM_IMAGE de FIX_PRE (La 1, use__info -> 0).
      declare
        SUB_BODY		: TREE	:= D( AS_SUBUNIT_BODY, UNIT_ALL_DECL );
        FIRST_DECL_ID	: TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, SUB_BODY ) );
      begin
```

**Bloc à remplacer**

```ada
        if  FIRST_DECL_ID.TY = DN_GENERIC_ID  then							--| lot 77 : sous-unite corps d'un generique :
	return;										--| jamais codee, comme tout corps generique ;
        end if;										--| les instances en sont des copies (cd5003i)
```

**Bloc à insérer à la place**

```ada
        declare										--| lot 77 : sous-unite corps d'un generique :
	R	: TREE	:= FIRST_DECL_ID;						--| jamais codee, comme tout corps generique ;
        begin										--| les instances en sont des copies (cd5003i).
	while  R /= TREE_VOID  and then  R.TY in CLASS_DEF_NAME  loop				--| lot 78 : ni une sous-unite contenue dans
	  if  R.TY = DN_GENERIC_ID								--| un corps generique : elle y est greffee
	    or else  ( ( R.TY = DN_PROCEDURE_ID  or else  R.TY = DN_FUNCTION_ID  or else  R.TY = DN_PACKAGE_ID )
		       and then  D( SM_FIRST, R ).TY = DN_GENERIC_ID )				--| (ca3011a)
	  then
	    return;
	  end if;
	  R := D( XD_REGION, R );
	end loop;
        end;
```


## `idl-sem_phase-fix_with.adb`

### FIX_WITH_CLAUSES

**Ancre**

```ada
	      -- NOTE THAT FOR BODIES, ENCLOSING UNIT DETERMINED FROM SM_FIRST
	      -- NOTE ALSO THAT FOR BODIES, IN_SPEC IS FORCED TO FALSE
    while not IS_EMPTY ( TRANS_WITH_LIST) loop
	  POP ( TRANS_WITH_LIST, TRANS_WITH);
	  SUBUNIT := D ( AS_ALL_DECL, COMPLTN_UNIT );
	  WITH_UNIT := D ( TW_COMP_UNIT, TRANS_WITH );
```

**Bloc à remplacer**

```ada
	  ALL_DECL := D ( AS_ALL_DECL, WITH_UNIT );
	  REGION_DEF := STANDARD_DEF;
	  if ALL_DECL.TY = DN_SUBUNIT then
	     ALL_DECL := D ( AS_SUBUNIT_BODY, ALL_DECL );
	     REGION_DEF := GET_DEF_FOR_ID ( D ( XD_REGION,D ( AS_SOURCE_NAME, ALL_DECL ) ) );
	  elsif ALL_DECL.TY = DN_PACKAGE_DECL or ALL_DECL.TY = DN_SUBPROGRAM_BODY then
			  -- SUPPRESS USE CLAUSES IN WITHED PACKAGES
	     if SUBUNIT.TY = DN_PACKAGE_BODY then
	        if D ( AS_SOURCE_NAME, ALL_DECL) /= D ( SM_FIRST, D ( AS_SOURCE_NAME, SUBUNIT ) ) then
		 SUBUNIT := TREE_VOID;
	        end if;
	     elsif SUBUNIT.TY = DN_SUBUNIT then
	        if ALL_DECL.TY = DN_SUBPROGRAM_BODY then
		 if not IS_ANCESTOR ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ), SUBUNIT ) then
		    SUBUNIT := TREE_VOID;
		 end if;
	        else
		 if not IS_ANCESTOR ( D ( AS_SOURCE_NAME, ALL_DECL ), SUBUNIT ) then
		    SUBUNIT := TREE_VOID;
		 end if;
	        end if;
	     else
	        SUBUNIT := TREE_VOID;
	     end if;
	  end if;
	  FIX_WITH_ONE_DECL ( ALL_DECL, REGION_DEF, IN_SPEC_IN => TRUE, SUBUNIT_IN => SUBUNIT );
		    -- CLEAR PARENT, SO THAT UNIT IS NOT WITH'ED
	  if  D ( AS_ALL_DECL, WITH_UNIT ).TY /= DN_SUBUNIT					--| LOT 77 : PAS POUR LA SOUS-UNITE CORPS D'UN
	    or else  D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ).TY /= DN_GENERIC_ID		--| GENERIQUE, CHARGEE POUR ETRE COPIEE : LE
	  then										--| GENERIQUE RESTE DANS SON PAQUETAGE
	    D ( XD_REGION_DEF, GET_DEF_FOR_ID ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ) ), TREE_VOID );
	  end if;
```

**Bloc à insérer à la place**

```ada
	  if  not GEN_SUBS.CHARGEE_POUR_COPIE ( WITH_UNIT )  then				--| LOT 78 : SOUS-UNITE CHARGEE POUR LA COPIE
	    ALL_DECL := D ( AS_ALL_DECL, WITH_UNIT );
	    REGION_DEF := STANDARD_DEF;
	    if ALL_DECL.TY = DN_SUBUNIT then
	       ALL_DECL := D ( AS_SUBUNIT_BODY, ALL_DECL );
	       REGION_DEF := GET_DEF_FOR_ID ( D ( XD_REGION,D ( AS_SOURCE_NAME, ALL_DECL ) ) );
	    elsif ALL_DECL.TY = DN_PACKAGE_DECL or ALL_DECL.TY = DN_SUBPROGRAM_BODY then
			  -- SUPPRESS USE CLAUSES IN WITHED PACKAGES
	       if SUBUNIT.TY = DN_PACKAGE_BODY then
	          if D ( AS_SOURCE_NAME, ALL_DECL) /= D ( SM_FIRST, D ( AS_SOURCE_NAME, SUBUNIT ) ) then
		   SUBUNIT := TREE_VOID;
	          end if;
	       elsif SUBUNIT.TY = DN_SUBUNIT then
	          if ALL_DECL.TY = DN_SUBPROGRAM_BODY then
		   if not IS_ANCESTOR ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ), SUBUNIT ) then
		      SUBUNIT := TREE_VOID;
		   end if;
	          else
		   if not IS_ANCESTOR ( D ( AS_SOURCE_NAME, ALL_DECL ), SUBUNIT ) then
		      SUBUNIT := TREE_VOID;
		   end if;
	          end if;
	       else
	          SUBUNIT := TREE_VOID;
	       end if;
	    end if;
	    FIX_WITH_ONE_DECL ( ALL_DECL, REGION_DEF, IN_SPEC_IN => TRUE, SUBUNIT_IN => SUBUNIT );
		    -- CLEAR PARENT, SO THAT UNIT IS NOT WITH'ED
	    D ( XD_REGION_DEF, GET_DEF_FOR_ID ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ) ), TREE_VOID );
	  end if;										--| (LOT 77 : SON GENERIQUE RESTE VISIBLE)
```


## `idl-sem_phase-gen_subs.adb`

### Types GREFFE et SOUCHE_GENERIQUE (après INSTANCES)

**Ancre**

```ada
			  UNIT_ID	: TREE;
			  HASH		: ACCES_HASH;
			  SUIVANTE	: ACCES_INSTANCE;
			end record;
  INSTANCES			: ACCES_INSTANCE	:= null;

```

**Bloc à insérer après l'ancre**

```ada
  type GREFFE;
  type ACCES_GREFFE		is access GREFFE;
  type GREFFE			is record										--| LOT 78 : CORPS PROPRE DE LA SOUS-UNITE D'UNE SOUCHE
			  PREMIER	: TREE;								--| DANS UN CORPS GENERIQUE (SM_FIRST DE SON NOM)
			  CORPS	: TREE;
			  SUIVANTE	: ACCES_GREFFE;
			end record;
  GREFFES			: ACCES_GREFFE	:= null;

  type SOUCHE_GENERIQUE;
  type ACCES_SOUCHE		is access SOUCHE_GENERIQUE;
  type SOUCHE_GENERIQUE		is record										--| LOT 78 : GENERIQUE DONT LE CORPS EST UNE SOUCHE
			  GENERIQUE	: TREE;								--| DE LA COMPILATION : IL A UN CORPS (EXIGE_UN_CORPS)
			  SUIVANTE	: ACCES_SOUCHE;
			end record;
  SOUCHES			: ACCES_SOUCHE	:= null;

```

### GREFFON et GREFFER (après TRADUIRE)

**Ancre**

```ada

  end	TRADUIRE;
	--------



```

**Bloc à insérer après l'ancre**

```ada
			-------
	function		GREFFON			( ITEM :TREE ) return TREE
  is
--|	LOT 78 : CORPS PROPRE DE LA SOUS-UNITE D'UNE SOUCHE (SOUS-PROGRAMME, PAQUETAGE) D'UN CORPS GENERIQUE, OU TREE_VOID.
--|	LE NOM DU CORPS DE LA SOUS-UNITE A POUR SM_FIRST LE PREMIER NOM DE L'UNITE, OU LE NOM DE LA SOUCHE
    NOM		: TREE;
    G		: ACCES_GREFFE	:= GREFFES;
  begin
    if ( ITEM.TY /= DN_SUBPROGRAM_BODY and then ITEM.TY /= DN_PACKAGE_BODY )
      or else D( AS_BODY, ITEM ).TY /= DN_STUB
    then
      return TREE_VOID;
    end if;
    NOM := D( AS_SOURCE_NAME, ITEM );
    while G /= null loop
      if G.PREMIER = NOM  or else  G.PREMIER = D( SM_FIRST, NOM ) then
	return G.CORPS;
      end if;
      G := G.SUIVANTE;
    end loop;
    return TREE_VOID;

  end	GREFFON;
	-------



			-------
	procedure		GREFFER			( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE; H :H_TYPE )
  is
--|	LOT 78 : COPIE D'UNE SOUCHE DONT LA SOUS-UNITE EST CONNUE (GREFFON) : LA SOUCHE EST COPIEE (NOM, EN-TETE), PUIS
--|	SON CORPS DN_STUB EST REMPLACE PAR LA COPIE DU BLOC DE LA SOUS-UNITE.  LE NOM ET LES PARAMETRES DE LA SOUS-UNITE
--|	ONT POUR IMAGES CEUX DE LA COPIE DE LA SOUCHE : L'EXPANSEUR CODE UN CORPS ORDINAIRE, DECLARE PAR LA SOUCHE
    SOUCHE		: constant TREE	:= NODE;
    G		: constant TREE	:= GREFFON( NODE );
    BLOC		: TREE		:= D( AS_BODY, G );
    PG, PS		: SEQ_TYPE;
    DG, DS		: TREE;
    IG, IS1		: SEQ_TYPE;
    XG, XS		: TREE;

    procedure	ASSOCIER	( VIEUX, NOEUD_SOUCHE :TREE )
    is
      IMAGE	: TREE	:= NOEUD_SOUCHE;
    begin
      SEARCH_NODE_HASH( NODE_HASH, IMAGE );
      INSERT_NODE_HASH( NODE_HASH, IMAGE, VIEUX );
    end	ASSOCIER;

  begin
    REPLACE_NODE( NODE, NODE_HASH );
    SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
    ASSOCIER( D( AS_SOURCE_NAME, G ), D( AS_SOURCE_NAME, SOUCHE ) );
    if SOUCHE.TY = DN_SUBPROGRAM_BODY then
      PG := LIST( D( AS_PARAM_S, D( AS_HEADER, G ) ) );
      PS := LIST( D( AS_PARAM_S, D( AS_HEADER, SOUCHE ) ) );
      while not IS_EMPTY( PG ) and then not IS_EMPTY( PS ) loop
	POP( PG, DG );
	POP( PS, DS );
	IG := LIST( D( AS_SOURCE_NAME_S, DG ) );
	IS1 := LIST( D( AS_SOURCE_NAME_S, DS ) );
	while not IS_EMPTY( IG ) and then not IS_EMPTY( IS1 ) loop
	  POP( IG, XG );
	  POP( IS1, XS );
	  ASSOCIER( XG, XS );
	end loop;
      end loop;
    end if;
    SUBSTITUTE( BLOC, NODE_HASH, H );
    D( AS_BODY, NODE, BLOC );

  end	GREFFER;
	-------



```

### EST_PROPRE

**Ancre**

```ada
    end if;
    if K >= NODE_HASH.SEM_DEB and then K <= NODE_HASH.SEM_FIN then
      return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
    end if;
    while AUTRE /= null loop									--| LOT 77 : COPIES DIFFEREES D'INSTANCIATIONS MODELES
      if K >= AUTRE.DEB and then K <= AUTRE.FIN then
```

**Bloc à remplacer**

```ada
	return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
```

**Bloc à insérer à la place**

```ada
	return not AUTRE.SEM  or else  INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
```

### SUBSTITUTE (appel de GREFFER)

**Ancre**

```ada
	  INSERT_NODE_HASH( NODE_HASH, NODE, OLD_NODE );
	  SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
	  return;
	end if;
        end;
      end if;
```

**Bloc à insérer après l'ancre**

```ada
      if GREFFON( NODE ) /= TREE_VOID then								--| LOT 78 : SOUCHE D'UN CORPS GENERIQUE : LA COPIE
	GREFFER( NODE, NODE_HASH, H );								--| PORTE LE BLOC DE SA SOUS-UNITE, PROPRE LUI
	return;										--| AUSSI AU CORPS (INTERVALLES AUTRES)
      end if;
```

### FORMELS_TYPES_A_L_ACTUEL (DISCRIMINANTS_A_L_ACTUEL)

**Ancre**

```ada
--|	ID DE L'ACTUEL ; LA DECLARATION DU SOUS-TYPE N'A ALORS RIEN A ELABORER
    DECLS		: SEQ_TYPE	:= LIST( DECL_S );
    DECL		: TREE;
    NOUVEAU	: TREE;
    ACTUEL	: TREE;
    MAILLON	: TREE;
```

**Bloc à insérer après l'ancre**

```ada

    procedure	DISCRIMINANTS_A_L_ACTUEL	( FORMEL, ACTUEL :TREE )
    is
--|	LOT 78 : LES DISCRIMINANTS D'UN TYPE FORMEL PRIVE DESIGNENT CEUX DE L'ACTUEL, PAR POSITION (LRM 12.3.2 ; cc1204a)
      FS	: constant TREE	:= D( SM_TYPE_SPEC, FORMEL );
      AS1	: constant TREE	:= REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, ACTUEL ) );
      LF, LA	: SEQ_TYPE;
      DF, DA	: TREE;
      IF1, IA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if FS.TY not in CLASS_PRIVATE_SPEC
        or else ( AS1.TY /= DN_RECORD and then AS1.TY not in CLASS_PRIVATE_SPEC )
      then
        return;
      end if;
      LF := LIST( D( SM_DISCRIMINANT_S, FS ) );
      LA := LIST( D( SM_DISCRIMINANT_S, AS1 ) );
      while not IS_EMPTY( LF ) and then not IS_EMPTY( LA ) loop
        POP( LF, DF );
        POP( LA, DA );
        IF1 := LIST( D( AS_SOURCE_NAME_S, DF ) );
        IA  := LIST( D( AS_SOURCE_NAME_S, DA ) );
        while not IS_EMPTY( IF1 ) loop
	  POP( IF1, XF );
	  if IS_EMPTY( IA ) then								--| DECLARATION SUIVANTE DE L'ACTUEL
	    exit when IS_EMPTY( LA );
	    POP( LA, DA );
	    IA := LIST( D( AS_SOURCE_NAME_S, DA ) );
	  end if;
	  POP( IA, XA );
	  INSERT_NODE_HASH( NODE_HASH, XA, XF );
        end loop;
      end loop;
    end	DISCRIMINANTS_A_L_ACTUEL;

```

### FORMELS_TYPES_A_L_ACTUEL (appel)

**Ancre**

```ada
	  MAILLON := NODE_HASH.A( I );
	  while MAILLON /= TREE_VOID loop
	    if D( XD_SECONDARY, MAILLON ) = NOUVEAU then
	      INSERT_NODE_HASH( NODE_HASH, ACTUEL, D( XD_PRIMARY, MAILLON ) );
	      INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ),					--| LE TYPE DU FORMEL : LE SOUS-TYPE ACTUEL,
			    REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) ) );	--| CONTRAINTES COMPRISES (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	      if D( XD_PRIMARY, MAILLON ).TY = DN_TYPE_ID or else D( XD_PRIMARY, MAILLON ).TY = DN_PRIVATE_TYPE_ID
		or else D( XD_PRIMARY, MAILLON ).TY = DN_L_PRIVATE_TYPE_ID
	      then
		DISCRIMINANTS_A_L_ACTUEL( D( XD_PRIMARY, MAILLON ), ACTUEL );			--| LOT 78
	      end if;
```

### COPIER_MODELE

**Ancre**

```ada
	HASH.AST_DEB := AUTRE.AST_DEB;
	HASH.AST_FIN := AUTRE.AST_FIN;
	HASH.SEM_DEB := AUTRE.SEM_DEB;
	HASH.SEM_FIN := AUTRE.SEM_FIN;
	HASH.AUTRES  := AUTRE.AUTRES;
	if EST_PROPRE( HASH, ATT.UNIT_ID ) then
```

**Bloc à remplacer**

```ada
	  AUTRE.AUTRES := new INTERVALLE'( DEB, MARQUE_ALLOCATION - 1, AUTRE.AUTRES );
	end if;
      end if;
      AUTRE := AUTRE.SUIVANTE;
    end loop;

  end	COPIER_MODELE;
	-------------



			--=================--
	procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER )
  is
    FICHE		: ACCES_FICHE	:= new FICHE_CORPS;
    PREC		: ACCES_ATTENTE	:= null;
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
    FICHE.GENERIQUE := GENERIC_ID;
    FICHE.AST_DEB   := CLE( D( AS_SOURCE_NAME, CORPS ) );							--| PREMIER NOEUD SYNTAXIQUE DU CORPS
    FICHE.AST_FIN   := CLE( CORPS );									--| DERNIER : LE CORPS LUI-MEME
    FICHE.SEM_DEB   := SEM_DEB;
    FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
    FICHE.SUIVANTE  := FICHES;
    FICHES := FICHE;

```

**Bloc à insérer à la place**

```ada
	  AUTRE.AUTRES := new INTERVALLE'( DEB, MARQUE_ALLOCATION - 1, TRUE, AUTRE.AUTRES );
	end if;
      end if;
      AUTRE := AUTRE.SUIVANTE;
    end loop;

  end	COPIER_MODELE;
	-------------



			------------------
	function		SOUCHES_MANQUANTES	( CORPS :TREE ) return BOOLEAN
  is
--|	LOT 78 : LE CORPS GENERIQUE (OU UNE SOUS-UNITE GREFFEE) A-T-IL UNE SOUCHE DONT LA SOUS-UNITE N'EST PAS ENCORE
--|	CONNUE ?  LES SOUCHES NE SONT QUE DANS LA PARTIE DECLARATIVE EXTERNE ; CELLES D'UN GENERIQUE ONT LEUR FICHE
    BLOC		: TREE;
    RESTE		: SEQ_TYPE;
    ITEM		: TREE;
  begin
    if CORPS.TY /= DN_SUBPROGRAM_BODY and then CORPS.TY /= DN_PACKAGE_BODY then
      return FALSE;
    end if;
    BLOC := D( AS_BODY, CORPS );
    if BLOC.TY /= DN_BLOCK_BODY then
      return FALSE;
    end if;
    RESTE := LIST( D( AS_ITEM_S, BLOC ) );
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, ITEM );
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	and then D( AS_BODY, ITEM ).TY = DN_STUB
	and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY /= DN_GENERIC_ID
      then
	if GREFFON( ITEM ) = TREE_VOID or else SOUCHES_MANQUANTES( GREFFON( ITEM ) ) then
	  return TRUE;
	end if;
      end if;
    end loop;
    return FALSE;

  end	SOUCHES_MANQUANTES;
	------------------



			------------------
	procedure		AJOUTER_AUX_FICHES	( PREMIER :TREE; DEB, FIN :INTEGER; SEM :BOOLEAN; TROUVE :out BOOLEAN )
  is
--|	LOT 78 : LES NOEUDS DEB .. FIN (D'UNE SOUS-UNITE) SONT PROPRES AUX CORPS DES GENERIQUES QUI ENGLOBENT LA
--|	DECLARATION PREMIER (REGIONS DE PROCHE EN PROCHE).  TROUVE : AU MOINS UNE FICHE
    R		: TREE		:= D( XD_REGION, PREMIER );
    G		: TREE;
    F		: ACCES_FICHE;
  begin
    TROUVE := FALSE;
    while R /= TREE_VOID and then R.TY in CLASS_DEF_NAME loop
      G := R;
      if ( G.TY = DN_PROCEDURE_ID or else G.TY = DN_FUNCTION_ID or else G.TY = DN_PACKAGE_ID )
	and then D( SM_FIRST, G ).TY = DN_GENERIC_ID
      then
	G := D( SM_FIRST, G );
      end if;
      if G.TY = DN_GENERIC_ID then
	F := FICHES;
	while F /= null loop
	  if F.GENERIQUE = G then
	    F.AUTRES := new INTERVALLE'( DEB, FIN, SEM, F.AUTRES );
	    TROUVE := TRUE;
	  end if;
	  F := F.SUIVANTE;
	end loop;
      end if;
      R := D( XD_REGION, R );
    end loop;

  end	AJOUTER_AUX_FICHES;
	------------------



	procedure		TRAITER_ATTENTES	( FICHE :ACCES_FICHE );						--| LOT 78



			--==================--
	function		CHARGEE_POUR_COPIE	( UNITE :TREE ) return BOOLEAN
  is
--|	LOT 78 : SOUS-UNITE CHARGEE PAR LIB_PHASE (CHARGER_SOUS_UNITES) SEULEMENT POUR ETRE COPIEE OU GREFFEE : NI
--|	VISIBILITE NI DEFS A LUI FAIRE (FIX_WITH_CLAUSES, CANCEL_TRANS_WITHS)
    RESTE		: SEQ_TYPE	:= CORPS_GENERIQUES_CHARGES;
    U		: TREE;
  begin
    if D( AS_ALL_DECL, UNITE ).TY /= DN_SUBUNIT then
      return FALSE;
    end if;
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, U );
      if U = UNITE then
	return TRUE;
      end if;
    end loop;
    return FALSE;

  end	CHARGEE_POUR_COPIE;
	--==================--

			--=================--
	procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER )
  is
    FICHE		: ACCES_FICHE	:= new FICHE_CORPS;
  begin
    FICHE.GENERIQUE := GENERIC_ID;
    FICHE.AST_DEB   := CLE( D( AS_SOURCE_NAME, CORPS ) );							--| PREMIER NOEUD SYNTAXIQUE DU CORPS
    FICHE.AST_FIN   := CLE( CORPS );									--| DERNIER : LE CORPS LUI-MEME
    FICHE.SEM_DEB   := SEM_DEB;
    FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
    FICHE.SUIVANTE  := FICHES;
    FICHES := FICHE;
    if not SOUCHES_MANQUANTES( CORPS ) then								--| LOT 78 : SOUS-UNITES A VENIR : ATTENDRE
      TRAITER_ATTENTES( FICHE );
    end if;

  end	NOTER_CORPS_GENERIQUE;
	--=================--



			----------------
	procedure		TRAITER_ATTENTES	( FICHE :ACCES_FICHE )
  is
--|	INSTANCIATIONS QUI ATTENDAIENT LE CORPS DE FICHE.GENERIQUE (LOT 78 : TIRE DE NOTER_CORPS_GENERIQUE, AUSSI APPELE
--|	QUAND LA DERNIERE SOUS-UNITE DU CORPS ARRIVE)
    GENERIC_ID	: constant TREE	:= FICHE.GENERIQUE;
    PREC		: ACCES_ATTENTE	:= null;
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
```

### NOTER_CORPS_GENERIQUE, TRAITER_ATTENTES, NOTER_SOUS_UNITE, NOTER_SOUCHE_GENERIQUE, CHARGEE_POUR_COPIE

**Ancre**

```ada
        PREC := COUR;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;
    VERSER_NOUVELLES;										--| LOT 77

```

**Bloc à remplacer**

```ada
  end	NOTER_CORPS_GENERIQUE;
	--=================--
```

**Bloc à insérer à la place**

```ada
  end	TRAITER_ATTENTES;
	----------------



			--================--
	procedure		NOTER_SOUS_UNITE	( CORPS :TREE; SEM_DEB :INTEGER )
  is
--|	LOT 78 : SOUS-UNITE (CORPS PROPRE) COMPILEE APRES LE CORPS GENERIQUE QUI EN PORTE LA SOUCHE, DANS LA MEME
--|	COMPILATION : SES NOEUDS (SYNTAXIQUES, PUIS SEMANTIQUES) DEVIENNENT PROPRES AUX CORPS GENERIQUES ENGLOBANTS, ET
--|	ELLE EST GREFFEE A LA PLACE DE SA SOUCHE DANS LEURS COPIES.  LES INSTANCIATIONS QUI ATTENDAIENT UN CORPS DEVENU
--|	COMPLET SONT COPIEES (ca3011a)
    PREMIER		: constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) );
    TROUVE		: BOOLEAN;
    F		: ACCES_FICHE;
  begin
    if PREMIER.TY = DN_GENERIC_ID then								--| LOT 77 : CORPS DU GENERIQUE LUI-MEME
      return;
    end if;
    AJOUTER_AUX_FICHES( PREMIER, CLE( D( AS_SOURCE_NAME, CORPS ) ), CLE( CORPS ), FALSE, TROUVE );
    if TROUVE then
      AJOUTER_AUX_FICHES( PREMIER, SEM_DEB, MARQUE_ALLOCATION - 1, TRUE, TROUVE );
      GREFFES := new GREFFE'( PREMIER, CORPS, GREFFES );
      F := FICHES;
      while F /= null loop
	if not SOUCHES_MANQUANTES( D( SM_BODY, F.GENERIQUE ) ) then
	  TRAITER_ATTENTES( F );
	end if;
	F := F.SUIVANTE;
      end loop;
    end if;

  end	NOTER_SOUS_UNITE;
	--================--



			--======================--
	procedure		NOTER_SOUCHE_GENERIQUE	( GENERIC_ID :TREE )
  is
  begin
    SOUCHES := new SOUCHE_GENERIQUE'( GENERIC_ID, SOUCHES );						--| LOT 78

  end	NOTER_SOUCHE_GENERIQUE;
	--======================--
```

### NOTER_CORPS_CHARGES

**Ancre**

```ada
        ITEM := D( AS_SUBUNIT_BODY, CORPS );							--| (IDL-LIB_PHASE.CHARGER_SOUS_UNITES) : TOUTES
        if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )				--| SES PAGES LUI SONT PROPRES
          and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
        then
	  NOTER_UN_CORPS( UNITE, ITEM, INTEGER( UNITE.PG ) * 129,
			  ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
```

**Bloc à remplacer**

```ada
        end if;
```

**Bloc à insérer à la place**

```ada
	elsif ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY then			--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE,
	  declare										--| GREFFEE A LA PLACE DE SA SOUCHE
	    PREMIER	: constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) );
	    DEB	: constant INTEGER	:= INTEGER( UNITE.PG ) * 129;
	    FIN	: constant INTEGER	:= ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1;
	    TROUVE	: BOOLEAN;
	  begin
	    AJOUTER_AUX_FICHES( PREMIER, DEB, FIN, FALSE, TROUVE );
	    if TROUVE then
	      REMETTRE_A_ZERO_LE_CODAGE( UNITE, DEB, FIN );
	      GREFFES := new GREFFE'( PREMIER, ITEM, GREFFES );
	    end if;
	  end;
	end if;
```

### COPIER_CORPS_GENERIQUE

**Ancre**

```ada
    PARENT		: ACCES_HASH;
    ATT		: ACCES_ATTENTE;
  begin
    CHERCHER_FICHE( GENERIC_ID, FICHE, PARENT );							--| LOT 77 : AUSSI LA COPIE D'UN GENERIQUE
    NODE_HASH.PARENT := PARENT;									--| DECLARE DANS UNE INSTANCE

```

**Bloc à remplacer**

```ada
    if FICHE /= null then											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
```

**Bloc à insérer à la place**

```ada
    if FICHE /= null											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
      and then not SOUCHES_MANQUANTES( D( SM_BODY, FICHE.GENERIQUE ) )					--| LOT 78 : ET COMPLET
    then
```

### EXIGE_UN_CORPS

**Ancre**

```ada
			--------------
	function		EXIGE_UN_CORPS		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LOT 70 : UN SOUS-PROGRAMME GENERIQUE A TOUJOURS UN CORPS ; UN PAQUETAGE GENERIQUE EN DEMANDE UN S'IL DECLARE UN
--|	SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN GENERIQUE, OU UN PAQUETAGE QUI EN DEMANDE UN (LRM 7.1)
    SPEC		: constant TREE	:= D( SM_SPEC, GENERIC_ID );
```

**Bloc à insérer après l'ancre**

```ada
    SOUCHE		: ACCES_SOUCHE	:= SOUCHES;
```

### EXIGE_UN_CORPS (souche déclarée)

**Ancre**

```ada
    end	DECLS_EXIGENT;

  begin
    if SPEC.TY /= DN_PACKAGE_SPEC then
      return TRUE;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    while SOUCHE /= null loop									--| LOT 78 : CORPS FACULTATIF MAIS DECLARE
      if SOUCHE.GENERIQUE = GENERIC_ID then							--| (IS SEPARATE) : IL FAUT L'ATTENDRE
	return TRUE;										--| (ca2009c)
      end if;
      SOUCHE := SOUCHE.SUIVANTE;
    end loop;
```


## `idl-sem_phase-instant.adb`

### CONSTRUCT_INSTANCE_DECL

**Ancre**

```ada
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_CONSTANT_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME_S => MAKE_SOURCE_NAME_S (LX_SRCPOS => SRCPOS, LIST => SINGLETON (NEW_ID)), AS_TYPE_DEF => TREE_VOID, AS_EXP => ACTUAL_EXP);

      when DN_IN_OUT_ID =>
        SUBTYPE_NODE := D (SM_OBJ_TYPE, FORMAL_ID);
        SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
```

**Bloc à insérer après l'ancre**

```ada
        if ACTUAL_EXP /= TREE_VOID and then ACTUAL_EXP.TY in CLASS_EXP				--| LOT 78 (LRM 12.1.1) : LES CONTRAINTES SONT
          and then D (SM_EXP_TYPE, ACTUAL_EXP) /= TREE_VOID						--| CELLES DE L'ACTUEL (cc1111a)
        then
          SUBTYPE_NODE := D (SM_EXP_TYPE, ACTUAL_EXP);
        end if;
```


## `idl-sem_phase-nod_walk.adb`

### WALK (corps de sous-programme : souche générique)

**Ancre**

```ada
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	end if;
	LEAVE_BODY (SOURCE_DEF, S);
	if FIRST_NAME.TY = DN_GENERIC_ID and then BODY_NODE.TY /= DN_STUB then
	  D (SM_BODY, FIRST_NAME, NODE);						--| CORPS DU GENERIQUE, A COPIER PAR LES INSTANCIATIONS
	  GEN_SUBS.NOTER_CORPS_GENERIQUE (FIRST_NAME, NODE, MARQUE);
```

**Bloc à insérer après l'ancre**

```ada
	elsif FIRST_NAME.TY = DN_GENERIC_ID then
	  GEN_SUBS.NOTER_SOUCHE_GENERIQUE (FIRST_NAME);				--| LOT 78
```

### WALK (corps de paquetage : souche générique)

**Ancre**

```ada

	D (SM_FIRST, SOURCE_NAME, FIRST_NAME);
	D (SM_SPEC, SOURCE_NAME, D (SM_SPEC, FIRST_NAME));
	D (SM_UNIT_DESC, SOURCE_NAME, TREE_VOID);
	D (XD_REGION, SOURCE_NAME, D (XD_REGION, FIRST_NAME));
	if BODY_NODE.TY = DN_STUB then
```

**Bloc à remplacer**

```ada
	  null;
```

**Bloc à insérer à la place**

```ada
	  if FIRST_NAME.TY = DN_GENERIC_ID then
	    GEN_SUBS.NOTER_SOUCHE_GENERIQUE (FIRST_NAME);				--| LOT 78 : CORPS FACULTATIF DECLARE
	  end if;
```


## `idl-sem_phase.adb`

### Spécification de GEN_SUBS : INTERVALLE

**Ancre**

```ada

    NODE_HASH_SIZE		: constant	:= 131;
    type NODE_ARRAY_TYPE	is array( 0 .. INTEGER( NODE_HASH_SIZE - 1 ) ) of TREE;
    type INTERVALLE;
    type ACCES_INTERVALLE	is access INTERVALLE;
    type INTERVALLE	is record							--| LOT 77 : AUTRES NOEUDS PROPRES A UN CORPS GENERIQUE
```

**Bloc à remplacer**

```ada
			  DEB, FIN	: INTEGER;					--| (COPIE DIFFEREE D'UNE INSTANCIATION MODELE)
```

**Bloc à insérer à la place**

```ada
			  DEB, FIN	: INTEGER;					--| (COPIE DIFFEREE D'UNE INSTANCIATION MODELE ;
			  SEM		: BOOLEAN;					--| LOT 78 : SOUS-UNITE GREFFEE)  SEM : CLES DE PAGES SEMANTIQUES
```

### Spécification de GEN_SUBS : procédures du lot 78

**Ancre**

```ada
    procedure FORMELS_TYPES_A_L_ACTUEL	( DECL_S :TREE; NODE_HASH :in out NODE_HASH_TYPE );
    function  GENERIQUE_LOCAL		( GENERIC_ID :TREE ) return BOOLEAN;
    procedure NOTER_CORPS_CHARGES;									--| LOT 68 : CORPS GENERIQUES CHARGES PAR LIB_PHASE
    function  CORPS_CONNU		( GENERIC_ID :TREE ) return BOOLEAN;
    function  GENERIQUE_DE_BIBLIOTHEQUE	( GENERIC_ID :TREE ) return BOOLEAN;
    procedure SIGNALER_CORPS_ABSENTS;									--| LOT 70 : PLUS DE MODELE PARTAGE (LRM 10.3)
```

**Bloc à insérer après l'ancre**

```ada
    procedure NOTER_SOUCHE_GENERIQUE	( GENERIC_ID :TREE );						--| LOT 78 : CORPS GENERIQUE EN SOUCHE
    procedure NOTER_SOUS_UNITE	( CORPS :TREE; SEM_DEB :INTEGER );					--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE
    function  CHARGEE_POUR_COPIE	( UNITE :TREE ) return BOOLEAN;					--| LOT 78 : SOUS-UNITE .SUB D'UN CORPS GENERIQUE
```

### COMPILE_COMPILATION_UNIT (sous-unité)

**Ancre**

```ada
      H.LEX_LEVEL  := 2;
      H.IS_IN_SPEC := TRUE;
      H.IS_IN_BODY := FALSE;

      if  ALL_DECL.TY = DN_SUBUNIT  then
        ENTER_ANCESTOR_REGION( D( AS_NAME, ALL_DECL ), H );
```

**Bloc à remplacer**

```ada
        WALK_ITEM( D( AS_SUBUNIT_BODY, ALL_DECL ), H );
```

**Bloc à insérer à la place**

```ada
        declare
	MARQUE	: constant INTEGER	:= MARQUE_ALLOCATION;
        begin
	WALK_ITEM( D( AS_SUBUNIT_BODY, ALL_DECL ), H );
	GEN_SUBS.NOTER_SOUS_UNITE( D( AS_SUBUNIT_BODY, ALL_DECL ), MARQUE );			--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE
        end;
```

### CANCEL_TRANS_WITHS

**Ancre**

```ada
      ALL_DECL := D( AS_ALL_DECL, D( TW_COMP_UNIT, TRANS_WITH ) );
      if ALL_DECL.TY /= DN_SUBUNIT then
        UNIT_ID := D( AS_SOURCE_NAME, ALL_DECL );
        if UNIT_ID.TY in CLASS_UNIT_NAME and then D( SM_FIRST, UNIT_ID ) = UNIT_ID then
	DEF_UTIL.REMOVE_DEF_FROM_ENVIRONMENT( GET_DEF_FOR_ID( UNIT_ID ) );
        end if;
```

**Bloc à remplacer**

```ada
      else
```

**Bloc à insérer à la place**

```ada
      elsif  not GEN_SUBS.CHARGEE_POUR_COPIE( D( TW_COMP_UNIT, TRANS_WITH ) )  then		--| LOT 78 : PAS DE DEF (FIX_WITH)
```

