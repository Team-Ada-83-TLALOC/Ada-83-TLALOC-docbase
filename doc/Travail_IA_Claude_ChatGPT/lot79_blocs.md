# Lot 79 : X.H.C en contexte adresse ; vues incomplètes (VUE_COMPLETE)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_RENAMES_OBJ_DECL

**Ancre**

```ada
        LVL_STR	: constant STRING	:= IMAGE( LVL );
      begin
        if NAME = TREE_VOID then
	NAME := D( AS_NAME, RENAMES_OBJ_DECL );
        end if;

```

**Bloc à remplacer**

```ada
        while  SRC_TYPE.TY = DN_PRIVATE  or else  SRC_TYPE.TY = DN_L_PRIVATE  loop
	SRC_TYPE := D( SM_TYPE_SPEC, SRC_TYPE );
        end loop;
```

**Bloc à insérer à la place**

```ada
        SRC_TYPE := CODI.VUE_COMPLETE( SRC_TYPE );
```


## `expander-expressions-agregats.adb`

### CODE_AGGREGATE_CTX

**Ancre**

```ada

    EFFECTIVE_TYPE		: TREE			:= TYPE_SPEC;
    LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
    NORM_SEQ		: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGGREGATE ) );

  begin
```

**Bloc à remplacer**

```ada
    while  EFFECTIVE_TYPE.TY = DN_PRIVATE  or else  EFFECTIVE_TYPE.TY = DN_L_PRIVATE  loop
      EFFECTIVE_TYPE := D( SM_TYPE_SPEC, EFFECTIVE_TYPE );
    end loop;
```

**Bloc à insérer à la place**

```ada
    EFFECTIVE_TYPE := CODI.VUE_COMPLETE( EFFECTIVE_TYPE );
```

### CONTROLER_CONTRAINTE_COMPOSANT

**Ancre**

```ada
	    else
	      CODE_COPIE_RECORD_DYNAMIQUE( COMP_EXP, COMP_TYPE );
	    end if;
	    return;
	  end if;

```

**Bloc à remplacer**

```ada
	  while  COMP_TYPE.TY = DN_PRIVATE  or else  COMP_TYPE.TY = DN_L_PRIVATE  loop
	    COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
	  end loop;
```

**Bloc à insérer à la place**

```ada
	  COMP_TYPE := CODI.VUE_COMPLETE( COMP_TYPE );
```

### STORE_RECORD_FIELD

**Ancre**

```ada
		------------------
	procedure STORE_RECORD_FIELD ( FIELD_ID : TREE; FIELD_EXP : TREE )
	is	------------------
	  FIELD_TYPE	: TREE		:= D( SM_OBJ_TYPE, FIELD_ID );
	  FIELD_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, FIELD_ID ) );
	begin
```

**Bloc à remplacer**

```ada
	  while  FIELD_TYPE.TY = DN_PRIVATE  or else  FIELD_TYPE.TY = DN_L_PRIVATE  loop
	    FIELD_TYPE := D( SM_TYPE_SPEC, FIELD_TYPE );
	  end loop;
```

**Bloc à insérer à la place**

```ada
	  FIELD_TYPE := CODI.VUE_COMPLETE( FIELD_TYPE );
```

### STORE_RECORD_FIELD (second site)

**Ancre**

```ada
		  CODE_AGGREGATE( COMP_EXP, COMP_TYPE );						-- adresse du sous-composant empilée, appel récursif

		else
		  declare
		    EFFECTIVE_COMP_TYPE	: TREE	:= COMP_TYPE;
		  begin
```

**Bloc à remplacer**

```ada
		    while  EFFECTIVE_COMP_TYPE.TY = DN_L_PRIVATE
			or  EFFECTIVE_COMP_TYPE.TY = DN_PRIVATE  loop
		      EFFECTIVE_COMP_TYPE := D( SM_TYPE_SPEC, EFFECTIVE_COMP_TYPE );
		    end loop;
```

