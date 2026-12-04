# Lot 86 : symboles introuvables, accès nul, discriminants

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### COMPILE_RECORD_VAR (objet dynamique)

**Ancre**

```ada
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );					-- @data source (regle n 112)
```

**Bloc à insérer après l'ancre**

```ada
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| lot 86 (LRM 3.2.1, 3.7.2)
```

### COMPILE_RECORD_VAR (objet statique)

**Ancre**

```ada
			--| nue : le La lisait un data comme un data_ptr, la VALEUR 32 bits
			--| du TREE devenait l adresse source du BLKMOV (T_TAIL =
			--| [DN_ROOT,P0,L0], puis CONSTRAINT_ERROR au check de gamme
			--| CUR_VP := T.PG dans DABS). Regle unique n 112 :
			--| CODE_COMPOSITE_DATA_ADDRESS discrimine le La par producteur.
	EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );	     -- @SRC = @data source
```

**Bloc à insérer après l'ancre**

```ada
	EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| lot 86 (LRM 3.2.1, 3.7.2) : objet contraint
```

### CODE_PACKAGE_DECL (CAS_NORMAL)

**Ancre**

```ada
  is			---------------------

    PACK_ID		: TREE			:= D( AS_SOURCE_NAME, PACKAGE_DECL );
    PACK_NAME		:constant STRING		:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    UNIT_KIND		: TREE			:= D( AS_UNIT_KIND, PACKAGE_DECL );
    SAVE_NO_SUB_PARAM	: BOOLEAN			:= CODI.NO_SUBP_PARAMS;
```

**Bloc à remplacer**

```ada
    CAS_NORMAL		: BOOLEAN			:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
```

**Bloc à insérer à la place**

```ada
    CAS_NORMAL		: BOOLEAN			:= not EST_STANDARD_PREDEFINI( PACK_ID );		--| lot 86
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED -> NAME_DN_USED_OBJECT_ID

**Ancre**

```ada

	  end	INDEX;
		-----
	  begin
	-- Charge la valeur access : @data du tableau désigné.
	    CODE_EXP( NAME );
```

**Bloc à insérer après l'ancre**

```ada
	    CONTROLE_ACCES_NUL;										--| lot 86 (LRM 4.1)
```


## `expander-expressions-controles.adb`

### CODE_RECORD_CONSTRAINT_CHECK (nouvelle procédure, avant CODE_ACCESS_CONSTRAINT_CHECK)

**Ancre**

```ada
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, PROPRIO ) ) & ".__D_" & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
    end;
  end	CODE_VALEUR_DISCRIMINANT;
	------------------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------------
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE )
  is			----------------------------
	--| Lot 86 (LRM 3.7.2, 4.6, 4.7, 3.2.1) : la valeur record dont l'@doublet est au SOMMET de
	--| pile (il y RESTE) doit satisfaire le sous-type record contraint TYPE_SPEC : ses
	--| discriminants egalent ceux de la contrainte (valeurs elaborees du proprietaire),
	--| sinon CONSTRAINT_ERROR.  Meme motif que CODE_ACCESS_CONSTRAINT_CHECK, sans le cas null.
    C		: TREE		:= TYPE_SPEC;
    BASE_REC	: TREE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  C = TREE_VOID  then
      return;
    end if;
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      C := FULL_TYPE_VIEW( C );
    end if;
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
      return;
    end if;

    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      OBJ	:constant STRING	:= "__RCC" & NEW_LABEL;
      EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
      EXP	: TREE;
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
    begin
      PUT_LINE( "VAR " & OBJ & ", Q" );
      PUT_LINE( tab & "DUP" );
      if  not DONNEES  then
        PUT_LINE( tab & "LA" );									-- @doublet -> @donnees
      end if;
      PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end;
  end	CODE_RECORD_CONSTRAINT_CHECK;
	----------------------------


```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION (cible record)

**Ancre**

```ada
        when DN_RECORD | DN_CONSTRAINED_RECORD =>
			--| INTENTIONNEL (chantier C1, recensement auto-compilation du
			--| 28/07 -- 59 traversees ; set_util, sets prives derives) :
			--| conversion entre type DERIVE et parent, LRM 4.6 -- MEME
			--| representation, identite sur l'@doublet deja empile par
			--| CODE_EXP.  CODE_RANGE_CHECK aval : no-op (garde scalaire).
```

**Bloc à remplacer**

```ada
	null;											--| INTENTIONNEL (cf. ci-dessus)
