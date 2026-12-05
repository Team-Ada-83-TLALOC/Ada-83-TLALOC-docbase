# Lot 96 : série B -- déclarations d'opérateurs (LRM 6.7), variable exigée (5.2, 6.4.1, 12.3.1), types limités (7.4.2, 7.4.4)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-sem_phase-instant.adb`

### WALK_GENERIC_ACTUAL -- objet générique IN OUT (LRM 12.3.1)

**Ancre**

```ada
      when DN_IN_ID | DN_IN_OUT_ID =>
        BASE_TYPE := GET_BASE_TYPE (FORMAL_ID);
        SUBSTITUTE (BASE_TYPE, NODE_HASH, H);
        EVAL_EXP_TYPES (ACTUAL_EXP, TYPESET);
        REQUIRE_TYPE (GET_BASE_TYPE (BASE_TYPE), ACTUAL_EXP, TYPESET);
        ACTUAL_EXP := RESOLVE_EXP (ACTUAL_EXP, TYPESET);
```

**Bloc à insérer après l'ancre**

```ada
        if FORMAL_ID.TY = DN_IN_OUT_ID and then not REQ_UTIL.EST_VARIABLE (ACTUAL_EXP, SORTIE_PERMISE => FALSE) then	--| LOT 96 (LRM 12.3.1)
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL FOR IN OUT OBJECT IS NOT A VARIABLE");
        end if;
```


## `idl-sem_phase-nod_walk.adb`

### après CHECK_EQUALITY_OPERATOR -- VERIFIER_OPERATEUR, VERIFIER_PARAMETRES_OUT, VERIFIER_COMPLETION (nouveaux)

**Ancre**

```ada
        D (AS_PARAM_S, SPEC, PARAM_S);
        D (SM_SPEC, NEW_ID, SPEC);
      end;
    end if;
  end CHECK_EQUALITY_OPERATOR;
      --|-------------------------------------------------------------------------------------------
```

**Bloc à insérer après l'ancre**