**Bloc à insérer à la place**

```ada
		    EFFECTIVE_COMP_TYPE := CODI.VUE_COMPLETE( EFFECTIVE_COMP_TYPE );
```


## `expander-expressions-appels.adb`

### PREPARE_FUNCTION_RESULT_PLACE

**Ancre**

```ada
	----------------

  begin
        -- Resoudre le type de retour jusqu'au TYPE_SPEC effectif
        if  RET_NAME /= TREE_VOID  then
	RET_TS := D( SM_TYPE_SPEC, D( SM_DEFN, CODI.LAST_OF_SELECTED( RET_NAME ) ) );
```

**Bloc à remplacer**

```ada
	while  RET_TS.TY = DN_L_PRIVATE  or  RET_TS.TY = DN_PRIVATE  loop
	  RET_TS := D( SM_TYPE_SPEC, RET_TS );
	end loop;
```

**Bloc à insérer à la place**

```ada
	RET_TS := CODI.VUE_COMPLETE( RET_TS );
```


## `expander-expressions-attributs.adb`

### CODE_FIRST_LAST

**Ancre**

```ada
	PREFIX_LVL := DI( CD_LEVEL, PREFIX_DEFN );
        end if;

        declare
	PREFIX_TYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
        begin
```

**Bloc à remplacer**

```ada
	while  PREFIX_TYPE.TY = DN_PRIVATE  or else  PREFIX_TYPE.TY = DN_L_PRIVATE  loop
	  PREFIX_TYPE := D( SM_TYPE_SPEC, PREFIX_TYPE );
	end loop;

          if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
	    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
	      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	    end loop;

	    if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	      DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	    end if;
```

**Bloc à insérer à la place**

```ada
	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );

          if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
	    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );
```

### CODE_LENGTH

**Ancre**

```ada
		-- Cas Ada 83 : attribut LENGTH sur une valeur access-to-array.
		-- A1'LENGTH est implicitement A1.all'LENGTH.
		-- A1 est scalaire access : pas de A1__u.
      declare
        PTYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
      begin
```

**Bloc à remplacer**

```ada
        while  PTYPE.TY = DN_PRIVATE or else PTYPE.TY = DN_L_PRIVATE  loop
	PTYPE := D( SM_TYPE_SPEC, PTYPE );
        end loop;

        if  CODI.EST_ACCES( PTYPE )  then
	declare
	  DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PTYPE );
	begin
	  while  DESIG_TYPE.TY = DN_PRIVATE or else DESIG_TYPE.TY = DN_L_PRIVATE  loop
	    DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	  end loop;

	  if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	    DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	  end if;
```

**Bloc à insérer à la place**

```ada
        PTYPE := CODI.VUE_COMPLETE( PTYPE );

        if  CODI.EST_ACCES( PTYPE )  then
	declare
	  DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PTYPE );
	begin
	  DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED

**Ancre**

```ada
    if  NAME.TY = DN_USED_OBJECT_ID  then
					----------------------
					NAME_DN_USED_OBJECT_ID:
      declare
        ACCESS_TYPE		: TREE	:= D( SM_EXP_TYPE, NAME );
      begin
```

**Bloc à remplacer**

```ada
        while ACCESS_TYPE.TY = DN_PRIVATE or else ACCESS_TYPE.TY = DN_L_PRIVATE loop
	ACCESS_TYPE := D( SM_TYPE_SPEC, ACCESS_TYPE );
        end loop;

        if  CODI.EST_ACCES( ACCESS_TYPE )  then
	declare
	  DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, ACCESS_TYPE );
	begin
	  while  DESIG_TYPE.TY = DN_PRIVATE or else DESIG_TYPE.TY = DN_L_PRIVATE  loop
	    DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	  end loop;

	  if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	    DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	  end if;
