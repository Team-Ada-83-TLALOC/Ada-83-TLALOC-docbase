# Option B, étape 1 -- records à composants dépendant des discriminants

Conception : `claude/conception_records_discriminants.md` (projet). Ce document s'applique **après** les corrections
d'agrégats (`corrections_agregats.md`).

Effet mesuré (campagne ACVC-C complète, même compilateur T1 gnat avant et après) : **+4 PASSED (c37003b, c37107a,
c74208b, ce2401h), aucun PASSED perdu**. Les tests visés s'arrêtaient au TROU « discriminant » ; ils vont maintenant
plus loin et butent pour la plupart sur les refus explicites des étapes 2 et 3, ou sur des sites préexistants
(`CODE_VC_NAME` / `DN_CONSTRAINED_ACCESS`, agrégat record à composant dynamique).

Périmètre : déclaration de type (descripteurs, `__TAILLE`), lecture d'un discriminant dans l'objet courant, objets
**contraints sans initialisation** (`X : R (3)`, `Y : R (IDENT_INT (5))`), accès `R.A (I)`, `R.A (L .. H)`,
`R.A'FIRST`, `'LAST`, `'LENGTH`, `'RANGE`, `R.A` comme opérande, comme paramètre effectif et comme destination
d'affectation. Refusés par TROU explicite : objet non contraint à défauts (étape 3), objet initialisé, agrégat vers
un composant dynamique, allocateur de record dynamique (étape 2), composant dynamique multidimensionnel.

Disposition d'un descripteur (octets) : SIZ 0, COMP_SIZ 4, FST_1 8, LST_1 12, OFS 16 ; taille 20, alignement 4.
Les quatre premiers champs forment un bloc info 1-dim : le descripteur sert directement d'`info_ptr`.

