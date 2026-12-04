# Lot 60 - clauses de representation d'enumeration (modele des positions), appartenance evaluee une fois

Sur le lot 59. **Soumis à la validation de la note `claude/conception_representation_enumeration.md`.** Famille de TROU la plus nombreuse après le lot 59 : « rep-clause d'ENUMERATION » (15 tests).

- **Modèle des positions** : la valeur d'un énuméré, à l'exécution, est sa position partout (`SM_POS` au lieu de `SM_REP` en 16 sites, remplacement mécanique), comme les valeurs statiques du frontal ; la clause ne produit rien. Sans clause, `SM_REP = SM_POS` : aucun changement de code. Limite connue : `UNCHECKED_CONVERSION` rendrait la position, pas le code.
- **Appartenance** (LRM 4.5.2) : l'expression est évaluée une seule fois (deux fois avant ; jamais pour une marque = type de base, d'où c35507i) ; flottants comparés par `FCGE` ; marques flottantes et fixes acceptées (plantaient).
- **`X'LENGTH`**, `X` de sous-type tableau anonyme : déplacements numériques (`_T.LST_1` introuvable).

Campagnes : T1 et T2 1 021 → **1 037** (+16), 0 perdu, TROU 63 → 48. Point fixe 9 845 560 octets. Le lot change le code généré de TLALOC (appartenances) : `T_a` diffère, `T_b` = T2t. Témoin `membre1` (dans le patch) ; 102 témoins passent avec T1 et T2.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_ENUM_LITERAL_S : table des littéraux en positions

**Ancre**

```ada
      LAST_LITERAL		: TREE;
    begin
      while  not IS_EMPTY( ENUM_LITERAL_SEQ )  loop
        POP( ENUM_LITERAL_SEQ, ENUM_LITERAL_ID );
        declare
	ENUM_ID_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ENUM_LITERAL_ID ) );
```

**Bloc à remplacer**

```ada
	REP		: INTEGER		:= DI( SM_REP, ENUM_LITERAL_ID );
        begin
	if  MIN_REP > REP  then MIN_REP := REP; end if;
	if  MAX_REP < REP  then MAX_REP := REP; end if;
	if  ENUM_ID_STR /= "'""'"
	then  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", """ & ENUM_ID_STR & """" );
	else  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", ""'""""'""" );
	end if;
        end;
        LAST_LITERAL := ENUM_LITERAL_ID;
      end loop;
      DI( CD_LAST, ENUM_LITERAL_S, DI ( SM_REP, LAST_LITERAL ) );
```

**Bloc à insérer à la place**

```ada
	REP		: INTEGER		:= DI( SM_POS, ENUM_LITERAL_ID );
        begin
	if  MIN_REP > REP  then MIN_REP := REP; end if;
	if  MAX_REP < REP  then MAX_REP := REP; end if;
	if  ENUM_ID_STR /= "'""'"
	then  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", """ & ENUM_ID_STR & """" );
	else  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", ""'""""'""" );
	end if;
        end;
        LAST_LITERAL := ENUM_LITERAL_ID;
      end loop;
      DI( CD_LAST, ENUM_LITERAL_S, DI ( SM_POS, LAST_LITERAL ) );
```

### STATIC_BOUND_VALUE : littéral en position

**Ancre**

```ada
	  LIRE_SM_VALUE( BOUND, VAL, OK );
	  if  OK  then  return;  end if;
	end if;

	DEFN := D( SM_DEFN, BOUND );
	if  DEFN.TY = DN_ENUMERATION_ID  or else  DEFN.TY = DN_CHARACTER_ID  then
```

**Bloc à remplacer**

```ada
	  VAL := DI( SM_REP, DEFN );  OK := TRUE;
	elsif  DEFN.TY = DN_NUMBER_ID  then
	  STATIC_BOUND_VALUE( D( SM_INIT_EXP, DEFN ), VAL, OK );						-- nombre nomme (LRM 3.2.2)
	end if;

      when  DN_ENUMERATION_ID  |  DN_CHARACTER_ID  =>							-- borne = litteral DEFINISSANT
	VAL := DI( SM_REP, BOUND );
```

