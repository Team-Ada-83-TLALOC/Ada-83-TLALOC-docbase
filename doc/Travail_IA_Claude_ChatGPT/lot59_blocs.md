# Lot 59 - formes de nom d'une tranche (appel, tranche, acces contraint, nom etendu), tranche destination controlee

Sur le lot 58 (`d5d852f9` + `lot58.patch`). Catégorie choisie : la famille de TROU la plus nombreuse, « CODE_SLICE forme de nom » (17 tests), avec ce qu'il fallait pour que ses tests passent jusqu'au bout.

- **Préfixes d'une tranche** : appel de fonction `F (X) (L .. H)` et tranche de tranche `A (2 .. 5) (3 .. 4)` — le préfixe est une valeur tableau dont le doublet donne @données et FST (info [+8]) ; déréférence implicite d'un accès à tableau **contraint** `P (L .. H)`, `G (X) (L .. H)` (bornes du désigné, accès null → CONSTRAINT_ERROR) ; nom étendu d'objet `PK.V (L .. H)`, traité comme le nom simple (avant : FST du préfixe ignoré, tranche décalée).
- **Indexation** d'une tranche `H (2 .. 3) (2)` et d'un appel rendant un accès à tableau contraint `F2 (3)`.
- **Tranche destination** (`S (2 .. 4) := V`) : copie par `CODE_COPIE_TABLEAU` (longueurs contrôlées, LRM 5.2.1) ; avant, longueur de la destination sans contrôle.
- **`F'RANGE`**, préfixe appel de fonction : bornes lues dans l'info de la valeur rendue (pour `'RANGE`, une évaluation de l'appel par borne : limite connue).
- **`T'LENGTH`**, marque à sous-type d'indice dynamique : longueur calculée par la règle C2 (plantait sur `DI`).
- **`T'SIZE` / `T'BASE'SIZE`** d'un tableau non contraint (LRM 13.7.2) : taille du plus grand objet, indices statiques (rendait −1, ou la taille de `T`).
- **Fonction dérivée** (`TYPE T IS NEW PARENT (5 .. 7)`, `PARENT` non contraint) : le lieu-résultat suit la spécification du **parent**, dont le corps s'exécute (lot 11) ; avant, le corps écrivait ses bornes dans le patron de `T`, écrasé (`T'FIRST = 2` après l'appel).

Campagnes : T1 et T2 983 → **1021** (+38), 0 perdu, TROU 81 → 63. Point fixe 9 872 368 octets. Le lot change le code généré de TLALOC (contrôle des tranches destination, ≈ 45 affectations dans ses sources) : le T2 du lot 58 compilant ces sources donne un `T_a` différent, mais `T_a` recompilant ces sources redonne exactement le T2 de la voie T1. Témoin `tranche1` (dans le patch) ; 101 témoins passent avec T1 et T2.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-appels.adb`

### ORIGINE_SI_DERIVE (nouvelle, avant PREPARE_FUNCTION_RESULT_PLACE)

**Ancre**

```ada
      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );

  end	PREPARE_ARRAY_RESULT_PLACE;
	--------------------------


```

**Bloc à insérer après l'ancre**

```ada
			-----------------
  function		ORIGINE_SI_DERIVE		( FUNC_DEF :TREE )	return TREE
  is			-----------------
			--| Lot 59 : l'appel d'une fonction DERIVEE execute le corps du PARENT
			--| (SUBPROGRAM_ORIGIN, lot 11) : le lieu-resultat suit le protocole du
			--| parent.  TYPE T IS NEW PARENT (5 .. 7), PARENT non contraint : le
			--| derive rend T (contraint), mais le corps du parent ecrit ses bornes
			--| dans l'info du doublet-resultat -- qui etait le PATRON de T, ecrase
			--| (T'FIRST = 2 apres l'appel, c34005a).  Autres fonctions : inchange.
  begin
    if  FUNC_DEF /= TREE_VOID
      and then  D( SM_UNIT_DESC, FUNC_DEF ) /= TREE_VOID
      and then  D( SM_UNIT_DESC, FUNC_DEF ).TY = DN_DERIVED_SUBPROG
    then
      return  CODI.SUBPROGRAM_ORIGIN( FUNC_DEF );
    end if;
    return  FUNC_DEF;
  end	ORIGINE_SI_DERIVE;
	-----------------

```

### PREPARE_FUNCTION_RESULT_PLACE : spécification de l'origine d'une fonction dérivée

**Ancre**