```ada
      --|	      PROCEDURE VERIFIER_OPERATEUR
      --|	LOT 96 : DECLARATION D'UN OPERATEUR (LRM 6.7) -- SYMBOLE D'UN OPERATEUR DU LANGAGE, ARITE,
      --|	PAS DE VALEUR PAR DEFAUT ; "=" EXPLICITE : DEUX PARAMETRES D'UN MEME TYPE LIMITE, RESULTAT
      --|	BOOLEAN ; "=" PAR RENOMMAGE : L'ENTITE RENOMMEE EST UN "=" (b67004a). "/=" : VOIR
      --|	CHECK_EQUALITY_OPERATOR.
  procedure VERIFIER_OPERATEUR (SOURCE_NAME : TREE; HEADER : TREE; UNIT_KIND : TREE) is
    NOM	   : constant STRING := PRINT_NAME (D (LX_SYMREP, SOURCE_NAME));
    MINI, MAXI : NATURAL;
    NB	   : NATURAL	   := 0;
    DEFAUT	   : BOOLEAN	   := False;
    TYPE_1	   : TREE	   := TREE_VOID;
    TYPE_2	   : TREE	   := TREE_VOID;
    PARAMS	   : SEQ_TYPE;
    PARAM	   : TREE;
    IDS	   : SEQ_TYPE;
    ID	   : TREE;
    NOM_RENOMME : TREE;
  begin
    if SOURCE_NAME.TY /= DN_OPERATOR_ID or else HEADER.TY /= DN_FUNCTION_SPEC then
      return;
    end if;
    if NOM = """AND""" or NOM = """OR""" or NOM = """XOR""" or NOM = """=""" or NOM = """<"""
      or NOM = """<=""" or NOM = """>""" or NOM = """>=""" or NOM = """&""" or NOM = """*"""
      or NOM = """/""" or NOM = """MOD""" or NOM = """REM""" or NOM = """**"""
    then
      MINI := 2;  MAXI := 2;
    elsif NOM = """NOT""" or NOM = """ABS""" then
      MINI := 1;  MAXI := 1;
    elsif NOM = """+""" or NOM = """-""" then
      MINI := 1;  MAXI := 2;
    elsif NOM = """/=""" then
      return;
    else
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "NOT AN OPERATOR SYMBOL - " & NOM);
      return;
    end if;

    PARAMS := LIST (D (AS_PARAM_S, HEADER));
    while not IS_EMPTY (PARAMS) loop
      POP (PARAMS, PARAM);
      if D (AS_EXP, PARAM) /= TREE_VOID then
        DEFAUT := True;
      end if;
      IDS := LIST (D (AS_SOURCE_NAME_S, PARAM));
      while not IS_EMPTY (IDS) loop
        POP (IDS, ID);
        NB := NB + 1;
        if NB = 1 then
	TYPE_1 := D (SM_OBJ_TYPE, ID);
        elsif NB = 2 then
	TYPE_2 := D (SM_OBJ_TYPE, ID);
        end if;
      end loop;
    end loop;

    if NB < MINI or NB > MAXI then
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "WRONG NUMBER OF PARAMETERS FOR OPERATOR " & NOM);
      return;
    end if;
    if DEFAUT then
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "DEFAULT EXPRESSION FOR A PARAMETER OF OPERATOR " & NOM);
    end if;

    if NOM = """=""" then
      if UNIT_KIND.TY = DN_RENAMES_UNIT then
        NOM_RENOMME := D (AS_NAME, UNIT_KIND);
        if NOM_RENOMME.TY = DN_SELECTED then
	NOM_RENOMME := D (AS_DESIGNATOR, NOM_RENOMME);
        end if;
        if not A_ATTRIBUT (LX_SYMREP, NOM_RENOMME) or else D (LX_SYMREP, NOM_RENOMME).TY /= DN_SYMBOL_REP
	or else PRINT_NAME (D (LX_SYMREP, NOM_RENOMME)) /= """="""
        then
	ERROR (D (LX_SRCPOS, SOURCE_NAME), """="" MAY ONLY RENAME AN EQUALITY OPERATOR");
        end if;
      elsif GET_BASE_TYPE (TYPE_1) /= GET_BASE_TYPE (TYPE_2) or else not IS_LIMITED_TYPE (TYPE_1) then
        ERROR (D (LX_SRCPOS, SOURCE_NAME), "PARAMETERS OF ""="" MUST BE OF THE SAME LIMITED TYPE");
      elsif GET_BASE_TYPE (D (AS_NAME, HEADER)) /= PREDEFINED_BOOLEAN then
        ERROR (D (LX_SRCPOS, SOURCE_NAME), "RESULT OF ""="" MUST BE BOOLEAN");
      end if;
    end if;
  end VERIFIER_OPERATEUR;
      --|-------------------------------------------------------------------------------------------
      --|	LOT 96 : PARAMETRES OUT D'UN TYPE LIMITE (LRM 7.4.4).  LE MODE OUT N'EST PERMIS POUR UN TYPE
      --|	LIMITE DANS LA VUE COURANTE QUE SI CE TYPE EST UN PRIVE LIMITE ET QUE LE SOUS-PROGRAMME OU
      --|	L'ENTREE EST DECLARE DANS LA PARTIE VISIBLE DU PAQUETAGE QUI DECLARE CE TYPE (b74401a).  LE
      --|	TYPE COMPLET D'UN TEL PRIVE NE DOIT ALORS PAS ETRE LIMITE (VERIFIER_COMPLETION).
  procedure VERIFIER_PARAMETRES_OUT (HEADER : TREE; SOURCE_DEF : TREE) is
    PARAMS	: SEQ_TYPE;
    PARAM	: TREE;
    TYPE_PARAM	: TREE;
    BASE	: TREE;
    TYPE_ID	: TREE;
    DEF	: TREE;
    REGION_ID	: TREE;
    PERMIS	: BOOLEAN;
  begin
    if HEADER.PT /= P or else HEADER.TY not in CLASS_SUBP_ENTRY_HEADER or else SOURCE_DEF.PT /= P then
      return;
    end if;
    PARAMS := LIST (D (AS_PARAM_S, HEADER));
    while not IS_EMPTY (PARAMS) loop
      POP (PARAMS, PARAM);
      if PARAM.TY = DN_OUT then
        TYPE_PARAM := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, PARAM))));
        if TYPE_PARAM /= TREE_VOID and then IS_LIMITED_TYPE (TYPE_PARAM) then
	PERMIS := False;
	BASE   := GET_BASE_STRUCT (TYPE_PARAM);
	if BASE.PT = P and then BASE.TY = DN_L_PRIVATE and then A_ATTRIBUT (XD_SOURCE_NAME, BASE) then
	  TYPE_ID := D (XD_SOURCE_NAME, BASE);
	  DEF     := SOURCE_DEF;							--| REMONTER LES TACHES ET LES PAQUETAGES
	  if TYPE_ID.PT = P and then TYPE_ID.TY = DN_L_PRIVATE_TYPE_ID then			--| INTERNES JUSQU'AU PAQUETAGE DU TYPE
	    for PROF in 1 .. 100 loop							--| (c74401e : PAQUETAGE INTERNE A LA
	      exit when not A_ATTRIBUT (XD_REGION_DEF, DEF) or else D (XD_REGION_DEF, DEF).PT /= P;	--| PARTIE VISIBLE)
	      REGION_ID := D (XD_SOURCE_NAME, D (XD_REGION_DEF, DEF));
	      exit when REGION_ID.PT /= P;
	      if REGION_ID = D (XD_REGION, TYPE_ID) then
	        PERMIS := DB (XD_IS_IN_SPEC, DEF);
	        exit;
	      end if;
	      exit when REGION_ID.TY /= DN_TYPE_ID and then REGION_ID.TY /= DN_VARIABLE_ID
	        and then REGION_ID.TY /= DN_PACKAGE_ID;
	      DEF := D (XD_REGION_DEF, DEF);
	    end loop;
	  end if;
	end if;
	if not PERMIS then
	  ERROR (D (LX_SRCPOS, PARAM), "OUT PARAMETER OF A LIMITED TYPE");
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_PARAMETRES_OUT;
      --|-------------------------------------------------------------------------------------------
      --|	LOT 96 : DECLARATION COMPLETE D'UN TYPE PRIVE (LRM 7.4.4) -- UN PRIVE NON LIMITE N'EST PAS
      --|	COMPLETE PAR UN TYPE LIMITE (b74101b, b74204a) ; UN PRIVE LIMITE QUE LA PARTIE VISIBLE EMPLOIE
      --|	EN PARAMETRE OUT N'EST PAS COMPLETE PAR UN TYPE LIMITE (b74401c, b74401f).
  procedure VERIFIER_COMPLETION (NODE : TREE; PRIOR_SPEC : TREE; LIMITE : BOOLEAN; H : H_TYPE) is

    PAQUETAGE	: TREE;

    function A_OUT (HEADER : TREE) return BOOLEAN is
      PARAMS	: SEQ_TYPE;
      PARAM	: TREE;
      TYPE_PARAM	: TREE;
    begin
      if HEADER.PT /= P or else HEADER.TY not in CLASS_SUBP_ENTRY_HEADER then
        return False;
      end if;
      PARAMS := LIST (D (AS_PARAM_S, HEADER));
      while not IS_EMPTY (PARAMS) loop
        POP (PARAMS, PARAM);
        if PARAM.TY = DN_OUT then
	TYPE_PARAM := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, PARAM))));
	if TYPE_PARAM /= TREE_VOID and then TYPE_PARAM.PT = P
	  and then ( TYPE_PARAM = PRIOR_SPEC or else GET_BASE_TYPE (TYPE_PARAM) = PRIOR_SPEC
		   or else GET_BASE_TYPE (TYPE_PARAM) = GET_BASE_TYPE (PRIOR_SPEC) )
	then
	  return True;
	end if;
        end if;
      end loop;
      return False;
    end A_OUT;

    function OUT_VISIBLE (DECL_S : TREE) return BOOLEAN is
      DECLS	: SEQ_TYPE;
      DECL	: TREE;
    begin
      if DECL_S = TREE_VOID or else DECL_S.PT /= P or else DECL_S.TY /= DN_DECL_S then
        return False;
      end if;
      DECLS := LIST (DECL_S);
      while not IS_EMPTY (DECLS) loop
        POP (DECLS, DECL);
        if DECL.TY = DN_SUBPROG_ENTRY_DECL then
	if A_OUT (D (AS_HEADER, DECL)) then
	  return True;
	end if;
        elsif DECL.TY = DN_TASK_DECL then
	if OUT_VISIBLE (D (AS_DECL_S, DECL)) then
	  return True;
	end if;
        elsif DECL.TY = DN_GENERIC_DECL then
	if A_OUT (D (AS_HEADER, DECL)) then
	  return True;
	end if;
        end if;
      end loop;
      return False;
    end OUT_VISIBLE;

  begin
    if not LIMITE or else PRIOR_SPEC.PT /= P then
      return;
    end if;
    if PRIOR_SPEC.TY = DN_PRIVATE then
      ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE COMPLETED BY A LIMITED TYPE");
    elsif PRIOR_SPEC.TY = DN_L_PRIVATE and then H.REGION_DEF /= TREE_VOID and then H.REGION_DEF.PT = P
      and then A_ATTRIBUT (XD_SOURCE_NAME, H.REGION_DEF)
    then
      PAQUETAGE := D (XD_SOURCE_NAME, H.REGION_DEF);
      if PAQUETAGE.PT = P and then ( PAQUETAGE.TY = DN_PACKAGE_ID or else PAQUETAGE.TY = DN_GENERIC_ID )
        and then D (SM_SPEC, PAQUETAGE).PT = P and then D (SM_SPEC, PAQUETAGE).TY = DN_PACKAGE_SPEC
        and then OUT_VISIBLE (D (AS_DECL_S1, D (SM_SPEC, PAQUETAGE)))
      then
        ERROR (D (LX_SRCPOS, NODE), "LIMITED FULL TYPE, BUT OUT PARAMETER IN VISIBLE PART");
      end if;
    end if;
  end VERIFIER_COMPLETION;
      --|-------------------------------------------------------------------------------------------
```