**Bloc à insérer à la place**

```ada
	  VAL := DI( SM_POS, DEFN );  OK := TRUE;
	elsif  DEFN.TY = DN_NUMBER_ID  then
	  STATIC_BOUND_VALUE( D( SM_INIT_EXP, DEFN ), VAL, OK );						-- nombre nomme (LRM 3.2.2)
	end if;

      when  DN_ENUMERATION_ID  |  DN_CHARACTER_ID  =>							-- borne = litteral DEFINISSANT
	VAL := DI( SM_POS, BOUND );
```

### COMPILE_ARRAY_TYPE_DIMENSION (commentaire)

**Ancre**

```ada
      elsif  IDX_TYPE.TY = DN_ENUMERATION  then
	-- Index par MARQUE DE TYPE enumere : array (NODE_NAME) of ...
	-- (chemin sans INDEX_CONSTRAINT ; les plages explicites passent,
	-- elles, par HAS_RANGES / CODE_DISCRETE_RANGE_BOUND).
	-- Les bornes vivent dans SM_RANGE du type_spec ; ce sont des
	-- litteraux (definissants ou used names) : STATIC_BOUND_VALUE
```

**Bloc à remplacer**

```ada
	-- rend leur SM_REP, coherent avec le LI SM_REP emis au runtime
```

**Bloc à insérer à la place**

```ada
	-- rend leur SM_POS, coherent avec le LI SM_POS emis au runtime (lot 60)
```


## `expander-declarations.adb`

### CODE_NAMED_REP : la clause d'énumération ne produit rien (modèle des positions)

**Ancre**

```ada

    elsif  NAMED_REP.TY = DN_LENGTH_ENUM_REP
    then
			--| Reclassement n 3 (recensement auto-compilation, 28/07) :
			--| le noeud couvre DEUX clauses, sorts distincts.
      if  D( AS_EXP, NAMED_REP ).TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
			--| for T use (...) : representation d'ENUMERATION.  Les
			--| VALEURS sont pliees (SM_REP partout) mais la machinerie
			--| ORDINALE ne l'est pas ('POS/'VAL identite, 'SUCC/'PRED
			--| par INC/DEC, indexation par la valeur) : rep /= pos
			--| donnerait du code faux.  Reste TROU -- dossier n 117-bis.
        CODI.TROU( "rep-clause d'ENUMERATION (machinerie ordinale non auditee, n 117-bis)", NAMED_REP );
```

**Bloc à insérer à la place**

```ada
			--| for T use (...) : representation d'ENUMERATION.  Lot 60,
			--| modele des POSITIONS (note conception_representation_enumeration) :
			--| la valeur d'un enumere est sa position partout dans le code
			--| genere ('POS/'VAL identite, 'SUCC/'PRED par INC/DEC,
			--| indexation, CASE, 'IMAGE), comme les valeurs statiques du
			--| frontal (SM_VALUE = SM_POS).  Les codes (SM_REP) ne servent
			--| qu'a une conversion non controlee, non traitee (limite connue).
        null;											--| INTENTIONNEL (cf. ci-dessus)
```

### CODE_BORNE_SOUS_TYPE (commentaire)

**Ancre**

```ada


			--------------------
  procedure		CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN )
  is			--------------------
	-- Option B : empile FIRST ou LAST d'un sous-type discret (litteral
```

**Bloc à remplacer**

```ada
	-- d'enumeration DEFINISSANT : SM_REP, regle de STATIC_BOUND_VALUE).
    FT		: TREE	:= CODI.FULL_TYPE_VIEW( T );
    RNG		: TREE;
    E		: TREE;
  begin
    if  FT.TY = DN_INDEX  then
      FT := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FT ) );
    end if;
    RNG := D( SM_RANGE, FT );
    if  RNG.TY = DN_RANGE  then
      if  IS_LAST  then  E := D( AS_EXP2, RNG );  else  E := D( AS_EXP1, RNG );  end if;
      if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, E ) ) );
```

**Bloc à insérer à la place**