```

**Bloc à insérer à la place**

```ada
        ACCESS_TYPE := CODI.VUE_COMPLETE( ACCESS_TYPE );

        if  CODI.EST_ACCES( ACCESS_TYPE )  then
	declare
	  DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, ACCESS_TYPE );
	begin
	  DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );
```


## `expander-expressions-composites-code_record_equality.adb`

### EMIT_FIELD_CMP

**Ancre**

```ada
			--------------
	procedure		EMIT_FIELD_CMP	( COMP_ID : TREE )
	is		--------------
	  F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	  F_TYPE  : TREE		:= D( SM_OBJ_TYPE, COMP_ID );
	begin
```

**Bloc à remplacer**

```ada
	  while  F_TYPE.TY = DN_PRIVATE  or else  F_TYPE.TY = DN_L_PRIVATE  loop
	    F_TYPE := D( SM_TYPE_SPEC, F_TYPE );
	  end loop;
```

**Bloc à insérer à la place**

```ada
	  F_TYPE := CODI.VUE_COMPLETE( F_TYPE );
```


## `expander-expressions-controles.adb`

### CODE_RANGE_ATTRIBUTE_BOUND (1)

**Ancre**

```ada
  -- C3.X'RANGE, où C3.X est un DN_SELECTED et X est un composant array.
  -- Il ne faut pas prendre LAST_OF_SELECTED, car X seul est un component_id.
      if  RAW_PREFIX.TY = DN_SELECTED  then
        declare
	PREFIX_TYPE	: TREE	:= D( SM_EXP_TYPE, RAW_PREFIX );
        begin
```

**Bloc à remplacer**

```ada
	while  PREFIX_TYPE.TY = DN_PRIVATE  or else  PREFIX_TYPE.TY = DN_L_PRIVATE  loop
	  PREFIX_TYPE := D( SM_TYPE_SPEC, PREFIX_TYPE );
	end loop;
```

**Bloc à insérer à la place**

```ada
	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );
```

### CODE_RANGE_ATTRIBUTE_BOUND (2)

**Ancre**

```ada
        begin

	if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
```

**Bloc à remplacer**

```ada
	    while  DESIG_TYPE.TY = DN_PRIVATE or else DESIG_TYPE.TY = DN_L_PRIVATE  loop
	      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	    end loop;

	    if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	      DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	    end if;
```

**Bloc à insérer à la place**

```ada
	    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );
```

### CODE_RANGE_ATTRIBUTE_BOUND (3)

**Ancre**

```ada
	        return;
	      end;
	    end if;
	  end;
	end if;

```

**Bloc à remplacer**

```ada
	while  PREFIX_TYPE.TY = DN_PRIVATE  or else  PREFIX_TYPE.TY = DN_L_PRIVATE  loop
	  PREFIX_TYPE := D( SM_TYPE_SPEC, PREFIX_TYPE );
	end loop;
```

**Bloc à insérer à la place**

```ada
	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );
```

### CODE_RANGE_ATTRIBUTE_BOUND (4)

**Ancre**

```ada
        PREFIX_DEFN		: TREE	:= D( SM_DEFN, RAW_PREFIX );
        TYPE_SPEC		: TREE	:= TREE_VOID;

      begin
        if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
	TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );
```

**Bloc à remplacer**

```ada
	while  TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE  loop
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end loop;
```

**Bloc à insérer à la place**

```ada
	TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );
```

### CODE_DISCRETE_RANGE_BOUND

**Ancre**

```ada
        else
	declare
	  TYPE_NAME : TREE := LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) );
	  TYPE_DEFN : TREE := D( SM_DEFN, TYPE_NAME );
	  TYPE_SPEC : TREE := D( SM_TYPE_SPEC, TYPE_DEFN );
	begin
```

**Bloc à remplacer**

```ada
	  while  TYPE_SPEC.TY = DN_PRIVATE
	    or else TYPE_SPEC.TY = DN_L_PRIVATE
	  loop
	    TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	  end loop;