```

**Bloc à insérer à la place**

```ada
	CODE_RECORD_CONSTRAINT_CHECK( D( SM_EXP_TYPE, CONVERSION ) );				--| lot 86 : cible contrainte (LRM 4.6)
```

### CODE_QUALIFIED

**Ancre**

```ada
        end;

      -- Expression qualifiee dynamique : generer le code de l'expression
      else
        CODE_EXP( SRC_EXP );
        CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );							-- E-D5 : gamme du sous-type qualifie (4.7)
```

**Bloc à insérer après l'ancre**

```ada
        if  CODI.VUE_COMPLETE( D( SM_EXP_TYPE, SRC_EXP ) ).TY = DN_RECORD					--| lot 86 : T'(X), T record contraint
	or else  CODI.VUE_COMPLETE( D( SM_EXP_TYPE, SRC_EXP ) ).TY = DN_CONSTRAINED_RECORD
        then
	CODE_RECORD_CONSTRAINT_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
        end if;
```


## `expander-expressions.adb`

### CONTROLE_ACCES_NUL (nouvelle procédure, en tête du corps d'EXPRESSIONS)

**Ancre**

```ada
	-- Outils de tableaux du noyau, employes aussi par les sous-unites.
  function  PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE;
  procedure CHAMP_EN_TETE		( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING );
  function  CODE_INFO_ACCES		( ACC_EXP :TREE )				return LABEL_TYPE;
  function  COMP_SIZE_BITS		( T :TREE )					return INTEGER;		--| lot 53 : visible de CODE_INDEXED

```

**Bloc à insérer après l'ancre**

```ada
			-----------------
  procedure		CONTROLE_ACCES_NUL						--| lot 86 (LRM 4.1, 4.1.3) : la valeur
  is			-----------------						--| d'acces en sommet de pile va etre
  begin												--| dereferencee : CONSTRAINT_ERROR si null
    if  CODI.CHECKS_ENABLED  then
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "0" );								-- 64 bits : BT ne teste que l'octet bas
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end if;
  end	CONTROLE_ACCES_NUL;
	-----------------

```

### spécification de CONTROLES

**Ancre**

```ada
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );
    procedure ELABORER_DISCRIMINANTS	( C :TREE );
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );
```

### CODE_RECORD_CONSTRAINT_CHECK (point d'entrée)

**Ancre**

```ada
  procedure		CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE )
  is			------------------------
  begin
    CONTROLES.CODE_VALEUR_DISCRIMINANT( C, ACCES, DISCR_ID, EXP );
  end	CODE_VALEUR_DISCRIMINANT;

```

**Bloc à insérer après l'ancre**

```ada
			----------------------------
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE )
  is			----------------------------
  begin
    CONTROLES.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES );
  end	CODE_RECORD_CONSTRAINT_CHECK;

```

### CODE_SELECTED -> PROCESS_DESIGNATOR (P.C, P objet d'accès)

**Ancre**

```ada
	      PUT( tab & "LIVA " );
	    end	if;
	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

```

**Bloc à insérer après l'ancre**

```ada
	  elsif  CODI.CHECKS_ENABLED
	    and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )
	  then										--| lot 86 : P.C, P objet d'acces :
	    PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );	--| valeur de P, controlee non nulle
	    REGIONS_PATH( D( SM_DEFN, NAME ) );						--| (LRM 4.1.3), puis le composant
	    PUT_LINE( PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_disp" );
	    CONTROLE_ACCES_NUL;
	    if	( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & ", " );
	    else
	      PUT( tab & "LVA" & tab & ", " );
	    end	if;
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

```

### CODE_SELECTED -> RECURSE_SELECTED (X.H.C, A (I).C, Z.ALL.C)

**Ancre**

```ada

      if  NAME.TY = DN_SELECTED  then
        if  not IS_SOURCE
	and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )
        then											--| lot 79 : X.H.C en contexte adresse, H d'acces :
	CODE_SELECTED( NAME );									--| la VALEUR de H, @donnees de l'objet designe