### WALK, DN_TYPE_DECL -- complétion d'un type privé (LRM 7.4.4)

**Ancre**

```ada
	    REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	    if PRIOR_SPEC /= TREE_VOID then
	      if PRIOR_SPEC.TY = DN_INCOMPLETE then
	        D (XD_FULL_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	      else
	        D (SM_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
```

**Bloc à insérer après l'ancre**

```ada
	        VERIFIER_COMPLETION (NODE, PRIOR_SPEC, IS_LIMITED_TYPE (TYPE_SPEC), H);		--| LOT 96 (LRM 7.4.4)
```

### WALK, DN_TASK_DECL -- tâche complétant un privé limité (LRM 7.4.4)

**Ancre**

```ada
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	  if PRIOR_DEF /= TREE_VOID then
	    if D (XD_SOURCE_NAME, PRIOR_DEF).TY = DN_L_PRIVATE_TYPE_ID then
	      REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	      D (SM_FIRST, SOURCE_NAME, D (XD_SOURCE_NAME, PRIOR_DEF));
	      D (SM_TYPE_SPEC, D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)), TASK_SPEC);
```

**Bloc à insérer après l'ancre**

```ada
	      VERIFIER_COMPLETION (NODE, D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)), True, H);		--| LOT 96 (LRM 7.4.4)
```

### WALK, DN_GENERIC_DECL -- paramètres OUT d'un sous-programme générique

**Ancre**

```ada
				--IF KIND ( HEADER) IN CLASS_SUBP_ENTRY_HEADER THEN
				--    WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
				--END IF;
	WALK_HEADER (HEADER, H);
	LEAVE_REGION (SOURCE_DEF, S);
	MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
```

**Bloc à insérer après l'ancre**

```ada
	VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);						--| LOT 96 (LRM 7.4.4 ; b74401m)
```

### WALK, DN_SUBPROG_ENTRY_DECL -- paramètres OUT (LRM 7.4.4)

**Ancre**

```ada
	  ENTER_REGION (SOURCE_DEF, H, S);
	  H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
				        --WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
	  WALK_HEADER (HEADER, H);
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;
```