Témoins : `discr1.ada` (indexation, contrôle d'indice) et `discr2.ada` (attributs, `'RANGE`, affectation, égalité,
tranche, paramètre) passent.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander.adb`

### Spécification UTILS : constantes du descripteur, prédicats, DESC_VERS_DONNEES, EST_SELECTION_DYNAMIQUE, objet record courant

**Ancre**

```ada

    function  EXIT_UNLINK_MNEMONIC	( HEADER :TREE )			return STRING;			--| chantier co-pile (n 163) : "UNLINKR" (rend la co-pile) ou "UNLINK" (garde : resultat tableau)

```

**Bloc à insérer après l'ancre**

```ada
			-- RECORDS A COMPOSANTS DEPENDANT DES DISCRIMINANTS (option B,
			-- claude/conception_records_discriminants.md).  Un composant tableau
			-- contraint par un discriminant est DYNAMIQUE : sa place dans la partie
			-- statique est un DESCRIPTEUR [ SIZ | COMP_SIZ | FST_1 | LST_1 | OFS ]
			-- (bloc info 1-dim suivi du deplacement de ses donnees depuis le debut
			-- de l'objet) ; la partie statique porte aussi __TAILLE, taille totale.

    DESC_SIZ			: constant		:= 0;						--| deplacements dans un descripteur (octets)
    DESC_COMP_SIZ			: constant		:= 4;
    DESC_FST_1			: constant		:= 8;
    DESC_LST_1			: constant		:= 12;
    DESC_OFS			: constant		:= 16;
    DESC_TAILLE			: constant		:= 20;						--| taille d'un descripteur

    function  CONTIENT_DISCRIMINANT	( EXP :TREE )			return BOOLEAN;			--| EXP reference un discriminant (bornes, LRM 3.7.1)
    function  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )			return BOOLEAN;			--| composant tableau contraint par un discriminant
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )		return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
    procedure DESC_VERS_DONNEES	( COMP_ID :TREE );							--| pile : @descripteur -> @donnees du composant
    function  EST_SELECTION_DYNAMIQUE	( NAME :TREE )			return BOOLEAN;			--| NAME = R.A, A composant dynamique

			-- OBJET RECORD COURANT : un discriminant lu en contexte d'expression
			-- (bornes, valeurs par defaut) l'est dans l'objet dont l'adresse est
			-- dans la variable de cadre REC_COURANT_NOM, au niveau REC_COURANT_LVL.
			-- REC_COURANT_LEN = 0 : pas d'objet courant (TROU au site de lecture).
    REC_COURANT_NOM			: STRING( 1 .. 64 );
    REC_COURANT_LEN			: NATURAL			:= 0;
    REC_COURANT_LVL			: LEVEL_NUM		:= 0;
    procedure POSER_REC_COURANT	( LVL :LEVEL_NUM; NOM :STRING );
    procedure OTER_REC_COURANT;

```

### Spécification EXPRESSIONS : CODE_DOUBLET_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED :TREE; ANON :STRING );					--| option B : R.A dynamique -> @doublet {donnees, descripteur}
```

### Spécification DECLARATIONS : CODE_INIT_DESCRIPTEURS

**Ancre**

```ada
    procedure CODE_HEADER		( HEADER :TREE );
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
```


## `expander-utils.adb`

### Corps UTILS : CONTIENT_DISCRIMINANT, EST_COMPOSANT_DYNAMIQUE, EST_RECORD_DYNAMIQUE, DESC_VERS_DONNEES, EST_SELECTION_DYNAMIQUE, POSER/OTER_REC_COURANT (après EXIT_UNLINK_MNEMONIC)

**Ancre**

```ada
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
		--^^^^^^^^^^^^^^^^^^^^^--
  function	  CONTIENT_DISCRIMINANT	( EXP :TREE )	return BOOLEAN
  is		-------------------------
	-- Parcours des formes d'expression d'une borne de contrainte de composant.
	-- Forme non prevue : FALSE (le composant reste statique ; le chemin
	-- historique levera bruyamment au site de lecture si c'etait faux).
    SEQ		: SEQ_TYPE;
    E		: TREE;
  begin
    if  EXP = TREE_VOID  then
      return  FALSE;
    end if;

    case  EXP.TY  is
    when DN_USED_OBJECT_ID		=> return  D( SM_DEFN, EXP ).TY = DN_DISCRIMINANT_ID;
    when DN_PARENTHESIZED
       | DN_QUALIFIED
       | DN_CONVERSION		=> return  CONTIENT_DISCRIMINANT( D( AS_EXP, EXP ) );
    when DN_RANGE			=> return  CONTIENT_DISCRIMINANT( D( AS_EXP1, EXP ) )
					   or else  CONTIENT_DISCRIMINANT( D( AS_EXP2, EXP ) );
    when DN_FUNCTION_CALL		=>
      SEQ := LIST( D( SM_NORMALIZED_PARAM_S, EXP ) );
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, E );
        if  CONTIENT_DISCRIMINANT( E )  then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    when others			=> return  FALSE;
    end case;

  end	CONTIENT_DISCRIMINANT;
	---------------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		---------------------------
	-- Composant de sous-type tableau dont une borne d'indice (SM_RANGE des
	-- sous-types d'indice, la ou CODE_EXP butait) reference un discriminant.
    T		: TREE;
    IDX_S	: SEQ_TYPE;
    IDX		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;

    T := D( SM_OBJ_TYPE, COMP_ID );
    if  T.TY /= DN_CONSTRAINED_ARRAY  then
      return  FALSE;
    end if;

    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      if  ( IDX.TY = DN_INTEGER  or else  IDX.TY = DN_ENUMERATION )
      and then  CONTIENT_DISCRIMINANT( D( SM_RANGE, IDX ) )
      then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;

  end	EST_COMPOSANT_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^^^^^^^--
  function	  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )	return BOOLEAN
  is		------------------------
    R		: TREE		:= REC_TYPE;

		------------------
    function	COMP_LIST_DYNAMIQUE	( CL :TREE )	return BOOLEAN
    is		------------------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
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
	  if  EST_COMPOSANT_DYNAMIQUE( ID )  then
	    return  TRUE;
	  end if;
	end loop;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
        VAR_S := LIST( D( AS_VARIANT_S, VP ) );
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  and then  COMP_LIST_DYNAMIQUE( D( AS_COMP_LIST, VAR_E ) )  then
	  return  TRUE;
	end if;
        end loop;
      end if;
      return  FALSE;

    end	COMP_LIST_DYNAMIQUE;
	------------------

  begin
    R := FULL_TYPE_VIEW( R );
    if  R.TY = DN_CONSTRAINED_RECORD  then
      R := FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end if;
    if  R.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    return  COMP_LIST_DYNAMIQUE( D( SM_COMP_LIST, R ) );

  end	EST_RECORD_DYNAMIQUE;
	--------------------


		--^^^^^^^^^^^^^^^^^--
  procedure	  DESC_VERS_DONNEES	( COMP_ID :TREE )
  is		---------------------
	-- @desc = objet + COMP ; donnees = objet + [@desc + OFS]
	--	  = @desc + [@desc + OFS] - COMP		(aucune reevaluation du prefixe)
  begin
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_OFS ) );
    PUT_LINE( tab & "ADD" );
    PUT( tab & "LI" & tab );
    REGIONS_PATH( COMP_ID );
    PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
    PUT_LINE( tab & "SUB" );

  end	DESC_VERS_DONNEES;
	-----------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_SELECTION_DYNAMIQUE	( NAME :TREE )	return BOOLEAN
  is		---------------------------
  begin
    return  NAME /= TREE_VOID
	and then  NAME.TY = DN_SELECTED
	and then  EST_COMPOSANT_DYNAMIQUE( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );

  end	EST_SELECTION_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^^^^--
  procedure	  POSER_REC_COURANT	( LVL :LEVEL_NUM; NOM :STRING )
  is		---------------------
  begin
    REC_COURANT_NOM( 1 .. NOM'LENGTH ) := NOM;
    REC_COURANT_LEN := NOM'LENGTH;
    REC_COURANT_LVL := LVL;

  end	POSER_REC_COURANT;
	-----------------


		--^^^^^^^^^^^^^^^--
  procedure	  OTER_REC_COURANT
  is		-------------------
  begin
    REC_COURANT_LEN := 0;

  end	OTER_REC_COURANT;
	----------------


```


## `expander-expressions.adb`

### CODE_USED_OBJECT_ID : discriminant lu dans l'objet record courant (remplace le TROU)

**Ancre**

```ada
	CODE_EXP( D( SM_INIT_EXP, DEFN ) );

    when DN_DISCRIMINANT_ID			=>
```

**Bloc à remplacer**

```ada
	TROU( "CODE_USED_OBJECT_ID discriminant (contexte expression, rien empile)", DEFN );			--| vague 5
```

**Bloc à insérer à la place**

```ada
	--| Option B : discriminant lu dans l'OBJET RECORD COURANT (bornes d'un
	--| composant dynamique, valeur par defaut d'un composant) -- l'adresse de
	--| l'objet est dans la variable de cadre posee par POSER_REC_COURANT.
	if  CODI.REC_COURANT_LEN = 0  then
	  TROU( "CODE_USED_OBJECT_ID discriminant hors objet record courant", DEFN );
	else
	  PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DEFN ) ) & tab & IMAGE( CODI.REC_COURANT_LVL ) & ", "
		& CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN ) & ", " );
	  REGIONS_PATH( DEFN );
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
	end if;
