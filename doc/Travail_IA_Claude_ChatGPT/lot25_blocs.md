# Lot 25 — valeurs implicites des composants de record : variantes, composants records, allocateurs

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Trois fichiers : `src/expander/expander.adb` (spécifications), `expander-declarations.adb`, `expander-expressions.adb`.
Le patch `lot25.patch` s'applique sur l'état du lot 24 (`patch -p1`).

Contenu (note de conception : `conception_records_discriminants.md`, section « Lot 25 ») :
- `CODE_INIT_IMPLICITE (type record, variable contenant @données)` : valeurs implicites des composants d'un objet
  dont les discriminants sont posés. Le corps qui traitait un composant dans `COMPILE_RECORD_VAR` y passe tel quel
  (`INIT_UN`), l'adresse du composant étant prise dans la variable reçue ;
- variantes : seule la variante **choisie** est initialisée, par une cascade à l'exécution sur le discriminant
  gouvernant lu dans l'objet (choix par `BORNES_CHOIX`, exportée d'`EXPRESSIONS`) ; variantes imbriquées : récursion ;
- composant record sans valeur par défaut : discriminants de la contrainte (comme avant) **ou** discriminants par
  défaut, puis ses propres valeurs implicites (récursion sur une variable `__INIn`) ;
- l'objet record courant est restauré en sortie (récursion) ;
- `A_INIT_IMPLICITE` : rien n'est produit s'il n'y a rien à initialiser ;
- allocateurs `new R`, `new R (N)`, statiques et dynamiques : mêmes valeurs implicites (LRM 4.8).

Résultats : T1m 755 → 761 (gagnés c37217a c37217b c48004b c48004c c48004d c48005a ; 0 perdu). T2 758 → 764 (mêmes gagnés, 0 perdu).
Témoins tous verts, nouveaux témoins `defvar1.ada` et `defvar2.ada`. Point fixe T2 = T3 (T2 : 14 975 792 → 15 050 856 octets,
les records de TLALOC ayant des composants à valeurs par défaut sont désormais initialisés comme le veut la norme).

## `expander.adb`

### Spécification d'EXPRESSIONS, après CODE_DISCRETE_RANGE_BOUND : BORNES_CHOIX exportée

**Ancre**

```ada
    procedure CODE_ARRAY_OPERAND	( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE;
				  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );					--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
    function  IS_GENERIC_FORMAL_TYPE	( TYPE_DEFN	:TREE )		return BOOLEAN;
    function  IS_GENERIC_FORMAL_OBJECT  ( DEFN		:TREE )		return BOOLEAN;
    function  IS_GENERIC_FORMAL_SUBPROGRAM( ID		:TREE )		return BOOLEAN;
    procedure CODE_DISCRETE_RANGE_BOUND ( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN );
```

**Bloc à insérer après l'ancre**

```ada
    procedure BORNES_CHOIX		( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN );		--| bornes statiques d'un choix de variante (lot 24)
```

### Spécification de DECLARATIONS, après CODE_OBJET_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
```

**Bloc à insérer après l'ancre**

```ada
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
```


## `expander-declarations.adb`

### CODE_VC_NAME / COMPILE_RECORD_VAR : l'initialisation implicite devient un appel

**Ancre**

```ada
	end if;

				-- No explicit aggregate : initialize
				-- fields that have default values
				-- (objet record courant : un defaut peut lire un
				-- discriminant, LRM 3.7.1)
