# Corrections agrégats -- TLALOC expander

Effet mesuré sur la campagne ACVC-C (même compilateur T1 gnat avant et après) : **+13 PASSED, aucun PASSED perdu** ;
26 plantages deviennent des TROU explicites (multi-dimensions, conversion, allocateur...), 18 tests tournent
désormais et échouent plus loin (bornes des littéraux chaîne notamment).

Trois sites traités :

1. `CODE_ARRAY_AGGREGATE_OPERAND` (opérande d'agrégat de `&`, `=`, `<`... ; 31 tests) : agrégat **positionnel**
   sans contrainte applicable, bornes selon LRM 4.3.2(7) : FST = S'FIRST du sous-type d'indice, LST = FST + N - 1.
   Paramètre `CONTRAINTE_APPLICABLE` : quand le contexte fournit une contrainte d'indice applicable (sous-type de
   retour contraint), `others` et positionnel prennent les bornes de ce sous-type. Intervalles de choix lus par
   `CODE_DISCRETE_RANGE_BOUND` (couvre `'RANGE` et sous-type discret, pas seulement `DN_RANGE`).
   Refus bruyants : multi-dimensions (info 1-dim, dette D6) ; nommé sans intervalle.
2. `CODE_RECORD_EQUALITY` (opérande agrégat d'une égalité de records ; 26 tests) : temporaire de cadre de taille
   statique, rempli par `CODE_AGGREGATE`.
3. `CODE_RETURN` (`return (agrégat)` d'une fonction à résultat tableau ; 18 tests) : passe par `CODE_ARRAY_OPERAND`
   avec le sous-type de retour comme contrainte applicable.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer. Les tabulations sont celles du source.
Ordre : de haut en bas dans chaque fichier ; les numéros de ligne ont changé après chaque insertion, d'où les ancres.


## `expander-expressions.adb`

### CODE_ARRAY_AGGREGATE_OPERAND : profil

**Ancre**

```ada


			----------------------------
```

**Bloc à remplacer**

```ada
	  procedure	CODE_ARRAY_AGGREGATE_OPERAND		( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE )
```

**Bloc à insérer à la place**

```ada
	  procedure	CODE_ARRAY_AGGREGATE_OPERAND		( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
							  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
```

### CODE_ARRAY_AGGREGATE_OPERAND : deux variables locales

**Ancre**

```ada

	    AGG_TYPE	: TREE := D( SM_EXP_TYPE, AGG );
	    RNG		: TREE := TREE_VOID;
```

**Bloc à insérer après l'ancre**

```ada
	    CTX_TYPE	: TREE := FULL_TYPE_VIEW( CONTEXT_TYPE );
	    BORNES_DU_CONTEXTE : BOOLEAN := FALSE;
```

### CODE_ARRAY_AGGREGATE_OPERAND : sous-programmes locaux NB_POSITIONNELS, CODE_INDEX_SUBTYPE_FIRST, AVEC_OTHERS, NB_DIMENSIONS, CODE_CONTEXT_BOUND

**Ancre**

```ada

	    end	AGGREGATE_RANGE;
		---------------
```

**Bloc à insérer après l'ancre**

```ada


			---------------
	    function	NB_POSITIONNELS		return NATURAL
	    is		---------------
	      -- Nombre de composants d'un agregat PUREMENT positionnel ; 0 des
	      -- qu'une association nommee (ou others) est presente.
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		return  0;
	        end if;
	        N := N + 1;
	      end loop;
	      return  N;

	    end	NB_POSITIONNELS;
		---------------


			------------------------
	    procedure	CODE_INDEX_SUBTYPE_FIRST
	    is		------------------------
	      -- Empile S'FIRST, S sous-type d'indice (premiere dimension) du type de
	      -- base du contexte. Litteral d'enumeration DEFINISSANT : SM_REP direct
	      -- (meme regle que STATIC_BOUND_VALUE de TYPES_DECLS).
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, BASE_TYPE ) );				-- DN_ARRAY : sm_index_s (diana.idl)
	      IDX_TYPE	: TREE;
	      IDX_RANGE	: TREE;
	      FST		: TREE;
	    begin
	      POP( IDX_S, IDX_TYPE );
	      if  IDX_TYPE.TY = DN_INDEX  then							-- idiome ADD_INDEX_DIMENSION
	        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	      end if;
	      IDX_RANGE := D( SM_RANGE, IDX_TYPE );

	      if  IDX_RANGE.TY = DN_RANGE  then
	        FST := D( AS_EXP1, IDX_RANGE );
	        if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, FST ) ) );
	        else
		CODE_EXP( FST );
	        end if;
	      else
	        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => FALSE );
	      end if;

	    end	CODE_INDEX_SUBTYPE_FIRST;
		------------------------


			-----------
	    function	AVEC_OTHERS		return BOOLEAN
	    is		-----------
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH		: TREE;
	    begin
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY = DN_CHOICE_OTHERS  then
		    return  TRUE;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  FALSE;

	    end	AVEC_OTHERS;
		-----------


			-------------
	    function	NB_DIMENSIONS		return NATURAL
	    is		-------------
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) ) ) );
	      IDX	: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( IDX_S )  loop
	        POP( IDX_S, IDX );
	        N := N + 1;
	      end loop;
	      return  N;

	    end	NB_DIMENSIONS;
		-------------


			------------------
	    procedure	CODE_CONTEXT_BOUND	( IS_LAST :BOOLEAN )
	    is		------------------
	      -- Borne de la 1re dimension du sous-type CONTRAINT du contexte, lue
	      -- dans son bloc info (idiome 'FIRST/'LAST de marque de type tableau).
	    begin
	      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
	      if  IS_LAST  then
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._LST_1" );
	      else
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_1" );
	      end if;

	    end	CODE_CONTEXT_BOUND;
		------------------
```

### CODE_ARRAY_AGGREGATE_OPERAND : calcul des bornes (remplace le raise PROGRAM_ERROR et l'ancien bloc FST/LST/COUNT)

**Ancre**

```ada

	    RNG := AGGREGATE_RANGE;

```

**Bloc à remplacer**

```ada
	    if RNG = TREE_VOID then
	      PUT_LINE( "; CODE & concat : aggregate operand sans range explicite" );
	      raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
	    if  NB_DIMENSIONS > 1  then
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions (info 1-dim, dette D6)", AGG );
	    end if;

	    -- Contrainte d'indice APPLICABLE (LRM 4.3.2 : resultat de fonction a
	    -- sous-type de retour contraint...) : others et positionnel prennent
	    -- les bornes du sous-type contraint.
	    BORNES_DU_CONTEXTE := CONTRAINTE_APPLICABLE
				and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY
				and then  ( AVEC_OTHERS  or else  NB_POSITIONNELS > 0  or else  RNG = TREE_VOID );

	    if  not BORNES_DU_CONTEXTE  and then  ( AVEC_OTHERS  or else  ( RNG = TREE_VOID  and then  NB_POSITIONNELS = 0 ) )  then
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat nomme sans choix intervalle (ou others hors contexte contraint)", AGG );	--| bornes = min..max des choix (LRM 4.3.2) : a faire
```

### CODE_ARRAY_AGGREGATE_OPERAND : calcul des bornes (suite) -- trois sources de bornes

**Ancre**

```ada
	    PUT_LINE( "  VAR _LST_1,    D" );
	    PUT_LINE( "end namespace" );

```

**Bloc à remplacer**

```ada
	    -- FST_1
	    CODE_EXP( D( AS_EXP1, RNG ) );
	    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );

	    -- LST_1, en gardant une copie pour COUNT
	    CODE_EXP( D( AS_EXP2, RNG ) );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );

	    -- COUNT = LST - FST + 1
	    CODE_EXP( D( AS_EXP1, RNG ) );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "INC" );
	    PUT_LINE( tab & "CLAMP0" );
```

**Bloc à insérer à la place**

```ada
	    if  BORNES_DU_CONTEXTE  and then  NB_POSITIONNELS = 0  then

	      CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	      CODE_CONTEXT_BOUND( IS_LAST => TRUE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

	    elsif  RNG /= TREE_VOID  then

	      -- FST_1
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );

	      -- LST_1, en gardant une copie pour COUNT
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );

	      -- COUNT = LST - FST + 1
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

	    else
	      -- AGREGAT POSITIONNEL : LRM 4.3.2(7), FST = borne de la contrainte
	      -- applicable s'il y en a une, sinon S'FIRST du sous-type d'indice
	      -- (operande de "&", de "=", de "<"...) ; LST = FST + N - 1, COUNT = N.
	      if  BORNES_DU_CONTEXTE  then
	        CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      else
	        CODE_INDEX_SUBTYPE_FIRST;
	      end if;
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS - 1 ) );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS ) );
	    end if;
```

### CODE_ARRAY_OPERAND : profil

**Ancre**

```ada


			------------------
```

**Bloc à remplacer**

```ada
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE )
```

**Bloc à insérer à la place**

```ada
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
```

### CODE_ARRAY_OPERAND : transmission du paramètre

**Ancre**

```ada
	      CODE_EXP( E );

	    elsif E.TY = DN_AGGREGATE then
```

**Bloc à remplacer**

```ada
	      CODE_ARRAY_AGGREGATE_OPERAND( E, ANON, CONTEXT_TYPE );
```

**Bloc à insérer à la place**

```ada
	      CODE_ARRAY_AGGREGATE_OPERAND( E, ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );
```

### CODE_RECORD_EQUALITY.OPERAND_DATA_ADDRESS : opérande agrégat

**Ancre**

```ada
    is		--------------------
    begin
      if  E.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
        PUT_LINE( "; CODE_RECORD_EQUALITY : operande agregat non supporte" );
        raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
			--| Operande AGREGAT (R = (1, 2), LRM 4.5.2) : temporaire de cadre a la
			--| taille STATIQUE du record, rempli par CODE_AGGREGATE (qui consomme
			--| l'adresse empilee), puis @data du temporaire -- meme contrat que
			--| CODE_COMPOSITE_DATA_ADDRESS. Idiome du doublet anonyme des actuels.
        declare
	ANON		:constant STRING	:= ANONYMOUS_NAME_AT( E );
	LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	REC_TYPE		: TREE		:= FULL_TYPE_VIEW( CONTEXT_TYPE );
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

	PUT_LINE( "VAR" & tab & ANON & "__dat, " & IMAGE( ( SIZE_BITS + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "__dat" );
	CODE_AGGREGATE( E, REC_TYPE );
	PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "__dat" );						-- @data du temporaire
        end;
        return;
```


## `expander-instructions.adb`

### CODE_RETURN : return d'un agrégat tableau

**Ancre**

```ada
			--| a la WRAP_COMPOSITE_ACTUAL_DOUBLET (use__info du type).
	      CODI.TROU( "CODE_RETURN tableau : source reference de composant (@data)", EXP );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  EXP.TY = DN_AGGREGATE  then
		-- return ( ... ) : CODE_EXP n'a pas de type de contexte pour l'agregat
		-- (CODE_AGGREGATE : « type contexte absent »).  Doublet anonyme de
		-- l'operande d'agregat, le SOUS-TYPE DE RETOUR fournissant la contrainte
		-- d'indice applicable (LRM 4.3.2) : others et positionnel en tirent
		-- leurs bornes s'il est contraint.
	      EXPRESSIONS.CODE_ARRAY_OPERAND( EXP, "RET_AGG_" & NEW_LABEL, CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ),
					CONTRAINTE_APPLICABLE => TRUE );

```


## `expander.adb`

### Spécification EXPRESSIONS : paramètre CONTRAINTE_APPLICABLE de CODE_ARRAY_OPERAND

**Ancre**

```ada
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_ARRAY_OPERAND	( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_ARRAY_OPERAND	( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE;
				  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );					--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
```