```

### CODE_INDEXED : variable DESC_DYN

**Ancre**

```ada
  is				------------

    NAME		: TREE	:= D( AS_NAME, INDEXED );
```

**Bloc à insérer après l'ancre**

```ada
    DESC_DYN	: LABEL_TYPE	:= 0;						--| option B : /= 0 -> R.A(N), A composant dynamique,
											--| @descripteur dans la variable __DESC<n>
```

### CODE_INDEXED : préfixe R.A dynamique -- @descripteur gardé, @données empilée

**Ancre**

```ada
			--| meme predicat que la queue commune : DN_COMPONENT_ID.
      if  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_COMPONENT_ID  then
	CODE_SELECTED( NAME, IS_SOURCE=> FALSE );
```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.EST_COMPOSANT_DYNAMIQUE( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) )  then
			--| Option B : CODE_SELECTED a empile l'@descripteur (place du
			--| composant dans la partie statique) ; on le garde pour les bornes
			--| (PUT_INFO_DIRECT) et on empile l'@donnees.
	  DESC_DYN := NEW_LABEL;
	  PUT_LINE( "VAR __DESC" & LABEL_STR( DESC_DYN ) & ", Q" );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __DESC" & LABEL_STR( DESC_DYN ) );
	  CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );
	end if;
```

### CODE_INDEXED.PUT_INFO_DIRECT : bornes et COMP_SIZ lus dans le descripteur

**Ancre**

```ada
      -- fournit le prefixe ..._<RECORD>. (meme idiome que le LIVA de
      -- CODE_SELECTED).  Type/sous-type NOMME : chemin historique inchange.
      begin
```

**Bloc à insérer après l'ancre**