```

**Bloc à remplacer**

```ada
	CODI.POSER_REC_COURANT( LVL, VC_STR & "_disp" );
	declare
	  COMP_DECL_S	: SEQ_TYPE;
	  COMP_DECL	: TREE;
	begin
	  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then						-- base PRIVEE possible (derive d'un prive)
	    COMP_DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) ) );

	  else
	    COMP_DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, TYPE_SPEC ) ) );

	  end if;

	  while  not IS_EMPTY( COMP_DECL_S )  loop
	    POP( COMP_DECL_S, COMP_DECL );

	    if  COMP_DECL.TY /= DN_NULL_COMP_DECL  then

	    declare
	      COMP_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, COMP_DECL ) );
	      COMP_ID	: TREE;
	    begin
	      while  not IS_EMPTY( COMP_ID_S )  loop
	        POP( COMP_ID_S, COMP_ID );
	        declare
		FIELD_INIT	: TREE		:= D( SM_INIT_EXP, COMP_ID );
		COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
		COMP_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        begin
		if  FIELD_INIT /= TREE_VOID  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
		  PUT( tab & "LIVA " & LVL_STR & ", " );						--| @descripteur dans l'objet
		  CODI.REGIONS_PATH( VC_NAME );
		  PUT( VC_STR & "_disp, " );
		  CODI.REGIONS_PATH( TYPE_NAME );
		  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		  EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );

		elsif  FIELD_INIT /= TREE_VOID  then

		  if  FIELD_INIT.TY = DN_AGGREGATE  then						-- composant composite : descente recursive
		    if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
		      PUT_LINE( "; COMPILE_RECORD_VAR : composant composite d'un record represente non gere" );
		      raise PROGRAM_ERROR;
		    end if;
		    PUT( tab & "LIVA " & LVL_STR & ", " );
		    CODI.REGIONS_PATH( VC_NAME );
		    PUT( VC_STR & "_disp, " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TYPE_NAME_STR & "."
		      & COMP_STR );
		    EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );					-- l'adresse du champ est sur la pile, CODE_AGGREGATE la consomme

		  else										-- composant scalaire : store direct
		    if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
		      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VC_STR & "_disp" );	-- @data du record
		      REPRESENTED_ITEMS.CODE_STORE_REP_COMPONENT( COMP_ID, FIELD_INIT );

		    else
		      PUT( tab & "LIVA " & LVL_STR & ", " );
		      CODI.REGIONS_PATH( VC_NAME );
		      PUT( VC_STR & "_disp, " );
		      CODI.REGIONS_PATH( TYPE_NAME );
		      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		      EXPRESSIONS.CODE_EXP( FIELD_INIT );
		      EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( COMP_TYPE ) );		-- LRM 3.2.1 : defaut dans le sous-type du composant
		      PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );
		    end if;
		  end if;

		elsif  CODI.FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_CONSTRAINED_RECORD
		  and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
		then
				-- Composant record CONTRAINT sans defaut : ses discriminants
				-- sont ceux de la contrainte (LRM 3.7.2), evalues avec l'objet
				-- englobant comme objet courant, controles contre leur sous-type.
		  declare
		    C_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
		    C_BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
		    C_BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, C_BASE );
		    C_BASE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, C_BASE_NAME ) );
		    C_EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
		    C_EXP		: TREE;
		    C_DECL_S	: SEQ_TYPE;
		    C_DECL	: TREE;
		  begin
		    if  C_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )  then
		      C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
		      while  not IS_EMPTY( C_DECL_S )  loop
		        POP( C_DECL_S, C_DECL );
		        declare
			C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
			C_ID	: TREE;
		        begin
			while  not IS_EMPTY( C_ID_S )  and then  not IS_EMPTY( C_EXP_S )  loop
			  POP( C_ID_S, C_ID );
			  POP( C_EXP_S, C_EXP );
			  PUT( tab & "LIVA " & LVL_STR & ", " );				-- @composant
			  CODI.REGIONS_PATH( VC_NAME );
			  PUT( VC_STR & "_disp, " );
			  CODI.REGIONS_PATH( TYPE_NAME );
			  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
			  PUT( tab & "LI" & tab );						-- + deplacement du discriminant
			  CODI.REGIONS_PATH( C_BASE_NAME );
			  PUT_LINE( C_BASE_STR & "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
			  PUT_LINE( tab & "ADD" );
			  EXPRESSIONS.CODE_EXP( C_EXP );
			  EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
			  PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
			end loop;
		        end;
		      end loop;
		    end if;
		  end;

		end if;
	        end;
	      end loop;
	    end;
	    end if;
	  end loop;
	end;
	CODI.OTER_REC_COURANT;
```

**Bloc à insérer à la place**

```ada
	CODE_INIT_IMPLICITE( TYPE_SPEC, VC_STR & "_disp" );						--| lot 25 : variantes, composants records
```

### Fin du corps de DECLARATIONS, après CODE_OBJET_DYNAMIQUE : A_INIT_IMPLICITE et CODE_INIT_IMPLICITE

**Ancre**

```ada
    PUT_LINE( tab & "BLKMOV" );

  end	CODE_OBJET_DYNAMIQUE;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------
  function		A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN
  is			----------------
	-- Lot 25 : vrai si un objet du type record REC_TYPE recoit une valeur implicite
	-- (LRM 3.2.1) dans un composant, variantes comprises : valeur par defaut, ou
	-- composant record dont les discriminants sont a poser ou qui en recoit lui-meme.
    BASE		: TREE		:= FULL_TYPE_VIEW( REC_TYPE );

		-----------
    function	LISTE_A_INIT	( CL :TREE )		return BOOLEAN
    is		-----------
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
      V_S	: SEQ_TYPE;
      V_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return FALSE;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	declare
	  I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	  I	: TREE;
	  CT	: TREE;
	begin
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  D( SM_INIT_EXP, I ) /= TREE_VOID  then
	      return TRUE;
	    end if;
	    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, I ) );
	    if  CT.TY = DN_CONSTRAINED_RECORD  then						-- discriminants a poser
	      return TRUE;
	    elsif  CT.TY = DN_RECORD  then
	      if  not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, CT ) ) )			-- discriminants par defaut
	        or else  A_INIT_IMPLICITE( CT )
	      then
	        return TRUE;
	      end if;
	    end if;
	  end loop;
	end;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return FALSE;
      end if;
      V_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( V_S )  loop
        POP( V_S, V_E );
        if  V_E.TY = DN_VARIANT  and then  LISTE_A_INIT( D( AS_COMP_LIST, V_E ) )  then
	return TRUE;
        end if;
      end loop;
      return FALSE;
    end	LISTE_A_INIT;
	-----------

  begin
    if  BASE.TY = DN_CONSTRAINED_RECORD  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE ) );
    end if;
    if  BASE.TY /= DN_RECORD  then
      return FALSE;
    end if;
    return  LISTE_A_INIT( D( SM_COMP_LIST, BASE ) );
  end	A_INIT_IMPLICITE;
	----------------


			------------------
  procedure		CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING )
  is			------------------
	-- Lot 25 (LRM 3.2.1, 3.7.2) : valeurs implicites des composants d'un objet record
	-- dont l'adresse des donnees est dans la variable de cadre OBJ_VAR (niveau courant)
	-- et dont les discriminants sont deja poses.  Commun a l'objet declare, a l'objet
	-- alloue (new R) et au composant record d'un record (recursion).
	--   - composants de la liste, puis ceux de la variante CHOISIE d'apres le
	--     discriminant gouvernant lu DANS L'OBJET (cascade a l'execution, choix
	--     statiques par EXPRESSIONS.BORNES_CHOIX ; variantes imbriquees : recursion) ;
	--     les autres variantes ne sont pas evaluees ;
	--   - composant avec defaut : sa valeur ; composant record sans defaut : ses
	--     discriminants (contrainte, ou defauts), puis ses propres valeurs implicites.
	-- L'objet record courant (lecture d'un discriminant dans un defaut) est OBJ_VAR
	-- pendant le parcours ; celui de l'appelant est restaure en sortie.
    LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
    LVL_STR	:constant STRING	:= IMAGE( LVL );
    REC_BASE	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    SAUVE_NOM	:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
    SAUVE_LVL	:constant LEVEL_NUM	:= CODI.REC_COURANT_LVL;

		-------------
    procedure	ADR_COMPOSANT	( COMP_STR :STRING )						--| empile @objet.composant
    is		-------------
    begin
      PUT( tab & "LIVA " & LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, REC_BASE ) );
      PUT_LINE( TYPE_INFO_STR( REC_BASE ) & "." & COMP_STR );
    end	ADR_COMPOSANT;
	-------------

		-------
    procedure	INIT_UN		( COMP_ID :TREE )						--| valeur implicite d'UN composant
    is		-------
      FIELD_INIT	: TREE		:= D( SM_INIT_EXP, COMP_ID );
      COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
      C_TYPE	: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
    begin
      if  FIELD_INIT /= TREE_VOID  and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
        ADR_COMPOSANT( COMP_STR );								--| @descripteur dans l'objet
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );

      elsif  FIELD_INIT /= TREE_VOID  then

        if  FIELD_INIT.TY = DN_AGGREGATE  then							-- composant composite : descente recursive
	if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	  PUT_LINE( "; CODE_INIT_IMPLICITE : composant composite d'un record represente non gere" );
	  raise PROGRAM_ERROR;
	end if;
	ADR_COMPOSANT( COMP_STR );
	EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );					-- l'adresse du champ est sur la pile, CODE_AGGREGATE la consomme

        else										-- composant scalaire : store direct
	if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & OBJ_VAR );				-- @data du record
	  REPRESENTED_ITEMS.CODE_STORE_REP_COMPONENT( COMP_ID, FIELD_INIT );
	else
	  ADR_COMPOSANT( COMP_STR );
	  EXPRESSIONS.CODE_EXP( FIELD_INIT );
	  EXPRESSIONS.CODE_RANGE_CHECK( C_TYPE );						-- LRM 3.2.1 : defaut dans le sous-type du composant
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );
	end if;
        end if;

      elsif  ( C_TYPE.TY = DN_CONSTRAINED_RECORD  or else  C_TYPE.TY = DN_RECORD )
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
      then
			-- Composant record sans defaut : ses discriminants sont ceux de la
			-- contrainte (LRM 3.7.2), evalues avec l'objet englobant comme objet
			-- courant, ou ses defauts (type a defauts, LRM 3.7.1) ; controles
			-- contre leur sous-type.  Puis ses propres valeurs implicites.
        declare
	C_BASE	: TREE		:= C_TYPE;
	C_EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
	CONTRAINT	: BOOLEAN		:= C_TYPE.TY = DN_CONSTRAINED_RECORD;
	C_EXP	: TREE;
	C_DECL_S	: SEQ_TYPE;
	C_DECL	: TREE;
        begin
	if  CONTRAINT  then
	  C_BASE  := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
	  C_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
	end if;
	if  C_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
	  and then  ( CONTRAINT  or else  not EST_RECORD_DYNAMIQUE( C_BASE ) )
	then
	  C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
	  while  not IS_EMPTY( C_DECL_S )  loop
	    POP( C_DECL_S, C_DECL );
	    declare
	      C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
	      C_ID	: TREE;
	    begin
	      while  not IS_EMPTY( C_ID_S )  loop
	        POP( C_ID_S, C_ID );
	        C_EXP := TREE_VOID;
	        if  CONTRAINT  then
		if  not IS_EMPTY( C_EXP_S )  then  POP( C_EXP_S, C_EXP );  end if;
	        else
		C_EXP := D( SM_INIT_EXP, C_ID );					-- defaut (3.7.1)
	        end if;
	        if  C_EXP /= TREE_VOID  and then  C_EXP /= TREE_NIL  then
		ADR_COMPOSANT( COMP_STR );						-- @composant
		PUT( tab & "LI" & tab );						-- + deplacement du discriminant
		REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, C_BASE ) ) )
			& "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
		PUT_LINE( tab & "ADD" );
		if  CONTRAINT  then
		  EXPRESSIONS.CODE_EXP( C_EXP );
		else
		  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );
		end if;
		EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
		PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
	        end if;
	      end loop;
	    end;
	  end loop;

	  if  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
	    declare
	      C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	    begin
	      PUT_LINE( "VAR " & C_OBJ & ", Q" );						-- @donnees du composant
	      ADR_COMPOSANT( COMP_STR );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	      CODE_INIT_IMPLICITE( C_TYPE, C_OBJ );
	    end;
	  end if;
	end if;
        end;
      end if;
    end	INIT_UN;
	-------

		----------
    procedure	INIT_LISTE	( CL :TREE )
    is		----------
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return;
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
	    INIT_UN( I );
	  end loop;
	end;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return;
      end if;
      declare
        GOV_ID	: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
        GOV_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GOV_ID ) );
        LBL_DONE	:constant STRING	:= NEW_LABEL;
        VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
        VAR_E	: TREE;

		-----
        procedure	DISCR								--| discriminant gouvernant de l'objet
        is		-----
        begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, GOV_ID ) ) & tab & LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, REC_BASE ) );
	PUT_LINE( TYPE_INFO_STR( REC_BASE ) & "." & GOV_STR );
        end	DISCR;
	-----

      begin
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  then
	  declare
	    LBL_NEXT	:constant STRING	:= NEW_LABEL;
	    CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, VAR_E ) );
	    CH		: TREE;
	    IS_OTHERS	: BOOLEAN		:= FALSE;
	    N_TESTS	: NATURAL		:= 0;
	    LO, HI_B	: INTEGER;
	    OK		: BOOLEAN;
	  begin
	    while  not IS_EMPTY( CHOICES )  loop
	      POP( CHOICES, CH );
	      if  CH.TY = DN_CHOICE_OTHERS  then
	        IS_OTHERS := TRUE;
	      else
	        EXPRESSIONS.BORNES_CHOIX( CH, LO, HI_B, OK );
	        if  not OK  then
		TROU( "CODE_INIT_IMPLICITE choix de variante non statique", CH );
	        end if;
	        if  LO = HI_B  then
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
		PUT_LINE( tab & "CEQ" );
	        else
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
		PUT_LINE( tab & "CLT" );							-- d < lo
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( HI_B ) );
		PUT_LINE( tab & "CGT" );							-- d > hi
		PUT_LINE( tab & "OU" );
		PUT_LINE( tab & "LI" & tab & "1" );
		PUT_LINE( tab & "OUX" );							-- dans l'intervalle
	        end if;
	        N_TESTS := N_TESTS + 1;
	        if  N_TESTS >= 2  then
		PUT_LINE( tab & "OU" );							-- choix multiples : A | B
	        end if;
	      end if;
	    end loop;
	    if  not IS_OTHERS  then
	      PUT_LINE( tab & "BF" & tab & LBL_NEXT );
	    end if;
	    INIT_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    PUT_LINE( tab & "BRA" & tab & LBL_DONE );
	    if  not IS_OTHERS  then
	      PUT_LINE( LBL_NEXT & ':' );
	    end if;
	  end;
	end if;
        end loop;
        PUT_LINE( LBL_DONE & ':' );
      end;
    end	INIT_LISTE;
	----------

  begin
    if  REC_BASE.TY = DN_CONSTRAINED_RECORD  then						-- base PRIVEE possible (derive d'un prive)
      REC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, REC_BASE ) );
    end if;
    if  REC_BASE.TY /= DN_RECORD  or else  not A_INIT_IMPLICITE( REC_BASE )  then
      return;
    end if;
    POSER_REC_COURANT( LVL, OBJ_VAR );
    INIT_LISTE( D( SM_COMP_LIST, REC_BASE ) );
    if  SAUVE_NOM'LENGTH > 0  then
      POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );
    else
      OTER_REC_COURANT;
    end if;
  end	CODE_INIT_IMPLICITE;
	------------------