```ada
	-- d'enumeration DEFINISSANT : SM_POS, regle de STATIC_BOUND_VALUE, lot 60).
    FT		: TREE	:= CODI.FULL_TYPE_VIEW( T );
    RNG		: TREE;
    E		: TREE;
  begin
    if  FT.TY = DN_INDEX  then
      FT := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FT ) );
    end if;
    RNG := D( SM_RANGE, FT );
    if  RNG.TY = DN_RANGE  then
      if  IS_LAST  then  E := D( AS_EXP2, RNG );  else  E := D( AS_EXP1, RNG );  end if;
      if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, E ) ) );
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### BORNE_INDICE : littéral en position

**Ancre**

```ada
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
      IDX_RANGE := D( SM_RANGE, IDX_TYPE );
      if  IDX_RANGE.TY = DN_RANGE  then
        if  IS_LAST  then  B := D( AS_EXP2, IDX_RANGE );  else  B := D( AS_EXP1, IDX_RANGE );  end if;
        if  B.TY = DN_ENUMERATION_ID  or else  B.TY = DN_CHARACTER_ID  then
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, B ) ) );
```

**Bloc à insérer à la place**

```ada
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, B ) ) );
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_INDEX_SUBTYPE_FIRST (commentaire)

**Ancre**

```ada


			------------------------
	    procedure	CODE_INDEX_SUBTYPE_FIRST
	    is		------------------------
	      -- Empile S'FIRST, S sous-type d'indice (premiere dimension) du type de
```

**Bloc à remplacer**

```ada
	      -- base du contexte. Litteral d'enumeration DEFINISSANT : SM_REP direct
```

**Bloc à insérer à la place**

```ada
	      -- base du contexte. Litteral d'enumeration DEFINISSANT : SM_POS direct
```

### CODE_INDEX_SUBTYPE_FIRST : littéral en position

**Ancre**

```ada
	      end if;
	      IDX_RANGE := D( SM_RANGE, IDX_TYPE );

	      if  IDX_RANGE.TY = DN_RANGE  then
	        FST := D( AS_EXP1, IDX_RANGE );
	        if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
```

**Bloc à remplacer**

```ada
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, FST ) ) );
```

**Bloc à insérer à la place**

```ada
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
```

### INDICE_FIRST : littéral en position

**Ancre**

```ada
		IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	        end if;
	        IDX_RANGE := D( SM_RANGE, IDX_TYPE );
	        if  IDX_RANGE.TY = DN_RANGE  then
		FST := D( AS_EXP1, IDX_RANGE );
		if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
```

**Bloc à remplacer**

```ada
		  PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, FST ) ) );
```

**Bloc à insérer à la place**

```ada
		  PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
```

### BORNES_DIM : littéral en position

**Ancre**

```ada
		    IDX_RANGE := D( SM_RANGE, IDX_TYPE );
		    PUT_LINE( tab & "LD  " & LVL & ", " & LST_V );
		    if  IDX_RANGE.TY = DN_RANGE
		      and then  ( D( AS_EXP2, IDX_RANGE ).TY = DN_ENUMERATION_ID
				or else  D( AS_EXP2, IDX_RANGE ).TY = DN_CHARACTER_ID )
		    then
```

**Bloc à remplacer**

```ada
		      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, D( AS_EXP2, IDX_RANGE ) ) ) );
```

**Bloc à insérer à la place**

```ada
		      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, D( AS_EXP2, IDX_RANGE ) ) ) );
```


## `expander-expressions-attributs.adb`

### CODE_LENGTH, préfixe objet : déplacements numériques dans l'info

**Ancre**

```ada
      if  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
        PREFIX_DEFN := D( SM_OBJ_TYPE, PREFIX_DEFN );
      end if;

      declare
        ARRAY_LVL		: INTEGER		:= DI( CD_LEVEL, PREFIX_DEFN );
```

**Bloc à remplacer**