```ada
	if  DESC_DYN /= 0  then								--| option B : bornes dans le descripteur de l'objet
	  PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __DESC" & LABEL_STR( DESC_DYN ) & "," );
	  if     FIELD = "._FST_1"     then  PUT( INTEGER'IMAGE( CODI.DESC_FST_1 ) );
	  elsif  FIELD = "._LST_1"     then  PUT( INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	  elsif  FIELD = "._COMP_SIZ"  then  PUT( INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
	  else   TROU( "CODE_INDEXED composant dynamique : champ " & FIELD );
	  end if;
	  if  EOL  then  NEW_LINE;  end if;
	  return;
	end if;

```

### CODE_SLICE : tranche R.A (L .. H) d'un composant dynamique

**Ancre**

```ada
    SLICE_COMP_TYPE := D( SM_COMP_TYPE, SLICE_ARRAY_TYPE );
    COMP_SIZE := COMP_SIZE_BITS( SLICE_COMP_TYPE );

```

**Bloc à remplacer**

```ada
    if  NAME.TY = DN_SELECTED  then
```

**Bloc à insérer à la place**

```ada
    if  CODI.EST_SELECTION_DYNAMIQUE( NAME )  then						--| option B : R.A(L..H), A dynamique --
      declare										--| FIRST(prefixe) lu dans le descripteur
        DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & DESC & ", Q" );
        CODE_SELECTED( NAME, IS_SOURCE => FALSE );						-- @descripteur
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
        CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );			-- @data du composant
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );						-- FIRST(tranche)
        PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  NAME.TY = DN_SELECTED  then
```

### CODE_ATTRIBUTE.CODE_FIRST_LAST : R.A'FIRST, R.A'LAST

**Ancre**

```ada
      PREFIX_LVL		: INTEGER;

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : borne lue dans le descripteur
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );					--| de l'objet
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
        end if;
        return;
      end if;
```

### CODE_ATTRIBUTE.CODE_LENGTH : R.A'LENGTH

**Ancre**

```ada
      PREFIX_TYPE		: TREE		:= TREE_VOID;						-- differe : marque de type -> pas de SM_EXP_TYPE

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : LST - FST + 1 du descripteur
        declare
	DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
	LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        begin
	PUT_LINE( "VAR " & DESC & ", Q" );
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );
        end;
        return;
      end if;
```

### CODE_DOUBLET_DYNAMIQUE (nouveau, avant CODE_ARRAY_OPERAND)

**Ancre**

```ada
		----------------------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------
	  procedure	CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING )
	  is		----------------------
	    -- Option B : R.A, A composant dynamique.  Le DESCRIPTEUR commence par le
	    -- bloc info 1-dim (SIZ, COMP_SIZ, FST_1, LST_1) : il sert tel quel
	    -- d'info_ptr ; data_ptr = objet + OFS.  Laisse l'@doublet.
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	    PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	    CODE_SELECTED( SELECTED, IS_SOURCE => FALSE );						-- @descripteur
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	    CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, SELECTED ) ) );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	  end	CODE_DOUBLET_DYNAMIQUE;
		----------------------


```

### CODE_ARRAY_OPERAND : opérande R.A dynamique

**Ancre**

```ada
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );		-- @doublet, comme les autres branches
	      end;

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  CODI.EST_SELECTION_DYNAMIQUE( E )  then						-- option B : bornes dans l'objet
	      CODE_DOUBLET_DYNAMIQUE( E, ANON );

```

### CODE_QUALIFIED_ALLOCATOR : refus d'un record dynamique (étape 2)

**Ancre**

```ada
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then							--| option B : .size = partie statique seule
      TROU( "CODE_QUALIFIED_ALLOCATOR record dynamique (etape 2)", DESIG_TYPE );
    end if;

```

### CODE_SUBTYPE_ALLOCATOR : refus d'un record dynamique (étape 2)

**Ancre**

```ada
    DESIG_STR	:constant STRING := TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then							--| option B : .size = partie statique seule
      TROU( "CODE_SUBTYPE_ALLOCATOR record dynamique (etape 2)", DESIG_TYPE );
    end if;

```

### CODE_DISCRETE_RANGE_BOUND.CODE_RANGE_ATTRIBUTE_BOUND : R.A'RANGE

**Ancre**

```ada
        NUM_DIM := DI( SM_VALUE, DIM_EXP );
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : borne lue dans le descripteur
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );					--| de l'objet (R.A'RANGE)
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
        end if;
        return;
      end if;

```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR : refus explicites (non contraint : étape 3 ; initialisé : étape 2)