```

**Bloc à remplacer**

```ada
        else											--| (dereference implicite, 4.1.3) ; RECURSE en
	RECURSE_SELECTED( NAME ) ;								--| laissait l'@ du slot H (X.H.A (I) : accsel1)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_INDEXED  then
        CODE_INDEXED( NAME ) ;
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| A(I).C, composant d'acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_ALL  then
        CODE_OBJECT_ADDRESS( NAME );
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| Z.all.C, Z.all lui-meme acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
```

**Bloc à insérer à la place**

```ada
	CONTROLE_ACCES_NUL;									--| lot 86
        else											--| (dereference implicite, 4.1.3) ; RECURSE en
	RECURSE_SELECTED( NAME ) ;								--| laissait l'@ du slot H (X.H.A (I) : accsel1)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_INDEXED  then
        CODE_INDEXED( NAME ) ;
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| A(I).C, composant d'acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
	CONTROLE_ACCES_NUL;									--| lot 86
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_ALL  then
        CODE_OBJECT_ADDRESS( NAME );
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| Z.all.C, Z.all lui-meme acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
	CONTROLE_ACCES_NUL;									--| lot 86
```

### CODE_SELECTED -> RECURSE_SELECTED (F (...).C)

**Ancre**

```ada
	  CODE_EXP( NAME );					-- appel : laisse @doublet resultat anonyme
	  PUT_LINE( tab & "LA" );				-- @doublet -> data_ptr (pilier 3.7)
	  PROCESS_DESIGNATOR;

	elsif  CODI.EST_ACCES( RET_TS )  then			--| F(...).C, retour d'acces : la valeur
	  CODE_EXP( NAME );					--| EST l'@donnees du record designe
```

**Bloc à insérer après l'ancre**

```ada
	  CONTROLE_ACCES_NUL;					--| lot 86
```

### CODE_OBJECT_ADDRESS (DN_ALL)

**Ancre**

```ada
      -- Pour un calcul d'adresse d'objet, on conserve seulement @data_slice.
      CODE_SLICE( NAME, IS_DESTINATION => TRUE );
      PUT_LINE( tab & "DROP" );

    when DN_ALL =>
      CODE_EXP( D( AS_NAME, NAME ) );							-- valeur access = @objet designe
```

**Bloc à insérer après l'ancre**

```ada
      CONTROLE_ACCES_NUL;									--| lot 86
```


## `expander-structures.adb`

### DEFINIR_UNITE_SANS_CODE

**Ancre**

```ada
		--| instances copient le .BDY) ; son .FINC definit tout de meme le nom de l'unite,
		--| que la garde "if ~ definite <unite>" des inclusions attend (le corps qui withe
		--| sa propre specification, ca1106a, s'inclurait sinon lui-meme).
		--| Lot 69 : seulement pour une unite de bibliotheque, pas pour un generique d'un paquetage.
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
```

**Bloc à remplacer**

```ada
    if  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, GENERIC_ID ) ) ) = "STANDARD"  then
```

**Bloc à insérer à la place**

```ada
    if  EST_STANDARD_PREDEFINI( D( XD_REGION, GENERIC_ID ) )  then					--| lot 86
```

### CODE_PACKAGE_BODY (CAS_NORMAL)

**Ancre**

```ada
  is			-----------------

    PACK_ID	: TREE		:= D( AS_SOURCE_NAME, PACKAGE_BODY );
    PACK_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    PACK_DEF	: TREE		:= D( SM_FIRST, PACK_ID );
    PACK_BODY	: TREE		:= D( AS_BODY, PACKAGE_BODY );
```

**Bloc à remplacer**

```ada
    CAS_NORMAL	: BOOLEAN		:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
```

**Bloc à insérer à la place**

```ada
    CAS_NORMAL	: BOOLEAN		:= not EST_STANDARD_PREDEFINI( PACK_ID );			--| lot 86
```

### CODE_PACKAGE_BODY (paquetage de bibliothèque)

**Ancre**

```ada
--  Si la spec du package a déjà été émise par CODE_PACKAGE_DECL
--  dans la même unité / le même bloc, ne pas la réémettre dans le body.
--  Le body ne doit coder ici que ses déclarations propres.
      if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
```

**Bloc à remplacer**

```ada
	or else  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, PACK_ID ) ) ) = "STANDARD" )			-- Package librairie
```

**Bloc à insérer à la place**

```ada
	or else  EST_STANDARD_PREDEFINI( D( XD_REGION, PACK_ID ) ) )					-- Package librairie (lot 86)