```ada
        PREFIX_TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, PREFIX_TYPE ) ) );
        DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
        NUM_DIM		: INTEGER		:= 1;
     begin
        if  DIM_EXP /= TREE_VOID  then
	NUM_DIM := DI( SM_VALUE, DIM_EXP );
        end if;

        if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then							-- On a juste l'adresse de la VAR disp

	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & ", " & PREFIX_TYPE_STR & ".LST_" & IMAGE( NUM_DIM ) );			-- Offset LST_n
	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & ", " & PREFIX_TYPE_STR & ".FST_" & IMAGE( NUM_DIM ) );			-- Offset FST_n
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );

        else
	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT( CHN_PREFIX & "__u" & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );
	PUT_LINE( PREFIX_TYPE_STR & ".LST_" & IMAGE( NUM_DIM ) );

	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT(  CHN_PREFIX & "__u" & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );
	PUT_LINE( PREFIX_TYPE_STR & ".FST_" & IMAGE( NUM_DIM ) );
```

**Bloc à insérer à la place**

```ada
        DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
        NUM_DIM		: INTEGER		:= 1;
        NB_DIM		: INTEGER		:= 0;						--| lot 60 : deplacements NUMERIQUES dans
        IDX_S		: SEQ_TYPE;							--| l'info (disposition d'un patron,
        IDX		: TREE;								--| DESC_FST / DESC_LST) : un objet de
     begin										--| sous-type ANONYME n'a pas de _<nom>
        if  DIM_EXP /= TREE_VOID  then							--| portant FST_k / LST_k (symbole
	NUM_DIM := DI( SM_VALUE, DIM_EXP );						--| introuvable _T.LST_1)
        end if;
        IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( PREFIX_TYPE ) ) ) ) );
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	NB_DIM := NB_DIM + 1;
        end loop;

        if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then							-- On a juste l'adresse de la VAR disp

	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NB_DIM ) ) );		-- Offset LST_n
	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NB_DIM ) ) );		-- Offset FST_n
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );

        else
	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT( CHN_PREFIX & "__u" & "," );
	PUT_LINE( INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NB_DIM ) ) );

	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT(  CHN_PREFIX & "__u" & "," );
	PUT_LINE( INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NB_DIM ) ) );
```


## `expander-expressions-controles.adb`

### CODE_CONTROLE_TYPE_DE_BASE : littéral en position

**Ancre**

```ada
        LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
        LIT	: TREE;
        N	: INTEGER		:= 0;
      begin
        while  not IS_EMPTY( LITS )  loop
	POP( LITS, LIT );
```

**Bloc à remplacer**

```ada
	if  DI( SM_REP, LIT ) /= N  then
```

**Bloc à insérer à la place**

```ada
	if  DI( SM_POS, LIT ) /= N  then
```


## `expander-expressions-conversions.adb`

### COMPARAISON_GE (nouvelle), CODE_RANGE_MEMBERSHIP : une évaluation, FCGE

**Ancre**

```ada
    end if;

  end	CODE_QUALIFIED;
	--------------


```

**Bloc à remplacer**

```ada
			---------------------
  procedure		CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP :TREE )
  is			---------------------
    EXP  : TREE := D( AS_EXP, RANGE_MEMBERSHIP );
    RNG  : TREE := D( AS_RANGE, RANGE_MEMBERSHIP );
    OP   : TREE := D( AS_MEMBERSHIP_OP, RANGE_MEMBERSHIP );
  begin
  -- EXP >= FIRST
    CODE_EXP( EXP );
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
    PUT_LINE( tab & "CGE" );

  -- LAST >= EXP, équivalent EXP <= LAST
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
    CODE_EXP( EXP );
    PUT_LINE( tab & "CGE" );
```

**Bloc à insérer à la place**