```ada
			--| LEX.TOKEN_STRING prefixe depuis PAR_PHASE -> NULL_PR).
			--| Quatrieme occurrence du motif "preparation dupliquee ici,
			--| absente la" : le dispatch de CODE_FUNCTION_CALL
			--| (DN_USED_NAME_ID) est transplante tel quel et PARTAGE par les
			--| deux sites.  CONTEXT=TREE_VOID + resultat composite : ne peut
			--| plus passer silencieusement (ANONYMOUS_NAME_AT aboiera).
```

**Bloc à remplacer**

```ada
    FUNC_SPEC	: TREE	:= D( SM_SPEC, FUNC_DEF );
```

**Bloc à insérer à la place**

```ada
    FUNC_SPEC	: TREE	:= D( SM_SPEC, ORIGINE_SI_DERIVE( FUNC_DEF ) );
```


## `expander-expressions-attributs.adb`

### CODE_LENGTH : 'LENGTH d'une marque à sous-type d'indice dynamique

**Ancre**

```ada
	    NUM_DIM	: INTEGER		:= 1;
	    IDX_S : SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TS ) );
	    IDX_TYPE	: TREE;
	    RNG	: TREE;
	    LO, HI_B	: INTEGER;
	    LEN	: INTEGER;
```

**Bloc à remplacer**

```ada
	  begin
	    if  DIM_EXP /= TREE_VOID  then
	      NUM_DIM := DI( SM_VALUE, DIM_EXP );
	    end if;
	    for K in 1 .. NUM_DIM  loop
	      POP( IDX_S, IDX_TYPE );
	    end loop;
	    RNG	:= D( SM_RANGE, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada

	    function	VALEUR_ENTIERE	( E :TREE )	return BOOLEAN		--| lot 59 : SM_VALUE entier pose (statique)
	    is
	      VAL	: TREE	:= D( SM_VALUE, E );
	    begin
	      return  VAL /= TREE_VOID
		and then  ( ( VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL )  or else  VAL.TY = DN_NUM_VAL );
	    end	VALEUR_ENTIERE;

	  begin
	    if  DIM_EXP /= TREE_VOID  then
	      NUM_DIM := DI( SM_VALUE, DIM_EXP );
	    end if;
	    for K in 1 .. NUM_DIM  loop
	      POP( IDX_S, IDX_TYPE );
	    end loop;
	    RNG	:= D( SM_RANGE, IDX_TYPE );
	    if  RNG.TY /= DN_RANGE
	      or else  not VALEUR_ENTIERE( D( AS_EXP1, RNG ) )
	      or else  not VALEUR_ENTIERE( D( AS_EXP2, RNG ) )
	    then								--| lot 59 : sous-type d'indice DYNAMIQUE
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );		--| (SNI : -N .. N, c34005a, c36204a) :
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );		--| longueur calculee par la regle C2
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	      return;
	    end if;
```

### CODE_SIZE : T'SIZE / T'BASE'SIZE d'un tableau non contraint

**Ancre**

```ada
      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        TROU( "'SIZE prefixe non traite", PREFIX_DEFN );							--| vague 5 : TYPE_SPEC resterait indefini
      end if;
```

**Bloc à insérer après l'ancre**