```


## `expander-expressions.adb`

### CODE_SUBTYPE_ALLOCATOR, objet dynamique (option B)

**Ancre**

```ada
      ALLOUER_EN_TETE_CONTRAINT( DESIG_TYPE, TABLEAU_DESIGNE( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) ) );
      return;
    end if;

    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then
			--| Option B : new R ( D ) -> objet neuf sur le TAS ; new R (type a
```

**Bloc à remplacer**

```ada
			--| defauts) -> discriminants par defaut (liste vide).  Les composants
			--| ne sont pas initialises (comme le chemin statique).
      if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) ),
				     SUR_LE_TAS => TRUE );
      else
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => TRUE );
      end if;
      return;
    end if;

    if  DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Record statique : bloc de .size (base), puis DISCRIMINANTS
			--| (LRM 4.8) : ceux de la contrainte (new R (3)), sinon les
			--| defauts (new R).  Les autres composants ne sont pas initialises
			--| (dette : valeurs par defaut des composants d'un objet alloue).
```

**Bloc à insérer à la place**

```ada
			--| defauts) -> discriminants par defaut (liste vide), puis valeurs
			--| implicites des composants (lot 25).
      if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) ),
				     SUR_LE_TAS => TRUE );
      else
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => TRUE );
      end if;
      if  DECLARATIONS.A_INIT_IMPLICITE( DESIG_TYPE )  then					--| lot 25 : valeurs implicites (LRM 4.8)
        declare
          OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
        begin
          PUT_LINE( "VAR " & OBJ & ", Q" );
          PUT_LINE( tab & "DUP" );								-- @objet (reste : valeur d'acces)
          PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
          DECLARATIONS.CODE_INIT_IMPLICITE( DESIG_TYPE, OBJ );
        end;
      end if;
      return;
    end if;

    if  DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Record statique : bloc de .size (base), puis DISCRIMINANTS
			--| (LRM 4.8) : ceux de la contrainte (new R (3)), sinon les
			--| defauts (new R), puis valeurs implicites des composants (lot 25).
```

### CODE_SUBTYPE_ALLOCATOR, record statique

**Ancre**

```ada
	      CODE_VALEUR_DISCRIMINANT( DESIG_TYPE, TREE_VOID, ID, EXP );
	      CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
	      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
	    end if;
	  end loop;
	end loop;
```

**Bloc à insérer après l'ancre**

```ada
	if  DECLARATIONS.A_INIT_IMPLICITE( DESIG_TYPE )  then					--| lot 25 : valeurs implicites (LRM 4.8)
	  declare
	    OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & OBJ & ", Q" );
	    PUT_LINE( tab & "DUP" );								-- @objet (reste : valeur d'acces)
	    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	    DECLARATIONS.CODE_INIT_IMPLICITE( DESIG_TYPE, OBJ );
	  end;
	end if;
```