**Bloc à insérer après l'ancre**

```ada
	  if UNIT_KIND.TY not in CLASS_UNIT_KIND then						--| LOT 96 (LRM 7.4.4) : NI RENOMMAGE, NI
	    VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);					--| INSTANCE, NI FORMEL
	  end if;
```

### WALK, DN_SUBPROG_ENTRY_DECL -- déclaration d'un opérateur (LRM 6.7)

**Ancre**

```ada
	if PRIOR_DEF /= TREE_VOID then
	  if D (XD_HEADER, PRIOR_DEF) /= TREE_FALSE then
	    ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DEF FOR SUBPROGRAM NAME - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  end if;
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	else
```

**Bloc à insérer après l'ancre**

```ada
	  VERIFIER_OPERATEUR (SOURCE_NAME, HEADER, UNIT_KIND);				--| LOT 96 (LRM 6.7)
```

### WALK, DN_SUBPROGRAM_BODY -- corps sans déclaration : opérateur, paramètres OUT

**Ancre**

```ada
	    REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	    FIRST_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
	  end if;
	end if;
	if PRIOR_DEF = TREE_VOID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
```

**Bloc à insérer après l'ancre**

```ada
	  VERIFIER_OPERATEUR (SOURCE_NAME, HEADER, TREE_VOID);					--| LOT 96 (LRM 6.7)
	  VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);						--| LOT 96 (LRM 7.4.4)
```


## `idl-sem_phase-pre_fcns.adb`

### GEN_PREDEFINED_OPERATORS -- "=" d'un composite limité par un privé en attente

**Ancre**

```ada
      if BLTN_ID_ARRAY (OP_DIV) /= TREE_VOID then
        GEN_OP_DEF (OP_DIV, USE_HEADER_TYPE, H);
      end if;
    end GEN_PREDEF_UNIV_FIXED;

  begin -- GEN_PREDEFINED_OPERATORS
```

**Bloc à remplacer**

```ada
    if BASE_TYPE = TREE_VOID or else IS_LIMITED_TYPE (BASE_TYPE) then
      return;
    end if;
```

**Bloc à insérer à la place**

```ada
    if BASE_TYPE = TREE_VOID then
      return;
    end if;
    if IS_LIMITED_TYPE (BASE_TYPE) then							--| LOT 96 : UN COMPOSITE LIMITE PAR UN PRIVE
      if (BASE_STRUCT.TY = DN_RECORD or else BASE_STRUCT.TY = DN_ARRAY)			--| LIMITE EN ATTENTE DE SA DECLARATION
        and then EST_EN_ATTENTE (BASE_TYPE)							--| COMPLETE PEUT CESSER DE L'ETRE (LRM
      then											--| 7.4.2) : SON "=" EST DECLARE, ET SA
        CHECK_PREDEF_EQ;									--| DISPONIBILITE SE JUGE A L'EMPLOI DANS LA
      end if;										--| VUE COURANTE (RED_SUBP ; b74201a).  SINON
      return;										--| IL N'Y A PAS DE "=" (b45207i)
    end if;
```


## `idl-sem_phase-red_subp.adb`

### VERIFIER_EGALITE_LIMITEE (nouveau, avant RESOLVE_FUNCTION_CALL)

**Ancre**

```ada
		    -- $$$ MUST BE EXPRESSION
        return GET_ARRAY_COMPONENT_TYPE( D( SM_OBJ_TYPE, NAME_ID ) );
    end case;
  end GET_APPLY_NAME_RESULT_TYPE;
  --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
  --|
```

**Bloc à insérer après l'ancre**

```ada
  procedure VERIFIER_EGALITE_LIMITEE( EXP :TREE; OP_ID :TREE; DEF :TREE ) is			--| LOT 96 : "=" ET "/=" PREDEFINIS D'UN
    HEADER	: TREE;										--| COMPOSITE NE SONT PAS DISPONIBLES OU IL
    PARAMS	: SEQ_TYPE;									--| EST LIMITE (LRM 7.4.4 ; b74201a)
    TYPE_PARAM	: TREE;
    use PRENAME;
  begin
    if OP_CLASS'VAL( DI( SM_OPERATOR, OP_ID ) ) not in CLASS_EQUALITY_OP or else not A_ATTRIBUT( XD_HEADER, DEF ) then
      return;
    end if;
    HEADER := D( XD_HEADER, DEF );
    if HEADER.PT /= P or else HEADER.TY /= DN_FUNCTION_SPEC then
      return;
    end if;
    PARAMS := LIST( D( AS_PARAM_S, HEADER ) );
    if IS_EMPTY( PARAMS ) then
      return;
    end if;
    TYPE_PARAM := D( SM_OBJ_TYPE, HEAD( LIST( D( AS_SOURCE_NAME_S, HEAD( PARAMS ) ) ) ) );
    if TYPE_PARAM /= TREE_VOID and then GET_BASE_STRUCT( TYPE_PARAM ).TY in DN_ARRAY .. DN_RECORD
      and then IS_LIMITED_TYPE( TYPE_PARAM )
    then
      ERROR( D( LX_SRCPOS, EXP ), "EQUALITY NOT AVAILABLE FOR A LIMITED TYPE" );
    end if;
  end VERIFIER_EGALITE_LIMITEE;

```

### RESOLVE_FUNCTION_CALL -- "=" et "/=" prédéfinis d'un composite limité

**Ancre**