```ada

      if  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  and then  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
			--| Lot 59 (LRM 13.7.2) : T'SIZE d'un type tableau NON contraint, ou T'BASE'SIZE
			--| d'un type tableau : nombre de bits du plus grand objet possible -- produit
			--| des longueurs des sous-types d'indice, s'ils sont statiques, par la taille
			--| d'un composant (c34005a : T'BASE'SIZE >= (LAST - FIRST + 1) * COMPONENT'SIZE ;
			--| rendait la taille de T, ou -1 pour la base).  Indices non statiques, ou
			--| produit trop grand : chemin historique ci-dessous.
        declare
	ARR	: TREE	:= FULL_TYPE_VIEW( TYPE_SPEC );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	BITS	: INTEGER	:= 0;
	LONG	: INTEGER;
	STATIQUE	: BOOLEAN	:= TRUE;

	function  ENTIER	( E :TREE )	return BOOLEAN	is
	  VAL	: TREE	:= D( SM_VALUE, E );
	begin
	  return  VAL /= TREE_VOID  and then  VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL;
	end	ENTIER;

        begin
	if  PREFIX_HAS_BASE  and then  ARR.TY = DN_CONSTRAINED_ARRAY  then
	  ARR := FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) );
	end if;
	if  ARR.TY = DN_ARRAY  then
	  BITS := COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) );
	  IDX_S := LIST( D( SM_INDEX_S, ARR ) );
	  while  STATIQUE  and then  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    if  IDX.TY = DN_INDEX  then
	      RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	    else
	      RNG := D( SM_RANGE, IDX );
	    end if;
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE
	      or else  not ENTIER( D( AS_EXP1, RNG ) )  or else  not ENTIER( D( AS_EXP2, RNG ) )
	    then
	      STATIQUE := FALSE;
	    else
	      LONG := DI( SM_VALUE, D( AS_EXP2, RNG ) ) - DI( SM_VALUE, D( AS_EXP1, RNG ) ) + 1;
	      if  LONG < 0  then  LONG := 0;  end if;
	      if  LONG > 0  and then  BITS > ( 2 ** 30 ) / LONG  then
	        STATIQUE := FALSE;
	      else
	        BITS := BITS * LONG;
	      end if;
	    end if;
	  end loop;
	  if  STATIQUE  then
	    PUT_LINE( tab & "LI" & tab & IMAGE( BITS ) );
	    return;
	  end if;
	end if;
        end;
      end if;
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED : prédicat DESIGNE_CONTRAINT_1D

**Ancre**

```ada

    NAME		: TREE	:= D( AS_NAME, INDEXED );
    DESC_DYN	: LABEL_TYPE	:= 0;						--| option B : /= 0 -> R.A(N), A composant dynamique,
											--| @descripteur dans la variable __DESC<n>
    DESC_N	: NATURAL		:= 1;						--| lot 55 : dimensions de ce composant

```

**Bloc à insérer après l'ancre**

```ada
		--------------------
    function	DESIGNE_CONTRAINT_1D	return BOOLEAN				--| lot 59 : NAME rend un acces a un
    is		--------------------					--| tableau contraint a une dimension
      ARR	: TREE	:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
      IDX_S	: SEQ_TYPE;
      IDX	: TREE;
    begin
      if  ARR = TREE_VOID  or else  ARR.TY /= DN_CONSTRAINED_ARRAY  then
        return  FALSE;
      end if;
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
      POP( IDX_S, IDX );
      return  IS_EMPTY( IDX_S );
    end	DESIGNE_CONTRAINT_1D;
	--------------------

```

### CODE_INDEXED : préfixe appel rendant un accès contraint, préfixe tranche

**Ancre**

```ada
	PUT_LINE( tab & "ADD" );
        end loop;
      end;
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  NAME.TY = DN_FUNCTION_CALL							--| lot 59 : F (X) (I), F rendant un acces
      and then  DESIGNE_CONTRAINT_1D							--| a tableau CONTRAINT a une dimension
    then										--| (c41103a) : dereference implicite,
											--| valeur d'acces = @donnees, bornes
											--| du designe (regle C2)
      declare
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
        IDX	: TREE;
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        EXP	: TREE;
        COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) ) );
      begin
        POP( IDX_S, IDX );
        POP( EXP_S, EXP );
        CODE_EXP( NAME );									-- @donnees du designe
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1 : acces null
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "LI" & tab & "0" );
	PUT_LINE( tab & "CEQ" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_EXP( EXP );
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
      return;
    end if;

    if  NAME.TY = DN_SLICE  then							--| lot 59 : H (2 .. 3) (2) (c41201d) : la
      declare										--| tranche, une dimension, en doublet ; ses
        PFX	:constant STRING	:= "__IXS" & NEW_LABEL;				--| bornes et la taille d'un composant sont
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| dans l'info (FST [+8], LST [+12],
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );			--| COMP_SIZ [+4], bits)
        EXP	: TREE;

        procedure  CHAMP	( OFS :STRING )	is
        begin
	PUT_LINE( tab & "LA" & tab & LVL & ", " & PFX );
	PUT_LINE( tab & "LA" & tab & "-1, 8" );
	PUT_LINE( tab & "LD" & tab & ", " & OFS );
        end	CHAMP;

      begin
        PUT_LINE( "VAR " & PFX & ", Q" );
        CODE_ARRAY_OPERAND( NAME, PFX & "_op", FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) );	-- @doublet de la tranche
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 0" );							-- @donnees
        POP( EXP_S, EXP );
        CODE_EXP( EXP );
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	PUT_LINE( tab & "DUP" );  CHAMP( "8" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );  CHAMP( "12" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CHAMP( "8" );
        PUT_LINE( tab & "SUB" );
        CHAMP( "4" );
        PUT_LINE( tab & "LI" & tab & "3" );
        PUT_LINE( tab & "SAR" );								-- bits -> octets
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
      return;
    end if;

```


## `expander-expressions-controles.adb`

### CODE_RANGE_ATTRIBUTE_BOUND : préfixe appel de fonction

**Ancre**

```ada
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
        end if;
        return;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  RAW_PREFIX.TY = DN_FUNCTION_CALL								--| lot 59 : F (X)'RANGE (c34005a...) :
        and then  ( FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) ).TY = DN_ARRAY				--| bornes lues dans l'info du doublet
		  or else  FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) ).TY = DN_CONSTRAINED_ARRAY )		--| de la valeur rendue (disposition
      then												--| d'un patron, comme un descripteur).
        declare											--| Pour 'RANGE, une evaluation par
	ARR	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) );			--| borne (limite connue).
	IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
	IDX	: TREE;
	NDIM	: NATURAL		:= 0;
        begin
	while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  NDIM := NDIM + 1;
	end loop;
	CODE_ARRAY_OPERAND( RAW_PREFIX, "__RAF" & NEW_LABEL, ARR );					-- @doublet de la valeur
	PUT_LINE( tab & "LA" & tab & "-1, 8" );								-- @info
	if  IS_LAST  then
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NDIM ) ) );
	else
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NDIM ) ) );
	end if;
        end;
        return;
      end if;