```ada
			--------------
  function		COMPARAISON_GE	( EXP :TREE )	return STRING
  is			--------------
			--| Lot 60 : appartenance d'un reel FLOTTANT -> FCGE (CGE comparait les bits) ;
			--| fixes (entiers mis a l'echelle), entiers, enumerations -> CGE.
    T	: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, EXP ) );
  begin
    if  T /= TREE_VOID  and then  ( T.TY = DN_FLOAT  or else  T.TY = DN_UNIVERSAL_REAL )  then
      return  "FCGE";
    end if;
    return  "CGE";
  end	COMPARAISON_GE;
	--------------

			---------------------
  procedure		CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP :TREE )
  is			---------------------
    EXP  : TREE := D( AS_EXP, RANGE_MEMBERSHIP );
    RNG  : TREE := D( AS_RANGE, RANGE_MEMBERSHIP );
    OP   : TREE := D( AS_MEMBERSHIP_OP, RANGE_MEMBERSHIP );
    V    :constant STRING	:= "__MBS" & LABEL_STR( NEW_LABEL );			--| lot 60 (LRM 4.5.2) : EXP evaluee UNE
    LVL  :constant STRING	:= IMAGE( CODI.CUR_LEVEL );				--| fois (elle l'etait deux fois)
  begin
    PUT_LINE( "VAR " & V & ", Q" );
    CODE_EXP( EXP );
    PUT_LINE( tab & "SQ  " & LVL & ", " & V );

  -- EXP >= FIRST
    PUT_LINE( tab & "LQ  " & LVL & ", " & V );
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
    PUT_LINE( tab & COMPARAISON_GE( EXP ) );

  -- LAST >= EXP, équivalent EXP <= LAST
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
    PUT_LINE( tab & "LQ  " & LVL & ", " & V );
    PUT_LINE( tab & COMPARAISON_GE( EXP ) );
```

### CODE_TYPE_MEMBERSHIP : une évaluation, marques réelles, FCGE

**Ancre**

```ada
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "OUX" );
      end if;
      return;
    end if;

```

**Bloc à remplacer**

```ada
    if  TS.TY /= DN_INTEGER  and  TS.TY /= DN_ENUMERATION  then
      PUT_LINE( "; !! CODE_TYPE_MEMBERSHIP : MARQUE NON SCALAIRE " & NODE_NAME'IMAGE( TS.TY ) );
      raise PROGRAM_ERROR;										-- A FAIRE BRUYANT : lecon du stub
    end if;

    if  TS = D( SM_BASE_TYPE, TS )  then								-- marque = type de base, sans contrainte
      PUT_LINE( tab & "LI" & tab & "1" );								-- statiquement VRAI, mais il faut EMPILER
    else
      CODE_EXP( EXP );										-- EXP >= FST
      CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => FALSE );
      PUT_LINE( tab & "CGE" );
      CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => TRUE );							-- LST >= EXP
      CODE_EXP( EXP );
      PUT_LINE( tab & "CGE" );
      PUT_LINE( tab & "ET" );
```

**Bloc à insérer à la place**

```ada
    if  TS.TY /= DN_INTEGER  and  TS.TY /= DN_ENUMERATION
      and  TS.TY /= DN_FLOAT  and  TS.TY /= DN_FIXED							--| lot 60 : marques reelles (FCGE / CGE)
    then
      PUT_LINE( "; !! CODE_TYPE_MEMBERSHIP : MARQUE NON SCALAIRE " & NODE_NAME'IMAGE( TS.TY ) );
      raise PROGRAM_ERROR;										-- A FAIRE BRUYANT : lecon du stub
    end if;

    if  TS = D( SM_BASE_TYPE, TS )  then								-- marque = type de base, sans contrainte
      CODE_EXP( EXP );										--| lot 60 (LRM 4.5.2) : EXP evaluee quand
      PUT_LINE( tab & "DROP" );									--| meme (T'SUCC (X) IN T leve, c35507i)
      PUT_LINE( tab & "LI" & tab & "1" );								-- statiquement VRAI, mais il faut EMPILER
    else
      declare
        V	:constant STRING	:= "__MBS" & LABEL_STR( NEW_LABEL );			--| lot 60 : EXP evaluee UNE fois
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & V & ", Q" );
        CODE_EXP( EXP );
        PUT_LINE( tab & "SQ  " & LVL & ", " & V );
        PUT_LINE( tab & "LQ  " & LVL & ", " & V );						-- EXP >= FST
        CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => FALSE );
        PUT_LINE( tab & COMPARAISON_GE( EXP ) );
        CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => TRUE );						-- LST >= EXP
        PUT_LINE( tab & "LQ  " & LVL & ", " & V );
        PUT_LINE( tab & COMPARAISON_GE( EXP ) );
        PUT_LINE( tab & "ET" );
      end;
```