```ada
	        end if;
	        ORIG_DEF_ID := D( SM_DEFN, ORIG_DEF_ID );
	      end loop;
	    end if;
	    if ORIG_DEF_ID.TY = DN_BLTN_OPERATOR_ID then
	      D( SM_VALUE, EXP, STATIC_OP_VALUE( ORIG_DEF_ID, D( SM_NORMALIZED_PARAM_S, EXP ) ) );
```

**Bloc à insérer après l'ancre**

```ada
	      VERIFIER_EGALITE_LIMITEE( EXP, ORIG_DEF_ID, GET_DEF( HEAD( NEW_DEFSET ) ) );		--| LOT 96 (LRM 7.4.4)
```

### RESOLVE_SUBP_PARAMETERS -- VERIFIER_MODE (nouveau)

**Ancre**

```ada

    EXP			: TREE;
    ACTUAL_SUB		: NATURAL;
    NEW_ASSOC_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    NEW_NORM_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);

```

**Bloc à insérer après l'ancre**

```ada
    procedure VERIFIER_MODE( FORMEL :TREE; ACTUEL :TREE ) is					--| LOT 96 : L'ACTUEL D'UN PARAMETRE OUT OU
    begin											--| IN OUT EST UNE VARIABLE, OU LA
      if FORMEL.PT = P and then ( FORMEL.TY = DN_OUT_ID or else FORMEL.TY = DN_IN_OUT_ID )	--| CONVERSION D'UNE VARIABLE (LRM 6.4.1)
        and then not REQ_UTIL.EST_VARIABLE( ACTUEL, CONVERSION_PERMISE => TRUE )
      then
        ERROR( D( LX_SRCPOS, ACTUEL ), "ACTUAL FOR OUT OR IN OUT PARAMETER IS NOT A VARIABLE" );
      end if;
    end VERIFIER_MODE;

```

### RESOLVE_SUBP_PARAMETERS -- actuels positionnels

**Ancre**

```ada
    INIT_PARAM_CURSOR( PARAM_CURSOR, LIST( PARAM_S ) );
    for I in 1 .. POSITIONAL_LAST loop
      ADVANCE_PARAM_CURSOR( PARAM_CURSOR );

	         -- RESOLVE THE ASSOCIATED ACTUAL
      EXP := RESOLVE_EXP_OR_UNIV_FIXED( ACTUAL( I ).ASSOC, D( SM_OBJ_TYPE, PARAM_CURSOR.ID ) );
```

**Bloc à insérer après l'ancre**

```ada
      VERIFIER_MODE( PARAM_CURSOR.ID, EXP );							--| LOT 96 (LRM 6.4.1)
```

### RESOLVE_SUBP_PARAMETERS -- actuels nommés

**Ancre**

```ada

	         -- IF THERE WAS ONE
      if ACTUAL_SUB <= ACTUAL'LAST then

		    -- RESOLVE THE ACTUAL EXPRESSION
        EXP := RESOLVE_EXP_OR_UNIV_FIXED( D( AS_EXP, ACTUAL( ACTUAL_SUB).ASSOC), D( SM_OBJ_TYPE, PARAM_CURSOR.ID ) );
```

**Bloc à insérer après l'ancre**

```ada
        VERIFIER_MODE( PARAM_CURSOR.ID, EXP );							--| LOT 96 (LRM 6.4.1)
```


## `idl-sem_phase-req_util.adb`

### IS_NONLIMITED_TYPE -- COMPOSANT_LIMITE_ICI (nouveau), IS_NONLIMITED_COMP_LIST récrit, articles ; EST_VARIABLE (nouveau)

**Ancre**

```ada
    function GET_VARIABLE_TYPE_SPEC (VARIABLE_DECL : TREE) return TREE is
      SOURCE_NAME_LIST : SEQ_TYPE := LIST (D (AS_SOURCE_NAME_S, VARIABLE_DECL));
    begin
      return GET_BASE_TYPE (D (SM_OBJ_TYPE, HEAD (SOURCE_NAME_LIST)));
    end GET_VARIABLE_TYPE_SPEC;

```

**Bloc à remplacer**

```ada
    function IS_NONLIMITED_COMP_LIST (COMP_LIST : TREE) return Boolean is
      ITEM_LIST    : SEQ_TYPE := LIST (COMP_LIST);
      ITEM         : TREE;
      DECL_LIST    : SEQ_TYPE;
      DECL         : TREE;
      VARIANT_PART : TREE;
      VARIANT_LIST : SEQ_TYPE;
      VARIANT      : TREE;
    begin
      while not IS_EMPTY (ITEM_LIST) loop
        POP (ITEM_LIST, ITEM);
        DECL_LIST := LIST (D (AS_DECL_S, ITEM));
        while not IS_EMPTY (DECL_LIST) loop
	POP (DECL_LIST, DECL);
	if DECL.TY = DN_VARIABLE_DECL then
	  if not IS_NONLIMITED_TYPE (GET_VARIABLE_TYPE_SPEC (DECL)) then
	    return False;
	  end if;
	end if;
        end loop;
        VARIANT_PART := D (AS_VARIANT_PART, ITEM);
        if VARIANT_PART.TY = DN_VARIANT_PART then
	VARIANT_LIST := LIST (D (AS_VARIANT_S, VARIANT_PART));
	while not IS_EMPTY (VARIANT_LIST) loop
	  POP (VARIANT_LIST, VARIANT);
	  if VARIANT.TY = DN_VARIANT then
	    if not IS_NONLIMITED_COMP_LIST (D (AS_COMP_LIST, VARIANT)) then
	      return False;

	    end if;
	  end if;
	end loop;
        end if;
      end loop;
      return True;
    end IS_NONLIMITED_COMP_LIST;

  begin -- IS_NONLIMITED_TYPE

    if TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then	--| LOT 95 : NOM
      return True;									--| QUI N'EST PAS UN TYPE (b52002a)
    end if;

    case CLASS_TYPE_SPEC'(TYPE_SPEC.TY) is
      when DN_TASK_SPEC | DN_L_PRIVATE | DN_INCOMPLETE =>
        return False;
      when DN_RECORD =>
        if not DB (SM_IS_LIMITED, TYPE_SPEC) then
	return True;
        else
	return IS_NONLIMITED_COMP_LIST (D (SM_COMP_LIST, TYPE_SPEC));
        end if;
      when DN_ARRAY =>
        if DB (SM_IS_LIMITED, TYPE_SPEC) then
	return False;
        else
	return IS_NONLIMITED_TYPE (D (SM_COMP_TYPE, TYPE_SPEC));
        end if;
      when others =>
        return True;
    end case;
  end IS_NONLIMITED_TYPE_1;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_LIMITED_TYPE (ITEM : TREE) return Boolean is
  begin
    return not IS_NONLIMITED_TYPE (ITEM);
  end IS_LIMITED_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```