```


## `expander-expressions.adb`

### CODE_SLICE : OBJET_DU_PREFIXE, NOM_ETENDU_D_OBJET

**Ancre**

```ada
    DISCRETE_RANGE		: TREE	:= D( AS_DISCRETE_RANGE, SLICE );
    SLICE_TYPE		: TREE	:= D( SM_EXP_TYPE, SLICE );
    SLICE_ARRAY_TYPE	: TREE	:= SLICE_TYPE;
    SLICE_COMP_TYPE		: TREE;
    COMP_SIZE		: INTEGER;

```

**Bloc à insérer après l'ancre**

```ada
		----------------
    function	OBJET_DU_PREFIXE	return TREE					--| lot 59 : objet designe par un nom simple
    is		----------------					--| ou par un nom etendu (P.V), sinon vide
    begin
      if  NAME.TY = DN_USED_OBJECT_ID  then
        return  D( SM_DEFN, NAME );
      elsif  NAME.TY = DN_SELECTED
        and then  ( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_VARIABLE_ID
		  or else  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_CONSTANT_ID )
      then
        return  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) );
      end if;
      return  TREE_VOID;
    end	OBJET_DU_PREFIXE;
	----------------

		------------------
    function	NOM_ETENDU_D_OBJET	return BOOLEAN
    is		------------------
    begin
      return  NAME.TY = DN_SELECTED  and then  OBJET_DU_PREFIXE /= TREE_VOID;
    end	NOM_ETENDU_D_OBJET;
	------------------

```

### CODE_SLICE : déréférence implicite d'un accès à tableau contraint

**Ancre**

```ada
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

```

**Bloc à remplacer**

```ada
    elsif  NAME.TY = DN_SELECTED  then
```

**Bloc à insérer à la place**

```ada
    elsif  TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) ) /= TREE_VOID
	and then  TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) ).TY = DN_CONSTRAINED_ARRAY  then
			--| Lot 59 : dereference IMPLICITE d'un acces a tableau CONTRAINT (P (L .. H), F (X) (L .. H),
			--| F rendant un acces ; c41203a) : pas d'en-tete (Q1b ne vaut que pour le non contraint),
			--| valeur d'acces = @donnees ; FST(prefixe) par les sous-types d'indice du designe, comme
			--| la branche DN_ALL ci-dessous.  Acces null : CONSTRAINT_ERROR (LRM 4.1).
      declare
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
        IDX	: TREE;
      begin
        CODE_EXP( NAME );									-- @donnees du designe
        if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
        POP( IDX_S, IDX );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );				-- FIRST(prefixe)
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
    elsif  NAME.TY = DN_SELECTED  and then  not NOM_ETENDU_D_OBJET  then
```

### CODE_SLICE : nom étendu d'objet traité comme le nom simple

**Ancre**

```ada
	    PUT_LINE( tab & "MUL" );
	    PUT_LINE( tab & "ADD" );
	  end;
        end if;
      end;

```

**Bloc à remplacer**

```ada
    elsif  NAME.TY = DN_USED_OBJECT_ID  then
      declare
        DEFN		: TREE		:= D( SM_DEFN, NAME );