```

**Bloc à insérer à la place**

```ada
	  TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );
```


## `expander-expressions.adb`

### CODE_ALL

**Ancre**

```ada
  procedure			CODE_ALL			( ADA_ALL :TREE )
  is				--------
    DESIG_TYPE	: TREE	:= D( SM_EXP_TYPE, ADA_ALL );
  begin
    CODE_OBJECT_ADDRESS( ADA_ALL );

```

**Bloc à remplacer**

```ada
    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
    end loop;
```

**Bloc à insérer à la place**

```ada
    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );
```

### CODE_SELECTED.PROCESS_DESIGNATOR (paramètre)

**Ancre**

```ada
	  INSTRUCTIONS.CODE_PROCEDURE_CALL( CONTEXT, DESIGNATOR );

elsif  DESIGNATOR_DEFN.TY in CLASS_PARAM_NAME  then
  declare
    OBJ_TYPE : TREE := D( SM_OBJ_TYPE, DESIGNATOR_DEFN );
  begin
```

**Bloc à remplacer**

```ada
    while  OBJ_TYPE.TY = DN_PRIVATE
      or else OBJ_TYPE.TY = DN_L_PRIVATE
    loop
      OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
    end loop;
```

**Bloc à insérer à la place**

```ada
    OBJ_TYPE := CODI.VUE_COMPLETE( OBJ_TYPE );
```

### CODE_SELECTED.RECURSE_SELECTED (préfixe sélectionné d'accès)

**Ancre**

```ada
	  return;
	end if;
        end;
      end loop;

      if  NAME.TY = DN_SELECTED  then
```

**Bloc à remplacer**

```ada
        RECURSE_SELECTED( NAME ) ;
```

**Bloc à insérer à la place**

```ada
        if  not IS_SOURCE
	and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )
        then											--| lot 79 : X.H.C en contexte adresse, H d'acces :
	CODE_SELECTED( NAME );									--| la VALEUR de H, @donnees de l'objet designe
        else											--| (dereference implicite, 4.1.3) ; RECURSE en
	RECURSE_SELECTED( NAME ) ;								--| laissait l'@ du slot H (X.H.A (I) : accsel1)
        end if;
```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS (actuel sélectionné ou P.ALL)

**Ancre**

```ada

        elsif  ACT_PRM.TY = DN_SELECTED  or else ACT_PRM.TY = DN_ALL  then

	declare
	  ACT_TYPE	: TREE	:= D( SM_EXP_TYPE, ACT_PRM );
	begin
```

**Bloc à remplacer**

```ada
	  while  ACT_TYPE.TY = DN_PRIVATE  or else  ACT_TYPE.TY = DN_L_PRIVATE  loop
	    ACT_TYPE := D( SM_TYPE_SPEC, ACT_TYPE );
	  end loop;
```

**Bloc à insérer à la place**

```ada
	  ACT_TYPE := CODI.VUE_COMPLETE( ACT_TYPE );							--| lot 79 : aussi type d'abord incomplet
```

### INVERSE_RECURSE_ON_PARAMETERS (n 81 ter)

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
	    while  EXP_TYPE.TY = DN_PRIVATE  or else  EXP_TYPE.TY = DN_L_PRIVATE  loop				-- n 81 ter : vue privee -> vue complete
	      EXP_TYPE := D( SM_TYPE_SPEC, EXP_TYPE );							-- (TREE_VOID et autres constantes differees
	    end loop;										-- en actuel), reflexe maison avant dispatch.
```

**Bloc à insérer à la place**

```ada
	    EXP_TYPE := CODI.VUE_COMPLETE( EXP_TYPE );							-- n 81 ter : vue privee -> vue complete
											-- (TREE_VOID et autres constantes differees
											-- en actuel), reflexe maison avant dispatch.
```

### CODE_ASSIGN.STORE_VAL