**Bloc à insérer à la place**

```ada
      --|	LOT 96 : UN COMPOSANT D'UN TYPE PRIVE LIMITE DONT LE TYPE COMPLET EST VISIBLE ICI LAISSE LE
      --|	COMPOSITE LIMITE, SAUF ICI DANS LA PORTEE DU COMPOSITE, DECLARE DANS LE PAQUETAGE DU PRIVE
      --|	(LRM 7.4.2 : LES OPERATIONS DU COMPOSITE SONT DECLAREES DANS SA PORTEE APRES LE TYPE COMPLET).
      --|	UN COMPOSITE DECLARE HORS DU PAQUETAGE (b45207i) OU DANS UN PAQUETAGE INTERNE, VU DE
      --|	L'EXTERIEUR DE CELUI-CI (c74409b, b74409a), RESTE LIMITE.
    function COMPOSANT_LIMITE_ICI (COMPOSANT : TREE) return Boolean is
      BASE_COMP	: TREE;
      PRIVE_ID	: TREE;
      COMPOSITE_ID	: TREE;
      REGION	: TREE;
      REGION_DEF	: TREE;
      PROF	: NATURAL	:= 0;
    begin
      if COMPOSANT = TREE_VOID or else COMPOSANT.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, TYPE_SPEC) then
        return False;
      end if;
      BASE_COMP := GET_BASE_TYPE (COMPOSANT);
      if BASE_COMP = TREE_VOID or else BASE_COMP.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, BASE_COMP) then
        return False;
      end if;
      PRIVE_ID := D (XD_SOURCE_NAME, BASE_COMP);
      if PRIVE_ID.PT /= P or else PRIVE_ID.TY /= DN_L_PRIVATE_TYPE_ID or else GET_BASE_STRUCT (COMPOSANT).TY = DN_L_PRIVATE then
        return False;									--| PAS UN PRIVE LIMITE, OU DEJA LIMITE ICI
      end if;
      COMPOSITE_ID := D (XD_SOURCE_NAME, TYPE_SPEC);
      if COMPOSITE_ID.PT /= P or else COMPOSITE_ID.TY not in CLASS_TYPE_NAME or else not A_ATTRIBUT (XD_REGION, COMPOSITE_ID) then
        return False;
      end if;
      REGION := D (XD_REGION, COMPOSITE_ID);
      if REGION.PT /= P or else REGION.TY not in CLASS_DEF_NAME then
        return False;
      end if;
      REGION_DEF := GET_DEF_FOR_ID (REGION);
      if REGION_DEF = TREE_VOID or else REGION_DEF.PT /= P or else DI (XD_LEX_LEVEL, REGION_DEF) <= 0 then
        return True;									--| HORS DE LA PORTEE DU COMPOSITE
      end if;
      while REGION.PT = P and then REGION.TY in CLASS_DEF_NAME and then PROF < 100 loop	--| LE COMPOSITE EST-IL DECLARE DANS LE
        if REGION = D (XD_REGION, PRIVE_ID) then						--| PAQUETAGE DU PRIVE ?
	return False;
        end if;
        exit when not A_ATTRIBUT (XD_REGION, REGION);
        REGION := D (XD_REGION, REGION);
        PROF   := PROF + 1;
      end loop;
      return True;
    end COMPOSANT_LIMITE_ICI;

    function IS_NONLIMITED_COMP_LIST (COMP_LIST : TREE) return Boolean is		--| LOT 96 : DN_COMP_LIST (AS_DECL_S,
      DECL_LIST    : SEQ_TYPE;								--| AS_VARIANT_PART), COMME
      DECL         : TREE;									--| COMP_LIST_EN_ATTENTE
      VARIANT_PART : TREE;
      VARIANT_LIST : SEQ_TYPE;
      VARIANT      : TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return True;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        DECL_LIST := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (DECL_LIST) loop
	POP (DECL_LIST, DECL);
	if DECL.TY = DN_VARIABLE_DECL then
	  if not IS_NONLIMITED_TYPE (GET_VARIABLE_TYPE_SPEC (DECL)) or else COMPOSANT_LIMITE_ICI (GET_VARIABLE_TYPE_SPEC (DECL)) then
	    return False;
	  end if;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANT_LIST := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANT_LIST) loop
	POP (VARIANT_LIST, VARIANT);
	if VARIANT.TY = DN_VARIANT then
	  if not IS_NONLIMITED_COMP_LIST (D (AS_COMP_LIST, VARIANT)) then
	    return False;
	  end if;
	end if;
        end loop;
      end if;
      return True;
    end IS_NONLIMITED_COMP_LIST;

  begin -- IS_NONLIMITED_TYPE

    if TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then	--| LOT 95 : NOM
      return True;									--| QUI N'EST PAS UN TYPE (b52002a)
    end if;

    case CLASS_TYPE_SPEC'(TYPE_SPEC.TY) is
      when DN_TASK_SPEC | DN_L_PRIVATE | DN_INCOMPLETE =>
        return False;
      when DN_RECORD =>								--| LOT 96 : SM_IS_LIMITED N'EST JAMAIS
        return IS_NONLIMITED_COMP_LIST (D (SM_COMP_LIST, TYPE_SPEC));			--| POSE : UN ARTICLE EST LIMITE PAR SES
										--| COMPOSANTS, DANS LA VUE COURANTE (7.4.4)
      when DN_ARRAY =>
        if DB (SM_IS_LIMITED, TYPE_SPEC) then
	return False;
        else
	return IS_NONLIMITED_TYPE (D (SM_COMP_TYPE, TYPE_SPEC)) and then not COMPOSANT_LIMITE_ICI (D (SM_COMP_TYPE, TYPE_SPEC));
        end if;
      when others =>
        return True;
    end case;
  end IS_NONLIMITED_TYPE_1;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_LIMITED_TYPE (ITEM : TREE) return Boolean is
  begin
    return not IS_NONLIMITED_TYPE (ITEM);
  end IS_LIMITED_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 96 : LE NOM RESOLU NOM DESIGNE-T-IL UNE VARIABLE ?  CIBLE D'UNE AFFECTATION (LRM 5.2), ACTUEL
      --|	D'UN PARAMETRE OUT OU IN OUT (6.4.1, OU LA CONVERSION D'UNE VARIABLE EST ADMISE :
      --|	CONVERSION_PERMISE), ACTUEL D'UN OBJET GENERIQUE IN OUT (12.3.1).  NE REND FAUX QUE POUR LES
      --|	FORMES QUI NE SONT SUREMENT PAS DES VARIABLES : CONSTANTE, PARAMETRE OU OBJET GENERIQUE IN,
      --|	PARAMETRE DE BOUCLE, DISCRIMINANT, NOMBRE NOMME, LITTERAL, AGREGAT, ATTRIBUT, APPEL DE
      --|	FONCTION, EXPRESSION PARENTHESEE OU QUALIFIEE, ET LEURS COMPOSANTS.  TOUTE DEREFERENCE,
      --|	EXPLICITE OU IMPLICITE, EST UNE VARIABLE.  TOUT CE QUI N'EST PAS RECONNU EST ADMIS.  UN
      --|	PARAMETRE OUT N'EST PAS ADMIS COMME ACTUEL D'UN OBJET GENERIQUE IN OUT (SORTIE_PERMISE, 12.3.1).
  function EST_VARIABLE (NOM : TREE; CONVERSION_PERMISE : BOOLEAN := FALSE; SORTIE_PERMISE : BOOLEAN := TRUE) return BOOLEAN is

    function EST_ACCES (PREFIXE : TREE) return BOOLEAN is				--| DEREFERENCE IMPLICITE ?
      TYPE_PREFIXE	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return TRUE;
      end if;
      TYPE_PREFIXE := D (SM_EXP_TYPE, PREFIXE);
      if TYPE_PREFIXE = TREE_VOID or else TYPE_PREFIXE.PT /= P then
        return TRUE;
      end if;
      TYPE_PREFIXE := GET_BASE_TYPE (TYPE_PREFIXE);
      return TYPE_PREFIXE.TY = DN_ACCESS or else TYPE_PREFIXE.TY = DN_PRIVATE
        or else TYPE_PREFIXE.TY = DN_L_PRIVATE or else TYPE_PREFIXE.TY = DN_INCOMPLETE
        or else TYPE_PREFIXE.TY = DN_VOID;
    end EST_ACCES;

    function EST_VARIABLE_DEFN (DEFN : TREE) return BOOLEAN is
    begin
      if DEFN.PT /= P then
        return TRUE;
      end if;
      case DEFN.TY is
        when DN_VARIABLE_ID =>
	if DB (SM_RENAMES_OBJ, DEFN) and then D (SM_INIT_EXP, DEFN) /= TREE_VOID then
	  return EST_VARIABLE (D (SM_INIT_EXP, DEFN), SORTIE_PERMISE => SORTIE_PERMISE);
	end if;
	return TRUE;
        when DN_OUT_ID =>
	return SORTIE_PERMISE;
        when DN_CONSTANT_ID | DN_NUMBER_ID | DN_IN_ID | DN_ITERATION_ID | DN_DISCRIMINANT_ID
	| DN_ENUMERATION_ID | DN_CHARACTER_ID | CLASS_SUBPROG_NAME | DN_BLTN_OPERATOR_ID =>
	return FALSE;
        when others =>
	return TRUE;
      end case;
    end EST_VARIABLE_DEFN;

  begin
    if NOM.PT /= P then
      return TRUE;
    end if;
    case NOM.TY is
      when DN_USED_OBJECT_ID | DN_USED_NAME_ID | DN_USED_OP =>
        return EST_VARIABLE_DEFN (D (SM_DEFN, NOM));
      when DN_SELECTED =>
        declare
	DESIGNATEUR	: constant TREE := D (AS_DESIGNATOR, NOM);
	DEFN	: TREE	      := TREE_VOID;
        begin
	if DESIGNATEUR.PT = P and then DESIGNATEUR.TY in CLASS_DESIGNATOR then
	  DEFN := D (SM_DEFN, DESIGNATEUR);
	end if;
	if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID then
	  return FALSE;
	elsif DEFN.PT = P and then DEFN.TY = DN_COMPONENT_ID then
	  return EST_ACCES (D (AS_NAME, NOM)) or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE);
	else
	  return EST_VARIABLE_DEFN (DEFN);						--| NOM DEVELOPPE
	end if;
        end;
      when DN_INDEXED | DN_SLICE =>
        return EST_ACCES (D (AS_NAME, NOM)) or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE);
      when DN_ALL =>
        return TRUE;
      when DN_CONVERSION =>
        return CONVERSION_PERMISE and then EST_VARIABLE (D (AS_EXP, NOM), CONVERSION_PERMISE, SORTIE_PERMISE);
      when DN_USED_CHAR | DN_ATTRIBUTE | DN_FUNCTION_CALL | DN_SHORT_CIRCUIT | DN_NUMERIC_LITERAL
        | DN_NULL_ACCESS | CLASS_MEMBERSHIP | DN_QUALIFIED | DN_PARENTHESIZED | DN_AGGREGATE
        | DN_STRING_LITERAL | DN_QUALIFIED_ALLOCATOR | DN_SUBTYPE_ALLOCATOR =>
        return FALSE;
      when others =>
        return TRUE;
    end case;
  end EST_VARIABLE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```