```


## `expander-utils.adb`

### EST_STANDARD_PREDEFINI (nouvelle fonction, avant DRAPEAU_ELABORATION)

**Ancre**

```ada
    end if;

  end	TYPE_INFO_STR;
	-------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------
  function		  EST_STANDARD_PREDEFINI	( R : TREE )	return BOOLEAN
  is			----------------------
	--| Lot 86 : un paquetage nomme STANDARD declare par l'utilisateur (c86003a) n'est pas la
	--| racine : le STANDARD predefini est sans region (fix_pre : REGION => TREE_VOID), ou a pour
	--| region _STANDRD, lui-meme sans region.
    function	NOM_STANDARD	( X : TREE )	return BOOLEAN
    is
    begin
      return  X /= TREE_VOID  and then  X.TY = DN_PACKAGE_ID
        and then  ( PRINT_NAME( D( LX_SYMREP, X ) ) = "STANDARD"  or else  PRINT_NAME( D( LX_SYMREP, X ) ) = "_STANDRD" );
    end	NOM_STANDARD;
  begin
    if  not NOM_STANDARD( R )  then
      return  FALSE;
    end if;
    return  D( XD_REGION, R ) = TREE_VOID
      or else  ( NOM_STANDARD( D( XD_REGION, R ) )  and then  D( XD_REGION, D( XD_REGION, R ) ) = TREE_VOID );
  end	  EST_STANDARD_PREDEFINI;
	----------------------


```

### DRAPEAU_ELABORATION

**Ancre**

```ada
    if  D( SM_UNIT_DESC, DECL ).TY = DN_INSTANTIATION						--| instance (corps copie, sans declaration
      or else  D( SM_UNIT_DESC, DECL ).TY = DN_RENAMES_UNIT						--| codee) ; renommage (pas de corps)
    then
      return  "";
    end if;
    REGION := D( XD_REGION, DECL );
```

**Bloc à remplacer**

```ada
    if  REGION = TREE_VOID
      or else  ( REGION.TY = DN_PACKAGE_ID
	       and then  ( PRINT_NAME( D( LX_SYMREP, REGION ) ) = "STANDARD"
		         or else  PRINT_NAME( D( LX_SYMREP, REGION ) ) = "_STANDRD" ) )
```

**Bloc à insérer à la place**

```ada
    if  REGION = TREE_VOID  or else  EST_STANDARD_PREDEFINI( REGION )
```

### REGIONS_PATH

**Ancre**

```ada
  is			----------------

    REGION	: TREE		:= D( XD_REGION, ID );
    RGN_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, REGION ) ) );

  begin
```

**Bloc à remplacer**

```ada
    if  RGN_NAME = "STANDARD"  or  RGN_NAME = "_STANDRD" then
```

**Bloc à insérer à la place**

```ada
    if  EST_STANDARD_PREDEFINI( REGION )  then							--| lot 86 : pas un STANDARD utilisateur
```

### INSTANCE_COPIEE -> EST_STANDARD

**Ancre**

```ada
		--| machine sur le GFP, lot 70) et UNCHECKED_*.
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );

    function	EST_STANDARD	( R :TREE ) return BOOLEAN is
    begin
```

**Bloc à remplacer**

```ada
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
```

**Bloc à insérer à la place**

```ada
      return  EST_STANDARD_PREDEFINI( R );								--| lot 86
```


## `expander.adb`

### spécification de CODI

**Ancre**

```ada
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
    function  SUFFIXE_PORTEUR		( T : TREE )			return STRING;			--| lot 82 : "__desig", "__comp" ou ""
    function  DRAPEAU_ELABORATION	( DECL : TREE )			return STRING;			--| lot 85 : "<SOUS-PROG>_Ln__elab" ou "" (LRM 3.9)
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_STANDARD_PREDEFINI	( R : TREE )			return BOOLEAN;			--| lot 86 : le STANDARD predefini, pas un
															--| paquetage utilisateur nomme STANDARD
```

### spécification d'EXPRESSIONS

**Ancre**

```ada
					  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );--| lot 28
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
															--| discriminants = ceux de la contrainte
```


## `target_code-passes.adb`

### P2_LAYOUT (DIFFEREES, EST_NOM)

**Ancre**

```ada

  procedure		P2_LAYOUT		( FROM, TO :IR.ELT_ID )
  is
    S0			: constant SYMBOLS.SCOPE_ID	:= SYMBOLS.CURRENT_SCOPE;
    FRAME0		: BOOLEAN			:= FALSE;						--| "VARzone::" vu : frame de niveau 0 ouvert
    REOPENED		: BOOLEAN			:= FALSE;						--| "virtual VARzone" en cours (X = $)