**Ancre**

```ada
        TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
```

**Bloc à insérer après l'ancre**

```ada
        if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then							--| option B, etape 1 : objet CONTRAINT sans
	if  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD  then							--| initialisation ; le reste est refuse
	  CODI.TROU( "COMPILE_RECORD_VAR record dynamique non contraint (taille max : etape 3)", VC_NAME );	--| bruyamment
	elsif  INIT_EXP /= TREE_VOID  then
	  CODI.TROU( "COMPILE_RECORD_VAR record dynamique initialise (etape 2)", VC_NAME );
	end if;
        end if;

```

### COMPILE_RECORD_VAR : descripteurs, __TAILLE et relogement sur la co-pile ; objet courant posé pour les valeurs par défaut ; vue de base privée (correctif)

**Ancre**

```ada
	  end if;
	end;

```

**Bloc à remplacer**

```ada
				-- No explicit aggregate : initialize
				-- fields that have default values
	declare
	  COMP_DECL_S	: SEQ_TYPE;
	  COMP_DECL	: TREE;
	begin
	  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then
	    COMP_DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );
```

**Bloc à insérer à la place**

```ada
				-- Option B : record a composants dynamiques.  La partie
				-- statique (discriminants poses) est dans __dat ; on calcule
				-- descripteurs et __TAILLE, puis on reloge l'objet dans un
				-- bloc co-pile de __TAILLE octets (copie de la partie statique).
	if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  declare
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
	    BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
	    BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE_REC );
	  begin
	    CODE_INIT_DESCRIPTEURS( TYPE_SPEC, LVL, VC_STR & "_disp" );

	    PUT( tab & "LID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );			-- __TAILLE
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".__TAILLE" );
	    PUT_LINE( tab & "CO_VAR" );								-- @bloc
	    PUT_LINE( tab & "DUP" );								-- @DST
	    PUT( tab & "LI" & tab );								-- LEN = partie statique
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".size" );
	    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__dat" );			-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- l'objet est desormais le bloc
	  end;
	end if;

				-- No explicit aggregate : initialize
				-- fields that have default values
				-- (objet record courant : un defaut peut lire un
				-- discriminant, LRM 3.7.1)
	CODI.POSER_REC_COURANT( LVL, VC_STR & "_disp" );
	declare
	  COMP_DECL_S	: SEQ_TYPE;
	  COMP_DECL	: TREE;
	begin
	  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then						-- base PRIVEE possible (derive d'un prive)
	    COMP_DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) ) );
```

### COMPILE_RECORD_VAR : refus d'un défaut sur composant dynamique

**Ancre**

```ada
		COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
		COMP_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        begin
```

**Bloc à remplacer**

```ada
		if  FIELD_INIT /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
		if  FIELD_INIT /= TREE_VOID  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
		  CODI.TROU( "COMPILE_RECORD_VAR defaut d'un composant dynamique (etape 2)", COMP_ID );

		elsif  FIELD_INIT /= TREE_VOID  then
```

### COMPILE_RECORD_VAR : objet courant ôté

**Ancre**

```ada
	    end if;
	  end loop;
	end;
```

**Bloc à insérer après l'ancre**

```ada
	CODI.OTER_REC_COURANT;
```

### CODE_INIT_DESCRIPTEURS (nouveau, après CODE_USE_PRAGMA)

**Ancre**