```

**Bloc à insérer à la place**

```ada
    elsif  NAME.TY = DN_USED_OBJECT_ID  or else  NOM_ETENDU_D_OBJET  then				--| lot 59 : P.V (L .. H), nom etendu d'un
      declare										--| objet (c41203a) : comme le nom simple
        DEFN		: TREE		:= OBJET_DU_PREFIXE;
```

### CODE_SLICE : préfixe appel de fonction ou tranche

**Ancre**

```ada
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

```

**Bloc à remplacer**

```ada
    else
      TROU( "CODE_SLICE forme de nom", NAME );								--| vague 5 : adresse de base absente ;
												--| reste : prefixe tranche-de-tranche, appel,
												--| .all vers designe NON contraint (Q1b)
```

**Bloc à insérer à la place**

```ada
    elsif  NAME.TY = DN_FUNCTION_CALL  or else  NAME.TY = DN_SLICE  then
			--| Lot 59 : prefixe appel de fonction F (X) (L .. H) ou tranche T (A .. B) (L .. H).
			--| Le prefixe est une VALEUR tableau a une dimension : son @doublet (regle n 112)
			--| donne @donnees en [+0] et l'info des bornes de l'objet en [+8], FST en [info+8]
			--| (disposition d'un patron 1-dim, comme CODE_COPIE_TABLEAU).  Pas de re-evaluation.
      declare
        PFX	:constant STRING	:= "__SLP" & NEW_LABEL;
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & PFX & ", Q" );
        CODE_ARRAY_OPERAND( NAME, PFX & "_op", FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) );		-- @doublet du prefixe
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 0" );								-- @donnees du prefixe
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
        PUT_LINE( tab & "LA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 8" );								-- @info du prefixe
        PUT_LINE( tab & "LD" & tab & ", 8" );								-- FIRST(prefixe)
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    else
      TROU( "CODE_SLICE forme de nom", NAME );								--| vague 5 : adresse de base absente ;
												--| reste : .all vers designe NON contraint (Q1b)
```


## `expander-instructions.adb`

### CODE_ASSIGN : tranche destination, copie contrôlée

**Ancre**

```ada
	end if;

        end	DESTINATION_USED_OBJECT_ID;
		--------------------------

      elsif  DST_NAME.TY = DN_SLICE  then								-- AFFECTATION A UNE TRANCHE
```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_SLICE( DST_NAME );

        if  SRC_EXP.TY = DN_AGGREGATE  then
	PUT_LINE( tab & "DROP" );
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), D( AS_DISCRETE_RANGE, DST_NAME ) );

        elsif SRC_EXP.TY = DN_SLICE then
      -- Source slice : laisse @src, len_src
	EXPRESSIONS.CODE_SLICE( SRC_EXP, IS_DESTINATION => TRUE );

      -- On copie avec la longueur destination.
      -- Pile avant DROP : @dst, len_dst, @src, len_src
      -- Pile après DROP : @dst, len_dst, @src
	PUT_LINE( tab & "DROP" );
	PUT_LINE( tab & "BLKMOV" );									-- COPY_BLOCK;	- @DST @SRC LEN

        else
	EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	PUT_LINE( tab & "BLKMOV" );									-- COPY_BLOCK;	- @DST @SRC LEN
```

**Bloc à insérer à la place**

```ada
        if  SRC_EXP.TY = DN_AGGREGATE  then
	EXPRESSIONS.CODE_SLICE( DST_NAME );
	PUT_LINE( tab & "DROP" );
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), D( AS_DISCRETE_RANGE, DST_NAME ) );

        else										--| lot 59 (LRM 5.2.1) : la tranche
	declare									--| destination en doublet (mode source
	  N	:constant STRING	:= NEW_LABEL;					--| de CODE_SLICE : bornes de la
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| tranche), copie a longueurs
	  DD	:constant STRING	:= "__AFV" & N;					--| controlees (c52104c, sous-test 8 :
	  DIC	:constant STRING	:= "__AFW" & N;					--| avant, longueur de la destination
	begin									--| sans controle)
	  PUT_LINE( "VAR " & DD & ", Q" );
	  PUT_LINE( "VAR " & DIC & ", Q" );
	  EXPRESSIONS.CODE_SLICE( DST_NAME, IS_DESTINATION => FALSE );			-- @doublet de la tranche
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA" & tab & "-1, 0" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	  PUT_LINE( tab & "LA" & tab & "-1, 8" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), DD, DIC );
	end;
```