```

**Bloc à insérer après l'ancre**

```ada
    DIFFEREES		: array ( 1 .. 4096 ) of IR.ELT_ID;							--| lot 86 : "X = A.B.C" dont la cible est
    NB_DIFF		: NATURAL			:= 0;							--| definie plus loin (sous-type d'un prive
													--| avant sa vue complete), resolus en fin de P2

		-------
    function	EST_NOM	( T :STRING )	return BOOLEAN						--| lot 86 : nom pointe nu (alias)
    is		-------
    begin
      if  T'LENGTH = 0  or else  T( T'FIRST ) in '0' .. '9'  then
        return  FALSE;
      end if;
      for  I in T'RANGE  loop
        if  not ( T( I ) in 'A' .. 'Z'  or else  T( I ) in 'a' .. 'z'  or else  T( I ) in '0' .. '9'
		or else  T( I ) = '_'  or else  T( I ) = '.' )
        then
	return  FALSE;
        end if;
      end loop;
      return  TRUE;
    end	EST_NOM;
	-------
```

### P2_LAYOUT -> DO_ASSIGN, et RESOUDRE_DIFFEREES (nouvelle procédure)

**Ancre**

```ada
			       SYMBOLS.PLAIN_VALUE, SPOSES( STOP ) );
	else
	  FAULT( "affectation de $ hors de toute zone : "
		 & LEX.IMAGE( IR.MNEMO_OF( E ) ) );
	end if;

```

**Bloc à remplacer**

```ada
      else
	SYMBOLS.DECLARE_SYM( LEX.IMAGE( IR.MNEMO_OF( E ) ),
			     SYMBOLS.PLAIN_VALUE,
			     LEX.EVAL( IR.OP_TXT( E, 1 ) ) );
      end if;
    end DO_ASSIGN;


  begin
    FTOP := 0;
    STOP := 0;

    for  E in FROM .. TO  loop
      declare
        EI	:constant IR.ELT_ID		:= IR.ELT_ID( E );
      begin
	SYMBOLS.SET_EPOCH( NATURAL( E ) );								--| epoque du texte (TC-24)
	if ACTIVE( EI )
	then