```ada
	---------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------
  procedure		CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING )
  is			----------------------
	-- Option B (claude/conception_records_discriminants.md).  L'objet a ses
	-- DISCRIMINANTS poses ; l'adresse de ses donnees (au moins la partie
	-- statique) est dans la variable de cadre OBJ_VAR du niveau OBJ_LVL.
	-- Pour chaque composant dynamique, dans l'ordre de la disposition (variantes
	-- comprises, disposition additive) : bornes evaluees avec l'objet comme
	-- OBJET RECORD COURANT, COMP_SIZ, SIZ, OFS ; puis __TAILLE.  Les donnees
	-- suivent la partie statique, chacune alignee sur 8 octets.

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    OBJ_LVL_STR		:constant STRING	:= IMAGE( OBJ_LVL );
    OFS_VAR		:constant STRING	:= "__OFS" & NEW_LABEL;				-- deplacement courant (octets)
    BASE_NAME		: TREE;

		----------
    procedure	DANS_OBJET	( COMP_ID :TREE; CHAMP :NATURAL )
    is		----------
	-- sommet de pile -> champ CHAMP du descripteur de COMP_ID dans l'objet
    begin
      PUT( tab & "SID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( CHAMP ) );
    end	DANS_OBJET;
	----------

		-------------
    procedure	DEPUIS_OBJET	( COMP_ID :TREE; CHAMP :NATURAL )
    is		-------------
	-- champ CHAMP du descripteur de COMP_ID dans l'objet -> sommet de pile
    begin
      PUT( tab & "LID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( CHAMP ) );
    end	DEPUIS_OBJET;
	------------

		------------
    procedure	UN_COMPOSANT	( COMP_ID :TREE )
    is		------------
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
      IDX			: TREE;
      ELEM		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, COMP_TYPE ) ) );
      ELEM_BITS		: INTEGER		:= CODI.STORAGE_UNIT;
    begin
      POP( IDX_S, IDX );									-- 1-dim (multi : TROU a la declaration)

      if  ELEM.TY = DN_ACCESS  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
        ELEM_BITS := CODI.ADDR_SIZE * CODI.STORAGE_UNIT;
      elsif  D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID  then
        ELEM_BITS := ( ( DI( CD_IMPL_SIZE, ELEM ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;
      else
        CODI.TROU( "CODE_INIT_DESCRIPTEURS element de taille non statique", ELEM );
      end if;

      -- FST_1, LST_1 : bornes evaluees dans l'objet courant
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );

      -- COMP_SIZ (bits)
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
      DANS_OBJET( COMP_ID, CODI.DESC_COMP_SIZ );

      -- COUNT = LST - FST + 1 (>= 0) ; SIZ = COUNT * COMP_SIZ (bits)
      DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
      PUT_LINE( tab & "MUL" );
      DANS_OBJET( COMP_ID, CODI.DESC_SIZ );

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS );

      -- deplacement courant += aligne8( COUNT * octets par element )
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS / CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "LI" & tab & "7" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "LI" & tab & "-8" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );
    end	UN_COMPOSANT;
	------------

		-----------
    procedure	PARCOURIR	( CL :TREE )
    is		-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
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
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  then
	    UN_COMPOSANT( ID );
	  end if;
	end loop;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
        VAR_S := LIST( D( AS_VARIANT_S, VP ) );
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  then
	  PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	end if;
        end loop;
      end if;
    end	PARCOURIR;
	---------

  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );

    -- donnees : apres la partie statique, alignees sur 8
    PUT_LINE( "VAR " & OFS_VAR & ", D" );
    PUT( tab & "LI" & tab & "((" );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size+7)/8*8)" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );

    CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );
    PARCOURIR( D( SM_COMP_LIST, BASE_REC ) );
    CODI.OTER_REC_COURANT;

    -- __TAILLE = fin du dernier composant dynamique
    PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
    PUT( tab & "SID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );

  end	CODE_INIT_DESCRIPTEURS;
	----------------------


```


## `expander-declarations-types_decls.adb`

### CODE_RECORD_DECL : variable EST_DYNAMIQUE

**Ancre**

```ada
    LVL_STR		:constant STRING		:= IMAGE( LVL );
    IS_STATIC		: BOOLEAN			:= TRUE;
    STATIC_SIZE		: NATURAL			:= 0;
```

**Bloc à insérer après l'ancre**

```ada
    EST_DYNAMIQUE		: BOOLEAN			:= FALSE;				--| composant(s) dependant d'un discriminant (option B)
```

### CODE_RECORD_DECL : calcul de EST_DYNAMIQUE

**Ancre**

```ada
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    EST_DYNAMIQUE := CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC );

```

### CODE_RECORD_DECL.INSERER_COMP_LIST : pas de bloc info de niveau type pour un composant dynamique

**Ancre**

```ada
	        LOCAL_INFO_STR	:constant STRING	:= '_' & COMP_ID_STR & "__type";

	      begin
```

**Bloc à remplacer**

```ada
	        if  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  then
```

**Bloc à insérer à la place**

```ada
	        if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
		--| Option B : bornes propres a chaque OBJET -- elles vivent dans le
		--| descripteur de l'objet (CODE_INIT_DESCRIPTEURS), pas dans un bloc
		--| info de niveau type. CD_LEVEL pose pour les lecteurs (TYPE_LVL de
		--| CODE_INDEXED), sans bloc derriere.
		DI( CD_LEVEL, COMP_TYPE, INTEGER( CODI.CUR_LEVEL ) );

	        elsif  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  then
```