## `expander-expressions.adb`

### CODE_USED_OBJECT_ID : littéral en position

**Ancre**

```ada

      begin
        PUT_LINE( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, ITERATION_ID ) )
		& INTEGER'IMAGE( DI( CD_LEVEL, ITERATION_ID ) ) & ',' & tab & ITERATION_ID_VARSTR );
      end;

```

**Bloc à remplacer**

```ada
    when DN_ENUMERATION_ID | DN_CHARACTER_ID	=> PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, DEFN ) ) );
```

**Bloc à insérer à la place**

```ada
    when DN_ENUMERATION_ID | DN_CHARACTER_ID	=> PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, DEFN ) ) );
```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS : actuel littéral en position

**Ancre**

```ada
	      PUT_LINE( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' '
			& INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
			& tab & ITERATION_ID_VARSTR );
	    end;

	  elsif  DEFN.TY = DN_ENUMERATION_ID  then							-- Appel avec un énuméré
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LI" & ' ' & INTEGER'IMAGE( DI( SM_REP, DEFN ) ) );				--| Reclassement n 3 : SM_POS -> SM_REP, alignement sur
												--| la convention valeur (expressions:368, pliage bornes).
												--| Divergence relevee par l'audit n 117 de seance ;
												--| rep = pos sur tout le corpus actuel -> diff FINC vide.
```

**Bloc à insérer à la place**

```ada
	    PUT_LINE( tab & "LI" & ' ' & INTEGER'IMAGE( DI( SM_POS, DEFN ) ) );				--| Lot 60 : modele des POSITIONS (la valeur d'un
												--| enumere est sa position partout ; la clause de
												--| representation ne change pas le code genere).
```


## `expander-utils.adb`

### IS_UNSIGNED_TYPE (commentaire)

**Ancre**

```ada
    if  TS = TREE_VOID  or else  TS = TREE_NIL  then
      PUT_LINE( "; UTILS.IS_UNSIGNED_TYPE TS VOID" );
      raise PROGRAM_ERROR;
    end if;

    if  TS.TY = DN_ENUMERATION  then
```

**Bloc à remplacer**

```ada
	-- Le conteneur porte les CODES internes (SM_REP), pas les positions.
	-- Sans clause de representation : code = position >= 0.  Avec clause
	-- (RM83 13.3), les codes sont strictement CROISSANTS : le SM_REP du
	-- PREMIER litteral du type de BASE est donc le minimum representable
	-- dans le conteneur.  Pas de sm_representation sur dn_enumeration
```

**Bloc à insérer à la place**

```ada
	-- Lot 60 : le conteneur porte les POSITIONS (SM_POS), clause de
	-- representation ou non (modele des positions) : toujours >= 0.  Pas de sm_representation sur dn_enumeration
```

### IS_UNSIGNED_TYPE : position toujours >= 0

**Ancre**

```ada

	LITS := LIST( D( SM_LITERAL_S, BASE ) );
	if  IS_EMPTY( LITS )  then
	  return FALSE;							-- conservateur : load signe
	end if;
	POP( LITS, FIRST_LIT );
```

**Bloc à remplacer**

```ada
	return  DI( SM_REP, FIRST_LIT ) >= 0;
```

**Bloc à insérer à la place**

```ada
	return  DI( SM_POS, FIRST_LIT ) >= 0;
```

### CHANGE_DE_REPRESENTATION : énumérations comparées en positions

**Ancre**

```ada

      LF := LIST( D( SM_LITERAL_S, F ) );
      LP := LIST( D( SM_LITERAL_S, P ) );
      while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LP )  loop
        POP( LF, XF );
        POP( LP, XP );
```

**Bloc à remplacer**

```ada
        if  DI( SM_REP, XF ) /= DI( SM_REP, XP )  then
```

**Bloc à insérer à la place**

```ada
        if  DI( SM_POS, XF ) /= DI( SM_POS, XP )  then
```