```

**Bloc à insérer à la place**

```ada
      elsif EST_NOM( R( R'FIRST .. RL ) )
        and then  SYMBOLS."="( SYMBOLS.TRY_RESOLVE( R( R'FIRST .. RL ) ), SYMBOLS.NO_SYM )
      then								--| lot 86 : alias en avant, differe en fin
	if NB_DIFF = DIFFEREES'LAST					--| de P2 (fasmg le resout par ses passes)
	then
	  FAULT( "trop d'affectations differees" );
	end if;
	NB_DIFF := NB_DIFF + 1;
	DIFFEREES( NB_DIFF ) := E;

      else
	SYMBOLS.DECLARE_SYM( LEX.IMAGE( IR.MNEMO_OF( E ) ),
			     SYMBOLS.PLAIN_VALUE,
			     LEX.EVAL( IR.OP_TXT( E, 1 ) ) );
      end if;
    end DO_ASSIGN;


		---------------
    procedure	RESOUDRE_DIFFEREES	( FINAL :BOOLEAN )				--| lot 86 : point fixe sur les alias en avant
    is		---------------							--| (un alias peut viser un autre alias) ;
      PROGRES	: BOOLEAN	:= TRUE;							--| tente avant chaque element (la cible
      I		: NATURAL;									--| vient d'etre definie : un VAR peut en
      E		: IR.ELT_ID;									--| lire la taille), puis en fin de P2
    begin
      if  FINAL  then
        SYMBOLS.SET_EPOCH( NATURAL'LAST );
      end if;
      while  NB_DIFF > 0  and then  PROGRES  loop
        PROGRES := FALSE;
        I := 1;
        while  I <= NB_DIFF  loop
	E := DIFFEREES( I );
	SYMBOLS.USE_SCOPE( IR.SCOPE_OF( E ) );
	declare
	  R		: constant STRING := LEX.IMAGE( IR.OP_TXT( E, 1 ) );
	  RL		: NATURAL	:= R'LAST;
	begin
	  while RL >= R'FIRST  and then  ( R( RL ) = ' '  or  R( RL ) = ASCII.HT )  loop
	    RL := RL - 1;
	  end loop;
	  if  not SYMBOLS."="( SYMBOLS.TRY_RESOLVE( R( R'FIRST .. RL ) ), SYMBOLS.NO_SYM )  then
	    SYMBOLS.DECLARE_SYM( LEX.IMAGE( IR.MNEMO_OF( E ) ),
			         SYMBOLS.PLAIN_VALUE,
			         LEX.EVAL( IR.OP_TXT( E, 1 ) ) );
	    DIFFEREES( I ) := DIFFEREES( NB_DIFF );
	    NB_DIFF := NB_DIFF - 1;
	    PROGRES := TRUE;
	  else
	    I := I + 1;
	  end if;
	end;
        end loop;
      end loop;
      if  NB_DIFF > 0  and then  FINAL  then							--| refus bruyant, comme avant
        E := DIFFEREES( 1 );
        SYMBOLS.USE_SCOPE( IR.SCOPE_OF( E ) );
        SYMBOLS.DECLARE_SYM( LEX.IMAGE( IR.MNEMO_OF( E ) ),
			     SYMBOLS.PLAIN_VALUE,
			     LEX.EVAL( IR.OP_TXT( E, 1 ) ) );
      end if;
    end	RESOUDRE_DIFFEREES;
	---------------


  begin
    FTOP := 0;
    STOP := 0;

    for  E in FROM .. TO  loop
      declare
        EI	:constant IR.ELT_ID		:= IR.ELT_ID( E );
      begin
	SYMBOLS.SET_EPOCH( NATURAL( E ) );								--| epoque du texte (TC-24)
	if ACTIVE( EI )
	then
	  if NB_DIFF > 0
	  then
	    RESOUDRE_DIFFEREES( FINAL => FALSE );
	  end if;
```

### P2_LAYOUT (fin : RESOUDRE_DIFFEREES)

**Ancre**

```ada
    end if;

    if STOP /= 0
    then
      FAULT( "virtual sans end virtual en fin d'IR" );
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    RESOUDRE_DIFFEREES( FINAL => TRUE );
```


## `target_code-symbols.adb`

### TRY_RESOLVE renommée TRY_RESOLVE_DEPUIS

**Ancre**

```ada
	---------


  --| premier composant par REMONTEE DES PARENTS (piege n 105), suivants par
  --| descente stricte de namespaces
			-----------
```

**Bloc à remplacer**

```ada
  function		TRY_RESOLVE	( DOTTED :STRING )		return SYM_ID
  is			-----------
```

**Bloc à insérer à la place**

```ada
  function		TRY_RESOLVE_DEPUIS	( DOTTED :STRING; RACINE :BOOLEAN )	return SYM_ID
  is			------------------
```

### TRY_RESOLVE_DEPUIS (essai depuis la racine)

**Ancre**

```ada
        DOT := DOT + 1;
      end loop;
      if  FIRST > DOT - 1  then
        return  NO_SYM;										--| composant vide : nom mal forme
      end if;

```

**Bloc à remplacer**

```ada
      if S = NO_SYM  then										--| premier composant : remontee
```

**Bloc à insérer à la place**

```ada
      if S = NO_SYM  and then  RACINE
      then												--| lot 86 : essai depuis la racine
        S := FIND( ROOT_SCOPE, DOTTED( FIRST .. DOT - 1 ) );
        if  S = NO_SYM  then
	return NO_SYM;
        end if;

      elsif S = NO_SYM  then										--| premier composant : remontee
```

### TRY_RESOLVE (nouvelle, enveloppe)

**Ancre**

```ada

      exit when  DOT > DOTTED'LAST;
      FIRST := DOT + 1;
    end loop;
    return  S;

```

**Bloc à insérer après l'ancre**

```ada
  end	TRY_RESOLVE_DEPUIS;
	------------------


			-----------
  function		TRY_RESOLVE	( DOTTED :STRING )		return SYM_ID
  is			-----------
	--| Lot 86 : "STANDARD.x..." (chemin complet de REGIONS_PATH) se cherche d'abord depuis la
	--| racine : un paquetage utilisateur nomme STANDARD le masquerait a la remontee (c86003a).
	--| A defaut, remontee ordinaire (nom relatif "STANDARD.X_disp" d'un tel paquetage).
    S	: SYM_ID	:= NO_SYM;
  begin
    if  DOTTED'LENGTH > 9  and then  DOTTED( DOTTED'FIRST .. DOTTED'FIRST + 8 ) = "STANDARD."  then
      S := TRY_RESOLVE_DEPUIS( DOTTED, RACINE => TRUE );
    end if;
    if  S = NO_SYM  then
      S := TRY_RESOLVE_DEPUIS( DOTTED, RACINE => FALSE );
    end if;
    return  S;
```