### CODE_RECORD_DECL.INSERER_COMP_LIST : un composant dynamique ne rend pas le record non statique

**Ancre**

```ada
		PUT_LINE( COMP_TYPE_STR & ".use__info" );
	        end if;

```

**Bloc à remplacer**

```ada
	        if  STATIC_TYPE_SIZE_BITS( COMP_TYPE ) = 0  then
```

**Bloc à insérer à la place**

```ada
	        if  STATIC_TYPE_SIZE_BITS( COMP_TYPE ) = 0  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
```

### CODE_RECORD_DECL.TRAITER_COMP_LIST : descripteur à la place du composant dynamique

**Ancre**

```ada
	        COMP_SIZE		: NATURAL;

	      begin
```

**Bloc à remplacer**

```ada
	        if  IS_STATIC  then
```

**Bloc à insérer à la place**

```ada
	        if  IS_STATIC  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
		--| Option B : DESCRIPTEUR dans la partie statique (aligne sur 4).
		declare
		  IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
		  IDX	: TREE;
		begin
		  POP( IDX_S, IDX );
		  if  not IS_EMPTY( IDX_S )  then
		    CODI.TROU( "CODE_RECORD_DECL composant dynamique multi-dimensions (descripteur 1-dim)", COMP_TYPE );
		  end if;
		end;
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_TAILLE ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_TAILLE * CODI.STORAGE_UNIT;

	        elsif  IS_STATIC  then
```

### CODE_RECORD_DECL : champ __TAILLE ; pas de CD_IMPL_SIZE pour un record dynamique

**Ancre**

```ada
    begin
      TRAITER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );

```

**Bloc à remplacer**

```ada
      if  IS_STATIC  then
        PUT_LINE( "size = $" );
        PUT_LINE( "end virtual" );
        PUT_LINE( tab & "LI" & tab & " size*" & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron
        DI( CD_IMPL_SIZE, TYPE_SPEC, STATIC_SIZE );
```

**Bloc à insérer à la place**

```ada
      if  IS_STATIC  and then  EST_DYNAMIQUE  then
        PUT_LINE( "STATOFS __TAILLE, 4, 4" );								--| taille totale de l'OBJET (octets)
        STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32 + 32;
      end if;

      if  IS_STATIC  then
        PUT_LINE( "size = $" );									--| record dynamique : partie STATIQUE seule
        PUT_LINE( "end virtual" );
        PUT_LINE( tab & "LI" & tab & " size*" & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron
        if  not EST_DYNAMIQUE  then									--| pas de taille statique d'OBJET : un
	DI( CD_IMPL_SIZE, TYPE_SPEC, STATIC_SIZE );							--| lecteur non adapte leve bruyamment
        end if;
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL : paramètre effectif R.A dynamique

**Ancre**

```ada

        INVERSE_RECURSE_ON_PARAMETERS;

```

**Bloc à remplacer**

```ada
        if  ACT_PRM.TY = DN_SELECTED  or else ACT_PRM.TY = DN_ALL  then
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_SELECTION_DYNAMIQUE( ACT_PRM )  then						--| option B : doublet {donnees, descripteur}
	EXPRESSIONS.CODE_DOUBLET_DYNAMIQUE( ACT_PRM, "SELARG_" & NEW_LABEL );			--| (par reference, tout mode)

        elsif  ACT_PRM.TY = DN_SELECTED  or else ACT_PRM.TY = DN_ALL  then
```

### CODE_ASSIGN : affectation à R.A dynamique

**Ancre**

```ada
	  DST_TYPE := D( SM_BASE_TYPE, DST_TYPE );
	end if;

```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.EST_SELECTION_DYNAMIQUE( DST_NAME )  then
			--| Option B : destination = donnees du composant, LEN = SIZ du
			--| descripteur (bits -> octets), source = @data (regle n 112).
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    CODI.TROU( "CODE_ASSIGN agregat vers composant dynamique (etape 2)", SRC_EXP );
	  end if;
	  declare
	    DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    PUT_LINE( "VAR " & DESC & ", Q" );
	    EXPRESSIONS.CODE_SELECTED( DST_NAME, IS_SOURCE => FALSE );				-- @descripteur
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	    CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, DST_NAME ) ) );		-- @DST
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );									-- LEN
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	  end;
	  return;
	end if;

```