## `idl-sem_phase-stm_walk.adb`

### WALK_STM, DN_ASSIGN -- cible d'une affectation (LRM 5.2)

**Ancre**

```ada
	EXP  : TREE := D (AS_EXP, STM);
	NAME : TREE := D (AS_NAME, STM);

	NAME_TYPESET : TYPESET_TYPE;
	EXP_TYPESET  : TYPESET_TYPE;
	TYPESET	   : TYPESET_TYPE;
```

**Bloc à remplacer**

```ada
        begin
				-- REQUIRE SAME NONLIMITED TYPE
	EVAL_EXP_TYPES (NAME, NAME_TYPESET);
	EVAL_EXP_TYPES (EXP, EXP_TYPESET);
	REQUIRE_NONLIMITED_TYPE (NAME, NAME_TYPESET);
	REQUIRE_SAME_TYPES (NAME, NAME_TYPESET, EXP, EXP_TYPESET, TYPESET);

				-- RESOLVE EXP
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, STM, EXP);

				-- RESOLVE NAME
	NAME := RESOLVE_EXP (NAME, TYPESET);
	D (AS_NAME, STM, NAME);

				-- $$$$ NEED TO CHECK THAT NAME CAN BE ASSIGNED TO
```

**Bloc à insérer à la place**

```ada
	NB_ERREURS   : constant INTEGER := DI (XD_ERR_COUNT, TREE_ROOT);
        begin
				-- REQUIRE SAME NONLIMITED TYPE
	EVAL_EXP_TYPES (NAME, NAME_TYPESET);
	if IS_EMPTY (NAME_TYPESET) and then DI (XD_ERR_COUNT, TREE_ROOT) = NB_ERREURS then		--| LOT 96 : NOM D'UNE ENTITE QUI
	  ERROR (D (LX_SRCPOS, NAME), "TARGET OF ASSIGNMENT IS NOT A VARIABLE");			--| N'EST PAS UN OBJET (b52002b)
	end if;
	EVAL_EXP_TYPES (EXP, EXP_TYPESET);
	REQUIRE_NONLIMITED_TYPE (NAME, NAME_TYPESET);
	REQUIRE_SAME_TYPES (NAME, NAME_TYPESET, EXP, EXP_TYPESET, TYPESET);

				-- RESOLVE EXP
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, STM, EXP);

				-- RESOLVE NAME
	NAME := RESOLVE_EXP (NAME, TYPESET);
	D (AS_NAME, STM, NAME);

	if not REQ_UTIL.EST_VARIABLE (NAME) then						--| LOT 96 (LRM 5.2)
	  ERROR (D (LX_SRCPOS, NAME), "TARGET OF ASSIGNMENT IS NOT A VARIABLE");
	end if;
```


## `idl-sem_phase.adb`

### spécification de REQ_UTIL -- EST_VARIABLE

**Ancre**

```ada
					  TYPESET_OUT :out TYPESET_TYPE );
    procedure REQUIRE_TYPE			( TYPE_SPEC :TREE; EXP :TREE;
					  TYPESET :in out TYPESET_TYPE );
    function  IS_NONLIMITED_TYPE		( ITEM :TREE )			return BOOLEAN;
    function  IS_LIMITED_TYPE			( ITEM :TREE )			return BOOLEAN;
    function  EST_EN_ATTENTE			( ITEM :TREE )			return BOOLEAN;		--| LOT 95 (LRM 7.4.1)
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_VARIABLE			( NOM :TREE; CONVERSION_PERMISE :BOOLEAN := FALSE;
					  SORTIE_PERMISE :BOOLEAN := TRUE )	return BOOLEAN;		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