**Ancre**

```ada

		---------
      procedure	STORE_VAL		( VAL_TYPE_SPEC :TREE )
      is		---------
        TYPE_SPEC	: TREE	:= VAL_TYPE_SPEC;
      begin
```

**Bloc à remplacer**

```ada
        if  TYPE_SPEC.TY = DN_L_PRIVATE  or  TYPE_SPEC.TY = DN_PRIVATE  then
	TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
        end if;
```

**Bloc à insérer à la place**

```ada
        TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );							--| lot 79 : aussi type d'abord incomplet
```

### CODE_ASSIGN (P.ALL := …)

**Ancre**

```ada
        EXPRESSIONS.CODE_AFFECTATION_EN_TETE( DST_NAME, SRC_EXP );

      elsif  DST_NAME.TY = DN_ALL  then									-- AFFECTATION A UN ELEMENT POINTE
        declare
	DST_TYPE : TREE := D( SM_EXP_TYPE, DST_NAME );
        begin
```

**Bloc à remplacer**

```ada
	while  DST_TYPE.TY = DN_PRIVATE  or else DST_TYPE.TY = DN_L_PRIVATE  loop
	  DST_TYPE := D( SM_TYPE_SPEC, DST_TYPE );
	end loop;
```

**Bloc à insérer à la place**

```ada
	DST_TYPE := CODI.VUE_COMPLETE( DST_TYPE );							--| lot 79 : aussi type d'abord incomplet
```

### CODE_ASSIGN (cible indexée)

**Ancre**

```ada
				-------------------
				DESTINATION_INDEXED:
        declare
	INDEXED_TYPE	: TREE	:= D( SM_EXP_TYPE, DST_NAME );

        begin
```

**Bloc à remplacer**

```ada
	while  INDEXED_TYPE.TY = DN_PRIVATE  or else  INDEXED_TYPE.TY = DN_L_PRIVATE  loop
	  INDEXED_TYPE := D( SM_TYPE_SPEC, INDEXED_TYPE );
	end loop;
```

**Bloc à insérer à la place**

```ada
	INDEXED_TYPE := CODI.VUE_COMPLETE( INDEXED_TYPE );
```


## `expander-utils.adb`

### VUE_COMPLETE (nouvelle, après FULL_TYPE_VIEW)

**Ancre**

```ada
    end loop;

  end	FULL_TYPE_VIEW;
	--------------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^--
  function		  VUE_COMPLETE		( T : TREE )	return TREE
  is			----------------
	--| Lot 79 : la vue complete d'une vue PARTIELLE -- prive ou prive limite (SM_TYPE_SPEC), type
	--| d'abord incomplet (XD_FULL_TYPE_SPEC : X.ALL, P.C, parametre ou resultat du type, nomme avant
	--| sa declaration complete).  Remplace les boucles � tant que prive � de l'expanseur, qui
	--| laissaient passer DN_INCOMPLETE (pas de doublet, STORE_VAL illicite, lieu-resultat absent).
	--| S'arrete comme elles sur TREE_VOID (prive derive hors paquetage, incomplet jamais complete) ;
	--| ne suit ni SM_DERIVED ni le sous-type d'acces contraint (FULL_TYPE_VIEW le fait).
    R : TREE := T;
  begin
    loop
      if  R.TY = DN_PRIVATE  or else  R.TY = DN_L_PRIVATE  then
        R := D( SM_TYPE_SPEC, R );
      elsif  R.TY = DN_INCOMPLETE  then
        R := D( XD_FULL_TYPE_SPEC, R );
      else
        return R;
      end if;
    end loop;

  end	VUE_COMPLETE;
	------------


```


## `expander.adb`

### Spécification d'UTILS : VUE_COMPLETE

**Ancre**

```ada
    procedure INC_LEVEL;
    procedure DEC_LEVEL;

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
```

**Bloc à insérer après l'ancre**

```ada
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
```

